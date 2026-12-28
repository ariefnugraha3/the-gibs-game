extends RefCounted

# port dari src/scenes/campaign/stages/stage6/hqWorld.js

const Batch = preload("res://src/game/engine/batch.gd")
const CampCommon = preload("res://src/game/rules/scenes/campaign/utility/camp_common.gd")
const Cityscape = preload("res://src/game/rules/scenes/campaign/utility/cityscape.gd")
const Coll = preload("res://src/game/engine/coll.gd")
const Doors = preload("res://src/game/rules/scenes/campaign/utility/doors.gd")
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
const Geo = preload("res://src/game/engine/geo.gd")
const Grp = preload("res://src/game/engine/grp.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Lamp = preload("res://src/game/engine/lamp.gd")
const Lighting = preload("res://src/game/engine/lighting.gd")
const Msh = preload("res://src/game/engine/msh.gd")
const Mth = preload("res://src/game/rules/core/mth.gd")
const Mtl = preload("res://src/game/engine/mtl.gd")
const Nav = preload("res://src/game/engine/nav.gd")
const Occlusion = preload("res://src/game/engine/occlusion.gd")
const Palette = preload("res://src/game/engine/palette_.gd")
const SpawnRig = preload("res://src/game/rules/entities/spawn_rig.gd")
const Tex = preload("res://src/game/engine/tex.gd")
const WallFade = preload("res://src/game/engine/wall_fade.gd")
const WorldReg = preload("res://src/game/engine/world_reg.gd")

const HQ_LIGHTS_KEY := "campaign-6-hq"
const HQ_OX := 6000.0
const HQ_OZ := 0.0
const HQ_COLS := 50.0
const HQ_ROWS := 50.0
const CELL := 14.0
const WALL_H := 25.0
const HQ_X0 := HQ_OX - HQ_COLS * CELL / 2.0
const HQ_Z0 := HQ_OZ - HQ_ROWS * CELL / 2.0
const CITY_GROUND_Y := -70.0
const HQ_MAP := [
	"##################################################",
	"#........#GGGGGGGGGGGGGGGGGGG-.................CC#",
	"#........#GGGGGGGGGGGGGGGGGGG-.................CC#",
	"#........#GGGGGGGGGGGGGGGGGGG#.................CC#",
	"#........#GGGGGGGGGGGGGGGGGGG#................CCC#",
	"#........##--#################................CCC#",
	"#............................#...............HCCC#",
	"#............................#...............HCCC#",
	"#............................#................CCC#",
	"#............................#................CCC#",
	"#.....................#......#.................CC#",
	"#.....................#......#.....2222........CC#",
	"#.....................#......#.....2222........CC#",
	"#.....................###++#########@@############",
	"#.....................#............2222.....#RRRR#",
	"#.....................#............2222.....-RRRR#",
	"#.....................#.....................-RRRR#",
	"#.....................#.....................#RRRR#",
	"#.....................#....##############...#RRRR#",
	"#.....................#....#YYYYYYYYYYYY#...#RRRR#",
	"#.....................#....#YYYYYYYYYYYX#...#RRRR#",
	"#.....................#....#YYYYYYYYYYYX#...#RRRR#",
	"#.....................#....#YYYYYYYYYYYY#...#RRRR#",
	"#.....................#....#YYYYYYYYYYYY#...#RRRR#",
	"#.....................#....#YYYYYYYYYYYY#...#RRRR#",
	"#.....................#....#YYYYYYYYYYYY#...#RRRR#",
	"#.....................#....#YYYYYYYYYYYY#...#RRRR#",
	"#.....................#....#YYYYYYYYYYYY#...#RRRR#",
	"#######################....##########--##...######",
	"#......................................3@3.......#",
	"#.............MMM...............MMM....3@3.......#",
	"#.............MMM...............MMM....3@3.......#",
	"#.............MMM......1111.....MMM....3@3.......#",
	"#......................1111............3@3.......#",
	"#.........###..########@@@@##############........#",
	"#.........#......#AAAAA1111AAAA#WWWWWWWWWWWWWWWWW#",
	"#.........#......#AAAAA1111AAAA#WWWWWWWWWWWWWWWWW#",
	"#.........#......#AAAAAAAAAAAAA#WWWWWWWWWWWWWWWWW#",
	"#.........#......#AAAAAAAAAAAAA#WWWWWWWWWWWWWWWWW#",
	"#.........#......#AAAAAAAAAAAAA#WWWWWWWWWWWWWWWWW#",
	"#.........#......#AAAAAAAAAAAAA#WWWWWWWWWWWWWWWWW#",
	"#.........#......=AAAAAAAAAAAAA#WWWWWWWWWWWWWWWWW#",
	"#.........#......=AAAAAAAAAAAAA#WWWWWWWWWWWWWWWWW#",
	"#.........#......#AAAAAAAAAAAAA#WWWWWWWWWWWWWWWWW#",
	"#.........#......#AAAAAAAAAAAAA#WWWWWWWWWWWWWWWWW#",
	"#.........#......#AAAAAAAAAAAAA#WWWWWWWWWWWWWWWWW#",
	"#.........#......#AAAAAAAAAAAAA#WWWWWWWWWWWWWWWWW#",
	"#.........#......#AAAAAAAAAAAAA#WWWWWWWWWWWWWWWWW#",
	"#.........#......#AAAAASSSSAAAA#WWWWWWWWWWWWWWWWW#",
	"#######################----#######################",
]
const HQ_SERVER_ROOM := {c0 = 30.0, c1 = 48.0, r0 = 1.0, r1 = 12.0}
const HQ_ENCOUNTER_POINTS := {
	office = [
		[4.0, 2.0], [12.0, 2.0], [20.0, 2.0], [27.0, 4.0], [2.0, 7.0], [24.0, 10.0], [12.0, 10.0],
		[19.0, 12.0], [3.0, 14.0], [9.0, 18.0], [16.0, 18.0], [42.0, 20.0], [42.0, 24.0], [12.0, 26.0],
		[19.0, 25.0], [36.0, 30.0], [6.0, 31.0], [26.0, 31.0], [17.0, 32.0], [42.0, 32.0], [47.0, 35.0],
		[33.0, 36.0], [8.0, 39.0], [3.0, 42.0], [46.0, 44.0], [42.0, 47.0],
	],
	purge = [
		[15.0, 2.0], [24.0, 4.0], [26.0, 11.0], [18.0, 10.0], [2.0, 12.0], [24.0, 16.0], [41.0, 20.0],
		[42.0, 19.0], [42.0, 27.0], [19.0, 37.0], [29.0, 37.0], [26.0, 38.0], [28.0, 40.0], [45.0, 41.0],
		[5.0, 42.0], [38.0, 44.0], [21.0, 46.0], [8.0, 47.0], [24.0, 47.0], [43.0, 47.0],
	],
	alarm = [[28.0, 16.0], [36.0, 16.0], [24.0, 21.0], [41.0, 22.0], [35.0, 31.0], [43.0, 20.0]],
}
const BANK := [38.0, 7.0, 26.0]
const HQ_OCC := "campaign-6-hq"
const SOLID_TOKENS := "#@CM"
const RESTROOM := {
	c0 = 45.0, c1 = 48.0, r0 = 14.0, r1 = 27.0, stalls = [18.0, 20.0, 22.0, 24.0, 26.0],
	urinals = [18.0, 19.0, 20.0], basins = [22.0, 24.0, 26.0],
}

static var HQ_START = null
static var HQ_UPLOAD = null
static var UPLOAD_CONSOLE = null
static var HQ_SERVERS = null
static var HQ_HACK = null
static var HACK_CONSOLE = null
static var MACHINE_POINTS = null
static var EVENT_POINTS = null
static var DOOR_LAYOUT = null
static var BROKEN_DOORS = null
static var HQ_SUPPLY_POINTS = null
static var HQ_CRATE_POINTS = null
static var FURNITURE = null
static var hq_walls = null
static var built = null
static var world_root = null
static var nav_grid = null
static var static_batch = null
static var wall_detail_count = null
static var furniture_detail_count = null
static var server_detail_count = null
static var blockers = null
static var doors = null
static var prop_records = null
static var stage_lights = null
static var spark_pool = null
static var machines = null
static var upload_console = null
static var upload_marker = null
static var finish_marker = null
static var cityscape = null
static var hack_screen = null
static var hack_marker = null
static var server_panels = null
static var spark_t = null
static var open_machine_cells = null
static var blocker_index = null


static func _boot():
	HQ_START = hq_cell_pos(24.5, 48.0)
	HQ_UPLOAD = hq_cell_pos(45.0, 7.0)
	UPLOAD_CONSOLE = hq_cell_pos(45.0, 6.0)
	HQ_SERVERS = hq_cell_pos(47.5, 6.0)
	HQ_HACK = hq_cell_pos(38.0, 20.0)
	HACK_CONSOLE = hq_cell_pos(39.0, 20.0)
	MACHINE_POINTS = [
		Kit.merge([{id = 0.0}, hq_cell_pos(15.0, 31.0), {hatch = hq_cell_pos(18.0, 31.0)}]),
		Kit.merge([{id = 1.0}, hq_cell_pos(33.0, 31.0), {hatch = hq_cell_pos(36.0, 31.0)}]),
	]
	EVENT_POINTS = [
		Kit.merge([{id = 1.0, key = "blockedRouteSafe"}, hq_cell_pos(24.5, 34.0), {hx = 2.0 * CELL, hz = 2.5 * CELL}]),
		Kit.merge([{id = 2.0, key = "blockedRouteVault"}, hq_cell_pos(36.5, 13.0), {hx = 2.0 * CELL, hz = 2.5 * CELL}]),
		Kit.merge([{id = 3.0, key = "blockedRouteHall"}, hq_cell_pos(40.0, 31.0), {hx = 1.5 * CELL, hz = 2.5 * CELL}]),
	]
	DOOR_LAYOUT = [
		Kit.merge([{kind = "server-access"}, hq_cell_pos(25.5, 13.0), {sx = CELL * 2.0, sz = 4.5, locked = true}]),
		Kit.merge([{kind = "upper-server-door"}, hq_cell_pos(29.0, 1.5), {sx = 4.5, sz = CELL * 2.0}]),
		Kit.merge([{kind = "warehouse-south"}, hq_cell_pos(11.5, 5.0), {sx = CELL * 2.0, sz = 4.5}]),
		Kit.merge([{kind = "restroom"}, hq_cell_pos(44.0, 15.5), {sx = 4.5, sz = CELL * 2.0}]),
		Kit.merge([{kind = "office-room"}, hq_cell_pos(37.5, 28.0), {sx = CELL * 2.0, sz = 4.5}]),
		Kit.merge([{kind = "safe-exit"}, hq_cell_pos(17.0, 41.5), {sx = 4.5, sz = CELL * 2.0}]),
		Kit.merge([{kind = "entry-seal"}, hq_cell_pos(24.5, 49.0), {sx = CELL * 4.0, sz = 4.5, sealed = true}]),
	]
	BROKEN_DOORS = [
		Kit.merge([hq_cell_pos(36.5, 13.0), {sx = CELL * 2.0, sz = 5.0}]),
		Kit.merge([hq_cell_pos(40.0, 31.0), {sx = 5.0, sz = CELL * 5.0}]),
		Kit.merge([hq_cell_pos(24.5, 34.0), {sx = CELL * 4.0, sz = 5.0}]),
	]
	HQ_SUPPLY_POINTS = [
		Kit.merge([{type = "ammo", weapon = "pistol"}, hq_cell_pos(33.0, 37.0)]),
		Kit.merge([{type = "ammo", weapon = "rifle"}, hq_cell_pos(36.0, 37.0)]),
		Kit.merge([{type = "ammo", weapon = "shotgun"}, hq_cell_pos(39.0, 37.0)]),
		Kit.merge([{type = "ammo", weapon = "launcher"}, hq_cell_pos(42.0, 37.0)]),
		Kit.merge([{type = "ammo", weapon = "rifle"}, hq_cell_pos(45.0, 37.0)]),
		Kit.merge([{type = "ammo", weapon = "shotgun"}, hq_cell_pos(33.0, 43.0)]),
		Kit.merge([{type = "ammo", weapon = "pistol"}, hq_cell_pos(37.0, 43.0)]),
		Kit.merge([{type = "ammo", weapon = "launcher"}, hq_cell_pos(41.0, 43.0)]),
		Kit.merge([{type = "ammo", weapon = "rifle"}, hq_cell_pos(45.0, 43.0)]),
		Kit.merge([{type = "medkit"}, hq_cell_pos(34.0, 40.0)]),
		Kit.merge([{type = "medkit"}, hq_cell_pos(38.0, 40.0)]),
		Kit.merge([{type = "medkit"}, hq_cell_pos(42.0, 40.0)]),
		Kit.merge([{type = "medkit"}, hq_cell_pos(46.0, 40.0)]),
		Kit.merge([{type = "medkit"}, hq_cell_pos(37.0, 46.0)]),
		Kit.merge([{type = "medkit"}, hq_cell_pos(43.0, 46.0)]),
	]
	HQ_CRATE_POINTS = [
		Kit.merge([{area = "west-pod"}, hq_cell_pos(7.0, 3.0)]),
		Kit.merge([{area = "warehouse"}, hq_cell_pos(20.0, 4.0)]),
		Kit.merge([{area = "warehouse"}, hq_cell_pos(24.0, 4.0)]),
		Kit.merge([{area = "warehouse"}, hq_cell_pos(11.0, 2.0)]),
		Kit.merge([{area = "office"}, hq_cell_pos(3.0, 9.0)]),
		Kit.merge([{area = "office"}, hq_cell_pos(19.0, 9.0)]),
		Kit.merge([{area = "office"}, hq_cell_pos(2.0, 13.0)]),
		Kit.merge([{area = "office"}, hq_cell_pos(8.0, 18.0)]),
		Kit.merge([{area = "office"}, hq_cell_pos(19.0, 21.0)]),
		Kit.merge([{area = "office"}, hq_cell_pos(2.0, 27.0)]),
		Kit.merge([{area = "office-annex"}, hq_cell_pos(28.0, 9.0)]),
		Kit.merge([{area = "server"}, hq_cell_pos(33.0, 8.0)]),
		Kit.merge([{area = "server"}, hq_cell_pos(35.0, 4.0)]),
		Kit.merge([{area = "server"}, hq_cell_pos(43.0, 8.0)]),
		Kit.merge([{area = "corridor"}, hq_cell_pos(29.0, 16.0)]),
		Kit.merge([{area = "corridor"}, hq_cell_pos(25.0, 26.0)]),
		Kit.merge([{area = "corridor"}, hq_cell_pos(42.0, 22.0)]),
		Kit.merge([{area = "corridor"}, hq_cell_pos(42.0, 14.0)]),
		Kit.merge([{area = "meeting"}, hq_cell_pos(30.0, 27.0)]),
		Kit.merge([{area = "meeting"}, hq_cell_pos(37.0, 23.0)]),
		Kit.merge([{area = "restroom"}, hq_cell_pos(47.0, 15.0)]),
		Kit.merge([{area = "hall"}, hq_cell_pos(10.0, 31.0)]),
		Kit.merge([{area = "hall"}, hq_cell_pos(21.0, 30.0)]),
		Kit.merge([{area = "hall"}, hq_cell_pos(29.0, 32.0)]),
		Kit.merge([{area = "hall"}, hq_cell_pos(46.0, 30.0)]),
		Kit.merge([{area = "south-west"}, hq_cell_pos(2.0, 42.0)]),
		Kit.merge([{area = "south-west"}, hq_cell_pos(8.0, 47.0)]),
		Kit.merge([{area = "south-room"}, hq_cell_pos(11.0, 42.0)]),
		Kit.merge([{area = "south-room"}, hq_cell_pos(16.0, 47.0)]),
		Kit.merge([{area = "safe-area"}, hq_cell_pos(19.0, 47.0)]),
		Kit.merge([{area = "safe-area"}, hq_cell_pos(29.0, 47.0)]),
		Kit.merge([{area = "cache"}, hq_cell_pos(37.0, 39.0)]),
		Kit.merge([{area = "cache"}, hq_cell_pos(46.0, 43.0)]),
		Kit.merge([{area = "cache"}, hq_cell_pos(33.0, 42.0)]),
	]
	FURNITURE = [
		["cupboard", 13.0, 1.0, 70.0, 15.0, 10.0], ["cupboard", 22.0, 1.0, 70.0, 15.0, 10.0],
		["cupboard", 13.0, 3.0, 70.0, 15.0, 10.0], ["cupboard", 22.0, 3.0, 70.0, 15.0, 10.0],
		["crate", 18.0, 2.0, 16.0, 12.0, 16.0], ["crate", 26.0, 2.0, 16.0, 12.0, 16.0],
		["crate", 10.0, 4.0, 14.0, 11.0, 14.0], ["filecab", 27.0, 1.0, 12.0, 13.0, 9.0],
		["printer", 16.0, 1.0, 14.0, 10.0, 11.0], ["desk", 4.0, 1.0, 24.0, 7.0, 12.0],
		["desk", 4.0, 4.0, 24.0, 7.0, 12.0], ["cupboard", 1.0, 2.0, 8.0, 15.0, 40.0],
		["printer", 7.0, 1.0, 14.0, 10.0, 11.0], ["cooler", 7.0, 4.0, 9.0, 13.0, 9.0],
		["deskbank", 4.0, 7.0] + BANK, ["deskbank", 10.0, 7.0] + BANK, ["deskbank", 16.0, 7.0] + BANK,
		["deskbank", 4.0, 11.0] + BANK, ["deskbank", 10.0, 11.0] + BANK, ["deskbank", 16.0, 11.0] + BANK,
		["deskbank", 4.0, 16.0] + BANK, ["deskbank", 10.0, 16.0] + BANK, ["deskbank", 16.0, 16.0] + BANK,
		["deskbank", 4.0, 20.0] + BANK, ["deskbank", 10.0, 20.0] + BANK, ["deskbank", 16.0, 20.0] + BANK,
		["deskbank", 4.0, 24.0] + BANK, ["deskbank", 10.0, 24.0] + BANK, ["deskbank", 16.0, 24.0] + BANK,
		["deskbank", 25.0, 7.0] + BANK, ["cupboard", 1.0, 9.0, 8.0, 15.0, 40.0],
		["cupboard", 1.0, 18.0, 8.0, 15.0, 44.0], ["cupboard", 21.0, 20.0, 8.0, 15.0, 40.0],
		["cupboard", 21.0, 9.0, 8.0, 15.0, 30.0], ["printer", 7.0, 13.0, 14.0, 10.0, 11.0],
		["printer", 13.0, 22.0, 14.0, 10.0, 11.0], ["cooler", 13.0, 9.0, 9.0, 13.0, 9.0],
		["cooler", 7.0, 18.0, 9.0, 13.0, 9.0], ["filecab", 19.0, 13.0, 12.0, 13.0, 9.0],
		["filecab", 2.0, 22.0, 12.0, 13.0, 9.0], ["filecab", 27.0, 11.0, 12.0, 13.0, 9.0],
		["cooler", 23.0, 11.0, 9.0, 13.0, 9.0], ["planter", 7.0, 9.0, 8.0, 11.0, 8.0],
		["planter", 13.0, 13.0, 8.0, 11.0, 8.0], ["planter", 19.0, 18.0, 8.0, 11.0, 8.0],
		["planter", 2.0, 26.0, 8.0, 11.0, 8.0], ["planter", 13.0, 18.0, 8.0, 11.0, 8.0],
		["planter", 19.0, 22.0, 8.0, 11.0, 8.0], ["sofa", 6.0, 27.0, 18.0, 6.0, 14.0],
		["sofa", 12.0, 27.0, 18.0, 6.0, 14.0], ["coffee", 9.0, 27.0, 14.0, 5.0, 12.0],
		["planter", 16.0, 27.0, 8.0, 11.0, 8.0], ["sofa", 19.0, 15.0, 18.0, 6.0, 14.0],
		["meeting", 33.0, 21.0, 90.0, 7.0, 26.0], ["meeting", 33.0, 25.0, 70.0, 7.0, 24.0],
		["cupboard", 28.0, 23.0, 8.0, 15.0, 44.0], ["planter", 29.0, 20.0, 8.0, 11.0, 8.0],
		["planter", 38.0, 26.0, 8.0, 11.0, 8.0], ["cooler", 29.0, 27.0, 9.0, 13.0, 9.0],
		["filecab", 38.0, 19.0, 12.0, 13.0, 9.0], ["desk", 32.0, 2.0, 24.0, 7.0, 12.0],
		["desk", 40.0, 2.0, 24.0, 7.0, 12.0], ["desk", 32.0, 11.0, 24.0, 7.0, 12.0],
		["desk", 40.0, 11.0, 24.0, 7.0, 12.0], ["console", 44.0, 2.0, 8.0, 12.0, 16.0],
		["console", 44.0, 11.0, 8.0, 12.0, 16.0], ["bench", 36.0, 6.0, 18.0, 6.0, 7.0],
		["planter", 31.0, 8.0, 8.0, 11.0, 8.0], ["filecab", 31.0, 4.0, 12.0, 13.0, 9.0],
		["printer", 43.0, 5.0, 14.0, 10.0, 11.0], ["cooler", 31.0, 12.0, 9.0, 13.0, 9.0],
		["bench", 24.0, 18.0, 7.0, 6.0, 18.0], ["bench", 24.0, 24.0, 7.0, 6.0, 18.0],
		["planter", 25.0, 21.0, 8.0, 11.0, 8.0], ["filecab", 23.0, 15.0, 12.0, 13.0, 9.0],
		["bench", 42.0, 17.0, 7.0, 6.0, 18.0], ["planter", 42.0, 25.0, 8.0, 11.0, 8.0],
		["cooler", 42.0, 21.0, 9.0, 13.0, 9.0], ["sofa", 37.0, 30.0, 18.0, 6.0, 14.0],
		["sofa", 22.0, 32.0, 18.0, 6.0, 14.0], ["coffee", 37.0, 32.0, 14.0, 5.0, 12.0],
		["planter", 45.0, 30.0, 8.0, 11.0, 8.0], ["planter", 8.0, 33.0, 8.0, 11.0, 8.0],
		["filecab", 3.0, 29.0, 12.0, 13.0, 9.0], ["printer", 27.0, 29.0, 14.0, 10.0, 11.0],
		["cooler", 44.0, 29.0, 9.0, 13.0, 9.0], ["filecab", 47.0, 33.0, 12.0, 13.0, 9.0],
		["deskbank", 5.0, 36.0] + BANK, ["deskbank", 5.0, 40.0] + BANK, ["deskbank", 5.0, 44.0] + BANK,
		["deskbank", 13.0, 38.0] + BANK, ["deskbank", 13.0, 42.0] + BANK, ["deskbank", 13.0, 46.0] + BANK,
		["cupboard", 1.0, 38.0, 8.0, 15.0, 40.0], ["cupboard", 9.0, 43.0, 8.0, 15.0, 40.0],
		["printer", 8.0, 34.5, 14.0, 10.0, 11.0], ["cooler", 2.0, 47.0, 9.0, 13.0, 9.0],
		["planter", 16.0, 38.0, 8.0, 11.0, 8.0], ["planter", 11.0, 47.0, 8.0, 11.0, 8.0],
		["filecab", 16.0, 42.0, 12.0, 13.0, 9.0], ["sofa", 20.0, 37.0, 18.0, 6.0, 14.0],
		["sofa", 28.0, 37.0, 18.0, 6.0, 14.0], ["coffee", 24.0, 37.0, 14.0, 5.0, 12.0],
		["planter", 19.0, 44.0, 8.0, 11.0, 8.0], ["planter", 29.0, 44.0, 8.0, 11.0, 8.0],
		["bench", 21.0, 41.0, 7.0, 6.0, 18.0], ["bench", 27.0, 41.0, 7.0, 6.0, 18.0],
		["cooler", 29.0, 39.0, 9.0, 13.0, 9.0], ["filecab", 19.0, 39.0, 12.0, 13.0, 9.0],
		["coffee", 24.0, 41.0, 14.0, 5.0, 12.0], ["cupboard", 35.0, 35.0, 70.0, 15.0, 10.0],
		["cupboard", 43.0, 35.0, 70.0, 15.0, 10.0], ["cupboard", 48.0, 39.0, 8.0, 15.0, 44.0],
		["cupboard", 48.0, 46.0, 8.0, 15.0, 30.0], ["cupboard", 33.0, 47.0, 40.0, 15.0, 10.0],
		["cupboard", 40.0, 47.0, 40.0, 15.0, 10.0], ["crate", 35.0, 41.0, 16.0, 12.0, 16.0],
		["crate", 44.0, 41.0, 16.0, 12.0, 16.0], ["crate", 39.0, 45.0, 16.0, 12.0, 16.0],
		["filecab", 32.0, 44.0, 12.0, 13.0, 9.0], ["filecab", 47.0, 44.0, 12.0, 13.0, 9.0],
		["bench", 39.0, 39.0, 18.0, 6.0, 7.0],
	]
	hq_walls = null
	built = false
	world_root = null
	nav_grid = null
	static_batch = []
	wall_detail_count = 0.0
	furniture_detail_count = 0.0
	server_detail_count = 0.0
	blockers = []
	doors = []
	prop_records = []
	stage_lights = []
	spark_pool = []
	machines = []
	upload_console = null
	upload_marker = null
	finish_marker = null
	cityscape = null
	hack_screen = null
	hack_marker = null
	server_panels = []
	spark_t = 0.0
	open_machine_cells = {}
	blocker_index = Coll.make_blocker_index(blockers, {cell = CELL, x0 = HQ_X0, z0 = HQ_Z0})


static func hq_cell_pos(c, r):
	return {x = HQ_X0 + (c + 0.5) * CELL, z = HQ_Z0 + (r + 0.5) * CELL}


static func hq_in_server_room_cell(c, r):
	return c >= HQ_SERVER_ROOM.get("c0", NAN) and c <= HQ_SERVER_ROOM.get("c1", NAN) and r >= HQ_SERVER_ROOM.get("r0", NAN) and r <= HQ_SERVER_ROOM.get("r1", NAN)


static func hq_nav():
	return nav_grid


static func hq_machines():
	return machines


static func map_cell_at(x, z):
	var c = floorf((x - HQ_X0) / CELL)
	var r = floorf((z - HQ_Z0) / CELL)
	if c < 0.0 or c >= HQ_COLS or r < 0.0 or r >= HQ_ROWS:
		return {c = c, r = r, token = "#"}
	return {c = c, r = r, token = HQ_MAP[r][c]}


static func cell_key(c, r):
	return Kit.s(c) + "," + Kit.s(r)


static func open_token(token, c, r):
	return not token in SOLID_TOKENS or token == "M" and open_machine_cells.has(cell_key(c, r))


static func safe_token(token):
	return token == "A" or token == "S" or token == "Y"


static func corner_cells(x, z, r):
	var d = maxf(0.0, r)
	return [map_cell_at(x - d, z - d), map_cell_at(x + d, z - d), map_cell_at(x - d, z + d), map_cell_at(x + d, z + d)]


static func hq_touches_safe_area(x, z, radius = 0.0):
	if radius == null:
		radius = 0.0
	return safe_token(map_cell_at(x, z).get("token")) or corner_cells(x, z, radius).any(func(m): return safe_token(m.get("token")))


static func hq_walk(x = null, z = null, radius = 0.0):
	if radius == null:
		radius = 0.0
	return corner_cells(x, z, radius).all(func(m): return open_token(m.get("token"), m.get("c"), m.r))


static func add_blocker(x, z, hx, hz, top = WALL_H, standable = false):
	if top == null:
		top = WALL_H
	if standable == null:
		standable = false
	var b = {
		x = x, z = z, hx = hx, hz = hz, axx = 1.0, axz = 0.0, azx = 0.0, azz = 1.0, rad = Kit.hypot(hx, hz),
		top = top, standable = standable,
	}
	blockers.append(b)
	return b


static func blocked_at(x, z, radius = 3.5):
	for b in Coll.near_at(blockers, x, z, radius):
		if absf(x - b.x) <= b.get("hx") + radius and absf(z - b.z) <= b.get("hz") + radius:
			return true
	return false


static func rebuild_blocker_index():
	blocker_index.rebuild.call()


static func gather_blockers(x, z, radius, moving = true):
	return blocker_index.gather.call(x, z, radius, moving)


static func hq_resolve(pos = null, radius = null, feet_y = 0.0):
	if feet_y == null:
		feet_y = 0.0
	Coll.resolve_blockers(pos, radius, feet_y, gather_blockers(pos.x, pos.z, radius))
	Doors.resolve_doors(doors, pos, radius)


static func hq_ground_height(x, z, feet_y):
	return Coll.blockers_ground_height(x, z, feet_y, gather_blockers(x, z, 2.0, false))


static func hq_seg_hits_wall(x0, z0, x1, z1, ignored_machine_cells = null):
	var dist = Kit.hypot(x1 - x0, z1 - z0)
	var steps = maxf(1.0, ceilf(dist / (CELL * 0.3)))
	for i in range(1, Kit.count(steps, true)):
		var k = i / steps
		var cell = map_cell_at(x0 + (x1 - x0) * k, z0 + (z1 - z0) * k)
		if cell.get("token") == "M" and (cell_key(cell.get("c"), cell.r) in ignored_machine_cells if ignored_machine_cells else null):
			continue
		if not open_token(cell.get("token"), cell.get("c"), cell.r):
			return true
	return false


static func hq_door_blocks_shot(x0, z0, x1, z1):
	return Doors.door_blocks_shot(doors, x0, z0, x1, z1, 0.0)


static func hq_door_clamp_shot(b):
	return Doors.door_clamp_shot(doors, b)


static func hq_door_of(kind):
	return Kit.find(doors, func(d): return d.get("kind") == kind)


static func box(parent, mat, sx, sy, sz, x, y, z, shadow = true):
	var m = Msh.new(Geo.box(sx, sy, sz), mat)
	m.position = Vector3(x, y, z)
	m.cast_shadow = Kit.truthy(shadow)
	m.receive_shadow = Kit.truthy(shadow)
	parent.add(m)
	return m


static func marker_at(p, color, ri = 6.5, ro = 8.5):
	var m = Msh.new(Geo.ring(ri, ro, 24.0), Mtl.basic({color = color, transparent = true, opacity = 0.42, side = Mtl.DOUBLE_SIDE, toneMapped = false}))
	m.rotation.x = -PI / 2.0
	m.position = Vector3(p.x, 0.18, p.z)
	m.visible = false
	world_root.add(m)
	return m


static func record_prop(kind, x, z, hx = 0.0, hz = 0.0, top = 0.0, solid = false, standable = solid):
	if hx == null:
		hx = 0.0
	if hz == null:
		hz = 0.0
	if top == null:
		top = 0.0
	if standable == null:
		standable = solid
	prop_records.append({kind = kind, x = x, z = z, hx = hx, hz = hz, top = top, solid = solid, standable = standable})
	return add_blocker(x, z, hx, hz, top, standable) if solid else null


static func add_door(m, spec):
	var rig = Doors.build_split_door(world_root, m.get("body"), spec.x, (WALL_H - 2.0) / 2.0, spec.z, spec.get("sx"), WALL_H - 2.0, spec.get("sz"))
	var lamp_mat = Mtl.basic({color = Doors.DOOR_LOCKED_COLOR, toneMapped = false})
	var lamps = Doors.build_door_side_lights(world_root, spec.x, spec.z, spec.get("sx"), spec.get("sz"), CELL, WALL_H, lamp_mat)
	var d = {
		kind = spec.get("kind"), panel = rig.get("panel"), rig = rig, leaves = rig.get("leaves"),
		lamps = lamps, open = 0.0, target = 0.0, cx = spec.x, cz = spec.z, ew = not rig.get("horizontal"),
		hx = spec.get("sx") / 2.0, hz = spec.get("sz") / 2.0, cell = CELL, linger = 0.0,
		sealed = not (not spec.get("sealed")), locked = not (not spec.get("locked")),
		lockedInit = not (not spec.get("locked")),
		blocker = {
			x = spec.x, z = spec.z, hx = spec.get("sx") / 2.0, hz = spec.get("sz") / 2.0, axx = 1.0, axz = 0.0,
			azx = 0.0, azz = 1.0, rad = Kit.hypot(spec.get("sx"), spec.get("sz")) / 2.0, top = WALL_H,
			standable = false,
		},
	}
	doors.append(d)
	return d


static func build_broken_door(m, spec, static_props):
	var g = Grp.new()
	g.position = Vector3(spec.x, 0.0, spec.z)
	var horizontal = spec.get("sx", NAN) > spec.get("sz", NAN)
	var leaf = box(g, m.get("body"), spec.get("sx") * 0.97, WALL_H - 4.0, spec.get("sz") * 0.9, 0.0, (WALL_H - 4.0) / 2.0, 0.0)
	leaf.rotation["x" if horizontal else "z"] = 0.06
	box(g, m.get("steel"), spec.get("sx") if horizontal else 2.4, 2.4, 2.4 if horizontal else spec.get("sz"), 0.0, WALL_H - 3.0, 0.0)
	box(g, m.get("dead"), 6.0 if horizontal else 1.2, 1.2, 1.2 if horizontal else 6.0, 0.0, WALL_H - 5.4, 0.0, false)
	for s in [-1.0, 1.0]:
		var y = 6.0 + Kit.rnd() * 8.0
		box(g, m.get("steel"), 3.0 if horizontal else 1.4, 1.4, 1.4 if horizontal else 3.0, s * spec.get("sx") * 0.3 if horizontal else 0.0, y, 0.0 if horizontal else s * spec.get("sz") * 0.3)
	world_root.add(g)
	record_prop("broken-door", spec.x, spec.z, 0.0, 0.0, WALL_H, false)
	return g


static func build_furniture(m, static_props):
	var detail = func(sx, sy, sz, x, y, z, mat):
		var mesh = Msh.new(Geo.box(sx, sy, sz), mat)
		mesh.position = Vector3(x, y, z)
		mesh.receive_shadow = true
		static_props.append(mesh)
		furniture_detail_count += 1.0
		return mesh
	var put = func(mesh, x, z, sx, sy, sz, kind, standable = true):
		mesh.position = Vector3(x, 0.0, z)
		static_props.append(mesh)
		record_prop(kind, x, z, sx / 2.0, sz / 2.0, sy, true, standable)
	var office_chair = func(x, z, face):
		var mk = func(geo, mat, dx, y, dz):
			var m2 = Msh.new(geo, mat)
			m2.position = Vector3(x + dx, y, z + dz)
			m2.receive_shadow = true
			static_props.append(m2)
			return m2
		mk.call(Geo.cylinder(2.9, 3.2, 0.7, 8.0), m.get("ink"), 0.0, 0.35, 0.0)
		mk.call(Geo.box(1.2, 3.4, 1.2), m.get("steel"), 0.0, 2.1, 0.0)
		mk.call(Geo.box(5.6, 1.0, 5.4), m.get("body"), 0.0, 4.3, 0.0)
		mk.call(Geo.box(5.4, 5.0, 1.1), m.body, 0.0, 7.1, -face * 2.4).rotation.x = face * 0.13
	for _e1 in FURNITURE:
		var kind = _e1[0]
		var c = _e1[1]
		var r = _e1[2]
		var sx = _e1[3]
		var sy = Kit.at(_e1, 4)
		var sz = Kit.at(_e1, 5)
		var p = hq_cell_pos(c, r)
		if kind == "desk":
			put.call(FuturisticDesk.build_futuristic_desk_mesh(sx, sy, sz), p.x, p.z, sx, sy, sz, "desk")
			detail.call(minf(12.0, sx * 0.3), 3.8, 0.75, p.x, sy + 1.9, p.z - sz * 0.18, m.get("screen"))
			detail.call(minf(15.0, sx * 0.38), 0.8, 3.0, p.x, sy + 0.45, p.z - sz * 0.18, m.get("steel"))
			detail.call(3.2, 1.6, 4.2, p.x + sx * 0.34, sy + 0.8, p.z + sz * 0.22, m.get("ink"))
			var chair = FuturisticChair.build_futuristic_chair_mesh(minf(5.0, sz * 0.35))
			chair.position = Vector3(p.x, 0.0, p.z + sz * 0.5 + 2.0)
			chair.rotation.y = PI
			static_props.append(chair)
		elif kind == "deskbank":
			record_prop("desk-bank", p.x, p.z, sx / 2.0, sz / 2.0, sy, true)
			var seats = maxf(1.0, floorf(sx / 20.0 + 0.5))
			var unit = sx / seats
			var deep = sz / 2.0 - 1.4
			for s in [-1.0, 1.0]:
				for i in Kit.count(seats):
					var dx = -sx / 2.0 + unit * (i + 0.5)
					var d = FuturisticDesk.build_futuristic_desk_mesh(unit - 1.4, sy, deep)
					d.position = Vector3(p.x + dx, 0.0, p.z + s * (sz / 4.0 + 0.35))
					d.rotation.y = 0.0 if s > 0.0 else PI
					static_props.append(d)
					office_chair.call(p.x + dx, p.z + s * (sz / 2.0 + 3.6), -s)
					detail.call(2.4, 1.7, 2.4, p.x + dx + unit * 0.3, sy + 0.85, p.z + s * (sz / 4.0 - 2.2), m.get("steel"))
			detail.call(sx, 4.4, 1.4, p.x, sy + 2.2, p.z, m.get("panel"))
			detail.call(sx - 3.0, 1.2, 2.8, p.x, 1.7, p.z, m.get("ink"))
		elif kind == "meeting":
			put.call(FuturisticMeetingTable.build_futuristic_meeting_table_mesh(sx, sy, sz), p.x, p.z, sx, sy, sz, "meeting-table")
			detail.call(sx * 0.55, 0.7, minf(5.0, sz * 0.25), p.x, sy + 0.45, p.z, m.get("screen"))
			for x in [-sx * 0.32, sx * 0.32]:
				detail.call(3.5, 0.9, 3.5, p.x + x, sy + 0.55, p.z, m.get("steel"))
			var seats = maxf(2.0, floorf(sx / 24.0 + 0.5))
			for s in [-1.0, 1.0]:
				for i in Kit.count(seats):
					office_chair.call(p.x - sx / 2.0 + sx / seats * (i + 0.5), p.z + s * (sz / 2.0 + 3.4), -s)
		elif kind == "printer":
			put.call(FuturisticCupboard.build_futuristic_cupboard_mesh(sx, sy * 0.62, sz), p.x, p.z, sx, sy, sz, "printer", false)
			detail.call(sx * 0.9, sy * 0.32, sz * 0.86, p.x, sy * 0.78, p.z, m.get("ink"))
			detail.call(sx * 0.62, 0.5, sz * 0.5, p.x, sy * 0.63, p.z + sz * 0.1, m.get("panel"))
			detail.call(sx * 0.3, 0.7, 2.2, p.x + sx * 0.28, sy + 0.35, p.z - sz * 0.2, m.get("screen"))
		elif kind == "cooler":
			put.call(FuturisticCupboard.build_futuristic_cupboard_mesh(sx, sy * 0.6, sz), p.x, p.z, sx, sy, sz, "water-cooler", false)
			detail.call(sx * 0.66, sy * 0.42, sz * 0.66, p.x, sy * 0.79, p.z, m.get("white"))
			detail.call(sx * 0.5, 0.6, 2.4, p.x, sy * 0.5, p.z + sz * 0.4, m.get("steel"))
		elif kind == "filecab":
			put.call(FuturisticCupboard.build_futuristic_cupboard_mesh(sx, sy, sz), p.x, p.z, sx, sy, sz, "file-cabinet", false)
			for i in 3:
				detail.call(sx * 0.86, sy * 0.26, 0.6, p.x, sy * (0.2 + i * 0.3), p.z + sz / 2.0 + 0.3, m.get("panel"))
				detail.call(sx * 0.32, 0.55, 0.9, p.x, sy * (0.2 + i * 0.3), p.z + sz / 2.0 + 0.7, m.get("steel"))
		elif kind == "coffee":
			put.call(FuturisticBench.build_futuristic_bench_mesh(sx, sy, sz), p.x, p.z, sx, sy, sz, "coffee-table")
			detail.call(sx * 0.9, 0.5, sz * 0.9, p.x, sy + 0.25, p.z, m.get("ink"))
			detail.call(3.2, 1.1, 3.2, p.x - sx * 0.22, sy + 0.8, p.z, m.get("white"))
		elif kind == "cupboard":
			record_prop("cupboard", p.x, p.z, sx / 2.0, sz / 2.0, sy, true)
			var along = sx >= sz
			var long_len = sx if along else sz
			var short_len = sz if along else sx
			var n = maxf(1.0, minf(5.0, floorf(float(long_len) / short_len + 0.5)))
			var unit = long_len / n
			for i in Kit.count(n):
				var off = -long_len / 2.0 + unit * (i + 0.5)
				var cab = FuturisticCupboard.build_futuristic_cupboard_mesh(unit if along else short_len, sy, short_len if along else unit)
				cab.position = Vector3(p.x + off if along else p.x, 0.0, p.z if along else p.z + off)
				static_props.append(cab)
			detail.call(sx + 1.0, 1.0, sz + 1.0, p.x, sy + 0.5, p.z, m.get("steel"))
			var marks = maxf(2.0, minf(6.0, floorf((sx + sz) / 18.0 + 0.5)))
			for i in Kit.count(marks):
				var k = (i + 0.5) / marks - 0.5
				detail.call(5.0 if sx >= sz else 0.7, 2.2, 0.7 if sx >= sz else 5.0, p.x + (k * sx * 0.8 if sx >= sz else sx / 2.0 + 0.4), sy * 0.63, p.z + (sz / 2.0 + 0.4 if sx >= sz else k * sz * 0.8), m.get("hazard") if i == 0.0 else m.get("panel"))
		elif kind == "console":
			put.call(FuturisticConsole.build_futuristic_console_mesh(sx, sy, sz), p.x, p.z, sx, sy, sz, "console")
			detail.call(sx * 0.62, 0.7, 1.0, p.x, sy + 0.35, p.z + sz * 0.28, m.get("screen"))
		elif kind == "crate":
			put.call(FuturisticCrate.build_futuristic_crate_mesh(sx, sy, sz), p.x, p.z, sx, sy, sz, "crate")
			for x in [-sx * 0.32, sx * 0.32]:
				detail.call(1.0, sy + 0.5, sz + 0.6, p.x + x, sy / 2.0, p.z, m.get("steel"))
		elif kind == "planter":
			put.call(FuturisticPlanter.build_futuristic_planter_mesh(sx, sy, sz), p.x, p.z, sx, sy, sz, "planter")
		elif kind == "sofa":
			put.call(FuturisticSofa.build_futuristic_sofa_mesh(sx, sy, sz), p.x, p.z, sx, sy, sz, "sofa")
			for x in [-sx / 2.0 + 1.0, sx / 2.0 - 1.0]:
				detail.call(2.0, sy * 0.72, sz + 0.7, p.x + x, sy * 0.36, p.z, m.get("steel"))
		elif kind == "bench":
			put.call(FuturisticBench.build_futuristic_bench_mesh(sx, sy, sz), p.x, p.z, sx, sy, sz, "bench")
			detail.call(sx - 2.0, 0.7, sz + 0.7, p.x, sy + 0.35, p.z, m.get("panel"))


static func build_restroom(m, static_props):
	var r = RESTROOM
	var detail = func(sx, sy, sz, x, y, z, mat, shadow = false):
		var m2 = Msh.new(Geo.box(sx, sy, sz), mat)
		m2.position = Vector3(x, y, z)
		m2.cast_shadow = Kit.truthy(shadow)
		m2.receive_shadow = true
		static_props.append(m2)
		furniture_detail_count += 1.0
		return m2
	var solid_prop = func(kind, x, z, hx, hz, top): return record_prop(kind, x, z, hx, hz, top, true, false)
	var wall_w = hq_cell_pos(r.get("c0"), r.get("r0")).x - CELL / 2.0
	var wall_e = hq_cell_pos(r.get("c1"), r.get("r0")).x + CELL / 2.0
	var z_n = hq_cell_pos(r.get("c0"), r.get("r0")).z - CELL / 2.0
	var z_s = hq_cell_pos(r.get("c0"), r.get("r1")).z + CELL / 2.0
	detail.call(1.2, 9.0, z_s - z_n, wall_w + 0.6, 4.5, (z_n + z_s) / 2.0, m.get("white"))
	detail.call(1.2, 9.0, z_s - z_n, wall_e - 0.6, 4.5, (z_n + z_s) / 2.0, m.get("white"))
	detail.call(wall_e - wall_w, 9.0, 1.2, (wall_w + wall_e) / 2.0, 4.5, z_n + 0.6, m.get("white"))
	var stall_ajar = [0.26, 0.05, 0.2, 0.04, 0.24]
	var stall_x = hq_cell_pos(47.5, 0.0).x
	var stall_hx = 13.0
	var stall_hz = 12.0
	for i in r.get("stalls").size():
		var r2 = r.get("stalls")[i]
		var z = hq_cell_pos(47.5, r2).z
		solid_prop.call("toilet-stall", stall_x, z, stall_hx, stall_hz, 20.0)
		detail.call(stall_hx * 2.0, 20.0, 3.0, stall_x, 10.0, z - 14.0, m.get("panel"), true)
		if i == r.get("stalls").size() - 1.0:
			detail.call(stall_hx * 2.0, 20.0, 3.0, stall_x, 10.0, z + 14.0, m.get("panel"), true)
		detail.call(2.2, 20.0, 5.0, stall_x - stall_hx, 10.0, z + stall_hz - 2.5, m.get("panel"), true)
		var hinge = Grp.new()
		hinge.position = Vector3(stall_x - stall_hx, 0.0, z - stall_hz + 2.0)
		var leaf = Msh.new(Geo.box(1.4, 15.0, 16.0), m.get("body"))
		leaf.position = Vector3(0.0, 10.0, 8.0)
		leaf.cast_shadow = true
		hinge.add(leaf)
		var tag = Msh.new(Geo.box(2.0, 1.8, 1.8), m.get("amber"))
		tag.position = Vector3(-1.2, 12.5, 14.5)
		hinge.add(tag)
		hinge.rotation.y = -stall_ajar[fmod(i, stall_ajar.size())]
		static_props.append(hinge)
		furniture_detail_count += 1.0
		detail.call(6.5, 6.0, 8.0, stall_x + 4.5, 3.0, z, m.get("white"))
		detail.call(8.0, 1.8, 9.5, stall_x + 4.5, 6.9, z, m.get("white"))
		detail.call(3.2, 9.0, 10.0, stall_x + 9.5, 4.5, z, m.get("white"))
		detail.call(1.4, 2.2, 2.2, stall_x + 8.0, 10.0, z, m.get("steel"))
		detail.call(2.0, 3.0, 1.2, stall_x + 2.0, 6.0, z + stall_hz - 3.5, m.get("steel"))
		detail.call(2.4, 2.4, 1.2, stall_x - 3.0, 12.0, z + stall_hz - 3.0, m.get("steel"))
	var basin_x = hq_cell_pos(r.get("c0"), 0.0).x - 2.0
	for r2 in r.get("basins"):
		var z = hq_cell_pos(r.get("c0"), r2).z
		var s = FuturisticSink.build_futuristic_sink_mesh(11.0, 10.0, 11.0)
		s.position = Vector3(basin_x, 0.0, z)
		static_props.append(s)
		solid_prop.call("washbasin", basin_x, z, 5.0, 6.0, 10.0)
		detail.call(2.4, 1.2, 4.0, basin_x + 1.5, 10.4, z, m.get("steel"))
	var bz0 = hq_cell_pos(r.get("c0"), r.get("basins")[0]).z
	var bz1 = hq_cell_pos(r.get("c0"), r.get("basins")[r.get("basins").size() - 1]).z
	detail.call(9.0, 1.4, bz1 - bz0 + 20.0, basin_x - 0.5, 9.6, (bz0 + bz1) / 2.0, m.get("panel"))
	detail.call(1.1, 9.0, bz1 - bz0 + 18.0, wall_w + 1.4, 15.5, (bz0 + bz1) / 2.0, m.get("screen"))
	detail.call(3.6, 1.0, bz1 - bz0 + 18.0, wall_w + 2.6, 21.5, (bz0 + bz1) / 2.0, m.get("steel"))
	for r2 in r.get("urinals"):
		var z = hq_cell_pos(r.get("c0"), r2).z
		solid_prop.call("urinal", basin_x - 1.0, z, 4.5, 5.0, 11.0)
		detail.call(6.0, 8.0, 7.0, basin_x - 1.5, 8.0, z, m.get("white"))
		detail.call(6.0, 3.0, 8.5, basin_x - 1.5, 12.6, z, m.get("white"))
		detail.call(1.6, 1.6, 1.6, wall_w + 2.0, 16.5, z, m.get("steel"))
		detail.call(1.2, 14.0, 12.0, basin_x - 3.0, 9.0, z - 7.0, m.get("panel"), true)
	detail.call(1.2, 14.0, 12.0, basin_x - 3.0, 9.0, hq_cell_pos(r.get("c0"), r.get("urinals")[r.get("urinals").size() - 1]).z + 7.0, m.get("panel"), true)
	var bin_p = hq_cell_pos(48.0, 14.0)
	solid_prop.call("restroom-bin", bin_p.x, bin_p.z, 4.5, 4.5, 10.0)
	detail.call(8.0, 10.0, 8.0, bin_p.x, 5.0, bin_p.z, m.get("ink"))
	detail.call(9.0, 1.2, 9.0, bin_p.x, 10.6, bin_p.z, m.get("steel"))
	for r2 in [15.0, 17.0]:
		var z = hq_cell_pos(r.get("c0"), r2).z
		detail.call(2.2, 4.5, 6.0, wall_w + 1.1, 14.0, z, m.get("steel"))
	var drain = hq_cell_pos(46.0, 21.0)
	detail.call(5.0, 0.5, 5.0, drain.x, 0.45, drain.z, m.get("steel"))


static func build_servers(m, static_props):
	null
	for r in Kit.count(HQ_ROWS):
		for c in Kit.count(HQ_COLS):
			if HQ_MAP[r][c] != "C":
				continue
			var p = hq_cell_pos(c, r)
			var bank = []
			var static_props2 = bank
			var rack = Msh.new(Geo.box(CELL - 2.5, 19.0, CELL - 2.5), m.get("ink"))
			rack.position = Vector3(p.x, 9.5, p.z)
			rack.cast_shadow = true
			rack.receive_shadow = true
			static_props2.append(rack)
			for y in [5.0, 10.0, 15.0]:
				var led = Msh.new(Geo.box(CELL - 6.0, 0.7, 0.8), m.get("amber"))
				led.position = Vector3(p.x, y, p.z - CELL / 2.0 + 1.4)
				static_props2.append(led)
				server_detail_count += 1.0
				for x in [-CELL * 0.27, CELL * 0.27]:
					var latch = Msh.new(Geo.box(0.65, 2.4, 0.9), m.get("steel"))
					latch.position = Vector3(p.x + x, y, p.z - CELL / 2.0 + 1.2)
					static_props2.append(latch)
					server_detail_count += 1.0
			for x in [-CELL / 2.0 + 1.3, CELL / 2.0 - 1.3]:
				var rail = Msh.new(Geo.box(1.1, 20.5, 1.1), m.get("steel"))
				rail.position = Vector3(p.x + x, 10.25, p.z - CELL / 2.0 + 1.2)
				static_props2.append(rail)
				server_detail_count += 1.0
			var cap = Msh.new(Geo.box(CELL - 1.0, 1.1, CELL - 1.0), m.get("body"))
			cap.position = Vector3(p.x, 19.7, p.z)
			cap.receive_shadow = true
			static_props2.append(cap)
			server_detail_count += 1.0
			var panel = Msh.new(Geo.box(CELL - 6.0, 5.0, 0.8), m.get("screen"))
			panel.position = Vector3(p.x, 16.0, p.z - CELL / 2.0 + 1.1)
			world_root.add(panel)
			server_panels.append(panel)
			var g = Grp.new()
			for m2 in bank:
				g.add(m2)
			Occlusion.weld_occluder(HQ_OCC, world_root, g, {x = p.x, z = p.z, radius = CELL / 2.0 + 1.0, top = 20.3})
			add_blocker(p.x, p.z, CELL / 2.0, CELL / 2.0, 19.0)


static func build_upload_console(m):
	var g = Grp.new()
	g.position = Vector3(UPLOAD_CONSOLE.x, 0.0, UPLOAD_CONSOLE.z)
	box(g, m.get("ink"), 9.0, 6.0, CELL - 3.0, 0.0, 3.0, 0.0)
	var top = box(g, m.get("body"), 10.0, 2.0, CELL - 2.0, 0.0, 7.0, 0.0)
	top.rotation.z = -0.12
	upload_console = box(g, m.get("screen"), 0.9, 6.0, 9.0, 4.6, 9.6, 0.0, false)
	upload_console.rotation.z = -0.12
	for z in [-3.5, 0.0, 3.5]:
		box(g, m.get("amber"), 0.9, 1.0, 1.4, 4.9, 5.2, z, false)
	world_root.add(g)
	record_prop("upload-console", UPLOAD_CONSOLE.x, UPLOAD_CONSOLE.z, 5.0, CELL / 2.0 - 1.0, 10.0, true)
	upload_marker = CampCommon.build_stand_marker(world_root, HQ_UPLOAD.x, HQ_UPLOAD.z, Palette.PAL.amber)


static func build_hack_console(m):
	var g = Grp.new()
	g.position = Vector3(HACK_CONSOLE.x, 0.0, HACK_CONSOLE.z)
	box(g, m.get("ink"), 8.0, 6.0, CELL - 2.0, 0.0, 3.0, 0.0)
	var top = box(g, m.get("body"), 9.0, 2.0, CELL - 1.0, 0.0, 7.0, 0.0)
	top.rotation.z = 0.12
	hack_screen = box(g, m.get("screen"), 0.9, 6.0, 9.0, -4.4, 9.5, 0.0, false)
	hack_screen.rotation.z = 0.12
	for z in [-3.5, 0.0, 3.5]:
		box(g, m.get("amber"), 0.9, 1.0, 1.4, -4.7, 5.2, z, false)
	box(g, m.get("steel"), 3.0, 13.0, 3.0, 3.2, 6.5, -CELL / 2.0 + 2.0)
	world_root.add(g)
	record_prop("hack-console", HACK_CONSOLE.x, HACK_CONSOLE.z, 4.0, CELL / 2.0 - 1.0, 10.0, true)
	hack_marker = CampCommon.build_stand_marker(world_root, HQ_HACK.x, HQ_HACK.z, Palette.PAL.amber)


static func machine_cells(x, z):
	var seed = map_cell_at(x, z)
	var out = {}
	var stack = [[seed.get("c"), seed.r]]
	while stack.size():
		var _d1 = stack.pop_back()
		var c = _d1[0]
		var r = _d1[1]
		var key = cell_key(c, r)
		if out.has(key):
			continue
		if c < 0.0 or c >= HQ_COLS or r < 0.0 or r >= HQ_ROWS:
			continue
		if HQ_MAP[r][c] != "M":
			continue
		out[key] = true
		stack.append_array([[c + 1.0, r], [c - 1.0, r], [c, r + 1.0], [c, r - 1.0]])
	return Kit.list(out).duplicate()


static func build_machines(m):
	for spec in MACHINE_POINTS:
		var rig = SpawnRig.build_spawn_machine_mesh(CELL * 3.0 - 4.0, 19.0, CELL * 3.0 - 4.0)
		rig.group.position = Vector3(spec.x, 0.0, spec.z)
		rig.group.rotation.y = PI / 2.0
		world_root.add(rig.get("group"))
		var half = (CELL * 3.0 - 4.0) / 2.0
		var blocker = record_prop("spawn-machine", spec.x, spec.z, half, half, 19.0, true)
		Occlusion.register_occluder(HQ_OCC, rig.get("group"), {x = spec.x, z = spec.z, radius = half + 2.0, top = 26.0})
		machines.append({
			id = spec.get("id"), group = rig.get("group"), rig = rig, eyeMat = rig.get("eyeMat"),
			coreMat = rig.get("coreMat"), x = spec.x, z = spec.z,
			hatch = {x = spec.get("hatch").x, z = spec.get("hatch").z}, cells = machine_cells(spec.x, spec.z),
			blocker = blocker, hp = 0.0, alive = false, deployed = false, active = false, hitT = 0.0,
		})


static func set_machine_solid(m, solid):
	var i = Kit.index_of(blockers, m.get("blocker")) if Kit.truthy(m.get("blocker")) else -1.0
	if solid and Kit.truthy(m.get("blocker")) and i == -1.0:
		blockers.append(m.get("blocker"))
	if not solid and i != -1.0:
		blockers.remove_at(i)
	for k in m.get("cells"):
		if solid:
			open_machine_cells.erase(Kit.nk(k))
		else:
			open_machine_cells[k] = true
	rebuild_blocker_index()


static func build_sparks(m):
	for i in 16:
		var m2 = Msh.new(Geo.box(0.7, 0.7, 2.4), m.get("spark"))
		m2.visible = false
		world_root.add(m2)
		spark_pool.append(m2)


static func build_world():
	Tex.ground_mode("s6hq", "indoor")
	world_root = Grp.new()
	world_root.name = "stage6-hq"
	var m = {
		"concrete": Mtl.lambert({color = Palette.PAL.concrete}),
		"floor": Mtl.lambert({color = Palette.PAL.panel}), "deck": Mtl.lambert({color = Palette.PAL.ink}),
		"tile": Mtl.lambert({color = Palette.PAL.steel}),
		"body": Mtl.lambert({color = Palette.PAL.gunmetal}),
		"panel": Mtl.lambert({color = Palette.PAL.panel}), "steel": Mtl.lambert({color = Palette.PAL.steel}),
		"ink": Mtl.lambert({color = Palette.PAL.ink}), "hazard": Mtl.lambert({color = Palette.PAL.hazard}),
		"white": Mtl.lambert({color = Palette.PAL.white}),
		"dead": Mtl.basic({color = Palette.PAL.hazard, toneMapped = false}),
		"amber": Mtl.lambert({
			color = Palette.PAL.amberDim, emissive = Palette.PAL.amber,
			emissiveIntensity = Palette.EMISSIVE_MAX * 0.48,
		}),
		"screen": Mtl.lambert({color = Palette.PAL.screenBg, emissive = Palette.PAL.techDim, emissiveIntensity = 0.28}),
		"spark": Mtl.basic({color = Palette.PAL.amber, toneMapped = false}),
	}
	var static_props = []
	var ground_props = []
	var add = func(sx, sy, sz, x, y, z, mat = m.get("concrete")):
		if mat == null:
			mat = m.get("concrete")
		var m2 = Msh.new(Geo.box(sx, sy, sz), mat)
		m2.position = Vector3(x, y, z)
		m2.cast_shadow = true
		m2.receive_shadow = true
		static_props.append(m2)
		return m2
	var add_flat = func(sx, sy, sz, x, y, z, mat = m.get("concrete")):
		var m2 = add.call(sx, sy, sz, x, y, z, mat)
		m2.cast_shadow = false
		return m2
	var base = Msh.new(Geo.box(HQ_COLS * CELL, 1.5, HQ_ROWS * CELL), m.get("concrete"))
	base.position = Vector3(HQ_OX, -0.75, HQ_OZ)
	base.receive_shadow = true
	ground_props.append(base)
	var add_floor = func(c0, r0, c1, r1, mat):
		var a = hq_cell_pos(c0, r0)
		var b = hq_cell_pos(c1, r1)
		var m2 = Msh.new(Geo.box((c1 - c0 + 1.0) * CELL, 0.45, (r1 - r0 + 1.0) * CELL), mat)
		m2.position = Vector3((a.x + b.x) / 2.0, 0.05 if Kit.same(mat, m.get("floor")) else 0.1, (a.z + b.z) / 2.0)
		m2.receive_shadow = true
		ground_props.append(m2)
		return m2
	add_floor.call(1.0, 1.0, 48.0, 33.0, m.get("floor"))
	add_floor.call(10.0, 1.0, 28.0, 4.0, m.get("deck"))
	add_floor.call(45.0, 14.0, 48.0, 27.0, m.get("tile"))
	add_floor.call(1.0, 34.0, 48.0, 48.0, m.get("floor"))
	add_floor.call(18.0, 35.0, 30.0, 48.0, m.get("deck"))
	add_floor.call(32.0, 35.0, 48.0, 48.0, m.get("deck"))
	wall_detail_count = 0.0
	furniture_detail_count = 0.0
	server_detail_count = 0.0
	var is_wall = func(c = null, r = null): return c < 0.0 or c >= HQ_COLS or r < 0.0 or r >= HQ_ROWS or HQ_MAP[r][c] == "#"
	var hq_wall_cells = []
	for r in Kit.count(HQ_ROWS):
		for c in Kit.count(HQ_COLS):
			if HQ_MAP[r][c] != "#":
				continue
			var p = hq_cell_pos(c, r)
			hq_wall_cells.append({c = c, r = r, x = p.x, z = p.z})
			add_blocker(p.x, p.z, CELL / 2.0, CELL / 2.0, WALL_H)
	hq_walls = WallFade.build_fadeable_walls({
		key = HQ_OCC, parent = world_root, cells = hq_wall_cells, cell = CELL, wallH = WALL_H,
		bodyMat = m.get("body"),
		detail = {
			isWall = is_wall, panel = m.get("panel"), steel = m.get("steel"), ink = m.get("ink"),
			accent = m.get("hazard"), accentEvery = 17.0,
		},
	})
	wall_detail_count = hq_walls.get("details")
	for r in Kit.count(HQ_ROWS):
		for c in Kit.count(HQ_COLS):
			if HQ_MAP[r][c] != "@":
				continue
			var p = hq_cell_pos(c, r)
			add_blocker(p.x, p.z, CELL / 2.0, CELL / 2.0, WALL_H)
	build_furniture(m, static_props)
	build_restroom(m, static_props)
	build_servers(m, static_props)
	for spec in BROKEN_DOORS:
		build_broken_door(m, spec, static_props)
	static_batch = Batch.add_merged_static(world_root, ground_props) + Batch.add_merged_static_shadow_aware(world_root, static_props)
	build_upload_console(m)
	build_hack_console(m)
	build_machines(m)
	for spec in DOOR_LAYOUT:
		add_door(m, spec)
	finish_marker = marker_at(HQ_START, Palette.PAL.tech, 9.0, 12.0)
	build_sparks(m)
	cityscape = Cityscape.build_campaign_cityscape(HQ_OX, HQ_OZ, HQ_COLS * CELL / 2.0, HQ_ROWS * CELL / 2.0, {parent = world_root, groundY = CITY_GROUND_Y})
	var lamp_cells = [
		[14.0, 3.0], [40.0, 3.0], [12.0, 9.0], [24.0, 9.0], [40.0, 9.0], [10.0, 20.0], [24.0, 21.0],
		[33.0, 23.0], [42.0, 21.0], [46.0, 20.0], [12.0, 31.0], [30.0, 31.0], [45.0, 31.0], [6.0, 42.0],
		[24.0, 42.0], [40.0, 42.0],
	]
	for _e1 in lamp_cells:
		var c = _e1[0]
		var r = _e1[1]
		var p = hq_cell_pos(c, r)
		var l = Lamp.new(Palette.PAL.amber, 0.42, 150.0)
		l.position = Vector3(p.x, 24.0, p.z)
		world_root.add(l)
		Lighting.register_stage_light(HQ_LIGHTS_KEY, l)
		stage_lights.append(l)
		var bulb = Msh.new(Geo.sphere(1.1, 8.0, 6.0), Mtl.basic({color = Palette.PAL.amber, toneMapped = false}))
		bulb.position = l.position
		world_root.add(bulb)
	nav_grid = Nav.make_nav_grid(HQ_X0, HQ_Z0, CELL, HQ_COLS, HQ_ROWS, func(x = null, z = null): return hq_walk(x, z, 4.0) and not blocked_at(x, z, 3.5))
	rebuild_blocker_index()


static func ensure_hq_world(parent):
	if built:
		return world_root
	built = true
	build_world()
	if parent:
		parent.add(world_root)
	WorldReg.register_campaign_world_root({
		key = HQ_LIGHTS_KEY, root = world_root, lightsKey = HQ_LIGHTS_KEY,
		bounds = {
			x0 = HQ_X0 - 1500.0, x1 = HQ_X0 + HQ_COLS * CELL + 1500.0, z0 = HQ_Z0 - 1500.0,
			z1 = HQ_Z0 + HQ_ROWS * CELL + 1500.0,
		},
		warmupViews = [{x = HQ_START.x, y = 0.0, z = HQ_START.z}],
	})
	return world_root


static func update_hq_doors(dt):
	for d in doors:
		Doors.update_door_motion(d, dt, d.get("target"))
		Doors.set_door_side_light_state(d.get("lamps"), not d.get("sealed") and not d.get("locked"))


static func update_hq_auto_doors(px, pz, dt = 0.0):
	if dt == null:
		dt = 0.0
	for d in doors:
		if d.get("sealed") or d.get("locked"):
			d.target = Doors.door_proximity_target(d, dt, px, pz, CELL, false)
			continue
		d.target = Doors.door_proximity_target(d, dt, px, pz, CELL)


static func unlock_hq_door(kind):
	var d = Kit.find(doors, func(x): return x.get("kind") == kind)
	if d:
		d.locked = false
	return not (not d)


static func set_hack_screen_hacked(on):
	if not hack_screen:
		return
	hack_screen.material = Kit.clone(hack_screen.get("material"))
	hack_screen.material.emissive = Kit.hex(Palette.PAL.tech if on else Palette.PAL.techDim)
	hack_screen.material.emissiveIntensity = 0.5 if on else 0.28


static func set_hack_marker(on):
	if hack_marker:
		hack_marker.visible = not (not on)


static func set_machine_active(id, on):
	var m = Kit.find(machines, func(x): return Kit.same(x.get("id"), id))
	if not m:
		return
	m.active = not (not on)
	m.coreMat.color = Kit.hex(Palette.PAL.tech if on else Palette.PAL.techDim)
	m.eyeMat.color = Kit.hex(0xff2b1f if on else Palette.PAL.steel)


static func deploy_machine(id):
	var m = Kit.find(machines, func(x): return Kit.same(x.get("id"), id))
	if not m or m.get("deployed"):
		return
	m.deployed = true
	m.alive = true
	m.hitT = 0.0
	m.hp = SpawnRig.spawn_machine_hp()
	m.group.visible = true
	set_machine_solid(m, true)
	SpawnRig.reset_spawn_machine(m.get("rig"), true)
	set_machine_active(id, true)


static func kill_machine_visual(id):
	var m = Kit.find(machines, func(x): return Kit.same(x.get("id"), id))
	if not m or not m.get("alive"):
		return
	m.alive = false
	m.active = false
	m.hitT = 0.0
	SpawnRig.wreck_spawn_machine(m.get("rig"))


static func set_upload_marker(on):
	if upload_marker:
		upload_marker.visible = not (not on)


static func set_finish_marker(on):
	if finish_marker:
		finish_marker.visible = not (not on)


static func pulse_hq_markers(dt, t):
	CampCommon.pulse_stand_marker(upload_marker, t * 4.0)
	CampCommon.pulse_stand_marker(hack_marker, t * 4.0, 1.4)
	if Kit.g(finish_marker, "visible"):
		finish_marker.material.opacity = 0.28 + 0.22 * (0.5 + 0.5 * sin(t * 4.0))
		finish_marker.rotation.z += dt * 0.8


static func set_upload_alarm(on):
	if upload_console:
		upload_console.material = Kit.clone(upload_console.get("material"))
		upload_console.material.color = Kit.hex(Palette.PAL.hazard if on else Palette.PAL.screenBg)
		upload_console.material.emissive = Kit.hex(Palette.PAL.hazard if on else Palette.PAL.techDim)
		upload_console.material.emissiveIntensity = Palette.EMISSIVE_MAX if on else 0.28
	for p in server_panels:
		p.material.emissive = Kit.hex(Palette.PAL.hazard if on else Palette.PAL.techDim)
		p.material.emissiveIntensity = 0.6 if on else 0.28


static func set_lockdown_lights(on):
	for l in stage_lights:
		l.color = Kit.hex(Palette.PAL.hazard if on else Palette.PAL.amber)
		l.intensity = 0.5 if on else 0.42


static func hq_sparks(center, sec = 2.5):
	spark_t = maxf(spark_t, sec)
	for i in spark_pool.size():
		var s = spark_pool[i]
		var a = float(i) / spark_pool.size() * PI * 2.0
		s.position = Vector3(center.x + sin(a) * Mth.rand(2.0, 11.0), Mth.rand(4.0, 19.0), center.z + cos(a) * Mth.rand(2.0, 11.0))
		s.rotation.y = a
		s.user_data.vx = sin(a) * Mth.rand(3.0, 10.0)
		s.user_data.vy = Mth.rand(6.0, 15.0)
		s.user_data.vz = cos(a) * Mth.rand(3.0, 10.0)
		s.visible = true


static func update_hq_fx(dt):
	for m in machines:
		if m.get("deployed") and m.get("alive"):
			SpawnRig.update_spawn_machine(m.get("rig"), dt, m.get("active"), m.get("hitT"))
	if spark_t <= 0.0:
		for s in spark_pool:
			s.visible = false
		return
	spark_t = maxf(0.0, spark_t - dt)
	for s in spark_pool:
		s.position.x += Kit.or_(s.user_data.get("vx"), 0.0) * dt
		s.position.y += Kit.or_(s.user_data.get("vy"), 0.0) * dt
		s.position.z += Kit.or_(s.user_data.get("vz"), 0.0) * dt
		s.user_data.vy = Kit.or_(s.user_data.get("vy"), 0.0) - dt * 30.0
		s.rotation.x += dt * 8.0
		if s.position.y < 0.3:
			s.visible = false


static func update_hq_occluders(dt):
	Occlusion.update_stage_occluders(HQ_OCC, dt)


static func reset_hq_visuals():
	Occlusion.reset_stage_occluders(HQ_OCC)
	for d in doors:
		d.open = 0.0
		d.target = 0.0
		d.linger = 0.0
		d.locked = not (not d.get("lockedInit"))
		Doors.update_door_motion(d, 0.0, 0.0)
		Doors.set_door_side_light_state(d.get("lamps"), not d.get("sealed") and not d.get("locked"))
	for m in machines:
		m.alive = false
		m.deployed = false
		m.active = false
		m.hp = 0.0
		m.hitT = 0.0
		m.group.visible = false
		set_machine_solid(m, false)
		SpawnRig.reset_spawn_machine(m.get("rig"), false)
	for m in MACHINE_POINTS:
		set_machine_active(m.get("id"), false)
	set_upload_marker(false)
	set_finish_marker(false)
	set_hack_marker(false)
	set_hack_screen_hacked(false)
	set_upload_alarm(false)
	set_lockdown_lights(false)
	spark_t = 0.0
	for s in spark_pool:
		s.visible = false


static func hq_doors_extra():
	return Nav.door_extra("s6hq", doors)
