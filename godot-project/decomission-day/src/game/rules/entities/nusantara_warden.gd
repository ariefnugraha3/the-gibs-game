extends RefCounted

# port dari src/entities/nusantaraWarden.js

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
const NusantaraWardenDeath = preload("res://src/game/rules/entities/nusantara_warden_death.gd")
const Palette = preload("res://src/game/engine/palette_.gd")
const Rig = preload("res://src/game/engine/rig.gd")
const Robots = preload("res://src/game/rules/entities/robots.gd")
const Sfx = preload("res://src/game/engine/sfx.gd")
const St = preload("res://src/game/rules/core/st.gd")
const Tex = preload("res://src/game/engine/tex.gd")

const VISUAL := {revealSec = 1.45, armSec = 0.85}
const RIG := {
	coreRigY = 29.0, coreLocalY = 4.0, coreRadius = 9.0, hipRadius = 18.0, upperLen = 28.0,
	lowerLen = 24.0, footReach = 15.5,
}
const LEG_POSE := {
	hipY = 19.0, upper = -0.25, lower = 0.0, walkUpper = 0.08, walkLower = 0.12, jamUpper = -0.32,
	jamLower = 0.1, lowerBodyY = 1.0, footBodyY = 6.0, toeY = 5.0, minFloorClearance = 0.12,
}
const WARDEN_UNITS_PER_METER := Cfg.CAMP_M
const WARDEN_TARGET_SPAN_METERS := 19.0
const RIG_SPAN := WARDEN_TARGET_SPAN_METERS * WARDEN_UNITS_PER_METER / 2.0

static var TMP = null
static var WARDEN_BASE_SPAN = null
static var WARDEN_VISUAL_SCALE = null
static var RIG_TOP = null


static func _boot():
	TMP = Vector3()
	WARDEN_BASE_SPAN = RIG.get("hipRadius") + planar_x(LEG_POSE.get("upper"), RIG.get("upperLen"), -3.0) + planar_x(LEG_POSE.get("upper") + LEG_POSE.get("lower"), RIG.get("lowerLen"), -2.0) + planar_x(LEG_POSE.get("upper") + LEG_POSE.get("lower"), RIG.get("footReach"), LEG_POSE.get("toeY") + 1.0)
	WARDEN_VISUAL_SCALE = WARDEN_TARGET_SPAN_METERS * WARDEN_UNITS_PER_METER / (WARDEN_BASE_SPAN * 2.0)
	RIG_TOP = ws(RIG.get("coreRigY") + RIG.get("coreLocalY") + RIG.get("coreRadius"))


static func planar_x(angle, x, y):
	return cos(angle) * x - sin(angle) * y


static func ws(n):
	return n * WARDEN_VISUAL_SCALE


static func nusantara_warden_envelope():
	return {top = RIG_TOP, spanRadius = RIG_SPAN, centreY = RIG_TOP * 0.5}


static func C():
	return Cfg.data.campaign.bosses.warden


static func mesh(parent, geo, mat, x, y, z, rx = 0.0, ry = 0.0, rz = 0.0, cast = true, receive = true):
	var m = Msh.new(geo, mat)
	m.position = Vector3(x, y, z)
	m.rotation = Vector3(rx, ry, rz)
	m.cast_shadow = Kit.truthy(cast)
	m.receive_shadow = Kit.truthy(receive)
	parent.add(m)
	return m


static func wrap_(a):
	while a > PI:
		a -= PI * 2.0
	while a < -PI:
		a += PI * 2.0
	return a


static func turn(current, target, speed, dt):
	return current + clampf(wrap_(target - current), -speed * dt, speed * dt)


static func projectile_mesh_types(root):
	var types = []
	var _fn1 = func(o):
		if Kit.g(Kit.g(o, "geometry"), "type"):
			types.append(o.get("geometry").get("type"))
	Kit.opt_call(Kit.g(root, "traverse"), [_fn1])
	return types


static func materials():
	return {
		armor = Mtl.lambert({color = Palette.PAL.gunmetal}),
		armorDark = Mtl.lambert({color = Palette.PAL.ink}), plate = Mtl.lambert({color = 0x555c62}),
		steel = Mtl.lambert({color = Palette.PAL.steel}), joint = Mtl.lambert({color = Palette.PAL.rubber}),
		core = Mtl.lambert({color = Palette.PAL.hazard, emissive = Palette.PAL.hazard, emissiveIntensity = Palette.EMISSIVE_MAX * 0.7}),
		capacitor = Mtl.lambert({
			color = Palette.PAL.amberDim, emissive = Palette.PAL.amberDim,
			emissiveIntensity = Palette.EMISSIVE_MAX * 0.54,
		}),
		coupling = Mtl.lambert({
			color = Palette.PAL.techDim, emissive = Palette.PAL.techDim,
			emissiveIntensity = Palette.EMISSIVE_MAX * 0.62,
		}),
		shield = Mtl.basic({
			color = Palette.PAL.tech, transparent = true, opacity = 0.32, depthWrite = false, toneMapped = false,
			side = Mtl.DOUBLE_SIDE,
		}),
		warning = Mtl.basic({
			color = Palette.PAL.hazard, transparent = true, opacity = 0.35, depthWrite = false,
			toneMapped = false, side = Mtl.DOUBLE_SIDE,
		}),
		warningPale = Mtl.basic({color = Palette.PAL.white, transparent = true, opacity = 0.65, depthWrite = false, toneMapped = false}),
		projectile = Mtl.basic({color = Palette.PAL.amber, toneMapped = false}),
		attackCharge = Mtl.basic({color = Palette.PAL.amber, transparent = true, opacity = 0.72, depthWrite = false, toneMapped = false}),
	}


static func build_leg(parent, index, m):
	var a = index * PI * 2.0 / 6.0
	var hip = Grp.new()
	hip.position = Vector3(cos(a) * RIG.get("hipRadius"), LEG_POSE.get("hipY"), sin(a) * RIG.get("hipRadius"))
	hip.rotation.y = -a
	parent.add(hip)
	mesh(hip, Geo.sphere(5.2, 9.0, 7.0), m.get("joint"), 0.0, 0.0, 0.0)
	var upper = Grp.new()
	upper.rotation.z = LEG_POSE.get("upper")
	hip.add(upper)
	mesh(upper, Geo.box(RIG.get("upperLen"), 7.0, 9.0), m.get("armor"), RIG.get("upperLen") * 0.5, -1.0, 0.0)
	mesh(upper, Geo.box(18.0, 2.0, 10.0), m.get("plate"), 11.0, 3.6, 0.0, 0.0, 0.0, -0.08)
	for k in 3:
		mesh(upper, Geo.box(2.0, 8.0, 10.0), m.get("steel"), 7.0 + k * 7.0, -1.0, 0.0, 0.0, 0.0, 0.0, false, false)
	var knee = Grp.new()
	knee.position = Vector3(RIG.get("upperLen"), -3.0, 0.0)
	upper.add(knee)
	mesh(knee, Geo.cylinder(5.0, 5.0, 11.0, 10.0), m.get("joint"), 0.0, 0.0, 0.0, PI / 2.0)
	var lower = Grp.new()
	lower.rotation.z = LEG_POSE.get("lower")
	knee.add(lower)
	mesh(lower, Geo.box(RIG.get("lowerLen"), 6.0, 8.0), m.get("armorDark"), RIG.get("lowerLen") * 0.5, LEG_POSE.get("lowerBodyY"), 0.0)
	mesh(lower, Geo.box(16.0, 2.0, 9.0), m.get("steel"), 10.0, 2.7, 0.0, 0.0, 0.0, -0.05, false, false)
	var foot = Grp.new()
	foot.position = Vector3(RIG.get("lowerLen"), -2.0, 0.0)
	lower.add(foot)
	mesh(foot, Geo.box(17.0, 5.0, 13.0), m.get("armor"), 4.0, LEG_POSE.get("footBodyY"), 0.0)
	for z in [-4.0, 0.0, 4.0]:
		mesh(foot, Geo.box(11.0, 2.0, 2.4), m.get("steel"), 10.0, LEG_POSE.get("toeY"), z, 0.0, 0.0, 0.0, false, false)
	return {
		index = index, a = a, hip = hip, upper = upper, knee = knee, lower = lower, foot = foot,
		baseUpper = LEG_POSE.get("upper"), baseLower = LEG_POSE.get("lower"),
	}


static func build_weak_target_fx(rig, kind):
	var flash_mat = Mtl.basic({color = Palette.PAL.white, transparent = true, opacity = 0.0, depthWrite = false, toneMapped = false})
	var spark_mat = Mtl.basic({color = Palette.PAL.amber, transparent = true, opacity = 0.0, depthWrite = false, toneMapped = false})
	var flash = mesh(rig, Geo.cylinder(7.3, 8.0, 18.2, 10.0), flash_mat, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, false, false) if kind == "capacitor" else mesh(rig, Geo.box(29.0, 13.5, 15.5), flash_mat, 4.5, 0.0, 0.0, 0.0, 0.0, 0.0, false, false)
	flash.visible = false
	var sparks = []
	for i in 6:
		var a = i * PI * 2.0 / 6.0
		var q = mesh(rig, Geo.box(0.65, 0.65, 2.6), spark_mat, 0.0, 0.0, 0.0, 0.0, -a, 0.0, false, false)
		q.visible = false
		q.user_data.hitDx = cos(a)
		q.user_data.hitDz = sin(a)
		q.user_data.hitLift = 0.45 + fmod(i, 3.0) * 0.25
		sparks.append(q)
	var bar_y = 12.0 if kind == "capacitor" else 9.0
	var bar_back = mesh(rig, Geo.box(17.0, 0.7, 2.5), Mtl.basic({color = Palette.PAL.ink, transparent = true, opacity = 0.82, depthWrite = false, toneMapped = false}), 0.0, bar_y, 0.0, 0.0, 0.0, 0.0, false, false)
	var bar_fill = mesh(rig, Geo.box(15.0, 0.9, 1.5), Mtl.basic({
		color = Palette.PAL.amber if kind == "capacitor" else Palette.PAL.tech, transparent = true,
		opacity = 0.95, depthWrite = false, toneMapped = false,
	}), 0.0, bar_y + 0.45, 0.0, 0.0, 0.0, 0.0, false, false)
	bar_fill.visible = false
	bar_back.visible = bar_fill.visible
	return {flash = flash, sparks = sparks, barBack = bar_back, barFill = bar_fill, hitT = 0.0, hits = 0.0}


static func build_nusantara_warden_mesh():
	Tex.ground_off()
	var m = materials()
	var group = Grp.new()
	group.name = "Nusantara-Warden"
	group.scale = Vector3.ONE * WARDEN_VISUAL_SCALE
	var hull = Grp.new()
	mesh(hull, Geo.cylinder(25.0, 31.0, 12.0, 12.0), m.get("armorDark"), 0.0, 10.0, 0.0)
	mesh(hull, Geo.cylinder(31.0, 26.0, 9.0, 12.0), m.get("armor"), 0.0, 19.0, 0.0)
	mesh(hull, Geo.cylinder(22.0, 27.0, 7.0, 12.0), m.get("plate"), 0.0, 26.0, 0.0)
	mesh(hull, Geo.box(25.0, 9.0, 20.0), m.get("armor"), -29.0, 17.0, 0.0, 0.0, 0.0, -0.18)
	mesh(hull, Geo.cone(11.0, 18.0, 6.0), m.get("plate"), -46.0, 17.0, 0.0, 0.0, 0.0, PI / 2.0)
	for i in 6:
		var a = i * PI * 2.0 / 6.0
		mesh(hull, Geo.box(24.0, 5.0, 15.0), m.get("armor"), cos(a) * 27.0, 15.0, sin(a) * 27.0, 0.0, -a, 0.0)
		mesh(hull, Geo.box(13.0, 2.5, 16.0), m.get("plate") if i == 3.0 else m.get("armorDark"), cos(a) * 30.0, 20.0, sin(a) * 30.0, 0.0, -a, 0.0, false, false)
	group.add(Batch.merge_object_in_place(hull))
	var legs = []
	for i in 6:
		legs.append(build_leg(group, i, m))
	var core_rig = Grp.new()
	core_rig.position.y = RIG.get("coreRigY")
	group.add(core_rig)
	mesh(core_rig, Geo.cylinder(13.0, 16.0, 12.0, 12.0), m.get("armorDark"), 0.0, 0.0, 0.0)
	var core = mesh(core_rig, Geo.icosahedron(RIG.get("coreRadius"), 1.0), m.get("core"), 0.0, RIG.get("coreLocalY"), 0.0, 0.0, 0.0, 0.0, false, false)
	var attack_charge = mesh(core_rig, Geo.icosahedron(12.5, 1.0), m.get("attackCharge"), 0.0, 4.0, 0.0, 0.0, 0.0, 0.0, false, false)
	attack_charge.visible = false
	var shutters = []
	for i in 8:
		var a = i * PI / 4.0
		var q = mesh(core_rig, Geo.box(9.0, 13.0, 3.0), m.get("armor"), cos(a) * 13.0, 4.0, sin(a) * 13.0, 0.0, -a, 0.0)
		shutters.append(q)
	var shield = Grp.new()
	shield.position.y = 22.0
	group.add(shield)
	var arc = C().get("shield").get("arcDeg") * PI / 180.0
	var shield_arc = mesh(shield, Geo.cylinder(43.0, 43.0, 32.0, 32.0, 1.0, true, -PI / 2.0 - arc / 2.0, arc), m.get("shield"), 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, false, false)
	var shield_lock = mesh(shield, Geo.cylinder(35.0, 35.0, 36.0, 48.0, 1.0, true), Kit.clone(m.get("shield")), 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, false, false)
	shield_lock.visible = false
	var shield_edges = Grp.new()
	shield.add(shield_edges)
	var edge_mat = Mtl.basic({
		color = Palette.PAL.tech, transparent = true, opacity = 0.9, depthWrite = false, toneMapped = false,
		side = Mtl.DOUBLE_SIDE,
	})
	for y in [-16.0, 0.0, 16.0]:
		var geo = Geo.ring(42.4, 43.6, 40.0, 1.0, PI - arc / 2.0, arc)
		geo.rotate_x(PI / 2.0)
		mesh(shield_edges, geo, edge_mat, 0.0, y, 0.0, 0.0, 0.0, 0.0, false, false)
	for i in 7:
		var a = PI - arc / 2.0 + arc * i / 6.0
		mesh(shield_edges, Geo.box(0.7, 32.0, 0.7), edge_mat, cos(a) * 43.0, 0.0, sin(a) * 43.0, 0.0, 0.0, 0.0, false, false)
	var shield_lock_edges = Grp.new()
	shield.add(shield_lock_edges)
	for y in [-18.0, 0.0, 18.0]:
		var geo = Geo.ring(34.5, 35.5, 48.0)
		geo.rotate_x(-PI / 2.0)
		mesh(shield_lock_edges, geo, edge_mat, 0.0, y, 0.0, 0.0, 0.0, 0.0, false, false)
	var capacitors = []
	for i in Kit.count(C().get("capacitors").get("count")):
		var a = PI + (i - (C().get("capacitors").get("count") - 1.0) / 2.0) * 0.62
		var rig = Grp.new()
		rig.position = Vector3(cos(a) * 29.0, 30.0, sin(a) * 29.0)
		group.add(rig)
		mesh(rig, Geo.cylinder(5.8, 6.8, 17.0, 10.0), m.get("capacitor"), 0.0, 0.0, 0.0)
		var k = -1.0
		while k <= 1.0:
			mesh(rig, Geo.torus(6.5, 0.7, 6.0, 12.0), m.get("steel"), 0.0, k * 5.5, 0.0, PI / 2.0, 0.0, 0.0, false, false)
			k += 1.0
		mesh(rig, Geo.box(4.0, 13.0, 4.0), m.get("armorDark"), -6.0, 0.0, 0.0)
		capacitors.append({
			index = i, rig = rig, hp = 0.0, maxHp = 0.0, alive = true, exposed = false, baseX = rig.position.x,
			baseY = rig.position.y, baseZ = rig.position.z,
			hitShape = {minX = -8.0, maxX = 8.0, step = 8.0, radius = ws(10.0)},
			fx = build_weak_target_fx(rig, "capacitor"),
		})
	var couplings = []
	for i in Kit.count(C().get("couplings").get("count")):
		var a = PI / 2.0 if i else -PI / 2.0
		var rig = Grp.new()
		rig.position = Vector3(cos(a) * 34.0, 16.0, sin(a) * 34.0)
		group.add(rig)
		mesh(rig, Geo.box(18.0, 11.0, 13.0), m.get("armorDark"), 0.0, 0.0, 0.0)
		mesh(rig, Geo.cylinder(5.0, 5.0, 20.0, 10.0), m.get("coupling"), 8.0, 0.0, 0.0, 0.0, 0.0, PI / 2.0, false, false)
		for k in 3:
			mesh(rig, Geo.torus(5.6, 0.7, 6.0, 12.0), m.get("steel"), 1.0 + k * 7.0, 0.0, 0.0, 0.0, PI / 2.0, 0.0, false, false)
		couplings.append({
			index = i, rig = rig, hp = 0.0, maxHp = 0.0, alive = true, exposed = false, baseX = rig.position.x,
			baseY = rig.position.y, baseZ = rig.position.z,
			hitShape = {minX = -10.0, maxX = 20.0, step = 7.5, radius = ws(11.0)},
			fx = build_weak_target_fx(rig, "coupling"),
		})
	Tex.ground_on()
	return {
		group = group, legs = legs, coreRig = core_rig, core = core, attackCharge = attack_charge,
		shutters = shutters, shield = shield, shieldArc = shield_arc, shieldLock = shield_lock,
		shieldEdges = shield_edges, shieldLockEdges = shield_lock_edges, capacitors = capacitors,
		couplings = couplings, materials = m,
	}


static func make_rail_pool(parent):
	var out = []
	for i in Kit.count(C().get("rail").get("poolSize")):
		var shot = make_rail_shot()
		shot.visible = false
		parent.add(shot)
		var trail = make_rail_trail()
		trail.visible = false
		parent.add(trail)
		out.append({
			shot = shot, trail = trail, active = false, warned = false, t = 0.0, sx = 0.0, sz = 0.0, dx = 1.0,
			dz = 0.0, traveled = 0.0, hit = false,
		})
	return out


static func make_rail_shot():
	var g = Grp.new()
	g.name = "Warden-Rail-Lance"
	var core_mat = Mtl.basic({color = Palette.PAL.white, toneMapped = false})
	var shell_mat = Mtl.basic({color = Palette.PAL.amber, transparent = true, opacity = 0.86, depthWrite = false, toneMapped = false})
	var ring_mat = Mtl.basic({color = Palette.PAL.tech, transparent = true, opacity = 0.78, depthWrite = false, toneMapped = false})
	var shell = mesh(g, Geo.octahedron(1.0, 0.0), shell_mat, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, false, false)
	shell.scale = Vector3(ws(28.0), ws(4.4), C().get("rail").get("width") * 0.34)
	var core = mesh(g, Geo.octahedron(1.0, 0.0), core_mat, ws(4.0), 0.0, 0.0, 0.0, 0.0, 0.0, false, false)
	core.scale = Vector3(ws(20.0), ws(2.2), C().get("rail").get("width") * 0.18)
	mesh(g, Geo.cone(ws(4.8), ws(12.0), 6.0), shell_mat, ws(25.0), 0.0, 0.0, 0.0, 0.0, -PI / 2.0, false, false)
	mesh(g, Geo.cone(ws(5.5), ws(10.0), 6.0), shell_mat, ws(-25.0), 0.0, 0.0, 0.0, 0.0, PI / 2.0, false, false)
	for x in [-13.0, 3.0, 18.0]:
		mesh(g, Geo.torus(C().get("rail").get("width") * 0.26, ws(0.45), 6.0, 12.0), ring_mat, ws(x), 0.0, 0.0, 0.0, PI / 2.0, 0.0, false, false)
	return g


static func make_rail_trail():
	var g = Grp.new()
	g.name = "Warden-Rail-Wake"
	var wake_mat = Mtl.basic({
		color = Palette.PAL.amber, transparent = true, opacity = 0.42, depthWrite = false,
		toneMapped = false, side = Mtl.DOUBLE_SIDE,
	})
	var core_mat = Mtl.basic({color = Palette.PAL.white, transparent = true, opacity = 0.36, depthWrite = false, toneMapped = false})
	var ring_mat = Mtl.basic({color = Palette.PAL.hazard, transparent = true, opacity = 0.32, depthWrite = false, toneMapped = false})
	mesh(g, Geo.cylinder(ws(1.2), C().get("rail").get("width") * 0.42, ws(66.0), 8.0, 1.0, true), wake_mat, 0.0, 0.0, 0.0, 0.0, 0.0, -PI / 2.0, false, false)
	mesh(g, Geo.cylinder(ws(0.7), ws(1.9), ws(56.0), 6.0, 1.0, true), core_mat, ws(4.0), 0.0, 0.0, 0.0, 0.0, -PI / 2.0, false, false)
	for x in [-28.0, -12.0, 8.0]:
		mesh(g, Geo.torus(C().get("rail").get("width") * (0.22 + (x + 28.0) * 0.004), ws(0.35), 6.0, 12.0), ring_mat, ws(x), 0.0, 0.0, 0.0, PI / 2.0, 0.0, false, false)
	return g


static func make_burst_pool(parent):
	var out = []
	for i in Kit.count(C().get("burst").get("poolSize")):
		var burst = make_burst_shot()
		burst.visible = false
		parent.add(burst)
		out.append({mesh = burst, active = false, dx = 0.0, dz = 0.0, life = 0.0, px = 0.0, pz = 0.0})
	return out


static func make_burst_shot():
	var g = Grp.new()
	g.name = "Warden-Burst-Shard"
	var shell_mat = Mtl.basic({color = Palette.PAL.amber, transparent = true, opacity = 0.72, depthWrite = false, toneMapped = false})
	var core_mat = Mtl.basic({color = Palette.PAL.white, toneMapped = false})
	var tech_mat = Mtl.basic({color = Palette.PAL.tech, transparent = true, opacity = 0.62, depthWrite = false, toneMapped = false})
	var shell = mesh(g, Geo.icosahedron(ws(5.2), 0.0), shell_mat, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, false, false)
	shell.scale = Vector3(1.05, 1.2, 0.86)
	mesh(g, Geo.octahedron(ws(3.1), 0.0), core_mat, 0.0, 0.0, 0.0, 0.0, PI / 4.0, 0.0, false, false)
	mesh(g, Geo.torus(ws(5.8), ws(0.45), 6.0, 12.0), tech_mat, 0.0, 0.0, 0.0, PI / 2.0, 0.0, 0.0, false, false)
	for i in 4:
		var a = i * PI / 2.0
		mesh(g, Geo.cone(ws(1.8), ws(6.5), 5.0), shell_mat, cos(a) * ws(5.5), 0.0, sin(a) * ws(5.5), 0.0, -a - PI / 2.0, PI / 2.0, false, false)
	return g


static func make_sector_pool(parent):
	var out = []
	var angle = PI * 2.0 / 3.0 - C().get("sector").get("gapDeg") * PI / 180.0
	for i in Kit.count(C().get("sector").get("poolSize")):
		var geo = Geo.ring(0.0, C().get("sector").get("radius"), 28.0, 1.0, -angle / 2.0, angle)
		geo.rotate_x(PI / 2.0)
		var mesh2 = Msh.new(geo, Mtl.basic({
			color = Palette.PAL.hazard, transparent = true, opacity = 0.34, depthWrite = false,
			toneMapped = false, side = Mtl.DOUBLE_SIDE,
		}))
		mesh2.visible = false
		parent.add(mesh2)
		var crest_geo = Geo.cylinder(C().get("sector").get("radius"), C().get("sector").get("radius"), 12.0, 28.0, 1.0, true, PI / 2.0 - angle / 2.0, angle)
		var crest = Msh.new(crest_geo, Mtl.basic({
			color = Palette.PAL.amber, transparent = true, opacity = 0.85, depthWrite = false,
			toneMapped = false, side = Mtl.DOUBLE_SIDE,
		}))
		crest.visible = false
		parent.add(crest)
		out.append({mesh = mesh2, crest = crest, active = false, angle = 0.0, impactT = 0.0})
	return out


static func make_stomp_warnings(parent):
	var out = []
	for i in 6:
		var geo = Geo.ring(0.0, C().get("stomp").get("radius"), 26.0)
		geo.rotate_x(-PI / 2.0)
		var mesh2 = Msh.new(geo, Mtl.basic({
			color = Palette.PAL.hazard, transparent = true, opacity = 0.48, depthWrite = false,
			toneMapped = false, side = Mtl.DOUBLE_SIDE,
		}))
		mesh2.visible = false
		parent.add(mesh2)
		var edge_geo = Geo.ring(C().get("stomp").get("radius") * 0.96, C().get("stomp").get("radius"), 48.0)
		edge_geo.rotate_x(-PI / 2.0)
		var edge = Msh.new(edge_geo, Mtl.basic({
			color = Palette.PAL.amber, transparent = true, opacity = 0.9, depthWrite = false, toneMapped = false,
			side = Mtl.DOUBLE_SIDE,
		}))
		edge.visible = false
		parent.add(edge)
		out.append({mesh = mesh2, edge = edge, active = false, impactT = 0.0, radius = C().get("stomp").get("radius")})
	return out


static func make_whirlwind_fx(parent):
	var group = Grp.new()
	parent.add(group)
	group.visible = false
	for i in 4:
		var geo = Geo.cylinder(C().get("whirlwind").get("radius"), C().get("whirlwind").get("radius") * 0.94, 4.0, 32.0, 1.0, true, i * PI / 2.0, PI / 3.0)
		var blade = mesh(group, geo, Mtl.basic({
			color = Palette.PAL.white if fmod(i, 2.0) else Palette.PAL.amber, transparent = true, opacity = 0.72,
			depthWrite = false, toneMapped = false, side = Mtl.DOUBLE_SIDE,
		}), 0.0, 7.0 + i * 5.0, 0.0, 0.0, 0.0, 0.0, false, false)
		blade.user_data.whirlBaseY = blade.position.y
		blade.user_data.whirlBaseOpacity = blade.get("material").get("opacity")
	var geo = Geo.ring(C().get("whirlwind").get("radius") * 0.96, C().get("whirlwind").get("radius"), 64.0)
	geo.rotate_x(-PI / 2.0)
	var ring = mesh(group, geo, Mtl.basic({
		color = Palette.PAL.hazard, transparent = true, opacity = 0.8, depthWrite = false,
		toneMapped = false, side = Mtl.DOUBLE_SIDE,
	}), 0.0, 0.9, 0.0, 0.0, 0.0, 0.0, false, false)
	ring.user_data.whirlBaseY = ring.position.y
	ring.user_data.whirlBaseOpacity = ring.get("material").get("opacity")
	return group


static func create_nusantara_warden(parent = Rig.scene):
	var parts = build_nusantara_warden_mesh()
	parent.add(parts.get("group"))
	var fx_root = Grp.new()
	fx_root.name = "Nusantara-Warden-Fixed-Hazard-Pool"
	parent.add(fx_root)
	var w = {
		parts = parts, fxRoot = fx_root, rails = make_rail_pool(fx_root), bursts = make_burst_pool(fx_root),
		sectors = make_sector_pool(fx_root), stomps = make_stomp_warnings(fx_root),
		whirlwindFx = make_whirlwind_fx(fx_root), active = false, phase = "dormant", hp = 0.0, maxHp = 0.0,
		score = 0.0, phaseT = 0.0, attackState = "cooldown", attackT = 0.0, attackIndex = 0.0,
		burstLeft = 0.0, burstT = 0.0, hitT = 0.0, animT = 0.0, sectorBase = 0.0, moveCycleT = 0.0,
		whirlRecoverSec = 0.0, dead = false, deathDone = false, callbacks = {}, arena = null, home = null,
		awarded = false, jamSerial = 0.0,
	}
	NusantaraWardenDeath.build_nusantara_warden_death(w)
	reset_nusantara_warden(w)
	return w


static func clear_hazards(w):
	for r in w.get("rails"):
		r.warned = false
		r.active = r.get("warned")
		r.trail.visible = false
		r.shot.visible = r.get("trail").visible
	for b in w.get("bursts"):
		b.active = false
		b.mesh.visible = false
	for s in w.get("sectors"):
		s.active = false
		s.impactT = 0.0
		s.crest.visible = false
		s.mesh.visible = s.get("crest").visible
	for s in w.get("stomps"):
		s.active = false
		s.impactT = 0.0
		s.edge.visible = false
		s.mesh.visible = s.get("edge").visible
	w.whirlwindFx.visible = false
	Sfx.stop_ambient_loop("warden_whirlwind")
	reset_whirlwind_fx_pose(w)
	w.whirlContact = 0.0
	w.whirlRecoverSec = 0.0
	w.railLeft = 0.0
	w.railT = 0.0
	w.burstVolley = 0.0
	w.burstLeft = 0.0
	w.burstT = 0.0


static func reset_whirlwind_fx_pose(w):
	w.whirlwindFx.scale = Vector3(1.0, 1.0, 1.0)
	for part in w.get("whirlwindFx").get_children():
		part.rotation.y = 0.0
		part.position.y = Kit.nn(part.user_data.get("whirlBaseY"), part.position.y)
		if Kit.g(part, "material") != null and part.user_data.get("whirlBaseOpacity") != null:
			part.material.opacity = part.user_data.get("whirlBaseOpacity")


static func reset_nusantara_warden(w, opts = {}):
	if not w:
		return
	NusantaraWardenDeath.reset_nusantara_warden_death(w)
	var cfg = C()
	w.hp = cfg.get("hp")
	w.maxHp = cfg.get("hp")
	w.score = cfg.get("score")
	w.active = not (not opts.get("active"))
	w.phase = Kit.or_(opts.get("phase"), "dormant")
	w.phaseT = 0.0
	w.attackState = "cooldown"
	w.attackT = cfg.get("attackGapSec")
	w.attackIndex = 0.0
	w.hitT = 0.0
	w.animT = 0.0
	w.sectorBase = 0.0
	w.moveCycleT = 0.0
	w.chaseSide = 1.0
	w.whirlRecoverSec = 0.0
	w.dead = false
	w.deathDone = false
	w.dropHeight = 0.0
	w.dropSec = 0.0
	w.dropHover = 0.0
	w.landed = false
	w.awarded = false
	w.jamSerial = 0.0
	w.callbacks = Kit.or_(opts.get("callbacks"), {})
	w.arena = Kit.or_(Kit.or_(opts.get("arena"), w.get("arena")), {x = Kit.or_(Kit.g(opts, "x"), 0.0), z = Kit.or_(Kit.g(opts, "z"), 0.0), radius = 280.0})
	w.groundY = Kit.nn(opts.get("groundY"), 0.0)
	w.hazardY = Kit.nn(opts.get("hazardY"), w.get("groundY") + 0.75)
	w.home = Kit.or_(Kit.or_(opts.get("home"), w.get("home")), {x = Kit.or_(Kit.g(opts, "x"), 0.0), z = Kit.or_(Kit.g(opts, "z"), 0.0)})
	var p = w.get("parts")
	p.group.visible = Kit.truthy(w.get("active"))
	p.group.position = Vector3(Kit.nn(Kit.g(opts, "x"), Kit.g(w.get("home"), "x")), Kit.or_(Kit.g(opts, "y"), 0.0), Kit.nn(Kit.g(opts, "z"), Kit.g(w.get("home"), "z")))
	p.group.rotation = Vector3(0.0, Kit.or_(opts.get("yaw"), 0.0), 0.0)
	p.group.scale = Vector3.ONE * WARDEN_VISUAL_SCALE
	p.coreRig.position = Vector3(0.0, RIG.get("coreRigY"), 0.0)
	p.coreRig.rotation = Vector3(0.0, 0.0, 0.0)
	p.core.scale = Vector3.ONE * 1.0
	p.attackCharge.visible = false
	p.attackCharge.scale = Vector3.ONE * 1.0
	p.attackCharge.material.opacity = 0.72
	p.core.material.emissiveIntensity = Palette.EMISSIVE_MAX * 0.7
	p.shield.visible = false
	p.shield.rotation = Vector3(0.0, 0.0, 0.0)
	p.shieldLockEdges.visible = false
	p.shieldLock.visible = p.get("shieldLockEdges").visible
	p.shieldEdges.visible = true
	p.shieldArc.visible = p.get("shieldEdges").visible
	p.shieldArc.material.opacity = 0.26
	for q in p.get("shutters"):
		q.rotation = Vector3(0.0, 0.0, 0.0)
		q.position.y = 4.0
	for leg in p.get("legs"):
		leg.hip.rotation.z = 0.0
		leg.hip.rotation.x = leg.get("hip").rotation.z
		leg.upper.rotation.z = leg.get("baseUpper")
		leg.lower.rotation.z = leg.get("baseLower")
		leg.foot.rotation = Vector3(0.0, 0.0, 0.0)
	for cap in p.get("capacitors"):
		cap.maxHp = cfg.get("capacitors").get("hp")
		cap.hp = cap.get("maxHp")
		cap.alive = true
		cap.exposed = false
		cap.rig.position = Vector3(cap.get("baseX"), cap.get("baseY"), cap.get("baseZ"))
		cap.rig.visible = true
		cap.rig.rotation = Vector3(0.0, 0.0, 0.0)
		cap.rig.scale = Vector3.ONE * 1.0
		reset_weak_target_fx(cap)
	for coupling in p.get("couplings"):
		coupling.maxHp = cfg.get("couplings").get("hp")
		coupling.hp = coupling.get("maxHp")
		coupling.alive = true
		coupling.exposed = false
		coupling.rig.visible = true
		coupling.rig.position = Vector3(coupling.get("baseX"), coupling.get("baseY"), coupling.get("baseZ"))
		coupling.rig.rotation = Vector3(0.0, 0.0, 0.0)
		coupling.rig.scale = Vector3.ONE * 1.0
		reset_weak_target_fx(coupling)
	clear_hazards(w)


static func activate_nusantara_warden(w, callbacks = null, opts = {}):
	if not w or w.get("dead"):
		return false
	if callbacks:
		w.callbacks = callbacks
	w.active = true
	w.parts.group.visible = true
	w.attackState = "cooldown"
	clear_hazards(w)
	var d = Kit.or_(C().get("descent"), {})
	var height = maxf(0.0, opts.get("dropHeight") if opts.get("dropHeight") != null else Kit.or_(d.get("heightUnits"), 0.0))
	if Kit.truthy(opts.get("drop")) and height > 0.0:
		w.dropHeight = height
		w.dropSec = maxf(0.1, opts.get("dropSec") if opts.get("dropSec") != null else Kit.or_(d.get("sec"), 3.0))
		w.dropHover = maxf(0.0, opts.get("hoverSec") if opts.get("hoverSec") != null else Kit.or_(d.get("hoverSec"), 0.0))
		w.landed = false
		w.parts.group.position.y = height
		w.phase = "descent"
		w.phaseT = 0.0
		Kit.opt_call(w.get("callbacks").get("onPhase"), ["descent", w])
		return true
	w.dropHeight = 0.0
	w.dropSec = 0.0
	w.dropHover = 0.0
	w.landed = true
	w.parts.group.position.y = 0.0
	w.phase = "reveal"
	w.phaseT = 0.0
	Kit.opt_call(w.get("callbacks").get("onPhase"), ["reveal", w])
	return true


static func update_descent(w, dt):
	var hover = Kit.or_(w.get("dropHover"), 0.0)
	var k = minf(1.0, maxf(0.0, w.get("phaseT") - hover) / maxf(0.1, w.get("dropSec")))
	w.parts.group.position.y = w.get("dropHeight") * (1.0 - pow(k, 1.9)) + (sin(w.get("phaseT") * 7.5) * 1.2 if w.get("phaseT", NAN) < hover else 0.0)
	w.parts.core.material.emissiveIntensity = minf(Palette.EMISSIVE_MAX, 0.35 + k * 0.5 + sin(w.get("animT") * 9.0) * 0.06)
	w.animT += dt
	var brace = (k - 0.55) / 0.45 if k > 0.55 else 0.0
	for leg in w.get("parts").get("legs"):
		leg.upper.rotation.z += (leg.get("baseUpper") - brace * 0.22 - leg.get("upper").rotation.z) * minf(1.0, dt * 7.0)
	if k < 1.0:
		return
	w.parts.group.position.y = 0.0
	if not w.get("landed"):
		w.landed = true
		var d = Kit.or_(C().get("descent"), {})
		Rig.add_cam_shake(maxf(0.0, Kit.or_(d.get("impactShake"), 0.0)))
		Sfx.play_sfx(Sfx.sfx_warden_stomp, 0.9)
		Fx.explode_at(Vector3(w.get("parts").get("group").position.x, 4.0, w.get("parts").get("group").position.z), 22.0, 0.0)
		for i in 6:
			var a = i * PI / 3.0
			Fx.spawn_ground_puff(w.get("parts").get("group").position.x + cos(a) * C().get("bodyRadius"), w.get("parts").get("group").position.z + sin(a) * C().get("bodyRadius"), Palette.PAL.concrete, 9.0, 1.1)
		Kit.opt_call(w.get("callbacks").get("onLand"), [w])
	set_phase(w, "reveal")


static func set_phase(w, phase):
	w.phase = phase
	w.phaseT = 0.0
	clear_hazards(w)
	w.moveCycleT = 0.0
	w.attackState = "cooldown"
	w.attackT = C().get("attackGapSec")
	Kit.opt_call(w.get("callbacks").get("onPhase"), [phase, w])


static func start_jam(w, phase):
	set_phase(w, phase)
	w.jamSerial += 1.0
	w.parts.shield.visible = true
	if phase == "jam1":
		for q in w.get("parts").get("capacitors"):
			q.exposed = q.get("alive")
	else:
		for q in w.get("parts").get("couplings"):
			q.exposed = q.get("alive")
	Kit.opt_call(w.get("callbacks").get("onJamStart"), [phase, w])


static func end_jam(w, next):
	var prior = w.get("phase")
	if prior == "jam1":
		for q in w.get("parts").get("capacitors"):
			q.exposed = false
	else:
		for q in w.get("parts").get("couplings"):
			q.exposed = false
	set_phase(w, next)
	Kit.opt_call(w.get("callbacks").get("onJamEnd"), [prior, w])


static func target_world(w, target, out = TMP):
	out = target.get("rig").position
	out = w.get("parts").get("group").local_to_world(out)
	return out


static func reset_weak_target_fx(target):
	var fx = target.get("fx")
	if not Kit.truthy(fx):
		return
	fx.hitT = 0.0
	fx.hits = 0.0
	fx.flash.visible = false
	fx.flash.material.opacity = 0.0
	fx.flash.scale = Vector3.ONE * 1.0
	fx.barFill.visible = false
	fx.barBack.visible = fx.get("barFill").visible
	fx.barFill.scale = Vector3(1.0, 1.0, 1.0)
	fx.barFill.position.x = 0.0
	for spark in fx.get("sparks"):
		spark.visible = false
		spark.material.opacity = 0.0
		spark.position = Vector3(0.0, 0.0, 0.0)
		spark.scale = Vector3.ONE * 1.0


static func remove_bullet(index, b):
	if b.get("explosive"):
		Fx.explode_at(Vector3(b.get("mesh").position.x, b.get("mesh").position.y, b.get("mesh").position.z), b.get("explodeR"), 0.0, b.get("boomSfx"))
	Rig.scene.remove(b.get("mesh"))
	St.bullets.remove_at(index)


static func target_hit(w, b, target):
	if not target.get("alive") or not target.get("exposed"):
		return false
	var h = target.get("hitShape")
	var x = h.get("minX")
	while x <= h.get("maxX") + 0.000001:
		TMP = Vector3(x, 0.0, 0.0)
		TMP = target.get("rig").local_to_world(TMP)
		if Mth.seg_point_dist2(b.get("px"), 0.0, b.get("pz"), b.get("mesh").position.x, 0.0, b.get("mesh").position.z, TMP.x, 0.0, TMP.z) <= pow(h.get("radius"), 2.0):
			return true
		x += h.get("step")
	return false


static func front_shielded(w, impact_x, impact_z):
	var cfg = C()
	if w.get("phase") == "phase3" or w.get("phase") == "death" or w.get("phase") == "wreck":
		return false
	var hit_angle = atan2(impact_z - w.get("parts").get("group").position.z, impact_x - w.get("parts").get("group").position.x)
	var front = PI - w.get("parts").get("group").rotation.y
	return absf(wrap_(hit_angle - front)) <= cfg.get("shield").get("arcDeg") * PI / 360.0


static func damage_nusantara_warden(w, damage, impact = {}):
	if not Kit.truthy(Kit.g(w, "active")) or w.get("dead") or w.get("phase") in ["dormant", "descent", "reveal"]:
		return false
	var d = maxf(0.0, Kit.or_(damage, 0.0))
	if w.get("phase") == "jam1" or w.get("phase") == "jam2":
		w.hitT = 1.0
		return false
	if d <= 0.0:
		return false
	if front_shielded(w, Kit.nn(Kit.g(impact, "x"), w.get("parts").get("group").position.x - 1.0), Kit.nn(Kit.g(impact, "z"), w.get("parts").get("group").position.z)):
		d *= C().get("shield").get("damageMul")
	var floor_ = w.get("maxHp") * C().get("phase2HpFrac") if w.get("phase") == "phase1" else w.get("maxHp") * C().get("phase3HpFrac") if w.get("phase") == "phase2" else 0.0
	w.hp = maxf(floor_, w.get("hp") - d)
	w.hitT = 1.0
	if w.get("hp", NAN) <= 0.0:
		kill_nusantara_warden(w)
	elif w.get("phase") == "phase1" and w.get("hp", NAN) <= w.get("maxHp") * C().get("phase2HpFrac"):
		start_jam(w, "jam1")
	elif w.get("phase") == "phase2" and w.get("hp", NAN) <= w.get("maxHp") * C().get("phase3HpFrac"):
		start_jam(w, "jam2")
	return true


static func damage_target(w, target, damage, kind):
	if not target.get("alive") or not target.get("exposed"):
		return false
	target.hp -= maxf(1.0, damage)
	w.hitT = 1.0
	var fx = target.get("fx")
	fx.hitT = 1.0
	fx.hits += 1.0
	fx.barFill.visible = true
	fx.barBack.visible = fx.get("barFill").visible
	fx.flash.visible = fx.get("barBack").visible
	for spark in fx.get("sparks"):
		spark.visible = true
	if target.get("hp", NAN) > 0.0:
		Sfx.play_sfx(Sfx.sfx_warden_weakpoint, 0.65)
		return true
	target.hp = 0.0
	target.alive = false
	target.exposed = false
	fx.hitT = 0.0
	fx.barFill.visible = false
	fx.barBack.visible = fx.get("barFill").visible
	fx.flash.visible = fx.get("barBack").visible
	for spark in fx.get("sparks"):
		spark.visible = false
	target.rig.rotation.z = 0.82 if kind == "capacitor" else -0.72
	target.rig.position.y -= 5.0
	target.rig.scale.y = 0.72
	var p = target_world(w, target)
	Fx.explode_at(Vector3(p.x, maxf(4.0, p.y), p.z), 13.0, 0.0)
	Gore.spawn_gibs(p.x, p.y, p.z, 6.0, 1.0, 0.0, 1.2, Palette.PAL.gunmetal, 0.4, Palette.PAL.ink)
	Rig.add_cam_shake(3.5)
	if kind == "capacitor" and w.get("parts").get("capacitors").all(func(q): return not q.get("alive")):
		end_jam(w, "phase2")
	if kind == "coupling" and w.get("parts").get("couplings").all(func(q): return not q.get("alive")):
		end_jam(w, "phase3")
	return true


static func projectile_hits(w):
	if not w.get("active") or w.get("dead"):
		return
	for i in range(St.bullets.size() - 1, -1, -1):
		var b = St.bullets[i]
		var hit = false
		var damage = b.get("damage") if b.get("damage") != null else Cfg.data.weapons.bulletDamage
		if w.get("phase") == "jam1":
			for q in w.get("parts").get("capacitors"):
				if target_hit(w, b, q):
					hit = damage_target(w, q, damage, "capacitor")
					break
		elif w.get("phase") == "jam2":
			for q in w.get("parts").get("couplings"):
				if target_hit(w, b, q):
					hit = damage_target(w, q, damage, "coupling")
					break
		if not hit and Mth.seg_point_dist2(b.get("px"), 0.0, b.get("pz"), b.get("mesh").position.x, 0.0, b.get("mesh").position.z, w.get("parts").get("group").position.x, 0.0, w.get("parts").get("group").position.z) <= pow(C().get("hitRadius"), 2.0):
			damage_nusantara_warden(w, damage, {x = b.get("mesh").position.x, z = b.get("mesh").position.z})
			hit = true
		if not hit:
			continue
		St.stats.hits += 1.0
		remove_bullet(i, b)


static func free_rail(w):
	return Kit.or_(Kit.find(w.get("rails"), func(r): return not r.get("active")), null)


static func begin_rail(w, charge = true):
	var r = free_rail(w)
	if not r:
		return false
	var a = atan2(Rig.camera.position.z - w.get("parts").get("group").position.z, Rig.camera.position.x - w.get("parts").get("group").position.x)
	r.active = true
	r.warned = charge
	r.t = C().get("rail").get("telegraphSec")
	r.sx = w.get("parts").get("group").position.x
	r.sz = w.get("parts").get("group").position.z
	r.dx = cos(a)
	r.dz = sin(a)
	r.traveled = 0.0
	r.hit = false
	r.shot.visible = false
	if not charge:
		fire_rail(r)
	return true


static func fire_rail(r):
	r.warned = false
	r.trail.visible = true
	r.shot.visible = r.get("trail").visible
	r.shot.position = Vector3(r.get("sx"), 12.0, r.get("sz"))
	r.shot.rotation.y = -atan2(r.get("dz"), r.get("dx"))
	r.trail.position = Vector3(r.get("sx") - r.get("dx") * 30.0, 8.0, r.get("sz") - r.get("dz") * 30.0)
	r.trail.rotation.y = r.get("shot").rotation.y
	Sfx.play_sfx(Sfx.sfx_warden_rail, 0.85)


static func update_rails(w, dt):
	for r in w.get("rails"):
		if r.get("active"):
			if r.get("warned"):
				r.t -= dt
				if r.get("t", NAN) <= 1.0e-9:
					if w.get("phase") != "phase1":
						var a = atan2(Rig.camera.position.z - r.get("sz"), Rig.camera.position.x - r.get("sx"))
						r.dx = cos(a)
						r.dz = sin(a)
					fire_rail(r)
					w.railT = C().get("rail").get("shotGapSec")
					w.railJustFired = true
					w.attackState = "railFire"
					if not w.get("railLeft"):
						end_attack(w)
				continue
			var old_x = r.get("shot").position.x
			var old_z = r.get("shot").position.z
			var step_ = C().get("rail").get("speed") * dt
			r.traveled += step_
			r.shot.position.x += r.get("dx") * step_
			r.shot.position.z += r.get("dz") * step_
			r.trail.position.x = r.get("shot").position.x - r.get("dx") * 30.0
			r.trail.position.z = r.get("shot").position.z - r.get("dz") * 30.0
			if not Kit.truthy(r.get("hit")) and Mth.seg_point_dist2(old_x, 0.0, old_z, r.get("shot").position.x, 0.0, r.get("shot").position.z, Rig.camera.position.x, 0.0, Rig.camera.position.z) <= pow(C().get("rail").get("width") * 0.55 + St.player.get("radius"), 2.0):
				r.hit = true
				Robots.queue_boom(Rig.camera.position.x, 5.0, Rig.camera.position.z, St.player.get("radius") + 2.0, true, C().get("rail").get("damage"), 0.0)
			if r.get("traveled", NAN) >= 620.0:
				r.active = false
				r.trail.visible = false
				r.shot.visible = r.get("trail").visible


static func begin_stomp(w):
	w.attackT = C().get("stomp").get("telegraphSec")
	for i in w.get("stomps").size():
		var s = w.get("stomps")[i]
		var leg = w.get("parts").get("legs")[i]
		leg.upper.rotation.z = leg.get("baseUpper")
		leg.lower.rotation.z = leg.get("baseLower")
		leg.foot.rotation.z = 0.0
		TMP = Vector3(4.0, LEG_POSE.get("footBodyY"), 0.0)
		TMP = leg.get("foot").local_to_world(TMP)
		s.active = w.get("phase") != "phase1" or fmod(i, 2.0) == fmod(w.get("attackIndex"), 2.0)
		s.edge.visible = Kit.truthy(s.get("active"))
		s.mesh.visible = s.get("edge").visible
		s.impactT = 0.0
		s.radius = C().get("stomp").get("radius") * (C().get("stomp").get("phase3RadiusMul") if w.get("phase") == "phase3" else 1.0)
		s.mesh.scale = Vector3.ONE * (float(s.get("radius")) / C().get("stomp").get("radius"))
		s.edge.scale = s.get("mesh").scale
		s.mesh.material.color = Kit.hex(Palette.PAL.hazard)
		s.edge.material.opacity = 0.95
		s.mesh.position = Vector3(TMP.x, w.get("hazardY"), TMP.z)
		s.edge.position = s.get("mesh").position
		s.edge.position.y += 0.15


static func resolve_stomp(w):
	var any_stomp := false
	for s in w.get("stomps"):
		if s.get("active"):
			any_stomp = true
			Robots.queue_boom(s.get("mesh").position.x, 4.0, s.get("mesh").position.z, s.get("radius"), true, C().get("stomp").get("damage"), 0.0)
			s.active = false
			s.impactT = C().get("stomp").get("impactSec")
			s.mesh.material.color = Kit.hex(Palette.PAL.amber)
			Fx.spawn_ground_puff(s.get("mesh").position.x, s.get("mesh").position.z, Palette.PAL.concrete, 10.0, 1.0)
	if any_stomp:
		Sfx.play_sfx(Sfx.sfx_warden_stomp, 0.85)
	Rig.add_cam_shake(4.0)


static func begin_burst(w):
	w.attackT = C().get("burst").get("telegraphSec")
	w.burstVolleys = C().get("burst").get("phase3Volleys") if w.get("phase") == "phase3" else 1.0
	w.burstLeft = C().get("burst").get("count") * w.get("burstVolleys")
	w.burstShots = 0.0
	w.burstElapsed = 0.0
	w.burstT = 0.0


static func emit_burst(w, shot, volley):
	var free_ = Kit.find(w.get("bursts"), func(b): return not b.get("active"))
	if not free_:
		return
	var a = shot * PI * 2.0 / maxf(1.0, C().get("burst").get("count")) + w.get("burstBase") + volley * PI / C().get("burst").get("count")
	free_.active = true
	free_.dx = cos(a)
	free_.dz = sin(a)
	free_.life = 5.0
	free_.mesh.position = Vector3(w.get("parts").get("group").position.x, 18.0, w.get("parts").get("group").position.z)
	free_.px = free_.get("mesh").position.x
	free_.pz = free_.get("mesh").position.z
	free_.mesh.visible = true
	if fmod(shot, 3.0) == 0.0:
		Sfx.play_sfx(Sfx.sfx_warden_burst, 0.5)


static func update_bursts(w, dt):
	if w.get("attackState") == "burstFire":
		w.burstElapsed += dt
		while w.get("burstLeft", NAN) > 0.0:
			var shot = fmod(w.get("burstShots"), C().get("burst").get("count"))
			var volley = floorf(float(w.get("burstShots")) / C().get("burst").get("count"))
			var due = volley * C().get("burst").get("volleyGapSec") + shot * C().get("burst").get("gapSec")
			if w.get("burstElapsed") + 1.0e-9 < due:
				break
			emit_burst(w, shot, volley)
			w.burstLeft -= 1.0
			w.burstShots += 1.0
			w.burstVolley = volley
		if w.get("burstLeft", NAN) <= 0.0:
			end_attack(w)
	for b in w.get("bursts"):
		if b.get("active"):
			b.px = b.get("mesh").position.x
			b.pz = b.get("mesh").position.z
			b.mesh.position.x += b.get("dx") * C().get("burst").get("speed") * dt
			b.mesh.position.z += b.get("dz") * C().get("burst").get("speed") * dt
			b.mesh.rotation.x += dt * 8.0
			b.mesh.rotation.y += dt * 11.0
			b.life -= dt
			if Mth.seg_point_dist2(b.get("px"), 0.0, b.get("pz"), b.get("mesh").position.x, 0.0, b.get("mesh").position.z, Rig.camera.position.x, 0.0, Rig.camera.position.z) <= pow(St.player.get("radius") + 3.0, 2.0):
				Robots.queue_boom(Rig.camera.position.x, 5.0, Rig.camera.position.z, St.player.get("radius") + 2.0, true, C().get("burst").get("damage"), 0.0)
				b.life = 0.0
			if b.get("life", NAN) <= 0.0:
				b.active = false
				b.mesh.visible = false


static func begin_sector(w):
	w.attackT = C().get("sector").get("telegraphSec")
	var active_count = minf(3.0, w.get("sectors").size())
	w.sectorBase = w.get("animT") * 0.3
	for i in w.get("sectors").size():
		var s = w.get("sectors")[i]
		s.active = i < active_count
		s.mesh.visible = Kit.truthy(s.get("active"))
		s.angle = w.get("sectorBase") + i * PI * 2.0 / active_count
		s.impactT = 0.0
		s.crest.visible = false
		s.mesh.scale = Vector3.ONE * 1.0
		s.mesh.material.color = Kit.hex(Palette.PAL.hazard)
		s.mesh.position = Vector3(w.get("parts").get("group").position.x, w.get("hazardY"), w.get("parts").get("group").position.z)
		s.mesh.rotation.y = -s.get("angle")
		s.crest.position = s.get("mesh").position
		s.crest.position.y += 6.0
		s.crest.rotation.y = -s.get("angle")


static func resolve_sector(w):
	var dx = Rig.camera.position.x - w.get("parts").get("group").position.x
	var dz = Rig.camera.position.z - w.get("parts").get("group").position.z
	var d = Kit.hypot(dx, dz)
	var a = atan2(dz, dx)
	var gap = C().get("sector").get("gapDeg") * PI / 180.0
	var safe = false
	var base = Kit.or_(w.get("sectorBase"), 0.0)
	for i in 3:
		var center = base + i * PI * 2.0 / 3.0 + PI / 3.0
		if absf(wrap_(a - center)) <= gap / 2.0:
			safe = true
	if not safe and d <= C().get("sector").get("radius", NAN):
		Robots.queue_boom(Rig.camera.position.x, 5.0, Rig.camera.position.z, St.player.get("radius") + 2.0, true, C().get("sector").get("damage"), 0.0)
	for s in w.get("sectors"):
		if s.get("active"):
			s.active = false
			s.impactT = C().get("sector").get("impactSec")
			s.mesh.material.color = Kit.hex(Palette.PAL.amber)
			s.crest.visible = true
	Sfx.play_sfx(Sfx.sfx_warden_sector, 0.88)
	Rig.add_cam_shake(6.0)


static func translate_ground_warnings(w, dx, dz):
	if absf(dx) < 1.0e-9 and absf(dz) < 1.0e-9:
		return
	for s in w.get("stomps"):
		if s.get("active"):
			s.mesh.position.x += dx
			s.mesh.position.z += dz
			s.edge.position.x += dx
			s.edge.position.z += dz
	for s in w.get("sectors"):
		if s.get("active"):
			s.mesh.position.x += dx
			s.mesh.position.z += dz
			s.crest.position.x += dx
			s.crest.position.z += dz


static func stomp_target_in_range(w, attack_index = w.get("attackIndex"), exact_leg_set = true):
	if attack_index == null:
		attack_index = w.get("attackIndex")
	var radius = C().get("stomp").get("radius") * (C().get("stomp").get("phase3RadiusMul") if w.get("phase") == "phase3" else 1.0) + St.player.get("radius")
	for i in w.get("parts").get("legs").size():
		if exact_leg_set and w.get("phase") == "phase1" and fmod(i, 2.0) != fmod(attack_index, 2.0):
			continue
		var leg = w.get("parts").get("legs")[i]
		TMP = Vector3(4.0, LEG_POSE.get("footBodyY"), 0.0)
		TMP = leg.get("foot").local_to_world(TMP)
		if Kit.hypot(Rig.camera.position.x - TMP.x, Rig.camera.position.z - TMP.z) <= radius:
			return true
	return false


static func attack_choices(w):
	var close_stomp = stomp_target_in_range(w, w.get("attackIndex"), false)
	var choices = ["rail"]
	if close_stomp:
		choices.append("stomp")
	choices.append_array(["burst", "sector"])
	if w.get("phase") == "phase3":
		choices.append("whirlwind")
	var weight = maxf(1.0, floorf(Kit.or_(C().get("stomp").get("closeWeight"), 1.0)))
	if close_stomp:
		for i in range(1, Kit.count(weight)):
			choices.append("stomp")
	return choices


static func attacks_busy(w):
	return w.get("rails").any(func(r): return r.get("active")) or w.get("bursts").any(func(b): return b.get("active")) or w.get("stomps").any(func(s): return s.get("active")) or w.get("sectors").any(func(s): return s.get("active"))


static func begin_attack(w):
	var choices = attack_choices(w)
	for attempt in choices.size():
		var kind = choices[fmod(w.get("attackIndex"), choices.size())]
		w.attackIndex += 1.0
		if kind == "stomp" and not stomp_target_in_range(w):
			continue
		w.attackState = "%sTelegraph" % [Kit.s(kind)]
		if kind == "rail":
			w.railLeft = (C().get("rail").get("phase3Count") if w.get("phase") == "phase3" else C().get("rail").get("phase2Count") if w.get("phase") == "phase2" else 1.0) - 1.0
			if not begin_rail(w):
				end_attack(w)
			else:
				w.attackT = C().get("rail").get("telegraphSec")
		elif kind == "stomp":
			begin_stomp(w)
		elif kind == "burst":
			begin_burst(w)
		elif kind == "sector":
			begin_sector(w)
		else:
			w.attackT = C().get("whirlwind").get("telegraphSec")
			w.whirlContact = 0.0
			w.whirlRecoverSec = 0.0
			reset_whirlwind_fx_pose(w)
			w.whirlwindFx.visible = true
		return
	end_attack(w)


static func end_attack(w):
	w.attackState = "cooldown"
	var enrage = w.get("phase") == "phase3"
	w.attackT = C().get("attackGapSec") * (C().get("enrageGapMul") if enrage else 1.0)


static func animate_telegraphs(w):
	var pulse = (1.0 + sin(w.get("animT") * 13.0)) / 2.0
	if w.get("attackState") == "stompTelegraph":
		for s in w.get("stomps"):
			if s.get("active"):
				s.mesh.material.opacity = 0.4 + pulse * 0.28
	elif w.get("attackState") == "sectorTelegraph":
		for s in w.get("sectors"):
			if s.get("active"):
				s.mesh.material.opacity = 0.45 + pulse * 0.3
	elif w.get("attackState") == "whirlwindTelegraph":
		var cfg = C().get("whirlwind")
		var progress = minf(1.0, maxf(0.0, 1.0 - float(w.get("attackT")) / cfg.get("telegraphSec"))) if cfg.get("telegraphSec", NAN) > 0.0 else 1.0
		var signal_ = (1.0 + sin(w.get("animT") * 18.0)) / 2.0
		var scale_ = 0.78 + progress * 0.22 + signal_ * 0.08
		w.whirlwindFx.scale = Vector3(scale_, 1.0, scale_)
		for i in Kit.len_of(w.get("whirlwindFx").get_children()):
			var part = w.get("whirlwindFx").get_children()[i]
			var base_y = Kit.nn(part.user_data.get("whirlBaseY"), part.position.y)
			var base_opacity = Kit.nn(Kit.nn(part.user_data.get("whirlBaseOpacity"), Kit.g(Kit.g(part, "material"), "opacity")), 1.0)
			part.rotation.y = w.get("animT") * (3.5 + i * 0.55) + i * PI / 2.0
			part.position.y = base_y + sin(w.get("animT") * 10.0 + i * 1.4) * (0.35 + progress * 0.35)
			if Kit.g(part, "material") != null:
				part.material.opacity = base_opacity * (0.58 + signal_ * 0.42)
	elif w.get("attackState") == "whirlwind":
		w.whirlwindFx.scale = Vector3(1.0, 1.0, 1.0)
		for part in w.get("whirlwindFx").get_children():
			part.position.y = Kit.nn(part.user_data.get("whirlBaseY"), part.position.y)
			if Kit.g(part, "material") != null and part.user_data.get("whirlBaseOpacity") != null:
				part.material.opacity = part.user_data.get("whirlBaseOpacity")


static func update_impact_fx(w, dt):
	for s in w.get("stomps"):
		if s.get("impactT", NAN) > 0.0:
			s.impactT = maxf(0.0, s.get("impactT") - dt)
			var k = 1.0 - float(s.get("impactT")) / C().get("stomp").get("impactSec")
			s.mesh.material.opacity = (1.0 - k) * 0.65
			s.edge.scale = Vector3.ONE * (float(s.get("radius")) / C().get("stomp").get("radius") * (0.12 + k * 0.88))
			s.edge.material.opacity = (1.0 - k) * 0.95
			s.edge.visible = s.get("impactT", NAN) > 0.0
			s.mesh.visible = s.get("edge").visible
	for s in w.get("sectors"):
		if s.get("impactT", NAN) > 0.0:
			s.impactT = maxf(0.0, s.get("impactT") - dt)
			var k = 1.0 - float(s.get("impactT")) / C().get("sector").get("impactSec")
			s.mesh.material.opacity = (1.0 - k) * 0.85
			s.crest.scale = Vector3(0.1 + k * 0.9, 1.0 + sin(k * PI), 0.1 + k * 0.9)
			s.crest.material.opacity = (1.0 - k) * 0.95
			s.crest.visible = s.get("impactT", NAN) > 0.0
			s.mesh.visible = s.get("crest").visible
	if w.get("whirlwindFx").visible:
		w.whirlwindFx.position = w.get("parts").get("group").position
		w.whirlwindFx.rotation.y = w.get("parts").get("group").rotation.y


static func update_whirlwind(w, dt, ctx):
	Sfx.set_ambient_loop("warden_whirlwind", Sfx.sfx_warden_whirlwind, 0.58)
	var cfg = C().get("whirlwind")
	var step_ = minf(dt, maxf(0.0, w.get("attackT")))
	var old_x = w.get("parts").get("group").position.x
	var old_z = w.get("parts").get("group").position.z
	move_toward_player(w, step_, ctx, Kit.or_(cfg.get("chaseSpeed"), C().get("moveSpeed")))
	w.parts.group.rotation.y += cfg.get("spinRadPerSec") * step_
	var end_d = Kit.hypot(Rig.camera.position.x - w.get("parts").get("group").position.x, Rig.camera.position.z - w.get("parts").get("group").position.z)
	var start_d = Kit.hypot(Rig.camera.position.x - old_x, Rig.camera.position.z - old_z)
	var radius = cfg.get("radius") + St.player.get("radius")
	var contact = step_ * (1.0 if start_d <= radius else clampf((radius - end_d) / maxf(0.000001, start_d - end_d), 0.0, 1.0)) if end_d <= radius else 0.0
	w.whirlContact += contact
	while w.get("whirlContact") + 1.0e-9 >= cfg.get("tickSec", NAN):
		Robots.queue_boom(Rig.camera.position.x, 5.0, Rig.camera.position.z, St.player.get("radius") + 2.0, true, cfg.get("damagePerSec") * cfg.get("tickSec"), 0.0)
		w.whirlContact = maxf(0.0, w.get("whirlContact") - cfg.get("tickSec"))
	w.attackT = maxf(0.0, w.get("attackT") - step_)
	if w.get("attackT", NAN) <= 1.0e-9 or contact == 0.0 and w.get("whirlContact", NAN) > 0.0:
		if w.get("whirlContact", NAN) > 0.0:
			Robots.queue_boom(Rig.camera.position.x, 5.0, Rig.camera.position.z, St.player.get("radius") + 2.0, true, cfg.get("damagePerSec") * w.get("whirlContact"), 0.0)
		w.whirlContact = 0.0
	if w.get("attackT", NAN) <= 1.0e-9:
		begin_whirlwind_recovery(w)


static func begin_whirlwind_recovery(w):
	Sfx.stop_ambient_loop("warden_whirlwind")
	var recovery_sec = maxf(0.0, Kit.or_(C().get("whirlwind").get("recoverySec"), 0.0))
	if recovery_sec <= 1.0e-9:
		w.whirlwindFx.visible = false
		reset_whirlwind_fx_pose(w)
		end_attack(w)
		return
	w.attackState = "whirlwindRecover"
	w.attackT = recovery_sec
	w.whirlRecoverSec = recovery_sec
	w.whirlwindFx.visible = true


static func pose_whirlwind_recovery(w, dt):
	var total = maxf(0.000001, Kit.or_(Kit.or_(w.get("whirlRecoverSec"), C().get("whirlwind").get("recoverySec")), 1.0))
	var left = clampf(w.get("attackT") / total, 0.0, 1.0)
	w.whirlwindFx.scale = Vector3(0.82 + left * 0.18, 1.0, 0.82 + left * 0.18)
	for i in Kit.len_of(w.get("whirlwindFx").get_children()):
		var part = w.get("whirlwindFx").get_children()[i]
		var base_y = Kit.nn(part.user_data.get("whirlBaseY"), part.position.y)
		var base_opacity = Kit.nn(Kit.nn(part.user_data.get("whirlBaseOpacity"), Kit.g(Kit.g(part, "material"), "opacity")), 1.0)
		part.position.y = base_y + sin(w.get("animT") * 8.0 + i * 1.7) * 0.2 * left
		part.rotation.y += (6.0 + i * 0.8) * left * dt
		if Kit.g(part, "material") != null:
			part.material.opacity = base_opacity * (0.14 + left * 0.86)


static func update_whirlwind_recovery(w, dt, ctx):
	var cfg = C().get("whirlwind")
	var step_ = minf(dt, maxf(0.0, w.get("attackT")))
	var total = maxf(0.000001, Kit.or_(Kit.or_(w.get("whirlRecoverSec"), cfg.get("recoverySec")), 1.0))
	var left = clampf(w.get("attackT") / total, 0.0, 1.0)
	var ease_ = left * left
	move_toward_player(w, step_, ctx, Kit.or_(cfg.get("chaseSpeed"), C().get("moveSpeed")) * ease_)
	w.parts.group.rotation.y += cfg.get("spinRadPerSec") * ease_ * step_
	w.attackT = maxf(0.0, w.get("attackT") - step_)
	pose_whirlwind_recovery(w, step_)
	if w.get("attackT", NAN) <= 1.0e-9:
		w.whirlwindFx.visible = false
		reset_whirlwind_fx_pose(w)
		w.whirlRecoverSec = 0.0
		end_attack(w)


static func update_attack_state(w, dt, allow, ctx):
	update_impact_fx(w, dt)
	if not allow or not w.get("phase") in ["phase1", "phase2", "phase3"]:
		return
	w.railJustFired = false
	update_rails(w, dt)
	update_bursts(w, dt)
	animate_telegraphs(w)
	if w.get("attackState") == "whirlwind":
		update_whirlwind(w, dt, ctx)
		return
	if w.get("attackState") == "whirlwindRecover":
		update_whirlwind_recovery(w, dt, ctx)
		return
	if w.get("attackState") == "railFire":
		if not w.get("railJustFired"):
			w.railT -= dt
		while w.get("railLeft", NAN) > 0.0 and w.get("railT", NAN) <= 1.0e-9:
			if not begin_rail(w, false):
				break
			w.railLeft -= 1.0
			w.railT += C().get("rail").get("shotGapSec")
		if not w.get("railLeft"):
			end_attack(w)
		return
	if w.get("attackState") == "cooldown":
		w.attackT -= dt
		if w.get("attackT", NAN) <= 0.0 and not attacks_busy(w):
			begin_attack(w)
		return
	if w.get("attackState") == "burstFire":
		return
	w.attackT -= dt
	if w.get("attackState").ends_with("Telegraph") and w.get("attackT", NAN) <= 0.0:
		if w.get("attackState") == "railTelegraph":
			return
		elif w.get("attackState") == "stompTelegraph":
			resolve_stomp(w)
			end_attack(w)
		elif w.get("attackState") == "burstTelegraph":
			w.attackState = "burstFire"
			w.burstBase = w.get("animT") * 0.2
		elif w.get("attackState") == "sectorTelegraph":
			resolve_sector(w)
			end_attack(w)
		elif w.get("attackState") == "whirlwindTelegraph":
			w.attackState = "whirlwind"
			w.attackT = C().get("whirlwind").get("durationSec")


static func update_movement(w, dt, ctx):
	var g = w.get("parts").get("group")
	var active = w.get("phase") in ["phase1", "phase2", "phase3"]
	if not active or w.get("attackState") == "whirlwind" or w.get("attackState") == "whirlwindRecover":
		return
	var old_x = g.position.x
	var old_z = g.position.z
	var speed = Kit.or_(C().get("whirlwind").get("chaseSpeed"), C().get("moveSpeed")) if w.get("attackState") == "whirlwindTelegraph" else C().get("moveSpeed")
	update_pursuit_window(w, dt, ctx, speed)
	translate_ground_warnings(w, g.position.x - old_x, g.position.z - old_z)


static func update_pursuit_window(w, dt, ctx, speed):
	if not dt > 0.0:
		return
	var movement = Kit.or_(C().get("movement"), {})
	var move_sec = maxf(0.0, Kit.nn(movement.get("moveSec"), 5.0))
	var rest_sec = maxf(0.0, Kit.nn(movement.get("restSec"), 5.0))
	var cycle_sec = move_sec + rest_sec
	if cycle_sec <= 1.0e-9:
		return
	var remaining = dt
	while remaining > 1.0e-9:
		var t = fmod(fmod(w.get("moveCycleT"), cycle_sec) + cycle_sec, cycle_sec)
		var moving = t < move_sec
		var phase_end = move_sec if moving else cycle_sec
		var slice = minf(remaining, maxf(1.0e-9, phase_end - t))
		if moving:
			move_toward_player(w, slice, ctx, speed)
		t += slice
		w.moveCycleT = 0.0 if t >= cycle_sec - 1.0e-9 else t
		remaining -= slice


static func move_toward_player(w, dt, ctx = {}, speed = C().get("moveSpeed")):
	if ctx == null:
		ctx = {}
	if speed == null:
		speed = C().get("moveSpeed")
	if not dt > 0.0:
		return
	var g = w.get("parts").get("group")
	var arena = Kit.or_(ctx.get("arena"), w.get("arena"))
	var tx = Rig.camera.position.x
	var tz = Rig.camera.position.z
	var dx = tx - g.position.x
	var dz = tz - g.position.z
	var d = Kit.hypot(dx, dz)
	var stop = C().get("bodyRadius") + St.player.get("radius") + 4.0
	var travel = minf(speed * dt, maxf(0.0, d - stop))
	if travel <= 1.0e-9 or d <= 1.0e-9:
		var want = PI - atan2(dz, dx)
		g.rotation.y = turn(g.rotation.y, want, C().get("turnRadPerSec"), dt)
		return
	var ux = dx / d
	var uz = dz / d
	var old_x = g.position.x
	var old_z = g.position.z
	g.position.x = old_x + ux * travel
	g.position.z = old_z + uz * travel
	Kit.opt_call(ctx.get("resolveBoss"), [g.position])
	clamp_to_arena(w, arena)
	var best_x = g.position.x
	var best_z = g.position.z
	var best_d = Kit.hypot(tx - g.position.x, tz - g.position.z)
	if ctx.get("resolveBoss") and best_d >= d - 0.000001:
		var side = Kit.or_(w.get("chaseSide"), 1.0)
		var px = -uz
		var pz = ux
		for sign_ in [side, -side]:
			g.position.x = old_x + px * sign_ * travel
			g.position.z = old_z + pz * sign_ * travel
			ctx.resolveBoss.call(g.position)
			clamp_to_arena(w, arena)
			var candidate_d = Kit.hypot(tx - g.position.x, tz - g.position.z)
			if candidate_d < best_d - 0.000001 or absf(candidate_d - best_d) < 0.000001 and sign_ == side:
				best_d = candidate_d
				best_x = g.position.x
				best_z = g.position.z
		g.position.x = best_x
		g.position.z = best_z
		if Kit.hypot(g.position.x - old_x, g.position.z - old_z) < 0.000001:
			w.chaseSide = -side
	else:
		w.chaseSide = Kit.or_(w.get("chaseSide"), 1.0)
	var want = PI - atan2(tz - g.position.z, tx - g.position.x)
	g.rotation.y = turn(g.rotation.y, want, C().get("turnRadPerSec"), dt)


static func clamp_to_arena(w, arena = w.get("arena")):
	if not arena:
		return
	var d_arena = Kit.hypot(w.get("parts").get("group").position.x - arena.x, w.get("parts").get("group").position.z - arena.z)
	if d_arena > arena.get("radius") - C().get("bodyRadius"):
		var k = (arena.get("radius") - C().get("bodyRadius")) / d_arena
		w.get("parts").get("group").position.x = arena.x + (w.get("parts").get("group").position.x - arena.x) * k
		w.get("parts").get("group").position.z = arena.z + (w.get("parts").get("group").position.z - arena.z) * k


static func animate_rig(w, dt):
	var p = w.get("parts")
	w.animT += dt
	if w.get("whirlwindFx").visible:
		w.whirlwindFx.position = p.get("group").position
		w.whirlwindFx.position.y += w.get("hazardY")
		w.whirlwindFx.rotation.y = p.get("group").rotation.y
	var moving = w.get("phase") in ["phase1", "phase2", "phase3"] and w.get("attackState") == "cooldown"
	for leg in p.get("legs"):
		var stomp = w.get("stomps")[leg.get("index")]
		if w.get("attackState") == "stompTelegraph" and stomp.get("active"):
			var t = clampf(1.0 - float(w.get("attackT")) / C().get("stomp").get("telegraphSec"), 0.0, 1.0)
			var lift = sin(t / 0.7 * PI / 2.0) if t < 0.7 else pow(1.0 - (t - 0.7) / 0.3, 2.0)
			leg.upper.rotation.z = leg.get("baseUpper") + lift * 0.48
			leg.lower.rotation.z = leg.get("baseLower") - lift * 0.18
			leg.foot.rotation.z = -lift * 0.12
			continue
		if stomp.get("impactT", NAN) > 0.0:
			leg.upper.rotation.z = leg.get("baseUpper")
			leg.lower.rotation.z = leg.get("baseLower")
			leg.foot.rotation.z = 0.0
			continue
		var step_ = sin(w.get("animT") * 4.2 + leg.get("index") * PI / 3.0) if moving else 0.0
		var jam_anchor = w.get("phase") == "jam1" and fmod(leg.get("index"), 2.0) == 0.0 or w.get("phase") == "jam2" and fmod(leg.get("index"), 2.0) == 1.0
		leg.upper.rotation.z += ((LEG_POSE.get("jamUpper") if jam_anchor else leg.get("baseUpper") + step_ * LEG_POSE.get("walkUpper")) - leg.get("upper").rotation.z) * minf(1.0, dt * 7.0)
		leg.lower.rotation.z += ((LEG_POSE.get("jamLower") if jam_anchor else leg.get("baseLower") - step_ * LEG_POSE.get("walkLower")) - leg.get("lower").rotation.z) * minf(1.0, dt * 7.0)
		leg.foot.rotation.z = 0.0 if jam_anchor else step_ * 0.04
	p.coreRig.rotation.y += dt * (2.2 if w.get("phase") == "phase3" else 0.75)
	var locked = nusantara_warden_is_jamming(w)
	p.shield.visible = locked or w.get("phase") == "phase1" or w.get("phase") == "phase2"
	p.shield.rotation.y = 0.0
	p.shieldEdges.visible = not locked
	p.shieldArc.visible = p.get("shieldEdges").visible
	p.shieldLockEdges.visible = Kit.truthy(locked)
	p.shieldLock.visible = p.get("shieldLockEdges").visible
	var shield_pulse = 0.28 + (1.0 + sin(w.get("animT") * 5.0)) * 0.045 + w.get("hitT") * 0.3
	p.shieldArc.material.opacity = shield_pulse
	p.shieldLock.material.opacity = shield_pulse
	var open = 1.0 if w.get("phase") == "phase3" else 0.45 if w.get("phase") == "phase2" else 0.0
	for i in p.get("shutters").size():
		var q = p.get("shutters")[i]
		var a = i * PI / 4.0
		q.position.x = cos(a) * (13.0 + open * 8.0)
		q.position.z = sin(a) * (13.0 + open * 8.0)
	p.core.material.emissiveIntensity = minf(Palette.EMISSIVE_MAX, 0.45 + (0.35 if w.get("phase") == "phase3" else 0.16) + sin(w.get("animT") * 6.0) * 0.08)
	var charging = w.get("attackState").ends_with("Telegraph") or w.get("attackState") == "burstFire" or w.get("attackState") == "railFire" or w.get("attackState") == "whirlwind" or w.get("attackState") == "whirlwindRecover"
	p.attackCharge.visible = Kit.truthy(charging)
	if charging:
		var pulse = (1.0 + sin(w.get("animT") * 15.0)) / 2.0
		p.attackCharge.scale = Vector3.ONE * (0.9 + pulse * 0.32)
		p.attackCharge.material.opacity = 0.38 + pulse * 0.48
	update_weak_target_fx(w, dt)
	if w.get("hitT", NAN) > 0.0:
		w.hitT = maxf(0.0, w.get("hitT") - dt * 5.0)
		p.core.scale = Vector3.ONE * (1.0 + w.get("hitT") * 0.18)
	else:
		p.core.scale = Vector3.ONE * 1.0


static func animate_weak_target(target, dt):
	var fx = target.get("fx")
	if not target.get("alive"):
		return
	target.rig.position = Vector3(target.get("baseX"), target.get("baseY"), target.get("baseZ"))
	target.rig.scale = Vector3.ONE * 1.0
	if fx.get("hitT", NAN) <= 0.0:
		fx.barFill.visible = false
		fx.barBack.visible = fx.get("barFill").visible
		fx.flash.visible = fx.get("barBack").visible
		for spark in fx.get("sparks"):
			spark.visible = false
		return
	fx.hitT = maxf(0.0, fx.get("hitT") - dt * 2.35)
	var age = 1.0 - fx.get("hitT")
	var kick = sin(age * PI)
	target.rig.position.y = target.get("baseY") + kick * 1.5
	target.rig.scale = Vector3.ONE * (1.0 + kick * 0.045)
	fx.barFill.visible = true
	fx.barBack.visible = fx.get("barFill").visible
	fx.flash.visible = fx.get("barBack").visible
	fx.flash.material.opacity = fx.get("hitT") * 0.78
	fx.flash.scale = Vector3.ONE * (1.0 + age * 0.22)
	var hp_frac = clampf(target.get("hp") / maxf(1.0, target.get("maxHp")), 0.0, 1.0)
	fx.barFill.scale.x = hp_frac
	fx.barFill.position.x = -7.5 * (1.0 - hp_frac)
	for i in Kit.len_of(fx.get("sparks")):
		var spark = fx.get("sparks")[i]
		var center_x = 4.5 if target.get("hitShape").get("maxX", NAN) > 10.0 else 0.0
		spark.visible = true
		spark.material.opacity = fx.get("hitT")
		spark.position = Vector3(center_x + spark.user_data.get("hitDx") * age * 14.0, spark.user_data.get("hitLift") * age * 10.0, spark.user_data.get("hitDz") * age * 14.0)
		spark.scale = Vector3.ONE * (0.7 + fx.get("hitT") * 0.8)
		spark.rotation.z += dt * (9.0 + i)


static func update_weak_target_fx(w, dt):
	for target in w.get("parts").get("capacitors"):
		animate_weak_target(target, dt)
	for target in w.get("parts").get("couplings"):
		animate_weak_target(target, dt)


static func kill_nusantara_warden(w):
	if w.get("dead"):
		return
	w.hp = 0.0
	w.dead = true
	w.phase = "death"
	w.phaseT = 0.0
	Achv.record_boss_achievement("warden")
	w.attackState = "dead"
	clear_hazards(w)
	St.stats.kills += 1.0
	Rig.add_cam_shake(8.0)
	w.parts.attackCharge.visible = false
	NusantaraWardenDeath.begin_nusantara_warden_death(w)
	Kit.opt_call(w.get("callbacks").get("onDeath"), [w])


static func update_death(w, dt):
	if NusantaraWardenDeath.update_nusantara_warden_death(w, dt):
		w.phase = "wreck"
		w.deathDone = true
		Kit.opt_call(w.get("callbacks").get("onWreck"), [w])


static func update_nusantara_warden(w, dt, ctx = {}):
	if not Kit.truthy(Kit.g(w, "active")):
		return
	if w.get("phase") == "death":
		update_death(w, dt)
		return
	if w.get("phase") == "wreck":
		return
	w.phaseT += dt
	if w.get("phase") == "descent":
		update_descent(w, dt)
		return
	if w.get("phase") == "reveal" and w.get("phaseT", NAN) >= VISUAL.get("revealSec", NAN):
		set_phase(w, "arm")
	elif w.get("phase") == "arm" and w.get("phaseT", NAN) >= VISUAL.get("armSec", NAN):
		set_phase(w, "phase1")
	projectile_hits(w)
	if w.get("dead"):
		return
	update_movement(w, dt, ctx)
	update_attack_state(w, dt, ctx.get("allowAttack") != false, ctx)
	animate_rig(w, dt)


static func resolve_nusantara_warden_block(w, pos, radius):
	if not Kit.truthy(Kit.g(w, "active")) or w.get("phase") == "dormant" or w.get("phase") == "descent":
		return false
	var min_ = C().get("bodyRadius") + radius
	var dx = pos.x - w.get("parts").get("group").position.x
	var dz = pos.z - w.get("parts").get("group").position.z
	var d2 = dx * dx + dz * dz
	if d2 >= min_ * min_:
		return false
	var d = sqrt(maxf(0.000001, d2))
	pos.x = w.get("parts").get("group").position.x + dx / d * min_
	pos.z = w.get("parts").get("group").position.z + dz / d * min_
	return true


static func nusantara_warden_bullet_hit(w, b):
	if not Kit.truthy(Kit.g(w, "active")) or w.get("dead") or not b or w.get("phase") == "descent":
		return false
	var damage = b.get("damage") if b.get("damage") != null else Cfg.data.weapons.bulletDamage
	if w.get("phase") == "jam1":
		for q in w.get("parts").get("capacitors"):
			if target_hit(w, b, q):
				damage_target(w, q, damage, "capacitor")
				St.stats.hits += 1.0
				return true
	elif w.get("phase") == "jam2":
		for q in w.get("parts").get("couplings"):
			if target_hit(w, b, q):
				damage_target(w, q, damage, "coupling")
				St.stats.hits += 1.0
				return true
	if Mth.seg_point_dist2(b.get("px"), 0.0, b.get("pz"), b.get("mesh").position.x, 0.0, b.get("mesh").position.z, w.get("parts").get("group").position.x, 0.0, w.get("parts").get("group").position.z) > pow(C().get("hitRadius"), 2.0):
		return false
	damage_nusantara_warden(w, damage, {x = b.get("mesh").position.x, z = b.get("mesh").position.z})
	St.stats.hits += 1.0
	return true


static func cleanup_nusantara_warden(w, hide = false):
	if not w:
		return
	clear_hazards(w)
	w.attackState = "cooldown"
	if hide:
		w.active = false
		w.parts.group.visible = false
		w.deathFx.root.visible = false


static func nusantara_warden_is_jamming(w):
	return Kit.g(w, "phase") == "jam1" or Kit.g(w, "phase") == "jam2"


static func nusantara_warden_wrecked(w):
	return not (not Kit.g(w, "deathDone"))


static func leg_floor_clearance(w, leg):
	var root_y = w.get("parts").get("group").position.y
	var hip_y = leg.get("hip").position.y
	var hip_a = leg.get("hip").rotation.z
	var upper_a = hip_a + leg.get("upper").rotation.z
	var at_y = func(base_y, angle, x, y): return base_y + sin(angle) * x + cos(angle) * y
	var box_min = func(base_y, angle, x, y, hx, hy, local_rz = 0.0):
		var a = angle + local_rz
		return at_y.call(base_y, angle, x, y) - absf(sin(a) * hx) - absf(cos(a) * hy)
	var low = hip_y - 5.2
	low = minf(low, box_min.call(hip_y, upper_a, 14.0, -1.0, 14.0, 3.5))
	low = minf(low, box_min.call(hip_y, upper_a, 11.0, 3.6, 9.0, 1.0, -0.08))
	for k in 3:
		low = minf(low, box_min.call(hip_y, upper_a, 7.0 + k * 7.0, -1.0, 1.0, 4.0))
	var knee_y = at_y.call(hip_y, upper_a, RIG.get("upperLen"), -3.0)
	low = minf(low, knee_y - 5.0)
	var lower_a = upper_a + leg.get("lower").rotation.z
	low = minf(low, box_min.call(knee_y, lower_a, 12.0, LEG_POSE.get("lowerBodyY"), 12.0, 3.0))
	low = minf(low, box_min.call(knee_y, lower_a, 10.0, 2.7, 8.0, 1.0, -0.05))
	var foot_y = at_y.call(knee_y, lower_a, RIG.get("lowerLen"), -2.0)
	var foot_a = lower_a + leg.get("foot").rotation.z
	low = minf(low, box_min.call(foot_y, foot_a, 4.0, LEG_POSE.get("footBodyY"), 8.5, 2.5))
	low = minf(low, box_min.call(foot_y, foot_a, 10.0, LEG_POSE.get("toeY"), 5.5, 1.0))
	return root_y + low * Kit.or_(Kit.g(Kit.g(w.get("parts").get("group"), "scale"), "y"), WARDEN_VISUAL_SCALE)


static func nusantara_warden_debug(w):
	if not w:
		return {built = false}
	var target = func(q = null):
		var p = target_world(w, q, Vector3())
		return {
			index = q.get("index"), hp = q.get("hp"), maxHp = q.get("maxHp"), alive = q.get("alive"),
			exposed = q.get("exposed"), x = p.x, y = p.y, z = p.z, hitFx = q.get("fx").get("hitT"),
			hitFxVisible = q.get("fx").get("flash").visible, hitCount = q.get("fx").get("hits"),
			hitRadius = q.get("hitShape").get("radius"),
			hitLength = (q.get("hitShape").get("maxX") - q.get("hitShape").get("minX")) * Kit.or_(Kit.g(Kit.g(w.get("parts").get("group"), "scale"), "x"), WARDEN_VISUAL_SCALE),
		}
	return {
		built = true, active = w.get("active"), phase = w.get("phase"), phaseT = w.get("phaseT"),
		descent = {
			height = Kit.or_(w.get("dropHeight"), 0.0), sec = Kit.or_(w.get("dropSec"), 0.0),
			hoverSec = Kit.or_(w.get("dropHover"), 0.0), descending = w.get("phase") == "descent",
			hovering = w.get("phase") == "descent" and w.get("phaseT", NAN) < Kit.or_(w.get("dropHover"), 0.0),
			landed = not (not w.get("landed")), y = w.get("parts").get("group").position.y,
		},
		hp = w.get("hp"), maxHp = w.get("maxHp"), score = w.get("score"), dead = w.get("dead"),
		deathDone = w.get("deathDone"), attackState = w.get("attackState"),
		destruction = NusantaraWardenDeath.nusantara_warden_death_debug(w),
		attackIndex = w.get("attackIndex"), jammed = nusantara_warden_is_jamming(w),
		position = {
			x = w.get("parts").get("group").position.x, y = w.get("parts").get("group").position.y,
			z = w.get("parts").get("group").position.z,
		},
		size = {
			scale = w.get("parts").get("group").scale.x, unitsPerMeter = WARDEN_UNITS_PER_METER,
			spanMeters = nusantara_warden_envelope().get("spanRadius") * 2.0 / WARDEN_UNITS_PER_METER,
			heightMeters = nusantara_warden_envelope().get("top") / WARDEN_UNITS_PER_METER,
		},
		envelope = nusantara_warden_envelope(),
		rig = {
			legs = w.get("parts").get("legs").size(), shutters = w.get("parts").get("shutters").size(),
			capacitors = w.get("parts").get("capacitors").size(),
			couplings = w.get("parts").get("couplings").size(), wreckUsesExistingParts = true,
			minFloorClearance = ws(LEG_POSE.get("minFloorClearance")),
			currentFloorClearance = Kit.min_of(w.get("parts").get("legs").map(func(q): return leg_floor_clearance(w, q))),
			carrierNeverSinks = true, attackChargeVisible = w.get("parts").get("attackCharge").visible,
		},
		capacitors = w.get("parts").get("capacitors").map(target),
		couplings = w.get("parts").get("couplings").map(target),
		pools = {
			rail = {size = w.get("rails").size(), active = w.get("rails").filter(func(q): return q.get("active")).size()},
			burst = {
				size = w.get("bursts").size(),
				active = w.get("bursts").filter(func(q): return q.get("active")).size(),
			},
			sector = {
				size = w.get("sectors").size(),
				active = w.get("sectors").filter(func(q): return q.get("active")).size(),
			},
			stomp = {
				size = w.get("stomps").size(),
				active = w.get("stomps").filter(func(q): return q.get("active")).size(),
			},
		},
		projectileVisuals = {
			railShot = projectile_mesh_types(Kit.g(Kit.at(w.get("rails"), 0.0), "shot")),
			railTrail = projectile_mesh_types(Kit.g(Kit.at(w.get("rails"), 0.0), "trail")),
			burst = projectile_mesh_types(Kit.g(Kit.at(w.get("bursts"), 0.0), "mesh")),
		},
	}
