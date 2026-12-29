class_name GameStage11Root
extends "res://src/game/engine/scene_hooks.gd"

# port dari src/scenes/campaign/stages/stage11/root.js

const Barrels = preload("res://src/game/rules/entities/barrels.gd")
const CampCommon = preload("res://src/game/rules/scenes/campaign/utility/camp_common.gd")
const Cfg = preload("res://src/game/engine/cfg.gd")
const Cityscape = preload("res://src/game/rules/scenes/campaign/utility/cityscape.gd")
const Coll = preload("res://src/game/engine/coll.gd")
const Crates = preload("res://src/game/rules/entities/crates.gd")
const Dom = preload("res://src/game/engine/dom.gd")
const Drops = preload("res://src/game/rules/entities/drops.gd")
const Fx = preload("res://src/game/engine/fx.gd")
const HackMinigame = preload("res://src/game/rules/scenes/campaign/utility/hack_minigame.gd")
const Hud = preload("res://src/game/engine/hud.gd")
const Inp = preload("res://src/game/engine/inp.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Lighting = preload("res://src/game/engine/lighting.gd")
const Mth = preload("res://src/game/rules/core/mth.gd")
const NusantaraWarden = preload("res://src/game/rules/entities/nusantara_warden.gd")
const Palette = preload("res://src/game/engine/palette_.gd")
const Plr = preload("res://src/game/rules/entities/plr.gd")
const Rig = preload("res://src/game/engine/rig.gd")
const Sfx = preload("res://src/game/engine/sfx.gd")
const SpawnRig = preload("res://src/game/rules/entities/spawn_rig.gd")
const St = preload("res://src/game/rules/core/st.gd")
const Stage11 = preload("res://src/game/rules/scenes/campaign/stages/stage11/stage11.gd")
const Stage11ChapterCamera = preload("res://src/game/rules/scenes/campaign/stages/stage11/stage11_chapter_camera.gd")
const Stage11RootWorld = preload("res://src/game/rules/scenes/campaign/stages/stage11/stage11_root_world.gd")
const Stage11Runtime = preload("res://src/game/rules/scenes/campaign/stages/stage11/stage11_runtime.gd")
const V3 = preload("res://src/game/engine/v3.gd")
const WardenReveal = preload("res://src/game/rules/scenes/campaign/cutscenes/stage11/warden_reveal.gd")
const WorldReg = preload("res://src/game/engine/world_reg.gd")

static var elapsed = null
static var encounter_triggered = null
static var spawn_plan = null
static var spawn_cursor = null
static var spawn_clock = null
static var births = null
static var spawned_by_class = null
static var production_by_class = null
static var produced_total = null
static var door_hacked = null
static var door_hack_armed = null
static var door_hack_attempts = null
static var insert_t = null
static var upload_progress = null
static var previous_upload = null
static var min_observed_delta = null
static var upload_accepted = null
static var warden_activated = null
static var reward_dropped = null
static var ending_queued = null
static var completion_invoked = null
static var last_warden_phase = null
static var jam_frames = null
static var progress_frames = null
static var reveal_playing = null
static var death_playing = null
static var death_fog = null
static var death_camera = null
static var warden_reveal = null
static var root_scene = null


static func _boot():
	elapsed = 0.0
	encounter_triggered = false
	spawn_plan = []
	spawn_cursor = 0.0
	spawn_clock = 0.0
	births = []
	spawned_by_class = {C = 0.0, B = 0.0, A = 0.0}
	production_by_class = {C = 0.0, B = 0.0, A = 0.0}
	produced_total = 0.0
	door_hacked = false
	door_hack_armed = true
	door_hack_attempts = 0.0
	insert_t = 0.0
	upload_progress = 0.0
	previous_upload = 0.0
	min_observed_delta = 0.0
	upload_accepted = false
	warden_activated = false
	reward_dropped = false
	ending_queued = false
	completion_invoked = false
	last_warden_phase = "dormant"
	jam_frames = 0.0
	progress_frames = 0.0
	reveal_playing = false
	death_playing = false
	death_fog = null
	death_camera = {x = 0.0, y = 0.0, z = 0.0}
	warden_reveal = WardenReveal.create_stage11_warden_reveal({
		getWarden = func(): return W(), setUpload = func(v = null): upload_progress = v,
		onComplete = func(_a0 = null): return finish_warden_reveal(),
	})
	root_scene = GameStage11Root.new()


func _init():
	_hk = {id = true, cam_offset = true, cam_look_y = true, enter = true, exit = true, update_mode = true, player_collide = true, ground_height = true, bullet_blocked = true, blast_blocked = true, grenade_collide = true, robot_ai = true, clamp_robot = true, clamp_drop_pos = true, hud_status = true, radar_landmarks = true}


static func reset_death_camera():
	if not death_playing:
		return
	death_playing = false
	Dom.hide_cutscene_skip()
	Rig.set_cine_focus(null)
	if death_fog != null:
		death_fog.fog.near = death_fog.get("near")
		death_fog.fog.far = death_fog.get("far")
		death_fog = null
	Dom.set_cine_bars(false)
	St.set_cinematic_active(false)
	Inp.release_inputs()
	Plr.clear_move_target()


static func update_death_camera(snap = false):
	if not death_playing:
		return
	var w = W()
	var b = Cfg.data.campaign.bosses.warden
	var d = b.get("deathFx")
	var k = minf(1.0, float(w.get("phaseT")) / (b.get("deathSec") * d.get("ruptureFraction")))
	var pullback = k * k * (3.0 - 2.0 * k)
	var vf = Kit.or_(Kit.g(Rig.view_cam, "fov"), 50.0) * PI / 360.0
	var _v1 = Kit.g(Rig.view_cam, "aspect")
	var hf = atan(tan(vf) * (_v1 if Kit.truthy(_v1) else 16.0 / 9.0))
	var radius = NusantaraWarden.nusantara_warden_envelope().get("spanRadius") + float(d.get("debrisSpeed")) / d.get("drag")
	var distance = radius * (1.05 + pullback * 0.18) / sin(minf(vf, hf))
	var angle = atan2(w.get("parts").get("group").position.z - Stage11RootWorld.S11_INSERT.z, w.get("parts").get("group").position.x - Stage11RootWorld.S11_INSERT.x) + pullback * 0.16
	death_camera.x = cos(angle) * distance * 0.86
	death_camera.z = sin(angle) * distance * 0.86
	death_camera.y = 28.0 - Rig.camera.position.y + distance * sqrt(1.0 - pow(0.86, 2.0))
	if death_fog != null:
		death_fog.fog.near = maxf(death_fog.get("near"), distance * 0.65)
		death_fog.fog.far = maxf(death_fog.get("far"), distance * 2.4)
	Rig.set_cine_focus(w.get("parts").get("group").position.x, w.get("parts").get("group").position.z, snap)


static func W():
	return Stage11.get_stage11_warden()


static func near(p, r):
	return Kit.hypot(Rig.camera.position.x - p.x, Rig.camera.position.z - p.z) <= r


static func R():
	return Cfg.data.campaign.stage11.rootCorridor


static func root_fabricator_in_view(machine = null):
	var off = Stage11ChapterCamera.STAGE11_CHAPTER_CAMERA
	var focus = Rig.cam_focus_pos()
	if Kit.hypot(focus.x - Rig.camera.position.x, focus.z - Rig.camera.position.z) > 400.0:
		focus = Rig.camera.position
	var ex = focus.x + off.x
	var ey = focus.y + off.y
	var ez = focus.z + off.z
	var fx = -off.x
	var fy = -off.y - Rig.CAM_LOOK_DROP
	var fz = -off.z
	var fl = Kit.or_(Kit.hypot(fx, fy, fz), 1.0)
	fx /= float(fl)
	fy /= float(fl)
	fz /= float(fl)
	var rh = Kit.or_(Kit.hypot(fx, fz), 1.0)
	var rx = float(-fz) / rh
	var rz = float(fx) / rh
	var ux = -fy * rz
	var uy = fx * rz - fz * rx
	var uz = fy * rx
	var dx = machine.x - ex
	var dy = 13.0 - ey
	var dz = machine.z - ez
	var depth = dx * fx + dy * fy + dz * fz
	if depth <= 1.0:
		return false
	var tan_y = tan(Kit.or_(Kit.g(Rig.view_cam, "fov"), 50.0) * PI / 180.0 * 0.5)
	var tan_x = tan_y * Kit.or_(Kit.g(Rig.view_cam, "aspect"), 1.0)
	var screen_x = (dx * rx + dz * rz) / (depth * tan_x)
	var screen_y = (dx * ux + dy * uy + dz * uz) / (depth * tan_y)
	var margin_x = 18.0 / maxf(1.0, depth * tan_x)
	var margin_y = 24.0 / maxf(1.0, depth * tan_y)
	return absf(screen_x) <= 1.0 + margin_x and absf(screen_y) <= 1.0 + margin_y


static func any_root_fabricator_in_view():
	return Stage11RootWorld.stage11_root_machines().any(root_fabricator_in_view)


static func reset_root():
	reset_death_camera()
	elapsed = 0.0
	insert_t = 0.0
	upload_progress = 0.0
	previous_upload = 0.0
	min_observed_delta = 0.0
	upload_accepted = false
	warden_activated = false
	reward_dropped = false
	ending_queued = false
	completion_invoked = false
	last_warden_phase = "dormant"
	jam_frames = 0.0
	progress_frames = 0.0
	encounter_triggered = false
	spawn_plan = []
	spawn_cursor = 0.0
	spawn_clock = 0.0
	births = []
	spawned_by_class = {C = 0.0, B = 0.0, A = 0.0}
	production_by_class = {C = 0.0, B = 0.0, A = 0.0}
	produced_total = 0.0
	door_hacked = false
	door_hack_armed = true
	door_hack_attempts = 0.0
	reveal_playing = false
	warden_reveal.reset.call()
	Stage11RootWorld.reset_stage11_root_visuals()
	Dom.hide_boss_hud()
	Dom.hide_download_bar()
	NusantaraWarden.reset_nusantara_warden(W(), Kit.merge([{
		active = false, x = Stage11RootWorld.S11_WARDEN_HOME.x, z = Stage11RootWorld.S11_WARDEN_HOME.z,
		home = Stage11RootWorld.S11_WARDEN_HOME, arena = Stage11RootWorld.S11_ARENA,
	}, Stage11RootWorld.S11_WARDEN_SURFACE]))


static func place_root_supplies():
	var p = Stage11RootWorld.stage11_root_point_at_meter(82.0)
	for _e1 in [[-66.0, "rifle"], [-32.0, "pistol"], [32.0, "shotgun"], [66.0, "launcher"]]:
		var z = _e1[0]
		var weapon = _e1[1]
		Drops.spawn_ammo_drop(p.x, z, weapon, 1000000000.0)
	Drops.spawn_medkit_drop(p.x + 28.0, 0.0, 1000000000.0)


static func build_corridor_spawn_plan():
	var wanted = {
		C = maxf(0.0, Kit.i32(R().get("robots").get("C"))),
		B = maxf(0.0, Kit.i32(R().get("robots").get("B"))),
		A = maxf(0.0, Kit.i32(R().get("robots").get("A"))),
	}
	var used = {C = 0.0, B = 0.0, A = 0.0}
	var out = []
	var total = wanted.get("C") + wanted.get("B") + wanted.get("A")
	for i in Kit.count(total):
		var best = null
		var ratio = INF
		for cls in ["C", "B", "A"]:
			if used[cls] >= wanted[cls]:
				continue
			var q = used[cls] / maxf(1.0, wanted[cls])
			if q < ratio:
				ratio = q
				best = cls
		used[best] += 1.0
		out.append(best)
	return out


static func corridor_birth_target(machine, slot):
	var lane = fmod(slot, 4.0) - 1.5
	var row = fmod(floorf(slot / 4.0), 2.0)
	return {x = machine.x - 24.0 - row * 10.0, z = machine.z * 0.42 + lane * 12.0}


static func production_hash(seed):
	var n = Kit.imul(Kit.bxor(seed + 23.0, 0x9e3779b1), 0x85ebca6b)
	n = Kit.bxor(n, Kit.ushr(n, 16.0))
	n = Kit.imul(n, 0xc2b2ae35)
	n = Kit.bxor(n, Kit.ushr(n, 13.0))
	return Kit.u32(n) / 4294967296.0


static func production_class(seed):
	var mix = R().get("production").get("classMix")
	var c = maxf(0.0, Kit.or_(mix.get("C"), 0.0))
	var b = maxf(0.0, Kit.or_(mix.get("B"), 0.0))
	var a = maxf(0.0, Kit.or_(mix.get("A"), 0.0))
	var total = c + b + a
	if not total > 0.0:
		return "C"
	var roll = production_hash(seed) * total
	return "C" if roll < c else "B" if roll < c + b else "A"


static func produced_alive():
	var n = 0.0
	for bot in St.robots:
		if bot.get("stage") == 11.0 and bot.get("encounter") == "root-corridor-50" and bot.get("rootCorridorProduced"):
			n += 1.0
	return n


static func spawn_corridor_robot(cls, index, produced = false, forced_machine = null):
	var live = Stage11RootWorld.stage11_root_machines().filter(func(m): return (m.get("active") if m.get("alive") else false))
	var machine = Kit.or_(forced_machine, Kit.at(live, fmod(index, maxf(1.0, live.size()))))
	if not machine:
		return false
	var start = machine.get("hatch")
	var _v1 = machine.get("spawned")
	machine.spawned += 1.0
	var slot = _v1
	var target = corridor_birth_target(machine, slot)
	CampCommon.spawn_campaign_robot(start.x, start.z, 11.0, cls, true)
	var bot = St.robots[St.robots.size() - 1]
	var base = Kit.or_(bot.get("scl"), 1.0)
	bot.encounter = "root-corridor-50"
	bot.rootCorridorBorn = true
	bot.rootCorridorProduced = not (not produced)
	bot.machineBirth = true
	bot.state = "idle"
	bot.moving = false
	bot.aiming = false
	bot.mesh.scale = Vector3(base * 0.06, base * 0.025, base * 0.06)
	bot.mesh.rotation.y = machine.get("yaw")
	births.append({
		bot = bot, t = 0.0, base = base, start = Kit.merge([start]), target = target,
		sec = R().get("production").get("birthSec") if produced else R().get("birthSec"),
	})
	if produced:
		production_by_class[cls] += 1.0
		produced_total += 1.0
	else:
		spawned_by_class[cls] += 1.0
	Fx.spawn_ground_puff(start.x, start.z, 0x48bfc2, 7.0, 0.8)
	Sfx.play_sfx(Sfx.sfx_robot_spawn, 0.42)
	return true


static func update_corridor_births(dt):
	for i in range(births.size() - 1, -1, -1):
		var b = births[i]
		if Kit.index_of(St.robots, b.get("bot")) < 0.0 or b.get("bot").get("hp", NAN) <= 0.0:
			births.remove_at(i)
			continue
		b.t += dt
		var sec = maxf(0.1, b.get("sec"))
		var k = minf(1.0, b.get("t") / sec)
		var grow_k = minf(1.0, k / 0.62)
		var grow = grow_k * grow_k * (3.0 - 2.0 * grow_k)
		var travel_k = maxf(0.0, minf(1.0, (k - 0.2) / 0.8))
		var travel = 1.0 - pow(1.0 - travel_k, 2.0)
		b.bot.mesh.position.x = b.get("start").x + (b.get("target").x - b.get("start").x) * travel
		b.bot.mesh.position.z = b.get("start").z + (b.get("target").z - b.get("start").z) * travel
		b.bot.mesh.position.y = sin(travel * PI) * 4.5
		b.bot.mesh.scale = Vector3(b.get("base") * (0.06 + grow * 0.94), b.get("base") * (0.025 + grow * 0.975), b.get("base") * (0.06 + grow * 0.94))
		if k < 1.0:
			continue
		b.bot.mesh.position = Vector3(b.get("target").x, 0.0, b.get("target").z)
		b.bot.mesh.scale = Vector3.ONE * b.get("base")
		b.bot.machineBirth = false
		b.bot.state = "chasing"
		b.bot.moving = false
		b.bot.aiming = false
		births.remove_at(i)


static func trigger_corridor_encounter():
	if encounter_triggered:
		return
	encounter_triggered = true
	spawn_plan = build_corridor_spawn_plan()
	spawn_cursor = 0.0
	spawn_clock = maxf(0.0, R().get("firstBirthSec"))
	var first_batch = maxf(0.0, R().get("production").get("firstBatchSec"))
	for m in Stage11RootWorld.stage11_root_machines():
		m.alive = true
		m.active = true
		m.hp = SpawnRig.spawn_machine_hp()
		m.hitT = 0.0
		m.clock = 0.0
		m.nextBatch = first_batch
		m.pending = 0.0
		m.birthCooldown = 0.0
		m.batches = 0.0
		m.spawned = 0.0
	Stage11Runtime.set_stage11_phase("corridorBattle")
	Dom.show_stage_msg("FABRICATORS IN SIGHT — DESTROY BOTH | CONTINUOUS PRODUCTION ONLINE", 4700.0)


static func destroy_root_machine(m):
	if not m.get("alive"):
		return
	m.alive = false
	m.active = false
	m.hp = 0.0
	m.pending = 0.0
	m.hitT = 0.0
	SpawnRig.wreck_spawn_machine(m.get("rig"))
	SpawnRig.spawn_machine_wreck_fx(m.x, m.z)
	var left = Stage11RootWorld.stage11_root_machines().filter(func(q): return q.get("alive")).size()
	Dom.show_stage_msg("FABRICATOR DOWN — %s STILL RUNNING" % [Kit.s(left)] if left > 0.0 else "BOTH FABRICATORS DESTROYED — ROOT HALL TERMINAL UNLOCKED", 3400.0)


static func root_machine_bullet_hit(b):
	if not encounter_triggered:
		return false
	var r2 = pow(R().get("hitRadius"), 2.0)
	var bx = b.get("mesh").position.x
	var bz = b.get("mesh").position.z
	for m in Stage11RootWorld.stage11_root_machines():
		if not m.get("alive"):
			continue
		if Mth.seg_point_dist2(b.get("px"), 0.0, b.get("pz"), bx, 0.0, bz, m.x, 0.0, m.z) >= r2:
			continue
		m.hp -= (b.get("damage") if b.get("damage") != null else Cfg.data.weapons.bulletDamage) * (1.0 if b.get("explosive") else Kit.or_(St.player.get("dmgMul"), 1.0))
		if not b.get("explosive"):
			St.stats.hits += 1.0
			Fx.spawn_blood_burst(bx, 12.0, bz, Kit.or_(Kit.g(b.get("dir"), "x"), -1.0), Kit.or_(Kit.g(b.get("dir"), "z"), 0.0), 3.0, 0.6, 1.4, Palette.PAL.amber)
		m.hitT = 1.0
		if m.get("hp", NAN) <= 0.0:
			destroy_root_machine(m)
		return true
	return false


static func update_root_machine_production(dt):
	var p = R().get("production")
	var batch_count = maxf(1.0, Kit.i32(p.get("batchCount")))
	var batch_sec = maxf(0.1, p.get("batchSec"))
	var birth_gap = maxf(0.01, p.get("birthGapSec"))
	var max_alive = maxf(1.0, Kit.i32(p.get("maxAlive")))
	for m in Stage11RootWorld.stage11_root_machines():
		if not m.get("alive") or not m.get("active"):
			continue
		m.clock += dt
		m.birthCooldown -= dt
		while m.get("clock", NAN) >= m.get("nextBatch", NAN):
			m.pending += batch_count
			m.batches += 1.0
			m.nextBatch += batch_sec
		while m.get("pending", NAN) > 0.0 and m.get("birthCooldown", NAN) <= 0.0:
			if produced_alive() >= max_alive:
				m.pending = 0.0
				break
			var cls = production_class(m.get("index") * 100003.0 + produced_total)
			if not spawn_corridor_robot(cls, produced_total, true, m):
				break
			m.pending -= 1.0
			m.birthCooldown += birth_gap


static func begin_door_hack():
	if door_hacked or HackMinigame.is_hack_open():
		return
	door_hack_armed = false
	door_hack_attempts += 1.0
	Stage11Runtime.set_stage11_phase("doorHacking")
	Stage11Runtime.queue_stage11_dialogue("authorityDenied")
	var _fn1 = func():
		door_hacked = true
		Stage11RootWorld.set_stage11_authority_door(true)
		Stage11RootWorld.set_stage11_door_hack_marker(false)
		Stage11RootWorld.set_stage11_insert_marker(true)
		Stage11Runtime.set_stage11_phase("insertDrive")
		Dom.show_stage_msg("ACCESS GRANTED — ROOT HALL OPEN | REACH THE CENTRAL COMPUTER", 4800.0)
	var _fn2 = func(_a0 = null):
		Stage11Runtime.set_stage11_phase("doorLocked")
		Dom.show_stage_msg("BREACH FAILED — STEP AWAY FROM THE TERMINAL AND RETRY", 3800.0)
	HackMinigame.begin_hack_minigame({
		head = "ROOT HALL — AUTHORITY DOOR",
		sub = "Rotate the security chips to bridge the ingress line and release " + "the two monumental door leaves.",
		onSuccess = _fn1, onFail = _fn2,
	})


static func update_root_approach(dt):
	var c = R()
	if not encounter_triggered and any_root_fabricator_in_view():
		trigger_corridor_encounter()
	if encounter_triggered and spawn_cursor < spawn_plan.size() and Stage11RootWorld.stage11_root_machines().any(func(m): return m.get("alive")):
		spawn_clock -= dt
		var gap = maxf(0.03, c.get("birthGapSec"))
		while spawn_cursor < spawn_plan.size() and spawn_clock <= 0.0:
			if not spawn_corridor_robot(spawn_plan[spawn_cursor], spawn_cursor):
				break
			spawn_cursor += 1.0
			spawn_clock += gap
	if encounter_triggered:
		update_root_machine_production(dt)
	update_corridor_births(dt)
	Stage11RootWorld.update_stage11_root_machines(dt)
	Stage11RootWorld.update_stage11_authority_door(dt)
	if door_hacked:
		return
	var close = near(Stage11RootWorld.S11_DOOR_STAND, c.get("hackRange"))
	if not close:
		door_hack_armed = true
	elif door_hack_armed and not HackMinigame.is_hack_open():
		var alive = Stage11RootWorld.stage11_root_machines().filter(func(m): return m.get("alive")).size()
		if alive > 0.0:
			door_hack_armed = false
			Dom.show_stage_msg("DESTROY %s BEFORE BREACHING THE HALL" % ["BOTH FABRICATORS" if alive > 1.0 else "THE LAST FABRICATOR"], 3200.0)
		else:
			begin_door_hack()


static func warden_callbacks():
	var _fn1 = func(next = null, _a1 = null):
		last_warden_phase = next
		if next == "phase1" and Stage11Runtime.phase == "wardenIntro":
			Stage11Runtime.set_stage11_phase("wardenBattle")
		if next == "jam1":
			Stage11Runtime.queue_stage11_dialogue("jamOne")
			Dom.show_stage_msg("UPLOAD JAMMED — DESTROY THREE ANCHORED CAPACITORS", 4800.0)
		elif next == "jam2":
			Stage11Runtime.queue_stage11_dialogue("jamTwo")
			Dom.show_stage_msg("WARDEN SEIZING ROOT — DESTROY THE COUPLINGS", 4800.0)
	var _fn2 = func(_a0 = null):
		Stage11Runtime.set_stage11_phase("wardenDeath")
		death_playing = true
		if Rig.scene.get("fog"):
			death_fog = {
				fog = Rig.scene.get("fog"), near = Rig.scene.get("fog").get("near"),
				far = Rig.scene.get("fog").get("far"),
			}
		Inp.release_inputs()
		Plr.clear_move_target()
		St.set_cinematic_active(true)
		Dom.set_cine_bars(true)
		Dom.hide_boss_hud()
		update_death_camera(true)
		var _fn2 = func():
			if death_playing:
				NusantaraWarden.update_nusantara_warden(W(), Cfg.data.campaign.bosses.warden.deathSec, {allowAttack = false})
		Dom.show_cutscene_skip(_fn2)
	var _fn3 = func(_a0 = null):
		reset_death_camera()
		Stage11Runtime.set_stage11_phase("wardenBattle")
		Stage11Runtime.queue_stage11_dialogue("wardenDown")
	return {onPhase = _fn1, onDeath = _fn2, onWreck = _fn3}


static func begin_upload():
	if upload_accepted:
		return
	upload_accepted = true
	Stage11Runtime.set_stage11_phase("upload")
	Stage11RootWorld.set_stage11_insert_marker(false)
	Dom.hide_download_bar()
	W().callbacks = warden_callbacks()
	reveal_playing = true
	Stage11Runtime.set_stage11_phase("wardenReveal")
	warden_reveal.start.call()


static func finish_warden_reveal():
	reveal_playing = false
	var w = W()
	w.callbacks = warden_callbacks()
	warden_activated = true
	Stage11Runtime.set_stage11_phase("wardenBattle")
	Dom.set_boss_hud({name = "NUSANTARA WARDEN", hp = w.get("hp"), maxHp = w.get("maxHp"), state = "ENGAGED"})
	Dom.show_stage_msg("BROADCAST HELD AT " + Kit.s(floorf(Cfg.data.campaign.stage11.upload.preBossFraction * 100.0 + 0.5)) + "% — DESTROY THE NUSANTARA WARDEN", 4800.0)


static func update_upload(dt):
	if not upload_accepted or completion_invoked:
		return
	if reveal_playing or death_playing:
		return
	var w = W()
	var u = Cfg.data.campaign.stage11.upload
	var jammed = NusantaraWarden.nusantara_warden_is_jamming(w)
	previous_upload = upload_progress
	if NusantaraWarden.nusantara_warden_wrecked(w):
		upload_progress = minf(1.0, upload_progress + u.get("finalRatePerSec") * dt)
		progress_frames += 1.0
	elif not jammed:
		upload_progress = minf(u.get("preBossFraction"), upload_progress + u.get("ratePerSec") * dt)
		progress_frames += 1.0
	else:
		jam_frames += 1.0
	var delta = upload_progress - previous_upload
	min_observed_delta = minf(min_observed_delta, delta)
	if warden_activated and not NusantaraWarden.nusantara_warden_wrecked(w):
		var wd = NusantaraWarden.nusantara_warden_debug(w)
		var target_state = "JAMMED — CAPACITORS" if wd.get("phase") == "jam1" else "JAMMED — COUPLINGS" if wd.get("phase") == "jam2" else "COLLAPSING" if wd.get("phase") == "death" else wd.get("phase").to_upper()
		Dom.set_boss_hud({name = "NUSANTARA WARDEN", hp = w.get("hp"), maxHp = w.get("maxHp"), state = target_state})
	if NusantaraWarden.nusantara_warden_wrecked(w) and not reward_dropped:
		reward_dropped = true
		Drops.spawn_loot(w.get("parts").get("group").position.x, w.get("parts").get("group").position.z, w.get("score"), 8.0)
		Dom.hide_boss_hud()
		Stage11Runtime.set_stage11_phase("broadcast")
	if upload_progress >= 1.0 and not ending_queued:
		ending_queued = true
		Stage11Runtime.set_stage11_phase("anomaly")
		Stage11Runtime.queue_stage11_dialogue("networkSilent")
		Stage11Runtime.queue_stage11_dialogue("anomaly")
		Stage11Runtime.queue_stage11_dialogue("mahapatihReveal")
		Stage11Runtime.queue_stage11_dialogue("jakartaCoordinate")
		Stage11Runtime.queue_stage11_dialogue("returnVow")
		Dom.show_stage_msg("NATIONAL NETWORK DECOMMISSIONED", 4800.0)
	if ending_queued and Stage11Runtime.stage11_dialogue_idle() and not completion_invoked:
		completion_invoked = true
		Stage11Runtime.set_stage11_complete(true)
		Stage11Runtime.set_stage11_phase("complete")
		Stage11Runtime.clear_stage11_robots()
		NusantaraWarden.cleanup_nusantara_warden(w, false)
		Dom.hide_boss_hud()
		Dom.hide_download_bar()
		Stage11Runtime.invoke_stage11_completion({stage = 11.0, uploadProgress = upload_progress, warden = NusantaraWarden.nusantara_warden_debug(w)})


static func update_computer_interaction(dt):
	if Stage11Runtime.phase == "insertDrive":
		if near(Stage11RootWorld.S11_INSERT_STAND, Cfg.data.campaign.stage11.interactionRange):
			insert_t += dt
			if insert_t >= 0.9:
				begin_upload()
		else:
			insert_t = 0.0


func id():
	return "campaign-11-root"


func cam_offset():
	return death_camera if death_playing else Kit.or_(warden_reveal.camOffset.call(), Stage11ChapterCamera.STAGE11_CHAPTER_CAMERA)


func cam_look_y():
	return 28.0 if death_playing else warden_reveal.camLookY.call()


func enter(_a0 = null):
	WorldReg.set_active_campaign_world_roots(Stage11RootWorld.STAGE11_ROOT_LIGHTS_KEY)
	Lighting.set_active_stage_lights(Stage11RootWorld.STAGE11_ROOT_LIGHTS_KEY)
	Lighting.apply_light_preset(Rig.scene, "indoor")
	Cityscape.enter_city_env({background = 0x171814, fogColor = 0x24231f, fogNear = 80.0, fogFar = 900.0})
	Stage11Runtime.clear_stage11_robots()
	Crates.reset_crates()
	Barrels.reset_barrels()
	reset_root()
	place_root_supplies()
	Stage11Runtime.set_stage11_phase("rootCorridor")
	Rig.camera.position = Vector3(Stage11RootWorld.S11_ROOT_START.x, Cfg.data.player.eyeHeight, Stage11RootWorld.S11_ROOT_START.z)
	Rig.camera.quaternion = Quaternion(0.0, 0.7071, 0.0, 0.7071)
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
	Dom.set_cine_fade(0.0, Cfg.data.campaign.stage11.fadeSec)
	Dom.show_stage_msg("ROOT HALL 100 M — ADVANCE TO THE SEALED DOOR", 4300.0)


func exit():
	Sfx.stop_ambient_loop("s11_fab")
	Sfx.stop_ambient_loop("s11_server")
	reset_death_camera()
	warden_reveal.reset.call()
	reveal_playing = false
	NusantaraWarden.cleanup_nusantara_warden(W(), false)
	Dom.hide_boss_hud()
	Dom.hide_download_bar()
	births.clear()
	Stage11RootWorld.set_stage11_door_hack_marker(false)
	Stage11RootWorld.set_stage11_insert_marker(false)


func update_mode(dt = null, _a1 = null):
	elapsed += dt
	update_root_approach(dt)
	update_computer_interaction(dt)
	Stage11RootWorld.update_stage11_root_occluders(dt)
	var w = W()
	NusantaraWarden.update_nusantara_warden(w, dt, {
		arena = Stage11RootWorld.S11_ARENA,
		resolveBoss = func(pos = null): return Stage11RootWorld.stage11_root_resolve(pos, Cfg.data.campaign.bosses.warden.bodyRadius),
		allowAttack = Stage11Runtime.phase == "wardenBattle",
	})
	warden_reveal.update.call(dt)
	update_death_camera()
	update_upload(dt)
	var fab_v := 0.0
	if encounter_triggered:
		for m in Stage11RootWorld.stage11_root_machines():
			if m.get("alive") and m.get("active"):
				fab_v = maxf(fab_v, Sfx.proximity_vol(m.x, m.z, 260.0, 0.36))
	Sfx.set_ambient_loop("s11_fab", Sfx.sfx_fabricator_hum, fab_v)
	var srv_v := Sfx.proximity_vol(Stage11RootWorld.S11_INSERT_STAND.x, Stage11RootWorld.S11_INSERT_STAND.z, 300.0, 0.38 if upload_accepted else 0.24)
	Sfx.set_ambient_loop("s11_server", Sfx.sfx_server_hum, srv_v)
	Stage11RootWorld.update_stage11_root_visuals(dt, upload_progress, (NusantaraWarden.nusantara_warden_is_jamming(w) if upload_accepted else false), warden_reveal.isStalled.call())
	Hud.update_ui()


func player_collide(pos = null, old_x = null, old_z = null, feet_y = null):
	Coll.slide_walk(Stage11RootWorld.stage11_root_walk, pos, old_x, old_z, St.player.get("radius"))
	Stage11RootWorld.stage11_root_resolve(pos, St.player.get("radius"), feet_y)
	NusantaraWarden.resolve_nusantara_warden_block(W(), pos, St.player.get("radius"))
	Crates.resolve_crate_block(pos, St.player.get("radius"))
	Barrels.resolve_barrel_block(pos, St.player.get("radius"))
	Coll.slide_walk(Stage11RootWorld.stage11_root_walk, pos, old_x, old_z, St.player.get("radius"))


func ground_height(_a0 = null, _a1 = null, _a2 = null):
	return Stage11RootWorld.stage11_root_ground_height(_a0, _a1)


func bullet_blocked(b = null):
	if root_machine_bullet_hit(b):
		return true
	if NusantaraWarden.nusantara_warden_bullet_hit(W(), b):
		return true
	return Stage11RootWorld.stage11_root_seg_blocked(b.get("px"), b.get("pz"), b.get("mesh").position.x, b.get("mesh").position.z)


func blast_blocked(_a0 = null, _a1 = null, _a2 = null, _a3 = null, _a4 = null):
	return Stage11RootWorld.stage11_root_seg_blocked(_a0, _a1, _a2, _a3)


func grenade_collide(g = null, old_x = null, old_z = null):
	if not Stage11RootWorld.stage11_root_walk(g.get("mesh").position.x, g.get("mesh").position.z, 2.0):
		g.mesh.position.x = old_x
		g.mesh.position.z = old_z
		g.vx *= -0.4
		g.vz *= -0.4
	var _p1 := V3.of(g.mesh.position)
	Stage11RootWorld.stage11_root_resolve(_p1, 2.0, 0.0)
	g.mesh.position = _p1.v()
	var _p2 := V3.of(g.mesh.position)
	NusantaraWarden.resolve_nusantara_warden_block(W(), _p2, 2.0)
	g.mesh.position = _p2.v()


var _ai_cfg: Dictionary = {}
var _clamp_cfg: Dictionary = {}


static func _s11r_los(x0 = null, z0 = null, x1 = null, z1 = null):
	return not Stage11RootWorld.stage11_root_seg_blocked(x0, z0, x1, z1)


func robot_ai(bot = null, dt = null, step_ = null):
	if bot.get("machineBirth") or reveal_playing or death_playing:
		bot.state = "idle"
		bot.moving = false
		bot.aiming = false
		return {}
	var nav = Stage11RootWorld.stage11_root_nav()
	if _ai_cfg.is_empty() or _ai_cfg.get("nav") != nav:
		_ai_cfg = {
			walkable = Stage11RootWorld.stage11_root_walk, resolve = Stage11RootWorld.stage11_root_resolve,
			nav = nav, los = _s11r_los,
		}
	return CampCommon.campaign_robot_ai(bot, dt, step_, _ai_cfg)


func clamp_robot(bot = null, old_x = null, old_z = null):
	if _clamp_cfg.is_empty():
		_clamp_cfg = {walkable = Stage11RootWorld.stage11_root_walk, resolve = Stage11RootWorld.stage11_root_resolve}
	CampCommon.campaign_clamp_robot(bot, old_x, old_z, _clamp_cfg)


func clamp_drop_pos(x = null, z = null):
	return [x, z] if Stage11RootWorld.stage11_root_walk(x, z, 2.0) else [Stage11RootWorld.S11_ROOT_START.x, 0.0]


func hud_status():
	if Stage11Runtime.phase == "rootCorridor":
		return "Reach the root hall door"
	if Stage11Runtime.phase == "corridorBattle":
		return "Destroy the fabricators"
	if Stage11Runtime.phase == "doorHacking":
		return "Breach root hall authority"
	if Stage11Runtime.phase == "doorLocked":
		return "Hack the large root hall door"
	if Stage11Runtime.phase == "insertDrive":
		return "Insert the kill-switch drive"
	if Stage11Runtime.phase == "wardenReveal":
		return "Hold while the root chamber responds"
	if Stage11Runtime.phase == "wardenDeath":
		return "Survive the Warden core failure"
	if Stage11Runtime.phase == "wardenBattle" or Stage11Runtime.phase == "wardenIntro":
		var wd = NusantaraWarden.nusantara_warden_debug(W())
		if wd.get("phase") == "jam1":
			return "Destroy the exposed capacitors"
		if wd.get("phase") == "jam2":
			return "Destroy the exposed couplings"
		return "Fight the Nusantara Warden and protect the upload"
	if Stage11Runtime.phase == "broadcast":
		return "Protect the national broadcast"
	if Stage11Runtime.phase == "anomaly":
		return "Investigate the sovereign anomaly"
	if Stage11Runtime.phase == "complete":
		return "Follow the Jakarta coordinate lock"
	return "Upload the kill-switch"


func radar_landmarks(plot = null):
	var live_machines = Stage11RootWorld.stage11_root_machines().filter(func(m): return m.get("alive"))
	var marks = (live_machines if live_machines.size() else [Stage11RootWorld.S11_DOOR_STAND]) if not door_hacked else [Stage11RootWorld.S11_INSERT_STAND] if Stage11Runtime.phase == "insertDrive" else []
	var wd = NusantaraWarden.nusantara_warden_debug(W())
	if wd.get("active") and not wd.get("deathDone") and Kit.g(wd, "position") != null:
		marks.append(wd.position)
	for p in marks:
		plot.call(p.x - Rig.camera.position.x, p.z - Rig.camera.position.z, "#ffb03b", 5.0, true)
