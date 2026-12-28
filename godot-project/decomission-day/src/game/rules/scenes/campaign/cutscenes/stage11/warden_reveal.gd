extends RefCounted

# port dari src/scenes/campaign/cutscenes/stage11/wardenReveal.js

const Avatar = preload("res://src/game/rules/entities/avatar.gd")
const Cfg = preload("res://src/game/engine/cfg.gd")
const Dom = preload("res://src/game/engine/dom.gd")
const Inp = preload("res://src/game/engine/inp.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const NusantaraWarden = preload("res://src/game/rules/entities/nusantara_warden.gd")
const Plr = preload("res://src/game/rules/entities/plr.gd")
const Rig = preload("res://src/game/engine/rig.gd")
const Sfx = preload("res://src/game/engine/sfx.gd")
const St = preload("res://src/game/rules/core/st.gd")
const Stage11RootWorld = preload("res://src/game/rules/scenes/campaign/stages/stage11/stage11_root_world.gd")
const Stage11Runtime = preload("res://src/game/rules/scenes/campaign/stages/stage11/stage11_runtime.gd")

const S11_REVEAL_SHOTS := ["insert", "screen", "descent", "line"]
const SCREEN := Stage11RootWorld.S11_CONSOLE_SCREEN
const SCREEN_SHOT_MARGIN := 1.35
const WARDEN_SHOT_MARGIN := 1.15
const FOLLOW_RATE := 7.0

static var SHOT_CAM = null


static func _boot():
	SHOT_CAM = {
		insert = {x = 6.0, z = 18.0, lookY = "eye", face = "console"},
		screen = {x = 0.0, z = 0.0, lookY = SCREEN.y, fit = "screen"},
		descent = {x = 1.0, z = 1.0, lookY = 0.0, fit = "warden", follow = "warden"},
		line = {x = 27.0, z = 13.0, lookY = "eye", face = "camera"},
	}


static func frame_half_per_unit():
	return tan(Kit.or_((Rig.view_cam.get("fov") if Rig.view_cam else null), 50.0) * PI / 180.0 * 0.5)


static func rev():
	return Cfg.data.campaign.stage11.wardenReveal


static func upload_cap():
	return Cfg.data.campaign.stage11.upload.preBossFraction


static func descent():
	return Cfg.data.campaign.bosses.warden.descent


static func clamp01(k):
	return 0.0 if k < 0.0 else 1.0 if k > 1.0 else k


static func smooth(k):
	return k * k * (3.0 - 2.0 * k)


static func create_stage11_warden_reveal(_p1):
	var get_warden = _p1.get("getWarden")
	var set_upload = _p1.get("setUpload")
	var on_complete = _p1.get("onComplete")
	var shot = [-1.0]
	var t = [0.0]
	var hold = [-1.0]
	var active = [false]
	var done = [false]
	var landed = [false]
	var progress = [0.0]
	var skipped = [false]
	var cam = {x = 0.0, y = 0.0, z = 0.0}
	var look_y = [null]
	var eye_y = func(): return Rig.camera.position.y
	var face_yaw = func(mode):
		if mode == "camera":
			return atan2(cam.x, cam.z)
		return atan2(Stage11RootWorld.S11_INSERT.x - Stage11RootWorld.S11_INSERT_STAND.x, 0.0)
	var fit_screen_distance = func():
		var tan_y = frame_half_per_unit()
		var aspect = Kit.or_((Rig.view_cam.get("aspect") if Rig.view_cam else null), 1.6)
		return maxf(SCREEN.get("bezelH") * 0.5 * SCREEN_SHOT_MARGIN / tan_y, SCREEN.get("bezelW") * 0.5 * SCREEN_SHOT_MARGIN / (tan_y * maxf(0.2, aspect)))
	var fit_warden_distance = func():
		var env = NusantaraWarden.nusantara_warden_envelope()
		var tan_y = frame_half_per_unit()
		var aspect = Kit.or_((Rig.view_cam.get("aspect") if Rig.view_cam else null), 1.6)
		return maxf(env.get("top") * 0.5 * WARDEN_SHOT_MARGIN / tan_y, env.get("spanRadius") * WARDEN_SHOT_MARGIN / (tan_y * maxf(0.2, aspect)))
	var warden_focus_y = func():
		var w = get_warden.call()
		return Kit.or_(Kit.g(Kit.g(Kit.g(Kit.g(w, "parts"), "group"), "position"), "y"), 0.0) + NusantaraWarden.nusantara_warden_envelope().get("centreY")
	var place_follow_cam = func():
		var d = fit_warden_distance.call()
		var h = sqrt(maxf(1.0, d * d - cam.y * cam.y))
		var k = Kit.or_(Kit.hypot(SHOT_CAM.get("descent").x, SHOT_CAM.get("descent").z), 1.0)
		cam.x = SHOT_CAM.get("descent").x / k * h
		cam.z = SHOT_CAM.get("descent").z / k * h
	var cut_to = func(index):
		shot[0] = index
		t[0] = 0.0
		hold[0] = -1.0
		var key = S11_REVEAL_SHOTS[index]
		var c = SHOT_CAM[key]
		look_y[0] = warden_focus_y.call() if c.get("fit") == "warden" else eye_y.call() if c.get("lookY") == "eye" else c.get("lookY")
		cam.x = c.x
		cam.z = c.z
		cam.y = look_y[0] - eye_y.call()
		if c.get("fit") == "screen":
			var d = fit_screen_distance.call()
			cam.x = sqrt(maxf(1.0, d * d - cam.y * cam.y))
		if key == "insert":
			Rig.set_cine_focus(Stage11RootWorld.S11_INSERT_STAND.x - 3.0, Stage11RootWorld.S11_INSERT_STAND.z, true)
			Avatar.set_avatar_radio_pose(true, face_yaw.call(c.get("face")), "consoleWork", 0.0)
			Stage11Runtime.queue_stage11_dialogue("insertDrive")
		elif key == "screen":
			Rig.set_cine_focus(Stage11RootWorld.S11_INSERT.x + SCREEN.get("dx"), Stage11RootWorld.S11_INSERT.z, true)
			Stage11Runtime.queue_stage11_dialogue("uploadAccepted")
			Stage11Runtime.queue_stage11_dialogue("uploadStalled")
		elif key == "descent":
			Rig.set_cine_focus(Stage11RootWorld.S11_WARDEN_HOME.x, Stage11RootWorld.S11_WARDEN_HOME.z, true)
			NusantaraWarden.activate_nusantara_warden(get_warden.call(), null, {drop = true})
			look_y[0] = warden_focus_y.call()
			cam.y = look_y[0] - eye_y.call()
			place_follow_cam.call()
			Sfx.play_sfx(Sfx.sfx_robot_spawn, 0.6)
		else:
			Rig.set_cine_focus(Stage11RootWorld.S11_INSERT_STAND.x - 2.0, Stage11RootWorld.S11_INSERT_STAND.z, true)
			Avatar.set_avatar_radio_pose(true, face_yaw.call(c.get("face")), "wardenSighted", 0.0)
			Stage11Runtime.queue_stage11_dialogue("wardenSighted")
	var face_to = func(x, z):
		if Inp.aim_point != null:
			Inp.aim_point = Vector3(x, Rig.camera.position.y - Cfg.data.player.eyeHeight, z)
	var sync_pose = func(gesture):
		var line = Stage11Runtime.stage11_dialogue_debug()
		var p = float(line.get("chars")) / line.get("text").length() if Kit.truthy(line.get("text")) and line.get("text").length() else 0.0
		Avatar.set_avatar_radio_pose(true, face_yaw.call(Kit.g(Kit.at(SHOT_CAM, S11_REVEAL_SHOTS[shot[0]]), "face")), gesture, clamp01(p))
	var finish = func():
		if not active[0]:
			return
		active[0] = false
		done[0] = true
		shot[0] = -1.0
		hold[0] = -1.0
		progress[0] = upload_cap()
		Kit.opt_call(set_upload, [progress[0]])
		var w = get_warden.call()
		if w and not w.get("active"):
			NusantaraWarden.activate_nusantara_warden(w, null, {drop = false})
		if w and w.get("phase") == "descent":
			w.parts.group.position.y = 0.0
			w.landed = true
			w.phase = "reveal"
			w.phaseT = 0.0
		Avatar.set_avatar_radio_pose(false)
		Stage11RootWorld.hold_stage11_root_occluders(false)
		Rig.set_cine_focus(null)
		Dom.set_cine_bars(false)
		St.set_cinematic_active(false)
		Dom.hide_cutscene_skip()
		Inp.release_inputs()
		Plr.clear_move_target()
		Kit.opt_call(on_complete, [{skipped = skipped[0]}])
	var start = func(_a0 = null, _a1 = null):
		if active[0] or done[0]:
			return false
		active[0] = true
		skipped[0] = false
		landed[0] = false
		progress[0] = 0.0
		Inp.release_inputs()
		Plr.clear_move_target()
		St.set_cinematic_active(true)
		Dom.set_cine_bars(true)
		Stage11RootWorld.hold_stage11_root_occluders(true)
		face_to.call(Stage11RootWorld.S11_INSERT.x, Stage11RootWorld.S11_INSERT.z)
		var _fn1 = func():
			skipped[0] = true
			finish.call()
		Dom.show_cutscene_skip(_fn1)
		cut_to.call(0.0)
		return true
	var update = func(dt = null):
		if not active[0]:
			return
		t[0] += dt
		var r = rev()
		var key = S11_REVEAL_SHOTS[shot[0]]
		if key == "insert":
			var sec = maxf(0.1, r.get("insertSec"))
			progress[0] = upload_cap() * smooth(clamp01(t[0] / sec))
			Kit.opt_call(set_upload, [progress[0]])
			sync_pose.call("consoleWork")
			if t[0] >= sec:
				cut_to.call(1.0)
			return
		if key == "screen":
			progress[0] = upload_cap()
			Kit.opt_call(set_upload, [progress[0]])
			if t[0] >= maxf(0.1, r.get("screenSec")):
				cut_to.call(2.0)
			return
		if key == "descent":
			var target = warden_focus_y.call()
			look_y[0] += (target - look_y[0]) * (1.0 - exp(-FOLLOW_RATE * dt))
			cam.y = look_y[0] - eye_y.call()
			place_follow_cam.call()
			var wp = Kit.g(Kit.g(Kit.g(get_warden.call(), "parts"), "group"), "position")
			if wp != null:
				Rig.set_cine_focus(wp.x, wp.z, false)
			var w = get_warden.call()
			if not landed[0] and w and w.get("landed"):
				landed[0] = true
				Stage11Runtime.queue_stage11_dialogue("wardenWake")
			var d = descent()
			if t[0] >= maxf(0.0, Kit.or_(d.get("hoverSec"), 0.0)) + maxf(0.1, d.get("sec")) + maxf(0.0, r.get("descentHoldSec")):
				cut_to.call(3.0)
			return
		sync_pose.call("wardenSighted")
		if hold[0] < 0.0:
			if Stage11Runtime.stage11_dialogue_idle():
				hold[0] = 0.0
		else:
			hold[0] += dt
			if hold[0] >= maxf(0.0, r.get("lineHoldSec")):
				finish.call()
	var reset = func():
		if active[0]:
			Avatar.set_avatar_radio_pose(false)
			Stage11RootWorld.hold_stage11_root_occluders(false)
			Rig.set_cine_focus(null)
			Dom.set_cine_bars(false)
			St.set_cinematic_active(false)
			Dom.hide_cutscene_skip()
		active[0] = false
		done[0] = false
		skipped[0] = false
		shot[0] = -1.0
		t[0] = 0.0
		hold[0] = -1.0
		landed[0] = false
		progress[0] = 0.0
	var _fn1 = func():
		var _fn1 = func():
			var d = Kit.hypot(cam.x, cam.y, cam.z)
			var hh = d * frame_half_per_unit()
			return {
				level = absf(cam.y - (look_y[0] - Rig.camera.position.y)) < 1.0e-9, distance = d, halfHeight = hh,
				top = look_y[0] + hh, bottom = look_y[0] - hh,
			}
		return {
			active = active[0], done = done[0], skipped = skipped[0], shot = shot[0],
			shotKey = S11_REVEAL_SHOTS[shot[0]] if shot[0] >= 0.0 else null, shots = S11_REVEAL_SHOTS.size(),
			t = t[0], hold = hold[0], landed = landed[0], progress = progress[0],
			stalled = (S11_REVEAL_SHOTS[shot[0]] == "screen" if active[0] else false),
			wardenY = Kit.nn(Kit.g(Kit.g(Kit.g(Kit.g(get_warden.call(), "parts"), "group"), "position"), "y"), null),
			uploadCap = upload_cap(), cam = Kit.merge([cam, {lookY = look_y[0]}]),
			frame = _fn1.call() if shot[0] >= 0.0 else null,
			screenFocus = {
				x = Stage11RootWorld.S11_INSERT.x + SCREEN.get("dx"), y = SCREEN.y, bezelH = SCREEN.get("bezelH"),
				bezelW = SCREEN.get("bezelW"), margin = SCREEN_SHOT_MARGIN, fitDistance = fit_screen_distance.call(),
			},
			descent = Kit.merge([descent()]),
			follow = {
				lookY = look_y[0],
				targetY = warden_focus_y.call() if shot[0] >= 0.0 and Kit.g(Kit.at(SHOT_CAM, S11_REVEAL_SHOTS[shot[0]]), "follow") == "warden" else null,
				envelope = NusantaraWarden.nusantara_warden_envelope(), margin = WARDEN_SHOT_MARGIN,
				fitDistance = fit_warden_distance.call(),
			},
		}
	return {
		start = start, update = update, reset = reset, isActive = func(): return active[0],
		isDone = func(): return done[0], camOffset = func(): return cam if active[0] else null,
		camLookY = func(): return look_y[0] if active[0] else null,
		uploadProgress = func(): return progress[0],
		isStalled = func(): return (S11_REVEAL_SHOTS[shot[0]] == "screen" if active[0] else false),
		debug = _fn1,
	}
