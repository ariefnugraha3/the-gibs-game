class_name TouchControls
extends Control

## Kontrol sentuh mobile-first untuk HP/Tablet (Android, iOS, Web Mobile, & mode uji Desktop):
## - Stik kiri floating analog 360° (dengan follow-drag & cincin panduan halus)
## - Stik kanan dual-zone (geser tipis = bidik laser, geser lanjut = auto-fire, tap singkat = snap-fire)
## - Tombol aksi melengkung ergonomis dengan indikator cooldown/stok, safe area notch,
##   dan adaptasi otomatis untuk Stage 8 (kendaraan), Stage 10 (pesawat), cutscene, & modal.

const Modals = preload("res://src/game/engine/modals.gd")

signal dodge_pressed
signal melee_pressed
signal medkit_pressed
signal cycle_weapon_pressed
signal bomb_pressed
signal quick_fire_pressed
signal pause_pressed
signal skip_pressed

var move_vec := Vector2.ZERO
var aim_vec := Vector2.ZERO
var is_shooting := false

var _left_idx := -1
var _left_origin := Vector2.ZERO
var _left_knob := Vector2.ZERO
var _right_idx := -1
var _right_origin := Vector2.ZERO
var _right_knob := Vector2.ZERO
var _right_down_ms := 0
var _right_moved := 0.0
var _max_r := 76.0

var _btn_dodge: Button
var _btn_melee: Button
var _btn_medkit: Button
var _btn_bomb: Button
var _btn_pause: Button
var _btn_fs: Button
var _btn_skip: Button
var _action_btns: Array[Button] = []

var _aircraft_mode := false
var _cutscene_mode := false
var _allow_dodge := true
var _allow_melee := true
var _medkits := 0
var _hp_full := true
var _bombs := 0
var _dodge_ok := true
var _melee_ok := true
var _last_size := Vector2.ZERO


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_buttons()
	SceneRouter.touch_mode_changed.connect(_on_touch_changed)
	resized.connect(_layout_controls)
	_layout_controls()
	refresh_visibility()


func _exit_tree() -> void:
	if SceneRouter.touch_mode_changed.is_connected(_on_touch_changed):
		SceneRouter.touch_mode_changed.disconnect(_on_touch_changed)


func _on_touch_changed(_active: bool) -> void:
	_layout_controls()
	refresh_visibility()


func safe_insets() -> Vector4:
	return _safe_insets()


func _safe_insets() -> Vector4:
	# (left, top, right, bottom) dalam koordinat viewport
	var vp := get_viewport_rect().size
	if vp.x < 1.0 or vp.y < 1.0:
		return Vector4(16, 12, 16, 14)
	var win := DisplayServer.window_get_size()
	if win.x <= 0 or win.y <= 0:
		return Vector4(16, 12, 16, 14)
	var sa := DisplayServer.get_display_safe_area()
	if sa.size.x <= 0 or sa.size.y <= 0:
		return Vector4(16, 12, 16, 14)
	var sx := vp.x / float(win.x)
	var sy := vp.y / float(win.y)
	var l := maxf(16.0, float(sa.position.x) * sx + 8.0)
	var t := maxf(12.0, float(sa.position.y) * sy + 6.0)
	var r := maxf(16.0, float(win.x - sa.end.x) * sx + 8.0)
	var b := maxf(14.0, float(win.y - sa.end.y) * sy + 8.0)
	return Vector4(minf(l, 72.0), minf(t, 44.0), minf(r, 72.0), minf(b, 48.0))


func _build_buttons() -> void:
	var font := Pal.font_black()
	_btn_pause = _mk_btn("II", font, Color(0.08, 0.11, 0.15, 0.78), Pal.AMBER, 16, 10, func(): pause_pressed.emit())
	_btn_fs = _mk_btn("FULL", font, Color(0.08, 0.11, 0.15, 0.72), Pal.TECH, 11, 10, _toggle_fullscreen)
	_btn_skip = _mk_btn("SKIP ▸", font, Color(0.08, 0.11, 0.15, 0.85), Pal.AMBER, 15, 10, func(): skip_pressed.emit())
	_btn_skip.visible = false

	_btn_dodge = _mk_btn("DODGE", font, Color(0.07, 0.12, 0.16, 0.80), Pal.TECH, 15, 38, func(): dodge_pressed.emit())
	_btn_melee = _mk_btn("MELEE", font, Color(0.14, 0.09, 0.07, 0.80), Pal.AMBER, 15, 34, func(): melee_pressed.emit())
	_btn_medkit = _mk_btn("MED\n×0", font, Color(0.16, 0.07, 0.10, 0.80), Color("#ff6b81"), 13, 32, func(): medkit_pressed.emit())
	_btn_bomb = _mk_btn("BOMB\n×3", font, Color(0.18, 0.08, 0.05, 0.88), Pal.AMBER, 20, 58, func(): bomb_pressed.emit())
	_btn_bomb.visible = false

	_action_btns = [_btn_pause, _btn_fs, _btn_skip, _btn_dodge, _btn_melee, _btn_medkit, _btn_bomb]


func _mk_btn(txt: String, font: Font, bg: Color, border: Color, font_sz: int, radius: int, cb: Callable) -> Button:
	var b := Button.new()
	b.text = txt
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", font)
	b.add_theme_font_size_override("font_size", font_sz)
	b.add_theme_color_override("font_color", Pal.WHITE)
	b.add_theme_color_override("font_pressed_color", Pal.AMBER)
	for st in ["normal", "hover", "pressed"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = bg.lightened(0.22) if st == "pressed" else bg
		sb.border_color = border.lightened(0.25) if st == "pressed" else border
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(radius)
		b.add_theme_stylebox_override(st, sb)
	b.pressed.connect(cb)
	add_child(b)
	return b


func _toggle_fullscreen() -> void:
	if OS.get_name() == "Web":
		JavaScriptBridge.eval("(function(){try{if(!document.fullscreenElement){document.documentElement.requestFullscreen();}else{document.exitFullscreen();}}catch(e){}})()")
	else:
		var m := DisplayServer.window_get_mode()
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if m == DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN)


func _rest_left() -> Vector2:
	var vp := get_viewport_rect().size
	var sa := _safe_insets()
	var s := SceneRouter.touch_scale
	return Vector2(sa.x + 124.0 * s, vp.y - sa.w - 122.0 * s)


func _rest_right() -> Vector2:
	var vp := get_viewport_rect().size
	var sa := _safe_insets()
	var s := SceneRouter.touch_scale
	return Vector2(vp.x - sa.z - 126.0 * s, vp.y - sa.w - 122.0 * s)


func _layout_controls() -> void:
	var vp := get_viewport_rect().size
	if vp.x < 10.0 or vp.y < 10.0:
		return
	_last_size = vp
	var sa := _safe_insets()
	var s := SceneRouter.touch_scale
	_max_r = 74.0 * s

	# Pause & Fullscreen di pojok kanan atas
	_btn_pause.size = Vector2(54.0, 44.0)
	_btn_pause.position = Vector2(vp.x - sa.z - 54.0, sa.y + 4.0)
	_btn_fs.size = Vector2(54.0, 44.0)
	_btn_fs.position = Vector2(vp.x - sa.z - 116.0, sa.y + 4.0)

	# Skip di kanan bawah saat cutscene
	_btn_skip.size = Vector2(128.0, 48.0)
	_btn_skip.position = Vector2(vp.x - sa.z - 134.0, vp.y - sa.w - 64.0)

	# Busur ergonomis tombol aksi di sekeliling stik kanan (bebas tumpang tindih!)
	var rc := _rest_right()
	var d_sz := 74.0 * s
	var m_sz := 68.0 * s
	var k_sz := 64.0 * s
	_btn_dodge.size = Vector2(d_sz, d_sz)
	_btn_dodge.position = rc + Vector2(-156.0 * s, 14.0 * s) - _btn_dodge.size * 0.5

	_btn_melee.size = Vector2(m_sz, m_sz)
	_btn_melee.position = rc + Vector2(-132.0 * s, -94.0 * s) - _btn_melee.size * 0.5

	_btn_medkit.size = Vector2(k_sz, k_sz)
	_btn_medkit.position = rc + Vector2(-24.0 * s, -152.0 * s) - _btn_medkit.size * 0.5

	# Tombol BOMB besar khusus Stage 10 Air Strike tepat di posisi jempol kanan
	var b_sz := 114.0 * s
	_btn_bomb.size = Vector2(b_sz, b_sz)
	_btn_bomb.position = rc - _btn_bomb.size * 0.5
	queue_redraw()


func set_modes(aircraft: bool, cutscene: bool) -> void:
	var modal_up := is_instance_valid(Modals.cur)
	var want_on := SceneRouter.is_touch_active() and not GameState.is_paused and not GameState.is_game_over and not modal_up
	if _aircraft_mode == aircraft and _cutscene_mode == cutscene and visible == want_on:
		return
	_aircraft_mode = aircraft
	_cutscene_mode = cutscene
	refresh_visibility()


func sync_combat_state(allow_dodge: bool, allow_melee: bool, dodge_ok: bool, melee_ok: bool, medkits: int, hp_full: bool, bombs: int) -> void:
	var changed := (
		_allow_dodge != allow_dodge
		or _allow_melee != allow_melee
		or _dodge_ok != dodge_ok
		or _melee_ok != melee_ok
		or _medkits != medkits
		or _hp_full != hp_full
		or _bombs != bombs
	)
	if not changed:
		return
	_allow_dodge = allow_dodge
	_allow_melee = allow_melee
	_dodge_ok = dodge_ok
	_melee_ok = melee_ok
	_medkits = medkits
	_hp_full = hp_full
	_bombs = bombs
	_btn_medkit.text = "MED\n×%d" % medkits
	_btn_bomb.text = "BOMB\n×%d" % bombs
	_btn_dodge.modulate = Color(1, 1, 1, 1.0) if dodge_ok else Color(0.7, 0.7, 0.75, 0.48)
	_btn_melee.modulate = Color(1, 1, 1, 1.0) if melee_ok else Color(0.7, 0.7, 0.75, 0.48)
	_btn_medkit.modulate = Color(1, 1, 1, 1.0) if (medkits > 0 and not hp_full) else Color(0.7, 0.7, 0.75, 0.45)
	_btn_bomb.modulate = Color(1, 1, 1, 1.0) if bombs > 0 else Color(0.65, 0.65, 0.7, 0.45)
	_apply_button_visibility()


func refresh_visibility() -> void:
	var modal_up := is_instance_valid(Modals.cur)
	var on := SceneRouter.is_touch_active() and not GameState.is_paused and not GameState.is_game_over and not modal_up
	if visible != on:
		visible = on
		queue_redraw()
	if not on:
		if _left_idx != -1 or _right_idx != -1 or is_shooting or move_vec != Vector2.ZERO or aim_vec != Vector2.ZERO:
			_reset_sticks()
		return
	if _last_size != get_viewport_rect().size:
		_layout_controls()
	_apply_button_visibility()


func _apply_button_visibility() -> void:
	if not visible:
		return
	var combat := not _cutscene_mode and not _aircraft_mode
	_btn_pause.visible = not _cutscene_mode
	_btn_fs.visible = not _cutscene_mode and OS.get_name() == "Web"
	_btn_skip.visible = _cutscene_mode
	_btn_dodge.visible = combat and _allow_dodge
	_btn_melee.visible = combat and _allow_melee
	_btn_medkit.visible = combat
	_btn_bomb.visible = not _cutscene_mode and _aircraft_mode


func _reset_sticks() -> void:
	_left_idx = -1
	_right_idx = -1
	move_vec = Vector2.ZERO
	aim_vec = Vector2.ZERO
	is_shooting = false
	queue_redraw()


func _hits_ui_button(pos: Vector2) -> bool:
	for b in _action_btns:
		if b.visible and Rect2(b.position - Vector2(6, 6), b.size + Vector2(12, 12)).has_point(pos):
			return true
	var vp := get_viewport_rect().size
	var sa := _safe_insets()
	# Hormati zona tap slot senjata di bawah-tengah (agar tap ganti senjata tidak menggerakkan stik)
	if not _aircraft_mode and pos.y > vp.y - sa.w - 72.0 and absf(pos.x - vp.x * 0.5) < 146.0:
		return true
	return false


func _input(event: InputEvent) -> void:
	if not visible or _cutscene_mode or is_instance_valid(Modals.cur):
		return
	var sz := get_viewport_rect().size
	var top_guard := _safe_insets().y + 72.0
	if event is InputEventScreenTouch:
		var ev := event as InputEventScreenTouch
		if ev.pressed:
			if ev.position.y < top_guard or _hits_ui_button(ev.position):
				return
			# Separuh kiri (atau 65% kiri di Stage 10 pesawat) = Stik gerak floating
			var left_limit := sz.x * (0.65 if _aircraft_mode else 0.46)
			if ev.position.x < left_limit and _left_idx == -1:
				_left_idx = ev.index
				_left_origin = ev.position
				_left_knob = ev.position
				move_vec = Vector2.ZERO
				queue_redraw()
			elif not _aircraft_mode and ev.position.x >= left_limit and _right_idx == -1:
				_right_idx = ev.index
				_right_origin = ev.position
				_right_knob = ev.position
				_right_down_ms = Time.get_ticks_msec()
				_right_moved = 0.0
				aim_vec = Vector2.ZERO
				is_shooting = false
				queue_redraw()
		else:
			if ev.index == _left_idx:
				_left_idx = -1
				move_vec = Vector2.ZERO
				queue_redraw()
			elif ev.index == _right_idx:
				var held_ms := Time.get_ticks_msec() - _right_down_ms
				if held_ms < 230 and _right_moved < 18.0 and not is_shooting:
					quick_fire_pressed.emit()
				_right_idx = -1
				aim_vec = Vector2.ZERO
				is_shooting = false
				queue_redraw()
	elif event is InputEventScreenDrag:
		var dv := event as InputEventScreenDrag
		if dv.index == _left_idx:
			var delta := dv.position - _left_origin
			# Follow-drag halus bila jempol bergerak jauh melewati cincin luar
			if delta.length() > _max_r * 1.32:
				_left_origin = dv.position - delta.normalized() * (_max_r * 1.32)
				delta = dv.position - _left_origin
			var clamped := delta.limit_length(_max_r)
			_left_knob = _left_origin + clamped
			move_vec = clamped / _max_r
			queue_redraw()
		elif dv.index == _right_idx:
			var delta := dv.position - _right_origin
			_right_moved = maxf(_right_moved, delta.length())
			var clamped := delta.limit_length(_max_r)
			_right_knob = _right_origin + clamped
			var norm := clamped / _max_r
			var mag := norm.length()
			if mag > 0.10:
				aim_vec = norm
				is_shooting = mag > 0.24
			else:
				aim_vec = Vector2.ZERO
				is_shooting = false
			queue_redraw()


func _draw() -> void:
	if not visible or _cutscene_mode:
		return
	var r := _max_r
	var kr := 26.0 * SceneRouter.touch_scale

	# Stik kiri (Gerak)
	if _left_idx != -1:
		draw_circle(_left_origin, r, Color(0.04, 0.06, 0.09, 0.28))
		draw_arc(_left_origin, r, 0.0, TAU, 32, Color(Pal.AMBER, 0.62), 2.5, true)
		draw_line(_left_origin, _left_knob, Color(Pal.AMBER, 0.35), 2.0, true)
		draw_circle(_left_knob, kr, Color(Pal.AMBER, 0.72))
		draw_arc(_left_knob, kr, 0.0, TAU, 24, Color(1.0, 0.92, 0.75, 0.9), 2.0, true)
	else:
		var lc := _rest_left()
		draw_circle(lc, r * 0.92, Color(0.04, 0.06, 0.09, 0.18))
		draw_arc(lc, r * 0.92, 0.0, TAU, 28, Color(Pal.AMBER, 0.28), 2.0, true)
		draw_circle(lc, kr * 0.68, Color(Pal.AMBER, 0.22))

	# Stik kanan (Bidikan + Auto-Fire; disembunyikan di Stage 10 pesawat)
	if not _aircraft_mode:
		if _right_idx != -1:
			var col := Color("#ff6e2e") if is_shooting else Pal.TECH
			draw_circle(_right_origin, r, Color(0.04, 0.06, 0.09, 0.28))
			draw_arc(_right_origin, r, 0.0, TAU, 32, Color(col, 0.72), 2.5, true)
			# Cincin dalam ambang tembak (24%)
			draw_arc(_right_origin, r * 0.24, 0.0, TAU, 20, Color(col, 0.28), 1.2, true)
			draw_line(_right_origin, _right_knob, Color(col, 0.45), 2.0, true)
			draw_circle(_right_knob, kr, Color(col, 0.78))
			draw_arc(_right_knob, kr, 0.0, TAU, 24, Color(1.0, 0.95, 0.9, 0.9), 2.0, true)
		else:
			var rc := _rest_right()
			draw_circle(rc, r * 0.92, Color(0.04, 0.06, 0.09, 0.18))
			draw_arc(rc, r * 0.92, 0.0, TAU, 28, Color(Pal.TECH, 0.28), 2.0, true)
			# Simbol crosshair samar di pusat stik kanan
			var ch := 11.0 * SceneRouter.touch_scale
			draw_line(rc - Vector2(ch, 0), rc + Vector2(ch, 0), Color(Pal.TECH, 0.36), 2.0)
			draw_line(rc - Vector2(0, ch), rc + Vector2(0, ch), Color(Pal.TECH, 0.36), 2.0)
			draw_arc(rc, ch * 0.65, 0.0, TAU, 16, Color(Pal.TECH, 0.36), 1.5, true)
