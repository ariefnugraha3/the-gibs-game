extends RefCounted

## Masukan pemain: kursor bidik, tombol, dan aturan kapan tiap aksi boleh.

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
static var _cursor_override = null
static var _escape_down := false
static var _touch_fire := false


static func reset():
	aim_point = Vector3(0, 0, -1)
	has_started = false
	_cursor_override = null
	_escape_down = false
	_touch_fire = false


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


static func dodge():
	if not St.is_paused and not St.is_game_over and not St.cinematic_active and _allows("dodge"):
		Plr.try_dodge()


static func melee():
	if not St.is_paused and not St.is_game_over and not St.cinematic_active and _allows("melee"):
		Weapons.try_melee()


static func medkit():
	if not St.is_paused and not St.is_game_over and not St.cinematic_active:
		Weapons.use_medkit()


static func weapon_key(k: String):
	if not St.is_paused and not St.is_game_over and not St.cinematic_active:
		Weapons.try_switch_key(k)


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


## Kontrol sentuh: stik kiri jadi tombol arah, stik kanan jadi kursor + tembak.
static func pump_touch(t: TouchControls):
	if not touch() or St.is_paused or St.is_game_over or St.cinematic_active:
		return
	var m := t.move_vec
	for e in [["w", -m.y], ["s", m.y], ["a", -m.x], ["d", m.x]]:
		var on: bool = e[1] > 0.38
		if St.keys[e[0]] != on:
			if not scene_key(e[0], on, "Key" + (e[0] as String).to_upper()):
				St.keys[e[0]] = on
				if on:
					Plr.clear_move_target()
	if t.aim_vec.length() > 0.15:
		cursor = Rig.view_cam.unproject_position(Rig.camera.position) + t.aim_vec.normalized() * Kit.view_h() * 0.32
	if t.is_shooting != _touch_fire:
		_touch_fire = t.is_shooting
		pointer(MOUSE_BUTTON_LEFT, _touch_fire)
