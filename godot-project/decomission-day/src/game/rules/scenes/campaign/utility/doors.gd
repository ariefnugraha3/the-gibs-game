extends RefCounted

# port dari src/scenes/campaign/utility/doors.js

const Cfg = preload("res://src/game/engine/cfg.gd")
const Geo = preload("res://src/game/engine/geo.gd")
const Grp = preload("res://src/game/engine/grp.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Msh = preload("res://src/game/engine/msh.gd")
const Mtl = preload("res://src/game/engine/mtl.gd")
const Palette = preload("res://src/game/engine/palette_.gd")
const Rig = preload("res://src/game/engine/rig.gd")
const Sfx = preload("res://src/game/engine/sfx.gd")

const DOOR_HEAR := 340.0
const OPEN_TIME := 0.45
const FRONT_CELLS := 2.0
const DOOR_BROKEN_AJAR := 0.14
const DOOR_SOLID_MAX := 0.5
const GREEN := 0x39ff7a
const LOCK_RED := 0xff4a3c
const DOOR_LOCKED_COLOR := LOCK_RED
const DOOR_OPEN_REVEAL := 0.1

static var door_sfx = null


static func _boot():
	door_sfx = {open = 0.0, close = 0.0, last = null}


static func play_door_sfx(opening, x, z):
	var d = Kit.hypot(Rig.camera.position.x - x, Rig.camera.position.z - z)
	if d > DOOR_HEAR:
		return false
	var clip = Sfx.sfx_door_open if opening else Sfx.sfx_door_close
	Sfx.play_sfx(clip, 0.6 * (1.0 - d / DOOR_HEAR))
	door_sfx["open" if opening else "close"] += 1.0
	door_sfx.last = clip
	return true


static func door_motion_sfx(dr, prev, x, z):
	var now = dr.get("open", NAN) > 0.0001
	var was = prev > 0.0001
	if now == was:
		return
	play_door_sfx(now, x, z)


static func set_door_side_light_state(lights, can_open):
	var color = GREEN if can_open else LOCK_RED
	for lamp in Kit.or_(lights, []):
		lamp.material.color = Kit.hex(color)


static func door_eased_open(open):
	var t = maxf(0.0, minf(1.0, open))
	return 2.0 * t * t if t < 0.5 else 1.0 - pow(-2.0 * t + 2.0, 2.0) / 2.0


static func door_geometry(dr):
	var hit = dr.get("_geo")
	if hit != null:
		return hit
	var blocker = Kit.or_(dr.get("blocker"), {})
	var horizontal = Kit.nn(Kit.g(dr.get("rig"), "horizontal"), not dr.get("ew"))
	var geo := {
		cx = Kit.nn(dr.get("cx"), blocker.get("x")), cz = Kit.nn(dr.get("cz"), blocker.get("z")),
		ew = Kit.nn(dr.get("ew"), not horizontal), hx = Kit.nn(dr.get("hx"), blocker.get("hx")),
		hz = Kit.nn(dr.get("hz"), blocker.get("hz")), span = Kit.nn(Kit.g(dr.get("rig"), "span"), 0.0),
	}
	if geo.cx != null and geo.hx != null:
		dr._geo = geo
	return geo


static func door_near_player(dr, px, pz, cell):
	var g: Dictionary = door_geometry(dr)
	var ew: bool = bool(g["ew"])
	var cx: float = float(g["cx"])
	var cz: float = float(g["cz"])
	var perp: float = absf(float(px) - cx) if ew else absf(float(pz) - cz)
	var para: float = absf(float(pz) - cz) if ew else absf(float(px) - cx)
	var perp_max: float = float(dr["perpMax"]) if dr.has("perpMax") and dr["perpMax"] != null else (FRONT_CELLS + 0.5) * float(cell)
	var para_max: float = float(dr["paraMax"]) if dr.has("paraMax") and dr["paraMax"] != null else float(g["span"]) * 0.5 + float(cell) * 0.4
	return perp <= perp_max and para <= para_max


static func door_proximity_target(dr, dt, px, pz, cell, can_open = true):
	if not can_open:
		dr["linger"] = 0.0
		return 0.0
	var near: bool = door_near_player(dr, px, pz, cell)
	var linger: float = float(dr.get("linger", 0.0))
	if near:
		dr["linger"] = float(Cfg.data.campaign.doors.closeDelaySec)
		return 1.0
	if linger > 0.0:
		linger = maxf(0.0, linger - float(dt))
		dr["linger"] = linger
		return 1.0 if linger > 0.0 else 0.0
	return 0.0


static func update_door_motion(dr, dt, target):
	var tf: float = float(target)
	dr["target"] = tf
	var prev: float = float(dr.get("open", 0.0))
	if prev == tf:
		return
	var step_: float = float(dt) / OPEN_TIME
	var nxt: float = minf(tf, prev + step_) if prev < tf else maxf(tf, prev - step_)
	dr["open"] = nxt
	var g: Dictionary = door_geometry(dr)
	door_motion_sfx(dr, prev, g["cx"], g["cz"])
	set_split_door_open(dr["rig"], door_eased_open(nxt))


static func build_split_door(parent, material, x, y, z, sx, sy, sz, opts = {}):
	var panel = Grp.new()
	panel.position = Vector3(x, y, z)
	parent.add(panel)
	var horizontal = sx >= sz
	var span = sx if horizontal else sz
	var leaf_span = span / 2.0
	var leaves = []
	var rail = Kit.or_(opts.get("headRail"), null)
	for sign_ in [-1.0, 1.0]:
		var leaf = Msh.new(Geo.box(leaf_span if horizontal else sx, sy, sz if horizontal else leaf_span), material)
		leaf.cast_shadow = true
		leaf.receive_shadow = true
		leaf.position["x" if horizontal else "z"] = sign_ * span / 4.0
		panel.add(leaf)
		leaves.append(leaf)
		if not rail:
			continue
		var over = Kit.or_(rail.get("overhang"), 0.0)
		var len_ = leaf_span + over
		var bar = Msh.new(Geo.box(len_ if horizontal else rail.get("t"), rail.get("h"), rail.get("t") if horizontal else len_), Kit.or_(rail.get("mat"), material))
		bar.cast_shadow = true
		bar.receive_shadow = true
		bar.position.y = sy / 2.0 + rail.get("h") / 2.0
		bar.position["x" if horizontal else "z"] = sign_ * over / 2.0
		leaf.add(bar)
	return {
		panel = panel, leaves = leaves, horizontal = horizontal, span = span, leafSpan = leaf_span,
		travel = leaf_span * (1.0 - DOOR_OPEN_REVEAL),
	}


static func build_door_side_lights(parent, x, z, sx, sz, cell, wall_h, material):
	var horizontal = sx >= sz
	var span = sx if horizontal else sz
	var jamb_offset = span / 2.0 + cell / 2.0
	var face_offset = cell / 2.0 + 0.25
	var lights = []
	for side in [-1.0, 1.0]:
		for face in [-1.0, 1.0]:
			var lamp = Msh.new(Geo.box(1.3, 2.2, 0.5) if horizontal else Geo.box(0.5, 2.2, 1.3), material)
			lamp.position = Vector3(x + side * jamb_offset if horizontal else x + face * face_offset, wall_h * 0.55, z + face * face_offset if horizontal else z + side * jamb_offset)
			parent.add(lamp)
			lights.append(lamp)
	return lights


static func split_door_leaf_offset(door, eased_open):
	if not door:
		return 0.0
	var e = maxf(0.0, minf(1.0, eased_open))
	var leaf_span = door.get("leafSpan") if door.get("leafSpan") != null else door.get("span") / 2.0
	var travel = door.get("travel") if door.get("travel") != null else leaf_span * (1.0 - DOOR_OPEN_REVEAL)
	return door.get("span") / 4.0 + travel * e


static func set_split_door_open(door, eased_open):
	if not door or not Kit.truthy(door.get("leaves")):
		return
	var off = split_door_leaf_offset(door, eased_open)
	var axis = "x" if door.get("horizontal") else "z"
	for i in door.get("leaves").size():
		door.leaves[i].position[axis] = (1.0 if i else -1.0) * off


static func build_stage_doors(door_list, cell_fn, cell, h, parent = null):
	var body_mat = Mtl.lambert({color = Palette.PAL.gunmetal})
	var seam_mat = Mtl.lambert({color = Palette.PAL.ink})
	var teal_mat = Mtl.basic({color = Palette.PAL.tech, toneMapped = false})
	var green_mat = Mtl.basic({color = GREEN, toneMapped = false})
	var doors = []
	for d in door_list:
		var broken = not (not d.get("broken"))
		var locked = Kit.or_(broken, not (not d.get("locked")))
		var a = cell_fn.call(d.get("c0"), d.get("r0"))
		var b = cell_fn.call(d.get("c1"), d.get("r1"))
		var cx = (a.x + b.x) / 2.0
		var cz = (a.z + b.z) / 2.0
		var ew = d.get("dir") == "ew"
		var span = (absf(d.get("r1") - d.get("r0")) + 1.0) * cell if ew else (absf(d.get("c1") - d.get("c0")) + 1.0) * cell
		var w = span + 0.6
		var thick = 3.2
		var rig = build_split_door(Kit.or_(parent, Rig.scene), body_mat, cx, h / 2.0, cz, thick if ew else w, h, w if ew else thick)
		var panel = rig.get("panel")
		for i in rig.get("leaves").size():
			var leaf = rig.get("leaves")[i]
			var sign_ = 1.0 if i else -1.0
			var seam = Msh.new(Geo.box(thick + 0.3, h, 0.7) if ew else Geo.box(0.7, h, thick + 0.3), seam_mat)
			seam.position["z" if ew else "x"] = -sign_ * (rig.get("leafSpan") / 2.0 - 0.35)
			leaf.add(seam)
			for ay in [h * 0.66, h * 0.34]:
				var acc = Msh.new(Geo.box(thick + 0.4, 1.3, rig.get("leafSpan") * 0.86) if ew else Geo.box(rig.get("leafSpan") * 0.86, 1.3, thick + 0.4), teal_mat)
				acc.position.y = ay - h / 2.0
				leaf.add(acc)
		var lit_mat = Mtl.basic({color = LOCK_RED, toneMapped = false}) if locked else green_mat
		var lights = []
		var jamb = [cell_fn.call(d.get("c0"), d.get("r0") - 1.0), cell_fn.call(d.get("c1"), d.get("r1") + 1.0)] if ew else [cell_fn.call(d.get("c0") - 1.0, d.get("r0")), cell_fn.call(d.get("c1") + 1.0, d.get("r1"))]
		var half_c = cell / 2.0
		var lamp_y = h * 0.55
		for j in jamb:
			for s in [-1.0, 1.0]:
				var g = Msh.new(Geo.box(0.5, 2.2, 1.3) if ew else Geo.box(1.3, 2.2, 0.5), lit_mat)
				g.position = Vector3(j.x + s * (half_c + 0.25) if ew else j.x, lamp_y, j.z if ew else j.z + s * (half_c + 0.25))
				Kit.or_(parent, Rig.scene).add(g)
				lights.append(g)
		if broken:
			set_split_door_open(rig, door_eased_open(DOOR_BROKEN_AJAR))
		doors.append({
			panel = panel, rig = rig, leaves = rig.get("leaves"), cx = cx, cz = cz, cell = cell,
			open = DOOR_BROKEN_AJAR if broken else 0.0, linger = 0.0, ew = ew, locked = locked, broken = broken,
			baseLocked = locked, baseBroken = broken, lockMat = lit_mat if locked else null, lights = lights,
			perpMax = (FRONT_CELLS + 0.5) * cell, paraMax = span / 2.0 + cell * 0.4,
			hx = thick / 2.0 if ew else w / 2.0, hz = w / 2.0 if ew else thick / 2.0,
		})
	return doors


static func update_stage_doors(doors, dt):
	if doors == null or doors.is_empty():
		return
	var px: float = Rig.camera.position.x
	var pz: float = Rig.camera.position.z
	for dr in doors:
		if dr.get("broken"):
			continue
		var locked: bool = bool(dr.get("locked"))
		var target: float = 0.0 if locked else door_proximity_target(dr, dt, px, pz, dr["cell"], true)
		if float(dr.get("open", 0.0)) == target:
			dr["target"] = target
			continue
		update_door_motion(dr, dt, target)


static func resolve_doors(doors, pos, radius, locked_only = false):
	if not doors:
		return
	for dr in doors:
		if locked_only and not dr.get("locked"):
			continue
		if dr.get("open", NAN) >= DOOR_SOLID_MAX:
			continue
		var g = door_geometry(dr)
		var ex = g.get("hx") + radius
		var ez = g.get("hz") + radius
		var dx = pos.x - g.get("cx")
		var dz = pos.z - g.get("cz")
		if absf(dx) >= ex or absf(dz) >= ez:
			continue
		var ox = ex - absf(dx)
		var oz = ez - absf(dz)
		if ox < oz:
			pos.x = g.get("cx") + (-ex if dx < 0.0 else ex)
		else:
			pos.z = g.get("cz") + (-ez if dz < 0.0 else ez)


static func set_door_locked(door, locked):
	if not door or door.get("broken"):
		return
	door.locked = not (not locked)
	if door.get("lockMat"):
		door.lockMat.color = Kit.hex(LOCK_RED if locked else GREEN)


static func override_door_locks(doors):
	if not doors:
		return 0.0
	var n = 0.0
	for dr in doors:
		if not dr.get("locked") and not dr.get("broken"):
			continue
		dr.locked = false
		dr.broken = false
		dr.linger = 0.0
		if dr.get("lockMat"):
			dr.lockMat.color = Kit.hex(GREEN)
		n += 1.0
	return n


static func reset_door_locks(doors):
	if not doors:
		return
	for dr in doors:
		dr.locked = not (not dr.get("baseLocked"))
		dr.broken = not (not dr.get("baseBroken"))
		dr.linger = 0.0
		dr.open = DOOR_BROKEN_AJAR if dr.get("broken") else 0.0
		set_split_door_open(dr.get("rig"), door_eased_open(dr.get("open")))
		if dr.get("lockMat"):
			dr.lockMat.color = Kit.hex(LOCK_RED if dr.get("locked") else GREEN)


static func door_blocks_shot(doors, x0, z0, x1, z1, y):
	return door_shot_entry(doors, x0, z0, x1, z1, y) != null


static func door_shot_entry(doors, x0, z0, x1, z1, _y):
	if not doors:
		return null
	var best = null
	var dx: float = x1 - x0
	var dz: float = z1 - z0
	for dr in doors:
		var g = door_geometry(dr)
		var cx: float = g.cx
		var cz: float = g.cz
		var rig = dr.rig
		var ew: bool = g.ew
		# daun pintu tidak pernah keluar dari jarak ini dari tengah kusen
		var far: float = rig.span * 1.5 + (g.hx if ew else g.hz) + 2.0
		if minf(x0, x1) > cx + far or maxf(x0, x1) < cx - far or minf(z0, z1) > cz + far or maxf(z0, z1) < cz - far:
			continue
		var along_half: float = rig.leafSpan / 2.0 + 0.4
		var across_half: float = (g.hx if ew else g.hz) + 0.4
		var center_off: float = split_door_leaf_offset(rig, door_eased_open(dr.get("open")))
		var hx := across_half if ew else along_half
		var hz := along_half if ew else across_half
		for sign_ in [-1.0, 1.0]:
			var px: float = x0 - (cx + (0.0 if ew else sign_ * center_off))
			var pz: float = z0 - (cz + (sign_ * center_off if ew else 0.0))
			var t0 := 0.0
			var t1 := 1.0
			if absf(dx) < 1.0e-9:
				if absf(px) > hx:
					continue
			else:
				var ta := (-hx - px) / dx
				var tb := (hx - px) / dx
				t0 = maxf(t0, minf(ta, tb))
				t1 = minf(t1, maxf(ta, tb))
			if absf(dz) < 1.0e-9:
				if absf(pz) > hz:
					continue
			else:
				var ta := (-hz - pz) / dz
				var tb := (hz - pz) / dz
				t0 = maxf(t0, minf(ta, tb))
				t1 = minf(t1, maxf(ta, tb))
			if t0 <= t1 and (best == null or t0 < best):
				best = t0
	return best


static func door_clamp_shot(doors, b):
	var t = door_shot_entry(doors, b.get("px"), b.get("pz"), b.get("mesh").position.x, b.get("mesh").position.z, b.get("mesh").position.y)
	if t == null:
		return false
	var dx = b.get("mesh").position.x - b.get("px")
	var dz = b.get("mesh").position.z - b.get("pz")
	var len_ = Kit.hypot(dx, dz)
	var tt = maxf(0.0, t - (1.2 / len_ if len_ > 0.000001 else 0.0))
	b.get("mesh").position.x = b.get("px") + dx * tt
	b.get("mesh").position.z = b.get("pz") + dz * tt
	return true
