extends RefCounted

# port dari src/entities/enemyPickup.js

const Geo = preload("res://src/game/engine/geo.gd")
const Grp = preload("res://src/game/engine/grp.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Msh = preload("res://src/game/engine/msh.gd")
const Mtl = preload("res://src/game/engine/mtl.gd")
const Palette = preload("res://src/game/engine/palette_.gd")
const Tex = preload("res://src/game/engine/tex.gd")
const VehicleWreck = preload("res://src/game/rules/entities/vehicle_wreck.gd")

const ENEMY_PICKUP_DIMENSIONS := {length = 5.15, width = 2.3, height = 2.25}
const AUTHORED_DIMENSIONS := {length = 5.88, width = 2.88, height = 3.08}

static var MODEL_RATIO = null


static func _boot():
	MODEL_RATIO = {
		x = float(Kit.len_of(ENEMY_PICKUP_DIMENSIONS)) / Kit.len_of(AUTHORED_DIMENSIONS),
		y = float(ENEMY_PICKUP_DIMENSIONS.get("height")) / AUTHORED_DIMENSIONS.get("height"),
		z = float(ENEMY_PICKUP_DIMENSIONS.get("width")) / AUTHORED_DIMENSIONS.get("width"),
	}


static func mk(parent, geo, mat, x, y, z, rx = 0.0, ry = 0.0, rz = 0.0):
	var m = Msh.new(geo, mat)
	m.position = Vector3(x, y, z)
	m.rotation = Vector3(rx, ry, rz)
	m.cast_shadow = true
	m.receive_shadow = true
	parent.add(m)
	return m


static func build_enemy_pickup_mesh(scale_ = 7.0):
	Tex.ground_off()
	var group = Grp.new()
	group.name = "NUSA-Raven-K"
	var m = {
		armor = Mtl.lambert({color = Palette.PAL.gunmetal}), dark = Mtl.lambert({color = Palette.PAL.ink}),
		steel = Mtl.lambert({color = Palette.PAL.steel}), rubber = Mtl.lambert({color = Palette.PAL.rubber}),
		hazard = Mtl.lambert({color = Palette.PAL.hazard}),
		glass = Mtl.lambert({
			color = Palette.PAL.screenBg, transparent = true, opacity = 0.78, emissive = Palette.PAL.techDim,
			emissiveIntensity = 0.08,
		}),
		lamp = Mtl.lambert({color = Palette.PAL.hazard, emissive = Palette.PAL.hazard, emissiveIntensity = 0.0}),
	}
	mk(group, Geo.box(6.15, 0.55, 2.45), m.get("dark"), 0.0, 0.72, 0.0)
	mk(group, Geo.box(5.75, 0.72, 2.24), m.get("armor"), -0.05, 1.18, 0.0)
	mk(group, Geo.box(1.62, 0.64, 2.12), m.get("armor"), 2.12, 1.64, 0.0, 0.0, 0.0, -0.16)
	mk(group, Geo.box(0.92, 0.07, 1.78), m.get("glass"), 1.18, 2.05, 0.0, 0.0, 0.0, -0.72)
	mk(group, Geo.box(1.7, 0.75, 2.04), m.get("armor"), 0.72, 1.82, 0.0)
	mk(group, Geo.box(2.82, 0.16, 2.1), m.get("dark"), -1.25, 1.48, 0.0)
	mk(group, Geo.box(2.78, 0.16, 1.96), m.get("steel"), -1.27, 1.61, 0.0)
	mk(group, Geo.box(2.88, 0.72, 0.13), m.get("armor"), -1.27, 1.94, -1.02)
	mk(group, Geo.box(2.88, 0.72, 0.13), m.get("armor"), -1.27, 1.94, 1.02)
	mk(group, Geo.box(0.14, 0.72, 2.05), m.get("armor"), -2.68, 1.94, 0.0)
	for x in [-2.28, -0.25]:
		for z in [-0.86, 0.86]:
			mk(group, Geo.box(0.1, 1.42, 0.1), m.get("steel"), x, 2.34, z)
	for z in [-0.86, 0.86]:
		mk(group, Geo.box(2.14, 0.1, 0.1), m.get("steel"), -1.27, 3.03, z)
	mk(group, Geo.box(0.2, 0.86, 2.62), m.get("steel"), 3.1, 1.0, 0.0)
	for z in [-1.18, 1.18]:
		mk(group, Geo.box(5.55, 0.24, 0.15), m.get("hazard"), 0.0, 1.12, z)
		mk(group, Geo.box(0.14, 0.3, 0.62), m.get("lamp"), 2.94, 1.55, z * 0.58)
	var wheels = []
	var wheel_geo = Geo.cylinder(0.66, 0.66, 0.44, 14.0)
	wheel_geo.rotate_x(PI / 2.0)
	var hub_geo = Geo.cylinder(0.31, 0.31, 0.47, 10.0)
	hub_geo.rotate_x(PI / 2.0)
	for x in [-2.0, 1.92]:
		for z in [-1.22, 1.22]:
			wheels.append(mk(group, wheel_geo, m.get("rubber"), x, 0.65, z))
			mk(group, hub_geo, m.get("steel"), x, 0.65, z)
	var passenger_offsets = [{x = -0.72, y = 1.62, z = -0.63}, {x = -0.72, y = 1.62, z = 0.63}, {x = -1.92, y = 1.62, z = 0.0}]
	var scale_x = scale_ * MODEL_RATIO.x
	var scale_y = scale_ * MODEL_RATIO.y
	var scale_z = scale_ * MODEL_RATIO.z
	group.scale = Vector3(scale_x, scale_y, scale_z)
	var pickup = {
		group = group, wheels = wheels, materials = m, passengerOffsets = passenger_offsets, scale = scale_,
		scaleX = scale_x, scaleY = scale_y, scaleZ = scale_z, dimensionsMeters = ENEMY_PICKUP_DIMENSIONS,
		dimensionsWorld = {
			length = Kit.len_of(ENEMY_PICKUP_DIMENSIONS) * scale_,
			width = ENEMY_PICKUP_DIMENSIONS.get("width") * scale_,
			height = ENEMY_PICKUP_DIMENSIONS.get("height") * scale_,
		},
		active = false, wreck = false, wheelPhase = 0.0, speed = 0.0, wreckT = 0.0, passengers = [],
		lane = 0.0, eventIndex = -1.0, entrySide = "", entryX = 0.0, entryViewEdgeX = 0.0, targetX = 0.0,
	}
	group.user_data.enemyPickup = pickup
	reset_enemy_pickup_visual(pickup)
	Tex.ground_on()
	return pickup


static func wreck_enemy_pickup(pickup):
	if not pickup or pickup.get("shattered"):
		return false
	return VehicleWreck.shatter_vehicle(pickup, {
		loose = pickup.get("wheels").duplicate(),
		tilt = {x = pickup.get("group").rotation.x, z = pickup.get("group").rotation.z}, sink = 0.0,
	})


static func reset_enemy_pickup_visual(pickup):
	if not pickup:
		return
	VehicleWreck.restore_vehicle(pickup)
	pickup.active = false
	pickup.wreck = false
	pickup.wheelPhase = 0.0
	pickup.speed = 0.0
	pickup.wreckT = 0.0
	pickup.passengers = []
	pickup.lane = 0.0
	pickup.eventIndex = -1.0
	pickup.entrySide = ""
	pickup.entryX = 0.0
	pickup.entryViewEdgeX = 0.0
	pickup.targetX = 0.0
	pickup.group.visible = false
	pickup.group.rotation = Vector3(0.0, 0.0, 0.0)
	pickup.group.position.y = 0.0
	for w in pickup.get("wheels"):
		w.rotation.z = 0.0
	pickup.materials.lamp.emissiveIntensity = 0.0
	pickup.materials.glass.emissiveIntensity = 0.08


static func update_enemy_pickup_visual(pickup, dt, state = {}):
	if not pickup:
		return
	pickup.active = pickup.get("active") if state.get("active") == null else not (not state.get("active"))
	pickup.wreck = pickup.get("wreck") if state.get("wreck") == null else not (not Kit.truthy(state.get("wreck")))
	pickup.speed = maxf(0.0, state.get("speed")) if Kit.finite(state.get("speed")) else pickup.get("speed")
	pickup.group.visible = Kit.truthy(pickup.get("active"))
	if not pickup.get("active"):
		return
	if Kit.truthy(pickup.get("wreck")):
		pickup.wreckT += dt
		pickup.speed = maxf(0.0, pickup.get("speed") - dt * 45.0)
		pickup.group.rotation.x += (-0.16 - pickup.get("group").rotation.x) * minf(1.0, dt * 3.0)
		pickup.group.rotation.z += (0.11 - pickup.get("group").rotation.z) * minf(1.0, dt * 3.0)
	else:
		pickup.group.rotation.x *= maxf(0.0, 1.0 - dt * 6.0)
		pickup.group.rotation.z *= maxf(0.0, 1.0 - dt * 6.0)
	if not pickup.get("shattered"):
		pickup.wheelPhase += dt * pickup.get("speed") * 0.13
		for w in pickup.get("wheels"):
			w.rotation.z = -pickup.get("wheelPhase")
	pickup.group.position.y = sin(pickup.get("wheelPhase") * 0.62) * (0.04 if Kit.truthy(pickup.get("wreck")) else 0.09)
	var on = 0.0 if Kit.truthy(pickup.get("wreck")) else 1.0
	pickup.materials.lamp.emissiveIntensity = Palette.EMISSIVE_MAX * 0.72 * on
	pickup.materials.glass.emissiveIntensity = 0.08 + Palette.EMISSIVE_MAX * 0.18 * on


static func enemy_pickup_passenger_world(pickup, slot, out):
	var o = Kit.or_(Kit.at(pickup.get("passengerOffsets"), slot), Kit.at(pickup.get("passengerOffsets"), 0.0))
	var lx = o.x * pickup.get("scaleX")
	var lz = o.z * pickup.get("scaleZ")
	var yaw = pickup.get("group").rotation.y
	var cy = cos(yaw)
	var sy = sin(yaw)
	out = Vector3(pickup.get("group").position.x + lx * cy + lz * sy, pickup.get("group").position.y + o.y * pickup.get("scaleY"), pickup.get("group").position.z - lx * sy + lz * cy)
	return out
