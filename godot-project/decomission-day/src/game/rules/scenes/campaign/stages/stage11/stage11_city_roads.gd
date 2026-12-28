extends RefCounted

# port dari src/scenes/campaign/stages/stage11/cityRoads.js

const Cfg = preload("res://src/game/engine/cfg.gd")
const Kit = preload("res://src/game/engine/kit.gd")

const FRAME := {w = 671.0, h = 860.0}
const START_PX := {x = 255.0, y = 826.0}
const HQ_PX := {x = 450.0, y = 163.0}
const S11_CITY_SPAN_METERS := 1000.0
const S11_SURFACE_ORIGIN := {x = 5000.0, z = 0.0}
const W := {main = 90.0, sec = 66.0, cross = 50.0, spur = 44.0}
const ISLAND_PX := {RB1 = 20.0, RB2 = 17.0}
const RING_PX := 12.0
const HQ_APRON_PX := 16.5
const S11_CITY_SIDEWALK_METERS := 1.5
const SIDEWALK := S11_CITY_SIDEWALK_METERS * Cfg.CAMP_M
const S11_CITY_SIDEWALK := SIDEWALK
const NODE_PX := {
	S = [255.0, 826.0], A1 = [258.0, 762.0], A2 = [272.0, 700.0], RB1 = [277.0, 648.0],
	A3 = [283.0, 596.0], A4 = [300.0, 540.0], A5 = [322.0, 492.0], A6 = [345.0, 448.0],
	A7 = [372.0, 410.0], A8 = [392.0, 372.0], A9 = [386.0, 330.0], A10 = [388.0, 272.0],
	A11 = [392.0, 212.0], A12 = [424.0, 182.0], HQ = [450.0, 163.0], W1 = [215.0, 640.0],
	W2 = [168.0, 596.0], W3 = [127.0, 542.0], W4 = [104.0, 470.0], W5 = [98.0, 396.0],
	W6 = [108.0, 318.0], W7 = [140.0, 236.0], W8 = [135.0, 190.0], T1 = [200.0, 172.0],
	T2 = [272.0, 181.0], T3 = [330.0, 196.0], X1 = [211.0, 492.0], E1 = [340.0, 668.0],
	E2 = [410.0, 663.0], E3 = [472.0, 645.0], E4 = [528.0, 612.0], E5 = [560.0, 560.0],
	E6 = [594.0, 478.0], E7 = [600.0, 412.0], E8 = [570.0, 350.0], RB2 = [533.0, 291.0],
	N1 = [516.0, 232.0], N2 = [466.0, 212.0], V1 = [490.0, 336.0], V2 = [445.0, 368.0],
	D1 = [645.0, 330.0], D2 = [600.0, 300.0], D3 = [556.0, 742.0], D4 = [545.0, 680.0],
	D5 = [243.0, 296.0], D6 = [280.0, 308.0], D7 = [327.0, 318.0], D8 = [180.0, 745.0],
	D9 = [215.0, 700.0],
}
const EDGE_SPEC := [
	["S", "A1", "main"], ["A1", "A2", "main"], ["A2", "RB1", "main"], ["RB1", "A3", "main"],
	["A3", "A4", "main"], ["A4", "A5", "main"], ["A5", "A6", "main"], ["A6", "A7", "main"],
	["A7", "A8", "main"], ["A8", "A9", "main"], ["A9", "A10", "main"], ["A10", "A11", "main"],
	["A11", "A12", "main"], ["A12", "HQ", "main"], ["RB1", "W1", "sec"], ["W1", "W2", "sec"],
	["W2", "W3", "sec"], ["W3", "W4", "sec"], ["W4", "W5", "sec"], ["W5", "W6", "sec"],
	["W6", "W7", "sec"], ["W7", "W8", "sec"], ["W8", "T1", "sec"], ["T1", "T2", "sec"],
	["T2", "T3", "sec"], ["T3", "A11", "sec"], ["W4", "X1", "cross"], ["X1", "A5", "cross"],
	["RB1", "E1", "sec"], ["E1", "E2", "sec"], ["E2", "E3", "sec"], ["E3", "E4", "sec"],
	["E4", "E5", "sec"], ["E5", "E6", "sec"], ["E6", "E7", "sec"], ["E7", "E8", "sec"],
	["E8", "RB2", "sec"], ["RB2", "N1", "sec"], ["N1", "N2", "sec"], ["N2", "A12", "sec"],
	["RB2", "V1", "cross"], ["V1", "V2", "cross"], ["V2", "A8", "cross"], ["RB2", "D2", "spur"],
	["D2", "D1", "spur"], ["E4", "D4", "spur"], ["D4", "D3", "spur"], ["A9", "D7", "spur"],
	["D7", "D6", "spur"], ["D6", "D5", "spur"], ["A2", "D9", "spur"], ["D9", "D8", "spur"],
]
const BLOCKADE_PX := [
	[138.0, 212.0], [250.0, 175.0], [408.0, 197.0], [445.0, 197.0], [352.0, 324.0], [387.0, 300.0],
	[509.0, 313.0], [383.0, 392.0], [334.0, 470.0], [598.0, 440.0], [260.0, 492.0], [146.0, 570.0],
	[440.0, 655.0],
]
const S11_CITY_START_BACK_UNITS := 40.0
const S11_CITY_START_RENDER_UNITS := 620.0
const MARGIN := 700.0
const CELL := 700.0

static var ANCHOR_PX = null
static var S11_CITY_UNITS_PER_PX = null
static var HQ_APRON_RADIUS = null
static var nodes = null
static var RING_UNITS = null
static var S11_CITY_ROUNDABOUTS = null
static var EDGES = null
static var S11_CITY_EDGES = null
static var S11_CITY_START = null
static var S11_CITY_START_TANGENT = null
static var S11_CITY_HQ = null
static var S11_CITY_HQ_APRON = null
static var S11_CITY_NODES = null
static var node_xs = null
static var node_zs = null
static var S11_CITY_BOUNDS = null
static var EMPTY = null
static var grid = null
static var DEPTH = null
static var S11_CITY_BLOCKADES = null


static func _boot():
	ANCHOR_PX = Kit.hypot(HQ_PX.x - START_PX.x, HQ_PX.y - START_PX.y)
	S11_CITY_UNITS_PER_PX = S11_CITY_SPAN_METERS * Cfg.CAMP_M / ANCHOR_PX
	HQ_APRON_RADIUS = HQ_APRON_PX * S11_CITY_UNITS_PER_PX
	nodes = {}
	for name_ in NODE_PX:
		var coords = NODE_PX[name_]
		var p = P(coords[0], coords[1])
		nodes[name_] = {
			name = name_, x = p.x, z = p.z, px = coords[0], py = coords[1],
			island = Kit.or_(Kit.at(ISLAND_PX, name_), 0.0) * S11_CITY_UNITS_PER_PX,
		}
	RING_UNITS = RING_PX * S11_CITY_UNITS_PER_PX
	var _fn1 = func(name_):
		return {
			id = name_, x = nodes[name_].x, z = nodes[name_].z, inner = nodes[name_].get("island"),
			outer = nodes[name_].get("island") + RING_UNITS, ring = RING_UNITS,
		}
	S11_CITY_ROUNDABOUTS = ISLAND_PX.keys().map(_fn1)
	var _fn2 = func(spec, i):
		var a = spec[0]
		var b = spec[1]
		var kind = spec[2]
		var pa = endpoint(a, b)
		var pb = endpoint(b, a)
		var dx = pb.x - pa.x
		var dz = pb.z - pa.z
		var len_ = Kit.or_(Kit.hypot(dx, dz), 1.0)
		return {
			"index": i, "a": a, "b": b, "kind": kind, "w": W[kind], "ax": pa.x, "az": pa.z, "bx": pb.x,
			"bz": pb.z, "tx": dx / len_, "tz": dz / len_, "len": len_, "yaw": atan2(-dz / len_, dx / len_),
		}
	EDGES = Kit.map_i(EDGE_SPEC, _fn2)
	S11_CITY_EDGES = EDGES.map(func(e): return e)
	S11_CITY_START = {x = nodes.get("S").x, z = nodes.get("S").z}
	var _fn3 = func():
		var dx = nodes.get("A1").x - nodes.get("S").x
		var dz = nodes.get("A1").z - nodes.get("S").z
		var len_ = Kit.or_(Kit.hypot(dx, dz), 1.0)
		return {tx = dx / len_, tz = dz / len_}
	S11_CITY_START_TANGENT = _fn3.call()
	S11_CITY_HQ = {x = nodes.get("HQ").x, z = nodes.get("HQ").z}
	S11_CITY_HQ_APRON = HQ_APRON_RADIUS
	S11_CITY_NODES = Kit.from_entries(Kit.entries(nodes).map(func(entry): return [entry[0], {x = entry[1].x, z = entry[1].z, island = entry[1].get("island")}]))
	node_xs = nodes.values().map(func(n): return n.x)
	node_zs = nodes.values().map(func(n): return n.z)
	S11_CITY_BOUNDS = {
		x0 = Kit.min_of(node_xs) - MARGIN, x1 = Kit.max_of(node_xs) + MARGIN,
		z0 = Kit.min_of(node_zs) - MARGIN, z1 = Kit.max_of(node_zs) + MARGIN,
	}
	EMPTY = []
	grid = {}
	for e in EDGES:
		var pad = e.w + 8.0
		var c0 = floorf((minf(e.get("ax"), e.get("bx")) - pad - S11_CITY_BOUNDS.get("x0")) / CELL)
		var c1 = floorf((maxf(e.get("ax"), e.get("bx")) + pad - S11_CITY_BOUNDS.get("x0")) / CELL)
		var r0 = floorf((minf(e.get("az"), e.get("bz")) - pad - S11_CITY_BOUNDS.get("z0")) / CELL)
		var r1 = floorf((maxf(e.get("az"), e.get("bz")) + pad - S11_CITY_BOUNDS.get("z0")) / CELL)
		var c = c0
		while c <= c1:
			var r = r0
			while r <= r1:
				var k = cell_key(c, r)
				if not grid.has(Kit.nk(k)):
					grid[k] = []
				grid.get(Kit.nk(k)).append(e)
				r += 1.0
			c += 1.0
	var _fn4 = func():
		var d = {S = 0.0}
		var queue = ["S"]
		while queue.size():
			var at = queue.pop_front()
			for spec in EDGE_SPEC:
				var other = spec[1] if Kit.same(spec[0], at) else spec[0] if Kit.same(spec[1], at) else null
				if other == null or Kit.at(d, other) != null:
					continue
				d[other] = d[at] + 1.0
				queue.append(other)
		return d
	DEPTH = _fn4.call()
	var _fn5 = func(anchor, index):
		var p = P(anchor[0], anchor[1])
		var q = stage11_city_nearest_road(p.x, p.z)
		var e = q.get("edge")
		var keep_out = minf(0.45, (e.w + 60.0) / maxf(1.0, e.get("len")))
		var t = maxf(keep_out, minf(1.0 - keep_out, q.get("t")))
		var front = -1.0 if Kit.nn(Kit.at(DEPTH, e.get("a")), 99.0) <= Kit.nn(Kit.at(DEPTH, e.b), 99.0) else 1.0
		return {
			index = index, edge = e.get("index"), kind = e.get("kind"), w = e.w, t = t, front = front,
			depth = minf(Kit.nn(Kit.at(DEPTH, e.get("a")), 99.0), Kit.nn(Kit.at(DEPTH, e.b), 99.0)),
			x = e.get("ax") + (e.get("bx") - e.get("ax")) * t, z = e.get("az") + (e.get("bz") - e.get("az")) * t,
			tx = e.get("tx"), tz = e.get("tz"), yaw = e.get("yaw"), nx = -e.get("tz"), nz = e.get("tx"),
		}
	S11_CITY_BLOCKADES = Kit.map_i(BLOCKADE_PX, _fn5)


static func P(px, py):
	return {
		x = S11_SURFACE_ORIGIN.x + (py - FRAME.get("h") * 0.5) * S11_CITY_UNITS_PER_PX,
		z = S11_SURFACE_ORIGIN.z + (px - FRAME.w * 0.5) * S11_CITY_UNITS_PER_PX,
	}


static func round_at(name_):
	for r in S11_CITY_ROUNDABOUTS:
		if Kit.same(r.get("id"), name_):
			return r
	return null


static func endpoint(name_, other_name):
	var n = nodes[name_]
	var o = nodes[other_name]
	var r = round_at(name_)
	if not r:
		return {x = n.x, z = n.z}
	var dx = o.x - n.x
	var dz = o.z - n.z
	var len_ = Kit.or_(Kit.hypot(dx, dz), 1.0)
	return {x = n.x + dx / len_ * r.get("outer"), z = n.z + dz / len_ * r.get("outer")}


static func start_along(x, z):
	return (x - nodes.get("S").x) * S11_CITY_START_TANGENT.get("tx") + (z - nodes.get("S").z) * S11_CITY_START_TANGENT.get("tz")


static func past_start_cut(x, z, r = 0.0):
	if r == null:
		r = 0.0
	if pow(x - nodes.get("S").x, 2.0) + pow(z - nodes.get("S").z, 2.0) > pow(S11_CITY_START_RENDER_UNITS + 400.0, 2.0):
		return false
	return start_along(x, z) < -S11_CITY_START_BACK_UNITS + r


static func cell_key(c, r):
	return c * 8192.0 + r


static func candidates(x, z):
	var c = floorf((x - S11_CITY_BOUNDS.get("x0")) / CELL)
	var r = floorf((z - S11_CITY_BOUNDS.get("z0")) / CELL)
	return Kit.or_(grid.get(Kit.nk(cell_key(c, r))), EMPTY)


static func seg_project(x, z, e):
	var dx = e.get("bx") - e.get("ax")
	var dz = e.get("bz") - e.get("az")
	var den = dx * dx + dz * dz
	var t = maxf(0.0, minf(1.0, float((x - e.get("ax")) * dx + (z - e.get("az")) * dz) / den)) if den > 1.0e-9 else 0.0
	var px = e.get("ax") + dx * t
	var pz = e.get("az") + dz * t
	return {d2 = pow(x - px, 2.0) + pow(z - pz, 2.0), t = t, x = px, z = pz}


static func stage11_city_island_hit(x, z, r = 0.0):
	if r == null:
		r = 0.0
	for r2 in S11_CITY_ROUNDABOUTS:
		if pow(x - r2.x, 2.0) + pow(z - r2.z, 2.0) <= pow(r2.get("inner") + r, 2.0):
			return true
	return false


static func in_ring(x, z, r):
	for r2 in S11_CITY_ROUNDABOUTS:
		var d = Kit.hypot(x - r2.x, z - r2.z)
		if d >= r2.get("inner") + r and d <= r2.get("outer") + SIDEWALK - r:
			return true
	return false


static func in_apron(x, z, r):
	var reach = maxf(1.0, HQ_APRON_RADIUS - r)
	return pow(x - S11_CITY_HQ.x, 2.0) + pow(z - S11_CITY_HQ.z, 2.0) <= reach * reach


static func in_road(x: float, z: float, r: float, skip = null) -> bool:
	for e: Dictionary in candidates(x, z):
		if skip != null and is_same(e, skip):
			continue
		var ax: float = e.ax
		var az: float = e.az
		var dx: float = e.bx - ax
		var dz: float = e.bz - az
		var den := dx * dx + dz * dz
		var t := clampf(((x - ax) * dx + (z - az) * dz) / den, 0.0, 1.0) if den > 1e-9 else 0.0
		var ox := x - ax - dx * t
		var oz := z - az - dz * t
		var reach := maxf(6.0, e.w + SIDEWALK - r)
		if ox * ox + oz * oz <= reach * reach:
			return true
	return false


static func stage11_city_walk(x = null, z = null, r = 0.0):
	if r == null:
		r = 0.0
	var b = S11_CITY_BOUNDS
	if x < b.get("x0") + r or x > b.get("x1") - r or z < b.get("z0") + r or z > b.get("z1") - r:
		return false
	if stage11_city_island_hit(x, z, r):
		return false
	if past_start_cut(x, z, r):
		return false
	return in_apron(x, z, r) or in_ring(x, z, r) or in_road(x, z, r)


static func stage11_city_walk_except(skip, x, z, r = 0.0):
	if stage11_city_island_hit(x, z, r):
		return false
	var edge = skip if skip and skip.get("tx") != null else null
	var ring = skip.get("ring") if skip and skip.get("ring") is String else null
	var apron = not (not (skip and skip.get("apron")))
	if not apron and in_apron(x, z, r):
		return true
	for r2 in S11_CITY_ROUNDABOUTS:
		if Kit.same(r2.get("id"), ring):
			continue
		var d = Kit.hypot(x - r2.x, z - r2.z)
		if d >= r2.get("inner") + r and d <= r2.get("outer") + SIDEWALK - r:
			return true
	return in_road(x, z, r, edge)


static func stage11_city_nearest_road(x, z):
	var best = null
	var list = candidates(x, z)
	var scan = list if list.size() else EDGES
	for e in scan:
		var q = seg_project(x, z, e)
		if best == null or q.get("d2", NAN) < best.get("d2", NAN):
			best = {d2 = q.get("d2"), t = q.get("t"), x = q.x, z = q.z, edge = e, w = e.w}
	return best


static func stage11_city_road_clearance(x, z):
	var best = INF
	for e in EDGES:
		best = minf(best, sqrt(seg_project(x, z, e).get("d2")) - e.w - SIDEWALK)
	for r in S11_CITY_ROUNDABOUTS:
		best = minf(best, Kit.hypot(x - r.x, z - r.z) - r.get("outer") - SIDEWALK)
	best = minf(best, Kit.hypot(x - S11_CITY_HQ.x, z - S11_CITY_HQ.z) - HQ_APRON_RADIUS)
	return best


static func stage11_city_island_seg_blocked(x0, z0, x1, z1):
	var dx = x1 - x0
	var dz = z1 - z0
	var den = dx * dx + dz * dz
	for r in S11_CITY_ROUNDABOUTS:
		var t = maxf(0.0, minf(1.0, ((r.x - x0) * dx + (r.z - z0) * dz) / den)) if den > 1.0e-9 else 0.0
		var px = x0 + dx * t
		var pz = z0 + dz * t
		if pow(px - r.x, 2.0) + pow(pz - r.z, 2.0) <= r.get("inner") * r.get("inner"):
			return true
	return false


static func stage11_city_project_to_road(x = null, z = null, radius = 4.0):
	if radius == null:
		radius = 4.0
	if stage11_city_walk(x, z, radius):
		return {x = x, z = z}
	var q = stage11_city_nearest_road(x, z)
	if q == null:
		return {x = S11_CITY_START.x, z = S11_CITY_START.z}
	var dx = x - q.x
	var dz = z - q.z
	var d = Kit.hypot(dx, dz)
	if d < 0.000001:
		return {x = q.x, z = q.z}
	var reach = maxf(6.0, q.w + SIDEWALK - radius - 0.5)
	var p = {x = q.x + dx * reach / d, z = q.z + dz * reach / d}
	return p if stage11_city_walk(p.x, p.z, radius) else {x = q.x, z = q.z}


static func capsule_perimeter(ax, az, bx, bz, off, sample):
	var dx = bx - ax
	var dz = bz - az
	var len_ = Kit.or_(Kit.hypot(dx, dz), 1.0)
	var tx = float(dx) / len_
	var tz = float(dz) / len_
	var nx = -tz
	var nz = tx
	var arc = PI * off
	var total = 2.0 * len_ + 2.0 * arc
	var steps = maxf(8.0, floorf(total / sample + 0.5))
	var pts = []
	for i in Kit.count(steps):
		var u = i / steps * total
		if u < len_:
			pts.append({x = ax + tx * u + nx * off, z = az + tz * u + nz * off, nx = -nx, nz = -nz})
			continue
		u -= len_
		if u < arc:
			var a0 = atan2(nz, nx) - float(u) / off
			pts.append({x = bx + cos(a0) * off, z = bz + sin(a0) * off, nx = -cos(a0), nz = -sin(a0)})
			continue
		u -= arc
		if u < len_:
			pts.append({x = bx - tx * u - nx * off, z = bz - tz * u - nz * off, nx = nx, nz = nz})
			continue
		u -= len_
		var a1 = atan2(-nz, -nx) - float(u) / off
		pts.append({x = ax + cos(a1) * off, z = az + sin(a1) * off, nx = -cos(a1), nz = -sin(a1)})
	return pts


static func circle_perimeter(cx, cz, r, sample):
	var steps = maxf(24.0, floorf(2.0 * PI * r / sample + 0.5))
	var pts = []
	for i in Kit.count(steps):
		var a = i / steps * PI * 2.0
		pts.append({x = cx + cos(a) * r, z = cz + sin(a) * r, nx = -cos(a), nz = -sin(a)})
	return pts


static func simplify(pts, tol):
	if Kit.len_of(pts) < 3.0:
		return pts
	var out = [pts[0]]
	for i in range(1, Kit.count(Kit.len_of(pts) - 1.0)):
		var a = out[out.size() - 1]
		var b = pts[i]
		var c = pts[i + 1]
		var dx = c.x - a.x
		var dz = c.z - a.z
		var len_ = Kit.hypot(dx, dz)
		var dev = absf((b.x - a.x) * dz - (b.z - a.z) * dx) / len_ if len_ > 0.000001 else 0.0
		if dev > tol:
			out.append(b)
	out.append(pts[Kit.len_of(pts) - 1])
	return out


static func stage11_city_crossing_asphalt(edge_index, x, z, pad = 1.0):
	for e in EDGES:
		if e.get("index") == edge_index:
			continue
		if seg_project(x, z, e).get("d2", NAN) <= pow(e.w - pad, 2.0):
			return true
	for r in S11_CITY_ROUNDABOUTS:
		var r2 = r.get("outer") + SIDEWALK - pad
		if pow(x - r.x, 2.0) + pow(z - r.z, 2.0) <= r2 * r2:
			return true
	var a = HQ_APRON_RADIUS - pad
	if pow(x - nodes.get("HQ").x, 2.0) + pow(z - nodes.get("HQ").z, 2.0) <= a * a:
		return true
	return false


static func stage11_city_roundabout_mouths():
	var out = []
	for r in S11_CITY_ROUNDABOUTS:
		for e in EDGES:
			var at = 1.0 if e.get("a") == r.get("id") else -1.0 if e.get("b") == r.get("id") else 0.0
			if not at:
				continue
			out.append({
				id = r.get("id"), x = r.x, z = r.z, w = e.w, edge = e.get("index"), ux = e.get("tx") * at,
				uz = e.get("tz") * at, radius = r.get("outer") + SIDEWALK,
			})
	return out


static func stitch_runs(runs, radius):
	var ends = []
	for r in runs:
		if Kit.truthy(r.get("closed")):
			continue
		ends.append_array([{r = r, head = true}, {r = r, head = false}])
	var used = {}
	var joined = 0.0
	var at = func(e): return e.r.get("pts")[0] if e.get("head") else e.r.get("pts")[e.r.get("pts").size() - 1]
	for i in ends.size():
		if used.has(Kit.nk(i)):
			continue
		var pa = at.call(ends[i])
		var best = -1.0
		var bd = radius * radius
		for j in ends.size():
			if j == i or used.has(Kit.nk(j)) or ends[j].r == ends[i].r:
				continue
			var pb = at.call(ends[j])
			var d = pow(pa.x - pb.x, 2.0) + pow(pa.z - pb.z, 2.0)
			if d < bd:
				bd = d
				best = j
		if best < 0.0:
			continue
		var pb = at.call(ends[best])
		var mx = (pa.x + pb.x) * 0.5
		var mz = (pa.z + pb.z) * 0.5
		if stage11_city_walk(mx, mz, 4.0):
			continue
		var na = {x = mx, z = mz, nx = pa.get("nx"), nz = pa.get("nz")}
		var nb = {x = mx, z = mz, nx = pb.get("nx"), nz = pb.get("nz")}
		if ends[i].get("head"):
			ends[i].r.get("pts").push_front(na)
		else:
			ends[i].r.get("pts").append(na)
		if ends[best].get("head"):
			ends[best].r.get("pts").push_front(nb)
		else:
			ends[best].r.get("pts").append(nb)
		ends[i].r.panels += 1.0
		ends[best].r.panels += 1.0
		used[i] = true
		used[best] = true
		joined += 1.0
	for i in ends.size():
		if used.has(Kit.nk(i)):
			continue
		var pa = at.call(ends[i])
		var best = -1.0
		var bd = radius * radius
		for j in ends.size():
			if j == i or ends[j].r == ends[i].r:
				continue
			var pb = at.call(ends[j])
			var d = pow(pa.x - pb.x, 2.0) + pow(pa.z - pb.z, 2.0)
			if d < bd:
				bd = d
				best = j
		if best < 0.0:
			continue
		var pb = at.call(ends[best])
		var mx = (pa.x + pb.x) * 0.5
		var mz = (pa.z + pb.z) * 0.5
		if stage11_city_walk(mx, mz, 4.0):
			continue
		var np = {x = pb.x, z = pb.z, nx = pa.get("nx"), nz = pa.get("nz")}
		if ends[i].get("head"):
			ends[i].r.get("pts").push_front(np)
		else:
			ends[i].r.get("pts").append(np)
		ends[i].r.panels += 1.0
		used[i] = true
		joined += 1.0
	return joined


static func stage11_city_fence_runs(sample = 10.0, tol = 0.6):
	var runs = []
	var eps = 0.75
	var on = -0.05
	var emit = func(kind, meta, perimeter):
		var keep = perimeter.map(func(p): return stage11_city_walk(p.x, p.z, on) and not stage11_city_walk_except(meta.get("skip"), p.x, p.z, eps))
		if not keep.any(Kit.truthy):
			return
		var n = Kit.len_of(perimeter)
		if keep.all(Kit.truthy):
			var pts = simplify(Kit.list(perimeter) + [perimeter[0]], tol)
			runs.append(Kit.merge([{kind = kind}, meta, {closed = true, pts = pts, panels = pts.size() - 1.0}]))
			return
		var start = Kit.index_of(keep, false)
		var i = 0.0
		while i < n:
			var at = fmod(start + 1.0 + i, n)
			if not Kit.at(keep, at):
				i += 1.0
				continue
			var pts = []
			while i < n and Kit.at(keep, fmod(start + 1.0 + i, n)):
				pts.append(perimeter[fmod(start + 1.0 + i, n)])
				i += 1.0
			if pts.size() < 2.0:
				continue
			var simple = simplify(pts, tol)
			runs.append(Kit.merge([{kind = kind}, meta, {closed = false, pts = simple, panels = simple.size() - 1.0}]))
	for e in EDGES:
		emit.call("road", {edge = e.get("index"), ring = null, skip = e}, capsule_perimeter(e.get("ax"), e.get("az"), e.get("bx"), e.get("bz"), e.w + SIDEWALK, sample))
	for r in S11_CITY_ROUNDABOUTS:
		emit.call("ring", {edge = -1.0, ring = r.get("id"), skip = {ring = r.get("id")}}, circle_perimeter(r.x, r.z, r.get("outer") + SIDEWALK, sample))
	emit.call("apron", {edge = -1.0, ring = null, skip = {apron = true}}, circle_perimeter(S11_CITY_HQ.x, S11_CITY_HQ.z, HQ_APRON_RADIUS, sample))
	var e0 = EDGES[0]
	var off = e0.w + SIDEWALK
	var t = S11_CITY_START_TANGENT
	var cx = S11_CITY_START.x - t.get("tx") * S11_CITY_START_BACK_UNITS
	var cz = S11_CITY_START.z - t.get("tz") * S11_CITY_START_BACK_UNITS
	var bn = {x = -t.get("tz"), z = t.get("tx")}
	var cut = []
	var cut_steps = maxf(2.0, floorf(2.0 * off / sample + 0.5))
	for i in Kit.count(cut_steps, true):
		var u = -off + 2.0 * off * (i / cut_steps)
		cut.append({x = cx + bn.x * u, z = cz + bn.z * u, nx = t.get("tx"), nz = t.get("tz")})
	runs.append({kind = "start-cut", edge = 0.0, ring = null, closed = false, pts = cut, panels = cut.size() - 1.0})
	stitch_runs(runs, 90.0)
	return runs
