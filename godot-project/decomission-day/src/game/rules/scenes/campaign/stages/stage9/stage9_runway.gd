class_name GameStage9Runway
extends "res://src/game/engine/scene_hooks.gd"

# port dari src/scenes/campaign/stages/stage9/runway.js

const Avatar = preload("res://src/game/rules/entities/avatar.gd")
const Barrels = preload("res://src/game/rules/entities/barrels.gd")
const CampCommon = preload("res://src/game/rules/scenes/campaign/utility/camp_common.gd")
const Cfg = preload("res://src/game/engine/cfg.gd")
const Cityscape = preload("res://src/game/rules/scenes/campaign/utility/cityscape.gd")
const Coll = preload("res://src/game/engine/coll.gd")
const Crates = preload("res://src/game/rules/entities/crates.gd")
const Dom = preload("res://src/game/engine/dom.gd")
const Inp = preload("res://src/game/engine/inp.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Lighting = preload("res://src/game/engine/lighting.gd")
const Plr = preload("res://src/game/rules/entities/plr.gd")
const Rig = preload("res://src/game/engine/rig.gd")
const Sfx = preload("res://src/game/engine/sfx.gd")
const St = preload("res://src/game/rules/core/st.gd")
const Stage9FuelDefense = preload("res://src/game/rules/scenes/campaign/stages/stage9/stage9_fuel_defense.gd")
const Stage9Runtime = preload("res://src/game/rules/scenes/campaign/stages/stage9/stage9_runtime.gd")
const Stage9World = preload("res://src/game/rules/scenes/campaign/stages/stage9/stage9_world.gd")
const V3 = preload("res://src/game/engine/v3.gd")
const WorldReg = preload("res://src/game/engine/world_reg.gd")

static var cine_cam = null
static var runway_scene = null


static func _boot():
	cine_cam = Vector3(-205.0, 185.0, 215.0)
	runway_scene = GameStage9Runway.new()


func _init():
	_hk = {id = true, chapter = true, enter = true, exit = true, update_mode = true, player_collide = true, ground_height = true, cam_offset = true, bullet_blocked = true, blast_blocked = true, robot_structure_claw = true, enemy_bullet_hit_structure = true, grenade_collide = true, robot_ai = true, clamp_robot = true, clamp_drop_pos = true, hud_status = true, radar_landmarks = true}


static func near(p, r):
	return Kit.hypot(Rig.camera.position.x - p.x, Rig.camera.position.z - p.z) <= r


static func start_fuel_pump():
	if Stage9Runtime.phase != "fuelPump" or Stage9Runtime.fuel_pump_on or not near(Stage9World.S9_PUMP_STAND, Cfg.data.campaign.stage9.fuel.interactionRange):
		return
	Stage9Runtime.set_stage9_fuel_pump_on(true)
	Stage9Runtime.set_stage9_phase("fueling")
	Stage9World.stage9_set_fuel_pump_on(true)
	Stage9World.stage9_set_markers([])
	Stage9FuelDefense.begin_stage9_fuel_defense()
	Stage9Runtime.queue_stage9_dialogue("pumpStarted")
	Stage9Runtime.queue_stage9_dialogue("pumpDefense")
	Dom.show_stage_msg("FUEL PUMP ACTIVE — DEFEND THE PUMP AND THE AIRCRAFT", 4600.0)


static func finish_fueling():
	if Stage9Runtime.phase != "fueling" or Stage9Runtime.fuel_t < Cfg.data.campaign.stage9.fuel.durationSec:
		return
	Stage9Runtime.set_stage9_phase("board")
	Sfx.stop_ambient_loop("s9_pump")
	Stage9FuelDefense.end_stage9_fuel_defense()
	Stage9World.stage9_set_markers(["board"])
	Stage9Runtime.queue_stage9_dialogue("fuelFull")
	Dom.show_stage_msg("AIRCRAFT FUEL FULL — REACH THE TRANSPORT", 4600.0)


static func finish_takeoff(skipped = false):
	if Stage9Runtime.complete:
		return
	if skipped:
		Stage9Runtime.set_stage9_takeoff_time(Cfg.data.campaign.stage9.takeoffSec)
		Stage9World.stage9_update_world(0.0, Stage9Runtime.stage_elapsed, 1.0, Stage9Runtime.fuel_pump_on, 1.0)
	if Avatar.avatar_group:
		Avatar.avatar_group.visible = true
	Stage9Runtime.finish_stage9()


static func start_takeoff():
	if Stage9Runtime.phase != "board" or Stage9Runtime.cine or not Stage9World.stage9_at_board_area(Rig.camera.position.x, Rig.camera.position.z, St.player.get("radius")):
		return
	Stage9Runtime.set_stage9_phase("takeoff")
	Stage9Runtime.set_stage9_takeoff_time(0.0)
	Stage9World.stage9_set_markers([])
	Inp.release_inputs()
	Plr.clear_move_target()
	St.keys.d = false
	St.keys.s = St.keys.get("d")
	St.keys.a = St.keys.get("s")
	St.keys.w = St.keys.get("a")
	St.set_cinematic_active(true)
	Dom.set_cine_bars(true)
	Stage9Runtime.set_stage9_cine({kind = "takeoff", t = 0.0, shot = -1.0})
	if Avatar.avatar_group:
		Avatar.avatar_group.visible = false
	Stage9Runtime.queue_stage9_dialogue("departure")
	Sfx.play_sfx(Sfx.sfx_aircraft_takeoff, 0.82)
	Rig.set_cine_focus(Stage9World.stage9_transport().position.x, Stage9World.stage9_transport().position.z, true)
	Dom.show_cutscene_skip(func(): return finish_takeoff(true))


static func update_takeoff(dt):
	var next = minf(Cfg.data.campaign.stage9.takeoffSec, Stage9Runtime.takeoff_t + dt)
	Stage9Runtime.set_stage9_takeoff_time(next)
	var progress = next / Cfg.data.campaign.stage9.takeoffSec
	Stage9World.stage9_update_world(dt, Stage9Runtime.stage_elapsed, 1.0, Stage9Runtime.fuel_pump_on, progress)
	var aircraft = Stage9World.stage9_transport()
	var held_x = maxf(aircraft.position.x, Stage9World.S9_TAKEOFF.get("rotateX")) if Stage9World.S9_TAKEOFF.get("yaw", NAN) > PI * 0.5 else minf(aircraft.position.x, Stage9World.S9_TAKEOFF.get("rotateX"))
	Rig.set_cine_focus(held_x, aircraft.position.z)
	if next >= Cfg.data.campaign.stage9.takeoffSec:
		finish_takeoff(false)


static func update_fueling(dt):
	var rate = Stage9FuelDefense.update_stage9_fuel_defense(dt)
	if rate >= 0.0:
		Stage9Runtime.add_stage9_fuel(dt * rate)
	else:
		Stage9Runtime.set_stage9_fuel(Stage9Runtime.fuel_t + dt * rate)
	finish_fueling()


static func update_objective(dt):
	if Stage9Runtime.phase == "runwayApron" and spawn_gate_ready("runwayApron", Stage9World.S9_RUNWAY_CHECKPOINT):
		Stage9Runtime.set_stage9_phase("runwayAircraft")
		Stage9World.stage9_set_markers(["pump"])
		Stage9Runtime.spawn_stage9_encounter("runwayAircraft", Cfg.data.campaign.stage9.encounters.runwayAircraft, true)
		Dom.show_stage_msg("SERVICE YARD CLEAR — CROSS THE TAXIWAY", 4600.0)
	elif Stage9Runtime.phase == "runwayAircraft" and Stage9Runtime.stage9_encounter_count("runwayAircraft") == 0.0:
		Stage9Runtime.set_stage9_phase("fuelPump")
		Dom.show_stage_msg("AIRCRAFT STAND CLEAR — ACTIVATE THE FUEL PUMP", 4400.0)
	elif Stage9Runtime.phase == "fuelPump":
		start_fuel_pump()
	elif Stage9Runtime.phase == "fueling":
		update_fueling(dt)
	elif Stage9Runtime.phase == "board":
		start_takeoff()


static func spawn_gate_ready(name_, point):
	return Stage9Runtime.stage9_encounter_count(name_) == 0.0 and near(point, Cfg.data.campaign.stage9.interactionRange * 2.0)


static func robot_ctx():
	return {
		walkable = Stage9World.stage9_runway_walkable, resolve = Stage9World.stage9_resolve,
		nav = Stage9World.stage9_nav_grid("runway"),
		los = func(x0 = null, z0 = null, x1 = null, z1 = null): return not Stage9World.stage9_seg_hits_wall(x0, z0, x1, z1, 8.0),
	}


func id():
	return "campaign-9-runway"


func chapter():
	return 3.0


func enter(_a0 = null):
	Stage9World.set_stage9_world_chapter("runway")
	WorldReg.set_active_campaign_world_roots(Stage9World.S9_RUNWAY_KEY)
	Lighting.set_active_stage_lights(Stage9World.S9_RUNWAY_KEY)
	Cityscape.enter_city_env(Stage9World.S9_EXTERIOR_ENV)
	Rig.camera.position = Vector3(Stage9World.S9_RUNWAY_START.x, Cfg.data.player.eyeHeight, Stage9World.S9_RUNWAY_START.z)
	St.player.vy = 0.0
	St.player.onGround = true
	Stage9World.stage9_set_markers(["runwayCheckpoint"])
	Stage9Runtime.spawn_stage9_encounter("runwayApron", Cfg.data.campaign.stage9.encounters.runwayApron, true)
	Stage9Runtime.queue_stage9_dialogue("runwayEntry")
	Dom.show_stage_msg("CHAPTER 3 — CLEAR THE APRON SERVICE YARD", 4800.0)


func exit():
	Sfx.stop_ambient_loop("s9_pump")
	if Kit.g(Stage9Runtime.cine, "kind") == "takeoff":
		Stage9Runtime.cleanup_stage9_cine(0.0)
	if Avatar.avatar_group:
		Avatar.avatar_group.visible = true
	Stage9FuelDefense.end_stage9_fuel_defense()
	Stage9World.stage9_set_markers([])


func update_mode(dt = null, _a1 = null):
	if Kit.g(Stage9Runtime.cine, "kind") == "takeoff":
		Sfx.stop_ambient_loop("s9_pump")
		update_takeoff(dt)
	else:
		var pump_v := Sfx.proximity_vol(Stage9World.S9_PUMP_STAND.x, Stage9World.S9_PUMP_STAND.z, 280.0, 0.45) if Stage9Runtime.phase == "fueling" else 0.0
		Sfx.set_ambient_loop("s9_pump", Sfx.sfx_fuel_pump, pump_v)
		Stage9World.stage9_update_world(dt, Stage9Runtime.stage_elapsed, float(Stage9Runtime.fuel_t) / Cfg.data.campaign.stage9.fuel.durationSec if Cfg.data.campaign.stage9.fuel.durationSec > 0.0 else 1.0, Stage9Runtime.fuel_pump_on, 1.0 if Stage9Runtime.complete else 0.0)
		if not Stage9Runtime.complete:
			update_objective(dt)


func player_collide(pos = null, old_x = null, old_z = null, feet_y = null):
	Coll.slide_walk(Stage9World.stage9_runway_walkable, pos, old_x, old_z, St.player.get("radius"))
	Stage9World.stage9_resolve(pos, St.player.get("radius"), feet_y)
	Crates.resolve_crate_block(pos, St.player.get("radius"))
	Barrels.resolve_barrel_block(pos, St.player.get("radius"))
	Coll.slide_walk(Stage9World.stage9_runway_walkable, pos, old_x, old_z, St.player.get("radius"))
	if St.player.get("onGround"):
		pos.y = Cfg.data.player.eyeHeight
		St.player.vy = 0.0


func ground_height(_a0 = null, _a1 = null, _a2 = null):
	return 0.0


func cam_offset():
	return cine_cam if Stage9Runtime.cine else null


func bullet_blocked(b = null):
	if Stage9FuelDefense.stage9_fuel_defense_shot_blocked(b):
		return true
	return Stage9World.stage9_seg_hits_wall(b.get("px"), b.get("pz"), b.get("mesh").position.x, b.get("mesh").position.z, b.get("mesh").position.y)


func blast_blocked(_a0 = null, _a1 = null, _a2 = null, _a3 = null, _a4 = null):
	return Stage9World.stage9_seg_hits_wall(_a0, _a1, _a2, _a3, _a4)


func robot_structure_claw(_a0 = null):
	return Stage9FuelDefense.stage9_structure_claw(_a0)


func enemy_bullet_hit_structure(_a0 = null, _a1 = null):
	return Stage9FuelDefense.stage9_structure_shot(_a0, _a1)


func grenade_collide(g = null, old_x = null, old_z = null):
	if not Stage9World.stage9_runway_walkable(g.get("mesh").position.x, g.get("mesh").position.z, 2.0):
		g.mesh.position.x = old_x
		g.mesh.position.z = old_z
		g.vx *= -0.4
		g.vz *= -0.4
	var _p1 := V3.of(g.mesh.position)
	Stage9World.stage9_resolve(_p1, 2.0, 0.0)
	g.mesh.position = _p1.v()


func robot_ai(robot = null, dt = null, step_ = null):
	if robot.get("stage") != 9.0:
		return {skip = true}
	if Stage9Runtime.phase == "takeoff" or Stage9Runtime.phase == "complete":
		robot.state = "idle"
		robot.moving = false
		robot.aiming = false
		return {}
	var ctx = robot_ctx()
	var sabotage = Stage9FuelDefense.stage9_saboteur_ai(robot, dt, step_, ctx)
	if sabotage != null:
		return sabotage
	return CampCommon.campaign_robot_ai(robot, dt, step_, ctx)


func clamp_robot(robot = null, old_x = null, old_z = null):
	CampCommon.campaign_clamp_robot(robot, old_x, old_z, {walkable = Stage9World.stage9_runway_walkable, resolve = Stage9World.stage9_resolve})


func clamp_drop_pos(x = null, z = null):
	if Stage9World.stage9_runway_walkable(x, z, 2.0) and not Stage9World.stage9_blocked_at(x, z, 2.0):
		return [x, z, 0.0]
	var nx = maxf(Stage9World.S9_BOUNDS.get("x0") + 20.0, minf(Stage9World.S9_BOUNDS.get("x1") - 20.0, x))
	var nz = maxf(-285.0, minf(300.0, z))
	return [nx, nz, 0.0]


func hud_status():
	if Stage9Runtime.phase == "runwayApron":
		return "Cross the service yard"
	if Stage9Runtime.phase == "runwayAircraft":
		return "Secure the aircraft stand"
	if Stage9Runtime.phase == "fuelPump":
		return "Find the fuel pump marker and start fueling"
	if Stage9Runtime.phase == "fueling":
		return "Restore the fuel line and protect the aircraft" if Stage9FuelDefense.stage9_structure_down("pump") or Stage9FuelDefense.stage9_structure_down("aircraft") else "Protect the pump and aircraft while fueling"
	if Stage9Runtime.phase == "board":
		return "Reach the transport"
	if Stage9Runtime.phase == "takeoff":
		return "Hold through departure"
	return "Escape the airport"


func radar_landmarks(plot = null):
	var p = Stage9World.S9_RUNWAY_CHECKPOINT if Stage9Runtime.phase == "runwayApron" else Stage9World.S9_AIRCRAFT if Stage9Runtime.phase == "board" else Stage9World.S9_PUMP if Stage9Runtime.phase == "fueling" else Stage9World.S9_PUMP_STAND
	if not Stage9Runtime.complete:
		plot.call(p.x - Rig.camera.position.x, p.z - Rig.camera.position.z, "#ffb03b", 5.0, true)
