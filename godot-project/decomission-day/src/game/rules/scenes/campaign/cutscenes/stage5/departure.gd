class_name GameDeparture
extends "res://src/game/engine/scene_hooks.gd"

# port dari src/scenes/campaign/cutscenes/stage5/departure.js

const Avatar = preload("res://src/game/rules/entities/avatar.gd")
const Cfg = preload("res://src/game/engine/cfg.gd")
const Dom = preload("res://src/game/engine/dom.gd")
const Inp = preload("res://src/game/engine/inp.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Plr = preload("res://src/game/rules/entities/plr.gd")
const Rig = preload("res://src/game/engine/rig.gd")
const Robots = preload("res://src/game/rules/entities/robots.gd")
const St = preload("res://src/game/rules/core/st.gd")
const Stage5Highway = preload("res://src/game/rules/scenes/campaign/stages/stage5/stage5_highway.gd")
const Stage5Journey = preload("res://src/game/rules/scenes/campaign/stages/stage5/stage5_journey.gd")
const Stage5Runtime = preload("res://src/game/rules/scenes/campaign/stages/stage5/stage5_runtime.gd")
const Stage5World = preload("res://src/game/rules/scenes/campaign/stages/stage5/stage5_world.gd")

const CAR_STAND_DX := 28.0
const CAR_STAND_DZ := 4.0
const BOARD_WAIT_DZ := 16.0
const SHOTS := ["doorOpen", "board", "doorClose", "radio", "depart"]
const RADIO_GESTURE := {commandDeparture = "commandNoExfil", gibranDeparture = "gibranCall"}

static var SHOT_CAM = null
static var departure_shift = null
static var shot_idx = null
static var departure_scene = null


static func _boot():
	SHOT_CAM = {
		doorOpen = {x = 24.0, y = 30.0, z = 42.0}, board = {x = 16.0, y = 40.0, z = 54.0},
		doorClose = {x = -18.0, y = -Rig.CAM_LOOK_DROP, z = 24.0}, radio = {x = 13.0, y = 38.0, z = 34.0},
		depart = {x = 104.0, y = 56.0, z = 82.0},
	}
	departure_shift = 0.0
	shot_idx = -1.0
	departure_scene = GameDeparture.new()


func _init():
	_hk = {id = true, enter = true, update_mode = true, player_collide = true, ground_height = true, bullet_blocked = true, blast_blocked = true, grenade_collide = true, robot_ai = true, clamp_robot = true, clamp_drop_pos = true, hud_status = true, radar_landmarks = true}


static func dep_cfg():
	return Cfg.data.campaign.stage5.departure


static func smooth(k):
	return k * k * (3.0 - 2.0 * k)


static func reset_departure():
	departure_shift = 0.0
	shot_idx = -1.0


static func car_stand():
	return {x = Stage5World.STATION_TC_X - CAR_STAND_DX, z = Stage5World.TRAIN_CENTER_Z + CAR_STAND_DZ}


static func board_wait():
	return {x = Stage5World.S5_BOARD.x, z = Stage5World.S5_BOARD.z + BOARD_WAIT_DZ}


static func face_to(x, z):
	if Inp.aim_point != null:
		Inp.aim_point = Vector3(x, Rig.camera.position.y - Cfg.data.player.eyeHeight, z)


static func finish_departure():
	reset_departure()
	Stage5World.reset_board_door()
	Avatar.set_avatar_radio_pose(false)
	Avatar.set_avatar_carried(false)
	Stage5Runtime.cleanup_cine()
	Stage5Runtime.enter_sub(Stage5Journey.journey_scene)


static func cut_to(idx):
	shot_idx = idx
	var key = SHOTS[idx]
	var cam = SHOT_CAM[key]
	var stand = car_stand()
	Stage5Runtime.cine.t = 0.0
	Stage5Runtime.cine_cam.x = cam.x
	Stage5Runtime.cine_cam.y = cam.y
	Stage5Runtime.cine_cam.z = cam.z
	if key == "doorOpen" or key == "doorClose":
		var d = Stage5World.board_door_pos()
		Rig.set_cine_focus(d.x, d.z, true)
		Stage5World.set_board_door_target(key == "doorOpen")
		face_to(d.x, d.z)
	elif key == "board":
		var w = board_wait()
		Rig.set_cine_focus((w.x + stand.x) / 2.0, (w.z + stand.z) / 2.0, true)
		face_to(stand.x, stand.z - 40.0)
	elif key == "radio":
		Rig.set_cine_focus(stand.x, stand.z, true)
		Avatar.set_avatar_radio_pose(true, atan2(cam.x, cam.z), "gibranCall", 0.0)
		Stage5Runtime.queue_dialogue("commandDeparture")
		Stage5Runtime.queue_dialogue("gibranDeparture")
	else:
		Avatar.set_avatar_radio_pose(false)
		Avatar.set_avatar_carried(true)
		Rig.set_cine_focus(Stage5World.loco_center_x(), Stage5World.TRAIN_CENTER_Z, true)
		Stage5Runtime.start_train_loop()


static func next_shot():
	if shot_idx + 1.0 >= SHOTS.size():
		finish_departure()
		return
	cut_to(shot_idx + 1.0)


static func update_boarding(k):
	var stand = car_stand()
	var w = board_wait()
	var e = smooth(minf(1.0, k))
	Rig.camera.position.x = w.x + (stand.x - w.x) * e
	Rig.camera.position.z = w.z + (stand.z - w.z) * e


static func update_radio_pose():
	var line = Stage5Runtime.dialogue_current_line()
	if not line:
		return
	var p = float(Stage5Runtime.dialogue_char_count()) / line.get("text").length() if line.get("text").length() else 1.0
	Avatar.set_avatar_radio_pose(true, atan2(SHOT_CAM.get("radio").x, SHOT_CAM.get("radio").z), Kit.or_(Kit.at(RADIO_GESTURE, line.get("key")), "gibranCall"), minf(1.0, p))


static func update_departing(k):
	var c = Cfg.data.campaign.stage5
	departure_shift = k * k * (c.get("departureShiftUnits") if c.get("departureShiftUnits") else Stage5World.CELL * 28.0)
	Stage5World.train.group.position.x = Stage5World.STATION_TRAIN_DX + departure_shift
	var stand = car_stand()
	Rig.camera.position.x = stand.x + departure_shift
	Rig.camera.position.z = stand.z
	face_to(Rig.camera.position.x + 200.0, Rig.camera.position.z)


static func update_departure_cine(dt):
	if not Stage5Runtime.cine:
		return
	Stage5Runtime.cine.t += dt
	var d = dep_cfg()
	var key = SHOTS[shot_idx]
	if key == "doorOpen":
		if Stage5Runtime.cine.get("t", NAN) >= d.get("doorOpenSec", NAN):
			next_shot()
	elif key == "board":
		update_boarding(Stage5Runtime.cine.get("t") / maxf(0.01, d.get("boardSec") * 0.78))
		if Stage5Runtime.cine.get("t", NAN) >= d.get("boardSec", NAN):
			next_shot()
	elif key == "doorClose":
		if Stage5Runtime.cine.get("t", NAN) >= d.get("doorCloseSec", NAN):
			next_shot()
	elif key == "radio":
		update_radio_pose()
		if Stage5Runtime.cine.get("t", NAN) >= d.get("radioMinSec", NAN) and Stage5Runtime.dialogue_idle():
			next_shot()
	else:
		update_departing(minf(1.0, Stage5Runtime.cine.get("t") / maxf(0.01, d.get("departSec"))))
		Stage5Runtime.update_ride(dt)
		if Stage5Runtime.cine.get("t", NAN) >= d.get("departSec", NAN):
			finish_departure()


func id():
	return "campaign-5-departure"


func enter(_a0 = null):
	Inp.release_inputs()
	Plr.clear_move_target()
	St.keys.d = false
	St.keys.s = St.keys.get("d")
	St.keys.a = St.keys.get("s")
	St.keys.w = St.keys.get("a")
	Stage5Runtime.set_phase("departure")
	Stage5Runtime.reset_ride()
	reset_departure()
	Stage5World.board_marker.visible = false
	Stage5Runtime.reset_enemy_train()
	Stage5Highway.reset_highway()
	for i in range(St.robots.size() - 1, -1, -1):
		var z = St.robots[i]
		if z.get("stage") != 5.0:
			continue
		Robots.dispose_robot(z)
		Rig.scene.remove(z.get("mesh"))
		St.robots.remove_at(i)
	var w = board_wait()
	Rig.camera.position = Vector3(w.x, Cfg.data.player.eyeHeight, w.z)
	St.set_cinematic_active(true)
	Dom.set_cine_bars(true)
	Stage5Runtime.set_cine({kind = "departure", t = 0.0})
	Dom.show_cutscene_skip(finish_departure)
	cut_to(0.0)


func update_mode(dt = null, _a1 = null):
	Stage5World.update_landmarks(dt, true, true)
	Stage5World.update_board_door(dt)
	update_departure_cine(dt)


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
	return "Stay aboard for departure"


func radar_landmarks(_a0 = null):
	pass
