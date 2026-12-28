class_name MeshBaker
extends RefCounted

## Penggabung mesh: puluhan primitif sebuah prop/sendi rig dilebur jadi 1 mesh padat
## + 1 mesh menyala. Hasil di-cache per kunci sehingga spawn berikutnya nyaris gratis
## dan draw call turun drastis di laptop lemah.

const SOLID_PROP := 0
const SOLID_CHARACTER := 1

static var _cache: Dictionary = {}


class Acc:
	extends RefCounted
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()

	func to_mesh() -> ArrayMesh:
		if verts.is_empty():
			return null
		var arr := []
		arr.resize(Mesh.ARRAY_MAX)
		arr[Mesh.ARRAY_VERTEX] = verts
		arr[Mesh.ARRAY_NORMAL] = norms
		arr[Mesh.ARRAY_COLOR] = cols
		arr[Mesh.ARRAY_TEX_UV] = uvs
		arr[Mesh.ARRAY_INDEX] = idx
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
		return m


## build(tmp) membangun bagian-bagian ke node sementara; hasil leburnya dipasang ke target.
static func attach(target: Node3D, key: String, build: Callable, solid_id: int = SOLID_PROP) -> Array[MeshInstance3D]:
	var pack := baked(key, build)
	var out: Array[MeshInstance3D] = []
	if pack["solid"]:
		var mi := MeshInstance3D.new()
		mi.mesh = pack["solid"]
		mi.material_override = Pal.baked_mat(solid_id)
		target.add_child(mi)
		out.append(mi)
	if pack["glow"]:
		var mg := MeshInstance3D.new()
		mg.mesh = pack["glow"]
		mg.material_override = Pal.baked_mat(2)
		mg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		target.add_child(mg)
	for e in pack["extra"]:
		var me := MeshInstance3D.new()
		me.mesh = e["mesh"]
		me.material_override = e["mat"]
		me.transform = e["xf"]
		me.cast_shadow = e["cast"]
		target.add_child(me)
	return out


static func has(key: String) -> bool:
	return _cache.has(key)


## Lebur anak-anak mesh milik root yang sudah jadi. direct = hanya anak langsung
## (sendi rig), selain itu seluruh pohon diratakan. Node di keep tidak disentuh.
static func collapse(root: Node3D, key: String, solid_id: int = SOLID_PROP, direct: bool = false, keep: Array = []) -> Array[MeshInstance3D]:
	if not _cache.has(key):
		_cache[key] = _bake(root, direct, keep)
	for ch in root.get_children():
		if ch in keep or (direct and not ch is MeshInstance3D):
			continue
		root.remove_child(ch)
		ch.free()
	return attach(root, key, Callable(), solid_id)


static func baked(key: String, build: Callable) -> Dictionary:
	if not _cache.has(key):
		var tmp := Node3D.new()
		build.call(tmp)
		_cache[key] = _bake(tmp)
		tmp.free()
	return _cache[key]


static func _bake(root: Node3D, direct: bool = false, keep: Array = []) -> Dictionary:
	var solid := Acc.new()
	var glow := Acc.new()
	var extra: Array[Dictionary] = []
	var stack: Array = [[root, Transform3D.IDENTITY]]
	while not stack.is_empty():
		var it: Array = stack.pop_back()
		var node: Node3D = it[0]
		var xf: Transform3D = it[1]
		if node is MeshInstance3D and (node as MeshInstance3D).mesh:
			var mi := node as MeshInstance3D
			var sm := mi.material_override as StandardMaterial3D
			if sm == null or sm.albedo_texture != null or sm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				extra.append({"mesh": mi.mesh, "mat": mi.material_override, "xf": xf, "cast": mi.cast_shadow})
			else:
				var is_glow := sm.emission_enabled and sm.emission_energy_multiplier >= 0.35
				_append(glow if is_glow else solid, mi.mesh, xf, sm, is_glow)
		for ch in node.get_children():
			if ch is Node3D and not ch in keep and (not direct or (node == root and ch is MeshInstance3D)):
				stack.append([ch, xf * (ch as Node3D).transform])
	return {"solid": solid.to_mesh(), "glow": glow.to_mesh(), "extra": extra}


static func _append(acc: Acc, mesh: Mesh, xf: Transform3D, m: StandardMaterial3D, is_glow: bool) -> void:
	var arr := mesh.surface_get_arrays(0)
	var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
	var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
	var c: Variant = arr[Mesh.ARRAY_COLOR]
	var ix: Variant = arr[Mesh.ARRAY_INDEX]
	var base := acc.verts.size()
	acc.verts.append_array(xf * v)
	acc.norms.append_array(Transform3D(xf.basis.inverse().transposed(), Vector3.ZERO) * n)

	var albedo := m.albedo_color
	var col := PackedColorArray()
	col.resize(v.size())
	if is_glow:
		var e := m.emission
		col.fill(Color(maxf(albedo.r, e.r), maxf(albedo.g, e.g), maxf(albedo.b, e.b), clampf(m.emission_energy_multiplier / 4.0, 0.0, 1.0)))
	elif c is PackedColorArray and (c as PackedColorArray).size() == v.size():
		var src: PackedColorArray = c
		for i in v.size():
			var k := pow(src[i].r, 0.4545)
			col[i] = Color(albedo.r * k, albedo.g * k, albedo.b * k, 1.0)
	else:
		col.fill(Color(albedo.r, albedo.g, albedo.b, 1.0))
	acc.cols.append_array(col)

	var uv := PackedVector2Array()
	uv.resize(v.size())
	uv.fill(Vector2(clampf(m.roughness, 0.05, 1.0), clampf(m.metallic, 0.0, 1.0) * 0.6))
	acc.uvs.append_array(uv)

	if ix is PackedInt32Array and not (ix as PackedInt32Array).is_empty():
		var src_i: PackedInt32Array = ix
		var o := acc.idx.size()
		acc.idx.resize(o + src_i.size())
		for i in src_i.size():
			acc.idx[o + i] = src_i[i] + base
	else:
		var o := acc.idx.size()
		acc.idx.resize(o + v.size())
		for i in v.size():
			acc.idx[o + i] = base + i
