extends "res://src/game/engine/modal_view.gd"

## ICE BREACH: papan sirkuit 5x5 yang diputar sampai arus masuk mencapai inti data.

const Kit = preload("res://src/game/engine/kit.gd")
const ModalView = preload("res://src/game/engine/modal_view.gd")

const BOARD := 430.0
const RAIL := 40.0
const TURN_SEC := 0.12

var _banner: Label
var _tiles: Array[ModalView.Hot] = []
var _ang: Array[float] = []
var _port: ModalView.Hot
var _core: ModalView.Hot
var _bar: ColorRect
var _state: Label
var _abort: Button
var _s := {}


func build() -> void:
	_s = api.state.call()
	var n := int(_s.size)
	var v := panel(800)
	header(v, "ICE BREACH", str(api.head))
	gap(v, 12)
	_banner = txt("Connect the ingress to the data core.", 18)
	_banner.custom_minimum_size.y = 24
	v.add_child(_banner)
	gap(v, 16)
	var cc := CenterContainer.new()
	v.add_child(cc)
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 8)
	cc.add_child(cv)
	var ends := row(cv)
	ends.add_child(fill(txt("INGRESS", 14, AMBER)))
	ends.add_child(txt("DATA CORE", 14))
	var body := row(cv, 0)
	_port = hot(Vector2(RAIL, BOARD), _draw_lead.bind(true))
	_port.off = true
	body.add_child(_port)
	var g := GridContainer.new()
	g.columns = n
	g.add_theme_constant_override("h_separation", 2)
	g.add_theme_constant_override("v_separation", 2)
	var back := PanelContainer.new()
	back.add_theme_stylebox_override("panel", flat(METAL, METAL, 1, Vector2(1, 1)))
	back.add_child(g)
	body.add_child(back)
	var side := (BOARD - 2.0 - 2.0 * (n - 1)) / n
	for t: Dictionary in _s.tiles:
		var i := int(t.i)
		_ang.append(float(t.spin) * PI * 0.5)
		var h := hot(Vector2(side, side), _draw_tile.bind(i), func(d: int): api.turn.call(float(i), float(d)))
		h.off = not t.mask
		_tiles.append(h)
		g.add_child(h)
	_core = hot(Vector2(RAIL, BOARD), _draw_lead.bind(false))
	_core.off = true
	body.add_child(_core)
	gap(v, 16)
	rule(v)
	gap(v, 14)
	var foot := row(v, 32)
	var tr := VBoxContainer.new()
	tr.custom_minimum_size.x = 280
	tr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foot.add_child(tr)
	var th := row(tr)
	th.add_child(fill(txt("ICE TRACE", 14)))
	_state = txt("ACTIVE", 14)
	th.add_child(_state)
	var shell := ColorRect.new()
	shell.color = METAL
	shell.custom_minimum_size.y = 4
	tr.add_child(shell)
	_bar = ColorRect.new()
	_bar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shell.add_child(_bar)
	foot.add_child(fill(Control.new()))
	_abort = btn("ABORT", func(): api.abort.call())
	foot.add_child(_abort)
	_tiles[n * ((n - 1) >> 1)].grab_focus.call_deferred()


func refresh(what := "") -> void:
	_s = api.state.call()
	var k: float = clampf(_s.traceLeft / _s.traceMax, 0.0, 1.0) if _s.traceMax > 0.0 else 0.0
	_bar.anchor_right = k
	_bar.color = HAZARD if k < 0.25 else TECH
	_state.text = "DISCONNECTED" if _s.phase == "won" else ("DETECTED" if _s.phase == "lost" else ("CRITICAL" if k < 0.25 else "ACTIVE"))
	if what != "trace":
		for t in _tiles:
			t.queue_redraw()
		_core.queue_redraw()


func banner(text: String, cls: String) -> void:
	_banner.text = text
	_banner.add_theme_color_override("font_color", TECH if cls == "ok" else HAZARD.lightened(0.3))
	_abort.disabled = true
	for t in _tiles:
		t.off = true


func _process(dt: float) -> void:
	for i in _tiles.size():
		var want := float(_s.tiles[i].spin) * PI * 0.5
		if _ang[i] != want:
			_ang[i] = move_toward(_ang[i], want, maxf(absf(want - _ang[i]) * 0.2, dt / TURN_SEC * PI * 0.5))
			_tiles[i].queue_redraw()


func _draw_tile(c: ModalView.Hot, i: int) -> void:
	var t: Dictionary = _s.tiles[i]
	var mask := int(t.mask)
	c.draw_rect(Rect2(Vector2.ZERO, c.size), Color("#1c1c1f") if mask == 0 else (METAL.darkened(0.2) if c.over and not c.off else INK))
	var mid := c.size * 0.5
	var u := c.size.x / 100.0
	if mask == 0:
		c.draw_rect(Rect2(mid - Vector2(4, 4) * u, Vector2(8, 8) * u), METAL)
		return
	var col := AMBER if t.on else STEEL
	for d in 4:
		if mask & (1 << d):
			c.draw_line(mid, mid + Vector2.UP.rotated(d * PI * 0.5 + _ang[i]) * 50.0 * u, col, 6.0 * u, true)
	c.draw_circle(mid, 8.5 * u, col, true, -1.0, true)
	if not t.on:
		c.draw_circle(mid, 5.5 * u, INK, true, -1.0, true)


func _draw_lead(c: ModalView.Hot, port: bool) -> void:
	var on: bool = port or Kit.truthy(_s.solved)
	var col := AMBER if on else STEEL
	var y := c.size.y * 0.5
	var x := 0.0 if port else c.size.x - 16.0
	c.draw_rect(Rect2(x, y - 8, 16, 16), col if on else BG)
	c.draw_rect(Rect2(x + 1, y - 7, 14, 14), col, false, 2.0)
	c.draw_rect(Rect2(16.0 if port else 0.0, y - 3, c.size.x - 16.0, 6), col)
