class_name GameStage2
extends "res://src/game/engine/scene_hooks.gd"

# port dari src/scenes/campaign/stages/stage2/index.js

const Barrels = preload("res://src/game/rules/entities/barrels.gd")
const Barricade = preload("res://src/game/rules/scenes/campaign/utility/barricade.gd")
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
const Geo = preload("res://src/game/engine/geo.gd")
const Grenades = preload("res://src/game/rules/entities/grenades.gd")
const Grp = preload("res://src/game/engine/grp.gd")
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
const Plr = preload("res://src/game/rules/entities/plr.gd")
const RepairMinigame = preload("res://src/game/rules/scenes/campaign/utility/repair_minigame.gd")
const Rig = preload("res://src/game/engine/rig.gd")
const Robots = preload("res://src/game/rules/entities/robots.gd")
const SaveGame = preload("res://src/game/engine/save_game.gd")
const SceneMan = preload("res://src/game/rules/core/scene_man.gd")
const Sfx = preload("res://src/game/engine/sfx.gd")
const St = preload("res://src/game/rules/core/st.gd")
const Stairwell = preload("res://src/game/rules/scenes/campaign/utility/stairwell.gd")
const Tex = preload("res://src/game/engine/tex.gd")
const Transition = preload("res://src/game/rules/scenes/campaign/utility/transition.gd")
const V3 = preload("res://src/game/engine/v3.gd")
const WallFade = preload("res://src/game/engine/wall_fade.gd")
const WorldReg = preload("res://src/game/engine/world_reg.gd")

const S2_SHELF_R0 := 33.0
const S2_SHELF_R1 := 44.0
const S2_OCC := "campaign-2"

static var S2 = null
static var s2grid = null
static var S2_START = null
static var S2_LIFT = null
static var S2_GEN = null
static var S2_DIALOGUE = null
static var S2_SHELF_COLS = null
static var S2_MAP = null
static var S2_DOORS = null
static var S2_BREACHES = null
static var S2_BARRICADES = null
static var s2_barricade_mix = null
static var S2_FURNITURE = null
static var s2_static_batch = null
static var s2doors = null
static var s2_lamps = null
static var s2_hint_t = null
static var s2_lift_t = null
static var s2_phase = null
static var s2_gen_pos = null
static var s2_lift_pos = null
static var s2_marker = null
static var s2_marker_mat = null
static var s2_components = null
static var s2_comp_got = null
static var s2_installed = null
static var s2_gen_armed = null
static var s2_dialogue_current = null
static var s2_dialogue_queue = null
static var s2_dialogue_seen = null
static var s2_dialogue_t = null
static var s2_dialogue_chars = null
static var s2_walls = null
static var s2_world_root = null
static var blockers = null
static var s2_blocker_idx = null
static var s2_nav = null
static var s2_built = null
static var S2_ROBOTS = null
static var S2_GUARDS = null
static var S2_WAVE2 = null
static var S2_BARRELS = null
static var S2_CRATES = null
static var stage2_scene = null


static func _boot():
	S2 = {
		G = 50.0, ROWS = 50.0, CELL = 2.0 * Cfg.CAMP_M, H = 22.0, x0 = 0.0 - 25.0 * 2.0 * Cfg.CAMP_M,
		z0 = -25.0 * 2.0 * Cfg.CAMP_M,
	}
	s2grid = null
	S2_START = {c = 5.0, r = 2.0}
	S2_LIFT = {c0 = 9.0, r0 = 15.0, c1 = 11.0, r1 = 19.0}
	S2_GEN = {c = 44.0, r = 3.0}
	S2_DIALOGUE = Dlg.dialogue_map("campaign.stage2.lines")
	S2_SHELF_COLS = [1.0, 5.0, 9.0, 13.0, 17.0, 21.0, 25.0, 29.0, 33.0, 37.0, 41.0, 45.0]
	S2_MAP = [
		"##################################################",
		"#.......#........#.....................#.........#",
		"#.......#........#.....................#.........#",
		"#.......#........#.........#...........#.........#",
		"#.......#..................#...........#.........#",
		"#.......#..................#...........#.........#",
		"#.......#........#####################.####..#####",
		"#.............................#........#.........#",
		"#.............................#........#.........#",
		"######..#.....................#........#.........#",
		"#.......#.....................#........#.........#",
		"#......................................#.........#",
		"#......................................#.........#",
		"#.......#.....................#........#.........#",
		"#.......#.....................#........#.........#",
		"#.......#....#................#........#.........#",
		"#.......#....#................#........#.........#",
		"#.......#....#................#........#.........#",
		"#.......#....###########################.........#",
		"#.......#....#.........................#.........#",
		"#..###########.........................#.........#",
		"#............#.............#...........#.........#",
		"#............#.............#...........#.........#",
		"#..........................#...........#.........#",
		"#..........................#...........#.........#",
		"#............#.............#...........#.........#",
		"#............#.............#...........#.........#",
		"#............#.............#.....................#",
		"#............#.............#.....................#",
		"############################################..####",
		"#................................................#",
		"#................................................#",
		"#................................................#",
		"#................................................#",
		"#................................................#",
		"#................................................#",
		"#................................................#",
		"#................................................#",
		"#................................................#",
		"#................................................#",
		"#................................................#",
		"#................................................#",
		"#................................................#",
		"#................................................#",
		"#................................................#",
		"#................................................#",
		"#................................................#",
		"#................................................#",
		"#................................................#",
		"##################################################",
	]
	S2_DOORS = [
		{c0 = 43.0, r0 = 6.0, c1 = 44.0, r1 = 6.0, dir = "ns"},
		{c0 = 17.0, r0 = 4.0, c1 = 17.0, r1 = 5.0, dir = "ew"},
		{c0 = 6.0, r0 = 9.0, c1 = 7.0, r1 = 9.0, dir = "ns", broken = true},
		{c0 = 8.0, r0 = 11.0, c1 = 8.0, r1 = 12.0, dir = "ew"},
		{c0 = 30.0, r0 = 11.0, c1 = 30.0, r1 = 12.0, dir = "ew"},
		{c0 = 27.0, r0 = 19.0, c1 = 27.0, r1 = 20.0, dir = "ew"},
		{c0 = 1.0, r0 = 20.0, c1 = 2.0, r1 = 20.0, dir = "ns"},
		{c0 = 13.0, r0 = 23.0, c1 = 13.0, r1 = 24.0, dir = "ew"},
		{c0 = 39.0, r0 = 27.0, c1 = 39.0, r1 = 28.0, dir = "ew"},
		{c0 = 44.0, r0 = 29.0, c1 = 45.0, r1 = 29.0, dir = "ns"},
	]
	S2_BREACHES = [[38.0, 6.0, "ns"]]
	S2_BARRICADES = []
	for c in range(9, 30):
		S2_BARRICADES.append([c, 9.0])
	for r in range(13, 29):
		S2_BARRICADES.append([42.0, r])
		S2_BARRICADES.append([43.0, r])
	s2_barricade_mix = []
	S2_FURNITURE = [
		["cupboard", 1.0, 6.0, 6.0, 15.0, 16.0], ["planter", 6.0, 4.0, 8.0, 11.0, 8.0],
		["cupboard", 1.0, 13.0, 6.0, 15.0, 30.0], ["bench", 6.0, 12.0, 14.0, 6.0, 6.0],
		["cupboard", 29.0, 7.0, 6.0, 15.0, 18.0], ["desk", 14.0, 12.0, 22.0, 7.0, 12.0],
		["box", 20.0, 16.0, 14.0, 9.0, 14.0], ["planter", 11.0, 8.0, 8.0, 11.0, 8.0],
		["bench", 23.0, 19.0, 18.0, 6.0, 7.0], ["cupboard", 18.0, 1.0, 6.0, 15.0, 20.0],
		["planter", 26.0, 5.0, 8.0, 11.0, 8.0], ["cupboard", 38.0, 3.0, 6.0, 15.0, 26.0],
		["box", 31.0, 4.0, 12.0, 9.0, 12.0], ["stall", 36.0, 9.0, 2.0, 15.0, 10.0],
		["sink", 31.0, 14.0, 10.0, 8.0, 4.0], ["cupboard", 48.0, 10.0, 6.0, 15.0, 40.0],
		["box", 46.0, 17.0, 14.0, 9.0, 14.0], ["desk", 46.0, 25.0, 20.0, 7.0, 12.0],
		["planter", 47.0, 17.0, 8.0, 11.0, 8.0], ["cupboard", 1.0, 25.0, 6.0, 15.0, 20.0],
		["desk", 9.0, 22.0, 20.0, 7.0, 12.0], ["box", 4.0, 27.0, 12.0, 9.0, 12.0],
		["cupboard", 14.0, 26.0, 6.0, 15.0, 20.0], ["meeting", 20.0, 27.0, 34.0, 7.0, 18.0],
		["box", 25.0, 22.0, 12.0, 9.0, 12.0], ["cupboard", 28.0, 22.0, 6.0, 15.0, 24.0],
		["box", 37.0, 24.0, 12.0, 9.0, 12.0], ["bench", 31.0, 27.0, 18.0, 6.0, 7.0],
		["cupboard", 7.0, 31.0, 20.0, 15.0, 6.0], ["box", 3.0, 46.0, 14.0, 9.0, 14.0],
		["box", 19.0, 46.0, 14.0, 9.0, 14.0], ["cupboard", 35.0, 31.0, 20.0, 15.0, 6.0],
		["box", 27.0, 46.0, 14.0, 9.0, 14.0], ["box", 43.0, 46.0, 14.0, 9.0, 14.0],
		["rubble", 1.0, 8.0, 12.0, 9.0, 12.0], ["cupboard", 1.0, 4.0, 6.0, 15.0, 20.0],
		["cupboard", 2.0, 10.0, 20.0, 15.0, 6.0], ["box", 1.0, 17.0, 14.0, 9.0, 14.0],
		["planter", 7.0, 17.0, 8.0, 11.0, 8.0], ["desk", 30.0, 19.0, 22.0, 7.0, 12.0],
		["cupboard", 28.0, 7.0, 20.0, 15.0, 6.0], ["box", 12.0, 13.0, 14.0, 9.0, 14.0],
		["planter", 29.0, 15.0, 8.0, 11.0, 8.0], ["sofa", 25.0, 7.0, 18.0, 6.0, 14.0],
		["desk", 22.0, 7.0, 22.0, 7.0, 12.0], ["bench", 15.0, 19.0, 18.0, 6.0, 7.0],
		["box", 27.0, 10.0, 14.0, 9.0, 14.0], ["cupboard", 26.0, 4.0, 6.0, 15.0, 20.0],
		["planter", 19.0, 1.0, 8.0, 11.0, 8.0], ["cupboard", 28.0, 1.0, 20.0, 15.0, 6.0],
		["box", 28.0, 4.0, 14.0, 9.0, 14.0], ["bench", 37.0, 1.0, 18.0, 6.0, 7.0],
		["stall", 31.0, 7.0, 10.0, 15.0, 2.0], ["sink", 37.0, 10.0, 10.0, 8.0, 4.0],
		["stall", 31.0, 17.0, 10.0, 15.0, 2.0], ["desk", 41.0, 3.0, 22.0, 7.0, 12.0],
		["cupboard", 47.0, 3.0, 20.0, 15.0, 6.0], ["box", 47.0, 26.0, 14.0, 9.0, 14.0],
		["console", 47.0, 12.0, 12.0, 7.0, 8.0], ["planter", 42.0, 5.0, 8.0, 11.0, 8.0],
		["bench", 46.0, 5.0, 18.0, 6.0, 7.0], ["box", 47.0, 19.0, 14.0, 9.0, 14.0],
		["desk", 10.0, 21.0, 22.0, 7.0, 12.0], ["cupboard", 3.0, 28.0, 20.0, 15.0, 6.0],
		["box", 5.0, 21.0, 14.0, 9.0, 14.0], ["planter", 8.0, 28.0, 8.0, 11.0, 8.0],
		["desk", 25.0, 27.0, 22.0, 7.0, 12.0], ["cupboard", 16.0, 21.0, 20.0, 15.0, 6.0],
		["box", 25.0, 24.0, 14.0, 9.0, 14.0], ["bench", 16.0, 24.0, 18.0, 6.0, 7.0],
		["desk", 37.0, 21.0, 22.0, 7.0, 12.0], ["cupboard", 30.0, 21.0, 20.0, 15.0, 6.0],
		["box", 36.0, 27.0, 14.0, 9.0, 14.0], ["planter", 34.0, 21.0, 8.0, 11.0, 8.0],
		["box", 1.0, 30.0, 14.0, 9.0, 14.0], ["rubble", 1.0, 48.0, 12.0, 9.0, 12.0],
		["cupboard", 24.0, 30.0, 20.0, 15.0, 6.0], ["box", 6.0, 30.0, 14.0, 9.0, 14.0],
		["bench", 17.0, 30.0, 18.0, 6.0, 7.0], ["box", 25.0, 32.0, 14.0, 9.0, 14.0],
		["rubble", 25.0, 48.0, 12.0, 9.0, 12.0], ["cupboard", 48.0, 47.0, 6.0, 15.0, 20.0],
		["box", 30.0, 30.0, 14.0, 9.0, 14.0], ["bench", 41.0, 48.0, 18.0, 6.0, 7.0],
		["planter", 2.0, 8.0, 8.0, 11.0, 8.0], ["bench", 6.0, 19.0, 18.0, 6.0, 7.0],
		["box", 1.0, 11.0, 14.0, 9.0, 14.0], ["cupboard", 7.0, 15.0, 6.0, 15.0, 20.0],
		["cupboard", 14.0, 20.0, 6.0, 15.0, 20.0], ["box", 20.0, 7.0, 14.0, 9.0, 14.0],
		["desk", 21.0, 19.0, 22.0, 7.0, 12.0], ["planter", 14.0, 16.0, 8.0, 11.0, 8.0],
		["box", 30.0, 20.0, 14.0, 9.0, 14.0], ["bench", 17.0, 16.0, 18.0, 6.0, 7.0],
		["sofa", 24.0, 14.0, 18.0, 6.0, 14.0], ["console", 28.0, 16.0, 16.0, 7.0, 8.0],
		["box", 20.0, 1.0, 14.0, 9.0, 14.0], ["bench", 20.0, 5.0, 18.0, 6.0, 7.0],
		["planter", 29.0, 5.0, 8.0, 11.0, 8.0], ["box", 30.0, 1.0, 14.0, 9.0, 14.0],
		["sink", 38.0, 17.0, 10.0, 8.0, 4.0], ["box", 32.0, 7.0, 14.0, 9.0, 14.0],
		["cupboard", 48.0, 27.0, 6.0, 15.0, 20.0], ["box", 40.0, 4.0, 14.0, 9.0, 14.0],
		["desk", 45.0, 27.0, 18.0, 7.0, 12.0], ["planter", 47.0, 4.0, 8.0, 11.0, 8.0],
		["sofa", 45.0, 20.0, 18.0, 6.0, 14.0], ["box", 47.0, 22.0, 14.0, 9.0, 14.0],
		["sofa", 1.0, 27.0, 14.0, 6.0, 18.0], ["box", 1.0, 23.0, 14.0, 9.0, 14.0],
		["bench", 11.0, 28.0, 18.0, 6.0, 7.0], ["planter", 8.0, 21.0, 8.0, 11.0, 8.0],
		["box", 25.0, 26.0, 14.0, 9.0, 14.0], ["planter", 16.0, 22.0, 8.0, 11.0, 8.0],
		["cupboard", 19.0, 21.0, 20.0, 15.0, 6.0], ["desk", 22.0, 22.0, 22.0, 7.0, 12.0],
		["box", 28.0, 27.0, 14.0, 9.0, 14.0], ["bench", 36.0, 28.0, 18.0, 6.0, 7.0],
		["console", 28.0, 24.0, 8.0, 7.0, 16.0], ["box", 1.0, 47.0, 14.0, 9.0, 14.0],
		["cupboard", 23.0, 48.0, 20.0, 15.0, 6.0], ["rubble", 1.0, 32.0, 12.0, 9.0, 12.0],
		["box", 22.0, 30.0, 14.0, 9.0, 14.0], ["box", 29.0, 30.0, 14.0, 9.0, 14.0],
		["cupboard", 29.0, 48.0, 20.0, 15.0, 6.0], ["rubble", 48.0, 37.0, 12.0, 9.0, 12.0],
		["box", 47.0, 47.0, 14.0, 9.0, 14.0], ["box", 17.0, 19.0, 14.0, 9.0, 14.0],
		["cupboard", 23.0, 17.0, 20.0, 15.0, 6.0], ["planter", 14.0, 15.0, 8.0, 11.0, 8.0],
		["desk", 11.0, 11.0, 22.0, 7.0, 12.0], ["box", 28.0, 15.0, 14.0, 9.0, 14.0],
		["bench", 10.0, 13.0, 18.0, 6.0, 7.0], ["sofa", 26.0, 11.0, 18.0, 6.0, 14.0],
		["stall", 37.0, 7.0, 10.0, 15.0, 2.0], ["box", 31.0, 8.0, 14.0, 9.0, 14.0],
		["box", 46.0, 23.0, 14.0, 9.0, 14.0], ["cupboard", 48.0, 24.0, 6.0, 15.0, 20.0],
		["planter", 40.0, 8.0, 8.0, 11.0, 8.0], ["bench", 46.0, 8.0, 18.0, 6.0, 7.0],
		["box", 7.0, 21.0, 14.0, 9.0, 14.0], ["cupboard", 6.0, 28.0, 20.0, 15.0, 6.0],
		["desk", 3.0, 23.0, 22.0, 7.0, 12.0], ["box", 16.0, 23.0, 14.0, 9.0, 14.0],
		["sofa", 23.0, 27.0, 18.0, 6.0, 14.0], ["box", 28.0, 26.0, 14.0, 9.0, 14.0],
		["planter", 31.0, 28.0, 8.0, 11.0, 8.0],
	]
	s2_static_batch = []
	s2doors = null
	s2_lamps = []
	s2_hint_t = 0.0
	s2_lift_t = 0.0
	s2_phase = "clear1"
	s2_gen_pos = null
	s2_lift_pos = null
	s2_marker = null
	s2_marker_mat = null
	s2_components = []
	s2_comp_got = 0.0
	s2_installed = 0.0
	s2_gen_armed = true
	s2_dialogue_current = null
	s2_dialogue_queue = []
	s2_dialogue_seen = {}
	s2_dialogue_t = 0.0
	s2_dialogue_chars = 0.0
	s2_walls = null
	s2_world_root = null
	blockers = []
	s2_blocker_idx = Coll.make_blocker_index(blockers, {cell = S2.get("CELL"), x0 = S2.get("x0"), z0 = S2.get("z0")})
	s2_nav = null
	s2_built = false
	S2_ROBOTS = [
		[4.0, 12.0, 3.0], [12.0, 3.0, 3.0], [22.0, 3.0, 4.0], [33.0, 3.0, 3.0], [44.0, 4.0, 4.0],
		[44.0, 14.0, 3.0], [44.0, 24.0, 3.0], [20.0, 11.0, 5.0], [24.0, 15.0, 4.0], [35.0, 11.0, 3.0],
		[35.0, 15.0, 3.0], [20.0, 23.0, 5.0], [31.0, 23.0, 4.0], [6.0, 24.0, 3.0],
	]
	S2_GUARDS = [
		["C", 3.0, 31.0], ["C", 11.0, 31.0], ["C", 19.0, 31.0], ["C", 27.0, 31.0], ["C", 35.0, 31.0],
		["C", 43.0, 31.0], ["C", 7.0, 47.0], ["C", 19.0, 47.0], ["C", 31.0, 47.0], ["C", 43.0, 47.0],
		["C", 15.0, 39.0], ["C", 35.0, 39.0], ["B", 3.0, 39.0], ["B", 23.0, 39.0], ["B", 47.0, 39.0],
		["B", 11.0, 46.0], ["B", 39.0, 46.0], ["B", 27.0, 39.0], ["B", 3.0, 46.0], ["B", 47.0, 31.0],
	]
	S2_WAVE2 = [
		["C", 18.0, 23.0], ["C", 18.0, 23.0], ["C", 22.0, 24.0], ["C", 22.0, 24.0], ["C", 16.0, 26.0],
		["C", 16.0, 26.0], ["C", 24.0, 22.0], ["C", 24.0, 22.0], ["C", 20.0, 26.0], ["C", 20.0, 26.0],
		["B", 5.0, 24.0], ["B", 5.0, 24.0], ["B", 8.0, 25.0], ["B", 8.0, 25.0], ["B", 4.0, 25.0],
		["B", 4.0, 25.0], ["B", 9.0, 24.0], ["B", 9.0, 24.0], ["B", 6.0, 26.0], ["B", 6.0, 26.0],
		["B", 4.0, 13.0], ["B", 4.0, 15.0], ["B", 4.0, 17.0], ["B", 4.0, 12.0], ["B", 4.0, 16.0],
	]
	S2_BARRELS = [[15.0, 37.0], [23.0, 40.0], [31.0, 37.0], [20.0, 24.0], [33.0, 24.0]]
	S2_CRATES = [
		[6.0, 7.0], [3.0, 8.0], [3.0, 13.0], [7.0, 18.0], [12.0, 8.0], [24.0, 12.0], [16.0, 17.0],
		[13.0, 14.0], [19.0, 19.0], [26.0, 8.0], [25.0, 2.0], [25.0, 5.0], [34.0, 4.0], [37.0, 5.0],
		[36.0, 11.0], [32.0, 17.0], [42.0, 4.0], [46.0, 4.0], [42.0, 8.0], [46.0, 20.0], [40.0, 7.0],
		[48.0, 8.0], [40.0, 21.0], [10.0, 26.0], [12.0, 27.0], [2.0, 27.0], [18.0, 26.0], [26.0, 23.0],
		[15.0, 28.0], [30.0, 26.0], [38.0, 22.0], [29.0, 28.0], [3.0, 31.0], [19.0, 31.0], [11.0, 47.0],
		[2.0, 48.0], [21.0, 30.0], [21.0, 48.0], [27.0, 31.0], [43.0, 31.0], [35.0, 47.0], [26.0, 48.0],
		[46.0, 48.0], [48.0, 33.0],
	]
	stage2_scene = GameStage2.new()


func _init():
	_hk = {id = true, lights_key = true, cam_offset = true, enter = true, exit = true, restart_scene = true, cheat_skip_to_stage = true, award_kill = true, update_mode = true, player_collide = true, ground_height = true, bullet_blocked = true, blast_blocked = true, grenade_collide = true, robot_ai = true, clamp_robot = true, clamp_drop_pos = true, hud_status = true, radar_landmarks = true}


static func s2_cell(c = null, r = null):
	return {x = S2.get("x0") + (c + 0.5) * S2.get("CELL"), z = S2.get("z0") + (r + 0.5) * S2.get("CELL")}


static func render_s2_dialogue():
	if not s2_dialogue_current:
		Dom.hide_stage_radio_dialogue()
		return
	var line = s2_dialogue_current
	s2_dialogue_chars = maxf(0.0, minf(line.get("text").length(), Kit.i32(s2_dialogue_chars)))
	Dom.show_stage_radio_dialogue(line.get("speaker"), Kit.substr(line.get("text"), 0.0, s2_dialogue_chars), s2_dialogue_chars < line.get("text").length())


static func begin_next_s2_dialogue():
	s2_dialogue_current = Kit.or_(s2_dialogue_queue.pop_front(), null)
	s2_dialogue_t = 0.0
	s2_dialogue_chars = 0.0
	render_s2_dialogue()


static func queue_s2_dialogue(key):
	var line = S2_DIALOGUE[key]
	if not line or s2_dialogue_seen.has(Kit.nk(key)):
		return false
	s2_dialogue_seen[key] = true
	s2_dialogue_queue.append({key = key, speaker = line.get("speaker"), text = line.get("text")})
	if not s2_dialogue_current:
		begin_next_s2_dialogue()
	return true


static func reset_s2_dialogue(clear_seen = false):
	s2_dialogue_current = null
	s2_dialogue_queue = []
	s2_dialogue_t = 0.0
	s2_dialogue_chars = 0.0
	if clear_seen:
		s2_dialogue_seen = {}
	Dom.hide_stage_radio_dialogue()


static func update_s2_dialogue(dt):
	if not s2_dialogue_current:
		return
	var dialogue = Cfg.data.campaign.dialogue
	var cps = maxf(1.0, dialogue.get("cps"))
	var hold_sec = maxf(0.0, dialogue.get("holdSec"))
	s2_dialogue_t += dt
	while s2_dialogue_current:
		var type_sec = s2_dialogue_current.get("text").length() / cps
		var line_sec = type_sec + hold_sec
		if s2_dialogue_t < line_sec:
			s2_dialogue_chars = floorf(s2_dialogue_t * cps)
			render_s2_dialogue()
			return
		s2_dialogue_chars = s2_dialogue_current.get("text").length()
		render_s2_dialogue()
		s2_dialogue_t -= line_sec
		begin_next_s2_dialogue()


static func build_s2_grid():
	s2grid = S2_MAP.map(func(row): return Kit.list(row).duplicate().map(func(ch): return 1.0 if ch == "#" else 0.0))


static func s2_wall(c, r):
	return c < 0.0 or r < 0.0 or c >= S2.get("G", NAN) or r >= S2.get("ROWS", NAN) or s2grid[r][c] == 1.0


static func stage2_walk(x = null, z = null, r = null):
	if s2grid == null:
		return false
	var c0 = floorf(float(x - r - S2.get("x0")) / S2.get("CELL"))
	var c1 = floorf(float(x + r - S2.get("x0")) / S2.get("CELL"))
	var r0 = floorf(float(z - r - S2.get("z0")) / S2.get("CELL"))
	var r1 = floorf(float(z + r - S2.get("z0")) / S2.get("CELL"))
	var rr = r0
	while rr <= r1:
		var cc = c0
		while cc <= c1:
			if s2_wall(cc, rr):
				return false
			cc += 1.0
		rr += 1.0
	return true


static func s2_los(x1, z1, x2, z2):
	if s2grid == null:
		return true
	var dx = x2 - x1
	var dz = z2 - z1
	var dist = Kit.hypot(dx, dz)
	var steps = maxf(1.0, ceilf(dist / (S2.get("CELL") * 0.5)))
	for i in range(1, Kit.count(steps)):
		var t = i / steps
		var c = floorf((x1 + dx * t - S2.get("x0")) / S2.get("CELL"))
		var r = floorf((z1 + dz * t - S2.get("z0")) / S2.get("CELL"))
		if s2_wall(c, r):
			return false
	return true


static func s2_seg_hits_wall(x1, z1, x2, z2):
	var dist = Kit.hypot(x2 - x1, z2 - z1)
	var steps = maxf(1.0, ceilf(dist / 7.0))
	for i in range(1, Kit.count(steps, true)):
		var t = i / steps
		var c = floorf((x1 + (x2 - x1) * t - S2.get("x0")) / S2.get("CELL"))
		var r = floorf((z1 + (z2 - z1) * t - S2.get("z0")) / S2.get("CELL"))
		if s2_wall(c, r):
			return true
	return false


static func resolve(pos = null, radius = null, feet_y = null):
	return Coll.resolve_blockers(pos, radius, feet_y, s2_blocker_idx.gather.call(pos.x, pos.z, radius))


static func build_stand_marker(color = 0xffb03b):
	var g = Grp.new()
	var fill_mat = Mtl.basic({color = color, transparent = true, opacity = 0.28, toneMapped = false, depthWrite = false})
	var fill = Msh.new(Geo.plane(12.0, 12.0), fill_mat)
	fill.rotation.x = -PI / 2.0
	fill.position.y = 0.14
	g.add(fill)
	var bar_mat = Mtl.basic({color = color, toneMapped = false})
	for _e1 in [[12.0, 1.0, 0.0, -6.0], [12.0, 1.0, 0.0, 6.0], [1.0, 12.0, -6.0, 0.0], [1.0, 12.0, 6.0, 0.0]]:
		var sx = _e1[0]
		var sz = _e1[1]
		var px = _e1[2]
		var pz = _e1[3]
		var bar = Msh.new(Geo.box(sx, 0.5, sz), bar_mat)
		bar.position = Vector3(px, 0.22, pz)
		g.add(bar)
	return {group = g, fillMat = fill_mat}


static func build_generator():
	var g = Grp.new()
	var wide = 116.0
	var ht = 15.0
	var depth = 18.0
	var backz = -6.0
	var zc = backz + depth / 2.0
	var front_z = zc + (depth - 4.0) / 2.0
	var gun = Mtl.lambert({color = Palette.PAL.gunmetal})
	var steel = Mtl.lambert({color = Palette.PAL.steel})
	var panel = Mtl.lambert({color = Palette.PAL.panel})
	var ink = Mtl.lambert({color = Palette.PAL.ink})
	var teal = Mtl.basic({color = Palette.PAL.tech, toneMapped = false})
	var amber = Mtl.basic({color = Palette.PAL.amber, toneMapped = false})
	var hazard = Mtl.basic({color = Palette.PAL.hazard, toneMapped = false})
	var box = func(mat, sx, sy, sz, x, y, z):
		var m = Msh.new(Geo.box(sx, sy, sz), mat)
		m.position = Vector3(x, y, z)
		m.cast_shadow = true
		g.add(m)
		return m
	var cyl = func(mat, r, h, x, y, z, axis = "y"):
		var m = Msh.new(Geo.cylinder(r, r, h, 16.0), mat)
		m.position = Vector3(x, y, z)
		if axis == "x":
			m.rotation.z = PI / 2.0
		elif axis == "z":
			m.rotation.x = PI / 2.0
		m.cast_shadow = true
		g.add(m)
		return m
	box.call(ink, wide, 2.6, depth, 0.0, 1.3, zc)
	box.call(gun, wide, ht, depth - 4.0, 0.0, 2.6 + ht / 2.0, zc)
	box.call(panel, wide + 2.0, 1.6, depth - 1.0, 0.0, 2.6 + ht + 0.8, zc)
	var x = -wide / 2.0 + 10.0
	while x <= wide / 2.0 - 10.0:
		box.call(ink, 1.8, ht - 4.0, 0.8, x, 2.6 + ht / 2.0, front_z + 0.3)
		x += 18.0
	for ux in [-40.0, 0.0, 40.0]:
		cyl.call(steel, 9.5, ht + 1.5, ux, 2.6 + (ht + 1.5) / 2.0, zc - 0.5)
		cyl.call(gun, 10.4, 1.8, ux, 2.6 + ht + 1.5, zc - 0.5)
		cyl.call(steel, 10.2, 1.3, ux, 2.6 + ht * 0.4, zc - 0.5)
		cyl.call(teal, 3.6, 5.0, ux, 2.6 + ht, zc - 0.5)
		box.call(teal, 2.0, ht - 5.0, 0.8, ux, 2.6 + ht / 2.0, front_z - 0.2)
	for cx in [-20.0, 20.0]:
		box.call(panel, 14.0, ht - 3.0, 3.0, cx, 2.6 + (ht - 3.0) / 2.0, front_z - 1.5)
		box.call(teal, 9.0, 4.0, 0.8, cx, 2.6 + ht - 4.5, front_z - 0.1)
		box.call(hazard, 3.2, 1.2, 0.8, cx, 4.6, front_z - 0.1)
	cyl.call(steel, 1.6, wide - 8.0, 0.0, 2.6 + ht + 0.2, zc + 1.0, "x")
	cyl.call(steel, 1.5, wide - 14.0, 0.0, 2.6 + ht * 0.5, front_z + 0.1, "x")
	for ux in [-30.0, 30.0]:
		cyl.call(steel, 2.2, depth, ux, 2.6 + ht - 2.0, zc - depth / 2.0, "z")
	box.call(gun, 18.0, 7.5, 4.5, 0.0, 2.6 + 3.75, front_z + 2.0)
	box.call(teal, 12.0, 4.0, 0.7, 0.0, 8.5, front_z + 4.2)
	box.call(amber, 13.0, 0.9, 0.7, 0.0, 5.4, front_z + 4.2)
	box.call(hazard, wide - 8.0, 1.0, 0.9, 0.0, 1.4, front_z + 3.0)
	return g


static func ensure_world():
	if not s2_built:
		s2_built = true
		build_world()


static func build_world():
	Tex.ground_mode("s2", "indoor")
	Occlusion.clear_stage_occluders(S2_OCC)
	build_s2_grid()
	var size_x = S2.get("G") * S2.get("CELL")
	var size_z = S2.get("ROWS") * S2.get("CELL")
	var cx = S2.get("x0") + size_x / 2.0
	var cz = S2.get("z0") + size_z / 2.0
	s2_world_root = Grp.new()
	s2_world_root.name = "campaign-stage2-floor2"
	Rig.scene.add(s2_world_root)
	var floor_ = Msh.new(Geo.plane(size_x, size_z), Interior.build_interior_floor_mat(S2.get("G"), S2.get("ROWS")))
	floor_.rotation.x = -PI / 2.0
	floor_.position = Vector3(cx, 0.01, cz)
	floor_.receive_shadow = true
	s2_world_root.add(floor_)
	Cityscape.build_campaign_cityscape(cx, cz, size_x / 2.0, size_z / 2.0, {parent = s2_world_root})
	var _fn1 = func(g = null, w = null, h = null):
		g.fillStyle = "#282520"
		g.fillRect.call(0.0, 0.0, w, h)
		Tex.speckle(g, w, h, ["#221f1a", "#2f2b25", "#1b1915"], 120.0, 1.0, 4.0)
	var ceil_tex = Tex.make_texture(128.0, 128.0, _fn1, S2.get("G"), S2.get("ROWS"))
	var ceil_ = Msh.new(Geo.plane(size_x, size_z), Mtl.lambert({map = ceil_tex}))
	ceil_.rotation.x = PI / 2.0
	ceil_.position = Vector3(cx, S2.get("H"), cz)
	ceil_.visible = false
	s2_world_root.add(ceil_)
	var wall_cells = []
	for r in Kit.count(S2.get("ROWS")):
		for c in Kit.count(S2.get("G")):
			if s2grid[r][c] != 1.0:
				continue
			var near_floor = false
			var dr = -1.0
			while dr <= 1.0 and not near_floor:
				var dc = -1.0
				while dc <= 1.0 and not near_floor:
					if not s2_wall(c + dc, r + dr):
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
			return Kit.merge([{c = c, r = r}, s2_cell(c, r)])
		var _fn3 = func(_a0 = null, _a1 = null):
			_c = Kit.offset_hsl(Kit.hex(0xffffff), 0.0, 0.0, Mth.rand(-0.06, 0.04))
			return _c
		s2_walls = WallFade.build_fadeable_walls({
			key = S2_OCC, parent = s2_world_root, cells = wall_cells.map(_fn2), cell = S2.get("CELL"),
			wallH = S2.get("H"), bodyMat = Interior.build_interior_wall_mat(), colorAt = _fn3,
		})
	s2doors = Doors.build_stage_doors(S2_DOORS, s2_cell, S2.get("CELL"), S2.get("H"), s2_world_root)
	var static_props = []
	var put_model = func(mesh, x, z, sx, sy, sz, standable = true):
		if standable == null:
			standable = true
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
		var p = s2_cell(c, r)
		var x = p.x + dx
		var z = p.z + dz
		put_model.call(FuturisticDesk.build_futuristic_desk_mesh(sx, sy, sz), x, z, sx, sy, sz, true)
		var chair = FuturisticChair.build_futuristic_chair_mesh(minf(5.0, sz * 0.35))
		chair.position = Vector3(x, 0.0, z + sz * 0.5 + 2.0)
		chair.rotation.y = PI
		static_props.append(chair)
	var meeting_model = func(c = null, r = null, sx = null, sy = null, sz = null, dx = 0.0, dz = 0.0):
		if dx == null:
			dx = 0.0
		if dz == null:
			dz = 0.0
		var p = s2_cell(c, r)
		put_model.call(FuturisticMeetingTable.build_futuristic_meeting_table_mesh(sx, sy, sz), p.x + dx, p.z + dz, sx, sy, sz, true)
	var cupboard_model = func(c = null, r = null, sx = null, sy = null, sz = null, dx = 0.0, dz = 0.0, standable = true):
		if dx == null:
			dx = 0.0
		if dz == null:
			dz = 0.0
		if standable == null:
			standable = true
		var p = s2_cell(c, r)
		var x = p.x + dx
		var z = p.z + dz
		blockers.append({
			x = x, z = z, hx = sx / 2.0, hz = sz / 2.0, axx = 1.0, axz = 0.0, azx = 0.0, azz = 1.0,
			rad = Kit.hypot(sx / 2.0, sz / 2.0), top = sy, standable = standable,
		})
		var along = sx >= sz
		var long_len = sx if along else sz
		var short_len = sz if along else sx
		var n = maxf(1.0, minf(6.0, floorf(float(long_len) / short_len + 0.5)))
		var unit = long_len / n
		for i in Kit.count(n):
			var off = -long_len / 2.0 + unit * (i + 0.5)
			var cab = FuturisticCupboard.build_futuristic_cupboard_mesh(unit if along else short_len, sy, short_len if along else unit)
			cab.position = Vector3(x + off if along else x, 0.0, z if along else z + off)
			static_props.append(cab)
	var prop_model = func(build, c, r, sx, sy, sz, dx = 0.0, dz = 0.0, standable = true):
		var p = s2_cell(c, r)
		put_model.call(build.call(sx, sy, sz), p.x + dx, p.z + dz, sx, sy, sz, standable)
	desk_model.call(22.0, 14.0, 20.0, 7.0, 10.0)
	prop_model.call(FuturisticCrate.build_futuristic_crate_mesh, 26.0, 15.0, 14.0, 9.0, 14.0)
	meeting_model.call(21.0, 3.0, 26.0, 7.0, 14.0)
	cupboard_model.call(29.0, 3.0, 8.0, 15.0, 12.0)
	desk_model.call(36.0, 3.0, 16.0, 7.0, 10.0)
	prop_model.call(FuturisticStall.build_futuristic_stall_mesh, 33.0, 9.0, 2.0, 15.0, 10.0)
	prop_model.call(FuturisticStall.build_futuristic_stall_mesh, 33.0, 13.0, 2.0, 15.0, 10.0)
	prop_model.call(FuturisticSink.build_futuristic_sink_mesh, 37.0, 16.0, 10.0, 8.0, 4.0)
	prop_model.call(FuturisticRubble.build_futuristic_rubble_mesh, 33.0, 8.0, 10.0, 9.0, 10.0)
	prop_model.call(FuturisticSofa.build_futuristic_sofa_mesh, 6.0, 22.0, 18.0, 6.0, 16.0)
	desk_model.call(22.0, 21.0, 18.0, 7.0, 10.0)
	prop_model.call(FuturisticConsole.build_futuristic_console_mesh, 32.0, 22.0, 22.0, 7.0, 12.0)
	cupboard_model.call(35.0, 27.0, 8.0, 15.0, 10.0)
	cupboard_model.call(6.0, 16.0, 6.0, 15.0, 10.0)
	var furn = {
		desk = desk_model, meeting = meeting_model, cupboard = cupboard_model,
		box = func(c = null, r = null, sx = null, sy = null, sz = null): return prop_model.call(FuturisticCrate.build_futuristic_crate_mesh, c, r, sx, sy, sz),
		sofa = func(c = null, r = null, sx = null, sy = null, sz = null): return prop_model.call(FuturisticSofa.build_futuristic_sofa_mesh, c, r, sx, sy, sz),
		bench = func(c = null, r = null, sx = null, sy = null, sz = null): return prop_model.call(FuturisticBench.build_futuristic_bench_mesh, c, r, sx, sy, sz),
		planter = func(c = null, r = null, sx = null, sy = null, sz = null): return prop_model.call(FuturisticPlanter.build_futuristic_planter_mesh, c, r, sx, sy, sz),
		console = func(c = null, r = null, sx = null, sy = null, sz = null): return prop_model.call(FuturisticConsole.build_futuristic_console_mesh, c, r, sx, sy, sz),
		stall = func(c = null, r = null, sx = null, sy = null, sz = null): return prop_model.call(FuturisticStall.build_futuristic_stall_mesh, c, r, sx, sy, sz),
		sink = func(c = null, r = null, sx = null, sy = null, sz = null): return prop_model.call(FuturisticSink.build_futuristic_sink_mesh, c, r, sx, sy, sz),
		rubble = func(c = null, r = null, sx = null, sy = null, sz = null): return prop_model.call(FuturisticRubble.build_futuristic_rubble_mesh, c, r, sx, sy, sz),
	}
	for _e1 in S2_FURNITURE:
		var kind = _e1[0]
		var c = _e1[1]
		var r = _e1[2]
		var sx = _e1[3]
		var sy = Kit.at(_e1, 4)
		var sz = Kit.at(_e1, 5)
		furn[kind].call(c, r, sx, sy, sz)
	s2_barricade_mix = []
	for i in S2_BARRICADES.size():
		var _d1 = S2_BARRICADES[i]
		var c = _d1[0]
		var r = _d1[1]
		var p = s2_cell(c, r)
		blockers.append(Barricade.barricade_blocker(p.x, p.z, S2.get("CELL")))
		s2_barricade_mix.append(Kit.merge([{c = c, r = r}, Barricade.build_furniture_pile(static_props, p.x, p.z, i, func(g = null): return Occlusion.weld_occluder(S2_OCC, s2_world_root, g, {x = p.x, z = p.z, radius = S2.get("CELL") / 2.0 + 2.0, top = Barricade.BARRICADE_TOP}))]))
	for _e1 in S2_BREACHES:
		var c = _e1[0]
		var r = _e1[1]
		var dir = _e1[2]
		var p = s2_cell(c, r)
		Barricade.build_wall_breach(static_props, p.x, p.z, dir, S2.get("CELL"), S2.get("H"))
	var gen_p = s2_cell(S2_GEN.get("c"), S2_GEN.r)
	s2_gen_pos = {x = gen_p.x, z = gen_p.z}
	var gen_machine = build_generator()
	var gm = s2_cell(S2_GEN.get("c"), S2_GEN.r - 2.0)
	gen_machine.position = Vector3(gm.x, 0.0, gm.z)
	s2_world_root.add(gen_machine)
	blockers.append({
		x = gm.x, z = gm.z + 4.0, hx = 56.0, hz = 12.0, axx = 1.0, axz = 0.0, azx = 0.0, azz = 1.0,
		rad = Kit.hypot(56.0, 12.0), top = 19.0, standable = false,
	})
	var mk = build_stand_marker(0xffb03b)
	s2_marker = mk.get("group")
	s2_marker_mat = mk.get("fillMat")
	s2_marker.position = Vector3(gen_p.x, 0.0, gen_p.z)
	s2_marker.visible = false
	s2_world_root.add(s2_marker)
	desk_model.call(45.0, 13.0, 18.0, 7.0, 10.0)
	prop_model.call(FuturisticBench.build_futuristic_bench_mesh, 46.0, 15.0, 20.0, 6.0, 10.0)
	for col in S2_SHELF_COLS:
		var mid_r = (S2_SHELF_R0 + S2_SHELF_R1) / 2.0
		var sz = (S2_SHELF_R1 - S2_SHELF_R0 + 1.0) * S2.get("CELL") - 4.0
		cupboard_model.call(col, mid_r, 8.0, 15.0, sz, 0.0, 0.0, false)
	var up_f = Stairwell.stairwell_up_footprint(S2.get("x0") + S2.get("CELL"), S2.get("z0") + S2.get("CELL"))
	Stairwell.build_stairwell_up(S2.get("x0") + S2.get("CELL"), S2.get("z0") + S2.get("CELL"), S2.get("H"), {destroyed = true})
	blockers.append({
		x = up_f.x, z = up_f.z, hx = up_f.get("hx"), hz = up_f.get("hz"), axx = 1.0, axz = 0.0, azx = 0.0,
		azz = 1.0, rad = Kit.hypot(up_f.get("hx"), up_f.get("hz")), top = S2.get("H"), standable = false,
	})
	prop_model.call(FuturisticRubble.build_futuristic_rubble_mesh, 4.0, 4.0, 12.0, 9.0, 12.0)
	var lift_wall_x2 = S2.get("x0") + 9.0 * S2.get("CELL")
	var lift_z2 = S2.get("z0") + 17.5 * S2.get("CELL")
	s2_lift_pos = {x = lift_wall_x2 + 8.0, z = lift_z2}
	var lift = Lift.build_lift_bank({facing = "east", H = S2.get("H"), open = true, gap = 30.0})
	lift.position = Vector3(lift_wall_x2, 0.0, lift_z2)
	s2_world_root.add(lift)
	s2_lamps = []
	var add_lamp = func(c, r, color, inten, dist, c0, r0, c1, r1):
		var p = s2_cell(c, r)
		var l = Lamp.new(color, inten, dist, 2.0)
		l.position = Vector3(p.x, S2.get("H") - 3.0, p.z)
		Rig.scene.add(l)
		Lighting.register_stage_light("campaign-2", l)
		var lm = {
			L = l, base = inten, x0 = S2.get("x0") + c0 * S2.get("CELL"),
			x1 = S2.get("x0") + (c1 + 1.0) * S2.get("CELL"), z0 = S2.get("z0") + r0 * S2.get("CELL"),
			z1 = S2.get("z0") + (r1 + 1.0) * S2.get("CELL"),
		}
		s2_lamps.append(lm)
		return lm
	add_lamp.call(4.0, 4.0, 0xffd9a0, 0.9, 260.0, 1.0, 1.0, 7.0, 8.0)
	add_lamp.call(4.0, 14.0, 0xffc890, 0.85, 320.0, 1.0, 10.0, 7.0, 19.0)
	add_lamp.call(19.0, 12.0, 0xffe2b8, 0.9, 500.0, 8.0, 7.0, 30.0, 20.0)
	add_lamp.call(22.0, 3.0, 0xffd9a0, 0.85, 300.0, 18.0, 1.0, 26.0, 5.0)
	add_lamp.call(33.0, 3.0, 0xbfe4ff, 0.9, 320.0, 28.0, 1.0, 38.0, 5.0)
	add_lamp.call(35.0, 12.0, 0xffe2b8, 0.85, 340.0, 31.0, 7.0, 38.0, 17.0)
	add_lamp.call(44.0, 3.0, 0xbfe4ff, 0.9, 320.0, 40.0, 1.0, 48.0, 5.0)
	add_lamp.call(44.0, 14.0, 0xbfe4ff, 0.9, 560.0, 40.0, 7.0, 48.0, 28.0)
	add_lamp.call(6.0, 24.0, 0xffc890, 0.85, 320.0, 1.0, 21.0, 12.0, 28.0)
	add_lamp.call(19.0, 24.0, 0xffe2b8, 0.85, 360.0, 14.0, 21.0, 26.0, 28.0)
	add_lamp.call(32.0, 24.0, 0xbfe4ff, 0.85, 360.0, 27.0, 21.0, 38.0, 28.0)
	add_lamp.call(14.0, 39.0, 0xffc07a, 0.9, 640.0, 1.0, 30.0, 24.0, 48.0)
	add_lamp.call(37.0, 39.0, 0xffc07a, 0.9, 640.0, 25.0, 30.0, 48.0, 48.0)
	s2_static_batch = Batch.add_merged_static(s2_world_root, static_props)
	s2_blocker_idx.rebuild.call()
	var half = S2.get("CELL") / 2.0
	var _fn2 = func(x = null, z = null):
		if not stage2_walk(x, z, 3.0):
			return false
		St._v3 = Vector3(x, 0.0, z)
		var _p1 := V3.of(St._v3)
		resolve(_p1, 3.0, 0.0)
		St._v3 = _p1.v()
		return absf(St._v3.x - x) + absf(St._v3.z - z) < 0.01
	s2_nav = Nav.make_nav_grid(S2.get("x0"), S2.get("z0"), half, S2.get("G") * 2.0, S2.get("ROWS") * 2.0, _fn2)
	WorldReg.register_campaign_world_root({
		key = "campaign-2", root = s2_world_root, lightsKey = "campaign-2",
		bounds = {
			x0 = S2.get("x0") - size_x, x1 = S2.get("x0") + size_x * 2.0, z0 = S2.get("z0") - size_z,
			z1 = S2.get("z0") + size_z * 2.0,
		},
		warmupViews = [{x = cx, y = 0.0, z = cz}, s2_cell(S2_START.get("c"), S2_START.r)],
	})


static func place_robots():
	var counts = CampCommon.scale_spawn_counts(S2_ROBOTS.map(func(s): return s[2]), 2.0)
	for si in S2_ROBOTS.size():
		var _d1 = S2_ROBOTS[si]
		var c = _d1[0]
		var r = _d1[1]
		var p = s2_cell(c, r)
		for k in Kit.count(counts[si]):
			St._v3 = Vector3(p.x + Mth.rand(-7.0, 7.0), 0.0, p.z + Mth.rand(-7.0, 7.0))
			var _p1 := V3.of(St._v3)
			resolve(_p1, 4.0, 0.0)
			St._v3 = _p1.v()
			if not stage2_walk(St._v3.x, St._v3.z, 4.0):
				St._v3 = Vector3(p.x, 0.0, p.z)
			CampCommon.spawn_campaign_robot(St._v3.x, St._v3.z, 2.0)
	place_supplies()


static func spawn_guards():
	var counts = CampCommon.scale_spawn_counts(S2_GUARDS.map(func(_a0 = null): return 1.0), 2.0)
	for i in S2_GUARDS.size():
		var _d1 = S2_GUARDS[i]
		var cls = _d1[0]
		var c = _d1[1]
		var r = _d1[2]
		var p = s2_cell(c, r)
		for k in Kit.count(counts[i]):
			St._v3 = Vector3(p.x + Mth.rand(-5.0, 5.0), 0.0, p.z + Mth.rand(-5.0, 5.0))
			var _p1 := V3.of(St._v3)
			resolve(_p1, 4.0, 0.0)
			St._v3 = _p1.v()
			if not stage2_walk(St._v3.x, St._v3.z, 4.0):
				St._v3 = Vector3(p.x, 0.0, p.z)
			CampCommon.spawn_campaign_robot(St._v3.x, St._v3.z, 2.0, cls)


static func spawn_wave2():
	var counts = CampCommon.scale_spawn_counts(S2_WAVE2.map(func(_a0 = null): return 1.0), 2.0)
	for i in S2_WAVE2.size():
		var _d1 = S2_WAVE2[i]
		var cls = _d1[0]
		var c = _d1[1]
		var r = _d1[2]
		var p = s2_cell(c, r)
		for k in Kit.count(counts[i]):
			St._v3 = Vector3(p.x + Mth.rand(-6.0, 6.0), 0.0, p.z + Mth.rand(-6.0, 6.0))
			var _p1 := V3.of(St._v3)
			resolve(_p1, 4.0, 0.0)
			St._v3 = _p1.v()
			if not stage2_walk(St._v3.x, St._v3.z, 4.0):
				St._v3 = Vector3(p.x, 0.0, p.z)
			CampCommon.spawn_campaign_robot(St._v3.x, St._v3.z, 2.0, cls)


static func place_supplies():
	var put = func(w, c, r):
		var p = s2_cell(c, r)
		Drops.spawn_ammo_drop(p.x, p.z, w, 1000000000.0)
	var med = func(c, r):
		var p = s2_cell(c, r)
		Drops.spawn_medkit_drop(p.x, p.z, 1000000000.0)
	put.call("pistol", 29.0, 2.0)
	put.call("rifle", 33.0, 2.0)
	put.call("shotgun", 37.0, 2.0)
	put.call("rifle", 31.0, 4.0)
	med.call(34.0, 4.0)
	med.call(30.0, 4.0)


static func place_barrels():
	for _e1 in S2_BARRELS:
		var c = _e1[0]
		var r = _e1[1]
		var p = s2_cell(c, r)
		Barrels.spawn_barrel(p.x, p.z, 0.0)


static func place_crates():
	for _e1 in S2_CRATES:
		var c = _e1[0]
		var r = _e1[1]
		var p = s2_cell(c, r)
		Crates.spawn_crate(p.x, p.z, 0.0)


static func pick_components():
	for c in s2_components:
		if c.get("marker"):
			if Kit.truthy(c.get("marker").get("parent")):
				c.get("marker").get("parent").remove(c.get("marker"))
	s2_components = []
	s2_comp_got = 0.0
	var zones = [Kit.slice(S2_SHELF_COLS, 0.0, 4.0), Kit.slice(S2_SHELF_COLS, 4.0, 8.0), Kit.slice(S2_SHELF_COLS, 8.0, 12.0)]
	for zi in zones.size():
		var zone = zones[zi]
		var col = zone[floorf(Mth.rand(0.0, Kit.len_of(zone)))]
		var row = S2_SHELF_R1
		var mp = s2_cell(col + 1.0, row)
		var mk = build_stand_marker(0x39d0ff)
		mk.group.position = Vector3(mp.x, 0.0, mp.z)
		s2_world_root.add(mk.get("group"))
		s2_components.append({
			col = col, row = row, mx = mp.x, mz = mp.z, got = false,
			part = RepairMinigame.REPAIR_PARTS[fmod(zi, RepairMinigame.REPAIR_PARTS.size())],
			marker = mk.get("group"), mat = mk.get("fillMat"),
		})


func id():
	return "campaign-2"


func lights_key():
	return "campaign-2"


func cam_offset():
	return {x = 70.7, y = 116.0, z = -70.7}


func enter(_a0 = null):
	SaveGame.save_campaign_stage(2.0)
	ensure_world()
	Occlusion.reset_stage_occluders(S2_OCC)
	for i in range(St.robots.size() - 1, -1, -1):
		if St.robots[i].get("stage") == 1.0:
			Robots.dispose_robot(St.robots[i])
			Rig.scene.remove(St.robots[i].get("mesh"))
			St.robots.remove_at(i)
	place_robots()
	Barrels.reset_barrels()
	place_barrels()
	Crates.reset_crates()
	place_crates()
	Lighting.apply_light_preset(Rig.scene, "indoor")
	Cityscape.enter_city_env()
	s2_phase = "clear1"
	s2_installed = 0.0
	s2_gen_armed = true
	St.set_cinematic_active(false)
	reset_s2_dialogue(true)
	Dom.hide_download_bar()
	if s2_marker:
		s2_marker.visible = false
	for c in s2_components:
		if c.get("marker"):
			if Kit.truthy(c.get("marker").get("parent")):
				c.get("marker").get("parent").remove(c.get("marker"))
	s2_components = []
	s2_comp_got = 0.0
	s2_hint_t = Kit.now()
	s2_lift_t = 0.0
	var sp = s2_cell(S2_START.get("c"), S2_START.r)
	Rig.camera.position = Vector3(sp.x, Cfg.data.player.eyeHeight, sp.z)
	Rig.camera.quaternion = Quaternion(0.0, 1.0, 0.0, 0.0)
	St.player.vy = 0.0
	St.player.onGround = true
	Dom.hide_stage_msg()
	queue_s2_dialogue("stageStart")
	Hud.update_ui()


func exit():
	Sfx.stop_ambient_loop("s2_gen")
	Dom.hide_stage_radio_dialogue()


func restart_scene():
	return SceneMan.stage_scene_for(1.0)


func cheat_skip_to_stage(n = null):
	return Transition.campaign_jump_to_stage(n)


func award_kill(_a0 = null):
	return CampCommon.campaign_award_kill(_a0)


func update_mode(dt = null, _a1 = null):
	Occlusion.update_stage_occluders(S2_OCC, dt)
	Doors.update_stage_doors(s2doors, dt)
	update_s2_dialogue(dt)
	var s2 = Cfg.data.campaign.stage2
	var px = Rig.camera.position.x
	var pz = Rig.camera.position.z
	var n = CampCommon.count_stage_robots(2.0)
	if s2_phase == "clear1":
		if n == 0.0:
			s2_phase = "goGen"
			Dom.show_stage_msg("All robots destroyed — the generator can be restored. Find it and get it running.", 4600.0)
	elif s2_phase == "goGen":
		if s2_gen_pos != null and Kit.hypot(px - s2_gen_pos.x, pz - s2_gen_pos.z) < s2.get("genApproachRange", NAN):
			s2_phase = "collect"
			spawn_guards()
			pick_components()
			queue_s2_dialogue("inspectGenerator")
	elif s2_phase == "collect":
		for cmp in s2_components:
			if cmp.get("got"):
				continue
			if Kit.hypot(px - cmp.get("mx"), pz - cmp.get("mz")) < s2.get("componentRange", NAN):
				cmp.got = true
				s2_comp_got += 1.0
				if cmp.get("marker"):
					cmp.marker.visible = false
				Sfx.play_sfx(Sfx.sfx_pickup, 0.72)
				Dom.show_pickup("%s recovered (%s/3)" % [cmp.get("part").get("label"), Kit.s(s2_comp_got)], "#39d0ff")
		if s2_comp_got >= 3.0:
			s2_phase = "restore"
			if s2_marker:
				s2_marker.visible = true
			Dom.show_stage_msg("All 3 components recovered — return to the generator and install them.", 5000.0)
	elif s2_phase == "restore":
		var near = (Kit.hypot(px - s2_gen_pos.x, pz - s2_gen_pos.z) < s2.get("genRestoreRange", NAN) if s2_gen_pos != null else null)
		if not near:
			s2_gen_armed = true
		elif s2_gen_armed:
			s2_gen_armed = false
			s2_phase = "installing"
			Plr.clear_move_target()
			St.keys.d = false
			St.keys.s = St.keys.get("d")
			St.keys.a = St.keys.get("s")
			St.keys.w = St.keys.get("a")
			if s2_marker:
				s2_marker.visible = false
			var _fn1 = func():
				s2_phase = "done"
				s2_installed = RepairMinigame.REPAIR_PARTS.size()
				Sfx.play_sfx(Sfx.sfx_generator_start, 0.78)
				Sfx.play_sfx(Sfx.sfx_lift_power, 0.65)
				spawn_wave2()
				queue_s2_dialogue("generatorRestored")
			var _fn2 = func(_a0 = null):
				s2_phase = "restore"
				if s2_marker:
					s2_marker.visible = true
				Dom.show_stage_msg("Repair aborted — %s/3 installed. Step away, then back onto the marker to carry on." % [Kit.s(s2_installed)], 3800.0)
			RepairMinigame.begin_repair_minigame({
				head = "GENERATOR", startIndex = s2_installed, onProgress = func(k = null): s2_installed = k,
				onSuccess = _fn1, onFail = _fn2,
			})
	if s2_phase == "done" and s2_gen_pos != null:
		Sfx.set_ambient_loop("s2_gen", Sfx.sfx_generator_hum, Sfx.proximity_vol(s2_gen_pos.x, s2_gen_pos.z, 260.0, 0.42))
	else:
		Sfx.stop_ambient_loop("s2_gen")
	if s2_marker_mat and s2_marker and s2_marker.visible:
		s2_marker_mat.opacity = 0.22 + 0.16 * (0.5 + 0.5 * sin(Kit.now() * 0.004))
	for cmp in s2_components:
		if cmp.get("marker") and cmp.get("marker").visible:
			cmp.mat.opacity = 0.24 + 0.18 * (0.5 + 0.5 * sin(Kit.now() * 0.005 + cmp.get("col")))
	if s2_lift_pos != null and Kit.hypot(px - s2_lift_pos.x, pz - s2_lift_pos.z) < s2.get("liftRange", NAN) and s2_phase != "done" and Kit.now() - s2_lift_t > 4200.0:
		s2_lift_t = Kit.now()
		if not s2_dialogue_seen.has("liftDead"):
			queue_s2_dialogue("liftDead")
		else:
			Dom.show_stage_msg("The elevator has no power — restore the generator first.", 2600.0)


func player_collide(pos = null, old_x = null, old_z = null, feet_y = null):
	Coll.slide_walk(stage2_walk, pos, old_x, old_z, St.player.get("radius"))
	resolve(pos, CampCommon.prop_clearance(), feet_y)
	Doors.resolve_doors(s2doors, pos, St.player.get("radius"), true)
	Barrels.resolve_barrel_block(pos, St.player.get("radius"))
	Crates.resolve_crate_block(pos, St.player.get("radius"))
	Coll.slide_walk(stage2_walk, pos, old_x, old_z, St.player.get("radius"))
	if pos.x >= S2.get("x0") + S2_LIFT.get("c0") * S2.get("CELL") and pos.x <= S2.get("x0") + (S2_LIFT.get("c1") + 1.0) * S2.get("CELL") and pos.z >= S2.get("z0") + S2_LIFT.get("r0") * S2.get("CELL") and pos.z <= S2.get("z0") + (S2_LIFT.get("r1") + 1.0) * S2.get("CELL") and s2_phase == "done":
		Transition.begin_stage_transition(SceneMan.stage_scene_for(3.0))


func ground_height(x = null, z = null, feet_y = null):
	return Coll.blockers_ground_height(x, z, feet_y, s2_blocker_idx.gather.call(x, z, 2.0, false))


func bullet_blocked(b = null):
	return b.get("mesh").position.y < S2.get("H", NAN) and s2_seg_hits_wall(b.get("px"), b.get("pz"), b.get("mesh").position.x, b.get("mesh").position.z) or Doors.door_clamp_shot(s2doors, b)


func blast_blocked(x0 = null, z0 = null, x1 = null, z1 = null, y = null):
	return Doors.door_blocks_shot(s2doors, x0, z0, x1, z1, y)


func grenade_collide(g = null, old_gx = null, old_gz = null):
	if not stage2_walk(g.get("mesh").position.x, g.get("mesh").position.z, Grenades.NADE_R):
		g.mesh.position.x = old_gx
		g.mesh.position.z = old_gz
		g.vx = -g.get("vx") * 0.45
		g.vz = -g.get("vz") * 0.45
	var _p1 := V3.of(g.mesh.position)
	resolve(_p1, Grenades.NADE_R, g.get("mesh").position.y - Grenades.NADE_R)
	g.mesh.position = _p1.v()
	if g.get("mesh").position.y > S2.get("H") - Grenades.NADE_R:
		g.mesh.position.y = S2.get("H") - Grenades.NADE_R
		if g.get("vy", NAN) > 0.0:
			g.vy = -g.get("vy") * 0.3


var _ai_cfg: Dictionary = {}
var _ai_doors = null
var _clamp_cfg: Dictionary = {}


static func _s2_los_door(x1 = null, z1 = null, x2 = null, z2 = null):
	return s2_los(x1, z1, x2, z2) and not Doors.door_blocks_shot(s2doors, x1, z1, x2, z2, 8.0)


static func _s2_door_block(pos = null, r = null):
	return Doors.resolve_doors(s2doors, pos, r)


func robot_ai(z = null, dt = null, step_ = null):
	if _ai_cfg.is_empty() or _ai_cfg.get("nav") != s2_nav or _ai_doors != s2doors:
		_ai_doors = s2doors
		_ai_cfg = {
			walkable = stage2_walk, resolve = resolve, nav = s2_nav,
			los = _s2_los_door, pathWalkable = Nav.door_extra("s2", s2doors), doorBlock = _s2_door_block,
		}
	return CampCommon.campaign_robot_ai(z, dt, step_, _ai_cfg)


func clamp_robot(z = null, old_x = null, old_z = null):
	if _clamp_cfg.is_empty():
		_clamp_cfg = {walkable = stage2_walk, resolve = resolve, doorBlock = _s2_door_block}
	CampCommon.campaign_clamp_robot(z, old_x, old_z, _clamp_cfg)


func clamp_drop_pos(x = null, z = null):
	return [x, z]


func hud_status():
	match s2_phase:
		"clear1":
			return "Destroy every robot to power the generator"
		"goGen":
			return "Find the generator and begin repairs"
		"collect":
			return "Recover the generator components in storage"
		"restore":
			return "Return to the generator and fit the components"
		"installing":
			return "Fit the generator components"
		_:
			return "Board the elevator"


func radar_landmarks(plot = null):
	var tx = null
	var tz = null
	var col = null
	if s2_phase == "collect":
		var best = null
		var bd = 1000000000.0
		for cmp in s2_components:
			if not cmp.get("got"):
				var d = Kit.hypot(cmp.get("mx") - Rig.camera.position.x, cmp.get("mz") - Rig.camera.position.z)
				if d < bd:
					bd = d
					best = cmp
		if best:
			tx = best.get("mx")
			tz = best.get("mz")
			col = "#39d0ff"
	elif s2_phase == "done":
		tx = s2_lift_pos.x
		tz = s2_lift_pos.z
		col = "#2eff6a"
	else:
		tx = s2_gen_pos.x
		tz = s2_gen_pos.z
		col = "#ff5040" if s2_phase == "clear1" else "#7fe3ff"
	if tx != null:
		plot.call(tx - Rig.camera.position.x, tz - Rig.camera.position.z, col, 5.0, true)
