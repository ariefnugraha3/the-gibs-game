extends RefCounted

# port dari src/core/state.js

const Achv = preload("res://src/game/engine/achv.gd")
const Cfg = preload("res://src/game/engine/cfg.gd")
const Geo = preload("res://src/game/engine/geo.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Msh = preload("res://src/game/engine/msh.gd")
const Mtl = preload("res://src/game/engine/mtl.gd")
const SaveGame = preload("res://src/game/engine/save_game.gd")

static var is_paused = null
static var is_game_over = null
static var score = null
static var mode = null
static var difficulty = null
static var high_score = null
static var god_mode = null
static var cinematic_active = null
static var dodge_invuln = null
static var stats = null
static var stage_stats = null
static var player = null
static var keys = null
static var mouse = null
static var bullets = null
static var enemy_bullets = null
static var robots = null
static var grenades = null
static var explosions = null
static var drops = null
static var GEO = null
static var MAT = null
static var EB_BOLT = null
static var _dir = null
static var _tip = null
static var _v3 = null
static var _s_right = null
static var _s_up = null


static func _boot():
	is_paused = true
	is_game_over = false
	score = 0.0
	mode = null
	difficulty = "normal"
	high_score = SaveGame.load_high_score("normal")
	god_mode = false
	cinematic_active = false
	dodge_invuln = false
	stats = {kills = 0.0, shots = 0.0, hits = 0.0}
	stage_stats = {stageId = null, active = false, elapsedSec = 0.0, lootBoxesDestroyed = 0.0}
	player = {
		hp = 10.0, grenades = 3.0, medkits = 0.0, maxHp = 100.0, hpLvl = 1.0, ammoLvl = 1.0, armorLvl = 0.0,
		armor = 0.0, armorMax = 0.0, rifle = {ammo = 500.0}, pistol = {ammo = 150.0},
		shotgun = {ammo = 300.0}, launcher = {ammo = 50.0}, weapons = ["pistol"],
		owned = {pistol = true, rifle = true, shotgun = true, launcher = true},
		unlockedWeapons = {rifle = false, pistol = true, shotgun = false, launcher = false},
		weaponLvl = {rifle = 0.0, pistol = 0.0, shotgun = 0.0, launcher = 0.0}, hasRadar = false,
		isReloading = false, lastShot = 0.0, reloadTimer = 0.0, speed = 1.5, radius = 5.0, vy = 0.0,
		onGround = true, dmgMul = 1.0, reloadMul = 1.0, upDmg = 0.0, upReload = 0.0, reloadDurMs = 3000.0,
	}
	keys = {w = false, a = false, s = false, d = false}
	mouse = {isDown = false}
	bullets = []
	enemy_bullets = []
	robots = []
	grenades = []
	explosions = []
	drops = []
	GEO = {
		bullet = Geo.sphere(0.8, 6.0, 6.0), grenade = Geo.sphere(1.5, 8.0, 8.0),
		explosion = Geo.sphere(1.0, 16.0, 16.0), dropNade = Geo.sphere(1.0, 8.0, 8.0),
		ring = Geo.ring(0.75, 1.0, 32.0),
	}
	MAT = {
		bullet = Mtl.basic({color = 0xffe27a, toneMapped = false}),
		enemyBullet = Mtl.basic({color = 0x55b8ff, toneMapped = false}),
		grenade = Mtl.lambert({color = 0x2ecc71, emissive = 0x0a3d1e}),
		dropNade = Mtl.lambert({color = 0x2ecc71, emissive = 0x0e4d24}),
	}
	EB_BOLT = {"w": 1.05, "len": 1.05, "tracerW": 1.15, "tracerLen": 7.0}
	_dir = Vector3()
	_tip = Vector3()
	_v3 = Vector3()
	_s_right = Vector3()
	_s_up = Vector3()


static func set_paused(v):
	is_paused = v


static func set_game_over(v):
	is_game_over = v


static func set_score(v):
	score = v


static func add_score(n):
	score += n


static func set_mode(m):
	mode = m


static func set_god_mode(v):
	god_mode = v
	if v:
		Achv.invalidate_achievement_run()


static func set_cinematic_active(v):
	cinematic_active = v


static func set_dodge_invuln(v):
	dodge_invuln = v


static func set_high_score(v):
	high_score = v
	SaveGame.store_high_score(difficulty, v)


static func set_difficulty(name_):
	difficulty = name_
	high_score = SaveGame.load_high_score(name_)


static func reset_stats():
	stats.kills = 0.0
	stats.shots = 0.0
	stats.hits = 0.0


static func begin_stage_stats(stage_id):
	stage_stats.stageId = Kit.or_(stage_id, null)
	stage_stats.active = not (not stage_id)
	stage_stats.elapsedSec = 0.0
	stage_stats.lootBoxesDestroyed = 0.0


static func reset_stage_stats():
	begin_stage_stats(null)


static func update_stage_stats(dt_real):
	if stage_stats.get("active") and Kit.finite(dt_real) and dt_real > 0.0:
		stage_stats.elapsedSec += dt_real


static func record_loot_box_destroyed():
	if stage_stats.get("active"):
		stage_stats.lootBoxesDestroyed += 1.0
	Achv.record_achievement_loot_box()


static func stage_stats_debug():
	return Kit.merge([stage_stats])


static func sync_owned_from_weapons():
	player.owned = {rifle = false, pistol = false, shotgun = false, launcher = false}
	if player.get("unlockedWeapons") == null:
		player.unlockedWeapons = {rifle = false, pistol = false, shotgun = false, launcher = false}
	for w in player.get("weapons"):
		player.owned[w] = true
		player.unlockedWeapons[w] = true


static func has_unlocked_weapon(w):
	return not (not (player.get("unlockedWeapons") != null and Kit.at(player.get("unlockedWeapons"), w)))


static func unlock_weapon(w):
	if player.get("unlockedWeapons") == null:
		player.unlockedWeapons = {rifle = false, pistol = false, shotgun = false, launcher = false}
	player.unlockedWeapons[w] = true


static func max_ammo_for(w):
	if Kit.or_(player.get("ammoLvl"), 1.0) >= 2.0:
		var up = Kit.or_(Cfg.data.weapons.get("ammoUpgrades"), [])
		var t = Kit.at(up, minf(player.get("ammoLvl") - 2.0, maxf(0.0, up.size() - 1.0)))
		if t and Kit.at(t, w) != null:
			return t[w]
	return Cfg.data.weapons[w].get("maxAmmo")


static func upgrade_tier(level):
	var n = Kit.to_num(level)
	if not Kit.is_integer(n) or n < 1.0:
		return null
	return Kit.or_(Kit.at(Kit.or_((Cfg.data.shop.get("upgradeTiers") if Cfg.data.get("shop") else null), []), n - 1.0), null)


static func configure_player():
	player.maxHp = Cfg.data.player.maxHp
	player.hp = player.get("maxHp")
	player.hpLvl = 1.0
	player.ammoLvl = 1.0
	player.armorLvl = 0.0
	player.armor = 0.0
	player.armorMax = 0.0
	player.speed = Cfg.data.player.speed
	player.radius = Cfg.data.player.radius
	player.medkits = 0.0
	for w in ["rifle", "pistol", "shotgun", "launcher"]:
		player[w].ammo = max_ammo_for(w)
	player.weapons = ["pistol"]
	player.unlockedWeapons = {rifle = false, pistol = true, shotgun = false, launcher = false}
	sync_owned_from_weapons()
	player.hasRadar = false
	player.dmgMul = 1.0
	player.reloadMul = 1.0
	player.upDmg = 0.0
	player.upReload = 0.0
	player.weaponLvl = {rifle = 0.0, pistol = 0.0, shotgun = 0.0, launcher = 0.0}


static func make_enemy_bullet_mesh(dir_x = 0.0, dir_z = 1.0, len_ = EB_BOLT.get("len"), w = EB_BOLT.w):
	if dir_x == null:
		dir_x = 0.0
	if dir_z == null:
		dir_z = 1.0
	if w == null:
		w = EB_BOLT.w
	var m = Msh.new(GEO.get("bullet"), MAT.get("enemyBullet"))
	m.scale = Vector3(w, w, len_)
	m.rotation.y = atan2(dir_x, dir_z)
	return m


static func clear_array(arr, scene):
	for o in arr:
		if Kit.truthy(o.get("light")):
			o.light.intensity = 0.0
		scene.remove(o.get("mesh"))
	arr.clear()
