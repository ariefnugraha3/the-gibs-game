extends RefCounted

## Masukan pemain: kursor bidik, tombol, dan aturan kapan tiap aksi boleh.

const Barrels = preload("res://src/game/rules/entities/barrels.gd")
const Dom = preload("res://src/game/engine/dom.gd")
const Game = preload("res://src/game/rules/core/game.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Modals = preload("res://src/game/engine/modals.gd")
const PauseMenu = preload("res://src/game/engine/pause_menu.gd")
const Plr = preload("res://src/game/rules/entities/plr.gd")
const Rig = preload("res://src/game/engine/rig.gd")
const SceneMan = preload("res://src/game/rules/core/scene_man.gd")
const St = preload("res://src/game/rules/core/st.gd")
const Weapons = preload("res://src/game/rules/entities/weapons.gd")

static var aim_point := Vector3(0, 0, -1)
static var cursor := Vector2.ZERO
static var has_started := false
static var touch_aim_active := false
static var assist_locked := false
static var assist_target := Vector3.ZERO
static var _cursor_override = null
static var _escape_down := false
static var _touch_fire := false
static var _snap_fire_t := 0.0
static var _last_touch_aim := Vector2(1.0, 0.0)


static func reset():
	aim_point = Vector3(0, 0, -1)
	has_started = false
	touch_aim_active = false
	assist_locked = false
	assist_target = Vector3.ZERO
	_cursor_override = null
	_escape_down = false
	_touch_fire = false
	_snap_fire_t = 0.0
	_last_touch_aim = Vector2(1.0, 0.0)
	Plr.analog_move = Vector2.ZERO


static func touch() -> bool:
	return SceneRouter.is_touch_active()


static func cursor_visible() -> bool:
	if _cursor_override != null:
		return _cursor_override
	return has_started and not St.is_paused and not St.is_game_over


static func set_aim_cursor_override(value = null):
	_cursor_override = null if value == null else Kit.truthy(value)


static func update_topdown_aim():
	if Rig.view_cam == null or St.is_paused or St.is_game_over:
		return
	var o := Rig.view_cam.project_ray_origin(cursor)
	var d := Rig.view_cam.project_ray_normal(cursor)
	var p := Rig.camera.position
	var feet_y: float = p.y - Plr.eye_h_cur
	var t := (feet_y - o.y) / (d.y if d.y != 0.0 else -1e-6)
	aim_point = Vector3(o.x + d.x * t, feet_y, o.z + d.z * t)
	var dx := aim_point.x - p.x
	var dz := aim_point.z - p.z
	if dx * dx + dz * dz > 1e-6:
		Rig.camera.rotation = Vector3(0.0, atan2(-dx, -dz), 0.0)


static func release_pointer():
	free_mouse()


static func free_mouse():
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)


static func grab_mouse():
	if not touch() and DisplayServer.get_name() != "headless":
		Input.set_mouse_mode(Input.MOUSE_MODE_HIDDEN if OS.get_name() == "Web" else Input.MOUSE_MODE_CONFINED_HIDDEN)


## Kendali kembali ke pemain: tutup semua layar tunggu lalu lanjutkan permainan.
static func request_lock():
	var first := PauseMenu.is_start_prompt_open()
	has_started = true
	PauseMenu.hide_pause_menu()
	if first:
		cursor = Vector2(Kit.view_w(), Kit.view_h()) * 0.5
	grab_mouse()
	St.set_paused(false)


static func resume_from_pause():
	if not PauseMenu.is_pause_menu_open():
		return
	request_lock()


static func pause_game():
	if St.is_paused or St.is_game_over or not has_started:
		return
	St.set_paused(true)
	release_inputs()
	PauseMenu.show_pause_menu()


static func release_inputs():
	_escape_down = false
	_touch_fire = false
	_snap_fire_t = 0.0
	touch_aim_active = false
	assist_locked = false
	Plr.analog_move = Vector2.ZERO
	St.mouse.isDown = false
	Weapons.set_aiming(false)
	Plr.clear_move_target()
	for k in St.keys:
		St.keys[k] = false
	if SceneMan.active_scene:
		SceneMan.active_scene.release_scene_inputs()


static func _allows(what: String) -> bool:
	return SceneMan.active_scene == null or not is_same(SceneMan.active_scene.allows_player_action(what), false)


static func _shop_active() -> bool:
	return SceneMan.active_scene != null and Kit.truthy(SceneMan.active_scene.shop_active())


static func pointer(button: int, down: bool):
	# nomor tombol mengikuti konvensi aturan: 0 kiri, 2 kanan
	var b := {MOUSE_BUTTON_LEFT: 0.0, MOUSE_BUTTON_RIGHT: 2.0, MOUSE_BUTTON_MIDDLE: 1.0}.get(button, -1.0) as float
	if b < 0.0:
		return
	var sc = SceneMan.active_scene
	if down:
		if St.is_paused or St.is_game_over or St.cinematic_active:
			return
		if sc and is_same(sc.pointer_input(b, true), true):
			return
		if b == 2.0:
			if _allows("moveTarget"):
				Plr.set_move_target(aim_point.x, aim_point.z)
			return
		if b == 0.0:
			St.mouse.isDown = true
	else:
		if sc and is_same(sc.pointer_input(b, false), true):
			return
		if b == 0.0:
			St.mouse.isDown = false


static func haptic(ms: int) -> void:
	if touch() and OS.get_name() in ["Android", "iOS", "Web"]:
		Input.vibrate_handheld(ms)


static func dodge():
	if not St.is_paused and not St.is_game_over and not St.cinematic_active and _allows("dodge"):
		Plr.try_dodge()
		haptic(16)


static func melee():
	if not St.is_paused and not St.is_game_over and not St.cinematic_active and _allows("melee"):
		Weapons.try_melee()
		haptic(18)


static func medkit():
	if not St.is_paused and not St.is_game_over and not St.cinematic_active:
		Weapons.use_medkit()
		haptic(14)


static func weapon_key(k: String):
	if not St.is_paused and not St.is_game_over and not St.cinematic_active:
		Weapons.try_switch_key(k)
		haptic(10)


## Tap singkat di zona tembak HP: otomatis bidik musuh terdekat di layar lalu lepaskan tembakan cepat.
static func quick_fire() -> void:
	if St.is_paused or St.is_game_over or St.cinematic_active or is_instance_valid(Modals.cur):
		return
	if Rig.view_cam != null and SceneRouter.aim_assist:
		var best := _find_assist_target(Vector2.ZERO, true)
		if best.has("pos"):
			var tp: Vector3 = best["pos"]
			assist_locked = true
			assist_target = tp
			cursor = Rig.view_cam.unproject_position(tp)
	_snap_fire_t = 0.16
	haptic(10)


static func scene_key(k: String, down: bool, code: String, echo := false) -> bool:
	if down and (St.is_paused or St.is_game_over or St.cinematic_active):
		return false
	return SceneMan.active_scene != null and is_same(SceneMan.active_scene.key_input(k, down, code), true)


const NAMES := {KEY_SPACE: [" ", "Space"], KEY_ENTER: ["enter", "Enter"], KEY_KP_ENTER: ["enter", "NumpadEnter"], KEY_SHIFT: ["shift", "ShiftLeft"], KEY_TAB: ["tab", "Tab"], KEY_ESCAPE: ["escape", "Escape"], KEY_UP: ["arrowup", "ArrowUp"], KEY_DOWN: ["arrowdown", "ArrowDown"], KEY_LEFT: ["arrowleft", "ArrowLeft"], KEY_RIGHT: ["arrowright", "ArrowRight"]}


## Mengembalikan true bila tombol sudah ditangani.
static func key(ev: InputEventKey) -> bool:
	var code := ev.physical_keycode if ev.physical_keycode != KEY_NONE else ev.keycode
	var n: Array = NAMES.get(code, [])
	var k: String = n[0] if n.size() else OS.get_keycode_string(code).to_lower()
	var cs: String = n[1] if n.size() else ("Key" + k.to_upper() if k.length() == 1 and k >= "a" and k <= "z" else "Digit" + k)
	if not ev.pressed:
		if code == KEY_ESCAPE:
			_escape_down = false
		if scene_key(k, false, cs):
			return true
		if St.keys.has(k):
			St.keys[k] = false
		return false
	if code == KEY_ESCAPE:
		if ev.echo or _escape_down:
			return true
		_escape_down = true
		if Dom.over and Dom.over.console_open():
			Dom.over.console(false)
			return true
		if PauseMenu.is_pause_menu_open():
			resume_from_pause()
			return true
	if PauseMenu.is_start_prompt_open():
		if not ev.echo:
			request_lock()
		return true
	if PauseMenu.is_pause_menu_open():
		return true
	if code == KEY_ESCAPE:
		if _shop_active():
			SceneMan.active_scene.shop_key(k)
		elif not St.is_paused:
			pause_game()
		return true
	if code == KEY_QUOTELEFT:
		if Dom.over and not ev.echo:
			if Dom.over.console_open():
				Dom.over.console(false)
			elif (has_started or St.cinematic_active) and not Dom.over.is_loading() and (not St.is_paused or _shop_active() or St.is_game_over):
				Dom.over.console(true)
		return true
	if Dom.over and Dom.over.console_open():
		return false
	if St.cinematic_active:
		if (k == " " or k == "enter") and not St.is_paused and not ev.echo:
			Dom.trigger_cutscene_skip()
		return true
	if _shop_active():
		if Modals.wants_ui_keys():
			return false
		if not ev.echo:
			SceneMan.active_scene.shop_key(k)
		return true
	if scene_key(k, true, cs, ev.echo):
		return true
	if St.keys.has(k):
		St.keys[k] = true
		Plr.clear_move_target()
	if ev.echo:
		return false
	match k:
		"shift": dodge()
		"f": melee()
		"1", "2", "3", "q": weapon_key(k)
		"4": medkit()
		" ":
			if St.is_game_over:
				Game.activate_game_over_primary()
	return false


## Cari target aim-assist terdekat dalam kerucut bidikan (robot terlihat & barel peledak).
static func _find_assist_target(aim_2d: Vector2, any_dir: bool) -> Dictionary:
	if Rig.camera == null or Rig.view_cam == null:
		return {}
	var p := Rig.camera.position
	var max_r := 250.0
	var max_r2 := max_r * max_r
	var wdir := Vector2.ZERO
	if not any_dir:
		var wx: float = -aim_2d.y * Rig.SCREEN_UP.x - aim_2d.x * Rig.SCREEN_LEFT.x
		var wz: float = -aim_2d.y * Rig.SCREEN_UP.z - aim_2d.x * Rig.SCREEN_LEFT.z
		wdir = Vector2(wx, wz)
		if wdir.length_squared() < 1e-6:
			return {}
		wdir = wdir.normalized()
	var min_dot := -1.0 if any_dir else 0.968 # ~14.5 derajat kerucut halus
	var best_score := 1e9
	var best_pos := Vector3.ZERO
	var found := false
	for z: Dictionary in St.robots:
		var m: Node3D = z.get("mesh")
		if m == null or not m.visible or z.get("hp", 0.0) <= 0.0:
			continue
		var mp := m.position
		var dx := mp.x - p.x
		var dz := mp.z - p.z
		var d2 := dx * dx + dz * dz
		if d2 < 9.0 or d2 > max_r2 or not Rig.on_screen(mp, 12.0):
			continue
		var d := sqrt(d2)
		var dot := 1.0 if any_dir else (dx * wdir.x + dz * wdir.y) / d
		if dot < min_dot:
			continue
		var score := (1.0 - dot) * 4.2 + (d / max_r) * 0.45
		if score < best_score:
			best_score = score
			best_pos = Vector3(mp.x, mp.y + 6.0 * float(Kit.or_(z.get("scl"), 1.0)), mp.z)
			found = true
	if Barrels.barrels != null:
		for bar: Dictionary in Barrels.barrels:
			var dx := float(bar.x) - p.x
			var dz := float(bar.z) - p.z
			var d2 := dx * dx + dz * dz
			if d2 < 16.0 or d2 > max_r2:
				continue
			var bp := Vector3(float(bar.x), float(bar.y), float(bar.z))
			if not Rig.on_screen(bp, 10.0):
				continue
			var d := sqrt(d2)
			var dot := 1.0 if any_dir else (dx * wdir.x + dz * wdir.y) / d
			if dot < maxf(min_dot, 0.985): # barel hanya terkunci bila diarahkan cukup tepat
				continue
			var score := (1.0 - dot) * 4.2 + (d / max_r) * 0.55 + 0.08
			if score < best_score:
				best_score = score
				best_pos = bp
				found = true
	return {"pos": best_pos} if found else {}


## Kontrol sentuh: stik kiri analog 360° mulus, stik kanan bidik + aim-assist + auto-fire.
static func pump_touch(t: TouchControls, dt := 0.016):
	if not touch() or St.is_paused or St.is_game_over or St.cinematic_active or is_instance_valid(Modals.cur):
		Plr.analog_move = Vector2.ZERO
		touch_aim_active = false
		assist_locked = false
		if _touch_fire:
			_touch_fire = false
			pointer(MOUSE_BUTTON_LEFT, false)
		return
	var m := t.move_vec
	var moving_stick := m.length() >= 0.12
	Plr.analog_move = m if moving_stick else Vector2.ZERO
	if moving_stick:
		Plr.clear_move_target()
	# Tetap kirim event tombol scene (Stage 8 kendaraan & Stage 10 pesawat) dengan ambang responsif 0.22
	var is_custom_ctrl: bool = SceneMan.active_scene != null and Kit.truthy(SceneMan.active_scene.has_hook("update_player_control"))
	for e in [["w", -m.y], ["s", m.y], ["a", -m.x], ["d", m.x]]:
		var on: bool = e[1] > 0.22
		if St.keys[e[0]] != on:
			if not scene_key(e[0], on, "Key" + (e[0] as String).to_upper()):
				if is_custom_ctrl:
					St.keys[e[0]] = on
				elif not on:
					St.keys[e[0]] = false
	var air_mode: bool = SceneMan.active_scene != null and SceneMan.active_scene.id() == "campaign-10"
	var aim_len := t.aim_vec.length()
	touch_aim_active = (not air_mode) and (aim_len > 0.10 or _snap_fire_t > 0.0)
	assist_locked = false
	if aim_len > 0.10 and not air_mode and Rig.view_cam != null:
		var dir2 := t.aim_vec / aim_len
		_last_touch_aim = dir2
		var base_cur := Rig.view_cam.unproject_position(Rig.camera.position) + dir2 * Kit.view_h() * 0.34
		if SceneRouter.aim_assist:
			var best := _find_assist_target(dir2, false)
			if best.has("pos"):
				assist_locked = true
				assist_target = best["pos"]
				var tcur := Rig.view_cam.unproject_position(assist_target)
				cursor = base_cur.lerp(tcur, 0.88)
			else:
				cursor = base_cur
		else:
			cursor = base_cur
	elif _snap_fire_t <= 0.0 and moving_stick and not air_mode and Rig.view_cam != null and Rig.camera != null:
		var mdir := m / m.length()
		var walk_cur := Rig.view_cam.unproject_position(Rig.camera.position) + mdir * Kit.view_h() * 0.24
		cursor = cursor.lerp(walk_cur, clampf(dt * 12.0, 0.0, 1.0))
	if _snap_fire_t > 0.0:
		_snap_fire_t = maxf(0.0, _snap_fire_t - dt)
	var want_fire: bool = (t.is_shooting or _snap_fire_t > 0.0) and not air_mode
	if want_fire != _touch_fire:
		_touch_fire = want_fire
		pointer(MOUSE_BUTTON_LEFT, _touch_fire)
