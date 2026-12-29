class_name GameHUD
extends CanvasLayer

## HUD permainan: objektif, bar boss, armor/HP/stamina, senjata/uang/amunisi, radar,
## dialog radio, feed pickup, fade sinematik, arah serangan, dan toast achievement.
## Semua nilainya didorong modul aturan lewat Dom dan Hud.

const Cfg = preload("res://src/game/engine/cfg.gd")
const Dom = preload("res://src/game/engine/dom.gd")
const Inp = preload("res://src/game/engine/inp.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Modals = preload("res://src/game/engine/modals.gd")
const Plr = preload("res://src/game/rules/entities/plr.gd")
const Rig = preload("res://src/game/engine/rig.gd")
const SceneMan = preload("res://src/game/rules/core/scene_man.gd")
const St = preload("res://src/game/rules/core/st.gd")
const Weapons = preload("res://src/game/rules/entities/weapons.gd")

var touch_controls: TouchControls

var _wave_lbl: Label
var _boss_box: PanelContainer
var _boss_name: Label
var _boss_bar: ProgressBar

var _progress_box: PanelContainer
var _progress_lbl: Label
var _progress_bar: ProgressBar

var _armor_row: VBoxContainer
var _armor_num: Label
var _armor_bar: ProgressBar
var _hp_lbl: Label
var _hp_num: Label
var _hp_bar: ProgressBar
var _sta_row: VBoxContainer
var _sta_bar: ProgressBar

var _money_lbl: Label
var _ammo_name_lbl: Label
var _ammo_cnt_lbl: Label
var _inv_row: HBoxContainer
var _inv_slots: Array[_WeaponSlot] = []
var _ammo_max_lbl: Label
var _ammo_panel: PanelContainer
var _bomb_box: PanelContainer
var _bomb_lbl: Label

var _radar_ctrl: _RadarWidget
var _stage_msg_lbl: Label
var _stage_msg_t := 0.0
var _dmg_flash: ColorRect
var _dmg_alpha := 0.0

var _cine_top: ColorRect
var _cine_bot: ColorRect
var _cine_fade: ColorRect
var _radio_box: PanelContainer
var _radio_spk: Label
var _radio_txt: Label
var _caption_lbl: Label
var _skip_btn: Button

var _feed: VBoxContainer
var _hit_dir: _HitDir
var _death: _DeathVeil
var _med_box: PanelContainer
var _med_bar: ProgressBar
var _fade_tw: Tween = null
var _play_nodes: Array[Control] = []
var _epilogue := false
var _bars_on := false

var _bars_box: VBoxContainer
var _stats_box: VBoxContainer
var _touch_inv_wrap: Control
var _air_mode := false
var _bombs_cnt := 0
var _touch_layout_on := false
var _last_radar_vis := false
var _last_modal_up := false
var _last_paused := false
var _last_over := false

var _toast_panel: PanelContainer
var _toast_name: Label
var _toast_desc: Label
var _toast_queue: Array[Dictionary] = []
var _toast_t := 0.0
var _aim_reticle: _AimReticle


func _ready() -> void:
	layer = 10
	_build_ui()
	AchievementManager.achievement_unlocked.connect(_on_achievement_unlocked)
	SceneRouter.touch_mode_changed.connect(_on_touch_mode_changed)
	get_viewport().size_changed.connect(_apply_layout)
	_apply_layout()


func _exit_tree() -> void:
	if AchievementManager.achievement_unlocked.is_connected(_on_achievement_unlocked):
		AchievementManager.achievement_unlocked.disconnect(_on_achievement_unlocked)
	if SceneRouter.touch_mode_changed.is_connected(_on_touch_mode_changed):
		SceneRouter.touch_mode_changed.disconnect(_on_touch_mode_changed)


func _on_touch_mode_changed(_active: bool) -> void:
	_apply_layout()


func _build_ui() -> void:
	var f_reg := Pal.font_regular()
	var f_blk := Pal.font_black()

	# Vignette halus (dilewati di tier rendah & WebGL untuk hemat fillrate)
	if not bool(SceneRouter.quality("low_spec")) and OS.get_name() != "Web":
		var vig := ColorRect.new()
		vig.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		vig.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vig.material = Pal.canvas_mat("vignette")
		add_child(vig)

	# Flash damage layar
	_dmg_flash = ColorRect.new()
	_dmg_flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dmg_flash.color = Color(0.85, 0.08, 0.08, 0.0)
	_dmg_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dmg_flash.material = Pal.canvas_mat("hurt")
	add_child(_dmg_flash)

	_death = _DeathVeil.new()
	_death.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_death.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_death.visible = false
	add_child(_death)

	_hit_dir = _HitDir.new()
	_hit_dir.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hit_dir.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hit_dir.modulate.a = 0.0
	add_child(_hit_dir)

	_aim_reticle = _AimReticle.new()
	_aim_reticle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_aim_reticle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_aim_reticle)

	# Letterbox & fade sinematik
	_cine_top = ColorRect.new()
	_cine_top.anchor_right = 1.0; _cine_top.offset_bottom = 0.0
	_cine_top.color = Color.BLACK; _cine_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_cine_top)

	_cine_bot = ColorRect.new()
	_cine_bot.anchor_top = 1.0; _cine_bot.anchor_right = 1.0; _cine_bot.anchor_bottom = 1.0
	_cine_bot.offset_top = 0.0
	_cine_bot.color = Color.BLACK; _cine_bot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_cine_bot)

	_cine_fade = ColorRect.new()
	_cine_fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cine_fade.color = Color(0, 0, 0, 0)
	_cine_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_cine_fade)

	# Banner objektif atas
	var wave_wrap := CenterContainer.new()
	wave_wrap.anchor_right = 1.0; wave_wrap.offset_top = 12; wave_wrap.offset_bottom = 52
	wave_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(wave_wrap)
	_play_nodes.append(wave_wrap)
	var wave_bg := _slab_panel(Color(0.02, 0.028, 0.042, 0.84), Color(1.0, 0.72, 0.30, 0.9), 0, 12.0)
	wave_wrap.add_child(wave_bg)
	_wave_lbl = _lbl("OBJECTIVE", 16, Pal.AMBER, f_blk)
	_wave_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var wp := MarginContainer.new(); wp.add_theme_constant_override("margin_left", 24); wp.add_theme_constant_override("margin_right", 24)
	wp.add_theme_constant_override("margin_top", 6); wp.add_theme_constant_override("margin_bottom", 6)
	wave_bg.add_child(wp); wp.add_child(_wave_lbl)

	# Boss HUD
	var boss_wrap := CenterContainer.new()
	boss_wrap.anchor_right = 1.0; boss_wrap.offset_top = 58; boss_wrap.offset_bottom = 104
	boss_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(boss_wrap)
	_play_nodes.append(boss_wrap)
	_boss_box = _slab_panel(Color(0.03, 0.022, 0.026, 0.86), Pal.HAZARD, 0, 14.0)
	_boss_box.custom_minimum_size = Vector2(460, 42)
	_boss_box.visible = false
	boss_wrap.add_child(_boss_box)
	var bv := VBoxContainer.new(); bv.add_theme_constant_override("separation", 4)
	var bm := MarginContainer.new(); bm.add_theme_constant_override("margin_left", 14); bm.add_theme_constant_override("margin_right", 14)
	bm.add_theme_constant_override("margin_top", 6); bm.add_theme_constant_override("margin_bottom", 6)
	_boss_box.add_child(bm); bm.add_child(bv)
	_boss_name = _lbl("BOSS", 13, Pal.WHITE, f_blk); _boss_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bv.add_child(_boss_name)
	_boss_bar = _bar(Pal.HAZARD, 12, 10)
	bv.add_child(_boss_bar)

	# Progress download/fuel/upload tengah atas
	var pr_wrap := CenterContainer.new()
	pr_wrap.anchor_right = 1.0; pr_wrap.offset_top = 112; pr_wrap.offset_bottom = 158
	pr_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(pr_wrap)
	_progress_box = _slab_panel(Color(0.018, 0.035, 0.045, 0.86), Pal.TECH, 0, 12.0)
	_progress_box.custom_minimum_size = Vector2(360, 40)
	_progress_box.visible = false
	pr_wrap.add_child(_progress_box)
	var pv := VBoxContainer.new()
	var pm := MarginContainer.new(); pm.add_theme_constant_override("margin_left", 12); pm.add_theme_constant_override("margin_right", 12)
	pm.add_theme_constant_override("margin_top", 5); pm.add_theme_constant_override("margin_bottom", 5)
	_progress_box.add_child(pm); pm.add_child(pv)
	_progress_lbl = _lbl("PROGRESS", 12, Pal.TECH, f_blk); _progress_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pv.add_child(_progress_lbl)
	_progress_bar = _bar(Pal.TECH, 9, 20)
	pv.add_child(_progress_bar)

	# Radar kiri atas
	_radar_ctrl = _RadarWidget.new()
	_radar_ctrl.position = Vector2(20, 20)
	_radar_ctrl.size = Vector2(146, 146)
	add_child(_radar_ctrl)
	_play_nodes.append(_radar_ctrl)

	# Kiri bawah: Armor, Health, Stamina
	_bars_box = VBoxContainer.new()
	var bars_box := _bars_box
	bars_box.anchor_top = 1.0; bars_box.anchor_bottom = 1.0
	bars_box.offset_left = 22; bars_box.offset_right = 272
	bars_box.offset_top = -152; bars_box.offset_bottom = -20
	bars_box.add_theme_constant_override("separation", 6)
	bars_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bars_box)
	_play_nodes.append(bars_box)

	_armor_row = VBoxContainer.new(); _armor_row.visible = false
	var ar_top := HBoxContainer.new()
	ar_top.add_child(_lbl("ARMOR", 12, Color.html("#7ab8ff"), f_blk))
	var sp1 := Control.new(); sp1.size_flags_horizontal = Control.SIZE_EXPAND_FILL; ar_top.add_child(sp1)
	_armor_num = _lbl("0", 12, Pal.WHITE, f_blk); ar_top.add_child(_armor_num)
	_armor_row.add_child(ar_top)
	_armor_bar = _bar(Color.html("#4aa3ff"), 9, 5); _armor_row.add_child(_armor_bar)
	bars_box.add_child(_armor_row)

	var hp_row := VBoxContainer.new()
	var hp_top := HBoxContainer.new()
	_hp_lbl = _lbl("HEALTH", 13, Pal.WHITE, f_blk); hp_top.add_child(_hp_lbl)
	var sp2 := Control.new(); sp2.size_flags_horizontal = Control.SIZE_EXPAND_FILL; hp_top.add_child(sp2)
	_hp_num = _lbl("100", 24, Pal.WHITE, f_blk); hp_top.add_child(_hp_num)
	_hp_lbl.size_flags_vertical = Control.SIZE_SHRINK_END
	hp_row.add_theme_constant_override("separation", 1)
	hp_row.add_child(hp_top)
	_hp_bar = _bar(Color.html("#e03c31"), 16, 10); (_hp_bar as _SkewBar).critical = true; hp_row.add_child(_hp_bar)
	bars_box.add_child(hp_row)

	_sta_row = VBoxContainer.new()
	_sta_row.add_child(_lbl("STAMINA", 11, Color.html("#9be8b0"), f_blk))
	_sta_bar = _bar(Color.html("#3ddc6a"), 7); _sta_row.add_child(_sta_bar)
	bars_box.add_child(_sta_row)

	# Kanan bawah: Money + Inventory + Ammo
	_stats_box = VBoxContainer.new()
	var stats_box := _stats_box
	stats_box.anchor_left = 1.0; stats_box.anchor_right = 1.0
	stats_box.anchor_top = 1.0; stats_box.anchor_bottom = 1.0
	stats_box.offset_left = -280; stats_box.offset_right = -22
	stats_box.offset_top = -186; stats_box.offset_bottom = -20
	stats_box.add_theme_constant_override("separation", 6)
	stats_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stats_box)
	_play_nodes.append(stats_box)

	var money_panel := _slab_panel(Color(0.02, 0.028, 0.042, 0.82), Pal.AMBER, 1, 6.0)
	stats_box.add_child(money_panel)
	var mh := HBoxContainer.new()
	var mm := MarginContainer.new(); mm.add_theme_constant_override("margin_left", 10); mm.add_theme_constant_override("margin_right", 10)
	mm.add_theme_constant_override("margin_top", 4); mm.add_theme_constant_override("margin_bottom", 4)
	money_panel.add_child(mm); mm.add_child(mh)
	mh.add_child(_lbl("MONEY", 12, Pal.AMBER, f_blk))
	var sp3 := Control.new(); sp3.size_flags_horizontal = Control.SIZE_EXPAND_FILL; mh.add_child(sp3)
	_money_lbl = _lbl("0", 16, Pal.WHITE, f_blk); mh.add_child(_money_lbl)

	_inv_row = HBoxContainer.new(); _inv_row.add_theme_constant_override("separation", 3)
	stats_box.add_child(_inv_row)
	for i in 4:
		var slot := _WeaponSlot.new()
		slot.key = str(i + 1)
		slot.font = f_blk
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slot.custom_minimum_size = Vector2(56, 40)
		var slot_idx := i
		slot.tap_cb = func():
			if slot_idx < 3:
				Inp.weapon_key(str(slot_idx + 1))
			else:
				Inp.medkit()
		_inv_row.add_child(slot)
		_inv_slots.append(slot)

	# Wadah slot senjata bawah-tengah khusus mode sentuh (bebas tumpang tindih dengan stik)
	_touch_inv_wrap = Control.new()
	_touch_inv_wrap.anchor_left = 0.5; _touch_inv_wrap.anchor_right = 0.5
	_touch_inv_wrap.anchor_top = 1.0; _touch_inv_wrap.anchor_bottom = 1.0
	_touch_inv_wrap.offset_left = -132; _touch_inv_wrap.offset_right = 132
	_touch_inv_wrap.offset_top = -66; _touch_inv_wrap.offset_bottom = -16
	_touch_inv_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_touch_inv_wrap.visible = false
	add_child(_touch_inv_wrap)
	_play_nodes.append(_touch_inv_wrap)

	_ammo_panel = _slab_panel(Color(0.02, 0.028, 0.042, 0.86), Color(0.8, 0.84, 0.88, 0.7), 1, 8.0)
	stats_box.add_child(_ammo_panel)
	var av := VBoxContainer.new()
	var am := MarginContainer.new(); am.add_theme_constant_override("margin_left", 10); am.add_theme_constant_override("margin_right", 10)
	am.add_theme_constant_override("margin_top", 5); am.add_theme_constant_override("margin_bottom", 5)
	_ammo_panel.add_child(am); am.add_child(av)
	_ammo_name_lbl = _lbl("Pistol", 13, Pal.AMBER, f_blk)
	_ammo_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_ammo_cnt_lbl = _lbl("300", 32, Pal.WHITE, f_blk)
	_ammo_max_lbl = _lbl("/ 300", 15, Color(0.68, 0.72, 0.76), f_blk)
	_ammo_max_lbl.size_flags_vertical = Control.SIZE_SHRINK_END
	var ah := HBoxContainer.new(); ah.alignment = BoxContainer.ALIGNMENT_END
	ah.add_child(_ammo_cnt_lbl); ah.add_child(_ammo_max_lbl)
	av.add_theme_constant_override("separation", -4)
	av.add_child(_ammo_name_lbl); av.add_child(ah)

	_bomb_box = _slab_panel(Color(0.03, 0.035, 0.045, 0.86), Pal.AMBER, 1, 8.0)
	_bomb_box.custom_minimum_size = Vector2(0, 34)
	_bomb_box.visible = false
	stats_box.add_child(_bomb_box)
	_bomb_lbl = _lbl("BOMBS: 3 (SPACE / RMB)", 14, Pal.AMBER, f_blk)
	_bomb_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_bomb_box.add_child(_bomb_lbl)

	# Stage message & pickup feed
	_stage_msg_lbl = _lbl("", 24, Pal.AMBER, f_blk)
	_stage_msg_lbl.anchor_right = 1.0; _stage_msg_lbl.offset_top = 175; _stage_msg_lbl.offset_bottom = 225
	_stage_msg_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_stage_msg_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_stage_msg_lbl.visible = false
	var band := _MsgBand.new()
	band.show_behind_parent = true
	band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	band.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_stage_msg_lbl.add_child(band)
	add_child(_stage_msg_lbl)

	_feed = VBoxContainer.new()
	_feed.anchor_top = 1.0; _feed.anchor_bottom = 1.0
	_feed.offset_left = 24; _feed.offset_right = 520
	_feed.offset_top = -330; _feed.offset_bottom = -172
	_feed.alignment = BoxContainer.ALIGNMENT_END
	_feed.add_theme_constant_override("separation", 2)
	_feed.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_feed)
	_play_nodes.append(_feed)

	# Kanal medkit
	var med_wrap := CenterContainer.new()
	med_wrap.anchor_top = 0.62; med_wrap.anchor_bottom = 0.62; med_wrap.anchor_right = 1.0
	med_wrap.offset_bottom = 44
	med_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(med_wrap)
	_play_nodes.append(med_wrap)
	_med_box = _slab_panel(Color(0.018, 0.035, 0.045, 0.86), Color("#ff6b81"), 0, 12.0)
	_med_box.custom_minimum_size = Vector2(260, 36)
	_med_box.visible = false
	med_wrap.add_child(_med_box)
	var mv := VBoxContainer.new()
	mv.add_child(_lbl("USING MEDKIT", 12, Pal.WHITE, f_blk))
	_med_bar = _bar(Color("#ff6b81"), 9)
	mv.add_child(_med_bar)
	_med_box.add_child(mv)

	# Radio & caption dialogue
	var rad_wrap := CenterContainer.new()
	rad_wrap.anchor_top = 1.0; rad_wrap.anchor_bottom = 1.0; rad_wrap.anchor_right = 1.0
	rad_wrap.offset_top = -170; rad_wrap.offset_bottom = -70
	rad_wrap.grow_vertical = Control.GROW_DIRECTION_BEGIN
	rad_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(rad_wrap)
	_radio_box = _slab_panel(Color(0.022, 0.03, 0.045, 0.92), Pal.AMBER, 0, 14.0)
	_radio_box.custom_minimum_size = Vector2(680, 74)
	_radio_box.visible = false
	rad_wrap.add_child(_radio_box)
	var rv := VBoxContainer.new()
	var rm := MarginContainer.new(); rm.add_theme_constant_override("margin_left", 28); rm.add_theme_constant_override("margin_right", 28)
	rm.add_theme_constant_override("margin_top", 8); rm.add_theme_constant_override("margin_bottom", 8)
	_radio_box.add_child(rm); rm.add_child(rv)
	_radio_spk = _lbl("", 13, Pal.AMBER, f_blk)
	_radio_txt = _lbl("", 16, Pal.WHITE, f_reg)
	_radio_txt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rv.add_child(_radio_spk); rv.add_child(_radio_txt)

	_caption_lbl = _lbl("", 19, Pal.WHITE, f_reg)
	_caption_lbl.anchor_top = 1.0; _caption_lbl.anchor_bottom = 1.0; _caption_lbl.anchor_right = 1.0
	_caption_lbl.offset_top = -70; _caption_lbl.offset_bottom = -20
	_caption_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption_lbl.visible = false
	add_child(_caption_lbl)

	_skip_btn = Button.new()
	_skip_btn.text = "SKIP ▸ [SPACE]"
	_skip_btn.anchor_left = 1.0; _skip_btn.anchor_right = 1.0
	_skip_btn.anchor_top = 1.0; _skip_btn.anchor_bottom = 1.0
	_skip_btn.offset_left = -165; _skip_btn.offset_right = -24
	_skip_btn.offset_top = -62; _skip_btn.offset_bottom = -22
	_skip_btn.add_theme_font_override("font", f_blk)
	_skip_btn.visible = false
	_skip_btn.focus_mode = Control.FOCUS_NONE
	_skip_btn.pressed.connect(func(): Dom.trigger_cutscene_skip())
	add_child(_skip_btn)

	# Touch overlay (mobile / test mode)
	touch_controls = TouchControls.new()
	touch_controls.pause_pressed.connect(func(): Inp.pause_game())
	touch_controls.skip_pressed.connect(func(): Dom.trigger_cutscene_skip())
	touch_controls.dodge_pressed.connect(func(): Inp.dodge())
	touch_controls.melee_pressed.connect(func(): Inp.melee())
	touch_controls.medkit_pressed.connect(func(): Inp.medkit())
	touch_controls.cycle_weapon_pressed.connect(func(): Inp.weapon_key("q"))
	touch_controls.quick_fire_pressed.connect(func(): Inp.quick_fire())
	touch_controls.bomb_pressed.connect(func(): Inp.pointer(MOUSE_BUTTON_RIGHT, true); Inp.pointer(MOUSE_BUTTON_RIGHT, false))
	add_child(touch_controls)

	# Achievement toast
	_toast_panel = _slab_panel(Color(0.03, 0.04, 0.055, 0.94), Pal.AMBER, 1, 10.0)
	_toast_panel.anchor_left = 1.0; _toast_panel.anchor_right = 1.0
	_toast_panel.offset_left = -330; _toast_panel.offset_right = -20
	_toast_panel.offset_top = 74; _toast_panel.offset_bottom = 148
	_toast_panel.visible = false
	add_child(_toast_panel)
	var tv := VBoxContainer.new()
	var tm := MarginContainer.new(); tm.add_theme_constant_override("margin_left", 22); tm.add_theme_constant_override("margin_right", 12)
	tm.add_theme_constant_override("margin_top", 6); tm.add_theme_constant_override("margin_bottom", 6)
	_toast_panel.add_child(tm); tm.add_child(tv)
	tv.add_child(_lbl("ACHIEVEMENT UNLOCKED", 11, Pal.AMBER, f_blk))
	_toast_name = _lbl("", 15, Pal.WHITE, f_blk)
	_toast_desc = _lbl("", 12, Pal.STEEL, f_reg)
	tv.add_child(_toast_name); tv.add_child(_toast_desc)


func _apply_layout() -> void:
	if _bars_box == null or _stats_box == null or _inv_row == null or touch_controls == null:
		return
	var touch := SceneRouter.is_touch_active()
	_touch_layout_on = touch
	if not touch:
		_radar_ctrl.position = Vector2(20, 20)
		_radar_ctrl.size = Vector2(146, 146)
		_bars_box.anchor_left = 0.0; _bars_box.anchor_right = 0.0
		_bars_box.anchor_top = 1.0; _bars_box.anchor_bottom = 1.0
		_bars_box.offset_left = 22; _bars_box.offset_right = 272
		_bars_box.offset_top = -152; _bars_box.offset_bottom = -20
		_bars_box.add_theme_constant_override("separation", 6)
		_hp_num.add_theme_font_size_override("font_size", 24)
		_ammo_cnt_lbl.add_theme_font_size_override("font_size", 32)
		_wave_lbl.add_theme_font_size_override("font_size", 16)
		_radio_box.custom_minimum_size.x = 680
		_stats_box.anchor_left = 1.0; _stats_box.anchor_right = 1.0
		_stats_box.anchor_top = 1.0; _stats_box.anchor_bottom = 1.0
		_stats_box.offset_left = -280; _stats_box.offset_right = -22
		_stats_box.offset_top = -186; _stats_box.offset_bottom = -20
		_stats_box.add_theme_constant_override("separation", 6)
		if _inv_row.get_parent() != _stats_box:
			_inv_row.get_parent().remove_child(_inv_row)
			_stats_box.add_child(_inv_row)
			_stats_box.move_child(_inv_row, 1)
		_inv_row.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
		_inv_row.add_theme_constant_override("separation", 3)
		for i in _inv_slots.size():
			_inv_slots[i].visible = true
			_inv_slots[i].custom_minimum_size = Vector2(56, 40)
			_inv_slots[i].mouse_filter = Control.MOUSE_FILTER_IGNORE
		_touch_inv_wrap.visible = false
		_feed.anchor_top = 1.0; _feed.anchor_bottom = 1.0
		_feed.offset_left = 24; _feed.offset_right = 520
		_feed.offset_top = -330; _feed.offset_bottom = -172
		_feed.alignment = BoxContainer.ALIGNMENT_END
		_toast_panel.offset_top = 74; _toast_panel.offset_bottom = 148
		_bomb_box.visible = _air_mode
		return

	# Tata letak khusus sentuh/HP: bebas tumpang tindih dengan stik & aman dari notch
	var sa := touch_controls.safe_insets()
	_radar_ctrl.position = Vector2(sa.x, sa.y + 4.0)
	_radar_ctrl.size = Vector2(102, 102)
	_last_radar_vis = _radar_ctrl.visible
	var bx := sa.x + (110.0 if _radar_ctrl.visible else 2.0)
	_bars_box.anchor_left = 0.0; _bars_box.anchor_right = 0.0
	_bars_box.anchor_top = 0.0; _bars_box.anchor_bottom = 0.0
	_bars_box.offset_left = bx; _bars_box.offset_right = bx + 188.0
	_bars_box.offset_top = sa.y + 4.0; _bars_box.offset_bottom = sa.y + 110.0
	_bars_box.add_theme_constant_override("separation", 3)
	_hp_num.add_theme_font_size_override("font_size", 18)
	_ammo_cnt_lbl.add_theme_font_size_override("font_size", 24)
	_wave_lbl.add_theme_font_size_override("font_size", 13)
	_radio_box.custom_minimum_size.x = 560

	var right_pad := sa.z + (134.0 if OS.get_name() == "Web" else 72.0)
	_stats_box.anchor_left = 1.0; _stats_box.anchor_right = 1.0
	_stats_box.anchor_top = 0.0; _stats_box.anchor_bottom = 0.0
	_stats_box.offset_right = -right_pad
	_stats_box.offset_left = -(right_pad + 186.0)
	_stats_box.offset_top = sa.y + 4.0; _stats_box.offset_bottom = sa.y + 112.0
	_stats_box.add_theme_constant_override("separation", 4)

	_touch_inv_wrap.offset_left = -132; _touch_inv_wrap.offset_right = 132
	_touch_inv_wrap.offset_top = -(sa.w + 58.0); _touch_inv_wrap.offset_bottom = -(sa.w + 8.0)
	if _inv_row.get_parent() != _touch_inv_wrap:
		_inv_row.get_parent().remove_child(_inv_row)
		_touch_inv_wrap.add_child(_inv_row)
	_inv_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_inv_row.add_theme_constant_override("separation", 6)
	for i in 3:
		_inv_slots[i].visible = true
		_inv_slots[i].custom_minimum_size = Vector2(82, 48)
		_inv_slots[i].mouse_filter = Control.MOUSE_FILTER_STOP
	_inv_slots[3].visible = false
	_touch_inv_wrap.visible = not _air_mode and not _hidden()

	_feed.anchor_top = 0.0; _feed.anchor_bottom = 0.0
	_feed.offset_left = sa.x + 4.0; _feed.offset_right = sa.x + 420.0
	_feed.offset_top = sa.y + 116.0; _feed.offset_bottom = sa.y + 236.0
	_feed.alignment = BoxContainer.ALIGNMENT_BEGIN
	_toast_panel.offset_top = sa.y + 118.0; _toast_panel.offset_bottom = sa.y + 190.0
	_bomb_box.visible = false


func _process(dt: float) -> void:
	if _hit_dir.modulate.a > 0.0:
		_hit_dir.t -= dt
		if _hit_dir.t <= 0.0:
			_hit_dir.modulate.a = maxf(0.0, _hit_dir.modulate.a - dt * 6.0)
	for l: Label in _feed.get_children():
		var t: float = l.get_meta("t") - dt
		l.set_meta("t", t)
		l.modulate.a = clampf(t / 0.7, 0.0, 1.0)
		if t <= 0.0:
			l.queue_free()
	if _stage_msg_t > 0.0:
		_stage_msg_t -= dt
		_stage_msg_lbl.modulate.a = 0.0 if _hidden() else minf(minf(1.0, _stage_msg_t / 0.35), _stage_msg_lbl.modulate.a + dt * 5.0)
		if _stage_msg_t <= 0.0:
			_stage_msg_lbl.visible = false
	if _dmg_alpha > 0.0:
		_dmg_alpha = maxf(0.0, _dmg_alpha - dt * 2.4)
		_dmg_flash.color.a = _dmg_alpha
	if _toast_t > 0.0:
		_toast_t -= dt
		if _toast_t <= 0.0:
			_next_toast()
	var touch := SceneRouter.is_touch_active()
	if touch != _touch_layout_on or (touch and _radar_ctrl != null and _radar_ctrl.visible != _last_radar_vis):
		_apply_layout()
	if touch_controls:
		var modal_up := is_instance_valid(Modals.cur)
		var paused_now := GameState.is_paused
		var over_now := GameState.is_game_over
		if modal_up != _last_modal_up or paused_now != _last_paused or over_now != _last_over:
			_last_modal_up = modal_up
			_last_paused = paused_now
			_last_over = over_now
			touch_controls.refresh_visibility()
		if touch:
			var sc = SceneMan.active_scene
			var allow_dodge: bool = sc == null or not is_same(sc.allows_player_action("dodge"), false)
			var allow_melee: bool = sc == null or not is_same(sc.allows_player_action("melee"), false)
			var dodge_cost: float = float(Cfg.data.dodge.staminaCost) if Cfg.data.has("dodge") else 30.0
			var dodge_ok: bool = float(Kit.or_(Plr.dodge_cd, 0.0)) <= 0.0 and not Kit.truthy(Plr.sta_exhausted) and float(Kit.or_(Plr.stamina, 0.0)) >= dodge_cost
			var melee_ok: bool = float(Kit.or_(Weapons.melee_cd, 0.0)) <= 0.0
			var p: Dictionary = St.player
			var medkits: int = int(Kit.or_(p.get("medkits"), 0))
			var hp: float = float(Kit.or_(p.get("hp"), 0.0))
			var mhp: float = maxf(1.0, float(Kit.or_(p.get("maxHp"), Cfg.data.player.maxHp)))
			touch_controls.sync_combat_state(allow_dodge, allow_melee, dodge_ok, melee_ok, medkits, hp >= mhp - 0.5, _bombs_cnt)
	if _aim_reticle:
		if not touch:
			var show_ret: bool = not _hidden() and Inp.cursor_visible()
			_aim_reticle.visible = show_ret
			if show_ret:
				_aim_reticle.set_cursor(Inp.cursor)
		else:
			var show_laser: bool = not _hidden() and Inp.cursor_visible() and Inp.touch_aim_active and Rig.view_cam != null and Rig.camera != null
			_aim_reticle.visible = show_laser
			if show_laser:
				var org := Rig.view_cam.unproject_position(Rig.camera.position - Vector3(0.0, 4.0, 0.0))
				var lpos := Rig.view_cam.unproject_position(Inp.assist_target) if Inp.assist_locked else Vector2.ZERO
				_aim_reticle.set_touch_aim(org, Inp.cursor, Kit.truthy(St.mouse.isDown), Inp.assist_locked, lpos)


func _set_lbl(lbl: Label, txt: String) -> void:
	if lbl.text != txt:
		lbl.text = txt


func sync_player(air: bool) -> void:
	var p: Dictionary = St.player
	_set_lbl(_money_lbl, Kit.s(St.score))
	var hp := float(p.hp)
	var mhp := maxf(1.0, float(Kit.or_(p.get("maxHp"), Cfg.data.player.maxHp)))
	_hp_bar.value = maxf(0.0, hp / mhp) * 100.0
	(_hp_bar as _SkewBar).low = 25.0
	_set_lbl(_hp_num, "" if air else str(maxi(0, ceili(hp))))
	_set_lbl(_hp_lbl, "AIRFRAME INTEGRITY" if air else "HEALTH")

	var wearing: bool = Kit.or_(p.get("armorLvl"), 0.0) > 0 and p.armorMax > 0
	_armor_row.visible = wearing and not air
	if wearing:
		_armor_bar.value = maxf(0.0, p.armor / p.armorMax) * 100.0
		_set_lbl(_armor_num, str(maxi(0, ceili(p.armor))))

	var cur_w: String = Weapons.current_weapon
	var med: bool = Kit.truthy(Weapons.medkit_mode)
	if med:
		_set_lbl(_ammo_name_lbl, "Medkit")
		_set_lbl(_ammo_cnt_lbl, Kit.s(p.medkits))
		_ammo_cnt_lbl.modulate = Color.WHITE
		_set_lbl(_ammo_max_lbl, "Hold LEFT CLICK to use")
	else:
		var tier = St.upgrade_tier(Kit.nn(p.weaponLvl.get(cur_w), 0.0))
		_set_lbl(_ammo_name_lbl, str(Weapons.WEAPON_DEF[cur_w].name) + (" " + str(tier.name) if tier else ""))
		var ammo := int(p[cur_w].ammo)
		var amx := int(St.max_ammo_for(cur_w))
		_set_lbl(_ammo_cnt_lbl, str(ammo))
		_ammo_cnt_lbl.modulate = Color("#ff7a5c") if ammo * 5 <= amx else Color.WHITE
		_set_lbl(_ammo_max_lbl, "/ %d" % amx)
	_air_mode = air
	_ammo_panel.visible = not air
	_inv_row.visible = not air
	_sta_row.visible = not air
	_bomb_box.visible = air and not SceneRouter.is_touch_active()
	if _touch_inv_wrap:
		_touch_inv_wrap.visible = SceneRouter.is_touch_active() and not air and not _hidden()
	var w: Array = p.weapons
	for i in 3:
		var wk := str(w[i]) if i < w.size() and w[i] != null else ""
		_inv_slots[i].setup(wk, wk != "" and not med and wk == cur_w)
	_inv_slots[3].setup("medkit", med, int(p.medkits))
	_radar_ctrl.visible = Kit.truthy(p.hasRadar) and not _hidden()
	if touch_controls:
		touch_controls.set_modes(air, St.cinematic_active)


func set_bombs(n: int, hint: String) -> void:
	_bombs_cnt = n
	_set_lbl(_bomb_lbl, "BOMB ×%d   %s" % [n, hint])


func set_radar(marks: Array, dir: Vector3) -> void:
	_radar_ctrl.set_data(marks, dir)


func set_stamina(k: float, exhausted: bool, high: bool) -> void:
	_sta_bar.value = clampf(k, 0.0, 1.0) * 100.0
	(_sta_bar as _SkewBar).col = Color("#e0553c") if exhausted else (Color("#ffd35a") if high else Color("#3ddc6a"))


func set_medkit_bar(k: float) -> void:
	_med_box.visible = k > 0.0
	_med_bar.value = clampf(k, 0.0, 1.0) * 100.0


func set_objective(text: String) -> void:
	_set_lbl(_wave_lbl, text)


func show_boss_hud(title: String, cur_hp: float, max_hp: float) -> void:
	_boss_box.visible = true
	_set_lbl(_boss_name, title)
	_boss_bar.value = (cur_hp / maxf(1.0, max_hp)) * 100.0


func hide_boss_hud() -> void:
	_boss_box.visible = false


func show_progress_bar(label: String, pct: float) -> void:
	_progress_box.visible = true
	_set_lbl(_progress_lbl, "%s — %d%%" % [label, roundi(clampf(pct, 0.0, 1.0) * 100.0)])
	_progress_bar.value = clampf(pct, 0.0, 1.0) * 100.0


func hide_progress_bar() -> void:
	_progress_box.visible = false


func show_stage_msg(msg: String, sec: float = 3.5) -> void:
	_stage_msg_lbl.text = msg
	_stage_msg_lbl.visible = not msg.is_empty()
	_stage_msg_lbl.modulate.a = 0.0
	_stage_msg_t = sec


func show_pickup(msg: String, col: Color = Pal.WHITE) -> void:
	var l := _lbl(msg, 15, col, Pal.font_black())
	l.set_meta("t", 2.7)
	_feed.add_child(l)
	while _feed.get_child_count() > 5:
		var o := _feed.get_child(0)
		_feed.remove_child(o)
		o.queue_free()


func flash_damage() -> void:
	_dmg_alpha = 0.45


func show_hit_dir(rel: float) -> void:
	_hit_dir.ang = rel
	_hit_dir.t = 0.5
	_hit_dir.modulate.a = 0.9
	_hit_dir.queue_redraw()


func set_death_fx(k: float) -> void:
	_death.visible = k > 0.001
	_death.set_k(k)


func _hidden() -> bool:
	return _bars_on or _epilogue


func _apply_hidden() -> void:
	for n in _play_nodes:
		n.visible = not _hidden()
	if _touch_inv_wrap:
		_touch_inv_wrap.visible = SceneRouter.is_touch_active() and not _air_mode and not _hidden()
	if _radar_ctrl:
		_radar_ctrl.visible = not _hidden() and Kit.truthy(St.player.hasRadar)


func set_epilogue(on: bool) -> void:
	_epilogue = on
	_apply_hidden()


func set_cine_bars(on: bool) -> void:
	var h := 62.0 if on else 0.0
	var tw := create_tween()
	tw.set_parallel(true)
	tw.tween_property(_cine_top, "offset_bottom", h, 0.45)
	tw.tween_property(_cine_bot, "offset_top", -h, 0.45)
	_bars_on = on
	_apply_hidden()
	if touch_controls:
		touch_controls.set_modes(_air_mode, on)


func set_skip_visible(on: bool) -> void:
	_skip_btn.visible = on and not SceneRouter.is_touch_active()
	if touch_controls:
		touch_controls.set_modes(_air_mode, on or _bars_on)


func set_cine_fade(alpha: float, sec: float = 0.0) -> void:
	if _fade_tw:
		_fade_tw.kill()
		_fade_tw = null
	var a := clampf(alpha, 0.0, 1.0)
	if sec > 0.0:
		_fade_tw = create_tween()
		_fade_tw.tween_property(_cine_fade, "color:a", a, sec).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	else:
		_cine_fade.color.a = a


func show_radio_dialogue(speaker: String, text: String, typing: bool = false, distorted: bool = false) -> void:
	_radio_box.visible = true
	_radio_spk.text = speaker
	_radio_txt.text = text + ("▌" if typing else "")
	_radio_txt.modulate = Color(1.0, 0.72, 0.62) if distorted else Color.WHITE


func hide_radio_dialogue() -> void:
	_radio_box.visible = false


func show_caption(text: String) -> void:
	_caption_lbl.text = text
	_caption_lbl.visible = not text.is_empty()


func _on_achievement_unlocked(ach: Dictionary) -> void:
	_toast_queue.append(ach)
	if _toast_t <= 0.0:
		_next_toast()


func _next_toast() -> void:
	if _toast_queue.is_empty():
		_toast_panel.visible = false
		_toast_t = 0.0
		return
	var a: Dictionary = _toast_queue.pop_front()
	_toast_name.text = str(a.get("name", ""))
	_toast_desc.text = str(a.get("description", ""))
	_toast_panel.visible = true
	_toast_t = float(Config.section("achievements").get("toastSec", 4.0))
	AudioManager.play_sfx("achievement", 0.72)


func _panel(bg: Color, border: Color, bw: int = 1, rad: int = 4) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(bw)
	sb.set_corner_radius_all(rad)
	p.add_theme_stylebox_override("panel", sb)
	return p


func _slab_panel(bg: Color, accent: Color, side: int = 0, skew: float = 9.0) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := _Slab.new()
	sb.bg = bg; sb.accent = accent; sb.side = side; sb.skew = skew
	p.add_theme_stylebox_override("panel", sb)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


func _lbl(txt: String, sz: int, col: Color, font: Font) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", sz)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.75))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 2)
	return l


func _bar(fill_col: Color, h: int, segments: int = 0) -> ProgressBar:
	var pb := _SkewBar.new()
	pb.show_percentage = false
	pb.custom_minimum_size = Vector2(0, h)
	pb.col = fill_col
	pb.segments = segments
	pb.add_theme_stylebox_override("background", StyleBoxEmpty.new())
	pb.add_theme_stylebox_override("fill", StyleBoxEmpty.new())
	return pb


## Bilah miring bersegmen: isi bergradasi, ekor putih saat berkurang, denyut saat kritis.
class _SkewBar extends ProgressBar:
	const SKEW := 0.55
	var col := Color.WHITE
	var segments := 0
	var critical := false
	var low := 30.0
	var _shown := 100.0
	var _ghost := 100.0
	var _t := 0.0

	func _ready() -> void:
		_shown = value
		_ghost = value

	func _process(dt: float) -> void:
		if not is_visible_in_tree():
			return
		var ps := _shown; var pg := _ghost
		_shown = lerpf(_shown, value, clampf(dt * 18.0, 0.0, 1.0))
		_ghost = maxf(_shown, move_toward(_ghost, _shown, dt * maxf(18.0, (_ghost - _shown) * 2.4)))
		var pulse := critical and value <= low
		if pulse:
			_t += dt
		if pulse or absf(ps - _shown) > 0.02 or absf(pg - _ghost) > 0.02:
			queue_redraw()

	func _slab(x0: float, x1: float, inset: float, c0: Color, c1: Color) -> void:
		var h := size.y
		var k := h * SKEW
		var y0 := inset; var y1 := h - inset
		var a0 := x0 + k * (1.0 - y0 / h); var a1 := x1 + k * (1.0 - y0 / h)
		var b0 := x0 + k * (1.0 - y1 / h); var b1 := x1 + k * (1.0 - y1 / h)
		if a1 - a0 < 0.6:
			return
		draw_polygon(PackedVector2Array([Vector2(a0, y0), Vector2(a1, y0), Vector2(b1, y1), Vector2(b0, y1)]), PackedColorArray([c0, c0, c1, c1]))

	func _draw() -> void:
		var w := size.x - size.y * SKEW
		_slab(0.0, w, 0.0, Color(0.015, 0.02, 0.03, 0.82), Color(0.05, 0.06, 0.08, 0.82))
		var c := col
		if critical and value <= low:
			c = col.lerp(Color(1.0, 0.75, 0.6), 0.5 + 0.5 * sin(_t * 9.0))
		var m := 1.5
		var iw := w - m * 2.0
		if _ghost > _shown + 0.1:
			_slab(m, m + iw * _ghost * 0.01, m, Color(1.0, 0.93, 0.85, 0.85), Color(1.0, 0.8, 0.65, 0.85))
		_slab(m, m + iw * _shown * 0.01, m, c.lightened(0.26), c.darkened(0.3))
		if _shown > 1.0:
			var ex := m + iw * _shown * 0.01
			_slab(maxf(m, ex - 2.4), ex, m, c.lightened(0.7), c.lightened(0.45))
		for i in range(1, segments):
			var x := m + iw * float(i) / float(segments)
			_slab(x - 0.9, x + 0.9, 0.0, Color(0.015, 0.02, 0.03, 0.75), Color(0.015, 0.02, 0.03, 0.75))
		var k := size.y * SKEW
		draw_polyline(PackedVector2Array([Vector2(k, 0), Vector2(w + k, 0), Vector2(w, size.y), Vector2(0, size.y), Vector2(k, 0)]), Color(1, 1, 1, 0.16), 1.0, true)


## Pita gelap memudar ke dua sisi di belakang pesan stage
class _MsgBand extends Control:
	func _draw() -> void:
		var cx := size.x * 0.5
		var hw := minf(cx, 420.0)
		var dark := Color(0.01, 0.014, 0.022, 0.74); var none := Color(0.01, 0.014, 0.022, 0.0)
		var amb := Color(1.0, 0.72, 0.3, 0.85); var an := Color(1.0, 0.72, 0.3, 0.0)
		for s: float in [-1.0, 1.0]:
			draw_polygon(PackedVector2Array([Vector2(cx, 0), Vector2(cx + s * hw, 0), Vector2(cx + s * hw, size.y), Vector2(cx, size.y)]), PackedColorArray([dark, none, none, dark]))
			for y: float in [0.0, size.y - 1.5]:
				draw_polygon(PackedVector2Array([Vector2(cx, y), Vector2(cx + s * hw * 0.8, y), Vector2(cx + s * hw * 0.8, y + 1.5), Vector2(cx, y + 1.5)]), PackedColorArray([amb, an, an, amb]))


## Slot senjata: siluet senjata, nomor tombol, garis aktif.
class _WeaponSlot extends Control:
	var key := ""
	var weapon := ""
	var count := -1
	var active := false
	var font: Font
	var tap_cb: Callable

	func setup(p_weapon: String, p_active: bool, p_count: int = -1) -> void:
		if weapon == p_weapon and active == p_active and count == p_count:
			return
		weapon = p_weapon; active = p_active; count = p_count
		queue_redraw()

	func _gui_input(ev: InputEvent) -> void:
		if mouse_filter != Control.MOUSE_FILTER_STOP or not tap_cb.is_valid():
			return
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			accept_event()
			tap_cb.call()

	const SHAPES := {
		"pistol": [[[0.3, 0.34], [0.72, 0.34], [0.72, 0.48], [0.47, 0.48], [0.42, 0.72], [0.3, 0.72], [0.34, 0.48], [0.3, 0.46]]],
		"rifle": [[[0.08, 0.42], [0.24, 0.4], [0.28, 0.36], [0.62, 0.36], [0.64, 0.41], [0.94, 0.41], [0.94, 0.45], [0.66, 0.47], [0.56, 0.5], [0.44, 0.5], [0.4, 0.66], [0.33, 0.66], [0.35, 0.5], [0.24, 0.5], [0.08, 0.6]], [[0.47, 0.5], [0.55, 0.5], [0.6, 0.72], [0.52, 0.74]], [[0.36, 0.3], [0.52, 0.3], [0.52, 0.35], [0.36, 0.35]]],
		"shotgun": [[[0.06, 0.48], [0.26, 0.4], [0.94, 0.4], [0.94, 0.45], [0.4, 0.47], [0.33, 0.52], [0.26, 0.5], [0.06, 0.62]], [[0.5, 0.48], [0.76, 0.48], [0.76, 0.55], [0.5, 0.55]]],
		"launcher": [[[0.1, 0.34], [0.9, 0.34], [0.94, 0.3], [0.94, 0.54], [0.9, 0.5], [0.1, 0.5], [0.05, 0.54], [0.05, 0.3]], [[0.4, 0.5], [0.48, 0.5], [0.44, 0.7], [0.36, 0.7]], [[0.6, 0.5], [0.66, 0.5], [0.66, 0.64], [0.6, 0.64]], [[0.44, 0.22], [0.58, 0.22], [0.58, 0.33], [0.44, 0.33]]],
		"medkit": [[[0.36, 0.3], [0.64, 0.3], [0.7, 0.36], [0.7, 0.7], [0.3, 0.7], [0.3, 0.36]]],
	}

	func _draw() -> void:
		var on := weapon != "" and count != 0
		var k := 7.0
		var pts := PackedVector2Array([Vector2(k, 0), Vector2(size.x, 0), Vector2(size.x - k, size.y), Vector2(0, size.y)])
		var top := Color(0.36, 0.23, 0.07, 0.9) if active else Color(0.05, 0.065, 0.09, 0.82)
		var bot := Color(0.14, 0.09, 0.04, 0.9) if active else Color(0.02, 0.028, 0.04, 0.82)
		draw_polygon(pts, PackedColorArray([top, top, bot, bot]))
		var line := PackedVector2Array(pts); line.append(pts[0])
		draw_polyline(line, Color(1.0, 0.72, 0.3, 0.95) if active else Color(1, 1, 1, 0.14 if on else 0.07), 1.2 if active else 1.0, true)
		var c := Color(1.0, 0.86, 0.6) if active else (Color(0.82, 0.85, 0.88, 0.9) if on else Color(0.6, 0.62, 0.65, 0.22))
		if SHAPES.has(weapon):
			var o := Vector2(size.x * 0.5 - 23.0, size.y * 0.5 - 21.0)
			for poly: Array in SHAPES[weapon]:
				var pp := PackedVector2Array()
				for q: Array in poly:
					pp.append(o + Vector2(q[0] * 46.0, q[1] * 42.0))
				draw_colored_polygon(pp, c)
			if weapon == "medkit":
				var cc := Vector2(size.x * 0.5, size.y * 0.5)
				var red := Color("#d8432f") if on else Color(0.1, 0.1, 0.1, 0.4)
				draw_rect(Rect2(cc.x - 2.0, cc.y - 6.0, 4.0, 12.0), red)
				draw_rect(Rect2(cc.x - 6.0, cc.y - 2.0, 12.0, 4.0), red)
		else:
			draw_line(Vector2(size.x * 0.42, size.y * 0.5), Vector2(size.x * 0.58, size.y * 0.5), c, 2.0)
		draw_string(font, Vector2(k + 3.0, 12.0), key, HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(c, 0.85))
		if count >= 0:
			draw_string(font, Vector2(size.x - 24.0, size.y - 5.0), str(count), HORIZONTAL_ALIGNMENT_RIGHT, 14.0, 13, Color(1, 1, 1, 0.95 if on else 0.4))


## Latar panel: gradasi gelap miring dengan garis aksen di satu sisi.
class _Slab extends StyleBox:
	var bg := Color.BLACK
	var accent := Color.WHITE
	var side := 0
	var skew := 9.0

	func _draw(ci: RID, r: Rect2) -> void:
		var a := r.position; var b := r.end
		var s := skew
		var pts := PackedVector2Array([Vector2(a.x + s, a.y), Vector2(b.x + (s if side != 0 else 0.0), a.y), Vector2(b.x - (0.0 if side != 0 else s), b.y), Vector2(a.x, b.y)])
		if side == 0:
			pts = PackedVector2Array([Vector2(a.x, a.y), Vector2(b.x, a.y), Vector2(b.x - s, b.y), Vector2(a.x + s, b.y)])
		var c0 := Color(bg.r * 1.5, bg.g * 1.5, bg.b * 1.5, bg.a)
		var cols := PackedColorArray([c0, c0, bg, bg])
		if side == 1:
			cols = PackedColorArray([Color(c0, bg.a * 0.25), c0, bg, Color(bg, bg.a * 0.25)])
		RenderingServer.canvas_item_add_polygon(ci, pts, cols)
		if side == 0:
			RenderingServer.canvas_item_add_line(ci, pts[0], pts[1], Color(accent, accent.a * 0.35), 1.0, true)
			RenderingServer.canvas_item_add_line(ci, pts[3], pts[2], accent, 2.0, true)
			RenderingServer.canvas_item_add_line(ci, pts[0], pts[3], Color(accent, accent.a * 0.5), 1.0, true)
			RenderingServer.canvas_item_add_line(ci, pts[1], pts[2], Color(accent, accent.a * 0.5), 1.0, true)
		else:
			RenderingServer.canvas_item_add_line(ci, pts[1], pts[2], accent, 3.0, true)


class _RadarWidget extends Control:
	const RANGE := 420.0
	var _marks: Array = []
	var _dir := Vector3(0, 0, -1)

	func set_data(marks: Array, dir: Vector3) -> void:
		_marks = marks
		_dir = dir
		queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(c.x, c.y) - 3.0
		draw_circle(c, r, Color(0.031, 0.067, 0.098, 0.86))
		var grid_col := Color(0.455, 0.725, 1.0, 0.16)
		draw_arc(c, r * 0.38, 0, TAU, 28, grid_col, 1.0)
		draw_arc(c, r * 0.72, 0, TAU, 32, grid_col, 1.0)
		draw_line(c + Vector2(-r, 0), c + Vector2(r, 0), grid_col, 1.0)
		draw_line(c + Vector2(0, -r), c + Vector2(0, r), grid_col, 1.0)

		# sejajar layar: atas radar = atas layar pada sudut kamera adegan ini
		var fx: float = Rig.SCREEN_UP.x
		var fz: float = Rig.SCREEN_UP.z
		var aim := atan2(_dir.x * -fz + _dir.z * fx, _dir.x * fx + _dir.z * fz)
		var cone := PackedVector2Array([c])
		var cols := PackedColorArray([Color(0.455, 0.725, 1.0, 0.28)])
		for i in 9:
			cone.append(c + Vector2.from_angle(aim - PI / 2.0 - 0.61 + 1.22 * float(i) / 8.0) * r * 0.62)
			cols.append(Color(0.455, 0.725, 1.0, 0.0))
		draw_polygon(cone, cols)
		for m: Array in _marks:
			var dx: float = m[0]
			var dz: float = m[1]
			var v := Vector2((dx * -fz + dz * fx) / RANGE * r, -(dx * fx + dz * fz) / RANGE * r)
			var a := 1.0
			if v.length() > r - 3.0:
				if not m[4]:
					continue
				v = v.normalized() * (r - 6.0)
				a = 0.8
			var mc: Color = m[2]
			draw_circle(c + v, m[3] + 1.6, Color(mc, 0.25 * a))
			draw_circle(c + v, m[3], Color(mc, a))
		var f := Pal.font_black()
		draw_string(f, c + Vector2(-fx, fz) * (r - 9.0) + Vector2(-4, 4), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 10, Color(0.7, 0.86, 1.0, 0.85))
		var arrow := PackedVector2Array()
		for q: Vector2 in [Vector2(0, -6.5), Vector2(4.4, 5.0), Vector2(0, 2.4), Vector2(-4.4, 5.0)]:
			arrow.append(c + q.rotated(aim))
		draw_colored_polygon(arrow, Color("#cfe9ff"))
		draw_arc(c, r, 0, TAU, 40, Color(0.455, 0.725, 1.0, 0.48), 1.6)


## Busur merah di tepi yang menunjuk arah datangnya serangan.
class _HitDir extends Control:
	var ang := 0.0
	var t := 0.0

	func _draw() -> void:
		var c := size * 0.5
		var r := minf(c.x, c.y) * 0.62
		for i in 3:
			draw_arc(c, r + float(i) * 5.0, ang - PI / 2.0 - 0.34 + float(i) * 0.08, ang - PI / 2.0 + 0.34 - float(i) * 0.08, 20, Color(1.0, 0.2, 0.14, 0.9 - float(i) * 0.26), 5.0, true)


## Pandangan menutup berdarah saat pemain gugur.
class _DeathVeil extends Control:
	var k := 0.0

	func set_k(v: float) -> void:
		if absf(v - k) > 0.002:
			k = v
			queue_redraw()

	func _draw() -> void:
		var c := size * 0.5
		var rad := size.length() * 0.5
		var seg := 48
		for ring in [[0.18, 0.55, 0.0, 0.5], [0.55, 1.05, 0.5, 0.94]]:
			for i in seg:
				var a := TAU * float(i) / float(seg)
				var b := TAU * float(i + 1) / float(seg)
				var c0 := Color(0.30, 0.0, 0.0, ring[2] * k)
				var c1 := Color(0.12, 0.0, 0.0, ring[3] * k)
				draw_polygon(PackedVector2Array([c + Vector2.from_angle(a) * rad * ring[0], c + Vector2.from_angle(b) * rad * ring[0], c + Vector2.from_angle(b) * rad * ring[1], c + Vector2.from_angle(a) * rad * ring[1]]), PackedColorArray([c0, c0, c1, c1]))


class _AimReticle extends Control:
	var _mpos := Vector2.ZERO
	var _touch := false
	var _origin := Vector2.ZERO
	var _firing := false
	var _locked := false
	var _lock_pos := Vector2.ZERO

	func set_cursor(p: Vector2) -> void:
		if _touch or not _mpos.is_equal_approx(p):
			_touch = false
			_mpos = p
			queue_redraw()

	func set_touch_aim(origin: Vector2, target: Vector2, firing: bool, locked: bool, lock_pos: Vector2) -> void:
		if not _touch or not _origin.is_equal_approx(origin) or not _mpos.is_equal_approx(target) or _firing != firing or _locked != locked or (locked and not _lock_pos.is_equal_approx(lock_pos)):
			_touch = true
			_origin = origin
			_mpos = target
			_firing = firing
			_locked = locked
			_lock_pos = lock_pos
			queue_redraw()

	func _draw() -> void:
		if _touch:
			var col := Color(1.0, 0.48, 0.22, 0.92) if _firing else Color(0.24, 0.85, 0.78, 0.78)
			var delta := _mpos - _origin
			var dist := delta.length()
			if dist > 26.0:
				var dir := delta / dist
				var p0 := _origin + dir * 22.0
				draw_line(p0, _mpos, Color(col, col.a * 0.26), 5.0, true)
				draw_line(p0, _mpos, col, 1.8, true)
			draw_arc(_mpos, 8.0, 0.0, TAU, 20, col, 1.6, true)
			draw_circle(_mpos, 2.2, Color(1, 1, 1, 0.95))
			if _locked:
				var r := 18.0
				var lc := Color(1.0, 0.76, 0.28, 0.95)
				var pts := PackedVector2Array([
					_lock_pos + Vector2(0, -r),
					_lock_pos + Vector2(r, 0),
					_lock_pos + Vector2(0, r),
					_lock_pos + Vector2(-r, 0),
					_lock_pos + Vector2(0, -r),
				])
				draw_polyline(pts, Color(0, 0, 0, 0.55), 4.2, true)
				draw_polyline(pts, lc, 2.0, true)
			return
		var col := Color(1.0, 0.78, 0.36, 0.95)
		var sh := Color(0, 0, 0, 0.5)
		for pass_i in 2:
			var c := sh if pass_i == 0 else col
			var w := 3.4 if pass_i == 0 else 1.5
			for k in 4:
				var a := PI * 0.25 + PI * 0.5 * float(k)
				draw_arc(_mpos, 11.0, a - 0.42, a + 0.42, 8, c, w, true)
				var d := Vector2.from_angle(PI * 0.5 * float(k))
				draw_line(_mpos + d * 6.5, _mpos + d * 14.5, c, w, true)
		draw_circle(_mpos, 1.9, Color(1, 1, 1, 0.95))
