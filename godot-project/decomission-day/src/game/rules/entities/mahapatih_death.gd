extends RefCounted

# port dari src/entities/mahapatihDeath.js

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
	return Cfg.data.campaign.bosses.mahapatih


static func sat(x):
	return maxf(0.0, minf(1.0, x))


static func ease_(x):
	var k = sat(x)
	return k * k * (3.0 - 2.0 * k)


static func fx_mesh(root, geometry, color, opacity = 0.0):
	var material = Mtl.basic({
		color = color, transparent = true, opacity = opacity, depthWrite = false, toneMapped = false,
		side = Mtl.DOUBLE_SIDE,
	})
	var mesh = Msh.new(geometry, material)
	mesh.visible = false
	mesh.cast_shadow = false
	mesh.receive_shadow = false
	root.add(mesh)
	return mesh


static func record(node = null):
	return {
		node = node, parent = node.get("parent"), position = node.position, rotation = node.rotation,
		scale = node.scale, visible = node.visible, startPos = Vector3(), startRot = Vector3(),
		launch = Vector3(), launchRot = Vector3(), released = false, landed = false, launchAt = 0.0,
	}


static func build_mahapatih_death(parts, parent):
	var d = tuning().get("deathFx")
	var root = Grp.new()
	root.name = "Mahapatih-Destruction"
	parent.add(root)
	root.visible = false
	var nodes = [parts.get("combat"), parts.get("torso"), parts.get("head"), parts.get("shoulderCannon")] + parts.get("arms").map(func(a): return a.get("shoulder")) + [parts.get("shutterL"), parts.get("shutterR")] + parts.get("legsCombat")
	var poses = nodes.map(record)
	var debris = Kit.slice(poses, 2.0)
	var _fn1 = func(at, i):
		return {
			at = at, fired = false,
			flash = fx_mesh(root, Geo.icosahedron(1.0, 1.0), Palette.PAL.white if i == 2.0 else Palette.PAL.amber),
			ring = fx_mesh(root, Geo.ring(0.8, 1.0, 32.0), Palette.PAL.amber),
		}
	var blasts = Kit.map_i(d.get("blastFractions"), _fn1)
	for blast in blasts:
		blast.ring.rotation.x = -PI / 2.0
	var sparks = Kit.gen(d.get("sparkCount"), func(): return fx_mesh(root, Geo.box(0.7, 0.7, 3.0), Palette.PAL.amber))
	var smoke = Kit.gen(d.get("smokeCount"), func(): return fx_mesh(root, Geo.icosahedron(1.0, 1.0), Palette.PAL.ink))
	var fires = Kit.gen(d.get("fireCount"), func(): return fx_mesh(root, Geo.cone(1.0, 1.0, 7.0), Palette.PAL.amber))
	var core_glow = fx_mesh(parts.get("torso"), Geo.icosahedron(1.0, 1.0), Palette.PAL.amber)
	core_glow.position = parts.get("core").position
	var materials = parts.get("materials").values().map(func(mat): return {mat = mat, color = Kit.get_hex(mat.get("color")), emissive = mat.get("emissiveIntensity")})
	return {
		root = root, poses = poses, debris = debris, blasts = blasts, sparks = sparks, smoke = smoke,
		fires = fires, coreGlow = core_glow, materials = materials, bounds = Box3.new(), time = 0.0,
		impact = false, stage = "idle", base = Vector3(), yaw = 0.0, wreckX = -1.0, wreckZ = 0.2,
	}


static func reset_mahapatih_death(fx):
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
	for m in fx.get("materials"):
		m.mat.color = Kit.hex(m.get("color"))
		if Kit.g(m, "emissive") != null:
			m.mat.emissiveIntensity = m.get("emissive")
	for b in fx.get("blasts"):
		b.fired = false
		b.ring.visible = false
		b.flash.visible = b.get("ring").visible
	for list in [fx.get("sparks"), fx.get("smoke"), fx.get("fires")]:
		for m in list:
			m.visible = false
	fx.root.visible = false
	fx.coreGlow.visible = fx.get("root").visible
	fx.time = 0.0
	fx.impact = false
	fx.stage = "idle"


static func warm_mahapatih_death(fx, visible):
	fx.root.visible = Kit.truthy(visible)
	for b in fx.get("blasts"):
		b.ring.visible = Kit.truthy(visible)
		b.flash.visible = b.get("ring").visible
	for list in [fx.get("sparks"), fx.get("smoke"), fx.get("fires")]:
		for m in list:
			m.visible = Kit.truthy(visible)
	fx.coreGlow.visible = Kit.truthy(visible)


static func begin_mahapatih_death(b, ctx):
	var fx = b.get("deathFx")
	var p = b.get("parts")
	fx.base = p.get("group").position
	fx.yaw = p.get("group").rotation.y
	fx.wreckX = Kit.nn(Kit.g(ctx.get("wreckDir"), "x"), -1.0)
	fx.wreckZ = Kit.nn(Kit.g(ctx.get("wreckDir"), "z"), 0.2)
	fx.root.position = p.get("group").position
	fx.root.rotation = Vector3(0.0, fx.get("yaw"), 0.0)
	fx.root.scale = p.get("group").scale
	fx.root.visible = true
	for r in fx.get("poses"):
		r.startPos = r.get("node").position
		r.startRot = r.get("node").rotation
	fx.stage = "overload"
	fx.time = 0.0
	update_mahapatih_death(b, 0.0)


static func pose_at(b, t):
	var b2 = tuning()
	var d = b2.get("deathFx")
	var fx = b.get("deathFx")
	var p = b.get("parts")
	var k = sat(float(t) / b2.get("deathSec"))
	var stagger = ease_(float(k) / d.get("ruptureFraction"))
	var fall = ease_(float(k - d.get("fallFraction")) / (d.get("impactFraction") - d.get("fallFraction")))
	var settle = ease_((k - d.get("impactFraction")) / (1.0 - d.get("impactFraction")))
	var shudder = sin(t * 37.0) * sin(t * 17.0) * (1.0 - fall) * stagger
	var slide = d.get("slide") * (fall * 0.75 + settle * 0.25)
	p.group.position.x = fx.get("base").x + fx.get("wreckX") * slide
	p.group.position.z = fx.get("base").z + fx.get("wreckZ") * slide
	for i in fx.get("poses").size():
		var r = fx.get("poses")[i]
		if r.get("released"):
			continue
		r.node.position = r.get("startPos")
		r.node.rotation = r.get("startRot")
		if i == 0.0:
			r.node.position.x += shudder * 1.5
			r.node.rotation.y += shudder * 0.035
		elif i == 1.0:
			r.node.rotation.x += -stagger * 0.2 + fall * 0.52
			r.node.rotation.z += shudder * 0.085 - fall * 1.48
			r.node.rotation.y += sin(t * 7.0) * stagger * (1.0 - fall) * 0.16
		else:
			var sign_ = -1.0 if fmod(i, 2.0) else 1.0
			r.node.rotation.x += stagger * (0.7 * sign_ if i >= 8.0 else -1.6 if i == 4.0 or i == 5.0 else -0.65)
			r.node.rotation.z += stagger * sign_ * 0.3 + shudder * sign_ * 0.12
	fx.coreGlow.visible = k < d.get("ruptureFraction", NAN)
	p.core.visible = fx.get("coreGlow").visible
	p.core.scale = Vector3.ONE * (1.0 + stagger * 0.6 if p.get("core").visible else 0.0)
	fx.coreGlow.scale = Vector3.ONE * (4.5 + stagger * 5.0 + sin(t * 26.0) * stagger if fx.get("coreGlow").visible else 0.0)
	fx.coreGlow.material.opacity = 0.2 + stagger * 0.55
	if fall > 0.0:
		var r = fx.get("poses")[0]
		var sc = Kit.or_(p.get("group").scale.y, 1.0)
		p.combat.position.y = 0.0
		p.get("group").update_matrix_world(true)
		fx.get("bounds").set_from_object(p.get("combat"))
		var ground = (0.12 - fx.get("bounds").get("min").y) / sc
		p.combat.position.y = maxf(ground, r.get("startPos").y * (1.0 - fall) + ground * fall + sin(settle * PI * 3.0) * (1.0 - settle) * 1.2)
	p.materials.core.color = Kit.hex(Palette.PAL.white if k < d.get("ruptureFraction", NAN) else Palette.PAL.ink)
	var char_ = ease_((k - d.get("ruptureFraction")) / (1.0 - d.get("ruptureFraction")))
	for m in fx.get("materials"):
		if Kit.same(m.get("mat"), p.get("materials").get("core")):
			continue
		var r = Kit.band(Kit.shr(m.get("color"), 16.0), 255.0)
		var g = Kit.band(Kit.shr(m.get("color"), 8.0), 255.0)
		var bl = Kit.band(m.get("color"), 255.0)
		var f = 1.0 - char_ * 0.78
		m.mat.color = Color(r * f / 255.0, g * f / 255.0, bl * f / 255.0)
		if Kit.g(m, "emissive") != null:
			m.mat.emissiveIntensity = minf(Palette.EMISSIVE_MAX, m.get("emissive")) * (1.0 - char_)


static func release_part(b, r, at):
	var fx = b.get("deathFx")
	fx.get("root").attach(r.get("node"))
	r.launch = r.get("node").position
	r.launchRot = r.get("node").rotation
	r.launchAt = at
	r.released = true


static func debris_at(b, t):
	var d = tuning().get("deathFx")
	var fx = b.get("deathFx")
	for i in fx.get("debris").size():
		var r = fx.get("debris")[i]
		if not r.get("released"):
			continue
		var age = maxf(0.0, t - r.get("launchAt"))
		var a = i * 2.39996
		var travel = (1.0 - exp(-d.get("drag") * age)) / d.get("drag")
		var tumble = travel * (-1.0 if fmod(i, 2.0) else 1.0)
		r.node.rotation = Vector3(r.get("launchRot").x + tumble * (3.0 + i * 0.3), r.get("launchRot").y + tumble * 2.8, r.get("launchRot").z + tumble * 4.2)
		r.node.position = Vector3(r.get("launch").x + cos(a) * d.get("debrisSpeed") * travel, 0.0, r.get("launch").z + sin(a) * d.get("debrisSpeed") * travel)
		fx.get("bounds").set_from_object(r.get("node"))
		var floor_ = (0.12 - fx.get("bounds").get("min").y) / Kit.or_(fx.get("root").scale.y, 1.0)
		var ballistic = r.get("launch").y + d.get("debrisLift") * age - 0.5 * d.get("gravity") * age * age
		r.landed = ballistic <= floor_
		r.node.position.y = maxf(floor_, ballistic)


static func paint_fx(b, t):
	var b2 = tuning()
	var d = b2.get("deathFx")
	var fx = b.get("deathFx")
	var k = sat(float(t) / b2.get("deathSec"))
	var aftermath = sat((k - d.get("impactFraction")) / (1.0 - d.get("impactFraction")))
	var dx = b.get("parts").get("group").position.x - fx.get("base").x
	var dz = b.get("parts").get("group").position.z - fx.get("base").z
	var impact_x = (dx * cos(fx.get("yaw")) - dz * sin(fx.get("yaw"))) / fx.get("root").scale.x
	var impact_z = (dx * sin(fx.get("yaw")) + dz * cos(fx.get("yaw"))) / fx.get("root").scale.z
	for i in fx.get("blasts").size():
		var blast = fx.get("blasts")[i]
		var age = t - blast.get("at") * b2.get("deathSec")
		var live = age >= 0.0 and age < d.get("blastSec", NAN)
		blast.ring.visible = Kit.truthy(live)
		blast.flash.visible = blast.get("ring").visible
		if not live:
			continue
		var u = sat(float(age) / d.get("blastSec"))
		var last = i == fx.get("blasts").size() - 1.0
		var size = (45.0 if last else 30.0 if i == 2.0 else 18.0) * (0.25 + u)
		blast.flash.position = Vector3(impact_x if last else sin(i * 3.0) * 9.0, 5.0 if last else 25.0, impact_z if last else cos(i * 3.0) * 7.0)
		blast.flash.scale = Vector3.ONE * (size * (1.0 - u * 0.6))
		blast.flash.material.opacity = pow(1.0 - u, 2.0) * 0.9
		blast.ring.position = Vector3(impact_x if last else 0.0, 0.4, impact_z if last else 0.0)
		blast.ring.scale = Vector3.ONE * (size * (1.0 + u))
		blast.ring.material.opacity = (1.0 - u) * 0.7
	var age = maxf(0.0, t - d.get("ruptureFraction") * b2.get("deathSec"))
	for i in Kit.len_of(fx.get("sparks")):
		var m = fx.get("sparks")[i]
		var a = i * 2.39996
		m.visible = age > 0.0 and age < 2.2
		m.position = Vector3(cos(a) * age * (18.0 + fmod(i, 7.0) * 4.0), maxf(0.5, 28.0 + age * (20.0 + fmod(i, 5.0) * 7.0) - d.get("gravity") * age * age * 0.5), sin(a) * age * (18.0 + fmod(i, 7.0) * 4.0))
		m.rotation = Vector3(age * 7.0, a, age * 11.0)
		m.material.opacity = maxf(0.0, 1.0 - age / 2.2)
	for i in Kit.len_of(fx.get("smoke")):
		var m = fx.get("smoke")[i]
		var local_age = maxf(0.0, age - i * 0.055)
		m.visible = local_age > 0.0 and k < 1.0
		m.position = Vector3(sin(i * 2.4) * (8.0 + local_age * 2.0), 12.0 + local_age * (5.0 + fmod(i, 3.0)), cos(i * 2.4) * (8.0 + local_age * 2.0))
		m.scale = Vector3.ONE * (3.0 + local_age * 2.1)
		m.material.opacity = minf(0.62, local_age) * (1.0 - aftermath)
	for i in Kit.len_of(fx.get("fires")):
		var m = fx.get("fires")[i]
		var a = i * 2.4
		m.visible = age > 0.0 and k < 1.0
		var height = (14.0 + sin(t * 17.0 + i) * 4.0) * (1.0 - aftermath * 0.65)
		m.position = Vector3(impact_x + cos(a) * 12.0, height / 2.0 + 0.2, impact_z + sin(a) * 9.0)
		m.scale = Vector3(3.5, height, 3.5)
		m.material.opacity = 0.78 * (1.0 - aftermath)


static func update_mahapatih_death(b, dt):
	var b2 = tuning()
	var d = b2.get("deathFx")
	var fx = b.get("deathFx")
	var t = minf(b2.get("deathSec"), fx.get("time") + dt)
	for i in fx.get("debris").size():
		var r = fx.get("debris")[i]
		var at = b2.get("deathSec") * (d.get("ruptureFraction") + i * d.get("partStaggerFraction"))
		if not r.get("released") and t >= at:
			pose_at(b, at)
			release_part(b, r, at)
	pose_at(b, t)
	debris_at(b, t)
	paint_fx(b, t)
	for i in fx.get("blasts").size():
		var blast = fx.get("blasts")[i]
		if not blast.get("fired") and t >= blast.get("at") * b2.get("deathSec"):
			blast.fired = true
			if t - blast.get("at") * b2.get("deathSec") < d.get("blastSec", NAN):
				Sfx.play_sfx(Sfx.sfx_tank_explode if i == 2.0 else Sfx.sfx_tank_blast, 0.85)
				Rig.add_cam_shake(d.get("impactShake") if i == fx.get("blasts").size() - 1.0 else d.get("blastShake"))
	b.deathT = t
	fx.time = b.get("deathT")
	fx.impact = t >= b2.get("deathSec") * d.get("impactFraction")
	fx.stage = "settled" if t >= b2.get("deathSec", NAN) else "aftermath" if Kit.truthy(fx.get("impact")) else "collapse" if t >= b2.get("deathSec") * d.get("fallFraction") else "rupture" if t >= b2.get("deathSec") * d.get("ruptureFraction") else "overload"
	return t >= b2.get("deathSec", NAN)


static func mahapatih_death_debug(fx):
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
