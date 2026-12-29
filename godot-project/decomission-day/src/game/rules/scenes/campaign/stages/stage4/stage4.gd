class_name GameStage4
extends "res://src/game/engine/scene_hooks.gd"

# port dari src/scenes/campaign/stages/stage4/index.js

const Barrels = preload("res://src/game/rules/entities/barrels.gd")
const Batch = preload("res://src/game/engine/batch.gd")
const CampCommon = preload("res://src/game/rules/scenes/campaign/utility/camp_common.gd")
const Cfg = preload("res://src/game/engine/cfg.gd")
const Cityscape = preload("res://src/game/rules/scenes/campaign/utility/cityscape.gd")
const Coll = preload("res://src/game/engine/coll.gd")
const Dom = preload("res://src/game/engine/dom.gd")
const Drops = preload("res://src/game/rules/entities/drops.gd")
const Facades = preload("res://src/game/engine/facades.gd")
const FuturisticBench = preload("res://src/game/engine/futuristic_bench.gd")
const FuturisticPlanter = preload("res://src/game/engine/futuristic_planter.gd")
const FuturisticRubble = preload("res://src/game/engine/futuristic_rubble.gd")
const FuturisticSUV = preload("res://src/game/engine/futuristic_suv.gd")
const FuturisticSedan = preload("res://src/game/engine/futuristic_sedan.gd")
const FuturisticStall = preload("res://src/game/rules/entities/futuristic_stall.gd")
const Geo = preload("res://src/game/engine/geo.gd")
const Grenades = preload("res://src/game/rules/entities/grenades.gd")
const Grp = preload("res://src/game/engine/grp.gd")
const Hud = preload("res://src/game/engine/hud.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Lamp = preload("res://src/game/engine/lamp.gd")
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
const SmashBuilding = preload("res://src/game/rules/entities/smash_building.gd")
const St = preload("res://src/game/rules/core/st.gd")
const Tank = preload("res://src/game/rules/entities/tank.gd")
const TankBossIntro = preload("res://src/game/rules/scenes/campaign/cutscenes/stage4/tank_boss_intro.gd")
const TankBossOutro = preload("res://src/game/rules/scenes/campaign/cutscenes/stage4/tank_boss_outro.gd")
const Tex = preload("res://src/game/engine/tex.gd")
const Transition = preload("res://src/game/rules/scenes/campaign/utility/transition.gd")
const V3 = preload("res://src/game/engine/v3.gd")
const WorldReg = preload("res://src/game/engine/world_reg.gd")

const OX := 0.0
const OZ := 0.0
const RING_W := 64.0
const WRECK_CLEAR := 58.0
const S4_OCC := "campaign-4"

static var ROAD = null
static var PARK = null
static var SQ = null
static var ALUN = null
static var S4_START = null
static var S4_END = null
static var S4_GATE = null
static var HELI_POS = null
static var BOSS_POS = null
static var S4_SMASH = null
static var S4_LANE = null
static var blockers = null
static var nav_grid = null
static var built = null
static var smash_ruko = null
static var DECOR_ZONES = null
static var decor_rects = null
static var prop_rects = null
static var road_gate = null
static var gate_blocker = null
static var s4_static_batch = null
static var s4_world_root = null
static var S4_ROBOTS = null
static var S4_RANGED = null
static var S4_BARRELS = null
static var boss_spawned = null
static var boss_defeated = null
static var tank = null
static var exit_hint_t = null
static var win_fired = null
static var outro_delay_t = null
static var arena_locked = null
static var intro = null
static var outro = null
static var stage4_scene = null


static func _boot():
	ROAD = {x0 = OX - 140.0, x1 = OX + 3500.0, cz = OZ, hz = 38.5}
	PARK = {x0 = OX - 140.0, x1 = OX + 280.0, z0 = OZ - 220.0, z1 = OZ - 10.0}
	SQ = {x0 = OX + 3470.0, x1 = OX + 4070.0, z0 = OZ - 300.0, z1 = OZ + 300.0}
	ALUN = {
		x0 = SQ.get("x0") + RING_W, x1 = SQ.get("x1") - RING_W, z0 = SQ.get("z0") + RING_W,
		z1 = SQ.get("z1") - RING_W,
	}
	S4_START = {x = OX - 10.0, z = OZ - 180.0}
	S4_END = {x = (SQ.get("x0") + SQ.get("x1")) / 2.0, z = OZ}
	S4_GATE = {x = OX + 3480.0, z = OZ}
	HELI_POS = S4_END
	BOSS_POS = {x = S4_END.x - 90.0, z = S4_END.z}
	S4_SMASH = {x = S4_END.x + 20.0, z = SQ.get("z0") - 74.0, hx = 35.0, hz = 24.0}
	S4_LANE = {x0 = S4_SMASH.x - 46.0, x1 = S4_SMASH.x + 52.0, z0 = SQ.get("z0") - 360.0, z1 = S4_END.z - 110.0}
	blockers = []
	nav_grid = null
	built = false
	smash_ruko = null
	DECOR_ZONES = [
		{
			x0 = PARK.get("x0") - 6.0, x1 = PARK.get("x1") + 6.0, z0 = PARK.get("z0") - 6.0,
			z1 = PARK.get("z1") + 6.0,
		},
		{
			x0 = ROAD.get("x0") - 6.0, x1 = SQ.get("x0") + 6.0, z0 = ROAD.get("cz") - ROAD.get("hz") - 2.0,
			z1 = ROAD.get("cz") + ROAD.get("hz") + 2.0,
		},
		{x0 = SQ.get("x0") - 6.0, x1 = SQ.get("x1") + 6.0, z0 = SQ.get("z0") - 6.0, z1 = SQ.get("z1") + 6.0},
		S4_LANE,
	]
	decor_rects = []
	prop_rects = []
	road_gate = null
	gate_blocker = null
	s4_static_batch = []
	s4_world_root = null
	S4_ROBOTS = [
		[OX + 60.0, OZ - 170.0, 3.0], [OX + 170.0, OZ - 150.0, 3.0], [OX + 60.0, OZ - 90.0, 3.0],
		[OX + 200.0, OZ - 60.0, 3.0], [OX + 230.0, OZ - 190.0, 3.0], [OX + 120.0, OZ + 0.0, 3.0],
		[OX + 800.0, OZ + 0.0, 4.0], [OX + 1250.0, OZ - 14.0, 3.0], [OX + 1700.0, OZ + 0.0, 3.0],
		[OX + 2100.0, OZ + 8.0, 3.0], [OX + 2450.0, OZ - 8.0, 3.0], [OX + 2900.0, OZ + 0.0, 3.0],
		[OX + 3320.0, OZ - 6.0, 3.0],
	]
	S4_RANGED = {
		"2": ["B"], "4": ["B"], "6": ["B", "B"], "7": ["A", "B"], "8": ["B"], "9": ["A", "B"], "10": ["A"],
		"11": ["B"], "12": ["A", "B"], "13": ["A", "A"],
	}
	S4_BARRELS = [
		[OX + 120.0, OZ - 110.0], [OX + 230.0, OZ - 150.0], [OX + 800.0, OZ + 20.0],
		[OX + 1700.0, OZ - 18.0], [OX + 2450.0, OZ + 16.0], [OX + 2900.0, OZ - 14.0],
	]
	boss_spawned = false
	boss_defeated = false
	tank = null
	exit_hint_t = 0.0
	win_fired = false
	outro_delay_t = -1.0
	arena_locked = false
	var _fn1 = func(t = null):
		tank = t
		boss_spawned = true
	intro = TankBossIntro.create_tank_boss_intro({
		SQ = SQ, HELI_POS = HELI_POS, BOSS_POS = BOSS_POS, WRECK_CLEAR = WRECK_CLEAR, S4_START = S4_START,
		blockers = blockers, openGate = open_gate, setTank = _fn1, SMASH = S4_SMASH,
		smash = func(dir_x = null, dir_z = null): return SmashBuilding.smash_building(smash_ruko, dir_x, dir_z),
	})
	var _fn2 = func(_a0 = null):
		if win_fired:
			return
		win_fired = true
		Transition.begin_stage_transition(SceneMan.stage_scene_for(5.0))
	outro = TankBossOutro.create_tank_boss_outro({getTank = func(): return tank, onComplete = _fn2})
	stage4_scene = GameStage4.new()


func _init():
	_hk = {id = true, lights_key = true, enter = true, exit = true, restart_scene = true, award_kill = true, cheat_skip_to_stage = true, update_mode = true, player_collide = true, ground_height = true, cam_offset = true, cam_bounds = true, bullet_blocked = true, grenade_collide = true, robot_ai = true, clamp_robot = true, clamp_drop_pos = true, hud_status = true, radar_landmarks = true}


static func clear_of_zones(x0, x1, z0, z1):
	return DECOR_ZONES.all(func(zn): return x1 < zn.get("x0", NAN) or x0 > zn.get("x1", NAN) or z1 < zn.get("z0", NAN) or z0 > zn.get("z1", NAN))


static func claim_decor(x0, x1, z0, z1):
	if not clear_of_zones(x0, x1, z0, z1):
		return false
	for r in decor_rects:
		if not (x1 < r.get("x0", NAN) or x0 > r.get("x1", NAN) or z1 < r.get("z0", NAN) or z0 > r.get("z1", NAN)):
			return false
	decor_rects.append({x0 = x0, x1 = x1, z0 = z0, z1 = z1})
	return true


static func ensure_world():
	if not built:
		built = true
		build_world()


static func stage4_walk(x = null, z = null, r = null):
	var fx: float = float(x); var fz: float = float(z); var fr: float = float(r)
	if fx >= float(ROAD["x0"]) + fr and fx <= float(ROAD["x1"]) - fr and absf(fz - float(ROAD["cz"])) <= float(ROAD["hz"]) - fr:
		return true
	if fx >= float(PARK["x0"]) + fr and fx <= float(PARK["x1"]) - fr and fz >= float(PARK["z0"]) + fr and fz <= float(PARK["z1"]) - fr:
		return true
	if fx >= float(SQ["x0"]) + fr and fx <= float(SQ["x1"]) - fr and fz >= float(SQ["z0"]) + fr and fz <= float(SQ["z1"]) - fr:
		return true
	return false


static func resolve(pos = null, radius = null, feet_y = null):
	return Coll.resolve_blockers(pos, radius, feet_y, blockers)


static func slide_union(pos, old_x, old_z, r):
	if stage4_walk(pos.x, pos.z, r):
		return
	if stage4_walk(pos.x, old_z, r):
		pos.z = old_z
		return
	if stage4_walk(old_x, pos.z, r):
		pos.x = old_x
		return
	pos.x = old_x
	pos.z = old_z


static func register_occluder(obj, radius, top):
	return Occlusion.register_occluder(S4_OCC, obj, {radius = radius, top = top})


static func update_occluders(dt):
	return Occlusion.update_stage_occluders(S4_OCC, dt)


static func build_world():
	Tex.ground_mode("s4", "")
	s4_world_root = Grp.new()
	s4_world_root.name = "campaign-stage4-alun-alun"
	Rig.scene.add(s4_world_root)
	var static_props = []
	var base_tex = Tex.surf("dirt")
	var base = Msh.new(Geo.plane(6000.0, 3000.0), Mtl.lambert({map = base_tex}))
	base.rotation.x = -PI / 2.0
	base.position = Vector3(OX + 1700.0, -0.5, OZ + 40.0)
	base.receive_shadow = true
	s4_world_root.add(base)
	var asphalt_nrm = Tex.make_normal_map(128.0, 128.0, func(g = null, w = null, h = null): Tex.noise_height(128.0, 34.0, 420.0, 1.0, 4.0).call(g, w, h), 1.4)
	var road_tex = Tex.surf("asphalt")
	var road = Msh.new(Geo.plane(ROAD.get("x1") - ROAD.get("x0"), ROAD.get("hz") * 2.0), Mtl.phong({map = road_tex, normalMap = asphalt_nrm, shininess = 6.0, specular = 0x101014}))
	road.rotation.x = -PI / 2.0
	road.position = Vector3((ROAD.get("x0") + ROAD.get("x1")) / 2.0, 0.02, ROAD.get("cz"))
	road.receive_shadow = true
	s4_world_root.add(road)
	Tex.road_marks(s4_world_root, ROAD.get("x1") - ROAD.get("x0"), ROAD.get("hz") * 2.0, (ROAD.get("x0") + ROAD.get("x1")) / 2.0, 0.03, ROAD.get("cz"), false)
	var conc_tex = Tex.surf("pave")
	var conc_mat = Mtl.lambert({map = conc_tex})
	var mk_plane = func(rx, rz, sx, sz):
		var m = Msh.new(Geo.plane(sx, sz), conc_mat)
		m.rotation.x = -PI / 2.0
		m.position = Vector3(rx, 0.015, rz)
		m.receive_shadow = true
		static_props.append(m)
	mk_plane.call((PARK.get("x0") + PARK.get("x1")) / 2.0, (PARK.get("z0") + PARK.get("z1")) / 2.0, PARK.get("x1") - PARK.get("x0"), PARK.get("z1") - PARK.get("z0"))
	var ring_tex = Tex.surf("asphalt")
	var ring_mat = Mtl.phong({map = ring_tex, normalMap = asphalt_nrm, shininess = 6.0, specular = 0x101014})
	var mk_ring_strip = func(cx, cz, len_, vertical):
		var grp = Grp.new()
		var m = Msh.new(Geo.plane(len_, RING_W), ring_mat)
		m.rotation.x = -PI / 2.0
		m.receive_shadow = true
		grp.add(m)
		grp.position = Vector3(cx, 0.02, cz)
		if vertical:
			grp.rotation.y = PI / 2.0
		static_props.append(grp)
		Tex.road_marks(s4_world_root, len_, RING_W, cx, 0.03, cz, vertical)
	var sq_cx = (SQ.get("x0") + SQ.get("x1")) / 2.0
	var sq_cz = (SQ.get("z0") + SQ.get("z1")) / 2.0
	mk_ring_strip.call(sq_cx, SQ.get("z0") + RING_W / 2.0, SQ.get("x1") - SQ.get("x0"), false)
	mk_ring_strip.call(sq_cx, SQ.get("z1") - RING_W / 2.0, SQ.get("x1") - SQ.get("x0"), false)
	mk_ring_strip.call(SQ.get("x0") + RING_W / 2.0, sq_cz, SQ.get("z1") - SQ.get("z0") - RING_W * 2.0, true)
	mk_ring_strip.call(SQ.get("x1") - RING_W / 2.0, sq_cz, SQ.get("z1") - SQ.get("z0") - RING_W * 2.0, true)
	var grass_tex = Tex.surf("grass")
	var alun = Msh.new(Geo.plane(ALUN.get("x1") - ALUN.get("x0"), ALUN.get("z1") - ALUN.get("z0")), Mtl.lambert({map = grass_tex}))
	alun.rotation.x = -PI / 2.0
	alun.position = Vector3((ALUN.get("x0") + ALUN.get("x1")) / 2.0, 0.03, (ALUN.get("z0") + ALUN.get("z1")) / 2.0)
	alun.receive_shadow = true
	s4_world_root.add(alun)
	var pave_mat = Mtl.lambert({map = conc_tex})
	for _e1 in [[ALUN.get("x1") - ALUN.get("x0"), 40.0], [40.0, ALUN.get("z1") - ALUN.get("z0")]]:
		var sx = _e1[0]
		var sz = _e1[1]
		var path = Msh.new(Geo.plane(sx, sz), pave_mat)
		path.rotation.x = -PI / 2.0
		path.position = Vector3((ALUN.get("x0") + ALUN.get("x1")) / 2.0, 0.04, (ALUN.get("z0") + ALUN.get("z1")) / 2.0)
		path.receive_shadow = true
		static_props.append(path)
	var walk_w = 14.0
	var walk_tex = Tex.surf("pave")
	var walk_mat = Mtl.lambert({map = walk_tex})
	var curb_mat = Mtl.basic({color = 0xb8b1a1, toneMapped = false})
	var sidewalk = func(cx, cz, sx, sz):
		var m = Msh.new(Geo.plane(sx, sz), walk_mat)
		m.rotation.x = -PI / 2.0
		m.position = Vector3(cx, 0.045, cz)
		m.receive_shadow = true
		static_props.append(m)
	var curb_line = func(cx, cz, sx, sz):
		var m = Msh.new(Geo.plane(sx, sz), curb_mat)
		m.rotation.x = -PI / 2.0
		m.position = Vector3(cx, 0.05, cz)
		static_props.append(m)
	if true:
		var x0 = ROAD.get("x0")
		var x1 = SQ.get("x0")
		var mid = (x0 + x1) / 2.0
		var len_ = x1 - x0
		sidewalk.call(mid, -ROAD.get("hz") + walk_w / 2.0, len_, walk_w)
		sidewalk.call(mid, ROAD.get("hz") - walk_w / 2.0, len_, walk_w)
		curb_line.call(mid, -ROAD.get("hz") + walk_w, len_, 1.4)
		curb_line.call(mid, ROAD.get("hz") - walk_w, len_, 1.4)
	if true:
		var cx = (SQ.get("x0") + SQ.get("x1")) / 2.0
		var cz = (SQ.get("z0") + SQ.get("z1")) / 2.0
		var w = SQ.get("x1") - SQ.get("x0")
		var h = SQ.get("z1") - SQ.get("z0")
		sidewalk.call(cx, SQ.get("z0") + walk_w / 2.0, w, walk_w)
		sidewalk.call(cx, SQ.get("z1") - walk_w / 2.0, w, walk_w)
		sidewalk.call(SQ.get("x1") - walk_w / 2.0, cz, walk_w, h - 2.0 * walk_w)
		sidewalk.call(SQ.get("x0") + walk_w / 2.0, (SQ.get("z0") - ROAD.get("hz")) / 2.0, walk_w, -ROAD.get("hz") - SQ.get("z0"))
		sidewalk.call(SQ.get("x0") + walk_w / 2.0, (ROAD.get("hz") + SQ.get("z1")) / 2.0, walk_w, SQ.get("z1") - ROAD.get("hz"))
		var aw = ALUN.get("x1") - ALUN.get("x0")
		var ah = ALUN.get("z1") - ALUN.get("z0")
		sidewalk.call(cx, ALUN.get("z0") - walk_w / 2.0, aw + 2.0 * walk_w, walk_w)
		sidewalk.call(cx, ALUN.get("z1") + walk_w / 2.0, aw + 2.0 * walk_w, walk_w)
		sidewalk.call(ALUN.get("x0") - walk_w / 2.0, cz, walk_w, ah)
		sidewalk.call(ALUN.get("x1") + walk_w / 2.0, cz, walk_w, ah)
	var bld_mat = Mtl.lambert({color = 0x6a655c, map = Facades.make_facade_tex(2.0)})
	var add_wall = func(cx, cz, sx, sz, hgt = 44.0):
		var m = Msh.new(Geo.box(sx, hgt, sz), bld_mat)
		m.position = Vector3(cx, hgt / 2.0, cz)
		m.cast_shadow = true
		m.receive_shadow = true
		static_props.append(m)
	var t = 16.0
	add_wall.call((PARK.get("x0") + (S4_START.x - 55.0)) / 2.0, PARK.get("z0") - t / 2.0, S4_START.x - 55.0 - PARK.get("x0"), t, 90.0)
	add_wall.call((S4_START.x + 55.0 + PARK.get("x1")) / 2.0, PARK.get("z0") - t / 2.0, PARK.get("x1") - (S4_START.x + 55.0), t, 90.0)
	add_wall.call(PARK.get("x0") - t / 2.0, (PARK.get("z0") + PARK.get("z1")) / 2.0, t, PARK.get("z1") - PARK.get("z0"), 80.0)
	var hedge_mat = Mtl.lambert({color = 0x2e4426})
	var pillar_mat = Mtl.lambert({color = Palette.PAL.concrete})
	var hedge = func(cx, cz, sx, sz):
		var m = Msh.new(Geo.box(sx, 7.0, sz), hedge_mat)
		m.position = Vector3(cx, 3.5, cz)
		m.receive_shadow = true
		static_props.append(m)
	var pillar = func(cx, cz):
		var m = Msh.new(Geo.box(5.0, 13.0, 5.0), pillar_mat)
		m.position = Vector3(cx, 6.5, cz)
		m.cast_shadow = true
		static_props.append(m)
	if true:
		var nx0 = SQ.get("x0") - 7.0
		var nx1 = SQ.get("x1") + 7.0
		hedge.call((nx0 + S4_LANE.get("x0")) / 2.0, SQ.get("z0") - 4.0, S4_LANE.get("x0") - nx0, 6.0)
		hedge.call((S4_LANE.get("x1") + nx1) / 2.0, SQ.get("z0") - 4.0, nx1 - S4_LANE.get("x1"), 6.0)
	hedge.call((SQ.get("x0") + SQ.get("x1")) / 2.0, SQ.get("z1") + 4.0, SQ.get("x1") - SQ.get("x0") + 14.0, 6.0)
	hedge.call(SQ.get("x1") + 4.0, (SQ.get("z0") + SQ.get("z1")) / 2.0, 6.0, SQ.get("z1") - SQ.get("z0"))
	hedge.call(SQ.get("x0") - 4.0, (SQ.get("z0") - ROAD.get("hz") - 6.0) / 2.0, 6.0, -ROAD.get("hz") - 6.0 - SQ.get("z0"))
	hedge.call(SQ.get("x0") - 4.0, (ROAD.get("hz") + 6.0 + SQ.get("z1")) / 2.0, 6.0, SQ.get("z1") - (ROAD.get("hz") + 6.0))
	var x = SQ.get("x0")
	while x <= SQ.get("x1") + 1.0:
		pillar.call(x, SQ.get("z0") - 4.0)
		pillar.call(x, SQ.get("z1") + 4.0)
		x += 120.0
	var z = SQ.get("z0")
	while z <= SQ.get("z1") + 1.0:
		pillar.call(SQ.get("x1") + 4.0, z)
		if absf(z - ROAD.get("cz")) > ROAD.get("hz") + 10.0:
			pillar.call(SQ.get("x0") - 4.0, z)
		z += 120.0
	var _fn1 = func(g = null, w = null, h = null):
		g.fillStyle = "#d8d2c4"
		g.fillRect.call(0.0, 0.0, w, h)
		g.fillStyle = "#b3402e"
		var x2 = -h
		while x2 < w + h:
			g.beginPath.call()
			g.move_to(x2, h)
			g.line_to(x2 + 8.0, h)
			g.line_to(x2 + 8.0 + h, 0.0)
			g.line_to(x2 + h, 0.0)
			g.close_path()
			g["fill"].call()
			x2 += 16.0
	var stripe_tex = Tex.make_texture(64.0, 32.0, _fn1, 2.0, 1.0)
	var barrier_mat = Mtl.lambert({map = stripe_tex})
	var barrier_top_mat = Mtl.lambert({color = Palette.PAL.hazard})
	var barrier_foot_mat = Mtl.lambert({color = Palette.PAL.ink})
	road_gate = Grp.new()
	var gate_span = (ROAD.get("hz") + 2.0) * 2.0
	var gate_n = 3.0
	var bar_w = gate_span / gate_n
	for k in Kit.count(gate_n):
		var u = Grp.new()
		var body = Msh.new(Geo.box(7.0, 9.0, bar_w - 2.0), barrier_mat)
		body.position.y = 5.5
		body.cast_shadow = true
		body.receive_shadow = true
		u.add(body)
		var foot = Msh.new(Geo.box(10.0, 2.0, bar_w - 1.0), barrier_foot_mat)
		foot.position.y = 1.0
		u.add(foot)
		var rail = Msh.new(Geo.box(4.0, 2.2, bar_w - 2.0), barrier_top_mat)
		rail.position.y = 11.1
		u.add(rail)
		u.position = Vector3(Mth.rand(-1.5, 1.5), 0.0, -gate_span / 2.0 + bar_w * (k + 0.5))
		road_gate.add(u)
	road_gate.position = Vector3(S4_GATE.x, 0.0, S4_GATE.z)
	s4_world_root.add(road_gate)
	gate_blocker = {
		x = S4_GATE.x, z = S4_GATE.z, hx = 6.0, hz = ROAD.get("hz") + 4.0, axx = 1.0, axz = 0.0, azx = 0.0,
		azz = 1.0, rad = Kit.hypot(6.0, ROAD.get("hz") + 4.0), top = 13.0, standable = false,
	}
	road_gate.visible = false
	var car_geo = Geo.box(1.0, 1.0, 1.0)
	var glass_mat = Mtl.lambert({color = 0x1a222a})
	var car_scale = 7.0
	var suv_palette = [0x8f8a80, 0xb8b2a6, 0x4a5a50, 0x6e3a34, 0x37505a]
	var sed_palette = [0xb0aa9c, 0x50606a, 0x5a4a34, 0x74423a, 0x46584e]
	var add_blocker_box = func(x2, z2, hx, hz, top, standable):
		blockers.append({
			x = x2, z = z2, hx = hx, hz = hz, axx = 1.0, axz = 0.0, azx = 0.0, azz = 1.0,
			rad = Kit.hypot(hx, hz), top = top, standable = standable,
		})
	var car_half = func(yaw, h_long, h_short): return [h_long, h_short] if absf(sin(yaw)) > 0.5 else [h_short, h_long]
	var mk_car = func(x2, z2, yaw):
		var car0 = FuturisticSUV.build_futuristic_suv_mesh(car_scale, suv_palette[Kit.i32(Kit.rnd() * suv_palette.size())])
		car0.position = Vector3(x2, 0.0, z2)
		car0.rotation = Vector3(Mth.rand(-0.05, 0.05), yaw, Mth.rand(-0.06, 0.06))
		var car = Batch.merge_object_in_place(car0)
		s4_world_root.add(car)
		var _d1 = car_half.call(yaw, 17.0, 10.0)
		var hx = _d1[0]
		var hz = _d1[1]
		add_blocker_box.call(x2, z2, hx, hz, 9.0, false)
		register_occluder(car, 18.0, 16.0)
	var mk_sedan = func(x2, z2, yaw):
		var car0 = FuturisticSedan.build_futuristic_sedan_mesh(car_scale, sed_palette[Kit.i32(Kit.rnd() * sed_palette.size())])
		car0.position = Vector3(x2, 0.0, z2)
		car0.rotation = Vector3(Mth.rand(-0.04, 0.04), yaw, Mth.rand(-0.05, 0.05))
		var car = Batch.merge_object_in_place(car0)
		s4_world_root.add(car)
		var _d1 = car_half.call(yaw, 15.0, 9.0)
		var hx = _d1[0]
		var hz = _d1[1]
		add_blocker_box.call(x2, z2, hx, hz, 7.0, false)
		register_occluder(car, 16.0, 14.0)
	var mk_bus = func(x2, z2):
		var bus = Grp.new()
		var body = Msh.new(car_geo, Mtl.lambert({color = 0x6b5a2a}))
		body.scale = Vector3(70.0, 16.0, 20.0)
		body.position.y = 8.0
		body.cast_shadow = true
		bus.add(body)
		var win = Msh.new(car_geo, glass_mat)
		win.scale = Vector3(60.0, 5.0, 21.0)
		win.position.y = 12.0
		bus.add(win)
		bus.position = Vector3(x2, 0.0, z2)
		bus.rotation.y = Mth.rand(-0.08, 0.08)
		s4_world_root.add(bus)
		add_blocker_box.call(x2, z2, 36.0, 12.0, 16.0, false)
		register_occluder(bus, 38.0, 18.0)
	var mk_barrier = func(x2, z2, sx):
		var m = Msh.new(Geo.box(sx, 9.0, 10.0), Mtl.lambert({color = 0x8a8378}))
		m.position = Vector3(x2, 4.5, z2)
		m.cast_shadow = true
		m.receive_shadow = true
		static_props.append(m)
		add_blocker_box.call(x2, z2, sx / 2.0, 5.0, 9.0, true)
	var bay_line_mat = Mtl.basic({color = 0xd8d2be, toneMapped = false})
	var bay_w = 30.0
	var bay_d = 36.0
	var bay_line = func(cx, cz):
		var ln = Msh.new(Geo.plane(2.0, bay_d), bay_line_mat)
		ln.rotation.x = -PI / 2.0
		ln.position = Vector3(cx, 0.05, cz)
		static_props.append(ln)
	var stop_mat = Mtl.lambert({color = 0x8f887c})
	var wheel_stop = func(cx, cz):
		var m = Msh.new(Geo.box(16.0, 3.5, 4.0), stop_mat)
		m.position = Vector3(cx, 1.75, cz)
		m.cast_shadow = true
		m.receive_shadow = true
		static_props.append(m)
	var bay_x0 = OX - 125.0
	var bay_n = 14.0
	var bay_center = func(i): return bay_x0 + i * bay_w
	var build_bay_row = func(row_z, stop_z, car_fn, skip):
		for i in Kit.count(bay_n):
			if skip and skip.has(Kit.nk(i)):
				continue
			var cx = bay_center.call(i)
			bay_line.call(cx - bay_w / 2.0, row_z)
			wheel_stop.call(cx, stop_z)
			var mk = (car_fn.call(cx, i) if car_fn else null)
			if mk:
				mk.call()
			if i == bay_n - 1.0 or skip and skip.has(Kit.nk(i + 1.0)):
				bay_line.call(cx + bay_w / 2.0, row_z)
	var nrow_z = OZ - 198.0
	var nrow_stop = OZ - 214.0
	var door_bays = Kit.set_of([3.0, 4.0, 5.0])
	var nrow_cars = Kit.set_of([0.0, 1.0, 7.0, 10.0, 13.0])
	var _fn2 = func(cx = null, i = null):
		var _fn2 = func():
			if fmod(i, 2.0):
				mk_sedan.call(cx, nrow_z, Mth.rand(-0.02, 0.02))
			else:
				mk_car.call(cx, nrow_z, Mth.rand(-0.02, 0.02))
		return _fn2 if nrow_cars.has(Kit.nk(i)) else null
	build_bay_row.call(nrow_z, nrow_stop, _fn2, door_bays)
	var srow_z = OZ - 70.0
	var srow_stop = OZ - 52.0
	var south_cars = Kit.set_of([10.0])
	var srow_gaps = Kit.set_of([0.0, 1.0, 12.0, 13.0])
	var _fn3 = func(cx = null, i = null):
		var _fn3 = func():
			if fmod(i, 2.0):
				mk_car.call(cx, srow_z, PI + Mth.rand(-0.02, 0.02))
			else:
				mk_sedan.call(cx, srow_z, PI + Mth.rand(-0.02, 0.02))
		return _fn3 if south_cars.has(Kit.nk(i)) else null
	build_bay_row.call(srow_z, srow_stop, _fn3, srow_gaps)
	mk_sedan.call(bay_center.call(8.0) + 12.0, nrow_z + 20.0, 0.55)
	mk_car.call(OX + 96.0, OZ - 120.0, 1.25)
	mk_sedan.call(bay_center.call(4.0), srow_z - 26.0, PI - 0.4)
	var _fn4 = func(g = null, w = null, h = null):
		g.clearRect.call(0.0, 0.0, w, h)
		g.fillStyle = "rgba(206,200,180,0.85)"
		g.beginPath.call()
		g.move_to(w * 0.18, h * 0.4)
		g.line_to(w * 0.58, h * 0.4)
		g.line_to(w * 0.58, h * 0.26)
		g.line_to(w * 0.86, h * 0.5)
		g.line_to(w * 0.58, h * 0.74)
		g.line_to(w * 0.58, h * 0.6)
		g.line_to(w * 0.18, h * 0.6)
		g.close_path()
		g["fill"].call()
	var arrow_tex = Tex.make_texture(64.0, 64.0, _fn4, 1.0, 1.0)
	var arrow_mat = Mtl.basic({map = arrow_tex, transparent = true, toneMapped = false, depthWrite = false})
	var add_arrow = func(ax, az, heading = 0.0):
		var grp = Grp.new()
		var a = Msh.new(Geo.plane(32.0, 20.0), arrow_mat)
		a.rotation.x = -PI / 2.0
		grp.add(a)
		grp.position = Vector3(ax, 0.06, az)
		grp.rotation.y = heading
		static_props.append(grp)
	add_arrow.call(OX + 10.0, OZ - 134.0, 0.0)
	add_arrow.call(OX + 140.0, OZ - 134.0, 0.0)
	add_arrow.call(OX + 160.0, OZ - 105.0, -PI / 2.0)
	add_arrow.call(OX + 420.0, OZ - 8.0, 0.0)
	mk_sedan.call(OX + 420.0, OZ - 14.0, PI / 2.0 + 0.08)
	mk_sedan.call(OX + 560.0, OZ + 12.0, PI / 2.0 + 0.3)
	mk_car.call(OX + 700.0, OZ + 14.0, -PI / 2.0 - 0.06)
	mk_car.call(OX + 830.0, OZ - 14.0, -PI / 2.0 + 0.1)
	mk_car.call(OX + 950.0, OZ - 12.0, PI / 2.0 + 0.1)
	mk_sedan.call(OX + 1100.0, OZ + 14.0, 0.2)
	mk_bus.call(OX + 1250.0, OZ + 14.0)
	mk_car.call(OX + 1420.0, OZ + 16.0, PI / 2.0 - 0.05)
	mk_sedan.call(OX + 1550.0, OZ - 14.0, -PI / 2.0 - 0.1)
	mk_sedan.call(OX + 1670.0, OZ - 13.0, -PI / 2.0 - 0.35)
	mk_car.call(OX + 1800.0, OZ + 12.0, PI / 2.0 + 0.35)
	mk_barrier.call(OX + 2050.0, OZ - 22.0, 90.0)
	mk_car.call(OX + 2200.0, OZ + 12.0, -0.15)
	mk_sedan.call(OX + 2300.0, OZ + 14.0, PI / 2.0 + 0.06)
	mk_car.call(OX + 2600.0, OZ - 12.0, -PI / 2.0 - 0.08)
	mk_sedan.call(OX + 2750.0, OZ - 12.0, PI / 2.0 + 0.1)
	mk_sedan.call(OX + 2950.0, OZ + 13.0, PI / 2.0 + 0.1)
	mk_car.call(OX + 3080.0, OZ + 14.0, PI / 2.0 - 0.2)
	mk_car.call(OX + 3200.0, OZ - 14.0, PI / 2.0 + 0.3)
	mk_barrier.call(OX + 3380.0, OZ + 24.0, 90.0)
	var note_prop = func(x2, z2, sx, sz): prop_rects.append({x0 = x2 - sx / 2.0, x1 = x2 + sx / 2.0, z0 = z2 - sz / 2.0, z1 = z2 + sz / 2.0})
	var mk_prop_cover = func(build, x2, z2, sx, sy, sz, standable, yaw = 0.0):
		var m = build.call(sx, sy, sz)
		m.position = Vector3(x2, 0.0, z2)
		if yaw:
			m.rotation.y = yaw
		static_props.append(m)
		note_prop.call(x2, z2, sx, sz)
		add_blocker_box.call(x2, z2, sx / 2.0, sz / 2.0, sy, standable)
	var mk_prop_decor = func(build, x2, z2, sx, sy, sz, yaw = 0.0):
		if yaw == null:
			yaw = 0.0
		var m = build.call(sx, sy, sz)
		m.position = Vector3(x2, 0.0, z2)
		if yaw:
			m.rotation.y = yaw
		static_props.append(m)
		note_prop.call(x2, z2, sx, sz)
	mk_prop_decor.call(FuturisticBench.build_futuristic_bench_mesh, S4_END.x - 120.0, ALUN.get("z0") - 7.0, 44.0, 10.0, 16.0)
	mk_prop_decor.call(FuturisticBench.build_futuristic_bench_mesh, S4_END.x + 120.0, ALUN.get("z1") + 7.0, 44.0, 10.0, 16.0, PI)
	mk_prop_decor.call(FuturisticPlanter.build_futuristic_planter_mesh, ALUN.get("x0") + 24.0, ALUN.get("z0") + 24.0, 26.0, 34.0, 26.0)
	mk_prop_decor.call(FuturisticPlanter.build_futuristic_planter_mesh, ALUN.get("x1") - 24.0, ALUN.get("z0") + 24.0, 26.0, 34.0, 26.0)
	mk_prop_decor.call(FuturisticPlanter.build_futuristic_planter_mesh, ALUN.get("x0") + 24.0, ALUN.get("z1") - 24.0, 26.0, 34.0, 26.0)
	mk_prop_decor.call(FuturisticPlanter.build_futuristic_planter_mesh, ALUN.get("x1") - 24.0, ALUN.get("z1") - 24.0, 26.0, 34.0, 26.0)
	mk_prop_decor.call(FuturisticStall.build_futuristic_stall_mesh, S4_END.x + 140.0, SQ.get("z0") + RING_W + 18.0, 44.0, 40.0, 28.0)
	mk_prop_cover.call(FuturisticRubble.build_futuristic_rubble_mesh, OX + 1500.0, OZ - 24.0, 40.0, 14.0, 24.0, true)
	var pole_mat = Mtl.phong({color = 0x2b2d31, shininess = 30.0, specular = 0x3a3d42})
	var head_mat = Mtl.basic({color = 0xffe8bf, toneMapped = false})
	var add_lamp = func(x2, z2, color, inten, dist, arm = -PI / 2.0):
		if arm == null:
			arm = -PI / 2.0
		var g = Grp.new()
		var pole = Msh.new(Geo.cylinder(1.2, 1.9, 54.0, 8.0), pole_mat)
		pole.position.y = 27.0
		pole.cast_shadow = true
		g.add(pole)
		var has_arm = arm != null and arm != null
		var hx = 14.0 if has_arm else 0.0
		if has_arm:
			var a = Msh.new(Geo.box(15.0, 1.8, 1.8), pole_mat)
			a.position = Vector3(7.0, 52.0, 0.0)
			g.add(a)
		var head = Msh.new(Geo.box(9.0, 2.6, 5.0), head_mat)
		head.position = Vector3(hx, 51.0 if has_arm else 55.0, 0.0)
		g.add(head)
		var l = Lamp.new(color, inten, dist, 2.0)
		l.position = Vector3(hx, 49.5 if has_arm else 53.0, 0.0)
		g.add(l)
		Lighting.register_stage_light("campaign-4", l)
		g.position = Vector3(x2, 0.0, z2)
		if has_arm:
			g.rotation.y = arm
		s4_world_root.add(g)
	add_lamp.call(OX - 100.0, OZ - 216.0, 0xffe0a0, 0.7, 440.0)
	add_lamp.call(OX + 130.0, OZ - 216.0, 0xffe0a0, 0.7, 440.0)
	add_lamp.call(OX + 220.0, OZ - 216.0, 0xffe0a0, 0.7, 440.0)
	add_lamp.call(OX + 276.0, OZ - 44.0, 0xffe0a0, 0.6, 420.0, PI)
	var k = 0.0
	var x2 = ROAD.get("x0") + 260.0
	while x2 < SQ.get("x0") - 150.0:
		var north = fmod(k, 2.0) == 0.0
		add_lamp.call(x2, -ROAD.get("hz") + 3.0 if north else ROAD.get("hz") - 3.0, 0xfff0c0, 0.6, 480.0, -PI / 2.0 if north else PI / 2.0)
		x2 += 600.0
		k += 1.0
	add_lamp.call(SQ.get("x0") + 24.0, SQ.get("z0") + 24.0, 0xbfe4ff, 0.7, 620.0, -PI / 4.0)
	add_lamp.call(SQ.get("x1") - 24.0, SQ.get("z1") - 24.0, 0xbfe4ff, 0.7, 620.0, PI * 0.75)
	claim_decor(S4_SMASH.x - S4_SMASH.get("hx"), S4_SMASH.x + S4_SMASH.get("hx"), S4_SMASH.z - S4_SMASH.get("hz"), S4_SMASH.z + S4_SMASH.get("hz"))
	smash_ruko = SmashBuilding.spawn_smash_building(S4_SMASH.x, S4_SMASH.z, 0.0, {w = S4_SMASH.get("hx") * 2.0 - 4.0, d = S4_SMASH.get("hz") * 2.0 - 4.0, h = 34.0})
	build_roadside(static_props)
	s4_static_batch = Batch.add_merged_static(s4_world_root, static_props)
	var gx0 = PARK.get("x0") - 20.0
	var gx1 = SQ.get("x1") + 20.0
	var gz0 = SQ.get("z0") - 20.0
	var gz1 = SQ.get("z1") + 20.0
	var cell = 14.0
	var _fn5 = func(x3 = null, z2 = null):
		if not stage4_walk(x3, z2, 3.5):
			return false
		St._v3 = Vector3(x3, 0.0, z2)
		var _p1 := V3.of(St._v3)
		resolve(_p1, 3.5, 0.0)
		St._v3 = _p1.v()
		return absf(St._v3.x - x3) + absf(St._v3.z - z2) < 0.01
	nav_grid = Nav.make_nav_grid(gx0, gz0, cell, ceilf((gx1 - gx0) / cell), ceilf((gz1 - gz0) / cell), _fn5)
	WorldReg.register_campaign_world_root({
		key = "campaign-4", root = s4_world_root, lightsKey = "campaign-4",
		bounds = {x0 = gx0 - 400.0, x1 = gx1 + 400.0, z0 = gz0 - 400.0, z1 = gz1 + 400.0},
		warmupViews = [
			{x = S4_START.x, y = 0.0, z = S4_START.z},
			{
				x = SQ.get("x0") + (SQ.get("x1") - SQ.get("x0")) / 2.0, y = 0.0,
				z = SQ.get("z0") + (SQ.get("z1") - SQ.get("z0")) / 2.0,
			},
		],
	})


static func gable_roof_pose(hgt, d, rs, angle = 0.5):
	var len_ = d * 0.62
	var drop = sin(angle) * len_ / 2.0
	return {"len": len_, "drop": drop, "y": hgt + drop, "z": rs * d * 0.24, "rot": rs * angle}


static func build_roadside(static_props):
	var rx0 = ROAD.get("x0") + 20.0
	var rx1 = SQ.get("x0") - 26.0
	var len_ = rx1 - rx0
	var nx0 = PARK.get("x1") + 30.0
	var facade_tex = Facades.make_facade_tex(2.0)
	var lit_tex = Facades.make_lit_tex(2.0)
	var verge_tex = Tex.surf("grass")
	var verge_mat = Mtl.lambert({map = verge_tex})
	var verge_plane = func(x0, x1, s):
		var m = Msh.new(Geo.plane(x1 - x0, 300.0), verge_mat)
		m.rotation.x = -PI / 2.0
		m.position = Vector3((x0 + x1) / 2.0, 0.006, s * (ROAD.get("hz") + 150.0))
		m.receive_shadow = true
		static_props.append(m)
	verge_plane.call(rx0 - 40.0, rx1, 1.0)
	verge_plane.call(nx0, rx1, -1.0)
	var ruko_cols = [0x8a7f6a, 0x9a5a4a, 0x6a7a5a, 0x7a6a8a, 0xb0a48a, 0x5a6a7a, 0xa88a5a, 0x86603f]
	var canopy_cols = [0xc0503a, 0x3a7a5a, 0x4a5a8a, 0xb8863a]
	var roof_cols = [0x7e4434, 0x6e3a30, 0x54585e, 0x7a5a3a]
	var house_cols = [0xcfc7b2, 0xb8ab8f, 0x9fae9a, 0xc2b4a4, 0xa8b2bd]
	var pick = func(arr): return arr[Kit.i32(Kit.rnd() * Kit.len_of(arr))]
	var lam = func(color, map = null): return Mtl.lambert({color = color, map = map} if map else {color = color})
	var dark_front = Mtl.basic({color = 0x17181c})
	var sign_mat = Mtl.lambert({color = Palette.PAL.white})
	var pole_thin = Mtl.lambert({color = Palette.PAL.steel})
	var grass_mat = Mtl.lambert({color = 0x33502a})
	var hedge_mat = Mtl.lambert({color = 0x2e4426})
	var trees = []
	var add_tree = func(x, z):
		if not clear_of_zones(x - 6.0, x + 6.0, z - 6.0, z + 6.0):
			return
		for r in decor_rects:
			if x > r.get("x0") - 4.0 and x < r.get("x1") + 4.0 and z > r.get("z0") - 4.0 and z < r.get("z1") + 4.0:
				return
		trees.append({x = x, z = z})
	var j_mat = Mtl.lambert({color = 0x6a6a72})
	var j_deck_mat = Mtl.lambert({color = 0x80808a})
	for jx in [rx0 + len_ * 0.4, rx0 + len_ * 0.78]:
		var deck = Msh.new(Geo.box(9.0, 3.0, ROAD.get("hz") * 2.0 + 48.0), j_deck_mat)
		deck.position = Vector3(jx, 52.0, 0.0)
		s4_world_root.add(deck)
		var roof = Msh.new(Geo.box(11.0, 1.4, ROAD.get("hz") * 2.0 + 48.0), j_mat)
		roof.position = Vector3(jx, 60.0, 0.0)
		s4_world_root.add(roof)
		for s in [-1.0, 1.0]:
			var col = Msh.new(Geo.box(5.0, 52.0, 5.0), j_mat)
			col.position = Vector3(jx, 26.0, s * (ROAD.get("hz") + 18.0))
			s4_world_root.add(col)
			var tower = Msh.new(Geo.box(13.0, 52.0, 15.0), j_mat)
			tower.position = Vector3(jx, 26.0, s * (ROAD.get("hz") + 42.0))
			tower.cast_shadow = true
			s4_world_root.add(tower)
			claim_decor(jx - 8.0, jx + 8.0, s * (ROAD.get("hz") + 42.0) - 9.0, s * (ROAD.get("hz") + 42.0) + 9.0)
			if s > 0.0:
				register_occluder(tower, 13.0, 52.0)
	var build_lot = func(x, s, type):
		var w = null
		var d = null
		var hgt = null
		if type == "gedung":
			w = Mth.rand(50.0, 70.0)
			d = Mth.rand(44.0, 60.0)
			hgt = Mth.rand(110.0, 200.0)
		elif type == "ruko":
			w = Mth.rand(38.0, 58.0)
			d = Mth.rand(32.0, 48.0)
			hgt = Mth.rand(34.0, 78.0)
		elif type == "toko" or type == "warung":
			w = Mth.rand(22.0, 30.0)
			d = Mth.rand(16.0, 22.0)
			hgt = 13.0
		elif type == "rumah":
			w = Mth.rand(30.0, 44.0)
			d = Mth.rand(26.0, 36.0)
			hgt = 15.0
		elif type == "bengkel":
			w = Mth.rand(42.0, 58.0)
			d = Mth.rand(34.0, 44.0)
			hgt = 21.0
		elif type == "sekolah":
			w = Mth.rand(74.0, 96.0)
			d = Mth.rand(30.0, 40.0)
			hgt = 24.0
		else:
			w = Mth.rand(50.0, 80.0)
			d = Mth.rand(40.0, 60.0)
			hgt = 0.0
		var setback = 4.0 if type == "taman" else Mth.rand(2.0, 12.0)
		var z_near = s * (ROAD.get("hz") + 22.0 + setback)
		var bx = x + w / 2.0
		var bz = z_near + s * d / 2.0
		if not claim_decor(x, x + w, minf(z_near, z_near + s * d), maxf(z_near, z_near + s * d)):
			return w
		var g = Grp.new()
		g.position = Vector3(bx, 0.0, bz)
		if type == "gedung" or type == "ruko":
			var body = Msh.new(Geo.box(w, hgt, d), lam.call(pick.call(ruko_cols), facade_tex))
			body.position.y = hgt / 2.0
			body.cast_shadow = true
			body.receive_shadow = true
			g.add(body)
			if type == "ruko":
				var can = Msh.new(Geo.box(w + 4.0, 2.0, 9.0), lam.call(pick.call(canopy_cols)))
				can.position = Vector3(0.0, 13.0, -s * (d / 2.0 + 4.0))
				g.add(can)
				var sign_ = Msh.new(Geo.box(w * 0.8, 5.0, 1.2), sign_mat)
				sign_.position = Vector3(0.0, 18.5, -s * (d / 2.0 + 0.9))
				g.add(sign_)
			else:
				var top = Msh.new(Geo.box(w * 0.5, 10.0, d * 0.5), lam.call(0x54504a))
				top.position.y = hgt + 5.0
				g.add(top)
		elif type == "toko" or type == "warung":
			var body = Msh.new(Geo.box(w, 13.0, d), lam.call(0x8a7a5a))
			body.position.y = 6.5
			body.cast_shadow = true
			g.add(body)
			var roof = Msh.new(Geo.box(w + 5.0, 1.6, d + 6.0), lam.call(pick.call(canopy_cols)))
			roof.position = Vector3(0.0, 14.3, -s * 2.0)
			g.add(roof)
			var front = Msh.new(Geo.box(w * 0.7, 8.0, 0.6), dark_front)
			front.position = Vector3(0.0, 5.0, -s * (d / 2.0 + 0.1))
			g.add(front)
		elif type == "rumah":
			var body = Msh.new(Geo.box(w, hgt, d), lam.call(pick.call(house_cols)))
			body.position.y = hgt / 2.0
			body.cast_shadow = true
			body.receive_shadow = true
			g.add(body)
			var r_mat = lam.call(pick.call(roof_cols))
			for rs in [-1.0, 1.0]:
				var rp = gable_roof_pose(hgt, d, rs)
				var slope = Msh.new(Geo.box(w + 6.0, 1.4, rp.get("len")), r_mat)
				slope.position = Vector3(0.0, rp.y, rp.z)
				slope.rotation.x = rp.get("rot")
				slope.cast_shadow = true
				g.add(slope)
			var door = Msh.new(Geo.box(5.0, 9.0, 0.6), lam.call(Palette.PAL.wood))
			door.position = Vector3(Mth.rand(-w * 0.25, w * 0.25), 4.5, -s * (d / 2.0 + 0.1))
			g.add(door)
		elif type == "bengkel":
			var body = Msh.new(Geo.box(w, hgt, d), lam.call(0x7d8288))
			body.position.y = hgt / 2.0
			body.cast_shadow = true
			g.add(body)
			var roof = Msh.new(Geo.box(w + 4.0, 1.6, d + 4.0), lam.call(0x565b61))
			roof.position = Vector3(0.0, hgt + 1.0, s * 1.0)
			roof.rotation.x = s * 0.06
			g.add(roof)
			var bay = Msh.new(Geo.box(w * 0.55, hgt * 0.68, 0.6), dark_front)
			bay.position = Vector3(-w * 0.12, hgt * 0.34, -s * (d / 2.0 + 0.1))
			g.add(bay)
			var sign_ = Msh.new(Geo.box(w * 0.6, 4.5, 1.2), lam.call(Palette.PAL.amber))
			sign_.position = Vector3(0.0, hgt + 4.0, -s * (d / 2.0 - 2.0))
			g.add(sign_)
		elif type == "sekolah":
			var body = Msh.new(Geo.box(w, hgt, d * 0.7), lam.call(0xcfc7b2, facade_tex))
			body.position = Vector3(0.0, hgt / 2.0, s * d * 0.15)
			body.cast_shadow = true
			body.receive_shadow = true
			g.add(body)
			var roof = Msh.new(Geo.box(w + 4.0, 1.6, d * 0.7 + 6.0), lam.call(0x6e3a30))
			roof.position = Vector3(0.0, hgt + 0.9, s * d * 0.15)
			g.add(roof)
			var pole = Msh.new(Geo.cylinder(0.5, 0.5, 26.0, 6.0), pole_thin)
			pole.position = Vector3(-w * 0.28, 13.0, -s * d * 0.32)
			g.add(pole)
			var fr = Msh.new(Geo.box(6.0, 2.0, 0.4), lam.call(Palette.PAL.hazard))
			fr.position = Vector3(-w * 0.28 + 3.2, 24.4, -s * d * 0.32)
			g.add(fr)
			var fw = Msh.new(Geo.box(6.0, 2.0, 0.4), lam.call(Palette.PAL.white))
			fw.position = Vector3(-w * 0.28 + 3.2, 22.4, -s * d * 0.32)
			g.add(fw)
		else:
			var grass = Msh.new(Geo.plane(w, d), grass_mat)
			grass.rotation.x = -PI / 2.0
			grass.position.y = 0.02
			grass.receive_shadow = true
			g.add(grass)
			var hb = Msh.new(Geo.box(w, 3.5, 2.0), hedge_mat)
			hb.position = Vector3(0.0, 1.75, -s * (d / 2.0 - 1.0))
			g.add(hb)
			var k = 0.0
			var n = 3.0 + Kit.i32(Kit.rnd() * 3.0)
			while k < n:
				trees.append({x = bx + Mth.rand(-w * 0.4, w * 0.4), z = bz + Mth.rand(-d * 0.4, d * 0.4)})
				k += 1.0
		var b = Batch.merge_object_in_place(g)
		s4_world_root.add(b)
		if s > 0.0 and hgt > 0.0:
			register_occluder(b, Kit.hypot(w, d) / 2.0, hgt + 6.0)
		return w
	var fill_side = func(s, x_start, types):
		var x = x_start
		var i = 0.0
		while x < rx1 - 36.0:
			var _v1 = i
			i += 1.0
			x += build_lot.call(x, s, types[fmod(_v1, Kit.len_of(types))]) + Mth.rand(8.0, 22.0)
	fill_side.call(1.0, rx0, ["ruko", "toko", "ruko", "rumah", "bengkel", "ruko", "warung", "taman"])
	fill_side.call(-1.0, nx0, ["ruko", "rumah", "gedung", "warung", "sekolah", "ruko", "taman", "bengkel", "rumah"])
	var fence_mat = Mtl.lambert({color = 0x54504a})
	var x = rx0
	while x < rx1 - 84.0:
		var f = Msh.new(Geo.box(84.0, 8.0, 1.6), fence_mat)
		f.position = Vector3(x + 42.0, 4.0, ROAD.get("hz") + 11.0)
		static_props.append(f)
		x += 110.0
	var city_mat = Facades.make_city_mat(facade_tex, lit_tex)
	var bg = []
	var try_bg = func(x2, z, w2, d2, h2):
		if not claim_decor(x2 - w2 / 2.0, x2 + w2 / 2.0, z - d2 / 2.0, z + d2 / 2.0):
			return
		bg.append({
			x = x2, z = z, w = w2, d = d2, h = h2, ry = Mth.rand(-0.04, 0.04), rz = 0.0,
			color = Facades.CITY_PALETTE[Kit.i32(Kit.rnd() * Facades.CITY_PALETTE.size())],
		})
	var x2 = nx0
	while x2 < rx1:
		for row in [150.0, 250.0]:
			if Kit.rnd() < 0.3:
				continue
			try_bg.call(x2 + Mth.rand(-14.0, 14.0), -(ROAD.get("hz") + row) + Mth.rand(-16.0, 16.0), Mth.rand(48.0, 92.0), Mth.rand(44.0, 78.0), Mth.rand(200.0, 360.0) if row > 200.0 else Mth.rand(120.0, 240.0))
		x2 += Mth.rand(64.0, 104.0)
	var x3 = SQ.get("x0") - 40.0
	while x3 < SQ.get("x1") + 60.0:
		try_bg.call(x3, SQ.get("z0") - Mth.rand(90.0, 200.0), Mth.rand(50.0, 90.0), Mth.rand(44.0, 80.0), Mth.rand(90.0, 240.0))
		x3 += Mth.rand(70.0, 110.0)
	var z = SQ.get("z0")
	while z < SQ.get("z1", NAN):
		try_bg.call(SQ.get("x1") + Mth.rand(90.0, 200.0), z, Mth.rand(50.0, 90.0), Mth.rand(44.0, 80.0), Mth.rand(80.0, 220.0))
		z += Mth.rand(70.0, 110.0)
	Facades.fill_building_instances(Rig.scene, bg, city_mat)
	var x4 = rx0
	var _go1 = false
	while true:
		if _go1:
			x4 += 58.0
		_go1 = true
		if not (x4 < rx1):
			break
		if Kit.rnd() < 0.4:
			continue
		add_tree.call(x4 + Mth.rand(-10.0, 10.0), ROAD.get("hz") + 12.0 + Mth.rand(-3.0, 3.0))
	var x5 = nx0
	var _go2 = false
	while true:
		if _go2:
			x5 += 58.0
		_go2 = true
		if not (x5 < rx1):
			break
		if Kit.rnd() < 0.4:
			continue
		add_tree.call(x5 + Mth.rand(-10.0, 10.0), -(ROAD.get("hz") + 12.0) + Mth.rand(-3.0, 3.0))
	var x6 = SQ.get("x0") + 20.0
	while x6 < SQ.get("x1", NAN):
		add_tree.call(x6 + Mth.rand(-8.0, 8.0), SQ.get("z0") - Mth.rand(18.0, 44.0))
		x6 += 64.0
	var z2 = SQ.get("z0") + 30.0
	while z2 < SQ.get("z1", NAN):
		add_tree.call(SQ.get("x1") + Mth.rand(18.0, 44.0), z2 + Mth.rand(-8.0, 8.0))
		z2 += 64.0
	var field = Tex.tree_field(s4_world_root)
	for i in trees.size():
		var t = trees[i]
		var k = Mth.rand(26.0, 40.0) / 27.0
		field.sow.call("tree", t.x, 0.0, t.z, k, k, k, i, i)
	field.flush.call()


static func place_robots():
	var counts = CampCommon.scale_spawn_counts(S4_ROBOTS.map(func(s): return s[2]), 4.0)
	var _fn1 = func(_p1, si):
		var sx = _p1[0]
		var sz = _p1[1]
		var n = _p1[2]
		var ranged_cls = Kit.or_(Kit.at(S4_RANGED, si + 1.0), [])
		for k in Kit.count(counts[si]):
			St._v3 = Vector3(sx + Mth.rand(-24.0, 24.0), 0.0, sz + Mth.rand(-18.0, 18.0))
			var _p2 := V3.of(St._v3)
			resolve(_p2, 4.0, 0.0)
			St._v3 = _p2.v()
			if not stage4_walk(St._v3.x, St._v3.z, 4.0):
				St._v3 = Vector3(sx, 0.0, sz)
			CampCommon.spawn_campaign_robot(St._v3.x, St._v3.z, 4.0, Kit.or_(Kit.at(ranged_cls, fmod(k, maxf(1.0, n))), "C"))
	Kit.for_each_i(S4_ROBOTS, _fn1)
	place_supplies()


static func place_supplies():
	var put = func(w, x, z): return Drops.spawn_ammo_drop(x, z, w, 1000000000.0)
	var med = func(x, z): return Drops.spawn_medkit_drop(x, z, 1000000000.0)
	put.call("rifle", OX + 220.0, OZ - 130.0)
	put.call("shotgun", OX + 40.0, OZ - 60.0)
	med.call(OX + 130.0, OZ - 200.0)
	put.call("rifle", OX + 1400.0, OZ - 18.0)
	put.call("launcher", OX + 2400.0, OZ + 16.0)
	med.call(OX + 1900.0, OZ + 20.0)
	med.call(OX + 3400.0, OZ - 18.0)


static func place_barrels():
	for _e1 in S4_BARRELS:
		var x = _e1[0]
		var z = _e1[1]
		Barrels.spawn_barrel(x, z, 0.0)


static func open_gate():
	if road_gate:
		road_gate.visible = false
	var gi = Kit.index_of(blockers, gate_blocker)
	if gi >= 0.0:
		blockers.remove_at(gi)


static func stage4_robot_in_town_square(z):
	if not z or z.get("stage") != 4.0 or not z.get("mesh"):
		return false
	var r = 4.5 * Kit.or_(z.get("scl"), 1.0)
	return z.get("mesh").position.x >= SQ.get("x0") - r and z.get("mesh").position.x <= SQ.get("x1") + r and z.get("mesh").position.z >= SQ.get("z0") - r and z.get("mesh").position.z <= SQ.get("z1") + r


static func count_stage4_robots_in_town_square():
	var n = 0.0
	for z in St.robots:
		if stage4_robot_in_town_square(z):
			n += 1.0
	return n


static func alert_stage4_survivors():
	for z in St.robots:
		if not z or z.get("stage") != 4.0:
			continue
		z.state = "chasing"
		z.windT = 0.0
		z.fireCd = minf(Kit.or_(z.get("fireCd"), 0.0), 0.2)
		z.mesh.visible = true


static func kill_stage4_robots_outside_town_square():
	var killed = 0.0
	for i in range(St.robots.size() - 1, -1, -1):
		var z = St.robots[i]
		if not z or z.get("stage") != 4.0 or stage4_robot_in_town_square(z):
			continue
		Robots.kill_robot(i, {cause = "explosion"})
		killed += 1.0
	return killed


static func on_boss_down():
	boss_defeated = true
	var purged = kill_stage4_robots_outside_town_square()
	arena_locked = false
	Dom.hide_boss_hud()
	if purged > 0.0:
		Dom.show_stage_msg("TANK DESTROYED - %s STRAGGLERS CUT OFF" % [Kit.s(purged)])
	Sfx.stop_music()
	outro_delay_t = -1.0
	Hud.update_ui()


static func sync_tank_boss_hud():
	if not tank or boss_defeated or tank.get("dead") or intro.isActive.call() or not intro.isDone.call() or outro.isActive.call():
		Dom.hide_boss_hud()
		return
	var state = "ENGAGED"
	if tank.get("holdT", NAN) > 0.0:
		state = "ENGAGING"
	elif tank.get("phase") == "turn":
		state = "CHARGE WARNING"
	elif tank.get("phase") == "chargeOut" or tank.get("phase") == "chargeBack":
		state = "CHARGING"
	elif tank.get("phase") == "away":
		state = "MORTAR BARRAGE"
	elif tank.get("phase") == "straighten":
		state = "REPOSITIONING"
	Dom.set_boss_hud({name = "N.U.S.A. WAR TANK", hp = tank.get("hp"), maxHp = tank.get("maxHp"), state = state})


func id():
	return "campaign-4"


func lights_key():
	return "campaign-4"


func enter(_a0 = null):
	SaveGame.save_campaign_stage(4.0)
	ensure_world()
	for i in range(St.robots.size() - 1, -1, -1):
		if St.robots[i].get("stage") == 3.0:
			Robots.dispose_robot(St.robots[i])
			Rig.scene.remove(St.robots[i].get("mesh"))
			St.robots.remove_at(i)
	if tank:
		Tank.dispose_tank(tank)
		tank = null
	boss_spawned = false
	boss_defeated = false
	exit_hint_t = 0.0
	win_fired = false
	outro_delay_t = -1.0
	arena_locked = false
	Dom.hide_boss_hud()
	intro.reset.call()
	outro.reset.call()
	SmashBuilding.reset_smash_building(smash_ruko)
	open_gate()
	place_robots()
	Barrels.reset_barrels()
	place_barrels()
	Occlusion.reset_stage_occluders(S4_OCC)
	Lighting.apply_light_preset(Rig.scene, "night")
	Cityscape.exit_city_env()
	Rig.camera.position = Vector3(S4_START.x, Cfg.data.player.eyeHeight, S4_START.z)
	Rig.camera.quaternion = Quaternion(0.0, -0.7071, 0.0, 0.7071)
	St.player.vy = 0.0
	St.player.onGround = true
	Dom.show_stage_msg("CLEAR THE HIGHWAY — REACH THE TOWN SQUARE")
	Hud.update_ui()


func exit():
	if intro:
		intro.reset.call()
	if outro:
		outro.reset.call()
	if tank:
		Tank.dispose_tank(tank)
		tank = null
	arena_locked = false
	Dom.hide_boss_hud()
	Dom.hide_stage_radio_dialogue()
	Sfx.stop_music()


func restart_scene():
	return SceneMan.stage_scene_for(1.0)


func award_kill(_a0 = null):
	return CampCommon.campaign_award_kill(_a0)


func cheat_skip_to_stage(n = null):
	return Transition.campaign_jump_to_stage(n)


func update_mode(dt = null, _a1 = null):
	update_occluders(dt)
	SmashBuilding.update_smash_building(smash_ruko, dt)
	intro.update.call(dt)
	if tank:
		Tank.update_tank(tank, dt)
	sync_tank_boss_hud()
	if tank and intro.isDone.call() and not intro.isActive.call():
		if tank.get("dead") and not boss_defeated:
			on_boss_down()
		if boss_defeated and not outro.isActive.call() and not outro.isDone.call() and not win_fired and tank.get("deathPhase") == "wreck":
			var square_robots = count_stage4_robots_in_town_square()
			if square_robots > 0.0:
				outro_delay_t = -1.0
				var now = Kit.now()
				if now - exit_hint_t > 2500.0:
					exit_hint_t = now
					Dom.show_pickup("Clear %s hostiles in the town square!" % [Kit.s(square_robots)], "#ffb04a")
			elif outro_delay_t < 0.0:
				outro_delay_t = maxf(0.0, Cfg.data.campaign.tankOutro.preCutsceneDelaySec)
			else:
				outro_delay_t = maxf(0.0, outro_delay_t - dt)
				if outro_delay_t <= 0.0:
					outro.start.call()
		if outro.isActive.call():
			outro.update.call(dt)
		Hud.update_ui()


func player_collide(pos = null, old_x = null, old_z = null, feet_y = null):
	slide_union(pos, old_x, old_z, St.player.get("radius"))
	resolve(pos, St.player.get("radius"), feet_y)
	slide_union(pos, old_x, old_z, St.player.get("radius"))
	Barrels.resolve_barrel_block(pos, St.player.get("radius"))
	Tank.resolve_tank_block(tank, pos)
	if intro.isHeliSpawned.call() and not intro.isDone.call() and not intro.isActive.call() and pos.x > SQ.get("x0") + 2.0 and pos.x < SQ.get("x1") - 2.0 and pos.z > SQ.get("z0") + 2.0 and pos.z < SQ.get("z1") - 2.0:
		alert_stage4_survivors()
		intro.start.call()
	var r = St.player.get("radius")
	if boss_spawned and not boss_defeated and not arena_locked and pos.x > ALUN.get("x0") + r + 2.0 and pos.x < ALUN.get("x1") - r - 2.0 and pos.z > ALUN.get("z0") + r + 2.0 and pos.z < ALUN.get("z1") - r - 2.0:
		arena_locked = true
		if tank:
			tank.holdT = Kit.or_(Cfg.data.campaign.bosses.tank.get("engageDelaySec"), 2.0)
		Dom.show_stage_msg("THE DUEL BEGINS — NO WAY OUT UNTIL THE TANK FALLS!")
	if arena_locked:
		if pos.x < ALUN.get("x0") + r:
			pos.x = ALUN.get("x0") + r
		elif pos.x > ALUN.get("x1") - r:
			pos.x = ALUN.get("x1") - r
		if pos.z < ALUN.get("z0") + r:
			pos.z = ALUN.get("z0") + r
		elif pos.z > ALUN.get("z1") - r:
			pos.z = ALUN.get("z1") - r
	if not intro.isHeliSpawned.call() and absf(pos.z - S4_GATE.z) <= ROAD.get("hz", NAN) and pos.x > S4_GATE.x - 70.0 and pos.x < S4_GATE.x + 70.0:
		var now = Kit.now()
		if now - exit_hint_t > 2500.0:
			exit_hint_t = now
			Dom.show_pickup("The town square route is open. Push through!", "#ffb04a")


func ground_height(x = null, z = null, feet_y = null):
	return Coll.blockers_ground_height(x, z, feet_y, blockers)


func cam_offset():
	var _v1 = outro.camOffset.call()
	return (_v1 if Kit.truthy(_v1) else intro.camOffset.call())


func cam_bounds():
	return {x0 = SQ.get("x0"), x1 = SQ.get("x1"), z0 = SQ.get("z0"), z1 = SQ.get("z1"), groundY = 0.0} if arena_locked else null


func bullet_blocked(_a0 = null):
	return false


func grenade_collide(g = null, old_gx = null, old_gz = null):
	if not stage4_walk(g.get("mesh").position.x, g.get("mesh").position.z, Grenades.NADE_R):
		g.mesh.position.x = old_gx
		g.mesh.position.z = old_gz
		g.vx = -g.get("vx") * 0.45
		g.vz = -g.get("vz") * 0.45
	var _p1 := V3.of(g.mesh.position)
	resolve(_p1, Grenades.NADE_R, g.get("mesh").position.y - Grenades.NADE_R)
	g.mesh.position = _p1.v()


var _ai_cfg: Dictionary = {}
var _clamp_cfg: Dictionary = {}


func robot_ai(z = null, dt = null, step_ = null):
	if _ai_cfg.is_empty() or _ai_cfg.get("nav") != nav_grid:
		_ai_cfg = {walkable = stage4_walk, resolve = resolve, nav = nav_grid}
	return CampCommon.campaign_robot_ai(z, dt, step_, _ai_cfg)


func clamp_robot(z = null, old_x = null, old_z = null):
	if _clamp_cfg.is_empty():
		_clamp_cfg = {walkable = stage4_walk, resolve = resolve}
	CampCommon.campaign_clamp_robot(z, old_x, old_z, _clamp_cfg)


func clamp_drop_pos(x = null, z = null):
	return [x, z]


func hud_status():
	if intro.isActive.call():
		return "Reach the town square"
	if tank and not boss_defeated:
		return "Destroy the war tank"
	elif boss_defeated and count_stage4_robots_in_town_square() > 0.0:
		return "Clear the town square"
	elif boss_defeated:
		return "Find a new route to Bandung"
	elif intro.isHeliSpawned.call():
		return "Reach the extraction helicopter"
	return "Reach the town square"


func radar_landmarks(plot = null):
	plot.call(S4_END.x - Rig.camera.position.x, S4_END.z - Rig.camera.position.z, "#2eff6a" if intro.isHeliSpawned.call() else "#ffb04a", 5.0, true)
