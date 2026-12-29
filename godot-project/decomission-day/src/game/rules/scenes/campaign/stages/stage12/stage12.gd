class_name GameStage12
extends "res://src/game/engine/scene_hooks.gd"

# port dari src/scenes/campaign/stages/stage12/index.js

const Achv = preload("res://src/game/engine/achv.gd")
const Avatar = preload("res://src/game/rules/entities/avatar.gd")
const CampCommon = preload("res://src/game/rules/scenes/campaign/utility/camp_common.gd")
const Cfg = preload("res://src/game/engine/cfg.gd")
const Cityscape = preload("res://src/game/rules/scenes/campaign/utility/cityscape.gd")
const Coll = preload("res://src/game/engine/coll.gd")
const Dlg = preload("res://src/game/engine/dlg.gd")
const Dom = preload("res://src/game/engine/dom.gd")
const Drops = preload("res://src/game/rules/entities/drops.gd")
const Game = preload("res://src/game/rules/core/game.gd")
const Hud = preload("res://src/game/engine/hud.gd")
const Inp = preload("res://src/game/engine/inp.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Lighting = preload("res://src/game/engine/lighting.gd")
const Mahapatih = preload("res://src/game/rules/entities/mahapatih.gd")
const Plr = preload("res://src/game/rules/entities/plr.gd")
const Rig = preload("res://src/game/engine/rig.gd")
const Robots = preload("res://src/game/rules/entities/robots.gd")
const SaveGame = preload("res://src/game/engine/save_game.gd")
const SceneMan = preload("res://src/game/rules/core/scene_man.gd")
const Sfx = preload("res://src/game/engine/sfx.gd")
const St = preload("res://src/game/rules/core/st.gd")
const Stage12Epilogue = preload("res://src/game/rules/scenes/campaign/stages/stage12/stage12_epilogue.gd")
const Stage12World = preload("res://src/game/rules/scenes/campaign/stages/stage12/stage12_world.gd")
const Transition = preload("res://src/game/rules/scenes/campaign/utility/transition.gd")
const V3 = preload("res://src/game/engine/v3.gd")
const WorldReg = preload("res://src/game/engine/world_reg.gd")

const PLAY_CAM := {x = -82.0, y = 132.0, z = 82.0}
const BOSS_CAM := {x = -112.0, y = 165.0, z = 112.0}

static var STAGE12_DIALOGUE = null
static var cine_cam = null
static var boss_context = null
static var world_root = null
static var boss = null
static var phase = null
static var complete = null
static var elapsed = null
static var cine = null
static var boss_reveal_t = null
static var gate_armed = null
static var park_sealed = null
static var completion_committed = null
static var final_screen_shown = null
static var guard_spawned = null
static var guard_census = null
static var guard_supplies_placed = null
static var dialogue_current = null
static var dialogue_queue = null
static var dialogue_seen = null
static var dialogue_t = null
static var dialogue_chars = null
static var stage12_scene = null


static func _boot():
	STAGE12_DIALOGUE = Dlg.dialogue_map("campaign.stage12.lines")
	cine_cam = Kit.merge([Rig.CAM_OFF_DEFAULT])
	boss_context = {
		center = Stage12World.S12_BOSS_CENTER, chargeLanes = Stage12World.S12_CHARGE_LANES,
		avoid = Stage12World.S12_BOSS_AVOID, clampBoss = Stage12World.clamp_stage12_boss,
		projectileAllowed = func(x = null, z = null): return x >= Stage12World.S12_ARENA_BOUNDS.get("x0", NAN) and x <= Stage12World.S12_ARENA_BOUNDS.get("x1", NAN) and z >= Stage12World.S12_ARENA_BOUNDS.get("z0", NAN) and z <= Stage12World.S12_ARENA_BOUNDS.get("z1", NAN),
		wreckDir = {x = -1.0, z = 0.2},
	}
	world_root = null
	boss = null
	phase = "returnCine"
	complete = false
	elapsed = 0.0
	cine = null
	boss_reveal_t = 0.0
	gate_armed = false
	park_sealed = false
	completion_committed = false
	final_screen_shown = false
	guard_spawned = {}
	guard_census = []
	guard_supplies_placed = false
	dialogue_current = null
	dialogue_queue = []
	dialogue_seen = {}
	dialogue_t = 0.0
	dialogue_chars = 0.0
	stage12_scene = GameStage12.new()


func _init():
	_hk = {id = true, lights_key = true, allow_battle_music = true, enter = true, exit = true, restart_scene = true, cheat_skip_to_stage = true, award_kill = true, allows_player_action = true, update_mode = true, player_collide = true, ground_height = true, bullet_blocked = true, blast_blocked = true, grenade_collide = true, robot_ai = true, clamp_robot = true, clamp_drop_pos = true, hud_status = true, radar_landmarks = true, cam_bounds = true, cam_look_y = true, cam_offset = true}


static func stage_cfg():
	return Cfg.data.campaign.stage12


static func boss_cfg():
	return Cfg.data.campaign.bosses.mahapatih


static func ensure_stage12_world(parent = Rig.scene):
	world_root = Stage12World.ensure_stage12_world()
	Stage12Epilogue.ensure_stage12_epilogue(world_root)
	if boss == null:
		boss = Mahapatih.create_mahapatih({
			parent = world_root, active = false, x = Stage12World.S12_BOSS_CENTER.x,
			z = Stage12World.S12_BOSS_CENTER.z,
		})
		Mahapatih.set_mahapatih_warmup_visible(boss, true)
	return world_root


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
	if not dialogue_current:
		Avatar.set_avatar_radio_pose(false)
	render_dialogue()


static func queue_dialogue(key = null, repeat = false):
	if repeat == null:
		repeat = false
	var line = STAGE12_DIALOGUE[key]
	if not line or not repeat and dialogue_seen.has(Kit.nk(key)):
		return false
	if not repeat:
		dialogue_seen[key] = true
	dialogue_queue.append(Kit.merge([{key = key}, line]))
	if not dialogue_current:
		Avatar.set_avatar_radio_pose(true)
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
	Avatar.set_avatar_radio_pose(false)
	Dom.hide_stage_radio_dialogue()


static func dialogue_idle():
	return not dialogue_current and dialogue_queue.size() == 0.0


static func clear_stage12_robots():
	for i in range(St.robots.size() - 1, -1, -1):
		if St.robots[i].get("stage") == 12.0:
			Robots.dispose_robot(St.robots[i])
			Rig.scene.remove(St.robots[i].get("mesh"))
			St.robots.remove_at(i)


static func encounter_point(raw):
	return {
		x = Stage12World.S12_ORIGIN.x + raw.x if absf(raw.x) < 10000.0 else raw.x,
		z = Stage12World.S12_ORIGIN.z + raw.z if absf(raw.z) < 10000.0 else raw.z,
	}


static func encounter_trigger(raw):
	return Stage12World.S12_ORIGIN.x + raw if absf(raw) < 10000.0 else raw


static func spawn_encounter(encounter):
	if not encounter or guard_spawned.has(Kit.nk(encounter.get("id"))):
		return 0.0
	guard_spawned[encounter.get("id")] = true
	var total = 0.0
	for pi in encounter.get("points").size():
		var spec = encounter.get("points")[pi]
		var center = encounter_point(spec)
		for i in Kit.count(maxf(0.0, Kit.i32(spec.get("count")))):
			var col = fmod(i, 4.0)
			var row = Kit.i32(i / 4.0)
			var x = center.x + (col - 1.5) * 13.0 + row * 3.0
			var z = center.z + (row - 0.5) * 15.0 + (4.0 if fmod(col, 2.0) else -4.0)
			CampCommon.spawn_campaign_robot(x, z, 12.0, spec.get("cls"), false)
			var bot = St.robots[St.robots.size() - 1]
			bot.offlineGuard = true
			bot.hardwired = true
			bot.encounter = encounter.get("id")
			bot.viewportAwake = false
			total += 1.0
	var census = Kit.find(guard_census, func(x): return Kit.same(x.get("id"), encounter.get("id")))
	if census:
		census.spawned = true
		census.spawnedTotal = total
	return total


static func prepare_configured_guards():
	var _fn1 = func(encounter):
		return {
			id = encounter.get("id"),
			total = encounter.get("points").reduce(func(n, p): return n + maxf(0.0, Kit.i32(p.get("count"))), 0.0),
			triggerX = encounter_trigger(encounter.get("triggerX")), spawned = false, spawnedTotal = 0.0,
			activated = false,
		}
	guard_census = Kit.or_(stage_cfg().get("encounters"), []).map(_fn1)
	for encounter in Kit.or_(stage_cfg().get("encounters"), []):
		spawn_encounter(encounter)


static func stage12_robot_in_view(bot = null):
	var s = bot.get("scl")
	return Rig.ball_in_view(bot.mesh.position, (s if s else 1.0) * 7.0, Rig.CAM_OFF)


static func all_guards_down():
	return guard_census.size() > 0.0 and guard_census.all(func(e): return e.get("spawned")) and CampCommon.count_stage_robots(12.0) == 0.0


static func boss_trigger_range():
	return maxf(1.0, stage_cfg().get("bossTriggerMeters")) * Cfg.CAMP_M


static func place_boss_resupply():
	if guard_supplies_placed:
		return
	guard_supplies_placed = true
	var x = Stage12World.S12_ARENA_ENTRY.x - 36.0
	var z = Stage12World.S12_ARENA_ENTRY.z
	for _e1 in [["pistol", -18.0], ["rifle", -6.0], ["shotgun", 6.0], ["launcher", 18.0]]:
		var weapon = _e1[0]
		var dz = _e1[1]
		Drops.spawn_ammo_drop(x, z + dz, weapon, 1000000000.0)
	Drops.spawn_medkit_drop(x - 14.0, z, 1000000000.0)
	Dom.show_stage_msg("BLACK GUARD DOWN — FINAL RESUPPLY DEPLOYED", 4300.0)


static func cleanup_cine(reveal_sec = 0.0):
	if reveal_sec == null:
		reveal_sec = 0.0
	cine = null
	Dom.hide_cutscene_skip()
	Rig.set_cine_focus(null)
	Dom.set_cine_bars(false)
	Dom.set_cine_fade(0.0, reveal_sec)
	St.set_cinematic_active(false)


static func finish_return_cine(skipped = false):
	if skipped:
		reset_dialogue()
	Stage12World.update_stage12_transport(0.0, 1.0, true)
	cleanup_cine(stage_cfg().get("fadeSec"))
	phase = "silentApproach"
	gate_armed = false
	park_sealed = false
	queue_dialogue("monasAhead")
	Dom.show_stage_msg("ADVANCE THROUGH SILENT JAKARTA — REACH MEDAN MERDEKA", 4800.0)


static func start_return_cine():
	Inp.release_inputs()
	Plr.clear_move_target()
	St.keys.d = false
	St.keys.s = St.keys.get("d")
	St.keys.a = St.keys.get("s")
	St.keys.w = St.keys.get("a")
	St.set_cinematic_active(true)
	Dom.set_cine_bars(true)
	Dom.set_cine_fade(0.0, 0.0)
	cine = {kind = "return", t = 0.0, dialogue = false, deployed = false}
	cine_cam.x = 145.0
	cine_cam.y = 175.0
	cine_cam.z = 128.0
	Rig.set_cine_focus(Stage12World.S12_START.x - 60.0, Stage12World.S12_START.z, true)
	Dom.show_cutscene_skip(func(): return finish_return_cine(true))


static func update_return_cine(dt):
	var c = stage_cfg().get("returnCine")
	cine.t += dt
	if not Kit.truthy(cine.get("dialogue")):
		cine.dialogue = true
		queue_dialogue("returnJakarta")
	var progress = cine.get("t") / maxf(0.1, c.get("deploySec"))
	cine.deployed = cine.get("t", NAN) >= c.get("deploySec", NAN)
	Stage12World.update_stage12_transport(dt, progress, cine.get("deployed"))
	if cine.get("deployed"):
		Rig.set_cine_focus(Stage12World.S12_START.x + 35.0, Stage12World.S12_START.z, false)
	if cine.get("t", NAN) >= c.get("durationSec", NAN) and dialogue_idle():
		finish_return_cine(false)


static func begin_vault_reveal():
	if phase == "vaultReveal" or Kit.truthy(Kit.g(boss, "active")):
		return
	phase = "vaultReveal"
	boss_reveal_t = 0.0
	Inp.release_inputs()
	Plr.clear_move_target()
	St.set_cinematic_active(true)
	Dom.set_cine_bars(true)
	cine_cam.x = -105.0
	cine_cam.y = 145.0
	cine_cam.z = 105.0
	Rig.set_cine_focus(Stage12World.S12_BOSS_CENTER.x, Stage12World.S12_BOSS_CENTER.z, true)
	Mahapatih.reset_mahapatih(boss, {
		active = true, phase = "siege", x = Stage12World.S12_BOSS_CENTER.x,
		z = Stage12World.S12_BOSS_CENTER.z, yaw = -PI / 2.0, holdSec = boss_cfg().get("attackGapSec"),
	})
	Sfx.start_boss_music()
	queue_dialogue("vaultOpening")
	queue_dialogue("gibranAnswer")
	Dom.show_stage_msg("M-0 MAHAPATIH — SOVEREIGN WAR BODY", 5200.0)


static func finish_vault_reveal():
	cleanup_cine(stage_cfg().get("fadeSec"))
	phase = "bossPhase1"


static func boss_phase_callback(next_phase = null, _a1 = null):
	if boss.get("transitionT", NAN) > 0.0:
		phase = "bossTransition"
		Inp.release_inputs()
		Plr.clear_move_target()
		St.set_cinematic_active(true)
		Dom.set_cine_bars(true)
		Dom.hide_boss_hud()
		update_phase_camera(true)
		var _fn1 = func():
			if phase == "bossTransition":
				Mahapatih.update_mahapatih(boss, boss.get("transitionT") + 0.01, Kit.merge([boss_context, {allowAttack = false, onPhase = boss_phase_callback}]))
		Dom.show_cutscene_skip(_fn1)
		return
	if phase == "bossTransition":
		cleanup_cine(stage_cfg().get("fadeSec"))
	if next_phase == "transition":
		phase = "bossTransition"
		Dom.show_stage_msg("SIEGE CHASSIS RUPTURED", 3500.0)
	elif next_phase == "personal":
		phase = "bossPhase2"
		queue_dialogue("phaseTwo")
		Dom.show_stage_msg("MAHAPATIH COMBAT FRAME ENGAGED", 4300.0)
	elif next_phase == "hardline":
		phase = "zeroHour"
		queue_dialogue("hardlineStart")
		Dom.show_stage_msg("COUNTERMAND CHARGING — SEVER THE FOUR HARDLINES", 5200.0)
	elif next_phase == "core":
		phase = "finalCore"
		queue_dialogue("finalCore")
		Dom.show_stage_msg("SHIELD DOWN — DESTROY THE EXPOSED CORE", 4700.0)
	elif next_phase == "dying":
		phase = "bossDeath"
		Dom.hide_boss_hud()
		Sfx.stop_music()
		queue_dialogue("mahapatihDeath")
		Inp.release_inputs()
		Plr.clear_move_target()
		St.set_cinematic_active(true)
		Dom.set_cine_bars(true)
		update_death_camera(true)
		var _fn1 = func():
			if phase == "bossDeath":
				Mahapatih.update_mahapatih(boss, boss_cfg().get("deathSec"), Kit.merge([boss_context, {allowAttack = false, onPhase = boss_phase_callback}]))
		Dom.show_cutscene_skip(_fn1)
	elif next_phase == "wreck":
		start_ending()


static func update_phase_camera(snap = false):
	var b = boss_cfg()
	var duration = b.get("transitionSec") if boss.get("phase") == "transition" else b.get("phaseFx").get("hardlineSec") if boss.get("phase") == "hardline" else b.get("phaseFx").get("coreSec")
	var k = 1.0 - float(boss.get("transitionT")) / duration
	var e = k * k * (3.0 - 2.0 * k)
	var angle = atan2(boss.get("parts").get("group").position.x - Stage12World.S12_MONAS.x, boss.get("parts").get("group").position.z - Stage12World.S12_MONAS.z) + (e - 0.5) * 0.28
	var vf = Kit.or_(Kit.g(Rig.view_cam, "fov"), 50.0) * PI / 360.0
	var _v1 = Kit.g(Rig.view_cam, "aspect")
	var hf = atan(tan(vf) * (_v1 if Kit.truthy(_v1) else 16.0 / 9.0))
	var radius = 72.0 + e * 85.0 if boss.get("phase") == "hardline" else 78.0 + e * 16.0
	var distance = radius / sin(minf(vf, hf))
	cine_cam.x = sin(angle) * distance * 0.94
	cine_cam.z = cos(angle) * distance * 0.94
	cine_cam.y = 28.0 - Rig.camera.position.y + distance * sqrt(1.0 - pow(0.94, 2.0))
	Rig.set_cine_focus(boss.get("parts").get("group").position.x, boss.get("parts").get("group").position.z, snap)


static func update_death_camera(snap = false):
	var b = boss_cfg()
	var d = b.get("deathFx")
	var k = minf(1.0, float(boss.get("deathT")) / (b.get("deathSec") * d.get("ruptureFraction")))
	var pullback = k * k * (3.0 - 2.0 * k)
	var radius = b.get("bodyRadius") * 1.6 + float(d.get("debrisSpeed")) / d.get("drag") + d.get("debrisLift") * d.get("debrisLift") / (2.0 * d.get("gravity"))
	var vf = Kit.or_(Kit.g(Rig.view_cam, "fov"), 50.0) * PI / 360.0
	var _v1 = Kit.g(Rig.view_cam, "aspect")
	var hf = atan(tan(vf) * (_v1 if Kit.truthy(_v1) else 16.0 / 9.0))
	var distance = radius * (0.78 + 0.42 * pullback) / sin(minf(vf, hf))
	var base = boss.get("deathFx").get("base")
	var a = atan2(base.x - Stage12World.S12_MONAS.x, base.z - Stage12World.S12_MONAS.z) + pullback * 0.12
	cine_cam.x = sin(a) * distance * 0.88
	cine_cam.z = cos(a) * distance * 0.88
	cine_cam.y = 28.0 - Rig.camera.position.y + distance * sqrt(1.0 - pow(0.88, 2.0))
	Rig.set_cine_focus(boss.get("parts").get("group").position.x, boss.get("parts").get("group").position.z, snap)


static func anchor_callback(index = null, remaining = null):
	if remaining == boss_cfg().get("hardline").get("anchorCount") - 1.0:
		queue_dialogue("anchorOne")
	Dom.show_stage_msg("HARDLINE %s SEVERED — %s REMAINING" % [Kit.s(index + 1.0), Kit.s(remaining)], 3000.0)


static func update_boss_hud():
	var d = Mahapatih.mahapatih_debug(boss)
	if d == null or not boss.get("active") or boss.get("dead") or phase == "bossTransition":
		return Dom.hide_boss_hud()
	var hp = d.get("hp")
	var max_hp = d.get("maxHp")
	var state = "SOVEREIGN SIEGE FRAME"
	if d.get("phase") == "transition":
		state = "CHASSIS RUPTURE"
	elif d.get("phase") == "personal":
		state = "MAHAPATIH COMBAT FRAME"
	elif d.get("phase") == "hardline":
		state = "COUNTERMAND CHARGING"
		hp = d.get("hardlines").reduce(func(sum, h): return sum + h.get("hp"), 0.0)
		max_hp = d.get("hardlines").reduce(func(sum, h): return sum + h.get("maxHp"), 0.0)
	elif d.get("phase") == "core":
		state = "CORE EXPOSED" if d.get("hitVolumes").get("coreOpen") else "CORE SHUTTERS CLOSED"
	Dom.set_boss_hud({name = "M-0 MAHAPATIH — SOVEREIGN WAR BODY", hp = hp, maxHp = max_hp, state = state})


static func start_ending():
	if phase == "ending" or phase == "complete":
		return
	Mahapatih.clear_mahapatih_hazards(boss)
	Dom.hide_boss_hud()
	phase = "ending"
	reset_dialogue()
	Stage12World.hide_stage12_transport()
	cine = null
	clear_stage12_robots()
	for b in St.enemy_bullets:
		Rig.scene.remove(b.get("mesh"))
	St.enemy_bullets.clear()
	Stage12Epilogue.begin_stage12_epilogue({say = queue_dialogue, idle = dialogue_idle, done = finish_campaign}, boss.get("parts").get("group").position)


static func finish_campaign():
	if completion_committed:
		return
	Achv.complete_achievement_campaign()
	completion_committed = true
	phase = "complete"
	complete = true
	reset_dialogue()
	Dom.hide_boss_hud()
	cleanup_cine(stage_cfg().get("ending").get("fadeSec"))
	final_screen_shown = true
	Game.game_over(true, "CAMPAIGN COMPLETE", {continueLabel = "RETURN TO MAIN MENU", onContinue = func(): return Dom.exit_to_menu()})


static func gate_target():
	if park_sealed or not gate_armed:
		return 0.0
	return 1.0 if Kit.hypot(Rig.camera.position.x - Stage12World.S12_GATE.x, Rig.camera.position.z - Stage12World.S12_GATE.z) <= stage_cfg().get("gateOpenRange", NAN) else 0.0


static func seal_park():
	if park_sealed:
		return
	park_sealed = true
	phase = "parkSealed"
	Stage12World.seal_stage12_gate()
	queue_dialogue("gateSealed")
	Dom.show_stage_msg("GATE SEALED — APPROACH THE MONUMENT", 4600.0)


static func update_approach():
	if phase == "silentApproach" and guard_census.any(func(e): return (e.get("activated") if e.get("id") == "park" else false)):
		phase = "blackGuard"
		queue_dialogue("offlineWake")
		Dom.show_stage_msg("BLACK GUARD HARDLINE DETECTED", 4200.0)
	if not all_guards_down():
		return
	place_boss_resupply()
	if not gate_armed:
		gate_armed = true
		phase = "gateApproach"
		queue_dialogue("gateAhead")
		Dom.show_stage_msg("MEDAN MERDEKA GATE — THE ONLY WAY INTO THE PARK", 4600.0)
	if not park_sealed and Stage12World.stage12_inside_park(Rig.camera.position.x, Rig.camera.position.z):
		seal_park()


static func update_sealed_park():
	if Stage12World.stage12_monas_distance(Rig.camera.position.x, Rig.camera.position.z) <= boss_trigger_range():
		begin_vault_reveal()


static func reset_stage():
	phase = "returnCine"
	complete = false
	elapsed = 0.0
	cine = null
	boss_reveal_t = 0.0
	Stage12Epilogue.reset_stage12_epilogue()
	gate_armed = false
	park_sealed = false
	completion_committed = false
	final_screen_shown = false
	guard_spawned = {}
	guard_census = []
	guard_supplies_placed = false
	reset_dialogue()
	Dom.hide_boss_hud()
	Stage12World.reset_stage12_world()
	if boss != null:
		Mahapatih.reset_mahapatih(boss, {active = false})
	Dom.hide_cutscene_skip()
	Dom.set_cine_bars(false)
	Dom.set_cine_fade(0.0, 0.0)
	St.set_cinematic_active(false)


static func boss_allowed():
	return phase in ["bossPhase1", "bossTransition", "bossPhase2", "zeroHour", "finalCore", "bossDeath"]


func id():
	return "campaign-12"


func lights_key():
	return Stage12World.STAGE12_LIGHTS_KEY


func allow_battle_music():
	return false


func enter(_a0 = null):
	SaveGame.save_campaign_stage(12.0)
	world_root = ensure_stage12_world(Rig.scene)
	WorldReg.set_active_campaign_world_roots(Stage12World.STAGE12_ROOT_KEYS)
	Sfx.stop_music()
	Lighting.set_active_stage_lights(Stage12World.STAGE12_LIGHTS_KEY)
	Lighting.apply_light_preset(Rig.scene, "night")
	Cityscape.enter_city_env({background = 0x090d16, fogColor = 0x0d1118, fogNear = 210.0, fogFar = 1550.0})
	clear_stage12_robots()
	reset_stage()
	Mahapatih.reset_mahapatih(boss, {active = false, x = Stage12World.S12_BOSS_CENTER.x, z = Stage12World.S12_BOSS_CENTER.z})
	prepare_configured_guards()
	Rig.camera.position = Vector3(Stage12World.S12_START.x, Cfg.data.player.eyeHeight, Stage12World.S12_START.z)
	Rig.camera.quaternion = Quaternion(0.0, -0.7071, 0.0, 0.7071)
	St.player.vy = 0.0
	St.player.onGround = true
	start_return_cine()
	Hud.update_ui()


func exit():
	Stage12Epilogue.reset_stage12_epilogue()
	Mahapatih.clear_mahapatih_hazards(boss)
	Mahapatih.reset_mahapatih(boss, {active = false})
	reset_dialogue()
	Dom.hide_boss_hud()
	Sfx.stop_music()
	cleanup_cine(0.0)


func restart_scene():
	return SceneMan.stage_scene_for(1.0)


func cheat_skip_to_stage(n = null):
	return Transition.campaign_jump_to_stage(n)


func award_kill(_a0 = null):
	return CampCommon.campaign_award_kill(_a0)


func allows_player_action(action = null):
	return phase != "ending" or action == "moveTarget"


func update_mode(dt = null, _a1 = null):
	elapsed += dt
	update_dialogue(dt)
	Stage12World.update_stage12_world(dt)
	Stage12World.update_stage12_gate(dt, gate_target())
	if Kit.g(cine, "kind") == "return":
		update_return_cine(dt)
	elif phase == "silentApproach" or phase == "blackGuard" or phase == "gateApproach":
		update_approach()
	elif phase == "parkSealed":
		update_sealed_park()
	elif phase == "vaultReveal":
		boss_reveal_t += dt
		Mahapatih.update_mahapatih(boss, dt, Kit.merge([boss_context, {allowAttack = false, onPhase = boss_phase_callback, onAnchor = anchor_callback}]))
		if boss_reveal_t >= stage_cfg().get("fadeSec", NAN) and dialogue_idle():
			finish_vault_reveal()
	elif boss_allowed():
		Mahapatih.update_mahapatih(boss, dt, Kit.merge([boss_context, {
			allowAttack = phase != "bossTransition" and phase != "bossDeath", onPhase = boss_phase_callback,
			onAnchor = anchor_callback,
		}]))
		if phase == "bossDeath":
			update_death_camera()
		if phase == "bossTransition":
			update_phase_camera()
		update_boss_hud()
	elif phase == "ending":
		St.mouse.isDown = false
		Stage12Epilogue.update_stage12_epilogue(dt)
	Hud.update_ui()


func player_collide(pos = null, old_x = null, old_z = null, feet_y = null):
	Coll.slide_walk(Stage12World.stage12_walk, pos, old_x, old_z, St.player.get("radius"))
	Stage12World.resolve_stage12_world(pos, St.player.get("radius"), feet_y, old_x, old_z)
	Stage12Epilogue.resolve_stage12_archive(pos, St.player.get("radius"), feet_y)
	if Kit.truthy(Kit.g(boss, "active")):
		Mahapatih.resolve_mahapatih_block(boss, pos, St.player.get("radius"))
	Coll.slide_walk(Stage12World.stage12_walk, pos, old_x, old_z, St.player.get("radius"))


func ground_height(x = null, z = null, feet_y = null):
	return Stage12World.stage12_ground_height(x, z, feet_y)


func bullet_blocked(bullet = null):
	return Mahapatih.mahapatih_bullet_hit(boss, bullet, Kit.merge([boss_context, {onPhase = boss_phase_callback, onAnchor = anchor_callback}])) or Stage12World.stage12_bullet_blocked(bullet)


func blast_blocked(_a0 = null, _a1 = null, _a2 = null, _a3 = null, _a4 = null):
	return Stage12World.stage12_blast_blocked(_a0, _a1, _a2, _a3)


func grenade_collide(g = null, old_x = null, old_z = null):
	if not Stage12World.stage12_walk(g.get("mesh").position.x, g.get("mesh").position.z, 2.0):
		g.mesh.position.x = old_x
		g.mesh.position.z = old_z
		g.vx *= -0.42
		g.vz *= -0.42
	var _p1 := V3.of(g.mesh.position)
	Stage12World.resolve_stage12_world(_p1, 2.0, 0.0)
	g.mesh.position = _p1.v()


var _ai_cfg: Dictionary = {}


static func _s12_activate(z = null, _a1 = null):
	return z.get("viewportAwake")


func robot_ai(bot = null, dt = null, step_ = null):
	if boss_allowed() or phase == "ending" or phase == "complete":
		return {skip = true}
	if cine != null or not dialogue_idle():
		bot.state = "idle"
		bot.moving = false
		bot.aiming = false
		return {skip = true}
	if not bot.get("viewportAwake"):
		bot.state = "idle"
		if stage12_robot_in_view(bot):
			bot.viewportAwake = true
			bot.state = "chasing"
			var census = Kit.find(guard_census, func(e): return e.get("id") == bot.get("encounter"))
			if census:
				census.activated = true
	elif bot.get("state") == "idle":
		bot.state = "chasing"
	if _ai_cfg.is_empty():
		_ai_cfg = {
			walkable = Stage12World.stage12_walk, resolve = Stage12World.resolve_stage12_world,
			activate = _s12_activate,
		}
	return CampCommon.campaign_robot_ai(bot, dt, step_, _ai_cfg)


func clamp_robot(bot = null, old_x = null, old_z = null):
	CampCommon.campaign_clamp_robot(bot, old_x, old_z, {
		walkable = Stage12World.stage12_walk,
		resolve = func(p = null, r = null, f = null): return Stage12World.resolve_stage12_world(p, r, f, old_x, old_z),
	})


func clamp_drop_pos(x = null, z = null):
	return [x, z] if Stage12World.stage12_walk(x, z, 2.0) else [Stage12World.S12_ARENA_ENTRY.x - 42.0, 0.0]


func hud_status():
	if phase == "returnCine":
		return "Return to Monas"
	if phase == "silentApproach" or phase == "blackGuard":
		return "Clear the hardwired guards"
	if phase == "gateApproach":
		return "Find the park gate"
	if phase == "parkSealed":
		return "Approach the monument"
	var d = Mahapatih.mahapatih_debug(boss)
	if phase == "zeroHour":
		return "Disable the hardlines"
	if phase == "finalCore":
		return "Attack the exposed core" if Kit.g(Kit.g(d, "hitVolumes"), "coreOpen") else "Wait for the core shutters to open"
	if phase == "ending":
		return "Reach the archive terminal" if Stage12Epilogue.stage12_epilogue_debug().get("state") == "walk" else "The last signal"
	if phase == "complete":
		return "Campaign complete"
	return "Defeat Mahapatih"


func radar_landmarks(plot = null):
	if phase == "zeroHour":
		var d = Mahapatih.mahapatih_debug(boss)
		for h in Kit.or_(Kit.g(d, "hardlines"), []):
			if h.get("alive"):
				var s = Stage12World.S12_HARDLINE_STATIONS[h.get("index")]
				plot.call(s.x - Rig.camera.position.x, s.z - Rig.camera.position.z, "#ffb03b", 5.0, true)
	elif Kit.truthy(Kit.g(boss, "active")) and not boss.get("dead"):
		plot.call(boss.get("parts").get("group").position.x - Rig.camera.position.x, boss.get("parts").get("group").position.z - Rig.camera.position.z, "#ff4a3c", 6.0, true)
	elif phase == "gateApproach":
		plot.call(Stage12World.S12_GATE.x - Rig.camera.position.x, Stage12World.S12_GATE.z - Rig.camera.position.z, "#ffb03b", 5.0, true)
	elif phase != "parkSealed":
		plot.call(Stage12World.S12_ARENA_ENTRY.x - Rig.camera.position.x, Stage12World.S12_ARENA_ENTRY.z - Rig.camera.position.z, "#ffb03b", 5.0, true)
	plot.call(Stage12World.S12_MONAS.x - Rig.camera.position.x, Stage12World.S12_MONAS.z - Rig.camera.position.z, "#d8d2c4", 4.0, true)


func cam_bounds():
	return null


func cam_look_y():
	return Stage12Epilogue.stage12_epilogue_look_y() if phase == "ending" else 28.0 if phase == "bossDeath" or phase == "bossTransition" else null


func cam_offset():
	if cine != null or phase == "vaultReveal" or phase == "bossDeath" or phase == "bossTransition":
		return cine_cam
	if boss_allowed():
		return BOSS_CAM
	if phase == "ending":
		return Kit.or_(Stage12Epilogue.stage12_epilogue_camera(), PLAY_CAM)
	return PLAY_CAM
