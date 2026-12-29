extends RefCounted

# port dari src/scenes/campaign/stages/stage9/world.js

const Barrels = preload("res://src/game/rules/entities/barrels.gd")
const Barricade = preload("res://src/game/rules/scenes/campaign/utility/barricade.gd")
const Batch = preload("res://src/game/engine/batch.gd")
const CampCommon = preload("res://src/game/rules/scenes/campaign/utility/camp_common.gd")
const Cfg = preload("res://src/game/engine/cfg.gd")
const Coll = preload("res://src/game/engine/coll.gd")
const Doors = preload("res://src/game/rules/scenes/campaign/utility/doors.gd")
const FuturisticSUV = preload("res://src/game/engine/futuristic_suv.gd")
const FuturisticSedan = preload("res://src/game/engine/futuristic_sedan.gd")
const Geo = preload("res://src/game/engine/geo.gd")
const Grp = preload("res://src/game/engine/grp.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Lamp = preload("res://src/game/engine/lamp.gd")
const Lighting = preload("res://src/game/engine/lighting.gd")
const Msh = preload("res://src/game/engine/msh.gd")
const Mtl = preload("res://src/game/engine/mtl.gd")
const Nav = preload("res://src/game/engine/nav.gd")
const Occlusion = preload("res://src/game/engine/occlusion.gd")
const Palette = preload("res://src/game/engine/palette_.gd")
const Rig = preload("res://src/game/engine/rig.gd")
const Stage7RoadVehicles = preload("res://src/game/rules/scenes/campaign/stages/stage7/stage7_road_vehicles.gd")
const Stage9Aircraft = preload("res://src/game/rules/scenes/campaign/stages/stage9/stage9_aircraft.gd")
const Tex = preload("res://src/game/engine/tex.gd")
const Turbofan = preload("res://src/game/rules/scenes/campaign/utility/turbofan.gd")
const WorldReg = preload("res://src/game/engine/world_reg.gd")

const S9_ORIGIN := {x = 0.0, z = 0.0}
const S9_INTERIOR_ORIGIN := {x = 12000.0, z = 0.0}
const S9_FRONT_SAFE_METERS := 20.0
const S9_FRONT_SAFE_UNITS := S9_FRONT_SAFE_METERS * Cfg.CAMP_M
const S9_FRONT_ROAD_START_X := 4840.0 - S9_FRONT_SAFE_UNITS
const S9_START := {x = 4930.0 - S9_FRONT_SAFE_UNITS, z = 160.0}
const S9_FRONT_REVEAL_BUFFER_METERS := 15.0
const S9_FRONT_REVEAL_BUFFER_UNITS := S9_FRONT_REVEAL_BUFFER_METERS * Cfg.CAMP_M
const S9_FRONT_CHECKPOINT := {x = 5650.0, z = 160.0}
const S9_BUILDING_ENTRY := {x = 6500.0, z = 160.0}
const S9_BUILDING_START := {x = 12285.0, z = 245.0}
const S9_BUILDING_EXIT := {x = 11700.0, z = -275.0}
const S9_RUNWAY_START := {x = -875.0, z = 180.0}
const S9_RUNWAY_CHECKPOINT := {x = 55.0, z = 55.0}
const S9_AIRCRAFT := {x = 700.0, z = -220.0}
const S9_PUMP := {x = 820.0, z = -160.0}
const S9_PUMP_HALF_DEPTH_M := 2.4
const S9_RUNWAY_STRIP := {x0 = -850.0, x1 = 870.0, z = -220.0, halfWidth = 85.0}
const S9_TAKEOFF_ROTATE_MARGIN := 140.0
const S9_CONTROL_TOWER := {x = 260.0, z = 452.0}
const S9_CARGO_HANGAR := {x = 620.0, z = 250.0}
const S9_BOUNDS := {x0 = -900.0, x1 = 930.0, z0 = -610.0, z1 = 610.0}
const S9_FRONT_BOUNDS := {x0 = 4800.0 - S9_FRONT_SAFE_UNITS, x1 = 6650.0, z0 = -360.0, z1 = 520.0}
const S9_INTERIOR_BOUNDS := {x0 = 11650.0, x1 = 12350.0, z0 = -560.0, z1 = 560.0}
const S9_FRONT_PARKING_LOTS := {
	left = {x0 = 5675.0, x1 = 6325.0, z0 = -295.0, z1 = -115.0},
	right = {x0 = 5675.0, x1 = 6325.0, z0 = 335.0, z1 = 490.0},
}
const S9_PARK_CANOPY_CLEAR := 21.0
const S9_FRONT_PARKING_COURTS := [{divider = -210.0, lot = "left"}, {divider = 420.0, lot = "right"}]
const S9_INTERIOR_CELL := 20.0
const S9_INTERIOR_GRID := {cols = 33.0, rows = 54.0, x0 = -330.0, z1 = 540.0}
const S9_INTERIOR_WAVE2_TRIGGER_CELL := [15.0, 3.0]
const S9_INTERIOR_BREACHES := [{col = 11.0, r0 = 2.0, r1 = 3.0}, {col = 16.0, r0 = 2.0, r1 = 3.0}, {col = 20.0, r0 = 2.0, r1 = 3.0}]
const S9_INTERIOR_OBSTACLE_RUNS := [
	{c0 = 12.0, c1 = 20.0, r0 = 9.0, r1 = 9.0}, {c0 = 20.0, c1 = 20.0, r0 = 10.0, r1 = 14.0},
	{c0 = 21.0, c1 = 21.0, r0 = 23.0, r1 = 25.0}, {c0 = 21.0, c1 = 21.0, r0 = 35.0, r1 = 45.0},
]
const S9_INTERIOR_BAGGAGE_LOOT := {c0 = 22.0, c1 = 31.0, r0 = 40.0, r1 = 52.0}
const S9_SEAT_XS := [-285.0, -225.0, -165.0, -105.0]
const S9_SEAT_ZS := [300.0, 235.0, 170.0, 105.0, 40.0, -25.0, -90.0, -155.0, -220.0, -285.0]
const S9_OCC := "campaign-9-runway"
const S9_FRONT_KEY := "campaign-9"
const S9_INTERIOR_KEY := "campaign-9-interior"
const S9_RUNWAY_KEY := "campaign-9-runway"
const S9_EXTERIOR_ENV := {background = 0x263222, fogColor = 0x263222, fogNear = 260.0, fogFar = 1800.0}
const S9_INTERIOR_ENV := {background = 0x000000, fogColor = 0x000000, fogNear = 260.0, fogFar = 1800.0}
const S9_STAND_XS := [-760.0, -570.0, -380.0, -190.0, 0.0]
const S9_STAND_Z := 180.0
const S9_AIRLINER_SWEEP := 0.34
const S9_BRIDGE_CAB_Z := 224.0
const S9_BRIDGE_ROT_Z := 402.0
const S9_PIER_Z := 434.0
const INTERIOR_REACH_STEP := 10.0
const S9_BAGGAGE_KEEPOUT := 46.0

static var S9_FRONT_SAFE_END = null
static var S9_PUMP_STAND = null
static var S9_TAKEOFF = null
static var S9_PARK_CAR_HALF_LEN = null
static var S9_PARK_ROW_OFFSET = null
static var S9_PARK_WHEEL_STOP_OFFSET = null
static var S9_INTERIOR_CHECKPOINT = null
static var S9_SEAT_AISLE_XS = null
static var S9_SEAT_AISLE_ZS = null
static var built = null
static var stage_root = null
static var world_root = null
static var front_root = null
static var interior_root = null
static var transport = null
static var nav_grid = null
static var front_nav_grid = null
static var interior_nav_grid = null
static var active_chapter = null
static var static_batch = null
static var blockers = null
static var front_blockers = null
static var interior_blockers = null
static var stage_lights = null
static var markers = null
static var semantic = null
static var front_parking_records = null
static var front_canopy_records = null
static var front_planter_records = null
static var front_boundary_runs = null
static var interior_obstacle_records = null
static var interior_breach_records = null
static var interior_layout_records = null
static var runway_layout_records = null
static var fuel_pump = null
static var barrel_candidates = null
static var S9_AIRLINER_SPAN = null
static var S9_AIRLINER_LEN = null
static var S9_BRIDGE_OFFSET = null
static var front_scatter_memo = null
static var interior_reach_set = null


static func _boot():
	S9_FRONT_SAFE_END = {x = S9_START.x + S9_FRONT_SAFE_UNITS, z = S9_START.z}
	S9_PUMP_STAND = {x = S9_PUMP.x, z = S9_PUMP.z - (S9_PUMP_HALF_DEPTH_M * Cfg.CAMP_M + CampCommon.STAND_MARKER_SIZE * 0.5 + 3.0)}
	S9_TAKEOFF = {
		yaw = PI, rotateX = S9_RUNWAY_STRIP.get("x0") + S9_TAKEOFF_ROTATE_MARGIN,
		groundRun = S9_AIRCRAFT.x - (S9_RUNWAY_STRIP.get("x0") + S9_TAKEOFF_ROTATE_MARGIN),
		climbRun = 1000.0, climbHeight = 220.0,
	}
	S9_PARK_CAR_HALF_LEN = Kit.len_of(Stage7RoadVehicles.STAGE7_ROAD_VEHICLE_SPECS.get("sedan")) * Cfg.CAMP_M * 0.5
	S9_PARK_ROW_OFFSET = S9_PARK_CAR_HALF_LEN + 28.2
	S9_PARK_WHEEL_STOP_OFFSET = S9_PARK_CAR_HALF_LEN + 1.8
	S9_INTERIOR_CHECKPOINT = s9_interior_cell_pos.callv(Kit.list(S9_INTERIOR_WAVE2_TRIGGER_CELL))
	S9_SEAT_AISLE_XS = [S9_SEAT_XS[0] - 20.0] + Kit.map_i(Kit.slice(S9_SEAT_XS, 1.0), func(dx, i): return (dx + S9_SEAT_XS[i]) * 0.5) + [S9_SEAT_XS[S9_SEAT_XS.size() - 1] + 30.0]
	S9_SEAT_AISLE_ZS = Kit.map_i(Kit.slice(S9_SEAT_ZS, 1.0), func(z, i): return (z + S9_SEAT_ZS[i]) * 0.5)
	built = false
	stage_root = null
	world_root = null
	front_root = null
	interior_root = null
	transport = null
	nav_grid = null
	front_nav_grid = null
	interior_nav_grid = null
	active_chapter = "front"
	static_batch = []
	blockers = []
	front_blockers = []
	interior_blockers = []
	stage_lights = []
	markers = {}
	semantic = {}
	front_parking_records = []
	front_canopy_records = []
	front_planter_records = []
	front_boundary_runs = []
	interior_obstacle_records = []
	interior_breach_records = []
	interior_layout_records = {
		zones = [], amenityRows = {north = [], south = []}, checkinCounters = 0.0, securityLanes = 0.0,
		seatBanks = 0.0, selfCheckKiosks = 0.0, baggageBelts = 0.0, toiletCubicles = 0.0, toiletBasins = 0.0,
		toiletUrinals = 0.0, toiletDoors = [], fixtures = {}, shopAisles = [],
	}
	runway_layout_records = {
		zones = [], parkedAircraft = 0.0, jetBridges = 0.0, taxiwayConnectors = 0.0, fireStations = 0.0,
		groundSpan = null, drawnMeters = {}, markings = 0.0, engines = null,
	}
	fuel_pump = null
	barrel_candidates = [
		[-700.0, 120.0], [-610.0, 45.0], [-470.0, 115.0], [-320.0, 45.0], [-170.0, 65.0], [-30.0, 45.0],
		[110.0, 80.0], [250.0, 45.0], [390.0, 75.0], [500.0, 45.0], [610.0, 70.0], [700.0, 45.0],
		[720.0, -95.0], [820.0, -220.0],
	]
	S9_AIRLINER_SPAN = am(25.0)
	S9_AIRLINER_LEN = am(22.0)
	S9_BRIDGE_OFFSET = am(3.6)
	front_scatter_memo = null
	interior_reach_set = null


static func s9_interior_cell_pos(c, r):
	return {
		x = S9_INTERIOR_ORIGIN.x + S9_INTERIOR_GRID.get("x0") + (c + 0.5) * S9_INTERIOR_CELL,
		z = S9_INTERIOR_GRID.get("z1") - (r + 0.5) * S9_INTERIOR_CELL,
	}


static func seat_skipped(dx, z):
	return Kit.same(dx, S9_SEAT_XS[0]) and z <= -220.0


static func ihash(n):
	var h = Kit.imul(Kit.i32(n), 374761393.0) + 668265263.0
	h = Kit.imul(Kit.bxor(h, Kit.ushr(h, 13.0)), 1274126177.0)
	return Kit.u32(Kit.bxor(h, Kit.ushr(h, 16.0))) / 4294967296.0


static func fixture(kind, amount = 1.0):
	var f = interior_layout_records.get("fixtures")
	f[kind] = Kit.or_(Kit.at(f, kind), 0.0) + amount


static func drawn_m(kind, meters):
	runway_layout_records.drawnMeters[kind] = maxf(Kit.or_(Kit.at(runway_layout_records.get("drawnMeters"), kind), 0.0), Kit.to_num(Kit.fixed(meters, 2)))


static func count(kind, amount = 1.0):
	if amount == null:
		amount = 1.0
	semantic[kind] = Kit.or_(Kit.at(semantic, kind), 0.0) + amount


static func material(color, roughness = 0.76, metalness = 0.08, extra = null):
	return Mtl.standard(Kit.merge([{color = color, roughness = roughness, metalness = metalness}, Kit.or_(extra, {})]))


static func box(parent, mat, sx, sy, sz, x, y, z, shadow = true):
	var m = Msh.new(Geo.box(sx, sy, sz), mat)
	m.position = Vector3(x, y, z)
	m.cast_shadow = Kit.truthy(shadow)
	m.receive_shadow = true
	parent.add(m)
	return m


static func cylinder(parent, mat, radius, height, x, y, z, radial = 10.0, axis = "y"):
	var m = Msh.new(Geo.cylinder(radius, radius, height, radial), mat)
	m.position = Vector3(x, y, z)
	if axis == "x":
		m.rotation.z = PI * 0.5
	if axis == "z":
		m.rotation.x = PI * 0.5
	m.cast_shadow = true
	m.receive_shadow = true
	parent.add(m)
	return m


static func add_blocker(x, z, hx, hz, top, yaw = 0.0, kind = "solid", bullet = true):
	var c = cos(yaw)
	var s = sin(yaw)
	var b = {
		x = x, z = z, hx = hx, hz = hz, top = top, kind = kind, bullet = bullet, active = true, axx = c,
		axz = s, azx = -s, azz = c, rad = Kit.hypot(hx, hz), standable = false,
	}
	blockers.append(b)
	return b


static func add_chapter_blocker(list, x, z, hx, hz, top, yaw = 0.0, kind = "solid", bullet = true):
	if yaw == null:
		yaw = 0.0
	if kind == null:
		kind = "solid"
	var c = cos(yaw)
	var s = sin(yaw)
	var b = {
		x = x, z = z, hx = hx, hz = hz, top = top, kind = kind, bullet = bullet, active = true, axx = c,
		axz = s, azx = -s, azz = c, rad = Kit.hypot(hx, hz), standable = false,
	}
	list.append(b)
	return b


static func point_in_blocker(x: float, z: float, r: float, b: Dictionary) -> bool:
	if not b.get("active"):
		return false
	var dx: float = x - b.x
	var dz: float = z - b.z
	return absf(dx * b.axx + dz * b.axz) <= b.hx + r and absf(dx * b.azx + dz * b.azz) <= b.hz + r


static func segment_hits_blocker(x0, z0, x1, z1, b):
	return Coll.seg_hits_box(x0, z0, x1, z1, b)


static func build_field(parent, m, x, z, sx, sz, crop):
	box(parent, m.get("fieldGreen") if crop else m.get("fieldSoil"), sx, 0.45, sz, x, -0.32, z, false)
	var rows = maxf(3.0, floorf(sz / 14.0))
	for i in Kit.count(rows):
		var rz = z - sz * 0.5 + (i + 0.5) * sz / rows
		box(parent, m.get("crop") if crop else m.get("earthRidge"), sx - 8.0, 0.22, 1.35, x, 0.05, rz, false)
	count("cropField" if crop else "fallowField")


static func build_tree(parent, m, x, z, scale_ = 1.0, solo = false):
	var o = Tex.tree_model("tree" if solo else "far", x + z, solo)
	o.position = Vector3(x, 0.0, z)
	o.scale = Vector3.ONE * (scale_ * 0.62)
	o.rotation.y = x * 0.37
	parent.add(o)
	count("windbreakTree")


static func am(meters):
	return meters * Cfg.CAMP_M


static func build_airside_tree(parent, m, x, z, seed = 0.0):
	var h = am(6.4 + fmod(seed, 3.0) * 0.9)
	var r = am(2.3 + fmod(seed, 4.0) * 0.3)
	var o = Tex.tree_model("far", seed)
	o.position = Vector3(x, 0.0, z)
	o.scale = Vector3.ONE * ((h + r * 1.2) / 27.0)
	o.rotation.y = seed
	parent.add(o)
	count("windbreakTree")


static func build_tower(parent, m):
	var x = S9_CONTROL_TOWER.x
	var z = S9_CONTROL_TOWER.z
	var base_w = am(30.0)
	var base_d = am(18.0)
	var base_h = am(6.0)
	var shaft_w = am(9.0)
	var cab_y = base_h + am(22.0)
	var cab_w = am(13.0)
	var cab_h = am(4.2)
	box(parent, m.get("concrete"), base_w, base_h, base_d, x, base_h * 0.5, z)
	box(parent, m.get("roof"), base_w + am(0.8), am(0.6), base_d + am(0.8), x, base_h + am(0.3), z)
	var i = -5.0
	while i <= 5.0:
		box(parent, m.get("frame"), am(0.4), base_h, am(0.4), x + i * base_w / 11.0, base_h * 0.5, z - base_d * 0.5 - am(0.25), false)
		i += 1.0
	box(parent, m.get("glass"), base_w - am(6.0), am(1.7), am(0.35), x, base_h * 0.62, z - base_d * 0.5 - am(0.45), false)
	box(parent, m.get("panel"), am(2.6), am(2.6), am(0.5), x - base_w * 0.32, am(1.3), z - base_d * 0.5 - am(0.5))
	var shaft_h = cab_y - base_h
	var shaft_mid_y = (cab_y + base_h) * 0.5
	box(parent, m.get("concrete"), shaft_w, shaft_h, shaft_w, x, shaft_mid_y, z)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			box(parent, m.get("panel"), am(0.95), shaft_h, am(0.95), x + sx * shaft_w * 0.5, shaft_mid_y, z + sz * shaft_w * 0.5)
	for sz in [-1.0, 1.0]:
		box(parent, m.get("glass"), am(1.2), shaft_h * 0.84, am(0.3), x, shaft_mid_y, z + sz * (shaft_w * 0.5 + am(0.2)), false)
	var y = base_h + am(4.0)
	while y < cab_y - am(2.0):
		box(parent, m.get("frame"), shaft_w + am(0.7), am(0.28), shaft_w + am(0.7), x, y, z, false)
		y += am(4.0)
	box(parent, m.get("panel"), cab_w + am(1.6), am(0.8), cab_w + am(1.6), x, cab_y, z)
	for s in [-1.0, 1.0]:
		var pz = box(parent, m.get("glass"), cab_w, cab_h, am(0.3), x, cab_y + cab_h * 0.55, z + s * cab_w * 0.52, false)
		pz.rotation.x = -s * 0.26
		var px = box(parent, m.get("glass"), am(0.3), cab_h, cab_w, x + s * cab_w * 0.52, cab_y + cab_h * 0.55, z, false)
		px.rotation.z = s * 0.26
		box(parent, m.get("frame"), cab_w + am(3.2), am(0.22), am(0.22), x, cab_y - am(1.1), z + s * (cab_w * 0.5 + am(1.5)), false)
		box(parent, m.get("frame"), am(0.22), am(0.22), cab_w + am(3.2), x + s * (cab_w * 0.5 + am(1.5)), cab_y - am(1.1), z, false)
	box(parent, m.get("roof"), cab_w + am(3.0), am(0.9), cab_w + am(3.0), x, cab_y + cab_h + am(0.6), z)
	var top_y = cab_y + cab_h + am(1.1)
	box(parent, m.get("panel"), am(4.0), am(1.2), am(4.0), x, top_y + am(0.6), z)
	cylinder(parent, m.get("frame"), am(0.26), am(5.0), x, top_y + am(3.5), z, 8.0)
	var radar = box(parent, m.get("white"), am(4.6), am(0.5), am(1.1), x, top_y + am(6.0), z)
	radar.rotation.y = 0.45
	for s in [-1.0, 1.0]:
		cylinder(parent, m.get("steel"), am(0.1), am(3.6), x + s * am(1.7), top_y + am(2.6), z + s * am(1.5), 6.0)
	box(parent, m.get("hazard"), am(0.5), am(0.5), am(0.5), x, top_y + am(6.7), z, false)
	drawn_m("control-tower", (top_y + am(6.9)) / Cfg.CAMP_M)
	add_blocker(x, z, base_w * 0.5, base_d * 0.5, base_h, 0.0, "control-tower")
	count("controlTower")


static func build_hangar(parent, m):
	var x = S9_CARGO_HANGAR.x
	var z = S9_CARGO_HANGAR.z
	var half_w = am(20.7)
	var half_d = am(12.2)
	var wall_h = am(14.0)
	var ridge = am(16.4)
	for s in [-1.0, 1.0]:
		box(parent, m.get("panel"), am(0.7), wall_h, half_d * 2.0, x + s * half_w, wall_h * 0.5, z)
		var pz = -half_d + am(2.0)
		while pz <= half_d - am(2.0):
			box(parent, m.get("frame"), am(0.9), wall_h, am(0.35), x + s * (half_w + am(0.45)), wall_h * 0.5, z + pz, false)
			pz += am(3.0)
	box(parent, m.get("panel"), half_w * 2.0, wall_h, am(0.7), x, wall_h * 0.5, z + half_d)
	var px = -half_w + am(3.0)
	while px <= half_w - am(3.0):
		box(parent, m.get("frame"), am(0.35), wall_h, am(0.9), x + px, wall_h * 0.5, z + half_d + am(0.45), false)
		px += am(3.4)
	for bay in [-1.0, 0.0, 1.0]:
		var bx = x + bay * half_w * (2.0 / 3.0)
		var roof = box(parent, m.get("roof"), half_w * 0.68, am(1.1), half_d * 2.0 + am(1.4), bx, ridge - am(0.6), z)
		roof.rotation.z = -bay * 0.05
		box(parent, m.get("steel"), half_w * 0.58, am(0.35), half_d * 2.0, bx, ridge + am(0.15), z, false)
	var pz = -half_d + am(1.5)
	while pz <= half_d:
		box(parent, m.get("frame"), half_w * 2.0, am(0.5), am(0.5), x, wall_h + am(0.4), z + pz)
		for px2 in [-half_w * 0.66, 0.0, half_w * 0.66]:
			box(parent, m.get("frame"), am(0.45), wall_h * 0.32, am(0.45), x + px2, wall_h * 0.84, z + pz, false)
		pz += am(4.0)
	box(parent, m.get("frame"), half_w * 2.0, am(0.7), am(1.2), x, wall_h + am(0.25), z - half_d + am(0.5))
	for s in [-1.0, 1.0]:
		box(parent, m.get("steel"), half_w * 0.3, wall_h - am(0.7), am(0.5), x + s * half_w * 0.84, wall_h * 0.5, z - half_d + am(0.5))
	box(parent, m.get("steel"), half_w * 2.0 + am(1.0), am(0.5), am(0.6), x, ridge - am(1.3), z - half_d - am(0.35), false)
	for s in [-1.0, 1.0]:
		cylinder(parent, m.get("steel"), am(0.19), wall_h, x + s * (half_w + am(0.55)), wall_h * 0.5, z - half_d + am(1.2), 6.0)
	box(parent, m.get("frame"), am(1.3), am(2.4), am(0.4), x - half_w + am(2.6), am(1.2), z - half_d - am(0.25))
	box(parent, m.get("steel"), half_w * 1.5, am(0.55), am(0.8), x, wall_h - am(1.4), z - am(2.0))
	box(parent, m.get("hazard"), am(3.0), am(0.8), am(1.1), x + half_w * 0.2, wall_h - am(2.1), z - am(2.0))
	var i = -6.0
	while i <= 6.0:
		box(parent, m.get("hazard"), am(2.4), 0.18, am(0.35), x + i * am(3.2), 0.16, z - half_d - am(1.7), false)
		i += 1.0
	drawn_m("maintenance-hangar", ridge / Cfg.CAMP_M)
	drawn_m("maintenance-hangar-span", half_w * 2.0 / Cfg.CAMP_M)
	add_blocker(x - half_w, z, am(0.6), half_d, wall_h, 0.0, "hangar-wall")
	add_blocker(x + half_w, z, am(0.6), half_d, wall_h, 0.0, "hangar-wall")
	add_blocker(x, z + half_d, half_w, am(0.6), wall_h, 0.0, "hangar-wall")
	count("maintenanceHangar")


static func build_parked_airliner(parent, m, x, z, variant = 0.0):
	Tex.ground_off()
	if variant == null:
		variant = 0.0
	var g = Grp.new()
	g.position = Vector3(x, 0.0, z)
	var body = m.get("panel") if Kit.band(variant, 1.0) else m.get("white")
	var r = am(1.45)
	var len_ = S9_AIRLINER_LEN
	var span = S9_AIRLINER_SPAN
	var deck = am(2.9)
	var wing_y = am(4.1)
	var fin_h = am(5.0)
	var sweep = S9_AIRLINER_SWEEP
	var tan_s = tan(sweep)
	var half = span * 0.5
	var z_root = am(0.6)
	cylinder(g, body, r, len_ * 0.72, 0.0, deck, len_ * 0.02, 16.0, "z")
	var nose = Msh.new(Geo.sphere(r, 14.0, 10.0), body)
	nose.position = Vector3(0.0, deck, len_ * 0.38)
	nose.scale.z = 1.7
	nose.cast_shadow = true
	g.add(nose)
	var radome = Msh.new(Geo.sphere(r * 0.55, 10.0, 8.0), m.get("frame"))
	radome.position = Vector3(0.0, deck - am(0.1), len_ * 0.49)
	radome.scale.z = 1.3
	g.add(radome)
	var tail = Msh.new(Geo.cone(r, len_ * 0.4, 14.0), body)
	tail.position = Vector3(0.0, deck + am(0.95), -len_ * 0.52)
	tail.rotation.x = -PI * 0.5
	tail.cast_shadow = true
	g.add(tail)
	box(g, body, am(4.8), am(1.3), am(3.8), 0.0, wing_y - am(0.55), z_root)
	for s in [-1.0, 1.0]:
		for _e1 in [[am(1.1), half * 0.58, am(2.7)], [half * 0.58, half - am(0.5), am(1.7)]]:
			var y0 = _e1[0]
			var y1 = _e1[1]
			var chord = _e1[2]
			var ym = (y0 + y1) * 0.5
			var span2 = (y1 - y0) / cos(sweep)
			var panel = box(g, body, span2, am(0.45), chord, s * ym, wing_y, z_root - tan_s * ym)
			panel.rotation.y = s * sweep
		var tip_y = half - am(0.35)
		var wl = box(g, m.get("hazard"), am(0.4), am(1.7), am(1.2), s * tip_y, wing_y + am(0.75), z_root - tan_s * tip_y)
		wl.rotation.z = -s * 0.2
		wl.rotation.y = s * sweep
	var nacelle_mats = {
		cowl = body, lip = m.get("steel"), duct = m.get("rubber"), hub = m.get("frame"),
		fan = m.get("steel"), nozzle = m.get("frame"),
	}
	var cowl_r = am(1.05)
	var nacelle = null
	for s in [-1.0, 1.0]:
		var ey = s * am(4.4)
		var ez = z_root - tan_s * am(4.4) + am(1.0)
		var nac_y = wing_y + am(1.3)
		box(g, body, am(1.6), am(1.7), am(3.2), ey, wing_y + am(0.6), ez)
		nacelle = Turbofan.build_turbofan(g, nacelle_mats, {x = ey, y = nac_y, z = ez, cowlRadius = cowl_r, length = am(3.8), blades = 11.0})
	cylinder(g, m.get("steel"), am(0.15), am(2.3), 0.0, am(1.15), len_ * 0.3, 8.0)
	for dz in [-am(0.32), am(0.32)]:
		cylinder(g, m.get("rubber"), am(0.42), am(0.28), 0.0, am(0.42), len_ * 0.3 + dz, 10.0, "z")
	for s in [-1.0, 1.0]:
		box(g, body, am(1.6), am(1.5), am(4.4), s * am(1.6), am(1.6), -len_ * 0.05)
		cylinder(g, m.get("steel"), am(0.16), am(2.0), s * am(1.6), am(1.0), -len_ * 0.06, 8.0)
		for dz in [-am(0.62), am(0.62)]:
			cylinder(g, m.get("rubber"), am(0.5), am(0.32), s * am(1.6), am(0.5), -len_ * 0.06 + dz, 10.0, "z")
	var fin_sweep = 0.44
	var fin_z = -len_ * 0.43
	var fin = box(g, body, am(0.6), fin_h, am(3.4), 0.0, deck + am(1.5) + fin_h * 0.5, fin_z)
	fin.rotation.x = -fin_sweep
	var fin_top_y = deck + am(1.5) + fin_h * 0.5 * (1.0 + cos(fin_sweep))
	var fin_top_z = fin_z - fin_h * 0.5 * sin(fin_sweep)
	box(g, m.get("hazard") if fmod(variant, 3.0) else m.get("tech"), am(0.66), fin_h * 0.42, am(1.6), 0.0, fin_top_y - fin_h * 0.28, fin_top_z + fin_h * 0.12, false)
	box(g, body, am(2.2), am(0.6), am(2.4), 0.0, fin_top_y, fin_top_z)
	var stab_sweep = 0.3
	var stab_half = am(4.3)
	for s in [-1.0, 1.0]:
		var stab = box(g, body, stab_half / cos(stab_sweep), am(0.4), am(1.9), s * stab_half * 0.5, fin_top_y, fin_top_z - tan(stab_sweep) * stab_half * 0.5)
		stab.rotation.y = s * stab_sweep
	for s in [-1.0, 1.0]:
		var pz = -len_ * 0.26
		while pz <= len_ * 0.3:
			box(g, m.get("glass"), am(0.06), am(0.5), am(0.36), s * r, deck + am(0.6), pz, false)
			pz += am(1.05)
		box(g, m.get("frame"), am(0.07), am(1.7), am(0.8), s * r, deck + am(0.1), len_ * 0.27, false)
		box(g, m.get("hazard"), am(0.07), am(0.24), len_ * 0.6, s * r, deck - am(0.3), 0.0, false)
	box(g, m.get("frame"), am(0.07), am(1.3), am(1.7), r, deck - am(0.15), -len_ * 0.18, false)
	runway_layout_records.engines = {
		type = "ducted-turbofan", perAircraft = 2.0,
		cowlRadiusM = Kit.to_num(Kit.fixed(nacelle.get("cowlRadius") / Cfg.CAMP_M, 3)),
		fanRadiusM = Kit.to_num(Kit.fixed(nacelle.get("fanRadius") / Cfg.CAMP_M, 3)),
		ducted = nacelle.get("fanRadius", NAN) < nacelle.get("cowlRadius", NAN),
		wingSweep = Kit.to_num(Kit.fixed(sweep, 3)),
	}
	drawn_m("parked-airliner", (fin_top_y + am(0.4)) / Cfg.CAMP_M)
	drawn_m("parked-airliner-span", span / Cfg.CAMP_M)
	drawn_m("parked-airliner-length", len_ / Cfg.CAMP_M)
	Occlusion.weld_occluder(S9_OCC, parent, g, {x = x, z = z, hx = span * 0.5, hz = len_ * 0.58, top = fin_top_y + am(0.8)})
	add_blocker(x, z, am(5.0), len_ * 0.5, am(4.0), 0.0, "parked-airliner")
	count("parkedAirliner")
	runway_layout_records.parkedAircraft += 1.0
	Tex.ground_on()


static func build_jet_bridge(parent, m, stand_x):
	var g = Grp.new()
	var x = stand_x + S9_BRIDGE_OFFSET
	g.position = Vector3(0.0, 0.0, 0.0)
	var cab_z = S9_BRIDGE_CAB_Z
	var rot_z = S9_BRIDGE_ROT_Z
	var mid_z = (cab_z + rot_z) * 0.5
	var len_ = rot_z - cab_z
	var w = am(3.0)
	var h = am(2.7)
	var floor_ = am(3.6)
	var bogie_z = 280.0
	cylinder(g, m.get("panel"), am(2.4), floor_ + h + am(0.7), x, (floor_ + h) * 0.5, rot_z, 12.0)
	box(g, m.get("roof"), am(5.6), am(0.4), am(5.6), x, floor_ + h + am(0.85), rot_z)
	for _e1 in [[mid_z + len_ * 0.22, len_ * 0.56, w + am(0.35), h + am(0.3)], [mid_z - len_ * 0.26, len_ * 0.54, w, h]]:
		var zc = _e1[0]
		var zl = _e1[1]
		var ww = _e1[2]
		var hh = _e1[3]
		box(g, m.get("panel"), ww, hh, zl, x, floor_ + hh * 0.5, zc)
		box(g, m.get("frame"), ww + am(0.3), am(0.35), zl, x, floor_, zc, false)
		box(g, m.get("roof"), ww + am(0.35), am(0.32), zl + am(0.4), x, floor_ + hh + am(0.16), zc)
		var pz = -zl * 0.5 + am(1.8)
		while pz <= zl * 0.5 - am(1.2):
			box(g, m.get("glass"), ww + am(0.08), hh * 0.4, am(1.5), x, floor_ + hh * 0.62, zc + pz, false)
			pz += am(2.4)
	box(g, m.get("panel"), am(3.4), h + am(1.0), am(3.6), x, floor_ + (h + am(1.0)) * 0.5, cab_z)
	box(g, m.get("rubber"), am(1.2), h + am(0.6), am(2.6), x - am(1.9), floor_ + h * 0.55, cab_z)
	box(g, m.get("glass"), am(3.4), am(1.1), am(0.3), x, floor_ + h * 0.85, cab_z + am(1.9), false)
	box(g, m.get("hazard"), am(3.6), am(0.3), am(0.3), x, floor_ - am(0.25), cab_z, false)
	box(g, m.get("steel"), am(5.4), am(0.9), am(1.7), x, am(0.65), bogie_z)
	for s in [-1.0, 1.0]:
		box(g, m.get("frame"), am(0.75), floor_ - am(0.5), am(0.75), x + s * am(2.0), (floor_ - am(0.5)) * 0.5, bogie_z)
		cylinder(g, m.get("steel"), am(0.22), floor_ * 0.7, x + s * am(2.0), floor_ * 0.55, bogie_z + am(0.9), 8.0)
		cylinder(g, m.get("rubber"), am(0.55), am(0.42), x + s * am(2.5), am(0.55), bogie_z, 10.0, "z")
		add_blocker(x + s * am(2.0), bogie_z, am(0.6), am(0.6), floor_, 0.0, "jet-bridge-column")
	for i in 7:
		box(g, m.get("frame"), am(1.5), am(0.16), am(0.44), x + am(2.7), floor_ - (i + 1.0) * floor_ / 8.0, rot_z - am(2.2) - i * am(0.6), false)
	drawn_m("jet-bridge", (floor_ + h) / Cfg.CAMP_M)
	drawn_m("jet-bridge-length", len_ / Cfg.CAMP_M)
	drawn_m("jet-bridge-floor", floor_ / Cfg.CAMP_M)
	Occlusion.weld_occluder(S9_OCC, parent, g, {x = x, z = mid_z, hx = am(3.2), hz = len_ * 0.56, top = floor_ + h + am(1.4)})
	count("jetBridge")
	runway_layout_records.jetBridges += 1.0


static func build_terminal_pier(parent, m):
	var g = Grp.new()
	var x0 = -850.0
	var x1 = 85.0
	var cx = (x0 + x1) * 0.5
	var w = x1 - x0
	var z = S9_PIER_Z
	var h = am(11.0)
	box(g, m.get("concrete"), w, h, am(9.0), cx, h * 0.5, z)
	box(g, m.get("roof"), w + am(2.0), am(1.2), am(11.5), cx, h + am(0.6), z)
	box(g, m.get("glass"), w - am(5.0), am(4.6), am(0.4), cx, am(5.6), z - am(4.75), false)
	box(g, m.get("frame"), w - am(4.0), am(0.4), am(0.7), cx, am(8.2), z - am(4.9), false)
	var px = x0 + am(3.5)
	while px <= x1 - am(3.5):
		box(g, m.get("panel"), am(1.2), h, am(1.2), px, h * 0.5, z - am(4.6))
		box(g, m.get("frame"), am(1.5), am(0.5), am(2.4), px, h + am(1.3), z - am(5.6), false)
		px += am(6.5)
	for sx in S9_STAND_XS:
		var gx = sx + S9_BRIDGE_OFFSET
		box(g, m.get("frame"), am(5.4), am(3.4), am(0.5), gx, am(2.4), z - am(4.95))
		box(g, m.get("glass"), am(4.2), am(2.2), am(0.25), gx, am(2.3), z - am(5.2), false)
	drawn_m("terminal-pier", h / Cfg.CAMP_M)
	Occlusion.weld_occluder(S9_OCC, parent, g, {x = cx, z = z, hx = w * 0.5, hz = am(7.0), top = h + am(2.4)})
	count("terminalPier")


static func build_light_mast(parent, m, x, z):
	var g = Grp.new()
	var h = am(21.0)
	var leg = am(0.85)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			box(g, m.get("frame"), am(0.3), h, am(0.3), x + sx * leg, h * 0.5, z + sz * leg)
	var y = am(3.0)
	while y < h - am(1.0):
		for sz in [-1.0, 1.0]:
			box(g, m.get("frame"), leg * 2.0, am(0.18), am(0.18), x, y, z + sz * leg, false)
		for sx in [-1.0, 1.0]:
			box(g, m.get("frame"), am(0.18), am(0.18), leg * 2.0, x + sx * leg, y, z, false)
		var brace = box(g, m.get("frame"), leg * 2.4, am(0.14), am(0.14), x, y + am(2.0), z - leg, false)
		brace.rotation.z = 0.55
		y += am(4.0)
	box(g, m.get("panel"), am(4.6), am(0.6), am(2.2), x, h + am(0.4), z)
	box(g, m.get("frame"), am(4.6), am(0.3), am(0.4), x, h - am(0.1), z + am(1.0), false)
	var i = -2.0
	while i <= 2.0:
		var lamp = box(g, m.get("white"), am(0.82), am(0.5), am(0.95), x + i * am(1.0), h + am(0.05), z - am(0.45))
		lamp.rotation.x = 0.5
		i += 1.0
	box(g, m.get("hazard"), am(0.36), am(0.36), am(0.36), x, h + am(1.0), z, false)
	drawn_m("apron-light-mast", h / Cfg.CAMP_M)
	Occlusion.weld_occluder(S9_OCC, parent, g, {x = x, z = z, radius = am(3.0), top = h + am(1.4)})
	count("apronLightMast")


static func build_fire_station(parent = null, m = null, x = null, z = null, _a4 = null):
	var half_w = am(12.5)
	var half_d = am(7.5)
	var h = am(8.0)
	var bay_door = am(4.6)
	drawn_m("fire-station-bay-door", bay_door / Cfg.CAMP_M)
	drawn_m("fire-station-hose-tower", am(13.2) / Cfg.CAMP_M)
	box(parent, m.get("concrete"), half_w * 2.0, h, half_d * 2.0, x, h * 0.5, z)
	box(parent, m.get("roof"), half_w * 2.0 + am(1.0), am(0.9), half_d * 2.0 + am(1.0), x, h + am(0.45), z)
	box(parent, m.get("hazard"), half_w * 2.0 + am(1.1), am(1.0), am(0.4), x, h * 0.84, z - half_d - am(0.6), false)
	var i = -1.0
	while i <= 1.0:
		var px = x + i * am(7.7)
		box(parent, m.get("steel"), am(6.0), bay_door, am(0.5), px, bay_door * 0.5, z - half_d - am(0.3))
		var y = am(0.5)
		while y < bay_door - am(0.2):
			box(parent, m.get("frame"), am(6.0), am(0.16), am(0.22), px, y, z - half_d - am(0.6), false)
			y += am(0.6)
		box(parent, m.get("hazard"), am(0.7), am(0.36), am(0.32), px, am(5.2), z - half_d - am(0.55), false)
		i += 1.0
	box(parent, m.get("glass"), half_w * 0.85, am(1.6), am(0.35), x, am(6.4), z - half_d - am(0.45), false)
	box(parent, m.get("concrete"), am(3.2), am(13.0), am(3.2), x + half_w - am(2.6), am(6.5), z + half_d - am(2.6))
	box(parent, m.get("roof"), am(4.0), am(0.7), am(4.0), x + half_w - am(2.6), am(13.2), z + half_d - am(2.6))
	box(parent, m.get("glass"), am(0.9), am(6.0), am(0.3), x + half_w - am(2.6), am(7.0), z + half_d - am(4.25), false)
	cylinder(parent, m.get("frame"), am(0.17), am(5.2), x - half_w + am(1.7), h + am(2.6), z + half_d - am(1.7), 6.0)
	box(parent, m.get("hazard"), am(1.4), am(0.5), am(0.4), x - half_w + am(1.7), h + am(5.1), z + half_d - am(1.7), false)
	box(parent, m.get("panel"), am(4.2), am(2.6), am(1.5), x, am(1.3), z + half_d + am(0.75))
	add_blocker(x, z, half_w, half_d, h, 0.0, "airport-fire-station")
	count("airportFireStation")
	runway_layout_records.fireStations += 1.0
	runway_layout_records.get("zones").append({kind = "fire-station", x = x, z = z, hx = half_w, hz = half_d})


static func wheels(parent, m, points, yaw = 0.0, radius = am(0.5), width = am(0.32)):
	for p in points:
		var tyre = cylinder(parent, m.get("rubber"), radius, width, p[0], p[1], p[2], 10.0, "z")
		tyre.rotation.y = yaw
		var hub = cylinder(parent, m.get("steel"), radius * 0.5, width * 1.1, p[0], p[1], p[2], 8.0, "z")
		hub.rotation.y = yaw


static func build_tug(parent = null, m = null, x = null, z = null, _a4 = null):
	var g = Grp.new()
	parent.add(g)
	var l = am(5.0)
	var w = am(2.4)
	box(g, m.get("hazard"), l, am(0.95), w, x, am(0.8), z)
	box(g, m.get("frame"), l * 0.97, am(0.28), w + am(0.35), x, am(1.32), z, false)
	box(g, m.get("white"), am(2.0), am(1.7), w - am(0.3), x - am(0.85), am(2.15), z)
	box(g, m.get("glass"), am(0.1), am(0.95), w - am(0.8), x - am(1.85), am(2.45), z, false)
	for s in [-1.0, 1.0]:
		box(g, m.get("glass"), am(1.5), am(0.9), am(0.1), x - am(0.85), am(2.45), z + s * (w * 0.5 - am(0.15)), false)
		box(g, m.get("frame"), am(1.1), am(0.14), am(0.5), x - am(0.4), am(1.05), z + s * (w * 0.5 + am(0.15)), false)
		box(g, m.get("white"), am(0.35), am(0.3), am(0.28), x - am(2.1), am(1.5), z + s * am(0.85), false)
	box(g, m.get("frame"), am(2.2), am(0.16), w - am(0.2), x - am(0.85), am(3.05), z, false)
	box(g, m.get("steel"), am(2.4), am(0.4), am(0.7), x + l * 0.48, am(1.15), z)
	box(g, m.get("frame"), am(0.5), am(0.5), am(0.5), x + l * 0.62, am(1.15), z)
	box(g, m.get("panel"), am(0.9), am(0.7), w - am(0.5), x + am(1.1), am(1.65), z, false)
	cylinder(g, m.get("hazard"), am(0.16), am(0.3), x - am(0.85), am(3.25), z, 8.0)
	cylinder(g, m.get("frame"), am(0.09), am(1.1), x + am(0.1), am(2.4), z - w * 0.42, 6.0)
	wheels(g, m, [
		[x - am(1.4), am(0.5), z - am(1.0)], [x - am(1.4), am(0.5), z + am(1.0)],
		[x + am(1.5), am(0.5), z - am(1.0)], [x + am(1.5), am(0.5), z + am(1.0)],
	], 0.0, am(0.5), am(0.34))
	add_blocker(x, z, am(2.6), am(1.3), am(3.4), 0.0, "pushback-tug")
	count("pushbackTug")


static func build_baggage_train(parent = null, m = null, x = null, z = null, _a4 = null):
	var l = am(3.2)
	var w = am(1.9)
	var pitch = am(3.8)
	box(parent, m.get("frame"), am(1.7), am(0.18), am(0.18), x - pitch * 1.5, am(0.75), z, false)
	for i in 3:
		var cx = x + (i - 1.0) * pitch
		box(parent, m.get("frame"), l, am(0.3), w, cx, am(0.72), z)
		box(parent, m.get("steel"), l * 0.96, am(0.18), w - am(0.2), cx, am(0.9), z, false)
		for s in [-1.0, 1.0]:
			box(parent, m.get("frame"), am(0.16), am(1.35), am(0.16), cx - l * 0.45, am(1.55), z + s * (w * 0.5 - am(0.1)))
			box(parent, m.get("frame"), am(0.16), am(1.35), am(0.16), cx + l * 0.45, am(1.55), z + s * (w * 0.5 - am(0.1)))
		box(parent, m.get("panel") if fmod(i, 2.0) else m.get("hazard"), l * 0.98, am(1.1), w - am(0.15), cx, am(1.6), z)
		box(parent, m.get("frame"), l, am(0.22), w + am(0.1), cx, am(2.22), z)
		var r = -1.0
		while r <= 1.0:
			box(parent, m.get("frame"), am(0.14), am(1.15), w + am(0.14), cx + r * l * 0.3, am(1.6), z, false)
			r += 1.0
		box(parent, m.get("frame"), am(1.5), am(0.16), am(0.16), cx - l * 0.78, am(0.72), z, false)
		wheels(parent, m, [
			[cx - l * 0.3, am(0.34), z - w * 0.42], [cx - l * 0.3, am(0.34), z + w * 0.42],
			[cx + l * 0.3, am(0.34), z - w * 0.42], [cx + l * 0.3, am(0.34), z + w * 0.42],
		], 0.0, am(0.34), am(0.24))
		add_blocker(cx, z, am(1.6), am(1.0), am(2.3), 0.0, "baggage-cart")
	count("baggageCart", 3.0)


static func build_fuel_truck(parent = null, m = null, x = null, z = null, _a4 = null):
	var l = am(11.0)
	var w = am(2.55)
	box(parent, m.get("frame"), l, am(0.5), w - am(0.35), x, am(1.05), z)
	box(parent, m.get("white"), am(2.5), am(2.1), w, x + l * 0.38, am(2.15), z)
	box(parent, m.get("glass"), am(0.12), am(1.0), w - am(0.55), x + l * 0.38 + am(1.2), am(2.7), z, false)
	for s in [-1.0, 1.0]:
		box(parent, m.get("glass"), am(1.2), am(0.9), am(0.1), x + l * 0.38, am(2.75), z + s * (w * 0.5 - am(0.05)), false)
		box(parent, m.get("frame"), am(0.5), am(0.16), am(0.4), x + l * 0.3, am(3.15), z + s * (w * 0.5 + am(0.2)), false)
		box(parent, m.get("frame"), am(1.2), am(0.14), am(0.35), x + l * 0.24, am(1.1), z + s * (w * 0.5 + am(0.1)), false)
	box(parent, m.get("roof"), am(2.6), am(0.3), w + am(0.1), x + l * 0.38, am(3.25), z)
	cylinder(parent, m.get("panel"), am(1.28), l * 0.56, x - l * 0.12, am(2.5), z, 14.0, "x")
	var i = -2.0
	while i <= 2.0:
		cylinder(parent, m.get("frame"), am(1.31), am(0.16), x - l * 0.12 + i * l * 0.12, am(2.5), z, 14.0, "x")
		i += 1.0
	box(parent, m.get("steel"), l * 0.56, am(0.2), am(1.5), x - l * 0.12, am(3.8), z)
	for s in [-1.0, 1.0]:
		box(parent, m.get("frame"), l * 0.56, am(0.12), am(0.12), x - l * 0.12, am(4.3), z + s * am(0.7), false)
		var i2 = -2.0
		while i2 <= 2.0:
			box(parent, m.get("frame"), am(0.1), am(0.5), am(0.1), x - l * 0.12 + i2 * l * 0.12, am(4.05), z + s * am(0.7), false)
			i2 += 1.0
		box(parent, m.get("hazard"), am(1.8), am(0.9), am(0.06), x - l * 0.12, am(2.6), z + s * (w * 0.5 + am(0.02)), false)
	box(parent, m.get("panel"), am(1.6), am(1.4), w - am(0.3), x - l * 0.46, am(2.0), z)
	cylinder(parent, m.get("rubber"), am(0.72), am(0.36), x - l * 0.46, am(2.6), z - am(0.7), 12.0, "z")
	box(parent, m.get("frame"), am(0.9), am(1.1), am(0.9), x - l * 0.3, am(1.7), z + w * 0.38, false)
	for i2 in 4:
		box(parent, m.get("frame"), am(0.8), am(0.12), am(0.3), x + l * 0.27, am(0.5) + i2 * am(0.42), z + w * 0.52, false)
	wheels(parent, m, [
		[x + l * 0.34, am(0.58), z - w * 0.46], [x + l * 0.34, am(0.58), z + w * 0.46],
		[x - l * 0.18, am(0.58), z - w * 0.46], [x - l * 0.18, am(0.58), z + w * 0.46],
		[x - l * 0.35, am(0.58), z - w * 0.46], [x - l * 0.35, am(0.58), z + w * 0.46],
	], 0.0, am(0.58), am(0.36))
	add_blocker(x, z, am(5.6), am(1.4), am(4.5), 0.0, "aviation-fuel-truck")
	count("fuelTruck")


static func build_mobile_stairs(parent = null, m = null, x = null, z = null, _a4 = null):
	var l = am(8.0)
	var w = am(2.6)
	var top = am(4.2)
	box(parent, m.get("frame"), l, am(0.35), w, x, am(0.75), z)
	box(parent, m.get("steel"), l * 0.94, am(0.16), w - am(0.3), x, am(0.95), z, false)
	for i in 12:
		var sx = x - l * 0.42 + i * (l * 0.72 / 12.0)
		var sy = am(1.1) + i * (top - am(1.1)) / 12.0
		box(parent, m.get("white"), l * 0.06, am(0.14), w - am(0.5), sx, sy, z)
		box(parent, m.get("frame"), am(0.08), (top - am(1.1)) / 12.0, w - am(0.5), sx + l * 0.028, sy - am(0.14), z, false)
	box(parent, m.get("white"), am(1.8), am(0.2), w - am(0.35), x + l * 0.38, top, z)
	for s in [-1.0, 1.0]:
		var rail = box(parent, m.get("hazard"), l * 0.78, am(0.14), am(0.14), x - am(0.2), am(2.9), z + s * (w * 0.5 - am(0.2)))
		rail.rotation.z = 0.36
		for i in 6:
			box(parent, m.get("frame"), am(0.09), am(1.1), am(0.09), x - l * 0.4 + i * l * 0.14, am(1.5) + i * am(0.28), z + s * (w * 0.5 - am(0.2)), false)
		box(parent, m.get("frame"), am(1.9), am(0.13), am(0.13), x + l * 0.38, am(5.3), z + s * (w * 0.5 - am(0.2)))
		box(parent, m.get("frame"), am(0.11), am(1.1), am(0.11), x + l * 0.46, am(4.75), z + s * (w * 0.5 - am(0.2)))
		box(parent, m.get("frame"), am(0.22), am(0.9), am(0.22), x + l * 0.4, am(0.5), z + s * (w * 0.5 + am(0.2)), false)
	box(parent, m.get("roof"), am(2.4), am(0.16), w, x + l * 0.38, am(5.9), z)
	box(parent, m.get("panel"), am(0.9), am(1.0), w - am(0.5), x - l * 0.48, am(1.4), z, false)
	box(parent, m.get("frame"), am(1.6), am(0.16), am(0.16), x - l * 0.62, am(0.85), z, false)
	wheels(parent, m, [
		[x - l * 0.3, am(0.5), z - w * 0.42], [x - l * 0.3, am(0.5), z + w * 0.42],
		[x + l * 0.3, am(0.5), z - w * 0.42], [x + l * 0.3, am(0.5), z + w * 0.42],
	], 0.0, am(0.5), am(0.3))
	add_blocker(x, z, am(4.0), am(1.4), am(4.4), 0.0, "mobile-stairs")
	count("mobileStairs")


static func build_cargo_loader(parent = null, m = null, x = null, z = null, _a4 = null):
	var l = am(9.0)
	var w = am(3.2)
	box(parent, m.get("frame"), l, am(0.55), w, x, am(0.85), z)
	for _e1 in [[-l * 0.26, am(2.4), l * 0.4], [l * 0.26, am(3.2), l * 0.4]]:
		var px = _e1[0]
		var py = _e1[1]
		var pw = _e1[2]
		box(parent, m.get("hazard"), pw, am(0.3), w - am(0.2), x + px, py, z)
		var r = -3.0
		while r <= 3.0:
			cylinder(parent, m.get("steel"), am(0.14), w - am(0.35), x + px + r * pw * 0.13, py + am(0.24), z, 8.0, "z")
			r += 1.0
		for s in [-1.0, 1.0]:
			box(parent, m.get("frame"), pw, am(0.12), am(0.12), x + px, py + am(1.05), z + s * (w * 0.5 - am(0.12)))
			for dx in [-pw * 0.4, 0.0, pw * 0.4]:
				box(parent, m.get("frame"), am(0.1), am(1.0), am(0.1), x + px + dx, py + am(0.6), z + s * (w * 0.5 - am(0.12)), false)
			var a = box(parent, m.get("frame"), am(0.22), py * 0.9, am(0.22), x + px - pw * 0.28, py * 0.55, z + s * (w * 0.5 - am(0.35)))
			a.rotation.z = 0.5
			var b = box(parent, m.get("frame"), am(0.22), py * 0.9, am(0.22), x + px + pw * 0.28, py * 0.55, z + s * (w * 0.5 - am(0.35)))
			b.rotation.z = -0.5
	box(parent, m.get("panel"), am(1.1), am(1.5), am(1.1), x - l * 0.44, am(1.9), z + w * 0.3)
	box(parent, m.get("tech"), am(0.7), am(0.5), am(0.1), x - l * 0.44, am(2.3), z + w * 0.3 - am(0.6), false)
	box(parent, m.get("frame"), am(0.9), am(1.1), am(0.9), x - l * 0.44, am(1.2), z - w * 0.28, false)
	wheels(parent, m, [
		[x - l * 0.32, am(0.55), z - w * 0.4], [x - l * 0.32, am(0.55), z + w * 0.4],
		[x + l * 0.32, am(0.55), z - w * 0.4], [x + l * 0.32, am(0.55), z + w * 0.4],
	], 0.0, am(0.55), am(0.34))
	add_blocker(x, z, am(4.6), am(1.7), am(3.6), 0.0, "cargo-loader")
	count("cargoLoader")


static func build_baggage_tractor(parent = null, m = null, x = null, z = null, _a4 = null):
	var l = am(4.0)
	var w = am(1.7)
	box(parent, m.get("hazard"), l, am(0.85), w, x, am(0.78), z)
	box(parent, m.get("frame"), l * 0.96, am(0.24), w + am(0.25), x, am(1.24), z, false)
	box(parent, m.get("panel"), am(1.1), am(0.75), w - am(0.3), x - l * 0.28, am(1.7), z)
	box(parent, m.get("frame"), am(0.9), am(0.9), am(0.12), x - l * 0.1, am(1.85), z, false)
	box(parent, m.get("glass"), am(0.1), am(0.85), w - am(0.4), x + l * 0.32, am(1.9), z, false)
	for s in [-1.0, 1.0]:
		box(parent, m.get("frame"), am(0.11), am(1.2), am(0.11), x - l * 0.05, am(2.05), z + s * (w * 0.5 - am(0.1)))
		box(parent, m.get("white"), am(0.3), am(0.28), am(0.26), x + l * 0.48, am(1.3), z + s * am(0.5), false)
	box(parent, m.get("roof"), am(1.7), am(0.14), w + am(0.1), x - am(0.15), am(2.7), z)
	box(parent, m.get("steel"), am(0.9), am(0.35), am(0.6), x - l * 0.52, am(0.95), z)
	box(parent, m.get("frame"), am(0.4), am(0.4), am(0.4), x - l * 0.6, am(0.95), z)
	cylinder(parent, m.get("hazard"), am(0.15), am(0.28), x - am(0.15), am(2.9), z, 8.0)
	wheels(parent, m, [
		[x - l * 0.3, am(0.42), z - w * 0.45], [x - l * 0.3, am(0.42), z + w * 0.45],
		[x + l * 0.3, am(0.42), z - w * 0.45], [x + l * 0.3, am(0.42), z + w * 0.45],
	], 0.0, am(0.42), am(0.26))
	add_blocker(x, z, am(2.1), am(0.95), am(3.0), 0.0, "baggage-tractor")
	count("baggageTractor")


static func build_belt_loader(parent = null, m = null, x = null, z = null, _a4 = null):
	var l = am(9.0)
	var w = am(2.4)
	var tilt = -0.3
	box(parent, m.get("frame"), l * 0.78, am(0.5), w, x - am(0.5), am(0.8), z)
	var belt = box(parent, m.get("rubber"), l, am(0.24), w - am(0.6), x + am(0.6), am(2.5), z)
	belt.rotation.z = tilt
	var i = -6.0
	while i <= 6.0:
		var slat = box(parent, m.get("steel"), am(0.16), am(0.26), w - am(0.6), x + am(0.6) + i * l * 0.075, am(2.5) - i * l * 0.075 * tan(-tilt), z, false)
		slat.rotation.z = tilt
		i += 1.0
	for s in [-1.0, 1.0]:
		var rail = box(parent, m.get("hazard"), l, am(0.3), am(0.14), x + am(0.6), am(2.72), z + s * (w * 0.5 - am(0.24)))
		rail.rotation.z = tilt
		var strut = box(parent, m.get("frame"), am(0.24), am(2.4), am(0.24), x + am(1.6), am(1.8), z + s * (w * 0.5 - am(0.3)))
		strut.rotation.z = 0.4
		var back = box(parent, m.get("frame"), am(0.2), am(1.7), am(0.2), x - am(1.9), am(1.3), z + s * (w * 0.5 - am(0.3)))
		back.rotation.z = -0.35
	for _e1 in [[l * 0.46, am(3.9)], [-l * 0.4, am(1.35)]]:
		var px = _e1[0]
		var py = _e1[1]
		cylinder(parent, m.get("steel"), am(0.3), w - am(0.55), x + am(0.6) + px, py, z, 10.0, "z")
	box(parent, m.get("panel"), am(1.0), am(1.4), am(1.0), x - l * 0.44, am(1.75), z + w * 0.28)
	box(parent, m.get("tech"), am(0.6), am(0.45), am(0.1), x - l * 0.44, am(2.1), z + w * 0.28 - am(0.55), false)
	box(parent, m.get("frame"), am(1.7), am(0.16), am(0.16), x - l * 0.56, am(0.9), z, false)
	wheels(parent, m, [
		[x - l * 0.3, am(0.5), z - w * 0.42], [x - l * 0.3, am(0.5), z + w * 0.42],
		[x + l * 0.18, am(0.5), z - w * 0.42], [x + l * 0.18, am(0.5), z + w * 0.42],
	], 0.0, am(0.5), am(0.3))
	add_blocker(x, z, am(4.6), am(1.3), am(4.2), 0.0, "belt-loader")
	count("beltLoader")


static func build_ground_power_unit(parent = null, m = null, x = null, z = null, _a4 = null):
	var l = am(4.2)
	var w = am(1.9)
	box(parent, m.get("frame"), l, am(0.4), w, x, am(0.62), z)
	box(parent, m.get("hazard"), l * 0.9, am(1.35), w - am(0.15), x, am(1.5), z)
	box(parent, m.get("roof"), l * 0.94, am(0.18), w + am(0.1), x, am(2.24), z)
	var i = -2.0
	while i <= 2.0:
		box(parent, m.get("frame"), am(0.12), am(0.9), am(0.1), x + i * am(0.55), am(1.5), z - w * 0.5, false)
		i += 1.0
	for s in [-1.0, 1.0]:
		box(parent, m.get("frame"), am(1.5), am(0.75), am(0.1), x - am(0.6), am(1.5), z + s * (w * 0.5 - am(0.02)), false)
	box(parent, m.get("panel"), am(0.9), am(0.85), am(0.12), x + l * 0.32, am(1.6), z - w * 0.52)
	box(parent, m.get("tech"), am(0.55), am(0.4), am(0.08), x + l * 0.32, am(1.75), z - w * 0.58, false)
	cylinder(parent, m.get("steel"), am(0.13), am(1.1), x - l * 0.34, am(2.7), z + am(0.4), 8.0)
	cylinder(parent, m.get("rubber"), am(0.42), am(0.3), x - l * 0.3, am(1.5), z + w * 0.55, 10.0)
	box(parent, m.get("frame"), am(1.7), am(0.16), am(0.16), x + l * 0.62, am(0.65), z, false)
	box(parent, m.get("frame"), am(0.4), am(0.4), am(0.4), x + l * 0.78, am(0.65), z, false)
	box(parent, m.get("hazard"), am(0.24), am(0.24), am(0.24), x, am(2.45), z, false)
	wheels(parent, m, [
		[x - l * 0.28, am(0.4), z - w * 0.45], [x - l * 0.28, am(0.4), z + w * 0.45],
		[x + l * 0.28, am(0.4), z - w * 0.45], [x + l * 0.28, am(0.4), z + w * 0.45],
	], 0.0, am(0.4), am(0.24))
	add_blocker(x, z, am(2.3), am(1.0), am(2.9), 0.0, "ground-power-unit")
	count("groundPowerUnit")


static func build_safety_equipment(parent, m, x, z):
	for i in 8:
		var cx = x + i * am(2.6)
		var cz = z + fmod(i, 2.0) * am(1.1)
		var cone = Msh.new(Geo.cone(am(0.32), am(0.75), 8.0), m.get("hazard"))
		drawn_m("safety-cone", 0.75)
		cone.position = Vector3(cx, am(0.42), cz)
		cone.cast_shadow = true
		parent.add(cone)
		box(parent, m.get("white"), am(0.52), am(0.08), am(0.52), cx, am(0.05), cz, false)
		var band = Msh.new(Geo.cone(am(0.21), am(0.14), 8.0), m.get("white"))
		band.position = Vector3(cx, am(0.52), cz)
		parent.add(band)
	for i in 6:
		var cx = x + am(1.2) + i * am(3.4)
		var cz = z + am(2.6)
		for s in [-1.0, 1.0]:
			var chock = Msh.new(Geo.cone(am(0.3), am(0.42), 4.0), m.get("hazard"))
			chock.rotation.z = s * PI * 0.5
			chock.position = Vector3(cx + s * am(0.42), am(0.21), cz)
			parent.add(chock)
		box(parent, m.get("frame"), am(1.2), am(0.07), am(0.1), cx, am(0.05), cz, false)
	count("safetyCone", 8.0)
	count("wheelChockPair", 6.0)


static func build_airport_bus(parent = null, m = null, x = null, z = null, _a4 = null):
	var l = am(12.0)
	var w = am(2.7)
	var h = am(3.1)
	box(parent, m.get("white"), l, h - am(0.55), w, x, am(1.15) + (h - am(0.55)) * 0.5, z)
	box(parent, m.get("frame"), l, am(0.5), w - am(0.1), x, am(0.95), z)
	box(parent, m.get("roof"), l - am(0.4), am(0.35), w + am(0.1), x, h + am(0.75), z)
	box(parent, m.get("panel"), am(3.2), am(0.5), am(1.8), x - l * 0.18, h + am(1.1), z)
	box(parent, m.get("hazard"), l, am(0.4), w + am(0.06), x, am(1.5), z, false)
	for s in [-1.0, 1.0]:
		var i = -4.0
		while i <= 4.0:
			box(parent, m.get("glass"), am(1.15), am(1.15), am(0.1), x + i * am(1.24), am(3.1), z + s * (w * 0.5 + am(0.01)), false)
			i += 1.0
		box(parent, m.get("frame"), am(0.16), am(2.3), am(0.1), x + l * 0.22, am(2.5), z + s * (w * 0.5 + am(0.03)), false)
		box(parent, m.get("frame"), am(0.16), am(2.3), am(0.1), x - l * 0.3, am(2.5), z + s * (w * 0.5 + am(0.03)), false)
		box(parent, m.get("frame"), l - am(0.6), am(0.14), am(0.14), x, am(1.75), z + s * (w * 0.5 + am(0.06)), false)
		box(parent, m.get("white"), am(0.4), am(0.35), am(0.32), x + l * 0.49, am(1.85), z + s * (w * 0.5 - am(0.35)), false)
		box(parent, m.get("hazard"), am(0.35), am(0.3), am(0.3), x - l * 0.49, am(1.85), z + s * (w * 0.5 - am(0.35)), false)
		box(parent, m.get("frame"), am(0.5), am(0.2), am(0.4), x + l * 0.38, am(3.6), z + s * (w * 0.5 + am(0.28)), false)
	box(parent, m.get("glass"), am(0.12), am(1.5), w - am(0.5), x + l * 0.5, am(3.2), z, false)
	box(parent, m.get("glass"), am(0.12), am(1.4), w - am(0.5), x - l * 0.5, am(3.2), z, false)
	box(parent, m.get("frame"), am(1.1), am(0.5), w - am(0.2), x + l * 0.52, am(1.25), z, false)
	box(parent, m.get("frame"), am(1.1), am(0.5), w - am(0.2), x - l * 0.52, am(1.25), z, false)
	wheels(parent, m, [
		[x + l * 0.34, am(0.58), z - w * 0.48], [x + l * 0.34, am(0.58), z + w * 0.48],
		[x - l * 0.28, am(0.58), z - w * 0.48], [x - l * 0.28, am(0.58), z + w * 0.48],
	], 0.0, am(0.58), am(0.36))
	add_blocker(x, z, am(6.0), am(1.45), am(4.0), 0.0, "apron-bus")
	count("apronBus")


static func build_cargo_pallet(parent, m, x, z, variant = 0.0):
	var g = Grp.new()
	var l = am(3.2)
	var w = am(2.4)
	var h = am(1.6)
	box(g, m.get("wood"), l, am(0.22), w, x, am(0.11), z)
	var i = -1.0
	while i <= 1.0:
		box(g, m.get("wood"), am(0.3), am(0.14), w, x + i * l * 0.32, am(0.03), z, false)
		i += 1.0
	box(g, m.get("panel") if fmod(variant, 3.0) else m.get("steel"), l * 0.96, h, w - am(0.12), x, am(0.22) + h * 0.5, z)
	var bevel = box(g, m.get("panel") if fmod(variant, 3.0) else m.get("steel"), l * 0.96, h * 0.5, am(0.9), x, am(0.22) + h * 0.3, z - w * 0.5 + am(0.35))
	bevel.rotation.x = -0.5
	box(g, m.get("frame"), l * 0.98, am(0.14), w, x, am(0.22) + h, z, false)
	for s in [-1.0, 1.0]:
		box(g, m.get("frame"), am(0.14), h, am(0.14), x + s * l * 0.47, am(0.22) + h * 0.5, z + s * w * 0.45, false)
	box(g, m.get("hazard"), l * 0.5, am(0.5), am(0.08), x, am(0.22) + h * 0.62, z + w * 0.5, false)
	var i2 = -2.0
	while i2 <= 2.0:
		box(g, m.get("frame"), am(0.09), h * 0.8, am(0.09), x + i2 * l * 0.2, am(0.22) + h * 0.5, z + w * 0.5, false)
		i2 += 1.0
	Occlusion.weld_occluder(S9_OCC, parent, g, {x = x, z = z, radius = am(2.0), top = am(2.0)})
	add_blocker(x, z, am(1.7), am(1.3), am(1.9), 0.0, "air-cargo-pallet")


static func build_fuel_pump(parent, m):
	var x = S9_PUMP.x
	var z = S9_PUMP.z
	var g = Grp.new()
	var ind_mat = material(Palette.PAL.hazard, 0.4, 0.05, {emissive = Palette.PAL.hazard, emissiveIntensity = 0.18})
	box(g, m.get("concrete"), am(3.4), am(0.4), am(2.4), x, am(0.2), z, false)
	box(g, m.get("frame"), am(2.6), am(0.4), am(1.6), x, am(0.55), z)
	box(g, m.get("panel"), am(2.2), am(1.7), am(1.4), x, am(1.6), z)
	box(g, m.get("frame"), am(2.4), am(0.22), am(1.6), x, am(2.5), z)
	box(g, m.get("hazard"), am(2.45), am(0.3), am(1.65), x, am(2.72), z)
	box(g, m.get("tech"), am(1.1), am(0.7), am(0.1), x, am(2.0), z - am(0.75), false)
	box(g, m.get("frame"), am(1.6), am(0.5), am(0.12), x, am(1.05), z - am(0.75), false)
	for s in [-1.0, 1.0]:
		box(g, m.get("frame"), am(0.16), am(1.7), am(0.16), x + s * am(1.15), am(1.6), z + am(0.75), false)
	cylinder(g, m.get("steel"), am(0.5), am(0.9), x - am(0.7), am(1.7), z + am(0.85), 10.0, "z")
	var hose = cylinder(g, m.get("rubber"), am(0.11), am(2.6), x - am(1.3), am(0.9), z + am(1.1), 8.0, "z")
	hose.rotation.x = 0.35
	box(g, m.get("frame"), am(0.5), am(0.3), am(0.3), x - am(1.6), am(0.35), z + am(2.1), false)
	cylinder(g, m.get("frame"), am(0.1), am(1.5), x + am(1.5), am(0.75), z - am(0.6), 6.0)
	box(g, m.get("frame"), am(0.24), am(0.5), am(0.24), x, am(2.85), z - am(0.4), false)
	var indicator = box(g, ind_mat, am(0.42), am(0.42), am(0.3), x, am(3.05), z - am(0.4), false)
	indicator.user_data.fuelIndicator = true
	parent.add(g)
	fuel_pump = {group = g, indicator = indicator}
	add_blocker(x, z, am(1.3), am(S9_PUMP_HALF_DEPTH_M), am(2.4), 0.0, "fuel-pump")
	count("fuelPump")


static func paint(parent, mat, sx, sy, sz, x, y, z):
	runway_layout_records.markings += 1.0
	return box(parent, mat, sx, sy, sz, x, y, z, false)


static func build_runway_and_apron(parent, m):
	Tex.ground_mode("s9r", "")
	var grass_w = 4000.0
	var grass_cx = S9_ORIGIN.x - 100.0
	box(parent, m.get("grass"), grass_w, 1.0, 1120.0, grass_cx, -0.75, 30.0, false)
	runway_layout_records.groundSpan = {x0 = grass_cx - grass_w * 0.5, x1 = grass_cx + grass_w * 0.5, z0 = -530.0, z1 = 590.0}
	box(parent, m.get("apron"), 940.0, 0.42, 250.0, -420.0, -0.04, 180.0, false)
	box(parent, m.get("apron"), 800.0, 0.42, 310.0, 450.0, -0.04, 175.0, false)
	box(parent, m.get("asphalt"), 1760.0, 0.44, 110.0, 0.0, -0.04, 25.0, false)
	box(parent, m.get("asphalt"), S9_RUNWAY_STRIP.get("x1") - S9_RUNWAY_STRIP.get("x0"), 0.46, S9_RUNWAY_STRIP.get("halfWidth") * 2.0, (S9_RUNWAY_STRIP.get("x0") + S9_RUNWAY_STRIP.get("x1")) * 0.5, -0.03, S9_RUNWAY_STRIP.z, false)
	runway_layout_records.get("zones").append_array([
		{kind = "apron", x = -420.0, z = 180.0, hx = 470.0, hz = 125.0},
		{kind = "service-yard", x = 450.0, z = 175.0, hx = 400.0, hz = 155.0},
		{kind = "taxiway-b", x = 0.0, z = 25.0, hx = 880.0, hz = 55.0},
		{
			kind = "runway-14-32", x = (S9_RUNWAY_STRIP.get("x0") + S9_RUNWAY_STRIP.get("x1")) * 0.5,
			z = S9_RUNWAY_STRIP.z, hx = (S9_RUNWAY_STRIP.get("x1") - S9_RUNWAY_STRIP.get("x0")) * 0.5,
			hz = S9_RUNWAY_STRIP.get("halfWidth"),
		},
	])
	for x in [-140.0, 250.0, 700.0]:
		box(parent, m.get("asphalt"), 86.0, 0.43, 190.0, x, -0.02, -85.0, false)
		paint(parent, m.get("taxiLine"), 1.8, 0.08, 176.0, x, 0.23, -85.0)
		runway_layout_records.taxiwayConnectors += 1.0
	paint(parent, m.get("taxiLine"), 1710.0, 0.08, 1.8, 0.0, 0.23, 25.0)
	for x in S9_STAND_XS:
		paint(parent, m.get("taxiLine"), 1.8, 0.08, 96.0, x, 0.23, 112.0)
	var x = -720.0
	while x <= 740.0:
		paint(parent, m.get("white"), 120.0, 0.08, 2.6, x, 0.24, -220.0)
		x += 200.0
	for _e1 in [[-820.0, 1.0], [840.0, -1.0]]:
		var edge_x = _e1[0]
		var dir = _e1[1]
		var i = -3.0
		while i <= 3.0:
			paint(parent, m.get("white"), 28.0, 0.1, 5.0, edge_x + dir * 24.0, 0.24, -220.0 + i * 21.0)
			i += 1.0
	count("runway")
	count("apron")
	count("taxiway", 4.0)


static func create_marker(parent, m, name_, x, z, color = Palette.PAL.amber, size_x = null, size_z = null):
	if color == null:
		color = Palette.PAL.amber
	var marker = CampCommon.build_stand_marker(parent, x, z, color, size_x, size_z)
	markers[name_] = marker
	null
	return marker


static func add_chapter_light(key, color, intensity, distance, x, y, z):
	var light = Lamp.new(color, intensity, distance)
	light.position = Vector3(x, y, z)
	Rig.scene.add(light)
	Lighting.register_stage_light(key, light)
	stage_lights.append(light)
	return light


static func build_front_car(parent, m, x, z, yaw = 0.0, variant = 0.0, kind = "parked-car"):
	if yaw == null:
		yaw = 0.0
	var colors = [Palette.PAL.gunmetal, Palette.PAL.concrete, Palette.PAL.panel, Palette.PAL.hazard, Palette.PAL.steel]
	var type = "suv" if fmod(variant, 3.0) == 0.0 else "sedan"
	var g = FuturisticSUV.futuristic_suv.new({
		bodyColor = colors[fmod(variant, colors.size())], scale = Cfg.CAMP_M,
		enableLights = fmod(variant, 4.0) != 0.0,
	}).get("group") if type == "suv" else FuturisticSedan.futuristic_sedan.new(colors[fmod(variant, colors.size())]).get("group")
	if type == "sedan":
		g.scale = Vector3.ONE * Cfg.CAMP_M
	g.position = Vector3(x, 0.0, z)
	g.rotation.y = yaw
	g.user_data.stage7VehicleType = type
	var spec = Stage7RoadVehicles.STAGE7_ROAD_VEHICLE_SPECS[type]
	var hx = Kit.len_of(spec) * Cfg.CAMP_M * 0.5
	var hz = spec.get("width") * Cfg.CAMP_M * 0.5
	var c = absf(cos(yaw))
	var s = absf(sin(yaw))
	Occlusion.weld_occluder(S9_FRONT_KEY, parent, g, {x = x, z = z, hx = c * hx + s * hz, hz = s * hx + c * hz, top = spec.get("height") * Cfg.CAMP_M})
	add_chapter_blocker(front_blockers, x, z, hx, hz, spec.get("height") * Cfg.CAMP_M, yaw, kind)
	count("frontStage7SUV" if type == "suv" else "frontStage7Sedan")
	count("frontParkedCar" if kind == "parked-car" else "frontAbandonedVehicle")


static func build_front_bus(parent, m, x, z, yaw = 0.0, variant = 0.0):
	if variant == null:
		variant = 0.0
	var g = Grp.new()
	g.position = Vector3(x, 0.0, z)
	g.rotation.y = yaw
	var body_mat = m.get("panel") if Kit.band(variant, 1.0) else m.get("white")
	box(g, body_mat, 56.0, 11.0, 15.0, 0.0, 7.5, 0.0)
	box(g, m.get("hazard"), 56.0, 1.5, 15.4, 0.0, 6.4, 0.0)
	var px = -21.0
	while px <= 18.0:
		for side in [-1.0, 1.0]:
			box(g, m.get("glass"), 6.0, 3.2, 0.35, px, 9.3, side * 7.6, false)
		px += 8.0
	for px2 in [-19.0, 19.0]:
		for pz in [-7.8, 7.8]:
			cylinder(g, m.get("rubber"), 2.5, 1.2, px2, 2.5, pz, 10.0, "z")
	Occlusion.weld_occluder(S9_FRONT_KEY, parent, g, {x = x, z = z, hx = 30.0, hz = 9.0, top = 13.0})
	add_chapter_blocker(front_blockers, x, z, 29.0, 8.5, 13.0, yaw, "airport-front-bus")
	count("frontBus")


static func build_front_van(parent, m, x, z, yaw = 0.0, variant = 0.0):
	if yaw == null:
		yaw = 0.0
	var g = Grp.new()
	g.position = Vector3(x, 0.0, z)
	g.rotation.y = yaw
	var body_mat = m.get("white") if Kit.band(variant, 1.0) else m.get("panel")
	box(g, body_mat, 34.0, 7.5, 13.0, 0.0, 5.0, 0.0)
	box(g, body_mat, 12.0, 4.0, 13.0, -10.0, 10.2, 0.0)
	box(g, m.get("glass"), 6.0, 2.8, 13.2, -13.0, 10.3, 0.0, false)
	box(g, m.get("hazard"), 8.0, 1.2, 13.4, 11.0, 5.6, 0.0, false)
	for px in [-11.0, 11.0]:
		for pz in [-6.8, 6.8]:
			cylinder(g, m.get("rubber"), 2.2, 1.1, px, 2.2, pz, 10.0, "z")
	Occlusion.weld_occluder(S9_FRONT_KEY, parent, g, {x = x, z = z, hx = 18.0, hz = 8.0, top = 13.0})
	add_chapter_blocker(front_blockers, x, z, 17.0, 7.5, 13.0, yaw, "airport-service-van")
	count("frontServiceVan")


static func build_parking_canopy(parent, m, x, z):
	var g = Grp.new()
	g.position = Vector3(x, 0.0, z)
	var clear = S9_PARK_CANOPY_CLEAR
	box(g, m.get("roof"), 196.0, 1.5, 82.0, 0.0, clear + 0.75, 0.0)
	for px in [-68.0, -23.0, 23.0, 68.0]:
		box(g, m.get("glass"), 38.0, 0.7, 72.0, px, clear + 1.85, 0.0, false)
	for px in [-88.0, -29.0, 29.0, 88.0]:
		box(g, m.get("frame"), 2.0, clear, 2.0, px, clear * 0.5, 0.0)
		add_chapter_blocker(front_blockers, x + px, z, 1.5, 1.5, clear, 0.0, "parking-canopy-column")
	Occlusion.weld_occluder(S9_FRONT_KEY, parent, g, {x = x, z = z, hx = 98.0, hz = 41.0, top = clear + 2.5})
	front_canopy_records.append({x = x, z = z, hx = 98.0, hz = 41.0, underside = clear})
	count("frontParkingCanopy")


static func build_front_utility_cabinet(parent, m, x, z, yaw = 0.0):
	if yaw == null:
		yaw = 0.0
	var g = Grp.new()
	g.position = Vector3(x, 0.0, z)
	g.rotation.y = yaw
	box(g, m.get("concrete"), 11.0, 1.0, 8.0, 0.0, 0.5, 0.0)
	box(g, m.get("frame"), 9.0, 10.0, 6.0, 0.0, 5.5, 0.0)
	box(g, m.get("panel"), 7.0, 7.5, 0.35, 0.0, 5.5, -3.15, false)
	var i = -2.0
	while i <= 2.0:
		box(g, m.get("hazard"), 1.0, 0.35, 0.2, i * 1.3, 3.2, -3.4, false)
		i += 1.0
	Occlusion.weld_occluder(S9_FRONT_KEY, parent, g, {x = x, z = z, hx = 6.0, hz = 4.5, top = 11.0})
	add_chapter_blocker(front_blockers, x, z, 5.5, 4.0, 11.0, yaw, "front-utility-cabinet")
	count("frontUtilityCabinet")


static func build_front_fence_segment(parent, m, x, z, yaw = 0.0, length = 94.0):
	var g = Grp.new()
	g.position = Vector3(x, 0.0, z)
	g.rotation.y = yaw
	var post_count = maxf(2.0, ceilf(length / 46.0))
	for i in Kit.count(post_count, true):
		box(g, m.get("frame"), 1.2, 9.0, 1.2, -length * 0.5 + length * i / post_count, 4.5, 0.0)
	for y in [2.2, 5.2, 8.2]:
		box(g, m.get("fence"), length, 0.7, 0.7, 0.0, y, 0.0)
	var hx = length * 0.5
	var hz = 1.0
	var c = absf(cos(yaw))
	var s = absf(sin(yaw))
	Occlusion.weld_occluder(S9_FRONT_KEY, parent, g, {x = x, z = z, hx = c * hx + s * hz, hz = s * hx + c * hz, top = 9.0})
	add_chapter_blocker(front_blockers, x, z, hx, 0.6, 9.0, yaw, "front-boundary-fence")
	count("frontFenceSegment")


static func build_front_boundary_fence_run(parent, m, x0, z0, x1, z1, inside_x, inside_z):
	var dx = x1 - x0
	var dz = z1 - z0
	var length = Kit.hypot(dx, dz)
	var pieces = maxf(1.0, ceilf(length / 90.0))
	var yaw = atan2(-dz, dx)
	for i in Kit.count(pieces):
		var t = (i + 0.5) / pieces
		build_front_fence_segment(parent, m, x0 + dx * t, z0 + dz * t, yaw, length / pieces)
	var mx = (x0 + x1) * 0.5
	var mz = (z0 + z1) * 0.5
	front_boundary_runs.append({
		x0 = x0, z0 = z0, x1 = x1, z1 = z1, inside = {x = mx + inside_x * 6.0, z = mz + inside_z * 6.0},
		outside = {x = mx - inside_x * 6.0, z = mz - inside_z * 6.0}, midpoint = {x = mx, z = mz},
		segments = pieces,
	})


static func build_front_booth(parent, m, x, z, yaw = 0.0):
	if yaw == null:
		yaw = 0.0
	var g = Grp.new()
	g.position = Vector3(x, 0.0, z)
	g.rotation.y = yaw
	box(g, m.get("concrete"), 22.0, 1.0, 16.0, 0.0, 0.5, 0.0)
	box(g, m.get("panel"), 18.0, 10.0, 13.0, 0.0, 5.5, 0.0)
	for side in [-1.0, 1.0]:
		box(g, m.get("glass"), 10.0, 3.5, 0.3, 0.0, 7.0, side * 6.65, false)
	box(g, m.get("roof"), 24.0, 1.5, 18.0, 0.0, 11.2, 0.0)
	Occlusion.weld_occluder(S9_FRONT_KEY, parent, g, {x = x, z = z, hx = 12.0, hz = 9.0, top = 12.0})
	add_chapter_blocker(front_blockers, x, z, 11.0, 8.0, 12.0, yaw, "security-booth")
	count("frontSecurityBooth")


static func build_front_mast(parent, m, x, z):
	var g = Grp.new()
	g.position = Vector3(x, 0.0, z)
	box(g, m.get("frame"), 1.2, 30.0, 1.2, 0.0, 15.0, 0.0)
	box(g, m.get("white"), 10.0, 1.0, 2.4, 0.0, 30.0, 0.0)
	box(g, m.get("runwayLight"), 7.0, 0.35, 0.5, 0.0, 29.6, -1.25, false)
	Occlusion.weld_occluder(S9_FRONT_KEY, parent, g, {x = x, z = z, hx = 5.0, hz = 2.0, top = 31.0})
	add_chapter_blocker(front_blockers, x, z, 1.2, 1.2, 30.0, 0.0, "parking-light-mast")
	count("frontLightMast")


static func build_trolley_bay(parent, m, x, z, yaw = 0.0):
	var g = Grp.new()
	g.position = Vector3(x, 0.0, z)
	g.rotation.y = yaw
	box(g, m.get("frame"), 30.0, 1.3, 14.0, 0.0, 0.7, 0.0)
	box(g, m.get("roof"), 34.0, 1.0, 18.0, 0.0, 10.0, 0.0)
	for px in [-14.0, 14.0]:
		for pz in [-7.0, 7.0]:
			box(g, m.get("frame"), 1.0, 10.0, 1.0, px, 5.0, pz)
	var i = -3.0
	while i <= 3.0:
		box(g, m.get("steel"), 5.0, 0.6, 3.0, i * 4.0, 2.0, 0.0)
		cylinder(g, m.get("rubber"), 0.65, 0.5, i * 4.0 - 1.5, 1.0, 1.5, 8.0, "z")
		i += 1.0
	Occlusion.weld_occluder(S9_FRONT_KEY, parent, g, {x = x, z = z, hx = 18.0, hz = 10.0, top = 11.0})
	add_chapter_blocker(front_blockers, x, z, 17.0, 9.0, 11.0, yaw, "trolley-bay")
	count("frontTrolleyBay")


static func build_front_chapter(parent, m):
	Tex.ground_mode("s9f", "")
	var statics = Grp.new()
	box(statics, m.get("grass"), 2800.0, 0.8, 1800.0, 5720.0, -0.7, 80.0, false)
	for _e1 in [
		[4760.0, -510.0, 620.0, 250.0], [5520.0, -570.0, 700.0, 210.0], [6360.0, -540.0, 720.0, 240.0],
		[4820.0, 700.0, 700.0, 260.0], [5650.0, 740.0, 720.0, 220.0], [6470.0, 690.0, 650.0, 270.0],
	]:
		var x = _e1[0]
		var z = _e1[1]
		var sx = _e1[2]
		var sz = _e1[3]
		box(statics, m.get("fieldGreen"), sx, 0.38, sz, x, -0.28, z, false)
		count("frontBackdropMeadow")
	var x = 4450.0
	while x <= 6990.0:
		for z in [-650.0, 820.0]:
			build_tree(statics, m, x, z, 0.62 + fmod(x / 58.0, 4.0) * 0.08)
			count("frontBackdropTree")
		x += 58.0
	var z = -530.0
	while z <= 720.0:
		for x2 in [4470.0, 6970.0]:
			build_tree(statics, m, x2, z, 0.58 + fmod(z / 62.0, 5.0) * 0.07)
			count("frontBackdropTree")
		z += 62.0
	box(statics, m.get("asphalt"), 900.0 + S9_FRONT_SAFE_UNITS, 0.45, 126.0, 5280.0 - S9_FRONT_SAFE_UNITS * 0.5, -0.06, 160.0, false)
	box(statics, m.get("asphalt"), 930.0, 0.45, 168.0, 6020.0, -0.05, 160.0, false)
	box(statics, m.get("apron"), 310.0, 0.42, 650.0, 6390.0, -0.04, 110.0, false)
	box(statics, m.get("asphalt"), 650.0, 0.35, 180.0, 6000.0, -0.03, -205.0, false)
	box(statics, m.get("asphalt"), 650.0, 0.35, 180.0, 6000.0, -0.03, 425.0, false)
	var x2 = 4850.0 - S9_FRONT_SAFE_UNITS
	while x2 <= 6500.0:
		box(statics, m.get("white"), 28.0, 0.08, 1.0, x2, 0.22, 160.0, false)
		if x2 >= 5560.0:
			box(statics, m.get("hazard"), 18.0, 0.08, 1.0, x2, 0.23, 92.0, false)
			box(statics, m.get("hazard"), 18.0, 0.08, 1.0, x2, 0.23, 228.0, false)
		x2 += 52.0
	for z2 in [88.0, 232.0]:
		box(statics, m.get("concrete"), 1680.0 + S9_FRONT_SAFE_UNITS, 0.8, 8.0, 5650.0 - S9_FRONT_SAFE_UNITS * 0.5, 0.15, z2, false)
	var x3 = 5720.0
	while x3 <= 6310.0:
		for z2 in [-205.0, 425.0]:
			box(statics, m.get("white"), 1.0, 0.08, 155.0, x3, 0.2, z2, false)
		x3 += 46.0
	for z2 in [110.0, 210.0]:
		var booth = Grp.new()
		box(booth, m.get("concrete"), 74.0, 1.2, 13.0, 5160.0, 0.6, z2)
		box(booth, m.get("panel"), 18.0, 10.0, 11.0, 5160.0, 5.2, z2)
		box(booth, m.get("glass"), 8.0, 3.0, 0.4, 5151.0, 6.2, z2, false)
		Occlusion.weld_occluder(S9_FRONT_KEY, parent, booth, {x = 5160.0, z = z2, hx = 37.0, hz = 6.5, top = 11.0})
		add_chapter_blocker(front_blockers, 5160.0, z2, 37.0, 6.5, 11.0, 0.0, "toll-island")
	if true:
		var canopy = Grp.new()
		box(canopy, m.get("roof"), 120.0, 2.0, 152.0, 5160.0, 15.0, 160.0)
		for z2 in [96.0, 224.0]:
			box(canopy, m.get("frame"), 2.0, 15.0, 2.0, 5115.0, 7.5, z2)
		Occlusion.weld_occluder(S9_FRONT_KEY, parent, canopy, {x = 5160.0, z = 160.0, hx = 60.0, hz = 76.0, top = 16.0})
	if true:
		var portal = Grp.new()
		box(portal, m.get("frame"), 5.0, 24.0, 5.0, 5430.0, 12.0, 52.0)
		box(portal, m.get("frame"), 5.0, 24.0, 5.0, 5430.0, 12.0, 268.0)
		box(portal, m.get("frame"), 6.0, 4.0, 216.0, 5430.0, 22.0, 160.0)
		Occlusion.weld_occluder(S9_FRONT_KEY, parent, portal, {x = 5430.0, z = 160.0, hx = 3.0, hz = 108.0, top = 24.0})
	var bridge = Grp.new()
	box(bridge, m.get("frame"), 12.0, 24.0, 12.0, 5710.0, 12.0, 58.0)
	box(bridge, m.get("frame"), 12.0, 24.0, 12.0, 5710.0, 12.0, 262.0)
	box(bridge, m.get("glass"), 18.0, 10.0, 205.0, 5710.0, 20.0, 160.0, false)
	Occlusion.weld_occluder(S9_FRONT_KEY, parent, bridge, {x = 5710.0, z = 160.0, hx = 9.0, hz = 103.0, top = 25.0})
	add_chapter_blocker(front_blockers, 5710.0, 58.0, 6.0, 6.0, 24.0, 0.0, "bridge-stair")
	add_chapter_blocker(front_blockers, 5710.0, 262.0, 6.0, 6.0, 24.0, 0.0, "bridge-stair")
	for z2 in [-110.0, 330.0]:
		var shelter = Grp.new()
		box(shelter, m.get("roof"), 86.0, 2.0, 22.0, 5820.0, 12.0, z2)
		box(shelter, m.get("glass"), 74.0, 8.0, 0.5, 5820.0, 7.0, z2 + 10.0, false)
		for dx in [-35.0, 35.0]:
			box(shelter, m.get("frame"), 2.0, 12.0, 2.0, 5820.0 + dx, 6.0, z2)
		Occlusion.weld_occluder(S9_FRONT_KEY, parent, shelter, {x = 5820.0, z = z2, hx = 43.0, hz = 11.0, top = 13.0})
	var facade = Grp.new()
	box(facade, m.get("panel"), 14.0, 36.0, 410.0, 6585.0, 18.0, -70.0)
	box(facade, m.get("panel"), 14.0, 36.0, 410.0, 6585.0, 18.0, 390.0)
	for z2 in [-230.0, -120.0, 0.0, 320.0, 440.0]:
		box(facade, m.get("glass"), 2.0, 24.0, 72.0, 6576.0, 14.0, z2, false)
	box(facade, m.get("roof"), 110.0, 3.0, 820.0, 6535.0, 38.0, 160.0)
	for z2 in [-260.0, -140.0, -20.0, 340.0, 460.0]:
		box(facade, m.get("frame"), 3.0, 36.0, 3.0, 6505.0, 18.0, z2)
	Occlusion.weld_occluder(S9_FRONT_KEY, parent, facade, {x = 6550.0, z = 160.0, hx = 55.0, hz = 440.0, top = 40.0})
	add_chapter_blocker(front_blockers, 6585.0, -70.0, 7.0, 205.0, 36.0, 0.0, "terminal-facade")
	add_chapter_blocker(front_blockers, 6585.0, 390.0, 7.0, 205.0, 36.0, 0.0, "terminal-facade")
	var wrecks = [
		[5360.0, 48.0, 0.08], [5570.0, 278.0, -0.12], [5880.0, 38.0, 0.05], [5940.0, 280.0, -0.06],
		[6120.0, -190.0, 0.02], [6150.0, 300.0, -0.04], [6330.0, 52.0, 0.1], [6385.0, 270.0, -0.08],
		[6450.0, -145.0, 0.04],
	]
	var _fn1 = func(_p1, i):
		var x4 = _p1[0]
		var z2 = _p1[1]
		var yaw = _p1[2]
		return build_front_car(parent, m, x4, z2, yaw, i + 1.0, "abandoned-vehicle")
	Kit.for_each_i(wrecks, _fn1)
	var parking_rows = Kit.flat_map(S9_FRONT_PARKING_COURTS, func(court): return [court.get("divider") - S9_PARK_ROW_OFFSET, court.get("divider") + S9_PARK_ROW_OFFSET])
	var divider_for = func(z2):
		return S9_FRONT_PARKING_COURTS.reduce(func(best, court): return court.get("divider") if absf(court.get("divider") - z2) < absf(best - z2) else best, S9_FRONT_PARKING_COURTS[0].get("divider"))
	var parked = 0.0
	for z2 in parking_rows:
		var x4 = 5760.0
		while x4 <= 6320.0:
			var divider_z = divider_for.call(z2)
			var yaw = -PI * 0.5 if divider_z > z2 else PI * 0.5
			build_front_car(parent, m, x4, z2, yaw, parked)
			front_parking_records.append({x = x4, z = z2, yaw = yaw, dividerZ = divider_z})
			parked += 1.0
			x4 += 70.0
	for x4 in [5850.0, 6070.0, 6290.0]:
		for court in S9_FRONT_PARKING_COURTS:
			build_parking_canopy(parent, m, x4, court.get("divider"))
	var van = 0.0
	for z2 in [-310.0, 510.0]:
		var x4 = 5600.0
		while x4 <= 6350.0:
			var _v1 = van
			van += 1.0
			build_front_van(parent, m, x4, z2, PI if z2 > 0.0 else 0.0, _v1)
			x4 += 150.0
	for _e1 in [[5820.0, -110.0, 0.0], [5820.0, 330.0, PI], [6395.0, -285.0, PI * 0.5], [6395.0, 445.0, PI * 0.5]]:
		var x4 = _e1[0]
		var z2 = _e1[1]
		var yaw = _e1[2]
		build_front_bus(parent, m, x4, z2, yaw, 1.0 if z2 > 0.0 else 0.0)
	for _e1 in [[5585.0, 25.0], [5585.0, 295.0], [6360.0, 15.0], [6360.0, 305.0]]:
		var x4 = _e1[0]
		var z2 = _e1[1]
		build_front_booth(parent, m, x4, z2, PI if z2 > 160.0 else 0.0)
	for _e1 in [[6490.0, -270.0], [6490.0, -85.0], [6490.0, 315.0], [6490.0, 485.0]]:
		var x4 = _e1[0]
		var z2 = _e1[1]
		build_trolley_bay(parent, m, x4, z2, PI * 0.5)
	for x4 in [5650.0, 5850.0, 6050.0, 6250.0, 6450.0]:
		build_front_mast(parent, m, x4, -345.0)
		build_front_mast(parent, m, x4, 535.0)
	for run in [
		[S9_FRONT_ROAD_START_X, 90.0, 5480.0, 90.0, 0.0, 1.0],
		[S9_FRONT_ROAD_START_X, 230.0, 5480.0, 230.0, 0.0, -1.0],
		[S9_FRONT_ROAD_START_X, 90.0, S9_FRONT_ROAD_START_X, 230.0, 1.0, 0.0],
		[5480.0, 65.0, 5520.0, 65.0, 0.0, 1.0], [5480.0, 255.0, 5520.0, 255.0, 0.0, -1.0],
		[5480.0, 65.0, 5480.0, 90.0, 1.0, 0.0], [5480.0, 230.0, 5480.0, 255.0, 1.0, 0.0],
		[5520.0, -330.0, 6570.0, -330.0, 0.0, 1.0], [5520.0, 490.0, 6570.0, 490.0, 0.0, -1.0],
		[5520.0, -330.0, 5520.0, 65.0, 1.0, 0.0], [5520.0, 255.0, 5520.0, 490.0, 1.0, 0.0],
	]:
		build_front_boundary_fence_run.callv([parent, m] + Kit.list(run))
	for z2 in [-275.0, -195.0, -115.0, -35.0, 335.0, 405.0]:
		build_front_utility_cabinet(parent, m, 5555.0, z2, 0.0)
		build_front_utility_cabinet(parent, m, 6515.0, z2, PI)
	for _e1 in [
		[5980.0, -35.0, 90.0, 18.0], [6150.0, 340.0, 110.0, 18.0], [6335.0, -25.0, 74.0, 18.0],
		[6425.0, 340.0, 84.0, 18.0],
	]:
		var x4 = _e1[0]
		var z2 = _e1[1]
		var sx = _e1[2]
		var sz = _e1[3]
		var planter = Grp.new()
		planter.position = Vector3(x4, 0.0, z2)
		box(planter, m.get("concrete"), sx, 3.0, sz, 0.0, 1.5, 0.0)
		var trees = []
		var i = -2.0
		while i <= 2.0:
			var tx = i * sx * 0.17
			var scale_ = 0.38 + Kit.band(i, 1.0) * 0.05
			build_tree(planter, m, tx, 0.0, scale_, true)
			trees.append({x = x4 + tx, z = z2, radius = 5.5 * scale_})
			i += 1.0
		front_planter_records.append({x = x4, z = z2, hx = sx * 0.5, hz = sz * 0.5, trees = trees})
		Occlusion.weld_occluder(S9_FRONT_KEY, parent, planter, {x = x4, z = z2, hx = sx * 0.5, hz = sz * 0.5, top = 8.0})
		add_chapter_blocker(front_blockers, x4, z2, sx * 0.5, sz * 0.5, 8.0, 0.0, "dropoff-planter")
	for z2 in [112.0, 208.0]:
		for x4 in [5520.0, 5600.0, 6040.0, 6120.0]:
			box(statics, m.get("concrete"), 22.0, 2.5, 5.0, x4, 1.25, z2)
			add_chapter_blocker(front_blockers, x4, z2, 11.0, 2.5, 3.0, 0.0, "security-barrier")
	for z2 in [72.0, 248.0]:
		var x4 = 5560.0
		while x4 <= 6500.0:
			cylinder(statics, m.get("steel"), 0.8, 4.5, x4, 2.25, z2, 8.0)
			count("frontBollard")
			x4 += 42.0
	for i in 36:
		var x4 = 5500.0 + fmod(i, 12.0) * 78.0
		var z2 = 103.0 + fmod(i, 2.0) * 17.0 if i < 18.0 else 200.0 + fmod(i, 2.0) * 17.0
		var cone = Msh.new(Geo.cone(1.0, 3.2, 8.0), m.get("hazard"))
		cone.position = Vector3(x4, 1.6, z2)
		statics.add(cone)
		count("frontSafetyCone")
	for z2 in [-120.0, 320.0]:
		var x4 = 5650.0
		while x4 <= 6350.0:
			box(statics, m.get("frame"), 28.0, 1.2, 8.0, x4, 2.3, z2)
			box(statics, m.get("panel"), 28.0, 3.0, 1.0, x4, 3.7, z2 + 3.5)
			count("frontBench")
			x4 += 100.0
	for i in 16:
		var x4 = 5620.0 + fmod(i, 8.0) * 112.0
		var z2 = -75.0 if i < 8.0 else 285.0
		box(statics, m.get("frame"), 5.0, 5.0, 5.0, x4, 2.5, z2)
		count("frontWasteBin")
	for i in 24:
		var x4 = 5690.0 + fmod(i, 8.0) * 82.0
		var z2 = -290.0 if i < 8.0 else 355.0 if i < 16.0 else 497.0
		var h = 4.0 + fmod(i, 2.0)
		box(statics, m.get("panel") if fmod(i, 3.0) else m.get("hazard"), 7.0, h, 5.0, x4, h * 0.5, z2)
		count("frontLuggage")
	for z2 in [-105.0, 325.0]:
		var x4 = 5930.0
		while x4 <= 6435.0:
			cylinder(statics, m.get("rubber"), 1.25, 0.7, x4 - 2.8, 1.5, z2, 8.0, "z")
			cylinder(statics, m.get("rubber"), 1.25, 0.7, x4 + 2.8, 1.5, z2, 8.0, "z")
			box(statics, m.get("frame"), 5.8, 1.1, 1.2, x4, 2.2, z2)
			box(statics, m.get("panel"), 2.8, 1.5, 2.2, x4, 3.0, z2)
			box(statics, m.get("hazard"), 1.0, 2.0, 0.7, x4 - 1.8, 3.8, z2, false)
			count("frontMotorcycle")
			x4 += 22.0
	for z2 in parking_rows:
		var x4 = 5745.0
		while x4 <= 6375.0:
			box(statics, m.get("concrete"), 10.0, 0.8, 2.2, x4, 0.4, z2 + signf(divider_for.call(z2) - z2) * S9_PARK_WHEEL_STOP_OFFSET, false)
			count("frontWheelStop")
			x4 += 35.0
	for z2 in [78.0, 242.0]:
		var x4 = 5500.0
		while x4 <= 6500.0:
			box(statics, m.get("hazard"), 2.0, 2.8, 2.0, x4, 1.4, z2, false)
			box(statics, m.get("white"), 1.3, 0.5, 2.1, x4, 2.2, z2, false)
			count("frontLaneDelineator")
			x4 += 42.0
	for z2 in [-295.0, -145.0, 365.0, 485.0]:
		var x4 = 5700.0
		while x4 <= 6400.0:
			box(statics, m.get("frame"), 24.0, 0.18, 4.0, x4, 0.1, z2, false)
			count("frontDrainGrate")
			x4 += 70.0
	static_batch.append_array(Batch.add_merged_static(parent, [statics]))
	create_marker(parent, m, "frontCheckpoint", S9_FRONT_CHECKPOINT.x, S9_FRONT_CHECKPOINT.z)
	create_marker(parent, m, "building", S9_BUILDING_ENTRY.x, S9_BUILDING_ENTRY.z)
	for x4 in [5050.0, 5430.0, 5820.0, 6180.0, 6470.0]:
		add_chapter_light(S9_FRONT_KEY, Palette.PAL.amber, 1.05, 125.0, x4, 26.0, 160.0)
	count("frontAccessRoad")
	count("frontParkingCourt", 2.0)


static func build_interior_chapter(parent, m):
	Tex.ground_mode("s9i", "indoor")
	var statics = Grp.new()
	var x = S9_INTERIOR_ORIGIN.x
	box(statics, m.get("floor"), 660.0, 0.5, 1080.0, x, -0.35, 0.0, false)
	var px = x - 300.0
	while px <= x + 300.0:
		box(statics, m.get("panel"), 0.55, 0.08, 1040.0, px, -0.02, 0.0, false)
		px += 40.0
	var pz = -500.0
	while pz <= 500.0:
		box(statics, m.get("panel"), 620.0, 0.08, 0.55, x, -0.01, pz, false)
		pz += 40.0
	box(statics, m.get("asphalt"), 270.0, 0.08, 700.0, x - 185.0, 0.03, -5.0, false)
	var record_zone = func(kind, px2, pz2, hx, hz, extra = null):
		var zone = Kit.merge([{kind = kind, x = px2, z = pz2, hx = hx, hz = hz}, Kit.or_(extra, {})])
		interior_layout_records.get("zones").append(zone)
		return zone
	var wall = func(sx, sz, px2, pz2, kind = "terminal-wall"):
		if kind == null:
			kind = "terminal-wall"
		var g = Grp.new()
		box(g, m.get("panel"), sx, 22.0, sz, px2, 11.0, pz2)
		Occlusion.weld_occluder(S9_INTERIOR_KEY, parent, g, {x = px2, z = pz2, hx = sx * 0.5, hz = sz * 0.5, top = 22.0})
		add_chapter_blocker(interior_blockers, px2, pz2, sx * 0.5, sz * 0.5, 22.0, 0.0, kind)
	wall.call(4.0, 785.0, x - 330.0, 147.5)
	wall.call(4.0, 235.0, x - 330.0, -422.5)
	wall.call(4.0, 723.0, x + 330.0, -178.5)
	wall.call(4.0, 285.0, x + 330.0, 397.5)
	wall.call(660.0, 4.0, x, 540.0)
	wall.call(660.0, 4.0, x, -540.0)
	var _fn1 = func(b):
		var c = s9_interior_cell_pos(b.get("col"), b.get("r0"))
		return {
			col = b.get("col"), x = c.x,
			z0 = S9_INTERIOR_GRID.get("z1") - (b.get("r1") + 1.0) * S9_INTERIOR_CELL,
			z1 = S9_INTERIOR_GRID.get("z1") - b.get("r0") * S9_INTERIOR_CELL,
		}
	var breach_bands = S9_INTERIOR_BREACHES.map(_fn1)
	var breach_at = func(px2): return Kit.find(breach_bands, func(b): return absf(px2 - b.x) <= S9_INTERIOR_CELL * 0.5)
	var partition_wall = func(thickness, depth, px2, pz2, kind):
		var band = breach_at.call(px2)
		var z0 = pz2 - depth * 0.5
		var z1 = pz2 + depth * 0.5
		if not band or band.get("z0", NAN) <= z0 or band.get("z1", NAN) >= z1:
			wall.call(thickness, depth, px2, pz2, kind)
			return
		wall.call(thickness, band.get("z0") - z0, px2, (z0 + band.get("z0")) * 0.5, kind)
		wall.call(thickness, z1 - band.get("z1"), px2, (band.get("z1") + z1) * 0.5, kind)
		var breach_parts = []
		Barricade.build_wall_breach(breach_parts, px2, (band.get("z0") + band.get("z1")) * 0.5, "ew", band.get("z1") - band.get("z0"), 22.0, thickness)
		for part in breach_parts:
			statics.add(part)
		interior_breach_records.append({
			col = band.get("col"), x = px2, z = (band.get("z0") + band.get("z1")) * 0.5,
			gap = band.get("z1") - band.get("z0"), kind = kind,
		})
	var build_restroom = func(cx, cz, width, depth, front_dir, left, right, back_z):
		var front_z = cz + front_dir * depth * 0.5
		var in_x0 = left + 1.5
		var in_x1 = right - 1.5
		var z_lo = cz - depth * 0.5
		var z_hi = cz + depth * 0.5
		var lane = breach_bands.filter(func(b): return b.x >= left - 1.0 and b.x <= right + 1.0 and b.get("z1", NAN) > z_lo and b.get("z0", NAN) < z_hi)
		var stall_limit = lane.reduce(func(limit, b): return minf(limit, absf(back_z - (b.get("z0") if front_dir > 0.0 else b.get("z1")))), INF)
		var stall_depth = minf(maxf(30.0, depth * 0.34), stall_limit)
		var stall_front = back_z + front_dir * stall_depth
		var usable = in_x1 - in_x0
		var cabins = maxf(2.0, floorf(usable / 27.0))
		var cabin_w = usable / cabins
		var mid_z = back_z + front_dir * stall_depth * 0.5
		for i in Kit.count(cabins):
			var px2 = in_x0 + cabin_w * (i + 0.5)
			var g = Grp.new()
			for side in [-1.0, 1.0]:
				box(g, m.get("panel"), 2.0, 15.0, stall_depth - 1.0, px2 + side * cabin_w * 0.5, 7.5, mid_z, false)
			box(g, m.get("white"), 9.0, 3.4, 11.0, px2, 1.7, back_z + front_dir * 8.0, false)
			box(g, m.get("white"), 11.0, 1.0, 12.0, px2, 3.7, back_z + front_dir * 8.5, false)
			box(g, m.get("white"), 12.0, 7.0, 3.4, px2, 5.5, back_z + front_dir * 2.6, false)
			box(g, m.get("steel"), 3.4, 0.8, 0.8, px2, 8.6, back_z + front_dir * 2.6, false)
			var hinge = px2 - cabin_w * 0.5 + 2.0
			var swing = front_dir * (0.6 if fmod(i, 2.0) else 1.0)
			var leaf_w = cabin_w - 5.0
			var leaf = box(g, m.get("panel"), leaf_w, 12.0, 1.6, hinge + leaf_w * 0.5 * cos(swing), 6.6, stall_front - front_dir * (1.2 + leaf_w * 0.5 * sin(absf(swing))), false)
			leaf.rotation.y = swing
			Occlusion.weld_occluder(S9_INTERIOR_KEY, parent, g, {x = px2, z = mid_z, hx = cabin_w * 0.5, hz = stall_depth * 0.5, top = 15.0})
			add_chapter_blocker(interior_blockers, px2, mid_z, cabin_w * 0.5 - 1.0, stall_depth * 0.5, 15.0, 0.0, "toilet-cubicle")
			interior_layout_records.toiletCubicles += 1.0
		var zone_back = (Kit.min_of(lane.map(func(b): return b.get("z0"))) if front_dir > 0.0 else Kit.max_of(lane.map(func(b): return b.get("z1")))) if lane.size() else stall_front
		var zone_depth = absf(zone_back - front_z)
		var slots = maxf(1.0, minf(3.0, floorf((zone_depth - 24.0) / 21.0)))
		var fixture_z = func(t): return front_z + front_dir * (20.0 + t * 21.0)
		var bank_z = front_z + front_dir * (20.0 + (slots - 1.0) * 21.0 * 0.5)
		var bank_len = 13.0 + (slots - 1.0) * 21.0
		if true:
			var basin_x = in_x0 + 5.0
			var g = Grp.new()
			box(g, m.get("panel"), 10.0, 4.0, bank_len, basin_x, 7.0, bank_z, false)
			box(g, m.get("frame"), 9.0, 3.0, bank_len - 2.0, basin_x, 4.5, bank_z, false)
			box(g, m.get("glass"), 0.5, 11.0, bank_len - 3.0, in_x0 + 0.4, 15.0, bank_z, false)
			for t in Kit.count(slots):
				cylinder(g, m.get("white"), 3.1, 1.6, basin_x + 1.0, 9.4, fixture_z.call(t), 10.0)
				box(g, m.get("steel"), 1.0, 3.0, 1.0, basin_x - 3.2, 10.5, fixture_z.call(t), false)
				interior_layout_records.toiletBasins += 1.0
			Occlusion.weld_occluder(S9_INTERIOR_KEY, parent, g, {x = basin_x, z = bank_z, hx = 5.0, hz = bank_len * 0.5, top = 20.0})
			add_chapter_blocker(interior_blockers, basin_x, bank_z, 5.0, bank_len * 0.5, 9.0, 0.0, "toilet-basin-counter")
		if true:
			var urinal_x = in_x1 - 4.0
			var g = Grp.new()
			for t in Kit.count(slots):
				var pz2 = fixture_z.call(t)
				box(g, m.get("white"), 7.0, 9.0, 8.0, urinal_x, 8.0, pz2, false)
				box(g, m.get("white"), 7.0, 2.0, 9.5, urinal_x, 4.6, pz2, false)
				box(g, m.get("glass"), 6.0, 13.0, 0.5, urinal_x, 9.0, pz2 + front_dir * 5.6, false)
				interior_layout_records.toiletUrinals += 1.0
			Occlusion.weld_occluder(S9_INTERIOR_KEY, parent, g, {x = urinal_x, z = bank_z, hx = 4.0, hz = bank_len * 0.5, top = 15.0})
			add_chapter_blocker(interior_blockers, urinal_x, bank_z, 4.0, bank_len * 0.5, 13.0, 0.0, "toilet-urinal-row")
		box(statics, m.get("frame"), 5.0, 7.0, 5.0, in_x0 + 7.0, 3.5, front_z - front_dir * 10.0, false)
		box(statics, m.get("panel"), 4.0, 4.0, 2.5, in_x1 - 3.0, 12.0, front_z - front_dir * 28.0, false)
		var leaf_reach = 0.5 + (1.0 - Doors.DOOR_OPEN_REVEAL) / 2.0
		var opening = minf(usable / (2.0 * leaf_reach), maxf(Cfg.data.player.radius * 4.0, 42.0))
		var stub = (usable - opening) * 0.5
		if stub > 1.0:
			wall.call(stub, 3.0, in_x0 + stub * 0.5, front_z, "toilet-front-wall")
			wall.call(stub, 3.0, in_x1 - stub * 0.5, front_z, "toilet-front-wall")
		for side in [-1.0, 1.0]:
			box(statics, m.get("frame"), 2.5, 22.0, 4.0, cx + side * opening * 0.5, 11.0, front_z, false)
		box(statics, m.get("frame"), opening + 5.0, 3.0, 4.0, cx, 20.5, front_z, false)
		var door = Doors.build_split_door(statics, m.get("glass"), cx, 9.5, front_z, opening, 19.0, 1.6)
		Doors.set_split_door_open(door, 1.0)
		interior_layout_records.get("toiletDoors").append({
			x = cx, z = front_z, opening = opening,
			clear = 2.0 * (Doors.split_door_leaf_offset(door, 1.0) - door.get("leafSpan") * 0.5),
			leafReach = opening * leaf_reach,
		})
	var build_amenity = func(kind, cx, cz, width, depth, front_dir, row):
		var left = cx - width * 0.5
		var right = cx + width * 0.5
		var back_z = cz - front_dir * depth * 0.5
		box(statics, m.get("wood"), width - 5.0, 0.14, depth - 5.0, cx, -0.02, cz, false)
		partition_wall.call(3.0, depth, left, cz, "%s-partition" % [Kit.s(kind)])
		partition_wall.call(3.0, depth, right, cz, "%s-partition" % [Kit.s(kind)])
		wall.call(width, 3.0, cx, back_z, "%s-back-wall" % [Kit.s(kind)])
		box(statics, m.get("frame"), width, 2.0, 3.0, cx, 18.0, cz + front_dir * depth * 0.5)
		var in_l = left + 3.0
		var in_r = right - 3.0
		var seed = floorf(cx * 0.37 + cz * 0.11 + 0.5)
		var goods = [m.get("hazard"), m.get("tech"), m.get("white"), m.get("leaf"), m.get("wood"), m.get("steel")]
		var lane_bands = breach_bands.filter(func(b): return b.x >= left - 14.0 and b.x <= right + 14.0)
		var clears_lane = func(pz2, hz):
			return not lane_bands.any(func(b): return pz2 - hz < b.get("z1") + Cfg.data.player.radius and pz2 + hz > b.get("z0") - Cfg.data.player.radius)
		if kind == "souvenir":
			if true:
				var g = Grp.new()
				var wz = back_z + front_dir * 7.0
				box(g, m.get("panel"), width - 12.0, 21.0, 5.0, cx, 10.5, wz, false)
				var n = maxf(3.0, floorf((width - 22.0) / 11.0 + 0.5))
				for t in 3:
					var sy = 5.4 + t * 5.2
					box(g, m.get("wood"), width - 14.0, 0.8, 6.0, cx, sy, wz + front_dir * 1.6, false)
					for i in Kit.count(n):
						var h = ihash(seed + i * 13.0 + t * 71.0)
						box(g, goods[fmod(i + t * 2.0, goods.size())], 5.4, 2.4 + h * 2.2, 4.6, cx - (width - 22.0) * 0.5 + (i + 0.5) * (width - 22.0) / n, sy + 1.6 + h * 1.1, wz + front_dir * 1.6, false)
					fixture("souvenirShelfTier")
				Occlusion.weld_occluder(S9_INTERIOR_KEY, parent, g, {x = cx, z = wz, hx = (width - 12.0) * 0.5, hz = 4.5, top = 21.0})
				add_chapter_blocker(interior_blockers, cx, wz, (width - 12.0) * 0.5, 4.5, 21.0, 0.0, "souvenir-wall-shelf")
			var g_half = 5.1
			var aisle = (width - 6.0 - 4.0 * g_half) / 3.0
			var g_off = aisle * 0.5 + g_half
			var gz = back_z + front_dir * 34.0
			var sides = [-1.0, 1.0] if aisle >= Cfg.data.player.radius * 2.0 + 2.0 else [0.0]
			interior_layout_records.get("shopAisles").append({
				kind = kind, row = row, gondolas = sides.size(),
				aisle = aisle if sides.size() > 1.0 else (width - 6.0 - 2.0 * g_half) * 0.5,
			})
			for side in sides:
				var px2 = cx + side * g_off
				var g = Grp.new()
				box(g, m.get("frame"), 9.0, 1.4, 36.0, px2, 0.7, gz, false)
				box(g, m.get("panel"), 4.0, 12.0, 34.0, px2, 6.5, gz, false)
				for face in [-1.0, 1.0]:
					for t in 3:
						var sy = 3.2 + t * 3.8
						box(g, m.get("wood"), 3.6, 0.6, 33.0, px2 + face * 3.2, sy, gz, false)
						for k in 6:
							var h = ihash(seed + side * 211.0 + face * 53.0 + t * 17.0 + k)
							box(g, goods[fmod(k + t + (side + 1.0) + (face + 1.0), goods.size())], 2.8, 1.9 + h * 1.5, 3.8, px2 + face * 3.2, sy + 1.2 + h * 0.75, gz - 15.0 + k * 6.0, false)
				box(g, m.get("hazard"), 5.0, 0.9, 30.0, px2, 13.2, gz, false)
				Occlusion.weld_occluder(S9_INTERIOR_KEY, parent, g, {x = px2, z = gz, hx = g_half, hz = 18.0, top = 13.6})
				add_chapter_blocker(interior_blockers, px2, gz, g_half, 18.0, 13.6, 0.0, "souvenir-gondola")
				fixture("souvenirGondola")
			if true:
				var px2 = in_l + 9.0
				var pz2 = back_z + front_dir * 76.0
				if clears_lane.call(pz2, 11.0):
					box(statics, m.get("wood"), 16.0, 6.4, 20.0, px2, 3.2, pz2)
					box(statics, m.get("panel"), 18.0, 1.1, 22.0, px2, 6.9, pz2, false)
					box(statics, m.get("steel"), 6.0, 3.0, 8.0, px2 + 1.0, 8.6, pz2 - front_dir * 5.0, false)
					box(statics, m.get("tech"), 0.4, 4.6, 7.0, px2 + 6.5, 9.6, pz2 + front_dir * 3.0, false)
					box(statics, m.get("frame"), 3.0, 7.0, 3.0, px2 - 4.0, 3.5, pz2 + front_dir * 9.0, false)
					add_chapter_blocker(interior_blockers, px2, pz2, 9.0, 11.0, 8.0, 0.0, "souvenir-checkout")
					fixture("souvenirCheckout")
			for side in [-1.0, 1.0]:
				var px2 = cx + side * (width * 0.5 - 13.0)
				var pz2 = back_z + front_dir * 96.0
				cylinder(statics, m.get("frame"), 0.9, 13.0, px2, 6.5, pz2, 8.0)
				cylinder(statics, m.get("steel"), 3.4, 0.7, px2, 1.0, pz2, 10.0)
				for f in 4:
					var a = f * PI / 4.0
					var fin = box(statics, goods[fmod(f + side + 1.0, goods.size())], 5.4, 8.0, 0.5, px2 + cos(a) * 2.7, 8.0, pz2 - sin(a) * 2.7, false)
					fin.rotation.y = a
				fixture("souvenirCarousel")
		elif kind == "restaurant":
			if true:
				var g = Grp.new()
				var wz = back_z + front_dir * 9.0
				box(g, m.get("panel"), width - 14.0, 6.5, 12.0, cx, 3.2, wz, false)
				box(g, m.get("steel"), width - 12.0, 1.1, 14.0, cx, 7.2, wz, false)
				var bays = maxf(3.0, floorf((width - 30.0) / 20.0 + 0.5))
				for i in Kit.count(bays):
					var px2 = cx - (width - 30.0) * 0.5 + (i + 0.5) * (width - 30.0) / bays
					box(g, m.get("frame"), 15.0, 1.6, 9.0, px2, 8.4, wz, false)
					box(g, m.get("hazard"), 13.0, 0.5, 7.0, px2, 9.3, wz, false)
					box(g, m.get("steel"), 16.0, 1.2, 10.0, px2, 14.6, wz, false)
					for sx in [-7.0, 7.0]:
						box(g, m.get("frame"), 1.2, 6.0, 1.2, px2 + sx, 11.6, wz - front_dir * 4.0, false)
					fixture("restaurantWarmer")
				for sx in [-(width - 30.0) * 0.5 - 3.0, (width - 30.0) * 0.5 + 3.0]:
					cylinder(g, m.get("white"), 3.2, 3.0, cx + sx, 9.6, wz + front_dir * 3.4, 12.0)
				Occlusion.weld_occluder(S9_INTERIOR_KEY, parent, g, {x = cx, z = wz, hx = (width - 12.0) * 0.5, hz = 7.0, top = 15.5})
				add_chapter_blocker(interior_blockers, cx, wz, (width - 12.0) * 0.5, 7.0, 15.5, 0.0, "restaurant-servery")
				fixture("restaurantServery")
			for ox in [-0.26, 0.26]:
				for oz in [-0.2, 0.2]:
					var px2 = cx + ox * width
					var pz2 = cz + oz * depth
					cylinder(statics, m.get("steel"), 1.6, 3.4, px2, 1.7, pz2, 8.0)
					cylinder(statics, m.get("steel"), 5.5, 0.6, px2, 0.3, pz2, 10.0)
					box(statics, m.get("wood"), 18.0, 1.8, 12.0, px2, 4.3, pz2)
					for sx in [-5.0, 5.0]:
						cylinder(statics, m.get("white"), 2.4, 0.5, px2 + sx, 5.5, pz2, 10.0)
						cylinder(statics, m.get("glass"), 0.9, 2.4, px2 + sx - 3.4, 6.4, pz2 + 3.6, 8.0)
					box(statics, m.get("frame"), 2.2, 3.4, 2.2, px2, 6.9, pz2 - 3.8, false)
					for _e1 in [[-11.0, 0.0], [11.0, 0.0], [0.0, -9.0], [0.0, 9.0]]:
						var dx = _e1[0]
						var dz = _e1[1]
						var seat = Grp.new()
						seat.position = Vector3(px2 + dx, 0.0, pz2 + dz)
						seat.rotation.y = (PI * 0.5 if dx < 0.0 else -PI * 0.5) if dx else 0.0 if dz < 0.0 else PI
						box(seat, m.get("panel"), 7.0, 1.2, 7.0, 0.0, 3.4, 0.0)
						box(seat, m.get("panel"), 7.0, 6.0, 1.3, 0.0, 6.2, -3.0)
						for _e2 in [[-2.6, -2.6], [2.6, -2.6], [-2.6, 2.6], [2.6, 2.6]]:
							var lx = _e2[0]
							var lz = _e2[1]
							box(seat, m.get("frame"), 0.9, 3.4, 0.9, lx, 1.7, lz, false)
						statics.add(seat)
						fixture("restaurantChair")
					add_chapter_blocker(interior_blockers, px2, pz2, 9.0, 6.0, 5.0, 0.0, "restaurant-table")
					fixture("restaurantTable")
			if true:
				var px2 = in_r - 6.5
				var pz2 = cz + front_dir * depth * 0.3
				if clears_lane.call(pz2, 8.0):
					box(statics, m.get("frame"), 12.0, 9.0, 14.0, px2, 4.5, pz2)
					box(statics, m.get("panel"), 13.0, 1.2, 15.0, px2, 9.6, pz2, false)
					box(statics, m.get("rubber"), 8.0, 3.0, 9.0, px2, 11.7, pz2, false)
					add_chapter_blocker(interior_blockers, px2, pz2, 6.5, 7.5, 12.0, 0.0, "restaurant-tray-return")
					fixture("restaurantTrayReturn")
		elif kind == "cafe":
			var counter_z = back_z + front_dir * 22.0
			var cw = width - 16.0
			if true:
				var g = Grp.new()
				var wz = back_z + front_dir * 7.0
				box(g, m.get("wood"), width - 16.0, 9.0, 6.0, cx, 4.5, wz, false)
				box(g, m.get("steel"), width - 14.0, 1.0, 8.0, cx, 9.5, wz, false)
				var n = maxf(4.0, floorf((width - 24.0) / 8.0 + 0.5))
				for t in 2:
					var sy = 13.0 + t * 5.0
					box(g, m.get("frame"), width - 18.0, 0.7, 5.5, cx, sy, wz, false)
					for i in Kit.count(n):
						var h = ihash(seed + i * 29.0 + t * 131.0)
						cylinder(g, m.get("white") if h > 0.55 else m.get("wood"), 1.5, 2.4 + h * 1.8, cx - (width - 24.0) * 0.5 + (i + 0.5) * (width - 24.0) / n, sy + 1.6 + h * 0.9, wz, 8.0)
					fixture("cafeBackShelf")
				box(g, m.get("tech"), width * 0.3, 5.0, 0.4, cx, 20.5, wz - front_dir * 3.4, false)
				Occlusion.weld_occluder(S9_INTERIOR_KEY, parent, g, {x = cx, z = wz, hx = (width - 14.0) * 0.5, hz = 4.0, top = 21.0})
				add_chapter_blocker(interior_blockers, cx, wz, (width - 14.0) * 0.5, 4.0, 21.0, 0.0, "cafe-back-bar")
				fixture("cafeBackBar")
			box(statics, m.get("panel"), cw, 8.0, 11.0, cx, 4.0, counter_z)
			box(statics, m.get("wood"), cw + 3.0, 1.4, 13.0, cx, 8.7, counter_z)
			box(statics, m.get("steel"), cw, 0.8, 1.2, cx, 1.4, counter_z + front_dir * 5.6, false)
			if true:
				var dx = cx - cw * 0.28
				box(statics, m.get("frame"), cw * 0.3, 1.0, 11.0, dx, 9.7, counter_z, false)
				box(statics, m.get("glass"), cw * 0.3, 7.0, 10.0, dx, 13.2, counter_z, false)
				for t in 2:
					box(statics, m.get("wood"), cw * 0.26, 0.5, 8.0, dx, 11.0 + t * 3.0, counter_z, false)
				fixture("cafeDisplayCase")
			if true:
				var mx = cx + cw * 0.3
				box(statics, m.get("steel"), 13.0, 8.0, 8.0, mx, 13.4, counter_z, false)
				box(statics, m.get("frame"), 14.0, 1.2, 9.0, mx, 17.8, counter_z, false)
				for sx in [-3.5, 3.5]:
					cylinder(statics, m.get("frame"), 0.7, 3.4, mx + sx, 11.2, counter_z - front_dir * 3.6, 8.0)
				cylinder(statics, m.get("steel"), 2.6, 7.0, mx + 9.0, 12.9, counter_z, 10.0)
				box(statics, m.get("tech"), 4.5, 3.0, 0.4, mx - 11.0, 12.4, counter_z - front_dir * 4.2, false)
				fixture("cafeMachine")
			add_chapter_blocker(interior_blockers, cx, counter_z, (cw + 3.0) * 0.5, 6.5, 9.5, 0.0, "cafe-counter")
			fixture("cafeCounter")
			var i = -2.0
			while i <= 2.0:
				var px2 = cx + i * (width - 24.0) / 5.0
				var pz2 = counter_z + front_dir * 15.0
				cylinder(statics, m.get("steel"), 0.9, 6.0, px2, 3.0, pz2, 8.0)
				cylinder(statics, m.get("panel"), 2.6, 1.1, px2, 6.5, pz2, 10.0)
				cylinder(statics, m.get("frame"), 2.0, 0.4, px2, 1.8, pz2, 10.0)
				fixture("cafeStool")
				i += 1.0
			for side in [-1.0, 1.0]:
				var px2 = cx + side * width * 0.26
				var pz2 = back_z + front_dir * (depth - 42.0)
				if not clears_lane.call(pz2, 9.0):
					continue
				cylinder(statics, m.get("steel"), 1.4, 4.0, px2, 2.0, pz2, 8.0)
				cylinder(statics, m.get("steel"), 4.6, 0.5, px2, 0.25, pz2, 10.0)
				cylinder(statics, m.get("wood"), 8.0, 1.4, px2, 4.7, pz2, 12.0)
				cylinder(statics, m.get("white"), 2.0, 0.4, px2 - 2.6, 5.6, pz2 + 1.4, 10.0)
				for dz in [-11.0, 11.0]:
					var seat = Grp.new()
					seat.position = Vector3(px2, 0.0, pz2 + dz)
					seat.rotation.y = 0.0 if dz < 0.0 else PI
					box(seat, m.get("panel"), 7.0, 1.2, 7.0, 0.0, 3.4, 0.0)
					box(seat, m.get("panel"), 7.0, 5.5, 1.3, 0.0, 6.0, -3.0)
					for _e1 in [[-2.6, -2.6], [2.6, -2.6], [-2.6, 2.6], [2.6, 2.6]]:
						var lx = _e1[0]
						var lz = _e1[1]
						box(seat, m.get("frame"), 0.9, 3.4, 0.9, lx, 1.7, lz, false)
					statics.add(seat)
				add_chapter_blocker(interior_blockers, px2, pz2, 8.0, 8.0, 6.1, 0.0, "cafe-table")
				fixture("cafeTable")
		else:
			build_restroom.call(cx, cz, width, depth, front_dir, left, right, back_z)
		record_zone.call(kind, cx, cz, width * 0.5, depth * 0.5, {row = row})
		interior_layout_records.get("amenityRows")[row].append(kind)
	build_amenity.call("souvenir", x - 275.0, 450.0, 80.0, 170.0, -1.0, "north")
	build_amenity.call("restaurant", x - 165.0, 450.0, 130.0, 170.0, -1.0, "north")
	build_amenity.call("cafe", x - 48.0, 450.0, 95.0, 170.0, -1.0, "north")
	build_amenity.call("toilet", x + 43.0, 450.0, 75.0, 170.0, -1.0, "north")
	build_amenity.call("souvenir", x - 285.0, -450.0, 60.0, 170.0, 1.0, "south")
	build_amenity.call("restaurant", x - 190.0, -450.0, 125.0, 170.0, 1.0, "south")
	build_amenity.call("cafe", x - 70.0, -450.0, 105.0, 170.0, 1.0, "south")
	build_amenity.call("toilet", x + 35.0, -450.0, 95.0, 170.0, 1.0, "south")
	record_zone.call("checkin-hall", x + 205.0, 70.0, 115.0, 445.0)
	var island_c = x + 197.0
	var island_half = 98.0
	for z in [455.0, 350.0]:
		box(statics, m.get("frame"), island_half * 2.0, 1.1, 22.0, island_c, 0.7, z)
		box(statics, m.get("panel"), island_half * 2.0, 1.3, 24.0, island_c, 5.9, z)
		for sx in [-1.0, 1.0]:
			box(statics, m.get("frame"), 4.0, 7.0, 24.0, island_c + sx * (island_half - 2.0), 3.2, z, false)
		var i = -4.0
		while i <= 4.0:
			var px2 = island_c + i * 22.0
			box(statics, m.get("panel"), 19.0, 5.0, 16.0, px2, 2.6, z)
			box(statics, m.get("steel"), 20.0, 0.9, 1.4, px2, 1.0, z - 8.4, false)
			box(statics, m.get("tech"), 9.0, 2.2, 0.3, px2, 5.1, z - 8.1, false)
			cylinder(statics, m.get("frame"), 0.8, 4.0, px2 - 3.0, 8.5, z + 5.0, 8.0)
			var mon = box(statics, m.get("tech"), 9.0, 6.0, 0.5, px2 - 3.0, 13.0, z + 5.0, false)
			mon.rotation.x = 0.16
			box(statics, m.get("frame"), 10.0, 0.5, 5.0, px2 - 3.0, 6.9, z + 3.0, false)
			box(statics, m.get("steel"), 5.0, 4.0, 6.0, px2 + 6.0, 8.6, z + 4.0, false)
			box(statics, m.get("hazard"), 4.0, 0.4, 3.0, px2 + 6.0, 10.8, z + 4.0, false)
			fixture("checkinAgentStation")
			i += 1.0
		add_chapter_blocker(interior_blockers, island_c, z, island_half, 12.0, 7.2, 0.0, "checkin-island")
		interior_layout_records.checkinCounters += 1.0
		var belt_z = z - 20.0
		box(statics, m.get("frame"), island_half * 2.0, 3.4, 13.0, island_c, 1.7, belt_z)
		box(statics, m.get("rubber"), island_half * 2.0 - 4.0, 0.7, 10.0, island_c, 3.7, belt_z, false)
		for dz in [-6.2, 6.2]:
			box(statics, m.get("steel"), island_half * 2.0, 1.2, 1.2, island_c, 4.4, belt_z + dz, false)
		var i2 = -4.0
		while i2 <= 4.0:
			var px2 = island_c + i2 * 22.0
			for r in 5:
				cylinder(statics, m.get("steel"), 0.8, 9.6, px2 - 8.8 + r * 4.4, 4.2, belt_z, 8.0, "z")
			box(statics, m.get("hazard"), 13.0, 0.3, 9.0, px2, 4.15, belt_z, false)
			var h = ihash(floorf(px2 + 300000.0 + 0.5) + floorf(z + 0.5) * 7.0)
			if h > 0.42:
				var bag = box(statics, m.get("wood") if h > 0.72 else m.get("panel"), 9.0 + h * 3.0, 6.0 + h * 3.0, 6.4, px2, 7.6 + h * 1.5, belt_z)
				bag.rotation.y = (h - 0.5) * 0.5
				box(statics, m.get("steel"), 3.0, 0.8, 1.2, px2, 11.0 + h * 3.0, belt_z, false)
				fixture("checkinBag")
			fixture("checkinBagDrop")
			i2 += 1.0
		add_chapter_blocker(interior_blockers, island_c, belt_z, island_half, 7.0, 5.0, 0.0, "checkin-bag-drop")
		var i3 = -4.0
		while i3 <= 4.0:
			for dz in [-35.0, -65.0]:
				var px2 = island_c + i3 * 22.0
				cylinder(statics, m.get("frame"), 0.7, 3.0, px2, 1.5, z + dz, 8.0)
				cylinder(statics, m.get("steel"), 1.9, 0.5, px2, 0.25, z + dz, 10.0)
				if i3 < 4.0:
					box(statics, m.get("frame"), 21.0, 0.35, 0.35, px2 + 11.0, 2.7, z + dz, false)
			i3 += 1.0
	for i in 4:
		var px2 = x + 135.0 + i * 48.0
		var pz2 = -35.0
		box(statics, m.get("frame"), 13.0, 1.4, 11.0, px2, 0.7, pz2)
		box(statics, m.get("panel"), 10.0, 8.0, 8.0, px2, 5.2, pz2)
		box(statics, m.get("frame"), 11.5, 1.0, 9.0, px2, 9.6, pz2, false)
		var head = box(statics, m.get("panel"), 11.0, 8.4, 3.4, px2, 13.6, pz2 - 1.4, false)
		head.rotation.x = -0.22
		var screen = box(statics, m.get("tech"), 8.4, 6.4, 0.4, px2, 13.7, pz2 - 3.0, false)
		screen.rotation.x = -0.22
		box(statics, m.get("tech"), 5.0, 0.5, 2.6, px2 - 2.4, 10.0, pz2 - 3.4, false)
		box(statics, m.get("steel"), 4.6, 0.9, 3.0, px2 + 2.6, 9.9, pz2 - 3.2, false)
		box(statics, m.get("frame"), 3.4, 3.6, 2.6, px2 + 4.4, 6.6, pz2 - 4.2, false)
		box(statics, m.get("hazard"), 2.6, 0.35, 1.8, px2 - 4.2, 9.9, pz2 - 3.6, false)
		for sx in [-1.0, 1.0]:
			box(statics, m.get("frame"), 0.8, 11.0, 7.0, px2 + sx * 5.6, 5.5, pz2 + 0.5, false)
		add_chapter_blocker(interior_blockers, px2, pz2, 6.5, 5.5, 16.0, 0.0, "self-check-kiosk")
		interior_layout_records.selfCheckKiosks += 1.0
		fixture("kioskScanner")
		fixture("kioskPrinter")
	record_zone.call("security-screening", x + 25.0, 45.0, 70.0, 190.0)
	wall.call(140.0, 4.0, x + 25.0, 235.0, "security-wall")
	wall.call(140.0, 4.0, x + 25.0, -145.0, "security-wall")
	for px2 in [x - 45.0, x + 95.0]:
		wall.call(4.0, 165.0, px2, -62.5, "security-wall")
		wall.call(4.0, 145.0, px2, 162.5, "security-wall")
	box(statics, m.get("white"), 132.0, 0.1, 370.0, x + 25.0, 0.06, 45.0, false)
	for lane_z in [55.0, -55.0]:
		var gate_x = x + 25.0
		for dz in [-12.0, 12.0]:
			var g = Grp.new()
			box(g, m.get("panel"), 4.4, 22.0, 5.0, gate_x, 11.0, lane_z + dz, false)
			box(g, m.get("frame"), 6.0, 1.4, 7.0, gate_x, 0.7, lane_z + dz, false)
			box(g, m.get("frame"), 5.4, 1.2, 6.0, gate_x, 21.8, lane_z + dz, false)
			box(g, m.get("tech"), 0.4, 16.0, 2.6, gate_x - 2.3, 11.0, lane_z + dz - signf(dz) * 0.6, false)
			Occlusion.weld_occluder(S9_INTERIOR_KEY, parent, g, {x = gate_x, z = lane_z + dz, hx = 3.0, hz = 3.5, top = 22.0})
			add_chapter_blocker(interior_blockers, gate_x, lane_z + dz, 2.2, 2.5, 22.0, 0.0, "security-scanner-post")
			fixture("securityArchPillar")
		box(statics, m.get("frame"), 5.0, 2.4, 28.0, gate_x, 22.6, lane_z, false)
		box(statics, m.get("hazard"), 4.0, 1.2, 26.0, gate_x, 21.0, lane_z, false)
		box(statics, m.get("hazard"), 5.4, 0.12, 24.0, gate_x, 0.08, lane_z, false)
		fixture("securityArch")
		if true:
			var mx = x + 68.0
			var mz = lane_z + 21.0
			var g = Grp.new()
			box(g, m.get("frame"), 36.0, 4.6, 10.0, mx, 2.3, mz, false)
			for r in 12:
				cylinder(g, m.get("steel"), 0.9, 9.4, mx - 16.5 + r * 3.0, 5.1, mz, 8.0, "z")
			box(g, m.get("panel"), 17.0, 13.0, 10.0, mx, 10.5, mz, false)
			box(g, m.get("frame"), 18.0, 1.4, 11.0, mx, 17.4, mz, false)
			box(g, m.get("tech"), 15.0, 0.4, 8.0, mx, 4.9, mz, false)
			for sx in [-8.6, 8.6]:
				box(g, m.get("rubber"), 0.8, 8.4, 8.4, mx + sx, 8.4, mz, false)
			box(g, m.get("hazard"), 17.0, 0.9, 10.2, mx, 16.4, mz, false)
			Occlusion.weld_occluder(S9_INTERIOR_KEY, parent, g, {x = mx, z = mz, hx = 18.0, hz = 5.0, top = 18.0})
			add_chapter_blocker(interior_blockers, mx, mz, 18.0, 5.0, 14.0, 0.0, "security-xray")
			fixture("securityXray")
			for t in 4:
				box(statics, m.get("panel"), 11.0, 1.1, 8.0, mx + 12.0, 5.6 + t * 1.2, mz, false)
			fixture("securityTrayStack")
		if true:
			var ox = x + 68.0
			var oz = lane_z + 21.0 + (15.0 if lane_z > 0.0 else -15.0)
			box(statics, m.get("panel"), 20.0, 7.5, 9.0, ox, 3.7, oz)
			box(statics, m.get("frame"), 21.0, 1.0, 10.0, ox, 7.9, oz, false)
			var scr = box(statics, m.get("tech"), 15.0, 6.4, 0.5, ox, 11.8, oz + (1.6 if lane_z > 0.0 else -1.6), false)
			scr.rotation.x = -0.2 if lane_z > 0.0 else 0.2
			box(statics, m.get("frame"), 9.0, 0.5, 4.0, ox, 8.8, oz - (2.6 if lane_z > 0.0 else -2.6), false)
			add_chapter_blocker(interior_blockers, ox, oz, 10.5, 5.0, 9.0, 0.0, "security-console")
			fixture("securityConsole")
		if true:
			var px2 = gate_x - 16.0
			var pz2 = lane_z + 20.0
			box(statics, m.get("panel"), 7.0, 9.0, 7.0, px2, 4.5, pz2)
			box(statics, m.get("frame"), 8.0, 1.0, 8.0, px2, 9.5, pz2, false)
			box(statics, m.get("tech"), 5.0, 0.4, 4.0, px2, 10.1, pz2, false)
			add_chapter_blocker(interior_blockers, px2, pz2, 4.0, 4.0, 10.0, 0.0, "security-podium")
			fixture("securityPodium")
		for i in 3:
			for dz in [-11.0, 11.0]:
				var px2 = gate_x + 20.0 + i * 15.0
				cylinder(statics, m.get("frame"), 0.7, 3.2, px2, 1.6, lane_z + dz, 8.0)
				cylinder(statics, m.get("steel"), 1.9, 0.5, px2, 0.25, lane_z + dz, 10.0)
				if i < 2.0:
					box(statics, m.get("frame"), 15.0, 0.35, 0.35, px2 + 7.5, 2.9, lane_z + dz, false)
		interior_layout_records.securityLanes += 1.0
	record_zone.call("departure-concourse", x - 185.0, -5.0, 130.0, 350.0)
	for dx in S9_SEAT_XS:
		for z in S9_SEAT_ZS:
			if seat_skipped(dx, z):
				continue
			var px2 = x + dx
			box(statics, m.get("frame"), 34.0, 1.2, 13.0, px2, 1.2, z)
			var i = -1.0
			while i <= 2.0:
				box(statics, m.get("panel"), 7.0, 3.0, 9.0, px2 + (i - 0.5) * 8.0, 2.8, z)
				box(statics, m.get("panel"), 7.0, 5.0, 2.0, px2 + (i - 0.5) * 8.0, 4.2, z + 5.0)
				i += 1.0
			add_chapter_blocker(interior_blockers, px2, z, 17.0, 7.0, 5.0, 0.0, "departure-seating")
			interior_layout_records.seatBanks += 1.0
	record_zone.call("central-cafe", x + 28.0, -255.0, 55.0, 40.0)
	box(statics, m.get("frame"), 90.0, 1.0, 30.0, x + 28.0, 0.5, -255.0)
	box(statics, m.get("panel"), 100.0, 8.0, 18.0, x + 28.0, 4.0, -255.0)
	box(statics, m.get("wood"), 104.0, 1.5, 21.0, x + 28.0, 8.8, -255.0)
	box(statics, m.get("steel"), 100.0, 0.8, 1.2, x + 28.0, 1.4, -246.0, false)
	if true:
		box(statics, m.get("frame"), 26.0, 1.0, 15.0, x - 4.0, 9.8, -255.0, false)
		box(statics, m.get("glass"), 26.0, 7.0, 14.0, x - 4.0, 13.2, -255.0, false)
		for t in 2:
			box(statics, m.get("wood"), 23.0, 0.5, 11.0, x - 4.0, 11.0 + t * 3.0, -255.0, false)
		fixture("centralCafeDisplayCase")
		box(statics, m.get("steel"), 14.0, 8.0, 9.0, x + 46.0, 13.5, -255.0, false)
		box(statics, m.get("frame"), 15.0, 1.2, 10.0, x + 46.0, 17.9, -255.0, false)
		for sx in [-3.8, 3.8]:
			cylinder(statics, m.get("frame"), 0.7, 3.4, x + 46.0 + sx, 11.3, -259.0, 8.0)
		cylinder(statics, m.get("steel"), 2.6, 7.0, x + 57.0, 13.0, -255.0, 10.0)
		box(statics, m.get("tech"), 5.0, 3.2, 0.4, x + 30.0, 12.5, -246.5, false)
		fixture("centralCafeMachine")
	for sx in [-40.0, 40.0]:
		cylinder(statics, m.get("frame"), 1.1, 22.0, x + 28.0 + sx, 11.0, -264.0, 8.0)
	box(statics, m.get("frame"), 84.0, 1.2, 4.0, x + 28.0, 21.4, -264.0, false)
	for i in 9:
		var h = ihash(i * 61.0 + 17.0)
		cylinder(statics, m.get("white") if h > 0.5 else m.get("wood"), 1.5, 2.4 + h * 1.6, x - 12.0 + i * 10.0, 13.4, -264.0, 8.0)
	box(statics, m.get("tech"), 30.0, 5.0, 0.4, x + 28.0, 17.6, -264.4, false)
	var i = -3.0
	while i <= 3.0:
		var px2 = x - 8.0 + i * 12.0
		cylinder(statics, m.get("steel"), 0.9, 6.0, px2, 3.0, -235.0, 8.0)
		cylinder(statics, m.get("panel"), 2.6, 1.1, px2, 6.5, -235.0, 10.0)
		cylinder(statics, m.get("frame"), 2.0, 0.4, px2, 1.8, -235.0, 10.0)
		fixture("centralCafeStool")
		i += 1.0
	add_chapter_blocker(interior_blockers, x + 28.0, -255.0, 52.0, 10.5, 10.3, 0.0, "central-cafe-counter")
	fixture("centralCafeCounter")
	var baggage_x = x + 210.0
	var baggage_z = -380.0
	record_zone.call("baggage-reclaim", baggage_x, baggage_z, 72.0, 58.0)
	var belt = Msh.new(Geo.torus(44.0, 9.0, 6.0, 28.0), m.get("rubber"))
	belt.position = Vector3(baggage_x, 2.2, baggage_z)
	belt.rotation.x = PI * 0.5
	belt.scale.x = 1.45
	belt.cast_shadow = true
	belt.receive_shadow = true
	statics.add(belt)
	box(statics, m.get("concrete"), 90.0, 0.08, 54.0, baggage_x, 0.05, baggage_z, false)
	box(statics, m.get("panel"), 104.0, 3.0, 62.0, baggage_x, 1.5, baggage_z, false)
	box(statics, m.get("frame"), 96.0, 0.6, 54.0, baggage_x, 3.2, baggage_z, false)
	for sz in [-1.0, 1.0]:
		box(statics, m.get("hazard"), 92.0, 0.25, 3.0, baggage_x, 3.6, baggage_z + sz * 22.0, false)
	for _e1 in [
		[baggage_x, baggage_z - 48.0, 64.0, 9.0], [baggage_x, baggage_z + 48.0, 64.0, 9.0],
		[baggage_x - 64.0, baggage_z, 9.0, 39.0], [baggage_x + 64.0, baggage_z, 9.0, 39.0],
	]:
		var bx = _e1[0]
		var bz = _e1[1]
		var hx = _e1[2]
		var hz = _e1[3]
		box(statics, m.get("panel"), hx * 2.0, 4.4, hz * 2.0, bx, 2.2, bz, false)
		box(statics, m.get("frame"), hx * 2.0 + 2.0, 0.8, hz * 2.0 + 2.0, bx, 4.7, bz, false)
		add_chapter_blocker(interior_blockers, bx, bz, hx, hz, 5.0, 0.0, "baggage-belt")
		fixture("baggageSkirt")
	if true:
		var hx2 = baggage_x - 64.0
		box(statics, m.get("panel"), 16.0, 15.0, 40.0, hx2, 11.0, baggage_z, false)
		var hood = box(statics, m.get("frame"), 17.0, 1.6, 22.0, hx2 + 3.0, 17.6, baggage_z, false)
		hood.rotation.z = 0.28
		for sz in [-1.0, 1.0]:
			box(statics, m.get("frame"), 15.0, 12.0, 1.6, hx2, 11.0, baggage_z + sz * 19.2, false)
		for f in 5:
			box(statics, m.get("rubber"), 1.0, 8.0, 6.4, hx2 + 7.6, 8.5, baggage_z - 16.0 + f * 8.0, false)
		box(statics, m.get("hazard"), 16.4, 0.9, 40.0, hx2, 18.4, baggage_z, false)
		add_chapter_blocker(interior_blockers, hx2, baggage_z, 8.0, 20.0, 19.0, 0.0, "baggage-chute")
		fixture("baggageChute")
	for i2 in 9:
		var h = ihash(i2 * 97.0 + 13.0)
		var a = i2 / 9.0 * PI * 2.0 + h * 0.3
		var bx = baggage_x + cos(a) * 63.8
		var bz = baggage_z + sin(a) * 44.0
		var bag = box(statics, m.get("wood") if h > 0.66 else m.get("panel") if h > 0.33 else m.get("steel"), 10.0 + h * 5.0, 6.5 + h * 4.0, 7.0, bx, 7.8 + h * 2.0, bz)
		bag.rotation.y = a
		box(statics, m.get("steel"), 3.4, 0.8, 1.2, bx, 11.4 + h * 4.0, bz, false)
		fixture("baggageBag")
	if true:
		var px2 = baggage_x + 88.0
		var pz2 = baggage_z + 30.0
		cylinder(statics, m.get("frame"), 2.4, 20.0, px2, 10.0, pz2, 8.0)
		for sx in [-1.0, 1.0]:
			box(statics, m.get("tech"), 0.4, 8.0, 9.0, px2 + sx * 2.6, 15.0, pz2, false)
		box(statics, m.get("frame"), 7.0, 1.2, 12.0, px2, 19.6, pz2, false)
		add_chapter_blocker(interior_blockers, px2, pz2, 3.0, 3.0, 20.0, 0.0, "baggage-display")
		fixture("baggageDisplay")
	for i2 in 4:
		var h = ihash(i2 * 211.0 + 7.0)
		var bag = box(statics, m.get("wood") if h > 0.5 else m.get("panel"), 11.0, 7.0, 8.0, baggage_x - 20.0 + i2 * 13.0, 3.5 + fmod(i2, 2.0) * 7.0, baggage_z + 74.0 + (h - 0.5) * 5.0)
		bag.rotation.y = h * 0.6
		fixture("baggageStrayBag")
	interior_layout_records.baggageBelts += 1.0
	for _e1 in [
		[x + 305.0, -165.0, 90.0, PI * 0.5], [x + 305.0, 75.0, 90.0, PI * 0.5],
		[x + 112.0, -305.0, 75.0, PI * 0.5], [x + 112.0, -470.0, 75.0, PI * 0.5],
	]:
		var px2 = _e1[0]
		var pz2 = _e1[1]
		var length = _e1[2]
		var yaw = _e1[3]
		var cart = Grp.new()
		cart.position = Vector3(px2, 0.0, pz2)
		cart.rotation.y = yaw
		box(cart, m.get("frame"), length, 0.8, 8.0, 0.0, 0.6, 0.0)
		var i2 = -floorf(length / 18.0) / 2.0
		while i2 <= floorf(length / 18.0) / 2.0:
			box(cart, m.get("steel"), 10.0, 3.0, 5.0, i2 * 14.0, 2.1, 0.0)
			cylinder(cart, m.get("rubber"), 0.7, 0.5, i2 * 14.0 - 3.0, 0.7, 3.0, 8.0, "z")
			i2 += 1.0
		statics.add(cart)
	var wall_faces = interior_blockers.filter(func(b): return b.get("top", NAN) >= 20.0)
	var seal_end = func(blocker, axis, dir, cross_half):
		var half = blocker.get("hz") if axis == "z" else blocker.get("hx")
		var centre = blocker.z if axis == "z" else blocker.x
		var cross_c = blocker.x if axis == "z" else blocker.z
		var face = centre + dir * half
		var best = 0.0
		for w in wall_faces:
			var w_half = w.get("hz") if axis == "z" else w.get("hx")
			var w_centre = w.z if axis == "z" else w.x
			var w_cross = w.x if axis == "z" else w.z
			var w_cross_half = w.get("hx") if axis == "z" else w.get("hz")
			if absf(w_cross - cross_c) >= w_cross_half + cross_half:
				continue
			var near = w_centre - dir * w_half
			var gap = (near - face) * dir
			if gap > 0.0 and gap <= S9_INTERIOR_CELL and gap > best:
				best = gap
		if not best:
			return 0.0
		if axis == "z":
			blocker.z += dir * best * 0.5
			blocker.hz += best * 0.5
		else:
			blocker.x += dir * best * 0.5
			blocker.hx += best * 0.5
		blocker.rad = Kit.hypot(blocker.get("hx"), blocker.get("hz"))
		return best
	for run in S9_INTERIOR_OBSTACLE_RUNS:
		var cells = []
		var c = run.get("c0")
		while c <= run.get("c1", NAN):
			var r = run.get("r0")
			while r <= run.get("r1", NAN):
				cells.append([c, r])
				r += 1.0
			c += 1.0
		var _fn2 = func(_p1):
			var c2 = _p1[0]
			var r = _p1[1]
			var p = s9_interior_cell_pos(c2, r)
			var proto = Barricade.barricade_blocker(p.x, p.z, S9_INTERIOR_CELL)
			var blocker = add_chapter_blocker(interior_blockers, proto.x, proto.z, proto.get("hx"), proto.get("hz"), proto.get("top"), 0.0, "terminal-obstacle")
			var pile = Barricade.build_furniture_pile(null, p.x, p.z, c2 * 97.0 + r, func(group = null): return Occlusion.weld_occluder(S9_INTERIOR_KEY, parent, group, {x = p.x, z = p.z, hx = S9_INTERIOR_CELL * 0.5, hz = S9_INTERIOR_CELL * 0.5, top = Barricade.BARRICADE_TOP}))
			interior_obstacle_records.append({c = c2, r = r, x = p.x, z = p.z, recipe = pile.get("recipe")})
			return blocker
		var made = cells.map(_fn2)
		var axis = "x" if run.get("r0") == run.get("r1") else "z"
		var cross_half = S9_INTERIOR_CELL * 0.5
		seal_end.call(made[0], axis, 1.0 if axis == "z" else -1.0, cross_half)
		seal_end.call(made[made.size() - 1], axis, -1.0 if axis == "z" else 1.0, cross_half)
	for z in [490.0, 390.0, 290.0, 210.0, 90.0, -30.0, -150.0, -270.0, -390.0, -490.0]:
		for side in [-1.0, 1.0]:
			var px2 = x + side * 315.0
			var column = Grp.new()
			box(column, m.get("frame"), 2.0, 20.0, 2.0, px2, 10.0, z)
			Occlusion.weld_occluder(S9_INTERIOR_KEY, parent, column, {x = px2, z = z, hx = 1.0, hz = 1.0, top = 20.0})
			add_chapter_blocker(interior_blockers, px2, z, 1.5, 1.5, 20.0, 0.0, "terminal-column")
	static_batch.append_array(Batch.add_merged_static(parent, [statics]))
	create_marker(parent, m, "interiorCheckpoint", S9_INTERIOR_CHECKPOINT.x, S9_INTERIOR_CHECKPOINT.z)
	create_marker(parent, m, "buildingExit", S9_BUILDING_EXIT.x, S9_BUILDING_EXIT.z)
	for z in [430.0, 220.0, 10.0, -200.0, -410.0]:
		for side in [-1.0, 1.0]:
			add_chapter_light(S9_INTERIOR_KEY, Palette.PAL.white, 1.05, 150.0, x + side * 195.0, 20.0, z)
	count("playableTerminalInterior")
	count("terminalZone", interior_layout_records.get("zones").size())


static func build_runway_service_approach(parent, m):
	paint(parent, m.get("taxiLine"), 930.0, 0.08, 1.6, -420.0, 0.24, 304.0)
	for x in [-140.0, 250.0, 700.0]:
		paint(parent, m.get("taxiLine"), 86.0, 0.08, 2.6, x, 0.24, -124.0)
	paint(parent, m.get("white"), 900.0, 0.08, 1.2, -420.0, 0.24, 64.0)
	paint(parent, m.get("white"), 720.0, 0.08, 1.2, 450.0, 0.24, 142.0)
	count("runwayServiceZone", 4.0)


static func build_world():
	interior_reach_set = null
	stage_root = Grp.new()
	stage_root.name = "campaign-stage9-three-chapter-container"
	Rig.scene.add(stage_root)
	front_root = Grp.new()
	front_root.name = "campaign-stage9-front-road"
	interior_root = Grp.new()
	interior_root.name = "campaign-stage9-terminal-interior"
	world_root = Grp.new()
	world_root.name = "campaign-stage9-kertajati-rural-airport"
	stage_root.add_all([front_root, interior_root, world_root])
	var static_root = Grp.new()
	var m = {
		"grass": material(0x607146, 0.94), "fieldGreen": material(0x53683e, 0.96),
		"fieldSoil": material(0x795c3c, 0.98), "crop": material(0x78904e, 1.0),
		"earthRidge": material(0x5c422c, 1.0), "water": material(0x496c72, 0.48, 0.08),
		"asphalt": material(0x363a3b, 0.96), "apron": material(0x68655f, 0.94),
		"floor": material(Palette.PAL.concrete, 0.96),
		"tech": material(Palette.PAL.tech, 0.42, 0.05, {emissive = Palette.PAL.techDim, emissiveIntensity = 0.35}),
		"concrete": material(Palette.PAL.concrete), "panel": material(Palette.PAL.panel),
		"roof": material(Palette.PAL.gunmetal, 0.62, 0.38),
		"frame": material(Palette.PAL.gunmetal, 0.52, 0.52), "steel": material(Palette.PAL.steel, 0.48, 0.6),
		"fence": material(Palette.PAL.steel, 0.65, 0.45), "rubber": material(Palette.PAL.rubber, 0.96),
		"wood": material(Palette.PAL.wood, 0.96), "leaf": material(Palette.PAL.leaf, 0.98),
		"white": material(Palette.PAL.white), "hazard": material(Palette.PAL.hazard),
		"taxiLine": material(Palette.PAL.amber, 0.92, 0.02), "glass": material(0x244750, 0.28, 0.22),
		"runwayLight": material(Palette.PAL.tech, 0.42, 0.05, {emissive = Palette.PAL.techDim, emissiveIntensity = Palette.EMISSIVE_MAX}),
	}
	build_front_chapter(front_root, m)
	build_interior_chapter(interior_root, m)
	build_runway_and_apron(static_root, m)
	build_runway_service_approach(static_root, m)
	build_field(static_root, m, -640.0, 505.0, 400.0, 130.0, true)
	build_field(static_root, m, 470.0, 505.0, 520.0, 130.0, false)
	build_field(static_root, m, -610.0, -475.0, 470.0, 150.0, false)
	build_field(static_root, m, 420.0, -475.0, 560.0, 150.0, true)
	for z in [-355.0, 370.0]:
		box(static_root, m.get("water"), 1650.0, 0.18, 8.0, 0.0, -0.04, z, false)
	count("irrigationCanal", 2.0)
	var x = -860.0
	var k = 0.0
	while x <= 860.0:
		build_airside_tree(static_root, m, x, -540.0 + fmod(k, 3.0) * 12.0, k)
		build_airside_tree(static_root, m, x, 552.0 - fmod(k, 3.0) * 10.0, k + 2.0)
		x += 48.0
		k += 1.0
	var occ_prop = func(fn, x2, z, radius, top):
		var g = Grp.new()
		fn.call(g, m, x2, z)
		Occlusion.weld_occluder(S9_OCC, world_root, g, {x = x2, z = z, radius = radius, top = top})
	occ_prop.call(func(p = null, _a1 = null, _a2 = null, _a3 = null, _a4 = null): return build_tower(p, m), S9_CONTROL_TOWER.x, S9_CONTROL_TOWER.z, 124.0, am(40.0))
	occ_prop.call(func(p = null, _a1 = null, _a2 = null, _a3 = null, _a4 = null): return build_hangar(p, m), S9_CARGO_HANGAR.x, S9_CARGO_HANGAR.z, 170.0, am(17.0))
	occ_prop.call(build_fire_station, 175.0, 210.0, 104.0, am(15.0))
	for i in S9_STAND_XS.size():
		var x2 = S9_STAND_XS[i]
		build_parked_airliner(world_root, m, x2, S9_STAND_Z, i)
		build_jet_bridge(world_root, m, x2)
	build_terminal_pier(world_root, m)
	occ_prop.call(build_tug, -700.0, 88.0, 22.0, am(3.6))
	occ_prop.call(build_baggage_train, -530.0, 88.0, 46.0, am(2.5))
	occ_prop.call(build_fuel_truck, -320.0, 88.0, 42.0, am(4.7))
	occ_prop.call(build_mobile_stairs, -150.0, 88.0, 32.0, am(6.2))
	occ_prop.call(build_cargo_loader, -20.0, 88.0, 36.0, am(4.6))
	occ_prop.call(build_airport_bus, -470.0, 278.0, 46.0, am(4.2))
	occ_prop.call(build_baggage_tractor, 310.0, 112.0, 18.0, am(3.2))
	occ_prop.call(build_baggage_tractor, 640.0, 112.0, 18.0, am(3.2))
	occ_prop.call(build_belt_loader, 420.0, 112.0, 36.0, am(4.4))
	occ_prop.call(build_belt_loader, 730.0, 112.0, 36.0, am(4.4))
	occ_prop.call(build_ground_power_unit, 530.0, 112.0, 20.0, am(3.0))
	occ_prop.call(build_ground_power_unit, 430.0, 150.0, 20.0, am(3.0))
	build_safety_equipment(static_root, m, 150.0, 78.0)
	for i in 12:
		build_cargo_pallet(world_root, m, 290.0 + fmod(i, 4.0) * 26.0, 250.0 + floorf(i / 4.0) * 24.0, i)
	count("airCargoPallet", 12.0)
	var lamp_specs = [[-850.0, 332.0], [-665.0, 332.0], [-475.0, 332.0], [-95.0, 332.0], [430.0, 350.0], [840.0, 350.0]]
	for _e1 in lamp_specs:
		var x2 = _e1[0]
		var z = _e1[1]
		build_light_mast(world_root, m, x2, z)
		var light = Lamp.new(Palette.PAL.amber, 1.15, 180.0)
		light.position = Vector3(x2, am(20.5), z)
		Rig.scene.add(light)
		Lighting.register_stage_light(S9_RUNWAY_KEY, light)
		stage_lights.append(light)
	transport = Stage9Aircraft.build_armed_heavy_aircraft()
	world_root.add(transport)
	Stage9Aircraft.reset_transport(transport, S9_AIRCRAFT.x, S9_AIRCRAFT.z, S9_TAKEOFF.get("yaw"), S9_TAKEOFF)
	build_fuel_pump(world_root, m)
	create_marker(world_root, m, "runwayCheckpoint", S9_RUNWAY_CHECKPOINT.x, S9_RUNWAY_CHECKPOINT.z)
	create_marker(world_root, m, "pump", S9_PUMP_STAND.x, S9_PUMP_STAND.z)
	var board_box = stage9_structure_box("aircraft")
	create_marker(world_root, m, "board", board_box.x, board_box.z, Palette.PAL.amber, board_box.get("hx") * 2.0, board_box.get("hz") * 2.0)
	static_batch.append_array(Batch.add_merged_static(world_root, [static_root]))
	var cell = 14.0
	var cols = ceilf((S9_BOUNDS.get("x1") - S9_BOUNDS.get("x0")) / cell)
	var rows = ceilf((S9_BOUNDS.get("z1") - S9_BOUNDS.get("z0")) / cell)
	nav_grid = Nav.make_nav_grid(S9_BOUNDS.get("x0"), S9_BOUNDS.get("z0"), cell, cols, rows, func(x2 = null, z = null): return (not stage9_blocked_at(x2, z, 3.5) if stage9_walkable(x2, z, 4.0) else false))
	var front_cols = ceilf((S9_FRONT_BOUNDS.get("x1") - S9_FRONT_BOUNDS.get("x0")) / cell)
	var front_rows = ceilf((S9_FRONT_BOUNDS.get("z1") - S9_FRONT_BOUNDS.get("z0")) / cell)
	front_nav_grid = Nav.make_nav_grid(S9_FRONT_BOUNDS.get("x0"), S9_FRONT_BOUNDS.get("z0"), cell, front_cols, front_rows, func(x2 = null, z = null): return (not stage9_blocked_at(x2, z, 3.5) if stage9_front_walkable(x2, z, 4.0) else false))
	var interior_cols = ceilf((S9_INTERIOR_BOUNDS.get("x1") - S9_INTERIOR_BOUNDS.get("x0")) / cell)
	var interior_rows = ceilf((S9_INTERIOR_BOUNDS.get("z1") - S9_INTERIOR_BOUNDS.get("z0")) / cell)
	interior_nav_grid = Nav.make_nav_grid(S9_INTERIOR_BOUNDS.get("x0"), S9_INTERIOR_BOUNDS.get("z0"), cell, interior_cols, interior_rows, func(x2 = null, z = null): return stage9_interior_walkable(x2, z, 4.0) and not stage9_blocked_at(x2, z, 3.5))
	WorldReg.register_campaign_world_root({
		key = S9_FRONT_KEY, root = front_root, lightsKey = S9_FRONT_KEY, bounds = S9_FRONT_BOUNDS,
		warmupViews = [
			{x = S9_START.x, y = 0.0, z = S9_START.z},
			{x = S9_FRONT_CHECKPOINT.x, y = 0.0, z = S9_FRONT_CHECKPOINT.z},
			{x = S9_BUILDING_ENTRY.x, y = 0.0, z = S9_BUILDING_ENTRY.z},
		],
	})
	WorldReg.register_campaign_world_root({
		key = S9_INTERIOR_KEY, root = interior_root, lightsKey = S9_INTERIOR_KEY,
		bounds = S9_INTERIOR_BOUNDS,
		warmupViews = [
			{x = S9_BUILDING_START.x, y = 0.0, z = S9_BUILDING_START.z},
			{x = S9_INTERIOR_CHECKPOINT.x, y = 0.0, z = S9_INTERIOR_CHECKPOINT.z},
			{x = S9_BUILDING_EXIT.x, y = 0.0, z = S9_BUILDING_EXIT.z},
		],
	})
	WorldReg.register_campaign_world_root({
		key = S9_RUNWAY_KEY, root = world_root, lightsKey = S9_RUNWAY_KEY, bounds = S9_BOUNDS,
		warmupViews = [
			{x = S9_RUNWAY_START.x, y = 0.0, z = S9_RUNWAY_START.z},
			{x = S9_RUNWAY_CHECKPOINT.x, y = 0.0, z = S9_RUNWAY_CHECKPOINT.z},
			{x = S9_PUMP.x, y = 0.0, z = S9_PUMP.z}, {x = S9_AIRCRAFT.x, y = 0.0, z = S9_AIRCRAFT.z},
		],
	})


static func ensure_stage9_world():
	if not built:
		built = true
		build_world()
	return stage_root


static func stage9_front_walkable(x = null, z = null, radius = 0.0):
	if radius == null:
		radius = 0.0
	var toll_road = x >= S9_FRONT_ROAD_START_X + radius and x <= 5600.0 - radius and z >= 90.0 + radius and z <= 230.0 - radius
	var boulevard = x >= 5480.0 + radius and x <= 6545.0 - radius and z >= 65.0 + radius and z <= 255.0 - radius
	var forecourt = x >= 5520.0 + radius and x <= 6570.0 - radius and z >= -330.0 + radius and z <= 490.0 - radius
	return Kit.or_(Kit.or_(toll_road, boulevard), forecourt)


static func stage9_front_road_surface(x, z, radius = 0.0):
	var toll = x >= S9_FRONT_ROAD_START_X + radius and x <= 5730.0 - radius and z >= 92.0 + radius and z <= 228.0 - radius
	var boulevard = x >= 5555.0 + radius and x <= 6500.0 - radius and z >= 71.0 + radius and z <= 249.0 - radius
	return (stage9_front_walkable(x, z, radius) if toll or boulevard else false)


static func stage9_front_road_scatter_points(amount):
	ensure_stage9_world()
	var total := maxi(0, int(amount))
	if total == 0:
		return []
	if front_scatter_memo != null and front_scatter_memo.count == total:
		return front_scatter_memo.points
	var clearance := 5.5
	var x0: float = S9_FRONT_SAFE_END.x + S9_FRONT_REVEAL_BUFFER_UNITS
	var x1: float = S9_BUILDING_ENTRY.x - 42.0
	var lanes := [0.5, 0.16, 0.84, 0.33, 0.67, 0.06, 0.94, 0.42, 0.75, 0.25, 0.58]
	var cx := PackedFloat64Array()
	var cz := PackedFloat64Array()
	var cl := PackedInt32Array()
	var x := x0
	while x <= x1 + 0.000001:
		var boulevard := x >= 5555.0
		var z0 := 71.0 + clearance if boulevard else 92.0 + clearance
		var z1 := 249.0 - clearance if boulevard else 228.0 - clearance
		for li in lanes.size():
			var z: float = z0 + (z1 - z0) * lanes[li]
			if not stage9_front_road_surface(x, z, clearance) or Coll.near_at(front_blockers, x, z, clearance).any(func(b): return point_in_blocker(x, z, clearance, b)):
				continue
			cx.append(x)
			cz.append(z)
			cl.append(li)
		x += 7.0
	var used := PackedByteArray()
	used.resize(cx.size())
	var px := PackedFloat64Array()
	var pz := PackedFloat64Array()
	var picked := []
	for i in total:
		var tx := x0 + (i + 0.5) / total * (x1 - x0)
		var lane := i % lanes.size()
		var best := -1
		var best_score := INF
		for min_gap: float in [14.0, 9.0, 0.0]:
			for j in cx.size():
				if used[j]:
					continue
				var ld := absi(cl[j] - lane)
				var score := absf(cx[j] - tx) * 4.0 + mini(ld, lanes.size() - ld) * 5.0
				if score >= best_score:
					continue
				var free := true
				for q in px.size():
					var dx := px[q] - cx[j]
					var dz := pz[q] - cz[j]
					if sqrt(dx * dx + dz * dz) < min_gap:
						free = false
						break
				if free:
					best = j
					best_score = score
			if best >= 0:
				break
		if best < 0:
			break
		used[best] = 1
		px.append(cx[best])
		pz.append(cz[best])
		picked.append({x = cx[best], z = cz[best]})
	front_scatter_memo = {count = total, points = picked}
	return picked


static func stage9_interior_walkable(x = null, z = null, radius = 0.0):
	if radius == null:
		radius = 0.0
	return x >= S9_INTERIOR_ORIGIN.x - 318.0 + radius and x <= S9_INTERIOR_ORIGIN.x + 318.0 - radius and z >= -535.0 + radius and z <= 535.0 - radius


static func stage9_runway_walkable(x = null, z = null, radius = 0.0):
	if radius == null:
		radius = 0.0
	var apron = x >= -888.0 + radius and x <= 50.0 - radius and z >= 55.0 + radius and z <= 305.0 - radius
	var service_yard = x >= 50.0 + radius and x <= 850.0 - radius and z >= 20.0 + radius and z <= 330.0 - radius
	var apron_service_core = x >= -888.0 + radius and x <= 850.0 - radius and z >= 55.0 + radius and z <= 305.0 - radius
	var taxiway = x >= -880.0 + radius and x <= 880.0 - radius and z >= -30.0 + radius and z <= 80.0 - radius
	var runway = x >= S9_RUNWAY_STRIP.get("x0") + radius and x <= S9_RUNWAY_STRIP.get("x1") - radius and z >= S9_RUNWAY_STRIP.z - S9_RUNWAY_STRIP.get("halfWidth") + radius and z <= S9_RUNWAY_STRIP.z + S9_RUNWAY_STRIP.get("halfWidth") - radius
	var connector = [-140.0, 250.0, 700.0].any(func(cx): return x >= cx - 43.0 + radius and x <= cx + 43.0 - radius and z >= -180.0 + radius and z <= 10.0 - radius)
	return Kit.or_(Kit.or_(Kit.or_(Kit.or_(Kit.or_(apron, service_yard), apron_service_core), taxiway), runway), connector)


static func stage9_structure_box(kind):
	if kind == "pump":
		return {x = S9_PUMP.x, z = S9_PUMP.z, hx = am(1.3), hz = am(S9_PUMP_HALF_DEPTH_M), top = am(3.2)}
	return {
		x = S9_AIRCRAFT.x, z = S9_AIRCRAFT.z, hx = Stage9Aircraft.TRANSPORT_HULL.get("halfLength"),
		hz = Stage9Aircraft.TRANSPORT_HULL.get("halfWidth"), top = Stage9Aircraft.TRANSPORT_HULL.get("top"),
	}


static func stage9_structure_aim(kind, x, z):
	var b = stage9_structure_box(kind)
	var cx = maxf(b.x - b.get("hx"), minf(b.x + b.get("hx"), x))
	var cz = maxf(b.z - b.get("hz"), minf(b.z + b.get("hz"), z))
	return {x = cx, z = cz, dist = Kit.hypot(x - cx, z - cz)}


static func stage9_at_board_area(x, z, pad = 0.0):
	if pad == null:
		pad = 0.0
	var b = stage9_structure_box("aircraft")
	return absf(x - b.x) <= b.get("hx") + pad and absf(z - b.z) <= b.get("hz") + pad


static func stage9_structure_seg_hit(x0, z0, x1, z1, y = 0.0):
	if y == null:
		y = 0.0
	for kind in ["aircraft", "pump"]:
		var b = stage9_structure_box(kind)
		if y >= b.get("top", NAN):
			continue
		if segment_hits_blocker(x0, z0, x1, z1, Kit.merge([b, {axx = 1.0, axz = 0.0, azx = 0.0, azz = 1.0}])):
			return kind
	return null


static func stage9_walkable(x, z, radius = 0.0):
	var _v1 = stage9_front_walkable(x, z, radius)
	var _v2 = (_v1 if Kit.truthy(_v1) else stage9_interior_walkable(x, z, radius))
	return (_v2 if Kit.truthy(_v2) else stage9_runway_walkable(x, z, radius))


static func stage9_blocked_at(x, z, radius = 0.0):
	return Coll.near_at(front_blockers, x, z, radius).any(func(b): return point_in_blocker(x, z, radius, b)) or Coll.near_at(interior_blockers, x, z, radius).any(func(b): return point_in_blocker(x, z, radius, b)) or Coll.near_at(blockers, x, z, radius).any(func(b): return point_in_blocker(x, z, radius, b))


static func stage9_resolve(pos = null, radius = null, feet_y = 0.0):
	if feet_y == null:
		feet_y = 0.0
	var list = front_blockers if active_chapter == "front" else interior_blockers if active_chapter == "interior" else blockers
	Coll.resolve_blockers(pos, radius, feet_y, list)


static func stage9_seg_hits_wall(x0 = null, z0 = null, x1 = null, z1 = null, y = 0.0):
	if y == null:
		y = 0.0
	var list = front_blockers if active_chapter == "front" else interior_blockers if active_chapter == "interior" else blockers
	return Coll.near_seg(list, x0, z0, x1, z1).any(func(b): return (segment_hits_blocker(x0, z0, x1, z1, b) if b.get("active") and Kit.truthy(b.get("bullet")) and y < b.get("top", NAN) else false))


static func stage9_nav_grid(chapter = active_chapter):
	ensure_stage9_world()
	if chapter == "front":
		return front_nav_grid
	if chapter == "interior":
		return interior_nav_grid
	return nav_grid


static func stage9_transport():
	ensure_stage9_world()
	return transport


static func set_stage9_world_chapter(next):
	active_chapter = "interior" if next == "interior" else "runway" if next == "runway" else "front"
	return active_chapter


static func stage9_set_markers(names):
	ensure_stage9_world()
	var wanted = Kit.set_of(Kit.or_(names, []))
	for name_ in markers:
		var marker = markers[name_]
		marker.visible = wanted.has(Kit.nk(name_))


static func stage9_set_fuel_pump_on(on):
	ensure_stage9_world()
	if fuel_pump == null:
		return
	var mat = fuel_pump.get("indicator").get("material")
	mat.color = Kit.hex(Palette.PAL.tech if on else Palette.PAL.hazard)
	mat.emissive = Kit.hex(Palette.PAL.techDim if on else Palette.PAL.hazard)


static func stage9_update_world(dt, elapsed, fuel, pump_on, takeoff):
	if not built:
		return
	Stage9Aircraft.update_transport(transport, dt, fuel, takeoff)
	if fuel_pump != null:
		var blink = (sin(elapsed * 8.0) > -0.35 if pump_on else null)
		fuel_pump.indicator.material.emissiveIntensity = 0.9 if blink else 0.18
	for marker in markers.values():
		if marker.visible:
			CampCommon.pulse_stand_marker(marker, elapsed * 4.0)
	var occ_key = S9_FRONT_KEY if active_chapter == "front" else S9_INTERIOR_KEY if active_chapter == "interior" else S9_OCC
	Occlusion.update_stage_occluders(occ_key, dt)


static func reset_stage9_occluders():
	Occlusion.reset_stage_occluders(S9_FRONT_KEY)
	Occlusion.reset_stage_occluders(S9_INTERIOR_KEY)
	Occlusion.reset_stage_occluders(S9_OCC)


static func stage9_interior_reachable(x, z):
	if interior_reach_set == null:
		var radius = Cfg.data.player.radius
		var free_ = func(cx, cz):
			var px = S9_BUILDING_START.x + cx * INTERIOR_REACH_STEP
			var pz = S9_BUILDING_START.z + cz * INTERIOR_REACH_STEP
			return stage9_interior_walkable(px, pz, radius) and not Coll.near_at(interior_blockers, px, pz, radius).any(func(b): return point_in_blocker(px, pz, radius, b))
		interior_reach_set = Kit.set_of(["0,0"])
		var queue = [[0.0, 0.0]]
		while queue.size():
			var _d1 = queue.pop_back()
			var cx = _d1[0]
			var cz = _d1[1]
			for _e1 in [[1.0, 0.0], [-1.0, 0.0], [0.0, 1.0], [0.0, -1.0]]:
				var dx = _e1[0]
				var dz = _e1[1]
				var nx = cx + dx
				var nz = cz + dz
				var key = "%s,%s" % [Kit.s(nx), Kit.s(nz)]
				if interior_reach_set.has(key):
					continue
				if absf(nx) > 120.0 or absf(nz) > 160.0:
					continue
				if not free_.call(nx, nz):
					continue
				interior_reach_set[key] = true
				queue.append([nx, nz])
	var cx = floorf((x - S9_BUILDING_START.x) / INTERIOR_REACH_STEP + 0.5)
	var cz = floorf((z - S9_BUILDING_START.z) / INTERIOR_REACH_STEP + 0.5)
	return interior_reach_set.has("%s,%s" % [Kit.s(cx), Kit.s(cz)])


static func front_barrel_placements(amount):
	if amount <= 0.0:
		return []
	var b = Kit.or_(Cfg.data.get("barrels"), {})
	var chain_r = Kit.or_(b.get("blastRadiusMeters"), 6.0) * Cfg.CAMP_M + Barrels.BARREL_RADIUS
	var cluster_spread = Barrels.BARREL_RADIUS * 3.2
	var cluster_gap = chain_r + cluster_spread * 1.8 + 6.0
	var clearance = Barrels.BARREL_RADIUS + 2.0
	var e = Cfg.data.campaign.stage9.encounters
	var robot_total = ["frontToll", "frontForecourt"].reduce(func(n, key): return n + ["C", "B", "A"].reduce(func(m, cls): return m + maxf(0.0, Kit.i32(Kit.at(Kit.at(e, key), cls))), 0.0), 0.0)
	var taken = stage9_front_road_scatter_points(robot_total)
	var free_ = func(x, z, pad):
		return (not taken.any(func(q): return Kit.hypot(q.x - x, q.z - z) < pad) if stage9_front_road_surface(x, z, clearance) and not Coll.near_at(front_blockers, x, z, clearance).any(func(b2): return point_in_blocker(x, z, clearance, b2)) else false)
	var x0 = S9_START.x + 90.0
	var x1 = S9_BUILDING_ENTRY.x - 60.0
	var lanes = [0.3, 0.7, 0.12, 0.88, 0.5, 0.21, 0.79]
	var out = []
	var centres = []
	var pass_ = 0.0
	while pass_ < lanes.size() and out.size() < amount:
		var x = x0
		var _go1 = false
		while true:
			if _go1:
				x += 20.0
			_go1 = true
			if not (x <= x1 and out.size() < amount):
				break
			var boulevard = x >= 5555.0
			var z0 = (71.0 if boulevard else 92.0) + clearance
			var z1 = (249.0 if boulevard else 228.0) - clearance
			var z = z0 + (z1 - z0) * lanes[fmod(pass_ + floorf((x + 300000.0) / 20.0 + 0.5), lanes.size())]
			if not free_.call(x, z, 22.0):
				continue
			if centres.any(func(c): return Kit.hypot(c.x - x, c.z - z) < cluster_gap):
				continue
			centres.append({x = x, z = z})
			var size = minf(amount - out.size(), 2.0 + fmod(ihash(floorf(x + 300000.0 + z + 0.5)), 2.0))
			for k in Kit.count(size):
				var a = fmod(ihash(floorf((x + 300000.0) * 3.0 + z * 7.0 + k + 0.5)), 360.0) * PI / 180.0
				var r = 0.0 if k == 0.0 else cluster_spread * (0.55 + fmod(k, 2.0) * 0.35)
				var bx = x + cos(a) * r
				var bz = z + sin(a) * r
				if not free_.call(bx, bz, 14.0):
					continue
				if out.any(func(q): return Kit.hypot(q.x - bx, q.z - bz) < Barrels.BARREL_RADIUS * 2.4):
					continue
				out.append({x = bx, z = bz})
		pass_ += 1.0
	return out


static func stage9_supply_placements():
	var barrel_counts = Kit.or_(Cfg.data.campaign.stage9.get("barrels"), {})
	var parking_crates = []
	var counts = Cfg.data.campaign.stage9.parkingLootBoxes
	var place_parking = func(parking, amount, rows):
		var lot = S9_FRONT_PARKING_LOTS[parking]
		var picked = []
		var xs = []
		var x = lot.get("x0") + 25.0
		while x <= lot.get("x1") - 25.0:
			xs.append(x)
			x += 30.0
		var pass_ = 0.0
		while pass_ < Kit.len_of(rows) and picked.size() < amount:
			var i = 0.0
			var _go1 = false
			while true:
				if _go1:
					i += 1.0
				_go1 = true
				if not (i < xs.size() and picked.size() < amount):
					break
				var x2 = xs[i]
				var z = rows[fmod(i + pass_, Kit.len_of(rows))]
				if not stage9_front_walkable(x2, z, 8.0) or Coll.near_at(front_blockers, x2, z, 8.0).any(func(b): return point_in_blocker(x2, z, 8.0, b)) or picked.any(func(p): return Kit.hypot(p.x - x2, p.z - z) < 18.0):
					continue
				picked.append({x = x2, z = z, parking = parking})
			pass_ += 1.0
		parking_crates.append_array(picked)
	place_parking.call("left", maxf(0.0, Kit.i32(counts.get("left"))), [-285.0, -225.0, -210.0, -135.0])
	place_parking.call("right", maxf(0.0, Kit.i32(counts.get("right"))), [345.0, 415.0, 430.0, 475.0])
	var interior_crates = []
	var interior_counts = Kit.or_(Cfg.data.campaign.stage9.get("interiorLootBoxes"), {})
	var place_interior = func(area, rects, amount, inset = 16.0):
		var picked = []
		var _fn1 = func(rect):
			var spots = []
			var z = rect.z - rect.get("hz") + inset
			while z <= rect.z + rect.get("hz") - inset:
				var x = rect.x - rect.get("hx") + inset
				while x <= rect.x + rect.get("hx") - inset:
					if stage9_interior_walkable(x, z, 8.0) and not stage9_blocked_at(x, z, 8.0) and stage9_interior_reachable(x, z):
						spots.append({x = x, z = z})
					x += 22.0
				z += 22.0
			return spots
		var pools = rects.map(_fn1)
		var pass_ = 0.0
		while picked.size() < amount:
			var progressed = false
			for pool in pools:
				if picked.size() >= amount:
					break
				while Kit.len_of(pool):
					var spot = pool.pop_front()
					if picked.any(func(p): return Kit.hypot(p.x - spot.x, p.z - spot.z) < 20.0):
						continue
					picked.append(Kit.merge([spot, {area = area}]))
					progressed = true
					break
			if not progressed:
				break
			pass_ += 1.0
		interior_crates.append_array(picked)
	var zones_of = func(kind):
		return interior_layout_records.get("zones").filter(func(z): return z.get("kind") == kind).map(func(z): return {x = z.x, z = z.z, hx = z.get("hx"), hz = z.get("hz")})
	var bag = S9_INTERIOR_BAGGAGE_LOOT
	var bag_lo = s9_interior_cell_pos(bag.get("c0"), bag.get("r1"))
	var bag_hi = s9_interior_cell_pos(bag.get("c1"), bag.get("r0"))
	var hall = {
		x0 = bag_lo.x - S9_INTERIOR_CELL * 0.5, x1 = bag_hi.x + S9_INTERIOR_CELL * 0.5,
		z0 = bag_lo.z - S9_INTERIOR_CELL * 0.5, z1 = bag_hi.z + S9_INTERIOR_CELL * 0.5,
	}
	var belt = Kit.find(interior_layout_records.get("zones"), func(z): return z.get("kind") == "baggage-reclaim")
	var rect_of = func(x0, x1, z0, z1): return {x = (x0 + x1) * 0.5, z = (z0 + z1) * 0.5, hx = (x1 - x0) * 0.5, hz = (z1 - z0) * 0.5}
	place_interior.call("baggage", [
		rect_of.call(hall.get("x0"), hall.get("x1"), belt.z + belt.get("hz"), hall.get("z1")),
		rect_of.call(hall.get("x0"), hall.get("x1"), hall.get("z0"), belt.z - belt.get("hz")),
		rect_of.call(hall.get("x0"), belt.x - belt.get("hx"), belt.z - belt.get("hz"), belt.z + belt.get("hz")),
		rect_of.call(belt.x + belt.get("hx"), hall.get("x1"), belt.z - belt.get("hz"), belt.z + belt.get("hz")),
	] if belt else [rect_of.call(hall.get("x0"), hall.get("x1"), hall.get("z0"), hall.get("z1"))], maxf(0.0, Kit.i32(interior_counts.get("baggage"))), 10.0)
	for kind in ["souvenir", "restaurant", "cafe", "toilet"]:
		place_interior.call(kind, zones_of.call(kind), maxf(0.0, Kit.i32(interior_counts[kind])))
	var _fn1 = func(_p1):
		var x = _p1[0]
		var z = _p1[1]
		return {x = S9_ORIGIN.x + x, z = z, area = "runway"}
	return {
		crates = parking_crates + interior_crates, parkingCrates = parking_crates,
		interiorCrates = interior_crates,
		barrels = front_barrel_placements(maxf(0.0, Kit.i32(barrel_counts.get("front")))).map(func(p): return Kit.merge([p, {area = "front"}])) + Kit.slice([{x = 12260.0, z = -160.0}, {x = 11715.0, z = -185.0}], 0.0, maxf(0.0, Kit.i32(barrel_counts.get("interior")))).map(func(p): return Kit.merge([p, {area = "interior"}])) + Kit.slice(barrel_candidates, 0.0, maxf(0.0, Kit.i32(barrel_counts.get("runway")))).map(_fn1),
		drops = [
			{x = 5970.0, z = 178.0, type = "ammo", weapon = "pistol"}, {x = 12250.0, z = 120.0, type = "medkit"},
			{x = -100.0, z = 130.0, type = "ammo", weapon = "rifle"}, {x = 370.0, z = 86.0, type = "medkit"},
		],
	}


static func stage9_interior_baggage_zone(x, z, pad = S9_BAGGAGE_KEEPOUT):
	return interior_blockers.any(func(b): return b.get("kind") == "baggage-belt" and point_in_blocker(x, z, pad, b))


static func stage9_interior_wave1_area_at(x, z, radius = 5.5):
	if not stage9_interior_walkable(x, z, radius) or Coll.near_at(interior_blockers, x, z, radius).any(func(b): return point_in_blocker(x, z, radius, b)) or not stage9_interior_reachable(x, z):
		return null
	var near = func(kinds, pad):
		return interior_blockers.any(func(b): return b.get("kind") in kinds and point_in_blocker(x, z, pad, b))
	if stage9_interior_baggage_zone(x, z):
		return "baggage"
	if near.call(["checkin-island", "checkin-bag-drop"], 30.0):
		return "counter"
	if near.call(["baggage-belt"], 28.0):
		return "baggage"
	return null


static func stage9_interior_waiting_area_at(x = null, z = null, radius = 5.5):
	if radius == null:
		radius = 5.5
	var x0 = S9_INTERIOR_ORIGIN.x + Kit.min_of(S9_SEAT_AISLE_XS) - 18.0
	var x1 = S9_INTERIOR_ORIGIN.x + Kit.max_of(S9_SEAT_AISLE_XS) + 18.0
	var z0 = Kit.min_of(S9_SEAT_AISLE_ZS) - 24.0
	var z1 = Kit.max_of(S9_SEAT_AISLE_ZS) + 24.0
	return x >= x0 and x <= x1 and z >= z0 and z <= z1 and stage9_interior_walkable(x, z, radius) and not Coll.near_at(interior_blockers, x, z, radius).any(func(b): return point_in_blocker(x, z, radius, b)) and stage9_interior_reachable(x, z)


static func stage9_interior_wave1_points():
	var counter = []
	var z = S9_INTERIOR_BOUNDS.get("z0") + 12.0
	while z <= S9_INTERIOR_BOUNDS.get("z1") - 12.0:
		var x = S9_INTERIOR_BOUNDS.get("x0") + 12.0
		while x <= S9_INTERIOR_BOUNDS.get("x1") - 12.0:
			if stage9_interior_wave1_area_at(x, z) == "counter":
				counter.append({x = x, z = z})
			x += 16.0
		z += 16.0
	Kit.sort(counter, func(a, b): return ihash(floorf((a.x + 300000.0) * 13.0 + a.z * 7.0 + 0.5)) - ihash(floorf((b.x + 300000.0) * 13.0 + b.z * 7.0 + 0.5)))
	return counter


static func stage9_encounter_points(name_):
	var sets = {
		frontToll = [
			[4990.0, 125.0], [5000.0, 205.0], [5115.0, 160.0], [5270.0, 110.0], [5310.0, 215.0], [5440.0, 145.0],
			[5520.0, 75.0], [5545.0, 245.0],
		],
		frontForecourt = [
			[5760.0, 85.0], [5780.0, 245.0], [5900.0, -90.0], [5960.0, 315.0], [6080.0, 70.0], [6160.0, 250.0],
			[6290.0, 145.0], [6400.0, 235.0], [6470.0, 75.0],
		],
		interiorCheckin = stage9_interior_wave1_points().map(func(p): return [p.x, p.z]),
		interiorConcourse = Kit.flat_map(S9_SEAT_AISLE_ZS, func(z): return S9_SEAT_AISLE_XS.map(func(dx): return [S9_INTERIOR_ORIGIN.x + dx, z])),
		runwayApron = [
			[-820.0, 90.0], [-820.0, 270.0], [-665.0, 60.0], [-600.0, 270.0], [-430.0, 60.0], [-350.0, 270.0],
			[-180.0, 60.0], [-70.0, 270.0],
		],
		runwayAircraft = [
			[115.0, 70.0], [115.0, 290.0], [270.0, 60.0], [390.0, 190.0], [470.0, 55.0], [500.0, 190.0],
			[610.0, 55.0], [700.0, 145.0], [700.0, -80.0], [820.0, -220.0],
		],
	}
	var _fn1 = func(_p1):
		var x = _p1[0]
		var z = _p1[1]
		return {x = x, z = z}
	return Kit.or_(Kit.at(sets, name_), sets.get("frontToll")).map(_fn1)
