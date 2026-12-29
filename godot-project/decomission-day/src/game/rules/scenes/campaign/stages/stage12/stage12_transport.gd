extends RefCounted

# port dari src/scenes/campaign/stages/stage12/transport.js

const Batch = preload("res://src/game/engine/batch.gd")
const Geo = preload("res://src/game/engine/geo.gd")
const Grp = preload("res://src/game/engine/grp.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Msh = preload("res://src/game/engine/msh.gd")
const Mtl = preload("res://src/game/engine/mtl.gd")
const Palette = preload("res://src/game/engine/palette_.gd")
const Tex = preload("res://src/game/engine/tex.gd")
const Turbofan = preload("res://src/game/rules/scenes/campaign/utility/turbofan.gd")

const S12_TRANSPORT := {
	length = 96.0, span = 104.0, height = 46.0, noseX = -48.0, tailX = 48.0, nacelleZ = 42.0,
	wingY = 27.0, cowlRadius = 9.5, nacelleLength = 30.0, fanArms = 9.0,
}
const TILT_CRUISE := -0.16
const TILT_HOVER := -PI / 2.0
const GEAR_STOW := -1.5
const DOOR_OPEN := 1.15
const RAMP_OPEN := 0.92


static func smooth(k):
	return k * k * (3.0 - 2.0 * k)


static func mat(color, opts = {}):
	return Mtl.lambert(Kit.merge([{color = color}, opts]))


static func glow(color, intensity):
	return Mtl.lambert({color = Palette.PAL.ink, emissive = color, emissiveIntensity = minf(Palette.EMISSIVE_MAX, intensity)})


static func bx(parent, m, sx, sy, sz, x, y, z, rx = 0.0, ry = 0.0, rz = 0.0):
	var o = Msh.new(Geo.box(sx, sy, sz), m)
	o.position = Vector3(x, y, z)
	o.rotation = Vector3(rx, ry, rz)
	o.cast_shadow = true
	o.receive_shadow = true
	parent.add(o)
	o.user_data.half = {x = sx / 2.0, y = sy / 2.0, z = sz / 2.0}
	return o


static func extents(rot, h):
	var s1 = sin(rot.x)
	var c1 = cos(rot.x)
	var s2 = sin(rot.y)
	var c2 = cos(rot.y)
	var s3 = sin(rot.z)
	var c3 = cos(rot.z)
	return {
		y = absf(c1 * s3 + s1 * s2 * c3) * h.x + absf(c1 * c3 - s1 * s2 * s3) * h.y + absf(s1 * c2) * h.z,
		z = absf(s1 * s3 - c1 * s2 * c3) * h.x + absf(s1 * c3 + c1 * s2 * s3) * h.y + absf(c1 * c2) * h.z,
	}


static func dir(rot, v):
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


static func ext3(rot, h):
	var a = extents(rot, h)
	var s2 = sin(rot.y)
	var c2 = cos(rot.y)
	var s3 = sin(rot.z)
	var c3 = cos(rot.z)
	return {x = absf(c2 * c3) * h.x + absf(c2 * s3) * h.y + absf(s2) * h.z, y = a.y, z = a.z}


static func audit_mirror(rig, group):
	var parts = group.get_children().filter(func(o): return (absf(o.position.z) > 0.000001 if Kit.truthy(Kit.g(Kit.g(o, "user_data"), "half")) else null))
	var pairs = 0.0
	var unmatched = 0.0
	var worst = 0.0
	for o in parts:
		if o.position.z < 0.0:
			continue
		var twin = Kit.find(parts, func(t): return t.position.z < 0.0 and absf(t.position.x - o.position.x) < 0.000001 and absf(t.position.y - o.position.y) < 0.000001 and absf(t.position.z + o.position.z) < 0.000001)
		if not twin:
			unmatched += 1.0
			continue
		var a = ext3(o.rotation, o.user_data.get("half"))
		var b = ext3(twin.rotation, twin.user_data.get("half"))
		worst = maxf(maxf(maxf(worst, absf(a.x - b.x)), absf(a.y - b.y)), absf(a.z - b.z))
		pairs += 1.0
	rig.mirror = {pairs = pairs, unmatched = unmatched, worst = worst}


static func measure_low_body(rig, group):
	var low_y = S12_TRANSPORT.get("wingY") - 4.0
	var half = 0.0
	for o in group.get_children():
		var h = Kit.g(Kit.g(o, "user_data"), "half")
		if not h:
			continue
		var e = extents(o.rotation, h)
		if o.position.y - e.y >= low_y:
			continue
		half = maxf(half, absf(o.position.z) + e.z)
	half = maxf(half, S12_TRANSPORT.get("nacelleZ") + S12_TRANSPORT.get("cowlRadius") * 1.08)
	rig.lowHalfZ = half


static func shape(parent, geo, m, x, y, z, rx = 0.0, ry = 0.0, rz = 0.0):
	var o = Msh.new(geo, m)
	o.position = Vector3(x, y, z)
	o.rotation = Vector3(rx, ry, rz)
	o.cast_shadow = true
	o.receive_shadow = true
	parent.add(o)
	return o


static func build_hull(rig, m):
	var g = Grp.new()
	rig.get("group").add(g)
	var t = S12_TRANSPORT
	bx(g, m.get("body"), 78.0, 5.0, 20.0, 2.0, 6.5, 0.0)
	bx(g, m.get("body"), 72.0, 13.0, 19.0, 1.0, 14.0, 0.0)
	bx(g, m.get("deck"), 58.0, 8.0, 15.0, -3.0, 22.5, 0.0)
	for s in [-1.0, 1.0]:
		bx(g, m.get("trim"), 80.0, 3.4, 3.4, 1.0, 10.2, s * 11.2, PI / 4.0)
		bx(g, m.get("body"), 66.0, 3.4, 9.0, 0.0, 19.6, s * 9.4, s * 0.62)
		bx(g, m.get("trim"), 62.0, 0.9, 1.6, 0.0, 12.6, s * 10.6)
	var nose = shape(g, Geo.cone(9.2, 27.0, 6.0), m.get("body"), t.get("noseX") + 13.5, 13.5, 0.0, PI / 6.0, 0.0, PI / 2.0)
	rig.axes.nose = dir(nose.rotation, [0.0, 1.0, 0.0])
	bx(g, m.get("trim"), 19.0, 3.2, 13.0, t.get("noseX") + 13.0, 7.4, 0.0, 0.0, 0.0, 0.13)
	for s in [-1.0, 1.0]:
		bx(g, m.get("trim"), 20.0, 2.2, 2.2, t.get("noseX") + 14.0, 11.4, s * 7.4, PI / 4.0)
	var canopy = bx(g, m.get("glass"), 13.0, 8.0, 13.4, -25.0, 25.2, 0.0, 0.0, 0.0, 0.44)
	rig.axes.canopy = dir(canopy.rotation, [0.0, 1.0, 0.0])
	for s in [-1.0, 1.0]:
		bx(g, m.get("glass"), 15.0, 6.0, 1.4, -20.0, 24.0, s * 7.2, 0.0, 0.0, 0.2)
		bx(g, m.get("trim"), 15.4, 1.1, 1.1, -20.0, 26.8, s * 7.4, 0.0, 0.0, 0.2)
	bx(g, m.get("trim"), 10.0, 1.8, 14.6, -29.5, 28.4, 0.0, 0.0, 0.0, 0.42)
	bx(g, m.get("trim"), 1.6, 8.6, 13.6, -18.6, 25.4, 0.0, 0.0, 0.0, 0.44)
	for s in [-1.0, 1.0]:
		bx(g, m.get("trim"), 26.0, 12.0, 0.7, 6.0, 14.5, s * 9.9)
		bx(g, m.get("deck"), 23.0, 10.0, 1.1, 6.0, 14.5, s * 10.2)
	bx(g, m.get("deck"), 17.0, 1.2, 11.0, 8.0, 26.6, 0.0)
	bx(g, m.get("body"), 32.0, 11.0, 14.0, 33.0, 18.6, 0.0, 0.0, 0.0, 0.11)
	bx(g, m.get("trim"), 7.0, 15.0, 17.0, 46.0, 18.0, 0.0, 0.0, 0.0, 0.11)
	for s in [-1.0, 1.0]:
		var fin = bx(g, m.get("body"), 21.0, 23.0, 3.2, 40.0, 32.0, s * 9.5, s * 0.46, 0.0, -0.16)
		if s > 0.0:
			rig.axes.fin = dir(fin.rotation, [0.0, 1.0, 0.0])
			rig.axes.finZ = fin.position.z
		bx(g, m.get("trim"), 8.0, 3.2, 3.6, 42.0, 42.2, s * 14.5, s * 0.46, 0.0, -0.16)
		bx(g, m.get("body"), 15.0, 8.0, 2.6, 41.0, 6.0, s * 6.5, -s * 0.36)
	bx(g, m.get("body"), 22.0, 5.5, 27.0, 3.0, t.get("wingY"), 0.0)
	for s in [-1.0, 1.0]:
		var panel = bx(g, m.get("body"), 17.0, 4.0, 23.0, 5.0, t.get("wingY") + 0.4, s * 20.0, 0.0, s * 0.3)
		if s > 0.0:
			rig.axes.wingSpan = dir(panel.rotation, [0.0, 0.0, 1.0])
		bx(g, m.get("body"), 13.5, 3.4, 17.0, 9.0, t.get("wingY") + 0.2, s * 35.0, s * 0.14, s * 0.34)
		bx(g, m.get("trim"), 3.0, 5.0, 12.0, 4.0, t.get("wingY") + 4.0, s * 26.0, 0.0, s * 0.3)
		bx(g, m.get("body"), 27.0, 2.6, 8.0, -14.0, 23.4, s * 8.8, 0.0, -s * 0.17)
	bx(g, m.get("deck"), 27.0, 4.4, 8.4, 15.0, 28.4, 0.0)
	for i in 3:
		bx(g, m.get("trim"), 1.4, 6.6, 5.4, 9.0 + i * 6.5, 32.0, 0.0, 0.0, 0.0, -0.12)
	shape(g, Geo.sphere(4.6, 8.0, 6.0), m.get("deck"), 26.0, 30.4, 0.0)
	bx(g, m.get("trim"), 2.2, 7.6, 2.2, -7.0, 30.6, 0.0)
	for s in [-1.0, 1.0]:
		bx(g, m.get("body"), 27.0, 10.0, 8.4, 10.0, 9.5, s * 11.6)
		bx(g, m.get("trim"), 27.0, 1.2, 1.2, 10.0, 14.4, s * 11.6)
	measure_low_body(rig, g)
	audit_mirror(rig, g)
	var welded = Batch.merge_object_in_place(g)
	if not Kit.same(welded, g):
		rig.get("group").remove(g)
		rig.get("group").add(welded)
	rig.hull = welded


static func build_nacelle(rig, m, side):
	var t = S12_TRANSPORT
	var pivot = Grp.new()
	pivot.position = Vector3(6.0, t.get("wingY"), side * t.get("nacelleZ"))
	rig.get("group").add(pivot)
	bx(pivot, m.get("body"), 22.0, 9.6, 11.0, 0.0, 0.0, 0.0)
	bx(pivot, m.get("trim"), 24.0, 1.2, 1.4, 0.0, 5.2, 0.0)
	var housing = Grp.new()
	housing.rotation.y = -PI / 2.0
	pivot.add(housing)
	var jet = Turbofan.build_turbofan(housing, {
		cowl = m.get("body"), lip = m.get("trim"), duct = m.get("dark"), hub = m.get("trim"),
		fan = m.get("steel"), nozzle = m.get("dark"),
	}, {cowlRadius = t.get("cowlRadius"), length = t.get("nacelleLength"), blades = t.get("fanArms"), radial = 12.0})
	var ring = shape(pivot, Geo.cylinder(t.get("cowlRadius") * 0.72, t.get("cowlRadius") * 0.82, 2.4, 12.0), m.get("exhaust"), t.get("nacelleLength") * 0.52, 0.0, 0.0, 0.0, 0.0, PI / 2.0)
	ring.cast_shadow = false
	for s in [-1.0, 1.0]:
		bx(pivot, m.get("trim"), 18.0, 1.1, 1.1, -2.0, s * 6.4, 0.0)
	rig.get("nacelles").append({pivot = pivot, fan = jet.get("fan"), jet = jet, side = side})


static func build_gear(rig, m, x, z, leg_len, wheel_r, twin):
	var leg = Grp.new()
	leg.position = Vector3(x, 8.0, z)
	rig.wheelLow = minf(rig.get("wheelLow"), 8.0 - leg_len - wheel_r)
	rig.get("group").add(leg)
	bx(leg, m.get("trim"), 3.0, leg_len, 3.0, 0.0, -leg_len / 2.0, 0.0)
	bx(leg, m.get("steel"), 2.2, leg_len * 0.42, 2.2, 0.0, -leg_len * 0.74, 0.0)
	bx(leg, m.get("trim"), 2.0, leg_len * 0.5, 6.5, 2.4, -leg_len * 0.3, 0.0, 0.0, 0.0, 0.5)
	var axle_geo = Geo.cylinder(wheel_r, wheel_r, 2.6, 10.0)
	for s in [-1.0, 1.0] if twin else [0.0]:
		shape(leg, axle_geo, m.get("tyre"), 0.0, -leg_len, s * 2.6, PI / 2.0)
	var door = Grp.new()
	door.position = Vector3(x, 5.4, z + (4.0 if z >= 0.0 else -4.0))
	rig.get("group").add(door)
	bx(door, m.get("body"), 14.0, 0.9, 7.0, 0.0, 0.0, 3.2 if z >= 0.0 else -3.2)
	rig.get("gear").append({leg = leg, door = door, doorSign = 1.0 if z >= 0.0 else -1.0})


static func build_ramp(rig, m):
	var pivot = Grp.new()
	pivot.position = Vector3(45.0, 11.5, 0.0)
	rig.get("group").add(pivot)
	bx(pivot, m.get("deck"), 22.0, 2.4, 15.0, 11.0, 0.0, 0.0)
	bx(pivot, m.get("trim"), 22.0, 3.4, 1.6, 11.0, 1.8, 7.4)
	bx(pivot, m.get("trim"), 22.0, 3.4, 1.6, 11.0, 1.8, -7.4)
	bx(pivot, m.get("trim"), 3.0, 1.2, 15.0, 21.6, -0.4, 0.0)
	rig.ramp = pivot


static func build_lights(rig, m):
	var t = S12_TRANSPORT
	for s in [-1.0, 1.0]:
		var l = bx(rig.get("group"), m.get("land"), 3.4, 1.8, 3.4, t.get("noseX") + 12.0, 5.2, s * 5.2)
		l.cast_shadow = false
		rig.get("landing").append(l)
	for _e1 in [[33.6, 15.0], [4.2, 14.0]]:
		var y = _e1[0]
		var x = _e1[1]
		var b = bx(rig.get("group"), m.get("beacon"), 2.4, 2.4, 2.4, x, y, 0.0)
		b.cast_shadow = false
		rig.get("beacons").append(b)
	for _e1 in [[-1.0, m.get("navA")], [1.0, m.get("navB")]]:
		var s = _e1[0]
		var m2 = _e1[1]
		var n = bx(rig.get("group"), m2, 3.0, 1.8, 2.6, 12.0, t.get("wingY") + 1.6, s * 43.5)
		n.cast_shadow = false
	for s in [-1.0, 1.0]:
		var strip = bx(rig.get("group"), m.get("strip"), 44.0, 0.7, 0.7, 4.0, 11.6, s * 12.4)
		strip.cast_shadow = false


static func build_stage12_transport_mesh():
	Tex.ground_off()
	var m = {
		body = mat(Palette.PAL.gunmetal), deck = mat(Palette.PAL.steel), trim = mat(Palette.PAL.ink),
		dark = mat(Palette.PAL.rubber), steel = mat(Palette.PAL.steel), tyre = mat(Palette.PAL.rubber),
		glass = Mtl.lambert({
			color = Palette.PAL.screenBg, emissive = Palette.PAL.techDim,
			emissiveIntensity = Palette.EMISSIVE_MAX * 0.14,
		}),
		exhaust = glow(Palette.PAL.amber, Palette.EMISSIVE_MAX * 0.5),
		land = glow(Palette.PAL.white, Palette.EMISSIVE_MAX * 0.25),
		beacon = glow(Palette.PAL.hazard, Palette.EMISSIVE_MAX * 0.2),
		strip = glow(Palette.PAL.techDim, Palette.EMISSIVE_MAX * 0.3),
		navA = glow(Palette.PAL.hazard, Palette.EMISSIVE_MAX * 0.55),
		navB = glow(Palette.PAL.white, Palette.EMISSIVE_MAX * 0.55),
	}
	var rig = {
		group = Grp.new(), mats = m, nacelles = [], gear = [], landing = [], beacons = [], hull = null,
		ramp = null, tilt = TILT_CRUISE, rampT = 0.0, beaconT = 0.0, fanAngle = 0.0, gearT = 0.0,
		wheelLow = 0.0, restY = 0.0, lowHalfZ = 0.0, axes = {},
		mirror = {pairs = 0.0, unmatched = 0.0, worst = 0.0},
	}
	rig.group.name = "Stage12-Garuda-VTOL-Transport"
	build_hull(rig, m)
	build_nacelle(rig, m, -1.0)
	build_nacelle(rig, m, 1.0)
	build_gear(rig, m, S12_TRANSPORT.get("noseX") + 20.0, 0.0, 12.4, 3.0, false)
	build_gear(rig, m, 13.0, -12.4, 12.0, 3.4, true)
	build_gear(rig, m, 13.0, 12.4, 12.0, 3.4, true)
	build_ramp(rig, m)
	build_lights(rig, m)
	rig.restY = -rig.get("wheelLow")
	reset_stage12_transport_rig(rig)
	Tex.ground_on()
	return rig


static func reset_stage12_transport_rig(rig):
	if not rig:
		return
	rig.tilt = TILT_CRUISE
	rig.rampT = 0.0
	rig.beaconT = 0.0
	rig.fanAngle = 0.0
	rig.gearT = 0.0
	for n in rig.get("nacelles"):
		n.pivot.rotation.z = TILT_CRUISE
		n.fan.rotation.z = 0.0
	for g in rig.get("gear"):
		g.leg.rotation.z = GEAR_STOW
		g.door.rotation.x = 0.0
	if rig.get("ramp"):
		rig.ramp.rotation.z = 0.0
	rig.mats.exhaust.emissiveIntensity = Palette.EMISSIVE_MAX * 0.5
	rig.mats.land.emissiveIntensity = Palette.EMISSIVE_MAX * 0.25
	rig.mats.beacon.emissiveIntensity = Palette.EMISSIVE_MAX * 0.2


static func update_stage12_transport_rig(rig, dt, progress = 0.0, deployed = false):
	if deployed == null:
		deployed = false
	if not rig:
		return
	var snap = not dt > 0.0
	var k = clampf(progress, 0.0, 1.0)
	var tilt_k = smooth(clampf((k - 0.05) / 0.7, 0.0, 1.0))
	rig.tilt = TILT_CRUISE + (TILT_HOVER - TILT_CRUISE) * tilt_k
	for n in rig.get("nacelles"):
		n.pivot.rotation.z = rig.get("tilt")
	rig.gearT = smooth(clampf((k - 0.22) / 0.46, 0.0, 1.0))
	for g in rig.get("gear"):
		g.leg.rotation.z = GEAR_STOW * (1.0 - rig.get("gearT"))
		g.door.rotation.x = g.get("doorSign") * DOOR_OPEN * rig.get("gearT")
	var spin = dt * (9.0 if deployed else 34.0) if dt > 0.0 else 0.0
	rig.fanAngle += spin
	for n in rig.get("nacelles"):
		n.fan.rotation.z = rig.get("fanAngle")
	var ramp_target = 1.0 if deployed else 0.0
	rig.rampT = ramp_target if snap else rig.get("rampT") + (ramp_target - rig.get("rampT")) * minf(1.0, dt * 3.0)
	if rig.get("ramp"):
		rig.ramp.rotation.z = -RAMP_OPEN * rig.get("rampT")
	var thrust = 0.3 if deployed else 0.55 + 0.45 * (1.0 - smooth(k))
	rig.mats.exhaust.emissiveIntensity = Palette.EMISSIVE_MAX * clampf(thrust, 0.0, 1.0)
	rig.mats.land.emissiveIntensity = Palette.EMISSIVE_MAX * clampf(0.4 if deployed else 0.25 + 0.7 * smooth(k), 0.0, 1.0)
	rig.beaconT += maxf(0.0, dt)
	rig.mats.beacon.emissiveIntensity = Palette.EMISSIVE_MAX * clampf(0.18 + 0.72 * (0.5 + 0.5 * sin(rig.get("beaconT") * 7.0)), 0.0, 1.0)
