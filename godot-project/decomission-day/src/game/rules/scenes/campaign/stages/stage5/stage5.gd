class_name GameStage5
extends "res://src/game/engine/scene_hooks.gd"

# port dari src/scenes/campaign/stages/stage5/index.js

const Avatar = preload("res://src/game/rules/entities/avatar.gd")
const Barrels = preload("res://src/game/rules/entities/barrels.gd")
const CampCommon = preload("res://src/game/rules/scenes/campaign/utility/camp_common.gd")
const Cfg = preload("res://src/game/engine/cfg.gd")
const Cityscape = preload("res://src/game/rules/scenes/campaign/utility/cityscape.gd")
const Crates = preload("res://src/game/rules/entities/crates.gd")
const Departure = preload("res://src/game/rules/scenes/campaign/cutscenes/stage5/departure.gd")
const Dom = preload("res://src/game/engine/dom.gd")
const Finish = preload("res://src/game/rules/scenes/campaign/cutscenes/stage5/finish.gd")
const Hud = preload("res://src/game/engine/hud.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Lighting = preload("res://src/game/engine/lighting.gd")
const Rig = preload("res://src/game/engine/rig.gd")
const Robots = preload("res://src/game/rules/entities/robots.gd")
const SaveGame = preload("res://src/game/engine/save_game.gd")
const SceneMan = preload("res://src/game/rules/core/scene_man.gd")
const St = preload("res://src/game/rules/core/st.gd")
const Stage5Highway = preload("res://src/game/rules/scenes/campaign/stages/stage5/stage5_highway.gd")
const Stage5Journey = preload("res://src/game/rules/scenes/campaign/stages/stage5/stage5_journey.gd")
const Stage5Runtime = preload("res://src/game/rules/scenes/campaign/stages/stage5/stage5_runtime.gd")
const Stage5Station = preload("res://src/game/rules/scenes/campaign/stages/stage5/stage5_station.gd")
const Stage5World = preload("res://src/game/rules/scenes/campaign/stages/stage5/stage5_world.gd")
const Transition = preload("res://src/game/rules/scenes/campaign/utility/transition.gd")

static var RIDE_PHASES = null
static var stage5_scene = null


static func _boot():
	RIDE_PHASES = ["departure", "ride", "arrival"]
	stage5_scene = GameStage5.new()


func _init():
	_hk = {id = true, lights_key = true, enter = true, exit = true, restart_scene = true, cheat_skip_to_stage = true, cheat_skip_to_chapter = true, award_kill = true, update_mode = true, player_collide = true, ground_height = true, cam_offset = true, bullet_blocked = true, blast_blocked = true, grenade_collide = true, robot_ai = true, clamp_robot = true, clamp_drop_pos = true, hud_status = true, radar_landmarks = true}


static func active_sub():
	return Kit.or_(Stage5Runtime.sub, Stage5Station.station_scene)


static func reset_stage():
	Stage5Runtime.set_phase("opening")
	Stage5Runtime.set_complete(false)
	Stage5Runtime.reset_ride()
	Stage5Station.reset_station()
	Departure.reset_departure()
	Stage5Journey.reset_journey()
	Finish.reset_finish()
	Stage5Runtime.reset_sub()
	Stage5Runtime.stop_train_loop()
	Stage5Runtime.cleanup_cine()
	Stage5Runtime.reset_dialogue()
	Stage5Runtime.reset_enemy_train()
	Stage5Highway.reset_highway()
	Stage5World.reset_world_visual()


func id():
	return "campaign-5"


func lights_key():
	return "campaign-5"


func enter(_a0 = null):
	SaveGame.save_campaign_stage(5.0)
	Stage5World.ensure_world()
	for i in range(St.robots.size() - 1, -1, -1):
		Robots.dispose_robot(St.robots[i])
		Rig.scene.remove(St.robots[i].get("mesh"))
		St.robots.remove_at(i)
	Crates.reset_crates()
	Barrels.reset_barrels()
	reset_stage()
	Lighting.apply_light_preset(Rig.scene, "night")
	Cityscape.enter_city_env()
	Rig.camera.position = Vector3(Stage5World.S5_START.x, Cfg.data.player.eyeHeight, Stage5World.S5_START.z)
	Rig.camera.quaternion = Quaternion(0.0, -0.7071, 0.0, 0.7071)
	St.player.vy = 0.0
	St.player.onGround = true
	Stage5Runtime.enter_sub(Stage5Station.station_scene, {fade = false})
	Hud.update_ui()


func exit():
	Stage5Runtime.reset_dialogue()
	Dom.hide_boss_hud()
	if Stage5Runtime.cine:
		Stage5Runtime.cleanup_cine(0.0)
	Stage5Runtime.stop_train_loop()
	Avatar.set_avatar_carried(false)
	Avatar.set_avatar_radio_pose(false)


func restart_scene():
	return SceneMan.stage_scene_for(1.0)


func cheat_skip_to_stage(n = null):
	return Transition.campaign_jump_to_stage(n)


func cheat_skip_to_chapter(n = null):
	if not Kit.is_integer(n) or n < 1.0 or n > 2.0:
		return null
	for i in range(St.robots.size() - 1, -1, -1):
		Robots.dispose_robot(St.robots[i])
		Rig.scene.remove(St.robots[i].get("mesh"))
		St.robots.remove_at(i)
	Crates.reset_crates()
	Barrels.reset_barrels()
	reset_stage()
	Avatar.set_avatar_carried(false)
	Avatar.set_avatar_radio_pose(false)
	if int(n) == 1:
		Rig.camera.position = Vector3(Stage5World.S5_START.x, Cfg.data.player.eyeHeight, Stage5World.S5_START.z)
		Rig.camera.quaternion = Quaternion(0.0, -0.7071, 0.0, 0.7071)
		St.player.vy = 0.0
		St.player.onGround = true
		Stage5Runtime.enter_sub(Stage5Station.station_scene, {fade = false})
	else:
		Stage5World.reset_board_door()
		Stage5Runtime.enter_sub(Stage5Journey.journey_scene, {fade = false})
		Stage5Runtime.start_train_loop()
	Hud.update_ui()
	return n


func award_kill(_a0 = null):
	return CampCommon.campaign_award_kill(_a0)


func update_mode(dt = null, _a1 = null):
	Stage5Runtime.update_sub_fade()
	Stage5Runtime.update_dialogue(dt)
	active_sub().update_mode(dt)
	Hud.update_ui()


func player_collide(pos = null, old_x = null, old_z = null, feet_y = null):
	active_sub().player_collide(pos, old_x, old_z, feet_y)


func ground_height(x = null, z = null, feet_y = null):
	return active_sub().ground_height(x, z, feet_y)


func cam_offset():
	return Stage5Runtime.cine_cam if Stage5Runtime.cine else null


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
