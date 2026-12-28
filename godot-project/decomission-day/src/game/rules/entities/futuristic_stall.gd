extends RefCounted

# port dari src/entities/futuristicStall.js

const Geo = preload("res://src/game/engine/geo.gd")
const Grp = preload("res://src/game/engine/grp.gd")
const Msh = preload("res://src/game/engine/msh.gd")
const Mtl = preload("res://src/game/engine/mtl.gd")
const Palette = preload("res://src/game/engine/palette_.gd")


static func stall_group():
	var group = Grp.new()
	group.user_data.name = "Stall"
	var counter_mat = Mtl.lambert({color = Palette.PAL.gunmetal})
	var wood_mat = Mtl.lambert({color = Palette.PAL.wood})
	var post_mat = Mtl.lambert({color = Palette.PAL.steel})
	var roof_mat = Mtl.lambert({color = Palette.PAL.ink})
	var sign_mat = Mtl.lambert({color = Palette.PAL.screenBg, emissive = Palette.PAL.tech, emissiveIntensity = 0.7})
	var mk = func(geo, mat, x, y, z):
		var m = Msh.new(geo, mat)
		m.position = Vector3(x, y, z)
		group.add(m)
		return m
	mk.call(Geo.box(2.0, 0.9, 0.9), counter_mat, 0.0, 0.45, 0.0)
	mk.call(Geo.box(2.1, 0.06, 1.0), wood_mat, 0.0, 0.93, 0.0)
	var post_geo = Geo.box(0.07, 1.96, 0.07)
	for x in [-0.95, 0.95]:
		for z in [-0.5, 0.5]:
			mk.call(post_geo, post_mat, x, 0.98, z)
	mk.call(Geo.box(2.2, 0.08, 1.2), roof_mat, 0.0, 2.0, 0.0)
	mk.call(Geo.box(1.5, 0.35, 0.05), sign_mat, 0.0, 1.68, 0.5)
	return group


static func build_futuristic_stall_mesh(sx = null, sy = null, sz = null):
	var sg = stall_group()
	sg.scale = Vector3(sx / 2.2, sy / 2.05, sz / 1.2)
	var g = Grp.new()
	g.add(sg)
	return g
