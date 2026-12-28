class_name GameTransition
extends "res://src/game/engine/scene_hooks.gd"

# port dari src/scenes/campaign/utility/transition.js

const Achv = preload("res://src/game/engine/achv.gd")
const Game = preload("res://src/game/rules/core/game.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const PauseMenu = preload("res://src/game/engine/pause_menu.gd")
const Preload_ = preload("res://src/game/engine/preload_.gd")
const Rig = preload("res://src/game/engine/rig.gd")
const Robots = preload("res://src/game/rules/entities/robots.gd")
const SceneMan = preload("res://src/game/rules/core/scene_man.gd")
const Sfx = preload("res://src/game/engine/sfx.gd")
const Shop = preload("res://src/game/rules/scenes/survival/shop.gd")
const St = preload("res://src/game/rules/core/st.gd")

const MIN_LOADING_MS := 900.0

static var pending_next = null
static var busy = null
static var campaign_shop_scene = null


static func _boot():
	pending_next = null
	busy = false
	campaign_shop_scene = GameTransition.new()


func _init():
	_hk = {id = true, enter = true, restart_scene = true, shop_active = true, shop_key = true, cheat_skip_to_stage = true, player_collide = true, ground_height = true, bullet_blocked = true, grenade_collide = true, robot_ai = true, clamp_drop_pos = true, hud_status = true, radar_landmarks = true}


static func min_hold(t0):
	var rem = MIN_LOADING_MS - (Kit.now() - t0)
	if rem > 0.0:
		await Preload_.sleep_ms(rem)


static func begin_stage_transition(next_scene):
	if busy:
		return false
	busy = true
	pending_next = next_scene
	var _v1 = SceneMan.stage_no_of(SceneMan.active_scene)
	var stage_no = (_v1 if Kit.truthy(_v1) else maxf(1.0, Kit.or_(SceneMan.stage_no_of(next_scene), 2.0) - 1.0))
	Achv.complete_achievement_stage(stage_no)
	Game.game_over(true, "STAGE %s COMPLETE" % [Kit.s(stage_no)], {
		preserveCampaignSave = true, continueLabel = "CONTINUE",
		onContinue = func(): return SceneMan.set_scene(campaign_shop_scene, {}),
	})
	return true


static func campaign_jump_to_stage(n):
	if not Kit.is_integer(n) or n < 1.0 or n > 12.0:
		return null
	Sfx.stop_music()
	for i in range(St.robots.size() - 1, -1, -1):
		Robots.dispose_robot(St.robots[i])
		Rig.scene.remove(St.robots[i].get("mesh"))
	St.robots.clear()
	Robots.reset_robots_fx()
	St.clear_array(St.bullets, Rig.scene)
	St.clear_array(St.enemy_bullets, Rig.scene)
	St.clear_array(St.grenades, Rig.scene)
	St.clear_array(St.explosions, Rig.scene)
	St.clear_array(St.drops, Rig.scene)
	busy = false
	var target_scene = SceneMan.stage_scene_for(n)
	SceneMan.set_scene(target_scene, {fresh = true})
	return n


static func run_enter_shop():
	var t0 = Kit.now()
	St.set_paused(true)
	Preload_.show_loading()
	await Preload_.loading_step(25.0, "Reaching the field shop…")
	await Preload_.loading_step(65.0, "Reaching the field shop…")
	await Preload_.loading_step(100.0, "Ready!")
	await min_hold(t0)
	Preload_.hide_loading()
	var next_stage = SceneMan.stage_no_of(pending_next)
	Shop.open_shop({
		mode = "campaign", head = "FIELD SHOP", stage = next_stage if next_stage > 0.0 else null,
		nextLabel = "Start Next Stage ▶", confirmHead = "START NEXT STAGE?",
		confirmMsg = "Finished gearing up? Start the next stage.", onNext = run_leave_shop,
	})


static func run_leave_shop():
	var t0 = Kit.now()
	Shop.close_shop()
	Preload_.show_loading()
	await Preload_.loading_step(8.0, "Loading next area…")
	SceneMan.set_scene(pending_next, {transition = true})
	busy = false
	await Preload_.loading_step(55.0, "Preparing the area…")
	await Preload_.loading_step(78.0, "Warming up…")
	for i in 3:
		await Preload_.loading_step(85.0 + i * 5.0, "Warming up…")
	await Preload_.loading_step(100.0, "Ready!")
	await min_hold(t0)
	Preload_.hide_loading()
	PauseMenu.show_start_prompt()


func id():
	return "campaign-shop"


func enter(_a0 = null):
	run_enter_shop()


func restart_scene():
	return SceneMan.stage_scene_for(1.0)


func shop_active():
	return true


func shop_key(key = null):
	if not Shop.is_shop_open():
		return false
	if key == " " or key == "enter":
		Shop.request_next_wave()
		return true
	return false


func cheat_skip_to_stage(n = null):
	return campaign_jump_to_stage(n)


func player_collide(_a0 = null, _a1 = null, _a2 = null, _a3 = null):
	pass


func ground_height(_a0 = null, _a1 = null, _a2 = null):
	return 0.0


func bullet_blocked(_a0 = null):
	return false


func grenade_collide(_a0 = null, _a1 = null, _a2 = null):
	pass


func robot_ai(_a0 = null, _a1 = null, _a2 = null):
	return {skip = true}


func clamp_drop_pos(x = null, z = null):
	return [x, z]


func hud_status():
	return "FIELD SHOP"


func radar_landmarks(_a0 = null):
	pass
