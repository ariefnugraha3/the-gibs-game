extends CanvasLayer

## Dasar layar shop dan minigame. Aturannya ada di modul aturan; kelas turunan hanya
## menggambar keadaan dan meneruskan masukan lewat `api`.

const BG := Color("#161618")
const INK := Color("#23262b")
const METAL := Color("#3a4046")
const STEEL := Color("#7c848c")
const PAPER := Color("#d8d2c4")
const AMBER := Color("#ffb03b")
const TECH := Color("#2fb8a6")
const HAZARD := Color("#b3402e")

var api := {}
var root: ColorRect


func _init() -> void:
	layer = 16
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	root = ColorRect.new()
	root.color = BG
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(root)
	build()
	refresh("board")


func build() -> void: pass
func refresh(_what := "") -> void: pass
func banner(_text: String, _cls: String) -> void: pass


func panel(w: float) -> VBoxContainer:
	var c := CenterContainer.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(c)
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = w
	v.add_theme_constant_override("separation", 0)
	c.add_child(v)
	return v


func txt(s: String, sz: int, col := PAPER, bold := false) -> Label:
	var l := Label.new()
	l.text = s
	l.add_theme_font_override("font", Pal.font_black() if bold else Pal.font_regular())
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	return l


func gap(p: Control, h: float) -> void:
	var c := Control.new()
	c.custom_minimum_size.y = h
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(c)


func rule(p: Control, col := METAL) -> void:
	var c := ColorRect.new()
	c.color = col
	c.custom_minimum_size.y = 1
	p.add_child(c)


func row(p: Control, sep := 16) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	p.add_child(h)
	return h


func fill(c: Control, k := 1.0) -> Control:
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_stretch_ratio = k
	return c


func header(v: VBoxContainer, title: String, sub: String) -> void:
	var h := row(v, 24)
	h.add_child(txt(title, 32, PAPER, true))
	var r := txt(sub.to_upper(), 16)
	r.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	r.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(fill(r))
	gap(v, 12)
	rule(v)


static func flat(bg: Color, line: Color, w := 1, pad := Vector2(16, 8), radius := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = line
	s.set_border_width_all(w)
	s.set_corner_radius_all(radius)
	s.content_margin_left = pad.x
	s.content_margin_right = pad.x
	s.content_margin_top = pad.y
	s.content_margin_bottom = pad.y
	return s


func btn(s: String, cb: Callable, sz := 14, mn := Vector2(88, 44)) -> Button:
	var b := Button.new()
	b.text = s
	b.custom_minimum_size = mn
	b.add_theme_font_override("font", Pal.font_black())
	b.add_theme_font_size_override("font_size", sz)
	skin(b, PAPER, Color.TRANSPARENT, STEEL)
	b.pressed.connect(cb)
	return b


func skin(b: Button, fg: Color, bg: Color, line: Color) -> void:
	for st in ["normal", "hover", "pressed", "hover_pressed"]:
		b.add_theme_stylebox_override(st, flat(bg if st == "normal" else (bg.lightened(0.12) if bg.a > 0.0 else INK), line))
	b.add_theme_stylebox_override("disabled", flat(Color.TRANSPARENT if bg.a == 0.0 else METAL, METAL))
	b.add_theme_stylebox_override("focus", flat(Color.TRANSPARENT, AMBER, 2))
	for st in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(st, fg)
	b.add_theme_color_override("font_disabled_color", STEEL)


## Bidang gambar yang bisa ditekan, difokus keyboard, dan digambar lewat callback.
func hot(sz: Vector2, paint: Callable, click := Callable(), hold := Callable()) -> Hot:
	var h := Hot.new()
	h.custom_minimum_size = sz
	h.paint = paint
	h.click = click
	h.hold = hold
	return h


static func text_at(c: Control, s: String, at: Vector2, sz: int, col: Color, align := HORIZONTAL_ALIGNMENT_CENTER, bold := false) -> void:
	var f := Pal.font_black() if bold else Pal.font_regular()
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x
	var x := at.x - (w * 0.5 if align == HORIZONTAL_ALIGNMENT_CENTER else (w if align == HORIZONTAL_ALIGNMENT_RIGHT else 0.0))
	c.draw_string(f, Vector2(x, at.y + (f.get_ascent(sz) - f.get_descent(sz)) * 0.5), s, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, col)


class Hot:
	extends Control
	var paint: Callable
	var click: Callable
	var hold: Callable
	var over := false
	var off := false:
		set(v):
			if v != off:
				off = v
				focus_mode = Control.FOCUS_NONE if v else Control.FOCUS_ALL
				queue_redraw()

	func _init() -> void:
		focus_mode = Control.FOCUS_ALL
		mouse_entered.connect(func(): over = true; queue_redraw())
		mouse_exited.connect(func(): over = false; queue_redraw())
		focus_entered.connect(queue_redraw)
		focus_exited.connect(queue_redraw)

	func _draw() -> void:
		if paint.is_valid():
			paint.call(self)
		if has_focus() and click.is_valid() and not off:
			draw_rect(Rect2(Vector2.ONE, size - Vector2(2, 2)), Color("#ffb03b"), false, 2.0)

	func _gui_input(ev: InputEvent) -> void:
		if off:
			return
		if ev is InputEventMouseButton and ev.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]:
			accept_event()
			if hold.is_valid() and ev.button_index == MOUSE_BUTTON_LEFT:
				hold.call(ev.pressed)
			elif not ev.pressed and click.is_valid() and Rect2(Vector2.ZERO, size).has_point(ev.position):
				click.call(1 if ev.button_index == MOUSE_BUTTON_LEFT else -1)
		elif ev.is_action_pressed("ui_accept") and not ev.is_echo() and click.is_valid():
			accept_event()
			click.call(-1 if Input.is_key_pressed(KEY_SHIFT) else 1)
