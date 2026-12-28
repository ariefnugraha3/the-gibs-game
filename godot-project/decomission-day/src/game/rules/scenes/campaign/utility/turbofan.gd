extends RefCounted

# port dari src/scenes/campaign/utility/turbofan.js

const Geo = preload("res://src/game/engine/geo.gd")
const Grp = preload("res://src/game/engine/grp.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Msh = preload("res://src/game/engine/msh.gd")

const FAN_DUCT_RATIO := 0.8


static func turbofan_fan_radius(cowl_radius):
	return cowl_radius * FAN_DUCT_RATIO


static func tube(parent, mat, radius, height, dz, radial = 14.0):
	if radial == null:
		radial = 14.0
	var m = Msh.new(Geo.cylinder(radius, radius, height, radial), mat)
	m.position.z = dz
	m.rotation.x = PI * 0.5
	m.cast_shadow = true
	m.receive_shadow = true
	parent.add(m)
	return m


static func cone(parent, mat, radius, height, dz, dir = 1.0, radial = 10.0):
	var m = Msh.new(Geo.cone(radius, height, radial), mat)
	m.position.z = dz
	m.rotation.x = dir * PI * 0.5
	m.cast_shadow = true
	parent.add(m)
	return m


static func build_turbofan(parent, mats, opts = {}):
	var cowl_r = maxf(0.05, Kit.or_(opts.get("cowlRadius"), 1.0))
	var len_ = maxf(cowl_r * 2.2, (Kit.len_of(opts) if Kit.len_of(opts) else cowl_r * 3.4))
	var fan_r = turbofan_fan_radius(cowl_r)
	var blades = maxf(6.0, Kit.or_(Kit.i32(opts.get("blades")), 12.0))
	var lip = Kit.or_(mats.get("lip"), mats.get("cowl"))
	var duct = Kit.or_(mats.get("duct"), mats.get("hub"))
	var nozzle = Kit.or_(mats.get("nozzle"), mats.get("cowl"))
	var g = Grp.new()
	g.position = Vector3(Kit.or_(Kit.g(opts, "x"), 0.0), Kit.or_(Kit.g(opts, "y"), 0.0), Kit.or_(Kit.g(opts, "z"), 0.0))
	parent.add(g)
	tube(g, mats.get("cowl"), cowl_r, len_, 0.0, Kit.or_(opts.get("radial"), 14.0))
	tube(g, lip, cowl_r * 1.08, len_ * 0.1, len_ * 0.5)
	tube(g, lip, cowl_r * 1.04, len_ * 0.08, -len_ * 0.16)
	tube(g, duct, cowl_r * 0.93, len_ * 0.06, len_ * 0.4)
	tube(g, nozzle, cowl_r * 0.78, len_ * 0.16, -len_ * 0.52)
	cone(g, mats.get("hub"), cowl_r * 0.4, len_ * 0.3, -len_ * 0.74, -1.0)
	var fan = Grp.new()
	fan.position.z = len_ * 0.42
	g.add(fan)
	cone(fan, mats.get("hub"), fan_r * 0.22, fan_r * 0.6, fan_r * 0.32)
	for i in Kit.count(blades):
		var arm = Grp.new()
		arm.rotation.z = i * PI / blades
		var blade = Msh.new(Geo.box(fan_r * 0.2, fan_r * 2.0, fan_r * 0.08), mats.get("fan"))
		arm.add(blade)
		fan.add(arm)
	return {group = g, fan = fan, cowlRadius = cowl_r, fanRadius = fan_r, length = len_, blades = blades}
