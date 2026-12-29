extends RefCounted

# port dari src/scenes/campaign/stages/stage10/flightWorld.js

const Cfg = preload("res://src/game/engine/cfg.gd")
const Geo = preload("res://src/game/engine/geo.gd")
const Grp = preload("res://src/game/engine/grp.gd")
const Inst = preload("res://src/game/engine/inst.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Msh = preload("res://src/game/engine/msh.gd")
const Mtl = preload("res://src/game/engine/mtl.gd")
const Palette = preload("res://src/game/engine/palette_.gd")
const Rig = preload("res://src/game/engine/rig.gd")
const Stage9Aircraft = preload("res://src/game/rules/scenes/campaign/stages/stage9/stage9_aircraft.gd")
const Tex = preload("res://src/game/engine/tex.gd")
const WorldReg = preload("res://src/game/engine/world_reg.gd")

const STAGE10_FLIGHT_KEY := "campaign-10-flight"
const S10_FLIGHT_X := 0.0
const S10_FLIGHT_START_Z := 0.0
const S10_FLIGHT_BOUNDS := {x0 = S10_FLIGHT_X - 1100.0, x1 = S10_FLIGHT_X + 1100.0, z0 = -22000.0, z1 = 220.0}
const TILE_COUNT := 6.0
const CLOUD_POOL := 12.0
const TILE_LENGTH := 340.0
const TERRAIN_WIDTH := 2200.0
const AIR_TYPES := ["airC", "airB", "airA"]
const SHIP_TYPES := ["shipB", "shipA"]
const GROUND_KINDS := ["turret", "tank", "bunker", "depot"]
const GROUND_POOL := 22.0
const PLAYER_ROUND_POOL := 220.0
const ENEMY_ROUND_POOL := 240.0
const MISSILE_POOL := 48.0
const DROP_POOL := 40.0
const EXPLOSION_POOL := 34.0
const MISSILE_LENGTH := 30.0
const MISSILE_HIT_FRACTION := 0.4
const CONTENT_HALF_X := 1060.0
const S10_CAM_HEIGHT := 900.0
const KAL_RIVER_X := 240.0

static var built = null
static var root = null
static var world = null
static var GROUND_BUILDERS = null
static var _vcol_lambert = null
static var _vcol_metal = null
static var _merged_cache := {}


class RoundProxy:
	extends RefCounted
	var position := Vector3.ZERO
	var rotation := Vector3.ZERO
	var scale := Vector3.ONE
	var visible := false


static func _boot():
	built = false
	root = null
	world = null
	_vcol_lambert = null
	_vcol_metal = null
	_merged_cache = {}
	GROUND_BUILDERS = {turret = build_turret_model, tank = build_tank_model, bunker = build_bunker_model, depot = build_depot_model}


static func _s10_vcol_lambert_mtl():
	if _vcol_lambert == null:
		_vcol_lambert = Mtl.lambert({color = 0xffffff})
	return _vcol_lambert


static func _s10_vcol_metal_mtl():
	if _vcol_metal == null:
		_vcol_metal = Mtl.standard({color = 0xffffff, roughness = 0.48, metalness = 0.45})
	return _vcol_metal


static func _make_colored_inst(geometry, material, count: int) -> Inst:
	var inst := Inst.new(geometry, material, 0)
	inst.multimesh.use_colors = true
	inst.multimesh.instance_count = count
	inst.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	inst.receive_shadow = false
	return inst


static func _collect_mergeable_meshes(node: Node3D, xf: Transform3D, skip: Dictionary, out: Array, recursive: bool) -> void:
	for c in node.get_children():
		if not (c is Node3D) or not c.visible or skip.has(c):
			continue
		if c is Msh:
			var m = c.material
			if c.geometry != null and m != null and not m.textured and not m.is_clear() and m.kind != "basic" and m.glow_energy() < 0.3 and c.get_child_count() == 0:
				out.append([c, xf * c.transform])
		elif recursive:
			_collect_mergeable_meshes(c, xf * c.transform, skip, out, true)


static func _merge_static_meshes(parent: Node3D, skip_list: Array = [], recursive: bool = false, cache_key: String = "") -> void:
	var skip := {}
	for s in skip_list:
		if s != null:
			skip[s] = true
	var items: Array = []
	_collect_mergeable_meshes(parent, Transform3D.IDENTITY, skip, items, recursive)
	if items.size() < 2:
		return
	var cached = _merged_cache.get(cache_key) if cache_key != "" else null
	var am: ArrayMesh
	var max_y := -INF
	if cached != null:
		am = cached[0]
		max_y = cached[1]
	else:
		var pv := PackedVector3Array()
		var pn := PackedVector3Array()
		var pc := PackedColorArray()
		var pi := PackedInt32Array()
		for entry in items:
			var o: Msh = entry[0]
			var xf: Transform3D = entry[1]
			var a: Array = o.geometry.arrays(false)
			if a.is_empty():
				continue
			var sv: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var base := pv.size()
			var tv: PackedVector3Array = xf * sv
			for pt in tv:
				if pt.y > max_y:
					max_y = pt.y
			pv.append_array(tv)
			var nb := xf.basis.inverse().transposed()
			var ns: PackedVector3Array = Transform3D(nb, Vector3.ZERO) * (a[Mesh.ARRAY_NORMAL] as PackedVector3Array)
			if absf(nb.determinant() - 1.0) > 0.001:
				for k in ns.size():
					ns[k] = ns[k].normalized()
			pn.append_array(ns)
			var sc: PackedColorArray = a[Mesh.ARRAY_COLOR]
			var al: Color = o.material.color
			var col := PackedColorArray()
			col.resize(sv.size())
			for k in sv.size():
				var q := sc[k].r
				col[k] = Color(al.r * q, al.g * q, al.b * q, 1.0)
			pc.append_array(col)
			var si: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			var st := pi.size()
			pi.resize(st + si.size())
			if xf.basis.determinant() < 0.0:
				for k in si.size():
					pi[st + k] = si[si.size() - 1 - k] + base
			else:
				for k in si.size():
					pi[st + k] = si[k] + base
		if pv.is_empty():
			return
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = pv
		arr[Mesh.ARRAY_NORMAL] = pn
		arr[Mesh.ARRAY_COLOR] = pc
		arr[Mesh.ARRAY_INDEX] = pi
		am = ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		if cache_key != "":
			_merged_cache[cache_key] = [am, max_y]
	for entry in items:
		var o: Node = entry[0]
		if o.get_parent():
			o.get_parent().remove_child(o)
		o.queue_free()
	var merged := Msh.new(Geo.ready(am), _s10_vcol_metal_mtl())
	merged.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	merged.receive_shadow = false
	merged.user_data.localTop = max_y
	parent.add(merged)


static func air_pool_size(f):
	return f.get("maxAircraftOnScreen") * 2.0 + 4.0


static func ship_pool_size(f):
	return maxf(12.0, floorf(f.get("maxEnemies") * 0.5 + 0.5))


static func mesh(parent, geometry, material, x = 0.0, y = 0.0, z = 0.0):
	if x == null:
		x = 0.0
	if y == null:
		y = 0.0
	if z == null:
		z = 0.0
	var m = Msh.new(geometry, material)
	m.position = Vector3(x, y, z)
	m.cast_shadow = false
	m.receive_shadow = false
	parent.add(m)
	return m


static func box(parent, material, sx, sy, sz, x, y, z):
	return mesh(parent, Geo.box(sx, sy, sz), material, x, y, z)


static func cylinder(parent, material, radius, length, x, y, z, axis = "y", radial = 10.0):
	var m = mesh(parent, Geo.cylinder(radius, radius, length, radial), material, x, y, z)
	if axis == "x":
		m.rotation.z = PI * 0.5
	elif axis == "z":
		m.rotation.x = PI * 0.5
	return m


static func flat(parent, material, radius, x, y, z, segments = 20.0):
	var m = mesh(parent, Geo.circle(radius, segments), material, x, y, z)
	m.rotation.x = -PI * 0.5
	m.cast_shadow = false
	m.receive_shadow = false
	return m


static func destruction_pose(part = null):
	return {
		part = part, x = part.position.x, y = part.position.y, z = part.position.z, rx = part.rotation.x,
		ry = part.rotation.y, rz = part.rotation.z,
	}


static func instance_batch(parent, geometry, material, transforms):
	var count: int = int(Kit.len_of(transforms))
	if count <= 0:
		return null
	var batch = Inst.new(geometry, material, count)
	var top := -INF
	var half_x := 0.0
	var yaws := {}
	var xs := {}
	for i in count:
		var t: Dictionary = transforms[i]
		var rx: float = float(t.get("rx", 0.0))
		var ry: float = float(t.get("ry", 0.0))
		var rz: float = float(t.get("rz", 0.0))
		var tx: float = float(t["x"])
		var ty: float = float(t["y"])
		var tz: float = float(t["z"])
		var sx: float = float(t["sx"])
		var sy: float = float(t["sy"])
		var sz: float = float(t["sz"])
		var b := Basis.from_euler(Vector3(rx, ry, rz), EULER_ORDER_XYZ).scaled_local(Vector3(sx, sy, sz))
		batch.set_matrix_at(i, Transform3D(b, Vector3(tx, ty, tz)))
		var hh: float = absf(b.x.y) * 0.5 + absf(b.y.y) * 0.5 + absf(b.z.y) * 0.5
		if ty + hh > top:
			top = ty + hh
		var hx: float = absf(tx) + maxf(absf(sx), absf(sz)) * 0.5
		if hx > half_x:
			half_x = hx
		yaws[floori(ry * 20.0 + 0.5)] = true
		xs[floori(tx / 8.0 + 0.5)] = true
	batch.instance_matrix.needsUpdate = true
	batch.cast_shadow = false
	batch.receive_shadow = false
	batch.user_data.localTop = top
	batch.user_data.localHalfX = half_x
	batch.user_data.distinctYaw = yaws.size()
	batch.user_data.distinctX = xs.size()
	parent.add(batch)
	return batch


static func flight_surface_ceiling():
	var f = Cfg.data.campaign.stage10.flight
	return f.get("altitude") * f.get("ground").get("maxHeightFraction")


static func compress_above(groups, base_y, ceiling):
	var top = -INF
	for list in groups:
		for t in list:
			top = maxf(top, t.y + instance_half_height(t))
	if not top > ceiling:
		return 1.0
	var k = float(ceiling - base_y) / (top - base_y)
	for list in groups:
		for t in list:
			t.y = base_y + (t.y - base_y) * k
			t.sy *= k
	return k


static func instance_half_height(t):
	var c1 = cos(Kit.or_(t.get("rx"), 0.0))
	var s1 = sin(Kit.or_(t.get("rx"), 0.0))
	var c2 = cos(Kit.or_(t.get("ry"), 0.0))
	var s2 = sin(Kit.or_(t.get("ry"), 0.0))
	var c3 = cos(Kit.or_(t.get("rz"), 0.0))
	var s3 = sin(Kit.or_(t.get("rz"), 0.0))
	return absf(c1 * s3 + s1 * s2 * c3) * absf(t.get("sx")) * 0.5 + absf(c1 * c3 - s1 * s2 * s3) * absf(t.get("sy")) * 0.5 + absf(-s1 * c2) * absf(t.get("sz")) * 0.5


static func geo_half_dims(g):
	return g.half_dims() if g else null


static func vertical_half(obj):
	var h = geo_half_dims(obj.get("geometry"))
	if not h:
		return 0.0
	var r = Kit.or_(Kit.g(obj, "rotation"), {x = 0.0, y = 0.0, z = 0.0})
	var c1 = cos(r.x)
	var s1 = sin(r.x)
	var c2 = cos(r.y)
	var s2 = sin(r.y)
	var c3 = cos(r.z)
	var s3 = sin(r.z)
	var m1 = c1 * s3 + s1 * s2 * c3
	var m5 = c1 * c3 - s1 * s2 * s3
	var m9 = -s1 * c2
	return absf(m1) * h[0] + absf(m5) * h[1] + absf(m9) * h[2]


static func prop_top_height(obj, parent_y = 0.0, parent_scale = 1.0):
	var y = parent_y + (obj.position.y if Kit.g(obj, "position") != null else 0.0) * parent_scale
	var sc = parent_scale * (obj.scale.y if Kit.g(obj, "scale") != null else 1.0)
	var local = (obj.user_data.get("localTop") if Kit.truthy(Kit.g(obj, "user_data")) else null)
	var top = y + (local if Kit.finite(local) else vertical_half(obj)) * sc
	for child in Kit.or_(obj.get_children(), []):
		top = maxf(top, prop_top_height(child, y, sc))
	return top


static func fit_surface_prop(model, visual_scale, ceiling):
	var raw = prop_top_height(model)
	var y_scale = minf(visual_scale, float(ceiling) / raw) if raw > 0.0 else visual_scale
	model.scale = Vector3(visual_scale, y_scale, visual_scale)
	return raw * y_scale


static func _land(col, rows, flood):
	if OS.get_name() == "Web" or RenderingServer.get_current_rendering_method() == "gl_compatibility":
		return Mtl.lambert({color = col})
	return Tex.land_mat(col, rows, flood)


static func mats():
	return {
		java = Mtl.lambert({color = 0x546b36}), javaDark = _land(0x344c2b, 0.5, 0.0),
		javaDry = _land(0x8a7650, 0.8, 0.0), cityAsphalt = Mtl.lambert({color = 0x30373d}),
		cityAsphaltDark = Mtl.lambert({color = 0x20272b}), cityRoadMark = Mtl.basic({color = 0xd8c46f}),
		cityConcrete = _land(0x737d82, 0.0, 0.0), cityTower = _land(0x89969b, 0.0, 0.0),
		cityGlass = Mtl.basic({color = 0x5c9fb2, transparent = true, opacity = 0.72}),
		cityGlassDark = Mtl.basic({color = 0x285568, transparent = true, opacity = 0.82}),
		cityRoof = _land(0x4b555a, 0.35, 0.0), cityAccent = _land(0xb46a43, 0.0, 0.0),
		houseWall = _land(0xc6ae82, 0.0, 0.0), houseWallLight = _land(0xe1d4b8, 0.0, 0.0),
		houseRoofA = _land(0xa94b34, 0.7, 0.0), houseRoofB = _land(0x486c75, 0.7, 0.0),
		houseRoofDark = _land(0x593d35, 0.7, 0.0), garden = _land(0x486f36, 0.4, 0.0),
		riceWater = Tex.land_mat(0x4f8f83, 0.35, 1.0),
		riceWaterGlint = Mtl.basic({color = 0xa8d2c3, transparent = true, opacity = 0.52}),
		riceYoung = Tex.land_mat(0x78a64a, 1.0, 0.6), riceMature = Tex.land_mat(0xa6a94d, 1.0, 0.15),
		riceDark = Tex.land_mat(0x4e7c38, 1.0, 0.4), riceBund = _land(0x77613b, 0.0, 0.0),
		plantationSoil = Mtl.lambert({color = 0x624b31}), plantationLeaf = _land(0x42672d, 0.6, 0.0),
		plantationLeafLight = _land(0x698744, 0.6, 0.0),
		tropicalCanopy = _land(0x1f5935, 0.7, 0.0),
		tropicalCanopyLight = _land(0x34744a, 0.7, 0.0),
		tropicalCanopyDark = _land(0x123d2b, 0.7, 0.0),
		tropicalUnderstory = _land(0x2b6139, 0.6, 0.0), treeTrunk = Mtl.lambert({color = 0x5b4029}),
		palmLeaf = _land(0x3f7b3b, 0.5, 0.0), palmLeafLight = _land(0x6f984b, 0.5, 0.0),
		boardwalk = Mtl.lambert({color = 0x8a6540}), riverBank = Mtl.lambert({color = 0x806a43}),
		riverShallow = Mtl.lambert({color = 0x3c7980}), ocean = Mtl.lambert({color = 0x19566c}),
		oceanDeep = Mtl.lambert({color = 0x113e55}),
		oceanLine = Mtl.basic({color = 0x73a8ad, transparent = true, opacity = 0.28}),
		oceanIslandDry = Mtl.lambert({color = 0x8a7650}), oceanIslandGreen = Mtl.lambert({color = 0x344c2b}),
		kalimantan = Mtl.lambert({color = 0x315b32}), forest = Mtl.lambert({color = Palette.PAL.leaf}),
		javaRiver = Mtl.lambert({color = 0x285f6b}), kalimantanRiver = Mtl.lambert({color = 0x285f6b}),
		roof = _land(Palette.PAL.hazard, 0.7, 0.0), wall = _land(Palette.PAL.panel, 0.0, 0.0),
		slab = Mtl.lambert({color = Palette.PAL.concrete}),
		slabLine = Mtl.basic({color = Palette.PAL.white, transparent = true, opacity = 0.5}),
		pier = Mtl.lambert({color = Palette.PAL.wood}), sand = Mtl.lambert({color = 0xc9b183}),
		sandWet = Mtl.lambert({color = 0x9d8a66}),
		surf = Mtl.basic({color = 0xd9ecec, transparent = true, opacity = 0.55}),
		shallow = Mtl.lambert({color = 0x2f7f92}),
		cloud = Mtl.lambert({color = Palette.PAL.white, transparent = true, opacity = 0.34, depthWrite = false}),
		cloudShade = Mtl.lambert({color = Palette.PAL.panel, transparent = true, opacity = 0.22, depthWrite = false}),
		airC = Mtl.standard({color = Palette.PAL.hazard, roughness = 0.48, metalness = 0.35}),
		airB = Mtl.standard({color = Palette.PAL.steel, roughness = 0.4, metalness = 0.58}),
		airA = Mtl.standard({color = Palette.PAL.amber, roughness = 0.42, metalness = 0.5}),
		airArmor = Mtl.standard({color = 0x202a32, roughness = 0.34, metalness = 0.72}),
		airPanel = Mtl.standard({color = 0xb8c3c7, roughness = 0.4, metalness = 0.58}),
		airStripe = Mtl.standard({color = 0xe75b32, emissive = 0x471208, emissiveIntensity = 0.42, roughness = 0.38, metalness = 0.4}),
		airEngine = Mtl.standard({color = 0x111820, roughness = 0.3, metalness = 0.82}),
		airFan = Mtl.basic({color = 0x9de5ff, toneMapped = false}),
		airExhaust = Mtl.basic({color = 0x56bfff, transparent = true, opacity = 0.74, depthWrite = false, toneMapped = false}),
		airVapor = Mtl.basic({color = 0xd8f5ff, transparent = true, opacity = 0.38, depthWrite = false, toneMapped = false}),
		airFire = Mtl.basic({color = 0xff6a1f, transparent = true, opacity = 0.9, depthWrite = false, toneMapped = false}),
		airSpark = Mtl.basic({color = 0xffe08a, toneMapped = false}),
		ship = Mtl.standard({color = Palette.PAL.gunmetal, roughness = 0.58, metalness = 0.45}),
		shipDeck = Mtl.standard({color = Palette.PAL.concrete, roughness = 0.7, metalness = 0.2}),
		shipHullDark = Mtl.standard({color = 0x17252c, roughness = 0.62, metalness = 0.54}),
		shipTrim = Mtl.standard({color = 0xc54b35, roughness = 0.48, metalness = 0.35}),
		shipGlass = Mtl.standard({color = 0x5bc7e8, emissive = 0x123d50, emissiveIntensity = 0.72, roughness = 0.22, metalness = 0.42}),
		shipWake = Mtl.basic({color = 0xbbe8ef, transparent = true, opacity = 0.46, depthWrite = false}),
		groundArmor = Mtl.standard({color = 0x4b5b43, roughness = 0.68, metalness = 0.34}),
		groundArmorDark = Mtl.standard({color = 0x263229, roughness = 0.62, metalness = 0.48}),
		groundTrim = Mtl.standard({color = 0xd19a35, roughness = 0.48, metalness = 0.35}),
		groundOptic = Mtl.standard({color = 0x72d8ff, emissive = 0x164a65, emissiveIntensity = 0.82, roughness = 0.25, metalness = 0.45}),
		track = Mtl.standard({color = 0x151a18, roughness = 0.84, metalness = 0.36}),
		dark = Mtl.standard({color = Palette.PAL.ink, roughness = 0.48, metalness = 0.62}),
		glass = Mtl.standard({color = Palette.PAL.screenBg, emissive = Palette.PAL.techDim, emissiveIntensity = 0.45}),
		boss = Mtl.standard({color = Palette.PAL.gunmetal, roughness = 0.42, metalness = 0.66}),
		bossTrim = Mtl.standard({color = Palette.PAL.hazard, roughness = 0.5, metalness = 0.3}),
		bossGlow = Mtl.standard({color = Palette.PAL.amber, emissive = Palette.PAL.amberDim, emissiveIntensity = 0.8}),
		playerRound = Mtl.basic({color = 0xffe27a, toneMapped = false}),
		enemyRound = Mtl.basic({color = 0x55b8ff, toneMapped = false}),
		enemyHalo = Mtl.basic({color = 0x9fdcff, transparent = true, opacity = 0.5, depthWrite = false, toneMapped = false}),
		missile = Mtl.basic({color = 0xffe7ca, toneMapped = false}),
		missileFin = Mtl.standard({color = Palette.PAL.hazard, roughness = 0.5, metalness = 0.35}),
		money = Mtl.standard({color = Palette.PAL.amber, emissive = Palette.PAL.amberDim, emissiveIntensity = 0.65, metalness = 0.5}),
		health = Mtl.standard({color = Palette.PAL.white, emissive = Palette.PAL.hazard, emissiveIntensity = 0.4}),
		healthRed = Mtl.basic({color = Palette.PAL.hazard, toneMapped = false}),
		powerCase = Mtl.standard({color = Palette.PAL.ink, roughness = 0.5, metalness = 0.6}),
		bombPack = Mtl.standard({color = Palette.PAL.tech, emissive = Palette.PAL.techDim, emissiveIntensity = 0.8, metalness = 0.4}),
		fire = Mtl.basic({color = 0xff8a2b, transparent = true, opacity = 0.9, toneMapped = false}),
		flash = Mtl.basic({color = 0xffe3a1, transparent = true, opacity = 0.9, toneMapped = false}),
		bombFlash = Mtl.basic({color = 0xffe9bd, transparent = true, opacity = 0.0, depthWrite = false, toneMapped = false}),
		bombRing = Mtl.basic({color = 0xffd07a, transparent = true, opacity = 0.0, depthWrite = false, toneMapped = false}),
		smoke = Mtl.lambert({color = Palette.PAL.ink, transparent = true, opacity = 0.55, depthWrite = false}),
		debris = Mtl.standard({color = Palette.PAL.gunmetal, roughness = 0.65, metalness = 0.5}),
	}


static func pitched_roof_layout(w, h, raised = 0.0):
	if raised == null:
		raised = 0.0
	var half_run = w * 0.5 + 1.1
	var wall_top = 0.72 + raised + h
	var clearance_rise = flight_surface_ceiling() - wall_top - 1.05
	var rise = maxf(0.8, minf(minf(minf(w * 0.22, h * 0.65), 4.5), clearance_rise))
	var angle = atan2(rise, half_run)
	return {
		halfRun = half_run, rise = rise, angle = angle, panelLength = Kit.hypot(half_run, rise),
		centerAboveWall = rise * 0.5 + 0.18, eaveAboveWall = 0.18, ridgeAboveWall = rise + 0.18,
		leftRotationZ = angle, rightRotationZ = -angle,
	}


static func build_pitched_house(parent, m, x, z, w, d, h, rot, roof_mat, raised = 0.0):
	if raised == null:
		raised = 0.0
	var g = Grp.new()
	parent.add(g)
	g.position = Vector3(x, 0.0, z)
	g.rotation.y = rot
	if raised > 0.0:
		for sx in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				box(g, m.get("treeTrunk"), 0.75, raised + 0.8, 0.75, sx * w * 0.36, (raised + 0.8) * 0.5 + 0.7, sz * d * 0.34)
	var floor_y = 0.72 + raised
	box(g, m.get("cityConcrete"), w * 1.08, 0.55, d * 1.08, 0.0, floor_y, 0.0)
	box(g, m.get("houseWall"), w, h, d, 0.0, floor_y + h * 0.5, 0.0)
	var roof_layout = pitched_roof_layout(w, h, raised)
	for side in [-1.0, 1.0]:
		var roof = box(g, roof_mat, roof_layout.get("panelLength"), 0.58, d * 1.22, side * roof_layout.get("halfRun") * 0.5, floor_y + h + roof_layout.get("centerAboveWall"), 0.0)
		roof.rotation.z = -side * roof_layout.get("angle")
	box(g, m.get("houseRoofDark"), 0.7, 0.7, d * 1.22, 0.0, floor_y + h + roof_layout.get("ridgeAboveWall"), 0.0)
	g.user_data.pitchedRoof = Kit.merge([roof_layout, {ridgeHigh = true}])
	box(g, m.get("boardwalk"), w * 0.58, 0.45, 2.8, 0.0, floor_y + 0.1, d * 0.63)
	box(g, m.get("houseRoofDark"), w * 0.18, h * 0.56, 0.35, 0.0, floor_y + h * 0.34, d * 0.515)
	var tank_y = floor_y + h + roof_layout.get("ridgeAboveWall") + 1.15
	if Kit.band(floorf(x + z + 0.5), 1.0) == 0.0 and tank_y + 0.725 < flight_surface_ceiling() - 0.5:
		cylinder(g, m.get("cityRoof"), 1.15, 1.45, -w * 0.28, tank_y, -d * 0.15, "y", 10.0)
	return g


static func make_house_batch():
	return {
		slabs = [], walls = [], roofA = [], roofB = [], roofDark = [], terraces = [], doors = [],
		stilts = [], tanks = [],
	}


static func rotated_offset(x, z, ox, oz, ry):
	return {x = x + ox * cos(ry) + oz * sin(ry), z = z - ox * sin(ry) + oz * cos(ry)}


static func queue_pitched_house(batch, x, z, w, d, h, rot, roof_key, raised = 0.0):
	var floor_y = 0.72 + raised
	var roof_layout = pitched_roof_layout(w, h, raised)
	batch.get("slabs").append({x = x, y = floor_y, z = z, sx = w * 1.08, sy = 0.55, sz = d * 1.08, ry = rot})
	batch.get("walls").append({x = x, y = floor_y + h * 0.5, z = z, sx = w, sy = h, sz = d, ry = rot})
	for side in [-1.0, 1.0]:
		var p = rotated_offset(x, z, side * roof_layout.get("halfRun") * 0.5, 0.0, rot)
		batch[roof_key].append({
			x = p.x, y = floor_y + h + roof_layout.get("centerAboveWall"), z = p.z,
			sx = roof_layout.get("panelLength"), sy = 0.58, sz = d * 1.22, ry = rot,
			rz = -side * roof_layout.get("angle"),
		})
	batch.get("roofDark").append({
		x = x, y = floor_y + h + roof_layout.get("ridgeAboveWall"), z = z, sx = 0.7, sy = 0.7, sz = d * 1.22,
		ry = rot,
	})
	var terrace = rotated_offset(x, z, 0.0, d * 0.63, rot)
	batch.get("terraces").append({x = terrace.x, y = floor_y + 0.1, z = terrace.z, sx = w * 0.58, sy = 0.45, sz = 2.8, ry = rot})
	var door = rotated_offset(x, z, 0.0, d * 0.515, rot)
	batch.get("doors").append({x = door.x, y = floor_y + h * 0.34, z = door.z, sx = w * 0.18, sy = h * 0.56, sz = 0.35, ry = rot})
	if raised > 0.0:
		for sx in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				var p = rotated_offset(x, z, sx * w * 0.36, sz * d * 0.34, rot)
				batch.get("stilts").append({
					x = p.x, y = (raised + 0.8) * 0.5 + 0.7, z = p.z, sx = 0.75, sy = raised + 0.8, sz = 0.75, ry = rot,
				})
	if Kit.band(floorf(x + z + 0.5), 1.0) == 0.0:
		var p = rotated_offset(x, z, -w * 0.28, -d * 0.15, rot)
		var tank_y = floor_y + h + roof_layout.get("ridgeAboveWall") + 1.15
		if tank_y + 0.725 < flight_surface_ceiling() - 0.5:
			batch.get("tanks").append({x = p.x, y = tank_y, z = p.z, sx = 1.15, sy = 1.45, sz = 1.15, ry = rot})


static func flush_house_batch(parent, m, batch):
	var unit_box = func(): return Geo.box(1.0, 1.0, 1.0)
	tag_role(instance_batch(parent, unit_box.call(), m.get("cityConcrete"), batch.get("slabs")), "building")
	tag_role(instance_batch(parent, unit_box.call(), m.get("houseWall"), batch.get("walls")), "building")
	tag_role(instance_batch(parent, unit_box.call(), m.get("houseRoofA"), batch.get("roofA")), "building")
	tag_role(instance_batch(parent, unit_box.call(), m.get("houseRoofB"), batch.get("roofB")), "building")
	tag_role(instance_batch(parent, unit_box.call(), m.get("houseRoofDark"), batch.get("roofDark")), "building")
	tag_role(instance_batch(parent, unit_box.call(), m.get("boardwalk"), batch.get("terraces")), "building")
	tag_role(instance_batch(parent, unit_box.call(), m.get("houseRoofDark"), batch.get("doors")), "building")
	tag_role(instance_batch(parent, unit_box.call(), m.get("treeTrunk"), batch.get("stilts")), "building")
	tag_role(instance_batch(parent, Geo.cylinder(1.0, 1.0, 1.0, 8.0), m.get("cityRoof"), batch.get("tanks")), "building")


static func lhash(a, b, seed):
	var h = Kit.bxor(Kit.bxor(Kit.imul(Kit.i32(a), 374761393.0), Kit.imul(Kit.i32(b), 668265263.0)), Kit.imul(Kit.i32(seed), 1442695041.0))
	h = Kit.imul(Kit.bxor(h, Kit.ushr(h, 13.0)), 1274126177.0)
	return Kit.u32(Kit.bxor(h, Kit.ushr(h, 16.0))) / 4294967296.0


static func contour_at(x, z, seed):
	var a = 2.0 * PI * z / TILE_LENGTH
	var s = seed * 0.7
	var v = 0.5 + 0.3 * sin(x / 270.0 + sin(a) * 0.95 + s) + 0.15 * sin(x / 96.0 - sin(2.0 * a + 1.3) * 0.75 + s * 2.1) + 0.05 * sin(x / 41.0 + sin(3.0 * a + 0.4) * 0.5 + s * 3.7)
	return 0.0 if v < 0.0 else 1.0 if v > 1.0 else v


static func trunk_road_x(z):
	var a = 2.0 * PI * z / TILE_LENGTH
	return sin(a) * 34.0 + sin(2.0 * a + 0.9) * 15.0


static func jitter_grid(seed, half_x, sx, sz, fn):
	var rows = maxf(1.0, floorf(TILE_LENGTH / sz + 0.5))
	var step_ = TILE_LENGTH / rows
	var cols = maxf(1.0, ceilf(half_x * 2.0 / sx))
	var origin_x = -half_x + (half_x * 2.0 - cols * sx) * 0.5
	for r in Kit.count(rows):
		for c in Kit.count(cols):
			var jx = lhash(c, r, seed) - 0.5
			var jz = lhash(c, r, seed + 91.0) - 0.5
			fn.call(origin_x + (c + 0.5) * sx + jx * sx * 0.7, -TILE_LENGTH * 0.5 + (r + 0.5) * step_ + jz * step_ * 0.7, lhash(c, r, seed + 17.0), c, r)


static func merge_all(list):
	var o = {}
	for e in list:
		for k in Kit.or_(e.get("hitRadius"), {}).keys():
			o[k] = e.get("hitRadius")[k]
	return o


static func make_surface_batch():
	return {}


static func queue_surface(batch, key, t):
	if not Kit.at(batch, key):
		batch[key] = []
	batch[key].append(t)


static func tag_role(batch, role):
	if batch:
		batch.user_data.role = role
	return batch


static func flush_surface(parent, m, batch, role = null):
	var nodes = 0.0
	for key in batch:
		var list = batch[key]
		if not Kit.len_of(list):
			continue
		var boxes = list.filter(func(t): return not t.get("ribbon"))
		if boxes.size():
			var b = instance_batch(parent, Geo.box(1.0, 1.0, 1.0), m[key], boxes)
			if b and role:
				b.user_data.role = role
			nodes += 1.0
		var ribbons = list.filter(func(t): return t.get("ribbon"))
		if ribbons.size():
			var positions = []
			var indices = []
			var ranges = []
			var yaws = {}
			var xs = {}
			for r in ribbons:
				var start = positions.size() / 3.0
				for i in Kit.len_of(r.get("ribbon")):
					var p = r.get("ribbon")[i]
					var a = r.get("ribbon")[maxf(0.0, i - 1.0)]
					var b = r.get("ribbon")[minf(Kit.len_of(r.get("ribbon")) - 1.0, i + 1.0)]
					var len_ = Kit.or_(Kit.hypot(b.x - a.x, b.z - a.z), 1.0)
					yaws[floorf(atan2(b.x - a.x, b.z - a.z) * 20.0 + 0.5)] = true
					xs[floorf(p.x / 8.0 + 0.5)] = true
					var nx = Kit.nn(p.get("nx"), (b.z - a.z) / len_)
					var nz = Kit.nn(p.get("nz"), -(b.x - a.x) / len_)
					for side in [-1.0, 1.0]:
						var off = r.offset.call(p, i) + side * r.width.call(p, i) * 0.5
						positions.append_array([p.x + nx * off, r.y, p.z + nz * off])
					if i:
						var v = start + i * 2.0
						indices.append_array([v - 2.0, v, v - 1.0, v - 1.0, v, v + 1.0])
				ranges.append({
					start = start, count = Kit.len_of(r.get("ribbon")) * 2.0,
					kind = "trunk" if r.get("ribbon")[0].get("trunk") else "river" if r.get("ribbon")[0].get("river") else "path",
				})
			var geometry = Geo.buffer()
			geometry.set_attribute("position", Geo.attr(positions, 3.0))
			geometry.set_index(indices)
			geometry.compute_vertex_normals()
			var b = Msh.new(geometry, m[key])
			b.cast_shadow = false
			b.receive_shadow = false
			b.user_data.role = role
			b.user_data.pathRanges = ranges
			b.user_data.localTop = Kit.max_of(ribbons.map(func(r): return r.y))
			var half_x = 0.0
			var i = 0.0
			while i < positions.size():
				half_x = maxf(half_x, absf(positions[i]))
				i += 3.0
			b.user_data.localHalfX = half_x
			b.user_data.distinctYaw = yaws.size()
			b.user_data.distinctX = xs.size()
			parent.add(b)
			nodes += 1.0
	return nodes


static func queue_ribbon(batch, key, pts, width, y, offset = func(_a0 = null, _a1 = null): return 0.0):
	queue_surface(batch, key, {ribbon = pts, width = width, y = y, offset = offset})


static func smooth_path(pts):
	if pts[0].get("smooth"):
		return
	var was_trunk = pts[0].get("trunk")
	var was_river = pts[0].get("river")
	var out = []
	for i in Kit.count(Kit.len_of(pts) - 1.0):
		var a = pts[i]
		var b = pts[i + 1]
		var prev = Kit.or_(Kit.at(pts, i - 1.0), a)
		var next = Kit.or_(Kit.at(pts, i + 2.0), b)
		var steps = maxf(4.0, ceilf(Kit.hypot(b.x - a.x, b.z - a.z) / 12.0))
		for j in Kit.count(steps):
			var t = j / steps
			var t2 = t * t
			var t3 = t2 * t
			var p = {}
			for axis in ["x", "z"]:
				var m0 = (b[axis] - prev[axis]) * 0.5 if i else b[axis] - a[axis]
				var m1 = (next[axis] - a[axis]) * 0.5 if i + 2.0 < Kit.len_of(pts) else b[axis] - a[axis]
				p[axis] = (2.0 * t3 - 3.0 * t2 + 1.0) * a[axis] + (t3 - 2.0 * t2 + t) * m0 + (-2.0 * t3 + 3.0 * t2) * b[axis] + (t3 - t2) * m1
			out.append(p)
	out.append(pts[Kit.len_of(pts) - 1])
	pts.clear()
	for q in out:
		pts.append(q)
	pts[0].smooth = true
	pts[0].trunk = was_trunk
	pts[0].river = was_river


static func queue_path(batch, pts, width, opts = {}):
	smooth_path(pts)
	var surf = Kit.or_(opts.get("surface"), "cityAsphaltDark")
	var kerb = opts.get("kerb")
	var mark = opts.get("mark")
	var width_at = func(p = null, _a1 = null):
		return 20.0 + (width - 20.0) * pow(sin(PI * (p.z / TILE_LENGTH + 0.5)), 2.0) if pts[0].get("trunk") else width
	queue_ribbon(batch, surf, pts, width_at, Kit.nn(Kit.g(opts, "y"), 0.76) + 0.11)
	if kerb:
		for side in [-1.0, 1.0]:
			queue_ribbon(batch, kerb, pts, func(_a0 = null, _a1 = null): return 4.2, 1.14, func(p = null, _a1 = null): return side * (width_at.call(p) * 0.5 + 2.2))
	var marks = 0.0
	var distance = 0.0
	for i in range(1, Kit.len_of(pts)):
		var a = pts[i - 1]
		var b = pts[i]
		var dx = b.x - a.x
		var dz = b.z - a.z
		var len_ = Kit.hypot(dx, dz)
		if len_ < 0.001:
			continue
		var yaw = atan2(dx, dz)
		if mark:
			var dash = floorf(distance / 20.0) * 20.0
			var _go1 = false
			while true:
				if _go1:
					dash += 20.0
				_go1 = true
				if not (dash < distance + len_):
					break
				var start = maxf(distance, dash)
				var end = minf(distance + len_, dash + 10.0)
				if end - start < 0.000001:
					continue
				var t = ((start + end) * 0.5 - distance) / len_
				queue_surface(batch, mark, {x = a.x + dx * t, y = 1.01, z = a.z + dz * t, sx = 0.8, sy = 0.08, sz = end - start, ry = yaw})
				marks += 1.0
		distance += len_
	return marks


static func seg_distance(px, pz, ax, az, bx, bz):
	return sqrt(_seg_dist_sq(float(px), float(pz), float(ax), float(az), float(bx), float(bz)))


static func _seg_dist_sq(px: float, pz: float, ax: float, az: float, bx: float, bz: float) -> float:
	var dx := bx - ax
	var dz := bz - az
	var len2 := dx * dx + dz * dz
	var t := ((px - ax) * dx + (pz - az) * dz) / len2 if len2 > 1.0e-9 else 0.0
	if t < 0.0:
		t = 0.0
	elif t > 1.0:
		t = 1.0
	var ex := px - (ax + dx * t)
	var ez := pz - (az + dz * t)
	return ex * ex + ez * ez


static func add_road_corridor(list, pts, half):
	var n: int = pts.size()
	var xs := PackedFloat32Array()
	var zs := PackedFloat32Array()
	xs.resize(n)
	zs.resize(n)
	var min_x := INF; var max_x := -INF
	var min_z := INF; var max_z := -INF
	for i in n:
		var pt: Dictionary = pts[i]
		var x: float = float(pt["x"])
		var z: float = float(pt["z"])
		xs[i] = x
		zs[i] = z
		if x < min_x: min_x = x
		if x > max_x: max_x = x
		if z < min_z: min_z = z
		if z > max_z: max_z = z
	list.append({
		pts = pts, xs = xs, zs = zs, n = n,
		minX = min_x, maxX = max_x, minZ = min_z, maxZ = max_z,
		half = maxf(float(half), 15.0) if pts[0].get("trunk") else float(half),
	})


static func distance_to_roads(list, x, z):
	var fx: float = float(x)
	var fz: float = float(z)
	var best2 := INF
	for c in list:
		var xs: PackedFloat32Array = c["xs"]
		var zs: PackedFloat32Array = c["zs"]
		var n: int = c["n"]
		for i in range(1, n):
			var d2 := _seg_dist_sq(fx, fz, xs[i - 1], zs[i - 1], xs[i], zs[i])
			if d2 < best2:
				best2 = d2
	return sqrt(best2)


static func clear_of_roads_box(list, cx, cz, w, d, yaw):
	var fcx: float = float(cx)
	var fcz: float = float(cz)
	var hx: float = float(w) * 0.5
	var hz: float = float(d) * 0.5
	var box_r := sqrt(hx * hx + hz * hz)
	var fyaw: float = float(yaw)
	var co := cos(-fyaw)
	var si := sin(-fyaw)
	for c in list:
		var half: float = c["half"]
		var m := half + box_r
		if fcx < float(c["minX"]) - m or fcx > float(c["maxX"]) + m or fcz < float(c["minZ"]) - m or fcz > float(c["maxZ"]) + m:
			continue
		var half2 := half * half
		var xs: PackedFloat32Array = c["xs"]
		var zs: PackedFloat32Array = c["zs"]
		var n: int = c["n"]
		for i in range(1, n):
			var ax := xs[i - 1]
			var bx := xs[i]
			if fcx < minf(ax, bx) - m or fcx > maxf(ax, bx) + m:
				continue
			var az := zs[i - 1]
			var bz := zs[i]
			if fcz < minf(az, bz) - m or fcz > maxf(az, bz) + m:
				continue
			var dax := ax - fcx
			var daz := az - fcz
			var lax := dax * co + daz * si
			var laz := -dax * si + daz * co
			var dbx := bx - fcx
			var dbz := bz - fcz
			var lbx := dbx * co + dbz * si
			var lbz := -dbx * si + dbz * co
			var pax := maxf(0.0, absf(lax) - hx)
			var paz := maxf(0.0, absf(laz) - hz)
			var best2 := pax * pax + paz * paz
			if best2 < half2:
				return false
			var pbx := maxf(0.0, absf(lbx) - hx)
			var pbz := maxf(0.0, absf(lbz) - hz)
			var b2 := pbx * pbx + pbz * pbz
			if b2 < half2:
				return false
			if _seg_dist_sq(-hx, -hz, lax, laz, lbx, lbz) < half2: return false
			if _seg_dist_sq(hx, -hz, lax, laz, lbx, lbz) < half2: return false
			if _seg_dist_sq(hx, hz, lax, laz, lbx, lbz) < half2: return false
			if _seg_dist_sq(-hx, hz, lax, laz, lbx, lbz) < half2: return false
	return true


static func clear_of_roads(list, x, z, radius):
	var fx: float = float(x)
	var fz: float = float(z)
	var fr: float = float(radius)
	for c in list:
		var lim: float = float(c["half"]) + fr
		if fx < float(c["minX"]) - lim or fx > float(c["maxX"]) + lim or fz < float(c["minZ"]) - lim or fz > float(c["maxZ"]) + lim:
			continue
		var lim2 := lim * lim
		var xs: PackedFloat32Array = c["xs"]
		var zs: PackedFloat32Array = c["zs"]
		var n: int = c["n"]
		for i in range(1, n):
			var ax := xs[i - 1]
			var bx := xs[i]
			if fx < minf(ax, bx) - lim or fx > maxf(ax, bx) + lim:
				continue
			var az := zs[i - 1]
			var bz := zs[i]
			if fz < minf(az, bz) - lim or fz > maxf(az, bz) + lim:
				continue
			if _seg_dist_sq(fx, fz, ax, az, bx, bz) < lim2:
				return false
	return true


static func queue_river(batch, pts, width, keys):
	smooth_path(pts)
	var width_at = func(p = null, _a1 = null):
		return Kit.nn(Kit.g(p, "w"), 1.0) * (46.0 + (width - 46.0) * pow(sin(PI * (p.z / TILE_LENGTH + 0.5)), 2.0) if pts[0].get("river") else width)
	queue_ribbon(batch, keys.get("bank"), pts, func(p = null, _a1 = null): return width_at.call(p) + 15.0, 1.045)
	queue_ribbon(batch, keys.get("water"), pts, width_at, 1.2)
	queue_ribbon(batch, keys.get("shallow"), pts, func(p = null, _a1 = null): return width_at.call(p) * 0.2, 1.23, func(p = null, _a1 = null): return -width_at.call(p) * 0.34)
	return Kit.len_of(pts) - 1.0


static func river_path(center_x, seed, amp, segments = 18.0):
	segments = maxf(96.0, segments)
	var key = floorf(seed * 131.0 + 0.5)
	var sign_ = func(k): return -1.0 if lhash(k, key, 0x5e1) < 0.5 else 1.0
	var a1 = amp * 0.5 * (0.75 + lhash(1.0, key, 0x77) * 0.5) * sign_.call(1.0)
	var a2 = amp * 0.22 * (0.5 + lhash(2.0, key, 0x77) * 0.9) * sign_.call(2.0)
	var a3 = amp * 0.09 * (0.4 + lhash(3.0, key, 0x77) * 1.0) * sign_.call(3.0)
	var pts = []
	for i in Kit.count(segments, true):
		var t = float(i) / segments
		var z = -TILE_LENGTH * 0.5 + t * TILE_LENGTH
		var a = 2.0 * PI * t
		var win = pow(sin(PI * t), 2.0)
		pts.append({
			x = center_x + win * (a1 * (1.0 - cos(a)) + a2 * (1.0 - cos(2.0 * a)) + a3 * (1.0 - cos(3.0 * a))),
			z = z, nx = 1.0, nz = 0.0, w = 0.955 + 0.175 * win * sin(3.0 * a),
		})
	pts[0].smooth = true
	pts[0].river = center_x == KAL_RIVER_X
	return pts


static func sample_river_x(pts, z):
	var n = Kit.len_of(pts) - 1.0
	var t = (z + TILE_LENGTH * 0.5) / TILE_LENGTH * n
	var k = maxf(0.0, minf(n - 1.0, floorf(t)))
	return pts[k].x + (pts[k + 1].x - pts[k].x) * (t - k)


static func river_join(pts):
	var n = Kit.len_of(pts) - 1.0
	var max_slope = 0.0
	for i in range(1, Kit.count(n, true)):
		max_slope = maxf(max_slope, absf((pts[i].x - pts[i - 1].x) / (pts[i].z - pts[i - 1].z)))
	return {
		x0 = pts[0].x, x1 = pts[n].x, maxSlope = max_slope,
		slope0 = (pts[1].x - pts[0].x) / (pts[1].z - pts[0].z),
		slope1 = (pts[n].x - pts[n - 1].x) / (pts[n].z - pts[n - 1].z),
	}


static func trunk_road_path(offset_x, segments = 10.0):
	segments = maxf(64.0, segments)
	var pts = []
	for i in Kit.count(segments, true):
		var z = -TILE_LENGTH * 0.5 + float(i) / segments * TILE_LENGTH
		pts.append({x = offset_x + trunk_road_x(z), z = z, nx = 1.0, nz = 0.0})
	pts[0].smooth = true
	pts[0].trunk = true
	return pts


static func build_river_boat(parent, m, x, z, yaw, scale_ = 1.0):
	var g = Grp.new()
	parent.add(g)
	g.position = Vector3(x, 1.75, z)
	g.rotation.y = yaw
	box(g, m.get("houseRoofDark"), 3.5 * scale_, 0.8, 11.0 * scale_, 0.0, 0.0, 0.0)
	var bow = mesh(g, Geo.cone(2.45 * scale_, 5.0 * scale_, 4.0), m.get("houseRoofDark"), 0.0, 0.0, 7.2 * scale_)
	bow.rotation.x = PI * 0.5
	bow.rotation.y = PI * 0.25
	box(g, m.get("boardwalk"), 2.2 * scale_, 0.35, 6.0 * scale_, 0.0, 0.55, -0.5 * scale_)
	return g


static func queue_boat(batch, x, z, yaw, scale_):
	queue_surface(batch, "houseRoofDark", {x = x, y = 1.75, z = z, sx = 3.5 * scale_, sy = 0.8, sz = 11.0 * scale_, ry = yaw})
	var cab = rotated_offset(x, z, 0.0, -0.5 * scale_, yaw)
	queue_surface(batch, "boardwalk", {x = cab.x, y = 2.3, z = cab.z, sx = 2.2 * scale_, sy = 0.35, sz = 6.0 * scale_, ry = yaw})


static func _merge_layer_insts(layer: Node3D) -> void:
	var box_list: Array = []
	var cyl_list: Array = []
	var box_n := 0
	var cyl_n := 0
	for c in layer.get_children():
		if not (c is Inst):
			continue
		var g = c.geometry
		var m = c.material
		if g == null or m == null or m.textured or m.is_clear() or m.kind != "lambert":
			continue
		var n: int = c.multimesh.instance_count
		if n <= 0:
			continue
		if g.type == "box" and g.p.size() >= 3 and absf(float(g.p[0]) - 1.0) < 0.001 and absf(float(g.p[1]) - 1.0) < 0.001 and absf(float(g.p[2]) - 1.0) < 0.001:
			box_list.append(c)
			box_n += n
		elif g.type == "cylinder" and g.p.size() >= 3 and absf(float(g.p[0]) - 1.0) < 0.001 and absf(float(g.p[1]) - 1.0) < 0.001 and absf(float(g.p[2]) - 1.0) < 0.001:
			cyl_list.append(c)
			cyl_n += n
	for pair in [[box_list, box_n, Geo.box(1.0, 1.0, 1.0)], [cyl_list, cyl_n, Geo.cylinder(1.0, 1.0, 1.0, 6.0)]]:
		var list: Array = pair[0]
		var total: int = pair[1]
		if list.size() < 2 or total <= 0:
			continue
		var merged := _make_colored_inst(pair[2], _s10_vcol_lambert_mtl(), total)
		var out_i := 0
		var top := -INF
		var half_x := 0.0
		for c in list:
			var mm: MultiMesh = c.multimesh
			var cnt := mm.instance_count
			var col: Color = c.material.color
			var cxf: Transform3D = c.transform
			var has_xf := cxf != Transform3D.IDENTITY
			for i in cnt:
				var xf := cxf * mm.get_instance_transform(i) if has_xf else mm.get_instance_transform(i)
				merged.multimesh.set_instance_transform(out_i, xf)
				merged.multimesh.set_instance_color(out_i, col)
				out_i += 1
			if c.user_data.has("localTop"):
				top = maxf(top, float(c.user_data["localTop"]))
			if c.user_data.has("localHalfX"):
				half_x = maxf(half_x, float(c.user_data["localHalfX"]))
			layer.remove_child(c)
			c.queue_free()
		merged.user_data.localTop = top
		merged.user_data.localHalfX = half_x
		layer.add(merged)


static func optimize_static_scenery(group):
	for layer in group.get_children():
		if layer is Node3D:
			_merge_layer_insts(layer)
	var _fn1 = func(o):
		if o.get("isMesh") or o.get("isInstancedMesh"):
			o.cast_shadow = false
			o.receive_shadow = false
	group.traverse(_fn1)


static func scenery_render_census(group):
	var census = {drawNodes = 0.0, batches = 0.0, instances = 0.0, shadowCasters = 0.0}
	var _fn1 = func(o):
		if not (o.get("isMesh") or o.get("isInstancedMesh")):
			return
		census.drawNodes += 1.0
		if o.get("isInstancedMesh"):
			census.batches += 1.0
			census.instances += o.get("count")
		if o.cast_shadow:
			census.shadowCasters += 1.0
	group.traverse(_fn1)
	return census


static func build_java_urban(parent = null, m = null, index = null):
	var buildings = [0.0]
	var roads = 0.0
	var rooftop_details = [0.0]
	var sidewalks = 0.0
	var traffic = 0.0
	var tower_count = [0.0]
	var shophouses = [0.0]
	var kampung = [0.0]
	var parcels = [0.0]
	var blocked_parcels = [0.0]
	var road = make_surface_batch()
	var surf = make_surface_batch()
	var house_batch = make_house_batch()
	var podiums = []
	var tower_bases = []
	var accent_bases = []
	var towers = []
	var wall_towers = []
	var glass_bands = []
	var roofs = []
	var roof_units = []
	var roof_tanks = []
	var trees = []
	var crowns = []
	var keepout = []
	var main_road = trunk_road_path(0.0)
	queue_path(road, main_road, 34.0, {kerb = "cityConcrete", mark = "cityRoadMark"})
	add_road_corridor(keepout, main_road, 17.0 + 5.0)
	roads += 1.0
	sidewalks += 2.0
	for bx in [-620.0, 620.0]:
		var side = trunk_road_path(bx, 8.0)
		queue_path(road, side, 26.0, {kerb = "cityConcrete", mark = "cityRoadMark"})
		add_road_corridor(keepout, side, 13.0 + 5.0)
		roads += 1.0
		sidewalks += 2.0
	var cross_z = []
	for i in 2:
		var z0 = -TILE_LENGTH * 0.5 + (i + 0.5) * (TILE_LENGTH / 2.0)
		var pts = []
		for k in 9:
			var x = -CONTENT_HALF_X - 30.0 + k / 8.0 * (CONTENT_HALF_X * 2.0 + 60.0)
			pts.append({x = x, z = z0 + sin(k * 0.8 + index) * 16.0})
		cross_z.append(pts)
		queue_path(road, pts, 22.0, {kerb = "cityConcrete", mark = "cityRoadMark"})
		add_road_corridor(keepout, pts, 11.0 + 5.0)
		roads += 1.0
		sidewalks += 2.0
	var _fn1 = func(x = null, z = null, u = null, c = null, r = null):
		var d_road = distance_to_roads(keepout, x, z)
		parcels[0] += 1.0
		var yaw = (lhash(c, r, index + 61.0) - 0.5) * 0.55
		var kind = "ruko" if d_road < 52.0 else "tower" if u > 0.45 else "kampung" if u > 0.14 else "open"
		if kind == "tower":
			var h = 14.0 + u * 34.0
			var w = 34.0 + lhash(c, r, index + 3.0) * 20.0
			var d = 30.0 + lhash(c, r, index + 9.0) * 18.0
			if not clear_of_roads_box(keepout, x, z, w + 12.0, d + 12.0, yaw):
				blocked_parcels[0] += 1.0
				return
			podiums.append({x = x, y = 1.25, z = z, sx = w + 12.0, sy = 1.2, sz = d + 12.0, ry = yaw})
			(accent_bases if u > 0.85 else tower_bases).append({x = x, y = 2.0 + h * 0.17, z = z, sx = w, sy = h * 0.34, sz = d, ry = yaw})
			(towers if u > 0.5 else wall_towers).append({x = x, y = 2.0 + h * 0.67, z = z, sx = w * 0.78, sy = h * 0.66, sz = d * 0.76, ry = yaw})
			glass_bands.append({x = x, y = 2.0 + h * 0.38, z = z, sx = w * 0.82, sy = 1.1, sz = d * 0.8, ry = yaw})
			roofs.append({x = x, y = h + 2.6, z = z, sx = w * 0.72, sy = 0.7, sz = d * 0.7, ry = yaw})
			roof_units.append({x = x - w * 0.17, y = h + 3.8, z = z, sx = w * 0.2, sy = 1.8, sz = d * 0.25, ry = yaw})
			if fmod(c, 2.0) == 0.0:
				roof_tanks.append({x = x + w * 0.18, y = h + 4.2, z = z, sx = 2.1, sy = 3.2, sz = 2.1})
				rooftop_details[0] += 2.0
			else:
				rooftop_details[0] += 1.0
			buildings[0] += 1.0
			tower_count[0] += 1.0
		elif kind == "ruko":
			var n = 3.0 + floorf(u * 4.0)
			var unit = 17.0 + u * 5.0
			for k in Kit.count(n):
				var p = rotated_offset(x, z, (k - (n - 1.0) * 0.5) * unit, 0.0, yaw)
				if not clear_of_roads(keepout, p.x, p.z, unit * 0.75):
					continue
				queue_pitched_house(house_batch, p.x, p.z, unit - 1.5, 22.0 + lhash(c, r + k, index) * 8.0, 6.0 + fmod(k, 2.0) * 1.6, yaw, "roofDark" if fmod(c + k, 2.0) else "roofB")
				buildings[0] += 1.0
				shophouses[0] += 1.0
				rooftop_details[0] += 1.0
			if clear_of_roads(keepout, x, z, maxf(n * unit + 8.0, 30.0) * 0.5):
				queue_surface(surf, "cityConcrete", {x = x, y = 0.9, z = z, sx = n * unit + 8.0, sy = 0.3, sz = 30.0, ry = yaw})
		elif kind == "kampung":
			var n = 2.0 + floorf(u * 5.0)
			for k in Kit.count(n):
				var hx = lhash(c * 7.0 + k, r, index + 41.0)
				var hz = lhash(c, r * 7.0 + k, index + 43.0)
				if not clear_of_roads(keepout, x + (hx - 0.5) * 92.0, z + (hz - 0.5) * 52.0, 13.0):
					continue
				queue_pitched_house(house_batch, x + (hx - 0.5) * 92.0, z + (hz - 0.5) * 52.0, 13.0 + hx * 5.0, 11.0 + hz * 4.0, 4.5 + hx * 1.8, (lhash(c + k, r, index + 47.0) - 0.5) * 2.4, "roofA" if hz > 0.5 else "roofDark")
				buildings[0] += 1.0
				kampung[0] += 1.0
				rooftop_details[0] += 1.0
		else:
			if not clear_of_roads(keepout, x, z, (66.0 + u * 40.0) * 0.5):
				return
			queue_surface(surf, "garden", {x = x, y = 0.88, z = z, sx = 66.0 + u * 40.0, sy = 0.24, sz = 40.0 + u * 20.0, ry = yaw})
			for k in 3:
				var tx = x + (lhash(c + k, r, index + 71.0) - 0.5) * 76.0
				var tz = z + (lhash(c, r + k, index + 73.0) - 0.5) * 40.0
				trees.append({x = tx, y = 4.2, z = tz, sx = 1.1, sy = 7.0, sz = 1.1})
				crowns.append({x = tx, y = 8.0, z = tz, sx = 6.4 + u * 3.0, sy = 1.0, sz = 6.0 + u * 2.6})
	jitter_grid(index * 31.0 + 5.0, CONTENT_HALF_X, 150.0, 68.0, _fn1)
	var car_bodies = []
	var car_cabins = []
	for i in 54:
		var z = -TILE_LENGTH * 0.5 + fmod(i * 97.0, TILE_LENGTH)
		var base = -620.0 if fmod(i, 5.0) == 0.0 else 620.0 if fmod(i, 5.0) == 1.0 else 0.0
		var x = base + trunk_road_x(z) + (fmod(i, 3.0) - 1.0) * 9.0
		var ry = atan2(trunk_road_x(z + 12.0) - trunk_road_x(z - 12.0), 24.0)
		car_bodies.append({x = x, y = 1.8, z = z, sx = 4.2, sy = 1.1, sz = 9.0, ry = ry})
		var cab = rotated_offset(x, z, 0.0, -0.4, ry)
		car_cabins.append({x = cab.x, y = 2.7, z = cab.z, sx = 3.6, sy = 0.8, sz = 4.1, ry = ry})
		traffic += 1.0
	for i in 66:
		var pts = cross_z[fmod(i, cross_z.size())]
		var t = fmod(i * 173.0, 1000.0) / 1000.0 * 8.0
		var k = minf(7.0, floorf(t))
		var f = t - k
		var x = pts[k].x + (pts[k + 1].x - pts[k].x) * f
		var z = pts[k].z + (pts[k + 1].z - pts[k].z) * f + (6.0 if fmod(i, 2.0) else -6.0)
		var ry = atan2(pts[k + 1].x - pts[k].x, pts[k + 1].z - pts[k].z)
		car_bodies.append({x = x, y = 1.8, z = z, sx = 4.2, sy = 1.1, sz = 9.0, ry = ry})
		var cab = rotated_offset(x, z, 0.0, -0.4, ry)
		car_cabins.append({x = cab.x, y = 2.7, z = cab.z, sx = 3.6, sy = 0.8, sz = 4.1, ry = ry})
		traffic += 1.0
	var tower_squash = compress_above([tower_bases, accent_bases, towers, wall_towers, glass_bands, roofs, roof_units, roof_tanks], 2.0, flight_surface_ceiling())
	var unit_box = func(): return Geo.box(1.0, 1.0, 1.0)
	var nodes = flush_surface(parent, m, road, "road") + flush_surface(parent, m, surf)
	flush_house_batch(parent, m, house_batch)
	tag_role(instance_batch(parent, unit_box.call(), m.get("cityConcrete"), podiums), "building")
	tag_role(instance_batch(parent, unit_box.call(), m.get("cityTower"), tower_bases), "building")
	tag_role(instance_batch(parent, unit_box.call(), m.get("cityAccent"), accent_bases), "building")
	tag_role(instance_batch(parent, unit_box.call(), m.get("cityTower"), towers), "building")
	tag_role(instance_batch(parent, unit_box.call(), m.get("wall"), wall_towers), "building")
	tag_role(instance_batch(parent, unit_box.call(), m.get("cityGlassDark"), glass_bands), "building")
	tag_role(instance_batch(parent, unit_box.call(), m.get("cityRoof"), roofs), "building")
	tag_role(instance_batch(parent, unit_box.call(), m.get("dark"), roof_units), "building")
	tag_role(instance_batch(parent, Geo.cylinder(1.0, 1.0, 1.0, 6.0), m.get("cityRoof"), roof_tanks), "building")
	tag_role(instance_batch(parent, unit_box.call(), m.get("cityAccent"), car_bodies), "vehicle")
	tag_role(instance_batch(parent, unit_box.call(), m.get("cityGlassDark"), car_cabins), "vehicle")
	instance_batch(parent, Geo.cylinder(1.0, 1.0, 1.0, 6.0), m.get("treeTrunk"), trees)
	instance_batch(parent, Geo.cylinder(1.0, 1.0, 1.0, 6.0), m.get("javaDark"), crowns)
	return {
		zone = "urban", buildings = buildings[0], roads = roads, rooftopDetails = rooftop_details[0],
		sidewalks = sidewalks, traffic = traffic, architecturalLayers = buildings[0] * 4.0,
		towers = tower_count[0], shophouses = shophouses[0], kampung = kampung[0], parcels = parcels[0],
		blockedParcels = blocked_parcels[0], towerSquash = tower_squash, renderBatches = 13.0 + nodes,
	}


static func build_java_housing(parent = null, m = null, index = null):
	var houses = [0.0]
	var roads = 0.0
	var gardens = [0.0]
	var drains = 0.0
	var pitched_roofs = [0.0]
	var road = make_surface_batch()
	var surf = make_surface_batch()
	var house_batch = make_house_batch()
	var trees = []
	var crowns = []
	var keepout = []
	var main_road = trunk_road_path(0.0)
	queue_path(road, main_road, 30.0, {kerb = "cityConcrete", mark = "cityRoadMark"})
	add_road_corridor(keepout, main_road, 15.0 + 5.0)
	roads += 1.0
	var lanes = []
	for i in 4:
		var z0 = -TILE_LENGTH * 0.5 + (i + 0.5) * (TILE_LENGTH / 4.0)
		var pts = []
		for k in 10:
			var x = -CONTENT_HALF_X - 20.0 + k / 9.0 * (CONTENT_HALF_X * 2.0 + 40.0)
			pts.append({x = x, z = z0 + sin(k * 0.7 + i * 1.9 + index) * 19.0})
		lanes.append(pts)
		queue_path(road, pts, 15.0, {kerb = "cityConcrete"})
		add_road_corridor(keepout, pts, 7.5 + 5.0)
		roads += 1.0
		for side in [-1.0, 1.0]:
			for k in range(1, pts.size()):
				var a = pts[k - 1]
				var b = pts[k]
				var yaw = atan2(b.x - a.x, b.z - a.z)
				queue_surface(surf, "javaRiver", {
					x = (a.x + b.x) * 0.5 + cos(yaw) * side * 11.0, y = 1.05,
					z = (a.z + b.z) * 0.5 - sin(yaw) * side * 11.0, sx = 2.2, sy = 0.24,
					sz = Kit.hypot(b.x - a.x, b.z - a.z) + 1.0, ry = yaw,
				})
		drains += 2.0
	var lane_z = func(x, i):
		var pts = lanes[i]
		var t = (x + CONTENT_HALF_X + 20.0) / (CONTENT_HALF_X * 2.0 + 40.0) * 9.0
		var k = maxf(0.0, minf(8.0, floorf(t)))
		return pts[k].z + (pts[k + 1].z - pts[k].z) * (t - k)
	var _fn1 = func(x = null, z = null, u = null, c = null, r = null):
		var lane = maxf(0.0, minf(3.0, floorf((z + TILE_LENGTH * 0.5) / (TILE_LENGTH / 4.0) - 0.5 + 0.5)))
		var lz = lane_z.call(x, lane)
		var side = 1.0 if z > lz else -1.0
		var hz = lz + side * (26.0 + u * 16.0)
		if absf(hz) > TILE_LENGTH * 0.5 + 12.0:
			return
		if not clear_of_roads(keepout, x, hz, 13.0):
			return
		if u < 0.13:
			queue_surface(surf, "garden", {x = x, y = 0.9, z = hz, sx = 44.0, sy = 0.3, sz = 30.0})
			for k in 3:
				var tx = x + (k - 1.0) * 13.0 + (u - 0.5) * 8.0
				trees.append({x = tx, y = 4.2, z = hz, sx = 1.1, sy = 7.0, sz = 1.1})
				crowns.append({x = tx, y = 8.0, z = hz, sx = 6.6, sy = 1.0, sz = 6.0})
			gardens[0] += 1.0
			return
		var slope = (lane_z.call(x + 8.0, lane) - lane_z.call(x - 8.0, lane)) / 16.0
		var ry = atan(slope) + (lhash(c, r, index + 29.0) - 0.5) * 1.5
		var w = 15.0 + u * 8.0
		var d = 12.0 + lhash(c, r, index + 31.0) * 7.0
		queue_pitched_house(house_batch, x, hz, w, d, 5.0 + u * 2.5, ry, "roofDark" if fmod(c + r, 3.0) == 0.0 else "roofA" if fmod(c + r, 2.0) else "roofB")
		queue_surface(surf, "garden", {x = x, y = 0.88, z = hz + side * d * 0.72, sx = w + 8.0, sy = 0.22, sz = 7.0, ry = ry})
		if u > 0.62:
			trees.append({x = x + w * 0.7, y = 3.6, z = hz + side * 9.0, sx = 1.0, sy = 6.0, sz = 1.0})
			crowns.append({x = x + w * 0.7, y = 7.0, z = hz + side * 9.0, sx = 5.4, sy = 0.9, sz = 5.0})
		houses[0] += 1.0
		gardens[0] += 1.0
		pitched_roofs[0] += 1.0
	jitter_grid(index * 17.0 + 3.0, CONTENT_HALF_X, 88.0, 34.0, _fn1)
	var nodes = flush_surface(parent, m, road, "road") + flush_surface(parent, m, surf)
	flush_house_batch(parent, m, house_batch)
	instance_batch(parent, Geo.cylinder(1.0, 1.0, 1.0, 6.0), m.get("treeTrunk"), trees)
	instance_batch(parent, Geo.cylinder(1.0, 1.0, 1.0, 6.0), m.get("javaDark"), crowns)
	return {
		zone = "housing", houses = houses[0], roads = roads, gardens = gardens[0], drains = drains,
		pitchedRoofs = pitched_roofs[0], streetTrees = trees.size(), batches = 11.0 + nodes,
	}


static func build_java_rice_fields(parent = null, m = null, index = null):
	var paddies = 0.0
	var bunds = 0.0
	var irrigation = 0.0
	var crop_rows = 0.0
	var water_glints = 0.0
	var surf = make_surface_batch()
	var road = make_surface_batch()
	var crops = []
	var glints = []
	var keepout = []
	box(parent, m.get("riceBund"), CONTENT_HALF_X * 2.0 + 60.0, 0.2, TILE_LENGTH + 6.0, 0.0, 0.74, 0.0)
	var trunk = trunk_road_path(0.0)
	queue_path(road, trunk, 16.0, {surface = "javaDry"})
	add_road_corridor(keepout, trunk, 8.0 + 3.0)
	for i in 2:
		var z0 = -TILE_LENGTH * 0.5 + (i + 0.5) * (TILE_LENGTH / 2.0)
		var pts = []
		for k in 9:
			var x = -CONTENT_HALF_X - 20.0 + k / 8.0 * (CONTENT_HALF_X * 2.0 + 40.0)
			pts.append({x = x, z = z0 + sin(k * 0.9 + index * 1.3) * 22.0})
		queue_path(road, pts, 11.0, {surface = "javaDry"})
		add_road_corridor(keepout, pts, 5.5 + 3.0)
	var row_frac = [0.0, 0.28, 0.55, 0.78, 1.0]
	var col_x = [-CONTENT_HALF_X]
	var i = 0.0
	while col_x[col_x.size() - 1] < CONTENT_HALF_X:
		var w = 132.0 + lhash(i, index, 71.0) * 128.0
		col_x.append(minf(CONTENT_HALF_X, col_x[col_x.size() - 1] + w))
		i += 1.0
	var bund = 2.6
	for br in Kit.count(row_frac.size() - 1.0):
		var z0 = -TILE_LENGTH * 0.5 + row_frac[br] * TILE_LENGTH
		var z1 = -TILE_LENGTH * 0.5 + row_frac[br + 1] * TILE_LENGTH
		for bc in Kit.count(col_x.size() - 1.0):
			var x0 = col_x[bc]
			var x1 = col_x[bc + 1]
			var cx = (x0 + x1) * 0.5
			var cz = (z0 + z1) * 0.5
			var u = lhash(bc, br, index + 13.0)
			if u > 0.93:
				continue
			var terrace = floorf(contour_at(cx, cz, index) * 7.0 + 0.5) * 0.15
			var cols = 2.0 + floorf(lhash(bc, br, index + 17.0) * 4.0)
			var rows = 1.0 + floorf(lhash(bc, br, index + 19.0) * 3.0)
			var pw = (x1 - x0) / cols
			var pd = (z1 - z0) / rows
			for pr in Kit.count(rows):
				for pc in Kit.count(cols):
					var px = x0 + (pc + 0.5) * pw
					var pz = z0 + (pr + 0.5) * pd
					var w = pw - bund
					var d = pd - bund
					if w < 8.0 or d < 8.0:
						continue
					if not clear_of_roads_box(keepout, px, pz, w, d, 0.0):
						continue
					var phase = lhash(pc + bc * 17.0, pr + br * 23.0, index + 29.0)
					var key = "riceWater" if phase < 0.28 else "riceYoung" if phase < 0.52 else "riceMature" if phase < 0.8 else "javaDry"
					queue_surface(surf, key, {x = px, y = 0.78 + terrace, z = pz, sx = w, sy = 0.24, sz = d})
					if key == "riceWater":
						var k = -1.0
						while k <= 1.0:
							glints.append({x = px + k * w * 0.26, y = 1.04 + terrace, z = pz, sx = w * 0.18, sy = 0.05, sz = 0.7})
							water_glints += 1.0
							k += 1.0
					elif key != "javaDry":
						var along = w >= d
						var n = maxf(3.0, minf(6.0, floorf((d if along else w) / 9.0)))
						for k in Kit.count(n):
							var t = (k + 0.5) / n - 0.5
							crops.append({x = px, y = 1.08 + terrace, z = pz + t * d, sx = w * 0.88, sy = 0.35, sz = 1.2} if along else {x = px + t * w, y = 1.08 + terrace, z = pz, sx = 1.2, sy = 0.35, sz = d * 0.88})
							crop_rows += 1.0
					paddies += 1.0
			bunds += 1.0
	for bc in [2.0, 5.0, 8.0]:
		if bc >= col_x.size():
			continue
		var x = col_x[bc]
		queue_surface(surf, "javaRiver", {x = x, y = 1.0, z = 0.0, sx = 5.0, sy = 0.3, sz = TILE_LENGTH + 6.0})
		irrigation += 1.0
	queue_river(surf, river_path(470.0 if fmod(index, 2.0) else -470.0, index * 0.9, 52.0, 9.0), 15.0, {bank = "riceBund", water = "javaRiver", shallow = "riceWaterGlint"})
	irrigation += 1.0
	var house_batch = make_house_batch()
	var trees = []
	var crowns = []
	for i2 in 9:
		var hx = -CONTENT_HALF_X + 110.0 + i2 * ((CONTENT_HALF_X * 2.0 - 220.0) / 8.0) + (lhash(i2, index, 5.0) - 0.5) * 60.0
		var hz = -TILE_LENGTH * 0.4 + lhash(i2, index, 9.0) * TILE_LENGTH * 0.8
		if not clear_of_roads(keepout, hx, hz, 18.0):
			continue
		queue_pitched_house(house_batch, hx, hz, 12.0, 9.0, 4.0, (lhash(i2, index, 11.0) - 0.5) * 2.2, "roofA", 1.2)
		for k in 3:
			var tx = hx + (k - 1.0) * 11.0 + (lhash(i2, k, index) - 0.5) * 9.0
			var tz = hz + 16.0 + (lhash(k, i2, index) - 0.5) * 12.0
			trees.append({x = tx, y = 4.6, z = tz, sx = 1.1, sy = 7.8, sz = 1.1})
			crowns.append({x = tx, y = 8.6, z = tz, sx = 6.2, sy = 1.1, sz = 5.8})
	var unit_box = func(): return Geo.box(1.0, 1.0, 1.0)
	var nodes = flush_surface(parent, m, surf) + flush_surface(parent, m, road, "road")
	flush_house_batch(parent, m, house_batch)
	instance_batch(parent, unit_box.call(), m.get("riceDark"), crops)
	instance_batch(parent, unit_box.call(), m.get("riceWaterGlint"), glints)
	instance_batch(parent, Geo.cylinder(1.0, 1.0, 1.0, 6.0), m.get("treeTrunk"), trees)
	instance_batch(parent, Geo.cylinder(1.0, 1.0, 1.0, 6.0), m.get("javaDark"), crowns)
	return {
		zone = "rice-fields", paddies = paddies, bunds = bunds, irrigation = irrigation,
		cropRows = crop_rows, waterGlints = water_glints, roofProfile = pitched_roof_layout(12.0, 4.0, 1.2),
		batches = 4.0 + nodes,
	}


static func build_java_plantation(parent = null, m = null, index = null):
	var trees = 0.0
	var rows = 0.0
	var roads = 0.0
	var processing_buildings = 0.0
	box(parent, m.get("plantationSoil"), CONTENT_HALF_X * 2.0 + 40.0, 0.18, TILE_LENGTH + 4.0, 0.0, 0.71, 0.0)
	var trunks = []
	var lower_crowns = []
	var upper_crowns = []
	var row_shadows = []
	var surf = make_surface_batch()
	var road = make_surface_batch()
	var keepout = []
	var main_road = trunk_road_path(0.0)
	queue_path(road, main_road, 18.0, {surface = "javaDry"})
	roads += 1.0
	add_road_corridor(keepout, main_road, 9.0 + 4.0)
	for bx in [-560.0, 560.0]:
		var pts = []
		for k in 11:
			var z = -TILE_LENGTH * 0.5 - 4.0 + k / 10.0 * (TILE_LENGTH + 8.0)
			pts.append({x = bx + trunk_road_x(z) * 0.6, z = z})
		queue_path(road, pts, 14.0, {surface = "javaDry"})
		roads += 1.0
		add_road_corridor(keepout, pts, 7.0 + 4.0)
	var row_count = floorf(TILE_LENGTH / 34.0 + 0.5)
	for r in Kit.count(row_count):
		var z0 = -TILE_LENGTH * 0.5 + (r + 0.5) * (TILE_LENGTH / row_count)
		var age = lhash(0.0, r, index + 3.0)
		var prev = null
		for c in 49:
			var x = -CONTENT_HALF_X + c / 48.0 * (CONTENT_HALF_X * 2.0)
			var z = z0 + (contour_at(x, z0, index) - 0.5) * 26.0
			var u = lhash(c, r, index + 7.0)
			if u > 0.94:
				prev = {x = x, z = z}
				continue
			if not clear_of_roads(keepout, x, z, 7.0):
				prev = null
				continue
			var h = 6.4 + age * 2.2 + u * 0.8
			var rr = 6.6 + age * 2.4 + u * 1.1
			trunks.append({x = x, y = h * 0.5 + 0.8, z = z, sx = 1.25, sy = h, sz = 1.25})
			(lower_crowns if age > 0.5 else upper_crowns).append({x = x, y = h + 0.6, z = z, sx = rr, sy = 1.0, sz = rr * 0.78})
			if prev != null:
				var dx = x - prev.x
				var dz = z - prev.z
				row_shadows.append({
					x = (x + prev.x) * 0.5, y = 0.91, z = (z + prev.z) * 0.5, sx = 12.0, sy = 0.08,
					sz = Kit.hypot(dx, dz) + 2.0, ry = atan2(dx, dz),
				})
			prev = {x = x, z = z}
			trees += 1.0
		rows += 1.0
	var house_batch = make_house_batch()
	for hx in [-780.0, -180.0, 420.0, 900.0]:
		var hz = -110.0 + lhash(Kit.i32(hx), index, 3.0) * 190.0
		queue_surface(surf, "cityConcrete", {x = hx, y = 1.02, z = hz, sx = 74.0, sy = 0.5, sz = 44.0})
		queue_pitched_house(house_batch, hx, hz, 50.0, 26.0, 8.0, (lhash(Kit.i32(hx), index, 7.0) - 0.5) * 0.5, "roofDark")
		queue_surface(surf, "javaDry", {x = hx + 12.0, y = 0.96, z = hz + 54.0, sx = 62.0, sy = 0.18, sz = 28.0})
		processing_buildings += 1.0
	var nodes = flush_surface(parent, m, surf) + flush_surface(parent, m, road, "road")
	flush_house_batch(parent, m, house_batch)
	instance_batch(parent, Geo.box(1.0, 1.0, 1.0), m.get("javaDry"), row_shadows)
	instance_batch(parent, Geo.cylinder(1.0, 1.0, 1.0, 6.0), m.get("treeTrunk"), trunks)
	instance_batch(parent, Geo.cylinder(1.0, 1.0, 1.0, 6.0), m.get("plantationLeaf"), lower_crowns)
	instance_batch(parent, Geo.cylinder(1.0, 1.0, 1.0, 6.0), m.get("plantationLeafLight"), upper_crowns)
	return {
		zone = "plantation", trees = trees, rows = rows, roads = roads,
		processingBuildings = processing_buildings, roofProfile = pitched_roof_layout(50.0, 8.0),
		batches = 4.0 + nodes,
	}


static func build_kalimantan_rainforest(parent = null, m = null, index = null):
	var trees = [0.0]
	var canopy_layers = [0.0]
	var rivers = 0.0
	var understory = [0.0]
	var fallen_logs = [0.0]
	var tree_cells = [0.0]
	var trunks = []
	var lower_crowns = []
	var middle_crowns = []
	var upper_crowns = []
	var shrubs = []
	var logs = []
	var surf = make_surface_batch()
	var river = river_path(KAL_RIVER_X, index * 1.3, 118.0, 13.0)
	rivers += queue_river(surf, river, 46.0, {bank = "riverBank", water = "kalimantanRiver", shallow = "riverShallow"})
	var river_x_at = func(z): return sample_river_x(river, z)
	var _fn1 = func(x = null, z = null, u = null, c = null, r = null):
		if absf(x - river_x_at.call(z)) < 30.0:
			return
		tree_cells[0] += 1.0
		var dens = contour_at(x, z, index + 4.0)
		if u > 0.42 + dens * 0.5:
			if u > 0.93:
				shrubs.append({x = x, y = 2.05, z = z, sx = 5.0 + u * 4.0, sy = 0.65, sz = 4.0 + u * 3.0})
				understory[0] += 1.0
			return
		var emergent = u < 0.06
		var h = (9.0 + u * 9.0) * (1.35 if emergent else 1.0)
		var rr = 13.0 + u * 11.0 + (6.0 if emergent else 0.0)
		trunks.append({x = x, y = h * 0.5 + 0.7, z = z, sx = 1.5 + u * 0.6, sy = h, sz = 1.5 + u * 0.6})
		lower_crowns.append({x = x, y = h + 0.7, z = z, sx = rr, sy = 1.55, sz = rr * 0.84, ry = u * 3.1})
		if u > 0.42:
			middle_crowns.append({
				x = x - 2.4 + u * 3.0, y = h + 2.0, z = z + 1.7 - u * 2.0, sx = rr * 0.75, sy = 1.15, sz = rr * 0.67,
				ry = u * 2.2,
			})
			canopy_layers[0] += 1.0
		if u < 0.3:
			upper_crowns.append({
				x = x + 2.0 - u * 3.0, y = h + 3.2, z = z - 1.8 + u * 2.0, sx = rr * 0.48, sy = 0.82, sz = rr * 0.44,
				ry = u * 1.7,
			})
			canopy_layers[0] += 1.0
		canopy_layers[0] += 1.0
		trees[0] += 1.0
	jitter_grid(index * 29.0 + 11.0, CONTENT_HALF_X, 30.0, 22.0, _fn1)
	var _fn2 = func(x = null, z = null, u = null, c = null, r = null):
		if absf(x - river_x_at.call(z)) < 34.0:
			return
		if u < 0.75:
			shrubs.append({x = x, y = 2.05, z = z, sx = 6.0 + u * 6.0, sy = 0.65, sz = 5.0 + u * 4.0})
			understory[0] += 1.0
		elif u > 0.86:
			logs.append({x = x, y = 1.35, z = z, sx = 10.0 + u * 9.0, sy = 1.2, sz = 1.2, ry = u * PI})
			fallen_logs[0] += 1.0
	jitter_grid(index * 37.0 + 19.0, CONTENT_HALF_X, 84.0, 68.0, _fn2)
	var canopy_squash = compress_above([trunks, lower_crowns, middle_crowns, upper_crowns], 0.7, flight_surface_ceiling())
	var nodes = flush_surface(parent, m, surf)
	instance_batch(parent, Geo.cylinder(1.0, 1.0, 1.0, 4.0), m.get("treeTrunk"), trunks)
	instance_batch(parent, Geo.cylinder(1.0, 1.0, 1.0, 6.0), m.get("tropicalCanopyDark"), lower_crowns)
	instance_batch(parent, Geo.cylinder(1.0, 1.0, 1.0, 6.0), m.get("tropicalCanopy"), middle_crowns)
	instance_batch(parent, Geo.cylinder(1.0, 1.0, 1.0, 6.0), m.get("tropicalCanopyLight"), upper_crowns)
	instance_batch(parent, Geo.cylinder(1.0, 1.0, 1.0, 6.0), m.get("tropicalUnderstory"), shrubs)
	instance_batch(parent, Geo.box(1.0, 1.0, 1.0), m.get("treeTrunk"), logs)
	return {
		zone = "tropical-rainforest", canopySquash = canopy_squash, trees = trees[0],
		canopyLayers = canopy_layers[0], rivers = rivers, understory = understory[0],
		fallenLogs = fallen_logs[0], riverJoin = river_join(river), treeCells = tree_cells[0],
		crownRadiusAvg = 13.0 + 11.0 * 0.5, gridSpacingX = 30.0, batches = 6.0 + nodes,
	}


static func build_kalimantan_palm_plantation(parent = null, m = null, index = null):
	var palms = 0.0
	var rows = 0.0
	var drainage = 0.0
	var fronds = 0.0
	var service_buildings = 0.0
	box(parent, m.get("plantationSoil"), CONTENT_HALF_X * 2.0 + 40.0, 0.18, TILE_LENGTH + 4.0, 0.0, 0.72, 0.0)
	var trunks = []
	var crowns = []
	var frond_dark = []
	var frond_light = []
	var shadows = []
	var surf = make_surface_batch()
	var road = make_surface_batch()
	var river = river_path(KAL_RIVER_X, index * 1.3, 118.0, 13.0)
	queue_river(surf, river, 46.0, {bank = "riverBank", water = "kalimantanRiver", shallow = "riverShallow"})
	var river_x_at = func(z): return sample_river_x(river, z)
	var blocks = 7.0
	var block_w = CONTENT_HALF_X * 2.0 / blocks
	for b in Kit.count(blocks):
		var bx = -CONTENT_HALF_X + (b + 0.5) * block_w
		var age = lhash(b, index, 3.0)
		var tilt = (lhash(b, index, 7.0) - 0.5) * 0.42
		var spacing = 42.0 + age * 12.0
		var rows_here = maxf(1.0, floorf(TILE_LENGTH / spacing + 0.5))
		var step_ = TILE_LENGTH / rows_here
		for r in Kit.count(rows_here):
			var z0 = -TILE_LENGTH * 0.5 + (r + 0.5) * step_
			var cols = floorf(block_w / spacing)
			for c in Kit.count(cols):
				var lx = (c - (cols - 1.0) * 0.5) * spacing
				var p = rotated_offset(bx, z0, lx, fmod(r, 2.0) * spacing * 0.4, tilt)
				if absf(p.x) > CONTENT_HALF_X:
					continue
				var u = lhash(c, r * 13.0 + b, index + 5.0)
				if u > 0.96:
					continue
				if absf(p.x - river_x_at.call(p.z)) < 40.0:
					continue
				var h = 7.5 + age * 4.0 + u * 1.4
				var cr = 3.6 + age * 2.4 + u * 0.7
				trunks.append({x = p.x, y = h * 0.5 + 0.7, z = p.z, sx = 1.3, sy = h, sz = 1.3})
				crowns.append({x = p.x, y = h + 0.8, z = p.z, sx = cr, sy = 1.4, sz = cr, ry = u * 2.4})
				shadows.append({x = p.x + 4.0, y = 0.9, z = p.z + 3.0, sx = cr * 3.4, sy = 0.05, sz = cr * 2.4, ry = tilt + u})
				for f in 4:
					var a = u * 2.4 + f * PI * 0.5
					(frond_light if fmod(f, 2.0) else frond_dark).append({
						x = p.x + sin(a) * cr * 1.2, y = h + 1.05, z = p.z + cos(a) * cr * 1.2, sx = 3.1, sy = 0.25,
						sz = cr * 2.9, ry = a, rx = (fmod(f, 3.0) - 1.0) * 0.05,
					})
					fronds += 1.0
				palms += 1.0
			rows += 1.0
		if b < blocks - 1.0:
			var ex = bx + block_w * 0.5
			var pts = []
			for k in 9:
				var z = -TILE_LENGTH * 0.5 - 4.0 + k / 8.0 * (TILE_LENGTH + 8.0)
				pts.append({x = ex + sin(k * 0.8 + b) * 9.0, z = z})
			queue_river(surf, pts, 7.0, {bank = "riverBank", water = "kalimantanRiver", shallow = "riverShallow"})
			queue_path(road, pts, 12.0, {surface = "javaDry"})
			drainage += 1.0
	queue_path(road, trunk_road_path(0.0), 20.0, {surface = "javaDry"})
	var house_batch = make_house_batch()
	var silos = []
	for hx in [-820.0, 60.0, 880.0]:
		var hz = -120.0 + lhash(Kit.i32(hx), index, 11.0) * 200.0
		queue_pitched_house(house_batch, hx, hz, 38.0, 22.0, 8.0, (lhash(Kit.i32(hx), index, 13.0) - 0.5) * 0.6, "roofDark")
		silos.append({x = hx + 30.0, y = 4.0, z = hz + 34.0, sx = 8.0, sy = 5.0, sz = 8.0})
		service_buildings += 1.0
	var nodes = flush_surface(parent, m, surf) + flush_surface(parent, m, road, "road")
	flush_house_batch(parent, m, house_batch)
	instance_batch(parent, Geo.cylinder(1.0, 1.0, 1.0, 6.0), m.get("treeTrunk"), trunks)
	instance_batch(parent, Geo.cylinder(1.0, 1.0, 1.0, 6.0), m.get("palmLeaf"), crowns)
	instance_batch(parent, Geo.box(1.0, 1.0, 1.0), m.get("tropicalCanopyDark"), shadows)
	instance_batch(parent, Geo.box(1.0, 1.0, 1.0), m.get("palmLeaf"), frond_dark)
	instance_batch(parent, Geo.box(1.0, 1.0, 1.0), m.get("palmLeafLight"), frond_light)
	instance_batch(parent, Geo.cylinder(1.0, 1.0, 1.0, 6.0), m.get("cityTower"), silos)
	return {
		zone = "oil-palm-plantation", riverJoin = river_join(river), palms = palms, rows = rows,
		drainage = drainage, fronds = fronds, serviceBuildings = service_buildings, batches = 6.0 + nodes,
	}


static func build_kalimantan_housing(parent = null, m = null, index = null):
	var houses = 0.0
	var boardwalks = 0.0
	var boats = 0.0
	var jetties = 0.0
	var roof_panels = 0.0
	var river_segments = 0.0
	var surf = make_surface_batch()
	var house_batch = make_house_batch()
	var trunks = []
	var crowns = []
	var river = river_path(KAL_RIVER_X, index * 1.7, 118.0, 13.0)
	river_segments = queue_river(surf, river, 74.0, {bank = "riverBank", water = "kalimantanRiver", shallow = "riverShallow"})
	var river_at = func(z):
		var n = river.size() - 1.0
		var t = (z + TILE_LENGTH * 0.5) / TILE_LENGTH * n
		var k = maxf(0.0, minf(n - 1.0, floorf(t)))
		var x = river[k].x + (river[k + 1].x - river[k].x) * (t - k)
		var yaw = atan2(river[k + 1].x - river[k].x, river[k + 1].z - river[k].z)
		return {x = x, yaw = yaw}
	var rows_here = floorf(TILE_LENGTH / 20.0 + 0.5)
	for r in Kit.count(rows_here):
		var z = -TILE_LENGTH * 0.5 + (r + 0.5) * (TILE_LENGTH / rows_here)
		var _d1 = river_at.call(z)
		var rx = _d1.x
		var yaw = _d1.get("yaw")
		for side in [-1.0, 1.0]:
			var u = lhash(r, side, index + 3.0)
			if u > 0.82:
				continue
			var off = side * (52.0 + u * 26.0)
			var hx = rx + off
			var hz = z
			if absf(hx) > CONTENT_HALF_X:
				continue
			queue_pitched_house(house_batch, hx, hz, 13.0 + u * 5.0, 10.0 + u * 4.0, 4.5 + u * 1.6, yaw + (u - 0.5) * 0.5, "roofDark" if u > 0.5 else "roofA", 2.4)
			houses += 1.0
			roof_panels += 2.0
			var bx = rx + side * 26.0
			var bz = z
			queue_surface(surf, "boardwalk", {
				x = (hx + bx) * 0.5, y = 2.2, z = (hz + bz) * 0.5, sx = 3.4, sy = 0.4,
				sz = Kit.hypot(hx - bx, hz - bz), ry = PI * 0.5,
			})
			jetties += 1.0
			if u < 0.42:
				queue_boat(surf, rx + side * 18.0, z, yaw + (u - 0.5) * 0.4, 0.85 + u * 0.4)
				boats += 1.0
	for side in [-1.0, 1.0]:
		queue_ribbon(surf, "boardwalk", river, func(_a0 = null, _a1 = null): return 5.0, 2.56, func(_a0 = null, _a1 = null): return side * 44.0)
		boardwalks += 1.0
	var _fn1 = func(x = null, z = null, u = null, _a3 = null, _a4 = null):
		var _d1 = river_at.call(z)
		var rx = _d1.x
		if absf(x - rx) < 110.0:
			return
		if u > 0.62:
			return
		var h = 9.0 + u * 8.0
		trunks.append({x = x, y = h * 0.5 + 0.7, z = z, sx = 1.5, sy = h, sz = 1.5})
		crowns.append({x = x, y = h + 0.9, z = z, sx = 13.0 + u * 9.0, sy = 1.5, sz = 11.0 + u * 8.0, ry = u * 3.0})
	jitter_grid(index * 41.0 + 23.0, CONTENT_HALF_X, 42.0, 28.0, _fn1)
	compress_above([trunks, crowns], 0.7, flight_surface_ceiling())
	var nodes = flush_surface(parent, m, surf)
	flush_house_batch(parent, m, house_batch)
	instance_batch(parent, Geo.cylinder(1.0, 1.0, 1.0, 4.0), m.get("treeTrunk"), trunks)
	instance_batch(parent, Geo.cylinder(1.0, 1.0, 1.0, 6.0), m.get("tropicalCanopy"), crowns)
	return {
		zone = "housing", riverJoin = river_join(river), houses = houses, boardwalks = boardwalks,
		trees = trunks.size(), boats = boats, jetties = jetties, roofPanels = roof_panels,
		riverSegments = river_segments, batches = 2.0 + nodes,
	}


static func build_coast_tile(parent, m, index, land_mat, land_detail_mat, land_on_plus_z):
	var g = Grp.new()
	parent.add(g)
	g.visible = false
	var side = 1.0 if land_on_plus_z else -1.0
	var span = TILE_LENGTH * 1.4
	box(g, m.get("ocean"), TERRAIN_WIDTH, 1.1, span, 0.0, -0.08, 0.0)
	var sea_texture = []
	for i in 42:
		sea_texture.append({
			x = fmod(i * 277.0 + index * 131.0, 1900.0) - 950.0, y = 0.72,
			z = -side * (28.0 + fmod(i * 57.0 + index * 91.0, 300.0)), sx = 16.0 + fmod(i, 5.0) * 9.0, sy = 0.08,
			sz = 0.8, ry = (fmod(i + index, 7.0) - 3.0) * 0.055,
		})
	instance_batch(g, Geo.box(1.0, 1.0, 1.0), m.get("oceanLine"), sea_texture)
	var shallow = box(g, m.get("shallow"), TERRAIN_WIDTH, 1.15, 34.0, 0.0, 0.06, 0.0)
	var surf = box(g, m.get("surf"), TERRAIN_WIDTH, 0.1, 7.0, 0.0, 1.3, 0.0)
	var surf_bands = [surf]
	for i in range(1, 4):
		surf_bands.append(box(g, m.get("surf"), TERRAIN_WIDTH, 0.08, maxf(1.4, 5.0 - i), 0.0, 1.18 - i * 0.04, 0.0))
	var wet = box(g, m.get("sandWet"), TERRAIN_WIDTH, 1.25, 16.0, 0.0, 0.1, 0.0)
	var sand = box(g, m.get("sand"), TERRAIN_WIDTH, 1.3, 30.0, 0.0, 0.14, 0.0)
	var land = box(g, land_mat, TERRAIN_WIDTH, 1.32, 1.0, 0.0, 0.1, 0.0)
	var inland = []
	for i in 12:
		var item = Grp.new()
		g.add(item)
		item.user_data.inland = 42.0 + fmod(i, 6.0) * 48.0
		var x = fmod(i * 277.0 + index * 151.0, 1520.0) - 760.0
		item.position.x = x
		if fmod(i, 4.0) == 0.0:
			build_pitched_house(item, m, 0.0, 0.0, 17.0 + fmod(i, 3.0) * 2.0, 13.0, 5.5, fmod(i, 4.0) * 0.08, m.get("houseRoofA") if fmod(i, 2.0) else m.get("houseRoofB"), 1.0 if side < 0.0 else 0.0)
		else:
			var h = 8.0 + fmod(i, 4.0) * 1.5
			cylinder(item, m.get("treeTrunk"), 1.35, h, 0.0, h * 0.5 + 0.8, 0.0, "y", 8.0)
			cylinder(item, land_detail_mat, 10.0 + fmod(i, 4.0) * 2.5, 1.25, 0.0, h + 1.0, 0.0, "y", 10.0).scale.z = 0.72
			cylinder(item, m.tropicalCanopyLight, 6.0 + fmod(i, 3.0) * 1.5, 0.7, 2.0, h + 2.2, -1.0, "y", 9.0).scale.z = 0.68
		inland.append(item)
	var jetty = Grp.new()
	g.add(jetty)
	jetty.position.x = 168.0 if fmod(index, 2.0) else -172.0
	box(jetty, m.get("pier"), 5.0, 1.6, 62.0, 0.0, 1.4, 0.0)
	for i in 4:
		box(jetty, m.get("pier"), 1.6, 3.0, 1.6, 0.0, 0.4, -24.0 + i * 16.0)
	build_river_boat(jetty, m, 9.0, -23.0, -0.08, 0.9)
	var shore_details = []
	for i in 9:
		var detail = Grp.new()
		g.add(detail)
		detail.user_data.shoreOffset = -side * (30.0 + fmod(i, 3.0) * 13.0)
		detail.position.x = fmod(i * 229.0 + index * 71.0, 1360.0) - 680.0
		var rock = cylinder(detail, m.get("sandWet") if fmod(i, 3.0) else m.get("oceanIslandGreen"), 4.0 + fmod(i, 4.0) * 1.4, 0.35 + fmod(i, 2.0) * 0.18, 0.0, 0.9, 0.0, "y", 8.0)
		rock.scale.z = 0.48 + fmod(i, 3.0) * 0.12
		shore_details.append(detail)
	g.user_data.coast = {
		side = side, shallow = shallow, surf = surf, surfBands = surf_bands, wet = wet, sand = sand,
		land = land, inland = inland, jetty = jetty, shoreDetails = shore_details, span = span,
	}
	return g


static func build_terrain_tile(parent, m, index):
	var group = Grp.new()
	parent.add(group)
	var biomes = {}
	var java = Grp.new()
	group.add(java)
	biomes.java = java
	box(java, m.get("java"), TERRAIN_WIDTH, 1.2, TILE_LENGTH + 3.0, 0.0, 0.0, 0.0)
	var java_builders = [
		build_java_rice_fields, build_java_plantation, build_java_urban, build_java_rice_fields,
		build_java_plantation, build_java_housing,
	]
	var java_landscape = java_builders[fmod(index, java_builders.size())].call(java, m, index)
	java.user_data.landscape = java_landscape
	var ocean = Grp.new()
	group.add(ocean)
	biomes.ocean = ocean
	box(ocean, m.get("ocean"), TERRAIN_WIDTH, 1.1, TILE_LENGTH + 3.0, 0.0, 0.0, 0.0)
	var ocean_ripples = []
	for i in 52:
		ocean_ripples.append({
			x = fmod(i * 277.0 + index * 131.0, 1960.0) - 980.0, y = 0.72,
			z = fmod(i * 97.0 + index * 211.0, 320.0) - 160.0, sx = 15.0 + fmod(i, 6.0) * 8.0, sy = 0.08,
			sz = 0.75, ry = (fmod(i + index, 7.0) - 3.0) * 0.065,
		})
	instance_batch(ocean, Geo.box(1.0, 1.0, 1.0), m.get("oceanLine"), ocean_ripples)
	if fmod(index, 3.0) == 1.0:
		var island = cylinder(ocean, m.get("oceanIslandDry"), 42.0, 0.75, 122.0, 0.85, -84.0, "y", 14.0)
		island.scale.z = 0.62
		var green = cylinder(ocean, m.get("oceanIslandGreen"), 34.0, 0.68, 122.0, 1.22, -84.0, "y", 14.0)
		green.scale.z = 0.54
		box(ocean, m.get("pier"), 5.5, 0.9, 45.0, 122.0, 1.5, -43.0)
		build_pitched_house(ocean, m, 112.0, -88.0, 13.0, 10.0, 4.5, 0.2, m.get("houseRoofA"), 0.5)
		for x in [98.0, 132.0, 145.0]:
			cylinder(ocean, m.get("treeTrunk"), 1.1, 7.0, x, 4.7, -79.0, "y", 7.0)
			cylinder(ocean, m.get("palmLeaf"), 7.2, 0.8, x, 8.3, -79.0, "y", 8.0)
		build_river_boat(ocean, m, 134.0, -47.0, 0.08, 0.72)
	if fmod(index, 3.0) == 2.0:
		var island = cylinder(ocean, m.get("oceanIslandDry"), 36.0, 0.7, -138.0, 0.85, 62.0, "y", 13.0)
		island.scale.z = 0.64
		var green = cylinder(ocean, m.get("oceanIslandGreen"), 29.0, 0.64, -138.0, 1.18, 62.0, "y", 13.0)
		green.scale.z = 0.56
		box(ocean, m.get("pier"), 5.2, 0.9, 38.0, -138.0, 1.45, 105.0)
		build_pitched_house(ocean, m, -148.0, 58.0, 12.0, 9.0, 4.2, -0.12, m.get("houseRoofB"), 0.5)
		for z in [48.0, 66.0, 78.0]:
			cylinder(ocean, m.get("treeTrunk"), 1.0, 6.5, -124.0, 4.4, z, "y", 7.0)
			cylinder(ocean, m.get("palmLeaf"), 6.8, 0.75, -124.0, 7.8, z, "y", 8.0)
	var kalimantan = Grp.new()
	group.add(kalimantan)
	biomes.kalimantan = kalimantan
	box(kalimantan, m.get("kalimantan"), TERRAIN_WIDTH, 1.2, TILE_LENGTH + 3.0, 0.0, 0.0, 0.0)
	var kalimantan_builders = [build_kalimantan_rainforest, build_kalimantan_palm_plantation, build_kalimantan_housing]
	var kalimantan_landscape = kalimantan_builders[fmod(index, kalimantan_builders.size())].call(kalimantan, m, index)
	kalimantan.user_data.landscape = kalimantan_landscape
	ocean.visible = false
	kalimantan.visible = false
	optimize_static_scenery(group)
	var render_census = {}
	for name_ in biomes:
		var layer = biomes[name_]
		render_census[name_] = scenery_render_census(layer)
	return {
		group = group, biomes = biomes, index = index,
		landscapes = {java = java_landscape, kalimantan = kalimantan_landscape},
		renderCensus = render_census,
	}


static func set_coast_shoreline(coast_group, shore_local):
	var c = coast_group.user_data.get("coast")
	var edge = c.get("side") * (TILE_LENGTH * 0.5 + 40.0)
	var land_length = maxf(2.0, absf(edge - shore_local))
	var land_center = (edge + shore_local) * 0.5
	c.land.scale.z = land_length
	c.land.position.z = land_center
	c.shallow.position.z = shore_local - c.get("side") * 20.0
	for i in c.get("surfBands").size():
		var band = c.get("surfBands")[i]
		band.position.z = shore_local - c.get("side") * (7.0 + i * 10.0)
	c.wet.position.z = shore_local + c.get("side") * 5.0
	c.sand.position.z = shore_local + c.get("side") * 22.0
	c.jetty.position.z = shore_local - c.get("side") * 34.0
	for detail in c.get("shoreDetails"):
		detail.position.z = shore_local + detail.user_data.get("shoreOffset")
	for item in c.get("inland"):
		var z = shore_local + c.get("side") * item.user_data.get("inland")
		item.position.z = z
		item.visible = absf(z - shore_local) < land_length
	return {shoreLocal = shore_local, landLength = land_length, landOnPlusZ = c.get("side", NAN) > 0.0}


static func build_cloud(parent, m, index):
	var group = Grp.new()
	parent.add(group)
	var lit_puffs = []
	var shade_puffs = []
	for i in 4:
		(shade_puffs if i == 3.0 else lit_puffs).append({
			x = (i - 1.5) * 8.0, y = fmod(i, 2.0) * 1.5, z = fmod(i * 7.0, 3.0) * 4.0,
			sx = 12.0 + fmod(index, 3.0) * 2.0, sy = 2.4 + fmod(i, 2.0), sz = 7.0 + fmod(i + index, 3.0),
		})
	var lit = instance_batch(group, Geo.sphere(1.0, 9.0, 6.0), m.get("cloud"), lit_puffs)
	var shade = instance_batch(group, Geo.sphere(1.0, 9.0, 6.0), m.get("cloudShade"), shade_puffs)
	shade.cast_shadow = false
	lit.cast_shadow = shade.cast_shadow
	shade.receive_shadow = false
	lit.receive_shadow = shade.receive_shadow
	return {group = group, index = index, drift = 2.5 + fmod(index, 5.0), phase = index * 0.73}


static func build_aircraft_variant(parent, m, type):
	Tex.ground_off()
	var g = Grp.new()
	parent.add(g)
	var profile = {
		span = 27.0, length = 27.0, bodyW = 4.6, bodyH = 2.5, engines = [0.0], sweep = 0.28, wingChord = 6.2,
		silhouette = "needle-interceptor",
	} if type == "airC" else {
		span = 32.0, length = 30.0, bodyW = 5.8, bodyH = 3.1, engines = [-4.1, 4.1], sweep = 0.2,
		wingChord = 7.6, silhouette = "twin-engine-strike-fighter",
	} if type == "airB" else {
		span = 37.0, length = 33.0, bodyW = 7.2, bodyH = 3.8, engines = [-5.2, 5.2], sweep = 0.34,
		wingChord = 9.2, silhouette = "armored-missile-interceptor",
	}
	g.name = "stage10-%s" % [profile.get("silhouette")]
	g.user_data.baseSpan = profile.get("span")
	var mat = m.get("airC") if type == "airC" else m.get("airB") if type == "airB" else m.get("airA")
	var core = Grp.new()
	g.add(core)
	var breakaways = []
	var controls = []
	var engines = []
	var turn_vapors = []
	box(core, m.get("airArmor"), profile.get("bodyW") * 0.78, profile.get("bodyH") * 0.72, Kit.len_of(profile) * 0.72, 0.0, -0.45, -1.1)
	box(core, mat, profile.get("bodyW"), profile.get("bodyH"), Kit.len_of(profile) * 0.58, 0.0, 0.2, 0.5)
	var spine = box(core, m.get("airPanel"), profile.get("bodyW") * 0.5, 0.62, Kit.len_of(profile) * 0.52, 0.0, profile.get("bodyH") * 0.56, -1.1)
	spine.rotation.y = 0.0 if type == "airC" else 0.025
	var nose = mesh(core, Geo.cone(profile.get("bodyW") * 0.54, Kit.len_of(profile) * 0.32, 6.0), mat, 0.0, 0.15, Kit.len_of(profile) * 0.43)
	nose.rotation.x = PI * 0.5
	box(core, m.get("glass"), profile.get("bodyW") * 0.72, profile.get("bodyH") * 0.58, Kit.len_of(profile) * 0.2, 0.0, profile.get("bodyH") * 0.68, Kit.len_of(profile) * 0.19)
	for side in [-1.0, 1.0]:
		var intake = box(core, m.get("airEngine"), profile.get("bodyW") * 0.34, profile.get("bodyH") * 0.48, Kit.len_of(profile) * 0.25, side * profile.get("bodyW") * 0.55, -0.05, -Kit.len_of(profile) * 0.02)
		intake.rotation.y = side * 0.045
	for side in [-1.0, 1.0]:
		var wing = Grp.new()
		wing.position = Vector3(side * profile.get("bodyW") * 0.42, 0.05, -1.2)
		core.add(wing)
		var inner = box(wing, mat, profile.get("span") * 0.31, 0.78, profile.get("wingChord"), side * profile.get("span") * 0.155, 0.0, 0.0)
		inner.rotation.y = side * profile.get("sweep")
		var outer = box(wing, mat, profile.get("span") * 0.19, 0.58, profile.get("wingChord") * 0.58, side * profile.get("span") * 0.39, -0.04, -profile.get("wingChord") * 0.37)
		outer.rotation.y = side * (profile.get("sweep") + 0.18)
		var elevon = box(wing, m.get("airArmor"), profile.get("span") * 0.18, 0.34, 1.45, side * profile.get("span") * 0.27, 0.45, -profile.get("wingChord") * 0.58)
		elevon.rotation.y = side * profile.get("sweep")
		controls.append(elevon)
		cylinder(wing, m.get("airEngine"), 0.28, 5.7, side * profile.get("span") * 0.46, -0.15, 0.2, "z", 7.0)
		var nav = mesh(wing, Geo.sphere(0.42, 7.0, 5.0), m.get("airStripe") if side < 0.0 else m.get("airFan"), side * profile.get("span") * 0.49, 0.35, -0.6)
		nav.cast_shadow = false
		nav.receive_shadow = false
		var vapor = cylinder(wing, m.get("airVapor"), 0.24, 13.5, side * profile.get("span") * 0.49, 0.12, -7.2, "z", 7.0)
		vapor.visible = false
		vapor.cast_shadow = false
		vapor.receive_shadow = false
		turn_vapors.append(vapor)
		_merge_static_meshes(wing, [elevon, vapor], false, "s10_air_%s_wing_%d" % [type, int(side)])
		breakaways.append(wing)
	for side in [-1.0, 1.0]:
		var tail = Grp.new()
		tail.position = Vector3(side * profile.get("bodyW") * 0.42, 0.5, -Kit.len_of(profile) * 0.33)
		core.add(tail)
		var fin = box(tail, mat, 0.58 if type == "airC" else 0.72, 4.8 if type == "airA" else 3.8, 5.8, side * 1.1, 1.6, 0.0)
		fin.rotation.z = -side * (0.2 if type == "airA" else 0.12)
		var stab = box(tail, m.get("airArmor"), profile.get("span") * 0.19, 0.42, 3.1, side * profile.get("span") * 0.095, 0.0, -0.5)
		stab.rotation.y = side * 0.2
		_merge_static_meshes(tail, [], false, "s10_air_%s_tail_%d" % [type, int(side)])
		breakaways.append(tail)
	for x in profile.get("engines"):
		var pod = Grp.new()
		pod.position = Vector3(x, -0.65, -Kit.len_of(profile) * 0.17)
		core.add(pod)
		cylinder(pod, m.get("airEngine"), 1.45 if type == "airC" else 1.7, 10.5 if type == "airA" else 8.8, 0.0, 0.0, 0.0, "z", 12.0)
		var fan = cylinder(pod, m.get("airFan"), 0.92 if type == "airC" else 1.08, 0.55, 0.0, 0.0, 4.45, "z", 10.0)
		var exhaust = cylinder(pod, m.get("airExhaust"), 0.78 if type == "airC" else 0.94, 5.6 if type == "airA" else 4.6, 0.0, 0.0, -7.8 if type == "airA" else -6.6, "z", 9.0)
		exhaust.cast_shadow = false
		exhaust.receive_shadow = false
		engines.append({pod = pod, fan = fan, exhaust = exhaust})
	var hardpoints = []
	if type == "airC":
		for x in [-1.35, 1.35]:
			hardpoints.append(cylinder(core, m.get("airEngine"), 0.28, 6.2, x, -0.2, Kit.len_of(profile) * 0.34, "z", 8.0))
	else:
		for side in [-1.0, 1.0]:
			hardpoints.append(cylinder(core, m.get("airArmor"), 0.72 if type == "airA" else 0.62, 8.4 if type == "airA" else 7.2, side * profile.get("span") * 0.29, -0.75, 0.7, "z", 9.0))
	if type == "airA":
		for side in [-1.0, 1.0]:
			for i in 3:
				hardpoints.append(cylinder(core, m.get("missile"), 0.42, 5.8, side * (8.2 + i * 2.1), -0.95, 1.1 - i * 1.2, "z", 8.0))
		box(core, m.get("airStripe"), profile.get("span") * 0.63, 0.3, 1.15, 0.0, 0.85, -profile.get("wingChord") * 0.65)
	else:
		for side in [-1.0, 1.0]:
			box(core, m.get("airStripe"), profile.get("span") * 0.13, 0.28, 1.05, side * profile.get("span") * 0.24, 0.72, -profile.get("wingChord") * 0.52)
	var remember = func(part = null):
		return {
			part = part, x = part.position.x, y = part.position.y, z = part.position.z, rx = part.rotation.x,
			ry = part.rotation.y, rz = part.rotation.z,
		}
	g.user_data.rig = {
		type = type, silhouette = profile.get("silhouette"), core = core, engines = engines,
		controls = controls, hardpoints = hardpoints, breakaways = breakaways.map(remember),
		turnVapors = turn_vapors, meshCount = 0.0,
	}
	var _fn1 = func(o):
		if o.get("isMesh"):
			g.user_data.rig.meshCount += 1.0
	g.traverse(_fn1)
	_merge_static_meshes(core, [], false, "s10_air_%s_core" % type)
	Tex.ground_on()
	return g


static func build_destruction_fx(parent, m):
	var group = Grp.new()
	parent.add(group)
	group.visible = false
	var fires = []
	for i in 3:
		var fire = mesh(group, Geo.sphere(1.0, 8.0, 6.0), m.get("flash") if i == 0.0 else m.get("airFire"), 0.0, 0.0, -i * 2.6)
		fire.cast_shadow = false
		fire.receive_shadow = false
		fires.append(fire)
	var smoke = []
	for i in 7:
		var puff = mesh(group, Geo.sphere(1.0, 8.0, 6.0), m.get("smoke"), 0.0, 0.0, -4.0 - i * 3.4)
		puff.cast_shadow = false
		puff.receive_shadow = false
		smoke.append(puff)
	var sparks = []
	for i in 10:
		var spark = box(group, m.get("airSpark"), 0.28, 0.22, 2.2, 0.0, 0.0, 0.0)
		spark.cast_shadow = false
		spark.receive_shadow = false
		sparks.append(spark)
	return {group = group, fires = fires, smoke = smoke, sparks = sparks}


static func build_ship_variant(parent, m, type):
	Tex.ground_off()
	var g = Grp.new()
	parent.add(g)
	var long = 27.0 if type == "shipA" else 23.0
	var beam = 10.0 if type == "shipA" else 8.5
	var heavy = type == "shipA"
	g.name = "stage10-missile-destroyer" if heavy else "stage10-patrol-corvette"
	g.user_data.baseRadius = long * 0.42
	box(g, m.get("shipHullDark"), beam * 0.82, 1.25, long * 0.96, 0.0, 0.7, -0.2)
	box(g, m.get("ship"), beam, 2.1, long, 0.0, 1.65, 0.0)
	box(g, m.get("shipHullDark"), beam * 1.04, 0.55, long * 0.6, 0.0, 1.3, -long * 0.17)
	box(g, m.get("shipDeck"), beam * 0.82, 0.42, long * 0.78, 0.0, 2.92, -long * 0.07)
	for side in [-1.0, 1.0]:
		box(g, m.get("shipTrim"), 0.24, 0.48, long * 0.7, side * beam * 0.5, 2.0, -long * 0.08)
	var bow = mesh(g, Geo.cone(beam * 0.5, 8.0, 4.0), m.get("ship"), 0.0, 1.65, long * 0.5 + 3.3)
	bow.rotation.x = PI * 0.5
	bow.name = "stage10-%s-bow" % [Kit.s(type)]
	box(g, m.get("shipDeck"), beam * 0.66, 2.1, 8.8 if heavy else 7.2, 0.0, 4.0, -long * 0.12)
	box(g, m.get("ship"), beam * 0.52, 1.8, 6.5 if heavy else 5.4, 0.0, 5.75, -long * 0.1)
	box(g, m.get("shipGlass"), beam * 0.48, 0.78, 1.05, 0.0, 6.25, -long * 0.1 + (3.25 if heavy else 2.7))
	for side in [-1.0, 1.0]:
		box(g, m.get("shipGlass"), 0.35, 0.72, 2.8, side * beam * 0.27, 6.15, -long * 0.1 + 0.4)
	box(g, m.get("shipHullDark"), beam * 0.5, 1.5, 4.1, 0.0, 4.15, -long * 0.39)
	var main_turret = Grp.new()
	main_turret.position = Vector3(0.0, 3.35, long * 0.28)
	g.add(main_turret)
	cylinder(main_turret, m.get("shipHullDark"), 2.25 if heavy else 1.8, 0.7, 0.0, 0.35, 0.0, "y", 12.0)
	box(main_turret, m.get("ship"), 4.4 if heavy else 3.6, 1.7, 4.7 if heavy else 3.8, 0.0, 1.25, 0.0)
	var gun_mount = Grp.new()
	gun_mount.position = Vector3(0.0, 1.45, 1.25)
	main_turret.add(gun_mount)
	var gun_muzzles = []
	var muzzle_flashes = []
	var gun_xs = [-0.72, 0.72] if heavy else [0.0]
	for x in gun_xs:
		cylinder(gun_mount, m.get("dark"), 0.26, 7.2 if heavy else 6.3, x, 0.0, 4.2 if heavy else 3.75, "z", 8.0)
		var muzzle = Grp.new()
		muzzle.position = Vector3(x, 0.0, 7.9 if heavy else 7.0)
		gun_mount.add(muzzle)
		gun_muzzles.append(muzzle)
		var flash = mesh(gun_mount, Geo.sphere(1.0, 8.0, 6.0), m.get("flash"), x, 0.0, 8.2 if heavy else 7.3)
		flash.visible = false
		flash.cast_shadow = false
		flash.receive_shadow = false
		muzzle_flashes.append(flash)
	box(main_turret, m.get("shipTrim"), 4.6 if heavy else 3.8, 0.28, 0.65, 0.0, 2.1, -1.55)
	var mast = Grp.new()
	mast.position = Vector3(0.0, 6.5, -long * 0.13)
	g.add(mast)
	cylinder(mast, m.get("dark"), 0.38, 5.4 if heavy else 4.5, 0.0, 2.3, 0.0, "y", 8.0)
	box(mast, m.get("shipHullDark"), 3.3, 0.35, 0.55, 0.0, 1.45, 0.0)
	box(mast, m.get("shipGlass"), 1.35, 1.05, 1.35, 0.0, 2.8, 0.0)
	var radar = Grp.new()
	radar.position.y = 5.2 if heavy else 4.35
	mast.add(radar)
	box(radar, m.get("shipTrim"), 5.8 if heavy else 4.5, 0.28, 0.5, 0.0, 0.0, 0.0)
	cylinder(radar, m.get("dark"), 0.22, 1.1, 0.0, -0.55, 0.0, "y", 7.0)
	var turrets = [main_turret]
	var ciws = Grp.new()
	ciws.position = Vector3(0.0, 3.5, -long * 0.34)
	g.add(ciws)
	cylinder(ciws, m.get("shipHullDark"), 1.2, 0.6, 0.0, 0.3, 0.0, "y", 10.0)
	box(ciws, m.get("ship"), 1.8, 1.3, 1.8, 0.0, 1.1, 0.0)
	for x in [-0.34, 0.34]:
		cylinder(ciws, m.get("dark"), 0.13, 3.1, x, 1.15, 2.1, "z", 7.0)
	turrets.append(ciws)
	var missile_muzzles = []
	var launchers = []
	var vls_cells = []
	if heavy:
		for side in [-1.0, 1.0]:
			var launcher = Grp.new()
			launcher.position = Vector3(side * 3.15, 4.0, -0.4)
			g.add(launcher)
			for i in 2:
				cylinder(launcher, m.get("missile"), 0.42, 5.4, 0.0, i * 0.9, 1.1 - i * 0.5, "z", 8.0)
			launcher.rotation.x = -0.16
			var muzzle = Grp.new()
			muzzle.position = Vector3(0.0, 0.45, 4.2)
			launcher.add(muzzle)
			missile_muzzles.append(muzzle)
			launchers.append(launcher)
		for row in 2:
			for col in 4:
				var cell = box(g, m.get("shipHullDark"), 1.15, 0.32, 1.35, (col - 1.5) * 1.38, 3.35, -4.2 - row * 1.55)
				box(g, m.get("shipTrim"), 0.65, 0.12, 0.78, cell.position.x, 3.55, cell.position.z)
				vls_cells.append(cell)
	else:
		for side in [-1.0, 1.0]:
			for i in 2:
				cylinder(g, m.get("shipHullDark"), 0.42, 3.8, side * 3.15, 3.7 + i * 0.58, -1.2, "z", 8.0)
			cylinder(g, m.get("shipTrim"), 0.65, 1.6, side * 3.45, 4.2, -5.7, "z", 9.0)
	var wakes = []
	for side in [-1.0, 1.0]:
		var wake = box(g, m.get("shipWake"), beam * 0.26, 0.08, long * 0.72, side * beam * 0.27, 0.02, -long * 0.72)
		wake.cast_shadow = false
		wake.receive_shadow = false
		wakes.append(wake)
	var breakaways = ([main_turret, mast, ciws] + launchers).map(destruction_pose)
	var rig = {
		type = type, silhouette = "guided-missile-destroyer" if heavy else "armed-patrol-corvette",
		mainTurret = main_turret, gunMount = gun_mount, gunMuzzles = gun_muzzles,
		muzzleFlashes = muzzle_flashes, turrets = turrets, mast = mast, radar = radar,
		missileMuzzles = missile_muzzles, launchers = launchers, vlsCells = vls_cells, ciws = ciws,
		wakes = wakes, breakaways = breakaways, recoilBaseZ = gun_mount.position.z, meshCount = 0.0,
	}
	var _fn1 = func(o):
		if o.get("isMesh"):
			rig.meshCount += 1.0
	g.traverse(_fn1)
	_merge_static_meshes(g, wakes, false, "s10_ship_%s_hull" % type)
	_merge_static_meshes(main_turret, [], false, "s10_ship_%s_tur" % type)
	_merge_static_meshes(mast, [], false, "s10_ship_%s_mast" % type)
	_merge_static_meshes(ciws, [], false, "s10_ship_%s_ciws" % type)
	g.user_data.shipRig = rig
	Tex.ground_on()
	return g


static func build_enemy_slot(parent, m, index, target_aircraft_span, surface_scale, surface_ceiling, family):
	var group = Grp.new()
	parent.add(group)
	group.visible = false
	var variants = {}
	var hit_radius = {}
	if family == "air":
		for type in AIR_TYPES:
			var model = build_aircraft_variant(group, m, type)
			model.scale = Vector3.ONE * (float(target_aircraft_span) / model.user_data.get("baseSpan"))
			model.user_data.visualSpan = target_aircraft_span
			variants[type] = model
	else:
		for type in SHIP_TYPES:
			var model = build_ship_variant(group, m, type)
			model.user_data.fittedTop = fit_surface_prop(model, surface_scale, surface_ceiling)
			hit_radius[type] = model.user_data.get("baseRadius") * surface_scale
			variants[type] = model
	var damage_fx = build_destruction_fx(group, m)
	for v in variants.values():
		v.visible = false
	return {
		group = group, variants = variants, damageFx = damage_fx, hitRadius = hit_radius, family = family,
		index = index, active = false, destroying = false,
	}


static func build_turret_model(parent = null, m = null):
	var g = Grp.new()
	parent.add(g)
	g.name = "stage10-twin-aa-cannon"
	g.user_data.baseRadius = 11.0
	cylinder(g, m.get("groundArmorDark"), 8.6, 1.3, 0.0, 0.7, 0.0, "y", 14.0)
	cylinder(g, m.get("groundArmor"), 6.8, 1.6, 0.0, 1.65, 0.0, "y", 14.0)
	var stabilizers = []
	for _e1 in [[-8.5, 0.0, 9.0, 2.0], [8.5, 0.0, 9.0, 2.0], [0.0, -8.5, 2.0, 9.0], [0.0, 8.5, 2.0, 9.0]]:
		var x = _e1[0]
		var z = _e1[1]
		var sx = _e1[2]
		var sz = _e1[3]
		var arm = box(g, m.get("groundArmorDark"), sx, 0.75, sz, x, 0.65, z)
		var foot = cylinder(g, m.get("slab"), 1.55, 0.7, x * 1.38, 0.35, z * 1.38, "y", 10.0)
		stabilizers.append({arm = arm, foot = foot})
	for i in 8:
		var a = i * PI * 0.25
		cylinder(g, m.get("groundTrim"), 0.32, 1.8, sin(a) * 6.7, 2.6, cos(a) * 6.7, "y", 7.0)
	var traverse = Grp.new()
	g.add(traverse)
	traverse.position.y = 2.45
	cylinder(traverse, m.get("groundArmorDark"), 5.7, 1.15, 0.0, 0.55, 0.0, "y", 14.0)
	box(traverse, m.get("groundArmor"), 9.6, 3.4, 7.6, 0.0, 2.5, -0.15)
	for side in [-1.0, 1.0]:
		var cheek = box(traverse, m.get("groundArmorDark"), 2.1, 3.9, 8.5, side * 4.25, 2.6, -0.35)
		cheek.rotation.z = -side * 0.08
		box(traverse, m.get("groundTrim"), 0.38, 2.7, 5.8, side * 5.15, 2.7, -0.4)
	box(traverse, m.get("groundArmorDark"), 6.2, 1.2, 4.4, 0.0, 4.6, -1.1)
	var elevation = Grp.new()
	elevation.position = Vector3(0.0, 3.3, 1.4)
	traverse.add(elevation)
	var barrels = []
	var muzzles = []
	var muzzle_flashes = []
	for side in [-1.0, 1.0]:
		cylinder(elevation, m.get("groundArmorDark"), 0.78, 4.4, side * 2.05, 0.0, 1.5, "z", 10.0)
		var barrel = cylinder(elevation, m.get("airArmor"), 0.42, 13.5, side * 2.05, 0.0, 9.6, "z", 10.0)
		cylinder(elevation, m.get("groundTrim"), 0.62, 1.7, side * 2.05, 0.0, 16.25, "z", 10.0)
		var muzzle = Grp.new()
		muzzle.position = Vector3(side * 2.05, 0.0, 17.2)
		elevation.add(muzzle)
		muzzles.append(muzzle)
		barrels.append(barrel)
		var flash = mesh(elevation, Geo.sphere(1.0, 8.0, 6.0), m.get("flash"), side * 2.05, 0.0, 17.5)
		flash.visible = false
		flash.cast_shadow = false
		flash.receive_shadow = false
		muzzle_flashes.append(flash)
	var radar = Grp.new()
	radar.position = Vector3(0.0, 5.5, -3.2)
	traverse.add(radar)
	cylinder(radar, m.get("groundArmorDark"), 0.5, 3.6, 0.0, 1.6, 0.0, "y", 8.0)
	var dish = mesh(radar, Geo.cylinder(0.45, 2.65, 0.75, 12.0), m.get("groundArmor"), 0.0, 3.1, 0.0)
	dish.rotation.x = 0.72
	box(traverse, m.get("groundOptic"), 2.2, 1.35, 1.1, 0.0, 4.7, 3.45)
	for x in [-3.05, 3.05]:
		box(traverse, m.get("groundArmorDark"), 2.1, 2.7, 3.8, x, 2.3, -5.2)
	var rig = {
		kind = "turret", silhouette = "stabilized-twin-aa", traverse = traverse, elevation = elevation,
		barrels = barrels, muzzles = muzzles, muzzleFlashes = muzzle_flashes, radar = radar,
		stabilizers = stabilizers, wheels = [], recoilBaseZ = elevation.position.z, meshCount = 0.0,
	}
	var _fn1 = func(o):
		if o.get("isMesh"):
			rig.meshCount += 1.0
	g.traverse(_fn1)
	_merge_static_meshes(g, [stabilizers[0].get("arm"), stabilizers[2].get("arm")], false, "s10_turret_base")
	_merge_static_meshes(traverse, [], false, "s10_turret_trav")
	g.user_data.turret = traverse
	g.user_data.groundRig = rig
	g.user_data.destructionRig = {
		kind = "turret",
		breakaways = [traverse, stabilizers[0].get("arm"), stabilizers[2].get("arm")].map(destruction_pose),
	}
	return g


static func build_tank_model(parent = null, m = null):
	var g = Grp.new()
	parent.add(g)
	g.name = "stage10-main-battle-tank"
	g.user_data.baseRadius = 10.5
	var wheels = []
	for side in [-1.0, 1.0]:
		box(g, m.get("track"), 2.75, 2.5, 20.5, side * 5.55, 1.8, 0.0)
		box(g, m.get("groundArmorDark"), 0.55, 1.35, 19.2, side * 7.0, 2.75, 0.0)
		for i in 5:
			var wheel = cylinder(g, m.get("groundTrim") if i == 0.0 or i == 4.0 else m.get("slab"), 1.45 if i == 0.0 or i == 4.0 else 1.25, 0.7, side * 7.05, 1.55, -7.6 + i * 3.8, "x", 12.0)
			wheels.append(wheel)
	box(g, m.get("groundArmorDark"), 10.2, 2.2, 18.2, 0.0, 2.1, -0.1)
	var hull = box(g, m.get("groundArmor"), 10.8, 2.8, 15.4, 0.0, 3.7, 0.2)
	hull.rotation.x = -0.035
	var glacis = box(g, m.get("groundArmor"), 9.8, 1.15, 5.2, 0.0, 5.15, 6.7)
	glacis.rotation.x = -0.16
	box(g, m.get("groundArmorDark"), 8.8, 0.65, 5.2, 0.0, 5.35, -6.1)
	for x in [-2.5, 0.0, 2.5]:
		box(g, m.get("dark"), 1.6, 0.3, 4.5, x, 5.75, -6.15)
	for x in [-4.15, 4.15]:
		cylinder(g, m.get("dark"), 0.48, 3.8, x, 6.1, -6.3, "y", 8.0)
	for side in [-1.0, 1.0]:
		box(g, m.get("groundTrim"), 1.15, 0.38, 3.2, side * 4.25, 5.45, 5.1)
		box(g, m.get("groundArmorDark"), 1.6, 1.4, 3.6, side * 4.35, 5.0, -3.5)
	var traverse = Grp.new()
	g.add(traverse)
	traverse.position = Vector3(0.0, 5.55, -0.45)
	cylinder(traverse, m.get("groundArmorDark"), 3.7, 0.8, 0.0, 0.4, 0.0, "y", 12.0)
	box(traverse, m.get("groundArmor"), 7.8, 2.8, 7.5, 0.0, 1.7, 0.0)
	var turret_nose = box(traverse, m.get("groundArmor"), 6.4, 2.2, 4.6, 0.0, 1.6, 4.2)
	turret_nose.rotation.x = -0.08
	for side in [-1.0, 1.0]:
		var cheek = box(traverse, m.get("groundArmorDark"), 1.45, 2.4, 6.5, side * 4.15, 1.55, 0.2)
		cheek.rotation.z = -side * 0.07
	var elevation = Grp.new()
	elevation.position = Vector3(0.0, 1.75, 3.55)
	traverse.add(elevation)
	cylinder(elevation, m.get("groundArmorDark"), 1.25, 2.5, 0.0, 0.0, 0.0, "z", 12.0)
	var barrel = cylinder(elevation, m.get("airArmor"), 0.56, 13.8, 0.0, 0.0, 8.05, "z", 12.0)
	cylinder(elevation, m.get("groundTrim"), 0.83, 2.1, 0.0, 0.0, 14.65, "z", 10.0)
	box(elevation, m.get("airArmor"), 2.25, 0.8, 1.7, 0.0, 0.0, 15.65)
	var muzzle = Grp.new()
	muzzle.position = Vector3(0.0, 0.0, 16.8)
	elevation.add(muzzle)
	var muzzle_flash = mesh(elevation, Geo.sphere(1.0, 8.0, 6.0), m.get("flash"), 0.0, 0.0, 17.1)
	muzzle_flash.visible = false
	muzzle_flash.cast_shadow = false
	muzzle_flash.receive_shadow = false
	cylinder(traverse, m.get("groundArmorDark"), 1.55, 0.85, -1.85, 3.45, -0.9, "y", 10.0)
	box(traverse, m.groundArmor, 2.7, 0.48, 2.3, -1.85, 3.9, -0.9).rotation.z = 0.16
	cylinder(traverse, m.get("groundOptic"), 0.62, 1.5, 2.2, 3.2, 1.1, "y", 9.0)
	cylinder(traverse, m.get("dark"), 0.13, 5.6, 2.9, 5.8, -1.8, "y", 6.0)
	box(traverse, m.get("groundTrim"), 5.9, 0.35, 0.8, 0.0, 3.0, -3.5)
	var rig = {
		kind = "tank", silhouette = "tracked-main-battle-tank", traverse = traverse, elevation = elevation,
		barrels = [barrel], muzzles = [muzzle], muzzleFlashes = [muzzle_flash], radar = null,
		stabilizers = [], wheels = wheels, recoilBaseZ = elevation.position.z, meshCount = 0.0,
	}
	var _fn1 = func(o):
		if o.get("isMesh"):
			rig.meshCount += 1.0
	g.traverse(_fn1)
	_merge_static_meshes(g, wheels, false, "s10_tank_hull")
	_merge_static_meshes(traverse, [], false, "s10_tank_trav")
	_merge_static_meshes(elevation, [muzzle_flash], false, "s10_tank_elev")
	g.user_data.turret = traverse
	g.user_data.groundRig = rig
	g.user_data.destructionRig = {kind = "tank", breakaways = [traverse, wheels[0], wheels[4], wheels[5], wheels[9]].map(destruction_pose)}
	return g


static func build_bunker_model(parent = null, m = null):
	var g = Grp.new()
	parent.add(g)
	g.user_data.baseRadius = 11.0
	box(g, m.get("slab"), 22.0, 5.5, 16.0, 0.0, 2.8, 0.0)
	var firing_slit = box(g, m.get("dark"), 18.0, 1.6, 2.2, 0.0, 4.4, 7.4)
	var roof = box(g, m.get("slab"), 14.0, 2.2, 11.0, 0.0, 6.6, 0.0)
	var vents = []
	for x in [-8.0, 8.0]:
		vents.append(cylinder(g, m.get("dark"), 1.5, 3.4, x, 7.6, -4.0, "y", 8.0))
	g.user_data.turret = null
	g.user_data.destructionRig = {kind = "bunker", breakaways = ([roof, firing_slit] + vents).map(destruction_pose)}
	return g


static func build_depot_model(parent = null, m = null):
	var g = Grp.new()
	parent.add(g)
	g.user_data.baseRadius = 12.0
	box(g, m.get("slab"), 30.0, 0.7, 26.0, 0.0, 1.2, 0.0)
	var tanks = []
	for i in 4:
		var tank = Grp.new()
		tank.position = Vector3(-9.0 + fmod(i, 2.0) * 18.0, 0.0, -7.0 + floorf(i / 2.0) * 14.0)
		g.add(tank)
		cylinder(tank, m.get("wall"), 5.0, 9.0, 0.0, 5.2, 0.0, "y", 12.0)
		box(tank, m.get("bossTrim"), 10.4, 0.7, 0.7, 0.0, 7.4, 0.0)
		tanks.append(tank)
	box(g, m.get("wall"), 12.0, 6.0, 9.0, 0.0, 4.2, 12.0)
	var roof = box(g, m.get("roof"), 13.5, 1.0, 10.5, 0.0, 7.5, 12.0)
	g.user_data.turret = null
	g.user_data.destructionRig = {kind = "depot", breakaways = (tanks + [roof]).map(destruction_pose)}
	return g


static func build_ground_slot(parent, m, index, visual_scale, ceiling, kind):
	var group = Grp.new()
	parent.add(group)
	group.visible = false
	var model = GROUND_BUILDERS[kind].call(group, m)
	model.user_data.fittedTop = fit_surface_prop(model, visual_scale, ceiling)
	model.visible = false
	var variants = {kind: model}
	var hit_radius = {kind: model.user_data.get("baseRadius") * visual_scale}
	var damage_fx = build_destruction_fx(group, m)
	return {
		group = group, variants = variants, damageFx = damage_fx, hitRadius = hit_radius, kind = kind,
		index = index, active = false, destroying = false,
	}


static func build_boss(parent, m):
	Tex.ground_off()
	var group = Grp.new()
	parent.add(group)
	group.visible = false
	var rig = Grp.new()
	group.add(rig)
	var armor_plates = []
	var wing_sections = []
	var tail_fins = []
	var visible_missiles = []
	armor_plates.append(box(rig, m.get("airEngine"), 27.0, 5.0, 72.0, 0.0, -3.2, -3.0))
	armor_plates.append(box(rig, m.get("boss"), 23.0, 8.0, 76.0, 0.0, 0.4, 0.0))
	armor_plates.append(box(rig, m.get("airArmor"), 17.0, 7.0, 55.0, 0.0, 6.2, -8.0))
	armor_plates.append(box(rig, m.get("boss"), 13.0, 4.0, 32.0, 0.0, 11.0, -13.0))
	var nose = mesh(rig, Geo.cone(11.5, 29.0, 6.0), m.get("boss"), 0.0, 0.4, 52.5)
	nose.rotation.x = PI * 0.5
	nose.name = "stage10-boss-bow"
	armor_plates.append(nose)
	for side in [-1.0, 1.0]:
		var cheek = box(rig, m.get("airArmor"), 6.5, 5.2, 31.0, side * 10.5, -0.8, 24.0)
		cheek.rotation.y = side * 0.07
		armor_plates.append(cheek)
		var fang = mesh(rig, Geo.cone(2.2, 17.0, 5.0), m.get("airStripe"), side * 8.5, -2.7, 44.0)
		fang.rotation.x = PI * 0.5
		fang.name = "stage10-boss-chin-fang-%s" % ["right" if side < 0.0 else "left"]
	var canopy_base = cylinder(rig, m.get("dark"), 8.5, 12.0, 0.0, 7.5, 25.0, "y", 6.0)
	canopy_base.scale.z = 1.35
	var canopy = cylinder(rig, m.get("shipGlass"), 6.8, 8.5, 0.0, 10.2, 27.0, "y", 6.0)
	canopy.scale.z = 1.32
	armor_plates.append(box(rig, m.get("airStripe"), 2.2, 0.9, 30.0, 0.0, 10.5, -12.0))
	for side in [-1.0, 1.0]:
		var inner = box(rig, m.get("boss"), 49.0, 3.8, 27.0, side * 26.0, 0.6, -5.0)
		inner.rotation.y = side * 0.11
		var outer = box(rig, m.get("airArmor"), 32.0, 3.0, 19.0, side * 48.0, 0.1, -13.0)
		outer.rotation.y = side * 0.29
		var leading = box(rig, m.get("bossTrim"), 38.0, 1.05, 4.4, side * 45.0, 2.2, -1.5)
		leading.rotation.y = side * 0.25
		var trailing = box(rig, m.get("airEngine"), 28.0, 2.0, 8.0, side * 47.0, -1.1, -23.0)
		trailing.rotation.y = side * 0.2
		wing_sections.append_array([inner, outer, leading, trailing])
		var tip = mesh(rig, Geo.cone(4.4, 19.0, 5.0), m.get("airArmor"), side * 61.0, 0.0, -5.0)
		tip.rotation.x = PI * 0.5
		tip.name = "stage10-boss-wing-blade-%s" % ["right" if side < 0.0 else "left"]
		wing_sections.append(tip)
		var tail = box(rig, m.get("boss"), 31.0, 2.8, 13.0, side * 25.0, 2.2, -39.0)
		tail.rotation.y = side * 0.31
		wing_sections.append(tail)
		var fin = box(rig, m.get("airArmor"), 3.5, 15.0, 20.0, side * 11.0, 10.0, -39.0)
		fin.rotation.z = side * 0.13
		fin.rotation.y = side * 0.08
		tail_fins.append(fin)
		var fin_slash = box(rig, m.get("airStripe"), 3.8, 1.8, 13.0, side * 12.1, 15.0, -38.0)
		fin_slash.rotation.z = side * 0.13
		fin_slash.rotation.y = side * 0.08
		tail_fins.append(fin_slash)
	armor_plates.append(box(rig, m.get("airEngine"), 38.0, 4.0, 13.0, 0.0, 1.1, -42.0))
	var engines = []
	for x in [-46.0, -24.0, 24.0, 46.0]:
		var nacelle = cylinder(rig, m.get("airEngine"), 6.1, 29.0, x, -1.1, -5.0, "z", 12.0)
		var cowl = cylinder(rig, m.get("bossTrim"), 6.7, 2.4, x, -1.1, 9.4, "z", 12.0)
		var fan = Grp.new()
		fan.position = Vector3(x, -1.1, 10.7)
		rig.add(fan)
		cylinder(fan, m.get("dark"), 4.8, 1.3, 0.0, 0.0, 0.0, "z", 12.0)
		for i in 4:
			var blade = box(fan, m.get("bossGlow"), 8.1, 0.72, 0.75, 0.0, 0.0, 0.0)
			blade.rotation.z = i * PI * 0.25
		cylinder(rig, m.get("airArmor"), 5.2, 4.2, x, -1.1, -20.0, "z", 12.0)
		var exhaust = cylinder(rig, m.get("airExhaust"), 3.6, 9.0, x, -1.1, -26.2, "z", 10.0)
		exhaust.cast_shadow = false
		exhaust.receive_shadow = false
		engines.append({nacelle = nacelle, cowl = cowl, fan = fan, exhaust = exhaust})
	var turrets = []
	for _e1 in [[-22.0, 16.0], [22.0, 16.0], [0.0, -30.0]]:
		var x = _e1[0]
		var z = _e1[1]
		var t = Grp.new()
		rig.add(t)
		t.position = Vector3(x, 4.4, z)
		cylinder(t, m.get("airEngine"), 5.4, 2.0, 0.0, -1.8, 0.0, "y", 10.0)
		cylinder(t, m.get("ship"), 4.7, 4.4, 0.0, 0.0, 0.0, "y", 8.0)
		box(t, m.get("airArmor"), 9.5, 3.6, 7.8, 0.0, 1.0, 1.8)
		cylinder(t, m.get("dark"), 1.05, 15.0, -1.8, 0.8, 8.8, "z", 8.0)
		cylinder(t, m.get("dark"), 1.05, 15.0, 1.8, 0.8, 8.8, "z", 8.0)
		box(t, m.get("airStripe"), 5.8, 0.8, 3.2, 0.0, 3.0, 1.8)
		var muzzle = Grp.new()
		muzzle.position = Vector3(0.0, 0.8, 16.4)
		t.add(muzzle)
		turrets.append({group = t, muzzle = muzzle})
	var pods = []
	for side in [-1.0, 1.0]:
		var pod = Grp.new()
		rig.add(pod)
		pod.position = Vector3(side * 57.0, -3.0, -8.0)
		box(pod, m.get("airArmor"), 11.0, 5.8, 22.0, 0.0, 0.0, 0.0)
		box(pod, m.get("bossTrim"), 11.8, 1.2, 5.0, 0.0, 3.2, 5.0)
		for i in 4:
			var mx = (1.0 if fmod(i, 2.0) else -1.0) * 2.6
			var my = floorf(i / 2.0) * 2.1 - 1.2
			var missile = Grp.new()
			missile.position = Vector3(mx, my, 2.0)
			pod.add(missile)
			cylinder(missile, m.get("dark"), 1.05, 11.0, 0.0, 0.0, 0.0, "z", 8.0)
			var missile_nose = mesh(missile, Geo.cone(1.1, 4.2, 8.0), m.get("airStripe"), 0.0, 0.0, 7.4)
			missile_nose.rotation.x = PI * 0.5
			visible_missiles.append(missile)
		pods.append(pod)
	var wing_anchors = {left = Grp.new(), right = Grp.new()}
	wing_anchors.left.name = "stage10-boss-left-wing-anchor"
	wing_anchors.right.name = "stage10-boss-right-wing-anchor"
	wing_anchors.left.position = Vector3(64.0, 0.0, -8.0)
	wing_anchors.right.position = Vector3(-64.0, 0.0, -8.0)
	rig.add_all([wing_anchors.get("left"), wing_anchors.get("right")])
	var mesh_count = [0.0]
	var point_lights = [0.0]
	var _fn1 = func(o):
		if o.get("isMesh"):
			mesh_count[0] += 1.0
		if o.get("isPointLight"):
			point_lights[0] += 1.0
	rig.traverse(_fn1)
	group.user_data.boss = {
		rig = rig, nose = nose, engines = engines, turrets = turrets, pods = pods,
		wingAnchors = wing_anchors, armorPlates = armor_plates, wingSections = wing_sections,
		tailFins = tail_fins, visibleMissiles = visible_missiles, silhouette = "brutal-siege-bomber",
		meshCount = mesh_count[0], pointLights = point_lights[0], span = 132.0, length = 116.0,
	}
	Tex.ground_on()
	return group


static func pooled_mesh(parent, geometry, material):
	var m = mesh(parent, geometry, material)
	m.visible = false
	return {mesh = m, active = false}


static func build_orb_slot(parent, m):
	var group = Grp.new()
	parent.add(group)
	group.visible = false
	var core = mesh(group, Geo.sphere(2.6, 6.0, 4.0), m.get("enemyRound"))
	core.cast_shadow = false
	core.receive_shadow = false
	var halo = flat(group, m.get("enemyHalo"), 5.2, 0.0, -0.6, 0.0, 8.0)
	return {mesh = group, core = core, halo = halo, active = false}


static func build_missile_slot(parent, m):
	var group = Grp.new()
	parent.add(group)
	group.visible = false
	var l = MISSILE_LENGTH
	var r = l * 0.085
	var body_len = l * 0.66
	var body = cylinder(group, m.get("missile"), r, body_len, 0.0, 0.0, -l * 0.06, "z", 10.0)
	body.cast_shadow = false
	var nose = mesh(group, Geo.cone(r, l * 0.24, 8.0), m.get("missile"), 0.0, 0.0, body_len * 0.5 + l * 0.06)
	nose.rotation.x = PI * 0.5
	nose.name = "stage10-enemy-homing-missile-nose"
	for z in [l * 0.16, -l * 0.02]:
		var band = cylinder(group, m.get("missileFin"), r * 1.14, l * 0.07, 0.0, 0.0, z, "z", 10.0)
		band.cast_shadow = false
	for a in [0.0, PI * 0.5]:
		var fin = box(group, m.get("missileFin"), l * 0.3, r * 0.5, l * 0.17, 0.0, 0.0, -body_len * 0.5 + l * 0.03)
		fin.rotation.z = a
		fin.cast_shadow = false
	var flame = cylinder(group, m.get("fire"), r * 0.85, l * 0.2, 0.0, 0.0, -l * 0.44, "z", 8.0)
	flame.cast_shadow = false
	return {mesh = group, nose = nose, active = false}


static func build_drop_slot(parent, m, drop_scale):
	var group = Grp.new()
	parent.add(group)
	group.visible = false
	var money = Grp.new()
	group.add(money)
	cylinder(money, m.get("money"), 4.0, 1.4, 0.0, 0.0, 0.0, "y", 14.0)
	box(money, m.get("dark"), 0.8, 1.55, 4.5, 0.0, 0.1, 0.0)
	var health = Grp.new()
	group.add(health)
	box(health, m.get("health"), 9.0, 1.6, 9.0, 0.0, 0.0, 0.0)
	box(health, m.get("healthRed"), 2.2, 1.75, 6.2, 0.0, 0.2, 0.0)
	box(health, m.get("healthRed"), 6.2, 1.75, 2.2, 0.0, 0.2, 0.0)
	var bomb_pack = Grp.new()
	group.add(bomb_pack)
	cylinder(bomb_pack, m.get("bombPack"), 3.2, 9.0, 0.0, 0.0, 0.0, "z", 12.0)
	var bomb_nose = mesh(bomb_pack, Geo.cone(3.2, 5.0, 10.0), m.get("bombPack"), 0.0, 0.0, 6.4)
	bomb_nose.rotation.x = PI * 0.5
	bomb_nose.name = "stage10-player-bomb-item-nose"
	for a in [0.0, PI * 0.5]:
		var fin = box(bomb_pack, m.get("powerCase"), 7.0, 0.5, 3.4, 0.0, 0.0, -4.4)
		fin.rotation.z = a
	var variants = {money = money, health = health, bomb = bomb_pack}
	for v in variants.values():
		v.scale = Vector3.ONE * drop_scale
		v.visible = false
	return {group = group, variants = variants, money = money, health = health, bombNose = bomb_nose, active = false}


static func build_explosion_slot(parent, m, index):
	var group = Grp.new()
	parent.add(group)
	group.visible = false
	var core = mesh(group, Geo.sphere(1.0, 6.0, 4.0), m.get("flash"))
	var fire = mesh(group, Geo.sphere(1.0, 6.0, 4.0), m.get("fire"))
	var ring = mesh(group, Geo.ring(0.55, 1.0, 14.0), m.get("flash"))
	ring.rotation.x = -PI * 0.5
	var debris = []
	for i in 8:
		debris.append(box(group, m.get("debris"), 1.2 + fmod(i, 3.0), 0.7 + fmod(i, 2.0), 2.0 + fmod(i + 1.0, 3.0), 0.0, 0.0, 0.0))
	var smoke = []
	for i in 4:
		smoke.append(mesh(group, Geo.sphere(1.0, 6.0, 4.0), m.get("smoke")))
	return {
		group = group, core = core, fire = fire, ring = ring, debris = debris, smoke = smoke, index = index,
		active = false,
	}


static func build_bomb_flash(parent, m):
	var group = Grp.new()
	parent.add(group)
	group.visible = false
	var sheet = flat(group, m.get("bombFlash"), 1.0, 0.0, 0.0, 0.0, 8.0)
	sheet.scale = Vector3.ONE * 1400.0
	var ring = mesh(group, Geo.ring(0.86, 1.0, 40.0), m.get("bombRing"))
	ring.rotation.x = -PI * 0.5
	ring.cast_shadow = false
	ring.receive_shadow = false
	return {group = group, sheet = sheet, ring = ring, active = false, t = 0.0}


static func build_player_impact_fx(parent, m):
	var group = Grp.new()
	parent.add(group)
	group.visible = false
	group.name = "stage10-player-impact-fx"
	var flash = mesh(group, Geo.sphere(1.0, 10.0, 7.0), m.get("flash"))
	var ring = mesh(group, Geo.ring(0.58, 1.0, 24.0), m.get("flash"))
	ring.rotation.x = -PI * 0.5
	var sparks = []
	for i in 12:
		sparks.append(box(group, m.get("airSpark"), 0.55 + fmod(i, 3.0) * 0.22, 0.42, 2.4 + fmod(i, 4.0) * 0.55, 0.0, 0.0, 0.0))
	var smoke = []
	for i in 6:
		smoke.append(mesh(group, Geo.sphere(1.0, 7.0, 5.0), m.get("smoke")))
	var fire = []
	for i in 3:
		fire.append(mesh(group, Geo.sphere(1.0, 8.0, 6.0), m.get("airFire")))
	var debris = []
	for i in 8:
		debris.append(box(group, m.get("debris"), 0.8 + fmod(i, 3.0) * 0.35, 0.5, 1.8 + fmod(i, 2.0) * 0.7, 0.0, 0.0, 0.0))
	var _fn1 = func(o):
		if not o.get("isMesh"):
			return
		o.cast_shadow = false
		o.receive_shadow = false
	group.traverse(_fn1)
	return {group = group, flash = flash, ring = ring, sparks = sparks, smoke = smoke, fire = fire, debris = debris}


static func ensure_stage10_flight_world(parent = Rig.scene):
	if parent == null:
		parent = Rig.scene
	Tex.ground_mode("s10", "")
	if built:
		return root
	built = true
	root = Grp.new()
	root.name = STAGE10_FLIGHT_KEY
	parent.add(root)
	var m = mats()
	var terrain_tiles = []
	for i in Kit.count(TILE_COUNT):
		terrain_tiles.append(build_terrain_tile(root, m, i))
	var coast_rigs = {
		coastOut = build_coast_tile(root, m, 0.0, m.get("java"), m.get("javaDark"), true),
		coastIn = build_coast_tile(root, m, 1.0, m.get("kalimantan"), m.get("forest"), false),
	}
	for rig in coast_rigs.values():
		rig.visible = false
	var clouds = []
	for i in Kit.count(CLOUD_POOL):
		clouds.append(build_cloud(root, m, i))
	var player_aircraft = Stage9Aircraft.build_armed_heavy_aircraft()
	player_aircraft.name = "stage10-player-aircraft"
	root.add(player_aircraft)
	var pdata = player_aircraft.user_data.get("transport")
	var authored_aircraft = Stage9Aircraft.transport_debug(player_aircraft)
	var f = Cfg.data.campaign.stage10.flight
	var player_visual_scale = f.get("playerVisualScale")
	var player_visual_span = authored_aircraft.get("spanUnits") * player_visual_scale
	var player_visual_length = authored_aircraft.get("lengthUnits") * player_visual_scale
	var enemy_aircraft_span = player_visual_span * f.get("enemyAircraftScaleRatio")
	player_aircraft.scale = Vector3.ONE * player_visual_scale
	pdata.flightVisual = {
		scale = player_visual_scale, span = player_visual_span, length = player_visual_length,
		halfSpan = player_visual_span * 0.5, enemyAircraftSpan = enemy_aircraft_span,
		enemyAircraftScaleRatio = f.get("enemyAircraftScaleRatio"),
		enemyAircraftHitRadius = enemy_aircraft_span * 0.42,
	}
	for gear in pdata.get("gear"):
		gear.strut.visible = false
		for wheel in gear.get("wheels"):
			wheel.visible = false
	pdata.ramp.visible = false
	pdata.cargoBay.visible = false
	for cannon in pdata.get("weapons").get("noseCannons"):
		cannon.group.visible = false
	pdata.flightRig = player_aircraft.get_children()[0]
	var pa_skip: Array = []
	for eng in pdata.get("engines"):
		pa_skip.append(eng.get("fan"))
		pa_skip.append(eng.get("exhaust"))
		_merge_static_meshes(eng.get("fan"), [], true, "s10_player_fan")
	_merge_static_meshes(pdata.flightRig, pa_skip, true, "s10_player_aircraft_hull")
	var _pa_noshadow = func(o):
		if o.get("isMesh") or o.get("isInstancedMesh"):
			o.cast_shadow = false
			o.receive_shadow = false
	player_aircraft.traverse(_pa_noshadow)
	var surface_ceiling = flight_surface_ceiling()
	var air_pool = air_pool_size(f)
	var ship_pool = ship_pool_size(f)
	var enemies = []
	for i in Kit.count(air_pool + ship_pool):
		enemies.append(build_enemy_slot(root, m, i, enemy_aircraft_span, f.get("ground").get("visualScale"), surface_ceiling, "air" if i < air_pool else "ship"))
	var ground_targets = []
	for i in Kit.count(GROUND_POOL):
		ground_targets.append(build_ground_slot(root, m, i, f.get("ground").get("visualScale"), surface_ceiling, GROUND_KINDS[fmod(i, GROUND_KINDS.size())]))
	var boss = build_boss(root, m)
	var player_round_mm := Inst.new(Geo.box(1.1, 1.1, 6.5), m.get("playerRound"), PLAYER_ROUND_POOL)
	player_round_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	player_round_mm.receive_shadow = false
	player_round_mm.multimesh.visible_instance_count = 0
	root.add(player_round_mm)
	var player_rounds = []
	for i in Kit.count(PLAYER_ROUND_POOL):
		player_rounds.append({mesh = RoundProxy.new(), active = false})
	var enemy_round_core_mm := Inst.new(Geo.sphere(2.6, 6.0, 4.0), m.get("enemyRound"), ENEMY_ROUND_POOL)
	enemy_round_core_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	enemy_round_core_mm.receive_shadow = false
	enemy_round_core_mm.multimesh.visible_instance_count = 0
	root.add(enemy_round_core_mm)
	var enemy_round_halo_mm := Inst.new(Geo.circle(5.2, 8.0).rotate_x(-PI * 0.5), m.get("enemyHalo"), ENEMY_ROUND_POOL)
	enemy_round_halo_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	enemy_round_halo_mm.receive_shadow = false
	enemy_round_halo_mm.multimesh.visible_instance_count = 0
	root.add(enemy_round_halo_mm)
	var enemy_rounds = []
	for i in Kit.count(ENEMY_ROUND_POOL):
		enemy_rounds.append({mesh = RoundProxy.new(), core = RoundProxy.new(), halo = RoundProxy.new(), active = false})
	var missiles = []
	for i in Kit.count(MISSILE_POOL):
		missiles.append(build_missile_slot(root, m))
	var drop_slots = []
	for i in Kit.count(DROP_POOL):
		drop_slots.append(build_drop_slot(root, m, f.get("dropVisualScale")))
	var explosions = []
	for i in Kit.count(EXPLOSION_POOL):
		explosions.append(build_explosion_slot(root, m, i))
	var bomb_flash = build_bomb_flash(root, m)
	var player_impact_fx = build_player_impact_fx(root, m)
	var player_hit = {
		halfSpan = maxf(f.get("playerRadius"), player_visual_span * 0.5 * f.get("playerHitSpanFraction")),
		halfLength = maxf(f.get("playerRadius"), player_visual_length * 0.5 * f.get("playerHitLengthFraction")),
		drawnHalfSpan = player_visual_span * 0.5, drawnHalfLength = player_visual_length * 0.5,
	}
	world = {
		playerHit = player_hit,
		missileVisual = {
			length = MISSILE_LENGTH, hitRadius = MISSILE_LENGTH * MISSILE_HIT_FRACTION,
			hitFraction = MISSILE_HIT_FRACTION,
		},
		surfaceVisual = {scale = f.get("ground").get("visualScale"), hitRadius = merge_all(enemies)},
		groundVisual = {scale = f.get("ground").get("visualScale"), hitRadius = merge_all(ground_targets)},
		dropVisual = {scale = f.get("dropVisualScale")}, root = root, M = m, terrainTiles = terrain_tiles,
		coastRigs = coast_rigs, clouds = clouds, playerAircraft = player_aircraft, enemies = enemies,
		groundTargets = ground_targets, boss = boss, playerRounds = player_rounds,
		playerRoundMM = player_round_mm, enemyRoundCoreMM = enemy_round_core_mm, enemyRoundHaloMM = enemy_round_halo_mm,
		enemyRounds = enemy_rounds, missiles = missiles, drops = drop_slots, explosions = explosions,
		bombFlash = bomb_flash, playerImpactFx = player_impact_fx,
	}
	root.user_data.stage10Flight = world
	WorldReg.register_campaign_world_root({
		key = STAGE10_FLIGHT_KEY, root = root, bounds = S10_FLIGHT_BOUNDS, lightsKey = STAGE10_FLIGHT_KEY,
		warmupViews = [{x = S10_FLIGHT_X, y = 0.0, z = -120.0, offset = {x = 0.0, y = 210.0, z = 0.0}}],
	})
	return root


static func stage10_flight_world():
	ensure_stage10_flight_world()
	return world
