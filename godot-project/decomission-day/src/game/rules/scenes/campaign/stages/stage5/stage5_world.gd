extends RefCounted

# port dari src/scenes/campaign/stages/stage5/world.js

const Batch = preload("res://src/game/engine/batch.gd")
const Cfg = preload("res://src/game/engine/cfg.gd")
const Cityscape = preload("res://src/game/rules/scenes/campaign/utility/cityscape.gd")
const Coll = preload("res://src/game/engine/coll.gd")
const Doors = preload("res://src/game/rules/scenes/campaign/utility/doors.gd")
const EnemyPickup = preload("res://src/game/rules/entities/enemy_pickup.gd")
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
const SpawnRig = preload("res://src/game/rules/entities/spawn_rig.gd")
const Stage5Props = preload("res://src/game/rules/scenes/campaign/stages/stage5/stage5_props.gd")
const Tex = preload("res://src/game/engine/tex.gd")
const Train = preload("res://src/game/rules/entities/train.gd")
const WallFade = preload("res://src/game/engine/wall_fade.gd")
const WorldReg = preload("res://src/game/engine/world_reg.gd")

const S5_MAP := [
	"==============================", "==============================", "==============================",
	"==============================", ",,,,,,,,,,,,,,,,,,,,,,,,,,,,,,", "=====TTTTTTTLLLLLLL===========",
	"=====TTTTTTTLLLLLLL===========", "=====TTTTTTTLLLLLLL===========", "=====TITTTTTLLLLLLL===========",
	"#####.........................", "#2222.........................", "#.HH..........................",
	"#.............................", "#.............................", "#.............................",
	"#.............................", "##@@###@@##@@##@@##@@##@@#--##", "#AAAA#.......................#",
	"#AAAA-.......................#", "#AAAA-.......................#", "#AAAA#.......................#",
	"#AAAA#.......................#", "#AAAA#.......................#", "#AAAA#.......................#",
	"#AAAA#.......................#", "#AAAA#.......................#", "#AAAA#.......................#",
	"#AAAA#.......................#", "#AAAA#.......................#", "#AAAA#.......................#",
	"#AAAA#.......................#", "#AAAA#.......................#", "#AAAA#.......................#",
	"#AAAA#.......................#", "#AAAA#.......................#", "#AAAA#.......................#",
	"#AAAA#.......................#", "#AAAA#.......................#", "#AAAA#.......................#",
	"#AAAA#.......................#", "#AAAA#.................#######", "#AAAA#.................#....1#",
	"#AAAA#.................#....1#", "#AAAA#.................#....1#", "#AAAA#.................-...H1#",
	"#AAAA#.................-...H1#", "#AAAA#.................#....1#", "#AAAA#.................#....1#",
	"#ASSA#.................#....1#", "##############################",
]
const OX := 0.0
const OZ := 0.0
const MAP_COLS := 30.0
const MAP_ROWS := 50.0
const CELL := 16.5
const WALL_H := 25.0
const MAP_X0 := OX - MAP_COLS * CELL / 2.0
const MAP_Z0 := OZ - MAP_ROWS * CELL / 2.0
const STATION_CAR_INDEX := 0.0
const S5_OCC := "campaign-5"
const CITY_GROUND_Y := -6.0
const CITY_TRACK_CLEAR := 90.0
const WEST_LEAD_METERS := 100.0
const SOLID_TOKENS := "#@TIL"
const HALL_ROW0 := 17.0
const PLAYER_ROW0 := 5.0
const ET_CARGO_CARS := 12.0
const ET_LEN := 84.0
const ET_STEP := 88.0
const ET_SPAN := ET_CARGO_CARS * ET_STEP + ET_LEN
const ET_ENTER_X := MAP_X0 - ET_SPAN - ET_LEN
const ET_EXIT_X := MAP_X0 + MAP_COLS * CELL + ET_SPAN

static var TRAIN_CENTER_Z = null
static var ENEMY_TRACK_Z = null
static var TRAIN_BASE_X = null
static var TRAIN_X0 = null
static var TRAIN_X1 = null
static var TRAIN_Z0 = null
static var TRAIN_Z1 = null
static var STATION_TC_X = null
static var STATION_TRAIN_DX = null
static var JOURNEY_ENEMY_Z = null
static var GENERATOR_OBJECT = null
static var TERMINAL_OBJECT = null
static var PLATFORM_DOOR_POS = null
static var CONTROL_DOOR_POS = null
static var SAFE_DOOR_POS = null
static var S5_START = null
static var S5_GENERATOR = null
static var S5_TERMINAL = null
static var S5_BOARD = null
static var S5_SPAWN_MACHINE = null
static var S5_MACHINE_SPAWNS = null
static var SUPPLY_POINTS = null
static var CRATE_POINTS = null
static var BARREL_POINTS = null
static var CAR_SUPPLY_POINTS = null
static var s5_walls = null
static var built = null
static var world_root = null
static var station_root = null
static var train = null
static var journey = null
static var nav_grid = null
static var static_batch = null
static var generator_screen = null
static var terminal_screen = null
static var station_spawn_machine = null
static var machine_blocker = null
static var generator_rotor = null
static var terminal_core = null
static var landmark_visual = null
static var safe_floor_overlay_count = null
static var runout_x1 = null
static var lead_x0 = null
static var fence_dbg = null
static var wall_detail_count = null
static var furniture_mesh_count = null
static var depot_furniture = null
static var platform_furniture = null
static var repair_marker = null
static var terminal_marker = null
static var board_marker = null
static var blockers = null
static var station_doors = null
static var window_panes = null
static var enemy_train = null
static var board_door = null
static var cityscape = null
static var highway = null
static var highway_pickups = null
static var ET_HALF = null


static func _boot():
	TRAIN_CENTER_Z = cell_pos(1.0, 7.5).z
	ENEMY_TRACK_Z = cell_pos(1.0, 2.5).z
	TRAIN_BASE_X = OX - 2.0 * Train.TRAIN_CAR_STEP
	TRAIN_X0 = TRAIN_BASE_X - Train.TRAIN_INNER_HALF_LEN
	TRAIN_X1 = TRAIN_BASE_X + Train.TRAIN_INNER_HALF_LEN
	TRAIN_Z0 = TRAIN_CENTER_Z - Train.TRAIN_INNER_HALF
	TRAIN_Z1 = TRAIN_CENTER_Z + Train.TRAIN_INNER_HALF
	STATION_TC_X = cell_pos(9.0, 1.0).x
	STATION_TRAIN_DX = STATION_TC_X - (TRAIN_BASE_X + STATION_CAR_INDEX * Train.TRAIN_CAR_STEP)
	JOURNEY_ENEMY_Z = TRAIN_CENTER_Z + Train.JOURNEY_TRACK_DZ
	GENERATOR_OBJECT = cell_pos(3.5, 11.0)
	TERMINAL_OBJECT = cell_pos(29.0, 45.5)
	PLATFORM_DOOR_POS = cell_pos(27.5, 17.0)
	CONTROL_DOOR_POS = cell_pos(24.0, 45.5)
	SAFE_DOOR_POS = cell_pos(6.0, 19.5)
	S5_START = cell_pos(3.5, 49.0)
	S5_GENERATOR = cell_pos(3.5, 12.0)
	S5_TERMINAL = cell_pos(28.0, 45.5)
	S5_BOARD = cell_pos(7.0, 10.0)
	S5_SPAWN_MACHINE = cell_pos(16.0, 22.0)
	S5_MACHINE_SPAWNS = [-1.0, 0.0, 1.0].map(func(i): return {x = S5_SPAWN_MACHINE.x - 25.0, z = S5_SPAWN_MACHINE.z + i * 8.0})
	SUPPLY_POINTS = [
		Kit.merge([{type = "ammo", weapon = "pistol"}, cell_pos(3.0, 43.0)]),
		Kit.merge([{type = "ammo", weapon = "rifle"}, cell_pos(10.0, 39.0)]),
		Kit.merge([{type = "ammo", weapon = "shotgun"}, cell_pos(20.0, 33.0)]),
		Kit.merge([{type = "ammo", weapon = "launcher"}, cell_pos(13.0, 18.0)]),
		Kit.merge([{type = "medkit"}, cell_pos(4.0, 25.0)]),
		Kit.merge([{type = "medkit"}, cell_pos(21.0, 20.0)]),
	]
	CRATE_POINTS = [
		Kit.merge([{area = "depot"}, cell_pos(11.0, 45.0)]),
		Kit.merge([{area = "depot"}, cell_pos(18.0, 37.0)]),
		Kit.merge([{area = "depot"}, cell_pos(24.0, 28.0)]),
	]
	var _fn1 = func(_p1):
		var c = _p1[0]
		var r = _p1[1]
		return cell_pos(c, r)
	BARREL_POINTS = [[8.0, 22.0], [13.0, 29.0], [22.0, 30.0], [9.0, 38.0], [16.0, 42.0], [23.0, 39.0], [18.0, 48.0], [27.0, 34.0]].map(_fn1)
	CAR_SUPPLY_POINTS = [
		{type = "ammo", weapon = "rifle", x = TRAIN_X0 + 16.0, z = TRAIN_CENTER_Z - 5.0},
		{type = "ammo", weapon = "shotgun", x = TRAIN_X1 - 16.0, z = TRAIN_CENTER_Z - 5.0},
		{type = "medkit", x = TRAIN_BASE_X, z = TRAIN_CENTER_Z + 5.0},
	]
	s5_walls = null
	built = false
	world_root = null
	station_root = null
	train = null
	journey = null
	nav_grid = null
	static_batch = []
	generator_screen = null
	terminal_screen = null
	station_spawn_machine = null
	machine_blocker = null
	generator_rotor = null
	terminal_core = null
	landmark_visual = {generatorMeshes = 0.0, terminalMeshes = 0.0, animatedParts = 0.0}
	safe_floor_overlay_count = 0.0
	runout_x1 = 0.0
	lead_x0 = 0.0
	fence_dbg = null
	wall_detail_count = 0.0
	furniture_mesh_count = 0.0
	depot_furniture = []
	platform_furniture = []
	repair_marker = null
	terminal_marker = null
	board_marker = null
	blockers = []
	station_doors = []
	window_panes = []
	enemy_train = null
	board_door = null
	cityscape = null
	highway = null
	highway_pickups = []
	ET_HALF = Train.TRAIN_HALF_WIDTH


static func cell_pos(c, r):
	return {x = MAP_X0 + (c - 0.5) * CELL, z = MAP_Z0 + (r - 0.5) * CELL}


static func map_cell_at(x, z):
	var c = floorf((x - MAP_X0) / CELL)
	var r = floorf((z - MAP_Z0) / CELL)
	if c < 0.0 or c >= MAP_COLS or r < 0.0 or r >= MAP_ROWS:
		return {c = c, r = r, token = "#"}
	return {c = c, r = r, token = S5_MAP[r][c]}


static func open_token(token):
	return not token in SOLID_TOKENS


static func wall_token(token):
	return token == "#" or token == "@"


static func safe_token(token):
	return token == "A" or token == "S"


static func stage5_walk(x, z, r = 0.0):
	if r == null:
		r = 0.0
	var d = maxf(0.0, r)
	return open_token(map_cell_at(x - d, z - d).get("token")) and open_token(map_cell_at(x + d, z - d).get("token")) and open_token(map_cell_at(x - d, z + d).get("token")) and open_token(map_cell_at(x + d, z + d).get("token"))


static func train_walk(x = null, z = null, r = 0.0):
	if r == null:
		r = 0.0
	return x >= TRAIN_X0 + r and x <= TRAIN_X1 - r and z >= TRAIN_Z0 + r and z <= TRAIN_Z1 - r


static func corner_cells(x, z, r):
	var d = maxf(0.0, r)
	return [map_cell_at(x - d, z - d), map_cell_at(x + d, z - d), map_cell_at(x - d, z + d), map_cell_at(x + d, z + d)]


static func player_station_walk(x = null, z = null, r = 0.0):
	if r == null:
		r = 0.0
	return corner_cells(x, z, r).all(func(m): return m.r >= PLAYER_ROW0 and open_token(m.get("token")))


static func robot_station_walk(x = null, z = null, r = 0.0):
	if r == null:
		r = 0.0
	return corner_cells(x, z, r).all(func(m): return open_token(m.get("token")))


static func hall_spawn_walk(x = null, z = null, r = 0.0):
	if r == null:
		r = 0.0
	return corner_cells(x, z, r).all(func(m): return m.r >= HALL_ROW0 and open_token(m.get("token")) and not safe_token(m.get("token")))


static func add_blocker(x = null, z = null, hx = null, hz = null, top = 16.0, standable = false):
	if top == null:
		top = 16.0
	if standable == null:
		standable = false
	var b = {
		x = x, z = z, hx = hx, hz = hz, axx = 1.0, axz = 0.0, azx = 0.0, azz = 1.0, rad = Kit.hypot(hx, hz),
		top = top, standable = standable,
	}
	blockers.append(b)
	return b


static func blocked_at(x, z, rad = 3.5):
	for b in Coll.near_at(blockers, x, z, rad):
		if absf(x - b.x) <= b.get("hx") + rad and absf(z - b.z) <= b.get("hz") + rad:
			return true
	return false


static func resolve_station_doors(pos, radius):
	Doors.resolve_doors(station_doors, pos, radius)


static func resolve(pos = null, radius = null, feet_y = 0.0):
	if feet_y == null:
		feet_y = 0.0
	Coll.resolve_blockers(pos, radius, feet_y, blockers)
	resolve_station_doors(pos, radius)


static func stage5_ground_height(x, z, feet_y):
	return Coll.blockers_ground_height(x, z, feet_y, blockers)


static func platform_door():
	return Kit.find(station_doors, func(d): return d.get("kind") == "platform")


static func safe_door():
	return Kit.find(station_doors, func(d): return d.get("kind") == "safe")


static func update_station_spawn_machine(dt, active, hit = 0.0):
	if Kit.g(Kit.g(station_spawn_machine, "group"), "visible"):
		SpawnRig.update_spawn_machine(station_spawn_machine, dt, active, hit)


static func kill_station_spawn_machine():
	if station_spawn_machine != null:
		SpawnRig.wreck_spawn_machine(station_spawn_machine)


static func update_station_doors(dt, platform_open, safe_open = false):
	var platform = platform_door()
	for d in station_doors:
		if Kit.same(d, platform):
			continue
		var forced_open = (safe_open if d.get("kind") == "safe" else false)
		d.target = 1.0 if forced_open else Doors.door_proximity_target(d, dt, Rig.camera.position.x, Rig.camera.position.z, CELL)
	if platform:
		platform.target = 1.0 if platform_open else 0.0
		platform.canOpen = not (not platform_open)
		platform.linger = 0.0
	for d in station_doors:
		Doors.update_door_motion(d, dt, d.get("target"))
		Doors.set_door_side_light_state(d.get("lamps"), d.get("canOpen"))


static func stage5_seg_hits_wall(x0, z0, x1, z1):
	var dist = Kit.hypot(x1 - x0, z1 - z0)
	var steps = maxf(1.0, ceilf(dist / (CELL * 0.3)))
	for i in range(1, Kit.count(steps, true)):
		var k = i / steps
		if wall_token(map_cell_at(x0 + (x1 - x0) * k, z0 + (z1 - z0) * k).get("token")):
			return true
	return false


static func station_door_blocks(x0, z0, x1, z1):
	return Doors.door_blocks_shot(station_doors, x0, z0, x1, z1, 0.0)


static func station_door_clamp_shot(b):
	return Doors.door_clamp_shot(station_doors, b)


static func et_cfg():
	return Cfg.data.campaign.stage5.enemyTrain


static func enemy_car_offset_x(i):
	return i * ET_STEP


static func reset_enemy_cars():
	if enemy_train == null:
		return
	for i in Kit.len_of(enemy_train.get("cars")):
		enemy_train.cars[i].visible = true
		enemy_train.cars[i].position.x = enemy_car_offset_x(i)
	for r in enemy_train.get("ramps"):
		r.rotation.x = 0.0
	for s in enemy_train.get("strobes"):
		s.visible = false


static func set_enemy_ramp(i, k):
	var r = Kit.at(Kit.g(enemy_train, "ramps"), i)
	if r:
		r.rotation.x = maxf(0.0, minf(1.0, k)) * Stage5Props.ET_RAMP_OPEN


static func set_enemy_strobe(i, on):
	var s = Kit.at(Kit.g(enemy_train, "strobes"), i)
	if s:
		s.visible = not (not on)


static func set_enemy_car_drift(i, dx):
	var c = Kit.at(Kit.g(enemy_train, "cars"), i)
	if c:
		c.position.x = enemy_car_offset_x(i) + dx


static func set_enemy_car_visible(i, on):
	var c = Kit.at(Kit.g(enemy_train, "cars"), i)
	if c:
		c.visible = not (not on)


static func park_enemy_train():
	if enemy_train == null:
		return
	enemy_train.group.visible = false
	enemy_train.group.position = Vector3(ET_ENTER_X, 0.0, ENEMY_TRACK_Z)
	enemy_train.wheelPhase = 0.0
	for w in enemy_train.get("wheels"):
		w.rotation.y = 0.0
	reset_enemy_cars()


static func car_center_x():
	return train.get("group").position.x + train.get("cars")[Train.TRAIN_PLAYER_CAR].position.x if train != null else 0.0


static func loco_center_x():
	return train.get("group").position.x + train.get("cars")[Train.TRAIN_LOCO_CAR].position.x if train != null else 0.0


static func board_door_pos():
	return {x = car_center_x() + Train.TRAIN_DOOR_X, z = TRAIN_CENTER_Z + Train.TRAIN_DOOR_LEAF_Z}


static func set_board_door_target(v):
	if board_door != null:
		board_door.target = 1.0 if v else 0.0


static func update_board_door(dt):
	if board_door == null:
		return
	var sec = maxf(0.05, Cfg.data.campaign.stage5.departure.doorMoveSec)
	var prev = board_door.get("open")
	var step_ = dt / sec
	board_door.open = minf(board_door.get("target"), board_door.get("open") + step_) if board_door.get("open", NAN) < board_door.get("target", NAN) else maxf(board_door.get("target"), board_door.get("open") - step_)
	var p = board_door_pos()
	Doors.door_motion_sfx(board_door, prev, p.x, p.z)
	var e = board_door.get("open") * board_door.get("open") * (3.0 - 2.0 * board_door.get("open"))
	Doors.set_split_door_open(board_door.get("rig"), e)


static func reset_board_door():
	if board_door == null:
		return
	board_door.open = 0.0
	board_door.target = 0.0
	Doors.set_split_door_open(board_door.get("rig"), 0.0)


static func spin_enemy_train(dt, speed):
	if enemy_train == null:
		return
	enemy_train.wheelPhase += dt * maxf(0.0, speed) * 0.11
	for w in enemy_train.get("wheels"):
		w.rotation.y = enemy_train.get("wheelPhase")


static func set_station_train_view(at_station):
	if train == null:
		return
	for c in train.get("group").get_children():
		c.visible = true
	train.group.position.x = STATION_TRAIN_DX if at_station else 0.0


static func build_world():
	Tex.ground_mode("s5", "indoor")
	world_root = Grp.new()
	Rig.scene.add(world_root)
	station_root = Grp.new()
	world_root.add(station_root)
	var m = {
		ground = Mtl.lambert({color = Palette.PAL.concrete}),
		asphalt = Mtl.lambert({color = Palette.PAL.ink}), body = Mtl.lambert({color = Palette.PAL.gunmetal}),
		panel = Mtl.lambert({color = Palette.PAL.panel}), steel = Mtl.lambert({color = Palette.PAL.steel}),
		ink = Mtl.lambert({color = Palette.PAL.ink}), wood = Mtl.lambert({color = Palette.PAL.wood}),
		hazard = Mtl.lambert({color = Palette.PAL.hazard}), white = Mtl.lambert({color = Palette.PAL.white}),
		tech = Mtl.lambert({color = Palette.PAL.techDim, emissive = Palette.PAL.tech, emissiveIntensity = Palette.EMISSIVE_MAX * 0.58}),
		amber = Mtl.lambert({
			color = Palette.PAL.amberDim, emissive = Palette.PAL.amber,
			emissiveIntensity = Palette.EMISSIVE_MAX * 0.48,
		}),
		lamp = Mtl.basic({color = Palette.PAL.amber, toneMapped = false}),
		glass = Mtl.lambert({color = Palette.PAL.screenBg, transparent = true, opacity = 0.22}),
	}
	var static_props = []
	var capture = [null]
	var add_static = func(sx = null, sy = null, sz = null, x = null, y = null, z = null, mat = m.get("ground"), _a7 = null, _a8 = null):
		if mat == null:
			mat = m.get("ground")
		var m2 = Msh.new(Geo.box(sx, sy, sz), mat)
		m2.position = Vector3(x, y, z)
		m2.cast_shadow = true
		m2.receive_shadow = true
		Kit.or_(capture[0], static_props).append(m2)
		return m2
	var add_static_geo = func(geo = null, x = null, y = null, z = null, mat = null, rx = 0.0, ry = 0.0, rz = 0.0, _a8 = null):
		if rx == null:
			rx = 0.0
		if ry == null:
			ry = 0.0
		if rz == null:
			rz = 0.0
		var m2 = Msh.new(geo, mat)
		m2.position = Vector3(x, y, z)
		m2.rotation = Vector3(rx, ry, rz)
		m2.cast_shadow = true
		m2.receive_shadow = true
		Kit.or_(capture[0], static_props).append(m2)
		return m2
	add_static.call(MAP_COLS * CELL, 2.0, MAP_ROWS * CELL, OX, -1.0, OZ, m.get("ground"))
	add_static.call(MAP_COLS * CELL, 1.0, 9.0 * CELL, OX, -0.1, cell_pos(1.0, 5.0).z, m.get("asphalt"))
	add_static.call(MAP_COLS * CELL, 0.8, 41.0 * CELL, OX, 0.0, cell_pos(1.0, 30.0).z, m.get("panel"))
	safe_floor_overlay_count = 0.0
	wall_detail_count = 0.0
	furniture_mesh_count = 0.0
	var is_wall = func(c = null, r = null):
		return c < 0.0 or c >= MAP_COLS or r < 0.0 or r >= MAP_ROWS or S5_MAP[r][c] == "#" or S5_MAP[r][c] == "@"
	var wall_cells5 = []
	for r in Kit.count(MAP_ROWS):
		for c in Kit.count(MAP_COLS):
			var token = S5_MAP[r][c]
			var p = cell_pos(c + 1.0, r + 1.0)
			if token == "#":
				wall_cells5.append({c = c, r = r, x = p.x, z = p.z})
				add_blocker(p.x, p.z, CELL / 2.0, CELL / 2.0, WALL_H)
			elif token == "@":
				var wg = Grp.new()
				var add_win = func(sx, sy, sz, x, y, z, mat):
					var m2 = Msh.new(Geo.box(sx, sy, sz), mat)
					m2.position = Vector3(x, y, z)
					m2.cast_shadow = true
					m2.receive_shadow = true
					wg.add(m2)
					return m2
				add_win.call(CELL, 6.0, CELL, p.x, 3.0, p.z, m.get("body"))
				add_win.call(CELL, 5.0, CELL, p.x, WALL_H - 2.5, p.z, m.get("body"))
				add_win.call(2.2, 14.0, CELL, p.x - CELL / 2.0 + 1.1, 13.0, p.z, m.get("steel"))
				add_win.call(2.2, 14.0, CELL, p.x + CELL / 2.0 - 1.1, 13.0, p.z, m.get("steel"))
				Occlusion.weld_occluder(S5_OCC, station_root, wg, {x = p.x, z = p.z, hx = CELL / 2.0, hz = CELL / 2.0, top = WALL_H})
				var glass = Msh.new(Geo.box(CELL, 14.0, 1.4), m.get("glass"))
				glass.position = Vector3(p.x, 13.0, p.z)
				station_root.add(glass)
				window_panes.append(glass)
				add_blocker(p.x, p.z, CELL / 2.0, CELL / 2.0, WALL_H)
	s5_walls = WallFade.build_fadeable_walls({
		key = S5_OCC, parent = station_root, cells = wall_cells5, cell = CELL, wallH = WALL_H,
		bodyMat = m.get("body"),
		detail = {
			isWall = is_wall, panel = m.get("panel"), steel = m.get("steel"), ink = m.get("ink"),
			accent = m.get("hazard"), accentEvery = 11.0,
		},
	})
	wall_detail_count = s5_walls.get("details")
	var runout = Kit.or_(Cfg.data.campaign.stage5.get("departureShiftUnits"), 330.0) + 120.0
	var map_x1 = MAP_X0 + MAP_COLS * CELL
	runout_x1 = map_x1 + runout
	lead_x0 = MAP_X0 - WEST_LEAD_METERS * Cfg.CAMP_M
	fence_dbg = Stage5Props.build_track_bed(m, add_static, {
		leadX0 = lead_x0, runoutX1 = runout_x1, mapX0 = MAP_X0, mapX1 = map_x1, northEdgeZ = MAP_Z0,
		bandZ = cell_pos(1.0, 5.0).z, bandD = 9.0 * CELL, gaugeHalf = Train.TRAIN_GAUGE_HALF,
		tracks = [TRAIN_CENTER_Z, ENEMY_TRACK_Z],
	})
	add_static.call(MAP_COLS * CELL, 0.35, 2.0, OX, 0.65, cell_pos(1.0, 10.0).z - CELL / 2.0 + 2.0, m.get("hazard"))
	for c in [6.0, 15.0, 24.0]:
		var p = cell_pos(c, 15.0)
		add_static.call(3.0, 29.0, 3.0, p.x, 14.5, p.z, m.get("steel"))
		add_static.call(3.0, 3.0, CELL * 7.0, p.x, 29.0, p.z - CELL * 2.5, m.get("steel"))
	var reg_furniture = func(which = null, kind = null, p = null, hx = null, hz = null, top = null):
		add_blocker(p.x, p.z, hx, hz, top)
		(platform_furniture if which == "platform" else depot_furniture).append({kind = kind, x = p.x, z = p.z, hx = hx, hz = hz, top = top, solid = true})
		if capture[0] != null and capture[0].size():
			var g = Grp.new()
			for m2 in capture[0]:
				g.add(m2)
			Occlusion.weld_occluder(S5_OCC, station_root, g, {x = p.x, z = p.z, radius = (hx + hz) / 2.0 + 2.0, top = top})
			capture[0].clear()
	capture[0] = []
	furniture_mesh_count = Stage5Props.build_station_furniture(m, add_static, add_static_geo, reg_furniture).get("meshes")
	for m2 in capture[0]:
		static_props.append(m2)
	capture[0] = null
	static_batch = Batch.add_merged_static(station_root, static_props)
	var gen = Stage5Props.build_generator(m, station_root, GENERATOR_OBJECT, add_blocker)
	generator_screen = gen.get("screen")
	generator_rotor = gen.get("rotor")
	Occlusion.register_occluder(S5_OCC, gen.get("group"), {x = GENERATOR_OBJECT.x, z = GENERATOR_OBJECT.z, radius = 24.0, top = 26.0})
	landmark_visual.generatorMeshes = gen.get("meshes")
	landmark_visual.animatedParts += 1.0
	var term = Stage5Props.build_terminal(m, station_root, TERMINAL_OBJECT, add_blocker)
	terminal_screen = term.get("screen")
	terminal_core = term.get("core")
	Occlusion.register_occluder(S5_OCC, term.get("group"), {x = TERMINAL_OBJECT.x, z = TERMINAL_OBJECT.z, radius = 26.0, top = 27.0})
	landmark_visual.terminalMeshes = term.get("meshes")
	landmark_visual.animatedParts += 1.0
	station_spawn_machine = SpawnRig.build_spawn_machine_mesh(30.0, 20.0, 30.0)
	station_spawn_machine.group.position = Vector3(S5_SPAWN_MACHINE.x, 0.0, S5_SPAWN_MACHINE.z)
	station_spawn_machine.group.rotation.y = -PI / 2.0
	station_root.add(station_spawn_machine.get("group"))
	machine_blocker = add_blocker(S5_SPAWN_MACHINE.x, S5_SPAWN_MACHINE.z, 16.0, 16.0, 25.0)
	Occlusion.register_occluder(S5_OCC, station_spawn_machine.get("group"), {x = S5_SPAWN_MACHINE.x, z = S5_SPAWN_MACHINE.z, radius = 17.0, top = 30.0})
	null
	for _e1 in [
		["platform", PLATFORM_DOOR_POS, CELL * 1.92, 3.5], ["control", CONTROL_DOOR_POS, 3.5, CELL * 1.92],
		["safe", SAFE_DOOR_POS, 3.5, CELL * 1.92],
	]:
		var kind = _e1[0]
		var p = _e1[1]
		var sx = _e1[2]
		var sz = _e1[3]
		station_doors.append(Stage5Props.build_station_door(m, station_root, kind, p.x, p.z, sx, sz))
	repair_marker = Stage5Props.build_marker.call(Rig.scene, S5_GENERATOR.x, S5_GENERATOR.z, Palette.PAL.amber)
	terminal_marker = Stage5Props.build_marker.call(Rig.scene, S5_TERMINAL.x, S5_TERMINAL.z, Palette.PAL.amber)
	board_marker = Stage5Props.build_marker.call(Rig.scene, S5_BOARD.x, S5_BOARD.z, Palette.PAL.amber)
	train = Train.build_military_train_mesh(TRAIN_BASE_X, TRAIN_CENTER_Z)
	Rig.scene.add(train.get("group"))
	board_door = {
		kind = "board", open = 0.0, target = 0.0,
		rig = Doors.build_split_door(train.get("cars")[Train.TRAIN_PLAYER_CAR], m.get("panel"), Train.TRAIN_DOOR_X, Train.TRAIN_SIDE_WALL_H / 2.0, Train.TRAIN_DOOR_LEAF_Z, Train.TRAIN_DOOR_HALF * 2.0, Train.TRAIN_SIDE_WALL_H, Train.TRAIN_DOOR_T, {headRail = {mat = m.get("steel"), h = 1.2, t = Train.TRAIN_DOOR_T + 1.1, overhang = 2.0}}),
	}
	enemy_train = Stage5Props.build_enemy_train(m, world_root, ET_CARGO_CARS, ET_LEN, ET_STEP, ET_HALF, ET_ENTER_X, ENEMY_TRACK_Z)
	journey = Train.build_train_journey_scenery(TRAIN_BASE_X, TRAIN_CENTER_Z, Train.JOURNEY_TRACK_DZ)
	Rig.scene.add(journey.get("group"))
	highway = Train.build_journey_highway(TRAIN_BASE_X, TRAIN_CENTER_Z)
	Rig.scene.add(highway.get("group"))
	Tex.ground_mode("s5c", "")
	for i in Kit.count(maxf(2.0, Kit.i32(Kit.or_(Cfg.data.campaign.stage5.get("highway"), {}).get("maxActivePickups")) + 1.0)):
		var p = EnemyPickup.build_enemy_pickup_mesh(Cfg.CAMP_M)
		Rig.scene.add(p.get("group"))
		EnemyPickup.reset_enemy_pickup_visual(p)
		highway_pickups.append(p)
	cityscape = Cityscape.build_campaign_cityscape(OX, OZ, MAP_COLS * CELL / 2.0, MAP_ROWS * CELL / 2.0, {
		parent = station_root, groundY = CITY_GROUND_Y,
		corridor = {z0 = ENEMY_TRACK_Z - CITY_TRACK_CLEAR, z1 = TRAIN_CENTER_Z + CITY_TRACK_CLEAR},
	})
	var lamp_cells = [[3.0, 20.0], [11.0, 20.0], [20.0, 20.0], [28.0, 20.0], [8.0, 32.0], [17.0, 32.0], [27.0, 32.0], [15.0, 13.0]]
	for _e1 in lamp_cells:
		var c = _e1[0]
		var r = _e1[1]
		var _d1 = cell_pos(c, r)
		var x = _d1.x
		var z = _d1.z
		var l = Lamp.new(Palette.PAL.amber, 0.48, 145.0)
		l.position = Vector3(x, 25.0, z)
		Rig.scene.add(l)
		Lighting.register_stage_light("campaign-5", l)
		var bulb = Msh.new(Geo.sphere(1.1, 8.0, 6.0), m.get("lamp"))
		bulb.position = l.position
		station_root.add(bulb)
	nav_grid = Nav.make_nav_grid(MAP_X0, MAP_Z0, CELL, MAP_COLS, MAP_ROWS, func(x = null, z = null): return stage5_walk(x, z, 4.0) and not blocked_at(x, z, 3.5))


static func ensure_world():
	if built:
		return
	built = true
	build_world()
	WorldReg.register_campaign_world_root({
		key = "campaign-5", root = world_root, lightsKey = "campaign-5",
		bounds = {x0 = OX - 4000.0, x1 = OX + 4000.0, z0 = OZ - 2000.0, z1 = OZ + 2000.0},
		warmupViews = [{x = OX, y = 0.0, z = OZ}],
	})


static func pulse_markers():
	var t = Kit.now() * 0.004
	for _e1 in [[repair_marker, 0.0], [terminal_marker, 1.4], [board_marker, 2.8]]:
		var m = _e1[0]
		var p = _e1[1]
		if m and m.visible:
			m.material.opacity = 0.28 + 0.22 * (0.5 + 0.5 * sin(t + p))


static func update_landmarks(dt, repair_done, unlocked):
	if generator_rotor:
		generator_rotor.rotation.x += dt * (2.1 if repair_done else 0.16)
	if terminal_core:
		terminal_core.rotation.y += dt * (0.8 if unlocked else 0.22)


static func lit_screen(mesh, intensity):
	mesh.material.color = Kit.hex(Palette.PAL.tech)
	mesh.material.emissive = Kit.hex(Palette.PAL.tech)
	mesh.material.emissiveIntensity = intensity


static func reset_world_visual():
	if machine_blocker != null and not Kit.includes(blockers, machine_blocker):
		blockers.append(machine_blocker)
	Train.reset_train_visual(train)
	Train.reset_journey_scenery(journey)
	park_enemy_train()
	Train.reset_journey_highway(highway)
	for p in highway_pickups:
		EnemyPickup.reset_enemy_pickup_visual(p)
	train.group.position = Vector3(0.0, 0.0, 0.0)
	station_root.visible = true
	set_station_train_view(true)
	reset_board_door()
	for d in station_doors:
		d.open = 0.0
		d.target = 0.0
		d.linger = 0.0
		Doors.update_door_motion(d, 0.0, 0.0)
		d.canOpen = d.get("kind") != "platform"
		Doors.set_door_side_light_state(d.get("lamps"), d.get("canOpen"))
	board_marker.visible = false
	terminal_marker.visible = board_marker.visible
	repair_marker.visible = terminal_marker.visible
	generator_screen.material.color = Kit.hex(Palette.PAL.screenBg)
	generator_screen.material.emissive = Kit.hex(Palette.PAL.techDim)
	generator_screen.material.emissiveIntensity = 0.25
	terminal_screen.material.color = Kit.hex(Palette.PAL.screenBg)
	terminal_screen.material.emissive = Kit.hex(Palette.PAL.techDim)
	terminal_screen.material.emissiveIntensity = 0.25
	if generator_rotor:
		generator_rotor.rotation.x = 0.0
	if terminal_core:
		terminal_core.rotation.y = 0.0
	if station_spawn_machine != null:
		station_spawn_machine.group.visible = true
		SpawnRig.reset_spawn_machine(station_spawn_machine, false)
		station_spawn_machine.hatchFrame.scale = Vector3.ONE * 1.0
	Occlusion.reset_stage_occluders(S5_OCC)


static func update_station_occluders(dt):
	Occlusion.update_stage_occluders(S5_OCC, dt)


static func station_extra():
	return Nav.door_extra("s5", station_doors)
