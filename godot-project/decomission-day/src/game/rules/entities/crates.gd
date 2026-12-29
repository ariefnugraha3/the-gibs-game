extends RefCounted

# port dari src/entities/crates.js

const AmmoPickups = preload("res://src/game/rules/entities/ammo_pickups.gd")
const Cfg = preload("res://src/game/engine/cfg.gd")
const Drops = preload("res://src/game/rules/entities/drops.gd")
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
const St = preload("res://src/game/rules/core/st.gd")

const CW := 10.0
const CH := 9.0
const CR := 6.6
const PLANK_H := 2.5

static var crates = null
static var PLANK_Y = null
static var CG = null
static var CM = null
static var MARK_MAT = null
static var mark_t = null


static func _boot():
	crates = []
	PLANK_Y = [1.45, 4.5, 7.55]
	CG = {
		plank = Geo.box(CW, PLANK_H, CW), core = Geo.box(CW - 1.4, CH - 0.8, CW - 1.4),
		lid = Geo.box(CW + 0.6, 1.0, CW + 0.6), band = Geo.box(CW + 0.3, 0.9, CW + 0.3),
		post = Geo.box(1.1, CH, 1.1), chevron = Geo.box(CW + 1.4, 0.36, 1.5),
		ring = Geo.torus(2.7, 0.42, 6.0, 16.0), pip = Geo.cylinder(0.85, 0.85, 0.5, 8.0),
		label = Geo.box(3.2, 1.0, 0.35), beacon = Geo.sphere(0.85, 8.0, 6.0),
	}
	CM = {
		body = Mtl.lambert({color = Palette.PAL.wood}), core = Mtl.lambert({color = Palette.PAL.ink}),
		frame = Mtl.lambert({color = Palette.PAL.gunmetal}), post = Mtl.lambert({color = Palette.PAL.steel}),
		hazard = Mtl.lambert({color = Palette.PAL.hazard}),
		label = Mtl.basic({color = Palette.PAL.amber, toneMapped = false}),
	}
	MARK_MAT = Mtl.basic({color = Palette.PAL.amber, transparent = true, opacity = 0.9, toneMapped = false})
	mark_t = 0.0


static func _build_crate_body(host: Node3D) -> void:
	var add := func(geo, mat, pos: Vector3, ry := 0.0) -> void:
		var mi := MeshInstance3D.new()
		mi.mesh = geo.get_mesh(false)
		mi.material_override = mat
		mi.position = pos
		mi.rotation.y = ry
		host.add_child(mi)
	add.call(CG.get("core"), CM.get("core").gd, Vector3(0.0, CH / 2.0, 0.0))
	for py in PLANK_Y:
		add.call(CG.get("plank"), CM.get("body").gd, Vector3(0.0, py, 0.0))
	add.call(CG.get("band"), CM.get("hazard").gd, Vector3(0.0, PLANK_Y[1], 0.0))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			add.call(CG.get("post"), CM.get("post").gd, Vector3(sx * (CW / 2.0 - 0.4), CH / 2.0, sz * (CW / 2.0 - 0.4)))
	var lbl := StandardMaterial3D.new()
	var ac: Color = Kit.hex(Palette.PAL.amber)
	lbl.albedo_color = ac
	lbl.emission_enabled = true
	lbl.emission = ac
	lbl.emission_energy_multiplier = 0.65
	for i in 4:
		var a := i * PI / 2.0
		add.call(CG.get("label"), lbl, Vector3(sin(a) * (CW / 2.0 + 0.15), PLANK_Y[2], cos(a) * (CW / 2.0 + 0.15)), a)


static func _build_crate_lid(host: Node3D) -> void:
	var add := func(geo, mat, y: float, ry := 0.0) -> void:
		var mi := MeshInstance3D.new()
		mi.mesh = geo.get_mesh(false)
		mi.material_override = mat
		mi.position.y = y
		mi.rotation.y = ry
		host.add_child(mi)
	add.call(CG.lid, CM.frame.gd, 0.0)
	add.call(CG.get("chevron"), CM.get("hazard").gd, 0.62, PI / 4.0)
	add.call(CG.get("chevron"), CM.get("hazard").gd, 0.62, -PI / 4.0)


static func build_crate_mesh():
	var g = Grp.new()
	MeshBaker.attach(g, "crate_body_v1", _build_crate_body, MeshBaker.SOLID_PROP)
	var lid = Grp.new()
	lid.position.y = CH + 0.4
	g.add(lid)
	var lid_solids := MeshBaker.attach(lid, "crate_lid_v1", _build_crate_lid, MeshBaker.SOLID_PROP)
	for sm in lid_solids:
		sm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var add_lid = func(geo, mat, y, ry = 0.0, rx = 0.0):
		var m = Msh.new(geo, mat)
		m.position.y = y
		m.rotation.y = ry
		m.rotation.x = rx
		lid.add(m)
		return m
	var ring = add_lid.call(CG.get("ring"), MARK_MAT, 0.95, 0.0, PI / 2.0)
	add_lid.call(CG.get("pip"), MARK_MAT, 0.95)
	var beacon = Msh.new(CG.get("beacon"), MARK_MAT)
	beacon.position = Vector3(0.0, CH + 3.4, 0.0)
	g.add(beacon)
	g.user_data.lid = lid
	g.user_data.ring = ring
	g.user_data.beacon = beacon
	return g


static func spawn_crate(x, z, ground_y = 0.0):
	if ground_y == null:
		ground_y = 0.0
	var mesh = build_crate_mesh()
	mesh.position = Vector3(x, ground_y, z)
	mesh.rotation.y = Mth.rand(-0.25, 0.25)
	Rig.scene.add(mesh)
	var hp = Cfg.data.crates.hp
	crates.append({
		mesh = mesh, x = x, z = z, y = ground_y + CH * 0.5, groundY = ground_y, hp = hp, hpMax = hp,
		lid = mesh.user_data.get("lid"), ring = mesh.user_data.get("ring"),
		beacon = mesh.user_data.get("beacon"), hit = 0.0, ph = Kit.rnd() * 6.283, baseY = ground_y,
	})


static func update_crates(dt):
	if not crates.size():
		return
	mark_t += dt
	MARK_MAT.opacity = 0.55 + 0.4 * (0.5 + 0.5 * sin(mark_t * 5.0))
	for cr in crates:
		if cr.hit <= 0.0 and not Rig.on_screen(cr.mesh.position, 16.0):
			continue
		if cr.get("ring"):
			cr.ring.rotation.z += dt * 1.4
		if cr.get("beacon"):
			cr.beacon.position.y = CH + 3.4 + sin(mark_t * 3.0 + cr.get("ph")) * 0.45
		var dmg = 1.0 - maxf(0.0, cr.get("hp")) / Kit.or_(cr.get("hpMax"), 1.0)
		if cr.get("lid"):
			cr.lid.rotation.z = dmg * 0.22
			cr.lid.position.y = CH + 0.4 + dmg * 0.9
		if cr.get("hit", NAN) > 0.0:
			cr.hit = maxf(0.0, cr.get("hit") - dt * 5.0)
			var s = 1.0 + cr.get("hit") * 0.1
			cr.mesh.scale = Vector3(s, 1.0 + cr.get("hit") * 0.05, s)
			cr.mesh.position.y = cr.get("baseY") + cr.get("hit") * 0.6


static func damage_crate(cr, dmg):
	cr.hp -= dmg
	cr.hit = 1.0
	Fx.spawn_ground_puff(cr.x, cr.z, 0xb99a63, 3.0, cr.y)


static func roll_crate_loot(x, z):
	var c = Cfg.data.crates
	if c.get("lootChance", NAN) < 1.0 and Kit.rnd() > c.get("lootChance", NAN):
		return null
	var w_a = Kit.or_(c.get("ammoWeight"), 0.0)
	var w_m = Kit.or_(c.get("moneyWeight"), 0.0)
	var w_k = Kit.or_(c.get("medkitWeight"), 0.0)
	var total = w_a + w_m + w_k
	if total <= 0.0:
		return null
	var r = Kit.rnd() * total
	if r < w_a:
		var owned = AmmoPickups.AMMO_WEAPONS.filter(func(w): return St.player.get("owned")[w])
		var w = owned[floorf(Kit.rnd() * owned.size())] if owned.size() else "pistol"
		Drops.spawn_ammo_drop(x, z, w)
		return "ammo"
	r -= w_a
	if r < w_m:
		spawn_crate_money(x, z)
		return "money"
	Drops.spawn_medkit_drop(x, z)
	return "medkit"


static func spawn_crate_money(x, z):
	var c = Cfg.data.crates
	var tiers = c.get("moneyTiers") if c.get("moneyTiers") is Array and Kit.len_of(c.get("moneyTiers")) else [{value = Kit.or_(c.get("moneyValue"), 8.0), chips = Kit.or_(c.get("moneyChips"), 1.0), weight = 1.0}]
	var total = 0.0
	for t in tiers:
		total += Kit.or_(t.get("weight"), 0.0)
	var r = Kit.rnd() * (total if total > 0.0 else tiers.size())
	var pick = tiers[tiers.size() - 1]
	for t in tiers:
		r -= Kit.or_(t.get("weight"), 0.0) if total > 0.0 else 1.0
		if r < 0.0:
			pick = t
			break
	Drops.spawn_loot(x, z, pick.get("value"), Kit.or_(pick.get("chips"), 1.0))


static func break_crate(cr):
	var i = Kit.index_of(crates, cr)
	if i < 0.0:
		return null
	crates.remove_at(i)
	St.record_loot_box_destroyed()
	Gore.spawn_gibs(cr.x, cr.y, cr.z, 8.0, Mth.rand(-1.0, 1.0), Mth.rand(-1.0, 1.0), 1.3, Palette.PAL.wood, Kit.or_(cr.get("groundY"), 0.0) + 0.3, 0x2a1c10)
	Fx.spawn_ground_puff(cr.x, cr.z, 0x9a7a4a, 8.0, Kit.or_(cr.get("groundY"), 0.0) + 0.6)
	Sfx.play_sfx(Sfx.sfx_melee, 0.55)
	Rig.scene.remove(cr.get("mesh"))
	return roll_crate_loot(cr.x, cr.z)


static func crate_bullet_hits():
	if not crates.size():
		return
	var r2 = (CR + 1.0) * (CR + 1.0)
	for ci in range(crates.size() - 1, -1, -1):
		var cr = crates[ci]
		for j in range(St.bullets.size() - 1, -1, -1):
			var b = St.bullets[j]
			if b.get("explosive"):
				continue
			if Mth.seg_point_dist2(b.get("px"), 0.0, b.get("pz"), b.get("mesh").position.x, 0.0, b.get("mesh").position.z, cr.x, 0.0, cr.z) < r2:
				damage_crate(cr, b.get("damage") if b.get("damage") != null else Cfg.data.weapons.bulletDamage)
				Rig.scene.remove(b.get("mesh"))
				St.bullets.remove_at(j)
				if cr.get("hp", NAN) <= 0.0:
					break_crate(cr)
					break


static func crate_blast_hits(x, z, r):
	if not crates.size():
		return
	for i in range(crates.size() - 1, -1, -1):
		var cr = crates[i]
		if Kit.hypot(cr.x - x, cr.z - z) < r + CR:
			break_crate(cr)


static func crate_melee_hit(px, pz, dirx, dirz, range_, dmg):
	if not crates.size():
		return false
	var hit = false
	for i in range(crates.size() - 1, -1, -1):
		var cr = crates[i]
		var dx = cr.x - px
		var dz = cr.z - pz
		var d = Kit.hypot(dx, dz)
		if d > range_ + CR:
			continue
		if d > 0.001 and (dx * dirx + dz * dirz) / d < 0.35:
			continue
		hit = true
		damage_crate(cr, dmg)
		if cr.get("hp", NAN) <= 0.0:
			break_crate(cr)
	return hit


static func resolve_crate_block(pos, r):
	if crates.is_empty():
		return
	var rr: float = float(r) + CR
	var rr2 := rr * rr
	var px: float = pos.x
	var pz: float = pos.z
	for cr: Dictionary in crates:
		var dx := px - float(cr.x)
		if dx >= rr or dx <= -rr:
			continue
		var dz := pz - float(cr.z)
		if dz >= rr or dz <= -rr:
			continue
		var d2 := dx * dx + dz * dz
		if d2 < rr2 and d2 > 1e-8:
			var d := sqrt(d2)
			px = float(cr.x) + dx / d * rr
			pz = float(cr.z) + dz / d * rr
	pos.x = px
	pos.z = pz


static func reset_crates():
	for cr in crates:
		Rig.scene.remove(cr.get("mesh"))
	crates.clear()


static func crate_debug():
	return {count = crates.size()}
