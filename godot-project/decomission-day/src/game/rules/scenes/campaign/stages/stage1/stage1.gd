class_name GameStage1
extends "res://src/game/engine/scene_hooks.gd"

# port dari src/scenes/campaign/stages/stage1/index.js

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
const FuturisticSink = preload("res://src/game/engine/futuristic_sink.gd")
const FuturisticSofa = preload("res://src/game/engine/futuristic_sofa.gd")
const FuturisticStall = preload("res://src/game/rules/entities/futuristic_stall.gd")
const Geo = preload("res://src/game/engine/geo.gd")
const Grenades = preload("res://src/game/rules/entities/grenades.gd")
const Grp = preload("res://src/game/engine/grp.gd")
const HackMinigame = preload("res://src/game/rules/scenes/campaign/utility/hack_minigame.gd")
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
const SaveGame = preload("res://src/game/engine/save_game.gd")
const SceneMan = preload("res://src/game/rules/core/scene_man.gd")
const St = preload("res://src/game/rules/core/st.gd")
const Stairwell = preload("res://src/game/rules/scenes/campaign/utility/stairwell.gd")
const Tex = preload("res://src/game/engine/tex.gd")
const Transition = preload("res://src/game/rules/scenes/campaign/utility/transition.gd")
const V3 = preload("res://src/game/engine/v3.gd")
const WallFade = preload("res://src/game/engine/wall_fade.gd")
const WorldReg = preload("res://src/game/engine/world_reg.gd")

const S1_OCC := "campaign-1"

static var S1 = null
static var s1grid = null
static var S1_START = null
static var S1_FINISH = null
static var S1_COMP = null
static var S1_TERMINAL_BANK = null
static var S1_ACCESS = null
static var S1_RADIO_DIALOGUE = null
static var S1_MAP = null
static var S1_DOORS = null
static var S1_BREACHES = null
static var S1_BARRICADES = null
static var S1_FURNITURE = null
static var s1_bank_parts = null
static var s1_barricade_mix = null
static var s1_static_batch = null
static var s1doors = null
static var s1_walls = null
static var s1_world_root = null
static var s1comp_door = null
static var s1_lamps = null
static var s1_exit_sign = null
static var s1_exit_light = null
static var s1_exit_open = null
static var s1_hint_t = null
static var s1_lift_t = null
static var s1_phase = null
static var s1_comp_pos = null
static var s1_comp_armed = null
static var s1_hack_cd = null
static var s1_radio_index = null
static var s1_radio_t = null
static var s1_radio_chars = null
static var s1_lift_pos = null
static var s1_access_pos = null
static var s1_nac_door = null
static var s1_doors_freed = null
static var blockers = null
static var built = null
static var s1_blocker_idx = null
static var s1_nav = null
static var s1_access_marker = null
static var s1_comp_marker = null
static var S1_ROBOTS = null
static var S1_WAVE2 = null
static var S1_BARRELS = null
static var S1_CRATES = null
static var S1_HORDE_ANCHORS = null
static var stage1_scene = null


static func _boot():
	S1 = {
		G = 50.0, CELL = 2.0 * Cfg.CAMP_M, H = 22.0, x0 = 0.0 - 25.0 * 2.0 * Cfg.CAMP_M,
		z0 = -25.0 * 2.0 * Cfg.CAMP_M,
	}
	s1grid = null
	S1_START = {c = 4.0, r = 5.0}
	S1_FINISH = {c0 = 1.0, r0 = 1.0, c1 = 5.0, r1 = 3.0}
	S1_COMP = {c = 44.0, r = 43.0}
	S1_TERMINAL_BANK = {c = 48.0, r0 = 30.0, r1 = 38.0}
	S1_ACCESS = {c = 47.0, r = 34.0}
	S1_RADIO_DIALOGUE = Dlg.dialogue_list("campaign.stage1.radio")
	S1_MAP = [
		"##################################################",
		"#.......#....................#.........#.........#",
		"#.......#....................#.........#.........#",
		"#...................#........#...................#",
		"#...................#........#.........#.........#",
		"#.......#...........#........#.........#.........#",
		"#.......#...........#........#.........#.........#",
		"###..########...############.#.........#.........#",
		"#.......#............#.......#.........#.........#",
		"#.......#............#.......#.........#.........#",
		"#.......#............#.......#.........#.........#",
		"#............................#.........#.........#",
		"#............................#.........#.........#",
		"#.......#............#.......#.........#.........#",
		"#.......#............#.......#.........#.........#",
		"#.......#............#.......#.........#.........#",
		"#.......#............#.......#.........#.........#",
		"###..####......#.....###############..###..#######",
		"#.......#......#.....#.......#...................#",
		"#.......#......#.....#.......#...................#",
		"#.......#####..#..####.......#...................#",
		"#.......#......#.....#.......#...................#",
		"#.......#......#.....#.......#...................#",
		"#.......#......#.................................#",
		"#..............#.................................#",
		"#..............#.....#.......#...................#",
		"#.......#......#.....#.......#...................#",
		"#.......#......#.....#.......#...................#",
		"#.......#......#.....#.......#...................#",
		"#################################..###############",
		"#......................................#.........#",
		"#................................................#",
		"#................................................#",
		"#......................................#.........#",
		"#......................................#.........#",
		"#......................................#.........#",
		"#......................................#.........#",
		"#......................................#.........#",
		"#......................................#.........#",
		"###..#############################################",
		"#......................................#.........#",
		"#......................................#.........#",
		"#......................................#.........#",
		"#................................................#",
		"#................................................#",
		"#................................................#",
		"#......................................#.........#",
		"#......................................#.........#",
		"#......................................#.........#",
		"##################################################",
	]
	S1_DOORS = [
		{c0 = 20.0, r0 = 1.0, c1 = 20.0, r1 = 2.0, dir = "ew"},
		{c0 = 8.0, r0 = 3.0, c1 = 8.0, r1 = 4.0, dir = "ew"},
		{c0 = 3.0, r0 = 7.0, c1 = 4.0, r1 = 7.0, dir = "ns", broken = true},
		{c0 = 13.0, r0 = 7.0, c1 = 15.0, r1 = 7.0, dir = "ns", broken = true},
		{c0 = 8.0, r0 = 11.0, c1 = 8.0, r1 = 12.0, dir = "ew"},
		{c0 = 21.0, r0 = 11.0, c1 = 21.0, r1 = 12.0, dir = "ew"},
		{c0 = 3.0, r0 = 17.0, c1 = 4.0, r1 = 17.0, dir = "ns"},
		{c0 = 36.0, r0 = 17.0, c1 = 37.0, r1 = 17.0, dir = "ns"},
		{c0 = 41.0, r0 = 17.0, c1 = 42.0, r1 = 17.0, dir = "ns"},
		{c0 = 13.0, r0 = 20.0, c1 = 14.0, r1 = 20.0, dir = "ns"},
		{c0 = 16.0, r0 = 20.0, c1 = 17.0, r1 = 20.0, dir = "ns"},
		{c0 = 21.0, r0 = 23.0, c1 = 21.0, r1 = 24.0, dir = "ew"},
		{c0 = 29.0, r0 = 23.0, c1 = 29.0, r1 = 24.0, dir = "ew"},
		{c0 = 8.0, r0 = 24.0, c1 = 8.0, r1 = 25.0, dir = "ew"},
		{c0 = 33.0, r0 = 29.0, c1 = 34.0, r1 = 29.0, dir = "ns"},
		{c0 = 39.0, r0 = 31.0, c1 = 39.0, r1 = 32.0, dir = "ew"},
		{c0 = 3.0, r0 = 39.0, c1 = 4.0, r1 = 39.0, dir = "ns"},
		{c0 = 39.0, r0 = 43.0, c1 = 39.0, r1 = 45.0, dir = "ew", locked = true},
	]
	S1_BREACHES = [[39.0, 3.0, "ew"], [28.0, 7.0, "ns"]]
	S1_BARRICADES = []
	for c in range(9, 21):
		S1_BARRICADES.append([c, 13.0])
	for r in range(18, 25):
		S1_BARRICADES.append([39.0, r])
	for c in range(30, 40):
		S1_BARRICADES.append([c, 25.0])
	S1_FURNITURE = [
		["cupboard", 7.0, 5.0, 6.0, 15.0, 20.0], ["bench", 5.0, 6.0, 16.0, 6.0, 6.0],
		["cupboard", 17.0, 1.0, 34.0, 15.0, 8.0], ["planter", 10.0, 1.0, 8.0, 11.0, 8.0],
		["console", 19.0, 5.0, 10.0, 7.0, 12.0], ["cupboard", 28.0, 3.0, 6.0, 15.0, 26.0],
		["planter", 22.0, 5.0, 8.0, 11.0, 8.0], ["bench", 24.0, 6.0, 20.0, 6.0, 7.0],
		["cupboard", 30.0, 5.0, 6.0, 15.0, 30.0], ["desk", 35.0, 9.0, 22.0, 7.0, 12.0],
		["box", 33.0, 15.0, 14.0, 9.0, 14.0], ["cupboard", 40.0, 8.0, 6.0, 15.0, 30.0],
		["meeting", 45.0, 14.0, 34.0, 7.0, 20.0], ["planter", 41.0, 8.0, 8.0, 11.0, 8.0],
		["cupboard", 1.0, 12.0, 6.0, 15.0, 30.0], ["sofa", 6.0, 15.0, 18.0, 6.0, 14.0],
		["planter", 1.0, 9.0, 8.0, 11.0, 8.0], ["cupboard", 20.0, 16.0, 6.0, 15.0, 30.0],
		["desk", 12.0, 15.0, 22.0, 7.0, 12.0], ["box", 15.0, 9.0, 14.0, 9.0, 14.0],
		["bench", 12.0, 18.0, 18.0, 6.0, 7.0], ["stall", 26.0, 14.0, 2.0, 15.0, 20.0],
		["sink", 22.0, 13.0, 10.0, 8.0, 4.0], ["cupboard", 1.0, 23.0, 6.0, 15.0, 26.0],
		["desk", 6.0, 22.0, 20.0, 7.0, 12.0], ["planter", 2.0, 27.0, 8.0, 11.0, 8.0],
		["cupboard", 22.0, 21.0, 6.0, 15.0, 26.0], ["meeting", 25.0, 27.0, 34.0, 7.0, 18.0],
		["box", 28.0, 19.0, 12.0, 9.0, 12.0], ["cupboard", 30.0, 21.0, 6.0, 15.0, 34.0],
		["desk", 41.0, 22.0, 22.0, 7.0, 12.0], ["box", 35.0, 19.0, 14.0, 9.0, 14.0],
		["planter", 47.0, 19.0, 8.0, 11.0, 8.0], ["sofa", 46.0, 24.0, 18.0, 6.0, 14.0],
		["cupboard", 9.0, 27.0, 6.0, 15.0, 20.0], ["box", 13.0, 22.0, 12.0, 9.0, 12.0],
		["cupboard", 16.0, 26.0, 6.0, 15.0, 20.0], ["desk", 17.0, 22.0, 18.0, 7.0, 10.0],
		["cupboard", 1.0, 33.0, 6.0, 15.0, 40.0], ["meeting", 26.0, 36.0, 40.0, 7.0, 20.0],
		["box", 12.0, 31.0, 14.0, 9.0, 14.0], ["box", 34.0, 36.0, 14.0, 9.0, 14.0],
		["planter", 36.0, 31.0, 8.0, 11.0, 8.0], ["sofa", 2.0, 35.0, 18.0, 6.0, 14.0],
		["box", 41.0, 36.0, 14.0, 9.0, 14.0], ["cupboard", 1.0, 44.0, 6.0, 15.0, 36.0],
		["box", 24.0, 41.0, 14.0, 9.0, 14.0], ["box", 31.0, 47.0, 14.0, 9.0, 14.0],
		["bench", 20.0, 45.0, 20.0, 6.0, 7.0], ["cupboard", 41.0, 45.0, 6.0, 15.0, 24.0],
		["box", 46.0, 47.0, 12.0, 9.0, 12.0], ["bench", 1.0, 4.0, 7.0, 6.0, 18.0],
		["console", 18.0, 6.0, 16.0, 7.0, 8.0], ["planter", 12.0, 1.0, 8.0, 11.0, 8.0],
		["bench", 16.0, 2.0, 18.0, 6.0, 7.0], ["planter", 21.0, 6.0, 8.0, 11.0, 8.0],
		["bench", 26.0, 6.0, 18.0, 6.0, 7.0], ["box", 30.0, 1.0, 14.0, 9.0, 14.0],
		["cupboard", 37.0, 1.0, 20.0, 15.0, 6.0], ["box", 30.0, 15.0, 14.0, 9.0, 14.0],
		["bench", 33.0, 1.0, 18.0, 6.0, 7.0], ["planter", 33.0, 16.0, 8.0, 11.0, 8.0],
		["desk", 41.0, 1.0, 22.0, 7.0, 12.0], ["cupboard", 47.0, 16.0, 20.0, 15.0, 6.0],
		["planter", 48.0, 2.0, 8.0, 11.0, 8.0], ["console", 44.0, 1.0, 16.0, 7.0, 8.0],
		["box", 40.0, 14.0, 14.0, 9.0, 14.0], ["desk", 2.0, 14.0, 22.0, 7.0, 12.0],
		["cupboard", 5.0, 13.0, 20.0, 15.0, 6.0], ["desk", 10.0, 8.0, 22.0, 7.0, 12.0],
		["cupboard", 16.0, 17.0, 6.0, 15.0, 20.0], ["box", 17.0, 10.0, 14.0, 9.0, 14.0],
		["planter", 11.0, 11.0, 8.0, 11.0, 8.0], ["bench", 13.0, 17.0, 18.0, 6.0, 7.0],
		["stall", 22.0, 8.0, 10.0, 15.0, 2.0], ["sink", 26.0, 8.0, 10.0, 8.0, 4.0],
		["stall", 22.0, 16.0, 10.0, 15.0, 2.0], ["desk", 6.0, 20.0, 22.0, 7.0, 12.0],
		["cupboard", 2.0, 26.0, 20.0, 15.0, 6.0], ["box", 2.0, 21.0, 14.0, 9.0, 14.0],
		["planter", 6.0, 25.0, 8.0, 11.0, 8.0], ["desk", 23.0, 18.0, 22.0, 7.0, 12.0],
		["cupboard", 27.0, 18.0, 20.0, 15.0, 6.0], ["planter", 27.0, 28.0, 8.0, 11.0, 8.0],
		["desk", 31.0, 18.0, 22.0, 7.0, 12.0], ["cupboard", 47.0, 18.0, 20.0, 15.0, 6.0],
		["box", 47.0, 21.0, 14.0, 9.0, 14.0], ["sofa", 47.0, 25.0, 18.0, 6.0, 14.0],
		["planter", 32.0, 26.0, 8.0, 11.0, 8.0], ["desk", 32.0, 22.0, 22.0, 7.0, 12.0],
		["bench", 44.0, 27.0, 18.0, 6.0, 7.0], ["desk", 13.0, 27.0, 22.0, 7.0, 12.0],
		["cupboard", 13.0, 23.0, 20.0, 15.0, 6.0], ["cupboard", 17.0, 28.0, 20.0, 15.0, 6.0],
		["desk", 17.0, 23.0, 22.0, 7.0, 12.0], ["desk", 5.0, 30.0, 22.0, 7.0, 12.0],
		["cupboard", 34.0, 38.0, 20.0, 15.0, 6.0], ["box", 8.0, 30.0, 14.0, 9.0, 14.0],
		["sofa", 30.0, 30.0, 18.0, 6.0, 14.0], ["planter", 9.0, 38.0, 8.0, 11.0, 8.0],
		["meeting", 37.0, 35.0, 34.0, 7.0, 18.0], ["bench", 36.0, 32.0, 18.0, 6.0, 7.0],
		["desk", 3.0, 36.0, 22.0, 7.0, 12.0], ["box", 3.0, 33.0, 14.0, 9.0, 14.0],
		["desk", 45.0, 30.0, 22.0, 7.0, 12.0], ["cupboard", 40.0, 37.0, 6.0, 15.0, 20.0],
		["box", 42.0, 30.0, 14.0, 9.0, 14.0], ["box", 1.0, 47.0, 14.0, 9.0, 14.0],
		["cupboard", 37.0, 40.0, 20.0, 15.0, 6.0], ["planter", 37.0, 48.0, 8.0, 11.0, 8.0],
		["box", 34.0, 40.0, 14.0, 9.0, 14.0], ["bench", 34.0, 48.0, 18.0, 6.0, 7.0],
		["box", 7.0, 40.0, 14.0, 9.0, 14.0], ["console", 48.0, 41.0, 8.0, 7.0, 16.0],
		["box", 43.0, 40.0, 14.0, 9.0, 14.0], ["planter", 2.0, 4.0, 8.0, 11.0, 8.0],
		["cupboard", 31.0, 16.0, 20.0, 15.0, 6.0], ["box", 30.0, 7.0, 14.0, 9.0, 14.0],
		["desk", 36.0, 3.0, 22.0, 7.0, 12.0], ["box", 37.0, 14.0, 14.0, 9.0, 14.0],
		["cupboard", 48.0, 15.0, 6.0, 15.0, 20.0], ["box", 40.0, 5.0, 14.0, 9.0, 14.0],
		["bench", 48.0, 5.0, 7.0, 6.0, 18.0], ["desk", 42.0, 2.0, 22.0, 7.0, 12.0],
		["box", 2.0, 11.0, 14.0, 9.0, 14.0], ["cupboard", 14.0, 17.0, 6.0, 15.0, 20.0],
		["sofa", 18.0, 17.0, 18.0, 6.0, 14.0], ["box", 18.0, 11.0, 14.0, 9.0, 14.0],
		["desk", 15.0, 10.0, 22.0, 7.0, 12.0], ["stall", 28.0, 16.0, 10.0, 15.0, 2.0],
		["sink", 23.0, 8.0, 10.0, 8.0, 4.0], ["sofa", 2.0, 24.0, 18.0, 6.0, 14.0],
		["box", 6.0, 23.0, 14.0, 9.0, 14.0], ["box", 22.0, 19.0, 14.0, 9.0, 14.0],
		["bench", 28.0, 27.0, 7.0, 6.0, 18.0], ["cupboard", 48.0, 19.0, 6.0, 15.0, 20.0],
		["box", 30.0, 27.0, 14.0, 9.0, 14.0], ["desk", 33.0, 18.0, 22.0, 7.0, 12.0],
		["planter", 45.0, 18.0, 8.0, 11.0, 8.0], ["box", 47.0, 22.0, 14.0, 9.0, 14.0],
		["box", 11.0, 28.0, 14.0, 9.0, 14.0], ["planter", 9.0, 21.0, 8.0, 11.0, 8.0],
		["box", 16.0, 24.0, 14.0, 9.0, 14.0], ["cupboard", 38.0, 37.0, 6.0, 15.0, 20.0],
		["box", 1.0, 36.0, 14.0, 9.0, 14.0], ["desk", 10.0, 30.0, 22.0, 7.0, 12.0],
		["planter", 29.0, 30.0, 8.0, 11.0, 8.0], ["box", 14.0, 30.0, 14.0, 9.0, 14.0],
		["bench", 14.0, 38.0, 18.0, 6.0, 7.0], ["sofa", 24.0, 30.0, 18.0, 6.0, 14.0],
		["box", 20.0, 30.0, 14.0, 9.0, 14.0], ["planter", 46.0, 38.0, 8.0, 11.0, 8.0],
		["box", 43.0, 30.0, 14.0, 9.0, 14.0], ["bench", 40.0, 35.0, 7.0, 6.0, 18.0],
		["box", 35.0, 40.0, 14.0, 9.0, 14.0], ["planter", 35.0, 48.0, 8.0, 11.0, 8.0],
		["box", 8.0, 40.0, 14.0, 9.0, 14.0], ["bench", 31.0, 40.0, 18.0, 6.0, 7.0],
		["box", 27.0, 40.0, 14.0, 9.0, 14.0], ["cupboard", 27.0, 48.0, 20.0, 15.0, 6.0],
		["planter", 48.0, 47.0, 8.0, 11.0, 8.0], ["box", 29.0, 40.0, 14.0, 9.0, 14.0],
		["cupboard", 29.0, 48.0, 20.0, 15.0, 6.0], ["planter", 25.0, 40.0, 8.0, 11.0, 8.0],
		["box", 18.0, 40.0, 14.0, 9.0, 14.0], ["bench", 21.0, 48.0, 18.0, 6.0, 7.0],
		["sofa", 2.0, 46.0, 18.0, 6.0, 14.0], ["box", 36.0, 47.0, 14.0, 9.0, 14.0],
	]
	s1_bank_parts = []
	s1_barricade_mix = []
	s1_static_batch = []
	s1doors = null
	s1_walls = null
	s1_world_root = null
	s1comp_door = null
	s1_lamps = []
	s1_exit_sign = null
	s1_exit_light = null
	s1_exit_open = false
	s1_hint_t = 0.0
	s1_lift_t = 0.0
	s1_phase = "access"
	s1_comp_pos = null
	s1_comp_armed = true
	s1_hack_cd = 0.0
	s1_radio_index = -1.0
	s1_radio_t = 0.0
	s1_radio_chars = 0.0
	s1_lift_pos = null
	s1_access_pos = null
	s1_nac_door = null
	s1_doors_freed = 0.0
	blockers = []
	built = false
	s1_blocker_idx = Coll.make_blocker_index(blockers, {cell = S1.get("CELL"), x0 = S1.get("x0"), z0 = S1.get("z0")})
	s1_nav = null
	s1_access_marker = null
	s1_comp_marker = null
	S1_ROBOTS = [
		[11.0, 4.0, 3.0], [23.0, 4.0, 3.0], [34.0, 12.0, 3.0], [44.0, 5.0, 2.0], [44.0, 12.0, 2.0],
		[4.0, 11.0, 3.0], [13.0, 11.0, 3.0], [16.0, 14.0, 2.0], [25.0, 11.0, 2.0], [4.0, 20.0, 2.0],
		[4.0, 25.0, 2.0], [25.0, 20.0, 2.0], [25.0, 25.0, 2.0], [34.0, 22.0, 3.0], [44.0, 24.0, 2.0],
		[11.0, 26.0, 3.0], [18.0, 26.0, 3.0], [10.0, 34.0, 2.0], [20.0, 34.0, 2.0], [30.0, 34.0, 2.0],
		[44.0, 34.0, 2.0],
	]
	S1_WAVE2 = [
		["C", 4.0, 41.0], ["C", 4.0, 45.0], ["C", 8.0, 46.0], ["C", 12.0, 41.0], ["C", 12.0, 45.0],
		["C", 16.0, 42.0], ["C", 16.0, 46.0], ["C", 6.0, 43.0], ["C", 14.0, 43.0], ["C", 10.0, 41.0],
		["C", 3.0, 43.0], ["C", 10.0, 47.0], ["C", 17.0, 44.0], ["C", 13.0, 47.0], ["C", 5.0, 47.0],
		["C", 9.0, 44.0], ["C", 15.0, 41.0], ["C", 17.0, 47.0], ["C", 11.0, 43.0], ["C", 8.0, 42.0],
	]
	S1_BARRELS = [[18.0, 31.0], [26.0, 31.0], [24.0, 44.0], [31.0, 45.0], [40.0, 22.0]]
	S1_CRATES = [
		[6.0, 5.0], [10.0, 5.0], [18.0, 2.0], [14.0, 1.0], [26.0, 5.0], [27.0, 1.0], [34.0, 9.0],
		[34.0, 14.0], [31.0, 1.0], [30.0, 14.0], [42.0, 14.0], [46.0, 2.0], [48.0, 3.0], [40.0, 13.0],
		[6.0, 9.0], [7.0, 16.0], [11.0, 17.0], [19.0, 9.0], [20.0, 19.0], [11.0, 10.0], [26.0, 15.0],
		[27.0, 8.0], [6.0, 27.0], [7.0, 18.0], [1.0, 28.0], [23.0, 27.0], [28.0, 20.0], [31.0, 20.0],
		[46.0, 27.0], [48.0, 28.0], [48.0, 22.0], [43.0, 28.0], [10.0, 22.0], [10.0, 28.0], [19.0, 22.0],
		[20.0, 28.0], [3.0, 31.0], [36.0, 37.0], [1.0, 30.0], [7.0, 38.0], [32.0, 38.0], [28.0, 30.0],
		[46.0, 36.0], [44.0, 37.0], [30.0, 42.0], [5.0, 47.0], [1.0, 42.0], [2.0, 48.0], [33.0, 40.0],
		[41.0, 41.0], [46.0, 40.0],
	]
	S1_HORDE_ANCHORS = [[4.0, 41.0], [16.0, 41.0], [4.0, 47.0], [16.0, 47.0], [10.0, 44.0]]
	stage1_scene = GameStage1.new()


func _init():
	_hk = {id = true, lights_key = true, enter = true, exit = true, restart_scene = true, cheat_skip_to_stage = true, award_kill = true, update_mode = true, player_collide = true, ground_height = true, bullet_blocked = true, blast_blocked = true, grenade_collide = true, robot_ai = true, clamp_robot = true, clamp_drop_pos = true, hud_status = true, radar_landmarks = true}


static func s1_cell(c = null, r = null):
	return {x = S1.get("x0") + (c + 0.5) * S1.get("CELL"), z = S1.get("z0") + (r + 0.5) * S1.get("CELL")}


static func build_s1_grid():
	s1grid = S1_MAP.map(func(row): return Kit.list(row).duplicate().map(func(ch): return 1.0 if ch == "#" else 0.0))


static func s1_wall(c, r):
	var g_sz: int = int(S1["G"])
	var ci: int = int(c)
	var ri: int = int(r)
	return ci < 0 or ri < 0 or ci >= g_sz or ri >= g_sz or s1grid[ri][ci] == 1.0


static func stage1_walk(x = null, z = null, r = null):
	if s1grid == null:
		return false
	var fx: float = float(x); var fz: float = float(z); var fr: float = float(r)
	var x0: float = float(S1["x0"]); var z0: float = float(S1["z0"])
	var inv_cell: float = 1.0 / float(S1["CELL"])
	var g_sz: int = int(S1["G"])
	var c0: int = floori((fx - fr - x0) * inv_cell)
	var c1: int = floori((fx + fr - x0) * inv_cell)
	var r0: int = floori((fz - fr - z0) * inv_cell)
	var r1: int = floori((fz + fr - z0) * inv_cell)
	if c0 < 0 or r0 < 0 or c1 >= g_sz or r1 >= g_sz:
		return false
	for rr in range(r0, r1 + 1):
		var row: Array = s1grid[rr]
		for cc in range(c0, c1 + 1):
			if row[cc] == 1.0:
				return false
	return true


static func s1_los(x1, z1, x2, z2):
	if s1grid == null:
		return true
	var fx1: float = float(x1); var fz1: float = float(z1)
	var dx: float = float(x2) - fx1
	var dz: float = float(z2) - fz1
	var cell: float = float(S1["CELL"])
	var inv_cell: float = 1.0 / cell
	var x0: float = float(S1["x0"]); var z0: float = float(S1["z0"])
	var g_sz: int = int(S1["G"])
	var steps: int = maxi(1, ceili(sqrt(dx * dx + dz * dz) / (cell * 0.5)))
	var inv_s := 1.0 / float(steps)
	for i in range(1, steps):
		var t := float(i) * inv_s
		var c := floori((fx1 + dx * t - x0) * inv_cell)
		var r := floori((fz1 + dz * t - z0) * inv_cell)
		if c < 0 or r < 0 or c >= g_sz or r >= g_sz or s1grid[r][c] == 1.0:
			return false
	return true


static func s1_seg_hits_wall(x1, z1, x2, z2):
	var dist = Kit.hypot(x2 - x1, z2 - z1)
	var steps = maxf(1.0, ceilf(dist / 7.0))
	for i in range(1, Kit.count(steps, true)):
		var t = i / steps
		var c = floorf((x1 + (x2 - x1) * t - S1.get("x0")) / S1.get("CELL"))
		var r = floorf((z1 + (z2 - z1) * t - S1.get("z0")) / S1.get("CELL"))
		if s1_wall(c, r):
			return true
	return false


static func resolve(pos = null, radius = null, feet_y = null):
	return Coll.resolve_blockers(pos, radius, feet_y, s1_blocker_idx.gather.call(pos.x, pos.z, radius))


static func campaign_world_build_steps():
	return [["Stage 1", func(): return ensure_world()]]


static func ensure_world():
	if built:
		return
	built = true
	build_world()


static func build_world():
	Tex.ground_mode("s1", "indoor")
	Occlusion.clear_stage_occluders(S1_OCC)
	build_s1_grid()
	var size = S1.get("G") * S1.get("CELL")
	var cx = S1.get("x0") + size / 2.0
	var cz = S1.get("z0") + size / 2.0
	s1_world_root = Grp.new()
	s1_world_root.name = "campaign-stage1-floor2"
	Rig.scene.add(s1_world_root)
	var floor_ = Msh.new(Geo.plane(size, size), Interior.build_interior_floor_mat(S1.get("G"), S1.get("G")))
	floor_.rotation.x = -PI / 2.0
	floor_.position = Vector3(cx, 0.01, cz)
	floor_.receive_shadow = true
	s1_world_root.add(floor_)
	Cityscape.build_campaign_cityscape(cx, cz, size / 2.0, size / 2.0, {parent = s1_world_root})
	var _fn1 = func(g = null, w = null, h = null):
		g.fillStyle = "#2a2723"
		g.fillRect.call(0.0, 0.0, w, h)
		Tex.speckle(g, w, h, ["#24211c", "#312d27", "#1d1b17"], 120.0, 1.0, 4.0)
		g.strokeStyle = "rgba(12,11,9,0.7)"
		g.lineWidth = 2.0
		g.beginPath.call()
		g.move_to(0.0, 0.0)
		g.line_to(w, 0.0)
		g.move_to(0.0, 0.0)
		g.line_to(0.0, h)
		g.stroke.call()
	var ceil_tex = Tex.make_texture(128.0, 128.0, _fn1, S1.get("G"), S1.get("G"))
	var ceil_ = Msh.new(Geo.plane(size, size), Mtl.lambert({map = ceil_tex}))
	ceil_.rotation.x = PI / 2.0
	ceil_.position = Vector3(cx, S1.get("H"), cz)
	ceil_.visible = false
	s1_world_root.add(ceil_)
	var wall_cells = []
	for r in Kit.count(S1.get("G")):
		for c in Kit.count(S1.get("G")):
			if s1grid[r][c] != 1.0:
				continue
			var near_floor = false
			var dr = -1.0
			while dr <= 1.0 and not near_floor:
				var dc = -1.0
				while dc <= 1.0 and not near_floor:
					if not s1_wall(c + dc, r + dr):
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
			return Kit.merge([{c = c, r = r}, s1_cell(c, r)])
		var _fn3 = func(_a0 = null, _a1 = null):
			_c = Kit.offset_hsl(Kit.hex(0xffffff), 0.0, 0.0, Mth.rand(-0.06, 0.04))
			return _c
		s1_walls = WallFade.build_fadeable_walls({
			key = S1_OCC, parent = s1_world_root, cells = wall_cells.map(_fn2), cell = S1.get("CELL"),
			wallH = S1.get("H"), bodyMat = Interior.build_interior_wall_mat(), colorAt = _fn3,
		})
	s1doors = Doors.build_stage_doors(S1_DOORS, s1_cell, S1.get("CELL"), S1.get("H"), s1_world_root)
	s1comp_door = Kit.or_(Kit.find(s1doors, func(d): return (not d.get("broken") if d.get("locked") else false)), null)
	s1_nac_door = s1comp_door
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
		var p = s1_cell(c, r)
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
		var p = s1_cell(c, r)
		put_model.call(FuturisticMeetingTable.build_futuristic_meeting_table_mesh(sx, sy, sz), p.x + dx, p.z + dz, sx, sy, sz, true)
	var cupboard_model = func(c = null, r = null, sx = null, sy = null, sz = null, dx = 0.0, dz = 0.0, standable = true):
		if dx == null:
			dx = 0.0
		if dz == null:
			dz = 0.0
		if standable == null:
			standable = true
		var p = s1_cell(c, r)
		var x = p.x + dx
		var z = p.z + dz
		blockers.append({
			x = x, z = z, hx = sx / 2.0, hz = sz / 2.0, axx = 1.0, axz = 0.0, azx = 0.0, azz = 1.0,
			rad = Kit.hypot(sx / 2.0, sz / 2.0), top = sy, standable = standable,
		})
		var along = sx >= sz
		var long_len = sx if along else sz
		var short_len = sz if along else sx
		var n = maxf(1.0, minf(5.0, floorf(float(long_len) / short_len + 0.5)))
		var unit = long_len / n
		for i in Kit.count(n):
			var off = -long_len / 2.0 + unit * (i + 0.5)
			var cab = FuturisticCupboard.build_futuristic_cupboard_mesh(unit if along else short_len, sy, short_len if along else unit)
			cab.position = Vector3(x + off if along else x, 0.0, z if along else z + off)
			static_props.append(cab)
	var prop_model = func(build, c, r, sx, sy, sz, dx = 0.0, dz = 0.0, standable = true):
		var p = s1_cell(c, r)
		put_model.call(build.call(sx, sy, sz), p.x + dx, p.z + dz, sx, sy, sz, standable)
	var monitor_model = func(c, r, sx, sy, sz, dx, dz, top):
		var p = s1_cell(c, r)
		var m = FuturisticConsole.build_futuristic_console_mesh(sx, sy, sz)
		m.position = Vector3(p.x + dx, top, p.z + dz)
		static_props.append(m)
	meeting_model.call(13.0, 3.0, 70.0, 7.0, 26.0)
	meeting_model.call(24.0, 3.0, 56.0, 7.0, 26.0)
	cupboard_model.call(34.0, 2.0, 60.0, 15.0, 8.0)
	cupboard_model.call(31.0, 12.0, 8.0, 15.0, 44.0)
	cupboard_model.call(37.0, 12.0, 8.0, 15.0, 44.0)
	desk_model.call(43.0, 4.0, 26.0, 7.0, 12.0)
	desk_model.call(45.0, 11.0, 26.0, 7.0, 12.0)
	cupboard_model.call(47.0, 7.0, 8.0, 16.0, 28.0)
	monitor_model.call(43.0, 4.0, 6.0, 4.0, 1.5, 0.0, -3.0, 7.0)
	desk_model.call(3.0, 10.0, 24.0, 7.0, 12.0)
	desk_model.call(4.0, 14.0, 22.0, 7.0, 12.0)
	monitor_model.call(3.0, 10.0, 6.0, 4.0, 1.5, 0.0, -3.0, 7.0)
	desk_model.call(13.0, 10.0, 24.0, 7.0, 12.0)
	desk_model.call(17.0, 15.0, 24.0, 7.0, 12.0)
	cupboard_model.call(18.0, 9.0, 8.0, 15.0, 20.0)
	prop_model.call(FuturisticStall.build_futuristic_stall_mesh, 24.0, 11.0, 2.0, 15.0, 56.0)
	prop_model.call(FuturisticSink.build_futuristic_sink_mesh, 27.0, 10.0, 10.0, 8.0, 4.0)
	prop_model.call(FuturisticSofa.build_futuristic_sofa_mesh, 3.0, 20.0, 20.0, 6.0, 18.0)
	desk_model.call(4.0, 25.0, 16.0, 7.0, 12.0)
	desk_model.call(25.0, 20.0, 24.0, 7.0, 12.0)
	cupboard_model.call(27.0, 25.0, 8.0, 16.0, 28.0)
	desk_model.call(33.0, 20.0, 24.0, 7.0, 12.0)
	desk_model.call(44.0, 20.0, 24.0, 7.0, 12.0)
	meeting_model.call(35.0, 23.0, 42.0, 7.0, 26.0)
	desk_model.call(11.0, 24.0, 22.0, 7.0, 12.0)
	cupboard_model.call(18.0, 24.0, 8.0, 15.0, 20.0)
	desk_model.call(6.0, 33.0, 24.0, 7.0, 12.0)
	desk_model.call(14.0, 33.0, 24.0, 7.0, 12.0)
	desk_model.call(22.0, 33.0, 24.0, 7.0, 12.0)
	desk_model.call(30.0, 33.0, 24.0, 7.0, 12.0)
	meeting_model.call(10.0, 36.0, 56.0, 7.0, 26.0)
	desk_model.call(44.0, 33.0, 24.0, 7.0, 12.0)
	prop_model.call(FuturisticCrate.build_futuristic_crate_mesh, 8.0, 42.0, 16.0, 9.0, 16.0)
	prop_model.call(FuturisticCrate.build_futuristic_crate_mesh, 14.0, 46.0, 16.0, 9.0, 16.0)
	var furn = {
		desk = desk_model, meeting = meeting_model, cupboard = cupboard_model,
		box = func(c = null, r = null, sx = null, sy = null, sz = null): return prop_model.call(FuturisticCrate.build_futuristic_crate_mesh, c, r, sx, sy, sz),
		sofa = func(c = null, r = null, sx = null, sy = null, sz = null): return prop_model.call(FuturisticSofa.build_futuristic_sofa_mesh, c, r, sx, sy, sz),
		bench = func(c = null, r = null, sx = null, sy = null, sz = null): return prop_model.call(FuturisticBench.build_futuristic_bench_mesh, c, r, sx, sy, sz),
		planter = func(c = null, r = null, sx = null, sy = null, sz = null): return prop_model.call(FuturisticPlanter.build_futuristic_planter_mesh, c, r, sx, sy, sz),
		console = func(c = null, r = null, sx = null, sy = null, sz = null): return prop_model.call(FuturisticConsole.build_futuristic_console_mesh, c, r, sx, sy, sz),
		stall = func(c = null, r = null, sx = null, sy = null, sz = null): return prop_model.call(FuturisticStall.build_futuristic_stall_mesh, c, r, sx, sy, sz),
		sink = func(c = null, r = null, sx = null, sy = null, sz = null): return prop_model.call(FuturisticSink.build_futuristic_sink_mesh, c, r, sx, sy, sz),
	}
	for _e1 in S1_FURNITURE:
		var kind = _e1[0]
		var c = _e1[1]
		var r = _e1[2]
		var sx = _e1[3]
		var sy = Kit.at(_e1, 4)
		var sz = Kit.at(_e1, 5)
		furn[kind].call(c, r, sx, sy, sz)
	s1_barricade_mix = []
	for i in S1_BARRICADES.size():
		var _d1 = S1_BARRICADES[i]
		var c = _d1[0]
		var r = _d1[1]
		var p = s1_cell(c, r)
		blockers.append(Barricade.barricade_blocker(p.x, p.z, S1.get("CELL")))
		s1_barricade_mix.append(Kit.merge([{c = c, r = r}, Barricade.build_furniture_pile(static_props, p.x, p.z, i, func(g = null): return Occlusion.weld_occluder(S1_OCC, s1_world_root, g, {x = p.x, z = p.z, radius = S1.get("CELL") / 2.0 + 2.0, top = Barricade.BARRICADE_TOP}))]))
	for _e1 in S1_BREACHES:
		var c = _e1[0]
		var r = _e1[1]
		var dir = _e1[2]
		var p = s1_cell(c, r)
		Barricade.build_wall_breach(static_props, p.x, p.z, dir, S1.get("CELL"), S1.get("H"))
	if true:
		var b0 = s1_cell(S1_TERMINAL_BANK.get("c"), S1_TERMINAL_BANK.get("r0"))
		var b1 = s1_cell(S1_TERMINAL_BANK.get("c"), S1_TERMINAL_BANK.get("r1"))
		var bank_z = (b0.z + b1.z) / 2.0
		var bank_len = (S1_TERMINAL_BANK.get("r1") - S1_TERMINAL_BANK.get("r0") + 1.0) * S1.get("CELL")
		var bank_h = 16.0
		var body_dx = 1.7
		var body_d = 9.6
		var face = body_dx - body_d / 2.0
		blockers.append({
			x = b0.x, z = bank_z, hx = S1.get("CELL") / 2.0, hz = bank_len / 2.0, axx = 1.0, axz = 0.0,
			azx = 0.0, azz = 1.0, rad = Kit.hypot(S1.get("CELL") / 2.0, bank_len / 2.0), top = bank_h,
			standable = false,
		})
		var case_mat = Mtl.lambert({color = Palette.PAL.gunmetal})
		var trim_mat = Mtl.lambert({color = Palette.PAL.ink})
		var steel_mat = Mtl.lambert({color = Palette.PAL.steel})
		var bay_mat = Mtl.lambert({color = Palette.PAL.panel})
		var glass_mat = Mtl.lambert({color = Palette.PAL.screenBg})
		var lit_mat = Mtl.lambert({color = Palette.PAL.tech, emissive = Palette.PAL.tech, emissiveIntensity = 0.75})
		var led_mat = Mtl.lambert({color = Palette.PAL.amber, emissive = Palette.PAL.amber, emissiveIntensity = 0.7})
		var idle_mat = Mtl.lambert({color = Palette.PAL.techDim})
		s1_bank_parts = []
		var box = func(mat, sx, sy, sz, x, y, z):
			var m = Msh.new(Geo.box(sx, sy, sz), mat)
			m.position = Vector3(x, y, z)
			static_props.append(m)
			s1_bank_parts.append(m)
			return m
		var r = S1_TERMINAL_BANK.get("r0")
		while r <= S1_TERMINAL_BANK.get("r1", NAN):
			var q = s1_cell(S1_TERMINAL_BANK.get("c"), r)
			var operator = r == S1_ACCESS.r
			var bx = q.x + body_dx
			var fx = q.x + face
			var hsh = Kit.u32(r * 2246822519.0)
			box.call(case_mat, body_d, bank_h - 1.6, 13.2, bx, 0.8 + (bank_h - 1.6) / 2.0, q.z)
			box.call(trim_mat, body_d + 0.6, 1.2, 13.6, bx, 0.6, q.z)
			box.call(steel_mat, body_d + 0.6, 0.9, 13.6, bx, bank_h - 0.45, q.z)
			box.call(trim_mat, 4.0, 1.6, 13.6, bx + 2.5, bank_h + 1.2, q.z)
			box.call(bay_mat, 1.2, bank_h - 4.4, 11.4, fx + 0.6, 2.6 + (bank_h - 4.4) / 2.0, q.z)
			for k in 4:
				var deep = 0.5 if Kit.band(Kit.shr(hsh, k), 1.0) else 0.0
				box.call(trim_mat, 1.1 + deep, 1.7, 10.2, fx - deep / 2.0, 4.4 + k * 2.3, q.z)
				box.call(lit_mat if Kit.band(Kit.shr(hsh, k + 4.0), 1.0) else idle_mat, 0.5, 0.5, 0.6, fx - 0.6 - deep, 4.4 + k * 2.3, q.z - 4.4)
			for k in 3:
				box.call(trim_mat, 0.9, 0.45, 9.6, fx - 0.2, 1.9 + k * 0.9, q.z)
			for k in 4:
				box.call(led_mat if k == 1.0 else lit_mat, 0.5, 0.55, 0.55, fx - 0.5, 13.4, q.z - 3.0 + k * 2.0)
			if operator:
				var bez = box.call(trim_mat, 1.1, 7.4, 10.4, fx - 1.2, 10.4, q.z)
				bez.rotation.z = -0.16
				var gl = box.call(lit_mat, 0.5, 6.2, 9.2, fx - 1.9, 10.4, q.z)
				gl.rotation.z = -0.16
				box.call(steel_mat, 3.0, 0.6, 9.6, fx - 1.2, 6.2, q.z)
				box.call(trim_mat, 2.2, 0.5, 7.6, fx - 1.3, 6.6, q.z)
				box.call(glass_mat, 0.5, 1.6, 3.2, fx - 0.2, 3.4, q.z + 4.0)
			else:
				box.call(trim_mat, 1.1, 4.6, 8.4, fx - 1.0, 11.4, q.z)
				box.call(lit_mat if Kit.band(Kit.shr(hsh, 9.0), 1.0) else glass_mat, 0.5, 3.6, 7.2, fx - 1.6, 11.4, q.z)
			r += 1.0
		var acc_p = s1_cell(S1_ACCESS.get("c"), S1_ACCESS.r)
		s1_access_pos = {x = acc_p.x, z = acc_p.z}
		s1_access_marker = CampCommon.build_stand_marker(Rig.scene, acc_p.x, acc_p.z, Palette.PAL.amber)
	cupboard_model.call(47.0, 43.0, 8.0, 16.0, 84.0, 0.0, 0.0, false)
	cupboard_model.call(44.0, 48.0, 84.0, 16.0, 8.0, 0.0, 0.0, false)
	var stand_p = s1_cell(S1_COMP.get("c"), S1_COMP.r)
	s1_comp_pos = {x = stand_p.x, z = stand_p.z}
	var term_p = s1_cell(S1_COMP.get("c"), S1_COMP.r - 1.0)
	put_model.call(FuturisticConsole.build_futuristic_console_mesh(16.0, 11.0, 10.0), term_p.x, term_p.z, 16.0, 11.0, 10.0, false)
	monitor_model.call(S1_COMP.get("c"), S1_COMP.r - 1.0, 8.0, 5.0, 2.0, 0.0, 0.0, 11.0)
	s1_comp_marker = CampCommon.build_stand_marker(Rig.scene, stand_p.x, stand_p.z, Palette.PAL.amber)
	s1_set_marker("access")
	var lift_wall_x = S1.get("x0") + 9.0 * S1.get("CELL")
	var lift_z = S1.get("z0") + 17.5 * S1.get("CELL")
	var lift_gap1 = 36.0
	s1_lift_pos = {x = lift_wall_x + 8.0, z = lift_z}
	var lift = Lift.build_lift_bank({facing = "east", H = S1.get("H"), open = false, gap = lift_gap1})
	lift.position = Vector3(lift_wall_x, 0.0, lift_z)
	s1_world_root.add(lift)
	var lf1 = Lift.lift_bank_footprint("east", lift_gap1)
	blockers.append({
		x = lift_wall_x + lf1.get("cx"), z = lift_z + lf1.get("cz"), hx = lf1.get("hx"), hz = lf1.get("hz"),
		axx = 1.0, axz = 0.0, azx = 0.0, azz = 1.0, rad = Kit.hypot(lf1.get("hx"), lf1.get("hz")),
		top = S1.get("H"), standable = false,
	})
	var up_f = Stairwell.stairwell_up_footprint(S1.get("x0") + S1.get("CELL"), S1.get("z0") + S1.get("CELL"))
	Stairwell.build_stairwell_up(S1.get("x0") + S1.get("CELL"), S1.get("z0") + S1.get("CELL"), S1.get("H"))
	blockers.append({
		x = up_f.x, z = up_f.z, hx = up_f.get("hx"), hz = up_f.get("hz"), axx = 1.0, axz = 0.0, azx = 0.0,
		azz = 1.0, rad = Kit.hypot(up_f.get("hx"), up_f.get("hz")), top = 10.0, standable = true,
	})
	var fp = s1_cell(4.0, 2.0)
	s1_exit_open = false
	s1_exit_sign = Msh.new(Geo.box(14.0, 5.0, 1.2), Mtl.basic({color = 0xff4a3c, toneMapped = false}))
	s1_exit_sign.position = Vector3(fp.x, S1.get("H") - 6.0, fp.z - 3.0)
	s1_world_root.add(s1_exit_sign)
	s1_exit_light = Lamp.new(0xff5040, 0.85, 200.0, 2.0)
	s1_exit_light.position = Vector3(fp.x, S1.get("H") - 8.0, fp.z)
	Rig.scene.add(s1_exit_light)
	Lighting.register_stage_light("campaign-1", s1_exit_light)
	s1_lamps = []
	var add_lamp = func(c, r, color, inten, dist, c0, r0, c1, r1):
		var p = s1_cell(c, r)
		var l = Lamp.new(color, inten, dist, 2.0)
		l.position = Vector3(p.x, S1.get("H") - 3.0, p.z)
		Rig.scene.add(l)
		Lighting.register_stage_light("campaign-1", l)
		var lm = {
			L = l, base = inten, x0 = S1.get("x0") + c0 * S1.get("CELL"),
			x1 = S1.get("x0") + (c1 + 1.0) * S1.get("CELL"), z0 = S1.get("z0") + r0 * S1.get("CELL"),
			z1 = S1.get("z0") + (r1 + 1.0) * S1.get("CELL"),
		}
		s1_lamps.append(lm)
		return lm
	add_lamp.call(3.0, 4.0, 0xffd9a0, 0.9, 240.0, 1.0, 1.0, 7.0, 6.0)
	add_lamp.call(14.0, 3.0, 0xffe2b8, 0.95, 300.0, 9.0, 1.0, 19.0, 6.0)
	add_lamp.call(24.0, 3.0, 0xffd9a0, 0.85, 260.0, 21.0, 1.0, 28.0, 6.0)
	add_lamp.call(34.0, 8.0, 0xffe2b8, 0.9, 360.0, 30.0, 1.0, 38.0, 16.0)
	add_lamp.call(44.0, 8.0, 0xbfe4ff, 0.85, 360.0, 40.0, 1.0, 48.0, 16.0)
	add_lamp.call(4.0, 12.0, 0xffd9a0, 0.85, 240.0, 1.0, 8.0, 7.0, 16.0)
	add_lamp.call(14.0, 12.0, 0xffe2b8, 0.9, 360.0, 9.0, 8.0, 20.0, 19.0)
	add_lamp.call(25.0, 12.0, 0xbfe4ff, 0.8, 260.0, 22.0, 8.0, 28.0, 16.0)
	add_lamp.call(4.0, 23.0, 0xffd9a0, 0.8, 280.0, 1.0, 18.0, 7.0, 28.0)
	add_lamp.call(25.0, 23.0, 0xffc890, 0.85, 320.0, 22.0, 18.0, 28.0, 28.0)
	add_lamp.call(39.0, 23.0, 0xffe2b8, 0.9, 420.0, 30.0, 18.0, 48.0, 28.0)
	add_lamp.call(11.0, 25.0, 0xffc890, 0.75, 240.0, 9.0, 21.0, 14.0, 28.0)
	add_lamp.call(18.0, 25.0, 0xffc890, 0.75, 240.0, 16.0, 21.0, 20.0, 28.0)
	add_lamp.call(19.0, 34.0, 0xffe2b8, 0.95, 620.0, 1.0, 30.0, 38.0, 38.0)
	add_lamp.call(44.0, 34.0, 0xffd9a0, 0.85, 320.0, 40.0, 30.0, 48.0, 38.0)
	add_lamp.call(19.0, 44.0, 0xffc07a, 0.95, 620.0, 1.0, 40.0, 38.0, 48.0)
	add_lamp.call(44.0, 44.0, 0xbfe4ff, 0.85, 320.0, 40.0, 40.0, 48.0, 48.0)
	s1_static_batch = Batch.add_merged_static(s1_world_root, static_props)
	s1_blocker_idx.rebuild.call()
	var half = S1.get("CELL") / 2.0
	var _fn2 = func(x = null, z = null):
		if not stage1_walk(x, z, 3.0):
			return false
		St._v3 = Vector3(x, 0.0, z)
		var _p1 := V3.of(St._v3)
		resolve(_p1, 3.0, 0.0)
		St._v3 = _p1.v()
		return absf(St._v3.x - x) + absf(St._v3.z - z) < 0.01
	s1_nav = Nav.make_nav_grid(S1.get("x0"), S1.get("z0"), half, S1.get("G") * 2.0, S1.get("G") * 2.0, _fn2)
	WorldReg.register_campaign_world_root({
		key = "campaign-1", root = s1_world_root, lightsKey = "campaign-1",
		bounds = {
			x0 = S1.get("x0") - size, x1 = S1.get("x0") + size * 2.0, z0 = S1.get("z0") - size,
			z1 = S1.get("z0") + size * 2.0,
		},
		warmupViews = [{x = cx, y = 0.0, z = cz}, s1_cell(S1_START.get("c"), S1_START.r)],
	})


static func place_robots():
	var counts = CampCommon.scale_spawn_counts(S1_ROBOTS.map(func(s): return s[2]), 1.0)
	for si in S1_ROBOTS.size():
		var _d1 = S1_ROBOTS[si]
		var c = _d1[0]
		var r = _d1[1]
		var n = counts[si]
		var p = s1_cell(c, r)
		for k in Kit.count(n):
			St._v3 = Vector3(p.x + Mth.rand(-7.0, 7.0), 0.0, p.z + Mth.rand(-7.0, 7.0))
			var _p1 := V3.of(St._v3)
			resolve(_p1, 4.0, 0.0)
			St._v3 = _p1.v()
			if not stage1_walk(St._v3.x, St._v3.z, 4.0):
				St._v3 = Vector3(p.x, 0.0, p.z)
			CampCommon.spawn_campaign_robot(St._v3.x, St._v3.z, 1.0)


static func spawn_wave2():
	var counts = CampCommon.scale_spawn_counts(S1_WAVE2.map(func(_a0 = null): return 1.0), 1.0)
	for i in S1_WAVE2.size():
		var _d1 = S1_WAVE2[i]
		var cls = _d1[0]
		var c = _d1[1]
		var r = _d1[2]
		var p = s1_cell(c, r)
		for k in Kit.count(counts[i]):
			St._v3 = Vector3(p.x + Mth.rand(-6.0, 6.0), 0.0, p.z + Mth.rand(-6.0, 6.0))
			var _p1 := V3.of(St._v3)
			resolve(_p1, 4.0, 0.0)
			St._v3 = _p1.v()
			if not stage1_walk(St._v3.x, St._v3.z, 4.0):
				St._v3 = Vector3(p.x, 0.0, p.z)
			CampCommon.spawn_campaign_robot(St._v3.x, St._v3.z, 1.0, cls)


static func place_supplies():
	var put = func(w, c, r):
		var p = s1_cell(c, r)
		Drops.spawn_ammo_drop(p.x, p.z, w, 1000000000.0)
	var med = func(c, r):
		var p = s1_cell(c, r)
		Drops.spawn_medkit_drop(p.x, p.z, 1000000000.0)
	put.call("pistol", 31.0, 3.0)
	put.call("pistol", 35.0, 3.0)
	put.call("rifle", 33.0, 4.0)
	put.call("shotgun", 37.0, 5.0)
	med.call(32.0, 6.0)
	med.call(36.0, 7.0)


static func place_barrels():
	for _e1 in S1_BARRELS:
		var c = _e1[0]
		var r = _e1[1]
		var p = s1_cell(c, r)
		Barrels.spawn_barrel(p.x, p.z, 0.0)


static func place_crates():
	for _e1 in S1_CRATES:
		var c = _e1[0]
		var r = _e1[1]
		var p = s1_cell(c, r)
		Crates.spawn_crate(p.x, p.z, 0.0)


static func spawn_stage1_horde():
	var n = CampCommon.scale_robot_count(Kit.or_(Cfg.data.campaign.stage1.get("hordeCount"), 0.0), 1.0)
	if n <= 0.0:
		return
	var per = floorf(float(n) / S1_HORDE_ANCHORS.size())
	var rem = fmod(n, S1_HORDE_ANCHORS.size())
	var spots = Kit.map_i(S1_HORDE_ANCHORS, func(a, i): return [a[0], a[1], per + (1.0 if i < rem else 0.0)])
	St._v3 = CampCommon.spawn_swarm(spots, 1.0, s1_cell, stage1_walk, resolve, St._v3, "C")


static func s1_alarm_horde():
	var h = Cfg.data.campaign.hack
	s1_hack_cd = Kit.or_(h.get("alarmCooldownSec"), 0.0)
	s1_comp_armed = false
	CampCommon.spawn_alarm_horde(1.0, {
		count = Kit.or_(h.get("alarmHordeCount"), 0.0), walkable = stage1_walk, resolve = resolve,
		scratch = St._v3, minUnits = h.get("alarmSpawnMinUnits"), maxUnits = h.get("alarmSpawnMaxUnits"),
		cellFn = s1_cell, fallbackSpots = S1_HORDE_ANCHORS,
	})
	Dom.show_stage_msg("ALARM TRIGGERED — the vault locked you out and a hunter squad is closing in! " + "Clear them out; the terminal reboots in %ss." % [Kit.s(floorf(s1_hack_cd + 0.5))], 5000.0)


static func s1_set_marker(which):
	if s1_access_marker:
		s1_access_marker.visible = which == "access"
	if s1_comp_marker:
		s1_comp_marker.visible = which == "comp"


static func show_s1_radio_line(index, chars):
	var line = S1_RADIO_DIALOGUE[index]
	if not line:
		return
	s1_radio_chars = maxf(0.0, minf(line.get("text").length(), Kit.i32(chars)))
	Dom.show_stage_radio_dialogue(line.get("speaker"), Kit.substr(line.get("text"), 0.0, s1_radio_chars), s1_radio_chars < line.get("text").length())


static func begin_s1_radio():
	s1_phase = "radio"
	s1_radio_index = 0.0
	s1_radio_t = 0.0
	s1_radio_chars = 0.0
	St.set_cinematic_active(true)
	Dom.set_cine_bars(true)
	Dom.hide_stage_msg()
	show_s1_radio_line(0.0, 0.0)


static func finish_s1_radio():
	Dom.hide_stage_radio_dialogue()
	Dom.set_cine_bars(false)
	St.set_cinematic_active(false)
	s1_radio_index = -1.0
	s1_radio_t = 0.0
	s1_radio_chars = 0.0
	s1_phase = "clear2"
	spawn_wave2()
	spawn_stage1_horde()
	Dom.show_stage_msg("Data secured — door control is yours, every sealed door opens now. " + "A HORDE of robots swarms in — fight your way back to the stairs!", 5200.0)


static func update_s1_radio(dt):
	var dialogue = Cfg.data.campaign.dialogue
	var cps = maxf(1.0, dialogue.get("cps"))
	var hold_sec = maxf(0.0, dialogue.get("holdSec"))
	s1_radio_t += dt
	while s1_phase == "radio":
		var line = S1_RADIO_DIALOGUE[s1_radio_index]
		var type_sec = line.get("text").length() / cps
		var line_sec = type_sec + hold_sec
		if s1_radio_t < line_sec:
			show_s1_radio_line(s1_radio_index, floorf(s1_radio_t * cps))
			return
		show_s1_radio_line(s1_radio_index, line.get("text").length())
		s1_radio_t -= line_sec
		s1_radio_index += 1.0
		if s1_radio_index >= Kit.len_of(S1_RADIO_DIALOGUE):
			finish_s1_radio()
			return
		s1_radio_chars = 0.0
		show_s1_radio_line(s1_radio_index, 0.0)


func id():
	return "campaign-1"


func lights_key():
	return "campaign-1"


func enter(_a0 = null):
	SaveGame.save_campaign_stage(1.0)
	ensure_world()
	Occlusion.reset_stage_occluders(S1_OCC)
	place_robots()
	place_supplies()
	Barrels.reset_barrels()
	place_barrels()
	Crates.reset_crates()
	place_crates()
	Lighting.apply_light_preset(Rig.scene, "indoor")
	Cityscape.enter_city_env()
	s1_phase = "access"
	s1_comp_armed = true
	s1_hack_cd = 0.0
	s1_radio_index = -1.0
	s1_radio_t = 0.0
	s1_radio_chars = 0.0
	St.set_cinematic_active(false)
	Dom.set_cine_bars(false)
	Dom.hide_stage_radio_dialogue()
	Doors.reset_door_locks(s1doors)
	s1_doors_freed = 0.0
	s1_exit_open = false
	if s1_exit_sign:
		s1_exit_sign.material.color = Kit.hex(0xff4a3c)
		s1_exit_light.color = Kit.hex(0xff5040)
	s1_hint_t = Kit.now()
	s1_lift_t = 0.0
	s1_set_marker("access")
	var sp = s1_cell(S1_START.get("c"), S1_START.r)
	Rig.camera.position = Vector3(sp.x, Cfg.data.player.eyeHeight, sp.z)
	Rig.camera.quaternion = Quaternion(0.0, 1.0, 0.0, 0.0)
	Dom.hide_stage_msg()


func exit():
	s1_radio_index = -1.0
	s1_radio_t = 0.0
	s1_radio_chars = 0.0
	Dom.hide_stage_radio_dialogue()
	Dom.set_cine_bars(false)
	St.set_cinematic_active(false)


func restart_scene():
	return stage1_scene


func cheat_skip_to_stage(n = null):
	return Transition.campaign_jump_to_stage(n)


func award_kill(_a0 = null):
	return CampCommon.campaign_award_kill(_a0)


func update_mode(dt = null, _a1 = null):
	Occlusion.update_stage_occluders(S1_OCC, dt)
	Doors.update_stage_doors(s1doors, dt)
	var n = CampCommon.count_stage_robots(1.0)
	var px = Rig.camera.position.x
	var pz = Rig.camera.position.z
	var s1 = Cfg.data.campaign.stage1
	if s1_phase == "access":
		if s1_access_pos != null and Kit.hypot(px - s1_access_pos.x, pz - s1_access_pos.z) < s1.get("computerRange", NAN):
			s1_phase = "download"
			if s1_nac_door:
				Doors.set_door_locked(s1_nac_door, false)
			s1_set_marker("comp")
			Dom.show_stage_msg("Security bank breached — the server-room door is unlocked. Download the data.", 4600.0)
	elif s1_phase == "download":
		if s1_hack_cd > 0.0:
			s1_hack_cd = maxf(0.0, s1_hack_cd - dt)
		var near = (Kit.hypot(px - s1_comp_pos.x, pz - s1_comp_pos.z) < s1.get("computerRange", NAN) if s1_comp_pos != null else null)
		if not near:
			s1_comp_armed = true
		elif s1_comp_armed and s1_hack_cd <= 0.0:
			s1_comp_armed = false
			s1_phase = "downloading"
			var _fn1 = func():
				s1_set_marker(null)
				s1_doors_freed = Doors.override_door_locks(s1doors)
				begin_s1_radio()
			var _fn2 = func(why = null):
				s1_phase = "download"
				if why == "abort":
					Dom.show_stage_msg("Breach aborted — step away from the terminal and try again.", 3600.0)
				else:
					s1_alarm_horde()
			HackMinigame.begin_hack_minigame({
				head = "MAINFRAME — DATA VAULT",
				sub = "The vault firewall is a live circuit. Rotate the chips so the ingress " + "port links to the data core, then the download runs itself.",
				onSuccess = _fn1, onFail = _fn2,
			})
	elif s1_phase == "radio":
		update_s1_radio(dt)
	elif s1_phase == "clear2":
		if n == 0.0:
			s1_phase = "done"
			Dom.show_stage_msg("Area secured — return to the stairs to descend.", 4600.0)
	if s1_lift_pos != null and Kit.hypot(px - s1_lift_pos.x, pz - s1_lift_pos.z) < s1.get("liftWarnRange", NAN) and Kit.now() - s1_lift_t > 4200.0:
		s1_lift_t = Kit.now()
		Dom.show_stage_msg("The elevator seems broken — use the stairs instead.", 2600.0)
	var mt = Kit.now() * 0.004
	CampCommon.pulse_stand_marker(s1_access_marker, mt)
	CampCommon.pulse_stand_marker(s1_comp_marker, mt)
	var open = s1_phase == "done"
	if open != s1_exit_open and s1_exit_sign:
		s1_exit_open = open
		s1_exit_sign.material.color = Kit.hex(0x2eff6a if open else 0xff4a3c)
		s1_exit_light.color = Kit.hex(0x39ff7a if open else 0xff5040)


func player_collide(pos = null, old_x = null, old_z = null, feet_y = null):
	Coll.slide_walk(stage1_walk, pos, old_x, old_z, St.player.get("radius"))
	resolve(pos, CampCommon.prop_clearance(), feet_y)
	Doors.resolve_doors(s1doors, pos, St.player.get("radius"), true)
	Barrels.resolve_barrel_block(pos, St.player.get("radius"))
	Crates.resolve_crate_block(pos, St.player.get("radius"))
	Coll.slide_walk(stage1_walk, pos, old_x, old_z, St.player.get("radius"))
	if pos.x >= S1.get("x0") + S1_FINISH.get("c0") * S1.get("CELL") and pos.x <= S1.get("x0") + (S1_FINISH.get("c1") + 1.0) * S1.get("CELL") and pos.z >= S1.get("z0") + S1_FINISH.get("r0") * S1.get("CELL") and pos.z <= S1.get("z0") + (S1_FINISH.get("r1") + 1.0) * S1.get("CELL"):
		if s1_phase == "done":
			Transition.begin_stage_transition(SceneMan.stage_scene_for(2.0))
		elif Kit.now() - s1_hint_t > 2600.0:
			s1_hint_t = Kit.now()
			Dom.show_stage_msg("Breach the security console to unlock the server room first." if s1_phase == "access" else "Eliminate every hostile before you can descend." if s1_phase == "clear2" else "Download the data from the server room first.", 2400.0)


func ground_height(x = null, z = null, feet_y = null):
	return Coll.blockers_ground_height(x, z, feet_y, s1_blocker_idx.gather.call(x, z, 2.0, false))


func bullet_blocked(b = null):
	return b.get("mesh").position.y < S1.get("H", NAN) and s1_seg_hits_wall(b.get("px"), b.get("pz"), b.get("mesh").position.x, b.get("mesh").position.z) or Doors.door_clamp_shot(s1doors, b)


func blast_blocked(x0 = null, z0 = null, x1 = null, z1 = null, y = null):
	return Doors.door_blocks_shot(s1doors, x0, z0, x1, z1, y)


func grenade_collide(g = null, old_gx = null, old_gz = null):
	if not stage1_walk(g.get("mesh").position.x, g.get("mesh").position.z, Grenades.NADE_R):
		g.mesh.position.x = old_gx
		g.mesh.position.z = old_gz
		g.vx = -g.get("vx") * 0.45
		g.vz = -g.get("vz") * 0.45
	var _p1 := V3.of(g.mesh.position)
	resolve(_p1, Grenades.NADE_R, g.get("mesh").position.y - Grenades.NADE_R)
	g.mesh.position = _p1.v()
	if g.get("mesh").position.y > S1.get("H") - Grenades.NADE_R:
		g.mesh.position.y = S1.get("H") - Grenades.NADE_R
		if g.get("vy", NAN) > 0.0:
			g.vy = -g.get("vy") * 0.3


var _ai_cfg: Dictionary = {}
var _ai_doors = null
var _clamp_cfg: Dictionary = {}


static func _s1_los_door(x1 = null, z1 = null, x2 = null, z2 = null):
	return s1_los(x1, z1, x2, z2) and not Doors.door_blocks_shot(s1doors, x1, z1, x2, z2, 8.0)


static func _s1_door_block(pos = null, r = null):
	return Doors.resolve_doors(s1doors, pos, r)


func robot_ai(z = null, dt = null, step_ = null):
	if _ai_cfg.is_empty() or _ai_cfg.get("nav") != s1_nav or _ai_doors != s1doors:
		_ai_doors = s1doors
		_ai_cfg = {
			walkable = stage1_walk, resolve = resolve, nav = s1_nav,
			los = _s1_los_door, pathWalkable = Nav.door_extra("s1", s1doors), doorBlock = _s1_door_block,
		}
	return CampCommon.campaign_robot_ai(z, dt, step_, _ai_cfg)


func clamp_robot(z = null, old_x = null, old_z = null):
	if _clamp_cfg.is_empty():
		_clamp_cfg = {walkable = stage1_walk, resolve = resolve, doorBlock = _s1_door_block}
	CampCommon.campaign_clamp_robot(z, old_x, old_z, _clamp_cfg)


func clamp_drop_pos(x = null, z = null):
	return [x, z]


func hud_status():
	match s1_phase:
		"access":
			return "Find the security console and unlock the server room"
		"download":
			return "Survive the alarm while the terminal reboots" if s1_hack_cd > 0.0 else "Reach the terminal and download the data"
		"downloading":
			return "Hold the terminal while the firewall breaks"
		"radio":
			return "Listen to the incoming transmission"
		"clear2":
			return "Fight back to the stairs"
		_:
			return "Return to the stairs"


func radar_landmarks(plot = null):
	if s1_phase == "access":
		if s1_access_pos != null:
			plot.call(s1_access_pos.x - Rig.camera.position.x, s1_access_pos.z - Rig.camera.position.z, "#7fe3ff", 5.0, true)
	elif s1_phase == "download" or s1_phase == "downloading" or s1_phase == "radio":
		if s1_comp_pos != null:
			plot.call(s1_comp_pos.x - Rig.camera.position.x, s1_comp_pos.z - Rig.camera.position.z, "#7fe3ff", 5.0, true)
	else:
		var fx = S1.get("x0") + (S1_FINISH.get("c0") + S1_FINISH.get("c1") + 1.0) / 2.0 * S1.get("CELL")
		var fz = S1.get("z0") + (S1_FINISH.get("r0") + S1_FINISH.get("r1") + 1.0) / 2.0 * S1.get("CELL")
		plot.call(fx - Rig.camera.position.x, fz - Rig.camera.position.z, "#2eff6a" if s1_phase == "done" else "#ff5040", 5.0, true)
