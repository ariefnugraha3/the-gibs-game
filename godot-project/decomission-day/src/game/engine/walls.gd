extends RefCounted

## Dinding gedung kota dari modul aturan digambar dengan fasad berjendela: tiap kotak
## jadi satu instans, denah dan ukurannya tetap.

const Inst = preload("res://src/game/engine/inst.gd")
const Msh = preload("res://src/game/engine/msh.gd")
const Mtl = preload("res://src/game/engine/mtl.gd")

const MIN_H := 11.0
const MIN_W := 9.0

static var _drop: Mtl = null


static func paint(color, k = 0.8) -> Mtl:
	var m := Mtl.lambert({color = color})
	m.user_data.wall = float(k)
	return m


## Hiasan jendela tempelan lama; fasad baru sudah berjendela sendiri.
static func trim_mat() -> Mtl:
	if _drop == null:
		_drop = Mtl.lambert({})
		_drop.user_data.drop = true
	return _drop


static func is_wall(o) -> bool:
	if not o.material.user_data.has("wall") or o.geometry.type != "box":
		return false
	var p: Array = o.geometry.p
	return p[1] >= MIN_H and minf(p[0], p[2]) >= MIN_W


static func emit(list: Array, parent: Node3D) -> Inst:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = BoxMesh.new()
	mm.instance_count = list.size()
	var cast := false
	for i in list.size():
		var o: Msh = list[i][1]
		var p: Array = o.geometry.p
		var xf: Transform3D = list[i][0] * o.geometry.xf
		mm.set_instance_transform(i, xf * Transform3D(Basis.from_scale(Vector3(p[0], p[1], p[2])), Vector3.ZERO))
		var c: Color = o.material.color.srgb_to_linear() * float(o.material.user_data.wall)
		# alfa menyimpan benih acak supaya jendela tidak berubah saat gedung bergeser
		c.a = 0.02 + 0.96 * fposmod(absf(sin(xf.origin.x * 12.9898 + xf.origin.z * 78.233 + p[0])) * 43758.5, 1.0)
		mm.set_instance_color(i, c)
		cast = cast or o.cast_shadow != 0
	var n := Inst.new()
	n.multimesh = mm
	n.material_override = Pal.city_building_mat()
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(n)
	return n
