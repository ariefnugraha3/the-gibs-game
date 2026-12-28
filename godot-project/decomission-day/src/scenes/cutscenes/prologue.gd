extends Control

## Prolog 9 era (2028-2045): tahun, judul, lalu isi yang diketik di setengah kiri;
## tableau ASCII di setengah kanan, di atas hitam pekat.

const Art = preload("res://src/scenes/cutscenes/prologue_art.gd")
const LAYER_ALPHA := {
	"asciiAtmos": [0.46, 0.46, 0.46], "asciiDistant": [0.23, 0.23, 0.44], "asciiSubject": [0.5, 0.78, 0.94],
	"asciiLight": [0.52, 0.86, 1.0], "asciiAccent": [0.16, 0.65, 0.94],
}
const PHASES := ["year", "title", "body"]

var _chapters: Array = []
var _runs: Array = []
var _chars: Array = []
var _era := 0
var _t := 0.0
var _outro := -1.0
var _key := ""
var _done := false
var _year: Label
var _title: Label
var _body: RichTextLabel
var _art: Control
var _cam: Control
var _layers: Array[Control] = []


func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	_chapters = Config.dialogue_list("campaign.prologue.chapters")
	if _chapters.is_empty():
		_finish()
		return
	for ch: Dictionary in _chapters:
		_parse(str(ch.get("body", "")))
	_build()
	_enter_era(0)


func _cfg(key: String, d: float) -> float:
	return float((Config.campaign().get("prologue", {}) as Dictionary).get(key, d))


func _parse(src: String) -> void:
	var re := RegEx.create_from_string("\\*\\*([^*]+)\\*\\*|\\*([^*]+)\\*|[^*]+")
	var ws := RegEx.create_from_string("\\s+")
	var paras := []
	var n := -1
	for p in RegEx.create_from_string("\\n\\s*\\n").sub(src, "\u0001", true).split("\u0001"):
		var runs := []
		for m in re.search_all(p.strip_edges()):
			var tag := "b" if m.get_string(1) != "" else ("i" if m.get_string(2) != "" else "")
			var t := ws.sub(m.get_string(1) + m.get_string(2) if tag != "" else m.get_string(), " ", true)
			runs.append([t, tag])
			n += t.length()
		n += 1
		paras.append(runs)
	_runs.append(paras)
	_chars.append(n)


func _label(sz: int, col: Color) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", Pal.font_black())
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return l


func _build() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	bg.color = Color.BLACK
	bg.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(bg)
	var left := VBoxContainer.new()
	left.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	left.anchor_right = 0.5
	left.offset_left = 38
	left.offset_right = -38
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	left.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(left)
	_year = _label(90, Color("#ffb03b"))
	var f := FontVariation.new()
	f.base_font = Pal.font_black()
	f.spacing_glyph = 25
	_year.add_theme_font_override("font", f)
	left.add_child(_year)
	_title = _label(54, Color("#f4ecdd"))
	left.add_child(_title)
	_body = RichTextLabel.new()
	_body.bbcode_enabled = true
	_body.fit_content = true
	_body.scroll_active = false
	_body.custom_minimum_size.x = 560
	_body.size_flags_horizontal = SIZE_SHRINK_CENTER
	_body.mouse_filter = MOUSE_FILTER_IGNORE
	_body.add_theme_font_override("normal_font", Pal.font_regular())
	_body.add_theme_font_override("bold_font", Pal.font_black())
	var it := FontVariation.new()
	it.base_font = Pal.font_regular()
	it.variation_transform = Transform2D(Vector2(1, 0.2), Vector2(0, 1), Vector2.ZERO)
	_body.add_theme_font_override("italics_font", it)
	for k in ["normal_font_size", "bold_font_size", "italics_font_size"]:
		_body.add_theme_font_size_override(k, 23)
	_body.add_theme_constant_override("line_separation", 12)
	_body.add_theme_color_override("default_color", Color("#d8cdba"))
	left.add_child(_body)

	_art = Control.new()
	_art.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_art.anchor_left = 0.5
	_art.mouse_filter = MOUSE_FILTER_IGNORE
	_art.resized.connect(_layout)
	add_child(_art)
	var clip := Control.new()
	clip.clip_contents = true
	clip.mouse_filter = MOUSE_FILTER_IGNORE
	_art.add_child(clip)
	_cam = Control.new()
	_cam.mouse_filter = MOUSE_FILTER_IGNORE
	clip.add_child(_cam)
	for i in Art.INKS.size():
		var l := Control.new()
		l.mouse_filter = MOUSE_FILTER_IGNORE
		l.draw.connect(_draw_ink.bind(l, i))
		_cam.add_child(l)
		_layers.append(l)

	var skip := Button.new()
	skip.text = "SKIP" if SceneRouter.is_touch_active() else "SKIP [SPACE]"
	skip.set_anchors_preset(PRESET_BOTTOM_RIGHT)
	skip.offset_left = -165
	skip.offset_right = -24
	skip.offset_top = -62
	skip.offset_bottom = -22
	skip.focus_mode = FOCUS_NONE
	skip.add_theme_font_override("font", Pal.font_black())
	skip.pressed.connect(_finish)
	add_child(skip)
	_layout()


func _unit() -> float:
	return minf(minf(get_viewport_rect().size.x * 0.48, get_viewport_rect().size.y * 0.86), 760.0) / 400.0


func _layout() -> void:
	if _cam == null:
		return
	var clip := _cam.get_parent() as Control
	clip.size = Vector2.ONE * _unit() * 400.0
	clip.position = (_art.size - clip.size) * 0.5
	_cam.size = clip.size
	_cam.pivot_offset = clip.size * 0.5
	for l in _layers:
		l.queue_redraw()


func _draw_ink(c: Control, ink: int) -> void:
	var u := _unit()
	var f := Pal.font_mono()
	var col := Color(Art.INKS[ink][0])
	var tag := str(ink)
	var rows: Array = Art.CELLS[mini(_era, Art.CELLS.size() - 1)]
	for r in rows.size():
		var glyphs: String = rows[r][0]
		var inks: String = rows[r][1]
		for x in inks.length():
			if inks[x] == tag:
				c.draw_char(f, Vector2(19.5 + x * 4.75, 38.0 + r * 7.15) * u, glyphs[x], roundi(8.0 * u), col)


# --- garis waktu ---

func _year_span() -> float: return 2.0 * _cfg("yearFadeSec", 0.5) + _cfg("yearHoldSec", 3.0)
func _title_span() -> float: return 2.0 * _cfg("titleFadeSec", 0.5) + _cfg("titleHoldSec", 4.0)
func _type_sec() -> float: return _chars[_era] / maxf(1.0, _cfg("typeCps", 20.0))
func _body_span() -> float: return 2.0 * _cfg("bodyFadeSec", 0.5) + _type_sec() + _cfg("tailSec", 3.0)
func _total() -> float: return _year_span() + _title_span() + _body_span()


static func _env(u: float, fade: float, hold: float) -> float:
	return smoothstep(0.0, 1.0, u / fade) if u < fade else (smoothstep(0.0, 1.0, 1.0 - (u - fade - hold) / fade) if u > fade + hold else 1.0)


## [fase, alfa, huruf terketik]
func _phase_at(t: float) -> Array:
	var ye := _year_span()
	var te := ye + _title_span()
	if t < ye:
		return [0, _env(t, _cfg("yearFadeSec", 0.5), _cfg("yearHoldSec", 3.0)), 0]
	if t < te:
		return [1, _env(t - ye, _cfg("titleFadeSec", 0.5), _cfg("titleHoldSec", 4.0)), 0]
	var bf := _cfg("bodyFadeSec", 0.5)
	var n := mini(_chars[_era], maxi(0, floori((t - te - bf) * maxf(1.0, _cfg("typeCps", 20.0)) + 1e-6)))
	return [2, _env(t - te, bf, _body_span() - 2.0 * bf), n]


func _enter_era(i: int) -> void:
	_era = i
	_t = 0.0
	_key = ""
	for l in _layers:
		l.queue_redraw()
	_sync()


func _sync() -> void:
	var p := _phase_at(_t)
	var key := "%d:%d" % [p[0], p[2]]
	if key != _key:
		_key = key
		var ch: Dictionary = _chapters[_era]
		_year.visible = p[0] == 0
		_title.visible = p[0] == 1
		_body.visible = p[0] == 2
		_year.text = str(ch.get("year", ""))
		_title.text = str(ch.get("title", ""))
		if p[0] == 2:
			_body.text = _typed(p[2])
	for l: Control in [_year, _title, _body]:
		l.modulate.a = p[1]
	var fin := maxf(0.05, _cfg("yearFadeSec", 0.5))
	_art.modulate.a = smoothstep(0.0, 1.0, _t / fin if _t < fin else (_total() - _t) / maxf(0.05, _cfg("bodyFadeSec", 0.5)))
	var k := smoothstep(0.0, 1.0, clampf(_t / _total(), 0.0, 1.0))
	var shot: Array = Art.SHOTS[mini(_era, Art.SHOTS.size() - 1)]
	_cam.scale = Vector2.ONE * (1.0 + (shot[0] - 1.0) * k)
	_cam.position = Vector2(shot[1], shot[2]) * k * _unit()


func _typed(n: int) -> String:
	var left := n
	var out := ""
	for p in (_runs[_era] as Array).size():
		if p > 0:
			if left <= 0:
				break
			left -= 1
			out += "\n[font_size=8] [/font_size]\n"
		for r: Array in _runs[_era][p]:
			if left <= 0:
				break
			var t := (r[0] as String).left(left).replace("[", "[lb]")
			left -= mini(left, (r[0] as String).length())
			out += t if r[1] == "" else ("[b][color=#f4ecdd]%s[/color][/b]" % t if r[1] == "b" else "[i]%s[/i]" % t)
	if n < _chars[_era]:
		out += "[bgcolor=#ffb03b]  [/bgcolor]"
	return out


func _process(dt: float) -> void:
	if _done or _chapters.is_empty():
		return
	dt = minf(dt, 0.05)
	if _outro >= 0.0:
		_outro += dt
		_t = _total() + _outro
		_sync()
		if _outro >= _cfg("fadeOutSec", 0.5):
			_finish()
		return
	_t += dt
	_sync()
	var ph: int = _phase_at(_t)[0]
	for i in _layers.size():
		var want: float = LAYER_ALPHA[Art.INKS[i][1]][ph]
		_layers[i].modulate.a = lerpf(_layers[i].modulate.a, want, 1.0 - exp(-dt * 3.2))
	if _t >= _total():
		_next()


func _next() -> void:
	if _era + 1 < _chapters.size():
		_enter_era(_era + 1)
	else:
		_outro = 0.0


## Klik kiri memajukan fase; pada isi, klik pertama melengkapi teks dulu.
func advance_phase() -> void:
	if _outro >= 0.0 or _done:
		return
	var p := _phase_at(_t)
	match p[0]:
		0: _t = _year_span()
		1: _t = _year_span() + _title_span()
		_:
			if p[2] >= _chars[_era]:
				_next()
				return
			_t = _year_span() + _title_span() + _cfg("bodyFadeSec", 0.5) + _type_sec()
	_sync()


func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
		advance_phase()
	elif ev is InputEventKey and ev.pressed and not ev.echo and ev.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
		_finish()


func _finish() -> void:
	if not _done:
		_done = true
		SceneRouter.enter_game()
