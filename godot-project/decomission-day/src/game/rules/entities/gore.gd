extends RefCounted

# port dari src/entities/gore.js

const Fx = preload("res://src/game/engine/fx.gd")
const Geo = preload("res://src/game/engine/geo.gd")
const Grp = preload("res://src/game/engine/grp.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Msh = preload("res://src/game/engine/msh.gd")
const Mth = preload("res://src/game/rules/core/mth.gd")
const Mtl = preload("res://src/game/engine/mtl.gd")
const Rig = preload("res://src/game/engine/rig.gd")
const Tex = preload("res://src/game/engine/tex.gd")

const GIB_COUNT := 64.0
const DECAL_COUNT := 44.0
const GIB_GRAV := 150.0

static var corpses = null
static var bisected = null
static var GIB_POOL = null
static var DECAL_POOL = null
static var next_gib = null
static var next_decal = null
static var GIB_GEO = null
static var CUT_GEO = null
static var _wp = null
static var _bq = null
static var _bax = null


static func _boot():
	corpses = []
	bisected = []
	GIB_POOL = []
	DECAL_POOL = []
	next_gib = 0.0
	next_decal = 0.0
	GIB_GEO = null
	CUT_GEO = null
	_wp = Vector3()
	_bq = Quaternion()
	_bax = Vector3()


static func draw_blood_decal(g = null, w = null, h = null):
	var cx = w / 2.0
	var cy = h / 2.0
	var blob = func(x, y, r, a):
		var rg = g.createRadialGradient.call(x, y, 0.0, x, y, r)
		rg.addColorStop.call(0.0, "rgba(30,170,86,%s)" % [Kit.s(a)])
		rg.addColorStop.call(0.7, "rgba(18,124,60,%s)" % [Kit.s(a * 0.8)])
		rg.addColorStop.call(1.0, "rgba(10,84,40,0)")
		g.fillStyle = rg
		g.beginPath.call()
		g.arc.call(x, y, r, 0.0, 6.283)
		g["fill"].call()
	blob.call(cx, cy, 26.0, 0.92)
	for i in 16:
		var a = Kit.rnd() * 6.283
		var d = 12.0 + Kit.rnd() * 16.0
		blob.call(cx + cos(a) * d, cy + sin(a) * d, 3.0 + Kit.rnd() * 7.0, 0.85)
	for i in 10:
		var a = Kit.rnd() * 6.283
		var d = 24.0 + Kit.rnd() * 8.0
		blob.call(cx + cos(a) * d, cy + sin(a) * d, 1.4 + Kit.rnd() * 2.4, 0.7)


static func init_gore(sc):
	var limb = Geo.cylinder(0.42, 0.3, 2.4, 6.0)
	var chunk = Geo.sphere(0.62, 7.0, 5.0)
	chunk.scale(1.25, 0.8, 1.0)
	var head = Geo.sphere(0.82, 8.0, 6.0)
	GIB_GEO = [limb, chunk, head, chunk, limb]
	for i in Kit.count(GIB_COUNT):
		var m = Mtl.lambert({color = 0x3d444c, transparent = true, opacity = 1.0})
		var mesh = Msh.new(GIB_GEO[fmod(i, GIB_GEO.size())], m)
		mesh.cast_shadow = false
		mesh.visible = false
		sc.add(mesh)
		GIB_POOL.append({
			mesh = mesh, life = 0.0, vx = 0.0, vy = 0.0, vz = 0.0, sx = 0.0, sy = 0.0, sz = 0.0, rest = false,
			bled = false, restY = 0.3, decalTone = 0x2fbf66,
		})
	CUT_GEO = Geo.circle(1.3, 12.0)
	var decal_tex = Tex.make_texture(64.0, 64.0, draw_blood_decal)
	var decal_geo = Geo.plane(1.0, 1.0)
	for i in Kit.count(DECAL_COUNT):
		var m = Mtl.basic({map = decal_tex, color = 0x2fbf66, transparent = true, opacity = 0.0, depthWrite = false})
		var mesh = Msh.new(decal_geo, m)
		mesh.rotation.x = -PI / 2.0
		mesh.visible = false
		mesh.render_order = 1.0
		sc.add(mesh)
		DECAL_POOL.append({mesh = mesh, life = 0.0})


static func spawn_blood_decal(x, z, s, tone = 0x2fbf66, ground_y = null):
	if tone == null:
		tone = 0x2fbf66
	if not DECAL_POOL.size():
		return
	var _v1 = next_decal
	next_decal += 1.0
	var d = DECAL_POOL[fmod(_v1, DECAL_POOL.size())]
	var gy = ground_y if ground_y != null else Fx.scene_ground_y(x, z, 0.0)
	d.mesh.visible = true
	d.mesh.position = Vector3(x, gy + 0.06 + Kit.rnd() * 0.03, z)
	d.mesh.rotation = Vector3(-PI / 2.0, 0.0, Kit.rnd() * 6.283)
	d.mesh.scale = Vector3(s, s, 1.0)
	d.mesh.material.color = Kit.hex(tone)
	d.mesh.material.opacity = 0.8
	d.life = 5.0 + Kit.rnd() * 2.0


static func spawn_gibs(x, y, z, count, dirx, dirz, power, tone, rest_y, decal_tone = null):
	if not GIB_POOL.size():
		return
	var dl = Kit.or_(Kit.hypot(dirx, dirz), 1.0)
	var base_ang = atan2(float(dirz) / dl, float(dirx) / dl)
	for n in Kit.count(count):
		var _v1 = next_gib
		next_gib += 1.0
		var g = GIB_POOL[fmod(_v1, GIB_POOL.size())]
		g.mesh.visible = true
		g.mesh.position = Vector3(x + Mth.rand(-1.5, 1.5), y + Mth.rand(-1.0, 2.0), z + Mth.rand(-1.5, 1.5))
		g.mesh.rotation = Vector3(Kit.rnd() * 6.283, Kit.rnd() * 6.283, Kit.rnd() * 6.283)
		g.mesh.scale = Vector3.ONE * ((0.75 + Kit.rnd() * 0.6) * (0.85 + power * 0.2))
		var ang = base_ang + Mth.rand(-1.15, 1.15)
		var spd = (13.0 + Kit.rnd() * 20.0) * power
		g.vx = cos(ang) * spd
		g.vz = sin(ang) * spd
		g.vy = 16.0 + Kit.rnd() * 22.0 * power
		g.sx = Mth.rand(-16.0, 16.0)
		g.sy = Mth.rand(-16.0, 16.0)
		g.sz = Mth.rand(-16.0, 16.0)
		g.life = 2.4 + Kit.rnd() * 1.4
		g.rest = false
		g.bled = false
		g.restY = rest_y if rest_y != null else 0.3
		g.decalTone = decal_tone if decal_tone != null else 0x2fbf66
		g.mesh.material.color = Kit.hex(tone if tone != null else 0x3d444c)
		g.mesh.material.opacity = 1.0


static func limb_tone(piv):
	var hex = [null]
	var _fn1 = func(o):
		if hex[0] == null and o.get("isMesh") and Kit.g(o, "material") != null and Kit.g(o.get("material"), "color") != null:
			hex[0] = Kit.get_hex(o.get("material").get("color"))
	piv.traverse(_fn1)
	if hex[0] == null:
		return 0x3d444c
	var c = Kit.hex(hex[0])
	c = Kit.offset_hsl(c, 0.0, 0.05, -0.12)
	return Kit.get_hex(c)


static func gib_robot(rig, group, level, dirx, dirz, rest_y):
	if not rig:
		return
	group.update_matrix_world(true)
	var sy = Kit.or_(group.scale.y, 1.0)
	var keys = null
	if level == "heavy":
		keys = ["armL", "armR", "thighL", "thighR", "head"]
	else:
		keys = [["armL", "armR", "head"][Kit.i32(Kit.rnd() * 3.0)]] if Kit.rnd() < 0.55 else []
	for key in keys:
		var piv = rig[key]
		if not piv or not piv.visible:
			continue
		_wp = piv.world_pos()
		var y_off = (1.2 if key == "head" else -2.0) * sy
		spawn_gibs(_wp.x, _wp.y + y_off, _wp.z, 1.0, dirx, dirz, 1.4 if level == "heavy" else 1.0, limb_tone(piv), rest_y)
		piv.visible = false


static func spawn_corpse(group, rig, opts = {}):
	if opts == null:
		opts = {}
	if rig:
		if rig.get("inner"):
			rig.inner.position.y = 0.0
		if rig.get("thighL"):
			rig.thighL.rotation = Vector3(0.15, 0.0, 0.0)
		if rig.get("thighR"):
			rig.thighR.rotation = Vector3(-0.1, 0.0, 0.0)
		if rig.get("shinL"):
			rig.shinL.rotation = Vector3(0.25, 0.0, 0.0)
		if rig.get("shinR"):
			rig.shinR.rotation = Vector3(0.35, 0.0, 0.0)
		if rig.get("armL"):
			rig.armL.rotation = Vector3(0.2, 0.0, 0.35)
		if rig.get("armR"):
			rig.armR.rotation = Vector3(0.2, 0.0, -0.35)
		if rig.get("head"):
			rig.head.rotation = Vector3(0.3, 0.0, 0.15)
	var mats = []
	var seen = {}
	var _fn1 = func(o):
		if not o.get("isMesh") or not Kit.g(o, "material") != null:
			return
		var arr = o.get("material") if o.get("material") is Array else [o.get("material")]
		for m in arr:
			if not seen.has(Kit.nk(m)):
				seen[m] = true
				m.transparent = true
				mats.append(m)
	group.traverse(_fn1)
	var fall_dur = 0.28 if opts.get("fast") else 0.42
	corpses.append({
		group = group, mats = mats, t = 0.0, fallDur = fall_dur,
		fallW = PI / 2.0 / fall_dur * (1.0 if Kit.rnd() < 0.5 else -1.0),
		dur = Kit.or_(opts.get("dur"), 1.7), fadeDur = 0.6, baseY = group.position.y,
	})


static func bisect_corpse(group, rig, opts = {}):
	if not rig or not rig.get("inner"):
		spawn_corpse(group, rig, opts)
		return
	var inner = rig.get("inner")
	inner.position = Vector3(0.0, 0.0, 0.0)
	inner.rotation = Vector3(0.0, 0.0, 0.0)
	var cut_y = 6.35
	var s = Kit.or_(group.scale.y, 1.0)
	var top_g = Grp.new()
	top_g.position = Vector3(group.position.x, group.position.y + cut_y * s, group.position.z)
	top_g.rotation = group.rotation
	top_g.scale = group.scale
	var inner_top = Grp.new()
	inner_top.position = Vector3(0.0, -cut_y, 0.0)
	top_g.add(inner_top)
	Rig.scene.add(top_g)
	for ch in Kit.list(inner.get_children()).duplicate():
		if ch.position.y >= 6.3:
			inner_top.add(ch)
	if rig.get("armL"):
		rig.armL.rotation = Vector3(-0.9 + Kit.rnd() * 0.5, 0.0, 0.5)
	if rig.get("armR"):
		rig.armR.rotation = Vector3(-1.25 + Kit.rnd() * 0.5, 0.0, -0.45)
	if rig.get("head"):
		rig.head.rotation = Vector3(0.35, 0.0, 0.2)
	if rig.get("thighL"):
		rig.thighL.rotation = Vector3(0.05, 0.0, 0.0)
	if rig.get("thighR"):
		rig.thighR.rotation = Vector3(-0.05, 0.0, 0.0)
	if rig.get("shinL"):
		rig.shinL.rotation = Vector3(0.05, 0.0, 0.0)
	if rig.get("shinR"):
		rig.shinR.rotation = Vector3(0.05, 0.0, 0.0)
	var mk_cut = func(parent, y, face_up):
		var m = Mtl.lambert({color = 0x14171b, emissive = Kit.hex(0xff8a2a), transparent = true, opacity = 1.0})
		var d = Msh.new(CUT_GEO, m)
		d.position.y = y
		d.rotation.x = -PI / 2.0 if face_up else PI / 2.0
		d.cast_shadow = false
		parent.add(d)
	mk_cut.call(inner_top, cut_y - 0.3, false)
	mk_cut.call(inner, cut_y - 0.25, true)
	var mats = []
	var seen = {}
	var collect = func(g):
		var _fn1 = func(o):
			if not o.get("isMesh") or not Kit.g(o, "material") != null:
				return
			var arr = o.get("material") if o.get("material") is Array else [o.get("material")]
			for m in arr:
				if not seen.has(Kit.nk(m)):
					seen[m] = true
					m.transparent = true
					mats.append(m)
		return g.traverse(_fn1)
	collect.call(group)
	collect.call(top_g)
	var dl = Kit.or_(Kit.hypot(Kit.or_(opts.get("dirx"), 0.0), Kit.or_(opts.get("dirz"), 0.0)), 1.0)
	var ax0 = float(Kit.or_(opts.get("dirx"), 0.0)) / dl
	var az0 = float(1.0 if opts.get("dirz") == null else opts.get("dirz")) / dl
	var fx = ax0 * 0.55 + az0 * 0.85
	var fz = az0 * 0.55 - ax0 * 0.85
	var fl = Kit.or_(Kit.hypot(fx, fz), 1.0)
	fx /= float(fl)
	fz /= float(fl)
	var spd = 14.0 + Kit.rnd() * 7.0
	var rest_y = opts.get("restY") if opts.get("restY") != null else 0.3
	bisected.append({
		top = top_g, bot = group, rig = rig, mats = mats, t = 0.0, vx = fx * spd,
		vy = 11.0 + Kit.rnd() * 5.0, vz = fz * spd, axX = fz, axZ = -fx,
		spinW = (4.5 + Kit.rnd() * 3.0) * (-1.0 if Kit.rnd() < 0.25 else 1.0), topRest = false,
		topRestY = rest_y + 1.6 * s, drip = 0.05, gush = 0.12, stumpY = group.position.y + (cut_y - 0.2) * s,
		standSec = 0.5 + Kit.rnd() * 0.35, fallDur = 0.38,
		fallW = PI / 2.0 / 0.38 * (1.0 if Kit.rnd() < 0.5 else -1.0), dur = 2.35, fadeDur = 0.55,
		botBaseY = group.position.y,
	})


static func update_gore(dt):
	for i in range(bisected.size() - 1, -1, -1):
		var w = bisected[i]
		w.t += dt
		if not w.get("topRest"):
			w.vy -= GIB_GRAV * 0.85 * dt
			w.top.position.x += w.get("vx") * dt
			w.top.position.y += w.get("vy") * dt
			w.top.position.z += w.get("vz") * dt
			_bax = Vector3(w.get("axX"), 0.0, w.get("axZ")).normalized()
			_bq = Quaternion(_bax, w.get("spinW") * dt)
			w.top.quaternion = _bq * w.get("top").quaternion
			w.drip -= dt
			if w.get("drip", NAN) <= 0.0:
				w.drip = 0.06
				Fx.spawn_blood_burst(w.get("top").position.x, w.get("top").position.y, w.get("top").position.z, -w.get("vx"), -w.get("vz"), 2.0, 0.5, 6.283)
			if w.get("top").position.y <= w.get("topRestY", NAN) and w.get("vy", NAN) < 0.0:
				w.top.position.y = w.get("topRestY")
				w.topRest = true
				spawn_blood_decal(w.get("top").position.x, w.get("top").position.z, 2.6 + Kit.rnd() * 1.6)
		if w.get("t", NAN) < w.get("standSec", NAN):
			var kk = float(w.get("t")) / w.get("standSec")
			if w.get("rig").get("thighL"):
				w.rig.thighL.rotation.x = 0.05 + kk * 0.3
			if w.get("rig").get("thighR"):
				w.rig.thighR.rotation.x = -0.05 - kk * 0.22
			if w.get("rig").get("shinL"):
				w.rig.shinL.rotation.x = kk * 0.5
			if w.get("rig").get("shinR"):
				w.rig.shinR.rotation.x = kk * 0.4
			w.gush -= dt
			if w.get("gush", NAN) <= 0.0:
				w.gush = 0.09
				Fx.spawn_blood_burst(w.get("bot").position.x, w.get("stumpY"), w.get("bot").position.z, 0.0, 0.0, 2.0, 0.75, 6.283)
		elif w.get("t", NAN) < w.get("standSec") + w.get("fallDur"):
			w.get("bot").turn_x(w.get("fallW") * dt)
		var fade_start = w.get("dur") - w.get("fadeDur")
		if w.get("t", NAN) > fade_start:
			var k = maxf(0.0, 1.0 - float(w.get("t") - fade_start) / w.get("fadeDur"))
			for m in w.get("mats"):
				m.opacity = k
			w.bot.position.y = w.get("botBaseY") - (1.0 - k) * 4.0
			w.top.position.y -= dt * 3.0
		if w.get("t", NAN) >= w.get("dur", NAN):
			for m in w.get("mats"):
				m.dispose()
			Rig.scene.remove(w.get("top"))
			Rig.scene.remove(w.get("bot"))
			bisected.remove_at(i)
	for i in range(corpses.size() - 1, -1, -1):
		var c = corpses[i]
		c.t += dt
		if c.get("t", NAN) < c.get("fallDur", NAN):
			c.get("group").turn_x(c.get("fallW") * dt)
		var fade_start = c.get("dur") - c.get("fadeDur")
		if c.get("t", NAN) > fade_start:
			var k = maxf(0.0, 1.0 - float(c.get("t") - fade_start) / c.get("fadeDur"))
			for m in c.get("mats"):
				m.opacity = k
			c.group.position.y = c.get("baseY") - (1.0 - k) * 4.0
		if c.get("t", NAN) >= c.get("dur", NAN):
			for m in c.get("mats"):
				m.dispose()
			Rig.scene.remove(c.get("group"))
			corpses.remove_at(i)
	for k in GIB_POOL.size():
		var g = GIB_POOL[k]
		if g.get("life", NAN) <= 0.0:
			continue
		g.life -= dt
		if not g.get("rest"):
			g.vy -= GIB_GRAV * dt
			g.mesh.position.x += g.get("vx") * dt
			g.mesh.position.y += g.get("vy") * dt
			g.mesh.position.z += g.get("vz") * dt
			g.mesh.rotation.x += g.get("sx") * dt
			g.mesh.rotation.y += g.get("sy") * dt
			g.mesh.rotation.z += g.get("sz") * dt
			if g.get("mesh").position.y <= g.get("restY", NAN):
				g.mesh.position.y = g.get("restY")
				if not g.get("bled") and g.get("vy", NAN) < -6.0:
					g.bled = true
					spawn_blood_decal(g.get("mesh").position.x, g.get("mesh").position.z, 1.8 + Kit.rnd() * 1.8, g.get("decalTone"), g.get("restY") - 0.3)
				g.vy = -g.get("vy") * 0.3
				g.vx *= 0.5
				g.vz *= 0.5
				g.sx *= 0.4
				g.sy *= 0.4
				g.sz *= 0.4
				if absf(g.get("vy")) < 3.0:
					g.rest = true
					g.vy = 0.0
		if g.get("life", NAN) < 0.5:
			g.mesh.material.opacity = maxf(0.0, g.get("life") / 0.5)
		if g.get("life", NAN) <= 0.0:
			g.mesh.visible = false
			g.mesh.material.opacity = 1.0
	for k in DECAL_POOL.size():
		var d = DECAL_POOL[k]
		if d.get("life", NAN) <= 0.0:
			continue
		d.life -= dt
		d.mesh.material.opacity = minf(1.0, d.get("life")) * 0.8
		if d.get("life", NAN) <= 0.0:
			d.mesh.visible = false


static func drift_gore(dx, keep = null):
	if not dx:
		return
	var move = func(o):
		if not o or not o.visible:
			return
		if keep and keep.call(o.position.x, o.position.z):
			return
		o.position.x -= dx
	for g in GIB_POOL:
		if g.get("life", NAN) > 0.0:
			move.call(g.get("mesh"))
	for d in DECAL_POOL:
		if d.get("life", NAN) > 0.0:
			move.call(d.get("mesh"))
	for c in corpses:
		move.call(c.get("group"))
	for w in bisected:
		move.call(w.get("top"))
		move.call(w.get("bot"))


static func reset_gore():
	for c in corpses:
		for m in c.get("mats"):
			m.dispose()
		Rig.scene.remove(c.get("group"))
	corpses.clear()
	for w in bisected:
		for m in w.get("mats"):
			m.dispose()
		Rig.scene.remove(w.get("top"))
		Rig.scene.remove(w.get("bot"))
	bisected.clear()
	for g in GIB_POOL:
		g.life = 0.0
		g.mesh.visible = false
		g.mesh.material.opacity = 1.0
	for d in DECAL_POOL:
		d.life = 0.0
		d.mesh.visible = false
	next_gib = 0.0
	next_decal = 0.0
