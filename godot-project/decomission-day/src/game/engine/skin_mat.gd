extends RefCounted

## Bahan semu untuk model jadi: warna, kilat dan pudar diteruskan ke tiap mesh.

var parts: Array[MeshInstance3D] = []
var solid_parts: Array[MeshInstance3D] = []
var contact: MeshInstance3D = null
var base_mat: ShaderMaterial = null
var _flash_mat: ShaderMaterial = null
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
	var has_em := emissive.r > 0.001 or emissive.g > 0.001 or emissive.b > 0.001
	var mat: ShaderMaterial
	if has_em:
		if _flash_mat == null:
			var src := base_mat if base_mat != null else Pal.baked_mat(1)
			_flash_mat = src.duplicate() as ShaderMaterial
		_flash_mat.set_shader_parameter("tint", Color(tint.r + emissive.r * 2.4, tint.g + emissive.g * 2.4, tint.b + emissive.b * 2.4))
		mat = _flash_mat
	else:
		mat = base_mat if base_mat != null else Pal.baked_mat(1)
	for p in solid_parts:
		if is_instance_valid(p):
			p.material_override = mat


func dispose() -> void:
	parts.clear()
	solid_parts.clear()
	base_mat = null
	_flash_mat = null
	contact = null
