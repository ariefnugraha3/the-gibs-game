class_name GameStage10Flight
extends "res://src/game/engine/scene_hooks.gd"

# port dari src/scenes/campaign/stages/stage10/flight.js

const Achv = preload("res://src/game/engine/achv.gd")
const Avatar = preload("res://src/game/rules/entities/avatar.gd")
const Cfg = preload("res://src/game/engine/cfg.gd")
const Cityscape = preload("res://src/game/rules/scenes/campaign/utility/cityscape.gd")
const Dom = preload("res://src/game/engine/dom.gd")
const Game = preload("res://src/game/rules/core/game.gd")
const Hud = preload("res://src/game/engine/hud.gd")
const Inp = preload("res://src/game/engine/inp.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Lighting = preload("res://src/game/engine/lighting.gd")
const Rig = preload("res://src/game/engine/rig.gd")
const SaveGame = preload("res://src/game/engine/save_game.gd")
const SceneMan = preload("res://src/game/rules/core/scene_man.gd")
const Sfx = preload("res://src/game/engine/sfx.gd")
const St = preload("res://src/game/rules/core/st.gd")
const Stage10FlightWorld = preload("res://src/game/rules/scenes/campaign/stages/stage10/stage10_flight_world.gd")
const Transition = preload("res://src/game/rules/scenes/campaign/utility/transition.gd")
const WorldReg = preload("res://src/game/engine/world_reg.gd")

const CAM_OFFSET := {x = 0.0, y = Stage10FlightWorld.S10_CAM_HEIGHT, z = 0.0}
const CAMERA_UP := {x = 0.0, y = 0.0, z = -1.0}
const TILE_LENGTH := 340.0
const PLAYER_EXPLOSION_SEC := 2.7
const MG_SFX_MIN_GAP := 0.1
const YAW_UP := PI

static var FORMATIONS = null
static var FORMATION_NAMES = null
static var elapsed = null
static var scroll_z = null
static var phase = null
static var biome = null
static var clear_t = null
static var victory_armed = null
static var transition_committed = null
static var player_destroyed_t = null
static var player_explosion_pulse = null
static var flight_hp = null
static var saved_player = null
static var rng_state = null
static var mg_mouse = null
static var mg_key = null
static var bomb_mouse = null
static var bomb_key = null
static var mg_cooldown = null
static var bomb_cooldown = null
static var mg_sfx_cooldown = null
static var move_vx = null
static var move_vz = null
static var last_biome_message = null
static var bombs = null
static var wave_t = null
static var wave_number = null
static var last_formation = null
static var enemy_fire_gap = null
static var peak_enemy_rounds = null
static var peak_missiles = null
static var ground_t = null
static var next_wave_entry_side = null
static var boss = null
static var player_impact = null
static var counters = null
static var _v = null
static var _hit = null
static var _f_hd := 360.0
static var _f_hw := 640.0
static var _f_margin := 80.0
static var _f_alt := 120.0
static var _hud_hp := -1.0
static var _hud_score := -1.0
static var _hud_bombs := -1.0
static var _hud_phase := ""
static var _boss_hud_shown := false
static var stage10_scene = null


static func _boot():
	var _fn1 = func(n = null):
		var _fn1 = func(_u = null, i = null):
			var k = ceilf(i / 2.0) * (-1.0 if fmod(i, 2.0) else 1.0)
			return {dx = k * 1.15, dz = -absf(k) * 0.95}
		return Kit.gen(n, _fn1)
	var _fn2 = func(n = null):
		var _fn2 = func(_u = null, i = null):
			var k = ceilf(i / 2.0) * (-1.0 if fmod(i, 2.0) else 1.0)
			return {dx = k * 0.85, dz = -absf(k) * 1.6}
		return Kit.gen(n, _fn2)
	FORMATIONS = {
		vee = _fn1,
		echelon = func(n = null): return Kit.gen(n, func(_u = null, i = null): return {dx = i * 1.1, dz = -i * 0.85}),
		line = func(n = null, _a1 = null, _a2 = null, _a3 = null, _a4 = null, _a5 = null): return Kit.gen(n, func(_u = null, i = null): return {dx = (i - (n - 1.0) / 2.0) * 1.35, dz = 0.0}),
		column = func(n = null): return Kit.gen(n, func(_u = null, i = null): return {dx = 0.0, dz = -i * 1.5}),
		arrow = _fn2,
	}
	FORMATION_NAMES = FORMATIONS.keys()
	elapsed = 0.0
	scroll_z = Stage10FlightWorld.S10_FLIGHT_START_Z
	phase = "combat"
	biome = "java"
	clear_t = 0.0
	victory_armed = false
	transition_committed = false
	player_destroyed_t = 0.0
	player_explosion_pulse = 0.0
	flight_hp = 1000.0
	saved_player = null
	rng_state = 0x5a10f17
	mg_mouse = false
	mg_key = false
	bomb_mouse = false
	bomb_key = false
	mg_cooldown = 0.0
	bomb_cooldown = 0.0
	mg_sfx_cooldown = 0.0
	move_vx = 0.0
	move_vz = 0.0
	last_biome_message = ""
	bombs = 0.0
	wave_t = 0.0
	wave_number = 0.0
	last_formation = ""
	enemy_fire_gap = 0.0
	peak_enemy_rounds = 0.0
	peak_missiles = 0.0
	ground_t = 0.0
	next_wave_entry_side = -1.0
	boss = {
		active = false, hp = 0.0, maxHp = 0.0, x = 0.0, zOffset = 0.0, t = 0.0, entryT = 0.0,
		entryStartX = 0.0, entryStartZ = 0.0, gunCd = 0.0, missileCd = 0.0, missileLeft = 0.0, dir = 1.0,
		motionDir = 1.0, bank = 0.0, bankTarget = 0.0, hitFlash = 0.0, dying = false, deathT = 0.0,
		enraged = false,
	}
	player_impact = {
		active = false, kind = "none", t = 0.0, duration = 0.0, dirX = 0.0, dirZ = 0.0, rollSign = 1.0,
		strength = 0.0, offsetX = 0.0, offsetY = 0.0, offsetZ = 0.0, roll = 0.0, pitch = 0.0, yaw = 0.0,
	}
	counters = {
		spawned = {airC = 0.0, airB = 0.0, airA = 0.0, shipB = 0.0, shipA = 0.0},
		ground = {turret = 0.0, tank = 0.0, bunker = 0.0, depot = 0.0},
		destroyed = {aircraft = 0.0, ships = 0.0, ground = 0.0, boss = 0.0}, waves = 0.0, formations = {},
		playerVolleys = 0.0, mgSfx = 0.0, enemyRounds = 0.0, missiles = 0.0, bombsUsed = 0.0,
		machineGunHits = 0.0, bombKills = 0.0, moneyDrops = 0.0, healthDrops = 0.0, bombDrops = 0.0,
		pickups = 0.0, rams = 0.0, missilesShotDown = 0.0, fireBlocked = 0.0, projectilesCulled = 0.0,
		playerImpacts = {bullet = 0.0, missile = 0.0, collision = 0.0},
		surfaceReconciled = {groundToShip = 0.0, shipToGround = 0.0, cancelled = 0.0},
		explosions = {player = 0.0, aircraft = 0.0, ships = 0.0, ground = 0.0, blast = 0.0, boss = 0.0},
	}
	_v = Vector3()
	_hit = {t = INF, kind = null, ref = null}
	stage10_scene = GameStage10Flight.new()


func _init():
	_hk = {id = true, lights_key = true, hud_profile = true, tutorial_profile = true, cam_offset = true, camera_up = true, exact_top_down = true, enter = true, exit = true, restart_scene = true, cheat_skip_to_stage = true, award_kill = true, update_mode = true, update_player_control = true, update_player_combat = true, pointer_input = true, key_input = true, release_scene_inputs = true, allows_player_action = true, camera_anchor = true, player_collide = true, ground_height = true, bullet_blocked = true, blast_blocked = true, grenade_collide = true, robot_ai = true, clamp_robot = true, clamp_drop_pos = true, aircraft_ordnance_status = true, hud_status = true, radar_landmarks = true}


static func C():
	return Cfg.data.campaign.stage10.flight


static func ec(type):
	return C().get("enemies")[type]


static func fire():
	return C().get("enemyFire")


static func machine_delay():
	return C().get("machineGunDelaySec")


static func round_damage():
	return C().get("machineGunDamage")


static func _sync_frame_cache() -> void:
	var cfg = C()
	_f_alt = float(cfg.get("altitude"))
	_f_margin = float(cfg.get("projectileCullMargin"))
	var half_fov: float = float(Kit.or_(Kit.g(Rig.view_cam, "fov"), 50.0)) * PI / 360.0
	var eye_to_round: float = maxf(1.0, CAM_OFFSET.y - _f_alt)
	_f_hd = eye_to_round * tan(half_fov)
	var b: Dictionary = Stage10FlightWorld.S10_FLIGHT_BOUNDS
	var asp: float = float(Kit.or_(Kit.g(Rig.view_cam, "aspect"), 1.0))
	_f_hw = minf((float(b.x1) - float(b.x0)) * 0.5, _f_hd * asp)


static func player_screen_half_depth():
	var half_fov = Kit.or_(Kit.g(Rig.view_cam, "fov"), 50.0) * PI / 180.0 * 0.5
	var eye_to_round = maxf(1.0, CAM_OFFSET.y - C().get("altitude"))
	return eye_to_round * tan(half_fov)


static func player_screen_half_width():
	return player_screen_half_depth() * Kit.or_(Kit.g(Rig.view_cam, "aspect"), 1.0)


static func player_screen_top_z():
	return scroll_z - player_screen_half_depth()


static func horizontal_flight_bounds():
	var w = Stage10FlightWorld.stage10_flight_world()
	var world_half = (Stage10FlightWorld.S10_FLIGHT_BOUNDS.get("x1") - Stage10FlightWorld.S10_FLIGHT_BOUNDS.get("x0")) * 0.5
	var visible_half = minf(world_half, player_screen_half_width())
	var half_span = w.get("playerAircraft").user_data.get("transport").get("flightVisual").get("halfSpan")
	var inset = half_span + C().get("screenEdgePadding")
	return {
		x0 = Stage10FlightWorld.S10_FLIGHT_X - visible_half + inset,
		x1 = Stage10FlightWorld.S10_FLIGHT_X + visible_half - inset, visibleHalf = visible_half,
		inset = inset, halfSpan = half_span,
	}


static func aircraft_flight_frame():
	var w = Stage10FlightWorld.stage10_flight_world()
	var world_half = (Stage10FlightWorld.S10_FLIGHT_BOUNDS.get("x1") - Stage10FlightWorld.S10_FLIGHT_BOUNDS.get("x0")) * 0.5
	var half_width = minf(world_half, player_screen_half_width())
	var half_depth = player_screen_half_depth()
	var enemy_half = w.get("playerAircraft").user_data.get("transport").get("flightVisual").get("enemyAircraftSpan") * 0.5
	return {
		cx = Stage10FlightWorld.S10_FLIGHT_X, cz = scroll_z - 22.0,
		laneHalfWidth = maxf(70.0, half_width - enemy_half - 34.0),
		laneHalfDepth = maxf(105.0, half_depth - enemy_half - 42.0), halfWidth = half_width,
		halfDepth = half_depth, left = Stage10FlightWorld.S10_FLIGHT_X - half_width,
		right = Stage10FlightWorld.S10_FLIGHT_X + half_width, top = scroll_z - half_depth,
		bottom = scroll_z + half_depth,
	}


static func hits_player(x, z, px, pz, pad = 0.0):
	if pad == null:
		pad = 0.0
	var h = Stage10FlightWorld.stage10_flight_world().get("playerHit")
	var dx = float(x - px) / (h.get("halfSpan") + pad)
	var dz = float(z - pz) / (h.get("halfLength") + pad)
	return dx * dx + dz * dz <= 1.0


static func on_flight_screen(x, z, margin = 0.0):
	var m: float = margin if margin != null else 0.0
	var b: Dictionary = Stage10FlightWorld.S10_FLIGHT_BOUNDS
	var hw := minf((b.x1 - b.x0) * 0.5, player_screen_half_width()) + m
	var hd: float = player_screen_half_depth() + m
	return absf(x - Stage10FlightWorld.S10_FLIGHT_X) <= hw and absf(z - scroll_z) <= hd


static func cull_off_screen(slot):
	var margin = C().get("projectileCullMargin")
	if on_flight_screen(slot.get("mesh").position.x, slot.get("mesh").position.z, margin):
		slot.entered = true
		return false
	if not slot.get("entered"):
		return false
	reset_pool_item(slot)
	counters.projectilesCulled += 1.0
	return true


static func projectile_life_to_edge(start_z, vz, configured_life):
	var distance = maxf(1.0, start_z - player_screen_top_z())
	var closing_speed = maxf(1.0, -vz - C().get("scrollSpeed"))
	return maxf(configured_life, distance / closing_speed + 0.35)


static func segment_circle_hit_t(x0, z0, x1, z1, cx, cz, radius):
	var dx = x1 - x0
	var dz = z1 - z0
	var fx = x0 - cx
	var fz = z0 - cz
	var c = fx * fx + fz * fz - radius * radius
	if c <= 0.0:
		return 0.0
	var a = dx * dx + dz * dz
	if a <= 1.0e-9:
		return null
	var b = 2.0 * (fx * dx + fz * dz)
	var disc = b * b - 4.0 * a * c
	if disc < 0.0:
		return null
	var t = (-b - sqrt(disc)) / (2.0 * a)
	return t if t >= 0.0 and t <= 1.0 else null


static func rand():
	rng_state = Kit.u32(Kit.imul(rng_state, 1664525.0) + 1013904223.0)
	return rng_state / 4294967296.0


static func rand_range(a, b):
	return a + (b - a) * rand()


static func death_noise(enemy, salt):
	var n = Kit.bxor(Kit.imul(Kit.bxor(enemy.get("index") + 1.0, 0x51f15e), 2246822519.0), Kit.imul(Kit.bxor(salt + 11.0, Kit.or_(enemy.get("wave"), 0.0)), 3266489917.0))
	n = Kit.bxor(n, Kit.ushr(n, 15.0))
	n = Kit.imul(n, 2246822519.0)
	n = Kit.bxor(n, Kit.ushr(n, 13.0))
	return Kit.u32(n) / 4294967296.0


static func lerp_(a, b, k):
	return a + (b - a) * k


static func clamp_(v, lo, hi):
	return lo if v < lo else hi if v > hi else v


static func angle_delta(from, to):
	return atan2(sin(to - from), cos(to - from))


static func damp_angle(from, to, rate, dt):
	return from + angle_delta(from, to) * (1.0 - exp(-rate * dt))


static func active_count(list):
	var n = 0.0
	for x in list:
		if x.get("active"):
			n += 1.0
	return n


static func is_aircraft(enemy):
	return (enemy.get("type").begins_with("air") if enemy.get("type") else null)


static func active_aircraft_count():
	var n = 0.0
	for enemy in Stage10FlightWorld.stage10_flight_world().get("enemies"):
		if enemy.get("active") and is_aircraft(enemy):
			n += 1.0
	return n


static func fighting():
	return phase == "combat" or phase == "bossIntro" or phase == "boss"


static func reset_pool_item(slot):
	slot.active = false
	if "destroying" in slot:
		slot.destroying = false
	if slot.get("mesh"):
		slot.mesh.visible = false
	if slot.get("group"):
		slot.group.visible = false


static func clear_pools():
	var w = Stage10FlightWorld.stage10_flight_world()
	for enemy in w.get("enemies"):
		reset_pool_item(enemy)
		for v in enemy.get("variants").values():
			v.visible = false
		enemy.damageFx.group.visible = false
	for g in w.get("groundTargets"):
		reset_pool_item(g)
		for v in g.get("variants").values():
			v.visible = false
		g.damageFx.group.visible = false
	for list in [w.get("playerRounds"), w.get("enemyRounds"), w.get("missiles"), w.get("drops"), w.get("explosions")]:
		for slot in list:
			reset_pool_item(slot)
	w.bombFlash.group.visible = false
	w.bombFlash.active = false
	w.playerImpactFx.group.visible = false
	w.boss.visible = false
	if w.has("playerRoundMM"):
		w["playerRoundMM"].multimesh.visible_instance_count = 0
	if w.has("enemyRoundCoreMM"):
		w["enemyRoundCoreMM"].multimesh.visible_instance_count = 0
	if w.has("enemyRoundHaloMM"):
		w["enemyRoundHaloMM"].multimesh.visible_instance_count = 0


static func reset_counters():
	for k in counters.get("spawned"):
		counters.spawned[k] = 0.0
	for k in counters.get("ground"):
		counters.ground[k] = 0.0
	for k in counters.get("destroyed"):
		counters.destroyed[k] = 0.0
	counters.waves = 0.0
	counters.formations = {}
	counters.mgSfx = 0.0
	counters.playerVolleys = counters.get("mgSfx")
	counters.bombsUsed = 0.0
	counters.missiles = counters.get("bombsUsed")
	counters.enemyRounds = counters.get("missiles")
	counters.bombKills = 0.0
	counters.machineGunHits = counters.get("bombKills")
	counters.healthDrops = 0.0
	counters.moneyDrops = counters.get("healthDrops")
	counters.bombDrops = 0.0
	counters.rams = 0.0
	counters.pickups = counters.get("rams")
	counters.missilesShotDown = 0.0
	counters.fireBlocked = 0.0
	counters.projectilesCulled = 0.0
	counters.playerImpacts.bullet = 0.0
	counters.playerImpacts.missile = 0.0
	counters.playerImpacts.collision = 0.0
	counters.surfaceReconciled.groundToShip = 0.0
	counters.surfaceReconciled.shipToGround = 0.0
	counters.surfaceReconciled.cancelled = 0.0
	for k in counters.get("explosions"):
		counters.explosions[k] = 0.0


static func biome_boundary_z():
	var speed = C().get("scrollSpeed")
	return {
		javaOcean = Stage10FlightWorld.S10_FLIGHT_START_Z - C().get("biomes").get("javaEndSec") * speed,
		oceanKalimantan = Stage10FlightWorld.S10_FLIGHT_START_Z - C().get("biomes").get("oceanEndSec") * speed,
	}


static func biome_at_z(z):
	var b = biome_boundary_z()
	if z > b.get("javaOcean", NAN):
		return "java"
	if z > b.get("oceanKalimantan", NAN):
		return "ocean"
	return "kalimantan"


static func desired_biome():
	return biome_at_z(scroll_z)


static func set_biome(next, announce = true):
	biome = next
	var label = "JAVA AIRSPACE" if biome == "java" else "JAVA SEA CORRIDOR" if biome == "ocean" else "KALIMANTAN AIRSPACE"
	if announce and last_biome_message != label:
		Dom.show_stage_msg(label, 2800.0)
	last_biome_message = label


static func dress_terrain_tile(tile):
	var w = Stage10FlightWorld.stage10_flight_world()
	var half = TILE_LENGTH * 0.5
	var z = tile.get("group").position.z
	var b = biome_boundary_z()
	var key = biome_at_z(z)
	var shore = null
	var coast_key = null
	if b.get("javaOcean", NAN) <= z + half and b.get("javaOcean", NAN) >= z - half:
		coast_key = "coastOut"
		key = coast_key
	elif b.get("oceanKalimantan", NAN) <= z + half and b.get("oceanKalimantan", NAN) >= z - half:
		coast_key = "coastIn"
		key = coast_key
	for name_ in w.get("coastRigs"):
		var rig = w.get("coastRigs")[name_]
		if rig.user_data.get("ownerTile") == tile.get("index") and name_ != coast_key:
			rig.user_data.ownerTile = -1.0
			rig.visible = false
	if coast_key:
		var rig = w.get("coastRigs")[coast_key]
		var boundary = b.get("javaOcean") if coast_key == "coastOut" else b.get("oceanKalimantan")
		rig.user_data.ownerTile = tile.get("index")
		rig.position = Vector3(tile.get("group").position.x, 0.0, z)
		rig.visible = true
		shore = Stage10FlightWorld.set_coast_shoreline(rig, boundary - z)
	for name_ in tile.get("biomes"):
		var group = tile.get("biomes")[name_]
		group.visible = not coast_key and name_ == key
	tile.dressed = key
	tile.shore = shore
	return key


static func reset_world_positions():
	var w = Stage10FlightWorld.stage10_flight_world()
	for i in w.get("terrainTiles").size():
		w.terrainTiles[i].group.position = Vector3(Stage10FlightWorld.S10_FLIGHT_X, 0.0, (2.0 - i) * TILE_LENGTH)
		dress_terrain_tile(w.get("terrainTiles")[i])
	for i in w.get("clouds").size():
		var c = w.get("clouds")[i]
		c.group.position = Vector3(Stage10FlightWorld.S10_FLIGHT_X + fmod(i * 137.0, 1120.0) - 560.0, 54.0 if fmod(i, 3.0) == 0.0 else 18.0, scroll_z - 390.0 + fmod(i, 9.0) * 92.0 + floorf(i / 9.0) * 40.0)
		c.group.scale = Vector3.ONE * (0.7 + fmod(i, 4.0) * 0.12)


static func reset_flight():
	var w = Stage10FlightWorld.stage10_flight_world()
	elapsed = 0.0
	scroll_z = Stage10FlightWorld.S10_FLIGHT_START_Z
	phase = "combat"
	biome = "java"
	clear_t = 0.0
	victory_armed = false
	transition_committed = false
	player_destroyed_t = 0.0
	player_explosion_pulse = 0.0
	player_impact.active = false
	player_impact.kind = "none"
	player_impact.t = 0.0
	player_impact.offsetZ = 0.0
	player_impact.offsetY = player_impact.get("offsetZ")
	player_impact.offsetX = player_impact.get("offsetY")
	player_impact.yaw = 0.0
	player_impact.pitch = player_impact.get("yaw")
	player_impact.roll = player_impact.get("pitch")
	rng_state = 0x5a10f17
	last_biome_message = ""
	bomb_key = false
	bomb_mouse = bomb_key
	mg_key = bomb_mouse
	mg_mouse = mg_key
	mg_sfx_cooldown = 0.0
	bomb_cooldown = mg_sfx_cooldown
	mg_cooldown = bomb_cooldown
	move_vz = 0.0
	move_vx = move_vz
	bombs = C().get("bomb").get("start")
	wave_t = 1.2
	wave_number = 0.0
	last_formation = ""
	next_wave_entry_side = -1.0
	enemy_fire_gap = 0.0
	peak_enemy_rounds = 0.0
	peak_missiles = 0.0
	ground_t = C().get("ground").get("intervalStartSec") * 0.55
	boss.active = false
	boss.dying = false
	boss.deathT = 0.0
	boss.enraged = false
	boss.maxHp = C().get("boss").get("hp")
	boss.hp = boss.get("maxHp")
	boss.t = 0.0
	boss.entryT = 0.0
	boss.missileCd = 0.0
	boss.gunCd = boss.get("missileCd")
	boss.missileLeft = 0.0
	boss.motionDir = 1.0
	boss.dir = boss.get("motionDir")
	boss.bankTarget = 0.0
	boss.bank = boss.get("bankTarget")
	boss.hitFlash = 0.0
	flight_hp = C().get("playerHp")
	St.player.maxHp = C().get("playerHp")
	St.player.hp = flight_hp
	clear_pools()
	reset_counters()
	reset_world_positions()
	w.playerImpactFx.group.visible = false
	Dom.hide_boss_hud()
	set_biome(biome_at_z(scroll_z), false)
	w.playerAircraft.visible = true
	w.playerAircraft.position = Vector3(Stage10FlightWorld.S10_FLIGHT_X, C().get("altitude"), scroll_z + C().get("arenaBottomOffset") * 0.62)
	w.playerAircraft.rotation = Vector3(0.0, PI * 0.5, 0.0)
	var pdata = w.get("playerAircraft").user_data.get("transport")
	pdata.flightRig.rotation = Vector3(0.0, 0.0, 0.0)
	pdata.fanAngle = 0.0
	for engine in pdata.get("engines"):
		engine.fan.rotation.z = 0.0
	Rig.camera.position = Vector3(w.get("playerAircraft").position.x, C().get("altitude"), w.get("playerAircraft").position.z)


static func update_terrain(dt):
	var w = Stage10FlightWorld.stage10_flight_world()
	var tiles: Array = w.get("terrainTiles")
	var cycle: float = float(tiles.size()) * TILE_LENGTH
	var vis_lim: float = _f_hd + TILE_LENGTH * 0.72
	for tile in tiles:
		var g: Node3D = tile["group"]
		var moved := false
		while g.position.z > scroll_z + TILE_LENGTH * 2.5:
			g.position.z -= cycle
			moved = true
		while g.position.z < scroll_z - cycle + TILE_LENGTH * 1.5:
			g.position.z += cycle
			moved = true
		if moved:
			dress_terrain_tile(tile)
		g.visible = absf(g.position.z - scroll_z) <= vis_lim
	var c_spd: float = float(C()["scrollSpeed"]) * 0.33
	var c_lim: float = _f_hd + 110.0
	for cloud in w.get("clouds"):
		cloud.phase += dt
		var cg: Node3D = cloud["group"]
		var drift: float = float(cloud["drift"])
		cg.position.x += sin(float(cloud["phase"]) * 0.35) * dt * drift
		cg.position.z += dt * (c_spd + drift)
		cg.rotation.y += dt * 0.025
		if cg.position.z > scroll_z + 430.0:
			cg.position.z -= 850.0
			cg.position.x = Stage10FlightWorld.S10_FLIGHT_X + (rand() - 0.5) * 1180.0
		cg.visible = absf(cg.position.z - scroll_z) <= c_lim


static func enemy_variant(slot, type):
	for name_ in slot.get("variants"):
		var model = slot.get("variants")[name_]
		model.visible = Kit.same(name_, type)


static func restore_breakaways(poses):
	for pose in poses:
		pose.part.position = Vector3(pose.x, pose.y, pose.z)
		pose.part.rotation = Vector3(pose.get("rx"), pose.get("ry"), pose.get("rz"))
		pose.part.visible = true


static func reset_target_damage_fx(slot):
	var fx = slot.get("damageFx")
	fx.group.visible = false
	fx.group.position = Vector3(0.0, 0.0, 0.0)
	fx.group.rotation = Vector3(0.0, 0.0, 0.0)
	for fire2 in fx.get("fires"):
		fire2.visible = true
		fire2.scale = Vector3.ONE * 0.1
	for i in Kit.len_of(fx.get("smoke")):
		var smoke = fx.get("smoke")[i]
		smoke.visible = true
		smoke.position = Vector3(0.0, 0.0, -4.0 - i * 3.4)
		smoke.scale = Vector3.ONE * 0.1
	for spark in fx.get("sparks"):
		spark.visible = true
		spark.position = Vector3(0.0, 0.0, 0.0)
		spark.scale = Vector3.ONE * 1.0


static func restore_aircraft_rig(slot):
	if not is_aircraft(slot):
		return
	slot.shipRig = null
	slot.shipMuzzleT = 0.0
	slot.turnT = 0.0
	slot.turnIntensity = 0.0
	slot.turnDir = 0.0
	slot.turnStartYaw = 0.0
	var model = slot.get("variants")[slot.get("type")]
	var rig = model.user_data.get("rig")
	rig.core.position = Vector3(0.0, 0.0, 0.0)
	rig.core.rotation = Vector3(0.0, 0.0, 0.0)
	restore_breakaways(rig.get("breakaways"))
	for control in rig.get("controls"):
		control.rotation.x = 0.0
		control.rotation.z = 0.0
	for engine in rig.get("engines"):
		engine.fan.rotation.z = 0.0
		engine.exhaust.scale = Vector3(1.0, 1.0, 1.0)
		engine.exhaust.visible = true
	for vapor in rig.get("turnVapors"):
		vapor.visible = false
		vapor.scale = Vector3(1.0, 1.0, 1.0)
	var fx = slot.get("damageFx")
	fx.group.visible = false
	fx.group.position = Vector3(0.0, 0.0, 0.0)
	fx.group.rotation = Vector3(0.0, 0.0, 0.0)
	for fire2 in fx.get("fires"):
		fire2.visible = true
		fire2.scale = Vector3.ONE * 0.1
	for i in Kit.len_of(fx.get("smoke")):
		var smoke = fx.get("smoke")[i]
		smoke.visible = true
		smoke.position = Vector3(0.0, 0.0, -4.0 - i * 3.4)
		smoke.scale = Vector3.ONE * 0.1
	for spark in fx.get("sparks"):
		spark.visible = true
		spark.position = Vector3(0.0, 0.0, 0.0)
		spark.scale = Vector3.ONE * 1.0


static func restore_ship_rig(slot):
	if not slot.get("type").begins_with("ship"):
		return
	var rig = slot.get("variants")[slot.get("type")].user_data.get("shipRig")
	var model = slot.get("variants")[slot.get("type")]
	slot.shipRig = rig
	slot.shipMuzzleT = 0.0
	slot.shipMuzzleIndex = 0.0
	slot.shipMissileIndex = 0.0
	rig.mainTurret.rotation = Vector3(0.0, 0.0, 0.0)
	rig.ciws.rotation = Vector3(0.0, 0.0, 0.0)
	rig.gunMount.rotation = Vector3(0.0, 0.0, 0.0)
	rig.gunMount.position.z = rig.get("recoilBaseZ")
	rig.radar.rotation = Vector3(0.0, 0.0, 0.0)
	model.position = Vector3(0.0, 0.0, 0.0)
	model.rotation = Vector3(0.0, 0.0, 0.0)
	restore_breakaways(rig.get("breakaways"))
	for flash in rig.get("muzzleFlashes"):
		flash.visible = false
		flash.scale = Vector3.ONE * 0.1
	for wake in rig.get("wakes"):
		wake.visible = true
		wake.scale = Vector3(1.0, 1.0, 1.0)
	reset_target_damage_fx(slot)


static func init_enemy_slot(slot, type):
	var cfg = ec(type)
	var w = Stage10FlightWorld.stage10_flight_world()
	slot.active = true
	slot.destroying = false
	slot.type = type
	slot.hp = cfg.get("hp")
	slot.maxHp = cfg.get("hp")
	slot.t = rand() * 6.28
	slot.fireCd = 0.7 + rand() * 1.1
	slot.burstLeft = Kit.or_(cfg.get("burstShots"), 0.0)
	slot.hitFlash = 0.0
	slot.armed = true
	slot.carriesUpgrade = false
	slot.enginePhase = rand() * PI * 2.0
	slot.surfaceEntered = false
	slot.surfaceBiome = null
	slot.heading = 0.0
	slot.radius = w.get("playerAircraft").user_data.get("transport").get("flightVisual").get("enemyAircraftHitRadius") if type.begins_with("air") else w.get("surfaceVisual").get("hitRadius")[type]
	slot.group.visible = true
	slot.group.scale = Vector3.ONE * 1.0
	enemy_variant(slot, type)
	if type.begins_with("air"):
		restore_aircraft_rig(slot)
	else:
		slot.damageFx.group.visible = false
		restore_ship_rig(slot)
	counters.spawned[type] += 1.0


static func spawn_enemy(type, x = null, z = null):
	var w = Stage10FlightWorld.stage10_flight_world()
	var aircraft = type.begins_with("air")
	if aircraft and x == null and z == null and active_aircraft_count() >= C().get("maxAircraftOnScreen", NAN):
		return null
	var family = "air" if aircraft else "ship"
	var slot = Kit.find(w.get("enemies"), func(e): return not e.get("active") and not e.get("destroying") and e.get("family") == family)
	if not slot:
		return null
	init_enemy_slot(slot, type)
	var frame = aircraft_flight_frame()
	var sx = frame.get("cx") + (rand() * 2.0 - 1.0) * frame.get("laneHalfWidth") * 0.82 if x == null else x
	var sz = frame.get("top") - slot.get("radius") - 18.0 - rand() * 35.0 if z == null else z
	slot.group.position = Vector3(sx, 1.2 if type.begins_with("ship") else C().get("altitude"), sz)
	slot.group.rotation = Vector3(0.0, 0.0, 0.0)
	if aircraft:
		slot.path = "kamikaze" if type == "airC" else "hold"
		if slot.get("path") == "kamikaze":
			lock_ram_aim(slot, Rig.camera.position.x, Rig.camera.position.z)
		slot.holdX = sx
		slot.holdZOffset = sz - scroll_z
		slot.weaveAmp = rand_range(10.0, 22.0)
		slot.weaveRate = rand_range(0.5, 1.05)
		slot.dwellLeft = C().get("waves").get("dwellSec")
		slot.entryFrom = "direct"
		slot.group.rotation.y = YAW_UP
		slot.heading = YAW_UP
	else:
		slot.path = "surface"
		slot.entryFrom = "surface"
		slot.surfaceBiome = biome_at_z(sz)
		slot.surfaceEntered = on_flight_screen(sx, sz, slot.get("radius"))
	return slot


static func spawn_wave(opts = {}):
	if opts == null:
		opts = {}
	var w = Stage10FlightWorld.stage10_flight_world()
	var cfg = C().get("waves")
	var frame = aircraft_flight_frame()
	var span = w.get("playerAircraft").user_data.get("transport").get("flightVisual").get("enemyAircraftSpan")
	var room = C().get("maxAircraftOnScreen") - active_aircraft_count()
	if room <= 0.0:
		return null
	var size = (opts.get("size") if opts.get("size") else floorf(rand_range(cfg.get("sizeMin"), cfg.get("sizeMax")) + 0.5))
	size = maxf(1.0, minf(size, room))
	var name_ = opts.get("formation")
	if not name_:
		while true:
			name_ = FORMATION_NAMES[floorf(rand() * FORMATION_NAMES.size())]
			if not (FORMATION_NAMES.size() > 1.0 and name_ == last_formation):
				break
	last_formation = name_
	var entry = ("left" if next_wave_entry_side < 0.0 else "right") if opts.get("entry") == "top" else (opts.get("entry") if opts.get("entry") else "left" if next_wave_entry_side < 0.0 else "right")
	next_wave_entry_side *= -1.0
	var type = (opts.get("type") if opts.get("type") else choose_wave_type())
	var slots = FORMATIONS[name_].call(size)
	var armed_every = maxf(1.0, floorf(1.0 / clamp_(cfg.get("shooterFraction"), 0.05, 1.0) + 0.5))
	var pitch = span * 1.28
	var spread = Kit.max_of(slots.map(func(s): return absf(s.get("dx")))) * pitch
	var lead_x = clamp_(frame.get("cx") + rand_range(-1.0, 1.0) * frame.get("laneHalfWidth") * 0.62, frame.get("left") + spread + span, frame.get("right") - spread - span)
	var hold_offset = -frame.get("laneHalfDepth") * rand_range(0.18, 0.66)
	var born = []
	for slot in slots:
		var e = Kit.find(w.get("enemies"), func(s): return not s.get("active") and not s.get("destroying") and s.get("family") == "air")
		if not e:
			break
		init_enemy_slot(e, type)
		e.holdX = clamp_(lead_x + slot.get("dx") * pitch, frame.get("left") + span, frame.get("right") - span)
		e.holdZOffset = hold_offset + slot.get("dz") * pitch * 0.72
		e.weaveAmp = rand_range(8.0, 18.0)
		e.weaveRate = rand_range(0.55, 1.1)
		e.dwellLeft = cfg.get("dwellSec") * rand_range(0.85, 1.25)
		e.entryFrom = entry
		e.formation = name_
		e.wave = wave_number
		e.armed = fmod(born.size(), armed_every) == 0.0
		var side = -1.0 if entry == "left" else 1.0
		e.crossDir = -side
		var side_x = frame.get("cx") + side * (frame.get("halfWidth") + e.get("radius") + 26.0 - slot.get("dz") * pitch)
		if type == "airC":
			e.path = "kamikaze"
			e.armed = false
			e.group.position = Vector3(side_x, C().get("altitude"), scroll_z + e.get("holdZOffset") + slot.get("dx") * pitch * 0.8)
			lock_ram_aim(e, Rig.camera.position.x, Rig.camera.position.z)
			e.carriesUpgrade = born.size() == 0.0 and rand() < cfg.get("upgradeDropChance", NAN)
			born.append(e)
			continue
		e.apP0x = side_x
		e.apP1x = e.get("holdX")
		var horiz_run = absf(e.get("holdX") - e.get("apP0x"))
		var drop_cap = maxf(span * 2.0, frame.get("laneHalfDepth") * 0.85)
		e.entryDrop = minf(drop_cap, maxf(span * 2.0, horiz_run * 0.32))
		e.apZ0 = e.get("holdZOffset") + e.get("entryDrop")
		e.apT = 0.0
		e.path = "approach"
		e.group.position = Vector3(e.get("apP0x"), C().get("altitude"), scroll_z + e.get("apZ0"))
		var initial_yaw = atan2(e.get("crossDir"), 0.0)
		e.heading = initial_yaw
		e.group.rotation = Vector3(0.0, initial_yaw, 0.0)
		e.carriesUpgrade = born.size() == 0.0 and rand() < cfg.get("upgradeDropChance", NAN)
		born.append(e)
	if not born.size():
		return null
	wave_number += 1.0
	counters.waves += 1.0
	counters.formations[name_] = Kit.or_(Kit.at(counters.get("formations"), name_), 0.0) + 1.0
	return {formation = name_, entry = entry, type = type, size = born.size(), members = born}


static func choose_wave_type():
	var r = rand()
	var progress = clamp_(elapsed / maxf(1.0, C().get("durationSec")), 0.0, 1.0)
	if r < 0.3 - progress * 0.12:
		return "airC"
	if r < 0.78 - progress * 0.16:
		return "airB"
	return "airA"


static func ground_kinds_for_biome(route_biome = biome):
	if route_biome == "ocean":
		return []
	return ["turret", "tank", "bunker", "depot"] if route_biome == "java" else ["turret", "tank", "bunker"]


static func spawn_ground_target(kind = null, x = null, z = null):
	var w = Stage10FlightWorld.stage10_flight_world()
	var frame = aircraft_flight_frame()
	var gz = player_screen_top_z() - C().get("ground").get("leadMargin") - rand() * 160.0 if z == null else z
	var route_biome = biome_at_z(gz)
	var kinds = ground_kinds_for_biome(route_biome)
	if not kinds.size() or kind and not Kit.includes(kinds, kind):
		return null
	var type = (kind if kind else kinds[floorf(rand() * kinds.size())] if kinds.size() else null)
	if not type:
		return null
	var slot = Kit.find(w.get("groundTargets"), func(g): return not g.get("active") and not g.get("destroying") and g.get("kind") == type)
	var chosen = type
	if not slot:
		slot = Kit.find(w.get("groundTargets"), func(g): return not g.get("active") and not g.get("destroying") and g.get("kind") in kinds)
		if slot:
			chosen = slot.get("kind")
	if not slot:
		return null
	var cfg = ec(chosen)
	slot.active = true
	slot.destroying = false
	slot.type = chosen
	slot.hp = cfg.get("hp")
	slot.maxHp = cfg.get("hp")
	slot.radius = w.get("groundVisual").get("hitRadius")[chosen]
	slot.hitFlash = 0.0
	slot.t = rand() * 6.28
	slot.fireCd = 0.8 + rand() * 1.4
	slot.burstLeft = Kit.or_(cfg.get("burstShots"), 0.0)
	slot.speed = Kit.or_(cfg.get("speed"), 0.0)
	slot.drift = -1.0 if rand() < 0.5 else 1.0
	slot.group.visible = true
	slot.group.scale = Vector3.ONE * 1.0
	for name_ in slot.get("variants"):
		var model = slot.get("variants")[name_]
		model.visible = name_ == chosen
	slot.turret = Kit.or_(slot.get("variants")[chosen].user_data.get("turret"), null)
	slot.rig = Kit.or_(slot.get("variants")[chosen].user_data.get("groundRig"), null)
	slot.destructionRig = slot.get("variants")[chosen].user_data.get("destructionRig")
	var model = slot.get("variants")[chosen]
	model.position = Vector3(0.0, 0.0, 0.0)
	model.rotation = Vector3(0.0, 0.0, 0.0)
	restore_breakaways(slot.get("destructionRig").get("breakaways"))
	reset_target_damage_fx(slot)
	slot.muzzleT = 0.0
	slot.muzzleIndex = 0.0
	if Kit.truthy(slot.get("rig")):
		slot.rig.traverse.rotation = Vector3(0.0, 0.0, 0.0)
		slot.rig.elevation.rotation = Vector3(0.0, 0.0, 0.0)
		slot.rig.elevation.position.z = slot.get("rig").get("recoilBaseZ")
		if slot.get("rig").get("radar"):
			slot.rig.radar.rotation = Vector3(0.0, 0.0, 0.0)
		for flash in slot.get("rig").get("muzzleFlashes"):
			flash.visible = false
			flash.scale = Vector3.ONE * 0.1
	var gx = x
	for tries in 8:
		if x == null:
			gx = frame.get("cx") + rand_range(-1.0, 1.0) * frame.get("laneHalfWidth") * 0.9
		var clear = true
		for other in w.get("groundTargets"):
			if not other.get("active") and not other.get("destroying") or Kit.same(other, slot):
				continue
			if Kit.hypot(gx - other.get("group").position.x, gz - other.get("group").position.z) < slot.get("radius") + other.get("radius"):
				clear = false
				break
		if clear or x != null and z != null:
			break
	slot.group.position = Vector3(gx, 0.0, gz)
	slot.group.rotation = Vector3(0.0, rand() * 0.4 - 0.2, 0.0)
	slot.surfaceBiome = biome_at_z(gz)
	slot.surfaceEntered = on_flight_screen(gx, gz, slot.get("radius"))
	counters.ground[chosen] += 1.0
	return slot


static func release_pending_surface(slot):
	reset_pool_item(slot)
	for v in slot.get("variants").values():
		v.visible = false
	slot.surfaceEntered = false
	slot.surfaceBiome = null


static func spawn_scheduled_surface():
	var w = Stage10FlightWorld.stage10_flight_world()
	var frame = aircraft_flight_frame()
	var z = player_screen_top_z() - C().get("ground").get("leadMargin") - rand() * 160.0
	var route_biome = biome_at_z(z)
	if route_biome == "ocean":
		var x = frame.get("cx") + rand_range(-1.0, 1.0) * frame.get("laneHalfWidth") * 0.82
		return spawn_enemy("shipB" if rand() < 0.62 else "shipA", x, z)
	if active_count(w.get("groundTargets")) >= C().get("ground").get("maxActive", NAN):
		return null
	return spawn_ground_target(null, null, z)


static func reconcile_pending_surface_targets():
	var w = Stage10FlightWorld.stage10_flight_world()
	var pending_ships = []
	var pending_ground = []
	for enemy in w.get("enemies"):
		if not enemy.get("active") or enemy.get("destroying") or not (enemy.get("type").begins_with("ship") if enemy.get("type") else null):
			continue
		if on_flight_screen(enemy.get("group").position.x, enemy.get("group").position.z, enemy.get("radius")):
			enemy.surfaceEntered = true
		if not enemy.get("surfaceEntered") and biome_at_z(enemy.get("group").position.z) != "ocean":
			pending_ships.append(enemy)
	for ground in w.get("groundTargets"):
		if not ground.get("active") or ground.get("destroying"):
			continue
		if on_flight_screen(ground.get("group").position.x, ground.get("group").position.z, ground.get("radius")):
			ground.surfaceEntered = true
		if not ground.get("surfaceEntered") and biome_at_z(ground.get("group").position.z) == "ocean":
			pending_ground.append(ground)
	for ship in pending_ships:
		var x = ship.get("group").position.x
		var z = ship.get("group").position.z
		release_pending_surface(ship)
		var replacement = spawn_ground_target(null, x, z)
		if replacement:
			counters.surfaceReconciled.shipToGround += 1.0
		else:
			counters.surfaceReconciled.cancelled += 1.0
	for ground in pending_ground:
		var x = ground.get("group").position.x
		var z = ground.get("group").position.z
		release_pending_surface(ground)
		var replacement = spawn_enemy("shipB" if rand() < 0.62 else "shipA", x, z)
		if replacement:
			counters.surfaceReconciled.groundToShip += 1.0
		else:
			counters.surfaceReconciled.cancelled += 1.0


static func spawn_enemy_round(x, z, y, damage, target_x = null, target_z = null, spread_rad = null, bypass_gap = false, sfx_key = null, sfx_vol = 0.38):
	var w = Stage10FlightWorld.stage10_flight_world()
	if not bypass_gap and enemy_fire_gap > 0.0:
		counters.fireBlocked += 1.0
		return false
	if active_count(w.get("enemyRounds")) >= fire().get("maxActiveRounds", NAN):
		counters.fireBlocked += 1.0
		return false
	var p = Kit.find(w.get("enemyRounds"), func(b): return not b.get("active"))
	if not p:
		return false
	if not bypass_gap:
		enemy_fire_gap = fire().get("minGapSec")
	if spread_rad == null:
		spread_rad = fire().get("aimJitterDeg") * PI / 180.0
	var tx = Rig.camera.position.x if target_x == null else target_x
	var tz = Rig.camera.position.z if target_z == null else target_z
	var a = atan2(tx - x, tz - z)
	if spread_rad:
		a += (rand() * 2.0 - 1.0) * spread_rad
	p.active = true
	p.mesh.visible = true
	p.mesh.position = Vector3(x, y, z)
	p.vx = sin(a) * C().get("enemyBulletSpeed")
	p.vz = cos(a) * C().get("enemyBulletSpeed")
	p.rangeLeft = C().get("enemyBulletRange")
	p.life = C().get("enemyBulletRange") / maxf(1.0, C().get("enemyBulletSpeed"))
	p.damage = damage
	p.entered = on_flight_screen(x, z)
	p.mesh.rotation.y = a
	counters.enemyRounds += 1.0
	var chosen_sfx = Sfx.sfx_fighter_shot if sfx_key == null else str(sfx_key)
	if not chosen_sfx.is_empty():
		Sfx.play_sfx(chosen_sfx, sfx_vol)
	return true


static func spawn_missile(x, z, y, cfg, damage):
	var w = Stage10FlightWorld.stage10_flight_world()
	if active_count(w.get("missiles")) >= fire().get("maxActiveMissiles", NAN):
		counters.fireBlocked += 1.0
		return false
	var p = Kit.find(w.get("missiles"), func(b): return not b.get("active"))
	if not p:
		return false
	var a = atan2(Rig.camera.position.x - x, Rig.camera.position.z - z)
	p.active = true
	p.mesh.visible = true
	p.mesh.position = Vector3(x, y, z)
	p.angle = a
	p.speed = cfg.get("missileSpeed")
	p.turn = cfg.get("missileTurnRate")
	p.life = fire().get("missileLifeSec")
	p.damage = damage
	p.homeLeft = fire().get("missileHomeSec")
	p.hp = fire().get("missileHp")
	p.radius = w.get("missileVisual").get("hitRadius")
	p.entered = on_flight_screen(x, z)
	p.mesh.rotation.y = a
	counters.missiles += 1.0
	Sfx.play_sfx(Sfx.sfx_missile_launch, 0.42)
	return true


static func spawn_drop(type, value, x, _y, z):
	var w = Stage10FlightWorld.stage10_flight_world()
	var p = Kit.find(w.get("drops"), func(d): return not d.get("active"))
	if not p:
		for d in w.get("drops"):
			if not d.get("collecting") and (not p or d.get("age", NAN) > p.get("age", NAN)):
				p = d
		if not p:
			p = w.get("drops").reduce(func(a, b): return a if Kit.or_(a.get("age"), 0.0) > Kit.or_(b.get("age"), 0.0) else b, null)
	if not p:
		return false
	p.active = true
	p.group.visible = true
	p.type = type
	p.value = value
	p.collecting = false
	p.collectT = 0.0
	p.age = 0.0
	p.baseY = C().get("altitude")
	p.group.position = Vector3(x, p.get("baseY"), z)
	p.group.scale = Vector3.ONE * 1.0
	for name_ in p.get("variants"):
		var model = p.get("variants")[name_]
		model.visible = Kit.same(name_, type)
	if type == "money":
		counters.moneyDrops += 1.0
	elif type == "health":
		counters.healthDrops += 1.0
	elif type == "bomb":
		counters.bombDrops += 1.0
	return true


static func roll_drop(cfg_type, x, y, z, carries_upgrade = false):
	if carries_upgrade:
		if bombs < C().get("bomb").get("max", NAN):
			return spawn_drop("bomb", 1.0, x, y, z)
		return spawn_drop("money", Kit.or_(cfg_type.get("money"), 40.0) * 2.0, x, y, z)
	var r = rand()
	if r < cfg_type.get("moneyChance", NAN):
		spawn_drop("money", cfg_type.get("money"), x, y, z)
	elif r < cfg_type.get("moneyChance") + cfg_type.get("healthChance"):
		spawn_drop("health", C().get("healthHealFraction") * C().get("playerHp"), x, y, z)


static func spawn_explosion(x, y, z, size, kind, visual_seed = null):
	var w = Stage10FlightWorld.stage10_flight_world()
	var seeded_state = [0.0 if visual_seed == null else Kit.u32(visual_seed)]
	var _fn3 = func():
		seeded_state[0] = Kit.u32(Kit.imul(seeded_state[0], 1664525.0) + 1013904223.0)
		return seeded_state[0] / 4294967296.0
	var visual_rand = rand if visual_seed == null else _fn3
	var p = Kit.find(w.get("explosions"), func(e): return not e.get("active"))
	if not p:
		p = w.get("explosions").reduce(func(a, b): return a if Kit.or_(a.get("t"), 0.0) > Kit.or_(b.get("t"), 0.0) else b, null)
	p.active = true
	p.group.visible = true
	p.group.position = Vector3(x, y, z)
	p.group.scale = Vector3.ONE * 1.0
	p.t = 0.0
	p.duration = 2.2 if kind == "player" or kind == "boss" else 1.15
	p["size"] = size
	p.kind = kind
	p.core.scale = Vector3.ONE * 0.1
	p.fire.scale = Vector3.ONE * 0.1
	p.ring.scale = Vector3.ONE * 0.1
	for i in p.get("debris").size():
		var d = p.get("debris")[i]
		var a = float(i) / p.get("debris").size() * PI * 2.0 + visual_rand.call() * 0.35
		d.position = Vector3(0.0, 0.0, 0.0)
		d.rotation = Vector3(visual_rand.call() * 3.0, visual_rand.call() * 3.0, visual_rand.call() * 3.0)
		d.visible = true
		d.user_data.vx = cos(a) * size * (8.0 + visual_rand.call() * 14.0)
		d.user_data.vz = sin(a) * size * (8.0 + visual_rand.call() * 14.0)
		d.user_data.vy = 10.0 + visual_rand.call() * 18.0
	for i in Kit.len_of(p.get("smoke")):
		p.smoke[i].position = Vector3((visual_rand.call() - 0.5) * size * 3.0, i * 1.8, (visual_rand.call() - 0.5) * size * 3.0)
		p.smoke[i].scale = Vector3.ONE * 0.1
		p.smoke[i].visible = true
	if kind in counters.get("explosions"):
		counters.explosions[kind] += 1.0
	Sfx.play_sfx(Sfx.sfx_rocket_explode if kind == "blast" else Sfx.sfx_explode, 0.95 if kind == "player" or kind == "boss" else 0.65)
	return p


static func update_explosions(dt):
	var w = Stage10FlightWorld.stage10_flight_world()
	for p in w.get("explosions"):
		if not p.get("active"):
			continue
		p.t += dt
		var q = float(p.get("t")) / p.get("duration")
		p.core.scale = Vector3.ONE * (p.get("size") * (0.2 + sin(minf(1.0, q) * PI) * 2.6))
		p.fire.scale = Vector3.ONE * (p.get("size") * (0.3 + sin(minf(1.0, q * 1.4) * PI) * 1.8))
		p.ring.scale = Vector3.ONE * (p.get("size") * (0.3 + q * 6.0))
		for d in p.get("debris"):
			d.position.x += d.user_data.get("vx") * dt
			d.position.z += d.user_data.get("vz") * dt
			d.position.y += d.user_data.get("vy") * dt
			d.user_data.vy -= 34.0 * dt
			d.rotation.x += dt * 5.0
			d.rotation.z += dt * 4.0
		for i in Kit.len_of(p.get("smoke")):
			var s = p.get("smoke")[i]
			s.position.y += dt * (8.0 + i * 2.0)
			s.scale = Vector3.ONE * (p.get("size") * (0.2 + q * (1.5 + i * 0.18)))
		if p.get("t", NAN) >= p.get("duration"):
			reset_pool_item(p)


static func kill_enemy(enemy, with_drop = true):
	if not enemy.get("active"):
		return
	var ship = enemy.get("type").begins_with("ship")
	if with_drop:
		roll_drop(ec(enemy.get("type")), enemy.get("group").position.x, enemy.get("group").position.y, enemy.get("group").position.z, not (not enemy.get("carriesUpgrade")))
	if ship:
		begin_surface_destruction(enemy)
		counters.destroyed.ships += 1.0
	else:
		begin_aircraft_destruction(enemy)
		counters.destroyed.aircraft += 1.0
	St.stats.kills += 1.0


static func kill_ground_target(target, with_drop = true):
	if not target.get("active"):
		return
	if with_drop:
		roll_drop(ec(target.get("type")), target.get("group").position.x, 12.0, target.get("group").position.z, false)
	begin_ground_destruction(target)
	counters.destroyed.ground += 1.0
	St.stats.kills += 1.0


static func damage_enemy(enemy, damage):
	if not enemy.get("active"):
		return false
	enemy.hp -= damage
	enemy.hitFlash = 0.12
	St.stats.hits += 1.0
	enemy.group.scale = Vector3.ONE * 1.08
	if enemy.get("hp", NAN) <= 0.0:
		kill_enemy(enemy, true)
	return true


static func damage_ground_target(target, damage):
	if not target.get("active"):
		return false
	target.hp -= damage
	target.hitFlash = 0.12
	St.stats.hits += 1.0
	target.group.scale = Vector3.ONE * 1.06
	if target.get("hp", NAN) <= 0.0:
		kill_ground_target(target, true)
	return true


static func damage_boss(damage):
	if not boss.get("active") or boss.get("dying"):
		return false
	boss.hp = maxf(0.0, boss.get("hp") - damage)
	boss.hitFlash = 0.1
	St.stats.hits += 1.0
	if not boss.get("enraged") and boss.get("hp", NAN) <= boss.get("maxHp") * C().get("boss").get("enrageHpFrac"):
		boss.enraged = true
		Dom.show_stage_msg("BOMBER ARMOR BREACHED", 2600.0)
	if boss.get("hp", NAN) <= 0.0:
		start_boss_death()
	return true


static func impact_rank(kind):
	return 3.0 if kind == "collision" else 2.0 if kind == "missile" else 1.0


static func begin_player_impact(kind = "bullet", source_x = null, source_z = null):
	if kind == null:
		kind = "bullet"
	if phase == "playerDestroyed":
		return false
	var cfg = C().get("playerImpact")
	var rank = impact_rank(kind)
	if player_impact.get("active"):
		var current_rank = impact_rank(player_impact.get("kind"))
		if rank < current_rank or rank == current_rank and player_impact.get("t", NAN) < player_impact.get("duration") * 0.28:
			return false
	var plane = Stage10FlightWorld.stage10_flight_world().get("playerAircraft")
	var dx = plane.position.x - (plane.position.x if source_x == null else source_x)
	var dz = plane.position.z - (plane.position.z - 1.0 if source_z == null else source_z)
	var d = Kit.or_(Kit.hypot(dx, dz), 1.0)
	dx /= float(d)
	dz /= float(d)
	var alternate = -1.0 if Kit.band(counters.get("playerImpacts").get("bullet") + counters.get("playerImpacts").get("missile") + counters.get("playerImpacts").get("collision"), 1.0) else 1.0
	player_impact.active = true
	player_impact.kind = kind
	player_impact.t = 0.0
	player_impact.duration = cfg.get("collisionDurationSec") if kind == "collision" else cfg.get("missileDurationSec") if kind == "missile" else cfg.get("bulletDurationSec")
	player_impact.dirX = dx
	player_impact.dirZ = dz
	player_impact.rollSign = signf(dx) if absf(dx) > 0.08 else alternate
	player_impact.strength = rank
	player_impact.offsetZ = 0.0
	player_impact.offsetY = player_impact.get("offsetZ")
	player_impact.offsetX = player_impact.get("offsetY")
	player_impact.yaw = 0.0
	player_impact.pitch = player_impact.get("yaw")
	player_impact.roll = player_impact.get("pitch")
	counters.playerImpacts[kind] += 1.0
	var fx = Stage10FlightWorld.stage10_flight_world().get("playerImpactFx")
	fx.group.visible = true
	fx.group.position = plane.position
	fx.group.rotation = Vector3(0.0, 0.0, 0.0)
	fx.flash.visible = true
	fx.flash.scale = Vector3.ONE * 0.1
	fx.ring.visible = true
	fx.ring.scale = Vector3.ONE * 0.1
	var spread = 13.0 if kind == "bullet" else 27.0 if kind == "missile" else 34.0
	for i in Kit.len_of(fx.get("sparks")):
		var spark = fx.get("sparks")[i]
		var a = float(i) / Kit.len_of(fx.get("sparks")) * PI * 2.0 + player_impact.get("rollSign") * 0.24
		spark.visible = kind != "bullet" or i < 7.0
		spark.position = Vector3(0.0, 0.0, 0.0)
		spark.scale = Vector3.ONE * 1.0
		spark.user_data.vx = cos(a) * (spread * (0.55 + fmod(i, 4.0) * 0.16))
		spark.user_data.vz = sin(a) * (spread * (0.48 + fmod(i, 3.0) * 0.18))
		spark.user_data.vy = 5.0 + fmod(i, 5.0) * 2.1
		spark.rotation = Vector3(i * 0.31, i * 0.47, i * 0.23)
	for i in Kit.len_of(fx.get("smoke")):
		var smoke = fx.get("smoke")[i]
		smoke.visible = kind != "bullet"
		smoke.position = Vector3((i - 2.5) * 1.1, -0.5 + fmod(i, 2.0), -i * 1.3)
		smoke.scale = Vector3.ONE * 0.1
	for i in Kit.len_of(fx.get("fire")):
		var fire2 = fx.get("fire")[i]
		fire2.visible = kind != "bullet"
		fire2.position = Vector3((i - 1.0) * 2.4, 0.0, -1.0 + i * 1.2)
		fire2.scale = Vector3.ONE * 0.1
	for i in fx.get("debris").size():
		var debris = fx.get("debris")[i]
		var a = float(i) / fx.get("debris").size() * PI * 2.0
		debris.visible = kind == "collision"
		debris.position = Vector3(0.0, 0.0, 0.0)
		debris.scale = Vector3.ONE * 1.0
		debris.user_data.vx = cos(a) * (13.0 + fmod(i, 3.0) * 4.0)
		debris.user_data.vz = sin(a) * (11.0 + fmod(i, 4.0) * 3.0)
		debris.user_data.vy = 7.0 + fmod(i, 4.0) * 2.8
		debris.rotation = Vector3(i * 0.37, i * 0.29, i * 0.41)
	Rig.add_cam_shake(5.5 if kind == "collision" else 3.2 if kind == "missile" else 0.75)
	return true


static func update_player_impact(dt):
	if not player_impact.get("active"):
		return
	var cfg = C().get("playerImpact")
	var fx = Stage10FlightWorld.stage10_flight_world().get("playerImpactFx")
	player_impact.t += dt
	var q = clamp_(player_impact.get("t") / maxf(0.01, player_impact.get("duration")), 0.0, 1.0)
	var recover = sin(q * PI)
	var fade = 1.0 - q
	var bullet = player_impact.get("kind") == "bullet"
	var missile = player_impact.get("kind") == "missile"
	var kick = cfg.get("bulletKick") if bullet else cfg.get("missileKick") if missile else cfg.get("collisionKick")
	var roll_deg = cfg.get("bulletRollDeg") if bullet else cfg.get("missileRollDeg") if missile else cfg.get("collisionRollDeg")
	var vibration = sin(player_impact.get("t") * (72.0 if bullet else 42.0)) * fade * (1.25 if bullet else 2.8 if missile else 3.8)
	player_impact.offsetX = player_impact.get("dirX") * kick * recover + player_impact.get("rollSign") * vibration
	player_impact.offsetZ = player_impact.get("dirZ") * kick * recover * 0.52 + cos(player_impact.get("t") * 37.0) * fade * player_impact.get("strength")
	var drop = cfg.get("missileAltitudeDrop") if missile else cfg.get("collisionAltitudeDrop") if player_impact.get("kind") == "collision" else 0.0
	player_impact.offsetY = -drop * recover
	player_impact.roll = player_impact.get("rollSign") * roll_deg * PI / 180.0 * recover
	player_impact.pitch = (-0.24 if missile else -0.06 if bullet else 0.2) * recover
	player_impact.yaw = player_impact.get("rollSign") * (0.32 if player_impact.get("kind") == "collision" else 0.13 if missile else 0.035) * recover
	var flash_life = 0.5 if bullet else 0.34
	fx.flash.visible = q < flash_life
	if fx.get("flash").visible:
		fx.flash.scale = Vector3.ONE * ((5.0 if bullet else 10.0 if missile else 13.0) * maxf(0.08, 1.0 - q / flash_life))
	fx.ring.visible = q < 0.7
	if fx.get("ring").visible:
		fx.ring.scale = Vector3.ONE * ((3.0 if bullet else 6.0) + q * (22.0 if bullet else 38.0))
	for spark in fx.get("sparks"):
		if spark.visible:
			spark.position.x += spark.user_data.get("vx") * dt
			spark.position.z += spark.user_data.get("vz") * dt
			spark.position.y += spark.user_data.get("vy") * dt
			spark.user_data.vy -= 24.0 * dt
			spark.rotation.x += dt * 13.0
			spark.rotation.z += dt * 10.0
			spark.scale = Vector3.ONE * maxf(0.03, fade * 1.1)
	for i in Kit.len_of(fx.get("smoke")):
		var smoke = fx.get("smoke")[i]
		if not smoke.visible:
			continue
		smoke.position.x += sin(player_impact.get("t") * 5.0 + i) * dt * 2.2
		smoke.position.y += dt * (3.4 + i * 0.35)
		smoke.position.z += dt * (2.0 + i * 0.25)
		smoke.scale = Vector3.ONE * (0.45 + q * (2.2 + i * 0.28))
	for i in Kit.len_of(fx.get("fire")):
		var fire2 = fx.get("fire")[i]
		if not fire2.visible:
			continue
		fire2.position.y += dt * (2.2 + i * 0.4)
		fire2.scale = Vector3.ONE * maxf(0.08, (1.5 + i * 0.5) * fade * (0.8 + sin(player_impact.get("t") * 25.0 + i) * 0.2))
	for debris in fx.get("debris"):
		if debris.visible:
			debris.position.x += debris.user_data.get("vx") * dt
			debris.position.z += debris.user_data.get("vz") * dt
			debris.position.y += debris.user_data.get("vy") * dt
			debris.user_data.vy -= 20.0 * dt
			debris.rotation.x += dt * 8.0
			debris.rotation.y += dt * 11.0
			debris.scale = Vector3.ONE * maxf(0.08, fade)
	if q >= 1.0:
		player_impact.active = false
		player_impact.kind = "none"
		player_impact.offsetZ = 0.0
		player_impact.offsetY = player_impact.get("offsetZ")
		player_impact.offsetX = player_impact.get("offsetY")
		player_impact.yaw = 0.0
		player_impact.pitch = player_impact.get("yaw")
		player_impact.roll = player_impact.get("pitch")
		fx.ring.visible = false
		fx.flash.visible = fx.get("ring").visible
		for part in fx.get("sparks"):
			part.visible = false
		for part in fx.get("smoke"):
			part.visible = false
		for part in fx.get("fire"):
			part.visible = false
		for part in fx.get("debris"):
			part.visible = false
		fx.group.visible = false


static func damage_player(damage, kind = "bullet", source_x = null, source_z = null):
	if kind == null:
		kind = "bullet"
	if not fighting() or St.god_mode:
		return
	if damage > 0.0 and flight_hp > 0.0:
		Achv.record_achievement_hit()
	flight_hp = maxf(0.0, flight_hp - damage)
	St.player.hp = flight_hp
	begin_player_impact(kind, source_x, source_z)
	Sfx.play_sfx(Sfx.sfx_rocket_explode if kind == "missile" else Sfx.sfx_hit, 0.75 if kind == "collision" else 0.7 if kind == "missile" else 0.55)
	if flight_hp <= 0.0:
		start_player_destruction()


static func start_player_destruction():
	if phase == "playerDestroyed":
		return
	Achv.record_achievement_death()
	phase = "playerDestroyed"
	player_destroyed_t = 0.0
	player_explosion_pulse = 0.0
	player_impact.active = false
	Stage10FlightWorld.stage10_flight_world().playerImpactFx.group.visible = false
	bomb_key = false
	bomb_mouse = bomb_key
	mg_key = bomb_mouse
	mg_mouse = mg_key
	St.set_cinematic_active(true)
	spawn_explosion(Stage10FlightWorld.stage10_flight_world().get("playerAircraft").position.x, Stage10FlightWorld.stage10_flight_world().get("playerAircraft").position.y, Stage10FlightWorld.stage10_flight_world().get("playerAircraft").position.z, 2.1, "player")


static func update_player_destruction(dt):
	var plane = Stage10FlightWorld.stage10_flight_world().get("playerAircraft")
	player_destroyed_t += dt
	player_explosion_pulse -= dt
	plane.rotation.y += dt * 2.2
	plane.rotation.z += dt * 1.5
	plane.position.y = maxf(5.0, plane.position.y - dt * 7.0)
	if player_explosion_pulse <= 0.0 and player_destroyed_t < 1.8:
		player_explosion_pulse = 0.24
		spawn_explosion(plane.position.x + (rand() - 0.5) * 22.0, plane.position.y + (rand() - 0.5) * 8.0, plane.position.z + (rand() - 0.5) * 26.0, 0.9 + rand() * 0.7, "player")
	if player_destroyed_t >= 1.65:
		plane.visible = false
	if player_destroyed_t >= PLAYER_EXPLOSION_SEC:
		St.set_cinematic_active(false)
		Game.game_over(false, "AIRCRAFT DESTROYED")


static func animate_enemy_aircraft(enemy, dt):
	var etype: String = enemy["type"]
	var rig: Dictionary = enemy["variants"][etype].user_data["rig"]
	var dtf: float = float(dt)
	var is_c := etype == "airC"
	var eph: float = float(enemy["enginePhase"]) + dtf * (18.0 if is_c else (14.0 if etype == "airB" else 11.0))
	enemy["enginePhase"] = eph
	var pulse := 0.88 + sin(eph * 2.4) * 0.14
	var turn_i: float = float(enemy.get("turnIntensity", 0.0))
	var fan_step := dtf * (34.0 if is_c else 27.0)
	var boost := 1.0 + turn_i * 0.82
	var ex_xy := 0.88 + pulse * 0.12
	var ex_sc := Vector3(ex_xy, ex_xy, pulse * boost)
	for engine in rig["engines"]:
		engine["fan"].rotation.z += fan_step
		engine["exhaust"].scale = ex_sc
	var deflect := clampf(float(enemy["group"].rotation.z) * 0.55, -0.2, 0.2) + sin(float(enemy["t"]) * 2.1) * 0.035
	var ctrls: Array = rig["controls"]
	for i in ctrls.size():
		ctrls[i].rotation.x = -deflect if (i & 1) else deflect
	var v_on := turn_i > 0.12
	var v_sc := Vector3(0.7 + turn_i * 0.75, 0.7 + turn_i * 0.75, 0.45 + turn_i * 1.65) if v_on else Vector3.ONE
	for vapor in rig["turnVapors"]:
		vapor.visible = v_on
		if v_on:
			vapor.scale = v_sc


static func lock_ram_aim(enemy, tx, tz):
	var dx = tx - enemy.get("group").position.x
	var dz = tz - enemy.get("group").position.z
	var d = Kit.or_(Kit.hypot(dx, dz), 1.0)
	enemy.ramX = dx / d
	enemy.ramZ = dz / d
	enemy.heading = atan2(enemy.get("ramX"), enemy.get("ramZ"))
	enemy.group.rotation = Vector3(0.0, enemy.get("heading"), 0.0)


static func begin_aircraft_exit(enemy):
	enemy.path = "exit"
	enemy.turnIntensity = 0.0
	enemy.heading = YAW_UP


static func update_aircraft_approach(enemy, dt, cfg):
	var turn = C().get("waves")
	var p0x = enemy.get("apP0x")
	var p1x = enemy.get("apP1x")
	var p2x = enemy.get("holdX")
	var p0z = enemy.get("apZ0")
	var p1z = enemy.get("apZ0")
	var p2z = enemy.get("holdZOffset")
	var speed = cfg.get("speed") * turn.get("turnSpeedMul")
	var t = enemy.get("apT")
	var dx = 2.0 * (1.0 - t) * (p1x - p0x) + 2.0 * t * (p2x - p1x)
	var dz = 2.0 * (1.0 - t) * (p1z - p0z) + 2.0 * t * (p2z - p1z)
	var len_ = Kit.or_(Kit.hypot(dx, dz), 1.0)
	enemy.apT = minf(1.0, t + float(speed * dt) / len_)
	var q = enemy.get("apT")
	var inv = 1.0 - q
	var x = inv * inv * p0x + 2.0 * inv * q * p1x + q * q * p2x
	var z_off = inv * inv * p0z + 2.0 * inv * q * p1z + q * q * p2z
	var vx = 2.0 * inv * (p1x - p0x) + 2.0 * q * (p2x - p1x)
	var vz = 2.0 * inv * (p1z - p0z) + 2.0 * q * (p2z - p1z)
	var heading = atan2(vx, vz)
	var intensity = sin(q * PI)
	enemy.group.position = Vector3(x, C().get("altitude") + intensity * turn.get("turnClimb"), scroll_z + z_off)
	enemy.group.rotation.y = heading
	enemy.group.rotation.z = -enemy.get("crossDir") * intensity * turn.get("turnBankDeg") * PI / 180.0
	enemy.group.rotation.x = -sin(q * PI) * turn.get("turnPitchDeg") * PI / 180.0
	enemy.heading = heading
	enemy.turnIntensity = intensity
	if q >= 1.0:
		enemy.path = "hold"
		enemy.turnIntensity = 0.0
		enemy.group.position.y = C().get("altitude")
		enemy.group.rotation.x = 0.0
		enemy.group.rotation.z = 0.0
		enemy.group.rotation.y = YAW_UP
		enemy.heading = YAW_UP


static func prime_target_destruction(target, poses):
	target.active = false
	target.destroying = true
	target.deathT = 0.0
	target.group.scale = Vector3.ONE * 1.0
	target.deathSecondary = false
	target.deathFinal = false
	target.deathLeanDir = -1.0 if death_noise(target, 301.0) < 0.5 else 1.0
	var fx = target.get("damageFx")
	fx.group.visible = true
	for i in Kit.len_of(fx.get("fires")):
		var fire2 = fx.get("fires")[i]
		fire2.visible = true
		fire2.position = Vector3((i - 1.0) * 2.8, 2.0 + i * 0.7, (i - 1.0) * -3.2)
		fire2.scale = Vector3.ONE * 0.1
	for i in Kit.len_of(fx.get("smoke")):
		var smoke = fx.get("smoke")[i]
		smoke.visible = true
		smoke.position = Vector3((death_noise(target, 320.0 + i) - 0.5) * 4.0, 2.0 + i * 0.7, -i * 2.5)
		smoke.scale = Vector3.ONE * 0.1
	for i in Kit.len_of(fx.get("sparks")):
		var spark = fx.get("sparks")[i]
		spark.visible = true
		spark.position = Vector3(0.0, 3.0, 0.0)
		var a = float(i) / Kit.len_of(fx.get("sparks")) * PI * 2.0 + death_noise(target, 350.0 + i) * 0.5
		var speed = lerp_(8.0, 20.0, death_noise(target, 370.0 + i))
		spark.user_data.vx = cos(a) * speed
		spark.user_data.vz = sin(a) * speed
		spark.user_data.vy = lerp_(7.0, 18.0, death_noise(target, 390.0 + i))
		spark.rotation = Vector3(death_noise(target, 410.0 + i) * 3.0, death_noise(target, 430.0 + i) * 3.0, death_noise(target, 450.0 + i) * 3.0)
		spark.scale = Vector3.ONE * 1.0
	for i in Kit.len_of(poses):
		var pose = poses[i]
		pose.vx = (death_noise(target, 500.0 + i) - 0.5) * (5.0 + i * 0.8)
		pose.vz = (death_noise(target, 520.0 + i) - 0.5) * (5.0 + i * 0.8)
		pose.vy = 4.5 + death_noise(target, 540.0 + i) * 7.0
		pose.spinX = (death_noise(target, 560.0 + i) - 0.5) * 4.0
		pose.spinY = (death_noise(target, 580.0 + i) - 0.5) * 5.0
		pose.spinZ = (death_noise(target, 600.0 + i) - 0.5) * 4.0


static func update_target_damage_fx(target, dt, q):
	var fx = target.get("damageFx")
	for i in Kit.len_of(fx.get("fires")):
		var fire2 = fx.get("fires")[i]
		var s = (1.9 + i * 0.7) * (0.82 + sin(target.get("deathT") * 22.0 + i) * 0.18) * (1.0 - q * 0.35)
		fire2.position.x += sin(target.get("deathT") * 11.0 + i) * dt * 1.4
		fire2.position.y += dt * (0.8 + i * 0.25)
		fire2.scale = Vector3.ONE * maxf(0.18, s)
	for i in Kit.len_of(fx.get("smoke")):
		var smoke = fx.get("smoke")[i]
		smoke.position.x += sin(target.get("deathT") * 3.5 + i) * dt * (1.5 + i * 0.2)
		smoke.position.y += dt * (3.2 + i * 0.45)
		smoke.position.z -= dt * (1.2 + i * 0.32)
		smoke.scale = Vector3.ONE * (0.55 + q * (3.1 + i * 0.32))
	for spark in fx.get("sparks"):
		spark.position.x += spark.user_data.get("vx") * dt
		spark.position.z += spark.user_data.get("vz") * dt
		spark.position.y += spark.user_data.get("vy") * dt
		spark.user_data.vy -= C().get("targetDeath").get("debrisGravity") * dt
		spark.rotation.x += dt * 9.0
		spark.rotation.z += dt * 7.0
		spark.scale = Vector3.ONE * maxf(0.04, 1.0 - q * 1.8)


static func update_target_breakaways(target, poses):
	var cfg = C().get("targetDeath")
	var age = maxf(0.0, target.get("deathT") - cfg.get("secondaryBlastSec") * 0.55)
	if age <= 0.0:
		return
	for pose in poses:
		pose.part.position.x = pose.x + pose.get("vx") * age
		pose.part.position.z = pose.z + pose.get("vz") * age
		pose.part.position.y = pose.y + pose.get("vy") * age - cfg.get("debrisGravity") * 0.5 * age * age
		pose.part.rotation.x = pose.get("rx") + pose.get("spinX") * age
		pose.part.rotation.y = pose.get("ry") + pose.get("spinY") * age
		pose.part.rotation.z = pose.get("rz") + pose.get("spinZ") * age


static func begin_surface_destruction(enemy):
	var rig = Kit.or_(enemy.get("shipRig"), enemy.get("variants")[enemy.get("type")].user_data.get("shipRig"))
	enemy.shipRig = rig
	prime_target_destruction(enemy, rig.get("breakaways"))
	enemy.deathVX = (death_noise(enemy, 620.0) - 0.5) * 5.0
	enemy.deathVZ = ec(enemy.get("type")).get("speed") * 0.55
	for wake in rig.get("wakes"):
		wake.visible = false
	for flash in rig.get("muzzleFlashes"):
		flash.visible = false
	spawn_explosion(enemy.get("group").position.x, enemy.get("group").position.y + 5.0, enemy.get("group").position.z, 2.1 if enemy.get("type") == "shipA" else 1.7, "ships", (enemy.get("index") + 1.0) * 6151.0)


static func begin_ground_destruction(target):
	var rig = Kit.or_(target.get("destructionRig"), target.get("variants")[target.get("type")].user_data.get("destructionRig"))
	target.destructionRig = rig
	prime_target_destruction(target, rig.get("breakaways"))
	if Kit.truthy(target.get("rig")):
		for flash in target.get("rig").get("muzzleFlashes"):
			flash.visible = false
	var size = 2.4 if target.get("type") == "depot" else 2.0 if target.get("type") == "bunker" else 1.7
	spawn_explosion(target.get("group").position.x, 7.0, target.get("group").position.z, size, "ground", (target.get("index") + 1.0) * 7103.0)


static func finish_target_destruction(target):
	target.damageFx.group.visible = false
	for v in target.get("variants").values():
		v.visible = false
	reset_pool_item(target)


static func update_surface_destruction(enemy, dt):
	var cfg = C().get("targetDeath")
	enemy.deathT += dt
	var q = clamp_(float(enemy.get("deathT")) / cfg.get("shipDurationSec"), 0.0, 1.0)
	var model = enemy.get("variants")[enemy.get("type")]
	enemy.get("group").position.x += enemy.get("deathVX") * dt
	enemy.get("group").position.z += enemy.get("deathVZ") * dt
	enemy.get("group").position.y -= cfg.get("shipSinkSpeed") * dt * (0.35 + q * 0.9)
	model.rotation.z = enemy.get("deathLeanDir") * q * q * 0.34
	model.rotation.x = q * 0.08
	update_target_breakaways(enemy, enemy.get("shipRig").get("breakaways"))
	update_target_damage_fx(enemy, dt, q)
	if not enemy.get("deathSecondary") and enemy.get("deathT", NAN) >= cfg.get("secondaryBlastSec", NAN):
		enemy.deathSecondary = true
		spawn_explosion(enemy.get("group").position.x + enemy.get("deathLeanDir") * 8.0, enemy.get("group").position.y + 5.0, enemy.get("group").position.z - 5.0, 1.25, "ships", (enemy.get("index") + 1.0) * 6151.0 + 1.0)
	if not enemy.get("deathFinal") and enemy.get("deathT", NAN) >= cfg.get("finalBlastSec", NAN):
		enemy.deathFinal = true
		spawn_explosion(enemy.get("group").position.x, maxf(2.0, enemy.get("group").position.y + 3.0), enemy.get("group").position.z, 2.35, "ships", (enemy.get("index") + 1.0) * 6151.0 + 2.0)
	if enemy.get("deathT", NAN) >= cfg.get("shipDurationSec", NAN):
		finish_target_destruction(enemy)


static func update_ground_destruction(target, dt):
	var cfg = C().get("targetDeath")
	target.deathT += dt
	var q = clamp_(float(target.get("deathT")) / cfg.get("groundDurationSec"), 0.0, 1.0)
	var model = target.get("variants")[target.get("type")]
	var building = target.get("type") == "bunker" or target.get("type") == "depot"
	model.position.y = -q * (3.2 if building else 1.25)
	model.rotation.z = target.get("deathLeanDir") * q * q * (0.1 if building else 0.18)
	if target.get("type") == "tank":
		model.rotation.x = q * 0.08
	update_target_breakaways(target, target.get("destructionRig").get("breakaways"))
	update_target_damage_fx(target, dt, q)
	if not target.get("deathSecondary") and target.get("deathT", NAN) >= cfg.get("secondaryBlastSec", NAN):
		target.deathSecondary = true
		spawn_explosion(target.get("group").position.x + target.get("deathLeanDir") * 6.0, 8.0, target.get("group").position.z - 3.0, 1.6 if building else 1.15, "ground", (target.get("index") + 1.0) * 7103.0 + 1.0)
	if not target.get("deathFinal") and target.get("deathT", NAN) >= cfg.get("finalBlastSec", NAN):
		target.deathFinal = true
		spawn_explosion(target.get("group").position.x, 5.0, target.get("group").position.z, 2.25 if building else 1.75, "ground", (target.get("index") + 1.0) * 7103.0 + 2.0)
	if target.get("deathT", NAN) >= cfg.get("groundDurationSec", NAN):
		finish_target_destruction(target)


static func animate_surface_ship(enemy, dt, target_x, target_z):
	var rig = enemy.get("shipRig")
	if not Kit.truthy(rig):
		return
	var world_aim = atan2(target_x - enemy.get("group").position.x, target_z - enemy.get("group").position.z)
	var local_aim = world_aim - enemy.get("group").rotation.y
	rig.mainTurret.rotation.y = local_aim
	rig.ciws.rotation.y = local_aim + sin(enemy.get("t") * 2.2) * 0.035
	rig.radar.rotation.y += dt * (2.15 if enemy.get("type") == "shipA" else 2.75)
	enemy.shipMuzzleT = maxf(0.0, Kit.or_(enemy.get("shipMuzzleT"), 0.0) - dt)
	var recoil = clamp_(enemy.get("shipMuzzleT") / 0.16, 0.0, 1.0)
	rig.gunMount.position.z = rig.get("recoilBaseZ") - recoil * (0.85 if enemy.get("type") == "shipA" else 0.65)
	for i in rig.get("muzzleFlashes").size():
		var flash = rig.get("muzzleFlashes")[i]
		flash.visible = recoil > 0.04 and i == enemy.get("shipMuzzleIndex")
		if flash.visible:
			var s = 0.65 + recoil * 1.15
			flash.scale = Vector3(s, s, 0.7 + recoil * 1.5)
	var wake_pulse = 0.92 + sin(enemy.get("t") * 5.2) * 0.12
	for i in rig.get("wakes").size():
		rig.wakes[i].scale = Vector3(0.9 + wake_pulse * 0.12, 1.0, wake_pulse + i * 0.035)


static func begin_aircraft_destruction(enemy):
	var cfg = C().get("aircraftDeath")
	enemy.active = false
	enemy.destroying = true
	enemy.deathT = 0.0
	enemy.deathSecondary = false
	enemy.deathFinal = false
	var spin_noise = death_noise(enemy, 0.0)
	enemy.deathSpin = (-1.0 if spin_noise < 0.5 else 1.0) * cfg.get("spinSpeed") * lerp_(0.78, 1.18, death_noise(enemy, 1.0))
	enemy.deathVX = sin(enemy.get("group").rotation.y) * cfg.get("driftSpeed") + (death_noise(enemy, 2.0) - 0.5) * cfg.get("driftSpeed") * 0.55
	enemy.deathVZ = cos(enemy.get("group").rotation.y) * cfg.get("driftSpeed") * 0.72
	enemy.deathVY = 2.0 + death_noise(enemy, 3.0) * 4.0
	var fx = enemy.get("damageFx")
	fx.group.visible = true
	for i in Kit.len_of(fx.get("sparks")):
		var spark = fx.get("sparks")[i]
		var a = float(i) / Kit.len_of(fx.get("sparks")) * PI * 2.0 + death_noise(enemy, 10.0 + i) * 0.4
		spark.position = Vector3(0.0, 0.0, 0.0)
		spark.rotation = Vector3(death_noise(enemy, 30.0 + i) * 3.0, death_noise(enemy, 50.0 + i) * 3.0, death_noise(enemy, 70.0 + i) * 3.0)
		var speed = lerp_(7.0, 18.0, death_noise(enemy, 90.0 + i))
		spark.user_data.vx = cos(a) * speed
		spark.user_data.vz = sin(a) * speed
		spark.user_data.vy = lerp_(5.0, 15.0, death_noise(enemy, 110.0 + i))
	spawn_explosion(enemy.get("group").position.x, enemy.get("group").position.y, enemy.get("group").position.z, 0.72, "aircraft")


static func update_aircraft_destruction(enemy, dt):
	var cfg = C().get("aircraftDeath")
	enemy.deathT += dt
	var q = clamp_(enemy.get("deathT") / maxf(0.01, cfg.get("durationSec")), 0.0, 1.0)
	enemy.deathVY -= cfg.get("fallAcceleration") * dt
	enemy.get("group").position.x += enemy.get("deathVX") * dt
	enemy.get("group").position.z += enemy.get("deathVZ") * dt
	enemy.get("group").position.y = maxf(3.0, enemy.get("group").position.y + enemy.get("deathVY") * dt)
	enemy.group.rotation.y += enemy.get("deathSpin") * dt * (0.38 + q * 0.62)
	enemy.group.rotation.z += enemy.get("deathSpin") * dt * 0.42
	var rig = enemy.get("variants")[enemy.get("type")].user_data.get("rig")
	var tear = clamp_((enemy.get("deathT") - cfg.get("secondaryBlastSec") * 0.55) / maxf(0.1, cfg.get("durationSec") - cfg.get("secondaryBlastSec") * 0.55), 0.0, 1.0)
	for i in rig.get("breakaways").size():
		var pose = rig.get("breakaways")[i]
		var side = 1.0 if fmod(i, 2.0) else -1.0
		pose.part.position.x = pose.x + side * tear * tear * (7.0 + i * 1.8)
		pose.part.position.y = pose.y + tear * (2.0 + i * 0.65)
		pose.part.position.z = pose.z - tear * (4.0 + i * 1.4)
		pose.part.rotation.x = pose.get("rx") + side * tear * 2.4
		pose.part.rotation.y = pose.get("ry") + side * tear * 1.7
		pose.part.rotation.z = pose.get("rz") + side * tear * 3.2
	rig.core.position.x = sin(enemy.get("deathT") * 24.0) * (0.15 + q * 0.7)
	var fx = enemy.get("damageFx")
	for i in Kit.len_of(fx.get("fires")):
		var fire2 = fx.get("fires")[i]
		var s = (1.5 + i * 0.55) * (0.82 + sin(enemy.get("deathT") * 24.0 + i) * 0.18) * (1.0 - q * 0.42)
		fire2.position.x = sin(enemy.get("deathT") * 13.0 + i * 2.1) * (1.2 + i * 0.7)
		fire2.position.y = 0.8 + i * 0.35
		fire2.scale = Vector3.ONE * maxf(0.12, s)
	for i in Kit.len_of(fx.get("smoke")):
		var smoke = fx.get("smoke")[i]
		var age = clamp_(q * 1.35 - i * 0.065, 0.0, 1.0)
		smoke.position.x = sin(enemy.get("deathT") * 4.5 + i) * (1.4 + i * 0.55)
		smoke.position.y = 1.2 + i * 0.5 + age * 5.0
		smoke.position.z = -5.0 - i * (3.5 + q * 2.2)
		smoke.scale = Vector3.ONE * (0.45 + age * (2.8 + i * 0.28))
	for spark in fx.get("sparks"):
		spark.position.x += spark.user_data.get("vx") * dt
		spark.position.z += spark.user_data.get("vz") * dt
		spark.position.y += spark.user_data.get("vy") * dt
		spark.user_data.vy -= 22.0 * dt
		spark.rotation.x += dt * 8.0
		spark.rotation.z += dt * 6.0
		spark.scale = Vector3.ONE * maxf(0.05, 1.0 - q * 1.4)
	if not enemy.get("deathSecondary") and enemy.get("deathT", NAN) >= cfg.get("secondaryBlastSec", NAN):
		enemy.deathSecondary = true
		spawn_explosion(enemy.get("group").position.x + lerp_(-9.0, 9.0, death_noise(enemy, 201.0)), enemy.get("group").position.y + lerp_(-2.0, 3.0, death_noise(enemy, 202.0)), enemy.get("group").position.z + lerp_(-7.0, 7.0, death_noise(enemy, 203.0)), 0.95, "aircraft", (enemy.get("index") + 1.0) * 4099.0 + 1.0)
	if not enemy.get("deathFinal") and enemy.get("deathT", NAN) >= cfg.get("finalBlastSec", NAN):
		enemy.deathFinal = true
		spawn_explosion(enemy.get("group").position.x, maxf(4.0, enemy.get("group").position.y), enemy.get("group").position.z, 1.65, "aircraft", (enemy.get("index") + 1.0) * 4099.0 + 2.0)
		for engine in rig.get("engines"):
			engine.exhaust.visible = false
	if enemy.get("deathT", NAN) >= cfg.get("durationSec", NAN):
		enemy.damageFx.group.visible = false
		for v in enemy.get("variants").values():
			v.visible = false
		reset_pool_item(enemy)


static func update_enemies(dt):
	var w = Stage10FlightWorld.stage10_flight_world()
	var fcfg: Dictionary = C()
	var enemies_cfg: Dictionary = fcfg["enemies"]
	var exit_mul: float = float(fcfg["waves"]["exitSpeedMul"])
	var plr_rad_hit: float = float(fcfg["playerRadius"]) * 0.6
	var dtf: float = float(dt)
	var fx0: float = Stage10FlightWorld.S10_FLIGHT_X
	var v_left: float = fx0 - _f_hw
	var v_right: float = fx0 + _f_hw
	var v_top: float = scroll_z - _f_hd
	var v_bottom: float = scroll_z + _f_hd
	var bottom: float = v_bottom + 110.0
	var top_gone: float = v_top - 460.0
	var side_gone: float = _f_hw + 300.0
	var px: float = Rig.camera.position.x
	var pz: float = Rig.camera.position.z
	var is_fight: bool = bool(fighting())
	var settle := 1.0 - exp(-7.5 * dtf)
	var inv_dt := 1.0 / maxf(dtf, 0.0001)
	var b_java_ocean: float = Stage10FlightWorld.S10_FLIGHT_START_Z - float(fcfg["biomes"]["javaEndSec"]) * float(fcfg["scrollSpeed"])
	var b_ocean_kal: float = Stage10FlightWorld.S10_FLIGHT_START_Z - float(fcfg["biomes"]["oceanEndSec"]) * float(fcfg["scrollSpeed"])
	for enemy in w["enemies"]:
		if enemy["destroying"]:
			if is_aircraft(enemy):
				update_aircraft_destruction(enemy, dt)
			else:
				update_surface_destruction(enemy, dt)
			continue
		if not enemy["active"]:
			continue
		var etype: String = enemy["type"]
		var cfg: Dictionary = enemies_cfg[etype]
		var et: float = float(enemy["t"]) + dtf
		enemy["t"] = et
		enemy["fireCd"] = float(enemy["fireCd"]) - dtf
		var hf: float = maxf(0.0, float(enemy["hitFlash"]) - dtf)
		enemy["hitFlash"] = hf
		var eg: Node3D = enemy["group"]
		var want_sc := 1.08 if hf > 0.0 else 1.0
		if eg.scale.x != want_sc:
			eg.scale = Vector3.ONE * want_sc
		var ship := etype.begins_with("ship")
		var pos := eg.position
		var old_x := pos.x
		var old_z := pos.z
		var erad: float = float(enemy["radius"])
		var spd: float = float(cfg["speed"])
		if ship:
			var sea_edge := b_java_ocean - erad * 0.72
			var next_z := old_z + spd * dtf
			var in_ocean := old_z <= b_java_ocean and old_z > b_ocean_kal
			pos.z = minf(next_z, sea_edge) if in_ocean else next_z
			pos.x = old_x + sin(et * 0.65) * dtf * 3.0
			pos.y = 1.2 + sin(et * 1.8) * 0.35
			eg.position = pos
			eg.rotation.y = sin(et * 0.45) * 0.05
		else:
			var path: String = enemy["path"]
			if path == "kamikaze":
				pos.x = old_x + float(enemy["ramX"]) * spd * dtf
				pos.z = old_z + float(enemy["ramZ"]) * spd * dtf
				eg.position = pos
			elif path == "approach":
				update_aircraft_approach(enemy, dt, cfg)
				pos = eg.position
			elif path == "hold":
				var wr: float = float(enemy["weaveRate"])
				var wa: float = float(enemy["weaveAmp"])
				pos.x = float(enemy["holdX"]) + sin(et * wr) * wa
				pos.z = scroll_z + float(enemy["holdZOffset"]) + sin(et * wr * 0.63) * wa * 0.45
				eg.position = pos
				var dl: float = float(enemy["dwellLeft"]) - dtf
				enemy["dwellLeft"] = dl
				if dl <= 0.0:
					begin_aircraft_exit(enemy)
			else:
				var espd := spd * exit_mul * dtf
				var hdg: float = float(enemy["heading"])
				pos.x = old_x + sin(hdg) * espd
				pos.z = old_z + cos(hdg) * espd
				eg.position = pos
			if path != "approach":
				var mx := pos.x - old_x
				var mz := pos.z - old_z
				var vx := mx * inv_dt
				var erot := eg.rotation
				var desired_yaw := erot.y
				if path == "hold":
					desired_yaw = atan2(vx, -spd * 0.9)
				elif mx * mx + mz * mz > 0.000001:
					desired_yaw = atan2(mx, mz)
				var nyaw: float = damp_angle(erot.y, desired_yaw, 6.2, dtf)
				enemy["heading"] = nyaw
				var desired_bank := sin(et * 5.0) * 0.12 if path == "kamikaze" else clampf(-vx * 0.0018, -0.4, 0.4)
				eg.rotation = Vector3(erot.x + (0.0 - erot.x) * settle, nyaw, erot.z + (desired_bank - erot.z) * settle)
				enemy["turnIntensity"] = 0.0
				pos.y = _f_alt
				eg.position = pos
			animate_enemy_aircraft(enemy, dtf)
		if ship:
			animate_surface_ship(enemy, dtf, px, pz)
		var erad2 := erad * 2.0
		var visible := pos.x > v_left - erad2 and pos.x < v_right + erad2 and pos.z > v_top - erad2 and pos.z < v_bottom + erad2
		if ship and visible:
			enemy["surfaceEntered"] = true
		if visible and is_fight and enemy["path"] != "turn" and enemy["armed"] != false and float(enemy["fireCd"]) <= 0.0:
			if etype == "airB" or etype == "shipB":
				var shot_x := pos.x
				var shot_y := pos.y + 1.2
				var shot_z := pos.z
				if ship and Kit.len_of(Kit.g(enemy.get("shipRig"), "gunMuzzles")):
					enemy.shipMuzzleIndex = fmod(enemy.get("shipMuzzleIndex") + 1.0, enemy.get("shipRig").get("gunMuzzles").size())
					_v = enemy.get("shipRig").get("gunMuzzles")[enemy.get("shipMuzzleIndex")].world_pos()
					shot_x = _v.x; shot_y = _v.y; shot_z = _v.z
				if spawn_enemy_round(shot_x, shot_z, shot_y, cfg.get("damage"), null, null, null, false, Sfx.sfx_bomber_cannon if ship else Sfx.sfx_fighter_shot, 0.46 if ship else 0.38):
					if ship:
						enemy.shipMuzzleT = 0.16
						var flash = enemy.get("shipRig").get("muzzleFlashes")[enemy.get("shipMuzzleIndex")]
						if flash:
							flash.visible = true
							flash.scale = Vector3.ONE * 1.4
					enemy.burstLeft -= 1.0
					if enemy.get("burstLeft", NAN) > 0.0:
						enemy.fireCd = Kit.or_(cfg.get("burstGapSec"), 0.22)
					else:
						enemy.burstLeft = Kit.or_(cfg.get("burstShots"), 1.0)
						enemy.fireCd = cfg.get("fireDelaySec")
			elif etype == "airA" or etype == "shipA":
				var launch_x := pos.x
				var launch_y := pos.y + (6.0 if ship else 0.0)
				var launch_z := pos.z
				if ship and Kit.len_of(Kit.g(enemy.get("shipRig"), "missileMuzzles")):
					enemy.shipMissileIndex = fmod(enemy.get("shipMissileIndex") + 1.0, enemy.get("shipRig").get("missileMuzzles").size())
					_v = enemy.get("shipRig").get("missileMuzzles")[enemy.get("shipMissileIndex")].world_pos()
					launch_x = _v.x; launch_y = _v.y; launch_z = _v.z
				if spawn_missile(launch_x, launch_z, launch_y, cfg, cfg.get("damage")):
					enemy.burstLeft -= 1.0
					if enemy.get("burstLeft", NAN) > 0.0:
						enemy.fireCd = cfg.get("burstGapSec")
					else:
						enemy.burstLeft = cfg.get("burstShots")
						enemy.fireCd = cfg.get("burstRestSec")
		if not ship:
			var rdx := pos.x - px
			var rdz := pos.z - pz
			var hit_lim := erad + plr_rad_hit
			if rdx * rdx + rdz * rdz < hit_lim * hit_lim:
				damage_player(cfg.get("damage"), "collision", pos.x, pos.z)
				counters.rams += 1.0
				kill_enemy(enemy, etype != "airC")
				continue
		if pos.z > bottom or absf(pos.x - fx0) > side_gone or pos.z < top_gone:
			reset_pool_item(enemy)
			for v in enemy["variants"].values():
				v.visible = false


static func update_ground_targets(dt):
	var w = Stage10FlightWorld.stage10_flight_world()
	var view = aircraft_flight_frame()
	var px = Rig.camera.position.x
	var pz = Rig.camera.position.z
	for g in w.get("groundTargets"):
		if g.get("destroying"):
			update_ground_destruction(g, dt)
			continue
		if not g.get("active"):
			continue
		var cfg = ec(g.get("type"))
		g.t += dt
		g.fireCd -= dt
		g.hitFlash = maxf(0.0, g.get("hitFlash") - dt)
		g.group.scale = Vector3.ONE * (1.06 if g.get("hitFlash", NAN) > 0.0 else 1.0)
		if g.get("speed"):
			g.get("group").position.x += g.get("drift") * g.get("speed") * dt
			if absf(g.get("group").position.x - view.get("cx")) > view.get("laneHalfWidth", NAN):
				g.drift *= -1.0
			g.group.rotation.y = PI * 0.5 if g.get("drift", NAN) > 0.0 else -PI * 0.5
		if Kit.truthy(g.get("rig")):
			var aim_world = atan2(px - g.get("group").position.x, pz - g.get("group").position.z)
			g.rig.traverse.rotation.y = aim_world - g.get("group").rotation.y
			var horizontal = maxf(1.0, Kit.hypot(px - g.get("group").position.x, pz - g.get("group").position.z))
			var target_elevation = -clamp_(atan2(C().get("altitude") - g.get("group").position.y, horizontal), 0.04, 0.62 if g.get("type") == "turret" else 0.34)
			var aim_k = 1.0 - exp(-dt * (7.0 if g.get("type") == "turret" else 4.5))
			g.rig.elevation.rotation.x = lerp_(g.get("rig").get("elevation").rotation.x, target_elevation, aim_k)
			if g.get("rig").get("radar"):
				g.rig.radar.rotation.y += dt * 2.8
			if g.get("rig").get("wheels").size():
				for wheel in g.get("rig").get("wheels"):
					wheel.rotation.x += dt * g.get("speed") * g.get("drift") * 0.22
			g.muzzleT = maxf(0.0, g.get("muzzleT") - dt)
			var recoil = clamp_(g.get("muzzleT") / 0.16, 0.0, 1.0)
			g.rig.elevation.position.z = g.get("rig").get("recoilBaseZ") - recoil * (1.1 if g.get("type") == "turret" else 1.7)
			for i in g.get("rig").get("muzzleFlashes").size():
				var flash = g.get("rig").get("muzzleFlashes")[i]
				var lit = recoil > 0.22 and i == g.get("muzzleIndex")
				flash.visible = Kit.truthy(lit)
				if lit:
					flash.scale = Vector3.ONE * (0.8 + recoil * 1.8)
		elif g.get("turret"):
			g.turret.rotation.y = atan2(px - g.get("group").position.x, pz - g.get("group").position.z) - g.get("group").rotation.y
		var visible = g.get("group").position.z > view.get("top") - 40.0 and g.get("group").position.z < view.get("bottom") + 40.0 and absf(g.get("group").position.x - view.get("cx")) < view.get("halfWidth") + 60.0
		if visible:
			g.surfaceEntered = true
		if visible and fighting() and cfg.get("fireDelaySec", NAN) > 0.0 and g.get("fireCd", NAN) <= 0.0:
			var shot_x = g.get("group").position.x
			var shot_y = 8.0
			var shot_z = g.get("group").position.z
			if Kit.len_of(Kit.g(g.get("rig"), "muzzles")):
				g.muzzleIndex = fmod(g.get("muzzleIndex") + 1.0, Kit.len_of(g.get("rig").get("muzzles"))) if Kit.len_of(g.get("rig").get("muzzles")) > 1.0 else 0.0
				g.get("group").update_matrix_world(true)
				_v = g.get("rig").get("muzzles")[g.get("muzzleIndex")].world_pos()
				shot_x = _v.x
				shot_y = _v.y
				shot_z = _v.z
			if spawn_enemy_round(shot_x, shot_z, shot_y, cfg.get("damage"), null, null, null, false, Sfx.sfx_bomber_cannon, 0.44):
				g.muzzleT = 0.16
				if Kit.truthy(g.get("rig")):
					var flash = g.get("rig").get("muzzleFlashes")[g.get("muzzleIndex")]
					if flash:
						flash.visible = true
						flash.scale = Vector3.ONE * 2.2
				g.burstLeft -= 1.0
				if g.get("burstLeft", NAN) > 0.0:
					g.fireCd = cfg.get("burstGapSec")
				else:
					g.burstLeft = cfg.get("burstShots")
					g.fireCd = cfg.get("fireDelaySec")
		if g.get("group").position.z > view.get("bottom") + 160.0:
			reset_pool_item(g)
			for v in g.get("variants").values():
				v.visible = false


static func boss_position():
	return {x = boss.x, z = scroll_z + boss.get("zOffset")}


static func sync_bomber_boss_hud():
	if not (phase == "bossIntro" or phase == "boss") or not boss.get("active") or boss.get("dying"):
		if _boss_hud_shown:
			_boss_hud_shown = false
			Dom.hide_boss_hud()
		return
	_boss_hud_shown = true
	Dom.set_boss_hud({
		name = "HEAVY SIEGE BOMBER", hp = boss.get("hp"), maxHp = boss.get("maxHp"),
		state = "ENRAGED" if boss.get("enraged") else "INBOUND" if phase == "bossIntro" else "ENGAGED",
	})


static func start_boss():
	var w = Stage10FlightWorld.stage10_flight_world()
	var cfg = C().get("boss")
	boss.active = true
	boss.dying = false
	boss.deathT = 0.0
	boss.enraged = false
	boss.maxHp = cfg.get("hp")
	boss.hp = boss.get("maxHp")
	boss.t = 0.0
	boss.entryT = 0.0
	boss.dir = 1.0
	boss.motionDir = -1.0
	boss.bankTarget = 0.0
	boss.bank = boss.get("bankTarget")
	boss.gunCd = cfg.get("gunDelaySec")
	boss.missileCd = cfg.get("missileDelaySec")
	boss.missileLeft = cfg.get("missileBurst")
	boss.hitFlash = 0.0
	boss.entryStartX = Stage10FlightWorld.S10_FLIGHT_X + cfg.get("sweepHalfWidth")
	boss.entryStartZ = player_screen_half_depth() + 220.0
	boss.x = boss.get("entryStartX")
	boss.zOffset = boss.get("entryStartZ")
	w.boss.visible = true
	w.boss.position = Vector3(boss.x, C().get("altitude") + 16.0, scroll_z + boss.get("zOffset"))
	w.boss.rotation = Vector3(0.0, PI, 0.0)
	Dom.show_stage_msg("WARNING — HEAVY BOMBER INBOUND", 4200.0)
	sync_bomber_boss_hud()


static func start_boss_death():
	Achv.record_boss_achievement("bomber")
	boss.dying = true
	boss.deathT = 0.0
	Dom.hide_boss_hud()
	var p = boss_position()
	spawn_explosion(p.x, C().get("altitude") + 16.0, p.z, 3.2, "boss")
	St.add_score(C().get("boss").get("money"))
	counters.destroyed.boss += 1.0
	St.stats.kills += 1.0


static func update_boss(dt):
	var w = Stage10FlightWorld.stage10_flight_world()
	var cfg = C().get("boss")
	if not boss.get("active"):
		return
	boss.t += dt
	boss.hitFlash = maxf(0.0, boss.get("hitFlash") - dt)
	var rig = w.get("boss").user_data.get("boss")
	for i in rig.get("engines").size():
		var engine = rig.get("engines")[i]
		engine.fan.rotation.z += dt * (24.0 + i * 1.4)
		var pulse = 0.88 + sin(boss.get("t") * 11.0 + i * 1.7) * 0.12
		engine.exhaust.scale = Vector3(pulse, 0.82 + pulse * 0.28, pulse)
	if boss.get("dying"):
		boss.deathT += dt
		w.boss.rotation.z += dt * 0.55
		w.boss.position.y = maxf(6.0, w.get("boss").position.y - dt * 9.0)
		boss.zOffset += dt * 10.0
		if fmod(boss.get("deathT"), 0.32) < dt:
			var p = boss_position()
			spawn_explosion(p.x + rand_range(-60.0, 60.0), C().get("altitude") + rand_range(-6.0, 14.0), p.z + rand_range(-40.0, 40.0), rand_range(1.1, 2.1), "boss")
		w.boss.position = Vector3(boss_position().x, w.get("boss").position.y, boss_position().z)
		if boss.get("deathT", NAN) >= cfg.get("deathSec", NAN):
			boss.active = false
			w.boss.visible = false
			phase = "victory"
			clear_t = 0.0
			victory_armed = false
			Dom.show_stage_msg("BOMBER DOWN — AIRSPACE CLEAR", 3400.0)
		return
	var speed_mul = cfg.get("enrageSpeedMul") if boss.get("enraged") else 1.0
	if phase == "bossIntro":
		var old_x = boss.x
		boss.entryT += dt
		var k = clamp_(boss.get("entryT") / maxf(0.01, cfg.get("entrySec")), 0.0, 1.0)
		var eased = k * k * (3.0 - 2.0 * k)
		boss.x = lerp_(boss.get("entryStartX"), Stage10FlightWorld.S10_FLIGHT_X, eased)
		boss.zOffset = lerp_(boss.get("entryStartZ"), cfg.get("holdOffset"), eased)
		boss.motionDir = Kit.or_(signf(boss.x - old_x), -1.0)
		if k >= 1.0:
			phase = "boss"
	else:
		boss.x += boss.get("dir") * cfg.get("sweepSpeed") * speed_mul * dt
		if boss.x > Stage10FlightWorld.S10_FLIGHT_X + cfg.get("sweepHalfWidth"):
			boss.x = Stage10FlightWorld.S10_FLIGHT_X + cfg.get("sweepHalfWidth")
			boss.dir = -1.0
		if boss.x < Stage10FlightWorld.S10_FLIGHT_X - cfg.get("sweepHalfWidth"):
			boss.x = Stage10FlightWorld.S10_FLIGHT_X - cfg.get("sweepHalfWidth")
			boss.dir = 1.0
		boss.motionDir = boss.get("dir")
		boss.zOffset = cfg.get("holdOffset") + sin(boss.get("t") * 0.7) * 18.0
	var p = boss_position()
	w.boss.position = Vector3(p.x, C().get("altitude") + 16.0 + sin(boss.get("t") * 1.5) * 1.6, p.z)
	boss.bankTarget = boss.get("motionDir") * cfg.get("bankDeg") * PI / 180.0
	var bank_k = 1.0 - exp(-dt * cfg.get("bankResponsePerSec"))
	boss.bank += (boss.get("bankTarget") - boss.get("bank")) * bank_k
	w.boss.rotation.z = boss.get("bank")
	for t in rig.get("turrets"):
		t.group.rotation.y = atan2(Rig.camera.position.x - p.x, Rig.camera.position.z - p.z) - w.get("boss").rotation.y
	if phase != "boss":
		return
	boss.gunCd -= dt
	boss.missileCd -= dt
	if boss.get("gunCd", NAN) <= 0.0:
		w.get("boss").update_matrix_world(true)
		var spread = cfg.get("gunSpread")
		for i in Kit.count(spread):
			var a = (i - (spread - 1.0) / 2.0) * 0.14
			var t = rig.get("turrets")[fmod(i, Kit.len_of(rig.get("turrets")))]
			_v = Vector3(0.0, 0.0, 0.0)
			_v = t.get("muzzle").world_pos()
			var tx = Rig.camera.position.x + sin(a) * 240.0
			spawn_enemy_round(_v.x, _v.z, C().get("altitude") + 6.0, cfg.get("damage"), tx, Rig.camera.position.z, 0.04, true, Sfx.sfx_bomber_cannon if i == 0.0 else "", 0.68)
		boss.gunCd = cfg.get("gunDelaySec") / (1.5 if boss.get("enraged") else 1.0)
		enemy_fire_gap = maxf(enemy_fire_gap, fire().get("minGapSec"))
	if boss.get("missileCd", NAN) <= 0.0:
		if spawn_missile(p.x + rand_range(-60.0, 60.0), p.z, C().get("altitude"), cfg, cfg.get("missileDamage")):
			boss.missileLeft -= 1.0
			if boss.get("missileLeft", NAN) > 0.0:
				boss.missileCd = 0.28
			else:
				boss.missileLeft = cfg.get("missileBurst")
				boss.missileCd = cfg.get("missileDelaySec")
	if Kit.hypot(p.x - Rig.camera.position.x, p.z - Rig.camera.position.z) < cfg.get("radius") * 0.55:
		damage_player(cfg.get("damage") * dt * 2.5, "collision", p.x, p.z)


static func sweep_targets(x0, z0, x1, z1, pad):
	var w = Stage10FlightWorld.stage10_flight_world()
	_hit.t = INF
	_hit.kind = null
	_hit.ref = null
	for e in w.get("enemies"):
		if not e.get("active"):
			continue
		var t = segment_circle_hit_t(x0, z0, x1, z1, e.get("group").position.x, e.get("group").position.z, e.get("radius") + pad)
		if t != null and t < _hit.get("t", NAN):
			_hit.t = t
			_hit.kind = "enemy"
			_hit.ref = e
	for g in w.get("groundTargets"):
		if not g.get("active"):
			continue
		var t = segment_circle_hit_t(x0, z0, x1, z1, g.get("group").position.x, g.get("group").position.z, g.get("radius") + pad)
		if t != null and t < _hit.get("t", NAN):
			_hit.t = t
			_hit.kind = "ground"
			_hit.ref = g
	for m in w.get("missiles"):
		if not m.get("active"):
			continue
		var t = segment_circle_hit_t(x0, z0, x1, z1, m.get("mesh").position.x, m.get("mesh").position.z, m.get("radius") + pad)
		if t != null and t < _hit.get("t", NAN):
			_hit.t = t
			_hit.kind = "missile"
			_hit.ref = m
	if boss.get("active") and not boss.get("dying"):
		var p = boss_position()
		var t = segment_circle_hit_t(x0, z0, x1, z1, p.x, p.z, C().get("boss").get("radius") + pad)
		if t != null and t < _hit.get("t", NAN):
			_hit.t = t
			_hit.kind = "boss"
			_hit.ref = null
	return _hit if _hit.get("kind") else null


static func apply_damage(hit, damage):
	if hit.get("kind") == "enemy":
		return damage_enemy(hit.get("ref"), damage)
	if hit.get("kind") == "ground":
		return damage_ground_target(hit.get("ref"), damage)
	if hit.get("kind") == "missile":
		return damage_missile(hit.get("ref"), damage)
	return damage_boss(damage)


static func damage_missile(m, damage):
	if not m.get("active"):
		return false
	m.hp -= damage
	St.stats.hits += 1.0
	if m.get("hp", NAN) > 0.0:
		return true
	spawn_explosion(m.get("mesh").position.x, C().get("altitude"), m.get("mesh").position.z, 0.7, "blast")
	reset_pool_item(m)
	counters.missilesShotDown += 1.0
	return true


static func area_damage(x, z, radius, damage, counter_key):
	var w = Stage10FlightWorld.stage10_flight_world()
	var margin = C().get("projectileCullMargin")
	for e in w.get("enemies"):
		if e.get("active") and Kit.hypot(x - e.get("group").position.x, z - e.get("group").position.z) <= radius and on_flight_screen(e.get("group").position.x, e.get("group").position.z, margin):
			damage_enemy(e, damage)
			if counter_key:
				counters[counter_key] += 1.0
	for g in w.get("groundTargets"):
		if g.get("active") and Kit.hypot(x - g.get("group").position.x, z - g.get("group").position.z) <= radius and on_flight_screen(g.get("group").position.x, g.get("group").position.z, margin):
			damage_ground_target(g, damage)
			if counter_key:
				counters[counter_key] += 1.0
	for m in w.get("missiles"):
		if m.get("active") and Kit.hypot(x - m.get("mesh").position.x, z - m.get("mesh").position.z) <= radius and on_flight_screen(m.get("mesh").position.x, m.get("mesh").position.z, margin):
			damage_missile(m, damage)
	if boss.get("active") and not boss.get("dying"):
		var p = boss_position()
		if Kit.hypot(x - p.x, z - p.z) <= radius + C().get("boss").get("radius"):
			damage_boss(damage)
			if counter_key:
				counters[counter_key] += 1.0


static func update_player_rounds(dt):
	var w = Stage10FlightWorld.stage10_flight_world()
	# Kumpulkan target aktif SEKALI per frame (bukan scan 110 slot pool untuk setiap peluru!).
	var t_x := PackedFloat32Array()
	var t_z := PackedFloat32Array()
	var t_r := PackedFloat32Array()
	var t_kind: Array[String] = []
	var t_ref: Array = []
	for e in w["enemies"]:
		if e["active"]:
			var ep: Vector3 = e["group"].position
			t_x.append(ep.x); t_z.append(ep.z); t_r.append(float(e["radius"]) + 2.0)
			t_kind.append("enemy"); t_ref.append(e)
	for g in w["groundTargets"]:
		if g["active"]:
			var gp: Vector3 = g["group"].position
			t_x.append(gp.x); t_z.append(gp.z); t_r.append(float(g["radius"]) + 2.0)
			t_kind.append("ground"); t_ref.append(g)
	for m in w["missiles"]:
		if m["active"]:
			var mp: Vector3 = m["mesh"].position
			t_x.append(mp.x); t_z.append(mp.z); t_r.append(float(m["radius"]) + 2.0)
			t_kind.append("missile"); t_ref.append(m)
	var boss_on: bool = bool(boss["active"]) and not bool(boss["dying"])
	var bx := 0.0; var bz := 0.0; var br := 0.0
	if boss_on:
		bx = float(boss["x"])
		bz = scroll_z + float(boss["zOffset"])
		br = float(C()["boss"]["radius"]) + 2.0
	var tn := t_x.size()
	var hw_m: float = _f_hw + _f_margin
	var hd_m: float = _f_hd + _f_margin
	var fx0: float = Stage10FlightWorld.S10_FLIGHT_X
	var dtf: float = float(dt)
	var p_mm: MultiMesh = w["playerRoundMM"].multimesh
	var p_vis := 0
	for b in w["playerRounds"]:
		if not b["active"]:
			continue
		var bm = b["mesh"]
		var pos: Vector3 = bm.position
		var x0 := pos.x
		var z0 := pos.z
		var x1: float = x0 + float(b["vx"]) * dtf
		var z1: float = z0 + float(b["vz"]) * dtf
		b["life"] = float(b["life"]) - dtf
		var min_x := minf(x0, x1); var max_x := maxf(x0, x1)
		var min_z := minf(z0, z1); var max_z := maxf(z0, z1)
		var best_t := INF
		var best_i := -2 # -2 = miss, -1 = boss, >=0 = target idx
		for i in tn:
			var r := t_r[i]
			var cx := t_x[i]
			if cx < min_x - r or cx > max_x + r:
				continue
			var cz := t_z[i]
			if cz < min_z - r or cz > max_z + r:
				continue
			if not t_ref[i]["active"]:
				continue
			var tt = segment_circle_hit_t(x0, z0, x1, z1, cx, cz, r)
			if tt != null and float(tt) < best_t:
				best_t = float(tt)
				best_i = i
		if boss_on and bx >= min_x - br and bx <= max_x + br and bz >= min_z - br and bz <= max_z + br:
			if boss["active"] and not boss["dying"]:
				var bt = segment_circle_hit_t(x0, z0, x1, z1, bx, bz, br)
				if bt != null and float(bt) < best_t:
					best_t = float(bt)
					best_i = -1
		if best_i >= -1:
			bm.position = Vector3(x0 + (x1 - x0) * best_t, pos.y, z0 + (z1 - z0) * best_t)
			var dmg = b["damage"]
			if best_i == -1:
				damage_boss(dmg)
			elif t_kind[best_i] == "enemy":
				damage_enemy(t_ref[best_i], dmg)
			elif t_kind[best_i] == "ground":
				damage_ground_target(t_ref[best_i], dmg)
			else:
				damage_missile(t_ref[best_i], dmg)
			counters.machineGunHits += 1.0
			reset_pool_item(b)
			continue
		var new_pos := Vector3(x1, pos.y, z1)
		bm.position = new_pos
		if float(b["life"]) <= 0.0:
			reset_pool_item(b)
			continue
		if absf(x1 - fx0) <= hw_m and absf(z1 - scroll_z) <= hd_m:
			b["entered"] = true
		elif b["entered"]:
			reset_pool_item(b)
			counters.projectilesCulled += 1.0
			continue
		p_mm.set_instance_transform(p_vis, Transform3D(Basis(Vector3.UP, bm.rotation.y), new_pos))
		p_vis += 1
	p_mm.visible_instance_count = p_vis


static func sync_player_rounds_mm(w) -> void:
	var p_mm: MultiMesh = w["playerRoundMM"].multimesh
	var p_vis := 0
	for b in w["playerRounds"]:
		if not b["active"]:
			continue
		var bm = b["mesh"]
		p_mm.set_instance_transform(p_vis, Transform3D(Basis(Vector3.UP, bm.rotation.y), bm.position))
		p_vis += 1
	p_mm.visible_instance_count = p_vis


static func update_enemy_projectiles(dt):
	var w = Stage10FlightWorld.stage10_flight_world()
	var px: float = Rig.camera.position.x
	var pz: float = Rig.camera.position.z
	var ph: Dictionary = w["playerHit"]
	var hs2: float = float(ph["halfSpan"]) + 2.0
	var hl2: float = float(ph["halfLength"]) + 2.0
	var inv_hs2 := 1.0 / hs2
	var inv_hl2 := 1.0 / hl2
	var hw_m: float = _f_hw + _f_margin
	var hd_m: float = _f_hd + _f_margin
	var fx0: float = Stage10FlightWorld.S10_FLIGHT_X
	var dtf: float = float(dt)
	var ec_mm: MultiMesh = w["enemyRoundCoreMM"].multimesh
	var eh_mm: MultiMesh = w["enemyRoundHaloMM"].multimesh
	var e_vis := 0
	for b in w["enemyRounds"]:
		if not b["active"]:
			continue
		var vx: float = float(b["vx"])
		var vz: float = float(b["vz"])
		var step_x := vx * dtf
		var step_z := vz * dtf
		var life: float = float(b["life"]) - dtf
		var rem: float = float(b["rangeLeft"]) - sqrt(step_x * step_x + step_z * step_z)
		b["life"] = life
		b["rangeLeft"] = rem
		var bm = b["mesh"]
		var pos: Vector3 = bm.position
		var nx := pos.x + step_x
		var nz := pos.z + step_z
		var new_pos := Vector3(nx, pos.y, nz)
		bm.position = new_pos
		var hrz: float = b["halo"].rotation.z + dtf * 4.0
		b["halo"].rotation.z = hrz
		var hdx := (nx - px) * inv_hs2
		var hdz := (nz - pz) * inv_hl2
		if hdx * hdx + hdz * hdz <= 1.0:
			damage_player(b["damage"], "bullet", nx - vx * 0.08, nz - vz * 0.08)
			reset_pool_item(b)
			continue
		if rem <= 0.0 or life <= 0.0:
			reset_pool_item(b)
			continue
		if absf(nx - fx0) <= hw_m and absf(nz - scroll_z) <= hd_m:
			b["entered"] = true
		elif b["entered"]:
			reset_pool_item(b)
			counters.projectilesCulled += 1.0
			continue
		ec_mm.set_instance_transform(e_vis, Transform3D(Basis.IDENTITY, new_pos))
		eh_mm.set_instance_transform(e_vis, Transform3D(Basis(Vector3.UP, -hrz), Vector3(nx, pos.y - 0.6, nz)))
		e_vis += 1
	ec_mm.visible_instance_count = e_vis
	eh_mm.visible_instance_count = e_vis
	var inv_hs3 := 1.0 / (float(ph["halfSpan"]) + 3.0)
	var inv_hl3 := 1.0 / (float(ph["halfLength"]) + 3.0)
	for m in w["missiles"]:
		if not m["active"]:
			continue
		var life: float = float(m["life"]) - dtf
		var hl: float = float(m["homeLeft"]) - dtf
		m["life"] = life
		m["homeLeft"] = hl
		var mm: Node3D = m["mesh"]
		var pos := mm.position
		var ang: float = float(m["angle"])
		if hl > 0.0:
			var desired := atan2(px - pos.x, pz - pos.z)
			var delta := wrapf(desired - ang, -PI, PI)
			var turn: float = float(m["turn"]) * dtf
			ang += clampf(delta, -turn, turn)
			m["angle"] = ang
		var spd: float = float(m["speed"]) * dtf
		var sx := sin(ang)
		var cz := cos(ang)
		var nx := pos.x + sx * spd
		var nz := pos.z + cz * spd
		mm.position = Vector3(nx, pos.y, nz)
		mm.rotation.y = ang
		var mdx := (nx - px) * inv_hs3
		var mdz := (nz - pz) * inv_hl3
		if mdx * mdx + mdz * mdz <= 1.0:
			damage_player(m["damage"], "missile", nx - sx * 18.0, nz - cz * 18.0)
			spawn_explosion(nx, _f_alt, nz, 0.8, "blast")
			reset_pool_item(m)
			continue
		if life <= 0.0:
			reset_pool_item(m)
			continue
		if absf(nx - fx0) <= hw_m and absf(nz - scroll_z) <= hd_m:
			m["entered"] = true
		elif m["entered"]:
			reset_pool_item(m)
			counters.projectilesCulled += 1.0


static func grant_bomb():
	bombs = minf(C().get("bomb").get("max"), bombs + 1.0)
	Dom.show_stage_msg("BOMB %s" % [Kit.s(bombs)], 1500.0)


static func update_drops(dt):
	var w = Stage10FlightWorld.stage10_flight_world()
	for d in w.get("drops"):
		if not d.get("active"):
			continue
		d.age += dt
		if d.get("collecting"):
			d.collectT += dt
			var k = minf(1.0, d.get("collectT") / 0.32)
			d.group.position.x = lerp_(d.get("collectX"), Rig.camera.position.x, k)
			d.group.position.z = lerp_(d.get("collectZ"), Rig.camera.position.z, k)
			d.group.position.y = lerp_(d.get("collectY"), C().get("altitude") + 8.0, k) + sin(k * PI) * 18.0
			d.group.scale = Vector3.ONE * (1.0 - k * 0.85)
			if k >= 1.0:
				reset_pool_item(d)
			continue
		d.group.rotation.y += dt * 2.8
		d.group.position.y = d.get("baseY") + sin(d.get("age") * 5.0) * 3.0
		var dist = Kit.hypot(d.get("group").position.x - Rig.camera.position.x, d.get("group").position.z - Rig.camera.position.z)
		if dist <= C().get("dropPickupRadius", NAN):
			d.collecting = true
			d.collectT = 0.0
			d.collectX = d.get("group").position.x
			d.collectY = d.get("group").position.y
			d.collectZ = d.get("group").position.z
			if d.get("type") == "money":
				St.add_score(d.get("value"))
				Sfx.play_sfx(Sfx.sfx_pickup, 0.7)
			elif d.get("type") == "health":
				flight_hp = minf(C().get("playerHp"), flight_hp + d.get("value"))
				St.player.hp = flight_hp
				Sfx.play_sfx(Sfx.sfx_heal, 0.75)
			else:
				grant_bomb()
				Sfx.play_sfx(Sfx.sfx_pickup, 0.85)
			counters.pickups += 1.0
			Hud.update_ui()
		elif d.get("group").position.z > scroll_z + C().get("arenaBottomOffset") + 130.0 or d.get("age", NAN) > 20.0:
			reset_pool_item(d)


static func launch_round(slot, origin_x, origin_z, angle, speed, life, damage):
	slot.active = true
	slot.mesh.visible = true
	slot.entered = on_flight_screen(origin_x, origin_z)
	slot.mesh.position = Vector3(origin_x, C().get("altitude"), origin_z)
	slot.vx = sin(angle) * speed
	slot.vz = -cos(angle) * speed
	slot.life = projectile_life_to_edge(origin_z, slot.get("vz"), life)
	slot.damage = damage
	slot.mesh.rotation.y = atan2(slot.get("vx"), slot.get("vz"))


static func fire_volley():
	var w = Stage10FlightWorld.stage10_flight_world()
	var data = w.get("playerAircraft").user_data.get("transport")
	var guns = data.get("weapons").get("wingMachineGuns")
	w.get("playerAircraft").update_matrix_world(true)
	var spread = C().get("spreadAngleDeg") * PI / 180.0
	var each = round_damage()
	var fired = 0.0
	for pair in Kit.count(C().get("machineGunPairs")):
		for side in [-1.0, 1.0]:
			var gun = Kit.or_(Kit.find(guns, func(g): return g.get("side") == side and g.get("station") == pair + 1.0), Kit.at(guns, 0.0))
			var slot = Kit.find(w.get("playerRounds"), func(b): return not b.get("active"))
			if not slot:
				break
			_v = gun.get("muzzle").world_pos()
			launch_round(slot, _v.x, _v.z, 0.0, C().get("machineGunSpeed"), C().get("machineGunLifeSec"), each)
			fired += 1.0
	for a in range(1, Kit.count(C().get("machineGunAngledPairs"), true)):
		for side in [-1.0, 1.0]:
			var gun = Kit.or_(Kit.find(guns, func(g): return g.get("side") == side and g.get("station") == 2.0), Kit.at(guns, 0.0))
			var slot = Kit.find(w.get("playerRounds"), func(b): return not b.get("active"))
			if not slot:
				break
			_v = gun.get("muzzle").world_pos()
			launch_round(slot, _v.x, _v.z, side * spread * a, C().get("machineGunSpeed"), C().get("machineGunLifeSec"), each)
			fired += 1.0
	if fired:
		sync_player_rounds_mm(w)
		mg_cooldown = machine_delay()
		counters.playerVolleys += 1.0
		St.stats.shots += 1.0
		if mg_sfx_cooldown <= 0.0:
			Sfx.play_sfx(Sfx.sfx_aircraft_mg, 0.52)
			mg_sfx_cooldown = maxf(MG_SFX_MIN_GAP, machine_delay())
			counters.mgSfx += 1.0
		return true
	return false


static func use_bomb():
	if not fighting() or bombs <= 0.0 or bomb_cooldown > 0.0:
		return false
	var w = Stage10FlightWorld.stage10_flight_world()
	var cfg = C().get("bomb")
	bombs -= 1.0
	bomb_cooldown = cfg.get("cooldownSec")
	counters.bombsUsed += 1.0
	var x = Rig.camera.position.x
	var z = Rig.camera.position.z
	area_damage(x, z, cfg.get("radius"), cfg.get("damage"), "bombKills")
	if cfg.get("clearsEnemyFire"):
		for b in w.get("enemyRounds"):
			if b.get("active"):
				reset_pool_item(b)
		w["enemyRoundCoreMM"].multimesh.visible_instance_count = 0
		w["enemyRoundHaloMM"].multimesh.visible_instance_count = 0
		for m in w.get("missiles"):
			if m.get("active"):
				reset_pool_item(m)
	var flash = w.get("bombFlash")
	flash.active = true
	flash.t = 0.0
	flash.group.visible = true
	flash.group.position = Vector3(x, C().get("altitude") + 30.0, z)
	for i in 4:
		spawn_explosion(x + rand_range(-180.0, 180.0), C().get("altitude"), z + rand_range(-220.0, 60.0), rand_range(1.4, 2.3), "blast")
	Sfx.play_sfx(Sfx.sfx_air_bomb, 0.95)
	Hud.update_ui()
	return true


static func update_bomb_flash(dt):
	var w = Stage10FlightWorld.stage10_flight_world()
	var flash = w.get("bombFlash")
	if not flash.get("active"):
		return
	flash.t += dt
	var q = clamp_(flash.get("t") / maxf(0.01, C().get("bomb").get("flashSec")), 0.0, 1.0)
	flash.group.position.x = Rig.camera.position.x
	flash.group.position.z = Rig.camera.position.z
	flash.sheet.material.opacity = (1.0 - q) * 0.55
	flash.ring.material.opacity = (1.0 - q) * 0.8
	flash.ring.scale = Vector3.ONE * (40.0 + q * C().get("bomb").get("radius"))
	if q >= 1.0:
		flash.active = false
		flash.group.visible = false


static func update_spawning(dt):
	if phase != "combat":
		return
	var cfg = C().get("waves")
	var progress = clamp_(float(elapsed) / C().get("durationSec"), 0.0, 1.0)
	wave_t -= dt
	if wave_t <= 0.0 and active_count(Stage10FlightWorld.stage10_flight_world().get("enemies")) < C().get("maxEnemies", NAN):
		var wave = spawn_wave()
		wave_t = lerp_(cfg.get("intervalStartSec"), cfg.get("intervalMinSec"), progress) if wave != null else 0.6
	ground_t -= dt
	if ground_t <= 0.0:
		var g = C().get("ground")
		spawn_scheduled_surface()
		ground_t = lerp_(g.get("intervalStartSec"), g.get("intervalMinSec"), progress)


static func update_mission_phase(dt):
	if phase == "combat" and elapsed >= C().get("durationSec", NAN):
		phase = "bossIntro"
		start_boss()
		return
	if phase != "victory":
		return
	if not victory_armed:
		victory_armed = true
		Dom.show_stage_msg("MISSION COMPLETE — RETURNING TO ROUTE", 3000.0)
		return
	clear_t += dt
	if clear_t >= C().get("clearDelaySec", NAN) and not transition_committed:
		transition_committed = true
		phase = "complete"
		Transition.begin_stage_transition(SceneMan.stage_scene_for(11.0))


static func update_aircraft_animation(dt):
	var w = Stage10FlightWorld.stage10_flight_world()
	var plane = w.get("playerAircraft")
	var data = plane.user_data.get("transport")
	update_player_impact(dt)
	data.fanAngle += dt * 42.0
	var impact_pulse = sin(player_impact.get("t") * (34.0 if player_impact.get("kind") == "bullet" else 21.0)) if player_impact.get("active") else 0.0
	for engine in data.get("engines"):
		engine.fan.rotation.z = data.get("fanAngle")
		engine.exhaust.material.opacity = 0.31 + absf(impact_pulse) * 0.28 if player_impact.get("kind") == "missile" or player_impact.get("kind") == "collision" else 0.48
		engine.exhaust.material.emissiveIntensity = 0.78
		var sputter = 0.72 + absf(impact_pulse) * 0.48 if player_impact.get("active") and player_impact.get("kind") != "bullet" else 1.0
		engine.exhaust.scale = Vector3(1.0, 1.0, sputter)
	var k = 1.0 - exp(-7.0 * dt)
	data.flightRig.rotation.x = lerp_(data.get("flightRig").rotation.x, move_vx * 0.003 + player_impact.get("roll"), k)
	data.flightRig.rotation.z = lerp_(data.get("flightRig").rotation.z, move_vz * 0.0015 + player_impact.get("pitch"), k)
	plane.position.x = Rig.camera.position.x + player_impact.get("offsetX")
	plane.position.z = Rig.camera.position.z + player_impact.get("offsetZ")
	plane.position.y = C().get("altitude") + sin(elapsed * 4.2) * 0.7 + player_impact.get("offsetY")
	plane.rotation.x = 0.0
	plane.rotation.y = PI * 0.5 + player_impact.get("yaw")
	plane.rotation.z = player_impact.get("roll") * 0.18 if player_impact.get("kind") == "collision" else 0.0
	plane.visible = phase != "playerDestroyed" or player_destroyed_t < 1.65


static func update_flight(dt):
	_sync_frame_cache()
	scroll_z -= C().get("scrollSpeed") * dt
	enemy_fire_gap = maxf(0.0, enemy_fire_gap - dt)
	if phase == "combat":
		elapsed = minf(C().get("durationSec"), elapsed + dt)
	var next_biome = desired_biome()
	if next_biome != biome:
		set_biome(next_biome, true)
	update_terrain(dt)
	reconcile_pending_surface_targets()
	update_spawning(dt)
	update_enemies(dt)
	update_ground_targets(dt)
	update_boss(dt)
	update_player_rounds(dt)
	update_enemy_projectiles(dt)
	update_drops(dt)
	update_explosions(dt)
	update_bomb_flash(dt)
	peak_enemy_rounds = maxf(peak_enemy_rounds, active_count(Stage10FlightWorld.stage10_flight_world().get("enemyRounds")))
	peak_missiles = maxf(peak_missiles, active_count(Stage10FlightWorld.stage10_flight_world().get("missiles")))
	if phase == "playerDestroyed":
		Sfx.stop_ambient_loop("s10_air")
		update_player_destruction(dt)
	else:
		Sfx.set_ambient_loop("s10_air", Sfx.sfx_aircraft_engine, 0.28)
		update_aircraft_animation(dt)
	update_mission_phase(dt)
	sync_bomber_boss_hud()


func id():
	return "campaign-10"


func lights_key():
	return Stage10FlightWorld.STAGE10_FLIGHT_KEY


func hud_profile():
	return "aircraft"


func tutorial_profile():
	return "stage10"


func cam_offset():
	return CAM_OFFSET


func camera_up():
	return CAMERA_UP


func exact_top_down():
	return true


func enter(_a0 = null):
	SaveGame.save_campaign_stage(10.0)
	Stage10FlightWorld.ensure_stage10_flight_world(Rig.scene)
	WorldReg.set_active_campaign_world_roots(Stage10FlightWorld.STAGE10_FLIGHT_KEY)
	Lighting.set_active_stage_lights(Stage10FlightWorld.STAGE10_FLIGHT_KEY)
	Lighting.apply_light_preset(Rig.scene, "flight")
	Cityscape.enter_city_env({background = 0x7599a8, fogColor = 0x6f91a0, fogNear = 650.0, fogFar = 2600.0})
	saved_player = {hp = St.player.get("hp"), maxHp = St.player.get("maxHp")}
	Avatar.avatar_group.visible = false
	Inp.set_aim_cursor_override(false)
	St.set_cinematic_active(false)
	_boss_hud_shown = false
	_hud_hp = -1.0
	_hud_score = -1.0
	_hud_bombs = -1.0
	_hud_phase = ""
	_sync_frame_cache()
	reset_flight()
	var s10_hint := "STAGE 10 — AIR STRIKE | DRAG LEFT TO FLY | GUNS AUTO-FIRE | TAP BOMB" if SceneRouter.is_touch_active() else "STAGE 10 — AIR STRIKE | WASD FLY | GUNS FIRE AUTOMATICALLY | SPACE/RMB DROP BOMB"
	Dom.show_stage_msg(s10_hint, 6500.0)
	Hud.update_ui()


func exit():
	Sfx.stop_ambient_loop("s10_air")
	St.set_cinematic_active(false)
	Inp.set_aim_cursor_override(null)
	Avatar.avatar_group.visible = true
	Dom.hide_stage_radio_dialogue()
	Dom.hide_boss_hud()
	if saved_player != null:
		St.player.maxHp = saved_player.get("maxHp")
		St.player.hp = maxf(1.0, minf(saved_player.get("maxHp"), saved_player.get("hp")))
	saved_player = null
	var w = Stage10FlightWorld.stage10_flight_world()
	w.playerAircraft.visible = false
	w.boss.visible = false


func restart_scene():
	return SceneMan.stage_scene_for(1.0)


func cheat_skip_to_stage(n = null):
	return Transition.campaign_jump_to_stage(n)


func award_kill(_a0 = null):
	return 0.0


func update_mode(dt = null, _a1 = null):
	update_flight(dt)
	if _hud_hp != flight_hp or _hud_score != St.score or _hud_bombs != bombs or _hud_phase != phase:
		_hud_hp = flight_hp
		_hud_score = St.score
		_hud_bombs = bombs
		_hud_phase = phase
		Hud.update_ui()


func update_player_control(dt = null, _a1 = null):
	if not fighting():
		move_vz = 0.0
		move_vx = move_vz
		return true
	var dx = (1.0 if St.keys.get("d") else 0.0) - (1.0 if St.keys.get("a") else 0.0)
	var dz = (1.0 if St.keys.get("s") else 0.0) - (1.0 if Kit.g(St.keys, "w") else 0.0)
	var len_ = Kit.or_(Kit.hypot(dx, dz), 1.0)
	move_vx = dx / len_ * C().get("playerSpeed")
	move_vz = dz / len_ * C().get("playerSpeed")
	var horizontal = horizontal_flight_bounds()
	Rig.camera.position.x = clamp_(Rig.camera.position.x + move_vx * dt, horizontal.get("x0"), horizontal.get("x1"))
	Rig.camera.position.z = clamp_(Rig.camera.position.z + move_vz * dt, scroll_z + C().get("arenaTopOffset"), scroll_z + C().get("arenaBottomOffset"))
	Rig.camera.position.y = C().get("altitude")
	var plane = Stage10FlightWorld.stage10_flight_world().get("playerAircraft")
	plane.position.x = Rig.camera.position.x
	plane.position.z = Rig.camera.position.z
	return true


func update_player_combat(dt = null, _a1 = null):
	mg_cooldown = maxf(0.0, mg_cooldown - dt)
	mg_sfx_cooldown = maxf(0.0, mg_sfx_cooldown - dt)
	bomb_cooldown = maxf(0.0, bomb_cooldown - dt)
	if not fighting():
		return true
	if (C().get("autoFire") or mg_mouse or mg_key) and mg_cooldown <= 0.0:
		fire_volley()
	if bomb_mouse or bomb_key:
		use_bomb()
		bomb_key = false
		bomb_mouse = bomb_key
	return true


func pointer_input(button = null, pressed = null):
	if button == 0.0:
		mg_mouse = pressed
		return true
	if button == 2.0:
		if pressed:
			bomb_mouse = true
		return true
	return false


func key_input(key = null, pressed = null, code = null):
	if key == "enter":
		mg_key = pressed
		return true
	if code == "Space" or key == " ":
		if pressed:
			bomb_key = true
		return true
	if key == "1" or key == "2" or key == "3" or key == "q" or key == "4":
		return true
	return false


func release_scene_inputs():
	bomb_key = false
	bomb_mouse = bomb_key
	mg_key = bomb_mouse
	mg_mouse = mg_key


func allows_player_action(action = null):
	return not action in ["moveTarget", "dodge", "melee"]


func camera_anchor():
	return {x = Stage10FlightWorld.S10_FLIGHT_X, y = 0.0, z = scroll_z}


func player_collide(_a0 = null, _a1 = null, _a2 = null, _a3 = null):
	pass


func ground_height(_a0 = null, _a1 = null, _a2 = null):
	return 0.0


func bullet_blocked(_a0 = null):
	return false


func blast_blocked(_a0 = null, _a1 = null, _a2 = null, _a3 = null, _a4 = null):
	return false


func grenade_collide(_a0 = null, _a1 = null, _a2 = null):
	pass


func robot_ai(_a0 = null, _a1 = null, _a2 = null):
	return {skip = true}


func clamp_robot(_a0 = null, _a1 = null, _a2 = null):
	pass


func clamp_drop_pos(x = null, z = null):
	return [x, z, C().get("altitude")]


func aircraft_ordnance_status():
	return {bombs = bombs, maxBombs = C().get("bomb").get("max"), hint = "SPACE / RMB"}


func hud_status():
	if phase == "playerDestroyed":
		return "Aircraft destroyed"
	if phase == "bossIntro" or phase == "boss":
		return "Intercept the heavy bomber"
	if phase == "victory" or phase == "complete":
		return "Return to route"
	return "Fight through hostile airspace"


func radar_landmarks(_a0 = null):
	pass
