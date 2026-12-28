extends RefCounted

## Bahan semu untuk model jadi: warna, kilat dan pudar diteruskan ke tiap mesh.

var parts: Array[MeshInstance3D] = []
var contact: MeshInstance3D = null
var tint := Color.WHITE
var color := Color.WHITE
var emissiveIntensity := 1.0
var emissive := Color.BLACK:
	set(v):
		emissive = v
		_paint()
var transparent := false:
	set(v):
		transparent = v
		if contact and is_instance_valid(contact):
			contact.visible = not v
var opacity := 1.0:
	set(v):
		opacity = v
		for p in parts:
			if is_instance_valid(p):
				p.transparency = clampf(1.0 - float(v), 0.0, 1.0)


func _paint() -> void:
	var c := Color(tint.r + emissive.r * 2.4, tint.g + emissive.g * 2.4, tint.b + emissive.b * 2.4)
	for p in parts:
		if is_instance_valid(p):
			p.set_instance_shader_parameter("tint", c)


func dispose() -> void:
	parts.clear()
	contact = null
