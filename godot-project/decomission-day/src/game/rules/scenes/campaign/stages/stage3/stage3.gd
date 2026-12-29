class_name GameStage3
extends "res://src/game/engine/scene_hooks.gd"

# port dari src/scenes/campaign/stages/stage3/index.js

const Barrels = preload("res://src/game/rules/entities/barrels.gd")
const Batch = preload("res://src/game/engine/batch.gd")
const CampCommon = preload("res://src/game/rules/scenes/campaign/utility/camp_common.gd")
const Cfg = preload("res://src/game/engine/cfg.gd")
const Cityscape = preload("res://src/game/rules/scenes/campaign/utility/cityscape.gd")
const Coll = preload("res://src/game/engine/coll.gd")
const Crates = preload("res://src/game/rules/entities/crates.gd")
const Dlg = preload("res://src/game/engine/dlg.gd")
const Dom = preload("res://src/game/engine/dom.gd")
const Doors = preload("res://src/game/rules/scenes/campaign/utility/doors.gd")
const Drops = preload("res://src/game/rules/entities/drops.gd")
const FuturisticBench = preload("res://src/game/engine/futuristic_bench.gd")
const FuturisticChair = preload("res://src/game/engine/futuristic_chair.gd")
const FuturisticConsole = preload("res://src/game/engine/futuristic_console.gd")
const FuturisticCrate = preload("res://src/game/engine/futuristic_crate.gd")
const FuturisticCupboard = preload("res://src/game/engine/futuristic_cupboard.gd")
const FuturisticDesk = preload("res://src/game/engine/futuristic_desk.gd")
const FuturisticMeetingTable = preload("res://src/game/engine/futuristic_meeting_table.gd")
const FuturisticPlanter = preload("res://src/game/engine/futuristic_planter.gd")
const FuturisticRubble = preload("res://src/game/engine/futuristic_rubble.gd")
const FuturisticSink = preload("res://src/game/engine/futuristic_sink.gd")
const FuturisticSofa = preload("res://src/game/engine/futuristic_sofa.gd")
const FuturisticStall = preload("res://src/game/rules/entities/futuristic_stall.gd")
const Fx = preload("res://src/game/engine/fx.gd")
const Geo = preload("res://src/game/engine/geo.gd")
const Grenades = preload("res://src/game/rules/entities/grenades.gd")
const Grp = preload("res://src/game/engine/grp.gd")
const HackMinigame = preload("res://src/game/rules/scenes/campaign/utility/hack_minigame.gd")
const Hud = preload("res://src/game/engine/hud.gd")
const Interior = preload("res://src/game/rules/scenes/campaign/utility/interior.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Lamp = preload("res://src/game/engine/lamp.gd")
const Lift = preload("res://src/game/rules/scenes/campaign/utility/lift.gd")
const Lighting = preload("res://src/game/engine/lighting.gd")
const Msh = preload("res://src/game/engine/msh.gd")
const Mth = preload("res://src/game/rules/core/mth.gd")
const Mtl = preload("res://src/game/engine/mtl.gd")
const Nav = preload("res://src/game/engine/nav.gd")
const Occlusion = preload("res://src/game/engine/occlusion.gd")
const Palette = preload("res://src/game/engine/palette_.gd")
const Rig = preload("res://src/game/engine/rig.gd")
const Robots = preload("res://src/game/rules/entities/robots.gd")
const SaveGame = preload("res://src/game/engine/save_game.gd")
const SceneMan = preload("res://src/game/rules/core/scene_man.gd")
const Sfx = preload("res://src/game/engine/sfx.gd")
const SpawnRig = preload("res://src/game/rules/entities/spawn_rig.gd")
const St = preload("res://src/game/rules/core/st.gd")
const Stage3MachineDeploy = preload("res://src/game/rules/scenes/campaign/stages/stage3/stage3_machine_deploy.gd")
const Stairwell = preload("res://src/game/rules/scenes/campaign/utility/stairwell.gd")
const Tex = preload("res://src/game/engine/tex.gd")
const Transition = preload("res://src/game/rules/scenes/campaign/utility/transition.gd")
const V3 = preload("res://src/game/engine/v3.gd")
const WallFade = preload("res://src/game/engine/wall_fade.gd")
const WorldReg = preload("res://src/game/engine/world_reg.gd")

const HACK_LOCKED := 0xff3b2e
const HACK_READY := 0x2eff6a
const HACK_DONE := 0xffd23b
const S3_OCC := "campaign-3"
const RISE_MIN := 0.12

static var S3 = null
static var s3grid = null
static var S3_START = null
static var S3_STAIRS_SPAWN = null
static var S3_LIFT_SPAWN = null
static var S3_EXIT = null
static var S3_PLUS = null
static var S3_DIALOGUE = null
static var S3_TERMINALS = null
static var S3_MACHINES_DEF = null
static var S3_MAP = null
static var S3_DOORS = null
static var S3_FURNITURE = null
static var s3_static_batch = null
static var s3doors = null
static var s3_lamps = null
static var s3_hint_t = null
static var s3_phase = null
static var s3_spawn_t = null
static var s3_door = null
static var s3_door_blocker = null
static var s3_door_cx = null
static var s3_door_cz = null
static var s3_door_open = null
static var s3_door_k = null
static var s3_door_sign = null
static var s3_door_light = null
static var s3_terms = null
static var s3_hack_order = null
static var s3_hack_idx = null
static var s3_hacking = null
static var s3_hack_armed = null
static var s3_hack_cd = null
static var s3_inactive_dialogue_armed = null
static var s3_dialogue_current = null
static var s3_dialogue_queue = null
static var s3_dialogue_seen = null
static var s3_dialogue_t = null
static var s3_dialogue_chars = null
static var s3_machines = null
static var s3_deploy_t = null
static var s3_deploy_fx_t = null
static var s3_exit_sign = null
static var s3_exit_light = null
static var s3_exit_door = null
static var s3_exit_open = null
static var s3_exit_k = null
static var s3_queue = null
static var s3_queue_t = null
static var s3_rising = null
static var blockers = null
static var built = null
static var s3_nav = null
static var s3_walls = null
static var s3_world_root = null
static var S3_BARRELS = null
static var S3_CRATES = null
static var stage3_scene = null


static func _boot():
	S3 = {
		G = 40.0, ROWS = 40.0, CELL = 2.0 * Cfg.CAMP_M, H = 22.0, x0 = 0.0 - 20.0 * 2.0 * Cfg.CAMP_M,
		z0 = -20.0 * 2.0 * Cfg.CAMP_M,
	}
	s3grid = null
	S3_START = {c = 10.0, r = 16.0}
	S3_STAIRS_SPAWN = {c = 4.0, r = 6.0}
	S3_LIFT_SPAWN = {c = 10.0, r = 19.0}
	S3_EXIT = {c0 = 18.0, r0 = 37.0, c1 = 21.0, r1 = 39.0}
	S3_PLUS = {c0 = 18.0, c1 = 21.0, r = 29.0}
	S3_DIALOGUE = Dlg.dialogue_map("campaign.stage3.lines")
	S3_TERMINALS = [
		{room = "Ruang C", c = 24.0, r = 1.0, face = 1.0, sc = 24.5, sr = 2.0},
		{room = "Ruang D", c = 34.0, r = 1.0, face = 1.0, sc = 34.5, sr = 2.0},
		{room = "West Wing", c = 3.0, r = 12.0, face = 1.0, sc = 3.5, sr = 13.0},
		{room = "East Wing", c = 35.0, r = 12.0, face = 1.0, sc = 35.5, sr = 13.0},
		{room = "Supply Room", c = 2.0, r = 28.0, face = -1.0, sc = 2.5, sr = 27.0},
	]
	S3_MACHINES_DEF = [
		{cc = 2.0, cr = 32.0, sc = 6.0, sr = 32.0, face = 1.0},
		{cc = 36.0, cr = 32.0, sc = 33.0, sr = 32.0, face = -1.0},
	]
	S3_MAP = [
		"########################################", "#......#...........#..........#........#",
		"#......#...........#..........#........#", "#......#...........#..........#........#",
		"#......#...........#..........#........#", "#......#...........#..........#........#",
		"#......#...........#..........#........#", "#......#...........#..........#........#",
		"#......#...........#####..#######......#", "#......................................#",
		"#......................................#", "#########.....#..............#..########",
		"#.............#..............#..#......#", "#.............#..............#..#......#",
		"#.......#.....#..............#..#......#", "#.......#..............................#",
		"#.......#..............................#", "#.......#.....#..............#..#......#",
		"#.......#.....#..............#..#......#", "#.......#.....#..............#..#......#",
		"############..#..............#..########", "#......................................#",
		"#......................................#", "#..........#....................#......#",
		"#..........#....................#......#", "#..........#....................#......#",
		"#..........#....................#......#", "#..........#....................#......#",
		"#..........#....................#......#", "##################....##################",
		"#......................................#", "#......................................#",
		"#......................................#", "#......................................#",
		"#......................................#", "#......................................#",
		"#......................................#", "#......................................#",
		"#......................................#", "##################....##################",
	]
	S3_DOORS = [
		{c0 = 24.0, r0 = 8.0, c1 = 25.0, r1 = 8.0, dir = "ns"},
		{c0 = 32.0, r0 = 9.0, c1 = 32.0, r1 = 10.0, dir = "ew"},
		{c0 = 8.0, r0 = 12.0, c1 = 8.0, r1 = 13.0, dir = "ew"},
		{c0 = 32.0, r0 = 15.0, c1 = 32.0, r1 = 16.0, dir = "ew"},
		{c0 = 11.0, r0 = 21.0, c1 = 11.0, r1 = 22.0, dir = "ew"},
		{c0 = 32.0, r0 = 21.0, c1 = 32.0, r1 = 22.0, dir = "ew"},
	]
	S3_FURNITURE = [
		["cupboard", 6.0, 3.0, 6.0, 15.0, 20.0], ["desk", 2.0, 7.0, 14.0, 7.0, 10.0],
		["cupboard", 8.0, 1.0, 6.0, 15.0, 20.0], ["planter", 18.0, 2.0, 8.0, 11.0, 8.0],
		["box", 12.0, 7.0, 12.0, 9.0, 12.0], ["cupboard", 29.0, 2.0, 6.0, 15.0, 24.0],
		["planter", 20.0, 7.0, 8.0, 11.0, 8.0], ["box", 27.0, 3.0, 12.0, 9.0, 12.0],
		["cupboard", 31.0, 2.0, 6.0, 15.0, 24.0], ["box", 37.0, 2.0, 12.0, 9.0, 12.0],
		["desk", 33.0, 7.0, 18.0, 7.0, 10.0], ["cupboard", 12.0, 15.0, 6.0, 15.0, 16.0],
		["cupboard", 28.0, 12.0, 6.0, 15.0, 24.0], ["desk", 20.0, 13.0, 20.0, 7.0, 12.0],
		["box", 16.0, 19.0, 12.0, 9.0, 12.0], ["planter", 22.0, 19.0, 8.0, 11.0, 8.0],
		["cupboard", 31.0, 24.0, 6.0, 15.0, 26.0], ["desk", 17.0, 27.0, 20.0, 7.0, 12.0],
		["box", 24.0, 22.0, 12.0, 9.0, 12.0], ["bench", 13.0, 25.0, 16.0, 6.0, 7.0],
		["cupboard", 10.0, 26.0, 6.0, 15.0, 20.0], ["box", 5.0, 22.0, 12.0, 9.0, 12.0],
		["stall", 37.0, 22.0, 2.0, 15.0, 10.0], ["sink", 33.0, 27.0, 10.0, 8.0, 4.0],
		["cupboard", 1.0, 31.0, 6.0, 15.0, 20.0], ["box", 10.0, 38.0, 14.0, 9.0, 14.0],
		["planter", 17.0, 31.0, 8.0, 11.0, 8.0], ["cupboard", 38.0, 31.0, 6.0, 15.0, 20.0],
		["box", 29.0, 38.0, 14.0, 9.0, 14.0], ["planter", 22.0, 31.0, 8.0, 11.0, 8.0],
		["cupboard", 5.0, 1.0, 20.0, 15.0, 6.0], ["rubble", 2.0, 10.0, 12.0, 9.0, 12.0],
		["desk", 10.0, 1.0, 22.0, 7.0, 12.0], ["cupboard", 16.0, 1.0, 20.0, 15.0, 6.0],
		["box", 13.0, 1.0, 14.0, 9.0, 14.0], ["planter", 9.0, 8.0, 8.0, 11.0, 8.0],
		["sofa", 17.0, 4.0, 18.0, 6.0, 14.0], ["cupboard", 28.0, 1.0, 20.0, 15.0, 6.0],
		["box", 20.0, 6.0, 14.0, 9.0, 14.0], ["planter", 23.0, 1.0, 8.0, 11.0, 8.0],
		["cupboard", 38.0, 8.0, 6.0, 15.0, 20.0], ["box", 37.0, 1.0, 14.0, 9.0, 14.0],
		["bench", 32.0, 1.0, 18.0, 6.0, 7.0], ["box", 12.0, 11.0, 14.0, 9.0, 14.0],
		["console", 12.0, 18.0, 16.0, 7.0, 8.0], ["desk", 14.0, 15.0, 22.0, 7.0, 12.0],
		["cupboard", 15.0, 19.0, 6.0, 15.0, 20.0], ["box", 27.0, 11.0, 14.0, 9.0, 14.0],
		["console", 27.0, 20.0, 16.0, 7.0, 8.0], ["planter", 28.0, 15.0, 8.0, 11.0, 8.0],
		["sofa", 16.0, 11.0, 18.0, 6.0, 14.0], ["desk", 29.0, 21.0, 22.0, 7.0, 12.0],
		["cupboard", 14.0, 28.0, 20.0, 15.0, 6.0], ["box", 30.0, 25.0, 14.0, 9.0, 14.0],
		["bench", 16.0, 21.0, 18.0, 6.0, 7.0], ["planter", 26.0, 27.0, 8.0, 11.0, 8.0],
		["sofa", 25.0, 21.0, 18.0, 6.0, 14.0], ["cupboard", 1.0, 22.0, 6.0, 15.0, 20.0],
		["box", 1.0, 25.0, 14.0, 9.0, 14.0], ["stall", 38.0, 21.0, 10.0, 15.0, 2.0],
		["sink", 38.0, 28.0, 10.0, 8.0, 4.0], ["box", 1.0, 37.0, 14.0, 9.0, 14.0],
		["cupboard", 1.0, 33.0, 6.0, 15.0, 20.0], ["rubble", 16.0, 30.0, 12.0, 9.0, 12.0],
		["box", 12.0, 30.0, 14.0, 9.0, 14.0], ["planter", 8.0, 38.0, 8.0, 11.0, 8.0],
		["box", 37.0, 30.0, 14.0, 9.0, 14.0], ["cupboard", 37.0, 38.0, 20.0, 15.0, 6.0],
		["rubble", 23.0, 38.0, 12.0, 9.0, 12.0], ["box", 26.0, 30.0, 14.0, 9.0, 14.0],
		["planter", 32.0, 30.0, 8.0, 11.0, 8.0], ["bench", 8.0, 8.0, 7.0, 6.0, 18.0],
		["box", 8.0, 3.0, 14.0, 9.0, 14.0], ["box", 11.0, 11.0, 14.0, 9.0, 14.0],
		["box", 15.0, 13.0, 14.0, 9.0, 14.0], ["cupboard", 15.0, 17.0, 6.0, 15.0, 20.0],
		["bench", 28.0, 16.0, 18.0, 6.0, 7.0], ["planter", 27.0, 12.0, 8.0, 11.0, 8.0],
		["desk", 24.0, 20.0, 22.0, 7.0, 12.0], ["box", 12.0, 27.0, 14.0, 9.0, 14.0],
		["cupboard", 31.0, 27.0, 6.0, 15.0, 20.0], ["console", 16.0, 28.0, 16.0, 7.0, 8.0],
		["planter", 27.0, 28.0, 8.0, 11.0, 8.0], ["desk", 29.0, 22.0, 22.0, 7.0, 12.0],
		["box", 5.0, 21.0, 14.0, 9.0, 14.0], ["bench", 6.0, 28.0, 18.0, 6.0, 7.0],
		["planter", 3.0, 24.0, 8.0, 11.0, 8.0], ["box", 36.0, 21.0, 14.0, 9.0, 14.0],
		["box", 1.0, 35.0, 14.0, 9.0, 14.0], ["cupboard", 2.0, 30.0, 20.0, 15.0, 6.0],
		["planter", 15.0, 30.0, 8.0, 11.0, 8.0], ["rubble", 5.0, 38.0, 12.0, 9.0, 12.0],
		["box", 36.0, 30.0, 14.0, 9.0, 14.0], ["cupboard", 35.0, 38.0, 20.0, 15.0, 6.0],
		["planter", 24.0, 38.0, 8.0, 11.0, 8.0], ["rubble", 27.0, 30.0, 12.0, 9.0, 12.0],
	]
	s3_static_batch = []
	s3doors = null
	s3_lamps = []
	s3_hint_t = 0.0
	s3_phase = "door"
	s3_spawn_t = 0.0
	s3_door = null
	s3_door_blocker = null
	s3_door_cx = 0.0
	s3_door_cz = 0.0
	s3_door_open = false
	s3_door_k = 0.0
	s3_door_sign = null
	s3_door_light = null
	s3_terms = []
	s3_hack_order = []
	s3_hack_idx = 0.0
	s3_hacking = false
	s3_hack_armed = true
	s3_hack_cd = 0.0
	s3_inactive_dialogue_armed = true
	s3_dialogue_current = null
	s3_dialogue_queue = []
	s3_dialogue_seen = {}
	s3_dialogue_t = 0.0
	s3_dialogue_chars = 0.0
	s3_machines = []
	s3_deploy_t = -1.0
	s3_deploy_fx_t = 0.0
	s3_exit_sign = null
	s3_exit_light = null
	s3_exit_door = null
	s3_exit_open = false
	s3_exit_k = 0.0
	s3_queue = []
	s3_queue_t = 0.0
	s3_rising = []
	blockers = []
	built = false
	s3_nav = null
	s3_walls = null
	s3_world_root = null
	S3_BARRELS = [[12.0, 34.0], [27.0, 34.0], [19.0, 32.0], [19.0, 36.0], [19.0, 24.0]]
	S3_CRATES = [
		[5.0, 9.0], [3.0, 10.0], [10.0, 3.0], [17.0, 7.0], [18.0, 3.0], [21.0, 2.0], [28.0, 7.0],
		[29.0, 4.0], [38.0, 4.0], [34.0, 7.0], [38.0, 2.0], [12.0, 13.0], [12.0, 17.0], [17.0, 13.0],
		[26.0, 18.0], [28.0, 19.0], [15.0, 12.0], [14.0, 22.0], [29.0, 27.0], [12.0, 26.0], [25.0, 28.0],
		[7.0, 26.0], [5.0, 27.0], [34.0, 22.0], [34.0, 28.0], [8.0, 31.0], [15.0, 37.0], [2.0, 38.0],
		[4.0, 30.0], [24.0, 31.0], [31.0, 37.0], [38.0, 37.0], [28.0, 30.0],
	]
	stage3_scene = GameStage3.new()


func _init():
	_hk = {id = true, lights_key = true, cam_offset = true, enter = true, exit = true, restart_scene = true, cheat_skip_to_stage = true, award_kill = true, update_mode = true, player_collide = true, ground_height = true, bullet_blocked = true, blast_blocked = true, grenade_collide = true, robot_ai = true, clamp_robot = true, clamp_drop_pos = true, hud_status = true, radar_landmarks = true}


static func s3_cell(c = null, r = null):
	return {x = S3.get("x0") + (c + 0.5) * S3.get("CELL"), z = S3.get("z0") + (r + 0.5) * S3.get("CELL")}


static func s3_hack_required():
	var n = Cfg.data.campaign.stage3.hackRequired
	return maxf(1.0, minf(S3_TERMINALS.size(), Kit.i32(n) if n != null else 3.0))


static func render_s3_dialogue():
	if not s3_dialogue_current:
		Dom.hide_stage_radio_dialogue()
		return
	var line = s3_dialogue_current
	s3_dialogue_chars = maxf(0.0, minf(line.get("text").length(), Kit.i32(s3_dialogue_chars)))
	Dom.show_stage_radio_dialogue(line.get("speaker"), Kit.substr(line.get("text"), 0.0, s3_dialogue_chars), s3_dialogue_chars < line.get("text").length())


static func begin_next_s3_dialogue():
	s3_dialogue_current = Kit.or_(s3_dialogue_queue.pop_front(), null)
	s3_dialogue_t = 0.0
	s3_dialogue_chars = 0.0
	render_s3_dialogue()


static func queue_s3_dialogue(key, repeatable = false):
	var line = S3_DIALOGUE[key]
	if not line:
		return false
	if not repeatable and s3_dialogue_seen.has(Kit.nk(key)):
		return false
	if repeatable and (Kit.same(Kit.g(s3_dialogue_current, "key"), key) or s3_dialogue_queue.any(func(q): return Kit.same(q.get("key"), key))):
		return false
	if not repeatable:
		s3_dialogue_seen[key] = true
	s3_dialogue_queue.append({key = key, speaker = line.get("speaker"), text = line.get("text")})
	if not s3_dialogue_current:
		begin_next_s3_dialogue()
	return true


static func reset_s3_dialogue():
	s3_dialogue_current = null
	s3_dialogue_queue = []
	s3_dialogue_seen = {}
	s3_dialogue_t = 0.0
	s3_dialogue_chars = 0.0
	s3_inactive_dialogue_armed = true
	Dom.hide_stage_radio_dialogue()


static func update_s3_dialogue(dt):
	if not s3_dialogue_current:
		return
	var dialogue = Cfg.data.campaign.dialogue
	var cps = maxf(1.0, dialogue.get("cps"))
	var hold_sec = maxf(0.0, dialogue.get("holdSec"))
	s3_dialogue_t += dt
	while s3_dialogue_current:
		var line_sec = s3_dialogue_current.get("text").length() / cps + hold_sec
		if s3_dialogue_t < line_sec:
			s3_dialogue_chars = floorf(s3_dialogue_t * cps)
			render_s3_dialogue()
			return
		s3_dialogue_chars = s3_dialogue_current.get("text").length()
		render_s3_dialogue()
		s3_dialogue_t -= line_sec
		begin_next_s3_dialogue()


static func ensure_world():
	if not built:
		built = true
		build_world()


static func build_s3_grid():
	s3grid = S3_MAP.map(func(row): return Kit.list(row).duplicate().map(func(ch): return 1.0 if ch == "#" else 0.0))


static func s3_wall(c, r):
	return c < 0.0 or r < 0.0 or c >= S3.get("G", NAN) or r >= S3.get("ROWS", NAN) or s3grid[r][c] == 1.0


static func stage3_walk(x = null, z = null, r = null):
	if s3grid == null:
		return false
	var c0 = floorf(float(x - r - S3.get("x0")) / S3.get("CELL"))
	var c1 = floorf(float(x + r - S3.get("x0")) / S3.get("CELL"))
	var r0 = floorf(float(z - r - S3.get("z0")) / S3.get("CELL"))
	var r1 = floorf(float(z + r - S3.get("z0")) / S3.get("CELL"))
	var rr = r0
	while rr <= r1:
		var cc = c0
		while cc <= c1:
			if s3_wall(cc, rr):
				return false
			cc += 1.0
		rr += 1.0
	return true


static func s3_los(x1, z1, x2, z2):
	if s3grid == null:
		return true
	var dx = x2 - x1
	var dz = z2 - z1
	var dist = Kit.hypot(dx, dz)
	var steps = maxf(1.0, ceilf(dist / (S3.get("CELL") * 0.5)))
	for i in range(1, Kit.count(steps)):
		var t = i / steps
		var c = floorf((x1 + dx * t - S3.get("x0")) / S3.get("CELL"))
		var r = floorf((z1 + dz * t - S3.get("z0")) / S3.get("CELL"))
		if s3_wall(c, r):
			return false
	return true


static func s3_seg_hits_wall(x1, z1, x2, z2):
	var dist = Kit.hypot(x2 - x1, z2 - z1)
	var steps = maxf(1.0, ceilf(dist / 7.0))
	for i in range(1, Kit.count(steps, true)):
		var t = i / steps
		var c = floorf((x1 + (x2 - x1) * t - S3.get("x0")) / S3.get("CELL"))
		var r = floorf((z1 + (z2 - z1) * t - S3.get("z0")) / S3.get("CELL"))
		if s3_wall(c, r):
			return true
	return false


static func seg_hits_rect(x0, z0, x1, z1, cx, cz, hx, hz):
	var dist = Kit.hypot(x1 - x0, z1 - z0)
	var steps = maxf(1.0, ceilf(dist / 6.0))
	for i in Kit.count(steps, true):
		var t = i / steps
		if absf(x0 + (x1 - x0) * t - cx) <= hx and absf(z0 + (z1 - z0) * t - cz) <= hz:
			return true
	return false


static func resolve(pos = null, radius = null, feet_y = null):
	return Coll.resolve_blockers(pos, radius, feet_y, blockers)


static func s3_machines_alive():
	return s3_machines.reduce(func(a, m): return a + (1.0 if m.get("alive") else 0.0), 0.0)


static func build_blast_door(w):
	var g = Grp.new()
	var h = S3.get("H")
	var d = 4.5
	var gun = Mtl.lambert({color = Palette.PAL.gunmetal})
	var steel = Mtl.lambert({color = Palette.PAL.steel})
	var ink = Mtl.lambert({color = Palette.PAL.ink})
	var teal = Mtl.basic({color = Palette.PAL.tech, toneMapped = false})
	var hazard = Mtl.basic({color = Palette.PAL.hazard, toneMapped = false})
	var white = Mtl.basic({color = Palette.PAL.white, toneMapped = false})
	var box = func(parent, mat, sx, sy, sz, x, y, z):
		var m = Msh.new(Geo.box(sx, sy, sz), mat)
		m.position = Vector3(x, y, z)
		m.cast_shadow = true
		parent.add(m)
		return m
	var rig = Doors.build_split_door(g, gun, 0.0, (h - 1.0) / 2.0, 0.0, w, h - 1.0, d)
	var leaf_w = w / 2.0
	for i in rig.get("leaves").size():
		var leaf = rig.get("leaves")[i]
		var sign_ = 1.0 if i else -1.0
		for x in [-leaf_w * 0.27, leaf_w * 0.27]:
			box.call(leaf, steel, 2.4, h - 3.0, d + 0.6, x, 0.0, 0.0)
		for yy in [-h * 0.2, h * 0.18]:
			box.call(leaf, steel, leaf_w - 2.0, 2.2, d + 0.4, 0.0, yy, 0.0)
		for face in [-1.0, 1.0]:
			var n = -1.0
			while n <= 1.0:
				box.call(leaf, hazard if fmod(n, 2.0) else white, maxf(3.0, leaf_w / 3.4), 2.4, 0.5, n * leaf_w / 3.2, 0.0, face * (d / 2.0 + 0.2))
				n += 1.0
		var inner_x = -sign_ * (leaf_w / 2.0 - 2.5)
		box.call(leaf, ink, 5.0, 8.0, 0.9, inner_x, 0.0, d / 2.0 + 0.3)
		box.call(leaf, teal, 3.0, 4.0, 0.8, inner_x, 0.0, d / 2.0 + 0.6)
	g.user_data.doorRig = rig
	return g


static func build_hack_terminal(face):
	var g = Grp.new()
	var w = S3.get("CELL") * 2.0 - 3.0
	var d = S3.get("CELL") - 4.0
	var gun = Mtl.lambert({color = Palette.PAL.gunmetal})
	var steel = Mtl.lambert({color = Palette.PAL.steel})
	var ink = Mtl.lambert({color = Palette.PAL.ink})
	var sig = Mtl.basic({color = HACK_LOCKED, toneMapped = false})
	var box = func(mat, sx, sy, sz, x, y, z, rx = null):
		var m = Msh.new(Geo.box(sx, sy, sz), mat)
		m.position = Vector3(x, y, z)
		if rx:
			m.rotation.x = rx
		m.cast_shadow = true
		m.receive_shadow = true
		g.add(m)
		return m
	var f = 1.0 if face >= 0.0 else -1.0
	box.call(gun, w, 9.0, d, 0.0, 4.5, 0.0)
	box.call(steel, w + 1.5, 1.2, d + 1.5, 0.0, 9.4, 0.0, 0.0)
	box.call(ink, w - 4.0, 0.8, d - 5.0, 0.0, 10.1, f * 1.5, 0.0)
	box.call(gun, 3.0, 11.0, 3.0, 0.0, 15.0, -f * (d / 2.0 - 1.5))
	var screen = box.call(ink, w - 6.0, 10.0, 1.2, 0.0, 17.0, -f * (d / 2.0 - 3.0), f * 0.32)
	var glow = box.call(sig, w - 9.0, 7.4, 0.6, 0.0, 17.2, -f * (d / 2.0 - 3.9), f * 0.32)
	var strip = box.call(sig, w - 4.0, 1.1, 0.6, 0.0, 10.9, f * (d / 2.0 + 0.1))
	null
	return {group = g, screens = [glow, strip]}


static func build_world():
	Tex.ground_mode("s3", "indoor")
	Occlusion.clear_stage_occluders(S3_OCC)
	build_s3_grid()
	var size_x = S3.get("G") * S3.get("CELL")
	var size_z = S3.get("ROWS") * S3.get("CELL")
	var cx = S3.get("x0") + size_x / 2.0
	var cz = S3.get("z0") + size_z / 2.0
	s3_world_root = Grp.new()
	s3_world_root.name = "campaign-stage3-factory"
	Rig.scene.add(s3_world_root)
	var floor_ = Msh.new(Geo.plane(size_x, size_z), Interior.build_interior_floor_mat(S3.get("G"), S3.get("ROWS")))
	floor_.rotation.x = -PI / 2.0
	floor_.position = Vector3(cx, 0.01, cz)
	floor_.receive_shadow = true
	s3_world_root.add(floor_)
	Cityscape.build_campaign_cityscape(cx, cz, size_x / 2.0, size_z / 2.0, {parent = s3_world_root})
	var _fn1 = func(g = null, w = null, h = null):
		g.fillStyle = "#26231e"
		g.fillRect.call(0.0, 0.0, w, h)
		Tex.speckle(g, w, h, ["#201d18", "#2d2923", "#1a1813"], 120.0, 1.0, 4.0)
	var ceil_tex = Tex.make_texture(128.0, 128.0, _fn1, S3.get("G"), S3.get("ROWS"))
	var ceil_ = Msh.new(Geo.plane(size_x, size_z), Mtl.lambert({map = ceil_tex}))
	ceil_.rotation.x = PI / 2.0
	ceil_.position = Vector3(cx, S3.get("H"), cz)
	ceil_.visible = false
	s3_world_root.add(ceil_)
	var wall_cells = []
	for r in Kit.count(S3.get("ROWS")):
		for c in Kit.count(S3.get("G")):
			if s3grid[r][c] != 1.0:
				continue
			var near_floor = false
			var dr = -1.0
			while dr <= 1.0 and not near_floor:
				var dc = -1.0
				while dc <= 1.0 and not near_floor:
					if not s3_wall(c + dc, r + dr):
						near_floor = true
					dc += 1.0
				dr += 1.0
			if near_floor:
				wall_cells.append([c, r])
	if true:
		var _c = Color.WHITE
		var _fn2 = func(_p1):
			var c = _p1[0]
			var r = _p1[1]
			return Kit.merge([{c = c, r = r}, s3_cell(c, r)])
		var _fn3 = func(_a0 = null, _a1 = null):
			_c = Kit.offset_hsl(Kit.hex(0xffffff), 0.0, 0.0, Mth.rand(-0.06, 0.04))
			return _c
		s3_walls = WallFade.build_fadeable_walls({
			key = S3_OCC, parent = s3_world_root, cells = wall_cells.map(_fn2), cell = S3.get("CELL"),
			wallH = S3.get("H"), bodyMat = Interior.build_interior_wall_mat(), colorAt = _fn3,
		})
	s3doors = Doors.build_stage_doors(S3_DOORS, s3_cell, S3.get("CELL"), S3.get("H"), s3_world_root)
	var static_props = []
	var put_model = func(mesh, x, z, sx, sy, sz, standable = true):
		blockers.append({
			x = x, z = z, hx = sx / 2.0, hz = sz / 2.0, axx = 1.0, axz = 0.0, azx = 0.0, azz = 1.0,
			rad = Kit.hypot(sx / 2.0, sz / 2.0), top = sy, standable = standable,
		})
		mesh.position = Vector3(x, 0.0, z)
		static_props.append(mesh)
	var desk_model = func(c = null, r = null, sx = null, sy = null, sz = null, dx = 0.0, dz = 0.0):
		if dx == null:
			dx = 0.0
		if dz == null:
			dz = 0.0
		var p = s3_cell(c, r)
		var x = p.x + dx
		var z = p.z + dz
		put_model.call(FuturisticDesk.build_futuristic_desk_mesh(sx, sy, sz), x, z, sx, sy, sz, true)
		var chair = FuturisticChair.build_futuristic_chair_mesh(minf(5.0, sz * 0.35))
		chair.position = Vector3(x, 0.0, z + sz * 0.5 + 2.0)
		chair.rotation.y = PI
		static_props.append(chair)
	var meeting_model = func(c = null, r = null, sx = null, sy = null, sz = null):
		var p = s3_cell(c, r)
		put_model.call(FuturisticMeetingTable.build_futuristic_meeting_table_mesh(sx, sy, sz), p.x, p.z, sx, sy, sz, true)
	var cupboard_model = func(c = null, r = null, sx = null, sy = null, sz = null, dx = 0.0, dz = 0.0):
		if dx == null:
			dx = 0.0
		if dz == null:
			dz = 0.0
		var p = s3_cell(c, r)
		var x = p.x + dx
		var z = p.z + dz
		blockers.append({
			x = x, z = z, hx = sx / 2.0, hz = sz / 2.0, axx = 1.0, axz = 0.0, azx = 0.0, azz = 1.0,
			rad = Kit.hypot(sx / 2.0, sz / 2.0), top = sy, standable = true,
		})
		var along = sx >= sz
		var long_len = sx if along else sz
		var short_len = sz if along else sx
		var n = maxf(1.0, minf(4.0, floorf(float(long_len) / short_len + 0.5)))
		var unit = long_len / n
		for i in Kit.count(n):
			var off = -long_len / 2.0 + unit * (i + 0.5)
			var cab = FuturisticCupboard.build_futuristic_cupboard_mesh(unit if along else short_len, sy, short_len if along else unit)
			cab.position = Vector3(x + off if along else x, 0.0, z if along else z + off)
			static_props.append(cab)
	var prop_model = func(build, c, r, sx, sy, sz, dx = 0.0, dz = 0.0):
		var p = s3_cell(c, r)
		put_model.call(build.call(sx, sy, sz), p.x + dx, p.z + dz, sx, sy, sz, true)
	meeting_model.call(13.0, 5.0, 30.0, 7.0, 16.0)
	cupboard_model.call(16.0, 2.0, 8.0, 15.0, 18.0)
	desk_model.call(23.0, 3.0, 24.0, 7.0, 12.0)
	prop_model.call(FuturisticCrate.build_futuristic_crate_mesh, 26.0, 6.0, 14.0, 8.0, 12.0)
	desk_model.call(34.0, 3.0, 24.0, 7.0, 12.0)
	cupboard_model.call(37.0, 6.0, 8.0, 15.0, 18.0)
	desk_model.call(4.0, 7.0, 12.0, 7.0, 8.0)
	cupboard_model.call(2.0, 24.0, 8.0, 15.0, 22.0)
	cupboard_model.call(9.0, 22.0, 8.0, 15.0, 10.0)
	prop_model.call(FuturisticStall.build_futuristic_stall_mesh, 35.0, 23.0, 2.0, 15.0, 10.0)
	prop_model.call(FuturisticStall.build_futuristic_stall_mesh, 35.0, 27.0, 2.0, 15.0, 10.0)
	prop_model.call(FuturisticSink.build_futuristic_sink_mesh, 37.0, 25.0, 10.0, 8.0, 4.0)
	prop_model.call(FuturisticCrate.build_futuristic_crate_mesh, 15.0, 24.0, 14.0, 9.0, 14.0)
	prop_model.call(FuturisticCrate.build_futuristic_crate_mesh, 28.0, 26.0, 14.0, 9.0, 14.0)
	var furn = {
		desk = desk_model, meeting = meeting_model, cupboard = cupboard_model,
		box = func(c = null, r = null, sx = null, sy = null, sz = null): return prop_model.call(FuturisticCrate.build_futuristic_crate_mesh, c, r, sx, sy, sz),
		bench = func(c = null, r = null, sx = null, sy = null, sz = null): return prop_model.call(FuturisticBench.build_futuristic_bench_mesh, c, r, sx, sy, sz),
		planter = func(c = null, r = null, sx = null, sy = null, sz = null): return prop_model.call(FuturisticPlanter.build_futuristic_planter_mesh, c, r, sx, sy, sz),
		stall = func(c = null, r = null, sx = null, sy = null, sz = null): return prop_model.call(FuturisticStall.build_futuristic_stall_mesh, c, r, sx, sy, sz),
		sink = func(c = null, r = null, sx = null, sy = null, sz = null): return prop_model.call(FuturisticSink.build_futuristic_sink_mesh, c, r, sx, sy, sz),
		sofa = func(c = null, r = null, sx = null, sy = null, sz = null): return prop_model.call(FuturisticSofa.build_futuristic_sofa_mesh, c, r, sx, sy, sz),
		console = func(c = null, r = null, sx = null, sy = null, sz = null): return prop_model.call(FuturisticConsole.build_futuristic_console_mesh, c, r, sx, sy, sz),
		rubble = func(c = null, r = null, sx = null, sy = null, sz = null): return prop_model.call(FuturisticRubble.build_futuristic_rubble_mesh, c, r, sx, sy, sz),
	}
	for _e1 in S3_FURNITURE:
		var kind = _e1[0]
		var c = _e1[1]
		var r = _e1[2]
		var sx = _e1[3]
		var sy = Kit.at(_e1, 4)
		var sz = Kit.at(_e1, 5)
		furn[kind].call(c, r, sx, sy, sz)
	var up_f = Stairwell.stairwell_up_footprint(S3.get("x0") + S3.get("CELL"), S3.get("z0") + S3.get("CELL"))
	Stairwell.build_stairwell_up(S3.get("x0") + S3.get("CELL"), S3.get("z0") + S3.get("CELL"), S3.get("H"), {destroyed = true})
	blockers.append({
		x = up_f.x, z = up_f.z, hx = up_f.get("hx"), hz = up_f.get("hz"), axx = 1.0, axz = 0.0, azx = 0.0,
		azz = 1.0, rad = Kit.hypot(up_f.get("hx"), up_f.get("hz")), top = S3.get("H"), standable = false,
	})
	prop_model.call(FuturisticCrate.build_futuristic_crate_mesh, 5.0, 4.0, 10.0, 9.0, 10.0)
	var lift_wall_x3 = S3.get("x0") + 9.0 * S3.get("CELL")
	var lift_z3 = S3.get("z0") + 16.5 * S3.get("CELL")
	var lift = Lift.build_lift_bank({facing = "east", H = S3.get("H"), open = true, gap = 30.0})
	lift.position = Vector3(lift_wall_x3, 0.0, lift_z3)
	s3_world_root.add(lift)
	s3_machines = []
	for d in S3_MACHINES_DEF:
		var p = s3_cell(d.get("cc") + 0.5, d.get("cr") + 0.5)
		var mach = SpawnRig.build_spawn_machine_mesh()
		var base_yaw = d.get("face") * PI / 2.0
		mach.group.position = Vector3(p.x, 0.0, p.z)
		mach.group.rotation.y = base_yaw
		s3_world_root.add(mach.get("group"))
		Occlusion.register_occluder(S3_OCC, mach.get("group"), {x = p.x, z = p.z, radius = 16.0, top = 30.0})
		var bay = Stage3MachineDeploy.build_machine_bay(s3_world_root, p.x, p.z, 15.0)
		Rig.scene.add(bay.get("light"))
		Lighting.register_stage_light("campaign-3", bay.get("light"))
		var blocker = {
			x = p.x, z = p.z, hx = 14.0, hz = 14.0, axx = 1.0, axz = 0.0, azx = 0.0, azz = 1.0,
			rad = Kit.hypot(14.0, 14.0), top = 17.0, standable = false,
		}
		blockers.append(blocker)
		s3_machines.append({
			group = mach.get("group"), rig = mach, bay = bay, cx = p.x, cz = p.z, baseYaw = base_yaw,
			spawn = {c = d.get("sc"), r = d.get("sr")}, hp = 0.0, alive = true, hitT = 0.0,
			eyeMat = mach.get("eyeMat"), blocker = blocker, deployPhase = "idle", deployed = false,
		})
	var ex_w = (S3_PLUS.get("c1") - S3_PLUS.get("c0") + 1.0) * S3.get("CELL")
	var ex_p = s3_cell((S3_EXIT.get("c0") + S3_EXIT.get("c1")) / 2.0, S3_EXIT.get("r1"))
	var lintel = Msh.new(Geo.box(ex_w + 8.0, 5.0, 6.0), Mtl.lambert({color = Palette.PAL.gunmetal}))
	lintel.position = Vector3(ex_p.x, S3.get("H") - 2.5, ex_p.z)
	s3_world_root.add(lintel)
	var glass_mat = Mtl.phong({color = 0x1a2b28, shininess = 60.0, specular = 0x4a6a64, transparent = true, opacity = 0.55})
	var exit_rig = Doors.build_split_door(Rig.scene, glass_mat, ex_p.x, (S3.get("H") - 6.0) / 2.0, ex_p.z - 1.5, ex_w - 2.0, S3.get("H") - 6.0, 1.2)
	s3_exit_door = exit_rig.get("panel")
	s3_exit_door.user_data.doorRig = exit_rig
	s3_exit_sign = Msh.new(Geo.box(20.0, 5.0, 1.2), Mtl.basic({color = 0xff4a3c, toneMapped = false}))
	s3_exit_sign.position = Vector3(ex_p.x, S3.get("H") - 6.0, ex_p.z + 3.0)
	s3_world_root.add(s3_exit_sign)
	s3_exit_light = Lamp.new(0xff5040, 0.9, 240.0, 2.0)
	s3_exit_light.position = Vector3(ex_p.x, S3.get("H") - 8.0, ex_p.z + 6.0)
	Rig.scene.add(s3_exit_light)
	Lighting.register_stage_light("campaign-3", s3_exit_light)
	s3_lamps = []
	var add_lamp = func(c, r, color, inten, dist, c0, r0, c1, r1):
		var p = s3_cell(c, r)
		var l = Lamp.new(color, inten, dist, 2.0)
		l.position = Vector3(p.x, S3.get("H") - 3.0, p.z)
		Rig.scene.add(l)
		Lighting.register_stage_light("campaign-3", l)
		var lm = {
			L = l, base = inten, x0 = S3.get("x0") + c0 * S3.get("CELL"),
			x1 = S3.get("x0") + (c1 + 1.0) * S3.get("CELL"), z0 = S3.get("z0") + r0 * S3.get("CELL"),
			z1 = S3.get("z0") + (r1 + 1.0) * S3.get("CELL"),
		}
		s3_lamps.append(lm)
		return lm
	add_lamp.call(3.0, 4.0, 0xffd9a0, 0.9, 220.0, 1.0, 1.0, 6.0, 10.0)
	add_lamp.call(13.0, 4.0, 0xffe2b8, 0.9, 320.0, 8.0, 1.0, 18.0, 8.0)
	add_lamp.call(24.0, 4.0, 0xffd9a0, 0.85, 300.0, 19.0, 1.0, 29.0, 8.0)
	add_lamp.call(34.0, 4.0, 0xffe2b8, 0.9, 320.0, 30.0, 1.0, 38.0, 8.0)
	add_lamp.call(10.0, 17.0, 0xbfe4ff, 0.85, 320.0, 9.0, 11.0, 12.0, 20.0)
	add_lamp.call(21.0, 15.0, 0xffe2b8, 0.85, 460.0, 14.0, 11.0, 28.0, 20.0)
	add_lamp.call(20.0, 24.0, 0xffe2b8, 0.85, 460.0, 12.0, 21.0, 31.0, 28.0)
	add_lamp.call(5.0, 24.0, 0xffc890, 0.85, 320.0, 1.0, 21.0, 10.0, 28.0)
	add_lamp.call(35.0, 24.0, 0xbfe4ff, 0.85, 320.0, 33.0, 21.0, 38.0, 28.0)
	add_lamp.call(11.0, 34.0, 0xff9a5a, 0.95, 640.0, 1.0, 30.0, 19.0, 38.0)
	add_lamp.call(29.0, 34.0, 0xff9a5a, 0.95, 640.0, 20.0, 30.0, 38.0, 38.0)
	var _fn2 = func(def):
		var p = s3_cell(def.get("c") + 0.5, def.r)
		var t = build_hack_terminal(def.get("face"))
		t.group.position = Vector3(p.x, 0.0, p.z)
		s3_world_root.add(t.get("group"))
		var sp = s3_cell(def.get("sc"), def.get("sr"))
		var blocker = {
			x = p.x, z = p.z, hx = S3.get("CELL"), hz = S3.get("CELL") / 2.0, axx = 1.0, axz = 0.0, azx = 0.0,
			azz = 1.0, rad = Kit.hypot(S3.get("CELL"), S3.get("CELL") / 2.0), top = 11.0, standable = false,
		}
		blockers.append(blocker)
		return {
			def = def, group = t.get("group"), screens = t.get("screens"), cx = p.x, cz = p.z, sx = sp.x,
			sz = sp.z, blocker = blocker, state = "locked",
		}
	s3_terms = S3_TERMINALS.map(_fn2)
	var sg_p = s3_cell((S3_PLUS.get("c0") + S3_PLUS.get("c1")) / 2.0, S3_PLUS.r)
	s3_door_sign = Msh.new(Geo.box(16.0, 4.0, 1.2), Mtl.basic({color = HACK_LOCKED, toneMapped = false}))
	s3_door_sign.position = Vector3(sg_p.x, S3.get("H") - 6.0, sg_p.z - (S3.get("CELL") / 2.0 + 2.0))
	s3_world_root.add(s3_door_sign)
	s3_door_light = Lamp.new(HACK_LOCKED, 0.9, 220.0, 2.0)
	s3_door_light.position = Vector3(sg_p.x, S3.get("H") - 8.0, sg_p.z - (S3.get("CELL") / 2.0 + 5.0))
	Rig.scene.add(s3_door_light)
	Lighting.register_stage_light("campaign-3", s3_door_light)
	s3_static_batch = Batch.add_merged_static(s3_world_root, static_props)
	var half = S3.get("CELL") / 2.0
	var _fn3 = func(x = null, z = null):
		if not stage3_walk(x, z, 3.0):
			return false
		St._v3 = Vector3(x, 0.0, z)
		var _p1 := V3.of(St._v3)
		resolve(_p1, 3.0, 0.0)
		St._v3 = _p1.v()
		return absf(St._v3.x - x) + absf(St._v3.z - z) < 0.01
	s3_nav = Nav.make_nav_grid(S3.get("x0"), S3.get("z0"), half, S3.get("G") * 2.0, S3.get("ROWS") * 2.0, _fn3)
	var dp = s3_cell((S3_PLUS.get("c0") + S3_PLUS.get("c1")) / 2.0, S3_PLUS.r)
	s3_door_cx = dp.x
	s3_door_cz = dp.z
	var dw = (S3_PLUS.get("c1") - S3_PLUS.get("c0") + 1.0) * S3.get("CELL")
	s3_door = build_blast_door(dw)
	s3_door.position = Vector3(dp.x, 0.0, dp.z)
	s3_world_root.add(s3_door)
	s3_door_blocker = {
		x = dp.x, z = dp.z, hx = dw / 2.0, hz = S3.get("CELL") / 2.0, axx = 1.0, axz = 0.0, azx = 0.0,
		azz = 1.0, rad = Kit.hypot(dw / 2.0, S3.get("CELL") / 2.0), top = S3.get("H"), standable = false,
	}
	blockers.append(s3_door_blocker)
	WorldReg.register_campaign_world_root({
		key = "campaign-3", root = s3_world_root, lightsKey = "campaign-3",
		bounds = {
			x0 = S3.get("x0") - size_x, x1 = S3.get("x0") + size_x * 2.0, z0 = S3.get("z0") - size_z,
			z1 = S3.get("z0") + size_z * 2.0,
		},
		warmupViews = [{x = cx, y = 0.0, z = cz}, s3_cell(S3_START.get("c"), S3_START.r)],
	})


static func rand_class3():
	var m = Kit.or_((Cfg.data.campaign.stage3.get("classMix") if Cfg.data.campaign.get("stage3") else null), {})
	var w_c = m.get("C") if m.get("C") != null else 0.7
	var w_b = m.get("B") if m.get("B") != null else 0.2
	var w_a = m.get("A") if m.get("A") != null else 0.1
	var total = w_c + w_b + w_a
	if not total > 0.0:
		return "C"
	var r = Kit.rnd() * total
	return "C" if r < w_c else "B" if r < w_c + w_b else "A"


static func s3_spawn_chaser(cell, cls):
	var p = s3_cell(cell.get("c"), cell.r)
	St._v3 = Vector3(p.x + Mth.rand(-5.0, 5.0), 0.0, p.z + Mth.rand(-5.0, 5.0))
	var _p1 := V3.of(St._v3)
	resolve(_p1, 4.0, 0.0)
	St._v3 = _p1.v()
	if not stage3_walk(St._v3.x, St._v3.z, 4.0):
		St._v3 = Vector3(p.x, 0.0, p.z)
	CampCommon.spawn_campaign_robot(St._v3.x, St._v3.z, 3.0, cls)
	var z = St.robots[St.robots.size() - 1]
	z.state = "chasing"
	z.groundY = 0.0
	var base = Kit.or_(z.get("scl"), 1.0)
	z.mesh.scale = Vector3.ONE * (base * RISE_MIN)
	s3_rising.append({z = z, t = 0.0, base = base})
	Fx.spawn_ground_puff(St._v3.x, St._v3.z, Palette.PAL.tech, 7.0, 0.6)
	Fx.spawn_blood_burst(St._v3.x, 7.0, St._v3.z, 0.0, 0.0, 5.0, 0.7, 6.283, Palette.PAL.tech)


static func s3_tick_spawns(dt):
	var s = Cfg.data.campaign.stage3
	if s3_queue.size():
		s3_queue_t -= dt
		while s3_queue_t < 0.0 and s3_queue.size():
			var e = s3_queue.pop_front()
			s3_spawn_chaser(e.get("cell"), e.get("cls"))
			s3_queue_t += s.get("spawnGapSec")
	for i in range(s3_rising.size() - 1, -1, -1):
		var r = s3_rising[i]
		if r.z.get("hp", NAN) <= 0.0 or Kit.index_of(St.robots, r.z) < 0.0:
			r.z.mesh.scale = Vector3.ONE * r.get("base")
			s3_rising.remove_at(i)
			continue
		r.t += dt
		var k = minf(1.0, float(r.get("t")) / s.get("spawnRiseSec"))
		var e = 1.0 - (1.0 - k) * (1.0 - k)
		r.z.mesh.scale = Vector3.ONE * (r.get("base") * (RISE_MIN + (1.0 - RISE_MIN) * e))
		if k >= 1.0:
			r.z.mesh.scale = Vector3.ONE * r.get("base")
			s3_rising.remove_at(i)


static func queue_spawn(cell, cls):
	s3_queue.append({cell = cell, cls = cls})


static func s3_apply_bullet_damage(b, bx, bz, apply):
	if b.get("explosive"):
		Robots.queue_boom(b.get("mesh").position.x, b.get("mesh").position.y, b.get("mesh").position.z, b.get("explodeR"), false, 0.0, b.get("damage"), b.get("boomSfx"))
		apply.call(b.get("damage") if b.get("damage") != null else Cfg.data.grenade.damage)
	else:
		var dmg = (b.get("damage") if b.get("damage") != null else Cfg.data.weapons.bulletDamage) * Kit.or_(St.player.get("dmgMul"), 1.0)
		St.stats.hits += 1.0
		apply.call(dmg)
		Fx.spawn_blood_burst(bx, 12.0 + Kit.rnd() * 6.0, bz, b.get("dir").x, b.get("dir").z, 2.0, 0.5, 1.4, 0xffb24a)


static func s3_door_blocks_seg(x0, z0, x1, z1):
	return not s3_door_open and seg_hits_rect(x0, z0, x1, z1, s3_door_cx, s3_door_cz, 30.0, 9.0)


static func s3_path_boxes():
	return [] if s3_door_open else [[s3_door_cx, s3_door_cz, 30.0, 9.0]]


static func spawn_door_wave():
	var n = CampCommon.scale_robot_count(Cfg.data.campaign.stage3.gateWaveCount, 3.0)
	for k in Kit.count(n):
		queue_spawn(S3_STAIRS_SPAWN, rand_class3())
		queue_spawn(S3_LIFT_SPAWN, rand_class3())


static func spawn_machine_wave():
	var n = CampCommon.scale_robot_count(Cfg.data.campaign.stage3.machineWaveCount, 3.0)
	for k in Kit.count(n):
		for m in s3_machines:
			if m.get("alive") and m.get("deployed"):
				queue_spawn(m.get("spawn"), rand_class3())


static func s3_machine_bullet_hits():
	var r2 = pow(Cfg.data.campaign.stage3.machineHitRadius, 2.0)
	for j in range(St.bullets.size() - 1, -1, -1):
		var b = St.bullets[j]
		var bx = b.get("mesh").position.x
		var bz = b.get("mesh").position.z
		var hit = [null]
		for m in s3_machines:
			if not m.get("alive") or not m.get("deployed"):
				continue
			if Mth.seg_point_dist2(b.get("px"), 0.0, b.get("pz"), bx, 0.0, bz, m.get("cx"), 0.0, m.get("cz")) < r2:
				hit[0] = m
				break
		if hit[0]:
			var _fn1 = func(dmg = null):
				hit[0].hp -= dmg
				hit[0].hitT = 1.0
			s3_apply_bullet_damage(b, bx, bz, _fn1)
			Rig.scene.remove(b.get("mesh"))
			St.bullets.remove_at(j)


static func s3_paint_terminals():
	for t in s3_terms:
		t.state = "locked"
	for k in s3_hack_order.size():
		var t = s3_terms[s3_hack_order[k]]
		if not t:
			continue
		t.state = "done" if k < s3_hack_idx else "ready" if k == s3_hack_idx else "locked"
	for t in s3_terms:
		var hex = HACK_DONE if t.get("state") == "done" else HACK_READY if t.get("state") == "ready" else HACK_LOCKED
		for m in t.get("screens"):
			m.material.color = Kit.hex(hex)


static func s3_active_term():
	if s3_hack_idx >= s3_hack_order.size():
		return null
	return Kit.or_(Kit.at(s3_terms, s3_hack_order[s3_hack_idx]), null)


static func s3_finish_hack():
	s3_hacking = false
	s3_hack_armed = true
	s3_hack_idx += 1.0
	s3_paint_terminals()
	spawn_door_wave()
	var need = s3_hack_order.size()
	if s3_hack_idx == 1.0:
		queue_s3_dialogue("firstHack")
	if s3_hack_idx == need:
		queue_s3_dialogue("allHacked")
	var left = need - s3_hack_idx
	if left > 0.0:
		Dom.show_stage_msg("TERMINAL BREACHED (%s/%s) — hostiles inbound! Find the next terminal." % [Kit.s(s3_hack_idx), Kit.s(need)], 4200.0)
	Hud.update_ui()


static func s3_alarm_horde():
	var h = Cfg.data.campaign.hack
	s3_hack_cd = Kit.or_(h.get("alarmCooldownSec"), 0.0)
	s3_hack_armed = false
	CampCommon.spawn_alarm_horde(3.0, {
		count = Kit.or_(h.get("alarmHordeCount"), 0.0), walkable = stage3_walk, resolve = resolve,
		scratch = St._v3, cls = rand_class3, minUnits = h.get("alarmSpawnMinUnits"),
		maxUnits = h.get("alarmSpawnMaxUnits"), cellFn = s3_cell,
		fallbackSpots = [[S3_STAIRS_SPAWN.get("c"), S3_STAIRS_SPAWN.r], [S3_LIFT_SPAWN.get("c"), S3_LIFT_SPAWN.r]],
	})
	Dom.show_stage_msg("ALARM TRIGGERED — the terminal locked you out and a hunter squad is inbound! " + "Clear them out; it reboots in %ss." % [Kit.s(floorf(s3_hack_cd + 0.5))], 5000.0)


static func s3_open_door():
	s3_door_open = true
	Doors.play_door_sfx(true, s3_door_cx, s3_door_cz)
	var i = Kit.index_of(blockers, s3_door_blocker)
	if i != -1.0:
		blockers.remove_at(i)
	if s3_door_sign:
		s3_door_sign.material.color = Kit.hex(HACK_READY)
	if s3_door_light:
		s3_door_light.color = Kit.hex(HACK_READY)
	Fx.spawn_ground_puff(s3_door_cx, s3_door_cz, Palette.PAL.tech, 12.0, 2.0)
	Rig.add_cam_shake(4.0)


static func s3_deploy_falloff(cx, cz):
	var d = Kit.hypot(Rig.camera.position.x - cx, Rig.camera.position.z - cz)
	return 0.28 + 0.72 / (1.0 + maxf(0.0, d - 140.0) / 260.0)


static func s3_deploy_shake(m, amp):
	Rig.add_cam_shake(amp * s3_deploy_falloff(m.get("cx"), m.get("cz")))


static func s3_deploy_sfx(m, sfx, vol):
	Sfx.play_sfx(sfx, vol * s3_deploy_falloff(m.get("cx"), m.get("cz")))


static func s3_bay_puffs(m, color, scale_, n = 4.0):
	for i in Kit.count(n):
		var a = (i + 0.5) / n * PI * 2.0 + s3_deploy_t
		Fx.spawn_ground_puff(m.get("cx") + cos(a) * 15.0, m.get("cz") + sin(a) * 15.0, color, scale_, 0.8)


static func s3_begin_deploy():
	if s3_deploy_t >= 0.0:
		return
	s3_deploy_t = 0.0
	s3_deploy_fx_t = 0.0
	for m in s3_machines:
		m.deployPhase = "idle"
		m.deployed = false


static func s3_deploy_ready():
	if not s3_machines.size():
		return false
	return s3_machines.all(func(m): return Kit.or_(m.get("deployed"), not m.get("alive")))


static func s3_machine_solid(m, on):
	var i = Kit.index_of(blockers, m.get("blocker"))
	if on and i == -1.0:
		blockers.append(m.get("blocker"))
	elif not on and i != -1.0:
		blockers.remove_at(i)


static func s3_deploy_beat(m, phase, lead):
	if phase == "warn":
		s3_deploy_sfx(m, Sfx.sfx_alarm, 0.48)
		s3_deploy_shake(m, 2.4)
		s3_bay_puffs(m, Palette.PAL.amberDim, 5.0, 4.0)
		if lead:
			Dom.show_stage_msg("WARNING — FABRICATION BAYS UNSEALING UNDER THE FACTORY FLOOR", 4200.0)
	elif phase == "hatch":
		s3_deploy_sfx(m, Sfx.sfx_fabricator_deploy, 0.58)
		s3_deploy_shake(m, 5.5)
		s3_bay_puffs(m, Palette.PAL.concrete, 9.0, 6.0)
		Fx.spawn_blood_burst(m.get("cx"), 3.0, m.get("cz"), 0.0, 0.0, 8.0, 0.7, 6.283, Palette.PAL.amberDim)
	elif phase == "rise":
		s3_machine_solid(m, true)
		Sfx.play_sfx(Sfx.sfx_fabricator_deploy, 0.72 * s3_deploy_falloff(m.get("cx"), m.get("cz")), 0.84)
		s3_deploy_shake(m, 7.5)
		Fx.spawn_ground_puff(m.get("cx"), m.get("cz"), Palette.PAL.tech, 17.0, 1.0)
		Fx.spawn_blood_burst(m.get("cx"), 5.0, m.get("cz"), 0.0, 0.0, 12.0, 1.05, 6.283, Palette.PAL.tech)
		if lead:
			Dom.show_stage_msg("ASSEMBLY RIGS RISING — clear the bay platforms!", 4000.0)
	elif phase == "lock":
		Sfx.play_sfx(Sfx.sfx_door_close, 0.72 * s3_deploy_falloff(m.get("cx"), m.get("cz")), 0.72)
		s3_deploy_shake(m, 11.0)
		s3_bay_puffs(m, Palette.PAL.concrete, 12.0, 8.0)
		Fx.spawn_blood_burst(m.get("cx"), 4.0, m.get("cz"), 0.0, 0.0, 14.0, 1.2, 6.283, Palette.PAL.hazard)
	elif phase == "online":
		m.deployed = true
		s3_deploy_sfx(m, Sfx.sfx_robot_spawn, 0.9)
		s3_deploy_shake(m, 4.0)
		Fx.spawn_ground_puff(m.get("cx"), m.get("cz"), Palette.PAL.tech, 22.0, 1.2)
		Fx.spawn_blood_burst(m.get("cx"), 9.0, m.get("cz"), 0.0, 0.0, 16.0, 1.1, 6.283, Palette.PAL.tech)


static func s3_tick_deploy(dt):
	if s3_deploy_t < 0.0 or not s3_machines.size():
		return
	var cfg = Cfg.data.campaign.stage3
	var s = Stage3MachineDeploy.deploy_act_secs(cfg)
	var was_ready = s3_deploy_ready()
	s3_deploy_t += dt
	s3_deploy_fx_t += dt
	var any_rising = false
	for i in s3_machines.size():
		var m = s3_machines[i]
		if not m.get("alive"):
			continue
		var st = Stage3MachineDeploy.deploy_phase_at(cfg, s3_deploy_t - i * s.get("stagger"))
		if st.get("phase") != m.get("deployPhase"):
			m.deployPhase = st.get("phase")
			if st.get("phase") == "done":
				m.deployed = true
			else:
				s3_deploy_beat(m, st.get("phase"), i == 0.0)
		var y = Stage3MachineDeploy.pose_machine_bay(m.get("bay"), st.get("phase"), st.get("k"), s3_deploy_t)
		m.group.position.y = y
		m.group.rotation.y = m.get("baseYaw") + Stage3MachineDeploy.deploy_spin(st.get("phase"), st.get("k"))
		if st.get("phase") == "rise":
			any_rising = true
			s3_deploy_shake(m, 2.6)
	if any_rising and s3_deploy_fx_t >= 0.28:
		s3_deploy_fx_t = 0.0
		for m in s3_machines:
			if m.get("alive") and m.get("deployPhase") == "rise":
				s3_bay_puffs(m, Palette.PAL.concrete, 7.0, 3.0)
	if not was_ready and s3_deploy_ready():
		Dom.show_stage_msg("ROBOT FACTORIES ONLINE — destroy all %s machines!" % [Kit.s(s3_machines.size())], 4600.0)


static func s3_destroy_machine(m):
	m.alive = false
	m.deployed = true
	SpawnRig.wreck_spawn_machine(m.get("rig"))
	Stage3MachineDeploy.kill_machine_bay(m.get("bay"))
	s3_queue = s3_queue.filter(func(e): return e.get("cell") != m.get("spawn"))
	St.add_score(Cfg.data.robot.score.specialKill)
	SpawnRig.spawn_machine_wreck_fx(m.get("cx"), m.get("cz"))
	Hud.update_ui()


static func place_supplies():
	var put = func(w, c, r):
		var p = s3_cell(c, r)
		Drops.spawn_ammo_drop(p.x, p.z, w, 1000000000.0)
	var med = func(c, r):
		var p = s3_cell(c, r)
		Drops.spawn_medkit_drop(p.x, p.z, 1000000000.0)
	put.call("rifle", 3.0, 22.0)
	put.call("shotgun", 6.0, 23.0)
	put.call("pistol", 3.0, 26.0)
	put.call("launcher", 8.0, 27.0)
	put.call("rifle", 5.0, 25.0)
	put.call("shotgun", 7.0, 22.0)
	med.call(4.0, 28.0)
	med.call(9.0, 24.0)
	med.call(2.0, 27.0)
	put.call("rifle", 10.0, 31.0)
	put.call("shotgun", 30.0, 31.0)
	put.call("rifle", 14.0, 37.0)
	put.call("pistol", 26.0, 37.0)
	put.call("launcher", 8.0, 34.0)
	put.call("rifle", 32.0, 34.0)
	put.call("shotgun", 6.0, 31.0)
	put.call("launcher", 34.0, 31.0)
	med.call(12.0, 33.0)
	med.call(28.0, 33.0)
	med.call(16.0, 36.0)
	med.call(24.0, 36.0)


static func place_barrels():
	for _e1 in S3_BARRELS:
		var c = _e1[0]
		var r = _e1[1]
		var p = s3_cell(c, r)
		Barrels.spawn_barrel(p.x, p.z, 0.0)


static func place_crates():
	for _e1 in S3_CRATES:
		var c = _e1[0]
		var r = _e1[1]
		var p = s3_cell(c, r)
		Crates.spawn_crate(p.x, p.z, 0.0)


func id():
	return "campaign-3"


func lights_key():
	return "campaign-3"


func cam_offset():
	return {x = -70.7, y = 116.0, z = -70.7}


func enter(_a0 = null):
	SaveGame.save_campaign_stage(3.0)
	ensure_world()
	Occlusion.reset_stage_occluders(S3_OCC)
	for i in range(St.robots.size() - 1, -1, -1):
		if St.robots[i].get("stage") == 2.0 or St.robots[i].get("stage") == 3.0:
			Robots.dispose_robot(St.robots[i])
			Rig.scene.remove(St.robots[i].get("mesh"))
			St.robots.remove_at(i)
	place_supplies()
	Barrels.reset_barrels()
	place_barrels()
	Crates.reset_crates()
	place_crates()
	Lighting.apply_light_preset(Rig.scene, "indoor")
	Cityscape.enter_city_env()
	s3_phase = "door"
	s3_spawn_t = 0.0
	s3_queue = []
	s3_queue_t = 0.0
	s3_rising = []
	s3_door_open = false
	s3_door_k = 0.0
	if s3_door:
		s3_door.visible = true
		Doors.set_split_door_open(s3_door.user_data.get("doorRig"), 0.0)
	if s3_door_sign:
		s3_door_sign.material.color = Kit.hex(HACK_LOCKED)
	if s3_door_light:
		s3_door_light.color = Kit.hex(HACK_LOCKED)
	if Kit.index_of(blockers, s3_door_blocker) == -1.0:
		blockers.append(s3_door_blocker)
	s3_hacking = false
	s3_hack_armed = true
	s3_hack_cd = 0.0
	s3_hack_idx = 0.0
	St.set_cinematic_active(false)
	reset_s3_dialogue()
	s3_hack_order = Kit.map_i(s3_terms, func(_u, i): return i)
	for i in range(s3_hack_order.size() - 1, 0, -1):
		var j = Kit.i32(Kit.rnd() * (i + 1.0))
		var _d1 = [s3_hack_order[j], s3_hack_order[i]]
		s3_hack_order[i] = _d1[0]
		s3_hack_order[j] = _d1[1]
	s3_hack_order = Kit.slice(s3_hack_order, 0.0, s3_hack_required())
	s3_paint_terminals()
	s3_deploy_t = -1.0
	s3_deploy_fx_t = 0.0
	for m in s3_machines:
		m.hp = SpawnRig.spawn_machine_hp()
		m.alive = true
		m.hitT = 0.0
		m.deployPhase = "idle"
		m.deployed = false
		if m.get("group"):
			m.group.visible = true
			m.group.position.y = -Stage3MachineDeploy.MACHINE_SINK
			m.group.rotation.y = m.get("baseYaw") + Stage3MachineDeploy.deploy_spin("idle", 0.0)
		SpawnRig.reset_spawn_machine(m.get("rig"), false)
		Stage3MachineDeploy.reset_machine_bay(m.get("bay"))
		s3_machine_solid(m, false)
	s3_exit_open = false
	s3_exit_k = 0.0
	if s3_exit_door:
		Doors.set_split_door_open(s3_exit_door.user_data.get("doorRig"), 0.0)
	if s3_exit_sign:
		s3_exit_sign.material.color = Kit.hex(0xff4a3c)
		s3_exit_light.color = Kit.hex(0xff5040)
	s3_hint_t = 0.0
	var sp = s3_cell(S3_START.get("c"), S3_START.r)
	Rig.camera.position = Vector3(sp.x, Cfg.data.player.eyeHeight, sp.z)
	Rig.camera.quaternion = Quaternion(0.0, 1.0, 0.0, 0.0)
	St.player.vy = 0.0
	St.player.onGround = true
	Dom.show_stage_msg("Arrived by lift. The blast door is LOCKED — hack %s terminals to open it. Follow the GREEN screens." % [Kit.s(s3_hack_order.size())], 5600.0)
	queue_s3_dialogue("stageStart")
	Hud.update_ui()


func exit():
	Sfx.stop_ambient_loop("s3_fab")
	Dom.hide_stage_radio_dialogue()


func restart_scene():
	return SceneMan.stage_scene_for(1.0)


func cheat_skip_to_stage(n = null):
	return Transition.campaign_jump_to_stage(n)


func award_kill(_a0 = null):
	return CampCommon.campaign_award_kill(_a0)


func update_mode(dt = null, _a1 = null):
	Occlusion.update_stage_occluders(S3_OCC, dt)
	Doors.update_stage_doors(s3doors, dt)
	update_s3_dialogue(dt)
	var s3 = Cfg.data.campaign.stage3
	var pz = Rig.camera.position.z
	s3_tick_spawns(dt)
	s3_tick_deploy(dt)
	var fab_vol := 0.0
	for m in s3_machines:
		if m.get("alive") and m.get("deployed"):
			fab_vol = maxf(fab_vol, Sfx.proximity_vol(m.get("cx"), m.get("cz"), 260.0, 0.36))
	Sfx.set_ambient_loop("s3_fab", Sfx.sfx_fabricator_hum, fab_vol)
	if s3_phase == "door":
		if not s3_hacking:
			if s3_hack_cd > 0.0:
				s3_hack_cd = maxf(0.0, s3_hack_cd - dt)
			var act = s3_active_term()
			var hack_range = Kit.or_(s3.get("hackRange"), 13.0)
			var near = (Kit.hypot(Rig.camera.position.x - act.get("sx"), pz - act.get("sz")) < hack_range if act else null)
			var locked_near = Kit.find(s3_terms, func(t): return t.get("state") == "locked" and Kit.hypot(Rig.camera.position.x - t.get("sx"), pz - t.get("sz")) < hack_range)
			if not locked_near:
				s3_inactive_dialogue_armed = true
			elif s3_inactive_dialogue_armed:
				s3_inactive_dialogue_armed = false
				queue_s3_dialogue("inactiveTerminal", true)
			if not near:
				s3_hack_armed = true
			elif s3_hack_armed and s3_hack_cd <= 0.0:
				s3_hack_armed = false
				s3_hacking = true
				var _fn1 = func(why = null):
					s3_hacking = false
					if why == "abort":
						Dom.show_stage_msg("Breach aborted — step away from the terminal and try again.", 3600.0)
					else:
						s3_alarm_horde()
				HackMinigame.begin_hack_minigame({
					head = "TERMINAL %s / %s — %s" % [Kit.s(s3_hack_idx + 1.0), Kit.s(s3_hack_order.size()), act.get("def").get("room")],
					sub = "Reroute the door bus: rotate the chips until the ingress port " + "links to the data core. Every breach unlocks part of the blast door.",
					onSuccess = s3_finish_hack, onFail = _fn1,
				})
		if s3_hack_idx >= s3_hack_order.size() and not s3_door_open:
			s3_open_door()
			s3_begin_deploy()
			s3_phase = "toX"
			Dom.show_stage_msg("ALL TERMINALS BREACHED — blast door open. Something is coming up through the factory floor!", 4600.0)
	elif s3_phase == "toX":
		if pz > S3.get("z0") + 30.0 * S3.get("CELL"):
			s3_phase = "machines"
			s3_spawn_t = s3.get("machineFirstWaveSec")
			if s3_deploy_ready():
				Dom.show_stage_msg("ROBOT FACTORIES ONLINE — destroy all %s machines!" % [Kit.s(s3_machines.size())], 4600.0)
			queue_s3_dialogue("enterLobby")
	elif s3_phase == "machines":
		s3_machine_bullet_hits()
		for m in s3_machines:
			if m.get("alive") and m.get("hp", NAN) <= 0.0:
				s3_destroy_machine(m)
		if s3_deploy_ready() and s3_machines_alive() > 0.0 and not s3_queue.size() and CampCommon.count_stage_robots(3.0) < s3.get("reinforceThreshold", NAN):
			s3_spawn_t -= dt
			if s3_spawn_t <= 0.0:
				spawn_machine_wave()
				s3_spawn_t = s3.get("respawnSec")
		if s3_machines_alive() == 0.0 and not s3_queue.size() and CampCommon.count_stage_robots(3.0) == 0.0:
			s3_phase = "done"
			s3_exit_open = true
			Doors.play_door_sfx(true, s3_exit_door.position.x, s3_exit_door.position.z)
			if s3_exit_sign:
				s3_exit_sign.material.color = Kit.hex(0x2eff6a)
				s3_exit_light.color = Kit.hex(0x39ff7a)
			Dom.show_stage_msg("ALL FACTORIES DESTROYED — the EXIT is open. Get out!", 4800.0)
	if s3_door_open and s3_door_k < 1.0:
		s3_door_k = minf(1.0, s3_door_k + dt / 1.3)
		var e = s3_door_k * s3_door_k * (3.0 - 2.0 * s3_door_k)
		if s3_door:
			Doors.set_split_door_open(s3_door.user_data.get("doorRig"), e)
	if s3_exit_open and s3_exit_k < 1.0:
		s3_exit_k = minf(1.0, s3_exit_k + dt / 0.7)
		var e = s3_exit_k * s3_exit_k * (3.0 - 2.0 * s3_exit_k)
		if s3_exit_door:
			Doors.set_split_door_open(s3_exit_door.user_data.get("doorRig"), e)
	for m in s3_machines:
		if m.get("alive"):
			if m.get("hitT", NAN) > 0.0:
				m.hitT = maxf(0.0, m.get("hitT") - dt * 6.0)
			var live = Kit.or_(m.get("deployPhase") == "rise" or m.get("deployPhase") == "lock" or m.get("deployPhase") == "online", m.get("deployed"))
			SpawnRig.update_spawn_machine(m.get("rig"), dt, live, m.get("hitT"))


func player_collide(pos = null, old_x = null, old_z = null, feet_y = null):
	Coll.slide_walk(stage3_walk, pos, old_x, old_z, St.player.get("radius"))
	resolve(pos, CampCommon.prop_clearance(), feet_y)
	Barrels.resolve_barrel_block(pos, St.player.get("radius"))
	Crates.resolve_crate_block(pos, St.player.get("radius"))
	Coll.slide_walk(stage3_walk, pos, old_x, old_z, St.player.get("radius"))
	if pos.x >= S3.get("x0") + S3_EXIT.get("c0") * S3.get("CELL") and pos.x <= S3.get("x0") + (S3_EXIT.get("c1") + 1.0) * S3.get("CELL") and pos.z >= S3.get("z0") + S3_EXIT.get("r0") * S3.get("CELL") and pos.z <= S3.get("z0") + (S3_EXIT.get("r1") + 1.0) * S3.get("CELL"):
		if s3_phase == "done":
			Transition.begin_stage_transition(SceneMan.stage_scene_for(4.0))
		elif Kit.now() - s3_hint_t > 2500.0:
			s3_hint_t = Kit.now()
			Dom.show_stage_msg("THE EXIT IS SEALED — destroy the robot factories first!", 2200.0)


func ground_height(x = null, z = null, feet_y = null):
	return Coll.blockers_ground_height(x, z, feet_y, blockers)


func bullet_blocked(b = null):
	return b.get("mesh").position.y < S3.get("H", NAN) and s3_seg_hits_wall(b.get("px"), b.get("pz"), b.get("mesh").position.x, b.get("mesh").position.z) or s3_door_blocks_seg(b.get("px"), b.get("pz"), b.get("mesh").position.x, b.get("mesh").position.z) or Doors.door_clamp_shot(s3doors, b)


func blast_blocked(x0 = null, z0 = null, x1 = null, z1 = null, y = null):
	return Doors.door_blocks_shot(s3doors, x0, z0, x1, z1, y) or s3_door_blocks_seg(x0, z0, x1, z1)


func grenade_collide(g = null, old_gx = null, old_gz = null):
	if not stage3_walk(g.get("mesh").position.x, g.get("mesh").position.z, Grenades.NADE_R):
		g.mesh.position.x = old_gx
		g.mesh.position.z = old_gz
		g.vx = -g.get("vx") * 0.45
		g.vz = -g.get("vz") * 0.45
	var _p1 := V3.of(g.mesh.position)
	resolve(_p1, Grenades.NADE_R, g.get("mesh").position.y - Grenades.NADE_R)
	g.mesh.position = _p1.v()
	if g.get("mesh").position.y > S3.get("H") - Grenades.NADE_R:
		g.mesh.position.y = S3.get("H") - Grenades.NADE_R
		if g.get("vy", NAN) > 0.0:
			g.vy = -g.get("vy") * 0.3


var _ai_cfg: Dictionary = {}
var _ai_doors = null
var _ai_boxes = null
var _clamp_cfg: Dictionary = {}


static func _s3_los_door(x1 = null, z1 = null, x2 = null, z2 = null):
	return s3_los(x1, z1, x2, z2) and not s3_door_blocks_seg(x1, z1, x2, z2) and not Doors.door_blocks_shot(s3doors, x1, z1, x2, z2, 8.0)


static func _s3_door_block(pos = null, r = null):
	return Doors.resolve_doors(s3doors, pos, r)


func robot_ai(z = null, dt = null, step_ = null):
	if _ai_cfg.is_empty() or _ai_cfg.get("nav") != s3_nav or _ai_doors != s3doors or _ai_boxes != s3_path_boxes:
		_ai_doors = s3doors
		_ai_boxes = s3_path_boxes
		_ai_cfg = {
			walkable = stage3_walk, resolve = resolve, nav = s3_nav,
			los = _s3_los_door, pathWalkable = Nav.door_extra("s3", s3doors, s3_path_boxes), doorBlock = _s3_door_block,
		}
	return CampCommon.campaign_robot_ai(z, dt, step_, _ai_cfg)


func clamp_robot(z = null, old_x = null, old_z = null):
	if _clamp_cfg.is_empty():
		_clamp_cfg = {walkable = stage3_walk, resolve = resolve, doorBlock = _s3_door_block}
	CampCommon.campaign_clamp_robot(z, old_x, old_z, _clamp_cfg)


func clamp_drop_pos(x = null, z = null):
	return [x, z]


func hud_status():
	match s3_phase:
		"door":
			if s3_hacking:
				return "Breach the terminal"
			if s3_hack_cd > 0.0:
				return "Survive the alarm while the terminal reboots"
			return "Find and hack the active terminal"
		"toX":
			return "Push into the factory hall" if s3_deploy_ready() else "Wait for the fabrication bays to unseal"
		"machines":
			return "Destroy the robot factories" if s3_deploy_ready() else "Hold while the factories rise"
		_:
			return "Find the open exit and escape"


func radar_landmarks(plot = null):
	var tx = null
	var tz = null
	var col = null
	if s3_phase == "done":
		var e = s3_cell((S3_EXIT.get("c0") + S3_EXIT.get("c1")) / 2.0, S3_EXIT.get("r1"))
		tx = e.x
		tz = e.z
		col = "#2eff6a"
	elif s3_phase == "machines":
		var best = null
		var bd = 1000000000.0
		for m in s3_machines:
			if m.get("alive"):
				var d = Kit.hypot(m.get("cx") - Rig.camera.position.x, m.get("cz") - Rig.camera.position.z)
				if d < bd:
					bd = d
					best = m
		if best:
			tx = best.get("cx")
			tz = best.get("cz")
			col = "#ff5040"
	else:
		var act = s3_active_term()
		if act:
			tx = act.get("cx")
			tz = act.get("cz")
			col = "#2eff6a"
		else:
			tx = s3_door_cx
			tz = s3_door_cz
			col = "#2eff6a"
	if tx != null:
		plot.call(tx - Rig.camera.position.x, tz - Rig.camera.position.z, col, 5.0, true)
