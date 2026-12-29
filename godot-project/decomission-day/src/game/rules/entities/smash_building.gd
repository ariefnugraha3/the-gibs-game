extends RefCounted

# port dari src/entities/smashBuilding.js

const Fx = preload("res://src/game/engine/fx.gd")
const Geo = preload("res://src/game/engine/geo.gd")
const Gore = preload("res://src/game/rules/entities/gore.gd")
const Grp = preload("res://src/game/engine/grp.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Msh = preload("res://src/game/engine/msh.gd")
const Mth = preload("res://src/game/rules/core/mth.gd")
const Mtl = preload("res://src/game/engine/mtl.gd")
const Palette = preload("res://src/game/engine/palette_.gd")
const Rig = preload("res://src/game/engine/rig.gd")
const Sfx = preload("res://src/game/engine/sfx.gd")

const GRAV := 150.0
const REST_EPS := 26.0
const DUST_SEC := 0.9
const RUBBLE := 0x8a8378

static var MAT = null


static func _boot():
	MAT = null


static func mats():
	if MAT == null:
		MAT = {
			"wall": Mtl.lambert({color = 0x8a7f6a}), "trim": Mtl.lambert({color = Palette.PAL.concrete}),
			"roof": Mtl.lambert({color = 0x54585e}), "dark": Mtl.basic({color = 0x17181c}),
			"glass": Mtl.lambert({color = Palette.PAL.screenBg}),
			"sign": Mtl.lambert({color = Palette.PAL.amber}), "steel": Mtl.lambert({color = Palette.PAL.steel}),
		}
	return MAT


static func build_smash_ruko_mesh(w = 66.0, d = 44.0, h = 34.0):
	if w == null:
		w = 66.0
	if d == null:
		d = 44.0
	if h == null:
		h = 34.0
	var m = mats()
	var group = Grp.new()
	var parts = []
	var hw = w / 2.0
	var hd = d / 2.0
	var add = func(w2, h2, d2, x, y, z, mat, no_shadow = null):
		var m2 = Msh.new(Geo.box(w2, h2, d2), mat)
		m2.position = Vector3(x, y, z)
		if not no_shadow:
			m2.cast_shadow = true
			m2.receive_shadow = true
		group.add(m2)
		parts.append({mesh = m2, w = w2, h = h2, d = d2, ox = x, oy = y, oz = z})
		return m2
	var g = 15.0
	var slab = 3.0
	var u = h - g - slab
	add.call(16.0, g, 3.0, -hw + 8.0, g / 2.0, hd, m.get("wall"))
	add.call(16.0, g, 3.0, hw - 8.0, g / 2.0, hd, m.get("wall"))
	add.call(w, 4.0, 3.0, 0.0, g - 2.0, hd, m.get("trim"))
	add.call(w - 34.0, g - 5.0, 1.0, 0.0, (g - 5.0) / 2.0, hd - 1.6, m.get("dark"), true)
	add.call(3.0, g, d, -hw, g / 2.0, 0.0, m.get("wall"))
	add.call(3.0, g, d, hw, g / 2.0, 0.0, m.get("wall"))
	add.call(w, g, 3.0, 0.0, g / 2.0, -hd, m.get("wall"))
	add.call(5.0, g, 5.0, 0.0, g / 2.0, -6.0, m.get("trim"))
	add.call(w + 4.0, slab, d + 4.0, 0.0, g + slab / 2.0, 0.0, m.get("trim"))
	add.call(w - 20.0, 7.0, 1.5, 0.0, g + 5.0, hd + 2.2, m.get("sign"), true)
	var uy = g + slab + u / 2.0
	add.call(w, u, 3.0, 0.0, uy, hd, m.get("wall"))
	for wx in [-20.0, 0.0, 20.0]:
		add.call(14.0, 7.0, 0.8, wx, uy + 1.0, hd + 1.7, m.get("glass"), true)
	add.call(3.0, u, d, -hw, uy, 0.0, m.get("wall"))
	add.call(3.0, u, d, hw, uy, 0.0, m.get("wall"))
	add.call(w, u, 3.0, 0.0, uy, -hd, m.get("wall"))
	add.call(w + 6.0, slab, d + 6.0, 0.0, h + slab / 2.0, 0.0, m.get("roof"))
	add.call(w + 6.0, 5.0, 2.0, 0.0, h + slab + 2.5, hd + 2.0, m.get("trim"), true)
	add.call(11.0, 7.0, 11.0, hw - 14.0, h + slab + 3.5, -hd + 12.0, m.get("steel"))
	return {group = group, parts = parts}


static func spawn_smash_building(x, z, yaw = 0.0, size = null):
	var _d1 = build_smash_ruko_mesh(size.w, size.get("d"), size.get("h")) if size else build_smash_ruko_mesh()
	var group = _d1.get("group")
	var parts = _d1.get("parts")
	group.position = Vector3(x, 0.0, z)
	group.rotation.y = yaw
	Rig.scene.add(group)
	return {group = group, parts = parts, x = x, z = z, smashed = false, active = false, dustT = 0.0, t = 0.0}


static func smash_building(b, dir_x, dir_z):
	if not b or b.get("smashed"):
		return false
	b.smashed = true
	b.active = true
	b.dustT = DUST_SEC
	b.t = 0.0
	var dl = Kit.or_(Kit.hypot(dir_x, dir_z), 1.0)
	var dx = float(dir_x) / dl
	var dz = float(dir_z) / dl
	var ex = 0.0
	var ez = 0.0
	var ey = 0.0
	for p in b.get("parts"):
		ex = maxf(ex, absf(p.get("ox")) + p.w / 2.0)
		ez = maxf(ez, absf(p.get("oz")) + p.get("d") / 2.0)
		ey = maxf(ey, p.get("oy") + p.get("h") / 2.0)
	var hx = -dx * ex
	var hz = -dz * ez
	var hy = 9.0
	for p in b.get("parts"):
		var rx = p.get("ox") - hx
		var ry = p.get("oy") - hy
		var rz = p.get("oz") - hz
		var d = Kit.hypot(rx, rz)
		var kick = maxf(0.0, 1.0 - d / (ex + ez))
		var ol = Kit.or_(d, 1.0)
		if kick < 0.12 and p.get("oy", NAN) < ey * 0.4:
			p.mesh.rotation = Vector3(Mth.rand(-0.06, 0.06), 0.0, Mth.rand(-0.05, 0.05))
			p.rest = true
			continue
		if ry > 10.0:
			p.vx = dx * (14.0 + 24.0 * kick) + Mth.rand(-9.0, 9.0)
			p.vy = -(6.0 + 26.0 * kick)
			p.vz = dz * (14.0 + 24.0 * kick) + Mth.rand(-9.0, 9.0)
		else:
			p.vx = dx * (18.0 + 44.0 * kick) + float(rx) / ol * 22.0 * kick + Mth.rand(-10.0, 10.0)
			p.vy = 14.0 + 40.0 * kick + Mth.rand(0.0, 10.0)
			p.vz = dz * (18.0 + 44.0 * kick) + float(rz) / ol * 22.0 * kick + Mth.rand(-10.0, 10.0)
		p.wx = Mth.rand(-4.5, 4.5)
		p.wy = Mth.rand(-3.0, 3.0)
		p.wz = Mth.rand(-4.5, 4.5)
		p.rest = false
	var wx = b.get("group").position.x
	var wz = b.get("group").position.z
	for i in 10:
		Fx.spawn_ground_puff(wx + Mth.rand(-ex, ex), wz + Mth.rand(-ez, ez), 0xa89c88, 7.0 + Kit.rnd() * 6.0, 2.0 + Kit.rnd() * 14.0)
	Gore.spawn_gibs(wx - dx * ez, 14.0, wz - dz * ez, 14.0, dx, dz, 2.4, RUBBLE, 0.4, RUBBLE)
	Sfx.play_sfx(Sfx.sfx_building_smash, 0.75)
	return true


static func update_smash_building(b, dt):
	if not b or not b.get("active"):
		return
	b.t += dt
	var moving = false
	for p in b.get("parts"):
		if p.get("rest"):
			continue
		p.vy -= GRAV * dt
		var m = p.get("mesh")
		m.position.x += p.get("vx") * dt
		m.position.y += p.get("vy") * dt
		m.position.z += p.get("vz") * dt
		m.rotation.x += p.get("wx") * dt
		m.rotation.y += p.get("wy") * dt
		m.rotation.z += p.get("wz") * dt
		if m.position.y <= 1.5 and p.get("vy", NAN) < 0.0:
			if -p.get("vy") < REST_EPS:
				settle_part(p)
			else:
				m.position.y = 1.5
				p.vy = -p.get("vy") * 0.26
				p.vx *= 0.5
				p.vz *= 0.5
				p.wx *= 0.4
				p.wy *= 0.4
				p.wz *= 0.4
				moving = true
		else:
			moving = true
	if b.get("dustT", NAN) > 0.0:
		b.dustT -= dt
		if Kit.rnd() < 0.5:
			Fx.spawn_ground_puff(b.get("group").position.x + Mth.rand(-40.0, 40.0), b.get("group").position.z + Mth.rand(-28.0, 28.0), 0xa89c88, 5.0 + Kit.rnd() * 5.0, 2.0 + Kit.rnd() * 8.0)
	if not moving and b.get("dustT", NAN) <= 0.0:
		b.active = false


static func settle_part(p):
	var m = p.get("mesh")
	var ry = m.rotation.y
	m.rotation_order = EULER_ORDER_YXZ
	var vert = null
	if p.get("h", NAN) <= p.w and p.get("h", NAN) <= p.get("d", NAN):
		m.rotation = Vector3(0.0, ry, 0.0)
		vert = p.get("h")
	elif p.get("d", NAN) <= p.w:
		m.rotation = Vector3(PI / 2.0, ry, 0.0)
		vert = p.get("d")
	else:
		m.rotation = Vector3(0.0, ry, PI / 2.0)
		vert = p.w
	m.position.y = vert / 2.0
	p.rest = true


static func reset_smash_building(b):
	if not b:
		return
	for p in b.get("parts"):
		p.mesh.position = Vector3(p.get("ox"), p.get("oy"), p.get("oz"))
		p.get("mesh").rotation_order = EULER_ORDER_XYZ
		p.mesh.rotation = Vector3(0.0, 0.0, 0.0)
		p.rest = false
	b.smashed = false
	b.active = false
	b.dustT = 0.0
	b.t = 0.0
