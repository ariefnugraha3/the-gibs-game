class_name GameStage5Station
extends "res://src/game/engine/scene_hooks.gd"

# port dari src/scenes/campaign/stages/stage5/station.js

const Barrels = preload("res://src/game/rules/entities/barrels.gd")
const CampCommon = preload("res://src/game/rules/scenes/campaign/utility/camp_common.gd")
const Cfg = preload("res://src/game/engine/cfg.gd")
const Coll = preload("res://src/game/engine/coll.gd")
const Crates = preload("res://src/game/rules/entities/crates.gd")
const Departure = preload("res://src/game/rules/scenes/campaign/cutscenes/stage5/departure.gd")
const Dom = preload("res://src/game/engine/dom.gd")
const Drops = preload("res://src/game/rules/entities/drops.gd")
const Fx = preload("res://src/game/engine/fx.gd")
const Inp = preload("res://src/game/engine/inp.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Mth = preload("res://src/game/rules/core/mth.gd")
const Palette = preload("res://src/game/engine/palette_.gd")
const Plr = preload("res://src/game/rules/entities/plr.gd")
const RepairMinigame = preload("res://src/game/rules/scenes/campaign/utility/repair_minigame.gd")
const Rig = preload("res://src/game/engine/rig.gd")
const Robots = preload("res://src/game/rules/entities/robots.gd")
const Sfx = preload("res://src/game/engine/sfx.gd")
const SignalTraceMinigame = preload("res://src/game/rules/scenes/campaign/utility/signal_trace_minigame.gd")
const SpawnRig = preload("res://src/game/rules/entities/spawn_rig.gd")
const St = preload("res://src/game/rules/core/st.gd")
const Stage5Runtime = preload("res://src/game/rules/scenes/campaign/stages/stage5/stage5_runtime.gd")
const Stage5World = preload("res://src/game/rules/scenes/campaign/stages/stage5/stage5_world.gd")
const V3 = preload("res://src/game/engine/v3.gd")

const DEPOT_SPOTS := [
	[8.0, 47.0], [12.0, 47.0], [17.0, 48.0], [23.0, 48.0], [27.0, 47.0], [9.0, 43.0], [12.0, 43.0],
	[18.0, 44.0], [26.0, 43.0], [10.0, 40.0], [18.0, 40.0], [23.0, 41.0], [27.0, 40.0], [11.0, 37.0],
	[16.0, 37.0], [21.0, 36.0], [27.0, 35.0], [9.0, 33.0], [17.0, 33.0], [23.0, 32.0], [11.0, 29.0],
	[18.0, 29.0], [27.0, 29.0], [13.0, 25.0], [26.0, 24.0], [15.0, 20.0],
]

static var repair_installed = null
static var repair_armed = null
static var hack_armed = null
static var hack_cd = null
static var discovered = null
static var platform_unlocked = null
static var depot_awake = null
static var flyby_sent = null
static var board_committed = null
static var board_hold_t = null
static var machine_hp = null
static var machine_alive = null
static var machine_hit_t = null
static var machine_clock = null
static var machine_next_at = null
static var machine_cycle = null
static var machine_batches = null
static var machine_spawned = null
static var machine_charge_pulse = null
static var machine_births = null
static var station_scene = null


static func _boot():
	repair_installed = 0.0
	repair_armed = true
	hack_armed = true
	hack_cd = 0.0
	discovered = false
	platform_unlocked = false
	depot_awake = false
	flyby_sent = false
	board_committed = false
	board_hold_t = 0.0
	machine_hp = 0.0
	machine_alive = true
	machine_hit_t = 0.0
	machine_clock = 0.0
	machine_next_at = 0.0
	machine_cycle = null
	machine_batches = 0.0
	machine_spawned = 0.0
	machine_charge_pulse = 0.0
	machine_births = []
	station_scene = GameStage5Station.new()


func _init():
	_hk = {id = true, enter = true, exit = true, update_mode = true, player_collide = true, ground_height = true, bullet_blocked = true, blast_blocked = true, grenade_collide = true, robot_ai = true, clamp_robot = true, clamp_drop_pos = true, hud_status = true, radar_landmarks = true}


static func reset_station():
	repair_installed = 0.0
	repair_armed = true
	hack_armed = true
	hack_cd = 0.0
	discovered = false
	platform_unlocked = false
	depot_awake = false
	flyby_sent = false
	board_committed = false
	board_hold_t = 0.0
	var m = Cfg.data.campaign.stage5.spawnMachine
	machine_hp = SpawnRig.spawn_machine_hp()
	machine_alive = true
	machine_hit_t = 0.0
	machine_clock = 0.0
	machine_next_at = m.get("batchSec")
	machine_cycle = null
	machine_batches = 0.0
	machine_spawned = 0.0
	machine_charge_pulse = 0.0
	machine_births = []


static func spawn_clear(x, z, r = 2.0):
	if not Stage5World.stage5_walk(x, z, r):
		return false
	St._v3 = Vector3(x, 0.0, z)
	var _p1 := V3.of(St._v3)
	Stage5World.resolve(_p1, r, 0.0)
	St._v3 = _p1.v()
	return Kit.hypot(St._v3.x - x, St._v3.z - z) < 0.01


static func s5_depot_counts():
	var c = Cfg.data.campaign.stage5.encounters.depot
	var n = CampCommon.scale_spawn_counts([Kit.i32(c.get("C")), Kit.i32(c.get("B")), Kit.i32(c.get("A"))], 5.0)
	return {C = n[0], B = n[1], A = n[2]}


static func spawn_depot():
	var c = s5_depot_counts()
	var k = 0.0
	for cls in ["C", "B", "A"]:
		var i = 0.0
		while i < Kit.i32(c[cls]):
			var p = DEPOT_SPOTS[fmod(k, DEPOT_SPOTS.size())]
			var w = Stage5World.cell_pos(p[0], p[1])
			var x = w.x
			var z = w.z
			for t in 6:
				var jx = w.x + Mth.rand(-3.0, 3.0)
				var jz = w.z + Mth.rand(-3.0, 3.0)
				if spawn_clear(jx, jz):
					x = jx
					z = jz
					break
			Stage5Runtime.spawn_one(cls, x, z, "depot", false)
			i += 1.0
			k += 1.0


static func place_supplies():
	for p in Stage5World.SUPPLY_POINTS:
		if p.get("type") == "ammo":
			Drops.spawn_ammo_drop(p.x, p.z, p.get("weapon"), 1000000000.0)
		else:
			Drops.spawn_medkit_drop(p.x, p.z, 1000000000.0)


static func place_crates():
	for p in Stage5World.CRATE_POINTS:
		Crates.spawn_crate(p.x, p.z, 0.0)


static func place_barrels():
	for p in Stage5World.BARREL_POINTS:
		Barrels.spawn_barrel(p.x, p.z, 0.0)


static func finish_opening():
	Stage5Runtime.cleanup_cine(Cfg.data.campaign.stage5.fadeSec)
	Stage5Runtime.set_phase("clearDepot")
	Dom.show_stage_msg("SECURE THE STATION — FIND THE C1 ACCESS COMPUTER", 4200.0)


static func start_opening():
	Inp.release_inputs()
	St.set_cinematic_active(true)
	Dom.set_cine_bars(true)
	Dom.set_cine_fade(0.0, 0.0)
	Stage5Runtime.set_cine({kind = "opening", t = 0.0, fading = false, dialogueStarted = false})
	Dom.show_cutscene_skip(finish_opening)
	var hall = Stage5World.cell_pos(15.0, 31.0)
	Rig.set_cine_focus(hall.x, hall.z, true)


static func update_opening_cine(dt):
	if not Stage5Runtime.cine:
		return
	Stage5Runtime.cine.t += dt
	var c = Cfg.data.campaign.stage5
	Stage5Runtime.cine_cam.x = -150.0 + minf(1.0, Stage5Runtime.cine.get("t") / 5.0) * 45.0
	Stage5Runtime.cine_cam.y = 145.0 - minf(1.0, Stage5Runtime.cine.get("t") / 5.0) * 18.0
	Stage5Runtime.cine_cam.z = 155.0 - minf(1.0, Stage5Runtime.cine.get("t") / 5.0) * 30.0
	if not Stage5Runtime.cine.get("dialogueStarted") and Stage5Runtime.cine.get("t", NAN) >= maxf(0.0, Kit.or_(c.get("openingDialogueDelaySec"), 0.0)):
		Stage5Runtime.cine.dialogueStarted = true
		Stage5Runtime.queue_dialogue("opening")
	if not Stage5Runtime.cine.get("fading") and Stage5Runtime.cine.get("dialogueStarted") and Stage5Runtime.cine.get("t", NAN) >= c.get("openingMinSec", NAN) and Stage5Runtime.dialogue_idle():
		Stage5Runtime.cine.fading = true
		Stage5Runtime.cine.fadeT = 0.0
		Dom.set_cine_fade(1.0, c.get("fadeSec"))
	if Stage5Runtime.cine.get("fading"):
		Stage5Runtime.cine.fadeT += dt
		if Stage5Runtime.cine.get("fadeT", NAN) >= c.get("fadeSec", NAN):
			finish_opening()


static func wake_depot_robots():
	if depot_awake:
		return
	depot_awake = true
	for z in St.robots:
		if z.get("stage") == 5.0 and z.get("encounter") == "depot":
			z.state = "chasing"
			z.moving = false
			z.aiming = false
	Dom.show_stage_msg("SAFE DOOR OPEN — HOSTILE UNITS ARE ENTERING THE SAFE AREA", 3400.0)


static func random_machine_class():
	var mix = Cfg.data.campaign.stage5.spawnMachine.classMix
	var c = maxf(0.0, Kit.or_(mix.get("C"), 0.0))
	var b = maxf(0.0, Kit.or_(mix.get("B"), 0.0))
	var a = maxf(0.0, Kit.or_(mix.get("A"), 0.0))
	var total = c + b + a
	if not total > 0.0:
		return "C"
	var roll = Kit.rnd() * total
	return "C" if roll < c else "B" if roll < c + b else "A"


static func machine_bullet_hits():
	if not machine_alive or not depot_awake:
		return
	var m = Cfg.data.campaign.stage5.spawnMachine
	var r2 = m.get("hitRadius") * m.get("hitRadius")
	for j in range(St.bullets.size() - 1, -1, -1):
		var b = St.bullets[j]
		var bx = b.get("mesh").position.x
		var bz = b.get("mesh").position.z
		if Mth.seg_point_dist2(b.get("px"), 0.0, b.get("pz"), bx, 0.0, bz, Stage5World.S5_SPAWN_MACHINE.x, 0.0, Stage5World.S5_SPAWN_MACHINE.z) >= r2:
			continue
		if b.get("explosive"):
			Robots.queue_boom(bx, b.get("mesh").position.y, bz, b.get("explodeR"), false, 0.0, b.get("damage"), b.get("boomSfx"))
			machine_hp -= b.get("damage") if b.get("damage") != null else Cfg.data.grenade.damage
		else:
			machine_hp -= (b.get("damage") if b.get("damage") != null else Cfg.data.weapons.bulletDamage) * Kit.or_(St.player.get("dmgMul"), 1.0)
			St.stats.hits += 1.0
			Fx.spawn_blood_burst(bx, 12.0 + Kit.rnd() * 6.0, bz, b.get("dir").x, b.get("dir").z, 3.0, 0.65, 1.6, 0xffb24a)
		machine_hit_t = 1.0
		Rig.scene.remove(b.get("mesh"))
		St.bullets.remove_at(j)


static func destroy_spawn_machine():
	if not machine_alive:
		return
	machine_alive = false
	machine_hp = 0.0
	machine_cycle = null
	Stage5World.kill_station_spawn_machine()
	SpawnRig.spawn_machine_wreck_fx(Stage5World.S5_SPAWN_MACHINE.x, Stage5World.S5_SPAWN_MACHINE.z)
	Dom.show_stage_msg("ROBOT FACTORY DESTROYED — ELIMINATE THE REMAINING UNITS", 4200.0)


static func spawn_machine_birth(slot):
	var target = Stage5World.S5_MACHINE_SPAWNS[fmod(slot, Stage5World.S5_MACHINE_SPAWNS.size())]
	var start = {x = Stage5World.S5_SPAWN_MACHINE.x - 12.0, z = target.z}
	var z = Stage5Runtime.spawn_one(random_machine_class(), start.x, start.z, "factory", false)
	var base = Kit.or_(z.get("scl"), 1.0)
	z.state = "idle"
	z.machineBirth = true
	z.moving = false
	z.aiming = false
	z.mesh.scale = Vector3(base * 0.05, base * 0.025, base * 0.05)
	z.mesh.rotation.y = -PI / 2.0
	machine_births.append({z = z, t = 0.0, base = base, start = start, target = target})
	machine_spawned += 1.0
	Fx.spawn_ground_puff(start.x, start.z, Palette.PAL.tech, 12.0, 1.2)
	Fx.spawn_blood_burst(start.x, 9.0, start.z, -1.0, 0.0, 12.0, 1.1, 2.7, Palette.PAL.tech)
	Sfx.play_sfx(Sfx.sfx_robot_spawn, 0.72)
	Rig.add_cam_shake(2.8)


static func start_machine_cycle():
	var m = Cfg.data.campaign.stage5.spawnMachine
	machine_cycle = {t = 0.0, launched = 0.0}
	machine_batches += 1.0
	machine_charge_pulse = 0.0
	machine_next_at += m.get("batchSec")
	Sfx.play_sfx(Sfx.sfx_fabricator_deploy, 0.42, 1.15)
	Dom.show_stage_msg("FACTORY CHARGING — %s HOSTILES IN FABRICATION" % [Kit.s(m.get("batchCount"))], 2600.0)
	Rig.add_cam_shake(1.2)


static func update_machine_births(dt):
	var sec = Cfg.data.campaign.stage5.spawnMachine.birthSec
	for i in range(machine_births.size() - 1, -1, -1):
		var b = machine_births[i]
		if Kit.index_of(St.robots, b.z) < 0.0 or b.z.get("hp", NAN) <= 0.0:
			b.z.mesh.scale = Vector3.ONE * b.get("base")
			b.z.machineBirth = false
			machine_births.remove_at(i)
			continue
		b.t += dt
		var k = minf(1.0, float(b.get("t")) / sec)
		var print_k = minf(1.0, k / 0.62)
		var print_ease = print_k * print_k * (3.0 - 2.0 * print_k)
		var eject_k = maxf(0.0, minf(1.0, (k - 0.36) / 0.64))
		var eject_ease = 1.0 - (1.0 - eject_k) * (1.0 - eject_k)
		b.z.mesh.position.x = b.get("start").x + (b.get("target").x - b.get("start").x) * eject_ease
		b.z.mesh.position.z = b.get("start").z + (b.get("target").z - b.get("start").z) * eject_ease
		b.z.mesh.position.y = sin(eject_k * PI) * 4.2
		b.z.mesh.scale = Vector3(b.get("base") * (0.05 + print_ease * 0.95), b.get("base") * (0.025 + print_ease * 0.975), b.get("base") * (0.05 + print_ease * 0.95))
		b.z.mesh.rotation.y = -PI / 2.0 + (1.0 - eject_ease) * sin(b.get("t") * 9.0) * 0.18
		if k >= 1.0:
			b.z.mesh.position = Vector3(b.get("target").x, 0.0, b.get("target").z)
			b.z.mesh.scale = Vector3.ONE * b.get("base")
			b.z.machineBirth = false
			b.z.state = "chasing"
			b.z.moving = false
			b.z.aiming = false
			Fx.spawn_ground_puff(b.get("target").x, b.get("target").z, Palette.PAL.techDim, 8.0, 0.7)
			machine_births.remove_at(i)


static func update_spawn_machine_combat(dt):
	var m = Cfg.data.campaign.stage5.spawnMachine
	if machine_hit_t > 0.0:
		machine_hit_t = maxf(0.0, machine_hit_t - dt * 5.0)
	machine_bullet_hits()
	if machine_alive and machine_hp <= 0.0:
		destroy_spawn_machine()
	if depot_awake and machine_alive:
		machine_clock += dt
		if machine_cycle == null and machine_clock >= machine_next_at - m.get("chargeSec"):
			start_machine_cycle()
		if machine_cycle != null:
			machine_cycle.t += dt
			machine_charge_pulse -= dt
			if machine_charge_pulse <= 0.0 and machine_cycle.get("t", NAN) < m.get("chargeSec", NAN):
				machine_charge_pulse = 0.28
				var p = Stage5World.S5_MACHINE_SPAWNS[1]
				Fx.spawn_ground_puff(p.x + 10.0, p.z, Palette.PAL.amber, 5.0 + machine_cycle.get("t") * 2.5, 5.0)
			while machine_cycle.get("launched", NAN) < m.get("batchCount", NAN) and machine_cycle.get("t", NAN) >= m.get("chargeSec") + machine_cycle.get("launched") * m.get("birthGapSec"):
				var _v1 = machine_cycle.get("launched")
				machine_cycle.launched += 1.0
				spawn_machine_birth(_v1)
			if machine_cycle.get("launched", NAN) >= m.get("batchCount", NAN) and machine_cycle.get("t", NAN) >= m.get("chargeSec") + (m.get("batchCount") - 1.0) * m.get("birthGapSec") + 0.15:
				machine_cycle = null
	update_machine_births(dt)
	Stage5World.update_station_spawn_machine(dt, (machine_alive if depot_awake else false), machine_hit_t)
	if Kit.g(Stage5World.station_spawn_machine, "hatchFrame"):
		var surge = sin(minf(1.0, float(machine_cycle.get("t")) / m.get("chargeSec")) * PI / 2.0) if machine_cycle != null and machine_cycle.get("t", NAN) < m.get("chargeSec", NAN) else 0.0
		Stage5World.station_spawn_machine.hatchFrame.scale = Vector3.ONE * (1.0 + surge * 0.13)


static func begin_repair():
	Stage5Runtime.set_phase("repairing")
	Stage5World.repair_marker.visible = false
	Plr.clear_move_target()
	St.keys.d = false
	St.keys.s = St.keys.get("d")
	St.keys.a = St.keys.get("s")
	St.keys.w = St.keys.get("a")
	var _fn1 = func():
		repair_installed = RepairMinigame.ADVANCED_REPAIR_PARTS.size()
		Stage5Runtime.set_phase("board")
		Stage5World.lit_screen(Stage5World.generator_screen, Palette.EMISSIVE_MAX * 0.75)
		Stage5World.board_marker.visible = true
		Stage5Runtime.queue_dialogue("powerBack")
		Stage5Runtime.queue_dialogue("routeReady")
		Stage5Runtime.queue_dialogue("letsMove")
		Sfx.play_sfx(Sfx.sfx_generator_start, 0.72)
		Dom.show_stage_msg("AUXILIARY POWER RESTORED — BOARD THE TRAIN", 4500.0)
	var _fn2 = func(_a0 = null):
		Stage5Runtime.set_phase("repair")
		Stage5World.repair_marker.visible = true
		Dom.show_stage_msg("REPAIR ABORTED - %s/%s STEPS COMPLETE" % [Kit.s(repair_installed), Kit.s(RepairMinigame.ADVANCED_REPAIR_PARTS.size())], 3600.0)
	RepairMinigame.begin_repair_minigame({
		head = "AUXILIARY GENERATOR", parts = RepairMinigame.ADVANCED_REPAIR_PARTS,
		startIndex = repair_installed, onProgress = func(k = null): repair_installed = k, onSuccess = _fn1,
		onFail = _fn2,
	})


static func hack_alarm():
	var h = Cfg.data.campaign.hack
	hack_cd = h.get("alarmCooldownSec")
	CampCommon.spawn_alarm_horde(5.0, {
		count = h.get("alarmHordeCount"), walkable = Stage5World.hall_spawn_walk,
		resolve = Stage5World.resolve, scratch = St._v3, minUnits = h.get("alarmSpawnMinUnits"),
		maxUnits = h.get("alarmSpawnMaxUnits"), cls = "C",
		fallbackSpots = [[10.0, 43.0], [15.0, 35.0], [21.0, 25.0]],
		cellFn = func(c = null, r = null): return Stage5World.cell_pos(c, r),
	})
	Dom.show_stage_msg("ALARM TRIGGERED — CLEAR THE HUNTER SQUAD; TERMINAL REBOOTS IN %ss" % [Kit.s(floorf(hack_cd + 0.5))], 5000.0)


static func begin_hack():
	Stage5World.terminal_marker.visible = false
	Plr.clear_move_target()
	St.keys.d = false
	St.keys.s = St.keys.get("d")
	St.keys.a = St.keys.get("s")
	St.keys.w = St.keys.get("a")
	var _fn1 = func():
		Stage5Runtime.set_phase("repair")
		platform_unlocked = true
		Stage5World.repair_marker.visible = true
		Stage5World.lit_screen(Stage5World.terminal_screen, Palette.EMISSIVE_MAX * 0.65)
		var door = Stage5World.platform_door()
		if door:
			door.target = 1.0
		Dom.show_stage_msg("PLATFORM ACCESS UNLOCKED — REPAIR GENERATOR C2", 4400.0)
		Sfx.play_sfx(Sfx.sfx_purchase, 0.55)
	var _fn2 = func(reason = null):
		Stage5Runtime.set_phase("hack")
		hack_armed = false
		if reason == "fail":
			hack_alarm()
		else:
			Stage5World.terminal_marker.visible = true
			Dom.show_stage_msg("BREACH ABORTED — STEP AWAY, THEN TRY AGAIN", 3200.0)
	SignalTraceMinigame.begin_signal_trace_minigame({
		head = "C1 PLATFORM ACCESS", sub = "Capture every encrypted carrier to override station security.",
		onSuccess = _fn1, onFail = _fn2,
	})


func id():
	return "campaign-5-station"


func enter(_a0 = null):
	spawn_depot()
	place_supplies()
	place_crates()
	place_barrels()
	start_opening()


func exit():
	Sfx.stop_ambient_loop("s5_fab")
	Sfx.stop_ambient_loop("s5_gen")
	Barrels.reset_barrels()


func update_mode(dt = null, _a1 = null):
	if Stage5Runtime.phase == "opening":
		update_opening_cine(dt)
	Stage5World.update_station_occluders(dt)
	Stage5World.update_station_doors(dt, platform_unlocked, depot_awake)
	Stage5Runtime.update_enemy_train(dt)
	Stage5World.pulse_markers()
	Stage5World.update_landmarks(dt, repair_installed >= RepairMinigame.ADVANCED_REPAIR_PARTS.size(), platform_unlocked)
	var fab_v := Sfx.proximity_vol(Stage5World.S5_SPAWN_MACHINE.x, Stage5World.S5_SPAWN_MACHINE.z, 260.0, 0.38) if depot_awake and machine_alive else 0.0
	Sfx.set_ambient_loop("s5_fab", Sfx.sfx_fabricator_hum, fab_v)
	var gen_v := Sfx.proximity_vol(Stage5World.S5_GENERATOR.x, Stage5World.S5_GENERATOR.z, 240.0, 0.40) if repair_installed >= RepairMinigame.ADVANCED_REPAIR_PARTS.size() else 0.0
	Sfx.set_ambient_loop("s5_gen", Sfx.sfx_generator_hum, gen_v)
	if hack_cd > 0.0:
		hack_cd = maxf(0.0, hack_cd - dt)
	if Stage5Runtime.phase == "clearDepot":
		var exit_door = Stage5World.safe_door()
		if not depot_awake and exit_door and (exit_door.get("target", NAN) > 0.0 or exit_door.get("open", NAN) > 0.0):
			wake_depot_robots()
		update_spawn_machine_combat(dt)
		if not discovered and Rig.camera.position.z < Stage5World.cell_pos(15.0, 25.0).z:
			discovered = true
			Stage5Runtime.queue_dialogue("discoverTrain")
			Stage5Runtime.queue_dialogue("powerDead")
		if not machine_alive and CampCommon.count_stage_robots(5.0) == 0.0:
			Stage5Runtime.set_phase("hack")
			Stage5World.terminal_marker.visible = true
			Stage5Runtime.queue_dialogue("discoverTrain")
			Stage5Runtime.queue_dialogue("powerDead")
			if not flyby_sent and Stage5Runtime.send_enemy_flyby():
				flyby_sent = true
				Stage5Runtime.queue_dialogue("enemyTrainFlyby")
			Dom.show_stage_msg("STATION SECURED — HACK COMPUTER C1", 4200.0)
	elif Stage5Runtime.phase == "hack":
		var near = Kit.hypot(Rig.camera.position.x - Stage5World.S5_TERMINAL.x, Rig.camera.position.z - Stage5World.S5_TERMINAL.z) < Cfg.data.campaign.stage5.terminalRange
		if not near:
			hack_armed = true
		elif hack_armed and hack_cd <= 0.0 and CampCommon.count_stage_robots(5.0) == 0.0:
			hack_armed = false
			begin_hack()
		Stage5World.terminal_marker.visible = hack_cd <= 0.0 and CampCommon.count_stage_robots(5.0) == 0.0
	elif Stage5Runtime.phase == "repair":
		Stage5World.repair_marker.visible = true
		var near = Kit.hypot(Rig.camera.position.x - Stage5World.S5_GENERATOR.x, Rig.camera.position.z - Stage5World.S5_GENERATOR.z) < Cfg.data.campaign.stage5.repairRange
		if not near:
			repair_armed = true
		elif repair_armed:
			repair_armed = false
			begin_repair()
	elif Stage5Runtime.phase == "board":
		if not board_committed and Kit.hypot(Rig.camera.position.x - Stage5World.S5_BOARD.x, Rig.camera.position.z - Stage5World.S5_BOARD.z) < Cfg.data.campaign.stage5.boardRange:
			board_committed = true
			board_hold_t = 0.0
			Inp.release_inputs()
			Plr.clear_move_target()
			St.keys.d = false
			St.keys.s = St.keys.get("d")
			St.keys.a = St.keys.get("s")
			St.keys.w = St.keys.get("a")
			St.set_cinematic_active(true)
			Dom.set_cine_bars(true)
			Stage5World.board_marker.visible = false
		if board_committed:
			if not Stage5Runtime.dialogue_idle():
				board_hold_t = 0.0
			else:
				board_hold_t += dt
				if board_hold_t >= Kit.nn(Cfg.data.campaign.stage5.get("departureDelaySec"), 3.0):
					Stage5Runtime.enter_sub(Departure.departure_scene)
	if Stage5Runtime.phase != "clearDepot":
		update_spawn_machine_combat(dt)


func player_collide(pos = null, old_x = null, old_z = null, feet_y = null):
	Coll.slide_walk(Stage5World.player_station_walk, pos, old_x, old_z, St.player.get("radius"))
	Stage5World.resolve(pos, St.player.get("radius"), feet_y)
	Crates.resolve_crate_block(pos, St.player.get("radius"))
	Barrels.resolve_barrel_block(pos, St.player.get("radius"))
	Coll.slide_walk(Stage5World.player_station_walk, pos, old_x, old_z, St.player.get("radius"))


func ground_height(x = null, z = null, feet_y = null):
	return Stage5World.stage5_ground_height(x, z, feet_y)


func bullet_blocked(_a0 = null):
	return Stage5Runtime.bullet_blocked(_a0)


func blast_blocked(_a0 = null, _a1 = null, _a2 = null, _a3 = null, _a4 = null):
	return Stage5Runtime.blast_blocked(_a0, _a1, _a2, _a3, _a4)


func grenade_collide(g = null, old_x = null, old_z = null):
	if not Stage5World.player_station_walk(g.get("mesh").position.x, g.get("mesh").position.z, 2.0):
		g.mesh.position.x = old_x
		g.mesh.position.z = old_z
		g.vx = -g.get("vx") * 0.4
		g.vz = -g.get("vz") * 0.4
	var _p1 := V3.of(g.mesh.position)
	Stage5World.resolve(_p1, 2.0, 0.0)
	g.mesh.position = _p1.v()


func robot_ai(z = null, dt = null, step_ = null):
	if z.get("machineBirth"):
		z.state = "idle"
		z.moving = false
		z.aiming = false
		return {}
	if z.get("encounter") == "depot" and not depot_awake:
		z.state = "idle"
		z.moving = false
		z.aiming = false
		return {}
	return CampCommon.campaign_robot_ai(z, dt, step_, {
		walkable = Stage5World.robot_station_walk, resolve = Stage5World.resolve, nav = Stage5World.nav_grid,
		los = func(x0 = null, z0 = null, x1 = null, z1 = null): return not Stage5World.stage5_seg_hits_wall(x0, z0, x1, z1) and not Stage5World.station_door_blocks(x0, z0, x1, z1),
		pathWalkable = Stage5World.station_extra(),
	})


func clamp_robot(z = null, old_x = null, old_z = null):
	CampCommon.campaign_clamp_robot(z, old_x, old_z, {walkable = Stage5World.robot_station_walk, resolve = Stage5World.resolve})


func clamp_drop_pos(x = null, z = null):
	if Stage5World.player_station_walk(x, z, 2.0):
		return [x, z]
	var edge_z = Stage5World.cell_pos(1.0, 10.0).z
	if z < edge_z and Stage5World.player_station_walk(x, edge_z, 2.0):
		return [x, edge_z]
	return [Stage5World.S5_START.x, Stage5World.S5_START.z]


func hud_status():
	if Stage5Runtime.phase == "opening":
		return "Find the train to Bandung"
	if Stage5Runtime.phase == "clearDepot" and not depot_awake:
		return "Leave the safe area when ready"
	if Stage5Runtime.phase == "clearDepot":
		return "Destroy the robot factory" if machine_alive else "Secure the station"
	if Stage5Runtime.phase == "repair" or Stage5Runtime.phase == "repairing":
		return "Restore the generator"
	if Stage5Runtime.phase == "hack":
		if CampCommon.count_stage_robots(5.0) > 0.0:
			return "Clear the alarm squad"
		if hack_cd > 0.0:
			return "Wait for the access computer to reboot"
		return "Trace the access signal"
	if board_committed:
		return "Stay aboard for departure"
	return "Board the train"


func radar_landmarks(plot = null):
	var p = null
	if Stage5Runtime.phase == "clearDepot" and machine_alive:
		p = Stage5World.S5_SPAWN_MACHINE
	elif Stage5Runtime.phase == "repair" or Stage5Runtime.phase == "repairing":
		p = Stage5World.S5_GENERATOR
	elif Stage5Runtime.phase == "hack":
		p = Stage5World.S5_TERMINAL
	elif Stage5Runtime.phase == "board":
		p = Stage5World.S5_BOARD
	if p != null:
		plot.call(p.x - Rig.camera.position.x, p.z - Rig.camera.position.z, "#ffb03b", 5.0, true)
