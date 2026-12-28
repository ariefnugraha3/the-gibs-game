extends RefCounted

# port dari src/entities/barrels.js

const Cfg = preload("res://src/game/engine/cfg.gd")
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
const Robots = preload("res://src/game/rules/entities/robots.gd")
const St = preload("res://src/game/rules/core/st.gd")

const BR := 4.0
const BH := 13.0
const BARREL_RADIUS := BR
const BARREL_HEIGHT := BH

static var barrels = null
static var BG = null
static var BM = null
static var BEACON_MAT = null
static var beacon_t = null


static func _boot():
	barrels = []
	BG = {
		body = Geo.cylinder(BR, BR, BH, 12.0), rim = Geo.cylinder(BR + 0.35, BR + 0.35, 1.1, 12.0),
		band = Geo.cylinder(BR + 0.12, BR + 0.12, 2.4, 12.0),
		cap = Geo.cylinder(BR - 0.5, BR - 0.5, 0.6, 12.0), beacon = Geo.sphere(0.9, 8.0, 6.0),
	}
	BM = {
		body = Mtl.lambert({color = Palette.PAL.steel}), rim = Mtl.lambert({color = Palette.PAL.gunmetal}),
		hazard = Mtl.lambert({color = Palette.PAL.hazard}),
		stripe = Mtl.lambert({color = Palette.PAL.white}), cap = Mtl.lambert({color = Palette.PAL.amberDim}),
	}
	BEACON_MAT = Mtl.basic({color = Palette.PAL.amber, transparent = true, opacity = 0.9, toneMapped = false})
	beacon_t = 0.0


static func build_barrel_mesh():
	var g = Grp.new()
	var body = Msh.new(BG.get("body"), BM.get("body"))
	body.position.y = BH / 2.0
	body.cast_shadow = true
	g.add(body)
	var top_rim = Msh.new(BG.get("rim"), BM.get("rim"))
	top_rim.position.y = BH - 0.4
	g.add(top_rim)
	var bot_rim = Msh.new(BG.get("rim"), BM.get("rim"))
	bot_rim.position.y = 0.5
	g.add(bot_rim)
	var hz = Msh.new(BG.get("band"), BM.get("hazard"))
	hz.position.y = BH * 0.64
	g.add(hz)
	var wt = Msh.new(BG.get("band"), BM.get("stripe"))
	wt.position.y = BH * 0.4
	wt.scale.y = 0.6
	g.add(wt)
	var cap = Msh.new(BG.get("cap"), BM.get("cap"))
	cap.position.y = BH + 0.1
	g.add(cap)
	var beacon = Msh.new(BG.get("beacon"), BEACON_MAT)
	beacon.position.y = BH + 1.0
	g.add(beacon)
	return g


static func spawn_barrel(x, z, ground_y = 0.0):
	if ground_y == null:
		ground_y = 0.0
	var mesh = build_barrel_mesh()
	mesh.position = Vector3(x, ground_y, z)
	Rig.scene.add(mesh)
	barrels.append({mesh = mesh, x = x, z = z, y = ground_y + BH * 0.5, groundY = ground_y, hp = Cfg.data.barrels.hp})


static func update_barrels(dt):
	if not barrels.size():
		return
	beacon_t += dt
	BEACON_MAT.opacity = 0.5 + 0.45 * (0.5 + 0.5 * sin(beacon_t * 6.0))


static func detonate_barrel(bar):
	var i = Kit.index_of(barrels, bar)
	if i < 0.0:
		return
	barrels.remove_at(i)
	var b = Cfg.data.barrels
	var r = Kit.or_(b.get("blastRadiusMeters"), 6.0) * Cfg.CAMP_M
	var x = bar.x
	var z = bar.z
	var y = bar.y
	Gore.spawn_gibs(x, y, z, 9.0, Mth.rand(-1.0, 1.0), Mth.rand(-1.0, 1.0), 1.6, Palette.PAL.gunmetal, Kit.or_(bar.get("groundY"), 0.0) + 0.3, 0x141210)
	Fx.spawn_ground_puff(x, z, 0x8a7a5a, 11.0, Kit.or_(bar.get("groundY"), 0.0) + 0.6)
	Robots.queue_boom(x, y, z, r, true, b.get("playerDamage"), b.get("robotDamage"), null)
	Rig.scene.remove(bar.get("mesh"))


static func detonate_barrels_in_radius(x, z, r):
	if not barrels.size():
		return
	for i in range(barrels.size() - 1, -1, -1):
		var bar = barrels[i]
		if Kit.hypot(bar.x - x, bar.z - z) < r + BR:
			detonate_barrel(bar)


static func barrel_bullet_hits():
	if not barrels.size():
		return
	var r2 = (BR + 1.0) * (BR + 1.0)
	for bi in range(barrels.size() - 1, -1, -1):
		var bar = barrels[bi]
		for j in range(St.bullets.size() - 1, -1, -1):
			var b = St.bullets[j]
			if Mth.seg_point_dist2(b.get("px"), 0.0, b.get("pz"), b.get("mesh").position.x, 0.0, b.get("mesh").position.z, bar.x, 0.0, bar.z) < r2:
				if b.get("explosive"):
					Robots.queue_boom(b.get("mesh").position.x, b.get("mesh").position.y, b.get("mesh").position.z, b.get("explodeR"), false, 0.0, b.get("damage"), b.get("boomSfx"))
					Rig.scene.remove(b.get("mesh"))
					St.bullets.remove_at(j)
					break
				bar.hp -= b.get("damage") if b.get("damage") != null else Cfg.data.weapons.bulletDamage
				Fx.spawn_ground_puff(bar.x, bar.z, 0xffd28a, 3.0, bar.y)
				Rig.scene.remove(b.get("mesh"))
				St.bullets.remove_at(j)
				if bar.get("hp", NAN) <= 0.0:
					detonate_barrel(bar)
					break


static func resolve_barrel_block(pos, r):
	if not barrels.size():
		return
	var rr = r + BR
	for bar in barrels:
		var dx = pos.x - bar.x
		var dz = pos.z - bar.z
		var d = Kit.hypot(dx, dz)
		if d < rr and d > 0.0001:
			pos.x = bar.x + dx / d * rr
			pos.z = bar.z + dz / d * rr


static func reset_barrels():
	for bar in barrels:
		Rig.scene.remove(bar.get("mesh"))
	barrels.clear()


static func barrel_debug():
	return {count = barrels.size()}
