extends RefCounted

# port dari src/entities/tacticalVehicle.js

const Geo = preload("res://src/game/engine/geo.gd")
const Grp = preload("res://src/game/engine/grp.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Msh = preload("res://src/game/engine/msh.gd")
const Mtl = preload("res://src/game/engine/mtl.gd")
const Palette = preload("res://src/game/engine/palette_.gd")
const Tex = preload("res://src/game/engine/tex.gd")
const VehicleWreck = preload("res://src/game/rules/entities/vehicle_wreck.gd")

const TACTICAL_VEHICLE_DIMENSIONS := {length = 5.2, width = 2.2, height = 2.15}
const AUTHORED_DIMENSIONS := {length = 6.01, width = 2.76, height = 2.84}
const HATCH_LEAF_Z := 0.24
const HATCH_SLIDE := 0.58
const HATCH_LEAF_D := 0.46
const STEER_MAX := 0.52
const STEER_RATE := 9.0

static var MODEL_RATIO = null


static func _boot():
	MODEL_RATIO = {
		x = float(Kit.len_of(TACTICAL_VEHICLE_DIMENSIONS)) / Kit.len_of(AUTHORED_DIMENSIONS),
		y = float(TACTICAL_VEHICLE_DIMENSIONS.get("height")) / AUTHORED_DIMENSIONS.get("height"),
		z = float(TACTICAL_VEHICLE_DIMENSIONS.get("width")) / AUTHORED_DIMENSIONS.get("width"),
	}


static func dashboard_texture():
	var _fn1 = func(g = null, w = null, h = null):
		g.fillStyle = "#11130f"
		g.fillRect.call(0.0, 0.0, w, h)
		g.strokeStyle = "#bd8b42"
		g.lineWidth = 7.0
		g.strokeRect.call(6.0, 6.0, w - 12.0, h - 12.0)
		g.fillStyle = "#f0dfbc"
		g.textAlign = "center"
		g.textBaseline = "middle"
		g.font = "bold 29px \"Gasalt\", sans-serif"
		g.fillText.call("CISUMDAWU", w / 2.0, 54.0)
		g.fillStyle = "#c89445"
		g.font = "22px \"Gasalt\", sans-serif"
		g.fillText.call("KERTAJATI INTERNATIONAL AIRPORT", w / 2.0, 112.0)
	return Tex.make_texture(512.0, 160.0, _fn1)


static func clamp_(v, a, b):
	return a if v < a else b if v > b else v


static func mk(parent, geo, mat, x, y, z, rx = 0.0, ry = 0.0, rz = 0.0):
	var m = Msh.new(geo, mat)
	m.position = Vector3(x, y, z)
	m.rotation = Vector3(rx, ry, rz)
	m.cast_shadow = true
	m.receive_shadow = true
	parent.add(m)
	return m


static func build_tactical_vehicle_mesh(scale_ = 7.0, body_color = null):
	Tex.ground_off()
	var group = Grp.new()
	group.name = "GrdLTV45"
	var m = {
		body = Mtl.lambert({color = Kit.nn(body_color, Palette.PAL.get("gunmetal"))}),
		panel = Mtl.lambert({color = Palette.PAL.panel}), ink = Mtl.lambert({color = Palette.PAL.ink}),
		steel = Mtl.lambert({color = Palette.PAL.steel}), rubber = Mtl.lambert({color = Palette.PAL.rubber}),
		glass = Mtl.lambert({
			color = Palette.PAL.screenBg, transparent = true, opacity = 0.72, emissive = Palette.PAL.techDim,
			emissiveIntensity = 0.12,
		}),
		head = Mtl.lambert({color = Palette.PAL.white, emissive = Palette.PAL.white, emissiveIntensity = 0.0}),
		tail = Mtl.lambert({color = Palette.PAL.hazard, emissive = Palette.PAL.hazard, emissiveIntensity = 0.0}),
		amber = Mtl.lambert({color = Palette.PAL.amberDim, emissive = Palette.PAL.amber, emissiveIntensity = 0.0}),
		dash = Mtl.lambert({
			color = Palette.PAL.screenBg, emissive = Palette.PAL.techDim, emissiveIntensity = 0.0,
			map = dashboard_texture(),
		}),
	}
	mk(group, Geo.box(5.7, 0.75, 2.28), m.get("ink"), 0.0, 0.76, 0.0)
	mk(group, Geo.box(5.2, 0.82, 2.12), m.get("body"), -0.05, 1.27, 0.0)
	mk(group, Geo.box(2.95, 0.76, 1.94), m.get("panel"), -0.5, 1.98, 0.0)
	mk(group, Geo.box(1.1, 0.58, 1.98), m.get("body"), 1.72, 1.75, 0.0, 0.0, 0.0, -0.18)
	mk(group, Geo.box(0.88, 0.06, 1.78), m.get("glass"), 1.08, 2.18, 0.0, 0.0, 0.0, -0.72)
	mk(group, Geo.box(1.65, 0.08, 1.8), m.get("glass"), -0.6, 2.38, 0.0)
	mk(group, Geo.box(2.75, 0.13, 1.88), m.get("body"), -0.48, 2.47, 0.0)
	for z in [-1.12, 1.12]:
		mk(group, Geo.box(5.0, 0.3, 0.15), m.get("panel"), -0.05, 1.12, z)
		for x in [-1.75, 1.65]:
			mk(group, Geo.box(1.18, 0.22, 0.18), m.get("body"), x, 0.83, z)
	var ram = Grp.new()
	ram.position = Vector3(3.03, 0.0, 0.0)
	group.add(ram)
	mk(ram, Geo.box(0.18, 1.05, 2.26), m.get("steel"), 0.0, 0.92, 0.0)
	mk(ram, Geo.box(0.18, 0.18, 2.72), m.get("ink"), 0.16, 1.35, 0.0)
	for z in [-1.18, 1.18]:
		mk(ram, Geo.box(0.35, 0.7, 0.18), m.get("ink"), 0.14, 0.84, z)
	mk(ram, Geo.cylinder(0.25, 0.25, 0.82, 12.0), m.get("steel"), -0.12, 0.72, 0.0, PI / 2.0)
	mk(group, Geo.box(0.64, 0.16, 1.65), m.get("steel"), 2.57, 0.36, 0.0, 0.0, 0.0, -0.18)
	var headlights = [
		mk(group, Geo.box(0.08, 0.22, 0.7), m.get("head"), 2.79, 1.52, -0.67),
		mk(group, Geo.box(0.08, 0.22, 0.7), m.get("head"), 2.79, 1.52, 0.67),
	]
	var taillights = [
		mk(group, Geo.box(0.08, 0.25, 0.54), m.get("tail"), -2.69, 1.47, -0.72),
		mk(group, Geo.box(0.08, 0.25, 0.54), m.get("tail"), -2.69, 1.47, 0.72),
	]
	var sensor = Grp.new()
	sensor.position = Vector3(0.25, 2.58, 0.0)
	group.add(sensor)
	mk(sensor, Geo.cylinder(0.24, 0.3, 0.22, 10.0), m.get("ink"), 0.0, 0.0, 0.0)
	mk(sensor, Geo.box(0.46, 0.16, 0.34), m.get("amber"), 0.08, 0.18, 0.0)
	var mount = Grp.new()
	mount.position = Vector3(-0.62, 2.56, 0.0)
	group.add(mount)
	mk(mount, Geo.cylinder(0.43, 0.52, 0.2, 12.0), m.get("steel"), 0.0, 0.0, 0.0)
	mk(mount, Geo.torus(0.39, 0.07, 6.0, 14.0), m.get("ink"), 0.0, 0.16, 0.0, PI / 2.0)
	var roof_hatch = Grp.new()
	roof_hatch.position = Vector3(-0.62, 2.57, 0.0)
	group.add(roof_hatch)
	var hatch_leaves = [
		mk(roof_hatch, Geo.box(0.78, 0.09, HATCH_LEAF_D), m.get("body"), 0.0, 0.11, -HATCH_LEAF_Z),
		mk(roof_hatch, Geo.box(0.78, 0.09, HATCH_LEAF_D), m.get("body"), 0.0, 0.11, HATCH_LEAF_Z),
	]
	var gunner_mount = Grp.new()
	gunner_mount.position = Vector3(-0.62, 2.72, 0.0)
	group.add(gunner_mount)
	var driver_door = Grp.new()
	driver_door.position = Vector3(-1.48, 1.72, 1.08)
	group.add(driver_door)
	mk(driver_door, Geo.box(1.62, 1.32, 0.12), m.get("body"), 0.81, 0.0, 0.0)
	mk(driver_door, Geo.box(1.18, 0.52, 0.08), m.get("glass"), 0.75, 0.38, 0.08)
	mk(driver_door, Geo.box(0.24, 0.1, 0.12), m.get("steel"), 1.32, -0.04, 0.12)
	var dashboard = mk(group, Geo.box(0.08, 0.58, 1.3), m.get("dash"), 0.58, 1.87, 0.0, 0.0, 0.0, 0.3)
	var wheels = []
	var steer_wheels = []
	var wheel_geo = Geo.cylinder(0.62, 0.62, 0.42, 14.0)
	wheel_geo.rotate_x(PI / 2.0)
	var hub_geo = Geo.cylinder(0.34, 0.34, 0.46, 10.0)
	hub_geo.rotate_x(PI / 2.0)
	var front_axle_x = 1.72
	for x in [-1.82, front_axle_x]:
		for z in [-1.17, 1.17]:
			var tyre = mk(group, wheel_geo, m.get("rubber"), x, 0.62, z)
			var hub = mk(group, hub_geo, m.get("steel"), x, 0.62, z)
			wheels.append(tyre)
			if x == front_axle_x:
				steer_wheels.append_array([tyre, hub])
	var scale_x = scale_ * MODEL_RATIO.x
	var scale_y = scale_ * MODEL_RATIO.y
	var scale_z = scale_ * MODEL_RATIO.z
	group.scale = Vector3(scale_x, scale_y, scale_z)
	var vehicle = {
		group = group, wheels = wheels, steerWheels = steer_wheels, driverDoor = driver_door,
		headlights = headlights, taillights = taillights, dashboard = dashboard, barrierRam = ram,
		sensor = sensor, mount = mount, roofHatch = roof_hatch, hatchLeaves = hatch_leaves,
		gunnerMount = gunner_mount, materials = m, wheelPhase = 0.0, doorOpen = 0.0, hatchOpen = 0.0,
		engineOn = false, steer = 0.0, speed = 0.0, baseY = 0.0, scale = scale_, scaleX = scale_x,
		scaleY = scale_y, scaleZ = scale_z, dimensionsMeters = TACTICAL_VEHICLE_DIMENSIONS,
		dimensionsWorld = {
			length = Kit.len_of(TACTICAL_VEHICLE_DIMENSIONS) * scale_,
			width = TACTICAL_VEHICLE_DIMENSIONS.get("width") * scale_,
			height = TACTICAL_VEHICLE_DIMENSIONS.get("height") * scale_,
		},
		gunnerPoseHeight = 10.2 * MODEL_RATIO.y,
		hatchHalfZ = (HATCH_LEAF_Z + HATCH_SLIDE - HATCH_LEAF_D / 2.0) * scale_z,
	}
	group.user_data.tacticalVehicle = vehicle
	reset_tactical_vehicle_visual(vehicle)
	Tex.ground_on()
	return vehicle


static func wreck_tactical_vehicle(vehicle):
	if not vehicle or vehicle.get("wrecked"):
		return false
	var done = VehicleWreck.shatter_vehicle(vehicle, {
		loose = [
			vehicle.get("driverDoor"), vehicle.get("sensor"), vehicle.get("mount"), vehicle.get("roofHatch"),
			vehicle.get("barrierRam"),
		] + vehicle.get("wheels"),
		skip = [vehicle.get("gunnerMount")],
	})
	vehicle.wrecked = done
	return done


static func reset_tactical_vehicle_visual(vehicle):
	if not vehicle:
		return
	if vehicle.get("wrecked"):
		VehicleWreck.restore_vehicle(vehicle)
		vehicle.wrecked = false
	vehicle.wheelPhase = 0.0
	vehicle.doorOpen = 0.0
	vehicle.hatchOpen = 0.0
	vehicle.engineOn = false
	vehicle.speed = 0.0
	vehicle.steer = 0.0
	for w in Kit.or_(vehicle.get("steerWheels"), []):
		w.rotation.y = 0.0
	vehicle.driverDoor.rotation.y = 0.0
	if vehicle.get("hatchLeaves") != null:
		vehicle.hatchLeaves[0].position.z = -HATCH_LEAF_Z
		vehicle.hatchLeaves[1].position.z = HATCH_LEAF_Z
	for w in vehicle.get("wheels"):
		w.rotation.z = 0.0
	vehicle.materials.head.emissiveIntensity = 0.0
	vehicle.materials.tail.emissiveIntensity = 0.0
	vehicle.materials.amber.emissiveIntensity = 0.0
	vehicle.materials.dash.emissiveIntensity = 0.0
	vehicle.group.position.y = Kit.or_(vehicle.get("baseY"), 0.0)


static func update_tactical_vehicle_visual(vehicle, dt, state = {}):
	if not vehicle:
		return
	if vehicle.get("wrecked"):
		return
	var door_target = maxf(0.0, minf(1.0, Kit.to_num(Kit.nn(state.get("doorOpen"), vehicle.get("doorOpen")))))
	vehicle.doorOpen += (door_target - vehicle.get("doorOpen")) * minf(1.0, dt * 5.5)
	var e = vehicle.get("doorOpen") * vehicle.get("doorOpen") * (3.0 - 2.0 * vehicle.get("doorOpen"))
	vehicle.driverDoor.rotation.y = -1.18 * e
	var hatch_target = maxf(0.0, minf(1.0, Kit.to_num(Kit.nn(state.get("hatchOpen"), vehicle.get("hatchOpen")))))
	vehicle.hatchOpen += (hatch_target - vehicle.get("hatchOpen")) * minf(1.0, dt * 6.5)
	var he = vehicle.get("hatchOpen") * vehicle.get("hatchOpen") * (3.0 - 2.0 * vehicle.get("hatchOpen"))
	if vehicle.get("hatchLeaves") != null:
		vehicle.hatchLeaves[0].position.z = -HATCH_LEAF_Z - he * HATCH_SLIDE
		vehicle.hatchLeaves[1].position.z = HATCH_LEAF_Z + he * HATCH_SLIDE
	vehicle.engineOn = vehicle.get("engineOn") if state.get("engineOn") == null else not (not state.get("engineOn"))
	vehicle.speed = maxf(0.0, state.get("speed")) if Kit.finite(state.get("speed")) else vehicle.get("speed")
	vehicle.wheelPhase += dt * vehicle.get("speed") * 0.12
	for w in vehicle.get("wheels"):
		w.rotation.z = -vehicle.get("wheelPhase")
	var steer_want = clamp_(Kit.or_(Kit.to_num(state.get("steer")), 0.0), -STEER_MAX, STEER_MAX)
	vehicle.steer += (steer_want - vehicle.get("steer")) * minf(1.0, dt * STEER_RATE)
	for w in Kit.or_(vehicle.get("steerWheels"), []):
		w.rotation.y = vehicle.get("steer")
	var on = 1.0 if vehicle.get("engineOn") else 0.0
	vehicle.materials.head.emissiveIntensity = Palette.EMISSIVE_MAX * 0.94 * on
	vehicle.materials.tail.emissiveIntensity = Palette.EMISSIVE_MAX * 0.7 * on
	vehicle.materials.amber.emissiveIntensity = Palette.EMISSIVE_MAX * (0.35 + sin(vehicle.get("wheelPhase") * 0.35) * 0.12) * on
	vehicle.materials.dash.emissiveIntensity = Palette.EMISSIVE_MAX * 0.62 * on
	vehicle.sensor.rotation.y += dt * (0.85 if vehicle.get("engineOn") else 0.12)
	vehicle.group.position.y = Kit.or_(vehicle.get("baseY"), 0.0) + (sin(vehicle.get("wheelPhase") * 0.7) * 0.08 if vehicle.get("engineOn") else 0.0)
