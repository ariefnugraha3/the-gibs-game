extends RefCounted

# port dari src/scenes/campaign/cutscenes/stage4/tankBossIntro.js

const Cfg = preload("res://src/game/engine/cfg.gd")
const Dlg = preload("res://src/game/engine/dlg.gd")
const Dom = preload("res://src/game/engine/dom.gd")
const Fx = preload("res://src/game/engine/fx.gd")
const Helicopter = preload("res://src/game/rules/entities/helicopter.gd")
const Hud = preload("res://src/game/engine/hud.gd")
const Inp = preload("res://src/game/engine/inp.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Msh = preload("res://src/game/engine/msh.gd")
const Mth = preload("res://src/game/rules/core/mth.gd")
const Mtl = preload("res://src/game/engine/mtl.gd")
const Rig = preload("res://src/game/engine/rig.gd")
const Sfx = preload("res://src/game/engine/sfx.gd")
const St = preload("res://src/game/rules/core/st.gd")
const Tank = preload("res://src/game/rules/entities/tank.gd")
const TimeScale = preload("res://src/game/rules/core/time_scale.gd")

const CAM_SETTLE := 4.0
const FOCUS_SETTLE := 3.2
const LIFT_Y := 15.0

static var GAMEPLAY_AZ = null
static var GAMEPLAY_DIST = null
static var SHOT = null
static var TANK_BOSS_DIALOGUE = null
static var deps = null
static var SQ = null
static var HELI_POS = null
static var BOSS_POS = null
static var WRECK_CLEAR = null
static var S4_START = null
static var blockers = null
static var heli = null
static var heli_spawned = null
static var heli_blocker = null
static var heli_dead = null
static var cine = null
static var cutscene_done = null
static var tank = null
static var heli_snd = null
static var saved_fog = null
static var music_on = null
static var dialogue_current = null
static var dialogue_queue = null
static var dialogue_seen = null
static var dialogue_t = null
static var dialogue_chars = null
static var cam_off = null
static var cam_target = null
static var focus = null
static var focus_target = null
static var SMASH = null
static var TANK_FIRE = null
static var TANK_FROM = null
static var SMASH_HIT_Z = null
static var DRIVE_DIR = null


static func _boot():
	GAMEPLAY_AZ = fmod(atan2(Rig.CAM_OFF_DEFAULT.x, Rig.CAM_OFF_DEFAULT.z) * 180.0 / PI + 360.0, 360.0)
	GAMEPLAY_DIST = Kit.hypot(Rig.CAM_OFF_DEFAULT.x, Rig.CAM_OFF_DEFAULT.z)
	SHOT = {
		open = [az(0.0), GAMEPLAY_DIST, Rig.CAM_OFF_DEFAULT.y, 240.0, 1700.0],
		openEnd = [az(-4.0), 88.0, 100.0, 240.0, 1700.0],
		surveyEnd = [az(-15.0), 300.0, 250.0, 320.0, 2100.0],
		tremorA = [az(50.0), 165.0, 30.0, 150.0, 900.0], tremorB = [az(43.0), 148.0, 24.0, 140.0, 850.0],
		revealEnd = [az(15.0), 92.0, 26.0, 180.0, 1150.0], lockA = [az(-47.0), 100.0, 34.0, 170.0, 1100.0],
		lockB = [az(-57.0), 88.0, 30.0, 170.0, 1100.0], fireWide = [az(-65.0), 210.0, 66.0, 260.0, 1600.0],
		shellEnd = [az(-69.0), 150.0, 50.0, 230.0, 1450.0], impact = [az(-72.0), 118.0, 30.0, 190.0, 1250.0],
		crashEnd = [az(-65.0), 104.0, 24.0, 190.0, 1250.0],
		advanceEnd = [az(-42.0), 158.0, 48.0, 220.0, 1500.0],
		faceOffEnd = [az(-36.0), 96.0, 22.0, 200.0, 1350.0],
		handoff = [az(0.0), GAMEPLAY_DIST, Rig.CAM_OFF_DEFAULT.y, 240.0, 1700.0],
	}
	TANK_BOSS_DIALOGUE = Dlg.dialogue_map("campaign.tankBossIntro")
	deps = null
	SQ = null
	HELI_POS = null
	BOSS_POS = null
	WRECK_CLEAR = 0.0
	S4_START = null
	blockers = null
	heli = null
	heli_spawned = false
	heli_blocker = null
	heli_dead = false
	cine = null
	cutscene_done = false
	tank = null
	heli_snd = null
	saved_fog = null
	music_on = false
	dialogue_current = null
	dialogue_queue = []
	dialogue_seen = {}
	dialogue_t = 0.0
	dialogue_chars = 0.0
	cam_off = {x = Rig.CAM_OFF_DEFAULT.x, y = Rig.CAM_OFF_DEFAULT.y, z = Rig.CAM_OFF_DEFAULT.z}
	cam_target = {x = Rig.CAM_OFF_DEFAULT.x, y = Rig.CAM_OFF_DEFAULT.y, z = Rig.CAM_OFF_DEFAULT.z, near = 240.0, far = 1700.0}
	focus = {x = 0.0, z = 0.0}
	focus_target = {x = 0.0, z = 0.0}
	SMASH = null
	TANK_FIRE = null
	TANK_FROM = null
	SMASH_HIT_Z = INF
	DRIVE_DIR = null


static func lerp_(a, b, k):
	return a + (b - a) * k


static func ease_out(k):
	return 1.0 - (1.0 - k) * (1.0 - k)


static func ease_in(k):
	return k * k


static func smooth(k):
	return k * k * (3.0 - 2.0 * k)


static func clamp01(k):
	return 0.0 if k < 0.0 else 1.0 if k > 1.0 else k


static func az(delta):
	return GAMEPLAY_AZ + delta


static func dialogue_debug():
	return {
		key = dialogue_current.get("key") if dialogue_current else null,
		speaker = dialogue_current.get("speaker") if dialogue_current else "",
		text = dialogue_current.get("text") if dialogue_current else "", chars = dialogue_chars,
		shown = Kit.substr(dialogue_current.get("text"), 0.0, dialogue_chars) if dialogue_current else "",
		typing = not (not dialogue_current) and dialogue_chars < dialogue_current.get("text").length(),
		distorted = not (not Kit.g(dialogue_current, "distorted")),
		queued = dialogue_queue.map(func(line): return line.get("key")),
		seen = Kit.list(dialogue_seen).duplicate(),
	}


static func render_dialogue():
	if not dialogue_current:
		Dom.hide_stage_radio_dialogue()
		return
	dialogue_chars = maxf(0.0, minf(dialogue_current.get("text").length(), Kit.i32(dialogue_chars)))
	Dom.show_stage_radio_dialogue(dialogue_current.get("speaker"), Kit.substr(dialogue_current.get("text"), 0.0, dialogue_chars), dialogue_chars < dialogue_current.get("text").length(), not (not dialogue_current.get("distorted")))


static func begin_next_dialogue():
	dialogue_current = Kit.or_(dialogue_queue.pop_front(), null)
	dialogue_t = 0.0
	dialogue_chars = 0.0
	render_dialogue()


static func queue_dialogue(key):
	var line = TANK_BOSS_DIALOGUE[key]
	if not line or dialogue_seen.has(Kit.nk(key)):
		return false
	dialogue_seen[key] = true
	dialogue_queue.append(Kit.merge([{key = key}, line]))
	if not dialogue_current:
		begin_next_dialogue()
	return true


static func update_dialogue(dt):
	if not dialogue_current:
		return
	var d = Cfg.data.campaign.dialogue
	var cps = maxf(1.0, d.get("cps"))
	var hold_sec = maxf(0.0, d.get("holdSec"))
	dialogue_t += dt
	while dialogue_current:
		var line_sec = dialogue_current.get("text").length() / cps + hold_sec
		if dialogue_t < line_sec:
			dialogue_chars = floorf(dialogue_t * cps)
			render_dialogue()
			return
		dialogue_chars = dialogue_current.get("text").length()
		render_dialogue()
		dialogue_t -= line_sec
		begin_next_dialogue()


static func reset_dialogue():
	dialogue_current = null
	dialogue_queue = []
	dialogue_seen = {}
	dialogue_t = 0.0
	dialogue_chars = 0.0
	Dom.hide_stage_radio_dialogue()


static func set_shot_cam(az_deg, dist, height, fog_near, fog_far):
	var a = az_deg * PI / 180.0
	cam_target.x = sin(a) * dist
	cam_target.z = cos(a) * dist
	cam_target.y = height
	if fog_near != null:
		cam_target.near = fog_near
		cam_target.far = fog_far


static func shot_cam(a, b, k):
	set_shot_cam(lerp_(a[0], b[0], k), lerp_(a[1], b[1], k), lerp_(a[2], b[2], k), lerp_(a[3], b[3], k), lerp_(a[4], b[4], k))


static func aim_focus(x, z):
	focus_target.x = x
	focus_target.z = z


static func settle_all(dt, snap):
	var kc = 1.0 if snap else 1.0 - exp(-CAM_SETTLE * dt)
	cam_off.x += (cam_target.x - cam_off.x) * kc
	cam_off.y += (cam_target.y - cam_off.y) * kc
	cam_off.z += (cam_target.z - cam_off.z) * kc
	if Rig.scene and Rig.scene.get("fog"):
		Rig.scene.fog.near += (cam_target.get("near") - Rig.scene.get("fog").get("near")) * kc
		Rig.scene.fog.far += (cam_target.get("far") - Rig.scene.get("fog").get("far")) * kc
	var kf = 1.0 if snap else 1.0 - exp(-FOCUS_SETTLE * dt)
	focus.x += (focus_target.x - focus.x) * kf
	focus.z += (focus_target.z - focus.z) * kf
	Rig.set_cine_focus(focus.x, focus.z, true)


static func cut_to(shot, fx, fz):
	set_shot_cam.callv(Kit.list(shot))
	aim_focus(fx, fz)
	cine.snap = true


static func face_action(tx, tz):
	if Inp.aim_point != null:
		Inp.aim_point = Vector3(tx, Rig.camera.position.y - Cfg.data.player.eyeHeight, tz)


static func tank_from_pos():
	var back_z = SQ.get("z0") - 330.0
	if not SMASH:
		return {x = HELI_POS.x + 42.0, z = back_z}
	var dx = SMASH.x - TANK_FIRE.x
	var dz = SMASH.z - TANK_FIRE.z
	var t = (back_z - TANK_FIRE.z) / Kit.or_(dz, -1.0)
	return {x = TANK_FIRE.x + dx * t, z = back_z}


static func drive_yaw(from, to):
	return atan2(to.z - from.z, -(to.x - from.x))


static func drive_dir_of():
	var dx = TANK_FIRE.x - TANK_FROM.x
	var dz = TANK_FIRE.z - TANK_FROM.z
	var l = Kit.or_(Kit.hypot(dx, dz), 1.0)
	return {x = dx / l, z = dz / l}


static func check_smash():
	if cine == null or cine.get("smashed") or tank == null or not deps.get("smash"):
		return
	if tank.get("parts").get("group").position.z < SMASH_HIT_Z:
		return
	cine.smashed = true
	deps.smash.call(DRIVE_DIR.x, DRIVE_DIR.z)
	Rig.add_cam_shake(8.0)
	TimeScale.add_hit_stop(0.12, 0.45)


static func turret_yaw_to(gx, gz, tx, tz):
	return atan2(tx - gx, tz - gz)


static func heli_arrives():
	heli_spawned = true
	deps.openGate.call()
	heli = Helicopter.spawn_helicopter(HELI_POS.x, HELI_POS.z, -PI / 2.0)
	heli_blocker = {
		x = HELI_POS.x, z = HELI_POS.z, hx = 26.0, hz = 26.0, axx = 1.0, axz = 0.0, azx = 0.0, azz = 1.0,
		rad = Kit.hypot(26.0, 26.0), top = 18.0, standable = false,
	}
	blockers.append(heli_blocker)
	Dom.show_stage_msg("THE HIGHWAY IS CLEAR — REACH THE EXTRACTION HELICOPTER!")
	Dom.show_stage_msg("EXTRACTION HELICOPTER IS WAITING - REACH THE TOWN SQUARE!")
	Hud.update_ui()


static func start(_a0 = null, _a1 = null):
	if cine != null or cutscene_done:
		return false
	cine = {
		phase = "open", t = 0.0, dur = 0.0, from = null, to = null, shell = null, sFrom = null, track = 0.0,
		caption = null, snap = true, hitY = 0.0, landed = false, smashed = false,
		player = {x = Rig.camera.position.x, z = Rig.camera.position.z},
	}
	Inp.release_inputs()
	St.set_cinematic_active(true)
	Dom.set_cine_bars(true)
	queue_dialogue("heliArrival")
	set_shot_cam.callv(Kit.list(SHOT.get("open")))
	if Rig.scene and Rig.scene.get("fog"):
		saved_fog = {near = Rig.scene.get("fog").get("near"), far = Rig.scene.get("fog").get("far")}
		cam_target.near = Rig.scene.get("fog").get("near")
		cam_target.far = Rig.scene.get("fog").get("far")
	aim_focus(cine.get("player").x, cine.get("player").z)
	settle_all(0.0, true)
	Sfx.stop_music()
	music_on = false
	heli_snd = Sfx.play_loop_sfx(Sfx.sfx_heli, 0.55)
	Dom.show_cutscene_skip(skip)
	return true


static func skip():
	if cine == null:
		return
	clear_shell()
	if tank == null:
		spawn_cine_tank()
	if heli != null and not heli_dead:
		Helicopter.blast_helicopter(heli)
		heli_dead = true
		heli.parts.group.position.y = -1.2
	Sfx.stop_loop_sfx(heli_snd)
	heli_snd = null
	tank.parts.group.position = Vector3(BOSS_POS.x, 0.0, BOSS_POS.z)
	reset_dialogue()
	end_cutscene()


static func clear_shell():
	if cine == null or not cine.get("shell"):
		return
	Rig.scene.remove(cine.get("shell"))
	if cine.get("shell").get("material").get("dispose"):
		cine.get("shell").get("material").dispose()
	cine.shell = null


static func approach_angle(a, b, max_d):
	var d = fmod(b - a, PI * 2.0)
	if d > PI:
		d -= PI * 2.0
	if d < -PI:
		d += PI * 2.0
	return b if absf(d) <= max_d else a + signf(d) * max_d


static func aim_turret_at(tx, tz, rate, dt):
	var want = turret_yaw_to(tank.get("parts").get("group").position.x, tank.get("parts").get("group").position.z, tx, tz)
	tank.turretYaw = approach_angle(tank.get("turretYaw"), want, rate * dt) if rate else want
	var rel = tank.get("turretYaw") - tank.get("hullYaw")
	if absf(rel - tank.get("parts").get("turret").rotation.y) > 0.004:
		tank.turretT = 0.15
	tank.parts.turret.rotation.y = rel


static func aim_turret_at_heli(rate, dt):
	return aim_turret_at(HELI_POS.x, HELI_POS.z, rate, dt)


static func turret_forward():
	tank.turretYaw = tank.get("hullYaw") - PI / 2.0
	tank.parts.turret.rotation.y = -PI / 2.0


static func cine_tracks_dust(dt, heavy):
	cine.track += dt * (13.0 if heavy else 8.0)
	Tank.tank_moving_tick(tank)
	for w in tank.get("parts").get("wheels"):
		w.rotation.x = cine.get("track")
	var n = 3.0 if heavy else 1.0
	for i in Kit.count(n):
		if Kit.rnd() < 0.5:
			Fx.spawn_ground_puff(tank.get("parts").get("group").position.x + Mth.rand(-16.0, 16.0), tank.get("parts").get("group").position.z + Mth.rand(-12.0, 12.0), 0x6b6252, 6.0 + Kit.rnd() * 5.0 if heavy else 4.0, 5.0 if heavy else 3.0)
	Rig.add_cam_shake(2.2 if heavy else 0.5)


static func spawn_cine_tank():
	tank = Tank.spawn_tank({
		homeX = BOSS_POS.x, homeZ = BOSS_POS.z, wallX = BOSS_POS.x - 9999.0, faceX = S4_START.x,
		arena = {x0 = SQ.get("x0"), x1 = SQ.get("x1"), z0 = SQ.get("z0"), z1 = SQ.get("z1")},
		avoid = {x = HELI_POS.x, z = HELI_POS.z, r = WRECK_CLEAR},
	})
	tank.phase = "cine"
	tank.parts.group.position = Vector3(TANK_FROM.x, 0.0, TANK_FROM.z)
	tank.hullYaw = drive_yaw(TANK_FROM, TANK_FIRE)
	tank.parts.group.rotation.y = tank.get("hullYaw")
	turret_forward()
	deps.setTank.call(tank)
	return tank


static func drive_tank(u):
	tank.parts.group.position.x = lerp_(TANK_FROM.x, TANK_FIRE.x, u)
	tank.parts.group.position.z = lerp_(TANK_FROM.z, TANK_FIRE.z, u)


static func tremor_dust(dt, strength):
	cine.washT = Kit.or_(cine.get("washT"), 0.0) - dt * strength
	if cine.get("washT", NAN) > 0.0:
		return
	cine.washT = 0.07
	var z = HELI_POS.z - 40.0 - Kit.rnd() * 240.0
	Fx.spawn_ground_puff(HELI_POS.x + Mth.rand(-90.0, 90.0), z, 0x6b6252, 2.5 + Kit.rnd() * 3.0, 2.0)


static func sec(key, fallback):
	var t = Kit.or_(Cfg.data.campaign.get("tankIntro"), {})
	return t[key] if Kit.at(t, key) != null else fallback


static func run_cutscene(dt):
	cine.t += dt
	var p = cine.get("phase")
	if p == "open":
		var k = clamp01(float(cine.get("t")) / sec("openSec", 0.8))
		shot_cam(SHOT.get("open"), SHOT.get("openEnd"), smooth(k))
		aim_focus(cine.get("player").x, cine.get("player").z)
		face_action(HELI_POS.x, HELI_POS.z)
		if k >= 1.0:
			next("survey")
	elif p == "survey":
		var k = clamp01(float(cine.get("t")) / sec("surveySec", 2.6))
		shot_cam(SHOT.get("openEnd"), SHOT.get("surveyEnd"), smooth(k))
		aim_focus(lerp_(cine.get("player").x, HELI_POS.x, smooth(k)), lerp_(cine.get("player").z, HELI_POS.z, smooth(k)))
		face_action(HELI_POS.x, HELI_POS.z)
		if k >= 1.0 and not dialogue_current and not dialogue_queue.size():
			spawn_cine_tank()
			cut_to(SHOT.get("tremorA"), HELI_POS.x, HELI_POS.z - 60.0)
			next("tremor")
	elif p == "tremor":
		var k = clamp01(float(cine.get("t")) / sec("tremorSec", 2.0))
		shot_cam(SHOT.get("tremorA"), SHOT.get("tremorB"), smooth(k))
		aim_focus(HELI_POS.x, HELI_POS.z - 60.0 - 40.0 * k)
		face_action(HELI_POS.x, HELI_POS.z - 200.0)
		drive_tank(smooth(k) * 0.52)
		check_smash()
		cine_tracks_dust(dt, false)
		tremor_dust(dt, 0.4 + k)
		Rig.add_cam_shake(0.5 + 2.4 * k * k)
		if k >= 1.0:
			queue_dialogue("tankReveal")
			next("reveal")
	elif p == "reveal":
		var k = clamp01(float(cine.get("t")) / sec("revealSec", 2.2))
		shot_cam(SHOT.get("tremorB"), SHOT.get("revealEnd"), smooth(k))
		drive_tank(0.52 + 0.48 * ease_out(k))
		check_smash()
		aim_focus(lerp_(HELI_POS.x, TANK_FIRE.x, smooth(k)), lerp_(HELI_POS.z - 100.0, TANK_FIRE.z, smooth(k)))
		face_action(tank.get("parts").get("group").position.x, tank.get("parts").get("group").position.z)
		turret_forward()
		cine_tracks_dust(dt, true)
		if k >= 1.0:
			cut_to(SHOT.get("lockA"), (tank.get("parts").get("group").position.x + HELI_POS.x) / 2.0, (tank.get("parts").get("group").position.z + HELI_POS.z) / 2.0)
			next("lock")
	elif p == "lock":
		var k = clamp01(float(cine.get("t")) / sec("lockSec", 1.7))
		shot_cam(SHOT.get("lockA"), SHOT.get("lockB"), smooth(k))
		aim_turret_at_heli(1.5, dt)
		lift_heli(ease_in(k) * LIFT_Y, k)
		face_action(HELI_POS.x, HELI_POS.z)
		Rig.add_cam_shake(0.35)
		if k >= 1.0:
			cut_to(SHOT.get("fireWide"), (tank.get("parts").get("group").position.x + HELI_POS.x) / 2.0, (tank.get("parts").get("group").position.z + HELI_POS.z) / 2.0)
			queue_dialogue("pilotCutoff")
			next("fire")
	elif p == "fire":
		var k = clamp01(float(cine.get("t")) / sec("fireSec", 0.55))
		aim_turret_at_heli(0.0, dt)
		lift_heli(LIFT_Y + 3.0 * k, 1.0)
		tank.parts.cannonFlash.material.opacity = 0.1 + 0.28 * k * k
		face_action(HELI_POS.x, HELI_POS.z)
		if k >= 1.0:
			tank.parts.cannonFlash.material.opacity = 1.0
			Sfx.play_sfx(Sfx.sfx_tank_cannon, 0.95)
			Rig.add_cam_shake(3.4)
			TimeScale.add_hit_stop(0.3, 0.32)
			cine.shell = Msh.new(St.GEO.get("grenade"), Mtl.lambert({color = 0x2b2b2b, emissive = 0x883300}))
			cine.shell.scale = Vector3.ONE * 2.1
			St._v3 = tank.get("parts").get("cannonMuzzle").world_pos()
			cine.shell.position = St._v3
			cine.sFrom = {x = St._v3.x, y = St._v3.y, z = St._v3.z}
			Rig.scene.add(cine.get("shell"))
			Fx.spawn_ground_puff(St._v3.x, St._v3.z, 0x8a7f6a, 7.0, 6.0)
			next("shell")
	elif p == "shell":
		var k = clamp01(float(cine.get("t")) / sec("shellSec", 0.45))
		shot_cam(SHOT.get("fireWide"), SHOT.get("shellEnd"), k)
		cine.shell.position = Vector3(lerp_(cine.get("sFrom").x, HELI_POS.x, k), lerp_(cine.get("sFrom").y, LIFT_Y + 6.0, k), lerp_(cine.get("sFrom").z, HELI_POS.z, k))
		aim_focus(lerp_(cine.get("sFrom").x, HELI_POS.x, k), lerp_(cine.get("sFrom").z, HELI_POS.z, k))
		if k >= 1.0:
			clear_shell()
			Sfx.play_sfx(Sfx.sfx_tank_blast)
			cine.hitY = heli.get("parts").get("group").position.y
			Helicopter.blast_helicopter(heli)
			heli_dead = true
			heli.parts.group.position.y = cine.get("hitY")
			Sfx.stop_loop_sfx(heli_snd)
			heli_snd = null
			queue_dialogue("gibranReaction")
			if Kit.g(dialogue_current, "key") == "pilotCutoff":
				begin_next_dialogue()
			Rig.add_cam_shake(9.0)
			TimeScale.add_hit_stop(0.34, 0.16)
			cut_to(SHOT.get("impact"), HELI_POS.x, HELI_POS.z)
			next("crash")
	elif p == "crash":
		var dur = sec("crashSec", 1.9)
		var k = clamp01(float(cine.get("t")) / dur)
		shot_cam(SHOT.get("impact"), SHOT.get("crashEnd"), smooth(k))
		aim_focus(HELI_POS.x, HELI_POS.z)
		face_action(HELI_POS.x, HELI_POS.z)
		var fall = clamp01(cine.get("t") / (dur * 0.5))
		var g = heli.get("parts").get("group")
		g.position.y = lerp_(cine.get("hitY"), -1.2, ease_in(fall))
		g.rotation.y = -PI / 2.0 + 0.28 * fall
		g.rotation.z = 0.14 + 0.16 * sin(PI * fall)
		if fall >= 1.0 and not cine.get("landed"):
			cine.landed = true
			Rig.add_cam_shake(6.0)
			Sfx.play_sfx(Sfx.sfx_explode, 0.55)
			for i in 8:
				var a = Kit.rnd() * 6.283
				var r = 10.0 + Kit.rnd() * 22.0
				Fx.spawn_ground_puff(HELI_POS.x + sin(a) * r, HELI_POS.z + cos(a) * r, 0x7a6f5e, 5.0 + Kit.rnd() * 4.0, 3.0)
		aim_turret_at_heli(0.0, dt)
		if k >= 1.0:
			cine.from = {x = tank.get("parts").get("group").position.x, z = tank.get("parts").get("group").position.z}
			cine.to = {x = BOSS_POS.x, z = BOSS_POS.z}
			next("advance")
	elif p == "advance":
		var dur = sec("advanceSec", 2.8)
		var k = clamp01(float(cine.get("t")) / dur)
		var e = smooth(k)
		shot_cam(SHOT.get("crashEnd"), SHOT.get("advanceEnd"), e)
		tank.parts.group.position.x = lerp_(cine.get("from").x, cine.get("to").x, e)
		tank.parts.group.position.z = lerp_(cine.get("from").z, cine.get("to").z, e)
		var want_hull = drive_yaw(cine.get("from"), cine.get("to"))
		tank.hullYaw = approach_angle(tank.get("hullYaw"), want_hull, 2.4 * dt)
		tank.parts.group.rotation.y = tank.get("hullYaw")
		cine_tracks_dust(dt, false)
		aim_turret_at_heli(0.0, dt)
		aim_focus(lerp_(HELI_POS.x, tank.get("parts").get("group").position.x, e), lerp_(HELI_POS.z, tank.get("parts").get("group").position.z, e))
		face_action(tank.get("parts").get("group").position.x, tank.get("parts").get("group").position.z)
		if k >= 1.0:
			cut_to(SHOT.get("advanceEnd"), BOSS_POS.x, BOSS_POS.z)
			cine.snap = false
			next("faceOff")
	elif p == "faceOff":
		var k = clamp01(float(cine.get("t")) / sec("faceOffSec", 1.4))
		shot_cam(SHOT.get("advanceEnd"), SHOT.get("faceOffEnd"), smooth(k))
		aim_focus(BOSS_POS.x, BOSS_POS.z)
		tank.hullYaw = approach_angle(tank.get("hullYaw"), 0.0, 2.2 * dt)
		tank.parts.group.rotation.y = tank.get("hullYaw")
		if absf(tank.get("hullYaw")) > 0.01:
			cine_tracks_dust(dt, false)
		aim_turret_at(cine.get("player").x, cine.get("player").z, 1.9, dt)
		face_action(BOSS_POS.x, BOSS_POS.z)
		if k >= 1.0:
			Dom.hide_cine_caption()
			cine.caption = null
			Sfx.start_boss_music()
			music_on = true
			next("panBack")
	elif p == "panBack":
		var k = clamp01(float(cine.get("t")) / sec("panBackSec", 2.2))
		var e = smooth(clamp01(k / 0.8))
		shot_cam(SHOT.get("faceOffEnd"), SHOT.get("handoff"), e)
		aim_focus(lerp_(BOSS_POS.x, cine.get("player").x, e), lerp_(BOSS_POS.z, cine.get("player").z, e))
		face_action(BOSS_POS.x, BOSS_POS.z)
		aim_turret_at(cine.get("player").x, cine.get("player").z, 1.9, dt)
		if k >= 1.0 and not dialogue_current and not dialogue_queue.size():
			end_cutscene()
			return
	if tank != null and cine.get("phase") != "fire":
		tank.parts.cannonFlash.material.opacity *= 0.86
	settle_all(dt, cine.get("snap"))
	cine.snap = false


static func next(phase):
	cine.phase = phase
	cine.t = 0.0


static func lift_heli(y, k):
	if heli == null or heli_dead:
		return
	var g = heli.get("parts").get("group")
	g.position.y = y
	g.rotation.x = -0.1 * k
	g.rotation.z = 0.09 * sin(k * 5.4)


static func end_cutscene():
	clear_shell()
	cine = null
	cutscene_done = true
	Dom.hide_cutscene_skip()
	Dom.hide_cine_caption()
	Dom.hide_stage_radio_dialogue()
	Rig.set_cine_focus(null)
	Dom.set_cine_bars(false)
	St.set_cinematic_active(false)
	restore_fog()
	tank.hullYaw = 0.0
	tank.parts.group.rotation.y = 0.0
	tank.phase = "battle"
	tank.cd = Kit.or_(Cfg.data.campaign.bosses.tank.get("gapSec"), 5.0) + 0.8
	if not music_on:
		Sfx.start_boss_music()
		music_on = true
	Dom.show_stage_msg("A WAR TANK GUARDS THE TOWN SQUARE — DESTROY IT!")
	Hud.update_ui()


static func restore_fog():
	if saved_fog != null and Rig.scene and Rig.scene.get("fog"):
		Rig.scene.fog.near = saved_fog.get("near")
		Rig.scene.fog.far = saved_fog.get("far")
	saved_fog = null


static func update(dt = null):
	update_dialogue(dt)
	if heli != null:
		Helicopter.update_helicopter(heli, dt)
	if not heli_spawned:
		heli_arrives()
	elif cine != null:
		run_cutscene(dt)


static func reset():
	if heli != null:
		Helicopter.dispose_helicopter(heli)
		heli = null
	if heli_blocker != null:
		var hb = Kit.index_of(blockers, heli_blocker)
		if hb >= 0.0:
			blockers.remove_at(hb)
		heli_blocker = null
	heli_spawned = false
	cutscene_done = false
	heli_dead = false
	music_on = false
	clear_shell()
	cine = null
	restore_fog()
	Sfx.stop_loop_sfx(heli_snd)
	heli_snd = null
	reset_dialogue()
	Dom.hide_cutscene_skip()
	Dom.hide_cine_caption()
	Rig.set_cine_focus(null)
	Dom.set_cine_bars(false)
	St.set_cinematic_active(false)
	tank = null


static func create_tank_boss_intro(d):
	deps = d
	SQ = d.get("SQ")
	HELI_POS = d.get("HELI_POS")
	BOSS_POS = d.get("BOSS_POS")
	WRECK_CLEAR = d.get("WRECK_CLEAR")
	S4_START = d.get("S4_START")
	blockers = d.get("blockers")
	SMASH = Kit.or_(d.get("SMASH"), null)
	TANK_FIRE = {x = HELI_POS.x, z = HELI_POS.z - 130.0}
	TANK_FROM = tank_from_pos()
	SMASH_HIT_Z = SMASH.z - SMASH.get("hz") - 18.0 if SMASH else INF
	DRIVE_DIR = drive_dir_of()
	var _fn1 = func():
		return {
			active = not cine == null, phase = cine.get("phase") if cine != null else null, done = cutscene_done,
			wreckClear = WRECK_CLEAR, heliX = HELI_POS.x, heliZ = HELI_POS.z,
			caption = cine.get("caption") if cine != null else null, focus = {x = focus.x, z = focus.z},
			cam = {x = cam_off.x, y = cam_off.y, z = cam_off.z},
			heliY = heli.get("parts").get("group").position.y if heli != null else null,
			tankFrom = Kit.merge([TANK_FROM]), tankFire = Kit.merge([TANK_FIRE]),
		}
	return {
		update = update, start = start, reset = reset, skip = skip, dialogueDebug = dialogue_debug,
		currentHeli = func(): return heli, camOffset = func(): return cam_off if cine != null else null,
		cineDebug = _fn1, isHeliSpawned = func(): return heli_spawned,
		isActive = func(): return not cine == null, isDone = func(): return cutscene_done,
	}
