extends RefCounted

# port dari src/scenes/campaign/stages/stage5/loco.js

const Achv = preload("res://src/game/engine/achv.gd")
const Cfg = preload("res://src/game/engine/cfg.gd")
const Fx = preload("res://src/game/engine/fx.gd")
const Gore = preload("res://src/game/rules/entities/gore.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Palette = preload("res://src/game/engine/palette_.gd")
const Rig = preload("res://src/game/engine/rig.gd")
const Robots = preload("res://src/game/rules/entities/robots.gd")
const Sfx = preload("res://src/game/engine/sfx.gd")
const St = preload("res://src/game/rules/core/st.gd")
const Stage5World = preload("res://src/game/rules/scenes/campaign/stages/stage5/stage5_world.gd")

static var boss = null
static var _wp = null


static func _boot():
	boss = null
	_wp = Vector3()


static func boss_cfg():
	return Kit.or_(Kit.or_(Cfg.data.campaign.stage5.get("enemyTrain"), {}).get("boss"), {})


static func loco_blast_radius():
	return Cfg.data.grenade.killRadius * Kit.or_(Kit.or_(Cfg.data.campaign.bosses.get("tank"), {}).get("mortarBlastRatio"), 0.35)


static func reset_loco_boss():
	boss = null
	Sfx.stop_ambient_loop("s5_loco")
	var w = Kit.g(Stage5World.enemy_train, "weapons")
	if Kit.truthy(w):
		w.mg.yaw.rotation.y = 0.0
		w.gl.yaw.rotation.y = 0.0
		w.warn.visible = false
	for g in Kit.or_(Kit.g(Stage5World.enemy_train, "grenades"), []):
		g.live = false
		g.mesh.visible = false


static func arm_loco_boss():
	var b = boss_cfg()
	boss = {
		phase = "arm", t = 0.0, hp = Kit.nn(b.get("hp"), 1000.0), maxHp = Kit.nn(b.get("hp"), 1000.0),
		sub = "idle", subT = 0.0, shots = 0.0, lockX = 0.0, lockZ = 0.0, hitT = 0.0, cycles = 0.0,
	}
	if Kit.truthy(Kit.g(Stage5World.enemy_train, "weapons")):
		Stage5World.enemy_train.weapons.warn.visible = true
	Rig.add_cam_shake(2.6)


static func loco_boss_dead():
	return not boss == null and boss.get("phase") == "dead"


static func loco_boss_vulnerable():
	return not boss == null and boss.get("phase") == "fight"


static func loco_boss_debug():
	return {
		phase = boss.get("phase"), hp = boss.get("hp"), maxHp = boss.get("maxHp"), sub = boss.get("sub"),
		subT = boss.get("subT"), shots = boss.get("shots"), cycles = boss.get("cycles"),
		vulnerable = loco_boss_vulnerable(), lock = {x = boss.get("lockX"), z = boss.get("lockZ")},
		grenades = Kit.or_(Kit.g(Stage5World.enemy_train, "grenades"), []).filter(func(g): return g.get("live")).size(),
		mgYaw = Kit.nn(Kit.g(Kit.g(Kit.g(Kit.g(Kit.g(Stage5World.enemy_train, "weapons"), "mg"), "yaw"), "rotation"), "y"), 0.0),
		glYaw = Kit.nn(Kit.g(Kit.g(Kit.g(Kit.g(Kit.g(Stage5World.enemy_train, "weapons"), "gl"), "yaw"), "rotation"), "y"), 0.0),
		warn = not (not Kit.g(Kit.g(Kit.g(Stage5World.enemy_train, "weapons"), "warn"), "visible")),
	} if boss != null else null


static func loco_center(out = _wp):
	out = Vector3(Stage5World.enemy_train.get("group").position.x + Stage5World.enemy_car_offset_x(Stage5World.ET_CARGO_CARS), 0.0, Stage5World.enemy_train.get("group").position.z)
	return out


static func aim_turret(turret, tx, tz, dt, rate = 2.6):
	_wp = turret.get("yaw").world_pos()
	var want = atan2(tx - _wp.x, tz - _wp.z) - PI / 2.0
	var d = want - turret.get("yaw").rotation.y
	while d > PI:
		d -= PI * 2.0
	while d < -PI:
		d += PI * 2.0
	turret.yaw.rotation.y += d * minf(1.0, dt * rate)


static func fire_mg():
	var b = boss_cfg()
	var w = Stage5World.enemy_train.get("weapons")
	_wp = w.get("mg").get("muzzle").world_pos()
	Robots.spawn_turret_bullet(_wp.x, _wp.y, _wp.z, boss.get("lockX"), boss.get("lockZ"), Kit.nn(b.get("mgBulletSpeed"), 1.6), Kit.nn(b.get("mgDamage"), 4.0))


static func fire_grenade():
	var b = boss_cfg()
	var w = Stage5World.enemy_train.get("weapons")
	var slot = Kit.find(Stage5World.enemy_train.get("grenades"), func(g): return not g.get("live"))
	if not slot:
		return
	_wp = w.get("gl").get("muzzle").world_pos()
	slot.live = true
	slot.t = 0.0
	slot.dur = maxf(0.05, Kit.nn(b.get("glFlightSec"), 0.5))
	slot.x0 = _wp.x
	slot.y0 = _wp.y
	slot.z0 = _wp.z
	slot.tx = boss.get("lockX")
	slot.tz = boss.get("lockZ")
	slot.mesh.visible = true
	slot.mesh.position = Vector3(slot.get("x0"), slot.get("y0"), slot.get("z0"))
	Sfx.play_sfx(Sfx.sfx_loco_grenade, 0.72)


static func update_grenades(dt):
	var r = loco_blast_radius()
	var dmg = Kit.nn(boss_cfg().get("glDamage"), 35.0)
	for g in Stage5World.enemy_train.get("grenades"):
		if not g.get("live"):
			continue
		g.t += dt
		var k = minf(1.0, float(g.get("t")) / g.get("dur"))
		g.mesh.position = Vector3(g.get("x0") + (g.get("tx") - g.get("x0")) * k, 0.0, g.get("z0") + (g.get("tz") - g.get("z0")) * k)
		var arc = 14.0 + Kit.hypot(g.get("tx") - g.get("x0"), g.get("tz") - g.get("z0")) * 0.16
		g.mesh.position.y = g.get("y0") * (1.0 - k) + sin(PI * k) * arc + 1.2 * k
		if k < 1.0:
			continue
		g.live = false
		g.mesh.visible = false
		Robots.queue_boom(g.get("tx"), 4.0, g.get("tz"), r, true, dmg, 0.0, Sfx.sfx_tank_blast)
		Rig.add_cam_shake(2.2)


static func update_attack(dt):
	var b = boss_cfg()
	var w = Stage5World.enemy_train.get("weapons")
	boss.subT += dt
	if boss.get("sub") == "idle":
		boss.lockX = Rig.camera.position.x
		boss.lockZ = Rig.camera.position.z
		boss.sub = "lock"
		boss.subT = 0.0
		boss.shots = 0.0
		return
	if boss.get("sub") == "lock":
		aim_turret(w.get("mg"), boss.get("lockX"), boss.get("lockZ"), dt, 5.5)
		aim_turret(w.get("gl"), boss.get("lockX"), boss.get("lockZ"), dt, 3.4)
		if boss.get("subT", NAN) >= Kit.nn(b.get("mgLockSec"), 0.5):
			boss.sub = "mg"
			boss.subT = 0.0
		return
	if boss.get("sub") == "mg":
		var gap = maxf(0.02, Kit.nn(b.get("mgShotGapSec"), 0.09))
		var want = minf(Kit.nn(b.get("mgShots"), 10.0), floorf(boss.get("subT") / gap) + 1.0)
		while boss.get("shots", NAN) < want:
			fire_mg()
			boss.shots += 1.0
		if boss.get("shots", NAN) >= Kit.nn(b.get("mgShots"), 10.0):
			boss.sub = "gap"
			boss.subT = 0.0
		return
	if boss.get("sub") == "gap":
		if boss.get("subT", NAN) >= Kit.nn(b.get("mgToGlSec"), 2.0):
			boss.sub = "gl"
			boss.subT = 0.0
			boss.shots = 0.0
			boss.lockX = Rig.camera.position.x
			boss.lockZ = Rig.camera.position.z
		return
	if boss.get("sub") == "gl":
		aim_turret(w.get("gl"), boss.get("lockX"), boss.get("lockZ"), dt, 4.2)
		var gap = maxf(0.05, Kit.nn(b.get("glShotGapSec"), 0.55))
		var want = minf(Kit.nn(b.get("glShots"), 3.0), floorf(boss.get("subT") / gap) + 1.0)
		while boss.get("shots", NAN) < want:
			boss.lockX = Rig.camera.position.x
			boss.lockZ = Rig.camera.position.z
			fire_grenade()
			boss.shots += 1.0
		if boss.get("shots", NAN) >= Kit.nn(b.get("glShots"), 3.0):
			boss.sub = "rest"
			boss.subT = 0.0
		return
	if boss.get("subT", NAN) >= Kit.nn(b.get("cycleGapSec"), 1.0):
		boss.sub = "idle"
		boss.cycles += 1.0


static func seg_hits_box(x0, z0, x1, z1, bx0, bz0, bx1, bz1):
	if maxf(x0, x1) < bx0 or minf(x0, x1) > bx1:
		return false
	if maxf(z0, z1) < bz0 or minf(z0, z1) > bz1:
		return false
	var t0 = [0.0]
	var t1 = [1.0]
	var clip = func(p, q):
		if absf(p) < 1.0e-9:
			return q >= 0.0
		var r = float(q) / p
		if p < 0.0:
			if r > t1[0]:
				return false
			if r > t0[0]:
				t0[0] = r
		else:
			if r < t0[0]:
				return false
			if r < t1[0]:
				t1[0] = r
		return true
	var dx = x1 - x0
	var dz = z1 - z0
	return clip.call(-dx, x0 - bx0) and clip.call(dx, bx1 - x0) and clip.call(-dz, z0 - bz0) and clip.call(dz, bz1 - z0)


static func damage_loco(d):
	if boss == null or boss.get("phase") != "fight":
		return
	boss.hp -= d
	boss.hitT = 1.0
	if boss.get("hp", NAN) > 0.0:
		return
	boss.hp = 0.0
	boss.phase = "dead"
	Sfx.stop_ambient_loop("s5_loco")
	Achv.record_boss_achievement("locomotive")
	for g in Stage5World.enemy_train.get("grenades"):
		g.live = false
		g.mesh.visible = false
	if Kit.truthy(Stage5World.enemy_train.get("weapons")):
		Stage5World.enemy_train.weapons.warn.visible = false


static func bullet_hits():
	_wp = loco_center(_wp)
	var x0 = _wp.x - Stage5World.ET_LEN / 2.0
	var x1 = _wp.x + Stage5World.ET_LEN / 2.0
	var z0 = _wp.z - Stage5World.ET_HALF
	var z1 = _wp.z + Stage5World.ET_HALF
	for i in range(St.bullets.size() - 1, -1, -1):
		var b = St.bullets[i]
		var bx = b.get("mesh").position.x
		var bz = b.get("mesh").position.z
		if not seg_hits_box(b.get("px"), b.get("pz"), bx, bz, x0, z0, x1, z1):
			continue
		if b.get("explosive"):
			Robots.queue_boom(bx, b.get("mesh").position.y, bz, b.get("explodeR"), false, 0.0, b.get("damage"), b.get("boomSfx"))
			damage_loco(b.get("damage") if b.get("damage") != null else Cfg.data.grenade.damage)
		else:
			St.stats.hits += 1.0
			damage_loco((b.get("damage") if b.get("damage") != null else Cfg.data.weapons.bulletDamage) * Kit.or_(St.player.get("dmgMul"), 1.0))
			Fx.spawn_blood_burst(bx, 16.0 + Kit.rnd() * 8.0, bz, b.get("dir").x, b.get("dir").z, 2.0, 0.5, 1.4, 0xffb24a)
		Rig.scene.remove(b.get("mesh"))
		St.bullets.remove_at(i)
		if boss.get("phase") == "dead":
			return


static func update_loco_boss(dt):
	if boss == null or Stage5World.enemy_train == null:
		return
	var b = boss_cfg()
	var w = Stage5World.enemy_train.get("weapons")
	boss.t += dt
	if boss.get("hitT", NAN) > 0.0:
		boss.hitT = maxf(0.0, boss.get("hitT") - dt * 6.0)
	update_grenades(dt)
	if boss.get("phase") == "arm":
		Sfx.set_ambient_loop("s5_loco", Sfx.sfx_loco_engine, 0.42)
		aim_turret(w.get("mg"), Rig.camera.position.x, Rig.camera.position.z, dt, 1.8)
		aim_turret(w.get("gl"), Rig.camera.position.x, Rig.camera.position.z, dt, 1.4)
		w.warn.visible = fmod(Kit.i32(boss.get("t") * 4.0), 2.0) == 0.0
		if boss.get("t", NAN) >= Kit.nn(b.get("armSec"), 3.0):
			boss.phase = "fight"
			boss.t = 0.0
			boss.sub = "idle"
			boss.subT = 0.0
			w.warn.visible = true
			Rig.add_cam_shake(3.2)
			Sfx.play_sfx(Sfx.sfx_boss_charge, 0.65)
		return
	if boss.get("phase") == "fight":
		Sfx.set_ambient_loop("s5_loco", Sfx.sfx_loco_engine, 0.46)
		update_attack(dt)
		bullet_hits()


static func loco_death_burst():
	_wp = loco_center(_wp)
	Fx.explode_at(_wp, 0.1, 0.0, Sfx.sfx_tank_explode)
	Gore.spawn_gibs(_wp.x, 12.0, _wp.z, 10.0, -1.0, 0.0, 1.8, Palette.PAL.gunmetal, 0.6, 0x141210)
	Rig.add_cam_shake(5.5)
