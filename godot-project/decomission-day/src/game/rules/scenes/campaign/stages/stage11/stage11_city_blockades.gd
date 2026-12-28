extends RefCounted

# port dari src/scenes/campaign/stages/stage11/cityBlockades.js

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
const Stage11CityRoads = preload("res://src/game/rules/scenes/campaign/stages/stage11/stage11_city_roads.gd")
const Stage11WeaponVehicles = preload("res://src/game/rules/scenes/campaign/stages/stage11/stage11_weapon_vehicles.gd")

const MACHINE_W := 24.0
const MACHINE_H := 16.0
const MACHINE_D := 24.0
const MACHINE_HALF := MACHINE_W * 0.5
const BIRTH_REACH := 34.0
const GATE_RAIL_THICK := 5.5
const GATE_BLOCK_HALF := 5.5
const GATE_LAMP_LOCKED := Palette.PAL.hazard
const GATE_LAMP_OPEN := 0x2eff6a
const PREFIX := "city-blockade"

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
static var stand_downs = null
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
	stand_downs = 0.0
	view_test = null


static func cfg():
	return Cfg.data.campaign.stage11.cityAxis.blockade


static func smooth(t):
	t = maxf(0.0, minf(1.0, t))
	return t * t * (3.0 - 2.0 * t)


static func hash_(i, salt = 0.0):
	var n = Kit.imul(Kit.bxor(i + 29.0, Kit.imul(salt + 37.0, 0x9e3779b1)), 0x85ebca6b)
	n = Kit.bxor(n, Kit.ushr(n, 16.0))
	n = Kit.imul(n, 0xc2b2ae35)
	n = Kit.bxor(n, Kit.ushr(n, 13.0))
	return Kit.u32(n) / 4294967296.0


static func stage11_city_vehicle_placements():
	var out = []
	for entry in Kit.or_(cfg().get("vehicles"), []):
		var spec = Stage11CityRoads.S11_CITY_BLOCKADES[Kit.i32(entry.get("blockade"))]
		if not spec:
			continue
		var ahead = cfg().get("vehicleAheadUnits")
		for v in Kit.or_(entry.get("vehicles"), []):
			var lateral = clamp_lateral(spec.w, Kit.or_(v.get("lateral"), 0.0), 22.0)
			var x = spec.x + spec.get("tx") * spec.get("front") * ahead + spec.get("nx") * lateral
			var z = spec.z + spec.get("tz") * spec.get("front") * ahead + spec.get("nz") * lateral
			out.append({
				key = spec.get("index"), blockade = spec.get("index"), type = v.get("weapon"), lateral = lateral,
				x = x, z = z, yaw = atan2(-spec.get("tz") * spec.get("front"), spec.get("tx") * spec.get("front")),
			})
	return out


static func stage11_city_vehicle_blockades():
	return Kit.set_of(Kit.or_(cfg().get("vehicles"), []).map(func(v): return Kit.i32(v.get("blockade"))))


static func clamp_lateral(w, want, half_size):
	var limit = maxf(half_size + 4.0, w - half_size - 6.0)
	var mag = minf(absf(want), limit)
	return -mag if want < 0.0 else mag


static func stage11_city_blockade_plan():
	var c = cfg()
	var vehicle_set = stage11_city_vehicle_blockades()
	var _fn1 = func(spec):
		var with_vehicles = vehicle_set.has(Kit.nk(spec.get("index")))
		var shape = c.get("vehicle") if with_vehicles else c.get("standard")
		return {
			index = spec.get("index"), kind = "vehicle" if with_vehicles else "standard", x = spec.x, z = spec.z,
			w = spec.w, road = spec.get("kind"), machines = maxf(1.0, Kit.i32(shape.get("machines"))),
			robots = {
				C = Kit.i32(shape.get("robots").get("C")), B = Kit.i32(shape.get("robots").get("B")),
				A = Kit.i32(shape.get("robots").get("A")),
			},
		}
	return Stage11CityRoads.S11_CITY_BLOCKADES.map(_fn1)


static func build_gate(spec):
	var m = world.get("mats")
	var half = spec.w + Stage11CityRoads.S11_CITY_SIDEWALK + 6.0
	var g = Grp.new()
	g.position = Vector3(spec.x, 0.0, spec.z)
	g.rotation.y = spec.get("yaw")
	root.add(g)
	var lamp_mat = Kit.clone(m.get("gateLamp"))
	var lamps = []
	for side in [-1.0, 1.0]:
		var z = side * (half + 5.0)
		world.mesh.call(g, Geo.box(10.0, 16.0, 10.0), m.get("gatePylon"), 0.0, 8.0, z)
		world.mesh.call(g, Geo.box(11.0, 1.8, 11.0), m.get("gateHazard"), 0.0, 13.2, z)
		lamps.append(world.mesh.call(g, Geo.box(3.4, 3.4, 3.4), lamp_mat, 0.0, 17.4, z))
	var rail = Grp.new()
	g.add(rail)
	world.mesh.call(rail, Geo.box(GATE_RAIL_THICK, 2.0, half * 2.0), m.get("gateHazard"), 0.0, 10.0, 0.0)
	world.mesh.call(rail, Geo.box(GATE_RAIL_THICK, 2.0, half * 2.0), m.get("gateHazard"), 0.0, 5.0, 0.0)
	world.mesh.call(rail, Geo.box(GATE_RAIL_THICK, 9.0, 3.6), m.get("gateFrame"), 0.0, 6.0, 0.0)
	for side in [-1.0, 1.0]:
		world.mesh.call(rail, Geo.box(GATE_RAIL_THICK, 9.0, 3.6), m.get("gateFrame"), 0.0, 6.0, side * half * 0.55)
		world.mesh.call(rail, Geo.box(GATE_RAIL_THICK * 0.8, 1.2, half * 0.9), m.get("gateWhite"), 0.0, 7.4, side * half * 0.5)
		world.mesh.call(g, Geo.box(9.0, 7.0, 16.0), m.get("gateBlock"), spec.get("front") * 16.0, 3.5, side * half * 0.62)
	return {
		group = g, rail = rail, lamps = lamps, lampMat = lamp_mat, half = half, x = spec.x, z = spec.z,
		yaw = spec.get("yaw"), tx = spec.get("tx"), tz = spec.get("tz"), openT = 0.0, blocked = true,
	}


static func place_machine(spec, lateral, index):
	var c = cfg()
	var lat = clamp_lateral(spec.w, lateral, MACHINE_HALF)
	for along in [0.0, 10.0, -10.0, 20.0, -20.0, 30.0]:
		var ahead = c.get("machineAheadUnits") + along
		var x = spec.x + spec.get("tx") * spec.get("front") * ahead + spec.get("nx") * lat
		var z = spec.z + spec.get("tz") * spec.get("front") * ahead + spec.get("nz") * lat
		if not world.walk.call(x, z, MACHINE_HALF):
			continue
		if world.hitsBlocker.call(x, z, MACHINE_HALF + 2.0):
			continue
		return {x = x, z = z}
	var ahead = c.get("machineAheadUnits") + index * 8.0
	var raw = {
		x = spec.x + spec.get("tx") * spec.get("front") * ahead + spec.get("nx") * lat,
		z = spec.z + spec.get("tz") * spec.get("front") * ahead + spec.get("nz") * lat,
	}
	return world.projectToRoad.call(raw.x, raw.z, MACHINE_HALF)


static func build_blockade(plan):
	var spec = Stage11CityRoads.S11_CITY_BLOCKADES[plan.get("index")]
	var cp = Kit.merge([plan, {
		spec = spec, armed = false, cleared = false, clearT = 0.0, machines = [], gate = null,
		garrison = 0.0, produced = 0.0,
	}])
	var lateral = cfg().get("machineLateral")
	for i in Kit.count(plan.get("machines")):
		var base = (lateral if fmod(i, 2.0) else -lateral) + ((18.0 if fmod(i, 2.0) else -18.0) if i > 1.0 else 0.0)
		var p = place_machine(spec, base, i)
		var rig = SpawnRig.build_spawn_machine_mesh(MACHINE_W, MACHINE_H, MACHINE_D)
		var yaw = atan2(-spec.get("tz") * spec.get("front"), spec.get("tx") * spec.get("front")) - PI / 2.0
		rig.group.position = Vector3(p.x, 0.0, p.z)
		rig.group.rotation.y = yaw
		rig.group.name = "stage11-city-fabricator-%s-%s" % [Kit.s(plan.get("index")), Kit.s(i + 1.0)]
		root.add(rig.get("group"))
		SpawnRig.reset_spawn_machine(rig, false)
		world.blocker.call(p.x, p.z, MACHINE_HALF, MACHINE_HALF, MACHINE_H + 6.0, yaw, "spawn-machine")
		cp.get("machines").append({
			id = "%s-%s" % [Kit.s(plan.get("index")), Kit.s(i + 1.0)], rig = rig, x = p.x, z = p.z, yaw = yaw,
			lateral = base, hp = 0.0, alive = true, active = false, hitT = 0.0, clock = 0.0, nextBatch = 0.0,
			pending = 0.0, birthCooldown = 0.0, batches = 0.0, spawned = 0.0,
		})
	cp.gate = build_gate(spec)
	return cp


static func ensure_stage11_city_blockades(parent, api):
	if built:
		return points
	built = true
	root = parent
	world = api
	for plan in stage11_city_blockade_plan():
		points.append(build_blockade(plan))
	api["count"].call("city-blockade", points.size())
	api["count"].call("blockade-fabricator", points.reduce(func(n, c): return n + c.get("machines").size(), 0.0))
	api["count"].call("blockade-barrier", points.size())
	return points


static func refresh_gate_boxes():
	gate_boxes.clear()
	for cp in points:
		var g = cp.get("gate")
		if not g.get("blocked"):
			continue
		gate_boxes.append({
			x = g.x, z = g.z, hx = GATE_BLOCK_HALF, hz = g.get("half"), top = 13.0, axx = g.get("tx"),
			axz = g.get("tz"), azx = -g.get("tz"), azz = g.get("tx"),
			rad = Kit.hypot(GATE_BLOCK_HALF, g.get("half")), standable = false, yaw = g.get("yaw"),
			kind = "city-blockade-barrier",
		})


static func stage11_city_gate_resolve(pos, radius, feet_y = 0.0):
	if feet_y == null:
		feet_y = 0.0
	if gate_boxes.size():
		Coll.resolve_blockers(pos, radius, feet_y, gate_boxes)


static func stage11_city_gate_blocks_movement(x, z, radius = 0.0):
	for b in gate_boxes:
		var qx = x - b.x
		var qz = z - b.z
		if absf(qx * b.get("axx") + qz * b.get("axz")) <= b.get("hx") + radius and absf(qx * b.get("azx") + qz * b.get("azz")) <= b.get("hz") + radius:
			return true
	return false


static func produced_alive(cp):
	var n = 0.0
	for bot in St.robots:
		if bot.get("stage") == 11.0 and bot.get("encounter") == "%s-%s" % [PREFIX, Kit.s(cp.get("index"))] and bot.get("blockadeBorn"):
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
	return world.projectToRoad.call(m.x + fx * BIRTH_REACH - fz * lateral, m.z + fz * BIRTH_REACH + fx * lateral, 4.0)


static func spawn_blockade_robot(cp, cls, x, z, born):
	CampCommon.spawn_campaign_robot(x, z, 11.0, cls, true)
	var bot = St.robots[St.robots.size() - 1]
	bot.encounter = "%s-%s" % [PREFIX, Kit.s(cp.get("index"))]
	bot.blockadeIndex = cp.get("index")
	bot.blockadeBorn = not (not born)
	spawned_total += 1.0
	return bot


static func machine_birth(cp, m):
	var start = hatch_point(m)
	var target = birth_target(m, m.get("spawned"))
	var cls = production_class(cp.get("index") * 31.0 + m.get("spawned"))
	var bot = spawn_blockade_robot(cp, cls, start.x, start.z, true)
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
	return Stage11WeaponVehicles.stage11_weapon_vehicles_alive_at(Stage11WeaponVehicles.STAGE11_CITY_VEHICLE_GROUP, cp.get("index")) if cp.get("kind") == "vehicle" else 0.0


static func vehicles_down(cp):
	return vehicles_left(cp) == 0.0


static func arm_blockade(cp):
	var c = cfg()
	var p = c.get("production")
	var spec = cp.get("spec")
	cp.armed = true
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
	for i in order.size():
		var ahead = c.get("machineAheadUnits") + fmod(i * 7.0, 9.0) * 14.0 + hash_(cp.get("index") + i, 3.0) * 20.0
		var lateral = clamp_lateral(spec.w, (1.0 if fmod(i, 2.0) else -1.0) * (10.0 + fmod(i, 5.0) * 14.0), 6.0)
		var raw = {
			x = spec.x + spec.get("tx") * spec.get("front") * ahead + spec.get("nx") * lateral,
			z = spec.z + spec.get("tz") * spec.get("front") * ahead + spec.get("nz") * lateral,
		}
		var p2 = world.projectToRoad.call(raw.x, raw.z, 4.0)
		spawn_blockade_robot(cp, order[i], p2.x, p2.z, false)
	cp.garrison = order.size()
	Dom.show_stage_msg("ROAD BLOCKADE — DESTROY " + "%s %s" % [Kit.s(cp.get("machines").size()), "MACHINES" if cp.get("machines").size() > 1.0 else "MACHINE"] + (" AND THE WEAPON VEHICLES" if cp.get("kind") == "vehicle" else "") + " TO OPEN THE ROAD", 4200.0)
	Rig.add_cam_shake(3.2)


static func stand_down_blockade(cp):
	cp.armed = false
	cp.garrison = 0.0
	for m in cp.get("machines"):
		m.active = false
		m.pending = 0.0
		m.clock = 0.0
		m.nextBatch = 0.0
		m.birthCooldown = 0.0
		if m.get("alive"):
			SpawnRig.reset_spawn_machine(m.get("rig"), false)
	for i in range(St.robots.size() - 1, -1, -1):
		var z = St.robots[i]
		if z.get("stage") != 11.0 or z.get("encounter") != "%s-%s" % [PREFIX, Kit.s(cp.get("index"))]:
			continue
		Robots.dispose_robot(z)
		Rig.scene.remove(z.get("mesh"))
		St.robots.remove_at(i)
		stand_downs += 1.0
	for i in range(births.size() - 1, -1, -1):
		if Kit.index_of(St.robots, births[i].get("bot")) < 0.0:
			births.remove_at(i)


static func collapse_blockade(cp, in_view):
	if not cfg().get("collapseOnClear"):
		return 0.0
	var n = 0.0
	for i in range(St.robots.size() - 1, -1, -1):
		var z = St.robots[i]
		if z.get("stage") != 11.0 or z.get("encounter") != "%s-%s" % [PREFIX, Kit.s(cp.get("index"))]:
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


static func clear_blockade(cp, in_view):
	cp.cleared = true
	cp.clearT = 0.0
	cp.gate.blocked = false
	cleared_count += 1.0
	refresh_gate_boxes()
	var down = collapse_blockade(cp, in_view)
	Dom.show_stage_msg("BLOCKADE CLEAR — %s UNITS DOWN, ROAD OPEN" % [Kit.s(down)] if down > 0.0 else "BLOCKADE CLEAR — ROAD OPEN", 4200.0)
	Rig.add_cam_shake(11.0)


static func stage11_city_blockade_bullet_hit(b):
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


static func update_stage11_city_blockades(dt, context = {}):
	var c = cfg()
	var p = c.get("production")
	var batch_count = maxf(1.0, Kit.i32(p.get("batchCount")))
	var batch_sec = maxf(0.1, p.get("batchSec"))
	var birth_gap = maxf(0.01, p.get("birthGapSec"))
	var max_alive = maxf(1.0, Kit.i32(p.get("maxAlive")))
	view_test = Kit.or_(context.get("inView"), null)
	if context.get("live") != false:
		var range_ = c.get("armRangeUnits")
		var release = range_ * maxf(1.2, Kit.or_(c.get("releaseRangeFactor"), 1.2))
		for cp in points:
			if not cp.get("armed") or cp.get("cleared"):
				continue
			if Kit.hypot(Rig.camera.position.x - cp.x, Rig.camera.position.z - cp.z) > release:
				stand_down_blockade(cp)
		var armed = points.filter(func(c2): return (not c2.get("cleared") if c2.get("armed") else false)).size()
		var near = Kit.sort(points.filter(func(c2): return not c2.get("armed") and not c2.get("cleared")).map(func(c2): return {c = c2, d = Kit.hypot(Rig.camera.position.x - c2.x, Rig.camera.position.z - c2.z)}).filter(func(e): return e.get("d", NAN) <= range_), func(a, b): return a.get("d") - b.get("d"))
		for e in near:
			if armed >= maxf(1.0, Kit.i32(c.get("maxArmed"))):
				break
			arm_blockade(e.get("c"))
			armed += 1.0
	for cp in points:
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
					machine_birth(cp, m)
					m.pending -= 1.0
					m.birthCooldown += birth_gap
			SpawnRig.update_spawn_machine(m.get("rig"), dt, (m.get("alive") if m.get("active") else null), m.get("hitT"))
		if cp.get("armed") and not cp.get("cleared") and machines_down(cp) and vehicles_down(cp):
			clear_blockade(cp, view_test)
		if not cp.get("cleared"):
			continue
		cp.clearT = minf(c.get("gate").get("openSec"), cp.get("clearT") + dt)
		var k = smooth(cp.get("clearT") / maxf(0.05, c.get("gate").get("openSec")))
		cp.gate.rail.position.y = -c.get("gate").get("sinkUnits") * k
		cp.gate.lampMat.color = Kit.hex(GATE_LAMP_OPEN)
	update_births(dt)


static func reset_stage11_city_blockades():
	births.clear()
	cleared_count = 0.0
	spawned_total = 0.0
	produced_total = 0.0
	stand_downs = 0.0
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


static func cleanup_stage11_city_blockades():
	for cp in points:
		if cp.get("armed") and not cp.get("cleared"):
			stand_down_blockade(cp)
	births.clear()
	view_test = null


static func stage11_city_active_blockade():
	var best = null
	var d2 = INF
	for cp in points:
		if not cp.get("armed") or cp.get("cleared"):
			continue
		var q = pow(cp.x - Rig.camera.position.x, 2.0) + pow(cp.z - Rig.camera.position.z, 2.0)
		if q < d2:
			d2 = q
			best = cp
	return best


static func stage11_city_blockade_target():
	var cp = stage11_city_active_blockade()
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
	return {x = best.x, z = best.z, blockade = cp.get("index")} if best else {x = cp.x, z = cp.z, blockade = cp.get("index")}


static func stage11_city_blockade_status():
	var cp = stage11_city_active_blockade()
	if not cp:
		return null
	return {
		index = cp.get("index"), alive = cp.get("machines").filter(func(m): return m.get("alive")).size(),
		total = cp.get("machines").size(), vehicles = vehicles_left(cp),
	}
