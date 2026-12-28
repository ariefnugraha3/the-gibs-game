extends RefCounted

# port dari src/scenes/campaign/stages/stage11/forestCheckpoints.js

const CampCommon = preload("res://src/game/rules/scenes/campaign/utility/camp_common.gd")
const Cfg = preload("res://src/game/engine/cfg.gd")
const Coll = preload("res://src/game/engine/coll.gd")
const Dom = preload("res://src/game/engine/dom.gd")
const Fx = preload("res://src/game/engine/fx.gd")
const Geo = preload("res://src/game/engine/geo.gd")
const Grp = preload("res://src/game/engine/grp.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Mth = preload("res://src/game/rules/core/mth.gd")
const Palette = preload("res://src/game/engine/palette_.gd")
const Rig = preload("res://src/game/engine/rig.gd")
const Robots = preload("res://src/game/rules/entities/robots.gd")
const Sfx = preload("res://src/game/engine/sfx.gd")
const SpawnRig = preload("res://src/game/rules/entities/spawn_rig.gd")
const St = preload("res://src/game/rules/core/st.gd")
const Stage11WeaponVehicles = preload("res://src/game/rules/scenes/campaign/stages/stage11/stage11_weapon_vehicles.gd")

const MACHINE_W := 24.0
const MACHINE_H := 16.0
const MACHINE_D := 24.0
const MACHINE_HALF := MACHINE_W * 0.5
const BIRTH_REACH := 34.0
const GATE_RAIL_THICK := 5.0
const GATE_BLOCK_HALF := 5.5
const GATE_LAMP_LOCKED := Palette.PAL.hazard
const GATE_LAMP_OPEN := 0x2eff6a
const PREFIX := "forest-checkpoint"

static var BIRTH_SLOT_LATERAL = null
static var built = null
static var root = null
static var world = null
static var points = null
static var gate_boxes = null
static var births = null
static var cleared_count = null
static var spawned_total = null
static var produced_total = null
static var last_armed = null
static var view_test = null


static func _boot():
	BIRTH_SLOT_LATERAL = [-11.0, 11.0, -22.0, 22.0]
	built = false
	root = null
	world = null
	points = []
	gate_boxes = []
	births = []
	cleared_count = 0.0
	spawned_total = 0.0
	produced_total = 0.0
	last_armed = null
	view_test = null


static func cfg():
	return Cfg.data.campaign.stage11.forestCheckpoints


static func mats():
	return world.get("mats")


static func smooth(t):
	t = maxf(0.0, minf(1.0, t))
	return t * t * (3.0 - 2.0 * t)


static func hash_(i, salt = 0.0):
	var n = Kit.imul(Kit.bxor(i + 23.0, Kit.imul(salt + 41.0, 0x9e3779b1)), 0x85ebca6b)
	n = Kit.bxor(n, Kit.ushr(n, 16.0))
	n = Kit.imul(n, 0xc2b2ae35)
	n = Kit.bxor(n, Kit.ushr(n, 13.0))
	return Kit.u32(n) / 4294967296.0


static func stage11_forest_checkpoint_plan(route_meters):
	var c = cfg()
	var vehicle_meters = Kit.set_of(Cfg.data.campaign.stage11.forestVehicles.checkpoints.map(func(c2): return c2.get("meter")))
	var meters = Kit.sort(Kit.list(Kit.set_of(Kit.or_(c.get("meters"), []).filter(func(m): return (m < route_meters if Kit.finite(m) and m > 0.0 else false)))).duplicate(), func(a, b): return a - b)
	var plan = []
	for meter in meters:
		var shared = vehicle_meters.has(Kit.nk(meter))
		var shape = c.get("vehicleCheckpoint") if shared else c.get("standard")
		plan.append({
			meter = meter, kind = "vehicleCheckpoint" if shared else "standard",
			machines = maxf(1.0, Kit.i32(shape.get("machines"))),
			robots = {
				C = Kit.i32(shape.get("robots").get("C")), B = Kit.i32(shape.get("robots").get("B")),
				A = Kit.i32(shape.get("robots").get("A")),
			},
			gateMeter = minf(route_meters, meter + c.get("gateAheadMeters")),
		})
	return plan


static func place_machine(meter, lateral, index):
	var out = Kit.or_(signf(lateral), 1.0)
	for along in [0.0, 2.0, -2.0, 4.0, -4.0, 6.0, -6.0]:
		for spread in [0.0, 8.0, 16.0, 24.0]:
			var lat = lateral + out * spread
			var p = world.pointAtMeter.call(meter + along, lat)
			if world.hitsBlocker.call(p.x, p.z, MACHINE_HALF + 2.0):
				continue
			if not world.onAsphalt.call(p.x, p.z, MACHINE_HALF):
				continue
			return p
	return world.pointAtMeter.call(meter, lateral + out * index * 4.0)


static func build_gate(cp):
	var m = mats()
	var p = world.pointAtMeter.call(cp.get("gateMeter"))
	var half = p.w + 4.0
	var g = Grp.new()
	g.position = Vector3(p.x, 0.0, p.z)
	g.rotation.y = p.get("yaw")
	root.add(g)
	var lamp_mat = Kit.clone(m.get("gateLamp"))
	var lamps = []
	for side in [-1.0, 1.0]:
		var z = side * (half + 5.0)
		world.mesh.call(g, Geo.box(9.0, 15.0, 9.0), m.get("gatePylon"), 0.0, 7.5, z)
		world.mesh.call(g, Geo.box(10.0, 1.6, 10.0), m.get("gateHazard"), 0.0, 12.4, z)
		lamps.append(world.mesh.call(g, Geo.box(3.2, 3.2, 3.2), lamp_mat, 0.0, 16.6, z))
	var rail = Grp.new()
	g.add(rail)
	world.mesh.call(rail, Geo.box(GATE_RAIL_THICK, 1.9, half * 2.0), m.get("gateHazard"), 0.0, 9.4, 0.0)
	world.mesh.call(rail, Geo.box(GATE_RAIL_THICK, 1.9, half * 2.0), m.get("gateHazard"), 0.0, 4.6, 0.0)
	world.mesh.call(rail, Geo.box(GATE_RAIL_THICK, 8.6, 3.4), m.get("gateFrame"), 0.0, 5.6, 0.0)
	for side in [-1.0, 1.0]:
		world.mesh.call(rail, Geo.box(GATE_RAIL_THICK, 8.6, 3.4), m.get("gateFrame"), 0.0, 5.6, side * half * 0.55)
		world.mesh.call(rail, Geo.box(GATE_RAIL_THICK * 0.8, 1.1, half * 0.9), m.get("gateWhite"), 0.0, 7.0, side * half * 0.5)
	return {
		group = g, rail = rail, lamps = lamps, lampMat = lamp_mat, x = p.x, z = p.z, yaw = p.get("yaw"),
		tx = p.get("tx"), tz = p.get("tz"), half = half, openT = 0.0, blocked = true,
	}


static func build_checkpoint(spec, index):
	var cp = Kit.merge([spec, {
		index = index, armed = false, cleared = false, clearT = 0.0, machines = [], gate = null,
		garrison = 0.0, produced = 0.0,
	}])
	var lateral = cfg().get("machineLateral")
	for i in Kit.count(spec.get("machines")):
		var base = (lateral if fmod(i, 2.0) else -lateral) + ((20.0 if fmod(i, 2.0) else -20.0) if i > 1.0 else 0.0)
		var p = place_machine(spec.get("meter"), base, i)
		var rig = SpawnRig.build_spawn_machine_mesh(MACHINE_W, MACHINE_H, MACHINE_D)
		rig.group.position = Vector3(p.x, 0.0, p.z)
		rig.group.rotation.y = p.get("yaw") - PI / 2.0
		rig.group.name = "stage11-forest-fabricator-%s-%s" % [Kit.s(spec.get("meter")), Kit.s(i + 1.0)]
		root.add(rig.get("group"))
		SpawnRig.reset_spawn_machine(rig, false)
		world.blocker.call(p.x, p.z, MACHINE_HALF, MACHINE_HALF, MACHINE_H + 6.0, rig.get("group").rotation.y, "spawn-machine")
		cp.get("machines").append({
			id = "%s-%s" % [Kit.s(spec.get("meter")), Kit.s(i + 1.0)], rig = rig, x = p.x, z = p.z,
			yaw = rig.get("group").rotation.y, lateral = base, hp = 0.0, alive = true, active = false,
			hitT = 0.0, clock = 0.0, nextBatch = 0.0, pending = 0.0, birthCooldown = 0.0, batches = 0.0,
			spawned = 0.0,
		})
	cp.gate = build_gate(cp)
	return cp


static func ensure_stage11_forest_checkpoints(parent, api):
	if built:
		return points
	built = true
	root = parent
	world = api
	for i in stage11_forest_checkpoint_plan(api.get("routeMeters")).size():
		var spec = stage11_forest_checkpoint_plan(api.get("routeMeters"))[i]
		points.append(build_checkpoint(spec, i))
	api["count"].call("forest-checkpoint", points.size())
	api["count"].call("checkpoint-fabricator", points.reduce(func(n, c): return n + c.get("machines").size(), 0.0))
	api["count"].call("checkpoint-gate", points.size())
	return points


static func refresh_gate_boxes():
	gate_boxes.clear()
	for cp in points:
		var g = cp.get("gate")
		if not g.get("blocked"):
			continue
		gate_boxes.append({
			x = g.x, z = g.z, hx = GATE_BLOCK_HALF, hz = g.get("half"), top = 12.0, axx = g.get("tx"),
			axz = g.get("tz"), azx = -g.get("tz"), azz = g.get("tx"),
			rad = Kit.hypot(GATE_BLOCK_HALF, g.get("half")), standable = false, yaw = g.get("yaw"),
			kind = "checkpoint-gate",
		})


static func stage11_forest_gate_resolve(pos, radius, feet_y = 0.0):
	if feet_y == null:
		feet_y = 0.0
	if gate_boxes.size():
		Coll.resolve_blockers(pos, radius, feet_y, gate_boxes)


static func stage11_forest_gate_seg_blocked(x0, z0, x1, z1):
	var cx = (x0 + x1) * 0.5
	var cz = (z0 + z1) * 0.5
	var half_len = Kit.hypot(x1 - x0, z1 - z0) * 0.5
	for b in gate_boxes:
		var pre = b.get("rad") + half_len
		if pow(cx - b.x, 2.0) + pow(cz - b.z, 2.0) > pre * pre:
			continue
		var dx = x1 - x0
		var dz = z1 - z0
		var n = maxf(2.0, ceilf(Kit.hypot(dx, dz) / 7.0))
		for i in Kit.count(n, true):
			var t = i / n
			var qx = x0 + dx * t - b.x
			var qz = z0 + dz * t - b.z
			if absf(qx * b.get("axx") + qz * b.get("axz")) <= b.get("hx", NAN) and absf(qx * b.get("azx") + qz * b.get("azz")) <= b.get("hz", NAN):
				return true
	return false


static func produced_alive(cp):
	var n = 0.0
	for bot in St.robots:
		if bot.get("stage") == 11.0 and bot.get("encounter") == "%s-%s" % [PREFIX, Kit.s(cp.get("meter"))] and bot.get("checkpointBorn"):
			n += 1.0
	return n


static func production_class(seed):
	var mix = cfg().get("production").get("classMix")
	var c = maxf(0.0, Kit.or_(mix.get("C"), 0.0))
	var b = maxf(0.0, Kit.or_(mix.get("B"), 0.0))
	var a = maxf(0.0, Kit.or_(mix.get("A"), 0.0))
	var total = c + b + a
	if not total > 0.0:
		return "C"
	var roll = hash_(seed, 7.0) * total
	return "C" if roll < c else "B" if roll < c + b else "A"


static func hatch_point(m):
	return {x = m.x + sin(m.get("yaw")) * (MACHINE_HALF + 2.0), z = m.z + cos(m.get("yaw")) * (MACHINE_HALF + 2.0)}


static func birth_target(m, slot):
	var fx = sin(m.get("yaw"))
	var fz = cos(m.get("yaw"))
	var lateral = BIRTH_SLOT_LATERAL[fmod(slot, BIRTH_SLOT_LATERAL.size())]
	var raw = {x = m.x + fx * BIRTH_REACH - fz * lateral, z = m.z + fz * BIRTH_REACH + fx * lateral}
	return world.spawnPoint.call(raw.x, raw.z, 4.0)


static func spawn_checkpoint_robot(cp, cls, x, z, born):
	CampCommon.spawn_campaign_robot(x, z, 11.0, cls, true)
	var bot = St.robots[St.robots.size() - 1]
	bot.encounter = "%s-%s" % [PREFIX, Kit.s(cp.get("meter"))]
	bot.checkpointMeter = cp.get("meter")
	bot.checkpointBorn = not (not born)
	spawned_total += 1.0
	return bot


static func machine_birth(cp, m, slot):
	var start = hatch_point(m)
	var target = birth_target(m, slot)
	var cls = production_class(cp.get("meter") * 31.0 + m.get("spawned"))
	var bot = spawn_checkpoint_robot(cp, cls, start.x, start.z, true)
	var base = Kit.or_(bot.get("scl"), 1.0)
	bot.state = "idle"
	bot.machineBirth = true
	bot.moving = false
	bot.aiming = false
	bot.mesh.scale = Vector3(base * 0.06, base * 0.025, base * 0.06)
	bot.mesh.rotation.y = m.get("yaw")
	births.append({bot = bot, t = 0.0, base = base, start = start, target = target})
	m.spawned += 1.0
	cp.produced += 1.0
	produced_total += 1.0
	Fx.spawn_ground_puff(start.x, start.z, Palette.PAL.tech, 9.0, 1.1)
	Fx.spawn_blood_burst(start.x, 9.0, start.z, -1.0, 0.0, 7.0, 0.85, 2.3, Palette.PAL.tech)
	Sfx.play_sfx(Sfx.sfx_robot_spawn, 0.42)


static func update_births(dt):
	var sec = maxf(0.1, cfg().get("production").get("birthSec"))
	for i in range(births.size() - 1, -1, -1):
		var b = births[i]
		if Kit.index_of(St.robots, b.get("bot")) < 0.0 or b.get("bot").get("hp", NAN) <= 0.0:
			b.bot.mesh.scale = Vector3.ONE * b.get("base")
			b.bot.machineBirth = false
			births.remove_at(i)
			continue
		b.t += dt
		var k = minf(1.0, b.get("t") / sec)
		var grow = minf(1.0, k / 0.62)
		var g = grow * grow * (3.0 - 2.0 * grow)
		var e = 1.0 - pow(1.0 - minf(1.0, maxf(0.0, (k - 0.28) / 0.72)), 2.0)
		b.bot.mesh.position.x = b.get("start").x + (b.get("target").x - b.get("start").x) * e
		b.bot.mesh.position.z = b.get("start").z + (b.get("target").z - b.get("start").z) * e
		b.bot.mesh.position.y = sin(e * PI) * 5.0
		b.bot.mesh.scale = Vector3(b.get("base") * (0.06 + g * 0.94), b.get("base") * (0.025 + g * 0.975), b.get("base") * (0.06 + g * 0.94))
		if k < 1.0:
			continue
		b.bot.mesh.position = Vector3(b.get("target").x, 0.0, b.get("target").z)
		b.bot.mesh.scale = Vector3.ONE * b.get("base")
		b.bot.machineBirth = false
		b.bot.state = "chasing"
		b.bot.moving = false
		b.bot.aiming = false
		Fx.spawn_ground_puff(b.get("target").x, b.get("target").z, Palette.PAL.techDim, 6.0, 0.7)
		births.remove_at(i)


static func machines_down(cp):
	return cp.get("machines").all(func(m): return not m.get("alive"))


static func vehicles_left(cp):
	return Stage11WeaponVehicles.stage11_weapon_vehicles_alive_at(Stage11WeaponVehicles.STAGE11_FOREST_VEHICLE_GROUP, cp.get("meter")) if cp.get("kind") == "vehicleCheckpoint" else 0.0


static func vehicles_down(cp):
	return vehicles_left(cp) == 0.0


static func arm_checkpoint(cp):
	var p = cfg().get("production")
	cp.armed = true
	last_armed = cp.get("meter")
	for m in cp.get("machines"):
		m.alive = true
		m.active = true
		m.hp = SpawnRig.spawn_machine_hp()
		m.hitT = 0.0
		m.clock = 0.0
		m.nextBatch = maxf(0.0, p.get("firstBatchSec"))
		m.pending = 0.0
		m.birthCooldown = 0.0
		m.batches = 0.0
		m.spawned = 0.0
		SpawnRig.reset_spawn_machine(m.get("rig"), true)
	var order = []
	for cls in ["C", "B", "A"]:
		for i in Kit.count(cp.get("robots")[cls]):
			order.append(cls)
	var ahead_limit = maxf(0.0, cfg().get("gateAheadMeters") - 5.0)
	for i in order.size():
		var along = minf(ahead_limit, (fmod(i * 7.0, 9.0) - 4.0) * 4.0 + (hash_(cp.get("meter") + i, 3.0) - 0.5) * 10.0)
		var lateral = (1.0 if fmod(i, 2.0) else -1.0) * (12.0 + fmod(i, 5.0) * 11.0) + (hash_(cp.get("meter") + i, 11.0) - 0.5) * 12.0
		var raw = world.pointAtMeter.call(cp.get("meter") + along, lateral)
		var p2 = world.spawnPoint.call(raw.x, raw.z, 4.0)
		spawn_checkpoint_robot(cp, order[i], p2.x, p2.z, false)
	cp.garrison = order.size()
	Dom.show_stage_msg("FABRICATOR CHECKPOINT %s M — DESTROY " % [Kit.s(cp.get("meter"))] + "%s %s " % [Kit.s(cp.get("machines").size()), "MACHINES" if cp.get("machines").size() > 1.0 else "MACHINE"] + "TO OPEN THE ROAD", 4200.0)
	Rig.add_cam_shake(3.2)


static func collapse_checkpoint(cp, in_view):
	if not cfg().get("collapseOnClear"):
		return 0.0
	var n = 0.0
	for i in range(St.robots.size() - 1, -1, -1):
		var z = St.robots[i]
		if z.get("stage") != 11.0 or z.get("encounter") != "%s-%s" % [PREFIX, Kit.s(cp.get("meter"))]:
			continue
		if in_view and in_view.call(z.get("mesh").position.x, z.get("mesh").position.z, 8.0):
			Fx.spawn_ground_puff(z.get("mesh").position.x, z.get("mesh").position.z, Palette.PAL.amber, 6.0, 1.2)
			Robots.kill_robot(i, {cause = "explosion"})
		else:
			Robots.dispose_robot(z)
			Rig.scene.remove(z.get("mesh"))
			St.robots.remove_at(i)
			St.stats.kills += 1.0
		n += 1.0
	for i in range(births.size() - 1, -1, -1):
		if Kit.index_of(St.robots, births[i].get("bot")) < 0.0:
			births.remove_at(i)
	return n


static func destroy_machine(cp, m):
	if not m.get("alive"):
		return
	m.alive = false
	m.active = false
	m.hp = 0.0
	m.pending = 0.0
	m.hitT = 0.0
	SpawnRig.wreck_spawn_machine(m.get("rig"))
	SpawnRig.spawn_machine_wreck_fx(m.x, m.z)
	var left = cp.get("machines").filter(func(x): return x.get("alive")).size()
	if left > 0.0:
		Dom.show_stage_msg("FABRICATOR DOWN — %s STILL RUNNING" % [Kit.s(left)], 2600.0)
		return
	var cars = vehicles_left(cp)
	if cars > 0.0:
		Dom.show_stage_msg("FABRICATORS DOWN — DESTROY " + "%s ENEMY %s TO OPEN THE ROAD" % [Kit.s(cars), "VEHICLES" if cars > 1.0 else "VEHICLE"], 3800.0)


static func clear_checkpoint(cp, in_view):
	cp.cleared = true
	cp.clearT = 0.0
	cp.gate.blocked = false
	cleared_count += 1.0
	refresh_gate_boxes()
	var down = collapse_checkpoint(cp, in_view)
	Dom.show_stage_msg("CHECKPOINT %s M CLEAR — %s UNITS DOWN, ROAD OPEN" % [Kit.s(cp.get("meter")), Kit.s(down)] if down > 0.0 else "CHECKPOINT %s M CLEAR — ROAD OPEN" % [Kit.s(cp.get("meter"))], 4200.0)
	Rig.add_cam_shake(11.0)


static func stage11_forest_checkpoint_bullet_hit(b):
	var r2 = pow(cfg().get("hitRadius"), 2.0)
	var bx = b.get("mesh").position.x
	var bz = b.get("mesh").position.z
	for cp in points:
		if not cp.get("armed") or cp.get("cleared"):
			continue
		for m in cp.get("machines"):
			if not m.get("alive"):
				continue
			if Mth.seg_point_dist2(b.get("px"), 0.0, b.get("pz"), bx, 0.0, bz, m.x, 0.0, m.z) >= r2:
				continue
			m.hp -= (b.get("damage") if b.get("damage") != null else Cfg.data.weapons.bulletDamage) * (1.0 if b.get("explosive") else Kit.or_(St.player.get("dmgMul"), 1.0))
			if not b.get("explosive"):
				St.stats.hits += 1.0
				Fx.spawn_blood_burst(bx, 11.0 + Kit.rnd() * 4.0, bz, Kit.or_(Kit.g(b.get("dir"), "x"), -1.0), Kit.or_(Kit.g(b.get("dir"), "z"), 0.0), 3.0, 0.6, 1.4, Palette.PAL.amber)
			m.hitT = 1.0
			if m.get("hp", NAN) <= 0.0:
				destroy_machine(cp, m)
			return true
	return false


static func update_stage11_forest_checkpoints(dt, context = {}):
	var c = cfg()
	var p = c.get("production")
	var player_meter = world.meterAt.call(Rig.camera.position.x, Rig.camera.position.z)
	var batch_count = maxf(1.0, Kit.i32(p.get("batchCount")))
	var batch_sec = maxf(0.1, p.get("batchSec"))
	var birth_gap = maxf(0.01, p.get("birthGapSec"))
	var max_alive = maxf(1.0, Kit.i32(p.get("maxAlive")))
	view_test = Kit.or_(context.get("inView"), null)
	var next_up = Kit.or_(Kit.find(points, func(c2): return not c2.get("cleared")), null)
	for cp in points:
		if Kit.same(cp, next_up) and not cp.get("armed") and player_meter >= cp.get("meter") - c.get("armAheadMeters"):
			arm_checkpoint(cp)
		for m in cp.get("machines"):
			if m.get("hitT", NAN) > 0.0:
				m.hitT = maxf(0.0, m.get("hitT") - dt * 4.5)
			if cp.get("armed") and not cp.get("cleared") and m.get("alive") and m.get("active"):
				m.clock += dt
				m.birthCooldown -= dt
				while m.get("clock", NAN) >= m.get("nextBatch", NAN):
					m.pending += batch_count
					m.batches += 1.0
					m.nextBatch += batch_sec
				while m.get("pending", NAN) > 0.0 and m.get("birthCooldown", NAN) <= 0.0:
					if produced_alive(cp) >= max_alive:
						m.pending = 0.0
						break
					machine_birth(cp, m, m.get("spawned"))
					m.pending -= 1.0
					m.birthCooldown += birth_gap
			SpawnRig.update_spawn_machine(m.get("rig"), dt, (m.get("alive") if m.get("active") else null), m.get("hitT"))
		if cp.get("armed") and not cp.get("cleared") and machines_down(cp) and vehicles_down(cp):
			clear_checkpoint(cp, view_test)
		if not cp.get("cleared"):
			continue
		cp.clearT = minf(c.get("gate").get("openSec"), cp.get("clearT") + dt)
		var k = smooth(cp.get("clearT") / maxf(0.05, c.get("gate").get("openSec")))
		cp.gate.rail.position.y = -c.get("gate").get("sinkUnits") * k
		cp.gate.lampMat.color = Kit.hex(GATE_LAMP_OPEN)
	update_births(dt)


static func reset_stage11_forest_checkpoints():
	births.clear()
	cleared_count = 0.0
	spawned_total = 0.0
	produced_total = 0.0
	last_armed = null
	for cp in points:
		cp.armed = false
		cp.cleared = false
		cp.clearT = 0.0
		cp.garrison = 0.0
		cp.produced = 0.0
		for m in cp.get("machines"):
			m.alive = true
			m.active = false
			m.hp = 0.0
			m.hitT = 0.0
			m.clock = 0.0
			m.nextBatch = 0.0
			m.pending = 0.0
			m.birthCooldown = 0.0
			m.batches = 0.0
			m.spawned = 0.0
			SpawnRig.reset_spawn_machine(m.get("rig"), false)
		cp.gate.blocked = true
		cp.gate.rail.position.y = 0.0
		cp.gate.lampMat.color = Kit.hex(GATE_LAMP_LOCKED)
	refresh_gate_boxes()


static func cleanup_stage11_forest_checkpoints():
	births.clear()
	view_test = null


static func stage11_forest_checkpoints_all_cleared():
	return points.size() > 0.0 and points.all(func(c): return c.get("cleared"))


static func stage11_forest_active_checkpoint():
	for cp in points:
		if cp.get("armed") and not cp.get("cleared"):
			return cp
	return null


static func stage11_forest_nearest_fabricator():
	var cp = stage11_forest_active_checkpoint()
	if not cp:
		return null
	var best = null
	var d2 = INF
	for m in cp.get("machines"):
		if m.get("alive"):
			var q = pow(m.x - Rig.camera.position.x, 2.0) + pow(m.z - Rig.camera.position.z, 2.0)
			if q < d2:
				d2 = q
				best = m
	return {x = best.x, z = best.z, meter = cp.get("meter")} if best else null


static func stage11_forest_checkpoint_status():
	var cp = stage11_forest_active_checkpoint()
	if not cp:
		return null
	return {
		meter = cp.get("meter"), alive = cp.get("machines").filter(func(m): return m.get("alive")).size(),
		total = cp.get("machines").size(), vehicles = vehicles_left(cp),
	}
