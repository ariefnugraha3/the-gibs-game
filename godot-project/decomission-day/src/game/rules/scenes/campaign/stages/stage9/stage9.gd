class_name GameStage9
extends "res://src/game/engine/scene_hooks.gd"

# port dari src/scenes/campaign/stages/stage9/index.js

const Barrels = preload("res://src/game/rules/entities/barrels.gd")
const CampCommon = preload("res://src/game/rules/scenes/campaign/utility/camp_common.gd")
const Cfg = preload("res://src/game/engine/cfg.gd")
const Cityscape = preload("res://src/game/rules/scenes/campaign/utility/cityscape.gd")
const Crates = preload("res://src/game/rules/entities/crates.gd")
const Drops = preload("res://src/game/rules/entities/drops.gd")
const Hud = preload("res://src/game/engine/hud.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Lighting = preload("res://src/game/engine/lighting.gd")
const Rig = preload("res://src/game/engine/rig.gd")
const SaveGame = preload("res://src/game/engine/save_game.gd")
const SceneMan = preload("res://src/game/rules/core/scene_man.gd")
const Sfx = preload("res://src/game/engine/sfx.gd")
const Stage9Front = preload("res://src/game/rules/scenes/campaign/stages/stage9/stage9_front.gd")
const Stage9FuelDefense = preload("res://src/game/rules/scenes/campaign/stages/stage9/stage9_fuel_defense.gd")
const Stage9Interior = preload("res://src/game/rules/scenes/campaign/stages/stage9/stage9_interior.gd")
const Stage9Runway = preload("res://src/game/rules/scenes/campaign/stages/stage9/stage9_runway.gd")
const Stage9Runtime = preload("res://src/game/rules/scenes/campaign/stages/stage9/stage9_runtime.gd")
const Stage9World = preload("res://src/game/rules/scenes/campaign/stages/stage9/stage9_world.gd")
const Transition = preload("res://src/game/rules/scenes/campaign/utility/transition.gd")

static var stage9_scene = null


static func _boot():
	stage9_scene = GameStage9.new()


func _init():
	_hk = {id = true, lights_key = true, enter = true, exit = true, restart_scene = true, cheat_skip_to_stage = true, cheat_skip_to_chapter = true, award_kill = true, update_mode = true, player_collide = true, ground_height = true, cam_offset = true, bullet_blocked = true, blast_blocked = true, robot_structure_claw = true, enemy_bullet_hit_structure = true, grenade_collide = true, robot_ai = true, clamp_robot = true, clamp_drop_pos = true, hud_status = true, radar_landmarks = true, count_stage_robots = true}


static func active_sub():
	return Kit.or_(Stage9Runtime.sub, Stage9Front.front_scene)


static func place_supplies():
	var placements = Stage9World.stage9_supply_placements()
	var c = Cfg.data.campaign.stage9
	for p in Kit.slice(placements.get("crates"), 0.0, c.get("lootboxCount")):
		Crates.spawn_crate(p.x, p.z, 0.0)
	for p in placements.get("barrels"):
		Barrels.spawn_barrel(p.x, p.z, 0.0)
	for p in placements.get("drops"):
		if p.get("type") == "ammo":
			Drops.spawn_ammo_drop(p.x, p.z, p.get("weapon"), 1000000000.0)
		else:
			Drops.spawn_medkit_drop(p.x, p.z, 1000000000.0)


static func reset_stage():
	Stage9Runtime.reset_stage9_runtime()
	Stage9Runtime.set_stage9_completion_hook(func(_a0 = null, _a1 = null, _a2 = null, _a3 = null, _a4 = null): return Transition.begin_stage_transition(SceneMan.stage_scene_for(10.0)))
	Stage9FuelDefense.reset_stage9_fuel_defense()
	Stage9World.stage9_set_fuel_pump_on(false)
	Stage9World.stage9_set_markers([])
	Stage9World.reset_stage9_occluders()
	Stage9World.stage9_update_world(0.0, 0.0, 0.0, false, 0.0)


func id():
	return "campaign-9"


func lights_key():
	return "campaign-9"


func enter(_a0 = null):
	SaveGame.save_campaign_stage(9.0)
	Stage9World.ensure_stage9_world()
	Stage9Runtime.set_stage9_completion_hook(func(_a0 = null, _a1 = null, _a2 = null, _a3 = null, _a4 = null): return Transition.begin_stage_transition(SceneMan.stage_scene_for(10.0)))
	Stage9Runtime.clear_stage9_robots()
	Crates.reset_crates()
	Barrels.reset_barrels()
	reset_stage()
	place_supplies()
	Lighting.apply_light_preset(Rig.scene, "night")
	Cityscape.enter_city_env(Stage9World.S9_EXTERIOR_ENV)
	Stage9Runtime.enter_stage9_sub(Stage9Front.front_scene, {fade = false})
	Hud.update_ui()


func exit():
	if active_sub():
		active_sub().exit()
	Stage9Runtime.reset_stage9_dialogue()
	if Stage9Runtime.cine:
		Stage9Runtime.cleanup_stage9_cine(0.0)
	Stage9World.stage9_set_markers([])
	Sfx.stop_music()


func restart_scene():
	return SceneMan.stage_scene_for(1.0)


func cheat_skip_to_stage(n = null):
	return Transition.campaign_jump_to_stage(n)


func cheat_skip_to_chapter(n = null):
	if not Kit.is_integer(n) or n < 1.0 or n > 3.0:
		return null
	if active_sub():
		active_sub().exit()
	Stage9Runtime.clear_stage9_robots()
	if Stage9Runtime.cine:
		Stage9Runtime.cleanup_stage9_cine(0.0)
	Stage9Runtime.reset_stage9_runtime()
	Stage9Runtime.set_stage9_completion_hook(func(_a0 = null, _a1 = null, _a2 = null, _a3 = null, _a4 = null): return Transition.begin_stage_transition(SceneMan.stage_scene_for(10.0)))
	Stage9FuelDefense.reset_stage9_fuel_defense()
	Stage9World.stage9_set_fuel_pump_on(false)
	Stage9World.stage9_set_markers([])
	Stage9World.reset_stage9_occluders()
	if int(n) == 1:
		Cityscape.enter_city_env(Stage9World.S9_EXTERIOR_ENV)
		Stage9Runtime.enter_stage9_sub(Stage9Front.front_scene, {fade = false})
	elif int(n) == 2:
		Stage9Runtime.set_stage9_phase("interiorCheckin")
		Stage9Runtime.enter_stage9_sub(Stage9Interior.interior_scene, {fade = false})
	else:
		Stage9Runtime.set_stage9_phase("runwayApron")
		Stage9Runtime.enter_stage9_sub(Stage9Runway.runway_scene, {fade = false})
	Hud.update_ui()
	return n


func award_kill(_a0 = null):
	return CampCommon.campaign_award_kill(_a0)


func update_mode(dt = null, _a1 = null):
	Stage9Runtime.add_stage9_time(dt)
	Stage9Runtime.update_stage9_sub_fade()
	Stage9Runtime.update_stage9_dialogue(dt)
	active_sub().update_mode(dt)
	Hud.update_ui()


func player_collide(pos = null, old_x = null, old_z = null, feet_y = null):
	active_sub().player_collide(pos, old_x, old_z, feet_y)


func ground_height(x = null, z = null, feet_y = null):
	return active_sub().ground_height(x, z, feet_y)


func cam_offset():
	return Kit.or_(active_sub().cam_offset(), null)


func bullet_blocked(b = null):
	return active_sub().bullet_blocked(b)


func blast_blocked(x0 = null, z0 = null, x1 = null, z1 = null, y = 0.0):
	if y == null:
		y = 0.0
	return active_sub().blast_blocked(x0, z0, x1, z1, y)


func robot_structure_claw(robot = null):
	active_sub().robot_structure_claw(robot)


func enemy_bullet_hit_structure(dmg = null, pos = null):
	active_sub().enemy_bullet_hit_structure(dmg, pos)


func grenade_collide(g = null, old_x = null, old_z = null):
	active_sub().grenade_collide(g, old_x, old_z)


func robot_ai(robot = null, dt = null, step_ = null):
	return active_sub().robot_ai(robot, dt, step_)


func clamp_robot(robot = null, old_x = null, old_z = null):
	active_sub().clamp_robot(robot, old_x, old_z)


func clamp_drop_pos(x = null, z = null):
	return active_sub().clamp_drop_pos(x, z)


func hud_status():
	return active_sub().hud_status()


func radar_landmarks(plot = null):
	active_sub().radar_landmarks(plot)


func count_stage_robots():
	return CampCommon.count_stage_robots(9.0)
