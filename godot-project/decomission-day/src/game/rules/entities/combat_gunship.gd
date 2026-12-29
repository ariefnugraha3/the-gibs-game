extends RefCounted

# port dari src/entities/combatGunship.js

const Achv = preload("res://src/game/engine/achv.gd")
const Batch = preload("res://src/game/engine/batch.gd")
const Cfg = preload("res://src/game/engine/cfg.gd")
const Fx = preload("res://src/game/engine/fx.gd")
const Geo = preload("res://src/game/engine/geo.gd")
const Gore = preload("res://src/game/rules/entities/gore.gd")
const Grp = preload("res://src/game/engine/grp.gd")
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

const MISSILE_SCALE := 2.9
const SHELL_SCALE := 3.9
const SHELL_SPIN := 9.0
const MISSILE_CRUISE_Y := 9.0

static var MG_TRACER_LEN = null
static var _wp = null


static func _boot():
	MG_TRACER_LEN = St.EB_BOLT.get("tracerLen")
	_wp = Vector3()


static func mk(parent, geo, mat, x, y, z, rx = 0.0, ry = 0.0, rz = 0.0):
	var m = Msh.new(geo, mat)
	m.position = Vector3(x, y, z)
	m.rotation = Vector3(rx, ry, rz)
	m.cast_shadow = true
	m.receive_shadow = true
	parent.add(m)
	return m


static func build_combat_gunship_missile_mesh():
	var g = Grp.new()
	var body = Mtl.lambert({color = Palette.PAL.steel})
	var dark = Mtl.lambert({color = Palette.PAL.ink})
	var warn = Mtl.lambert({color = Palette.PAL.hazard, emissive = Palette.PAL.hazard, emissiveIntensity = Palette.EMISSIVE_MAX * 0.7})
	var hot = Mtl.basic({color = Palette.PAL.amber, toneMapped = false})
	var tube = mk(g, Geo.cylinder(0.42, 0.48, 5.0, 8.0), body, 0.0, 0.0, 0.0, 0.0, 0.0, PI / 2.0)
	tube.cast_shadow = false
	mk(g, Geo.cylinder(0.5, 0.5, 0.45, 8.0), dark, 1.2, 0.0, 0.0, 0.0, 0.0, PI / 2.0)
	mk(g, Geo.cone(0.42, 2.1, 6.0), body, 3.55, 0.0, 0.0, 0.0, 0.0, -PI / 2.0)
	mk(g, Geo.sphere(0.26, 6.0, 6.0), dark, 4.5, 0.0, 0.0)
	for x in [2.1, 0.2, -1.6]:
		mk(g, Geo.cylinder(0.52, 0.52, 0.4, 8.0), warn, x, 0.0, 0.0, 0.0, 0.0, PI / 2.0)
	mk(g, Geo.cone(0.32, 0.9, 6.0), hot, -2.9, 0.0, 0.0, 0.0, 0.0, PI / 2.0).cast_shadow = false
	for a in [0.0, PI / 2.0]:
		mk(g, Geo.box(1.15, 0.09, 2.5), body, -1.95, 0.0, 0.0, a, 0.0, 0.0)
		mk(g, Geo.box(0.65, 0.08, 1.45), body, 2.0, 0.0, 0.0, a, 0.0, 0.0)
	var flame = mk(g, Geo.cone(0.42, 3.4, 6.0), hot, -4.4, 0.0, 0.0, 0.0, 0.0, PI / 2.0)
	flame.cast_shadow = false
	g.user_data.flame = flame
	g.scale = Vector3.ONE * MISSILE_SCALE
	g.visible = false
	return g


static func build_combat_gunship_shell_mesh():
	var g = Grp.new()
	var mat = Mtl.lambert({color = Palette.PAL.ink, emissive = Palette.PAL.amberDim, emissiveIntensity = 0.5})
	var glow = Mtl.lambert({color = Palette.PAL.amberDim, emissive = Palette.PAL.amber, emissiveIntensity = Palette.EMISSIVE_MAX * 0.8})
	var hot = Mtl.basic({color = Palette.PAL.amber, toneMapped = false})
	mk(g, Geo.cylinder(1.02, 1.1, 2.4, 10.0), mat, 0.0, 0.0, 0.0, 0.0, 0.0, PI / 2.0)
	mk(g, Geo.cone(1.02, 1.5, 10.0), mat, 1.95, 0.0, 0.0, 0.0, 0.0, -PI / 2.0)
	mk(g, Geo.sphere(0.44, 8.0, 6.0), hot, 2.6, 0.0, 0.0).cast_shadow = false
	for x in [0.75, -0.75]:
		mk(g, Geo.cylinder(1.35, 1.35, 0.46, 10.0), glow, x, 0.0, 0.0, 0.0, 0.0, PI / 2.0)
	mk(g, Geo.cylinder(0.92, 0.6, 0.9, 10.0), hot, -1.65, 0.0, 0.0, 0.0, 0.0, PI / 2.0).cast_shadow = false
	var flame = mk(g, Geo.cone(1.05, 2.0, 10.0), hot, -2.6, 0.0, 0.0, 0.0, 0.0, PI / 2.0)
	flame.cast_shadow = false
	g.user_data.flame = flame
	g.scale = Vector3.ONE * SHELL_SCALE
	g.visible = false
	return g


static func telegraph_texture():
	var _fn1 = func(g = null, w = null, h = null):
		g.fillStyle = "rgba(179,64,46,0.55)"
		g.fillRect.call(0.0, 0.0, w, h)
		g.fillStyle = "rgba(216,210,196,0.92)"
		var x = -h
		while x < w:
			g.beginPath.call()
			g.move_to(x, 0.0)
			g.line_to(x + 13.0, 0.0)
			g.line_to(x + 13.0 + h, h)
			g.line_to(x + h, h)
			g.close_path()
			g["fill"].call()
			x += 34.0
		g.fillStyle = "rgba(216,210,196,1)"
		g.fillRect.call(0.0, 0.0, w, 3.0)
		g.fillRect.call(0.0, h - 3.0, w, 3.0)
	return Tex.make_texture(256.0, 32.0, _fn1)


static func build_combat_gunship_mesh(scale_ = 4.8):
	Tex.ground_off()
	if scale_ == null:
		scale_ = 4.8
	var group = Grp.new()
	group.name = "NUSA-Combat-Gunship"
	var m = {
		armor = Mtl.lambert({color = Palette.PAL.gunmetal}),
		plate = Mtl.lambert({color = Palette.PAL.panel}), dark = Mtl.lambert({color = Palette.PAL.ink}),
		steel = Mtl.lambert({color = Palette.PAL.steel}),
		glass = Mtl.lambert({
			color = Palette.PAL.screenBg, transparent = true, opacity = 0.76, emissive = Palette.PAL.techDim,
			emissiveIntensity = 0.16,
		}),
		hazard = Mtl.lambert({color = Palette.PAL.hazard}),
		warn = Mtl.lambert({
			color = Palette.PAL.hazard, emissive = Palette.PAL.hazard,
			emissiveIntensity = Palette.EMISSIVE_MAX * 0.35,
		}),
		sensor = Mtl.lambert({
			color = Palette.PAL.hazard, emissive = Palette.PAL.hazard,
			emissiveIntensity = Palette.EMISSIVE_MAX * 0.72,
		}),
		rotor = Mtl.lambert({color = Palette.PAL.rubber}),
		blur = Mtl.basic({color = Palette.PAL.steel, transparent = true, opacity = 0.12, depthWrite = false, toneMapped = false}),
		exhaust = Mtl.basic({color = Palette.PAL.amberDim, transparent = true, opacity = 0.5, depthWrite = false, toneMapped = false}),
		flash = Mtl.basic({color = Palette.PAL.amber, transparent = true, opacity = 0.0, toneMapped = false}),
	}
	var hull = Grp.new()
	mk(hull, Geo.box(7.8, 1.3, 2.3), m.get("armor"), 0.15, 0.05, 0.0)
	mk(hull, Geo.box(6.9, 0.7, 3.4), m.get("plate"), 0.2, 0.6, 0.0)
	mk(hull, Geo.box(6.2, 0.65, 2.95), m.get("armor"), 0.05, -0.6, 0.0)
	for s in [-1.0, 1.0]:
		mk(hull, Geo.box(6.7, 1.45, 0.85), m.get("armor"), 0.15, 0.0, s * 1.42, s * 0.34)
		mk(hull, Geo.box(4.6, 0.26, 0.55), m.get("warn"), 0.05, 0.52, s * 1.55, s * 0.3)
		mk(hull, Geo.box(1.5, 0.3, 0.7), m.get("dark"), 2.2, -0.35, s * 1.45, s * 0.3)
	mk(hull, Geo.cone(1.22, 2.7, 6.0), m.get("armor"), -5.05, 0.02, 0.0, 0.0, 0.0, PI / 2.0)
	mk(hull, Geo.box(1.7, 0.85, 2.15), m.get("plate"), -3.35, 0.55, 0.0, 0.0, 0.0, -0.2)
	mk(hull, Geo.box(2.35, 0.9, 1.5), m.get("glass"), -2.45, 0.88, 0.0, 0.0, 0.0, -0.12)
	mk(hull, Geo.box(1.85, 0.82, 1.66), m.get("glass"), -0.75, 1.06, 0.0, 0.0, 0.0, -0.05)
	mk(hull, Geo.box(0.32, 1.0, 1.8), m.get("dark"), -1.66, 0.96, 0.0)
	var missile_rails = []
	for s in [-1.0, 1.0]:
		mk(hull, Geo.box(3.1, 0.3, 2.85), m.get("armor"), 0.3, -0.32, s * 2.35, s * 0.24)
		mk(hull, Geo.box(1.55, 0.26, 1.3), m.get("plate"), -0.95, -0.52, s * 3.05, s * 0.24)
		mk(hull, Geo.box(0.85, 0.55, 0.95), m.get("dark"), 0.35, -0.62, s * 3.45, s * 0.24)
		var pod = mk(hull, Geo.box(2.7, 0.9, 1.1), m.get("dark"), -0.2, -1.02, s * 3.52)
		pod.name = "missilePodL" if s < 0.0 else "missilePodR"
		var rail = Grp.new()
		rail.position = Vector3(-1.6, -1.02, s * 3.52)
		rail.name = "missileRailL" if s < 0.0 else "missileRailR"
		group.add(rail)
		missile_rails.append(rail)
		mk(hull, Geo.box(2.8, 0.22, 1.2), m.get("hazard"), -0.2, -1.48, s * 3.52)
		var i = -1.0
		while i <= 1.0:
			mk(hull, Geo.cylinder(0.17, 0.17, 0.22, 6.0), m.get("warn"), -1.58, -1.02, s * 3.52 + i * 0.34, 0.0, 0.0, PI / 2.0)
			i += 1.0
	var exhausts = []
	for s in [-1.0, 1.0]:
		mk(hull, Geo.cylinder(0.7, 0.6, 3.2, 8.0), m.get("armor"), 1.55, 0.78, s * 1.24, 0.0, 0.0, PI / 2.0)
		mk(hull, Geo.box(1.05, 0.6, 1.05), m.get("dark"), -0.35, 0.9, s * 1.24, 0.0, 0.0, -0.12)
		mk(hull, Geo.cylinder(0.52, 0.52, 0.34, 8.0), m.get("dark"), 3.2, 0.78, s * 1.24, 0.0, 0.0, PI / 2.0)
		var glow = mk(group, Geo.cylinder(0.4, 0.28, 0.62, 8.0), m.get("exhaust"), 3.55, 0.78, s * 1.24, 0.0, 0.0, PI / 2.0)
		glow.cast_shadow = false
		glow.receive_shadow = false
		exhausts.append(glow)
	mk(hull, Geo.torus(3.95, 0.24, 6.0, 22.0), m.get("steel"), 0.15, 1.95, 0.0, PI / 2.0)
	for i in 4:
		mk(hull, Geo.box(8.0, 0.16, 0.34), m.get("steel"), 0.15, 1.95, 0.0, 0.0, i * PI / 4.0)
	mk(hull, Geo.cylinder(0.62, 0.9, 0.85, 8.0), m.get("armor"), 0.15, 1.55, 0.0)
	mk(hull, Geo.box(4.7, 0.66, 0.8), m.get("armor"), 5.55, 0.36, 0.0, 0.0, 0.0, 0.04)
	for s in [-1.0, 1.0]:
		mk(hull, Geo.box(3.3, 0.34, 0.46), m.get("plate"), 5.0, 0.2, s * 0.95, 0.0, 0.0, 0.03)
		mk(hull, Geo.box(1.85, 2.35, 0.3), m.get("plate"), 7.55, 1.45, s * 0.62, s * 0.44, 0.0, -0.14)
	mk(hull, Geo.torus(1.1, 0.22, 6.0, 16.0), m.get("steel"), 6.95, 0.42, 0.0)
	mk(hull, Geo.box(1.05, 2.6, 0.34), m.get("armor"), 6.95, 0.42, -0.3)
	for s in [-1.0, 1.0]:
		mk(hull, Geo.box(0.9, 0.3, 0.34), m.get("dark"), 3.05, -0.62, s * 1.15)
		mk(hull, Geo.box(0.24, 0.7, 0.24), m.get("steel"), -3.9, 0.75, s * 0.55, 0.0, 0.0, -0.25)
	mk(hull, Geo.box(3.1, 0.18, 0.4), m.get("warn"), 1.6, 1.22, 0.0)
	group.add(Batch.merge_object_in_place(hull))
	var rotor = Grp.new()
	rotor.position = Vector3(0.15, 2.02, 0.0)
	group.add(rotor)
	mk(rotor, Geo.cylinder(0.34, 0.48, 0.72, 8.0), m.get("steel"), 0.0, 0.0, 0.0)
	for i in 5:
		var a = i * PI * 2.0 / 5.0
		mk(rotor, Geo.box(3.55, 0.1, 0.46), m.get("rotor"), cos(a) * 1.98, 0.0, sin(a) * 1.98, 0.0, -a, 0.13)
	var rotor_blur = mk(rotor, Geo.cylinder(3.72, 3.72, 0.06, 20.0), m.get("blur"), 0.0, 0.0, 0.0)
	rotor_blur.cast_shadow = false
	rotor_blur.receive_shadow = false
	var tail_rotor = Grp.new()
	tail_rotor.position = Vector3(6.95, 0.42, 0.34)
	group.add(tail_rotor)
	for i in 5:
		mk(tail_rotor, Geo.box(0.17, 1.72, 0.09), m.get("rotor"), 0.0, 0.0, 0.0, 0.0, 0.0, i * PI / 5.0)
	mk(tail_rotor, Geo.cylinder(0.22, 0.26, 0.3, 8.0), m.get("steel"), 0.0, 0.0, 0.0, PI / 2.0)
	var turret = Grp.new()
	turret.position = Vector3(-3.55, -1.05, 0.0)
	group.add(turret)
	mk(turret, Geo.cylinder(0.62, 0.8, 0.5, 8.0), m.get("dark"), 0.0, 0.36, 0.0)
	mk(turret, Geo.sphere(0.64, 10.0, 8.0), m.get("armor"), 0.0, 0.0, 0.0)
	var gatling = Grp.new()
	gatling.position = Vector3(-0.55, 0.02, -0.34)
	turret.add(gatling)
	mk(gatling, Geo.cylinder(0.28, 0.32, 0.36, 8.0), m.get("dark"), 0.0, 0.0, 0.0, 0.0, 0.0, PI / 2.0)
	for i in 4:
		var a = i * PI / 2.0
		mk(gatling, Geo.cylinder(0.085, 0.085, 1.55, 6.0), m.get("steel"), -0.85, sin(a) * 0.17, cos(a) * 0.17, 0.0, 0.0, PI / 2.0)
	mk(turret, Geo.cylinder(0.2, 0.27, 2.25, 8.0), m.get("armor"), -1.05, -0.06, 0.44, 0.0, 0.0, PI / 2.0)
	mk(turret, Geo.box(0.55, 0.46, 0.48), m.get("dark"), 0.18, -0.06, 0.44)
	var mg_muzzle = Grp.new()
	mg_muzzle.position = Vector3(-2.2, 0.02, -0.34)
	turret.add(mg_muzzle)
	var cannon_muzzle = Grp.new()
	cannon_muzzle.position = Vector3(-2.25, -0.06, 0.44)
	turret.add(cannon_muzzle)
	var muzzle_flash = mk(turret, Geo.sphere(0.44, 8.0, 6.0), m.get("flash"), -2.05, -0.02, 0.05)
	muzzle_flash.cast_shadow = false
	muzzle_flash.receive_shadow = false
	var sensor_rig = Grp.new()
	sensor_rig.position = Vector3(-4.55, -0.8, 0.0)
	group.add(sensor_rig)
	mk(sensor_rig, Geo.cylinder(0.3, 0.38, 0.36, 8.0), m.get("dark"), 0.0, 0.36, 0.0)
	var sensor = mk(sensor_rig, Geo.sphere(0.52, 12.0, 9.0), m.get("sensor"), 0.0, 0.0, 0.0)
	mk(sensor_rig, Geo.cylinder(0.28, 0.28, 0.16, 10.0), m.get("dark"), -0.46, 0.0, 0.0, 0.0, 0.0, PI / 2.0)
	group.scale = Vector3.ONE * scale_
	Tex.ground_on()
	return {
		group = group, rotor = rotor, rotorBlur = rotor_blur, tailRotor = tail_rotor, turret = turret,
		gatling = gatling, sensorRig = sensor_rig, sensor = sensor, mgMuzzle = mg_muzzle,
		cannonMuzzle = cannon_muzzle, missileRails = missile_rails, muzzleFlash = muzzle_flash,
		exhausts = exhausts, materials = m, scale = scale_,
	}


static func make_telegraph():
	var mat = Mtl.basic({
		color = Palette.PAL.white, map = telegraph_texture(), transparent = true, opacity = 0.0,
		depthWrite = false, toneMapped = false,
	})
	var mesh = Msh.new(Geo.box(330.0, 0.08, 11.0), mat)
	mesh.visible = false
	Rig.scene.add(mesh)
	return mesh


static func create_combat_gunship(scale_ = 4.8):
	var parts = build_combat_gunship_mesh(scale_)
	Rig.scene.add(parts.get("group"))
	var missiles = []
	for i in 3:
		var mesh = build_combat_gunship_missile_mesh()
		Rig.scene.add(mesh)
		missiles.append({mesh = mesh, active = false, hp = 0.0, life = 0.0, dirx = -1.0, dirz = 0.0, speed = 0.0})
	var shells = []
	for i in 2:
		var mesh = build_combat_gunship_shell_mesh()
		Rig.scene.add(mesh)
		shells.append({mesh = mesh, active = false, life = 0.0, laneZ = 0.0, vx = -1.0, vy = 0.0, vz = 0.0})
	var gunship = {
		parts = parts, missiles = missiles, shells = shells, telegraph = make_telegraph(), active = false,
		hp = 0.0, maxHp = 0.0, score = 0.0, dead = false, deathDone = false, deathT = 0.0,
		deathBlast = false, attackIdx = 0.0, attackBag = [], lastAttack = -1.0, attackState = "cooldown",
		attackT = 0.0, targetLane = 0.0, mgLeft = 0.0, mgT = 0.0, missileLeft = 0.0, missileT = 0.0,
		hoverT = 0.0, hitT = 0.0, gatSpin = 0.0,
	}
	reset_combat_gunship(gunship)
	return gunship


static func reset_combat_gunship(gunship, opts = {}):
	if not gunship:
		return
	var b = Cfg.data.campaign.bosses.gunship
	gunship.hp = b.get("hp")
	gunship.maxHp = b.get("hp")
	gunship.score = b.get("score")
	gunship.active = not (not opts.get("active"))
	gunship.dead = false
	gunship.deathDone = false
	gunship.deathT = 0.0
	gunship.deathBlast = false
	gunship.attackIdx = 0.0
	gunship.attackBag = []
	gunship.lastAttack = 0.0
	gunship.attackState = "cooldown"
	gunship.attackT = Kit.or_(opts.get("holdSec"), 1.0)
	gunship.targetLane = 0.0
	gunship.mgLeft = 0.0
	gunship.mgT = 0.0
	gunship.missileLeft = 0.0
	gunship.missileT = 0.0
	gunship.hoverT = 0.0
	gunship.hitT = 0.0
	gunship.gatSpin = 0.0
	var p = gunship.get("parts")
	p.group.visible = Kit.truthy(gunship.get("active"))
	p.group.position = Vector3(Kit.or_(Kit.g(opts, "x"), 0.0), 42.0 if Kit.g(opts, "y") == null else opts.y, Kit.or_(Kit.g(opts, "z"), 0.0))
	p.group.rotation = Vector3(0.0, 0.0, 0.0)
	p.rotor.rotation.y = 0.0
	p.tailRotor.rotation.z = 0.0
	p.turret.rotation.y = 0.0
	p.sensorRig.rotation.y = 0.0
	p.gatling.rotation.x = 0.0
	p.muzzleFlash.material.opacity = 0.0
	p.sensor.material.emissiveIntensity = Palette.EMISSIVE_MAX * 0.72
	p.materials.warn.emissiveIntensity = Palette.EMISSIVE_MAX * 0.35
	p.materials.exhaust.opacity = 0.5
	p.materials.blur.opacity = 0.12
	for e in p.get("exhausts"):
		e.scale = Vector3.ONE * 1.0
	p.rotorBlur.scale = Vector3.ONE * 1.0
	gunship.telegraph.visible = false
	gunship.telegraph.material.opacity = 0.0
	for m in gunship.get("missiles"):
		m.active = false
		m.mesh.visible = false
		m.hp = 0.0
	for s in gunship.get("shells"):
		s.active = false
		s.mesh.visible = false
	clear_gunship_bullets()


static func clear_gunship_bullets():
	for i in range(St.enemy_bullets.size() - 1, -1, -1):
		if St.enemy_bullets[i].get("source") == "gunship":
			Rig.scene.remove(St.enemy_bullets[i].get("mesh"))
			St.enemy_bullets.remove_at(i)


static func lane_z(ctx, lane):
	return ctx.laneZ.call(lane) if ctx.get("laneZ") else Rig.camera.position.z


static func cannon_target_lane(g, ctx):
	var c = Cfg.data.campaign.bosses.gunship
	if not ctx.get("laneOf") or ctx.get("playerVZ") == null:
		return ctx.get("playerLane")
	var w = Kit.or_(absf(lane_z(ctx, 1.0) - lane_z(ctx, 0.0)), 1.0)
	var max_lead = w * c.get("cannonLeadMaxLanes")
	var lead = clampf(ctx.get("playerVZ") * c.get("cannonLeadSec"), -max_lead, max_lead)
	return ctx.laneOf.call(Rig.camera.position.z + lead)


static func start_telegraph(g, ctx):
	var c = Cfg.data.campaign.bosses.gunship
	g.targetLane = cannon_target_lane(g, ctx) if g.get("attackIdx") == 1.0 else ctx.get("playerLane")
	g.attackState = "telegraph"
	g.attackT = c.get("mgTelegraphSec") if g.get("attackIdx") == 0.0 else c.get("cannonTelegraphSec") if g.get("attackIdx") == 1.0 else c.get("missileLockSec")
	g.telegraph.visible = true
	g.telegraph.position = Vector3(ctx.get("roadX"), 0.24, lane_z(ctx, g.get("targetLane")))
	g.telegraph.material.opacity = 0.22


static func next_attack(g):
	if not g.get("attackBag").size():
		g.attackBag = [0.0, 1.0, 2.0]
		for i in range(g.get("attackBag").size() - 1, 0, -1):
			var j = Kit.i32(Kit.rnd() * (i + 1.0))
			var _d1 = [g.get("attackBag")[j], g.get("attackBag")[i]]
			g.attackBag[i] = _d1[0]
			g.attackBag[j] = _d1[1]
		var tail = g.get("attackBag").size() - 1.0
		if g.get("attackBag")[tail] == g.get("lastAttack"):
			var _d1 = [g.get("attackBag")[0], g.get("attackBag")[tail]]
			g.attackBag[tail] = _d1[0]
			g.attackBag[0] = _d1[1]
	g.attackIdx = g.get("attackBag").pop_back()
	g.lastAttack = g.get("attackIdx")


static func end_attack(g):
	var c = Cfg.data.campaign.bosses.gunship
	var enraged = g.get("hp", NAN) <= g.get("maxHp") * c.get("enrageHpFrac")
	next_attack(g)
	g.attackState = "cooldown"
	g.attackT = c.get("attackGapSec") * (c.get("enrageGapMul") if enraged else 1.0)
	g.telegraph.visible = false
	g.telegraph.material.opacity = 0.0


static func fire_mg(g, ctx):
	var c = Cfg.data.campaign.bosses.gunship
	var p = g.get("parts")
	_wp = p.get("mgMuzzle").world_pos()
	var sx = _wp.x
	var sy = _wp.y
	var sz = _wp.z
	var tz = lane_z(ctx, g.get("targetLane"))
	var dx = Rig.camera.position.x - sx
	var dy = Rig.camera.position.y - sy
	var dz = tz - sz
	var dl = Kit.or_(Kit.hypot(dx, dy, dz), 1.0)
	var dir = Vector3(dx / dl, dy / dl, dz / dl)
	var m = St.make_enemy_bullet_mesh(dir.x, dir.z, MG_TRACER_LEN, St.EB_BOLT.get("tracerW"))
	m.position = Vector3(sx, sy, sz)
	Rig.scene.add(m)
	St.enemy_bullets.append({
		mesh = m, dir = dir, speed = c.get("mgBulletSpeed"), life = Cfg.data.robot.rangedBulletLife,
		dmg = c.get("mgDamage"), monasDmg = 0.0, px = sx, py = sy, pz = sz, source = "gunship",
	})
	p.muzzleFlash.material.opacity = 1.0
	Sfx.play_sfx(Sfx.sfx_gunship_mg, 0.5)


static func fire_cannon(g, ctx):
	var c = Cfg.data.campaign.bosses.gunship
	var p = g.get("parts")
	var s = Kit.find(g.get("shells"), func(x): return not x.get("active"))
	if not s:
		end_attack(g)
		return
	s.active = true
	s.life = 3.0
	s.laneZ = lane_z(ctx, g.get("targetLane"))
	_wp = p.get("cannonMuzzle").world_pos()
	s.mesh.visible = true
	s.mesh.position = _wp
	s.mesh.rotation = Vector3(0.0, 0.0, 0.0)
	var dx = Rig.camera.position.x - _wp.x
	var dy = 5.0 - _wp.y
	var dz = s.get("laneZ") - _wp.z
	var k = 1.0 / maxf(0.000001, absf(dx))
	s.vx = dx * k
	s.vy = dy * k
	s.vz = dz * k
	p.muzzleFlash.material.opacity = 1.0
	Sfx.play_sfx(Sfx.sfx_gunship_cannon, 0.75)
	Rig.add_cam_shake(1.8)


static func fire_missile(g):
	var c = Cfg.data.campaign.bosses.gunship
	var p = g.get("parts")
	var m = Kit.find(g.get("missiles"), func(x): return not x.get("active"))
	if not m:
		return
	var slot = g.get("missileLeft")
	m.active = true
	m.hp = c.get("missileHp")
	m.life = c.get("missileLifeSec")
	m.speed = c.get("missileSpeed")
	m.dirx = -1.0
	m.dirz = 0.0
	m.mesh.visible = true
	var rail = p.get("missileRails")[fmod(slot, p.get("missileRails").size())]
	_wp = rail.world_pos()
	m.mesh.position = _wp
	Sfx.play_sfx(Sfx.sfx_missile_launch, 0.75)


static func update_attacks(g, dt, ctx):
	var c = Cfg.data.campaign.bosses.gunship
	if not ctx.get("allowAttack"):
		return
	if g.get("attackState") == "cooldown":
		g.attackT -= dt
		if g.get("attackT", NAN) <= 0.0 and not g.get("shells").any(func(s): return s.get("active")) and not g.get("missiles").any(func(m): return m.get("active")):
			start_telegraph(g, ctx)
		return
	if g.get("attackState") == "telegraph":
		g.attackT -= dt
		if g.get("attackIdx") == 1.0:
			g.targetLane = cannon_target_lane(g, ctx)
			g.telegraph.position.z = lane_z(ctx, g.get("targetLane"))
		g.telegraph.material.opacity = 0.16 + sin(g.get("hoverT") * 18.0) * 0.08
		if g.get("attackT", NAN) > 0.0:
			return
		g.telegraph.visible = false
		if g.get("attackIdx") == 0.0:
			g.attackState = "mg"
			g.mgLeft = c.get("mgBurst")
			g.mgT = 0.0
		elif g.get("attackIdx") == 1.0:
			fire_cannon(g, ctx)
			end_attack(g)
		else:
			g.attackState = "missile"
			g.missileLeft = c.get("missileBurst")
			g.missileT = 0.0
		return
	if g.get("attackState") == "mg":
		g.mgT -= dt
		if g.get("mgLeft", NAN) > 0.0 and g.get("mgT", NAN) <= 0.0:
			fire_mg(g, ctx)
			g.mgLeft -= 1.0
			g.mgT = c.get("mgIntervalSec")
		if g.get("mgLeft", NAN) <= 0.0 and g.get("mgT", NAN) <= 0.0:
			end_attack(g)
	elif g.get("attackState") == "missile":
		g.missileT -= dt
		if g.get("missileLeft", NAN) > 0.0 and g.get("missileT", NAN) <= 0.0:
			fire_missile(g)
			g.missileLeft -= 1.0
			g.missileT = c.get("missileGapSec")
		if g.get("missileLeft", NAN) <= 0.0 and g.get("missileT", NAN) <= 0.0:
			end_attack(g)


static func pulse_flame(mesh, t):
	var f = mesh.user_data.get("flame")
	if not f:
		return
	f.scale = Vector3(1.0, 0.75 + sin(t * 34.0) * 0.3, 1.0)


static func update_shells(g, dt):
	var c = Cfg.data.campaign.bosses.gunship
	for s in g.get("shells"):
		if s.get("active"):
			var v = c.get("cannonSpeed") * dt
			s.mesh.position.x += s.get("vx") * v
			s.mesh.position.y += s.get("vy") * v
			s.mesh.position.z += s.get("vz") * v
			s.life -= dt
			s.mesh.rotation.x += SHELL_SPIN * dt
			pulse_flame(s.get("mesh"), s.get("life"))
			if s.get("mesh").position.x <= Rig.camera.position.x + 2.0 or s.get("life", NAN) <= 0.0:
				Robots.queue_boom(Rig.camera.position.x, 5.0, s.get("laneZ"), c.get("cannonBlastRadius"), true, c.get("cannonDamage"), 1.0, Sfx.sfx_tank_blast)
				s.active = false
				s.mesh.visible = false
				Rig.add_cam_shake(3.2)


static func wrap_angle(a):
	while a > PI:
		a -= PI * 2.0
	while a < -PI:
		a += PI * 2.0
	return a


static func update_missiles(g, dt):
	var c = Cfg.data.campaign.bosses.gunship
	for m in g.get("missiles"):
		if m.get("active"):
			var want = atan2(Rig.camera.position.z - m.get("mesh").position.z, Rig.camera.position.x - m.get("mesh").position.x)
			var cur = atan2(m.get("dirz"), m.get("dirx"))
			var turn = clampf(wrap_angle(want - cur), -c.get("missileTurnRadPerSec") * dt, c.get("missileTurnRadPerSec") * dt)
			cur += turn
			m.dirx = cos(cur)
			m.dirz = sin(cur)
			m.mesh.position.x += m.get("dirx") * m.get("speed") * dt
			m.mesh.position.z += m.get("dirz") * m.get("speed") * dt
			m.mesh.position.y += (MISSILE_CRUISE_Y - m.get("mesh").position.y) * minf(1.0, dt * 1.8)
			m.mesh.rotation.y = -cur
			m.life -= dt
			pulse_flame(m.get("mesh"), m.get("life"))
			if Kit.hypot(m.get("mesh").position.x - Rig.camera.position.x, m.get("mesh").position.z - Rig.camera.position.z) < St.player.get("radius") + 4.0:
				Robots.queue_boom(m.get("mesh").position.x, 5.0, m.get("mesh").position.z, c.get("missileBlastRadius"), true, c.get("missileDamage"), 1.0, Sfx.sfx_rocket_explode)
				m.active = false
				m.mesh.visible = false
				Rig.add_cam_shake(2.5)
			elif m.get("life", NAN) <= 0.0:
				m.active = false
				m.mesh.visible = false


static func projectile_hits(g):
	var c = Cfg.data.campaign.bosses.gunship
	for bi in range(St.bullets.size() - 1, -1, -1):
		var b = St.bullets[bi]
		var bx = b.get("mesh").position.x
		var bz = b.get("mesh").position.z
		var consumed = false
		for m in g.get("missiles"):
			if m.get("active") and Mth.seg_point_dist2(b.get("px"), 0.0, b.get("pz"), bx, 0.0, bz, m.get("mesh").position.x, 0.0, m.get("mesh").position.z) < pow(c.get("missileHitRadius"), 2.0):
				m.hp -= b.get("damage") if b.get("damage") != null else Cfg.data.weapons.bulletDamage
				St.stats.hits += 1.0
				Rig.scene.remove(b.get("mesh"))
				St.bullets.remove_at(bi)
				consumed = true
				if m.get("hp", NAN) <= 0.0:
					m.active = false
					m.mesh.visible = false
					Fx.explode_at(Vector3(m.get("mesh").position.x, 6.0, m.get("mesh").position.z), 8.0, 1.0, Sfx.sfx_rocket_explode)
				break
		if consumed or g.get("dead"):
			continue
		if Mth.seg_point_dist2(b.get("px"), 0.0, b.get("pz"), bx, 0.0, bz, g.get("parts").get("group").position.x, 0.0, g.get("parts").get("group").position.z) < pow(c.get("hitRadius"), 2.0):
			var dmg = b.get("damage") if b.get("damage") != null else Cfg.data.weapons.bulletDamage
			St.stats.hits += 1.0
			damage_combat_gunship(g, dmg)
			if b.get("explosive"):
				Fx.explode_at(Vector3(bx, b.get("mesh").position.y, bz), b.get("explodeR"), 1.0, b.get("boomSfx"))
			Rig.scene.remove(b.get("mesh"))
			St.bullets.remove_at(bi)


static func damage_combat_gunship(g, dmg):
	if not g or not g.get("active") or g.get("dead"):
		return false
	g.hp -= maxf(1.0, dmg)
	g.hitT = 1.0
	if g.get("hp", NAN) <= 0.0:
		kill_combat_gunship(g)
	return true


static func kill_combat_gunship(g):
	Achv.record_boss_achievement("gunship")
	g.hp = 0.0
	g.dead = true
	g.deathT = 0.0
	g.attackState = "dead"
	g.telegraph.visible = false
	clear_gunship_bullets()
	for s in g.get("shells"):
		s.active = false
		s.mesh.visible = false
	for m in g.get("missiles"):
		m.active = false
		m.mesh.visible = false
	St.stats.kills += 1.0
	Rig.add_cam_shake(5.0)
	Fx.explode_at(Vector3(g.get("parts").get("group").position.x, g.get("parts").get("group").position.y, g.get("parts").get("group").position.z), 12.0, 1.0, Sfx.sfx_tank_explode)


static func update_death(g, dt):
	g.deathT += dt
	var p = g.get("parts")
	var k = minf(1.0, g.get("deathT") / 4.2)
	p.rotor.rotation.y += dt * (15.0 * (1.0 - k))
	p.tailRotor.rotation.z += dt * (20.0 * (1.0 - k))
	g.gatSpin = maxf(0.0, g.get("gatSpin") - dt * 30.0)
	p.gatling.rotation.x += dt * g.get("gatSpin")
	p.materials.blur.opacity = 0.12 * (1.0 - k)
	p.materials.exhaust.opacity = 0.62 * maxf(0.0, 1.0 - k * 1.6)
	p.materials.warn.emissiveIntensity = Palette.EMISSIVE_MAX * 0.35 * maxf(0.0, 1.0 - k * 1.3)
	p.materials.sensor.emissiveIntensity = Palette.EMISSIVE_MAX * 0.72 * maxf(0.0, 1.0 - k * 1.8)
	p.group.rotation.x += dt * 0.55
	p.group.rotation.z += dt * 0.42
	p.group.position.y -= dt * (4.0 + 30.0 * k)
	p.group.position.x += dt * 26.0
	p.group.position.z += dt * 58.0
	if g.get("deathT", NAN) < 2.8 and floorf(g.get("deathT") * 7.0) != floorf((g.get("deathT") - dt) * 7.0):
		Fx.spawn_ground_puff(p.get("group").position.x, p.get("group").position.z, 0x4a4640, 4.0 + k * 5.0, p.get("group").position.y)
		Gore.spawn_gibs(p.get("group").position.x, p.get("group").position.y, p.get("group").position.z, 2.0, 1.0, 1.0, 1.1, Palette.PAL.gunmetal, 0.4)
	if not g.get("deathBlast") and g.get("deathT", NAN) >= 3.2:
		g.deathBlast = true
		Fx.explode_at(Vector3(p.get("group").position.x, maxf(4.0, p.get("group").position.y), p.get("group").position.z), 26.0, 1.0, Sfx.sfx_tank_explode)
		Rig.add_cam_shake(8.0)
	if g.get("deathT", NAN) >= 4.2:
		g.deathDone = true
		p.group.visible = false


static func aim_yaw(p, tx, tz, limit):
	var dx = tx - p.get("group").position.x
	var dz = tz - p.get("group").position.z
	return clampf(wrap_angle(atan2(dz, -dx) - p.get("group").rotation.y), -limit, limit)


static func update_combat_gunship(g, dt, ctx = {}):
	if not g or not g.get("active"):
		return
	if g.get("dead"):
		update_death(g, dt)
		return
	var c = Cfg.data.campaign.bosses.gunship
	var p = g.get("parts")
	g.hoverT += dt
	p.group.visible = true
	p.group.position.x = p.get("group").position.x if ctx.get("bossX") == null else ctx.get("bossX")
	p.group.position.z = Kit.or_(ctx.get("bossZ"), 0.0) + sin(g.get("hoverT") * 0.72) * 18.0
	p.group.position.y = 42.0 + sin(g.get("hoverT") * 2.1) * 2.2
	var drift = cos(g.get("hoverT") * 0.72)
	p.group.rotation.x = drift * 0.2
	p.group.rotation.y = -drift * 0.09
	p.group.rotation.z = sin(g.get("hoverT") * 2.1) * 0.035
	p.rotor.rotation.y += dt * 28.0
	p.tailRotor.rotation.z += dt * 34.0
	var tx = Rig.camera.position.x
	var tz = Rig.camera.position.z
	p.turret.rotation.y += (aim_yaw(p, tx, tz, 1.0) - p.get("turret").rotation.y) * minf(1.0, dt * 5.5)
	p.sensorRig.rotation.y += (aim_yaw(p, tx, tz, 1.2) - p.get("sensorRig").rotation.y) * minf(1.0, dt * 8.0)
	var spinning = g.get("attackState") == "mg" or g.get("attackState") == "telegraph" and g.get("attackIdx") == 0.0
	g.gatSpin += ((26.0 if spinning else 0.0) - g.get("gatSpin")) * minf(1.0, dt * 3.5)
	p.gatling.rotation.x += dt * g.get("gatSpin")
	var heat = 1.0 if g.get("attackState") == "mg" or g.get("attackState") == "missile" else 0.74 if g.get("attackState") == "telegraph" else 0.46
	var flick = 0.86 + sin(g.get("hoverT") * 14.0) * 0.14
	p.materials.exhaust.opacity = 0.32 + heat * 0.5 * flick
	for e in p.get("exhausts"):
		e.scale = Vector3(1.0, 0.8 + heat * 0.55, 1.0)
	p.materials.blur.opacity = 0.1 + heat * 0.06
	var enraged = g.get("hp", NAN) <= g.get("maxHp") * c.get("enrageHpFrac")
	var warn_base = 0.62 + sin(g.get("hoverT") * 7.0) * 0.2 if enraged else 0.35
	p.materials.warn.emissiveIntensity = Palette.EMISSIVE_MAX * clampf(warn_base, 0.0, 1.0)
	p.muzzleFlash.material.opacity *= maxf(0.0, 1.0 - dt * 18.0)
	if g.get("hitT", NAN) > 0.0:
		g.hitT = maxf(0.0, g.get("hitT") - dt * 4.0)
		p.materials.sensor.emissiveIntensity = Palette.EMISSIVE_MAX * (0.45 + g.get("hitT") * 0.5)
	else:
		p.materials.sensor.emissiveIntensity = Palette.EMISSIVE_MAX * 0.72
	projectile_hits(g)
	if g.get("dead"):
		return
	update_shells(g, dt)
	update_missiles(g, dt)
	update_attacks(g, dt, ctx)
