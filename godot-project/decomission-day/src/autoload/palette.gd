extends Node

## Palet visual tunggal "GIBS 2045" & Generator Tekstur Prosedural (Porting dari
## src/world/palette.js, src/utils/textures.js, interior.js, facades.js, survival/world.js).

const INK := Color("#23262b")
const GUNMETAL := Color("#3a4046")
const STEEL := Color("#7c848c")
const PANEL := Color("#b8b2a6")
const CONCRETE := Color("#8a8378")
const RUBBER := Color("#161618")
const WOOD := Color("#6b4a29")
const LEAF := Color("#3e6b2a")
const PARK_GRASS := Color("#2c5f22")
const ASPHALT := Color("#26262a")

const TECH := Color("#2fb8a6")
const TECH_DIM := Color("#0f3b36")
const SCREEN_BG := Color("#0d2320")

const AMBER := Color("#ffb03b")
const AMBER_DIM := Color("#8a5a14")
const HAZARD := Color("#b3402e")
const HAZARD_DIM := Color("#5c2017")
const WHITE := Color("#d8d2c4")

const EYE_RED := Color("#ff2020")
const EXIT_GREEN := Color("#2eff6a")
const BULLET_GOLD := Color("#ffe27a")
const PLASMA_BLUE := Color("#55b8ff")
const COOLANT_GREEN := Color("#39d96b")
const BLOOD_RED := Color("#b81d1d")

const EMISSIVE_MAX := 0.9

const CLASS_LOOK := {
	"C": {"armor": Color("#5d371d"), "glow": Color("#ca6421")},
	"B": {"armor": Color("#4d545b"), "glow": Color("#a6bbc9")},
	"A": {"armor": Color("#796620"), "glow": Color("#e3b81c")},
	"boss": {"armor": Color("#3a2f42"), "glow": Color("#cc253d")},
}

const CITY_PALETTE := [
	Color("#26262b"), Color("#2e2a26"), Color("#202428"), Color("#35302a"), Color("#1c1d22")
]

var _mat_cache: Dictionary = {}
var _tex_cache: Dictionary = {}
var _font_regular: Font = null
var _font_black: Font = null
var _font_thin: Font = null
var _font_mono: Font = null


func _ready() -> void:
	_load_fonts()


func _load_fonts() -> void:
	_font_regular = _safe_font("res://assets/fonts/gasalt/Gasalt-Regular.ttf")
	_font_black = _safe_font("res://assets/fonts/gasalt/Gasalt-Black.ttf")
	_font_thin = _safe_font("res://assets/fonts/gasalt/Gasalt-Thin.ttf")
	_font_mono = _safe_font("res://assets/fonts/CourierPrime-Regular.ttf")
	# Build web tidak punya font sistem; karakter yang tidak ada di Gasalt diambil dari sini.
	for p in [[_font_thin, "Thin"], [_font_regular, "Regular"], [_font_black, "Black"], [_font_mono, "Regular"]]:
		var sym := _safe_font("res://assets/fonts/symbols/GibsSymbols-%s.ttf" % p[1])
		# Font ini tidak berisi huruf A-Z, jadi tanpa ini Godot mendahulukan Courier.
		if sym is FontFile:
			sym.set_script_support_override("Latn", true)
		var extra: Array[Font] = [sym]
		if p[0] != _font_mono:
			extra.append(_font_mono)
		p[0].fallbacks = extra


func _safe_font(path: String) -> Font:
	if ResourceLoader.exists(path):
		var res := load(path)
		if res is Font:
			return res
	return ThemeDB.fallback_font


func font_regular() -> Font:
	return _font_regular if _font_regular else ThemeDB.fallback_font


func font_black() -> Font:
	return _font_black if _font_black else font_regular()


func font_thin() -> Font:
	return _font_thin if _font_thin else font_regular()


func font_mono() -> Font:
	return _font_mono if _font_mono else font_regular()


func mat(
	albedo: Color,
	emissive: Color = Color(0, 0, 0, 0),
	emissive_energy: float = 0.0,
	roughness: float = 0.78,
	metallic: float = 0.08,
	transparent: bool = false,
	alpha: float = 1.0,
	unshaded: bool = false
) -> Material:
	if not transparent and not unshaded and emissive_energy <= 0.0:
		if albedo.is_equal_approx(PARK_GRASS):
			return park_grass_mat()
		if albedo.is_equal_approx(ASPHALT):
			return asphalt_mat()

	var key := "%s|%s|%.2f|%.2f|%.2f|%s|%.2f|%s" % [
		albedo.to_html(true),
		emissive.to_html(false),
		emissive_energy,
		roughness,
		metallic,
		str(transparent),
		alpha,
		str(unshaded),
	]
	if _mat_cache.has(key):
		return _mat_cache[key]

	var m := unique_mat(albedo, emissive, emissive_energy, roughness, metallic, transparent, alpha, unshaded)
	_mat_cache[key] = m
	return m


func unique_mat(
	albedo: Color,
	emissive: Color = Color(0, 0, 0, 0),
	emissive_energy: float = 0.0,
	roughness: float = 0.78,
	metallic: float = 0.08,
	transparent: bool = false,
	alpha: float = 1.0,
	unshaded: bool = false
) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var col := albedo
	if transparent:
		col.a = alpha
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = col
	m.roughness = roughness
	m.metallic = metallic
	if unshaded:
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	else:
		m.vertex_color_use_as_albedo = true
	if emissive_energy > 0.0:
		m.emission_enabled = true
		m.emission = emissive
		m.emission_energy_multiplier = emissive_energy
	return m


# ============================================================================
# TEKSTUR PROSEDURAL (dibangun sekali saat dipakai, ber-mipmap)
# ============================================================================

const SHADER_DIR := "res://src/world/shaders/"

var _shader_cache: Dictionary = {}
var _shader_src: Dictionary = {}
var _low_spec := false


func shader(id: String) -> Shader:
	if not _shader_cache.has(id):
		var edge := id.ends_with("_edge")
		var slide := id.ends_with("_slide")
		var dim := id.ends_with("_dim")
		var src := (load(SHADER_DIR + id.trim_suffix("_edge").trim_suffix("_slide").trim_suffix("_dim") + ".gdshader") as Shader).code
		if edge:
			src = src.replace("shader_type spatial;", "shader_type spatial;\n#define EDGE_CUT")
		if dim:
			src = src.replace("shader_type spatial;", "shader_type spatial;\n#define DIM")
		if slide:
			src = src.replace("shader_type spatial;", "shader_type spatial;\n#define SLIDE")
		_shader_src[id] = src
		var sh := Shader.new()
		sh.code = _variant(src)
		_shader_cache[id] = sh
	return _shader_cache[id]


func _variant(src: String) -> String:
	return src.replace("shader_type spatial;", "shader_type spatial;\n#define LOW_SPEC") if _low_spec else src


## Tier rendah memakai varian shader hemat (tanpa normal map, spekular, dan sampel kedua).
func set_low_spec(on: bool) -> void:
	if on == _low_spec:
		return
	_low_spec = on
	for id in _shader_cache:
		(_shader_cache[id] as Shader).code = _variant(_shader_src[id])


func canvas_mat(id: String) -> ShaderMaterial:
	return _shader_mat(id, {})


func _shader_mat(id: String, params: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader(id)
	for k in params:
		m.set_shader_parameter(k, params[k])
	return m


func _tex(img: Image, is_normal: bool = false) -> ImageTexture:
	img.generate_mipmaps(is_normal)
	return ImageTexture.create_from_image(img)


func _noise_img(p_seed: int, freq: float, octaves: int, sz: int, cellular: bool = false) -> Image:
	var n := FastNoiseLite.new()
	n.seed = p_seed
	n.noise_type = FastNoiseLite.TYPE_CELLULAR if cellular else FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	n.frequency = freq
	n.fractal_type = FastNoiseLite.FRACTAL_FBM if octaves > 1 else FastNoiseLite.FRACTAL_NONE
	n.fractal_octaves = octaves
	var img := n.get_seamless_image(sz, sz)
	img.convert(Image.FORMAT_L8)
	return img


func _bytes_tex(bytes: PackedByteArray, w: int, h: int) -> ImageTexture:
	return _tex(Image.create_from_data(w, h, false, Image.FORMAT_RGBA8, bytes))


func _fill_rect_blend(img: Image, x0: int, y0: int, rw: int, rh: int, col: Color, alpha: float = 1.0) -> void:
	var r := Rect2i(x0, y0, rw, rh).intersection(Rect2i(0, 0, img.get_width(), img.get_height()))
	if r.size.x <= 0 or r.size.y <= 0:
		return
	if alpha >= 0.999:
		img.fill_rect(r, col)
		return
	if alpha <= 0.0:
		return
	# alpha tujuan dipertahankan karena dipakai sebagai topeng emisi
	for y in range(r.position.y, r.end.y):
		for x in range(r.position.x, r.end.x):
			var d := img.get_pixel(x, y)
			img.set_pixel(x, y, Color(d.lerp(col, alpha), d.a))


func _speckle_img(img: Image, rng: RandomNumberGenerator, colors: Array, count: int, s_min: int, s_max: int, alpha_min: float = 0.22, alpha_max: float = 0.65) -> void:
	var w := img.get_width()
	var h := img.get_height()
	for _i in count:
		var c: Color = colors[rng.randi() % colors.size()]
		var a := rng.randf_range(alpha_min, alpha_max)
		var sw := rng.randi_range(s_min, s_max)
		var sh := rng.randi_range(s_min, s_max)
		var x0 := rng.randi_range(0, w - 1)
		var y0 := rng.randi_range(0, h - 1)
		for dy in sh:
			for dx in sw:
				var xx := (x0 + dx) % w
				var yy := (y0 + dy) % h
				var d := img.get_pixel(xx, yy)
				img.set_pixel(xx, yy, Color(d.lerp(c, a), d.a))


func _is_web() -> bool:
	return OS.get_name() == "Web"


func _flat_normal() -> ImageTexture:
	if not _tex_cache.has("_flat_nrm"):
		var img := Image.create(4, 4, false, Image.FORMAT_RGBA8)
		img.fill(Color(0.5, 0.5, 1.0, 1.0))
		_tex_cache["_flat_nrm"] = ImageTexture.create_from_image(img)
	return _tex_cache["_flat_nrm"]


func _normal_tex(key: String, p_seed: int, freq: float, octaves: int, strength: float, sz: int = 128) -> ImageTexture:
	if _low_spec and _is_web():
		return _flat_normal()
	if _tex_cache.has(key):
		return _tex_cache[key]
	var actual_sz := mini(sz, 64) if _is_web() else sz
	var img := _noise_img(p_seed, freq, octaves, actual_sz)
	img.convert(Image.FORMAT_RGBA8)
	img.bump_map_to_normal_map(strength)
	var t := _tex(img, true)
	_tex_cache[key] = t
	return t


## Derau makro tiga kanal: R gumpalan besar, G bercak sedang, B genangan/retak.
func macro_tex() -> ImageTexture:
	if _tex_cache.has("macro"):
		return _tex_cache["macro"]
	var sz := 128 if _is_web() else 256
	var fmul := 2.0 if _is_web() else 1.0
	var a := _noise_img(11, 0.012 * fmul, 3 if _is_web() else 4, sz).get_data()
	var b := _noise_img(29, 0.03 * fmul, 2 if _is_web() else 3, sz).get_data()
	var c := _noise_img(47, 0.018 * fmul, 3 if _is_web() else 4, sz).get_data()
	var out := PackedByteArray(); out.resize(sz * sz * 4)
	for i in sz * sz:
		var o := i * 4
		out[o] = a[i]
		out[o + 1] = b[i]
		out[o + 2] = c[i]
		out[o + 3] = 255
	var t := _bytes_tex(out, sz, sz)
	_tex_cache["macro"] = t
	return t


func _ground_mat(key: String, params: Dictionary) -> ShaderMaterial:
	if _mat_cache.has(key):
		return _mat_cache[key]
	params["tex_macro"] = macro_tex()
	var m := _shader_mat("ground", params)
	_mat_cache[key] = m
	return m


func _cell_img(p_seed: int, freq: float, warp: float, sz: int) -> PackedByteArray:
	var n := FastNoiseLite.new()
	n.seed = p_seed
	n.noise_type = FastNoiseLite.TYPE_CELLULAR
	n.frequency = freq
	n.fractal_type = FastNoiseLite.FRACTAL_NONE
	n.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	n.domain_warp_enabled = warp > 0.0
	n.domain_warp_amplitude = warp
	n.domain_warp_frequency = 0.03
	var img := n.get_seamless_image(sz, sz, false, false, 0.12, false)
	img.convert(Image.FORMAT_L8)
	return img.get_data()


## Aspal: agregat halus, jaringan retak seluler yang hanya muncul di sebagian area,
## tambalan bertepi tegas dengan garis ter.
func _asphalt_tex() -> ImageTexture:
	if _tex_cache.has("asphalt"):
		return _tex_cache["asphalt"]
	var web := _is_web()
	var sz := 128 if web else 256
	var fmul := 2.0 if web else 1.0
	var g := _noise_img(4045, 0.9 * fmul, 1, sz).get_data()
	var s := _noise_img(4046, 0.04 * fmul, 2 if web else 3, sz).get_data()
	var cr := _cell_img(4048, 0.024 * fmul, 6.5 if web else 13.0, sz)
	var cr2 := _cell_img(4049, 0.07 * fmul, 3.5 if web else 7.0, sz)
	var out := PackedByteArray(); out.resize(sz * sz * 4)
	for i in sz * sz:
		var v := 74.0 + (g[i] - 128) * 0.15 + (s[i] - 128) * 0.1
		if s[i] > 150 and cr[i] < 4:
			v *= 0.55 + cr[i] * 0.08
		if s[i] > 172 and cr2[i] < 6:
			v *= 0.62 + cr2[i] * 0.05
		var o := i * 4
		out[o] = clampi(int(v), 0, 255)
		out[o + 1] = clampi(int(v + 3.0), 0, 255)
		out[o + 2] = clampi(int(v + 6.0), 0, 255)
		out[o + 3] = 0
	var img := Image.create_from_data(sz, sz, false, Image.FORMAT_RGBA8, out)
	var rng := RandomNumberGenerator.new(); rng.seed = 4045
	_speckle_img(img, rng, [Color("#6b6c72"), Color("#5f6064"), Color("#26272b")], 220 if web else 700, 1, 1, 0.3, 0.7)
	var sc := 0.5 if web else 1.0
	for _i in 2:
		var r := Rect2i(rng.randi_range(int(10 * sc), int(165 * sc)), rng.randi_range(int(10 * sc), int(190 * sc)), rng.randi_range(int(40 * sc), int(75 * sc)), rng.randi_range(int(23 * sc), int(45 * sc)))
		_fill_rect_blend(img, r.position.x, r.position.y, r.size.x, r.size.y, Color("#2f3035"), 0.4)
		for e in [Rect2i(r.position.x, r.position.y, r.size.x, 1), Rect2i(r.position.x, r.end.y - 1, r.size.x, 1), Rect2i(r.position.x, r.position.y, 1, r.size.y), Rect2i(r.end.x - 1, r.position.y, 1, r.size.y)]:
			_fill_rect_blend(img, e.position.x, e.position.y, e.size.x, e.size.y, Color("#17181b"), 0.7)
	var t := _tex(img)
	_tex_cache["asphalt"] = t
	return t


func _grass_tex() -> ImageTexture:
	if _tex_cache.has("grass"):
		return _tex_cache["grass"]
	var web := _is_web()
	var sz := 128 if web else 256
	var n := _noise_img(3045, 0.09 if web else 0.045, 2 if web else 3, sz).get_data()
	var out := PackedByteArray(); out.resize(sz * sz * 4)
	for i in sz * sz:
		var k := (n[i] - 128) * 0.2
		var o := i * 4
		out[o] = clampi(int(62 + k), 0, 255)
		out[o + 1] = clampi(int(92 + k * 1.3), 0, 255)
		out[o + 2] = clampi(int(42 + k * 0.6), 0, 255)
		out[o + 3] = 0
	var img := Image.create_from_data(sz, sz, false, Image.FORMAT_RGBA8, out)
	var rng := RandomNumberGenerator.new(); rng.seed = 3045
	var blades := [Color("#2b4a1d"), Color("#587a37"), Color("#34551f"), Color("#6d8a42"), Color("#486b2c"), Color("#7f8f4c")]
	for _i in (650 if web else 2600):
		var c: Color = blades[rng.randi() % blades.size()]
		var x := rng.randf_range(0, sz)
		var y := rng.randf_range(0, sz)
		var dx := rng.randf_range(-0.55, 0.55)
		var ln := rng.randi_range(2, 4) if web else rng.randi_range(3, 7)
		for s in ln:
			var xx := posmod(int(x + dx * s), sz)
			var yy := posmod(int(y) - s, sz)
			img.set_pixel(xx, yy, img.get_pixel(xx, yy).lerp(c, 0.35 + 0.4 * float(s) / float(ln)))
	var t := _tex(img)
	_tex_cache["grass"] = t
	return t


func _plain_img(base: Color, contrast: float, p_seed: int, freq: float = 0.12) -> Image:
	var sz := 64 if _is_web() else 128
	var fmul := 2.0 if _is_web() else 1.0
	var a := _noise_img(p_seed, freq * fmul, 2 if _is_web() else 3, sz).get_data()
	var b := _noise_img(p_seed + 1, 0.4 * fmul, 1, sz).get_data()
	var out := PackedByteArray(); out.resize(sz * sz * 4)
	for i in sz * sz:
		var k := 1.0 + ((a[i] - 128) * 0.7 + (b[i] - 128) * 0.3) / 128.0 * contrast
		var o := i * 4
		out[o] = clampi(int(base.r8 * k), 0, 255)
		out[o + 1] = clampi(int(base.g8 * k), 0, 255)
		out[o + 2] = clampi(int(base.b8 * k), 0, 255)
		out[o + 3] = 0
	return Image.create_from_data(sz, sz, false, Image.FORMAT_RGBA8, out)


## Lantai fasilitas indoor: panel abu hangat 2x2 per sel, nat gelap bertepi bevel,
## dan garis teal tipis di batas sel.
func _floor_tex() -> ImageTexture:
	if _tex_cache.has("floor"):
		return _tex_cache["floor"]
	var web := _is_web()
	var sz := 128 if web else 256
	var half := sz / 2
	var img := _plain_img(Color("#8d877b"), 0.16, 1045)
	var full := Image.create(sz, sz, false, Image.FORMAT_RGBA8)
	for q in [Vector2i(0, 0), Vector2i(half, 0), Vector2i(0, half), Vector2i(half, half)]:
		full.blit_rect(img, Rect2i(0, 0, half, half), q)
	var shades := [0.0, 0.10, 0.06, 0.03]
	var b1 := 1 if web else 2
	for i in 4:
		var ox := (i % 2) * half
		var oy := (i / 2) * half
		_fill_rect_blend(full, ox, oy, half, half, Color(0.24, 0.23, 0.22, 0.0), shades[i])
		_fill_rect_blend(full, ox, oy, half, b1, Color("#3a3833"), 0.9)
		_fill_rect_blend(full, ox, oy, b1, half, Color("#3a3833"), 0.9)
		_fill_rect_blend(full, ox + b1, oy + b1, half - b1 - 1, b1, Color("#b9b2a3"), 0.4)
		_fill_rect_blend(full, ox + b1, oy + b1, b1, half - b1 - 1, Color("#b9b2a3"), 0.4)
		_fill_rect_blend(full, ox, oy + half - b1, half, b1, Color("#4d4a43"), 0.5)
		_fill_rect_blend(full, ox + half - b1, oy, b1, half, Color("#4d4a43"), 0.5)
		var inset := 5 if web else 9
		var far := 7 if web else 13
		var bs := 2 if web else 4
		for bp in [Vector2i(inset, inset), Vector2i(half - far, inset), Vector2i(inset, half - far), Vector2i(half - far, half - far)]:
			_fill_rect_blend(full, ox + bp.x, oy + bp.y, bs, bs, Color("#45423b"), 0.7)
			_fill_rect_blend(full, ox + bp.x, oy + bp.y, maxi(1, bs - 1), 1, Color("#c9c2b3"), 0.5)
	var rng := RandomNumberGenerator.new(); rng.seed = 1045
	for _i in (12 if web else 22):
		var y := rng.randi_range(2, sz - 3)
		var x := rng.randi_range(2, sz - (20 if web else 40))
		_fill_rect_blend(full, x, y, rng.randi_range(4, 17) if web else rng.randi_range(8, 34), 1, Color("#5b574e"), 0.5)
	# garis teal: alpha dipakai shader sebagai topeng emisi
	var line := Color(TECH.r * 0.55, TECH.g * 0.55, TECH.b * 0.55, 1.0)
	full.fill_rect(Rect2i(0, 0, sz, b1), line)
	full.fill_rect(Rect2i(0, 0, b1, sz), line)
	var t := _tex(full)
	_tex_cache["floor"] = t
	return t


func interior_floor_mat(tile_world_size: float = 14.0) -> ShaderMaterial:
	return _ground_mat("interior_floor_%.1f" % tile_world_size, _floor_params(tile_world_size))


## Lantai baja gelap ruang bawah tanah (Stage 11 Ch3)
func bunker_floor_mat() -> ShaderMaterial:
	var p := _floor_params(20.0)
	p["tint_a"] = Color("#8f98a4")
	p["tint_b"] = Color("#666e7a")
	p["macro_strength"] = 0.55
	p["rough"] = 0.55
	return _ground_mat("bunker_floor", p)


func build_interior_floor_instance(tile_world_size: float, ao: Texture2D, ao_rect: Vector4) -> ShaderMaterial:
	var p := _floor_params(tile_world_size)
	p["tex_macro"] = macro_tex()
	p["tex_ao"] = ao
	p["ao_rect"] = ao_rect
	p["ao_strength"] = 0.85
	return _shader_mat("ground", p)


func _floor_params(tile: float) -> Dictionary:
	return {
		"tex_albedo": _floor_tex(),
		"tex_normal": _normal_tex("floor_nrm", 1046, 0.1, 2, 1.2),
		"uv_scale": 1.0 / maxf(1.0, tile),
		"macro_scale": 0.0052,
		"tint_a": Color("#ffffff"),
		"tint_b": Color("#dddbd8"),
		"macro_strength": 0.16,
		"normal_strength": 0.16,
		"rough": 0.5,
		"polish": 0.85,
		"cell_variation": 0.09,
		"emis_color": TECH,
		"emis_energy": 0.3,
	}


## Atlas dinding indoor 4 varian: polos, kisi ventilasi, kotak panel, pipa.
## Alpha = topeng strip aksen yang menyala.
func _wall_tex() -> ImageTexture:
	if _tex_cache.has("wall"):
		return _tex_cache["wall"]
	var vw := 64
	var h := 128
	var img := Image.create(vw * 4, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(Color("#7d776c"), 0.0))
	var rng := RandomNumberGenerator.new(); rng.seed = 2045
	_speckle_img(img, rng, [Color(Color("#878174"), 0.0), Color(Color("#726c61"), 0.0), Color(Color("#8d8779"), 0.0)], 900, 1, 3, 0.2, 0.5)
	for v in 4:
		var x := v * vw
		# lis atas, strip aksen, dan lambrisering bawah
		_fill_rect_blend(img, x, 0, vw, 7, Color(Color("#a9a294"), 0.0), 0.8)
		_fill_rect_blend(img, x, 7, vw, 2, Color(Color("#2b2925"), 0.0), 0.9)
		_fill_rect_blend(img, x, 15, vw, 7, Color(Color("#24282a"), 0.0), 1.0)
		img.fill_rect(Rect2i(x, 17, vw, 3), Color(1, 1, 1, 1))
		_fill_rect_blend(img, x, 78, vw, 38, Color(Color("#4b4d50"), 0.0), 0.82)
		_fill_rect_blend(img, x, 76, vw, 2, Color(Color("#b0a998"), 0.0), 0.7)
		_fill_rect_blend(img, x, 78, vw, 1, Color(Color("#26262a"), 0.0), 0.8)
		_fill_rect_blend(img, x, 116, vw, 12, Color(Color("#1d1e21"), 0.0), 0.92)
		# sambungan panel
		for sx in [0, 32]:
			_fill_rect_blend(img, x + sx, 22, 2, 94, Color(Color("#38352f"), 0.0), 0.72)
			_fill_rect_blend(img, x + sx + 2, 22, 1, 94, Color(Color("#b5ae9f"), 0.0), 0.32)
		for by in [27, 71, 83, 110]:
			for bx in [5, 27, 37, 59]:
				_fill_rect_blend(img, x + bx, by, 2, 2, Color(Color("#3b3934"), 0.0), 0.65)
	# varian 1: kisi ventilasi
	_fill_rect_blend(img, vw + 10, 34, 44, 28, Color(Color("#2a2c2f"), 0.0), 0.95)
	for i in 6:
		_fill_rect_blend(img, vw + 12, 36 + i * 4, 40, 2, Color(Color("#6e6f70"), 0.0), 0.8)
	# varian 2: kotak panel listrik + lampu
	_fill_rect_blend(img, vw * 2 + 16, 38, 32, 32, Color(Color("#53575a"), 0.0), 1.0)
	_fill_rect_blend(img, vw * 2 + 16, 38, 32, 2, Color(Color("#8d9092"), 0.0), 0.9)
	_fill_rect_blend(img, vw * 2 + 16, 69, 32, 2, Color(Color("#1f2123"), 0.0), 0.9)
	_fill_rect_blend(img, vw * 2 + 20, 60, 24, 5, Color(Color("#b08a2c"), 0.0), 0.75)
	img.fill_rect(Rect2i(vw * 2 + 21, 44, 5, 3), Color(1, 1, 1, 1))
	# varian 3: pipa vertikal
	for px in [12, 22]:
		_fill_rect_blend(img, vw * 3 + px, 22, 7, 94, Color(Color("#5b5e61"), 0.0), 1.0)
		_fill_rect_blend(img, vw * 3 + px + 1, 22, 2, 94, Color(Color("#a5a8aa"), 0.0), 0.6)
		_fill_rect_blend(img, vw * 3 + px + 6, 22, 1, 94, Color(Color("#212325"), 0.0), 0.9)
		for cy in [40, 88]:
			_fill_rect_blend(img, vw * 3 + px - 1, cy, 9, 4, Color(Color("#3a3d40"), 0.0), 1.0)
	var t := _tex(img)
	_tex_cache["wall"] = t
	return t


func build_wall_mats(accent_col: Color, fade_tex: Texture2D) -> Array[ShaderMaterial]:
	var out: Array[ShaderMaterial] = []
	# aksen redup (TECH_DIM dkk.) tetap harus terbaca sebagai lampu tipis
	var glow_col := accent_col
	if glow_col.v < 0.6:
		glow_col = Color.from_hsv(glow_col.h, glow_col.s * 0.92, 0.6)
	for id in ["wall", "wall_ghost"]:
		out.append(_shader_mat(id, {
			"tex_wall": _wall_tex(),
			"tex_fade": fade_tex,
			"accent": glow_col,
			"accent_energy": EMISSIVE_MAX,
		}))
	return out


## Rumput Taman Monas & Hutan
func park_grass_mat() -> ShaderMaterial:
	return _ground_mat("park_grass_mat", grass_params())


func grass_params() -> Dictionary:
	return {
		"tex_albedo": _grass_tex(),
		"tex_normal": _normal_tex("grass_nrm", 3046, 0.09, 3, 3.0),
		"uv_scale": 0.0215,
		"macro_scale": 0.0027,
		"tint_a": Color("#8f9a7c"),
		"tint_b": Color("#e2cf9c"),
		"macro_strength": 0.75,
		"normal_strength": 0.5,
		"rough": 0.96,
	}


## Aspal jalan raya: abu netral, retak, tambalan, dan genangan basah
func asphalt_mat() -> ShaderMaterial:
	return _ground_mat("asphalt_mat", asphalt_params())


func asphalt_params() -> Dictionary:
	return {
		"tex_albedo": _asphalt_tex(),
		"tex_normal": _normal_tex("asphalt_nrm", 4047, 0.3, 2, 2.0, 256),
		"uv_scale": 0.0132,
		"macro_scale": 0.0036,
		"tint_a": Color("#ffffff"),
		"tint_b": Color("#d9dade"),
		"macro_strength": 0.22,
		"normal_strength": 0.3,
		"rough": 0.8,
		"wetness": 1.0,
		"damp": 0.5,
	}


## Material tanah unik (mis. jalan yang bergulir) dengan parameter ditimpa.
func ground_instance(params: Dictionary, overrides: Dictionary = {}) -> ShaderMaterial:
	var p := params.duplicate()
	p.merge(overrides, true)
	p["tex_macro"] = macro_tex()
	return _shader_mat("ground", p)


func pavement_mat() -> ShaderMaterial:
	if _mat_cache.has("pavement_mat"):
		return _mat_cache["pavement_mat"]
	if not _tex_cache.has("pavement"):
		var base := _plain_img(Color("#77736b"), 0.16, 7100)
		base.resize(256, 256, Image.INTERPOLATE_BILINEAR)
		var prng := RandomNumberGenerator.new(); prng.seed = 7101
		for r in 8:
			for c in 4:
				var bx := c * 64 + (32 if r % 2 == 1 else 0)
				var sh := prng.randf_range(0.0, 0.2)
				for ox in [bx, bx - 256]:
					_fill_rect_blend(base, ox, r * 32, 64, 32, Color("#3f3d39") if prng.randf() < 0.6 else Color("#98938a"), sh)
					_fill_rect_blend(base, ox, r * 32, 1, 32, Color("#34322e"), 0.75)
					_fill_rect_blend(base, ox + 1, r * 32 + 1, 1, 30, Color("#a8a297"), 0.25)
			_fill_rect_blend(base, 0, r * 32, 256, 1, Color("#34322e"), 0.75)
			_fill_rect_blend(base, 0, r * 32 + 1, 256, 1, Color("#a8a297"), 0.25)
		_tex_cache["pavement"] = _tex(base)
	return _ground_mat("pavement_mat", {
		"tex_albedo": _tex_cache["pavement"],
		"tex_normal": _normal_tex("conc_nrm", 7046, 0.12, 3, 2.0),
		"uv_scale": 0.021,
		"macro_scale": 0.004,
		"damp": 0.4,
		"tint_a": Color("#ffffff"),
		"tint_b": Color("#cfc7ba"),
		"macro_strength": 0.5,
		"normal_strength": 0.25,
		"rough": 0.8,
		"wetness": 0.8,
	})


func _dirt_tex() -> ImageTexture:
	if not _tex_cache.has("dirt"):
		_tex_cache["dirt"] = _tex(_plain_img(Color("#5f4f3c"), 0.34, 6300, 0.07))
	return _tex_cache["dirt"]


## Jalan tanah dengan tepi tak beraturan. rect = (pusat x, pusat z, setengah x, setengah z)
func dirt_path_mat(rect: Vector4) -> ShaderMaterial:
	if not _mat_cache.has("dirt_path"):
		var m := dirt_mat().duplicate() as ShaderMaterial
		m.shader = shader("ground_edge")
		m.set_shader_parameter("edge_rect", rect)
		_mat_cache["dirt_path"] = m
	return _mat_cache["dirt_path"]


func dirt_mat() -> ShaderMaterial:
	return _ground_mat("dirt_mat", {
		"tex_albedo": _dirt_tex(),
		"tex_normal": _normal_tex("dirt_nrm", 6301, 0.07, 4, 4.0),
		"uv_scale": 0.017,
		"macro_scale": 0.0044,
		"tint_a": Color("#ffffff"),
		"tint_b": Color("#b8ab98"),
		"macro_strength": 0.7,
		"normal_strength": 0.7,
		"rough": 0.95,
		"wetness": 0.8,
	})


func concrete_fence_mat() -> ShaderMaterial:
	if _mat_cache.has("concrete_fence_mat"):
		return _mat_cache["concrete_fence_mat"]
	if not _tex_cache.has("fence"):
		var img := _plain_img(Color("#8a867d"), 0.22, 7045)
		var fsz := img.get_width()
		var rng := RandomNumberGenerator.new(); rng.seed = 7045
		for _i in (8 if _is_web() else 12):
			var sx := rng.randi_range(2, fsz - 3)
			var slen := rng.randi_range(fsz / 6, fsz / 2)
			for y in slen:
				img.set_pixel(sx, fsz - 1 - y, img.get_pixel(sx, fsz - 1 - y).lerp(Color("#2d2a26"), (1.0 - float(y) / float(slen)) * 0.35))
		for px in [0, fsz / 2]:
			_fill_rect_blend(img, px, 0, 2, fsz, Color("#32302c"), 0.6)
		_tex_cache["fence"] = _tex(img)
	return _ground_mat("concrete_fence_mat", {
		"tex_albedo": _tex_cache["fence"],
		"tex_normal": _normal_tex("conc_nrm", 7046, 0.12, 3, 2.0),
		"uv_scale": 0.03,
		"macro_strength": 0.4,
		"normal_strength": 0.3,
		"rough": 0.86,
		"side_shade": 1.0,
	})


func water_mat(params: Dictionary = {}) -> ShaderMaterial:
	var p := {
		"tex_macro": macro_tex(),
		"tex_normal": _normal_tex("water_nrm", 8045, 0.05, 3, 4.0),
	}
	p.merge(params, true)
	return _shader_mat("water", p)


## Air Kolam & Air Mancur Beriak
func water_ripple_mat() -> ShaderMaterial:
	if not _mat_cache.has("water_ripple_mat"):
		_mat_cache["water_ripple_mat"] = water_mat({"scale": 0.03, "foam": 0.3, "deep": Color("#17415a"), "shallow": Color("#3f8299")})
	return _mat_cache["water_ripple_mat"]


## Pelataran Radial Emas Monas: cincin konsentris + 36 jari-jari
func monas_plaza_mat() -> ShaderMaterial:
	if not _mat_cache.has("monas_plaza_mat"):
		_mat_cache["monas_plaza_mat"] = _shader_mat("plaza", {"tex_macro": macro_tex()})
	return _mat_cache["monas_plaza_mat"]


## Atlas 2x2 gerombol daun (warna abu, dikali warna simpul)
func leaf_mat() -> ShaderMaterial:
	if not _mat_cache.has("leaf"):
		var rng := RandomNumberGenerator.new(); rng.seed = 6101
		var web := _is_web()
		var h := 48 if web else 96
		var sc := 0.5 if web else 1.0
		var img := Image.create(h * 2, h * 2, false, Image.FORMAT_RGBA8)
		img.fill(Color(0.62, 0.66, 0.55, 0.0))
		var box_r := 7 if web else 12
		for q in 4:
			var o := Vector2((q % 2) * h, (q / 2) * h) + Vector2(h, h) * 0.5
			for k in (28 if web else 46):
				var a := rng.randf() * TAU
				var d := sqrt(rng.randf()) * 33.0 * sc
				var c := o + Vector2(cos(a), sin(a)) * d
				var la := a + rng.randf_range(-0.9, 0.9)
				var ax := Vector2(cos(la), sin(la))
				var ln := rng.randf_range(7.0, 11.5) * sc
				var wd := ln * rng.randf_range(0.34, 0.46)
				var tone := rng.randf_range(0.5, 1.0)
				for y in range(-box_r, box_r + 1):
					for x in range(-box_r, box_r + 1):
						var p := Vector2(x, y)
						var u := p.dot(ax) / ln
						var v := absf(p.dot(ax.orthogonal())) / wd
						if absf(u) < 1.0 and v < 1.0 - u * u:
							var px := Vector2i(c + p)
							if Rect2i((q % 2) * h + 1, (q / 2) * h + 1, h - 2, h - 2).has_point(px):
								var g := tone * (0.82 + 0.18 * u) * (0.78 if v < 0.12 else 1.0)
								img.set_pixelv(px, Color(g * 0.97, g, g * 0.86, 1.0))
		_mat_cache["leaf"] = _shader_mat("foliage", {"tex_leaf": _tex(img), "sway": 0.42})
	return _mat_cache["leaf"]


func grass_blade_mat() -> ShaderMaterial:
	if not _mat_cache.has("grass_blade"):
		var rng := RandomNumberGenerator.new(); rng.seed = 6202
		var web := _is_web()
		var w := 64 if web else 128
		var h := 32 if web else 64
		var sc := 0.5 if web else 1.0
		var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
		img.fill(Color(0.7, 0.72, 0.6, 0.0))
		var steps := 45 if web else 90
		for k in (24 if web else 40):
			var x0 := rng.randf_range(8.0 if web else 16.0, w - (8.0 if web else 16.0))
			var bend := rng.randf_range(-20.0 * sc, 20.0 * sc) + (x0 - w * 0.5) * 0.24
			var ht := rng.randf_range(26.0 * sc, 60.0 * sc)
			var wd := rng.randf_range(1.3, 2.3) * sc
			var tone := rng.randf_range(0.6, 1.0)
			for s in steps:
				var t := float(s) / float(steps - 1)
				var cx := x0 + bend * t * t
				var hw := wd * (1.0 - t) + 0.45 * sc
				for x in range(int(cx - hw), int(cx + hw) + 1):
					if x > 0 and x < w - 1:
						img.set_pixel(x, h - 1 - int(ht * t), Color(tone, tone, tone * 0.8, 1.0))
		_mat_cache["grass_blade"] = _shader_mat("foliage", {"tex_leaf": _tex(img), "sway": 0.3})
	return _mat_cache["grass_blade"]


## Marmer Berurat Obelisk Monas
func monas_marble_mat() -> StandardMaterial3D:
	if _mat_cache.has("monas_marble_mat"):
		return _mat_cache["monas_marble_mat"]

	var w := 64
	var h := 128
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color("#cfc9bd"))
	var rng := RandomNumberGenerator.new(); rng.seed = 6045
	for _i in 36:
		var vx := rng.randf_range(0, w - 1)
		var vc := Color("#9e988c").lerp(Color("#dfd9ce"), rng.randf())
		for y in h:
			vx = wrapf(vx + rng.randf_range(-0.6, 0.6), 0.0, float(w))
			var ix := int(vx) % w
			img.set_pixel(ix, y, img.get_pixel(ix, y).lerp(vc, 0.42))
	for y in [0, 32, 64, 96]:
		_fill_rect_blend(img, 0, y, w, 1, Color("#7d776b"), 0.7)

	var m := StandardMaterial3D.new()
	m.albedo_texture = _tex(img)
	m.normal_enabled = true
	m.normal_texture = _normal_tex("conc_nrm", 7046, 0.12, 3, 2.0)
	m.normal_scale = 0.3
	m.roughness = 0.5
	m.metallic = 0.0
	_mat_cache["monas_marble_mat"] = m
	return m


func city_building_mat() -> ShaderMaterial:
	if not _mat_cache.has("city_building_mat"):
		_mat_cache["city_building_mat"] = _shader_mat("building", {"tex_macro": macro_tex(), "glow": 1.0})
	return _mat_cache["city_building_mat"]


## Material bersama hasil MeshBaker: 0 = padat, 1 = karakter (rim), 2 = menyala
func baked_mat(id: int) -> ShaderMaterial:
	var key := "baked_%d" % id
	if not _mat_cache.has(key):
		_mat_cache[key] = _shader_mat("glow", {}) if id == 2 else _shader_mat("prop", {
			"tex_macro": macro_tex(),
			"rim_energy": 0.5 if id == 1 else 0.0,
			"grime": 0.24 if id == 1 else 0.36,
			"grime_scale": 0.05 if id == 1 else 0.022,
		})
	return _mat_cache[key]


## Material bersama karakter dengan variasi warna halus tanpa instance uniform (aman untuk WebGL 2).
func baked_char_mat(tint: Color) -> ShaderMaterial:
	if tint.is_equal_approx(Color.WHITE):
		return baked_mat(1)
	var key := "baked_1_%s" % tint.to_html(false)
	if not _mat_cache.has(key):
		var m := baked_mat(1).duplicate() as ShaderMaterial
		m.set_shader_parameter("tint", tint)
		_mat_cache[key] = m
	return _mat_cache[key]


## Daun yang memudar bertitik saat menutupi pemain
func leaf_ghost() -> ShaderMaterial:
	if not _mat_cache.has("leaf_ghost"):
		_mat_cache["leaf_ghost"] = _shader_mat("foliage_dim", {"tex_leaf": leaf_mat().get_shader_parameter("tex_leaf"), "sway": 0.42})
	return _mat_cache["leaf_ghost"]


## Gedung yang memudar bertitik saat menutupi pemain
func wall_ghost() -> ShaderMaterial:
	if not _mat_cache.has("wall_ghost"):
		_mat_cache["wall_ghost"] = _shader_mat("building_dim", {"tex_macro": macro_tex(), "glow": 1.0})
	return _mat_cache["wall_ghost"]


## Petak lahan dilihat dari udara: rows = alur tanam, flood = genangan
func land_mat(tint: Color, rows: float, flood: float) -> ShaderMaterial:
	var key := "land_%s_%.2f_%.2f" % [tint.to_html(false), rows, flood]
	if not _mat_cache.has(key):
		_mat_cache[key] = _shader_mat("crop", {"tint": tint, "rows": rows, "flood": flood, "tex_macro": macro_tex()})
	return _mat_cache[key]


## Versi tembus pandang bahan hasil lebur, untuk penghalang pandangan yang memudar
func ghost_mat(id: String) -> ShaderMaterial:
	if not _mat_cache.has(id):
		_mat_cache[id] = _shader_mat(id, {})
	return _mat_cache[id]


## Noda oli/tambalan gelap di lantai arena (quad datar)
func stain_mat() -> StandardMaterial3D:
	if not _mat_cache.has("stain"):
		var m := cloud_mat().duplicate() as StandardMaterial3D
		m.albedo_color = Color(0.03, 0.028, 0.026, 0.5)
		_mat_cache["stain"] = m
	return _mat_cache["stain"]


func paddy_mat() -> ShaderMaterial:
	if not _mat_cache.has("paddy"):
		_mat_cache["paddy"] = _shader_mat("paddy", {"tex_macro": macro_tex()})
	return _mat_cache["paddy"]


## Batuan gelap di luar ruang bawah tanah
func rock_mat() -> ShaderMaterial:
	var p := asphalt_params()
	p["tint_a"] = Color("#4a4640")
	p["tint_b"] = Color("#7a6e60")
	p["uv_scale"] = 0.009
	p["macro_strength"] = 1.3
	p["normal_strength"] = 2.2
	p["wetness"] = 0.35
	return _ground_mat("rock_mat", p)


func road_paint_mat(yellow: bool = false) -> ShaderMaterial:
	var key := "paint_%s" % yellow
	if not _mat_cache.has(key):
		_mat_cache[key] = _shader_mat("paint", {"tex_macro": macro_tex(), "paint": Color("#c79a3c") if yellow else Color("#aeb0ac")})
	return _mat_cache[key]


## Kolam cahaya lampu jalan di aspal (quad aditif)
func light_pool_mat() -> StandardMaterial3D:
	if _mat_cache.has("light_pool"):
		return _mat_cache["light_pool"]
	var sz := 64
	var out := PackedByteArray(); out.resize(sz * sz * 4)
	for y in sz:
		for x in sz:
			var d := clampf(1.0 - Vector2(x - 31.5, y - 31.5).length() / 31.5, 0.0, 1.0)
			var o := (y * sz + x) * 4
			out[o] = 255; out[o + 1] = 255; out[o + 2] = 255
			out[o + 3] = int(d * d * 255.0)
	var m := StandardMaterial3D.new()
	m.albedo_texture = _bytes_tex(out, sz, sz)
	m.albedo_color = Color(1.0, 0.68, 0.36, 0.3 if not SceneRouter.quality("lamps") else 0.07)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_mat_cache["light_pool"] = m
	return m


## Awan tipis stage terbang: gumpalan lembut dari atlas efek
func cloud_mat() -> StandardMaterial3D:
	if not _mat_cache.has("cloud"):
		var sz := 64 if _is_web() else 128
		var half := float(sz - 1) * 0.5
		var n := _noise_img(515, 0.05 if _is_web() else 0.025, 3 if _is_web() else 4, sz).get_data()
		var out := PackedByteArray(); out.resize(sz * sz * 4)
		for y in sz:
			for x in sz:
				var d := Vector2(x - half, y - half).length() / half
				var a := smoothstep(0.95, 0.1, d + (n[y * sz + x] / 255.0 - 0.5) * 1.1)
				var o := (y * sz + x) * 4
				out[o] = 255; out[o + 1] = 255; out[o + 2] = 255
				out[o + 3] = int(a * 255.0) if d < 0.97 else 0
		var m := StandardMaterial3D.new()
		m.albedo_texture = _bytes_tex(out, sz, sz)
		m.albedo_color = Color(0.8, 0.83, 0.88, 0.26)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		_mat_cache["cloud"] = m
	return _mat_cache["cloud"]


func contact_mat(strength: float = 0.62, softness: float = 0.55) -> ShaderMaterial:
	var key := "contact_%.2f_%.2f" % [strength, softness]
	if not _mat_cache.has(key):
		_mat_cache[key] = _shader_mat("contact", {"strength": strength, "softness": softness})
	return _mat_cache[key]


## Atlas sprite efek 2x2: 0 pijar radial, 1 asap, 2 lidah api, 3 goresan
## Atlas efek 4x2: cahaya, asap A, api A, garis / kilat moncong, asap B, api B, bara.
## r = derau (bentuk erosi dan suhu), a = siluet.
func fx_atlas() -> ImageTexture:
	if _tex_cache.has("fx_atlas"):
		return _tex_cache["fx_atlas"]
	var web := _is_web()
	var cell := 32 if web else 64
	var w := cell * 4
	var fmul := 2.0 if web else 1.0
	var n1 := _noise_img(606, 0.039 * fmul, 3 if web else 4, w).get_data()
	var n2 := _noise_img(911, 0.0675 * fmul, 2 if web else 3, w, true).get_data()
	var out := PackedByteArray(); out.resize(w * cell * 2 * 4)
	for y in cell * 2:
		for x in w:
			var f := (x / cell) + (y / cell) * 4
			var u := (float(x % cell) + 0.5) / cell * 2.0 - 1.0
			var v := (float(y % cell) + 0.5) / cell * 2.0 - 1.0
			var r := sqrt(u * u + v * v)
			var a := 0.0
			var l := 1.0
			if f == 0:
				a = pow(maxf(1.0 - r, 0.0), 2.0)
			elif f == 3:
				a = pow(maxf(1.0 - absf(u) / 0.34, 0.0), 1.4) * smoothstep(1.0, 0.55, absf(v))
			elif f == 4:
				# kilat moncong: kerucut maju (+v) bergerigi dan dua semburan samping
				v = -v
				var t := (v + 0.85) / 1.75
				var wd := 0.34 * pow(maxf(t, 0.0), 0.5) * maxf(1.0 - t, 0.0) * 2.4 * (0.8 + 0.4 * n1[y * w + x] / 255.0)
				var cone := smoothstep(1.0, 0.0, absf(u) / maxf(wd, 0.001)) if t > 0.0 and t < 1.0 else 0.0
				var side := smoothstep(0.16, 0.0, absf(v + 0.52 - absf(u) * 0.5)) * smoothstep(0.62, 0.05, absf(u)) * 0.8
				a = clampf(cone + side * 0.8, 0.0, 1.0)
			elif f == 7:
				a = smoothstep(0.5, 0.1, r) + 0.25 * pow(maxf(1.0 - r, 0.0), 2.0)
			elif r < 0.98:
				var nv := n1[y * w + x] / 255.0
				var cv := 1.0 - n2[y * w + x] / 255.0
				if f == 1 or f == 5:
					a = smoothstep(0.98, 0.42, r + (nv - 0.5) * 0.6)
					l = nv * 0.62 + cv * 0.38
				else:
					a = smoothstep(0.96, 0.4, r + (cv - 0.5) * 0.5)
					l = nv * 0.45 + cv * 0.55
				l = clampf((l - 0.25) * 1.7, 0.0, 1.0)
			var o := (y * w + x) * 4
			var b := int(l * 255.0)
			out[o] = b; out[o + 1] = b; out[o + 2] = b
			out[o + 3] = int(clampf(a, 0.0, 1.0) * 255.0)
	var t := _bytes_tex(out, w, cell * 2)
	_tex_cache["fx_atlas"] = t
	return t


## Material sinar/perisai energi. mode 0 = sinar listrik sepanjang z, 1 = perisai heksagon.
func energy_mat(col: Color, energy: float, mode: float, half_size: Vector3) -> ShaderMaterial:
	return _shader_mat("energy", {"col": col, "energy": energy, "mode": mode, "half_size": half_size})


## Pola plasma seluler untuk inti energi bos (dikali warna albedo unshaded)
func plasma_tex() -> Texture2D:
	if not _tex_cache.has("plasma"):
		var a := _noise_img(7301, 0.045, 3, 128, true)
		var b := _noise_img(7302, 0.03, 2, 128)
		for y in 128:
			for x in 128:
				var k := clampf(1.25 - a.get_pixel(x, y).r * 1.5 + (b.get_pixel(x, y).r - 0.5) * 0.7, 0.0, 1.0)
				k = k * k
				a.set_pixel(x, y, Color(0.42 + k * 0.58, 0.16 + k * 0.84, 0.1 + k * 0.7))
		_tex_cache["plasma"] = _tex(a)
	return _tex_cache["plasma"]


## Antarmuka layar terminal (abu, dikali warna aksen): bilah judul, baris log, grafik batang.
func screen_tex(variant: int = 0) -> Texture2D:
	var key := "screen_%d" % (variant % 3)
	if not _tex_cache.has(key):
		var rng := RandomNumberGenerator.new(); rng.seed = 8801 + variant % 3
		var img := Image.create(128, 80, false, Image.FORMAT_RGBA8)
		img.fill(Color(0.07, 0.07, 0.07))
		img.fill_rect(Rect2i(3, 3, 122, 7), Color(0.55, 0.55, 0.55))
		img.fill_rect(Rect2i(5, 5, 30, 3), Color(0.1, 0.1, 0.1))
		for r in 11:
			var x := 5
			while x < 66:
				var w := rng.randi_range(3, 13)
				img.fill_rect(Rect2i(x, 15 + r * 5, mini(w, 68 - x), 2), Color.WHITE * rng.randf_range(0.35, 0.95))
				x += w + 3
				if rng.randf() < 0.18:
					break
		img.fill_rect(Rect2i(73, 14, 51, 32), Color(0.13, 0.13, 0.13))
		for b in 11:
			var h := rng.randi_range(4, 28)
			img.fill_rect(Rect2i(76 + b * 4, 45 - h, 3, h), Color.WHITE * rng.randf_range(0.5, 1.0))
		var py := 62
		for x in range(73, 124):
			var ny := clampi(py + rng.randi_range(-4, 4), 52, 74)
			img.fill_rect(Rect2i(x, mini(py, ny), 1, absi(ny - py) + 2), Color.WHITE * 0.9)
			py = ny
		for y in range(0, 80, 3):
			for x in 128:
				img.set_pixel(x, y, img.get_pixel(x, y) * 0.72)
		_tex_cache[key] = _tex(img)
	return _tex_cache[key]


func screen_mat(col: Color, energy: float = 1.5, variant: int = 0) -> StandardMaterial3D:
	var key := "scrmat_%s_%.2f_%d" % [col.to_html(), energy, variant % 3]
	if not _mat_cache.has(key):
		var m := unique_mat(Color(col.r * energy, col.g * energy, col.b * energy), Color.BLACK, 0.0, 0.3, 0.0, false, 1.0, true)
		m.albedo_texture = screen_tex(variant)
		_mat_cache[key] = m
	return _mat_cache[key]
