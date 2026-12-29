class_name GameStage6Arrival
extends "res://src/game/engine/scene_hooks.gd"

# port dari src/scenes/campaign/stages/stage6/arrival.js

const CampCommon = preload("res://src/game/rules/scenes/campaign/utility/camp_common.gd")
const Cfg = preload("res://src/game/engine/cfg.gd")
const Coll = preload("res://src/game/engine/coll.gd")
const Crates = preload("res://src/game/rules/entities/crates.gd")
const Dom = preload("res://src/game/engine/dom.gd")
const Drops = preload("res://src/game/rules/entities/drops.gd")
const Inp = preload("res://src/game/engine/inp.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Lighting = preload("res://src/game/engine/lighting.gd")
const Plr = preload("res://src/game/rules/entities/plr.gd")
const RepairMinigame = preload("res://src/game/rules/scenes/campaign/utility/repair_minigame.gd")
const Rig = preload("res://src/game/engine/rig.gd")
const Sfx = preload("res://src/game/engine/sfx.gd")
const St = preload("res://src/game/rules/core/st.gd")
const Stage6Hq = preload("res://src/game/rules/scenes/campaign/stages/stage6/stage6_hq.gd")
const Stage6Runtime = preload("res://src/game/rules/scenes/campaign/stages/stage6/stage6_runtime.gd")
const Stage6World = preload("res://src/game/rules/scenes/campaign/stages/stage6/stage6_world.gd")
const V3 = preload("res://src/game/engine/v3.gd")
const WorldReg = preload("res://src/game/engine/world_reg.gd")

static var key_rack = null
static var has_key = null
static var rack_searched = null
static var rack_progress = null
static var generator_online = null
static var generator_step = null
static var generator_armed = null
static var interaction_kind = null
static var hall_awake = null
static var hall_spawned = null
static var grid_spawned = null
static var exfil_spawned = null
static var entered_supply = null
static var entered_hall = null
static var chapter_done = null
static var elapsed = null
static var machine_t = null
static var exit_warn_armed = null
static var arrival_scene = null


static func _boot():
	key_rack = 0.0
	has_key = false
	rack_searched = [false, false, false]
	rack_progress = [0.0, 0.0, 0.0]
	generator_online = [false, false, false]
	generator_step = [0.0, 0.0, 0.0]
	generator_armed = [true, true, true]
	interaction_kind = ""
	hall_awake = false
	hall_spawned = false
	grid_spawned = false
	exfil_spawned = false
	entered_supply = false
	entered_hall = false
	chapter_done = false
	elapsed = 0.0
	machine_t = 0.0
	exit_warn_armed = true
	arrival_scene = GameStage6Arrival.new()


func _init():
	_hk = {id = true, enter = true, exit = true, update_mode = true, player_collide = true, ground_height = true, cam_offset = true, bullet_blocked = true, blast_blocked = true, grenade_collide = true, robot_ai = true, clamp_robot = true, clamp_drop_pos = true, hud_status = true, radar_landmarks = true}


static func c6():
	return Cfg.data.campaign.stage6


static func reset_arrival():
	key_rack = 0.0
	has_key = false
	rack_searched = [false, false, false]
	rack_progress = [0.0, 0.0, 0.0]
	generator_online = [false, false, false]
	generator_step = [0.0, 0.0, 0.0]
	generator_armed = [true, true, true]
	interaction_kind = ""
	hall_awake = false
	hall_spawned = false
	grid_spawned = false
	exfil_spawned = false
	entered_supply = false
	entered_hall = false
	chapter_done = false
	elapsed = 0.0
	machine_t = 0.0
	exit_warn_armed = true


static func online_count():
	return generator_online.reduce(func(n, v): return n + (1.0 if v else 0.0), 0.0)


static func required_generators():
	return minf(Stage6World.GENERATOR_POINTS.size(), maxf(1.0, Kit.i32(Kit.nn(c6().get("requiredGenerators"), 2.0))))


static func machines_alive():
	return Stage6World.stage6_machines().reduce(func(n, m): return n + (1.0 if m.get("alive") else 0.0), 0.0)


static func encounter_points(name_):
	var _fn1 = func(_p1):
		var c = _p1[0]
		var r = _p1[1]
		return Stage6World.cell_pos(c, r)
	return Stage6World.ENCOUNTER_POINTS[name_].map(_fn1)


static func hide_interaction():
	interaction_kind = ""
	Dom.hide_download_bar()


static func near(p, range_):
	return Kit.hypot(Rig.camera.position.x - p.x, Rig.camera.position.z - p.z) < range_


static func sync_markers():
	var racks = Kit.map_i(Stage6World.RACK_POINTS, func(_u, i): return Stage6Runtime.phase == "findKey" and not has_key and not Kit.at(rack_searched, i))
	var repairs = Kit.map_i(Stage6World.GENERATOR_POINTS, func(_u, i): return Stage6Runtime.phase == "powerGrid" and not Kit.at(generator_online, i))
	Stage6World.set_markers({racks = racks, repairs = repairs, finish = Stage6Runtime.phase == "exfil" and machines_alive() == 0.0})


static func place_supplies():
	for p in Stage6World.SUPPLY_POINTS:
		if p.get("type") == "ammo":
			Drops.spawn_ammo_drop(p.x, p.z, p.get("weapon"), 1000000000.0)
		else:
			Drops.spawn_medkit_drop(p.x, p.z, 1000000000.0)


static func place_crates():
	for p in Stage6World.CRATE_POINTS:
		Crates.spawn_crate(p.x, p.z, 0.0)


static func finish_opening():
	Stage6Runtime.cleanup_cine(c6().get("fadeSec"))
	Stage6Runtime.set_phase("stockUp")
	Dom.show_stage_msg("GEAR UP IN THE SUPPLY ROOM", 4200.0)
	sync_markers()


static func start_opening():
	Inp.release_inputs()
	Plr.clear_move_target()
	St.keys.d = false
	St.keys.s = St.keys.get("d")
	St.keys.a = St.keys.get("s")
	St.keys.w = St.keys.get("a")
	St.set_cinematic_active(true)
	Dom.set_cine_bars(true)
	Stage6Runtime.set_cine({kind = "opening", t = 0.0, dialogueStarted = false, fading = false, fadeT = 0.0})
	Stage6Runtime.cine_cam.x = -104.0
	Stage6Runtime.cine_cam.y = 92.0
	Stage6Runtime.cine_cam.z = 112.0
	Rig.set_cine_focus(Stage6World.S6_START.x - Stage6World.CELL * 2.0, Stage6World.S6_START.z - Stage6World.CELL, true)
	Dom.show_cutscene_skip(finish_opening)


static func update_opening_cine(dt):
	if not Stage6Runtime.cine:
		return
	var c = c6()
	Stage6Runtime.cine.t += dt
	var k = minf(1.0, Stage6Runtime.cine.get("t") / maxf(1.0, c.get("openingMinSec")))
	Stage6Runtime.cine_cam.x = -104.0 + 27.0 * k
	Stage6Runtime.cine_cam.y = 92.0 + 18.0 * k
	Stage6Runtime.cine_cam.z = 112.0 - 25.0 * k
	Rig.set_cine_focus(Stage6World.S6_START.x - Stage6World.CELL * (2.0 + k * 3.0), Stage6World.S6_START.z - Stage6World.CELL * (1.0 + k * 2.0), true)
	if not Stage6Runtime.cine.get("dialogueStarted") and Stage6Runtime.cine.get("t", NAN) >= c.get("openingDialogueDelaySec", NAN):
		Stage6Runtime.cine.dialogueStarted = true
		Stage6Runtime.queue_dialogue("arrivalSystem")
		Stage6Runtime.queue_dialogue("arrivalCommand")
		Stage6Runtime.queue_dialogue("arrivalGibran")
	if not Stage6Runtime.cine.get("fading") and Stage6Runtime.cine.get("dialogueStarted") and Stage6Runtime.cine.get("t", NAN) >= c.get("openingMinSec", NAN) and Stage6Runtime.dialogue_idle():
		Stage6Runtime.cine.fading = true
		Stage6Runtime.cine.fadeT = 0.0
		Dom.set_cine_fade(1.0, c.get("fadeSec"))
	if Stage6Runtime.cine.get("fading"):
		Stage6Runtime.cine.fadeT += dt
		if Stage6Runtime.cine.get("fadeT", NAN) >= c.get("fadeSec", NAN):
			finish_opening()


static func update_racks(dt):
	var c = c6()
	var active = -1.0
	for i in Stage6World.RACK_POINTS.size():
		if not Kit.at(rack_searched, i) and near(Stage6World.RACK_POINTS[i].get("stand"), c.get("rackRange")):
			active = i
			break
	for i in rack_progress.size():
		if i != active:
			rack_progress[i] = 0.0
	if active < 0.0:
		if interaction_kind.begins_with("rack"):
			hide_interaction()
		return
	var ik = "rack-%s" % [Kit.s(active)]
	if interaction_kind != ik:
		interaction_kind = ik
		Dom.show_download_bar("SEARCHING SUPPLY RACK")
	rack_progress[active] = minf(c.get("rackSearchSec"), rack_progress[active] + dt)
	Dom.set_download_progress(rack_progress[active] / maxf(0.01, c.get("rackSearchSec")))
	if rack_progress[active] < c.get("rackSearchSec", NAN):
		return
	rack_searched[active] = true
	hide_interaction()
	if active != key_rack:
		Stage6World.set_rack_searched(active, false)
		Dom.show_stage_msg("RACK EMPTY", 2200.0)
		sync_markers()
		return
	has_key = true
	Stage6World.set_rack_searched(active, true)
	Stage6World.activate_sparks(Stage6World.RACK_POINTS[active], 1.4)
	Stage6Runtime.queue_dialogue("keyFound")
	unlock_grid_door()


static func unlock_grid_door():
	var grid = Stage6World.door_of("grid")
	if grid:
		grid.locked = false
	Stage6Runtime.set_phase("powerGrid")
	if not grid_spawned:
		grid_spawned = true
		Stage6Runtime.spawn_encounter(encounter_points("grid"), "grid", c6().get("encounters").get("grid"), true)
	Stage6Runtime.queue_dialogue("gridOpen")
	Dom.show_stage_msg("SERVICE DOOR UNLOCKED — RESTORE %s GENERATORS" % [Kit.s(required_generators())], 4300.0)
	sync_markers()


static func generator_restored(i):
	generator_step[i] = RepairMinigame.ADVANCED_REPAIR_PARTS.size()
	generator_online[i] = true
	Stage6World.set_generator_online(i, true)
	Stage6World.activate_sparks(Stage6World.GENERATOR_POINTS[i], 2.2)
	if online_count() == 1.0:
		Stage6Runtime.queue_dialogue("generatorFirst")
	if online_count() < required_generators():
		Dom.show_stage_msg("GENERATOR ONLINE - %s/%s" % [Kit.s(online_count()), Kit.s(required_generators())], 2600.0)
		sync_markers()
		return
	begin_exfil()


static func begin_generator_repair(i):
	generator_armed[i] = false
	RepairMinigame.begin_repair_minigame({
		head = "GENERATOR %s" % [Kit.s(i + 1.0)], parts = RepairMinigame.ADVANCED_REPAIR_PARTS,
		startIndex = generator_step[i], onProgress = func(k = null): generator_step[i] = k,
		onSuccess = func(): return generator_restored(i),
		onFail = func(_a0 = null): return Dom.show_stage_msg("REPAIR ABORTED - %s/%s STEPS COMPLETE" % [Kit.s(generator_step[i]), Kit.s(RepairMinigame.ADVANCED_REPAIR_PARTS.size())], 3400.0),
	})


static func update_generators():
	var c = c6()
	var active = -1.0
	for i in Stage6World.GENERATOR_POINTS.size():
		if not Kit.at(generator_online, i) and near(Stage6World.GENERATOR_POINTS[i].get("stand"), c.get("repairRange")):
			active = i
			break
	for i in generator_armed.size():
		if i != active:
			generator_armed[i] = true
	if active >= 0.0 and Kit.at(generator_armed, active):
		begin_generator_repair(active)


static func begin_exfil():
	Stage6Runtime.set_phase("exfil")
	var chapter = Stage6World.door_of("chapter")
	if chapter:
		chapter.target = 1.0
		chapter.locked = false
	if not exfil_spawned:
		exfil_spawned = true
		Stage6Runtime.spawn_encounter(encounter_points("exfil"), "exfil", c6().get("encounters").get("exfil"), true)
	Stage6Runtime.queue_dialogue("powerRestored")
	Stage6Runtime.queue_dialogue("exfilCall")
	Dom.show_stage_msg("POWER RESTORED — THE ACCESS DOOR IS OPEN", 4300.0)
	Rig.add_cam_shake(1.6)
	sync_markers()


static func destroy_machine(m):
	Stage6World.kill_machine(m.get("id"))
	Stage6Runtime.machine_wreck_fx(m.x, m.z)
	Dom.show_stage_msg("ROBOT FABRICATOR DESTROYED — %s/%s LEFT" % [Kit.s(machines_alive()), Kit.s(Stage6World.MACHINE_POINTS.size())], 3000.0)
	if machines_alive() == 0.0:
		Stage6Runtime.queue_dialogue("fabricatorsClear")
	sync_markers()


static func update_machines(dt):
	var c = c6()
	var list = Stage6World.stage6_machines()
	Stage6Runtime.machine_bullet_hits(list, c.get("machineHitRadius"))
	for m in list:
		if m.get("alive") and m.get("hp", NAN) <= 0.0:
			destroy_machine(m)
	for m in list:
		if m.get("hitT", NAN) > 0.0:
			m.hitT = maxf(0.0, m.get("hitT") - dt * 4.0)
	if not hall_awake or machines_alive() == 0.0:
		return
	machine_t -= dt
	if machine_t > 0.0:
		return
	machine_t = maxf(1.0, Kit.or_(c.get("machineWaveSec"), 9.0))
	if CampCommon.count_stage_robots(6.0) >= Kit.or_(c.get("machineMaxAlive"), 16.0):
		return
	var n = maxf(1.0, Kit.or_(Kit.i32(c.get("machineWaveCount")), 2.0))
	for m in list:
		if not m.get("alive") or not m.get("active"):
			continue
		for k in Kit.count(n):
			Stage6Runtime.spawn_encounter([m.get("hatch")], "factory", {C = 1.0}, true)


static func finish_chapter():
	if chapter_done:
		return
	chapter_done = true
	Stage6Runtime.set_phase("complete")
	hide_interaction()
	Stage6World.set_markers({})
	Stage6Runtime.clear_dialogue_queue()
	Stage6Runtime.cleanup_cine(0.0)
	Stage6Runtime.enter_sub(Stage6Hq.hq_scene, {loading = true, loadingLabel = "Loading headquarters..."})


static func update_chapter_end():
	if not Stage6Runtime.cine:
		if not near(Stage6World.S6_FINISH, c6().get("finishRange")):
			exit_warn_armed = true
			return
		if machines_alive() > 0.0:
			if not exit_warn_armed:
				return
			exit_warn_armed = false
			Stage6Runtime.queue_dialogue("machinesFirst", true)
			Dom.show_stage_msg("DESTROY BOTH FABRICATORS FIRST — %s LEFT" % [Kit.s(machines_alive())], 3200.0)
			return
		finish_chapter()
		return


static func wake_hall():
	if hall_awake:
		return
	hall_awake = true
	Stage6Runtime.queue_dialogue("hallContact")
	Stage6Runtime.queue_dialogue("hallFabricators")
	Stage6World.arm_machines(true)
	machine_t = maxf(1.0, Kit.or_(c6().get("machineFirstWaveSec"), 5.0))
	for z in St.robots:
		if z.get("stage") == 6.0 and z.get("encounter") == "hall":
			z.state = "chasing"
			z.moving = false
			z.aiming = false


func id():
	return "campaign-6-arrival"


func enter(_a0 = null):
	WorldReg.set_active_campaign_world_roots("campaign-6")
	Lighting.set_active_stage_lights("campaign-6")
	reset_arrival()
	Stage6World.reset_world_visuals()
	key_rack = fmod(floorf(Kit.rnd() * Stage6World.RACK_POINTS.size()), Stage6World.RACK_POINTS.size())
	hall_spawned = true
	Stage6Runtime.spawn_encounter(encounter_points("hall"), "hall", c6().get("encounters").get("hall"), false)
	place_supplies()
	place_crates()
	Rig.camera.position = Vector3(Stage6World.S6_START.x, Cfg.data.player.eyeHeight, Stage6World.S6_START.z)
	Rig.camera.quaternion = Quaternion(0.0, -0.7071, 0.0, 0.7071)
	St.player.vy = 0.0
	St.player.onGround = true
	start_opening()


func exit():
	Sfx.stop_ambient_loop("s6a_gen")
	Sfx.stop_ambient_loop("s6a_fab")
	hide_interaction()
	Stage6World.set_markers({})


func update_mode(dt = null, _a1 = null):
	elapsed += dt
	Stage6World.update_arrival_occluders(dt)
	Stage6World.update_auto_doors(dt)
	Stage6World.update_doors(dt)
	Stage6World.update_sparks(dt)
	Stage6World.update_machinery(dt, generator_online)
	Stage6World.update_machine_visual(dt)
	Stage6World.pulse_markers(dt, elapsed)
	var gen_v := 0.0
	for gi in Stage6World.GENERATOR_POINTS.size():
		if gi < generator_online.size() and generator_online[gi]:
			var gp = Stage6World.GENERATOR_POINTS[gi]
			gen_v = maxf(gen_v, Sfx.proximity_vol(gp.x, gp.z, 250.0, 0.38))
	Sfx.set_ambient_loop("s6a_gen", Sfx.sfx_generator_hum, gen_v)
	var fab_v := 0.0
	if hall_awake:
		for m in Stage6World.stage6_machines():
			if m.get("alive") and m.get("active"):
				fab_v = maxf(fab_v, Sfx.proximity_vol(m.x, m.z, 250.0, 0.36))
	Sfx.set_ambient_loop("s6a_fab", Sfx.sfx_fabricator_hum, fab_v)
	if Stage6Runtime.phase == "opening":
		update_opening_cine(dt)
		return
	if Stage6Runtime.phase == "complete":
		return
	if not Stage6Runtime.cine:
		update_machines(dt)
	if Stage6Runtime.phase == "exfil":
		update_chapter_end()
		return
	var cell = Stage6World.map_cell_at(Rig.camera.position.x, Rig.camera.position.z)
	if not entered_supply and cell.get("token") == "W":
		entered_supply = true
		Stage6Runtime.queue_dialogue("supplyRoom")
	if not entered_hall and cell.r < 35.0 and not Stage6World.touches_safe_area(Rig.camera.position.x, Rig.camera.position.z, St.player.get("radius")):
		entered_hall = true
		if Stage6Runtime.phase == "stockUp":
			Stage6Runtime.set_phase("clearHall")
			Dom.show_stage_msg("SECURE THE TERMINAL HALL", 4200.0)
		wake_hall()
	if Stage6Runtime.phase == "clearHall":
		if hall_spawned and hall_awake and Stage6Runtime.count_encounter("hall") == 0.0:
			Stage6Runtime.set_phase("findKey")
			Stage6Runtime.queue_dialogue("keyHunt")
			Dom.show_stage_msg("THE SERVICE DOOR IS KEYED — SEARCH THE SUPPLY RACKS", 4600.0)
			sync_markers()
		return
	if Stage6Runtime.phase == "findKey":
		update_racks(dt)
		return
	if Stage6Runtime.phase == "powerGrid":
		update_generators()
		return


func player_collide(pos = null, old_x = null, old_z = null, feet_y = null):
	Coll.slide_walk(Stage6World.stage6_walk, pos, old_x, old_z, St.player.get("radius"))
	Stage6World.resolve(pos, St.player.get("radius"), feet_y)
	Crates.resolve_crate_block(pos, St.player.get("radius"))
	Coll.slide_walk(Stage6World.stage6_walk, pos, old_x, old_z, St.player.get("radius"))


func ground_height(x = null, z = null, feet_y = null):
	return Stage6World.ground_height(x, z, feet_y)


func cam_offset():
	return Stage6Runtime.cine_cam if Stage6Runtime.cine else null


func bullet_blocked(b = null):
	if b.get("mesh").position.y >= Stage6World.WALL_H:
		return false
	return Stage6World.stage6_seg_hits_wall(b.get("px"), b.get("pz"), b.get("mesh").position.x, b.get("mesh").position.z) or Stage6World.door_clamp_shot(b)


func blast_blocked(x0 = null, z0 = null, x1 = null, z1 = null, y = 0.0):
	if y == null:
		y = 0.0
	if y >= Stage6World.WALL_H:
		return false
	return Stage6World.stage6_seg_hits_wall(x0, z0, x1, z1) or Stage6World.door_blocks_shot(x0, z0, x1, z1)


func grenade_collide(g = null, old_x = null, old_z = null):
	if not Stage6World.stage6_walk(g.get("mesh").position.x, g.get("mesh").position.z, 2.0):
		g.mesh.position.x = old_x
		g.mesh.position.z = old_z
		g.vx = -g.get("vx") * 0.4
		g.vz = -g.get("vz") * 0.4
	var _p1 := V3.of(g.mesh.position)
	Stage6World.resolve(_p1, 2.0, 0.0)
	g.mesh.position = _p1.v()


func robot_ai(z = null, dt = null, step_ = null):
	if z.get("encounter") == "hall" and not hall_awake:
		z.state = "idle"
		z.moving = false
		z.aiming = false
		return {}
	return CampCommon.campaign_robot_ai(z, dt, step_, {
		walkable = Stage6World.robot_walk, resolve = Stage6World.resolve, nav = Stage6World.stage6_nav(),
		los = func(x0 = null, z0 = null, x1 = null, z1 = null): return not Stage6World.stage6_seg_hits_wall(x0, z0, x1, z1) and not Stage6World.door_blocks_shot(x0, z0, x1, z1),
		pathWalkable = Stage6World.doors_extra(),
	})


func clamp_robot(z = null, old_x = null, old_z = null):
	CampCommon.campaign_clamp_robot(z, old_x, old_z, {walkable = Stage6World.robot_walk, resolve = Stage6World.resolve})


func clamp_drop_pos(x = null, z = null):
	if Stage6World.stage6_walk(x, z, 2.0):
		return [x, z]
	return [Stage6World.S6_START.x, Stage6World.S6_START.z]


func hud_status():
	if Stage6Runtime.phase == "opening":
		return "Investigate the headquarters entrance"
	if Stage6Runtime.phase == "stockUp":
		return "Restock before moving out"
	if Stage6Runtime.phase == "clearHall":
		return "Secure the terminal hall"
	if Stage6Runtime.phase == "findKey":
		return "Search the racks for the service key"
	if Stage6Runtime.phase == "powerGrid":
		return "Restore the generators"
	if Stage6Runtime.phase == "exfil":
		return "Destroy the fabricators" if machines_alive() > 0.0 else "Reach the access door"
	return "Enter headquarters"


func radar_landmarks(plot = null):
	var marks = []
	if Stage6Runtime.phase == "stockUp":
		marks.append(Stage6World.cell_pos(3.5, 35.0))
	elif Stage6Runtime.phase == "exfil" and machines_alive() > 0.0:
		for m in Stage6World.stage6_machines():
			if m.get("alive"):
				marks.append(m)
	elif Stage6Runtime.phase == "findKey":
		for i in Stage6World.RACK_POINTS.size():
			if not Kit.at(rack_searched, i):
				marks.append(Stage6World.RACK_POINTS[i].get("stand"))
	elif Stage6Runtime.phase == "powerGrid":
		for i in Stage6World.GENERATOR_POINTS.size():
			if not Kit.at(generator_online, i):
				marks.append(Stage6World.GENERATOR_POINTS[i].get("stand"))
	elif Stage6Runtime.phase == "exfil":
		marks.append(Stage6World.S6_FINISH)
	for p in marks:
		plot.call(p.x - Rig.camera.position.x, p.z - Rig.camera.position.z, "#ffb03b", 5.0, true)
