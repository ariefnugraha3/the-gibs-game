class_name GameMtl
extends RefCounted

## Resep material: properti gaya versi web yang memetakan ke material Godot. Material
## yang sudah dilebur ke batch dipisah lagi otomatis saat warnanya diubah.

const Batch = preload("res://src/game/engine/batch.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Tex = preload("res://src/game/engine/tex.gd")

const FRONT_SIDE := 0.0
const BACK_SIDE := 1.0
const DOUBLE_SIDE := 2.0
const NORMAL := 1.0
const ADDITIVE := 2.0
const GLOW := 1.55

var kind := "lambert"
var gd: Material
var textured := false
var map = null
var side := 0.0
var toneMapped = true
var depthWrite = true
var blending := 1.0
var roughness := 0.78
var metalness := 0.08
var needsUpdate = false
var user_data := {}
var name = ""
var rotation := 0.0:
	set(v): rotation = v
var baked_in: Array = []
var _std: StandardMaterial3D

var color := Color.WHITE:
	set(v):
		color = v if v is Color else Kit.hex(v)
		if not baked_in.is_empty():
			Batch.release(self)
		_push_color()
var emissive := Color.BLACK:
	set(v):
		emissive = v if v is Color else Kit.hex(v)
		if not baked_in.is_empty():
			Batch.release(self)
		_push_glow()
var emissiveIntensity := 1.0:
	set(v):
		if v == emissiveIntensity:
			return
		emissiveIntensity = v
		if not baked_in.is_empty():
			Batch.release(self)
		_push_glow()
var opacity := 1.0:
	set(v):
		if v == opacity:
			return
		opacity = v
		if not baked_in.is_empty():
			Batch.release(self)
		_push_color()
var transparent = false:
	set(v):
		transparent = v
		_push_color()


static func lambert(o = {}) -> GameMtl: return _make("lambert", o)
static func basic(o = {}) -> GameMtl: return _make("basic", o)
static func standard(o = {}) -> GameMtl: return _make("standard", o)
static func phong(o = {}) -> GameMtl: return _make("phong", o)
static func sprite(o = {}) -> GameMtl: return _make("sprite", o)
static func line_basic(o = {}) -> GameMtl: return _make("basic", o)
static func points(o = {}) -> GameMtl: return _make("basic", o)


## Membungkus material Godot jadi (tanah, dinding, air, dan sejenisnya).
static func surface(m: Material) -> GameMtl:
	var r := GameMtl.new()
	r.kind = "surface"
	r.textured = true
	r.gd = m
	return r


static func _make(k: String, o: Dictionary) -> GameMtl:
	var m := GameMtl.new()
	m.kind = k
	var t = o.get("map")
	if t is Tex and t.surface:
		m.textured = true
		m.map = t
		m.gd = t.surface
		if t.surface == Pal.city_building_mat():
			m.user_data.wall = 0.62
		m.color = Kit.hex(o.get("color", 0xffffff))
		return m
	var s := StandardMaterial3D.new()
	m._std = s
	m.gd = s
	m.side = float(o.get("side", 0.0))
	m.toneMapped = o.get("toneMapped", true)
	m.depthWrite = o.get("depthWrite", true)
	m.blending = float(o.get("blending", 1.0))
	var unlit := k == "basic" or k == "sprite"
	if unlit:
		s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	if o.has("roughness"):
		m.roughness = float(o.roughness)
	elif k == "phong":
		m.roughness = clampf(0.8 - float(o.get("shininess", 30.0)) / 220.0, 0.25, 0.8)
	m.metalness = float(o.get("metalness", 0.08)) * (0.6 if o.has("metalness") else 1.0)
	s.roughness = m.roughness
	s.metallic = m.metalness
	s.vertex_color_use_as_albedo = not unlit
	if m.side == DOUBLE_SIDE:
		s.cull_mode = BaseMaterial3D.CULL_DISABLED
	elif m.side == BACK_SIDE:
		s.cull_mode = BaseMaterial3D.CULL_FRONT
	if m.blending == ADDITIVE:
		s.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	if k == "sprite":
		s.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		s.billboard_keep_scale = true
	if not m.depthWrite:
		s.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	if o.get("depthTest", true) == false:
		s.no_depth_test = true
	if o.get("fog", true) == false:
		s.disable_fog = true
	if t:
		m.set_map(t)
	m.transparent = o.get("transparent", false)
	if o.has("opacity"):
		m.opacity = float(o.opacity)
	m.color = Kit.hex(o.get("color", 0xffffff))
	if o.has("emissiveIntensity"):
		m.emissiveIntensity = float(o.emissiveIntensity)
	if o.has("emissive"):
		m.emissive = Kit.hex(o.emissive)
	var em = o.get("emissiveMap")
	if em is Tex and em.tex:
		s.emission_texture = em.tex
		s.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	return m


func set_map(t) -> void:
	map = t
	if t is Tex and _std:
		textured = true
		_std.albedo_texture = t.tex
		_std.texture_repeat = true
		_std.uv1_scale = Vector3(t.repeat.x, t.repeat.y, 1.0)
		_std.uv1_offset = Vector3(t.offset.x, t.offset.y, 0.0)
		_std.vertex_color_use_as_albedo = false
		_std.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC


func is_clear() -> bool:
	return transparent or opacity < 0.995


func glow_energy() -> float:
	if kind == "basic":
		return 1.0
	return maxf(emissive.r, maxf(emissive.g, emissive.b)) * emissiveIntensity


func _push_color() -> void:
	if _std == null:
		return
	var c := color
	# warna di atas 1 dipotong agar tampil sama dengan versi 8-bit
	c = Color(clampf(c.r, 0.0, 1.0), clampf(c.g, 0.0, 1.0), clampf(c.b, 0.0, 1.0), clampf(opacity, 0.0, 1.0))
	_std.albedo_color = c
	var want := BaseMaterial3D.TRANSPARENCY_ALPHA if is_clear() or blending == ADDITIVE else BaseMaterial3D.TRANSPARENCY_DISABLED
	if _std.transparency != want:
		_std.transparency = want


func _push_glow() -> void:
	if _std == null or kind == "basic" or kind == "sprite":
		return
	var on := emissive.r + emissive.g + emissive.b > 0.001
	if on and not _std.emission_enabled:
		_std.emission_enabled = true
	if _std.emission_enabled:
		_std.emission = emissive
		_std.emission_energy_multiplier = maxf(0.0, emissiveIntensity) * GLOW


func dispose() -> void:
	pass


func clone_self() -> GameMtl:
	var m := GameMtl.new()
	m.kind = kind
	m.textured = textured
	m.map = map
	m.side = side
	m.toneMapped = toneMapped
	m.depthWrite = depthWrite
	m.blending = blending
	m.roughness = roughness
	m.metalness = metalness
	if _std:
		m._std = _std.duplicate()
		m.gd = m._std
	elif kind == "baked":
		m.gd = gd.duplicate()
	else:
		m.gd = gd
	m.transparent = transparent
	m.opacity = opacity
	m.color = color
	m.emissiveIntensity = emissiveIntensity
	m.emissive = emissive
	return m


static var _ghosts: Dictionary = {}


## Kembaran tembus pandang untuk penghalang yang sedang dipudarkan.
func ghost() -> Material:
	var id := gd.get_instance_id()
	if _ghosts.has(id):
		return _ghosts[id]
	var g: Material
	if gd is ShaderMaterial:
		var sm := (gd as ShaderMaterial).duplicate() as ShaderMaterial
		sm.shader = _ghost_shader((gd as ShaderMaterial).shader)
		g = sm
	else:
		g = gd.duplicate()
	_ghosts[id] = g
	return g


static var _ghost_shaders: Dictionary = {}


static func _ghost_shader(src: Shader) -> Shader:
	var id := src.get_instance_id()
	if not _ghost_shaders.has(id):
		var code := src.code
		var at := code.find("void fragment() {")
		code = code.substr(0, at) + "instance uniform float ghost_alpha = 1.0;\n" + code.substr(at)
		var end := code.rfind("}")
		code = code.substr(0, end) + "\tALPHA = ghost_alpha;\n}\n"
		var s := Shader.new()
		s.code = code
		_ghost_shaders[id] = s
	return _ghost_shaders[id]
