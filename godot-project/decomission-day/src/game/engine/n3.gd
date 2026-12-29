extends RefCounted

## Operasi pohon node yang sama untuk semua kelas mesin (Grp, Msh, Inst, Lamp, Spr, Lin).

const Ground = preload("res://src/game/engine/ground.gd")
const Msh = preload("res://src/game/engine/msh.gd")
const Mtl = preload("res://src/game/engine/mtl.gd")

static var _limbo: Array = []
static var _limbo_head := 0
static var _sweep_tick := 0
static var _pinned: Dictionary = {}


static func world(n: Node3D) -> Transform3D:
	if n.is_inside_tree():
		return n.global_transform
	var t := n.transform
	var p := n.get_parent()
	while p is Node3D:
		if p.is_inside_tree():
			return p.global_transform * t
		t = p.transform * t
		p = p.get_parent()
	return t


static func adopt(p: Node3D, c):
	if c == null or not is_instance_valid(c):
		return
	var old: Node = c.get_parent()
	if old == p:
		return
	if old:
		old.remove_child(c)
	p.add_child(c)


## Node yang dilepas dibebaskan setelah jeda, kecuali dipasang lagi atau disematkan.
static func limbo(n: Node):
	_limbo.append([Time.get_ticks_msec(), n])


static func pin(n: Node):
	_pinned[n.get_instance_id()] = true


static func sweep(force: bool = false):
	var n := _limbo.size()
	if _limbo_head >= n:
		if n > 0:
			_limbo.clear()
			_limbo_head = 0
		return
	if not force:
		_sweep_tick += 1
		if (_sweep_tick & 7) != 0:
			return
	var t := Time.get_ticks_msec()
	var freed := 0
	var max_free := 1000000 if force else 2
	while _limbo_head < n and freed < max_free:
		var e: Array = _limbo[_limbo_head]
		if not force and t - int(e[0]) <= 4000:
			break
		_limbo_head += 1
		var obj = e[1]
		if is_instance_valid(obj) and obj.get_parent() == null and not _pinned.has(obj.get_instance_id()):
			obj.free()
			freed += 1
	if _limbo_head >= n:
		_limbo.clear()
		_limbo_head = 0
	elif _limbo_head >= 128:
		_limbo = _limbo.slice(_limbo_head)
		_limbo_head = 0


static func face(n: Node3D, at: Vector3, sgn: float):
	var dir := (at - world(n).origin) * sgn
	if dir.length_squared() < 1e-12:
		return
	dir = dir.normalized()
	var up := Vector3.UP
	if absf(dir.dot(up)) > 0.99999:
		up = Vector3(0, 0, 1)
	var x := up.cross(dir).normalized()
	var b := Basis(x, dir.cross(x), dir)
	var p := n.get_parent()
	if p is Node3D:
		b = world(p).basis.orthonormalized().inverse() * b
	n.quaternion = b.get_rotation_quaternion()


static func copy_to(a: Node3D, b: Node3D) -> Node3D:
	b.transform = a.transform
	b.visible = a.visible
	b.set("user_data", a.get("user_data").duplicate())
	b.set("cast_shadow", a.get("cast_shadow"))
	if a is MultiMeshInstance3D:
		b.multimesh = a.multimesh.duplicate()
	for c in a.get_children():
		if c.has_method("clone_self"):
			b.add_child(c.clone_self())
	return b


static func dress(n: GeometryInstance3D):
	var g = n.get("geometry")
	var m = n.get("material")
	if m:
		n.material_override = m.gd
	if g:
		var land: Mtl = Ground.pick(n, n.global_transform) if n is Msh and n.is_inside_tree() else null
		if land:
			n.material_override = land.gd
		var mesh: Mesh = g.get_mesh(m != null and m.textured)
		if n is MultiMeshInstance3D:
			n.multimesh.mesh = mesh
		else:
			n.mesh = mesh
	if n is Msh and n.is_inside_tree():
		Ground.anchor_slide(n)


static func fade(n: GeometryInstance3D, f: float):
	var m = n.get("material")
	if m == null:
		return
	if f >= 0.995:
		n.material_override = m.gd
		return
	if m.gd is ShaderMaterial:
		n.material_override = m.ghost()
		n.set_instance_shader_parameter("ghost_alpha", f)
		return
	# material biasa: satu kembaran per node supaya tiap prop pudar sendiri
	var g: StandardMaterial3D = n.get_meta("ghost") if n.has_meta("ghost") else null
	if g == null:
		g = m.gd.duplicate()
		g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		n.set_meta("ghost", g)
	g.albedo_color = Color(m.gd.albedo_color, m.opacity * f)
	n.material_override = g
