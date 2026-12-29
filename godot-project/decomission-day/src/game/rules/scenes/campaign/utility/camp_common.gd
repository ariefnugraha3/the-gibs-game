extends RefCounted

# port dari src/scenes/campaign/utility/common.js

const Cfg = preload("res://src/game/engine/cfg.gd")
const Drops = preload("res://src/game/rules/entities/drops.gd")
const Geo = preload("res://src/game/engine/geo.gd")
const Grp = preload("res://src/game/engine/grp.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Msh = preload("res://src/game/engine/msh.gd")
const Mtl = preload("res://src/game/engine/mtl.gd")
const Nav = preload("res://src/game/engine/nav.gd")
const Rig = preload("res://src/game/engine/rig.gd")
const Robots = preload("res://src/game/rules/entities/robots.gd")
const St = preload("res://src/game/rules/core/st.gd")
const V3 = preload("res://src/game/engine/v3.gd")

const STAND_MARKER_SIZE := 12.0


static func prop_clearance():
	var r = Cfg.data.player.propRadius
	return minf(r, St.player.get("radius")) if Kit.is_num(r) and r > 0.0 else St.player.get("radius")


static func build_stand_marker(parent, x, z, color, size_x = STAND_MARKER_SIZE, size_z = size_x):
	if size_x == null:
		size_x = STAND_MARKER_SIZE
	if size_z == null:
		size_z = size_x
	var g = Grp.new()
	var sx = maxf(1.0, size_x)
	var sz = maxf(1.0, size_z)
	var fill_mat = Mtl.basic({color = color, transparent = true, opacity = 0.28, toneMapped = false, depthWrite = false})
	var fill = Msh.new(Geo.plane(sx, sz), fill_mat)
	fill.rotation.x = -PI / 2.0
	fill.position.y = 0.14
	g.add(fill)
	var bar_mat = Mtl.basic({color = color, toneMapped = false})
	for _e1 in [[sx, 1.0, 0.0, -sz / 2.0], [sx, 1.0, 0.0, sz / 2.0], [1.0, sz, -sx / 2.0, 0.0], [1.0, sz, sx / 2.0, 0.0]]:
		var sx2 = _e1[0]
		var sz2 = _e1[1]
		var px = _e1[2]
		var pz = _e1[3]
		var bar = Msh.new(Geo.box(sx2, 0.5, sz2), bar_mat)
		bar.position = Vector3(px, 0.22, pz)
		g.add(bar)
	g.material = fill_mat
	g.user_data["fill"] = fill
	g.user_data.bars = 4.0
	g.user_data.standMarker = true
	g.user_data.sizeX = sx
	g.user_data.sizeZ = sz
	g.position = Vector3(x, 0.0, z)
	g.visible = false
	if parent:
		parent.add(g)
	return g


static func pulse_stand_marker(m, t, phase = 0.0):
	if Kit.g(m, "visible"):
		m.material.opacity = 0.28 + 0.22 * (0.5 + 0.5 * sin(t + phase))


static func spawn_campaign_robot(x, z, stage, cls = "C", active = false):
	if cls == null:
		cls = "C"
	if active == null:
		active = false
	var built2 = Robots.build_robot_mesh(cls)
	var z_mesh = built2.get("group")
	z_mesh.position = Vector3(x, 0.0, z)
	z_mesh.rotation.y = Kit.rnd() * 6.283
	Rig.scene.add(z_mesh)
	var b = Cfg.data.campaign.bosses.giant if cls == "boss" else null
	var c = null if b else Cfg.data.robot.classes[cls]
	var hp = b.get("hp") if b else c.get("hp")
	var speed = b.get("speed") if b else c.get("speed") * Cfg.data.campaign.robotSpeedScale
	var scl = b.scale if b else c.scale
	if scl != 1.0:
		z_mesh.scale = Vector3.ONE * scl
	St.robots.append({
		"mesh": z_mesh, "hp": hp, "maxHp": hp, "speed": speed, "rig": built2.get("rig"), "isModel": true,
		"baseY": 0.0, "phase": Kit.rnd() * 6.28, "state": "chasing" if b or active else "idle",
		"stage": stage, "jumpT": 0.0, "jumpDur": 0.55, "sx": x, "sz": z, "lx": x, "lz": z, "jumpY0": 0.0,
		"jumpY1": 0.0, "arcH": 0.0, "groundY": 0.0, "vaultCd": 0.0, "attackCd": 0.0, "clawT": 0.0,
		"windT": 0.0, "clawSide": 1.0, "moving": false, "kind": "boss" if b else cls, "scl": scl,
		"armor": 0.0 if b else c.get("armor"), "attack": b.get("clawDamage") if b else c.get("attack"),
		"clawDmg": b.get("clawDamage") if b else c.get("attack"), "ranged": false if b else c.get("ranged"),
		"fireDelaySec": 0.0 if b else Kit.or_(c.get("fireDelaySec"), 0.0),
		"bulletSpeed": 0.0 if b else Kit.or_(c.get("bulletSpeed"), 0.0),
		"range": 0.0 if b else Kit.or_(c.get("rangeMeters"), 0.0) * Cfg.CAMP_M,
		"fireCd": 0.0 if b else Kit.rnd() * Kit.or_(c.get("fireDelaySec"), 0.0),
		"reachMul": Robots.reach_for_scale(scl, b.get("reachMul") if b else 1.0),
	})


static func stage_robot_mul(stage):
	var s = Cfg.data.campaign["stage" + Kit.s(stage)]
	var m = (s.get("robotCountMul") if s else null)
	return m if m != null and m > 0.0 else 1.0


static func scale_robot_count(n, stage):
	var base = maxf(0.0, Kit.i32(n))
	if not base:
		return 0.0
	return maxf(1.0, floorf(base * stage_robot_mul(stage) + 0.5))


static func scale_spawn_counts(counts, stage):
	var mul = stage_robot_mul(stage)
	var out = []
	var running = 0.0
	var placed = 0.0
	for n in counts:
		running += maxf(0.0, Kit.i32(n))
		var want = maxf(0.0, floorf(running * mul + 0.5) - placed)
		out.append(want)
		placed += want
	return out


static func campaign_award_kill(z = null):
	var l = Kit.or_(Cfg.data.drops.get("loot"), {})
	var value = l[z.get("kind")] if Kit.at(l, z.get("kind")) != null else Kit.or_(l.get("C"), 15.0)
	Drops.spawn_loot(z.get("mesh").position.x, z.get("mesh").position.z, value, 8.0 if z.get("kind") == "boss" else 1.0)


static func spawn_swarm(spots, stage, cell_fn, walk_fn, resolve_fn, scratch, cls = "C"):
	if cls == null:
		cls = "C"
	for _e1 in spots:
		var c = _e1[0]
		var r = _e1[1]
		var n = _e1[2]
		var p = cell_fn.call(c, r)
		for k in Kit.count(n):
			scratch = Vector3(p.x + (Kit.rnd() - 0.5) * 14.0, 0.0, p.z + (Kit.rnd() - 0.5) * 14.0)
			if resolve_fn:
				resolve_fn.call(scratch, 4.0, 0.0)
			if walk_fn and not walk_fn.call(scratch.x, scratch.z, 4.0):
				scratch = Vector3(p.x, 0.0, p.z)
			spawn_campaign_robot(scratch.x, scratch.z, stage, cls.call() if cls is Callable else cls, true)
	return scratch


static func offscreen_spawn_points(count, o):
	var out = []
	if count <= 0.0:
		return out
	var f = Rig.cam_focus_pos()
	var e = Rig.ground_view_extents(f.y, 0.0)
	var m = o.get("margin") if o.get("margin") != null else 24.0
	var rx0 = f.x + e.get("minX") - m
	var rx1 = f.x + e.get("maxX") + m
	var rz0 = f.z + e.get("minZ") - m
	var rz1 = f.z + e.get("maxZ") + m
	var offscreen = func(x, z): return x < rx0 or x > rx1 or z < rz0 or z > rz1
	var r_min = o.get("minUnits") if o.get("minUnits") != null else 120.0
	var r_max = o.get("maxUnits") if o.get("maxUnits") != null else 60.0 * Cfg.CAMP_M
	var dirs = 24.0
	var order = []
	for i in Kit.count(dirs):
		order.append(i)
	for i in range(order.size() - 1, 0, -1):
		var j = Kit.i32(Kit.rnd() * (i + 1.0))
		var _d1 = [order[j], order[i]]
		order[i] = _d1[0]
		order[j] = _d1[1]
	var a0 = Kit.rnd() * 6.283
	var px = Rig.camera.position.x
	var pz = Rig.camera.position.z
	var pass_ = 0.0
	while pass_ < 2.0 and out.size() < count:
		for i in order:
			if out.size() >= count:
				break
			var ang = a0 + i / dirs * 6.283 + (0.13 if pass_ else 0.0)
			var dx = sin(ang)
			var dz = cos(ang)
			var rad = r_min
			var _go1 = false
			while true:
				if _go1:
					rad += 14.0
				_go1 = true
				if not (rad <= r_max):
					break
				var x = px + dx * rad
				var z = pz + dz * rad
				if not offscreen.call(x, z):
					continue
				o.scratch = Vector3(x, 0.0, z)
				if o.get("resolve"):
					var _p1 := V3.of(o.scratch)
					o.resolve.call(_p1, 4.0, 0.0)
					o.scratch = _p1.v()
				if not o.walkable.call(o.get("scratch").x, o.get("scratch").z, 4.0):
					continue
				if not offscreen.call(o.get("scratch").x, o.get("scratch").z):
					continue
				out.append({x = o.get("scratch").x, z = o.get("scratch").z})
				break
		pass_ += 1.0
	return out


static func spawn_alarm_horde(stage, o):
	var n = Kit.i32(o.get("count"))
	if n <= 0.0:
		return 0.0
	var pts = offscreen_spawn_points(n, o)
	var pick = func(): return o.cls.call() if o.get("cls") is Callable else Kit.or_(o.get("cls"), "C")
	for p in pts:
		spawn_campaign_robot(p.x, p.z, stage, pick.call(), true)
	var left = n - pts.size()
	if left > 0.0 and pts.size() > 0.0:
		for i in Kit.count(left):
			var p = pts[fmod(i, pts.size())]
			spawn_campaign_robot(p.x, p.z, stage, pick.call(), true)
		left = 0.0
	if left > 0.0 and o.get("fallbackSpots") != null and o.get("fallbackSpots").size() and o.get("cellFn"):
		var per = floorf(float(left) / o.get("fallbackSpots").size())
		var rem = fmod(left, o.get("fallbackSpots").size())
		var spots = Kit.map_i(o.get("fallbackSpots"), func(a, i): return [a[0], a[1], per + (1.0 if i < rem else 0.0)])
		o.scratch = spawn_swarm(spots, stage, o.get("cellFn"), o.get("walkable"), o.get("resolve"), o.get("scratch"), Kit.or_(o.get("cls"), "C"))
	return n


static var _RES_EMPTY := {}
static var _RES_SKIP := {skip = true}
static var _RES_BLOCKED := {pathBlocked = true}
static var _RES_CHASE := {chaseDist = 0.0}
static var _ai_v3 := V3.new()


static func campaign_robot_ai(z, dt, step_, stage):
	var mesh: Node3D = z["mesh"]
	var mp := mesh.position
	var cp := Rig.camera.position
	var dx := cp.x - mp.x
	var dz := cp.z - mp.z
	var d2 := dx * dx + dz * dz
	var camp: Dictionary = Cfg.data.campaign
	var cull: float = float(camp["cullDistance"])
	var vis := d2 < cull * cull
	if mesh.visible != vis:
		mesh.visible = vis
	if z["state"] == "idle":
		z["moving"] = false
		z["navIdle"] = false
		if not vis:
			return _RES_SKIP
		var activate = false
		var act_fn = stage.get("activate")
		if act_fn:
			activate = act_fn.call(z, sqrt(d2))
		else:
			var act_d: float = float(camp["activateMeters"]) * Cfg.CAMP_M
			if d2 < act_d * act_d:
				var los_fn = stage.get("los")
				if not los_fn:
					activate = true
				elif z.get("ranged") and Kit.truthy(stage.get("nav")):
					activate = true
				else:
					var los_cd: float = float(z.get("_losCd", 0.0)) - float(dt)
					if los_cd > 0.0:
						z["_losCd"] = los_cd
						return _RES_EMPTY
					z["_losCd"] = 0.08
					activate = los_fn.call(mp.x, mp.z, cp.x, cp.z)
		if Kit.truthy(activate):
			z["state"] = "chasing"
			z["groundY"] = 0.0
		else:
			return _RES_EMPTY
	if z.state == "idle":
		return _RES_EMPTY
	var old_zx := mp.x
	var old_zz := mp.z
	var dist_to_eye := sqrt(d2)
	var aim = Nav.nav_aim(z, stage.get("nav"), cp.x, cp.z, dt, step_, stage.get("pathWalkable"))
	var ranged := bool(z.get("ranged"))
	var los_fn2 = stage.get("los")
	var shot_ok = aim.get("direct") if not ranged else (los_fn2.call(mp.x, mp.z, cp.x, cp.z) if los_fn2 else true)
	var stop_d: float = float(Kit.or_(z.get("range"), 70.0)) * 0.95 if ranged and shot_ok else float(St.player.get("radius")) + float(Cfg.data.robot.stopRange) * float(Kit.or_(z.get("reachMul"), 1.0))
	var can_hold_shot := dist_to_eye <= stop_d if ranged and shot_ok else false
	if not aim.get("reachable") and not can_hold_shot:
		z.moving = false
		z.aiming = false
		z.navIdle = true
		z.losOK = shot_ok
		z.windT = 0.0
		z.clawT = 0.0
		mesh.position.y = z.get("baseY")
		return _RES_BLOCKED
	z.navIdle = false
	var moving: bool = not shot_ok or dist_to_eye > stop_d
	z.moving = moving
	z.losOK = shot_ok
	if ranged:
		z.aiming = shot_ok and not moving
	if moving:
		var ang: float = Nav.turn_toward(z, atan2(aim.z - mp.z, aim.x - mp.x), dt)
		var ca := cos(ang)
		var sa := sin(ang)
		var spd_step: float = float(z.get("speed")) * float(step_)
		mp.x += ca * spd_step
		mp.z += sa * spd_step
		mesh.position = mp
		mesh.look_to(mp.x + ca * 10.0, mp.y, mp.z + sa * 10.0)
	else:
		mesh.look_to(cp.x, mp.y, cp.z)
	var p_pos := mesh.position
	_ai_v3.x = p_pos.x; _ai_v3.y = p_pos.y; _ai_v3.z = p_pos.z
	stage.resolve.call(_ai_v3, 3.5, 0.0)
	var door_block = stage.get("doorBlock")
	if door_block:
		door_block.call(_ai_v3, 3.5)
	var rx := _ai_v3.x
	var rz := _ai_v3.z
	var walk_fn = stage.walkable
	if not walk_fn.call(rx, rz, 3.0):
		if walk_fn.call(rx, old_zz, 3.0):
			rz = old_zz
		elif walk_fn.call(old_zx, rz, 3.0):
			rx = old_zx
		else:
			rx = old_zx
			rz = old_zz
	mesh.position = Vector3(rx, z["baseY"], rz)
	_RES_CHASE["chaseDist"] = dist_to_eye
	return _RES_CHASE


static func campaign_clamp_robot(z, old_x, old_z, stage):
	var mesh: Node3D = z.mesh
	var p_pos := mesh.position
	_ai_v3.x = p_pos.x; _ai_v3.y = p_pos.y; _ai_v3.z = p_pos.z
	stage.resolve.call(_ai_v3, 3.5, 0.0)
	var door_block = stage.get("doorBlock")
	if door_block:
		door_block.call(_ai_v3, 3.5)
	var rx := _ai_v3.x
	var rz := _ai_v3.z
	var walk_fn = stage.walkable
	if not walk_fn.call(rx, rz, 3.0):
		if walk_fn.call(rx, old_z, 3.0):
			rz = old_z
		elif walk_fn.call(old_x, rz, 3.0):
			rx = old_x
		else:
			rx = old_x
			rz = old_z
	mesh.position = Vector3(rx, _ai_v3.y, rz)


static func count_stage_robots(stage):
	var n = 0.0
	for i in St.robots.size():
		if Kit.same(St.robots[i].get("stage"), stage):
			n += 1.0
	return n
