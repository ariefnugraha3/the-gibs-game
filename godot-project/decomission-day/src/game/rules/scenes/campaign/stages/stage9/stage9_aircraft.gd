extends RefCounted

# port dari src/scenes/campaign/stages/stage9/aircraft.js

const Batch = preload("res://src/game/engine/batch.gd")
const Geo = preload("res://src/game/engine/geo.gd")
const Grp = preload("res://src/game/engine/grp.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Msh = preload("res://src/game/engine/msh.gd")
const Mtl = preload("res://src/game/engine/mtl.gd")
const Palette = preload("res://src/game/engine/palette_.gd")
const Tex = preload("res://src/game/engine/tex.gd")
const Turbofan = preload("res://src/game/rules/scenes/campaign/utility/turbofan.gd")

const ORIGINAL_TRANSPORT_SCALE := 3.4
const SCALE_REDUCTION := 0.25
const TRANSPORT_SCALE := ORIGINAL_TRANSPORT_SCALE * (1.0 - SCALE_REDUCTION)
const AIRCRAFT_LENGTH := 56.0
const AIRCRAFT_SPAN := 54.0
const TAKEOFF_RUN := 560.0
const TAKEOFF_CLIMB := 145.0
const SPEED_POWER := 1.7
const ROTATE_SEC_FRACTION := 0.09
const ROTATE_PITCH := 0.21
const CLIMB_PITCH := 0.13
const GEAR_UP_AT := 0.34
const MAIN_GEAR_ARM := 7.5 * TRANSPORT_SCALE
const TRANSPORT_HULL := {
	halfLength = AIRCRAFT_LENGTH * TRANSPORT_SCALE * 0.5, halfWidth = 4.35 * TRANSPORT_SCALE,
	top = 16.0 * TRANSPORT_SCALE,
}
const COWL_RADIUS := 2.15
const ENGINE_LENGTH := 6.2
const FAN_BLADES := 12.0


static func mesh(geometry, material, parent, x = 0.0, y = 0.0, z = 0.0):
	if x == null:
		x = 0.0
	if y == null:
		y = 0.0
	if z == null:
		z = 0.0
	var part = Msh.new(geometry, material)
	part.position = Vector3(x, y, z)
	part.cast_shadow = true
	part.receive_shadow = true
	parent.add(part)
	return part


static func box(parent, material, sx, sy, sz, x, y, z):
	return mesh(Geo.box(sx, sy, sz), material, parent, x, y, z)


static func cylinder(parent, material, radius, length, x, y, z, axis = "x", radial = 14.0):
	var part = mesh(Geo.cylinder(radius, radius, length, radial), material, parent, x, y, z)
	if axis == "x":
		part.rotation.z = PI * 0.5
	if axis == "z":
		part.rotation.x = PI * 0.5
	return part


static func build_engine(materials, z):
	var engine = Grp.new()
	engine.position = Vector3(1.8, 10.8, z)
	var axis = Grp.new()
	axis.rotation.y = PI * 0.5
	engine.add(axis)
	var nacelle = Turbofan.build_turbofan(axis, {
		cowl = materials.get("engine"), lip = materials.get("metal"), duct = materials.get("dark"),
		hub = materials.get("dark"), fan = materials.get("metal"), nozzle = materials.get("dark"),
	}, {cowlRadius = COWL_RADIUS, length = ENGINE_LENGTH, blades = FAN_BLADES, radial = 18.0})
	var stripe = cylinder(engine, materials.get("warning"), COWL_RADIUS + 0.03, 0.24, 0.65, 0.0, 0.0, "x", 18.0)
	var exhaust = cylinder(engine, materials.get("exhaust"), 1.18, 1.15, -3.55, 0.0, 0.0, "x", 16.0)
	return {group = engine, fan = nacelle.get("fan"), exhaust = exhaust, stripe = stripe, lateral = z, nacelle = nacelle}


static func build_landing_gear(parent, materials, x, z, paired = true):
	var strut = cylinder(parent, materials.get("metal"), 0.22, 3.2, x, 3.3, z, "y", 10.0)
	strut.rotation.z = 0.08
	var wheels = []
	var offsets = [-0.62, 0.62] if paired else [0.0]
	for dz in offsets:
		var wheel = cylinder(parent, materials.get("tire"), 0.76, 0.48, x, 1.85, z + dz, "z", 12.0)
		wheels.append(wheel)
	return {strut = strut, wheels = wheels}


static func build_swept_wing(parent, materials, side):
	var wing = Grp.new()
	wing.position = Vector3(0.0, 11.75, side * 4.2)
	parent.add(wing)
	var inner = box(wing, materials.get("body"), 14.5, 1.05, 17.5, -0.4, 0.0, side * 5.0)
	inner.rotation.y = side * 0.25
	var outer = box(wing, materials.get("lower"), 9.5, 0.68, 12.0, -3.8, -0.2, side * 14.2)
	outer.rotation.y = side * 0.46
	var leading = box(wing, materials.get("metal"), 10.8, 0.24, 1.05, 3.3, 0.4, side * 13.0)
	leading.rotation.y = side * 0.36
	var tip = box(wing, materials.get("warning"), 4.8, 0.34, 1.35, -5.7, -0.08, side * 21.0)
	tip.rotation.y = side * 0.52
	return wing


static func build_wing_machine_gun(parent, materials, side, station, x, z):
	var gun = Grp.new()
	gun.name = "wing-machine-gun-%s-%s" % ["left" if side < 0.0 else "right", Kit.s(station)]
	gun.position = Vector3(x, 9.95, z)
	parent.add(gun)
	var cradle = box(gun, materials.get("dark"), 4.6, 1.15, 1.65, 0.0, 0.0, 0.0)
	cradle.rotation.z = -0.04
	box(gun, materials.get("metal"), 1.5, 0.32, 1.82, 0.9, 0.42, 0.0)
	cylinder(gun, materials.get("gun"), 0.2, 5.4, 4.65, -0.03, 0.0, "x", 10.0)
	var muzzle = Grp.new()
	muzzle.name = "muzzle"
	muzzle.position = Vector3(7.38, -0.03, 0.0)
	gun.add(muzzle)
	cylinder(muzzle, materials.get("metal"), 0.3, 0.34, 0.0, 0.0, 0.0, "x", 10.0)
	return {group = gun, muzzle = muzzle, side = side, station = station, type = "machine-gun"}


static func build_nose_cannon(parent, materials, side):
	var cannon = Grp.new()
	cannon.name = "nose-cannon-%s" % ["left" if side < 0.0 else "right"]
	cannon.position = Vector3(17.4, 7.25, side * 2.45)
	parent.add(cannon)
	box(cannon, materials.get("lower"), 4.7, 1.45, 1.72, 0.0, 0.0, 0.0)
	box(cannon, materials.get("metal"), 1.35, 1.68, 1.94, 1.05, 0.0, 0.0)
	cylinder(cannon, materials.get("gun"), 0.34, 7.2, 5.55, 0.0, 0.0, "x", 12.0)
	cylinder(cannon, materials.get("dark"), 0.48, 1.45, 3.05, 0.0, 0.0, "x", 12.0)
	var muzzle = Grp.new()
	muzzle.name = "muzzle"
	muzzle.position = Vector3(9.2, 0.0, 0.0)
	cannon.add(muzzle)
	cylinder(muzzle, materials.get("metal"), 0.5, 0.48, 0.0, 0.0, 0.0, "x", 12.0)
	return {group = cannon, muzzle = muzzle, side = side, type = "cannon"}


static func build_armed_heavy_aircraft():
	Tex.ground_off()
	var materials = {
		body = Mtl.standard({color = Palette.PAL.concrete, roughness = 0.72, metalness = 0.2}),
		lower = Mtl.standard({color = Palette.PAL.gunmetal, roughness = 0.78, metalness = 0.25}),
		dark = Mtl.standard({color = Palette.PAL.ink, roughness = 0.55, metalness = 0.55}),
		gun = Mtl.standard({color = Palette.PAL.ink, roughness = 0.32, metalness = 0.78}),
		metal = Mtl.standard({color = Palette.PAL.steel, roughness = 0.38, metalness = 0.7}),
		engine = Mtl.standard({color = Palette.PAL.gunmetal, roughness = 0.52, metalness = 0.52}),
		glass = Mtl.standard({
			color = Palette.PAL.screenBg, roughness = 0.2, metalness = 0.25, emissive = Palette.PAL.techDim,
			emissiveIntensity = 0.45,
		}),
		warning = Mtl.standard({color = Palette.PAL.amber, roughness = 0.5, metalness = 0.2}),
		red = Mtl.standard({color = Palette.PAL.hazard, roughness = 0.58, metalness = 0.15}),
		tire = Mtl.standard({color = Palette.PAL.rubber, roughness = 0.94}),
		exhaust = Mtl.standard({
			color = Palette.PAL.amber, roughness = 0.2, transparent = true, opacity = 0.05,
			emissive = Palette.PAL.amberDim, emissiveIntensity = 0.1,
		}),
	}
	var group = Grp.new()
	group.name = "stage9-armed-heavy-aircraft"
	var rig = Grp.new()
	rig.scale = Vector3.ONE * TRANSPORT_SCALE
	group.add(rig)
	var fuselage = Grp.new()
	cylinder(fuselage, materials.get("body"), 4.35, 31.0, -1.2, 8.7, 0.0, "x", 8.0)
	cylinder(fuselage, materials.get("lower"), 3.85, 29.0, -2.8, 7.25, 0.0, "x", 8.0)
	box(fuselage, materials.get("lower"), 25.0, 2.2, 7.4, -1.5, 5.55, 0.0)
	var shoulder = box(fuselage, materials.get("body"), 19.0, 2.6, 9.6, 5.7, 9.3, 0.0)
	shoulder.rotation.z = -0.05
	var nose = mesh(Geo.cone(4.45, 10.5, 8.0), materials.get("body"), fuselage, 20.2, 8.35, 0.0)
	nose.rotation.z = -PI * 0.5
	var chin = mesh(Geo.cone(3.2, 8.2, 6.0), materials.get("lower"), fuselage, 18.25, 6.45, 0.0)
	chin.rotation.z = -PI * 0.5
	var tail_cone = mesh(Geo.cone(4.1, 13.5, 8.0), materials.get("lower"), fuselage, -21.7, 8.2, 0.0)
	tail_cone.rotation.z = PI * 0.5
	box(fuselage, materials.get("dark"), 18.0, 1.05, 2.8, -5.8, 12.1, 0.0)
	var canopy = mesh(Geo.sphere(3.2, 12.0, 8.0), materials.get("glass"), fuselage, 13.4, 11.0, 0.0)
	canopy.scale = Vector3(1.65, 0.56, 1.1)
	for z in [-2.5, -0.85, 0.85, 2.5]:
		var frame = box(fuselage, materials.get("metal"), 0.2, 1.25, 0.16, 14.25, 11.25, z)
		frame.rotation.z = -0.22
	box(fuselage, materials.get("red"), 13.5, 0.3, 0.18, 1.8, 8.45, -4.38)
	box(fuselage, materials.get("red"), 13.5, 0.3, 0.18, 1.8, 8.45, 4.38)
	for z in [-4.4, 4.4]:
		var x = -10.0
		while x <= 8.0:
			box(fuselage, materials.get("dark"), 0.65, 0.55, 0.16, x, 10.1, z)
			x += 3.0
	var x = -15.0
	while x <= -9.0:
		box(fuselage, materials.get("metal"), 0.16, 5.3, 0.18, x, 8.0, -4.1)
		box(fuselage, materials.get("metal"), 0.16, 5.3, 0.18, x, 8.0, 4.1)
		x += 1.5
	fuselage = Batch.merge_object_in_place(fuselage)
	fuselage.name = "welded-armored-fuselage-shell"
	rig.add(fuselage)
	build_swept_wing(rig, materials, -1.0)
	build_swept_wing(rig, materials, 1.0)
	box(rig, materials.get("body"), 17.0, 1.4, 11.5, -0.2, 12.0, 0.0)
	box(rig, materials.get("dark"), 9.5, 0.36, 43.0, -6.2, 11.25, 0.0)
	var left_flap = box(rig, materials.get("dark"), 6.2, 0.34, 8.5, -7.0, 11.1, -11.5)
	var right_flap = box(rig, materials.get("dark"), 6.2, 0.34, 8.5, -7.0, 11.1, 11.5)
	left_flap.rotation.y = -0.24
	right_flap.rotation.y = 0.24
	var left_aileron = box(rig, materials.get("warning"), 4.8, 0.28, 4.2, -8.2, 10.95, -22.2)
	var right_aileron = box(rig, materials.get("warning"), 4.8, 0.28, 4.2, -8.2, 10.95, 22.2)
	left_aileron.rotation.y = -0.46
	right_aileron.rotation.y = 0.46
	var tail_left = box(rig, materials.get("body"), 8.5, 0.72, 10.5, -17.1, 13.0, -5.5)
	var tail_right = box(rig, materials.get("body"), 8.5, 0.72, 10.5, -17.1, 13.0, 5.5)
	tail_left.rotation.y = -0.38
	tail_right.rotation.y = 0.38
	var left_fin = box(rig, materials.get("body"), 7.6, 8.8, 0.85, -17.2, 17.0, -3.35)
	var right_fin = box(rig, materials.get("body"), 7.6, 8.8, 0.85, -17.2, 17.0, 3.35)
	left_fin.rotation = Vector3(0.12, 0.0, -0.31)
	right_fin.rotation = Vector3(-0.12, 0.0, -0.31)
	var left_rudder = box(rig, materials.get("red"), 2.8, 6.4, 0.28, -20.65, 17.9, -3.8)
	var right_rudder = box(rig, materials.get("red"), 2.8, 6.4, 0.28, -20.65, 17.9, 3.8)
	left_rudder.rotation.z = -0.31
	right_rudder.rotation.z = -0.31
	var _fn1 = func(z):
		var engine = build_engine(materials, z)
		rig.add(engine.get("group"))
		var pylon = box(rig, materials.get("body"), 4.4, 1.25, 1.35, 0.2, 12.2, z)
		pylon.rotation.y = -0.12 if z < 0.0 else 0.12
		return engine
	var engines = [-17.0, -9.0, 9.0, 17.0].map(_fn1)
	var wing_machine_guns = [
		build_wing_machine_gun(rig, materials, -1.0, 1.0, 5.4, -13.1),
		build_wing_machine_gun(rig, materials, -1.0, 2.0, 1.8, -21.2),
		build_wing_machine_gun(rig, materials, 1.0, 1.0, 5.4, 13.1),
		build_wing_machine_gun(rig, materials, 1.0, 2.0, 1.8, 21.2),
	]
	var nose_cannons = [build_nose_cannon(rig, materials, -1.0), build_nose_cannon(rig, materials, 1.0)]
	var gear = [
		build_landing_gear(rig, materials, 13.0, 0.0, false),
		build_landing_gear(rig, materials, -7.5, -3.0, true),
		build_landing_gear(rig, materials, -7.5, 3.0, true),
	]
	var ramp_pivot = Grp.new()
	ramp_pivot.position = Vector3(-16.7, 6.15, 0.0)
	rig.add(ramp_pivot)
	var ramp = box(ramp_pivot, materials.get("lower"), 8.7, 0.75, 7.6, -3.6, -2.2, 0.0)
	ramp.rotation.z = -0.54
	for z in [-2.8, -0.95, 0.95, 2.8]:
		var rail = box(ramp_pivot, materials.get("warning"), 7.6, 0.16, 0.16, -3.7, -1.72, z)
		rail.rotation.z = -0.54
	var cargo_bay = box(rig, materials.get("dark"), 3.2, 3.2, 2.8, -12.2, 7.1, -4.2)
	group.user_data.transport = {
		engines = engines, gear = gear, rampPivot = ramp_pivot, ramp = ramp, cargoBay = cargo_bay,
		controlSurfaces = [left_flap, right_flap, left_aileron, right_aileron, left_rudder, right_rudder],
		weapons = {wingMachineGuns = wing_machine_guns, noseCannons = nose_cannons, firingEnabled = false},
		staticHullWelded = true,
		engine = {
			type = "ducted-turbofan", cowlRadius = engines[0].get("nacelle").get("cowlRadius"),
			fanRadius = engines[0].get("nacelle").get("fanRadius"),
			ducted = engines[0].get("nacelle").get("fanRadius", NAN) < engines[0].get("nacelle").get("cowlRadius", NAN),
			blades = engines[0].get("nacelle").get("blades"),
		},
		partCensus = {
			armoredFuselage = 1.0, pointedNose = 1.0, panoramicCanopy = 1.0, crankedWingHalves = 2.0,
			twinTailFins = 2.0, engineNacelles = 4.0, engineFans = 4.0,
			wingMachineGuns = wing_machine_guns.size(), noseCannons = nose_cannons.size(),
			weaponMuzzles = wing_machine_guns.size() + nose_cannons.size(), landingGearAssemblies = 3.0,
			cargoRamp = 1.0, cargoInterior = 1.0, controlSurfaces = 6.0,
		},
		basePosition = Vector3(), yaw = 0.0, headingX = 1.0, headingZ = 0.0, groundRun = TAKEOFF_RUN,
		climbRun = TAKEOFF_RUN * 0.6, climbHeight = TAKEOFF_CLIMB, wheelSpin = 0.0, fanAngle = 0.0,
		fuel = 0.0, takeoff = 0.0,
	}
	Tex.ground_on()
	return group


static func reset_transport(transport, x, z, yaw = 0.0, profile = null):
	if yaw == null:
		yaw = 0.0
	var data = transport.user_data.get("transport")
	transport.visible = true
	transport.position = Vector3(x, 0.0, z)
	transport.rotation = Vector3(0.0, yaw, 0.0)
	data.basePosition = Vector3(x, 0.0, z)
	data.yaw = yaw
	data.headingX = cos(yaw)
	data.headingZ = -sin(yaw)
	data.groundRun = profile.get("groundRun") if Kit.g(profile, "groundRun") > 0.0 else TAKEOFF_RUN
	data.climbRun = profile.get("climbRun") if Kit.g(profile, "climbRun") > 0.0 else TAKEOFF_RUN * 0.6
	data.climbHeight = profile.get("climbHeight") if Kit.g(profile, "climbHeight") > 0.0 else TAKEOFF_CLIMB
	data.wheelSpin = 0.0
	data.fanAngle = 0.0
	data.fuel = 0.0
	data.takeoff = 0.0
	data.rampPivot.rotation.z = 0.0
	for engine in data.get("engines"):
		engine.fan.rotation.z = 0.0
		engine.exhaust.material.opacity = 0.05
		engine.exhaust.material.emissiveIntensity = 0.1
	for item in data.get("gear"):
		item.strut.visible = true
		for wheel in item.get("wheels"):
			wheel.visible = true
			wheel.rotation.y = 0.0


static func rotate_fraction(data):
	var total = data.get("groundRun") + data.get("climbRun")
	return pow(float(data.get("groundRun")) / total, 1.0 / SPEED_POWER) if total > 0.0 else 0.7


static func update_transport(transport, dt, fuel_progress, takeoff_progress = 0.0):
	if takeoff_progress == null:
		takeoff_progress = 0.0
	var data = transport.user_data.get("transport")
	var fuel = maxf(0.0, minf(1.0, fuel_progress))
	var takeoff = maxf(0.0, minf(1.0, takeoff_progress))
	data.fuel = fuel
	data.takeoff = takeoff
	data.fanAngle += dt * (2.0 + fuel * 36.0)
	for engine in data.get("engines"):
		engine.fan.rotation.z = data.get("fanAngle")
		engine.exhaust.material.opacity = 0.05 + fuel * 0.5
		engine.exhaust.material.emissiveIntensity = 0.1 + fuel * (Palette.EMISSIVE_MAX - 0.1)
	data.rampPivot.rotation.z = -fuel * 0.52
	var flap_angle = takeoff * 0.22
	data.controlSurfaces[0].rotation.z = flap_angle
	data.controlSurfaces[1].rotation.z = flap_angle
	data.controlSurfaces[2].rotation.z = -flap_angle * 0.65
	data.controlSurfaces[3].rotation.z = -flap_angle * 0.65
	data.controlSurfaces[4].rotation.y = sin(takeoff * PI) * 0.05
	data.controlSurfaces[5].rotation.y = -sin(takeoff * PI) * 0.05
	var total = data.get("groundRun") + data.get("climbRun")
	var travelled = total * pow(takeoff, SPEED_POWER)
	transport.position.x = data.get("basePosition").x + data.get("headingX") * travelled
	transport.position.z = data.get("basePosition").z + data.get("headingZ") * travelled
	var p_rot = rotate_fraction(data)
	var rotate_t = maxf(0.0, minf(1.0, (takeoff - p_rot) / maxf(0.000001, ROTATE_SEC_FRACTION)))
	var air_t = maxf(0.0, minf(1.0, (takeoff - p_rot) / maxf(0.000001, 1.0 - p_rot)))
	var pitch = 0.0 if rotate_t <= 0.0 else ROTATE_PITCH * sin(rotate_t * PI * 0.5) - (ROTATE_PITCH - CLIMB_PITCH) * maxf(0.0, air_t - 0.35) / 0.65
	transport.rotation.z = maxf(0.0, pitch)
	var climb = data.get("climbHeight") * pow(air_t, 1.4)
	transport.position.y = climb + sin(transport.rotation.z) * MAIN_GEAR_ARM
	var ground_speed = total * SPEED_POWER * pow(maxf(takeoff, 0.0001), SPEED_POWER - 1.0)
	if takeoff > 0.0 and air_t <= 0.0:
		data.wheelSpin += dt * ground_speed * 0.06
	var gear_out = air_t < GEAR_UP_AT
	for item in data.get("gear"):
		item.strut.visible = Kit.truthy(gear_out)
		for wheel in item.get("wheels"):
			wheel.visible = Kit.truthy(gear_out)
			wheel.rotation.y = data.get("wheelSpin")


static func transport_debug(transport):
	var data = transport.user_data.get("transport")
	return {
		semantic = "armed-heavy-aircraft", silhouette = "faceted-gunship-cranked-wing-twin-tail",
		engineCount = data.get("engines").size(), hasCargoRamp = not (not data.get("ramp")),
		hasCargoBay = not (not data.get("cargoBay")), landingGearAssemblies = data.get("gear").size(),
		independentControlSurfaces = data.get("controlSurfaces").size(),
		staticHullWelded = data.get("staticHullWelded"), engine = Kit.merge([data.get("engine")]),
		weapons = {
			wingMachineGuns = Kit.len_of(data.get("weapons").get("wingMachineGuns")),
			leftWingMachineGuns = data.get("weapons").get("wingMachineGuns").filter(func(w): return w.get("side", NAN) < 0.0).size(),
			rightWingMachineGuns = data.get("weapons").get("wingMachineGuns").filter(func(w): return w.get("side", NAN) > 0.0).size(),
			noseCannons = Kit.len_of(data.get("weapons").get("noseCannons")),
			muzzleAnchors = Kit.len_of(data.get("weapons").get("wingMachineGuns")) + Kit.len_of(data.get("weapons").get("noseCannons")),
			firingEnabled = data.get("weapons").get("firingEnabled"),
		},
		fanAngle = data.get("fanAngle"), fanSpin = data.get("engines")[0].get("fan").rotation.z,
		heading = {x = data.get("headingX"), z = data.get("headingZ")}, yaw = data.get("yaw"),
		groundRun = data.get("groundRun"), climbRun = data.get("climbRun"),
		climbHeight = data.get("climbHeight"), rotateFraction = rotate_fraction(data),
		pitch = transport.rotation.z, wheelSpin = data.get("wheelSpin"),
		gearDown = data.get("gear")[0].get("strut").visible, scale = TRANSPORT_SCALE,
		scaleReduction = SCALE_REDUCTION, lengthUnits = AIRCRAFT_LENGTH * TRANSPORT_SCALE,
		spanUnits = AIRCRAFT_SPAN * TRANSPORT_SCALE, parts = Kit.merge([data.get("partCensus")]),
		fuel = data.get("fuel"), takeoff = data.get("takeoff"),
	}
