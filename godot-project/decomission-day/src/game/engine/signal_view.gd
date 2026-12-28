extends "res://src/game/engine/modal_view.gd"

## SIGNAL TRACE: kunci tiap pembawa sinyal saat kursornya berada di jendela tangkap.

const Kit = preload("res://src/game/engine/kit.gd")
const ModalView = preload("res://src/game/engine/modal_view.gd")

var _banner: Label
var _rows: Array = []
var _bar: ColorRect
var _state: Label
var _lock: Button
var _abort: Button
var _s := {}


func build() -> void:
	_s = api.state.call()
	var v := panel(880)
	header(v, "SIGNAL TRACE", str(api.head))
	gap(v, 16)
	_banner = txt(str(api.sub), 18)
	_banner.custom_minimum_size.y = 48
	v.add_child(_banner)
	gap(v, 8)
	var cols := row(v, 20)
	for e in [["CARRIER", 88.0, 0], ["CAPTURE WINDOW", 0.0, 0], ["STATE", 96.0, 2]]:
		var l := txt(e[0], 12, STEEL)
		l.horizontal_alignment = e[2]
		l.custom_minimum_size.x = e[1]
		cols.add_child(l if e[1] > 0.0 else fill(l))
	gap(v, 10)
	for i in (_s.game.channels as Array).size():
		var h := hot(Vector2(880, 76), _draw_row.bind(i), func(_d): if int(api.state.call().active) == i: api.lock.call())
		_rows.append(h)
		v.add_child(h)
	gap(v, 28)
	rule(v)
	gap(v, 20)
	var foot := row(v)
	var tm := fill(VBoxContainer.new()) as VBoxContainer
	tm.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	foot.add_child(tm)
	var th := row(tm)
	th.add_child(fill(txt("TRACE INTEGRITY", 12, STEEL)))
	_state = txt("", 12, STEEL)
	th.add_child(_state)
	var shell := ColorRect.new()
	shell.color = METAL
	shell.custom_minimum_size.y = 6
	tm.add_child(shell)
	_bar = ColorRect.new()
	_bar.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shell.add_child(_bar)
	_lock = btn("LOCK SIGNAL", func(): api.lock.call(), 16, Vector2(172, 48))
	skin(_lock, BG, AMBER, AMBER)
	foot.add_child(_lock)
	_abort = btn("ABORT", func(): api.abort.call(), 16, Vector2(96, 48))
	foot.add_child(_abort)


func refresh(_what := "") -> void:
	_s = api.state.call()
	var g = _s.game
	if g == null:
		return
	var play: bool = _s.phase == "play" and not Kit.truthy(g.solved) and not Kit.truthy(g.failed)
	var k: float = clampf(g.left / g.max, 0.0, 1.0) if g.max > 0.0 else 0.0
	_bar.anchor_right = k
	_bar.color = HAZARD if k < 0.25 else TECH
	_state.text = "SECURED" if Kit.truthy(g.solved) else ("DETECTED" if Kit.truthy(g.failed) else ("CRITICAL" if k < 0.25 else "TRACING"))
	_lock.disabled = not play
	_abort.disabled = not play
	for i in _rows.size():
		_rows[i].off = not play or i != int(g.active)
		_rows[i].queue_redraw()


func banner(text: String, cls: String) -> void:
	_banner.text = text
	_banner.add_theme_color_override("font_color", TECH if cls == "ok" else (HAZARD.lightened(0.3) if cls == "bad" else PAPER))


func _draw_row(c: ModalView.Hot, i: int) -> void:
	var g = _s.game
	if g == null:
		return
	var ch: Dictionary = g.channels[i]
	var play: bool = _s.phase == "play" and not Kit.truthy(g.solved) and not Kit.truthy(g.failed)
	var active: bool = play and i == int(g.active)
	var locked := Kit.truthy(ch.locked)
	var y := c.size.y * 0.5
	if active:
		c.draw_rect(Rect2(Vector2.ZERO, c.size), INK)
		c.draw_rect(Rect2(0, 0, 3, c.size.y), AMBER)
	c.draw_rect(Rect2(0, c.size.y - 1, c.size.x, 1), METAL)
	var col := TECH if locked else (PAPER if active else STEEL)
	text_at(c, "CH %02d" % (i + 1), Vector2(16, y), 18, col, HORIZONTAL_ALIGNMENT_LEFT)
	text_at(c, "LOCKED" if locked else ("ACTIVE" if active else ("QUEUED" if play else "OFFLINE")), Vector2(c.size.x - 16, y), 14, AMBER if active else col, HORIZONTAL_ALIGNMENT_RIGHT)
	var x0 := 108.0
	var w := c.size.x - 116.0 - x0
	var edge := TECH if locked else (AMBER if active else STEEL)
	for win: Dictionary in api.windows.call(ch.target, g.tolerance):
		var r := Rect2(x0 + win.left * w, y - 14, win.width * w, 28)
		c.draw_rect(r, METAL)
		c.draw_rect(Rect2(r.position, Vector2(2, 28)), edge)
		c.draw_rect(Rect2(r.position + Vector2(r.size.x - 2, 0), Vector2(2, 28)), edge)
	c.draw_rect(Rect2(x0 + clampf(ch.phase, 0.0, 1.0) * w - 2.0, y - 17, 4, 34), col)
