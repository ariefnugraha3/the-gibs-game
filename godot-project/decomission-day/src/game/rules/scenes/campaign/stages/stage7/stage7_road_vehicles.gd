extends RefCounted

# port dari src/scenes/campaign/stages/stage7/roadVehicles.js

const Geo = preload("res://src/game/engine/geo.gd")
const Grp = preload("res://src/game/engine/grp.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Msh = preload("res://src/game/engine/msh.gd")
const Mtl = preload("res://src/game/engine/mtl.gd")
const Palette = preload("res://src/game/engine/palette_.gd")
const Tex = preload("res://src/game/engine/tex.gd")

const STAGE7_ROAD_VEHICLE_SPECS := {
	"sedan": {length = 4.8, width = 2.0, height = 1.55},
	"suv": {length = 4.8, width = 2.2, height = 2.2},
	"pickup": {length = 5.3, width = 2.2, height = 2.05},
	"container-truck": {length = 12.0, width = 2.5, height = 4.0},
	"dump-truck": {length = 8.5, width = 2.5, height = 3.45},
	"bus": {length = 12.0, width = 2.5, height = 3.35},
	"tanker-truck": {length = 10.5, width = 2.5, height = 3.6},
}
const STAGE7_EXTRA_VEHICLE_TYPES := ["container-truck", "dump-truck", "bus", "tanker-truck", "pickup"]


static func materials(body_color):
	return {
		body = Mtl.lambert({color = body_color}), body2 = Mtl.lambert({color = Palette.PAL.panel}),
		dark = Mtl.lambert({color = Palette.PAL.ink}), tire = Mtl.lambert({color = Palette.PAL.rubber}),
		steel = Mtl.lambert({color = Palette.PAL.steel}),
		glass = Mtl.lambert({color = Palette.PAL.screenBg}),
		pale = Mtl.lambert({color = Palette.PAL.concrete}),
		lamp = Mtl.lambert({color = Palette.PAL.white, emissive = Palette.PAL.white, emissiveIntensity = 0.32}),
		tail = Mtl.lambert({color = Palette.PAL.hazard, emissive = Palette.PAL.hazard, emissiveIntensity = 0.28}),
	}


static func mesh(parent, geometry, material, x, y, z, rx = 0.0, ry = 0.0, rz = 0.0):
	if rz == null:
		rz = 0.0
	var m = Msh.new(geometry, material)
	m.position = Vector3(x, y, z)
	m.rotation = Vector3(rx, ry, rz)
	m.cast_shadow = true
	m.receive_shadow = true
	parent.add(m)
	return m


static func box(parent, material, sx, sy, sz, x, y, z, rz = 0.0):
	return mesh(parent, Geo.box(sx, sy, sz), material, x, y, z, 0.0, 0.0, rz)


static func wheel(parent, m, x, z, radius = 0.48):
	var geo = Geo.cylinder(radius, radius, 0.32, 10.0)
	geo.rotate_x(PI / 2.0)
	var w = mesh(parent, geo, m.get("tire"), x, radius, z)
	w.user_data.stage7WreckLoose = "wheel"
	return w


static func wreck_loose(object, role):
	object.user_data.stage7WreckLoose = role
	return object


static func truck_cab(group, m, x, width = 2.34, height = 2.45):
	box(group, m.get("body"), 2.55, 0.72, width, x, 1.08, 0.0)
	box(group, m.get("body"), 1.95, height - 0.72, width * 0.94, x - 0.12, 1.44 + (height - 0.72) / 2.0, 0.0)
	box(group, m.get("glass"), 0.08, 0.68, width * 0.72, x + 0.88, height - 0.46, 0.0, -0.08)
	box(group, m.get("dark"), 0.18, 0.48, width + 0.08, x + 1.31, 0.82, 0.0)
	for z in [-width * 0.3, width * 0.3]:
		box(group, m.get("lamp"), 0.06, 0.18, 0.34, x + 1.42, 1.18, z)


static func build_pickup(group, m):
	box(group, m.get("dark"), 5.15, 0.36, 2.04, 0.0, 0.62, 0.0)
	wreck_loose(box(group, m.get("body"), 2.2, 0.72, 2.08, 1.35, 1.05, 0.0), "hood")
	box(group, m.get("body"), 1.55, 0.88, 1.98, 0.92, 1.78, 0.0)
	box(group, m.get("glass"), 0.07, 0.55, 1.65, 1.74, 1.88, 0.0, -0.38)
	box(group, m.get("steel"), 2.42, 0.14, 1.86, -1.35, 1.02, 0.0)
	for z in [-1.01, 1.01]:
		wreck_loose(box(group, m.get("body"), 2.48, 0.72, 0.12, -1.35, 1.42, z), "bed-side")
	wreck_loose(box(group, m.get("body"), 0.12, 0.72, 1.98, -2.55, 1.42, 0.0), "tailgate")
	box(group, m.get("lamp"), 0.06, 0.14, 1.5, 2.62, 1.15, 0.0)
	box(group, m.get("tail"), 0.06, 0.16, 1.48, -2.62, 1.18, 0.0)
	for x in [-1.72, 1.62]:
		for z in [-1.08, 1.08]:
			wheel(group, m, x, z, 0.43)


static func build_container_truck(group, m):
	box(group, m.get("dark"), 11.7, 0.42, 2.35, 0.0, 0.72, 0.0)
	truck_cab(group, m, 4.38)
	box(group, m.get("body2"), 7.75, 2.62, 2.42, -1.72, 2.48, 0.0)
	for x in [-4.7, -3.25, -1.8, -0.35, 1.75]:
		box(group, m.get("steel"), 0.1, 2.68, 2.48, x, 2.48, 0.0)
	box(group, m.get("dark"), 0.1, 2.28, 2.12, -5.62, 2.46, 0.0)
	for x in [-4.35, -3.15, 3.95]:
		for z in [-1.24, 1.24]:
			wheel(group, m, x, z, 0.52)


static func build_dump_truck(group, m):
	box(group, m.get("dark"), 8.15, 0.46, 2.38, 0.0, 0.76, 0.0)
	truck_cab(group, m, 2.75)
	box(group, m.get("steel"), 4.62, 0.18, 2.2, -1.55, 1.42, 0.0, -0.06)
	for z in [-1.16, 1.16]:
		box(group, m.get("body2"), 4.75, 1.35, 0.16, -1.62, 2.08, z, -0.06)
	box(group, m.get("body2"), 0.18, 1.35, 2.3, -3.94, 2.08, 0.0, -0.06)
	box(group, m.get("body2"), 0.18, 1.05, 2.3, 0.66, 1.92, 0.0, -0.06)
	var ram = Geo.cylinder(0.12, 0.12, 1.55, 8.0)
	mesh(group, ram, m.get("steel"), -0.45, 1.45, 0.0, 0.0, 0.0, -0.63)
	for x in [-2.75, -1.65, 2.55]:
		for z in [-1.24, 1.24]:
			wheel(group, m, x, z, 0.53)


static func build_bus(group, m):
	box(group, m.get("dark"), 11.85, 0.38, 2.42, 0.0, 0.64, 0.0)
	box(group, m.get("body"), 11.65, 1.35, 2.38, 0.0, 1.38, 0.0)
	box(group, m.get("body2"), 11.35, 1.35, 2.28, -0.1, 2.68, 0.0)
	for z in [-1.17, 1.17]:
		box(group, m.get("glass"), 8.7, 0.62, 0.05, 0.15, 2.72, z)
	box(group, m.get("glass"), 0.06, 0.78, 1.82, 5.72, 2.62, 0.0, -0.08)
	box(group, m.get("body"), 10.9, 0.12, 2.12, -0.15, 3.39, 0.0)
	box(group, m.get("dark"), 0.16, 0.48, 2.5, 5.94, 0.82, 0.0)
	box(group, m.get("dark"), 0.16, 0.48, 2.5, -5.94, 0.82, 0.0)
	box(group, m.get("lamp"), 0.05, 0.16, 1.62, 5.99, 1.38, 0.0)
	box(group, m.get("tail"), 0.05, 0.16, 1.62, -5.99, 1.38, 0.0)
	for x in [-4.05, 4.18]:
		for z in [-1.25, 1.25]:
			wheel(group, m, x, z, 0.54)


static func build_tanker_truck(group, m):
	box(group, m.get("dark"), 10.15, 0.42, 2.38, 0.0, 0.72, 0.0)
	truck_cab(group, m, 3.65)
	for x in [-3.1, 0.15]:
		box(group, m.get("steel"), 0.58, 0.48, 2.08, x, 1.2, 0.0)
	var tank = Geo.cylinder(1.18, 1.18, 6.55, 12.0, 1.0, false)
	tank.rotate_z(PI / 2.0)
	mesh(group, tank, m.get("pale"), -1.45, 2.34, 0.0)
	for x in [-4.02, -2.12, 0.02]:
		var band = Geo.cylinder(1.23, 1.23, 0.11, 12.0, 1.0, false)
		band.rotate_z(PI / 2.0)
		mesh(group, band, m.get("steel"), x, 2.34, 0.0)
	box(group, m.get("dark"), 5.85, 0.08, 0.36, -1.48, 3.56, 0.0)
	for x in [-3.65, -2.55, 3.38]:
		for z in [-1.24, 1.24]:
			wheel(group, m, x, z, 0.52)


static func build_stage7_road_vehicle(type, body_color = Palette.PAL.gunmetal, scale_ = 1.0):
	if body_color == null:
		body_color = Palette.PAL.gunmetal
	if not Kit.includes(STAGE7_EXTRA_VEHICLE_TYPES, type):
		return null
	Tex.ground_off()
	var group = Grp.new()
	group.name = "Stage7-%s" % [Kit.s(type)]
	var m = materials(body_color)
	if type == "pickup":
		build_pickup(group, m)
	elif type == "container-truck":
		build_container_truck(group, m)
	elif type == "dump-truck":
		build_dump_truck(group, m)
	elif type == "bus":
		build_bus(group, m)
	elif type == "tanker-truck":
		build_tanker_truck(group, m)
	group.scale = Vector3.ONE * scale_
	group.user_data.stage7VehicleType = type
	group.user_data.dimensionsMeters = STAGE7_ROAD_VEHICLE_SPECS[type]
	Tex.ground_on()
	return group
