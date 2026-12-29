extends RefCounted

# port dari src/scenes/campaign/stages/stage5/props.js

const Batch = preload("res://src/game/engine/batch.gd")
const CampCommon = preload("res://src/game/rules/scenes/campaign/utility/camp_common.gd")
const Doors = preload("res://src/game/rules/scenes/campaign/utility/doors.gd")
const Geo = preload("res://src/game/engine/geo.gd")
const Grp = preload("res://src/game/engine/grp.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Msh = preload("res://src/game/engine/msh.gd")
const Mtl = preload("res://src/game/engine/mtl.gd")
const Palette = preload("res://src/game/engine/palette_.gd")
const Stage5World = preload("res://src/game/rules/scenes/campaign/stages/stage5/stage5_world.gd")
const Tex = preload("res://src/game/engine/tex.gd")

const FENCE_DZ := 4.0
const FENCE_PLINTH_H := 3.0
const FENCE_TOP := 18.4
const FENCE_PICKET_TOP := 18.0
const ET_RAMP_OPEN := 0.85
const ET_CAR_HEIGHT := 26.0
const ET_CAR_SILL := 8.0

static var build_marker = null


static func _boot():
	build_marker = CampCommon.build_stand_marker


static func box(parent, mat, sx, sy, sz, x, y, z, shadow = true):
	var m = Msh.new(Geo.box(sx, sy, sz), mat)
	m.position = Vector3(x, y, z)
	m.cast_shadow = Kit.truthy(shadow)
	m.receive_shadow = Kit.truthy(shadow)
	parent.add(m)
	return m


static func cylinder(parent, mat, rt, rb, h, segments, x, y, z, rx = 0.0, ry = 0.0, rz = 0.0, shadow = true):
	var m = Msh.new(Geo.cylinder(rt, rb, h, segments), mat)
	m.position = Vector3(x, y, z)
	m.rotation = Vector3(rx, ry, rz)
	m.cast_shadow = Kit.truthy(shadow)
	m.receive_shadow = Kit.truthy(shadow)
	parent.add(m)
	return m


static func torus(parent, mat, radius, tube, x, y, z, rx = 0.0, ry = 0.0, rz = 0.0):
	var m = Msh.new(Geo.torus(radius, tube, 8.0, 18.0), mat)
	m.position = Vector3(x, y, z)
	m.rotation = Vector3(rx, ry, rz)
	m.cast_shadow = true
	m.receive_shadow = true
	parent.add(m)
	return m


static func mesh_count(root):
	var n = 0.0
	var stack = [root]
	while stack.size():
		var o = stack.pop_back()
		if Kit.g(o, "geometry") != null:
			n += 1.0
		if Kit.g(o, "children") != null:
			for c in o.get_children():
				stack.append(c)
	return n


static func screen_material():
	return Mtl.lambert({color = Palette.PAL.screenBg, emissive = Palette.PAL.techDim, emissiveIntensity = 0.25})


static func build_generator(m, root, at, add_blocker):
	var g = Grp.new()
	g.position = Vector3(at.x, 0.0, at.z)
	box(g, m.get("ink"), Stage5World.CELL * 3.65, 2.4, Stage5World.CELL * 0.98, 0.0, 1.2, 0.0)
	box(g, m.get("body"), Stage5World.CELL * 3.45, 2.2, Stage5World.CELL * 0.82, 0.0, 2.5, 0.0)
	for x in [-Stage5World.CELL * 1.55, Stage5World.CELL * 1.55]:
		box(g, m.get("steel"), 3.2, 12.0, Stage5World.CELL * 0.72, x, 7.0, 0.0)
		box(g, m.get("hazard"), 3.7, 1.1, Stage5World.CELL * 0.78, x, 12.3, 0.0)
	var rotor = Grp.new()
	rotor.position.y = 11.0
	g.add(rotor)
	cylinder(rotor, m.get("tech"), 5.4, 5.4, Stage5World.CELL * 2.65, 16.0, 0.0, 0.0, 0.0, 0.0, 0.0, PI / 2.0)
	for i in 6:
		var a = i * PI / 3.0
		var coil = box(rotor, m.get("white") if fmod(i, 2.0) else m.get("hazard"), Stage5World.CELL * 2.72, 1.55, 2.15, 0.0, cos(a) * 7.3, sin(a) * 7.3)
		coil.rotation.x = a
	for x in [-Stage5World.CELL, 0.0, Stage5World.CELL]:
		torus(g, m.get("steel"), 9.3, 1.25, x, 11.0, 0.0, 0.0, PI / 2.0, 0.0)
	cylinder(g, m.get("body"), 9.1, 9.1, 5.0, 14.0, -Stage5World.CELL * 1.4, 11.0, 0.0, 0.0, 0.0, PI / 2.0)
	cylinder(g, m.get("body"), 9.1, 9.1, 5.0, 14.0, Stage5World.CELL * 1.4, 11.0, 0.0, 0.0, 0.0, PI / 2.0)
	for x in [-Stage5World.CELL * 1.18, Stage5World.CELL * 1.18]:
		box(g, m.get("ink"), 12.0, 10.0, 10.0, x, 7.2, -9.0)
		box(g, m.get("panel"), 9.5, 7.5, 8.5, x, 7.4, -9.0)
		for vx in [-3.0, 0.0, 3.0]:
			box(g, m.get("steel"), 1.1, 5.0, 0.7, x + vx, 7.5, -13.4, false)
	for x in [-Stage5World.CELL * 0.72, Stage5World.CELL * 0.72]:
		cylinder(g, m.get("ink"), 3.1, 3.6, 11.0, 10.0, x, 20.0, -5.0)
		cylinder(g, m.get("steel"), 3.8, 3.8, 1.2, 10.0, x, 25.4, -5.0)
	for x in [-Stage5World.CELL * 1.62, Stage5World.CELL * 1.62]:
		box(g, m.get("steel"), 1.5, 24.0, 1.5, x, 12.0, 8.0)
	box(g, m.get("steel"), Stage5World.CELL * 3.3, 1.5, 1.5, 0.0, 23.5, 8.0)
	for x in [-Stage5World.CELL, 0.0, Stage5World.CELL]:
		box(g, m.get("hazard"), 1.4, 0.9, Stage5World.CELL * 0.75, x, 3.8, 0.0)
	box(g, m.get("ink"), 17.0, 7.5, 6.5, 5.0, 4.4, Stage5World.CELL * 0.48)
	var console_top = box(g, m.get("body"), 18.0, 2.1, 8.0, 5.0, 8.2, Stage5World.CELL * 0.47)
	console_top.rotation.x = -0.13
	var screen = box(g, screen_material(), 10.0, 4.8, 0.65, 5.0, 9.2, Stage5World.CELL * 0.72, false)
	screen.rotation.x = -0.13
	for x in [-4.0, 0.0, 4.0]:
		box(g, m.get("amber"), 1.1, 1.1, 0.7, x + 5.0, 6.2, Stage5World.CELL * 0.73, false)
	for x in [-12.0, 0.0, 12.0]:
		box(g, m.get("ink"), 3.2, 0.8, Stage5World.CELL * 0.7, x, 0.7, Stage5World.CELL * 0.66)
	root.add(g)
	add_blocker.call(at.x, at.z, Stage5World.CELL * 1.78, Stage5World.CELL * 0.5, 26.0)
	return {group = g, screen = screen, rotor = rotor, meshes = mesh_count(g)}


static func build_terminal(m, root, at, add_blocker):
	var g = Grp.new()
	g.position = Vector3(at.x, 0.0, at.z)
	box(g, m.get("ink"), 10.0, 18.0, Stage5World.CELL * 7.7, 1.5, 9.0, 0.0)
	var i = -3.0
	while i <= 3.0:
		var z = i * Stage5World.CELL
		box(g, m.get("ink"), 14.0, 17.0, 14.0, 0.0, 8.5, z)
		box(g, m.get("body"), 11.8, 14.5, 11.8, -0.4, 8.2, z)
		box(g, m.get("panel"), 0.85, 11.5, 9.4, -6.35, 8.2, z)
		box(g, m.get("amber") if i == 0.0 else m.get("tech"), 0.65, 7.8, 1.15, -6.85, 9.0, z, false)
		for vz in [-3.2, 0.0, 3.2]:
			box(g, m.get("ink"), 0.7, 1.1, 2.1, -6.9, 4.8, z + vz, false)
		for fy in [4.0, 8.0, 12.0]:
			var fin = box(g, m.get("steel"), 3.8, 0.7, 11.5, 5.3, fy, z)
			fin.rotation.z = -0.08
		box(g, m.get("hazard"), 1.1, 2.2, 12.5, 5.9, 15.6, z)
		i += 1.0
	box(g, m.get("steel"), 16.0, 2.0, Stage5World.CELL * 7.85, 0.0, 18.8, 0.0)
	for z in [-Stage5World.CELL * 3.65, Stage5World.CELL * 3.65]:
		box(g, m.get("steel"), 2.0, 25.0, 2.0, -8.0, 12.5, z)
		var brace = box(g, m.get("steel"), 2.0, 2.0, 22.0, -8.0, 24.0, z - 10.0 if z > 0.0 else z + 10.0)
		brace.rotation.x = 0.22 if z > 0.0 else -0.22
	var core = Grp.new()
	core.position = Vector3(-8.2, 12.0, Stage5World.CELL * 0.5)
	g.add(core)
	cylinder(core, m.get("tech"), 3.3, 3.3, 13.0, 12.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, false)
	for y in [-5.0, 0.0, 5.0]:
		torus(core, m.get("amber"), 4.6, 0.65, 0.0, y, 0.0, PI / 2.0)
	for i2 in 4:
		var a = i2 * PI / 2.0
		box(core, m.get("steel"), 1.0, 11.0, 1.0, cos(a) * 5.5, 0.0, sin(a) * 5.5)
	box(g, m.get("ink"), 14.0, 6.5, 15.0, -8.8, 3.5, Stage5World.CELL * 0.5)
	var left_wing = box(g, m.get("body"), 8.0, 2.2, 15.0, -10.5, 7.0, Stage5World.CELL * 0.5 - 10.0)
	var right_wing = box(g, m.get("body"), 8.0, 2.2, 15.0, -10.5, 7.0, Stage5World.CELL * 0.5 + 10.0)
	left_wing.rotation.x = 0.1
	right_wing.rotation.x = -0.1
	var screen = box(g, screen_material(), 0.75, 6.5, 11.0, -13.0, 8.2, Stage5World.CELL * 0.5, false)
	screen.rotation.z = 0.12
	for z in [-5.0, 0.0, 5.0]:
		box(g, m.get("amber"), 0.8, 0.9, 1.7, -13.45, 4.4, Stage5World.CELL * 0.5 + z, false)
	root.add(g)
	add_blocker.call(at.x - 3.5, at.z, 12.0, Stage5World.CELL * 3.9, 19.0)
	return {group = g, screen = screen, core = core, meshes = mesh_count(g)}


static func build_pallet_rack(m, add, reg, c, r, span = 4.0):
	var p = Stage5World.cell_pos(c, r)
	var sx = span * Stage5World.CELL
	var sz = 13.0
	for x in [-sx / 2.0 + 2.0, sx / 2.0 - 2.0]:
		for z in [-5.0, 5.0]:
			add.call(2.0, 22.0, 2.0, p.x + x, 11.0, p.z + z, m.get("steel"))
	for y in [4.0, 11.0, 18.0]:
		add.call(sx, 1.5, 2.0, p.x, y, p.z - 5.0, m.get("hazard"))
		add.call(sx, 1.5, 2.0, p.x, y, p.z + 5.0, m.get("hazard"))
		add.call(sx - 3.0, 1.2, sz, p.x, y, p.z, m.get("steel"))
		add.call(sx - 5.0, 0.8, 0.7, p.x, y + 1.1, p.z - 6.1, m.get("white"))
	for z in [-5.8, 5.8]:
		var a = add.call(sx * 0.82, 0.85, 0.8, p.x, 11.0, p.z + z, m.get("steel"))
		var b = add.call(sx * 0.82, 0.85, 0.8, p.x, 11.0, p.z + z, m.get("steel"))
		a.rotation.z = 0.31
		b.rotation.z = -0.31
	var bays = maxf(3.0, span + 1.0)
	for i in Kit.count(bays):
		var x = p.x - sx * 0.4 + i * (sx * 0.8 / maxf(1.0, bays - 1.0))
		var mat = m.get("wood") if fmod(i, 3.0) == 0.0 else m.get("body") if fmod(i, 3.0) == 1.0 else m.get("panel")
		add.call(8.0, 5.5 + fmod(i, 2.0) * 2.0, 8.0, x, 7.2, p.z, mat)
		if fmod(i, 2.0) == 0.0:
			add.call(7.5, 5.0, 7.5, x, 14.1, p.z, m.get("wood"))
	reg.call("depot", "pallet-rack", p, sx / 2.0, sz / 2.0, 22.0)


static func build_cargo_container(m, add, reg, c, r, span = 3.0):
	var p = Stage5World.cell_pos(c, r)
	var sx = span * Stage5World.CELL
	var sz = 18.0
	add.call(sx, 14.0, sz, p.x, 7.0, p.z, m.get("body"))
	add.call(sx - 3.0, 11.5, sz + 0.8, p.x, 7.0, p.z, m.get("panel"))
	var x = -sx / 2.0 + 4.0
	while x <= sx / 2.0 - 3.0:
		add.call(1.1, 11.0, sz + 1.2, p.x + x, 7.0, p.z, m.get("steel"))
		x += 7.0
	for x2 in [-sx / 2.0 + 2.0, sx / 2.0 - 2.0]:
		add.call(2.4, 14.8, 2.2, p.x + x2, 7.4, p.z - sz / 2.0, m.get("hazard"))
		add.call(2.4, 14.8, 2.2, p.x + x2, 7.4, p.z + sz / 2.0, m.get("hazard"))
	add.call(sx - 5.0, 0.8, 2.0, p.x, 14.5, p.z, m.get("white"))
	for z in [-sz / 2.0 - 0.55, sz / 2.0 + 0.55]:
		add.call(sx - 5.0, 0.65, 0.7, p.x, 7.0, p.z + z, m.get("ink"))
		for x2 in [-sx * 0.22, sx * 0.22]:
			add.call(1.0, 10.5, 0.9, p.x + x2, 7.0, p.z + z, m.get("steel"))
			add.call(3.2, 1.1, 1.1, p.x + x2, 8.5, p.z + z, m.get("hazard"))
		add.call(7.0, 2.4, 0.85, p.x, 11.3, p.z + z, m.get("white"))
	reg.call("depot", "cargo-container", p, sx / 2.0, sz / 2.0, 15.0)


static func build_workshop(m, add, reg, c, r):
	var p = Stage5World.cell_pos(c, r)
	var sx = 15.0
	var sz = Stage5World.CELL * 2.6
	add.call(sx, 3.0, sz, p.x, 6.5, p.z, m.get("wood"))
	for z in [-sz / 2.0 + 2.0, sz / 2.0 - 2.0]:
		for x in [-5.0, 5.0]:
			add.call(2.0, 6.0, 2.0, p.x + x, 3.0, p.z + z, m.get("steel"))
	add.call(2.0, 17.0, sz, p.x + 6.2, 14.0, p.z, m.get("body"))
	for z in [-14.0, -5.0, 5.0, 14.0]:
		add.call(1.0, 6.0, 7.0, p.x + 4.8, 14.0, p.z + z, m.get("hazard"))
		add.call(5.0, 1.0, 1.0, p.x + 2.0, 15.0 + fmod(z, 2.0), p.z + z, m.get("steel"))
	add.call(8.0, 5.0, 9.0, p.x - 1.0, 10.5, p.z - 10.0, m.get("ink"))
	add.call(6.0, 0.7, 7.0, p.x - 1.0, 13.3, p.z - 10.0, m.get("tech"))
	add.call(1.0, 16.0, sz - 4.0, p.x + 7.3, 14.0, p.z, m.get("steel"))
	for z in [-14.0, -7.0, 0.0, 7.0, 14.0]:
		add.call(1.4, 1.4, 1.4, p.x + 7.9, 12.0 + fmod(absf(z), 3.0), p.z + z, m.get("white"))
		add.call(5.0, 0.8, 0.8, p.x + 4.8, 11.0, p.z + z, m.get("steel"))
	reg.call("depot", "maintenance-workbench", p, sx / 2.0, sz / 2.0, 23.0)


static func build_forklift(m, add, add_geo, reg, c, r):
	var p = Stage5World.cell_pos(c, r)
	add.call(34.0, 5.0, 18.0, p.x, 3.0, p.z, m.get("hazard"))
	add.call(17.0, 11.0, 16.0, p.x - 6.0, 9.0, p.z, m.get("body"))
	for x in [-14.0, 2.0]:
		for z in [-7.0, 7.0]:
			add.call(2.0, 17.0, 2.0, p.x + x, 15.0, p.z + z, m.get("steel"))
	add.call(18.0, 2.0, 18.0, p.x - 6.0, 24.0, p.z, m.get("steel"))
	add.call(3.0, 25.0, 18.0, p.x + 14.0, 13.0, p.z, m.get("ink"))
	for z in [-5.0, 5.0]:
		add.call(22.0, 1.8, 2.2, p.x + 25.0, 1.2, p.z + z, m.get("steel"))
	for x in [-11.0, 9.0]:
		for z in [-9.0, 9.0]:
			add_geo.call(Geo.cylinder(4.0, 4.0, 2.4, 10.0), p.x + x, 3.8, p.z + z, m.get("ink"), PI / 2.0, 0.0, 0.0)
	add.call(5.0, 2.0, 11.0, p.x - 14.0, 17.0, p.z, m.get("amber"))
	reg.call("depot", "autonomous-forklift", p, 18.0, 11.0, 25.0)


static func build_drum_cluster(m, add_geo, reg, c, r, which = "depot"):
	var p = Stage5World.cell_pos(c, r)
	var offsets = [[-6.0, -5.0], [6.0, -5.0], [-6.0, 6.0], [6.0, 6.0], [0.0, 0.0]]
	for i in offsets.size():
		var _d1 = offsets[i]
		var x = _d1[0]
		var z = _d1[1]
		var mat = m.get("body") if fmod(i, 2.0) else m.get("hazard")
		add_geo.call(Geo.cylinder(4.2, 4.2, 10.0, 12.0), p.x + x, 5.0, p.z + z, mat)
		add_geo.call(Geo.torus(4.25, 0.45, 6.0, 12.0), p.x + x, 8.5, p.z + z, m.get("steel"), PI / 2.0, 0.0, 0.0)
	reg.call(which, "sealed-drum-cluster", p, 12.0, 12.0, 11.0)


static func build_freight_scale(m, add, reg, c, r):
	var p = Stage5World.cell_pos(c, r)
	add.call(Stage5World.CELL * 2.5, 1.8, Stage5World.CELL * 1.15, p.x, 0.9, p.z, m.get("steel"))
	add.call(Stage5World.CELL * 2.2, 0.5, Stage5World.CELL * 0.92, p.x, 2.0, p.z, m.get("ink"))
	for x in [-Stage5World.CELL, Stage5World.CELL]:
		add.call(2.0, 9.0, 2.0, p.x + x, 5.5, p.z - 8.0, m.get("hazard"))
	add.call(Stage5World.CELL * 2.1, 1.2, 1.2, p.x, 10.0, p.z - 8.0, m.get("hazard"))
	add.call(8.0, 5.0, 1.0, p.x, 7.0, p.z - 8.8, m.get("tech"))
	reg.call("depot", "freight-scale", p, Stage5World.CELL * 1.25, Stage5World.CELL * 0.58, 10.0)


static func build_locker_bank(m, add, reg, c, r):
	var p = Stage5World.cell_pos(c, r)
	var i = -2.0
	while i <= 2.0:
		add.call(9.0, 18.0, 10.0, p.x, 9.0, p.z + i * 10.0, m.get("body"))
		add.call(0.7, 13.0, 7.5, p.x - 4.85, 9.0, p.z + i * 10.0, m.get("panel"))
		add.call(0.8, 1.2, 2.5, p.x - 5.3, 10.0, p.z + i * 10.0, m.get("amber") if i == 0.0 else m.get("steel"))
		for z in [-2.2, 0.0, 2.2]:
			add.call(0.85, 0.55, 1.4, p.x - 5.32, 14.2, p.z + i * 10.0 + z, m.get("ink"))
		i += 1.0
	add.call(11.0, 1.2, 52.0, p.x, 18.6, p.z, m.get("steel"))
	add.call(11.0, 1.6, 52.0, p.x, 0.8, p.z, m.get("ink"))
	reg.call("depot", "tool-lockers", p, 5.0, 25.0, 18.0)


static func build_platform_cart(m, add, add_geo, reg, c, r):
	var p = Stage5World.cell_pos(c, r)
	add.call(Stage5World.CELL * 1.9, 2.5, 12.0, p.x, 4.0, p.z, m.get("body"))
	add.call(Stage5World.CELL * 1.75, 0.8, 10.0, p.x, 5.6, p.z, m.get("wood"))
	for x in [-Stage5World.CELL * 0.78, Stage5World.CELL * 0.78]:
		for z in [-5.0, 5.0]:
			add.call(1.0, 8.0, 1.0, p.x + x, 9.0, p.z + z, m.get("steel"))
	add.call(Stage5World.CELL * 1.65, 1.0, 1.0, p.x, 13.0, p.z - 5.0, m.get("steel"))
	add.call(Stage5World.CELL * 1.65, 1.0, 1.0, p.x, 13.0, p.z + 5.0, m.get("steel"))
	for x in [-Stage5World.CELL * 0.65, Stage5World.CELL * 0.65]:
		for z in [-7.0, 7.0]:
			add_geo.call(Geo.cylinder(2.7, 2.7, 1.8, 9.0), p.x + x, 2.6, p.z + z, m.get("ink"), PI / 2.0, 0.0, 0.0)
	reg.call("platform", "freight-cart", p, Stage5World.CELL * 0.95, 8.0, 13.0)


static func build_platform_pallets(m, add, reg, c, r):
	var p = Stage5World.cell_pos(c, r)
	for y in [1.0, 4.2]:
		add.call(24.0, 1.2, 15.0, p.x, y, p.z, m.get("wood"))
		for z in [-5.0, 0.0, 5.0]:
			add.call(24.0, 1.0, 1.5, p.x, y + 0.8, p.z + z, m.get("ink"))
	for x in [-7.0, 7.0]:
		add.call(10.0, 9.0, 11.0, p.x + x, 9.5, p.z, m.get("panel") if x < 0.0 else m.get("body"))
	add.call(22.0, 0.8, 2.0, p.x, 14.5, p.z, m.get("hazard"))
	reg.call("platform", "secured-pallets", p, 13.0, 9.0, 15.0)


static func build_platform_bench(m, add, reg, c, r):
	var p = Stage5World.cell_pos(c, r)
	add.call(30.0, 2.2, 7.0, p.x, 7.0, p.z, m.get("wood"))
	add.call(30.0, 9.0, 2.0, p.x, 11.5, p.z - 3.0, m.get("steel"))
	for x in [-12.0, 0.0, 12.0]:
		add.call(2.0, 7.0, 6.0, p.x + x, 3.5, p.z, m.get("steel"))
	add.call(12.0, 4.0, 5.0, p.x, 10.5, p.z + 3.0, m.get("ink"))
	add.call(9.0, 0.6, 3.5, p.x, 12.7, p.z + 3.0, m.get("tech"))
	for x in [-12.0, 0.0, 12.0]:
		add.call(3.6, 0.8, 8.2, p.x + x, 7.9, p.z, m.get("steel"))
	add.call(28.0, 0.65, 0.8, p.x, 13.8, p.z - 4.1, m.get("white"))
	reg.call("platform", "dispatch-bench", p, 16.0, 5.0, 16.0)


static func build_signal_cabinet(m, add, reg, c, r):
	var p = Stage5World.cell_pos(c, r)
	add.call(13.0, 20.0, 11.0, p.x, 10.0, p.z, m.get("body"))
	add.call(10.5, 16.0, 0.8, p.x, 10.0, p.z + 5.8, m.get("panel"))
	for x in [-3.0, 0.0, 3.0]:
		add.call(1.2, 8.0, 0.9, p.x + x, 11.0, p.z + 6.3, m.get("ink"))
	add.call(8.0, 3.5, 1.0, p.x, 16.0, p.z + 6.5, m.get("tech"))
	add.call(11.0, 1.0, 1.0, p.x, 19.0, p.z + 5.9, m.get("hazard"))
	for y in [5.5, 8.0, 10.5, 13.0]:
		add.call(7.5, 0.55, 0.9, p.x, y, p.z + 6.45, m.get("ink"))
	add.call(1.1, 4.5, 1.0, p.x + 4.0, 10.0, p.z + 6.5, m.get("steel"))
	reg.call("platform", "signal-cabinet", p, 7.0, 6.0, 20.0)


static func build_packing_island(m, add, reg, c, r):
	var p = Stage5World.cell_pos(c, r)
	add.call(25.0, 3.0, 16.0, p.x, 5.5, p.z, m.get("wood"))
	add.call(23.0, 1.1, 14.0, p.x, 7.6, p.z, m.get("steel"))
	for x in [-10.0, 10.0]:
		for z in [-5.5, 5.5]:
			add.call(1.8, 7.0, 1.8, p.x + x, 3.5, p.z + z, m.get("body"))
	for x in [-7.0, 0.0, 7.0]:
		add.call(5.5, 4.0 + (2.0 if x == 0.0 else 0.0), 5.5, p.x + x, 10.2, p.z, m.get("panel") if x == 0.0 else m.get("wood"))
		add.call(4.4, 0.65, 4.4, p.x + x, 12.4 + (1.0 if x == 0.0 else 0.0), p.z, m.get("hazard"))
	add.call(13.0, 5.5, 1.0, p.x, 11.0, p.z + 7.2, m.get("tech"))
	reg.call("depot", "packing-island", p, 13.0, 9.0, 14.0)


static func build_pipe_rack(m, add, add_geo, reg, c, r):
	var p = Stage5World.cell_pos(c, r)
	for z in [-13.0, 13.0]:
		for x in [-5.0, 5.0]:
			add.call(2.0, 18.0, 2.0, p.x + x, 9.0, p.z + z, m.get("steel"))
	for y in [4.0, 10.0, 16.0]:
		add.call(13.0, 1.2, 30.0, p.x, y, p.z, m.get("body"))
		for x in [-4.0, 0.0, 4.0]:
			add_geo.call(Geo.cylinder(1.25, 1.25, 27.0, 8.0), p.x + x, y + 1.8, p.z, m.get("hazard") if x == 0.0 else m.get("panel"), PI / 2.0, 0.0, 0.0)
	reg.call("depot", "conduit-rack", p, 8.0, 17.0, 19.0)


static func build_drone_dock(m, add, add_geo, reg, c, r):
	var p = Stage5World.cell_pos(c, r)
	add.call(27.0, 1.6, 27.0, p.x, 0.8, p.z, m.get("ink"))
	for a in [0.0, PI / 2.0, PI, PI * 1.5]:
		var x = cos(a) * 10.0
		var z = sin(a) * 10.0
		add.call(7.0, 2.0, 3.0, p.x + x, 4.5, p.z + z, m.get("hazard"))
		add.call(1.5, 11.0, 1.5, p.x + x, 5.5, p.z + z, m.get("steel"))
	add_geo.call(Geo.cylinder(7.0, 9.0, 3.0, 8.0), p.x, 2.4, p.z, m.get("body"))
	add_geo.call(Geo.torus(8.2, 0.8, 7.0, 16.0), p.x, 4.1, p.z, m.get("tech"), PI / 2.0)
	add.call(11.0, 5.0, 8.0, p.x, 7.0, p.z, m.get("panel"))
	add.call(8.0, 0.7, 5.0, p.x, 9.8, p.z, m.get("amber"))
	reg.call("depot", "drone-service-dock", p, 14.0, 14.0, 11.0)


static func build_track_bed(m, add, g):
	var lead_x0 = g.get("leadX0")
	var runout_x1 = g.get("runoutX1")
	var map_x0 = g.get("mapX0")
	var map_x1 = g.get("mapX1")
	var band_z = g.get("bandZ")
	var band_d = g.get("bandD")
	var tracks = g.get("tracks")
	var gauge_half = g.get("gaugeHalf")
	var fence_post_step = Stage5World.CELL
	var fence_picket_step = Stage5World.CELL / 4.0
	for _e1 in [[map_x1, runout_x1 - map_x1], [lead_x0, map_x0 - lead_x0]]:
		var x0 = _e1[0]
		var len_ = _e1[1]
		add.call(len_, 2.0, band_d, x0 + len_ / 2.0, -1.0, band_z, m.get("ground"))
		add.call(len_, 1.0, band_d, x0 + len_ / 2.0, -0.1, band_z, m.get("asphalt"))
	for base in tracks:
		for z in [base - gauge_half, base + gauge_half]:
			add.call(runout_x1 - lead_x0, 1.2, 1.8, (lead_x0 + runout_x1) / 2.0, 0.1, z, m.get("steel"))
	var x = map_x0 + Stage5World.CELL / 2.0 - ceilf((map_x0 - lead_x0) / (Stage5World.CELL * 2.0)) * Stage5World.CELL * 2.0
	while x <= runout_x1:
		for base in tracks:
			add.call(Stage5World.CELL * 1.7, 0.8, gauge_half * 2.0 + 8.0, x, -0.25, base, m.get("ink"))
		x += Stage5World.CELL * 2.0
	var fz = g.get("northEdgeZ") - FENCE_DZ
	var f_len = runout_x1 - lead_x0
	var f_cx = (lead_x0 + runout_x1) / 2.0
	add.call(f_len, FENCE_PLINTH_H, 3.0, f_cx, FENCE_PLINTH_H / 2.0, fz, m.get("ground"))
	for y in [6.4, 16.0]:
		add.call(f_len, 1.0, 1.2, f_cx, y, fz, m.get("steel"))
	var posts = 0.0
	var pickets = 0.0
	var x2 = lead_x0
	while x2 <= runout_x1 + 0.01:
		add.call(2.0, FENCE_TOP - FENCE_PLINTH_H, 2.0, x2, (FENCE_TOP + FENCE_PLINTH_H) / 2.0, fz, m.get("steel"))
		add.call(2.8, 0.8, 2.8, x2, FENCE_TOP + 0.4, fz, m.get("panel"))
		x2 += fence_post_step
		posts += 1.0
	var x3 = lead_x0 + fence_picket_step / 2.0
	while x3 < runout_x1:
		add.call(0.7, FENCE_PICKET_TOP - FENCE_PLINTH_H, 0.7, x3, (FENCE_PICKET_TOP + FENCE_PLINTH_H) / 2.0, fz, m.get("steel"))
		x3 += fence_picket_step
		pickets += 1.0
	return {z = fz, x0 = lead_x0, x1 = runout_x1, top = FENCE_TOP, posts = posts, pickets = pickets}


static func build_station_furniture(m, add, add_geo, reg):
	var meshes = [0.0]
	var detail_add = func(a = null, b = null, c = null, d = null, e = null, f = null, g = null, h = null, i = null):
		meshes[0] += 1.0
		return add.call(a, b, c, d, e, f, g, h, i)
	var detail_geo = func(a = null, b = null, c = null, d = null, e = null, f = null, g = null, h = null, i = null):
		meshes[0] += 1.0
		return add_geo.call(a, b, c, d, e, f, g, h, i)
	build_pallet_rack(m, detail_add, reg, 10.0, 24.0, 4.0)
	build_pallet_rack(m, detail_add, reg, 18.0, 27.0, 4.0)
	build_pallet_rack(m, detail_add, reg, 11.0, 34.0, 4.0)
	build_cargo_container(m, detail_add, reg, 20.0, 34.0, 3.0)
	build_cargo_container(m, detail_add, reg, 23.0, 22.0, 3.0)
	build_workshop(m, detail_add, reg, 27.0, 31.0)
	build_forklift(m, detail_add, detail_geo, reg, 20.0, 43.0)
	build_drum_cluster(m, detail_geo, reg, 27.0, 39.0)
	build_freight_scale(m, detail_add, reg, 14.0, 41.0)
	build_locker_bank(m, detail_add, reg, 27.0, 26.0)
	build_packing_island(m, detail_add, reg, 8.0, 29.0)
	build_packing_island(m, detail_add, reg, 15.0, 45.0)
	build_pipe_rack(m, detail_add, detail_geo, reg, 8.0, 36.0)
	build_pipe_rack(m, detail_add, detail_geo, reg, 25.0, 38.0)
	build_drone_dock(m, detail_add, detail_geo, reg, 14.0, 31.0)
	build_drone_dock(m, detail_add, detail_geo, reg, 20.0, 48.0)
	build_platform_cart(m, detail_add, detail_geo, reg, 11.0, 12.0)
	build_platform_cart(m, detail_add, detail_geo, reg, 18.0, 12.0)
	build_platform_pallets(m, detail_add, reg, 23.0, 12.0)
	build_platform_bench(m, detail_add, reg, 9.0, 15.0)
	build_signal_cabinet(m, detail_add, reg, 28.0, 11.0)
	build_drum_cluster(m, detail_geo, reg, 20.0, 15.0, "platform")
	return {meshes = meshes[0]}


static func build_station_door(m, root, kind, x, z, sx, sz):
	var rig = Doors.build_split_door(root, m.get("body"), x, (Stage5World.WALL_H - 2.0) / 2.0, z, sx, Stage5World.WALL_H - 2.0, sz)
	var lamp_mat = Mtl.basic({color = Doors.DOOR_LOCKED_COLOR, toneMapped = false})
	var lamps = Doors.build_door_side_lights(root, x, z, sx, sz, Stage5World.CELL, Stage5World.WALL_H, lamp_mat)
	return {
		kind = kind, panel = rig.get("panel"), rig = rig, leaves = rig.get("leaves"), lamps = lamps,
		open = 0.0, target = 0.0, cx = x, cz = z, ew = not rig.get("horizontal"), hx = sx / 2.0,
		hz = sz / 2.0, cell = Stage5World.CELL, linger = 0.0, canOpen = kind != "platform",
		blocker = {
			x = x, z = z, hx = sx / 2.0, hz = sz / 2.0, axx = 1.0, axz = 0.0, azx = 0.0, azz = 1.0,
			rad = Kit.hypot(sx, sz) / 2.0, top = Stage5World.WALL_H, standable = false,
		},
	}


static func build_enemy_cargo_car(m, car, len_, half):
	var h = ET_CAR_HEIGHT
	var sill = ET_CAR_SILL
	var w = half * 2.0
	var wall_z = half - 0.9
	var end_x = len_ / 2.0 - 1.3
	var hull = Grp.new()
	car.add(hull)
	box(hull, m.get("ink"), len_, 3.2, w, 0.0, -2.0, 0.0)
	box(hull, m.get("panel"), len_ - 5.0, 0.7, w - 2.6, 0.0, 0.35, 0.0)
	for dz in [-half + 1.1, half - 1.1]:
		box(hull, m.get("ink"), len_ - 2.0, 2.6, 1.6, 0.0, -4.2, dz, false)
	for s in [-1.0, 1.0]:
		box(hull, m.get("ink"), 2.4, 3.0, w - 1.2, s * (len_ / 2.0 - 1.2), -4.0, 0.0, false)
	box(hull, m.get("body"), len_ - 4.0, h, 1.8, 0.0, h / 2.0, -wall_z)
	box(hull, m.get("body"), len_ - 4.0, sill, 1.8, 0.0, sill / 2.0, wall_z)
	box(hull, m.get("steel"), len_ - 4.0, 1.1, 2.8, 0.0, sill + 0.55, wall_z, false)
	box(hull, m.get("hazard"), len_ - 26.0, 1.2, 0.5, 0.0, sill - 2.2, half + 0.45, false)
	box(hull, m.get("tech"), len_ - 34.0, 0.6, 0.45, 0.0, 4.4, half + 0.45, false)
	for s in [-1.0, 1.0]:
		box(hull, m.get("body"), 2.6, h, w - 0.6, s * end_x, h / 2.0, 0.0)
		box(hull, m.get("hazard"), 3.0, 1.3, w - 3.2, s * end_x, h - 2.0, 0.0, false)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			box(hull, m.get("steel"), 3.2, h + 1.6, 2.4, sx * end_x, (h + 1.6) / 2.0, sz * wall_z)
	var roof_w = w * 0.58
	var roof_z = -half + roof_w / 2.0
	box(hull, m.get("body"), len_ - 4.0, 1.8, roof_w, 0.0, h, roof_z)
	for dx in [-22.0, 22.0]:
		box(hull, m.get("steel"), 2.2, 1.2, roof_w, dx, h + 1.4, roof_z, false)
	var ramp = Grp.new()
	ramp.position = Vector3(0.0, sill, half + 0.15)
	car.add(ramp)
	var rh = h - sill
	box(ramp, m.get("body"), len_ - 4.0, rh, 1.6, 0.0, rh / 2.0, 0.0)
	box(ramp, m.get("steel"), len_ - 4.0, 1.2, 2.4, 0.0, rh - 0.6, 0.0, false)
	for dx in [-26.0, 0.0, 26.0]:
		box(ramp, m.get("steel"), 2.2, rh - 2.0, 1.0, dx, rh / 2.0, 1.0, false)
	box(ramp, m.get("hazard"), len_ - 30.0, 1.6, 0.55, 0.0, rh * 0.46, 1.1, false)
	var strobe = box(car, m.get("lamp"), len_ - 42.0, 1.1, 1.2, 0.0, sill + 1.9, half + 1.3, false)
	strobe.visible = false
	return {hull = hull, ramp = ramp, strobe = strobe}


static func build_enemy_loco(m, car, len_, half):
	var h = ET_CAR_HEIGHT
	var w = half * 2.0
	var end_x = len_ / 2.0
	var hull = Grp.new()
	car.add(hull)
	box(hull, m.get("ink"), len_, 3.2, w, 0.0, -2.0, 0.0)
	box(hull, m.get("body"), len_ - 8.0, h - 2.0, w - 0.8, -5.0, (h - 2.0) / 2.0 + 1.0, 0.0)
	box(hull, m.get("steel"), len_ - 22.0, 1.6, w - 4.4, -7.0, h, 0.0)
	box(hull, m.get("panel"), 22.0, 12.0, w - 0.6, 21.0, h - 5.0, 0.0)
	box(hull, m.get("glass"), 1.4, 4.8, w - 5.4, 32.2, h - 5.0, 0.0, false)
	box(hull, m.get("body"), 20.0, 9.0, w - 1.4, 28.0, 5.5, 0.0)
	cylinder(hull, m.get("ink"), 0.6, 12.5, 22.0, 4.0, end_x + 7.0, 7.0, 0.0, 0.0, 0.0, -PI / 2.0)
	box(hull, m.get("hazard"), 4.0, 3.2, w - 6.0, end_x - 1.5, 3.4, 0.0, false)
	for dz in [-6.4, 6.4]:
		box(hull, m.get("lamp"), 2.4, 2.8, 3.4, end_x - 3.0, 11.5, dz, false)
	for bx in [-30.0, -18.0, -6.0]:
		cylinder(hull, m.get("ink"), 2.3, 3.0, 7.0, 8.0, bx, h + 2.5, -5.5)
	box(hull, m.get("steel"), 1.4, 11.0, 1.4, 8.0, h + 5.5, 6.5)
	box(hull, m.get("lamp"), 3.2, 1.2, 3.2, 8.0, h + 11.0, 6.5, false)
	for dx in [-30.0, -12.0, 6.0]:
		box(hull, m.get("steel"), 2.2, h - 8.0, 1.1, dx, (h - 8.0) / 2.0 + 1.0, half + 0.3, false)
	box(hull, m.get("tech"), len_ - 40.0, 0.7, 0.5, 0.0, h - 6.0, half + 0.45, false)
	var turret = func(bx, scale_, barrel_len, barrel_r, mat):
		var base = Grp.new()
		base.position = Vector3(bx, h + 1.6, 0.0)
		car.add(base)
		box(base, m.get("ink"), 9.0 * scale_, 2.2, 9.0 * scale_, 0.0, 1.1, 0.0)
		var yaw = Grp.new()
		yaw.position.y = 2.6
		base.add(yaw)
		box(yaw, m.get("body"), 7.0 * scale_, 4.2, 7.4 * scale_, 0.0, 2.1, 0.0)
		cylinder(yaw, mat, barrel_r, barrel_r, barrel_len, 8.0, barrel_len / 2.0 + 3.0, 2.6, 0.0, 0.0, 0.0, -PI / 2.0)
		var muzzle = Grp.new()
		muzzle.position = Vector3(barrel_len + 3.4, 2.6, 0.0)
		yaw.add(muzzle)
		return {base = base, yaw = yaw, muzzle = muzzle}
	var mg = turret.call(-2.0, 1.0, 15.0, 0.85, m.get("steel"))
	var gl = turret.call(-24.0, 1.15, 8.5, 1.9, m.get("ink"))
	var warn = box(car, m.get("hazard"), 16.0, 0.9, 1.0, -12.0, h + 0.6, half - 1.2, false)
	warn.visible = false
	return {hull = hull, weapons = {mg = mg, gl = gl, warn = warn}}


static func build_enemy_train(m, root, cargo_cars, len_, step_, half, x, z):
	Tex.ground_off()
	var g = Grp.new()
	g.position = Vector3(x, 0.0, z)
	var car_groups = []
	var hulls = []
	var ramps = []
	var strobes = []
	var wheels = []
	var gauge = 4.2
	var loco_weapons = null
	for i in Kit.count(cargo_cars, true):
		var car = Grp.new()
		car.position.x = i * step_
		g.add(car)
		var parts = build_enemy_loco(m, car, len_, half) if i == cargo_cars else build_enemy_cargo_car(m, car, len_, half)
		if Kit.truthy(parts.get("weapons")):
			loco_weapons = parts.get("weapons")
		hulls.append(parts.get("hull"))
		if parts.get("ramp"):
			ramps.append(parts.get("ramp"))
			strobes.append(parts.get("strobe"))
		for bx in [-len_ * 0.29, len_ * 0.29]:
			box(parts.get("hull"), m.get("ink"), 22.0, 4.4, gauge * 2.0 + 3.0, bx, -3.6, 0.0, false)
			for wx in [-6.5, 6.5]:
				wheels.append(cylinder(car, m.get("steel"), 3.4, 3.4, 1.6, 10.0, bx + wx, -3.4, gauge, PI / 2.0))
		Batch.merge_object_in_place(parts.get("hull"))
		if parts.get("ramp"):
			Batch.merge_object_in_place(parts.get("ramp"))
		car_groups.append(car)
	root.add(g)
	var grenades = []
	var g_geo = Geo.sphere(1.9, 8.0, 6.0)
	var g_mat = Mtl.lambert({color = Palette.PAL.ink})
	for i in 6:
		var m2 = Msh.new(g_geo, g_mat)
		m2.visible = false
		root.add(m2)
		grenades.append({mesh = m2, live = false, t = 0.0, dur = 0.0, x0 = 0.0, z0 = 0.0, y0 = 0.0, tx = 0.0, tz = 0.0})
	Tex.ground_on()
	return {
		"group": g, "cars": car_groups, "hulls": hulls, "ramps": ramps, "strobes": strobes, "wheels": wheels,
		"step": step_, "len": len_, "half": half, "wheelPhase": 0.0, "weapons": loco_weapons,
		"grenades": grenades,
	}
