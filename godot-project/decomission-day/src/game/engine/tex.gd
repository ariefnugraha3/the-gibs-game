class_name GameTex
extends RefCounted

## Tekstur modul aturan: gambar kanvas, atau permukaan jadi dari pustaka material.

const Cvs = preload("res://src/game/engine/cvs.gd")
const Dress = preload("res://src/game/engine/dress.gd")
const Flora = preload("res://src/game/engine/flora.gd")
const Ground = preload("res://src/game/engine/ground.gd")
const Grp = preload("res://src/game/engine/grp.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Mtl = preload("res://src/game/engine/mtl.gd")
const Walls = preload("res://src/game/engine/walls.gd")

var tex: Texture2D
var surface: Material
var repeat := Vector2.ONE
var offset := Vector2.ZERO
var cvs: Cvs
var _nu = false
var needsUpdate = false:
	set(v):
		if v and cvs:
			cvs.repaint()


static func make_texture(w, h, draw: Callable, rep_x = 1.0, rep_y = 1.0) -> GameTex:
	var c := Cvs.new(w, h)
	match draw.get_argument_count():
		0: draw.call()
		1: draw.call(c)
		_: draw.call(c, w, h)
	var t := GameTex.new()
	t.tex = c.texture()
	t.repeat = Vector2(rep_x, rep_y)
	return t


## Permukaan bertekstur bawaan game (aspal, rumput, dan sejenisnya).
static func surf(m) -> GameTex:
	var t := GameTex.new()
	t.surface = Ground.surface(m).gd if m is String else m
	return t


## Marka jalan: garis putus di tengah dan dua garis tepi (dulu menyatu di tekstur).
static func road_marks(parent, len_, width, x, y, z, vertical):
	var root := Grp.new()
	parent.add_child(root)
	root.position = Vector3(x, y, z)
	if vertical:
		root.rotation.y = PI / 2.0
	var n := floori(len_ / 32.0)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = PlaneMesh.new()
	(mm.mesh as PlaneMesh).size = Vector2.ONE
	mm.instance_count = n + 2
	for i in n:
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(17.0, 1.0, 1.1)), Vector3(-len_ / 2.0 + 16.0 + i * 32.0, 0.02, 0.0)))
	for s in 2:
		mm.set_instance_transform(n + s, Transform3D(Basis.from_scale(Vector3(len_, 1.0, 0.9)), Vector3(0.0, 0.02, width * (0.44 if s else -0.44))))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = Pal.road_paint_mat()
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(mi)


static func new_canvas(w, h) -> Cvs:
	return Cvs.new(w, h)


static func canvas_texture(c: Cvs) -> GameTex:
	var t := GameTex.new()
	t.cvs = c
	t.tex = c.texture(true)
	return t


static func speckle(g, w, h, colors, n, s_min, s_max):
	for i in Kit.count(n):
		g.fillStyle = colors[int(Kit.rnd() * colors.size())]
		var s = s_min + Kit.rnd() * (s_max - s_min)
		g.globalAlpha = 0.2 + Kit.rnd() * 0.5
		g.fillRect(Kit.rnd() * w, Kit.rnd() * h, s, s)
	g.globalAlpha = 1.0


# relief sudah menyatu dengan material permukaan
static func make_normal_map(_w, _h, _draw, _strength = 2.0):
	return null


static func noise_height(_base, _jitter, _n, _s_min, _s_max) -> Callable:
	return func(_g, _w, _h): pass


static func mix_color(a, b, k) -> Color:
	return Kit.hex(a).lerp(Kit.hex(b), clampf(k, 0.0, 1.0))


static func intro_sky_texture():
	return null


static func fog_canopy_texture(clear_r, feather_r, disk_r) -> GameTex:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 0))
	g.set_color(1, Color(1, 1, 1, 1))
	g.set_offset(0, clear_r / disk_r)
	g.set_offset(1, minf(1.0, (clear_r + feather_r) / disk_r))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 256
	t.height = 256
	var o := GameTex.new()
	o.tex = t
	return o


static func ground_mode(key, mode):
	Ground.begin(key, mode)


static func ground_off():
	Ground.push_off()


static func ground_on():
	Ground.pop_off()


static func dress_avatar(d):
	return Dress.avatar(d)


static func wall_mat(color, k = 0.8):
	return Walls.paint(color, k)


## Warna lahan diredam agar tidak menyala di bawah pencahayaan baru.
static func land_mat(color, rows = 0.0, flood = 0.0, keep = 0.72):
	var c := Kit.hex(color)
	var g := c.get_luminance()
	c = Color(g, g, g).lerp(c, keep)
	return Mtl.surface(Pal.land_mat(c, float(rows), float(flood)))


static func trim_mat():
	return Walls.trim_mat()


static func tree_model(kind_, seed_v = 0.0, solo = false):
	return Flora.tree_model(kind_, seed_v, solo)


static func tree_field(host):
	return Flora.tree_field(host)
