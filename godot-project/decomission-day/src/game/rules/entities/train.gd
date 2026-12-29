extends RefCounted

# port dari src/entities/train.js

const Batch = preload("res://src/game/engine/batch.gd")
const Geo = preload("res://src/game/engine/geo.gd")
const Grp = preload("res://src/game/engine/grp.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Msh = preload("res://src/game/engine/msh.gd")
const Mtl = preload("res://src/game/engine/mtl.gd")
const Palette = preload("res://src/game/engine/palette_.gd")
const Tex = preload("res://src/game/engine/tex.gd")

const M_UNIT := 7.0
const TRAIN_CAR_WIDTH := 4.0 * M_UNIT
const TRAIN_HALF_WIDTH := TRAIN_CAR_WIDTH / 2.0
const TRAIN_CAR_LENGTH := 16.5 * M_UNIT
const TRAIN_CAR_HEIGHT := 3.9 * M_UNIT
const TRAIN_CAR_GAP := 0.0
const TRAIN_CAR_STEP := TRAIN_CAR_LENGTH + TRAIN_CAR_GAP
const TRAIN_CAR_COUNT := 2.0
const TRAIN_PLAYER_CAR := 0.0
const TRAIN_LOCO_CAR := TRAIN_CAR_COUNT - 1.0
const TRAIN_WALL_T := 0.9
const TRAIN_END_T := 2.4
const TRAIN_INNER_HALF := TRAIN_HALF_WIDTH - TRAIN_WALL_T
const TRAIN_INNER_HALF_LEN := TRAIN_CAR_LENGTH / 2.0 - TRAIN_END_T
const TRAIN_SIDE_WALL_H := 9.0
const TRAIN_GAUGE_HALF := 4.2
const TRAIN_DOOR_X := -28.0
const TRAIN_DOOR_HALF := 10.0
const TRAIN_DOOR_Z := TRAIN_HALF_WIDTH + 0.55
const TRAIN_DOOR_LEAF_Z := TRAIN_HALF_WIDTH + 1.5
const TRAIN_DOOR_T := 0.7
const JOURNEY_TRACK_DZ := -42.0
const BANDUNG_MAP := [
	"##############################", "#............................#", "#............................#",
	"#............................#", "#............................#", "#............................#",
	"#............................#", "#............................#", "##############################",
	"#............................#", "#............................#", "#............................#",
	"#............................#", "#............................#", "#............................#",
	"==============TTTTTTTLLLLLLL==", "==============TTTTTTTLLLLLLL==", "==============TTTTTTTLLLLLLL==",
	"==============TTTTTTTLLLLLLL==",
]
const B_CELL := 16.5
const B_WALL_H := 25.0
const B_TRACK_ROW := 17.5
const B_COL0 := 18.0
const B_APRON_Z0 := 18.0
const B_APRON_Z1 := 72.0
const BLEND_PATTERN := [0.0, 1.0, 0.0, 1.0, 1.0, 0.0, 1.0, 1.0]
const SCENERY_OFFSCREEN_AHEAD := 420.0
const HIGHWAY_MODULES := 16.0
const HIGHWAY_MODULE_LEN := 84.0
const HIGHWAY_LANE_W := 17.5
const HIGHWAY_LANES := 2.0
const HIGHWAY_HALF_W := HIGHWAY_LANE_W * HIGHWAY_LANES / 2.0
const HW_SLOPE_H := 4.0


static func mats():
	return {
		body = Mtl.lambert({color = Palette.PAL.gunmetal}), panel = Mtl.lambert({color = Palette.PAL.panel}),
		steel = Mtl.lambert({color = Palette.PAL.steel}), ink = Mtl.lambert({color = Palette.PAL.ink}),
		rubber = Mtl.lambert({color = Palette.PAL.rubber}),
		hazard = Mtl.lambert({color = Palette.PAL.hazard}), white = Mtl.lambert({color = Palette.PAL.white}),
		tech = Mtl.lambert({color = Palette.PAL.techDim, emissive = Palette.PAL.tech, emissiveIntensity = Palette.EMISSIVE_MAX * 0.72}),
		amber = Mtl.basic({color = Palette.PAL.amber, toneMapped = false}),
		glass = Mtl.lambert({color = Palette.PAL.screenBg, transparent = true, opacity = 0.72}),
		ballast = Mtl.lambert({color = Palette.PAL.concrete}),
		concrete = Mtl.lambert({color = Palette.PAL.concrete}),
		leaf = Mtl.lambert({color = Palette.PAL.leaf}), earth = Mtl.lambert({color = Palette.PAL.wood}),
		grass = Mtl.lambert({color = shade(Palette.PAL.leaf, 0.72)}),
		wallTan = Mtl.lambert({color = shade(Palette.PAL.wood, 1.24)}),
		wallBrick = Mtl.lambert({color = shade(Palette.PAL.hazard, 0.82)}),
		wallPale = Mtl.lambert({color = shade(Palette.PAL.concrete, 1.16)}),
	}


static func shade(hex, f):
	var r = minf(255.0, floorf(Kit.band(Kit.shr(hex, 16.0), 255.0) * f + 0.5))
	var g = minf(255.0, floorf(Kit.band(Kit.shr(hex, 8.0), 255.0) * f + 0.5))
	var b = minf(255.0, floorf(Kit.band(hex, 255.0) * f + 0.5))
	return Kit.bor(Kit.bor(Kit.shl(r, 16.0), Kit.shl(g, 8.0)), b)


static func mesh(parent, geo, mat, x, y, z, rx = 0.0, ry = 0.0, rz = 0.0, shadow = true):
	var m = Msh.new(geo, mat)
	m.position = Vector3(x, y, z)
	m.rotation = Vector3(rx, ry, rz)
	m.cast_shadow = Kit.truthy(shadow)
	m.receive_shadow = Kit.truthy(shadow)
	parent.add(m)
	return m


static func bogie(g, m, bx2, wheels):
	mesh(g, Geo.box(24.0, 4.4, TRAIN_GAUGE_HALF * 2.0 + 3.0), m.get("ink"), bx2, -3.6, 0.0)
	for ax in [-7.0, 7.0]:
		for wz in [-TRAIN_GAUGE_HALF, TRAIN_GAUGE_HALF]:
			var w = mesh(g, Geo.cylinder(3.6, 3.6, 1.6, 12.0), m.get("rubber"), bx2 + ax, -3.4, wz, PI / 2.0, 0.0, 0.0)
			wheels.append(w)


static func build_car(m, i, cx, cz, wheels):
	var g = Grp.new()
	g.position = Vector3(cx, 0.0, cz)
	var loco = i == TRAIN_LOCO_CAR
	var l = TRAIN_CAR_LENGTH
	var hw = TRAIN_HALF_WIDTH
	var w = TRAIN_CAR_WIDTH
	var end_x = l / 2.0 - TRAIN_END_T / 2.0
	mesh(g, Geo.box(l, 3.2, w), m.get("body"), 0.0, -2.0, 0.0)
	mesh(g, Geo.box(l - 5.0, 0.7, w - 2.6), m.get("panel"), 0.0, 0.35, 0.0)
	for z in [-hw + 0.6, hw - 0.6]:
		mesh(g, Geo.box(l - 3.0, 1.5, 1.0), m.get("hazard"), 0.0, 0.4, z, 0.0, 0.0, 0.0, false)
	if not loco:
		var wall_z = hw - TRAIN_WALL_T / 2.0
		var inner_z = hw - TRAIN_WALL_T
		var inner_x = l / 2.0 - TRAIN_END_T
		var sill_y = TRAIN_SIDE_WALL_H
		var door_x = TRAIN_DOOR_X
		var door_half = TRAIN_DOOR_HALF
		var wall_len = l - TRAIN_END_T * 2.0
		for z in [-hw + 1.1, hw - 1.1]:
			mesh(g, Geo.box(l - 2.0, 2.4, 1.5), m.get("ink"), 0.0, -4.0, z, 0.0, 0.0, 0.0, false)
		for s in [-1.0, 1.0]:
			mesh(g, Geo.box(2.2, 2.8, w - 1.2), m.get("ink"), s * (l / 2.0 - 1.1), -3.8, 0.0, 0.0, 0.0, 0.0, false)
		for z in [-wall_z, wall_z]:
			var s = signf(z)
			if s > 0.0:
				for _e1 in [[-wall_len / 2.0, door_x - door_half], [door_x + door_half, wall_len / 2.0]]:
					var x0 = _e1[0]
					var x1 = _e1[1]
					mesh(g, Geo.box(x1 - x0, TRAIN_SIDE_WALL_H, TRAIN_WALL_T), m.get("body"), (x0 + x1) / 2.0, TRAIN_SIDE_WALL_H / 2.0, z)
			else:
				mesh(g, Geo.box(wall_len, TRAIN_SIDE_WALL_H, TRAIN_WALL_T), m.get("body"), 0.0, TRAIN_SIDE_WALL_H / 2.0, z)
			var sill_spans = [[-wall_len / 2.0 - 0.6, door_x - door_half], [door_x + door_half, wall_len / 2.0 + 0.6]] if s > 0.0 else [[-wall_len / 2.0 - 0.6, wall_len / 2.0 + 0.6]]
			for _e1 in sill_spans:
				var x0 = _e1[0]
				var x1 = _e1[1]
				mesh(g, Geo.box(x1 - x0, 1.2, TRAIN_WALL_T + 0.9), m.get("steel"), (x0 + x1) / 2.0, sill_y + 0.6, z + s * 0.45, 0.0, 0.0, 0.0, false)
			var x = -48.0
			var _go1 = false
			while true:
				if _go1:
					x += 12.0
				_go1 = true
				if not (x <= 48.0):
					break
				if s > 0.0 and x > door_x - door_half - 4.0 and x < door_x + door_half + 4.0:
					continue
				mesh(g, Geo.box(1.6, TRAIN_SIDE_WALL_H - 0.6, 0.8), m.get("steel"), x, (TRAIN_SIDE_WALL_H - 0.6) / 2.0, z + s * 0.85, 0.0, 0.0, 0.0, false)
		for sx in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				mesh(g, Geo.box(TRAIN_END_T + 0.2, TRAIN_SIDE_WALL_H + 2.2, TRAIN_WALL_T + 1.6), m.get("steel"), sx * end_x, (TRAIN_SIDE_WALL_H + 2.2) / 2.0, sz * wall_z)
		mesh(g, Geo.box(TRAIN_END_T, TRAIN_SIDE_WALL_H, w - 0.8), m.get("body"), -end_x, TRAIN_SIDE_WALL_H / 2.0, 0.0)
		mesh(g, Geo.box(TRAIN_END_T + 1.2, 1.2, w + 0.6), m.get("steel"), -end_x, sill_y + 0.6, 0.0, 0.0, 0.0, 0.0, false)
		mesh(g, Geo.box(TRAIN_END_T + 0.5, 1.3, w - 3.2), m.get("hazard"), -end_x, sill_y - 2.2, 0.0, 0.0, 0.0, 0.0, false)
		var bh_h = TRAIN_CAR_HEIGHT - 7.0
		mesh(g, Geo.box(TRAIN_END_T, bh_h, w - 0.8), m.get("body"), end_x, bh_h / 2.0, 0.0)
		mesh(g, Geo.box(TRAIN_END_T + 1.0, 1.4, w + 0.4), m.get("steel"), end_x, bh_h, 0.0, 0.0, 0.0, 0.0, false)
		mesh(g, Geo.box(TRAIN_END_T + 0.5, 1.3, w - 2.4), m.get("hazard"), end_x, 9.4, 0.0, 0.0, 0.0, 0.0, false)
		mesh(g, Geo.box(0.8, 13.0, 8.4), m.get("panel"), inner_x - 0.4, 6.5, 0.0)
		mesh(g, Geo.box(0.9, 0.9, 5.2), m.get("hazard"), inner_x - 0.45, 12.4, 0.0, 0.0, 0.0, 0.0, false)
		var door_z = TRAIN_DOOR_Z
		for dx in [door_x - door_half, door_x + door_half]:
			mesh(g, Geo.box(1.4, TRAIN_SIDE_WALL_H - 0.4, 1.1), m.get("steel"), dx, (TRAIN_SIDE_WALL_H - 0.4) / 2.0, door_z, 0.0, 0.0, 0.0, false)
		mesh(g, Geo.box(18.0, 0.5, 1.0), m.get("amber"), door_x, 0.9, inner_z - 0.5, 0.0, 0.0, 0.0, false)
		for x in [-46.0, -25.0, 25.0, 46.0]:
			mesh(g, Geo.box(13.0, 4.6, 0.6), m.get("panel"), x, 5.0, -inner_z + 0.3, 0.0, 0.0, 0.0, false)
			mesh(g, Geo.box(9.0, 0.5, 0.35), m.get("tech"), x, 7.0, -inner_z + 0.65, 0.0, 0.0, 0.0, false)
	else:
		mesh(g, Geo.box(l - TRAIN_END_T, TRAIN_CAR_HEIGHT - 9.0, w - 0.6), m.get("body"), -6.0, (TRAIN_CAR_HEIGHT - 9.0) / 2.0 + 1.0, 0.0)
		mesh(g, Geo.box(l - 16.0, 1.6, w - 3.4), m.get("steel"), -6.0, TRAIN_CAR_HEIGHT - 7.4, 0.0)
		for x in [-42.0, -20.0, 2.0]:
			mesh(g, Geo.box(1.6, TRAIN_CAR_HEIGHT - 12.0, w + 0.4), m.get("steel"), x, 10.5, 0.0, 0.0, 0.0, 0.0, false)
		mesh(g, Geo.box(28.0, 12.0, w - 0.4), m.get("panel"), 26.0, 15.5, 0.0)
		mesh(g, Geo.box(1.2, 6.4, w - 4.2), m.get("glass"), 40.6, 17.5, 0.0, 0.0, 0.0, 0.16, false)
		mesh(g, Geo.box(22.0, 8.5, w - 1.2), m.get("body"), 34.0, 5.5, 0.0)
		mesh(g, Geo.box(9.0, 3.2, w - 3.0), m.get("hazard"), 48.0, 3.4, 0.0)
		for z in [-5.4, 5.4]:
			mesh(g, Geo.box(2.2, 2.6, 3.2), m.get("amber"), 46.8, 8.4, z, 0.0, 0.0, 0.0, false)
		for x in [-34.0, -12.0]:
			mesh(g, Geo.cylinder(2.4, 3.0, 6.5, 10.0), m.get("ink"), x, TRAIN_CAR_HEIGHT - 4.0, 0.0)
		for z in [-hw + 1.1, hw - 1.1]:
			mesh(g, Geo.box(20.0, 0.9, 0.6), m.get("tech"), -22.0, 15.0, z, 0.0, 0.0, 0.0, false)
	for bx2 in [-l * 0.29, l * 0.29]:
		bogie(g, m, bx2, wheels)
	return g


static func build_military_train_mesh(base_x, base_z = 0.0):
	Tex.ground_off()
	var m = mats()
	var group = Grp.new()
	var cars = []
	var wheels = []
	var doors = []
	for i in Kit.count(TRAIN_CAR_COUNT):
		var car = build_car(m, i, base_x + i * TRAIN_CAR_STEP, base_z, wheels)
		group.add(car)
		cars.append(car)
	for i in Kit.count(TRAIN_CAR_COUNT - 1.0):
		var x = base_x + i * TRAIN_CAR_STEP + TRAIN_CAR_LENGTH / 2.0
		mesh(group, Geo.box(5.0, 1.4, 6.0), m.get("steel"), x, -0.6, base_z)
		mesh(group, Geo.box(3.5, 9.0, 9.5), m.get("rubber"), x, 6.0, base_z)
	group.user_data.train = {
		group = group, baseX = base_x, baseZ = base_z, cars = cars, wheels = wheels, doors = doors,
		wheelPhase = 0.0, M = m,
	}
	Tex.ground_on()
	return group.user_data.get("train")


static func reset_train_visual(train):
	if not train:
		return
	train.wheelPhase = 0.0
	for w in train.get("wheels"):
		w.rotation.y = 0.0
	for d in train.get("doors"):
		d.target = 0.0
		d.open = d.get("target")
		d.mesh.position.y = d.get("closedY")


static func update_train_visual(train, dt, speed):
	if not train:
		return
	train.wheelPhase += dt * maxf(0.0, speed) * 0.11
	for w in train.get("wheels"):
		w.rotation.y = train.get("wheelPhase")
	for d in train.get("doors"):
		var k = minf(1.0, dt * 4.2)
		d.open += (d.get("target") - d.get("open")) * k
		d.mesh.position.y = d.get("closedY") + d.get("open") * 15.0


static func bx(c):
	return (c - B_COL0) * B_CELL


static func bz(r):
	return (r - B_TRACK_ROW) * B_CELL


static func build_bandung_terminal(m):
	Tex.ground_mode("s5b", "moving")
	var g = Grp.new()
	var cols = Kit.len_of(BANDUNG_MAP[0])
	mesh(g, Geo.box(cols * B_CELL, 2.0, 6.0 * B_CELL), m.get("panel"), bx(15.5), -0.4, bz(12.5))
	mesh(g, Geo.box(cols * B_CELL, 2.0, 7.0 * B_CELL), m.get("concrete"), bx(15.5), -0.6, bz(5.0))
	mesh(g, Geo.box(cols * B_CELL, 1.0, 4.0), m.get("hazard"), bx(15.5), 0.8, bz(15.0) + 4.0)
	for r in BANDUNG_MAP.size():
		var c = 0.0
		while c < cols:
			if BANDUNG_MAP[r][c] != "#":
				c += 1.0
				continue
			var end = c
			while end + 1.0 < cols and BANDUNG_MAP[r][end + 1] == "#":
				end += 1.0
			var span = end - c + 1.0
			mesh(g, Geo.box(span * B_CELL, B_WALL_H, B_CELL), m.get("body"), bx(c + 1.0 + (span - 1.0) / 2.0), B_WALL_H / 2.0, bz(r + 1.0))
			c = end + 1.0
	var c = 3.0
	while c <= 28.0:
		mesh(g, Geo.box(3.0, 38.0, 3.0), m.get("steel"), bx(c), 19.0, bz(10.5))
		mesh(g, Geo.box(58.0, 3.0, 5.0 * B_CELL), m.get("body"), bx(c), 38.0, bz(12.8))
		mesh(g, Geo.box(1.4, 1.0, 4.0 * B_CELL), m.get("amber"), bx(c), 36.0, bz(12.8), 0.0, 0.0, 0.0, false)
		c += 5.0
	var apr_d = B_APRON_Z1 - B_APRON_Z0
	var apr_c = (B_APRON_Z0 + B_APRON_Z1) / 2.0
	mesh(g, Geo.box(cols * B_CELL, 2.0, apr_d), m.get("panel"), bx(15.5), -0.4, apr_c)
	mesh(g, Geo.box(cols * B_CELL, 1.0, 4.0), m.get("hazard"), bx(15.5), 0.8, B_APRON_Z0 + 3.0)
	for c2 in [8.0, 16.0, 24.0]:
		mesh(g, Geo.box(26.0, 1.2, 5.0), m.get("panel"), bx(c2), 3.4, B_APRON_Z1 - 9.0)
		for dx in [-10.0, 10.0]:
			mesh(g, Geo.box(2.0, 3.4, 4.0), m.get("steel"), bx(c2) + dx, 1.7, B_APRON_Z1 - 9.0)
	return g


static func build_train_journey_scenery(base_x, base_z = 0.0, enemy_dz = JOURNEY_TRACK_DZ):
	Tex.ground_mode("s5j", "moving")
	var m = mats()
	var group = Grp.new()
	var near = []
	var mid = []
	var far = []
	var tunnel = []
	var sparks = []
	var near_n = 18.0
	var near_step = 84.0
	var span = near_n * near_step
	var left = base_x - span * 0.55
	var bed_z0 = minf(0.0, enemy_dz)
	var bed_z1 = maxf(0.0, enemy_dz)
	var bed_c = (bed_z0 + bed_z1) / 2.0
	var bed_half = (bed_z1 - bed_z0) / 2.0 + 17.0
	var row_far = bed_c - bed_half - 9.0
	var row_near = bed_c + bed_half + 9.0
	var fg0 = 84.0
	var cut_far = row_far - 3.0
	var cut_near = row_near + 3.0
	var ls_far = cut_far - 2.0
	var ls_near = fg0 - 2.0
	var field_far = -232.0
	var field_near = 118.0
	var rnd = func(i, n):
		var v = sin(i * 12.9898 + n * 78.233) * 43758.5453
		return v - floorf(v)
	var plant = func(p, kind, seed, x, y, z, sx, sy, sz):
		var o = Tex.tree_model(kind, seed)
		o.position = Vector3(x, y, z)
		o.scale = Vector3(sx, sy, sz)
		o.rotation.y = x * 0.37
		p.add(o)
	var tree_at = func(p, x, z, h, r = h * 0.4): return plant.call(p, "far", h, x, 0.0, z, h / 26.0, h / 26.0, h / 26.0)
	var palm_at = func(p, x, z, h): return plant.call(p, "palm", h, x, 0.0, z, h / 23.0, h / 23.0, h / 23.0)
	var bamboo_at = func(p, x, z, h): return plant.call(p, "bush", h, x, h * 0.46, z, h * 0.32, h * 0.6, h * 0.32)
	var w_panel = Tex.wall_mat(Palette.PAL.panel)
	var w_trim = Tex.trim_mat()
	var walls = [
		w_panel, Tex.wall_mat(Palette.PAL.concrete), Tex.wall_mat(shade(Palette.PAL.wood, 1.24)),
		Tex.wall_mat(shade(Palette.PAL.hazard, 0.82)), Tex.wall_mat(shade(Palette.PAL.concrete, 1.16)),
	]
	var wall_of = func(i, k): return walls[minf(walls.size() - 1.0, floorf(rnd.call(i, k + 40.0) * walls.size()))]
	var lit_row = func(p, x, y, z, w): return mesh(p, Geo.box(w, 1.1, 1.1), w_trim, x, y, z + 0.6, 0.0, 0.0, 0.0, false)
	var building_at = func(p, x, z, w, d, h, i, k):
		var mat = wall_of.call(i, k)
		var t = floorf(rnd.call(i, k + 60.0) * 5.0)
		if t == 0.0:
			mesh(p, Geo.box(w, h, d), mat, x, h / 2.0, z, 0.0, 0.0, 0.0, false)
			mesh(p, Geo.box(w * 0.66, h * 0.34, d * 0.66), mat, x, h + h * 0.17, z, 0.0, 0.0, 0.0, false)
			mesh(p, Geo.box(w * 0.26, 5.0, d * 0.26), m.get("steel"), x, h * 1.34 + 2.5, z, 0.0, 0.0, 0.0, false)
			mesh(p, Geo.cylinder(0.5, 0.5, 16.0, 4.0), m.get("steel"), x, h * 1.34 + 13.0, z, 0.0, 0.0, 0.0, false)
			lit_row.call(p, x, h * 0.72, z + d / 2.0, w * 0.7)
		elif t == 1.0:
			mesh(p, Geo.box(w * 1.3, h * 0.24, d * 1.2), m.get("concrete"), x, h * 0.12, z, 0.0, 0.0, 0.0, false)
			mesh(p, Geo.box(w * 0.8, h, d * 0.6), mat, x, h / 2.0 + h * 0.24, z, 0.0, 0.0, 0.0, false)
			lit_row.call(p, x, h * 1.12, z + d * 0.3, w * 0.6)
			lit_row.call(p, x, h * 0.62, z + d * 0.3, w * 0.6)
		elif t == 2.0:
			var uw = w / 3.0
			for u in 3:
				mesh(p, Geo.box(uw - 1.2, h * (0.7 + 0.2 * fmod(u + k, 2.0)), d), w_panel if u == 1.0 else mat, x - w / 2.0 + uw * (u + 0.5), h * (0.35 + 0.1 * fmod(u + k, 2.0)), z, 0.0, 0.0, 0.0, false)
			lit_row.call(p, x, h * 0.5, z + d / 2.0, w * 0.8)
		elif t == 3.0:
			mesh(p, Geo.box(w, h * 0.62, d), mat, x, h * 0.31, z, 0.0, 0.0, 0.0, false)
			mesh(p, Geo.cone(w * 0.62, h * 0.3, 4.0), m.get("body"), x, h * 0.62 + h * 0.15, z, 0.0, PI / 4.0, 0.0, false)
			mesh(p, Geo.box(w * 0.4, h * 0.4, 0.8), m.get("ink"), x, h * 0.2, z + d / 2.0 + 0.4, 0.0, 0.0, 0.0, false)
		else:
			mesh(p, Geo.box(w, h, d), mat, x, h / 2.0, z, 0.0, 0.0, 0.0, false)
			mesh(p, Geo.box(w * 0.3, 3.0, d * 0.3), m.get("steel"), x + w * 0.22, h + 1.5, z, 0.0, 0.0, 0.0, false)
			mesh(p, Geo.cylinder(3.2, 3.2, 5.0, 8.0), m.get("panel"), x + w * 0.22, h + 5.5, z, 0.0, 0.0, 0.0, false)
			lit_row.call(p, x, h * 0.55, z + d / 2.0, w * 0.7)
	var house_at = func(p, x, z, w, h, wall, roof):
		mesh(p, Geo.box(w, h, w * 0.8), wall, x, h / 2.0, z, 0.0, 0.0, 0.0, false)
		mesh(p, Geo.cone(w * 0.78, h * 0.62, 4.0), roof, x, h + h * 0.31, z, 0.0, PI / 4.0, 0.0, false)
	var pole_at = func(p, x, z, h, head):
		mesh(p, Geo.cylinder(0.7, 0.9, h, 6.0), m.get("steel"), x, h / 2.0, z, 0.0, 0.0, 0.0, false)
		mesh(p, Geo.box(0.6, 0.6, 11.0), m.get("steel"), x, h - 2.5, z, 0.0, 0.0, 0.0, false)
		if head:
			mesh(p, Geo.box(1.6, 1.6, 1.6), m.get("amber"), x, h - 0.6, z, 0.0, 0.0, 0.0, false)
	var fence_run = func(p, z, l, posts):
		for y in [3.4, 6.2]:
			mesh(p, Geo.box(l, 0.35, 0.35), m.get("steel"), 0.0, y, z, 0.0, 0.0, 0.0, false)
		for k in Kit.count(posts):
			mesh(p, Geo.box(0.7, 7.0, 0.7), m.get("steel"), -l / 2.0 + (k + 0.5) * (float(l) / posts), 3.5, z, 0.0, 0.0, 0.0, false)
	for i in Kit.count(near_n):
		var g = Grp.new()
		var l = near_step
		var main_g = Grp.new()
		var fg_g = Grp.new()
		for _e1 in [[field_far, cut_far], [cut_near, field_near]]:
			var z0 = _e1[0]
			var z1 = _e1[1]
			var d = z1 - z0
			var zc = (z0 + z1) / 2.0
			mesh(main_g, Geo.box(l, 5.4, d), m.get("earth"), 0.0, -3.9, zc, 0.0, 0.0, 0.0, false)
			mesh(main_g, Geo.box(l, 1.2, d), m.get("grass"), 0.0, -0.6, zc, 0.0, 0.0, 0.0, false)
		var patch_at = func(p, px, pz, w, d): return mesh(p, Geo.box(w, 1.4, d), m.get("earth"), px, -0.4, pz, 0.0, 0.0, 0.0, false)
		var patch = func(px, pz, w, d): return patch_at.call(main_g, px, pz, w, d)
		patch.call((rnd.call(i, 30.0) - 0.5) * l * 0.5, -96.0 - rnd.call(i, 31.0) * 54.0, 34.0 + rnd.call(i, 32.0) * 26.0, 30.0)
		if fmod(i, 2.0):
			patch.call((rnd.call(i, 33.0) - 0.5) * l * 0.6, -156.0 - rnd.call(i, 34.0) * 46.0, 44.0, 34.0)
		if fmod(i, 3.0) == 1.0:
			patch_at.call(fg_g, l * 0.2, fg0 + 15.0, 30.0, 18.0)
		mesh(main_g, Geo.box(l, 0.8, bed_half * 2.0 + 6.0), m.get("earth"), 0.0, -5.6, bed_c)
		for s in [-1.0, 1.0]:
			mesh(main_g, Geo.box(l, 1.4, 12.0), m.get("ballast"), 0.0, -5.3, bed_c + s * (bed_half + 3.0), 0.0, 0.0, 0.0, false)
			mesh(main_g, Geo.box(l, 0.8, 3.4), m.get("ink"), 0.0, -6.2, bed_c + s * (bed_half + 10.0), 0.0, 0.0, 0.0, false)
		for tz in [0.0, enemy_dz]:
			for rz in [-TRAIN_GAUGE_HALF, TRAIN_GAUGE_HALF]:
				mesh(main_g, Geo.box(l + 2.0, 1.1, 1.8), m.get("steel"), 0.0, -4.7, tz + rz)
			for k in 9:
				mesh(main_g, Geo.box(4.6, 0.9, TRAIN_GAUGE_HALF * 2.0 + 7.0), m.get("ink"), -l / 2.0 + (k + 0.5) * (l / 9.0), -5.15, tz, 0.0, 0.0, 0.0, false)
		mesh(main_g, Geo.box(l, 2.2, 3.2), m.get("ballast"), 0.0, -4.2, row_far + 4.0, 0.0, 0.0, 0.0, false)
		fence_run.call(main_g, ls_far, l, 4.0)
		fence_run.call(fg_g, ls_near, l, 4.0)
		pole_at.call(main_g, -l * 0.28, ls_far - 1.0, 26.0 + fmod(i, 3.0) * 4.0, fmod(i, 2.0) == 0.0)
		if fmod(i, 2.0):
			pole_at.call(fg_g, l * 0.3, ls_near + 3.0, 20.0, false)
		if fmod(i, 3.0) == 0.0:
			mesh(main_g, Geo.box(1.2, 6.0, 1.2), m.get("white"), l * 0.1, 3.0, ls_far + 1.5, 0.0, 0.0, 0.0, false)
			mesh(main_g, Geo.box(0.6, 3.0, 5.0), m.get("white"), l * 0.1, 6.5, ls_far + 1.5, 0.0, 0.0, 0.0, false)
		if fmod(i, 4.0) == 1.0:
			mesh(main_g, Geo.box(7.0, 8.0, 5.0), m.get("body"), -l * 0.34, 4.0, ls_far - 3.0, 0.0, 0.0, 0.0, false)
			mesh(main_g, Geo.box(8.0, 1.0, 6.0), m.get("ink"), -l * 0.34, 8.4, ls_far - 3.0, 0.0, 0.0, 0.0, false)
		if fmod(i, 5.0) == 2.0:
			mesh(main_g, Geo.cylinder(0.8, 1.1, 30.0, 6.0), m.get("steel"), l * 0.36, 15.0, ls_far, 0.0, 0.0, 0.0, false)
			mesh(main_g, Geo.box(2.6, 9.0, 3.0), m.get("ink"), l * 0.36, 27.0, ls_far + 1.4, 0.0, 0.0, 0.0, false)
			mesh(main_g, Geo.box(1.0, 1.6, 1.6), m.get("amber"), l * 0.36, 29.4, ls_far + 3.0, 0.0, 0.0, 0.0, false)
		if fmod(i, 6.0) == 4.0:
			mesh(main_g, Geo.cone(7.0, 6.0, 6.0), m.get("ballast"), -l * 0.1, 3.0, ls_far + 1.5, 0.0, 0.0, 0.0, false)
		var fz = fg0 + rnd.call(i, 1.0) * 10.0
		match fmod(i, 4.0):
			0.0:
				tree_at.call(fg_g, -l * 0.2, fz + 2.0, 26.0 + rnd.call(i, 2.0) * 10.0)
				palm_at.call(fg_g, l * 0.22, fz + 9.0, 22.0)
			1.0:
				mesh(fg_g, Geo.box(30.0, 8.0, 12.0), m.get("panel"), 0.0, 4.0, fz + 5.0, 0.0, 0.0, 0.0, false)
				tree_at.call(fg_g, l * 0.3, fz + 11.0, 22.0)
			2.0:
				house_at.call(fg_g, l * 0.05, fz + 7.0, 20.0, 13.0, m.get("panel"), m.get("earth"))
			_:
				for k in 3:
					plant.call(fg_g, "bush", k, -l * 0.3 + k * 24.0, 3.4, fz + 3.0 + fmod(k, 2.0) * 5.0, 6.0, 5.0, 6.0)
		g.position = Vector3(left + i * near_step, 0.0, base_z)
		var main_w = Batch.merge_object_in_place(main_g)
		var fg_w = Batch.merge_object_in_place(fg_g)
		g.add(main_w)
		g.add(fg_w)
		g.user_data.mainG = main_w
		g.user_data.fgG = fg_w
		group.add(g)
		near.append(g)
	var mid_n = 18.0
	for i in Kit.count(mid_n):
		var g = Grp.new()
		var city_g = Grp.new()
		for k in 3:
			var h = 22.0 + rnd.call(i, k) * 20.0
			building_at.call(city_g, -30.0 + k * 30.0, -90.0 - rnd.call(i, k + 3.0) * 10.0, 26.0, 22.0, h, i, k)
		for k in 2:
			var h = 54.0 + rnd.call(i, k + 6.0) * 46.0
			building_at.call(city_g, -22.0 + k * 46.0, -124.0 - rnd.call(i, k + 8.0) * 16.0, 40.0, 34.0, h, i, k + 5.0)
		building_at.call(city_g, (rnd.call(i, 10.0) - 0.5) * 50.0, -160.0 - rnd.call(i, 11.0) * 24.0, 44.0, 44.0, 120.0 + rnd.call(i, 12.0) * 90.0, i, 9.0)
		mesh(city_g, Geo.box(near_step, 7.0, 1.6), m.get("ballast"), 0.0, 3.5, -76.0, 0.0, 0.0, 0.0, false)
		if fmod(i, 2.0):
			palm_at.call(city_g, -40.0, -84.0, 24.0)
		city_g = Batch.merge_object_in_place(city_g)
		g.add(city_g)
		g.user_data.cityG = city_g
		var hill_g = Grp.new()
		for k in 4:
			var w = 72.0 - k * 8.0
			var y = 1.5 + k * 5.5
			mesh(hill_g, Geo.box(w, y + 3.0, 26.0), m.get("earth"), (rnd.call(i, k + 14.0) - 0.5) * 8.0, (y + 3.0) / 2.0, -88.0 - k * 22.0, 0.0, 0.0, 0.0, false)
			mesh(hill_g, Geo.box(w - 8.0, 1.2, 20.0), m.get("leaf"), (rnd.call(i, k + 14.0) - 0.5) * 8.0, y + 3.0, -88.0 - k * 22.0, 0.0, 0.0, 0.0, false)
		for k in 4:
			tree_at.call(hill_g, -44.0 + k * 30.0 + rnd.call(i, k + 18.0) * 12.0, -100.0 - rnd.call(i, k + 22.0) * 62.0, 26.0 + rnd.call(i, k + 26.0) * 22.0)
		bamboo_at.call(hill_g, -52.0, -86.0, 24.0)
		if fmod(i, 2.0):
			house_at.call(hill_g, 34.0, -118.0, 18.0, 11.0, m.get("panel"), m.get("earth"))
		if fmod(i, 3.0) == 1.0:
			mesh(hill_g, Geo.cone(26.0, 46.0, 6.0), m.get("earth"), -18.0, 23.0, -176.0, 0.0, 0.0, 0.0, false)
		mesh(hill_g, Geo.box(near_step, 5.0, 8.0), m.get("ballast"), 0.0, 2.5, -78.0, 0.0, 0.0, 0.0, false)
		hill_g = Batch.merge_object_in_place(hill_g)
		g.add(hill_g)
		g.user_data.hillG = hill_g
		g.position = Vector3(left + (i + 0.5) * near_step, 0.0, base_z)
		group.add(g)
		mid.append(g)
	var far_span = span * 1.15
	var far_n = 12.0
	var far_step = far_span / far_n
	for i in Kit.count(far_n):
		var g = Grp.new()
		var ridge_g = Grp.new()
		for k in 3:
			mesh(ridge_g, Geo.cone(105.0 + rnd.call(i, k) * 70.0, 130.0 + rnd.call(i, k + 3.0) * 120.0, 7.0), m.get("leaf"), (k - 1.0) * (130.0 + rnd.call(i, k + 6.0) * 60.0), 40.0, -22.0 + k * 22.0, 0.0, 0.0, 0.0, false)
		ridge_g = Batch.merge_object_in_place(ridge_g)
		g.add(ridge_g)
		g.user_data.ridgeG = ridge_g
		var sky_g = Grp.new()
		var sky_mats = [walls[1], w_panel, walls[2], walls[4]]
		for k in 5:
			var h = 130.0 + rnd.call(i, k + 9.0) * 240.0
			var bx2 = (k - 2.0) * (62.0 + rnd.call(i, k + 17.0) * 20.0)
			var bz2 = -16.0 + rnd.call(i, k + 21.0) * 34.0
			var w = 40.0 + rnd.call(i, k + 13.0) * 34.0
			mesh(sky_g, Geo.box(w, h, 44.0), sky_mats[fmod(floorf(rnd.call(i, k + 31.0) * sky_mats.size()), sky_mats.size())], bx2, h / 2.0, bz2, 0.0, 0.0, 0.0, false)
			if rnd.call(i, k + 35.0) > 0.45:
				mesh(sky_g, Geo.box(w * 0.5, 18.0 + rnd.call(i, k + 39.0) * 26.0, 26.0), m.get("body"), bx2, h + 9.0 + rnd.call(i, k + 39.0) * 13.0, bz2, 0.0, 0.0, 0.0, false)
			else:
				mesh(sky_g, Geo.cylinder(0.9, 0.9, 26.0, 4.0), m.get("steel"), bx2, h + 13.0, bz2, 0.0, 0.0, 0.0, false)
			if fmod(k, 2.0):
				mesh(sky_g, Geo.box(22.0, 1.4, 1.4), m.get("amber"), bx2, h * 0.8, bz2 + 23.0, 0.0, 0.0, 0.0, false)
		sky_g = Batch.merge_object_in_place(sky_g)
		g.add(sky_g)
		g.user_data.skyG = sky_g
		g.position = Vector3(base_x - far_span * 0.55 + i * far_step, -22.0, base_z - 196.0)
		group.add(g)
		far.append(g)
	for i in 12:
		var g = Grp.new()
		var tz = (bed_z0 + bed_z1) / 2.0
		var thw = (bed_z1 - bed_z0) / 2.0 + 24.0
		mesh(g, Geo.box(3.0, 34.0, 4.0), m.get("ink"), 0.0, 12.0, tz - thw)
		mesh(g, Geo.box(3.0, 34.0, 4.0), m.get("ink"), 0.0, 12.0, tz + thw)
		mesh(g, Geo.box(3.0, 4.0, thw * 2.0 + 4.0), m.get("ink"), 0.0, 29.0, tz)
		mesh(g, Geo.box(1.0, 1.0, 22.0), m.get("amber"), 0.0, 22.0, tz, 0.0, 0.0, 0.0, false)
		g.position = Vector3(base_x - 450.0 + i * 92.0, 0.0, base_z)
		group.add(g)
		tunnel.append(g)
	for i in 12:
		var s = mesh(group, Geo.box(0.45, 0.45, 4.0 + fmod(i, 3.0)), m.get("amber"), base_x - 150.0 + i * 29.0, -3.4, base_z + (1.0 if fmod(i, 2.0) else -1.0) * (TRAIN_GAUGE_HALF + 2.0), 0.0, 0.0, (1.0 if fmod(i, 2.0) else -1.0) * 0.35, false)
		s.visible = false
		sparks.append(s)
	var arrival = build_bandung_terminal(m)
	arrival.position = Vector3(base_x, 0.0, base_z)
	group.add(arrival)
	var journey = {
		group = group, baseX = base_x, baseZ = base_z, near = near, mid = mid, far = far, tunnel = tunnel,
		sparks = sparks, arrival = arrival, span = span, active = false, speed = 0.0, routeK = 0.0,
		wraps = 0.0, phase = "depot", act = "city", blend = 0.0, arrivalDx = 0.0, roadOn = false,
	}
	set_all_acts(journey, "city")
	return journey


static func wrap_(items, base_x, span, dx, state, mul = 1.0, on_wrap = null):
	var left = base_x - span * 0.55
	var right = base_x + span * 0.45
	for g in items:
		g.position.x -= dx * mul
		var wrapped = false
		while g.position.x < left:
			g.position.x += span
			state.wraps += 1.0
			wrapped = true
		while g.position.x > right:
			g.position.x -= span
		if wrapped and on_wrap:
			on_wrap.call(g)


static func other_act(act):
	return "hill" if act == "city" else "city"


static func apply_fg(journey, g):
	if g.user_data.get("fgG"):
		g.user_data.fgG.visible = not journey.get("roadOn")


static func apply_act(g):
	var city = g.user_data.get("act") == "city"
	if g.user_data.get("cityG"):
		g.user_data.cityG.visible = Kit.truthy(city)
	if g.user_data.get("hillG"):
		g.user_data.hillG.visible = not city
	if g.user_data.get("skyG"):
		g.user_data.skyG.visible = Kit.truthy(city)
	if g.user_data.get("ridgeG"):
		g.user_data.ridgeG.visible = not city


static func adopt_act(journey, g):
	g.user_data.act = journey.get("act")
	apply_act(g)


static func set_journey_foreground(journey, on):
	if not journey:
		return
	journey.roadOn = not on
	for g in journey.get("near"):
		if g.position.x - journey.get("baseX") > SCENERY_OFFSCREEN_AHEAD:
			apply_fg(journey, g)


static func relayout_ahead(journey):
	var set_ = func(g, act):
		g.user_data.act = act
		apply_act(g)
	var old = other_act(journey.get("act"))
	var ahead = Kit.sort(journey.get("mid").filter(func(g): return g.position.x - journey.get("baseX") > SCENERY_OFFSCREEN_AHEAD), func(a, b): return a.position.x - b.position.x)
	journey.blend = 0.0
	for k in ahead.size():
		var keep_old = k < BLEND_PATTERN.size() and not Kit.at(BLEND_PATTERN, k)
		if keep_old:
			journey.blend += 1.0
		set_.call(ahead[k], old if keep_old else journey.get("act"))
	for g in journey.get("far"):
		if g.position.x - journey.get("baseX") > SCENERY_OFFSCREEN_AHEAD:
			set_.call(g, journey.get("act"))


static func set_all_acts(journey, act):
	journey.act = act
	journey.blend = 0.0
	for g in journey.get("mid"):
		g.user_data.act = act
		apply_act(g)
	for g in journey.get("far"):
		g.user_data.act = act
		apply_act(g)


static func reset_journey_scenery(journey):
	if not journey:
		return
	journey.active = false
	journey.speed = 0.0
	journey.routeK = 0.0
	journey.wraps = 0.0
	journey.phase = "depot"
	set_all_acts(journey, "city")
	journey.group.visible = false
	for g in journey.get("tunnel"):
		g.visible = false
	for s in journey.get("sparks"):
		s.visible = false
	journey.arrival.visible = false
	journey.arrivalDx = 0.0
	journey.roadOn = false
	for g in journey.get("near"):
		apply_fg(journey, g)
	journey.arrival.position = Vector3(journey.get("baseX"), 0.0, journey.get("baseZ"))


static func dock_arrival_terminal(journey, dist):
	if journey:
		journey.arrivalDx = maxf(0.0, Kit.or_(dist, 0.0))


static func update_journey_scenery(journey, dt, speed, route_k, mountain_k = 0.3):
	if not journey:
		return
	journey.active = speed > 0.01
	journey.speed = maxf(0.0, speed)
	journey.routeK = maxf(0.0, minf(1.0, route_k))
	journey.group.visible = journey.get("active") or journey.get("routeK", NAN) > 0.0
	if not journey.get("group").visible:
		return
	var dx = journey.get("speed") * dt
	wrap_(journey.get("near"), journey.get("baseX"), journey.get("span"), dx, journey, 1.0, func(g = null): return apply_fg(journey, g))
	wrap_(journey.get("mid"), journey.get("baseX"), journey.get("span"), dx, journey, 0.62, func(g = null): return adopt_act(journey, g))
	wrap_(journey.get("far"), journey.get("baseX"), journey.get("span") * 1.15, dx, journey, 0.4, func(g = null): return adopt_act(journey, g))
	var mk = maxf(0.0, minf(1.0, mountain_k))
	var tunnel_k = mk + (1.0 - mk) * 0.55
	journey.phase = "city" if journey.get("routeK", NAN) < mk else "mountains" if journey.get("routeK", NAN) < tunnel_k else "tunnel" if journey.get("routeK", NAN) < tunnel_k + 0.1 else "mountains" if journey.get("routeK", NAN) < 0.9 else "bandung"
	var target = "city" if journey.get("phase") == "city" or journey.get("phase") == "bandung" else "hill"
	if journey.get("act") != target:
		journey.act = target
		relayout_ahead(journey)
	for g in journey.get("mid"):
		g.visible = journey.get("phase") != "tunnel"
	var in_tunnel = journey.get("phase") == "tunnel"
	for g in journey.get("tunnel"):
		g.visible = Kit.truthy(in_tunnel)
	if in_tunnel:
		wrap_(journey.get("tunnel"), journey.get("baseX"), 1104.0, dx, journey, 1.0)
	if journey.get("arrivalDx", NAN) > 0.0:
		journey.arrivalDx = maxf(0.0, journey.get("arrivalDx") - dx)
	journey.arrival.position.x = journey.get("baseX") + Kit.or_(journey.get("arrivalDx"), 0.0)
	journey.arrival.visible = journey.get("routeK", NAN) >= 0.995 and (journey.get("arrivalDx", NAN) > 0.0 or speed < 75.0)
	var braking = journey.get("routeK", NAN) >= 0.9 and speed < 75.0 and speed > 2.0
	for i in Kit.len_of(journey.get("sparks")):
		var s = journey.get("sparks")[i]
		s.visible = braking and fmod(floorf(journey.get("routeK") * 1000.0) + i, 3.0) != 0.0
		if s.visible:
			s.position.x = journey.get("baseX") - 150.0 + i * 29.0 - fmod(journey.get("routeK") * 1900.0 + i * 13.0, 24.0)
			s.scale.x = 0.65 + fmod(i * 7.0, 5.0) * 0.14


static func highway_lane_offset(i):
	return (maxf(0.0, minf(HIGHWAY_LANES - 1.0, Kit.i32(i))) - (HIGHWAY_LANES - 1.0) / 2.0) * HIGHWAY_LANE_W


static func build_journey_highway(base_x, base_z = 0.0):
	Tex.ground_mode("s5h", "moving")
	var m = mats()
	var group = Grp.new()
	var modules = []
	var l = HIGHWAY_MODULE_LEN
	var hw = HIGHWAY_HALF_W
	var span = HIGHWAY_MODULES * l
	var rail_z = -(hw + 6.0)
	var lamp_z = -(hw + 12.0)
	for i in Kit.count(HIGHWAY_MODULES):
		var g = Grp.new()
		mesh(g, Geo.box(l + 6.0, 0.5, hw * 2.0 + 22.0), m.get("earth"), 0.0, -0.65, 0.0, 0.0, 0.0, 0.0, false)
		mesh(g, Geo.box(l, 0.7, hw * 2.0), m.get("ink"), 0.0, -0.25, 0.0, 0.0, 0.0, 0.0, false)
		mesh(g, Geo.box(l * 0.42, 0.12, 0.75), m.get("white"), 0.0, 0.2, 0.0, 0.0, 0.0, 0.0, false)
		mesh(g, Geo.box(l + 1.2, 0.9, 0.6), m.get("steel"), 0.0, 4.6, rail_z, 0.0, 0.0, 0.0, false)
		for x in [-l / 4.0, l / 4.0]:
			mesh(g, Geo.box(0.7, 6.2, 0.7), m.get("steel"), x, 2.4, rail_z, 0.0, 0.0, 0.0, false)
		if fmod(i, 4.0) == 0.0:
			mesh(g, Geo.box(1.5, 22.0, 1.5), m.get("steel"), 0.0, 11.0, lamp_z, 0.0, 0.0, 0.0, false)
			mesh(g, Geo.box(3.4, 1.1, 3.4), m.get("amber"), 0.0, 22.0, lamp_z, 0.0, 0.0, 0.0, false)
		g.position = Vector3(base_x - span * 0.55 + i * l, 0.0, base_z)
		g.visible = false
		group.add(g)
		modules.append(g)
	group.visible = false
	return {
		group = group, baseX = base_x, baseZ = base_z, modules = modules, span = span, active = false,
		travel = 0.0, offset = 0.0, slope = 0.0,
	}


static func reset_journey_highway(highway):
	if not highway:
		return
	highway.active = false
	highway.travel = 0.0
	highway.offset = 0.0
	highway.slope = 0.0
	highway.group.visible = false
	for i in highway.get("modules").size():
		var g = highway.get("modules")[i]
		g.position.x = highway.get("baseX") - highway.get("span") * 0.55 + i * HIGHWAY_MODULE_LEN
		g.position.z = highway.get("baseZ")
		g.rotation.y = 0.0
		g.scale.x = 1.0
		g.visible = false


static func update_journey_highway(highway, dt, speed, active, offset_for_x):
	if not highway:
		return
	highway.active = not (not active)
	highway.group.visible = Kit.truthy(highway.get("active"))
	if not highway.get("active"):
		return
	highway.travel += maxf(0.0, speed) * dt
	var left = highway.get("baseX") - highway.get("span") * 0.55
	var right = highway.get("baseX") + highway.get("span") * 0.45
	var dx = maxf(0.0, speed) * dt
	for g in highway.get("modules"):
		g.position.x -= dx
		while g.position.x < left:
			g.position.x += highway.get("span")
		while g.position.x > right:
			g.position.x -= highway.get("span")
		var x = g.position.x
		var m = (offset_for_x.call(x + HW_SLOPE_H) - offset_for_x.call(x - HW_SLOPE_H)) / (2.0 * HW_SLOPE_H)
		g.position.z = highway.get("baseZ") + offset_for_x.call(x)
		g.rotation.y = -atan(m)
		g.scale.x = sqrt(1.0 + m * m)
		g.visible = true
	highway.offset = offset_for_x.call(highway.get("baseX"))
	highway.slope = (offset_for_x.call(highway.get("baseX") + HW_SLOPE_H) - offset_for_x.call(highway.get("baseX") - HW_SLOPE_H)) / (2.0 * HW_SLOPE_H)
