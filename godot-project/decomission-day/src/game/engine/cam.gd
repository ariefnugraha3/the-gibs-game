extends Camera3D

## Kamera dengan antarmuka modul aturan (menghadap -Z).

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
func world_dir() -> Vector3: return -N3.world(self).basis.z.normalized()
func local_to_world(v: Vector3) -> Vector3: return N3.world(self) * v
func world_to_local(v: Vector3) -> Vector3: return N3.world(self).affine_inverse() * v
func update_matrix_world(_f = null) -> void: pass
func update_world_matrix(_a = null, _b = null) -> void: pass
func update_matrix() -> void: pass
func dispose() -> void: pass


func look_to(x, y = null, z = null) -> void:
	N3.face(self, x if x is Vector3 else Vector3(x, y, z), -1.0)


func turn_x(a: float) -> void: quaternion = quaternion * Quaternion(Vector3.RIGHT, a)
func turn_y(a: float) -> void: quaternion = quaternion * Quaternion(Vector3.UP, a)
func turn_z(a: float) -> void: quaternion = quaternion * Quaternion(Vector3.BACK, a)


func by_name(n: String):
	return find_child(n, true, false)

var up := Vector3.UP
var aspect: float:
	get: return Kit.view_w() / maxf(1.0, Kit.view_h())


func _init(p_fov := 50.0) -> void:
	rotation_order = EULER_ORDER_XYZ
	fov = p_fov
	near = 1.0
	far = 4000.0
	keep_aspect = Camera3D.KEEP_HEIGHT


func lens_aspect() -> float:
	return aspect


func update_projection_matrix() -> void: pass
