class_name GameFinish
extends "res://src/game/engine/scene_hooks.gd"

# port dari src/scenes/campaign/cutscenes/stage5/finish.js

const Avatar = preload("res://src/game/rules/entities/avatar.gd")
const Cfg = preload("res://src/game/engine/cfg.gd")
const Dom = preload("res://src/game/engine/dom.gd")
const Inp = preload("res://src/game/engine/inp.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Plr = preload("res://src/game/rules/entities/plr.gd")
const Rig = preload("res://src/game/engine/rig.gd")
const SceneMan = preload("res://src/game/rules/core/scene_man.gd")
const St = preload("res://src/game/rules/core/st.gd")
const Stage5Highway = preload("res://src/game/rules/scenes/campaign/stages/stage5/stage5_highway.gd")
const Stage5Runtime = preload("res://src/game/rules/scenes/campaign/stages/stage5/stage5_runtime.gd")
const Stage5World = preload("res://src/game/rules/scenes/campaign/stages/stage5/stage5_world.gd")
const Train = preload("res://src/game/rules/entities/train.gd")
const Transition = preload("res://src/game/rules/scenes/campaign/utility/transition.gd")

const CAR_EXIT_DZ := -4.0
const PLATFORM_STAND_DZ := 30.0
const SHOTS := ["engine", "doorOpen", "alight", "face"]
const RADIO_GESTURE := {arrivedCommand = "commandNoExfil", arrivedGibran = "gibranAccepts"}

static var SHOT_CAM = null
static var shot_idx = null
static var stopped = null
static var finish_scene = null


static func _boot():
	SHOT_CAM = {
		engine = {x = 40.0, y = -Rig.CAM_LOOK_DROP, z = 17.0}, doorOpen = {x = 24.0, y = 30.0, z = 42.0},
		alight = {x = 16.0, y = 40.0, z = 54.0}, face = {x = 7.0, y = 19.0, z = 22.0},
	}
	shot_idx = -1.0
	stopped = false
	finish_scene = GameFinish.new()


func _init():
	_hk = {id = true, enter = true, update_mode = true, player_collide = true, ground_height = true, bullet_blocked = true, blast_blocked = true, grenade_collide = true, robot_ai = true, clamp_robot = true, clamp_drop_pos = true, hud_status = true, radar_landmarks = true}


static func fin_cfg():
	return Cfg.data.campaign.stage5.arrival


static func smooth(k):
	return k * k * (3.0 - 2.0 * k)


static func reset_finish():
	shot_idx = -1.0
	stopped = false


static func car_stand():
	return {x = Stage5World.car_center_x() + Train.TRAIN_DOOR_X, z = Stage5World.TRAIN_CENTER_Z + CAR_EXIT_DZ}


static func platform_stand():
	return {x = Stage5World.car_center_x() + Train.TRAIN_DOOR_X, z = Stage5World.TRAIN_CENTER_Z + PLATFORM_STAND_DZ}


static func engine_nose():
	return Stage5World.loco_center_x() + Train.TRAIN_CAR_LENGTH / 2.0


static func brake_distance(v0):
	return v0 * maxf(0.01, fin_cfg().get("stopSec")) * 0.5


static func face_to(x, z):
	if Inp.aim_point != null:
		Inp.aim_point = Vector3(x, Rig.camera.position.y - Cfg.data.player.eyeHeight, z)


static func finish_stage():
	if Stage5Runtime.complete:
		return
	Stage5Runtime.set_complete(true)
	Stage5Runtime.set_phase("complete")
	Stage5Runtime.stop_train_loop()
	Stage5Runtime.set_train_speed(0.0)
	Dom.hide_stage_radio_dialogue()
	reset_finish()
	Stage5World.reset_board_door()
	Stage5Runtime.cleanup_cine()
	Transition.begin_stage_transition(SceneMan.stage_scene_for(6.0))


static func cut_to(idx):
	shot_idx = idx
	var key = SHOTS[idx]
	var cam = SHOT_CAM[key]
	Stage5Runtime.cine.t = 0.0
	Stage5Runtime.cine.hold = -1.0
	Stage5Runtime.cine_cam.x = cam.x
	Stage5Runtime.cine_cam.y = cam.y
	Stage5Runtime.cine_cam.z = cam.z
	if key == "engine":
		Rig.set_cine_focus(engine_nose(), Stage5World.TRAIN_CENTER_Z, true)
		Train.dock_arrival_terminal(Stage5World.journey, brake_distance(Kit.or_(Stage5Runtime.cine.get("v0"), 0.0)))
	elif key == "doorOpen":
		var d = Stage5World.board_door_pos()
		Rig.set_cine_focus(d.x, d.z, true)
		Stage5World.set_board_door_target(true)
		face_to(d.x, d.z)
	elif key == "alight":
		var a = car_stand()
		var p = platform_stand()
		Rig.set_cine_focus((a.x + p.x) / 2.0, (a.z + p.z) / 2.0, true)
		face_to(p.x, p.z + 40.0)
	else:
		var p = platform_stand()
		Rig.set_cine_focus(p.x, p.z, true)
		Avatar.set_avatar_radio_pose(true, atan2(cam.x, cam.z), "gibranAccepts", 0.0)
		Stage5Runtime.queue_dialogue("arrivedCommand")
		Stage5Runtime.queue_dialogue("arrivedGibran")


static func next_shot():
	if shot_idx + 1.0 >= SHOTS.size():
		finish_stage()
		return
	cut_to(shot_idx + 1.0)


static func update_braking():
	var a = fin_cfg()
	var k = minf(1.0, Stage5Runtime.cine.get("t") / maxf(0.01, a.get("stopSec")))
	Stage5Runtime.set_train_speed(Kit.or_(Stage5Runtime.cine.get("v0"), 0.0) * (1.0 - smooth(k)))
	if k >= 1.0 and not stopped:
		stopped = true
		Stage5Runtime.set_train_speed(0.0)
		Stage5Runtime.stop_train_loop()
		Train.dock_arrival_terminal(Stage5World.journey, 0.0)


static func update_alighting(k):
	var a = car_stand()
	var p = platform_stand()
	var e = smooth(minf(1.0, k))
	Rig.camera.position.x = a.x + (p.x - a.x) * e
	Rig.camera.position.z = a.z + (p.z - a.z) * e


static func update_radio_pose():
	var line = Stage5Runtime.dialogue_current_line()
	if not line:
		return
	var p = float(Stage5Runtime.dialogue_char_count()) / line.get("text").length() if line.get("text").length() else 1.0
	Avatar.set_avatar_radio_pose(true, atan2(SHOT_CAM.get("face").x, SHOT_CAM.get("face").z), Kit.or_(Kit.at(RADIO_GESTURE, line.get("key")), "gibranAccepts"), minf(1.0, p))


static func update_finish_cine(dt):
	if not Stage5Runtime.cine:
		return
	Stage5Runtime.cine.t += dt
	var a = fin_cfg()
	var key = SHOTS[shot_idx]
	if key == "engine":
		update_braking()
		if Stage5Runtime.cine.get("t", NAN) >= a.get("frontSec", NAN):
			next_shot()
	elif key == "doorOpen":
		if Stage5Runtime.cine.get("t", NAN) >= a.get("doorOpenSec", NAN):
			next_shot()
	elif key == "alight":
		update_alighting(Stage5Runtime.cine.get("t") / maxf(0.01, a.get("alightSec") * 0.78))
		if Stage5Runtime.cine.get("t", NAN) >= a.get("alightSec", NAN):
			next_shot()
	else:
		update_radio_pose()
		if Stage5Runtime.cine.get("hold", NAN) < 0.0:
			if Stage5Runtime.cine.get("t", NAN) >= a.get("radioMinSec", NAN) and Stage5Runtime.dialogue_idle():
				Stage5Runtime.cine.hold = 0.0
		else:
			Stage5Runtime.cine.hold += dt
			if Stage5Runtime.cine.get("hold") >= a.get("endHoldSec", NAN):
				finish_stage()


func id():
	return "campaign-5-finish"


func enter(_a0 = null):
	if Stage5Runtime.complete:
		return
	Stage5Runtime.set_phase("arrival")
	Inp.release_inputs()
	Plr.clear_move_target()
	St.keys.d = false
	St.keys.s = St.keys.get("d")
	St.keys.a = St.keys.get("s")
	St.keys.w = St.keys.get("a")
	St.set_cinematic_active(true)
	Dom.set_cine_bars(true)
	Stage5Highway.stop_highway()
	reset_finish()
	Stage5World.reset_board_door()
	var a = car_stand()
	Rig.camera.position = Vector3(a.x, Cfg.data.player.eyeHeight, a.z)
	Stage5Runtime.set_cine({kind = "arrival", t = 0.0, hold = -1.0, v0 = maxf(0.0, Stage5Runtime.train_speed)})
	Dom.show_cutscene_skip(finish_stage)
	cut_to(0.0)


func update_mode(dt = null, _a1 = null):
	Stage5World.update_board_door(dt)
	update_finish_cine(dt)
	if Stage5Runtime.phase == "arrival":
		Stage5Runtime.update_ride(dt)


func player_collide(pos = null, old_x = null, old_z = null, feet_y = null):
	Stage5Runtime.train_player_collide(pos, old_x, old_z, feet_y)


func ground_height(x = null, z = null, feet_y = null):
	return Stage5World.stage5_ground_height(x, z, feet_y)


func bullet_blocked(_a0 = null):
	return false


func blast_blocked(_a0 = null, _a1 = null, _a2 = null, _a3 = null, _a4 = null):
	return false


func grenade_collide(g = null, old_x = null, old_z = null):
	Stage5Runtime.train_grenade_collide(g, old_x, old_z)


func robot_ai(z = null, dt = null, step_ = null):
	return Stage5Runtime.train_robot_ai(z, dt, step_)


func clamp_robot(z = null, old_x = null, old_z = null):
	Stage5Runtime.train_clamp_robot(z, old_x, old_z)


func clamp_drop_pos(x = null, z = null):
	return Stage5Runtime.train_clamp_drop_pos(x, z)


func hud_status():
	return "Leave the train" if Stage5Runtime.phase == "complete" else "Wait for arrival"


func radar_landmarks(_a0 = null):
	pass
