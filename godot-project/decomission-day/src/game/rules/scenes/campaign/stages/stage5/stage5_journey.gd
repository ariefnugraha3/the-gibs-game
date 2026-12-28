class_name GameStage5Journey
extends "res://src/game/engine/scene_hooks.gd"

# port dari src/scenes/campaign/stages/stage5/journey.js

const CampCommon = preload("res://src/game/rules/scenes/campaign/utility/camp_common.gd")
const Cfg = preload("res://src/game/engine/cfg.gd")
const Dom = preload("res://src/game/engine/dom.gd")
const Drops = preload("res://src/game/rules/entities/drops.gd")
const Finish = preload("res://src/game/rules/scenes/campaign/cutscenes/stage5/finish.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Rig = preload("res://src/game/engine/rig.gd")
const St = preload("res://src/game/rules/core/st.gd")
const Stage5Highway = preload("res://src/game/rules/scenes/campaign/stages/stage5/stage5_highway.gd")
const Stage5Loco = preload("res://src/game/rules/scenes/campaign/stages/stage5/stage5_loco.gd")
const Stage5Runtime = preload("res://src/game/rules/scenes/campaign/stages/stage5/stage5_runtime.gd")
const Stage5World = preload("res://src/game/rules/scenes/campaign/stages/stage5/stage5_world.gd")
const Weapons = preload("res://src/game/rules/entities/weapons.gd")

static var gap_t = null
static var rewarded = null
static var clear_t = null
static var clear_shown = null
static var journey_scene = null


static func _boot():
	gap_t = 0.0
	rewarded = 0.0
	clear_t = 0.0
	clear_shown = false
	journey_scene = GameStage5Journey.new()


func _init():
	_hk = {id = true, enter = true, update_mode = true, player_collide = true, ground_height = true, bullet_blocked = true, blast_blocked = true, grenade_collide = true, robot_ai = true, clamp_robot = true, clamp_drop_pos = true, hud_status = true, radar_landmarks = true}


static func reset_journey():
	gap_t = 0.0
	rewarded = 0.0
	clear_t = 0.0
	clear_shown = false
	Dom.hide_boss_hud()


static func sync_loco_boss_hud():
	var b = Stage5Loco.loco_boss_debug()
	if Stage5Runtime.etrain.get("mode") != "boss" or b == null or b.get("phase") == "dead":
		Dom.hide_boss_hud()
		return
	Dom.set_boss_hud({
		name = "HOSTILE LOCOMOTIVE", hp = b.get("hp"), maxHp = b.get("maxHp"),
		state = "ENGAGED" if b.get("vulnerable") else "ARMOR SEALED",
	})


static func place_car_supplies():
	for p in Stage5World.CAR_SUPPLY_POINTS:
		if p.get("type") == "ammo":
			Drops.spawn_ammo_drop(p.x, p.z, p.get("weapon"), 1000000000.0)
		else:
			Drops.spawn_medkit_drop(p.x, p.z, 1000000000.0)


static func car_dialogue(i):
	var total = Stage5Runtime.et_car_total()
	if i == floorf(total / 2.0):
		Stage5Runtime.queue_dialogue("roofWarning")
		Stage5Runtime.queue_dialogue("roofReply")
	if i == total - 1.0:
		Stage5Runtime.queue_dialogue("finalApproach")
		Stage5Runtime.queue_dialogue("finalReply")


static func drop_car_supplies():
	var w = Weapons.current_weapon if St.player.get("owned") != null and Kit.at(St.player.get("owned"), Weapons.current_weapon) else "rifle"
	Drops.spawn_ammo_drop(Stage5World.TRAIN_BASE_X, Stage5World.TRAIN_CENTER_Z - 4.0, w, 1000000000.0)
	if fmod(Stage5Runtime.et_cars_killed, maxf(1.0, Kit.i32(Cfg.data.campaign.stage5.enemyTrain.medkitEveryCars))) == 0.0:
		Drops.spawn_medkit_drop(Stage5World.TRAIN_BASE_X + 18.0, Stage5World.TRAIN_CENTER_Z + 4.0, 1000000000.0)


static func update_consist(dt):
	var e = Cfg.data.campaign.stage5.enemyTrain
	if Stage5Runtime.et_cars_killed > rewarded:
		rewarded = Stage5Runtime.et_cars_killed
		drop_car_supplies()
	if Stage5Runtime.etrain.get("mode") == "overtake":
		Stage5Runtime.queue_dialogue("breach")
		Stage5Runtime.queue_dialogue("breachReply")
	if Stage5Runtime.etrain.get("car", NAN) >= 0.0:
		car_dialogue(Stage5Runtime.etrain.get("car"))
	if not Stage5Runtime.et_launched:
		gap_t += dt
		if gap_t >= Kit.nn(e.get("consistDelaySec"), 12.0):
			Stage5Runtime.launch_enemy_consist()
		return
	if not (Stage5Runtime.et_consist_done() and Stage5Highway.highway_clear() and CampCommon.count_stage_robots(5.0) == 0.0):
		clear_t = 0.0
		clear_shown = false
		return
	if not clear_shown:
		clear_shown = true
		Dom.show_stage_msg("ALL HOSTILES DESTROYED — BANDUNG AHEAD", 4200.0)
	clear_t += dt
	if clear_t >= Kit.nn(Cfg.data.campaign.stage5.get("arrivalDelaySec"), 3.0):
		Stage5Runtime.enter_sub(Finish.finish_scene)


func id():
	return "campaign-5-journey"


func enter(_a0 = null):
	Stage5World.train.group.position.x = 0.0
	Stage5World.station_root.visible = false
	Rig.camera.position = Vector3(Stage5World.TRAIN_X0 + 22.0, Cfg.data.player.eyeHeight, Stage5World.TRAIN_CENTER_Z)
	Stage5Runtime.set_phase("ride")
	reset_journey()
	place_car_supplies()
	Dom.show_stage_msg("HOLD THE CAR — DESTROY EVERY HOSTILE CAR TO REACH BANDUNG", 5000.0)


func update_mode(dt = null, _a1 = null):
	Stage5Runtime.update_ride(dt)
	Stage5Runtime.update_enemy_train(dt)
	Stage5Runtime.update_boarding_jumps(dt)
	sync_loco_boss_hud()
	Stage5Highway.update_highway(dt, Stage5Runtime.et_consist_done())
	update_consist(dt)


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
	if not Stage5Runtime.et_launched:
		return "Watch the parallel track for hostile contact"
	if Stage5Runtime.etrain.get("mode") == "overtake":
		return "Prepare for the hostile consist"
	if Stage5Runtime.etrain.get("mode") == "boss":
		var b = Stage5Loco.loco_boss_debug()
		if b == null:
			return "Engage the hostile locomotive"
		if not b.get("vulnerable"):
			return "Survive until the locomotive armor opens"
		return "Attack the hostile locomotive"
	if Stage5Runtime.et_consist_done():
		return "Hold the train until the route clears"
	if Stage5Runtime.etrain.get("mode") == "open":
		return "Get ready to board the enemy car"
	return "Clear the active enemy car"


func radar_landmarks(plot = null):
	if Stage5Runtime.etrain.get("mode") != "idle" and Stage5Runtime.etrain.get("mode") != "flyby":
		for x in [Stage5World.TRAIN_X0, Stage5World.TRAIN_BASE_X, Stage5World.TRAIN_X1]:
			plot.call(x - Rig.camera.position.x, Stage5World.JOURNEY_ENEMY_Z - Rig.camera.position.z, "#ffb03b", 4.0, true)
	for p in Stage5World.highway_pickups:
		if p.get("active") and not Kit.truthy(p.get("wreck")):
			plot.call(p.get("group").position.x - Rig.camera.position.x, p.get("group").position.z - Rig.camera.position.z, "#ffb03b", 4.0, true)
