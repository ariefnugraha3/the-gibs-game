class_name GameStage6Hq
extends "res://src/game/engine/scene_hooks.gd"

# port dari src/scenes/campaign/stages/stage6/hq.js

const Avatar = preload("res://src/game/rules/entities/avatar.gd")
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
const Rig = preload("res://src/game/engine/rig.gd")
const SceneMan = preload("res://src/game/rules/core/scene_man.gd")
const Sfx = preload("res://src/game/engine/sfx.gd")
const SignalTraceMinigame = preload("res://src/game/rules/scenes/campaign/utility/signal_trace_minigame.gd")
const St = preload("res://src/game/rules/core/st.gd")
const Stage6HqWorld = preload("res://src/game/rules/scenes/campaign/stages/stage6/stage6_hq_world.gd")
const Stage6Runtime = preload("res://src/game/rules/scenes/campaign/stages/stage6/stage6_runtime.gd")
const Transition = preload("res://src/game/rules/scenes/campaign/utility/transition.gd")
const V3 = preload("res://src/game/engine/v3.gd")
const WorldReg = preload("res://src/game/engine/world_reg.gd")

static var office_awake = null
static var office_spawned = null
static var purge_spawned = null
static var upload_progress = null
static var upload_failed = null
static var lockdown = null
static var machine_t = null
static var event_seen = null
static var server_hacked = null
static var hack_armed = null
static var hack_cd = null
static var door_warn_armed = null
static var exit_warn_armed = null
static var elapsed = null
static var hq_scene = null


static func _boot():
	office_awake = false
	office_spawned = false
	purge_spawned = false
	upload_progress = 0.0
	upload_failed = false
	lockdown = false
	machine_t = 0.0
	event_seen = [false, false, false]
	server_hacked = false
	hack_armed = true
	hack_cd = 0.0
	door_warn_armed = true
	exit_warn_armed = true
	elapsed = 0.0
	hq_scene = GameStage6Hq.new()


func _init():
	_hk = {id = true, enter = true, exit = true, update_mode = true, player_collide = true, ground_height = true, cam_offset = true, bullet_blocked = true, blast_blocked = true, grenade_collide = true, robot_ai = true, clamp_robot = true, clamp_drop_pos = true, hud_status = true, radar_landmarks = true}


static func c6():
	return Cfg.data.campaign.stage6


static func reset_hq():
	office_awake = false
	office_spawned = false
	purge_spawned = false
	upload_progress = 0.0
	upload_failed = false
	lockdown = false
	machine_t = 0.0
	event_seen = [false, false, false]
	server_hacked = false
	hack_armed = true
	hack_cd = 0.0
	door_warn_armed = true
	exit_warn_armed = true
	elapsed = 0.0


static func points(name_):
	var _fn1 = func(_p1):
		var c = _p1[0]
		var r = _p1[1]
		return not Stage6HqWorld.hq_in_server_room_cell(c, r) and Stage6HqWorld.HQ_MAP[r][c] != "Y"
	var _fn2 = func(_p1):
		var c = _p1[0]
		var r = _p1[1]
		return Stage6HqWorld.hq_cell_pos(c, r)
	return Stage6HqWorld.HQ_ENCOUNTER_POINTS[name_].filter(_fn1).map(_fn2)


static func machines_alive():
	return Stage6HqWorld.hq_machines().reduce(func(n, m): return n + (1.0 if m.get("alive") else 0.0), 0.0)


static func sync_hq_markers():
	var acting = Stage6Runtime.phase == "office"
	Stage6HqWorld.set_hack_marker((not server_hacked if acting else false))
	Stage6HqWorld.set_upload_marker((server_hacked if acting else false))


static func near(p, range_):
	return Kit.hypot(Rig.camera.position.x - p.x, Rig.camera.position.z - p.z) < range_


static func place_supplies():
	for p in Stage6HqWorld.HQ_SUPPLY_POINTS:
		if p.get("type") == "ammo":
			Drops.spawn_ammo_drop(p.x, p.z, p.get("weapon"), 1000000000.0)
		else:
			Drops.spawn_medkit_drop(p.x, p.z, 1000000000.0)


static func place_crates():
	for p in Stage6HqWorld.HQ_CRATE_POINTS:
		Crates.spawn_crate(p.x, p.z, 0.0)


static func wake_office():
	if office_awake:
		return
	office_awake = true
	Stage6Runtime.queue_dialogue("officeContact")
	for z in St.robots:
		if z.get("stage") == 6.0 and z.get("encounter") == "office":
			z.state = "chasing"
			z.moving = false
			z.aiming = false


static func update_event_triggers():
	for i in Stage6HqWorld.EVENT_POINTS.size():
		if Kit.at(event_seen, i):
			continue
		var e = Stage6HqWorld.EVENT_POINTS[i]
		if absf(Rig.camera.position.x - e.x) > e.get("hx", NAN) or absf(Rig.camera.position.z - e.z) > e.get("hz", NAN):
			continue
		event_seen[i] = true
		Stage6Runtime.queue_dialogue(e.get("key"))
		Dom.show_stage_msg("THIS DOOR IS DEAD — FIND ANOTHER WAY AROUND", 3200.0)
		Stage6HqWorld.hq_sparks({x = e.x, z = e.z}, 1.2)


static func finish_server_hack():
	server_hacked = true
	Stage6HqWorld.set_hack_screen_hacked(true)
	sync_hq_markers()
	Stage6HqWorld.unlock_hq_door("server-access")
	Stage6Runtime.queue_dialogue("serverDoorOpen")
	Dom.show_stage_msg("SERVER ROOM ACCESS RELEASED", 4200.0)
	Stage6HqWorld.hq_sparks(Stage6HqWorld.HQ_HACK, 1.4)


static func server_hack_failed(reason = null):
	hack_armed = false
	if reason != "fail":
		Dom.show_stage_msg("SIGNAL TRACE ABORTED - STEP AWAY, THEN TRY AGAIN", 3200.0)
		return
	hack_cd = c6().get("signalCooldownSec")
	Stage6Runtime.spawn_encounter(points("alarm"), "alarm", c6().get("encounters").get("signalAlarm"), true)
	Dom.show_stage_msg("TRACE ALARM - TERMINAL REBOOTS IN %ss" % [Kit.s(floorf(hack_cd + 0.5))], 4200.0)


static func update_server_hack(dt):
	var c = c6()
	hack_cd = maxf(0.0, hack_cd - dt)
	if server_hacked:
		return
	if not near(Stage6HqWorld.HQ_HACK, c.get("hackRange")):
		hack_armed = true
		return
	if not hack_armed or hack_cd > 0.0:
		return
	hack_armed = false
	SignalTraceMinigame.begin_signal_trace_minigame({
		head = "MEETING ROOM TERMINAL",
		sub = "Capture the door-control carriers to release the server room lock.",
		onSuccess = finish_server_hack, onFail = server_hack_failed,
	})


static func update_server_door_warning():
	var d = Stage6HqWorld.hq_door_of("server-access")
	if not d:
		return
	var in_range = near({x = d.get("blocker").x, z = d.get("blocker").z}, c6().get("serverDoorWarnRange"))
	if not in_range:
		door_warn_armed = true
		return
	if server_hacked or not door_warn_armed:
		return
	door_warn_armed = false
	Stage6Runtime.queue_dialogue("serverDoorLocked", true)
	Stage6Runtime.queue_dialogue("hackTerminalHint")
	Dom.show_stage_msg("SERVER ROOM LOCKED - BREAK THE MEETING ROOM TERMINAL", 3600.0)
	sync_hq_markers()


static func destroy_machine(m):
	Stage6HqWorld.kill_machine_visual(m.get("id"))
	Stage6Runtime.machine_wreck_fx(m.x, m.z)
	Dom.show_stage_msg("ROBOT FACTORY DESTROYED — %s/%s LEFT" % [Kit.s(machines_alive()), Kit.s(Stage6HqWorld.MACHINE_POINTS.size())], 3000.0)
	if machines_alive() == 0.0:
		Stage6Runtime.queue_dialogue("machinesDown")


static func update_machines(dt):
	var c = c6()
	Stage6Runtime.machine_bullet_hits(Stage6HqWorld.hq_machines(), c.get("machineHitRadius"))
	for m in Stage6HqWorld.hq_machines():
		if m.get("alive") and m.get("hp", NAN) <= 0.0:
			destroy_machine(m)
	for m in Stage6HqWorld.hq_machines():
		if m.get("hitT", NAN) > 0.0:
			m.hitT = maxf(0.0, m.get("hitT") - dt * 4.0)
	if machines_alive() == 0.0:
		return
	machine_t -= dt
	if machine_t > 0.0:
		return
	machine_t = maxf(1.0, Kit.or_(c.get("machineWaveSec"), 9.0))
	if CampCommon.count_stage_robots(6.0) >= Kit.or_(c.get("machineMaxAlive"), 16.0):
		return
	var n = maxf(1.0, Kit.or_(Kit.i32(c.get("machineWaveCount")), 2.0))
	for m in Stage6HqWorld.hq_machines():
		if not m.get("alive") or not m.get("active"):
			continue
		for k in Kit.count(n):
			Stage6Runtime.spawn_encounter([m.get("hatch")], "purge", {C = 1.0}, true)


static func update_exit_warning():
	if not near(Stage6HqWorld.HQ_START, c6().get("finishRange")):
		exit_warn_armed = true
		return
	if not exit_warn_armed:
		return
	exit_warn_armed = false
	Stage6Runtime.queue_dialogue("machinesFirst", true)
	Dom.show_stage_msg("DESTROY BOTH ROBOT FACTORIES FIRST — %s LEFT" % [Kit.s(machines_alive())], 3200.0)


static func machine_shot_blocked(b = null, m = null, x0 = null, z0 = null, x1 = null, z1 = null):
	if b.get("mesh").position.y >= Stage6HqWorld.WALL_H:
		return false
	return Stage6HqWorld.hq_seg_hits_wall(x0, z0, x1, z1, m.get("cells")) or Stage6HqWorld.hq_door_blocks_shot(x0, z0, x1, z1)


static func begin_lockdown():
	if lockdown:
		return
	lockdown = true
	Stage6Runtime.set_phase("purge")
	Dom.hide_download_bar()
	Stage6HqWorld.set_lockdown_lights(true)
	Stage6HqWorld.set_upload_alarm(true)
	for m in Stage6HqWorld.MACHINE_POINTS:
		Stage6HqWorld.deploy_machine(m.get("id"))
	for m in Stage6HqWorld.hq_machines():
		Stage6HqWorld.hq_sparks(m, 2.2)
	Stage6Runtime.queue_dialogue("machinesDeploy")
	machine_t = maxf(1.0, Kit.or_(c6().get("machineFirstWaveSec"), 5.0))
	if not purge_spawned:
		purge_spawned = true
		Stage6Runtime.spawn_encounter(points("purge"), "purge", c6().get("encounters").get("purge"), true)
	Stage6HqWorld.hq_sparks(Stage6HqWorld.HQ_SERVERS, 5.0)
	Rig.add_cam_shake(3.2)


static func fail_upload():
	if upload_failed:
		return
	var c = c6()
	upload_failed = true
	upload_progress = c.get("uploadFailFraction")
	Dom.show_download_bar("UPLOAD FAILED — AUTHORITY DENIED")
	Dom.set_download_progress(upload_progress)
	Stage6HqWorld.set_upload_alarm(true)
	Stage6HqWorld.hq_sparks(Stage6HqWorld.HQ_SERVERS, 3.5)
	Rig.add_cam_shake(2.8)
	for key in [
		"uploadFailed", "gibranFailure", "commandIKN", "gibranIKN", "commandKertajati", "lockdownWarning",
		"commandEscape", "gibranResolve",
	]:
		Stage6Runtime.queue_dialogue(key)
	if Stage6Runtime.cine:
		Stage6Runtime.cine.stage = "failure"
		Stage6Runtime.cine.stageT = 0.0


static func start_upload():
	if Stage6Runtime.cine or Stage6Runtime.phase != "office":
		return
	Stage6Runtime.set_phase("upload")
	Inp.release_inputs()
	Plr.clear_move_target()
	St.keys.d = false
	St.keys.s = St.keys.get("d")
	St.keys.a = St.keys.get("s")
	St.keys.w = St.keys.get("a")
	St.set_cinematic_active(true)
	Dom.set_cine_bars(true)
	Dom.set_cine_fade(0.0, 0.0)
	Stage6Runtime.set_cine({kind = "upload", stage = "brief", t = 0.0, stageT = 0.0})
	Stage6Runtime.cine_cam.x = -48.0
	Stage6Runtime.cine_cam.y = 58.0
	Stage6Runtime.cine_cam.z = 62.0
	Rig.set_cine_focus(Stage6HqWorld.HQ_SERVERS.x - 14.0, Stage6HqWorld.HQ_SERVERS.z, true)
	sync_hq_markers()
	upload_progress = 0.0
	upload_failed = false
	Stage6Runtime.queue_dialogue("insertCommand")
	Stage6Runtime.queue_dialogue("uploadSystem")
	Dom.show_cutscene_skip(end_upload_cine)


static func sync_upload_pose():
	var line = Stage6Runtime.dialogue_current_line()
	if not upload_failed or not line:
		Avatar.set_avatar_radio_pose(false)
		return
	var p = float(Stage6Runtime.dialogue_char_count()) / line.get("text").length() if line.get("text").length() else 1.0
	var gesture = "commandNoExfil"
	if line.get("key") == "gibranFailure" or line.get("key") == "gibranIKN":
		gesture = "gibranShock"
	elif line.get("key") == "gibranResolve":
		gesture = "gibranAccepts"
	Avatar.set_avatar_radio_pose(true, -PI / 2.0, gesture, p)


static func end_upload_cine():
	if not Stage6Runtime.cine:
		return
	begin_lockdown()
	Stage6Runtime.cleanup_cine(c6().get("fadeSec"))
	Dom.hide_download_bar()
	Dom.show_stage_msg("DESTROY BOTH ROBOT FACTORIES", 4600.0)


static func update_cine(dt):
	if not Stage6Runtime.cine or Stage6Runtime.cine.get("kind") != "upload":
		return
	var c = c6()
	Stage6Runtime.cine.t += dt
	Stage6Runtime.cine.stageT = Kit.or_(Stage6Runtime.cine.get("stageT"), 0.0) + dt
	sync_upload_pose()
	if Stage6Runtime.cine.get("stage") == "brief":
		Stage6Runtime.cine_cam.x = -48.0 + sin(Stage6Runtime.cine.get("t") * 0.35) * 3.0
		if Stage6Runtime.dialogue_idle():
			Stage6Runtime.cine.stage = "transfer"
			Stage6Runtime.cine.stageT = 0.0
			Dom.show_download_bar("UPLOADING KILL-SWITCH")
			Dom.set_download_progress(0.0)
	elif Stage6Runtime.cine.get("stage") == "transfer":
		var k = minf(1.0, Stage6Runtime.cine.get("stageT") / maxf(0.01, c.get("uploadSec")))
		upload_progress = c.get("uploadFailFraction") * k
		Dom.set_download_progress(upload_progress)
		Stage6Runtime.cine_cam.x = -48.0 - k * 14.0
		Stage6Runtime.cine_cam.y = 58.0 + k * 16.0
		Stage6Runtime.cine_cam.z = 62.0 - k * 10.0
		if k >= 1.0:
			fail_upload()
	elif Stage6Runtime.cine.get("stage") == "failure":
		var k = minf(1.0, Stage6Runtime.cine.get("stageT") / 10.0)
		Stage6Runtime.cine_cam.x = -62.0 - k * 15.0
		Stage6Runtime.cine_cam.y = 74.0 + k * 14.0
		Stage6Runtime.cine_cam.z = 52.0 + k * 26.0
		if lockdown:
			Rig.set_cine_focus(Rig.camera.position.x, Rig.camera.position.z, true)
		if lockdown and Stage6Runtime.dialogue_idle() and Stage6Runtime.cine.get("stageT", NAN) >= c.get("lockdownTailSec", NAN):
			end_upload_cine()


static func finish_stage():
	if Stage6Runtime.complete:
		return
	Stage6Runtime.set_complete(true)
	Stage6Runtime.set_phase("complete")
	Stage6Runtime.reset_dialogue()
	Dom.hide_download_bar()
	Stage6HqWorld.set_finish_marker(false)
	Stage6Runtime.cleanup_cine(0.0)
	Transition.begin_stage_transition(SceneMan.stage_scene_for(7.0))


func id():
	return "campaign-6-hq"


func enter(_a0 = null):
	WorldReg.set_active_campaign_world_roots(Stage6HqWorld.HQ_LIGHTS_KEY)
	Lighting.set_active_stage_lights(Stage6HqWorld.HQ_LIGHTS_KEY)
	reset_hq()
	Stage6HqWorld.reset_hq_visuals()
	var _fn1 = func(key = null, _a1 = null, _a2 = null, _a3 = null, _a4 = null):
		if key == "lockdownWarning":
			begin_lockdown()
	Stage6Runtime.set_dialogue_hook(_fn1)
	Stage6Runtime.clear_stage_robots()
	Stage6Runtime.set_phase("office")
	office_spawned = true
	Stage6Runtime.spawn_encounter(points("office"), "office", c6().get("encounters").get("office"), false)
	place_supplies()
	place_crates()
	Rig.camera.position = Vector3(Stage6HqWorld.HQ_START.x, Cfg.data.player.eyeHeight, Stage6HqWorld.HQ_START.z)
	Rig.camera.quaternion = Quaternion(0.0, -0.7071, 0.0, 0.7071)
	St.player.vy = 0.0
	St.player.onGround = true
	Inp.release_inputs()
	Plr.clear_move_target()
	St.keys.d = false
	St.keys.s = St.keys.get("d")
	St.keys.a = St.keys.get("s")
	St.keys.w = St.keys.get("a")
	St.set_cinematic_active(false)
	Dom.set_cine_bars(false)
	sync_hq_markers()
	Dom.show_stage_msg("BREAK THE MEETING ROOM TERMINAL TO REACH THE SERVER ROOM", 4600.0)


func exit():
	Sfx.stop_ambient_loop("s6_server")
	Sfx.stop_ambient_loop("s6_fab")
	Dom.hide_download_bar()
	Stage6HqWorld.set_upload_marker(false)
	Stage6HqWorld.set_finish_marker(false)
	Stage6HqWorld.set_hack_marker(false)


func update_mode(dt = null, _a1 = null):
	elapsed += dt
	Stage6HqWorld.update_hq_occluders(dt)
	Stage6HqWorld.update_hq_auto_doors(Rig.camera.position.x, Rig.camera.position.z, dt)
	Stage6HqWorld.update_hq_doors(dt)
	Stage6HqWorld.update_hq_fx(dt)
	Stage6HqWorld.pulse_hq_markers(dt, elapsed)
	var srv_v := Sfx.proximity_vol(Stage6HqWorld.HQ_UPLOAD.x, Stage6HqWorld.HQ_UPLOAD.z, 260.0, 0.38 if Stage6Runtime.phase == "upload" else 0.26)
	Sfx.set_ambient_loop("s6_server", Sfx.sfx_server_hum, srv_v)
	var fab_v := 0.0
	if Stage6Runtime.phase == "purge":
		for m in Stage6HqWorld.hq_machines():
			if m.get("alive") and m.get("active"):
				fab_v = maxf(fab_v, Sfx.proximity_vol(m.x, m.z, 250.0, 0.38))
	Sfx.set_ambient_loop("s6_fab", Sfx.sfx_fabricator_hum, fab_v)
	update_cine(dt)
	if Stage6Runtime.cine or Stage6Runtime.complete:
		return
	if not office_awake and not Stage6HqWorld.hq_touches_safe_area(Rig.camera.position.x, Rig.camera.position.z, St.player.get("radius")):
		wake_office()
	update_event_triggers()
	if Stage6Runtime.phase == "office":
		update_server_door_warning()
		update_server_hack(dt)
		if server_hacked and near(Stage6HqWorld.HQ_UPLOAD, c6().get("uplinkRange")):
			start_upload()
		return
	if Stage6Runtime.phase == "purge":
		update_machines(dt)
		if machines_alive() > 0.0:
			update_exit_warning()
			return
		Stage6Runtime.set_phase("escape")
		Stage6HqWorld.set_finish_marker(true)
		Stage6Runtime.queue_dialogue("floorClear")
		Dom.show_stage_msg("FACTORIES DOWN — RETURN TO THE ENTRY POINT", 4400.0)
		return
	if Stage6Runtime.phase == "escape" and near(Stage6HqWorld.HQ_START, c6().get("finishRange")):
		finish_stage()


func player_collide(pos = null, old_x = null, old_z = null, feet_y = null):
	Coll.slide_walk(Stage6HqWorld.hq_walk, pos, old_x, old_z, St.player.get("radius"))
	Stage6HqWorld.hq_resolve(pos, St.player.get("radius"), feet_y)
	Crates.resolve_crate_block(pos, St.player.get("radius"))
	Coll.slide_walk(Stage6HqWorld.hq_walk, pos, old_x, old_z, St.player.get("radius"))


func ground_height(x = null, z = null, feet_y = null):
	return Stage6HqWorld.hq_ground_height(x, z, feet_y)


func cam_offset():
	return Stage6Runtime.cine_cam if Stage6Runtime.cine else null


func bullet_blocked(b = null):
	if Stage6Runtime.machine_bullet_hit(b, Stage6HqWorld.hq_machines(), c6().get("machineHitRadius"), machine_shot_blocked):
		return true
	if b.get("mesh").position.y >= Stage6HqWorld.WALL_H:
		return false
	return Stage6HqWorld.hq_seg_hits_wall(b.get("px"), b.get("pz"), b.get("mesh").position.x, b.get("mesh").position.z) or Stage6HqWorld.hq_door_clamp_shot(b)


func blast_blocked(x0 = null, z0 = null, x1 = null, z1 = null, y = 0.0):
	if y == null:
		y = 0.0
	if y >= Stage6HqWorld.WALL_H:
		return false
	return Stage6HqWorld.hq_seg_hits_wall(x0, z0, x1, z1) or Stage6HqWorld.hq_door_blocks_shot(x0, z0, x1, z1)


func grenade_collide(g = null, old_x = null, old_z = null):
	if not Stage6HqWorld.hq_walk(g.get("mesh").position.x, g.get("mesh").position.z, 2.0):
		g.mesh.position.x = old_x
		g.mesh.position.z = old_z
		g.vx = -g.get("vx") * 0.4
		g.vz = -g.get("vz") * 0.4
	var _p1 := V3.of(g.mesh.position)
	Stage6HqWorld.hq_resolve(_p1, 2.0, 0.0)
	g.mesh.position = _p1.v()


func robot_ai(z = null, dt = null, step_ = null):
	if z.get("encounter") == "office" and not office_awake:
		z.state = "idle"
		z.moving = false
		z.aiming = false
		return {}
	return CampCommon.campaign_robot_ai(z, dt, step_, {
		walkable = Stage6HqWorld.hq_walk, resolve = Stage6HqWorld.hq_resolve, nav = Stage6HqWorld.hq_nav(),
		los = func(x0 = null, z0 = null, x1 = null, z1 = null): return not Stage6HqWorld.hq_seg_hits_wall(x0, z0, x1, z1) and not Stage6HqWorld.hq_door_blocks_shot(x0, z0, x1, z1),
		pathWalkable = Stage6HqWorld.hq_doors_extra(),
	})


func clamp_robot(z = null, old_x = null, old_z = null):
	CampCommon.campaign_clamp_robot(z, old_x, old_z, {walkable = Stage6HqWorld.hq_walk, resolve = Stage6HqWorld.hq_resolve})


func clamp_drop_pos(x = null, z = null):
	if Stage6HqWorld.hq_walk(x, z, 2.0):
		return [x, z]
	return [Stage6HqWorld.HQ_START.x, Stage6HqWorld.HQ_START.z]


func hud_status():
	if Stage6Runtime.phase == "office":
		return "Reach the server room" if server_hacked else "Break the meeting room terminal"
	if Stage6Runtime.phase == "upload":
		return "Upload the kill-switch"
	if Stage6Runtime.phase == "purge":
		return "Destroy the factories"
	if Stage6Runtime.phase == "escape":
		return "Return to the entry point"
	return "Find the route to IKN"


func radar_landmarks(plot = null):
	var marks = []
	if Stage6Runtime.phase == "office":
		marks.append(Stage6HqWorld.HQ_UPLOAD if server_hacked else Stage6HqWorld.HQ_HACK)
	elif Stage6Runtime.phase == "upload":
		marks.append(Stage6HqWorld.HQ_UPLOAD)
	elif Stage6Runtime.phase == "purge":
		for m in Stage6HqWorld.hq_machines():
			if m.get("alive"):
				marks.append(m)
	elif Stage6Runtime.phase == "escape":
		marks.append(Stage6HqWorld.HQ_START)
	for p in marks:
		plot.call(p.x - Rig.camera.position.x, p.z - Rig.camera.position.z, "#ffb03b", 5.0, true)
