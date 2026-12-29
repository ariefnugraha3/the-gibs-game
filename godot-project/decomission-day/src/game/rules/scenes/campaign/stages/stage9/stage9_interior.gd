class_name GameStage9Interior
extends "res://src/game/engine/scene_hooks.gd"

# port dari src/scenes/campaign/stages/stage9/interior.js

const Barrels = preload("res://src/game/rules/entities/barrels.gd")
const CampCommon = preload("res://src/game/rules/scenes/campaign/utility/camp_common.gd")
const Cfg = preload("res://src/game/engine/cfg.gd")
const Cityscape = preload("res://src/game/rules/scenes/campaign/utility/cityscape.gd")
const Coll = preload("res://src/game/engine/coll.gd")
const Crates = preload("res://src/game/rules/entities/crates.gd")
const Dom = preload("res://src/game/engine/dom.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Lighting = preload("res://src/game/engine/lighting.gd")
const Rig = preload("res://src/game/engine/rig.gd")
const St = preload("res://src/game/rules/core/st.gd")
const Stage9Runtime = preload("res://src/game/rules/scenes/campaign/stages/stage9/stage9_runtime.gd")
const Stage9Runway = preload("res://src/game/rules/scenes/campaign/stages/stage9/stage9_runway.gd")
const Stage9World = preload("res://src/game/rules/scenes/campaign/stages/stage9/stage9_world.gd")
const V3 = preload("res://src/game/engine/v3.gd")
const WorldReg = preload("res://src/game/engine/world_reg.gd")

static var interior_scene = null


static func _boot():
	interior_scene = GameStage9Interior.new()


func _init():
	_hk = {id = true, chapter = true, enter = true, exit = true, update_mode = true, player_collide = true, ground_height = true, cam_offset = true, bullet_blocked = true, blast_blocked = true, grenade_collide = true, robot_ai = true, clamp_robot = true, clamp_drop_pos = true, hud_status = true, radar_landmarks = true}


static func near(p, r):
	return Kit.hypot(Rig.camera.position.x - p.x, Rig.camera.position.z - p.z) <= r


static func interior_hostiles():
	return Stage9Runtime.stage9_encounter_count("interiorCheckin") + Stage9Runtime.stage9_encounter_count("interiorConcourse")


static func update_progress():
	var range_ = Cfg.data.campaign.stage9.interactionRange
	if Stage9Runtime.phase == "interiorCheckin" and near(Stage9World.S9_INTERIOR_CHECKPOINT, range_ * 2.0):
		Stage9Runtime.set_stage9_phase("interiorConcourse")
		Stage9World.stage9_set_markers(["buildingExit"])
		Stage9Runtime.spawn_stage9_encounter("interiorConcourse", Cfg.data.campaign.stage9.encounters.interiorConcourse, false, {accept = Stage9World.stage9_interior_waiting_area_at})
		var woken = Stage9Runtime.alert_stage9_encounter("interiorCheckin")
		if woken:
			Stage9Runtime.queue_stage9_dialogue("concourseAlarm")
			Dom.show_stage_msg("ALARM — %s HOSTILES CONVERGING FROM CHECK-IN" % [Kit.s(woken)], 4600.0)
		else:
			Dom.show_stage_msg("CHECK-IN CLEAR — FIGHT THROUGH THE CONCOURSE", 4600.0)
	elif Stage9Runtime.phase == "interiorConcourse" and interior_hostiles() == 0.0 and near(Stage9World.S9_BUILDING_EXIT, range_):
		Stage9Runtime.set_stage9_phase("runwayApron")
		Stage9Runtime.enter_stage9_sub(Stage9Runway.runway_scene)


func id():
	return "campaign-9-interior"


func chapter():
	return 2.0


func enter(_a0 = null):
	Stage9World.set_stage9_world_chapter("interior")
	WorldReg.set_active_campaign_world_roots(Stage9World.S9_INTERIOR_KEY)
	Lighting.set_active_stage_lights(Stage9World.S9_INTERIOR_KEY)
	Cityscape.enter_city_env(Stage9World.S9_INTERIOR_ENV)
	Rig.camera.position = Vector3(Stage9World.S9_BUILDING_START.x, Cfg.data.player.eyeHeight, Stage9World.S9_BUILDING_START.z)
	St.player.vy = 0.0
	St.player.onGround = true
	Stage9World.stage9_set_markers(["interiorCheckpoint"])
	Stage9Runtime.spawn_stage9_encounter("interiorCheckin", Cfg.data.campaign.stage9.encounters.interiorCheckin, false, {accept = func(x = null, z = null): return Stage9World.stage9_interior_wave1_area_at(x, z) == "counter"})
	Stage9Runtime.queue_stage9_dialogue("buildingEntry")
	Dom.show_stage_msg("CHAPTER 2 — CLEAR CHECK-IN AND REACH SECURITY", 4800.0)


func exit():
	Stage9World.stage9_set_markers([])


func update_mode(dt = null, _a1 = null):
	Stage9World.stage9_update_world(dt, Stage9Runtime.stage_elapsed, 0.0, false, 0.0)
	update_progress()


func player_collide(pos = null, old_x = null, old_z = null, feet_y = null):
	Coll.slide_walk(Stage9World.stage9_interior_walkable, pos, old_x, old_z, St.player.get("radius"))
	Stage9World.stage9_resolve(pos, St.player.get("radius"), feet_y)
	Crates.resolve_crate_block(pos, St.player.get("radius"))
	Barrels.resolve_barrel_block(pos, St.player.get("radius"))
	Coll.slide_walk(Stage9World.stage9_interior_walkable, pos, old_x, old_z, St.player.get("radius"))
	if St.player.get("onGround"):
		pos.y = Cfg.data.player.eyeHeight
		St.player.vy = 0.0


func ground_height(_a0 = null, _a1 = null, _a2 = null):
	return 0.0


func cam_offset():
	return null


func bullet_blocked(b = null):
	return Stage9World.stage9_seg_hits_wall(b.get("px"), b.get("pz"), b.get("mesh").position.x, b.get("mesh").position.z, b.get("mesh").position.y)


func blast_blocked(_a0 = null, _a1 = null, _a2 = null, _a3 = null, _a4 = null):
	return Stage9World.stage9_seg_hits_wall(_a0, _a1, _a2, _a3, _a4)


func grenade_collide(g = null, old_x = null, old_z = null):
	if not Stage9World.stage9_interior_walkable(g.get("mesh").position.x, g.get("mesh").position.z, 2.0):
		g.mesh.position.x = old_x
		g.mesh.position.z = old_z
		g.vx *= -0.4
		g.vz *= -0.4
	var _p1 := V3.of(g.mesh.position)
	Stage9World.stage9_resolve(_p1, 2.0, 0.0)
	g.mesh.position = _p1.v()


var _ai_cfg: Dictionary = {}
var _clamp_cfg: Dictionary = {}


static func _s9i_los(x0 = null, z0 = null, x1 = null, z1 = null):
	return not Stage9World.stage9_seg_hits_wall(x0, z0, x1, z1, 8.0)


func robot_ai(robot = null, dt = null, step_ = null):
	if robot.get("stage") != 9.0:
		return {skip = true}
	var nav = Stage9World.stage9_nav_grid("interior")
	if _ai_cfg.is_empty() or _ai_cfg.get("nav") != nav:
		_ai_cfg = {
			walkable = Stage9World.stage9_interior_walkable, resolve = Stage9World.stage9_resolve,
			nav = nav, activate = Stage9Runtime.stage9_robot_in_view, los = _s9i_los,
		}
	return CampCommon.campaign_robot_ai(robot, dt, step_, _ai_cfg)


func clamp_robot(robot = null, old_x = null, old_z = null):
	if _clamp_cfg.is_empty():
		_clamp_cfg = {walkable = Stage9World.stage9_interior_walkable, resolve = Stage9World.stage9_resolve}
	CampCommon.campaign_clamp_robot(robot, old_x, old_z, _clamp_cfg)


func clamp_drop_pos(x = null, z = null):
	if Stage9World.stage9_interior_walkable(x, z, 2.0) and not Stage9World.stage9_blocked_at(x, z, 2.0):
		return [x, z, 0.0]
	var nx = maxf(Stage9World.S9_INTERIOR_BOUNDS.get("x0") + 18.0, minf(Stage9World.S9_INTERIOR_BOUNDS.get("x1") - 18.0, x))
	var nz = maxf(Stage9World.S9_INTERIOR_BOUNDS.get("z0") + 18.0, minf(Stage9World.S9_INTERIOR_BOUNDS.get("z1") - 18.0, z))
	return [nx, nz, 0.0]


func hud_status():
	if Stage9Runtime.phase == "interiorCheckin":
		return "Reach security"
	return "Cross the concourse"


func radar_landmarks(plot = null):
	var p = Stage9World.S9_INTERIOR_CHECKPOINT if Stage9Runtime.phase == "interiorCheckin" else Stage9World.S9_BUILDING_EXIT
	plot.call(p.x - Rig.camera.position.x, p.z - Rig.camera.position.z, "#ffb03b", 5.0, true)
