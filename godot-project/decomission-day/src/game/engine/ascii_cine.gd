class_name AsciiCine
extends CanvasLayer

## Layar ASCII untuk cutscene cerita, di bawah HUD dan di atas dunia permainan.
## Aturan permainan tetap memegang waktu, dialog, dan skip; di sini hanya gambarnya.

const View = preload("res://src/scenes/cutscenes/ascii_view.gd")
const Cfg = preload("res://src/game/engine/cfg.gd")
const Dom = preload("res://src/game/engine/dom.gd")
const St = preload("res://src/game/rules/core/st.gd")
const BOOKS := {
	survival = preload("res://src/scenes/cutscenes/survival_sets.gd"),
	campaign = preload("res://src/scenes/cutscenes/campaign_sets.gd"),
	epilogue = preload("res://src/scenes/cutscenes/epilogue_sets.gd"),
}
const REVEAL_SEC := 1.3
const CUT_SEC := 0.5
## Lama huruf rontok saat kendali kembali ke pemain.
const LEAVE_SEC := 0.8
## Selama masih gelap, dunia di baliknya dan semua gambar berikutnya dirender sekali,
## jadi shader-nya sudah siap dan tidak tersendat di tengah cutscene.
const WARM_FRAMES := 6

static var _on: AsciiCine = null

var art: View
var _back := ColorRect.new()
var shot := ""
var _sets := {}
var _t := 0.0
var _sec := 8.0
var _expose := 0.0
var _dim := 1.0
var _open := 0.0
var _open_sec := REVEAL_SEC
var _gone := 0.0
var _gone_sec := 0.0
var _warm := WARM_FRAMES
var _first := 8.0
var _dark := false


static func on() -> bool:
	return is_instance_valid(_on) and _on._gone_sec == 0.0


static func current() -> String:
	return _on.shot if on() and _on._warm == 0 else ""


## Semua adegan satu cutscene disusun di awal supaya potongan gambarnya tidak tersendat.
static func start(book: String, shots: Array, sec: float) -> void:
	close()
	if Dom.over == null:
		return
	_on = AsciiCine.new()
	_on.layer = 5
	Dom.over.get_parent().add_child(_on)
	for s: String in shots:
		var set_ = BOOKS[book].new(_on.art.view)
		set_.build(s)
		set_.root.visible = false
		_on._sets[s] = set_
	_on._cut(shots[0], sec)
	_on._open_sec = REVEAL_SEC
	_on._first = sec


static func cut(to: String, sec: float) -> void:
	if on() and _on.shot != to:
		_on._cut(to, sec)


## Lama satu baris dialog tampil di layar.
static func say_sec(line) -> float:
	var d: Dictionary = Cfg.data.campaign.dialogue
	return str(line.get("text")).length() / maxf(1.0, d.cps) + d.holdSec


## Ganti gambar mengikuti baris dialog yang sedang diketik; lamanya mengikuti panjang teksnya,
## ditambah waktu tanpa dialog di extra.
static func cue(line, shots: Dictionary, lines: Dictionary, extra := {}) -> void:
	if line != null and on() and shots.has(line.get("key")):
		cut(shots[line.key], shot_sec(shots, lines, shots[line.key]) + extra.get(shots[line.key], 0.0))


static func shot_sec(shots: Dictionary, lines: Dictionary, shot_: String) -> float:
	var out := 0.6
	for key in shots:
		if shots[key] == shot_:
			out += say_sec(lines[key])
	return out


static func feed(key: String, v: Variant) -> void:
	if on():
		for s in _on._sets.values():
			s.feed[key] = v


## Digelapkan saat ada tulisan di atasnya.
static func dim(a: float) -> void:
	if on():
		_on._dim = a


## sec > 0: hurufnya rontok dan permainan muncul di baliknya.
static func close(sec := 0.0) -> void:
	if not is_instance_valid(_on):
		_on = null
		return
	if sec > 0.0 and _on._gone_sec == 0.0:
		_on._gone_sec = sec
		_on._back.hide()
		_on._world(true)
	elif sec <= 0.0:
		_on._world(true)
		_on.queue_free()
		_on = null


## Tutup kalau masih utuh; yang sedang rontok dibiarkan selesai.
static func drop() -> void:
	if on():
		close()


static func tick(dt: float) -> void:
	if is_instance_valid(_on):
		_on._step(dt)


func _init() -> void:
	_back.color = Color.BLACK
	_back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_back)
	art = View.new()
	art.rows = 72.0
	art.rate = 30.0
	art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(art)


func _exit_tree() -> void:
	_world(true)


func _world(shown: bool) -> void:
	if _dark == shown and get_viewport():
		_dark = not shown
		get_viewport().disable_3d = _dark


func _cut(to: String, sec: float) -> void:
	if _sets.has(shot):
		_sets[shot].root.visible = false
	shot = to
	_sets[to].root.visible = true
	_sets[to].cam.current = true
	_t = 0.0
	_sec = maxf(0.5, sec)
	_open = 0.0
	_open_sec = CUT_SEC
	_paint()


func _step(dt: float) -> void:
	if _warm > 0:
		_warm -= 1
		var names := _sets.keys()
		if _gone_sec > 0.0:
			_warm = 0
		elif _warm > 0:
			_cut(names[clampi(_warm - 1, 0, names.size() - 1)], _first)
			return
		else:
			_open_sec = REVEAL_SEC
			_world(false)
	_open += dt
	if not St.is_paused:
		_t += dt
	_expose = lerpf(_expose, _dim, 1.0 - exp(-dt * 3.0))
	if _gone_sec > 0.0:
		_gone += dt / _gone_sec
		art.set_gone(clampf(_gone, 0.0, 1.0))
		if _gone >= 1.0:
			close()
			return
	if art.due(dt):
		_paint()


func _paint() -> void:
	var u := minf(1.0, _t / _sec)
	var s = _sets[shot]
	s.update(_t, lerpf(u, smoothstep(0.0, 1.0, u), 0.6))
	art.set_label(s.label.left(ceili((_t - 0.5) * 14.0)) if _t > 0.5 else "", s.label_at, s.label_col)
	art.render(_expose, _open / _open_sec)
