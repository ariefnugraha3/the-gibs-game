extends RefCounted

# port dari src/scenes/campaign/stages/stage3/machineDeploy.js

const Batch = preload("res://src/game/engine/batch.gd")
const Geo = preload("res://src/game/engine/geo.gd")
const Grp = preload("res://src/game/engine/grp.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Lamp = preload("res://src/game/engine/lamp.gd")
const Msh = preload("res://src/game/engine/msh.gd")
const Mtl = preload("res://src/game/engine/mtl.gd")
const Palette = preload("res://src/game/engine/palette_.gd")

const MACHINE_SINK := 32.0
const RISE_OVERSHOOT := 1.8
const RISE_SPIN := -1.35
const CLAMP_HEIGHT := 12.8
const CLAMP_STOW := 14.0
const CLAMP_UP := 2.4
const CLAMP_SWING := 1.5

static var DEPLOY_ACTS = null


static func _boot():
	DEPLOY_ACTS = ["warn", "hatch", "rise", "lock", "online"]


static func deploy_act_secs(cfg):
	var d = Kit.or_((cfg.get("machineDeploy") if cfg else null), {})
	return {
		warn = d.get("warnSec") if d.get("warnSec") != null else 2.4,
		hatch = d.get("hatchSec") if d.get("hatchSec") != null else 1.9,
		rise = d.get("riseSec") if d.get("riseSec") != null else 3.6,
		lock = d.get("lockSec") if d.get("lockSec") != null else 1.5,
		online = d.get("onlineSec") if d.get("onlineSec") != null else 1.3,
		stagger = d.get("staggerSec") if d.get("staggerSec") != null else 0.9,
	}


static func deploy_phase_at(cfg, t):
	var s = deploy_act_secs(cfg)
	if not t > 0.0:
		return {phase = "idle", k = 0.0, act = -1.0}
	var acc = 0.0
	for i in DEPLOY_ACTS.size():
		var name_ = DEPLOY_ACTS[i]
		var len_ = maxf(0.0001, s[name_])
		if t < acc + len_:
			return {phase = name_, k = (t - acc) / len_, act = i}
		acc += len_
	return {phase = "done", k = 1.0, act = DEPLOY_ACTS.size()}


static func e_out_cubic(k):
	return 1.0 - pow(1.0 - k, 3.0)


static func e_in_out(k):
	return k * k * (3.0 - 2.0 * k)


static func build_machine_bay(parent, cx, cz, half = 15.0):
	var g = Grp.new()
	g.position = Vector3(cx, 0.0, cz)
	parent.add(g)
	var gun = Mtl.lambert({color = Palette.PAL.gunmetal})
	var steel = Mtl.lambert({color = Palette.PAL.steel})
	var ink = Mtl.lambert({color = Palette.PAL.ink})
	var panel = Mtl.lambert({color = Palette.PAL.panel})
	var strobe = Mtl.basic({color = Palette.PAL.steel, toneMapped = false})
	var rim_mat = Mtl.basic({color = Palette.PAL.techDim, toneMapped = false})
	var hazard = Mtl.basic({color = Palette.PAL.hazard, toneMapped = false})
	var white = Mtl.basic({color = Palette.PAL.white, toneMapped = false})
	var curb_top_outside = [0.0]
	var measuring = [true]
	var note = func(x, y, z, ex, ey, ez):
		if measuring[0] and maxf(absf(x) + ex, absf(z) + ez) > 14.0:
			curb_top_outside[0] = maxf(curb_top_outside[0], y + ey)
	var box = func(p, mat, sx, sy, sz, x, y, z, rx = 0.0, ry = 0.0, rz = 0.0):
		var m = Msh.new(Geo.box(sx, sy, sz), mat)
		m.position = Vector3(x, y, z)
		m.rotation = Vector3(rx, ry, rz)
		m.cast_shadow = true
		m.receive_shadow = true
		p.add(m)
		var r = Kit.hypot(sx, sz) / 2.0 if ry else 0.0
		note.call(x, y, z, (r if r else sx / 2.0), sy / 2.0, (r if r else sz / 2.0))
		return m
	var cyl = func(p, mat, r, h, x, y, z, seg = 8.0):
		var m = Msh.new(Geo.cylinder(r, r, h, seg), mat)
		m.position = Vector3(x, y, z)
		m.cast_shadow = true
		m.receive_shadow = true
		p.add(m)
		note.call(x, y, z, r, h / 2.0, r)
		return m
	var mouth = box.call(g, ink, half * 1.78, 0.3, half * 1.78, 0.0, 0.12, 0.0)
	mouth.cast_shadow = false
	var rim_ring = Msh.new(Geo.torus(half * 0.92, 0.34, 6.0, 20.0), rim_mat)
	rim_ring.rotation.x = PI / 2.0
	rim_ring.position.y = 0.22
	g.add(rim_ring)
	for i in 8:
		var a = i / 8.0 * PI * 2.0
		box.call(g, steel, 1.5, 0.5, half * 0.24, cos(a) * half * 0.78, 0.2, sin(a) * half * 0.78, 0.0, -a, 0.0).cast_shadow = false
	var curb = Grp.new()
	g.add(curb)
	cyl.call(curb, gun, half * 1.32, 1.7, 0.0, 0.85, 0.0, 8.0)
	cyl.call(curb, steel, half * 1.15, 1.0, 0.0, 1.45, 0.0, 8.0)
	for i in 8:
		var a = i / 8.0 * PI * 2.0
		box.call(curb, hazard if fmod(i, 2.0) else white, half * 0.44, 0.3, 2.2, cos(a) * half * 1.22, 1.95, sin(a) * half * 1.22, 0.0, -a, 0.0)
	for _e1 in [[-1.0, -1.0], [-1.0, 1.0], [1.0, -1.0], [1.0, 1.0]]:
		var sx = _e1[0]
		var sz = _e1[1]
		var x = sx * half * 1.16
		var z = sz * half * 1.16
		cyl.call(curb, panel, 2.3, 0.6, x, 1.9, z, 6.0)
		cyl.call(curb, strobe, 1.7, 0.9, x, 2.0, z, 6.0)
	for _e1 in [[1.0, 0.0], [-1.0, 0.0], [0.0, 1.0], [0.0, -1.0]]:
		var ox = _e1[0]
		var oz = _e1[1]
		cyl.call(curb, ink, 1.35, 1.6, ox * half * 1.24, 1.3, oz * half * 1.24, 6.0)
		cyl.call(curb, steel, 1.6, 0.4, ox * half * 1.24, 2.1, oz * half * 1.24, 6.0)
	for i in 12:
		var a = (i + 0.5) / 12.0 * PI * 2.0
		box.call(curb, strobe, half * 0.3, 0.5, 0.9, cos(a) * half * 1.3, 1.05, sin(a) * half * 1.3, 0.0, -a, 0.0).cast_shadow = false
	Batch.merge_object_in_place(curb)
	var leaves = []
	measuring[0] = false
	for i in 4:
		var yaw_g = Grp.new()
		yaw_g.rotation.y = i * PI / 2.0
		g.add(yaw_g)
		var hinge = Grp.new()
		hinge.position = Vector3(half * 0.89, 0.95, 0.0)
		yaw_g.add(hinge)
		var plate = Grp.new()
		plate.position = Vector3(-half * 0.445, 0.0, half * 0.445)
		hinge.add(plate)
		box.call(plate, gun, half * 0.89, 1.1, half * 0.89, 0.0, 0.0, 0.0)
		box.call(plate, steel, half * 0.89, 0.35, 1.6, 0.0, 0.62, half * 0.3)
		box.call(plate, hazard if fmod(i, 2.0) else white, half * 0.5, 0.28, 1.4, -half * 0.1, 0.72, -half * 0.22, 0.0, 0.6, 0.0).cast_shadow = false
		box.call(plate, ink, 1.5, 0.4, half * 0.7, half * 0.36, 0.66, 0.0).cast_shadow = false
		Batch.merge_object_in_place(plate)
		leaves.append(hinge)
	var clamps = []
	var clamp_radius = half * 0.98
	for i in 4:
		var yaw_g = Grp.new()
		yaw_g.rotation.y = i * PI / 2.0 + PI / 4.0
		g.add(yaw_g)
		var rise = Grp.new()
		rise.position = Vector3(clamp_radius, -CLAMP_STOW, 0.0)
		yaw_g.add(rise)
		var post = Grp.new()
		rise.add(post)
		box.call(post, gun, 3.2, 7.0, 3.2, 0.0, 3.5, 0.0)
		box.call(post, steel, 4.0, 0.9, 4.0, 0.0, 1.0, 0.0)
		box.call(post, hazard, 3.4, 0.4, 0.7, 0.0, 5.4, 0.0).cast_shadow = false
		Batch.merge_object_in_place(post)
		var jaw = Grp.new()
		jaw.position = Vector3(0.0, 7.0, 0.0)
		rise.add(jaw)
		box.call(jaw, steel, 2.2, 5.0, 3.0, 0.0, 2.5, 0.0)
		box.call(jaw, gun, 3.0, 2.4, 3.6, 0.0, 4.6, 0.0)
		box.call(jaw, hazard, 0.8, 2.2, 1.0, -1.4, 4.6, 0.0).cast_shadow = false
		Batch.merge_object_in_place(jaw)
		clamps.append({rise = rise, jaw = jaw})
	var light = Lamp.new(Palette.PAL.hazard, 0.0, half * 14.0, 2.0)
	light.position = Vector3(cx, 9.0, cz)
	var bay = {
		group = g, mouth = mouth, rimRing = rim_ring, leaves = leaves, clamps = clamps, light = light,
		half = half, mats = {strobe = strobe, rim = rim_mat}, t = 0.0, phase = "idle",
		curbTopOutside = curb_top_outside[0], clampRadius = clamp_radius,
		clampMaxAxis = clamp_radius * sqrt(0.5) + sqrt(2.0) * 2.0, clampStowTop = -CLAMP_STOW + CLAMP_HEIGHT,
	}
	reset_machine_bay(bay)
	return bay


static func reset_machine_bay(bay):
	if not bay:
		return
	bay.t = 0.0
	bay.phase = "idle"
	pose_machine_bay(bay, "idle", 0.0, 0.0)


static func pose_machine_bay(bay, phase, k, t = 0.0):
	if not bay:
		return 0.0
	bay.phase = phase
	var kk = maxf(0.0, minf(1.0, k))
	var half = bay.get("half")
	var hatch_k = 0.0
	if phase == "hatch":
		hatch_k = e_in_out(kk)
	elif phase == "rise" or phase == "lock" or phase == "online" or phase == "done":
		hatch_k = 1.0
	for i in bay.get("leaves").size():
		var h = bay.get("leaves")[i]
		var kl = maxf(0.0, minf(1.0, hatch_k * 1.36 - i * 0.12))
		h.rotation.z = kl * 1.62
		h.position.y = 0.95 - kl * 0.5
	var clamp_k = 0.0
	if phase == "lock":
		clamp_k = e_out_cubic(kk)
	elif phase == "online" or phase == "done":
		clamp_k = 1.0
	for i in bay.get("clamps").size():
		var c = bay.get("clamps")[i]
		var kc = maxf(0.0, minf(1.0, clamp_k * 1.32 - i * 0.09))
		c.rise.position.y = -CLAMP_STOW + (CLAMP_STOW + CLAMP_UP) * minf(1.0, kc / 0.62)
		c.jaw.rotation.z = maxf(0.0, minf(1.0, (kc - 0.5) / 0.5)) * CLAMP_SWING
	var y = -MACHINE_SINK
	if phase == "rise":
		y = -MACHINE_SINK + (MACHINE_SINK + RISE_OVERSHOOT) * e_out_cubic(kk)
	elif phase == "lock":
		y = RISE_OVERSHOOT * (1.0 - kk) * (1.0 - kk) * cos(kk * PI * 2.6)
	elif phase == "online" or phase == "done":
		y = 0.0
	var strobe = bay.get("mats").get("strobe")
	var rim = bay.get("mats").get("rim")
	if phase == "idle":
		strobe.color = Kit.hex(Palette.PAL.steel)
		rim.color = Kit.hex(Palette.PAL.techDim)
		bay.light.intensity = 0.0
		bay.light.color = Kit.hex(Palette.PAL.hazard)
		bay.rimRing.scale = Vector3.ONE * 1.0
	elif phase == "online" or phase == "done":
		var pulse = 0.5 + 0.5 * sin(t * 3.1)
		strobe.color = Kit.hex(Palette.PAL.tech)
		rim.color = Kit.hex(Palette.PAL.white if pulse > 0.62 else Palette.PAL.tech)
		bay.light.color = Kit.hex(Palette.PAL.tech)
		bay.light.intensity = 0.75 if phase == "done" else 0.75 + (1.0 - kk) * 1.5
		bay.rimRing.scale = Vector3.ONE * (1.0 + pulse * 0.03)
	else:
		var rate = 6.5 if phase == "warn" else 9.0 if phase == "hatch" else 12.0 if phase == "rise" else 18.0
		var blink = sin(t * rate) > 0.0
		strobe.color = Kit.hex(Palette.PAL.hazard if blink else Palette.PAL.amberDim)
		rim.color = Kit.hex(Palette.PAL.techDim if phase == "warn" else Palette.PAL.hazard if blink else Palette.PAL.amber)
		bay.light.color = Kit.hex(Palette.PAL.hazard)
		var peak = 0.9 * e_in_out(kk) if phase == "warn" else 1.9 if phase == "lock" else 1.5
		bay.light.intensity = peak * (1.0 if blink else 0.28)
		bay.rimRing.scale = Vector3.ONE * (1.0 + (0.0 if phase == "warn" else 0.06 * (1.0 if blink else 0.0)))
	return y


static func kill_machine_bay(bay):
	if not bay:
		return
	bay.phase = "wrecked"
	bay.mats.strobe.color = Kit.hex(Palette.PAL.rubber)
	bay.mats.rim.color = Kit.hex(Palette.PAL.amberDim)
	bay.light.intensity = 0.0
	bay.rimRing.scale = Vector3.ONE * 1.0


static func deploy_spin(phase, k):
	var kk = maxf(0.0, minf(1.0, k))
	if phase == "idle" or phase == "warn" or phase == "hatch":
		return RISE_SPIN
	if phase == "rise":
		return RISE_SPIN * (1.0 - e_out_cubic(kk) * 0.72)
	if phase == "lock":
		return RISE_SPIN * 0.28 * (1.0 - e_out_cubic(kk))
	return 0.0
