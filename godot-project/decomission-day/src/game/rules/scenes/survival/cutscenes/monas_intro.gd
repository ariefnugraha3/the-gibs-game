class_name GameMonasIntro
extends "res://src/game/engine/scene_hooks.gd"

# port dari src/scenes/survival/cutscenes/monasIntro.js

const Avatar = preload("res://src/game/rules/entities/avatar.gd")
const Cfg = preload("res://src/game/engine/cfg.gd")
const Dlg = preload("res://src/game/engine/dlg.gd")
const Dom = preload("res://src/game/engine/dom.gd")
const Fx = preload("res://src/game/engine/fx.gd")
const Inp = preload("res://src/game/engine/inp.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Lighting = preload("res://src/game/engine/lighting.gd")
const Mth = preload("res://src/game/rules/core/mth.gd")
const PauseMenu = preload("res://src/game/engine/pause_menu.gd")
const Rig = preload("res://src/game/engine/rig.gd")
const Robots = preload("res://src/game/rules/entities/robots.gd")
const SceneMan = preload("res://src/game/rules/core/scene_man.gd")
const Sfx = preload("res://src/game/engine/sfx.gd")
const St = preload("res://src/game/rules/core/st.gd")
const Survival = preload("res://src/game/rules/scenes/survival/survival.gd")
const SurvivalWorld = preload("res://src/game/rules/scenes/survival/survival_world.gd")
const V3 = preload("res://src/game/engine/v3.gd")

static var PLAZA = null
static var CITY_FOCUS = null
static var HORDE_FOCUS = null
static var RUN_PATH = null
static var SEG = null
static var PATH_LEN = null
static var MARCH = null
static var SIDE = null
static var RUN_U = null
static var CHASE_LAG = null
static var CHASE_OFF = null
static var cam_off = null
static var SHOT = null
static var CAP = null
static var cine = null
static var chasers = null
static var army = null
static var eye_h = null
static var step_t = null
static var march_t = null
static var survival_intro_scene = null


static func _boot():
	PLAZA = {x = 0.0, z = 120.0}
	CITY_FOCUS = {x = 260.0, z = 143.0}
	HORDE_FOCUS = {x = 520.0, z = 285.0}
	RUN_PATH = [{x = 520.0, z = 285.0}, {x = 300.0, z = 164.0}, {x = 150.0, z = 82.0}, {x = 70.0, z = 104.0}, PLAZA]
	SEG = []
	PATH_LEN = 0.0
	for i in range(1, RUN_PATH.size()):
		var d = Kit.hypot(RUN_PATH[i].x - RUN_PATH[i - 1].x, RUN_PATH[i].z - RUN_PATH[i - 1].z)
		SEG.append(d)
		PATH_LEN += d
	var _fn1 = func():
		var dx = RUN_PATH[2].x - RUN_PATH[0].x
		var dz = RUN_PATH[2].z - RUN_PATH[0].z
		var l = Kit.or_(Kit.hypot(dx, dz), 1.0)
		return {x = dx / l, z = dz / l}
	MARCH = _fn1.call()
	SIDE = {x = -MARCH.z, z = MARCH.x}
	RUN_U = {
		city = [0.0, 0.16], flee = [0.16, 0.5], pursuit = [0.5, 0.7], horde = [0.7, 0.76],
		refuge = [0.76, 0.97], arrive = [0.97, 1.0],
	}
	CHASE_LAG = [0.075, 0.105, 0.14, 0.175]
	CHASE_OFF = [-14.0, 12.0, -20.0, 18.0]
	cam_off = {x = -70.7, y = 116.0, z = 70.7}
	SHOT = {
		cityA = [70.0, 700.0, 620.0, 700.0, 2600.0], cityB = [80.0, 665.0, 585.0, 640.0, 2500.0],
		fleeA = [331.0, 150.0, 74.0, 200.0, 1700.0], fleeB = [318.0, 118.0, 46.0, 170.0, 1500.0],
		pursuit = [241.0, 112.0, 40.0, 170.0, 1450.0], hordeA = [225.0, 235.0, 78.0, 220.0, 1800.0],
		hordeB = [258.0, 180.0, 40.0, 190.0, 1600.0], refugeA = [61.0, 150.0, 80.0, 200.0, 1650.0],
		refugeB = [55.0, 108.0, 44.0, 170.0, 1500.0], arrive = [250.0, 88.0, 34.0, 160.0, 1400.0],
		turnEnd = [200.0, 96.0, 30.0, 160.0, 1400.0], stand = [241.0, 68.0, 22.0, 150.0, 1350.0],
		standIn = [241.0, 54.0, 18.0, 140.0, 1250.0],
	}
	CAP = Dlg.dialogue_map("survival.monasIntro.captions")
	cine = null
	chasers = []
	army = []
	eye_h = 11.4
	step_t = 0.0
	march_t = 0.0
	survival_intro_scene = GameMonasIntro.new()


func _init():
	_hk = {id = true, lights_key = true, cam_offset = true, enter = true, exit = true, restart_scene = true, cheat_skip_to_wave = true, update_mode = true, player_collide = true, ground_height = true, bullet_blocked = true, grenade_collide = true, robot_ai = true, clamp_robot = true, clamp_drop_pos = true, hud_status = true, radar_landmarks = true}


static func run_at(u):
	var d = u * PATH_LEN
	if d <= 0.0:
		return {x = RUN_PATH[0].x + MARCH.x * d, z = RUN_PATH[0].z + MARCH.z * d}
	for i in SEG.size():
		if d <= SEG[i] or i == SEG.size() - 1.0:
			var k = minf(1.0, float(d) / SEG[i])
			var a = RUN_PATH[i]
			var b = RUN_PATH[i + 1]
			return {x = a.x + (b.x - a.x) * k, z = a.z + (b.z - a.z) * k}
		d -= SEG[i]
	return Kit.merge([PLAZA])


static func set_shot_cam(az_deg, dist, height, fog_near, fog_far):
	var a = az_deg * PI / 180.0
	cam_off.x = sin(a) * dist
	cam_off.z = cos(a) * dist
	cam_off.y = height
	if fog_near != null and Rig.scene and Rig.scene.get("fog"):
		Rig.scene.fog.near = fog_near
		Rig.scene.fog.far = fog_far


static func shot_cam(a, b, k):
	set_shot_cam(lerp_(a[0], b[0], k), lerp_(a[1], b[1], k), lerp_(a[2], b[2], k), lerp_(a[3], b[3], k), lerp_(a[4], b[4], k))


static func lerp_(a, b, k):
	return a + (b - a) * k


static func ease_out(k):
	return 1.0 - (1.0 - k) * (1.0 - k)


static func ease_in(k):
	return k * k


static func smooth(k):
	return k * k * (3.0 - 2.0 * k)


static func make_actor(cls, x, z):
	var built = Robots.build_robot_mesh(cls)
	var g = built.get("group")
	if Cfg.data.robot.classes[cls].scale != 1.0:
		g.scale = Vector3.ONE * Cfg.data.robot.classes[cls].scale
	g.position = Vector3(x, 0.0, z)
	Rig.scene.add(g)
	return {
		mesh = g, rig = built.get("rig"), kind = cls, scl = Cfg.data.robot.classes[cls].scale,
		phase = Kit.rnd() * 6.28, speed = 0.6, moving = true, state = "chasing", ranged = cls != "C",
		aiming = false, fireCd = 9.0, clawSide = 1.0, spawn = {x = x, z = z}, land = {x = x, z = z},
	}


static func face_actor(a, tx, tz):
	a.get("mesh").look_to(tx, a.get("mesh").position.y, tz)


static func build_cast():
	var s = Kit.or_(Cfg.data.survival.get("intro"), {})
	var n = maxf(6.0, floorf(Kit.or_(s.get("hordeCount"), 28.0)))
	var cols = 7.0
	var gapc = 26.0
	var gapr = 34.0
	var l0 = {x = 500.0, z = 274.0}
	for i in Kit.count(n):
		var r = floorf(i / cols)
		var c = fmod(i, cols)
		var off = (c - (cols - 1.0) / 2.0) * gapc
		var land = {
			x = clampf(l0.x - MARCH.x * (r * gapr) + SIDE.x * off, -SurvivalWorld.PARK.get("hx") + 26.0, SurvivalWorld.PARK.get("hx") - 26.0),
			z = clampf(l0.z - MARCH.z * (r * gapr) + SIDE.z * off, -SurvivalWorld.PARK.get("hz") + 26.0, SurvivalWorld.PARK.get("hz") - 26.0),
		}
		var spawn = {x = land.x - MARCH.x * 150.0, z = land.z - MARCH.z * 150.0}
		var a = make_actor("B" if fmod(i, 9.0) == 4.0 else "C", spawn.x, spawn.z)
		a.spawn = spawn
		a.land = land
		a.state = "waiting"
		a.moving = false
		a.rank = r
		a.col = c
		a.delay = 0.05 + i * 0.055 + Kit.rnd() * 0.05
		a.jumpDur = 1.0 + Kit.rnd() * 0.15
		a.jt = 0.0
		a.stopD = 205.0 + r * 40.0 + absf(off) * 0.12
		face_actor(a, land.x + MARCH.x * 10.0, land.z + MARCH.z * 10.0)
		army.append(a)
	for i in CHASE_LAG.size():
		var p = run_at(-CHASE_LAG[i])
		var a = make_actor("C", p.x + SIDE.x * CHASE_OFF[i], p.z + SIDE.z * CHASE_OFF[i])
		a.lag = CHASE_LAG[i]
		a.side = CHASE_OFF[i]
		a.speed = 0.85
		chasers.append(a)


static func dispose_cast():
	for a in army + chasers:
		Robots.dispose_robot(a)
		Rig.scene.remove(a.get("mesh"))
	army = []
	chasers = []


static func begin_survival_intro():
	eye_h = Cfg.data.player.eyeHeight
	Inp.release_inputs()
	St.set_cinematic_active(true)
	Dom.set_cine_bars(true)
	Rig.set_cine_focus(null)
	St.set_paused(false)
	if Avatar.avatar_group:
		Avatar.avatar_group.visible = true
	var p0 = run_at(0.0)
	Rig.camera.position = Vector3(p0.x, eye_h, p0.z)
	Rig.camera.quaternion = Quaternion(0.0, 0.0, 0.0, 1.0)
	set_shot_cam.callv(Kit.list(SHOT.get("cityA")))
	cut_to(CITY_FOCUS.x, CITY_FOCUS.z)
	cine = {phase = "city", t = 0.0, u = 0.0, live = false, caption = null, turnK = 0.0}
	step_t = 0.1
	march_t = 0.0


static func skip_survival_intro():
	if cine != null:
		finish_survival_intro()


static func cut_to(x, z):
	return Rig.set_cine_focus(x, z, true)


static func face_hero(tx, tz):
	if Inp.aim_point != null:
		Inp.aim_point = Vector3(tx, Rig.camera.position.y - eye_h, tz)


static func move_hero(u, dt, running):
	var p = run_at(u)
	var dx = p.x - Rig.camera.position.x
	var dz = p.z - Rig.camera.position.z
	Rig.camera.position = Vector3(p.x, eye_h, p.z)
	cine.u = u
	if running and dx * dx + dz * dz > 0.01:
		face_hero(p.x + dx * 40.0, p.z + dz * 40.0)
	if not running:
		return
	step_t -= dt
	if step_t <= 0.0:
		step_t = 0.27
		Sfx.play_sfx(Sfx.sfx_footstep, 0.5)
		Fx.spawn_ground_puff(p.x + Mth.rand(-3.0, 3.0), p.z + Mth.rand(-3.0, 3.0), 0x8a7a5e, 3.2, 0.6)


static func update_chasers(dt):
	for a in chasers:
		var p = run_at(cine.get("u") - a.get("lag"))
		var nx = clampf(p.x + SIDE.x * a.get("side"), -SurvivalWorld.PARK.get("hx") + 18.0, SurvivalWorld.PARK.get("hx") - 18.0)
		var nz = clampf(p.z + SIDE.z * a.get("side"), -SurvivalWorld.PARK.get("hz") + 18.0, SurvivalWorld.PARK.get("hz") - 18.0)
		var dx = nx - a.get("mesh").position.x
		var dz = nz - a.get("mesh").position.z
		a.moving = dx * dx + dz * dz > 0.02
		a.mesh.position = Vector3(nx, 0.0, nz)
		var _p1 := V3.of(a.mesh.position)
		SurvivalWorld.resolve_obstacles(_p1, 3.5, 0.0)
		a.mesh.position = _p1.v()
		if a.get("moving"):
			face_actor(a, nx + dx * 40.0, nz + dz * 40.0)
		else:
			face_actor(a, PLAZA.x, PLAZA.z)
		Robots.animate_robot_rig(a, dt)


static func update_army(dt, step_, active):
	var s = Kit.or_(Cfg.data.survival.get("intro"), {})
	var spd = Kit.or_(s.get("hordeSpeed"), 0.6)
	var any_marching = false
	for a in army:
		if a.get("state") == "waiting":
			if not active:
				Robots.animate_robot_rig(a, dt)
				continue
			a.delay -= dt
			if a.get("delay", NAN) <= 0.0:
				a.state = "jumping"
				a.jt = 0.0
				if fmod(a.get("rank"), 2.0) == 0.0 and fmod(a.get("col"), 3.0) == 0.0:
					Sfx.play_sfx(Sfx.sfx_robot_spawn, 0.32)
			Robots.animate_robot_rig(a, dt)
			continue
		if a.get("state") == "jumping":
			a.jt += float(dt) / a.get("jumpDur")
			var t = minf(1.0, a.get("jt"))
			a.mesh.position = Vector3(a.get("spawn").x + (a.get("land").x - a.get("spawn").x) * t, 0.0, a.get("spawn").z + (a.get("land").z - a.get("spawn").z) * t)
			a.mesh.position.y = sin(PI * t) * (SurvivalWorld.FENCE_H + 16.0)
			face_actor(a, a.get("land").x + MARCH.x * 10.0, a.get("land").z + MARCH.z * 10.0)
			if t >= 1.0:
				a.state = "chasing"
				a.mesh.position.y = 0.0
				Fx.spawn_ground_puff(a.get("mesh").position.x, a.get("mesh").position.z, 0x8a7a5e, 13.0, 0.6)
				Rig.add_cam_shake(0.7)
			Robots.animate_robot_rig(a, dt)
			continue
		var d = Kit.hypot(a.get("mesh").position.x - PLAZA.x, a.get("mesh").position.z - PLAZA.z)
		a.moving = d > a.get("stopD", NAN)
		if a.get("moving"):
			a.mesh.position.x += MARCH.x * spd * step_
			a.mesh.position.z += MARCH.z * spd * step_
			var _p1 := V3.of(a.mesh.position)
			SurvivalWorld.resolve_obstacles(_p1, 3.5, 0.0)
			a.mesh.position = _p1.v()
			face_actor(a, a.get("mesh").position.x + MARCH.x * 10.0, a.get("mesh").position.z + MARCH.z * 10.0)
			any_marching = true
		else:
			face_actor(a, PLAZA.x, PLAZA.z)
		Robots.animate_robot_rig(a, dt)
	if any_marching:
		march_t -= dt
		if march_t <= 0.0:
			march_t = 0.5
			Sfx.play_sfx(Sfx.sfx_robot_step, 0.5)
			Rig.add_cam_shake(0.45)


static func finish_survival_intro():
	cine = null
	Dom.hide_cutscene_skip()
	Dom.hide_cine_caption()
	St.set_cinematic_active(false)
	Dom.set_cine_bars(false)
	Rig.set_cine_focus(null)
	Sfx.stop_music()
	dispose_cast()
	Lighting.apply_light_preset(Rig.scene, "outdoor")
	if Avatar.avatar_group:
		Avatar.avatar_group.visible = true
	SceneMan.set_scene(Survival.survival_scene, {fresh = true})
	St.set_paused(true)
	PauseMenu.show_start_prompt()


func id():
	return "survival-intro"


func lights_key():
	return "survival"


func cam_offset():
	return cam_off


func enter(_a0 = null):
	SurvivalWorld.ensure_park_world()
	Lighting.apply_light_preset(Rig.scene, "outdoor")
	if not army.size() and not chasers.size():
		build_cast()
	var p0 = run_at(0.0)
	Rig.camera.position = Vector3(p0.x, Cfg.data.player.eyeHeight, p0.z)
	Rig.camera.quaternion = Quaternion(0.0, 0.0, 0.0, 1.0)


func exit():
	cine = null
	Dom.hide_cutscene_skip()
	Dom.hide_cine_caption()
	St.set_cinematic_active(false)
	Dom.set_cine_bars(false)
	Rig.set_cine_focus(null)
	Sfx.stop_music()
	dispose_cast()
	Lighting.apply_light_preset(Rig.scene, "outdoor")
	if Avatar.avatar_group:
		Avatar.avatar_group.visible = true


func restart_scene():
	return Survival.survival_scene


func cheat_skip_to_wave(n = null):
	SceneMan.set_scene(Survival.survival_scene, {fresh = true})
	return Survival.survival_scene.cheat_skip_to_wave(n)


func update_mode(dt = null, step_ = null):
	if cine == null:
		return
	if not cine.get("live"):
		cine.live = true
		Dom.show_cutscene_skip(skip_survival_intro)
	var i = Kit.or_(Cfg.data.survival.get("intro"), {})
	var st = step_ if step_ != null else dt * 60.0
	cine.t += dt
	var u = func(name_, k): return lerp_(RUN_U[name_][0], RUN_U[name_][1], k)
	var say = func(text):
		if not Kit.same(cine.get("caption"), text):
			cine.caption = text
			Dom.show_cine_caption(text)
	if cine.get("phase") == "city":
		var k = minf(1.0, float(cine.get("t")) / Kit.or_(i.get("citySec"), 2.8))
		say.call(CAP.get("city"))
		shot_cam(SHOT.get("cityA"), SHOT.get("cityB"), k)
		move_hero(u.call("city", ease_in(k)), dt, true)
		update_chasers(dt)
		update_army(dt, st, false)
		if k >= 1.0:
			cine.phase = "flee"
			cine.t = 0.0
			set_shot_cam.callv(Kit.list(SHOT.get("fleeA")))
			cut_to(Rig.camera.position.x, Rig.camera.position.z)
			Rig.set_cine_focus(null)
	elif cine.get("phase") == "flee":
		var k = minf(1.0, float(cine.get("t")) / Kit.or_(i.get("fleeSec"), 3.0))
		say.call(CAP.get("flee"))
		shot_cam(SHOT.get("fleeA"), SHOT.get("fleeB"), smooth(k))
		move_hero(u.call("flee", k), dt, true)
		update_chasers(dt)
		update_army(dt, st, false)
		if k >= 1.0:
			cine.phase = "pursuit"
			cine.t = 0.0
	elif cine.get("phase") == "pursuit":
		var k = minf(1.0, float(cine.get("t")) / Kit.or_(i.get("pursuitSec"), 1.8))
		shot_cam(SHOT.get("fleeB"), SHOT.get("pursuit"), smooth(k))
		move_hero(u.call("pursuit", k), dt, true)
		update_chasers(dt)
		update_army(dt, st, false)
		if k >= 1.0:
			cine.phase = "horde"
			cine.t = 0.0
			set_shot_cam.callv(Kit.list(SHOT.get("hordeA")))
			cut_to(HORDE_FOCUS.x, HORDE_FOCUS.z)
			Sfx.start_battle_music()
	elif cine.get("phase") == "horde":
		var k = minf(1.0, float(cine.get("t")) / Kit.or_(i.get("hordeSec"), 4.2))
		say.call(CAP.get("horde"))
		shot_cam(SHOT.get("hordeA"), SHOT.get("hordeB"), smooth(k))
		move_hero(u.call("horde", k), dt, true)
		update_chasers(dt)
		update_army(dt, st, true)
		if k >= 1.0:
			cine.phase = "refuge"
			cine.t = 0.0
			set_shot_cam.callv(Kit.list(SHOT.get("refugeA")))
			cut_to(Rig.camera.position.x, Rig.camera.position.z)
			Rig.set_cine_focus(null)
	elif cine.get("phase") == "refuge":
		var k = minf(1.0, float(cine.get("t")) / Kit.or_(i.get("refugeSec"), 2.2))
		say.call(CAP.get("refuge"))
		shot_cam(SHOT.get("refugeA"), SHOT.get("refugeB"), smooth(k))
		move_hero(u.call("refuge", k), dt, true)
		update_chasers(dt)
		update_army(dt, st, true)
		if k >= 1.0:
			cine.phase = "arrive"
			cine.t = 0.0
	elif cine.get("phase") == "arrive":
		var k = minf(1.0, float(cine.get("t")) / Kit.or_(i.get("arriveSec"), 1.8))
		shot_cam(SHOT.get("refugeB"), SHOT.get("arrive"), smooth(k))
		move_hero(u.call("arrive", ease_out(k)), dt, k < 0.85)
		update_chasers(dt)
		update_army(dt, st, true)
		if k >= 1.0:
			cine.phase = "turn"
			cine.t = 0.0
			Sfx.play_sfx(Sfx.sfx_switch, 0.7)
	elif cine.get("phase") == "turn":
		var k = minf(1.0, float(cine.get("t")) / Kit.or_(i.get("turnSec"), 2.6))
		say.call(CAP.get("turn"))
		shot_cam(SHOT.get("arrive"), SHOT.get("turnEnd"), smooth(k))
		Rig.camera.position = Vector3(PLAZA.x, eye_h, PLAZA.z)
		cine.u = 1.0
		var e = smooth(k)
		face_hero(lerp_(0.0, RUN_PATH[0].x, e), lerp_(0.0, RUN_PATH[0].z, e))
		update_chasers(dt)
		update_army(dt, st, true)
		if k >= 1.0:
			cine.phase = "stand"
			cine.t = 0.0
	elif cine.get("phase") == "stand":
		var k = minf(1.0, float(cine.get("t")) / Kit.or_(i.get("standSec"), 3.4))
		if k > 0.18:
			say.call(CAP.get("stand"))
		shot_cam(SHOT.get("stand"), SHOT.get("standIn"), smooth(k))
		Rig.camera.position = Vector3(PLAZA.x, eye_h, PLAZA.z)
		face_hero(RUN_PATH[0].x, RUN_PATH[0].z)
		update_chasers(dt)
		update_army(dt, st, true)
		if k >= 1.0:
			cine.phase = "settle"
			cine.t = 0.0
	elif cine.get("phase") == "settle":
		var k = minf(1.0, float(cine.get("t")) / Kit.or_(i.get("settleSec"), 1.4))
		var e = smooth(k)
		var f = Lighting.LIGHT_PRESETS.get("outdoor")
		cam_off.x = lerp_(SHOT.get("standIn")[1] * sin(SHOT.get("standIn")[0] * PI / 180.0), Rig.CAM_OFF_DEFAULT.x, e)
		cam_off.z = lerp_(SHOT.get("standIn")[1] * cos(SHOT.get("standIn")[0] * PI / 180.0), Rig.CAM_OFF_DEFAULT.z, e)
		cam_off.y = lerp_(SHOT.get("standIn")[2], Rig.CAM_OFF_DEFAULT.y, e)
		if Rig.scene and Rig.scene.get("fog"):
			Rig.scene.fog.near = lerp_(SHOT.get("standIn")[3], f.get("fogNear"), e)
			Rig.scene.fog.far = lerp_(SHOT.get("standIn")[4], f.get("fogFar"), e)
		Rig.camera.position = Vector3(PLAZA.x, eye_h, PLAZA.z)
		face_hero(RUN_PATH[0].x, RUN_PATH[0].z)
		update_chasers(dt)
		update_army(dt, st, true)
		if k > 0.25:
			Dom.hide_cine_caption()
		Sfx.duck_music(1.0 - e)
		if k >= 1.0:
			finish_survival_intro()


func player_collide(_a0 = null, _a1 = null, _a2 = null, _a3 = null):
	pass


func ground_height(_a0 = null, _a1 = null, _a2 = null):
	return 0.0


func bullet_blocked(_a0 = null):
	return false


func grenade_collide(_a0 = null, _a1 = null, _a2 = null):
	pass


func robot_ai(_a0 = null, _a1 = null, _a2 = null):
	return {skip = true}


func clamp_robot(_a0 = null, _a1 = null, _a2 = null):
	pass


func clamp_drop_pos(x = null, z = null):
	return [x, z]


func hud_status():
	return ""


func radar_landmarks(_a0 = null):
	pass
