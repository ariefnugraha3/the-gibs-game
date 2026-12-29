class_name ProceduralBuilder
extends RefCounted

## Pabrik geometri primitif 3D low-poly prosedural & preset cahaya GIBS 2045.
## Menggunakan cache Mesh agar instance berbagi draw-state secara efisien di PC & Mobile.

static var _box_cache: Dictionary = {}
static var _cyl_cache: Dictionary = {}
static var _sph_cache: Dictionary = {}
static var _plane_cache: Dictionary = {}
static var _bevel_cache: Dictionary = {}


static func _get_box(size: Vector3) -> BoxMesh:
	var key := "%.2f|%.2f|%.2f" % [size.x, size.y, size.z]
	if _box_cache.has(key):
		return _box_cache[key]
	var m := BoxMesh.new()
	m.size = size
	_box_cache[key] = m
	return m


## Kotak bertepi miring (24 titik, setara BoxMesh) agar siku menangkap cahaya,
## dengan gradasi gelap ke bawah di warna titik.
static func _get_bevel_box(size: Vector3) -> ArrayMesh:
	var key := "%.2f|%.2f|%.2f" % [size.x, size.y, size.z]
	if _bevel_cache.has(key):
		return _bevel_cache[key]
	var h := size * 0.5
	var b := clampf(minf(size.x, minf(size.y, size.z)) * 0.16, 0.03, 0.75)
	var low := 0.58 if size.y > 2.0 else 0.8
	var verts := PackedVector3Array(); verts.resize(24)
	var norms := PackedVector3Array(); norms.resize(24)
	var cols := PackedColorArray(); cols.resize(24)
	# indeks titik = sumbu*8 + bit tanda x,y,z
	for a in 3:
		for bits in 8:
			var sg := Vector3(1.0 if bits & 1 else -1.0, 1.0 if bits & 2 else -1.0, 1.0 if bits & 4 else -1.0)
			var p := Vector3(sg.x * (h.x - b), sg.y * (h.y - b), sg.z * (h.z - b))
			p[a] = sg[a] * h[a]
			var n := Vector3.ZERO
			n[a] = sg[a]
			var i := a * 8 + bits
			verts[i] = p
			norms[i] = n
			var k := 1.0 if sg.y > 0.0 else low
			cols[i] = Color(k, k, k, 1.0)
	var idx := PackedInt32Array()
	for a in 3:
		var bu := 1 << ((a + 1) % 3)
		var bv := 1 << ((a + 2) % 3)
		for s in [0, 1 << a]:
			_quad(idx, verts, a * 8 + s, a * 8 + s + bu, a * 8 + s + bu + bv, a * 8 + s + bv)
		# 4 tepi sejajar sumbu a menghubungkan muka u dan v
		var u := (a + 1) % 3
		var v := (a + 2) % 3
		for su in [0, bu]:
			for sv in [0, bv]:
				var e: int = su + sv
				_quad(idx, verts, u * 8 + e, u * 8 + e + (1 << a), v * 8 + e + (1 << a), v * 8 + e)
	for bits in 8:
		_tri(idx, verts, bits, 8 + bits, 16 + bits)
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	_bevel_cache[key] = m
	return m


static func _quad(idx: PackedInt32Array, verts: PackedVector3Array, a: int, b: int, c: int, d: int) -> void:
	_tri(idx, verts, a, b, c)
	_tri(idx, verts, a, c, d)


static func _tri(idx: PackedInt32Array, verts: PackedVector3Array, a: int, b: int, c: int) -> void:
	var out := verts[a] + verts[b] + verts[c]
	if (verts[b] - verts[a]).cross(verts[c] - verts[a]).dot(out) > 0.0:
		idx.append_array([a, c, b])
	else:
		idx.append_array([a, b, c])


static func _get_cyl(r_top: float, r_bot: float, h: float, radial: int = 10) -> CylinderMesh:
	var key := "%.2f|%.2f|%.2f|%d" % [r_top, r_bot, h, radial]
	if _cyl_cache.has(key):
		return _cyl_cache[key]
	var m := CylinderMesh.new()
	m.top_radius = r_top
	m.bottom_radius = r_bot
	m.height = h
	m.radial_segments = radial
	m.rings = 1
	_cyl_cache[key] = m
	return m


static func _get_sph(r: float, radial: int = 10, rings: int = 6) -> SphereMesh:
	var key := "%.2f|%d|%d" % [r, radial, rings]
	if _sph_cache.has(key):
		return _sph_cache[key]
	var m := SphereMesh.new()
	m.radius = r
	m.height = r * 2.0
	m.radial_segments = radial
	m.rings = rings
	_sph_cache[key] = m
	return m


static func _get_plane(size: Vector2) -> PlaneMesh:
	var key := "%.2f|%.2f" % [size.x, size.y]
	if _plane_cache.has(key):
		return _plane_cache[key]
	var m := PlaneMesh.new()
	m.size = size
	_plane_cache[key] = m
	return m


static func add_box(
	parent: Node3D,
	size: Vector3,
	mat: Material,
	pos: Vector3 = Vector3.ZERO,
	rot_deg: Vector3 = Vector3.ZERO,
	cast_shadow: bool = true
) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var textured := mat is ShaderMaterial or (mat is StandardMaterial3D and (mat as StandardMaterial3D).albedo_texture != null)
	if Atmosphere.gl_compat() or textured or minf(size.x, minf(size.y, size.z)) < 0.35:
		mi.mesh = _get_box(size)
	else:
		mi.mesh = _get_bevel_box(size)
	mi.material_override = mat
	mi.position = pos
	if rot_deg != Vector3.ZERO:
		mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func add_cyl(
	parent: Node3D,
	r_top: float,
	r_bot: float,
	h: float,
	mat: Material,
	pos: Vector3 = Vector3.ZERO,
	rot_deg: Vector3 = Vector3.ZERO,
	radial: int = 10,
	cast_shadow: bool = true
) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _get_cyl(r_top, r_bot, h, radial)
	mi.material_override = mat
	mi.position = pos
	if rot_deg != Vector3.ZERO:
		mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func add_sphere(
	parent: Node3D,
	r: float,
	mat: Material,
	pos: Vector3 = Vector3.ZERO,
	scale_v: Vector3 = Vector3.ONE,
	radial: int = 10,
	rings: int = 6,
	cast_shadow: bool = true
) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _get_sph(r, radial, rings)
	mi.material_override = mat
	mi.position = pos
	mi.scale = scale_v
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


static func add_plane(
	parent: Node3D,
	size: Vector2,
	mat: Material,
	pos: Vector3 = Vector3.ZERO,
	rot_deg: Vector3 = Vector3.ZERO
) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = _get_plane(size)
	mi.material_override = mat
	mi.position = pos
	if rot_deg != Vector3.ZERO:
		mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi


## Bayangan kontak lembut (quad murah) supaya prop & karakter menapak di tanah.
static func add_contact(parent: Node3D, sx: float, sz: float, strength: float = 0.62, softness: float = 0.55, pos: Vector3 = Vector3.ZERO) -> MeshInstance3D:
	return add_plane(parent, Vector2(sx, sz), Pal.contact_mat(strength, softness), pos + Vector3(0, 0.1, 0))


static func setup_lighting(parent: Node3D, preset: String = "outdoor", weather: Array = ["motes"]) -> Dictionary:
	for ch_name in ["WorldEnv", "SunLight", "RimLight", "MistLayer", "Weather_rain", "Weather_embers", "Weather_ash", "Weather_motes"]:
		var old := parent.get_node_or_null(ch_name)
		if old:
			parent.remove_child(old)
			old.queue_free()
	var rig := create_lighting_rig(parent)
	apply_light_preset(rig, preset)
	Atmosphere.add_weather(parent, weather)
	return rig


static func create_lighting_rig(parent: Node3D) -> Dictionary:
	var is_compat := Atmosphere.gl_compat()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = Atmosphere.make_sky(LIGHT_PRESETS["night"])
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.35
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC if is_compat else Environment.TONE_MAPPER_AGX
	env.tonemap_agx_contrast = 1.35
	env.glow_enabled = not is_compat
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.glow_intensity = 0.7
	env.glow_strength = 1.05
	env.glow_bloom = 0.02
	env.glow_hdr_threshold = 0.95
	env.glow_hdr_scale = 2.0
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_DEPTH
	env.fog_sky_affect = 0.0 # kabut di langit ikut mematikan radiansi pantulan

	var world_env := WorldEnvironment.new()
	world_env.name = "WorldEnv"
	world_env.environment = env
	parent.add_child(world_env)

	# cahaya utama dari barat laut (-220, 260, -280)
	var sun := DirectionalLight3D.new()
	sun.name = "SunLight"
	sun.rotation_degrees = Vector3(-46.0, -141.8, 0.0)
	sun.shadow_enabled = bool(SceneRouter.quality("shadows"))
	sun.directional_shadow_max_distance = 175.0 if is_compat else SHADOW_DISTANCE
	sun.directional_shadow_fade_start = 0.86
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.shadow_bias = 0.22
	sun.shadow_normal_bias = 3.0
	sun.shadow_blur = 0.6 if is_compat else 1.4
	sun.light_volumetric_fog_energy = 0.8
	sun.light_specular = 0.07
	parent.add_child(sun)

	# rim dingin (300, 200, 350) pemisah siluet robot dari tanah
	var rim := DirectionalLight3D.new()
	rim.name = "RimLight"
	rim.rotation_degrees = Vector3(-23.4, 38.6, 0.0)
	rim.shadow_enabled = false
	rim.light_specular = 0.6
	rim.light_volumetric_fog_energy = 0.0
	parent.add_child(rim)

	var mist := Atmosphere.make_mist()
	if mist:
		parent.add_child(mist)

	var rig := {"world_env": world_env, "env": env, "sun": sun, "rim": rim, "mist": mist, "preset": "night"}
	var refresh := func(tier: int) -> void: apply_quality_to_rig(rig, tier)
	SceneRouter.world_quality_changed.connect(refresh)
	world_env.tree_exiting.connect(func() -> void:
		if SceneRouter.world_quality_changed.is_connected(refresh):
			SceneRouter.world_quality_changed.disconnect(refresh)
	)
	return rig


static func apply_quality_to_rig(rig: Dictionary, _tier: int) -> void:
	var env: Environment = rig.get("env")
	var sun: DirectionalLight3D = rig.get("sun")
	var preset := str(rig.get("preset", "night"))
	if env:
		Atmosphere.apply_quality(env, rig.get("mist"), preset)
	if sun and is_instance_valid(sun):
		# Stage 10 (flight) kameranya setinggi 900 unit (di luar jangkauan bayangan), jadi lewati shadow pass.
		sun.shadow_enabled = bool(SceneRouter.quality("shadows")) and preset != "flight"


## Kamera default berjarak ~153 dari fokus; tepi atas layar ~290.
const SHADOW_DISTANCE := 330.0


# sky_top, sky_horizon, ground, ambient, amb_energy, fog, fog_begin, fog_end, sun, sun_energy, rim, rim_energy, exposure
const LIGHT_PRESETS := {
	"indoor": [Color("#141a26"), Color("#48505c"), Color("#0a0d12"), Color("#aeb8c8"), 0.4, Color("#0d1119"), 190.0, 620.0, Color("#c4d0ea"), 0.55, Color("#e0a47c"), 0.3, 1.15],
	"night": [Color("#0c1322"), Color("#7a4c34"), Color("#0a0c12"), Color("#a3b0cc"), 0.5, Color("#161821"), 200.0, 700.0, Color("#bccbf0"), 1.05, Color("#e8a878"), 0.42, 1.15],
	"flight": [Color("#14202f"), Color("#4a3a34"), Color("#0c1119"), Color("#b7c6e0"), 0.62, Color("#1b2633"), 330.0, 1500.0, Color("#ffd0a0"), 1.3, Color("#7f93c4"), 0.4, 1.1],
	"midnight": [Color("#070b14"), Color("#263044"), Color("#06080c"), Color("#a9b4cc"), 0.34, Color("#0b0f17"), 180.0, 640.0, Color("#a9bae0"), 0.7, Color("#5f709c"), 0.3, 1.12],
	"sunrise": [Color("#2a3552"), Color("#e08a50"), Color("#3a2a24"), Color("#ffdcc0"), 0.7, Color("#7c5743"), 220.0, 1300.0, Color("#ffbe80"), 1.7, Color("#88a8d8"), 0.45, 1.1],
	"outdoor": [Color("#0c1322"), Color("#7e4e36"), Color("#0a0c12"), Color("#a6b2cc"), 0.52, Color("#191a22"), 210.0, 760.0, Color("#bccbf0"), 1.1, Color("#e8a878"), 0.42, 1.15],
}


static func apply_light_preset(rig: Dictionary, preset: String) -> void:
	var env: Environment = rig.get("env")
	var sun: DirectionalLight3D = rig.get("sun")
	var rim: DirectionalLight3D = rig.get("rim")
	if not env or not sun or not rim:
		return
	var p: Array = LIGHT_PRESETS.get(preset, LIGHT_PRESETS["outdoor"])
	rig["preset"] = preset
	if env.sky:
		Atmosphere.tint_sky(env.sky.sky_material, p)
	env.ambient_light_color = p[3]
	env.ambient_light_energy = p[4]
	env.fog_light_color = p[5]
	env.fog_depth_begin = p[6]
	env.fog_depth_end = p[7]
	sun.light_color = p[8]
	sun.light_energy = p[9]
	rim.light_color = p[10]
	rim.light_energy = p[11]
	env.tonemap_exposure = p[12]
	Atmosphere.apply_grade(env, preset)
	apply_quality_to_rig(rig, SceneRouter.quality_tier)
