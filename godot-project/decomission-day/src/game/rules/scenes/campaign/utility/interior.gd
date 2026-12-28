extends RefCounted

# port dari src/scenes/campaign/utility/interior.js

const Kit = preload("res://src/game/engine/kit.gd")
const Mtl = preload("res://src/game/engine/mtl.gd")
const Palette = preload("res://src/game/engine/palette_.gd")
const Tex = preload("res://src/game/engine/tex.gd")

const TEAL := "#2fb8a6"
const STRIP_Y := 22.0
const STRIP_H := 5.0


static func build_interior_floor_mat(rep_x, rep_y):
	return Mtl.lambert({map = Tex.surf("floor")})


static func wall_diffuse():
	var _fn1 = func(g = null, w = null, h = null):
		g.fillStyle = "#918b7f"
		g.fillRect.call(0.0, 0.0, w, h)
		Tex.speckle(g, w, h, ["#978f83", "#8a8276", "#9c968a", "#847d71"], 150.0, 1.0, 4.0)
		g.fillStyle = "rgba(206,199,186,0.7)"
		g.fillRect.call(0.0, 0.0, w, 6.0)
		g.fillStyle = "rgba(40,38,34,0.6)"
		g.fillRect.call(0.0, 6.0, w, 1.0)
		g.fillStyle = "rgba(46,44,40,0.55)"
		g.fillRect.call(Kit.i32(w / 3.0) - 1.0, 8.0, 2.0, h - 8.0)
		g.fillRect.call(Kit.i32(2.0 * w / 3.0) - 1.0, 8.0, 2.0, h - 8.0)
		g.fillStyle = "rgba(196,190,178,0.35)"
		g.fillRect.call(Kit.i32(w / 3.0) + 1.0, 8.0, 1.0, h - 8.0)
		g.fillRect.call(Kit.i32(2.0 * w / 3.0) + 1.0, 8.0, 1.0, h - 8.0)
		g.fillStyle = "#1c2b28"
		g.fillRect.call(0.0, STRIP_Y - 2.0, w, STRIP_H + 4.0)
		g.fillStyle = TEAL
		g.fillRect.call(0.0, STRIP_Y, w, STRIP_H)
		g.fillStyle = "rgba(220,255,248,0.5)"
		g.fillRect.call(0.0, STRIP_Y + 1.0, w, 1.0)
		g.fillStyle = "rgba(56,54,48,0.6)"
		for bx in [10.0, w / 2.0, w - 10.0]:
			g.beginPath.call()
			g.arc.call(bx, h - 12.0, 2.0, 0.0, 6.283)
			g["fill"].call()
	return Tex.make_texture(128.0, 128.0, _fn1, 1.0, 1.0)


static func wall_emissive():
	var _fn1 = func(g = null, w = null, h = null):
		g.fillStyle = "#000"
		g.fillRect.call(0.0, 0.0, w, h)
		g.fillStyle = "#eafff9"
		g.fillRect.call(0.0, STRIP_Y, w, STRIP_H)
	return Tex.make_texture(128.0, 128.0, _fn1, 1.0, 1.0)


static func wall_height(g = null, w = null, h = null):
	g.fillStyle = "rgb(150,150,150)"
	g.fillRect.call(0.0, 0.0, w, h)
	g.fillStyle = "rgb(180,180,180)"
	g.fillRect.call(0.0, 0.0, w, 6.0)
	g.fillStyle = "rgb(92,92,92)"
	g.fillRect.call(Kit.i32(w / 3.0) - 1.0, 8.0, 2.0, h - 8.0)
	g.fillRect.call(Kit.i32(2.0 * w / 3.0) - 1.0, 8.0, 2.0, h - 8.0)
	g.fillRect.call(0.0, STRIP_Y - 2.0, w, STRIP_H + 4.0)


static func build_interior_wall_mat():
	return Mtl.phong({
		map = wall_diffuse(), normalMap = Tex.make_normal_map(128.0, 128.0, wall_height, 2.0),
		emissiveMap = wall_emissive(), emissive = Kit.hex(Palette.PAL.tech),
		emissiveIntensity = minf(Palette.EMISSIVE_MAX, 0.7), shininess = 18.0, specular = 0x24262a,
	})
