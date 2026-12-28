extends RefCounted

# port dari src/scenes/campaign/stages/stage9/fuelDefense.js

const CampCommon = preload("res://src/game/rules/scenes/campaign/utility/camp_common.gd")
const Cfg = preload("res://src/game/engine/cfg.gd")
const Fx = preload("res://src/game/engine/fx.gd")
const Gore = preload("res://src/game/rules/entities/gore.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Nav = preload("res://src/game/engine/nav.gd")
const Palette = preload("res://src/game/engine/palette_.gd")
const Rig = preload("res://src/game/engine/rig.gd")
const Robots = preload("res://src/game/rules/entities/robots.gd")
const St = preload("res://src/game/rules/core/st.gd")
const Stage9Runtime = preload("res://src/game/rules/scenes/campaign/stages/stage9/stage9_runtime.gd")
const Stage9World = preload("res://src/game/rules/scenes/campaign/stages/stage9/stage9_world.gd")
const V3 = preload("res://src/game/engine/v3.gd")

const S9_DEFENSE_ENCOUNTER := "fuelDefense"

static var KINDS = null
static var _scratch = null
static var state = null
static var last_blocked = null


static func _boot():
	KINDS = ["aircraft", "pump"]
	_scratch = Vector3()
	state = {
		armed = false, waveT = 0.0, waves = 0.0, spawned = 0.0, hits = 0.0, shots = 0.0, fuelLost = 0.0,
		downEvents = 0.0, aircraft = null, pump = null,
	}
	last_blocked = {pos = null, kind = null}


static func cfg():
	return Kit.or_(Kit.g(Kit.g(Kit.g(Kit.g(Cfg.data, "campaign"), "stage9"), "fuel"), "defense"), {})


static func make_structure(hp):
	return {"hp": hp, "max": hp, "hitT": 999.0, "down": false}


static func reset_stage9_fuel_defense():
	var d = cfg()
	state.armed = false
	state.waveT = 0.0
	state.waves = 0.0
	state.spawned = 0.0
	state.hits = 0.0
	state.shots = 0.0
	state.fuelLost = 0.0
	state.downEvents = 0.0
	state.aircraft = make_structure(maxf(1.0, Kit.or_(d.get("aircraftHp"), 300.0)))
	state.pump = make_structure(maxf(1.0, Kit.or_(d.get("pumpHp"), 200.0)))


static func begin_stage9_fuel_defense():
	reset_stage9_fuel_defense()
	state.armed = true
	state.waveT = maxf(0.0, Kit.nn(cfg().get("firstWaveDelaySec"), 2.5))


static func end_stage9_fuel_defense():
	state.armed = false


static func stage9_saboteur_count():
	var n = 0.0
	for z in St.robots:
		if z.get("stage") == 9.0 and z.get("saboteur"):
			n += 1.0
	return n


static func spawn_wave():
	var d = cfg()
	var mix = Kit.or_(d.get("wave"), {C = 3.0, B = 1.0, A = 1.0})
	var want = Kit.flat_map(["C", "B", "A"], func(cls): return Kit.gen(maxf(0.0, Kit.i32(mix[cls])), func(): return cls))
	if not want.size():
		return 0.0
	var points = CampCommon.offscreen_spawn_points(want.size(), {
		walkable = Stage9World.stage9_runway_walkable, resolve = Stage9World.stage9_resolve,
		scratch = _scratch, minUnits = 150.0, maxUnits = 46.0 * Cfg.CAMP_M,
	})
	if not points.size():
		return 0.0
	var born = 0.0
	for i in want.size():
		var p = points[fmod(i, points.size())]
		CampCommon.spawn_campaign_robot(p.x, p.z, 9.0, want[i], true)
		var z = St.robots[St.robots.size() - 1]
		z.encounter = S9_DEFENSE_ENCOUNTER
		z.saboteur = "pump" if fmod(state.get("spawned") + i, 3.0) == 2.0 else "aircraft"
		born += 1.0
	state.spawned += born
	state.waves += 1.0
	return born


static func damage_structure(kind, dmg, x, z):
	var s = state[kind]
	if not s or not state.get("armed"):
		return
	s.hp = maxf(0.0, s.get("hp") - maxf(0.0, dmg))
	s.hitT = 0.0
	state.hits += 1.0
	var d = cfg()
	var loss = maxf(0.0, Kit.or_(d.get("fuelLossPerHit"), 0.0))
	if loss > 0.0:
		var before = Stage9Runtime.fuel_t
		Stage9Runtime.set_stage9_fuel(Stage9Runtime.fuel_t - loss)
		state.fuelLost += before - Stage9Runtime.fuel_t
	var box = Stage9World.stage9_structure_box(kind)
	var hx = x if x != null else box.x
	var hz = z if z != null else box.z
	var hy = minf(box.get("top"), 12.0)
	Fx.spawn_ground_puff(hx, hz, Palette.PAL.amber, 2.4, hy)
	Gore.spawn_gibs(hx, hy, hz, 3.0, hx - box.x, hz - box.z, 0.8, Palette.PAL.steel, 0.0, Palette.PAL.ink)
	if s.get("hp", NAN) <= 0.0 and not s.get("down"):
		s.down = true
		state.downEvents += 1.0
		Stage9Runtime.queue_stage9_dialogue("pumpCritical", true)


static func stage9_structure_claw(z = null):
	var kind = Kit.or_(z.get("structureTarget"), z.get("saboteur"))
	if not kind:
		return
	var aim = Stage9World.stage9_structure_aim(kind, z.get("mesh").position.x, z.get("mesh").position.z)
	var d = cfg()
	var reach = maxf(6.0, Kit.or_(d.get("attackRangeMeters"), 4.0) * Cfg.CAMP_M) + Kit.or_(Cfg.data.robot.get("clawStrikeGrace"), 0.0)
	if aim.get("dist", NAN) > reach:
		return
	damage_structure(kind, Kit.or_(d.get("clawDamage"), 12.0), aim.x, aim.z)


static func nearest_structure(x, z):
	var best = null
	var best_d = INF
	for kind in KINDS:
		var d = Stage9World.stage9_structure_aim(kind, x, z).get("dist")
		if d < best_d:
			best_d = d
			best = kind
	return best if best_d <= 80.0 else null


static func stage9_structure_shot(dmg = null, pos = null):
	var _v1 = (last_blocked.get("kind") if Kit.same(last_blocked.get("pos"), pos) else false)
	var _v2 = (_v1 if Kit.truthy(_v1) else Stage9World.stage9_structure_seg_hit(pos.x, pos.z, pos.x, pos.z, 0.0))
	var kind = (_v2 if Kit.truthy(_v2) else nearest_structure(pos.x, pos.z))
	last_blocked = {pos = null, kind = null}
	if not kind:
		return
	state.shots += 1.0
	var aim = Stage9World.stage9_structure_aim(kind, pos.x, pos.z)
	damage_structure(kind, dmg, aim.x, aim.z)


static func stage9_fuel_defense_shot_blocked(b):
	if not state.get("armed") or not b or not b.get("monasDmg"):
		return false
	var kind = Stage9World.stage9_structure_seg_hit(b.get("px"), b.get("pz"), b.get("mesh").position.x, b.get("mesh").position.z, b.get("mesh").position.y)
	last_blocked = {pos = b.get("mesh").position, kind = kind} if kind else {pos = null, kind = null}
	return not (not kind)


static func stage9_saboteur_ai(z, dt, step_, ctx):
	if not z.get("saboteur"):
		return null
	if not state.get("armed"):
		z.saboteur = null
		z.structureTarget = null
		return null
	var d = cfg()
	var px = Rig.camera.position.x
	var pz = Rig.camera.position.z
	var to_player = Kit.hypot(px - z.get("mesh").position.x, pz - z.get("mesh").position.z)
	z.mesh.visible = to_player < Cfg.data.campaign.cullDistance
	if to_player <= maxf(0.0, Kit.or_(d.get("playerAggroMeters"), 8.0)) * Cfg.CAMP_M:
		z.saboteurEngaged = true
		return CampCommon.campaign_robot_ai(z, dt, step_, ctx)
	z.saboteurEngaged = false
	if Kit.g(Kit.at(state, z.get("saboteur")), "down"):
		var other = "aircraft" if z.get("saboteur") == "pump" else "pump"
		if not Kit.g(Kit.at(state, other), "down"):
			z.saboteur = other
	var kind = z.get("saboteur")
	var old_x = z.get("mesh").position.x
	var old_z = z.get("mesh").position.z
	var aim = Stage9World.stage9_structure_aim(kind, old_x, old_z)
	var shot_range = maxf(20.0, Kit.or_(d.get("shotRangeMeters"), 22.0) * Cfg.CAMP_M)
	var reach = maxf(6.0, Kit.or_(d.get("attackRangeMeters"), 4.0) * Cfg.CAMP_M)
	var stop_d = shot_range * 0.9 if z.get("ranged") else reach
	var path = Nav.nav_aim(z, ctx.get("nav"), aim.x, aim.z, dt, step_, ctx.get("pathWalkable"))
	z.state = "chasing"
	z.navIdle = false
	z.losOK = true
	z.moving = aim.get("dist", NAN) > stop_d and path.get("reachable") != false
	if z.get("ranged"):
		z.aiming = not z.get("moving")
	if z.get("moving"):
		var ang = Nav.turn_toward(z, atan2(path.z - z.get("mesh").position.z, path.x - z.get("mesh").position.x), dt)
		z.mesh.position.x += cos(ang) * z.get("speed") * step_
		z.mesh.position.z += sin(ang) * z.get("speed") * step_
		z.get("mesh").look_to(z.get("mesh").position.x + cos(ang) * 10.0, z.get("mesh").position.y, z.get("mesh").position.z + sin(ang) * 10.0)
	else:
		z.get("mesh").look_to(aim.x, z.get("mesh").position.y, aim.z)
	var _p1 := V3.of(z.mesh.position)
	ctx.resolve.call(_p1, 3.5, 0.0)
	z.mesh.position = _p1.v()
	if not ctx.walkable.call(z.get("mesh").position.x, z.get("mesh").position.z, 3.0):
		if ctx.walkable.call(z.get("mesh").position.x, old_z, 3.0):
			z.mesh.position.z = old_z
		elif ctx.walkable.call(old_x, z.get("mesh").position.z, 3.0):
			z.mesh.position.x = old_x
		else:
			z.mesh.position.x = old_x
			z.mesh.position.z = old_z
	z.mesh.position.y = z.get("baseY")
	var now = Stage9World.stage9_structure_aim(kind, z.get("mesh").position.x, z.get("mesh").position.z)
	if z.get("ranged"):
		if z.get("fireCd", NAN) > 0.0:
			z.fireCd -= dt
		if not z.get("moving") and now.get("dist", NAN) <= shot_range and z.get("fireCd", NAN) <= 0.0:
			z.fireCd = z.get("fireDelaySec")
			Robots.fire_robot_bullet(z, now.x, 0.0, now.z, maxf(1.0, Kit.or_(d.get("shotDamage"), 8.0)))
	else:
		if z.get("attackCd", NAN) > 0.0:
			z.attackCd -= dt
		if not z.get("windT", NAN) > 0.0 and now.get("dist", NAN) <= reach and z.get("attackCd", NAN) <= 0.0:
			z.attackCd = Cfg.data.robot.clawCooldownSec
			z.windDur = Kit.or_(Cfg.data.robot.get("clawWindupSec"), 0.5)
			z.windT = z.get("windDur")
			z.windTarget = "structure"
			z.structureTarget = kind
			z.clawSide = -z.get("clawSide")
	return {}


static func update_stage9_fuel_defense(dt):
	if not state.get("armed"):
		return 1.0
	var d = cfg()
	state.waveT -= dt
	if state.get("waveT", NAN) <= 0.0:
		state.waveT = maxf(1.0, Kit.or_(d.get("waveIntervalSec"), 8.0))
		if stage9_saboteur_count() < maxf(1.0, Kit.or_(d.get("maxAlive"), 12.0)):
			spawn_wave()
	var repair_delay = maxf(0.0, Kit.nn(d.get("repairDelaySec"), 4.0))
	var repair = maxf(0.0, Kit.or_(d.get("repairPerSec"), 0.0))
	var restore = minf(1.0, maxf(0.05, Kit.nn(d.get("restoreFraction"), 0.3)))
	var down = false
	for kind in KINDS:
		var s = state[kind]
		s.hitT += dt
		if s.get("hitT", NAN) >= repair_delay and s.get("hp", NAN) < s.get("max", NAN):
			s.hp = minf(s.get("max"), s.get("hp") + repair * dt)
		if s.get("down") and s.get("hp", NAN) >= s.get("max") * restore:
			s.down = false
		if s.get("down"):
			down = true
	return -maxf(0.0, Kit.or_(d.get("drainPerSec"), 0.0)) if down else 1.0


static func stage9_structure_down(kind):
	return not (not Kit.g(Kit.at(state, kind), "down"))
