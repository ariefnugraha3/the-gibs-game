extends RefCounted

# port dari src/entities/drops.js

const AmmoPickups = preload("res://src/game/rules/entities/ammo_pickups.gd")
const Cfg = preload("res://src/game/engine/cfg.gd")
const Dom = preload("res://src/game/engine/dom.gd")
const Geo = preload("res://src/game/engine/geo.gd")
const Grp = preload("res://src/game/engine/grp.gd")
const Hud = preload("res://src/game/engine/hud.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Msh = preload("res://src/game/engine/msh.gd")
const Mtl = preload("res://src/game/engine/mtl.gd")
const Palette = preload("res://src/game/engine/palette_.gd")
const Rig = preload("res://src/game/engine/rig.gd")
const SceneMan = preload("res://src/game/rules/core/scene_man.gd")
const Sfx = preload("res://src/game/engine/sfx.gd")
const St = preload("res://src/game/rules/core/st.gd")

const LOOT_COIN_R := 2.0
const LOOT_BOB := 0.4
const LOOT_HOVER := LOOT_COIN_R + LOOT_BOB
const LOOT_FLY_SEC := 0.26
const LOOT_FLY_HOP := 6.5
const LOOT_FLY_MIN := 0.12
const LOOT_FLY_SPIN := 16.0

static var MEDKIT_MAT = null
static var LOOT_GEO = null
static var LOOT_MAT = null
static var loot_flights = null
static var full_info_cd = null
static var loot_snd_cd = null


static func _boot():
	MEDKIT_MAT = {
		box = Mtl.lambert({color = 0xf2f2f2, emissive = 0x2e2e2e}),
		cross = Mtl.lambert({color = 0xe24747, emissive = 0x8c1d1d}),
	}
	LOOT_GEO = {coin = Geo.cylinder(LOOT_COIN_R, LOOT_COIN_R, 0.7, 8.0), core = Geo.cylinder(1.15, 1.15, 0.9, 8.0)}
	LOOT_MAT = {
		coin = Mtl.basic({color = Palette.PAL.amber, toneMapped = false}),
		core = Mtl.basic({color = Palette.PAL.amberDim, toneMapped = false}),
	}
	loot_flights = []
	full_info_cd = 0.0
	loot_snd_cd = 0.0


static func build_medkit_mesh():
	var grp = Grp.new()
	var base = Msh.new(Geo.box(5.0, 2.6, 5.0), MEDKIT_MAT.get("box"))
	base.position.y = 0.0
	grp.add(base)
	var c1 = Msh.new(Geo.box(3.6, 0.5, 1.2), MEDKIT_MAT.get("cross"))
	c1.position.y = 1.55
	grp.add(c1)
	var c2 = Msh.new(Geo.box(1.2, 0.5, 3.6), MEDKIT_MAT.get("cross"))
	c2.position.y = 1.55
	grp.add(c2)
	return grp


static func spawn_ammo_drop(x, z, w, lifetime = null):
	var _d1 = SceneMan.active_scene.clamp_drop_pos(x, z)
	var px = _d1[0]
	var pz = _d1[1]
	var ground_y = Kit.nn(Kit.at(_d1, 2), 0.0)
	var mesh = AmmoPickups.build_ammo_mesh(w)
	mesh.position = Vector3(px, ground_y + 1.0, pz)
	Rig.scene.add(mesh)
	St.drops.append({
		mesh = mesh, type = "ammo", weapon = w, groundY = ground_y,
		timer = lifetime if lifetime != null else Cfg.data.drops.lifetimeSec,
	})


static func spawn_medkit_drop(x, z, lifetime = null):
	var _d1 = SceneMan.active_scene.clamp_drop_pos(x, z)
	var px = _d1[0]
	var pz = _d1[1]
	var ground_y = Kit.nn(Kit.at(_d1, 2), 0.0)
	var mesh = build_medkit_mesh()
	mesh.position = Vector3(px, ground_y + 1.0, pz)
	Rig.scene.add(mesh)
	St.drops.append({
		mesh = mesh, type = "medkit", groundY = ground_y,
		timer = lifetime if lifetime != null else Cfg.data.drops.lifetimeSec,
	})


static func build_loot_mesh():
	var g = Grp.new()
	var coin = Msh.new(LOOT_GEO.get("coin"), LOOT_MAT.get("coin"))
	coin.rotation.x = PI / 2.0
	g.add(coin)
	var core = Msh.new(LOOT_GEO.get("core"), LOOT_MAT.get("core"))
	core.rotation.x = PI / 2.0
	g.add(core)
	return g


static func loot_pickup_radius():
	return Kit.or_(Cfg.data.drops.get("lootPickupMeters"), 0.0) * Cfg.CAMP_M


static func begin_loot_flight(mesh):
	loot_flights.append({
		mesh = mesh, t = 0.0, x0 = mesh.position.x, y0 = mesh.position.y, z0 = mesh.position.z,
		spin = mesh.rotation.y,
	})


static func update_loot_flights(dt):
	for i in range(loot_flights.size() - 1, -1, -1):
		var f = loot_flights[i]
		f.t += dt
		var k = f.get("t") / LOOT_FLY_SEC
		if k >= 1.0:
			Rig.scene.remove(f.get("mesh"))
			loot_flights.remove_at(i)
			continue
		var e = k * k
		var tx = Rig.camera.position.x
		var tz = Rig.camera.position.z
		var ty = Rig.camera.position.y * 0.55
		f.mesh.position = Vector3(f.get("x0") + (tx - f.get("x0")) * e, f.get("y0") + (ty - f.get("y0")) * e + sin(k * PI) * LOOT_FLY_HOP, f.get("z0") + (tz - f.get("z0")) * e)
		f.mesh.rotation.y = f.get("spin") + e * LOOT_FLY_SPIN
		var shrink = maxf(0.0, (k - 0.55) / 0.45)
		f.mesh.scale = Vector3.ONE * (1.0 - (1.0 - LOOT_FLY_MIN) * shrink)


static func reset_loot_flights():
	for f in loot_flights:
		f.mesh.scale = Vector3.ONE * 1.0
		Rig.scene.remove(f.get("mesh"))
	loot_flights.clear()


static func spawn_loot(x, z, value, chips = 1.0):
	if chips == null:
		chips = 1.0
	var _d1 = SceneMan.active_scene.clamp_drop_pos(x, z)
	var px = _d1[0]
	var pz = _d1[1]
	var ground_y = Kit.nn(Kit.at(_d1, 2), 0.0)
	var per = maxf(1.0, floorf(float(value) / chips + 0.5))
	for i in Kit.count(chips):
		var mesh = build_loot_mesh()
		var a = Kit.rnd() * 6.283
		var r = 3.0 + Kit.rnd() * 6.0 if chips > 1.0 else 0.0
		mesh.position = Vector3(px + cos(a) * r, ground_y + LOOT_HOVER, pz + sin(a) * r)
		Rig.scene.add(mesh)
		St.drops.append({
			mesh = mesh, type = "loot", value = per, groundY = ground_y, timer = Cfg.data.drops.lootLifetimeSec,
			spin = Kit.rnd() * 6.283,
		})


static func spawn_drop(pos):
	if Kit.rnd() >= Cfg.data.drops.magChance:
		return
	var owned = AmmoPickups.AMMO_WEAPONS.filter(func(w): return St.player.get("owned")[w])
	var w = owned[floorf(Kit.rnd() * owned.size())] if owned.size() else "pistol"
	spawn_ammo_drop(pos.x, pos.z, w)


static func update_drops(dt, t):
	if full_info_cd > 0.0:
		full_info_cd -= dt
	if loot_snd_cd > 0.0:
		loot_snd_cd -= dt
	update_loot_flights(dt)
	for i in range(St.drops.size() - 1, -1, -1):
		var d = St.drops[i]
		d.timer -= dt
		if d.get("type") == "loot":
			d.spin += 5.0 * dt
			d.mesh.rotation.y = d.get("spin")
			var dist_l = Kit.hypot(Rig.camera.position.x - d.get("mesh").position.x, Rig.camera.position.z - d.get("mesh").position.z)
			d.mesh.position.y = Kit.or_(d.get("groundY"), 0.0) + LOOT_HOVER + sin(t * 4.0 + i) * LOOT_BOB
			if dist_l < loot_pickup_radius():
				St.add_score(d.get("value"))
				if loot_snd_cd <= 0.0:
					loot_snd_cd = 0.12
					Sfx.play_sfx(Sfx.sfx_pickup, 0.5)
				Dom.show_pickup("+%s MONEY" % [Kit.s(d.get("value"))], "#ffb03b")
				Hud.update_ui()
				begin_loot_flight(d.get("mesh"))
				St.drops.remove_at(i)
				continue
			if d.get("timer", NAN) <= 0.0:
				Rig.scene.remove(d.get("mesh"))
				St.drops.remove_at(i)
			continue
		d.mesh.rotation.y += 3.0 * dt
		d.mesh.position.y = Kit.or_(d.get("groundY"), 0.0) + 1.2 + sin(t * 3.0 + i) * 0.3
		var dist = Kit.hypot(d.get("mesh").position.x - Rig.camera.position.x, d.get("mesh").position.z - Rig.camera.position.z)
		if dist < loot_pickup_radius():
			var kind = Kit.or_(Kit.at(AmmoPickups.AMMO_KINDS, d.get("weapon")), AmmoPickups.AMMO_KINDS.get("pistol")) if d.get("type") == "ammo" else null
			var unowned = d.get("type") == "ammo" and not Kit.at(St.player.get("owned"), d.get("weapon"))
			var _v1 = ((unowned if unowned else St.player[d.get("weapon")].get("ammo", NAN) >= St.max_ammo_for(d.get("weapon"))) if d.get("type") == "ammo" else false)
			var is_full = (_v1 if Kit.truthy(_v1) else d.get("type") == "medkit" and St.player.get("medkits", NAN) >= Cfg.data.player.maxMedkits)
			if is_full:
				if full_info_cd <= 0.0:
					full_info_cd = 1.2
					Dom.show_pickup("Medkit already carried" if d.get("type") != "ammo" else "%s — you don't own that weapon" % [kind.get("label")] if unowned else "%s already full" % [kind.get("label")], "#b8b8b8")
			else:
				if d.get("type") == "ammo":
					var w = d.get("weapon")
					St.player[w].ammo = minf(St.max_ammo_for(w), St.player[w].get("ammo") + Cfg.data.weapons[w].get("ammoPickup"))
					Dom.show_pickup("+%s %s" % [Kit.s(Cfg.data.weapons[w].get("ammoPickup")), kind.get("label")], kind.get("color"))
				elif d.get("type") == "medkit":
					St.player.medkits = minf(Cfg.data.player.maxMedkits, St.player.get("medkits") + 1.0)
					Dom.show_pickup("+1 Medkit (press 4 to use)", "#ff6b81")
				Sfx.play_sfx(Sfx.sfx_pickup)
				Hud.update_ui()
				begin_loot_flight(d.get("mesh"))
				St.drops.remove_at(i)
				continue
		if d.get("timer", NAN) <= 0.0:
			Rig.scene.remove(d.get("mesh"))
			St.drops.remove_at(i)
