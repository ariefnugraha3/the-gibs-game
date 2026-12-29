extends RefCounted

# port dari src/core/game.js

const Achv = preload("res://src/game/engine/achv.gd")
const Avatar = preload("res://src/game/rules/entities/avatar.gd")
const Barrels = preload("res://src/game/rules/entities/barrels.gd")
const Bullets = preload("res://src/game/rules/entities/bullets.gd")
const Cfg = preload("res://src/game/engine/cfg.gd")
const Crates = preload("res://src/game/rules/entities/crates.gd")
const DeathCine = preload("res://src/game/rules/core/death_cine.gd")
const Dom = preload("res://src/game/engine/dom.gd")
const Drops = preload("res://src/game/rules/entities/drops.gd")
const Fx = preload("res://src/game/engine/fx.gd")
const Gore = preload("res://src/game/rules/entities/gore.gd")
const Grenades = preload("res://src/game/rules/entities/grenades.gd")
const Hud = preload("res://src/game/engine/hud.gd")
const Inp = preload("res://src/game/engine/inp.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Plr = preload("res://src/game/rules/entities/plr.gd")
const Rig = preload("res://src/game/engine/rig.gd")
const Robots = preload("res://src/game/rules/entities/robots.gd")
const SaveGame = preload("res://src/game/engine/save_game.gd")
const SceneMan = preload("res://src/game/rules/core/scene_man.gd")
const Sfx = preload("res://src/game/engine/sfx.gd")
const St = preload("res://src/game/rules/core/st.gd")
const TimeScale = preload("res://src/game/rules/core/time_scale.gd")
const Transition = preload("res://src/game/rules/scenes/campaign/utility/transition.gd")
const Weapons = preload("res://src/game/rules/entities/weapons.gd")

static var player_death_t = null
static var go_primary_action = null


static func _boot():
	player_death_t = -1.0
	go_primary_action = null


static func is_player_dying():
	return player_death_t >= 0.0


static func start_player_death(dirx = 0.0, dirz = 1.0):
	if dirx == null:
		dirx = 0.0
	if dirz == null:
		dirz = 1.0
	if player_death_t >= 0.0 or St.is_game_over:
		return
	Achv.record_achievement_death()
	player_death_t = Cfg.data.player.deathDelaySec if Cfg.data.player.get("deathDelaySec") != null else 2.0
	St.player.hp = 0.0
	Inp.release_inputs()
	Avatar.hide_move_marker()
	Hud.update_ui()
	var dl = Kit.or_(Kit.hypot(dirx, dirz), 1.0)
	var dx = float(dirx) / dl
	var dz = float(dirz) / dl
	Avatar.play_avatar_death(dx, dz)
	if SceneMan.active_scene:
		SceneMan.active_scene.on_player_death(dx, dz)
	DeathCine.start_death_cine(Avatar.avatar_group.position.x, Avatar.avatar_group.position.y, Avatar.avatar_group.position.z, dx, dz)


static func update_game(dt, step_, t, dt_real = dt):
	if St.is_game_over:
		return
	if St.is_paused:
		if St.stage_stats.get("active") and ((SceneMan.active_scene.id() if SceneMan.active_scene else null) == "campaign-hack" or (SceneMan.active_scene.id() if SceneMan.active_scene else null) == "campaign-signal-trace" or (SceneMan.active_scene.id() if SceneMan.active_scene else null) == "campaign-repair"):
			St.update_stage_stats(dt_real)
		return
	St.update_stage_stats(dt_real)
	TimeScale.update_time_scale(dt_real)
	var dying = player_death_t >= 0.0
	if dying:
		DeathCine.update_death_cine(dt_real)
		player_death_t -= dt_real
		if player_death_t <= 0.0:
			player_death_t = -1.0
			game_over(false)
			return
	if not dying and SceneMan.active_scene.has_hook("update_mode"):
		SceneMan.active_scene.update_mode(dt)
	var no_ctl = Kit.or_(dying, St.cinematic_active)
	if not no_ctl:
		var custom_combat = SceneMan.active_scene.has_hook("update_player_combat")
		if not custom_combat:
			Weapons.update_weapon_timers(dt)
		var movement_handled = SceneMan.active_scene.update_player_control(dt, step_) == true if SceneMan.active_scene.has_hook("update_player_control") else false
		if not movement_handled:
			Plr.update_player_movement(dt, step_)
		if St.is_game_over:
			return
		if custom_combat:
			SceneMan.active_scene.update_player_combat(dt, step_)
		else:
			Weapons.update_weapon_state(dt)
			Weapons.update_shooting()
	Grenades.update_grenades(dt)
	Fx.update_explosions(dt)
	Fx.update_blood_pool(dt)
	Drops.update_drops(dt, t)
	Barrels.update_barrels(dt)
	Crates.update_crates(dt)
	Bullets.update_bullets(step_)
	Barrels.barrel_bullet_hits()
	Crates.crate_bullet_hits()
	Robots.update_robots(dt, step_)
	if St.is_game_over:
		return
	Robots.update_enemy_bullets(dt, step_)
	if St.is_game_over:
		return
	Gore.update_gore(dt)
	if not dying:
		SceneMan.active_scene.check_win()


static func format_stage_time(seconds):
	var total = maxf(0.0, floorf(seconds if Kit.finite(seconds) else 0.0))
	var h = floorf(total / 3600.0)
	var m = fmod(floorf(total / 60.0), 60.0)
	var s = fmod(total, 60.0)
	var pad = func(n): return Kit.s(n).lpad(2.0, "0")
	return "%s:%s:%s" % [Kit.s(h), pad.call(m), pad.call(s)] if h > 0.0 else "%s:%s" % [pad.call(m), pad.call(s)]


static func game_over(won, title = null, opts = {}):
	if not won:
		Achv.record_achievement_death()
	St.set_game_over(true)
	Dom.hide_boss_hud()
	DeathCine.end_death_cine()
	Sfx.stop_music()
	Inp.release_pointer()
	if won and not opts.get("preserveCampaignSave"):
		SaveGame.clear_campaign_save()
	if St.score > St.high_score:
		St.set_high_score(St.score)
	var acc = floorf(float(St.stats.get("hits")) / St.stats.get("shots") * 100.0 + 0.5) if St.stats.get("shots", NAN) > 0.0 else 0.0
	var show_stage_summary = (St.stage_stats.get("active") if won else null)
	go_primary_action = opts.get("onContinue") if opts.get("onContinue") is Callable else null
	Dom.show_game_over({
		won = won, title = (title if title else "MISSION COMPLETE" if won else "GAME OVER"),
		score = St.score, best = St.high_score, kills = St.stats.get("kills"), acc = acc,
		summary = not (not show_stage_summary),
		time = format_stage_time(St.stage_stats.get("elapsedSec")) if show_stage_summary else "",
		loot = St.stage_stats.get("lootBoxesDestroyed"),
		label = Kit.or_(opts.get("continueLabel"), "CONTINUE") if go_primary_action else "RESTART STAGE" if St.mode == "campaign" else "RESTART",
	})


static func activate_game_over_primary():
	if not St.is_game_over:
		return false
	if go_primary_action:
		var action = go_primary_action
		go_primary_action = null
		St.set_game_over(false)
		Dom.hide_game_over()
		action.call()
		return true
	reset_game(true)
	return true


static func reset_game(at_current_stage = false):
	if at_current_stage == null:
		at_current_stage = false
	if not at_current_stage:
		Achv.start_achievement_session(St.mode)
		if St.god_mode:
			Achv.invalidate_achievement_run()
	go_primary_action = null
	St.set_score(0.0)
	Sfx.stop_music()
	Sfx.stop_all_ambient()
	St.reset_stats()
	St.reset_stage_stats()
	St.configure_player()
	player_death_t = -1.0
	DeathCine.reset_death_cine()
	TimeScale.reset_time_scale()
	Avatar.reset_avatar_death()
	Inp.release_inputs()
	Weapons.reset_weapons()
	Plr.reset_player_state()
	St.set_game_over(false)
	Dom.hide_game_over()
	for z in St.robots:
		Robots.dispose_robot(z)
		Rig.scene.remove(z.get("mesh"))
	St.robots.clear()
	Robots.reset_robots_fx()
	Fx.reset_blood_pool()
	Fx.reset_muzzle_flashes()
	Fx.reset_shell_casings()
	Gore.reset_gore()
	Barrels.reset_barrels()
	Crates.reset_crates()
	St.clear_array(St.bullets, Rig.scene)
	St.clear_array(St.enemy_bullets, Rig.scene)
	St.clear_array(St.grenades, Rig.scene)
	St.clear_array(St.explosions, Rig.scene)
	St.clear_array(St.drops, Rig.scene)
	Drops.reset_loot_flights()
	if at_current_stage and St.mode == "campaign":
		Transition.campaign_jump_to_stage(Kit.or_(SaveGame.load_campaign_stage(), 1.0))
	else:
		var target_scene = SceneMan.active_scene.restart_scene() if SceneMan.active_scene.has_hook("restart_scene") else SceneMan.active_scene
		if Kit.same(target_scene, SceneMan.active_scene):
			if St.mode == "campaign" and SceneMan.stage_no_of(SceneMan.active_scene) > 0.0:
				St.begin_stage_stats(SceneMan.active_scene.id())
			target_scene.enter({fresh = true})
		else:
			SceneMan.set_scene(target_scene, {fresh = true})
	Hud.update_ui()
	Inp.request_lock()
