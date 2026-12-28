extends RefCounted

# port dari src/utils/math.js

const Kit = preload("res://src/game/engine/kit.gd")


static func rand(a, b):
	return a + Kit.rnd() * (b - a)


static func clamp_(v, lo, hi):
	return maxf(lo, minf(hi, v))


static func smooth01(u):
	return u * u * (3.0 - 2.0 * u)


static func seg_point_dist2(ax, ay, az, bx, by, bz, px, py, pz):
	var abx = bx - ax
	var aby = by - ay
	var abz = bz - az
	var apx = px - ax
	var apy = py - ay
	var apz = pz - az
	var len2 = abx * abx + aby * aby + abz * abz
	var t = clampf(float(apx * abx + apy * aby + apz * abz) / len2, 0.0, 1.0) if len2 > 0.0 else 0.0
	var dx = apx - abx * t
	var dy = apy - aby * t
	var dz = apz - abz * t
	return dx * dx + dy * dy + dz * dz
