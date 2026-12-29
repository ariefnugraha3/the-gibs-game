extends RefCounted

# port dari src/scenes/campaign/stages/stage8/barrelDropper.js

const Barrels = preload("res://src/game/rules/entities/barrels.gd")
const Cfg = preload("res://src/game/engine/cfg.gd")
const Fx = preload("res://src/game/engine/fx.gd")
const Geo = preload("res://src/game/engine/geo.gd")
const Gore = preload("res://src/game/rules/entities/gore.gd")
const Grp = preload("res://src/game/engine/grp.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Msh = preload("res://src/game/engine/msh.gd")
const Mth = preload("res://src/game/rules/core/mth.gd")
const Mtl = preload("res://src/game/engine/mtl.gd")
const Palette = preload("res://src/game/engine/palette_.gd")
const Rig = preload("res://src/game/engine/rig.gd")
const Sfx = preload("res://src/game/engine/sfx.gd")
const St = preload("res://src/game/rules/core/st.gd")
const Tex = preload("res://src/game/engine/tex.gd")
const VehicleWreck = preload("res://src/game/rules/entities/vehicle_wreck.gd")

const BARREL_DROPPER_DIMENSIONS := {length = 5.9, width = 2.35, height = 2.6}
const AUTHORED := {length = 6.6, width = 2.72, height = 3.02}
const CARGO_ROWS := 3.0
const BARREL_DROPPER_CARGO_MAX := CARGO_ROWS * 2.0
const ALIGN_TOL := 0.6
const DROP_TIP := 0.8
const DROP_BOUNCE := 0.3
const BOUNCE_AT := 0.78
const BARREL_TRAIL_UNITS := 320.0

static var RATIO = null


static func _boot():
	RATIO = {
		x = float(Kit.len_of(BARREL_DROPPER_DIMENSIONS)) / Kit.len_of(AUTHORED),
		y = float(BARREL_DROPPER_DIMENSIONS.get("height")) / AUTHORED.get("height"),
		z = float(BARREL_DROPPER_DIMENSIONS.get("width")) / AUTHORED.get("width"),
	}


static func mk(parent, geo, mat, x, y, z, rx = 0.0, ry = 0.0, rz = 0.0):
	var m = Msh.new(geo, mat)
	m.position = Vector3(x, y, z)
	m.rotation = Vector3(rx, ry, rz)
	m.cast_shadow = true
	m.receive_shadow = true
	parent.add(m)
	return m


static func cargo_count():
	return Kit.or_(Cfg.data.campaign.stage8.barrelDropper.get("dropCount"), 3.0)


static func build_barrel_dropper_mesh(scale_ = 7.0):
	Tex.ground_off()
	if scale_ == null:
		scale_ = 7.0
	var group = Grp.new()
	group.name = "NUSA-Vulture-B"
	var m = {
		armor = Mtl.lambert({color = Palette.PAL.gunmetal}), dark = Mtl.lambert({color = Palette.PAL.ink}),
		steel = Mtl.lambert({color = Palette.PAL.steel}), rubber = Mtl.lambert({color = Palette.PAL.rubber}),
		hazard = Mtl.lambert({color = Palette.PAL.hazard}),
		stripe = Mtl.lambert({color = Palette.PAL.white}),
		glass = Mtl.lambert({
			color = Palette.PAL.screenBg, transparent = true, opacity = 0.78, emissive = Palette.PAL.techDim,
			emissiveIntensity = 0.08,
		}),
		warn = Mtl.lambert({color = Palette.PAL.amberDim, emissive = Palette.PAL.amber, emissiveIntensity = 0.0}),
		drum = Mtl.lambert({color = Palette.PAL.steel}),
		drumTop = Mtl.lambert({color = Palette.PAL.amberDim}),
	}
	mk(group, Geo.box(6.6, 0.52, 2.3), m.get("dark"), 0.0, 0.7, 0.0)
	mk(group, Geo.box(6.1, 0.66, 2.12), m.get("armor"), -0.1, 1.12, 0.0)
	mk(group, Geo.box(1.7, 0.9, 2.06), m.get("armor"), 2.28, 1.72, 0.0, 0.0, 0.0, -0.14)
	mk(group, Geo.box(0.96, 0.07, 1.72), m.get("glass"), 1.46, 2.22, 0.0, 0.0, 0.0, -0.66)
	mk(group, Geo.box(1.86, 0.86, 2.0), m.get("armor"), 0.92, 1.94, 0.0)
	mk(group, Geo.box(0.3, 0.3, 2.2), m.get("hazard"), 3.16, 1.3, 0.0)
	for s in [-1.0, 1.0]:
		mk(group, Geo.box(0.22, 0.22, 0.22), m.get("stripe"), 3.18, 1.72, s * 0.82)
	var bed_x = -1.55
	mk(group, Geo.box(3.3, 0.16, 2.0), m.get("steel"), bed_x, 1.52, 0.0)
	for s in [-1.0, 1.0]:
		mk(group, Geo.box(3.3, 0.94, 0.12), m.get("armor"), bed_x, 2.0, s * 0.98)
		for k in 4:
			mk(group, Geo.box(0.14, 0.94, 0.2), m.get("steel"), bed_x - 1.35 + k * 0.9, 2.0, s * 1.04)
	mk(group, Geo.box(0.16, 0.9, 2.06), m.get("armor"), bed_x + 1.68, 2.0, 0.0)
	for s in [-1.0, 1.0]:
		mk(group, Geo.box(0.14, 1.1, 0.14), m.get("steel"), bed_x + 1.45, 2.98, s * 0.9)
		mk(group, Geo.box(0.14, 1.1, 0.14), m.get("steel"), bed_x - 1.45, 2.98, s * 0.9)
	mk(group, Geo.box(3.1, 0.14, 0.16), m.get("steel"), bed_x, 3.5, -0.9)
	mk(group, Geo.box(3.1, 0.14, 0.16), m.get("steel"), bed_x, 3.5, 0.9)
	mk(group, Geo.box(0.16, 0.14, 1.94), m.get("steel"), bed_x, 3.5, 0.0)
	var want = clampf(floorf(cargo_count() + 0.5), 1.0, BARREL_DROPPER_CARGO_MAX)
	var cols = 2.0 if want > CARGO_ROWS else 1.0
	var cargo = []
	var k = 0.0
	while k < CARGO_ROWS and cargo.size() < want:
		var c = 0.0
		while c < cols and cargo.size() < want:
			var drum = Grp.new()
			drum.position = Vector3(bed_x + 1.05 - k * 1.02, 1.6, 0.0 if cols == 1.0 else 0.48 if c else -0.48)
			mk(drum, Geo.cylinder(0.42, 0.42, 1.24, 10.0), m.get("drum"), 0.0, 0.62, 0.0)
			mk(drum, Geo.cylinder(0.45, 0.45, 0.1, 10.0), m.get("hazard"), 0.0, 0.86, 0.0)
			mk(drum, Geo.cylinder(0.45, 0.45, 0.1, 10.0), m.get("hazard"), 0.0, 0.38, 0.0)
			mk(drum, Geo.cylinder(0.38, 0.38, 0.07, 10.0), m.get("drumTop"), 0.0, 1.27, 0.0)
			group.add(drum)
			cargo.append(drum)
			c += 1.0
		k += 1.0
	var gate = Grp.new()
	gate.position = Vector3(bed_x - 1.72, 1.52, 0.0)
	mk(gate, Geo.box(0.16, 1.06, 2.06), m.get("armor"), 0.0, 0.53, 0.0)
	for k2 in 3:
		mk(gate, Geo.box(0.2, 0.26, 0.6), m.get("hazard"), 0.02, 0.3 + k2 * 0.32, -0.62 + k2 * 0.62)
	group.add(gate)
	var warn = []
	for s in [-1.0, 1.0]:
		warn.append(mk(group, Geo.box(2.6, 0.2, 0.1), m.get("warn"), bed_x, 2.42, s * 1.06))
	var wheels = []
	var tyre_geo = Geo.cylinder(0.62, 0.62, 0.4, 12.0)
	tyre_geo.rotate_x(PI / 2.0)
	var hub_geo = Geo.cylinder(0.26, 0.26, 0.44, 8.0)
	hub_geo.rotate_x(PI / 2.0)
	for wx in [2.1, -0.3, -2.05]:
		for s in [-1.0, 1.0]:
			wheels.append(mk(group, tyre_geo, m.get("rubber"), wx, 0.62, s * 1.06))
			mk(group, hub_geo, m.get("steel"), wx, 0.62, s * 1.06)
	var sx = RATIO.x * scale_
	var sy = RATIO.y * scale_
	group.scale = Vector3(sx, sy, RATIO.z * scale_)
	Tex.ground_on()
	return {
		group = group, cargo = cargo, gate = gate, warn = warn, wheels = wheels, mats = m,
		dropAnchor = {x = (bed_x - 1.72) * sx, y = 1.52 * sy},
		dimensionsMeters = Kit.merge([BARREL_DROPPER_DIMENSIONS]),
		dimensionsWorld = {
			length = Kit.len_of(BARREL_DROPPER_DIMENSIONS) * scale_,
			width = BARREL_DROPPER_DIMENSIONS.get("width") * scale_,
			height = BARREL_DROPPER_DIMENSIONS.get("height") * scale_,
		},
	}


static func create_barrel_dropper_rig(parent, scale_ = 7.0, trucks = 2.0, barrel_slots = 8.0):
	var host = Kit.or_(parent, Rig.scene)
	var rig = {trucks = [], barrels = [], scale = scale_, host = host}
	for i in Kit.count(trucks):
		var parts = build_barrel_dropper_mesh(scale_)
		parts.group.visible = false
		host.add(parts.get("group"))
		rig.get("trucks").append({
			parts = parts, active = false, hp = 0.0, maxHp = 0.0, phase = "idle", t = 0.0, x = 0.0, z = 0.0,
			lane = 0.0, entryX = 0.0, entryViewEdgeX = 0.0, targetX = 0.0, dropped = 0.0, dropT = 0.0,
			gate = 0.0, hitT = 0.0, wreck = false, wreckT = 0.0, wheelPhase = 0.0, endless = false,
			gateHold = 0.0, gateShut = 0.0,
		})
	for i in Kit.count(barrel_slots):
		var barrel = Barrels.build_barrel_mesh()
		barrel.position.y = -Barrels.BARREL_HEIGHT / 2.0
		var pivot = Grp.new()
		pivot.add(barrel)
		pivot.rotation = Vector3(PI / 2.0, 0.0, 0.0)
		pivot.visible = false
		rig.get("barrels").append({mesh = pivot, entry = null, inScene = false, lane = 0.0, fall = 0.0, fallDur = 0.0, fromY = 0.0})
	return rig


static func drop_fall_sec():
	return Kit.or_(Cfg.data.campaign.stage8.barrelDropper.get("dropFallSec"), 0.34)


static func drop_close_sec():
	return Kit.or_(Cfg.data.campaign.stage8.barrelDropper.get("dropCloseSec"), 0.3)


static func free_truck(rig):
	return Kit.find(rig.get("trucks"), func(t): return not t.get("active"))


static func free_barrel(rig):
	return Kit.find(rig.get("barrels"), func(b): return not Kit.truthy(b.get("entry")))


static func set_gate(t, k):
	t.gate = clampf(k, 0.0, 1.0)
	t.parts.gate.rotation.z = -t.get("gate") * 1.45
	var lit = Palette.EMISSIVE_MAX * 0.8 * t.get("gate")
	for w in t.get("parts").get("warn"):
		w.material.emissiveIntensity = lit


static func gate_telegraph(t, c):
	var tele = Kit.or_(c.get("dropTelegraphSec"), 0.7)
	return 1.0 - maxf(0.0, t.get("dropT")) / tele if t.get("dropT", NAN) < tele else 0.0


static func run_gate(t, dt, telegraph):
	if t.get("gateHold", NAN) > 0.0:
		t.gateHold = maxf(0.0, t.get("gateHold") - dt)
		set_gate(t, 1.0)
		return
	if t.get("gateShut", NAN) > 0.0:
		t.gateShut = maxf(0.0, t.get("gateShut") - dt)
		set_gate(t, t.get("gateShut") / maxf(0.01, drop_close_sec()))
		return
	set_gate(t, telegraph)


static func show_cargo(t):
	var n = t.get("parts").get("cargo").size()
	var left = n - fmod(t.get("dropped"), n) if t.get("endless") else n - t.get("dropped")
	for i in Kit.count(n):
		t.parts.cargo[i].visible = not Kit.truthy(t.get("wreck")) and i < left


static func reset_barrel_droppers(rig):
	if not rig:
		return
	for t in rig.get("trucks"):
		t.active = false
		t.phase = "idle"
		t.t = 0.0
		t.hp = 0.0
		t.dropped = 0.0
		t.dropT = 0.0
		t.hitT = 0.0
		t.wreck = false
		t.wreckT = 0.0
		t.gateHold = 0.0
		t.gateShut = 0.0
		t.endless = false
		VehicleWreck.restore_vehicle(t.get("parts"))
		t.parts.group.visible = false
		for m in t.get("parts").get("cargo"):
			m.visible = true
		t.wheelPhase = 0.0
		for w in t.get("parts").get("wheels"):
			w.rotation.z = 0.0
		t.parts.group.rotation = Vector3(0.0, 0.0, 0.0)
		set_gate(t, 0.0)
	for b in rig.get("barrels"):
		release_barrel(rig, b)


static func release_barrel(rig, slot):
	if Kit.truthy(slot.get("entry")):
		var i = Kit.index_of(Barrels.barrels, slot.get("entry"))
		if i >= 0.0:
			Barrels.barrels.remove_at(i)
	slot.entry = null
	slot.fall = 0.0
	slot.fallDur = 0.0
	if Kit.truthy(slot.get("mesh").get("parent")):
		slot.get("mesh").get("parent").remove(slot.get("mesh"))
	slot.inScene = false
	slot.mesh.visible = false


static func barrel_slots_needed(max_trucks):
	var c = Cfg.data.campaign.stage8.barrelDropper
	var s = Cfg.data.campaign.stage8
	var life_sec = (Kit.or_(c.get("leadOffset"), 150.0) + BARREL_TRAIL_UNITS) / maxf(1.0, s.get("roadSpeed"))
	var per_truck = ceilf(life_sec / maxf(0.05, c.get("dropGapSec"))) + 1.0
	return maxf(8.0, maxf(1.0, max_trucks) * per_truck)


static func active_barrel_droppers(rig):
	return rig.get("trucks").filter(func(t): return (not Kit.truthy(t.get("wreck")) if t.get("active") else null)).size() if rig else 0.0


static func active_dropped_barrels(rig):
	return rig.get("barrels").filter(func(b): return b.get("entry")).size() if rig else 0.0


static func spawn_barrel_dropper(rig, ctx, opts = {}):
	if opts == null:
		opts = {}
	var c = Cfg.data.campaign.stage8.barrelDropper
	var cap = opts.get("maxActive") if opts.get("maxActive") != null else Kit.or_(c.get("maxActive"), 1.0)
	if not rig or active_barrel_droppers(rig) >= cap:
		return null
	var t = free_truck(rig)
	if not t:
		return null
	t.endless = not (not opts.get("endless"))
	t.active = true
	t.wreck = false
	t.wreckT = 0.0
	t.phase = "approach"
	t.t = 0.0
	t.maxHp = c.get("hp")
	t.hp = t.get("maxHp")
	t.dropped = 0.0
	t.dropT = c.get("armSec")
	t.hitT = 0.0
	t.lane = ctx.get("laneIndex")
	t.entryViewEdgeX = ctx.get("viewFocusX") + ctx.get("viewMaxX")
	t.entryX = maxf(ctx.get("roadMaxX"), t.get("entryViewEdgeX") + Kit.or_(ctx.get("offscreenMargin"), 0.0))
	t.targetX = ctx.get("playerX") + c.get("leadOffset")
	t.x = t.get("entryX")
	t.z = ctx.laneZ.call(ctx.get("laneIndex"))
	t.parts.group.position = Vector3(t.x, 0.0, t.z)
	t.parts.group.rotation = Vector3(0.0, 0.0, 0.0)
	t.parts.group.visible = true
	set_gate(t, 0.0)
	show_cargo(t)
	return t


static func drop_barrel(rig, t, ctx):
	var c = Cfg.data.campaign.stage8.barrelDropper
	var slot = free_barrel(rig)
	if not slot:
		return false
	var bed_x = t.x + t.get("parts").get("dropAnchor").x
	var bed_y = maxf(Barrels.BARREL_RADIUS, t.get("parts").get("dropAnchor").y)
	var lane = t.get("lane")
	var z = ctx.laneZ.call(lane)
	slot.lane = lane
	slot.fallDur = maxf(0.01, drop_fall_sec())
	slot.fall = slot.get("fallDur")
	slot.fromY = bed_y
	slot.mesh.position = Vector3(bed_x, bed_y, z)
	slot.mesh.rotation = Vector3(PI / 2.0 - DROP_TIP, 0.0, 0.0)
	slot.mesh.visible = true
	if not slot.get("inScene"):
		rig.get("host").add(slot.get("mesh"))
		slot.inScene = true
	slot.entry = {mesh = slot.get("mesh"), x = bed_x, z = z, y = bed_y, groundY = 0.0, hp = c.get("barrelHp")}
	Barrels.barrels.append(slot.get("entry"))
	Fx.spawn_ground_puff(bed_x, z, 0x8a7a5a, 5.0, 1.2)
	t.dropped += 1.0
	show_cargo(t)
	return true


static func update_barrel_droppers(rig, ctx):
	if not rig:
		return
	var c = Cfg.data.campaign.stage8.barrelDropper
	var dt = ctx.get("dt")
	var ground = ctx.get("roadSpeed") * dt
	for slot in rig.get("barrels"):
		var e = slot.get("entry")
		if not e:
			continue
		if Kit.index_of(Barrels.barrels, e) < 0.0:
			release_barrel(rig, slot)
			continue
		var prev_x = e.x
		if slot.get("fall", NAN) > 0.0:
			slot.fall = maxf(0.0, slot.get("fall") - dt)
			var u = 1.0 - float(slot.get("fall")) / slot.get("fallDur")
			e.x -= ground * (0.3 + 0.7 * u)
			if u < BOUNCE_AT:
				var k = u / BOUNCE_AT
				e.mesh.position.y = slot.get("fromY") + (Barrels.BARREL_RADIUS - slot.get("fromY")) * k * k
				e.mesh.rotation.x = PI / 2.0 - DROP_TIP * (1.0 - k)
			else:
				var b = (u - BOUNCE_AT) / (1.0 - BOUNCE_AT)
				e.mesh.position.y = Barrels.BARREL_RADIUS + Barrels.BARREL_RADIUS * DROP_BOUNCE * 4.0 * b * (1.0 - b)
				e.mesh.rotation.x = PI / 2.0
			if slot.get("fall", NAN) <= 0.0:
				e.mesh.position.y = Barrels.BARREL_RADIUS
				e.mesh.rotation.x = PI / 2.0
			e.y = e.get("mesh").position.y
		else:
			e.x -= ground
		e.mesh.position.x = e.x
		e.mesh.rotation.y += (prev_x - e.x) / maxf(1.0, Barrels.BARREL_RADIUS)
		var hit_z = Cfg.data.campaign.stage8.laneWidth * 0.5 + Barrels.BARREL_RADIUS
		if ctx.get("canHit") and prev_x >= ctx.get("playerX", NAN) and e.x < ctx.get("playerX", NAN) and absf(e.z - ctx.get("playerZ")) < hit_z:
			Barrels.detonate_barrel(e)
			release_barrel(rig, slot)
			continue
		if e.x < ctx.get("playerX") - BARREL_TRAIL_UNITS:
			release_barrel(rig, slot)
	for t in rig.get("trucks"):
		if not t.get("active"):
			continue
		if t.get("hitT", NAN) > 0.0:
			t.hitT = maxf(0.0, t.get("hitT") - dt * 3.0)
		if Kit.truthy(t.get("wreck")):
			t.x -= ctx.get("roadSpeed") * dt * maxf(1.0, 1.35 - t.get("wreckT") * 0.7)
			t.wreckT += dt
			t.parts.group.position.x = t.x
			t.parts.group.rotation.z = minf(0.34, t.get("parts").get("group").rotation.z + dt * 0.5)
			if t.get("wreckT", NAN) >= Kit.or_(c.get("wreckSec"), 3.5) or t.x < ctx.get("playerX") - 320.0:
				t.active = false
				t.parts.group.visible = false
				VehicleWreck.restore_vehicle(t.get("parts"))
				t.parts.group.rotation = Vector3(0.0, 0.0, 0.0)
			continue
		t.t += dt
		if t.get("phase") == "approach":
			t.x += (t.get("targetX") - t.x) * minf(1.0, dt * Kit.or_(c.get("approachRate"), 1.1))
			t.dropT -= dt if ctx.get("dropping") else 0.0
			run_gate(t, dt, gate_telegraph(t, c))
			var parked = Kit.len_of(t.get("parts").get("dimensionsWorld")) * 0.4
			if absf(t.x - t.get("targetX")) < parked:
				t.phase = "drop"
		elif t.get("phase") == "drop":
			t.x += (t.get("targetX") - t.x) * minf(1.0, dt * Kit.or_(c.get("approachRate"), 1.1))
			t.dropT -= dt if ctx.get("dropping") else 0.0
			run_gate(t, dt, gate_telegraph(t, c))
			var aligned = absf(t.z - ctx.laneZ.call(t.get("lane"))) < Cfg.data.campaign.stage8.laneWidth * ALIGN_TOL
			if t.get("dropT", NAN) <= 0.0 and aligned and t.get("gateHold", NAN) <= 0.0 and t.get("gateShut", NAN) <= 0.0:
				drop_barrel(rig, t, ctx)
				t.dropT = c.get("dropGapSec")
				t.gateHold = drop_fall_sec()
				t.gateShut = drop_close_sec()
				set_gate(t, 1.0)
				if not t.get("endless") and t.get("dropped", NAN) >= Kit.or_(c.get("dropCount"), 3.0):
					t.phase = "depart"
		elif t.get("phase") == "depart":
			run_gate(t, dt, 0.0)
			t.x += Kit.or_(c.get("departSpeed"), 130.0) * dt
			if t.x > ctx.get("viewFocusX") + ctx.get("viewMaxX") + 120.0:
				t.active = false
				t.parts.group.visible = false
		if t.get("phase") != "depart":
			t.lane = ctx.get("laneIndex")
		t.z += (ctx.laneZ.call(t.get("lane")) - t.z) * minf(1.0, dt * 3.2)
		t.parts.group.position = Vector3(t.x, 0.0, t.z)
		t.wheelPhase += dt * ctx.get("roadSpeed") * 0.13
		for w in t.get("parts").get("wheels"):
			w.rotation.z = -t.get("wheelPhase")


static func barrel_dropper_bullet_hits(rig, on_kill):
	if not rig:
		return
	var c = Cfg.data.campaign.stage8.barrelDropper
	var live = rig.get("trucks").filter(func(t): return (not Kit.truthy(t.get("wreck")) if t.get("active") else null))
	if not live.size():
		return
	var r2 = pow(Kit.or_(c.get("hitRadius"), 16.0), 2.0)
	for bi in range(St.bullets.size() - 1, -1, -1):
		var b = St.bullets[bi]
		var bx = b.get("mesh").position.x
		var bz = b.get("mesh").position.z
		for t in live:
			if Kit.truthy(t.get("wreck")):
				continue
			if Mth.seg_point_dist2(b.get("px"), 0.0, b.get("pz"), bx, 0.0, bz, t.x, 0.0, t.z) >= r2:
				continue
			var dmg = b.get("damage") if b.get("damage") != null else Cfg.data.weapons.bulletDamage
			St.stats.hits += 1.0
			damage_barrel_dropper(rig, t, dmg, on_kill)
			if b.get("explosive"):
				Fx.explode_at(Vector3(bx, b.get("mesh").position.y, bz), b.get("explodeR"), 1.0, b.get("boomSfx"))
			Rig.scene.remove(b.get("mesh"))
			St.bullets.remove_at(bi)
			break


static func damage_barrel_dropper(rig, t, dmg, on_kill):
	if not t or not t.get("active") or Kit.truthy(t.get("wreck")):
		return false
	t.hp -= maxf(1.0, dmg)
	t.hitT = 1.0
	if t.get("hp", NAN) <= 0.0:
		kill_barrel_dropper(rig, t, on_kill)
	return true


static func kill_barrel_dropper(rig, t, on_kill):
	t.hp = 0.0
	t.wreck = true
	t.wreckT = 0.0
	t.phase = "wreck"
	set_gate(t, 0.0)
	show_cargo(t)
	Fx.explode_at(Vector3(t.x, 8.0, t.z), 0.1, 0.0, Sfx.sfx_tank_explode)
	Gore.spawn_gibs(t.x, 8.0, t.z, 14.0, -1.0, 0.0, 2.0, Palette.PAL.gunmetal, 0.4, 0x141210)
	Gore.spawn_gibs(t.x, 5.0, t.z, 8.0, 1.0, 0.4, 1.5, Palette.PAL.steel, 0.4, 0x141210)
	VehicleWreck.shatter_vehicle(t.get("parts"), {
		materials = t.get("parts").get("mats"),
		loose = [t.get("parts").get("gate")] + t.get("parts").get("cargo") + t.get("parts").get("wheels"),
		tilt = {x = t.get("parts").get("group").rotation.x, z = t.get("parts").get("group").rotation.z},
		sink = 0.0,
	})
	if on_kill:
		on_kill.call(t)


static func clear_barrel_droppers(rig):
	if not rig:
		return
	for t in rig.get("trucks"):
		t.active = false
		t.wreck = false
		t.endless = false
		t.parts.group.visible = false
		VehicleWreck.restore_vehicle(t.get("parts"))
		t.parts.group.rotation = Vector3(0.0, 0.0, 0.0)
		t.dropped = 0.0
		show_cargo(t)
		set_gate(t, 0.0)
	for b in rig.get("barrels"):
		release_barrel(rig, b)


static func barrel_dropper_debug(rig):
	if not rig:
		return null
	var c = Cfg.data.campaign.stage8.barrelDropper
	var _fn1 = func(t):
		return {
			active = t.get("active"), phase = t.get("phase"), hp = t.get("hp"), maxHp = t.get("maxHp"), x = t.x,
			z = t.z, lane = t.get("lane"), entryX = t.get("entryX"), entryViewEdgeX = t.get("entryViewEdgeX"),
			targetX = t.get("targetX"), dropped = t.get("dropped"), dropT = t.get("dropT"), gate = t.get("gate"),
			wreck = t.get("wreck"), gateHold = t.get("gateHold"), gateShut = t.get("gateShut"),
			endless = not (not t.get("endless")), shattered = not (not t.get("parts").get("shattered")),
			shards = VehicleWreck.vehicle_wreck_debug(t.get("parts")).get("shards"),
			poseSum = VehicleWreck.vehicle_wreck_debug(t.get("parts")).get("poseSum"),
			partCount = VehicleWreck.vehicle_wreck_debug(t.get("parts")).get("parts"),
			bodyHex = Kit.get_hex(t.get("parts").get("mats").get("armor").get("color")),
			cargoVisible = t.get("parts").get("cargo").filter(func(m): return m.visible).size(),
			cargoSlots = t.get("parts").get("cargo").size(), yaw = t.get("parts").get("group").rotation.y,
			wheelPhase = t.get("wheelPhase"),
			wheelSpin = {
				x = t.get("parts").get("wheels")[0].rotation.x, y = t.get("parts").get("wheels")[0].rotation.y,
				z = t.get("parts").get("wheels")[0].rotation.z,
			} if t.get("parts").get("wheels").size() else null,
			dimensionsMeters = Kit.merge([t.get("parts").get("dimensionsMeters")]),
		}
	var _fn2 = func(b):
		return {
			x = b.get("entry").x, z = b.get("entry").z, hp = b.get("entry").get("hp"), lane = b.get("lane"),
			y = b.get("mesh").position.y, airborne = b.get("fall", NAN) > 0.0, fall = b.get("fall"),
			spin = {x = b.get("mesh").rotation.x, y = b.get("mesh").rotation.y, z = b.get("mesh").rotation.z},
		}
	return {
		pools = {trucks = Kit.len_of(rig.get("trucks")), barrels = rig.get("barrels").size()},
		active = active_barrel_droppers(rig), barrelsOut = active_dropped_barrels(rig), hp = c.get("hp"),
		barrelHp = c.get("barrelHp"), everyPickups = c.get("everyPickups"), dropCount = c.get("dropCount"),
		dropGapSec = c.get("dropGapSec"), cargoMax = BARREL_DROPPER_CARGO_MAX,
		trucks = rig.get("trucks").map(_fn1),
		dropAnchor = Kit.merge([rig.get("trucks")[0].get("parts").get("dropAnchor")]) if Kit.at(rig.get("trucks"), 0.0) else null,
		dropped = rig.get("barrels").filter(func(b): return b.get("entry")).map(_fn2),
	}
