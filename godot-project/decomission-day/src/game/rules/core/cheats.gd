extends RefCounted

# port dari src/core/cheatConsole.js

const Achv = preload("res://src/game/engine/achv.gd")
const Cfg = preload("res://src/game/engine/cfg.gd")
const Dom = preload("res://src/game/engine/dom.gd")
const Hud = preload("res://src/game/engine/hud.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const SceneMan = preload("res://src/game/rules/core/scene_man.gd")
const Shop = preload("res://src/game/rules/scenes/survival/shop.gd")
const St = preload("res://src/game/rules/core/st.gd")
const Weapons = preload("res://src/game/rules/entities/weapons.gd")

static var feedback = null
static var GIVE_WEAPON = null


static func _boot():
	feedback = {text = "", ok = true}
	GIVE_WEAPON = [null, null, "shotgun", "rifle", "launcher"]


static func _ensure_boot():
	if GIVE_WEAPON == null or feedback == null:
		_boot()


static func set_feedback(text, ok = true):
	_ensure_boot()
	var msg = Kit.s(text)
	var is_ok = Kit.truthy(ok)
	feedback = {text = msg, ok = is_ok}
	if Dom.over:
		Dom.over.console_note(msg, is_ok)


static func give_cheat_weapon(w):
	_ensure_boot()
	if not Kit.at(Weapons.WEAPON_DEF, w):
		return null
	var max_lvl = Kit.or_(Cfg.data.weapons.get("maxWeaponLevel"), 1.0)
	var had = not (not Kit.at(St.player.get("owned"), w))
	var dropped = null
	if not had:
		var w2 = St.player.get("weapons")
		if w2.size() >= int(Cfg.data.weapons.maxWeapons):
			var pidx = int(Kit.index_of(w2, "pistol"))
			var di = pidx if pidx >= 0 else w2.size() - 1
			dropped = w2[di]
			w2.remove_at(di)
		w2.append(w)
		St.unlock_weapon(w)
		St.sync_owned_from_weapons()
	St.player.weaponLvl[w] = max_lvl
	St.player[w].ammo = St.max_ammo_for(w)
	if Weapons.medkit_mode:
		Weapons.medkit_mode = false
		Weapons.medkit_channel = 0.0
		if Weapons.medkit_hand_mesh:
			Weapons.medkit_hand_mesh.visible = false
		Dom.set_medkit_bar(null)
	Weapons.refresh_owned_weapon()
	Weapons.start_switch(w)
	if Shop.is_shop_open():
		Shop.render()
	return {
		weapon = w, lvl = max_lvl, had = had, dropped = dropped,
		slot = Kit.index_of(St.player.get("weapons"), w) + 1.0,
		label = "Rocket Launcher" if w == "launcher" and max_lvl >= 3.0 else Weapons.WEAPON_DEF[w].get("name"),
	}


static func give_cheat_armor(tier):
	_ensure_boot()
	var t = Kit.or_((Cfg.data.armor.get("tiers") if Kit.truthy(Cfg.data.get("armor")) else null), [])
	if not Kit.is_integer(tier) or tier < 1.0 or int(tier) > t.size():
		return null
	var t2 = t[int(tier) - 1]
	if not t2:
		return null
	var prev = Kit.or_(St.player.get("armorLvl"), 0.0)
	St.player.armorLvl = tier
	St.player.armorMax = t2.get("durability")
	St.player.armor = St.player.get("armorMax")
	Hud.update_ui()
	if Shop.is_shop_open():
		Shop.render()
	return {tier = tier, prev = prev, durability = t2.get("durability"), reduce = Kit.or_(t2.get("reduce"), 0.0)}


static func run_cheat_command(cmd):
	_ensure_boot()
	feedback = {text = "", ok = true}
	run_command(cmd)
	return feedback


static func cheat_num(c, prefix):
	if not c.begins_with(prefix):
		return -1.0
	var s = Kit.substr(c, Kit.len_of(prefix))
	if s.is_empty():
		return -1.0
	for i in s.length():
		var code = s.unicode_at(i)
		if code < 48 or code > 57:
			return -1.0
	var n = float(s.to_int())
	return n if Kit.is_integer(n) and n >= 0.0 else -1.0


static func stage_arg(c):
	if not c.begins_with("skip-to-stage-"):
		return [-1.0, -1.0]
	var p = Kit.substr(c, 14.0).split("-ch-")
	if p.size() > 2:
		return [-1.0, -1.0]
	var n = cheat_num(p[0], "")
	if p.size() == 1:
		return [n, -1.0]
	var ch = cheat_num(p[1], "")
	return [-1.0, -1.0] if ch < 0.0 else [n, ch]


static func run_command(cmd):
	_ensure_boot()
	var raw = Kit.s(cmd).strip_edges()
	var c = raw.to_lower()
	if c == "god-mode" or c == "more-money" or cheat_num(c, "give-weapon-") >= 0.0 or cheat_num(c, "give-armor-") >= 0.0 or cheat_num(c, "skip-to-wave-") >= 0.0 or stage_arg(c)[0] >= 0.0:
		Achv.invalidate_achievement_run()
	if c == "god-mode":
		St.set_god_mode(not St.god_mode)
		set_feedback("God mode: ON - player & Monas are invincible" if St.god_mode else "God mode: OFF")
	elif c == "more-money":
		St.add_score(100000.0)
		Hud.update_ui()
		if Shop.is_shop_open():
			Shop.render()
		set_feedback("+100000 score - buy anything in the Field Shop!")
	elif cheat_num(c, "give-weapon-") >= 0.0:
		var w = Kit.at(GIVE_WEAPON, cheat_num(c, "give-weapon-"))
		if not w:
			set_feedback("No such weapon - use give-weapon-2 (Shotgun), -3 (Assault Rifle) or -4 (Rocket Launcher)", false)
		else:
			var r = give_cheat_weapon(w)
			if r == null:
				set_feedback("No such weapon - use give-weapon-2 (Shotgun), -3 (Assault Rifle) or -4 (Rocket Launcher)", false)
			else:
				set_feedback("%s Lv%s %s in slot %s (ammo full)" % [r.get("label"), Kit.s(r.get("lvl")), "restocked" if r.get("had") else "added", Kit.s(r.get("slot"))] + (" - dropped %s" % [Weapons.WEAPON_DEF[r.get("dropped")].get("name")] if Kit.truthy(r.get("dropped")) else "") + " - close the console, it is already drawn")
	elif cheat_num(c, "give-armor-") >= 0.0:
		var n = cheat_num(c, "give-armor-")
		var r = give_cheat_armor(n)
		if r == null:
			var max_ = Kit.or_(Kit.or_((Cfg.data.armor.get("tiers") if Kit.truthy(Cfg.data.get("armor")) else null), []).size(), 1.0)
			set_feedback("No such armor tier - use give-armor-1.." + Kit.s(max_), false)
		else:
			set_feedback("Armor Level %s equipped - blocks %s%%" % [Kit.s(r.get("tier")), Kit.s(floorf(r.get("reduce") * 100.0 + 0.5))] + " of incoming damage, durability %s/%s" % [Kit.s(r.get("durability")), Kit.s(r.get("durability"))] + (" (replaced Level %s)" % [Kit.s(r.get("prev"))] if r.get("prev") and r.get("prev") != r.get("tier") else ""))
	elif cheat_num(c, "skip-to-wave-") >= 0.0:
		var n = cheat_num(c, "skip-to-wave-")
		if SceneMan.active_scene and SceneMan.active_scene.has_hook("cheat_skip_to_wave"):
			var applied = SceneMan.active_scene.cheat_skip_to_wave(n)
			set_feedback("Field Shop opened - prepare for wave " + Kit.s(applied) + "!")
		else:
			set_feedback("skip-to-wave only works in Survival mode", false)
	elif stage_arg(c)[1] >= 0.0:
		var a = stage_arg(c)
		var n = a[0]
		var ch = a[1]
		if not SceneMan.active_scene or not SceneMan.active_scene.has_hook("cheat_skip_to_stage"):
			set_feedback("skip-to-stage only works in Campaign mode", false)
		elif SceneMan.active_scene.cheat_skip_to_stage(n) == null:
			set_feedback("Invalid stage - use skip-to-stage-1..12", false)
		elif not SceneMan.active_scene.has_hook("cheat_skip_to_chapter"):
			set_feedback("Stage " + Kit.s(n) + " has no chapters - use skip-to-stage-" + Kit.s(n), false)
		else:
			var applied = SceneMan.active_scene.cheat_skip_to_chapter(ch)
			if applied:
				set_feedback("Jumped to Stage " + Kit.s(n) + " Chapter " + Kit.s(applied) + " - close the console to play!")
			else:
				set_feedback("Stage " + Kit.s(n) + " has no chapter " + Kit.s(ch), false)
	elif stage_arg(c)[0] >= 0.0:
		var n = cheat_num(c, "skip-to-stage-")
		if SceneMan.active_scene and SceneMan.active_scene.has_hook("cheat_skip_to_stage"):
			var applied = SceneMan.active_scene.cheat_skip_to_stage(n)
			if applied:
				set_feedback("Jumped to Stage " + Kit.s(applied) + " - close the console to play!")
			else:
				set_feedback("Invalid stage - use skip-to-stage-1..12", false)
		else:
			set_feedback("skip-to-stage only works in Campaign mode", false)
	elif c:
		set_feedback("Unknown command: " + raw, false)
