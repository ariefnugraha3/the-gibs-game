extends RefCounted

# port dari src/scenes/campaign/stages/stage12/world.js

const Batch = preload("res://src/game/engine/batch.gd")
const Coll = preload("res://src/game/engine/coll.gd")
const Doors = preload("res://src/game/rules/scenes/campaign/utility/doors.gd")
const Geo = preload("res://src/game/engine/geo.gd")
const Grp = preload("res://src/game/engine/grp.gd")
const Inst = preload("res://src/game/engine/inst.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Msh = preload("res://src/game/engine/msh.gd")
const Mth = preload("res://src/game/rules/core/mth.gd")
const Mtl = preload("res://src/game/engine/mtl.gd")
const Occlusion = preload("res://src/game/engine/occlusion.gd")
const Palette = preload("res://src/game/engine/palette_.gd")
const Rig = preload("res://src/game/engine/rig.gd")
const Stage12Transport = preload("res://src/game/rules/scenes/campaign/stages/stage12/stage12_transport.gd")
const SurvivalWorld = preload("res://src/game/rules/scenes/survival/survival_world.gd")
const Tex = preload("res://src/game/engine/tex.gd")
const WorldReg = preload("res://src/game/engine/world_reg.gd")

const STAGE12_LIGHTS_KEY := "campaign-12"
const MONAS_PARK_KEY := "monas-park"
const S12_ORIGIN := {x = 0.0, z = 0.0}
const S12_START := {x = -1360.0, z = 0.0}
const S12_BOUNDS := {x0 = -1600.0, x1 = 1800.0, z0 = -1800.0, z1 = 1800.0}
const BOSS_MARGIN := 52.0
const BOSS_MONAS_CLEAR := 34.0
const S12_CHARGE_LANES := [
	{x0 = -150.0, z0 = -155.0, x1 = 150.0, z1 = -155.0},
	{x0 = 150.0, z0 = 155.0, x1 = -150.0, z1 = 155.0},
	{x0 = -150.0, z0 = -195.0, x1 = -150.0, z1 = 195.0},
	{x0 = 150.0, z0 = 195.0, x1 = 150.0, z1 = -195.0},
]
const STAGE12_ROOT_KEYS := [STAGE12_LIGHTS_KEY, MONAS_PARK_KEY]

static var S12_MONAS = null
static var S12_GATE = null
static var S12_ARENA_ENTRY = null
static var S12_BOSS_CENTER = null
static var S12_ARENA_BOUNDS = null
static var S12_BOSS_BOUNDS = null
static var S12_BOSS_AVOID = null
static var S12_HARDLINE_STATIONS = null
static var AVENUE = null
static var PARK_RECT = null
static var PLAY_RECTS = null
static var SHOULDER = null
static var RING_OUT = null
static var RING_ZOUT = null
static var ROAD_RECTS = null
static var built = null
static var root = null
static var park_root = null
static var transport = null
static var static_batch = null
static var sunrise = null
static var blockers = null
static var shot_walls = null
static var occluder_count = null
static var semantic = null
static var raw_meshes = null
static var inert_robot_count = null
static var inert_vehicle_count = null
static var road_tree_count = null
static var prop_detail_count = null
static var rejected_on_road = null
static var gate_rig = null
static var gate_lamps = null
static var gate_leaf_blockers = null
static var gate_door = null
static var gate_sealed = null
static var T_AIR = null
static var T_LAND = null


static func _boot():
	S12_MONAS = {x = 0.0, z = 0.0, radius = SurvivalWorld.MONAS_HALF}
	S12_GATE = {
		x = SurvivalWorld.PARK_GATE.x, z = SurvivalWorld.PARK_GATE.z,
		halfSpan = SurvivalWorld.PARK_GATE.get("halfSpan"), height = 20.0, thickness = 8.0,
		leafX = SurvivalWorld.PARK_GATE.x - 7.0,
	}
	S12_ARENA_ENTRY = {x = S12_GATE.x - 62.0, z = 0.0}
	S12_BOSS_CENTER = {x = SurvivalWorld.PARK_VAULT.x, z = SurvivalWorld.PARK_VAULT.z}
	S12_ARENA_BOUNDS = {
		x0 = -SurvivalWorld.PARK.get("hx"), x1 = SurvivalWorld.PARK.get("hx"),
		z0 = -SurvivalWorld.PARK.get("hz"), z1 = SurvivalWorld.PARK.get("hz"), groundY = 0.0,
	}
	S12_BOSS_BOUNDS = {
		x0 = -(SurvivalWorld.PARK.get("hx") - BOSS_MARGIN), x1 = SurvivalWorld.PARK.get("hx") - BOSS_MARGIN,
		z0 = -(SurvivalWorld.PARK.get("hz") - BOSS_MARGIN), z1 = SurvivalWorld.PARK.get("hz") - BOSS_MARGIN,
	}
	S12_BOSS_AVOID = {x = 0.0, z = 0.0, radius = SurvivalWorld.MONAS_HALF * sqrt(2.0) + BOSS_MONAS_CLEAR}
	S12_HARDLINE_STATIONS = SurvivalWorld.PARK_HARDLINE_PADS.map(func(p): return {x = p.x, z = p.z, index = p.get("index")})
	AVENUE = {x0 = -1500.0, x1 = S12_GATE.x + 34.0, z0 = -102.0, z1 = 102.0}
	PARK_RECT = {
		x0 = -SurvivalWorld.PARK.get("hx"), x1 = SurvivalWorld.PARK.get("hx"),
		z0 = -SurvivalWorld.PARK.get("hz"), z1 = SurvivalWorld.PARK.get("hz"),
	}
	PLAY_RECTS = [AVENUE, PARK_RECT]
	SHOULDER = {x0 = AVENUE.get("x0") - 40.0, x1 = AVENUE.get("x1"), z0 = -150.0, z1 = 150.0}
	RING_OUT = SurvivalWorld.PARK.get("hx") + SurvivalWorld.ROAD_W
	RING_ZOUT = SurvivalWorld.PARK.get("hz") + SurvivalWorld.ROAD_W
	ROAD_RECTS = [SHOULDER, {x0 = -RING_OUT, x1 = RING_OUT, z0 = -RING_ZOUT, z1 = RING_ZOUT}]
	built = false
	root = null
	park_root = null
	transport = null
	static_batch = []
	sunrise = 0.0
	blockers = []
	shot_walls = []
	occluder_count = 0.0
	semantic = {}
	raw_meshes = 0.0
	inert_robot_count = 0.0
	inert_vehicle_count = 0.0
	road_tree_count = 0.0
	prop_detail_count = 0.0
	rejected_on_road = 0.0
	gate_rig = null
	gate_lamps = []
	gate_leaf_blockers = []
	gate_door = {
		open = 0.0, target = 0.0, linger = 0.0, rig = null, cx = S12_GATE.get("leafX"), cz = S12_GATE.z,
		ew = true, hx = S12_GATE.get("thickness") / 2.0, hz = S12_GATE.get("halfSpan"),
	}
	gate_sealed = false
	T_AIR = {x = S12_START.x - 160.0, y = 95.0, z = -120.0}
	T_LAND = {x = S12_START.x - 76.0, z = -8.0}


static func rect_hit(r, x, z, hw, hd, margin):
	return x + hw + margin > r.get("x0", NAN) and x - hw - margin < r.get("x1", NAN) and z + hd + margin > r.get("z0", NAN) and z - hd - margin < r.get("z1", NAN)


static func box_on_playfield(x, z, hw, hd, margin = 0.0):
	if margin == null:
		margin = 0.0
	return PLAY_RECTS.any(func(r): return rect_hit(r, x, z, hw, hd, margin))


static func box_on_pavement(x, z, hw, hd, margin = 0.0):
	return box_on_playfield(x, z, hw, hd, margin) or ROAD_RECTS.any(func(r): return rect_hit(r, x, z, hw, hd, margin))


static func tag(name_, n = 1.0):
	semantic[name_] = Kit.or_(semantic.get(Kit.nk(name_)), 0.0) + n


static func material_set():
	return {
		asphalt = Mtl.lambert({color = Palette.PAL.rubber}),
		roadEdge = Mtl.lambert({color = Palette.PAL.ink}),
		concrete = Mtl.lambert({color = Palette.PAL.concrete}),
		pale = Mtl.lambert({color = Palette.PAL.panel}), white = Mtl.lambert({color = Palette.PAL.white}),
		steel = Mtl.lambert({color = Palette.PAL.steel}),
		gunmetal = Mtl.lambert({color = Palette.PAL.gunmetal}),
		dark = Mtl.lambert({color = Palette.PAL.ink}), leaf = Mtl.lambert({color = Palette.PAL.leaf}),
		wood = Mtl.lambert({color = Palette.PAL.wood}),
		glass = Mtl.lambert({
			color = Palette.PAL.screenBg, emissive = Palette.PAL.techDim,
			emissiveIntensity = Palette.EMISSIVE_MAX * 0.12,
		}),
		hazard = Mtl.lambert({color = Palette.PAL.hazard}),
		dawn = Mtl.basic({color = Palette.PAL.amberDim, transparent = true, opacity = 0.0, depthWrite = false, toneMapped = false}),
	}


static func add_mesh(parent, geo, mat, x, y, z, rx = 0.0, ry = 0.0, rz = 0.0):
	if rx == null:
		rx = 0.0
	if ry == null:
		ry = 0.0
	if rz == null:
		rz = 0.0
	var m = Msh.new(geo, mat)
	m.position = Vector3(x, y, z)
	m.rotation = Vector3(rx, ry, rz)
	m.cast_shadow = true
	m.receive_shadow = true
	parent.add(m)
	raw_meshes += 1.0
	return m


static func box(parent, mat, sx, sy, sz, x, y, z, rx = 0.0, ry = 0.0, rz = 0.0):
	if rz == null:
		rz = 0.0
	return add_mesh(parent, Geo.box(sx, sy, sz), mat, x, y, z, rx, ry, rz)


static func static_box(list, mat, sx, sy, sz, x, y, z, rx = 0.0, ry = 0.0, rz = 0.0):
	var m = Msh.new(Geo.box(sx, sy, sz), mat)
	m.position = Vector3(x, y, z)
	m.rotation = Vector3(rx, ry, rz)
	m.cast_shadow = true
	m.receive_shadow = true
	list.append(m)
	raw_meshes += 1.0
	return m


static func blocker(x, z, hx, hz, top, standable = false):
	var b = {
		x = x, z = z, hx = hx, hz = hz, axx = 1.0, axz = 0.0, azx = 0.0, azz = 1.0, rad = Kit.hypot(hx, hz),
		top = top, standable = standable,
	}
	blockers.append(b)
	return b


static func wall_blocker(x, z, hx, hz, top):
	var b = blocker(x, z, hx, hz, top)
	shot_walls.append(b)
	return b


static func seg_hits_box(x0, z0, x1, z1, b):
	var dx = x1 - x0
	var dz = z1 - z0
	var t0 = 0.0
	var t1 = 1.0
	var slabs = [[x0, dx, b.x - b.get("hx"), b.x + b.get("hx")], [z0, dz, b.z - b.get("hz"), b.z + b.get("hz")]]
	for _e1 in slabs:
		var p = _e1[0]
		var d = _e1[1]
		var lo = _e1[2]
		var hi = _e1[3]
		if absf(d) < 1.0e-9:
			if p < lo or p > hi:
				return false
			continue
		var a = float(lo - p) / d
		var c = float(hi - p) / d
		if a > c:
			var t = a
			a = c
			c = t
		t0 = maxf(t0, a)
		t1 = minf(t1, c)
		if t0 > t1:
			return false
	return true


static func build_avenue(m, props):
	var mid_x = (AVENUE.get("x0") + AVENUE.get("x1")) / 2.0
	var len_ = AVENUE.get("x1") - AVENUE.get("x0")
	static_box(props, m.get("asphalt"), len_, 0.8, 204.0, mid_x, -0.28, 0.0)
	static_box(props, m.get("concrete"), len_, 0.55, 12.0, mid_x, 0.1, 0.0)
	for z in [-78.0, -52.0, -26.0, 26.0, 52.0, 78.0]:
		var x = AVENUE.get("x0") + 24.0
		while x <= AVENUE.get("x1") - 24.0:
			static_box(props, m.get("white"), 15.0, 0.08, 0.8, x, 0.22, z)
			x += 32.0
	for z in [-108.0, 108.0]:
		static_box(props, m.get("roadEdge"), len_ + 20.0, 1.2, 12.0, mid_x, 0.0, z)
		static_box(props, m.get("asphalt"), len_ + 20.0, 0.6, 34.0, mid_x, -0.4, z + signf(z) * 22.0)
	tag("deployment-avenue")


static func build_gate(m, props):
	var g = S12_GATE
	var h = g.get("height")
	static_box(props, m.get("steel"), 6.0, 3.0, g.get("halfSpan") * 2.0 + 24.0, g.x, h + 5.0, g.z)
	gate_rig = Doors.build_split_door(root, m.get("gunmetal"), g.get("leafX"), h / 2.0, g.z, g.get("thickness"), h, g.get("halfSpan") * 2.0)
	gate_door.rig = gate_rig
	for leaf in gate_rig.get("leaves"):
		for i in 5:
			var bar = Msh.new(Geo.box(g.get("thickness") + 0.5, h - 5.0, 1.6), m.get("steel"))
			bar.position = Vector3(0.0, 0.0, (i - 2.0) * (g.get("halfSpan") / 2.9))
			leaf.add(bar)
			raw_meshes += 1.0
		var stripe = Msh.new(Geo.box(g.get("thickness") + 0.7, 2.6, g.get("halfSpan") * 0.86), m.get("hazard"))
		stripe.position.y = -h / 2.0 + 3.0
		leaf.add(stripe)
		raw_meshes += 1.0
	gate_lamps = []
	for sign_ in [-1.0, 1.0]:
		var mat = Mtl.basic({color = Palette.PAL.hazard, toneMapped = false})
		var lamp = add_mesh(root, Geo.box(1.6, 2.6, 1.6), mat, g.x - 7.0, h - 2.0, g.z + sign_ * (g.get("halfSpan") + 4.0))
		lamp.cast_shadow = false
		gate_lamps.append(lamp)
	for i in 2:
		gate_leaf_blockers.append(wall_blocker(g.get("leafX"), g.z, g.get("thickness") / 2.0, gate_rig.get("leafSpan") / 2.0, h))
	for sign_ in [-1.0, 1.0]:
		var outer = sign_ * SurvivalWorld.PARK.get("hz")
		var inner = sign_ * g.get("halfSpan")
		wall_blocker(g.x, (outer + inner) / 2.0, 1.2, absf(outer - inner) / 2.0, SurvivalWorld.FENCE_H)
	sync_gate_colliders()
	tag("monas-gate")


static func sync_gate_colliders():
	if gate_rig == null:
		return
	var off = Doors.split_door_leaf_offset(gate_rig, Doors.door_eased_open(gate_door.get("open")))
	for i in gate_leaf_blockers.size():
		gate_leaf_blockers[i].z = S12_GATE.z + (1.0 if i else -1.0) * off
		gate_leaf_blockers[i].x = S12_GATE.get("leafX")
	var shut = gate_door.get("open", NAN) < 0.02
	for lamp in gate_lamps:
		lamp.material.color = Kit.hex(Palette.PAL.hazard if shut else Palette.PAL.amber)


static func build_hardline_infrastructure(m, props):
	for s in S12_HARDLINE_STATIONS:
		static_box(props, m.get("dark"), 39.0, 3.0, 39.0, s.x, 1.5, s.z, 0.0, PI / 4.0)
		static_box(props, m.get("concrete"), 31.0, 2.0, 31.0, s.x, 3.5, s.z, 0.0, PI / 4.0)
		for i in 4:
			var a = i * PI / 2.0 + PI / 4.0
			static_box(props, m.get("steel"), 3.0, 7.0, 3.0, s.x + cos(a) * 15.0, 6.5, s.z + sin(a) * 15.0)
		tag("hardline-station")
		prop_detail_count += 6.0
	var vx = S12_BOSS_CENTER.x
	var vz = S12_BOSS_CENTER.z
	static_box(props, m.get("dark"), 82.0, 4.0, 68.0, vx, 1.7, vz)
	for i in 6:
		static_box(props, m.get("gunmetal") if fmod(i, 2.0) else m.get("concrete"), 70.0 - i * 7.0, 3.0, 58.0 - i * 6.0, vx, 3.5 + i * 2.6, vz)
		static_box(props, m.get("hazard"), 4.0, 3.3, 63.0 - i * 5.0, vx - 34.0 + i * 3.4, 4.0 + i * 2.6, vz)
	tag("legacy-vault")


static func vehicle(m, x, z, kind, yaw, damaged = false):
	var g = Grp.new()
	g.position = Vector3(x, 0.0, z)
	g.rotation.y = yaw
	var long = 36.0 if kind == "bus" else 31.0 if kind == "truck" else 22.0
	var wide = 11.0 if kind == "bus" else 10.0
	box(g, m.get("dark") if damaged else m.get("gunmetal"), long, 5.0, wide, 0.0, 5.0, 0.0)
	box(g, m.get("concrete") if kind == "bus" else m.get("pale"), long * 0.62, 5.5, wide * 0.86, -long * 0.06, 9.0, 0.0, 0.0, 0.0, 0.06 if damaged else 0.0)
	for side in [-1.0, 1.0]:
		for ax in [-long * 0.3, long * 0.28]:
			add_mesh(g, Geo.cylinder(2.4, 2.4, 1.6, 10.0), m.get("dark"), ax, 2.5, side * wide * 0.48, PI / 2.0)
	for side in [-1.0, 1.0]:
		box(g, m.get("glass"), long * 0.45, 2.4, 0.6, -long * 0.03, 9.8, side * (wide / 2.0 + 0.2))
	box(g, m.get("hazard"), 2.0, 1.1, wide + 0.4, -long / 2.0 - 0.2, 5.5, 0.0)
	var node = Batch.merge_object_in_place(g)
	root.add(node)
	Occlusion.register_occluder(STAGE12_LIGHTS_KEY, node, {x = x, z = z, radius = (long + wide) / 4.0, top = 12.5})
	occluder_count += 1.0
	inert_vehicle_count += 1.0
	prop_detail_count += 9.0


static func build_inert_vehicles(m):
	for i in 24:
		var side = 1.0 if fmod(i, 2.0) else -1.0
		var x = AVENUE.get("x0") + 40.0 + i * 34.0
		var z = side * (128.0 + fmod(i, 3.0) * 13.0)
		if box_on_playfield(x, z, 6.0, 19.0, 4.0):
			rejected_on_road += 1.0
			continue
		vehicle(m, x, z, "bus" if fmod(i, 7.0) == 0.0 else "truck" if fmod(i, 4.0) == 0.0 else "car", side * (PI / 2.0 + (fmod(i, 3.0) - 1.0) * 0.08), fmod(i, 6.0) == 0.0)
	tag("abandoned-vehicle", inert_vehicle_count)


static func build_road_trees(m):
	for i in 14:
		var side = 1.0 if fmod(i, 2.0) else -1.0
		var x = AVENUE.get("x0") + 60.0 + Kit.shr(i, 1.0) * 118.0
		var z = side * (248.0 + fmod(i, 3.0) * 15.0)
		if box_on_playfield(x, z, 22.0, 22.0, 0.0):
			rejected_on_road += 1.0
			continue
		var tree = Grp.new()
		tree.position = Vector3(x, 0.0, z)
		root.add(tree)
		var body = Tex.tree_model("tree", i, true)
		body.scale = Vector3.ONE * (2.05 + fmod(i, 3.0) * 0.1)
		body.rotation.y = i * 1.3
		tree.add(body)
		blocker(x, z, 5.5, 5.5, 31.0)
		Occlusion.register_occluder(STAGE12_LIGHTS_KEY, tree, {x = x, z = z, radius = 26.0, top = 58.0, clone = false})
		occluder_count += 1.0
		road_tree_count += 1.0
		prop_detail_count += 3.0
	tag("occluder-tree", road_tree_count)


static func build_inert_army(m):
	var spots = []
	var i = 0.0
	var _go1 = false
	while true:
		if _go1:
			i += 1.0
		_go1 = true
		if not (i < 320.0 and spots.size() < 240.0):
			break
		var col = fmod(i, 20.0)
		var row = floorf(i / 20.0)
		var x = AVENUE.get("x0") + 30.0 + col * 44.0 + fmod(row, 3.0) * 13.0
		var z = (1.0 if fmod(row, 2.0) else -1.0) * (300.0 + fmod(row, 4.0) * 20.0)
		if box_on_pavement(x, z, 4.0, 4.0, 5.0):
			rejected_on_road += 1.0
			continue
		spots.append([x, z, i])
	var n = spots.size()
	var body = Inst.new(Geo.box(1.0, 1.0, 1.0), m.get("gunmetal"), n)
	var head = Inst.new(Geo.box(1.0, 1.0, 1.0), m.get("dark"), n)
	var limb = Inst.new(Geo.box(1.0, 1.0, 1.0), m.get("steel"), n * 2.0)
	var matrix = Transform3D()
	var q = Quaternion()
	var pos = Vector3()
	var scale_ = Vector3()
	var axis = Vector3(0.0, 1.0, 0.0)
	for i2 in Kit.count(n):
		var _d1 = spots[i2]
		var x = _d1[0]
		var z = _d1[1]
		var seed = _d1[2]
		q = Quaternion(axis, (fmod(seed * 37.0, 17.0) - 8.0) * 0.025)
		pos = Vector3(x, 7.8, z)
		scale_ = Vector3(6.2, 10.5, 4.8)
		matrix = Kit.compose(pos, q, scale_)
		body.set_matrix_at(i2, matrix)
		pos = Vector3(x, 15.2, z)
		scale_ = Vector3(4.2, 3.4, 4.2)
		matrix = Kit.compose(pos, q, scale_)
		head.set_matrix_at(i2, matrix)
		for side in [-1.0, 1.0]:
			pos = Vector3(x, 4.0, z + side * 3.0)
			scale_ = Vector3(2.0, 8.0, 2.4)
			matrix = Kit.compose(pos, q, scale_)
			limb.set_matrix_at(i2 * 2.0 + (1.0 if side > 0.0 else 0.0), matrix)
	for inst in [body, head, limb]:
		inst.instance_matrix.needsUpdate = true
		inst.cast_shadow = true
		root.add(inst)
		raw_meshes += 1.0
	inert_robot_count = n
	tag("inert-army-shell", n)


static func build_damaged_perimeter(m, props):
	var rubble = 0.0
	for i in 120:
		var x = AVENUE.get("x0") + 20.0 + fmod(i, 60.0) * 14.0
		var z = (1.0 if fmod(i, 2.0) else -1.0) * (180.0 + fmod(i * 19.0, 50.0))
		if box_on_playfield(x, z, 8.0, 8.0, 4.0):
			rejected_on_road += 1.0
			continue
		static_box(props, m.get("concrete") if fmod(i, 3.0) else m.get("gunmetal"), 5.0 + fmod(i, 4.0) * 2.0, 2.0 + fmod(i, 5.0), 4.0 + fmod(i * 7.0, 8.0), x, 1.0 + fmod(i, 3.0), z, i * 0.08, i * 0.17, i * 0.11)
		rubble += 1.0
		prop_detail_count += 1.0
	var craters = 0.0
	for i in 16:
		var x = AVENUE.get("x0") + 70.0 + i * 52.0
		var z = (1.0 if fmod(i, 2.0) else -1.0) * (196.0 + fmod(i, 3.0) * 18.0)
		if box_on_playfield(x, z, 17.0, 17.0, 3.0):
			rejected_on_road += 1.0
			continue
		var crater = add_mesh(root, Geo.ring(9.0 + fmod(i, 3.0) * 3.0, 14.0 + fmod(i, 3.0) * 3.0, 18.0), m.get("dark"), x, 0.5, z, -PI / 2.0)
		crater.cast_shadow = false
		craters += 1.0
	tag("damaged-perimeter")
	tag("rubble", rubble)
	tag("crater", craters)


static func build_transport():
	transport = Stage12Transport.build_stage12_transport_mesh()
	root.add(transport.get("group"))
	reset_stage12_transport()
	var n = [0.0]
	var _fn1 = func(o):
		if o.get("isMesh"):
			n[0] += 1.0
	transport.get("group").traverse(_fn1)
	raw_meshes += n[0]
	prop_detail_count += n[0]
	tag("return-transport")


static func build_world():
	Tex.ground_mode("s12", "")
	park_root = SurvivalWorld.ensure_park_world()
	WorldReg.register_campaign_world_root({
		key = MONAS_PARK_KEY, root = park_root,
		bounds = {x0 = -1800.0, x1 = 1800.0, z0 = -1800.0, z1 = 1800.0}, lightsKey = STAGE12_LIGHTS_KEY,
		warmupViews = [S12_MONAS, S12_BOSS_CENTER],
	})
	root = Grp.new()
	root.name = "campaign-stage12-approach"
	Rig.scene.add(root)
	var m = material_set()
	var props = []
	build_transport()
	build_avenue(m, props)
	build_gate(m, props)
	build_hardline_infrastructure(m, props)
	build_inert_vehicles(m)
	build_road_trees(m)
	build_damaged_perimeter(m, props)
	build_inert_army(m)
	static_batch = Batch.add_merged_static(root, props)
	var dawn = add_mesh(root, Geo.plane(1900.0, 620.0), m.get("dawn"), 420.0, 240.0, -900.0, 0.0, 0.0, 0.0)
	dawn.name = "Stage12-Sunrise-Horizon"
	dawn.cast_shadow = false
	root.user_data.dawn = dawn
	WorldReg.register_campaign_world_root({
		key = STAGE12_LIGHTS_KEY, root = root, bounds = Kit.merge([S12_BOUNDS]),
		lightsKey = STAGE12_LIGHTS_KEY, warmupViews = [S12_START, S12_ARENA_ENTRY],
	})


static func ensure_stage12_world():
	if not built:
		built = true
		build_world()
	return root


static func stage12_walk(x = null, z = null, radius = 0.0):
	if radius == null:
		radius = 0.0
	for r in PLAY_RECTS:
		if x >= r.get("x0") + radius and x <= r.get("x1") - radius and z >= r.get("z0") + radius and z <= r.get("z1") - radius:
			return true
	return false


static func resolve_stage12_world(pos = null, radius = null, feet_y = 0.0, old_x = pos.x, old_z = pos.z):
	if feet_y == null:
		feet_y = 0.0
	if old_x == null:
		old_x = pos.x
	if old_z == null:
		old_z = pos.z
	Coll.resolve_blockers(pos, radius, feet_y, blockers)
	SurvivalWorld.resolve_monas(pos, old_x, old_z, radius)
	var h = SurvivalWorld.MONAS_HALF + radius
	if absf(pos.x) < h and absf(pos.z) < h:
		if h - absf(pos.x) <= h - absf(pos.z):
			pos.x = (1.0 if pos.x >= 0.0 else -1.0) * h
		else:
			pos.z = (1.0 if pos.z >= 0.0 else -1.0) * h
	SurvivalWorld.resolve_obstacles(pos, radius, feet_y)
	return pos


static func stage12_ground_height(x, z, feet_y = 0.0):
	if feet_y == null:
		feet_y = 0.0
	return SurvivalWorld.ground_height_at(x, z, feet_y)


static func clamp_stage12_boss(pos = null):
	pos.x = clampf(pos.x, S12_BOSS_BOUNDS.get("x0"), S12_BOSS_BOUNDS.get("x1"))
	pos.z = clampf(pos.z, S12_BOSS_BOUNDS.get("z0"), S12_BOSS_BOUNDS.get("z1"))
	var r = S12_BOSS_AVOID.get("radius")
	var dx = pos.x - S12_BOSS_AVOID.x
	var dz = pos.z - S12_BOSS_AVOID.z
	var d = Kit.hypot(dx, dz)
	if d < r:
		if d < 0.0001:
			pos.x = S12_BOSS_AVOID.x + r
		else:
			pos.x = S12_BOSS_AVOID.x + dx / d * r
			pos.z = S12_BOSS_AVOID.z + dz / d * r
	return pos


static func stage12_bullet_blocked(b):
	var x = b.get("mesh").position.x
	var z = b.get("mesh").position.z
	if not stage12_walk(x, z, 0.0):
		return true
	if Mth.seg_point_dist2(b.get("px"), 0.0, b.get("pz"), x, 0.0, z, 0.0, 0.0, 0.0) < pow(S12_MONAS.get("radius"), 2.0):
		return true
	if SurvivalWorld.segment_hits_fountain(b.get("px"), b.get("pz"), x, z):
		return true
	for w in shot_walls:
		if seg_hits_box(b.get("px"), b.get("pz"), x, z, w):
			return true
	return false


static func stage12_blast_blocked(x0 = null, z0 = null, x1 = null, z1 = null, _a4 = null):
	if Mth.seg_point_dist2(x0, 0.0, z0, x1, 0.0, z1, 0.0, 0.0, 0.0) < pow(S12_MONAS.get("radius"), 2.0):
		return true
	for w in shot_walls:
		if seg_hits_box(x0, z0, x1, z1, w):
			return true
	return false


static func update_stage12_gate(dt, target):
	if gate_rig == null:
		return
	Doors.update_door_motion(gate_door, dt, 0.0 if gate_sealed else clampf(target, 0.0, 1.0))
	sync_gate_colliders()


static func seal_stage12_gate():
	gate_sealed = true


static func reset_stage12_gate():
	gate_sealed = false
	gate_door.open = 0.0
	gate_door.target = 0.0
	gate_door.linger = 0.0
	if gate_rig != null:
		Doors.update_door_motion(gate_door, 1000.0, 0.0)
		sync_gate_colliders()


static func stage12_inside_park(x, z):
	return x > S12_GATE.x + 6.0 and absf(z) < SurvivalWorld.PARK.get("hz", NAN)


static func stage12_monas_distance(x, z):
	return Kit.hypot(x, z)


static func reset_stage12_transport():
	if transport == null:
		return
	transport.group.visible = true
	transport.group.position = Vector3(T_AIR.x, T_AIR.y, T_AIR.z)
	transport.group.rotation = Vector3(0.0, PI / 2.0, 0.0)
	Stage12Transport.reset_stage12_transport_rig(transport)


static func update_stage12_transport(dt, progress = 0.0, deployed = false):
	if deployed == null:
		deployed = false
	if transport == null:
		return
	var k = clampf(progress, 0.0, 1.0)
	var smooth = k * k * (3.0 - 2.0 * k)
	transport.group.position.x = T_AIR.x + smooth * (T_LAND.x - T_AIR.x)
	transport.group.position.z = T_AIR.z + smooth * (T_LAND.z - T_AIR.z)
	transport.group.position.y = T_AIR.y + smooth * (transport.get("restY") - T_AIR.y)
	transport.group.rotation.z = (1.0 - smooth) * -0.09
	transport.group.rotation.x = (1.0 - smooth) * 0.05
	transport.group.rotation.y = PI / 2.0 - smooth * 0.08
	Stage12Transport.update_stage12_transport_rig(transport, dt, k, deployed)


static func hide_stage12_transport():
	if transport != null:
		transport.group.visible = false


static func set_stage12_sunrise(k):
	sunrise = clampf(k, 0.0, 1.0)
	var dawn = Kit.g(Kit.g(root, "user_data"), "dawn")
	if dawn:
		dawn.material.opacity = sunrise * 0.68


static func update_stage12_world(dt):
	Occlusion.update_stage_occluders(STAGE12_LIGHTS_KEY, dt)


static func reset_stage12_world():
	set_stage12_sunrise(0.0)
	reset_stage12_transport()
	reset_stage12_gate()
	SurvivalWorld.reset_monas_collapse()
	Occlusion.reset_stage_occluders(STAGE12_LIGHTS_KEY)
