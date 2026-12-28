extends RefCounted

# port dari src/entities/vehicleWreck.js

const Kit = preload("res://src/game/engine/kit.gd")

const CHAR_BODY := 0x14120f
const CHAR_TRIM := 0x0d0c0a

static var TRIM_KEYS = null


static func _boot():
	TRIM_KEYS = ["glass", "rubber", "dark", "ink"]


static func wreck_hash(i, salt):
	var s = sin(i * 12.9898 + salt * 78.233) * 43758.5453
	return s - floorf(s)


static func shatter_vehicle(rig, opts = {}):
	if not rig or rig.get("shattered"):
		return false
	var group = Kit.or_(opts.get("group"), rig.get("group"))
	if not group:
		return false
	var mats = Kit.or_(Kit.or_(Kit.or_(opts.get("materials"), rig.get("materials")), rig.get("mats")), {})
	var skip = Kit.or_(opts.get("skip"), [])
	var loose = Kit.or_(opts.get("loose"), [])
	var force = opts.get("force") if opts.get("force") != null else 1.0
	var tilt = Kit.or_(opts.get("tilt"), {x = -0.06, z = 0.13})
	var sink = opts.get("sink") if opts.get("sink") != null else 0.9
	rig.shattered = true
	rig.shatterMats = []
	for key in mats.keys():
		var m = mats[key]
		if not m or not Kit.g(m, "color") != null:
			continue
		rig.get("shatterMats").append({
			m = m, color = Kit.get_hex(m.get("color")),
			emissive = Kit.get_hex(m.get("emissive")) if Kit.g(m, "emissive") != null else null,
			emissiveIntensity = m.get("emissiveIntensity"), opacity = m.get("opacity"),
		})
		m.color = Kit.hex(CHAR_TRIM if Kit.includes(TRIM_KEYS, key) else CHAR_BODY)
		if Kit.g(m, "emissive") != null:
			m.emissive = Kit.hex(CHAR_TRIM)
		m.emissiveIntensity = 0.0
		if m.get("transparent"):
			m.opacity = maxf(m.get("opacity"), 0.9)
	rig.shatterParts = []
	for i in group.get_children().filter(func(o): return not Kit.includes(skip, o)).size():
		var o = group.get_children().filter(func(o2): return not Kit.includes(skip, o2))[i]
		rig.get("shatterParts").append({
			o = o, px = o.position.x, py = o.position.y, pz = o.position.z, rx = o.rotation.x, ry = o.rotation.y,
			rz = o.rotation.z,
		})
		var k = (1.0 if Kit.includes(loose, o) else 0.34) * force
		o.position.x += (wreck_hash(i, 1.0) - 0.5) * 2.6 * k
		o.position.y += (wreck_hash(i, 2.0) * 0.9 - 0.55) * k
		o.position.z += (wreck_hash(i, 3.0) - 0.5) * 2.9 * k
		o.rotation.x += (wreck_hash(i, 4.0) - 0.5) * 2.2 * k
		o.rotation.y += (wreck_hash(i, 5.0) - 0.5) * 1.6 * k
		o.rotation.z += (wreck_hash(i, 6.0) - 0.5) * 2.2 * k
	rig.shatterPose = {rx = group.rotation.x, ry = group.rotation.y, rz = group.rotation.z, py = group.position.y}
	group.rotation = Vector3(tilt.x, group.rotation.y, tilt.z)
	group.position.y -= sink
	return true


static func restore_vehicle(rig):
	if not rig or not rig.get("shattered"):
		return false
	for w in Kit.or_(rig.get("shatterParts"), []):
		w.o.position = Vector3(w.get("px"), w.get("py"), w.get("pz"))
		w.o.rotation = Vector3(w.get("rx"), w.get("ry"), w.get("rz"))
	for w in Kit.or_(rig.get("shatterMats"), []):
		w.m.color = Kit.hex(w.get("color"))
		if Kit.g(w, "emissive") != null and Kit.g(w.get("m"), "emissive") != null:
			w.m.emissive = Kit.hex(w.get("emissive"))
		w.m.emissiveIntensity = w.get("emissiveIntensity")
		w.m.opacity = w.get("opacity")
	var p = rig.get("shatterPose")
	var group = rig.get("group")
	if p != null and group:
		group.rotation = Vector3(p.get("rx"), p.get("ry"), p.get("rz"))
		group.position.y = p.get("py")
	rig.shatterParts = null
	rig.shatterMats = null
	rig.shatterPose = null
	rig.shattered = false
	return true


static func vehicle_pose_sum(group):
	if not group:
		return 0.0
	return group.get_children().reduce(func(a, o): return a + absf(o.position.x) + absf(o.position.y) + absf(o.position.z) + absf(o.rotation.x) + absf(o.rotation.y) + absf(o.rotation.z), 0.0)


static func vehicle_wreck_debug(rig, group = null):
	var g = (group if group else Kit.g(rig, "group"))
	return {
		shattered = not (not Kit.g(rig, "shattered")),
		shards = Kit.or_(Kit.len_of(Kit.g(rig, "shatterParts")), 0.0),
		parts = Kit.len_of(g.get_children()) if g else 0.0, poseSum = vehicle_pose_sum(g),
		tilt = {x = g.rotation.x, y = g.rotation.y, z = g.rotation.z} if g else null,
	}
