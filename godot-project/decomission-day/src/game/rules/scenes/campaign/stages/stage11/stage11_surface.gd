class_name GameStage11Surface
extends "res://src/game/engine/scene_hooks.gd"

# port dari src/scenes/campaign/stages/stage11/surface.js

const AsciiCine = preload("res://src/game/engine/ascii_cine.gd")
const Barrels = preload("res://src/game/rules/entities/barrels.gd")
const CampCommon = preload("res://src/game/rules/scenes/campaign/utility/camp_common.gd")
const Cfg = preload("res://src/game/engine/cfg.gd")
const Cityscape = preload("res://src/game/rules/scenes/campaign/utility/cityscape.gd")
const Coll = preload("res://src/game/engine/coll.gd")
const Crates = preload("res://src/game/rules/entities/crates.gd")
const Dom = preload("res://src/game/engine/dom.gd")
const Drops = preload("res://src/game/rules/entities/drops.gd")
const Inp = preload("res://src/game/engine/inp.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Lighting = preload("res://src/game/engine/lighting.gd")
const Plr = preload("res://src/game/rules/entities/plr.gd")
const Rig = preload("res://src/game/engine/rig.gd")
const St = preload("res://src/game/rules/core/st.gd")
const Stage11ChapterCamera = preload("res://src/game/rules/scenes/campaign/stages/stage11/stage11_chapter_camera.gd")
const Stage11CityBlockades = preload("res://src/game/rules/scenes/campaign/stages/stage11/stage11_city_blockades.gd")
const Stage11CityRoads = preload("res://src/game/rules/scenes/campaign/stages/stage11/stage11_city_roads.gd")
const Stage11Root = preload("res://src/game/rules/scenes/campaign/stages/stage11/stage11_root.gd")
const Stage11Runtime = preload("res://src/game/rules/scenes/campaign/stages/stage11/stage11_runtime.gd")
const Stage11SurfaceWorld = preload("res://src/game/rules/scenes/campaign/stages/stage11/stage11_surface_world.gd")
const Stage11WeaponVehicles = preload("res://src/game/rules/scenes/campaign/stages/stage11/stage11_weapon_vehicles.gd")
const V3 = preload("res://src/game/engine/v3.gd")
const WorldReg = preload("res://src/game/engine/world_reg.gd")

const SPOT_MIN_GAP := 34.0
const SPOT_HEADROOM := 1.25
const SPOT_SPACING := 90.0
const SPOT_SPACING_MIN := 40.0

const OPENING_SHOTS := {surfaceReveal = "ikn_axis", rootBelow = "ikn_root"}

static var city_cam = null
static var cine = null
static var elapsed = null
static var descent_committed = null
static var blockade_warned = null
static var combat_key = null
static var combat_cam_blend = null
static var patrol_placed = null
static var spot_pool = null
static var spot_spacing = null
static var surface_scene = null


static func _boot():
	city_cam = Kit.merge([Stage11ChapterCamera.STAGE11_CHAPTER_CAMERA])
	cine = null
	elapsed = 0.0
	descent_committed = false
	blockade_warned = false
	combat_key = null
	combat_cam_blend = 0.0
	patrol_placed = 0.0
	spot_pool = []
	spot_spacing = SPOT_SPACING
	surface_scene = GameStage11Surface.new()


func _init():
	_hk = {id = true, enter = true, exit = true, update_mode = true, player_collide = true, ground_height = true, cam_offset = true, bullet_blocked = true, blast_blocked = true, grenade_collide = true, robot_ai = true, clamp_robot = true, clamp_drop_pos = true, hud_status = true, radar_landmarks = true}


static func near(p, r):
	return Kit.hypot(Rig.camera.position.x - p.x, Rig.camera.position.z - p.z) <= r


static func smooth(t):
	t = maxf(0.0, minf(1.0, t))
	return t * t * (3.0 - 2.0 * t)


static func vehicle_cfg():
	return Cfg.data.campaign.stage11.forestVehicles


static func point_in_city_view(x, z, y = 8.0):
	return Rig.in_view(x, y if y != null else 8.0, z, city_cam)


static func combat_zoom():
	var c = vehicle_cfg().get("camera")
	var base = Kit.or_(Kit.hypot(c.get("normal").x, c.get("normal").z), 1.0)
	return {
		plan = Kit.hypot(c.get("combat").x, c.get("combat").z) / base,
		height = c.get("combat").y / Kit.or_(Kit.g(c.get("normal"), "y"), 1.0),
	}


static func stage11_city_camera_at(blend):
	var b = Stage11ChapterCamera.STAGE11_CHAPTER_CAMERA
	var z = combat_zoom()
	var s = smooth(blend)
	return {
		x = b.x * (1.0 + (z.get("plan") - 1.0) * s), y = b.y * (1.0 + (z.get("height") - 1.0) * s),
		z = b.z * (1.0 + (z.get("plan") - 1.0) * s),
	}


static func update_combat_camera(dt):
	if combat_key != null and Stage11WeaponVehicles.stage11_weapon_vehicle_group_cleared(Stage11WeaponVehicles.STAGE11_CITY_VEHICLE_GROUP, combat_key):
		combat_key = null
	if combat_key == null:
		var visible = Stage11WeaponVehicles.stage11_visible_weapon_vehicle(Stage11WeaponVehicles.STAGE11_CITY_VEHICLE_GROUP)
		if visible != null:
			combat_key = visible.get("key")
	var target = 0.0 if combat_key == null else 1.0
	var k = 1.0 - exp(-vehicle_cfg().get("camera").get("easePerSec") * dt)
	combat_cam_blend += (target - combat_cam_blend) * k
	if absf(combat_cam_blend - target) < 0.0001:
		combat_cam_blend = target
	Kit.assign(city_cam, stage11_city_camera_at(combat_cam_blend))


static func reset_surface():
	cine = null
	elapsed = 0.0
	descent_committed = false
	blockade_warned = false
	combat_key = null
	combat_cam_blend = 0.0
	patrol_placed = 0.0
	Kit.assign(city_cam, stage11_city_camera_at(0.0))
	Stage11SurfaceWorld.reset_stage11_surface_visuals()
	Stage11CityBlockades.reset_stage11_city_blockades()


static func spot_demand():
	var c = Cfg.data.campaign.stage11
	var p = c.get("cityAxis").get("patrol").get("robots")
	return maxf(0.0, Kit.i32(c.get("lootboxCount"))) + maxf(0.0, Kit.i32(c.get("barrelCount"))) + ["C", "B", "A"].reduce(func(n, c2): return n + maxf(0.0, Kit.i32(p[c2])), 0.0)


static func hash11(i, salt = 0.0):
	var n = Kit.imul(Kit.bxor(i + 13.0, Kit.imul(salt + 5.0, 0x9e3779b1)), 0x85ebca6b)
	n = Kit.bxor(n, Kit.ushr(n, 16.0))
	n = Kit.imul(n, 0xc2b2ae35)
	n = Kit.bxor(n, Kit.ushr(n, 13.0))
	return Kit.u32(n) / 4294967296.0


static func sample_spots(spacing):
	var raw = []
	for e in Stage11CityRoads.S11_CITY_EDGES:
		var steps = maxf(1.0, floorf(float(e.get("len")) / spacing + 0.5))
		for i in Kit.count(steps):
			var t = (i + 0.5) / steps
			var side = 1.0 if fmod(e.get("index") + i, 2.0) else -1.0
			var lat = side * (e.w - 18.0)
			var p = Stage11CityRoads.stage11_city_project_to_road(e.get("ax") + (e.get("bx") - e.get("ax")) * t + -e.get("tz") * lat, e.get("az") + (e.get("bz") - e.get("az")) * t + e.get("tx") * lat, 8.0)
			if Stage11SurfaceWorld.stage11_surface_hits_blocker.call(p.x, p.z, 16.0):
				continue
			if Stage11CityBlockades.stage11_city_gate_blocks_movement(p.x, p.z, 18.0):
				continue
			raw.append({x = p.x, z = p.z, key = e.get("index") * 131.0 + i})
	Kit.sort(raw, func(q, r): return hash11(q.get("key"), 3.0) - hash11(r.get("key"), 3.0))
	var spots = []
	for p in raw:
		var ok = true
		for q in spots:
			if pow(p.x - q.x, 2.0) + pow(p.z - q.z, 2.0) < pow(SPOT_MIN_GAP, 2.0):
				ok = false
				break
		if ok:
			spots.append(p)
	return spots


static func road_spots():
	var want = ceilf(spot_demand() * SPOT_HEADROOM)
	var best = []
	var spacing = SPOT_SPACING
	while spacing >= SPOT_SPACING_MIN:
		spot_spacing = spacing
		best = sample_spots(spacing)
		if best.size() >= want:
			break
		spacing -= 10.0
	return best


static func take_spot(spots, want = null):
	if want:
		for p in spots:
			if not p.get("used") and want.call(p):
				p.used = true
				return p
	for p in spots:
		if not p.get("used"):
			p.used = true
			return p
	return null


static func place_items(spots):
	var c = Cfg.data.campaign.stage11
	for i in Kit.count(maxf(0.0, Kit.i32(c.get("lootboxCount")))):
		var p = take_spot(spots)
		if not p:
			break
		Crates.spawn_crate(p.x, p.z, 0.0)
	for i in Kit.count(maxf(0.0, Kit.i32(c.get("barrelCount")))):
		var p = take_spot(spots)
		if not p:
			break
		Barrels.spawn_barrel(p.x, p.z, 0.0)
	var supply = Stage11CityRoads.stage11_city_project_to_road(Stage11SurfaceWorld.S11_SURFACE_START.x - 60.0, Stage11SurfaceWorld.S11_SURFACE_START.z + 40.0, 6.0)
	Drops.spawn_ammo_drop(supply.x, supply.z, "rifle", 1000000000.0)
	Drops.spawn_ammo_drop(supply.x + 22.0, supply.z, "pistol", 1000000000.0)
	Drops.spawn_medkit_drop(supply.x - 22.0, supply.z, 1000000000.0)


static func place_patrols(spots):
	var p = Cfg.data.campaign.stage11.cityAxis.patrol
	var order = []
	for cls in ["C", "B", "A"]:
		for i in Kit.count(maxf(0.0, Kit.i32(p.get("robots")[cls]))):
			order.append(cls)
	var placed = []
	for cls in order:
		var p2 = take_spot(spots, func(q = null): return not placed.any(func(r): return pow(r.x - q.x, 2.0) + pow(r.z - q.z, 2.0) < pow(p.get("minSpacingUnits"), 2.0)))
		if not p2:
			break
		placed.append(p2)
		CampCommon.spawn_campaign_robot(p2.x, p2.z, 11.0, cls, false)
		St.robots[St.robots.size() - 1].encounter = "city-patrol"
	patrol_placed = placed.size()


static func cleanup_opening():
	cine = null
	AsciiCine.drop()
	Dom.hide_cutscene_skip()
	Rig.set_cine_focus(null)
	Dom.set_cine_bars(false)
	Dom.set_cine_fade(0.0, Cfg.data.campaign.stage11.fadeSec)
	St.set_cinematic_active(false)


static func finish_opening(skipped = false):
	if skipped:
		Stage11Runtime.clear_stage11_dialogue_queue()
	AsciiCine.close(AsciiCine.LEAVE_SEC)
	cleanup_opening()
	Stage11Runtime.set_stage11_phase("cityAdvance")
	Dom.show_stage_msg("FIGHT UP THE BOULEVARDS — REACH THE ENEMY HEADQUARTERS", 4600.0)


static func start_opening():
	Inp.release_inputs()
	Plr.clear_move_target()
	St.keys.d = false
	St.keys.s = St.keys.get("d")
	St.keys.a = St.keys.get("s")
	St.keys.w = St.keys.get("a")
	St.set_cinematic_active(true)
	Dom.set_cine_bars(true)
	Dom.set_cine_fade(0.0, 0.0)
	cine = {t = 0.0, dialogue = false}
	AsciiCine.start("campaign", ["ikn_axis", "ikn_root"], AsciiCine.shot_sec(OPENING_SHOTS, Cfg.data.dialogue.campaign.stage11.lines, "ikn_axis"))
	Dom.show_cutscene_skip(func(): return finish_opening(true))


static func update_opening(dt):
	cine.t += dt
	if not Kit.truthy(cine.get("dialogue")):
		cine.dialogue = true
		Stage11Runtime.queue_stage11_dialogue("surfaceReveal")
		Stage11Runtime.queue_stage11_dialogue("rootBelow")
	AsciiCine.cue(Stage11Runtime.current, OPENING_SHOTS, Cfg.data.dialogue.campaign.stage11.lines)
	if cine.get("t", NAN) >= Cfg.data.campaign.stage11.openingMinSec and Stage11Runtime.stage11_dialogue_idle():
		finish_opening(false)


static func descend():
	if descent_committed:
		return
	descent_committed = true
	Stage11Runtime.set_stage11_phase("descend")
	Dom.set_cine_fade(1.0, Cfg.data.campaign.stage11.fadeSec)
	Stage11Runtime.enter_stage11_sub(Stage11Root.root_scene, {fade = true})


static func update_progress():
	if Stage11Runtime.phase != "cityAdvance":
		return
	if not blockade_warned and Stage11CityBlockades.stage11_city_blockade_status() != null:
		blockade_warned = true
		Stage11Runtime.queue_stage11_dialogue("roadBlockade")
	if near(Stage11SurfaceWorld.S11_DESCENT, Cfg.data.campaign.stage11.interactionRange * 1.6):
		Stage11SurfaceWorld.set_stage11_descent_open(true)
		descend()


func id():
	return "campaign-11-surface"


func enter(_a0 = null):
	WorldReg.set_active_campaign_world_roots(Stage11SurfaceWorld.STAGE11_SURFACE_LIGHTS_KEY)
	Lighting.set_active_stage_lights(Stage11SurfaceWorld.STAGE11_SURFACE_LIGHTS_KEY)
	Lighting.apply_light_preset(Rig.scene, "outdoor")
	Cityscape.enter_city_env({background = 0x76806f, fogColor = 0x69746a, fogNear = 240.0, fogFar = 2600.0})
	reset_surface()
	Stage11WeaponVehicles.reset_stage11_weapon_vehicles(Stage11WeaponVehicles.STAGE11_CITY_VEHICLE_GROUP)
	spot_pool = road_spots()
	place_items(spot_pool)
	place_patrols(spot_pool)
	Stage11Runtime.set_stage11_phase("opening")
	Rig.camera.position = Vector3(Stage11SurfaceWorld.S11_SURFACE_START.x, Cfg.data.player.eyeHeight, Stage11SurfaceWorld.S11_SURFACE_START.z)
	var dx = Stage11SurfaceWorld.S11_CITY_HEADQUARTERS.x - Stage11SurfaceWorld.S11_SURFACE_START.x
	var dz = Stage11SurfaceWorld.S11_CITY_HEADQUARTERS.z - Stage11SurfaceWorld.S11_SURFACE_START.z
	var yaw = atan2(dx, dz) * 0.5
	Rig.camera.quaternion = Quaternion(0.0, sin(yaw), 0.0, cos(yaw))
	St.player.vy = 0.0
	St.player.onGround = true
	start_opening()


func exit():
	cleanup_opening()
	Stage11WeaponVehicles.cleanup_stage11_weapon_vehicles(Stage11WeaponVehicles.STAGE11_CITY_VEHICLE_GROUP)
	Stage11CityBlockades.cleanup_stage11_city_blockades()


func update_mode(dt = null, _a1 = null):
	elapsed += dt
	Stage11SurfaceWorld.update_stage11_surface_visuals(dt)
	Stage11WeaponVehicles.update_stage11_weapon_vehicles(Stage11WeaponVehicles.STAGE11_CITY_VEHICLE_GROUP, dt, {
		los = func(x0 = null, z0 = null, x1 = null, z1 = null): return not Stage11SurfaceWorld.stage11_surface_seg_blocked(x0, z0, x1, z1),
		inView = point_in_city_view,
	})
	Stage11CityBlockades.update_stage11_city_blockades(dt, {
		inView = point_in_city_view,
		live = cine == null and not Stage11Runtime.complete and Stage11Runtime.phase == "cityAdvance",
	})
	update_combat_camera(dt)
	if cine != null:
		update_opening(dt)
	elif not Stage11Runtime.complete:
		update_progress()


func player_collide(pos = null, old_x = null, old_z = null, feet_y = null):
	Coll.slide_walk(Stage11SurfaceWorld.stage11_surface_walk, pos, old_x, old_z, St.player.get("radius"))
	Stage11SurfaceWorld.stage11_surface_resolve(pos, St.player.get("radius"), feet_y)
	Crates.resolve_crate_block(pos, St.player.get("radius"))
	Barrels.resolve_barrel_block(pos, St.player.get("radius"))
	Coll.slide_walk(Stage11SurfaceWorld.stage11_surface_walk, pos, old_x, old_z, St.player.get("radius"))


func ground_height(_a0 = null, _a1 = null, _a2 = null):
	return Stage11SurfaceWorld.stage11_surface_ground_height()


func cam_offset():
	return city_cam


func bullet_blocked(b = null):
	return Stage11WeaponVehicles.stage11_weapon_vehicle_bullet_hit(Stage11WeaponVehicles.STAGE11_CITY_VEHICLE_GROUP, b) or Stage11CityBlockades.stage11_city_blockade_bullet_hit(b) or Stage11SurfaceWorld.stage11_surface_seg_blocked(b.get("px"), b.get("pz"), b.get("mesh").position.x, b.get("mesh").position.z)


func blast_blocked(_a0 = null, _a1 = null, _a2 = null, _a3 = null, _a4 = null):
	return Stage11SurfaceWorld.stage11_surface_seg_blocked(_a0, _a1, _a2, _a3)


func grenade_collide(g = null, old_x = null, old_z = null):
	if not Stage11SurfaceWorld.stage11_surface_walk.call(g.get("mesh").position.x, g.get("mesh").position.z, 2.0):
		g.mesh.position.x = old_x
		g.mesh.position.z = old_z
		g.vx *= -0.4
		g.vz *= -0.4
	var _p1 := V3.of(g.mesh.position)
	Stage11SurfaceWorld.stage11_surface_resolve(_p1, 2.0, 0.0)
	g.mesh.position = _p1.v()


var _ai_cfg: Dictionary = {}
var _clamp_cfg: Dictionary = {}


static func _s11s_los(x0 = null, z0 = null, x1 = null, z1 = null):
	return not Stage11SurfaceWorld.stage11_surface_seg_blocked(x0, z0, x1, z1)


static func _s11s_activate(z = null, _a1 = null):
	return point_in_city_view(z.mesh.position.x, z.mesh.position.z, 8.0)


func robot_ai(bot = null, dt = null, step_ = null):
	if bot.get("machineBirth"):
		bot.state = "idle"
		bot.moving = false
		bot.aiming = false
		return {}
	var mounted = Stage11WeaponVehicles.stage11_weapon_vehicle_robot_ai(bot)
	if mounted != null:
		return mounted
	if cine != null:
		return {skip = true}
	var nav = Stage11SurfaceWorld.stage11_surface_nav()
	if _ai_cfg.is_empty() or _ai_cfg.get("nav") != nav:
		_ai_cfg = {
			walkable = Stage11SurfaceWorld.stage11_surface_walk,
			resolve = Stage11SurfaceWorld.stage11_surface_resolve,
			nav = nav, los = _s11s_los, activate = _s11s_activate,
		}
	return CampCommon.campaign_robot_ai(bot, dt, step_, _ai_cfg)


func clamp_robot(bot = null, old_x = null, old_z = null):
	if _clamp_cfg.is_empty():
		_clamp_cfg = {walkable = Stage11SurfaceWorld.stage11_surface_walk, resolve = Stage11SurfaceWorld.stage11_surface_resolve}
	CampCommon.campaign_clamp_robot(bot, old_x, old_z, _clamp_cfg)


func clamp_drop_pos(x = null, z = null):
	if Stage11SurfaceWorld.stage11_surface_walk.call(x, z, 2.0):
		return [x, z]
	var p = Stage11CityRoads.stage11_city_project_to_road(x, z, 2.0)
	return [p.x, p.z]


func hud_status():
	if Stage11Runtime.phase == "opening":
		return "Enter the city road network"
	if Stage11Runtime.phase == "descend":
		return "Descend into the breached headquarters"
	var gate = Stage11CityBlockades.stage11_city_blockade_status()
	if gate != null:
		return "Break the road blockade and disable weapon vehicles" if Kit.truthy(gate.get("vehicles")) else "Break the road blockade"
	return "Find the enemy headquarters"


func radar_landmarks(plot = null):
	var _v1 = Stage11CityBlockades.stage11_city_blockade_target()
	var p = Kit.or_((_v1 if Kit.truthy(_v1) else Stage11WeaponVehicles.stage11_nearest_weapon_vehicle(Stage11WeaponVehicles.STAGE11_CITY_VEHICLE_GROUP)), Stage11SurfaceWorld.S11_DESCENT)
	plot.call(p.x - Rig.camera.position.x, p.z - Rig.camera.position.z, "#ffb03b", 5.0, true)
