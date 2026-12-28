extends RefCounted

# port dari src/entities/ammoPickups.js

const Geo = preload("res://src/game/engine/geo.gd")
const Grp = preload("res://src/game/engine/grp.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Msh = preload("res://src/game/engine/msh.gd")
const Mtl = preload("res://src/game/engine/mtl.gd")
const Palette = preload("res://src/game/engine/palette_.gd")

const BRASS := 0xc9a227
const BRASS_EM := 0x5a4408
const HULL := Palette.PAL.hazard
const OLIVE := 0x5c6238

static var GEO = null
static var MAT = null
static var AMMO_KINDS = null
static var AMMO_WEAPONS = null


static func _boot():
	GEO = {
		crate = Geo.box(5.4, 1.7, 3.6), tray = Geo.box(6.0, 1.2, 3.2), lid = Geo.box(5.4, 0.5, 1.5),
		label = Geo.box(2.4, 0.28, 0.9), pistolRound = Geo.cylinder(0.34, 0.34, 1.5, 8.0),
		pistolTip = Geo.cone(0.32, 0.6, 8.0), shell = Geo.cylinder(0.52, 0.52, 2.2, 10.0),
		shellHead = Geo.cylinder(0.56, 0.56, 0.8, 10.0), magSeg = Geo.box(1.05, 1.35, 1.85),
		magBase = Geo.box(1.3, 0.45, 2.2), magLips = Geo.box(1.12, 0.45, 1.7),
		nadeBody = Geo.cylinder(1.15, 1.15, 2.6, 12.0), nadeCase = Geo.cylinder(1.22, 1.22, 1.1, 12.0),
		nadeNose = Geo.sphere(1.15, 12.0, 8.0), rack = Geo.box(6.2, 0.9, 3.4),
	}
	MAT = {
		brass = Mtl.lambert({color = BRASS, emissive = BRASS_EM}),
		polymer = Mtl.lambert({color = 0x4d5660, emissive = 0x171c20}),
		trim = Mtl.lambert({color = Palette.PAL.ink}), steel = Mtl.lambert({color = Palette.PAL.steel}),
		crate = Mtl.lambert({color = Palette.PAL.gunmetal}),
		hull = Mtl.lambert({color = HULL, emissive = 0x2a0d08}),
		olive = Mtl.lambert({color = OLIVE, emissive = 0x141705}),
		tagPistol = Mtl.basic({color = Palette.PAL.white, toneMapped = false}),
		tagShotgun = Mtl.basic({color = Palette.PAL.hazard, toneMapped = false}),
		tagRifle = Mtl.basic({color = Palette.PAL.amber, toneMapped = false}),
		tagLauncher = Mtl.basic({color = Palette.PAL.tech, toneMapped = false}),
	}
	AMMO_KINDS = {
		pistol = {build = build_pistol_ammo_mesh, label = "Pistol Ammo", color = "#d8d2c4"},
		shotgun = {build = build_shotgun_ammo_mesh, label = "Shotgun Shells", color = "#e06a52"},
		rifle = {build = build_rifle_ammo_mesh, label = "Rifle Ammo", color = "#ffb03b"},
		launcher = {build = build_launcher_ammo_mesh, label = "Grenade Rounds", color = "#2fb8a6"},
	}
	AMMO_WEAPONS = AMMO_KINDS.keys()


static func mesh(geo, mat, x, y, z, rx = 0.0, ry = 0.0, rz = 0.0):
	if ry == null:
		ry = 0.0
	var m = Msh.new(geo, mat)
	m.position = Vector3(x, y, z)
	m.rotation = Vector3(rx, ry, rz)
	return m


static func tag(mat, y):
	return mesh(GEO.get("label"), mat, 0.0, y, -1.9)


static func build_pistol_ammo_mesh(_a0 = null, _a1 = null, _a2 = null):
	var g = Grp.new()
	g.add(mesh(GEO.get("crate"), MAT.get("crate"), 0.0, 0.85, 0.0))
	g.add(mesh(GEO.get("lid"), MAT.get("trim"), 0.0, 1.85, -1.0))
	for i in 3:
		for zz in [0.45, -0.35]:
			var x = -1.5 + i * 1.5
			g.add(mesh(GEO.get("pistolRound"), MAT.get("brass"), x, 2.35, zz))
			g.add(mesh(GEO.get("pistolTip"), MAT.get("brass"), x, 3.35, zz))
	g.add(tag(MAT.get("tagPistol"), 1.9))
	return g


static func build_shotgun_ammo_mesh(_a0 = null, _a1 = null, _a2 = null):
	var g = Grp.new()
	g.add(mesh(GEO.get("tray"), MAT.get("crate"), 0.0, 0.6, 0.0))
	for i in 4:
		var x = -2.1 + i * 1.4
		g.add(mesh(GEO.get("shell"), MAT.get("hull"), x, 2.3, -0.5))
		g.add(mesh(GEO.get("shellHead"), MAT.get("brass"), x, 1.4, -0.5))
	g.add(mesh(GEO.get("shell"), MAT.get("hull"), 0.6, 1.75, 1.0, 0.0, 0.0, PI / 2.0))
	g.add(mesh(GEO.get("shellHead"), MAT.get("brass"), -0.9, 1.75, 1.0, 0.0, 0.0, PI / 2.0))
	g.add(tag(MAT.get("tagShotgun"), 1.5))
	return g


static func add_banana_mag(g, ox, oz, tilt):
	for _e1 in [[2.3, -0.34, 0.1], [1.15, -0.15, 0.26], [0.02, 0.24, 0.42]]:
		var y = _e1[0]
		var z = _e1[1]
		var rx = _e1[2]
		var s = mesh(GEO.get("magSeg"), MAT.get("polymer"), ox, y, oz + z, rx)
		s.rotation.y = tilt
		g.add(s)
	g.add(mesh(GEO.get("magBase"), MAT.get("trim"), ox, -0.6, oz + 0.55, 0.42, tilt))
	g.add(mesh(GEO.get("magLips"), MAT.get("trim"), ox, 3.0, oz - 0.45, 0.1, tilt))
	g.add(mesh(GEO.get("pistolRound"), MAT.get("brass"), ox - 0.13, 3.4, oz - 0.5, PI / 2.0, tilt))
	g.add(mesh(GEO.get("pistolTip"), MAT.get("brass"), ox - 0.13, 3.4, oz - 1.35, -PI / 2.0, tilt))


static func build_rifle_ammo_mesh(_a0 = null, _a1 = null, _a2 = null):
	var g = Grp.new()
	add_banana_mag(g, -1.1, 0.3, 0.1)
	add_banana_mag(g, 1.2, -0.4, -0.14)
	g.add(mesh(GEO.get("tray"), MAT.get("steel"), 0.0, 0.25, 0.2))
	g.add(tag(MAT.get("tagRifle"), 1.2))
	return g


static func build_launcher_ammo_mesh(_a0 = null, _a1 = null, _a2 = null):
	var g = Grp.new()
	g.add(mesh(GEO.get("rack"), MAT.get("crate"), 0.0, 0.45, 0.0))
	for i in 3:
		var x = -1.9 + i * 1.9
		g.add(mesh(GEO.get("nadeCase"), MAT.get("brass"), x, 1.45, 0.0))
		g.add(mesh(GEO.get("nadeBody"), MAT.get("olive"), x, 3.3, 0.0))
		g.add(mesh(GEO.get("nadeNose"), MAT.get("olive"), x, 4.6, 0.0))
	g.add(tag(MAT.get("tagLauncher"), 1.1))
	return g


static func build_ammo_mesh(w):
	return Kit.or_(Kit.at(AMMO_KINDS, w), AMMO_KINDS.get("pistol")).build.call()
