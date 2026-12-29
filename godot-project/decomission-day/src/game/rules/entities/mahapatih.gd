extends RefCounted

# port dari src/entities/mahapatih.js

const Achv = preload("res://src/game/engine/achv.gd")
const Avatar = preload("res://src/game/rules/entities/avatar.gd")
const Batch = preload("res://src/game/engine/batch.gd")
const Cfg = preload("res://src/game/engine/cfg.gd")
const Fx = preload("res://src/game/engine/fx.gd")
const Geo = preload("res://src/game/engine/geo.gd")
const Grp = preload("res://src/game/engine/grp.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const MahapatihCombatFx = preload("res://src/game/rules/entities/mahapatih_combat_fx.gd")
const MahapatihDeath = preload("res://src/game/rules/entities/mahapatih_death.gd")
const Msh = preload("res://src/game/engine/msh.gd")
const Mth = preload("res://src/game/rules/core/mth.gd")
const Mtl = preload("res://src/game/engine/mtl.gd")
const Palette = preload("res://src/game/engine/palette_.gd")
const Rig = preload("res://src/game/engine/rig.gd")
const Robots = preload("res://src/game/rules/entities/robots.gd")
const Sfx = preload("res://src/game/engine/sfx.gd")
const St = preload("res://src/game/rules/core/st.gd")
const Tank = preload("res://src/game/rules/entities/tank.gd")
const Tex = preload("res://src/game/engine/tex.gd")

const SHELL_OPEN_X := 30.0
const SHELL_ROLL := 0.66
const SHELL_DROP := 5.0
const HULL_HW := 23.0
const HULL_HL := 42.0
const WHEEL_R := 10.0
const WHEEL_W := 7.5
const WHEEL_X := 20.5
const AXLE_Z := [27.0, -2.0, -25.0]
const WHEEL_OUT := WHEEL_X + WHEEL_W / 2.0
const STEER_MAX := 0.42
const STEER_GAIN := 0.9
const STEER_EASE := 6.0
const SUSPENSION := 0.85
const CHARGE_MAX_SEC := 2.6
const ALIGN_MAX_SEC := 3.0

static var UP = null
static var tmp = null
static var muz = null


static func _boot():
	UP = Vector3(0.0, 1.0, 0.0)
	tmp = Vector3()
	muz = Vector3()


static func boss_cfg():
	return Cfg.data.campaign.bosses.mahapatih


static func mesh(parent, geo, mat, x, y, z, rx = 0.0, ry = 0.0, rz = 0.0):
	if rx == null:
		rx = 0.0
	if ry == null:
		ry = 0.0
	if rz == null:
		rz = 0.0
	var m = Msh.new(geo, mat)
	m.position = Vector3(x, y, z)
	m.rotation = Vector3(rx, ry, rz)
	m.cast_shadow = true
	m.receive_shadow = true
	parent.add(m)
	return m


static func box(parent, mat, sx, sy, sz, x, y, z, rx = 0.0, ry = 0.0, rz = 0.0):
	if rx == null:
		rx = 0.0
	if ry == null:
		ry = 0.0
	if rz == null:
		rz = 0.0
	return mesh(parent, Geo.box(sx, sy, sz), mat, x, y, z, rx, ry, rz)


static func axis_dir(rot, v):
	var s1 = sin(rot.x)
	var c1 = cos(rot.x)
	var s2 = sin(rot.y)
	var c2 = cos(rot.y)
	var s3 = sin(rot.z)
	var c3 = cos(rot.z)
	return {
		x = c2 * c3 * v[0] + -c2 * s3 * v[1] + s2 * v[2],
		y = (c1 * s3 + s1 * s2 * c3) * v[0] + (c1 * c3 - s1 * s2 * s3) * v[1] + -s1 * c2 * v[2],
		z = (s1 * s3 - c1 * s2 * c3) * v[0] + (s1 * c3 + c1 * s2 * s3) * v[1] + c1 * c2 * v[2],
	}


static func xyz(v):
	return {x = v.x, y = v.y, z = v.z}


static func mats():
	return {
		armor = Mtl.lambert({color = Palette.PAL.gunmetal}),
		armorDark = Mtl.lambert({color = Palette.PAL.ink}),
		plate = Mtl.lambert({color = Palette.PAL.concrete}),
		steel = Mtl.lambert({color = Palette.PAL.steel}),
		ember = Mtl.lambert({
			color = Palette.PAL.amberDim, emissive = Palette.PAL.amber,
			emissiveIntensity = Palette.EMISSIVE_MAX * 0.52,
		}),
		threat = Mtl.lambert({
			color = Palette.PAL.hazard, emissive = Palette.PAL.hazard,
			emissiveIntensity = Palette.EMISSIVE_MAX * 0.78,
		}),
		core = Mtl.basic({color = 0xff2020, toneMapped = false}),
		dark = Mtl.lambert({color = Palette.PAL.rubber}),
		glass = Mtl.lambert({
			color = Palette.PAL.screenBg, emissive = Palette.PAL.techDim,
			emissiveIntensity = Palette.EMISSIVE_MAX * 0.18, transparent = true, opacity = 0.82,
		}),
	}


static func build_siege_wheel(m, side_x, index):
	var steer = Grp.new()
	steer.position = Vector3(side_x * WHEEL_X, WHEEL_R, AXLE_Z[index])
	var hub = Grp.new()
	steer.add(hub)
	var raw = Grp.new()
	mesh(raw, Geo.cylinder(WHEEL_R, WHEEL_R, WHEEL_W, 14.0), m.get("dark"), 0.0, 0.0, 0.0, 0.0, 0.0, PI / 2.0)
	for i in 10:
		var a = i / 10.0 * PI * 2.0
		box(raw, m.get("dark"), WHEEL_W + 1.4, 2.2, 4.6, 0.0, cos(a) * (WHEEL_R - 0.6), sin(a) * (WHEEL_R - 0.6), -a, 0.0, 0.0)
	mesh(raw, Geo.cylinder(WHEEL_R * 0.6, WHEEL_R * 0.6, WHEEL_W + 0.6, 12.0), m.get("steel"), 0.0, 0.0, 0.0, 0.0, 0.0, PI / 2.0)
	mesh(raw, Geo.cylinder(3.0, 3.0, WHEEL_W + 1.6, 10.0), m.get("armorDark"), 0.0, 0.0, 0.0, 0.0, 0.0, PI / 2.0)
	for i in 6:
		var a = i / 6.0 * PI * 2.0
		mesh(raw, Geo.cylinder(0.7, 0.7, WHEEL_W + 2.2, 6.0), m.get("steel"), 0.0, cos(a) * 5.2, sin(a) * 5.2, 0.0, 0.0, PI / 2.0)
	hub.add(Batch.merge_object_in_place(raw))
	return {
		steer = steer, hub = hub, side = side_x, index = index, axleZ = AXLE_Z[index], steers = index == 0.0,
		baseY = WHEEL_R, bobPhase = index * 2.1 + (1.05 if side_x > 0.0 else 0.0),
	}


static func build_blade(m, side):
	var pivot = Grp.new()
	mesh(pivot, Geo.cylinder(1.2, 1.5, 15.0, 7.0), m.get("steel"), 0.0, -8.0, 0.0, 0.0, 0.0, side * 0.11)
	box(pivot, m.get("ember"), 2.8, 14.0, 1.1, side * 1.2, -19.0, 0.0, 0.0, 0.0, side * 0.13)
	box(pivot, m.get("ember"), 2.4, 12.0, 0.9, -side * 0.5, -30.0, 0.0, 0.0, 0.0, -side * 0.12)
	mesh(pivot, Geo.cone(1.45, 7.0, 6.0), m.get("ember"), side * 0.9, -39.0, 0.0, 0.0, 0.0, PI)
	return pivot


static func build_mahapatih_mesh(scale_ = 1.0):
	Tex.ground_off()
	if scale_ == null:
		scale_ = 1.0
	var group = Grp.new()
	group.name = "M0-Mahapatih-Sovereign-War-Body"
	var m = mats()
	var siege = Grp.new()
	siege.name = "Mahapatih-Siege-Chassis"
	group.add(siege)
	var shell_l = Grp.new()
	shell_l.name = "Siege-Shell-Port"
	var shell_r = Grp.new()
	shell_r.name = "Siege-Shell-Starboard"
	siege.add(shell_l)
	siege.add(shell_r)
	var raw_l = Grp.new()
	var raw_r = Grp.new()
	var split_box = func(mat, w, h, d, cx, cy, cz, rx = 0.0):
		var lo = cx - w / 2.0
		var hi = cx + w / 2.0
		for _e1 in [[raw_l, lo, minf(hi, 0.0)], [raw_r, maxf(lo, 0.0), hi]]:
			var raw = _e1[0]
			var a = _e1[1]
			var b2 = _e1[2]
			if b2 - a <= 0.000001:
				continue
			box(raw, mat, b2 - a, h, d, (a + b2) / 2.0, cy, cz, rx)
	var side_box = func(side, mat, w, h, d, cx, cy, cz, rx = 0.0, ry = 0.0, rz = 0.0): return box(raw_l if side < 0.0 else raw_r, mat, w, h, d, cx, cy, cz, rx, ry, rz)
	split_box.call(m.get("armor"), HULL_HW * 2.0, 15.0, 74.0, 0.0, 15.5, -2.0)
	split_box.call(m.get("armorDark"), 44.0, 12.0, 66.0, 0.0, 28.0, -4.0)
	split_box.call(m.get("plate"), 38.0, 3.4, 52.0, 0.0, 34.4, -8.0)
	split_box.call(m.get("plate"), 44.0, 4.4, 30.0, 0.0, 30.0, 21.0, 0.66)
	split_box.call(m.get("armor"), HULL_HW * 2.0, 4.6, 26.0, 0.0, 16.5, 31.0, -0.5)
	split_box.call(m.get("armorDark"), 42.0, 12.0, 4.5, 0.0, 22.0, 39.5, 0.16)
	split_box.call(m.get("armorDark"), 40.0, 24.0, 4.5, 0.0, 24.0, -39.5)
	split_box.call(m.get("plate"), 34.0, 3.0, 5.0, 0.0, 35.5, -35.0)
	for x in [-22.4, 22.4]:
		split_box.call(m.get("steel"), 1.6, 3.0, 62.0, x, 23.0, -4.0)
	for side in [-1.0, 1.0]:
		var sx = side * 1.0
		var outer = WHEEL_OUT
		for az in AXLE_Z:
			side_box.call(sx, m.get("armorDark"), 7.0, 2.4, 27.0, side * (outer - 3.5), 21.5, az)
			side_box.call(sx, m.get("armor"), 7.0, 5.0, 4.0, side * (outer - 3.5), 18.5, az + 12.5, 0.5)
			side_box.call(sx, m.get("armor"), 7.0, 5.0, 4.0, side * (outer - 3.5), 18.5, az - 12.5, -0.5)
		for pz in [16.0, 2.0, -12.0]:
			side_box.call(sx, m.get("plate"), 3.4, 6.0, 8.0, side * 21.3, 29.0, pz)
			side_box.call(sx, m.get("armorDark"), 2.0, 3.2, 5.4, side * (outer - 1.0), 30.0, pz)
		side_box.call(sx, m.get("armorDark"), 4.5, 8.0, 17.0, side * (outer - 2.25), 27.0, -24.0)
		side_box.call(sx, m.get("steel"), 5.0, 1.6, 12.0, side * (outer - 2.5), 12.0, -18.0)
		side_box.call(sx, m.get("steel"), 3.0, 7.0, 15.0, side * (outer - 1.5), 24.0, 22.0)
		for hz in [-4.5, 0.0, 4.5]:
			side_box.call(sx, m.get("armorDark"), 1.4, 5.0, 2.2, side * (outer - 0.7), 24.0, 22.0 + hz)
		side_box.call(sx, m.get("armorDark"), 8.0, 5.0, 3.0, side * 16.0, 25.0, 39.0)
		side_box.call(sx, m.get("ember"), 3.0, 3.0, 1.6, side * 14.0, 25.0, 40.6)
		side_box.call(sx, m.get("ember"), 3.0, 3.0, 1.6, side * 18.0, 25.0, 40.6)
		side_box.call(sx, m.get("steel"), 1.2, 9.0, 1.2, side * 21.5, 32.0, 36.0)
		side_box.call(sx, m.get("armorDark"), 1.6, 5.0, 4.5, side * 21.5, 37.0, 36.0)
		side_box.call(sx, m.get("steel"), 2.4, 4.0, 3.0, side * 8.0, 14.0, 40.0)
		side_box.call(sx, m.get("steel"), 0.9, 26.0, 0.9, side * 17.0, 48.0, -26.0)
	var hull_l = Batch.merge_object_in_place(raw_l)
	hull_l.name = "Welded-Siege-Armour-Port"
	var hull_r = Batch.merge_object_in_place(raw_r)
	hull_r.name = "Welded-Siege-Armour-Starboard"
	shell_l.add(hull_l)
	shell_r.add(hull_r)
	var hull = hull_l
	var wheels = []
	for sx in [-1.0, 1.0]:
		for i in AXLE_Z.size():
			var w = build_siege_wheel(m, sx, i)
			(shell_l if sx < 0.0 else shell_r).add(w.get("steer"))
			wheels.append(w)
	var turret = Grp.new()
	turret.position = Vector3(5.0, 37.0, 4.0)
	shell_r.add(turret)
	mesh(turret, Geo.cylinder(10.0, 12.0, 6.0, 8.0), m.get("armor"), 0.0, 0.0, 0.0)
	box(turret, m.get("armorDark"), 13.0, 4.0, 20.0, 0.0, 4.0, 4.0)
	var turret_muzzle = Grp.new()
	turret_muzzle.position = Vector3(0.0, 4.0, 9.0)
	turret.add(turret_muzzle)
	var turret_axis = null
	for x in [-2.2, 0.0, 2.2]:
		var barrel = mesh(turret_muzzle, Geo.cylinder(0.65, 0.82, 21.0, 8.0), m.get("steel"), x, 0.0, 8.0, PI / 2.0, 0.0, 0.0)
		turret_axis = axis_dir(barrel.rotation, [0.0, 1.0, 0.0])
	var muzzle_flash = mesh(turret_muzzle, Geo.sphere(2.7, 8.0, 6.0), Mtl.basic({color = Palette.PAL.amber, transparent = true, opacity = 0.0, depthWrite = false, toneMapped = false}), 0.0, 0.0, 19.0)
	muzzle_flash.cast_shadow = false
	var build_mortar = func(parent, x, y, z):
		var cradle = Grp.new()
		cradle.position = Vector3(x, y, z)
		parent.add(cradle)
		box(cradle, m.get("armorDark"), 11.0, 6.0, 13.0, 0.0, 0.0, 0.0)
		var tube = Grp.new()
		tube.rotation.x = PI / 5.0
		cradle.add(tube)
		mesh(tube, Geo.cylinder(2.8, 3.6, 22.0, 12.0), m.get("steel"), 0.0, 11.0, 0.0)
		mesh(tube, Geo.cylinder(3.6, 3.6, 3.0, 12.0), m.get("armor"), 0.0, 21.0, 0.0)
		mesh(tube, Geo.cylinder(2.3, 2.3, 0.3, 12.0), m.get("dark"), 0.0, 22.6, 0.0)
		var muzzle = Grp.new()
		muzzle.position.y = 23.0
		tube.add(muzzle)
		return {cradle = cradle, tube = tube, muzzle = muzzle}
	var siege_mortar = build_mortar.call(shell_l, -9.0, 37.0, -18.0)
	var combat = Grp.new()
	combat.name = "Mahapatih-Personal-Frame"
	combat.position.y = 9.0
	group.add(combat)
	var pelvis = Grp.new()
	pelvis.position.y = 7.0
	combat.add(pelvis)
	box(pelvis, m.get("armorDark"), 14.0, 7.0, 10.0, 0.0, 0.0, 0.0)
	var torso = Grp.new()
	torso.position.y = 12.0
	pelvis.add(torso)
	box(torso, m.get("armor"), 19.0, 20.0, 12.0, 0.0, 6.0, 0.0)
	box(torso, m.get("plate"), 22.0, 6.0, 14.0, 0.0, 9.0, 0.0)
	box(torso, m.get("armorDark"), 13.0, 5.0, 14.0, 0.0, 17.0, 0.0)
	var core = mesh(torso, Geo.sphere(4.2, 12.0, 8.0), m.get("core"), 0.0, 6.0, 6.2)
	core.cast_shadow = false
	var shutter_l = box(torso, m.get("armor"), 5.8, 11.0, 2.0, -3.2, 6.0, 6.2, 0.0, 0.0, 0.08)
	var shutter_r = box(torso, m.get("armor"), 5.8, 11.0, 2.0, 3.2, 6.0, 6.2, 0.0, 0.0, -0.08)
	var neck = mesh(torso, Geo.cylinder(2.4, 3.0, 4.0, 8.0), m.get("steel"), 0.0, 20.0, 0.0)
	var head = Grp.new()
	head.position = Vector3(0.0, 24.0, 0.0)
	torso.add(head)
	box(head, m.get("armorDark"), 8.0, 7.0, 7.0, 0.0, 0.0, 0.0)
	box(head, m.get("plate"), 8.0, 3.0, 6.0, 0.0, 2.0, 1.0)
	var eye = box(head, m.get("core"), 7.4, 1.4, 1.0, 0.0, 0.5, 4.1)
	eye.cast_shadow = false
	var shoulder_cannon = Grp.new()
	shoulder_cannon.position = Vector3(-9.0, 20.0, 0.0)
	torso.add(shoulder_cannon)
	box(shoulder_cannon, m.get("armorDark"), 6.0, 6.0, 13.0, 0.0, 0.0, 0.0)
	var cannon_barrel = mesh(shoulder_cannon, Geo.cylinder(1.2, 1.5, 15.0, 8.0), m.get("steel"), 0.0, 0.0, 9.0, PI / 2.0, 0.0, 0.0)
	var cannon_muzzle = Grp.new()
	cannon_muzzle.position = Vector3(0.0, 0.0, 17.0)
	shoulder_cannon.add(cannon_muzzle)
	var combat_mortar = build_mortar.call(torso, 10.0, 20.0, -5.0)
	combat_mortar.cradle.scale = Vector3.ONE * 0.6
	var aura = mesh(group, Geo.sphere(1.0, 24.0, 16.0), Mtl.basic({color = 0x258cff, transparent = true, opacity = 0.18, depthWrite = false, toneMapped = false}), 0.0, 29.0, 0.0)
	aura.scale = Vector3(31.0, 43.0, 29.0)
	aura.visible = false
	aura.cast_shadow = false
	var phase_ring = marker(1.0, 0x65baff)
	group.add(phase_ring)
	var slash_trails = []
	for i in 2:
		var trail = mesh(combat, Geo.ring(25.0, 35.0, 32.0, 1.0, 0.0, PI * 1.35), Mtl.basic({
			color = 0xffcc67, transparent = true, opacity = 0.0, side = Mtl.DOUBLE_SIDE, depthWrite = false,
			toneMapped = false,
		}), 0.0, 12.0 + i * 5.0, 0.0, -PI / 2.0, 0.0, 0.0)
		trail.visible = false
		trail.cast_shadow = false
		slash_trails.append(trail)
	var arms = []
	var blades = []
	for side in [-1.0, 1.0]:
		var shoulder = Grp.new()
		shoulder.position = Vector3(side * 10.0, 16.0, 0.0)
		torso.add(shoulder)
		mesh(shoulder, Geo.cylinder(4.6, 4.6, 7.0, 8.0), m.get("armor"), 0.0, 0.0, 0.0, 0.0, 0.0, PI / 2.0)
		var arm = Grp.new()
		arm.position = Vector3(side * 3.0, -4.0, 0.0)
		shoulder.add(arm)
		box(arm, m.get("armor"), 7.0, 17.0, 7.0, 0.0, -8.0, 0.0, 0.0, 0.0, side * 0.08)
		mesh(arm, Geo.cylinder(2.5, 3.0, 5.0, 8.0), m.get("steel"), 0.0, -17.0, 0.0)
		var blade = build_blade(m, side)
		blade.position = Vector3(0.0, -17.0, 0.0)
		arm.add(blade)
		arms.append({shoulder = shoulder, arm = arm})
		blades.append(blade)
	var legs_combat = []
	for side in [-1.0, 1.0]:
		var leg = Grp.new()
		leg.position = Vector3(side * 5.0, -2.0, 0.0)
		pelvis.add(leg)
		box(leg, m.get("armor"), 8.0, 18.0, 8.0, 0.0, -9.0, 0.0, 0.0, 0.0, side * 0.05)
		box(leg, m.get("armorDark"), 11.0, 5.0, 13.0, side * 1.5, -19.0, 2.0)
		legs_combat.append(leg)
	combat.visible = false
	group.scale = Vector3.ONE * scale_
	group.user_data.mahapatihRig = true
	var form = {
		forward = "z", turretAxis = turret_axis,
		cannonAxis = axis_dir(cannon_barrel.rotation, [0.0, 1.0, 0.0]), eye = xyz(eye.position),
		core = xyz(core.position), shutters = [xyz(shutter_l.position), xyz(shutter_r.position)],
		shoulders = arms.map(func(a): return xyz(a.get("shoulder").position)),
		upperArms = arms.map(func(a): return xyz(a.get("arm").position)),
		legs = legs_combat.map(func(l): return xyz(l.position)),
		siegeWheels = wheels.map(func(w): return xyz(w.get("steer").position)),
		siegeBody = {
			halfWidth = WHEEL_OUT, halfLength = HULL_HL, wheelRadius = WHEEL_R, axles = AXLE_Z.size(),
			steered = wheels.filter(func(w): return w.get("steers")).size(), steerMax = STEER_MAX,
			wheelWidth = WHEEL_W,
		},
		torso = {spanX = 19.0, depthZ = 12.0},
	}
	Tex.ground_on()
	return {
		group = group, siege = siege, shellL = shell_l, shellR = shell_r, hull = hull, hullL = hull_l,
		hullR = hull_r, wheels = wheels, turret = turret, turretMuzzle = turret_muzzle,
		muzzleFlash = muzzle_flash, siegeMortar = siege_mortar, combatMortar = combat_mortar, aura = aura,
		phaseRing = phase_ring, slashTrails = slash_trails, combat = combat, pelvis = pelvis, torso = torso,
		core = core, shutterL = shutter_l, shutterR = shutter_r, neck = neck, head = head, eye = eye,
		shoulderCannon = shoulder_cannon, cannonMuzzle = cannon_muzzle, arms = arms, blades = blades,
		legsCombat = legs_combat, materials = m, form = form,
	}


static func build_mahapatih_wave_mesh():
	var g = Grp.new()
	var mat = Mtl.basic({
		color = Palette.PAL.amber, transparent = true, opacity = 0.72, side = Mtl.DOUBLE_SIDE,
		depthWrite = false, toneMapped = false,
	})
	for z in [-3.0, 0.0, 3.0]:
		box(g, mat, 2.4, 1.0, 13.0, 0.0, 1.1, z, 0.0, 0.0, z * 0.018)
	g.visible = false
	return g


static func marker(radius, color = Palette.PAL.hazard):
	if color == null:
		color = Palette.PAL.hazard
	var mat = Mtl.basic({
		color = color, transparent = true, opacity = 0.5, side = Mtl.DOUBLE_SIDE, depthWrite = false,
		toneMapped = false,
	})
	var m = Msh.new(Geo.ring(radius * 0.74, radius, 32.0), mat)
	m.rotation.x = -PI / 2.0
	m.position.y = 0.35
	m.visible = false
	return m


static func lane_marker(width = 18.0):
	var mat = Mtl.basic({color = Palette.PAL.hazard, transparent = true, opacity = 0.34, depthWrite = false, toneMapped = false})
	var m = Msh.new(Geo.box(1.0, 0.12, width), mat)
	m.visible = false
	return m


static func build_hardline(index, count):
	var group = Grp.new()
	group.name = "Mahapatih-Hardline-%s" % [Kit.s(index + 1.0)]
	var m = mats()
	var a = index / maxf(1.0, count) * PI * 2.0 + PI / 4.0
	var radius = 128.0
	group.position = Vector3(cos(a) * radius, 0.0, sin(a) * radius)
	mesh(group, Geo.cylinder(13.0, 16.0, 5.0, 8.0), m.get("armorDark"), 0.0, 2.5, 0.0)
	mesh(group, Geo.cylinder(9.0, 11.0, 12.0, 8.0), m.get("armor"), 0.0, 9.0, 0.0)
	for i in 4:
		box(group, m.get("steel"), 2.0, 10.0, 2.0, cos(i * PI / 2.0) * 8.0, 9.0, sin(i * PI / 2.0) * 8.0)
	var core = mesh(group, Geo.sphere(4.2, 10.0, 7.0), m.get("core"), 0.0, 15.0, 0.0)
	var cable = Grp.new()
	var len_ = radius - 13.0
	box(cable, m.get("armorDark"), len_, 1.8, 4.2, -len_ / 2.0 - 12.0, 1.0, 0.0)
	box(cable, m.get("threat"), len_, 0.55, 1.1, -len_ / 2.0 - 12.0, 2.0, 0.0)
	cable.rotation.y = -a
	group.add(cable)
	group.visible = false
	return {
		group = group, core = core, cable = cable, home = group.position, hp = 0.0, maxHp = 0.0,
		alive = true, hitT = 0.0, index = index,
	}


static func add_to(parent, object):
	Kit.or_(parent, Rig.scene).add(object)
	return object


static func detach_siege(b):
	var p = b.get("parts")
	if Kit.same(p.get("siege").get("parent"), p.get("worldParent")):
		return
	p.get("worldParent").add(p.get("siege"))
	p.siege.position = p.get("group").position
	p.siege.rotation = Vector3(0.0, p.get("group").rotation.y, 0.0)
	p.siege.scale = p.get("group").scale
	b.siegeDetached = true


static func reattach_siege(b):
	var p = b.get("parts")
	if not Kit.same(p.get("siege").get("parent"), p.get("group")):
		p.get("group").add(p.get("siege"))
	p.siege.position = Vector3(0.0, 0.0, 0.0)
	p.siege.rotation = Vector3(0.0, 0.0, 0.0)
	p.siege.scale = Vector3.ONE * 1.0
	for _e1 in [[p.get("shellL"), -1.0], [p.get("shellR"), 1.0]]:
		var shell = _e1[0]
		var side = _e1[1]
		shell.position = Vector3(0.0, 0.0, 0.0)
		shell.rotation = Vector3(0.0, 0.0, 0.0)
		null
	b.siegeDetached = false


static func open_siege_shells(b, k):
	var p = b.get("parts")
	var e = k * k * (3.0 - 2.0 * k)
	for _e1 in [[p.get("shellL"), -1.0], [p.get("shellR"), 1.0]]:
		var shell = _e1[0]
		var side = _e1[1]
		shell.position.x = side * SHELL_OPEN_X * e
		shell.position.y = -SHELL_DROP * e
		shell.rotation.z = -side * SHELL_ROLL * e


static func create_mahapatih(opts = {}):
	var b = boss_cfg()
	var parent = Kit.or_(opts.get("parent"), Rig.scene)
	var parts = build_mahapatih_mesh(1.0 if Kit.g(opts, "scale") == null else opts.scale)
	add_to(parent, parts.get("group"))
	parts.worldParent = Kit.or_(parent, Rig.scene)
	var artillery = []
	for i in Kit.count(maxf(1.0, Kit.i32(b.get("artillery").get("poolSize")))):
		var shell = add_to(parent, Tank.mortar_shell())
		shell.visible = false
		var mark = add_to(parent, marker(b.get("artillery").get("radius")))
		artillery.append({
			shell = shell, marker = mark, active = false, t = 0.0, locked = false, x = 0.0, z = 0.0,
			offset = 0.0, serial = 0.0,
		})
	var waves = []
	for i in Kit.count(maxf(1.0, Kit.i32(b.get("wave").get("poolSize")))):
		var body = add_to(parent, build_mahapatih_wave_mesh())
		waves.append({
			body = body, active = false, x = 0.0, z = 0.0, dx = 0.0, dz = 0.0, speed = 0.0, life = 0.0,
			damage = 0.0, radius = 0.0, kind = "wave",
		})
	var shots = []
	var shot_count = maxf(4.0, Kit.i32(b.get("turret").get("burst")) + 2.0)
	var shot_geo = Geo.sphere(1.15, 8.0, 6.0)
	var shot_mat = Mtl.basic({color = 0x72a8e8, toneMapped = false})
	for i in Kit.count(shot_count):
		var body = Msh.new(shot_geo, shot_mat)
		body.visible = false
		add_to(parent, body)
		shots.append({
			body = body, active = false, dx = 0.0, dz = 0.0, speed = 0.0, life = 0.0, damage = 0.0, radius = 2.0,
			kind = "turret",
		})
	var telegraphs = {
		charge = add_to(parent, lane_marker(b.get("charge").get("knockback") * 0.5)),
		lunge = add_to(parent, lane_marker(b.get("lunge").get("width") * 2.0)),
		seismicA = add_to(parent, marker(b.get("seismic").get("radius") * 0.62, Palette.PAL.amber)),
		seismicB = add_to(parent, marker(b.get("seismic").get("radius") * 0.68, Palette.PAL.amber)),
		blade = add_to(parent, marker(b.get("blade").get("radius"), Palette.PAL.amber)),
		sweep = add_to(parent, lane_marker(b.get("hardline").get("sweepWidth") * 2.0)),
	}
	var hardlines = []
	for i in Kit.count(maxf(1.0, Kit.i32(b.get("hardline").get("anchorCount")))):
		var h = build_hardline(i, Kit.i32(b.get("hardline").get("anchorCount")))
		parts.get("group").add(h.get("group"))
		hardlines.append(h)
	var boss = {
		parent = parent, parts = parts, artillery = artillery, waves = waves, shots = shots,
		telegraphs = telegraphs, hardlines = hardlines,
		combatFx = MahapatihCombatFx.build_mahapatih_combat_fx(parent),
		deathFx = MahapatihDeath.build_mahapatih_death(parts, parent), active = false, phase = "dormant",
		phaseSerial = 0.0, hp = 0.0, maxHp = 0.0, score = b.get("score"), dead = false, deathDone = false,
		deathT = 0.0, transitionT = 0.0, phaseBeat = 0.0, mortarLeft = 0.0, mortarT = 0.0,
		siegeDetached = false, attackIndex = 0.0, attackState = "cooldown", attackT = 0.0, attackData = null,
		turretLeft = 0.0, turretT = 0.0, hoverT = 0.0, hitT = 0.0, sweepAngle = 0.0,
		sweepState = "telegraph", sweepT = b.get("hardline").get("sweepTelegraphSec"), sweepHitCd = 0.0,
		shutterOpen = false, shutterT = b.get("core").get("shutterClosedSec"), chargePath = null,
		lastChargePath = null, hazardsCleared = true, rewardGranted = false, callbackPhase = null,
		speedNow = 0.0, rollNow = 0.0, yawRate = 0.0, steerNow = 0.0, lastX = 0.0, lastZ = 0.0,
		lastYaw = 0.0, gaitT = 0.0, chaseDist = null, orbitSign = 1.0, moveVX = 0.0, moveVZ = 0.0,
		maneuverT = 0.0, accelNow = 0.0, actionKick = 0.0,
	}
	reset_mahapatih(boss, opts)
	return boss


static func set_visible(b, visible):
	b.parts.group.visible = Kit.truthy(visible)
	if not Kit.same(b.get("parts").get("siege").get("parent"), b.get("parts").get("group")):
		b.parts.siege.visible = Kit.truthy(visible)
	for h in b.get("hardlines"):
		if not Kit.same(h.get("group").get("parent"), b.get("parts").get("group")):
			h.group.visible = Kit.truthy(visible)
	if not visible:
		clear_mahapatih_hazards(b)


static func reset_mahapatih(b, opts = {}):
	if opts == null:
		opts = {}
	if not b:
		return
	var b2 = boss_cfg()
	clear_mahapatih_hazards(b)
	MahapatihDeath.reset_mahapatih_death(b.get("deathFx"))
	b.active = not (not opts.get("active"))
	b.dead = false
	b.deathDone = false
	b.deathT = 0.0
	b.phase = Kit.or_(opts.get("phase"), "siege") if b.get("active") else "dormant"
	b.phaseSerial = 0.0
	b.hp = b2.get("siegeHp")
	b.maxHp = b2.get("siegeHp")
	b.score = b2.get("score")
	b.transitionT = 0.0
	b.attackIndex = 0.0
	b.attackState = "cooldown"
	b.phaseBeat = 0.0
	b.mortarLeft = 0.0
	b.mortarT = 0.0
	b.attackT = b2.get("attackGapSec") if opts.get("holdSec") == null else opts.get("holdSec")
	b.attackData = null
	b.turretLeft = 0.0
	b.turretT = 0.0
	b.hoverT = 0.0
	b.hitT = 0.0
	b.sweepAngle = 0.0
	b.sweepState = "telegraph"
	b.sweepT = b2.get("hardline").get("sweepTelegraphSec")
	b.sweepHitCd = 0.0
	b.shutterOpen = false
	b.shutterT = b2.get("core").get("shutterClosedSec")
	b.chargePath = null
	b.lastChargePath = null
	b.rewardGranted = false
	b.callbackPhase = null
	b.combatFx.hits = 0.0
	b.speedNow = 0.0
	b.rollNow = 0.0
	b.yawRate = 0.0
	b.steerNow = 0.0
	b.gaitT = 0.0
	b.chaseDist = null
	b.orbitSign = 1.0
	b.moveVX = 0.0
	b.moveVZ = 0.0
	b.maneuverT = 0.0
	b.accelNow = 0.0
	b.actionKick = 0.0
	var p = b.get("parts")
	p.group.position = Vector3(Kit.or_(Kit.g(opts, "x"), 0.0), Kit.or_(Kit.g(opts, "y"), 0.0), Kit.or_(Kit.g(opts, "z"), 0.0))
	b.lastX = p.get("group").position.x
	b.lastZ = p.get("group").position.z
	p.group.rotation = Vector3(0.0, Kit.or_(opts.get("yaw"), 0.0), 0.0)
	p.group.scale = Vector3.ONE * Kit.or_(Kit.g(opts, "scale"), 1.0)
	b.lastYaw = p.get("group").rotation.y
	reattach_siege(b)
	p.siege.visible = b.get("active") and (b.get("phase") == "siege" or b.get("phase") == "dormant")
	p.combat.visible = b.get("active") and not p.get("siege").visible
	p.combat.position = Vector3(0.0, 9.0, 0.0)
	p.combat.rotation = Vector3(0.0, 0.0, 0.0)
	p.pelvis.rotation = Vector3(0.0, 0.0, 0.0)
	p.torso.rotation = Vector3(0.0, 0.0, 0.0)
	p.torso.position.y = 12.0
	p.shoulderCannon.position.z = 0.0
	p.aura.visible = b.get("phase") == "hardline"
	p.phaseRing.visible = false
	p.combatMortar.tube.position.y = 0.0
	p.siegeMortar.tube.position.y = p.get("combatMortar").get("tube").position.y
	p.combatMortar.cradle.rotation.y = 0.0
	p.siegeMortar.cradle.rotation.y = p.get("combatMortar").get("cradle").rotation.y
	for trail in p.get("slashTrails"):
		trail.visible = false
	p.head.rotation = Vector3(0.0, 0.0, 0.0)
	for leg in p.get("legsCombat"):
		leg.rotation = Vector3(0.0, 0.0, 0.0)
	p.turret.rotation = Vector3(0.0, 0.0, 0.0)
	p.muzzleFlash.material.opacity = 0.0
	p.core.visible = true
	p.core.scale = Vector3.ONE * 1.0
	p.materials.core.color = Kit.hex(0xff2020)
	p.shutterL.position.x = -3.2
	p.shutterR.position.x = 3.2
	p.materials.threat.emissiveIntensity = Palette.EMISSIVE_MAX * 0.78
	for w in p.get("wheels"):
		w.steer.rotation = Vector3(0.0, 0.0, 0.0)
		w.hub.rotation = Vector3(0.0, 0.0, 0.0)
		w.steer.position.y = w.get("baseY")
	for arm in p.get("arms"):
		arm.shoulder.rotation = Vector3(0.0, 0.0, 0.0)
		arm.arm.rotation = Vector3(0.0, 0.0, 0.0)
	for blade in p.get("blades"):
		blade.rotation = Vector3(0.0, 0.0, 0.0)
	for h in b.get("hardlines"):
		if not Kit.same(h.get("group").get("parent"), p.get("group")):
			p.get("group").add(h.get("group"))
		h.group.position = h.get("home")
		h.group.rotation = Vector3(0.0, 0.0, 0.0)
		h.group.scale = Vector3.ONE * 1.0
		h.maxHp = b2.get("hardline").get("anchorHp")
		h.hp = h.get("maxHp")
		h.alive = true
		h.hitT = 0.0
		h.group.visible = b.get("phase") == "hardline"
		h.core.visible = true
		h.cable.visible = true
		h.core.scale = Vector3.ONE * 1.0
	set_visible(b, b.get("active"))


static func set_mahapatih_warmup_visible(b, visible = true):
	if not b:
		return
	b.combatFx.root.position = b.get("parts").get("group").position
	b.combatFx.hit.visible = Kit.truthy(visible)
	b.combatFx.sweep.visible = b.get("combatFx").get("hit").visible
	b.deathFx.root.position = b.get("parts").get("group").position
	MahapatihDeath.warm_mahapatih_death(b.get("deathFx"), visible)
	b.parts.group.visible = Kit.truthy(visible)
	b.parts.siege.visible = Kit.truthy(visible)
	b.parts.combat.visible = Kit.truthy(visible)
	b.parts.aura.visible = Kit.truthy(visible)
	b.parts.phaseRing.visible = Kit.truthy(visible)
	for trail in b.get("parts").get("slashTrails"):
		trail.visible = Kit.truthy(visible)
		trail.material.opacity = 0.5
	for h in b.get("hardlines"):
		h.group.visible = Kit.truthy(visible)
	var slot = 0.0
	for a in b.get("artillery"):
		a.shell.visible = Kit.truthy(visible)
		a.marker.visible = Kit.truthy(visible)
		a.shell.position = Vector3(b.get("parts").get("group").position.x + fmod(slot, 5.0) * 9.0 - 18.0, 7.0, b.get("parts").get("group").position.z - 74.0 - Kit.i32(slot / 5.0) * 12.0)
		a.marker.position = Vector3(b.get("parts").get("group").position.x + fmod(slot, 5.0) * 9.0 - 18.0, 0.3, b.get("parts").get("group").position.z - 74.0 - Kit.i32(slot / 5.0) * 12.0)
		slot += 1.0
	slot = 0.0
	for p in Kit.list(b.get("waves")) + Kit.list(b.get("shots")):
		p.body.visible = Kit.truthy(visible)
		p.body.position = Vector3(b.get("parts").get("group").position.x + fmod(slot, 8.0) * 7.0 - 25.0, 2.0, b.get("parts").get("group").position.z + 72.0 + Kit.i32(slot / 8.0) * 9.0)
		slot += 1.0
	slot = 0.0
	for t in b.get("telegraphs").values():
		t.visible = Kit.truthy(visible)
		t.position = Vector3(b.get("parts").get("group").position.x + slot * 8.0 - 20.0, 0.25, b.get("parts").get("group").position.z + 45.0)
		slot += 1.0


static func hide_projectile(p):
	p.active = false
	p.body.visible = false


static func clear_mahapatih_hazards(b):
	if not b:
		return
	if b.get("combatFx") != null:
		b.combatFx.root.position = Vector3(0.0, 0.0, 0.0)
		b.combatFx.hitT = 0.0
		b.combatFx.hit.visible = false
		b.combatFx.sweep.visible = b.get("combatFx").get("hit").visible
		Avatar.set_avatar_electric_hit(0.0)
	for a in Kit.or_(b.get("artillery"), []):
		Sfx.stop_loop_sfx(a.get("snd"))
		a.snd = null
		a.active = false
		a.shell.visible = false
		a.marker.visible = false
	for p in Kit.or_(b.get("waves"), []):
		hide_projectile(p)
	for p in Kit.or_(b.get("shots"), []):
		hide_projectile(p)
	if b.get("telegraphs") != null:
		for t in b.get("telegraphs").values():
			t.visible = false
	if Kit.truthy(b.get("parts")):
		b.parts.muzzleFlash.material.opacity = 0.0
	b.hazardsCleared = true
	b.mortarLeft = 0.0
	if Kit.truthy(b.get("parts")):
		b.parts.aura.visible = false
		b.parts.phaseRing.visible = false
		for trail in b.get("parts").get("slashTrails"):
			trail.visible = false


static func phase_changed(b, phase, ctx):
	b.moveVZ = 0.0
	b.moveVX = b.get("moveVZ")
	b.phase = phase
	b.phaseSerial += 1.0
	b.callbackPhase = phase
	if ctx.get("onPhase"):
		ctx.onPhase.call(phase, b)


static func gap(b):
	var b2 = boss_cfg()
	var frac = float(b.get("hp")) / b.get("maxHp") if b.get("maxHp", NAN) > 0.0 else 1.0
	return b2.get("attackGapSec") * (b2.get("enrageGapMul") if frac <= 0.35 else 1.0)


static func end_attack(b):
	b.attackIndex += 1.0
	b.attackState = "cooldown"
	b.attackT = gap(b)
	b.attackData = null
	b.chargePath = null
	for t in b.get("telegraphs").values():
		t.visible = false
	b.hazardsCleared = not any_hazard(b)


static func any_hazard(b):
	return b.get("artillery").any(func(a): return a.get("active")) or b.get("waves").any(func(p): return p.get("active")) or b.get("shots").any(func(p): return p.get("active")) or b.get("telegraphs").values().any(func(t): return t.visible)


static func face_toward(b, x, z, rate, dt):
	var want = atan2(x - b.get("parts").get("group").position.x, z - b.get("parts").get("group").position.z)
	var d = want - b.get("parts").get("group").rotation.y
	while d > PI:
		d -= PI * 2.0
	while d < -PI:
		d += PI * 2.0
	b.parts.group.rotation.y += clampf(d, -rate * dt, rate * dt)
	return absf(d)


static func set_lane_mesh(m, path):
	var dx = path.get("x1") - path.get("x0")
	var dz = path.get("z1") - path.get("z0")
	var len_ = Kit.hypot(dx, dz)
	m.scale.x = maxf(1.0, len_)
	m.position = Vector3((path.get("x0") + path.get("x1")) / 2.0, 0.3, (path.get("z0") + path.get("z1")) / 2.0)
	m.rotation.y = -atan2(dz, dx)
	m.visible = true


static func nearest_charge_path(b, ctx):
	var lanes = Kit.or_(ctx.get("chargeLanes"), [])
	if not lanes.size():
		var z = Kit.or_(Kit.g(ctx.get("center"), "z"), 0.0) - 120.0 if b.get("parts").get("group").position.z < Kit.or_(Kit.g(ctx.get("center"), "z"), 0.0) else Kit.or_(Kit.g(ctx.get("center"), "z"), 0.0) + 120.0
		return {
			x0 = b.get("parts").get("group").position.x, z0 = z,
			x1 = b.get("parts").get("group").position.x + (220.0 if b.get("parts").get("group").position.x < Kit.or_(Kit.g(ctx.get("center"), "x"), Kit.g(b.get("parts").get("group").position, "x")) else -220.0),
			z1 = z,
		}
	var best = null
	var best_d = INF
	for lane in lanes:
		for rev in [false, true]:
			var x0 = lane.get("x1") if rev else lane.get("x0")
			var z0 = lane.get("z1") if rev else lane.get("z0")
			var d = Kit.hypot(b.get("parts").get("group").position.x - x0, b.get("parts").get("group").position.z - z0)
			if d < best_d:
				best_d = d
				best = {x0 = lane.get("x1"), z0 = lane.get("z1"), x1 = lane.get("x0"), z1 = lane.get("z0")} if rev else Kit.merge([lane])
	return best


static func segment_blocked(ax, az, bx, bz, avoid):
	if not avoid:
		return false
	return Mth.seg_point_dist2(ax, 0.0, az, bx, 0.0, bz, avoid.x, 0.0, avoid.z) < pow(avoid.get("radius"), 2.0)


static func steer_dir(px, pz, tx, tz, avoid):
	var dx = tx - px
	var dz = tz - pz
	var d = Kit.or_(Kit.hypot(dx, dz), 1.0)
	dx /= float(d)
	dz /= float(d)
	if not avoid:
		return {x = dx, z = dz}
	var ax = avoid.x - px
	var az = avoid.z - pz
	var along = ax * dx + az * dz
	if along <= 0.0 or along - avoid.get("radius") > d:
		return {x = dx, z = dz}
	var side = -ax * dz + az * dx
	var k = 1.0 - minf(1.0, absf(side) / avoid.get("radius"))
	if k <= 0.0:
		return {x = dx, z = dz}
	var sign_ = -1.0 if side >= 0.0 else 1.0
	var mx = dx + -dz * sign_ * k * 1.6
	var mz = dz + dx * sign_ * k * 1.6
	var m = Kit.or_(Kit.hypot(mx, mz), 1.0)
	return {x = mx / m, z = mz / m}


static func pursue(b, dt, ctx, speed, standoff):
	var b2 = boss_cfg()
	var m = b2.get("motion")
	var g = b.get("parts").get("group")
	var tx = Rig.camera.position.x
	var tz = Rig.camera.position.z
	var dist = Kit.hypot(tx - g.position.x, tz - g.position.z)
	b.maneuverT += dt
	var side = sin(b.get("maneuverT") * PI * 2.0 / m.get("orbitPeriodSec"))
	b.orbitSign = -1.0 if side < 0.0 else 1.0
	var nx = (tx - g.position.x) / maxf(1.0, dist)
	var nz = (tz - g.position.z) / maxf(1.0, dist)
	var radial = clampf((dist - standoff) / maxf(1.0, standoff), -1.0, 1.0)
	var near = 1.0 - clampf((dist - standoff) / m.get("flankRange"), 0.0, 1.0)
	var lateral = side * near * (m.get("orbitSpeedMul") if dist <= standoff else m.get("flankStrength"))
	var dx = nx * radial - nz * lateral
	var dz = nz * radial + nx * lateral
	var weight = minf(1.0, Kit.hypot(dx, dz))
	var dir = steer_dir(g.position.x, g.position.z, g.position.x + dx * m.get("flankRange"), g.position.z + dz * m.get("flankRange"), ctx.get("avoid"))
	dx = dir.x * speed * weight
	dz = dir.z * speed * weight
	var dvx = dx - b.get("moveVX")
	var dvz = dz - b.get("moveVZ")
	var dv = Kit.hypot(dvx, dvz)
	var rate = m.get("braking") if Kit.hypot(dx, dz) < Kit.hypot(b.get("moveVX"), b.get("moveVZ")) else m.get("acceleration")
	var ease_ = minf(1.0, rate * dt / dv) if dv > 0.0 else 0.0
	b.moveVX += dvx * ease_
	b.moveVZ += dvz * ease_
	if b.get("phase") == "siege":
		if Kit.hypot(b.get("moveVX"), b.get("moveVZ")) > 0.01:
			face_toward(b, g.position.x + b.get("moveVX"), g.position.z + b.get("moveVZ"), b2.get("turnRadPerSec"), dt)
		var forward = maxf(0.0, b.get("moveVX") * sin(g.rotation.y) + b.get("moveVZ") * cos(g.rotation.y))
		b.moveVX = sin(g.rotation.y) * forward
		b.moveVZ = cos(g.rotation.y) * forward
	else:
		face_toward(b, tx, tz, b2.get("turnRadPerSec"), dt)
	var old_x = g.position.x
	var old_z = g.position.z
	g.position.x += b.get("moveVX") * dt
	g.position.z += b.get("moveVZ") * dt
	if ctx.get("clampBoss"):
		ctx.clampBoss.call(g.position)
	if dt > 0.0:
		b.moveVX = (g.position.x - old_x) / dt
		b.moveVZ = (g.position.z - old_z) / dt
	return dist


static func chase_speed(b, dist):
	var b2 = boss_cfg()
	var m = b2.get("motion")
	var k = clampf(float(dist - m.get("dashFrom")) / m.get("dashBlend"), 0.0, 1.0)
	var blend = k * k * (3.0 - 2.0 * k)
	var walk = b2.get("moveSpeed") if b.get("phase") == "siege" else b2.get("combat").get("speed")
	var dash = b2.get("moveSpeed") * m.get("siegeDashMul") if b.get("phase") == "siege" else b2.get("combat").get("dashSpeed")
	return walk + (dash - walk) * blend


static func player_charge_path(b, ctx):
	var dx = Rig.camera.position.x - b.get("parts").get("group").position.x
	var dz = Rig.camera.position.z - b.get("parts").get("group").position.z
	var d = Kit.hypot(dx, dz)
	if d < 1.0 or segment_blocked(b.get("parts").get("group").position.x, b.get("parts").get("group").position.z, Rig.camera.position.x, Rig.camera.position.z, ctx.get("avoid")):
		return Kit.merge([nearest_charge_path(b, ctx), {align = true}])
	var run = d + maxf(90.0, boss_cfg().get("charge").get("speed") * 0.55)
	return {
		x0 = b.get("parts").get("group").position.x, z0 = b.get("parts").get("group").position.z,
		x1 = b.get("parts").get("group").position.x + dx / d * run,
		z1 = b.get("parts").get("group").position.z + dz / d * run, align = false,
	}


static func start_artillery(b):
	b.mortarLeft = boss_cfg().get("artillery").get("burst")
	b.mortarT = 0.0
	b.attackState = "artillery"
	b.hazardsCleared = false


static func fire_artillery(b):
	var a = boss_cfg().get("artillery")
	var a2 = Kit.find(b.get("artillery"), func(q): return not q.get("active"))
	if not a2:
		return false
	var rig = b.get("parts").get("siegeMortar") if b.get("phase") == "siege" else b.get("parts").get("combatMortar")
	rig.cradle.rotation.y = atan2(Rig.camera.position.x - b.get("parts").get("group").position.x, Rig.camera.position.z - b.get("parts").get("group").position.z) - b.get("parts").get("group").rotation.y
	muz = rig.get("muzzle").world_pos()
	var dist = Kit.hypot(Rig.camera.position.x - muz.x, Rig.camera.position.z - muz.z)
	var rise = minf(0.5 * a.get("gravity") * pow(a.get("maxFlightSec") * 0.45, 2.0), maxf(a.get("apexHeight"), dist * a.get("apexRatio")))
	var apex = maxf(muz.y, 5.0) + rise
	var up = sqrt(2.0 * (apex - muz.y) / a.get("gravity"))
	a2.t = up + sqrt(2.0 * (apex - 5.0) / a.get("gravity"))
	a2.vy = a.get("gravity") * up
	a2.trailT = 0.0
	a2.snd = null
	a2.x = Rig.camera.position.x
	a2.z = Rig.camera.position.z
	a2.vx = (a2.x - muz.x) / a2.get("t")
	a2.vz = (a2.z - muz.z) / a2.get("t")
	a2.locked = false
	a2.active = true
	a2.marker.visible = true
	a2.shell.visible = a2.get("marker").visible
	a2.serial += 1.0
	a2.shell.position = muz
	a2.marker.position = Vector3(a2.x, 0.38, a2.z)
	a2.marker.scale = Vector3.ONE * 1.0
	a2.marker.material.opacity = 0.32
	tmp = Vector3(a2.get("vx"), a2.get("vy"), a2.get("vz")).normalized()
	a2.shell.quaternion = Quaternion(UP, tmp)
	rig.tube.position.y = -2.0
	b.actionKick = 0.55
	Fx.spawn_ground_puff(muz.x, muz.z, 0xcbd2da, 3.0, muz.y)
	Sfx.play_sfx(Sfx.sfx_tank_mortar, 0.7)
	return true


static func start_siege_attack(b, ctx):
	var b2 = boss_cfg()
	b.moveVZ = 0.0
	b.moveVX = b.get("moveVZ")
	match fmod(b.get("attackIndex"), 4.0):
		0.0:
			start_artillery(b)
		1.0:
			var path = player_charge_path(b, ctx)
			b.attackData = {path = path, state = "align" if path.get("align") else "telegraph", hit = false, t = 0.0}
			b.attackState = "charge"
			b.attackT = b2.get("charge").get("telegraphSec")
			b.chargePath = path
			b.lastChargePath = Kit.merge([path])
			if not path.get("align"):
				set_lane_mesh(b.get("telegraphs").get("charge"), path)
		2.0:
			b.attackState = "seismicTelegraph"
			b.attackT = b2.get("seismic").get("telegraphSec")
			b.attackData = {x = Rig.camera.position.x, z = Rig.camera.position.z}
			place_seismic_telegraphs(b)
			b.telegraphs.seismicA.visible = true
			b.telegraphs.seismicB.visible = true
			b.hazardsCleared = false
		_:
			b.attackState = "turretTelegraph"
			b.attackT = b2.get("turret").get("telegraphSec")
			b.hazardsCleared = false


static func start_personal_attack(b):
	var b2 = boss_cfg()
	b.moveVZ = 0.0
	b.moveVX = b.get("moveVZ")
	var choice = (3.0 if fmod(b.get("attackIndex"), 2.0) else 0.0) if b.get("phase") == "core" else fmod(b.get("attackIndex"), 4.0)
	match choice:
		0.0:
			b.attackState = "bladeApproach"
			b.attackT = b2.get("blade").get("approachSec")
		1.0:
			var dx = Rig.camera.position.x - b.get("parts").get("group").position.x
			var dz = Rig.camera.position.z - b.get("parts").get("group").position.z
			var d = Kit.or_(Kit.hypot(dx, dz), 1.0)
			var path = {
				x0 = b.get("parts").get("group").position.x, z0 = b.get("parts").get("group").position.z,
				x1 = b.get("parts").get("group").position.x + dx / d * 150.0,
				z1 = b.get("parts").get("group").position.z + dz / d * 150.0,
			}
			b.attackData = {path = path, hit = false}
			b.chargePath = path
			b.lastChargePath = Kit.merge([path])
			set_lane_mesh(b.get("telegraphs").get("lunge"), path)
			b.attackState = "lungeTelegraph"
			b.attackT = b2.get("lunge").get("telegraphSec")
		_:
			var angle = atan2(Rig.camera.position.z - b.get("parts").get("group").position.z, Rig.camera.position.x - b.get("parts").get("group").position.x)
			var reach = b2.get("wave").get("speed") * b2.get("wave").get("lifeSec") * 0.5 if choice == 2.0 else 220.0
			var lane = {
				x0 = b.get("parts").get("group").position.x, z0 = b.get("parts").get("group").position.z,
				x1 = b.get("parts").get("group").position.x + cos(angle) * reach,
				z1 = b.get("parts").get("group").position.z + sin(angle) * reach,
			}
			b.attackData = {angle = angle, lane = lane}
			if choice == 2.0:
				b.attackState = "waveTelegraph"
				b.attackT = b2.get("wave").get("telegraphSec")
				set_lane_mesh(b.get("telegraphs").get("charge"), lane)
			else:
				b.attackState = "cannonTelegraph"
				b.attackT = b2.get("cannon").get("telegraphSec")
				set_lane_mesh(b.get("telegraphs").get("lunge"), lane)
	b.hazardsCleared = false


static func spawn_shot(b, kind, speed, damage, radius, tx, tz, muzzle):
	var p = Kit.find(b.get("shots"), func(x): return not x.get("active"))
	if not p:
		return false
	var cruise_y = 24.0 if kind == "cannon" else 29.0
	if muzzle:
		muz = muzzle.world_pos()
	else:
		muz = Vector3(b.get("parts").get("group").position.x, cruise_y, b.get("parts").get("group").position.z)
	var angle = atan2(tz - muz.z, tx - muz.x)
	p.active = true
	p.kind = kind
	p.speed = speed
	p.damage = damage
	p.radius = radius
	p.dx = cos(angle)
	p.dz = sin(angle)
	p.life = 5.0
	p.cruiseY = cruise_y
	p.body.visible = true
	p.body.position = Vector3(muz.x, muz.y, muz.z)
	p.body.scale = Vector3.ONE * (2.2 if kind == "cannon" else 1.0)
	return true


static func spawn_waves(b, frozen):
	var b2 = boss_cfg()
	var base = frozen if frozen != null else atan2(Rig.camera.position.z - b.get("parts").get("group").position.z, Rig.camera.position.x - b.get("parts").get("group").position.x)
	for off in [-0.32, 0.0, 0.32]:
		var w = Kit.find(b.get("waves"), func(x): return not x.get("active"))
		if not w:
			break
		w.active = true
		w.kind = "wave"
		w.x = b.get("parts").get("group").position.x
		w.z = b.get("parts").get("group").position.z
		w.dx = cos(base + off)
		w.dz = sin(base + off)
		w.speed = b2.get("wave").get("speed")
		w.damage = b2.get("wave").get("damage")
		w.radius = b2.get("wave").get("radius")
		w.life = b2.get("wave").get("lifeSec")
		w.body.visible = true
		w.body.position = Vector3(w.x, 0.7, w.z)
		w.body.rotation.y = -(base + off)


static func update_artillery(b, dt):
	var b2 = boss_cfg()
	b.mortarT -= dt
	if b.get("mortarLeft", NAN) > 0.0 and b.get("mortarT", NAN) <= 0.0 and fire_artillery(b):
		b.mortarLeft -= 1.0
		b.mortarT += b2.get("artillery").get("burstGapSec")
	for a in b.get("artillery"):
		if a.get("active"):
			if not a.get("locked"):
				a.x = Rig.camera.position.x
				a.z = Rig.camera.position.z
				a.vx = (a.x - a.get("shell").position.x) / maxf(0.001, a.get("t"))
				a.vz = (a.z - a.get("shell").position.z) / maxf(0.001, a.get("t"))
				a.marker.position = Vector3(a.x, 0.38, a.z)
				if a.get("t", NAN) <= b2.get("artillery").get("lockSec", NAN):
					a.locked = true
					a.marker.material.opacity = 0.82
					a.snd = Sfx.play_sfx(Sfx.sfx_tank_incoming, 0.6)
			var step_ = minf(dt, a.get("t"))
			a.shell.position.x += a.get("vx") * step_
			a.shell.position.z += a.get("vz") * step_
			a.shell.position.y += a.get("vy") * step_ - 0.5 * b2.get("artillery").get("gravity") * step_ * step_
			a.vy -= b2.get("artillery").get("gravity") * step_
			a.t -= step_
			tmp = Vector3(a.get("vx"), a.get("vy"), a.get("vz")).normalized()
			a.shell.quaternion = Quaternion(UP, tmp)
			a.trailT -= dt
			if a.get("trailT", NAN) <= 0.0:
				a.trailT = 0.12
				Fx.spawn_ground_puff(a.get("shell").position.x, a.get("shell").position.z, 0x8a8f96, 1.6, a.get("shell").position.y)
			if a.get("t", NAN) <= 0.0:
				Robots.queue_boom(a.x, 2.0, a.z, b2.get("artillery").get("radius"), true, b2.get("artillery").get("damage"), 1.0, Sfx.sfx_tank_blast)
				a.active = false
				a.shell.visible = false
				a.marker.visible = false
				Sfx.stop_loop_sfx(a.get("snd"))
				a.snd = null
				Rig.add_cam_shake(2.4)
	if b.get("phase") != "hardline" and b.get("mortarLeft", NAN) <= 0.0 and not b.get("artillery").any(func(a): return a.get("active")):
		end_attack(b)


static func move_toward_(group, x, z, speed, dt):
	var dx = x - group.position.x
	var dz = z - group.position.z
	var d = Kit.hypot(dx, dz)
	if d <= speed * dt or d < 0.01:
		group.position.x = x
		group.position.z = z
		return true
	group.position.x += dx / d * speed * dt
	group.position.z += dz / d * speed * dt
	return false


static func update_charge(b, dt, ctx = {}):
	if ctx == null:
		ctx = {}
	var b2 = boss_cfg()
	var d = b.get("attackData")
	var g = b.get("parts").get("group")
	if d == null:
		end_attack(b)
		return
	d.t = Kit.or_(d.get("t"), 0.0) + dt
	if d.get("state") == "align":
		var arrived = move_toward_(g, d.get("path").get("x0"), d.get("path").get("z0"), b2.get("moveSpeed") * 1.4, dt)
		if ctx.get("clampBoss"):
			ctx.clampBoss.call(g.position)
		face_toward(b, d.get("path").get("x1"), d.get("path").get("z1"), b2.get("turnRadPerSec"), dt)
		if arrived or d.get("t", NAN) > ALIGN_MAX_SEC:
			d.path.x0 = g.position.x
			d.path.z0 = g.position.z
			d.state = "telegraph"
			d.t = 0.0
			b.attackT = b2.get("charge").get("telegraphSec")
			set_lane_mesh(b.get("telegraphs").get("charge"), d.get("path"))
		return
	if d.get("state") == "telegraph":
		b.attackT -= dt
		face_toward(b, d.get("path").get("x1"), d.get("path").get("z1"), b2.get("turnRadPerSec"), dt)
		b.telegraphs.charge.material.opacity = 0.24 + sin(b.get("hoverT") * 16.0) * 0.1
		if b.get("attackT", NAN) <= 0.0:
			d.state = "commit"
			d.t = 0.0
			b.telegraphs.charge.visible = false
			b.actionKick = 1.0
			Sfx.play_sfx(Sfx.sfx_boss_charge, 0.8)
		return
	var old_x = g.position.x
	var old_z = g.position.z
	var step_speed = attack_speed(b2.get("charge").get("speed"), d.get("t"), b2.get("motion").get("attackRampSec"))
	var arrived = move_toward_(g, d.get("path").get("x1"), d.get("path").get("z1"), step_speed, dt)
	if ctx.get("clampBoss"):
		ctx.clampBoss.call(g.position)
	if not Kit.truthy(d.get("hit")) and Mth.seg_point_dist2(old_x, 0.0, old_z, g.position.x, 0.0, g.position.z, Rig.camera.position.x, 0.0, Rig.camera.position.z) < pow(b2.get("bodyRadius") + St.player.get("radius"), 2.0):
		d.hit = true
		Robots.queue_boom(Rig.camera.position.x, 4.0, Rig.camera.position.z, 2.0, true, b2.get("charge").get("damage"), 1.0, Sfx.sfx_tank_blast)
		Rig.add_cam_shake(3.0)
	var moved = Kit.hypot(g.position.x - old_x, g.position.z - old_z)
	if arrived or d.get("t", NAN) > CHARGE_MAX_SEC or moved < step_speed * dt * 0.2:
		end_attack(b)


static func attack_speed(top, elapsed, ramp):
	var k = clampf(elapsed / maxf(0.01, ramp), 0.0, 1.0)
	return top * (0.25 + 0.75 * k * k * (3.0 - 2.0 * k))


static func seismic_spot(b, beat):
	var b2 = boss_cfg()
	var p = b.get("attackData")
	return {x = p.x, z = p.z, r = b2.get("seismic").get("radius") * (0.62 if beat == 0.0 else 0.68)}


static func place_seismic_telegraphs(b):
	var a0 = seismic_spot(b, 0.0)
	var a1 = seismic_spot(b, 1.0)
	b.telegraphs.seismicA.position = Vector3(a0.x, 0.36, a0.z)
	b.telegraphs.seismicB.position = Vector3(a1.x, 0.35, a1.z)
	return [a0, a1]


static func update_seismic(b, dt):
	var b2 = boss_cfg()
	b.attackT -= dt
	var _d1 = place_seismic_telegraphs(b)
	var a0 = _d1[0]
	var a1 = _d1[1]
	if b.get("attackState") == "seismicTelegraph" and b.get("attackT", NAN) <= 0.0:
		Robots.queue_boom(a0.x, 2.0, a0.z, a0.r, true, b2.get("seismic").get("damage"), 1.0, Sfx.sfx_tank_blast)
		b.telegraphs.seismicA.visible = false
		b.attackState = "seismicSecond"
		b.attackT = b2.get("seismic").get("gapSec")
	elif b.get("attackState") == "seismicSecond" and b.get("attackT", NAN) <= 0.0:
		Robots.queue_boom(a1.x, 2.0, a1.z, a1.r, true, b2.get("seismic").get("damage"), 1.0, Sfx.sfx_tank_blast)
		b.telegraphs.seismicB.visible = false
		end_attack(b)


static func aim_turret(b, dt):
	var g = b.get("parts").get("group")
	var t = b.get("parts").get("turret")
	var want = atan2(Rig.camera.position.x - g.position.x, Rig.camera.position.z - g.position.z) - g.rotation.y
	var d = want - t.rotation.y
	while d > PI:
		d -= PI * 2.0
	while d < -PI:
		d += PI * 2.0
	t.rotation.y += clampf(d, -2.6 * dt, 2.6 * dt)


static func update_turret_attack(b, dt):
	var b2 = boss_cfg()
	if b.get("attackState") == "turretTelegraph":
		b.attackT -= dt
		face_toward(b, Rig.camera.position.x, Rig.camera.position.z, b2.get("turnRadPerSec"), dt)
		aim_turret(b, dt)
		if b.get("attackT", NAN) <= 0.0:
			b.attackState = "turretBurst"
			b.turretLeft = Kit.i32(b2.get("turret").get("burst"))
			b.turretT = 0.0
		return
	if b.get("attackState") == "turretBurst":
		b.turretT -= dt
		aim_turret(b, dt)
		if b.get("turretLeft", NAN) > 0.0 and b.get("turretT", NAN) <= 0.0:
			spawn_shot(b, "turret", b2.get("turret").get("bulletSpeed"), b2.get("turret").get("damage"), 2.4, Rig.camera.position.x, Rig.camera.position.z, b.get("parts").get("muzzleFlash"))
			b.parts.muzzleFlash.material.opacity = 1.0
			Sfx.play_sfx(Sfx.sfx_tank_mg, 0.45)
			b.turretLeft -= 1.0
			b.turretT = b2.get("turret").get("intervalSec")
		if b.get("turretLeft", NAN) <= 0.0 and b.get("turretT", NAN) <= 0.0:
			b.attackState = "waitProjectiles"


static func update_blade(b, dt, ctx):
	var b2 = boss_cfg()
	if b.get("attackState") == "bladeApproach":
		var d = pursue(b, dt, ctx, b2.get("combat").get("dashSpeed"), b2.get("blade").get("radius") * 0.7)
		b.attackT -= dt
		if d <= b2.get("blade").get("radius", NAN) or b.get("attackT", NAN) <= 0.0:
			b.moveVZ = 0.0
			b.moveVX = b.get("moveVZ")
			b.attackState = "bladeTelegraph"
			b.attackT = b2.get("blade").get("telegraphSec")
			b.attackData = {hit = false}
			b.telegraphs.blade.visible = true
		return
	b.attackT -= dt
	b.telegraphs.blade.position = Vector3(b.get("parts").get("group").position.x, 0.35, b.get("parts").get("group").position.z)
	var state = b.get("attackState")
	var duration = b2.get("blade").get("telegraphSec") if state == "bladeTelegraph" else b2.get("blade").get("firstSwingSec") if state == "bladeFirst" else b2.get("blade").get("secondGapSec") if state == "bladeSecond" else b2.get("blade").get("recoverSec")
	var k = clampf(1.0 - float(b.get("attackT")) / duration, 0.0, 1.0)
	MahapatihCombatFx.pose_mahapatih_blade(b.get("parts"), state, k, b2.get("blade").get("radius"))
	if (state == "bladeFirst" or state == "bladeSecond") and k >= 0.48 and not Kit.truthy(b.get("attackData").get("hit")):
		b.attackData.hit = true
		b.actionKick = 1.0
		Robots.queue_boom(b.get("parts").get("group").position.x, 4.0, b.get("parts").get("group").position.z, b2.get("blade").get("radius"), true, b2.get("blade").get("damage"), 1.0, Sfx.sfx_melee_hit)
		if Kit.hypot(Rig.camera.position.x - b.get("parts").get("group").position.x, Rig.camera.position.z - b.get("parts").get("group").position.z) < b2.get("blade").get("radius", NAN):
			Rig.add_cam_shake(b2.get("blade").get("hitShake"))
	if b.get("attackT", NAN) > 0.0:
		return
	if state == "bladeTelegraph":
		b.attackState = "bladeFirst"
		b.attackT = b2.get("blade").get("firstSwingSec")
		b.attackData.hit = false
		Sfx.play_sfx(Sfx.sfx_mahapatih_blade, 0.82)
	elif state == "bladeFirst":
		b.attackState = "bladeSecond"
		b.attackT = b2.get("blade").get("secondGapSec")
		b.attackData.hit = false
		Sfx.play_sfx(Sfx.sfx_mahapatih_blade, 0.98, 1.12)
	elif state == "bladeSecond":
		b.telegraphs.blade.visible = false
		b.attackState = "bladeRecover"
		b.attackT = b2.get("blade").get("recoverSec")
	else:
		for trail in b.get("parts").get("slashTrails"):
			trail.visible = false
		end_attack(b)


static func update_lunge(b, dt, ctx):
	var b2 = boss_cfg()
	var d = b.get("attackData")
	var g = b.get("parts").get("group")
	if b.get("attackState") == "lungeTelegraph":
		b.attackT -= dt
		face_toward(b, d.get("path").get("x1"), d.get("path").get("z1"), b2.get("turnRadPerSec"), dt)
		if b.get("attackT", NAN) <= 0.0:
			b.attackState = "lungeCommit"
			b.telegraphs.lunge.visible = false
			d.t = 0.0
			b.actionKick = 1.0
			Sfx.play_sfx(Sfx.sfx_boss_charge, 0.82, 1.1)
		return
	var old_x = g.position.x
	var old_z = g.position.z
	d.t = Kit.or_(d.get("t"), 0.0) + dt
	var step_speed = attack_speed(b2.get("lunge").get("speed"), d.get("t"), b2.get("motion").get("attackRampSec"))
	var arrived = move_toward_(g, d.get("path").get("x1"), d.get("path").get("z1"), step_speed, dt)
	if ctx.get("clampBoss"):
		ctx.clampBoss.call(g.position)
	if not Kit.truthy(d.get("hit")) and Mth.seg_point_dist2(old_x, 0.0, old_z, g.position.x, 0.0, g.position.z, Rig.camera.position.x, 0.0, Rig.camera.position.z) < pow(b2.get("lunge").get("width") + St.player.get("radius"), 2.0):
		d.hit = true
		Robots.queue_boom(Rig.camera.position.x, 4.0, Rig.camera.position.z, 2.0, true, b2.get("lunge").get("damage"), 1.0, Sfx.sfx_tank_blast)
	var moved = Kit.hypot(g.position.x - old_x, g.position.z - old_z)
	if arrived or d.get("t", NAN) > CHARGE_MAX_SEC or moved < step_speed * dt * 0.2:
		end_attack(b)


static func update_personal_attack(b, dt, ctx):
	var b2 = boss_cfg()
	if b.get("attackState").begins_with("blade"):
		update_blade(b, dt, ctx)
		return
	if b.get("attackState") == "lungeTelegraph" or b.get("attackState") == "lungeCommit":
		update_lunge(b, dt, ctx)
		return
	if b.get("attackState") == "waveTelegraph":
		b.attackT -= dt
		if b.get("attackData") != null:
			face_toward(b, b.get("attackData").get("lane").get("x1"), b.get("attackData").get("lane").get("z1"), b2.get("turnRadPerSec"), dt)
		if b.get("attackT", NAN) <= 0.0:
			spawn_waves(b, Kit.g(b.get("attackData"), "angle"))
			b.actionKick = 0.7
			b.telegraphs.charge.visible = false
			Sfx.play_sfx(Sfx.sfx_mahapatih_wave, 0.82)
			b.attackState = "waitProjectiles"
		return
	if b.get("attackState") == "cannonTelegraph":
		b.attackT -= dt
		if b.get("attackData") != null:
			face_toward(b, b.get("attackData").get("lane").get("x1"), b.get("attackData").get("lane").get("z1"), b2.get("turnRadPerSec"), dt)
		if b.get("attackT", NAN) <= 0.0:
			var lane = Kit.g(b.get("attackData"), "lane")
			b.actionKick = 1.0
			spawn_shot(b, "cannon", b2.get("cannon").get("speed"), b2.get("cannon").get("damage"), b2.get("cannon").get("radius"), lane.get("x1") if lane else Rig.camera.position.x, lane.get("z1") if lane else Rig.camera.position.z, b.get("parts").get("cannonMuzzle"))
			b.telegraphs.lunge.visible = false
			Sfx.play_sfx(Sfx.sfx_mahapatih_cannon, 0.78)
			b.attackState = "waitProjectiles"


static func hit_player_with(p):
	Robots.queue_boom(Rig.camera.position.x, 3.0, Rig.camera.position.z, p.get("radius"), true, p.get("damage"), 1.0, Sfx.sfx_tank_blast)


static func update_projectiles(b, dt, ctx):
	for p in b.get("waves"):
		if p.get("active"):
			var old_x = p.x
			var old_z = p.z
			p.x += p.get("dx") * p.get("speed") * dt
			p.z += p.get("dz") * p.get("speed") * dt
			p.life -= dt
			p.body.position = Vector3(p.x, 0.7, p.z)
			if Mth.seg_point_dist2(old_x, 0.0, old_z, p.x, 0.0, p.z, Rig.camera.position.x, 0.0, Rig.camera.position.z) < pow(p.get("radius") + St.player.get("radius"), 2.0):
				hit_player_with(p)
				hide_projectile(p)
			elif p.get("life", NAN) <= 0.0 or ctx.get("projectileAllowed") and not ctx.projectileAllowed.call(p.x, p.z):
				hide_projectile(p)
	for p in b.get("shots"):
		if p.get("active"):
			var old_x = p.get("body").position.x
			var old_z = p.get("body").position.z
			p.body.position.x += p.get("dx") * p.get("speed") * dt
			p.body.position.z += p.get("dz") * p.get("speed") * dt
			p.life -= dt
			if p.get("cruiseY") != null:
				p.body.position.y += (p.get("cruiseY") - p.get("body").position.y) * minf(1.0, dt * 5.0)
			if Mth.seg_point_dist2(old_x, 0.0, old_z, p.get("body").position.x, 0.0, p.get("body").position.z, Rig.camera.position.x, 0.0, Rig.camera.position.z) < pow(p.get("radius") + St.player.get("radius"), 2.0):
				hit_player_with(p)
				hide_projectile(p)
			elif p.get("life", NAN) <= 0.0 or ctx.get("projectileAllowed") and not ctx.projectileAllowed.call(p.get("body").position.x, p.get("body").position.z):
				hide_projectile(p)


static func begin_transition(b, ctx):
	var b2 = boss_cfg()
	clear_mahapatih_hazards(b)
	b.hp = 0.0
	b.transitionT = b2.get("transitionSec")
	b.attackState = "transition"
	b.phaseBeat = 0.0
	detach_siege(b)
	phase_changed(b, "transition", ctx)
	Rig.add_cam_shake(5.0)
	Fx.explode_at(Vector3(b.get("parts").get("group").position.x, 18.0, b.get("parts").get("group").position.z), 18.0, 1.0, Sfx.sfx_tank_explode)


static func finish_transition(b, ctx):
	var b2 = boss_cfg()
	var p = b.get("parts")
	open_siege_shells(b, 1.0)
	p.combat.visible = true
	p.combat.position.y = 9.0
	p.combat.rotation = Vector3(0.0, 0.0, 0.0)
	p.phaseRing.visible = false
	b.maxHp = b2.get("combatHp")
	b.hp = b.get("maxHp")
	b.attackIndex = 0.0
	b.attackState = "cooldown"
	b.attackT = b2.get("attackGapSec")
	phase_changed(b, "personal", ctx)


static func begin_hardline(b, ctx):
	var b2 = boss_cfg()
	clear_mahapatih_hazards(b)
	b.parts.pelvis.rotation = Vector3(0.0, 0.0, 0.0)
	b.parts.combat.position.y = 9.0
	for arm in b.get("parts").get("arms"):
		arm.arm.rotation = Vector3(0.0, 0.0, 0.0)
	b.hp = 0.0
	b.maxHp = b2.get("combatHp")
	b.attackIndex = 2.0
	b.attackState = "cooldown"
	b.attackT = b2.get("attackGapSec")
	b.sweepState = "telegraph"
	b.sweepT = b2.get("hardline").get("sweepTelegraphSec")
	b.sweepAngle = 0.0
	b.sweepHitCd = 0.0
	b.transitionT = b2.get("phaseFx").get("hardlineSec")
	b.phaseBeat = 0.0
	b.attackState = "phaseTransition"
	for h in b.get("hardlines"):
		h.maxHp = b2.get("hardline").get("anchorHp")
		h.hp = h.get("maxHp")
		h.alive = true
		h.group.visible = true
		h.core.visible = true
		h.cable.visible = true
	phase_changed(b, "hardline", ctx)


static func begin_core(b, ctx):
	var b2 = boss_cfg()
	clear_mahapatih_hazards(b)
	b.get("parts").get("group").update_matrix_world(true)
	for h in b.get("hardlines"):
		b.get("parent").attach(h.get("group"))
	b.maxHp = b2.get("coreHp")
	b.hp = b.get("maxHp")
	b.attackIndex = 2.0
	b.attackState = "cooldown"
	b.attackT = b2.get("attackGapSec")
	b.shutterOpen = false
	b.shutterT = b2.get("core").get("shutterClosedSec")
	b.transitionT = b2.get("phaseFx").get("coreSec")
	b.phaseBeat = 0.0
	b.attackState = "phaseTransition"
	phase_changed(b, "core", ctx)


static func update_phase_transition(b, dt, ctx):
	var b2 = boss_cfg()
	var p = b.get("parts")
	var siege = b.get("phase") == "transition"
	var hard = b.get("phase") == "hardline"
	var duration = b2.get("transitionSec") if siege else b2.get("phaseFx").get("hardlineSec") if hard else b2.get("phaseFx").get("coreSec")
	b.transitionT = maxf(0.0, b.get("transitionT") - dt)
	var k = 1.0 - float(b.get("transitionT")) / duration
	var smooth = func(v):
		v = clampf(v, 0.0, 1.0)
		return v * v * (3.0 - 2.0 * v)
	var beats = [0.18, 0.43, 0.72]
	while b.get("phaseBeat", NAN) < beats.size() and k >= beats[b.get("phaseBeat")]:
		tmp = p.get("group").world_pos()
		tmp.y += 22.0 + b.get("phaseBeat") * 9.0
		Fx.explode_at(tmp, 12.0 + b.get("phaseBeat") * 6.0, 1.0, Sfx.sfx_tank_explode)
		Rig.add_cam_shake(b2.get("phaseFx").get("pulseShake"))
		b.phaseBeat += 1.0
	p.phaseRing.visible = true
	p.phaseRing.material.color = Kit.hex(0x55aaff if hard else Palette.PAL.amber)
	p.phaseRing.scale = Vector3.ONE * (12.0 + smooth.call((k - 0.18) / 0.7) * 135.0)
	p.phaseRing.material.opacity = sin(k * PI) * 0.8
	if siege:
		open_siege_shells(b, smooth.call((k - 0.18) / 0.48))
		var rise = smooth.call((k - 0.3) / 0.46)
		p.combat.visible = k >= 0.22
		p.combat.position.y = -7.0 + rise * 16.0 + sin(PI * rise) * 8.0
		p.combat.rotation.x = (1.0 - rise) * 0.35
		p.torso.rotation.x = -sin(rise * PI) * 0.45
		for i in p.get("arms").size():
			p.arms[i].shoulder.rotation.z = (-1.0 if i else 1.0) * sin(k * PI) * 0.9
	else:
		p.aura.visible = true
		var power = smooth.call(k / 0.75) if hard else 1.0 - smooth.call((k - 0.35) / 0.4)
		p.aura.scale = Vector3(31.0 * (0.8 + power * 0.2), 43.0, 29.0 * (0.8 + power * 0.2))
		p.aura.material.opacity = power * (0.18 + sin(k * 80.0) * 0.05)
		p.torso.rotation.x = sin(k * PI * 2.0) * 0.22
		p.torso.rotation.z = sin(k * 95.0) * sin(k * PI) * 0.035
		p.torso.position.y = 12.0 - sin(k * PI) * 3.0
		p.head.rotation.x = -sin(k * PI) * 0.25
		for i in p.get("arms").size():
			p.arms[i].shoulder.rotation.z = (-1.0 if i else 1.0) * sin(k * PI) * 0.65
		for i in b.get("hardlines").size():
			var h = b.get("hardlines")[i]
			if hard:
				h.group.visible = k > i * 0.12
				h.cable.visible = k > 0.2 + i * 0.12
		var opening = 0.0 if hard else smooth.call((k - 0.55) / 0.4)
		p.shutterL.position.x = -3.2 - opening * 5.3
		p.shutterR.position.x = 3.2 + opening * 5.3
	if b.get("transitionT", NAN) > 0.0:
		return
	p.phaseRing.visible = false
	p.torso.rotation = Vector3(0.0, 0.0, 0.0)
	p.torso.position.y = 12.0
	p.head.rotation = Vector3(0.0, 0.0, 0.0)
	for arm in p.get("arms"):
		arm.shoulder.rotation = Vector3(0.0, 0.0, 0.0)
	if siege:
		finish_transition(b, ctx)
		return
	p.aura.visible = Kit.truthy(hard)
	b.attackState = "cooldown"
	b.attackT = b2.get("attackGapSec")
	b.mortarT = 0.0
	b.shutterOpen = not hard
	b.shutterT = b2.get("core").get("shutterOpenSec")
	if ctx.get("onPhase"):
		ctx.onPhase.call(b.get("phase"), b)


static func kill_mahapatih(b, ctx):
	Achv.record_boss_achievement("mahapatih")
	var b2 = boss_cfg()
	clear_mahapatih_hazards(b)
	b.hp = 0.0
	b.dead = true
	b.deathDone = false
	b.deathT = 0.0
	b.attackState = "dead"
	if not b.get("rewardGranted"):
		b.rewardGranted = true
		St.add_score(b2.get("score"))
		St.stats.kills += 1.0
	MahapatihDeath.begin_mahapatih_death(b, ctx)
	phase_changed(b, "dying", ctx)


static func update_hardline_sweep(b, dt):
	var b2 = boss_cfg()
	var t = b.get("telegraphs").get("sweep")
	b.sweepHitCd = maxf(0.0, b.get("sweepHitCd") - dt)
	if b.get("sweepState") == "telegraph":
		b.sweepT -= dt
		t.visible = true
		t.position = Vector3(b.get("parts").get("group").position.x, 0.32, b.get("parts").get("group").position.z)
		t.scale.x = 300.0
		t.rotation.y = -b.get("sweepAngle")
		t.material.color = Kit.hex(0x59bfff)
		t.material.opacity = 0.18 + sin(b.get("hoverT") * 15.0) * 0.07
		if b.get("sweepT", NAN) <= 0.0:
			b.sweepState = "active"
			t.material.opacity = 0.12
			Sfx.play_sfx(Sfx.sfx_mahapatih_electric, 0.78)
		return
	b.sweepAngle += b2.get("hardline").get("sweepRadPerSec") * dt
	t.rotation.y = -b.get("sweepAngle")
	var dx = Rig.camera.position.x - b.get("parts").get("group").position.x
	var dz = Rig.camera.position.z - b.get("parts").get("group").position.z
	var side = absf(-sin(b.get("sweepAngle")) * dx + cos(b.get("sweepAngle")) * dz)
	var along = absf(cos(b.get("sweepAngle")) * dx + sin(b.get("sweepAngle")) * dz)
	var player_angle = atan2(dz, dx) + b.get("parts").get("group").rotation.y
	var quadrant = floorf((player_angle - PI / 4.0) / (PI * 2.0) * b.get("hardlines").size() + 0.5)
	quadrant = fmod(fmod(quadrant, b.get("hardlines").size()) + b.get("hardlines").size(), b.get("hardlines").size())
	var sector_powered = not (not Kit.g(Kit.at(b.get("hardlines"), quadrant), "alive"))
	if sector_powered and side < b2.get("hardline").get("sweepWidth") + St.player.get("radius") and along < 150.0 and b.get("sweepHitCd", NAN) <= 0.0:
		if Robots.damage_player_electric(b2.get("hardline").get("sweepDamage"), b.get("parts").get("group").position.x, b.get("parts").get("group").position.z):
			b.combatFx.hitT = b2.get("hardline").get("electricHitSec")
			b.combatFx.hits += 1.0
			Avatar.set_avatar_electric_hit(b2.get("hardline").get("electricHitSec"))
		b.sweepHitCd = b2.get("hardline").get("sweepHitCooldownSec")


static func update_core_shutters(b, dt):
	var b2 = boss_cfg()
	b.shutterT -= dt
	if b.get("shutterT", NAN) <= 0.0:
		b.shutterOpen = not b.get("shutterOpen")
		b.shutterT = b2.get("core").get("shutterOpenSec") if b.get("shutterOpen") else b2.get("core").get("shutterClosedSec")
		Sfx.play_sfx(Sfx.sfx_mahapatih_shutter, 0.68, 1.08 if b.get("shutterOpen") else 0.92)
	var target = 8.5 if b.get("shutterOpen") else 3.2
	b.parts.shutterL.position.x += (-target - b.get("parts").get("shutterL").position.x) * minf(1.0, dt * 7.0)
	b.parts.shutterR.position.x += (target - b.get("parts").get("shutterR").position.x) * minf(1.0, dt * 7.0)


static func siege_ellipse(b, pad = 0.0):
	if pad == null:
		pad = 0.0
	var f = b.get("parts").get("form").get("siegeBody")
	return {hw = f.get("halfWidth") + pad, hl = f.get("halfLength") + pad, yaw = b.get("parts").get("group").rotation.y}


static func to_ellipse(e, cx, cz, wx, wz):
	var c = cos(e.get("yaw"))
	var s = sin(e.get("yaw"))
	var dx = wx - cx
	var dz = wz - cz
	return {x = (dx * c - dz * s) / e.get("hw"), z = (dx * s + dz * c) / e.get("hl")}


static func body_hit(b, bx, bz, px, pz):
	var b2 = boss_cfg()
	if b.get("phase") != "siege":
		return Mth.seg_point_dist2(px, 0.0, pz, bx, 0.0, bz, b.get("parts").get("group").position.x, 0.0, b.get("parts").get("group").position.z) < pow(b2.get("hitRadius"), 2.0)
	var e = siege_ellipse(b)
	var a = to_ellipse(e, b.get("parts").get("group").position.x, b.get("parts").get("group").position.z, px, pz)
	var c = to_ellipse(e, b.get("parts").get("group").position.x, b.get("parts").get("group").position.z, bx, bz)
	return Mth.seg_point_dist2(a.x, 0.0, a.z, c.x, 0.0, c.z, 0.0, 0.0, 0.0) < 1.0


static func mahapatih_bullet_hit(b, shot, ctx = {}):
	if not b or not shot or not b.get("active") or b.get("dead") or b.get("transitionT", NAN) > 0.0 or b.get("phase") == "transition" or b.get("phase") == "dormant" or b.get("phase") == "dying" or b.get("phase") == "wreck":
		return false
	var b2 = boss_cfg()
	var bx = shot.get("mesh").position.x
	var bz = shot.get("mesh").position.z
	if b.get("phase") == "hardline":
		for h in b.get("hardlines"):
			if h.get("alive"):
				tmp = h.get("group").world_pos()
				if Mth.seg_point_dist2(shot.get("px"), 0.0, shot.get("pz"), bx, 0.0, bz, tmp.x, 0.0, tmp.z) < pow(b2.get("hardline").get("hitRadius"), 2.0):
					var damage = shot.get("damage") if shot.get("damage") != null else Cfg.data.weapons.bulletDamage
					h.hp -= maxf(1.0, damage)
					h.hitT = 1.0
					St.stats.hits += 1.0
					if h.get("hp", NAN) <= 0.0:
						h.hp = 0.0
						h.alive = false
						h.core.visible = false
						h.cable.visible = false
						Fx.explode_at(Vector3(tmp.x, 7.0, tmp.z), 12.0, 1.0, Sfx.sfx_tank_explode)
						var remaining = b.get("hardlines").filter(func(x): return x.get("alive")).size()
						if ctx.get("onAnchor"):
							ctx.onAnchor.call(h.get("index"), remaining)
						if remaining == 0.0:
							begin_core(b, ctx)
					return true
		return body_hit(b, bx, bz, shot.get("px"), shot.get("pz"))
	if not body_hit(b, bx, bz, shot.get("px"), shot.get("pz")):
		return false
	if b.get("phase") != "core" or b.get("shutterOpen"):
		var damage = shot.get("damage") if shot.get("damage") != null else Cfg.data.weapons.bulletDamage
		damage_mahapatih(b, damage, {ctx = ctx})
		St.stats.hits += 1.0
	return true


static func damage_mahapatih(b, damage, opts = {}):
	if not b or not b.get("active") or b.get("dead") or b.get("transitionT", NAN) > 0.0 or b.get("phase") == "dormant" or b.get("phase") == "transition" or b.get("phase") == "hardline":
		return false
	if b.get("phase") == "core" and not b.get("shutterOpen") and not opts.get("force"):
		return false
	var ctx = Kit.or_(opts.get("ctx"), {})
	b.hp -= maxf(1.0, damage)
	b.hitT = 1.0
	if b.get("hp", NAN) <= 0.0:
		if b.get("phase") == "siege":
			begin_transition(b, ctx)
		elif b.get("phase") == "personal":
			begin_hardline(b, ctx)
		elif b.get("phase") == "core":
			kill_mahapatih(b, ctx)
	return true


static func update_rig(b, dt):
	var p = b.get("parts")
	b.hoverT += dt
	p.siegeMortar.tube.position.y *= exp(-dt * 9.0)
	p.combatMortar.tube.position.y *= exp(-dt * 9.0)
	b.actionKick = maxf(0.0, b.get("actionKick") - dt * 4.5)
	p.muzzleFlash.material.opacity = maxf(0.0, p.get("muzzleFlash").get("material").get("opacity") - dt * 12.0)
	if b.get("hitT", NAN) > 0.0:
		b.hitT = maxf(0.0, b.get("hitT") - dt * 6.0)
	var b2 = boss_cfg()
	var move_k = clampf(Kit.or_(b.get("speedNow"), 0.0) / maxf(1.0, b2.get("moveSpeed")), 0.0, 1.8)
	var pose_ease = 1.0 - exp(-dt * 10.0)
	b.gaitT += dt * (2.4 + move_k * 6.5)
	if b.get("phase") == "siege":
		if not b.get("dead"):
			aim_turret(b, dt)
		var pitch = clampf(float(b.get("accelNow")) / b2.get("motion").get("acceleration"), -1.0, 1.0) * -0.055 - b.get("actionKick") * 0.08
		p.turret.rotation.x += (pitch - p.get("turret").rotation.x) * pose_ease
		var want = clampf(Kit.or_(b.get("yawRate"), 0.0) * STEER_GAIN, -STEER_MAX, STEER_MAX)
		b.steerNow += (want - b.get("steerNow")) * minf(1.0, dt * STEER_EASE)
		var spin = Kit.or_(b.get("rollNow"), 0.0) * dt / WHEEL_R
		for w in p.get("wheels"):
			w.hub.rotation.x += spin
			if w.get("steers"):
				w.steer.rotation.y = b.get("steerNow")
			w.steer.position.y = w.get("baseY") + sin(b.get("gaitT") * 1.7 + w.get("bobPhase")) * SUSPENSION * minf(1.0, move_k)
	elif b.get("phase") == "personal" or b.get("phase") == "hardline" or b.get("phase") == "core":
		var yaw = p.get("group").rotation.y
		var forward = (b.get("moveVX") * sin(yaw) + b.get("moveVZ") * cos(yaw)) / maxf(1.0, b2.get("combat").get("dashSpeed"))
		var sideways = (b.get("moveVX") * cos(yaw) - b.get("moveVZ") * sin(yaw)) / maxf(1.0, b2.get("combat").get("dashSpeed"))
		var windup = b.get("attackState").ends_with("Telegraph")
		var committed = b.get("attackState") == "lungeCommit"
		var blade = b.get("attackState").begins_with("blade")
		var stride = sin(b.get("gaitT")) * minf(1.0, move_k)
		p.combat.position.y = 9.0 + sin(b.get("hoverT") * 2.4) * 0.35 + absf(stride) * 1.4
		var pitch = -0.13 if windup else 0.28 if committed else forward * 0.16 + b.get("actionKick") * 0.14
		var roll = -sideways * 0.18
		p.torso.rotation.x += (pitch - p.get("torso").rotation.x) * pose_ease
		p.torso.rotation.z += (roll - p.get("torso").rotation.z) * pose_ease
		var twist = (-0.3 if b.get("attackState") == "bladeSecond" else 0.3) if blade else stride * 0.045
		p.torso.rotation.y += (twist - p.get("torso").rotation.y) * pose_ease
		p.torso.position.y += ((10.0 if windup else 12.0) - p.get("torso").position.y) * pose_ease
		p.head.rotation.y = -p.get("torso").rotation.y * 0.65
		p.shoulderCannon.position.z = -b.get("actionKick") * 1.8
		for i in p.get("legsCombat").size():
			var sign_ = -1.0 if i else 1.0
			p.legsCombat[i].rotation.x = stride * sign_ * 0.45
			p.legsCombat[i].rotation.z = -sideways * 0.12
			var arm_pitch = -0.3 if blade else -0.22 if windup else -stride * sign_ * 0.22
			p.arms[i].shoulder.rotation.x += (arm_pitch - p.get("arms")[i].get("shoulder").rotation.x) * pose_ease
		if not b.get("attackState").begins_with("blade"):
			for blade2 in p.get("blades"):
				blade2.rotation.x *= exp(-dt * 5.0)
				blade2.rotation.z *= exp(-dt * 5.0)
	p.materials.core.color = Kit.hex(Palette.PAL.white if b.get("hitT", NAN) > 0.0 else 0xff2020)
	if b.get("phase") == "hardline" and b.get("transitionT", NAN) <= 0.0:
		p.aura.visible = true
		p.aura.material.opacity = 0.16 + sin(b.get("hoverT") * 3.1) * 0.045
		var pulse = 1.0 + sin(b.get("hoverT") * 2.3) * 0.025
		p.aura.scale = Vector3(31.0 * pulse, 43.0 * pulse, 29.0 * pulse)
		p.torso.position.y = 12.0 + sin(b.get("hoverT") * 2.2) * 0.45
		p.torso.rotation.x = sin(b.get("hoverT") * 1.6) * 0.025
		p.head.rotation.x = sin(b.get("hoverT") * 1.3) * 0.035
		for i in p.get("arms").size():
			p.arms[i].shoulder.rotation.z = (-1.0 if i else 1.0) * (0.08 + sin(b.get("hoverT") * 1.8) * 0.025)
	if b.get("phase") == "core" and b.get("transitionT", NAN) <= 0.0:
		p.core.scale = Vector3.ONE * (1.12 + sin(b.get("hoverT") * 10.0) * 0.09 if b.get("shutterOpen") else 0.9)
		p.materials.core.color = Kit.hex(Palette.PAL.white if b.get("hitT", NAN) > 0.0 else 0xffad48 if b.get("shutterOpen") else 0xff2020)
	for h in b.get("hardlines"):
		h.hitT = maxf(0.0, h.get("hitT") - dt * 5.0)
		if h.get("core").visible:
			h.core.scale = Vector3.ONE * (1.0 + h.get("hitT") * 0.24)


static func update_death(b, dt, ctx):
	if MahapatihDeath.update_mahapatih_death(b, dt):
		b.deathDone = true
		b.dead = true
		phase_changed(b, "wreck", ctx)


static func update_mahapatih(b, dt, ctx = {}):
	if not b or not b.get("active"):
		return
	if b.get("phase") == "dying":
		update_death(b, dt, ctx)
		return
	if b.get("phase") == "wreck":
		return
	var gy = b.get("parts").get("group").rotation.y
	var mv_x = b.get("parts").get("group").position.x - b.get("lastX")
	var mv_z = b.get("parts").get("group").position.z - b.get("lastZ")
	var travel = Kit.hypot(mv_x, mv_z)
	var speed = travel / dt if dt > 0.00001 else 0.0
	b.accelNow = (speed - b.get("speedNow")) / dt if dt > 0.00001 else 0.0
	b.speedNow = speed
	var fwd = mv_x * sin(gy) + mv_z * cos(gy)
	b.rollNow = (travel if fwd >= 0.0 else -travel) / dt if dt > 0.00001 else 0.0
	var dyaw = gy - b.get("lastYaw")
	while dyaw > PI:
		dyaw -= PI * 2.0
	while dyaw < -PI:
		dyaw += PI * 2.0
	b.yawRate = float(dyaw) / dt if dt > 0.00001 else 0.0
	b.lastX = b.get("parts").get("group").position.x
	b.lastZ = b.get("parts").get("group").position.z
	b.lastYaw = gy
	update_rig(b, dt)
	update_projectiles(b, dt, ctx)
	if b.get("phase") == "dormant":
		return
	if b.get("transitionT", NAN) > 0.0 or b.get("phase") == "transition":
		update_phase_transition(b, dt, ctx)
		return
	if ctx.get("clampBoss"):
		ctx.clampBoss.call(b.get("parts").get("group").position)
	if b.get("phase") == "hardline":
		b.moveVZ = 0.0
		b.moveVX = b.get("moveVZ")
		if not ctx.get("allowAttack"):
			return
		update_hardline_sweep(b, dt)
		MahapatihCombatFx.update_mahapatih_electric(b, dt)
		b.attackState = "artillery"
		b.hazardsCleared = false
		if b.get("mortarT", NAN) <= 1.0e-8 and fire_artillery(b):
			b.mortarT += boss_cfg().get("hardline").get("barrageGapSec")
		update_artillery(b, dt)
		return
	if b.get("phase") == "core":
		update_core_shutters(b, dt)
	if not ctx.get("allowAttack"):
		b.moveVZ = 0.0
		b.moveVX = b.get("moveVZ")
		return
	if b.get("attackState") == "cooldown":
		var b2 = boss_cfg()
		var dist = Kit.hypot(Rig.camera.position.x - b.get("parts").get("group").position.x, Rig.camera.position.z - b.get("parts").get("group").position.z)
		b.chaseDist = pursue(b, dt, ctx, chase_speed(b, dist), b2.get("chaseStandoff"))
		b.attackT -= dt
		if b.get("attackT", NAN) <= 0.0 and not any_hazard(b):
			if b.get("phase") == "siege":
				start_siege_attack(b, ctx)
			else:
				start_personal_attack(b)
		return
	if b.get("attackState") == "artillery":
		update_artillery(b, dt)
	elif b.get("attackState") == "charge":
		update_charge(b, dt, ctx)
	elif b.get("attackState") == "seismicTelegraph" or b.get("attackState") == "seismicSecond":
		update_seismic(b, dt)
	elif b.get("attackState") == "turretTelegraph" or b.get("attackState") == "turretBurst":
		update_turret_attack(b, dt)
	elif b.get("attackState") == "waitProjectiles":
		var b2 = boss_cfg()
		b.chaseDist = pursue(b, dt, ctx, chase_speed(b, Kit.hypot(Rig.camera.position.x - b.get("parts").get("group").position.x, Rig.camera.position.z - b.get("parts").get("group").position.z)) * b2.get("motion").get("waitSpeedMul"), b2.get("chaseStandoff"))
		if not b.get("waves").any(func(p): return p.get("active")) and not b.get("shots").any(func(p): return p.get("active")):
			end_attack(b)
	else:
		update_personal_attack(b, dt, ctx)


static func push_circle(pos, x, z, radius):
	var dx = pos.x - x
	var dz = pos.z - z
	var d2 = dx * dx + dz * dz
	if d2 >= radius * radius:
		return false
	if d2 < 0.000001:
		pos.x = x - radius
		return true
	var d = sqrt(d2)
	pos.x = x + dx / d * radius
	pos.z = z + dz / d * radius
	return true


static func push_ellipse(pos, cx, cz, e):
	var l = to_ellipse(e, cx, cz, pos.x, pos.z)
	var d2 = l.x * l.x + l.z * l.z
	if d2 >= 1.0:
		return false
	var lx = l.x
	var lz = l.z
	if d2 < 1.0e-9:
		lx = 1.0
		lz = 0.0
	else:
		var d = sqrt(d2)
		lx /= d
		lz /= d
	var ox = lx * e.get("hw")
	var oz = lz * e.get("hl")
	var c = cos(e.get("yaw"))
	var s = sin(e.get("yaw"))
	pos.x = cx + ox * c + oz * s
	pos.z = cz - ox * s + oz * c
	return true


static func resolve_mahapatih_block(b, pos, radius = St.player.get("radius")):
	if radius == null:
		radius = St.player.get("radius")
	if not b or not b.get("active") or not b.get("parts").get("group").visible:
		return false
	var b2 = boss_cfg()
	var hit = push_ellipse(pos, b.get("parts").get("group").position.x, b.get("parts").get("group").position.z, siege_ellipse(b, radius)) if b.get("phase") == "siege" else push_circle(pos, b.get("parts").get("group").position.x, b.get("parts").get("group").position.z, radius + b2.get("bodyRadius") * (0.72 if b.get("phase") == "personal" or b.get("phase") == "core" else 1.0))
	if b.get("phase") == "hardline":
		for h in b.get("hardlines"):
			if h.get("alive"):
				tmp = h.get("group").world_pos()
				hit = Kit.or_(push_circle(pos, tmp.x, tmp.z, radius + b2.get("hardline").get("hitRadius") * 0.72), hit)
	return hit


static func mahapatih_debug(b):
	if not b:
		return null
	var b2 = boss_cfg()
	var _fn1 = func(h):
		var p = Vector3()
		p = h.get("group").world_pos()
		return {
			index = h.get("index"), hp = h.get("hp"), maxHp = h.get("maxHp"), alive = h.get("alive"),
			visible = h.get("group").visible, x = p.x, z = p.z,
			detached = not Kit.same(h.get("group").get("parent"), b.get("parts").get("group")),
			hazardSectorEnabled = h.get("alive"),
		}
	var _fn2 = func(_p1):
		var key = _p1[0]
		var value = _p1[1]
		return [
			key,
			{
				visible = value.visible, x = value.position.x, z = value.position.z,
				opacity = value.get("material").get("opacity"),
			},
		]
	var _fn3 = func():
		var n = [0.0]
		var _fn3 = func(o):
			if o.get("isPointLight"):
				n[0] += 1.0
		b.get("parts").get("group").traverse(_fn3)
		return n[0] == 0.0
	return {
		active = b.get("active"), phase = b.get("phase"), phaseSerial = b.get("phaseSerial"),
		form = b.get("parts").get("form"),
		wreck = {
			detached = b.get("siegeDetached") == true,
			attachedToBoss = Kit.same(b.get("parts").get("siege").get("parent"), b.get("parts").get("group")),
			anchor = {
				x = b.get("parts").get("siege").position.x, y = b.get("parts").get("siege").position.y,
				z = b.get("parts").get("siege").position.z, yaw = b.get("parts").get("siege").rotation.y,
			},
			shells = [b.get("parts").get("shellL"), b.get("parts").get("shellR")].map(func(sh): return {x = sh.position.x, y = sh.position.y, rz = sh.rotation.z}),
			splitGap = b.get("parts").get("shellR").position.x - b.get("parts").get("shellL").position.x,
		},
		hp = b.get("hp"), maxHp = b.get("maxHp"), dead = b.get("dead"), deathDone = b.get("deathDone"),
		destruction = MahapatihDeath.mahapatih_death_debug(b.get("deathFx")),
		rewardGranted = b.get("rewardGranted"), attack = b.get("attackState"),
		attackIndex = b.get("attackIndex"), attackT = b.get("attackT"),
		hitVolumes = {
			body = {
				x = b.get("parts").get("group").position.x, z = b.get("parts").get("group").position.z,
				radius = b2.get("hitRadius"),
			},
			collisionRadius = b2.get("bodyRadius"),
			siege = Kit.merge([b.get("parts").get("form").get("siegeBody"), {yaw = b.get("parts").get("group").rotation.y}]),
			coreOpen = (b.get("shutterOpen") if b.get("phase") == "core" else false),
		},
		transitionComplete = b.get("phase") != "transition" and b.get("transitionT", NAN) <= 0.0,
		transitionT = b.get("transitionT"), phaseBeat = b.get("phaseBeat"),
		electric = {
			hits = b.get("combatFx").get("hits"), hitVisible = b.get("combatFx").get("hit").visible,
			sweepVisible = b.get("combatFx").get("sweep").visible,
		},
		auraVisible = b.get("parts").get("aura").visible, hardlines = b.get("hardlines").map(_fn1),
		anchorsRemaining = b.get("hardlines").filter(func(h): return h.get("alive")).size(),
		countermand = {state = b.get("sweepState"), angle = b.get("sweepAngle"), telegraphT = b.get("sweepT")} if b.get("phase") == "hardline" else null,
		artillery = b.get("artillery").map(func(a): return {active = a.get("active"), locked = a.get("locked"), x = a.x, z = a.z, time = a.get("t")}),
		telegraphs = Kit.from_entries(Kit.entries(b.get("telegraphs")).map(_fn2)),
		chargePath = Kit.merge([b.get("chargePath")]) if Kit.truthy(b.get("chargePath")) else null,
		lastChargePath = Kit.merge([b.get("lastChargePath")]) if b.get("lastChargePath") != null else null,
		chase = {
			speed = Kit.or_(b.get("speedNow"), 0.0), dist = b.get("chaseDist"),
			velocity = {x = b.get("moveVX"), z = b.get("moveVZ")}, maneuverT = b.get("maneuverT"),
			acceleration = b.get("accelNow"), orbitSign = b.get("orbitSign"),
			pose = {
				pitch = b.get("parts").get("torso").rotation.x, roll = b.get("parts").get("torso").rotation.z,
				twist = b.get("parts").get("torso").rotation.y, recoil = b.get("actionKick"),
			},
			roll = Kit.or_(b.get("rollNow"), 0.0), yawRate = Kit.or_(b.get("yawRate"), 0.0),
			steer = Kit.or_(b.get("steerNow"), 0.0),
			wheelRoll = b.get("parts").get("wheels").map(func(w): return w.get("hub").rotation.x),
			standoff = b2.get("chaseStandoff"), walkSpeed = b2.get("moveSpeed"),
			combatSpeed = b2.get("combat").get("speed"), dashSpeed = b2.get("combat").get("dashSpeed"),
			x = b.get("parts").get("group").position.x, z = b.get("parts").get("group").position.z,
		},
		pools = {
			artillery = b.get("artillery").size(), waves = Kit.len_of(b.get("waves")),
			shots = Kit.len_of(b.get("shots")),
		},
		activeProjectiles = b.get("artillery").filter(func(a): return a.get("active")).size() + b.get("waves").filter(func(p): return p.get("active")).size() + b.get("shots").filter(func(p): return p.get("active")).size(),
		hazardsCleared = not any_hazard(b),
		wreckVisible = (b.get("parts").get("group").visible if b.get("phase") == "wreck" else false),
		zeroPointLights = _fn3.call(),
	}
