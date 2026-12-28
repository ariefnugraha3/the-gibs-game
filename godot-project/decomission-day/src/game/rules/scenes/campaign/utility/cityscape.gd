extends RefCounted

# port dari src/scenes/campaign/utility/cityscape.js

const Decor = preload("res://src/game/rules/world/decor.gd")
const Facades = preload("res://src/game/engine/facades.gd")
const Geo = preload("res://src/game/engine/geo.gd")
const Grp = preload("res://src/game/engine/grp.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Msh = preload("res://src/game/engine/msh.gd")
const Mtl = preload("res://src/game/engine/mtl.gd")
const Rig = preload("res://src/game/engine/rig.gd")
const Tex = preload("res://src/game/engine/tex.gd")

const GY_FLOOR2 := -70.0

static var _bg = null


static func _boot():
	_bg = null


static func build_campaign_cityscape(cx, cz, hx, hz, opts = {}):
	var gy = opts.get("groundY") if opts.get("groundY") != null else GY_FLOOR2
	var root = Kit.or_(opts.get("parent"), Rig.scene)
	var corridor = Kit.or_(opts.get("corridor"), null)
	var clear = func(z): return not corridor or z <= corridor.get("z0", NAN) or z >= corridor.get("z1", NAN)
	var corridor_hits = 0.0
	var podium = Msh.new(Geo.box(hx * 2.0 + 24.0, -gy, hz * 2.0 + 24.0), Mtl.lambert({color = 0x2a2d33}))
	podium.position = Vector3(cx, gy / 2.0 - 0.6, cz)
	podium.cast_shadow = true
	podium.receive_shadow = true
	root.add(podium)
	var street_tex = Tex.surf("asphalt")
	var ground = Msh.new(Geo.plane(3200.0, 3200.0), Mtl.lambert({map = street_tex}))
	ground.rotation.x = -PI / 2.0
	ground.position = Vector3(cx, gy, cz)
	ground.receive_shadow = true
	root.add(ground)
	var grass_mat = Mtl.lambert({color = 0x2c4a24})
	var park = func(px, pz, r):
		if not clear.call(cz + pz):
			return
		var m = Msh.new(Geo.circle(r, 20.0), grass_mat)
		m.rotation.x = -PI / 2.0
		m.position = Vector3(cx + px, gy + 0.6, cz + pz)
		m.receive_shadow = true
		root.add(m)
	park.call(-720.0, -640.0, 140.0)
	park.call(760.0, 520.0, 150.0)
	park.call(-560.0, 720.0, 120.0)
	park.call(700.0, -720.0, 130.0)
	var facade_tex = Facades.make_facade_tex()
	var lit_tex = Facades.make_lit_tex()
	var list = []
	var cell = 132.0
	var ex_x = hx + 140.0
	var ex_z = hz + 140.0
	var gx = -1480.0
	while gx <= 1480.0:
		var gz = -1480.0
		var _go1 = false
		while true:
			if _go1:
				gz += cell
			_go1 = true
			if not (gz <= 1480.0):
				break
			if absf(gx) < ex_x and absf(gz) < ex_z:
				continue
			if not clear.call(cz + gz):
				continue
			if Kit.rnd() < 0.4:
				continue
			var jx = (Kit.rnd() - 0.5) * 42.0
			var jz = (Kit.rnd() - 0.5) * 42.0
			var wide = Kit.rnd() < 0.34
			var w = 74.0 + Kit.rnd() * 36.0 if wide else 34.0 + Kit.rnd() * 26.0
			var d = 74.0 + Kit.rnd() * 36.0 if wide else 34.0 + Kit.rnd() * 26.0
			var h = 150.0 + Kit.rnd() * 180.0 if wide else 210.0 + Kit.rnd() * 300.0
			if not clear.call(cz + gz + jz):
				corridor_hits += 1.0
			list.append({
				x = cx + gx + jx, z = cz + gz + jz, w = w, d = d, h = h, ry = (Kit.rnd() - 0.5) * 0.3, rz = 0.0,
				color = Facades.CITY_PALETTE[Kit.i32(Kit.rnd() * Facades.CITY_PALETTE.size())],
			})
		gx += cell
	var city_g = Grp.new()
	city_g.position.y = gy
	root.add(city_g)
	Facades.fill_building_instances(city_g, list, Facades.make_city_mat(facade_tex, lit_tex))
	var n = 160.0
	var field = Tex.tree_field(root)
	for i in Kit.count(n):
		var dx = 0.0
		var dz = 0.0
		for t in 6:
			dx = (Kit.rnd() - 0.5) * 2900.0
			dz = (Kit.rnd() - 0.5) * 2900.0
			if absf(dx) < ex_x and absf(dz) < ex_z:
				continue
			if not clear.call(cz + dz):
				continue
			break
		if not clear.call(cz + dz):
			var mid = (corridor.get("z0") + corridor.get("z1")) / 2.0
			dz = (corridor.get("z0") - 30.0 if cz + dz < mid else corridor.get("z1") + 30.0) - cz
		if not clear.call(cz + dz):
			corridor_hits += 1.0
		var sc = 8.0 + Kit.rnd() * 10.0
		field.sow.call("far", cx + dx, gy, cz + dz, sc / 19.0, sc / 19.0, sc / 19.0, i, i)
	field.flush.call()
	return {
		root = root, groundY = gy, buildings = list.size(), trees = n, corridor = corridor,
		corridorHits = corridor_hits,
	}


static func enter_city_env(opts = {}):
	if Decor.sky_dome:
		Decor.sky_dome.visible = false
	var bg = opts.get("background") if opts.get("background") != null else 0x2b3742
	if _bg == null:
		_bg = Kit.hex(bg)
	else:
		_bg = Kit.hex(bg)
	Rig.scene.background = _bg
	if Rig.scene.get("fog") and Kit.g(Rig.scene.get("fog"), "color") != null:
		Rig.scene.fog.color = Kit.hex(opts.get("fogColor") if opts.get("fogColor") != null else 0x232d36)
		Rig.scene.fog.near = opts.get("fogNear") if opts.get("fogNear") != null else 240.0
		Rig.scene.fog.far = opts.get("fogFar") if opts.get("fogFar") != null else 1650.0


static func exit_city_env():
	if Decor.sky_dome:
		Decor.sky_dome.visible = true
	Rig.scene.background = null
	if Rig.scene.get("fog") and Kit.g(Rig.scene.get("fog"), "color") != null:
		Rig.scene.fog.color = Kit.hex(0x3a241a)
