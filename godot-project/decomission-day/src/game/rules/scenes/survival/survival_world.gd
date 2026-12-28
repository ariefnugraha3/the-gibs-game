extends RefCounted

# port dari src/scenes/survival/world.js

const Cfg = preload("res://src/game/engine/cfg.gd")
const Coll = preload("res://src/game/engine/coll.gd")
const Decor = preload("res://src/game/rules/world/decor.gd")
const Facades = preload("res://src/game/engine/facades.gd")
const Fx = preload("res://src/game/engine/fx.gd")
const Geo = preload("res://src/game/engine/geo.gd")
const Grp = preload("res://src/game/engine/grp.gd")
const Inst = preload("res://src/game/engine/inst.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Lamp = preload("res://src/game/engine/lamp.gd")
const Lighting = preload("res://src/game/engine/lighting.gd")
const Msh = preload("res://src/game/engine/msh.gd")
const Mth = preload("res://src/game/rules/core/mth.gd")
const Mtl = preload("res://src/game/engine/mtl.gd")
const Nav = preload("res://src/game/engine/nav.gd")
const Rig = preload("res://src/game/engine/rig.gd")
const Spr = preload("res://src/game/engine/spr.gd")
const Tex = preload("res://src/game/engine/tex.gd")

const FENCE_H := 16.0
const ROAD_W := 90.0
const PARK_GATE := {x = -620.0, z = 0.0, halfSpan = 42.0}
const PARK_WEST_CORRIDOR := {maxX = -700.0, halfZ = 150.0}
const PARK_VAULT := {x = 200.0, z = 0.0, r = 74.0}
const PARK_HARDLINE_RING := 230.0
const FOG_H := 26.0
const FOG_DISK_R := 1800.0
const FOG_MAX_OPACITY := 0.72
const MONAS_HALF := 22.0

static var PARK = null
static var PARK_HARDLINE_PADS = null
static var PARK_RESERVED = null
static var park_root = null
static var FOUNTAIN = null
static var tree_colliders = null
static var fog_canopy = null
static var fog_canopy_mat = null
static var monas_top = null
static var monas_flame = null
static var monas_flame_light = null
static var monas_flame_glow = null
static var monas_stone_mat = null
static var monas_marble_mat = null
static var collapse = null
static var MONAS_HINGE = null
static var debris_geo = null
static var park_built = null
static var nav_vault = null


static func _boot():
	PARK = {hx = 620.0, hz = 340.0}
	var _fn1 = func(i):
		var a = i / 4.0 * PI * 2.0 + PI / 4.0
		return {x = cos(a) * PARK_HARDLINE_RING, z = sin(a) * PARK_HARDLINE_RING, r = 34.0, index = i}
	PARK_HARDLINE_PADS = [0.0, 1.0, 2.0, 3.0].map(_fn1)
	PARK_RESERVED = [PARK_VAULT] + PARK_HARDLINE_PADS
	park_root = null
	FOUNTAIN = {x = -620.0 * 0.55, z = 0.0, r = 47.0, topY = 3.2}
	tree_colliders = []
	fog_canopy = null
	fog_canopy_mat = null
	monas_top = null
	monas_flame = null
	monas_flame_light = null
	monas_flame_glow = null
	monas_stone_mat = null
	monas_marble_mat = null
	collapse = null
	MONAS_HINGE = {x = 6.5, y = 8.0}
	debris_geo = null
	park_built = false
	nav_vault = null


static func build_survival_world():
	Tex.ground_mode("park", "")
	park_root = Grp.new()
	park_root.name = "monas-park-medan-merdeka"
	Rig.scene.add(park_root)
	create_ground()
	create_park_roads()
	create_fence()
	create_park_props()
	create_monas()
	create_city()
	create_fog_canopy()
	return park_root


static func create_fog_canopy():
	var clear_r = Kit.or_(Cfg.data.survival.get("monasFogClearMeters"), 20.0) * Cfg.CAMP_M
	var feather_r = 10.0 * Cfg.CAMP_M
	var tex = Tex.fog_canopy_texture(clear_r, feather_r, FOG_DISK_R)
	fog_canopy_mat = Mtl.basic({map = tex, transparent = true, opacity = 0.0, depthWrite = false, side = Mtl.DOUBLE_SIDE, fog = false})
	var disk = Msh.new(Geo.circle(FOG_DISK_R, 72.0), fog_canopy_mat)
	disk.rotation.x = -PI / 2.0
	disk.frustum_culled = false
	fog_canopy = Grp.new()
	fog_canopy.position = Vector3(0.0, FOG_H, 0.0)
	fog_canopy.add(disk)
	fog_canopy.visible = false
	fog_canopy.render_order = 3.0
	park_root.add(fog_canopy)


static func set_fog_canopy(k):
	if not fog_canopy_mat:
		return
	fog_canopy_mat.opacity = k * FOG_MAX_OPACITY
	fog_canopy.visible = k > 0.002


static func drift_fog_canopy(dt):
	if fog_canopy and fog_canopy.visible:
		fog_canopy.rotation.y += dt * 0.06


static func create_monas():
	var monas = Grp.new()
	var marble_tex = Tex.surf("marble")
	var _fn2 = func(g = null, w = null, h = null):
		g.fillStyle = "rgb(128,128,128)"
		g.fillRect.call(0.0, 0.0, w, h)
		for i in 40:
			var v = Kit.i32(110.0 + Kit.rnd() * 40.0)
			g.strokeStyle = "rgb(%s,%s,%s)" % [Kit.s(v), Kit.s(v), Kit.s(v)]
			g.lineWidth = 1.0 + Kit.rnd() * 2.5
			var x = Kit.rnd() * w
			g.beginPath.call()
			g.move_to(x, 0.0)
			g.line_to(x + Mth.rand(-10.0, 10.0), h)
			g.stroke.call()
		Tex.noise_height(128.0, 26.0, 160.0, 1.0, 4.0).call(g, w, h)
	var marble_nrm = Tex.make_normal_map(128.0, 256.0, _fn2, 1.1)
	var marble = Mtl.phong({map = marble_tex, normalMap = marble_nrm, shininess = 18.0, specular = 0x2f2b26})
	var stone = Mtl.phong({color = 0x8f8a80, shininess = 8.0, specular = 0x1c1a17})
	monas_marble_mat = marble
	monas_stone_mat = stone
	var top = Grp.new()
	top.position = Vector3(MONAS_HINGE.x, MONAS_HINGE.y, 0.0)
	monas.add(top)
	monas_top = top
	var add = func(geo, mat, y, extra = null):
		var m = Msh.new(geo, mat)
		m.position.y = y
		m.cast_shadow = true
		m.receive_shadow = true
		if extra:
			extra.call(m)
		monas.add(m)
	var add_top = func(geo, mat, y, extra):
		var m = Msh.new(geo, mat)
		m.position = Vector3(-MONAS_HINGE.x, y - MONAS_HINGE.y, 0.0)
		m.cast_shadow = true
		m.receive_shadow = true
		if extra:
			extra.call(m)
		top.add(m)
		return m
	add.call(Geo.box(44.0, 2.0, 44.0), stone, 1.0)
	add.call(Geo.box(40.0, 3.0, 40.0), stone, 3.5)
	add.call(Geo.box(30.0, 3.0, 30.0), marble, 6.5)
	add_top.call(Geo.cylinder(5.6, 7.4, 6.0, 4.0, 1.0), marble, 11.0, func(m = null, _a1 = null, _a2 = null): m.rotation.y = PI / 4.0)
	add_top.call(Geo.cylinder(3.4, 5.6, 50.0, 4.0, 1.0), marble, 39.0, func(m = null, _a1 = null, _a2 = null): m.rotation.y = PI / 4.0)
	add_top.call(Geo.cylinder(10.0, 4.0, 6.0, 8.0, 1.0, false), marble, 66.0, func(m = null, _a1 = null, _a2 = null): m.rotation.y = PI / 8.0)
	var flame = Msh.new(Geo.cone(4.0, 15.0, 8.0), Mtl.phong({color = 0xffd700, emissive = 0xffa028, emissiveIntensity = 1.35, shininess = 90.0, specular = 0xfff2c0}))
	flame.position = Vector3(-MONAS_HINGE.x, 76.5 - MONAS_HINGE.y, 0.0)
	top.add(flame)
	monas_flame = flame
	var flame_light = Lamp.new(0xffc36b, 1.1, 420.0, 2.0)
	flame_light.position = Vector3(-MONAS_HINGE.x, 80.0 - MONAS_HINGE.y, 0.0)
	top.add(flame_light)
	Lighting.register_stage_light("survival", flame_light)
	monas_flame_light = flame_light
	Decor.set_flame_light(flame_light)
	var _fn3 = func(g = null, _a1 = null, _a2 = null):
		var rg = g.createRadialGradient.call(32.0, 32.0, 2.0, 32.0, 32.0, 31.0)
		rg.addColorStop.call(0.0, "rgba(255,190,90,0.9)")
		rg.addColorStop.call(0.4, "rgba(255,140,40,0.35)")
		rg.addColorStop.call(1.0, "rgba(255,120,30,0)")
		g.fillStyle = rg
		g.fillRect.call(0.0, 0.0, 64.0, 64.0)
	var glow_tex = Tex.make_texture(64.0, 64.0, _fn3)
	var flame_glow = Spr.new(Mtl.sprite({map = glow_tex, transparent = true, blending = Mtl.ADDITIVE, depthWrite = false, toneMapped = false}))
	flame_glow.position = Vector3(-MONAS_HINGE.x, 78.0 - MONAS_HINGE.y, 0.0)
	flame_glow.scale = Vector3(30.0, 30.0, 1.0)
	top.add(flame_glow)
	monas_flame_glow = flame_glow
	Decor.set_flame_glow(flame_glow)
	park_root.add(monas)


static func start_monas_collapse():
	if not monas_top or collapse != null:
		return
	collapse = {
		t = 0.0, phase = "tremble", impacted = false, dustCd = 0.0, debris = [],
		tremble = Kit.or_(Cfg.data.survival.get("monasCollapseTrembleSec"), 1.4),
		topple = Kit.or_(Cfg.data.survival.get("monasCollapseToppleSec"), 2.2),
		settle = Kit.or_(Cfg.data.survival.get("monasCollapseSettleSec"), 1.6),
	}
	Decor.set_flame_light(null)
	Decor.set_flame_glow(null)
	debris_geo = Geo.box(3.4, 3.4, 3.4)


static func spawn_debris(x, z, n, power):
	if not debris_geo:
		return
	for i in Kit.count(n):
		var m = Msh.new(debris_geo, monas_stone_mat if fmod(i, 3.0) == 0.0 else monas_marble_mat)
		var s = 0.5 + Kit.rnd() * 1.4
		m.scale = Vector3.ONE * s
		m.position = Vector3(x + Mth.rand(-8.0, 8.0), 6.0 + Kit.rnd() * 20.0, z + Mth.rand(-8.0, 8.0))
		m.cast_shadow = true
		var ang = Kit.rnd() * PI * 2.0
		var sp = (10.0 + Kit.rnd() * 26.0) * power
		collapse.get("debris").append({
			mesh = m, vx = cos(ang) * sp, vz = sin(ang) * sp, vy = 10.0 + Kit.rnd() * 26.0 * power,
			rx = Mth.rand(-6.0, 6.0), ry = Mth.rand(-6.0, 6.0), rz = Mth.rand(-6.0, 6.0),
			rest = 0.7 + Kit.rnd() * s * 0.7,
		})
		park_root.add(m)


static func update_debris(dt):
	for d in collapse.get("debris"):
		if d.get("done"):
			continue
		d.vy -= 62.0 * dt
		d.mesh.position.x += d.get("vx") * dt
		d.mesh.position.y += d.get("vy") * dt
		d.mesh.position.z += d.get("vz") * dt
		d.mesh.rotation.x += d.get("rx") * dt
		d.mesh.rotation.y += d.get("ry") * dt
		d.mesh.rotation.z += d.get("rz") * dt
		if d.get("mesh").position.y <= d.get("rest", NAN):
			d.mesh.position.y = d.get("rest")
			if d.get("vy", NAN) < -6.0:
				d.vy *= -0.32
				d.vx *= 0.5
				d.vz *= 0.5
				d.rx *= 0.4
				d.ry *= 0.4
				d.rz *= 0.4
			else:
				d.vy = 0.0
				d.vx *= 0.7
				d.vz *= 0.7
				d.done = true


static func update_monas_collapse(dt):
	if collapse == null:
		return false
	var c = collapse
	c.t += dt
	update_debris(dt)
	if c.get("phase") == "tremble":
		var k = minf(1.0, float(c.get("t")) / c.get("tremble"))
		var amp = 0.006 + k * k * 0.05
		monas_top.rotation.z = (Kit.rnd() - 0.5) * amp + sin(c.get("t") * 47.0) * amp * 0.5
		monas_top.rotation.x = (Kit.rnd() - 0.5) * amp * 0.6
		monas_top.position.y = MONAS_HINGE.y + sin(c.get("t") * 60.0) * k * 0.4
		Rig.add_cam_shake(0.5 + k * 3.5)
		if monas_flame_light:
			monas_flame_light.intensity = 1.1 * (1.0 - k * 0.6) * (0.6 + Kit.rnd() * 0.4)
		c.dustCd -= dt
		if c.get("dustCd", NAN) <= 0.0:
			c.dustCd = 0.12
			var a = Kit.rnd() * PI * 2.0
			var r = 16.0 + Kit.rnd() * 10.0
			Fx.spawn_ground_puff(cos(a) * r, sin(a) * r, 0x6b6155, 14.0 + Kit.rnd() * 10.0, 3.0 + Kit.rnd() * 8.0)
		if c.get("t", NAN) >= c.get("tremble", NAN):
			c.phase = "topple"
			c.t = 0.0
			monas_top.position.y = MONAS_HINGE.y
	elif c.get("phase") == "topple":
		var u = minf(1.0, float(c.get("t")) / c.get("topple"))
		var target = PI / 2.0 + 0.14
		monas_top.rotation.z = -target * (u * u)
		monas_top.rotation.x = sin(u * PI) * 0.05
		Rig.add_cam_shake(1.2 + u * 1.5)
		c.dustCd -= dt
		if c.get("dustCd", NAN) <= 0.0 and u < 0.95:
			c.dustCd = 0.05
			var reach = MONAS_HINGE.x + 20.0 + u * 55.0
			Fx.spawn_ground_puff(reach + Mth.rand(-10.0, 10.0), Mth.rand(-12.0, 12.0), 0x6b6155, 16.0 + Kit.rnd() * 12.0, 2.0 + Kit.rnd() * 6.0)
		if not c.get("impacted") and u >= 0.9:
			c.impacted = true
			var tip_x = MONAS_HINGE.x + 46.0
			Rig.add_cam_shake(11.0)
			for i in 7:
				var fx = MONAS_HINGE.x + 8.0 + i * 8.0
				Fx.spawn_ground_puff(fx + Mth.rand(-6.0, 6.0), Mth.rand(-16.0, 16.0), 0x7a7064, 34.0 + Kit.rnd() * 22.0, 3.0 + Kit.rnd() * 8.0)
			Fx.spawn_ground_puff(tip_x, 0.0, 0x8a8175, 90.0, 4.0)
			spawn_debris(tip_x - 6.0, 0.0, 16.0, 1.3)
			spawn_debris(MONAS_HINGE.x + 20.0, 0.0, 10.0, 0.9)
			if monas_flame:
				monas_flame.visible = false
			if monas_flame_glow:
				monas_flame_glow.visible = false
			if monas_flame_light:
				monas_flame_light.intensity = 0.0
		if c.get("t", NAN) >= c.get("topple", NAN):
			monas_top.rotation.z = -target
			c.phase = "settle"
			c.t = 0.0
	else:
		var u = minf(1.0, float(c.get("t")) / c.get("settle"))
		var target = PI / 2.0 + 0.14
		monas_top.rotation.z = -target + sin(u * PI * 3.0) * (1.0 - u) * 0.05
		if u < 0.4:
			Rig.add_cam_shake(2.2 * (1.0 - u / 0.4))
		c.dustCd -= dt
		if c.get("dustCd", NAN) <= 0.0 and u < 0.6:
			c.dustCd = 0.14
			Fx.spawn_ground_puff(MONAS_HINGE.x + 10.0 + Kit.rnd() * 50.0, Mth.rand(-14.0, 14.0), 0x6b6155, 20.0 + Kit.rnd() * 14.0, 2.0 + Kit.rnd() * 10.0)
		if c.get("t", NAN) >= c.get("settle", NAN):
			return true
	return false


static func reset_monas_collapse():
	if collapse != null:
		for d in collapse.get("debris"):
			park_root.remove(d.get("mesh"))
		collapse = null
	if debris_geo:
		debris_geo.dispose()
		debris_geo = null
	if monas_top:
		monas_top.rotation = Vector3(0.0, 0.0, 0.0)
		monas_top.position = Vector3(MONAS_HINGE.x, MONAS_HINGE.y, 0.0)
	if monas_flame:
		monas_flame.visible = true
	if monas_flame_glow:
		monas_flame_glow.visible = true
		Decor.set_flame_glow(monas_flame_glow)
	if monas_flame_light:
		monas_flame_light.intensity = 1.1
		Decor.set_flame_light(monas_flame_light)


static func create_ground():
	var base_tex = Tex.surf("dirt")
	var base = Msh.new(Geo.plane(5000.0, 5000.0), Mtl.phong({map = base_tex, shininess = 4.0, specular = 0x0c0b09}))
	base.rotation.x = -PI / 2.0
	base.position.y = -0.5
	base.receive_shadow = true
	park_root.add(base)
	var grass_tex = Tex.surf("grass")
	var grass_nrm = Tex.make_normal_map(128.0, 128.0, Tex.noise_height(128.0, 46.0, 700.0, 1.0, 4.0), 1.3)
	var grass = Msh.new(Geo.plane(PARK.get("hx") * 2.0, PARK.get("hz") * 2.0), Mtl.phong({map = grass_tex, normalMap = grass_nrm, shininess = 2.0, specular = 0x0a0f08}))
	grass.rotation.x = -PI / 2.0
	grass.receive_shadow = true
	park_root.add(grass)
	var _fn2 = func(g = null, w = null, h = null):
		Tex.noise_height(128.0, 34.0, 420.0, 1.0, 4.0).call(g, w, h)
		g.strokeStyle = "rgb(70,70,70)"
		for i in 5:
			g.lineWidth = 1.0 + Kit.rnd()
			var x = Kit.rnd() * w
			var y = Kit.rnd() * h
			g.beginPath.call()
			g.move_to(x, y)
			for s in 4:
				x += Mth.rand(-16.0, 16.0)
				y += Mth.rand(-16.0, 16.0)
				g.line_to(x, y)
			g.stroke.call()
	var asphalt_nrm = Tex.make_normal_map(128.0, 128.0, _fn2, 1.6)
	var asphalt_draw = func(vertical):
		var _fn3 = func(g, w, h):
			g.fillStyle = "#26262a"
			g.fillRect.call(0.0, 0.0, w, h)
			Tex.speckle(g, w, h, ["#1e1e22", "#2e2e33", "#232327", "#333338"], 300.0, 1.0, 5.0)
			for i in 6:
				g.globalAlpha = 0.12 + Kit.rnd() * 0.12
				g.fillStyle = "#0c0c0e"
				g.beginPath.call()
				g.ellipse.call(Kit.rnd() * w, Kit.rnd() * h, 8.0 + Kit.rnd() * 22.0, 5.0 + Kit.rnd() * 12.0, Kit.rnd() * 3.0, 0.0, PI * 2.0)
				g["fill"].call()
			g.globalAlpha = 1.0
			g.strokeStyle = "rgba(10,10,12,0.65)"
			for i in 5:
				g.lineWidth = 0.8 + Kit.rnd()
				var x = Kit.rnd() * w
				var y = Kit.rnd() * h
				g.beginPath.call()
				g.move_to(x, y)
				for s in 4:
					x += Mth.rand(-18.0, 18.0)
					y += Mth.rand(-18.0, 18.0)
					g.line_to(x, y)
				g.stroke.call()
			g.fillStyle = "rgba(206,200,180,0.55)"
			if vertical:
				var y = 0.0
				while y < h:
					g.fillRect.call(w / 2.0 - 2.0, y, 4.0, 34.0)
					y += 64.0
			else:
				var x = 0.0
				while x < w:
					g.fillRect.call(x, h / 2.0 - 2.0, 34.0, 4.0)
					x += 64.0
		return _fn3
	var ox = PARK.get("hx") + ROAD_W / 2.0
	var oz = PARK.get("hz") + ROAD_W / 2.0
	var len_x = PARK.get("hx") * 2.0 + ROAD_W * 2.0
	var len_z = PARK.get("hz") * 2.0 + ROAD_W * 2.0
	var mk_road = func(w, d, x, z):
		var along = w > d
		var tex = Tex.surf("asphalt")
		Tex.road_marks(park_root, w if along else d, d if along else w, x, 0.03, z, not along)
		var r = Msh.new(Geo.plane(w, d), Mtl.phong({map = tex, normalMap = asphalt_nrm, shininess = 6.0, specular = 0x101014}))
		r.rotation.x = -PI / 2.0
		r.position = Vector3(x, 0.02, z)
		r.receive_shadow = true
		park_root.add(r)
	mk_road.call(len_x, ROAD_W, 0.0, -oz)
	mk_road.call(len_x, ROAD_W, 0.0, oz)
	mk_road.call(ROAD_W, len_z, -ox, 0.0)
	mk_road.call(ROAD_W, len_z, ox, 0.0)
	var curb_mat = Mtl.phong({color = 0x55534e, shininess = 6.0})
	var mk_curb = func(w, d, x, z):
		var c_b = Msh.new(Geo.box(w, 1.4, d), curb_mat)
		c_b.position = Vector3(x, 0.7, z)
		c_b.receive_shadow = true
		park_root.add(c_b)
	var co = ROAD_W + 1.5
	mk_curb.call(len_x + 6.0, 3.0, 0.0, -(PARK.get("hz") + co))
	mk_curb.call(len_x + 6.0, 3.0, 0.0, PARK.get("hz") + co)
	mk_curb.call(3.0, len_z + 6.0, -(PARK.get("hx") + co), 0.0)
	mk_curb.call(3.0, len_z + 6.0, PARK.get("hx") + co, 0.0)


static func create_park_roads():
	var paving_tex = Tex.surf("plaza")
	var plaza = Msh.new(Geo.circle(95.0, 48.0), Mtl.phong({map = paving_tex, shininess = 10.0, specular = 0x14120c}))
	plaza.rotation.x = -PI / 2.0
	plaza.position.y = 0.05
	plaza.receive_shadow = true
	park_root.add(plaza)
	var diag_len = 2.0 * Kit.hypot(PARK.get("hx"), PARK.get("hz"))
	var ang = atan2(PARK.get("hz"), PARK.get("hx"))
	for a in [ang, -ang]:
		var tex = Tex.surf("asphalt")
		var grp = Grp.new()
		grp.rotation.y = a
		var road = Msh.new(Geo.plane(diag_len, 40.0), Mtl.phong({map = tex, shininess = 6.0, specular = 0x101014}))
		road.rotation.x = -PI / 2.0
		road.position.y = 0.03
		road.receive_shadow = true
		grp.add(road)
		park_root.add(grp)


static func create_fence():
	var grp = Grp.new()
	var hx = PARK.get("hx")
	var hz = PARK.get("hz")
	var h = FENCE_H
	var wh = h * 0.78
	var concrete_draw = func(g, w, h2):
		g.fillStyle = "#8d8a83"
		g.fillRect.call(0.0, 0.0, w, h2)
		Tex.speckle(g, w, h2, ["#7e7b74", "#98958d", "#6f6c66", "#a3a098"], 380.0, 1.0, 5.0)
		for i in 12:
			var x = Kit.rnd() * w
			var len_ = 30.0 + Kit.rnd() * 70.0
			var sw = 2.0 + Kit.rnd() * 5.0
			var grd = g.createLinearGradient.call(0.0, 0.0, 0.0, len_)
			grd.addColorStop.call(0.0, "rgba(45,42,38,0.35)")
			grd.addColorStop.call(1.0, "rgba(45,42,38,0)")
			g.fillStyle = grd
			g.fillRect.call(x - sw / 2.0, 0.0, sw, len_)
		g.strokeStyle = "rgba(50,48,44,0.55)"
		g.lineWidth = 2.0
		var x = 0.0
		while x <= w:
			g.beginPath.call()
			g.move_to(x, 0.0)
			g.line_to(x, h2)
			g.stroke.call()
			x += 64.0
	var concrete_nrm = Tex.make_normal_map(128.0, 128.0, Tex.noise_height(128.0, 22.0, 300.0, 1.0, 4.0), 1.2)
	var mk_concrete = func(rep_x):
		return Mtl.phong({map = Tex.surf("fence"), normalMap = concrete_nrm, shininess = 6.0, specular = 0x151412})
	var wall_mat_x = mk_concrete.call(hx * 2.0 / 38.0)
	var wall_mat_z = mk_concrete.call(hz * 2.0 / 38.0)
	var cap_mat = Mtl.phong({color = 0x96938b, shininess = 8.0, specular = 0x161513})
	var mk_wall = func(w, d, x, z, mat):
		var m = Msh.new(Geo.box(w, wh, d), mat)
		m.position = Vector3(x, wh / 2.0, z)
		m.cast_shadow = true
		m.receive_shadow = true
		grp.add(m)
		var cop = Msh.new(Geo.box(w + 1.2, 0.9, d + 1.2), cap_mat)
		cop.position = Vector3(x, wh + 0.45, z)
		cop.cast_shadow = true
		grp.add(cop)
	mk_wall.call(hx * 2.0, 2.4, 0.0, -hz, wall_mat_x)
	mk_wall.call(hx * 2.0, 2.4, 0.0, hz, wall_mat_x)
	mk_wall.call(2.4, hz * 2.0, hx, 0.0, wall_mat_z)
	var gh = PARK_GATE.get("halfSpan")
	for sign_ in [-1.0, 1.0]:
		var outer = sign_ * hz
		var inner = sign_ * gh
		mk_wall.call(2.4, absf(outer - inner), -hx, (outer + inner) / 2.0, wall_mat_z)
	for sign_ in [-1.0, 1.0]:
		var post = Msh.new(Geo.box(7.0, h + 7.0, 7.0), cap_mat)
		post.position = Vector3(-hx, (h + 7.0) / 2.0, sign_ * (gh + 4.0))
		post.cast_shadow = true
		post.receive_shadow = true
		grp.add(post)
	var step_ = 38.0
	var posts = []
	var x = -hx
	while x <= hx:
		posts.append([x, -hz])
		posts.append([x, hz])
		x += step_
	var z = -hz
	while z <= hz:
		if absf(z) > gh + 8.0:
			posts.append([-hx, z])
		posts.append([hx, z])
		z += step_
	var pillar_mat = Mtl.phong({map = Tex.surf("fence"), normalMap = concrete_nrm, shininess = 6.0, specular = 0x151412})
	var pillar_mesh = Inst.new(Geo.box(4.0, h, 4.0), pillar_mat, posts.size())
	var cap_mesh = Inst.new(Geo.box(5.2, 1.1, 5.2), cap_mat, posts.size())
	var _m = Transform3D()
	var _fn2 = func(_p1, i):
		var x2 = _p1[0]
		var z2 = _p1[1]
		_m = Transform3D(_m.basis, Vector3(x2, h / 2.0, z2))
		pillar_mesh.set_matrix_at(i, _m)
		_m = Transform3D(_m.basis, Vector3(x2, h + 0.55, z2))
		cap_mesh.set_matrix_at(i, _m)
	Kit.for_each_i(posts, _fn2)
	cap_mesh.cast_shadow = true
	pillar_mesh.cast_shadow = cap_mesh.cast_shadow
	cap_mesh.frustum_culled = false
	pillar_mesh.frustum_culled = cap_mesh.frustum_culled
	grp.add(pillar_mesh)
	grp.add(cap_mesh)
	park_root.add(grp)


static func create_park_props():
	var stone_rim = Mtl.phong({color = 0x6f6a5e, shininess = 10.0, specular = 0x1a1815})
	var _fn2 = func(g = null, w = null, h = null):
		g.fillStyle = "#27506b"
		g.fillRect.call(0.0, 0.0, w, h)
		for i in 40:
			g.strokeStyle = "rgba(159,198,224,%s)" % [Kit.s(0.08 + Kit.rnd() * 0.14)]
			g.lineWidth = 1.0 + Kit.rnd() * 2.0
			var y = Kit.rnd() * h
			g.beginPath.call()
			g.move_to(0.0, y)
			g.bezierCurveTo.call(w * 0.33, y + Mth.rand(-6.0, 6.0), w * 0.66, y + Mth.rand(-6.0, 6.0), w, y)
			g.stroke.call()
	var water_tex = Tex.make_texture(128.0, 128.0, _fn2, 3.0, 3.0)
	Decor.set_water_tex(water_tex)
	var water = Mtl.phong({map = water_tex, shininess = 150.0, specular = 0xbfe2f5, transparent = true, opacity = 0.9})
	var fountain_x = FOUNTAIN.x
	var basin = Msh.new(Geo.cylinder(46.0, 48.0, 3.0, 28.0), stone_rim)
	basin.position = Vector3(fountain_x, 1.5, 0.0)
	basin.cast_shadow = true
	basin.receive_shadow = true
	park_root.add(basin)
	var fountain = Msh.new(Geo.cylinder(42.0, 44.0, 2.6, 28.0), water)
	fountain.position = Vector3(fountain_x, 1.9, 0.0)
	park_root.add(fountain)
	for i in 3:
		var jet = Msh.new(Geo.cone(3.0 - i * 0.7, 20.0 - i * 4.0, 10.0), Mtl.phong({
			color = 0x9fd2ee, transparent = true, opacity = 0.5 - i * 0.1, shininess = 120.0,
			specular = 0xffffff, depthWrite = false,
		}))
		jet.position = Vector3(fountain_x + (i - 1.0) * 14.0, 11.0 - i * 2.0, (i - 1.0) * 8.0)
		park_root.add(jet)
		Decor.water_jets.append(jet)
	var rim = Msh.new(Geo.box(156.0, 2.4, 66.0), stone_rim)
	rim.position = Vector3(0.0, 1.0, -PARK.get("hz") * 0.55)
	rim.receive_shadow = true
	park_root.add(rim)
	var pool = Msh.new(Geo.box(150.0, 1.5, 60.0), water)
	pool.position = Vector3(0.0, 1.4, -PARK.get("hz") * 0.55)
	park_root.add(pool)
	var n_tree = 40.0
	var field = Tex.tree_field(park_root)
	var _m = Transform3D()
	var _q = Quaternion()
	var _qt = Quaternion()
	var _p = Vector3()
	var _s = Vector3()
	var _c = Color.WHITE
	var up = Vector3(0.0, 1.0, 0.0)
	var tilt_axis = Vector3(1.0, 0.0, 0.0)
	var diag_a = atan2(PARK.get("hz"), PARK.get("hx"))
	var intro_path = [[520.0, 285.0], [300.0, 164.0], [150.0, 82.0], [70.0, 104.0], [0.0, 120.0]]
	var intro_path_dist = func(x, z):
		var best = INF
		for i in range(1, intro_path.size()):
			var a = intro_path[i - 1]
			var b = intro_path[i]
			var vx = b[0] - a[0]
			var vz = b[1] - a[1]
			var t = clampf(float((x - a[0]) * vx + (z - a[1]) * vz) / Kit.or_(vx * vx + vz * vz, 1.0), 0.0, 1.0)
			best = minf(best, Kit.hypot(x - (a[0] + vx * t), z - (a[1] + vz * t)))
		return best
	var is_on_grass = func(x, z):
		if absf(x) < 120.0 and absf(z) < 120.0:
			return false
		if absf(x * sin(diag_a) - z * cos(diag_a)) < 30.0:
			return false
		if absf(x * sin(diag_a) + z * cos(diag_a)) < 30.0:
			return false
		if Kit.hypot(x - FOUNTAIN.x, z - FOUNTAIN.z) < FOUNTAIN.r + 12.0:
			return false
		if absf(x) < 88.0 and absf(z + PARK.get("hz") * 0.55) < 43.0:
			return false
		if intro_path_dist.call(x, z) < Cfg.data.player.radius + 6.0:
			return false
		for k in PARK_RESERVED:
			if Kit.hypot(x - k.x, z - k.z) < k.r:
				return false
		return true
	var ti = 0.0
	var li = 0.0
	for i in Kit.count(n_tree):
		var x = 0.0
		var z = 0.0
		var ok = false
		var attempt = 0.0
		while attempt < 24.0 and not ok:
			x = Mth.rand(-PARK.get("hx") + 30.0, PARK.get("hx") - 30.0)
			z = Mth.rand(-PARK.get("hz") + 30.0, PARK.get("hz") - 30.0)
			ok = is_on_grass.call(x, z)
			attempt += 1.0
		if not ok:
			continue
		var sc = Mth.rand(0.8, 1.3)
		tree_colliders.append({x = x, z = z, r = 3.4 * sc})
		field.sow.call("tree", x, 0.0, z, sc * 1.3, sc * 1.3, sc * 1.3, Kit.rnd() * 6.283, i)
	field.flush.call()


static func create_city():
	var facade_tex = Facades.make_facade_tex()
	var lit_tex = Facades.make_lit_tex()
	var rings = [
		{r0 = 820.0, r1 = 1050.0, hMin = 40.0, hMax = 160.0, count = 90.0},
		{r0 = 1050.0, r1 = 1380.0, hMin = 80.0, hMax = 320.0, count = 110.0},
		{r0 = 1380.0, r1 = 1750.0, hMin = 60.0, hMax = 380.0, count = 70.0},
	]
	var normal = []
	var burn = []
	var rubble = []
	for ring in rings:
		for i in Kit.count(ring.get("count")):
			var angle = Kit.rnd() * PI * 2.0
			var rad = ring.get("r0") + Kit.rnd() * (ring.get("r1") - ring.get("r0"))
			var x = cos(angle) * rad
			var z = sin(angle) * rad
			var w = 18.0 + Kit.rnd() * 36.0
			var d = 18.0 + Kit.rnd() * 36.0
			if x < PARK_WEST_CORRIDOR.get("maxX", NAN) and absf(z) < PARK_WEST_CORRIDOR.get("halfZ") + maxf(w, d):
				continue
			var h = ring.get("hMin") + Kit.rnd() * (ring.get("hMax") - ring.get("hMin"))
			var b = {
				x = x, z = z, w = w, d = d, h = h, ry = Kit.rnd() * 0.4,
				rz = (Kit.rnd() - 0.5) * 0.18 if Kit.rnd() < 0.25 else 0.0,
				color = Facades.CITY_PALETTE[Kit.i32(Kit.rnd() * Facades.CITY_PALETTE.size())],
			}
			(burn if Kit.rnd() < 0.06 else normal).append(b)
			if Kit.rnd() < 0.4:
				var rw = w * (0.5 + Kit.rnd() * 0.6)
				rubble.append({
					x = x + (Kit.rnd() - 0.5) * w, z = z + (Kit.rnd() - 0.5) * d, w = rw, d = rw,
					h = 4.0 + Kit.rnd() * 8.0, ry = Kit.rnd(), rz = 0.0,
					color = Facades.CITY_PALETTE[Kit.i32(Kit.rnd() * Facades.CITY_PALETTE.size())],
				})
	Facades.fill_building_instances(Rig.scene, normal, Facades.make_city_mat(facade_tex, lit_tex))
	Facades.fill_building_instances(Rig.scene, burn, Facades.make_burning_city_mat(facade_tex))
	Facades.fill_building_instances(Rig.scene, rubble, Mtl.lambert({color = 0xffffff}))
	Facades.add_fire_sprites(Rig.scene, burn)


static func resolve_monas(pos, old_x, old_z, radius):
	var h = MONAS_HALF + radius
	if absf(pos.x) >= h or absf(pos.z) >= h:
		return
	if absf(old_z) >= h:
		pos.z = old_z
	elif absf(old_x) >= h:
		pos.x = old_x
	else:
		pos.x = old_x
		pos.z = old_z


static func resolve_obstacles(pos, radius, feet_y):
	Coll.resolve_cylinders(pos, radius, tree_colliders)
	var fountain_blocked = false
	if feet_y < FOUNTAIN.get("topY") - 0.4:
		var dx = pos.x - FOUNTAIN.x
		var dz = pos.z - FOUNTAIN.z
		var min_d = FOUNTAIN.r + radius
		var d2 = dx * dx + dz * dz
		if d2 < min_d * min_d and d2 > 0.000001:
			var d = sqrt(d2)
			pos.x = FOUNTAIN.x + dx / d * min_d
			pos.z = FOUNTAIN.z + dz / d * min_d
			fountain_blocked = true
	return fountain_blocked


static func build_survival_nav(fountain_walkable = true):
	var cell = 14.0
	var m = 6.0
	var _fn2 = func(x = null, z = null):
		if absf(x) > PARK.get("hx") - m or absf(z) > PARK.get("hz") - m:
			return false
		if absf(x) < 28.0 and absf(z) < 28.0:
			return false
		if not fountain_walkable and Kit.hypot(x - FOUNTAIN.x, z - FOUNTAIN.z) < FOUNTAIN.r + 4.0:
			return false
		for t in tree_colliders:
			if Kit.hypot(x - t.x, z - t.z) < t.r + 4.0:
				return false
		return true
	return Nav.make_nav_grid(-PARK.get("hx"), -PARK.get("hz"), cell, ceilf(PARK.get("hx") * 2.0 / cell), ceilf(PARK.get("hz") * 2.0 / cell), _fn2)


static func ensure_park_world():
	if not park_built:
		build_survival_world()
		park_built = true
	return park_root


static func get_survival_nav():
	if nav_vault == null:
		nav_vault = build_survival_nav(true)
	return nav_vault


static func segment_hits_fountain(x1, z1, x2, z2):
	var dx = x2 - x1
	var dz = z2 - z1
	var len2 = Kit.or_(dx * dx + dz * dz, 1.0)
	var t = clampf(((FOUNTAIN.x - x1) * dx + (FOUNTAIN.z - z1) * dz) / len2, 0.0, 1.0)
	var px = x1 + dx * t - FOUNTAIN.x
	var pz = z1 + dz * t - FOUNTAIN.z
	return px * px + pz * pz < FOUNTAIN.r * FOUNTAIN.r


static func ground_height_at(x = null, z = null, feet_y = null):
	if feet_y >= FOUNTAIN.get("topY") - 0.6 and Kit.hypot(x - FOUNTAIN.x, z - FOUNTAIN.z) < FOUNTAIN.r + 2.0:
		return FOUNTAIN.get("topY")
	return 0.0
