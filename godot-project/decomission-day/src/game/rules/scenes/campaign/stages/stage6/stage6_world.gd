extends RefCounted

# port dari src/scenes/campaign/stages/stage6/world.js

const Batch = preload("res://src/game/engine/batch.gd")
const Cityscape = preload("res://src/game/rules/scenes/campaign/utility/cityscape.gd")
const Coll = preload("res://src/game/engine/coll.gd")
const Doors = preload("res://src/game/rules/scenes/campaign/utility/doors.gd")
const Geo = preload("res://src/game/engine/geo.gd")
const Grp = preload("res://src/game/engine/grp.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Lamp = preload("res://src/game/engine/lamp.gd")
const Lighting = preload("res://src/game/engine/lighting.gd")
const Msh = preload("res://src/game/engine/msh.gd")
const Mth = preload("res://src/game/rules/core/mth.gd")
const Mtl = preload("res://src/game/engine/mtl.gd")
const Nav = preload("res://src/game/engine/nav.gd")
const Occlusion = preload("res://src/game/engine/occlusion.gd")
const Palette = preload("res://src/game/engine/palette_.gd")
const Rig = preload("res://src/game/engine/rig.gd")
const SpawnRig = preload("res://src/game/rules/entities/spawn_rig.gd")
const Tex = preload("res://src/game/engine/tex.gd")
const WallFade = preload("res://src/game/engine/wall_fade.gd")
const WorldReg = preload("res://src/game/engine/world_reg.gd")

const OX := 0.0
const OZ := 0.0
const MAP_COLS := 50.0
const MAP_ROWS := 50.0
const CELL := 14.0
const WALL_H := 25.0
const MAP_X0 := OX - MAP_COLS * CELL / 2.0
const MAP_Z0 := OZ - MAP_ROWS * CELL / 2.0
const CITY_GROUND_Y := -6.0
const S6_MAP := [
	"###########################################@@@@###",
	"#..........................................FFFF..#",
	"#................................................#",
	"#................................................#",
	"#................................................#",
	"#.......................................#........#",
	"#..K###.......###.......###.......###...#........#",
	"#..K###.......###.......###.......###...#........#",
	"#..K###.......###.......###.......###...#........#",
	"#.......................................#........#",
	"#.......................................#........#",
	"#.......................................#........#",
	"#.......................................#........#",
	"#.......................................#........#",
	"#.......................................#........#",
	"#.......................................#........#",
	"#...###.......###......K###.......###...#........#",
	"#...###.......###......K###.......###...#........#",
	"#...###.......###......K###.......###...#........#",
	"#.......................................#........#",
	"#.......................................#........#",
	"#.......................................#........#",
	"#.......................................#........#",
	"#.......................................#........#",
	"#.......................................#........#",
	"#.......................................#........#",
	"#...###.......###.......###......K###...#........#",
	"#...###.......###.......###......K###...#........#",
	"#...###.......###.......###......K###...#........#",
	"#.......................................#........#",
	"#.......................................#........#",
	"#.......................................#........#",
	"#.......................................#........#",
	"#.......................................#........#",
	"#.......................................#...II...#",
	"###--#######################################==####",
	"#WWWWWWWWWWWWWWWWWWWWWWWWWWWW#...................#",
	"#WWWWWWWWWWWWWWWWWWWWWWWWWWWW#...................#",
	"#WWWWWWWWWWWWWWWWWWWWWWWWWWWW#...................#",
	"#WWWWWWWWWWWWWWWWWWWWWWWWWWWW#...................#",
	"#WWWWWWWWWWWWWWWWWWWWWWWWWWWW#...GGG..GGG..GGG...#",
	"#WWWWWWWWWWWWWWWWWWWWWWWWWWWW#...GGG..GGG..GGG...#",
	"#WWWWWWWWWWWWWWWWWWWWWWWWWWWW#...GGG..GGG..GGG...#",
	"###--#########################....H....H....H....#",
	"#AAAAAAAAAAAAAAAAAAAAAAAAAAAA#...................#",
	"#AAAAAAAAAAAAAAAAAAAAAAAAAAAA#...................#",
	"#AAAAAAAAAAAAAAAAAAAAAAAAAAAA#...................#",
	"#AAAAAAAAAAAAAAAAAAAAAAAAAAAA#...................#",
	"#AAAAAAAAAAAAAAAAAAAAAAAAAAAA#...................#",
	"#AAAAAAAAAAAAAAAAAAAAAAAAAASA#####################",
]
const MACHINE_SIZE := 30.0
const ENCOUNTER_POINTS := {
	hall = [
		[8.0, 3.0], [20.0, 3.0], [26.0, 2.0], [12.0, 10.0], [28.0, 11.0], [38.0, 8.0], [2.0, 12.0],
		[18.0, 21.0], [30.0, 22.0], [8.0, 24.0], [38.0, 20.0], [12.0, 31.0], [26.0, 32.0], [36.0, 30.0],
		[20.0, 13.0], [6.0, 20.0],
	],
	grid = [
		[33.0, 37.0], [36.0, 38.0], [42.0, 37.0], [46.0, 39.0], [31.0, 45.0], [36.0, 46.0], [41.0, 46.0],
		[45.0, 44.0], [47.0, 42.0], [30.0, 47.0],
	],
	exfil = [
		[46.0, 30.0], [43.0, 24.0], [47.0, 18.0], [44.0, 12.0], [46.0, 6.0], [42.0, 3.0], [35.0, 1.0],
		[24.0, 1.0],
	],
}
const AUTO_DOORS := ["safe", "hall"]
const KEYED_AUTO_DOORS := ["grid"]
const S6_OCC := "campaign-6"
const SOLID_TOKENS := "#KG"

static var S6_START = null
static var S6_FINISH = null
static var RACK_POINTS = null
static var GENERATOR_POINTS = null
static var MACHINE_POINTS = null
static var SUPPLY_POINTS = null
static var CRATE_POINTS = null
static var DOOR_LAYOUT = null
static var s6_walls = null
static var built = null
static var world_root = null
static var nav_grid = null
static var static_batch = null
static var wall_detail_count = null
static var furniture_mesh_count = null
static var rack_detail_count = null
static var blockers = null
static var doors = null
static var prop_records = null
static var stage_lights = null
static var spark_pool = null
static var rack_visuals = null
static var generator_visuals = null
static var machines = null
static var finish_marker = null
static var cityscape = null
static var rack_markers = null
static var repair_markers = null
static var spark_t = null
static var prop_capture = null


static func _boot():
	S6_START = cell_pos(27.0, 49.0)
	S6_FINISH = cell_pos(44.5, 1.0)
	RACK_POINTS = [
		Kit.merge([{id = 0.0}, cell_pos(3.0, 7.0), {stand = cell_pos(2.0, 7.0)}]),
		Kit.merge([{id = 1.0}, cell_pos(23.0, 17.0), {stand = cell_pos(22.0, 17.0)}]),
		Kit.merge([{id = 2.0}, cell_pos(33.0, 27.0), {stand = cell_pos(32.0, 27.0)}]),
	]
	GENERATOR_POINTS = [
		Kit.merge([{id = 0.0}, cell_pos(34.0, 41.0), {stand = cell_pos(34.0, 43.0)}]),
		Kit.merge([{id = 1.0}, cell_pos(39.0, 41.0), {stand = cell_pos(39.0, 43.0)}]),
		Kit.merge([{id = 2.0}, cell_pos(44.0, 41.0), {stand = cell_pos(44.0, 43.0)}]),
	]
	MACHINE_POINTS = [
		Kit.merge([{id = 0.0}, cell_pos(31.0, 3.0), {hatch = cell_pos(31.0, 6.0)}]),
		Kit.merge([{id = 1.0}, cell_pos(38.0, 3.0), {hatch = cell_pos(38.0, 6.0)}]),
	]
	SUPPLY_POINTS = [
		Kit.merge([{type = "ammo", weapon = "pistol"}, cell_pos(3.0, 38.0)]),
		Kit.merge([{type = "ammo", weapon = "rifle"}, cell_pos(8.0, 38.0)]),
		Kit.merge([{type = "ammo", weapon = "shotgun"}, cell_pos(13.0, 38.0)]),
		Kit.merge([{type = "ammo", weapon = "launcher"}, cell_pos(18.0, 38.0)]),
		Kit.merge([{type = "ammo", weapon = "rifle"}, cell_pos(23.0, 38.0)]),
		Kit.merge([{type = "ammo", weapon = "shotgun"}, cell_pos(6.0, 42.0)]),
		Kit.merge([{type = "ammo", weapon = "pistol"}, cell_pos(16.0, 42.0)]),
		Kit.merge([{type = "ammo", weapon = "launcher"}, cell_pos(26.0, 42.0)]),
		Kit.merge([{type = "medkit"}, cell_pos(11.0, 42.0)]),
		Kit.merge([{type = "medkit"}, cell_pos(21.0, 42.0)]),
		Kit.merge([{type = "medkit"}, cell_pos(26.0, 38.0)]),
	]
	CRATE_POINTS = [
		Kit.merge([{area = "hall"}, cell_pos(10.0, 12.0)]),
		Kit.merge([{area = "hall"}, cell_pos(30.0, 21.0)]),
		Kit.merge([{area = "hall"}, cell_pos(19.0, 33.0)]),
		Kit.merge([{area = "corridor"}, cell_pos(46.0, 15.0)]),
		Kit.merge([{area = "grid"}, cell_pos(47.0, 38.0)]),
	]
	DOOR_LAYOUT = [
		Kit.merge([{kind = "safe"}, cell_pos(3.5, 43.0), {sx = CELL * 2.0, sz = 4.0}]),
		Kit.merge([{kind = "hall"}, cell_pos(3.5, 35.0), {sx = CELL * 2.0, sz = 4.0}]),
		Kit.merge([{kind = "grid"}, cell_pos(44.5, 35.0), {sx = CELL * 2.0, sz = 4.5}]),
		Kit.merge([{kind = "chapter"}, cell_pos(44.5, 0.0), {sx = CELL * 4.0, sz = 4.5}]),
	]
	s6_walls = null
	built = false
	world_root = null
	nav_grid = null
	static_batch = []
	wall_detail_count = 0.0
	furniture_mesh_count = 0.0
	rack_detail_count = 0.0
	blockers = []
	doors = []
	prop_records = []
	stage_lights = []
	spark_pool = []
	rack_visuals = []
	generator_visuals = []
	machines = []
	finish_marker = null
	cityscape = null
	rack_markers = []
	repair_markers = []
	spark_t = 0.0
	prop_capture = null


static func cell_pos(c, r):
	return {x = MAP_X0 + (c + 0.5) * CELL, z = MAP_Z0 + (r + 0.5) * CELL}


static func stage6_nav():
	return nav_grid


static func stage6_machines():
	return machines


static func map_cell_at(x, z):
	var c = floorf((x - MAP_X0) / CELL)
	var r = floorf((z - MAP_Z0) / CELL)
	if c < 0.0 or c >= MAP_COLS or r < 0.0 or r >= MAP_ROWS:
		return {c = c, r = r, token = "#"}
	return {c = c, r = r, token = S6_MAP[r][c]}


static func open_token(token):
	return not token in SOLID_TOKENS


static func safe_token(token):
	return token == "A" or token == "S"


static func corner_cells(x, z, r):
	var d = maxf(0.0, r)
	return [map_cell_at(x - d, z - d), map_cell_at(x + d, z - d), map_cell_at(x - d, z + d), map_cell_at(x + d, z + d)]


static func touches_safe_area(x, z, radius = 0.0):
	if radius == null:
		radius = 0.0
	return safe_token(map_cell_at(x, z).get("token")) or corner_cells(x, z, radius).any(func(m): return safe_token(m.get("token")))


static func stage6_walk(x = null, z = null, radius = 0.0):
	if radius == null:
		radius = 0.0
	return corner_cells(x, z, radius).all(func(m): return open_token(m.get("token")))


static func robot_walk(x = null, z = null, radius = 0.0):
	if radius == null:
		radius = 0.0
	return corner_cells(x, z, radius).all(func(m): return open_token(m.get("token")) and not safe_token(m.get("token")))


static func add_blocker(x, z, hx, hz, top = WALL_H, standable = false):
	if top == null:
		top = WALL_H
	var b = {
		x = x, z = z, hx = hx, hz = hz, axx = 1.0, axz = 0.0, azx = 0.0, azz = 1.0, rad = Kit.hypot(hx, hz),
		top = top, standable = standable,
	}
	blockers.append(b)
	return b


static func blocked_at(x, z, radius = 3.5):
	for b in Coll.near_at(blockers, x, z, radius):
		if absf(x - b.x) <= b.get("hx") + radius and absf(z - b.z) <= b.get("hz") + radius:
			return true
	return false


static func resolve(pos = null, radius = null, feet_y = 0.0):
	if feet_y == null:
		feet_y = 0.0
	Coll.resolve_blockers(pos, radius, feet_y, blockers)
	Doors.resolve_doors(doors, pos, radius)


static func ground_height(x, z, feet_y):
	return Coll.blockers_ground_height(x, z, feet_y, blockers)


static func stage6_seg_hits_wall(x0, z0, x1, z1):
	var dist = Kit.hypot(x1 - x0, z1 - z0)
	var steps = maxf(1.0, ceilf(dist / (CELL * 0.3)))
	for i in range(1, Kit.count(steps, true)):
		var k = i / steps
		if map_cell_at(x0 + (x1 - x0) * k, z0 + (z1 - z0) * k).get("token") in SOLID_TOKENS:
			return true
	return false


static func door_blocks_shot(x0, z0, x1, z1):
	return Doors.door_blocks_shot(doors, x0, z0, x1, z1, 0.0)


static func door_clamp_shot(b):
	return Doors.door_clamp_shot(doors, b)


static func door_of(kind):
	return Kit.find(doors, func(d): return d.get("kind") == kind)


static func box(parent, mat, sx, sy, sz, x, y, z, shadow = true):
	var m = Msh.new(Geo.box(sx, sy, sz), mat)
	m.position = Vector3(x, y, z)
	m.cast_shadow = Kit.truthy(shadow)
	m.receive_shadow = Kit.truthy(shadow)
	parent.add(m)
	return m


static func cylinder(parent, mat, rt, rb, h, seg, x, y, z, rx = 0.0, ry = 0.0, rz = 0.0):
	var m = Msh.new(Geo.cylinder(rt, rb, h, seg), mat)
	m.position = Vector3(x, y, z)
	m.rotation = Vector3(rx, ry, rz)
	m.cast_shadow = true
	m.receive_shadow = true
	parent.add(m)
	return m


static func marker_at(p, color, ri = 6.5, ro = 8.5):
	var m = Msh.new(Geo.ring(ri, ro, 24.0), Mtl.basic({color = color, transparent = true, opacity = 0.42, side = Mtl.DOUBLE_SIDE, toneMapped = false}))
	m.rotation.x = -PI / 2.0
	m.position = Vector3(p.x, 0.18, p.z)
	m.visible = false
	world_root.add(m)
	return m


static func record_prop(kind, p, hx = 0.0, hz = 0.0, top = 0.0, solid = false):
	prop_records.append({kind = kind, x = p.x, z = p.z, hx = hx, hz = hz, top = top, solid = solid})
	if solid:
		add_blocker(p.x, p.z, hx, hz, top)
	if prop_capture != null and prop_capture.size():
		var g = Grp.new()
		for m in prop_capture:
			g.add(m)
		Occlusion.weld_occluder(S6_OCC, world_root, g, {x = p.x, z = p.z, radius = (hx + hz) / 2.0 + 2.0, top = top})
		prop_capture.clear()


static func add_door(m, spec):
	var rig = Doors.build_split_door(world_root, m.get("body"), spec.x, (WALL_H - 2.0) / 2.0, spec.z, spec.get("sx"), WALL_H - 2.0, spec.get("sz"))
	var lamp_mat = Mtl.basic({color = Doors.DOOR_LOCKED_COLOR, toneMapped = false})
	var lamps = Doors.build_door_side_lights(world_root, spec.x, spec.z, spec.get("sx"), spec.get("sz"), CELL, WALL_H, lamp_mat)
	var d = {
		kind = spec.get("kind"), panel = rig.get("panel"), rig = rig, leaves = rig.get("leaves"),
		lamps = lamps, open = 0.0, target = 0.0, cx = spec.x, cz = spec.z, ew = not rig.get("horizontal"),
		hx = spec.get("sx") / 2.0, hz = spec.get("sz") / 2.0, cell = CELL, linger = 0.0,
		locked = not spec.get("kind") in AUTO_DOORS,
		blocker = {
			x = spec.x, z = spec.z, hx = spec.get("sx") / 2.0, hz = spec.get("sz") / 2.0, axx = 1.0, axz = 0.0,
			azx = 0.0, azz = 1.0, rad = Kit.hypot(spec.get("sx"), spec.get("sz")) / 2.0, top = WALL_H,
			standable = false,
		},
	}
	doors.append(d)
	return d


static func build_rack(m, spec):
	var g = Grp.new()
	g.position = Vector3(spec.x, 0.0, spec.z)
	var w = CELL - 2.0
	var len_ = CELL * 3.0 - 3.0
	box(g, m.get("ink"), w, 1.4, len_, 0.0, 0.7, 0.0)
	for y in [5.5, 11.5, 17.5]:
		box(g, m.get("steel"), w, 0.9, len_, 0.0, y, 0.0)
		box(g, m.get("white"), w - 2.5, 0.55, 0.65, 0.0, y + 0.8, -len_ / 2.0 - 0.1)
		rack_detail_count += 1.0
		var i = -1.0
		while i <= 1.0:
			box(g, m.get("body") if fmod(i, 2.0) else m.get("panel"), w - 4.0, 3.6, 9.0, 0.0, y + 2.6, i * 13.5)
			i += 1.0
	for dz in [-len_ / 2.0 + 1.0, len_ / 2.0 - 1.0]:
		for dx in [-w / 2.0 + 1.0, w / 2.0 - 1.0]:
			box(g, m.get("steel"), 1.6, 21.0, 1.6, dx, 10.5, dz)
	for dz in [-len_ / 2.0 + 0.7, len_ / 2.0 - 0.7]:
		var a = box(g, m.get("steel"), w * 0.9, 0.7, 0.7, 0.0, 10.5, dz)
		var b = box(g, m.get("steel"), w * 0.9, 0.7, 0.7, 0.0, 10.5, dz)
		a.rotation.z = 0.55
		b.rotation.z = -0.55
		rack_detail_count += 2.0
	var tag = box(g, m.get("amber"), 0.7, 3.0, 7.0, -w / 2.0 - 0.5, 15.0, 0.0, false)
	world_root.add(g)
	Occlusion.register_occluder(S6_OCC, g, {x = spec.x, z = spec.z, radius = (w + len_) / 4.0 + 2.0, top = 21.0})
	record_prop("key-rack", spec, w / 2.0, len_ / 2.0, 21.0, true)
	rack_visuals.append({id = spec.get("id"), group = g, tag = tag})
	rack_markers.append(marker_at(spec.get("stand"), Palette.PAL.tech))


static func build_generator(m, spec):
	var g = Grp.new()
	g.position = Vector3(spec.x, 0.0, spec.z)
	var s = CELL * 3.0 - 4.0
	box(g, m.get("ink"), s, 3.0, s, 0.0, 1.5, 0.0)
	box(g, m.get("body"), s - 5.0, 11.0, s - 5.0, 0.0, 8.0, 0.0)
	var rotor = Grp.new()
	rotor.position = Vector3(0.0, 19.0, 0.0)
	g.add(rotor)
	cylinder(rotor, m.get("steel"), 4.5, 4.5, s - 12.0, 14.0, 0.0, 0.0, 0.0, 0.0, 0.0, PI / 2.0)
	for i in 6:
		var a = i * PI / 3.0
		var coil = box(rotor, m.get("white") if fmod(i, 2.0) else m.get("hazard"), s - 14.0, 1.3, 2.0, 0.0, cos(a) * 6.5, sin(a) * 6.5)
		coil.rotation.x = a
	for dx in [-s / 2.0 + 3.0, s / 2.0 - 3.0]:
		box(g, m.get("steel"), 2.2, 26.0, 2.2, dx, 13.0, -s / 2.0 + 3.0)
		box(g, m.get("steel"), 2.2, 26.0, 2.2, dx, 13.0, s / 2.0 - 3.0)
	var strip = box(g, m.get("hazard"), s - 8.0, 1.3, 1.0, 0.0, 14.5, s / 2.0 - 2.6, false)
	box(g, m.get("ink"), 11.0, 6.0, 5.0, 0.0, 3.5, s / 2.0 + 1.5)
	var screen = box(g, m.get("screen"), 8.0, 4.2, 0.7, 0.0, 7.0, s / 2.0 + 4.2, false)
	world_root.add(g)
	Occlusion.register_occluder(S6_OCC, g, {x = spec.x, z = spec.z, radius = s / 2.0 + 2.0, top = 26.0})
	record_prop("generator", spec, s / 2.0, s / 2.0, 26.0, true)
	generator_visuals.append({id = spec.get("id"), group = g, rotor = rotor, strip = strip, screen = screen})
	repair_markers.append(marker_at(spec.get("stand"), Palette.PAL.amber))


static func build_supply_room_props(m, add):
	for _e1 in [[8.0, 37.0], [16.0, 37.0], [24.0, 37.0], [8.0, 40.0], [16.0, 40.0], [24.0, 40.0]]:
		var c = _e1[0]
		var r = _e1[1]
		var p = cell_pos(c, r)
		var sx = CELL * 2.4
		add.call(sx, 1.4, 8.0, p.x, 1.1, p.z, m.get("ink"))
		for x in [-sx / 2.0 + 1.5, sx / 2.0 - 1.5]:
			for z in [-3.0, 3.0]:
				add.call(1.4, 13.0, 1.4, p.x + x, 6.5, p.z + z, m.get("steel"))
		for y in [3.2, 7.2, 11.2]:
			add.call(sx, 1.0, 8.0, p.x, y, p.z, m.get("body"))
			add.call(sx - 2.0, 0.65, 0.7, p.x, y + 0.8, p.z - 4.1, m.get("hazard"))
		var i = -2.0
		while i <= 2.0:
			add.call(5.0, 2.6 + absf(fmod(i, 2.0)), 5.5, p.x + i * 5.6, 5.0, p.z, m.get("panel") if fmod(i, 2.0) else m.get("ink"))
			i += 1.0
		record_prop("supply-shelf", p, CELL * 1.2, 3.5, 13.5, true)
	var sp = cell_pos(14.0, 39.0)
	add.call(CELL * 3.0, 0.5, CELL * 1.4, sp.x, 0.32, sp.z, m.get("tech"))


static func build_hall_props(m, add):
	for r in [7.0, 17.0, 27.0]:
		for c in [5.0, 15.0, 25.0, 35.0]:
			if S6_MAP[r][c] != "#":
				continue
			var p = cell_pos(c, r)
			add.call(CELL * 3.0 + 1.0, 1.6, CELL * 3.0 + 1.0, p.x, 3.4, p.z, m.get("hazard"))
			add.call(CELL * 3.0 + 1.0, 1.2, CELL * 3.0 + 1.0, p.x, WALL_H - 3.2, p.z, m.get("steel"))
	for _e1 in [[9.0, 21.0, 0.0], [29.0, 12.0, 0.0], [19.0, 30.0, 1.0], [37.0, 24.0, 1.0]]:
		var c = _e1[0]
		var r = _e1[1]
		var rot = _e1[2]
		var p = cell_pos(c, r)
		var sx = 10.0 if rot else CELL * 2.6
		var sz = CELL * 2.6 if rot else 10.0
		add.call(sx, 1.6, sz, p.x, 5.2, p.z, m.get("body"))
		add.call(sx - 3.0, 1.0, sz - 3.0, p.x, 5.2, p.z, m.get("tech"))
		for x in [-sx / 2.0 + 2.0, sx / 2.0 - 2.0]:
			for z in [-sz / 2.0 + 2.0, sz / 2.0 - 2.0]:
				add.call(1.6, 5.0, 1.6, p.x + x, 2.5, p.z + z, m.get("steel"))
		var long_x = sx >= sz
		for d in [-0.28, 0.28]:
			add.call(1.0 if long_x else sx - 2.0, 3.5, sz - 2.0 if long_x else 1.0, p.x + (sx * d if long_x else 0.0), 8.0, p.z + (0.0 if long_x else sz * d), m.get("hazard"))
		add.call(sx - 4.0 if long_x else 1.2, 0.9, 1.2 if long_x else sz - 4.0, p.x, 9.8, p.z, m.get("white"))
		record_prop("inspection-bench", p, sx / 2.0, sz / 2.0, 10.2, true)


static func build_grid_hall_props(m, add):
	for c in [31.0, 47.0]:
		var p = cell_pos(c, 39.0)
		add.call(6.0, 1.6, CELL * 7.0, p.x, 19.0, p.z, m.get("ink"))
		add.call(4.0, 0.9, CELL * 7.0, p.x, 17.2, p.z, m.get("tech"))
		var z = -CELL * 3.0
		while z <= CELL * 3.0:
			add.call(8.0, 1.0, 1.5, p.x, 18.1, p.z + z, m.get("steel"))
			z += CELL
	for _e1 in [[31.0, 37.0], [47.0, 46.0]]:
		var c = _e1[0]
		var r = _e1[1]
		var p = cell_pos(c, r)
		add.call(9.0, 15.0, CELL * 1.6, p.x, 7.5, p.z, m.get("body"))
		add.call(0.8, 11.0, CELL * 1.2, p.x + 4.8, 8.5, p.z, m.get("screen"))
		add.call(10.5, 1.3, CELL * 1.7, p.x, 15.7, p.z, m.get("steel"))
		for z in [-7.0, -3.5, 0.0, 3.5, 7.0]:
			add.call(0.9, 8.0, 1.4, p.x - 4.9, 8.0, p.z + z, m.get("hazard") if z == 0.0 else m.get("ink"))
		record_prop("distribution-panel", p, 4.5, CELL * 0.8, 16.4, true)


static func build_machines():
	for spec in MACHINE_POINTS:
		var rig = SpawnRig.build_spawn_machine_mesh(MACHINE_SIZE, 20.0, MACHINE_SIZE)
		rig.group.position = Vector3(spec.x, 0.0, spec.z)
		world_root.add(rig.get("group"))
		var half = MACHINE_SIZE / 2.0
		Occlusion.register_occluder(S6_OCC, rig.get("group"), {x = spec.x, z = spec.z, radius = half + 2.0, top = 26.0})
		record_prop("spawn-machine", spec, half, half, 20.0, true)
		machines.append({
			id = spec.get("id"), group = rig.get("group"), rig = rig, x = spec.x, z = spec.z,
			hatch = {x = spec.get("hatch").x, z = spec.get("hatch").z}, hp = 0.0, alive = true, active = false,
			hitT = 0.0,
		})


static func build_sparks(m):
	for i in 16:
		var m2 = Msh.new(Geo.box(0.7, 0.7, 2.4), m.get("spark"))
		m2.visible = false
		world_root.add(m2)
		spark_pool.append(m2)


static func build_world():
	Tex.ground_mode("s6", "indoor")
	world_root = Grp.new()
	world_root.name = "stage6-arrival"
	var m = {
		"concrete": Mtl.lambert({color = Palette.PAL.concrete}),
		"floor": Mtl.lambert({color = Palette.PAL.panel}), "deck": Mtl.lambert({color = Palette.PAL.ink}),
		"body": Mtl.lambert({color = Palette.PAL.gunmetal}),
		"panel": Mtl.lambert({color = Palette.PAL.panel}), "steel": Mtl.lambert({color = Palette.PAL.steel}),
		"ink": Mtl.lambert({color = Palette.PAL.ink}), "white": Mtl.lambert({color = Palette.PAL.white}),
		"hazard": Mtl.lambert({color = Palette.PAL.hazard}),
		"tech": Mtl.lambert({color = Palette.PAL.techDim, emissive = Palette.PAL.tech, emissiveIntensity = Palette.EMISSIVE_MAX * 0.55}),
		"amber": Mtl.lambert({
			color = Palette.PAL.amberDim, emissive = Palette.PAL.amber,
			emissiveIntensity = Palette.EMISSIVE_MAX * 0.48,
		}),
		"screen": Mtl.lambert({color = Palette.PAL.screenBg, emissive = Palette.PAL.techDim, emissiveIntensity = 0.28}),
		"spark": Mtl.basic({color = Palette.PAL.amber, toneMapped = false}),
	}
	var static_props = []
	var add = func(sx, sy, sz, x, y, z, mat = m.get("concrete")):
		if mat == null:
			mat = m.get("concrete")
		var m2 = Msh.new(Geo.box(sx, sy, sz), mat)
		m2.position = Vector3(x, y, z)
		m2.cast_shadow = true
		m2.receive_shadow = true
		Kit.or_(prop_capture, static_props).append(m2)
		return m2
	add.call(MAP_COLS * CELL, 1.5, MAP_ROWS * CELL, OX, -0.75, OZ, m.get("concrete"))
	var add_floor = func(c0, r0, c1, r1, mat):
		var a = cell_pos(c0, r0)
		var b = cell_pos(c1, r1)
		add.call((c1 - c0 + 1.0) * CELL, 0.45, (r1 - r0 + 1.0) * CELL, (a.x + b.x) / 2.0, 0.05, (a.z + b.z) / 2.0, mat)
	add_floor.call(1.0, 1.0, 48.0, 34.0, m.get("floor"))
	add_floor.call(1.0, 36.0, 28.0, 42.0, m.get("deck"))
	add_floor.call(30.0, 36.0, 48.0, 48.0, m.get("deck"))
	add_floor.call(1.0, 44.0, 28.0, 49.0, m.get("panel"))
	wall_detail_count = 0.0
	furniture_mesh_count = 0.0
	rack_detail_count = 0.0
	var is_wall = func(c = null, r = null): return c < 0.0 or c >= MAP_COLS or r < 0.0 or r >= MAP_ROWS or S6_MAP[r][c] == "#"
	var s6_wall_cells = []
	for r in Kit.count(MAP_ROWS):
		for c in Kit.count(MAP_COLS):
			var t = S6_MAP[r][c]
			if t != "#":
				continue
			var p = cell_pos(c, r)
			s6_wall_cells.append({c = c, r = r, x = p.x, z = p.z})
			add_blocker(p.x, p.z, CELL / 2.0, CELL / 2.0, WALL_H)
	s6_walls = WallFade.build_fadeable_walls({
		key = S6_OCC, parent = world_root, cells = s6_wall_cells, cell = CELL, wallH = WALL_H,
		bodyMat = m.get("body"),
		detail = {
			isWall = is_wall, panel = m.get("panel"), steel = m.get("steel"), ink = m.get("ink"),
			accent = m.get("hazard"), accentEvery = 13.0,
		},
	})
	wall_detail_count = s6_walls.get("details")
	var furniture_add = func(a = null, b = null, c = null, d = null, e = null, f = null, g = null, h = null, i = null):
		furniture_mesh_count += 1.0
		return add.call(a, b, c, d, e, f, g)
	prop_capture = []
	build_supply_room_props(m, furniture_add)
	build_hall_props(m, furniture_add)
	build_grid_hall_props(m, furniture_add)
	for m2 in prop_capture:
		static_props.append(m2)
	prop_capture = null
	static_batch = Batch.add_merged_static(world_root, static_props)
	for spec in RACK_POINTS:
		build_rack(m, spec)
	for spec in GENERATOR_POINTS:
		build_generator(m, spec)
	build_machines()
	for spec in DOOR_LAYOUT:
		add_door(m, spec)
	finish_marker = marker_at(S6_FINISH, Palette.PAL.tech, 9.0, 12.0)
	build_sparks(m)
	cityscape = Cityscape.build_campaign_cityscape(OX, OZ, MAP_COLS * CELL / 2.0, MAP_ROWS * CELL / 2.0, {parent = world_root, groundY = CITY_GROUND_Y})
	var lamp_cells = [
		[20.0, 3.0], [8.0, 13.0], [32.0, 13.0], [8.0, 26.0], [32.0, 26.0], [20.0, 33.0], [45.0, 9.0],
		[45.0, 27.0], [14.0, 39.0], [39.0, 42.0],
	]
	for _e1 in lamp_cells:
		var c = _e1[0]
		var r = _e1[1]
		var p = cell_pos(c, r)
		var l = Lamp.new(Palette.PAL.amber if r >= 36.0 else Palette.PAL.tech, 0.46, 150.0)
		l.position = Vector3(p.x, 24.0, p.z)
		world_root.add(l)
		Lighting.register_stage_light("campaign-6", l)
		stage_lights.append(l)
		var bulb = Msh.new(Geo.sphere(1.1, 8.0, 6.0), Mtl.basic({color = Palette.PAL.amber if r >= 36.0 else Palette.PAL.tech, toneMapped = false}))
		bulb.position = l.position
		world_root.add(bulb)
	nav_grid = Nav.make_nav_grid(MAP_X0, MAP_Z0, CELL, MAP_COLS, MAP_ROWS, func(x = null, z = null): return robot_walk(x, z, 4.0) and not blocked_at(x, z, 3.5))


static func ensure_world(parent):
	if built:
		return world_root
	built = true
	build_world()
	if parent:
		parent.add(world_root)
	WorldReg.register_campaign_world_root({
		key = "campaign-6", root = world_root, lightsKey = "campaign-6",
		bounds = {
			x0 = MAP_X0 - 1500.0, x1 = MAP_X0 + MAP_COLS * CELL + 1500.0, z0 = MAP_Z0 - 1500.0,
			z1 = MAP_Z0 + MAP_ROWS * CELL + 1500.0,
		},
		warmupViews = [{x = OX, y = 0.0, z = OZ}],
	})
	return world_root


static func update_doors(dt):
	for d in doors:
		Doors.update_door_motion(d, dt, d.get("target"))
		Doors.set_door_side_light_state(d.get("lamps"), not d.get("locked"))


static func update_auto_doors(dt = 0.0):
	if dt == null:
		dt = 0.0
	for d in doors:
		var auto = d.get("kind") in AUTO_DOORS or d.get("kind") in KEYED_AUTO_DOORS and not d.get("locked")
		if not auto:
			continue
		d.target = Doors.door_proximity_target(d, dt, Rig.camera.position.x, Rig.camera.position.z, CELL)


static func set_generator_online(id, on):
	var g = Kit.find(generator_visuals, func(v): return Kit.same(v.get("id"), id))
	if not g:
		return
	g.strip.material = Kit.clone(g.get("strip").get("material"))
	g.strip.material.color = Kit.hex(Palette.PAL.tech if on else Palette.PAL.hazard)
	g.screen.material = Kit.clone(g.get("screen").get("material"))
	g.screen.material.emissive = Kit.hex(Palette.PAL.tech if on else Palette.PAL.techDim)
	g.screen.material.emissiveIntensity = 0.5 if on else 0.28


static func update_machinery(dt, online):
	for g in generator_visuals:
		g.rotor.rotation.x += dt * (2.4 if online and Kit.at(online, g.get("id")) else 0.14)


static func arm_machines(on):
	for m in machines:
		if m.get("alive"):
			m.active = not (not on)


static func kill_machine(id):
	var m = Kit.find(machines, func(x): return Kit.same(x.get("id"), id))
	if not m or not m.get("alive"):
		return
	m.alive = false
	m.active = false
	m.hitT = 0.0
	SpawnRig.wreck_spawn_machine(m.get("rig"))


static func update_machine_visual(dt):
	for m in machines:
		if m.get("alive"):
			SpawnRig.update_spawn_machine(m.get("rig"), dt, m.get("active"), m.get("hitT"))


static func set_markers(state):
	for i in rack_markers.size():
		rack_markers[i].visible = not (not (Kit.truthy(state.get("racks")) and Kit.at(state.get("racks"), i)))
	for i in repair_markers.size():
		repair_markers[i].visible = not (not (Kit.truthy(state.get("repairs")) and Kit.at(state.get("repairs"), i)))
	if finish_marker:
		finish_marker.visible = not (not Kit.truthy(state.get("finish")))


static func pulse_markers(dt, t):
	var list = rack_markers + repair_markers + [finish_marker]
	for i in list.size():
		var m = list[i]
		if Kit.g(m, "visible"):
			m.material.opacity = 0.28 + 0.22 * (0.5 + 0.5 * sin(t * 4.0 + i))
			m.rotation.z += dt * 0.8


static func activate_sparks(center, sec = 2.5):
	spark_t = maxf(spark_t, sec)
	for i in spark_pool.size():
		var s = spark_pool[i]
		var a = float(i) / spark_pool.size() * PI * 2.0
		s.position = Vector3(center.x + sin(a) * Mth.rand(2.0, 11.0), Mth.rand(4.0, 19.0), center.z + cos(a) * Mth.rand(2.0, 11.0))
		s.rotation.y = a
		s.user_data.vx = sin(a) * Mth.rand(3.0, 10.0)
		s.user_data.vy = Mth.rand(6.0, 15.0)
		s.user_data.vz = cos(a) * Mth.rand(3.0, 10.0)
		s.visible = true


static func update_sparks(dt):
	if spark_t <= 0.0:
		for s in spark_pool:
			s.visible = false
		return
	spark_t = maxf(0.0, spark_t - dt)
	for s in spark_pool:
		s.position.x += Kit.or_(s.user_data.get("vx"), 0.0) * dt
		s.position.y += Kit.or_(s.user_data.get("vy"), 0.0) * dt
		s.position.z += Kit.or_(s.user_data.get("vz"), 0.0) * dt
		s.user_data.vy = Kit.or_(s.user_data.get("vy"), 0.0) - dt * 30.0
		s.rotation.x += dt * 8.0
		if s.position.y < 0.3:
			s.visible = false


static func set_rack_searched(id, has_key):
	var v = Kit.find(rack_visuals, func(x): return Kit.same(x.get("id"), id))
	if not v:
		return
	v.tag.material = Kit.clone(v.get("tag").get("material"))
	v.tag.material.color = Kit.hex(Palette.PAL.tech if has_key else Palette.PAL.steel)
	v.tag.material.emissive = Kit.hex(Palette.PAL.tech if has_key else Palette.PAL.steel)
	v.tag.material.emissiveIntensity = Palette.EMISSIVE_MAX * 0.6 if has_key else 0.1


static func update_arrival_occluders(dt):
	Occlusion.update_stage_occluders(S6_OCC, dt)


static func reset_world_visuals():
	Occlusion.reset_stage_occluders(S6_OCC)
	for d in doors:
		d.open = 0.0
		d.target = 0.0
		d.linger = 0.0
		d.locked = not d.get("kind") in AUTO_DOORS
		Doors.update_door_motion(d, 0.0, 0.0)
		Doors.set_door_side_light_state(d.get("lamps"), not d.get("locked"))
	for v in rack_visuals:
		set_rack_searched(v.get("id"), false)
	for g in generator_visuals:
		set_generator_online(g.get("id"), false)
	for m in machines:
		m.alive = true
		m.active = false
		m.hp = SpawnRig.spawn_machine_hp()
		m.hitT = 0.0
		SpawnRig.reset_spawn_machine(m.get("rig"), false)
	set_markers({})
	spark_t = 0.0
	for s in spark_pool:
		s.visible = false
	for l in stage_lights:
		l.color = Kit.hex(Palette.PAL.tech)
		l.intensity = 0.46


static func doors_extra():
	return Nav.door_extra("s6", doors)
