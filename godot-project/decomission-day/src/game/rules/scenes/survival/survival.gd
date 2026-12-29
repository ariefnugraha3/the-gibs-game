class_name GameSurvival
extends "res://src/game/engine/scene_hooks.gd"

# port dari src/scenes/survival/index.js

const Avatar = preload("res://src/game/rules/entities/avatar.gd")
const Cfg = preload("res://src/game/engine/cfg.gd")
const DeathCine = preload("res://src/game/rules/core/death_cine.gd")
const Dom = preload("res://src/game/engine/dom.gd")
const Fx = preload("res://src/game/engine/fx.gd")
const Game = preload("res://src/game/rules/core/game.gd")
const Grenades = preload("res://src/game/rules/entities/grenades.gd")
const Hud = preload("res://src/game/engine/hud.gd")
const Inp = preload("res://src/game/engine/inp.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Lighting = preload("res://src/game/engine/lighting.gd")
const Mth = preload("res://src/game/rules/core/mth.gd")
const Nav = preload("res://src/game/engine/nav.gd")
const Rig = preload("res://src/game/engine/rig.gd")
const Robots = preload("res://src/game/rules/entities/robots.gd")
const Shop = preload("res://src/game/rules/scenes/survival/shop.gd")
const St = preload("res://src/game/rules/core/st.gd")
const SurvivalWorld = preload("res://src/game/rules/scenes/survival/survival_world.gd")
const TimeScale = preload("res://src/game/rules/core/time_scale.gd")
const V3 = preload("res://src/game/engine/v3.gd")
const WorldReg = preload("res://src/game/engine/world_reg.gd")

const MONAS_TOP := 64.0

static var wave = null
static var nav_grid = null
static var monas_hp = null
static var monas_max_hp = null
static var monas_stage = null
static var monas_warn_cd = null
static var monas_falling = null
static var EVT = null
static var survival_scene = null


static func _boot():
	wave = {
		num = 1.0, phase = "fighting", queuedNum = null, toSpawn = 0.0, spawnTimer = 0.0,
		spawnInterval = 2.5, maxConcurrent = 10.0, clearTimer = 0.0,
	}
	nav_grid = null
	monas_hp = 50.0
	monas_max_hp = 50.0
	monas_stage = 0.0
	monas_warn_cd = 0.0
	monas_falling = false
	EVT = {type = null, left = 0.0, dur = 1.0}
	survival_scene = GameSurvival.new()


func _init():
	_hk = {id = true, lights_key = true, enter = true, exit = true, shop_key = true, shop_active = true, robots_celebrate = true, cheat_skip_to_wave = true, update_mode = true, player_collide = true, clamp_robot = true, ground_height = true, bullet_blocked = true, enemy_bullet_hit_monas = true, monas_gnaw_hit = true, grenade_collide = true, robot_ai = true, clamp_drop_pos = true, hud_status = true, radar_landmarks = true}


static func open_shop():
	Shop.set_monas_hooks({
		get = get_monas_state, set = set_monas_state, heal = heal_monas, strengthen = strengthen_monas,
		full = is_monas_fully_strengthened, next = start_next_wave,
	})
	Shop.open_shop()


static func damage_monas(n):
	if St.god_mode:
		return
	if monas_falling:
		return
	monas_hp -= n
	Hud.update_ui()
	if monas_hp <= 0.0:
		monas_hp = 0.0
		monas_falling = true
		SurvivalWorld.start_monas_collapse()
		Dom.show_stage_msg("THE MONUMENT IS FALLING!", 3200.0)
		Dom.show_pickup("THE MONUMENT HAS FALLEN", "#ff4757")
		return
	if monas_warn_cd <= 0.0:
		monas_warn_cd = 6.0
		var crit = monas_hp <= monas_max_hp * 0.3
		Dom.show_pickup("THE MONUMENT IS CRITICAL!" if crit else "The Monument is under attack!", "#ff4757" if crit else "#ffb84d")


static func heal_monas():
	if monas_hp >= monas_max_hp:
		return "The Monument is already at full HP"
	monas_hp = minf(monas_max_hp, monas_hp + floorf(monas_max_hp * 0.25 + 0.5))
	Hud.update_ui()
	return null


static func strengthen_monas():
	var tiers = Cfg.data.survival.strengthenMonasStages
	if monas_stage >= Kit.len_of(tiers):
		return "The Monument is already fully reinforced"
	var new_max = tiers[monas_stage]
	monas_hp += new_max - monas_max_hp
	monas_max_hp = new_max
	monas_stage += 1.0
	Hud.update_ui()
	return null


static func is_monas_fully_strengthened():
	return monas_stage >= Kit.len_of(Cfg.data.survival.strengthenMonasStages)


static func get_monas_state(_a0 = null, _a1 = null, _a2 = null):
	return {"hp": monas_hp, "max": monas_max_hp, "stage": monas_stage}


static func set_monas_state(s = null, _a1 = null, _a2 = null, _a3 = null):
	if not s:
		return
	monas_hp = s.get("hp")
	monas_max_hp = s.get("max")
	monas_stage = s.get("stage")
	Hud.update_ui()


static func start_monas_fog():
	EVT.type = "monasfog"
	EVT.dur = Cfg.data.survival.monasFogDurationSec
	EVT.left = EVT.get("dur")
	Dom.show_pickup("A thick grey fog rolls in — stay near the Monument!", "#c2c8ce")


static func end_event():
	EVT.type = null
	SurvivalWorld.set_fog_canopy(0.0)
	Lighting.apply_light_preset(Rig.scene, "outdoor")


static func spawn_robot():
	var sv = Cfg.data.survival
	var spread = 150.0
	var cx = Rig.camera.position.x
	var cz = Rig.camera.position.z
	var side = null
	if Kit.rnd() < 0.7:
		var d_n = cz + SurvivalWorld.PARK.get("hz")
		var d_s = SurvivalWorld.PARK.get("hz") - cz
		var d_w = cx + SurvivalWorld.PARK.get("hx")
		var d_e = SurvivalWorld.PARK.get("hx") - cx
		var m = minf(minf(minf(d_n, d_s), d_w), d_e)
		side = 0.0 if m == d_n else 1.0 if m == d_s else 2.0 if m == d_w else 3.0
	else:
		side = floorf(Kit.rnd() * 4.0)
	var fx = null
	var fz = null
	var in_x = 0.0
	var in_z = 0.0
	if side == 0.0:
		fz = -SurvivalWorld.PARK.get("hz")
		in_z = 1.0
		fx = clampf(cx + Mth.rand(-spread, spread), -SurvivalWorld.PARK.get("hx"), SurvivalWorld.PARK.get("hx"))
	elif side == 1.0:
		fz = SurvivalWorld.PARK.get("hz")
		in_z = -1.0
		fx = clampf(cx + Mth.rand(-spread, spread), -SurvivalWorld.PARK.get("hx"), SurvivalWorld.PARK.get("hx"))
	elif side == 2.0:
		fx = -SurvivalWorld.PARK.get("hx")
		in_x = 1.0
		fz = clampf(cz + Mth.rand(-spread, spread), -SurvivalWorld.PARK.get("hz"), SurvivalWorld.PARK.get("hz"))
	else:
		fx = SurvivalWorld.PARK.get("hx")
		in_x = -1.0
		fz = clampf(cz + Mth.rand(-spread, spread), -SurvivalWorld.PARK.get("hz"), SurvivalWorld.PARK.get("hz"))
	var out = 45.0
	var in_ = 55.0
	var start_x = fx - in_x * out
	var start_z = fz - in_z * out
	var land_x = fx + in_x * in_
	var land_z = fz + in_z * in_
	var wave_mul = minf(sv.get("robotSpeedWaveMax"), sv.get("robotSpeedWaveMin") + (wave.get("num") - 1.0) * sv.get("robotSpeedWaveStep"))
	var a_c = minf(sv.get("classAChanceMax"), sv.get("classAChance") + (wave.get("num") - sv.get("classAFromWave")) * sv.get("classAChancePerWave")) if wave.get("num", NAN) >= sv.get("classAFromWave", NAN) else 0.0
	var b_c = minf(sv.get("classBChanceMax"), sv.get("classBChance") + (wave.get("num") - sv.get("classBFromWave")) * sv.get("classBChancePerWave")) if wave.get("num", NAN) >= sv.get("classBFromWave", NAN) else 0.0
	var roll = Kit.rnd()
	var cls = "A" if roll < a_c else "B" if roll < a_c + b_c else "C"
	var c = Cfg.data.robot.classes[cls]
	var hp = c.get("hp")
	var speed = c.get("speed") * wave_mul
	var built2 = Robots.build_robot_mesh(cls)
	var z_mesh = built2.get("group")
	var base_y = 0.0
	z_mesh.position = Vector3(start_x, base_y, start_z)
	if c.scale != 1.0:
		z_mesh.scale = Vector3.ONE * c.scale
	Rig.scene.add(z_mesh)
	St.robots.append({
		"mesh": z_mesh, "hp": hp, "maxHp": hp, "speed": speed, "rig": built2.get("rig"), "isModel": true,
		"baseY": base_y, "phase": Kit.rnd() * 6.28, "state": "jumping", "jumpT": 0.0, "jumpDur": 1.1,
		"sx": start_x, "sz": start_z, "lx": land_x, "lz": land_z, "jumpY0": 0.0, "jumpY1": 0.0,
		"arcH": SurvivalWorld.FENCE_H + 14.0, "groundY": 0.0, "vaultCd": 0.0, "attackCd": 0.0, "clawT": 0.0,
		"windT": 0.0, "clawSide": 1.0, "moving": true, "kind": cls, "scl": c.scale,
		"reachMul": Robots.reach_for_scale(c.scale), "armor": c.get("armor"), "attack": c.get("attack"),
		"clawDmg": c.get("attack"), "ranged": c.get("ranged"),
		"fireDelaySec": Kit.or_(c.get("fireDelaySec"), 0.0),
		"bulletSpeed": Kit.or_(c.get("bulletSpeed"), 0.0),
		"range": Kit.or_(c.get("rangeMeters"), 0.0) * Cfg.CAMP_M,
		"fireCd": Mth.rand(0.0, Kit.or_(c.get("fireDelaySec"), 0.0)), "monasCommitted": false,
		"monasLocked": false,
	})


static func start_wave(n):
	var sv = Cfg.data.survival
	wave.num = n
	wave.queuedNum = null
	wave.phase = "fighting"
	wave.toSpawn = sv.get("robotsPerWaveBase") + (n - 1.0) * sv.get("robotsPerWaveStep")
	wave.spawnTimer = 0.0
	wave.spawnInterval = maxf(sv.get("spawnIntervalMin"), sv.get("spawnIntervalBase") - (n - 1.0) * sv.get("spawnIntervalStep"))
	wave.maxConcurrent = minf(sv.get("maxRobotsCap"), sv.get("maxRobotsBase") + (n - 1.0) * sv.get("maxRobotsStep"))
	if n >= sv.get("monasFogFromWave", NAN) and not EVT.get("type"):
		var chance = minf(sv.get("monasFogChanceMax"), sv.get("monasFogChanceBase") + (n - sv.get("monasFogFromWave")) * sv.get("monasFogChancePerWave"))
		if Kit.rnd() < chance:
			start_monas_fog()
	Dom.show_stage_msg("WAVE %s" % [Kit.s(n)], 1800.0)
	Hud.update_ui()


static func start_next_wave():
	var next = wave.get("num") + 1.0 if wave.get("queuedNum") == null else wave.get("queuedNum")
	Shop.close_shop()
	start_wave(next)
	Inp.request_lock()


static func shop_key_(key = null):
	if not Shop.is_shop_open():
		return false
	if key == " " or key == "enter":
		Shop.request_next_wave()
		return true
	return false


static func monas_half_at(y):
	return 22.0 if y < 2.0 else 20.0 if y < 5.0 else 15.0 if y < 8.0 else 8.0


static func monas_shot_blocked(x1, z1, x2, z2, y):
	if y < 0.0 or y > MONAS_TOP:
		return false
	var h = monas_half_at(y)
	var t0 = 0.0
	var t1 = 1.0
	var dx = x2 - x1
	var dz = z2 - z1
	if absf(dx) < 0.000001:
		if x1 <= -h or x1 >= h:
			return false
	else:
		var a = float(-h - x1) / dx
		var b = float(h - x1) / dx
		if a > b:
			var t = a
			a = b
			b = t
		if a > t0:
			t0 = a
		if b < t1:
			t1 = b
	if absf(dz) < 0.000001:
		if z1 <= -h or z1 >= h:
			return false
	else:
		var a = float(-h - z1) / dz
		var b = float(h - z1) / dz
		if a > b:
			var t = a
			a = b
			b = t
		if a > t0:
			t0 = a
		if b < t1:
			t1 = b
	return t0 <= t1


func id():
	return "survival"


func lights_key():
	return "survival"


func enter(_a0 = null):
	SurvivalWorld.ensure_park_world()
	WorldReg.set_active_campaign_world_roots(["monas-park"])
	nav_grid = SurvivalWorld.get_survival_nav()
	monas_max_hp = Cfg.data.survival.monasMaxHp
	monas_hp = monas_max_hp
	monas_stage = 0.0
	monas_warn_cd = 0.0
	monas_falling = false
	SurvivalWorld.reset_monas_collapse()
	end_event()
	Shop.close_shop()
	Rig.camera.position = Vector3(0.0, Cfg.data.player.eyeHeight, 120.0)
	Rig.camera.quaternion = Quaternion(0.0, 0.0, 0.0, 1.0)
	start_wave(1.0)


func exit():
	end_event()
	Shop.close_shop()


func shop_key(_a0 = null):
	return shop_key_(_a0)


func shop_active():
	return Shop.is_shop_open()


func robots_celebrate():
	return monas_falling


func cheat_skip_to_wave(n = null):
	n = maxf(1.0, floorf(n))
	for z in St.robots:
		Robots.dispose_robot(z)
		Rig.scene.remove(z.get("mesh"))
	St.robots.clear()
	Robots.reset_robots_fx()
	St.clear_array(St.bullets, Rig.scene)
	St.clear_array(St.enemy_bullets, Rig.scene)
	St.clear_array(St.grenades, Rig.scene)
	St.clear_array(St.explosions, Rig.scene)
	Game.player_death_t = -1.0
	Game.go_primary_action = null
	DeathCine.reset_death_cine()
	TimeScale.reset_time_scale()
	Avatar.reset_avatar_death()
	St.set_game_over(false)
	Dom.hide_game_over()
	if St.player.get("hp", 0.0) <= 0.0:
		St.player.hp = St.player.get("maxHp")
	if monas_falling or monas_hp <= 0.0:
		monas_falling = false
		monas_hp = monas_max_hp
		SurvivalWorld.reset_monas_collapse()
	end_event()
	Shop.close_shop()
	wave.queuedNum = n
	wave.phase = "shopping"
	wave.toSpawn = 0.0
	wave.spawnTimer = 0.0
	wave.clearTimer = 0.0
	open_shop()
	Hud.update_ui()
	return n


func update_mode(dt = null, _a1 = null):
	if monas_warn_cd > 0.0:
		monas_warn_cd -= dt
	if monas_falling:
		if SurvivalWorld.update_monas_collapse(dt):
			Game.game_over(false, "THE MONUMENT HAS FALLEN")
		return
	if wave.get("phase") == "fighting":
		wave.spawnTimer += dt
		if wave.get("toSpawn", NAN) > 0.0 and wave.get("spawnTimer", NAN) >= wave.get("spawnInterval", NAN) and St.robots.size() < wave.get("maxConcurrent", NAN):
			wave.spawnTimer = 0.0
			spawn_robot()
			wave.toSpawn -= 1.0
			Hud.update_ui()
		if wave.get("toSpawn") == 0.0 and St.robots.size() == 0.0:
			wave.phase = "cleared"
			wave.clearTimer = Cfg.data.survival.shopCountdownSec
			Dom.show_stage_msg("WAVE CLEARED!", 3200.0)
			Hud.update_ui()
	elif wave.get("phase") == "cleared":
		wave.clearTimer -= dt
		Hud.update_ui()
		if wave.get("clearTimer", NAN) <= 0.0:
			wave.phase = "shopping"
			open_shop()
	else:
		if not Shop.is_shop_open():
			open_shop()
	if EVT.get("type") == "monasfog":
		EVT.left -= dt
		var k = maxf(0.0, minf(1.0, minf(EVT.get("dur") - EVT.get("left"), EVT.get("left")) / 2.0))
		SurvivalWorld.set_fog_canopy(k)
		SurvivalWorld.drift_fog_canopy(dt)
		if EVT.get("left", NAN) <= 0.0:
			end_event()


func player_collide(pos = null, old_x = null, old_z = null, feet_y = null):
	var bx = SurvivalWorld.PARK.get("hx") - St.player.get("radius") - 2.0
	var bz = SurvivalWorld.PARK.get("hz") - St.player.get("radius") - 2.0
	pos.x = clampf(pos.x, -bx, bx)
	pos.z = clampf(pos.z, -bz, bz)
	SurvivalWorld.resolve_monas(pos, old_x, old_z, St.player.get("radius"))
	SurvivalWorld.resolve_obstacles(pos, St.player.get("radius"), feet_y)


func clamp_robot(z = null, old_x = null, old_z = null):
	var bx = SurvivalWorld.PARK.get("hx") - 6.0
	var bz = SurvivalWorld.PARK.get("hz") - 6.0
	z.get("mesh").position.x = clampf(z.get("mesh").position.x, -bx, bx)
	z.get("mesh").position.z = clampf(z.get("mesh").position.z, -bz, bz)
	var _p1 := V3.of(z.get("mesh").position)
	SurvivalWorld.resolve_monas(_p1, old_x, old_z, 2.0)
	z.get("mesh").position = _p1.v()
	var _p2 := V3.of(z.get("mesh").position)
	SurvivalWorld.resolve_obstacles(_p2, 3.5, z.get("groundY"))
	z.get("mesh").position = _p2.v()


func ground_height(_a0 = null, _a1 = null, _a2 = null):
	return SurvivalWorld.ground_height_at(_a0, _a1, _a2)


func bullet_blocked(b = null):
	var y = b.get("mesh").position.y
	if y < 0.0 or y > MONAS_TOP:
		return false
	var h = monas_half_at(y)
	return absf(b.get("mesh").position.x) < h and absf(b.get("mesh").position.z) < h


func enemy_bullet_hit_monas(dmg = null, pos = null):
	Fx.spawn_ground_puff(pos.x, pos.z, 0xd8e2ea, 5.0, pos.y)
	damage_monas(dmg)


func monas_gnaw_hit(_a0 = null):
	damage_monas(Cfg.data.survival.monasClawDamage)


func grenade_collide(g = null, old_gx = null, old_gz = null):
	var nbx = SurvivalWorld.PARK.get("hx") - 3.0
	var nbz = SurvivalWorld.PARK.get("hz") - 3.0
	if absf(g.get("mesh").position.x) > nbx:
		g.mesh.position.x = clampf(g.get("mesh").position.x, -nbx, nbx)
		g.vx = -g.get("vx") * 0.45
	if absf(g.get("mesh").position.z) > nbz:
		g.mesh.position.z = clampf(g.get("mesh").position.z, -nbz, nbz)
		g.vz = -g.get("vz") * 0.45
	if absf(g.get("mesh").position.x) < 23.0 and absf(g.get("mesh").position.z) < 23.0 and g.get("mesh").position.y < 35.0:
		g.mesh.position.x = old_gx
		g.mesh.position.z = old_gz
		g.vx = -g.get("vx") * 0.45
		g.vz = -g.get("vz") * 0.45
	var _p1 := V3.of(g.mesh.position)
	SurvivalWorld.resolve_obstacles(_p1, Grenades.NADE_R, g.get("mesh").position.y - Grenades.NADE_R)
	g.mesh.position = _p1.v()


func robot_ai(z = null, dt = null, step_ = null):
	var old_zx = z.get("mesh").position.x
	var old_zz = z.get("mesh").position.z
	if z.get("state") == "jumping":
		z.jumpT += float(dt) / z.get("jumpDur")
		var t = minf(1.0, z.get("jumpT"))
		z.mesh.position.x = z.get("sx") + (z.get("lx") - z.get("sx")) * t
		z.mesh.position.z = z.get("sz") + (z.get("lz") - z.get("sz")) * t
		z.mesh.position.y = z.get("baseY") + z.get("jumpY0") + (z.get("jumpY1") - z.get("jumpY0")) * t + sin(PI * t) * z.get("arcH")
		z.get("mesh").look_to(Rig.camera.position.x, z.get("mesh").position.y, Rig.camera.position.z)
		if t >= 1.0:
			z.state = "chasing"
			z.groundY = z.get("jumpY1")
			z.mesh.position.y = z.get("baseY") + z.get("groundY")
			Fx.spawn_ground_puff(z.get("mesh").position.x, z.get("mesh").position.z, 0x7fb3d1 if z.get("jumpY1", NAN) > 0.0 else 0x8a7a5e, 12.0 if z.get("jumpY1", NAN) > 0.0 else 16.0, z.get("jumpY1") + 0.6)
		return {}
	var dx = Rig.camera.position.x - z.get("mesh").position.x
	var dz = Rig.camera.position.z - z.get("mesh").position.z
	var dist_to_eye = Kit.hypot(dx, dz)
	var aggro_m = 0.0 if z.get("monasLocked") else Cfg.data.survival.monasLockAggroMeters if z.get("monasCommitted") else Cfg.data.survival.playerAggroMeters
	var atk_monas = monas_hp > 0.0 and dist_to_eye > aggro_m * Cfg.CAMP_M
	var tx = clampf(z.get("mesh").position.x, -24.0, 24.0) if atk_monas else Rig.camera.position.x
	var tz = clampf(z.get("mesh").position.z, -24.0, 24.0) if atk_monas else Rig.camera.position.z
	var dist_t = Kit.hypot(tx - z.get("mesh").position.x, tz - z.get("mesh").position.z) if atk_monas else dist_to_eye
	var aim = Nav.nav_aim(z, nav_grid, tx, tz, dt, step_)
	var shot_ok = aim.get("direct") if not z.get("ranged") else Kit.or_(atk_monas, not monas_shot_blocked(z.get("mesh").position.x, z.get("mesh").position.z, tx, tz, z.get("mesh").position.y + 8.0 * Kit.or_(z.get("scl"), 1.0)))
	var stop_d = Kit.or_(z.get("range"), 70.0) * 0.95 if z.get("ranged") and shot_ok else 6.0 if atk_monas else St.player.get("radius") + Cfg.data.robot.stopRange * Kit.or_(z.get("reachMul"), 1.0)
	z.moving = not shot_ok or dist_t > stop_d
	z.losOK = shot_ok
	if z.get("ranged"):
		z.aiming = (shot_ok if not z.get("moving") else false)
	if z.get("moving"):
		var ang = Nav.turn_toward(z, atan2(aim.z - z.get("mesh").position.z, aim.x - z.get("mesh").position.x), dt)
		z.mesh.position.x += cos(ang) * z.get("speed") * step_
		z.mesh.position.z += sin(ang) * z.get("speed") * step_
		z.get("mesh").look_to(z.get("mesh").position.x + cos(ang) * 10.0, z.get("mesh").position.y, z.get("mesh").position.z + sin(ang) * 10.0)
	else:
		z.get("mesh").look_to(tx, z.get("mesh").position.y, tz)
	if atk_monas and not z.get("moving"):
		if z.get("ranged"):
			if z.get("fireCd", NAN) > 0.0:
				z.fireCd -= dt
			if z.get("fireCd", NAN) <= 0.0 and dist_t < Kit.or_(z.get("range"), 70.0):
				z.fireCd = z.get("fireDelaySec")
				Robots.fire_robot_bullet(z, 0.0, 0.0, 0.0, Cfg.data.survival.monasClawDamage)
				if not z.get("monasCommitted"):
					z.monasCommitted = true
					z.monasLocked = Kit.rnd() < Cfg.data.survival.monasLockChance
		else:
			if z.get("attackCd", NAN) > 0.0:
				z.attackCd -= dt
			if not z.get("windT", NAN) > 0.0 and z.get("attackCd", NAN) <= 0.0:
				z.attackCd = Cfg.data.robot.clawCooldownSec
				z.windDur = Kit.or_(Cfg.data.robot.get("clawWindupSec"), 0.5)
				z.windT = z.get("windDur")
				z.windTarget = "monas"
				z.clawSide = -z.get("clawSide")
				if not z.get("monasCommitted"):
					z.monasCommitted = true
					z.monasLocked = Kit.rnd() < Cfg.data.survival.monasLockChance
	if absf(z.get("mesh").position.x) < 24.0 and absf(z.get("mesh").position.z) < 24.0:
		z.mesh.position.x = old_zx
		z.mesh.position.z = old_zz
	if z.get("vaultCd", NAN) > 0.0:
		z.vaultCd -= dt
	var _p1 := V3.of(z.mesh.position)
	var f_blocked = SurvivalWorld.resolve_obstacles(_p1, 3.5, z.get("groundY"))
	z.mesh.position = _p1.v()
	var tdx = tx - z.get("mesh").position.x
	var tdz = tz - z.get("mesh").position.z
	if f_blocked and z.get("vaultCd", NAN) <= 0.0 and SurvivalWorld.segment_hits_fountain(z.get("mesh").position.x, z.get("mesh").position.z, tx, tz):
		var dp = Kit.or_(Kit.hypot(tdx, tdz), 1.0)
		var fwd = maxf(10.0, minf(dp - 4.0, 26.0))
		var lx = z.get("mesh").position.x + tdx / dp * fwd
		var lz = z.get("mesh").position.z + tdz / dp * fwd
		var fdx = lx - SurvivalWorld.FOUNTAIN.x
		var fdz = lz - SurvivalWorld.FOUNTAIN.z
		var fd = Kit.hypot(fdx, fdz)
		var r_in = SurvivalWorld.FOUNTAIN.r - 6.0
		if fd > r_in:
			lx = SurvivalWorld.FOUNTAIN.x + fdx / fd * r_in
			lz = SurvivalWorld.FOUNTAIN.z + fdz / fd * r_in
		z.state = "jumping"
		z.jumpT = 0.0
		z.jumpDur = 0.7
		z.sx = z.get("mesh").position.x
		z.sz = z.get("mesh").position.z
		z.lx = lx
		z.lz = lz
		z.jumpY0 = z.get("groundY")
		z.jumpY1 = SurvivalWorld.FOUNTAIN.get("topY")
		z.arcH = 12.0
		z.vaultCd = 1.5
	else:
		if z.get("groundY", NAN) > 0.0 and Kit.hypot(z.get("mesh").position.x - SurvivalWorld.FOUNTAIN.x, z.get("mesh").position.z - SurvivalWorld.FOUNTAIN.z) > SurvivalWorld.FOUNTAIN.r + 2.0:
			z.groundY = 0.0
			Fx.spawn_ground_puff(z.get("mesh").position.x, z.get("mesh").position.z, 0x8a7a5e, 10.0)
		if z.get("isModel"):
			z.mesh.position.y = z.get("baseY") + z.get("groundY")
	return {} if atk_monas else {chaseDist = dist_to_eye}


func clamp_drop_pos(x = null, z = null):
	return [
		clampf(x, -SurvivalWorld.PARK.get("hx") + 10.0, SurvivalWorld.PARK.get("hx") - 10.0),
		clampf(z, -SurvivalWorld.PARK.get("hz") + 10.0, SurvivalWorld.PARK.get("hz") - 10.0),
	]


func hud_status():
	if wave.get("phase") == "cleared":
		return "Regroup before the next attack"
	if wave.get("phase") == "shopping":
		if wave.get("queuedNum") != null:
			return "Use the Field Shop before the next attack"
		return "Use the Field Shop before moving on"
	return "Defend Monas from the robot assault"


func radar_landmarks(plot = null):
	var r = float(monas_hp) / monas_max_hp
	plot.call(-Rig.camera.position.x, -Rig.camera.position.z, "#bbbbbb" if r > 0.6 else "#f1c40f" if r > 0.3 else "#ff4757", 4.0, true)
