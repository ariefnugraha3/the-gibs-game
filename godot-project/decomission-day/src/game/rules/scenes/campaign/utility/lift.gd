extends RefCounted

# port dari src/scenes/campaign/utility/lift.js

const Geo = preload("res://src/game/engine/geo.gd")
const Grp = preload("res://src/game/engine/grp.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Msh = preload("res://src/game/engine/msh.gd")
const Mtl = preload("res://src/game/engine/mtl.gd")
const Palette = preload("res://src/game/engine/palette_.gd")

static var LIFT = null
static var YAW = null


static func _boot():
	LIFT = {CARW = 22.0, DEPTH = 15.0, GAP = 30.0}
	YAW = {east = 0.0, north = PI / 2.0, west = PI, south = -PI / 2.0}


static func box(g, mat, sx, sy, sz, x, y, z, shadow = true):
	var m = Msh.new(Geo.box(sx, sy, sz), mat)
	m.position = Vector3(x, y, z)
	if shadow:
		m.cast_shadow = true
	g.add(m)
	return m


static func build_lift(_p1 = {}):
	var facing = Kit.nn(_p1.get("facing"), "east")
	var h = Kit.nn(_p1.get("H"), 22.0)
	var open = Kit.nn(_p1.get("open"), true)
	var g = Grp.new()
	var frame_mat = Mtl.lambert({color = Palette.PAL.gunmetal})
	var door_mat = Mtl.lambert({color = Palette.PAL.steel})
	var teal_mat = Mtl.basic({color = Palette.PAL.tech, toneMapped = false})
	var dark_panel_mat = Mtl.lambert({color = 0x050508})
	var w = LIFT.get("CARW")
	var d = LIFT.get("DEPTH")
	box(g, frame_mat, 1.4, h, w + 2.0, 0.7, h / 2.0, 0.0)
	box(g, dark_panel_mat, 0.6, h - 4.0, w - 4.0, 1.2, h / 2.0, 0.0, false)
	box(g, teal_mat, 0.5, h - 8.0, 0.4, 1.3, h / 2.0, 0.0, false)
	for s in [-1.0, 1.0]:
		box(g, frame_mat, d + 0.5, h, 1.2, d / 2.0, h / 2.0, s * (w / 2.0 + 0.1))
		box(g, dark_panel_mat, d - 1.0, h * 0.5, 0.4, d / 2.0, h * 0.5, s * (w / 2.0 + 0.25), false)
		box(g, teal_mat, d - 1.0, 0.3, 0.5, d / 2.0, h * 0.75, s * (w / 2.0 + 0.3), false)
	box(g, dark_panel_mat, d - 1.0, 0.6, w - 1.0, d / 2.0, h - 0.4, 0.0, false)
	box(g, teal_mat, d, 0.7, w, d / 2.0, h - 1.0, 0.0, false)
	box(g, teal_mat, d - 2.0, 0.1, w - 2.0, d / 2.0, h - 1.4, 0.0, false)
	box(g, door_mat, d - 1.0, 0.4, w - 1.0, d / 2.0, 0.25, 0.0, false)
	box(g, teal_mat, d - 1.0, 0.42, 0.5, d / 2.0, 0.25, 0.0, false)
	box(g, teal_mat, 0.4, 0.42, w - 1.0, d - 0.5, 0.25, 0.0, false)
	if open:
		box(g, teal_mat, 0.5, h * 0.66, 0.6, 1.6, h * 0.45, 0.0, false)
		box(g, teal_mat, 0.5, h * 0.5, 0.3, 1.6, h * 0.4, -w / 3.0, false)
		box(g, teal_mat, 0.5, h * 0.5, 0.3, 1.6, h * 0.4, w / 3.0, false)
	for s in [-1.0, 1.0]:
		box(g, frame_mat, 1.8, h, 1.8, d, h / 2.0, s * (w / 2.0 - 0.2))
		box(g, dark_panel_mat, 2.0, h * 0.8, 0.5, d + 0.1, h * 0.45, s * (w / 2.0 - 0.2), false)
		box(g, teal_mat, 2.1, h * 0.6, 0.2, d + 0.2, h * 0.4, s * (w / 2.0 - 0.2), false)
	if open:
		for s in [-1.0, 1.0]:
			box(g, door_mat, 1.0, h * 0.85, 5.0, d, h * 0.44, s * (w / 2.0 - 2.8))
			box(g, teal_mat, 1.05, h * 0.85, 0.3, d, h * 0.44, s * (w / 2.0 - 2.8), false)
	else:
		for s in [-1.0, 1.0]:
			box(g, door_mat, 1.0, h * 0.85, w / 2.0 - 0.6, d, h * 0.44, s * (w / 4.0))
			box(g, dark_panel_mat, 1.1, h * 0.15, w / 2.0 - 2.0, d, h * 0.7, s * (w / 4.0), false)
			box(g, teal_mat, 1.2, 0.3, w / 2.0 - 2.0, d, h * 0.7, s * (w / 4.0), false)
			box(g, dark_panel_mat, 1.1, h * 0.15, w / 2.0 - 2.0, d, h * 0.2, s * (w / 4.0), false)
			box(g, teal_mat, 1.2, 0.3, w / 2.0 - 2.0, d, h * 0.2, s * (w / 4.0), false)
			box(g, teal_mat, 1.1, h * 0.85, 0.2, d, h * 0.44, s * (w / 4.0 - 0.5), false)
		box(g, frame_mat, 1.2, h * 0.85, 0.7, d + 0.1, h * 0.44, 0.0)
		box(g, dark_panel_mat, 0.8, 3.5, 2.0, d + 0.2, h * 0.4, w / 2.0 + 1.2, false)
		box(g, teal_mat, 0.9, 1.6, 0.9, d + 0.3, h * 0.45, w / 2.0 + 1.4, false)
		box(g, teal_mat, 0.9, 0.4, 0.9, d + 0.3, h * 0.55, w / 2.0 + 1.4, false)
	box(g, dark_panel_mat, 1.0, 3.0, w * 0.6, d - 0.3, h * 0.9, 0.0, false)
	box(g, teal_mat, 1.1, 1.5, w * 0.5, d - 0.2, h * 0.92, 0.0, false)
	box(g, frame_mat, 1.3, 0.2, w * 0.65, d - 0.2, h * 0.83, 0.0, false)
	box(g, frame_mat, 1.3, 0.2, w * 0.65, d - 0.2, h * 0.98, 0.0, false)
	g.rotation.y = YAW[facing]
	return g


static func build_lift_bank(_p1 = {}):
	var facing = Kit.nn(_p1.get("facing"), "east")
	var h = Kit.nn(_p1.get("H"), 22.0)
	var open = Kit.nn(_p1.get("open"), true)
	var gap = Kit.nn(_p1.get("gap"), LIFT.get("GAP"))
	var parent = Grp.new()
	var along_z = facing == "east" or facing == "west"
	for s in [-1.0, 1.0]:
		var unit = build_lift({facing = facing, H = h, open = open})
		if along_z:
			unit.position.z = s * gap / 2.0
		else:
			unit.position.x = s * gap / 2.0
		parent.add(unit)
	return parent


static func lift_bank_footprint(facing, gap = LIFT.get("GAP")):
	var along = LIFT.get("DEPTH") / 2.0 + 1.0
	var across = (gap + LIFT.get("CARW")) / 2.0 + 1.0
	match facing:
		"west":
			return {cx = -LIFT.get("DEPTH") / 2.0, cz = 0.0, hx = along, hz = across}
		"north":
			return {cx = 0.0, cz = -LIFT.get("DEPTH") / 2.0, hx = across, hz = along}
		"south":
			return {cx = 0.0, cz = LIFT.get("DEPTH") / 2.0, hx = across, hz = along}
		_:
			return {cx = LIFT.get("DEPTH") / 2.0, cz = 0.0, hx = along, hz = across}
