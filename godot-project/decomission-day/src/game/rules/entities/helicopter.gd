extends RefCounted

# port dari src/entities/helicopter.js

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
const Sfx = preload("res://src/game/engine/sfx.gd")
const Spr = preload("res://src/game/engine/spr.gd")
const Tex = preload("res://src/game/engine/tex.gd")

const ROTOR_SPEED := 16.0
const TAIL_SPEED := 44.0
const WASH_GAP := 0.5
const BURN_GAP := 0.3
const HELI_FLUID := 0x141210

static var FLAME_TEX = null


static func _boot():
	FLAME_TEX = null


static func flame_tex():
	if not FLAME_TEX:
		var _fn1 = func(g = null, _a1 = null, _a2 = null):
			var rg = g.createRadialGradient.call(32.0, 40.0, 2.0, 32.0, 36.0, 30.0)
			rg.addColorStop.call(0.0, "rgba(255,246,200,0.98)")
			rg.addColorStop.call(0.35, "rgba(255,170,50,0.92)")
			rg.addColorStop.call(0.7, "rgba(220,70,20,0.55)")
			rg.addColorStop.call(1.0, "rgba(120,20,0,0)")
			g.fillStyle = rg
			g.beginPath.call()
			g.ellipse.call(32.0, 36.0, 20.0, 30.0, 0.0, 0.0, 6.283)
			g["fill"].call()
		FLAME_TEX = Tex.make_texture(64.0, 64.0, _fn1)
	return FLAME_TEX


static func build_heli_flame_sprite():
	var spr = Spr.new(Mtl.sprite({
		map = flame_tex(), color = 0xffb050, transparent = true, opacity = 0.9, depthWrite = false,
		blending = Mtl.ADDITIVE, toneMapped = false,
	}))
	return spr


static func build_helicopter_mesh():
	Tex.ground_off()
	var group = Grp.new()
	var paint_mats = []
	var body = Mtl.lambert({color = Palette.PAL.white})
	var body_dk = Mtl.lambert({color = Palette.PAL.panel})
	var stripe = Mtl.lambert({color = Palette.PAL.amber})
	var glass = Mtl.lambert({color = Palette.PAL.screenBg})
	var steel = Mtl.lambert({color = Palette.PAL.steel})
	var dark = Mtl.lambert({color = Palette.PAL.gunmetal})
	var blade = Mtl.lambert({color = Palette.PAL.ink})
	var tech = Mtl.basic({color = Kit.or_(Palette.PAL.get("tech"), 0x00ffff), toneMapped = false})
	var dark_panel_mat = Mtl.lambert({color = 0x050508})
	var beacon_m = Mtl.lambert({
		color = Palette.PAL.amberDim, emissive = Palette.PAL.amber,
		emissiveIntensity = minf(0.8, Palette.EMISSIVE_MAX),
	})
	paint_mats.append_array([body, body_dk, stripe])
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
	mk.call(Geo.box(11.0, 8.0, 15.0), body, 0.0, 10.0, 1.0, group)
	mk.call(Geo.box(10.2, 7.2, 14.2), dark_panel_mat, 0.0, 10.0, 1.2, group, 0.0, 0.0, 0.0, true)
	mk.call(Geo.box(11.1, 0.4, 15.1), tech, 0.0, 11.5, 1.0, group, 0.0, 0.0, 0.0, true)
	mk.call(Geo.box(8.6, 5.5, 5.0), body, 0.0, 8.6, 9.4, group, 0.34)
	mk.call(Geo.box(2.0, 1.8, 1.0), tech, 0.0, 8.6, 11.5, group, 0.34, 0.0, 0.0, true)
	mk.call(Geo.box(8.2, 5.2, 6.4), glass, 0.0, 12.8, 6.6, group, 0.52, 0.0, 0.0, true)
	mk.call(Geo.box(8.4, 0.3, 6.6), dark, 0.0, 10.2, 6.6, group, 0.52, 0.0, 0.0, true)
	mk.call(Geo.box(8.4, 0.3, 6.6), dark, 0.0, 15.2, 6.6, group, 0.52, 0.0, 0.0, true)
	mk.call(Geo.box(11.6, 3.4, 8.0), glass, 0.0, 12.2, 1.5, group, 0.0, 0.0, 0.0, true)
	mk.call(Geo.box(11.7, 0.3, 8.1), dark, 0.0, 13.9, 1.5, group, 0.0, 0.0, 0.0, true)
	mk.call(Geo.box(11.7, 0.3, 8.1), dark, 0.0, 10.5, 1.5, group, 0.0, 0.0, 0.0, true)
	var right_door = Grp.new()
	group.add(right_door)
	mk.call(Geo.box(0.5, 7.1, 7.8), body, 5.85, 10.9, 1.4, right_door)
	mk.call(Geo.box(0.56, 3.0, 6.2), glass, 5.88, 12.5, 1.4, right_door, 0.0, 0.0, 0.0, true)
	mk.call(Geo.box(11.4, 1.6, 13.0), stripe, 0.0, 8.2, 1.5, group, 0.0, 0.0, 0.0, true)
	mk.call(Geo.box(11.5, 0.2, 13.1), tech, 0.0, 9.0, 1.5, group, 0.0, 0.0, 0.0, true)
	mk.call(Geo.box(6.6, 3.6, 9.0), steel, 0.0, 15.8, -2.5, group)
	mk.call(Geo.box(6.8, 1.2, 9.2), dark, 0.0, 14.2, -2.5, group, 0.0, 0.0, 0.0, true)
	mk.call(Geo.box(6.7, 0.3, 9.1), tech, 0.0, 15.0, -2.5, group, 0.0, 0.0, 0.0, true)
	mk.call(Geo.cylinder(1.2, 1.5, 5.0, 8.0), dark, 0.0, 16.2, -8.0, group, 1.15, 0.0, 0.0, true)
	mk.call(Geo.cylinder(0.8, 0.8, 5.2, 8.0), tech, 0.0, 16.2, -8.0, group, 1.15, 0.0, 0.0, true)
	var boom_geo = Geo.cylinder(1.3, 2.5, 26.0, 10.0)
	boom_geo.rotate_x(PI / 2.0)
	mk.call(boom_geo, body_dk, 0.0, 13.0, -18.5, group)
	mk.call(Geo.box(0.3, 0.3, 20.0), tech, 0.8, 13.0, -16.0, group, 0.0, 0.0, 0.0, true)
	mk.call(Geo.box(0.3, 0.3, 20.0), tech, -0.8, 13.0, -16.0, group, 0.0, 0.0, 0.0, true)
	mk.call(Geo.box(1.2, 9.5, 4.6), body, 0.0, 16.5, -32.5, group, -0.14)
	mk.call(Geo.box(1.3, 0.3, 4.7), tech, 0.0, 14.5, -32.5, group, -0.14, 0.0, 0.0, true)
	mk.call(Geo.box(1.4, 2.0, 5.0), stripe, 0.0, 20.6, -33.1, group, -0.14, 0.0, 0.0, true)
	mk.call(Geo.box(10.5, 0.8, 3.4), body, 0.0, 14.0, -27.0, group, 0.0, 0.0, 0.0, true)
	mk.call(Geo.box(10.6, 0.2, 3.5), tech, 0.0, 14.3, -27.0, group, 0.0, 0.0, 0.0, true)
	var beacon = mk.call(Geo.box(0.9, 0.9, 0.9), beacon_m, 0.0, 21.8, -32.6, group, 0.0, 0.0, 0.0, true)
	var tail_rotor = Grp.new()
	tail_rotor.position = Vector3(-1.6, 16.5, -32.8)
	group.add(tail_rotor)
	var tail_hub_geo = Geo.cylinder(0.8, 0.8, 1.6, 8.0)
	tail_hub_geo.rotate_z(PI / 2.0)
	mk.call(tail_hub_geo, dark, 0.0, 0.0, 0.0, tail_rotor, 0.0, 0.0, 0.0, true)
	mk.call(Geo.box(0.5, 9.5, 1.1), blade, -0.6, 0.0, 0.0, tail_rotor, 0.0, 0.0, 0.0, true)
	mk.call(Geo.box(0.3, 9.6, 0.2), tech, -0.7, 0.0, 0.0, tail_rotor, 0.0, 0.0, 0.0, true)
	mk.call(Geo.cylinder(0.8, 1.0, 4.2, 8.0), dark, 0.0, 19.2, 0.0, group, 0.0, 0.0, 0.0, true)
	mk.call(Geo.cylinder(1.2, 1.2, 0.5, 10.0), tech, 0.0, 21.0, 0.0, group, 0.0, 0.0, 0.0, true)
	var rotor = Grp.new()
	rotor.position = Vector3(0.0, 22.4, 0.0)
	group.add(rotor)
	mk.call(Geo.cylinder(1.7, 1.7, 1.5, 10.0), dark, 0.0, 0.0, 0.0, rotor, 0.0, 0.0, 0.0, true)
	mk.call(Geo.torus(2.0, 0.15, 8.0, 24.0), tech, 0.0, 0.0, 0.0, rotor, PI / 2.0, 0.0, 0.0, true)
	var blade_geo = Geo.box(1.9, 0.32, 36.0)
	for i in 3:
		var b = Msh.new(blade_geo, blade)
		b.position = Vector3(0.0, 0.35, 0.0)
		b.rotation.y = i * PI * 2.0 / 3.0
		b.rotation.x = 0.02
		b.cast_shadow = true
		b.translate_z(17.5)
		rotor.add(b)
		var tip_light = Msh.new(Geo.box(0.4, 0.34, 3.0), tech)
		tip_light.position = b.position
		tip_light.rotation = b.rotation
		tip_light.translate_z(16.0)
		rotor.add(tip_light)
	for side in [-1.0, 1.0]:
		mk.call(Geo.box(1.2, 5.8, 1.5), steel, side * 5.2, 4.6, 6.5, group, 0.0, 0.0, side * 0.28, true)
		mk.call(Geo.box(1.2, 5.8, 1.5), steel, side * 5.2, 4.6, -4.5, group, 0.0, 0.0, side * 0.28, true)
		mk.call(Geo.box(1.8, 1.0, 30.0), steel, side * 5.6, 1.3, 1.0, group, 0.0, 0.0, 0.0, true)
		mk.call(Geo.box(1.9, 0.3, 30.0), tech, side * 5.6, 0.8, 1.0, group, 0.0, 0.0, 0.0, true)
		mk.call(Geo.box(0.4, 1.2, 2.0), dark, side * 5.6, 1.3, 10.0, group, 0.0, 0.0, 0.0, true)
		mk.call(Geo.box(0.4, 1.2, 2.0), dark, side * 5.6, 1.3, -8.0, group, 0.0, 0.0, 0.0, true)
	Tex.ground_on()
	return {
		group = group, rotor = rotor, tailRotor = tail_rotor, rightDoor = right_door, beacon = beacon,
		beaconM = beacon_m, glassMat = glass, paintMats = paint_mats,
	}


static func spawn_helicopter(x, z, yaw = 0.0):
	var parts = build_helicopter_mesh()
	parts.group.position = Vector3(x, 0.0, z)
	parts.group.rotation.y = yaw
	Rig.scene.add(parts.get("group"))
	return {parts = parts, wrecked = false, doorOpen = 0.0, washT = 0.3, burnT = 0.0}


static func set_helicopter_door(heli, k):
	if not heli or not Kit.truthy(heli.get("parts")) or not heli.get("parts").get("rightDoor"):
		return
	var open = maxf(0.0, minf(1.0, k))
	heli.doorOpen = open
	heli.parts.rightDoor.position.z = -8.6 * open


static func update_helicopter(heli, dt):
	if not heli or not Kit.truthy(heli.get("parts")):
		return
	var p = heli.get("parts")
	if not heli.get("wrecked"):
		p.rotor.rotation.y += dt * ROTOR_SPEED
		p.tailRotor.rotation.x += dt * TAIL_SPEED
		heli.washT -= dt
		if heli.get("washT", NAN) <= 0.0:
			heli.washT = WASH_GAP
			var a = Kit.rnd() * 6.283
			var r = 18.0 + Kit.rnd() * 14.0
			Fx.spawn_ground_puff(p.get("group").position.x + sin(a) * r, p.get("group").position.z + cos(a) * r, 0x8a8378, 3.0 + Kit.rnd() * 3.0, 2.0)
		return
	heli.burnT -= dt
	if heli.get("burnT", NAN) <= 0.0:
		heli.burnT = BURN_GAP
		var px = p.get("group").position.x + Mth.rand(-8.0, 8.0)
		var pz = p.get("group").position.z + Mth.rand(-8.0, 8.0)
		Fx.spawn_ground_puff(px, pz, 0x2a2622, 5.0 + Kit.rnd() * 4.0, 9.0 + Kit.rnd() * 8.0)
		if Kit.rnd() < 0.3:
			Fx.spawn_ground_puff(px, pz, 0x8a5a14, 2.5, 7.0)
	heli.fireT = Kit.or_(heli.get("fireT"), 0.0) + dt
	if heli.get("flames") != null:
		for f in heli.get("flames"):
			var w = heli.get("fireT") * f.get("freq") + f.get("phase")
			var flick = 0.7 + 0.3 * sin(w) + 0.12 * sin(w * 3.3)
			f.spr.scale = Vector3(f.get("sx") * flick, f.get("sy") * (0.75 + 0.45 * flick), 1.0)
			f.spr.material.opacity = 0.55 + 0.35 * (0.5 + 0.5 * sin(w * 1.7))
			f.spr.position = Vector3(f.get("ox") + sin(w * 2.1) * 0.6, f.get("oy") + f.get("sy") * (flick - 1.0) * 0.5, f.get("oz"))


static func blast_helicopter(heli):
	if not heli or heli.get("wrecked") or not Kit.truthy(heli.get("parts")):
		return
	heli.wrecked = true
	var p = heli.get("parts")
	var x = p.get("group").position.x
	var z = p.get("group").position.z
	p.rotor.visible = false
	p.tailRotor.visible = false
	Gore.spawn_gibs(x, 22.0, z, 12.0, 0.0, 0.0, 2.6, Palette.PAL.ink, 0.4, HELI_FLUID)
	Gore.spawn_gibs(x, 14.0, z, 10.0, 0.0, 0.0, 2.0, Palette.PAL.white, 0.4, HELI_FLUID)
	Fx.explode_at(Vector3(x, 12.0, z), 22.0, 1.0)
	Gore.spawn_blood_decal(x, z, 9.0, HELI_FLUID)
	for m in p.get("paintMats"):
		if Kit.g(m, "color") != null:
			m.color = Kit.hex(0x2a241c)
	if heli.get("parts").get("glassMat") and Kit.g(heli.get("parts").get("glassMat"), "color") != null:
		heli.parts.glassMat.color = Kit.hex(0x191512)
	if heli.get("beaconM"):
		heli.beaconM.emissiveIntensity = 0.0
		heli.beaconM.color = Kit.hex(0x2a241c)
	p.group.rotation.z = 0.14
	p.group.rotation.x = 0.05
	p.group.position.y = -1.2
	heli.flames = []
	var spots = [[0.0, 11.0, 0.0], [2.5, 9.0, 3.0], [-3.0, 10.0, -2.5], [1.5, 8.0, 6.0], [-1.5, 11.0, -5.0]]
	for _e1 in spots:
		var ox = _e1[0]
		var oy = _e1[1]
		var oz = _e1[2]
		var spr = build_heli_flame_sprite()
		var sx = 4.0 + Kit.rnd() * 2.5
		var sy = 6.5 + Kit.rnd() * 3.5
		spr.scale = Vector3(sx, sy, 1.0)
		spr.position = Vector3(ox, oy, oz)
		p.get("group").add(spr)
		heli.get("flames").append({
			spr = spr, ox = ox, oy = oy, oz = oz, sx = sx, sy = sy, phase = Kit.rnd() * 6.283,
			freq = 6.0 + Kit.rnd() * 4.0,
		})
	Sfx.play_sfx(Sfx.sfx_explode)


static func dispose_helicopter(heli):
	if not heli or not Kit.truthy(heli.get("parts")):
		return
	var _fn1 = func(o):
		if (o.get("isMesh") or o.get("isSprite")) and Kit.g(o, "material") != null and o.get("material").get("dispose"):
			o.get("material").dispose()
	heli.get("parts").get("group").traverse(_fn1)
	Rig.scene.remove(heli.get("parts").get("group"))
	heli.parts = null
	heli.flames = null
