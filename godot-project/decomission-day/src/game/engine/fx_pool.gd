extends Node3D

## Tampilan efek tempur: kilat moncong, selongsong, ledakan berlapis, semburan, dan bekas
## di lantai. Murni visual; aturan kerusakan ada di Fx.

var explosions: Array[Dictionary] = []
var particles: Array[Dictionary] = []
var casings: Array[Dictionary] = []
var decals: Array[Dictionary] = []

var _m_casing: StandardMaterial3D
var _m_gib: StandardMaterial3D
var _decal_tex: ImageTexture
var _scorch_tex: ImageTexture

const BOOM_LIGHTS := 3
const RING_POOL := 20
const SCORCH_POOL := 14
const CASING_POOL := 24
const GIB_POOL := 36
const DECAL_POOL := 28

var sprites: SpriteFx
var _vr := RandomNumberGenerator.new()
var _boom_lights: Array[OmniLight3D] = []
var _muzzle_light: OmniLight3D
var _rings: Array[MeshInstance3D] = []
var _ring_i := 0
var _scorches: Array[Dictionary] = []
var _scorch_i := 0
var _casing_pool: Array[Dictionary] = []
var _casing_i := 0
var _gib_pool: Array[Dictionary] = []
var _gib_i := 0
var _decal_pool: Array[Dictionary] = []
var _decal_i := 0


func _ready() -> void:
	_m_casing = Pal.mat(Color("#e8c15a"), Color("#b88a28"), 0.5, 0.25, 0.85)
	_m_gib = Pal.mat(Color("#3d444c"), Color.BLACK, 0.0, 0.62, 0.45)
	_decal_tex = _build_splat_texture()
	_scorch_tex = _build_scorch_texture()
	_vr.seed = 5150

	sprites = SpriteFx.new()
	add_child(sprites)
	if bool(SceneRouter.quality("fx_lights")):
		for i in BOOM_LIGHTS:
			_boom_lights.append(_make_light(0.0))
		_muzzle_light = _make_light(62.0)
	for i in RING_POOL:
		var m := ShaderMaterial.new()
		m.shader = Pal.shader("shock")
		var r := ProceduralBuilder.add_plane(self, Vector2(2, 2), m)
		r.visible = false
		_rings.append(r)
	for i in SCORCH_POOL:
		var sm := StandardMaterial3D.new()
		sm.albedo_texture = _scorch_tex
		sm.albedo_color = Color(0.02, 0.018, 0.016, 0.0)
		sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		var p := ProceduralBuilder.add_plane(self, Vector2(1, 1), sm)
		p.visible = false
		_scorches.append({"node": p, "mat": sm, "life": 0.0})
	for i in CASING_POOL:
		var cm := ProceduralBuilder.add_box(self, Vector3(0.32, 0.32, 0.92), _m_casing, Vector3.ZERO, Vector3.ZERO, false)
		cm.visible = false
		_casing_pool.append({"node": cm, "vel": Vector3.ZERO, "spin": Vector3.ZERO, "life": 0.0, "floor": 0.0, "bounced": false})
	for i in GIB_POOL:
		var gm := ProceduralBuilder.add_box(self, Vector3(1.1, 0.5, 1.6), _m_gib, Vector3.ZERO, Vector3.ZERO, false)
		gm.visible = false
		_gib_pool.append({"node": gm, "vel": Vector3.ZERO, "spin": Vector3.ZERO, "life": 0.0, "gravity": 115.0, "floor": 0.0, "trail": false, "trail_t": 0.0})
	for i in DECAL_POOL:
		var dm := StandardMaterial3D.new()
		dm.albedo_texture = _decal_tex
		dm.albedo_color = Color(0.5, 0.5, 0.5, 0.0)
		dm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		dm.roughness = 0.09
		dm.metallic_specular = 0.7
		dm.emission_enabled = true
		dm.emission = Color.BLACK
		dm.emission_energy_multiplier = 0.0
		dm.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		var dp := ProceduralBuilder.add_plane(self, Vector2(1, 1), dm)
		dp.visible = false
		_decal_pool.append({"node": dp, "mat": dm, "life": 0.0})


func _make_light(rng_m: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.omni_range = maxf(1.0, rng_m)
	l.omni_attenuation = 1.3
	l.light_energy = 0.0
	l.visible = false
	add_child(l)
	return l


func _build_scorch_texture() -> ImageTexture:
	var sz := 64
	var n := Pal._noise_img(909, 0.05, 3, sz).get_data()
	var out := PackedByteArray(); out.resize(sz * sz * 4)
	for y in sz:
		for x in sz:
			var d := Vector2(x - 31.5, y - 31.5).length() / 31.5
			var ang := atan2(y - 31.5, x - 31.5)
			var ray := sin(ang * 9.0) * 0.06 + sin(ang * 17.0 + 1.3) * 0.05
			var a := smoothstep(0.96, 0.18, d + ray + (n[y * sz + x] / 255.0 - 0.5) * 0.5)
			var o := (y * sz + x) * 4
			out[o] = 255; out[o + 1] = 255; out[o + 2] = 255
			out[o + 3] = int(a * 255.0) if d < 0.98 else 0
	return Pal._bytes_tex(out, sz, sz)


func _build_splat_texture() -> ImageTexture:
	var sz := 96
	var img := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	img.fill(Color(1, 1, 1, 0))
	var rng := RandomNumberGenerator.new(); rng.seed = 4405
	var blobs: Array[Vector3] = [Vector3(32, 32, 15)]
	for _i in 20:
		var a := rng.randf() * TAU
		var d := rng.randf_range(9.0, 27.0)
		blobs.append(Vector3(32.0 + cos(a) * d, 32.0 + sin(a) * d, lerpf(7.5, 1.6, (d - 9.0) / 18.0) * rng.randf_range(0.8, 1.2)))
	# medan ketebalan cairan: tepi lebih gelap (menipis), tengah memantul terang
	for y in sz:
		for x in sz:
			var f := 0.0
			for b in blobs:
				var q := Vector2(x + 0.5 - b.x * 1.5, y + 0.5 - b.y * 1.5).length_squared() / (b.z * b.z * 2.25)
				if q < 1.0:
					f += (1.0 - q) * (1.0 - q)
			if f > 0.06:
				var a := smoothstep(0.08, 0.26, f)
				var l := lerpf(0.5, 1.0, smoothstep(0.16, 0.42, f)) * lerpf(1.0, 0.72, smoothstep(0.6, 1.3, f))
				img.set_pixel(x, y, Color(l, l, l, a * 0.95))
	return Pal._tex(img)


func clear_all() -> void:
	explosions.clear()
	particles.clear()
	casings.clear()
	decals.clear()
	sprites.clear()
	if _muzzle_light:
		_muzzle_light.visible = false
	for l in _boom_lights:
		l.visible = false
	for r in _rings:
		r.visible = false
	for sc in _scorches:
		sc["life"] = 0.0
		(sc["node"] as Node3D).visible = false
	for cs in _casing_pool:
		cs["life"] = 0.0
		(cs["node"] as Node3D).visible = false
	for gb in _gib_pool:
		gb["life"] = 0.0
		(gb["node"] as Node3D).visible = false
	for dc in _decal_pool:
		dc["life"] = 0.0
		(dc["node"] as Node3D).visible = false


func spawn_muzzle_flash(origin: Vector3, dir: Vector3, col: Color = Color("#ffde82"), scale_m: float = 1.0) -> void:
	var hot := col.lerp(Color.WHITE, 0.4)
	var fade := Color(col, 0.0)
	var is_plasma := col.b > col.r
	var ln := _vr.randf_range(0.85, 1.25) * scale_m
	sprites.emit(true, SpriteFx.GLOW, origin, Vector3.ZERO, 0.07, 9.0 * scale_m, 5.0 * scale_m, Color(col, 0.55), fade)
	sprites.emit(true, SpriteFx.MUZZLE, origin + dir * 2.7 * ln, dir, 0.055, 4.6 * ln, 5.4 * ln, Color(hot * 1.7, 1.0), Color(col, 0.5), 0.0, 0.0, 1.5)
	sprites.emit(true, SpriteFx.EMBER, origin + dir * 0.6, dir * 8.0, 0.05, 3.0 * ln, 1.6 * ln, Color(hot * 1.8, 1.0), fade)
	if not is_plasma:
		for i in sprites.amount(2):
			var sv := dir * _vr.randf_range(50.0, 110.0) + Vector3(_vr.randf_range(-22, 22), _vr.randf_range(-4, 26), _vr.randf_range(-22, 22))
			sprites.emit(true, SpriteFx.STREAK, origin + dir * 2.0, sv, _vr.randf_range(0.08, 0.18), 0.6, 0.25, Color(1.7, 1.1, 0.5, 1.0), Color(1.0, 0.35, 0.08, 0.0), 60.0, 2.0, 3.2)
		sprites.emit(false, SpriteFx.SMOKE, origin + dir * 2.6, dir * 9.0 + Vector3(0, 5, 0), 0.55, 1.6, 6.2, Color(0.42, 0.4, 0.38, 0.26), Color(0.36, 0.36, 0.36, 0.0), 0.0, 2.4)
		if _muzzle_light and bool(SceneRouter.quality("fx_lights")):
			_muzzle_light.position = origin + dir * 3.0 + Vector3(0, 2, 0)
			_muzzle_light.light_color = col
			_muzzle_light.light_energy = 2.6 * scale_m
			_muzzle_light.visible = true


func spawn_casing(origin: Vector3, dir: Vector3, power: float, floor_y: float) -> void:
	if _casing_pool.is_empty():
		return
	var right := dir.cross(Vector3.UP).normalized()
	if right.length_squared() < 0.01:
		right = Vector3.RIGHT
	var eject_vel := (right * _vr.randf_range(10.0, 16.0) + Vector3(0, _vr.randf_range(12.0, 18.0), 0)) * power - dir * 3.0
	var cs: Dictionary = _casing_pool[_casing_i]
	_casing_i = (_casing_i + 1) % _casing_pool.size()
	var mesh: MeshInstance3D = cs["node"]
	mesh.position = origin - dir * 1.4
	mesh.rotation = Vector3.ZERO
	mesh.visible = true
	cs["vel"] = eject_vel
	cs["spin"] = Vector3(_vr.randf_range(-18, 18), _vr.randf_range(-18, 18), _vr.randf_range(-18, 18))
	cs["life"] = 1.4
	cs["floor"] = floor_y
	cs["bounced"] = false


func spawn_decal(pos: Vector3, is_blood: bool = false, radius: float = 6.5) -> void:
	if _decal_pool.is_empty():
		return
	var dc: Dictionary = _decal_pool[_decal_i]
	_decal_i = (_decal_i + 1) % _decal_pool.size()
	var col := Color("#b81d1d") if is_blood else Color("#2fbf66")
	var m: StandardMaterial3D = dc["mat"]
	m.albedo_color = Color(col.r * 0.5, col.g * 0.5, col.b * 0.5, 0.88)
	m.emission = col
	m.emission_energy_multiplier = 0.03 if is_blood else 0.09
	var mi: MeshInstance3D = dc["node"]
	mi.position = Vector3(pos.x, maxf(0.06, pos.y + 0.06), pos.z)
	mi.rotation = Vector3(0, _vr.randf_range(0.0, TAU), 0)
	mi.scale = Vector3(radius, 1.0, radius)
	mi.visible = true
	dc["life"] = 5.5


func spawn_explosion(center: Vector3, radius: float, ground_y: float, color: Color = Color("#ff6a20")) -> void:
	var r := maxf(8.0, radius)
	var low := center.y - ground_y < 14.0
	_blast_sprites(center, r, color, low)
	_shock_ring(Vector3(center.x, ground_y + 0.35, center.z), r * 1.15, color)
	if low:
		_scorch(Vector3(center.x, ground_y + 0.08, center.z), r)

	if not _boom_lights.is_empty() and bool(SceneRouter.quality("fx_lights")):
		var light: OmniLight3D = _boom_lights[0]
		for l in _boom_lights:
			if not l.visible:
				light = l
				break
		light.light_color = color.lerp(Color("#ffb060"), 0.4)
		light.omni_range = maxf(70.0, r * 3.0)
		light.position = center + Vector3(0, 6.0, 0)
		light.light_energy = 6.0
		light.visible = true
		explosions.append({"light_ref": light, "t": 0.0, "dur": 0.42})

	# pecahan logam terpental (pool pre-alokasi, nol queue_free di tengah pertempuran)
	var gib_n := sprites.amount(6)
	if not _gib_pool.is_empty():
		var hot_trail := color.s > 0.4 and color.h < 0.17
		for i in gib_n:
			var ang := _vr.randf() * TAU
			var spd := _vr.randf_range(28.0, 78.0)
			var gb: Dictionary = _gib_pool[_gib_i]
			_gib_i = (_gib_i + 1) % _gib_pool.size()
			var bit: MeshInstance3D = gb["node"]
			bit.position = center + Vector3(0, 2, 0)
			bit.rotation = Vector3.ZERO
			bit.visible = true
			gb["vel"] = Vector3(cos(ang) * spd, _vr.randf_range(24.0, 58.0), sin(ang) * spd)
			gb["spin"] = Vector3(_vr.randf_range(-10, 10), _vr.randf_range(-10, 10), _vr.randf_range(-10, 10))
			gb["life"] = _vr.randf_range(0.6, 1.1)
			gb["gravity"] = 115.0
			gb["floor"] = ground_y
			gb["trail"] = (i % 2 == 0) and hot_trail
			gb["trail_t"] = 0.0


func _blast_sprites(center: Vector3, r: float, color: Color, low: bool) -> void:
	var c := center + Vector3(0, minf(4.0, r * 0.2), 0)
	var dusty := color.s < 0.3
	var warm := color.h < 0.17 and color.s > 0.4
	var tint := Color.WHITE if warm else Color(color.r * 1.2, color.g * 1.2, color.b * 1.2)
	var soot := Color(0.05, 0.045, 0.042, 0.82)
	var dust := Color(0.27, 0.235, 0.19, 0.5)
	if dusty:
		soot = Color(color.r * 0.42, color.g * 0.4, color.b * 0.37, 0.7)
		dust = Color(color.r * 0.5, color.g * 0.46, color.b * 0.4, 0.55)
	elif not warm:
		soot = Color(0.05, 0.055, 0.062, 0.62)
	sprites.emit(true, SpriteFx.GLOW, c, Vector3.ZERO, 0.16, r * 3.4, r * 2.6, Color(color.lerp(Color("#ffd9a0"), 0.4), 0.0 if dusty else 0.55), Color(color, 0.0))

	# debu menyapu lantai keluar dari pusat
	if low:
		for i in sprites.amount(8):
			var a := TAU * (float(i) + _vr.randf()) / float(sprites.amount(8))
			var o := Vector3(cos(a), 0.05, sin(a))
			var s := r * _vr.randf_range(0.34, 0.55)
			sprites.emit(false, SpriteFx.SMOKE, Vector3(c.x, center.y - 1.0, c.z) + o * r * 0.45, o * r * _vr.randf_range(2.6, 3.8), _vr.randf_range(0.7, 1.15), s, s * 2.3, dust, Color(dust, 0.0), 0.0, 3.4)
	# kolom jelaga, menyala dari dalam selagi muda
	for i in sprites.amount(8):
		var a := _vr.randf() * TAU
		var o := Vector3(cos(a), _vr.randf_range(0.2, 0.9), sin(a))
		var s := r * _vr.randf_range(0.6, 0.95)
		sprites.emit(false, SpriteFx.SMOKE, c + o * r * 0.32, o * r * 0.8 + Vector3(0, _vr.randf_range(9, 20), 0), _vr.randf_range(1.0, 1.9), s, s * 2.2, soot, Color(soot.lightened(0.12), 0.0), -3.0, 1.6, 1.9 if warm else 1.0, 0.12)
	# bola api bergumpal
	if not dusty:
		for i in sprites.amount(13):
			var a := _vr.randf() * TAU
			var up := _vr.randf_range(0.05, 1.1)
			var o := Vector3(cos(a), up, sin(a))
			var s := r * _vr.randf_range(0.42, 0.86) * (1.15 - 0.3 * up)
			sprites.emit(false, SpriteFx.FLAME, c + o * r * _vr.randf_range(0.05, 0.3), o * r * _vr.randf_range(1.3, 2.9) + Vector3(0, 6, 0), _vr.randf_range(0.38, 0.78), s * 0.7, s * 1.7, tint, tint, -10.0, 4.2)
		for i in sprites.amount(12):
			var a := _vr.randf() * TAU
			var sp := r * _vr.randf_range(0.5, 1.5)
			var ec := Color(2.2, 0.95, 0.25, 1.0) if warm else Color(color * 1.6, 1.0)
			sprites.emit(true, SpriteFx.EMBER, c + Vector3(cos(a), 0.4, sin(a)) * r * 0.4, Vector3(cos(a) * sp, _vr.randf_range(8.0, 30.0), sin(a) * sp), _vr.randf_range(0.8, 1.7), _vr.randf_range(0.5, 1.0), 0.2, ec, Color(ec.r * 0.7, ec.g * 0.25, ec.b * 0.2, 0.0), 6.0, 1.2)
	var sc := Color(2.4, 1.5, 0.6, 1.0) if warm or dusty else Color(color * 1.8, 1.0)
	for i in sprites.amount(6 if dusty else 18):
		var a := _vr.randf() * TAU
		var sp := _vr.randf_range(55.0, 160.0)
		sprites.emit(true, SpriteFx.STREAK, c, Vector3(cos(a) * sp, _vr.randf_range(24.0, 96.0), sin(a) * sp), _vr.randf_range(0.25, 0.65), 1.0, 0.35, sc, Color(sc.r * 0.45, sc.g * 0.15, sc.b * 0.1, 0.0), 130.0, 1.1, 4.2)


func _shock_ring(pos: Vector3, r: float, color: Color, warm: float = 0.5) -> void:
	var ring := _rings[_ring_i]
	_ring_i = (_ring_i + 1) % _rings.size()
	ring.position = pos
	ring.set_meta("t", 0.0)
	ring.set_meta("r", r)
	ring.scale = Vector3.ONE * r * 0.25
	ring.set_instance_shader_parameter("ring_color", color.lerp(Color("#ffc070"), warm))
	ring.set_instance_shader_parameter("progress", 0.0)
	ring.visible = true


func _scorch(pos: Vector3, r: float) -> void:
	var sc: Dictionary = _scorches[_scorch_i]
	_scorch_i = (_scorch_i + 1) % _scorches.size()
	var n: MeshInstance3D = sc["node"]
	n.position = pos
	n.rotation.y = _vr.randf() * TAU
	n.scale = Vector3.ONE * r * 1.9
	n.visible = true
	sc["life"] = 9.0


func spark(pos: Vector3, dir: Vector3, col: Color) -> void:
	for i in sprites.amount(3):
		var v := (-dir * _vr.randf_range(14.0, 40.0)) + Vector3(_vr.randf_range(-26, 26), _vr.randf_range(8, 34), _vr.randf_range(-26, 26))
		sprites.emit(true, SpriteFx.STREAK, pos, v, _vr.randf_range(0.12, 0.26), 0.7, 0.3, Color(col, 1.0), Color(col, 0.0), 90.0, 0.0, 2.6)
	sprites.emit(true, SpriteFx.GLOW, pos, Vector3.ZERO, 0.08, 4.4, 2.0, Color(col, 0.7), Color(col, 0.0))
	sprites.emit(false, SpriteFx.SMOKE, pos, -dir * 5.0 + Vector3(0, 5, 0), 0.38, 1.4, 4.2, Color(0.5, 0.48, 0.44, 0.3), Color(0.4, 0.4, 0.4, 0.0), 0.0, 2.0)


func step(dt: float) -> void:
	sprites.step(dt)
	if _muzzle_light and _muzzle_light.visible:
		_muzzle_light.light_energy -= dt * 42.0
		_muzzle_light.visible = _muzzle_light.light_energy > 0.05

	# Kilat cahaya ledakan, cincin kejut, bekas hangus
	for i in range(explosions.size() - 1, -1, -1):
		var ex: Dictionary = explosions[i]
		ex["t"] = float(ex["t"]) + dt
		var k := clampf(float(ex["t"]) / float(ex["dur"]), 0.0, 1.0)
		var lt: OmniLight3D = ex["light_ref"]
		lt.light_energy = (1.0 - k) * (1.0 - k) * 6.0
		if k >= 1.0:
			lt.visible = false
			explosions.remove_at(i)
	for ring in _rings:
		if ring.visible:
			var rt := float(ring.get_meta("t")) + dt
			ring.set_meta("t", rt)
			var k := clampf(rt / 0.4, 0.0, 1.0)
			ring.scale = Vector3.ONE * float(ring.get_meta("r")) * (0.25 + 0.75 * sin(k * PI * 0.5))
			ring.set_instance_shader_parameter("progress", k)
			ring.visible = k < 1.0
	for sc in _scorches:
		if float(sc["life"]) > 0.0:
			sc["life"] = float(sc["life"]) - dt
			(sc["mat"] as StandardMaterial3D).albedo_color.a = clampf(float(sc["life"]) / 3.0, 0.0, 1.0) * 0.8
			(sc["node"] as Node3D).visible = float(sc["life"]) > 0.0

	# Partikel percikan & gibs (pool pre-alokasi)
	for p in _gib_pool:
		var life: float = float(p["life"])
		if life <= 0.0:
			continue
		life -= dt
		p["life"] = life
		var mi: MeshInstance3D = p["node"]
		if life <= 0.0:
			mi.visible = false
			continue
		var vel: Vector3 = p["vel"]
		vel.y -= float(p["gravity"]) * dt
		mi.position += vel * dt
		mi.rotation += (p["spin"] as Vector3) * dt
		if bool(p["trail"]) and dt > 0.0 and vel.length_squared() > 500.0:
			p["trail_t"] = float(p["trail_t"]) - dt
			sprites.immediate(true, SpriteFx.STREAK, mi.position - vel * 0.018, vel, 1.7, 4.0, Color(2.2, 0.85, 0.2, 0.9))
			sprites.immediate(true, SpriteFx.GLOW, mi.position, Vector3.ZERO, 5.0, 1.0, Color(1.0, 0.45, 0.12, 0.6))
			if float(p["trail_t"]) <= 0.0:
				p["trail_t"] = 0.04
				sprites.emit(false, SpriteFx.SMOKE, mi.position, Vector3(0, 4, 0), 0.6, 2.2, 5.0, Color(0.1, 0.092, 0.085, 0.62), Color(0.14, 0.14, 0.14, 0.0), 0.0, 1.0, 2.0)
		var fl: float = float(p["floor"]) + 0.25
		if mi.position.y < fl:
			mi.position.y = fl
			vel.y *= -0.35
			vel.x *= 0.65
			vel.z *= 0.65
		p["vel"] = vel

	# Selongsong peluru kuningan (pool pre-alokasi)
	for cs in _casing_pool:
		var life: float = float(cs["life"])
		if life <= 0.0:
			continue
		life -= dt
		cs["life"] = life
		var n: MeshInstance3D = cs["node"]
		if life <= 0.0:
			n.visible = false
			continue
		var vel: Vector3 = cs["vel"]
		vel.y -= 150.0 * dt
		n.position += vel * dt
		n.rotation += (cs["spin"] as Vector3) * dt
		var fl: float = float(cs["floor"]) + 0.22
		if n.position.y <= fl:
			n.position.y = fl
			if not bool(cs["bounced"]):
				cs["bounced"] = true
				vel = Vector3(vel.x * 0.45, absf(vel.y) * 0.32, vel.z * 0.45)
				cs["spin"] = (cs["spin"] as Vector3) * 0.3
			else:
				vel = Vector3.ZERO
				cs["spin"] = Vector3.ZERO
		cs["vel"] = vel

	# Genangan coolant/darah di lantai (pool pre-alokasi)
	for dc in _decal_pool:
		var life: float = float(dc["life"])
		if life <= 0.0:
			continue
		life -= dt
		dc["life"] = life
		if life <= 0.0:
			(dc["node"] as Node3D).visible = false
			continue
		if life < 1.5:
			(dc["mat"] as StandardMaterial3D).albedo_color.a = clampf(life / 1.5, 0.0, 1.0) * 0.88

	sprites.flush()


## Semprotan cairan: arah, kecepatan, dan sebaran mengikuti aturan darah/coolant.
func spray(pos: Vector3, vel: Vector3, col: Color) -> void:
	var s := _vr.randf_range(1.4, 2.4)
	var streak := _vr.randf() < 0.55
	sprites.emit(false, SpriteFx.STREAK if streak else SpriteFx.GLOW, pos, vel, 0.59, s * (1.0 if streak else 1.5), s * 0.8, Color(col, 1.0), Color(col.darkened(0.35), 0.4), 62.0, 0.0, 1.8)


## Kepulan melebar di titik mana pun (tanah, asap, percik tumbukan).
func puff(pos: Vector3, col: Color, radius: float) -> void:
	var n := sprites.amount(clampi(int(radius * 0.7), 2, 7))
	var hot := col.r > 0.95 and col.g > 0.7
	for i in n:
		var a := TAU * (float(i) + _vr.randf()) / float(n)
		var o := Vector3(cos(a), 0.12, sin(a))
		var c := Color(col.r, col.g, col.b, 0.5)
		if hot:
			sprites.emit(true, SpriteFx.STREAK, pos, o * radius * 7.0 + Vector3(0, 8, 0), 0.16, 0.7, 0.3, Color(col * 1.6, 1.0), Color(col, 0.0), 60.0, 0.0, 2.4)
		else:
			sprites.emit(false, SpriteFx.SMOKE, pos + o * radius * 0.25, o * radius * 1.9 + Vector3(0, 2.5, 0), 0.5, radius * 0.5, radius * 1.05, c, Color(c, 0.0), 0.0, 2.6)
	if hot:
		sprites.emit(true, SpriteFx.GLOW, pos, Vector3.ZERO, 0.08, radius * 1.5, radius * 0.6, Color(col, 0.7), Color(col, 0.0))
