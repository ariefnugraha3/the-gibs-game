extends "res://src/game/engine/modal_view.gd"

## FIELD REPAIR / FIELD RESTART: kabel, chip, katup, sinkron fasa, dan starter rotor.

const Cfg = preload("res://src/game/engine/cfg.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const ModalView = preload("res://src/game/engine/modal_view.gd")

const SLOP := 5.0
const U := 24.0
const DIAL := 124.0
const ROTOR := 264.0
const SCOPE := Vector2(400, 208)

var _s := {}
var _steps: HBoxContainer
var _sub: Label
var _banner: Label
var _board: CenterContainer
var _cb: CheckBox
var _abort: Button
var _built := -1
var _hots: Array = []
var _lines: Control
var _ghost: Control
var _drag := {}
var _rotor_ang = null
var _rows: Array = []
var _note: Label
var _k := {}


func build() -> void:
	var v := panel(880)
	var restart: bool = (api.parts as Array).all(func(p): return p.type == "sync" or p.type == "kickstart")
	header(v, "FIELD RESTART" if restart else "FIELD REPAIR", str(api.head))
	gap(v, 14)
	_steps = row(v, 24)
	rule(v)
	gap(v, 12)
	var st := MarginContainer.new()
	st.custom_minimum_size.y = 24
	v.add_child(st)
	_sub = txt("", 18)
	st.add_child(_sub)
	_banner = txt("", 18, TECH)
	_banner.visible = false
	st.add_child(_banner)
	_board = CenterContainer.new()
	_board.custom_minimum_size.y = 390
	v.add_child(_board)
	rule(v)
	gap(v, 14)
	var foot := row(v)
	_cb = CheckBox.new()
	_cb.text = "Accessible colors"
	_cb.add_theme_font_override("font", Pal.font_regular())
	_cb.add_theme_font_size_override("font_size", 14)
	_cb.custom_minimum_size.y = 44
	_cb.add_theme_icon_override("unchecked", _box_icon(false))
	_cb.add_theme_icon_override("checked", _box_icon(true))
	_cb.add_theme_color_override("font_color", PAPER)
	_cb.toggled.connect(func(_on): api.toggleCb.call())
	foot.add_child(_cb)
	foot.add_child(fill(Control.new()))
	_abort = btn("ABORT", func(): api.abort.call())
	foot.add_child(_abort)


static func _box_icon(on: bool) -> Texture2D:
	var im := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	im.fill(STEEL)
	im.fill_rect(Rect2i(1, 1, 14, 14), BG)
	if on:
		im.fill_rect(Rect2i(4, 4, 8, 8), AMBER)
	return ImageTexture.create_from_image(im)


func refresh(what := "") -> void:
	_s = api.state.call()
	if _s.game == null:
		return
	if what == "wave":
		if _k.has("scope"):
			_k.scope.queue_redraw()
		return
	if what == "rotor":
		_paint_rotor()
		return
	if what == "board":
		_chrome()
		if _built != int(_s.index):
			_built = int(_s.index)
			_make()
	_repaint()


func banner(text: String, _cls: String) -> void:
	_banner.text = text
	_banner.visible = text != ""
	_sub.visible = text == ""


func _live() -> bool:
	return _s.get("phase") == "play"


func _chrome() -> void:
	var parts: Array = api.parts
	var gi := int(_s.index)
	_sub.text = str(parts[gi].get("sub", ""))
	for c in _steps.get_children():
		_steps.remove_child(c)
		c.queue_free()
	for i in parts.size():
		var col := TECH if i < int(_s.done) else (AMBER if i == gi else STEEL)
		var b := VBoxContainer.new()
		b.add_theme_constant_override("separation", 8)
		_steps.add_child(fill(b))
		b.add_child(txt(str(parts[i].label), 16, col))
		var ln := ColorRect.new()
		ln.custom_minimum_size.y = 2
		ln.color = col if i <= gi or i < int(_s.done) else Color.TRANSPARENT
		b.add_child(ln)
	_cb.set_pressed_no_signal(Kit.truthy(_s.colorblind))
	_cb.visible = _s.type == "wires"
	_cb.disabled = not _live()
	_abort.disabled = not _live()


func _make() -> void:
	for c in _board.get_children():
		_board.remove_child(c)
		c.queue_free()
	_hots = []
	_rows = []
	_k = {}
	_drag = {}
	_kill_ghost()
	match _s.type:
		"wires": _make_wires()
		"chips": _make_chips()
		"valves": _make_valves()
		"sync": _make_sync()
		_: _make_rotor()
	for h in _hots:
		if h.click.is_valid() or h.hold.is_valid():
			h.grab_focus.call_deferred()
			break


func _repaint() -> void:
	for h in _hots:
		var o: bool = not _live()
		if h.has_meta("off"):
			o = o or (h.get_meta("off") as Callable).call()
		h.off = o
		h.queue_redraw()
	if _lines:
		_lines.queue_redraw()
	if _s.type == "sync":
		_paint_sync()
	elif _s.type == "kickstart":
		_paint_rotor()


func _spot(h: ModalView.Hot, m: Dictionary) -> ModalView.Hot:
	h.set_meta("spot", m)
	h.click = func(_d): _tap(m)
	h.hold = func(down: bool): _press(m, h) if down else _release()
	_hots.append(h)
	return h


# --- seret dan ketuk ---

func _press(m: Dictionary, h: Control) -> void:
	if _live():
		_drag = {m = m, at = root.get_global_mouse_position(), moved = false, src = h}


func _input(ev: InputEvent) -> void:
	if not ev is InputEventMouseMotion:
		return
	var p := root.get_global_mouse_position()
	if _rotor_ang != null and _live():
		var a: float = (p - _k.wheel.global_position - _k.wheel.size * 0.5).angle()
		var d := wrapf(a - float(_rotor_ang), -PI, PI)
		_rotor_ang = a
		api.rotor.call(d)
	if _drag.is_empty():
		return
	if not _drag.moved:
		if p.distance_to(_drag.at) < SLOP:
			return
		_drag.moved = true
		if _s.type == "chips":
			var i := _chip_of(_drag.m)
			if i < 0:
				_drag = {}
				return
			_drag.chip = i
			var c: Dictionary = _s.game.chips[i]
			_ghost = hot(Vector2(c.w, c.h) * U, func(o): _chip_face(o, i, 0.9))
			_ghost.mouse_filter = Control.MOUSE_FILTER_IGNORE
			root.add_child(_ghost)
			_ghost.size = Vector2(c.w, c.h) * U
		_repaint()
	if _ghost:
		_ghost.position = p - _ghost.size * 0.5
	if _lines:
		_lines.queue_redraw()


func _release() -> void:
	var d := _drag
	_drag = {}
	_kill_ghost()
	if d.is_empty():
		return
	if not d.moved:
		_tap(d.m)
		return
	var p := root.get_global_mouse_position()
	var hit = null
	for h in _hots:
		if h.is_visible_in_tree() and h.get_global_rect().has_point(p):
			hit = h.get_meta("spot")
			break
	if _s.type == "wires" and hit != null:
		api.wireDrop.call(d.m.side, d.m.i, hit.side, hit.i)
	elif _s.type == "chips":
		if hit != null and hit.zone == "socket":
			api.chipDrop.call(float(d.chip), "socket", hit.i)
		elif _k.tray.get_global_rect().has_point(p):
			api.chipDrop.call(float(d.chip), "tray", -1.0)
	_repaint()


func _tap(m: Dictionary) -> void:
	if _s.type == "wires":
		api.wirePick.call(m.side, m.i)
	else:
		api.chipPick.call(m.zone, m.i)


func _kill_ghost() -> void:
	if _ghost:
		_ghost.queue_free()
	_ghost = null


func _chip_of(m: Dictionary) -> int:
	return int(m.i) if m.zone == "chip" else int(_s.game.sockets[int(m.i)].fill)


# --- kabel ---

func _make_wires() -> void:
	var n := int(_s.game.n)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 0)
	h.custom_minimum_size = Vector2(680, 360)
	_board.add_child(h)
	for side in ["l", "r"]:
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 8)
		col.custom_minimum_size.x = 112
		h.add_child(col)
		for i in n:
			var pin := _spot(hot(Vector2(112, 0), _draw_pin.bind(side, i)), {side = side, i = float(i)})
			pin.size_flags_vertical = Control.SIZE_EXPAND_FILL
			col.add_child(pin)
		if side == "l":
			_lines = Control.new()
			_lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
			_lines.draw.connect(_draw_wires)
			h.add_child(fill(_lines))


func _wire_col(i: int) -> Color:
	return Color(str(api.col.call(float(i))))


func _draw_pin(c: ModalView.Hot, side: String, i: int) -> void:
	var g: Dictionary = _s.game
	var left := side == "l"
	var k: int = i if left else int(g.right[i])
	var linked: bool = g.links[i] >= 0.0 if left else (g.links as Array).has(float(i))
	var sel: bool = g.sel != null and g.sel.side == side and int(g.sel.i) == i
	var bad: bool = g.bad != null and g.bad.side == side and int(g.bad.i) == i
	if sel or bad:
		c.draw_rect(Rect2(Vector2.ZERO, c.size), Color("#34221f") if bad else INK)
	c.draw_rect(Rect2(0, c.size.y - 1, c.size.x, 1), HAZARD if bad else (AMBER if sel else METAL))
	var col := _wire_col(k)
	var y := c.size.y * 0.5
	var x := c.size.x - 24.0 if left else 24.0
	var r := Rect2(x - 12, y - 12, 24, 24)
	c.draw_rect(r, col if linked else BG)
	c.draw_rect(r.grow(-1), col, false, 2.0)
	_glyph(c, k, Vector2(x, y), BG if linked else col)
	text_at(c, "FEED %d" % (i + 1) if left else "BUS " + str(api.bus[i % 5]), Vector2(0.0 if left else c.size.x, y), 14, PAPER, HORIZONTAL_ALIGNMENT_LEFT if left else HORIZONTAL_ALIGNMENT_RIGHT)


# simbol digambar sendiri; huruf game tidak punya bentuk ini
func _glyph(c: Control, k: int, at: Vector2, col: Color) -> void:
	match k % 5:
		0: c.draw_circle(at, 5.0, col, true, -1.0, true)
		1: c.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -6), at + Vector2(6, 5), at + Vector2(-6, 5)]), col)
		2: c.draw_rect(Rect2(at - Vector2(5, 5), Vector2(10, 10)), col)
		3: c.draw_colored_polygon(PackedVector2Array([at + Vector2(0, -7), at + Vector2(6, 0), at + Vector2(0, 7), at + Vector2(-6, 0)]), col)
		_:
			var p := PackedVector2Array()
			for q in 10:
				p.append(at + Vector2.UP.rotated(q * PI / 5.0) * (7.0 if q % 2 == 0 else 3.0))
			c.draw_colored_polygon(p, col)


func _draw_wires() -> void:
	var g: Dictionary = _s.game
	if g == null or g.type != "wires":
		return
	var n := float(g.n)
	var w := _lines.size.x
	var h := _lines.size.y
	for i in int(n):
		if g.links[i] < 0.0:
			continue
		var y1 := (i + 0.5) / n * h
		var y2: float = (g.links[i] + 0.5) / n * h
		var pts := PackedVector2Array()
		for q in 25:
			pts.append(Vector2(0, y1).bezier_interpolate(Vector2(w * 0.34, y1), Vector2(w * 0.66, y2), Vector2(w, y2), q / 24.0))
		_lines.draw_polyline(pts, _wire_col(i), 3.0, true)
	if not _drag.is_empty() and _drag.moved:
		var left: bool = _drag.m.side == "l"
		var i := int(_drag.m.i)
		var a := Vector2(0.0 if left else w, (i + 0.5) / n * h)
		_lines.draw_dashed_line(a, _lines.get_local_mouse_position(), _wire_col(i if left else int(g.right[i])), 3.0, 6.0)


# --- chip ---

func _make_chips() -> void:
	var g: Dictionary = _s.game
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 32)
	_board.add_child(h)
	for zone in ["socket", "chip"]:
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 14)
		h.add_child(v)
		v.add_child(txt("SOCKETS" if zone == "socket" else "CHIP TRAY", 14))
		var p := PanelContainer.new()
		p.custom_minimum_size = Vector2(424, 300)
		p.add_theme_stylebox_override("panel", flat(Color.TRANSPARENT if zone == "socket" else Color("#1c1c1f"), Color.TRANSPARENT, 0, Vector2(16, 16)))
		v.add_child(p)
		if zone == "chip":
			_k.tray = p
		var f := HFlowContainer.new()
		f.alignment = FlowContainer.ALIGNMENT_CENTER
		f.add_theme_constant_override("h_separation", 16)
		f.add_theme_constant_override("v_separation", 16)
		f.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		p.add_child(f)
		var list: Array = g.sockets if zone == "socket" else g.chips
		for i in list.size():
			var e := _spot(hot(Vector2(list[i].w, list[i].h) * U, _draw_slot.bind(zone, i)), {zone = zone, i = float(i)})
			e.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			if zone == "chip":
				e.set_meta("off", func(): return _s.game.chips[i].at >= 0.0)
			f.add_child(e)


func _draw_slot(c: ModalView.Hot, zone: String, i: int) -> void:
	var g: Dictionary = _s.game
	var lifted: int = int(_drag.get("chip", -1)) if not _drag.is_empty() and _drag.moved else -1
	if zone == "chip":
		if g.chips[i].at < 0.0:
			_chip_face(c, i, 0.28 if lifted == i else 1.0)
			if int(g.sel) == i:
				c.draw_rect(Rect2(Vector2(-4, -4), c.size + Vector2(8, 8)), AMBER, false, 2.0)
		return
	var s: Dictionary = g.sockets[i]
	var bad: bool = g.bad != null and g.bad.zone == "socket" and int(g.bad.i) == i
	if bad:
		c.draw_rect(Rect2(Vector2.ZERO, c.size), Color("#34221f"))
	if s.fill >= 0.0:
		_chip_face(c, int(s.fill), 0.28 if lifted == int(s.fill) else 1.0)
		c.draw_rect(Rect2(Vector2.ZERO, c.size), AMBER, false, 1.0)
	else:
		var q := [Vector2.ZERO, Vector2(c.size.x, 0), c.size, Vector2(0, c.size.y)]
		for e in 4:
			c.draw_dashed_line(q[e], q[(e + 1) % 4], HAZARD if bad else STEEL, 1.0, 4.0)


func _chip_face(c: Control, i: int, a: float) -> void:
	c.draw_rect(Rect2(Vector2.ZERO, c.size), Color(METAL, a))
	c.draw_rect(Rect2(Vector2.ZERO, c.size), Color(STEEL, a), false, 1.0)
	c.draw_rect(Rect2(4, 4, 5, 5), Color(AMBER, a))
	text_at(c, "IC-%d" % (i + 1), c.size * 0.5, 12, Color(PAPER, a))


# --- katup ---

func _make_valves() -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 24)
	_board.add_child(h)
	for i in int(_s.game.n):
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 12)
		h.add_child(v)
		var turn := func(d: int): api.valve.call(float(i), float(d))
		var dial := hot(Vector2(DIAL, DIAL + 30.0), _draw_dial.bind(i), turn)
		_hots.append(dial)
		v.add_child(dial)
		var b := row(v, 8)
		b.alignment = BoxContainer.ALIGNMENT_CENTER
		for d in [-1, 1]:
			var q := hot(Vector2(44, 44), func(c: ModalView.Hot):
				if c.over:
					c.draw_rect(Rect2(Vector2.ZERO, c.size), INK)
				c.draw_rect(Rect2(Vector2.ZERO, c.size), METAL, false, 1.0)
				c.draw_rect(Rect2(14, 21, 16, 2), PAPER)
				if d > 0:
					c.draw_rect(Rect2(21, 14, 2, 16), PAPER)
			, func(_x): turn.call(d))
			_hots.append(q)
			b.add_child(q)


func _draw_dial(c: ModalView.Hot, i: int) -> void:
	var g: Dictionary = _s.game
	var ok: bool = g.pos[i] == g.target[i]
	text_at(c, "V%d" % (i + 1), Vector2(c.size.x * 0.5, 10), 14, TECH if ok else PAPER)
	var o := Vector2(DIAL * 0.5, 30.0 + DIAL * 0.5)
	var u := DIAL / 100.0
	c.draw_circle(o, 43 * u, INK, true, -1.0, true)
	c.draw_circle(o, 43 * u, STEEL, false, 1.0, true)
	for k in int(g.steps):
		var d := Vector2.UP.rotated(k / float(g.steps) * TAU)
		c.draw_line(o + d * 41 * u, o + d * 33 * u, STEEL, 2.0 * u, true)
	var t := Vector2.UP.rotated(g.target[i] / g.steps * TAU)
	var s := t.orthogonal()
	c.draw_colored_polygon(PackedVector2Array([o + t * 46 * u, o + (t * 34 + s * 5) * u, o + (t * 34 - s * 5) * u]), TECH)
	var col := TECH if ok else AMBER
	c.draw_line(o, o + Vector2.UP.rotated(g.pos[i] / g.steps * TAU) * 30 * u, col, 4.0 * u, true)
	c.draw_circle(o, 7 * u, col, true, -1.0, true)


# --- sinkron fasa ---

func _make_sync() -> void:
	var g: Dictionary = _s.game
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 28)
	_board.add_child(h)
	var p := PanelContainer.new()
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.add_theme_stylebox_override("panel", flat(INK, INK, 0, Vector2(12, 16)))
	h.add_child(p)
	var pv := VBoxContainer.new()
	p.add_child(pv)
	var scope := Control.new()
	scope.custom_minimum_size = SCOPE
	scope.draw.connect(_draw_scope.bind(scope))
	pv.add_child(scope)
	_k.scope = scope
	var hz: float = Cfg.data.campaign.repair.advanced.get("syncBusHz", 50.0)
	var ref := txt("BUS REFERENCE %.1f Hz" % hz, 12)
	ref.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	pv.add_child(ref)
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = 420
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(v)
	for i in int(g.n):
		var top := row(v, 10)
		var pip := ColorRect.new()
		pip.custom_minimum_size = Vector2(8, 8)
		pip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		top.add_child(pip)
		var nm := txt(str(g.names[i]), 14)
		top.add_child(fill(nm))
		var rd := txt("", 12)
		top.add_child(rd)
		var am := txt("", 12, STEEL)
		am.custom_minimum_size.x = 34
		am.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		top.add_child(am)
		var sl := HSlider.new()
		sl.min_value = 0.0
		sl.max_value = 1.0
		sl.step = 0.001
		sl.custom_minimum_size.y = 40
		sl.value_changed.connect(func(x: float): api.syncSet.call(float(i), x))
		var tr := flat(METAL, METAL, 0, Vector2(0, 2))
		sl.add_theme_stylebox_override("slider", tr)
		sl.add_theme_stylebox_override("grabber_area", tr)
		sl.add_theme_stylebox_override("grabber_area_highlight", tr)
		v.add_child(sl)
		rule(v)
		_rows.append({pip = pip, name = nm, hz = rd, amp = am, slider = sl})
	gap(v, 6)
	_note = txt("", 14)
	v.add_child(_note)


static var _grips := {}


static func _grip(col: Color) -> Texture2D:
	if not _grips.has(col):
		var im := Image.create(18, 28, false, Image.FORMAT_RGBA8)
		im.fill(BG)
		im.fill_rect(Rect2i(3, 3, 12, 22), col)
		_grips[col] = ImageTexture.create_from_image(im)
	return _grips[col]


func _paint_sync() -> void:
	var g: Dictionary = _s.game
	for i in _rows.size():
		var r: Dictionary = _rows[i]
		var ok := Kit.truthy(api.locked.call(g, float(i)))
		var col := TECH if ok else PAPER
		r.pip.color = TECH if ok else STEEL
		r.name.add_theme_color_override("font_color", col)
		r.amp.add_theme_color_override("font_color", TECH if ok else STEEL)
		r.hz.text = "%.1f Hz" % api.hz.call(g, float(i))
		r.amp.text = "%d%%" % roundi(api.amp.call(g, float(i)) * 100.0)
		r.slider.set_value_no_signal(g.v[i])
		r.slider.editable = _live()
		for st in ["grabber", "grabber_highlight", "grabber_disabled"]:
			r.slider.add_theme_icon_override(st, _grip(TECH if ok else AMBER))
	var done := Kit.truthy(api.aligned.call(g))
	_note.text = "ALL PHASES SYNCHRONISED" if done else "PHASES UNALIGNED"
	_note.add_theme_color_override("font_color", TECH if done else STEEL)
	_k.scope.queue_redraw()


func _draw_scope(c: Control) -> void:
	var g = _s.game
	if g == null or g.type != "sync":
		return
	var a: Dictionary = Cfg.data.campaign.repair.advanced
	c.draw_line(Vector2(0, c.size.y * 0.5), Vector2(c.size.x, c.size.y * 0.5), METAL, 1.0)
	for i in range(-1, int(g.n)):
		var err: float = 0.0 if i < 0 else api.err.call(g, float(i))
		var cycles: float = a.get("syncBusCycles", 3.0) + err * float(a.get("syncCycleSpan", 2.2))
		var amp: float = c.size.y * 0.43 * (1.0 if i < 0 else 0.45 + api.amp.call(g, float(i)) * 0.55)
		var ph: float = 0.0 if i < 0 else g.seed[i] * minf(1.0, absf(err) * 6.0)
		var pts := PackedVector2Array()
		for k in 131:
			var u := k / 130.0
			pts.append(Vector2(u * c.size.x, c.size.y * 0.5 - sin((u * cycles + g.t * 0.35) * TAU + ph) * amp))
		if i < 0:
			for k in range(0, 130, 4):
				c.draw_polyline(pts.slice(k, k + 3), PAPER, 2.0, true)
		else:
			var ok := Kit.truthy(api.locked.call(g, float(i)))
			c.draw_polyline(pts, TECH if ok else (AMBER if int(g.last) == i else Color(STEEL, 0.8)), 2.4 if ok else 1.7, true)


# --- starter rotor ---

func _make_rotor() -> void:
	var a: Dictionary = Cfg.data.campaign.repair.advanced
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 60)
	_board.add_child(h)
	var mv := VBoxContainer.new()
	mv.add_theme_constant_override("separation", 20)
	h.add_child(mv)
	var wheel := hot(Vector2(ROTOR, ROTOR), _draw_wheel)
	wheel.focus_mode = Control.FOCUS_NONE
	wheel.hold = func(down: bool):
		_rotor_ang = (root.get_global_mouse_position() - wheel.global_position - wheel.size * 0.5).angle() if down and _s.game.phase == "spin" else null
	_k.wheel = wheel
	mv.add_child(wheel)
	var crank := btn("CRANK", func(): api.rotor.call(a.rotorCrankStepRad), 16, Vector2(180, 44))
	crank.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	mv.add_child(crank)
	_k.crank = crank
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = 330
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	v.add_theme_constant_override("separation", 16)
	h.add_child(v)
	var top := row(v)
	top.add_child(fill(txt("ROTOR SPEED", 14)))
	_k.rpm = txt("0%", 24, AMBER, true)
	top.add_child(_k.rpm)
	var meter := Control.new()
	meter.custom_minimum_size.y = 20
	meter.draw.connect(func():
		meter.draw_rect(Rect2(Vector2.ZERO, meter.size), INK)
		meter.draw_rect(Rect2(a.rotorGreenMin * meter.size.x, 0, (a.rotorGreenMax - a.rotorGreenMin) * meter.size.x, meter.size.y), TECH)
		meter.draw_rect(Rect2(Vector2.ZERO, meter.size), METAL, false, 1.0)
		if _s.game != null:
			meter.draw_rect(Rect2(clampf(_s.game.rpm, 0.0, 1.0) * meter.size.x - 1.5, -5, 3, meter.size.y + 10), PAPER)
	)
	v.add_child(meter)
	_k.meter = meter
	_k.ign = btn("IGNITION", func(): api.ignite.call(), 16, Vector2(330, 44))
	v.add_child(_k.ign)
	_k.brk = btn("CLOSE BREAKER", func(): api.breaker.call(), 16, Vector2(330, 44))
	v.add_child(_k.brk)
	_k.text = txt("", 14, STEEL)
	v.add_child(_k.text)
	crank.grab_focus.call_deferred()


func _paint_rotor() -> void:
	var g = _s.game
	if g == null or not _k.has("wheel"):
		return
	var live := _live()
	var armed: bool = Kit.truthy(api.inBand.call()) and g.phase == "spin"
	_k.rpm.text = "%d%%" % roundi(g.rpm * 100.0)
	_k.crank.disabled = not live or g.phase != "spin"
	_k.ign.disabled = not live or g.phase != "spin"
	_k.ign.text = "IGNITION LIT" if Kit.truthy(g.ignited) else "IGNITION"
	_k.brk.disabled = not live or g.phase != "ignited"
	_k.brk.text = "BREAKER CLOSED" if Kit.truthy(g.breaker) else "CLOSE BREAKER"
	if _k.get("armed") != armed:
		_k.armed = armed
		skin(_k.ign, BG if armed else PAPER, TECH if armed else Color.TRANSPARENT, TECH if armed else STEEL)
	_k.text.text = str(api.rotorText.call())
	_k.text.add_theme_color_override("font_color", HAZARD.lightened(0.3) if Kit.truthy(g.bad) else (TECH if armed or g.phase != "spin" else STEEL))
	_k.wheel.queue_redraw()
	_k.meter.queue_redraw()


func _draw_wheel(c: ModalView.Hot) -> void:
	var g = _s.game
	if g == null:
		return
	var o := c.size * 0.5
	var r := c.size.x * 0.5
	c.draw_circle(o, r, METAL, true, -1.0, true)
	c.draw_circle(o, r - 8.0, INK, true, -1.0, true)
	for i in int(g.n):
		var d := Vector2.UP.rotated(i / float(g.n) * TAU + g.angle)
		c.draw_line(o, o + d * (r - 8.0) * 0.86, STEEL, 4.0, true)
	c.draw_circle(o, r * 0.23, INK, true, -1.0, true)
	c.draw_circle(o, r * 0.2, AMBER, true, -1.0, true)
