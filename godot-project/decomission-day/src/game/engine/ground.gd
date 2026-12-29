extends RefCounted

## Memilih permukaan bertekstur (aspal, rumput, tanah, trotoar, lantai) untuk potongan
## tanah polos dari modul aturan, berdasarkan bentuk pipih dan warnanya.

const Kit = preload("res://src/game/engine/kit.gd")
const Mtl = preload("res://src/game/engine/mtl.gd")

static var indoor := false
static var moving := false
static var world := ""
static var _off_depth := 0
static var _mats: Dictionary = {}
static var _slides: Array = []
static var _ao: Dictionary = {}
static var _slide_shaders: Dictionary = {}


static func reset():
	indoor = false
	moving = false
	world = ""
	_off_depth = 0
	_mats = {}
	_slides = []
	_ao = {}


static func off() -> bool:
	return _off_depth > 0


static func push_off():
	_off_depth += 1


static func pop_off():
	_off_depth = maxi(0, _off_depth - 1)


static func drop(key: String):
	for d in [_mats, _ao]:
		for k in d.keys():
			if Kit.of_stage(str(k).get_slice("@", str(k).count("@")), key):
				d.erase(k)
	_slides = _slides.filter(func(e): return is_instance_valid(e[0]))


## Dipanggil di awal pembangunan tiap dunia: "indoor", "moving", atau kosong.
static func begin(key, mode = ""):
	world = str(key)
	indoor = mode == "indoor"
	moving = mode == "moving"


static func kind_of_color(c: Color, p_world: String = world, p_indoor: bool = indoor) -> String:
	var hi := maxf(c.r, maxf(c.g, c.b))
	var lo := minf(c.r, minf(c.g, c.b))
	var l := (hi + lo) * 0.5
	var s := 0.0 if hi - lo < 0.001 else (hi - lo) / (1.0 - absf(2.0 * l - 1.0))
	var h := c.h * 360.0
	if s > 0.13 and h > 62.0 and h < 165.0:
		return "grass"
	if s > 0.2 and h > 14.0 and h < 52.0 and l < 0.42:
		return "dirt"
	if s > 0.3 and h > 165.0 and h < 215.0:
		return "water" if l < 0.4 else ""
	if s > 0.3:
		return ""
	if l < 0.3:
		return "bunker" if p_indoor and p_world != "s5" else "asphalt"
	return "floor" if p_indoor else "pave"


static func surface(kind: String, p_world: String = world, p_indoor: bool = indoor, p_moving: bool = moving) -> Mtl:
	var k := kind + ("~" if p_moving else "") + ("@" + p_world if p_indoor else "")
	if _mats.has(k):
		return _mats[k]
	var gd: Material
	match kind:
		"grass": gd = Pal.park_grass_mat()
		"dirt": gd = Pal.dirt_mat()
		"asphalt": gd = Pal.asphalt_mat()
		"floor": gd = Pal.interior_floor_mat(20.0)
		"bunker": gd = Pal.bunker_floor_mat()
		"plaza": gd = Pal.monas_plaza_mat()
		"marble": gd = Pal.monas_marble_mat()
		"fence": gd = Pal.concrete_fence_mat()
		"water": gd = Pal.water_mat()
		_: gd = Pal.pavement_mat()
	if p_moving and gd is ShaderMaterial:
		if kind == "water":
			var m := gd.duplicate() as ShaderMaterial
			m.shader = Pal.shader("water_slide")
			_slide_shaders[m.shader.get_instance_id()] = true
			gd = m
		elif kind in ["grass", "dirt", "asphalt", "pave", "floor", "bunker"]:
			var m := gd.duplicate() as ShaderMaterial
			m.shader = Pal.shader("ground_slide")
			_slide_shaders[m.shader.get_instance_id()] = true
			gd = m
	if p_indoor and gd is ShaderMaterial and kind in ["floor", "bunker", "pave", "asphalt"]:
		gd = gd.duplicate()
		if _ao.has(p_world):
			_put_ao(gd, _ao[p_world])
	var r := Mtl.surface(gd)
	r.name = "tanah-" + k
	_mats[k] = r
	return r


static func _put_ao(m: ShaderMaterial, a: Array):
	m.set_shader_parameter("tex_ao", a[0])
	m.set_shader_parameter("ao_rect", a[1])
	m.set_shader_parameter("ao_strength", 0.8)


## Bayangan sudut lantai dari denah dinding.
static func apply_ao(bm):
	var res := 4
	var ao := Image.create(bm.cols * res, bm.rows * res, false, Image.FORMAT_L8)
	ao.fill(Color.WHITE)
	for r in bm.rows:
		for c in bm.cols:
			if bm.char_at(c, r) == "#":
				ao.fill_rect(Rect2i(c * res, r * res, res, res), Color(0.3, 0.3, 0.3))
				continue
			var near: Array[Vector2] = []
			for dr in range(-1, 2):
				for dc in range(-1, 2):
					if (dc != 0 or dr != 0) and bm.char_at(c + dc, r + dr) == "#":
						near.append(Vector2(dc, dr))
			if near.is_empty():
				continue
			for y in res:
				for x in res:
					var p := Vector2((x + 0.5) / res, (y + 0.5) / res)
					var v := 1.0
					for n in near:
						var d := Vector2(p.x - clampf(p.x, n.x, n.x + 1.0), p.y - clampf(p.y, n.y, n.y + 1.0)).length()
						v *= lerpf(0.42, 1.0, smoothstep(0.0, 0.62, d))
					ao.set_pixel(c * res + x, r * res + y, Color(v, v, v))
	_ao[world] = [ImageTexture.create_from_image(ao), Vector4(bm.x0, bm.z0, 1.0 / (bm.cols * bm.cell), 1.0 / (bm.rows * bm.cell))]
	for k in _mats:
		if k.ends_with("@" + world) and _mats[k].gd is ShaderMaterial:
			_put_ao(_mats[k].gd, _ao[world])


## Mengembalikan material permukaan bila benda ini potongan tanah, selain itu null.
static func pick(o, xf: Transform3D) -> Mtl:
	if o.get("_g_off"):
		return null
	var m: Mtl = o.material
	if m == null or m.textured or m.kind == "basic" or m.kind == "baked" or m.is_clear() or m.glow_energy() > 0.02 or m.user_data.get("noGround", false):
		return null
	var g = o.geometry
	if g == null or not g.type in ["box", "plane", "ring", "buffer", "shape", "cylinder"]:
		return null
	var bb: AABB
	if g.type == "box":
		bb = AABB(Vector3(g.p[0], g.p[1], g.p[2]) * -0.5, Vector3(g.p[0], g.p[1], g.p[2]))
	else:
		if g.type == "cylinder" and g.p[2] > 3.0:
			return null
		var a: Array = g.arrays(true)
		if a.is_empty():
			return null
		bb = _bounds(a[Mesh.ARRAY_VERTEX])
	if g.type == "box" and g.xf != Transform3D.IDENTITY:
		bb = g.xf * bb
	var sx := xf.basis.x.length()
	var sy := xf.basis.y.length()
	var sz := xf.basis.z.length()
	var s: Vector3
	if (g.type == "box" or g.type == "cylinder") and g.xf == Transform3D.IDENTITY:
		s = Vector3(bb.size.x * sx, bb.size.y * sy, bb.size.z * sz)
	elif (g.type == "plane" or g.type == "ring" or g.type == "shape") and g.xf == Transform3D.IDENTITY and absf(xf.basis.z.normalized().y) > 0.9:
		s = Vector3(bb.size.x * sx, bb.size.z * sz, bb.size.y * sy)
	else:
		s = (xf * bb).size
	if s.x * s.z < 520.0 or minf(s.x, s.z) < 8.0 or s.y > maxf(3.2, minf(s.x, s.z) * 0.16) and g.type != "buffer":
		return null
	if absf(xf.basis.y.normalized().y) < 0.9 and g.type != "plane" and g.type != "ring" and g.type != "shape":
		return null
	var has_ctx: bool = bool(o.get("_g_has"))
	var p_world: String = o.get("_g_world") if has_ctx else world
	var p_indoor: bool = bool(o.get("_g_indoor")) if has_ctx else indoor
	var p_moving: bool = bool(o.get("_g_moving")) if has_ctx else moving
	var k := kind_of_color(m.color, p_world, p_indoor)
	return null if k == "" else surface(k, p_world, p_indoor, p_moving)


static func is_slide_mat(gd: Material) -> bool:
	return gd is ShaderMaterial and gd.shader != null and _slide_shaders.has(gd.shader.get_instance_id())


## Mengikat offset awal tekstur ruang-objek sekali saat potongan dunia bergulir masuk pohon,
## supaya tiap segmen tersambung mulus tanpa perlu pembaruan per frame.
static func anchor_slide(n: GeometryInstance3D):
	if n.get("_slide_anchored"):
		return
	var gd := n.material_override
	if not is_slide_mat(gd):
		return
	n.set("_slide_anchored", true)
	var p := n.global_position
	var sm := (gd as ShaderMaterial).duplicate() as ShaderMaterial
	sm.set_shader_parameter("slide_off", Vector2(p.x, p.z))
	n.material_override = sm


static func _bounds(v: PackedVector3Array) -> AABB:
	if v.is_empty():
		return AABB()
	var a := v[0]
	var b := v[0]
	for q in v:
		a = a.min(q)
		b = b.max(q)
	return AABB(a, b - a)


## Dipertahankan untuk kompatibilitas: shader SLIDE kini memakai koordinat ruang objek langsung.
static func track(_n: GeometryInstance3D):
	pass


static func tick():
	pass
