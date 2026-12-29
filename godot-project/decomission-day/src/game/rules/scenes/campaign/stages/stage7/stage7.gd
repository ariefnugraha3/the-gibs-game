class_name GameStage7
extends "res://src/game/engine/scene_hooks.gd"

# port dari src/scenes/campaign/stages/stage7/index.js

const AsciiCine = preload("res://src/game/engine/ascii_cine.gd")
const Avatar = preload("res://src/game/rules/entities/avatar.gd")
const Barrels = preload("res://src/game/rules/entities/barrels.gd")
const Batch = preload("res://src/game/engine/batch.gd")
const CampCommon = preload("res://src/game/rules/scenes/campaign/utility/camp_common.gd")
const Cfg = preload("res://src/game/engine/cfg.gd")
const Cityscape = preload("res://src/game/rules/scenes/campaign/utility/cityscape.gd")
const Coll = preload("res://src/game/engine/coll.gd")
const Crates = preload("res://src/game/rules/entities/crates.gd")
const Dlg = preload("res://src/game/engine/dlg.gd")
const Dom = preload("res://src/game/engine/dom.gd")
const Drops = preload("res://src/game/rules/entities/drops.gd")
const FuturisticSUV = preload("res://src/game/engine/futuristic_suv.gd")
const FuturisticSedan = preload("res://src/game/engine/futuristic_sedan.gd")
const Fx = preload("res://src/game/engine/fx.gd")
const Geo = preload("res://src/game/engine/geo.gd")
const Grp = preload("res://src/game/engine/grp.gd")
const Hud = preload("res://src/game/engine/hud.gd")
const Inp = preload("res://src/game/engine/inp.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Lamp = preload("res://src/game/engine/lamp.gd")
const Lighting = preload("res://src/game/engine/lighting.gd")
const Msh = preload("res://src/game/engine/msh.gd")
const Mth = preload("res://src/game/rules/core/mth.gd")
const Mtl = preload("res://src/game/engine/mtl.gd")
const Nav = preload("res://src/game/engine/nav.gd")
const Occlusion = preload("res://src/game/engine/occlusion.gd")
const Palette = preload("res://src/game/engine/palette_.gd")
const Plr = preload("res://src/game/rules/entities/plr.gd")
const Rig = preload("res://src/game/engine/rig.gd")
const Robots = preload("res://src/game/rules/entities/robots.gd")
const SaveGame = preload("res://src/game/engine/save_game.gd")
const SceneMan = preload("res://src/game/rules/core/scene_man.gd")
const Sfx = preload("res://src/game/engine/sfx.gd")
const Shp = preload("res://src/game/engine/shp.gd")
const SpawnRig = preload("res://src/game/rules/entities/spawn_rig.gd")
const St = preload("res://src/game/rules/core/st.gd")
const Stage7City = preload("res://src/game/rules/scenes/campaign/stages/stage7/stage7_city.gd")
const Stage7RoadVehicles = preload("res://src/game/rules/scenes/campaign/stages/stage7/stage7_road_vehicles.gd")
const TacticalVehicle = preload("res://src/game/rules/entities/tactical_vehicle.gd")
const Tank = preload("res://src/game/rules/entities/tank.gd")
const Tex = preload("res://src/game/engine/tex.gd")
const Transition = preload("res://src/game/rules/scenes/campaign/utility/transition.gd")
const V3 = preload("res://src/game/engine/v3.gd")
const WorldReg = preload("res://src/game/engine/world_reg.gd")

const OX := 0.0
const OZ := 0.0
const NAV_CELL := 14.0
const BLOCKER_BIN_METERS := 50.0
const BLOCKER_BIN_WORLD := BLOCKER_BIN_METERS * Cfg.CAMP_M
const VEHICLE_CHUNK_METERS := 125.0
const NIGHT_ENV := {background = 0x161a24, fogColor = 0x20283a}
const PLAY_CAM := {x = 70.7, y = 116.0, z = 70.7}
const LANDMARK_CAM := {x = 150.0, y = 230.0, z = 150.0}
const CAR_OPEN_PATTERNS := [[0.0, 1.0, 2.0], [5.0, 6.0, 7.0], [2.0, 3.0, 4.0], [0.0, 4.0, 7.0], [1.0, 5.0, 6.0]]
const SCATTER_VEHICLE_TYPES := ["pickup", "sedan", "container-truck", "suv", "dump-truck", "sedan", "bus", "pickup", "tanker-truck", "suv"]
const S7_OCC := "campaign-7"

const OPENING_SHOTS := {openingCommand = "deck", openingGibran = "deck_man"}

static var MORTAR_UP = null
static var mortar_velocity = null
static var gameplay_cam = null
static var S7_START = null
static var S7_EAST_END = null
static var S7_WEST_END = null
static var S7_LANDMARK = null
static var S7_TOLL = null
static var S7_VEHICLE = null
static var S7_RAMPS = null
static var S7_CARS = null
static var S7_MACHINE_POINTS = null
static var STAGE7_DIALOGUE = null
static var layout = null
static var vehicle_object = null
static var built = null
static var world_root = null
static var nav_grid = null
static var nav_bounds = null
static var static_batch = null
static var blockers = null
static var prop_records = null
static var stage_lights = null
static var lamp_specs = null
static var blocker_bins = null
static var blocker_scratch = null
static var blocker_query_stamp = null
static var car_records = null
static var ramp_records = null
static var shoulder_records = null
static var support_records = null
static var lower_road_records = null
static var rain_pool = null
static var ripple_pool = null
static var spark_pool = null
static var exhaust_pool = null
static var mortar_pool = null
static var mortar_blast_origins = null
static var markers = null
static var spawn_machines = null
static var machine_births = null
static var supply_placements = null
static var crate_placements = null
static var barrel_placements = null
static var encounter_placements = null
static var tactical_vehicle = null
static var toll_barrier = null
static var exhaust_cursor = null
static var city_stats = null
static var landmark_cable_count = null
static var landmark_cable_anchor_max_z = null
static var landmark_piece_count = null
static var landmark_cable_front_count = null
static var landmark_cable_back_count = null
static var landmark_cable_thickness = null
static var road_skin_segment_count = null
static var vehicle_chunk_stats = null
static var landmark_seen = null
static var toll_sighted = null
static var phase = null
static var complete = null
static var stage_elapsed = null
static var barrier_broken = null
static var cine = null
static var vehicle_loop = null
static var mortar_armed = null
static var mortar_timer = null
static var mortar_shots = null
static var mortar_impacts = null
static var mortar_cursor = null
static var mortar_last_impact = null
static var cine_cam = null
static var dialogue_current = null
static var dialogue_queue = null
static var dialogue_seen = null
static var dialogue_t = null
static var dialogue_chars = null
static var stage7_scene = null


static func _boot():
	MORTAR_UP = Vector3(0.0, 1.0, 0.0)
	mortar_velocity = Vector3()
	gameplay_cam = Kit.merge([PLAY_CAM])
	S7_START = {x = OX, z = OZ}
	S7_EAST_END = {x = OX, z = OZ}
	S7_WEST_END = {x = OX, z = OZ}
	S7_LANDMARK = {x = OX, z = OZ}
	S7_TOLL = {x = OX, z = OZ}
	S7_VEHICLE = {x = OX, z = OZ}
	S7_RAMPS = []
	S7_CARS = []
	S7_MACHINE_POINTS = []
	STAGE7_DIALOGUE = Dlg.dialogue_map("campaign.stage7.lines")
	layout = null
	vehicle_object = {x = OX, z = OZ}
	built = false
	world_root = null
	nav_grid = null
	nav_bounds = null
	static_batch = []
	blockers = []
	prop_records = []
	stage_lights = []
	lamp_specs = []
	blocker_bins = {}
	blocker_scratch = []
	blocker_query_stamp = 0.0
	car_records = []
	ramp_records = []
	shoulder_records = []
	support_records = []
	lower_road_records = []
	rain_pool = []
	ripple_pool = []
	spark_pool = []
	exhaust_pool = []
	mortar_pool = []
	mortar_blast_origins = []
	markers = {}
	spawn_machines = []
	machine_births = []
	supply_placements = []
	crate_placements = []
	barrel_placements = []
	encounter_placements = {}
	tactical_vehicle = null
	toll_barrier = null
	exhaust_cursor = 0.0
	city_stats = null
	landmark_cable_count = 0.0
	landmark_cable_anchor_max_z = 0.0
	landmark_piece_count = 0.0
	landmark_cable_front_count = 0.0
	landmark_cable_back_count = 0.0
	landmark_cable_thickness = 0.0
	road_skin_segment_count = 0.0
	vehicle_chunk_stats = {chunkMeters = VEHICLE_CHUNK_METERS, chunks = 0.0, raw = 0.0, maxRaw = 0.0, batches = 0.0}
	landmark_seen = false
	toll_sighted = false
	phase = "opening"
	complete = false
	stage_elapsed = 0.0
	barrier_broken = false
	cine = null
	vehicle_loop = null
	mortar_armed = false
	mortar_timer = 0.0
	mortar_shots = 0.0
	mortar_impacts = 0.0
	mortar_cursor = 0.0
	mortar_last_impact = null
	cine_cam = {x = PLAY_CAM.x, y = PLAY_CAM.y, z = PLAY_CAM.z}
	dialogue_current = null
	dialogue_queue = []
	dialogue_seen = {}
	dialogue_t = 0.0
	dialogue_chars = 0.0
	stage7_scene = GameStage7.new()


func _init():
	_hk = {id = true, lights_key = true, enter = true, exit = true, restart_scene = true, cheat_skip_to_stage = true, award_kill = true, update_mode = true, player_collide = true, ground_height = true, cam_offset = true, bullet_blocked = true, blast_blocked = true, grenade_collide = true, robot_ai = true, clamp_robot = true, clamp_drop_pos = true, hud_status = true, radar_landmarks = true}


static func fly_cfg():
	return Cfg.data.campaign.stage7.flyover


static func mortar_cfg():
	return Cfg.data.campaign.stage7.mortar


static func mortar_blast_radius():
	return Cfg.data.grenade.killRadius * Cfg.data.campaign.bosses.tank.mortarBlastRatio


static func lane_center_from(lanes, index):
	var i = fmod(fmod(index, Kit.len_of(lanes)) + Kit.len_of(lanes), Kit.len_of(lanes))
	return lanes[i]


static func vehicle_rect(x, z, type, yaw = 0.0):
	if yaw == null:
		yaw = 0.0
	var spec = Stage7RoadVehicles.STAGE7_ROAD_VEHICLE_SPECS[type]
	return {x = x, z = z, yaw = yaw, hx = Kit.len_of(spec) * Cfg.CAMP_M / 2.0, hz = spec.get("width") * Cfg.CAMP_M / 2.0}


static func vehicle_rects_overlap(a, b, margin = 0.0):
	var axes_for = func(r):
		var c = cos(r.get("yaw"))
		var s = sin(r.get("yaw"))
		return [{x = c, z = s}, {x = -s, z = c}]
	var aa = axes_for.call(a)
	var ba = axes_for.call(b)
	var dx = b.x - a.x
	var dz = b.z - a.z
	for u in aa + ba:
		var dist = absf(dx * u.x + dz * u.z)
		var ar = a.get("hx") * absf(u.x * aa[0].x + u.z * aa[0].z) + a.get("hz") * absf(u.x * aa[1].x + u.z * aa[1].z)
		var br = b.get("hx") * absf(u.x * ba[0].x + u.z * ba[0].z) + b.get("hz") * absf(u.x * ba[1].x + u.z * ba[1].z)
		if dist >= ar + br + margin:
			return false
	return true


static func ensure_layout():
	if layout != null:
		return layout
	var f = fly_cfg()
	var length_meters = maxf(100.0, f.get("lengthMeters"))
	var lanes_per_side = maxf(1.0, Kit.i32(f.get("laneCountPerSide")))
	var lane_width = maxf(1.0, f.get("laneWidthMeters")) * Cfg.CAMP_M
	var median_width = maxf(0.0, f.get("medianWidthMeters")) * Cfg.CAMP_M
	var shoulder_width = maxf(0.0, f.get("shoulderWidthMeters")) * Cfg.CAMP_M
	var carriageway_width = lanes_per_side * lane_width
	var road_edge = median_width / 2.0 + carriageway_width
	var deck_half = road_edge + shoulder_width
	var deck_width = deck_half * 2.0
	var length = length_meters * Cfg.CAMP_M
	var east_x = OX + length / 2.0
	var west_x = OX - length / 2.0
	var deck_height = maxf(2.0, f.get("deckHeightMeters")) * Cfg.CAMP_M
	var lower_y = -deck_height
	var descent_start_meter = maxf(0.0, minf(length_meters - 1.0, f.get("descentStartMeter")))
	var descent_length_meters = maxf(1.0, minf(f.get("descentLengthMeters"), length_meters - descent_start_meter))
	var descent_end_meter = descent_start_meter + descent_length_meters
	var descent_drop = minf(deck_height, maxf(1.0, f.get("descentDropMeters")) * Cfg.CAMP_M)
	var descent_run = descent_length_meters * Cfg.CAMP_M
	var descent_slope_length = Kit.hypot(descent_run, descent_drop)
	var descent_pitch = atan2(descent_drop, descent_run)
	var road_y_at_meter = func(meter = null):
		if meter <= descent_start_meter:
			return 0.0
		if meter >= descent_end_meter:
			return -descent_drop
		return -descent_drop * (meter - descent_start_meter) / descent_length_meters
	var road_pitch_at_meter = func(meter = null): return descent_pitch if meter >= descent_start_meter and meter < descent_end_meter else 0.0
	var lanes = []
	var i = lanes_per_side - 1.0
	while i >= 0.0:
		lanes.append(-(median_width / 2.0 + (i + 0.5) * lane_width))
		i -= 1.0
	for i2 in Kit.count(lanes_per_side):
		lanes.append(median_width / 2.0 + (i2 + 0.5) * lane_width)
	var x_at_meter = func(meter = null): return east_x - meter * Cfg.CAMP_M
	var ramp_interval_meters = maxf(10.0, f.get("rampIntervalMeters"))
	var ramp_lane_count = maxf(1.0, Kit.i32(f.get("rampLaneCount")))
	var ramp_width = ramp_lane_count * maxf(1.0, f.get("rampLaneWidthMeters")) * Cfg.CAMP_M
	var ramp_length = minf(ramp_interval_meters * 0.72, maxf(8.0, f.get("rampLengthMeters"))) * Cfg.CAMP_M
	var ramp_merge_length = minf(ramp_interval_meters * 0.4, maxf(20.0, f.get("rampMergeLengthMeters"))) * Cfg.CAMP_M
	var ramps = []
	var meter = ramp_interval_meters
	while meter < length_meters:
		for side in [-1.0, 1.0]:
			var start_meter = maxf(0.0, meter - ramp_length / Cfg.CAMP_M)
			var merge_end_meter = minf(length_meters, meter + ramp_merge_length / Cfg.CAMP_M)
			var start_x = x_at_meter.call(start_meter)
			var merge_x = x_at_meter.call(meter)
			var merge_end_x = x_at_meter.call(merge_end_meter)
			var outer_z = side * (deck_half + ramp_width / 2.0)
			ramps.append({
				id = "ramp-%s-%s" % [Kit.s(meter), "left" if side < 0.0 else "right"], meter = meter,
				mergeMeter = meter, mergeEndMeter = merge_end_meter, startMeter = start_meter, side = side,
				x = merge_x, z = outer_z, startX = start_x, mergeX = merge_x, mergeEndX = merge_end_x,
				x0 = minf(start_x, merge_end_x), x1 = maxf(start_x, merge_end_x),
				z0 = -(deck_half + ramp_width) if side < 0.0 else deck_half,
				z1 = -deck_half if side < 0.0 else deck_half + ramp_width, startZ = outer_z, endZ = outer_z,
				startY = lower_y, endY = 0.0, mouthZ = side * deck_half, width = ramp_width, length = ramp_length,
				mergeLength = ramp_merge_length, laneCount = ramp_lane_count, direction = "up",
				orientation = "parallel", travel = "east-to-west", mergeTo = "outer-lane", fifthLane = true,
				accessible = false,
			})
		meter += ramp_interval_meters
	var band_count = maxf(0.0, Kit.i32(f.get("mazeBandCount")))
	var planned_bands = []
	for band in Kit.count(band_count):
		var meter2 = f.get("mazeFirstMeter") + band * f.get("mazeBandSpacingMeters")
		if absf(meter2 - f.get("landmarkMeter")) < 70.0:
			meter2 = f.get("landmarkMeter") + (-82.0 if meter2 < f.get("landmarkMeter", NAN) else 82.0)
		if meter2 > 45.0 and meter2 < length_meters - 175.0:
			planned_bands.append({band = band, meter = meter2})
	var cars = []
	var cars_per_band = maxf(1.0, Kit.i32(f.get("carsPerBand")))
	var band_meters = []
	var car_clear_of_cars = func(m, z, type, yaw):
		var candidate = vehicle_rect(x_at_meter.call(m), z, type, yaw)
		return cars.all(func(p): return not vehicle_rects_overlap(candidate, vehicle_rect(p.x, p.z, p.get("type"), p.get("yaw")), 0.12 * Cfg.CAMP_M))
	for planned in planned_bands:
		var band = planned.get("band")
		var meter2 = planned.get("meter")
		band_meters.append(meter2)
		var open = CAR_OPEN_PATTERNS[fmod(band, CAR_OPEN_PATTERNS.size())].map(func(i2): return fmod(i2, lanes.size()))
		var blocked = Kit.map_i(lanes, func(_u, i2): return i2).filter(func(i2): return not Kit.includes(open, i2))
		for j in Kit.count(cars_per_band):
			var lane = blocked[fmod(j, blocked.size())]
			var local_row = floorf(float(j) / blocked.size())
			var lane_z = lane_center_from(lanes, lane)
			var car_meter = meter2 + (fmod(j, 3.0) - 1.0) * 1.35 + local_row * 7.0
			var yaw = (fmod(band * 3.0 + j, 5.0) - 2.0) * 0.035
			var type = "suv" if fmod(band + j, 3.0) == 0.0 else "sedan"
			cars.append({
				id = "gate-car-%s-%s" % [Kit.s(band), Kit.s(j)], band = band, meter = car_meter, lane = lane,
				x = x_at_meter.call(car_meter), z = lane_center_from(lanes, lane), yaw = yaw, type = type,
			})
	var scattered_cars = maxf(0.0, Kit.i32(f.get("scatteredCars")))
	for i2 in Kit.count(scattered_cars):
		var meter2 = [72.0 + (i2 + 0.5) * (length_meters - 250.0) / maxf(1.0, scattered_cars)]
		if absf(meter2[0] - f.get("landmarkMeter")) < 48.0:
			meter2[0] += 52.0
		if band_meters.any(func(m): return absf(meter2[0] - m) < 15.0):
			meter2[0] += 22.0
		var lane = fmod(i2 * 3.0 + 1.0, lanes.size())
		var lane_z = lane_center_from(lanes, lane)
		var type = SCATTER_VEHICLE_TYPES[fmod(i2, SCATTER_VEHICLE_TYPES.size())]
		var yaw = [-0.16, 0.11, -0.07, 0.18][fmod(i2, 4.0)]
		var guard = 0.0
		while guard < 24.0 and not car_clear_of_cars.call(meter2[0], lane_z, type, yaw):
			meter2[0] += 4.0
			guard += 1.0
		cars.append({
			id = "scatter-car-%s" % [Kit.s(i2)], band = -1.0, meter = meter2[0], lane = lane,
			x = x_at_meter.call(meter2[0]), z = lane_z, yaw = yaw, type = type,
		})
	var beyond_meters = maxf(0.0, Kit.or_(f.get("beyondTollMeters"), 0.0))
	var beyond_x = x_at_meter.call(length_meters + beyond_meters)
	var point_at = func(meter2, z = 0.0): return {meter = meter2, x = x_at_meter.call(meter2), y = road_y_at_meter.call(meter2), z = z}
	S7_EAST_END = point_at.call(0.0)
	S7_WEST_END = point_at.call(length_meters)
	S7_START = point_at.call(20.0, lane_center_from(lanes, 1.0))
	S7_LANDMARK = point_at.call(f.get("landmarkMeter"))
	S7_TOLL = point_at.call(length_meters - f.get("tollTriggerBeforeMeters"))
	var left_road_z = lane_center_from(lanes, lanes.size() - 1.0)
	S7_VEHICLE = point_at.call(length_meters - 28.0, left_road_z)
	vehicle_object = S7_VEHICLE
	S7_RAMPS = ramps
	S7_CARS = cars
	S7_MACHINE_POINTS = [
		Kit.merge([{id = "north"}, point_at.call(length_meters - 72.0, lane_center_from(lanes, 0.0)), {yaw = 0.0}]),
		Kit.merge([{id = "south"}, point_at.call(length_meters - 57.0, lane_center_from(lanes, lanes.size() - 1.0)), {yaw = PI}]),
		Kit.merge([{id = "west"}, point_at.call(length_meters - 42.0, lane_center_from(lanes, 0.0)), {yaw = 0.0}]),
	]
	layout = {
		F = f, lengthMeters = length_meters, length = length, lanesPerSide = lanes_per_side,
		laneWidth = lane_width, medianWidth = median_width, shoulderWidth = shoulder_width,
		roadEdge = road_edge, carriagewayWidth = carriageway_width, deckWidth = deck_width,
		deckHalf = deck_half, lanes = lanes, eastX = east_x, westX = west_x, xAtMeter = x_at_meter,
		rampIntervalMeters = ramp_interval_meters, rampLaneCount = ramp_lane_count, rampWidth = ramp_width,
		rampLength = ramp_length, rampMergeLength = ramp_merge_length, rampOuter = deck_half + ramp_width,
		deckHeight = deck_height, lowerY = lower_y, leftRoadZ = left_road_z, beyondMeters = beyond_meters,
		beyondX = beyond_x, descentStartMeter = descent_start_meter,
		descentLengthMeters = descent_length_meters, descentEndMeter = descent_end_meter,
		descentDrop = descent_drop, descentRun = descent_run, descentSlopeLength = descent_slope_length,
		descentPitch = descent_pitch, roadYAtMeter = road_y_at_meter, roadPitchAtMeter = road_pitch_at_meter,
		bandMeters = band_meters,
	}
	return layout


static func progress_meters(x = Rig.camera.position.x):
	if x == null:
		x = Rig.camera.position.x
	var l = ensure_layout()
	return maxf(0.0, minf(l.get("lengthMeters"), (l.get("eastX") - x) / Cfg.CAMP_M))


static func stage7_walk(x = null, z = null, radius = 0.0):
	if radius == null:
		radius = 0.0
	var l = ensure_layout()
	var d = maxf(0.0, radius)
	return x >= l.get("westX") + d and x <= l.get("eastX") - d and absf(z) <= l.get("deckHalf") - d


static func add_blocker(x, z, hx, hz, top = 20.0, yaw = 0.0, kind = "solid", bullet = true):
	if top == null:
		top = 20.0
	if yaw == null:
		yaw = 0.0
	if kind == null:
		kind = "solid"
	if bullet == null:
		bullet = true
	var c = cos(yaw)
	var s = sin(yaw)
	var world_hx = absf(c) * hx + absf(s) * hz
	var b = {
		x = x, z = z, hx = hx, hz = hz, axx = c, axz = s, azx = -s, azz = c, rad = Kit.hypot(hx, hz),
		top = top, standable = false, kind = kind, bullet = bullet, queryStamp = 0.0,
	}
	blockers.append(b)
	var k0 = floorf((x - world_hx) / BLOCKER_BIN_WORLD)
	var k1 = floorf((x + world_hx) / BLOCKER_BIN_WORLD)
	var k = k0
	while k <= k1:
		var bin = blocker_bins.get(Kit.nk(k))
		if not Kit.truthy(bin):
			bin = []
			blocker_bins[k] = bin
		bin.append(b)
		k += 1.0
	return b


static func visit_blockers(x0, x1, padding, visit):
	var k0 = floorf((minf(x0, x1) - padding) / BLOCKER_BIN_WORLD)
	var k1 = floorf((maxf(x0, x1) + padding) / BLOCKER_BIN_WORLD)
	blocker_query_stamp += 1.0
	var stamp = blocker_query_stamp
	var k = k0
	var _go1 = false
	while true:
		if _go1:
			k += 1.0
		_go1 = true
		if not (k <= k1):
			break
		var bin = blocker_bins.get(Kit.nk(k))
		if not bin:
			continue
		for b in bin:
			if b.get("queryStamp") == stamp:
				continue
			b.queryStamp = stamp
			if visit.call(b):
				return true
	return false


static func point_in_blocker(x, z, radius, b):
	var dx = x - b.x
	var dz = z - b.z
	if dx * dx + dz * dz > pow(b.get("rad") + radius + 1.0, 2.0):
		return false
	var lx = dx * b.get("axx") + dz * b.get("axz")
	var lz = dx * b.get("azx") + dz * b.get("azz")
	return absf(lx) <= b.get("hx") + radius and absf(lz) <= b.get("hz") + radius


static func blocked_at(x, z, radius = 3.5):
	if radius == null:
		radius = 3.5
	return visit_blockers(x, x, radius + 1.0, func(b = null): return point_in_blocker(x, z, radius, b))


static func record_prop(kind, p, hx = 0.0, hz = 0.0, top = 0.0, solid = false, meta = null, yaw = 0.0, bullet = true):
	if hx == null:
		hx = 0.0
	if hz == null:
		hz = 0.0
	if top == null:
		top = 0.0
	if yaw == null:
		yaw = 0.0
	prop_records.append(Kit.merge([{kind = kind, x = p.x, z = p.z, hx = hx, hz = hz, top = top, solid = solid, yaw = yaw}, Kit.or_(meta, {})]))
	if solid:
		add_blocker(p.x, p.z, hx, hz, top, yaw, kind, bullet)


static func resolve(pos = null, radius = null, feet_y = 0.0):
	if feet_y == null:
		feet_y = 0.0
	blocker_scratch.clear()
	var _fn1 = func(b = null):
		blocker_scratch.append(b)
		return false
	visit_blockers(pos.x, pos.x, radius + 1.0, _fn1)
	Coll.resolve_blockers(pos, radius, road_height_at_x(pos.x), blocker_scratch)


static func seg_hits_blocker(x0, z0, x1, z1, b):
	var tx0 = (x0 - b.x) * b.get("axx") + (z0 - b.z) * b.get("axz")
	var tz0 = (x0 - b.x) * b.get("azx") + (z0 - b.z) * b.get("azz")
	var tx1 = (x1 - b.x) * b.get("axx") + (z1 - b.z) * b.get("axz")
	var tz1 = (x1 - b.x) * b.get("azx") + (z1 - b.z) * b.get("azz")
	var dx = tx1 - tx0
	var dz = tz1 - tz0
	var t0 = [0.0]
	var t1 = [1.0]
	var clip = func(p, q):
		if absf(p) < 1.0e-9:
			return q >= 0.0
		var r = float(q) / p
		if p < 0.0:
			if r > t1[0]:
				return false
			if r > t0[0]:
				t0[0] = r
		else:
			if r < t0[0]:
				return false
			if r < t1[0]:
				t1[0] = r
		return true
	return clip.call(-dx, tx0 + b.get("hx")) and clip.call(dx, b.get("hx") - tx0) and clip.call(-dz, tz0 + b.get("hz")) and clip.call(dz, b.get("hz") - tz0)


static func stage7_seg_hits_wall(x0, z0, x1, z1, y = 0.0):
	if y == null:
		y = 0.0
	return visit_blockers(x0, x1, 0.0, func(b = null): return (seg_hits_blocker(x0, z0, x1, z1, b) if Kit.truthy(b.get("bullet")) and y < b.get("top", NAN) else false))


static func mortar_blast_origin(x, z):
	return mortar_blast_origins.any(func(p): return pow(p.x - x, 2.0) + pow(p.z - z, 2.0) < 4.0)


static func box(parent, mat, sx, sy, sz, x, y, z, shadow = true):
	var m = Msh.new(Geo.box(sx, sy, sz), mat)
	m.position = Vector3(x, y, z)
	m.cast_shadow = Kit.truthy(shadow)
	m.receive_shadow = Kit.truthy(shadow)
	parent.add(m)
	return m


static func cylinder(parent, mat, rt, rb, h, seg, x, y, z):
	var m = Msh.new(Geo.cylinder(rt, rb, h, seg), mat)
	m.position = Vector3(x, y, z)
	m.cast_shadow = true
	m.receive_shadow = true
	parent.add(m)
	return m


static func static_box(list, mat, sx, sy, sz, x, y, z, yaw = 0.0):
	var m = Msh.new(Geo.box(sx, sy, sz), mat)
	m.position = Vector3(x, y, z)
	m.rotation.y = yaw
	m.cast_shadow = true
	m.receive_shadow = true
	list.append(m)
	return m


static func road_height_at_x(x):
	var l = ensure_layout()
	return l.roadYAtMeter.call((l.get("eastX") - x) / Cfg.CAMP_M)


static func strip_between(list, mat, a, b, width, y = 0.25):
	if y == null:
		y = 0.25
	var dx = b.x - a.x
	var dz = b.z - a.z
	var len_ = Kit.hypot(dx, dz)
	if len_ < 0.0001:
		return null
	return static_box(list, mat, len_, 0.08, width, (a.x + b.x) / 2.0, y, (a.z + b.z) / 2.0, -atan2(dz, dx))


static func road_span_parts(m0, m1):
	var l = ensure_layout()
	var cuts = Kit.sort([m0, m1, l.get("descentStartMeter"), l.get("descentEndMeter")].filter(func(m): return m >= m0 and m <= m1), func(a, b): return a - b)
	var unique = Kit.filter_i(cuts, func(m, i): return not i or absf(m - cuts[i - 1]) > 0.000001)
	var out = []
	for i in range(1, unique.size()):
		if unique[i] - unique[i - 1] > 0.000001:
			out.append([unique[i - 1], unique[i]])
	return out


static func road_span_box(list, mat, m0, m1, sy, sz, z, y_offset = 0.0):
	var l = ensure_layout()
	var made = []
	for _e1 in road_span_parts(m0, m1):
		var a = _e1[0]
		var b = _e1[1]
		var meter = (a + b) / 2.0
		var pitch = l.roadPitchAtMeter.call(meter)
		var horizontal = (b - a) * Cfg.CAMP_M
		var span = horizontal / maxf(0.001, cos(pitch))
		var mesh = static_box(list, mat, span, sy, sz, l.xAtMeter.call(meter), l.roadYAtMeter.call(meter) + y_offset, z)
		mesh.rotation.z = pitch
		made.append(mesh)
	return made


static func road_profile_shape(list, mat, points, y_offset = 0.0):
	var l = ensure_layout()
	var min_meter = Kit.min_of(points.map(func(p): return p.get("meter")))
	var max_meter = Kit.max_of(points.map(func(p): return p.get("meter")))
	var anchor_meter = min_meter
	var pitch = l.roadPitchAtMeter.call((min_meter + max_meter) / 2.0)
	var cos_ = maxf(0.001, cos(pitch))
	var anchor_x = l.xAtMeter.call(anchor_meter)
	var root = Grp.new()
	root.position = Vector3(anchor_x, l.roadYAtMeter.call(anchor_meter), 0.0)
	root.rotation.z = pitch
	var pieces = []
	flat_shape(pieces, mat, points.map(func(p): return {x = (l.xAtMeter.call(p.get("meter")) - anchor_x) / cos_, z = p.z}), 0.0, y_offset, 0.0)
	for piece in pieces:
		root.add(piece)
	list.append(root)
	return root


static func road_profile_strip(list, mat, a, b, width, y_offset = 0.25):
	var l = ensure_layout()
	var anchor_meter = minf(a.get("meter"), b.get("meter"))
	var pitch = l.roadPitchAtMeter.call((a.get("meter") + b.get("meter")) / 2.0)
	var cos_ = maxf(0.001, cos(pitch))
	var anchor_x = l.xAtMeter.call(anchor_meter)
	var root = Grp.new()
	root.position = Vector3(anchor_x, l.roadYAtMeter.call(anchor_meter), 0.0)
	root.rotation.z = pitch
	var pieces = []
	strip_between(pieces, mat, {x = (l.xAtMeter.call(a.get("meter")) - anchor_x) / cos_, z = a.z}, {x = (l.xAtMeter.call(b.get("meter")) - anchor_x) / cos_, z = b.z}, width, y_offset)
	for piece in pieces:
		root.add(piece)
	list.append(root)
	return root


static func cable_between(list, mat, a, b, thickness):
	var dx = b.x - a.x
	var dy = b.y - a.y
	var dz = b.z - a.z
	var len_ = Kit.hypot(dx, dy, dz)
	var m = Msh.new(Geo.cylinder(thickness, thickness, len_, 6.0, 1.0, false), mat)
	m.position = Vector3((a.x + b.x) / 2.0, (a.y + b.y) / 2.0, (a.z + b.z) / 2.0)
	var dir = Vector3(dx, dy, dz).normalized()
	m.quaternion = Quaternion(MORTAR_UP, dir)
	m.cast_shadow = true
	list.append(m)
	return m


static func path_from_points(points):
	var path = Shp.new()
	if not Kit.len_of(points):
		return path
	path.move_to(points[0].x, points[0].z)
	for i in range(1, Kit.len_of(points)):
		path.line_to(points[i].x, points[i].z)
	path.line_to(points[0].x, points[0].z)
	return path


static func flat_shape(list, mat, points, x, y, z):
	var mesh = Msh.new(Geo.shape(path_from_points(points.map(func(p): return {x = p.x, z = -p.z}))), mat)
	mesh.rotation.x = -PI / 2.0
	mesh.position = Vector3(x, y, z)
	mesh.cast_shadow = true
	mesh.receive_shadow = true
	list.append(mesh)
	return mesh


static func road_line_intervals(z, half_width = 0.0):
	var l = ensure_layout()
	var intervals = []
	if absf(absf(z) - l.get("roadEdge")) <= half_width + 0.2 * Cfg.CAMP_M:
		var side = -1.0 if z < 0.0 else 1.0
		for r in S7_RAMPS:
			if r.get("side") == side:
				intervals.append({
					a = maxf(0.0, r.get("mergeMeter") - 2.0),
					b = minf(l.get("lengthMeters"), r.get("mergeEndMeter") + 2.0),
				})
	Kit.sort(intervals, func(a, b): return a.get("a") - b.get("a"))
	return intervals


static func add_solid_road_line(list, mat, z, width):
	var l = ensure_layout()
	var gaps = road_line_intervals(z, width / 2.0)
	var cursor = 0.0
	for gap in gaps:
		if gap.get("a", NAN) > cursor + 0.08:
			road_span_box(list, mat, cursor, gap.get("a"), 0.08, width, z, 0.25)
		cursor = maxf(cursor, gap.b)
	if cursor < l.get("lengthMeters") - 0.08:
		road_span_box(list, mat, cursor, l.get("lengthMeters"), 0.08, width, z, 0.25)


static func marker_at(name_, p, color = Palette.PAL.amber):
	if color == null:
		color = Palette.PAL.amber
	var m = Msh.new(Geo.ring(6.5, 8.7, 24.0), Mtl.basic({color = color, transparent = true, opacity = 0.44, side = Mtl.DOUBLE_SIDE, toneMapped = false}))
	m.rotation.x = -PI / 2.0
	m.position = Vector3(p.x, Kit.nn(Kit.g(p, "y"), road_height_at_x(p.x)) + 0.36, p.z)
	m.visible = false
	world_root.add(m)
	markers[name_] = m
	return m


static func build_materials():
	return {
		road = Mtl.lambert({color = Palette.PAL.rubber}),
		underside = Mtl.lambert({color = Palette.PAL.gunmetal}),
		concrete = Mtl.lambert({color = Palette.PAL.concrete}),
		panel = Mtl.lambert({color = Palette.PAL.panel}), steel = Mtl.lambert({color = Palette.PAL.steel}),
		ink = Mtl.lambert({color = Palette.PAL.ink}), earth = Mtl.lambert({color = Palette.PAL.wood}),
		grass = Mtl.lambert({color = Palette.PAL.leaf}), white = Mtl.lambert({color = Palette.PAL.white}),
		reflector = Mtl.lambert({color = Palette.PAL.white, emissive = Palette.PAL.white, emissiveIntensity = 0.22}),
		red = Mtl.lambert({color = Palette.PAL.hazard}),
		amber = Mtl.lambert({color = Palette.PAL.amber, emissive = Palette.PAL.amber, emissiveIntensity = 0.72}),
		window = Mtl.lambert({color = Palette.PAL.screenBg, emissive = Palette.PAL.amberDim, emissiveIntensity = 0.42}),
		pylonConcrete = Mtl.lambert({color = Palette.PAL.concrete}),
		pylonRed = Mtl.lambert({color = Palette.PAL.hazard, emissive = Palette.PAL.hazard, emissiveIntensity = 0.34}),
		cable = Mtl.basic({color = Palette.PAL.white, transparent = true, opacity = 0.52, depthWrite = false, toneMapped = false}),
		rain = Mtl.basic({color = Palette.PAL.white, transparent = true, opacity = 0.19, toneMapped = false, depthWrite = false}),
		spark = Mtl.basic({color = Palette.PAL.amber, toneMapped = false}),
		dust = Mtl.lambert({color = Palette.PAL.concrete, transparent = true, opacity = 0.45}),
	}


static func build_lower_roads(m, static_props):
	var l = ensure_layout()
	var beyond = l.get("beyondMeters") * Cfg.CAMP_M
	static_box(static_props, m.get("earth"), Kit.len_of(l) + beyond + 300.0, 5.0, l.get("deckWidth") + 720.0, OX - beyond / 2.0, l.get("lowerY") - 2.8, OZ)
	var meter = 0.0
	while meter <= l.get("lengthMeters", NAN):
		var x = l.xAtMeter.call(meter)
		static_box(static_props, m.get("road"), 8.0 * Cfg.CAMP_M, 1.0, l.get("deckWidth") + 650.0, x, l.get("lowerY") + 0.15, OZ)
		var joins_lower_level = absf(l.roadYAtMeter.call(meter) - l.get("lowerY")) < 0.01
		lower_road_records.append({
			meter = meter, x = x, y = l.get("lowerY"), belowDeck = not joins_lower_level,
			joinsLowerLevel = joins_lower_level,
		})
		meter += l.get("rampIntervalMeters")
	for side in [-1.0, 1.0]:
		var z = side * (l.get("deckHalf") + l.get("rampWidth") / 2.0)
		static_box(static_props, m.get("road"), Kit.len_of(l) + beyond, 1.0, l.get("rampWidth"), OX - beyond / 2.0, l.get("lowerY") + 0.16, z)
		lower_road_records.append({
			meter = null, x = OX - beyond / 2.0, z = z, y = l.get("lowerY"), belowDeck = true,
			parallelFeeder = true, side = side,
		})


static func build_bandung():
	city_stats = Stage7City.build_bandung_city({
		L = ensure_layout(), parent = world_root,
		record = func(kind = null, x = null, z = null, hx = null, hz = null, top = null, meta = null): return record_prop(kind, {x = x, z = z}, hx, hz, top, false, meta),
	})


static func build_deck(m, static_props):
	var l = ensure_layout()
	var module_meters = l.get("rampIntervalMeters")
	var m0 = 0.0
	while m0 < l.get("lengthMeters", NAN):
		var m1 = minf(l.get("lengthMeters"), m0 + module_meters)
		road_span_box(static_props, m.get("underside"), m0, m1, 1.0 * Cfg.CAMP_M, l.get("deckWidth") + 2.2 * Cfg.CAMP_M, OZ, -1.45 * Cfg.CAMP_M)
		road_span_box(static_props, m.get("panel"), m0, m1, 0.22, l.get("medianWidth"), OZ, 0.22)
		m0 += module_meters
	road_skin_segment_count = road_span_box(static_props, m.get("road"), 0.0, l.get("lengthMeters"), 0.12, l.get("deckWidth"), OZ, 0.17).size()
	var separators = []
	for i in range(1, Kit.count(l.get("lanesPerSide"))):
		separators.append(-(l.get("medianWidth") / 2.0 + i * l.get("laneWidth")))
		separators.append(l.get("medianWidth") / 2.0 + i * l.get("laneWidth"))
	for z in separators:
		var meter = 6.0
		while meter < l.get("lengthMeters", NAN):
			road_span_box(static_props, m.get("white"), maxf(0.0, meter - 2.6), minf(l.get("lengthMeters"), meter + 2.6), 0.08, 0.12 * Cfg.CAMP_M, z, 0.25)
			meter += 12.0
	for side in [-1.0, 1.0]:
		add_solid_road_line(static_props, m.get("white"), side * (l.get("medianWidth") / 2.0), 0.09 * Cfg.CAMP_M)
		add_solid_road_line(static_props, m.get("white"), side * l.get("roadEdge"), 0.12 * Cfg.CAMP_M)
		var p = {x = OX, z = side * (l.get("roadEdge") + l.get("shoulderWidth") / 2.0)}
		shoulder_records.append(Kit.merge([{side = side}, p, {width = l.get("shoulderWidth"), lineZ = side * l.get("roadEdge"), lineStyle = "solid"}]))
		record_prop("road-shoulder", p, Kit.len_of(l) / 2.0, l.get("shoulderWidth") / 2.0, 0.0, false, {
			side = side, widthMeters = l.get("shoulderWidth") / Cfg.CAMP_M, lineStyle = "solid",
			lineZ = side * l.get("roadEdge"),
		})
		record_prop("shoulder-line", {x = OX, z = side * l.get("roadEdge")}, Kit.len_of(l) / 2.0, 0.06 * Cfg.CAMP_M, 0.0, false, {side = side, style = "solid", dashed = false})
	for side in [-1.0, 1.0]:
		var openings = Kit.sort(S7_RAMPS.filter(func(r): return r.get("side") == side).map(func(r): return {a = maxf(0.0, r.get("mergeMeter") - 2.0), b = minf(l.get("lengthMeters"), r.get("mergeEndMeter") + 2.0)}), func(a, b): return a.get("a") - b.get("a"))
		var cursor = 0.0
		var add_barrier_span = func(a, b):
			for _e1 in road_span_parts(a, b):
				var p0 = _e1[0]
				var p1 = _e1[1]
				var meter = (p0 + p1) / 2.0
				road_span_box(static_props, m.get("steel"), p0, p1, 0.9 * Cfg.CAMP_M, 0.16 * Cfg.CAMP_M, side * (l.get("deckHalf") - 0.15 * Cfg.CAMP_M), 0.55 * Cfg.CAMP_M)
				var len_ = (p1 - p0) * Cfg.CAMP_M
				record_prop("outer-barrier", {x = l.xAtMeter.call(meter), z = side * (l.get("deckHalf") - 0.15 * Cfg.CAMP_M)}, len_ / 2.0, 0.08 * Cfg.CAMP_M, l.roadYAtMeter.call(meter) + 1.05 * Cfg.CAMP_M, true, {side = side, outsideShoulder = true, roadY = l.roadYAtMeter.call(meter)}, 0.0, true)
		for gap in openings:
			if gap.get("a", NAN) > cursor:
				add_barrier_span.call(cursor, gap.get("a"))
			cursor = maxf(cursor, gap.b)
		if cursor < l.get("lengthMeters", NAN):
			add_barrier_span.call(cursor, l.get("lengthMeters"))
	record_prop("flyover-deck", {x = OX, z = OZ}, Kit.len_of(l) / 2.0, l.get("deckHalf"), 0.0, false, {
		lengthMeters = l.get("lengthMeters"), widthMeters = l.get("deckWidth") / Cfg.CAMP_M,
		descentStartMeter = l.get("descentStartMeter"), descentEndMeter = l.get("descentEndMeter"),
		lowerLevelY = -l.get("descentDrop"),
	})


static func build_ramps_and_supports(m, static_props):
	var l = ensure_layout()
	for r in S7_RAMPS:
		var ramp_root = Grp.new()
		ramp_root.position = Vector3(r.get("startX"), r.get("startY"), r.get("startZ"))
		ramp_root.rotation.y = PI
		var slope = Grp.new()
		var slope_length = Kit.hypot(Kit.len_of(r), r.get("endY") - r.get("startY"))
		slope.rotation.z = atan2(r.get("endY") - r.get("startY"), Kit.len_of(r))
		ramp_root.add(slope)
		box(slope, m.get("underside"), slope_length, 0.75 * Cfg.CAMP_M, r.get("width"), slope_length / 2.0, -0.42 * Cfg.CAMP_M, 0.0)
		box(slope, m.get("road"), slope_length, 0.24, r.get("width"), slope_length / 2.0, 0.0, 0.0)
		var meter = 5.0
		while meter < Kit.len_of(r) / Cfg.CAMP_M:
			box(slope, m.get("reflector"), 4.2 * Cfg.CAMP_M, 0.08, 0.11 * Cfg.CAMP_M, meter * Cfg.CAMP_M, 0.22, 0.0)
			meter += 10.0
		for edge in [-1.0, 1.0]:
			box(slope, m.get("reflector"), slope_length, 0.08, 0.09 * Cfg.CAMP_M, slope_length / 2.0, 0.22, edge * (r.get("width") / 2.0 - 0.18 * Cfg.CAMP_M))
			box(slope, m.get("steel"), slope_length, 0.75 * Cfg.CAMP_M, 0.14 * Cfg.CAMP_M, slope_length / 2.0, 0.45 * Cfg.CAMP_M, edge * (r.get("width") / 2.0 - 0.08 * Cfg.CAMP_M))
		static_props.append(ramp_root)
		var merge_meters = r.get("mergeLength") / Cfg.CAMP_M
		var mid_meter = r.get("mergeMeter") + merge_meters * 0.52
		var merge_points = [
			{meter = r.get("mergeMeter"), z = r.get("side") * l.get("deckHalf")},
			{meter = r.get("mergeMeter"), z = r.get("side") * (l.get("deckHalf") + r.get("width"))},
			{meter = mid_meter, z = r.get("side") * (l.get("deckHalf") + l.get("laneWidth"))},
			{meter = r.get("mergeEndMeter"), z = r.get("side") * l.get("roadEdge")},
			{meter = r.get("mergeEndMeter"), z = r.get("side") * (l.get("roadEdge") - l.get("laneWidth"))},
			{meter = mid_meter, z = r.get("side") * l.get("roadEdge")},
		]
		road_profile_shape(static_props, m.get("underside"), merge_points, -0.58 * Cfg.CAMP_M)
		road_profile_shape(static_props, m.get("road"), merge_points, 0.19)
		var outer_start = {meter = r.get("mergeMeter"), z = r.get("side") * (l.get("deckHalf") + r.get("width") - 0.12 * Cfg.CAMP_M)}
		var outer_mid = {meter = mid_meter, z = r.get("side") * (l.get("deckHalf") + l.get("laneWidth") - 0.12 * Cfg.CAMP_M)}
		var outer_end = {meter = r.get("mergeEndMeter"), z = r.get("side") * (l.get("roadEdge") - 0.12 * Cfg.CAMP_M)}
		road_profile_strip(static_props, m.get("reflector"), outer_start, outer_mid, 0.1 * Cfg.CAMP_M)
		road_profile_strip(static_props, m.get("reflector"), outer_mid, outer_end, 0.1 * Cfg.CAMP_M)
		for i in 10:
			var t0 = i / 10.0
			var t1 = minf(1.0, t0 + 0.055)
			var merge_line = func(t):
				return {
					meter = r.get("mergeMeter") + merge_meters * t,
					z = r.get("side") * (l.get("deckHalf") + (l.get("roadEdge") - l.get("laneWidth") * 0.5 - l.get("deckHalf")) * t),
				}
			road_profile_strip(static_props, m.get("reflector"), merge_line.call(t0), merge_line.call(t1), 0.11 * Cfg.CAMP_M)
		for t in [0.3, 0.58, 0.84]:
			var road_y = r.get("startY") + (r.get("endY") - r.get("startY")) * t
			var h = road_y - l.get("lowerY") - 0.45 * Cfg.CAMP_M
			if h <= 0.4 * Cfg.CAMP_M:
				continue
			static_box(static_props, m.get("concrete"), 1.2 * Cfg.CAMP_M, h, 1.2 * Cfg.CAMP_M, r.get("startX") + (r.get("mergeX") - r.get("startX")) * t, l.get("lowerY") + h / 2.0, r.get("startZ"))
		var barricade_x = r.get("mergeX") + 0.8 * Cfg.CAMP_M
		var barricade_z = r.get("side") * (l.get("deckHalf") + r.get("width") / 2.0)
		static_box(static_props, m.get("concrete"), 0.62 * Cfg.CAMP_M, 0.9 * Cfg.CAMP_M, r.get("width"), barricade_x, 0.52 * Cfg.CAMP_M, barricade_z)
		var stripe_count = maxf(4.0, floorf(r.get("width") / (0.9 * Cfg.CAMP_M)))
		for i in Kit.count(stripe_count):
			static_box(static_props, m.get("white") if fmod(i, 2.0) else m.get("red"), 0.68 * Cfg.CAMP_M, 0.18 * Cfg.CAMP_M, r.get("width") / stripe_count * 0.72, barricade_x, 1.02 * Cfg.CAMP_M, r.get("side") * (l.get("deckHalf") + (i + 0.5) * r.get("width") / stripe_count))
		record_prop("ramp-barricade", {x = barricade_x, z = barricade_z}, 0.31 * Cfg.CAMP_M, r.get("width") / 2.0, 1.12 * Cfg.CAMP_M, true, {ramp = r.get("id"), blocksPlayer = true, blocksRobots = true}, 0.0, true)
		ramp_records.append({
			id = r.get("id"), meter = r.get("meter"), side = r.get("side"), direction = r.get("direction"),
			width = r.get("width"), length = Kit.len_of(r), mergeLength = r.get("mergeLength"),
			startMeter = r.get("startMeter"), mergeMeter = r.get("mergeMeter"),
			mergeEndMeter = r.get("mergeEndMeter"), laneCount = r.get("laneCount"),
			laneWidth = float(r.get("width")) / r.get("laneCount"), accessible = false, startY = r.get("startY"),
			endY = r.get("endY"), mergeEndY = l.roadYAtMeter.call(r.get("mergeEndMeter")), barricaded = true,
			lowerRoadVisible = true, orientation = r.get("orientation"), travel = r.get("travel"),
			mergeTo = r.get("mergeTo"), fifthLane = r.get("fifthLane"), parallel = true, rightAngle = false,
			taperedMerge = true,
		})
		record_prop("side-ramp", {x = (r.get("startX") + r.get("mergeEndX")) / 2.0, z = r.get("startZ")}, absf(r.get("startX") - r.get("mergeEndX")) / 2.0, r.get("width") / 2.0, 0.0, false, {
			meter = r.get("meter"), side = r.get("side"), direction = r.get("direction"),
			laneCount = r.get("laneCount"), accessible = false, orientation = r.get("orientation"),
			travel = r.get("travel"), fifthLane = true, taperedMerge = true,
			risesFromLowerRoad = r.get("startY") == l.get("lowerY") and r.get("endY") == 0.0,
		})
	var support_step = maxf(20.0, l.get("F").get("supportIntervalMeters"))
	var meter = support_step
	var _go1 = false
	while true:
		if _go1:
			meter += support_step
		_go1 = true
		if not (meter < l.get("lengthMeters", NAN)):
			break
		var x = l.xAtMeter.call(meter)
		var road_y = l.roadYAtMeter.call(meter)
		var h = road_y - l.get("lowerY") - 1.4 * Cfg.CAMP_M
		if h <= 0.4 * Cfg.CAMP_M:
			continue
		static_box(static_props, m.get("concrete"), 2.4 * Cfg.CAMP_M, h, 4.8 * Cfg.CAMP_M, x, l.get("lowerY") + h / 2.0, OZ)
		static_box(static_props, m.get("panel"), 5.5 * Cfg.CAMP_M, 1.2 * Cfg.CAMP_M, 7.5 * Cfg.CAMP_M, x, l.get("lowerY") + 0.6 * Cfg.CAMP_M, OZ)
		support_records.append({meter = meter, x = x, baseY = l.get("lowerY"), topY = road_y - 1.4 * Cfg.CAMP_M, roadY = road_y})


static func build_lamps(m, static_props):
	var l = ensure_layout()
	var interval = maxf(10.0, l.get("F").get("lampIntervalMeters"))
	lamp_specs.clear()
	var meter = interval / 2.0
	var _go1 = false
	while true:
		if _go1:
			meter += interval
		_go1 = true
		if not (meter < l.get("lengthMeters", NAN)):
			break
		if absf(meter - l.get("F").get("landmarkMeter")) < interval * 0.38:
			continue
		var x = l.xAtMeter.call(meter)
		var g = Grp.new()
		var road_y = l.roadYAtMeter.call(meter)
		g.position = Vector3(x, road_y, OZ)
		var h = 8.5 * Cfg.CAMP_M
		var arm = 2.65 * Cfg.CAMP_M
		cylinder(g, m.get("steel"), 0.18 * Cfg.CAMP_M, 0.26 * Cfg.CAMP_M, h, 8.0, 0.0, h / 2.0, 0.0)
		for side in [-1.0, 1.0]:
			var beam = box(g, m.get("steel"), 0.18 * Cfg.CAMP_M, 0.18 * Cfg.CAMP_M, arm, 0.0, h - 0.45 * Cfg.CAMP_M, side * arm / 2.0)
			beam.rotation.x = side * 0.12
			box(g, m.get("amber"), 0.9 * Cfg.CAMP_M, 0.18 * Cfg.CAMP_M, 0.42 * Cfg.CAMP_M, 0.0, h - 0.72 * Cfg.CAMP_M, side * (arm - 0.12 * Cfg.CAMP_M))
		static_props.append(g)
		var spec = {meter = meter, x = x, y = road_y, z = 0.0, height = h, branches = 2.0, heads = 2.0}
		lamp_specs.append(spec)
		record_prop("median-lamp", {x = x, z = 0.0}, 0.28 * Cfg.CAMP_M, 0.28 * Cfg.CAMP_M, road_y + h, true, {meter = meter, roadY = road_y, branches = 2.0, heads = 2.0}, 0.0, true)


static func build_cars(m, static_props):
	var l = ensure_layout()
	var colors = [Palette.PAL.gunmetal, Palette.PAL.concrete, Palette.PAL.panel, Palette.PAL.hazard, Palette.PAL.steel]
	car_records.clear()
	for i in S7_CARS.size():
		var p = S7_CARS[i]
		var spec = Stage7RoadVehicles.STAGE7_ROAD_VEHICLE_SPECS[p.get("type")]
		var g = null
		if p.get("type") == "suv":
			g = FuturisticSUV.futuristic_suv.new({bodyColor = colors[fmod(i, colors.size())], scale = Cfg.CAMP_M, enableLights = fmod(i, 4.0) != 0.0}).get("group")
		elif p.get("type") == "sedan":
			g = FuturisticSedan.futuristic_sedan.new(colors[fmod(i, colors.size())]).get("group")
			g.scale = Vector3.ONE * Cfg.CAMP_M
		else:
			g = Stage7RoadVehicles.build_stage7_road_vehicle(p.get("type"), colors[fmod(i, colors.size())], Cfg.CAMP_M)
		var road_y = l.roadYAtMeter.call(p.get("meter"))
		var carrier = Grp.new()
		carrier.position = Vector3(p.x, road_y, p.z)
		carrier.rotation.z = l.roadPitchAtMeter.call(p.get("meter"))
		carrier.user_data.stage7Meter = p.get("meter")
		g.position = Vector3(0.0, 0.0, 0.0)
		g.rotation.y = p.get("yaw")
		carrier.add(g)
		carrier.name = "stage7-%s" % [Kit.s(p.get("id"))]
		static_props.append(carrier)
		var rec = Kit.merge([p, {
			y = road_y, pitch = l.roadPitchAtMeter.call(p.get("meter")), lengthMeters = Kit.len_of(spec),
			widthMeters = spec.get("width"), heightMeters = spec.get("height"),
			hx = Kit.len_of(spec) * Cfg.CAMP_M / 2.0, hz = spec.get("width") * Cfg.CAMP_M / 2.0,
		}])
		carrier.user_data.stage7OcclusionRec = rec
		car_records.append(rec)
		record_prop("abandoned-car", p, rec.get("hx"), rec.get("hz"), road_y + spec.get("height") * Cfg.CAMP_M, true, {
			id = p.get("id"), meter = p.get("meter"), lane = p.get("lane"), vehicleType = p.get("type"),
			vehicleLengthMeters = Kit.len_of(spec), vehicleWidthMeters = spec.get("width"),
			vehicleHeightMeters = spec.get("height"), mazeBand = p.get("band"), roadY = road_y,
			pitch = rec.get("pitch"),
		}, p.get("yaw"), true)


static func add_vehicle_static_chunks(parent, objects):
	var chunks = {}
	for o in objects:
		var meter = maxf(0.0, Kit.or_(Kit.g(Kit.g(o, "user_data"), "stage7Meter"), 0.0))
		var key = floorf(meter / VEHICLE_CHUNK_METERS)
		var list = chunks.get(Kit.nk(key))
		if not Kit.truthy(list):
			list = []
			chunks[key] = list
		list.append(o)
	var out = []
	var max_raw = 0.0
	for key in Kit.sort(Kit.list(chunks.keys()).duplicate(), func(a, b): return a - b):
		var list = chunks.get(Kit.nk(key))
		max_raw = maxf(max_raw, Kit.len_of(list))
		for carrier in list:
			var rec = carrier.user_data.get("stage7OcclusionRec")
			var node = Occlusion.weld_occluder(S7_OCC, parent, carrier, {x = rec.x, z = rec.z, radius = (rec.get("hx") + rec.get("hz")) / 2.0 + 2.0, top = NAN})
			node.matrix_auto_update = false
			if node.get("updateMatrix") is Callable:
				node.update_matrix()
			out.append(node)
	vehicle_chunk_stats = {
		chunkMeters = VEHICLE_CHUNK_METERS, chunks = chunks.size(), raw = Kit.len_of(objects),
		maxRaw = max_raw, batches = out.size(), perVehicleOccluders = out.size(),
	}
	return out


static func build_landmark(m, static_props):
	var l = ensure_layout()
	var p = S7_LANDMARK
	var height = maxf(10.0, l.get("F").get("landmarkHeightMeters")) * Cfg.CAMP_M
	var lower = height * 0.68
	var upper = height - lower
	landmark_piece_count = 0.0
	static_box(static_props, m.get("pylonConcrete"), 3.0 * Cfg.CAMP_M, 0.72 * Cfg.CAMP_M, 0.92 * Cfg.CAMP_M, p.x, 0.36 * Cfg.CAMP_M, p.z)
	landmark_piece_count += 1.0
	static_box(static_props, m.get("ink"), 3.35 * Cfg.CAMP_M, 0.16 * Cfg.CAMP_M, 1.02 * Cfg.CAMP_M, p.x, 0.08 * Cfg.CAMP_M, p.z)
	landmark_piece_count += 1.0
	var shaft_segments = 7.0
	for i in Kit.count(shaft_segments):
		var y0 = 0.72 * Cfg.CAMP_M + i * (lower - 0.72 * Cfg.CAMP_M) / shaft_segments
		var y1 = 0.72 * Cfg.CAMP_M + (i + 1.0) * (lower - 0.72 * Cfg.CAMP_M) / shaft_segments
		var k = (i + 0.5) / shaft_segments
		static_box(static_props, m.get("pylonConcrete"), (2.45 - k * 0.72) * Cfg.CAMP_M, y1 - y0, (0.84 - k * 0.2) * Cfg.CAMP_M, p.x, (y0 + y1) / 2.0, p.z)
		landmark_piece_count += 1.0
		if i == 1.0 or i == 4.0:
			static_box(static_props, m.get("pylonRed"), 0.16 * Cfg.CAMP_M, (y1 - y0) * 0.78, 0.69 * Cfg.CAMP_M, p.x + 1.02 * Cfg.CAMP_M, (y0 + y1) / 2.0, p.z)
			landmark_piece_count += 1.0
	for blade in [-1.0, 1.0]:
		var bx = p.x + blade * 0.55 * Cfg.CAMP_M
		static_box(static_props, m.get("pylonConcrete"), 0.78 * Cfg.CAMP_M, upper, 0.6 * Cfg.CAMP_M, bx, lower + upper / 2.0, p.z)
		static_box(static_props, m.get("pylonRed"), 0.16 * Cfg.CAMP_M, upper * 0.92, 0.64 * Cfg.CAMP_M, bx + blade * 0.46 * Cfg.CAMP_M, lower + upper * 0.53, p.z)
		static_box(static_props, m.get("pylonRed"), 0.86 * Cfg.CAMP_M, 0.38 * Cfg.CAMP_M, 0.66 * Cfg.CAMP_M, bx, height - 0.22 * Cfg.CAMP_M, p.z)
		landmark_piece_count += 3.0
	for side in [-1.0, 1.0]:
		static_box(static_props, m.get("amber"), 0.32 * Cfg.CAMP_M, 0.18 * Cfg.CAMP_M, 0.22 * Cfg.CAMP_M, p.x + side * 1.18 * Cfg.CAMP_M, 0.82 * Cfg.CAMP_M, p.z)
		landmark_piece_count += 1.0
	landmark_cable_count = 0.0
	landmark_cable_anchor_max_z = 0.0
	landmark_cable_front_count = 0.0
	landmark_cable_back_count = 0.0
	var cable_total = maxf(2.0, Kit.i32(l.get("F").get("landmarkCableCount")))
	var front_rows = ceilf(cable_total / 2.0)
	var back_rows = cable_total - front_rows
	landmark_cable_thickness = 0.07 * Cfg.CAMP_M
	for direction in [1.0, -1.0]:
		var rows = front_rows if direction > 0.0 else back_rows
		for i in Kit.count(rows):
			var anchor_meter = l.get("F").get("landmarkMeter") + direction * (22.0 + i * 21.0)
			if anchor_meter <= 0.0 or anchor_meter >= l.get("lengthMeters", NAN):
				continue
			cable_between(static_props, m.get("cable"), {x = p.x - direction * 0.42 * Cfg.CAMP_M, y = height - (2.2 + i * 3.05) * Cfg.CAMP_M, z = 0.0}, {x = l.xAtMeter.call(anchor_meter), y = 0.72 * Cfg.CAMP_M, z = 0.0}, landmark_cable_thickness)
			static_box(static_props, m.get("steel"), 0.9 * Cfg.CAMP_M, 0.34 * Cfg.CAMP_M, 0.32 * Cfg.CAMP_M, l.xAtMeter.call(anchor_meter), 0.4 * Cfg.CAMP_M, 0.0)
			landmark_cable_count += 1.0
			if direction > 0.0:
				landmark_cable_front_count += 1.0
			else:
				landmark_cable_back_count += 1.0
			landmark_cable_anchor_max_z = maxf(landmark_cable_anchor_max_z, 0.0)
	record_prop("pasupati-pylon", p, 1.5 * Cfg.CAMP_M, 0.46 * Cfg.CAMP_M, height, true, {
		meter = l.get("F").get("landmarkMeter"), height = height, cables = landmark_cable_count,
		cableAnchorMaxZ = landmark_cable_anchor_max_z, cableFront = landmark_cable_front_count,
		cableBack = landmark_cable_back_count, cableThickness = landmark_cable_thickness,
		pieces = landmark_piece_count, tapered = true, splitCrown = true,
		officialName = "Prof. Dr. Mochtar Kusumaatmadja Flyover",
	}, 0.0, true)


static func machine_dir(m):
	return {x = sin(m.get("yaw")), z = cos(m.get("yaw"))}


static func machine_hatch(m):
	var d = machine_dir(m)
	var x = m.x + d.x * 17.0
	var z = m.z + d.z * 17.0
	return {x = x, y = road_height_at_x(x), z = z}


static func machine_landing(m, slot):
	var d = machine_dir(m)
	var side_x = d.z
	var side_z = -d.x
	var lateral = [-13.0, -4.5, 4.5, 13.0][fmod(slot, 4.0)]
	var x = m.x + d.x * 38.0 + side_x * lateral
	var z = m.z + d.z * 38.0 + side_z * lateral
	return {x = x, y = road_height_at_x(x), z = z}


static func build_spawn_factories():
	for p in S7_MACHINE_POINTS:
		var rig = SpawnRig.build_spawn_machine_mesh(30.0, 20.0, 30.0)
		rig.group.position = Vector3(p.x, p.y, p.z)
		rig.group.rotation.y = p.get("yaw")
		world_root.add(rig.get("group"))
		SpawnRig.reset_spawn_machine(rig, false)
		var m = Kit.merge([p, {
			rig = rig, hp = 0.0, alive = true, active = false, hitT = 0.0, nextBatch = 0.0, birthCooldown = 0.0,
			pending = 0.0, batches = 0.0, spawned = 0.0,
		}])
		spawn_machines.append(m)
		record_prop("robot-factory", p, 17.0, 17.0, p.y + 24.0, true, {id = p.get("id"), roadY = p.y, chassisRemains = true}, p.get("yaw"), true)


static func build_toll(m, static_props):
	var l = ensure_layout()
	var gate_meter = l.get("lengthMeters") - 9.0
	var gate_x = l.xAtMeter.call(gate_meter)
	var gate_y = l.roadYAtMeter.call(gate_meter)
	for z in [
		-(l.get("medianWidth") / 2.0 + l.get("laneWidth") * 2.0), -(l.get("deckHalf") - 0.75 * Cfg.CAMP_M),
		l.get("medianWidth") / 2.0 + l.get("laneWidth") * 2.0, l.get("deckHalf") - 0.75 * Cfg.CAMP_M,
	]:
		static_box(static_props, m.get("concrete"), 5.0 * Cfg.CAMP_M, 3.2 * Cfg.CAMP_M, 1.25 * Cfg.CAMP_M, gate_x, gate_y + 1.6 * Cfg.CAMP_M, z)
		static_box(static_props, m.get("window"), 3.8 * Cfg.CAMP_M, 1.1 * Cfg.CAMP_M, 1.32 * Cfg.CAMP_M, gate_x + 0.2 * Cfg.CAMP_M, gate_y + 2.35 * Cfg.CAMP_M, z)
		record_prop("toll-booth", {x = gate_x, z = z}, 2.5 * Cfg.CAMP_M, 0.63 * Cfg.CAMP_M, gate_y + 3.2 * Cfg.CAMP_M, true, {gate = "Pasteur", roadY = gate_y})
	static_box(static_props, m.get("panel"), 7.0 * Cfg.CAMP_M, 0.7 * Cfg.CAMP_M, l.get("deckWidth"), gate_x, gate_y + 6.2 * Cfg.CAMP_M, 0.0)
	record_prop("pasteur-toll-canopy", {x = gate_x, z = 0.0}, 3.5 * Cfg.CAMP_M, l.get("deckHalf"), gate_y + 6.6 * Cfg.CAMP_M, false, {gate = "Pasteur", roadY = gate_y, westEndpoint = true})
	var barrier_x = l.xAtMeter.call(l.get("lengthMeters") - 4.0)
	var barrier_y = l.roadYAtMeter.call(l.get("lengthMeters") - 4.0)
	toll_barrier = Grp.new()
	toll_barrier.position = Vector3(barrier_x, barrier_y, -4.2 * Cfg.CAMP_M)
	world_root.add(toll_barrier)
	box(toll_barrier, m.get("steel"), 0.7 * Cfg.CAMP_M, 1.3 * Cfg.CAMP_M, 0.7 * Cfg.CAMP_M, 0.0, 0.65 * Cfg.CAMP_M, 0.0)
	var arm_pivot = Grp.new()
	arm_pivot.position = Vector3(0.0, 1.25 * Cfg.CAMP_M, 0.0)
	toll_barrier.add(arm_pivot)
	box(arm_pivot, m.get("red"), 0.42 * Cfg.CAMP_M, 0.32 * Cfg.CAMP_M, 8.4 * Cfg.CAMP_M, 0.0, 0.0, 4.2 * Cfg.CAMP_M)
	toll_barrier.user_data.arm = arm_pivot
	record_prop("toll-barrier", {x = barrier_x, z = 0.0}, 0.35 * Cfg.CAMP_M, 4.2 * Cfg.CAMP_M, barrier_y + 1.5 * Cfg.CAMP_M, true, {gate = "Pasteur", roadY = barrier_y})
	tactical_vehicle = TacticalVehicle.build_tactical_vehicle_mesh(Cfg.CAMP_M, Palette.PAL.gunmetal)
	tactical_vehicle.group.position = Vector3(vehicle_object.x, vehicle_object.y, vehicle_object.z)
	tactical_vehicle.group.rotation.y = PI
	tactical_vehicle.baseY = vehicle_object.y
	world_root.add(tactical_vehicle.get("group"))
	record_prop("grd-ltv-45", vehicle_object, 21.0, 11.0, vehicle_object.y + 19.0, true, {
		facing = "west", destination = "Kertajati", roadSide = "left", carriageway = "south",
		centered = false, roadY = vehicle_object.y,
	}, PI, true)


static func build_beyond_toll(m, static_props):
	var l = ensure_layout()
	if l.get("beyondMeters", NAN) <= 0.0:
		return
	var m0 = l.get("lengthMeters")
	var m1 = l.get("lengthMeters") + l.get("beyondMeters")
	var road_y = l.roadYAtMeter.call(m1)
	road_span_box(static_props, m.get("road"), m0, m1, 0.12, l.get("deckWidth"), OZ, 0.17)
	road_span_box(static_props, m.get("panel"), m0, m1, 0.22, l.get("medianWidth"), OZ, 0.22)
	for i in range(1, Kit.count(l.get("lanesPerSide"))):
		for side in [-1.0, 1.0]:
			var meter = m0 + 6.0
			while meter < m1:
				road_span_box(static_props, m.get("white"), meter - 2.6, meter + 2.6, 0.08, 0.12 * Cfg.CAMP_M, side * (l.get("medianWidth") / 2.0 + i * l.get("laneWidth")), 0.25)
				meter += 12.0
	for side in [-1.0, 1.0]:
		road_span_box(static_props, m.get("white"), m0, m1, 0.08, 0.09 * Cfg.CAMP_M, side * (l.get("medianWidth") / 2.0), 0.25)
		road_span_box(static_props, m.get("white"), m0, m1, 0.08, 0.12 * Cfg.CAMP_M, side * l.get("roadEdge"), 0.25)
		road_span_box(static_props, m.get("steel"), m0, m1, 0.9 * Cfg.CAMP_M, 0.16 * Cfg.CAMP_M, side * (l.get("deckHalf") - 0.15 * Cfg.CAMP_M), 0.55 * Cfg.CAMP_M)
	for z in [
		-(l.get("medianWidth") / 2.0 + l.get("laneWidth") * 2.0), -(l.get("deckHalf") - 0.75 * Cfg.CAMP_M),
		l.get("medianWidth") / 2.0 + l.get("laneWidth") * 2.0, l.get("deckHalf") - 0.75 * Cfg.CAMP_M,
	]:
		var nose = l.xAtMeter.call(m0 + 5.0)
		static_box(static_props, m.get("concrete"), 9.0 * Cfg.CAMP_M, 0.55 * Cfg.CAMP_M, 1.1 * Cfg.CAMP_M, nose, road_y + 0.28 * Cfg.CAMP_M, z)
		static_box(static_props, m.get("red"), 1.4 * Cfg.CAMP_M, 0.62 * Cfg.CAMP_M, 1.16 * Cfg.CAMP_M, nose + 4.0 * Cfg.CAMP_M, road_y + 0.31 * Cfg.CAMP_M, z)
	var gantry_meter = minf(m1 - 12.0, m0 + 70.0)
	var gx = l.xAtMeter.call(gantry_meter)
	var gantry = Grp.new()
	gantry.position = Vector3(gx, road_y, OZ)
	for side in [-1.0, 1.0]:
		cylinder(gantry, m.get("steel"), 0.3 * Cfg.CAMP_M, 0.34 * Cfg.CAMP_M, 8.5 * Cfg.CAMP_M, 8.0, 0.0, 4.25 * Cfg.CAMP_M, side * (l.get("deckHalf") - 0.4 * Cfg.CAMP_M))
	box(gantry, m.get("steel"), 0.5 * Cfg.CAMP_M, 0.5 * Cfg.CAMP_M, l.get("deckWidth"), 0.0, 8.4 * Cfg.CAMP_M, 0.0)
	static_props.append(gantry)
	var interval = maxf(10.0, l.get("F").get("lampIntervalMeters"))
	var meter = m0 + interval / 2.0
	while meter < m1:
		var x = l.xAtMeter.call(meter)
		var g = Grp.new()
		g.position = Vector3(x, road_y, OZ)
		var h = 8.5 * Cfg.CAMP_M
		var arm = 2.65 * Cfg.CAMP_M
		cylinder(g, m.get("steel"), 0.18 * Cfg.CAMP_M, 0.26 * Cfg.CAMP_M, h, 8.0, 0.0, h / 2.0, 0.0)
		for side in [-1.0, 1.0]:
			var beam = box(g, m.get("steel"), 0.18 * Cfg.CAMP_M, 0.18 * Cfg.CAMP_M, arm, 0.0, h - 0.45 * Cfg.CAMP_M, side * arm / 2.0)
			beam.rotation.x = side * 0.12
			box(g, m.get("amber"), 0.9 * Cfg.CAMP_M, 0.18 * Cfg.CAMP_M, 0.42 * Cfg.CAMP_M, 0.0, h - 0.72 * Cfg.CAMP_M, side * (arm - 0.12 * Cfg.CAMP_M))
		static_props.append(g)
		record_prop("beyond-lamp", {x = x, z = 0.0}, 0.28 * Cfg.CAMP_M, 0.28 * Cfg.CAMP_M, road_y + h, false, {meter = meter, roadY = road_y, decorOnly = true})
		meter += interval
	var colors = [Palette.PAL.gunmetal, Palette.PAL.concrete, Palette.PAL.panel, Palette.PAL.steel]
	for i in 5:
		var meter2 = m0 + 14.0 + i * 21.0
		if meter2 > m1 - 8.0:
			break
		var lane = lane_center_from(l.get("lanes"), i * 3.0 + 1.0)
		var g = FuturisticSUV.futuristic_suv.new({bodyColor = colors[fmod(i, colors.size())], scale = Cfg.CAMP_M, enableLights = false}).get("group") if fmod(i, 2.0) else FuturisticSedan.futuristic_sedan.new(colors[fmod(i, colors.size())]).get("group")
		if fmod(i, 2.0) == 0.0:
			g.scale = Vector3.ONE * Cfg.CAMP_M
		var carrier = Grp.new()
		carrier.position = Vector3(l.xAtMeter.call(meter2), road_y, lane)
		g.rotation.y = [-0.12, 0.09, -0.05, 0.14, 0.0][fmod(i, 5.0)]
		carrier.add(g)
		static_props.append(carrier)
		record_prop("beyond-car", {x = carrier.position.x, z = lane}, 2.4 * Cfg.CAMP_M, 1.1 * Cfg.CAMP_M, road_y + 2.4 * Cfg.CAMP_M, false, {meter = meter2, decorOnly = true})
	record_prop("beyond-toll-road", {x = (l.get("westX") + l.get("beyondX")) / 2.0, z = OZ}, absf(l.get("westX") - l.get("beyondX")) / 2.0, l.get("deckHalf"), road_y, false, {meters = l.get("beyondMeters"), endX = l.get("beyondX"), roadY = road_y, playerBlocked = true})


static func build_fx_pools(m):
	for i in 96:
		var m2 = Msh.new(Geo.box(0.16, 10.0, 0.16), m.get("rain"))
		m2.position = Vector3(S7_START.x + Mth.rand(-190.0, 190.0), Mth.rand(4.0, 62.0), S7_START.z + Mth.rand(-160.0, 160.0))
		world_root.add(m2)
		rain_pool.append(m2)
	var ripple_mat = Mtl.basic({
		color = Palette.PAL.white, transparent = true, opacity = 0.16, toneMapped = false,
		depthWrite = false, side = Mtl.DOUBLE_SIDE,
	})
	for i in 24:
		var p = Kit.or_(Kit.at(S7_CARS, fmod(i, S7_CARS.size())), S7_START)
		var m2 = Msh.new(Geo.ring(1.2, 1.6, 16.0), ripple_mat)
		var x = p.x + Mth.rand(-18.0, 18.0)
		m2.rotation.x = -PI / 2.0
		m2.position = Vector3(x, road_height_at_x(x) + 0.3, p.z + Mth.rand(-10.0, 10.0))
		m2.user_data.phase = i / 24.0
		world_root.add(m2)
		ripple_pool.append(m2)
	for i in 20:
		var m2 = Msh.new(Geo.box(0.6, 0.6, 2.2), m.get("spark"))
		m2.visible = false
		world_root.add(m2)
		spark_pool.append(m2)
	for i in 12:
		var m2 = Msh.new(Geo.box(1.4, 1.4, 1.4), m.get("dust"))
		m2.visible = false
		m2.user_data.life = 0.0
		world_root.add(m2)
		exhaust_pool.append(m2)
	var tracking_mat = Mtl.basic({
		color = Palette.PAL.amber, transparent = true, opacity = 0.38, side = Mtl.DOUBLE_SIDE,
		depthWrite = false, toneMapped = false,
	})
	var locked_mat = Mtl.basic({
		color = Palette.PAL.hazard, transparent = true, opacity = 0.82, side = Mtl.DOUBLE_SIDE,
		depthWrite = false, toneMapped = false,
	})
	var blast_r = mortar_blast_radius()
	for i in Kit.count(maxf(1.0, Kit.i32(mortar_cfg().get("poolSize")))):
		var shell = Tank.mortar_shell()
		shell.visible = false
		world_root.add(shell)
		var marker = Msh.new(Geo.ring(blast_r * 0.72, blast_r, 32.0), tracking_mat)
		marker.rotation.x = -PI / 2.0
		marker.visible = false
		marker.position.y = 0.42
		world_root.add(marker)
		var lock = Msh.new(Geo.ring(blast_r * 0.22, blast_r * 0.34, 24.0), locked_mat)
		lock.rotation.x = -PI / 2.0
		lock.visible = false
		lock.position.y = 0.46
		world_root.add(lock)
		mortar_pool.append({
			shell = shell, marker = marker, lock = lock, active = false, serial = 0.0, vx = 0.0, vy = 0.0,
			vz = 0.0, g = 0.0, landY = 0.5, tLeft = 0.0, life = 0.0, trailT = 0.0, locked = false, targetX = 0.0,
			targetY = 0.0, targetZ = 0.0, snd = null,
		})


static func clear_point_at(meter, lane_seed = 0.0, radius = 4.0, reserved = []):
	var l = ensure_layout()
	var lane_order = []
	for i in Kit.len_of(l.get("lanes")):
		lane_order.append(Kit.i32(lane_seed + (-(i + 1.0) / 2.0 if fmod(i, 2.0) else i / 2.0)))
	var offsets = [0.0, 7.0, -7.0, 14.0, -14.0]
	var fallback = null
	for dm in offsets:
		for li in lane_order:
			var at_meter = maxf(4.0, minf(l.get("lengthMeters") - 4.0, meter + dm))
			var p = {
				meter = at_meter, x = l.xAtMeter.call(at_meter), y = l.roadYAtMeter.call(at_meter),
				z = lane_center_from(l.get("lanes"), li),
			}
			if not stage7_walk(p.x, p.z, radius) or blocked_at(p.x, p.z, radius):
				continue
			if fallback == null:
				fallback = p
			if reserved.all(func(q): return Kit.hypot(p.x - q.x, p.z - q.z) >= radius + q.get("radius")):
				return p
	return Kit.or_(fallback, Kit.merge([S7_START]))


static func build_dynamic_placements():
	var l = ensure_layout()
	var supply_fractions = [0.07, 0.17, 0.29, 0.41, 0.57, 0.69, 0.81, 0.9]
	var supply_types = [
		["ammo", "pistol"], ["medkit"], ["ammo", "rifle"], ["ammo", "shotgun"], ["medkit"],
		["ammo", "launcher"], ["ammo", "rifle"], ["medkit"],
	]
	for i in supply_fractions.size():
		var p = clear_point_at(l.get("lengthMeters") * supply_fractions[i], i * 3.0, 3.0)
		supply_placements.append(Kit.merge([p, {type = supply_types[i][0], weapon = Kit.or_(Kit.at(supply_types[i], 1.0), null)}]))
	var reserved = []
	var crate_count = maxf(0.0, Kit.i32(l.get("F").get("lootboxCount")))
	for i in Kit.count(crate_count):
		var meter = 48.0 + (i + 0.5) * (l.get("lengthMeters") - 150.0) / maxf(1.0, crate_count)
		var p = clear_point_at(meter, i * 5.0 + 2.0, 4.0, reserved)
		crate_placements.append(Kit.merge([p, {section = "flyover"}]))
		reserved.append({x = p.x, z = p.z, radius = 5.2})
	var barrel_count = maxf(0.0, Kit.i32(l.get("F").get("barrelCount")))
	for i in Kit.count(barrel_count):
		var meter = 55.0 + (i + 0.32) * (l.get("lengthMeters") - 160.0) / maxf(1.0, barrel_count)
		var p = clear_point_at(meter, i * 7.0 + 1.0, 3.0, reserved)
		barrel_placements.append(Kit.merge([p, {section = "flyover"}]))
		reserved.append({x = p.x, z = p.z, radius = 3.4})


static func build_world():
	Tex.ground_mode("s7", "")
	var l = ensure_layout()
	world_root = Grp.new()
	world_root.name = "Stage7Pasupati"
	Rig.scene.add(world_root)
	var m = build_materials()
	var static_props = []
	var vehicle_static_props = []
	build_lower_roads(m, static_props)
	build_bandung()
	build_deck(m, static_props)
	build_ramps_and_supports(m, static_props)
	build_lamps(m, static_props)
	build_cars(m, vehicle_static_props)
	build_landmark(m, static_props)
	build_spawn_factories()
	build_toll(m, static_props)
	build_beyond_toll(m, static_props)
	static_batch = Batch.add_merged_static(world_root, static_props) + add_vehicle_static_chunks(world_root, vehicle_static_props)
	marker_at("landmark", S7_LANDMARK, Palette.PAL.amber)
	marker_at("toll", S7_TOLL, Palette.PAL.amber)
	marker_at("vehicle", S7_VEHICLE, Palette.PAL.amber)
	build_fx_pools(m)
	var wanted_lights = minf(lamp_specs.size(), maxf(0.0, Kit.i32(l.get("F").get("pointLights"))))
	for i in Kit.count(wanted_lights):
		var spec = lamp_specs[minf(lamp_specs.size() - 1.0, floorf((i + 0.5) * lamp_specs.size() / wanted_lights))]
		var light = Lamp.new(Palette.PAL.amber, 1.5, 30.0 * Cfg.CAMP_M)
		light.position = Vector3(spec.x, spec.y + spec.get("height") - 0.8 * Cfg.CAMP_M, spec.z)
		Rig.scene.add(light)
		Lighting.register_stage_light("campaign-7", light)
		stage_lights.append(light)
	var nav_pad = 2.0 * Cfg.CAMP_M
	var x0 = l.get("westX") - nav_pad
	var x1 = l.get("eastX") + nav_pad
	var z0 = -l.get("deckHalf") - nav_pad
	var z1 = l.get("deckHalf") + nav_pad
	var cols = ceilf((x1 - x0) / NAV_CELL)
	var rows = ceilf((z1 - z0) / NAV_CELL)
	nav_bounds = {x0 = x0, x1 = x1, z0 = z0, z1 = z1, cols = cols, rows = rows, cell = NAV_CELL}
	nav_grid = Nav.make_nav_grid(x0, z0, NAV_CELL, cols, rows, func(x = null, z = null): return stage7_walk(x, z, 4.0) and not blocked_at(x, z, 3.5))
	build_dynamic_placements()


static func ensure_world():
	if built:
		return
	built = true
	build_world()
	WorldReg.register_campaign_world_root({
		key = "campaign-7", root = world_root, lightsKey = "campaign-7",
		bounds = {x0 = OX - 3000.0, x1 = OX + 3000.0, z0 = OZ - 3000.0, z1 = OZ + 3000.0},
		warmupViews = [{x = S7_START.x, y = 0.0, z = S7_START.z}, {x = S7_LANDMARK.x, y = 0.0, z = S7_LANDMARK.z}],
	})


static func render_dialogue():
	if not dialogue_current:
		Dom.hide_stage_radio_dialogue()
		return
	dialogue_chars = maxf(0.0, minf(dialogue_current.get("text").length(), Kit.i32(dialogue_chars)))
	Dom.show_stage_radio_dialogue(dialogue_current.get("speaker"), Kit.substr(dialogue_current.get("text"), 0.0, dialogue_chars), dialogue_chars < dialogue_current.get("text").length())


static func next_dialogue():
	dialogue_current = Kit.or_(dialogue_queue.pop_front(), null)
	dialogue_t = 0.0
	dialogue_chars = 0.0
	if not dialogue_current:
		Avatar.set_avatar_radio_pose(false)
	render_dialogue()


static func queue_dialogue(key, repeat = false):
	var line = STAGE7_DIALOGUE[key]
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


static func encounter_range(name_):
	var l = ensure_layout()
	var landmark = l.get("F").get("landmarkMeter")
	var ranges = {
		eastSpan = [45.0, maxf(160.0, landmark * 0.42)],
		rampRun = [maxf(180.0, landmark * 0.38), landmark - 90.0],
		cableSpan = [landmark - 70.0, landmark + 185.0],
		westSpan = [landmark + 200.0, l.get("lengthMeters") * 0.82],
		pasteurApproach = [l.get("lengthMeters") * 0.8, l.get("lengthMeters") - l.get("F").get("tollSightBeforeMeters") - 12.0],
	}
	return Kit.or_(Kit.at(ranges, name_), [45.0, l.get("lengthMeters") - 200.0])


static func spawn_one(cls, p, encounter, active = false):
	if active == null:
		active = false
	CampCommon.spawn_campaign_robot(p.x, p.z, 7.0, cls, active)
	var z = St.robots[St.robots.size() - 1]
	var road_y = Kit.nn(Kit.g(p, "y"), road_height_at_x(p.x))
	z.encounter = encounter
	z.baseY = road_y
	z.groundY = road_y
	z.mesh.position.y = road_y
	return z


static func spawn_encounter(name_, counts, active = false):
	if not counts:
		return 0.0
	var total = ["C", "B", "A"].reduce(func(n, cls): return n + maxf(0.0, Kit.i32(counts[cls])), 0.0)
	var _d1 = encounter_range(name_)
	var m0 = _d1[0]
	var m1 = _d1[1]
	encounter_placements[name_] = []
	var k = 0.0
	for cls in ["C", "B", "A"]:
		var i = 0.0
		while i < maxf(0.0, Kit.i32(counts[cls])):
			var meter = m0 + (k + 1.0) * maxf(1.0, m1 - m0) / (total + 1.0)
			var p = clear_point_at(meter, k * 3.0 + Kit.len_of(name_), 4.0)
			encounter_placements[name_].append(Kit.merge([p, {meter = meter, cls = cls}]))
			spawn_one(cls, p, name_, active)
			i += 1.0
			k += 1.0
	return k


static func place_common_items():
	for p in supply_placements:
		if p.get("type") == "ammo":
			Drops.spawn_ammo_drop(p.x, p.z, p.get("weapon"), 1000000000.0)
		else:
			Drops.spawn_medkit_drop(p.x, p.z, 1000000000.0)
	for p in crate_placements:
		Crates.spawn_crate(p.x, p.z, p.y)
	for p in barrel_placements:
		Barrels.spawn_barrel(p.x, p.z, p.y)


static func set_markers(names):
	var wanted = Kit.set_of(names)
	for name_ in markers:
		var m = markers[name_]
		m.visible = wanted.has(Kit.nk(name_))


static func machine_config():
	return Cfg.data.campaign.stage7.spawnMachines


static func machines_alive():
	return spawn_machines.reduce(func(n, m): return n + (1.0 if m.get("alive") else 0.0), 0.0)


static func factory_robot_count():
	return St.robots.reduce(func(n, z): return n + (1.0 if z.get("stage") == 7.0 and Kit.s(z.get("encounter")).begins_with("factory-") else 0.0), 0.0)


static func random_machine_class():
	var mix = machine_config().get("classMix")
	var c = maxf(0.0, Kit.or_(mix.get("C"), 0.0))
	var b = maxf(0.0, Kit.or_(mix.get("B"), 0.0))
	var a = maxf(0.0, Kit.or_(mix.get("A"), 0.0))
	var total = c + b + a
	if not total > 0.0:
		return "C"
	var roll = Kit.rnd() * total
	return "C" if roll < c else "B" if roll < c + b else "A"


static func spawn_machine_birth(m, slot):
	var start = machine_hatch(m)
	var target = machine_landing(m, slot)
	var z = spawn_one(random_machine_class(), start, "factory-%s" % [Kit.s(m.get("id"))], false)
	var base = Kit.or_(z.get("scl"), 1.0)
	z.state = "idle"
	z.machineBirth = true
	z.moving = false
	z.aiming = false
	z.mesh.scale = Vector3(base * 0.06, base * 0.025, base * 0.06)
	z.mesh.rotation.y = m.get("yaw")
	machine_births.append({z = z, m = m, t = 0.0, base = base, start = start, target = target})
	m.spawned += 1.0
	Fx.spawn_ground_puff(start.x, start.z, Palette.PAL.tech, 10.0, start.y + 1.1)
	Fx.spawn_blood_burst(start.x, start.y + 9.0, start.z, -1.0, 0.0, 8.0, 0.9, 2.4, Palette.PAL.tech)
	Sfx.play_sfx(Sfx.sfx_robot_spawn, 0.48)


static func update_machine_births(dt):
	var sec = maxf(0.1, machine_config().get("birthSec"))
	for i in range(machine_births.size() - 1, -1, -1):
		var b = machine_births[i]
		if Kit.index_of(St.robots, b.z) < 0.0 or b.z.get("hp", NAN) <= 0.0:
			b.z.mesh.scale = Vector3.ONE * b.get("base")
			b.z.machineBirth = false
			machine_births.remove_at(i)
			continue
		b.t += dt
		var k = minf(1.0, b.get("t") / sec)
		var grow = minf(1.0, k / 0.62)
		var g = grow * grow * (3.0 - 2.0 * grow)
		var eject = maxf(0.0, (k - 0.28) / 0.72)
		var e = 1.0 - pow(1.0 - minf(1.0, eject), 2.0)
		b.z.mesh.position.x = b.get("start").x + (b.get("target").x - b.get("start").x) * e
		b.z.mesh.position.z = b.get("start").z + (b.get("target").z - b.get("start").z) * e
		var road_y = b.get("start").y + (b.get("target").y - b.get("start").y) * e
		b.z.baseY = road_y
		b.z.groundY = road_y
		b.z.mesh.position.y = road_y + sin(e * PI) * 5.0
		b.z.mesh.scale = Vector3(b.get("base") * (0.06 + g * 0.94), b.get("base") * (0.025 + g * 0.975), b.get("base") * (0.06 + g * 0.94))
		if k >= 1.0:
			b.z.mesh.position = Vector3(b.get("target").x, b.get("target").y, b.get("target").z)
			b.z.baseY = b.get("target").y
			b.z.groundY = b.get("target").y
			b.z.mesh.scale = Vector3.ONE * b.get("base")
			b.z.machineBirth = false
			b.z.state = "chasing"
			b.z.moving = false
			b.z.aiming = false
			Fx.spawn_ground_puff(b.get("target").x, b.get("target").z, Palette.PAL.techDim, 7.0, b.get("target").y + 0.7)
			machine_births.remove_at(i)


static func destroy_machine(m):
	if not m.get("alive"):
		return
	m.alive = false
	m.active = false
	m.hp = 0.0
	m.pending = 0.0
	m.hitT = 0.0
	SpawnRig.wreck_spawn_machine(m.get("rig"))
	SpawnRig.spawn_machine_wreck_fx(m.x, m.z, m.y)
	var left = machines_alive()
	Dom.show_stage_msg("ROBOT FACTORY DESTROYED - %s/3 REMAINING" % [Kit.s(left)], 3200.0)
	if left == 0.0:
		var down = collapse_robot_network()
		Dom.show_stage_msg("FACTORY NETWORK COLLAPSED - %s UNITS DOWN" % [Kit.s(down)], 4600.0)
		Rig.add_cam_shake(13.0)


static func collapse_robot_network():
	var wrecked = 0.0
	var cleared = 0.0
	for i in range(St.robots.size() - 1, -1, -1):
		var z = St.robots[i]
		if z.get("stage") != 7.0:
			continue
		if stage7_robot_in_view(z):
			Fx.spawn_ground_puff(z.get("mesh").position.x, z.get("mesh").position.z, Palette.PAL.amber, 7.0, Kit.or_(z.get("groundY"), 0.0) + 1.2)
			Robots.kill_robot(i, {cause = "explosion"})
			wrecked += 1.0
		else:
			Robots.dispose_robot(z)
			Rig.scene.remove(z.get("mesh"))
			St.robots.remove_at(i)
			St.stats.kills += 1.0
			cleared += 1.0
	machine_births.clear()
	return wrecked + cleared


static func machine_bullet_hit(b):
	if phase != "factorySiege":
		return false
	var r2 = pow(machine_config().get("hitRadius"), 2.0)
	var bx = b.get("mesh").position.x
	var bz = b.get("mesh").position.z
	for m in spawn_machines:
		if not m.get("alive") or Mth.seg_point_dist2(b.get("px"), 0.0, b.get("pz"), bx, 0.0, bz, m.x, 0.0, m.z) >= r2:
			continue
		m.hp -= (b.get("damage") if b.get("damage") != null else Cfg.data.weapons.bulletDamage) * (1.0 if b.get("explosive") else Kit.or_(St.player.get("dmgMul"), 1.0))
		if not b.get("explosive"):
			St.stats.hits += 1.0
			Fx.spawn_blood_burst(bx, 12.0 + Kit.rnd() * 5.0, bz, Kit.or_(Kit.g(b.get("dir"), "x"), -1.0), Kit.or_(Kit.g(b.get("dir"), "z"), 0.0), 3.0, 0.65, 1.5, Palette.PAL.amber)
		m.hitT = 1.0
		if m.get("hp", NAN) <= 0.0:
			destroy_machine(m)
		return true
	return false


static func start_factory_siege():
	phase = "factorySiege"
	set_markers([])
	var c = machine_config()
	for m in spawn_machines:
		m.alive = true
		m.active = m.get("alive")
		m.hp = SpawnRig.spawn_machine_hp()
		m.clock = 0.0
		m.nextBatch = maxf(0.0, c.get("firstBatchSec"))
		m.birthCooldown = 0.0
		m.spawned = 0.0
		m.batches = m.get("spawned")
		m.pending = m.get("batches")
		m.hitT = 0.0
		SpawnRig.reset_spawn_machine(m.get("rig"), true)
	Dom.show_stage_msg("THREE ROBOT FACTORIES ONLINE - DESTROY ALL THREE", 4800.0)
	Rig.add_cam_shake(3.5)


static func update_spawn_factories(dt):
	var c = machine_config()
	var batch_count = maxf(1.0, Kit.i32(c.get("batchCount")))
	var batch_sec = maxf(0.1, c.get("batchSec"))
	var birth_gap = maxf(0.01, c.get("birthGapSec"))
	for m in spawn_machines:
		if m.get("hitT", NAN) > 0.0:
			m.hitT = maxf(0.0, m.get("hitT") - dt * 4.5)
		if phase == "factorySiege" and m.get("alive") and m.get("active"):
			m.clock += dt
			m.birthCooldown -= dt
			while m.get("clock", NAN) >= m.get("nextBatch", NAN):
				m.pending += batch_count
				m.batches += 1.0
				m.nextBatch += batch_sec
				if m.get("id") == "west":
					Dom.show_stage_msg("FACTORIES FABRICATING - %s ROBOTS EACH" % [Kit.s(batch_count)], 2200.0)
					Rig.add_cam_shake(1.4)
			while m.get("pending", NAN) > 0.0 and m.get("birthCooldown", NAN) <= 0.0:
				spawn_machine_birth(m, fmod(m.get("spawned"), batch_count))
				m.pending -= 1.0
				m.birthCooldown += birth_gap
		SpawnRig.update_spawn_machine(m.get("rig"), dt, (m.get("alive") if m.get("active") else null), m.get("hitT"))
	update_machine_births(dt)
	if phase == "factorySiege" and machines_alive() == 0.0 and factory_robot_count() == 0.0:
		phase = "vehicleReveal"
		set_markers(["vehicle"])
		Dom.show_stage_msg("TACTICAL VEHICLE LOCATED — INSPECT THE GRD LTV-45", 4800.0)


static func cleanup_cine(reveal_sec = 0.0):
	if reveal_sec == null:
		reveal_sec = 0.0
	cine = null
	AsciiCine.drop()
	Dom.hide_cutscene_skip()
	Rig.set_cine_focus(null)
	Dom.set_cine_bars(false)
	Dom.set_cine_fade(0.0, reveal_sec)
	St.set_cinematic_active(false)
	Avatar.set_avatar_radio_pose(false)


static func stop_vehicle_loop():
	if Kit.truthy(vehicle_loop):
		Sfx.stop_loop_sfx(vehicle_loop)
		vehicle_loop = null


static func finish_opening(skipped = false):
	AsciiCine.close(AsciiCine.LEAVE_SEC)
	if skipped:
		reset_dialogue()
	cleanup_cine(Cfg.data.campaign.stage7.fadeSec)
	phase = "flyover"
	queue_dialogue("flyoverPlan")
	set_markers(["landmark"])
	Dom.show_stage_msg("CROSS 1.5 KM ON THE PASUPATI FLYOVER", 4800.0)


static func start_opening():
	var l = ensure_layout()
	Inp.release_inputs()
	Plr.clear_move_target()
	St.keys.d = false
	St.keys.s = St.keys.get("d")
	St.keys.a = St.keys.get("s")
	St.keys.w = St.keys.get("a")
	St.set_cinematic_active(true)
	Dom.set_cine_bars(true)
	Dom.set_cine_fade(0.0, 0.0)
	cine = {kind = "opening", t = 0.0, stageT = 0.0, dialogueStarted = false}
	AsciiCine.start("campaign", ["deck", "deck_man"], Cfg.data.campaign.stage7.openingDialogueDelaySec + AsciiCine.shot_sec(OPENING_SHOTS, Cfg.data.dialogue.campaign.stage7.lines, "deck"))
	Dom.show_cutscene_skip(func(): return finish_opening(true))


static func start_vehicle_loop():
	if Kit.truthy(vehicle_loop):
		return
	vehicle_loop = Sfx.play_loop_sfx(Sfx.sfx_tactical_vehicle, 0.32)


static func start_outro():
	if cine != null or phase != "vehicleReveal":
		return
	clear_mortars()
	phase = "outro"
	set_markers([])
	Inp.release_inputs()
	Plr.clear_move_target()
	St.keys.d = false
	St.keys.s = St.keys.get("d")
	St.keys.a = St.keys.get("s")
	St.keys.w = St.keys.get("a")
	St.set_cinematic_active(true)
	Dom.set_cine_bars(true)
	Dom.set_cine_fade(0.0, 0.0)
	cine = {kind = "outro", stage = "establish", t = 0.0, stageT = 0.0, fading = false, fadeT = 0.0}
	cine_cam.x = 112.0
	cine_cam.y = 88.0
	cine_cam.z = 104.0
	Rig.set_cine_focus(vehicle_object.x, vehicle_object.z, true)
	queue_dialogue("vehicleFind")
	Dom.show_cutscene_skip(finish_stage)


static func finish_stage():
	if complete:
		return
	complete = true
	phase = "complete"
	barrier_broken = true
	reset_dialogue()
	Avatar.set_avatar_radio_pose(false)
	if Avatar.avatar_group:
		Avatar.avatar_group.visible = false
	if Kit.g(Kit.g(toll_barrier, "user_data"), "arm"):
		toll_barrier.user_data.arm.rotation.x = -1.5
	if tactical_vehicle != null:
		TacticalVehicle.reset_tactical_vehicle_visual(tactical_vehicle)
		tactical_vehicle.group.position.x = vehicle_object.x - 185.0
		tactical_vehicle.group.rotation.y = PI
		TacticalVehicle.update_tactical_vehicle_visual(tactical_vehicle, 0.0, {doorOpen = 0.0, engineOn = true, speed = 72.0})
	cleanup_cine(0.0)
	stop_vehicle_loop()
	clear_mortars()
	Transition.begin_stage_transition(SceneMan.stage_scene_for(8.0))


static func update_cine(dt):
	if cine == null:
		return
	cine.t += dt
	cine.stageT += dt
	var c = Cfg.data.campaign.stage7
	if cine.get("kind") == "opening":
		if not cine.dialogueStarted and cine.t >= c.openingDialogueDelaySec:
			cine.dialogueStarted = true
			for key in OPENING_SHOTS:
				queue_dialogue(key)
		AsciiCine.cue(dialogue_current, OPENING_SHOTS, Cfg.data.dialogue.campaign.stage7.lines)
		if cine.dialogueStarted and cine.t >= c.openingMinSec and not dialogue_current and not dialogue_queue.size():
			finish_opening(false)
		return
	if cine.get("kind") != "outro":
		return
	if cine.get("stage") == "establish":
		cine_cam.x = 112.0 + sin(cine.get("t") * 0.4) * 4.0
		if not dialogue_current and not dialogue_queue.size():
			cine.stage = "inspect"
			cine.stageT = 0.0
			queue_dialogue("routeCommand")
			queue_dialogue("routeReply")
			Rig.set_cine_focus(vehicle_object.x + 8.0, vehicle_object.z + 3.0, true)
			Avatar.set_avatar_radio_pose(true, 0.0, "gibranAccepts", 0.55)
	elif cine.get("stage") == "inspect":
		var k = minf(1.0, cine.get("stageT") / 5.0)
		cine_cam.x = 78.0 + k * 18.0
		cine_cam.y = 62.0 + k * 8.0
		cine_cam.z = 70.0 - k * 16.0
		TacticalVehicle.update_tactical_vehicle_visual(tactical_vehicle, dt, {doorOpen = 0.12 + k * 0.88, engineOn = false, speed = 0.0})
		if not dialogue_current and not dialogue_queue.size():
			cine.stage = "board"
			cine.stageT = 0.0
			queue_dialogue("warningCommand")
			queue_dialogue("finalGibran")
			Avatar.set_avatar_radio_pose(false)
			start_vehicle_loop()
	elif cine.get("stage") == "board":
		var k = minf(1.0, cine.get("stageT") / 3.2)
		TacticalVehicle.update_tactical_vehicle_visual(tactical_vehicle, dt, {doorOpen = 1.0 - k, engineOn = true, speed = 0.0})
		Rig.set_cine_focus(vehicle_object.x - 2.0, vehicle_object.z, true)
		if k > 0.58 and Avatar.avatar_group:
			Avatar.avatar_group.visible = false
		if not dialogue_current and not dialogue_queue.size() and cine.get("t", NAN) >= c.get("outroMinSec", NAN):
			cine.stage = "drive"
			cine.stageT = 0.0
	elif cine.get("stage") == "drive":
		var k = minf(1.0, cine.get("stageT") / 4.2)
		var speed = 25.0 + 80.0 * k
		TacticalVehicle.update_tactical_vehicle_visual(tactical_vehicle, dt, {doorOpen = 0.0, engineOn = true, speed = speed})
		tactical_vehicle.group.position.x -= speed * dt
		Rig.set_cine_focus(tactical_vehicle.get("group").position.x - 25.0, tactical_vehicle.get("group").position.z, true)
		cine_cam.x = 90.0 + k * 45.0
		cine_cam.y = 72.0 + k * 40.0
		cine_cam.z = 88.0
		if not barrier_broken and tactical_vehicle.get("group").position.x <= toll_barrier.position.x + 24.0:
			barrier_broken = true
			toll_barrier.user_data.arm.rotation.x = -1.5
			Rig.add_cam_shake(3.5)
			for i in 8:
				spawn_exhaust(true)
		spawn_exhaust(false)
		if not cine.get("fading") and k >= 0.78:
			cine.fading = true
			cine.fadeT = 0.0
			Dom.set_cine_fade(1.0, c.get("fadeSec"))
		if cine.get("fading"):
			cine.fadeT += dt
			if cine.get("fadeT", NAN) >= c.get("fadeSec", NAN):
				finish_stage()


static func spawn_exhaust(burst):
	if tactical_vehicle == null or not exhaust_pool.size():
		return
	var count = 2.0 if burst else 1.0
	for j in Kit.count(count):
		var _v1 = exhaust_cursor
		exhaust_cursor += 1.0
		var m = exhaust_pool[fmod(_v1, exhaust_pool.size())]
		m.visible = true
		m.user_data.life = 0.9 if burst else 0.55
		m.position = Vector3(tactical_vehicle.get("group").position.x + 18.0 + Mth.rand(-2.0, 2.0), tactical_vehicle.get("group").position.y + 2.0 + Mth.rand(0.0, 2.0), tactical_vehicle.get("group").position.z + Mth.rand(-5.0, 5.0))
		m.scale = Vector3.ONE * (1.8 if burst else 1.0)


static func update_fx(dt):
	for r in rain_pool:
		r.position.y -= dt * 86.0
		var ground_y = road_height_at_x(r.position.x)
		if r.position.y < ground_y + 1.0:
			r.position.x = Rig.camera.position.x + Mth.rand(-190.0, 190.0)
			r.position.z = Rig.camera.position.z + Mth.rand(-160.0, 160.0)
			r.position.y = road_height_at_x(r.position.x) + Mth.rand(45.0, 66.0)
	for r in ripple_pool:
		r.user_data.phase = fmod(r.user_data.get("phase") + dt * 0.46, 1.0)
		r.scale = Vector3.ONE * (0.5 + r.user_data.get("phase") * 2.4)
	for i in spark_pool.size():
		var s = spark_pool[i]
		var car = car_records[fmod(i, maxf(1.0, car_records.size()))]
		var active = (phase == "flyover" or phase == "tollApproach") and i < 12.0 and not (not car)
		s.visible = Kit.truthy(active)
		if active:
			s.position = Vector3(car.x + sin(stage_elapsed * 8.0 + i) * 2.0, car.y + 3.0 + fmod(stage_elapsed * 15.0 + i, 8.0), car.z)
			s.rotation.z += dt * 8.0
	for e in exhaust_pool:
		if e.visible:
			e.user_data.life -= dt
			e.position.y += dt * 7.0
			e.position.x += dt * 8.0
			e.scale = e.scale * (1.0 + dt * 1.8)
			if e.user_data.get("life", NAN) <= 0.0:
				e.visible = false


static func deactivate_mortar(m):
	Sfx.stop_loop_sfx(m.get("snd"))
	m.snd = null
	m.active = false
	m.locked = false
	m.shell.visible = false
	m.marker.visible = false
	m.lock.visible = false


static func clear_mortars():
	for m in mortar_pool:
		deactivate_mortar(m)
	mortar_blast_origins.clear()


static func launch_mortar():
	if not mortar_pool.size():
		return false
	var m = null
	for i in mortar_pool.size():
		var candidate = mortar_pool[fmod(mortar_cursor + i, mortar_pool.size())]
		if not candidate.get("active"):
			m = candidate
			mortar_cursor = fmod(mortar_cursor + i + 1.0, mortar_pool.size())
			break
	if not m:
		return false
	var l = ensure_layout()
	var c = mortar_cfg()
	var t = Cfg.data.campaign.bosses.tank
	var side = 1.0 if fmod(mortar_shots, 2.0) else -1.0
	var sx = Rig.camera.position.x + c.get("sourceLongitudinalMeters") * Cfg.CAMP_M
	var sy = l.get("lowerY") + 4.0 * Cfg.CAMP_M
	var sz = side * (l.get("deckHalf") + c.get("sourceLateralMeters") * Cfg.CAMP_M)
	var dx = Rig.camera.position.x - sx
	var dz = Rig.camera.position.z - sz
	var d = Kit.or_(Kit.hypot(dx, dz), 1.0)
	var g = t.get("mortarGravity")
	var land_y = road_height_at_x(Rig.camera.position.x) + 0.5
	var rise_cap = 0.5 * g * pow(t.get("mortarMaxSec") * 0.45, 2.0)
	var rise = minf(rise_cap, maxf(t.get("mortarApexMeters") * Cfg.CAMP_M, d * t.get("mortarApexRatio")))
	var apex_y = maxf(sy, land_y) + rise
	var t_up = sqrt(2.0 * (apex_y - sy) / g)
	var t_down = sqrt(2.0 * (apex_y - land_y) / g)
	var flight = t_up + t_down
	m.active = true
	mortar_shots += 1.0
	m.serial = mortar_shots
	m.vx = dx / flight
	m.vz = dz / flight
	m.vy = g * t_up
	m.g = g
	m.landY = land_y
	m.tLeft = flight
	m.life = t.get("mortarMaxSec")
	m.locked = false
	m.targetX = Rig.camera.position.x
	m.targetY = land_y - 0.5
	m.targetZ = Rig.camera.position.z
	m.shell.position = Vector3(sx, sy, sz)
	m.shell.visible = true
	m.marker.position = Vector3(m.get("targetX"), m.get("targetY") + 0.42, m.get("targetZ"))
	m.marker.visible = true
	m.lock.position = Vector3(m.get("targetX"), m.get("targetY") + 0.46, m.get("targetZ"))
	m.lock.visible = false
	m.marker.scale = Vector3.ONE * 1.0
	m.lock.scale = Vector3.ONE * 1.0
	Sfx.play_sfx(Sfx.sfx_tank_mortar, 0.68)
	Fx.spawn_ground_puff(sx, sz, Palette.PAL.concrete, 4.0, sy)
	return true


static func detonate_mortar(m):
	var c = mortar_cfg()
	var x = m.get("shell").position.x
	var z = m.get("shell").position.z
	Sfx.stop_loop_sfx(m.get("snd"))
	m.snd = null
	mortar_blast_origins.append({x = x, z = z, ttl = 0.25})
	Robots.queue_boom(x, m.get("landY") + 4.5, z, mortar_blast_radius(), true, c.get("playerDamage"), c.get("robotDamage"), Sfx.sfx_tank_blast)
	mortar_impacts += 1.0
	mortar_last_impact = {
		serial = m.get("serial"), x = x, y = m.get("landY"), z = z, targetX = m.get("targetX"),
		targetY = m.get("targetY"), targetZ = m.get("targetZ"), radius = mortar_blast_radius(),
		playerDamage = c.get("playerDamage"), robotDamage = c.get("robotDamage"), locked = m.get("locked"),
	}
	Rig.add_cam_shake(5.5)
	deactivate_mortar(m)


static func mortar_in_fire_zone(progress = progress_meters()):
	var c = mortar_cfg()
	return progress >= c.get("startMeter", NAN) and progress <= maxf(c.get("startMeter"), c.get("endMeter"))


static func update_mortars(dt):
	for i in range(mortar_blast_origins.size() - 1, -1, -1):
		mortar_blast_origins[i].ttl -= dt
		if mortar_blast_origins[i].get("ttl", NAN) <= 0.0:
			mortar_blast_origins.remove_at(i)
	var c = mortar_cfg()
	var mortar_phase = phase == "flyover" or phase == "tollApproach" or phase == "factorySiege"
	var in_fire_zone = mortar_in_fire_zone()
	if not mortar_armed and cine == null and mortar_phase and in_fire_zone:
		mortar_armed = true
		mortar_timer = c.get("intervalSec")
		queue_dialogue("mortarWarning")
		Dom.show_stage_msg("HOSTILE MORTAR FIRE - KEEP MOVING", 4200.0)
	if mortar_armed and cine == null and mortar_phase and in_fire_zone:
		mortar_timer -= dt
		while mortar_timer <= 0.0:
			launch_mortar()
			mortar_timer += c.get("intervalSec")
	elif mortar_armed and not in_fire_zone:
		mortar_timer = c.get("intervalSec")
	for m in mortar_pool:
		if not m.get("active"):
			continue
		m.tLeft -= dt
		m.life -= dt
		if not m.get("locked"):
			m.targetX = Rig.camera.position.x
			m.targetZ = Rig.camera.position.z
			m.targetY = road_height_at_x(m.get("targetX"))
			m.landY = m.get("targetY") + 0.5
			var remain = maxf(0.03, m.get("tLeft"))
			m.vx = (m.get("targetX") - m.get("shell").position.x) / remain
			m.vz = (m.get("targetZ") - m.get("shell").position.z) / remain
			if m.get("tLeft", NAN) <= c.get("lockSec", NAN):
				m.locked = true
				m.lock.visible = true
		m.marker.position = Vector3(m.get("targetX"), m.get("targetY") + 0.42, m.get("targetZ"))
		m.lock.position = Vector3(m.get("targetX"), m.get("targetY") + 0.46, m.get("targetZ"))
		var pulse = 1.0 + sin(stage_elapsed * 10.0 + m.get("serial")) * 0.08
		m.marker.scale = Vector3.ONE * pulse
		if m.get("locked"):
			m.lock.scale = Vector3.ONE * (1.0 + (1.0 - maxf(0.0, m.get("tLeft")) / maxf(0.01, c.get("lockSec"))) * 0.8)
		m.vy -= m.g * dt
		m.shell.position.x += m.get("vx") * dt
		m.shell.position.y += m.get("vy") * dt
		m.shell.position.z += m.get("vz") * dt
		mortar_velocity = Vector3(m.get("vx"), m.get("vy"), m.get("vz"))
		if mortar_velocity.length() > 0.001:
			mortar_velocity = mortar_velocity.normalized()
			m.shell.quaternion = Quaternion(MORTAR_UP, mortar_velocity)
		if m.get("tLeft", NAN) <= c.get("incomingSec", NAN) and not m.get("snd"):
			m.snd = Sfx.play_sfx(Sfx.sfx_tank_incoming, 0.62)
		if m.get("vy", NAN) < 0.0 and m.get("shell").position.y <= m.get("landY", NAN) or m.get("life", NAN) <= 0.0:
			detonate_mortar(m)


static func reset_stage():
	Occlusion.reset_stage_occluders(S7_OCC)
	phase = "opening"
	complete = false
	toll_sighted = false
	landmark_seen = toll_sighted
	stage_elapsed = 0.0
	barrier_broken = false
	exhaust_cursor = 0.0
	mortar_armed = false
	mortar_timer = mortar_cfg().get("intervalSec")
	mortar_cursor = 0.0
	mortar_impacts = mortar_cursor
	mortar_shots = mortar_impacts
	mortar_last_impact = null
	clear_mortars()
	machine_births.clear()
	reset_dialogue()
	stop_vehicle_loop()
	if cine != null:
		cleanup_cine(0.0)
	if Avatar.avatar_group:
		Avatar.avatar_group.visible = true
	Avatar.set_avatar_radio_pose(false)
	Dom.set_cine_bars(false)
	Dom.set_cine_fade(0.0, 0.0)
	set_markers([])
	if Kit.g(Kit.g(toll_barrier, "user_data"), "arm"):
		toll_barrier.user_data.arm.rotation.x = 0.0
	if tactical_vehicle != null:
		tactical_vehicle.group.position = Vector3(vehicle_object.x, vehicle_object.y, vehicle_object.z)
		tactical_vehicle.group.rotation.y = PI
		TacticalVehicle.reset_tactical_vehicle_visual(tactical_vehicle)
	for e in exhaust_pool:
		e.visible = false
	for s in spark_pool:
		s.visible = false
	var c = machine_config()
	for m in spawn_machines:
		m.hp = SpawnRig.spawn_machine_hp()
		m.alive = true
		m.active = false
		m.hitT = 0.0
		m.clock = 0.0
		m.nextBatch = c.get("firstBatchSec")
		m.birthCooldown = 0.0
		m.pending = 0.0
		m.batches = 0.0
		m.spawned = 0.0
		m.rig.group.visible = true
		SpawnRig.reset_spawn_machine(m.get("rig"), false)


static var _cam_px := NAN


static func gameplay_camera_offset():
	var px: float = Rig.camera.position.x
	if px == _cam_px:
		return gameplay_cam
	_cam_px = px
	var l = ensure_layout()
	var k := clampf(1.0 - absf(progress_meters(px) - l.F.landmarkMeter) / 110.0, 0.0, 1.0)
	k = k * k * (3.0 - 2.0 * k)
	gameplay_cam.x = PLAY_CAM.x + (LANDMARK_CAM.x - PLAY_CAM.x) * k
	gameplay_cam.y = PLAY_CAM.y + (LANDMARK_CAM.y - PLAY_CAM.y) * k
	gameplay_cam.z = PLAY_CAM.z + (LANDMARK_CAM.z - PLAY_CAM.z) * k
	return gameplay_cam


static func stage7_robot_in_view(robot_or_x = null, z_arg = 0.0, y_arg = 0.0):
	return Rig.robot_in_view(robot_or_x, z_arg, y_arg, gameplay_camera_offset())


static func sync_robot_to_road(z):
	var m: Node3D = z.mesh
	var p := m.position
	var was = z.get("_road")
	if was != null and was.x == p.x and was.y == p.y and z.baseY == was.z and z.groundY == was.z:
		return
	var road_y = road_height_at_x(p.x)
	z.baseY = road_y
	z.groundY = road_y
	if m.position.y != road_y and not z.get("machineBirth"):
		m.position.y = road_y
	z._road = null if z.get("machineBirth") else Vector3(p.x, m.position.y, road_y)


func id():
	return "campaign-7"


func lights_key():
	return "campaign-7"


func enter(_a0 = null):
	SaveGame.save_campaign_stage(7.0)
	ensure_world()
	for i in range(St.robots.size() - 1, -1, -1):
		Robots.dispose_robot(St.robots[i])
		Rig.scene.remove(St.robots[i].get("mesh"))
		St.robots.remove_at(i)
	Crates.reset_crates()
	Barrels.reset_barrels()
	reset_stage()
	for name_ in Cfg.data.campaign.stage7.encounters:
		var counts = Cfg.data.campaign.stage7.encounters[name_]
		spawn_encounter(name_, counts, false)
	place_common_items()
	Lighting.apply_light_preset(Rig.scene, "night")
	Cityscape.enter_city_env(Kit.merge([NIGHT_ENV, {
		fogNear = Lighting.LIGHT_PRESETS.get("night").get("fogNear"),
		fogFar = Lighting.LIGHT_PRESETS.get("night").get("fogFar"),
	}]))
	Rig.camera.position = Vector3(S7_START.x, S7_START.y + Cfg.data.player.eyeHeight, S7_START.z)
	Rig.camera.quaternion = Quaternion(0.0, 0.7071, 0.0, 0.7071)
	St.player.vy = 0.0
	St.player.onGround = true
	start_opening()
	Hud.update_ui()


func exit():
	reset_dialogue()
	if cine != null:
		cleanup_cine(0.0)
	stop_vehicle_loop()
	clear_mortars()
	Avatar.set_avatar_radio_pose(false)
	if Avatar.avatar_group:
		Avatar.avatar_group.visible = true


func restart_scene():
	return SceneMan.stage_scene_for(1.0)


func cheat_skip_to_stage(n = null):
	return Transition.campaign_jump_to_stage(n)


func award_kill(_a0 = null):
	return CampCommon.campaign_award_kill(_a0)


func update_mode(dt = null, _a1 = null):
	var l = ensure_layout()
	stage_elapsed += dt
	update_dialogue(dt)
	update_cine(dt)
	Occlusion.update_stage_occluders(S7_OCC, dt)
	update_fx(dt)
	update_mortars(dt)
	update_spawn_factories(dt)
	if cine == null and tactical_vehicle != null:
		TacticalVehicle.update_tactical_vehicle_visual(tactical_vehicle, dt, {doorOpen = 0.0, engineOn = false, speed = 0.0})
	for m in markers.values():
		if m.visible:
			var s = 1.0 + sin(stage_elapsed * 3.4) * 0.08
			m.scale = Vector3.ONE * s
	if cine != null or complete:
		Hud.update_ui()
		return
	var progress = progress_meters()
	if phase == "flyover":
		if not landmark_seen and absf(progress - l.get("F").get("landmarkMeter")) <= Cfg.data.campaign.stage7.landmarkBeatRangeMeters:
			landmark_seen = true
			queue_dialogue("landmarkCommand")
			queue_dialogue("landmarkGibran")
			set_markers([])
			Dom.show_stage_msg("PASUPATI CABLE TOWER - METER 700", 3600.0)
		if progress >= l.get("lengthMeters") - l.get("F").get("tollSightBeforeMeters"):
			phase = "tollApproach"
			toll_sighted = true
			queue_dialogue("tollSight")
			set_markers(["toll"])
			Dom.show_stage_msg("PASTEUR TOLL GATE LOCATED", 3600.0)
	if phase == "tollApproach" and progress >= l.get("lengthMeters") - l.get("F").get("tollTriggerBeforeMeters"):
		start_factory_siege()
	elif phase == "vehicleReveal" and Kit.hypot(Rig.camera.position.x - S7_VEHICLE.x, Rig.camera.position.z - S7_VEHICLE.z) < Cfg.data.campaign.stage7.vehicleRange:
		start_outro()
	Hud.update_ui()


func player_collide(pos = null, old_x = null, old_z = null, feet_y = null):
	Coll.slide_walk(stage7_walk, pos, old_x, old_z, St.player.get("radius"))
	resolve(pos, St.player.get("radius"), feet_y)
	Crates.resolve_crate_block(pos, St.player.get("radius"))
	Barrels.resolve_barrel_block(pos, St.player.get("radius"))
	Coll.slide_walk(stage7_walk, pos, old_x, old_z, St.player.get("radius"))
	if St.player.get("onGround"):
		pos.y = road_height_at_x(pos.x) + Cfg.data.player.eyeHeight
		St.player.vy = 0.0


func ground_height(x = null, _a1 = null, _a2 = null):
	return road_height_at_x(x)


func cam_offset():
	return cine_cam if cine != null else gameplay_camera_offset()


func bullet_blocked(b = null):
	return machine_bullet_hit(b) or stage7_seg_hits_wall(b.get("px"), b.get("pz"), b.get("mesh").position.x, b.get("mesh").position.z, b.get("mesh").position.y)


func blast_blocked(x0 = null, z0 = null, x1 = null, z1 = null, y = 0.0):
	if y == null:
		y = 0.0
	return not mortar_blast_origin(x0, z0) and stage7_seg_hits_wall(x0, z0, x1, z1, y)


func grenade_collide(g = null, old_x = null, old_z = null):
	if not stage7_walk(g.get("mesh").position.x, g.get("mesh").position.z, 2.0):
		g.mesh.position.x = old_x
		g.mesh.position.z = old_z
		g.vx = -g.get("vx") * 0.4
		g.vz = -g.get("vz") * 0.4
	var _p1 := V3.of(g.mesh.position)
	resolve(_p1, 2.0, 0.0)
	g.mesh.position = _p1.v()


var _ai_cfg: Dictionary = {}
var _clamp_cfg: Dictionary = {}


static func _s7_los(x0 = null, z0 = null, x1 = null, z1 = null):
	return not stage7_seg_hits_wall(x0, z0, x1, z1, 8.0)


func robot_ai(z = null, dt = null, step_ = null):
	if z.get("machineBirth"):
		z.state = "idle"
		z.moving = false
		z.aiming = false
		return {}
	if z.state != "idle" or z.get("_road") == null:
		sync_robot_to_road(z)
	if phase == "opening":
		z.state = "idle"
		z.moving = false
		z.aiming = false
		return {}
	if _ai_cfg.is_empty() or _ai_cfg.get("nav") != nav_grid:
		_ai_cfg = {walkable = stage7_walk, resolve = resolve, nav = nav_grid, activate = stage7_robot_in_view, los = _s7_los}
	var result = CampCommon.campaign_robot_ai(z, dt, step_, _ai_cfg)
	if z.state != "idle":
		sync_robot_to_road(z)
	return result


func clamp_robot(z = null, old_x = null, old_z = null):
	if _clamp_cfg.is_empty():
		_clamp_cfg = {walkable = stage7_walk, resolve = resolve}
	CampCommon.campaign_clamp_robot(z, old_x, old_z, _clamp_cfg)
	sync_robot_to_road(z)


func clamp_drop_pos(x = null, z = null):
	if stage7_walk(x, z, 2.0) and not blocked_at(x, z, 2.0):
		return [x, z, road_height_at_x(x)]
	var p = clear_point_at(progress_meters(x), 3.0, 2.0)
	return [p.x, p.z, p.y]


func hud_status():
	if phase == "opening":
		return "Move out along the flyover"
	if phase == "flyover":
		return "Cross the flyover to Pasteur"
	if phase == "tollApproach":
		return "Reach the toll gate"
	if phase == "factorySiege":
		return "Destroy the robot factories"
	if phase == "vehicleReveal":
		return "Inspect the armored vehicle"
	if phase == "outro":
		return "Confirm the route to Kertajati"
	return "Prepare for the route to Kertajati"


func radar_landmarks(plot = null):
	var mark = func(p, color = "#ffb03b"): return plot.call(p.x - Rig.camera.position.x, p.z - Rig.camera.position.z, color, 5.0, true)
	if phase == "flyover" and not landmark_seen:
		mark.call(S7_LANDMARK)
	elif phase == "tollApproach":
		mark.call(S7_TOLL)
	elif phase == "factorySiege":
		for m in spawn_machines:
			if m.get("alive"):
				mark.call(m, "#ff7b3b")
			elif phase == "vehicleReveal":
				mark.call(S7_VEHICLE)
