extends RefCounted

# port dari src/scenes/campaign/stages/stage11/forestMortar.js

const Cfg = preload("res://src/game/engine/cfg.gd")
const Dom = preload("res://src/game/engine/dom.gd")
const Fx = preload("res://src/game/engine/fx.gd")
const Geo = preload("res://src/game/engine/geo.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Msh = preload("res://src/game/engine/msh.gd")
const Mtl = preload("res://src/game/engine/mtl.gd")
const Palette = preload("res://src/game/engine/palette_.gd")
const Rig = preload("res://src/game/engine/rig.gd")
const Robots = preload("res://src/game/rules/entities/robots.gd")
const Sfx = preload("res://src/game/engine/sfx.gd")
const Tank = preload("res://src/game/rules/entities/tank.gd")

const GROUND_Y := 0.0
const LAND_Y := GROUND_Y + 0.5
const SOURCE_HEIGHT := 4.0 * Cfg.CAMP_M

static var MORTAR_UP = null
static var shell_vel = null
static var built = null
static var world = null
static var pool = null
static var blast_origins = null
static var armed = null
static var timer = null
static var shots = null
static var impacts = null
static var cursor = null
static var clock = null
static var last_impact = null
static var announced = null
static var cleanup_stage11_forest_mortar = null


static func _boot():
	MORTAR_UP = Vector3(0.0, 1.0, 0.0)
	shell_vel = Vector3()
	built = false
	world = null
	pool = []
	blast_origins = []
	armed = false
	timer = 0.0
	shots = 0.0
	impacts = 0.0
	cursor = 0.0
	clock = 0.0
	last_impact = null
	announced = false
	cleanup_stage11_forest_mortar = reset_stage11_forest_mortar


static func cfg():
	return Cfg.data.campaign.stage11.forestMortar


static func stage11_forest_mortar_blast_radius():
	return Cfg.data.grenade.killRadius * Cfg.data.campaign.bosses.tank.mortarBlastRatio


static func ensure_stage11_forest_mortar(parent, api):
	if built:
		return pool
	built = true
	world = api
	var tracking_mat = Mtl.basic({
		color = Palette.PAL.amber, transparent = true, opacity = 0.42, side = Mtl.DOUBLE_SIDE,
		depthWrite = false, toneMapped = false,
	})
	var locked_mat = Mtl.basic({
		color = Palette.PAL.hazard, transparent = true, opacity = 0.82, side = Mtl.DOUBLE_SIDE,
		depthWrite = false, toneMapped = false,
	})
	var blast_r = stage11_forest_mortar_blast_radius()
	for i in Kit.count(maxf(1.0, Kit.i32(cfg().get("poolSize")))):
		var shell = Tank.mortar_shell()
		shell.visible = false
		parent.add(shell)
		var marker = Msh.new(Geo.ring(blast_r * 0.72, blast_r, 32.0), tracking_mat)
		marker.rotation.x = -PI / 2.0
		marker.visible = false
		marker.position.y = GROUND_Y + 0.42
		parent.add(marker)
		var lock = Msh.new(Geo.ring(blast_r * 0.22, blast_r * 0.34, 24.0), locked_mat)
		lock.rotation.x = -PI / 2.0
		lock.visible = false
		lock.position.y = GROUND_Y + 0.46
		parent.add(lock)
		pool.append({
			shell = shell, marker = marker, lock = lock, active = false, serial = 0.0, vx = 0.0, vy = 0.0,
			vz = 0.0, g = 0.0, tLeft = 0.0, life = 0.0, locked = false, targetX = 0.0, targetZ = 0.0, snd = null,
		})
	api["count"].call("forest-mortar-shell", pool.size())
	return pool


static func deactivate(m):
	Sfx.stop_loop_sfx(m.get("snd"))
	m.snd = null
	m.active = false
	m.locked = false
	m.shell.visible = false
	m.marker.visible = false
	m.lock.visible = false


static func reset_stage11_forest_mortar():
	for m in pool:
		deactivate(m)
	blast_origins.clear()
	announced = false
	armed = announced
	timer = cfg().get("intervalSec")
	cursor = 0.0
	impacts = cursor
	shots = impacts
	clock = 0.0
	last_impact = null


static func stage11_forest_mortar_blast_origin(x, z):
	return blast_origins.any(func(p): return pow(p.x - x, 2.0) + pow(p.z - z, 2.0) < 4.0)


static func launch():
	var m = null
	for i in pool.size():
		var candidate = pool[fmod(cursor + i, pool.size())]
		if not candidate.get("active"):
			m = candidate
			cursor = fmod(cursor + i + 1.0, pool.size())
			break
	if not m:
		return false
	var c = cfg()
	var t = Cfg.data.campaign.bosses.tank
	var side = 1.0 if fmod(shots, 2.0) else -1.0
	var meter = world.meterAt.call(Rig.camera.position.x, Rig.camera.position.z)
	var ahead = world.pointAtMeter.call(meter + c.get("sourceLongitudinalMeters"))
	var src = world.pointAtMeter.call(meter + c.get("sourceLongitudinalMeters"), side * (ahead.w + c.get("sourceLateralMeters") * Cfg.CAMP_M))
	var sx = src.x
	var sy = SOURCE_HEIGHT
	var sz = src.z
	var dx = Rig.camera.position.x - sx
	var dz = Rig.camera.position.z - sz
	var d = Kit.or_(Kit.hypot(dx, dz), 1.0)
	var g = t.get("mortarGravity")
	var rise_cap = 0.5 * g * pow(t.get("mortarMaxSec") * 0.45, 2.0)
	var rise = minf(rise_cap, maxf(t.get("mortarApexMeters") * Cfg.CAMP_M, d * t.get("mortarApexRatio")))
	var apex_y = maxf(sy, LAND_Y) + rise
	var t_up = sqrt(2.0 * (apex_y - sy) / g)
	var t_down = sqrt(2.0 * (apex_y - LAND_Y) / g)
	var flight = t_up + t_down
	m.active = true
	shots += 1.0
	m.serial = shots
	m.vx = dx / flight
	m.vz = dz / flight
	m.vy = g * t_up
	m.g = g
	m.tLeft = flight
	m.life = t.get("mortarMaxSec")
	m.locked = false
	m.targetX = Rig.camera.position.x
	m.targetZ = Rig.camera.position.z
	m.shell.position = Vector3(sx, sy, sz)
	m.shell.visible = true
	m.marker.position = Vector3(m.get("targetX"), GROUND_Y + 0.42, m.get("targetZ"))
	m.marker.visible = true
	m.marker.scale = Vector3.ONE * 1.0
	m.lock.position = Vector3(m.get("targetX"), GROUND_Y + 0.46, m.get("targetZ"))
	m.lock.visible = false
	m.lock.scale = Vector3.ONE * 1.0
	Sfx.play_sfx(Sfx.sfx_tank_mortar, 0.68)
	Fx.spawn_ground_puff(sx, sz, Palette.PAL.concrete, 4.0, sy)
	return true


static func detonate(m):
	var c = cfg()
	var x = m.get("shell").position.x
	var z = m.get("shell").position.z
	Sfx.stop_loop_sfx(m.get("snd"))
	m.snd = null
	blast_origins.append({x = x, z = z, ttl = 0.25})
	Robots.queue_boom(x, LAND_Y + 4.5, z, stage11_forest_mortar_blast_radius(), true, c.get("playerDamage"), c.get("robotDamage"), Sfx.sfx_tank_blast)
	impacts += 1.0
	last_impact = {
		serial = m.get("serial"), x = x, y = LAND_Y, z = z, targetX = m.get("targetX"),
		targetZ = m.get("targetZ"), radius = stage11_forest_mortar_blast_radius(),
		playerDamage = c.get("playerDamage"), robotDamage = c.get("robotDamage"), locked = m.get("locked"),
	}
	Rig.add_cam_shake(5.5)
	deactivate(m)


static func stage11_forest_mortar_in_zone(meter):
	var c = cfg()
	return meter >= c.get("startMeter", NAN) and meter <= maxf(c.get("startMeter"), c.get("endMeter"))


static func update_stage11_forest_mortar(dt, context = {}):
	clock += dt
	for i in range(blast_origins.size() - 1, -1, -1):
		blast_origins[i].ttl -= dt
		if blast_origins[i].get("ttl") <= 0.0:
			blast_origins.remove_at(i)
	var c = cfg()
	var meter = world.meterAt.call(Rig.camera.position.x, Rig.camera.position.z)
	var in_zone = not (not context.get("live")) and stage11_forest_mortar_in_zone(meter)
	if not armed and in_zone:
		armed = true
		timer = c.get("intervalSec")
		if not announced:
			announced = true
			Dom.show_stage_msg("HOSTILE MORTAR FIRE — KEEP MOVING", 4200.0)
	if armed and in_zone:
		timer -= dt
		while timer <= 0.0:
			launch()
			timer += c.get("intervalSec")
	elif armed and not in_zone:
		timer = c.get("intervalSec")
	for m in pool:
		if not m.get("active"):
			continue
		m.tLeft -= dt
		m.life -= dt
		if not m.get("locked"):
			m.targetX = Rig.camera.position.x
			m.targetZ = Rig.camera.position.z
			var remain = maxf(0.03, m.get("tLeft"))
			m.vx = (m.get("targetX") - m.get("shell").position.x) / remain
			m.vz = (m.get("targetZ") - m.get("shell").position.z) / remain
			if m.get("tLeft", NAN) <= c.get("lockSec", NAN):
				m.locked = true
				m.lock.visible = true
		m.marker.position = Vector3(m.get("targetX"), GROUND_Y + 0.42, m.get("targetZ"))
		m.lock.position = Vector3(m.get("targetX"), GROUND_Y + 0.46, m.get("targetZ"))
		m.marker.scale = Vector3.ONE * (1.0 + sin(clock * 10.0 + m.get("serial")) * 0.08)
		if m.get("locked"):
			m.lock.scale = Vector3.ONE * (1.0 + (1.0 - maxf(0.0, m.get("tLeft")) / maxf(0.01, c.get("lockSec"))) * 0.8)
		m.vy -= m.g * dt
		m.shell.position.x += m.get("vx") * dt
		m.shell.position.y += m.get("vy") * dt
		m.shell.position.z += m.get("vz") * dt
		shell_vel = Vector3(m.get("vx"), m.get("vy"), m.get("vz"))
		if shell_vel.length() > 0.001:
			shell_vel = shell_vel.normalized()
			m.shell.quaternion = Quaternion(MORTAR_UP, shell_vel)
		if m.get("tLeft", NAN) <= c.get("incomingSec", NAN) and not m.get("snd"):
			m.snd = Sfx.play_sfx(Sfx.sfx_tank_incoming, 0.62)
		if m.get("vy", NAN) < 0.0 and m.get("shell").position.y <= LAND_Y or m.get("life", NAN) <= 0.0:
			detonate(m)
