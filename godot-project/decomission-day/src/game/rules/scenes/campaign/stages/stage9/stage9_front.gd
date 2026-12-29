class_name GameStage9Front
extends "res://src/game/engine/scene_hooks.gd"

# port dari src/scenes/campaign/stages/stage9/front.js

const AsciiCine = preload("res://src/game/engine/ascii_cine.gd")
const Barrels = preload("res://src/game/rules/entities/barrels.gd")
const CampCommon = preload("res://src/game/rules/scenes/campaign/utility/camp_common.gd")
const Cfg = preload("res://src/game/engine/cfg.gd")
const Coll = preload("res://src/game/engine/coll.gd")
const Crates = preload("res://src/game/rules/entities/crates.gd")
const Dom = preload("res://src/game/engine/dom.gd")
const Inp = preload("res://src/game/engine/inp.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Lighting = preload("res://src/game/engine/lighting.gd")
const Plr = preload("res://src/game/rules/entities/plr.gd")
const Rig = preload("res://src/game/engine/rig.gd")
const St = preload("res://src/game/rules/core/st.gd")
const Stage9Interior = preload("res://src/game/rules/scenes/campaign/stages/stage9/stage9_interior.gd")
const Stage9Runtime = preload("res://src/game/rules/scenes/campaign/stages/stage9/stage9_runtime.gd")
const Stage9World = preload("res://src/game/rules/scenes/campaign/stages/stage9/stage9_world.gd")
const V3 = preload("res://src/game/engine/v3.gd")
const WorldReg = preload("res://src/game/engine/world_reg.gd")

const OPENING_SHOTS := {openingCommand = "air_field", openingGibran = "air_transport"}

static var front_scene = null


static func _boot():
	front_scene = GameStage9Front.new()


func _init():
	_hk = {id = true, chapter = true, enter = true, exit = true, update_mode = true, player_collide = true, ground_height = true, bullet_blocked = true, blast_blocked = true, grenade_collide = true, robot_ai = true, clamp_robot = true, clamp_drop_pos = true, hud_status = true, radar_landmarks = true}


static func near(p, r):
	return Kit.hypot(Rig.camera.position.x - p.x, Rig.camera.position.z - p.z) <= r


static func move_player_to(p):
	Rig.camera.position = Vector3(p.x, Cfg.data.player.eyeHeight, p.z)
	St.player.vy = 0.0
	St.player.onGround = true


static func finish_opening(skipped = false):
	if not Stage9Runtime.cine or Stage9Runtime.cine.get("kind") != "opening":
		return
	if skipped:
		Stage9Runtime.reset_stage9_dialogue()
	AsciiCine.close(AsciiCine.LEAVE_SEC)
	Stage9Runtime.cleanup_stage9_cine(Cfg.data.campaign.stage9.fadeSec)
	Stage9Runtime.set_stage9_phase("frontRoad")
	Stage9World.stage9_set_markers([])
	Stage9Runtime.queue_stage9_dialogue("outsideCommand")
	Dom.show_stage_msg("CHAPTER 1 — BREAK THROUGH THE TOLL ACCESS", 4800.0)


static func start_opening():
	Inp.release_inputs()
	Plr.clear_move_target()
	St.keys.d = false
	St.keys.s = St.keys.get("d")
	St.keys.a = St.keys.get("s")
	St.keys.w = St.keys.get("a")
	St.set_cinematic_active(true)
	Dom.set_cine_bars(true)
	Dom.set_cine_fade(1.0, 0.0)
	Dom.set_cine_fade(0.0, Cfg.data.campaign.stage9.fadeSec)
	Stage9Runtime.set_stage9_cine({kind = "opening", t = 0.0})
	AsciiCine.start("campaign", ["air_field", "air_transport"], AsciiCine.shot_sec(OPENING_SHOTS, Cfg.data.dialogue.campaign.stage9.lines, "air_field"))
	Stage9Runtime.queue_stage9_dialogue("openingCommand")
	Stage9Runtime.queue_stage9_dialogue("openingGibran")
	Dom.show_cutscene_skip(func(): return finish_opening(true))


static func update_opening(dt):
	Stage9Runtime.cine.t += dt
	AsciiCine.cue(Stage9Runtime.dialogue_current, OPENING_SHOTS, Cfg.data.dialogue.campaign.stage9.lines)
	if Stage9Runtime.cine.get("t", NAN) >= Cfg.data.campaign.stage9.openingMinSec and Stage9Runtime.stage9_dialogue_idle():
		finish_opening(false)


static func update_progress():
	var range_ = Cfg.data.campaign.stage9.interactionRange * 2.0
	var hostiles = Stage9Runtime.stage9_encounter_count("frontToll") + Stage9Runtime.stage9_encounter_count("frontForecourt")
	if Stage9Runtime.phase == "frontRoad" and hostiles == 0.0:
		Stage9Runtime.set_stage9_phase("frontExit")
		Stage9World.stage9_set_markers(["building"])
		Dom.show_stage_msg("TOLL ACCESS CLEAR — CROSS THE TERMINAL FORECOURT", 4600.0)
	elif Stage9Runtime.phase == "frontExit" and near(Stage9World.S9_BUILDING_ENTRY, range_):
		Stage9Runtime.set_stage9_phase("interiorCheckin")
		Stage9Runtime.enter_stage9_sub(Stage9Interior.interior_scene)


static func stage9_front_engagement_locked():
	return Stage9Runtime.phase == "opening" or not Stage9Runtime.stage9_dialogue_idle()


static func hold_robot_for_dialogue(robot):
	robot.state = "idle"
	robot.groundY = 0.0
	robot.moving = false
	robot.aiming = false
	robot.navIdle = false
	robot.losOK = false
	robot.windT = 0.0
	robot.clawT = 0.0


func id():
	return "campaign-9-front"


func chapter():
	return 1.0


func enter(_a0 = null):
	Stage9World.set_stage9_world_chapter("front")
	WorldReg.set_active_campaign_world_roots(Stage9World.S9_FRONT_KEY)
	Lighting.set_active_stage_lights(Stage9World.S9_FRONT_KEY)
	move_player_to(Stage9World.S9_START)
	Rig.camera.quaternion = Quaternion(0.0, -0.7071, 0.0, 0.7071)
	Stage9World.stage9_set_markers([])
	Stage9Runtime.spawn_stage9_front_population()
	start_opening()


func exit():
	if Kit.g(Stage9Runtime.cine, "kind") == "opening":
		Stage9Runtime.cleanup_stage9_cine(0.0)
	Stage9World.stage9_set_markers([])


func update_mode(dt = null, _a1 = null):
	Stage9World.stage9_update_world(dt, Stage9Runtime.stage_elapsed, 0.0, false, 0.0)
	if Kit.g(Stage9Runtime.cine, "kind") == "opening":
		update_opening(dt)
	else:
		update_progress()


func player_collide(pos = null, old_x = null, old_z = null, feet_y = null):
	Coll.slide_walk(Stage9World.stage9_front_walkable, pos, old_x, old_z, St.player.get("radius"))
	Stage9World.stage9_resolve(pos, St.player.get("radius"), feet_y)
	Crates.resolve_crate_block(pos, St.player.get("radius"))
	Barrels.resolve_barrel_block(pos, St.player.get("radius"))
	Coll.slide_walk(Stage9World.stage9_front_walkable, pos, old_x, old_z, St.player.get("radius"))
	if St.player.get("onGround"):
		pos.y = Cfg.data.player.eyeHeight
		St.player.vy = 0.0


func ground_height(_a0 = null, _a1 = null, _a2 = null):
	return 0.0


func bullet_blocked(b = null):
	return Stage9World.stage9_seg_hits_wall(b.get("px"), b.get("pz"), b.get("mesh").position.x, b.get("mesh").position.z, b.get("mesh").position.y)


func blast_blocked(_a0 = null, _a1 = null, _a2 = null, _a3 = null, _a4 = null):
	return Stage9World.stage9_seg_hits_wall(_a0, _a1, _a2, _a3, _a4)


func grenade_collide(g = null, old_x = null, old_z = null):
	if not Stage9World.stage9_front_walkable(g.get("mesh").position.x, g.get("mesh").position.z, 2.0):
		g.mesh.position.x = old_x
		g.mesh.position.z = old_z
		g.vx *= -0.4
		g.vz *= -0.4
	var _p1 := V3.of(g.mesh.position)
	Stage9World.stage9_resolve(_p1, 2.0, 0.0)
	g.mesh.position = _p1.v()


var _ai_cfg: Dictionary = {}
var _clamp_cfg: Dictionary = {}


static func _s9f_activate(z = null, _a1 = null):
	return Stage9Runtime.stage9_robot_in_view(z)


static func _s9f_los(x0 = null, z0 = null, x1 = null, z1 = null):
	return not Stage9World.stage9_seg_hits_wall(x0, z0, x1, z1, 8.0)


func robot_ai(robot = null, dt = null, step_ = null):
	if robot.get("stage") != 9.0:
		return {skip = true}
	if stage9_front_engagement_locked():
		robot.stage9DialogueLocked = true
		hold_robot_for_dialogue(robot)
		return {}
	if robot.get("stage9DialogueLocked"):
		hold_robot_for_dialogue(robot)
		robot.stage9DialogueLocked = false
	var nav = Stage9World.stage9_nav_grid("front")
	if _ai_cfg.is_empty() or _ai_cfg.get("nav") != nav:
		_ai_cfg = {
			walkable = Stage9World.stage9_front_walkable, resolve = Stage9World.stage9_resolve,
			nav = nav, activate = _s9f_activate, los = _s9f_los,
		}
	return CampCommon.campaign_robot_ai(robot, dt, step_, _ai_cfg)


func clamp_robot(robot = null, old_x = null, old_z = null):
	if _clamp_cfg.is_empty():
		_clamp_cfg = {walkable = Stage9World.stage9_front_walkable, resolve = Stage9World.stage9_resolve}
	CampCommon.campaign_clamp_robot(robot, old_x, old_z, _clamp_cfg)


func clamp_drop_pos(x = null, z = null):
	if Stage9World.stage9_front_walkable(x, z, 2.0) and not Stage9World.stage9_blocked_at(x, z, 2.0):
		return [x, z, 0.0]
	return [maxf(Stage9World.S9_FRONT_BOUNDS.get("x0") + 20.0, minf(6530.0, x)), 160.0, 0.0]


func hud_status():
	if Stage9Runtime.phase == "opening":
		return "Find the airport entrance"
	if Stage9Runtime.phase == "frontRoad":
		return "Clear the airport access road"
	return "Enter the terminal"


func radar_landmarks(plot = null):
	if Stage9Runtime.phase == "frontExit":
		plot.call(Stage9World.S9_BUILDING_ENTRY.x - Rig.camera.position.x, Stage9World.S9_BUILDING_ENTRY.z - Rig.camera.position.z, "#ffb03b", 5.0, true)
		return
