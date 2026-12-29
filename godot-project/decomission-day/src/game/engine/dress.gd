extends RefCounted

## Memasang model robot dan pemain ke rangka sendi milik aturan game.

const DressPart = preload("res://src/game/engine/dress_part.gd")
const Grp = preload("res://src/game/engine/grp.gd")
const Msh = preload("res://src/game/engine/msh.gd")
const SkinMat = preload("res://src/game/engine/skin_mat.gd")

const RobotModel = preload("res://src/world/robot_model.gd")
const AvatarModel = preload("res://src/world/avatar_model.gd")

static var _bots := {}
static var _hero: AvatarModel = null


static func put(host: Node3D, key: String, build: Callable, mat: SkinMat, pos := Vector3.ZERO, shift := Vector3.ZERO, shadow := true) -> DressPart:
	var s := DressPart.new()
	s.position = pos
	s.material = mat
	var into: Node3D = s
	if shift != Vector3.ZERO:
		into = Node3D.new()
		into.position = shift
		s.add_child(into)
	var solids := MeshBaker.attach(into, key, build, MeshBaker.SOLID_CHARACTER)
	for m in into.get_children():
		mat.parts.append(m as MeshInstance3D)
	for sm in solids:
		mat.solid_parts.append(sm)
		if mat.base_mat != null:
			sm.material_override = mat.base_mat
		if not shadow:
			sm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(s)
	return s


static func _joint(host: Node3D, pos: Vector3) -> Grp:
	var g := Grp.new()
	g.position = pos
	host.add_child(g)
	return g


static func _bot(cls: String) -> RobotModel:
	if not _bots.has(cls):
		var m := RobotModel.new()
		m.kind = cls
		_bots[cls] = m
	return _bots[cls]


static func robot(cls: String) -> Dictionary:
	var b := _bot(cls)
	var k := "robot_%s_" % cls
	var look: Dictionary = Pal.CLASS_LOOK.get(cls, Pal.CLASS_LOOK["C"])
	var mat := SkinMat.new()
	var j := snappedf(randf_range(-0.045, 0.035), 0.02)
	mat.color = look["armor"]
	mat.tint = Color.WHITE.lightened(j) if j >= 0.0 else Color.WHITE.darkened(-j * 4.0)
	mat.base_mat = Pal.baked_char_mat(mat.tint)
	var compat := RenderingServer.get_current_rendering_method() == "gl_compatibility"
	var group := Grp.new()
	var inner := _joint(group, Vector3.ZERO)
	put(inner, k + "torso", b._part_torso, mat, Vector3(0, 7.9, 0), Vector3(0, -7.9, 0))
	put(inner, k + "pelvis", b._part_pelvis, mat, Vector3(0, 5.6, 0), Vector3(0, -5.6, 0), not compat)
	var head := _joint(inner, Vector3(0, 10.3, 0))
	put(head, k + "head", b._part_head, mat)
	var legs: Array = []
	for sx: float in [-1.0, 1.0]:
		var hip := _joint(inner, Vector3(sx, 5.7, 0))
		put(hip, k + "thigh", b._part_thigh, mat, Vector3(sx * 0.05, 0, 0), Vector3.ZERO, not compat)
		var knee := _joint(hip, Vector3(0, -3.0, 0))
		put(knee, k + "shin", b._part_shin, mat, Vector3(sx * 0.05, 0, 0), Vector3.ZERO, false)
		var ankle := _joint(knee, Vector3(0, -2.5, 0))
		put(ankle, k + "foot", b._part_foot, mat, Vector3(sx * 0.05, 0, 0), Vector3.ZERO, false)
		legs.append([hip, knee, ankle])
	var arms: Array = []
	for sx: float in [-1.0, 1.0]:
		var armed := cls == "A" or (cls == "B" and sx > 0.0)
		var sh := _joint(inner, Vector3(sx * 2.05, 9.6, 0))
		put(sh, k + "arm_%s_%s" % ["l" if sx < 0.0 else "r", "gun" if armed else "claw"], b._part_arm.bind(sx, armed), mat, Vector3(sx * 0.1, -0.1, 0), Vector3.ZERO, not compat)
		var gun: Grp = null
		var mz: Grp = null
		if armed:
			gun = _joint(sh, Vector3(0, -3.9, 0.1))
			gun.rotation.x = PI / 2.0
			put(gun, k + "gun", b._part_gun, mat, Vector3(sx * 0.1, 0.12, -0.95), Vector3(0, 3.78, 0), false)
			mz = _joint(gun, Vector3(0, 0.12, 3.7))
		arms.append([sh, gun, mz])
	mat.contact = ProceduralBuilder.add_contact(group, 9.0, 8.0, 0.6, 0.9)
	return {
		group = group,
		rig = {
			inner = inner, head = head, eyeMat = mat,
			thighL = legs[0][0], shinL = legs[0][1], ankleL = legs[0][2],
			thighR = legs[1][0], shinR = legs[1][1], ankleR = legs[1][2],
			armL = arms[0][0], gunL = arms[0][1], muzzleL = arms[0][2],
			armR = arms[1][0], gunR = arms[1][1], muzzle = arms[1][2],
		},
	}


static func _strip(host: Node3D, keep: Array = []) -> void:
	for c in host.get_children():
		if c is Msh and not c in keep:
			host.remove_child(c)
			c.queue_free()


## d: sendi rangka pemain. Mengembalikan pengganti lengan, pelat zirah dan bilah.
static func avatar(d: Dictionary) -> Dictionary:
	_hero = AvatarModel.new()
	var h := _hero
	var skin := SkinMat.new()
	var glow: Array = []
	for n in d.armor[2]:
		if n.material == d.glow:
			glow.append(n)
	for host in [d.group, d.upper, d.head, d.hipL, d.hipR, d.kneeL, d.kneeR, d.handL, d.handR]:
		_strip(host, glow)
	for side in ["L", "R"]:
		var sd := -1.0 if side == "L" else 1.0
		var tag := "player_%s_" % side
		put(d["hip" + side], tag + "thigh", h.thigh.bind(sd), skin, Vector3(sd * 0.18, -0.05, 0))
		put(d["knee" + side], tag + "shin", h.shin.bind(sd), skin, Vector3(sd * 0.18, -0.18, 0))
		put(d["hand" + side], tag + "hand", h.hand, skin)
	var up := put(d.upper, "player_upper", h.upper, skin, Vector3(0, 5.4, 0))
	up.scale = Vector3(0.9, 0.98, 0.94)
	var hd := put(d.head, "player_head", h.head, skin, Vector3(0, 9.9, 0))
	hd.scale = Vector3.ONE * 0.96
	var out := {}
	for side in ["L", "R"]:
		var sd := -1.0 if side == "L" else 1.0
		var tag := "player_%s_" % side
		for n in [d["armUp" + side], d["armLo" + side], d["elbow" + side]]:
			if n.get_parent():
				n.get_parent().remove_child(n)
			n.queue_free()
		out["armUp" + side] = put(d.upper, tag + "up", h.arm_up.bind(sd), skin)
		out["armLo" + side] = put(d.upper, tag + "lo", h.arm_lo, skin)
		out["elbow" + side] = put(d.upper, tag + "elbow", h.elbow, skin)
	for w in AvatarModel.WEAPON_AT:
		_strip(d.props[w])
		put(d.props[w], "player_wpn_" + w, Callable(h, "wpn_" + w), skin, AvatarModel.WEAPON_AT[w])
	var steel := SkinMat.new()
	for kn in [d.knifeR, d.knifeL]:
		var kg: Node3D = kn.get_child(0)
		_strip(kg)
		put(kg, "player_blade", h.blade, steel).scale = Vector3.ONE * 0.8
	var plate := SkinMat.new()
	out.armor = [[], [], []]
	var at: Array = [Vector3(0, 7.9, 1.4), Vector3(0, 9.1, 0), Vector3(0, 8.0, 0)]
	for i in 3:
		out.armor[i].append(put(d.upper, "player_armor%d" % i, Callable(h, "armor%d" % (i + 1)), plate, at[i], Vector3(0, 5.4, 0) - at[i]))
		out.armor[i][0].visible = false
	out.armor[2].append_array(glow)
	out.plates = [plate]
	out.blade = steel
	ProceduralBuilder.add_contact(d.group, 9.5, 8.5, 0.66, 0.9)
	_hero = null
	return out
