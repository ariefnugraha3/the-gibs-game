class_name GameInst
extends MultiMeshInstance3D

## Banyak salinan satu mesh dalam satu draw call.

const Kit = preload("res://src/game/engine/kit.gd")
const N3 = preload("res://src/game/engine/n3.gd")

var user_data := {}
var receive_shadow = false
var render_order = 0.0
var frustum_culled = true
var matrix_auto_update = true
var isObject3D := true
var children: Array:
	get: return get_children()
var parent:
	get: return get_parent()
var matrix_world: Transform3D:
	get: return N3.world(self)
var matrix: Transform3D:
	get: return transform
	set(v): transform = v


func add(c):
	N3.adopt(self, c)
	return self


func add_all(l: Array):
	for c in l:
		N3.adopt(self, c)
	return self


func remove(c = null, c2 = null, c3 = null):
	for n in [c, c2, c3]:
		if n != null and is_instance_valid(n) and n.get_parent() == self:
			remove_child(n)
			N3.limbo(n)
	return self


func attach(c):
	var w := N3.world(self).affine_inverse() * N3.world(c)
	N3.adopt(self, c)
	c.transform = w
	return self


func traverse(f: Callable) -> void:
	f.call(self)
	for c in get_children():
		if c.has_method("traverse"):
			c.traverse(f)


func world_pos() -> Vector3: return N3.world(self).origin
func world_quat() -> Quaternion: return N3.world(self).basis.get_rotation_quaternion()
func world_scale() -> Vector3: return N3.world(self).basis.get_scale()
func world_dir() -> Vector3: return N3.world(self).basis.z.normalized()
func local_to_world(v: Vector3) -> Vector3: return N3.world(self) * v
func world_to_local(v: Vector3) -> Vector3: return N3.world(self).affine_inverse() * v
func update_matrix_world(_f = null) -> void: pass
func update_world_matrix(_a = null, _b = null) -> void: pass
func update_matrix() -> void: pass
func dispose() -> void: pass


func look_to(x, y = null, z = null) -> void:
	N3.face(self, x if x is Vector3 else Vector3(x, y, z), 1.0)


func translate_x(d: float) -> void: position += basis.orthonormalized().x * d
func translate_y(d: float) -> void: position += basis.orthonormalized().y * d
func translate_z(d: float) -> void: position += basis.orthonormalized().z * d
func turn_x(a: float) -> void: quaternion = quaternion * Quaternion(Vector3.RIGHT, a)
func turn_y(a: float) -> void: quaternion = quaternion * Quaternion(Vector3.UP, a)
func turn_z(a: float) -> void: quaternion = quaternion * Quaternion(Vector3.BACK, a)


func by_name(n: String):
	return find_child(n, true, false)

var isMesh := true
var material = null:
	set(v):
		material = v[0] if v is Array else v
		N3.dress(self)
var geometry = null:
	set(v):
		geometry = v
		N3.dress(self)
var isInstancedMesh := true
var instance_matrix := {needsUpdate = false}
var instance_color = null
var count: float:
	get: return float(multimesh.instance_count) if multimesh.visible_instance_count < 0 else float(multimesh.visible_instance_count)
	set(v): multimesh.visible_instance_count = int(v)


func _init(g = null, m = null, n = 1.0) -> void:
	rotation_order = EULER_ORDER_XYZ
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.instance_count = int(n)
	geometry = g
	material = m


func set_matrix_at(i, t: Transform3D) -> void:
	multimesh.set_instance_transform(int(i), t)


func get_matrix_at(i, _out = null) -> Transform3D:
	return multimesh.get_instance_transform(int(i))


func set_color_at(i, c) -> void:
	if not multimesh.use_colors:
		var n := multimesh.instance_count
		var keep: Array[Transform3D] = []
		for k in n:
			keep.append(multimesh.get_instance_transform(k))
		multimesh.instance_count = 0
		multimesh.use_colors = true
		multimesh.instance_count = n
		for k in n:
			multimesh.set_instance_transform(k, keep[k])
			multimesh.set_instance_color(k, Color.WHITE)
		instance_color = {needsUpdate = false, tinted = true}
	multimesh.set_instance_color(int(i), Kit.hex(c))


func clone_self():
	return N3.copy_to(self, GameInst.new(geometry, material, multimesh.instance_count))
