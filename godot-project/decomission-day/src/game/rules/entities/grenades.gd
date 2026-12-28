extends RefCounted

# port dari src/entities/grenades.js

const Cfg = preload("res://src/game/engine/cfg.gd")
const Fx = preload("res://src/game/engine/fx.gd")
const Geo = preload("res://src/game/engine/geo.gd")
const Grp = preload("res://src/game/engine/grp.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Msh = preload("res://src/game/engine/msh.gd")
const Mtl = preload("res://src/game/engine/mtl.gd")
const Rig = preload("res://src/game/engine/rig.gd")
const SceneMan = preload("res://src/game/rules/core/scene_man.gd")
const Sfx = preload("res://src/game/engine/sfx.gd")
const St = preload("res://src/game/rules/core/st.gd")

const NADE_R := 1.5

static var NADE_GEO = null
static var NADE_MAT = null
static var RKT_GEO = null
static var RKT_MAT = null


static func _boot():
	NADE_GEO = {
		body = Geo.sphere(1.5, 12.0, 10.0), ringEq = Geo.torus(1.48, 0.1, 6.0, 18.0),
		ringSm = Geo.torus(1.3, 0.09, 6.0, 16.0), neck = Geo.cylinder(0.42, 0.54, 0.5, 8.0),
		head = Geo.cylinder(0.52, 0.52, 0.55, 8.0), lever = Geo.box(0.3, 1.55, 0.34),
		pin = Geo.torus(0.3, 0.07, 6.0, 12.0),
	}
	NADE_MAT = {
		body = Mtl.lambert({color = 0x4a5c2e, emissive = 0x121a0a}),
		groove = Mtl.lambert({color = 0x33421e, emissive = 0x0c1208}),
		steel = Mtl.lambert({color = 0x9aa1a8, emissive = 0x14161a}),
		lever = Mtl.lambert({color = 0x707a3c, emissive = 0x10120a}),
		pin = Mtl.lambert({color = 0xd8b03a, emissive = 0x241a06}),
	}
	RKT_GEO = {
		body = Geo.cylinder(0.5, 0.5, 3.0, 10.0).rotate_x(PI / 2.0),
		nose = Geo.cone(0.5, 1.3, 10.0).rotate_x(PI / 2.0),
		nozzle = Geo.cylinder(0.34, 0.42, 0.5, 8.0).rotate_x(PI / 2.0), finH = Geo.box(2.0, 0.08, 0.9),
		finV = Geo.box(0.08, 2.0, 0.9), flame = Geo.cone(0.3, 0.9, 8.0).rotate_x(-PI / 2.0),
	}
	RKT_MAT = {
		body = Mtl.lambert({color = 0x4d5638, emissive = 0x12160a}),
		nose = Mtl.lambert({color = 0xb3402e, emissive = 0x2a0c08}),
		steel = Mtl.lambert({color = 0x9aa1a8, emissive = 0x14161a}),
		nozzle = Mtl.lambert({color = 0x23262b}), flame = Mtl.basic({color = 0xffb03b, toneMapped = false}),
	}


static func build_grenade_mesh(scale_ = 1.0):
	var grp = Grp.new()
	var add = func(geo, mat, x, y, z, rx = 0.0, rz = 0.0, shadow = false):
		var m = Msh.new(geo, mat)
		m.position = Vector3(x, y, z)
		m.rotation.x = rx
		m.rotation.z = rz
		m.cast_shadow = Kit.truthy(shadow)
		grp.add(m)
		return m
	add.call(NADE_GEO.get("body"), NADE_MAT.get("body"), 0.0, 0.0, 0.0, 0.0, 0.0, true)
	add.call(NADE_GEO.get("ringEq"), NADE_MAT.get("groove"), 0.0, 0.0, 0.0, PI / 2.0)
	add.call(NADE_GEO.get("ringSm"), NADE_MAT.get("groove"), 0.0, 0.66, 0.0, PI / 2.0)
	add.call(NADE_GEO.get("ringSm"), NADE_MAT.get("groove"), 0.0, -0.66, 0.0, PI / 2.0)
	add.call(NADE_GEO.get("ringEq"), NADE_MAT.get("groove"), 0.0, 0.0, 0.0)
	add.call(NADE_GEO.get("neck"), NADE_MAT.get("steel"), 0.0, 1.62, 0.0)
	add.call(NADE_GEO.get("head"), NADE_MAT.get("steel"), 0.0, 2.02, 0.0)
	add.call(NADE_GEO.get("lever"), NADE_MAT.get("lever"), 0.66, 1.28, 0.0, 0.0, -0.42)
	add.call(NADE_GEO.get("pin"), NADE_MAT.get("pin"), 0.0, 2.05, 0.56)
	grp.scale = Vector3.ONE * scale_
	return grp


static func build_rocket_mesh(scale_ = 1.0):
	var grp = Grp.new()
	var add = func(geo, mat, z, shadow = false):
		var m = Msh.new(geo, mat)
		m.position.z = z
		m.cast_shadow = Kit.truthy(shadow)
		grp.add(m)
		return m
	add.call(RKT_GEO.get("body"), RKT_MAT.get("body"), -0.2, true)
	add.call(RKT_GEO.get("nose"), RKT_MAT.get("nose"), 1.95)
	add.call(RKT_GEO.get("nozzle"), RKT_MAT.get("nozzle"), -1.95)
	add.call(RKT_GEO.get("finH"), RKT_MAT.get("steel"), -1.45)
	add.call(RKT_GEO.get("finV"), RKT_MAT.get("steel"), -1.45)
	add.call(RKT_GEO.get("flame"), RKT_MAT.get("flame"), -2.55)
	grp.scale = Vector3.ONE * scale_
	grp.user_data.rocket = true
	return grp


static func nudge_grenade(g, px, pz, radius):
	var dx = g.get("mesh").position.x - px
	var dz = g.get("mesh").position.z - pz
	var d = Kit.hypot(dx, dz)
	var min_d = radius + NADE_R
	if d >= min_d or d < 0.0001:
		return
	var nx = dx / d
	var nz = dz / d
	g.mesh.position.x = px + nx * min_d
	g.mesh.position.z = pz + nz * min_d
	var cur = g.get("vx") * nx + g.get("vz") * nz
	if cur < Cfg.data.grenade.pushSpeed:
		var add = Cfg.data.grenade.pushSpeed - cur
		g.vx += nx * add
		g.vz += nz * add


static func update_grenades(dt):
	for i in range(St.grenades.size() - 1, -1, -1):
		var g = St.grenades[i]
		g.fuse -= dt
		if g.get("fuse", NAN) <= 0.0:
			Fx.explode_at(g.get("mesh").position)
			Rig.scene.remove(g.get("mesh"))
			St.grenades.remove_at(i)
			continue
		var old_gx = g.get("mesh").position.x
		var old_gz = g.get("mesh").position.z
		g.vy -= Cfg.data.player.gravity * dt
		g.mesh.position.x += g.get("vx") * dt
		g.mesh.position.y += g.get("vy") * dt
		g.mesh.position.z += g.get("vz") * dt
		if g.get("rolled") and g.get("mesh").position.y < NADE_R + 5.0:
			nudge_grenade(g, Rig.camera.position.x, Rig.camera.position.z, St.player.get("radius"))
			for zi in St.robots.size():
				var zb = St.robots[zi]
				if zb.get("state") == "jumping" or zb.get("kind") == "boss":
					continue
				nudge_grenade(g, zb.get("mesh").position.x, zb.get("mesh").position.z, 3.5)
		SceneMan.active_scene.grenade_collide(g, old_gx, old_gz)
		var g_floor = SceneMan.active_scene.ground_height(g.get("mesh").position.x, g.get("mesh").position.z, g.get("mesh").position.y - NADE_R) + NADE_R
		if g.get("mesh").position.y <= g_floor:
			g.mesh.position.y = g_floor
			if not g.get("rolled"):
				g.rolled = true
				var d_n = Kit.hypot(g.get("mesh").position.x - Rig.camera.position.x, g.get("mesh").position.z - Rig.camera.position.z)
				if d_n < 90.0:
					Sfx.play_sfx(Sfx.sfx_nade_roll, maxf(0.08, 0.6 * (1.0 - d_n / 90.0)))
			if g.get("vy", NAN) < -9.0:
				g.vy = -g.get("vy") * 0.42
				g.vx *= 0.72
				g.vz *= 0.72
			else:
				g.vy = 0.0
				var fr = maxf(0.0, 1.0 - 2.0 * dt)
				g.vx *= fr
				g.vz *= fr
		var ghv = Kit.hypot(g.get("vx"), g.get("vz"))
		if ghv > 0.4:
			St._v3 = Vector3(g.get("vz") / ghv, 0.0, -g.get("vx") / ghv)
			g.get("mesh").rotate_on_world_axis(St._v3, ghv * dt / NADE_R)
