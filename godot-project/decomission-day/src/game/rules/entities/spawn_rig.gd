extends RefCounted

# port dari src/entities/spawnMachine.js

const Cfg = preload("res://src/game/engine/cfg.gd")
const Fx = preload("res://src/game/engine/fx.gd")
const Geo = preload("res://src/game/engine/geo.gd")
const Gore = preload("res://src/game/rules/entities/gore.gd")
const Grp = preload("res://src/game/engine/grp.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Msh = preload("res://src/game/engine/msh.gd")
const Mtl = preload("res://src/game/engine/mtl.gd")
const Palette = preload("res://src/game/engine/palette_.gd")
const Rig = preload("res://src/game/engine/rig.gd")

const CHAR := {body = Palette.PAL.rubber, trim = Palette.PAL.ink, ember = Palette.PAL.amberDim}


static func spawn_machine_hp():
	return Cfg.data.campaign.spawnMachine.hp


static func spawn_machine_wreck_fx(x, z, base_y = 0.0):
	if base_y == null:
		base_y = 0.0
	Fx.explode_at(Vector3(x, base_y + 12.0, z), 28.0, 1.0, null)
	Gore.spawn_gibs(x, base_y + 14.0, z, 12.0, 1.0, 0.0, 2.2, 0x3d444c, base_y + 0.4, 0x141210)
	Gore.spawn_blood_decal(x, z, 7.0, 0x141210)
	Rig.add_cam_shake(8.0)


static func build_spawn_machine_mesh(w = 26.0, h = 17.0, d = 26.0):
	var g = Grp.new()
	var gun = Mtl.lambert({color = Palette.PAL.gunmetal})
	var steel = Mtl.lambert({color = Palette.PAL.steel})
	var panel = Mtl.lambert({color = Palette.PAL.panel})
	var ink = Mtl.lambert({color = Palette.PAL.ink})
	var core_mat = Mtl.lambert({color = Palette.PAL.techDim, emissive = Palette.PAL.tech, emissiveIntensity = 0.16})
	var glass = Mtl.lambert({
		color = Palette.PAL.screenBg, emissive = Palette.PAL.techDim, emissiveIntensity = 0.12,
		transparent = true, opacity = 0.32, depthWrite = false,
	})
	var teal = Mtl.basic({color = Palette.PAL.techDim, toneMapped = false})
	var hazard = Mtl.basic({color = Palette.PAL.hazard, toneMapped = false})
	var eye_mat = Mtl.basic({color = 0xff2b1f, toneMapped = false})
	var amber_mat = Mtl.basic({color = Palette.PAL.amber, toneMapped = false})
	var box = func(parent, mat, sx, sy, sz, x, y, z, rx = 0.0, ry = 0.0, rz = 0.0):
		if rz == null:
			rz = 0.0
		var m = Msh.new(Geo.box(sx, sy, sz), mat)
		m.position = Vector3(x, y, z)
		m.rotation = Vector3(rx, ry, rz)
		m.cast_shadow = true
		m.receive_shadow = true
		parent.add(m)
		return m
	var cyl = func(parent, mat, r, h2, x, y, z, ax = "y", seg = 12.0):
		var m = Msh.new(Geo.cylinder(r, r, h2, seg), mat)
		m.position = Vector3(x, y, z)
		if ax == "x":
			m.rotation.z = PI / 2.0
		elif ax == "z":
			m.rotation.x = PI / 2.0
		m.cast_shadow = true
		m.receive_shadow = true
		parent.add(m)
		return m
	var torus = func(parent, mat, r, tube, x, y, z, rx = 0.0, ry = 0.0, rz = 0.0, seg = 18.0):
		var m = Msh.new(Geo.torus(r, tube, 7.0, seg), mat)
		m.position = Vector3(x, y, z)
		m.rotation = Vector3(rx, ry, rz)
		m.cast_shadow = true
		parent.add(m)
		return m
	var min_side = minf(w, d)
	cyl.call(g, ink, min_side * 0.47, 2.4, 0.0, 1.2, 0.0, "y", 8.0)
	cyl.call(g, gun, min_side * 0.41, 1.1, 0.0, 2.8, 0.0, "y", 12.0)
	var deck_ring = torus.call(g, hazard, min_side * 0.37, 0.42, 0.0, 3.05, 0.0, PI / 2.0)
	var frame = Grp.new()
	g.add(frame)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var x = sx * w * 0.38
			var z = sz * d * 0.35
			cyl.call(frame, steel, min_side * 0.055, 3.1, x, 3.5, z, "y", 8.0)
			box.call(frame, gun, w * 0.075, h * 0.74, d * 0.075, x, 4.2 + h * 0.37, z, sz * 0.12, 0.0, -sx * 0.13)
			box.call(frame, panel, w * 0.12, h * 0.17, d * 0.12, x, 3.5 + h * 0.72, z, 0.0, sx * sz * 0.35, 0.0)
	var i = -2.0
	while i <= 2.0:
		box.call(frame, steel if fmod(i, 2.0) else gun, w * 0.18, h * 0.66, d * 0.075, i * w * 0.18, 3.4 + h * 0.34, -d * 0.44, 0.0, i * -0.08, i * 0.035)
		i += 1.0
	var chamber = Grp.new()
	chamber.position.y = 3.1
	g.add(chamber)
	var core = cyl.call(chamber, core_mat, min_side * 0.135, h * 0.58, 0.0, h * 0.34, 0.0, "y", 12.0)
	var core_crystal = Msh.new(Geo.icosahedron(min_side * 0.14, 1.0), core_mat)
	core_crystal.position = Vector3(0.0, h * 0.35, 0.0)
	chamber.add(core_crystal)
	var capsule = cyl.call(chamber, glass, min_side * 0.22, h * 0.67, 0.0, h * 0.35, 0.0, "y", 16.0)
	var cage_rings = []
	for ky in [0.08, 0.31, 0.54, 0.68]:
		cage_rings.append(torus.call(chamber, steel, min_side * 0.235, min_side * 0.027, 0.0, h * ky, 0.0, PI / 2.0))
	var energy_coils = []
	for ky in [0.2, 0.39, 0.58]:
		energy_coils.append(torus.call(chamber, teal, min_side * 0.16, min_side * 0.018, 0.0, h * ky, 0.0, PI / 2.0, ky * 2.4))
	var scan_ring = torus.call(chamber, amber_mat, min_side * 0.19, min_side * 0.018, 0.0, h * 0.17, 0.0, PI / 2.0)
	var turbines = []
	for sx in [-1.0, 1.0]:
		var turbine = Grp.new()
		turbine.position = Vector3(sx * w * 0.46, 3.1 + h * 0.43, -d * 0.03)
		frame.add(turbine)
		turbines.append(turbine)
		cyl.call(turbine, ink, min_side * 0.13, w * 0.12, 0.0, 0.0, 0.0, "x", 12.0)
		cyl.call(turbine, steel, min_side * 0.095, w * 0.135, 0.0, 0.0, 0.0, "x", 10.0)
		torus.call(turbine, hazard, min_side * 0.105, min_side * 0.018, sx * w * 0.07, 0.0, 0.0, 0.0, PI / 2.0)
		for n in 4:
			box.call(turbine, panel, w * 0.018, min_side * 0.17, d * 0.025, sx * w * 0.075, 0.0, 0.0, 0.0, 0.0, n * PI / 2.0)
	var gantry = Grp.new()
	gantry.position.y = 3.1 + h * 0.79
	g.add(gantry)
	cyl.call(gantry, gun, min_side * 0.3, 2.2, 0.0, 0.0, 0.0, "y", 8.0)
	torus.call(gantry, steel, min_side * 0.29, min_side * 0.035, 0.0, -0.9, 0.0, PI / 2.0)
	var arms = []
	for sx in [-1.0, 1.0]:
		var arm = Grp.new()
		arm.position = Vector3(sx * w * 0.19, 0.0, d * 0.02)
		gantry.add(arm)
		box.call(arm, steel, w * 0.08, h * 0.34, d * 0.08, 0.0, -h * 0.15, 0.0, 0.0, 0.0, sx * 0.28)
		cyl.call(arm, hazard, min_side * 0.055, w * 0.09, sx * w * 0.055, -h * 0.31, 0.0, "x", 8.0)
		box.call(arm, gun, w * 0.15, h * 0.08, d * 0.06, sx * w * 0.05, -h * 0.39, d * 0.02, 0.0, sx * 0.25, sx * -0.35)
		arms.append(arm)
	var hatch_frame = Grp.new()
	hatch_frame.position = Vector3(0.0, 3.1 + h * 0.39, d * 0.47)
	g.add(hatch_frame)
	torus.call(hatch_frame, gun, min_side * 0.27, min_side * 0.055, 0.0, 0.0, 0.0)
	torus.call(hatch_frame, steel, min_side * 0.205, min_side * 0.025, 0.0, 0.0, d * 0.015)
	var hatch = cyl.call(hatch_frame, teal, min_side * 0.17, d * 0.035, 0.0, 0.0, d * 0.03, "z", 16.0)
	var iris = Grp.new()
	iris.position.z = d * 0.055
	hatch_frame.add(iris)
	var iris_blades = []
	for i2 in 6:
		var a = i2 / 6.0 * PI * 2.0
		var blade = box.call(iris, panel, min_side * 0.13, min_side * 0.055, d * 0.022, cos(a) * min_side * 0.085, sin(a) * min_side * 0.085, 0.0, 0.0, 0.0, a + 0.32)
		blade.user_data.a = a
		iris_blades.append(blade)
		box.call(hatch_frame, gun if fmod(i2, 2.0) else steel, min_side * 0.12, min_side * 0.055, d * 0.045, cos(a) * min_side * 0.31, sin(a) * min_side * 0.31, 0.0, 0.0, 0.0, a)
	var eyes = []
	for x in [-w * 0.1, 0.0, w * 0.1]:
		eyes.append(box.call(hatch_frame, eye_mat, w * 0.07, h * 0.07, d * 0.025, x, h * 0.35, d * 0.03, 0.0, 0.0, float(x) / w * -0.4))
	for x in [-w * 0.3, w * 0.3]:
		box.call(hatch_frame, hazard, w * 0.16, h * 0.055, d * 0.028, x, -h * 0.34, d * 0.03, 0.0, 0.0, 0.12 if x > 0.0 else -0.12)
	var crown = Grp.new()
	crown.position.y = 4.2 + h
	g.add(crown)
	cyl.call(crown, steel, min_side * 0.045, h * 0.34, 0.0, h * 0.12, 0.0, "y", 8.0)
	torus.call(crown, amber_mat, min_side * 0.12, min_side * 0.018, 0.0, h * 0.13, 0.0, PI / 2.0)
	box.call(crown, gun, w * 0.33, h * 0.055, d * 0.06, w * 0.08, 0.0, 0.0, 0.0, 0.0, -0.08)
	var beacon = Msh.new(Geo.icosahedron(min_side * 0.055, 0.0), eye_mat)
	beacon.position = Vector3(0.0, h * 0.31, 0.0)
	crown.add(beacon)
	var rig = {
		group = g, frame = frame, chamber = chamber, core = core, coreCrystal = core_crystal,
		capsule = capsule, cageRings = cage_rings, energyCoils = energy_coils, scanRing = scan_ring,
		turbines = turbines, gantry = gantry, arms = arms, hatchFrame = hatch_frame, hatch = hatch,
		iris = iris, irisBlades = iris_blades, eyes = eyes, crown = crown, beacon = beacon,
		deckRing = deck_ring, eye = eyes[1], eyeMat = eye_mat, coreMat = core_mat,
		glowMats = [core_mat, glass], signalMats = [teal, amber_mat],
		bodyMats = [
			[gun, Palette.PAL.gunmetal, CHAR.get("body")], [steel, Palette.PAL.steel, CHAR.get("body")],
			[panel, Palette.PAL.panel, CHAR.get("body")], [ink, Palette.PAL.ink, CHAR.get("trim")],
			[hazard, Palette.PAL.hazard, CHAR.get("ember")],
		],
		animT = 0.0, power = 0.0, dead = false, W = w, H = h, D = d,
	}
	rig.debris = [
		[turbines[0], -w * 0.2, -(3.1 + h * 0.43) + min_side * 0.15, d * 0.36, 0.44, 0.0, 1.34],
		[turbines[1], w * 0.04, -h * 0.15, -d * 0.04, -0.2, 0.0, -0.6],
		[arms[0], -w * 0.14, -h * 0.52, d * 0.22, 0.62, 0.34, 1.48],
		[arms[1], 0.0, -h * 0.05, 0.0, 0.0, 0.0, -0.58], [gantry, 0.0, -1.9, d * 0.03, 0.17, 0.0, -0.1],
		[crown, w * 0.13, -h * 0.24, -d * 0.06, 0.0, 0.0, 1.2],
		[core_crystal, w * 0.1, -h * 0.31, d * 0.13, 0.72, 0.4, 0.52],
		[hatch, 0.0, -h * 0.31, d * 0.15, 1.28, 0.0, 0.32], [deck_ring, 0.0, 0.35, 0.0, 0.2, 0.0, 0.12],
		[capsule, 0.0, -h * 0.22, 0.0, 0.0, 0.0, 0.0, 1.06, 0.14, 1.06],
		[chamber, 0.0, -0.6, 0.0, 0.06, 0.0, -0.07], [frame, 0.0, 0.0, 0.0, 0.0, 0.0, 0.04],
		[scan_ring, 0.0, -h * 0.12, d * 0.06, 0.5, 0.0, 0.3],
	]
	for i2 in iris_blades.size():
		var b = iris_blades[i2]
		var a = b.user_data.get("a")
		rig.get("debris").append([
			b, cos(a) * min_side * 0.1, sin(a) * min_side * 0.1, d * 0.05 * (1.0 if fmod(i2, 2.0) else -1.0),
			0.0, 0.0, a * 0.5 + (0.6 if fmod(i2, 2.0) else -0.7),
		])
	var _fn1 = func(_p1):
		var o = _p1[0]
		return {
			px = o.position.x, py = o.position.y, pz = o.position.z, rx = o.rotation.x, ry = o.rotation.y,
			rz = o.rotation.z, sx = o.scale.x, sy = o.scale.y, sz = o.scale.z,
		}
	rig.debrisHome = rig.get("debris").map(_fn1)
	reset_spawn_machine(rig, false)
	return rig


static func pose_spawn_machine(rig, active, hit = 0.0):
	var p = rig.get("power")
	var t = rig.get("animT")
	var pulse = 0.5 + 0.5 * sin(t * 5.2)
	rig.chamber.rotation.y = t * (0.12 + p * 0.72)
	rig.coreCrystal.rotation.x = t * (0.18 + p * 1.15)
	rig.coreCrystal.rotation.y = -t * (0.24 + p * 1.65)
	rig.coreCrystal.scale = Vector3.ONE * (0.82 + p * (0.12 + pulse * 0.1))
	for i in rig.get("energyCoils").size():
		var ring = rig.get("energyCoils")[i]
		ring.rotation.z = (-1.0 if fmod(i, 2.0) else 1.0) * t * (0.18 + p * 1.2)
		ring.rotation.x = PI / 2.0 + sin(t * 1.7 + i * 2.1) * 0.12 * p
	rig.scanRing.position.y = rig.get("H") * (0.17 + p * (0.18 + 0.34 * (0.5 + 0.5 * sin(t * 2.4))))
	rig.scanRing.scale = Vector3.ONE * (0.9 + p * (0.08 + pulse * 0.08))
	rig.iris.rotation.z = -t * (0.1 + p * 1.4)
	var iris_r = minf(rig.get("W"), rig.get("D")) * (0.085 + p * (0.055 + pulse * 0.012))
	for blade in rig.get("irisBlades"):
		var a = blade.user_data.get("a")
		blade.position.x = cos(a) * iris_r
		blade.position.y = sin(a) * iris_r
		blade.rotation.z = a + 0.32 + p * 0.62
	for i in rig.get("arms").size():
		var sign_ = 1.0 if i else -1.0
		rig.arms[i].rotation.z = sign_ * (0.08 + p * (0.18 + 0.11 * sin(t * 2.8 + i * PI)))
		rig.arms[i].rotation.y = sign_ * p * 0.12 * sin(t * 1.9)
	for i in rig.get("turbines").size():
		rig.turbines[i].rotation.x = (-1.0 if i else 1.0) * t * p * 2.2
	rig.crown.rotation.y = t * (0.08 + p * 0.55)
	rig.hatch.scale = Vector3.ONE * (0.82 + p * (0.1 + pulse * 0.08))
	rig.coreMat.color = Kit.hex(Palette.PAL.tech if active or p > 0.08 else Palette.PAL.techDim)
	rig.coreMat.emissiveIntensity = 0.14 + p * (0.42 + pulse * 0.18)
	rig.glowMats[1].emissiveIntensity = 0.1 + p * (0.22 + pulse * 0.12)
	rig.glowMats[1].opacity = 0.25 + p * (0.12 + pulse * 0.08)
	rig.signalMats[0].color = Kit.hex(Palette.PAL.tech if active or p > 0.08 else Palette.PAL.techDim)
	rig.signalMats[1].color = Kit.hex(Palette.PAL.white if p > 0.5 and pulse > 0.62 else Palette.PAL.amber)
	rig.eyeMat.color = Kit.hex(Palette.PAL.white if hit > 0.55 else 0xff2b1f if active else Palette.PAL.steel)
	rig.frame.position.x = hit * sin(t * 34.0) * 0.55
	rig.chamber.position.z = hit * cos(t * 29.0) * 0.38


static func char_materials(rig, on):
	for _e1 in rig.get("bodyMats"):
		var mat = _e1[0]
		var home = _e1[1]
		var charred = _e1[2]
		mat.color = Kit.hex(charred if on else home)
	rig.coreMat.color = Kit.hex(CHAR.get("trim") if on else Palette.PAL.techDim)
	rig.coreMat.emissiveIntensity = 0.0 if on else 0.14
	rig.glowMats[1].emissiveIntensity = 0.0 if on else 0.1
	rig.glowMats[1].opacity = 0.06 if on else 0.25
	rig.signalMats[0].color = Kit.hex(CHAR.get("trim") if on else Palette.PAL.techDim)
	rig.signalMats[1].color = Kit.hex(CHAR.get("trim") if on else Palette.PAL.amber)
	rig.eyeMat.color = Kit.hex(CHAR.get("trim") if on else Palette.PAL.steel)


static func pose_debris(rig, wrecked):
	for i in rig.get("debris").size():
		var _d1 = rig.get("debris")[i]
		var o = _d1[0]
		var dx = _d1[1]
		var dy = _d1[2]
		var dz = _d1[3]
		var rx = Kit.at(_d1, 4)
		var ry = Kit.at(_d1, 5)
		var rz = Kit.at(_d1, 6)
		var sx = Kit.at(_d1, 7)
		var sy = Kit.at(_d1, 8)
		var sz = Kit.at(_d1, 9)
		var h = rig.get("debrisHome")[i]
		if wrecked:
			o.position = Vector3(h.get("px") + dx, h.get("py") + dy, h.get("pz") + dz)
			o.rotation = Vector3(h.get("rx") + rx, h.get("ry") + ry, h.get("rz") + rz)
			o.scale = Vector3(h.get("sx") if sx == null else sx, h.get("sy") if sy == null else sy, h.get("sz") if sz == null else sz)
		else:
			o.position = Vector3(h.get("px"), h.get("py"), h.get("pz"))
			o.rotation = Vector3(h.get("rx"), h.get("ry"), h.get("rz"))
			o.scale = Vector3(h.get("sx"), h.get("sy"), h.get("sz"))


static func wreck_spawn_machine(rig):
	if not rig or rig.get("dead"):
		return
	rig.dead = true
	rig.power = 0.0
	char_materials(rig, true)
	pose_debris(rig, true)


static func reset_spawn_machine(rig, active = false):
	if not rig:
		return
	rig.animT = 0.0
	rig.power = 1.0 if active else 0.0
	if rig.get("dead"):
		rig.dead = false
		char_materials(rig, false)
	pose_debris(rig, false)
	pose_spawn_machine(rig, not (not active), 0.0)


static func update_spawn_machine(rig, dt, active = true, hit = 0.0):
	if active == null:
		active = true
	if hit == null:
		hit = 0.0
	if not rig:
		return
	if rig.get("dead"):
		return
	var d = maxf(0.0, minf(0.1, Kit.or_(dt, 0.0)))
	var target = 1.0 if active else 0.0
	rig.power += (target - rig.get("power")) * minf(1.0, d * 3.6)
	rig.animT += d * (0.45 + rig.get("power") * 1.55)
	pose_spawn_machine(rig, not (not active), maxf(0.0, minf(1.0, Kit.or_(hit, 0.0))))
