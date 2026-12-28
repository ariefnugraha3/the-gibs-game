extends RefCounted

## Gedung latar kota: instans kotak dengan material fasad berjendela.

const Grp = preload("res://src/game/engine/grp.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Mtl = preload("res://src/game/engine/mtl.gd")
const Tex = preload("res://src/game/engine/tex.gd")

const CITY_PALETTE := [0x26262b, 0x2e2a26, 0x202428, 0x35302a, 0x1c1d22]

static var _tex: Tex = null


static func make_facade_tex(_scale = 1.0) -> Tex:
	if _tex == null:
		_tex = Tex.surf(Pal.city_building_mat())
	return _tex


static func make_lit_tex(_scale = 1.0):
	return null


static func make_city_mat(_facade = null, _lit = null) -> Mtl:
	return Mtl.surface(Pal.city_building_mat())


static func make_burning_city_mat(_facade = null) -> Mtl:
	return Mtl.surface(Pal.city_building_mat())


static func fill_building_instances(scene, list, mat):
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var box := BoxMesh.new()
	mm.mesh = box
	mm.instance_count = list.size()
	for i in list.size():
		var b = list[i]
		mm.set_instance_transform(i, Kit.compose(Vector3(b.x, b.h / 2.0, b.z), Kit.euler_quat(Vector3(0.0, b.ry, b.rz)), Vector3(b.w, b.h, b.d)))
		mm.set_instance_color(i, Kit.hex(b.color))
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = mat.gd
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scene.add(n)
	return n


static func add_fire_sprites(scene, burn_list):
	var m := Pal.unique_mat(Color("#ff9a38"), Color("#ff6a18"), 2.2, 0.2, 0.0, true, 0.55, true)
	m.disable_fog = true
	for b in burn_list:
		var g := Grp.new()
		scene.add(g)
		ProceduralBuilder.add_sphere(g, 1.0, m, Vector3(b.x, b.h * 0.72, b.z), Vector3(b.w * 0.85, b.h * 0.32, b.w * 0.85), 8, 5, false)
