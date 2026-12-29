extends RefCounted

# port dari src/entities/tank.js

const Achv = preload("res://src/game/engine/achv.gd")
const Cfg = preload("res://src/game/engine/cfg.gd")
const Dom = preload("res://src/game/engine/dom.gd")
const Fx = preload("res://src/game/engine/fx.gd")
const Game = preload("res://src/game/rules/core/game.gd")
const Geo = preload("res://src/game/engine/geo.gd")
const Gore = preload("res://src/game/rules/entities/gore.gd")
const Grp = preload("res://src/game/engine/grp.gd")
const Hud = preload("res://src/game/engine/hud.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Msh = preload("res://src/game/engine/msh.gd")
const Mth = preload("res://src/game/rules/core/mth.gd")
const Mtl = preload("res://src/game/engine/mtl.gd")
const Palette = preload("res://src/game/engine/palette_.gd")
const Rig = preload("res://src/game/engine/rig.gd")
const Robots = preload("res://src/game/rules/entities/robots.gd")
const Sfx = preload("res://src/game/engine/sfx.gd")
const St = preload("res://src/game/rules/core/st.gd")
const Tex = preload("res://src/game/engine/tex.gd")
const TimeScale = preload("res://src/game/rules/core/time_scale.gd")

const HIT_TINT := 0.1
const HIT_FLASH_SEC := 0.15
const TANK_SCALE := 0.7
const TANK_FLUID := 0x141210
const INCOMING_SEC := 1.2
const ZAP_SEGS := 9.0
const DEATH_COOK_SEC := 0.65
const TURRET_GRAV := 150.0
const TURRET_VY := 86.0
const TURRET_VSIDE := 23.0
const TURRET_REST_Y := 7.5
const TURRET_BOUNCES := 1.0
const WRECK_BURN_SEC := 3.2
const CHAR_HEX := 0x20211c
const WRECK_TILT := 0.06

static var _wp = null
static var _UP = null
static var _vv = null
static var MSHELL = null
static var ZAP = null
static var _za = null
static var DEFLECT_STEPS = null


static func _boot():
	_wp = Vector3()
	_UP = Vector3(0.0, 1.0, 0.0)
	_vv = Vector3()
	MSHELL = null
	ZAP = null
	_za = Vector3()
	DEFLECT_STEPS = [0.0, 0.17, -0.17, 0.35, -0.35, 0.52, -0.52, 0.7, -0.7, 0.9, -0.9, 1.1, -1.1, 1.35, -1.35]


static func mortar_shell():
	if MSHELL == null:
		MSHELL = {
			body = Geo.cylinder(1.15, 1.02, 2.4, 14.0), nose = Geo.cone(1.15, 1.8, 14.0),
			tail = Geo.cone(1.02, 1.5, 14.0), boom = Geo.cylinder(0.34, 0.34, 1.7, 8.0),
			fuze = Geo.cylinder(0.24, 0.34, 0.85, 8.0), fin = Geo.box(0.08, 1.25, 1.15),
			olive = Mtl.lambert({color = 0x40492a, emissive = 0x3a1e00, emissiveIntensity = Palette.EMISSIVE_MAX}),
			steel = Mtl.lambert({color = 0x9aa0a8}),
			brass = Mtl.lambert({color = 0xb8923e, emissive = 0x2a1800, emissiveIntensity = Palette.EMISSIVE_MAX}),
		}
	var s = MSHELL
	var g = Grp.new()
	var put = func(geo, mat, y, rx = null):
		var m = Msh.new(geo, mat)
		m.position.y = y
		if rx:
			m.rotation.x = rx
		g.add(m)
		return m
	put.call(s.get("body"), s.get("olive"), 0.6)
	put.call(s.get("nose"), s.get("olive"), 2.65)
	put.call(s.get("tail"), s.get("olive"), -1.35, PI)
	put.call(s.get("boom"), s.get("steel"), -2.7)
	put.call(s.get("fuze"), s.get("brass"), 3.75)
	for i in 4:
		var a = i * PI / 2.0
		var f = Msh.new(s.get("fin"), s.get("steel"))
		f.position = Vector3(sin(a) * 0.9, -3.0, cos(a) * 0.9)
		f.rotation.y = a
		g.add(f)
	return g


static func zap_pool():
	if ZAP == null:
		var mat = Mtl.basic({color = 0x9fe2ff, transparent = true, opacity = 0.9, toneMapped = false})
		var geo = Geo.box(0.55, 1.0, 0.55)
		var grp = Grp.new()
		grp.visible = false
		var segs = []
		for i in Kit.count(ZAP_SEGS):
			var m = Msh.new(geo, mat)
			segs.append(m)
			grp.add(m)
		ZAP = {grp = grp, segs = segs, mat = mat, inScene = false}
	if not ZAP.get("inScene"):
		Rig.scene.add(ZAP.get("grp"))
		ZAP.inScene = true
	return ZAP


static func lay_zap(ax, ay, az, bx, by, bz):
	var z = zap_pool()
	var px = ax
	var py = ay
	var pz = az
	for i in Kit.count(ZAP_SEGS):
		var t = (i + 1.0) / ZAP_SEGS
		var env = sin(PI * t) * 6.0
		var nx = ax + (bx - ax) * t + ((Kit.rnd() - 0.5) * env if i < ZAP_SEGS - 1.0 else 0.0)
		var ny = ay + (by - ay) * t + ((Kit.rnd() - 0.5) * env if i < ZAP_SEGS - 1.0 else 0.0)
		var nz = az + (bz - az) * t + ((Kit.rnd() - 0.5) * env if i < ZAP_SEGS - 1.0 else 0.0)
		var m = z.get("segs")[i]
		_za = Vector3(nx - px, ny - py, nz - pz)
		var len_ = Kit.or_(_za.length(), 0.001)
		m.position = Vector3((px + nx) / 2.0, (py + ny) / 2.0, (pz + nz) / 2.0)
		m.scale = Vector3(1.0, len_, 1.0)
		_za = _za.normalized()
		m.quaternion = Quaternion(_UP, _za)
		px = nx
		py = ny
		pz = nz
	z.grp.visible = true
	z.mat.opacity = 0.5 + Kit.rnd() * 0.5


static func hide_zap():
	if ZAP != null:
		ZAP.grp.visible = false


static func build_tank_mesh():
	Tex.ground_off()
	var group = Grp.new()
	var paint_mats = []
	var armor = Mtl.lambert({color = 0x474d41})
	var armor_dk = Mtl.lambert({color = 0x363b33})
	var panel_a = Mtl.lambert({color = 0x2f353b})
	var panel_b = Mtl.lambert({color = 0x3d444c})
	var steel = Mtl.lambert({color = 0x71757d})
	var gun = Mtl.lambert({color = 0x1f2226})
	var track = Mtl.lambert({color = 0x34363a})
	var rubber = Mtl.lambert({color = 0x161618})
	var glass = Mtl.lambert({color = 0x120404, emissive = 0x661010})
	paint_mats.append_array([armor, armor_dk, panel_a, panel_b])
	var mk = func(g, m, x, y, z, parent, rx = null, ry = null, rz = null, no_shadow = null):
		var b = Msh.new(g, m)
		b.position = Vector3(x, y, z)
		if rx:
			b.rotation.x = rx
		if ry:
			b.rotation.y = ry
		if rz:
			b.rotation.z = rz
		if not no_shadow:
			b.cast_shadow = true
			b.receive_shadow = true
		parent.add(b)
		return b
	var lat = func(r1, r2, h, seg):
		var g = Geo.cylinder(r1, r2, h, seg)
		g.rotate_x(PI / 2.0)
		return g
	mk.call(Geo.box(52.0, 8.0, 26.0), armor_dk, 1.0, 8.0, 0.0, group)
	var tire_geo = Geo.cylinder(6.0, 6.0, 5.4, 16.0)
	tire_geo.rotate_z(PI / 2.0)
	var hub_geo = Geo.cylinder(2.0, 2.0, 5.8, 10.0)
	hub_geo.rotate_z(PI / 2.0)
	var tracks = []
	var wheels = []
	for side in [-1.0, 1.0]:
		var zc = side * 13.5
		tracks.append(mk.call(Geo.box(56.0, 10.0, 9.0), track, 1.0, 5.5, zc, group))
		var skirt = mk.call(Geo.box(54.0, 8.0, 1.6), panel_a, 1.0, 13.0, zc + side * 4.6, group)
		skirt.rotation.x = side * 0.14
		mk.call(Geo.box(50.0, 3.5, 8.6), track, 1.0, 15.5, zc, group, 0.0, 0.0, 0.0, true)
		mk.call(lat.call(6.6, 6.6, 6.0, 12.0), track, -27.5, 6.5, zc, group)
		mk.call(lat.call(6.6, 6.6, 6.0, 12.0), track, 29.5, 6.5, zc, group)
		mk.call(lat.call(3.0, 3.0, 6.4, 8.0), steel, -27.5, 6.5, zc, group, 0.0, 0.0, 0.0, true)
		mk.call(lat.call(3.0, 3.0, 6.4, 8.0), steel, 29.5, 6.5, zc, group, 0.0, 0.0, 0.0, true)
		var wx = -21.0
		while wx <= 23.0:
			var ww = Grp.new()
			ww.position = Vector3(wx, 6.0, zc)
			ww.rotation.y = PI / 2.0
			group.add(ww)
			var wheel = Grp.new()
			ww.add(wheel)
			mk.call(tire_geo, rubber, 0.0, 0.0, 0.0, wheel, 0.0, 0.0, 0.0, true)
			mk.call(hub_geo, steel, 0.0, 0.0, 0.0, wheel, 0.0, 0.0, 0.0, true)
			wheels.append(wheel)
			wx += 6.2
		mk.call(Geo.box(15.0, 1.2, 10.4), panel_b, -24.0, 19.6, zc, group, 0.0, 0.0, -0.16)
		mk.call(Geo.box(15.0, 1.2, 10.4), panel_b, 25.0, 19.6, zc, group, 0.0, 0.0, 0.16)
	mk.call(Geo.box(50.0, 10.0, 30.0), armor, 1.0, 16.5, 0.0, group)
	for side in [-1.0, 1.0]:
		var p = mk.call(Geo.box(46.0, 11.0, 4.0), panel_b, 1.0, 16.0, side * 16.4, group)
		p.rotation.x = -side * 0.38
	mk.call(Geo.box(50.0, 1.2, 33.0), armor_dk, 1.0, 21.9, 0.0, group, 0.0, 0.0, 0.0, true)
	mk.call(Geo.box(10.0, 11.0, 33.0), armor, -25.0, 15.5, 0.0, group, 0.0, 0.0, 0.42)
	mk.call(Geo.box(4.0, 12.0, 30.0), armor_dk, -26.8, 9.5, 0.0, group, 0.0, 0.0, 0.1)
	mk.call(Geo.box(8.0, 1.2, 30.0), panel_a, -21.5, 21.2, 0.0, group, 0.0, 0.0, 0.1, true)
	mk.call(Geo.box(0.9, 1.4, 24.0), glass, -28.4, 18.6, 0.0, group, 0.0, 0.0, 0.42, true)
	mk.call(Geo.box(0.8, 1.0, 4.5), glass, -29.2, 14.5, 10.0, group, 0.0, 0.0, 0.1, true)
	mk.call(Geo.box(0.8, 1.0, 4.5), glass, -29.2, 14.5, -10.0, group, 0.0, 0.0, 0.1, true)
	mk.call(Geo.box(15.0, 1.4, 28.0), armor_dk, 22.0, 22.4, 0.0, group)
	var gz = -9.0
	while gz <= 9.0:
		mk.call(Geo.box(12.0, 0.8, 2.6), gun, 22.0, 23.2, gz, group, 0.0, 0.0, 0.0, true)
		gz += 4.4
	mk.call(Geo.box(3.0, 13.0, 30.0), armor, 28.7, 15.5, 0.0, group, 0.0, 0.0, -0.12)
	for ez in [-9.5, 9.5]:
		mk.call(Geo.box(4.5, 5.0, 7.5), gun, 29.6, 17.5, ez, group)
		mk.call(Geo.box(1.2, 3.2, 6.0), Mtl.basic({color = 0x070707}), 31.6, 17.5, ez, group, 0.0, 0.0, 0.0, true)
	var turret = Grp.new()
	turret.position = Vector3(3.0, 21.0, 0.0)
	group.add(turret)
	mk.call(Geo.cylinder(14.5, 15.0, 2.0, 20.0), armor_dk, 0.0, 0.5, -1.0, turret, 0.0, 0.0, 0.0, true)
	mk.call(Geo.box(22.0, 9.0, 22.0), armor, 0.0, 5.5, -2.0, turret)
	for side in [-1.0, 1.0]:
		var cheek = mk.call(Geo.box(4.0, 10.0, 21.0), panel_a, side * 12.0, 5.0, -2.0, turret)
		cheek.rotation.z = side * 0.3
	mk.call(Geo.box(20.0, 1.0, 20.0), armor_dk, 0.0, 10.4, -2.0, turret, 0.0, 0.0, 0.0, true)
	mk.call(Geo.box(18.0, 8.0, 4.0), armor, 0.0, 5.5, 10.5, turret, 0.12, 0.0, 0.0)
	mk.call(Geo.box(11.0, 7.0, 5.0), gun, 0.0, 5.5, 14.0, turret)
	mk.call(Geo.box(8.0, 0.9, 0.6), glass, -3.0, 9.2, 12.6, turret, 0.12, 0.0, 0.0, true)
	var bore = Mtl.basic({color = 0x070707})
	mk.call(Geo.box(6.5, 6.5, 11.0), gun, 0.0, 5.5, 19.5, turret)
	mk.call(lat.call(1.35, 1.5, 27.0, 12.0), gun, 0.0, 5.5, 36.0, turret)
	mk.call(Geo.box(1.0, 2.8, 26.0), panel_b, 0.0, 5.5, 36.5, turret, 0.0, 0.0, 0.0, true)
	for rz in [26.5, 32.5, 38.5, 44.5]:
		mk.call(lat.call(2.4, 2.4, 1.1, 10.0), steel, 0.0, 5.5, rz, turret, 0.0, 0.0, 0.0, true)
	mk.call(Geo.box(3.6, 3.6, 4.4), gun, 0.0, 5.5, 51.0, turret)
	mk.call(lat.call(1.05, 1.05, 2.4, 12.0), bore, 0.0, 5.5, 52.4, turret, 0.0, 0.0, 0.0, true)
	mk.call(Geo.box(2.4, 2.4, 5.2), gun, 3.6, 5.6, 16.4, turret, 0.0, 0.0, 0.0, true)
	mk.call(lat.call(0.6, 0.6, 10.0, 8.0), gun, 3.6, 5.6, 22.0, turret, 0.0, 0.0, 0.0, true)
	mk.call(Geo.box(1.6, 1.6, 1.4), gun, 3.6, 5.6, 26.6, turret, 0.0, 0.0, 0.0, true)
	var mg_muzzle = Grp.new()
	mg_muzzle.position = Vector3(3.6, 5.6, 27.5)
	turret.add(mg_muzzle)
	var cannon_muzzle = Grp.new()
	cannon_muzzle.position = Vector3(0.0, 5.5, 53.6)
	turret.add(cannon_muzzle)
	var cannon_flash = Msh.new(St.GEO.get("explosion"), Mtl.basic({color = 0xffd070, transparent = true, opacity = 0.0, toneMapped = false}))
	cannon_flash.scale = Vector3.ONE * 3.5
	cannon_flash.position = cannon_muzzle.position
	turret.add(cannon_flash)
	mk.call(Geo.cylinder(2.2, 2.8, 4.6, 10.0), armor, -6.5, 12.4, -6.0, turret)
	mk.call(Geo.cylinder(2.5, 2.5, 1.0, 10.0), gun, -6.5, 15.0, -6.0, turret, 0.0, 0.0, 0.0, true)
	mk.call(Geo.box(1.0, 0.9, 4.6), glass, -6.5, 13.4, -6.0, turret, 0.0, 0.0, 0.0, true)
	mk.call(Geo.box(4.6, 0.9, 1.0), glass, -6.5, 13.4, -6.0, turret, 0.0, 0.0, 0.0, true)
	mk.call(Geo.box(0.5, 7.0, 3.4), panel_b, -10.5, 14.0, -9.0, turret, 0.0, 0.4, 0.0, true)
	mk.call(Geo.cylinder(0.18, 0.18, 14.0, 5.0), gun, -10.0, 15.0, -7.0, turret, 0.0, 0.0, 0.0, true)
	mk.call(Geo.box(16.0, 6.0, 5.0), armor_dk, 0.0, 4.5, -14.5, turret, -0.14, 0.0, 0.0)
	mk.call(Geo.box(7.0, 5.0, 7.0), armor_dk, 0.0, 9.0, -6.0, turret)
	mk.call(Geo.box(5.4, 4.0, 5.4), panel_a, 0.0, 11.5, -4.6, turret, 0.6, 0.0, 0.0, true)
	mk.call(Geo.cylinder(2.4, 2.7, 13.0, 10.0), gun, 0.0, 13.0, -2.5, turret, 0.6, 0.0, 0.0)
	mk.call(Geo.box(4.6, 1.2, 4.6), track, 0.0, 16.4, 0.6, turret, 0.6, 0.0, 0.0, true)
	var mortar_muzzle = Grp.new()
	mortar_muzzle.position = Vector3(0.0, 18.2, 1.4)
	turret.add(mortar_muzzle)
	var mortar_glow = Msh.new(St.GEO.get("explosion"), Mtl.basic({color = 0xff7a3a, transparent = true, opacity = 0.0, toneMapped = false}))
	mortar_glow.scale = Vector3.ONE * 2.4
	mortar_glow.position = mortar_muzzle.position
	turret.add(mortar_glow)
	var accent = func(m, w, h, d, x, y, z, parent, ry = null): return mk.call(Geo.box(w, h, d), m, x, y, z, parent, 0.0, ry, 0.0, true)
	accent.call(panel_a, 15.0, 0.4, 11.0, -7.0, 22.1, 6.0, group)
	accent.call(panel_b, 12.0, 0.4, 9.0, 15.0, 22.1, -6.0, group)
	accent.call(panel_a, 14.0, 5.0, 0.5, -4.0, 16.5, 15.3, group)
	accent.call(panel_b, 8.0, 4.0, 0.5, 14.0, 15.5, 15.3, group)
	accent.call(panel_b, 8.0, 4.5, 0.4, 5.0, 5.5, 9.4, turret)
	group.scale = Vector3.ONE * TANK_SCALE
	Tex.ground_on()
	return {
		group = group, turret = turret, tracks = tracks, wheels = wheels, mgMuzzle = mg_muzzle,
		cannonMuzzle = cannon_muzzle, mortarMuzzle = mortar_muzzle, cannonFlash = cannon_flash,
		mortarGlow = mortar_glow, paintMats = paint_mats, sensorMat = glass,
		paintBase = paint_mats.map(func(m): return Kit.get_hex(m.get("color"))),
	}


static func spawn_tank(_p1):
	var home_x = _p1.get("homeX")
	var home_z = _p1.get("homeZ")
	var wall_x = _p1.get("wallX")
	var face_x = _p1.get("faceX")
	var arena = _p1.get("arena")
	var avoid = _p1.get("avoid")
	var parts = build_tank_mesh()
	var start_x = home_x + 160.0
	parts.group.position = Vector3(start_x, 0.0, home_z)
	Rig.scene.add(parts.get("group"))
	var b = Cfg.data.campaign.bosses.tank
	return {
		parts = parts, homeX = home_x, homeZ = home_z, wallX = wall_x if wall_x != null else home_x + 108.0,
		faceX = face_x if face_x != null else home_x - 300.0, hp = b.get("hp"), maxHp = b.get("hp"),
		score = b.get("score"), phase = "spawn", spawnT = 0.0, wallSmashed = false, dead = false,
		deathT = 0.0, hitT = 0.0, deathPhase = null, turretFly = null, blowT = 0.0, charK = 0.0,
		deathX = 0.0, deathZ = 0.0, deathFxT = 0.0, burnT = 0.0, attackIdx = -1.0, cd = 1.4, aiming = false,
		blastPending = false, pendingId = 0.0, mgLeft = 0.0, mgTimer = 0.0, mortarLeft = 0.0,
		mortarTimer = 0.0, shockFxT = 0.0, shockSfxT = 0.0, idleZapT = 1.5, moveT = 0.0, moveSnd = null,
		turretT = 0.0, turretSnd = null, shells = [], mortars = [],
		turretYaw = atan2((face_x if face_x != null else home_x - 300.0) - home_x, 0.0), hullYaw = 0.0,
		arena = Kit.or_(arena, null), avoid = Kit.or_(avoid, null), chargeDirX = 0.0, chargeDirZ = 0.0,
		awayLeft = 0.0, awayTimer = 0.0, wasInside = true, holdT = 0.0, trackPhase = 0.0, chargeK = 0.0,
		onWallSmash = null,
	}


static func dispose_tank(tank):
	if not tank or not Kit.truthy(tank.get("parts")):
		return
	hide_zap()
	stop_tank_audio(tank)
	for s in tank.get("shells"):
		Rig.scene.remove(s.get("mesh"))
	for m in tank.get("mortars"):
		Sfx.stop_loop_sfx(m.get("snd"))
		Rig.scene.remove(m.get("mesh"))
	var dispose = func(root):
		var _fn1 = func(o):
			if o.get("isMesh") and Kit.g(o, "material") != null and o.get("material").get("dispose"):
				o.get("material").dispose()
		return root.traverse(_fn1)
	var tur = tank.get("parts").get("turret")
	if tur and not Kit.same(tur.get("parent"), tank.get("parts").get("group")):
		dispose.call(tur)
		Rig.scene.remove(tur)
	dispose.call(tank.get("parts").get("group"))
	Rig.scene.remove(tank.get("parts").get("group"))
	tank.turretFly = null
	tank.parts = null


static func tank_moving_tick(tank):
	tank.moveT = 0.15


static func update_tank_audio(tank, dt):
	if tank.get("moveT", NAN) > 0.0:
		tank.moveT -= dt
		if not Kit.truthy(tank.get("moveSnd")):
			tank.moveSnd = Sfx.play_loop_sfx(Sfx.sfx_tank_move, 0.55)
	elif Kit.truthy(tank.get("moveSnd")):
		Sfx.stop_loop_sfx(tank.get("moveSnd"))
		tank.moveSnd = null
	if tank.get("turretT", NAN) > 0.0:
		tank.turretT -= dt
		if not Kit.truthy(tank.get("turretSnd")):
			tank.turretSnd = Sfx.play_loop_sfx(Sfx.sfx_tank_turret, 0.3)
	elif Kit.truthy(tank.get("turretSnd")):
		Sfx.stop_loop_sfx(tank.get("turretSnd"))
		tank.turretSnd = null


static func stop_tank_audio(tank):
	if Kit.truthy(tank.get("moveSnd")):
		Sfx.stop_loop_sfx(tank.get("moveSnd"))
		tank.moveSnd = null
	if Kit.truthy(tank.get("turretSnd")):
		Sfx.stop_loop_sfx(tank.get("turretSnd"))
		tank.turretSnd = null
	tank.moveT = 0.0
	tank.turretT = 0.0


static func aim_yaw(tank, tx, tz):
	return atan2(tx - tank.get("parts").get("group").position.x, tz - tank.get("parts").get("group").position.z)


static func update_tank(tank, dt):
	if not tank or not Kit.truthy(tank.get("parts")):
		return
	var step_ = dt * 60.0
	var p = tank.get("parts")
	update_shells(tank, dt, step_)
	update_mortars(tank, dt, step_)
	if tank.get("dead"):
		update_death(tank, dt)
		return
	if tank.get("hp", NAN) <= 0.0:
		kill_tank(tank)
		return
	update_tank_audio(tank, dt)
	if tank.get("phase") == "cine":
		return
	if tank.get("hitT", NAN) > 0.0:
		tank.hitT = maxf(0.0, tank.get("hitT") - dt / HIT_FLASH_SEC)
		apply_hit_flash(tank, tank.get("hitT"))
	update_shock(tank, dt)
	if tank.get("phase") == "spawn":
		tank.spawnT += dt
		var dur = Kit.or_(Cfg.data.campaign.bosses.tank.get("spawnRollSec"), 2.4)
		var k = clampf(float(tank.get("spawnT")) / dur, 0.0, 1.0)
		var ease_ = 1.0 - pow(1.0 - k, 2.0)
		var start_x = tank.get("homeX") + 160.0
		p.group.position.x = start_x + (tank.get("homeX") - start_x) * ease_
		tank.trackPhase += dt * 8.0
		spin_tracks(p, tank.get("trackPhase"))
		tank_moving_tick(tank)
		Rig.add_cam_shake(0.7)
		if Kit.rnd() < 0.6:
			Fx.spawn_ground_puff(p.get("group").position.x + 22.0, p.get("group").position.z + (Kit.rnd() - 0.5) * 20.0, 0x6b6252, 5.0 + Kit.rnd() * 4.0, 3.0)
		if not tank.get("wallSmashed") and p.get("group").position.x <= tank.get("wallX", NAN):
			tank.wallSmashed = true
			smash_wall(tank)
		p.turret.rotation.y = aim_yaw(tank, tank.get("faceX"), tank.get("homeZ"))
		if k >= 1.0:
			tank.phase = "battle"
			tank.spawnT = 0.0
		return
	var t = Cfg.data.campaign.bosses.tank
	var want = aim_yaw(tank, Rig.camera.position.x, Rig.camera.position.z)
	var prev_turret_yaw = tank.get("turretYaw")
	tank.turretYaw = turn_angle(tank.get("turretYaw"), want, 2.2 * dt)
	if absf(tank.get("turretYaw") - prev_turret_yaw) > 0.004:
		tank.turretT = 0.12
	p.turret.rotation.y = tank.get("turretYaw") - tank.get("hullYaw")
	p.cannonFlash.material.opacity *= 0.82
	p.mortarGlow.material.opacity *= 0.9
	tank_bullet_hits(tank)
	if tank.get("dead"):
		return
	if tank.get("holdT", NAN) > 0.0:
		tank.holdT -= dt
	if tank.get("phase") == "turn":
		var gx = p.get("group").position.x
		var gz = p.get("group").position.z
		var bx = Rig.camera.position.x - gx
		var bz = Rig.camera.position.z - gz
		var bd = Kit.or_(Kit.hypot(bx, bz), 1.0)
		bx /= float(bd)
		bz /= float(bd)
		var dir = deflect_dir(tank, bx, bz, func(dx = null, dz = null): return [gx, gz, gx + dx * 1200.0, gz + dz * 1200.0])
		var want_hull = atan2(dir.z, -dir.x)
		tank.hullYaw = turn_angle(tank.get("hullYaw"), want_hull, Kit.or_(t.get("hullTurnRadPerSec"), 1.6) * dt)
		p.group.rotation.y = tank.get("hullYaw")
		tank.trackPhase += dt * 6.0
		spin_tracks(p, tank.get("trackPhase"))
		tank_moving_tick(tank)
		if tank.get("hullYaw") == want_hull:
			tank.chargeDirX = -cos(tank.get("hullYaw"))
			tank.chargeDirZ = sin(tank.get("hullYaw"))
			tank.wasInside = in_arena(tank, 0.0)
			tank.phase = "chargeOut"
		return
	if tank.get("phase") == "chargeOut":
		charge_move(tank, dt)
		if not in_arena(tank, Kit.or_(t.get("chargeOutMargin"), 180.0)):
			tank.phase = "away"
			tank.awayLeft = Kit.or_(t.get("awayMortarShots"), 10.0)
			tank.awayTimer = 0.6
		return
	if tank.get("phase") == "away":
		tank.awayTimer -= dt
		if tank.get("awayTimer", NAN) <= 0.0 and tank.get("holdT", NAN) <= 0.0:
			if tank.get("awayLeft", NAN) > 0.0:
				fire_mortar(tank)
				tank.awayLeft -= 1.0
				tank.awayTimer = Kit.or_(t.get("awayMortarGapSec"), 0.7)
			else:
				begin_charge_back(tank)
		return
	if tank.get("phase") == "chargeBack":
		charge_move(tank, dt)
		var rx = tank.get("homeX") - p.get("group").position.x
		var rz = tank.get("homeZ") - p.get("group").position.z
		if rx * tank.get("chargeDirX") + rz * tank.get("chargeDirZ") <= 0.0:
			p.group.position.x = tank.get("homeX")
			p.group.position.z = tank.get("homeZ")
			tank.phase = "straighten"
		return
	if tank.get("phase") == "straighten":
		tank.hullYaw = turn_angle(tank.get("hullYaw"), 0.0, Kit.or_(t.get("hullTurnRadPerSec"), 1.6) * dt)
		p.group.rotation.y = tank.get("hullYaw")
		tank.trackPhase += dt * 6.0
		spin_tracks(p, tank.get("trackPhase"))
		tank_moving_tick(tank)
		if tank.get("hullYaw") == 0.0:
			tank.phase = "battle"
			tank.cd = gap_for(tank)
			tank.attackIdx = -1.0
		return
	if tank.get("holdT", NAN) > 0.0:
		return
	if tank.get("mgLeft", NAN) > 0.0:
		tank.mgTimer -= dt
		if tank.get("mgTimer", NAN) <= 0.0:
			fire_mg(tank)
			tank.mgLeft -= 1.0
			tank.mgTimer = Kit.or_(Cfg.data.campaign.bosses.tank.get("mgIntervalSec"), 0.12)
			if tank.get("mgLeft", NAN) <= 0.0:
				tank.cd = gap_for(tank)
				tank.aiming = false
		return
	if tank.get("mortarLeft", NAN) > 0.0:
		tank.mortarTimer -= dt
		if tank.get("mortarTimer", NAN) <= 0.0:
			fire_mortar(tank)
			tank.mortarLeft -= 1.0
			tank.mortarTimer = Kit.or_(Cfg.data.campaign.bosses.tank.get("mortarBurstGapSec"), 0.5)
		return
	if tank.get("blastPending"):
		return
	tank.cd -= dt
	var aim_sec = Kit.or_(Cfg.data.campaign.bosses.tank.get("aimSec"), 1.1)
	var next_idx = fmod(tank.get("attackIdx") + 1.0, 3.0)
	var charging = tank.get("cd", NAN) <= aim_sec and tank.get("cd", NAN) > 0.0 and (next_idx == 0.0 or next_idx == 2.0)
	tank.chargeK += ((1.0 if charging else 0.0) - tank.get("chargeK")) * minf(1.0, dt * 10.0)
	apply_charge(tank, next_idx)
	if tank.get("cd", NAN) <= 0.0:
		if next_idx == 0.0 and tank.get("attackIdx") == 2.0 and Kit.truthy(tank.get("arena")) and tank.get("hp", NAN) < tank.get("maxHp") * Kit.or_(t.get("enrageHpFrac"), 0.5):
			tank.phase = "turn"
			return
		tank.attackIdx = next_idx
		launch_attack(tank)


static func deflect_dir(tank, base_x, base_z, mk_seg):
	if tank.get("avoid") == null:
		return {x = base_x, z = base_z}
	var r2 = (tank.get("avoid").r + 2.0) * (tank.get("avoid").r + 2.0)
	for a in DEFLECT_STEPS:
		var c = cos(a)
		var s = sin(a)
		var dx = base_x * c - base_z * s
		var dz = base_x * s + base_z * c
		var seg = mk_seg.call(dx, dz)
		if Mth.seg_point_dist2(seg[0], 0.0, seg[1], seg[2], 0.0, seg[3], tank.get("avoid").x, 0.0, tank.get("avoid").z) >= r2:
			return {x = dx, z = dz}
	return {x = base_x, z = base_z}


static func in_arena(tank, m):
	var a = tank.get("arena")
	if not Kit.truthy(a):
		return true
	return tank.get("parts").get("group").position.x >= a.get("x0") - m and tank.get("parts").get("group").position.x <= a.get("x1") + m and tank.get("parts").get("group").position.z >= a.get("z0") - m and tank.get("parts").get("group").position.z <= a.get("z1") + m


static func charge_move(tank, dt):
	var t = Cfg.data.campaign.bosses.tank
	var p = tank.get("parts")
	var spd = Cfg.data.player.speed * 60.0 * Kit.or_(t.get("chargeSpeedMul"), 1.0)
	p.group.position.x += tank.get("chargeDirX") * spd * dt
	p.group.position.z += tank.get("chargeDirZ") * spd * dt
	tank_moving_tick(tank)
	if tank.get("avoid") != null:
		var ax = p.get("group").position.x - tank.get("avoid").x
		var az = p.get("group").position.z - tank.get("avoid").z
		var ad = Kit.hypot(ax, az)
		if ad < tank.get("avoid").r and ad > 0.001:
			p.group.position.x = tank.get("avoid").x + ax / ad * tank.get("avoid").r
			p.group.position.z = tank.get("avoid").z + az / ad * tank.get("avoid").r
	tank.trackPhase += dt * 10.0
	spin_tracks(p, tank.get("trackPhase"))
	Rig.add_cam_shake(0.6)
	if Kit.rnd() < 0.5:
		Fx.spawn_ground_puff(p.get("group").position.x - tank.get("chargeDirX") * 26.0, p.get("group").position.z - tank.get("chargeDirZ") * 26.0, 0x6b6252, 4.0 + Kit.rnd() * 4.0, 3.0)
	var now = in_arena(tank, 0.0)
	if now != tank.get("wasInside"):
		tank.wasInside = now
		var x = p.get("group").position.x
		var z = p.get("group").position.z
		Gore.spawn_gibs(x, 20.0, z, 10.0, tank.get("chargeDirX"), tank.get("chargeDirZ"), 2.0, 0x8a8378, 0.4, TANK_FLUID)
		Fx.spawn_ground_puff(x, z, 0xcbbfa6, 10.0, 10.0)
		Rig.add_cam_shake(5.0)
		Sfx.play_sfx(Sfx.sfx_building_smash)


static func begin_charge_back(tank):
	var t = Cfg.data.campaign.bosses.tank
	var a = tank.get("arena")
	var p = tank.get("parts")
	var m = Kit.or_(t.get("chargeOutMargin"), 180.0)
	var bx = Rig.camera.position.x - tank.get("homeX")
	var bz = Rig.camera.position.z - tank.get("homeZ")
	var bd = Kit.hypot(bx, bz)
	if bd < 1.0:
		bx = -1.0
		bz = 0.0
	else:
		bx /= bd
		bz /= bd
	var extra = Mth.rand(0.0, 220.0)
	var exit_dist = func(ex, ez):
		var t_x = float(a.get("x1") + m - tank.get("homeX")) / ex if ex > 0.000001 else float(a.get("x0") - m - tank.get("homeX")) / ex if ex < -0.000001 else INF
		var t_z = float(a.get("z1") + m - tank.get("homeZ")) / ez if ez > 0.000001 else float(a.get("z0") - m - tank.get("homeZ")) / ez if ez < -0.000001 else INF
		return minf(t_x, t_z) + extra
	var _fn1 = func(dx = null, dz = null):
		var dd = exit_dist.call(-dx, -dz)
		return [tank.get("homeX") - dx * dd, tank.get("homeZ") - dz * dd, tank.get("homeX"), tank.get("homeZ")]
	var dir = deflect_dir(tank, bx, bz, _fn1)
	var dist = exit_dist.call(-dir.x, -dir.z)
	p.group.position.x = tank.get("homeX") - dir.x * dist
	p.group.position.z = tank.get("homeZ") - dir.z * dist
	tank.chargeDirX = dir.x
	tank.chargeDirZ = dir.z
	tank.hullYaw = atan2(dir.z, -dir.x)
	p.group.rotation.y = tank.get("hullYaw")
	tank.wasInside = false
	tank.phase = "chargeBack"


static func update_shock(tank, dt):
	var t = Cfg.data.campaign.bosses.tank
	var r = Kit.or_(t.get("shockRadiusMeters"), 0.0) * Cfg.CAMP_M
	var px = tank.get("parts").get("group").position.x
	var pz = tank.get("parts").get("group").position.z
	var dx = Rig.camera.position.x - px
	var dz = Rig.camera.position.z - pz
	var d = Kit.hypot(dx, dz)
	if r > 0.0 and d < r and St.player.get("hp", NAN) > 0.0 and not St.dodge_invuln:
		if not St.god_mode:
			if dt > 0.0:
				Achv.record_achievement_hit()
			St.player.hp -= Kit.or_(t.get("shockDps"), 10.0) * dt
			if St.player.get("hp", NAN) <= 0.0:
				St.player.hp = 0.0
				Game.start_player_death(dx, dz)
		var ux = dx / Kit.or_(d, 1.0)
		var uz = dz / Kit.or_(d, 1.0)
		lay_zap(px + ux * 20.0, 14.0, pz + uz * 20.0, Rig.camera.position.x, Rig.camera.position.y - 3.0, Rig.camera.position.z)
		tank.shockFxT -= dt
		if tank.get("shockFxT", NAN) <= 0.0:
			tank.shockFxT = 0.22
			Fx.spawn_blood_burst(Rig.camera.position.x, Rig.camera.position.y - 4.0, Rig.camera.position.z, ux, uz, 3.0, 0.7, 2.6, 0x9fe2ff)
			Dom.flash_damage()
			Dom.show_hit_dir(Robots.attacker_angle(px, pz))
			Rig.add_cam_shake(0.5)
		tank.shockSfxT -= dt
		if tank.get("shockSfxT", NAN) <= 0.0:
			tank.shockSfxT = 1.0
			Sfx.play_sfx(Sfx.sfx_hit_electric)
		tank.idleZapT = 0.6
		return
	tank.shockFxT = 0.0
	tank.shockSfxT = 0.0
	tank.idleZapT -= dt
	if tank.get("idleZapT", NAN) <= -0.12:
		tank.idleZapT = 0.9 + Kit.rnd() * 1.1
		hide_zap()
		return
	if tank.get("idleZapT", NAN) <= 0.0:
		var a = Kit.rnd() * 6.283
		var b = Kit.rnd() * 6.283
		lay_zap(px + sin(a) * 24.0, 8.0 + Kit.rnd() * 12.0, pz + cos(a) * 14.0, px + sin(b) * 24.0, 8.0 + Kit.rnd() * 12.0, pz + cos(b) * 14.0)
	else:
		hide_zap()


static func turn_angle(a, b, max_delta):
	var d = fmod(b - a, PI * 2.0)
	if d > PI:
		d -= PI * 2.0
	if d < -PI:
		d += PI * 2.0
	if absf(d) <= max_delta:
		return b
	return a + signf(d) * max_delta


static func spin_tracks(p, ph):
	for i in p.get("wheels").size():
		p.wheels[i].rotation.x = ph


static func smash_wall(tank):
	var wx = tank.get("wallX")
	var wz = tank.get("homeZ")
	Gore.spawn_gibs(wx, 22.0, wz, 12.0, -1.0, 0.0, 2.2, 0x8a8378, 0.4, TANK_FLUID)
	Gore.spawn_gibs(wx, 14.0, wz, 8.0, -0.6, 0.5, 1.6, 0x6f6a60, 0.4, TANK_FLUID)
	Fx.spawn_ground_puff(wx, wz, 0xcbbfa6, 12.0, 12.0)
	Fx.spawn_ground_puff(wx, wz + 14.0, 0xcbbfa6, 8.0, 8.0)
	Fx.spawn_ground_puff(wx, wz - 14.0, 0xcbbfa6, 8.0, 8.0)
	Rig.add_cam_shake(6.0)
	Sfx.play_sfx(Sfx.sfx_building_smash)
	if tank.get("onWallSmash") is Callable:
		tank.onWallSmash.call()


static func apply_charge(tank, idx):
	var p = tank.get("parts")
	var k = tank.get("chargeK")
	if idx == 0.0:
		p.cannonFlash.material.opacity = maxf(p.get("cannonFlash").get("material").get("opacity"), k * 0.5)
	elif idx == 2.0:
		p.mortarGlow.material.opacity = maxf(p.get("mortarGlow").get("material").get("opacity"), k * 0.9)


static func launch_attack(tank):
	tank.chargeK = 0.0
	var t = Cfg.data.campaign.bosses.tank
	if tank.get("attackIdx") == 0.0:
		fire_cannon(tank)
		tank.blastPending = true
	elif tank.get("attackIdx") == 1.0:
		tank.mgLeft = Kit.or_(t.get("mgBurst"), 10.0)
		tank.mgTimer = 0.0
		tank.aiming = true
	else:
		tank.mortarLeft = Kit.or_(t.get("mortarBurst"), 3.0)
		tank.mortarTimer = 0.0
		tank.blastPending = true


static func fire_cannon(tank):
	var p = tank.get("parts")
	_wp = p.get("cannonMuzzle").world_pos()
	var tx = Rig.camera.position.x
	var tz = Rig.camera.position.z
	var dx = tx - _wp.x
	var dz = tz - _wp.z
	var dist = Kit.or_(Kit.hypot(dx, dz), 1.0)
	var m = Msh.new(St.GEO.get("grenade"), Mtl.lambert({color = 0x2b2b2b, emissive = 0x552200}))
	m.scale = Vector3.ONE * 1.6
	m.position = _wp
	Rig.scene.add(m)
	tank.pendingId += 1.0
	tank.get("shells").append({
		mesh = m, dirx = dx / dist, dirz = dz / dist,
		speed = Kit.or_(Cfg.data.campaign.bosses.tank.get("cannonShellSpeed"), 7.0), tx = tx, tz = tz,
		travelled = 0.0, dist = dist, life = 220.0, id = tank.get("pendingId"),
	})
	p.cannonFlash.material.opacity = 1.0
	Sfx.play_sfx(Sfx.sfx_tank_cannon)
	Rig.add_cam_shake(2.4)


static func update_shells(tank, dt, step_):
	for i in range(tank.get("shells").size() - 1, -1, -1):
		var s = tank.get("shells")[i]
		var dpos = s.get("speed") * step_
		s.mesh.position.x += s.get("dirx") * dpos
		s.mesh.position.z += s.get("dirz") * dpos
		s.travelled += dpos
		s.life -= step_
		if s.get("travelled", NAN) >= s.get("dist", NAN) or s.get("life", NAN) <= 0.0:
			var r = Cfg.data.grenade.killRadius * Kit.or_(Cfg.data.campaign.bosses.tank.get("cannonBlastRatio"), 0.3)
			detonate(tank, s.get("mesh").position.x, s.get("mesh").position.z, r, Kit.or_(Cfg.data.campaign.bosses.tank.get("cannonDamage"), 50.0), s.get("id"))
			Rig.scene.remove(s.get("mesh"))
			tank.get("shells").remove_at(i)


static func fire_mg(tank):
	var p = tank.get("parts")
	_wp = p.get("mgMuzzle").world_pos()
	var dx = Rig.camera.position.x - _wp.x
	var dz = Rig.camera.position.z - _wp.z
	var d = Kit.or_(Kit.hypot(dx, dz), 1.0)
	var m = St.make_enemy_bullet_mesh(dx / d, dz / d)
	m.position = _wp
	Rig.scene.add(m)
	St.enemy_bullets.append({
		mesh = m, dir = Vector3(dx / d, 0.0, dz / d),
		speed = Kit.or_(Cfg.data.campaign.bosses.tank.get("mgBulletSpeed"), 4.0),
		life = Cfg.data.robot.rangedBulletLife,
		dmg = Kit.or_(Cfg.data.campaign.bosses.tank.get("mgDamage"), 5.0), monasDmg = 0.0, px = _wp.x,
		py = _wp.y, pz = _wp.z,
	})
	Sfx.play_sfx(Sfx.sfx_tank_mg)


static func fire_mortar(tank):
	var p = tank.get("parts")
	_wp = p.get("mortarMuzzle").world_pos()
	var t = Cfg.data.campaign.bosses.tank
	var sx = _wp.x
	var sy = _wp.y
	var sz = _wp.z
	var dx = Rig.camera.position.x - sx
	var dz = Rig.camera.position.z - sz
	var d = Kit.or_(Kit.hypot(dx, dz), 1.0)
	var g = Kit.or_(t.get("mortarGravity"), 90.0)
	var land_y = 5.0
	var rise_cap = 0.5 * g * pow(Kit.or_(t.get("mortarMaxSec"), 6.0) * 0.45, 2.0)
	var rise = minf(rise_cap, maxf(Kit.or_(t.get("mortarApexMeters"), 12.0) * Cfg.CAMP_M, d * Kit.or_(t.get("mortarApexRatio"), 0.25)))
	var apex_y = maxf(sy, land_y) + rise
	var t_up = sqrt(2.0 * (apex_y - sy) / g)
	var t_down = sqrt(2.0 * (apex_y - land_y) / g)
	var flight = t_up + t_down
	var vx = dx / flight
	var vz = dz / flight
	var vy = g * t_up
	var m = mortar_shell()
	m.position = Vector3(sx, sy, sz)
	Rig.scene.add(m)
	Fx.spawn_ground_puff(sx, sz, 0xcbd2da, 3.0, sy)
	tank.pendingId += 1.0
	tank.get("mortars").append({
		mesh = m, vx = vx, vz = vz, vy = vy, g = g, landY = land_y, trailT = 0.0, tLeft = flight, snd = null,
		life = Kit.or_(t.get("mortarMaxSec"), 6.0) * 60.0, id = tank.get("pendingId"),
	})
	p.mortarGlow.material.opacity = 1.0
	Sfx.play_sfx(Sfx.sfx_tank_mortar)
	Rig.add_cam_shake(1.2)


static func update_mortars(tank, dt, step_):
	var t = Cfg.data.campaign.bosses.tank
	for i in range(tank.get("mortars").size() - 1, -1, -1):
		var mo = tank.get("mortars")[i]
		if mo.get("tLeft") != null:
			mo.tLeft -= dt
			if mo.get("tLeft", NAN) > Kit.or_(t.get("mortarLockSec"), 0.5):
				mo.vx = (Rig.camera.position.x - mo.get("mesh").position.x) / mo.get("tLeft")
				mo.vz = (Rig.camera.position.z - mo.get("mesh").position.z) / mo.get("tLeft")
		mo.vy -= mo.g * dt
		mo.mesh.position.x += mo.get("vx") * dt
		mo.mesh.position.y += mo.get("vy") * dt
		mo.mesh.position.z += mo.get("vz") * dt
		_vv = Vector3(mo.get("vx"), mo.get("vy"), mo.get("vz"))
		if _vv.length() > 0.001:
			_vv = _vv.normalized()
			mo.mesh.quaternion = Quaternion(_UP, _vv)
		mo.trailT = Kit.or_(mo.get("trailT"), 0.0) - dt
		if mo.get("trailT", NAN) <= 0.0:
			mo.trailT = 0.12
			Fx.spawn_ground_puff(mo.get("mesh").position.x, mo.get("mesh").position.z, 0x8a8f96, 1.6, mo.get("mesh").position.y)
		mo.life -= step_
		if mo.get("tLeft") != null and mo.get("tLeft", NAN) <= INCOMING_SEC and not mo.get("snd"):
			mo.snd = Sfx.play_sfx(Sfx.sfx_tank_incoming, 0.6)
		if mo.get("vy", NAN) < 0.0 and mo.get("mesh").position.y <= mo.get("landY", NAN) or mo.get("life", NAN) <= 0.0:
			Sfx.stop_loop_sfx(mo.get("snd"))
			var r = Cfg.data.grenade.killRadius * Kit.or_(t.get("mortarBlastRatio"), 0.35)
			detonate(tank, mo.get("mesh").position.x, mo.get("mesh").position.z, r, Kit.or_(t.get("mortarDamage"), 50.0), mo.get("id"))
			Rig.scene.remove(mo.get("mesh"))
			tank.get("mortars").remove_at(i)


static func gap_for(tank):
	var t = Cfg.data.campaign.bosses.tank
	var enraged = tank.get("hp", NAN) < tank.get("maxHp") * Kit.or_(t.get("enrageHpFrac"), 0.5)
	return t.get("enrageGapSec") if enraged and t.get("enrageGapSec") else t.get("gapSec")


static func detonate(tank, x, z, radius, damage, id):
	Robots.queue_boom(x, 5.0, z, radius, true, damage, 1.0, Sfx.sfx_tank_blast)
	if tank and not tank.get("dead") and id == tank.get("pendingId") and tank.get("blastPending"):
		tank.blastPending = false
		tank.cd = gap_for(tank)


static func resolve_tank_block(tank, pos):
	if not tank or not Kit.truthy(tank.get("parts")):
		return
	var r = Kit.or_(Cfg.data.campaign.bosses.tank.get("bodyRadius"), 26.0)
	var px = tank.get("parts").get("group").position.x
	var pz = tank.get("parts").get("group").position.z
	var dx = pos.x - px
	var dz = pos.z - pz
	var d = Kit.hypot(dx, dz)
	if d >= r:
		return
	if d < 0.001:
		pos.x = px + r
		return
	pos.x = px + dx / d * r
	pos.z = pz + dz / d * r


static func tank_bullet_hits(tank):
	var p = tank.get("parts")
	var cx = p.get("group").position.x
	var cz = p.get("group").position.z
	var r = Kit.or_(Cfg.data.campaign.bosses.tank.get("hitRadius"), 18.0)
	var r2 = r * r
	for j in range(St.bullets.size() - 1, -1, -1):
		var b = St.bullets[j]
		var bx = b.get("mesh").position.x
		var bz = b.get("mesh").position.z
		if Mth.seg_point_dist2(b.get("px"), 0.0, b.get("pz"), bx, 0.0, bz, cx, 0.0, cz) < r2:
			if b.get("explosive"):
				Robots.queue_boom(b.get("mesh").position.x, b.get("mesh").position.y, b.get("mesh").position.z, b.get("explodeR"), false, 0.0, b.get("damage"), b.get("boomSfx"))
				damage_tank(tank, b.get("damage") if b.get("damage") != null else Cfg.data.grenade.damage)
			else:
				var dmg = (b.get("damage") if b.get("damage") != null else Cfg.data.weapons.bulletDamage) * Kit.or_(St.player.get("dmgMul"), 1.0)
				St.stats.hits += 1.0
				damage_tank(tank, dmg)
				Fx.spawn_blood_burst(bx, 14.0 + Kit.rnd() * 6.0, bz, b.get("dir").x, b.get("dir").z, 2.0, 0.5, 1.4, 0xffb24a)
			Rig.scene.remove(b.get("mesh"))
			St.bullets.remove_at(j)
			if tank.get("dead"):
				return


static func apply_hit_flash(tank, k):
	var p = tank.get("parts")
	var t = k * HIT_TINT
	for i in p.get("paintMats").size():
		var base = p.get("paintBase")[i]
		var br = Kit.band(Kit.shr(base, 16.0), 255.0)
		var bg = Kit.band(Kit.shr(base, 8.0), 255.0)
		var bb = Kit.band(base, 255.0)
		var r = floorf(br + (255.0 - br) * t + 0.5)
		var g = floorf(bg * (1.0 - t) + 0.5)
		var b = floorf(bb * (1.0 - t) + 0.5)
		p.paintMats[i].color = Kit.hex(Kit.bor(Kit.bor(Kit.shl(r, 16.0), Kit.shl(g, 8.0)), b))


static func damage_tank(tank, dmg):
	if tank.get("dead"):
		return
	tank.hitT = 1.0
	tank.hp -= maxf(1.0, dmg)
	if tank.get("hp", NAN) <= 0.0:
		kill_tank(tank)


static func clear_tank_projectiles(tank):
	for s in tank.get("shells"):
		Rig.scene.remove(s.get("mesh"))
	tank.get("shells").clear()
	for m in tank.get("mortars"):
		Sfx.stop_loop_sfx(m.get("snd"))
		Rig.scene.remove(m.get("mesh"))
	tank.get("mortars").clear()
	for i in range(St.enemy_bullets.size() - 1, -1, -1):
		Rig.scene.remove(St.enemy_bullets[i].get("mesh"))
		St.enemy_bullets.remove_at(i)


static func kill_tank(tank):
	Achv.record_boss_achievement("tank")
	tank.dead = true
	tank.hp = 0.0
	tank.deathT = 0.0
	hide_zap()
	stop_tank_audio(tank)
	clear_tank_projectiles(tank)
	St.stats.kills += 1.0
	var p = tank.get("parts")
	var px = p.get("group").position.x
	var pz = p.get("group").position.z
	tank.deathPhase = "cook"
	tank.deathX = px
	tank.deathZ = pz
	tank.charK = 0.0
	tank.deathFxT = 0.0
	tank.burnT = 0.0
	TimeScale.add_hit_stop(0.12, 0.35)
	if p.get("sensorMat") and Kit.g(p.get("sensorMat"), "emissive") != null:
		p.sensorMat.emissive = Kit.hex(0x140505)
	p.cannonFlash.material.opacity = 0.0
	p.mortarGlow.material.opacity = 0.0
	Fx.explode_at(Vector3(px + 12.0, 18.0, pz), 10.0, 1.0)
	Gore.spawn_gibs(px, 18.0, pz, 6.0, 1.0, 0.0, 1.4, 0x3d444c, 0.4, TANK_FLUID)
	Rig.add_cam_shake(5.0)
	Hud.update_ui()


static func apply_char(tank, k):
	var p = tank.get("parts")
	var cr = Kit.band(Kit.shr(CHAR_HEX, 16.0), 255.0)
	var cg = Kit.band(Kit.shr(CHAR_HEX, 8.0), 255.0)
	var cb = Kit.band(CHAR_HEX, 255.0)
	for i in p.get("paintMats").size():
		var base = p.get("paintBase")[i]
		var br = Kit.band(Kit.shr(base, 16.0), 255.0)
		var bg = Kit.band(Kit.shr(base, 8.0), 255.0)
		var bb = Kit.band(base, 255.0)
		var r = floorf(br + (cr - br) * k + 0.5)
		var g = floorf(bg + (cg - bg) * k + 0.5)
		var b = floorf(bb + (cb - bb) * k + 0.5)
		p.paintMats[i].color = Kit.hex(Kit.bor(Kit.bor(Kit.shl(r, 16.0), Kit.shl(g, 8.0)), b))


static func update_death(tank, dt):
	tank.deathT += dt
	if tank.get("charK", NAN) < 1.0:
		tank.charK = minf(1.0, tank.get("charK") + dt / DEATH_COOK_SEC)
		apply_char(tank, tank.get("charK"))
	if tank.get("deathPhase") == "cook":
		update_cook_off(tank, dt)
		return
	update_turret_fly(tank, dt)
	update_wreck(tank, dt)


static func update_cook_off(tank, dt):
	var p = tank.get("parts")
	var g = p.get("group")
	var t = tank.get("deathT")
	var k = clampf(t / DEATH_COOK_SEC, 0.0, 1.0)
	var amp = 0.5 + 2.2 * k
	g.position.x = tank.get("deathX") + sin(t * 61.0) * amp
	g.position.z = tank.get("deathZ") + cos(t * 53.0) * amp * 0.6
	g.rotation.z = sin(t * 47.0) * 0.035 * k
	p.turret.position.y = 21.0 + k * 1.6 + sin(t * 39.0) * 0.5 * k
	p.turret.rotation.z = sin(t * 31.0) * 0.05 * k
	tank.deathFxT -= dt
	if tank.get("deathFxT", NAN) <= 0.0:
		tank.deathFxT = 0.07
		var bx = g.position.x + Mth.rand(-16.0, 16.0)
		var bz = g.position.z + Mth.rand(-10.0, 10.0)
		Fx.spawn_blood_burst(bx, 20.0 + Kit.rnd() * 6.0, bz, Mth.rand(-1.0, 1.0), Mth.rand(-1.0, 1.0), 2.0, 0.8 + k, 3.0, 0xffb24a)
		Fx.spawn_ground_puff(bx, bz, 0x2a2622, 4.0 + Kit.rnd() * 4.0, 18.0 + Kit.rnd() * 8.0)
		if Kit.rnd() < 0.35:
			Fx.explode_at(Vector3(bx, 18.0, bz), 7.0, 1.0)
	Rig.add_cam_shake(1.0 + 2.4 * k)
	if t >= DEATH_COOK_SEC:
		blow_turret(tank)


static func blow_turret(tank):
	var p = tank.get("parts")
	var g = p.get("group")
	var px = g.position.x
	var pz = g.position.z
	tank.deathPhase = "fly"
	tank.blowT = 0.0
	var fx = -cos(tank.get("hullYaw"))
	var fz = sin(tank.get("hullYaw"))
	var sx = -fz
	var sz = fx
	if sx * (Rig.camera.position.x - px) + sz * (Rig.camera.position.z - pz) > 0.0:
		sx = -sx
		sz = -sz
	g.update_matrix_world(true)
	_wp = p.get("turret").world_pos()
	var world_yaw = tank.get("hullYaw") + p.get("turret").rotation.y
	Rig.scene.add(p.get("turret"))
	p.turret.position = _wp
	p.turret.rotation = Vector3(0.0, world_yaw, 0.0)
	p.turret.scale = Vector3.ONE * TANK_SCALE
	var spread = Mth.rand(-8.0, 8.0)
	tank.turretFly = {
		vx = sx * TURRET_VSIDE + fx * spread, vz = sz * TURRET_VSIDE + fz * spread, vy = TURRET_VY, sx = sx,
		sz = sz, spinX = Mth.rand(2.6, 4.2) * (-1.0 if Kit.rnd() < 0.5 else 1.0),
		spinZ = Mth.rand(3.0, 5.0) * (-1.0 if Kit.rnd() < 0.5 else 1.0), bounces = TURRET_BOUNCES,
		trailT = 0.0, landed = false, restK = 0.0, restZ = 0.0,
	}
	Fx.explode_at(Vector3(px, 22.0, pz), 34.0, 1.0, Sfx.sfx_tank_explode)
	Fx.explode_at(Vector3(px + Mth.rand(-8.0, 8.0), 30.0, pz + Mth.rand(-6.0, 6.0)), 12.0, 1.0)
	Gore.spawn_gibs(px, 24.0, pz, 16.0, sx, sz, 2.6, 0x3d444c, 0.4, TANK_FLUID)
	Gore.spawn_gibs(px, 18.0, pz, 10.0, -sx, -sz, 2.0, CHAR_HEX, 0.4, TANK_FLUID)
	Fx.spawn_blood_burst(px, 26.0, pz, sx, sz, 6.0, 1.6, 6.283, 0xffb24a)
	Fx.spawn_ground_puff(px, pz, 0xcbbfa6, 16.0, 2.0)
	Gore.spawn_blood_decal(px, pz, 8.0, TANK_FLUID)
	Rig.add_cam_shake(14.0)
	TimeScale.add_hit_stop(0.5, 0.25)


static func wrap_pi(a):
	a = fmod(a, PI * 2.0)
	if a > PI:
		a -= PI * 2.0
	if a < -PI:
		a += PI * 2.0
	return a


static func update_turret_fly(tank, dt):
	var f = tank.get("turretFly")
	if f == null:
		return
	var m = tank.get("parts").get("turret")
	if f.get("landed"):
		if f.get("restK", NAN) >= 1.0:
			return
		f.restK = minf(1.0, f.get("restK") + dt * 3.0)
		var a = f.get("restK")
		m.position.y += (TURRET_REST_Y - m.position.y) * a
		m.rotation.x += (0.0 - m.rotation.x) * a
		m.rotation.z += (f.get("restZ") - m.rotation.z) * a
		if f.get("restK", NAN) >= 1.0:
			tank.deathPhase = "wreck"
		return
	f.vy -= TURRET_GRAV * dt
	m.position.x += f.get("vx") * dt
	m.position.y += f.get("vy") * dt
	m.position.z += f.get("vz") * dt
	m.rotation.x += f.get("spinX") * dt
	m.rotation.z += f.get("spinZ") * dt
	f.trailT -= dt
	if f.get("trailT", NAN) <= 0.0:
		f.trailT = 0.05
		Fx.spawn_ground_puff(m.position.x, m.position.z, 0x2a2622, 3.5, m.position.y)
		Fx.spawn_blood_burst(m.position.x, m.position.y, m.position.z, -f.get("vx"), -f.get("vz"), 1.0, 0.6, 2.4, 0xffb24a)
	if f.get("vy", NAN) < 0.0 and m.position.y <= TURRET_REST_Y:
		m.position.y = TURRET_REST_Y
		var heavy = f.get("bounces", NAN) <= 0.0
		Fx.spawn_ground_puff(m.position.x, m.position.z, 0xcbbfa6, 14.0 if heavy else 10.0, 1.5)
		Gore.spawn_gibs(m.position.x, 6.0, m.position.z, 8.0 if heavy else 5.0, f.get("sx"), f.get("sz"), 1.4, CHAR_HEX, 0.4, TANK_FLUID)
		Sfx.play_sfx(Sfx.sfx_tank_blast)
		Rig.add_cam_shake(7.0 if heavy else 4.0)
		if heavy:
			Gore.spawn_blood_decal(m.position.x, m.position.z, 6.0, TANK_FLUID)
			TimeScale.add_hit_stop(0.1, 0.45)
			f.landed = true
			f.spinX = 0.0
			f.spinZ = 0.0
			m.rotation.x = wrap_pi(m.rotation.x)
			m.rotation.z = wrap_pi(m.rotation.z)
			f.restZ = 1.35 if m.rotation.z >= 0.0 else -1.35
		else:
			f.bounces -= 1.0
			f.vy = -f.get("vy") * 0.32
			f.vx *= 0.45
			f.vz *= 0.45
			f.spinX *= 0.5
			f.spinZ *= 0.5


static func update_wreck(tank, dt):
	var p = tank.get("parts")
	var g = p.get("group")
	tank.blowT += dt
	var tk = tank.get("blowT")
	var damp = exp(-tk * 3.0)
	g.position.x = tank.get("deathX")
	g.position.z = tank.get("deathZ")
	g.position.y = -1.0 * (1.0 - exp(-tk * 6.0)) + sin(tk * 14.0) * 1.6 * damp
	g.rotation.z = WRECK_TILT * (1.0 - damp) + sin(tk * 11.0 + 0.6) * 0.09 * damp
	g.rotation.x = sin(tk * 9.0) * 0.05 * damp
	tank.burnT -= dt
	if tank.get("burnT", NAN) <= 0.0:
		var burning = tk < WRECK_BURN_SEC
		tank.burnT = 0.16 + tk * 0.12 if burning else 0.5
		var bx = tank.get("deathX") + Mth.rand(-14.0, 14.0)
		var bz = tank.get("deathZ") + Mth.rand(-9.0, 9.0)
		Fx.spawn_ground_puff(bx, bz, 0x2a2622, 6.0 + Kit.rnd() * 6.0, 16.0 + Kit.rnd() * 14.0)
		if burning:
			Fx.spawn_blood_burst(tank.get("deathX"), 22.0, tank.get("deathZ"), Mth.rand(-1.0, 1.0), Mth.rand(-1.0, 1.0), 2.0, 1.0, 2.2, 0xffb24a)
			if Kit.rnd() < 0.35:
				Fx.explode_at(Vector3(bx, 18.0, bz), 8.0, 1.0)
