class_name GameBox3
extends RefCounted

## Kotak pembatas dunia dari sebuah pohon node.

const Msh = preload("res://src/game/engine/msh.gd")
const N3 = preload("res://src/game/engine/n3.gd")

var min := Vector3.INF
var max := -Vector3.INF


func set_from_object(o: Node3D) -> GameBox3:
	min = Vector3.INF
	max = -Vector3.INF
	_grow(o, N3.world(o))
	return self


func _grow(n: Node, t: Transform3D) -> void:
	if n is Msh and n.undressed:
		n.undressed = false
		N3.dress(n)
	if n is GeometryInstance3D:
		var bb: AABB = t * n.get_aabb()
		if bb.size != Vector3.ZERO:
			min = min.min(bb.position)
			max = max.max(bb.end)
	for c in n.get_children():
		if c is Node3D:
			_grow(c, t * c.transform)


func get_size(_o = null) -> Vector3:
	return max - min


func get_center(_o = null) -> Vector3:
	return (max + min) * 0.5
