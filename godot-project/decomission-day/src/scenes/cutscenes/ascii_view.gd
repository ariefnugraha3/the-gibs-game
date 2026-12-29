extends Control

## Layar ASCII: adegan 3D kecil dirender ke viewport, tiap sel dicocokkan dengan
## bentuk huruf Courier Prime, lalu hurufnya digambar dari atlas seukuran piksel layar.

const GLYPHS := " .,'`\"^:;-_~=+*!|/\\()[]{}<>?ilctvxzsoeaunrjfTLJYVICXZSOUQ0NDHKARGBM%&#$@8W7"
## Hanya untuk label, tidak ikut dipilih sebagai arsiran.
const LABEL_GLYPHS := "EFP12345689"
const LABEL_MAX := 28
## Sebaran tinta tiap huruf dalam petak 2x4; hasil tools/bake_ascii_shapes.gd.
const SHAPES := "AAAAAAAAAAAAAAAANjYICAAAAAA9JlsEHR0xMQAAAABRJAAHAAAAADo6YmIAAAAACwt7ewkJAAAAADk4NjYICAAAOTg4L1UHAAA3NyIiAAUAAAAAAAB6egAAY0IJLgUAAABWVl9fAAAAAGVlPz8AAAwMkpEtLQAAICA+PTAwBwcjIjw7PDsqKgBNCn11EV4ATQB9ChJ1AF4RQXsDegAsPkMVAXwAej4nWjl3AHcAcjM5WgB4AHg0cg9ccBl8FiVfXA8ZcBd8XyUAAF9fYGgAAAAAX19oYAAAUUY+fUAZCQQjJlo4XIMeIlsbMUdkex8hAACAkaVfDAwWALpLfGAEEQAAmZF7egYGAACilqmzHiAAAICfqo0fHwAAjXG5yxEPAAB8e6OiCwsAAIeL0aQLDwAAZnvS6RMRAABxfZXHDxUAAKx8oJ8fHwAAl3apKSEVAElDcgB4XGwYdq1NnTUeG01NoqJkZBoaVBaMB6ygJiIrVQ6MqIYTBEdCkI5kZBkZTUeNi3R0BgU+PkxLamkdHR42mnajYwoPSEKPjbC3HyFDRGyKsI8fHykqtZCbsxEOIiKbm6enCwtFRYWFmZkMDCIim5unp3ptHByQkJeXCQk3RdyeodQhCFQii5iroyYLRES2tp2dHh5KRb6Hu50lDz8Sh3rW2B8hVCaop7aaJA8gNZuFpucLD1Qks7CsqyYSNDTs7MPCHh4wAMx+ev8ADyIbpl/E8RESEhSywMm3BwcWEuK7wM4VEQAAss7VwE4sHR6np6KiCgpIRLy40NAKCj1BQIw+RAgA"
## Tangga gelap-terang untuk bidang yang rata.
const RAMP := " .,:;+*icosxZ&#$@W"

const PICK := "
shader_type canvas_item;
render_mode unshaded, blend_disabled;
uniform sampler2D view : filter_linear, repeat_disable;
uniform sampler2D shapes : filter_nearest, repeat_disable;
uniform int count = 1;
uniform int ramp[18];
uniform vec2 grid = vec2(1.0);
uniform float expose = 1.0;
uniform float reveal = 1.0;
uniform float seed = 0.0;
uniform vec3 decode : source_color = vec3(0.18, 0.72, 0.65);
uniform int label[28];
uniform int label_n = 0;
uniform vec2 label_at = vec2(0.0);
uniform vec3 label_col : source_color = vec3(1.0);

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

void fragment() {
	vec2 cell = floor(UV * grid);
	vec2 mid = (cell + 0.5) / grid;
	vec2 e = min(mid, 1.0 - mid);
	float edge = smoothstep(0.0, 0.17, e.x) * smoothstep(0.0, 0.1, e.y);
	float lum[8];
	float top = 0.0;
	float low = 1.0;
	float avg = 0.0;
	vec3 sum = vec3(0.0);
	float w = 0.0001;
	for (int i = 0; i < 8; i++) {
		vec2 o = vec2(float(i % 2) * 0.5 + 0.25, float(i / 2) * 0.25 + 0.125);
		vec3 c = texture(view, (cell + o) / grid).rgb;
		float l = mix(dot(c, vec3(0.3, 0.59, 0.11)), max(c.r, max(c.g, c.b)), 0.6);
		l = clamp(l * expose * edge, 0.0, 1.0);
		lum[i] = l;
		top = max(top, l);
		low = min(low, l);
		avg += l * 0.125;
		sum += c * l;
		w += l;
	}
	int best = 0;
	if (low > top * 0.52) {
		// bidang rata: arsiran klasik, digoyang sedikit per sel supaya tidak berpola
		float lv = (avg > 0.0 ? pow(max(avg, 1e-5), 0.9) : 0.0) * 17.6 + (hash(cell * 1.31 + 9.0) - 0.5) * 1.1;
		best = ramp[clamp(int(lv + 0.5), 0, 17)];
	} else if (top > 0.03) {
		// tepi: huruf dengan bentuk paling mirip, kontrasnya dipertegas
		for (int i = 0; i < 8; i++) {
			float r = lum[i] / top;
			lum[i] = (r > 0.0 ? pow(max(r, 1e-5), 1.6) : 0.0) * top;
		}
		float cost = 1e9;
		for (int g = 0; g < 80; g++) {
			if (g >= count) {
				break;
			}
			vec4 da = texelFetch(shapes, ivec2(g, 0), 0) - vec4(lum[0], lum[1], lum[2], lum[3]);
			vec4 db = texelFetch(shapes, ivec2(g, 1), 0) - vec4(lum[4], lum[5], lum[6], lum[7]);
			float d = dot(da, da) + dot(db, db);
			if (d < cost) {
				cost = d;
				best = g;
			}
		}
	}
	vec3 col = sum / w;
	col /= max(0.02, max(col.r, max(col.g, col.b)));
	col *= mix(0.34, 1.0, smoothstep(0.02, 0.62, top));
	// huruf menyusun diri dari tengah bawah saat era dibuka
	float r1 = hash(cell + 3.7);
	float th = 0.62 * length((mid - vec2(0.5, 0.72)) * vec2(0.9, 1.1)) + 0.3 * r1;
	if (reveal < th) {
		best = 0;
	} else if (reveal < th + 0.1 && (best > 0 || r1 > 0.8)) {
		best = 1 + int(hash(cell + seed) * float(count - 1));
		col = mix(decode, col, 0.35);
	}
	vec2 lp = cell - label_at;
	if (lp.y == 0.0 && lp.x >= -1.0 && lp.x <= float(label_n)) {
		int k = int(lp.x);
		best = (k >= 0 && k < label_n) ? label[k] : 0;
		col = label_col;
	}
	COLOR = vec4(col, float(best) / 255.0);
}
"

const SHOW := "
shader_type canvas_item;
render_mode unshaded, blend_premul_alpha;
uniform sampler2D cells : filter_nearest, repeat_disable;
uniform sampler2D soft : filter_linear, repeat_disable;
uniform sampler2D atlas : filter_linear, repeat_disable;
uniform vec2 grid = vec2(1.0);
uniform float count = 1.0;
uniform float fade = 1.0;
uniform float gone = 0.0;

vec3 lit(vec2 uv) {
	vec4 s = texture(soft, uv);
	return s.rgb * step(0.002, s.a);
}

void fragment() {
	vec2 g = UV * grid;
	vec2 c = min(floor(g), grid - 1.0);
	vec4 d = texelFetch(cells, ivec2(c), 0);
	float id = floor(d.a * 255.0 + 0.5);
	vec2 f = g - c;
	float ink = texture(atlas, vec2((id + f.x) / count, f.y)).a;
	vec2 px = 1.0 / grid;
	vec3 halo = lit(UV) * 0.3;
	halo += (lit(UV + px * vec2(1.6, 0.0)) + lit(UV - px * vec2(1.6, 0.0)) + lit(UV + px * vec2(0.0, 1.2)) + lit(UV - px * vec2(0.0, 1.2))) * 0.175;
	vec3 rgb = d.rgb * ink * 1.12 + halo * halo * 0.13;
	COLOR = vec4(rgb * fade, 1.0);
	if (gone > 0.0) {
		// layar rontok sel demi sel; hurufnya bertahan sedikit lebih lama dari latarnya
		vec3 q = fract(vec3(c.xyx) * 0.1031);
		q += dot(q, q.yzx + 33.33);
		float left = fract((q.x + q.y) * q.z) * 0.6 + 0.3 * length((c + 0.5) / grid - 0.5) - gone;
		COLOR = left > 0.0 ? COLOR : (left > -0.16 ? vec4(d.rgb, 1.0) * ink * fade : vec4(0.0));
	}
}
"

var view: SubViewport
var rows := 64.0
var rate := 20.0
var _cells: SubViewport
var _atlas: SubViewport
var _pen: Control
var _pick: ColorRect
var _pick_mat: ShaderMaterial
var _show: ColorRect
var _show_mat: ShaderMaterial
var _grid := Vector2.ZERO
var _acc := 1.0
var _beat := 0.0


## Baris semua huruf, satu petak per huruf.
static func make_pen(cw: int, ch: int) -> Control:
	var pen := Control.new()
	pen.draw.connect(func() -> void:
		var w: float = pen.get_meta("cw")
		var h: float = pen.get_meta("ch")
		var f := Pal.font_mono()
		var fs := maxi(4, roundi(w / 0.6))
		var all := GLYPHS + LABEL_GLYPHS
		for i in all.length():
			pen.draw_char(f, Vector2(i * w, h * 0.77), all[i], fs, Color.WHITE))
	pen.set_meta("cw", cw)
	pen.set_meta("ch", ch)
	return pen


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	var n := GLYPHS.length()
	_atlas = SubViewport.new()
	_atlas.disable_3d = true
	_atlas.transparent_bg = true
	_atlas.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_pen = make_pen(8, 14)
	_atlas.add_child(_pen)
	add_child(_atlas)

	_cells = SubViewport.new()
	_cells.disable_3d = true
	_cells.transparent_bg = true
	_cells.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(_cells)
	view = SubViewport.new()
	view.own_world_3d = true
	view.render_target_update_mode = SubViewport.UPDATE_DISABLED
	view.msaa_3d = Viewport.MSAA_DISABLED
	view.positional_shadow_atlas_size = 0
	_cells.add_child(view)

	var raw := Marshalls.base64_to_raw(SHAPES)
	raw.resize(n * 8)
	var img := Image.create_empty(n, 2, false, Image.FORMAT_RGBA8)
	for g in n:
		for r in 2:
			var o := g * 8 + r * 4
			img.set_pixel(g, r, Color8(raw[o], raw[o + 1], raw[o + 2], raw[o + 3]))
	_pick_mat = _mat(PICK)
	_pick_mat.set_shader_parameter("shapes", ImageTexture.create_from_image(img))
	_pick_mat.set_shader_parameter("count", n)
	var steps := PackedInt32Array()
	for c in RAMP:
		steps.append(GLYPHS.find(c))
	_pick_mat.set_shader_parameter("ramp", steps)
	_pick = ColorRect.new()
	_pick.material = _pick_mat
	_cells.add_child(_pick)

	_show_mat = _mat(SHOW)
	_show_mat.set_shader_parameter("count", float(n + LABEL_GLYPHS.length()))
	_show = ColorRect.new()
	_show.mouse_filter = MOUSE_FILTER_IGNORE
	_show.material = _show_mat
	add_child(_show)


static func _mat(code: String) -> ShaderMaterial:
	var s := Shader.new()
	s.code = code
	var m := ShaderMaterial.new()
	m.shader = s
	return m


func _ready() -> void:
	_pick_mat.set_shader_parameter("view", view.get_texture())
	_show_mat.set_shader_parameter("cells", _cells.get_texture())
	_show_mat.set_shader_parameter("soft", _cells.get_texture())
	_show_mat.set_shader_parameter("atlas", _atlas.get_texture())
	resized.connect(fit)
	fit()


## Ukuran sel dibulatkan ke piksel layar supaya huruf tetap tajam di skala berapa pun.
func fit() -> void:
	if size.x < 8.0 or size.y < 8.0:
		return
	var k := maxf(0.1, get_viewport().get_screen_transform().get_scale().y)
	var ch := clampi(roundi(size.y * k / rows), 6, 36)
	var cw := maxi(4, roundi(ch * 0.575))
	_grid = Vector2(floorf(size.x * k / cw), floorf(size.y * k / ch))
	_cells.size = Vector2i(_grid)
	_pick.size = _grid
	view.size = Vector2i(int(_grid.x) * 4, roundi(_grid.y * 4.0 * ch / cw))
	_atlas.size = Vector2i(cw * (GLYPHS + LABEL_GLYPHS).length(), ch)
	_pen.set_meta("cw", cw)
	_pen.set_meta("ch", ch)
	_pen.queue_redraw()
	_atlas.render_target_update_mode = SubViewport.UPDATE_ONCE
	_show.size = _grid * Vector2(cw, ch) / k
	_show.position = ((size - _show.size) * 0.5 * k).round() / k
	_pick_mat.set_shader_parameter("grid", _grid)
	_show_mat.set_shader_parameter("grid", _grid)
	_acc = 1.0


## true saat gambar berikutnya waktunya dirender.
func due(dt: float) -> bool:
	_acc += dt * rate
	if _acc < 1.0:
		return false
	_acc = fmod(_acc, 1.0)
	return true


func render(expose: float, reveal: float) -> void:
	_beat = fmod(_beat + 7.13, 997.0)
	_pick_mat.set_shader_parameter("expose", expose)
	_pick_mat.set_shader_parameter("reveal", reveal)
	_pick_mat.set_shader_parameter("seed", _beat)
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	_cells.render_target_update_mode = SubViewport.UPDATE_ONCE


func set_fade(a: float) -> void:
	_show_mat.set_shader_parameter("fade", a)


## 0 utuh, 1 rontok habis dan yang di baliknya terlihat.
func set_gone(a: float) -> void:
	_show_mat.set_shader_parameter("gone", a * 1.13)


## Tulisan huruf asli yang menempel pada titik 3D di adegan.
func set_label(text: String, at: Vector3, col: Color) -> void:
	var cam := view.get_camera_3d()
	var ids := PackedInt32Array()
	if cam and text != "" and not cam.is_position_behind(at):
		for c in text.left(LABEL_MAX):
			ids.append(maxi(0, (GLYPHS + LABEL_GLYPHS).find(c)))
		var p := cam.unproject_position(at) / Vector2(view.size) * _grid
		_pick_mat.set_shader_parameter("label_at", Vector2(roundf(p.x - text.length() * 0.5), floorf(p.y)))
		_pick_mat.set_shader_parameter("label_col", col)
	_pick_mat.set_shader_parameter("label_n", ids.size())
	ids.resize(LABEL_MAX)
	_pick_mat.set_shader_parameter("label", ids)
