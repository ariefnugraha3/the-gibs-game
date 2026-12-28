extends RefCounted

# port dari src/entities/nusantaraWardenDeath.js

const Box3 = preload("res://src/game/engine/box3.gd")
const Cfg = preload("res://src/game/engine/cfg.gd")
const Geo = preload("res://src/game/engine/geo.gd")
const Grp = preload("res://src/game/engine/grp.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Msh = preload("res://src/game/engine/msh.gd")
const Mtl = preload("res://src/game/engine/mtl.gd")
const Palette = preload("res://src/game/engine/palette_.gd")
const Rig = preload("res://src/game/engine/rig.gd")
const Sfx = preload("res://src/game/engine/sfx.gd")


static func tuning():
	return Cfg.data.campaign.bosses.warden


static func sat(x):
	return maxf(0.0, minf(1.0, x))


static func ease_(x):
	var k = sat(x)
	return k * k * (3.0 - 2.0 * k)


static func record(node):
	return {
		node = node, parent = node.get("parent"), position = node.position, rotation = node.rotation,
		scale = node.scale, visible = node.visible, startPos = node.position, startRot = node.rotation,
		startScale = node.scale, launch = Vector3(), launchRot = Vector3(), released = false, landed = false,
		launchAt = 0.0, landAge = INF,
	}


static func mesh(root, geometry, color):
	var m = Msh.new(geometry, Mtl.basic({
		color = color, transparent = true, opacity = 0.0, depthWrite = false, toneMapped = false,
		side = Mtl.DOUBLE_SIDE,
	}))
	m.visible = false
	root.add(m)
	return m


static func build_nusantara_warden_death(w):
	var d = tuning().get("deathFx")
	var p = w.get("parts")
	var root = Grp.new()
	root.name = "Nusantara-Warden-Destruction"
	w.get("fxRoot").add(root)
	root.visible = false
	var poses = []
	p.get("group").traverse(func(node): poses.append(record(node)))
	var pose = func(node = null): return Kit.find(poses, func(r): return Kit.same(r.get("node"), node))
	var debris = (p.get("shutters") + p.get("capacitors").map(func(q): return q.get("rig")) + p.get("couplings").map(func(q): return q.get("rig"))).map(pose)
	var _fn1 = func(q):
		return {
			hip = pose.call(q.get("hip")), upper = pose.call(q.get("upper")), lower = pose.call(q.get("lower")),
			foot = pose.call(q.get("foot")),
		}
	var legs = p.get("legs").map(_fn1)
	var _fn2 = func(_u = null, i = null):
		return {
			fired = false,
			flash = mesh(root, Geo.icosahedron(1.0, 1.0), Palette.PAL.white if i == 2.0 else Palette.PAL.amber),
			ring = mesh(root, Geo.ring(0.82, 1.0, 32.0), Palette.PAL.amber),
		}
	var blasts = Kit.gen(5.0, _fn2)
	for b in blasts:
		b.ring.rotation.x = -PI / 2.0
	var spark_geo = Geo.box(0.7, 0.7, 3.0)
	var smoke_geo = Geo.icosahedron(1.0, 1.0)
	var fire_geo = Geo.cone(1.0, 1.0, 7.0)
	var sparks = Kit.gen(d.get("sparkCount"), func(): return mesh(root, spark_geo, Palette.PAL.amber))
	var smoke = Kit.gen(d.get("smokeCount"), func(): return mesh(root, smoke_geo, Palette.PAL.ink))
	var fires = Kit.gen(d.get("fireCount"), func(): return mesh(root, fire_geo, Palette.PAL.amber))
	var glow = mesh(root, smoke_geo, Palette.PAL.white)
	var _fn3 = func(mat):
		return {
			mat = mat, color = Kit.get_hex(mat.get("color")), emissive = mat.get("emissiveIntensity"),
			opacity = mat.get("opacity"), startColor = Kit.clone(mat.get("color")), startEmissive = 0.0,
		}
	var materials = p.get("materials").values().map(_fn3)
	w.deathFx = {
		root = root, poses = poses, debris = debris, legs = legs, blasts = blasts, sparks = sparks,
		smoke = smoke, fires = fires, glow = glow, coreRig = pose.call(p.get("coreRig")),
		core = pose.call(p.get("core")), carrier = pose.call(p.get("group")), materials = materials,
		bounds = Box3.new(), base = Vector3(), time = 0.0, stage = "idle", impact = false, active = false,
		groundY = 0.0,
	}
	return w.get("deathFx")


static func reset_nusantara_warden_death(w):
	var fx = Kit.g(w, "deathFx")
	if fx == null:
		return
	for r in fx.get("poses"):
		if not Kit.same(r.get("node").get("parent"), r.get("parent")):
			r.get("parent").add(r.get("node"))
		r.node.position = r.position
		r.node.rotation = r.rotation
		r.node.scale = r.scale
		r.node.visible = Kit.truthy(r.visible)
		r.landed = false
		r.released = r.get("landed")
		r.launchAt = 0.0
		r.landAge = INF
	for r in fx.get("materials"):
		r.mat.color = Kit.hex(r.get("color"))
		r.mat.opacity = r.get("opacity")
		if Kit.g(r, "emissive") != null:
			r.mat.emissiveIntensity = r.get("emissive")
	for b in fx.get("blasts"):
		b.fired = false
		b.ring.visible = false
		b.flash.visible = b.get("ring").visible
	for list in [fx.get("sparks"), fx.get("smoke"), fx.get("fires")]:
		for m in list:
			m.visible = false
	fx.impact = false
	fx.active = fx.get("impact")
	fx.glow.visible = fx.get("active")
	fx.root.visible = fx.get("glow").visible
	fx.time = 0.0
	fx.stage = "idle"


static func begin_nusantara_warden_death(w):
	var fx = w.get("deathFx")
	var p = w.get("parts")
	if fx.get("active"):
		return
	for r in fx.get("poses"):
		r.startPos = r.get("node").position
		r.startRot = r.get("node").rotation
		r.startScale = r.get("node").scale
	for r in fx.get("materials"):
		r.startColor = r.get("mat").get("color")
		r.startEmissive = Kit.or_(r.get("mat").get("emissiveIntensity"), 0.0)
	fx.base = p.get("group").position
	fx.groundY = Kit.or_(w.get("groundY"), 0.0)
	fx.root.position = p.get("group").position
	fx.root.rotation = p.get("group").rotation
	fx.root.scale = p.get("group").scale
	fx.active = true
	fx.root.visible = fx.get("active")
	fx.time = 0.0
	fx.stage = "overload"
	p.attackCharge.visible = false
	p.shield.visible = p.get("attackCharge").visible
	p.attackCharge.scale = Vector3.ONE * 0.0
	for targets in [p.get("capacitors"), p.get("couplings")]:
		for q in targets:
			for m in [q.get("fx").get("flash"), q.get("fx").get("barBack"), q.get("fx").get("barFill")] + Kit.list(q.get("fx").get("sparks")):
				m.visible = false
				m.scale = Vector3.ONE * 0.0
	update_nusantara_warden_death(w, 0.0)


static func restore_start(r):
	r.node.position = r.get("startPos")
	r.node.rotation = r.get("startRot")


static func floor_safe(fx, node, scale_):
	fx.get("bounds").set_from_object(node)
	if fx.get("bounds").get("min").y < fx.get("groundY") + 0.12:
		node.position.y += (fx.get("groundY") + 0.12 - fx.get("bounds").get("min").y) / scale_


static func pose_at(w, t):
	var b = tuning()
	var d = b.get("deathFx")
	var fx = w.get("deathFx")
	var p = w.get("parts")
	var k = sat(float(t) / b.get("deathSec"))
	var overload = ease_(float(k) / d.get("ruptureFraction"))
	var fall = ease_(float(k - d.get("collapseFraction")) / (d.get("impactFraction") - d.get("collapseFraction")))
	var tremor = sin(t * 39.0) * sin(t * 17.0) * overload * (1.0 - fall)
	var settle = ease_((k - d.get("impactFraction")) / (1.0 - d.get("impactFraction")))
	restore_start(fx.get("carrier"))
	restore_start(fx.get("coreRig"))
	p.coreRig.position.y += overload * 7.0 * (1.0 - fall) - fall * 12.0
	p.coreRig.position.x -= fall * 16.0
	p.coreRig.rotation.y += overload * 0.7 + tremor * 0.06
	p.coreRig.rotation.z += tremor * 0.08 - fall * 1.05
	p.coreRig.position.y += sin(settle * PI * 3.0) * (1.0 - settle) * 1.2
	p.core.visible = k < d.get("ruptureFraction", NAN)
	p.core.scale = fx.get("core").get("startScale") * (1.0 + overload * 0.55 if p.get("core").visible else 0.0)
	p.core.material.emissiveIntensity = 0.7 + overload * 2.0 if p.get("core").visible else 0.0
	for i in fx.get("debris").size():
		var r = fx.get("debris")[i]
		if r.get("released"):
			continue
		restore_start(r)
		if i < p.get("shutters").size():
			var a = i * PI * 2.0 / p.get("shutters").size()
			r.node.position.x += cos(a) * overload * 9.0
			r.node.position.z += sin(a) * overload * 9.0
			r.node.rotation.z += sin(a) * overload * 0.4
		else:
			r.node.rotation.z += tremor * 0.08
	for i in fx.get("legs").size():
		var leg = fx.get("legs")[i]
		var sign_ = 1.0 if fmod(i, 2.0) else -1.0
		restore_start(leg.get("hip"))
		restore_start(leg.get("upper"))
		restore_start(leg.get("lower"))
		restore_start(leg.get("foot"))
		var buckle = ease_((k - d.get("collapseFraction") - i * 0.018) / (d.get("impactFraction") - d.get("collapseFraction")))
		leg.hip.node.position.y -= buckle * 8.0
		leg.hip.node.rotation.y += buckle * sign_ * 0.16
		leg.upper.node.rotation.z += buckle * 0.16 + tremor * sign_ * 0.035
		leg.lower.node.rotation.z -= buckle * 0.23
		leg.foot.node.rotation.z += buckle * sign_ * 0.1
		p.get("group").update_matrix_world(true)
		floor_safe(fx, leg.get("hip").get("node"), Kit.or_(p.get("group").scale.y, 1.0))
	p.get("group").update_matrix_world(true)
	floor_safe(fx, p.get("coreRig"), Kit.or_(p.get("group").scale.y, 1.0))
	var char_ = ease_((k - d.get("ruptureFraction")) / (1.0 - d.get("ruptureFraction")))
	for r in fx.get("materials"):
		r.mat.color = Kit.cmul(r.get("startColor"), 1.0 - char_ * 0.76)
		if Kit.g(r, "emissive") != null and not Kit.same(r.get("mat"), p.get("core").get("material")):
			r.mat.emissiveIntensity = r.get("startEmissive") * (1.0 - char_)


static func fragment_at(w, r, i, age):
	var d = tuning().get("deathFx")
	var fx = w.get("deathFx")
	var drag = maxf(0.001, d.get("drag"))
	var travel = (1.0 - exp(-drag * age)) / drag
	var a = i * 2.399963
	var sign_ = -1.0 if fmod(i, 2.0) else 1.0
	r.node.rotation = Vector3(r.get("launchRot").x + travel * sign_ * (3.0 + i * 0.17), r.get("launchRot").y + travel * 2.8, r.get("launchRot").z + travel * sign_ * 4.2)
	r.node.position = Vector3(r.get("launch").x + cos(a) * d.get("debrisSpeed") * travel, r.get("launch").y + d.get("debrisLift") * age - 0.5 * d.get("gravity") * age * age, r.get("launch").z + sin(a) * d.get("debrisSpeed") * travel)
	fx.get("root").update_matrix_world(true)
	fx.get("bounds").set_from_object(r.get("node"))
	return fx.get("bounds").get("min").y - fx.get("groundY") - 0.12


static func release(w, r, i, at):
	var fx = w.get("deathFx")
	var b = tuning()
	var d = b.get("deathFx")
	fx.get("root").attach(r.get("node"))
	r.launch = r.get("node").position
	r.launchRot = r.get("node").rotation
	r.released = true
	r.launchAt = at
	var horizon = maxf(b.get("deathSec"), 2.0 * d.get("debrisLift") / maxf(1.0, d.get("gravity")) + 4.0)
	var low = 0.0
	var high = horizon
	for step_ in range(1, 97):
		high = horizon * step_ / 96.0
		if fragment_at(w, r, i, high) <= 0.0:
			break
		low = high
	for step_ in 24:
		var middle = (low + high) / 2.0
		if fragment_at(w, r, i, middle) > 0.0:
			low = middle
		else:
			high = middle
	r.landAge = high


static func blast_fraction(d, i):
	return d.get("ruptureFraction") * 0.4 if i == 0.0 else d.get("ruptureFraction") * 0.8 if i == 1.0 else d.get("ruptureFraction") if i == 2.0 else d.get("collapseFraction") if i == 3.0 else d.get("impactFraction")


static func paint_fx(w, t):
	var b = tuning()
	var d = b.get("deathFx")
	var fx = w.get("deathFx")
	var k = sat(float(t) / b.get("deathSec"))
	var age = t - d.get("ruptureFraction") * b.get("deathSec")
	var tail = 1.0 - ease_((k - d.get("impactFraction")) / (1.0 - d.get("impactFraction")))
	fx.glow.visible = age < 0.0
	fx.glow.position = Vector3(w.get("parts").get("coreRig").position.x, w.get("parts").get("coreRig").position.y + 4.0, 0.0)
	fx.glow.scale = Vector3.ONE * (9.0 + ease_(float(k) / d.get("ruptureFraction")) * 10.0)
	fx.glow.material.opacity = 0.12 + ease_(float(k) / d.get("ruptureFraction")) * 0.5
	for i in fx.get("blasts").size():
		var b2 = fx.get("blasts")[i]
		var beat = t - blast_fraction(d, i) * b.get("deathSec")
		var u = sat(float(beat) / d.get("blastSec"))
		var final = i == fx.get("blasts").size() - 1.0
		b2.ring.visible = beat >= 0.0 and beat < d.get("blastSec", NAN) and k < 1.0
		b2.flash.visible = b2.get("ring").visible
		if not b2.get("flash").visible:
			continue
		var size = (38.0 if i == 2.0 else 48.0 if final else 16.0) * (0.2 + u)
		b2.flash.position = Vector3(-16.0 if final else sin(i * 3.0) * 12.0, 8.0 if final else 33.0, cos(i * 3.0) * 8.0)
		b2.flash.scale = Vector3.ONE * (size * (1.0 - u * 0.55))
		b2.flash.material.opacity = pow(1.0 - u, 2.0) * 0.92
		b2.ring.position = Vector3(0.0, w.get("hazardY"), 0.0)
		b2.ring.scale = Vector3.ONE * (size * (1.0 + u))
		b2.ring.material.opacity = (1.0 - u) * 0.6
	for i in Kit.len_of(fx.get("sparks")):
		var m = fx.get("sparks")[i]
		var a = i * 2.399963
		m.visible = age > 0.0 and age < 2.2 and k < 1.0
		if not m.visible:
			continue
		m.position = Vector3(cos(a) * age * (20.0 + fmod(i, 7.0) * 4.0), maxf(0.6, 37.0 + age * (20.0 + fmod(i, 5.0) * 7.0) - d.get("gravity") * age * age * 0.5), sin(a) * age * (20.0 + fmod(i, 7.0) * 4.0))
		m.rotation = Vector3(age * 7.0, a, age * 11.0)
		m.material.opacity = 1.0 - age / 2.2
	for i in Kit.len_of(fx.get("smoke")):
		var m = fx.get("smoke")[i]
		var local_age = age - i * 0.07
		m.visible = local_age > 0.0 and k < 1.0
		if not m.visible:
			continue
		m.position = Vector3(sin(i * 2.4) * (10.0 + local_age * 2.0), 16.0 + local_age * (4.0 + fmod(i, 3.0)), cos(i * 2.4) * (10.0 + local_age * 2.0))
		m.scale = Vector3.ONE * (3.0 + local_age * 2.3)
		m.material.opacity = minf(0.6, local_age) * tail
	for i in Kit.len_of(fx.get("fires")):
		var m = fx.get("fires")[i]
		var height = (13.0 + sin(t * 17.0 + i) * 4.0) * tail
		m.visible = age > 0.0 and k < 1.0
		m.position = Vector3(cos(i * 2.4) * 18.0 - 8.0, height / 2.0 + 0.2, sin(i * 2.4) * 16.0)
		m.scale = Vector3(3.0, height, 3.0)
		m.material.opacity = 0.8 * tail


static func update_nusantara_warden_death(w, dt):
	var b = tuning()
	var d = b.get("deathFx")
	var fx = w.get("deathFx")
	if not Kit.truthy(Kit.g(fx, "active")):
		return false
	var t = minf(b.get("deathSec"), fx.get("time") + maxf(0.0, dt))
	for i in fx.get("debris").size():
		var r = fx.get("debris")[i]
		var at = b.get("deathSec") * (d.get("ruptureFraction") + i * d.get("partStaggerFraction"))
		if not r.get("released") and t >= at:
			pose_at(w, at)
			release(w, r, i, at)
	pose_at(w, t)
	for i in fx.get("debris").size():
		var r = fx.get("debris")[i]
		if not r.get("released"):
			continue
		var age = maxf(0.0, t - r.get("launchAt"))
		r.landed = age >= r.get("landAge", NAN)
		fragment_at(w, r, i, minf(age, r.get("landAge")))
		floor_safe(fx, r.get("node"), Kit.or_(fx.get("root").scale.y, 1.0))
	paint_fx(w, t)
	for i in fx.get("blasts").size():
		var b2 = fx.get("blasts")[i]
		var at = blast_fraction(d, i) * b.get("deathSec")
		if b2.get("fired") or t < at:
			continue
		b2.fired = true
		if t - at < d.get("blastSec", NAN) and t < b.get("deathSec", NAN):
			Sfx.play_sfx(Sfx.sfx_tank_explode if i == 2.0 else Sfx.sfx_tank_blast, 0.85)
			Rig.add_cam_shake(d.get("impactShake") if i == 4.0 else d.get("blastShake"))
	w.phaseT = t
	fx.time = w.get("phaseT")
	fx.impact = t >= b.get("deathSec") * d.get("impactFraction")
	fx.stage = "settled" if t >= b.get("deathSec", NAN) else "aftermath" if Kit.truthy(fx.get("impact")) else "collapse" if t >= b.get("deathSec") * d.get("collapseFraction") else "rupture" if t >= b.get("deathSec") * d.get("ruptureFraction") else "overload"
	return t >= b.get("deathSec", NAN)


static func nusantara_warden_death_debug(w):
	var fx = Kit.g(w, "deathFx")
	if fx == null:
		return null
	var _fn1 = func(r):
		return {
			released = r.get("released"), landed = r.get("landed"), x = r.get("node").position.x,
			y = r.get("node").position.y, z = r.get("node").position.z,
		}
	return {
		stage = fx.get("stage"), time = fx.get("time"), impact = fx.get("impact"),
		blasts = fx.get("blasts").filter(func(b): return b.get("fired")).size(),
		released = fx.get("debris").filter(func(r): return r.get("released")).size(),
		landed = fx.get("debris").filter(func(r): return r.get("landed")).size(),
		sparks = fx.get("sparks").filter(func(m): return m.visible).size(),
		smoke = fx.get("smoke").filter(func(m): return m.visible).size(),
		fires = fx.get("fires").filter(func(m): return m.visible).size(),
		fragments = fx.get("debris").map(_fn1),
	}
