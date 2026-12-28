extends RefCounted

# port dari src/scenes/campaign/stages/stage11/forestWorld.js

const Batch = preload("res://src/game/engine/batch.gd")
const CampCommon = preload("res://src/game/rules/scenes/campaign/utility/camp_common.gd")
const Cfg = preload("res://src/game/engine/cfg.gd")
const Coll = preload("res://src/game/engine/coll.gd")
const Geo = preload("res://src/game/engine/geo.gd")
const Grp = preload("res://src/game/engine/grp.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Msh = preload("res://src/game/engine/msh.gd")
const Mtl = preload("res://src/game/engine/mtl.gd")
const Nav = preload("res://src/game/engine/nav.gd")
const Occlusion = preload("res://src/game/engine/occlusion.gd")
const Palette = preload("res://src/game/engine/palette_.gd")
const Rig = preload("res://src/game/engine/rig.gd")
const Stage11ForestCheckpoints = preload("res://src/game/rules/scenes/campaign/stages/stage11/stage11_forest_checkpoints.gd")
const Stage11ForestMortar = preload("res://src/game/rules/scenes/campaign/stages/stage11/stage11_forest_mortar.gd")
const Stage11WeaponVehicles = preload("res://src/game/rules/scenes/campaign/stages/stage11/stage11_weapon_vehicles.gd")
const Stage7RoadVehicles = preload("res://src/game/rules/scenes/campaign/stages/stage7/stage7_road_vehicles.gd")
const Tex = preload("res://src/game/engine/tex.gd")
const WorldReg = preload("res://src/game/engine/world_reg.gd")

const STAGE11_FOREST_LIGHTS_KEY := "campaign-11-forest"
const S11_FOREST_OCC := "campaign-11-forest"
const S11_FOREST_ROUTE_METERS := 800.0
const ROUTE_START := {x = -5000.0, z = 0.0}
const ROUTE_LEGS := [
	{meters = 90.0, bend = 0.0, w = 88.0}, {meters = 110.0, bend = 0.28, w = 84.0},
	{meters = 120.0, bend = -0.24, w = 80.0}, {meters = 115.0, bend = 0.34, w = 84.0},
	{meters = 130.0, bend = -0.3, w = 82.0}, {meters = 115.0, bend = 0.22, w = 86.0},
	{meters = 120.0, bend = -0.12, w = 92.0},
]
const ROUTE_BACK_UNITS := 150.0
const START_BACK_WALK_UNITS := 20.0
const ROAD_ASPHALT_SCALE := 1.72
const ROAD_SHOULDER_SCALE := 1.94

static var S11_FOREST_ROUTE = null
static var S11_FOREST_LANDING = null
static var S11_FOREST_GATE = null
static var ROUTE_CUM_UNITS = null
static var first_dx = null
static var first_dz = null
static var first_len = null
static var FIRST_TX = null
static var FIRST_TZ = null
static var ROAD_RENDER_ROUTE = null
static var BOUNDS = null
static var NAV_BOUNDS = null
static var blockers = null
static var semantic = null
static var mats = null
static var built = null
static var root = null
static var nav = null
static var exit_marker = null
static var parachute = null
static var visual_clock = null
static var raw_meshes = null
static var welded_meshes = null
static var tree_count = null
static var instanced_nodes = null
static var hedge_count = null
static var hedge_nodes = null
static var hedge_outside_violations = null
static var hedge_segment_sides = null
static var road_profile = null
static var bridge_profile = null
static var forest_side_counts = null


static func _boot():
	S11_FOREST_ROUTE = build_route()
	S11_FOREST_LANDING = {x = S11_FOREST_ROUTE[0].x, z = S11_FOREST_ROUTE[0].z}
	S11_FOREST_GATE = {x = S11_FOREST_ROUTE[-1].x, z = S11_FOREST_ROUTE[-1].z}
	ROUTE_CUM_UNITS = [0.0]
	for i in Kit.count(S11_FOREST_ROUTE.size() - 1.0):
		var a = S11_FOREST_ROUTE[i]
		var b = S11_FOREST_ROUTE[i + 1]
		ROUTE_CUM_UNITS.append(ROUTE_CUM_UNITS[-1] + Kit.hypot(b.x - a.x, b.z - a.z))
	first_dx = S11_FOREST_ROUTE[1].x - S11_FOREST_ROUTE[0].x
	first_dz = S11_FOREST_ROUTE[1].z - S11_FOREST_ROUTE[0].z
	first_len = Kit.or_(Kit.hypot(first_dx, first_dz), 1.0)
	FIRST_TX = first_dx / first_len
	FIRST_TZ = first_dz / first_len
	ROAD_RENDER_ROUTE = [
		{
		x = S11_FOREST_LANDING.x - FIRST_TX * ROUTE_BACK_UNITS,
		z = S11_FOREST_LANDING.z - FIRST_TZ * ROUTE_BACK_UNITS, w = S11_FOREST_ROUTE[0].w,
	},
	] + S11_FOREST_ROUTE
	BOUNDS = {x0 = S11_FOREST_GATE.x - 220.0, x1 = ROAD_RENDER_ROUTE[0].x + 220.0, z0 = -820.0, z1 = 820.0}
	NAV_BOUNDS = {
		x0 = S11_FOREST_GATE.x - 80.0, x1 = S11_FOREST_LANDING.x + START_BACK_WALK_UNITS + 20.0, z0 = -330.0,
		z1 = 330.0,
	}
	blockers = []
	semantic = {}
	mats = {}
	built = false
	root = null
	nav = null
	exit_marker = null
	parachute = null
	visual_clock = 0.0
	raw_meshes = 0.0
	welded_meshes = 0.0
	tree_count = 0.0
	instanced_nodes = 0.0
	hedge_count = 0.0
	hedge_nodes = 0.0
	hedge_outside_violations = 0.0
	hedge_segment_sides = 0.0
	road_profile = null
	bridge_profile = null
	forest_side_counts = {left = 0.0, right = 0.0}


static func build_route():
	var pts = [{x = ROUTE_START.x, z = ROUTE_START.z, w = ROUTE_LEGS[0].w}]
	var x = ROUTE_START.x
	var z = ROUTE_START.z
	for leg in ROUTE_LEGS:
		var len_ = leg.get("meters") * Cfg.CAMP_M
		x -= cos(leg.get("bend")) * len_
		z += sin(leg.get("bend")) * len_
		pts.append({x = x, z = z, w = leg.w})
	return pts.map(func(e): return e)


static func count(kind = null, n = 1.0):
	if n == null:
		n = 1.0
	semantic[kind] = Kit.or_(semantic.get(Kit.nk(kind)), 0.0) + n


static func mat(name_, color, opts = {}):
	if not Kit.at(mats, name_):
		mats[name_] = Mtl.lambert({
			color = color, emissive = Kit.or_(Kit.g(opts, "emissive"), 0.0),
			emissiveIntensity = Kit.or_(opts.get("emissiveIntensity"), 0.0),
			flatShading = true if opts.get("flatShading") == null else not (not opts.get("flatShading")),
			transparent = not (not opts.get("transparent")),
			opacity = 1.0 if Kit.g(opts, "opacity") == null else opts.get("opacity"),
			depthWrite = true if opts.get("depthWrite") == null else not (not opts.get("depthWrite")),
		})
	return mats[name_]


static func mesh(parent = null, geo = null, material = null, x = null, y = null, z = null, rx = 0.0, ry = 0.0, rz = 0.0, cast = false, receive = false):
	if rx == null:
		rx = 0.0
	if ry == null:
		ry = 0.0
	if rz == null:
		rz = 0.0
	if cast == null:
		cast = false
	if receive == null:
		receive = false
	var m = Msh.new(geo, material)
	m.position = Vector3(x, y, z)
	m.rotation = Vector3(rx, ry, rz)
	m.cast_shadow = Kit.truthy(cast)
	m.receive_shadow = Kit.truthy(receive)
	parent.add(m)
	raw_meshes += 1.0
	return m


static func blocker(x = null, z = null, hx = null, hz = null, top = null, yaw = 0.0, kind = "cover"):
	if yaw == null:
		yaw = 0.0
	if kind == null:
		kind = "cover"
	var c = cos(yaw)
	var s = sin(yaw)
	blockers.append({
		x = x, z = z, hx = hx, hz = hz, top = top, axx = c, axz = -s, azx = s, azz = c,
		rad = Kit.hypot(hx, hz), standable = false, yaw = yaw, kind = kind,
	})


static func hash_(i, salt = 0.0):
	var n = Kit.imul(Kit.bxor(i + 17.0, Kit.imul(salt + 31.0, 0x9e3779b1)), 0x85ebca6b)
	n = Kit.bxor(n, Kit.ushr(n, 16.0))
	n = Kit.imul(n, 0xc2b2ae35)
	n = Kit.bxor(n, Kit.ushr(n, 13.0))
	return Kit.u32(n) / 4294967296.0


static func segment_info(x, z, a, b):
	var dx = b.x - a.x
	var dz = b.z - a.z
	var den = dx * dx + dz * dz
	var t = maxf(0.0, minf(1.0, ((x - a.x) * dx + (z - a.z) * dz) / den)) if den > 1.0e-9 else 0.0
	var px = a.x + dx * t
	var pz = a.z + dz * t
	return {d2 = pow(x - px, 2.0) + pow(z - pz, 2.0), w = a.w + (b.w - a.w) * t, t = t, x = px, z = pz}


static func nearest_route(x, z):
	var best = {d2 = INF, w = 0.0, index = -1.0}
	for i in Kit.count(S11_FOREST_ROUTE.size() - 1.0):
		var q = segment_info(x, z, S11_FOREST_ROUTE[i], S11_FOREST_ROUTE[i + 1])
		if q.get("d2", NAN) < best.get("d2", NAN):
			best = Kit.merge([q, {index = i}])
	return best


static func stage11_forest_point_at_meter(meter = null, lateral = 0.0):
	if lateral == null:
		lateral = 0.0
	var units = maxf(0.0, minf(S11_FOREST_ROUTE_METERS, meter)) * Cfg.CAMP_M
	var index = S11_FOREST_ROUTE.size() - 2.0
	for i in Kit.count(ROUTE_CUM_UNITS.size() - 1.0):
		if units <= ROUTE_CUM_UNITS[i + 1] + 0.000001:
			index = i
			break
	var a = S11_FOREST_ROUTE[index]
	var b = S11_FOREST_ROUTE[index + 1]
	var seg_len = Kit.or_(ROUTE_CUM_UNITS[index + 1] - ROUTE_CUM_UNITS[index], 1.0)
	var t = maxf(0.0, minf(1.0, (units - ROUTE_CUM_UNITS[index]) / seg_len))
	var tx = (b.x - a.x) / seg_len
	var tz = (b.z - a.z) / seg_len
	var nx = -tz
	var nz = tx
	return {
		x = a.x + (b.x - a.x) * t + nx * lateral, z = a.z + (b.z - a.z) * t + nz * lateral, tx = tx, tz = tz,
		nx = nx, nz = nz, yaw = atan2(-tz, tx), w = a.w + (b.w - a.w) * t, meter = units / Cfg.CAMP_M,
		segment = index,
	}


static func stage11_forest_meter_at(x = null, z = null):
	var q = nearest_route(x, z)
	var a = S11_FOREST_ROUTE[q.get("index")]
	var b = S11_FOREST_ROUTE[q.get("index") + 1]
	var len_ = Kit.hypot(b.x - a.x, b.z - a.z)
	return maxf(0.0, minf(S11_FOREST_ROUTE_METERS, (ROUTE_CUM_UNITS[q.get("index")] + len_ * q.get("t")) / Cfg.CAMP_M))


static func route_half_width(q, scale_ = 2.0):
	return q.w * scale_ * 0.5


static func stage11_forest_on_asphalt(x = null, z = null, radius = 0.0):
	if radius == null:
		radius = 0.0
	if x < NAV_BOUNDS.get("x0") + radius or x > NAV_BOUNDS.get("x1") - radius or z < NAV_BOUNDS.get("z0") + radius or z > NAV_BOUNDS.get("z1") - radius:
		return false
	var start_along = (x - S11_FOREST_LANDING.x) * FIRST_TX + (z - S11_FOREST_LANDING.z) * FIRST_TZ
	if start_along < -START_BACK_WALK_UNITS + radius:
		return false
	var q = nearest_route(x, z)
	return q.get("d2", NAN) <= pow(maxf(6.0, route_half_width(q, ROAD_ASPHALT_SCALE) - radius), 2.0)


static func point_hits_blocker(x = null, z = null, radius = 0.0):
	if radius == null:
		radius = 0.0
	for b in Coll.near_at(blockers, x, z, radius):
		var qx = x - b.x
		var qz = z - b.z
		if absf(qx * b.get("axx") + qz * b.get("axz")) <= b.get("hx") + radius and absf(qx * b.get("azx") + qz * b.get("azz")) <= b.get("hz") + radius:
			return true
	return false


static func project_to_asphalt(x, z, radius):
	var q = nearest_route(x, z)
	var dx = x - q.x
	var dz = z - q.z
	var d = Kit.hypot(dx, dz)
	var reach = maxf(6.0, route_half_width(q, ROAD_ASPHALT_SCALE) - radius - 0.5)
	if d <= reach or d < 0.000001:
		return {x = x, z = z}
	return {x = q.x + dx * reach / d, z = q.z + dz * reach / d}


static func stage11_forest_spawn_point(x = null, z = null, radius = 4.0):
	if radius == null:
		radius = 4.0
	var p = project_to_asphalt(x, z, radius)
	if not point_hits_blocker(p.x, p.z, radius):
		return p
	var q = nearest_route(p.x, p.z)
	var a = S11_FOREST_ROUTE[q.get("index")]
	var b = S11_FOREST_ROUTE[q.get("index") + 1]
	var len_ = Kit.or_(Kit.hypot(b.x - a.x, b.z - a.z), 1.0)
	var tx = (b.x - a.x) / len_
	var tz = (b.z - a.z) / len_
	for shift in [14.0, -14.0, 28.0, -28.0, 42.0, -42.0, 56.0, -56.0]:
		p = project_to_asphalt(q.x + tx * shift, q.z + tz * shift, radius)
		if not point_hits_blocker(p.x, p.z, radius):
			return p
	return {x = q.x, z = q.z}


static func stage11_forest_walk(x = null, z = null, radius = 0.0):
	if radius == null:
		radius = 0.0
	if x < NAV_BOUNDS.get("x0") + radius or x > NAV_BOUNDS.get("x1") - radius or z < NAV_BOUNDS.get("z0") + radius or z > NAV_BOUNDS.get("z1") - radius:
		return false
	var start_along = (x - S11_FOREST_LANDING.x) * FIRST_TX + (z - S11_FOREST_LANDING.z) * FIRST_TZ
	if start_along < -START_BACK_WALK_UNITS + radius:
		return false
	var q = nearest_route(x, z)
	return q.get("d2", NAN) <= pow(maxf(8.0, q.w - radius), 2.0)


static func stage11_forest_resolve(pos = null, radius = null, feet_y = 0.0):
	if feet_y == null:
		feet_y = 0.0
	Coll.resolve_blockers(pos, radius, feet_y, blockers)
	Stage11ForestCheckpoints.stage11_forest_gate_resolve(pos, radius, feet_y)


static func seg_box(x0, z0, x1, z1, b):
	var dx = x1 - x0
	var dz = z1 - z0
	var n = maxf(2.0, ceilf(Kit.hypot(dx, dz) / 7.0))
	for i in Kit.count(n, true):
		var t = i / n
		var qx = x0 + dx * t - b.x
		var qz = z0 + dz * t - b.z
		if absf(qx * b.get("axx") + qz * b.get("axz")) <= b.get("hx", NAN) and absf(qx * b.get("azx") + qz * b.get("azz")) <= b.get("hz", NAN):
			return true
	return false


static func stage11_forest_seg_blocked(x0, z0, x1, z1):
	return Coll.near_seg(blockers, x0, z0, x1, z1).any(func(b): return b.get("kind") != "combat-vehicle" and seg_box(x0, z0, x1, z1, b)) or Stage11ForestCheckpoints.stage11_forest_gate_seg_blocked(x0, z0, x1, z1)


static func stage11_forest_ground_height(_a0 = null, _a1 = null, _a2 = null):
	return 0.0


static func stage11_forest_nav():
	return nav


static func ribbon_edges(points, width_scale):
	var edges = []
	var joints = []
	for i in Kit.len_of(points):
		var p = points[i]
		var pa = points[maxf(0.0, i - 1.0)]
		var pb = points[minf(Kit.len_of(points) - 1.0, i + 1.0)]
		var ptx = p.x - pa.x
		var ptz = p.z - pa.z
		var ntx = pb.x - p.x
		var ntz = pb.z - p.z
		var pl = Kit.hypot(ptx, ptz)
		var nl = Kit.hypot(ntx, ntz)
		if pl < 0.000001:
			ptx = ntx
			ptz = ntz
			pl = Kit.or_(nl, 1.0)
		if nl < 0.000001:
			ntx = ptx
			ntz = ptz
			nl = Kit.or_(pl, 1.0)
		ptx /= float(pl)
		ptz /= float(pl)
		ntx /= float(nl)
		ntz /= float(nl)
		var pnx = -ptz
		var pnz = ptx
		var nnx = -ntz
		var nnz = ntx
		var mx = pnx + nnx
		var mz = pnz + nnz
		var ml = Kit.hypot(mx, mz)
		if ml < 0.000001:
			mx = nnx
			mz = nnz
			ml = 1.0
		mx /= float(ml)
		mz /= float(ml)
		var half = p.w * width_scale * 0.5
		var denom = maxf(0.72, absf(mx * nnx + mz * nnz))
		var miter = minf(half * 1.38, half / denom)
		edges.append({left = {x = p.x + mx * miter, z = p.z + mz * miter}, right = {x = p.x - mx * miter, z = p.z - mz * miter}})
		if i > 0.0 and i < Kit.len_of(points) - 1.0:
			joints.append({x = p.x, z = p.z, miterScale = miter / half})
	return {edges = edges, joints = joints}


static func add_ribbon(parent, points, width_scale, material, y):
	var data = ribbon_edges(points, width_scale)
	var e0 = data.get("edges")[0]
	var e1 = data.get("edges")[1]
	var ax = e1.get("left").x - e0.get("left").x
	var az = e1.get("left").z - e0.get("left").z
	var bx = e0.get("right").x - e0.get("left").x
	var bz = e0.get("right").z - e0.get("left").z
	data.normalY = az * bx - ax * bz
	if true:
		var pos = Kit.zeros(Kit.len_of(points) * 6.0)
		for i in Kit.len_of(points):
			var e = data.get("edges")[i]
			var o = i * 6.0
			pos[o] = e.get("left").x
			pos[o + 1] = y
			pos[o + 2] = e.get("left").z
			pos[o + 3] = e.get("right").x
			pos[o + 4] = y
			pos[o + 5] = e.get("right").z
		var idx = []
		for i in Kit.count(Kit.len_of(points) - 1.0):
			idx.append_array([i * 2.0, i * 2.0 + 2.0, i * 2.0 + 1.0, i * 2.0 + 1.0, i * 2.0 + 2.0, i * 2.0 + 3.0])
		var geo = Geo.buffer()
		geo.set_attribute("position", Geo.attr(pos, 3.0))
		geo.set_index(idx)
		geo.compute_vertex_normals()
		mesh(parent, geo, material, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, false, true)
	else:
		for i in Kit.count(Kit.len_of(points) - 1.0):
			var a = points[i]
			var b = points[i + 1]
			var dx = b.x - a.x
			var dz = b.z - a.z
			var len_ = Kit.hypot(dx, dz)
			mesh(parent, Geo.box(len_ + 4.0, 0.12, (a.w + b.w) * 0.5 * width_scale), material, (a.x + b.x) * 0.5, y, (a.z + b.z) * 0.5, 0.0, atan2(-dz, dx), 0.0, false, true)
	return data


static func build_ground_and_trail():
	mesh(root, Geo.plane(BOUNDS.get("x1") - BOUNDS.get("x0"), BOUNDS.get("z1") - BOUNDS.get("z0")), mat("forestGround", 0x344b2d), (BOUNDS.get("x0") + BOUNDS.get("x1")) * 0.5, -0.9, (BOUNDS.get("z0") + BOUNDS.get("z1")) * 0.5, -PI / 2.0, 0.0, 0.0, false, true)
	var trail = Grp.new()
	var asphalt_material = mat("roadAsphalt", 0x303638)
	var shoulder_ribbon = add_ribbon(trail, ROAD_RENDER_ROUTE, ROAD_SHOULDER_SCALE, mat("roadShoulder", 0x665d4d), -0.02)
	var asphalt_ribbon = add_ribbon(trail, ROAD_RENDER_ROUTE, ROAD_ASPHALT_SCALE, asphalt_material, 0.1)
	var marking_count = 0.0
	for i in Kit.count(ROAD_RENDER_ROUTE.size() - 1.0):
		var a = ROAD_RENDER_ROUTE[i]
		var b = ROAD_RENDER_ROUTE[i + 1]
		var dx = b.x - a.x
		var dz = b.z - a.z
		var len_ = Kit.hypot(dx, dz)
		var ux = dx / len_
		var uz = dz / len_
		var yaw = atan2(-dz, dx)
		var dashes = maxf(1.0, floorf((len_ - 20.0) / 40.0))
		for d in Kit.count(dashes):
			var along = -len_ * 0.5 + 18.0 + d * (len_ - 36.0) / maxf(1.0, dashes - 1.0)
			mesh(trail, Geo.box(13.0, 0.07, 1.7), mat("roadMarking", 0xd7c993), (a.x + b.x) * 0.5 + ux * along, 0.17, (a.z + b.z) * 0.5 + uz * along, 0.0, yaw, 0.0, false, false)
			marking_count += 1.0
	var start = stage11_forest_point_at_meter(0.0)
	var barrier_along = -START_BACK_WALK_UNITS
	var barrier_x = start.x + start.get("tx") * barrier_along
	var barrier_z = start.z + start.get("tz") * barrier_along
	var barrier = Grp.new()
	barrier.position = Vector3(barrier_x, 0.0, barrier_z)
	barrier.rotation.y = start.get("yaw")
	var barrier_w = start.w * ROAD_ASPHALT_SCALE
	for z in [-barrier_w * 0.29, barrier_w * 0.29]:
		mesh(barrier, Geo.box(7.0, 5.0, 9.0), mat("startBarrierBase", Palette.PAL.concrete), 0.0, 2.5, z, 0.0, 0.0, 0.0, false, true)
	mesh(barrier, Geo.box(4.0, 3.2, barrier_w - 12.0), mat("startBarrierRail", Palette.PAL.hazard), 0.0, 5.8, 0.0, 0.0, 0.0, 0.0, false, false)
	trail.add(barrier)
	blocker(barrier_x, barrier_z, 4.0, barrier_w * 0.5, 9.0, start.get("yaw"), "start-barrier")
	var bridge_at = stage11_forest_point_at_meter(400.0)
	mesh(trail, Geo.box(44.0, 0.3, 900.0), mat("forestWater", 0x315b5a), bridge_at.x, -0.25, bridge_at.z, 0.0, bridge_at.get("yaw"), 0.0, false, false)
	var asphalt_w = bridge_at.w * ROAD_ASPHALT_SCALE
	var bridge_w = asphalt_w + 18.0
	var bridge_len = 88.0
	var bridge = Grp.new()
	bridge.position = Vector3(bridge_at.x, 0.0, bridge_at.z)
	bridge.rotation.y = bridge_at.get("yaw")
	mesh(bridge, Geo.box(bridge_len, 1.05, bridge_w), mat("bridgeConcrete", Palette.PAL.concrete), 0.0, -0.43, 0.0, 0.0, 0.0, 0.0, false, true)
	mesh(bridge, Geo.box(bridge_len - 2.0, 0.17, asphalt_w), mat("roadAsphalt", 0x303638), 0.0, 0.12, 0.0, 0.0, 0.0, 0.0, false, true)
	for x in [-bridge_len * 0.43, bridge_len * 0.43]:
		mesh(bridge, Geo.box(8.0, 2.2, bridge_w + 8.0), mat("bridgeAbutment", Palette.PAL.concrete), x, -1.05, 0.0, 0.0, 0.0, 0.0, false, true)
	for side in [-1.0, 1.0]:
		var rail_z = side * (asphalt_w * 0.5 + 6.0)
		mesh(bridge, Geo.box(bridge_len, 1.4, 2.4), mat("bridgeGirder", Palette.PAL.gunmetal), 0.0, -0.72, rail_z, 0.0, 0.0, 0.0, false, false)
		mesh(bridge, Geo.box(bridge_len, 1.15, 1.4), mat("bridgeRail", Palette.PAL.steel), 0.0, 3.45, rail_z, 0.0, 0.0, 0.0, false, false)
		var p = -3.0
		while p <= 3.0:
			mesh(bridge, Geo.box(1.15, 5.3, 1.4), mat("bridgeRail", Palette.PAL.steel), p * 12.0, 1.45, rail_z, 0.0, 0.0, 0.0, false, false)
			p += 1.0
		var bx = bridge_at.x + sin(bridge_at.get("yaw")) * rail_z
		var bz = bridge_at.z + cos(bridge_at.get("yaw")) * rail_z
		blocker(bx, bz, bridge_len * 0.5, 2.2, 6.0, bridge_at.get("yaw"), "bridge-rail")
	for x in [-25.0, 0.0, 25.0]:
		mesh(bridge, Geo.cylinder(2.8, 3.4, 2.8, 8.0), mat("bridgePier", Palette.PAL.concrete), x, -1.65, 0.0, 0.0, 0.0, 0.0, false, true)
	trail.add(bridge)
	var route_headings = []
	for i in Kit.count(S11_FOREST_ROUTE.size() - 1.0):
		var a = S11_FOREST_ROUTE[i]
		var b = S11_FOREST_ROUTE[i + 1]
		route_headings.append(atan2(b.z - a.z, b.x - a.x))
	var turn_deg = []
	for i in range(1, route_headings.size()):
		var d = route_headings[i] - route_headings[i - 1]
		while d > PI:
			d -= PI * 2.0
		while d < -PI:
			d += PI * 2.0
		turn_deg.append(d * 180.0 / PI)
	road_profile = {
		surface = "asphalt", join = "miter", roundCaps = 0.0,
		asphaltHex = Kit.get_hex(asphalt_material.get("color")),
		forestGroundHex = Kit.get_hex(mats.get("forestGround").get("color")),
		upwardWinding = asphalt_ribbon.get("normalY", NAN) > 0.0,
		windingNormalY = asphalt_ribbon.get("normalY"), routeMeters = S11_FOREST_ROUTE_METERS,
		routeUnits = S11_FOREST_ROUTE_METERS * Cfg.CAMP_M, segmentCount = S11_FOREST_ROUTE.size() - 1.0,
		renderSegmentCount = ROAD_RENDER_ROUTE.size() - 1.0, asphaltScale = ROAD_ASPHALT_SCALE,
		shoulderScale = ROAD_SHOULDER_SCALE,
		minWidth = Kit.min_of(S11_FOREST_ROUTE.map(func(p): return p.w)) * ROAD_ASPHALT_SCALE,
		maxWidth = Kit.max_of(S11_FOREST_ROUTE.map(func(p): return p.w)) * ROAD_ASPHALT_SCALE,
		markingCount = marking_count,
		connected = asphalt_ribbon.get("joints").size() == ROAD_RENDER_ROUTE.size() - 2.0,
		joints = asphalt_ribbon.get("joints"), shoulderJoints = shoulder_ribbon.get("joints").size(),
		turnCount = turn_deg.filter(func(v): return absf(v) >= 10.0).size(), turnDeg = turn_deg,
		start = {
			butt = true, rounded = false, backExtension = ROUTE_BACK_UNITS, walkLimit = START_BACK_WALK_UNITS,
			barrier = true,
		},
	}
	bridge_profile = {
		meter = bridge_at.get("meter"), segment = bridge_at.get("segment"), x = bridge_at.x, z = bridge_at.z,
		yaw = bridge_at.get("yaw"), length = bridge_len, width = bridge_w, asphaltWidth = asphalt_w,
		deck = true, abutments = 2.0, rails = 2.0, railPosts = 14.0, piers = 3.0,
	}
	count("asphalt-road", S11_FOREST_ROUTE.size() - 1.0)
	count("miter-joint", asphalt_ribbon.get("joints").size())
	count("road-marking", marking_count)
	count("road-shoulder", S11_FOREST_ROUTE.size() - 1.0)
	count("start-road-barrier")
	count("forest-stream")
	count("service-bridge")
	count("bridge-abutment", 2.0)
	count("bridge-rail", 2.0)
	count("bridge-pier", 3.0)
	welded_meshes += Batch.add_merged_static_shadow_aware(root, [trail]).size()


static func build_instanced_forest():
	var capacity = 1600.0
	var field = Tex.tree_field(root)
	var matrix = Transform3D()
	var q = Quaternion()
	var pos = Vector3()
	var scale_ = Vector3()
	var n = 0.0
	var i = 0.0
	var _go1 = false
	while true:
		if _go1:
			i += 1.0
		_go1 = true
		if not (i < capacity * 4.0 and n < capacity):
			break
		var x = null
		var z = null
		if fmod(i, 4.0) != 0.0:
			var seg = minf(S11_FOREST_ROUTE.size() - 2.0, floorf(hash_(i, 1.0) * (S11_FOREST_ROUTE.size() - 1.0)))
			var a = S11_FOREST_ROUTE[seg]
			var b = S11_FOREST_ROUTE[seg + 1]
			var t = hash_(i, 2.0)
			var side = -1.0 if hash_(i, 3.0) < 0.5 else 1.0
			var dx = b.x - a.x
			var dz = b.z - a.z
			var len_ = Kit.or_(Kit.hypot(dx, dz), 1.0)
			var w = a.w + (b.w - a.w) * t
			var off = w + 25.0 + hash_(i, 4.0) * 185.0
			x = a.x + dx * t + -dz / len_ * side * off
			z = a.z + dz * t + dx / len_ * side * off
		else:
			x = BOUNDS.get("x0") + 26.0 + hash_(i, 1.0) * (BOUNDS.get("x1") - BOUNDS.get("x0") - 52.0)
			z = BOUNDS.get("z0") + 26.0 + hash_(i, 2.0) * (BOUNDS.get("z1") - BOUNDS.get("z0") - 52.0)
		if x < BOUNDS.get("x0") + 20.0 or x > BOUNDS.get("x1") - 20.0 or z < BOUNDS.get("z0") + 20.0 or z > BOUNDS.get("z1") - 20.0:
			continue
		var route = nearest_route(x, z)
		if route.get("d2", NAN) < pow(route.w + 22.0, 2.0):
			continue
		var h = 19.0 + hash_(i, 5.0) * 27.0
		var r = 10.0 + hash_(i, 6.0) * 11.0
		var k = (h + r * 0.75) / 27.0
		field.sow.call("far", x, 0.0, z, k, k, k, hash_(i, 40.0) * 6.283, i)
		if fmod(i, 2.0):
			field.sow.call("bush", x + (hash_(i, 9.0) - 0.5) * 12.0, 2.4, z + (hash_(i, 10.0) - 0.5) * 12.0, 5.0 + hash_(i, 11.0) * 4.0, 4.0 + hash_(i, 12.0) * 3.0, 5.0 + hash_(i, 13.0) * 4.0, i, i)
		n += 1.0
		var a = S11_FOREST_ROUTE[route.get("index")]
		var b = S11_FOREST_ROUTE[route.get("index") + 1]
		var cross = (b.x - a.x) * (z - route.z) - (b.z - a.z) * (x - route.x)
		forest_side_counts["left" if cross >= 0.0 else "right"] += 1.0
	field.flush.call()
	instanced_nodes += 4.0
	tree_count = n
	raw_meshes += 4.0
	count("rainforest-tree", n)
	count("canopy-layer", n * 2.0)
	count("understory", n)


static func build_boundary_hedges():
	var placements = []
	var spacing = 17.0
	var add = func(x, z, seed, segment, side):
		if stage11_forest_walk(x, z, 0.5):
			return
		placements.append({"x": x, "z": z, "seed": seed, "segment": segment, "side": side})
	for i in Kit.count(S11_FOREST_ROUTE.size() - 1.0):
		var a = S11_FOREST_ROUTE[i]
		var b = S11_FOREST_ROUTE[i + 1]
		var dx = b.x - a.x
		var dz = b.z - a.z
		var len_ = Kit.or_(Kit.hypot(dx, dz), 1.0)
		var nx = -dz / len_
		var nz = dx / len_
		var steps = ceilf(len_ / spacing)
		for side in [-1.0, 1.0]:
			var covered = false
			for j in Kit.count(steps, true):
				var t = j / steps
				var w = a.w + (b.w - a.w) * t
				var x = a.x + dx * t + nx * side * (w + 6.5)
				var z = a.z + dz * t + nz * side * (w + 6.5)
				var before = placements.size()
				add.call(x, z, i * 1000.0 + j * 2.0 + (1.0 if side > 0.0 else 0.0), i, side)
				if placements.size() > before:
					covered = true
			if covered:
				hedge_segment_sides += 1.0
	for i in range(1, Kit.count(S11_FOREST_ROUTE.size() - 1.0)):
		var p = S11_FOREST_ROUTE[i]
		var radius = p.w + 6.5
		for j in 28:
			var a = j / 28.0 * PI * 2.0
			add.call(p.x + cos(a) * radius, p.z + sin(a) * radius, 90000.0 + i * 100.0 + j, i, 0.0)
	var hedge = Tex.tree_field(root)
	for i in placements.size():
		var p = placements[i]
		var sx = 5.8 + hash_(p.get("seed"), 70.0) * 3.8
		var sy = 4.2 + hash_(p.get("seed"), 71.0) * 3.4
		var sz = 5.5 + hash_(p.get("seed"), 72.0) * 3.6
		hedge.sow.call("bush", p.x, sy * 0.62, p.z, sx * 1.1, sy * 1.05, sz * 1.1, p.get("seed"), p.get("seed"))
		if stage11_forest_walk(p.x, p.z, 0.5):
			hedge_outside_violations += 1.0
	hedge.flush.call()
	hedge_count = placements.size()
	hedge_nodes = 1.0
	raw_meshes += 1.0
	count("boundary-hedge", hedge_count)
	count("boundary-hedge-segment-side", hedge_segment_sides)


static func build_hero_trees_and_cover():
	for i in 14:
		var seg = fmod(i, S11_FOREST_ROUTE.size() - 1.0)
		var a = S11_FOREST_ROUTE[seg]
		var b = S11_FOREST_ROUTE[seg + 1]
		var t = 0.2 + 0.6 * hash_(i, 20.0)
		var side = 1.0 if fmod(i, 2.0) else -1.0
		var dx = b.x - a.x
		var dz = b.z - a.z
		var len_ = Kit.or_(Kit.hypot(dx, dz), 1.0)
		var nx = -dz / len_
		var nz = dx / len_
		var w = a.w + (b.w - a.w) * t
		var x = a.x + dx * t + nx * side * (w + 18.0)
		var z = a.z + dz * t + nz * side * (w + 18.0)
		var h = 34.0 + hash_(i, 21.0) * 16.0
		var r = 13.0 + hash_(i, 22.0) * 5.0
		var g = Grp.new()
		var o = Tex.tree_model("tree", i, true)
		o.position = Vector3(x, 0.0, z)
		o.scale = Vector3.ONE * ((h + r * 0.7) / 27.0)
		o.rotation.y = hash_(i, 23.0) * PI
		g.add(o)
		Occlusion.weld_occluder(S11_FOREST_OCC, root, g, {x = x, z = z, radius = r * 1.8, top = h + r})
		blocker(x, z, 5.5, 5.5, h, 0.0, "hero-tree")
	var cover = Grp.new()
	var meters = [60.0, 95.0, 130.0, 165.0, 200.0, 305.0, 340.0, 375.0, 420.0, 455.0, 555.0, 590.0, 625.0, 660.0, 695.0, 790.0]
	var colors = [0x46545a, 0x5b5145, 0x414b3f, 0x60443d]
	var spec = Stage7RoadVehicles.STAGE7_ROAD_VEHICLE_SPECS.get("pickup")
	for i in meters.size():
		var lateral = (1.0 if fmod(i, 2.0) else -1.0) * (30.0 + fmod(i, 3.0) * 7.0)
		var p = stage11_forest_point_at_meter(meters[i], lateral)
		var car = Stage7RoadVehicles.build_stage7_road_vehicle("pickup", colors[fmod(i, colors.size())], Cfg.CAMP_M)
		car.position = Vector3(p.x, 0.0, p.z)
		car.rotation.y = p.get("yaw") + (fmod(i, 3.0) - 1.0) * 0.22
		cover.add(car)
		blocker(p.x, p.z, Kit.len_of(spec) * Cfg.CAMP_M * 0.5, spec.get("width") * Cfg.CAMP_M * 0.5, spec.get("height") * Cfg.CAMP_M, car.rotation.y, "vehicle-roadblock")
	welded_meshes += Batch.add_merged_static_shadow_aware(root, [cover]).size()
	count("vehicle-roadblock", meters.size())
	count("stage7-vehicle-roadblock", meters.size())
	count("occluder-tree", 14.0)


static func build_ikn_perimeter():
	var g = Grp.new()
	var x = S11_FOREST_GATE.x - 55.0
	mesh(g, Geo.box(28.0, 5.0, 340.0), mat("perimeterBase", Palette.PAL.concrete), x, 2.5, -210.0, 0.0, 0.0, 0.0, false, true)
	mesh(g, Geo.box(28.0, 5.0, 340.0), mat("perimeterBase", Palette.PAL.concrete), x, 2.5, 226.0, 0.0, 0.0, 0.0, false, true)
	for side in [-1.0, 1.0]:
		for i in 8:
			var z = side * (72.0 + i * 42.0)
			mesh(g, Geo.box(10.0, 34.0, 10.0), mat("perimeterPost", Palette.PAL.gunmetal), x, 17.0, z, 0.0, 0.0, 0.0, true, true)
			mesh(g, Geo.box(5.0, 3.0, 40.0), mat("perimeterRail", Palette.PAL.steel), x, 24.0, z + side * 20.0, 0.0, 0.0, 0.0, false, false)
	for side in [-1.0, 1.0]:
		mesh(g, Geo.box(24.0, 44.0, 12.0), mat("gatePylon", Palette.PAL.panel), x, 22.0, side * 58.0, 0.0, 0.0, 0.0, true, true)
		mesh(g, Geo.box(18.0, 16.0, 14.0), mat("gateScreen", Palette.PAL.techDim, {emissive = Palette.PAL.techDim, emissiveIntensity = 0.35}), x + 5.0, 28.0, side * 58.0, 0.0, 0.0, 0.0, false, false)
	blocker(x, -210.0, 14.0, 170.0, 35.0, 0.0, "perimeter-fence")
	blocker(x, 226.0, 14.0, 170.0, 35.0, 0.0, "perimeter-fence")
	exit_marker = CampCommon.build_stand_marker(root, S11_FOREST_GATE.x, S11_FOREST_GATE.z, Palette.PAL.amber)
	count("ikn-perimeter")
	count("perimeter-gate")
	welded_meshes += Batch.add_merged_static_shadow_aware(root, [g]).size()


static func build_combat_vehicles():
	var placements = []
	for checkpoint in Cfg.data.campaign.stage11.forestVehicles.checkpoints:
		for vehicle in checkpoint.get("vehicles"):
			var p = stage11_forest_point_at_meter(checkpoint.get("meter"), vehicle.get("lateral"))
			placements.append({
				key = checkpoint.get("meter"), meter = checkpoint.get("meter"), type = vehicle.get("weapon"),
				lateral = vehicle.get("lateral"), x = p.x, z = p.z, yaw = p.get("yaw") + PI,
			})
	Stage11WeaponVehicles.ensure_stage11_weapon_vehicles(Stage11WeaponVehicles.STAGE11_FOREST_VEHICLE_GROUP, root, placements)
	var spec = Stage11WeaponVehicles.STAGE11_DOUBLE_CABIN_METERS
	for p in placements:
		blocker(p.x, p.z, Kit.len_of(spec) * Cfg.CAMP_M * 0.5, spec.get("width") * Cfg.CAMP_M * 0.5, spec.get("height") * Cfg.CAMP_M, p.get("yaw"), "combat-vehicle")
	count("double-cabin-combat", placements.size())
	count("vehicle-machine-gun", placements.filter(func(p): return p.get("type") == "machineGun").size())
	count("vehicle-homing-missile", placements.filter(func(p): return p.get("type") == "homingMissile").size())


static func build_forest_checkpoints():
	Stage11ForestCheckpoints.ensure_stage11_forest_checkpoints(root, {
		routeMeters = S11_FOREST_ROUTE_METERS, pointAtMeter = stage11_forest_point_at_meter,
		meterAt = stage11_forest_meter_at, spawnPoint = stage11_forest_spawn_point,
		onAsphalt = stage11_forest_on_asphalt, hitsBlocker = point_hits_blocker, blocker = blocker,
		count = count, mesh = mesh,
		mats = {
			gatePylon = mat("checkpointPylon", Palette.PAL.concrete),
			gateFrame = mat("checkpointFrame", Palette.PAL.gunmetal),
			gateHazard = mat("checkpointHazard", Palette.PAL.hazard),
			gateWhite = mat("checkpointStripe", Palette.PAL.white),
			gateLamp = Mtl.basic({color = Palette.PAL.hazard, toneMapped = false}),
		},
	})


static func build_forest_mortar():
	Stage11ForestMortar.ensure_stage11_forest_mortar(root, {pointAtMeter = stage11_forest_point_at_meter, meterAt = stage11_forest_meter_at, count = count})


static func line_between(parent, a, b, material):
	var dx = b.x - a.x
	var dy = b.y - a.y
	var dz = b.z - a.z
	var len_ = Kit.hypot(dx, dy, dz)
	var line = mesh(parent, Geo.cylinder(0.11, 0.11, len_, 5.0), material, (a.x + b.x) / 2.0, (a.y + b.y) / 2.0, (a.z + b.z) / 2.0)
	if Kit.g(Kit.g(line, "quaternion"), "setFromUnitVectors"):
		line.quaternion = Quaternion(Vector3(0.0, 1.0, 0.0), Vector3(dx / len_, dy / len_, dz / len_))
	return line


static func build_parachute():
	var g = Grp.new()
	g.name = "stage11-player-parachute"
	g.visible = false
	var canopy = mesh(g, Geo.sphere(19.0, 14.0, 6.0, 0.0, PI * 2.0, 0.0, PI / 2.0), mat("parachuteCanopy", 0xd8d2bd), 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, false, false)
	canopy.scale = Vector3(1.25, 0.42, 1.0)
	mesh(g, Geo.box(5.5, 0.55, 37.0), mat("parachuteRed", Palette.PAL.hazard), 0.0, -0.1, 0.0, 0.0, 0.0, 0.0, false, false)
	mesh(g, Geo.box(46.0, 0.5, 4.8), mat("parachuteWhite", Palette.PAL.white), 0.0, -0.12, 0.0, 0.0, 0.0, 0.0, false, false)
	var lines = Grp.new()
	g.add(lines)
	var cord = mat("parachuteCord", Palette.PAL.steel)
	var line_count = 0.0
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			for wide in [0.62, 1.0]:
				line_between(lines, {x = sx * 18.0 * wide, y = -1.2, z = sz * 12.0 * wide}, {x = sx * 1.15, y = -20.0, z = sz * 0.8}, cord)
				line_count += 1.0
	var harness = mesh(g, Geo.box(4.5, 2.2, 3.0), mat("parachuteHarness", Palette.PAL.gunmetal), 0.0, -20.5, 0.0)
	root.add(g)
	parachute = {group = g, canopy = canopy, lines = lines, harness = harness, lineCount = line_count}
	count("player-parachute")
	count("suspension-line", line_count)


static func set_stage11_parachute_pose(on, pose = {}):
	if parachute == null:
		return
	parachute.group.visible = not (not on)
	if not on:
		return
	parachute.group.position = Vector3(Kit.or_(Kit.g(pose, "x"), 0.0), Kit.or_(pose.get("feetY"), 0.0) + 32.0, Kit.or_(Kit.g(pose, "z"), 0.0))
	parachute.group.rotation = Vector3(Kit.or_(pose.get("pitch"), 0.0), Kit.or_(pose.get("yaw"), 0.0), Kit.or_(pose.get("roll"), 0.0))
	var flare = maxf(0.0, minf(1.0, Kit.or_(pose.get("flare"), 0.0)))
	parachute.canopy.scale = Vector3(1.25 + flare * 0.06, 0.42 - flare * 0.04, 1.0 + flare * 0.04)


static func set_stage11_forest_exit_marker(on):
	if exit_marker:
		exit_marker.visible = not (not on)


static func reset_stage11_forest_visuals():
	visual_clock = 0.0
	set_stage11_parachute_pose(false)
	set_stage11_forest_exit_marker(false)
	Occlusion.reset_stage_occluders(S11_FOREST_OCC)


static func update_stage11_forest_visuals(dt):
	visual_clock += dt
	CampCommon.pulse_stand_marker(exit_marker, visual_clock * 4.0)
	Occlusion.update_stage_occluders(S11_FOREST_OCC, dt)


static func ensure_stage11_forest_world(parent = Rig.scene):
	if parent == null:
		parent = Rig.scene
	Tex.ground_mode("s11f", "")
	if built:
		return root
	if Cfg.data.campaign.stage11.forestRouteMeters != S11_FOREST_ROUTE_METERS:
		push_error("Stage 11 forest route must remain %s metres" % [Kit.s(S11_FOREST_ROUTE_METERS)])
	built = true
	root = Grp.new()
	root.name = "campaign-stage11-outer-forest"
	parent.add(root)
	build_ground_and_trail()
	build_instanced_forest()
	build_boundary_hedges()
	build_hero_trees_and_cover()
	build_combat_vehicles()
	build_ikn_perimeter()
	build_forest_checkpoints()
	build_forest_mortar()
	build_parachute()
	nav = Nav.make_nav_grid(NAV_BOUNDS.get("x0"), NAV_BOUNDS.get("z0"), 14.0, ceilf((NAV_BOUNDS.get("x1") - NAV_BOUNDS.get("x0")) / 14.0), ceilf((NAV_BOUNDS.get("z1") - NAV_BOUNDS.get("z0")) / 14.0), func(x = null, z = null): return stage11_forest_walk(x, z, 3.5))
	WorldReg.register_campaign_world_root({
		key = STAGE11_FOREST_LIGHTS_KEY, root = root, bounds = Kit.merge([BOUNDS]),
		lightsKey = STAGE11_FOREST_LIGHTS_KEY,
		warmupViews = [S11_FOREST_LANDING, S11_FOREST_ROUTE[3], S11_FOREST_GATE],
	})
	return root
