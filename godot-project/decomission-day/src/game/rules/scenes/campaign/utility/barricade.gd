extends RefCounted

# port dari src/scenes/campaign/utility/barricade.js

const FuturisticBench = preload("res://src/game/engine/futuristic_bench.gd")
const FuturisticConsole = preload("res://src/game/engine/futuristic_console.gd")
const FuturisticCrate = preload("res://src/game/engine/futuristic_crate.gd")
const FuturisticCupboard = preload("res://src/game/engine/futuristic_cupboard.gd")
const FuturisticDesk = preload("res://src/game/engine/futuristic_desk.gd")
const FuturisticMeetingTable = preload("res://src/game/engine/futuristic_meeting_table.gd")
const FuturisticPlanter = preload("res://src/game/engine/futuristic_planter.gd")
const FuturisticRubble = preload("res://src/game/engine/futuristic_rubble.gd")
const FuturisticSofa = preload("res://src/game/engine/futuristic_sofa.gd")
const FuturisticStall = preload("res://src/game/rules/entities/futuristic_stall.gd")
const Geo = preload("res://src/game/engine/geo.gd")
const Grp = preload("res://src/game/engine/grp.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Msh = preload("res://src/game/engine/msh.gd")
const Mtl = preload("res://src/game/engine/mtl.gd")
const Palette = preload("res://src/game/engine/palette_.gd")

const BARRICADE_TOP := 14.0

static var BUILDERS = null
static var BARRICADE_PILES = null
static var breach_mat = null


static func _boot():
	BUILDERS = {
		crate = FuturisticCrate.build_futuristic_crate_mesh,
		cupboard = FuturisticCupboard.build_futuristic_cupboard_mesh,
		desk = FuturisticDesk.build_futuristic_desk_mesh, sofa = FuturisticSofa.build_futuristic_sofa_mesh,
		bench = FuturisticBench.build_futuristic_bench_mesh,
		planter = FuturisticPlanter.build_futuristic_planter_mesh,
		console = FuturisticConsole.build_futuristic_console_mesh,
		meeting = FuturisticMeetingTable.build_futuristic_meeting_table_mesh,
		stall = FuturisticStall.build_futuristic_stall_mesh,
		rubble = FuturisticRubble.build_futuristic_rubble_mesh,
	}
	BARRICADE_PILES = [
		[
			["crate", 12.0, 8.0, 12.0, 0.0, 0.0, 0.0, 0.0], ["crate", 9.0, 6.0, 9.0, -1.5, 8.0, 1.5, 0.4],
			["crate", 6.0, 4.0, 6.0, 1.5, 10.0, -1.0, 0.9], ["rubble", 6.0, 2.0, 5.0, 3.0, 0.0, -3.0, 0.6],
		],
		[
			["desk", 13.0, 7.0, 10.0, 0.0, 0.0, -1.0, 0.0], ["cupboard", 12.0, 5.0, 6.0, 0.0, 7.0, 1.5, 0.12],
			["cupboard", 10.0, 4.0, 5.0, -0.5, 10.0, -2.0, -0.22], ["crate", 5.0, 4.0, 5.0, 3.5, 0.0, 3.5, 0.5],
		],
		[
			["sofa", 13.0, 6.0, 10.0, 0.0, 0.0, -1.5, 0.0], ["crate", 9.0, 6.0, 9.0, 0.0, 6.0, 1.0, 0.3],
			["bench", 11.0, 5.0, 5.0, -0.5, 9.0, -2.5, 0.15], ["planter", 6.0, 8.0, 6.0, 3.5, 0.0, 3.5, 0.0],
		],
		[
			["meeting", 13.0, 5.0, 11.0, 0.0, 0.0, 0.0, 0.0], ["crate", 8.0, 6.0, 8.0, -2.0, 5.0, 0.0, 0.25],
			["desk", 10.0, 6.0, 7.0, 2.0, 5.0, 1.5, 1.3], ["crate", 5.0, 3.0, 5.0, 3.5, 11.0, -3.0, 0.7],
		],
		[
			["stall", 12.0, 14.0, 2.5, 0.0, 0.0, -4.0, 0.08], ["stall", 12.0, 13.0, 2.5, 0.5, 0.0, -0.5, -0.1],
			["cupboard", 11.0, 12.0, 4.0, -0.5, 0.0, 4.0, 0.05], ["crate", 6.0, 4.0, 6.0, 3.5, 0.0, 0.0, 0.4],
		],
		[
			["cupboard", 6.0, 13.0, 12.0, -3.5, 0.0, 0.0, 0.0],
			["cupboard", 5.0, 11.0, 11.0, 2.0, 0.0, 0.5, 0.1], ["crate", 6.0, 5.0, 6.0, 3.5, 9.0, -2.0, 0.6],
			["rubble", 7.0, 2.0, 6.0, 0.0, 11.0, 2.0, 0.3],
		],
		[
			["console", 12.0, 9.0, 6.0, 0.0, 0.0, -3.5, 0.0], ["bench", 12.0, 6.0, 6.0, 0.0, 0.0, 3.5, 0.0],
			["crate", 8.0, 5.0, 8.0, -1.0, 9.0, -1.0, 0.35], ["desk", 9.0, 5.0, 6.0, 2.0, 6.0, 1.5, 1.25],
		],
		[
			["planter", 9.0, 11.0, 9.0, -2.5, 0.0, -2.5, 0.0], ["crate", 10.0, 7.0, 10.0, 2.0, 0.0, 2.0, 0.2],
			["crate", 7.0, 5.0, 7.0, -3.0, 9.0, 2.5, 0.8], ["bench", 10.0, 5.0, 5.0, 3.0, 7.0, -3.0, 0.5],
		],
	]
	breach_mat = null


static func barricade_blocker(x, z, cell):
	return {
		x = x, z = z, hx = cell / 2.0, hz = cell / 2.0, axx = 1.0, axz = 0.0, azx = 0.0, azz = 1.0,
		rad = Kit.hypot(cell / 2.0, cell / 2.0), top = BARRICADE_TOP, standable = false,
	}


static func build_furniture_pile(out, x, z, seed, on_group = null):
	var h = Kit.u32(seed * 2654435761.0)
	var recipe = fmod(Kit.ushr(h, 5.0), BARRICADE_PILES.size())
	var pile = BARRICADE_PILES[recipe]
	var spin = fmod(Kit.ushr(h, 13.0), 4.0) * (PI / 2.0)
	var jx = (fmod(Kit.ushr(h, 17.0), 5.0) - 2.0) * 0.5
	var jz = (fmod(Kit.ushr(h, 21.0), 5.0) - 2.0) * 0.5
	var cs = cos(spin)
	var sn = sin(spin)
	var group = Grp.new() if on_group else null
	for _e1 in pile:
		var kind = _e1[0]
		var sx = _e1[1]
		var sy = _e1[2]
		var sz = _e1[3]
		var dx = Kit.at(_e1, 4)
		var dy = Kit.at(_e1, 5)
		var dz = Kit.at(_e1, 6)
		var ry = Kit.at(_e1, 7)
		var m = BUILDERS[kind].call(sx, sy, sz)
		m.position = Vector3(x + jx + dx * cs - dz * sn, dy, z + jz + dx * sn + dz * cs)
		m.rotation.y = ry + spin
		if group:
			group.add(m)
		else:
			out.append(m)
	if group:
		on_group.call(group)
	return {recipe = recipe, kinds = pile.map(func(e): return e[0])}


static func build_wall_breach(out, x, z, dir, cell, wall_h, thickness = cell * 0.9):
	if thickness == null:
		thickness = cell * 0.9
	if not breach_mat:
		breach_mat = Mtl.lambert({color = Palette.PAL.concrete})
	var ew = dir == "ew"
	for side in [-1.0, 1.0]:
		for _e1 in [[0.55, 0.72], [0.3, 0.4], [0.8, 0.22]]:
			var t = _e1[0]
			var hy = _e1[1]
			var stub = Msh.new(Geo.box(thickness if ew else 2.0 * t, wall_h * hy, 2.0 * t if ew else thickness), breach_mat)
			stub.position = Vector3(x if ew else x + side * (cell / 2.0 - t), wall_h * hy / 2.0, z + side * (cell / 2.0 - t) if ew else z)
			out.append(stub)
