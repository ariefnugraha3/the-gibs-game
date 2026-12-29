extends RefCounted

# port dari src/scenes/survival/shop.js

const Cfg = preload("res://src/game/engine/cfg.gd")
const Dom = preload("res://src/game/engine/dom.gd")
const Hud = preload("res://src/game/engine/hud.gd")
const Inp = preload("res://src/game/engine/inp.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const PauseMenu = preload("res://src/game/engine/pause_menu.gd")
const Sfx = preload("res://src/game/engine/sfx.gd")
const St = preload("res://src/game/rules/core/st.gd")
const Weapons = preload("res://src/game/rules/entities/weapons.gd")

static var open = null
static var selected_id = null
static var active_tab = null
static var notice = null
static var notice_err = null
static var notice_t = null
static var pending_weapon = null
static var confirm_next = null
static var last_purchase = null
static var reveal_next = null
static var monas_hooks = null
static var TABS = null
static var WEAPON_ORDER = null
static var shop_ctx = null
static var SURVIVAL_ONLY = null


static func _boot():
	open = false
	selected_id = null
	active_tab = "general"
	notice = ""
	notice_err = false
	notice_t = 0.0
	pending_weapon = null
	confirm_next = false
	last_purchase = null
	reveal_next = false
	monas_hooks = null
	TABS = [
		{id = "general", label = "General"}, {id = "weapon", label = "Weapons"},
		{id = "armor", label = "Armor"}, {id = "upgrade", label = "Upgrades"},
	]
	WEAPON_ORDER = ["pistol", "shotgun", "rifle", "launcher"]
	shop_ctx = null
	SURVIVAL_ONLY = Kit.set_of(["healMonas", "strengthenMonas"])


static func set_monas_hooks(h):
	monas_hooks = h


static func snapshot_state():
	return {
		score = St.score, hp = St.player.get("hp"), maxHp = St.player.get("maxHp"),
		hpLvl = St.player.get("hpLvl"), medkits = St.player.get("medkits"), armor = St.player.get("armor"),
		armorMax = St.player.get("armorMax"), armorLvl = St.player.get("armorLvl"),
		ammoLvl = St.player.get("ammoLvl"), hasRadar = St.player.get("hasRadar"),
		weaponLvl = Kit.merge([St.player.get("weaponLvl")]), weapons = St.player.get("weapons").duplicate(),
		unlockedWeapons = Kit.merge([St.player.get("unlockedWeapons")]),
		ammo = {
			rifle = St.player.get("rifle").get("ammo"), pistol = St.player.get("pistol").get("ammo"),
			shotgun = St.player.get("shotgun").get("ammo"), launcher = St.player.get("launcher").get("ammo"),
		},
		monas = null if Kit.truthy(shop_ctx) and shop_ctx.get("mode") == "campaign" else monas_hooks["get"].call(),
	}


static func restore_state(s):
	var weapons_changed = Kit.join(s.get("weapons"), ",") != Kit.join(St.player.get("weapons"), ",")
	St.set_score(s.get("score"))
	St.player.hp = s.get("hp")
	St.player.maxHp = s.get("maxHp")
	St.player.hpLvl = s.get("hpLvl")
	St.player.medkits = s.get("medkits")
	St.player.armor = s.get("armor")
	St.player.armorMax = s.get("armorMax")
	St.player.armorLvl = s.get("armorLvl")
	St.player.ammoLvl = s.get("ammoLvl")
	St.player.hasRadar = s.get("hasRadar")
	St.player.weaponLvl = Kit.merge([s.get("weaponLvl")])
	St.player.weapons = s.get("weapons").duplicate()
	St.player.unlockedWeapons = Kit.merge([s.get("unlockedWeapons")])
	St.player.rifle.ammo = s.get("ammo").get("rifle")
	St.player.pistol.ammo = s.get("ammo").get("pistol")
	St.player.shotgun.ammo = s.get("ammo").get("shotgun")
	St.player.launcher.ammo = s.get("ammo").get("launcher")
	St.sync_owned_from_weapons()
	if s.get("monas") != null:
		monas_hooks["set"].call(s.get("monas"))
	if weapons_changed:
		Weapons.refresh_owned_weapon()
	Hud.update_ui()


static func shop_undo_last():
	if not open:
		return "Shop closed"
	if last_purchase == null:
		return "Nothing to cancel"
	restore_state(last_purchase.get("snapshot"))
	last_purchase = null
	Sfx.play_sfx(Sfx.sfx_purchase)
	return null


static func item_tab(it):
	if Kit.truthy(it.get("weapon")) or it.get("upgrade"):
		return "weapon"
	if it.get("armorTier"):
		return "armor"
	if it.get("id") == "ammoup" or it.get("id") == "hpup" or it.get("id") == "strengthenMonas":
		return "upgrade"
	return "general"


static func tab_items(tab):
	return catalog().filter(func(it): return item_tab(it) == tab)


static func visible_tabs():
	return TABS.filter(func(t): return tab_items(t.get("id")).size() > 0.0)


static func first_tab_id():
	var v = visible_tabs()
	return v[0].get("id") if v.size() else "general"


static func default_ctx():
	return {
		mode = "survival", head = "FIELD SHOP", nextLabel = "Start Next Wave ▶",
		confirmHead = "START NEXT WAVE?", confirmMsg = "Are you ready to start the next wave?",
		onNext = monas_hooks.get("next"),
	}


static func is_shop_open():
	return open


static func tier_details(level):
	var tier = St.upgrade_tier(level)
	return {
		name = tier.get("name") if tier and tier.get("name") else "Tier %s" % [Kit.s(level)],
		shopStage = Kit.to_num((tier.get("shopStage") if tier else null)),
	}


static func tier_available(it = null):
	if not it.get("tierLevel") or not Kit.truthy(shop_ctx) or shop_ctx.get("mode") != "campaign":
		return true
	var _d1 = tier_details(it.get("tierLevel"))
	var shop_stage = _d1.get("shopStage")
	var current_stage = Kit.to_num(shop_ctx.get("stage"))
	return not Kit.finite(shop_stage) or not Kit.finite(current_stage) or current_stage >= shop_stage


static func tier_locked_message(it):
	var tier = tier_details(it.get("tierLevel"))
	return "Available from Shop Stage %s (%s)" % [Kit.s(tier.get("shopStage")), tier.get("name")]


static func close_shop():
	if not open:
		return
	open = false
	notice = ""
	pending_weapon = null
	confirm_next = false
	last_purchase = null
	reveal_next = false
	Dom.close_modal()


static func open_shop(ctx = null):
	shop_ctx = (ctx if ctx else default_ctx())
	open = true
	PauseMenu.hide_pause_menu()
	St.set_paused(true)
	Inp.release_inputs()
	Inp.free_mouse()
	notice = ""
	pending_weapon = null
	confirm_next = false
	last_purchase = null
	reveal_next = true
	active_tab = first_tab_id()
	var first = Kit.at(tab_items(active_tab), 0.0)
	selected_id = first.get("id") if first else (catalog()[0].get("id") if Kit.at(catalog(), 0.0) else null)
	render()


static func shots_per_sec(w, lvl):
	return 1000.0 / Weapons.weapon_fire_delay(w, lvl)


static func cadence_note(w, lvl, next = null):
	if not Kit.or_(Kit.at(Cfg.data.weapons, w), {}).get("fireDelayByLevel") is Array:
		return ""
	var r = shots_per_sec(w, lvl)
	if next == null:
		return " Rate of fire: %s shots per second." % [Kit.fixed(r, 2)]
	var rn = shots_per_sec(w, next)
	return " Rate of fire stays %s shots per second." % [Kit.fixed(r, 2)] if absf(rn - r) < 1.0e-9 else " Its rate of fire also changes from %s to %s shots per second." % [Kit.fixed(r, 2), Kit.fixed(rn, 2)]


static func weapon_item(w = null):
	var s = Cfg.data.shop
	var label = Weapons.WEAPON_DEF[w].get("name")
	var equipped = Kit.includes(St.player.get("weapons"), w)
	var unlocked = St.has_unlocked_weapon(w)
	if unlocked and not equipped:
		var _fn1 = func(_a0 = null):
			St.player.get("weapons").append(w)
			St.sync_owned_from_weapons()
			Weapons.refresh_owned_weapon()
		return {
			id = w, name = label, cost = 0.0, weapon = w, equip = true, icon = w,
			desc = "Already owned. Equip it in a weapon slot at no cost.", apply = _fn1,
		}
	if not unlocked:
		var buy = {
			shotgun = {cost = s.get("shotgunCost"), desc = "Pump-action. A wide spread of pellets — devastating up close."},
			rifle = {cost = s.get("rifleCost"), desc = "Full-auto. High rate of fire and solid damage at range."},
			launcher = {
				cost = s.get("launcherCost"),
				desc = "40mm rounds that explode on impact — %s area damage, %s rounds." % [Kit.s(Cfg.data.weapons.launcher.damage), Kit.s(Cfg.data.weapons.launcher.maxAmmo)],
			},
		}[w]
		if not buy:
			var _fn1 = func(_a0 = null):
				St.unlock_weapon(w)
				St.player.get("weapons").append(w)
				St.sync_owned_from_weapons()
				Weapons.refresh_owned_weapon()
			return {
				id = w, name = label, cost = 0.0, weapon = w, equip = true, icon = w,
				desc = "Standard sidearm. Equip it in a weapon slot at no cost.", apply = _fn1,
			}
		return {
			id = w, name = label, cost = buy.get("cost"), weapon = w, icon = w, desc = buy.get("desc"),
			apply = func(_a0 = null): return buy_weapon(w, label),
		}
	var max_l = Cfg.data.weapons.maxWeaponLevel
	var lvl = St.player.get("weaponLvl")[w] if St.player.get("weaponLvl") != null and Kit.at(St.player.get("weaponLvl"), w) != null else 0.0
	var pct = floorf(Kit.or_(Cfg.data.weapons.get("upgradeDamagePct"), 0.3) * 100.0 + 0.5)
	var costs = Kit.or_(Kit.at(s.get("upgradeCosts"), w), [])
	var next_lvl = minf(lvl + 1.0, max_l)
	var tier = tier_details(next_lvl)
	var _fn1 = func(_a0 = null):
		var cur = St.player.get("weaponLvl")[w] if St.player.get("weaponLvl") != null and Kit.at(St.player.get("weaponLvl"), w) != null else 0.0
		if cur >= max_l:
			return "The %s is already fully upgraded" % [label]
		St.player.weaponLvl[w] = cur + 1.0
	return {
		id = w, weapon = w, upgrade = w, icon = w, tierLevel = next_lvl,
		name = "%s %s" % [label, tier.get("name")],
		cost = costs[next_lvl - 1] if Kit.at(costs, next_lvl - 1.0) != null else 0.0,
		desc = "Fully upgraded — %s, +%s%% damage.%s" % [tier.get("name"), Kit.s(pct * max_l), cadence_note(w, max_l)] if lvl >= max_l else "%s upgrade: +%s%% of base damage.%s" % [tier.get("name"), Kit.s(pct), cadence_note(w, lvl, next_lvl)],
		maxedMsg = "The %s is already fully upgraded" % [label], apply = _fn1,
	}


static func armor_tier_item(tier):
	var t = Kit.or_((Cfg.data.armor.get("tiers") if Kit.truthy(Cfg.data.get("armor")) else null), [])
	var t2 = Kit.or_(Kit.at(t, tier - 1.0), {})
	var costs = Kit.or_(Cfg.data.shop.get("armorCosts"), [])
	var wearing_this = Kit.or_(St.player.get("armorLvl"), 0.0) == tier
	var _fn1 = func(_a0 = null):
		var cur = Kit.or_(St.player.get("armorLvl"), 0.0)
		if cur > tier:
			return "You already wear stronger armor"
		if cur == tier and St.player.get("armor", NAN) >= St.player.get("armorMax", NAN):
			return "This armor is already worn and intact"
		St.player.armorLvl = tier
		St.player.armorMax = t2.get("durability")
		St.player.armor = St.player.get("armorMax")
	return {
		id = "armor" + Kit.s(tier), armorTier = tier, tierLevel = tier, icon = "armor",
		name = "Armor %s" % [tier_details(tier).get("name")],
		cost = costs[tier - 1] if Kit.at(costs, tier - 1.0) != null else 0.0,
		desc = "Blocks %s%% of incoming damage. Durability %s, shatters at 0." % [Kit.s(floorf(Kit.or_(t2.get("reduce"), 0.0) * 100.0 + 0.5)), Kit.s(t2.get("durability"))] + (" Damaged (%s/%s) — buy to repair." % [Kit.s(maxf(0.0, ceilf(St.player.get("armor")))), Kit.s(St.player.get("armorMax"))] if wearing_this and St.player.get("armor", NAN) < St.player.get("armorMax", NAN) else ""),
		ownedMsg = "You already wear stronger armor", apply = _fn1,
	}


static func vitality_item():
	var hp = Kit.or_(Cfg.data.player.get("hpUpgrades"), [])
	var costs = Kit.or_(Cfg.data.shop.get("healthUpCosts"), [])
	var lvl = Kit.or_(St.player.get("hpLvl"), 1.0)
	var idx = minf(lvl - 1.0, hp.size() - 1.0)
	var _fn1 = func(_a0 = null):
		var cur = Kit.or_(St.player.get("hpLvl"), 1.0)
		if cur >= hp.size() + 1.0:
			return "Vitality is already at its peak"
		var target = hp[cur - 1]
		var gain = maxf(0.0, target - St.player.get("maxHp"))
		St.player.hpLvl = cur + 1.0
		St.player.maxHp = target
		St.player.hp = minf(St.player.get("maxHp"), St.player.get("hp") + gain)
	return {
		id = "hpup", tierLevel = idx + 1.0, icon = "vitality",
		name = "Vitality %s" % [tier_details(idx + 1.0).get("name")],
		cost = costs[idx] if Kit.at(costs, idx) != null else 0.0,
		desc = "Maximum health is at its peak (%s)." % [Kit.s(St.player.get("maxHp"))] if lvl >= hp.size() + 1.0 else "Maximum health %s → %s, and heals the increase." % [Kit.s(St.player.get("maxHp")), Kit.s(hp[idx])],
		maxedMsg = "Vitality is already at its peak", apply = _fn1,
	}


static func ammo_cap_item():
	var t = Kit.or_(Cfg.data.weapons.get("ammoUpgrades"), [])
	var costs = Kit.or_(Cfg.data.shop.get("ammoUpCosts"), [])
	var lvl = Kit.or_(St.player.get("ammoLvl"), 1.0)
	var idx = minf(lvl - 1.0, t.size() - 1.0)
	var t2 = Kit.or_(Kit.at(t, idx), {})
	var _fn1 = func(_a0 = null):
		var cur = Kit.or_(St.player.get("ammoLvl"), 1.0)
		if cur >= t.size() + 1.0:
			return "Ammo capacity is already maxed"
		St.player.ammoLvl = cur + 1.0
	return {
		id = "ammoup", tierLevel = idx + 1.0, icon = "pouch",
		name = "Ammo Capacity %s" % [tier_details(idx + 1.0).get("name")],
		cost = costs[idx] if Kit.at(costs, idx) != null else 0.0,
		desc = "Ammo capacity is fully expanded." if lvl >= t.size() + 1.0 else "New ammo caps: Pistol %s, Rifle %s, Shotgun %s, Launcher %s." % [Kit.s(t2.get("pistol")), Kit.s(t2.get("rifle")), Kit.s(t2.get("shotgun")), Kit.s(t2.get("launcher"))],
		maxedMsg = "Ammo capacity is already maxed", apply = _fn1,
	}


static func catalog(include_locked = false):
	var s = Cfg.data.shop
	var o = Kit.or_(St.player.get("owned"), {})
	var _fn1 = func(_a0 = null):
		var w = ["rifle", "pistol", "shotgun", "launcher"].filter(func(w): return o[w])
		if w.all(func(w2): return St.player[w2].get("ammo", NAN) >= St.max_ammo_for(w2)):
			return "Ammo already full"
		for w2 in w:
			St.player[w2].ammo = St.max_ammo_for(w2)
	var _fn2 = func(_a0 = null):
		if St.player.get("hp", NAN) >= St.player.get("maxHp", NAN):
			return "Health already full"
		St.player.hp = St.player.get("maxHp")
	var _fn3 = func(_a0 = null):
		if St.player.get("medkits", NAN) >= Cfg.data.player.maxMedkits:
			return "Medkit stock is full"
		St.player.medkits = minf(Cfg.data.player.maxMedkits, St.player.get("medkits") + 1.0)
	var _fn4 = func(_a0 = null):
		if St.player.get("hasRadar"):
			return "Radar already owned"
		St.player.hasRadar = true
	var items = [
		{
		id = "ammo", name = "Replenish All Ammo", cost = s.get("ammoCost"), icon = "ammo",
		desc = "Refill every weapon you own to its maximum ammo.", apply = _fn1,
	},
		{
		id = "health", name = "Replenish Health", cost = s.get("healthCost"), icon = "health",
		desc = "Instantly restore your health to full.", apply = _fn2,
	},
		{
		id = "medkit", name = "Medkit", cost = s.get("medkitCost"), icon = "medkit",
		desc = "Press 4 to heal %s%% of your health. Carry up to %s." % [Kit.s(floorf(Cfg.data.player.medkitHealPct * 100.0 + 0.5)), Kit.s(Cfg.data.player.maxMedkits)],
		apply = _fn3,
	},
	] + Kit.map_i(Kit.or_((Cfg.data.armor.get("tiers") if Kit.truthy(Cfg.data.get("armor")) else null), []), func(t, i): return armor_tier_item(i + 1.0)) + [
		vitality_item(), ammo_cap_item(),
		{
		id = "healMonas", name = "Heal Monas", cost = s.get("healMonasCost"), icon = "monas",
		desc = "Repair the Monument by 25% of its maximum HP.",
		apply = func(_a0 = null): return monas_hooks.heal.call(),
	},
		{
		id = "strengthenMonas", name = "Strengthen Monas", cost = s.get("strengthenMonasCost"),
		icon = "monasPlus",
		desc = "Reinforce the Monument: more maximum HP, and repairs it. Can be reinforced again, up to its structural limit.",
		apply = func(_a0 = null): return monas_hooks.strengthen.call(),
	},
		{
		id = "radar", name = "Radar", cost = s.get("radarCost"), icon = "radar",
		desc = "Minimap (top-left) showing nearby robots, drops and the Monument.", apply = _fn4,
	},
	] + Kit.truthy_only(WEAPON_ORDER.map(weapon_item))
	var scoped = items.filter(func(it): return not SURVIVAL_ONLY.has(Kit.nk(it.get("id")))) if Kit.truthy(shop_ctx) and shop_ctx.get("mode") == "campaign" else items
	return scoped if include_locked else scoped.filter(tier_available)


static func buy_weapon(w, label):
	if St.has_unlocked_weapon(w):
		return "%s already owned" % [Kit.s(label)]
	St.unlock_weapon(w)
	St.player.get("weapons").append(w)
	St.sync_owned_from_weapons()
	St.player[w].ammo = St.max_ammo_for(w)
	Weapons.refresh_owned_weapon()


static func owned_note(it):
	if Kit.truthy(it.get("weapon")) and not it.get("upgrade") and not it.get("equip") and Kit.at(St.player.get("owned"), it.get("weapon")):
		return "Owned"
	if it.get("id") == "radar" and St.player.get("hasRadar"):
		return "Owned"
	if it.get("id") == "medkit" and St.player.get("medkits", NAN) >= Cfg.data.player.maxMedkits:
		return "Full"
	if it.get("id") == "strengthenMonas" and monas_hooks.full.call():
		return "Maxed"
	if it.get("upgrade") and (St.player.get("weaponLvl")[it.get("upgrade")] if Kit.at(St.player.get("weaponLvl"), it.get("upgrade")) != null else 0.0) >= Cfg.data.weapons.maxWeaponLevel:
		return "Maxed"
	if it.get("armorTier"):
		if Kit.or_(St.player.get("armorLvl"), 0.0) == it.get("armorTier") and St.player.get("armor", NAN) >= St.player.get("armorMax", NAN):
			return "Worn"
		if Kit.or_(St.player.get("armorLvl"), 0.0) > it.get("armorTier", NAN):
			return "Owned"
	if it.get("id") == "hpup" and Kit.or_(St.player.get("hpLvl"), 1.0) >= Kit.or_(Cfg.data.player.get("hpUpgrades"), []).size() + 1.0:
		return "Maxed"
	if it.get("id") == "ammoup" and Kit.or_(St.player.get("ammoLvl"), 1.0) >= Kit.or_(Cfg.data.weapons.get("ammoUpgrades"), []).size() + 1.0:
		return "Maxed"
	return null


static func shop_purchase(id):
	if not open:
		return "Shop closed"
	var it = Kit.find(catalog(true), func(x): return Kit.same(x.get("id"), id))
	if not it:
		return "Unknown item"
	if not tier_available(it):
		return tier_locked_message(it)
	var note = owned_note(it)
	if note == "Owned":
		return (it.get("ownedMsg") if it.get("ownedMsg") else "%s already owned" % [it.get("name")])
	if note == "Worn":
		return "This armor is already worn and intact"
	if note == "Full":
		return "Medkit stock is full"
	if note == "Maxed":
		return Kit.or_(it.get("maxedMsg"), "The Monument is already fully reinforced")
	if St.score < it.get("cost", NAN):
		return "Not enough money"
	if Kit.truthy(it.get("weapon")) and not it.get("weapon") in St.player.get("weapons") and St.player.get("weapons").size() >= Cfg.data.weapons.maxWeapons:
		pending_weapon = it
		return "choose-replace"
	var snap = snapshot_state()
	var rejected = it.apply.call()
	if rejected:
		return rejected
	St.add_score(-it.get("cost"))
	last_purchase = {snapshot = snap, id = id}
	Sfx.play_sfx(Sfx.sfx_purchase)
	Hud.update_ui()
	return null


static func pending_weapon_name():
	return pending_weapon.get("name") if pending_weapon else null


static func shop_cancel_replace():
	pending_weapon = null


static func shop_replace_weapon(old_w):
	if not pending_weapon:
		return "No weapon to replace"
	var it = pending_weapon
	var idx = Kit.index_of(St.player.get("weapons"), old_w)
	if idx < 0.0:
		return "You do not carry that weapon"
	if St.score < it.get("cost", NAN):
		pending_weapon = null
		return "Not enough money"
	var snap = snapshot_state()
	var w = it.get("weapon")
	St.player.weapons[idx] = w
	var newly_unlocked = not St.has_unlocked_weapon(w)
	if newly_unlocked:
		St.unlock_weapon(w)
	St.sync_owned_from_weapons()
	if newly_unlocked:
		St.player[w].ammo = St.max_ammo_for(w)
	St.add_score(-it.get("cost"))
	last_purchase = {snapshot = snap, id = it.get("id")}
	Sfx.play_sfx(Sfx.sfx_purchase)
	pending_weapon = null
	Weapons.refresh_owned_weapon()
	Hud.update_ui()
	return null


static func request_next_wave():
	if not open:
		return
	if confirm_next:
		confirm_next = false
		shop_ctx.onNext.call()
		return
	confirm_next = true
	notice = ""
	render()


static func set_notice(text, is_err):
	notice = text
	notice_err = is_err
	Kit.cancel(notice_t)
	var _fn1 = func():
		notice = ""
		if open:
			render()
	notice_t = Kit.after(1500.0, _fn1)


static func do_purchase(id = null):
	selected_id = id
	var before = Kit.find(catalog(), func(it): return Kit.same(it.get("id"), id))
	var msg = shop_purchase(id)
	if msg == "choose-replace":
		notice = ""
		render()
		return
	set_notice(("Equipped!" if before and before.get("equip") else "Purchased!") if msg == null else msg, msg != null)
	render()


static func do_undo():
	var msg = shop_undo_last()
	set_notice("Purchase canceled" if msg == null else msg, msg != null)
	render()


static func do_replace(old_w = null, _a1 = null):
	var label = pending_weapon_name()
	var msg = shop_replace_weapon(old_w)
	set_notice("%s equipped!" % [Kit.s(label)] if msg == null else msg, msg != null)
	render()


static func pick_tab(id = null):
	active_tab = id
	var first = tab_items(id)[0]
	if first:
		selected_id = first.get("id")
	render()


static func answer_next(yes = null):
	confirm_next = false
	if yes:
		shop_ctx.onNext.call()
	else:
		render()


static func shop_view():
	if not tab_items(active_tab).size():
		active_tab = first_tab_id()
	var _fn1 = func(it):
		return {
			id = it.get("id"), name = it.get("name"), icon = it.get("icon"), cost = it.get("cost"),
			equip = not (not it.get("equip")), note = owned_note(it), poor = St.score < it.get("cost", NAN),
			desc = it.get("desc"),
		}
	return {
		page = "confirm" if confirm_next else "replace" if pending_weapon else "shop",
		title = Kit.or_(shop_ctx.get("confirmHead"), "START NEXT WAVE?") if confirm_next else "REPLACE A WEAPON" if pending_weapon else Kit.or_(shop_ctx.get("head"), "FIELD SHOP"),
		campaign = shop_ctx.get("mode") == "campaign", score = St.score, notice = notice,
		noticeErr = notice_err, tabs = visible_tabs(), active = active_tab, selected = selected_id,
		items = tab_items(active_tab).map(_fn1), confirmMsg = shop_ctx.get("confirmMsg"),
		nextLabel = Kit.or_(shop_ctx.get("nextLabel"), "Start Next Wave ▶"), pending = pending_weapon_name(),
		maxWeapons = Cfg.data.weapons.maxWeapons,
		weapons = St.player.get("weapons").map(func(w): return {id = w, name = Weapons.WEAPON_DEF[w].get("name") if Kit.at(Weapons.WEAPON_DEF, w) else w}),
	}


static func render():
	var enter = reveal_next
	reveal_next = false
	var _fn1 = func():
		shop_cancel_replace()
		notice = ""
		render()
	Dom.open_modal("shop", {
		view = shop_view, enter = enter, buy = do_purchase, undo = do_undo, replace = do_replace,
		tab = pick_tab, cancel = _fn1, pick = func(id = null): selected_id = id, next = request_next_wave,
		answer = answer_next,
	})
