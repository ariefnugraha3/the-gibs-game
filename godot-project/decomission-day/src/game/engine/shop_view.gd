extends "res://src/game/engine/modal_view.gd"

## FIELD SHOP: kisi kartu tiga kolom. Klik kiri membeli, klik kanan membatalkan yang terakhir.

const Kit = preload("res://src/game/engine/kit.gd")
const ShopIcons = preload("res://src/game/engine/shop_icons.gd")

const ORANGE := Color("#ef7d1a")
const DARK := Color("#21252b")
const RED := Color("#ef6d5c")
const TAB := Color("#464e59")
const CARD := Color("#2f353d")

var _s := {}
var _box: PanelContainer
var _desc: VBoxContainer
var _scroll := 0
var _grid_sc: ScrollContainer
var _tab := ""
var _cards := {}
static var _icons := {}


func build() -> void:
	root.color = Color("#1a1e24")
	var bg := TextureRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var gr := Gradient.new()
	gr.set_color(0, Color(ORANGE, 0.1))
	gr.set_color(1, Color(ORANGE, 0.0))
	var t := GradientTexture2D.new()
	t.gradient = gr
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.0)
	t.fill_to = Vector2(0.5, 0.75)
	bg.texture = t
	root.add_child(bg)
	var c := CenterContainer.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_child(c)
	_box = PanelContainer.new()
	var sb := flat(Color("#23282f"), Color(1, 1, 1, 0.05), 1, Vector2(38, 26), 6)
	sb.shadow_color = Color(0, 0, 0, 0.45)
	sb.shadow_size = 26
	_box.add_theme_stylebox_override("panel", sb)
	c.add_child(_box)
	if Kit.truthy(api.get("enter")):
		_box.modulate.a = 0.0
		create_tween().tween_property(_box, "modulate:a", 1.0, 0.46).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)


func refresh(_what := "") -> void:
	_s = api.view.call()
	if _grid_sc and is_instance_valid(_grid_sc) and _tab == _s.active:
		_scroll = _grid_sc.scroll_vertical
	else:
		_scroll = 0
	_tab = str(_s.active)
	for c in _box.get_children():
		_box.remove_child(c)
		c.queue_free()
	_grid_sc = null
	_cards = {}
	var prompt: bool = _s.page != "shop"
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.custom_minimum_size.x = 684 if prompt else 1100
	_box.add_child(v)
	_header(v, prompt)
	if _s.page == "confirm":
		_confirm(v)
		return
	gap(v, 8)
	var msg := _t(str(_s.notice) if str(_s.notice) != "" else " ", 12, RED if Kit.truthy(_s.noticeErr) else Color("#8fd4a0"))
	msg.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(msg)
	if _s.page == "replace":
		_replace(v)
	else:
		_catalog(v)
	_foot(v, prompt)


func _t(s: String, sz: int, col: Color, bold := false) -> Label:
	return txt(s, sz, col, bold)


static func credits(n) -> String:
	var s := str(int(n))
	var out := ""
	while s.length() > 3:
		out = "," + s.right(3) + out
		s = s.left(-3)
	return s + out


func _header(v: VBoxContainer, prompt: bool) -> void:
	var h := row(v, 18)
	h.add_child(fill(Control.new()))
	var t := _t(str(_s.title).to_upper(), 28 if prompt else 38, Color("#f2f4f7"), true)
	h.add_child(t)
	var r := fill(HBoxContainer.new()) as HBoxContainer
	r.alignment = BoxContainer.ALIGNMENT_END
	h.add_child(r)
	var p := PanelContainer.new()
	var sb := flat(Color(1, 1, 1, 0.045), Color(1, 1, 1, 0.09), 1, Vector2(20, 8), 3)
	sb.skew = Vector2(0.24, 0.0)
	p.add_theme_stylebox_override("panel", sb)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(p)
	var b := row(p, 8)
	b.add_child(_t("CREDITS:", 13, Color("#aeb5bd")))
	b.add_child(_t(credits(_s.score), 19, ORANGE, true))


func _cta(s: String, cb: Callable, mn := Vector2(240, 48), main := true) -> Button:
	var b := btn(s, cb, 15, mn)
	skin(b, Color("#1b1e23") if main else Color("#cfd4db"), ORANGE if main else TAB, ORANGE if main else TAB)
	b.focus_mode = Control.FOCUS_NONE
	return b


func _confirm(v: VBoxContainer) -> void:
	gap(v, 48)
	var m := _t(str(Kit.or_(_s.confirmMsg, "Are you ready to start the next wave?")), 17, Color("#cfd4db"))
	m.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(m)
	gap(v, 34)
	var h := row(v, 16)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(_cta("YES", func(): api.answer.call(true), Vector2(170, 48)))
	h.add_child(_cta("NO", func(): api.answer.call(false), Vector2(170, 48), false))
	gap(v, 26)


func _replace(v: VBoxContainer) -> void:
	gap(v, 24)
	var m := _t("You can only carry %d weapons. Choose one to replace with %s:" % [int(_s.maxWeapons), str(_s.pending)], 16, Color("#cfd4db"))
	m.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(m)
	gap(v, 22)
	var h := row(v, 12)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	for w: Dictionary in _s.weapons:
		h.add_child(_cta("Replace " + str(w.name), func(): api.replace.call(w.id), Vector2(170, 46), false))
	gap(v, 12)
	var c := row(v)
	c.alignment = BoxContainer.ALIGNMENT_CENTER
	c.add_child(_cta("Cancel", func(): api.cancel.call(), Vector2(150, 40), false))
	gap(v, 24)


func _catalog(v: VBoxContainer) -> void:
	gap(v, 4)
	var tabs: Array = _s.tabs
	if tabs.size() > 1:
		var h := row(v, 6)
		for t: Dictionary in tabs:
			var on: bool = t.id == _s.active
			var b := _cta(str(t.label).to_upper(), func(): api.tab.call(t.id), Vector2(0, 38), on)
			b.add_theme_font_size_override("font_size", 13)
			for st in ["normal", "hover", "pressed"]:
				(b.get_theme_stylebox(st) as StyleBoxFlat).content_margin_left = 26
				(b.get_theme_stylebox(st) as StyleBoxFlat).content_margin_right = 26
			h.add_child(b)
		rule(v, Color(1, 1, 1, 0.09))
	gap(v, 12)
	var well := PanelContainer.new()
	well.add_theme_stylebox_override("panel", flat(Color(0, 0, 0, 0.17), Color(1, 1, 1, 0.055), 1, Vector2(14, 14), 5))
	v.add_child(well)
	var sc := ScrollContainer.new()
	sc.custom_minimum_size.y = 312
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	well.add_child(sc)
	_grid_sc = sc
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 12)
	sc.add_child(fill(g))
	for it: Dictionary in _s.items:
		g.add_child(_card(it))
	sc.set_deferred("scroll_vertical", _scroll)


func _card(it: Dictionary) -> Control:
	var p := PanelContainer.new()
	p.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_child(v)
	var art := TextureRect.new()
	art.texture = _icon(str(it.icon))
	art.custom_minimum_size.y = 50
	art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(art)
	gap(v, 8)
	var nm := _t(str(it.name).to_upper(), 14, Color.WHITE, true)
	v.add_child(nm)
	gap(v, 8)
	var f := row(v, 10)
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var noted: bool = it.note != null
	var pr := _t("OWNED" if Kit.truthy(it.equip) else (str(it.note).to_upper() if noted else credits(it.cost)), 14 if noted else 19, ORANGE, true)
	f.add_child(fill(pr))
	var buy := _cta("EQUIP" if Kit.truthy(it.equip) else "BUY", func(): api.buy.call(it.id), Vector2(76, 30))
	buy.add_theme_font_size_override("font_size", 13)
	f.add_child(buy)
	_cards[it.id] = {it = it, p = p, art = art, name = nm, price = pr, buy = buy}
	p.mouse_entered.connect(func(): _hover(it.id))
	p.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed:
			if e.button_index == MOUSE_BUTTON_LEFT:
				api.buy.call(it.id)
			elif e.button_index == MOUSE_BUTTON_RIGHT:
				api.undo.call()
	)
	buy.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_RIGHT:
			api.undo.call()
	)
	_paint_card(it.id, it.id == _s.selected)
	return fill(p)


func _paint_card(id, sel: bool) -> void:
	var c: Dictionary = _cards[id]
	var it: Dictionary = c.it
	var off: bool = it.note != null or Kit.truthy(it.poor) and not Kit.truthy(it.equip)
	var line := ORANGE if sel else (Color(1, 1, 1, 0.1) if off else Color(ORANGE, 0.3))
	c.p.add_theme_stylebox_override("panel", flat(ORANGE if sel else CARD, line, 1, Vector2(14, 12), 6))
	c.art.modulate = DARK if sel else ORANGE
	c.name.add_theme_color_override("font_color", DARK if sel else Color("#e6e9ed"))
	c.price.add_theme_color_override("font_color", DARK if sel else (RED if it.note == null and off else ORANGE))
	var bg := Color(0, 0, 0, 0.28) if sel and off else (Color("#24282f") if sel else (Color(1, 1, 1, 0.1) if off else ORANGE))
	skin(c.buy, Color("#f4a35f") if sel else (Color("#b8bfc7") if off else DARK), bg, Color.TRANSPARENT)
	for st in ["normal", "hover", "pressed"]:
		(c.buy.get_theme_stylebox(st) as StyleBoxFlat).content_margin_top = 4
		(c.buy.get_theme_stylebox(st) as StyleBoxFlat).content_margin_bottom = 4


func _hover(id) -> void:
	if _s.selected == id:
		return
	var old = _s.selected
	_s.selected = id
	api.pick.call(id)
	if _cards.has(old):
		_paint_card(old, false)
	_paint_card(id, true)
	_fill_desc()


func _fill_desc() -> void:
	for c in _desc.get_children():
		_desc.remove_child(c)
		c.queue_free()
	if _cards.is_empty():
		return
	var it: Dictionary = (_cards[_s.selected] if _cards.has(_s.selected) else _cards.values()[0]).it
	var h := row(_desc, 12)
	h.add_child(_t(str(it.name).to_upper(), 14, Color("#f2f4f7"), true))
	var s := "OWNED - EQUIP FREE" if Kit.truthy(it.equip) else (str(it.note) if it.note != null else credits(it.cost) + " CREDITS")
	h.add_child(_t(s, 13, Color("#98a0aa") if it.note != null else (RED if Kit.truthy(it.poor) else ORANGE)))
	var d := _t(str(it.desc).replace("—", "-").replace("→", "to"), 13, Color("#a7aeb8"))
	d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	d.custom_minimum_size = Vector2(700, 36)
	_desc.add_child(d)


func _foot(v: VBoxContainer, prompt: bool) -> void:
	gap(v, 14)
	rule(v, Color(1, 1, 1, 0.07))
	gap(v, 12)
	var h := row(v, 26)
	var m := fill(VBoxContainer.new()) as VBoxContainer
	h.add_child(m)
	if not prompt:
		var p := PanelContainer.new()
		var sb := flat(Color.TRANSPARENT, Color(ORANGE, 0.55), 0, Vector2(12, 0))
		sb.border_width_left = 2
		p.add_theme_stylebox_override("panel", sb)
		m.add_child(p)
		_desc = VBoxContainer.new()
		_desc.add_theme_constant_override("separation", 2)
		p.add_child(_desc)
		_fill_desc()
	var hint := Button.new()
	hint.flat = true
	hint.alignment = HORIZONTAL_ALIGNMENT_LEFT
	hint.focus_mode = Control.FOCUS_NONE
	var touch_on := SceneRouter.is_touch_active()
	hint.text = "TAP HERE — UNDO LAST PURCHASE" if touch_on else "RIGHT CLICK  UNDO LAST PURCHASE"
	hint.custom_minimum_size = Vector2(220, 36) if touch_on else Vector2.ZERO
	hint.add_theme_font_override("font", Pal.font_black() if touch_on else Pal.font_regular())
	hint.add_theme_font_size_override("font_size", 13 if touch_on else 11)
	hint.add_theme_color_override("font_color", Color("#b8c0ca") if touch_on else Color("#6f7883"))
	hint.pressed.connect(func(): api.undo.call())
	m.add_child(hint)
	var n := _cta(str(_s.nextLabel).replace("▶", "").strip_edges().to_upper() + "   >>", func(): api.next.call(), Vector2(270, 50))
	n.size_flags_vertical = Control.SIZE_SHRINK_END
	h.add_child(n)


static func _icon(id: String) -> Texture2D:
	if not _icons.has(id):
		var im := Image.new()
		im.load_svg_from_string(ShopIcons.SVG.get(id, "<svg viewBox='0 0 64 34'/>"), 4.0)
		im.generate_mipmaps()
		_icons[id] = ImageTexture.create_from_image(im)
	return _icons[id]
