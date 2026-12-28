extends RefCounted

# port dari src/scenes/campaign/stages/stage5/highway.js

const Cfg = preload("res://src/game/engine/cfg.gd")
const Dom = preload("res://src/game/engine/dom.gd")
const Drops = preload("res://src/game/rules/entities/drops.gd")
const EnemyPickup = preload("res://src/game/rules/entities/enemy_pickup.gd")
const Fx = preload("res://src/game/engine/fx.gd")
const Gore = preload("res://src/game/rules/entities/gore.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Palette = preload("res://src/game/engine/palette_.gd")
const Rig = preload("res://src/game/engine/rig.gd")
const Sfx = preload("res://src/game/engine/sfx.gd")
const St = preload("res://src/game/rules/core/st.gd")
const Stage5Runtime = preload("res://src/game/rules/scenes/campaign/stages/stage5/stage5_runtime.gd")
const Stage5World = preload("res://src/game/rules/scenes/campaign/stages/stage5/stage5_world.gd")
const Train = preload("res://src/game/rules/entities/train.gd")
const Weapons = preload("res://src/game/rules/entities/weapons.gd")

static var _mount = null
static var active = null
static var raiders_armed = null
static var travel = null
static var start_travel = null
static var spawn_t = null
static var spawned = null
static var destroyed = null
static var announced = null


static func _boot():
	_mount = Vector3()
	active = false
	raiders_armed = false
	travel = 0.0
	start_travel = 0.0
	spawn_t = 0.0
	spawned = 0.0
	destroyed = 0.0
	announced = false


static func hw_cfg():
	return Kit.or_(Cfg.data.campaign.stage5.get("highway"), {})


static func smooth_k(k):
	return k * k * (3.0 - 2.0 * k)


static func reset_highway():
	active = false
	raiders_armed = false
	travel = 0.0
	start_travel = 0.0
	spawn_t = 0.0
	spawned = 0.0
	destroyed = 0.0
	announced = false
	Train.set_journey_foreground(Stage5World.journey, true)
	Train.reset_journey_highway(Stage5World.highway)
	for p in Stage5World.highway_pickups:
		EnemyPickup.reset_enemy_pickup_visual(p)


static func merge_distance():
	return maxf(1.0, Kit.nn(hw_cfg().get("approachSec"), 18.0) * maxf(1.0, Cfg.data.campaign.stage5.trainSpeed))


static func road_offset_at(world_x = null):
	var c = hw_cfg()
	var far = Kit.nn(c.get("farZ"), 300.0)
	var near = Kit.nn(c.get("nearZ"), 72.0)
	if not active:
		return far
	var s = travel - start_travel + (world_x - Stage5World.TRAIN_BASE_X)
	var k = smooth_k(maxf(0.0, minf(1.0, s / merge_distance())))
	return far + (near - far) * k


static func road_merged():
	return (absf(road_offset_at(Stage5World.TRAIN_BASE_X) - Kit.nn(hw_cfg().get("nearZ"), 72.0)) < 0.5 if active else false)


static func stop_highway():
	active = false
	raiders_armed = false
	Train.set_journey_foreground(Stage5World.journey, true)
	Train.reset_journey_highway(Stage5World.highway)
	for p in Stage5World.highway_pickups:
		EnemyPickup.reset_enemy_pickup_visual(p)


static func start_highway():
	if active:
		return false
	active = true
	start_travel = travel
	spawn_t = 0.0
	Train.set_journey_foreground(Stage5World.journey, false)
	return true


static func arm_highway_raiders():
	if raiders_armed:
		return false
	raiders_armed = true
	spawn_t = 0.0
	return true


static func free_pickup():
	return Kit.find(Stage5World.highway_pickups, func(p): return not p.get("active"))


static func active_highway_pickups():
	return Stage5World.highway_pickups.filter(func(p): return (not Kit.truthy(p.get("wreck")) if p.get("active") else null)).size()


static func pickup_z(p):
	var near = Kit.nn(hw_cfg().get("nearZ"), 72.0)
	var _v1 = not active
	var staged = (_v1 if Kit.truthy(_v1) else (not road_merged() if p.get("preRoadRaider") else false))
	var offset = near if staged else road_offset_at(p.get("group").position.x)
	return Stage5World.TRAIN_CENTER_Z + offset + Train.highway_lane_offset(p.get("lane"))


static func spawn_highway_pickup():
	var p = free_pickup()
	if not p:
		return false
	var c = hw_cfg()
	EnemyPickup.reset_enemy_pickup_visual(p)
	p.active = true
	p.group.visible = true
	p.eventIndex = spawned
	p.lane = fmod(spawned, Train.HIGHWAY_LANES)
	p.preRoadRaider = not active or not road_merged()
	var view = Rig.ground_view_extents(Rig.camera.position.y, 0.0)
	p.entryX = Stage5World.TRAIN_BASE_X + view.get("minX") - Kit.nn(c.get("entryMargin"), 200.0)
	var same_side = active_highway_pickups() - 1.0
	p.targetX = Stage5World.TRAIN_BASE_X + Kit.nn(c.get("combatOffset"), 34.0) + maxf(0.0, same_side) * Kit.nn(c.get("combatSpacing"), 62.0)
	p.group.position = Vector3(p.get("entryX"), 0.0, Stage5World.TRAIN_CENTER_Z)
	p.group.position.z = pickup_z(p)
	p.group.rotation.y = 0.0
	p.passengers = []
	var boss = Stage5Runtime.etrain.get("mode") == "boss"
	var classes = Kit.or_(c.get("bossLoad"), ["B", "B"]) if boss else Kit.or_(c.get("loads"), [["B", "B", "A"]])[fmod(spawned, Kit.or_(c.get("loads"), [1.0]).size())]
	for i in classes.size():
		var r = Stage5Runtime.spawn_one(Kit.or_(Kit.at(classes, i), "B"), p.get("group").position.x, p.get("group").position.z, "hwpickup-%s" % [Kit.s(spawned)])
		r.mounted = true
		r.mountSlot = i
		r.pickup = p
		r.state = "mounted"
		r.moving = false
		r.aiming = true
		r["range"] = Kit.nn(c.get("fireRangeMeters"), 15.0) * Cfg.CAMP_M
		p.get("passengers").append(r)
	spawned += 1.0
	if not announced:
		announced = true
		Dom.show_stage_msg("ROAD CONVOY ALONGSIDE — DESTROY EVERY RIDER", 5000.0)
	return true


static func destroy_highway_pickup(p):
	if Kit.truthy(p.get("wreck")):
		return
	p.wreck = true
	p.wreckT = 0.0
	destroyed += 1.0
	_mount = Vector3(p.get("group").position.x, 7.0, p.get("group").position.z)
	Fx.explode_at(_mount, 0.1, 0.0, Sfx.sfx_tank_explode)
	Gore.spawn_gibs(_mount.x, 7.0, _mount.z, 8.0, -1.0, 0.0, 1.5, Palette.PAL.gunmetal, 0.4)
	Rig.add_cam_shake(2.6)
	Sfx.play_sfx(Sfx.sfx_tank_explode, 0.55)
	var w = Weapons.current_weapon if St.player.get("owned") != null and Kit.at(St.player.get("owned"), Weapons.current_weapon) else "rifle"
	Drops.spawn_ammo_drop(Stage5World.TRAIN_BASE_X - 12.0, Stage5World.TRAIN_CENTER_Z - 4.0, w, 1000000000.0)
	if fmod(destroyed, maxf(1.0, Kit.i32(hw_cfg().get("medkitEveryPickups")))) == 0.0:
		Drops.spawn_medkit_drop(Stage5World.TRAIN_BASE_X + 24.0, Stage5World.TRAIN_CENTER_Z + 4.0, 1000000000.0)


static func update_pickups(dt):
	var c = hw_cfg()
	for p in Stage5World.highway_pickups:
		if not p.get("active"):
			continue
		var living = p.get("passengers").filter(func(z): return Kit.includes(St.robots, z))
		if not Kit.truthy(p.get("wreck")) and living.size() == 0.0:
			destroy_highway_pickup(p)
		if Kit.truthy(p.get("wreck")):
			p.group.position.x -= Stage5Runtime.train_speed * dt * 0.55
			p.group.position.z = pickup_z(p)
			EnemyPickup.update_enemy_pickup_visual(p, dt, {active = true, wreck = true, speed = Stage5Runtime.train_speed})
			if p.get("wreckT", NAN) >= Kit.nn(c.get("wreckSec"), 2.6) or p.get("group").position.x < Stage5World.TRAIN_X0 - 600.0:
				EnemyPickup.reset_enemy_pickup_visual(p)
			continue
		p.group.position.x += (p.get("targetX") - p.get("group").position.x) * minf(1.0, dt * Kit.nn(c.get("approachRate"), 0.55))
		p.group.position.z = pickup_z(p)
		EnemyPickup.update_enemy_pickup_visual(p, dt, {active = true, wreck = false, speed = Stage5Runtime.train_speed})


static func update_highway(dt, consist_done):
	travel += maxf(0.0, Stage5Runtime.train_speed) * dt
	Train.update_journey_highway(Stage5World.highway, dt, Stage5Runtime.train_speed, active, road_offset_at)
	if not active and not raiders_armed:
		return
	update_pickups(dt)
	if consist_done:
		return
	var c = hw_cfg()
	if not raiders_armed:
		return
	spawn_t += dt
	var gap = Kit.nn(c.get("firstPickupSec"), 6.0) if spawned == 0.0 else Kit.nn(c.get("pickupGapSec"), 16.0)
	if spawn_t < gap:
		return
	var cap = maxf(1.0, Kit.i32(c.get("bossMaxActive"))) if Stage5Runtime.etrain.get("mode") == "boss" else maxf(1.0, Kit.i32(c.get("maxActivePickups")))
	if active_highway_pickups() >= cap or not free_pickup():
		return
	if spawn_highway_pickup():
		spawn_t = 0.0


static func highway_clear():
	return not active and not raiders_armed or active_highway_pickups() == 0.0


static func highway_robot_ai(z):
	if not Kit.truthy(z.get("pickup")) or not z.get("pickup").get("active") or Kit.truthy(z.get("pickup").get("wreck")):
		z.mesh.visible = false
		return {skip = true}
	_mount = EnemyPickup.enemy_pickup_passenger_world(z.get("pickup"), z.get("mountSlot"), _mount)
	z.mesh.visible = true
	z.mesh.position = _mount
	z.groundY = _mount.y
	z.baseY = _mount.y
	z.state = "mounted"
	z.moving = false
	z.aiming = true
	z.losOK = true
	var dx = Rig.camera.position.x - z.get("mesh").position.x
	var dz = Rig.camera.position.z - z.get("mesh").position.z
	z.mesh.rotation.y = atan2(dx, dz)
	return {chaseDist = Kit.hypot(dx, dz)}


static func snap_highway_robot(z):
	if not Kit.truthy(z.get("pickup")):
		return
	_mount = EnemyPickup.enemy_pickup_passenger_world(z.get("pickup"), z.get("mountSlot"), _mount)
	z.mesh.position = _mount
	z.groundY = _mount.y
	z.baseY = _mount.y
