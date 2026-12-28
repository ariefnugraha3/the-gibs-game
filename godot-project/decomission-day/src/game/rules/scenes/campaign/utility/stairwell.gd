extends RefCounted

# port dari src/scenes/campaign/utility/stairwell.js

const Box3 = preload("res://src/game/engine/box3.gd")
const Geo = preload("res://src/game/engine/geo.gd")
const Grp = preload("res://src/game/engine/grp.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Msh = preload("res://src/game/engine/msh.gd")
const Mtl = preload("res://src/game/engine/mtl.gd")
const Palette = preload("res://src/game/engine/palette_.gd")
const Rig = preload("res://src/game/engine/rig.gd")
const Shp = preload("res://src/game/engine/shp.gd")

const W := 11.0
const RISE := 1.55
const RUN := 2.6
const N := 7.0
const LAND_TOP := RISE * N

static var M = null
static var DBG = null


static func _boot():
	M = null
	DBG = {ups = {}, downs = {}, floors = {}}


static func mats():
	if M != null:
		return M
	M = {
		tread = Mtl.lambert({color = 0x4f7263}), body = Mtl.lambert({color = Palette.PAL.concrete}),
		rail = Mtl.lambert({color = Palette.PAL.ink}), dark = Mtl.basic({color = 0x0b0a08}),
		deep = Mtl.basic({color = 0x050505}),
	}
	return M


static func box(g, mat, sx, sy, sz, x, y, z, rot_x = 0.0, shadow = false):
	var m = Msh.new(Geo.box(sx, sy, sz), mat)
	m.position = Vector3(x, y, z)
	if rot_x:
		m.rotation.x = rot_x
	if shadow:
		m.cast_shadow = true
		m.receive_shadow = true
	g.add(m)
	return m


static func rail_run(g, mat, x1, y1, z1, x2, y2, z2):
	var dx = x2 - x1
	var dy = y2 - y1
	var dz = z2 - z1
	var along_x = absf(dx) > absf(dz)
	var len_ = Kit.hypot(dx if along_x else dz, dy) + 0.6
	var mesh = Msh.new(Geo.box(len_ if along_x else 0.6, 0.6, 0.6 if along_x else len_), mat)
	mesh.position = Vector3((x1 + x2) / 2.0, (y1 + y2) / 2.0, (z1 + z2) / 2.0)
	if along_x:
		mesh.rotation.z = atan(float(dy) / dx)
	else:
		mesh.rotation.x = -atan(float(dy) / dz)
	mesh.cast_shadow = true
	g.add(mesh)


static func stairwell_up_footprint(wall_x, wall_z):
	return {x = wall_x + 15.5, z = wall_z + 16.7, hx = 15.5, hz = 16.7}


static func build_stairwell_up(wall_x, wall_z, h = 22.0, _p1 = {}):
	if h == null:
		h = 22.0
	var destroyed = Kit.nn(_p1.get("destroyed"), false)
	if destroyed:
		return build_collapsed_stairwell(wall_x, wall_z, h)
	var m = mats()
	var g = Grp.new()
	var m0 = 0.3
	var lw = 12.0
	var lx = wall_x + m0
	var lz = wall_z + m0
	box(g, m.get("body"), lw, LAND_TOP, lw, lx + lw / 2.0, LAND_TOP / 2.0, lz + lw / 2.0, 0.0, true)
	box(g, m.get("tread"), lw + 0.3, 0.35, lw + 0.3, lx + lw / 2.0, LAND_TOP + 0.17, lz + lw / 2.0)
	var x1a = lx + lw
	var x1b = x1a + N * RUN
	var z_lane1 = lz + W / 2.0
	for k in range(1, Kit.count(N, true)):
		var top = RISE * k
		var xc = x1b - (k - 0.5) * RUN
		box(g, m.get("body"), RUN, top, W, xc, top / 2.0, z_lane1, 0.0, true)
		box(g, m.get("tread"), RUN + 0.2, 0.35, W + 0.3, xc, top + 0.17, z_lane1)
	var rise2 = 1.0
	var z2a = lz + lw
	var z2b = z2a + N * RUN
	var x_lane2 = lx + W / 2.0
	for k in range(1, Kit.count(N, true)):
		var top = LAND_TOP + rise2 * k
		var zc = z2a + (k - 0.5) * RUN
		box(g, m.get("body"), W, top, RUN, x_lane2, top / 2.0, zc, 0.0, true)
		box(g, m.get("tread"), W + 0.3, 0.35, RUN + 0.2, x_lane2, top + 0.17, zc)
	box(g, m.get("body"), W + 0.6, h, 2.6, x_lane2, h / 2.0, z2b + 1.3, 0.0, true)
	var zr = lz + W + 0.35
	var xr = lx + W + 0.35
	rail_run(g, m.get("rail"), x1a - 0.6, LAND_TOP + 3.0, zr, x1b, RISE + 3.0, zr)
	rail_run(g, m.get("rail"), xr, LAND_TOP + 3.0, z2a - 0.6, xr, LAND_TOP + rise2 * N + 3.0, z2b)
	for _e1 in [
		[x1b - 1.3, RISE + 1.5, zr], [(x1a + x1b) / 2.0, RISE * 3.5 + 1.5, zr],
		[x1a + 1.3, LAND_TOP + 1.5, zr], [xr, LAND_TOP + 1.5, z2a + 1.3],
		[xr, LAND_TOP + rise2 * 3.5 + 1.5, (z2a + z2b) / 2.0], [xr, LAND_TOP + rise2 * N + 1.5, z2b - 1.3],
	]:
		var px = _e1[0]
		var py = _e1[1]
		var pz = _e1[2]
		box(g, m.get("rail"), 0.5, 3.0, 0.5, px, py, pz, 0.0, true)
	Rig.scene.add(g)
	DBG.get("ups")["%s|%s" % [Kit.s(floorf(wall_x + 0.5)), Kit.s(floorf(wall_z + 0.5))]] = {x = wall_x, z = wall_z}
	return g


static func build_collapsed_stairwell(wall_x, wall_z, h):
	var m = mats()
	var g = Grp.new()
	g.name = "collapsed-stairwell"
	g.position = Vector3(wall_x, 0.0, wall_z)
	var broken_outline = Shp.new()
	var edge = [
		[-0.5, -0.5], [0.5, -0.5], [0.5, 0.12], [0.29, 0.2], [0.38, 0.36], [0.08, 0.27], [-0.12, 0.5],
		[-0.29, 0.34], [-0.5, 0.42],
	]
	broken_outline.move_to(edge[0][0], edge[0][1])
	for i in range(1, edge.size()):
		broken_outline.line_to(edge[i][0], edge[i][1])
	broken_outline.line_to(edge[0][0], edge[0][1])
	var slab_geo = Geo.extrude(broken_outline, {depth = 1.0, bevelEnabled = false})
	slab_geo.rotate_x(-PI / 2.0)
	slab_geo.translate(0.0, -0.5, 0.0)
	var tread_geo = Geo.shape(broken_outline)
	tread_geo.rotate_x(-PI / 2.0)
	tread_geo.translate(0.0, 0.51, 0.0)
	var slab = func(sx, sy, sz, x, y, z, rx, ry, rz, painted = true):
		var part = Grp.new()
		var body = Msh.new(slab_geo, m.get("body"))
		body.receive_shadow = true
		body.cast_shadow = body.receive_shadow
		part.add(body)
		if painted:
			part.add(Msh.new(tread_geo, m.get("tread")))
		part.scale = Vector3(sx, sy, sz)
		part.rotation = Vector3(rx, ry, rz)
		part.position = Vector3(x, y, z)
		var bounds = Box3.new().set_from_object(part)
		part.position.y += maxf(0.0, 0.05 - bounds.get("min").y)
		g.add(part)
		return part
	for k in range(1, 3):
		var top = RISE * k
		var x = 30.5 - (k - 0.5) * RUN
		slab.call(RUN, top, W, x, top / 2.0, 6.0, 0.0, 0.0, 0.0)
	slab.call(10.0, 3.2, 10.0, 6.5, 2.8, 6.5, 0.18, 0.1, -0.24)
	slab.call(8.0, h * 0.65, 4.0, 4.8, h * 0.325, 29.0, 0.0, 0.0, 0.0, false)
	slab.call(9.0, 2.4, 5.0, 5.4, h * 0.65, 28.5, 0.08, 0.0, 0.1)
	slab.call(8.5, 1.8, 4.2, 5.6, h * 0.65 - 1.3, 25.4, 0.24, 0.0, 0.08)
	slab.call(8.0, 2.4, 14.0, 13.4, 3.9, 20.0, 0.32, -0.35, -0.18)
	slab.call(8.5, 2.8, 7.0, 20.3, 3.1, 18.3, -0.26, 0.48, 0.25)
	slab.call(6.0, 2.0, 7.0, 8.0, 2.1, 15.0, 0.18, -0.38, -0.12)
	for _e1 in [
		[17.0, 7.0, 4.0, 3.0, 0.4], [20.0, 10.0, 3.0, 4.0, -0.5], [25.0, 15.0, 4.0, 3.0, 0.7],
		[22.0, 25.0, 4.0, 3.0, -0.3], [12.0, 29.0, 3.0, 3.0, 0.6], [5.0, 20.0, 3.0, 4.0, -0.2],
	]:
		var x = _e1[0]
		var z = _e1[1]
		var sx = _e1[2]
		var sz = _e1[3]
		var yaw = Kit.at(_e1, 4)
		slab.call(sx, 1.5, sz, x, 1.2, z, 0.12, yaw, 0.15, false)
	for z in [3.0, 5.5, 8.0]:
		rail_run(g, m.get("rail"), 23.7, 2.7, z, 21.5, 3.5, z)
		rail_run(g, m.get("rail"), 21.5, 3.5, z, 20.7, 2.8, z)
	rail_run(g, m.get("rail"), 28.8, 4.4, 11.8, 25.3, 5.7, 11.8)
	rail_run(g, m.get("rail"), 25.3, 5.7, 11.8, 23.5, 2.2, 11.8)
	box(g, m.get("rail"), 0.5, 3.0, 0.5, 28.8, 2.9, 11.8, 0.0, true)
	rail_run(g, m.get("rail"), 17.0, 4.8, 16.0, 17.0, 2.0, 24.0)
	rail_run(g, m.get("rail"), 17.0, 2.0, 24.0, 17.0, 0.5, 28.0)
	rail_run(g, m.get("rail"), 9.5, h * 0.65 + 2.0, 29.0, 9.5, h * 0.65, 25.0)
	rail_run(g, m.get("rail"), 9.5, h * 0.65, 25.0, 9.5, h * 0.65 - 3.0, 23.5)
	Rig.scene.add(g)
	DBG.get("ups")["%s|%s" % [Kit.s(floorf(wall_x + 0.5)), Kit.s(floorf(wall_z + 0.5))]] = {x = wall_x, z = wall_z, destroyed = true}
	return g
