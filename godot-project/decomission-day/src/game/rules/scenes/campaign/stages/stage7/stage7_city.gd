extends RefCounted

# port dari src/scenes/campaign/stages/stage7/stage7City.js

const Batch = preload("res://src/game/engine/batch.gd")
const Cfg = preload("res://src/game/engine/cfg.gd")
const Geo = preload("res://src/game/engine/geo.gd")
const Grp = preload("res://src/game/engine/grp.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Msh = preload("res://src/game/engine/msh.gd")
const Mtl = preload("res://src/game/engine/mtl.gd")
const Palette = preload("res://src/game/engine/palette_.gd")
const Tex = preload("res://src/game/engine/tex.gd")

const CHUNK_METERS := 125.0
const DISTRICT_METERS := 70.0
const ROW3_HALF_METERS := 75.0

static var FEEDER_EDGE = null
static var SERVICE_W = null
static var ROW1_D = null
static var ROW2_D = null
static var ROW3_D = null
static var STREET_W = null
static var ALLEY_W = null
static var NEAR_TOP_Y = null
static var NEAR_ROW_D = null
static var S7_CITY_ROWS = null
static var DISTRICTS = null
static var LANDMARK_AT = null
static var ROW1_MIX = null
static var ROW2_MIX = null
static var ROW3_MIX = null
static var NEAR_MIX = null


static func _boot():
	FEEDER_EDGE = m(6.0)
	SERVICE_W = m(3.0)
	ROW1_D = m(20.0)
	ROW2_D = m(18.0)
	ROW3_D = m(25.0)
	STREET_W = m(8.0)
	ALLEY_W = m(6.0)
	NEAR_TOP_Y = -m(1.2)
	NEAR_ROW_D = m(9.0)
	S7_CITY_ROWS = {
		service = FEEDER_EDGE + SERVICE_W,
		row1 = [FEEDER_EDGE + SERVICE_W, FEEDER_EDGE + SERVICE_W + ROW1_D],
		row2 = [FEEDER_EDGE + SERVICE_W + ROW1_D + STREET_W, FEEDER_EDGE + SERVICE_W + ROW1_D + STREET_W + ROW2_D],
		row3 = [
			FEEDER_EDGE + SERVICE_W + ROW1_D + STREET_W + ROW2_D + ALLEY_W,
			FEEDER_EDGE + SERVICE_W + ROW1_D + STREET_W + ROW2_D + ALLEY_W + ROW3_D,
		],
		near = [FEEDER_EDGE + SERVICE_W, FEEDER_EDGE + SERVICE_W + NEAR_ROW_D], nearTopY = NEAR_TOP_Y,
	}
	DISTRICTS = {
		ruko = district_ruko, kampung = district_kampung, pasar = district_pasar, sekolah = district_sekolah,
		taman = district_taman, gedung = district_gedung, alunAlun = district_alun_alun,
		braga = district_braga, gedungSate = landmark_gedung_sate,
	}
	LANDMARK_AT = [
		{meter = 150.0, type = "pasar"}, {meter = 290.0, type = "sekolah"},
		{meter = 430.0, type = "alunAlun"}, {meter = 570.0, type = "braga"},
		{meter = 700.0, type = "gedungSate"}, {meter = 840.0, type = "taman"},
		{meter = 980.0, type = "sekolah"}, {meter = 1120.0, type = "braga"},
		{meter = 1260.0, type = "taman"},
	]
	ROW1_MIX = ["ruko", "ruko", "ruko", "kampung", "gedung", "gedung", "taman", "pasar"]
	ROW2_MIX = ["kampung", "kampung", "ruko", "gedung", "gedung", "taman", "pasar", "sekolah"]
	ROW3_MIX = ["kampung", "kampung", "ruko", "taman"]
	NEAR_MIX = ["kampung", "ruko", "kampung", "taman", "pasar"]


static func m(v):
	return v * Cfg.CAMP_M


static func hash1(n):
	var x = Kit.imul(Kit.bxor(n, 0x9e3779b9), 0x85ebca6b)
	x = Kit.bxor(x, Kit.ushr(x, 13.0))
	x = Kit.imul(x, 0xc2b2ae35)
	x = Kit.bxor(x, Kit.ushr(x, 16.0))
	return Kit.u32(x) / 4294967296.0


static func rnd(seed, k):
	return hash1(seed * 9176.0 + k * 271.0 + 17.0)


static func rr(seed, k, a, b):
	return a + (b - a) * rnd(seed, k)


static func ri(seed, k, a, b):
	return a + floorf(rnd(seed, k) * (b - a + 1.0))


static func pick(seed, k, arr):
	return arr[minf(Kit.len_of(arr) - 1.0, floorf(rnd(seed, k) * Kit.len_of(arr)))]


static func bandung_materials():
	var lam = func(color, extra = null): return Mtl.lambert(Kit.merge([{color = color}, extra]))
	return {
		"soil": lam.call(Palette.PAL.wood), "asphalt": lam.call(Palette.PAL.rubber),
		"kerb": lam.call(Palette.PAL.concrete), "grass": lam.call(Palette.PAL.leaf),
		"wall": [
			Tex.wall_mat(Palette.PAL.panel), Tex.wall_mat(Palette.PAL.concrete), Tex.wall_mat(Palette.PAL.steel),
			Tex.wall_mat(Palette.PAL.white), Tex.wall_mat(Palette.PAL.gunmetal), Tex.wall_mat(Palette.PAL.ink),
		],
		"trim": lam.call(Palette.PAL.ink), "genteng": lam.call(Palette.PAL.hazard),
		"deck": lam.call(Palette.PAL.gunmetal), "glass": Tex.trim_mat(), "lit": Tex.trim_mat(),
		"civic": lam.call(Palette.PAL.screenBg, {emissive = Palette.PAL.tech, emissiveIntensity = 0.26}),
		"sign": lam.call(Palette.PAL.amber, {emissive = Palette.PAL.amber, emissiveIntensity = 0.55}),
		"lamp": lam.call(Palette.PAL.amber, {emissive = Palette.PAL.amber, emissiveIntensity = 0.8}),
		"metal": lam.call(Palette.PAL.steel), "dark": lam.call(Palette.PAL.gunmetal),
		"white": lam.call(Palette.PAL.white), "red": lam.call(Palette.PAL.hazard),
		"trunk": lam.call(Palette.PAL.wood), "leaf": lam.call(Palette.PAL.leaf),
	}


static func bx(put, mat, sx, sy, sz, x, y, z, yaw = 0.0):
	if yaw == null:
		yaw = 0.0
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


static func hip_roof(put, mat, w, d, h, x, y_base, z, yaw = 0.0):
	var g = Geo.cone(0.70711, h, 4.0).rotate_y(PI / 4.0)
	var o = Msh.new(g, mat)
	o.scale = Vector3(w, 1.0, d)
	o.position = Vector3(x, y_base + h / 2.0, z)
	if yaw:
		o.rotation.y = yaw
	o.cast_shadow = false
	o.receive_shadow = false
	put.call(o)
	return o


static func dome(put, mat, r, x, y_base, z):
	var o = Msh.new(Geo.sphere(r, 14.0, 8.0, 0.0, PI * 2.0, 0.0, PI / 2.0), mat)
	o.position = Vector3(x, y_base, z)
	o.cast_shadow = false
	o.receive_shadow = false
	put.call(o)
	return o


static func tree(put, m2, x, gy, z, scale_):
	var o = Tex.tree_model("far", absf(x) + absf(z))
	o.position = Vector3(x, gy, z)
	o.scale = Vector3.ONE * (scale_ * 1.48)
	o.rotation.y = x * 0.37
	put.call(o)


static func parked_car(put, m2, x, gy, z, yaw, seed, k):
	var body = pick(seed, k, [m2.get("dark"), m2.get("metal"), m2.get("white"), m2.get("red"), m2.get("leaf")])
	var van = rnd(seed, k + 1.0) < 0.3
	var len_ = m(4.6) if van else m(4.1)
	var wid = m(1.75)
	bx(put, body, len_, m(0.95), wid, x, gy + m(0.6), z, yaw)
	bx(put, body if van else m2.get("glass"), len_ * 0.5, m(0.75), wid * 0.92, x + cos(yaw) * len_ * 0.05, gy + m(1.42), z - sin(yaw) * len_ * 0.05, yaw)
	bx(put, m2.get("trim"), len_ * 0.92, m(0.3), wid * 1.02, x, gy + m(0.2), z, yaw)


static func street_lamp(put, m2, x, gy, z, arm):
	cyl(put, m2.get("metal"), m(0.11), m(0.16), m(7.0), 6.0, x, gy + m(3.5), z)
	bx(put, m2.get("metal"), m(0.12), m(0.12), m(1.6), x, gy + m(6.9), z + arm * m(0.8))
	bx(put, m2.get("lamp"), m(0.5), m(0.14), m(0.28), x, gy + m(6.78), z + arm * m(1.55))


static func lots(d, min_w, max_w):
	var out = []
	var x = d.get("cx") + d.get("span") / 2.0
	var i = 0.0
	while x > d.get("cx") - d.get("span") / 2.0 + m(2.0) and i < 12.0:
		var w = m(rr(d.get("seed"), 40.0 + i, min_w, max_w))
		out.append({x = x - w / 2.0, w = w, i = i})
		x -= w + m(0.6)
		i += 1.0
	return out


static func z_at(d, off):
	return d.get("side") * (d.get("near") + off)


static func cap_h(d, base, h, reserve = 0.0):
	return minf(h, maxf(m(2.5), d.get("maxTop") - base - reserve)) if d.get("maxTop") != null else h


static func district_ruko(put = null, m2 = null, d = null):
	var toward = -d.get("side")
	var buildings = 0.0
	var top = d.get("gy")
	for lot in lots(d, 6.0, 8.5):
		var floors = ri(d.get("seed"), lot.get("i") * 7.0, 2.0, 3.0)
		var h = cap_h(d, d.get("gy"), m(3.5) * floors, m(1.7))
		var dep = minf(d.get("depth") - m(0.8), m(rr(d.get("seed"), lot.get("i") * 7.0 + 1.0, 11.0, 15.0)))
		var zc = z_at(d, dep / 2.0)
		var wall = pick(d.get("seed"), lot.get("i") * 7.0 + 2.0, m2.get("wall"))
		bx(put, wall, lot.w, h, dep, lot.x, d.get("gy") + h / 2.0, zc)
		var z_front = z_at(d, 0.0)
		var shut = rnd(d.get("seed"), lot.get("i") * 7.0 + 3.0) < 0.4
		bx(put, m2.get("lit"), lot.w * 0.82, m(2.5), m(0.3), lot.x, d.get("gy") + m(1.5), z_front + toward * m(0.16))
		bx(put, m2.get("trim"), lot.w, m(0.35), m(0.35), lot.x, d.get("gy") + m(2.95), z_front + toward * m(0.16))
		var awn = bx(put, m2.get("red") if rnd(d.get("seed"), lot.get("i") * 7.0 + 4.0) < 0.5 else m2.get("white"), lot.w * 0.94, m(0.16), m(1.5), lot.x, d.get("gy") + m(3.35), z_front + toward * m(0.75))
		awn.rotation.x = toward * 0.28
		for f in range(1, Kit.count(floors)):
			bx(put, m2.get("lit") if rnd(d.get("seed"), lot.get("i") * 7.0 + 5.0 + f) < 0.55 else m2.get("glass"), lot.w * 0.66, m(1.4), m(0.22), lot.x, d.get("gy") + m(3.5) * f + m(1.9), z_front + toward * m(0.14))
		bx(put, m2.get("deck"), lot.w * 0.98, m(0.3), dep * 0.98, lot.x, d.get("gy") + h + m(0.15), zc)
		bx(put, m2.get("trim"), lot.w, m(0.5), dep, lot.x, d.get("gy") + h + m(0.25), zc)
		if rnd(d.get("seed"), lot.get("i") * 7.0 + 6.0) < 0.62:
			bx(put, m2.get("metal"), m(1.1), m(1.2), m(1.1), lot.x + lot.w * 0.24, d.get("gy") + h + m(1.1), z_at(d, dep * 0.7))
		if rnd(d.get("seed"), lot.get("i") * 7.0 + 7.0) < 0.5:
			bx(put, pick(d.get("seed"), lot.get("i") * 7.0 + 8.0, m2.get("wall")), lot.w * 0.34, m(1.0), m(1.6), lot.x - lot.w * 0.26, d.get("gy") + h + m(0.65), z_at(d, dep * 0.55))
		buildings += 1.0
		top = maxf(top, d.get("gy") + h + m(1.7))
	return {buildings = buildings, top = top}


static func district_kampung(put = null, m2 = null, d = null):
	var toward = -d.get("side")
	var buildings = 0.0
	var top = d.get("gy")
	var rows = 2.0 if d.get("depth", NAN) > m(16.0) else 1.0
	for r in Kit.count(rows):
		var dep = m(6.5)
		var off = r * (dep + m(3.2)) + m(1.5)
		if off + dep > d.get("depth", NAN):
			break
		for lot in lots(d, 5.0, 7.0):
			var h = cap_h(d, d.get("gy"), m(rr(d.get("seed"), lot.get("i") * 11.0 + r, 3.0, 4.2)), m(1.5))
			var zc = z_at(d, off + dep / 2.0)
			bx(put, pick(d.get("seed"), lot.get("i") * 11.0 + r + 1.0, m2.get("wall")), lot.w * 0.9, h, dep, lot.x, d.get("gy") + h / 2.0, zc)
			hip_roof(put, m2.get("genteng"), lot.w * 1.02, dep * 1.14, minf(m(1.5), maxf(m(0.6), d.get("maxTop") - (d.get("gy") + h) if d.get("maxTop") != null else m(1.5))), lot.x, d.get("gy") + h, zc)
			if rnd(d.get("seed"), lot.get("i") * 11.0 + r + 2.0) < 0.5:
				bx(put, m2.get("lit"), lot.w * 0.3, m(0.9), m(0.2), lot.x, d.get("gy") + m(1.7), z_at(d, off) + toward * m(0.12))
			buildings += 1.0
			top = maxf(top, d.get("gy") + h + m(1.5))
		bx(put, m2.get("kerb"), d.get("span"), m(0.2), m(2.4), d.get("cx"), d.get("gy") + m(0.14), z_at(d, off - m(1.4)))
	for i in 3:
		tree(put, m2, d.get("cx") - d.get("span") / 2.0 + d.get("span") * (i + 0.5) / 3.0, d.get("gy"), z_at(d, m(0.9)), rr(d.get("seed"), 60.0 + i, 0.7, 1.0))
	return {buildings = buildings, top = top}


static func district_pasar(put = null, m2 = null, d = null):
	var buildings = 0.0
	var dep = minf(d.get("depth") - m(2.0), m(15.0))
	var zc = z_at(d, m(2.0) + dep / 2.0)
	var h = cap_h(d, d.get("gy"), m(5.5), m(1.4))
	bx(put, m2.get("wall")[1], d.get("span") * 0.9, h, dep, d.get("cx"), d.get("gy") + h / 2.0, zc)
	bx(put, m2.get("deck"), d.get("span") * 0.94, m(0.5), dep * 1.05, d.get("cx"), d.get("gy") + h + m(0.25), zc)
	buildings += 1.0
	for i in 6:
		var x = d.get("cx") - d.get("span") / 2.0 + d.get("span") * (i + 0.5) / 6.0
		var canopy = bx(put, m2.get("red") if fmod(i, 2.0) else m2.get("white"), d.get("span") / 7.0, m(0.14), m(3.4), x, d.get("gy") + m(2.5), z_at(d, m(1.6)))
		canopy.rotation.x = -d.get("side") * 0.1
		for s in [-1.0, 1.0]:
			cyl(put, m2.get("metal"), m(0.08), m(0.08), m(2.4), 5.0, x + s * d.get("span") / 16.0, d.get("gy") + m(1.2), z_at(d, m(1.6)))
		bx(put, m2.get("trunk"), d.get("span") / 9.0, m(0.8), m(1.2), x, d.get("gy") + m(0.4), z_at(d, m(1.6)))
	return {buildings = buildings, top = d.get("gy") + h + m(1.4)}


static func district_sekolah(put = null, m2 = null, d = null):
	var toward = -d.get("side")
	var h = cap_h(d, d.get("gy"), m(7.6), m(2.0))
	var dep = m(9.0)
	var z_back = z_at(d, d.get("depth") - dep / 2.0 - m(1.0))
	bx(put, m2.get("wall")[3], d.get("span") * 0.86, h, dep, d.get("cx"), d.get("gy") + h / 2.0, z_back)
	hip_roof(put, m2.get("genteng"), d.get("span") * 0.9, dep * 1.2, minf(m(2.0), maxf(m(0.7), d.get("maxTop") - (d.get("gy") + h) if d.get("maxTop") != null else m(2.0))), d.get("cx"), d.get("gy") + h, z_back)
	for f in 2:
		for i in 6:
			bx(put, m2.get("lit") if rnd(d.get("seed"), i * 3.0 + f) < 0.4 else m2.get("glass"), d.get("span") * 0.1, m(1.3), m(0.22), d.get("cx") - d.get("span") * 0.36 + d.get("span") * 0.144 * i, d.get("gy") + m(1.9) + f * m(3.6), z_back + toward * (dep / 2.0 + m(0.12)))
	bx(put, m2.get("deck"), d.get("span") * 0.86, m(0.22), m(2.6), d.get("cx"), d.get("gy") + m(3.3), z_back + toward * (dep / 2.0 + m(1.3)))
	for i in 5:
		cyl(put, m2.get("kerb"), m(0.14), m(0.14), m(3.2), 6.0, d.get("cx") - d.get("span") * 0.34 + d.get("span") * 0.17 * i, d.get("gy") + m(1.6), z_back + toward * (dep / 2.0 + m(2.3)))
	bx(put, m2.get("kerb"), d.get("span") * 0.8, m(0.2), d.get("depth") - dep - m(3.0), d.get("cx"), d.get("gy") + m(0.12), z_at(d, (d.get("depth") - dep - m(3.0)) / 2.0 + m(0.5)))
	cyl(put, m2.get("white"), m(0.09), m(0.09), m(8.0), 6.0, d.get("cx"), d.get("gy") + m(4.0), z_at(d, m(3.0)))
	bx(put, m2.get("red"), m(1.4), m(0.5), m(0.06), d.get("cx") + m(0.75), d.get("gy") + m(7.6), z_at(d, m(3.0)))
	bx(put, m2.get("white"), m(1.4), m(0.5), m(0.06), d.get("cx") + m(0.75), d.get("gy") + m(7.1), z_at(d, m(3.0)))
	bx(put, m2.get("metal"), d.get("span") * 0.9, m(0.14), m(0.14), d.get("cx"), d.get("gy") + m(1.6), z_at(d, m(0.4)))
	return {buildings = 1.0, top = d.get("gy") + h + m(2.0)}


static func district_taman(put = null, m2 = null, d = null):
	var zc = z_at(d, d.get("depth") / 2.0)
	bx(put, m2.get("grass"), d.get("span") * 0.96, m(0.3), d.get("depth") - m(1.5), d.get("cx"), d.get("gy") + m(0.16), zc)
	bx(put, m2.get("kerb"), d.get("span") * 0.96, m(0.2), m(2.0), d.get("cx"), d.get("gy") + m(0.34), zc)
	bx(put, m2.get("kerb"), m(2.0), m(0.2), d.get("depth") - m(1.5), d.get("cx") + d.get("span") * 0.16, d.get("gy") + m(0.34), zc)
	for i in 7:
		var x = d.get("cx") - d.get("span") * 0.42 + d.get("span") * 0.84 * (i / 6.0)
		tree(put, m2, x, d.get("gy") + m(0.3), z_at(d, m(3.5) + fmod(i, 3.0) * m(4.0)), rr(d.get("seed"), 70.0 + i, 0.85, 1.35))
	for i in 4:
		bx(put, m2.get("trunk"), m(1.8), m(0.25), m(0.6), d.get("cx") - d.get("span") * 0.3 + d.get("span") * 0.2 * i, d.get("gy") + m(0.7), z_at(d, m(2.2)))
	for i in 3:
		street_lamp(put, m2, d.get("cx") - d.get("span") * 0.3 + d.get("span") * 0.3 * i, d.get("gy"), z_at(d, m(2.2)), -d.get("side"))
	var gz = z_at(d, d.get("depth") - m(5.0))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			cyl(put, m2.get("trunk"), m(0.14), m(0.14), m(2.6), 5.0, d.get("cx") + sx * m(1.7), d.get("gy") + m(1.3), gz + sz * m(1.7))
	hip_roof(put, m2.get("genteng"), m(4.6), m(4.6), m(1.6), d.get("cx"), d.get("gy") + m(2.6), gz)
	return {buildings = 0.0, top = d.get("gy") + m(6.0)}


static func district_gedung(put = null, m2 = null, d = null):
	var top = d.get("gy")
	var buildings = 0.0
	var wide = rnd(d.get("seed"), 1.0) < 0.45
	var bw = d.get("span") * (0.62 if wide else 0.44)
	var dep = minf(d.get("depth") - m(3.0), m(rr(d.get("seed"), 2.0, 14.0, 20.0)))
	var floors = ri(d.get("seed"), 3.0, d.get("floors")[0], d.get("floors")[1])
	var h = cap_h(d, d.get("gy"), m(3.6) * floors, m(5.6))
	var zc = z_at(d, m(2.0) + dep / 2.0)
	var wall = pick(d.get("seed"), 4.0, m2.get("wall"))
	bx(put, wall, bw, h, dep, d.get("cx"), d.get("gy") + h / 2.0, zc)
	var toward = -d.get("side")
	for f in Kit.count(floors):
		var y = d.get("gy") + m(1.6) + f * m(3.6)
		if y > d.get("gy") + h - m(1.0):
			break
		bx(put, m2.get("lit") if rnd(d.get("seed"), 20.0 + f) < 0.45 else m2.get("glass"), bw * 0.86, m(1.7), m(0.25), d.get("cx"), y, zc + toward * (dep / 2.0 + m(0.14)))
		bx(put, m2.get("lit") if rnd(d.get("seed"), 40.0 + f) < 0.3 else m2.get("glass"), m(0.25), m(1.7), dep * 0.8, d.get("cx") + bw / 2.0, y, zc)
	bx(put, m2.get("civic"), bw * 0.3, m(1.6), m(0.28), d.get("cx"), d.get("gy") + m(1.2), zc + toward * (dep / 2.0 + m(0.16)))
	bx(put, m2.get("trim"), bw * 1.04, m(0.6), dep * 1.04, d.get("cx"), d.get("gy") + h + m(0.3), zc)
	bx(put, m2.get("dark"), bw * 0.34, m(2.2), dep * 0.34, d.get("cx") - bw * 0.18, d.get("gy") + h + m(1.7), zc)
	cyl(put, m2.get("metal"), m(0.08), m(0.12), m(5.0), 5.0, d.get("cx") + bw * 0.26, d.get("gy") + h + m(3.1), zc)
	buildings += 1.0
	top = d.get("gy") + h + m(5.6)
	var sw = d.get("span") * 0.24
	var sh = cap_h(d, d.get("gy"), m(rr(d.get("seed"), 5.0, 5.0, 9.0)), m(0.6))
	bx(put, pick(d.get("seed"), 6.0, m2.get("wall")), sw, sh, dep * 0.7, d.get("cx") + (-1.0 if wide else 1.0) * (bw / 2.0 + sw / 2.0 + m(1.5)), d.get("gy") + sh / 2.0, zc)
	bx(put, m2.get("asphalt"), d.get("span") * 0.9, m(0.2), m(6.0), d.get("cx"), d.get("gy") + m(0.12), z_at(d, m(3.0)))
	for i in 4:
		parked_car(put, m2, d.get("cx") - d.get("span") * 0.3 + d.get("span") * 0.2 * i, d.get("gy"), z_at(d, m(3.0)), PI / 2.0, d.get("seed"), 80.0 + i)
	buildings += 1.0
	return {buildings = buildings, top = top}


static func district_alun_alun(put = null, m2 = null, d = null):
	var hall_w = d.get("span") * 0.42
	var hall_d = minf(d.get("depth") * 0.55, m(11.0))
	var zc = z_at(d, d.get("depth") - hall_d / 2.0 - m(1.0))
	var h = cap_h(d, d.get("gy"), m(9.0), m(6.0))
	bx(put, m2.get("wall")[3], hall_w, h, hall_d, d.get("cx"), d.get("gy") + h / 2.0, zc)
	bx(put, m2.get("trim"), hall_w * 1.06, m(0.7), hall_d * 1.06, d.get("cx"), d.get("gy") + h + m(0.35), zc)
	dome(put, m2.get("metal"), hall_w * 0.3, d.get("cx"), d.get("gy") + h + m(0.7), zc)
	cyl(put, m2.get("sign"), m(0.1), m(0.1), m(2.2), 5.0, d.get("cx"), d.get("gy") + h + hall_w * 0.3 + m(1.1), zc)
	var toward = -d.get("side")
	for i in 6:
		cyl(put, m2.get("white"), m(0.3), m(0.34), m(4.4), 8.0, d.get("cx") - hall_w * 0.4 + hall_w * 0.16 * i, d.get("gy") + m(2.2), zc + toward * (hall_d / 2.0 + m(1.6)))
	bx(put, m2.get("deck"), hall_w * 0.96, m(0.4), m(3.6), d.get("cx"), d.get("gy") + m(4.6), zc + toward * (hall_d / 2.0 + m(1.6)))
	for s in [-1.0, 1.0]:
		var mx = d.get("cx") + s * (hall_w / 2.0 + m(4.0))
		var mh = cap_h(d, d.get("gy"), m(14.0), m(1.2))
		cyl(put, m2.get("white"), m(0.9), m(1.1), mh, 8.0, mx, d.get("gy") + mh / 2.0, zc)
		for i in range(1, 4):
			cyl(put, m2.get("trim"), m(1.25), m(1.25), m(0.22), 8.0, mx, d.get("gy") + mh * i / 4.2, zc)
		cyl(put, m2.get("white"), m(1.55), m(1.4), m(0.5), 8.0, mx, d.get("gy") + mh - m(2.6), zc)
		bx(put, m2.get("lit"), m(2.1), m(0.7), m(2.1), mx, d.get("gy") + mh - m(2.0), zc)
		cyl(put, m2.get("trim"), m(1.2), m(1.2), m(0.3), 8.0, mx, d.get("gy") + mh - m(0.9), zc)
		dome(put, m2.get("metal"), m(1.1), mx, d.get("gy") + mh, zc)
	var sq_d = d.get("depth") - hall_d - m(3.0)
	bx(put, m2.get("grass"), d.get("span") * 0.94, m(0.3), sq_d, d.get("cx"), d.get("gy") + m(0.16), z_at(d, sq_d / 2.0 + m(0.5)))
	bx(put, m2.get("kerb"), d.get("span") * 0.94, m(0.2), m(2.4), d.get("cx"), d.get("gy") + m(0.34), z_at(d, sq_d / 2.0 + m(0.5)))
	for i in 5:
		tree(put, m2, d.get("cx") - d.get("span") * 0.38 + d.get("span") * 0.19 * i, d.get("gy") + m(0.3), z_at(d, m(2.4)), 1.1)
	return {buildings = 3.0, top = d.get("gy") + m(22.0)}


static func district_braga(put = null, m2 = null, d = null):
	var toward = -d.get("side")
	var dep = minf(d.get("depth") - m(4.0), m(14.0))
	var zc = z_at(d, m(2.0) + dep / 2.0)
	var z_front = z_at(d, m(2.0))
	var buildings = 0.0
	var top = d.get("gy")
	for lot in lots(d, 8.0, 11.0):
		var h = cap_h(d, d.get("gy"), m(rr(d.get("seed"), lot.get("i") * 5.0, 9.0, 12.0)), m(1.5))
		bx(put, m2.get("wall")[3], lot.w, h, dep, lot.x, d.get("gy") + h / 2.0, zc)
		for i in 4:
			bx(put, m2.get("white"), m(0.5), h * 0.82, m(0.3), lot.x - lot.w * 0.36 + lot.w * 0.24 * i, d.get("gy") + h * 0.41 + m(1.0), z_front + toward * m(0.16))
		bx(put, m2.get("lit"), lot.w * 0.8, m(2.6), m(0.24), lot.x, d.get("gy") + m(1.6), z_front + toward * m(0.1))
		bx(put, m2.get("white"), lot.w, m(0.4), m(1.1), lot.x, d.get("gy") + m(3.2), z_front + toward * m(0.55))
		bx(put, m2.get("white"), lot.w, m(0.6), dep * 1.02, lot.x, d.get("gy") + h + m(0.3), zc)
		bx(put, m2.get("white"), lot.w * 0.4, m(0.9), m(0.9), lot.x, d.get("gy") + h + m(1.0), z_front + toward * m(0.2))
		buildings += 1.0
		top = maxf(top, d.get("gy") + h + m(1.5))
	for i in 4:
		street_lamp(put, m2, d.get("cx") - d.get("span") * 0.36 + d.get("span") * 0.24 * i, d.get("gy"), z_at(d, m(0.9)), -d.get("side"))
	return {buildings = buildings, top = top}


static func landmark_gedung_sate(put = null, m2 = null, d = null):
	var dep = minf(d.get("depth") - m(3.0), m(18.0))
	var zc = z_at(d, m(2.5) + dep / 2.0)
	var body_h = cap_h(d, d.get("gy"), m(9.0), m(16.0))
	var body_w = d.get("span") * 0.66
	bx(put, m2.get("wall")[3], body_w, body_h, dep, d.get("cx"), d.get("gy") + body_h / 2.0, zc)
	for s in [-1.0, 1.0]:
		var wh = cap_h(d, d.get("gy"), m(8.0), m(1.6))
		bx(put, m2.get("wall")[3], d.get("span") * 0.16, wh, dep * 0.8, d.get("cx") + s * (body_w / 2.0 + d.get("span") * 0.08), d.get("gy") + wh / 2.0, zc)
		hip_roof(put, m2.get("genteng"), d.get("span") * 0.18, dep * 0.86, m(1.6), d.get("cx") + s * (body_w / 2.0 + d.get("span") * 0.08), d.get("gy") + wh, zc)
	var toward = -d.get("side")
	for i in 9:
		cyl(put, m2.get("white"), m(0.32), m(0.36), m(4.2), 8.0, d.get("cx") - body_w * 0.44 + body_w * 0.11 * i, d.get("gy") + m(2.1), zc + toward * (dep / 2.0 + m(1.4)))
	bx(put, m2.get("white"), body_w * 0.96, m(0.6), m(3.0), d.get("cx"), d.get("gy") + m(4.5), zc + toward * (dep / 2.0 + m(1.4)))
	for f in 2:
		bx(put, m2.get("glass") if f else m2.get("lit"), body_w * 0.9, m(1.6), m(0.26), d.get("cx"), d.get("gy") + m(5.9) + f * m(3.4), zc + toward * (dep / 2.0 + m(0.14)))
	hip_roof(put, m2.get("genteng"), body_w * 1.04, dep * 1.1, m(2.0), d.get("cx"), d.get("gy") + body_h, zc)
	var y = d.get("gy") + body_h + m(2.0)
	var w = d.get("span") * 0.2
	for t in 3:
		var th = cap_h(d, y, m(2.8 - t * 0.5), m(1.1))
		bx(put, m2.get("wall")[3], w, th, w, d.get("cx"), y + th / 2.0, zc)
		bx(put, m2.get("lit"), w * 0.55, m(1.0), m(0.2), d.get("cx"), y + th * 0.55, zc + toward * (w / 2.0 + m(0.12)))
		hip_roof(put, m2.get("genteng"), w * 1.16, w * 1.16, m(1.1), d.get("cx"), y + th, zc)
		y += th + m(1.1)
		w *= 0.72
	cyl(put, m2.get("metal"), m(0.16), m(0.16), m(3.8), 6.0, d.get("cx"), y + m(1.9), zc)
	for i in 6:
		cyl(put, m2.get("sign"), m(0.52 - i * 0.05), m(0.52 - i * 0.05), m(0.3), 8.0, d.get("cx"), y + m(0.5) + i * m(0.55), zc)
	bx(put, m2.get("grass"), d.get("span") * 0.92, m(0.3), m(2.4), d.get("cx"), d.get("gy") + m(0.16), z_at(d, m(1.2)))
	bx(put, m2.get("metal"), d.get("span") * 0.92, m(0.14), m(0.14), d.get("cx"), d.get("gy") + m(1.5), z_at(d, m(0.2)))
	return {buildings = 3.0, top = y + m(3.8)}


static func build_bandung_city(ctx):
	var l = ctx.get("L")
	var parent = ctx.get("parent")
	var record = ctx.get("record")
	var m2 = bandung_materials()
	var gy = l.get("lowerY")
	var r = S7_CITY_ROWS
	var beyond = maxf(0.0, Kit.or_(l.get("beyondMeters"), 0.0))
	var end_meter = l.get("lengthMeters") + beyond
	var district_end_meter = l.get("lengthMeters") + minf(beyond, 60.0)
	var chunk_count = ceilf(end_meter / CHUNK_METERS) + 1.0
	var chunks = []
	for i in Kit.count(chunk_count):
		chunks.append([])
	var at = func(meter): return chunks[maxf(0.0, minf(chunk_count - 1.0, floorf(meter / CHUNK_METERS)))]
	var city_root = Grp.new()
	city_root.name = "Stage7BandungCity"
	parent.add(city_root)
	var districts = []
	for c in Kit.count(chunk_count):
		var m0 = c * CHUNK_METERS
		var m1 = minf(end_meter, m0 + CHUNK_METERS)
		if m1 <= m0:
			continue
		var put = func(o = null, _a1 = null, _a2 = null, _a3 = null): chunks[c].append(o)
		var span_x = (m1 - m0) * Cfg.CAMP_M
		var cx = l.xAtMeter.call((m0 + m1) / 2.0)
		var cross_meter = m0 + CHUNK_METERS / 2.0
		var cross_x = l.xAtMeter.call(cross_meter)
		for side in [-1.0, 1.0]:
			var inner = l.get("deckHalf") + FEEDER_EDGE
			var outer = l.get("deckHalf") + (r.get("row3")[1] + m(12.0) if side < 0.0 else r.get("near")[1] + m(10.0))
			var depth = outer - inner
			bx(put, m2.get("soil"), span_x, m(1.2), depth, cx, gy - m(0.6), side * (inner + depth / 2.0))
			bx(put, m2.get("asphalt"), span_x, m(0.3), SERVICE_W, cx, gy + m(0.16), side * (inner + SERVICE_W / 2.0))
			bx(put, m2.get("kerb"), span_x, m(0.36), m(0.8), cx, gy + m(0.2), side * (l.get("deckHalf") + r.get("row1")[0] - m(0.4)))
			if side < 0.0:
				bx(put, m2.get("asphalt"), span_x, m(0.3), STREET_W, cx, gy + m(0.16), side * (l.get("deckHalf") + r.get("row1")[1] + STREET_W / 2.0))
				bx(put, m2.get("kerb"), span_x, m(0.36), m(1.6), cx, gy + m(0.2), side * (l.get("deckHalf") + r.get("row2")[0] - m(0.8)))
				bx(put, m2.get("asphalt"), span_x, m(0.3), ALLEY_W, cx, gy + m(0.16), side * (l.get("deckHalf") + r.get("row2")[1] + ALLEY_W / 2.0))
			if cross_meter < end_meter:
				bx(put, m2.get("asphalt"), m(9.0), m(0.24), depth, cross_x, gy + m(0.13), side * (inner + depth / 2.0))
	var rows_plan = [
		{
			key = "row1", n = 1.0, side = -1.0, near = l.get("deckHalf") + r.get("row1")[0], depth = ROW1_D,
			mix = ROW1_MIX, floors = [4.0, 6.0],
		},
		{
			key = "row2", n = 2.0, side = -1.0, near = l.get("deckHalf") + r.get("row2")[0], depth = ROW2_D,
			mix = ROW2_MIX, floors = [5.0, 12.0],
		},
		{
			key = "row3", n = 3.0, side = -1.0, near = l.get("deckHalf") + r.get("row3")[0], depth = ROW3_D,
			mix = ROW3_MIX, floors = [3.0, 7.0],
		},
		{
			key = "near", n = 4.0, side = 1.0, near = l.get("deckHalf") + r.get("near")[0], depth = NEAR_ROW_D,
			mix = NEAR_MIX, floors = [2.0, 3.0], maxTop = NEAR_TOP_Y,
		},
	]
	var count = ceilf((district_end_meter + DISTRICT_METERS) / DISTRICT_METERS)
	for row in rows_plan:
		for i in Kit.count(count):
			var meter = (i + 0.5) * DISTRICT_METERS - 20.0
			if row.get("key") == "row3" and absf(meter - l.get("F").get("landmarkMeter")) > ROW3_HALF_METERS:
				continue
			if meter - DISTRICT_METERS / 2.0 > district_end_meter:
				continue
			var seed = row.get("n") * 7919.0 + i * 131.0 + (row.get("side") + 2.0) * 4517.0
			var type = pick(seed, 1.0, row.get("mix"))
			if row.get("key") == "row1":
				var mark = Kit.find(LANDMARK_AT, func(l2): return absf(l2.get("meter") - meter) <= DISTRICT_METERS / 2.0)
				if mark:
					type = mark.get("type")
			var d = {
				"cx": l.xAtMeter.call(meter), "span": DISTRICT_METERS * Cfg.CAMP_M - m(6.0), "side": row.get("side"),
				"near": row.get("near"), "depth": row.get("depth"), "gy": gy, "seed": seed,
				"floors": row.get("floors"), "maxTop": row.get("maxTop") if row.get("maxTop") != null else null,
			}
			var put = func(o = null): at.call(meter).append(o)
			var out = DISTRICTS[type].call(put, m2, d)
			districts.append({
				row = row.get("key"), side = row.get("side"), meter = meter, type = type, x = d.get("cx"),
				z = row.get("side") * (row.get("near") + row.get("depth") / 2.0), buildings = out.get("buildings"),
				top = out.get("top"),
			})
			record.call("bandung-park" if type == "taman" else "bandung-landmark" if type == "gedungSate" or type == "alunAlun" or type == "braga" else "lower-city-building", d.get("cx"), row.get("side") * (row.get("near") + row.get("depth") / 2.0), d.get("span") / 2.0, row.get("depth") / 2.0, out.get("top"), {
				district = type, row = row.get("key"), side = row.get("side"), meter = meter,
				buildings = out.get("buildings"), topY = out.get("top"), groundY = gy,
			})
	var meter = 12.0
	while meter < end_meter:
		var put = func(o = null, _a1 = null, _a2 = null, _a3 = null): at.call(meter).append(o)
		var x = l.xAtMeter.call(meter)
		var s = floorf(meter + 0.5)
		for side in [-1.0, 1.0]:
			var z_edge = side * (l.get("deckHalf") + FEEDER_EDGE + SERVICE_W * 0.5)
			street_lamp(put, m2, x, gy, z_edge + side * m(1.4), -side)
			if fmod(Kit.i32(s / 24.0), 2.0) == 0.0:
				tree(put, m2, x + m(6.0), gy, z_edge + side * m(1.2), rr(s, 2.0, 0.8, 1.15))
			if rnd(s, 3.0) < 0.55:
				parked_car(put, m2, x - m(4.0), gy, z_edge - side * m(0.4), PI / 2.0, s, 4.0)
		if fmod(Kit.i32(s / 24.0), 3.0) == 0.0:
			var zp = -(l.get("deckHalf") + FEEDER_EDGE + SERVICE_W + m(0.6))
			cyl(put, m2.get("kerb"), m(0.12), m(0.18), m(9.0), 5.0, x, gy + m(4.5), zp)
			bx(put, m2.get("trim"), m(0.14), m(0.14), m(2.4), x, gy + m(8.4), zp)
			bx(put, m2.get("trim"), m(72.0), m(0.1), m(0.1), x - m(36.0), gy + m(8.2), zp)
		meter += 24.0
	var raw = 0.0
	var welded = 0.0
	for objs in chunks:
		if not Kit.len_of(objs):
			continue
		raw += Kit.len_of(objs)
		var keys = {}
		for o in objs:
			if Kit.g(o, "material") != null:
				keys[Batch.material_key(o.get("material"))] = true
		welded += keys.size()
		Batch.add_merged_static(city_root, objs)
	var stats = {
		root = city_root, groundY = gy, chunks = chunk_count, chunkMeters = CHUNK_METERS,
		districtMeters = DISTRICT_METERS, beyondMeters = beyond, endMeter = end_meter,
		districtEndMeter = district_end_meter, raw = raw, welded = welded, districts = districts,
		types = Kit.list(Kit.set_of(districts.map(func(d): return d.get("type")))).duplicate(),
		rows = {
			row1 = r.get("row1").duplicate(), row2 = r.get("row2").duplicate(), row3 = r.get("row3").duplicate(),
			near = r.get("near").duplicate(),
		},
		nearTopY = NEAR_TOP_Y,
		maxNearTop = districts.filter(func(d): return d.get("side", NAN) > 0.0).reduce(func(v, d): return maxf(v, d.get("top")), -INF),
		pointLights = 0.0, blockers = 0.0,
	}
	return stats
