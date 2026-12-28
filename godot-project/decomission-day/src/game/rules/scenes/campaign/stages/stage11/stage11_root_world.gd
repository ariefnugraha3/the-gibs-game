extends RefCounted

# port dari src/scenes/campaign/stages/stage11/rootWorld.js

const Batch = preload("res://src/game/engine/batch.gd")
const CampCommon = preload("res://src/game/rules/scenes/campaign/utility/camp_common.gd")
const Cfg = preload("res://src/game/engine/cfg.gd")
const Coll = preload("res://src/game/engine/coll.gd")
const Geo = preload("res://src/game/engine/geo.gd")
const Grp = preload("res://src/game/engine/grp.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Lamp = preload("res://src/game/engine/lamp.gd")
const Lighting = preload("res://src/game/engine/lighting.gd")
const Msh = preload("res://src/game/engine/msh.gd")
const Mtl = preload("res://src/game/engine/mtl.gd")
const Nav = preload("res://src/game/engine/nav.gd")
const Occlusion = preload("res://src/game/engine/occlusion.gd")
const Palette = preload("res://src/game/engine/palette_.gd")
const Rig = preload("res://src/game/engine/rig.gd")
const SpawnRig = preload("res://src/game/rules/entities/spawn_rig.gd")
const Stage11RootDisplay = preload("res://src/game/rules/scenes/campaign/stages/stage11/stage11_root_display.gd")
const Tex = preload("res://src/game/engine/tex.gd")
const WorldReg = preload("res://src/game/engine/world_reg.gd")

const STAGE11_ROOT_LIGHTS_KEY := "campaign-11-root"
const S11_ARENA := {x = 13000.0, z = 0.0, radius = 315.0}
const S11_ARENA_FLOOR := {centerY = -1.0, height = 5.0, ringY = 1.5, ringTube = 3.2}
const S11_ROOT_CORRIDOR_METERS := 100.0
const S11_ROOT_ENCOUNTER_METER := 50.0
const INSERT_DAIS_TOP := 8.8
const INSERT_DAIS_UPPER_RADIUS := 51.0
const INSERT_DAIS_UPPER_BASE_RADIUS := 57.0
const INSERT_DAIS_LOWER_TOP := 6.0
const INSERT_DAIS_LOWER_TOP_RADIUS := 58.0
const INSERT_DAIS_FLOOR_RADIUS := 64.0
const INSERT_FLOOR_SIZE := 26.0
const INSERT_FLOOR_HEIGHT := 0.8
const INSERT_FLOOR_Y := INSERT_DAIS_TOP + INSERT_FLOOR_HEIGHT * 0.5 + 0.04
const INSERT_STAND_MARKER_Y := INSERT_DAIS_TOP + INSERT_FLOOR_HEIGHT + 0.06
const SCREEN_FRAME_DEPTH := 3.2
const SCREEN_FRAME_OFFSET := 2.1
const SCREEN_FACE := SCREEN_FRAME_OFFSET + SCREEN_FRAME_DEPTH * 0.5 + 0.08
const SCREEN_BEZEL_MARGIN := 3.5
const S11_CONSOLE_SCREEN := {
	dx = 21.0, y = 36.0, h = 22.0, w = 24.0, bezelH = 22.0 + SCREEN_BEZEL_MARGIN,
	bezelW = 24.0 + SCREEN_BEZEL_MARGIN, face = SCREEN_FACE,
}
const S11_ROOT_OCC := "campaign-11-root"

static var S11_WARDEN_SURFACE = null
static var S11_AUTHORITY_GATE = null
static var S11_ROOT_START = null
static var S11_ROOT_ENCOUNTER = null
static var S11_DOOR_TERMINAL = null
static var S11_DOOR_STAND = null
static var S11_INSERT = null
static var S11_INSERT_STAND = null
static var S11_WARDEN_HOME = null
static var BOUNDS = null
static var ARENA_R = null
static var built = null
static var root = null
static var nav = null
static var authority_door = null
static var authority_door_open = null
static var authority_door_t = null
static var door_hack_marker = null
static var console_marker = null
static var console_floor_marker = null
static var broadcast_core = null
static var door_terminal_screen = null
static var door_terminal_core = null
static var drive_slot_glow = null
static var broadcast_beacon = null
static var upload_display = null
static var upload_display_stalled = null
static var door_terminal_glyphs = null
static var console_screens = null
static var console_data_bars = null
static var broadcast_rings = null
static var broadcast_orbiters = null
static var upload_visual = null
static var raw_meshes = null
static var welded_meshes = null
static var blockers = null
static var approach_machines = null
static var lights = null
static var semantic = null
static var mats = null


static func _boot():
	S11_WARDEN_SURFACE = {
		groundY = S11_ARENA_FLOOR.get("centerY") + S11_ARENA_FLOOR.get("height") / 2.0,
		hazardY = S11_ARENA_FLOOR.get("ringY") + S11_ARENA_FLOOR.get("ringTube") + 0.2,
	}
	S11_AUTHORITY_GATE = {x = S11_ARENA.x + S11_ARENA.get("radius"), z = 0.0}
	S11_ROOT_START = {x = S11_AUTHORITY_GATE.x + S11_ROOT_CORRIDOR_METERS * Cfg.CAMP_M, z = 0.0}
	S11_ROOT_ENCOUNTER = {x = S11_ROOT_START.x - S11_ROOT_ENCOUNTER_METER * Cfg.CAMP_M, z = 0.0}
	S11_DOOR_TERMINAL = {x = S11_AUTHORITY_GATE.x + 34.0, z = -69.0}
	S11_DOOR_STAND = {x = S11_AUTHORITY_GATE.x + 48.0, z = -69.0}
	S11_INSERT = {x = S11_ARENA.x, z = S11_ARENA.z}
	S11_INSERT_STAND = {x = S11_INSERT.x + 31.0, z = S11_INSERT.z}
	S11_WARDEN_HOME = {x = S11_ARENA.x - 165.0, z = 0.0}
	BOUNDS = {x0 = 12590.0, x1 = S11_ROOT_START.x + 120.0, z0 = -470.0, z1 = 470.0}
	ARENA_R = S11_ARENA.get("radius")
	built = false
	root = null
	nav = null
	authority_door = null
	authority_door_open = false
	authority_door_t = 0.0
	door_hack_marker = null
	console_marker = null
	console_floor_marker = null
	broadcast_core = null
	door_terminal_screen = null
	door_terminal_core = null
	drive_slot_glow = null
	broadcast_beacon = null
	upload_display = null
	upload_display_stalled = false
	door_terminal_glyphs = []
	console_screens = []
	console_data_bars = []
	broadcast_rings = []
	broadcast_orbiters = []
	upload_visual = 0.0
	raw_meshes = 0.0
	welded_meshes = 0.0
	blockers = []
	approach_machines = []
	lights = []
	semantic = {}
	mats = {}


static func material(name_, color, opts = {}):
	if opts == null:
		opts = {}
	if not Kit.at(mats, name_):
		mats[name_] = Mtl.lambert({
			color = color, emissive = Kit.or_(Kit.g(opts, "emissive"), 0.0),
			emissiveIntensity = minf(Palette.EMISSIVE_MAX, Kit.or_(opts.get("emissiveIntensity"), 0.0)),
			transparent = not (not opts.get("transparent")),
			opacity = 1.0 if Kit.g(opts, "opacity") == null else opts.get("opacity"),
			depthWrite = true if opts.get("depthWrite") == null else not (not opts.get("depthWrite")),
			flatShading = true if opts.get("flatShading") == null else not (not opts.get("flatShading")),
		})
	return mats[name_]


static func basic_material(name_, color, opts = {}):
	if not Kit.at(mats, name_):
		mats[name_] = Mtl.basic({
			color = color, transparent = not (not opts.get("transparent")),
			opacity = 1.0 if Kit.g(opts, "opacity") == null else opts.get("opacity"),
			depthWrite = true if opts.get("depthWrite") == null else not (not opts.get("depthWrite")),
			toneMapped = false,
		})
	return mats[name_]


static func count(k, n = 1.0):
	if n == null:
		n = 1.0
	semantic[k] = Kit.or_(semantic.get(Kit.nk(k)), 0.0) + n


static func mesh(parent, geo, mat, x, y, z, rx = 0.0, ry = 0.0, rz = 0.0, cast = false, receive = false):
	if rx == null:
		rx = 0.0
	if ry == null:
		ry = 0.0
	if rz == null:
		rz = 0.0
	var m = Msh.new(geo, mat)
	m.position = Vector3(x, y, z)
	m.rotation = Vector3(rx, ry, rz)
	m.cast_shadow = Kit.truthy(cast)
	m.receive_shadow = Kit.truthy(receive)
	parent.add(m)
	raw_meshes += 1.0
	return m


static func blocker(x, z, hx, hz, top, yaw = 0.0, kind = "structure"):
	var c = cos(yaw)
	var s = sin(yaw)
	blockers.append({
		x = x, z = z, hx = hx, hz = hz, top = top, axx = c, axz = s, azx = -s, azz = c,
		rad = Kit.hypot(hx, hz), standable = false, yaw = yaw, kind = kind,
	})


static func nav_blocked(x, z, r = 0.0):
	var _fn1 = func(b):
		if b.get("kind") == "authority-door":
			return false
		var dx = x - b.x
		var dz = z - b.z
		return absf(dx * b.get("axx") + dz * b.get("axz")) <= b.get("hx") + r and absf(dx * b.get("azx") + dz * b.get("azz")) <= b.get("hz") + r
	return blockers.any(_fn1)


static func seg_box(x0, z0, x1, z1, b):
	var dx = x1 - x0
	var dz = z1 - z0
	var n = maxf(2.0, ceilf(Kit.hypot(dx, dz) / 7.0))
	for i in Kit.count(n, true):
		var t = i / n
		var x = x0 + dx * t
		var z = z0 + dz * t
		var qx = x - b.x
		var qz = z - b.z
		if absf(qx * b.get("axx") + qz * b.get("axz")) <= b.get("hx", NAN) and absf(qx * b.get("azx") + qz * b.get("azz")) <= b.get("hz", NAN):
			return true
	return false


static func stage11_root_walk(x = null, z = null, r = 0.0):
	if r == null:
		r = 0.0
	var in_arena = Kit.hypot(x - S11_ARENA.x, z - S11_ARENA.z) <= ARENA_R - r
	var in_approach = x >= S11_AUTHORITY_GATE.x - r and x <= S11_ROOT_START.x + 82.0 - r and absf(z) <= 104.0 - r
	return Kit.or_(in_arena, in_approach)


static func stage11_root_resolve(pos = null, radius = null, feet_y = 0.0):
	if feet_y == null:
		feet_y = 0.0
	Coll.resolve_blockers(pos, radius, feet_y, blockers)


static func stage11_root_seg_blocked(x0 = null, z0 = null, x1 = null, z1 = null, _a4 = null):
	return Coll.near_seg(blockers, x0, z0, x1, z1).any(func(b): return b.get("top", NAN) >= 0.0 and seg_box(x0, z0, x1, z1, b))


static func stage11_root_ground_height(x = null, z = null, _a2 = null):
	var r = Kit.hypot(x - S11_INSERT.x, z - S11_INSERT.z)
	if r <= INSERT_DAIS_UPPER_RADIUS:
		return INSERT_DAIS_TOP
	if r <= INSERT_DAIS_UPPER_BASE_RADIUS:
		return maxf(INSERT_DAIS_LOWER_TOP, INSERT_DAIS_TOP - (r - INSERT_DAIS_UPPER_RADIUS) * ((INSERT_DAIS_TOP - 5.8) / (INSERT_DAIS_UPPER_BASE_RADIUS - INSERT_DAIS_UPPER_RADIUS)))
	if r <= INSERT_DAIS_LOWER_TOP_RADIUS:
		return INSERT_DAIS_LOWER_TOP
	if r < INSERT_DAIS_FLOOR_RADIUS:
		return INSERT_DAIS_LOWER_TOP * (INSERT_DAIS_FLOOR_RADIUS - r) / (INSERT_DAIS_FLOOR_RADIUS - INSERT_DAIS_LOWER_TOP_RADIUS)
	return 0.0


static func stage11_root_nav():
	return nav


static func stage11_root_point_at_meter(meter, lateral = 0.0):
	return {x = S11_ROOT_START.x - maxf(0.0, minf(S11_ROOT_CORRIDOR_METERS, meter)) * Cfg.CAMP_M, z = lateral}


static func build_shell():
	var g = Grp.new()
	mesh(g, Geo.cylinder(470.0, 490.0, 10.0, 36.0), material("foundation", Palette.PAL.ink), S11_ARENA.x, -5.0, 0.0, 0.0, 0.0, 0.0, false, true)
	mesh(g, Geo.cylinder(330.0, 340.0, S11_ARENA_FLOOR.get("height"), 36.0), material("arenaFloor", 0x6f6c65), S11_ARENA.x, S11_ARENA_FLOOR.get("centerY"), 0.0, 0.0, 0.0, 0.0, false, true)
	for r in [92.0, 158.0, 232.0, 306.0]:
		mesh(g, Geo.torus(r, S11_ARENA_FLOOR.get("ringTube"), 7.0, 42.0), material("floorRing", Palette.PAL.amberDim, {emissive = Palette.PAL.amberDim, emissiveIntensity = 0.34}), S11_ARENA.x, S11_ARENA_FLOOR.get("ringY"), 0.0, PI / 2.0, 0.0, 0.0, false, false)
		count("concentric-authority-ring")
	count("open-circular-hall")
	welded_meshes += Batch.add_merged_static_shadow_aware(root, [g]).size()


static func build_threshold():
	var g = Grp.new()
	var corridor_mid = (S11_ROOT_START.x + S11_AUTHORITY_GATE.x) * 0.5
	var corridor_length = S11_ROOT_START.x - S11_AUTHORITY_GATE.x + 170.0
	mesh(g, Geo.box(corridor_length, 5.0, 210.0), material("authorityBridge", Palette.PAL.panel), corridor_mid + 22.0, -1.0, 0.0, 0.0, 0.0, 0.0, false, true)
	for side in [-1.0, 1.0]:
		mesh(g, Geo.box(corridor_length - 28.0, 1.2, 5.0), material("corridorEdge", Palette.PAL.techDim, {emissive = Palette.PAL.techDim, emissiveIntensity = 0.32}), corridor_mid + 22.0, 2.0, side * 96.0, 0.0, 0.0, 0.0, false, false)
		var m = 10.0
		while m < 100.0:
			var p = stage11_root_point_at_meter(m, side * 88.0)
			mesh(g, Geo.box(3.0, 0.8, 12.0), material("corridorMeter", Palette.PAL.amber if m == 50.0 else Palette.PAL.steel, {emissive = Palette.PAL.amberDim, emissiveIntensity = 0.4} if m == 50.0 else {}), p.x, 2.1, p.z, 0.0, 0.0, 0.0, false, false)
			m += 10.0
	var door_group = Grp.new()
	door_group.name = "stage11-root-large-hall-door"
	root.add(door_group)
	var door_mat = material("authorityDoor", Palette.PAL.gunmetal)
	var left = mesh(door_group, Geo.box(12.0, 82.0, 88.0), door_mat, S11_AUTHORITY_GATE.x, 41.0, -44.0, 0.0, 0.0, 0.0, true, true)
	var right = mesh(door_group, Geo.box(12.0, 82.0, 88.0), door_mat, S11_AUTHORITY_GATE.x, 41.0, 44.0, 0.0, 0.0, 0.0, true, true)
	left.name = "stage11-root-hall-door-left"
	right.name = "stage11-root-hall-door-right"
	for leaf in [left, right]:
		var k = -3.0
		while k <= 3.0:
			mesh(leaf, Geo.box(2.0, 63.0, 4.0), material("doorRib", Palette.PAL.steel), 6.2, 0.0, k * 11.0, 0.0, 0.0, 0.0, false, false)
			k += 1.0
	mesh(g, Geo.box(24.0, 14.0, 204.0), material("doorHeader", Palette.PAL.ink), S11_AUTHORITY_GATE.x, 89.0, 0.0, 0.0, 0.0, 0.0, true, true)
	authority_door = {left = left, right = right, closedLeftZ = -44.0, closedRightZ = 44.0, slide = 78.0}
	blocker(S11_AUTHORITY_GATE.x, 0.0, 7.0, 89.0, 82.0, 0.0, "authority-door")
	var door_terminal_mesh_start = raw_meshes
	var tx = S11_DOOR_TERMINAL.x
	var tz = S11_DOOR_TERMINAL.z
	for side in [-1.0, 1.0]:
		mesh(g, Geo.box(30.0, 1.1, 2.2), material("doorTerminalConduit", Palette.PAL.ink), S11_AUTHORITY_GATE.x + 15.0, 0.7, tz + side * 6.2, 0.0, 0.0, 0.0, false, false)
		mesh(g, Geo.box(3.2, 1.4, 3.2), material("doorTerminalClamp", Palette.PAL.steel), tx - 7.2, 1.2, tz + side * 6.2, 0.0, 0.0, 0.0, false, false)
	mesh(g, Geo.box(20.0, 2.4, 18.0), material("doorTerminalPlinth", Palette.PAL.ink), tx, 1.2, tz, 0.0, 0.0, 0.0, true, true)
	mesh(g, Geo.box(17.0, 7.0, 15.0), material("doorTerminalLower", Palette.PAL.gunmetal), tx - 1.0, 5.2, tz, 0.0, 0.0, 0.0, true, true)
	mesh(g, Geo.box(14.0, 18.0, 14.0), material("doorTerminalBody", Palette.PAL.concrete), tx - 2.2, 16.5, tz, 0.0, 0.0, 0.0, true, true)
	for side in [-1.0, 1.0]:
		mesh(g, Geo.box(8.0, 22.0, 3.2), material("doorTerminalCheek", Palette.PAL.gunmetal), tx - 0.5, 17.0, tz + side * 7.2, 0.0, 0.0, side * 0.08, true, true)
		mesh(g, Geo.box(3.0, 13.0, 2.2), material("doorTerminalRail", Palette.PAL.steel), tx + 5.4, 20.0, tz + side * 7.1, 0.0, 0.0, side * 0.08, false, false)
		mesh(g, Geo.box(1.2, 5.0, 2.4), material("doorTerminalRed" if side < 0.0 else "doorTerminalWhite", Palette.PAL.hazard if side < 0.0 else Palette.PAL.white), tx - 9.1, 6.0, tz + side * 5.2, 0.0, 0.0, 0.0, false, false)
	mesh(g, Geo.box(19.0, 3.0, 17.0), material("doorTerminalCrown", Palette.PAL.ink), tx - 1.0, 28.0, tz, 0.0, 0.0, 0.0, true, true)
	mesh(g, Geo.box(3.5, 26.0, 5.0), material("doorTerminalSpine", Palette.PAL.steel), tx - 8.2, 15.5, tz, 0.0, 0.0, 0.0, true, true)
	for y in [7.0, 11.0, 15.0, 19.0]:
		mesh(g, Geo.box(1.1, 1.2, 8.5), material("doorTerminalVent", Palette.PAL.ink), tx - 9.1, y, tz, 0.0, 0.0, 0.0, false, false)
	mesh(g, Geo.box(5.5, 16.5, 17.0), material("doorTerminalHood", Palette.PAL.gunmetal), tx + 5.3, 20.5, tz, 0.0, 0.0, -0.11, true, true)
	mesh(g, Geo.box(2.3, 13.5, 16.0), material("doorTerminalBezel", Palette.PAL.ink), tx + 8.1, 20.8, tz, 0.0, 0.0, -0.11, false, false)
	mesh(g, Geo.box(10.0, 2.1, 17.0), material("doorTerminalDesk", Palette.PAL.steel), tx + 7.1, 11.7, tz, 0.0, 0.0, -0.13, true, true)
	mesh(g, Geo.box(7.5, 0.8, 13.5), material("doorTerminalTouchDeck", Palette.PAL.ink), tx + 9.1, 12.8, tz, 0.0, 0.0, -0.13, false, false)
	for side in [-1.0, 1.0]:
		mesh(g, Geo.cylinder(0.8, 0.8, 9.0, 8.0), material("doorTerminalHandle", Palette.PAL.steel), tx + 10.2, 16.4, tz + side * 8.2, 0.0, 0.0, 0.0, false, false)
	door_terminal_screen = mesh(root, Geo.box(0.8, 10.8, 13.7), basic_material("doorTerminalScreenLive", Palette.PAL.screenBg), tx + 9.35, 21.0, tz, 0.0, 0.0, -0.11, false, false)
	door_terminal_core = mesh(root, Geo.torus(3.1, 0.55, 8.0, 18.0), basic_material("doorTerminalCoreLive", Palette.PAL.amber, {transparent = true, opacity = 0.88, depthWrite = false}), tx + 9.95, 21.2, tz, 0.0, PI / 2.0, 0.0, false, false)
	for i in 7:
		var line = mesh(root, Geo.box(0.36, 0.5, 2.2 + fmod(i, 4.0) * 1.15), basic_material("doorTerminalDataLive" if fmod(i, 3.0) else "doorTerminalWarnLive", Palette.PAL.tech if fmod(i, 3.0) else Palette.PAL.amber, {transparent = true, opacity = 0.82, depthWrite = false}), tx + 10.02, 17.4 + i * 1.15, tz - 4.4 + fmod(i, 2.0) * 8.8, 0.0, 0.0, -0.11, false, false)
		line.user_data.pulsePhase = i * 0.83
		door_terminal_glyphs.append(line)
	for z in [-5.2, 0.0, 5.2]:
		var key = mesh(root, Geo.box(0.45, 0.9, 1.8), basic_material("doorTerminalKeyLive", Palette.PAL.amber, {transparent = true, opacity = 0.9, depthWrite = false}), tx + 10.65, 13.25, tz + z, 0.0, 0.0, -0.13, false, false)
		key.user_data.pulsePhase = z
		door_terminal_glyphs.append(key)
	var door_terminal_visual_meshes = raw_meshes - door_terminal_mesh_start
	door_hack_marker = CampCommon.build_stand_marker(root, S11_DOOR_STAND.x, S11_DOOR_STAND.z, Palette.PAL.amber)
	blocker(S11_DOOR_TERMINAL.x, S11_DOOR_TERMINAL.z, 10.0, 9.0, 25.0, 0.0, "door-hack-terminal")
	count("clear-approach-corridor")
	count("large-hall-door")
	count("door-hack-terminal")
	count("door-terminal-screen")
	count("door-terminal-glyph", door_terminal_glyphs.size())
	count("door-terminal-chassis-detail", door_terminal_visual_meshes)
	welded_meshes += Batch.add_merged_static_shadow_aware(root, [g]).size()


static func build_approach_machines():
	var c = Cfg.data.campaign.stage11.rootCorridor
	var n = maxf(1.0, Kit.i32(c.get("machines")))
	for i in Kit.count(n):
		var side = 1.0 if fmod(i, 2.0) else -1.0
		var row = floorf(i / 2.0)
		var x = S11_ROOT_ENCOUNTER.x + row * 38.0
		var z = side * (c.get("machineLateral") + row * 10.0)
		var yaw = 0.0 if side < 0.0 else PI
		var rig = SpawnRig.build_spawn_machine_mesh(30.0, 20.0, 30.0)
		rig.group.name = "stage11-root-corridor-fabricator-%s" % [Kit.s(i + 1.0)]
		rig.group.position = Vector3(x, 0.0, z)
		rig.group.rotation.y = yaw
		root.add(rig.get("group"))
		SpawnRig.reset_spawn_machine(rig, false)
		blocker(x, z, 16.0, 16.0, 26.0, yaw, "root-spawn-machine")
		approach_machines.append({
			index = i, rig = rig, x = x, z = z, yaw = yaw,
			hatch = {x = x + sin(yaw) * 18.0, z = z + cos(yaw) * 18.0}, alive = false, active = false, hp = 0.0,
			hitT = 0.0, clock = 0.0, nextBatch = 0.0, pending = 0.0, birthCooldown = 0.0, batches = 0.0,
			spawned = 0.0,
		})
	count("root-spawn-machine", approach_machines.size())


static func update_stage11_root_machines(dt):
	for m in approach_machines:
		if m.get("hitT", NAN) > 0.0:
			m.hitT = maxf(0.0, m.get("hitT") - dt * 4.5)
		SpawnRig.update_spawn_machine(m.get("rig"), dt, (m.get("alive") if m.get("active") else null), m.get("hitT"))


static func stage11_root_machines():
	return approach_machines


static func build_transmitter():
	var g = Grp.new()
	var computer_mesh_start = raw_meshes
	var cx = S11_INSERT.x
	var cz = S11_INSERT.z
	mesh(g, Geo.cylinder(58.0, 66.0, 8.0, 32.0), material("rootDais", Palette.PAL.gunmetal), cx, 2.0, cz, 0.0, 0.0, 0.0, true, true)
	mesh(g, Geo.cylinder(51.0, 57.0, 3.0, 32.0), material("rootDaisUpper", Palette.PAL.ink), cx, 7.3, cz, 0.0, 0.0, 0.0, true, true)
	mesh(g, Geo.torus(55.0, 1.4, 7.0, 40.0), material("rootDaisTrim", Palette.PAL.steel), cx, 9.0, cz, PI / 2.0, 0.0, 0.0, false, false)
	for side in [-1.0, 1.0]:
		mesh(g, Geo.box(34.0, 0.8, 3.2), material("rootAuthorityRed" if side < 0.0 else "rootAuthorityWhite", Palette.PAL.hazard if side < 0.0 else Palette.PAL.white), cx + 5.0, 9.25, cz + side * 43.0, 0.0, 0.0, 0.0, false, false)
		mesh(g, Geo.box(22.0, 1.2, 4.0), material("rootFloorConduit", Palette.PAL.ink), cx - 34.0, 8.9, cz + side * 19.0, 0.0, 0.0, 0.0, false, false)
	var tower_x = cx - 11.0
	mesh(g, Geo.cylinder(20.0, 25.0, 24.0, 12.0), material("broadcastKeel", Palette.PAL.ink), tower_x, 20.0, cz, 0.0, 0.0, 0.0, true, true)
	mesh(g, Geo.cylinder(15.0, 20.0, 13.0, 12.0), material("broadcastArmour", Palette.PAL.gunmetal), tower_x, 37.5, cz, 0.0, 0.0, 0.0, true, true)
	for i in 4:
		var a = PI * 0.25 + i * PI / 2.0
		var px = tower_x + cos(a) * 17.0
		var pz = cz + sin(a) * 17.0
		mesh(g, Geo.box(3.4, 48.0, 3.4), material("broadcastSpine", Palette.PAL.steel), px, 37.0, pz, 0.0, -a, 0.0, true, true)
		for y in [20.0, 31.0, 42.0, 53.0]:
			mesh(g, Geo.box(9.0, 1.0, 4.2), material("broadcastFin", Palette.PAL.gunmetal), tower_x + cos(a) * 20.0, y, cz + sin(a) * 20.0, 0.0, -a, 0.0, false, false)
	for y in [14.0, 28.0, 56.0]:
		mesh(g, Geo.torus(22.0 if y == 56.0 else 18.0, 2.1, 7.0, 28.0), material("broadcastCollar", Palette.PAL.steel if y == 56.0 else Palette.PAL.gunmetal), tower_x, y, cz, PI / 2.0, 0.0, 0.0, true, true)
	mesh(g, Geo.cylinder(3.1, 4.5, 20.0, 8.0), material("broadcastMast", Palette.PAL.steel), tower_x, 71.0, cz, 0.0, 0.0, 0.0, true, true)
	for side in [-1.0, 1.0]:
		mesh(g, Geo.box(4.0, 3.0, 34.0), material("broadcastCrownBrace", Palette.PAL.gunmetal), tower_x, 59.0, cz + side * 4.0, side * 0.14, 0.0, 0.0, true, true)
	mesh(g, Geo.box(39.0, 17.0, 46.0), material("consolePedestal", Palette.PAL.concrete), cx + 1.0, 16.5, cz, 0.0, 0.0, 0.0, true, true)
	mesh(g, Geo.box(34.0, 5.0, 42.0), material("consoleShoulder", Palette.PAL.gunmetal), cx + 8.0, 26.0, cz, 0.0, 0.0, -0.08, true, true)
	for side in [-1.0, 1.0]:
		mesh(g, Geo.box(25.0, 5.0, 14.0), material("consoleWing", Palette.PAL.gunmetal), cx + 14.0, 22.0, cz + side * 20.0, side * 0.08, side * -0.15, -0.12, true, true)
		mesh(g, Geo.box(16.0, 2.0, 13.0), material("consoleWingDeck", Palette.PAL.steel), cx + 21.0, 24.5, cz + side * 19.0, side * 0.08, side * -0.15, -0.12, false, false)
		var k = -1.0
		while k <= 1.0:
			mesh(g, Geo.box(1.2, 1.1, 2.2), material("consoleHardKey", Palette.PAL.amberDim, {emissive = Palette.PAL.amberDim, emissiveIntensity = 0.42}), cx + 26.0, 25.7, cz + side * (19.0 + k * 3.3), 0.0, 0.0, 0.0, false, false)
			k += 1.0
	mesh(g, Geo.box(19.0, 3.2, 36.0), material("consoleKeyboard", Palette.PAL.steel), cx + 19.0, 18.5, cz, 0.0, 0.0, -0.2, true, true)
	mesh(g, Geo.box(14.0, 1.0, 29.0), material("consoleTouchSurface", Palette.PAL.ink), cx + 23.0, 20.2, cz, 0.0, 0.0, -0.2, false, false)
	for z in [-12.0, -6.0, 6.0, 12.0]:
		mesh(g, Geo.box(2.4, 1.3, 2.4), material("consoleToggle", Palette.PAL.steel), cx + 26.0, 21.0, cz + z, 0.0, 0.0, 0.0, false, false)
	var m = S11_CONSOLE_SCREEN
	var screen_specs = [
		{x = cx + m.get("dx"), y = m.y, z = cz, yaw = 0.0, h = m.get("h"), w = m.w},
		{x = cx + 17.0, y = 33.0, z = cz - 21.0, yaw = 0.24, h = 18.0, w = 16.0},
		{x = cx + 17.0, y = 33.0, z = cz + 21.0, yaw = -0.24, h = 18.0, w = 16.0},
	]
	for si in screen_specs.size():
		var s = screen_specs[si]
		mesh(g, Geo.box(5.0, s.get("h") + SCREEN_BEZEL_MARGIN, s.w + SCREEN_BEZEL_MARGIN), material("consoleScreenBezel", Palette.PAL.ink), s.x, s.y, s.z, 0.0, s.get("yaw"), 0.0, true, true)
		mesh(g, Geo.box(SCREEN_FRAME_DEPTH, s.get("h") + 1.3, s.w + 1.3), material("consoleScreenFrame", Palette.PAL.steel), s.x + cos(s.get("yaw")) * SCREEN_FRAME_OFFSET, s.y, s.z - sin(s.get("yaw")) * SCREEN_FRAME_OFFSET, 0.0, s.get("yaw"), 0.0, false, false)
		var face = SCREEN_FACE
		var sx = s.x + cos(s.get("yaw")) * face
		var sz = s.z - sin(s.get("yaw")) * face
		var is_main = si == 0.0
		var panel_mat = Mtl.basic({
			color = 0xffffff, map = Stage11RootDisplay.build_root_display_texture(), transparent = false,
			opacity = 1.0, depthWrite = true, toneMapped = false,
		}) if is_main else basic_material("consoleScreenLive%s" % [Kit.s(si)], Palette.PAL.screenBg, {transparent = true, opacity = 0.96, depthWrite = true})
		if is_main:
			mats.consoleScreenLive0 = panel_mat
		var panel = mesh(root, Geo.plane(s.w, s.get("h")), panel_mat, sx, s.y, sz, 0.0, PI / 2.0 + s.get("yaw"), 0.0, false, false) if is_main else mesh(root, Geo.box(0.55, s.get("h"), s.w), panel_mat, sx, s.y, sz, 0.0, s.get("yaw"), 0.0, false, false)
		panel.user_data.baseOpacity = 1.0 if is_main else 0.96
		panel.user_data.uiPanel = is_main
		panel.user_data.panelH = s.get("h")
		panel.user_data.panelW = s.w
		panel.user_data.plane = is_main
		console_screens.append(panel)
		if is_main:
			upload_display = panel
			count("console-upload-display")
			continue
		var rows = 4.0
		for k in Kit.count(rows):
			var local_z = (fmod(k, 2.0) * 2.0 - 1.0) * (s.w * 0.23)
			var front = face + 0.38
			var bar = mesh(root, Geo.box(0.28, 0.65, 2.8 + fmod(k, 3.0) * 1.8), basic_material("consoleDataLive" if fmod(k + si, 3.0) else "consoleAlertLive", Palette.PAL.tech if fmod(k + si, 3.0) else Palette.PAL.amber, {transparent = true, opacity = 0.88, depthWrite = false}), s.x + cos(s.get("yaw")) * front + sin(s.get("yaw")) * local_z, s.y - s.get("h") * 0.32 + k * (s.get("h") * 0.13), s.z - sin(s.get("yaw")) * front + cos(s.get("yaw")) * local_z, 0.0, s.get("yaw"), 0.0, false, false)
			bar.user_data.pulsePhase = si * 1.7 + k * 0.71
			bar.user_data.baseScaleZ = 1.0
			console_data_bars.append(bar)
	mesh(g, Geo.box(6.0, 9.5, 15.0), material("driveBayBezel", Palette.PAL.ink), cx + 24.2, 13.4, cz, 0.0, 0.0, 0.0, true, true)
	for side in [-1.0, 1.0]:
		mesh(g, Geo.box(6.8, 2.1, 3.2), material("driveBayJaw", Palette.PAL.steel), cx + 27.0, 13.4, cz + side * 6.2, 0.0, 0.0, 0.0, false, false)
	drive_slot_glow = mesh(root, Geo.box(0.75, 5.8, 9.2), basic_material("driveSlotLive", Palette.PAL.amber, {transparent = true, opacity = 0.9, depthWrite = false}), cx + 27.6, 13.5, cz, 0.0, 0.0, 0.0, false, false)
	broadcast_core = mesh(root, Geo.cylinder(8.0, 10.0, 42.0, 12.0), basic_material("broadcastCoreLive", Palette.PAL.tech, {transparent = true, opacity = 0.72, depthWrite = false}), tower_x, 38.0, cz, 0.0, 0.0, 0.0, false, false)
	var ring_specs = [
		{r = 12.0, y = 25.0, rx = PI / 2.0, ry = 0.0, rz = 0.0, speed = 0.45},
		{r = 15.0, y = 39.0, rx = 0.0, ry = 0.0, rz = 0.18, speed = -0.34},
		{r = 17.0, y = 43.0, rx = 0.0, ry = PI / 2.0, rz = -0.2, speed = 0.28},
		{r = 13.0, y = 56.0, rx = PI / 2.0, ry = 0.0, rz = 0.0, speed = -0.52},
	]
	for i in ring_specs.size():
		var q = ring_specs[i]
		var ring = mesh(root, Geo.torus(q.r, 0.85, 7.0, 26.0), basic_material("broadcastRingAmberLive" if fmod(i, 2.0) else "broadcastRingTechLive", Palette.PAL.amber if fmod(i, 2.0) else Palette.PAL.tech, {transparent = true, opacity = 0.82, depthWrite = false}), tower_x, q.y, cz, q.get("rx"), q.get("ry"), q.get("rz"), false, false)
		ring.user_data.baseRx = q.get("rx")
		ring.user_data.baseRy = q.get("ry")
		ring.user_data.baseRz = q.get("rz")
		ring.user_data.spinSpeed = q.get("speed")
		ring.user_data.pulsePhase = i * 1.4
		broadcast_rings.append(ring)
	for i in 8:
		var a = i * PI * 2.0 / 8.0
		var vane = mesh(root, Geo.box(1.2, 4.2, 2.4), basic_material("broadcastVaneTechLive" if fmod(i, 3.0) else "broadcastVaneAmberLive", Palette.PAL.tech if fmod(i, 3.0) else Palette.PAL.amber, {transparent = true, opacity = 0.86, depthWrite = false}), tower_x + cos(a) * 16.0, 30.0 + fmod(i, 4.0) * 6.0, cz + sin(a) * 16.0, 0.0, -a, 0.0, false, false)
		vane.user_data.orbitPhase = a
		vane.user_data.orbitRadius = 16.0 + fmod(i, 2.0) * 3.0
		vane.user_data.orbitY = 30.0 + fmod(i, 4.0) * 6.0
		vane.user_data.orbitSpeed = -0.34 if fmod(i, 2.0) else 0.4
		broadcast_orbiters.append(vane)
	broadcast_beacon = mesh(root, Geo.octahedron(4.2, 0.0), basic_material("broadcastBeaconLive", Palette.PAL.amber, {transparent = true, opacity = 0.88, depthWrite = false}), tower_x, 82.0, cz, 0.0, 0.0, 0.0, false, false)
	var computer_visual_meshes = raw_meshes - computer_mesh_start
	console_marker = CampCommon.build_stand_marker(root, S11_INSERT_STAND.x, S11_INSERT_STAND.z, Palette.PAL.amber)
	console_marker.position.y = INSERT_STAND_MARKER_Y
	var insert_floor_mat = Mtl.basic({color = Palette.PAL.amber, transparent = true, opacity = 0.82, toneMapped = false, depthWrite = true})
	insert_floor_mat.user_data = Kit.merge([Kit.or_(Kit.g(insert_floor_mat, "user_data"), {}), {selfLit = true}])
	console_floor_marker = mesh(root, Geo.box(INSERT_FLOOR_SIZE, INSERT_FLOOR_HEIGHT, INSERT_FLOOR_SIZE), insert_floor_mat, S11_INSERT_STAND.x, INSERT_FLOOR_Y, S11_INSERT_STAND.z, 0.0, 0.0, 0.0, false, false)
	console_floor_marker.name = "stage11-root-upload-floor-marker"
	blocker(S11_INSERT.x, S11_INSERT.z, 23.0, 25.0, 84.0, 0.0, "insert-console")
	count("central-root-computer")
	count("physical-insert-console")
	count("central-console-screen", console_screens.size())
	count("central-console-data-bar", console_data_bars.size())
	count("central-transmitter-ring", broadcast_rings.size())
	count("central-transmitter-orbiter", broadcast_orbiters.size())
	count("central-drive-bay")
	count("central-computer-chassis-detail", computer_visual_meshes)
	Occlusion.weld_occluder(S11_ROOT_OCC, root, g, {x = S11_INSERT.x, z = S11_INSERT.z, hx = 38.0, hz = 44.0, top = 84.0})
	welded_meshes += 1.0


static func build_lighting():
	for i in 8:
		var a = i * PI * 2.0 / 8.0
		var l = Lamp.new(Palette.PAL.amber if fmod(i, 2.0) else Palette.PAL.tech, 0.72, 165.0, 2.0)
		l.position = Vector3(S11_ARENA.x + cos(a) * 235.0, 45.0, sin(a) * 235.0)
		root.add(l)
		lights.append(l)
		Lighting.register_stage_light(STAGE11_ROOT_LIGHTS_KEY, l)


static func set_stage11_authority_door(open):
	authority_door_open = not (not open)


static func update_stage11_authority_door(dt):
	if authority_door == null:
		return
	var sec = maxf(0.05, Cfg.data.campaign.stage11.rootCorridor.doorOpenSec)
	authority_door_t = maxf(0.0, minf(1.0, authority_door_t + (1.0 if authority_door_open else -1.0) * dt / sec))
	var k = authority_door_t * authority_door_t * (3.0 - 2.0 * authority_door_t)
	authority_door.left.position.z = authority_door.get("closedLeftZ") - authority_door.get("slide") * k
	authority_door.right.position.z = authority_door.get("closedRightZ") + authority_door.get("slide") * k
	var b = Kit.find(blockers, func(q): return q.get("kind") == "authority-door")
	if b:
		b.top = -1.0 if k >= 0.92 else 82.0


static func set_stage11_door_hack_marker(on):
	if door_hack_marker:
		door_hack_marker.visible = not (not on)


static func set_stage11_insert_marker(on):
	if console_marker:
		console_marker.visible = not (not on)
	if console_floor_marker:
		console_floor_marker.visible = not (not on)


static func update_stage11_root_visuals(dt, progress, jammed = false, stalled = false):
	if jammed == null:
		jammed = false
	upload_visual += dt
	upload_display_stalled = not (not stalled)
	Stage11RootDisplay.paint_root_display(dt, progress, stalled, jammed)
	var active_pulse = 0.5 + 0.5 * sin(upload_visual * 3.2)
	if door_terminal_screen:
		door_terminal_screen.material.color = Kit.hex(Palette.PAL.techDim if authority_door_open else Palette.PAL.screenBg)
	if door_terminal_core:
		door_terminal_core.material.color = Kit.hex(Palette.PAL.tech if authority_door_open else Palette.PAL.amber)
		door_terminal_core.material.opacity = 0.72 + 0.24 * active_pulse
		door_terminal_core.rotation.x = upload_visual * (0.35 if authority_door_open else 0.8)
	for i in door_terminal_glyphs.size():
		var q = door_terminal_glyphs[i]
		q.scale.z = 0.72 + 0.28 * (0.5 + 0.5 * sin(upload_visual * 4.1 + q.user_data.get("pulsePhase")))
	if Kit.g(console_marker, "visible"):
		CampCommon.pulse_stand_marker(console_marker, upload_visual * 4.0)
	if Kit.g(console_floor_marker, "visible"):
		console_floor_marker.material.opacity = 0.72 + 0.24 * (0.5 + 0.5 * sin(upload_visual * 3.2))
	for i in console_screens.size():
		var q = console_screens[i]
		if q.user_data.get("uiPanel"):
			continue
		q.material.color = Kit.hex(Palette.PAL.hazard if stalled else Palette.PAL.amberDim if jammed else Palette.PAL.techDim if progress > 0.0 else Palette.PAL.screenBg)
		q.material.opacity = 0.88 + 0.1 * (0.5 + 0.5 * sin(upload_visual * (6.2 if stalled else 8.5 if jammed else 2.1) + i * 1.7))
	for i in console_data_bars.size():
		var q = console_data_bars[i]
		q.scale.z = 0.32 + 0.1 * (0.5 + 0.5 * sin(upload_visual * 6.2)) if stalled else 0.55 + 0.45 * (0.5 + 0.5 * sin(upload_visual * (2.7 + progress * 2.2) + q.user_data.get("pulsePhase")))
	if drive_slot_glow:
		drive_slot_glow.material.color = Kit.hex(Palette.PAL.tech if progress > 0.0 else Palette.PAL.amber)
		drive_slot_glow.material.opacity = 0.72 + 0.25 * active_pulse
	if broadcast_core:
		broadcast_core.rotation.y = upload_visual * (0.32 + progress * 0.8)
		broadcast_core.scale.y = 1.0 + 0.035 * sin(upload_visual * 2.4)
		broadcast_core.material.color = Kit.hex(Palette.PAL.amber if jammed else Palette.PAL.tech)
		broadcast_core.material.opacity = 0.42 + 0.18 * (0.5 + 0.5 * sin(upload_visual * 9.0)) if jammed else 0.64 + 0.22 * active_pulse
	for i in broadcast_rings.size():
		var q = broadcast_rings[i]
		var p = q.user_data
		q.rotation.x = p.get("baseRx") + sin(upload_visual * 0.43 + p.get("pulsePhase")) * 0.12
		q.rotation.y = p.get("baseRy") + upload_visual * p.get("spinSpeed") * (1.0 + progress)
		q.rotation.z = p.get("baseRz") + cos(upload_visual * 0.37 + p.get("pulsePhase")) * 0.1
	for i in broadcast_orbiters.size():
		var q = broadcast_orbiters[i]
		var p = q.user_data
		var a = p.get("orbitPhase") + upload_visual * p.get("orbitSpeed") * (1.0 + progress * 0.8)
		q.position.x = S11_INSERT.x - 11.0 + cos(a) * p.get("orbitRadius")
		q.position.y = p.get("orbitY") + sin(upload_visual * 1.7 + p.get("orbitPhase")) * 1.2
		q.position.z = S11_INSERT.z + sin(a) * p.get("orbitRadius")
		q.rotation.y = -a
	if broadcast_beacon:
		broadcast_beacon.rotation.x = upload_visual * 0.52
		broadcast_beacon.rotation.y = upload_visual * 0.76
		broadcast_beacon.scale = Vector3.ONE * (0.9 + 0.18 * active_pulse)
		broadcast_beacon.material.color = Kit.hex(Palette.PAL.amber if jammed else Palette.PAL.tech)
		broadcast_beacon.material.opacity = 0.7 + 0.25 * active_pulse


static func update_stage11_root_occluders(dt):
	Occlusion.update_stage_occluders(S11_ROOT_OCC, dt)


static func hold_stage11_root_occluders(on):
	return Occlusion.set_stage_occluders_hold(S11_ROOT_OCC, on)


static func reset_stage11_root_visuals():
	upload_visual = 0.0
	authority_door_open = false
	authority_door_t = 0.0
	if authority_door != null:
		authority_door.left.position.z = authority_door.get("closedLeftZ")
		authority_door.right.position.z = authority_door.get("closedRightZ")
	var door_block = Kit.find(blockers, func(q): return q.get("kind") == "authority-door")
	if door_block:
		door_block.top = 82.0
	set_stage11_door_hack_marker(true)
	set_stage11_insert_marker(false)
	for m in approach_machines:
		m.alive = false
		m.active = false
		m.hp = 0.0
		m.hitT = 0.0
		m.clock = 0.0
		m.nextBatch = 0.0
		m.pending = 0.0
		m.birthCooldown = 0.0
		m.batches = 0.0
		m.spawned = 0.0
		SpawnRig.reset_spawn_machine(m.get("rig"), false)
	Occlusion.reset_stage_occluders(S11_ROOT_OCC)
	if door_terminal_screen:
		door_terminal_screen.material.color = Kit.hex(Palette.PAL.screenBg)
	if door_terminal_core:
		door_terminal_core.material.color = Kit.hex(Palette.PAL.amber)
		door_terminal_core.material.opacity = 0.88
		door_terminal_core.rotation = Vector3(0.0, PI / 2.0, 0.0)
	for q in door_terminal_glyphs:
		q.scale = Vector3(1.0, 1.0, 1.0)
	for q in console_screens:
		if q.user_data.get("uiPanel"):
			q.material.opacity = q.user_data.get("baseOpacity")
			continue
		q.material.color = Kit.hex(Palette.PAL.screenBg)
		q.material.opacity = q.user_data.get("baseOpacity")
	for q in console_data_bars:
		q.scale = Vector3(1.0, 1.0, 1.0)
	if drive_slot_glow:
		drive_slot_glow.material.color = Kit.hex(Palette.PAL.amber)
		drive_slot_glow.material.opacity = 0.9
	if broadcast_core:
		broadcast_core.rotation = Vector3(0.0, 0.0, 0.0)
		broadcast_core.scale = Vector3(1.0, 1.0, 1.0)
		broadcast_core.material.color = Kit.hex(Palette.PAL.tech)
		broadcast_core.material.opacity = 0.72
	for q in broadcast_rings:
		var p = q.user_data
		q.rotation = Vector3(p.get("baseRx"), p.get("baseRy"), p.get("baseRz"))
		q.scale = Vector3(1.0, 1.0, 1.0)
	for q in broadcast_orbiters:
		var p = q.user_data
		var a = p.get("orbitPhase")
		q.position = Vector3(S11_INSERT.x - 11.0 + cos(a) * p.get("orbitRadius"), p.get("orbitY"), S11_INSERT.z + sin(a) * p.get("orbitRadius"))
		q.rotation = Vector3(0.0, -a, 0.0)
		q.scale = Vector3(1.0, 1.0, 1.0)
	if broadcast_beacon:
		broadcast_beacon.rotation = Vector3(0.0, 0.0, 0.0)
		broadcast_beacon.scale = Vector3(1.0, 1.0, 1.0)
		broadcast_beacon.material.color = Kit.hex(Palette.PAL.amber)
		broadcast_beacon.material.opacity = 0.88
	if console_floor_marker:
		console_floor_marker.material.opacity = 0.82
	upload_display_stalled = false
	Stage11RootDisplay.reset_root_display()


static func ensure_stage11_root_world(parent = Rig.scene):
	if parent == null:
		parent = Rig.scene
	Tex.ground_mode("s11r", "indoor")
	if built:
		return root
	var rc = Cfg.data.campaign.stage11.rootCorridor
	if rc.get("meters") != S11_ROOT_CORRIDOR_METERS or rc.get("encounterMeter") != S11_ROOT_ENCOUNTER_METER:
		push_error("Stage 11 root corridor config must match its authored 100m/50m geometry")
	built = true
	root = Grp.new()
	root.name = "campaign-stage11-root-chamber"
	parent.add(root)
	build_shell()
	build_threshold()
	build_approach_machines()
	build_transmitter()
	build_lighting()
	nav = Nav.make_nav_grid(BOUNDS.get("x0"), BOUNDS.get("z0"), 14.0, ceilf((BOUNDS.get("x1") - BOUNDS.get("x0")) / 14.0), ceilf((BOUNDS.get("z1") - BOUNDS.get("z0")) / 14.0), func(x = null, z = null): return (not nav_blocked(x, z, 3.5) if stage11_root_walk(x, z, 3.5) else false))
	WorldReg.register_campaign_world_root({
		key = STAGE11_ROOT_LIGHTS_KEY, root = root, bounds = Kit.merge([BOUNDS]),
		lightsKey = STAGE11_ROOT_LIGHTS_KEY,
		warmupViews = [S11_ROOT_START, S11_AUTHORITY_GATE, S11_INSERT, S11_ARENA],
	})
	return root
