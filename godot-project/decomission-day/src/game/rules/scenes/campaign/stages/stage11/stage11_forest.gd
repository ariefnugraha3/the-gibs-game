class_name GameStage11Forest
extends "res://src/game/engine/scene_hooks.gd"

# port dari src/scenes/campaign/stages/stage11/forest.js

const Avatar = preload("res://src/game/rules/entities/avatar.gd")
const Barrels = preload("res://src/game/rules/entities/barrels.gd")
const CampCommon = preload("res://src/game/rules/scenes/campaign/utility/camp_common.gd")
const Cfg = preload("res://src/game/engine/cfg.gd")
const Cityscape = preload("res://src/game/rules/scenes/campaign/utility/cityscape.gd")
const Coll = preload("res://src/game/engine/coll.gd")
const Crates = preload("res://src/game/rules/entities/crates.gd")
const Dom = preload("res://src/game/engine/dom.gd")
const Drops = preload("res://src/game/rules/entities/drops.gd")
const Inp = preload("res://src/game/engine/inp.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Lighting = preload("res://src/game/engine/lighting.gd")
const Plr = preload("res://src/game/rules/entities/plr.gd")
const Rig = preload("res://src/game/engine/rig.gd")
const St = preload("res://src/game/rules/core/st.gd")
const Stage11ForestCheckpoints = preload("res://src/game/rules/scenes/campaign/stages/stage11/stage11_forest_checkpoints.gd")
const Stage11ForestMortar = preload("res://src/game/rules/scenes/campaign/stages/stage11/stage11_forest_mortar.gd")
const Stage11ForestWorld = preload("res://src/game/rules/scenes/campaign/stages/stage11/stage11_forest_world.gd")
const Stage11Runtime = preload("res://src/game/rules/scenes/campaign/stages/stage11/stage11_runtime.gd")
const Stage11Surface = preload("res://src/game/rules/scenes/campaign/stages/stage11/stage11_surface.gd")
const Stage11WeaponVehicles = preload("res://src/game/rules/scenes/campaign/stages/stage11/stage11_weapon_vehicles.gd")
const V3 = preload("res://src/game/engine/v3.gd")
const WorldReg = preload("res://src/game/engine/world_reg.gd")

const PARACHUTE_CAM := {x = 92.0, y = 82.0, z = -104.0}

static var forest_cam = null
static var elapsed = null
static var cine = null
static var city_committed = null
static var landed = null
static var combat_meter = null
static var combat_cam_blend = null
static var forest_scene = null


static func _boot():
	forest_cam = {x = 0.0, y = 0.0, z = 0.0}
	elapsed = 0.0
	cine = null
	city_committed = false
	landed = false
	combat_meter = null
	combat_cam_blend = 0.0
	forest_scene = GameStage11Forest.new()


func _init():
	_hk = {id = true, enter = true, exit = true, update_mode = true, player_collide = true, ground_height = true, cam_offset = true, bullet_blocked = true, blast_blocked = true, grenade_collide = true, robot_ai = true, clamp_robot = true, clamp_drop_pos = true, hud_status = true, radar_landmarks = true}


static func near(p, r):
	return Kit.hypot(Rig.camera.position.x - p.x, Rig.camera.position.z - p.z) <= r


static func smooth(t):
	t = maxf(0.0, minf(1.0, t))
	return t * t * (3.0 - 2.0 * t)


static func parachute_cfg():
	return Cfg.data.campaign.stage11.parachute


static func vehicle_cfg():
	return Cfg.data.campaign.stage11.forestVehicles


static func point_in_forest_view(x, z, y = 8.0):
	return Rig.in_view(x, y if y != null else 8.0, z, forest_cam)


static func update_combat_camera(dt):
	if combat_meter != null and Stage11WeaponVehicles.stage11_weapon_vehicle_group_cleared(Stage11WeaponVehicles.STAGE11_FOREST_VEHICLE_GROUP, combat_meter):
		combat_meter = null
	if combat_meter == null:
		var visible = Stage11WeaponVehicles.stage11_visible_weapon_vehicle(Stage11WeaponVehicles.STAGE11_FOREST_VEHICLE_GROUP)
		if visible != null:
			combat_meter = visible.get("meter")
	var target = 0.0 if combat_meter == null else 1.0
	var c = vehicle_cfg().get("camera")
	var k = 1.0 - exp(-c.get("easePerSec") * dt)
	combat_cam_blend += (target - combat_cam_blend) * k
	if absf(combat_cam_blend - target) < 0.0001:
		combat_cam_blend = target
	var s = smooth(combat_cam_blend)
	forest_cam.x = c.get("normal").x + (c.get("combat").x - c.get("normal").x) * s
	forest_cam.y = c.get("normal").y + (c.get("combat").y - c.get("normal").y) * s
	forest_cam.z = c.get("normal").z + (c.get("combat").z - c.get("normal").z) * s


static func reset_forest():
	elapsed = 0.0
	cine = null
	city_committed = false
	landed = false
	combat_meter = null
	combat_cam_blend = 0.0
	Kit.assign(forest_cam, vehicle_cfg().get("camera").get("normal"))
	Stage11ForestWorld.reset_stage11_forest_visuals()
	Stage11ForestCheckpoints.reset_stage11_forest_checkpoints()
	Stage11ForestMortar.reset_stage11_forest_mortar()
	Avatar.set_avatar_rappel(false)


static func place_forest_items():
	for _e1 in [[45.0, -34.0], [185.0, 38.0], [365.0, -36.0], [610.0, 34.0]]:
		var meter = _e1[0]
		var lateral = _e1[1]
		var p = Stage11ForestWorld.stage11_forest_point_at_meter(meter, lateral)
		Crates.spawn_crate(p.x, p.z, 0.0)
	for _e1 in [[120.0, 32.0], [440.0, -34.0], [690.0, 35.0]]:
		var meter = _e1[0]
		var lateral = _e1[1]
		var p = Stage11ForestWorld.stage11_forest_point_at_meter(meter, lateral)
		Barrels.spawn_barrel(p.x, p.z, 0.0)
	var p = Stage11ForestWorld.stage11_forest_point_at_meter(225.0, 34.0)
	Drops.spawn_ammo_drop(p.x, p.z, "rifle", 1000000000.0)
	p = Stage11ForestWorld.stage11_forest_point_at_meter(540.0, -35.0)
	Drops.spawn_ammo_drop(p.x, p.z, "launcher", 1000000000.0)
	p = Stage11ForestWorld.stage11_forest_point_at_meter(710.0, 35.0)
	Drops.spawn_medkit_drop(p.x, p.z, 1000000000.0)


static func cleanup_parachute():
	cine = null
	Stage11ForestWorld.set_stage11_parachute_pose(false)
	Avatar.set_avatar_rappel(false)
	Dom.hide_cutscene_skip()
	Dom.set_cine_bars(false)
	Dom.set_cine_fade(0.0, Cfg.data.campaign.stage11.fadeSec)
	St.set_cinematic_active(false)


static func finish_parachute(skipped = false):
	if cine == null:
		return
	if skipped:
		Stage11Runtime.clear_stage11_dialogue_queue()
	Rig.camera.position = Vector3(Stage11ForestWorld.S11_FOREST_LANDING.x, Cfg.data.player.eyeHeight, Stage11ForestWorld.S11_FOREST_LANDING.z)
	St.player.vy = 0.0
	St.player.onGround = true
	landed = true
	cleanup_parachute()
	Stage11Runtime.set_stage11_phase("forestAdvance")
	Stage11Runtime.queue_stage11_dialogue("forestLanded")
	Dom.show_stage_msg("CROSS THE FOREST — REACH THE IKN PERIMETER", 4600.0)


static func start_parachute():
	var c = parachute_cfg()
	Inp.release_inputs()
	Plr.clear_move_target()
	St.keys.d = false
	St.keys.s = St.keys.get("d")
	St.keys.a = St.keys.get("s")
	St.keys.w = St.keys.get("a")
	St.set_cinematic_active(true)
	Dom.set_cine_bars(true)
	Dom.set_cine_fade(0.0, 0.0)
	cine = {
		t = 0.0, startX = Stage11ForestWorld.S11_FOREST_LANDING.x + c.get("driftX"),
		startZ = Stage11ForestWorld.S11_FOREST_LANDING.z + c.get("driftZ"),
	}
	Rig.camera.position = Vector3(cine.get("startX"), Cfg.data.player.eyeHeight + c.get("startHeight"), cine.get("startZ"))
	St.player.vy = 0.0
	St.player.onGround = false
	Stage11ForestWorld.set_stage11_parachute_pose(true, {x = cine.get("startX"), feetY = c.get("startHeight"), z = cine.get("startZ"), yaw = -PI / 2.0})
	Avatar.set_avatar_rappel(true, 0.0, -PI / 2.0)
	Stage11Runtime.set_stage11_phase("parachute")
	Stage11Runtime.queue_stage11_dialogue("dropApproach")
	Stage11Runtime.queue_stage11_dialogue("canopyOpen")
	Dom.show_cutscene_skip(func(): return finish_parachute(true))


static func update_parachute(dt):
	var c = parachute_cfg()
	cine.t += dt
	var k = minf(1.0, cine.get("t") / maxf(0.1, c.get("descentSec")))
	var fall = smooth(k)
	var settle = 1.0 - fall
	var sway = sin(cine.get("t") * 1.7) * 3.2 * settle
	var x = cine.get("startX") + (Stage11ForestWorld.S11_FOREST_LANDING.x - cine.get("startX")) * fall + sway
	var z = cine.get("startZ") + (Stage11ForestWorld.S11_FOREST_LANDING.z - cine.get("startZ")) * fall + sin(cine.get("t") * 1.1) * 2.2 * settle
	var feet_y = c.get("startHeight") * settle
	Rig.camera.position = Vector3(x, feet_y + Cfg.data.player.eyeHeight, z)
	St.player.vy = 0.0
	St.player.onGround = false
	var flare = maxf(0.0, (k - 0.72) / 0.28)
	Stage11ForestWorld.set_stage11_parachute_pose(true, {
		x = x, feetY = feet_y, z = z, yaw = -PI / 2.0 + sin(cine.get("t") * 0.65) * 0.08,
		pitch = sin(cine.get("t") * 1.25) * 0.035 * settle, roll = sin(cine.get("t") * 1.7) * 0.06 * settle,
		flare = flare,
	})
	Avatar.set_avatar_rappel(true, k, -PI / 2.0)
	if k >= 1.0:
		finish_parachute(false)


static func enter_city():
	if city_committed:
		return
	city_committed = true
	Stage11Runtime.set_stage11_phase("cityTransition")
	Stage11Runtime.queue_stage11_dialogue("perimeterSighted")
	Stage11WeaponVehicles.cleanup_stage11_weapon_vehicles(Stage11WeaponVehicles.STAGE11_FOREST_VEHICLE_GROUP)
	Stage11ForestCheckpoints.cleanup_stage11_forest_checkpoints()
	Stage11ForestMortar.cleanup_stage11_forest_mortar.call()
	Stage11Runtime.clear_stage11_robots()
	Crates.reset_crates()
	Barrels.reset_barrels()
	Dom.set_cine_fade(1.0, Cfg.data.campaign.stage11.fadeSec)
	Stage11Runtime.enter_stage11_sub(Stage11Surface.surface_scene, {fade = true})


static func update_progress():
	if Stage11Runtime.phase == "forestAdvance" and Stage11WeaponVehicles.stage11_weapon_vehicles_all_cleared(Stage11WeaponVehicles.STAGE11_FOREST_VEHICLE_GROUP) and Stage11ForestCheckpoints.stage11_forest_checkpoints_all_cleared():
		Stage11Runtime.set_stage11_phase("forestExit")
		Stage11ForestWorld.set_stage11_forest_exit_marker(true)
		Dom.show_stage_msg("VEHICLE PATROLS DESTROYED — ENTER IKN", 4300.0)
	if Stage11Runtime.phase == "forestExit" and near(Stage11ForestWorld.S11_FOREST_GATE, Cfg.data.campaign.stage11.interactionRange * 1.35):
		enter_city()


func id():
	return "campaign-11-forest"


func enter(_a0 = null):
	WorldReg.set_active_campaign_world_roots(Stage11ForestWorld.STAGE11_FOREST_LIGHTS_KEY)
	Lighting.set_active_stage_lights(Stage11ForestWorld.STAGE11_FOREST_LIGHTS_KEY)
	Lighting.apply_light_preset(Rig.scene, "outdoor")
	Cityscape.enter_city_env({background = 0x58644e, fogColor = 0x4e5d4b, fogNear = 125.0, fogFar = 1180.0})
	Stage11Runtime.clear_stage11_robots()
	Crates.reset_crates()
	Barrels.reset_barrels()
	reset_forest()
	Stage11WeaponVehicles.reset_stage11_weapon_vehicles(Stage11WeaponVehicles.STAGE11_FOREST_VEHICLE_GROUP)
	place_forest_items()
	if Avatar.avatar_group:
		Avatar.avatar_group.visible = true
	start_parachute()


func exit():
	cleanup_parachute()
	Stage11WeaponVehicles.cleanup_stage11_weapon_vehicles(Stage11WeaponVehicles.STAGE11_FOREST_VEHICLE_GROUP)
	Stage11ForestCheckpoints.cleanup_stage11_forest_checkpoints()
	Stage11ForestMortar.cleanup_stage11_forest_mortar.call()
	Stage11ForestWorld.set_stage11_forest_exit_marker(false)


func update_mode(dt = null, _a1 = null):
	elapsed += dt
	Stage11ForestWorld.update_stage11_forest_visuals(dt)
	Stage11WeaponVehicles.update_stage11_weapon_vehicles(Stage11WeaponVehicles.STAGE11_FOREST_VEHICLE_GROUP, dt, {
		los = func(x0 = null, z0 = null, x1 = null, z1 = null): return not Stage11ForestWorld.stage11_forest_seg_blocked(x0, z0, x1, z1),
		inView = point_in_forest_view,
	})
	Stage11ForestCheckpoints.update_stage11_forest_checkpoints(dt, {inView = point_in_forest_view})
	Stage11ForestMortar.update_stage11_forest_mortar(dt, {live = cine == null and not Stage11Runtime.complete and Stage11Runtime.phase == "forestAdvance"})
	update_combat_camera(dt)
	if cine != null:
		update_parachute(dt)
	elif not Stage11Runtime.complete:
		update_progress()


func player_collide(pos = null, old_x = null, old_z = null, feet_y = null):
	Coll.slide_walk(Stage11ForestWorld.stage11_forest_walk, pos, old_x, old_z, St.player.get("radius"))
	Stage11ForestWorld.stage11_forest_resolve(pos, St.player.get("radius"), feet_y)
	Crates.resolve_crate_block(pos, St.player.get("radius"))
	Barrels.resolve_barrel_block(pos, St.player.get("radius"))
	Coll.slide_walk(Stage11ForestWorld.stage11_forest_walk, pos, old_x, old_z, St.player.get("radius"))


func ground_height(_a0 = null, _a1 = null, _a2 = null):
	return Stage11ForestWorld.stage11_forest_ground_height()


func cam_offset():
	return PARACHUTE_CAM if cine != null else forest_cam


func bullet_blocked(b = null):
	return Stage11WeaponVehicles.stage11_weapon_vehicle_bullet_hit(Stage11WeaponVehicles.STAGE11_FOREST_VEHICLE_GROUP, b) or Stage11ForestCheckpoints.stage11_forest_checkpoint_bullet_hit(b) or Stage11ForestWorld.stage11_forest_seg_blocked(b.get("px"), b.get("pz"), b.get("mesh").position.x, b.get("mesh").position.z)


func blast_blocked(x0 = null, z0 = null, x1 = null, z1 = null, _a4 = null):
	return not Stage11ForestMortar.stage11_forest_mortar_blast_origin(x0, z0) and Stage11ForestWorld.stage11_forest_seg_blocked(x0, z0, x1, z1)


func grenade_collide(g = null, old_x = null, old_z = null):
	if not Stage11ForestWorld.stage11_forest_walk(g.get("mesh").position.x, g.get("mesh").position.z, 2.0):
		g.mesh.position.x = old_x
		g.mesh.position.z = old_z
		g.vx *= -0.4
		g.vz *= -0.4
	var _p1 := V3.of(g.mesh.position)
	Stage11ForestWorld.stage11_forest_resolve(_p1, 2.0, 0.0)
	g.mesh.position = _p1.v()


var _ai_cfg: Dictionary = {}
var _clamp_cfg: Dictionary = {}


static func _s11f_los(x0 = null, z0 = null, x1 = null, z1 = null):
	return not Stage11ForestWorld.stage11_forest_seg_blocked(x0, z0, x1, z1)


func robot_ai(bot = null, dt = null, step_ = null):
	if bot.get("machineBirth"):
		bot.state = "idle"
		bot.moving = false
		bot.aiming = false
		return {}
	var mounted = Stage11WeaponVehicles.stage11_weapon_vehicle_robot_ai(bot)
	if mounted != null:
		return mounted
	var nav = Stage11ForestWorld.stage11_forest_nav()
	if _ai_cfg.is_empty() or _ai_cfg.get("nav") != nav:
		_ai_cfg = {
			walkable = Stage11ForestWorld.stage11_forest_walk,
			resolve = Stage11ForestWorld.stage11_forest_resolve, nav = nav, los = _s11f_los,
		}
	return CampCommon.campaign_robot_ai(bot, dt, step_, _ai_cfg)


func clamp_robot(bot = null, old_x = null, old_z = null):
	if _clamp_cfg.is_empty():
		_clamp_cfg = {walkable = Stage11ForestWorld.stage11_forest_walk, resolve = Stage11ForestWorld.stage11_forest_resolve}
	CampCommon.campaign_clamp_robot(bot, old_x, old_z, _clamp_cfg)


func clamp_drop_pos(x = null, z = null):
	return [x, z] if Stage11ForestWorld.stage11_forest_walk(x, z, 2.0) else [Stage11ForestWorld.S11_FOREST_LANDING.x, Stage11ForestWorld.S11_FOREST_LANDING.z]


func hud_status():
	if Stage11Runtime.phase == "parachute":
		return "Land safely in the forest"
	if Stage11Runtime.phase == "forestExit":
		return "Enter the city perimeter"
	var here = Stage11ForestWorld.stage11_forest_meter_at(Rig.camera.position.x, Rig.camera.position.z)
	var shelled = Stage11ForestMortar.stage11_forest_mortar_in_zone(here)
	var gate = Stage11ForestCheckpoints.stage11_forest_checkpoint_status()
	if gate != null:
		return "Destroy the checkpoint fabricators and weapon vehicles" if Kit.truthy(gate.get("vehicles")) else "Destroy the checkpoint fabricators"
	return "Avoid mortar fire while advancing" if shelled else "Advance through the forest route"


func radar_landmarks(plot = null):
	var p = Stage11ForestWorld.S11_FOREST_GATE if Stage11Runtime.phase == "forestExit" else Kit.or_(Kit.or_lazy(Stage11ForestCheckpoints.stage11_forest_nearest_fabricator(), func(): return Stage11WeaponVehicles.stage11_nearest_weapon_vehicle(Stage11WeaponVehicles.STAGE11_FOREST_VEHICLE_GROUP)), Stage11ForestWorld.S11_FOREST_GATE)
	plot.call(p.x - Rig.camera.position.x, p.z - Rig.camera.position.z, "#ffb03b", 5.0, true)
