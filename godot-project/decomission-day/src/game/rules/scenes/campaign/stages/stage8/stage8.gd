class_name GameStage8
extends "res://src/game/engine/scene_hooks.gd"

# port dari src/scenes/campaign/stages/stage8/index.js

const Avatar = preload("res://src/game/rules/entities/avatar.gd")
const Batch = preload("res://src/game/engine/batch.gd")
const CampCommon = preload("res://src/game/rules/scenes/campaign/utility/camp_common.gd")
const Cfg = preload("res://src/game/engine/cfg.gd")
const Cityscape = preload("res://src/game/rules/scenes/campaign/utility/cityscape.gd")
const CombatGunship = preload("res://src/game/rules/entities/combat_gunship.gd")
const Dlg = preload("res://src/game/engine/dlg.gd")
const Dom = preload("res://src/game/engine/dom.gd")
const Drops = preload("res://src/game/rules/entities/drops.gd")
const EnemyPickup = preload("res://src/game/rules/entities/enemy_pickup.gd")
const Fx = preload("res://src/game/engine/fx.gd")
const Geo = preload("res://src/game/engine/geo.gd")
const Gore = preload("res://src/game/rules/entities/gore.gd")
const Grp = preload("res://src/game/engine/grp.gd")
const Hud = preload("res://src/game/engine/hud.gd")
const Inp = preload("res://src/game/engine/inp.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Lamp = preload("res://src/game/engine/lamp.gd")
const Lighting = preload("res://src/game/engine/lighting.gd")
const Msh = preload("res://src/game/engine/msh.gd")
const Mth = preload("res://src/game/rules/core/mth.gd")
const Mtl = preload("res://src/game/engine/mtl.gd")
const Palette = preload("res://src/game/engine/palette_.gd")
const Plr = preload("res://src/game/rules/entities/plr.gd")
const Rig = preload("res://src/game/engine/rig.gd")
const Robots = preload("res://src/game/rules/entities/robots.gd")
const SaveGame = preload("res://src/game/engine/save_game.gd")
const SceneMan = preload("res://src/game/rules/core/scene_man.gd")
const Sfx = preload("res://src/game/engine/sfx.gd")
const St = preload("res://src/game/rules/core/st.gd")
const Stage8BarrelDropper = preload("res://src/game/rules/scenes/campaign/stages/stage8/stage8_barrel_dropper.gd")
const Stage8Scenery = preload("res://src/game/rules/scenes/campaign/stages/stage8/stage8_scenery.gd")
const TacticalVehicle = preload("res://src/game/rules/entities/tactical_vehicle.gd")
const Tex = preload("res://src/game/engine/tex.gd")
const Transition = preload("res://src/game/rules/scenes/campaign/utility/transition.gd")
const Weapons = preload("res://src/game/rules/entities/weapons.gd")
const WorldReg = preload("res://src/game/engine/world_reg.gd")

const OX := 0.0
const OZ := 0.0
const PLAYER_X := OX
const LTV_OIL := 0x141210
const ROAD_MODULES := 20.0
const MODULE_LEN := 84.0
const ROAD_SPAN := ROAD_MODULES * MODULE_LEN
const BOSS_ESCORT_TRUCKS := 1.0
const BOSS_ESCORT_CARRIERS := 1.0
const AIRPORT_X := OX + 1320.0
const LANE_MULTIPLIERS := [-3.0, -2.0, -1.0, 0.0, 1.0, 2.0, 3.0]
const S8_LANES := [-52.5, -35.0, -17.5, 0.0, 17.5, 35.0, 52.5]
const ADVANCE_SPEED_CAP := 0.9
const DRIVE_CAM_PULLBACK := 1.2

static var S8_START = null
static var STAGE8_DIALOGUE = null
static var built = null
static var world_root = null
static var road_root = null
static var airport_root = null
static var tactical_vehicle = null
static var gunship = null
static var static_batch = null
static var scenery = null
static var barrel_rig = null
static var haulers_spawned = null
static var boss_escort_t = null
static var boss_escort_waves = null
static var boss_hauler = null
static var boss_carrier = null
static var road_modules = null
static var pickup_pool = null
static var dust_pool = null
static var stage_lights = null
static var road_wraps = null
static var dust_cursor = null
static var current_x = null
static var advance_vel = null
static var advance_min_offset = null
static var advance_max_offset = null
static var advance_view_min_x = null
static var advance_view_max_x = null
static var advance_bounds_fov = null
static var advance_bounds_aspect = null
static var phase = null
static var complete = null
static var stage_elapsed = null
static var ground_spawn_t = null
static var boss_approach_t = null
static var pickups_spawned = null
static var pickups_destroyed = null
static var first_pickup_shown = null
static var lane_index = null
static var current_z = null
static var steer_vel = null
static var death_delay_t = null
static var cine = null
static var vehicle_loop = null
static var rotor_loop = null
static var cine_cam = null
static var drive_cam = null
static var mount_pos = null
static var dialogue_current = null
static var dialogue_queue = null
static var dialogue_seen = null
static var dialogue_t = null
static var dialogue_chars = null
static var stage8_scene = null


static func _boot():
	S8_START = {x = PLAYER_X, z = S8_LANES[1]}
	STAGE8_DIALOGUE = Dlg.dialogue_map("campaign.stage8.lines")
	built = false
	world_root = null
	road_root = null
	airport_root = null
	tactical_vehicle = null
	gunship = null
	static_batch = []
	scenery = null
	barrel_rig = null
	haulers_spawned = 0.0
	boss_escort_t = -1.0
	boss_escort_waves = 0.0
	boss_hauler = null
	boss_carrier = null
	road_modules = []
	pickup_pool = []
	dust_pool = []
	stage_lights = []
	road_wraps = 0.0
	dust_cursor = 0.0
	current_x = PLAYER_X
	advance_vel = 0.0
	advance_min_offset = -96.0
	advance_max_offset = 96.0
	advance_view_min_x = -96.0
	advance_view_max_x = 96.0
	advance_bounds_fov = NAN
	advance_bounds_aspect = NAN
	phase = "opening"
	complete = false
	stage_elapsed = 0.0
	ground_spawn_t = 0.0
	boss_approach_t = 0.0
	pickups_spawned = 0.0
	pickups_destroyed = 0.0
	first_pickup_shown = false
	lane_index = 1.0
	current_z = S8_START.z
	steer_vel = 0.0
	death_delay_t = 0.0
	cine = null
	vehicle_loop = null
	rotor_loop = null
	cine_cam = Rig.CAM_OFF_DEFAULT
	drive_cam = Vector3(-112.0 * DRIVE_CAM_PULLBACK, 106.0 * DRIVE_CAM_PULLBACK, 102.0 * DRIVE_CAM_PULLBACK)
	mount_pos = Vector3()
	dialogue_current = null
	dialogue_queue = []
	dialogue_seen = {}
	dialogue_t = 0.0
	dialogue_chars = 0.0
	stage8_scene = GameStage8.new()


func _init():
	_hk = {id = true, lights_key = true, tutorial_profile = true, enter = true, exit = true, restart_scene = true, cheat_skip_to_stage = true, award_kill = true, update_mode = true, update_player_control = true, camera_anchor = true, on_player_death = true, allows_player_action = true, player_collide = true, ground_height = true, bullet_blocked = true, blast_blocked = true, grenade_collide = true, robot_ai = true, clamp_robot = true, clamp_drop_pos = true, hud_status = true, radar_landmarks = true, cam_offset = true}


static func refresh_advance_bounds():
	var fov = Kit.nn(Kit.g(Rig.view_cam, "fov"), 50.0)
	var aspect = Kit.nn(Kit.g(Rig.view_cam, "aspect"), 1.0)
	if fov == advance_bounds_fov and aspect == advance_bounds_aspect:
		return
	var c = Cfg.data.campaign.stage8
	var view = Rig.ground_view_extents(Cfg.data.player.eyeHeight, 0.0, drive_cam)
	var inset = maxf(0.0, Kit.nn(c.get("advanceScreenInset"), 42.0))
	var road_limit = ROAD_SPAN / 2.0 - maxf(0.0, Kit.nn(c.get("pickupEntryInset"), 24.0))
	advance_view_min_x = view.get("minX")
	advance_view_max_x = view.get("maxX")
	advance_min_offset = maxf(view.get("minX") + inset, -road_limit)
	advance_max_offset = minf(view.get("maxX") - inset, road_limit)
	if advance_min_offset > advance_max_offset:
		var mid = (advance_min_offset + advance_max_offset) * 0.5
		advance_min_offset = mid
		advance_max_offset = mid
	advance_bounds_fov = fov
	advance_bounds_aspect = aspect


static func advance_min_x():
	refresh_advance_bounds()
	return PLAYER_X + advance_min_offset


static func advance_max_x():
	refresh_advance_bounds()
	return PLAYER_X + advance_max_offset


static func advance_peak_speed():
	var c = Cfg.data.campaign.stage8
	var want = maxf(0.0, Kit.nn(c.get("advanceSpeed"), 76.0))
	return minf(want, road_speed() * ADVANCE_SPEED_CAP)


static func ground_speed():
	return maxf(0.0, road_speed() + advance_vel)


static func box(parent, mat, sx, sy, sz, x, y, z):
	var m = Msh.new(Geo.box(sx, sy, sz), mat)
	m.position = Vector3(x, y, z)
	m.cast_shadow = true
	m.receive_shadow = true
	parent.add(m)
	return m


static func build_road_module(index, m):
	var g = Grp.new()
	g.position = Vector3(OX + (index - (ROAD_MODULES - 1.0) / 2.0) * MODULE_LEN, 0.0, OZ)
	var lane_w = Cfg.data.campaign.stage8.laneWidth
	var carriage_w = lane_w * 3.0
	var carriage_z = lane_w * 2.0
	var shoulder_z = lane_w * 3.5 + 6.0
	var rail_z = lane_w * 3.5 + 13.0
	box(g, m.get("asphalt"), MODULE_LEN + 1.0, 0.7, carriage_w, 0.0, -0.22, -carriage_z)
	box(g, m.get("asphalt"), MODULE_LEN + 1.0, 0.7, carriage_w, 0.0, -0.22, carriage_z)
	box(g, m.get("grass"), MODULE_LEN + 1.0, 0.82, lane_w, 0.0, -0.14, 0.0)
	box(g, m.get("shoulder"), MODULE_LEN + 1.0, 0.48, 12.0, 0.0, -0.36, -shoulder_z)
	box(g, m.get("shoulder"), MODULE_LEN + 1.0, 0.48, 12.0, 0.0, -0.36, shoulder_z)
	for z in [-lane_w * 2.5, -lane_w * 1.5, lane_w * 1.5, lane_w * 2.5]:
		var x = -34.0
		while x <= 34.0:
			box(g, m.get("white"), 11.0, 0.08, 0.7, x, 0.17, z)
			x += 22.0
	for z in [-lane_w * 0.5, lane_w * 0.5]:
		box(g, m.get("amber"), MODULE_LEN, 0.09, 0.55, 0.0, 0.18, z)
	for z in [-rail_z, rail_z]:
		box(g, m.get("steel"), MODULE_LEN, 0.45, 0.55, 0.0, 3.7, z)
		var x = -36.0
		while x <= 36.0:
			box(g, m.get("steel"), 0.55, 7.4, 0.55, x, 0.0, z)
			x += 18.0
	if index == 2.0 or index == 7.0:
		var gantry = Grp.new()
		gantry.position = Vector3(0.0, 0.0, 0.0)
		g.add(gantry)
		var gantry_z = rail_z + 3.0
		for z in [-gantry_z, gantry_z]:
			box(gantry, m.get("steel"), 2.0, 32.0, 2.0, 0.0, 16.0, z)
		box(gantry, m.get("steel"), 2.0, 2.0, gantry_z * 2.0 + 2.0, 0.0, 31.0, 0.0)
	if index == 4.0:
		for x in [-36.0, -18.0, 0.0, 18.0, 36.0]:
			for z in [-72.0, 72.0]:
				box(g, m.get("concrete"), 3.5, 31.0, 6.0, x, 15.5, z)
			box(g, m.get("concrete"), 3.5, 4.0, 148.0, x, 31.0, 0.0)
		for z in [-84.0, 84.0]:
			box(g, m.get("concrete"), MODULE_LEN, 16.0, 14.0, 0.0, 8.0, z)
		box(g, m.get("hazard"), 5.0, 3.0, 128.0, -39.0, 27.0, 0.0)
	elif index == 6.0:
		for x in [-25.0, 25.0]:
			for z in [-78.0, 78.0]:
				box(g, m.get("steel"), 5.0, 42.0, 5.0, x, 21.0, z)
				box(g, m.get("hazard"), 10.0, 2.0, 10.0, x, 41.0, z)
		for z in [-76.0, 76.0]:
			box(g, m.get("steel"), MODULE_LEN, 2.0, 2.0, 0.0, 12.0, z)
			var x = -36.0
			while x <= 36.0:
				box(g, m.get("steel"), 1.0, 18.0, 1.0, x, 9.0, z)
				x += 12.0
	road_root.add(g)
	road_modules.append(g)


static func build_airport(m):
	Tex.ground_mode("s8a", "")
	airport_root = Grp.new()
	world_root.add(airport_root)
	var props = []
	var add = func(sx, sy, sz, x, y, z, mat):
		var m2 = Msh.new(Geo.box(sx, sy, sz), mat)
		m2.position = Vector3(x, y, z)
		m2.cast_shadow = true
		m2.receive_shadow = true
		props.append(m2)
		return m2
	add.call(900.0, 1.2, 430.0, AIRPORT_X, -0.7, 0.0, m.get("concrete"))
	add.call(650.0, 0.5, 105.0, AIRPORT_X, 0.0, 0.0, m.get("asphalt"))
	var x = AIRPORT_X - 280.0
	while x <= AIRPORT_X + 280.0:
		add.call(18.0, 0.08, 1.0, x, 0.35, 0.0, m.get("white"))
		x += 36.0
	add.call(260.0, 52.0, 100.0, AIRPORT_X + 250.0, 26.0, -125.0, m.get("panel"))
	add.call(270.0, 8.0, 112.0, AIRPORT_X + 250.0, 56.0, -125.0, m.get("hazard"))
	add.call(170.0, 36.0, 76.0, AIRPORT_X + 85.0, 18.0, 145.0, m.get("gunmetal"))
	for z in [-195.0, 195.0]:
		var x2 = AIRPORT_X - 330.0
		while x2 <= AIRPORT_X + 330.0:
			add.call(2.0, 28.0, 2.0, x2, 14.0, z, m.get("steel"))
			add.call(13.0, 1.0, 3.0, x2, 28.0, z, m.get("amber"))
			x2 += 82.0
	static_batch = Batch.add_merged_static(airport_root, props)
	var plane = Grp.new()
	plane.position = Vector3(AIRPORT_X + 170.0, 3.0, 85.0)
	airport_root.add(plane)
	box(plane, m.get("white"), 54.0, 4.0, 7.0, 0.0, 4.0, 0.0)
	box(plane, m.get("white"), 13.0, 2.0, 58.0, -4.0, 4.0, 0.0)
	box(plane, m.get("hazard"), 12.0, 8.0, 2.0, -24.0, 8.0, 0.0)
	airport_root.visible = false


static func build_fx(m):
	for i in 24:
		var m2 = Msh.new(Geo.box(1.4, 0.45, 2.2), m.get("dust"))
		m2.visible = false
		m2.user_data.life = 0.0
		world_root.add(m2)
		dust_pool.append(m2)


static func build_world():
	Tex.ground_mode("s8", "moving")
	world_root = Grp.new()
	Rig.scene.add(world_root)
	road_root = Grp.new()
	world_root.add(road_root)
	var m = {
		asphalt = Mtl.lambert({color = Palette.PAL.rubber}),
		shoulder = Mtl.lambert({color = Palette.PAL.ink}), grass = Mtl.lambert({color = Palette.PAL.leaf}),
		concrete = Mtl.lambert({color = Palette.PAL.concrete}),
		steel = Mtl.lambert({color = Palette.PAL.steel}), white = Mtl.lambert({color = Palette.PAL.white}),
		amber = Mtl.lambert({
			color = Palette.PAL.amberDim, emissive = Palette.PAL.amber,
			emissiveIntensity = Palette.EMISSIVE_MAX * 0.35,
		}),
		hazard = Mtl.lambert({color = Palette.PAL.hazard}),
		gunmetal = Mtl.lambert({color = Palette.PAL.gunmetal}),
		panel = Mtl.lambert({color = Palette.PAL.panel}),
		dust = Mtl.basic({color = Palette.PAL.concrete, transparent = true, opacity = 0.58, depthWrite = false}),
	}
	for i in Kit.count(ROAD_MODULES):
		build_road_module(i, m)
	scenery = Stage8Scenery.build_stage8_scenery(road_root, OX, OZ)
	build_airport(m)
	build_fx(m)
	tactical_vehicle = TacticalVehicle.build_tactical_vehicle_mesh(7.0, Palette.PAL.gunmetal)
	world_root.add(tactical_vehicle.get("group"))
	var pickup_slots = maxf(maxf(3.0, Cfg.data.campaign.stage8.maxActivePickups), BOSS_ESCORT_CARRIERS + 1.0)
	for i in Kit.count(pickup_slots):
		var p = EnemyPickup.build_enemy_pickup_mesh(7.0)
		world_root.add(p.get("group"))
		pickup_pool.append(p)
	gunship = CombatGunship.create_combat_gunship(4.8)
	var bd_c = Cfg.data.campaign.stage8.barrelDropper
	var max_trucks = maxf(Kit.or_(bd_c.get("maxActive"), 1.0), BOSS_ESCORT_TRUCKS)
	barrel_rig = Stage8BarrelDropper.create_barrel_dropper_rig(world_root, 7.0, max_trucks + 2.0, Stage8BarrelDropper.barrel_slots_needed(max_trucks))
	for i in 8:
		var l = Lamp.new(Palette.PAL.amber if fmod(i, 2.0) else Palette.PAL.tech, 0.42, 190.0)
		l.position = Vector3(OX + (i - 3.5) * 70.0, 30.0, 90.0 if fmod(i, 2.0) else -90.0)
		Rig.scene.add(l)
		Lighting.register_stage_light("campaign-8", l)
		stage_lights.append(l)
	for i in 4:
		var l = Lamp.new(Palette.PAL.amber, 0.38, 180.0)
		l.position = Vector3(AIRPORT_X - 180.0 + i * 120.0, 28.0, 155.0 if fmod(i, 2.0) else -155.0)
		Rig.scene.add(l)
		Lighting.register_stage_light("campaign-8", l)
		stage_lights.append(l)


static func ensure_world():
	if built:
		return
	built = true
	build_world()
	WorldReg.register_campaign_world_root({
		key = "campaign-8", root = world_root, lightsKey = "campaign-8",
		bounds = {x0 = OX - 3000.0, x1 = OX + 3000.0, z0 = OZ - 2000.0, z1 = OZ + 2000.0},
		warmupViews = [{x = S8_START.x, y = 0.0, z = S8_START.z}],
	})


static func render_dialogue():
	if not dialogue_current:
		Dom.hide_stage_radio_dialogue()
		return
	dialogue_chars = clampf(Kit.i32(dialogue_chars), 0.0, dialogue_current.get("text").length())
	Dom.show_stage_radio_dialogue(dialogue_current.get("speaker"), Kit.substr(dialogue_current.get("text"), 0.0, dialogue_chars), dialogue_chars < dialogue_current.get("text").length())


static func next_dialogue():
	dialogue_current = Kit.or_(dialogue_queue.pop_front(), null)
	dialogue_t = 0.0
	dialogue_chars = 0.0
	render_dialogue()


static func queue_dialogue(key, repeat = false):
	var line = STAGE8_DIALOGUE[key]
	if not line or not repeat and dialogue_seen.has(Kit.nk(key)):
		return false
	if not repeat:
		dialogue_seen[key] = true
	dialogue_queue.append(Kit.merge([{key = key}, line]))
	if not dialogue_current:
		next_dialogue()
	return true


static func update_dialogue(dt):
	if not dialogue_current:
		return
	var d = Cfg.data.campaign.dialogue
	dialogue_t += dt
	while dialogue_current:
		var sec = dialogue_current.get("text").length() / maxf(1.0, d.get("cps")) + maxf(0.0, d.get("holdSec"))
		if dialogue_t < sec:
			dialogue_chars = floorf(dialogue_t * maxf(1.0, d.get("cps")))
			render_dialogue()
			return
		dialogue_chars = dialogue_current.get("text").length()
		render_dialogue()
		dialogue_t -= sec
		next_dialogue()


static func reset_dialogue():
	dialogue_current = null
	dialogue_queue = []
	dialogue_seen = {}
	dialogue_t = 0.0
	dialogue_chars = 0.0
	Dom.hide_stage_radio_dialogue()


static func road_speed():
	return Cfg.data.campaign.stage8.roadSpeed


static func lane_world_z(index = null):
	var i = clampf(Kit.i32(index), 0.0, LANE_MULTIPLIERS.size() - 1.0)
	return OZ + LANE_MULTIPLIERS[i] * Cfg.data.campaign.stage8.laneWidth


static func spawn_dust(x, z, burst = false):
	if not dust_pool.size():
		return
	var n = 4.0 if burst else 1.0
	for i in Kit.count(n):
		var _v1 = dust_cursor
		dust_cursor += 1.0
		var d = dust_pool[fmod(_v1, dust_pool.size())]
		d.visible = true
		d.user_data.life = 0.8 if burst else 0.42
		d.position = Vector3(x + Mth.rand(-7.0, 7.0), 1.1, z + Mth.rand(-5.0, 5.0))
		d.scale = Vector3.ONE * (Mth.rand(1.2, 2.0) if burst else 0.8)


static func update_dust(dt):
	for d in dust_pool:
		if d.visible:
			d.user_data.life -= dt
			d.position.x -= road_speed() * dt * 0.45
			d.position.y += dt * 3.5
			d.scale = d.scale * (1.0 + dt * 1.4)
			if d.user_data.get("life", NAN) <= 0.0:
				d.visible = false


static func scenery_target_act():
	if phase != "opening" and phase != "highway" and phase != "groundPursuit":
		return "rice"
	var c = Cfg.data.campaign.stage8
	var frac = Kit.nn(Kit.g(c.get("scenery"), "riceAfterFraction"), 0.65)
	return "rice" if pickups_destroyed / maxf(1.0, c.get("groundPickupTarget")) >= frac else "city"


static func update_road(dt):
	if not road_root.visible:
		return
	var dx = road_speed() * dt
	for g in road_modules:
		g.position.x -= dx
		while g.position.x < OX - ROAD_SPAN / 2.0:
			g.position.x += ROAD_SPAN
			road_wraps += 1.0
	Stage8Scenery.update_stage8_scenery(scenery, dt, road_speed())
	Gore.drift_gore(dx)


static func sync_scenery_act():
	Stage8Scenery.set_stage8_scenery_act(scenery, scenery_target_act())


static func barrel_ctx(dt):
	var c = Cfg.data.campaign.stage8
	var view = Rig.ground_view_extents(Cfg.data.player.eyeHeight, 0.0, drive_cam)
	var gameplay = cine == null and not complete
	return {
		dt = dt, playerX = current_x, playerZ = current_z, laneIndex = lane_index, laneZ = lane_world_z,
		roadSpeed = road_speed(), viewFocusX = PLAYER_X, viewMaxX = view.get("maxX"),
		roadMaxX = PLAYER_X + ROAD_SPAN / 2.0 - c.get("pickupEntryInset"),
		offscreenMargin = c.get("pickupOffscreenMargin"), dropping = gameplay, canHit = gameplay,
	}


static func on_hauler_killed(t = null):
	var value = Cfg.data.campaign.stage8.barrelDropper.loot
	if value > 0.0:
		Drops.spawn_loot(current_x, t.z, value, 1.0)


static func update_haulers(dt):
	if barrel_rig == null or not road_root.visible:
		return
	Stage8BarrelDropper.update_barrel_droppers(barrel_rig, barrel_ctx(dt))
	if cine == null and not complete:
		Stage8BarrelDropper.barrel_dropper_bullet_hits(barrel_rig, on_hauler_killed)


static func sync_vehicle(dt = 0.0):
	if dt == null:
		dt = 0.0
	if tactical_vehicle == null:
		return
	tactical_vehicle.group.position = Vector3(current_x + 0.62 * tactical_vehicle.get("scaleX"), 0.0, current_z)
	var body_yaw = player_vehicle_yaw()
	tactical_vehicle.group.rotation.y = body_yaw
	var travel_yaw = -atan2(steer_vel, maxf(1.0, ground_speed()))
	TacticalVehicle.update_tactical_vehicle_visual(tactical_vehicle, dt, {
		doorOpen = 0.0, hatchOpen = 0.0 if phase == "arrival" or phase == "complete" else 1.0,
		engineOn = not complete, speed = ground_speed(), steer = travel_yaw - body_yaw,
	})


static func nearest_lane(z = null):
	var w = Cfg.data.campaign.stage8.laneWidth
	return clampf(floorf((z - OZ) / w + 0.5) + 3.0, 0.0, LANE_MULTIPLIERS.size() - 1.0)


static func on_median_band(z):
	return absf(z - lane_world_z(3.0)) < Cfg.data.campaign.stage8.laneWidth * 0.5


static func update_lane_control(dt):
	var c = Cfg.data.campaign.stage8
	var dir = (1.0 if St.keys.get("d") else 0.0) - (1.0 if St.keys.get("a") else 0.0)
	var max_v = c.get("laneWidth") / maxf(0.05, c.get("laneChangeSec"))
	var was_median = on_median_band(current_z)
	var cap = max_v * (maxf(0.05, c.get("laneChangeSec")) / maxf(0.05, c.get("medianChangeSec")) if was_median else 1.0)
	var ease_ = minf(1.0, dt / maxf(0.02, Kit.nn(c.get("steerEaseSec"), 0.18)))
	var prev_vel = steer_vel
	steer_vel += (dir * cap - steer_vel) * ease_
	if not dir and absf(steer_vel) < 0.4:
		steer_vel = 0.0
	var lo = lane_world_z(0.0)
	var hi = lane_world_z(LANE_MULTIPLIERS.size() - 1.0)
	var next = clampf(current_z + steer_vel * dt, lo, hi)
	if next <= lo or next >= hi:
		steer_vel = 0.0
	var peak_accel = max_v / maxf(0.02, Kit.nn(c.get("steerEaseSec"), 0.18))
	var accel = float(steer_vel - prev_vel) / dt if dt > 0.0 else 0.0
	Avatar.set_avatar_vehicle_lean(clampf(accel / peak_accel, -1.0, 1.0))
	current_z = next
	lane_index = nearest_lane(current_z)
	var fwd = (1.0 if Kit.g(St.keys, "w") else 0.0) - (1.0 if St.keys.get("s") else 0.0)
	var peak_a = advance_peak_speed()
	advance_vel = fwd * peak_a
	var advance_lo = advance_min_x()
	var advance_hi = advance_max_x()
	var nx = clampf(current_x + advance_vel * dt, advance_lo, advance_hi)
	if nx <= advance_lo or nx >= advance_hi:
		advance_vel = 0.0
	current_x = nx
	var now_median = on_median_band(current_z)
	if now_median != was_median:
		spawn_dust(current_x - 8.0, current_z, true)
		Rig.add_cam_shake(0.8)
	elif now_median and absf(steer_vel) > 1.0 and Kit.rnd() < dt * 18.0:
		spawn_dust(current_x - 10.0, current_z, false)
	Rig.camera.position = Vector3(current_x, Cfg.data.player.eyeHeight, current_z)
	St.player.vy = 0.0
	St.player.onGround = true
	sync_vehicle(dt)


static func free_pickup():
	return Kit.find(pickup_pool, func(p): return not p.get("active"))


static func active_pursuer_count():
	var n = 0.0
	for z in St.robots:
		if z.get("stage") == 8.0 and z.get("mounted"):
			n += 1.0
	return n


static func active_pickup_count():
	return pickup_pool.filter(func(p): return (not Kit.truthy(p.get("wreck")) if p.get("active") else null)).size()


static func spawn_pickup(classes, event_index):
	var p = free_pickup()
	if not p:
		return null
	var c = Cfg.data.campaign.stage8
	EnemyPickup.reset_enemy_pickup_visual(p)
	p.active = true
	p.group.visible = true
	p.eventIndex = event_index
	var from_rear = fmod(pickups_spawned, 2.0) == 0.0
	p.entrySide = "rear" if from_rear else "front"
	var dir = -1.0 if from_rear else 1.0
	var lane_set = [0.0, 1.0, 2.0]
	var same_side = pickup_pool.filter(func(q): return (q.get("entrySide") == p.get("entrySide") if q.get("active") and not Kit.truthy(q.get("wreck")) else false)).size() - 1.0
	p.lane = lane_set[fmod(Kit.i32(pickups_spawned / 2.0), lane_set.size())]
	var view = Rig.ground_view_extents(Cfg.data.player.eyeHeight, 0.0, drive_cam)
	var road_end = PLAYER_X + (-1.0 if from_rear else 1.0) * (ROAD_SPAN / 2.0 - c.get("pickupEntryInset"))
	p.entryViewEdgeX = PLAYER_X + (view.get("minX") if from_rear else view.get("maxX"))
	var outside_view = p.get("entryViewEdgeX") + (-c.get("pickupOffscreenMargin") if from_rear else c.get("pickupOffscreenMargin"))
	p.entryX = minf(road_end, outside_view) if from_rear else maxf(road_end, outside_view)
	p.targetX = current_x + dir * (c.get("pickupCombatOffset") + maxf(0.0, same_side) * c.get("pickupCombatSpacing"))
	p.group.position = Vector3(p.get("entryX"), 0.0, lane_world_z(p.get("lane")))
	p.group.rotation.y = 0.0
	p.passengers = []
	for i in 3:
		CampCommon.spawn_campaign_robot(p.get("group").position.x, p.get("group").position.z, 8.0, classes[i], true)
		var z = St.robots[St.robots.size() - 1]
		z.mounted = true
		z.mountSlot = i
		z.pickup = p
		z.state = "mounted"
		z.moving = false
		z.aiming = true
		z.encounter = "pickup-%s" % [Kit.s(pickups_spawned + 1.0)]
		p.get("passengers").append(z)
	pickups_spawned += 1.0
	if not first_pickup_shown:
		first_pickup_shown = true
		queue_dialogue("pickupSystem")
		queue_dialogue("pickupGibran")
		Dom.show_stage_msg("DESTROY ALL THREE RIDERS TO DISABLE EACH PURSUIT VEHICLE", 5200.0)
	return p


static func destroy_pickup(p):
	if Kit.truthy(p.get("wreck")):
		return
	p.wreck = true
	p.wreckT = 0.0
	pickups_destroyed += 1.0
	var px = p.get("group").position.x
	var pz = p.get("group").position.z
	Fx.explode_at(Vector3(px, 7.0, pz), 0.1, 0.0, Sfx.sfx_tank_explode)
	Gore.spawn_gibs(px, 9.0, pz, 14.0, -1.0, 0.0, 2.0, Palette.PAL.gunmetal, 0.4, LTV_OIL)
	Gore.spawn_gibs(px, 6.0, pz, 8.0, 1.0, 0.4, 1.5, Palette.PAL.steel, 0.4, LTV_OIL)
	Fx.spawn_ground_puff(px, pz, 0x6b5a44, 6.0, 1.6)
	EnemyPickup.wreck_enemy_pickup(p)
	Rig.add_cam_shake(2.6)
	if fmod(pickups_destroyed, maxf(1.0, Cfg.data.campaign.stage8.ammoEveryDestroyedPickups)) == 0.0:
		var w = Weapons.current_weapon if Kit.at(St.player.get("owned"), Weapons.current_weapon) else "pistol"
		Drops.spawn_ammo_drop(current_x, current_z, w, 12.0)


static func vehicle_boxes_overlap(ax, az, a_length, a_width, a_yaw, bx, bz, b_length, b_width, b_yaw):
	var dx = bx - ax
	var dz = bz - az
	var afx = cos(a_yaw)
	var afz = -sin(a_yaw)
	var asx = sin(a_yaw)
	var asz = cos(a_yaw)
	var bfx = cos(b_yaw)
	var bfz = -sin(b_yaw)
	var bsx = sin(b_yaw)
	var bsz = cos(b_yaw)
	var al = a_length * 0.5
	var aw = a_width * 0.5
	var bl = b_length * 0.5
	var bw = b_width * 0.5
	var overlaps = func(ux, uz):
		return absf(dx * ux + dz * uz) <= al * absf(afx * ux + afz * uz) + aw * absf(asx * ux + asz * uz) + bl * absf(bfx * ux + bfz * uz) + bw * absf(bsx * ux + bsz * uz)
	return overlaps.call(afx, afz) and overlaps.call(asx, asz) and overlaps.call(bfx, bfz) and overlaps.call(bsx, bsz)


static func player_vehicle_yaw():
	var max_v = Cfg.data.campaign.stage8.laneWidth / maxf(0.05, Cfg.data.campaign.stage8.laneChangeSec)
	return -clampf(steer_vel / max_v, -1.0, 1.0) * 0.16


static func pickup_hits_player_vehicle(p):
	if not p or Kit.truthy(p.get("wreck")) or tactical_vehicle == null or p.get("dimensionsWorld") == null:
		return false
	var player_dims = tactical_vehicle.get("dimensionsWorld")
	var player_x = current_x + 0.62 * tactical_vehicle.get("scaleX")
	return vehicle_boxes_overlap(player_x, current_z, Kit.len_of(player_dims), player_dims.get("width"), player_vehicle_yaw(), p.get("group").position.x, p.get("group").position.z, Kit.len_of(p.get("dimensionsWorld")), p.get("dimensionsWorld").get("width"), p.get("group").rotation.y)


static func detonate_pickup(p, player_damage = 0.0):
	if player_damage == null:
		player_damage = 0.0
	if not p or not p.get("active") or Kit.truthy(p.get("wreck")):
		return false
	var px = p.get("group").position.x
	var pz = p.get("group").position.z
	for i in range(St.robots.size() - 1, -1, -1):
		if Kit.same(St.robots[i].get("pickup"), p):
			Robots.kill_robot(i, {cause = "explosion"})
	destroy_pickup(p)
	if player_damage > 0.0:
		Robots.damage_player_impact(player_damage, px, pz)
	return true


static func update_pickups(dt):
	var c = Cfg.data.campaign.stage8
	for p in pickup_pool:
		if p.get("active"):
			var living = p.get("passengers").filter(func(z): return Kit.includes(St.robots, z))
			if not Kit.truthy(p.get("wreck")) and living.size() == 0.0:
				destroy_pickup(p)
			if Kit.truthy(p.get("wreck")):
				p.group.position.x -= road_speed() * dt * maxf(1.0, 1.35 - p.get("wreckT") * 0.7)
				EnemyPickup.update_enemy_pickup_visual(p, dt, {active = true, wreck = true, speed = c.get("pickupSpeed")})
				if p.get("wreckT", NAN) >= c.get("pickupWreckSec", NAN) or p.get("group").position.x < current_x - 250.0:
					EnemyPickup.reset_enemy_pickup_visual(p)
				continue
			p.group.position.x += (p.get("targetX") - p.get("group").position.x) * minf(1.0, dt * c.get("pickupApproachRate"))
			p.group.position.z += (lane_world_z(p.get("lane")) - p.get("group").position.z) * minf(1.0, dt * 2.2)
			EnemyPickup.update_enemy_pickup_visual(p, dt, {active = true, wreck = false, speed = c.get("pickupSpeed")})
			if pickup_hits_player_vehicle(p):
				detonate_pickup(p, Kit.nn(c.get("pickupRamDamage"), 40.0))


static func update_ground_spawner(dt):
	var c = Cfg.data.campaign.stage8
	if pickups_spawned >= c.get("groundPickupTarget", NAN):
		return
	ground_spawn_t -= dt
	if ground_spawn_t > 0.0 or active_pickup_count() >= c.get("maxActivePickups", NAN) or not free_pickup():
		return
	var loads = Kit.or_(c.get("groundLoads"), [])
	var classes = loads[fmod(pickups_spawned, loads.size())] if loads.size() else ["B", "B", "A"]
	if spawn_pickup(classes, pickups_spawned):
		ground_spawn_t = c.get("groundSpawnGapSec")
		var every = maxf(1.0, Kit.i32(c.get("barrelDropper").get("everyPickups")))
		if fmod(pickups_spawned, every) == 0.0:
			spawn_hauler()


static func spawn_hauler(opts = null):
	var t = Stage8BarrelDropper.spawn_barrel_dropper(barrel_rig, barrel_ctx(0.0), opts)
	if not t:
		return null
	haulers_spawned += 1.0
	return t


static func finish_opening(skipped = false):
	if skipped:
		reset_dialogue()
	cleanup_cine(Cfg.data.campaign.stage8.fadeSec)
	phase = "highway"
	Dom.show_stage_msg("SURVIVE THE CISUMDAWU PURSUIT", 5000.0)


static func start_opening():
	Inp.release_inputs()
	Plr.clear_move_target()
	St.keys.d = false
	St.keys.s = St.keys.get("d")
	St.keys.a = St.keys.get("s")
	St.keys.w = St.keys.get("a")
	St.set_cinematic_active(true)
	Dom.set_cine_bars(true)
	Dom.set_cine_fade(0.0, 0.0)
	cine = {kind = "opening", t = 0.0, fadeIn = true, dialogueStarted = false, fading = false, fadeT = 0.0}
	cine_cam = Vector3(-135.0, 88.0, 92.0)
	Rig.set_cine_focus(current_x + 12.0, current_z, true)
	Dom.show_cutscene_skip(func(): return finish_opening(true))


static func start_gunship_intro():
	if phase == "gunshipIntro" or phase == "gunshipBattle":
		return
	Stage8BarrelDropper.clear_barrel_droppers(barrel_rig)
	Dom.hide_boss_hud()
	phase = "gunshipIntro"
	Inp.release_inputs()
	Plr.clear_move_target()
	St.set_cinematic_active(true)
	Dom.set_cine_bars(true)
	Dom.set_cine_fade(1.0, 0.0)
	CombatGunship.reset_combat_gunship(gunship, {active = true, x = current_x + 150.0, y = 55.0, z = 0.0, holdSec = 1.0})
	start_rotor_loop()
	cine = {kind = "gunship", t = 0.0, fadeIn = false, dialogueStarted = false, fading = false, fadeT = 0.0}
	cine_cam = Vector3(-90.0, 92.0, 118.0)
	Rig.set_cine_focus(current_x + 100.0, 0.0, true)
	Dom.show_cutscene_skip(func(): return finish_gunship_intro(true))


static func finish_gunship_intro(skipped = false):
	if skipped:
		reset_dialogue()
	cleanup_cine(Cfg.data.campaign.stage8.fadeSec)
	phase = "gunshipBattle"
	Sfx.start_boss_music()
	Dom.show_stage_msg("DESTROY THE N.U.S.A. COMBAT GUNSHIP", 4500.0)
	sync_gunship_boss_hud()


static func start_arrival():
	if phase == "arrival" or complete:
		return
	phase = "arrival"
	Inp.release_inputs()
	Plr.clear_move_target()
	Stage8BarrelDropper.clear_barrel_droppers(barrel_rig)
	St.set_cinematic_active(true)
	Dom.set_cine_bars(true)
	Dom.set_cine_fade(1.0, Cfg.data.campaign.stage8.fadeSec)
	cine = {kind = "arrival", stage = "fadeOut", t = 0.0, stageT = 0.0, swapped = false}
	cine_cam = Vector3(-120.0, 86.0, 88.0)
	Dom.show_cutscene_skip(finish_stage)


static func swap_to_airport():
	if Kit.g(cine, "swapped"):
		return
	cine.swapped = true
	road_root.visible = false
	airport_root.visible = true
	current_x = AIRPORT_X - 210.0
	advance_vel = 0.0
	for p in pickup_pool:
		EnemyPickup.reset_enemy_pickup_visual(p)
	current_z = 0.0
	lane_index = nearest_lane(0.0)
	steer_vel = 0.0
	Rig.camera.position = Vector3(AIRPORT_X - 210.0, Cfg.data.player.eyeHeight, 0.0)
	tactical_vehicle.group.position = Vector3(Rig.camera.position.x + 0.62 * tactical_vehicle.get("scaleX"), 0.0, 0.0)
	Avatar.set_avatar_vehicle_pose(true, tactical_vehicle.get("gunnerPoseHeight"))
	Rig.set_cine_focus(Rig.camera.position.x + 120.0, 0.0, true)
	Dom.set_cine_fade(0.0, Cfg.data.campaign.stage8.fadeSec)
	queue_dialogue("arrivalSystem")
	queue_dialogue("arrivalCommand")
	queue_dialogue("arrivalGibran")


static func cleanup_cine(reveal_sec = 0.0):
	if reveal_sec == null:
		reveal_sec = 0.0
	cine = null
	Dom.hide_cutscene_skip()
	Rig.set_cine_focus(null)
	Dom.set_cine_bars(false)
	Dom.set_cine_fade(0.0, reveal_sec)
	St.set_cinematic_active(false)
	Avatar.set_avatar_radio_pose(false)


static func finish_stage():
	if complete:
		return
	complete = true
	phase = "complete"
	reset_dialogue()
	Dom.hide_boss_hud()
	road_root.visible = false
	airport_root.visible = true
	stop_vehicle_loop()
	stop_rotor_loop()
	Sfx.stop_music()
	CombatGunship.reset_combat_gunship(gunship, {active = false})
	cleanup_cine(0.0)
	Avatar.set_avatar_vehicle_pose(false)
	Avatar.set_avatar_carried(false)
	if Avatar.avatar_group:
		Avatar.avatar_group.visible = true
	Rig.camera.position = Vector3(AIRPORT_X + 105.0, Cfg.data.player.eyeHeight, 14.0)
	Transition.begin_stage_transition(SceneMan.stage_scene_for(9.0))


static func update_cine(dt):
	if cine == null:
		return
	cine.t += dt
	if cine.get("stageT") != null:
		cine.stageT += dt
	var c = Cfg.data.campaign.stage8
	if cine.get("kind") != "arrival" and not cine.get("fadeIn"):
		cine.fadeIn = true
		Dom.set_cine_fade(0.0, c.get("fadeSec"))
	if cine.get("kind") == "opening":
		update_road(dt * 0.55)
		sync_vehicle(dt)
		var k = minf(1.0, cine.get("t") / maxf(1.0, c.get("openingMinSec")))
		cine_cam.x = -135.0 + k * 35.0
		cine_cam.y = 88.0 + k * 18.0
		cine_cam.z = 92.0 - k * 18.0
		Rig.set_cine_focus(current_x + 10.0 + k * 22.0, current_z, true)
		if not cine.get("dialogueStarted") and cine.get("t", NAN) >= c.get("openingDialogueDelaySec", NAN):
			cine.dialogueStarted = true
			queue_dialogue("openingSystem")
			queue_dialogue("openingGibran")
			queue_dialogue("openingCommand")
		if not cine.get("fading") and cine.get("t", NAN) >= c.get("openingMinSec", NAN) and not dialogue_current and not dialogue_queue.size():
			cine.fading = true
			cine.fadeT = 0.0
			Dom.set_cine_fade(1.0, c.get("fadeSec"))
		if cine.get("fading"):
			cine.fadeT += dt
			if cine.get("fadeT", NAN) >= c.get("fadeSec", NAN):
				finish_opening(false)
	elif cine.get("kind") == "gunship":
		update_road(dt)
		sync_vehicle(dt)
		gunship.parts.group.position.x = current_x + 188.0 - minf(1.0, cine.get("t") / 5.0) * 52.0
		gunship.parts.group.position.y = 58.0 - minf(1.0, cine.get("t") / 5.0) * 16.0
		gunship.parts.rotor.rotation.y += dt * 28.0
		gunship.parts.tailRotor.rotation.z += dt * 34.0
		Rig.set_cine_focus(gunship.get("parts").get("group").position.x, gunship.get("parts").get("group").position.z, true)
		if not cine.get("dialogueStarted") and cine.get("t", NAN) >= 0.5:
			cine.dialogueStarted = true
			queue_dialogue("gunshipCommand")
			queue_dialogue("gunshipGibran")
		if not cine.get("fading") and cine.get("t", NAN) >= c.get("gunshipIntroMinSec", NAN) and not dialogue_current and not dialogue_queue.size():
			cine.fading = true
			cine.fadeT = 0.0
			Dom.set_cine_fade(1.0, c.get("fadeSec"))
		if cine.get("fading"):
			cine.fadeT += dt
			if cine.get("fadeT", NAN) >= c.get("fadeSec", NAN):
				finish_gunship_intro(false)
	elif cine.get("kind") == "arrival":
		if cine.get("stage") == "fadeOut":
			update_road(dt)
			sync_vehicle(dt)
			if cine.get("stageT", NAN) >= c.get("fadeSec", NAN):
				cine.stage = "airport"
				cine.stageT = 0.0
				swap_to_airport()
		else:
			var k = minf(1.0, cine.get("stageT") / maxf(6.0, c.get("arrivalMinSec")))
			Rig.camera.position.x = AIRPORT_X - 210.0 + k * 315.0
			Rig.camera.position.z = 0.0
			tactical_vehicle.group.position = Vector3(Rig.camera.position.x + 0.62 * tactical_vehicle.get("scaleX"), 0.0, 0.0)
			TacticalVehicle.update_tactical_vehicle_visual(tactical_vehicle, dt, {
				doorOpen = 0.0, hatchOpen = 1.0 - minf(1.0, k * 2.0), engineOn = k < 0.94,
				speed = road_speed() * (1.0 - k),
			})
			if k > 0.58 and Avatar.avatar_group:
				Avatar.avatar_group.visible = false
			Rig.set_cine_focus(Rig.camera.position.x + 75.0, 0.0, true)
			cine_cam.x = -120.0 - k * 24.0
			cine_cam.y = 86.0 + k * 28.0
			cine_cam.z = 88.0 + k * 16.0
			if cine.get("stageT", NAN) >= c.get("arrivalMinSec", NAN) and not dialogue_current and not dialogue_queue.size():
				finish_stage()


static func update_journey(dt):
	if phase == "highway":
		phase = "groundPursuit"
	if not phase in ["groundPursuit", "bossApproach"]:
		return
	update_road(dt)
	update_pickups(dt)
	if phase == "groundPursuit":
		update_ground_spawner(dt)
		if pickups_destroyed >= Cfg.data.campaign.stage8.groundPickupTarget:
			phase = "bossApproach"
			boss_approach_t = 0.0
			Dom.show_stage_msg("ALL PURSUIT VEHICLES DESTROYED — AIR CONTACT INBOUND", 4400.0)
	else:
		boss_approach_t += dt
		if boss_approach_t >= Cfg.data.campaign.stage8.bossApproachDelaySec and active_pursuer_count() == 0.0:
			start_gunship_intro()


static func boss_escort_live():
	var t = boss_hauler
	var p = boss_carrier
	var _v1 = (not Kit.truthy(t.get("wreck")) if not (not t) and t.get("active") else null)
	return (_v1 if Kit.truthy(_v1) else (not Kit.truthy(p.get("wreck")) if not (not p) and p.get("active") else null))


static func spawn_boss_escort():
	var c = Kit.or_(Cfg.data.campaign.stage8.get("bossEscort"), {})
	boss_hauler = spawn_hauler({endless = true, maxActive = BOSS_ESCORT_TRUCKS})
	var load_ = c.get("load") if c.get("load") and Kit.len_of(c.get("load")) == 3.0 else ["B", "B", "A"]
	boss_carrier = spawn_pickup(load_, pickups_spawned)
	boss_escort_waves += 1.0
	return not (not (boss_hauler or boss_carrier))


static func update_boss_escort(dt):
	var c = Kit.or_(Cfg.data.campaign.stage8.get("bossEscort"), {})
	if phase != "gunshipBattle" or gunship == null or gunship.get("dead"):
		return
	if gunship.get("hp", NAN) > gunship.get("maxHp") * Kit.nn(c.get("hpFrac"), 0.5):
		return
	if boss_escort_live():
		boss_escort_t = -1.0
		return
	if boss_escort_t < 0.0:
		boss_escort_t = Kit.nn(c.get("firstDelaySec"), 4.0) if boss_escort_waves == 0.0 else Kit.nn(c.get("respawnDelaySec"), 3.0)
	boss_escort_t -= dt
	if boss_escort_t > 0.0:
		return
	boss_escort_t = -1.0
	spawn_boss_escort()


static func detonate_boss_escort():
	if barrel_rig != null:
		for t in barrel_rig.get("trucks"):
			if t.get("active") and not Kit.truthy(t.get("wreck")):
				Stage8BarrelDropper.damage_barrel_dropper(barrel_rig, t, t.get("hp"), on_hauler_killed)
	for p in pickup_pool:
		if p.get("active") and not Kit.truthy(p.get("wreck")):
			for i in range(St.robots.size() - 1, -1, -1):
				if Kit.same(St.robots[i].get("pickup"), p):
					Robots.kill_robot(i, {cause = "explosion"})
			destroy_pickup(p)
	boss_hauler = null
	boss_carrier = null
	boss_escort_t = -1.0


static func update_boss(dt):
	if phase != "gunshipBattle" and phase != "gunshipDeath":
		return
	update_road(dt)
	update_pickups(dt)
	update_boss_escort(dt)
	CombatGunship.update_combat_gunship(gunship, dt, {
		playerLane = lane_index, laneZ = lane_world_z, roadX = current_x, playerVZ = steer_vel,
		laneOf = nearest_lane, bossX = current_x + 130.0, bossZ = 0.0,
		allowAttack = phase == "gunshipBattle",
	})
	if phase == "gunshipBattle" and gunship.get("dead"):
		phase = "gunshipDeath"
		Sfx.stop_music()
		stop_rotor_loop()
		death_delay_t = -1.0
		Dom.hide_boss_hud()
		detonate_boss_escort()
	if phase == "gunshipDeath" and gunship.get("deathDone"):
		if death_delay_t < 0.0:
			death_delay_t = 0.0
			queue_dialogue("bossDown")
			Dom.show_stage_msg("COMBAT GUNSHIP DESTROYED — KERTAJATI AHEAD", 4200.0)
		death_delay_t += dt
		if death_delay_t >= Cfg.data.campaign.stage8.gunshipDeathDelaySec and not dialogue_current and not dialogue_queue.size():
			start_arrival()
	sync_gunship_boss_hud()


static func sync_gunship_boss_hud():
	if phase != "gunshipBattle" or gunship == null or not gunship.get("active") or gunship.get("dead"):
		Dom.hide_boss_hud()
		return
	var b = Cfg.data.campaign.bosses.gunship
	var attack_state = Kit.or_(gunship.get("attackState"), "cooldown")
	var state = "ENRAGED" if gunship.get("hp", NAN) <= gunship.get("maxHp") * Kit.nn(b.get("enrageHpFrac"), 0.5) else "TARGETING" if attack_state == "telegraph" else "MACHINE GUN" if attack_state == "mg" else "CANNON" if attack_state == "cannon" else "MISSILE LOCK" if attack_state == "missile" else "ENGAGED"
	Dom.set_boss_hud({name = "N.U.S.A. COMBAT GUNSHIP", hp = gunship.get("hp"), maxHp = gunship.get("maxHp"), state = state})


static func wreck_player_vehicle(dirx = -1.0, dirz = 0.0):
	if dirx == null:
		dirx = -1.0
	if dirz == null:
		dirz = 0.0
	if tactical_vehicle == null or tactical_vehicle.get("wrecked"):
		return
	var x = Kit.or_(tactical_vehicle.get("group").position.x, current_x)
	var z = Kit.or_(tactical_vehicle.get("group").position.z, current_z)
	stop_vehicle_loop()
	Fx.explode_at(Vector3(x, 12.0, z), 0.1, 0.0, Sfx.sfx_tank_explode)
	Fx.explode_at(Vector3(x - 6.0, 4.0, z), 0.1, 0.0, Sfx.sfx_tank_explode)
	Fx.spawn_ground_puff(x, z, 0x6b5a44, 10.0, 2.2)
	Gore.spawn_gibs(x, 14.0, z, 16.0, dirx, dirz, 2.6, Palette.PAL.gunmetal, 0.4, LTV_OIL)
	Gore.spawn_gibs(x, 9.0, z, 12.0, -dirx, -dirz, 2.0, Palette.PAL.steel, 0.4, LTV_OIL)
	Gore.spawn_gibs(x, 6.0, z, 8.0, 0.0, 1.0, 1.5, Palette.PAL.rubber, 0.4, LTV_OIL)
	Rig.add_cam_shake(26.0)
	TacticalVehicle.wreck_tactical_vehicle(tactical_vehicle)


static func reset_stage():
	phase = "opening"
	complete = false
	stage_elapsed = 0.0
	ground_spawn_t = Cfg.data.campaign.stage8.groundStartDelaySec
	boss_approach_t = 0.0
	pickups_spawned = 0.0
	pickups_destroyed = 0.0
	first_pickup_shown = false
	death_delay_t = 0.0
	lane_index = 1.0
	steer_vel = 0.0
	current_x = PLAYER_X
	advance_vel = 0.0
	advance_bounds_fov = NAN
	advance_bounds_aspect = NAN
	current_z = lane_world_z(1.0)
	road_wraps = 0.0
	dust_cursor = 0.0
	reset_dialogue()
	stop_vehicle_loop()
	stop_rotor_loop()
	Sfx.stop_music()
	Dom.hide_boss_hud()
	if cine != null:
		cleanup_cine(0.0)
	road_root.visible = true
	airport_root.visible = false
	for i in road_modules.size():
		road_modules[i].position.x = OX + (i - (ROAD_MODULES - 1.0) / 2.0) * MODULE_LEN
	Stage8Scenery.reset_stage8_scenery(scenery)
	Stage8BarrelDropper.reset_barrel_droppers(barrel_rig)
	haulers_spawned = 0.0
	boss_escort_t = -1.0
	boss_escort_waves = 0.0
	boss_hauler = null
	boss_carrier = null
	for p in pickup_pool:
		EnemyPickup.reset_enemy_pickup_visual(p)
	for d in dust_pool:
		d.visible = false
	CombatGunship.reset_combat_gunship(gunship, {active = false})
	TacticalVehicle.reset_tactical_vehicle_visual(tactical_vehicle)
	tactical_vehicle.group.visible = true
	if Avatar.avatar_group:
		Avatar.avatar_group.visible = true
	Avatar.set_avatar_vehicle_pose(true, tactical_vehicle.get("gunnerPoseHeight"))
	Avatar.set_avatar_radio_pose(false)
	Avatar.set_avatar_carried(true)
	Avatar.set_avatar_vehicle_lean(0.0)
	Avatar.set_avatar_vehicle_lean_cage(tactical_vehicle.get("hatchHalfZ"))
	Dom.set_cine_bars(false)
	Dom.set_cine_fade(0.0, 0.0)
	sync_vehicle(0.0)


static func start_vehicle_loop():
	if Kit.truthy(vehicle_loop):
		return
	vehicle_loop = Sfx.play_loop_sfx(Sfx.sfx_tank_move, 0.18)
	vehicle_loop.playbackRate = 1.65


static func stop_vehicle_loop():
	if Kit.truthy(vehicle_loop):
		Sfx.stop_loop_sfx(vehicle_loop)
		vehicle_loop = null


static func start_rotor_loop():
	if Kit.truthy(rotor_loop):
		return
	rotor_loop = Sfx.play_loop_sfx(Sfx.sfx_heli, 0.42)
	rotor_loop.playbackRate = 1.18


static func stop_rotor_loop():
	if Kit.truthy(rotor_loop):
		Sfx.stop_loop_sfx(rotor_loop)
		rotor_loop = null


func id():
	return "campaign-8"


func lights_key():
	return "campaign-8"


func tutorial_profile():
	return "stage8"


func enter(_a0 = null):
	SaveGame.save_campaign_stage(8.0)
	ensure_world()
	for i in range(St.robots.size() - 1, -1, -1):
		Robots.dispose_robot(St.robots[i])
		Rig.scene.remove(St.robots[i].get("mesh"))
		St.robots.remove_at(i)
	reset_stage()
	Lighting.apply_light_preset(Rig.scene, "night")
	Cityscape.enter_city_env()
	Rig.camera.position = Vector3(current_x, Cfg.data.player.eyeHeight, current_z)
	Rig.camera.quaternion = Quaternion(0.0, -0.7071, 0.0, 0.7071)
	St.player.vy = 0.0
	St.player.onGround = true
	start_vehicle_loop()
	start_opening()
	Hud.update_ui()


func exit():
	reset_dialogue()
	if cine != null:
		cleanup_cine(0.0)
	Dom.hide_boss_hud()
	stop_vehicle_loop()
	stop_rotor_loop()
	Sfx.stop_music()
	Avatar.set_avatar_vehicle_pose(false)
	Avatar.set_avatar_radio_pose(false)
	Avatar.set_avatar_carried(false)
	Avatar.set_avatar_vehicle_lean(0.0)
	Avatar.set_avatar_vehicle_lean_cage(0.0)
	if Avatar.avatar_group:
		Avatar.avatar_group.visible = true
	for p in pickup_pool:
		EnemyPickup.reset_enemy_pickup_visual(p)
	Stage8BarrelDropper.clear_barrel_droppers(barrel_rig)
	CombatGunship.reset_combat_gunship(gunship, {active = false})


func restart_scene():
	return SceneMan.stage_scene_for(1.0)


func cheat_skip_to_stage(n = null):
	return Transition.campaign_jump_to_stage(n)


func award_kill(z = null):
	var value = Kit.nn(Kit.at(Cfg.data.drops.get("loot"), z.get("kind")), Cfg.data.drops.loot.get("C"))
	Drops.spawn_loot(current_x, z.get("mesh").position.z, value, 1.0)


func update_mode(dt = null, _a1 = null):
	stage_elapsed += dt
	update_dialogue(dt)
	update_cine(dt)
	update_dust(dt)
	update_haulers(dt)
	if cine != null or complete:
		sync_scenery_act()
		Hud.update_ui()
		return
	update_journey(dt)
	update_boss(dt)
	sync_vehicle(dt)
	sync_scenery_act()
	Hud.update_ui()


func update_player_control(dt = null, _a1 = null):
	update_lane_control(dt)
	return true


func camera_anchor():
	if cine != null or phase == "arrival" or phase == "complete":
		return null
	return {x = PLAYER_X, y = Cfg.data.player.eyeHeight, z = S8_START.z}


func on_player_death(dirx = null, dirz = null):
	wreck_player_vehicle(dirx, dirz)


func allows_player_action(action = null):
	return not action in ["moveTarget", "dodge", "melee"]


func player_collide(pos = null, _a1 = null, _a2 = null, _a3 = null):
	var free_ = phase == "arrival" or phase == "complete"
	pos.x = pos.x if free_ else clampf(current_x, advance_min_x(), advance_max_x())
	pos.z = pos.z if free_ else current_z


func ground_height(_a0 = null, _a1 = null, _a2 = null):
	return 0.0


func bullet_blocked(_a0 = null):
	return false


func blast_blocked(_a0 = null, _a1 = null, _a2 = null, _a3 = null, _a4 = null):
	return false


func grenade_collide(_a0 = null, _a1 = null, _a2 = null):
	pass


func robot_ai(z = null, _a1 = null, _a2 = null):
	if z.get("stage") != 8.0 or not z.get("mounted") or not Kit.truthy(z.get("pickup")) or Kit.truthy(z.get("pickup").get("wreck")):
		return {skip = true}
	mount_pos = EnemyPickup.enemy_pickup_passenger_world(z.get("pickup"), z.get("mountSlot"), mount_pos)
	z.mesh.position = mount_pos
	z.groundY = mount_pos.y
	z.state = "mounted"
	z.moving = false
	z.aiming = true
	z.losOK = true
	var dx = Rig.camera.position.x - z.get("mesh").position.x
	var dz = Rig.camera.position.z - z.get("mesh").position.z
	z.mesh.rotation.y = atan2(dx, dz)
	return {chaseDist = Kit.hypot(dx, dz)}


func clamp_robot(z = null, _a1 = null, _a2 = null):
	if z.get("mounted") and Kit.truthy(z.get("pickup")):
		mount_pos = EnemyPickup.enemy_pickup_passenger_world(z.get("pickup"), z.get("mountSlot"), mount_pos)
		z.mesh.position = mount_pos


func clamp_drop_pos(x = null, z = null):
	return [clampf(x, current_x - 20.0, current_x + 24.0), clampf(z, lane_world_z(0.0), lane_world_z(6.0))]


func hud_status():
	if phase == "opening":
		return "Survive the ambush"
	if phase == "groundPursuit" or phase == "highway":
		return "Destroy the pursuit vehicles"
	if phase == "bossApproach":
		return "Prepare for incoming air contact"
	if phase == "gunshipIntro":
		return "Track the airborne contact"
	if phase == "gunshipBattle":
		return "Destroy the combat gunship"
	if phase == "gunshipDeath":
		return "Confirm the gunship kill"
	if phase == "arrival":
		return "Approach the airport"
	return "Complete the route"


func radar_landmarks(plot = null):
	if phase == "gunshipBattle" or phase == "gunshipDeath":
		plot.call(gunship.get("parts").get("group").position.x - Rig.camera.position.x, gunship.get("parts").get("group").position.z - Rig.camera.position.z, "#ff4a3c", 6.0, true)
		return
	for p in pickup_pool:
		if p.get("active") and not Kit.truthy(p.get("wreck")):
			plot.call(p.get("group").position.x - Rig.camera.position.x, p.get("group").position.z - Rig.camera.position.z, "#ffb03b", 4.0, true)
	var bd = Stage8BarrelDropper.barrel_dropper_debug(barrel_rig)
	if bd != null:
		for t in bd.get("trucks"):
			if t.get("active") and not Kit.truthy(t.get("wreck")):
				plot.call(t.x - Rig.camera.position.x, t.z - Rig.camera.position.z, "#ff4a3c", 5.0, true)
		for b in bd.get("dropped"):
			plot.call(b.x - Rig.camera.position.x, b.z - Rig.camera.position.z, "#ff4a3c", 3.0, true)


func cam_offset():
	return cine_cam if cine != null else drive_cam
