extends RefCounted

# port dari src/scenes/campaign/stages/stage8/scenery.js

const Batch = preload("res://src/game/engine/batch.gd")
const Geo = preload("res://src/game/engine/geo.gd")
const Grp = preload("res://src/game/engine/grp.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Msh = preload("res://src/game/engine/msh.gd")
const Mtl = preload("res://src/game/engine/mtl.gd")
const Palette = preload("res://src/game/engine/palette_.gd")
const Tex = preload("res://src/game/engine/tex.gd")

const SPAN := 1680.0
const NEAR_N := 12.0
const NEAR_STEP := SPAN / NEAR_N
const MID_N := 10.0
const MID_STEP := SPAN / MID_N
const FAR_N := 7.0
const FAR_STEP := SPAN / FAR_N
const POOL_BIAS := 0.16
const VERGE := 74.0
const GROUND_IN := 66.0
const BACK0 := -86.0
const BACK_NEAR_END := -205.0
const MID_Z0 := -190.0
const MID_Z1 := -345.0
const FAR_Z0 := -335.0
const FAR_Z1 := -520.0
const FG_END := 205.0
const FAR_END := -860.0
const FG0 := 86.0
const FG1 := 158.0
const HAZE_Z := -560.0
const S8_SCENERY_AHEAD := 900.0
const BLEND_PATTERN := [0.0, 1.0, 0.0, 1.0, 1.0, 0.0, 1.0, 1.0]


static func other_act(act):
	return "rice" if act == "city" else "city"


static func hash1(n):
	var x = Kit.imul(Kit.bxor(n, 0x9e3779b9), 0x85ebca6b)
	x = Kit.bxor(x, Kit.ushr(x, 13.0))
	x = Kit.imul(x, 0xc2b2ae35)
	x = Kit.bxor(x, Kit.ushr(x, 16.0))
	return Kit.u32(x) / 4294967296.0


static func rnd(seed, k):
	return hash1(seed * 7919.0 + k * 337.0 + 11.0)


static func rr(seed, k, a, b):
	return a + (b - a) * rnd(seed, k)


static func ri(seed, k, a, b):
	return a + floorf(rnd(seed, k) * (b - a + 1.0))


static func pick(seed, k, arr):
	return arr[minf(Kit.len_of(arr) - 1.0, floorf(rnd(seed, k) * Kit.len_of(arr)))]


static func shade(hex, f):
	var r = minf(255.0, floorf(Kit.band(Kit.shr(hex, 16.0), 255.0) * f + 0.5))
	var g = minf(255.0, floorf(Kit.band(Kit.shr(hex, 8.0), 255.0) * f + 0.5))
	var b = minf(255.0, floorf(Kit.band(hex, 255.0) * f + 0.5))
	return Kit.bor(Kit.bor(Kit.shl(r, 16.0), Kit.shl(g, 8.0)), b)


static func stage8_scenery_materials():
	var lam = func(color, extra = null): return Mtl.lambert(Kit.merge([{color = color}, extra]))
	return {
		earth = lam.call(Palette.PAL.wood), earthDark = lam.call(shade(Palette.PAL.wood, 0.62)),
		grass = lam.call(shade(Palette.PAL.leaf, 0.72)), leaf = lam.call(Palette.PAL.leaf),
		water = lam.call(Palette.PAL.techDim), asphalt = lam.call(Palette.PAL.rubber),
		concrete = lam.call(Palette.PAL.concrete), panel = lam.call(Palette.PAL.panel),
		wallTan = lam.call(shade(Palette.PAL.wood, 1.26)), genteng = lam.call(Palette.PAL.hazard),
		deck = lam.call(Palette.PAL.gunmetal), metal = lam.call(Palette.PAL.steel), lit = Tex.trim_mat(),
		pane = lam.call(Palette.PAL.screenBg), bPanel = Tex.wall_mat(Palette.PAL.panel),
		bTan = Tex.wall_mat(shade(Palette.PAL.wood, 1.26)), bConcrete = Tex.wall_mat(Palette.PAL.concrete),
		lamp = lam.call(Palette.PAL.amber, {emissive = Palette.PAL.amber, emissiveIntensity = Palette.EMISSIVE_MAX * 0.86}),
	}


static func bx(put, mat, sx, sy, sz, x, y, z, yaw = 0.0):
	var o = Msh.new(Geo.box(sx, sy, sz), mat)
	o.position = Vector3(x, y, z)
	if yaw:
		o.rotation.y = yaw
	o.cast_shadow = false
	o.receive_shadow = false
	put.call(o)
	return o


static func cyl(put, mat, rt, rb, h, seg, x, y, z):
	var o = Msh.new(Geo.cylinder(rt, rb, h, seg), mat)
	o.position = Vector3(x, y, z)
	o.cast_shadow = false
	o.receive_shadow = false
	put.call(o)
	return o


static func cone(put, mat, r, h, seg, x, y, z):
	var o = Msh.new(Geo.cone(r, h, seg), mat)
	o.position = Vector3(x, y, z)
	o.cast_shadow = false
	o.receive_shadow = false
	put.call(o)
	return o


static func hip_roof(put, mat, w, d, h, x, y_base, z):
	var g = Geo.cone(0.70711, h, 4.0).rotate_y(PI / 4.0)
	var o = Msh.new(g, mat)
	o.scale = Vector3(w, 1.0, d)
	o.position = Vector3(x, y_base + h / 2.0, z)
	o.cast_shadow = false
	o.receive_shadow = false
	put.call(o)
	return o


static func palm(put, m, x, gy, z, h):
	var o = Tex.tree_model("palm", h)
	o.position = Vector3(x, gy, z)
	o.scale = Vector3.ONE * (h / 23.0)
	o.rotation.y = x * 0.37
	put.call(o)


static func tree(put, m, x, gy, z, h):
	var o = Tex.tree_model("far", h)
	o.position = Vector3(x, gy, z)
	o.scale = Vector3.ONE * (h / 26.0)
	o.rotation.y = x * 0.37
	put.call(o)


static func banana(put, m, x, gy, z, h):
	var o = Tex.tree_model("palm", h + 1.0)
	o.position = Vector3(x, gy, z)
	o.scale = Vector3(h / 19.0, h / 34.0, h / 19.0)
	o.rotation.y = x * 0.37
	put.call(o)


static func bamboo(put, m, x, gy, z, h):
	var o = Tex.tree_model("bush", h)
	o.position = Vector3(x, gy + h * 0.46, z)
	o.scale = Vector3(h * 0.32, h * 0.6, h * 0.32)
	put.call(o)


static func bush(put, m, x, gy, z, r):
	var o = Tex.tree_model("bush", x)
	o.position = Vector3(x, gy + r * 0.55, z)
	o.scale = Vector3(r * 1.15, r * 0.95, r * 1.15)
	o.rotation.y = x
	put.call(o)


static func lit_band(put, m, x, y, z, w):
	bx(put, m.get("lit"), w, 2.2, 1.1, x, y, z + 0.7)


static func house(put, m, x, gy, z, w, d, h, wall, roof):
	bx(put, wall, w, h, d, x, gy + h / 2.0, z)
	hip_roof(put, roof, w * 1.16, d * 1.2, h * 0.6, x, gy + h, z)


static func ruko(put, m, x, gy, z, w, d, h, seed, k):
	var uw = w / 3.0
	for u in 3:
		var uh = h * (0.82 + 0.18 * fmod(u + k, 2.0))
		bx(put, pick(seed, k + u * 3.0, [m.get("bPanel"), m.get("bTan"), m.get("bConcrete")]), uw - 2.0, uh, d, x - w / 2.0 + uw * (u + 0.5), gy + uh / 2.0, z)
		lit_band(put, m, x - w / 2.0 + uw * (u + 0.5), gy + uh * 0.62, z + d / 2.0, uw * 0.62)
	bx(put, m.get("deck"), w + 3.0, 1.6, 5.0, x, gy + h * 0.3, z + d / 2.0 + 2.0)
	bx(put, m.get("lit"), w * 0.86, 2.6, 1.0, x, gy + h * 0.16, z + d / 2.0 + 0.6)


static func block(put, m, x, gy, z, w, d, h, seed, k):
	var wall = pick(seed, k, [m.get("bPanel"), m.get("bConcrete"), m.get("bTan")])
	bx(put, wall, w, h, d, x, gy + h / 2.0, z)
	bx(put, wall, w * 0.62, h * 0.22, d * 0.66, x, gy + h + h * 0.11, z)
	for f in range(1, 4):
		lit_band(put, m, x, gy + h * (0.22 * f + 0.1), z + d / 2.0, w * 0.74)
	bx(put, m.get("metal"), w * 0.26, 4.0, d * 0.26, x + w * 0.22, gy + h + h * 0.22 + 2.0, z)
	cyl(put, m.get("metal"), 0.6, 0.6, h * 0.16, 4.0, x - w * 0.22, gy + h + h * 0.22 + h * 0.08, z)


static func warehouse(put, m, x, gy, z, w, d, h):
	bx(put, m.get("concrete"), w, h, d, x, gy + h / 2.0, z)
	hip_roof(put, m.get("genteng"), w * 1.08, d * 1.14, h * 0.46, x, gy + h, z)
	bx(put, m.get("deck"), w * 0.34, h * 0.72, 1.2, x, gy + h * 0.36, z + d / 2.0 + 0.6)


static func market_shed(put, m, x, gy, z, w, d, h):
	for k in 4:
		cyl(put, m.get("metal"), 1.2, 1.2, h, 6.0, x - w / 2.0 + (k + 0.5) * (w / 4.0), gy + h / 2.0, z)
	bx(put, m.get("deck"), w + 4.0, 2.4, d + 4.0, x, gy + h + 1.2, z)
	for k in 3:
		bx(put, pick(k, 2.0, [m.get("panel"), m.get("wallTan"), m.get("concrete")]), w / 4.0, h * 0.52, d * 0.5, x - w / 2.0 + (k + 0.8) * (w / 4.0), gy + h * 0.26, z)
	bx(put, m.get("lit"), w * 0.8, 1.4, 1.0, x, gy + h * 0.78, z + d / 2.0 + 1.0)


static func mosque(put, m, x, gy, z, s):
	bx(put, m.get("panel"), s * 2.2, s * 0.9, s * 1.8, x, gy + s * 0.45, z)
	var dm = Msh.new(Geo.sphere(s * 0.68, 10.0, 6.0, 0.0, PI * 2.0, 0.0, PI / 2.0), m.get("deck"))
	dm.position = Vector3(x, gy + s * 0.9, z)
	dm.cast_shadow = false
	dm.receive_shadow = false
	put.call(dm)
	cyl(put, m.get("panel"), s * 0.22, s * 0.26, s * 2.4, 6.0, x + s * 1.4, gy + s * 1.2, z)
	cone(put, m.get("deck"), s * 0.32, s * 0.5, 6.0, x + s * 1.4, gy + s * 2.6, z)


static func parked_car(put, m, x, gy, z, seed, k):
	var body = pick(seed, k, [m.get("deck"), m.get("metal"), m.get("panel"), m.get("leaf"), m.get("genteng")])
	var van = rnd(seed, k + 1.0) < 0.34
	var len_ = 22.0 if van else 18.0
	bx(put, body, len_, 5.0, 8.0, x, gy + 3.0, z)
	bx(put, body if van else m.get("pane"), len_ * 0.48, 4.0, 7.4, x + 1.0, gy + 7.4, z)
	bx(put, m.get("asphalt"), len_ * 0.94, 1.6, 8.6, x, gy + 1.0, z)


static func street_lamp(put, m, x, gy, z, arm):
	cyl(put, m.get("metal"), 0.7, 1.0, 34.0, 6.0, x, gy + 17.0, z)
	bx(put, m.get("metal"), 0.8, 0.8, 9.0, x, gy + 33.0, z + arm * 4.5)
	bx(put, m.get("lamp"), 3.4, 1.0, 2.0, x, gy + 32.4, z + arm * 8.6)


static func power_line(put, m, x, gy, z, l):
	cyl(put, m.get("earth"), 1.0, 1.4, 40.0, 6.0, x, gy + 20.0, z)
	bx(put, m.get("earth"), 1.0, 1.0, 16.0, x, gy + 37.0, z)
	for dz in [-6.0, 6.0]:
		bx(put, m.get("metal"), l, 0.5, 0.5, 0.0, gy + 37.6, z + dz)


static func city_near(put = null, m = null, seed = null, l = null):
	bx(put, m.get("asphalt"), l, 1.2, 22.0, 0.0, -0.4, -100.0)
	bx(put, m.get("concrete"), l, 1.8, 4.0, 0.0, 0.1, -87.0)
	bx(put, m.get("concrete"), l, 1.8, 4.0, 0.0, 0.1, -113.0)
	bx(put, m.get("concrete"), l, 1.0, 62.0, 0.0, -0.5, -146.0)
	bx(put, m.get("leaf"), l, 1.0, 22.0, 0.0, -0.5, -188.0)
	var lots = 4.0
	var lw = l / lots
	for k in Kit.count(lots):
		var cx = -l / 2.0 + (k + 0.5) * lw
		var t = ri(seed, k, 0.0, 4.0)
		if t == 0.0:
			ruko(put, m, cx, 0.0, -128.0, lw - 6.0, 26.0, rr(seed, k + 9.0, 42.0, 58.0), seed, k)
		elif t == 1.0:
			house(put, m, cx - lw * 0.22, 0.0, -124.0, lw * 0.42, 20.0, 18.0, m.get("wallTan"), m.get("genteng"))
			house(put, m, cx + lw * 0.24, 0.0, -136.0, lw * 0.4, 18.0, 16.0, m.get("panel"), m.get("genteng"))
			bx(put, m.get("concrete"), lw - 8.0, 6.0, 1.4, cx, 3.0, -114.0)
		elif t == 2.0:
			block(put, m, cx, 0.0, -140.0, lw - 8.0, 30.0, rr(seed, k + 13.0, 58.0, 84.0), seed, k + 3.0)
		elif t == 3.0:
			warehouse(put, m, cx, 0.0, -132.0, lw - 5.0, 30.0, rr(seed, k + 17.0, 24.0, 32.0))
		else:
			market_shed(put, m, cx, 0.0, -134.0, lw - 8.0, 28.0, 24.0)
	for k in 2:
		block(put, m, -l * 0.26 + k * l * 0.52, 0.0, -172.0 - rnd(seed, k + 21.0) * 8.0, 34.0, 26.0, rr(seed, k + 25.0, 48.0, 76.0), seed, k + 7.0)
	for k in 2:
		street_lamp(put, m, -l * 0.28 + k * l * 0.56, 0.0, -88.0, -1.0)
	for k in 3:
		parked_car(put, m, -l * 0.34 + k * l * 0.34 + rr(seed, k + 29.0, -6.0, 6.0), 0.0, -96.0, seed, k + 31.0)
	tree(put, m, -l * 0.4, 0.0, -108.0, 26.0)
	tree(put, m, l * 0.36, 0.0, -110.0, 22.0)
	power_line(put, m, l * 0.18, 0.0, -92.0, l)
	if fmod(seed, 3.0) == 0.0:
		bx(put, m.get("deck"), 16.0, 9.0, 8.0, -l * 0.12, 4.5, -92.0)
	if fmod(seed, 4.0) == 1.0:
		cyl(put, m.get("metal"), 8.0, 8.0, 10.0, 8.0, 0.0, 46.0, -176.0)
		for k in 4:
			bx(put, m.get("metal"), 1.2, 40.0, 1.2, -6.0 if k < 2.0 else 6.0, 20.0, -176.0 + (-6.0 if fmod(k, 2.0) else 6.0))
	bx(put, m.get("concrete"), l, 1.4, 8.0, 0.0, -0.3, FG0 + 4.0)
	bx(put, m.get("asphalt"), l, 1.0, 16.0, 0.0, -0.5, FG0 + 16.0)
	for k in 3:
		if rnd(seed, k + 41.0) < 0.28:
			continue
		var cx = -l / 2.0 + (k + 0.5) * (l / 3.0)
		house(put, m, cx, 0.0, FG0 + 34.0, l / 3.0 - 10.0, 22.0, rr(seed, k + 45.0, 18.0, 26.0), pick(seed, k + 49.0, [m.get("panel"), m.get("wallTan"), m.get("concrete")]), m.get("genteng"))
	parked_car(put, m, l * 0.2, 0.0, FG0 + 14.0, seed, 53.0)
	bush(put, m, -l * 0.34, 0.0, FG0 + 10.0, 5.0)
	bush(put, m, l * 0.4, 0.0, FG0 + 12.0, 4.0)
	bx(put, m.get("leaf"), l, 1.0, FG1 - FG0 - 44.0, 0.0, -0.5, (FG0 + 44.0 + FG1) / 2.0)
	bx(put, m.get("concrete"), l, 5.0, 1.4, 0.0, 2.5, FG0 + 46.0)
	tree(put, m, -l * 0.22, 0.0, FG1 - 10.0, 22.0)
	tree(put, m, l * 0.26, 0.0, FG1 - 14.0, 18.0)


static func rice_near(put = null, m = null, seed = null, l = null):
	bx(put, m.get("earth"), l, 2.0, 10.0, 0.0, -0.6, BACK0 - 2.0)
	bx(put, m.get("water"), l, 0.9, 6.0, 0.0, 0.3, BACK0 - 8.0)
	bx(put, m.get("earth"), l, 2.0, 6.0, 0.0, -0.6, BACK0 - 14.0)
	var rows = [{z = -118.0, d = 26.0, y = 0.0}, {z = -150.0, d = 28.0, y = 2.2}, {z = -182.0, d = 26.0, y = 4.4}]
	for r in rows.size():
		var r2 = rows[r]
		bx(put, m.get("earth"), l, 3.0 + r2.y, r2.get("d") + 4.0, 0.0, (r2.y - 1.5) / 2.0, r2.z)
		var plots = 3.0
		var pw = l / plots
		for k in Kit.count(plots):
			var cx = -l / 2.0 + (k + 0.5) * pw
			var wet = rnd(seed, r * 8.0 + k) < 0.45
			bx(put, m.get("water") if wet else m.get("leaf"), pw - 4.0, 1.0, r2.get("d") - 3.0, cx, r2.y + 0.6, r2.z)
			if not wet:
				for s in 3:
					bx(put, m.get("leaf"), pw - 8.0, 2.4, 2.0, cx, r2.y + 1.8, r2.z - r2.get("d") / 3.0 + s * (r2.get("d") / 3.0))
			bx(put, m.get("earth"), 2.2, 1.6, r2.get("d"), cx + pw / 2.0 - 1.0, r2.y + 0.9, r2.z)
		bx(put, m.get("earth"), l, 1.6, 2.4, 0.0, r2.y + 0.9, r2.z + r2.get("d") / 2.0)
	bx(put, m.get("grass"), l, 1.0, 14.0, 0.0, 5.3, -196.0)
	if fmod(seed, 2.0) == 0.0:
		for dx in [-5.0, 5.0]:
			for dz in [-5.0, 5.0]:
				cyl(put, m.get("earth"), 0.9, 0.9, 8.0, 5.0, -l * 0.18 + dx, 4.0, -134.0 + dz)
		bx(put, m.get("earth"), 16.0, 1.6, 16.0, -l * 0.18, 8.8, -134.0)
		hip_roof(put, m.get("earth"), 22.0, 22.0, 11.0, -l * 0.18, 10.0, -134.0)
	if fmod(seed, 3.0) == 1.0:
		house(put, m, l * 0.3, 2.2, -156.0, 24.0, 20.0, 18.0, m.get("panel"), m.get("genteng"))
		house(put, m, l * 0.42, 2.2, -176.0, 18.0, 16.0, 15.0, m.get("wallTan"), m.get("genteng"))
		bx(put, m.get("earth"), 30.0, 1.2, 12.0, l * 0.34, 2.6, -142.0)
	palm(put, m, -l * 0.42, 0.0, -104.0, 40.0)
	palm(put, m, -l * 0.36, 0.0, -110.0, 34.0)
	palm(put, m, l * 0.16, 0.0, -106.0, 37.0)
	banana(put, m, l * 0.44, 0.0, -112.0, 20.0)
	banana(put, m, -l * 0.06, 2.2, -164.0, 18.0)
	bamboo(put, m, l * 0.06, 4.4, -190.0, 30.0)
	bamboo(put, m, -l * 0.3, 4.4, -192.0, 26.0)
	tree(put, m, l * 0.38, 4.4, -188.0, 30.0)
	if fmod(seed, 4.0) == 2.0:
		cone(put, m.get("earth"), 7.0, 12.0, 6.0, -l * 0.1, 6.0, -122.0)
		cone(put, m.get("earth"), 5.0, 9.0, 6.0, -l * 0.02, 4.5, -126.0)
	if fmod(seed, 5.0) == 3.0:
		bx(put, m.get("earth"), l, 1.2, 8.0, 0.0, 1.2, -138.0)
	bx(put, m.get("earth"), l, 2.4, 12.0, 0.0, -0.6, FG0 + 4.0)
	for k in 2:
		var z = FG0 + 20.0 + k * 26.0
		bx(put, m.get("earth"), l, 2.4, 24.0, 0.0, -0.4, z)
		var wet = rnd(seed, k + 61.0) < 0.5
		bx(put, m.get("water") if wet else m.get("leaf"), l - 6.0, 1.0, 20.0, 0.0, 0.9, z)
		bx(put, m.get("earth"), l, 1.4, 2.4, 0.0, 1.2, z + 12.0)
	palm(put, m, -l * 0.3, 0.0, FG0 + 12.0, 34.0)
	banana(put, m, l * 0.28, 0.0, FG0 + 10.0, 18.0)
	bx(put, m.get("earth"), l, 2.4, FG1 - FG0 - 46.0, 0.0, -0.4, (FG0 + 46.0 + FG1) / 2.0)
	bx(put, m.get("leaf"), l - 6.0, 1.0, FG1 - FG0 - 54.0, 0.0, 0.9, (FG0 + 46.0 + FG1) / 2.0)
	bx(put, m.get("earth"), l, 1.4, 2.4, 0.0, 1.2, FG1 - 4.0)
	palm(put, m, l * 0.06, 0.0, FG1 - 12.0, 30.0)


static func city_mid(put = null, m = null, seed = null, l = null):
	bx(put, m.get("concrete"), l, 1.2, MID_Z0 - MID_Z1, 0.0, -0.9, (MID_Z0 + MID_Z1) / 2.0)
	bx(put, m.get("deck"), l, 1.0, 14.0, 0.0, -0.3, MID_Z0 - 18.0)
	for k in 3:
		var cx = -l / 2.0 + (k + 0.5) * (l / 3.0)
		block(put, m, cx, 0.0, MID_Z0 - 30.0 - rnd(seed, k) * 14.0, l / 3.0 - 12.0, 30.0, rr(seed, k + 5.0, 44.0, 72.0), seed, k)
	for k in 3:
		var cx = -l / 2.0 + (k + 0.7) * (l / 3.0)
		var h = rr(seed, k + 11.0, 34.0, 58.0)
		bx(put, pick(seed, k + 15.0, [m.get("bPanel"), m.get("bConcrete"), m.get("bTan")]), l / 3.0 - 16.0, h, 26.0, cx, h / 2.0, MID_Z0 - 84.0 - rnd(seed, k + 19.0) * 16.0)
		lit_band(put, m, cx, h * 0.6, MID_Z0 - 71.0 - rnd(seed, k + 19.0) * 16.0, l / 4.0)
	if fmod(seed, 2.0) == 0.0:
		bx(put, m.get("deck"), l * 0.6, 26.0, 34.0, -l * 0.1, 13.0, MID_Z1 + 44.0)
		for k in 4:
			bx(put, m.get("metal"), l * 0.6, 4.0, 6.0, -l * 0.1, 27.0, MID_Z1 + 32.0 + k * 8.0)
		for dx in [-14.0, 12.0]:
			cyl(put, m.get("concrete"), 3.5, 4.5, 54.0, 6.0, -l * 0.1 + dx, 27.0, MID_Z1 + 60.0)
	else:
		market_shed(put, m, l * 0.12, 0.0, MID_Z1 + 46.0, l * 0.44, 34.0, 22.0)
	for k in 3:
		tree(put, m, -l * 0.36 + k * l * 0.36, 0.0, MID_Z0 - 12.0, 24.0)
	bx(put, m.get("leaf"), l, 1.0, 24.0, 0.0, -0.4, MID_Z1 + 12.0)


static func rice_mid(put = null, m = null, seed = null, l = null):
	bx(put, m.get("grass"), l, 1.2, MID_Z0 - MID_Z1, 0.0, -0.9, (MID_Z0 + MID_Z1) / 2.0)
	for k in 4:
		var y = 6.0 + k * 7.0
		var d = 34.0 - k * 4.0
		var z = MID_Z0 - 22.0 - k * 32.0
		bx(put, m.get("earth"), l, y + 4.0, d + 5.0, (rnd(seed, k) - 0.5) * 10.0, (y + 4.0) / 2.0 - 2.0, z)
		bx(put, m.get("leaf"), l - 6.0, 1.6, d, (rnd(seed, k) - 0.5) * 10.0, y + 2.6, z)
		if fmod(k, 2.0) == 0.0:
			bx(put, m.get("water"), l - 20.0, 1.0, d * 0.5, (rnd(seed, k) - 0.5) * 10.0, y + 3.0, z)
	for k in 4:
		tree(put, m, -l * 0.4 + k * l * 0.28 + rr(seed, k + 7.0, -8.0, 8.0), 8.0 + k * 3.0, MID_Z0 - 40.0 - rnd(seed, k + 11.0) * 70.0, rr(seed, k + 13.0, 26.0, 38.0))
	bamboo(put, m, -l * 0.22, 10.0, MID_Z0 - 52.0, 34.0)
	bamboo(put, m, l * 0.3, 17.0, MID_Z0 - 92.0, 30.0)
	if fmod(seed, 2.0) == 0.0:
		house(put, m, -l * 0.28, 20.0, MID_Z1 + 78.0, 24.0, 20.0, 17.0, m.get("panel"), m.get("genteng"))
		house(put, m, -l * 0.1, 20.0, MID_Z1 + 70.0, 20.0, 18.0, 15.0, m.get("wallTan"), m.get("genteng"))
		house(put, m, l * 0.06, 20.0, MID_Z1 + 82.0, 22.0, 18.0, 16.0, m.get("panel"), m.get("genteng"))
		mosque(put, m, l * 0.3, 20.0, MID_Z1 + 74.0, 13.0)
	else:
		for k in 3:
			house(put, m, -l * 0.2 + k * l * 0.22, 20.0, MID_Z1 + 66.0 + fmod(k, 2.0) * 12.0, 20.0, 18.0, 15.0, m.get("wallTan") if fmod(k, 2.0) else m.get("panel"), m.get("genteng"))
	cone(put, m.get("leaf"), 62.0, 54.0, 6.0, (rnd(seed, 23.0) - 0.5) * l * 0.5, 22.0, MID_Z1 + 22.0)
	cone(put, m.get("leaf"), 44.0, 40.0, 6.0, (rnd(seed, 27.0) - 0.5) * l * 0.6, 16.0, MID_Z1 + 6.0)


static func city_far(put = null, m = null, seed = null, l = null):
	bx(put, m.get("earthDark"), l, 1.2, FAR_Z0 - FAR_END, 0.0, -1.2, (FAR_Z0 + FAR_END) / 2.0)
	for k in 5:
		var h = rr(seed, k, 58.0, 150.0)
		var cx = -l / 2.0 + (k + 0.5) * (l / 5.0) + rr(seed, k + 5.0, -14.0, 14.0)
		var cz = FAR_Z0 - 26.0 - rnd(seed, k + 9.0) * 90.0
		bx(put, pick(seed, k + 13.0, [m.get("bConcrete"), m.get("bPanel"), m.get("bTan")]), l / 6.0, h, 40.0, cx, h / 2.0, cz)
		if rnd(seed, k + 17.0) > 0.45:
			bx(put, m.get("deck"), l / 9.0, h * 0.18, 26.0, cx, h + h * 0.09, cz)
		else:
			cyl(put, m.get("deck"), 1.0, 1.0, h * 0.2, 4.0, cx, h + h * 0.1, cz)
		if fmod(k, 2.0):
			lit_band(put, m, cx, h * 0.7, cz + 20.0, l / 8.0)
	for k in 2:
		bx(put, m.get("bConcrete"), l / 3.0, rr(seed, k + 21.0, 30.0, 46.0), 34.0, -l * 0.24 + k * l * 0.48, rr(seed, k + 21.0, 30.0, 46.0) / 2.0, FAR_Z1 + 34.0)
	for k in 4:
		var h = rr(seed, k + 25.0, 26.0, 44.0)
		bx(put, m.get("bConcrete"), l / 4.0 - 8.0, h, 40.0, -l * 0.36 + k * l * 0.24, h / 2.0, HAZE_Z - rnd(seed, k + 29.0) * 60.0)


static func rice_far(put = null, m = null, seed = null, l = null):
	bx(put, m.get("earthDark"), l, 1.2, FAR_Z0 - FAR_END, 0.0, -1.2, (FAR_Z0 + FAR_END) / 2.0)
	for k in 3:
		var r = rr(seed, k, 78.0, 130.0)
		var h = rr(seed, k + 5.0, 76.0, 132.0)
		cone(put, m.get("leaf"), r, h, 7.0, -l * 0.34 + k * l * 0.34 + rr(seed, k + 9.0, -20.0, 20.0), h / 2.0 - 6.0, FAR_Z0 - 60.0 - rnd(seed, k + 13.0) * 80.0)
	if fmod(seed, 2.0) == 0.0:
		cone(put, m.get("leaf"), 96.0, 118.0, 7.0, l * 0.1, 53.0, FAR_Z1 + 46.0)
		cone(put, m.get("leaf"), 70.0, 92.0, 7.0, l * 0.1 + 92.0, 40.0, FAR_Z1 + 58.0)
	for k in 5:
		cone(put, m.get("leaf"), 16.0, 22.0, 6.0, -l / 2.0 + (k + 0.5) * (l / 5.0), 9.0, FAR_Z0 - 14.0)
	bx(put, m.get("earth"), l, 3.0, 18.0, 0.0, 0.5, FAR_Z0 - 2.0)
	for k in 5:
		cone(put, m.get("leaf"), 26.0 + rnd(seed, k + 33.0) * 14.0, 30.0, 6.0, -l * 0.4 + k * l * 0.2, 12.0, HAZE_Z - rnd(seed, k + 37.0) * 70.0)


static func build_pool(parent, n, step_, base_x, base_z, z, city_fn, rice_fn, m):
	var arr = []
	var left = base_x - SPAN * POOL_BIAS
	for i in Kit.count(n):
		var g = Grp.new()
		var city_g = [Grp.new()]
		var rice_g = [Grp.new()]
		city_fn.call(func(o = null): city_g[0].add(o), m, i + 1.0, step_)
		rice_fn.call(func(o = null): rice_g[0].add(o), m, i + 1.0, step_)
		city_g[0] = Batch.merge_object_in_place(city_g[0])
		rice_g[0] = Batch.merge_object_in_place(rice_g[0])
		g.add(city_g[0])
		g.add(rice_g[0])
		g.user_data.cityG = city_g[0]
		g.user_data.riceG = rice_g[0]
		g.user_data.act = "city"
		g.position = Vector3(left + i * step_, 0.0, base_z + z)
		parent.add(g)
		arr.append(g)
	return arr


static func build_near_base(parent, base_x, base_z, m):
	var arr = []
	var left = base_x - SPAN * POOL_BIAS
	var l = NEAR_STEP
	for i in Kit.count(NEAR_N):
		var g = Grp.new()
		var base_g = [Grp.new()]
		var put = func(o = null, _a1 = null, _a2 = null, _a3 = null): base_g[0].add(o)
		bx(put, m.get("earthDark"), l, 3.0, BACK_NEAR_END * -1.0 - GROUND_IN, 0.0, -2.4, (-GROUND_IN + BACK_NEAR_END) / 2.0)
		bx(put, m.get("earthDark"), l, 3.0, FG_END - GROUND_IN, 0.0, -2.4, (GROUND_IN + FG_END) / 2.0)
		for s in [-1.0, 1.0]:
			bx(put, m.get("concrete"), l, 2.2, 12.0, 0.0, -0.4, s * (VERGE + 6.0))
			bx(put, m.get("earthDark"), l, 1.2, 4.0, 0.0, -1.4, s * (VERGE + 14.0))
			bx(put, m.get("grass"), l, 1.4, 6.0, 0.0, -0.8, s * (VERGE + 19.0))
		for k in 5:
			for s in [-1.0, 1.0]:
				bx(put, m.get("metal"), 0.8, 5.0, 0.8, -l / 2.0 + (k + 0.5) * (l / 5.0), 2.5, s * (VERGE + 1.5))
		base_g[0] = Batch.merge_object_in_place(base_g[0])
		g.add(base_g[0])
		g.user_data.baseG = base_g[0]
		g.position = Vector3(left + i * NEAR_STEP, 0.0, base_z)
		parent.add(g)
		arr.append(g)
	return arr


static func build_stage8_scenery(parent, base_x, base_z = 0.0):
	var m = stage8_scenery_materials()
	var group = Grp.new()
	group.position = Vector3(0.0, 0.0, 0.0)
	parent.add(group)
	var base = build_near_base(group, base_x, base_z, m)
	var near = build_pool(group, NEAR_N, NEAR_STEP, base_x, base_z, 0.0, city_near, rice_near, m)
	var mid = build_pool(group, MID_N, MID_STEP, base_x, base_z, 0.0, city_mid, rice_mid, m)
	var far = build_pool(group, FAR_N, FAR_STEP, base_x, base_z, 0.0, city_far, rice_far, m)
	var pool = {
		group = group, mats = m, base = base, near = near, mid = mid, far = far, baseX = base_x,
		baseZ = base_z, act = "city", target = "city", blend = 0.0, wraps = 0.0, relayouts = 0.0,
	}
	set_all_acts(pool, "city")
	return pool


static func apply_act(g):
	var city = g.user_data.get("act") == "city"
	if g.user_data.get("cityG"):
		g.user_data.cityG.visible = Kit.truthy(city)
	if g.user_data.get("riceG"):
		g.user_data.riceG.visible = not city


static func adopt_act(pool, g):
	g.user_data.act = pool.get("act")
	apply_act(g)


static func set_all_acts(pool, act):
	pool.act = act
	pool.target = act
	pool.blend = 0.0
	for arr in [pool.get("near"), pool.get("mid"), pool.get("far")]:
		for g in arr:
			g.user_data.act = act
			apply_act(g)


static func relayout_ahead(pool):
	var set_ = func(g, act):
		g.user_data.act = act
		apply_act(g)
	var old = other_act(pool.get("act"))
	pool.blend = 0.0
	pool.relayouts += 1.0
	for arr in [pool.get("near"), pool.get("mid")]:
		var ahead = Kit.sort(arr.filter(func(g): return g.position.x - pool.get("baseX") > S8_SCENERY_AHEAD), func(a, b): return a.position.x - b.position.x)
		for k in ahead.size():
			var keep_old = k < BLEND_PATTERN.size() and not Kit.at(BLEND_PATTERN, k)
			if keep_old:
				pool.blend += 1.0
			set_.call(ahead[k], old if keep_old else pool.get("act"))
	for g in pool.get("far"):
		if g.position.x - pool.get("baseX") > S8_SCENERY_AHEAD:
			set_.call(g, pool.get("act"))


static func set_stage8_scenery_act(pool, act):
	if not pool or act != "city" and act != "rice":
		return false
	pool.target = act
	if Kit.same(pool.get("act"), act):
		return false
	pool.act = act
	relayout_ahead(pool)
	return true


static func reset_stage8_scenery(pool):
	if not pool:
		return
	pool.wraps = 0.0
	pool.relayouts = 0.0
	var left = pool.get("baseX") - SPAN * POOL_BIAS
	var home = func(arr, step_): return Kit.for_each_i(arr, func(g, i): g.position.x = left + i * step_)
	home.call(pool.get("base"), NEAR_STEP)
	home.call(pool.get("near"), NEAR_STEP)
	home.call(pool.get("mid"), MID_STEP)
	home.call(pool.get("far"), FAR_STEP)
	set_all_acts(pool, "city")


static func wrap_(pool, items, step_, dx, mul, on_wrap = null):
	var left = pool.get("baseX") - SPAN * POOL_BIAS
	var right = left + SPAN
	for g in items:
		g.position.x -= dx * mul
		var wrapped = false
		while g.position.x < left:
			g.position.x += SPAN
			pool.wraps += 1.0
			wrapped = true
		while g.position.x > right:
			g.position.x -= SPAN
		if wrapped and on_wrap:
			on_wrap.call(g)


static func update_stage8_scenery(pool, dt, speed):
	if not pool or not speed > 0.0 or not dt > 0.0:
		return
	var dx = speed * dt
	wrap_(pool, pool.get("base"), NEAR_STEP, dx, 1.0)
	wrap_(pool, pool.get("near"), NEAR_STEP, dx, 1.0, func(g = null): return adopt_act(pool, g))
	wrap_(pool, pool.get("mid"), MID_STEP, dx, 0.62, func(g = null): return adopt_act(pool, g))
	wrap_(pool, pool.get("far"), FAR_STEP, dx, 0.34, func(g = null): return adopt_act(pool, g))
