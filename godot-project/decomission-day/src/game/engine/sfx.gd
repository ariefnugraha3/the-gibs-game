extends RefCounted

## Suara dan musik: nama klip mengikuti modul aturan, pemutaran lewat AudioManager.

const Rig = preload("res://src/game/engine/rig.gd")
const SceneMan = preload("res://src/game/rules/core/scene_man.gd")
const Snd = preload("res://src/game/engine/snd.gd")

# 1. Senjata Pemain (termasuk tier upgrade Lv0..4)
const sfx_pistol := "pistol"
const sfx_pistol_t2 := "pistol_t2"
const sfx_pistol_t3 := "pistol_t3"
const sfx_shoot := "shoot"
const sfx_rifle_t2 := "rifle_t2"
const sfx_rifle_t3 := "rifle_t3"
const sfx_shotgun := "shotgun"
const sfx_shotgun_t2 := "shotgun_t2"
const sfx_shotgun_t3 := "shotgun_t3"
const sfx_launcher_shot := "launcher_shot"
const sfx_launcher_t2 := "launcher_t2"
const sfx_rocket_shot := "rocket_shot"
const sfx_rocket_t2 := "rocket_t2"
const sfx_empty := "empty"
const sfx_switch := "switch"
const sfx_melee_swing := "melee_swing"
const sfx_melee_hit := "melee_hit"
const sfx_throw := "throw"
const sfx_nade_roll := "nade_roll"

# 2. Senjata Musuh, Kendaraan & Udara
const sfx_robot_shot := "robot_shot"
const sfx_robot_shot_heavy := "robot_shot_heavy"
const sfx_turret_shot := "turret_shot"
const sfx_loco_grenade := "loco_grenade"
const sfx_tank_mg := "tank_mg"
const sfx_tank_cannon := "tank_cannon"
const sfx_tank_mortar := "tank_mortar"
const sfx_tank_incoming := "tank_incoming"
const sfx_gunship_mg := "gunship_mg"
const sfx_gunship_cannon := "gunship_cannon"
const sfx_missile_launch := "missile_launch"
const sfx_aircraft_mg := "aircraft_mg"
const sfx_fighter_shot := "fighter_shot"
const sfx_bomber_cannon := "bomber_cannon"
const sfx_robot_bite := "robot_bite"

# 3. Serangan Khusus Boss
const sfx_warden_rail := "warden_rail"
const sfx_warden_stomp := "warden_stomp"
const sfx_warden_burst := "warden_burst"
const sfx_warden_sector := "warden_sector"
const sfx_warden_whirlwind := "warden_whirlwind"
const sfx_warden_weakpoint := "warden_weakpoint"
const sfx_mahapatih_blade := "mahapatih_blade"
const sfx_mahapatih_wave := "mahapatih_wave"
const sfx_mahapatih_cannon := "mahapatih_cannon"
const sfx_mahapatih_electric := "mahapatih_electric"
const sfx_mahapatih_shutter := "mahapatih_shutter"
const sfx_boss_charge := "boss_charge"

# 4. Ledakan & Kehancuran
const sfx_explode := "explode"
const sfx_rocket_explode := "rocket_explode"
const sfx_tank_blast := "tank_blast"
const sfx_tank_explode := "tank_explode"
const sfx_air_bomb := "air_bomb"
const sfx_melee := "melee_break"
const sfx_building_smash := "building_smash"

# 5. Langkah Kaki & Pergerakan
const sfx_footstep := "footstep"
const sfx_footstep_land := "footstep_land"
const sfx_dodge := "dodge"
const sfx_robot_step := "robot_step"

# 6. Mesin & Kendaraan (Setiap mesin unik)
const sfx_heli := "heli"
const sfx_gunship_rotor := "gunship_rotor"
const sfx_tank_move := "tank_move"
const sfx_tank_turret := "tank_turret"
const sfx_tactical_vehicle := "tactical_vehicle"
const sfx_train := "train"
const sfx_loco_engine := "loco_engine"
const sfx_aircraft_engine := "aircraft_engine"
const sfx_aircraft_takeoff := "aircraft_takeoff"
const sfx_fuel_pump := "fuel_pump"
const sfx_generator_hum := "generator_hum"
const sfx_generator_start := "generator_start"
const sfx_fabricator_hum := "fabricator_hum"
const sfx_fabricator_deploy := "fabricator_deploy"
const sfx_robot_spawn := "robot_spawn"
const sfx_server_hum := "server_hum"
const sfx_door_open := "door_open"
const sfx_door_close := "door_close"
const sfx_lift_power := "lift_power"

# 7. Damage Pemain, Item, Minigame & UI
const sfx_hit := "hit"
const sfx_hit_electric := "hit_electric"
const sfx_armor_break := "armor_break"
const sfx_heal := "heal"
const sfx_pickup := "pickup"
const sfx_purchase := "purchase"
const sfx_ui_click := "ui_click"
const sfx_alarm := "alarm"
const sfx_hack_rotate := "hack_rotate"
const sfx_signal_lock := "signal_lock"
const sfx_hack_error := "hack_error"
const sfx_repair_wire := "repair_wire"
const sfx_repair_valve := "repair_valve"
const sfx_repair_crank := "repair_crank"
const sfx_achievement := "achievement"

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


static func set_ambient_loop(tag: String, key: String, vol: float, rate: float = 1.0):
	AudioManager.set_ambient_loop(tag, key, vol, rate)


static func stop_ambient_loop(tag: String):
	AudioManager.stop_ambient_loop(tag)


static func stop_all_ambient():
	AudioManager.stop_ambient_loops()


static func proximity_vol(x: float, z: float, max_dist: float, max_vol: float = 0.42) -> float:
	if Rig.camera == null or max_dist <= 0.0:
		return 0.0
	var dx := Rig.camera.position.x - x
	var dz := Rig.camera.position.z - z
	var d := sqrt(dx * dx + dz * dz)
	if d >= max_dist:
		return 0.0
	var k := 1.0 - d / max_dist
	return max_vol * k * k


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
