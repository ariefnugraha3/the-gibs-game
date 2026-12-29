class_name Atmosphere
extends RefCounted

## Pasca-proses & udara: AO, pantulan layar, kabut volumetrik, langit pantulan, dan
## grading warna. Fitur berat hanya hidup di Forward+ dan mengikuti tier + pengatur FPS.

static var _lut_cache: Dictionary = {}

# bayangan (rgb), sorotan (rgb), kontras, saturasi
const GRADES := {
	"indoor": [Color(0.93, 1.02, 1.07), Color(1.05, 1.0, 0.93), 1.14, 1.06],
	"night": [Color(0.92, 1.0, 1.1), Color(1.06, 1.0, 0.9), 1.16, 1.08],
	"outdoor": [Color(0.92, 1.0, 1.1), Color(1.06, 1.0, 0.9), 1.16, 1.08],
	"midnight": [Color(0.9, 0.99, 1.12), Color(1.03, 1.0, 0.95), 1.16, 1.0],
	"flight": [Color(0.94, 1.0, 1.08), Color(1.04, 1.0, 0.94), 1.12, 1.1],
	"sunrise": [Color(0.96, 0.98, 1.06), Color(1.06, 1.0, 0.9), 1.1, 1.08],
}

# kepadatan, tinggi luruh, warna kabut rendah
const MIST := {
	"indoor": [0.0011, 13.0, Color("#b9c6d6")],
	"night": [0.0021, 24.0, Color("#aeb9cf")],
	"outdoor": [0.0021, 24.0, Color("#aeb9cf")],
	"midnight": [0.0022, 24.0, Color("#9fb0cc")],
	"flight": [0.0, 1.0, Color.WHITE],
	"sunrise": [0.0026, 30.0, Color("#e8c6a0")],
}


static func forward_plus() -> bool:
	return RenderingServer.get_current_rendering_method() == "forward_plus"


static func gl_compat() -> bool:
	return RenderingServer.get_current_rendering_method() == "gl_compatibility"


static func make_sky(p: Array) -> Sky:
	var m := ShaderMaterial.new()
	m.shader = load("res://src/world/shaders/night_sky.gdshader")
	var sky := Sky.new()
	sky.sky_material = m
	sky.radiance_size = Sky.RADIANCE_SIZE_64 if gl_compat() else Sky.RADIANCE_SIZE_256
	tint_sky(m, p)
	return sky


static func tint_sky(m: ShaderMaterial, p: Array) -> void:
	m.set_shader_parameter("top", p[0])
	m.set_shader_parameter("horizon", p[1])
	m.set_shader_parameter("ground", p[2])
	m.set_shader_parameter("key_col", p[8])
	m.set_shader_parameter("rim_col", p[10])


static func apply_grade(env: Environment, preset: String) -> void:
	if gl_compat():
		# Lewati pass 3D LUT penuh di WebGL 2 agar tidak memicu FBO HDR + blit tambahan setiap frame.
		env.adjustment_enabled = false
		env.adjustment_color_correction = null
		return
	env.adjustment_enabled = true
	env.adjustment_color_correction = _lut(preset if GRADES.has(preset) else "night")


static func _lut(preset: String) -> ImageTexture3D:
	if _lut_cache.has(preset):
		return _lut_cache[preset]
	var g: Array = GRADES[preset]
	var lo: Color = g[0]; var hi: Color = g[1]
	var con: float = g[2]; var sat: float = g[3]
	# shader mesin menyampel tanpa koreksi setengah texel, jadi indeks i mewakili (i+0.5)/N
	const N := 16
	var slices: Array[Image] = []
	for b in N:
		var bytes := PackedByteArray(); bytes.resize(N * N * 3)
		for gg in N:
			for r in N:
				var c := Vector3(r + 0.5, gg + 0.5, b + 0.5) / float(N)
				var l := c.dot(Vector3(0.2126, 0.7152, 0.0722))
				c = Vector3.ONE * l + (c - Vector3.ONE * l) * sat
				var t := smoothstep(0.05, 0.75, l)
				var tint := Vector3(lerpf(lo.r, hi.r, t), lerpf(lo.g, hi.g, t), lerpf(lo.b, hi.b, t))
				c = c * tint
				for k in 3:
					var x := clampf(c[k], 0.0, 1.0)
					# kurva S lembut berporos di abu gelap; nada tergelap nyaris tak disentuh
					c[k] = clampf(x + (con - 1.0) * 5.0 * (x - 0.34) * x * (1.0 - x), 0.0, 1.0)
				if r == 0: c.x *= 0.4
				if gg == 0: c.y *= 0.4
				if b == 0: c.z *= 0.4
				var o := (gg * N + r) * 3
				bytes[o] = int(c.x * 255.0 + 0.5)
				bytes[o + 1] = int(c.y * 255.0 + 0.5)
				bytes[o + 2] = int(c.z * 255.0 + 0.5)
		slices.append(Image.create_from_data(N, N, false, Image.FORMAT_RGB8, bytes))
	var t3 := ImageTexture3D.new()
	t3.create(Image.FORMAT_RGB8, N, N, N, false, slices)
	_lut_cache[preset] = t3
	return t3


static func apply_quality(env: Environment, mist: FogVolume, preset: String) -> void:
	var fp := forward_plus()
	env.glow_enabled = bool(SceneRouter.quality("bloom"))
	env.ssao_enabled = fp and bool(SceneRouter.quality("ssao"))
	env.ssao_radius = 5.5
	env.ssao_intensity = 2.6
	env.ssao_power = 1.5
	env.ssao_detail = 0.35
	env.ssao_light_affect = 0.18
	env.ssil_enabled = fp and bool(SceneRouter.quality("ssil"))
	env.ssil_radius = 16.0
	env.ssil_intensity = 1.0
	var steps := int(SceneRouter.quality("ssr"))
	env.ssr_enabled = fp and steps > 0
	env.ssr_max_steps = maxi(8, steps)
	env.ssr_fade_in = 0.1
	env.ssr_fade_out = 1.4
	env.ssr_depth_tolerance = 1.6

	var froxel := int(SceneRouter.quality("vol"))
	var ms: Array = MIST.get(preset, MIST["night"])
	var vol := fp and froxel > 0 and float(ms[0]) > 0.0
	env.volumetric_fog_enabled = vol
	env.volumetric_fog_density = 0.0
	env.volumetric_fog_length = 400.0
	env.volumetric_fog_detail_spread = 0.75
	env.volumetric_fog_anisotropy = 0.35
	env.volumetric_fog_ambient_inject = 0.35
	env.volumetric_fog_gi_inject = 0.0
	env.volumetric_fog_sky_affect = 0.0
	env.volumetric_fog_temporal_reprojection_enabled = true
	if mist:
		mist.visible = vol
		var fm := mist.material as ShaderMaterial
		fm.set_shader_parameter("density", ms[0])
		fm.set_shader_parameter("falloff", ms[1])
		fm.set_shader_parameter("mist_col", ms[2])


## Pengaturan global yang tidak melekat pada Environment.
static func apply_global_quality() -> void:
	if not forward_plus():
		return
	var hi := SceneRouter.quality_tier <= 1
	var rs := RenderingServer
	# pudar bawaan 50..300 unit; kamera game ini berjarak 150 lebih dari lantai
	rs.environment_set_ssao_quality(rs.ENV_SSAO_QUALITY_MEDIUM if hi else rs.ENV_SSAO_QUALITY_LOW, SceneRouter.quality_tier > 0, 0.5, 2, 700.0, 1200.0)
	rs.environment_set_ssil_quality(rs.ENV_SSIL_QUALITY_MEDIUM, true, 0.5, 4, 700.0, 1200.0)
	rs.environment_set_ssr_half_size(SceneRouter.quality_tier > 0)
	var f := maxi(32, int(SceneRouter.quality("vol")))
	rs.environment_set_volumetric_fog_volume_size(f, f)
	rs.environment_set_volumetric_fog_filter_active(true)


static func make_mist() -> FogVolume:
	if not forward_plus():
		return null
	var v := FogVolume.new()
	v.name = "MistLayer"
	v.shape = RenderingServer.FOG_VOLUME_SHAPE_WORLD
	var m := ShaderMaterial.new()
	m.shader = load("res://src/world/shaders/mist.gdshader")
	var n := FastNoiseLite.new()
	n.seed = 812
	n.frequency = 0.035
	n.fractal_octaves = 3
	var t := NoiseTexture3D.new()
	t.width = 32; t.height = 32; t.depth = 32
	t.seamless = true
	t.noise = n
	m.set_shader_parameter("noise", t)
	v.material = m
	return v


# kecepatan, ayunan, ukuran, garis, warna, energi, kedip, lembut, jumlah
const WEATHER := {
	"rain": [Vector3(-26, -150, 14), 0.0, Vector2(0.16, 9.0), 1.0, Color(0.72, 0.8, 0.95, 0.2), 1.0, 0.0, 0.0, 1100],
	"embers": [Vector3(7, 9, 4), 5.0, Vector2(0.42, 0.42), 0.0, Color(1.0, 0.45, 0.14, 0.95), 3.4, 1.0, 1.0, 110],
	"ash": [Vector3(6, -5, 3), 6.0, Vector2(0.55, 0.55), 0.0, Color(0.62, 0.6, 0.58, 0.55), 0.6, 0.0, 1.0, 150],
	"motes": [Vector3(2.0, -0.6, 1.2), 4.0, Vector2(0.42, 0.42), 0.0, Color(1.0, 0.9, 0.74, 0.32), 1.0, 0.2, 1.0, 170],
}


## Partikel udara yang mengikuti kamera. Murni visual, RNG lokal.
static func add_weather(parent: Node3D, kinds: Array) -> void:
	Pal.asphalt_mat().set_shader_parameter("rain", 1.0 if "rain" in kinds else 0.0)
	for kind: String in kinds:
		var w: Array = WEATHER[kind]
		var n := int(float(w[8]) * float(SceneRouter.quality("fx")))
		if gl_compat():
			n = mini(n, 320)
		if n < 8:
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		var q := QuadMesh.new(); q.size = Vector2.ONE
		mm.mesh = q
		mm.instance_count = n
		var rng := RandomNumberGenerator.new(); rng.seed = 3301 + kind.hash() % 997
		for i in n:
			mm.set_instance_transform(i, Transform3D.IDENTITY)
			mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
		var m := ShaderMaterial.new()
		m.shader = load("res://src/world/shaders/weather.gdshader")
		m.set_shader_parameter("velocity", w[0])
		m.set_shader_parameter("box", Vector3(290, 96 if kind == "rain" else 58, 290))
		m.set_shader_parameter("sway", w[1])
		m.set_shader_parameter("size", w[2])
		m.set_shader_parameter("streak", w[3])
		m.set_shader_parameter("col", w[4])
		m.set_shader_parameter("glow", w[5])
		m.set_shader_parameter("flicker", w[6])
		m.set_shader_parameter("soft", w[7])
		var mi := MultiMeshInstance3D.new()
		mi.name = "Weather_%s" % kind
		mi.multimesh = mm
		mi.material_override = m
		mi.custom_aabb = AABB(Vector3.ONE * -1e5, Vector3.ONE * 2e5)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(mi)
