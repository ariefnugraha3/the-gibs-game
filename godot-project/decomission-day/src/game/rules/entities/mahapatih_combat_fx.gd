extends RefCounted

# port dari src/entities/mahapatihCombatFx.js

const Cfg = preload("res://src/game/engine/cfg.gd")
const Geo = preload("res://src/game/engine/geo.gd")
const Grp = preload("res://src/game/engine/grp.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Msh = preload("res://src/game/engine/msh.gd")
const Mtl = preload("res://src/game/engine/mtl.gd")
const Rig = preload("res://src/game/engine/rig.gd")

static var up = null
static var direction = null


static func _boot():
	up = Vector3(0.0, 1.0, 0.0)
	direction = Vector3()


static func ease_(x):
	x = maxf(0.0, minf(1.0, x))
	return x * x * (3.0 - 2.0 * x)


static func mix(a, b, t):
	return a + (b - a) * ease_(t)


static func build_mahapatih_combat_fx(parent):
	var root = Grp.new()
	root.name = "Mahapatih-Electric-FX"
	parent.add(root)
	var sweep = Grp.new()
	var hit = Grp.new()
	root.add(sweep)
	root.add(hit)
	var geometry = Geo.box(1.0, 1.0, 1.0)
	var strands = []
	var sparks = []
	for _e1 in [[sweep, strands, 48.0], [hit, sparks, 24.0]]:
		var group = _e1[0]
		var list = _e1[1]
		var count = _e1[2]
		var material = Mtl.basic({color = 0x91dcff, transparent = true, opacity = 0.85, depthWrite = false, toneMapped = false})
		for i in Kit.count(count):
			var m = Msh.new(geometry, material)
			group.add(m)
			list.append(m)
	hit.visible = false
	sweep.visible = hit.visible
	return {root = root, sweep = sweep, hit = hit, strands = strands, sparks = sparks, hitT = 0.0, hits = 0.0}


static func segment(m, ax, ay, az, bx, by, bz, width):
	direction = Vector3(bx - ax, by - ay, bz - az)
	var length = direction.length()
	m.position = Vector3((ax + bx) / 2.0, (ay + by) / 2.0, (az + bz) / 2.0)
	m.scale = Vector3(width, length, width)
	if length > 0.001:
		direction = direction.normalized()
		m.quaternion = Quaternion(up, direction)


static func update_mahapatih_electric(b, dt):
	var fx = b.get("combatFx")
	var h = Cfg.data.campaign.bosses.mahapatih.hardline
	var active = b.get("phase") == "hardline" and b.get("transitionT", NAN) <= 0.0 and b.get("sweepState") == "active"
	fx.sweep.visible = Kit.truthy(active)
	if active:
		fx.sweep.position = b.get("parts").get("group").position
		fx.sweep.rotation.y = -b.get("sweepAngle")
		for i in fx.get("strands").size():
			var row = floorf(i / 16.0)
			var j = fmod(i, 16.0)
			var x0 = -150.0 + j * 18.75
			var x1 = x0 + 18.75
			var angle = b.get("sweepAngle") + (PI if x0 < 0.0 else 0.0) + b.get("parts").get("group").rotation.y
			var count = b.get("hardlines").size()
			var sector = fmod(fmod(floorf((angle - PI / 4.0) / (PI * 2.0) * count + 0.5), count) + count, count)
			fx.strands[i].visible = not (not Kit.g(Kit.at(b.get("hardlines"), sector), "alive"))
			var wave = func(n): return sin(n * 2.7 + b.get("hoverT") * 36.0 + row) * (row + 1.0)
			segment(fx.get("strands")[i], x0, 3.0 + row * 4.0 + wave.call(j), wave.call(j) * 0.8, x1, 3.0 + row * 4.0 + wave.call(j + 1.0), wave.call(j + 1.0) * 0.8, 0.8 if row == 1.0 else 0.4)
		fx.strands[0].material.opacity = 0.6 + absf(sin(b.get("hoverT") * 41.0)) * 0.4
	fx.hitT = maxf(0.0, fx.get("hitT") - dt)
	fx.hit.visible = fx.get("hitT", NAN) > 0.0
	if fx.get("hit").visible:
		fx.hit.position = Vector3(Rig.camera.position.x, Rig.camera.position.y - Cfg.data.player.eyeHeight, Rig.camera.position.z)
		for i in Kit.len_of(fx.get("sparks")):
			var a = i * PI * 2.0 / 8.0 + b.get("hoverT") * 9.0
			var row = floorf(i / 8.0)
			var r = 5.0 + sin(i * 7.0 + b.get("hoverT") * 55.0) * 2.0
			segment(fx.get("sparks")[i], cos(a) * r, 3.0 + row * 5.0, sin(a) * r, cos(a + 0.5) * (r + 1.0), 8.0 + row * 5.0, sin(a + 0.5) * (r + 1.0), 0.65)
		fx.sparks[0].material.opacity = minf(1.0, float(fx.get("hitT")) / h.get("electricHitSec") * 2.0)


static func pose_mahapatih_blade(p, state, k, radius):
	var wind = state == "bladeTelegraph"
	var first = state == "bladeFirst"
	var second = state == "bladeSecond"
	var recover = state == "bladeRecover"
	var cut = Kit.or_(first, second)
	var turn = mix(0.0, -0.85, k) if wind else mix(-0.85, 1.15, k) if first else mix(1.15, -1.3, k) if second else mix(-1.3, 0.0, k)
	p.torso.rotation.y = turn
	p.pelvis.rotation.y = turn * 0.23
	p.torso.rotation.x = mix(0.0, -0.22, k) if wind else sin(k * PI) * 0.3 if cut else mix(0.08, 0.0, k)
	p.torso.rotation.z = sin(k * PI) * (-0.18 if first else 0.18) if cut else 0.0
	p.head.rotation.y = -turn * 0.65
	p.combat.position.y = 9.0 + (sin(k * PI) * (1.8 if first else 3.2) if cut else 0.0)
	for i in 2:
		var side = 1.0 if i else -1.0
		var t = maxf(0.0, minf(1.0, (k - (0.08 if i else 0.0)) / (0.92 if i else 1.0)))
		var shoulder = p.get("arms")[i].get("shoulder")
		shoulder.rotation.x = mix(0.0, -1.8, t) if wind else mix(-1.8, 0.15, t) if first else mix(0.15, -1.45, t) if second else mix(-1.45, 0.0, t)
		shoulder.rotation.z = side * (mix(0.0, 0.9, t) if wind else mix(0.9, -0.55, t) if first else mix(-0.55, 0.7, t) if second else mix(0.7, 0.0, t))
		p.arms[i].arm.rotation.x = -sin(t * PI) * 0.5 if cut else 0.0
		p.blades[i].rotation = Vector3(-0.9 if cut else -k * 0.4 if wind else mix(-0.9, 0.0, k), side * turn * 0.3, side * sin(t * PI) * 0.65 if cut else 0.0)
		p.legsCombat[i].rotation.x = side * sin(k * PI) * 0.14 if cut else 0.0
		var trail = p.get("slashTrails")[i]
		trail.visible = Kit.truthy(cut)
		trail.material.opacity = sin(t * PI) * 0.95 if cut else 0.0
		trail.rotation = Vector3(-PI / 2.0 + side * 0.45, 0.0, turn + side * t * PI * 1.5)
		trail.position.y = 12.0 + i * 5.0 + (sin(t * PI) * 10.0 if second else 0.0)
		trail.scale = Vector3.ONE * (radius / 35.0)
	if recover and k >= 1.0:
		p.pelvis.rotation.y = 0.0
		p.combat.position.y = 9.0
		for arm in p.get("arms"):
			arm.arm.rotation.x = 0.0
