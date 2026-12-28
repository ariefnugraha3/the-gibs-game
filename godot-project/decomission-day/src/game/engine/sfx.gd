extends RefCounted

## Suara dan musik: nama klip mengikuti modul aturan, pemutaran lewat AudioManager.

const SceneMan = preload("res://src/game/rules/core/scene_man.gd")
const Snd = preload("res://src/game/engine/snd.gd")

const sfx_shoot := "shoot"
const sfx_shotgun := "shotgun"
const sfx_empty := "empty"
const sfx_switch := "switch"
const sfx_explode := "explode"
const sfx_hit := "hit"
const sfx_pistol := "pistol"
const sfx_pickup := "pickup"
const sfx_purchase := "purchase"
const sfx_melee := "melee_break"
const sfx_throw := "throw"
const sfx_nade_roll := "nade_roll"
const sfx_robot_bite := "robot_bite"
const sfx_footstep := "footstep"
const sfx_robot_step := "robot_step"
const sfx_launcher_shot := "launcher_shot"
const sfx_rocket_shot := "rocket_shot"
const sfx_rocket_explode := "rocket_explode"
const sfx_heal := "heal"
const sfx_melee_swing := "melee_swing"
const sfx_melee_hit := "melee_hit"
const sfx_robot_shot := "robot_shot"
const sfx_heli := "heli"
const sfx_tank_explode := "tank_explode"
const sfx_tank_blast := "tank_blast"
const sfx_tank_incoming := "tank_incoming"
const sfx_tank_mg := "tank_mg"
const sfx_tank_mortar := "tank_mortar"
const sfx_tank_move := "tank_move"
const sfx_tank_turret := "tank_turret"
const sfx_robot_spawn := "robot_spawn"
const sfx_door_open := "door_open"
const sfx_door_close := "door_close"
const sfx_train := "train"

static var _last: Dictionary = {}


static func play_sfx(key, vol = 0.7, rate = 1.0):
	var p := AudioManager.play_sfx(str(key), float(vol), float(rate))
	if p == null:
		return null
	var h := Snd.new()
	h.p = p
	h.stream = p.stream
	return h


static func play_loop_sfx(key, vol = 0.5):
	var p: AudioStreamPlayer = AudioManager.new_loop(str(key), float(vol))
	if p == null:
		return null
	var h := Snd.new()
	h.p = p
	h.stream = p.stream
	h.own = true
	return h


static func stop_loop_sfx(h):
	if h:
		h.pause()


static func start_battle_music():
	if SceneMan.active_scene and is_same(SceneMan.active_scene.allow_battle_music(), false):
		return
	AudioManager.start_battle_music()


static func start_boss_music():
	AudioManager.start_boss_music()


static func stop_music():
	AudioManager.stop_music()


static func duck_music(k):
	AudioManager.duck_music(float(k))
