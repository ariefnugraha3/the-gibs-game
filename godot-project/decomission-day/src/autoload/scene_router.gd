extends Node

## Router scene & kontrol kualitas grafis lintas desktop/mobile.

signal world_quality_changed(tier: int)
signal touch_mode_changed(active: bool)

const MAIN_MENU_SCENE := "res://src/scenes/menu/main_menu.tscn"
const PROLOGUE_SCENE := "res://src/scenes/cutscenes/prologue.tscn"
const GAME_SCENE := "res://src/game/game_root.tscn"

# 0 Ultra, 1 High, 2 Medium, 3 Low, 4 Very Low
# fx: kepadatan partikel, fx_lights: lampu kilat moncong/ledakan, detail: dekor tambahan
# ssr = langkah pantulan layar, vol = resolusi kabut volumetrik, lamps = lampu jalan nyata
const QUALITY_TIERS := [
	{"name": "Ultra", "scale": 1.0, "msaa": Viewport.MSAA_4X, "ssaa": Viewport.SCREEN_SPACE_AA_DISABLED, "shadow_size": 4096, "shadows": true, "bloom": true, "fx": 1.0, "fx_lights": true, "detail": 1.0, "low_spec": false, "ssao": true, "ssil": true, "ssr": 48, "vol": 96, "lamps": true},
	{"name": "High", "scale": 1.0, "msaa": Viewport.MSAA_2X, "ssaa": Viewport.SCREEN_SPACE_AA_DISABLED, "shadow_size": 2048, "shadows": true, "bloom": true, "fx": 1.0, "fx_lights": true, "detail": 1.0, "low_spec": false, "ssao": true, "ssil": false, "ssr": 32, "vol": 64, "lamps": true},
	{"name": "Medium", "scale": 1.0, "msaa": Viewport.MSAA_2X, "ssaa": Viewport.SCREEN_SPACE_AA_SMAA, "shadow_size": 2048, "shadows": true, "bloom": true, "fx": 0.8, "fx_lights": true, "detail": 0.85, "low_spec": false, "ssao": true, "ssil": false, "ssr": 20, "vol": 48, "lamps": true},
	{"name": "Low", "scale": 0.88, "msaa": Viewport.MSAA_DISABLED, "ssaa": Viewport.SCREEN_SPACE_AA_FXAA, "shadow_size": 1024, "shadows": true, "bloom": true, "fx": 0.55, "fx_lights": false, "detail": 0.55, "low_spec": true, "ssao": false, "ssil": false, "ssr": 0, "vol": 0, "lamps": false},
	{"name": "Very Low", "scale": 0.78, "msaa": Viewport.MSAA_DISABLED, "ssaa": Viewport.SCREEN_SPACE_AA_DISABLED, "shadow_size": 0, "shadows": false, "bloom": false, "fx": 0.4, "fx_lights": false, "detail": 0.35, "low_spec": true, "ssao": false, "ssil": false, "ssr": 0, "vol": 0, "lamps": false},
]

# Pengatur FPS: hanya aktif saat gameplay live (bukan saat loading/menu/transisi).
# Matikan efek berat dulu sebelum menurunkan resolusi, dan jaga batas ketajaman agar
# gambar tidak pernah jatuh ke resolusi sangat buram.
const GOV_SLOW_MS := 29.0
const GOV_FAST_MS := 19.0
const GOV_WINDOW_SEC := 1.0
const GOV_STEPS: Array[Dictionary] = [
	{"scale": 1.0, "fx_mul": 1.0, "off": []},
	{"scale": 1.0, "fx_mul": 0.80, "off": ["ssil", "ssr", "vol", "fx_lights", "bloom", "shadows"]},
	{"scale": 0.90, "fx_mul": 0.65, "off": ["ssil", "ssr", "vol", "ssao", "fx_lights", "bloom", "shadows"]},
	{"scale": 0.82, "fx_mul": 0.45, "off": ["ssil", "ssr", "vol", "ssao", "fx_lights", "bloom", "shadows"]},
	{"scale": 0.76, "fx_mul": 0.35, "off": ["ssil", "ssr", "vol", "ssao", "fx_lights", "bloom", "shadows"]},
]

var _gov_step := 0
var _gov_acc := 0.0
var _gov_n := 0
var _gov_fast_sec := 0.0
var _gov_skip := 3.0
var _gov_raises := 0

var quality_tier := 0
var input_mode := "auto" # "auto" | "desktop" | "touch"
var aim_assist := true
var touch_scale := 1.0
var _web_mobile := false
var _web_dpr := 1.0
var _auto_touch := false
## Permintaan mulai yang dibaca GameRoot.
var game_start := {mode = "campaign", stage = 1, intro = true}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_input_map()
	_web_mobile = _probe_web_mobile()
	_web_dpr = _probe_web_dpr()
	_auto_touch = is_mobile_device()
	quality_tier = SaveSystem.get_quality() if SaveSystem.has_manual_quality() else _detect_tier()
	input_mode = SaveSystem.get_input_mode()
	aim_assist = SaveSystem.get_aim_assist()
	touch_scale = SaveSystem.get_touch_scale()
	apply_quality_tier(quality_tier, false)


func _probe_web_dpr() -> float:
	if OS.get_name() != "Web":
		return 1.0
	var res: Variant = JavaScriptBridge.eval("(function(){try{return Math.min(3,Math.max(1,window.devicePixelRatio||1));}catch(e){return 1;}})()")
	return clampf(float(res), 1.0, 3.0)


func pause_governor(sec: float = 3.0) -> void:
	_gov_skip = maxf(_gov_skip, sec)
	_gov_acc = 0.0
	_gov_n = 0


func _probe_web_mobile() -> bool:
	if OS.get_name() != "Web":
		return false
	var js := "(function(){try{var c=window.matchMedia&&window.matchMedia('(pointer: coarse)').matches;var f=window.matchMedia&&window.matchMedia('(pointer: fine)').matches;var tp=navigator.maxTouchPoints||0;var ua=(navigator.userAgentData&&navigator.userAgentData.mobile)||/Android|iPhone|iPad|iPod|Mobile|Tablet/i.test(navigator.userAgent||'');return !!( (c&&!f) || (ua&&tp>0&&!f) );}catch(e){return false;}})()"
	var res: Variant = JavaScriptBridge.eval(js)
	return bool(res)


func is_mobile_device() -> bool:
	if OS.get_name() in ["Android", "iOS"]:
		return true
	if OS.get_name() == "Web":
		return _web_mobile
	return DisplayServer.is_touchscreen_available() and OS.get_name() not in ["Windows", "macOS", "Linux"]


func _input(ev: InputEvent) -> void:
	if input_mode != "auto":
		return
	if ev is InputEventScreenTouch and (ev as InputEventScreenTouch).pressed:
		if not _auto_touch:
			_auto_touch = true
			touch_mode_changed.emit(true)
	elif ev is InputEventKey and (ev as InputEventKey).pressed:
		if _auto_touch:
			_auto_touch = false
			touch_mode_changed.emit(false)
	elif ev is InputEventMouseMotion:
		var mm := ev as InputEventMouseMotion
		if mm.device != InputEvent.DEVICE_ID_EMULATION and mm.relative.length_squared() > 9.0:
			if _auto_touch:
				_auto_touch = false
				touch_mode_changed.emit(false)


## Nilai RenderingDevice.DeviceType; kelas itu tidak ada di engine web 4.8.
const GPU_INTEGRATED := 1
const GPU_DISCRETE := 2


## Peluncuran pertama: pilih tier dari jenis GPU & kemampuan renderer. Pilihan pemain selalu menang.
func _detect_tier() -> int:
	var adapter := RenderingServer.get_video_adapter_name().to_lower()
	for sw in ["swiftshader", "llvmpipe", "softpipe", "software", "microsoft basic", "warp"]:
		if adapter.contains(sw):
			return 4
	if OS.get_name() == "Web":
		if _web_mobile:
			return 3
		for discrete in ["nvidia", "geforce", "rtx", "gtx", "radeon rx", "arc "]:
			if adapter.contains(discrete):
				return 1
		return 2
	if OS.get_name() in ["Android", "iOS"]:
		return 3
	match RenderingServer.get_video_adapter_type():
		GPU_DISCRETE:
			return 0
		GPU_INTEGRATED:
			return 3 if adapter.contains("hd graphics") or adapter.contains("uhd") else 2
	return 3


func _ensure_input_map() -> void:
	var key_map := {
		"move_up": [KEY_W, KEY_UP],
		"move_down": [KEY_S, KEY_DOWN],
		"move_left": [KEY_A, KEY_LEFT],
		"move_right": [KEY_D, KEY_RIGHT],
		"dodge": [KEY_SHIFT],
		"melee": [KEY_F],
		"medkit": [KEY_4],
		"weapon_1": [KEY_1],
		"weapon_2": [KEY_2],
		"weapon_3": [KEY_3],
		"weapon_swap": [KEY_Q],
		"bomb": [KEY_SPACE],
		"pause": [KEY_ESCAPE],
		"cheat_console": [KEY_QUOTELEFT],
	}
	for action in key_map:
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.2)
		if InputMap.action_get_events(action).is_empty():
			for kc in key_map[action]:
				var ev := InputEventKey.new()
				ev.physical_keycode = kc
				InputMap.action_add_event(action, ev)
	var mouse_map := {
		"shoot": MOUSE_BUTTON_LEFT,
		"move_click": MOUSE_BUTTON_RIGHT,
	}
	for action in mouse_map:
		if not InputMap.has_action(action):
			InputMap.add_action(action, 0.2)
		if InputMap.action_get_events(action).is_empty():
			var ev := InputEventMouseButton.new()
			ev.button_index = mouse_map[action]
			InputMap.action_add_event(action, ev)


func is_touch_active() -> bool:
	if input_mode == "touch":
		return true
	if input_mode == "desktop":
		return false
	return _auto_touch


func set_input_mode(m: String) -> void:
	var prev := is_touch_active()
	input_mode = m
	SaveSystem.set_input_mode(m)
	var now := is_touch_active()
	if now != prev:
		touch_mode_changed.emit(now)


func set_aim_assist(on: bool) -> void:
	aim_assist = on
	SaveSystem.set_aim_assist(on)


func set_touch_scale(s: float) -> void:
	touch_scale = clampf(s, 0.8, 1.3)
	SaveSystem.set_touch_scale(touch_scale)
	touch_mode_changed.emit(is_touch_active())


func apply_quality_tier(tier: int, persist: bool = true) -> void:
	quality_tier = clampi(tier, 0, QUALITY_TIERS.size() - 1)
	if persist:
		SaveSystem.set_quality(quality_tier, true)
	var q: Dictionary = QUALITY_TIERS[quality_tier]
	_gov_step = 0
	_gov_raises = 0
	_gov_skip = 3.0
	_apply_viewport()
	var is_compat := RenderingServer.get_current_rendering_method() == "gl_compatibility"
	# Di WebGL 2 (gl_compatibility), shader LOW_SPEC memangkas 6-tap tekstur lantai, raytrace interior
	# gedung, & Burley/GGX tanpa mengurangi ketajaman resolusi 1:1 maupun siluet game.
	Pal.set_low_spec(bool(q["low_spec"]) or is_compat)
	var shadow_sz := int(q["shadow_size"])
	if shadow_sz > 0:
		if is_compat:
			shadow_sz = 1024 if quality_tier == 0 else 512
			RenderingServer.directional_soft_shadow_filter_set_quality(RenderingServer.SHADOW_QUALITY_HARD)
		RenderingServer.directional_shadow_atlas_set_size(shadow_sz, true)
	world_quality_changed.emit(quality_tier)


func quality(key: String) -> Variant:
	var step: Dictionary = GOV_STEPS[_gov_step]
	if key in step["off"]:
		return 0 if key in ["ssr", "vol"] else false
	var val: Variant = QUALITY_TIERS[quality_tier][key]
	var is_compat := RenderingServer.get_current_rendering_method() == "gl_compatibility"
	if key == "fx":
		var base_fx := float(val) * float(step["fx_mul"])
		if is_compat:
			base_fx *= 0.40 if _web_mobile else 0.55
		return base_fx
	if is_compat:
		# Bloom multi-pass & lampu dinamis sangat berat di WebGL 2 (gl_compatibility);
		# bayangan dinamis juga menggandakan draw call 2x di iGPU/Medium (shadow kontak tetap aktif),
		# sehingga mematikan shadow di Medium/Low/Mobile menjaga 60 FPS & resolusi 3D tetap 100% tajam!
		if key in ["fx_lights", "bloom", "lamps"]:
			return false
		if key == "shadows" and (_web_mobile or quality_tier >= 2):
			return false
	return val


func _apply_viewport() -> void:
	var vp := get_viewport()
	if vp == null:
		return
	var q: Dictionary = QUALITY_TIERS[quality_tier]
	var is_compat := RenderingServer.get_current_rendering_method() == "gl_compatibility"
	var sc := float(q["scale"]) * float(GOV_STEPS[_gov_step]["scale"])
	if OS.get_name() == "Web":
		# Cegah over-rendering HiDPI (1.25x-3x) yang membuang fillrate WebGL 2,
		# tetap jaga rasio piksel 1:1 tajam relatif terhadap piksel CSS.
		var target_dpr := 1.0
		if _web_dpr > target_dpr:
			sc = minf(sc, target_dpr / _web_dpr)
		var min_sc := (0.72 if _web_mobile else 0.78) / _web_dpr
		sc = maxf(sc, minf(min_sc, 1.0))
	else:
		sc = maxf(sc, 0.72)
	if sc >= 0.985:
		sc = 1.0
	if is_compat:
		# Di WebGL 2, MSAA 2X memakai renderbuffer multisample + resolve yang berat di ANGLE/iGPU;
		# aktifkan hanya di Ultra pada GPU diskrit agar 60 FPS mudah tercapai tanpa menurunkan ketajaman 1:1.
		var adapter := RenderingServer.get_video_adapter_name().to_lower()
		var is_discrete := adapter.contains("nvidia") or adapter.contains("geforce") or adapter.contains("rtx") or adapter.contains("gtx") or adapter.contains("radeon rx")
		var want_msaa := quality_tier == 0 and is_discrete and int(q["msaa"]) != Viewport.MSAA_DISABLED and _gov_step == 0 and not _web_mobile
		vp.msaa_3d = Viewport.MSAA_2X if want_msaa else Viewport.MSAA_DISABLED
		vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_DISABLED
	else:
		vp.msaa_3d = int(q["msaa"]) if _gov_step < 2 else Viewport.MSAA_DISABLED
		vp.screen_space_aa = int(q["ssaa"]) if _gov_step < 2 or int(q["ssaa"]) > 0 else Viewport.SCREEN_SPACE_AA_FXAA
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if sc < 0.99 and Atmosphere.forward_plus() else Viewport.SCALING_3D_MODE_BILINEAR
	vp.fsr_sharpness = 0.35
	vp.scaling_3d_scale = sc
	Atmosphere.apply_global_quality()


func _process(dt: float) -> void:
	# Hanya ukur performa selama gameplay 3D aktif (bukan menu, prolog, loading, cutscene, atau jeda).
	var cs := get_tree().current_scene
	var in_live_game := cs != null and cs.has_method("frame") and bool(cs.get("_live"))
	if not in_live_game or get_tree().paused or GameState.is_paused or GameState.cinematic_active or GameState.is_game_over or dt > 0.12 or not DisplayServer.window_is_focused():
		_gov_skip = maxf(_gov_skip, 1.2)
		_gov_acc = 0.0
		_gov_n = 0
		return
	if _gov_skip > 0.0:
		_gov_skip -= dt
		_gov_acc = 0.0
		_gov_n = 0
		return
	_gov_acc += dt
	_gov_n += 1
	if _gov_acc < GOV_WINDOW_SEC:
		return
	var ms := _gov_acc / float(_gov_n) * 1000.0
	_gov_acc = 0.0
	_gov_n = 0
	if ms > GOV_SLOW_MS and _gov_step < GOV_STEPS.size() - 1:
		_gov_fast_sec = 0.0
		var jump := 2 if ms > 50.0 and _gov_step + 2 < GOV_STEPS.size() else 1
		_set_gov_step(_gov_step + jump)
	elif ms < GOV_FAST_MS and _gov_step > 0 and _gov_raises < 6:
		_gov_fast_sec += GOV_WINDOW_SEC
		if _gov_fast_sec >= 5.0:
			_gov_fast_sec = 0.0
			_gov_raises += 1
			_set_gov_step(_gov_step - 1)
	else:
		_gov_fast_sec = 0.0


func _set_gov_step(k: int) -> void:
	_gov_step = k
	_gov_skip = 1.5
	_apply_viewport()
	world_quality_changed.emit(quality_tier)


func go_to_menu() -> void:
	AudioManager.stop_all_loops()
	AudioManager.stop_music()
	GameState.is_paused = false
	GameState.is_game_over = false
	GameState.cinematic_active = false
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	get_tree().change_scene_to_file(MAIN_MENU_SCENE)


func start_game(mode_name: String, stage: int = 1) -> void:
	AudioManager.stop_all_loops()
	GameState.mode = mode_name
	GameState.is_paused = false
	GameState.is_game_over = false
	GameState.cinematic_active = false
	game_start = {mode = mode_name, stage = clampi(stage, 1, 12), intro = true}
	if mode_name == "campaign" and stage <= 1 and bool(Config.campaign().get("prologue", {}).get("enabled", true)):
		get_tree().change_scene_to_file(PROLOGUE_SCENE)
	else:
		enter_game()


func enter_game() -> void:
	# musik menu lanjut sampai intro helikopter benar-benar tampil
	if game_start.mode != "campaign" or int(game_start.stage) > 1:
		AudioManager.stop_music()
	get_tree().change_scene_to_file(GAME_SCENE)
