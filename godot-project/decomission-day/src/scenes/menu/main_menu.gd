extends Control

## Menu Utama Decommission Day (PC Desktop + Android/iOS Mobile Ready):
## Latar skyline Jakarta 2045 parallax 3-lapis + Monas, logo distressed,
## navigasi Start / Settings (Quality, Music, SFX, Touch Mode) / Achievements / Credits / Exit,
## serta pilih Mode & Difficulty dengan prompt Continue Campaign.

const MENU_CREDITS := [
	["Created & Directed by", "Sunday Afternoon Games"],
	["Engine", "Godot Engine 4.7"],
	["Visuals", "Original Procedural 3D"],
	["Audio", "Royalty-Free Sources"],
	["Typeface", "Gasalt & Courier Prime"],
	["Special Thanks", "The Playtesters"],
]

var _sky_ctrl: _JakartaSkyline
var _main_panel: VBoxContainer
var _settings_panel: PanelContainer
var _achievements_panel: PanelContainer
var _credits_panel: PanelContainer
var _mode_panel: Control
var _continue_overlay: ColorRect

var _diff := "normal"
var _diff_note_lbl: Label
var _diff_btns: Dictionary = {}
var _q_btns: Dictionary = {}
var _input_btns: Dictionary = {}
var _assist_btns: Dictionary = {}
var _tscale_btns: Dictionary = {}
var _ach_list: VBoxContainer
var _ach_summary: Label
var _cp_lbl: Label
var _cp_stage := 0


func _ready() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	_diff = SaveSystem.get_difficulty()
	_build_ui()
	AudioManager.start_menu_music()


func _process(_dt: float) -> void:
	if _sky_ctrl and not SceneRouter.is_touch_active():
		var vp := get_viewport_rect().size
		if vp.x > 1.0 and vp.y > 1.0:
			var m := get_viewport().get_mouse_position()
			var norm := Vector2((m.x / vp.x) - 0.5, (m.y / vp.y) - 0.5)
			_sky_ctrl.set_parallax(norm)


func _build_ui() -> void:
	var f_blk := Pal.font_black()
	var f_reg := Pal.font_regular()

	var bg := ColorRect.new(); bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	bg.color = Color.html("#0a0c0f"); add_child(bg)

	_sky_ctrl = _JakartaSkyline.new(); _sky_ctrl.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	add_child(_sky_ctrl)

	# --- Main Menu ---
	_main_panel = VBoxContainer.new()
	_main_panel.anchor_top = 0.14; _main_panel.anchor_bottom = 0.92
	_main_panel.offset_left = 72; _main_panel.offset_right = 520
	_main_panel.add_theme_constant_override("separation", 14)
	add_child(_main_panel)

	var logo_tex_path := "res://assets/images/decommission-day-logo-distressed-transparent.png"
	if ResourceLoader.exists(logo_tex_path):
		var tex := load(logo_tex_path)
		if tex is Texture2D:
			var logo := TextureRect.new()
			logo.texture = tex
			logo.expand_mode = TextureRect.EXPAND_FIT_WIDTH_PROPORTIONAL
			logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			logo.custom_minimum_size = Vector2(440, 145)
			_main_panel.add_child(logo)
	else:
		var t_lbl := _lbl("DECOMMISSION DAY", 44, Pal.AMBER, f_blk)
		_main_panel.add_child(t_lbl)

	var nav := VBoxContainer.new(); nav.add_theme_constant_override("separation", 10)
	_main_panel.add_child(nav)
	for entry in [
		["Start Game", _open_mode_select],
		["Settings", func(): _show_sub(_settings_panel)],
		["Achievements", func(): _refresh_achievements(); _show_sub(_achievements_panel)],
		["Credits", func(): _show_sub(_credits_panel)],
		["Exit", func(): get_tree().quit()],
	]:
		var b := _nav_btn(entry[0], f_blk, entry[1])
		if OS.get_name() in ["Android", "iOS", "Web"] and entry[0] == "Exit":
			b.visible = false
		nav.add_child(b)

	var stamp := _lbl("DESKTOP, MOBILE & WEB EDITION · BUILD GODOT 4.7", 12, Pal.STEEL, f_reg)
	stamp.anchor_top = 1.0; stamp.anchor_bottom = 1.0; stamp.offset_left = 72; stamp.offset_top = -34; stamp.offset_bottom = -12
	add_child(stamp)

	_build_settings_panel(f_blk, f_reg)
	_build_achievements_panel(f_blk, f_reg)
	_build_credits_panel(f_blk, f_reg)
	_build_mode_panel(f_blk, f_reg)
	_build_continue_prompt(f_blk, f_reg)


func _build_settings_panel(f_blk: Font, f_reg: Font) -> void:
	_settings_panel = _modal_panel(580, 560)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 10)
	var m := MarginContainer.new(); _pad(m, 20); _settings_panel.add_child(m); m.add_child(v)
	v.add_child(_lbl("SETTINGS", 26, Pal.AMBER, f_blk))

	v.add_child(_lbl("GRAPHICS QUALITY", 13, Pal.STEEL, f_blk))
	var qrow := HBoxContainer.new(); qrow.add_theme_constant_override("separation", 6); v.add_child(qrow)
	for idx in range(SceneRouter.QUALITY_TIERS.size() - 1, -1, -1):
		var q: Dictionary = SceneRouter.QUALITY_TIERS[idx]
		var b := Button.new(); b.text = str(q["name"]); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 36); b.add_theme_font_override("font", f_blk)
		var tier_i := idx
		b.pressed.connect(func(): SceneRouter.apply_quality_tier(tier_i); _refresh_settings())
		qrow.add_child(b); _q_btns[idx] = b

	v.add_child(_lbl("CONTROLS MODE", 13, Pal.STEEL, f_blk))
	var irow := HBoxContainer.new(); irow.add_theme_constant_override("separation", 6); v.add_child(irow)
	for pair in [["auto", "Auto"], ["desktop", "Desktop"], ["touch", "Mobile Touch"]]:
		var b := Button.new(); b.text = pair[1]; b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 36); b.add_theme_font_override("font", f_blk)
		var mode_k: String = pair[0]
		b.pressed.connect(func(): SceneRouter.set_input_mode(mode_k); _refresh_settings())
		irow.add_child(b); _input_btns[mode_k] = b

	var mob_row := HBoxContainer.new(); mob_row.add_theme_constant_override("separation", 14); v.add_child(mob_row)
	var av := VBoxContainer.new(); av.size_flags_horizontal = Control.SIZE_EXPAND_FILL; av.add_theme_constant_override("separation", 4); mob_row.add_child(av)
	av.add_child(_lbl("MOBILE AIM ASSIST", 13, Pal.STEEL, f_blk))
	var arow := HBoxContainer.new(); arow.add_theme_constant_override("separation", 6); av.add_child(arow)
	for pair in [[true, "On"], [false, "Off"]]:
		var b := Button.new(); b.text = pair[1]; b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 34); b.add_theme_font_override("font", f_blk)
		var on_v: bool = pair[0]
		b.pressed.connect(func(): SceneRouter.set_aim_assist(on_v); _refresh_settings())
		arow.add_child(b); _assist_btns[on_v] = b

	var sv := VBoxContainer.new(); sv.size_flags_horizontal = Control.SIZE_EXPAND_FILL; sv.add_theme_constant_override("separation", 4); mob_row.add_child(sv)
	sv.add_child(_lbl("TOUCH SIZE", 13, Pal.STEEL, f_blk))
	var srow := HBoxContainer.new(); srow.add_theme_constant_override("separation", 6); sv.add_child(srow)
	for pair in [[0.85, "Small"], [1.0, "Normal"], [1.2, "Large"]]:
		var b := Button.new(); b.text = pair[1]; b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 34); b.add_theme_font_override("font", f_blk)
		var sc_v: float = pair[0]
		b.pressed.connect(func(): SceneRouter.set_touch_scale(sc_v); _refresh_settings())
		srow.add_child(b); _tscale_btns[sc_v] = b

	v.add_child(_lbl("MUSIC VOLUME", 13, Pal.STEEL, f_blk))
	var ms := HSlider.new(); ms.min_value = 0.0; ms.max_value = 1.0; ms.step = 0.05; ms.value = AudioManager.music_vol
	ms.value_changed.connect(func(val: float): AudioManager.set_music_volume(val))
	v.add_child(ms)

	v.add_child(_lbl("EFFECTS VOLUME", 13, Pal.STEEL, f_blk))
	var ss := HSlider.new(); ss.min_value = 0.0; ss.max_value = 1.0; ss.step = 0.05; ss.value = AudioManager.sfx_vol
	ss.value_changed.connect(func(val: float): AudioManager.set_sfx_volume(val))
	v.add_child(ss)

	var sp := Control.new(); sp.size_flags_vertical = Control.SIZE_EXPAND_FILL; v.add_child(sp)
	var back := Button.new(); back.text = "BACK"; back.custom_minimum_size = Vector2(140, 40)
	back.add_theme_font_override("font", f_blk); back.pressed.connect(_back_to_main)
	v.add_child(back)
	_refresh_settings()


func _refresh_settings() -> void:
	for k in _q_btns.keys():
		(_q_btns[k] as Button).modulate = Pal.AMBER if int(k) == SceneRouter.quality_tier else Pal.WHITE
	for k in _input_btns.keys():
		(_input_btns[k] as Button).modulate = Pal.AMBER if str(k) == SceneRouter.input_mode else Pal.WHITE
	for k in _assist_btns.keys():
		(_assist_btns[k] as Button).modulate = Pal.AMBER if bool(k) == SceneRouter.aim_assist else Pal.WHITE
	for k in _tscale_btns.keys():
		(_tscale_btns[k] as Button).modulate = Pal.AMBER if absf(float(k) - SceneRouter.touch_scale) < 0.05 else Pal.WHITE


func _build_achievements_panel(f_blk: Font, f_reg: Font) -> void:
	_achievements_panel = _modal_panel(680, 480)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 10)
	var m := MarginContainer.new(); _pad(m, 22); _achievements_panel.add_child(m); m.add_child(v)
	var top := HBoxContainer.new(); v.add_child(top)
	top.add_child(_lbl("ACHIEVEMENTS", 26, Pal.AMBER, f_blk))
	var sp := Control.new(); sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL; top.add_child(sp)
	_ach_summary = _lbl("0 / 16", 16, Pal.TECH, f_blk); top.add_child(_ach_summary)

	var scroll := ScrollContainer.new(); scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL; v.add_child(scroll)
	_ach_list = VBoxContainer.new(); _ach_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_ach_list.add_theme_constant_override("separation", 8); scroll.add_child(_ach_list)

	var back := Button.new(); back.text = "BACK"; back.custom_minimum_size = Vector2(140, 40)
	back.add_theme_font_override("font", f_blk); back.pressed.connect(_back_to_main)
	v.add_child(back)


func _refresh_achievements() -> void:
	for ch in _ach_list.get_children():
		ch.queue_free()
	var items := AchievementManager.view()
	var unlocked_cnt := 0
	for a in items:
		var un := int(a["unlocked_at"]) > 0
		if un:
			unlocked_cnt += 1
		var p := PanelContainer.new()
		var sb := StyleBoxFlat.new(); sb.bg_color = Color.html("#151c22") if un else Color.html("#0e1116")
		sb.border_color = Pal.AMBER if un else Pal.GUNMETAL; sb.set_border_width_all(1)
		p.add_theme_stylebox_override("panel", sb)
		var pm := MarginContainer.new(); _pad(pm, 10); p.add_child(pm)
		var row := HBoxContainer.new(); pm.add_child(row)
		var info := VBoxContainer.new(); info.size_flags_horizontal = Control.SIZE_EXPAND_FILL; row.add_child(info)
		info.add_child(_lbl(str(a["name"]), 16, Pal.AMBER if un else Pal.WHITE, Pal.font_black()))
		info.add_child(_lbl(str(a["description"]), 13, Pal.STEEL, Pal.font_regular()))
		var st_txt := "UNLOCKED" if un else ("%d / %d" % [int(a["progress"]), int(a["goal"])] if int(a["goal"]) > 0 else "LOCKED")
		row.add_child(_lbl(st_txt, 14, Pal.TECH if un else Pal.STEEL, Pal.font_black()))
		_ach_list.add_child(p)
	_ach_summary.text = "%d / %d unlocked" % [unlocked_cnt, items.size()]


func _build_credits_panel(f_blk: Font, f_reg: Font) -> void:
	_credits_panel = _modal_panel(520, 380)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 10)
	var m := MarginContainer.new(); _pad(m, 22); _credits_panel.add_child(m); m.add_child(v)
	v.add_child(_lbl("CREDITS", 26, Pal.AMBER, f_blk))
	for row_data in MENU_CREDITS:
		var h := HBoxContainer.new(); v.add_child(h)
		h.add_child(_lbl(row_data[0], 15, Pal.STEEL, f_reg))
		var sp := Control.new(); sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(sp)
		h.add_child(_lbl(row_data[1], 15, Pal.WHITE, f_blk))
	var sp2 := Control.new(); sp2.size_flags_vertical = Control.SIZE_EXPAND_FILL; v.add_child(sp2)
	v.add_child(_lbl("MADE IN INDONESIA", 14, Pal.AMBER, f_blk))
	var back := Button.new(); back.text = "BACK"; back.custom_minimum_size = Vector2(140, 40)
	back.add_theme_font_override("font", f_blk); back.pressed.connect(_back_to_main)
	v.add_child(back)


func _build_mode_panel(f_blk: Font, f_reg: Font) -> void:
	_mode_panel = Control.new(); _mode_panel.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_mode_panel.visible = false; add_child(_mode_panel)
	var v := VBoxContainer.new()
	v.anchor_top = 0.14; v.anchor_bottom = 0.90; v.offset_left = 72; v.offset_right = 540
	v.add_theme_constant_override("separation", 14)
	_mode_panel.add_child(v)

	v.add_child(_lbl("SELECT OPERATION", 32, Pal.AMBER, f_blk))
	v.add_child(_lbl("DIFFICULTY", 13, Pal.STEEL, f_blk))
	var drow := HBoxContainer.new(); drow.add_theme_constant_override("separation", 8); v.add_child(drow)
	for d in ["easy", "normal", "hard"]:
		var b := Button.new(); b.text = d.capitalize(); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 38); b.add_theme_font_override("font", f_blk)
		var dk: String = d
		b.pressed.connect(func(): _diff = dk; GameState.set_difficulty(dk); _refresh_diff())
		drow.add_child(b); _diff_btns[dk] = b
	_diff_note_lbl = _lbl("", 13, Pal.WHITE, f_reg); v.add_child(_diff_note_lbl)
	_refresh_diff()

	var surv_b := _nav_btn("Survival\nEndless waves. Keep the Monument standing.", f_blk, func():
		GameState.set_difficulty(_diff)
		SceneRouter.start_game("survival", 1)
	)
	surv_b.custom_minimum_size = Vector2(0, 74)
	v.add_child(surv_b)

	var camp_b := _nav_btn("Campaign\nRobot AI rules Indonesia. Major Gibran must stop it.", f_blk, func():
		GameState.set_difficulty(_diff)
		var saved := SaveSystem.load_campaign_stage()
		if saved > 1:
			_cp_stage = saved
			_cp_lbl.text = "You have a saved campaign at Stage %d. Continue?" % saved
			_continue_overlay.visible = true
		else:
			SceneRouter.start_game("campaign", 1)
	)
	camp_b.custom_minimum_size = Vector2(0, 74)
	v.add_child(camp_b)

	var back := Button.new(); back.text = "BACK"; back.custom_minimum_size = Vector2(140, 42)
	back.add_theme_font_override("font", f_blk); back.pressed.connect(_back_to_main)
	v.add_child(back)


func _build_continue_prompt(f_blk: Font, f_reg: Font) -> void:
	_continue_overlay = ColorRect.new(); _continue_overlay.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_continue_overlay.color = Color(0.02, 0.03, 0.04, 0.84); _continue_overlay.visible = false
	add_child(_continue_overlay)
	var cc := CenterContainer.new(); cc.set_anchors_and_offsets_preset(PRESET_FULL_RECT); _continue_overlay.add_child(cc)
	var p := PanelContainer.new(); p.custom_minimum_size = Vector2(440, 180)
	var sb := StyleBoxFlat.new(); sb.bg_color = Color.html("#13171d"); sb.border_color = Pal.AMBER; sb.set_border_width_all(2)
	p.add_theme_stylebox_override("panel", sb); cc.add_child(p)
	var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 14)
	var m := MarginContainer.new(); _pad(m, 22); p.add_child(m); m.add_child(v)
	v.add_child(_lbl("CONTINUE?", 22, Pal.AMBER, f_blk))
	_cp_lbl = _lbl("", 15, Pal.WHITE, f_reg); _cp_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(_cp_lbl)
	var h := HBoxContainer.new(); h.add_theme_constant_override("separation", 12); v.add_child(h)
	var cyes := Button.new(); cyes.text = "Yes, Continue"; cyes.size_flags_horizontal = Control.SIZE_EXPAND_FILL; cyes.custom_minimum_size = Vector2(0, 42)
	cyes.add_theme_font_override("font", f_blk); cyes.pressed.connect(func(): SceneRouter.start_game("campaign", _cp_stage))
	var cno := Button.new(); cno.text = "No, New Game"; cno.size_flags_horizontal = Control.SIZE_EXPAND_FILL; cno.custom_minimum_size = Vector2(0, 42)
	cno.add_theme_font_override("font", f_blk); cno.pressed.connect(func(): SaveSystem.clear_campaign_save(); SceneRouter.start_game("campaign", 1))
	h.add_child(cyes); h.add_child(cno)


func _refresh_diff() -> void:
	for k in _diff_btns.keys():
		(_diff_btns[k] as Button).modulate = Pal.AMBER if str(k) == _diff else Pal.WHITE
	var d: Dictionary = Config.section("difficulty").get(_diff, {})
	if d.is_empty():
		return
	var hp_m := float(d.get("robotHpMul", 1.0))
	var dmg_m := float(d.get("robotDamageMul", 1.0))
	var sp_m := float(d.get("spawnIntervalMul", 1.0))
	if absf(hp_m - 1.0) < 0.01 and absf(dmg_m - 1.0) < 0.01:
		_diff_note_lbl.text = "Baseline — the mission as designed"
	else:
		_diff_note_lbl.text = "Enemy HP ×%.2f · Enemy Damage ×%.2f · Wave Gap ×%.2f" % [hp_m, dmg_m, sp_m]


func _open_mode_select() -> void:
	_main_panel.visible = false
	_settings_panel.visible = false
	_achievements_panel.visible = false
	_credits_panel.visible = false
	_mode_panel.visible = true


func _show_sub(panel: PanelContainer) -> void:
	_main_panel.visible = false
	_mode_panel.visible = false
	_settings_panel.visible = panel == _settings_panel
	_achievements_panel.visible = panel == _achievements_panel
	_credits_panel.visible = panel == _credits_panel


func _back_to_main() -> void:
	_settings_panel.visible = false
	_achievements_panel.visible = false
	_credits_panel.visible = false
	_mode_panel.visible = false
	_continue_overlay.visible = false
	_main_panel.visible = true


func _modal_panel(w: int, h: int) -> PanelContainer:
	var p := PanelContainer.new()
	p.anchor_left = 0.5; p.anchor_right = 0.5; p.anchor_top = 0.5; p.anchor_bottom = 0.5
	p.offset_left = -w * 0.5; p.offset_right = w * 0.5; p.offset_top = -h * 0.5; p.offset_bottom = h * 0.5
	var sb := StyleBoxFlat.new(); sb.bg_color = Color(0.05, 0.06, 0.08, 0.94); sb.border_color = Pal.AMBER; sb.set_border_width_all(2)
	p.add_theme_stylebox_override("panel", sb)
	p.visible = false
	add_child(p)
	return p


func _nav_btn(txt: String, font: Font, cb: Callable) -> Button:
	var b := Button.new()
	b.text = txt
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(360, 48)
	b.add_theme_font_override("font", font)
	b.add_theme_font_size_override("font_size", 22)
	b.add_theme_color_override("font_color", Color(0.87, 0.85, 0.8))
	b.add_theme_color_override("font_hover_color", Color("#ffd28a"))
	b.add_theme_color_override("font_focus_color", Color("#ffd28a"))
	b.add_theme_color_override("font_pressed_color", Color.WHITE)
	b.add_theme_stylebox_override("normal", _wash(0.0))
	b.add_theme_stylebox_override("hover", _wash(0.34))
	b.add_theme_stylebox_override("focus", _wash(0.2))
	b.add_theme_stylebox_override("pressed", _wash(0.5))
	b.pressed.connect(func(): AudioManager.play_sfx("ui_click", 0.45); cb.call())
	return b


## Sapuan amber yang memudar ke kanan untuk baris menu.
func _wash(a: float) -> StyleBoxTexture:
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.66, 0.26, a)); g.set_color(1, Color(1.0, 0.6, 0.2, 0.0))
	var t := GradientTexture2D.new(); t.gradient = g; t.width = 64; t.height = 4
	var sb := StyleBoxTexture.new(); sb.texture = t
	sb.content_margin_left = 14.0; sb.content_margin_right = 14.0
	return sb


func _pad(m: MarginContainer, px: int) -> void:
	for s in ["margin_left", "margin_right", "margin_top", "margin_bottom"]:
		m.add_theme_constant_override(s, px)


func _lbl(txt: String, sz: int, col: Color, font: Font) -> Label:
	var l := Label.new(); l.text = txt
	l.add_theme_font_override("font", font); l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	return l


class _JakartaSkyline extends ColorRect:
	var _px := Vector2.ZERO

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		var m := Pal.canvas_mat("menu_sky")
		m.set_shader_parameter("tex_photo", load("res://assets/images/menu-jakarta-2045.webp"))
		m.set_shader_parameter("tex_mask", load("res://assets/images/menu-jakarta-2045-mask.png"))
		m.set_shader_parameter("tex_macro", Pal.macro_tex())
		material = m
		resized.connect(_fit)
		_fit()

	func _fit() -> void:
		(material as ShaderMaterial).set_shader_parameter("aspect", size.x / maxf(1.0, size.y))

	func set_parallax(norm: Vector2) -> void:
		var p := _px.lerp(norm, 0.08)
		if not p.is_equal_approx(_px):
			_px = p
			(material as ShaderMaterial).set_shader_parameter("parallax", _px)
