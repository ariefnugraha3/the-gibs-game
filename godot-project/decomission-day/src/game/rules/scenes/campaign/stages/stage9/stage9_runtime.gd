extends RefCounted

# port dari src/scenes/campaign/stages/stage9/runtime.js

const AsciiCine = preload("res://src/game/engine/ascii_cine.gd")
const Avatar = preload("res://src/game/rules/entities/avatar.gd")
const CampCommon = preload("res://src/game/rules/scenes/campaign/utility/camp_common.gd")
const Cfg = preload("res://src/game/engine/cfg.gd")
const Dlg = preload("res://src/game/engine/dlg.gd")
const Dom = preload("res://src/game/engine/dom.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Rig = preload("res://src/game/engine/rig.gd")
const Robots = preload("res://src/game/rules/entities/robots.gd")
const St = preload("res://src/game/rules/core/st.gd")
const Stage9World = preload("res://src/game/rules/scenes/campaign/stages/stage9/stage9_world.gd")

const SPAWN_VIEW_MARGIN := 0.14
const SPAWN_RING_STEP := 34.0
const SPAWN_RINGS := 20.0
const SPAWN_ARC := 16.0
const SPAWN_PROBE_Y := 9.0

static var STAGE9_DIALOGUE = null
static var sub = null
static var chapter = null
static var phase = null
static var complete = null
static var stage_elapsed = null
static var fuel_t = null
static var fuel_pump_on = null
static var takeoff_t = null
static var transition_sent = null
static var cine = null
static var spawned_encounters = null
static var alerted = null
static var spawn_placements = null
static var completion_hook = null
static var sub_fade_pending = null
static var dialogue_current = null
static var dialogue_queue = null
static var dialogue_seen = null
static var dialogue_t = null
static var dialogue_chars = null


static func _boot():
	STAGE9_DIALOGUE = Dlg.dialogue_map("campaign.stage9.lines")
	sub = null
	chapter = 1.0
	phase = "opening"
	complete = false
	stage_elapsed = 0.0
	fuel_t = 0.0
	fuel_pump_on = false
	takeoff_t = 0.0
	transition_sent = false
	cine = null
	spawned_encounters = {}
	alerted = null
	spawn_placements = {}
	completion_hook = null
	sub_fade_pending = false
	dialogue_current = null
	dialogue_queue = []
	dialogue_seen = {}
	dialogue_t = 0.0
	dialogue_chars = 0.0


static func set_stage9_completion_hook(fn):
	completion_hook = fn if fn is Callable else null


static func set_stage9_phase(next):
	phase = next


static func set_stage9_cine(next):
	cine = next


static func set_stage9_fuel_pump_on(on):
	fuel_pump_on = not (not on)


static func set_stage9_takeoff_time(value):
	takeoff_t = maxf(0.0, value)


static func add_stage9_time(dt):
	stage_elapsed += dt


static func add_stage9_fuel(dt):
	fuel_t = minf(Cfg.data.campaign.stage9.fuel.durationSec, fuel_t + maxf(0.0, dt))
	return fuel_t


static func set_stage9_fuel(value):
	fuel_t = maxf(0.0, minf(Cfg.data.campaign.stage9.fuel.durationSec, value))
	return fuel_t


static func enter_stage9_sub(next, opts = {}):
	if sub:
		sub.exit()
	sub = next
	chapter = Kit.or_(Kit.g(next, "chapter"), chapter)
	if opts.get("fade") == false:
		sub_fade_pending = false
	else:
		Dom.set_cine_fade(1.0, 0.0)
		sub_fade_pending = true
	Kit.opt_call(Kit.g(next, "enter"), [opts])


static func update_stage9_sub_fade():
	if not sub_fade_pending:
		return
	sub_fade_pending = false
	Dom.set_cine_fade(0.0, Cfg.data.campaign.stage9.fadeSec)


static func cleanup_stage9_cine(reveal_sec = 0.0):
	if reveal_sec == null:
		reveal_sec = 0.0
	cine = null
	AsciiCine.drop()
	Dom.hide_cutscene_skip()
	Rig.set_cine_focus(null)
	Dom.set_cine_bars(false)
	Dom.set_cine_fade(0.0, reveal_sec)
	St.set_cinematic_active(false)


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
	Avatar.set_avatar_radio_pose(not (not dialogue_current))
	render_dialogue()


static func queue_stage9_dialogue(key, repeat = false):
	var line = STAGE9_DIALOGUE[key]
	if not line or not repeat and dialogue_seen.has(Kit.nk(key)):
		return false
	if not repeat:
		dialogue_seen[key] = true
	dialogue_queue.append(Kit.merge([{key = key}, line]))
	if not dialogue_current:
		next_dialogue()
	return true


static func update_stage9_dialogue(dt):
	if not dialogue_current:
		return
	var d = Cfg.data.campaign.dialogue
	dialogue_t += dt
	while dialogue_current:
		var seconds = dialogue_current.get("text").length() / maxf(1.0, d.get("cps")) + maxf(0.0, d.get("holdSec"))
		if dialogue_t < seconds:
			dialogue_chars = floorf(dialogue_t * maxf(1.0, d.get("cps")))
			render_dialogue()
			return
		dialogue_chars = dialogue_current.get("text").length()
		render_dialogue()
		dialogue_t -= seconds
		next_dialogue()


static func reset_stage9_dialogue():
	dialogue_current = null
	dialogue_queue = []
	dialogue_seen = {}
	dialogue_t = 0.0
	dialogue_chars = 0.0
	Avatar.set_avatar_radio_pose(false)
	Dom.hide_stage_radio_dialogue()


static func stage9_dialogue_idle():
	return not dialogue_current and not dialogue_queue.size()


static func stage9_robot_in_view(robot_or_x = null, z_arg = 0.0, y_arg = 0.0, margin = 0.0):
	return Rig.robot_in_view(robot_or_x, z_arg, y_arg, Rig.CAM_OFF, 1.0 + maxf(0.0, margin if margin != null else 0.0))


static func clear_stage9_robots():
	for i in range(St.robots.size() - 1, -1, -1):
		if St.robots[i].get("stage") != 9.0:
			continue
		Robots.dispose_robot(St.robots[i])
		Rig.scene.remove(St.robots[i].get("mesh"))
		St.robots.remove_at(i)


static func stage9_spawn_clear_radius():
	return maxf(0.0, Kit.or_(Cfg.data.campaign.stage9.get("spawnClearMeters"), 0.0)) * Cfg.CAMP_M


static func spawn_spot_free(x, z):
	return (not Stage9World.stage9_blocked_at(x, z, 4.0) if Stage9World.stage9_walkable(x, z, 4.0) else false)


static func spawn_spot_ok(x, z, clear_r, check_view):
	if not spawn_spot_free(x, z):
		return false
	if Kit.hypot(x - Rig.camera.position.x, z - Rig.camera.position.z) < clear_r:
		return false
	return not check_view or not stage9_robot_in_view(x, z, SPAWN_PROBE_Y, SPAWN_VIEW_MARGIN)


static func clear_spawn_point(p, seed, accept = null):
	var clear_r = stage9_spawn_clear_radius()
	var accepted = func(x, z):
		var _v1 = not accept
		return (_v1 if Kit.truthy(_v1) else accept.call(x, z))
	var radius = floorf(seed / 7.0) * 9.0
	var angle = seed * 2.399963
	var base = {x = p.x + cos(angle) * radius, z = p.z + sin(angle) * radius}
	if accepted.call(base.x, base.z) and spawn_spot_ok(base.x, base.z, clear_r, true):
		return base
	var away = atan2(base.z - Rig.camera.position.z, base.x - Rig.camera.position.x)
	var spin = fmod(seed, SPAWN_ARC) * (PI * 2.0 / (SPAWN_ARC * SPAWN_ARC))
	var push = fmod(seed, 5.0) * 11.0
	for check_view in [true, false]:
		for ring in range(1, Kit.count(SPAWN_RINGS, true)):
			for i in Kit.count(SPAWN_ARC):
				var half = Kit.shr(i + 1.0, 1.0)
				var dir = -1.0 if fmod(i, 2.0) else 1.0
				var a = away + spin + dir * half * (PI * 2.0 / SPAWN_ARC)
				var r = ring * SPAWN_RING_STEP + push
				var x = base.x + cos(a) * r
				var z = base.z + sin(a) * r
				if accepted.call(x, z) and spawn_spot_ok(x, z, clear_r, check_view):
					return {x = x, z = z}
	if accepted.call(base.x, base.z) and spawn_spot_free(base.x, base.z):
		return base
	return {x = p.x, z = p.z}


static func spawn_stage9_encounter(name_, counts, active = false, options = null):
	if not counts or Kit.at(spawned_encounters, name_):
		return 0.0
	spawned_encounters[name_] = true
	var points = options.get("points") if Kit.len_of(Kit.g(options, "points")) else Stage9World.stage9_encounter_points(name_)
	spawn_placements[name_] = []
	var record = spawn_placements[name_]
	var cursor = 0.0
	for cls in ["C", "B", "A"]:
		var amount = maxf(0.0, Kit.i32(counts[cls]))
		var i = 0.0
		while i < amount:
			var point = points[fmod(cursor, points.size())] if Kit.g(options, "preplaced") else clear_spawn_point(points[fmod(cursor, points.size())], cursor, Kit.g(options, "accept"))
			CampCommon.spawn_campaign_robot(point.x, point.z, 9.0, cls, active)
			St.robots[St.robots.size() - 1].encounter = name_
			record.append({
				x = point.x, z = point.z, inView = stage9_robot_in_view(point.x, point.z, SPAWN_PROBE_Y),
				playerDist = Kit.hypot(point.x - Rig.camera.position.x, point.z - Rig.camera.position.z),
				preplaced = not (not Kit.g(options, "preplaced")),
				onFrontRoad = (not Stage9World.stage9_blocked_at(point.x, point.z, 5.5) if Stage9World.stage9_front_road_surface(point.x, point.z, 5.5) else false),
			})
			i += 1.0
			cursor += 1.0
	return cursor


static func spawn_stage9_front_population():
	var e = Cfg.data.campaign.stage9.encounters
	var specs = [["frontToll", e.get("frontToll")], ["frontForecourt", e.get("frontForecourt")]]
	var total_of = func(counts):
		return ["C", "B", "A"].reduce(func(n, cls): return n + maxf(0.0, Kit.i32(Kit.at(counts, cls))), 0.0)
	var _fn1 = func(n, _p1):
		var counts = _p1[1]
		return n + total_of.call(counts)
	var total = specs.reduce(_fn1, 0.0)
	var points = Stage9World.stage9_front_road_scatter_points(total)
	if points.size() != total:
		return 0.0
	var offset = 0.0
	var spawned = 0.0
	for _e1 in specs:
		var name_ = _e1[0]
		var counts = _e1[1]
		var amount = total_of.call(counts)
		spawned += spawn_stage9_encounter(name_, counts, false, {preplaced = true, points = Kit.slice(points, offset, offset + amount)})
		offset += amount
	return spawned


static func alert_stage9_encounter(name_):
	var woken = 0.0
	for z in St.robots:
		if z.get("stage") != 9.0 or z.get("encounter") != name_:
			continue
		if z.get("state") != "chasing":
			z.state = "chasing"
			z.groundY = 0.0
		z.navIdle = false
		woken += 1.0
	alerted = {name = name_, count = woken}
	return woken


static func stage9_encounter_count(name_):
	var count = 0.0
	for robot in St.robots:
		if robot.get("stage") == 9.0 and robot.get("encounter") == name_:
			count += 1.0
	return count


static func finish_stage9():
	if complete:
		return false
	complete = true
	phase = "complete"
	reset_stage9_dialogue()
	cleanup_stage9_cine(0.0)
	if not transition_sent and completion_hook:
		transition_sent = true
		completion_hook.call()
	return true


static func reset_stage9_runtime():
	sub = null
	chapter = 1.0
	phase = "opening"
	complete = false
	stage_elapsed = 0.0
	fuel_t = 0.0
	fuel_pump_on = false
	takeoff_t = 0.0
	transition_sent = false
	cine = null
	sub_fade_pending = false
	alerted = null
	for name_ in spawned_encounters.keys():
		spawned_encounters.erase(name_)
	for name_ in spawn_placements.keys():
		spawn_placements.erase(name_)
	reset_stage9_dialogue()
