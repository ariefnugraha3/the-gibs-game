extends RefCounted

# port dari src/scenes/campaign/stages/stage11/surfaceWorld.js

const Batch = preload("res://src/game/engine/batch.gd")
const Cfg = preload("res://src/game/engine/cfg.gd")
const Coll = preload("res://src/game/engine/coll.gd")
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
const Stage11CityBlockades = preload("res://src/game/rules/scenes/campaign/stages/stage11/stage11_city_blockades.gd")
const Stage11CityRoads = preload("res://src/game/rules/scenes/campaign/stages/stage11/stage11_city_roads.gd")
const Stage11WeaponVehicles = preload("res://src/game/rules/scenes/campaign/stages/stage11/stage11_weapon_vehicles.gd")
const Stage7RoadVehicles = preload("res://src/game/rules/scenes/campaign/stages/stage7/stage7_road_vehicles.gd")
const Tex = preload("res://src/game/engine/tex.gd")
const WorldReg = preload("res://src/game/engine/world_reg.gd")

const STAGE11_SURFACE_LIGHTS_KEY := "campaign-11-surface"
const S11_SURFACE_OCC := "campaign-11-surface"
const ROAD_TOP := 0.0
const MARK_Y := 0.3
const PAVE_TOP := -0.3
const SURF_STEP := 26.0
const GROUND_Y := -1.6
const FENCE_SAMPLE := 10.0
const FENCE_TOL := 0.6
const POST_SPACING := 30.0
const FENCE_H := 11.0
const CHUNK := 1400.0
const TRAFFIC_CHUNK := 2800.0
const GIVE_WAY_THICK := 5.0
const GIVE_WAY_SETBACK := 5.0
const TRAFFIC_TYPES := [
	"sedan", "sedan", "suv", "pickup", "bus", "suv", "sedan", "container-truck", "sedan", "dump-truck",
	"suv", "tanker-truck",
]
const ARCHETYPES := [
	"civic-palace", "cultural-hall", "garden-tower", "ministry", "transit-hub", "skybridge",
	"water-garden", "colonnade", "forest-terrace", "civic-spire",
]

static var S11_SURFACE_START = null
static var S11_CITY_HEADQUARTERS = null
static var HQ_APPROACH = null
static var HQ_GATE_OFFSET = null
static var S11_DESCENT = null
static var BOUNDS = null
static var SIDEWALK = null
static var built = null
static var root = null
static var nav = null
static var descent_door = null
static var raw_meshes = null
static var welded_meshes = null
static var occluder_count = null
static var tree_count = null
static var instanced_nodes = null
static var fence_run_count = null
static var fence_panel_count = null
static var fence_inside_violations = null
static var fence_loose_ends = null
static var fence_runs = null
static var fence_posts = null
static var building_on_road_violations = null
static var start_stub_meters = null
static var traffic_rejected = null
static var traffic_pending = null
static var traffic_chunks = null
static var traffic_records = null
static var blockers = null
static var clusters = null
static var chunk_stats = null
static var semantic = null
static var lights = null
static var mats = null
static var blocker_index = null
static var stage11_surface_walk = null
static var stage11_surface_hits_blocker = null
static var traffic_mats = null


static func _boot():
	S11_SURFACE_START = Kit.merge([Stage11CityRoads.S11_CITY_START])
	S11_CITY_HEADQUARTERS = Kit.merge([Stage11CityRoads.S11_CITY_HQ])
	var _fn1 = func():
		var a = Stage11CityRoads.S11_CITY_NODES.get("A12")
		var b = Stage11CityRoads.S11_CITY_HQ
		var dx = b.x - a.x
		var dz = b.z - a.z
		var len_ = Kit.or_(Kit.hypot(dx, dz), 1.0)
		return {tx = dx / len_, tz = dz / len_, yaw = atan2(-dz / len_, dx / len_)}
	HQ_APPROACH = _fn1.call()
	HQ_GATE_OFFSET = Stage11CityRoads.S11_CITY_HQ_APRON * 0.72
	S11_DESCENT = {
		x = Stage11CityRoads.S11_CITY_HQ.x + HQ_APPROACH.get("tx") * HQ_GATE_OFFSET,
		z = Stage11CityRoads.S11_CITY_HQ.z + HQ_APPROACH.get("tz") * HQ_GATE_OFFSET,
	}
	BOUNDS = Stage11CityRoads.S11_CITY_BOUNDS
	SIDEWALK = Stage11CityRoads.S11_CITY_SIDEWALK
	built = false
	root = null
	nav = null
	descent_door = null
	raw_meshes = 0.0
	welded_meshes = 0.0
	occluder_count = 0.0
	tree_count = 0.0
	instanced_nodes = 0.0
	fence_run_count = 0.0
	fence_panel_count = 0.0
	fence_inside_violations = 0.0
	fence_loose_ends = 0.0
	fence_runs = []
	fence_posts = []
	building_on_road_violations = 0.0
	start_stub_meters = 0.0
	traffic_rejected = 0.0
	traffic_pending = []
	traffic_chunks = null
	traffic_records = []
	blockers = []
	clusters = []
	chunk_stats = []
	semantic = {}
	lights = []
	mats = {}
	blocker_index = null
	stage11_surface_walk = Stage11CityRoads.stage11_city_walk
	stage11_surface_hits_blocker = point_blocked
	traffic_mats = {}


static func seg(span):
	return maxf(1.0, floorf(absf(span) / SURF_STEP + 0.5))


static func ground_quad(len_, wide):
	var g = Geo.plane(len_, wide, seg(len_), seg(wide))
	g.rotate_x(-PI / 2.0)
	return g


static func ground_disc(inner, outer, theta = 32.0):
	var g = Geo.ring(inner, outer, theta, seg(outer - inner))
	g.rotate_x(-PI / 2.0)
	return g


static func material(name_, color, opts = {}):
	if not Kit.at(mats, name_):
		mats[name_] = Mtl.lambert({
			color = color, emissive = Kit.or_(Kit.g(opts, "emissive"), 0.0),
			emissiveIntensity = minf(Palette.EMISSIVE_MAX, Kit.or_(opts.get("emissiveIntensity"), 0.0)),
			transparent = not (not opts.get("transparent")),
			opacity = 1.0 if Kit.g(opts, "opacity") == null else opts.get("opacity"),
			depthWrite = true if opts.get("depthWrite") == null else not (not opts.get("depthWrite")),
			flatShading = true if opts.get("flatShading") == null else not (not opts.get("flatShading")),
		})
	return mats[name_]


static func hash_(i, salt = 0.0):
	var n = Kit.imul(Kit.bxor(i + 11.0, Kit.imul(salt + 7.0, 0x9e3779b1)), 0x85ebca6b)
	n = Kit.bxor(n, Kit.ushr(n, 16.0))
	n = Kit.imul(n, 0xc2b2ae35)
	n = Kit.bxor(n, Kit.ushr(n, 13.0))
	return Kit.u32(n) / 4294967296.0


static func count(kind = null, n = 1.0):
	if n == null:
		n = 1.0
	semantic[kind] = Kit.or_(semantic.get(Kit.nk(kind)), 0.0) + n


static func mesh(parent = null, geo = null, mat = null, x = null, y = null, z = null, rx = 0.0, ry = 0.0, rz = 0.0, cast = false, receive = false):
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
	var m = Msh.new(geo, mat)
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
	var box = {
		x = x, z = z, hx = hx, hz = hz, top = top, axx = c, axz = -s, azx = s, azz = c,
		rad = Kit.hypot(hx, hz), standable = false, yaw = yaw, kind = kind,
	}
	blockers.append(box)
	return box


static func near_blockers(x, z, r, moving):
	return blocker_index.gather.call(x, z, r, moving) if blocker_index != null else Coll.near_at(blockers, x, z, r)


static func point_blocked(x = null, z = null, r = 0.0):
	if r == null:
		r = 0.0
	for b in near_blockers(x, z, r, false):
		var dx = x - b.x
		var dz = z - b.z
		if absf(dx * b.get("axx") + dz * b.get("axz")) <= b.get("hx") + r and absf(dx * b.get("azx") + dz * b.get("azz")) <= b.get("hz") + r:
			return true
	return false


static func seg_box(x0, z0, x1, z1, b):
	var dx = x1 - x0
	var dz = z1 - z0
	var steps = maxf(2.0, ceilf(Kit.hypot(dx, dz) / 8.0))
	for i in Kit.count(steps, true):
		var t = i / steps
		var x = x0 + dx * t
		var z = z0 + dz * t
		var qx = x - b.x
		var qz = z - b.z
		if absf(qx * b.get("axx") + qz * b.get("axz")) <= b.get("hx", NAN) and absf(qx * b.get("azx") + qz * b.get("azz")) <= b.get("hz", NAN):
			return true
	return false


static func stage11_surface_resolve(pos = null, radius = null, feet_y = 0.0):
	if feet_y == null:
		feet_y = 0.0
	Coll.resolve_blockers(pos, radius, feet_y, near_blockers(pos.x, pos.z, radius, true))
	Stage11CityBlockades.stage11_city_gate_resolve(pos, radius, feet_y)


static func stage11_surface_seg_blocked(x0 = null, z0 = null, x1 = null, z1 = null, _a4 = null):
	if Stage11CityRoads.stage11_city_island_seg_blocked(x0, z0, x1, z1):
		return true
	var half = Kit.hypot(x1 - x0, z1 - z0) * 0.5
	var list = near_blockers((x0 + x1) * 0.5, (z0 + z1) * 0.5, half, false)
	for b in list:
		if b.get("kind") != "combat-vehicle" and seg_box(x0, z0, x1, z1, b):
			return true
	return false


static func stage11_surface_ground_height(_a0 = null, _a1 = null, _a2 = null):
	return 0.0


static func stage11_surface_nav():
	return nav


static func build_ground():
	var g = Grp.new()
	mesh(g, Geo.plane(BOUNDS.get("x1") - BOUNDS.get("x0"), BOUNDS.get("z1") - BOUNDS.get("z0")), material("cityGround", 0x40563a), (BOUNDS.get("x0") + BOUNDS.get("x1")) * 0.5, GROUND_Y, (BOUNDS.get("z0") + BOUNDS.get("z1")) * 0.5, -PI / 2.0, 0.0, 0.0, false, true)
	for i in 46:
		var x = BOUNDS.get("x0") + 300.0 + hash_(i, 3.0) * (BOUNDS.get("x1") - BOUNDS.get("x0") - 600.0)
		var z = BOUNDS.get("z0") + 300.0 + hash_(i, 4.0) * (BOUNDS.get("z1") - BOUNDS.get("z0") - 600.0)
		if Stage11CityRoads.stage11_city_road_clearance(x, z) < 120.0:
			continue
		mesh(g, Geo.plane(240.0 + hash_(i, 5.0) * 360.0, 200.0 + hash_(i, 6.0) * 320.0), material("cityGrade-%s" % [Kit.s(fmod(i, 3.0))], 0x4b5f3d if fmod(i, 3.0) == 0.0 else 0x38502f if fmod(i, 3.0) == 1.0 else 0x55643f), x, GROUND_Y + 0.4, z, -PI / 2.0, 0.0, hash_(i, 7.0) * PI, false, false)
		count("ground-grade")
	welded_meshes += Batch.add_merged_static_shadow_aware(root, [g]).size()


static func draw_span(e):
	var r_a = Kit.find(Stage11CityRoads.S11_CITY_ROUNDABOUTS, func(r): return r.get("id") == e.get("a"))
	var r_b = Kit.find(Stage11CityRoads.S11_CITY_ROUNDABOUTS, func(r): return r.get("id") == e.get("b"))
	var ax = e.get("ax") - e.get("tx") * r_a.get("ring") if r_a else e.get("ax")
	var az = e.get("az") - e.get("tz") * r_a.get("ring") if r_a else e.get("az")
	var bx = e.get("bx") + e.get("tx") * r_b.get("ring") if r_b else e.get("bx")
	var bz = e.get("bz") + e.get("tz") * r_b.get("ring") if r_b else e.get("bz")
	return {"ax": ax, "az": az, "bx": bx, "bz": bz, "len": Kit.hypot(bx - ax, bz - az)}


static func mark_crosses(e, px, pz, half):
	for s in [0.0, half, -half]:
		if Stage11CityRoads.stage11_city_crossing_asphalt(e.get("index"), px + e.get("tx") * s, pz + e.get("tz") * s):
			return true
	return false


static func build_roads():
	var g = Grp.new()
	var asphalt = material("cityAsphalt", 0x2f3538)
	var lane = material("cityLane", 0xb3ac97)
	var edge_line = material("cityEdgeLine", 0x9aa093)
	var pave = material("citySidewalk", 0x8b8a80)
	for e in Stage11CityRoads.S11_CITY_EDGES:
		var d = draw_span(e)
		mesh(g, ground_quad(d.get("len"), e.w * 2.0), asphalt, (d.get("ax") + d.get("bx")) * 0.5, ROAD_TOP, (d.get("az") + d.get("bz")) * 0.5, 0.0, e.get("yaw"), 0.0, false, true)
		for side in [-1.0, 1.0]:
			mesh(g, ground_quad(d.get("len"), SIDEWALK), pave, (d.get("ax") + d.get("bx")) * 0.5 + -e.get("tz") * side * (e.w + SIDEWALK * 0.5), PAVE_TOP, (d.get("az") + d.get("bz")) * 0.5 + e.get("tx") * side * (e.w + SIDEWALK * 0.5), 0.0, e.get("yaw"), 0.0, false, true)
		var dashes = maxf(1.0, floorf(d.get("len") / 90.0))
		for i in Kit.count(dashes):
			var t = (i + 0.5) / dashes
			var px = d.get("ax") + (d.get("bx") - d.get("ax")) * t
			var pz = d.get("az") + (d.get("bz") - d.get("az")) * t
			if mark_crosses(e, px, pz, 19.0):
				continue
			mesh(g, Geo.box(38.0, 0.5, 2.4), lane, px, MARK_Y, pz, 0.0, e.get("yaw"), 0.0, false, false)
		var steps = maxf(1.0, floorf(d.get("len") / 44.0 + 0.5))
		var half = d.get("len") / steps * 0.5
		for side in [-1.0, 1.0]:
			for i in Kit.count(steps):
				var t = (i + 0.5) / steps
				var px = d.get("ax") + (d.get("bx") - d.get("ax")) * t + -e.get("tz") * side * (e.w - 7.0)
				var pz = d.get("az") + (d.get("bz") - d.get("az")) * t + e.get("tx") * side * (e.w - 7.0)
				if mark_crosses(e, px, pz, half):
					continue
				mesh(g, Geo.box(d.get("len") / steps + 0.4, 0.5, 2.2), edge_line, px, MARK_Y, pz, 0.0, e.get("yaw"), 0.0, false, false)
		count("road-segment")
	for name_ in Stage11CityRoads.S11_CITY_NODES:
		var n = Stage11CityRoads.S11_CITY_NODES[name_]
		if n.get("island"):
			continue
		var w = 0.0
		for e in Stage11CityRoads.S11_CITY_EDGES:
			if e.get("a") == name_ or e.get("b") == name_:
				w = maxf(w, e.w)
		if not w:
			continue
		mesh(g, ground_disc(0.01, w + SIDEWALK, 28.0), pave, n.x, PAVE_TOP, n.z, 0.0, 0.0, 0.0, false, true)
		mesh(g, ground_disc(0.01, w, 28.0), asphalt, n.x, ROAD_TOP, n.z, 0.0, 0.0, 0.0, false, true)
		count("junction-cap")
	for r in Stage11CityRoads.S11_CITY_ROUNDABOUTS:
		mesh(g, ground_disc(r.get("outer"), r.get("outer") + SIDEWALK, 40.0), pave, r.x, PAVE_TOP, r.z, 0.0, 0.0, 0.0, false, true)
		mesh(g, ground_disc(r.get("inner"), r.get("outer"), 40.0), asphalt, r.x, ROAD_TOP, r.z, 0.0, 0.0, 0.0, false, true)
		mesh(g, ground_disc(r.get("inner") + 26.0, r.get("inner") + 28.4, 40.0), lane, r.x, MARK_Y, r.z, 0.0, 0.0, 0.0, false, false)
		count("roundabout-carriageway")
	for m in Stage11CityRoads.stage11_city_roundabout_mouths():
		var r = m.get("radius") + GIVE_WAY_SETBACK
		mesh(g, Geo.box(GIVE_WAY_THICK, 0.5, m.w * 2.0 - 10.0), lane, m.x + m.get("ux") * r, MARK_Y, m.z + m.get("uz") * r, 0.0, atan2(-m.get("uz"), m.get("ux")), 0.0, false, false)
		count("roundabout-give-way")
	mesh(g, ground_disc(0.01, Stage11CityRoads.S11_CITY_HQ_APRON, 28.0), material("cityApron", 0x3a4043), Stage11CityRoads.S11_CITY_HQ.x, ROAD_TOP, Stage11CityRoads.S11_CITY_HQ.z, 0.0, 0.0, 0.0, false, true)
	count("headquarters-apron")
	welded_meshes += Batch.add_merged_static_shadow_aware(root, [g]).size()


static func build_boundary():
	var runs = Stage11CityRoads.stage11_city_fence_runs(FENCE_SAMPLE, FENCE_TOL)
	var clear = Cfg.data.player.radius
	fence_run_count = runs.size()
	fence_runs.clear()
	var chunks = {}
	var rail = material("cityFenceRail", Palette.PAL.steel)
	var post = material("cityFencePost", Palette.PAL.gunmetal)
	var kerb = material("cityKerb", Palette.PAL.concrete)
	var pave = material("citySidewalk", 0x8b8a80)
	var chunk_for = func(x, z):
		var k = "%s|" % [Kit.s(floorf((x - BOUNDS.get("x0")) / CHUNK))] + "%s" % [Kit.s(floorf((z - BOUNDS.get("z0")) / CHUNK))]
		var c = chunks.get(k)
		if not c:
			c = Grp.new()
			chunks[k] = c
		return c
	for run in runs:
		fence_panel_count += run.get("panels")
		fence_runs.append({
			kind = run.get("kind"), panels = run.get("panels"),
			pts = run.get("pts").map(func(p): return {x = p.x, z = p.z, nx = p.get("nx"), nz = p.get("nz")}),
		})
		var barrier = run.get("kind") == "start-cut"
		for i in Kit.count(run.get("pts").size() - 1.0):
			var a = run.get("pts")[i]
			var b = run.get("pts")[i + 1]
			var dx = b.x - a.x
			var dz = b.z - a.z
			var len_ = Kit.hypot(dx, dz)
			if len_ < 0.5:
				continue
			var yaw = atan2(-dz, dx)
			var mx = (a.x + b.x) * 0.5
			var mz = (a.z + b.z) * 0.5
			var ix = (a.get("nx") + b.get("nx")) * 0.5
			var iz = (a.get("nz") + b.get("nz")) * 0.5
			var il = Kit.or_(Kit.hypot(ix, iz), 1.0)
			ix /= float(il)
			iz /= float(il)
			var chunk = chunk_for.call(mx, mz)
			var head = 0.4
			var tail = 0.4
			var span = len_ + head + tail
			var cx = mx + (tail - head) * 0.5 * (dx / len_)
			var cz = mz + (tail - head) * 0.5 * (dz / len_)
			if not barrier:
				mesh(chunk, ground_quad(span, SIDEWALK), pave, cx + ix * SIDEWALK * 0.5, PAVE_TOP, cz + iz * SIDEWALK * 0.5, 0.0, yaw, 0.0, false, true)
				mesh(chunk, Geo.box(span, 1.0, 1.9), kerb, cx + ix * SIDEWALK, ROAD_TOP + 0.2, cz + iz * SIDEWALK, 0.0, yaw, 0.0, false, false)
			for y in [4.6, 8.6]:
				mesh(chunk, Geo.box(span, 1.5, 1.6), rail, cx, y, cz, 0.0, yaw, 0.0, false, false)
		var carry = 0.0
		for i in Kit.count(run.get("pts").size() - 1.0):
			var a = run.get("pts")[i]
			var b = run.get("pts")[i + 1]
			var len_ = Kit.hypot(b.x - a.x, b.z - a.z)
			var d = carry
			var _go1 = false
			while true:
				if _go1:
					d += POST_SPACING
				_go1 = true
				if not (d < len_):
					break
				var t = d / len_
				var px = a.x + (b.x - a.x) * t
				var pz = a.z + (b.z - a.z) * t
				if Stage11CityRoads.stage11_city_walk(px, pz, clear):
					continue
				mesh(chunk_for.call(px, pz), Geo.box(2.4, FENCE_H, 2.4), post, px, FENCE_H * 0.5, pz, 0.0, 0.0, 0.0, false, false)
				fence_posts.append({x = px, z = pz})
				if Stage11CityRoads.stage11_city_walk(px, pz, clear):
					fence_inside_violations += 1.0
			carry = fmod(carry - len_, POST_SPACING)
			if carry < 0.0:
				carry += POST_SPACING
		count("boundary-fence-run")
	for id in chunks:
		var chunk = chunks[id]
		var out_nodes = Batch.add_merged_static_shadow_aware(root, [chunk])
		welded_meshes += out_nodes.size()
		chunk_stats.append({id = "boundary-%s" % [Kit.s(id)], batches = out_nodes.size()})
	fence_loose_ends = count_loose_ends(runs)


static func count_loose_ends(runs):
	var seg_dist = func(x, z, a, b):
		var dx = b.x - a.x
		var dz = b.z - a.z
		var den = dx * dx + dz * dz
		var t = maxf(0.0, minf(1.0, ((x - a.x) * dx + (z - a.z) * dz) / den)) if den > 1.0e-9 else 0.0
		return Kit.hypot(x - (a.x + dx * t), z - (a.z + dz * t))
	var loose = 0.0
	for r in runs:
		if Kit.truthy(r.get("closed")):
			continue
		for end in [r.get("pts")[0], r.get("pts")[r.get("pts").size() - 1]]:
			var best = INF
			for o in runs:
				if Kit.same(o, r):
					continue
				for i in Kit.count(o.get("pts").size() - 1.0):
					best = minf(best, seg_dist.call(end.x, end.z, o.get("pts")[i], o.get("pts")[i + 1]))
			if best <= 2.0:
				continue
			if Stage11CityRoads.stage11_city_walk(end.x + end.get("nx") * 3.0, end.z + end.get("nz") * 3.0, Cfg.data.player.radius):
				continue
			loose += 1.0
	return loose


static func build_start_stub():
	var g = Grp.new()
	var e0 = Stage11CityRoads.S11_CITY_EDGES[0]
	var t = Stage11CityRoads.S11_CITY_START_TANGENT
	var off = e0.w + SIDEWALK
	var r = Stage11CityRoads.S11_CITY_START_RENDER_UNITS
	var yaw = atan2(-t.get("tz"), t.get("tx"))
	var nx = -t.get("tz")
	var nz = t.get("tx")
	var back = func(u, lat = 0.0):
		return {
			x = Stage11CityRoads.S11_CITY_START.x - t.get("tx") * u + nx * lat,
			z = Stage11CityRoads.S11_CITY_START.z - t.get("tz") * u + nz * lat,
		}
	var mid = back.call(r * 0.5)
	mesh(g, ground_quad(r, e0.w * 2.0), material("cityAsphalt", 0x2f3538), mid.x, ROAD_TOP, mid.z, 0.0, yaw, 0.0, false, true)
	for side in [-1.0, 1.0]:
		var q = back.call(r * 0.5, side * (e0.w + SIDEWALK * 0.5))
		mesh(g, ground_quad(r, SIDEWALK), material("citySidewalk", 0x8b8a80), q.x, PAVE_TOP, q.z, 0.0, yaw, 0.0, false, true)
		var k = back.call(r * 0.5, side * e0.w)
		mesh(g, Geo.box(r, 1.0, 1.9), material("cityKerb", Palette.PAL.concrete), k.x, ROAD_TOP + 0.2, k.z, 0.0, yaw, 0.0, false, false)
		var f = back.call(r * 0.5, side * off)
		for y in [4.6, 8.6]:
			mesh(g, Geo.box(r, 1.5, 1.6), material("cityFenceRail", Palette.PAL.steel), f.x, y, f.z, 0.0, yaw, 0.0, false, false)
		var u = Stage11CityRoads.S11_CITY_START_BACK_UNITS
		while u <= r:
			var q2 = back.call(u, side * off)
			mesh(g, Geo.box(2.4, FENCE_H, 2.4), material("cityFencePost", Palette.PAL.gunmetal), q2.x, FENCE_H * 0.5, q2.z, 0.0, 0.0, 0.0, false, false)
			u += POST_SPACING
	var dashes = maxf(1.0, floorf(r / 90.0))
	for i in Kit.count(dashes):
		var q = back.call(r * (i + 0.5) / dashes)
		mesh(g, Geo.box(38.0, 0.5, 2.4), material("cityLane", 0xb3ac97), q.x, MARK_Y, q.z, 0.0, yaw, 0.0, false, false)
	start_stub_meters = r / Cfg.CAMP_M
	count("start-approach")
	welded_meshes += Batch.add_merged_static_shadow_aware(root, [g]).size()


static func share_traffic_materials(rig):
	var _fn2 = func(o):
		if not Kit.g(o, "material") != null:
			return
		o.cast_shadow = false
		o.receive_shadow = false
		var list = o.get("material") if o.get("material") is Array else [o.get("material")]
		var _fn2 = func(m):
			if not m or not Kit.g(m, "color") != null:
				return m
			var key = "%s|%s|" % [m.get("type"), Kit.s(Kit.get_hex(m.get("color")))] + "%s|" % [Kit.s(Kit.get_hex(m.get("emissive")) if Kit.g(m, "emissive") != null else 0.0)] + "%s|%s|" % [Kit.s(Kit.or_(m.get("emissiveIntensity"), 0.0)), Kit.s(not (not m.get("transparent")))] + "%s|%s" % [Kit.s(1.0 if Kit.g(m, "opacity") == null else m.get("opacity")), Kit.s(not (not m.get("flatShading")))]
			if not traffic_mats.has(key):
				traffic_mats[key] = m
			return traffic_mats.get(key)
		var out = list.map(_fn2)
		o.material = out if o.get("material") is Array else out[0]
	rig.traverse(_fn2)
	return rig


static func build_traffic_vehicle(type, color):
	if type == "suv":
		return FuturisticSUV.futuristic_suv.new({bodyColor = color, scale = Cfg.CAMP_M, enableLights = false}).get("group")
	if type == "sedan":
		var g2 = FuturisticSedan.futuristic_sedan.new(color).get("group")
		g2.scale = Vector3.ONE * Cfg.CAMP_M
		return g2
	return Stage7RoadVehicles.build_stage7_road_vehicle(type, color, Cfg.CAMP_M)


static func stage11_surface_free_lane(x, z):
	var q = Stage11CityRoads.stage11_city_nearest_road(x, z)
	if q == null:
		return 0.0
	var e = q.get("edge")
	var nx = -e.get("tz")
	var nz = e.get("tx")
	var lim = e.w + SIDEWALK
	var clear = Cfg.data.player.radius
	var run = 0.0
	var best = 0.0
	var o = -lim
	while o <= lim:
		var px = x + nx * o
		var pz = z + nz * o
		var free_ = Stage11CityRoads.stage11_city_walk(px, pz, clear) and not point_blocked(px, pz, clear)
		run = run + 2.0 if free_ else 0.0
		if run > best:
			best = run
		o += 2.0
	return best


static func build_traffic():
	var t = Cfg.data.campaign.stage11.cityAxis.traffic
	var want = maxf(0.0, Kit.i32(t.get("count")))
	var colors = t.get("colors")
	var chunks = {}
	var placed = []
	var id = 0.0
	for e in Stage11CityRoads.S11_CITY_EDGES:
		var steps = maxf(1.0, floorf(float(e.get("len")) / t.get("spacingUnits") + 0.5))
		var i = 0.0
		var _go1 = false
		while true:
			if _go1:
				i += 1.0
			_go1 = true
			if not (i < steps and placed.size() < want):
				break
			var seed = e.get("index") * 211.0 + i
			if hash_(seed, 40.0) > t.get("density", NAN):
				continue
			var type = TRAFFIC_TYPES[fmod(seed * 7.0, TRAFFIC_TYPES.size())]
			var spec = Stage7RoadVehicles.STAGE7_ROAD_VEHICLE_SPECS[type]
			var half_len = Kit.len_of(spec) * Cfg.CAMP_M * 0.5
			var half_wide = spec.get("width") * Cfg.CAMP_M * 0.5
			var side = 1.0 if fmod(e.get("index") + i, 2.0) else -1.0
			var lat = side * maxf(0.0, e.w - half_wide - 6.0)
			var t2 = (i + 0.5) / steps
			var x = e.get("ax") + (e.get("bx") - e.get("ax")) * t2 + -e.get("tz") * lat
			var z = e.get("az") + (e.get("bz") - e.get("az")) * t2 + e.get("tx") * lat
			if point_blocked(x, z, maxf(half_len, half_wide) + 4.0):
				continue
			if Stage11CityRoads.S11_CITY_BLOCKADES.any(func(b): return pow(b.x - x, 2.0) + pow(b.z - z, 2.0) < pow(t.get("blockadeClearUnits"), 2.0)):
				continue
			if pow(x - Stage11CityRoads.S11_CITY_START.x, 2.0) + pow(z - Stage11CityRoads.S11_CITY_START.z, 2.0) < pow(t.get("startClearUnits"), 2.0):
				continue
			if placed.any(func(q): return pow(q.x - x, 2.0) + pow(q.z - z, 2.0) < pow(t.get("minGapUnits"), 2.0)):
				continue
			var yaw = e.get("yaw") + (0.0 if hash_(seed, 41.0) < 0.5 else PI) + (hash_(seed, 42.0) - 0.5) * 0.16
			var rig = build_traffic_vehicle(type, colors[fmod(id, Kit.len_of(colors))])
			if not rig:
				continue
			share_traffic_materials(rig)
			rig.position = Vector3(x, 0.0, z)
			rig.rotation.y = yaw
			rig.name = "stage11-city-traffic-%s" % [Kit.s(id + 1.0)]
			var box = blocker(x, z, half_len, half_wide, spec.get("height") * Cfg.CAMP_M, yaw, "traffic")
			placed.append({
				x = x, z = z, type = type, yaw = yaw, id = id + 1.0, rig = rig, box = box, freeLane = 0.0,
				lengthMeters = Kit.len_of(spec), widthMeters = spec.get("width"), heightMeters = spec.get("height"),
			})
			id += 1.0
	traffic_pending = placed
	traffic_chunks = chunks


static func finish_traffic():
	var t = Cfg.data.campaign.stage11.cityAxis.traffic
	var placed = traffic_pending
	var chunks = traffic_chunks
	for i in range(placed.size() - 1, -1, -1):
		var v = placed[i]
		v.freeLane = stage11_surface_free_lane(v.x, v.z)
		if v.get("freeLane", NAN) >= t.get("freeLaneUnits", NAN):
			continue
		blockers.remove_at(Kit.index_of(blockers, v.get("box")))
		placed.remove_at(i)
		traffic_rejected += 1.0
	for v in placed:
		var k = "%s|" % [Kit.s(floorf((v.x - BOUNDS.get("x0")) / TRAFFIC_CHUNK))] + "%s" % [Kit.s(floorf((v.z - BOUNDS.get("z0")) / TRAFFIC_CHUNK))]
		var chunk = chunks.get(k)
		if not chunk:
			chunk = Grp.new()
			chunks[k] = chunk
		chunk.add(v.get("rig"))
		v.freeLane = stage11_surface_free_lane(v.x, v.z)
		traffic_records.append({
			x = v.x, z = v.z, type = v.get("type"), yaw = v.get("yaw"), id = v.get("id"),
			freeLane = v.get("freeLane"), lengthMeters = v.get("lengthMeters"),
			widthMeters = v.get("widthMeters"), heightMeters = v.get("heightMeters"),
		})
	for k in chunks:
		var chunk = chunks[k]
		var out_nodes = Batch.add_merged_static_shadow_aware(root, [chunk])
		welded_meshes += out_nodes.size()
		chunk_stats.append({id = "traffic-%s" % [Kit.s(k)], batches = out_nodes.size()})
	count("abandoned-vehicle", placed.size())
	for t2 in TRAFFIC_TYPES:
		if not semantic.has("traffic-%s" % [Kit.s(t2)]):
			count("traffic-%s" % [Kit.s(t2)], placed.filter(func(q): return q.get("type") == t2).size())
	traffic_pending = []
	traffic_chunks = null


static func build_roundabouts():
	var g = Grp.new()
	for i in Stage11CityRoads.S11_CITY_ROUNDABOUTS.size():
		var r = Stage11CityRoads.S11_CITY_ROUNDABOUTS[i]
		mesh(g, Geo.cylinder(r.get("inner"), r.get("inner") + 8.0, 13.0, 30.0), material("islandWall", Palette.PAL.concrete), r.x, 6.5, r.z, 0.0, 0.0, 0.0, true, true)
		mesh(g, Geo.cylinder(r.get("inner") - 6.0, r.get("inner") - 6.0, 2.4, 30.0), material("islandLawn", 0x4e6b41), r.x, 13.6, r.z, 0.0, 0.0, 0.0, false, true)
		mesh(g, Geo.torus(r.get("inner") + 2.0, 2.4, 6.0, 30.0), material("islandKerbLight", Palette.PAL.techDim, {emissive = Palette.PAL.tech, emissiveIntensity = Palette.EMISSIVE_MAX * 0.32}), r.x, 13.4, r.z, PI / 2.0, 0.0, 0.0, false, false)
		var h = 96.0 - i * 18.0
		mesh(g, Geo.cylinder(r.get("inner") * 0.42, r.get("inner") * 0.52, 12.0, 12.0), material("monumentBase", Palette.PAL.panel), r.x, 20.6, r.z, 0.0, 0.0, 0.0, true, true)
		for k in 4:
			mesh(g, Geo.box(20.0 - k * 3.0, h * 0.26, 20.0 - k * 3.0), material("monumentDark", Palette.PAL.gunmetal) if fmod(k, 2.0) else material("monumentPale", 0xc2bcae), r.x, 27.0 + h * 0.26 * (k + 0.5), r.z, 0.0, k * 0.22, 0.0, true, true)
		mesh(g, Geo.cone(9.0, 26.0, 8.0), material("monumentCrown", Palette.PAL.steel), r.x, 27.0 + h * 1.04 + 13.0, r.z, 0.0, 0.0, 0.0, true, true)
		for t in 10:
			var a = t / 10.0 * PI * 2.0
			var r2 = r.get("inner") * 0.74
			mesh(g, Geo.cylinder(1.6, 2.4, 22.0, 6.0), material("islandTrunk", Palette.PAL.wood), r.x + cos(a) * r2, 25.0, r.z + sin(a) * r2)
			mesh(g, Geo.dodecahedron(1.0, 0.0), material("islandLeaf", Palette.PAL.leaf), r.x + cos(a) * r2, 42.0, r.z + sin(a) * r2, 0.0, a, 0.0, false, false).scale = Vector3(13.0, 9.0, 13.0)
		count("roundabout-island")
	welded_meshes += Batch.add_merged_static_shadow_aware(root, [g]).size()


static func city_mats():
	return {
		pale = material("civicPale", 0xc2bcae), concrete = material("civicConcrete", Palette.PAL.concrete),
		dark = material("civicDark", Palette.PAL.gunmetal),
		steel = material("civicSteel", Palette.PAL.steel),
		glass = material("civicGlass", Palette.PAL.screenBg, {emissive = Palette.PAL.techDim, emissiveIntensity = 0.34}),
		litGlass = material("civicGlassLit", Palette.PAL.screenBg, {emissive = Palette.PAL.tech, emissiveIntensity = 0.3}),
		solar = material("civicSolar", Palette.PAL.ink), leaf = material("towerLeaf", Palette.PAL.leaf),
	}


static func glazing_bands(g, x, z, w, d, y0, y1, bands, m, id = 0.0):
	if id == null:
		id = 0.0
	var span = maxf(1.0, y1 - y0)
	var h = span / bands
	for i in Kit.count(bands):
		mesh(g, Geo.box(w * 1.02, h * 0.52, d * 1.02), m.get("litGlass") if hash_(id, 60.0 + i) > 0.45 else m.get("glass"), x, y0 + h * (i + 0.5), z, 0.0, 0.0, 0.0, false, false)


static func brise_soleil(g, x, z, w, d, y, h, n, m):
	for i in Kit.count(n):
		mesh(g, Geo.box(w * 0.035, h, d * 0.1), m.get("solar"), x - w * 0.5 + w * ((i + 0.5) / n), y, z + d * 0.54, 0.0, 0.0, 0.0, false, false)


static func planted_lip(g, x, z, w, d, y, m):
	mesh(g, Geo.box(w * 1.12, 1.6, d * 1.12), m.get("concrete"), x, y, z, 0.0, 0.0, 0.0, false, false)
	mesh(g, Geo.box(w * 1.06, 2.2, d * 1.06), m.get("leaf"), x, y + 1.7, z, 0.0, 0.0, 0.0, false, false)


static func cluster_shell(type, x, z, scale_, band, id):
	var g = Grp.new()
	var m = city_mats()
	var top = 42.0 + hash_(id, 1.0) * 28.0 if band == 0.0 else 85.0 + hash_(id, 2.0) * 85.0 if band == 1.0 else 150.0 + hash_(id, 3.0) * 155.0
	var w = scale_ * (1.1 + hash_(id, 4.0) * 0.8)
	var d = scale_ * (0.8 + hash_(id, 5.0) * 0.65)
	if type == "civic-palace":
		mesh(g, Geo.box(w * 1.9, top * 0.22, d * 1.35), m.get("pale"), x, top * 0.11, z)
		glazing_bands(g, x, z, w * 1.9, d * 1.35, top * 0.04, top * 0.19, 2.0, m, id)
		for k in 3:
			mesh(g, Geo.cylinder(w * (0.62 - k * 0.12), w * (0.7 - k * 0.12), top * 0.16, 8.0), m.get("concrete") if k == 1.0 else m.get("pale"), x, top * (0.3 + k * 0.16), z, 0.0, 0.3, 0.0, false, false)
		mesh(g, Geo.cylinder(w * 0.36, w * 0.4, top * 0.1, 8.0), m.get("glass"), x, top * 0.74, z, 0.0, 0.3, 0.0, false, false)
		mesh(g, Geo.cylinder(w * 0.06, w * 0.06, top * 0.3, 6.0), m.get("steel"), x, top * 0.92, z, 0.0, 0.0, 0.0, false, false)
		brise_soleil(g, x, z, w * 1.9, d * 1.35, top * 0.12, top * 0.16, 9.0, m)
	elif type == "cultural-hall":
		mesh(g, Geo.box(w * 1.5, top * 0.3, d * 1.25), m.get("glass"), x, top * 0.15, z)
		for k in 4:
			mesh(g, Geo.box(w * 1.7, top * 0.07, d * (1.4 - k * 0.22)), m.get("pale") if fmod(k, 2.0) else m.get("concrete"), x + (k - 1.5) * w * 0.1, top * (0.34 + k * 0.09), z, 0.0, 0.0, (k - 1.5) * 0.1, false, false)
		mesh(g, Geo.box(w * 1.85, top * 0.05, d * 1.55), m.get("solar"), x, top * 0.7, z, 0.0, 0.0, -0.06, false, false)
	elif type == "garden-tower":
		var tiers = band + 4.0
		for t in Kit.count(tiers):
			var tw = w * (1.0 - t * 0.09)
			var td = d * (1.0 - t * 0.06)
			var th = top / tiers
			var tx = x + (w * 0.06 if fmod(t, 2.0) else -w * 0.04)
			mesh(g, Geo.box(tw, th * 0.78, td), m.get("pale") if fmod(t, 2.0) else m.get("concrete"), tx, th * (t + 0.4), z, 0.0, t * 0.05, 0.0, false, false)
			glazing_bands(g, tx, z, tw, td, th * t + th * 0.12, th * t + th * 0.7, 2.0, m, id * 7.0 + t)
			planted_lip(g, x, z, tw, td, th * (t + 0.82), m)
	elif type == "ministry":
		mesh(g, Geo.box(w, top, d), m.get("concrete"), x, top / 2.0, z)
		glazing_bands(g, x, z, w, d, top * 0.08, top * 0.92, 5.0 + band, m, id)
		for t in 5:
			mesh(g, Geo.box(w * 1.06, 2.4, d * 1.06), m.get("pale"), x, top * (0.14 + t * 0.17), z, 0.0, 0.0, 0.0, false, false)
		brise_soleil(g, x, z, w, d, top * 0.55, top * 0.74, 8.0, m)
		planted_lip(g, x, z, w * 0.92, d * 0.92, top + 1.0, m)
	elif type == "transit-hub":
		mesh(g, Geo.box(w * 1.8, top * 0.3, d * 1.5), m.get("glass"), x, top * 0.15, z)
		for s in [-1.0, 1.0]:
			mesh(g, Geo.box(w * 0.14, top * 0.4, d * 1.5), m.get("concrete"), x + s * w * 0.88, top * 0.2, z, 0.0, 0.0, 0.0, false, false)
		var k = -2.0
		while k <= 2.0:
			mesh(g, Geo.box(w * 1.9, top * 0.05, d * 0.34), m.get("steel"), x, top * (0.44 - absf(k) * 0.035), z + k * d * 0.32, k * 0.1, 0.0, 0.0, false, false)
			k += 1.0
		mesh(g, Geo.box(w * 2.0, top * 0.04, d * 1.7), m.get("solar"), x, top * 0.5, z, 0.0, 0.0, 0.0, false, false)
	elif type == "skybridge":
		for s in [-1.0, 1.0]:
			var tx = x + s * w * 0.46
			mesh(g, Geo.box(w * 0.46, top, d), m.get("pale"), tx, top / 2.0, z)
			glazing_bands(g, tx, z, w * 0.46, d, top * 0.1, top * 0.94, 6.0, m, id * 3.0 + (1.0 if s > 0.0 else 0.0))
		for f in [0.52, 0.78]:
			mesh(g, Geo.box(w * 0.96, top * 0.09, d * 0.56), m.get("litGlass"), x, top * f, z, 0.0, 0.0, 0.0, false, false)
			mesh(g, Geo.box(w * 1.02, 2.4, d * 0.66), m.get("steel"), x, top * f + top * 0.055, z, 0.0, 0.0, 0.0, false, false)
	elif type == "water-garden":
		mesh(g, Geo.box(w * 1.6, 5.0, d * 1.5), m.get("pale"), x, 2.5, z)
		mesh(g, Geo.plane(w * 1.35, d * 1.22), material("clusterWater", 0x476b63), x, 5.2, z, -PI / 2.0, 0.0, 0.0, false, false)
		mesh(g, Geo.box(w * 1.5, 1.6, d * 0.16), m.get("steel"), x, 8.5, z, 0.0, 0.0, 0.0, false, false)
		for k in 7:
			mesh(g, Geo.cylinder(2.4, 3.3, 10.0 + k, 7.0), m.get("leaf"), x - w * 0.55 + k * w * 0.18, 9.0, z + (d * 0.34 if fmod(k, 2.0) else -d * 0.32))
	elif type == "colonnade":
		mesh(g, Geo.box(w * 1.8, 4.0, d * 1.15), m.get("concrete"), x, 2.0, z)
		var k = -4.0
		while k <= 4.0:
			mesh(g, Geo.box(w * 0.05, top, d * 0.1), m.get("pale"), x + k * w * 0.18, top / 2.0, z, 0.0, 0.0, 0.0, false, false)
			k += 1.0
		mesh(g, Geo.box(w * 1.7, 3.0, d), m.get("steel"), x, top, z, 0.0, 0.0, 0.0, false, false)
		mesh(g, Geo.box(w * 1.62, 1.6, d * 0.86), m.get("solar"), x, top + 2.6, z, 0.0, 0.0, 0.05, false, false)
	elif type == "forest-terrace":
		for t in 5:
			var tw = w * (1.0 - t * 0.1)
			var td = d * (1.0 - t * 0.08)
			mesh(g, Geo.box(tw, 8.0, td), m.get("concrete"), x, 4.0 + t * 8.0, z + t * d * 0.06)
			glazing_bands(g, x, z + t * d * 0.06, tw, td, 1.0 + t * 8.0, 7.0 + t * 8.0, 1.0, m, id * 5.0 + t)
			mesh(g, Geo.box(tw * 0.98, 2.4, td * 0.45), m.get("leaf"), x, 9.2 + t * 8.0, z - td * 0.26, 0.0, 0.0, 0.0, false, false)
	else:
		for k in 3:
			mesh(g, Geo.cylinder(w * (0.3 - k * 0.06), w * (0.38 - k * 0.06), top * 0.3, 8.0), m.get("pale") if fmod(k, 2.0) else m.get("concrete"), x, top * (0.15 + k * 0.28), z, 0.0, 0.2 * k, 0.0, false, false)
		glazing_bands(g, x, z, w * 0.7, w * 0.7, top * 0.08, top * 0.84, 7.0, m, id)
		mesh(g, Geo.torus(w * 0.34, 2.6, 6.0, 14.0), m.get("steel"), x, top * 0.86, z, PI / 2.0, 0.0, 0.0, false, false)
		mesh(g, Geo.cylinder(w * 0.05, w * 0.05, top * 0.22, 6.0), m.get("steel"), x, top * 0.98, z, 0.0, 0.0, 0.0, false, false)
	count(type)
	var glazed = 0.0
	var cone_roofs = 0.0
	for c in g.get_children():
		if Kit.same(c.get("material"), m.get("glass")) or Kit.same(c.get("material"), m.get("litGlass")):
			glazed += 1.0
		if Kit.g(c, "geometry") != null and c.get("geometry").get("type") == "cone":
			cone_roofs += 1.0
	clusters.append({
		id = id, type = type, band = band, x = x, z = z, top = top, radius = maxf(w, d),
		rawParts = Kit.len_of(g.get_children()), glazed = glazed, coneRoofs = cone_roofs,
	})
	return g


static func build_districts():
	var chunks = {}
	var id = [0.0]
	var place = func(x, z, band, scale_):
		var plot = scale_ * 1.9
		if Stage11CityRoads.stage11_city_road_clearance(x, z) < plot * 0.55 + 22.0:
			return false
		if x < BOUNDS.get("x0") + 120.0 or x > BOUNDS.get("x1") - 120.0 or z < BOUNDS.get("z0") + 120.0 or z > BOUNDS.get("z1") - 120.0:
			return false
		if Stage11CityRoads.stage11_city_walk(x, z, 0.0):
			building_on_road_violations += 1.0
			return false
		var type = ARCHETYPES[fmod(id[0] * 7.0 + band * 3.0, ARCHETYPES.size())]
		var g = cluster_shell(type, x, z, scale_, band, id[0])
		var c = clusters[clusters.size() - 1]
		if band == 0.0:
			Occlusion.weld_occluder(S11_SURFACE_OCC, root, g, {x = x, z = z, radius = c.get("radius") * 1.1, top = c.get("top")})
			occluder_count += 1.0
		else:
			var k = "%s-%s" % [Kit.s(band), Kit.s(floorf((x - BOUNDS.get("x0")) / CHUNK))] + "-%s" % [Kit.s(floorf((z - BOUNDS.get("z0")) / CHUNK))]
			var chunk = chunks.get(k)
			if not Kit.truthy(chunk):
				chunk = {group = Grp.new(), n = 0.0}
				chunks[k] = chunk
			chunk.get("group").add(g)
			chunk.n += 1.0
		id[0] += 1.0
		return true
	for e in Stage11CityRoads.S11_CITY_EDGES:
		var steps = maxf(1.0, floorf(e.get("len") / 300.0 + 0.5))
		for i in Kit.count(steps):
			var t = (i + 0.5) / steps
			var bx = e.get("ax") + (e.get("bx") - e.get("ax")) * t
			var bz = e.get("az") + (e.get("bz") - e.get("az")) * t
			for side in [-1.0, 1.0]:
				var seed = e.get("index") * 97.0 + i * 7.0 + (3.0 if side > 0.0 else 0.0)
				var nx = -e.get("tz") * side
				var nz = e.get("tx") * side
				var front = e.w + 52.0 + hash_(seed, 10.0) * 34.0
				place.call(bx + nx * front, bz + nz * front, 0.0, 26.0 + hash_(seed, 11.0) * 16.0)
				if hash_(seed, 12.0) < 0.45:
					var mid = e.w + 250.0 + hash_(seed, 13.0) * 120.0
					place.call(bx + nx * mid, bz + nz * mid, 1.0, 34.0 + hash_(seed, 14.0) * 22.0)
				if hash_(seed, 15.0) < 0.16:
					var far = e.w + 540.0 + hash_(seed, 16.0) * 260.0
					place.call(bx + nx * far, bz + nz * far, 2.0, 46.0 + hash_(seed, 17.0) * 26.0)
	for k in chunks:
		var chunk = chunks[k]
		var out = Batch.add_merged_static_shadow_aware(root, [chunk.get("group")])
		welded_meshes += out.size()
		chunk_stats.append({id = "district-%s" % [Kit.s(k)], clusters = chunk.get("n"), batches = out.size()})


static func build_forest():
	var capacity = 2600.0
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
		if fmod(i, 3.0) != 0.0:
			var e = Stage11CityRoads.S11_CITY_EDGES[floorf(hash_(i, 1.0) * Stage11CityRoads.S11_CITY_EDGES.size())]
			var t = hash_(i, 2.0)
			var side = -1.0 if hash_(i, 3.0) < 0.5 else 1.0
			var off = e.w + 16.0 + hash_(i, 4.0) * 26.0
			x = e.get("ax") + (e.get("bx") - e.get("ax")) * t + -e.get("tz") * side * off
			z = e.get("az") + (e.get("bz") - e.get("az")) * t + e.get("tx") * side * off
		else:
			x = BOUNDS.get("x0") + 60.0 + hash_(i, 1.0) * (BOUNDS.get("x1") - BOUNDS.get("x0") - 120.0)
			z = BOUNDS.get("z0") + 60.0 + hash_(i, 2.0) * (BOUNDS.get("z1") - BOUNDS.get("z0") - 120.0)
		if Stage11CityRoads.stage11_city_road_clearance(x, z) < 14.0:
			continue
		var h = 22.0 + hash_(i, 5.0) * 26.0
		var r = 9.0 + hash_(i, 6.0) * 10.0
		var k = (h + r * 0.75) / 27.0
		field.sow.call("far", x, 0.0, z, k, k, k, hash_(i, 40.0) * 6.283, i)
		n += 1.0
	field.flush.call()
	instanced_nodes += 3.0
	tree_count = n
	raw_meshes += 3.0
	count("city-tree", n)


static func build_street_furniture():
	var g = Grp.new()
	var mast = material("cityMast", Palette.PAL.steel)
	var amber = material("cityLampHead", Palette.PAL.amberDim, {emissive = Palette.PAL.amber, emissiveIntensity = Palette.EMISSIVE_MAX * 0.34})
	var strip = material("cityStrip", Palette.PAL.techDim, {emissive = Palette.PAL.tech, emissiveIntensity = Palette.EMISSIVE_MAX * 0.3})
	var masts = 0.0
	for e in Stage11CityRoads.S11_CITY_EDGES:
		var steps = maxf(1.0, floorf(e.get("len") / 150.0 + 0.5))
		for i in Kit.count(steps):
			var t = (i + 0.5) / steps
			var side = 1.0 if fmod(i, 2.0) else -1.0
			var off = e.w + 13.0
			var x = e.get("ax") + (e.get("bx") - e.get("ax")) * t + -e.get("tz") * side * off
			var z = e.get("az") + (e.get("bz") - e.get("az")) * t + e.get("tx") * side * off
			if Stage11CityRoads.stage11_city_walk(x, z, 2.0):
				continue
			mesh(g, Geo.cylinder(1.1, 1.8, 34.0, 6.0), mast, x, 17.0, z)
			mesh(g, Geo.box(3.0, 2.2, 14.0), mast, x, 34.0, z - e.get("tx") * side * 5.0, 0.0, e.get("yaw"), 0.0, false, false)
			mesh(g, Geo.box(2.2, 0.8, 11.0), amber, x, 32.8, z - e.get("tx") * side * 5.0, 0.0, e.get("yaw"), 0.0, false, false)
			mesh(g, Geo.box(0.9, 15.0, 0.9), strip, x + 1.3, 16.0, z, 0.0, 0.0, 0.0, false, false)
			masts += 1.0
	count("street-light-mast", masts)
	welded_meshes += Batch.add_merged_static_shadow_aware(root, [g]).size()


static func build_headquarters():
	var g = Grp.new()
	var m = city_mats()
	var tx = HQ_APPROACH.get("tx")
	var tz = HQ_APPROACH.get("tz")
	var nx = -tz
	var nz = tx
	var at = func(along, lateral):
		return {
			x = Stage11CityRoads.S11_CITY_HQ.x + tx * along + nx * lateral,
			z = Stage11CityRoads.S11_CITY_HQ.z + tz * along + nz * lateral,
		}
	var wall = material("hqWall", Palette.PAL.gunmetal)
	var hazard = material("hqHazard", Palette.PAL.hazard, {emissive = Palette.PAL.hazard, emissiveIntensity = Palette.EMISSIVE_MAX * 0.4})
	var near = Stage11CityRoads.S11_CITY_HQ_APRON * 0.86
	var depth = 520.0
	var half = 300.0
	var gate_half = 78.0
	for side in [-1.0, 1.0]:
		var p = at.call(near + depth * 0.5, side * half)
		mesh(g, Geo.box(depth, 26.0, 12.0), wall, p.x, 13.0, p.z, 0.0, HQ_APPROACH.get("yaw"), 0.0, true, true)
		blocker(p.x, p.z, depth * 0.5, 6.0, 26.0, HQ_APPROACH.get("yaw"), "hq-wall")
		var q = at.call(near, side * (gate_half + (half - gate_half) * 0.5))
		mesh(g, Geo.box(12.0, 26.0, half - gate_half), wall, q.x, 13.0, q.z, 0.0, HQ_APPROACH.get("yaw"), 0.0, true, true)
		blocker(q.x, q.z, 6.0, (half - gate_half) * 0.5, 26.0, HQ_APPROACH.get("yaw"), "hq-wall")
		var t = at.call(near, side * gate_half)
		mesh(g, Geo.box(18.0, 42.0, 18.0), wall, t.x, 21.0, t.z, 0.0, HQ_APPROACH.get("yaw"), 0.0, true, true)
		mesh(g, Geo.box(20.0, 3.0, 20.0), hazard, t.x, 43.5, t.z, 0.0, HQ_APPROACH.get("yaw"), 0.0, false, false)
		blocker(t.x, t.z, 9.0, 9.0, 42.0, HQ_APPROACH.get("yaw"), "hq-gate-tower")
	var back = at.call(near + depth, 0.0)
	mesh(g, Geo.box(12.0, 26.0, half * 2.0), wall, back.x, 13.0, back.z, 0.0, HQ_APPROACH.get("yaw"), 0.0, true, true)
	blocker(back.x, back.z, 6.0, half, 26.0, HQ_APPROACH.get("yaw"), "hq-wall")
	var core = at.call(near + depth * 0.58, 0.0)
	mesh(g, Geo.box(250.0, 130.0, 300.0), m.get("concrete"), core.x, 65.0, core.z, 0.0, HQ_APPROACH.get("yaw"), 0.0, true, true)
	glazing_bands(g, core.x, core.z, 250.0, 300.0, 16.0, 118.0, 6.0, m, 991.0)
	brise_soleil(g, core.x, core.z, 250.0, 300.0, 60.0, 40.0, 10.0, m)
	planted_lip(g, core.x, core.z, 230.0, 280.0, 132.0, m)
	for side in [-1.0, 1.0]:
		var p = at.call(near + depth * 0.28, side * 190.0)
		mesh(g, Geo.box(120.0, 74.0, 150.0), m.get("pale"), p.x, 37.0, p.z, 0.0, HQ_APPROACH.get("yaw"), 0.0, true, true)
		glazing_bands(g, p.x, p.z, 120.0, 150.0, 10.0, 66.0, 4.0, m, 992.0 + side)
	var mast = at.call(near + depth * 0.58, 0.0)
	mesh(g, Geo.cylinder(6.0, 11.0, 190.0, 8.0), m.get("steel"), mast.x, 190.0, mast.z)
	mesh(g, Geo.torus(24.0, 3.0, 6.0, 18.0), material("hqDish", Palette.PAL.panel), mast.x, 280.0, mast.z, PI / 2.0, 0.0, 0.0, false, false)
	for i in 7:
		var a = -1.1 + i * 0.36
		mesh(g, Geo.box(16.0, 54.0, 8.0), material("descentRib", Palette.PAL.gunmetal), S11_DESCENT.x, 27.0, S11_DESCENT.z, 0.0, HQ_APPROACH.get("yaw"), a, true, true)
	descent_door = mesh(g, Geo.cylinder(42.0, 42.0, 8.0, 16.0), material("descentDoor", Palette.PAL.gunmetal), S11_DESCENT.x, 4.0, S11_DESCENT.z, PI / 2.0, 0.0, 0.0, true, true)
	count("enemy-headquarters")
	count("descent-hatch")
	welded_meshes += Batch.add_merged_static_shadow_aware(root, [g]).size()
	for side in [-1.0, 1.0]:
		var p = at.call(near - 40.0, side * 90.0)
		var l = Lamp.new(Palette.PAL.amber, 0.7, 120.0, 2.0)
		l.position = Vector3(p.x, 30.0, p.z)
		root.add(l)
		lights.append(l)
		Lighting.register_stage_light(STAGE11_SURFACE_LIGHTS_KEY, l)


static func build_city_vehicles():
	var placements = Stage11CityBlockades.stage11_city_vehicle_placements()
	Stage11WeaponVehicles.ensure_stage11_weapon_vehicles(Stage11WeaponVehicles.STAGE11_CITY_VEHICLE_GROUP, root, placements)
	var spec = Stage11WeaponVehicles.STAGE11_DOUBLE_CABIN_METERS
	for p in placements:
		blocker(p.x, p.z, Kit.len_of(spec) * Cfg.CAMP_M * 0.5, spec.get("width") * Cfg.CAMP_M * 0.5, spec.get("height") * Cfg.CAMP_M, p.get("yaw"), "combat-vehicle")
	count("double-cabin-combat", placements.size())
	count("vehicle-machine-gun", placements.filter(func(p): return p.get("type") == "machineGun").size())
	count("vehicle-homing-missile", placements.filter(func(p): return p.get("type") == "homingMissile").size())


static func build_blockades():
	mats.gatePylon = material("gatePylon", Palette.PAL.gunmetal)
	mats.gateHazard = material("gateHazard", Palette.PAL.hazard, {emissive = Palette.PAL.hazard, emissiveIntensity = Palette.EMISSIVE_MAX * 0.4})
	mats.gateFrame = material("gateFrame", Palette.PAL.steel)
	mats.gateWhite = material("gateWhite", Palette.PAL.white)
	mats.gateBlock = material("gateBlock", Palette.PAL.concrete)
	mats.gateLamp = material("gateLamp", Palette.PAL.hazard, {emissive = Palette.PAL.hazard, emissiveIntensity = Palette.EMISSIVE_MAX * 0.5})
	Stage11CityBlockades.ensure_stage11_city_blockades(root, {
		mesh = mesh, blocker = blocker, count = count, mats = mats,
		walk = Stage11CityRoads.stage11_city_walk, hitsBlocker = point_blocked,
		projectToRoad = Stage11CityRoads.stage11_city_project_to_road,
	})


static func set_stage11_descent_open(open):
	if descent_door:
		descent_door.position.y = -12.0 if open else 4.0


static func reset_stage11_surface_visuals():
	set_stage11_descent_open(false)
	Occlusion.reset_stage_occluders(S11_SURFACE_OCC)


static func update_stage11_surface_visuals(dt):
	Occlusion.update_stage_occluders(S11_SURFACE_OCC, dt)


static func ensure_stage11_surface_world(parent = Rig.scene):
	if parent == null:
		parent = Rig.scene
	Tex.ground_mode("s11s", "")
	if built:
		return root
	built = true
	root = Grp.new()
	root.name = "campaign-stage11-ikn-city"
	parent.add(root)
	build_ground()
	build_roads()
	build_start_stub()
	build_roundabouts()
	build_boundary()
	build_street_furniture()
	build_districts()
	build_forest()
	build_headquarters()
	build_traffic()
	build_city_vehicles()
	build_blockades()
	finish_traffic()
	blocker_index = Coll.make_blocker_index(blockers, {cell = 200.0, x0 = BOUNDS.get("x0"), z0 = BOUNDS.get("z0")})
	blocker_index.rebuild.call()
	var nav_cell = 40.0
	nav = Nav.make_nav_grid(BOUNDS.get("x0"), BOUNDS.get("z0"), nav_cell, ceilf((BOUNDS.get("x1") - BOUNDS.get("x0")) / nav_cell), ceilf((BOUNDS.get("z1") - BOUNDS.get("z0")) / nav_cell), func(x = null, z = null): return Stage11CityRoads.stage11_city_walk(x, z, 3.5) and not point_blocked(x, z, 3.5))
	WorldReg.register_campaign_world_root({
		key = STAGE11_SURFACE_LIGHTS_KEY, root = root, bounds = Kit.merge([BOUNDS]),
		lightsKey = STAGE11_SURFACE_LIGHTS_KEY,
		warmupViews = [S11_SURFACE_START, Stage11CityRoads.S11_CITY_ROUNDABOUTS[0], S11_DESCENT],
	})
	return root
