extends RefCounted

# port dari src/scenes/campaign/stages/stage5/runtime.js

const AsciiCine = preload("res://src/game/engine/ascii_cine.gd")
const Avatar = preload("res://src/game/rules/entities/avatar.gd")
const CampCommon = preload("res://src/game/rules/scenes/campaign/utility/camp_common.gd")
const Cfg = preload("res://src/game/engine/cfg.gd")
const Coll = preload("res://src/game/engine/coll.gd")
const Crates = preload("res://src/game/rules/entities/crates.gd")
const Dlg = preload("res://src/game/engine/dlg.gd")
const Dom = preload("res://src/game/engine/dom.gd")
const Fx = preload("res://src/game/engine/fx.gd")
const Gore = preload("res://src/game/rules/entities/gore.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Mth = preload("res://src/game/rules/core/mth.gd")
const Palette = preload("res://src/game/engine/palette_.gd")
const Rig = preload("res://src/game/engine/rig.gd")
const Sfx = preload("res://src/game/engine/sfx.gd")
const St = preload("res://src/game/rules/core/st.gd")
const Stage5Highway = preload("res://src/game/rules/scenes/campaign/stages/stage5/stage5_highway.gd")
const Stage5Loco = preload("res://src/game/rules/scenes/campaign/stages/stage5/stage5_loco.gd")
const Stage5World = preload("res://src/game/rules/scenes/campaign/stages/stage5/stage5_world.gd")
const Train = preload("res://src/game/rules/entities/train.gd")
const V3 = preload("res://src/game/engine/v3.gd")

static var STAGE5_DIALOGUE = null
static var phase = null
static var complete = null
static var cine = null
static var cine_cam = null
static var sub = null
static var sub_fade_pending = null
static var dialogue_current = null
static var dialogue_queue = null
static var dialogue_seen = null
static var dialogue_t = null
static var dialogue_chars = null
static var train_loop = null
static var etrain = null
static var et_cars_killed = null
static var et_launched = null
static var et_wrecks = null
static var boarding_jumps = null
static var _mount = null
static var ride_t = null
static var train_speed = null


static func _boot():
	STAGE5_DIALOGUE = Dlg.dialogue_map("campaign.stage5.lines")
	phase = "opening"
	complete = false
	cine = null
	cine_cam = {x = Rig.CAM_OFF_DEFAULT.x, y = Rig.CAM_OFF_DEFAULT.y, z = Rig.CAM_OFF_DEFAULT.z}
	sub = null
	sub_fade_pending = false
	dialogue_current = null
	dialogue_queue = []
	dialogue_seen = {}
	dialogue_t = 0.0
	dialogue_chars = 0.0
	train_loop = null
	etrain = {
		mode = "idle", t = 0.0, passes = 0.0, car = -1.0, spawned = 0.0, ramp = 0.0, boom = 0.0,
		boardersSpawned = false,
	}
	et_cars_killed = 0.0
	et_launched = false
	et_wrecks = []
	boarding_jumps = []
	_mount = Vector3()
	ride_t = 0.0
	train_speed = 0.0


static func set_phase(p):
	phase = p


static func set_complete(v):
	complete = v


static func set_cine(c):
	cine = c


static func cleanup_cine(reveal_sec = 0.0):
	if reveal_sec == null:
		reveal_sec = 0.0
	cine = null
	AsciiCine.drop()
	Dom.hide_cutscene_skip()
	Rig.set_cine_focus(null)
	Dom.set_cine_bars(false)
	Dom.set_cine_fade(0.0, reveal_sec)
	St.set_cinematic_active(false)
	Avatar.set_avatar_radio_pose(false)


static func sub_fade_sec():
	var v = Kit.g(Cfg.data.campaign.get("stage5"), "subSceneFadeSec")
	return v if Kit.is_num(v) else 0.5


static func enter_sub(next, opts = {}):
	if sub and sub.has_hook("exit"):
		sub.exit()
	sub = next
	if opts.get("fade") == false:
		sub_fade_pending = false
	else:
		Dom.set_cine_fade(1.0, 0.0)
		sub_fade_pending = true
	if next and next.get("enter"):
		next.enter.call(opts)


static func update_sub_fade():
	if not sub_fade_pending:
		return
	sub_fade_pending = false
	Dom.set_cine_fade(0.0, sub_fade_sec())


static func reset_sub():
	sub = null
	sub_fade_pending = false


static func render_dialogue():
	if not dialogue_current:
		Dom.hide_stage_radio_dialogue()
		return
	dialogue_chars = maxf(0.0, minf(dialogue_current.get("text").length(), Kit.i32(dialogue_chars)))
	Dom.show_stage_radio_dialogue(dialogue_current.get("speaker"), Kit.substr(dialogue_current.get("text"), 0.0, dialogue_chars), dialogue_chars < dialogue_current.get("text").length())


static func next_dialogue():
	dialogue_current = Kit.or_(dialogue_queue.pop_front(), null)
	dialogue_t = 0.0
	dialogue_chars = 0.0
	render_dialogue()


static func queue_dialogue(key, repeat = false):
	var line = STAGE5_DIALOGUE[key]
	if not line or not repeat and dialogue_seen.has(Kit.nk(key)):
		return false
	if not repeat:
		dialogue_seen[key] = true
	dialogue_queue.append(Kit.merge([{key = key}, line]))
	if not dialogue_current:
		next_dialogue()
	return true


static func update_dialogue(dt):
	if not dialogue_current:
		return
	var d = Cfg.data.campaign.dialogue
	dialogue_t += dt
	while dialogue_current:
		var sec = dialogue_current.get("text").length() / maxf(1.0, d.get("cps")) + maxf(0.0, d.get("holdSec"))
		if dialogue_t < sec:
			dialogue_chars = floorf(dialogue_t * maxf(1.0, d.get("cps")))
			render_dialogue()
			return
		dialogue_chars = dialogue_current.get("text").length()
		render_dialogue()
		dialogue_t -= sec
		next_dialogue()


static func reset_dialogue():
	dialogue_current = null
	dialogue_queue = []
	dialogue_seen = {}
	dialogue_t = 0.0
	dialogue_chars = 0.0
	Dom.hide_stage_radio_dialogue()


static func dialogue_idle():
	return not dialogue_current and not dialogue_queue.size()


static func dialogue_current_line():
	return dialogue_current


static func dialogue_char_count():
	return dialogue_chars


static func spawn_one(cls, x, z, encounter, active = true):
	CampCommon.spawn_campaign_robot(x, z, 5.0, cls, active)
	var r = St.robots[St.robots.size() - 1]
	r.encounter = encounter
	return r


static func start_train_loop():
	if Kit.truthy(train_loop):
		return
	train_loop = Sfx.play_loop_sfx(Sfx.sfx_train, 0.42)


static func stop_train_loop():
	if Kit.truthy(train_loop):
		Sfx.stop_loop_sfx(train_loop)
		train_loop = null


static func et_car_total():
	return Stage5World.ET_CARGO_CARS


static func et_consist_done():
	return et_cars_killed >= Stage5World.ET_CARGO_CARS and etrain.get("mode") == "idle"


static func reset_enemy_train():
	etrain = {
		mode = "idle", t = 0.0, passes = 0.0, car = -1.0, spawned = 0.0, ramp = 0.0, boom = 0.0,
		boardersSpawned = false,
	}
	et_cars_killed = 0.0
	et_launched = false
	et_wrecks = []
	boarding_jumps = []
	Stage5Loco.reset_loco_boss()
	Stage5World.park_enemy_train()


static func send_enemy_flyby():
	if Stage5World.enemy_train == null or etrain.get("mode") != "idle":
		return false
	etrain.mode = "flyby"
	etrain.t = 0.0
	etrain.passes += 1.0
	Stage5World.reset_enemy_cars()
	Stage5World.enemy_train.group.visible = true
	Stage5World.enemy_train.group.position = Vector3(Stage5World.ET_ENTER_X, 0.0, Stage5World.ENEMY_TRACK_Z)
	start_train_loop()
	Rig.add_cam_shake(1.4)
	return true


static func enemy_car_mix(n):
	var ratio = maxf(0.0, minf(0.5, Kit.nn(Stage5World.et_cfg().get("classARatio"), 0.34)))
	var a = minf(floorf((maxf(1.0, n) - 1.0) / 2.0), floorf(n * ratio + 0.5))
	return {A = a, B = n - a}


static func rand_int(lo, hi):
	return lo + floorf(Kit.rnd() * (maxf(lo, hi) - lo + 1.0))


static func smooth_k(k):
	return k * k * (3.0 - 2.0 * k)


static func ease_in_out(k):
	return 4.0 * k * k * k if k < 0.5 else 1.0 - pow(-2.0 * k + 2.0, 3.0) / 2.0


static func car_align_x(i):
	return Stage5World.TRAIN_BASE_X - Stage5World.enemy_car_offset_x(i)


static func consist_enter_x():
	return car_align_x(0.0) - (Stage5World.ET_CARGO_CARS * Stage5World.ET_STEP + Stage5World.ET_LEN + Kit.nn(Stage5World.et_cfg().get("entryMargin"), 260.0))


static func slot_local(car_idx, k, n, out):
	var spacing = Kit.nn(Stage5World.et_cfg().get("slotSpacing"), 13.0)
	out.x = Stage5World.enemy_car_offset_x(car_idx) + (k - (n - 1.0) / 2.0) * spacing
	out.z = Stage5World.ET_HALF - 3.2 if fmod(k, 2.0) else Stage5World.ET_HALF - 7.4
	return out


static func boarder_slot_local(car_idx, k, n, out):
	var c = boarder_cfg()
	var spacing = Kit.nn(c.get("slotSpacing"), 12.0)
	out.x = Stage5World.enemy_car_offset_x(car_idx) + (k - (n - 1.0) / 2.0) * spacing
	out.z = Stage5World.ET_HALF - maxf(2.0, Kit.nn(c.get("stagingInset"), 6.0))
	return out


static func spawn_car_robots(car_idx):
	var c = Stage5World.et_cfg()
	var slot = {x = 0.0, z = 0.0}
	var n = rand_int(c.get("perCarMin"), c.get("perCarMax"))
	var mix = enemy_car_mix(n)
	var k = 0.0
	for cls in ["B", "A"]:
		var i = 0.0
		while i < mix[cls]:
			slot_local(car_idx, k, n, slot)
			var r = spawn_one(cls, Stage5World.enemy_train.get("group").position.x + slot.x, Stage5World.enemy_train.get("group").position.z + slot.z, "etrain-%s" % [Kit.s(car_idx)])
			r.mounted = true
			r.state = "mounted"
			r.moving = false
			r.aiming = false
			r.etCar = car_idx
			r.etSlot = {x = slot.x, z = slot.z}
			r["range"] = Kit.nn(c.get("fireRangeMeters"), 13.0) * Cfg.CAMP_M
			r.invuln = true
			r.mesh.visible = false
			i += 1.0
			k += 1.0
	return n


static func boarder_cfg():
	return Kit.or_(Stage5World.et_cfg().get("boarders"), {})


static func spawn_staged_car_boarders(car_idx):
	var c = boarder_cfg()
	if c.get("enabled") == false:
		return 0.0
	var min_ = maxf(0.0, Kit.nn(c.get("perCarMin"), 2.0))
	var max_ = maxf(min_, Kit.nn(c.get("perCarMax"), 3.0))
	var n = rand_int(min_, max_)
	if n <= 0.0:
		return 0.0
	var slot = {x = 0.0, z = 0.0}
	var target_span = maxf(6.0, Stage5World.TRAIN_X1 - Stage5World.TRAIN_X0 - 22.0)
	for k in Kit.count(n):
		var lane = k - (n - 1.0) / 2.0
		boarder_slot_local(car_idx, k, n, slot)
		var tx = maxf(Stage5World.TRAIN_X0 + 8.0, minf(Stage5World.TRAIN_X1 - 8.0, Stage5World.TRAIN_BASE_X + lane * minf(14.0, target_span / maxf(1.0, n)) + Mth.rand(-3.0, 3.0)))
		var tz = Stage5World.TRAIN_CENTER_Z + Mth.rand(-5.5, 5.5)
		var r = spawn_one("C", Stage5World.enemy_train.get("group").position.x + slot.x, Stage5World.enemy_train.get("group").position.z + slot.z, "boarding-%s" % [Kit.s(car_idx)], false)
		r.mounted = true
		r.state = "mounted"
		r.moving = false
		r.aiming = false
		r.etCar = car_idx
		r.etSlot = {x = slot.x, z = slot.z}
		r.boardingCar = car_idx
		r.boardingPending = true
		r.boardingJump = false
		r.boardingPhase = "sealed"
		r.boardingLaunchFx = false
		r.boardingTarget = {x = tx, z = tz, side = (-1.0 if fmod(k, 2.0) else 1.0) * Kit.nn(c.get("sideArc"), 7.0)}
		r.invuln = true
		r.mesh.visible = false
	return n


static func launch_car_boarders(car_idx):
	var c = boarder_cfg()
	var n = 0.0
	for z in St.robots:
		if z.get("stage") != 5.0 or not z.get("mounted") or not Kit.same(z.get("etCar"), car_idx) or not z.get("boardingPending"):
			continue
		var target = z.get("boardingTarget")
		if target == null:
			continue
		var inside = {
			x = Stage5World.enemy_train.get("group").position.x + z.get("etSlot").x, y = 0.0,
			z = Stage5World.enemy_train.get("group").position.z + z.get("etSlot").z,
		}
		var door = {
			x = inside.x, y = 0.0,
			z = Stage5World.enemy_train.get("group").position.z + Stage5World.ET_HALF + Kit.nn(c.get("launchEdge"), 4.0),
		}
		var base = Kit.or_(z.get("scl"), 1.0)
		z.mounted = false
		z.etCar = null
		z.etSlot = null
		z.boardingPending = false
		z.boardingJump = true
		z.boardingPhase = "delay"
		z.boardingLaunchFx = false
		z.boardingSideOffset = 0.0
		z.state = "jumping"
		z.moving = false
		z.aiming = false
		z.invuln = true
		z.mesh.visible = true
		z.mesh.scale = Vector3.ONE * base
		z.mesh.rotation = Vector3(0.0, atan2(door.x - inside.x, door.z - inside.z), 0.0)
		boarding_jumps.append({
			z = z, t = -Kit.nn(c.get("staggerSec"), 0.28) * n, base = base, inside = inside, door = door,
			target = {x = target.x, y = 0.0, z = target.z}, side = target.get("side"),
			arc = Kit.nn(c.get("arcHeight"), 24.0), windup = maxf(0.05, Kit.nn(c.get("windupSec"), 0.22)),
			runup = maxf(0.05, Kit.nn(c.get("runupSec"), 0.2)), sec = maxf(0.25, Kit.nn(c.get("jumpSec"), 1.15)),
			pitch = Kit.nn(c.get("bodyPitch"), 0.42),
		})
		n += 1.0
	return n


static func spawn_consist_robots():
	var n = 0.0
	for i in Kit.count(Stage5World.ET_CARGO_CARS):
		n += spawn_car_robots(i)
		n += spawn_staged_car_boarders(i)
	return n


static func launch_enemy_consist():
	if Stage5World.enemy_train == null or et_launched or etrain.get("mode") != "idle":
		return false
	Stage5World.reset_enemy_cars()
	et_wrecks = []
	Stage5World.enemy_train.group.visible = true
	Stage5World.enemy_train.group.position = Vector3(consist_enter_x(), 0.0, Stage5World.JOURNEY_ENEMY_Z)
	etrain = {
		mode = "overtake", t = 0.0, passes = etrain.get("passes"), car = -1.0, spawned = 0.0, ramp = 0.0,
		boom = 0.0, boardersSpawned = false,
	}
	spawn_consist_robots()
	et_launched = true
	start_train_loop()
	Rig.add_cam_shake(1.8)
	return true


static func arm_car(i):
	etrain.mode = "open"
	etrain.t = 0.0
	etrain.car = i
	etrain.ramp = 0.0
	etrain.boom = 0.0
	etrain.boardersSpawned = false
	etrain.spawned = count_enemy_car_robots(i)
	Stage5World.set_enemy_strobe(i, true)
	Rig.add_cam_shake(1.1)
	if i >= Kit.nn(Kit.or_(Cfg.data.campaign.stage5.get("highway"), {}).get("fromCarIndex"), 4.0):
		Stage5Highway.start_highway()
	if i >= Kit.nn(Kit.nn(Kit.or_(Cfg.data.campaign.stage5.get("highway"), {}).get("pickupFromCarIndex"), Kit.or_(Cfg.data.campaign.stage5.get("highway"), {}).get("fromCarIndex")), 4.0):
		Stage5Highway.arm_highway_raiders()


static func count_enemy_car_robots(i = etrain.get("car")):
	if i == null:
		i = etrain.get("car")
	var n = 0.0
	for z in St.robots:
		if z.get("stage") == 5.0 and z.get("mounted") and Kit.same(z.get("etCar"), i) and not z.get("boardingPending"):
			n += 1.0
	return n


static func mounted_world(z, out):
	out = Vector3(Stage5World.enemy_train.get("group").position.x + z.get("etSlot").x, 0.0, Stage5World.enemy_train.get("group").position.z + z.get("etSlot").z)
	return out


static func snap_mounted_robot(z):
	if Stage5World.enemy_train == null or z.get("etSlot") == null:
		return
	_mount = mounted_world(z, _mount)
	z.mesh.position = _mount
	z.groundY = _mount.y
	z.baseY = _mount.y


static func enemy_train_robot_ai(z, dt):
	if Stage5World.enemy_train == null or z.get("etSlot") == null:
		z.mesh.visible = false
		z.invuln = true
		return {skip = true}
	snap_mounted_robot(z)
	var armed = etrain.get("mode") == "open" or etrain.get("mode") == "engage"
	if z.get("etCar") != etrain.get("car") or not armed:
		z.mesh.visible = false
		z.invuln = true
		return {skip = true}
	z.state = "mounted"
	z.moving = false
	z.losOK = true
	var dx = Rig.camera.position.x - z.get("mesh").position.x
	var dz = Rig.camera.position.z - z.get("mesh").position.z
	z.mesh.rotation.y = atan2(dx, dz)
	if etrain.get("ramp", NAN) < Kit.nn(Stage5World.et_cfg().get("revealAtRamp"), 0.45):
		z.mesh.visible = false
		z.invuln = true
		return {skip = true}
	z.mesh.visible = true
	if z.get("boardingPending"):
		z.invuln = true
		z.aiming = false
		return {}
	if etrain.get("ramp", NAN) < 1.0:
		z.invuln = true
		z.aiming = false
		return {}
	z.invuln = false
	z.aiming = true
	return {chaseDist = Kit.hypot(dx, dz)}


static func boom_along_car(i, want, x0):
	while Kit.i32(etrain.get("boom")) < want:
		var b = Kit.i32(etrain.get("boom"))
		_mount = Vector3(x0 + (b - 1.0) * (Stage5World.ET_LEN / 3.0), 9.0, Stage5World.enemy_train.get("group").position.z)
		Fx.explode_at(_mount, 0.1, 0.0, Sfx.sfx_tank_explode if b == 0.0 else Sfx.sfx_explode)
		Gore.spawn_gibs(_mount.x, 9.0, _mount.z, 7.0, -1.0, 0.0, 1.4, Palette.PAL.gunmetal, 0.6)
		Rig.add_cam_shake(2.4)
		etrain.boom += 1.0


static func detach_active_car():
	etrain.mode = "detach"
	etrain.t = 0.0
	etrain.boom = 0.0
	et_wrecks.append({i = etrain.get("car"), dx = 0.0})
	Stage5World.set_enemy_strobe(etrain.get("car"), false)
	et_cars_killed += 1.0
	Rig.add_cam_shake(4.2)
	Sfx.play_sfx(Sfx.sfx_tank_explode, 0.7)


static func update_wrecks(dt):
	var c = Stage5World.et_cfg()
	for w in range(et_wrecks.size() - 1, -1, -1):
		var wr = et_wrecks[w]
		wr.dx -= dt * Kit.nn(c.get("wreckDriftSpeed"), 150.0)
		Stage5World.set_enemy_car_drift(wr.get("i"), wr.get("dx"))
		Stage5World.set_enemy_ramp(wr.get("i"), 1.0)
		if wr.get("dx", NAN) <= -Kit.nn(c.get("wreckHideDist"), 900.0):
			Stage5World.set_enemy_car_visible(wr.get("i"), false)
			Stage5World.set_enemy_ramp(wr.get("i"), 0.0)
			et_wrecks.remove_at(w)


static func update_boarding_jumps(dt):
	var c = boarder_cfg()
	for i in range(boarding_jumps.size() - 1, -1, -1):
		var b = boarding_jumps[i]
		var z = b.z
		if not z in St.robots:
			boarding_jumps.remove_at(i)
			continue
		b.t += dt
		if b.get("t", NAN) < 0.0:
			z.boardingPhase = "delay"
			z.boardingSideOffset = 0.0
			z.mesh.position = Vector3(b.get("inside").x, b.get("inside").y, b.get("inside").z)
			z.groundY = b.get("inside").y
			z.baseY = b.get("inside").y
			z.mesh.rotation = Vector3(0.0, atan2(b.get("door").x - b.get("inside").x, b.get("door").z - b.get("inside").z), 0.0)
			z.mesh.scale = Vector3.ONE * b.get("base")
			continue
		var dx = b.get("target").x - b.get("door").x
		var dz = b.get("target").z - b.get("door").z
		var heading = atan2(dx, dz)
		var run_dx = b.get("door").x - b.get("inside").x
		var run_dz = b.get("door").z - b.get("inside").z
		var run_len = maxf(0.001, Kit.hypot(run_dx, run_dz))
		if b.get("t", NAN) < b.get("windup", NAN):
			var k = float(b.get("t")) / b.get("windup")
			var crouch = sin(k * PI * 0.5)
			z.boardingPhase = "windup"
			z.boardingSideOffset = 0.0
			z.mesh.position = Vector3(b.get("inside").x - run_dx / run_len * crouch * 1.7, b.get("inside").y, b.get("inside").z - run_dz / run_len * crouch * 1.7)
			z.groundY = b.get("inside").y
			z.baseY = b.get("inside").y
			z.mesh.rotation = Vector3(-crouch * b.get("pitch") * 0.38, heading, -b.get("side") * crouch * 0.018)
			z.mesh.scale = Vector3(b.get("base") * (1.0 + crouch * 0.1), b.get("base") * (1.0 - crouch * 0.2), b.get("base") * (1.0 + crouch * 0.1))
			continue
		var run_t = b.get("t") - b.get("windup")
		if run_t < b.get("runup", NAN):
			var k = smooth_k(float(run_t) / b.get("runup"))
			var lift = sin(k * PI) * 0.65
			z.boardingPhase = "runup"
			z.boardingSideOffset = 0.0
			z.mesh.position = Vector3(b.get("inside").x + run_dx * k, b.get("inside").y + lift, b.get("inside").z + run_dz * k)
			z.groundY = b.get("inside").y
			z.baseY = b.get("inside").y
			z.mesh.rotation = Vector3(-sin(k * PI) * b.get("pitch") * 0.22, heading, -b.get("side") * sin(k * PI) * 0.014)
			z.mesh.scale = Vector3(b.get("base") * 1.04, b.get("base") * (1.0 - sin(k * PI) * 0.1), b.get("base") * 1.04)
			continue
		if not z.get("boardingLaunchFx"):
			z.boardingLaunchFx = true
			Fx.spawn_ground_puff(b.get("door").x, b.get("door").z, Palette.PAL.amber, 9.0, 1.7)
			Sfx.play_sfx(Sfx.sfx_robot_spawn, 0.42)
			Rig.add_cam_shake(Kit.nn(c.get("launchShake"), 0.8))
		var k = minf(1.0, float(run_t - b.get("runup")) / b.get("sec"))
		var move = ease_in_out(k)
		var loft = sin(k * PI)
		var side = loft * b.get("side")
		var perp_x = cos(heading)
		var perp_z = -sin(heading)
		z.boardingPhase = "flight"
		z.boardingSideOffset = side
		z.mesh.position.x = b.get("door").x + dx * move + perp_x * side
		z.mesh.position.z = b.get("door").z + dz * move + perp_z * side
		z.mesh.position.y = b.get("door").y + (b.get("target").y - b.get("door").y) * move + loft * b.get("arc")
		z.groundY = b.get("door").y + (b.get("target").y - b.get("door").y) * move
		z.baseY = z.get("groundY")
		z.state = "jumping"
		z.moving = false
		z.aiming = false
		z.invuln = true
		z.mesh.visible = true
		z.mesh.rotation = Vector3(-loft * b.get("pitch"), heading + sin(k * PI * 2.0) * Kit.nn(c.get("yawSwing"), 0.18), -sin(k * PI * 2.0) * b.get("side") * 0.025)
		var squash = 1.0 - (k - 0.82) / 0.18 * 0.12 if k > 0.82 else 1.0
		z.mesh.scale = Vector3(b.get("base") * (1.0 + loft * 0.04), b.get("base") * squash, b.get("base") * (1.0 + loft * 0.04))
		if k < 1.0:
			continue
		z.mesh.position = Vector3(b.get("target").x, b.get("target").y, b.get("target").z)
		z.groundY = b.get("target").y
		z.baseY = b.get("target").y
		z.mesh.rotation = Vector3(0.0, heading, 0.0)
		z.mesh.scale = Vector3.ONE * b.get("base")
		z.boardingJump = false
		z.invuln = false
		z.boardingPhase = "landed"
		z.boardingSideOffset = 0.0
		z.state = "chasing"
		z.moving = false
		z.aiming = false
		z.attackCd = 0.45
		Fx.spawn_ground_puff(b.get("target").x, b.get("target").z, Palette.PAL.techDim, 9.0, b.get("target").y + 0.9)
		Rig.add_cam_shake(Kit.nn(c.get("landShake"), 1.1))
		boarding_jumps.remove_at(i)


static func boarding_robot_ai(z, dt, step_):
	if z.get("boardingJump"):
		z.state = "jumping"
		z.moving = false
		z.aiming = false
		z.invuln = true
		return {}
	return CampCommon.campaign_robot_ai(z, dt, step_, {walkable = Stage5World.train_walk, resolve = Stage5World.resolve})


static func update_enemy_train(dt):
	if Stage5World.enemy_train == null or etrain.get("mode") == "idle":
		return
	var c = Stage5World.et_cfg()
	etrain.t += dt
	if etrain.get("mode") == "flyby":
		var k = minf(1.0, etrain.get("t") / maxf(0.01, c.get("flybySec")))
		Stage5World.enemy_train.get("group").position.x = Stage5World.ET_ENTER_X + (Stage5World.ET_EXIT_X - Stage5World.ET_ENTER_X) * k
		Stage5World.spin_enemy_train(dt, 260.0)
		if k >= 1.0:
			etrain.mode = "idle"
			Stage5World.enemy_train.group.visible = false
			stop_train_loop()
		return
	Stage5World.spin_enemy_train(dt, Cfg.data.campaign.stage5.trainSpeed)
	update_wrecks(dt)
	if etrain.get("mode") == "overtake":
		var k = minf(1.0, etrain.get("t") / maxf(0.01, c.get("overtakeSec")))
		var x0 = consist_enter_x()
		Stage5World.enemy_train.get("group").position.x = x0 + (car_align_x(0.0) - x0) * smooth_k(k)
		if k >= 1.0:
			arm_car(0.0)
		return
	if etrain.get("mode") == "open":
		var k = minf(1.0, etrain.get("t") / maxf(0.01, c.get("rampSec")))
		etrain.ramp = smooth_k(k)
		Stage5World.set_enemy_ramp(etrain.get("car"), etrain.get("ramp"))
		Stage5World.enemy_train.get("group").position.x = car_align_x(etrain.get("car")) + sin(etrain.get("t") * 0.7) * 3.5
		if k >= 1.0:
			if not etrain.get("boardersSpawned"):
				launch_car_boarders(etrain.get("car"))
				etrain.boardersSpawned = true
			etrain.mode = "engage"
			etrain.t = 0.0
		return
	if etrain.get("mode") == "engage":
		Stage5World.enemy_train.get("group").position.x = car_align_x(etrain.get("car")) + sin(etrain.get("t") * 0.7) * 3.5
		if count_enemy_car_robots() == 0.0:
			detach_active_car()
		return
	if etrain.get("mode") == "detach":
		var dur = maxf(0.2, Kit.nn(c.get("detachSec"), 2.6))
		Stage5World.enemy_train.get("group").position.x = car_align_x(etrain.get("car")) + sin(etrain.get("t") * 0.7) * 3.5
		var wr = et_wrecks[et_wrecks.size() - 1]
		boom_along_car(etrain.get("car"), minf(3.0, ceilf(etrain.get("t") / (dur * 0.6) * 3.0)), Stage5World.enemy_train.get("group").position.x + Stage5World.enemy_car_offset_x(etrain.get("car")) + (wr.get("dx") if wr else 0.0))
		if etrain.get("t", NAN) >= dur:
			etrain.mode = "advance"
			etrain.t = 0.0
		return
	if etrain.get("mode") == "advance":
		var k = minf(1.0, etrain.get("t") / maxf(0.01, c.get("advanceSec")))
		var a = car_align_x(etrain.get("car"))
		var b = car_align_x(etrain.get("car") + 1.0)
		Stage5World.enemy_train.get("group").position.x = a + (b - a) * smooth_k(k)
		if k >= 1.0:
			if etrain.get("car") + 1.0 < Stage5World.ET_CARGO_CARS:
				arm_car(etrain.get("car") + 1.0)
			else:
				etrain.mode = "boss"
				etrain.t = 0.0
				etrain.car = Stage5World.ET_CARGO_CARS
				Stage5Loco.arm_loco_boss()
		return
	if etrain.get("mode") == "boss":
		Stage5World.enemy_train.get("group").position.x = car_align_x(Stage5World.ET_CARGO_CARS) + sin(etrain.get("t") * 0.7) * 3.5
		Stage5Loco.update_loco_boss(dt)
		if Stage5Loco.loco_boss_dead():
			etrain.mode = "finale"
			etrain.t = 0.0
			etrain.boom = 0.0
			Stage5Loco.loco_death_burst()
		return
	if etrain.get("mode") == "finale":
		var dur = maxf(0.2, Kit.nn(c.get("finaleSec"), 3.0))
		Stage5World.enemy_train.get("group").position.x -= dt * Kit.nn(c.get("wreckDriftSpeed"), 150.0)
		boom_along_car(Stage5World.ET_CARGO_CARS, minf(4.0, ceilf(etrain.get("t") / dur * 4.0)), Stage5World.enemy_train.get("group").position.x + Stage5World.enemy_car_offset_x(Stage5World.ET_CARGO_CARS))
		if etrain.get("t", NAN) >= dur:
			Stage5World.enemy_train.group.visible = false
			etrain.mode = "idle"
			etrain.car = -1.0
			etrain.ramp = 0.0
			et_wrecks = []
			Stage5World.park_enemy_train()


static func reset_ride():
	ride_t = 0.0
	train_speed = 0.0


static func set_train_speed(v):
	train_speed = maxf(0.0, v)


static func route_k():
	return minf(1.0, et_cars_killed / maxf(1.0, Stage5World.ET_CARGO_CARS))


static func scenery_mountain_k():
	var n = Kit.or_(Cfg.data.campaign.stage5.get("scenery"), {}).get("mountainAfterCars")
	return minf(1.0, maxf(0.0, Kit.i32(n)) / maxf(1.0, Stage5World.ET_CARGO_CARS))


static func inside_car(x = null, z = null):
	return x > Stage5World.TRAIN_X0 - 3.0 and x < Stage5World.TRAIN_X1 + 3.0 and z > Stage5World.TRAIN_Z0 - 3.0 and z < Stage5World.TRAIN_Z1 + 3.0


static func update_ride(dt):
	var c = Cfg.data.campaign.stage5
	ride_t += dt
	var k = route_k()
	if phase == "departure":
		train_speed += (c.get("trainSpeed") - train_speed) * minf(1.0, dt * 0.55)
	elif phase != "arrival":
		train_speed += (c.get("trainSpeed") - train_speed) * minf(1.0, dt * 2.5)
	Train.update_train_visual(Stage5World.train, dt, train_speed)
	if phase == "departure":
		if Stage5World.journey != null:
			Stage5World.journey.group.visible = false
		return
	Train.update_journey_scenery(Stage5World.journey, dt, train_speed, 1.0 if phase == "arrival" or complete else k, scenery_mountain_k())
	Gore.drift_gore(train_speed * dt, inside_car)
	if train_speed > 18.0 and phase != "arrival":
		Rig.add_cam_shake(0.16 + minf(0.08, train_speed / 1000.0))


static func bullet_blocked(b = null):
	if b.get("mesh").position.y >= Stage5World.WALL_H:
		return false
	return Stage5World.stage5_seg_hits_wall(b.get("px"), b.get("pz"), b.get("mesh").position.x, b.get("mesh").position.z) or Stage5World.station_door_clamp_shot(b)


static func blast_blocked(x0 = null, z0 = null, x1 = null, z1 = null, y = 0.0):
	if y == null:
		y = 0.0
	if y >= Stage5World.WALL_H:
		return false
	return Stage5World.stage5_seg_hits_wall(x0, z0, x1, z1) or Stage5World.station_door_blocks(x0, z0, x1, z1)


static func train_player_collide(pos, old_x, old_z, feet_y):
	Coll.slide_walk(Stage5World.train_walk, pos, old_x, old_z, St.player.get("radius"))
	Stage5World.resolve(pos, St.player.get("radius"), feet_y)
	Crates.resolve_crate_block(pos, St.player.get("radius"))
	Coll.slide_walk(Stage5World.train_walk, pos, old_x, old_z, St.player.get("radius"))


static func train_grenade_collide(g, old_x, old_z):
	if not Stage5World.train_walk(g.get("mesh").position.x, g.get("mesh").position.z, 2.0):
		g.mesh.position.x = old_x
		g.mesh.position.z = old_z
		g.vx = -g.get("vx") * 0.4
		g.vz = -g.get("vz") * 0.4
	var _p1 := V3.of(g.mesh.position)
	Stage5World.resolve(_p1, 2.0, 0.0)
	g.mesh.position = _p1.v()


static func train_robot_ai(z, dt, step_):
	if z.get("boardingCar") != null and not z.get("boardingPending"):
		return boarding_robot_ai(z, dt, step_)
	if Kit.truthy(z.get("pickup")):
		return Stage5Highway.highway_robot_ai(z)
	if z.get("mounted"):
		return enemy_train_robot_ai(z, dt)
	return CampCommon.campaign_robot_ai(z, dt, step_, {walkable = Stage5World.train_walk, resolve = Stage5World.resolve, nav = Stage5World.nav_grid})


static func train_clamp_robot(z, old_x, old_z):
	if z.get("boardingJump"):
		return
	if Kit.truthy(z.get("pickup")):
		Stage5Highway.snap_highway_robot(z)
		return
	if z.get("mounted"):
		snap_mounted_robot(z)
		return
	CampCommon.campaign_clamp_robot(z, old_x, old_z, {walkable = Stage5World.train_walk, resolve = Stage5World.resolve})


static func train_clamp_drop_pos(x, z):
	if Stage5World.train_walk(x, z, 2.0):
		return [x, z]
	return [
		maxf(Stage5World.TRAIN_X0 + 2.0, minf(Stage5World.TRAIN_X1 - 2.0, x)),
		maxf(Stage5World.TRAIN_Z0 + 2.0, minf(Stage5World.TRAIN_Z1 - 2.0, z)),
	]
