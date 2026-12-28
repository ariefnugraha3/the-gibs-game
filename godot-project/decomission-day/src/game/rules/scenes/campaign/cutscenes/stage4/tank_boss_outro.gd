extends RefCounted

# port dari src/scenes/campaign/cutscenes/stage4/tankBossOutro.js

const Avatar = preload("res://src/game/rules/entities/avatar.gd")
const Cfg = preload("res://src/game/engine/cfg.gd")
const Dlg = preload("res://src/game/engine/dlg.gd")
const Dom = preload("res://src/game/engine/dom.gd")
const Inp = preload("res://src/game/engine/inp.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Rig = preload("res://src/game/engine/rig.gd")
const St = preload("res://src/game/rules/core/st.gd")

static var TANK_BOSS_OUTRO_DIALOGUE = null


static func _boot():
	TANK_BOSS_OUTRO_DIALOGUE = Dlg.dialogue_list("campaign.tankBossOutro")


static func lerp_(a, b, k):
	return a + (b - a) * k


static func clamp01(k):
	return 0.0 if k < 0.0 else 1.0 if k > 1.0 else k


static func smooth(k):
	return k * k * (3.0 - 2.0 * k)


static func create_tank_boss_outro(_p1):
	var get_tank = _p1.get("getTank")
	var on_complete = _p1.get("onComplete")
	var cine = [null]
	var done = [false]
	var saved_fog = [null]
	var dialogue_current = [null]
	var dialogue_queue = [[]]
	var dialogue_seen = [[]]
	var dialogue_t = [0.0]
	var dialogue_chars = [0.0]
	var cam_off = {x = Rig.CAM_OFF_DEFAULT.x, y = Rig.CAM_OFF_DEFAULT.y, z = Rig.CAM_OFF_DEFAULT.z}
	var focus = {x = 0.0, z = 0.0}
	var sec = func(key, fallback):
		var c = Kit.or_(Cfg.data.campaign.get("tankOutro"), {})
		return c[key] if Kit.at(c, key) != null else fallback
	var set_camera = func(azimuth, distance, height, fx, fz):
		cam_off.x = sin(azimuth) * distance
		cam_off.y = height
		cam_off.z = cos(azimuth) * distance
		focus.x = fx
		focus.z = fz
		Rig.set_cine_focus(fx, fz, true)
	var render_dialogue = func():
		if not dialogue_current[0]:
			Dom.hide_stage_radio_dialogue()
			return
		dialogue_chars[0] = maxf(0.0, minf(dialogue_current[0].get("text").length(), Kit.i32(dialogue_chars[0])))
		Dom.show_stage_radio_dialogue(dialogue_current[0].get("speaker"), Kit.substr(dialogue_current[0].get("text"), 0.0, dialogue_chars[0]), dialogue_chars[0] < dialogue_current[0].get("text").length())
	var begin_next_dialogue = func():
		dialogue_current[0] = Kit.or_(dialogue_queue[0].pop_front(), null)
		dialogue_t[0] = 0.0
		dialogue_chars[0] = 0.0
		if dialogue_current[0]:
			dialogue_seen[0].append(dialogue_current[0].get("key"))
		render_dialogue.call()
	var update_dialogue = func(dt):
		if not dialogue_current[0]:
			return
		var d = Cfg.data.campaign.dialogue
		var cps = maxf(1.0, d.get("cps"))
		var hold_sec = maxf(0.0, d.get("holdSec"))
		dialogue_t[0] += dt
		while dialogue_current[0]:
			var line_sec = dialogue_current[0].get("text").length() / cps + hold_sec
			if dialogue_t[0] < line_sec:
				dialogue_chars[0] = floorf(dialogue_t[0] * cps)
				render_dialogue.call()
				return
			dialogue_chars[0] = dialogue_current[0].get("text").length()
			render_dialogue.call()
			dialogue_t[0] -= line_sec
			begin_next_dialogue.call()
	var sync_radio_gesture = func():
		if cine[0] == null or cine[0].get("phase") != "radio" or not dialogue_current[0]:
			return
		var progress = float(dialogue_chars[0]) / dialogue_current[0].get("text").length() if dialogue_current[0].get("text").length() > 0.0 else 1.0
		Avatar.set_avatar_radio_pose(true, cine[0].get("radioYaw"), dialogue_current[0].get("key"), progress)
	var begin_radio_shot = func():
		var tank = get_tank.call()
		var px = Rig.camera.position.x
		var pz = Rig.camera.position.z
		var tx = Kit.nn(Kit.g(Kit.g(Kit.g(Kit.g(tank, "parts"), "group"), "position"), "x"), px)
		var tz = Kit.nn(Kit.g(Kit.g(Kit.g(Kit.g(tank, "parts"), "group"), "position"), "z"), pz + 1.0)
		var yaw = atan2(tx - px, tz - pz)
		cine[0].phase = "radio"
		cine[0].t = 0.0
		cine[0].radioYaw = yaw
		cine[0].radioAz = yaw + 0.68
		dialogue_queue[0] = TANK_BOSS_OUTRO_DIALOGUE.map(func(line): return Kit.merge([line]))
		begin_next_dialogue.call()
		sync_radio_gesture.call()
		set_camera.call(cine[0].get("radioAz"), 46.0, 25.0, px, pz)
	var begin_fade = func():
		cine[0].phase = "fade"
		cine[0].t = 0.0
		Dom.hide_stage_radio_dialogue()
		Dom.set_cine_fade(1.0, sec.call("fadeSec", 0.8))
	var finish = func():
		if cine[0] == null:
			return
		cine[0] = null
		done[0] = true
		dialogue_current[0] = null
		dialogue_queue[0] = []
		dialogue_t[0] = 0.0
		dialogue_chars[0] = 0.0
		Dom.hide_stage_radio_dialogue()
		Dom.hide_cutscene_skip()
		Avatar.set_avatar_radio_pose(false)
		Rig.set_cine_focus(null)
		Dom.set_cine_bars(false)
		St.set_cinematic_active(false)
		Dom.set_cine_fade(0.0, 0.0)
		if saved_fog[0] != null and Kit.g(Rig.scene, "fog"):
			Rig.scene.fog.near = saved_fog[0].get("near")
			Rig.scene.fog.far = saved_fog[0].get("far")
		saved_fog[0] = null
		if on_complete:
			on_complete.call()
	var start = func(_a0 = null, _a1 = null):
		var tank = get_tank.call()
		if cine[0] != null or done[0] or not tank or not tank.get("dead"):
			return false
		Inp.release_inputs()
		St.set_cinematic_active(true)
		Dom.set_cine_bars(true)
		Dom.set_cine_fade(0.0, 0.0)
		Dom.hide_stage_radio_dialogue()
		Avatar.set_avatar_radio_pose(false)
		if Kit.g(Rig.scene, "fog"):
			saved_fog[0] = {near = Rig.scene.get("fog").get("near"), far = Rig.scene.get("fog").get("far")}
		var to_player = atan2(Rig.camera.position.x - tank.get("parts").get("group").position.x, Rig.camera.position.z - tank.get("parts").get("group").position.z)
		cine[0] = {phase = "tank", t = 0.0, tankAz = to_player - 0.34, radioAz = 0.0, radioYaw = 0.0}
		set_camera.call(cine[0].get("tankAz"), 72.0, 36.0, tank.get("parts").get("group").position.x, tank.get("parts").get("group").position.z)
		if Kit.g(Rig.scene, "fog"):
			Rig.scene.fog.near = 120.0
			Rig.scene.fog.far = 950.0
		Dom.show_cutscene_skip(finish)
		return true
	var update = func(dt = null):
		if cine[0] == null:
			return
		cine[0].t += dt
		var tank = get_tank.call()
		if cine[0].get("phase") == "tank":
			var dur = maxf(0.01, sec.call("tankShotMinSec", 3.0))
			var k = smooth(clamp01(cine[0].get("t") / dur))
			var tp = Kit.or_(Kit.g(Kit.g(Kit.g(tank, "parts"), "group"), "position"), Kit.g(Rig.camera, "position"))
			set_camera.call(cine[0].get("tankAz"), lerp_(72.0, 58.0, k), lerp_(36.0, 30.0, k), tp.x, tp.z)
			if cine[0].get("t", NAN) >= dur and Kit.g(tank, "deathPhase") == "wreck":
				begin_radio_shot.call()
			return
		if cine[0].get("phase") == "radio":
			var px = Rig.camera.position.x
			var pz = Rig.camera.position.z
			var push_sec = maxf(0.01, sec.call("radioPushSec", 3.0))
			var k = smooth(clamp01(cine[0].get("t") / push_sec))
			set_camera.call(cine[0].get("radioAz"), lerp_(46.0, 39.0, k), lerp_(25.0, 22.0, k), px, pz)
			update_dialogue.call(dt)
			if dialogue_current[0]:
				sync_radio_gesture.call()
			elif not dialogue_queue[0].size():
				begin_fade.call()
			return
		if cine[0].get("phase") == "fade" and cine[0].get("t", NAN) >= maxf(0.0, sec.call("fadeSec", 0.8)):
			finish.call()
	var reset = func():
		cine[0] = null
		done[0] = false
		dialogue_current[0] = null
		dialogue_queue[0] = []
		dialogue_seen[0] = []
		dialogue_t[0] = 0.0
		dialogue_chars[0] = 0.0
		Dom.hide_stage_radio_dialogue()
		Dom.hide_cutscene_skip()
		Avatar.set_avatar_radio_pose(false)
		Rig.set_cine_focus(null)
		Dom.set_cine_bars(false)
		Dom.set_cine_fade(0.0, 0.0)
		St.set_cinematic_active(false)
		if saved_fog[0] != null and Kit.g(Rig.scene, "fog"):
			Rig.scene.fog.near = saved_fog[0].get("near")
			Rig.scene.fog.far = saved_fog[0].get("far")
		saved_fog[0] = null
	var dialogue_debug = func():
		return {
			key = Kit.or_(Kit.g(dialogue_current[0], "key"), null),
			speaker = Kit.or_(Kit.g(dialogue_current[0], "speaker"), ""),
			text = Kit.or_(Kit.g(dialogue_current[0], "text"), ""), chars = dialogue_chars[0],
			shown = Kit.substr(dialogue_current[0].get("text"), 0.0, dialogue_chars[0]) if dialogue_current[0] else "",
			typing = not (not dialogue_current[0]) and dialogue_chars[0] < dialogue_current[0].get("text").length(),
			queued = dialogue_queue[0].map(func(line): return line.get("key")),
			seen = dialogue_seen[0].duplicate(),
		}
	var cine_debug = func():
		return {
			active = not cine[0] == null, done = done[0], phase = Kit.or_(Kit.g(cine[0], "phase"), null),
			t = Kit.or_(Kit.g(cine[0], "t"), 0.0), focus = Kit.merge([focus]), cam = Kit.merge([cam_off]),
		}
	return {
		start = start, update = update, reset = reset, isActive = func(): return not cine[0] == null,
		isDone = func(): return done[0], camOffset = func(): return cam_off if cine[0] != null else null,
		cineDebug = cine_debug, dialogueDebug = dialogue_debug,
	}
