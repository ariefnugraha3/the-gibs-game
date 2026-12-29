class_name GameStage6
extends "res://src/game/engine/scene_hooks.gd"

# port dari src/scenes/campaign/stages/stage6/index.js

const CampCommon = preload("res://src/game/rules/scenes/campaign/utility/camp_common.gd")
const Cfg = preload("res://src/game/engine/cfg.gd")
const Cityscape = preload("res://src/game/rules/scenes/campaign/utility/cityscape.gd")
const Crates = preload("res://src/game/rules/entities/crates.gd")
const Dom = preload("res://src/game/engine/dom.gd")
const Hud = preload("res://src/game/engine/hud.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Lighting = preload("res://src/game/engine/lighting.gd")
const Rig = preload("res://src/game/engine/rig.gd")
const SaveGame = preload("res://src/game/engine/save_game.gd")
const SceneMan = preload("res://src/game/rules/core/scene_man.gd")
const St = preload("res://src/game/rules/core/st.gd")
const Stage6Arrival = preload("res://src/game/rules/scenes/campaign/stages/stage6/stage6_arrival.gd")
const Stage6Hq = preload("res://src/game/rules/scenes/campaign/stages/stage6/stage6_hq.gd")
const Stage6HqWorld = preload("res://src/game/rules/scenes/campaign/stages/stage6/stage6_hq_world.gd")
const Stage6Runtime = preload("res://src/game/rules/scenes/campaign/stages/stage6/stage6_runtime.gd")
const Stage6World = preload("res://src/game/rules/scenes/campaign/stages/stage6/stage6_world.gd")
const Transition = preload("res://src/game/rules/scenes/campaign/utility/transition.gd")

static var worlds_ready = null
static var stage6_scene = null


static func _boot():
	worlds_ready = false
	stage6_scene = GameStage6.new()


func _init():
	_hk = {id = true, lights_key = true, enter = true, exit = true, restart_scene = true, cheat_skip_to_stage = true, cheat_skip_to_chapter = true, award_kill = true, update_mode = true, player_collide = true, ground_height = true, cam_offset = true, bullet_blocked = true, blast_blocked = true, grenade_collide = true, robot_ai = true, clamp_robot = true, clamp_drop_pos = true, hud_status = true, radar_landmarks = true}


static func ensure_world():
	if worlds_ready:
		return
	worlds_ready = true
	Stage6World.ensure_world(Rig.scene)
	Stage6HqWorld.ensure_hq_world(Rig.scene)


static func active_sub():
	return Kit.or_(Stage6Runtime.sub, Stage6Arrival.arrival_scene)


static func reset_stage():
	Stage6Runtime.set_phase("opening")
	Stage6Runtime.set_complete(false)
	Stage6Arrival.reset_arrival()
	Stage6Hq.reset_hq()
	Stage6Runtime.reset_sub()
	Stage6Runtime.cleanup_cine()
	Stage6Runtime.reset_dialogue()
	Dom.hide_download_bar()


func id():
	return "campaign-6"


func lights_key():
	return "campaign-6"


func enter(_a0 = null):
	SaveGame.save_campaign_stage(6.0)
	ensure_world()
	Stage6Runtime.clear_stage_robots()
	Crates.reset_crates()
	reset_stage()
	Lighting.apply_light_preset(Rig.scene, "night")
	Cityscape.enter_city_env()
	Rig.camera.position = Vector3(Stage6World.S6_START.x, Cfg.data.player.eyeHeight, Stage6World.S6_START.z)
	Rig.camera.quaternion = Quaternion(0.0, -0.7071, 0.0, 0.7071)
	St.player.vy = 0.0
	St.player.onGround = true
	Stage6Runtime.enter_sub(Stage6Arrival.arrival_scene, {fade = false})
	Hud.update_ui()


func exit():
	Stage6Runtime.reset_dialogue()
	Dom.hide_download_bar()
	if Stage6Runtime.sub and Stage6Runtime.sub.has_hook("exit"):
		Stage6Runtime.sub.exit()
	Stage6Runtime.reset_sub()
	if Stage6Runtime.cine:
		Stage6Runtime.cleanup_cine(0.0)


func restart_scene():
	return SceneMan.stage_scene_for(1.0)


func cheat_skip_to_stage(n = null):
	return Transition.campaign_jump_to_stage(n)


func cheat_skip_to_chapter(n = null):
	if not Kit.is_integer(n) or n < 1.0 or n > 2.0:
		return null
	if Stage6Runtime.sub and Stage6Runtime.sub.has_hook("exit"):
		Stage6Runtime.sub.exit()
	Stage6Runtime.clear_stage_robots()
	Crates.reset_crates()
	reset_stage()
	if int(n) == 1:
		Rig.camera.position = Vector3(Stage6World.S6_START.x, Cfg.data.player.eyeHeight, Stage6World.S6_START.z)
		Rig.camera.quaternion = Quaternion(0.0, -0.7071, 0.0, 0.7071)
		St.player.vy = 0.0
		St.player.onGround = true
		Stage6Runtime.enter_sub(Stage6Arrival.arrival_scene, {fade = false})
	else:
		Stage6Runtime.enter_sub(Stage6Hq.hq_scene, {fade = false})
	Hud.update_ui()
	return n


func award_kill(_a0 = null):
	return CampCommon.campaign_award_kill(_a0)


func update_mode(dt = null, _a1 = null):
	var loading = Stage6Runtime.update_sub_fade()
	Stage6Runtime.update_dialogue(dt)
	if loading:
		Hud.update_ui()
		return
	active_sub().update_mode(dt)
	Hud.update_ui()


func player_collide(pos = null, old_x = null, old_z = null, feet_y = null):
	active_sub().player_collide(pos, old_x, old_z, feet_y)


func ground_height(x = null, z = null, feet_y = null):
	return active_sub().ground_height(x, z, feet_y)


func cam_offset():
	return Stage6Runtime.cine_cam if Stage6Runtime.cine else null


func bullet_blocked(b = null):
	return active_sub().bullet_blocked(b)


func blast_blocked(x0 = null, z0 = null, x1 = null, z1 = null, y = 0.0):
	if y == null:
		y = 0.0
	return active_sub().blast_blocked(x0, z0, x1, z1, y)


func grenade_collide(g = null, old_x = null, old_z = null):
	active_sub().grenade_collide(g, old_x, old_z)


func robot_ai(z = null, dt = null, step_ = null):
	return active_sub().robot_ai(z, dt, step_)


func clamp_robot(z = null, old_x = null, old_z = null):
	active_sub().clamp_robot(z, old_x, old_z)


func clamp_drop_pos(x = null, z = null):
	return active_sub().clamp_drop_pos(x, z)


func hud_status():
	return active_sub().hud_status()


func radar_landmarks(plot = null):
	active_sub().radar_landmarks(plot)
