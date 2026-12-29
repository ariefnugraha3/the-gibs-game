class_name Overlay
extends CanvasLayer

## Layar di atas permainan: loading, "Press Any Key", jeda, konsol cheat,
## Game Over / Stage Complete, dan kartu penutup epilog.

const Cheats = preload("res://src/game/rules/core/cheats.gd")
const Game = preload("res://src/game/rules/core/game.gd")
const Inp = preload("res://src/game/engine/inp.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const PauseMenu = preload("res://src/game/engine/pause_menu.gd")
const SceneMan = preload("res://src/game/rules/core/scene_man.gd")
const St = preload("res://src/game/rules/core/st.gd")

var _f_reg: Font
var _f_blk: Font

var _load: ColorRect
var _load_bar: ProgressBar
var _load_lbl: Label

var _prompt: ColorRect
var _prompt_title: Label
var _prompt_cta: Label
var _prompt_grid: GridContainer

var _pause: ColorRect
var _pause_pages: Dictionary = {}
var _pause_touch_row: HBoxContainer
var _pause_aim_btn: Button
var _pause_size_btn: Button
var _tut_title: Label
var _tut_grid: GridContainer
var _conf_lbl: Label
var _conf_act: Callable

var _rotate_guard: ColorRect
var _rotate_dismissed := false
var _rotate_paused := false

var _console: PanelContainer
var _con_in: LineEdit
var _con_fb: Label

var _over: ColorRect
var _go: Dictionary = {}
var _go_exit: Button

var _end_box: VBoxContainer
var _end: Array[Label] = []
var _end_obj: Label


func _ready() -> void:
	layer = 20
	_f_reg = Pal.font_regular()
	_f_blk = Pal.font_black()
	_build_ending()
	_build_over()
	_build_console()
	_build_pause()
	_build_prompt()
	_build_loading()
	_build_rotate_guard()
	get_viewport().size_changed.connect(_check_orientation)
	_check_orientation()


func _screen(col: Color) -> ColorRect:
	var r := ColorRect.new()
	r.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	r.color = col
	r.visible = false
	add_child(r)
	return r


func _center(parent: Control, sep := 12) -> VBoxContainer:
	var c := CenterContainer.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(c)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(v)
	return v


func _lbl(txt: String, sz: int, col: Color, black := true) -> Label:
	var l := Label.new()
	l.text = txt
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", _f_blk if black else _f_reg)
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.75))
	l.add_theme_constant_override("shadow_offset_y", 2)
	return l


func _btn(txt: String, cb: Callable, w := 240.0) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(w, 44)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", _f_blk)
	b.pressed.connect(func(): AudioManager.play_sfx("ui_click", 0.45); cb.call())
	return b


# --- loading ---

func _build_loading() -> void:
	_load = _screen(Color("#07090c"))
	var v := _center(_load, 14)
	_load_bar = ProgressBar.new()
	_load_bar.show_percentage = false
	_load_bar.custom_minimum_size = Vector2(340, 5)
	var bg := StyleBoxFlat.new(); bg.bg_color = Color(1, 1, 1, 0.09)
	var fg := StyleBoxFlat.new(); fg.bg_color = Pal.AMBER
	_load_bar.add_theme_stylebox_override("background", bg)
	_load_bar.add_theme_stylebox_override("fill", fg)
	v.add_child(_load_bar)
	_load_lbl = _lbl("Loading", 15, Color(0.72, 0.75, 0.78), false)
	v.add_child(_load_lbl)


func loading(on: bool) -> void:
	_load.visible = on
	if on:
		_load_bar.value = 0.0


func is_loading() -> bool:
	return _load != null and _load.visible


func loading_to(pct: float, label: String) -> void:
	_load_bar.value = pct
	_load_lbl.text = label


# --- tekan tombol apa pun ---

func _build_prompt() -> void:
	_prompt = _screen(Color(0.012, 0.018, 0.026, 0.8))
	_prompt.gui_input.connect(func(e: InputEvent):
		if (e is InputEventMouseButton or e is InputEventScreenTouch) and e.pressed:
			Inp.request_lock()
	)
	var v := _center(_prompt, 18)
	_prompt_title = _lbl("", 34, Pal.AMBER)
	v.add_child(_prompt_title)
	_prompt_grid = GridContainer.new()
	v.add_child(_prompt_grid)
	_prompt_cta = _lbl("", 16, Pal.WHITE, false)
	v.add_child(_prompt_cta)


func _fill_grid(g: GridContainer, rows: Array) -> void:
	for c in g.get_children():
		g.remove_child(c)
		c.queue_free()
	g.columns = 4
	g.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	g.add_theme_constant_override("h_separation", 18)
	g.add_theme_constant_override("v_separation", 10)
	var key_w := 108.0 if SceneRouter.is_touch_active() else 76.0
	for r in rows:
		var k := _lbl(r[0], 15, Pal.AMBER)
		k.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		k.custom_minimum_size = Vector2(key_w, 0)
		g.add_child(k)
		var d := _lbl(r[1], 15, Color(0.86, 0.88, 0.9), false)
		d.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		d.custom_minimum_size = Vector2(190, 0)
		g.add_child(d)


func start_prompt(rows: Array) -> void:
	_pause.visible = false
	_prompt.visible = true
	_prompt_grid.visible = rows.size() > 0
	_fill_grid(_prompt_grid, rows)
	var first := rows.size() > 0
	_prompt_title.text = "Press Any Key to Start the Action" if first else "Press Any Key to Continue"
	_prompt_cta.text = "Press any key or click to begin" if first else "Press any key or click to continue"
	if SceneRouter.is_touch_active():
		_prompt_title.text = "Tap to Start the Action" if first else "Tap to Continue"
		_prompt_cta.text = "Tap anywhere on the screen to begin" if first else "Tap anywhere to continue"


func hide_prompt() -> void:
	_prompt.visible = false


# --- jeda ---

func _build_pause() -> void:
	_pause = _screen(Color(0.012, 0.018, 0.026, 0.82))
	var main := _center(_pause)
	main.add_child(_lbl("PAUSED", 34, Pal.AMBER))
	main.add_child(_btn("Resume", func(): Inp.resume_from_pause()))
	main.add_child(_btn("Tutorial", func(): _page("tut")))
	_pause_touch_row = HBoxContainer.new()
	_pause_touch_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_pause_touch_row.add_theme_constant_override("separation", 10)
	_pause_aim_btn = _btn("Aim Assist: ON", func():
		SceneRouter.set_aim_assist(not SceneRouter.aim_assist)
		_sync_pause_touch()
	, 160.0)
	_pause_size_btn = _btn("Touch Size: M", func():
		var cur := SceneRouter.touch_scale
		var nxt := 1.0 if cur < 0.92 else (1.2 if cur < 1.1 else 0.85)
		SceneRouter.set_touch_scale(nxt)
		_sync_pause_touch()
	, 160.0)
	_pause_touch_row.add_child(_pause_aim_btn)
	_pause_touch_row.add_child(_pause_size_btn)
	_pause_touch_row.visible = false
	main.add_child(_pause_touch_row)
	main.add_child(_btn("Restart", func(): _confirm("Restart the game from the beginning?", func():
		PauseMenu.hide_pause_menu()
		Game.reset_game())))
	main.add_child(_btn("Exit", func(): _confirm("Exit to the main menu?", func(): SceneRouter.go_to_menu())))
	var tut := _center(_pause, 18)
	_tut_title = _lbl("HOW TO PLAY", 28, Pal.AMBER)
	tut.add_child(_tut_title)
	_tut_grid = GridContainer.new()
	tut.add_child(_tut_grid)
	var back := _btn("Back", func(): _page("main"))
	back.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	tut.add_child(back)
	var conf := _center(_pause, 18)
	_conf_lbl = _lbl("", 22, Pal.WHITE)
	conf.add_child(_conf_lbl)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	row.add_child(_btn("Yes", func(): _conf_act.call(), 140.0))
	row.add_child(_btn("No", func(): _page("main"), 140.0))
	conf.add_child(row)
	_pause_pages = {main = main.get_parent(), tut = tut.get_parent(), conf = conf.get_parent()}


func _page(k: String) -> void:
	for p in _pause_pages:
		_pause_pages[p].visible = p == k


func _confirm(text: String, act: Callable) -> void:
	_conf_lbl.text = text
	_conf_act = act
	_page("conf")


func _sync_pause_touch() -> void:
	if _pause_touch_row == null:
		return
	_pause_touch_row.visible = SceneRouter.is_touch_active() or SceneRouter.is_mobile_device()
	_pause_aim_btn.text = "Aim Assist: " + ("ON" if SceneRouter.aim_assist else "OFF")
	var sc := SceneRouter.touch_scale
	var sz_lbl := "S" if sc < 0.92 else ("L" if sc > 1.1 else "M")
	_pause_size_btn.text = "Touch Size: " + sz_lbl


func pause(on: bool, title: String, rows: Array) -> void:
	_pause.visible = on
	if on:
		_prompt.visible = false
		_tut_title.text = title
		_fill_grid(_tut_grid, rows)
		_sync_pause_touch()
		_page("main")


# --- konsol cheat ---

func _build_console() -> void:
	_console = PanelContainer.new()
	_console.anchor_left = 0.25; _console.anchor_right = 0.75
	_console.offset_top = 80
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.03, 0.04, 0.06, 0.94)
	sb.border_color = Pal.TECH
	sb.set_border_width_all(1)
	sb.set_content_margin_all(12)
	_console.add_theme_stylebox_override("panel", sb)
	_console.visible = false
	add_child(_console)
	var v := VBoxContainer.new()
	_console.add_child(v)
	_con_in = LineEdit.new()
	_con_in.placeholder_text = "Type a command (e.g. god-mode) then Enter — press ` to close"
	_con_in.add_theme_font_override("font", _f_reg)
	_con_in.text_changed.connect(func(t: String):
		if "`" in t:
			_con_in.text = t.replace("`", "")
	)
	_con_in.text_submitted.connect(func(t: String):
		_con_in.clear()
		Cheats.run_command(t.strip_edges())
		if console_open():
			_con_in.grab_focus.call_deferred()
	)
	v.add_child(_con_in)
	_con_fb = _lbl("", 13, Pal.TECH, false)
	_con_fb.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	v.add_child(_con_fb)


func console_open() -> bool:
	return _console.visible


func console(on: bool) -> void:
	if _console.visible == on:
		return
	_console.visible = on
	if on:
		St.set_paused(true)
		Inp.release_inputs()
		Inp.free_mouse()
		_con_in.clear()
		console_note("God mode: ON" if St.god_mode else "", true)
		_con_in.grab_focus.call_deferred()
	else:
		_con_in.release_focus()
		var sc = SceneMan.active_scene
		var modal_open: bool = PauseMenu.is_pause_menu_open() or PauseMenu.is_start_prompt_open() or is_loading() or Kit.truthy(St.is_game_over) or (sc != null and Kit.truthy(sc.shop_active()))
		if modal_open:
			St.set_paused(true)
			Inp.free_mouse()
		else:
			St.set_paused(false)
			Inp.grab_mouse()


func console_hide() -> void:
	_console.visible = false
	_con_in.release_focus()


func console_note(t: String, ok: bool) -> void:
	if _con_fb == null:
		return
	_con_fb.text = t
	_con_fb.modulate = Color("#7fe0a0") if ok else Color("#ff6b6b")


# --- game over / stage complete ---

func _build_over() -> void:
	_over = _screen(Color(0.59, 0.0, 0.0, 0.8))
	var v := _center(_over)
	for e in [["title", 46, Pal.WHITE], ["money", 22, Pal.AMBER], ["best", 18, Pal.WHITE], ["stats", 16, Color(0.86, 0.88, 0.9)], ["stage", 17, Pal.WHITE]]:
		var l := _lbl("", e[1], e[2], e[0] != "stats")
		v.add_child(l)
		_go[e[0]] = l
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 14)
	_go["primary"] = _btn("RESTART", func(): Game.activate_game_over_primary(), 200.0)
	_go_exit = _btn("EXIT TO MAIN MENU", func(): SceneRouter.go_to_menu(), 200.0)
	row.add_child(_go["primary"])
	row.add_child(_go_exit)
	v.add_child(row)


func show_game_over(o: Dictionary) -> void:
	_over.color = Color(0.0, 0.35, 0.12, 0.82) if o.won else Color(0.59, 0.0, 0.0, 0.8)
	_go.title.text = str(o.title)
	_go.money.text = "Money: %s" % Kit.s(o.score)
	_go.best.text = "Best: %s" % Kit.s(o.best)
	_go.stats.text = "Kills %s · Accuracy %s%%" % [Kit.s(o.kills), Kit.s(o.acc)]
	_go.stage.visible = o.summary
	_go.stage.text = "TOTAL TIME  %s\nLOOT BOXES DESTROYED  %s" % [o.time, Kit.s(o.loot)]
	_go.primary.text = str(o.label)
	_over.visible = true


func hide_game_over() -> void:
	_over.visible = false


# --- epilog ---

func _build_ending() -> void:
	var c := CenterContainer.new()
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(c)
	_end_box = VBoxContainer.new()
	_end_box.add_theme_constant_override("separation", 14)
	_end_box.modulate.a = 0.0
	_end_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.add_child(_end_box)
	for e in [[15, Pal.AMBER, true], [46, Pal.WHITE, true], [19, Color(0.86, 0.88, 0.9), false]]:
		var l := _lbl("", e[0], e[1], e[2])
		_end_box.add_child(l)
		_end.append(l)
	_end_obj = _lbl("", 18, Pal.AMBER)
	_end_obj.anchor_right = 1.0
	_end_obj.offset_top = 40
	add_child(_end_obj)


func ending_card(kicker: String, title: String, copy: String) -> void:
	_end[0].text = kicker
	_end[1].text = title
	_end[2].text = copy
	_end_box.modulate.a = 1.0 if title != "" else 0.0


func ending_alpha(a: float) -> void:
	_end_box.modulate.a = clampf(a, 0.0, 1.0)


func ending_objective(t: String) -> void:
	_end_obj.text = t


# --- penjaga orientasi portrait -> landscape (khusus perangkat mobile) ---

func _build_rotate_guard() -> void:
	_rotate_guard = _screen(Color(0.02, 0.028, 0.044, 0.96))
	var v := _center(_rotate_guard, 16)
	var icon := _RotateIcon.new()
	icon.custom_minimum_size = Vector2(120, 84)
	icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(icon)
	v.add_child(_lbl("ROTATE DEVICE TO LANDSCAPE", 26, Pal.AMBER))
	var sub := _lbl("Decommission Day is built for horizontal gameplay.\nTurn your phone sideways for the best controls.", 16, Color(0.84, 0.88, 0.92), false)
	v.add_child(sub)
	var btn_skip := _btn("Continue Anyway", func():
		_rotate_dismissed = true
		_rotate_guard.visible = false
		_resume_after_rotate()
	, 200.0)
	btn_skip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	v.add_child(btn_skip)


func _check_orientation() -> void:
	if _rotate_guard == null:
		return
	var vp := get_viewport().get_visible_rect().size
	var portrait := SceneRouter.is_mobile_device() and vp.x > 1.0 and vp.y > 1.0 and vp.x < vp.y
	if portrait:
		if not _rotate_dismissed:
			_rotate_guard.visible = true
			if not St.is_paused and not St.is_game_over and not is_loading() and not St.cinematic_active:
				_rotate_paused = true
				St.set_paused(true)
				Inp.release_inputs()
	else:
		_rotate_dismissed = false
		_rotate_guard.visible = false
		_resume_after_rotate()


func _resume_after_rotate() -> void:
	if not _rotate_paused:
		return
	_rotate_paused = false
	var sc = SceneMan.active_scene
	var busy: bool = PauseMenu.is_pause_menu_open() or PauseMenu.is_start_prompt_open() or is_loading() or Kit.truthy(St.is_game_over) or console_open() or (sc != null and Kit.truthy(sc.shop_active()))
	if not busy:
		St.set_paused(false)


class _RotateIcon extends Control:
	func _draw() -> void:
		var c := size * 0.5
		# Ponsel posisi potret (samar)
		draw_rect(Rect2(c.x - 42, c.y - 26, 26, 48), Color(1, 1, 1, 0.16), false, 2.0)
		# Panah putar
		draw_arc(c + Vector2(0, -4), 22.0, -PI * 0.72, -PI * 0.15, 16, Pal.AMBER, 2.5, true)
		var tip := c + Vector2(0, -4) + Vector2.from_angle(-PI * 0.15) * 22.0
		draw_line(tip, tip + Vector2(-7, -3), Pal.AMBER, 2.5, true)
		draw_line(tip, tip + Vector2(-1, -8), Pal.AMBER, 2.5, true)
		# Ponsel posisi landscape (terang)
		draw_rect(Rect2(c.x + 2, c.y - 10, 50, 30), Color(Pal.TECH, 0.2), true)
		draw_rect(Rect2(c.x + 2, c.y - 10, 50, 30), Pal.TECH, false, 2.5)
		draw_circle(Vector2(c.x + 46, c.y + 5), 2.5, Pal.AMBER)
