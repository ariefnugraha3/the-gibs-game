class_name GameMsh
extends MeshInstance3D

## Mesh dari resep Geo + Mtl.

const Ground = preload("res://src/game/engine/ground.gd")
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
		_redress()
var geometry = null:
	set(v):
		geometry = v
		_redress()
var undressed := false
var _g_has := true
var _g_world := ""
var _g_indoor := false
var _g_moving := false
var _g_off := false
var _slide_anchored := false


# mesh baru dibuat saat masuk pohon; dekor yang langsung dilebur tidak pernah butuh
func _redress() -> void:
	if is_inside_tree():
		N3.dress(self)
	else:
		undressed = true


func _enter_tree() -> void:
	if undressed:
		undressed = false
		N3.dress(self)
	elif not _slide_anchored:
		Ground.anchor_slide(self)


func _init(g = null, m = null) -> void:
	rotation_order = EULER_ORDER_XYZ
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_g_world = Ground.world
	_g_indoor = Ground.indoor
	_g_moving = Ground.moving
	_g_off = Ground.off()
	geometry = g
	material = m


## Pudar penghalang pandang: material kembar tembus pandang dipasang selama f < 1.
func set_fade(f: float) -> void:
	N3.fade(self, f)


func clone_self():
	var c := GameMsh.new(geometry, material)
	c._g_world = _g_world
	c._g_indoor = _g_indoor
	c._g_moving = _g_moving
	c._g_off = _g_off
	return N3.copy_to(self, c)
