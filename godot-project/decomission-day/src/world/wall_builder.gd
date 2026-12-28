class_name WallBuilder
extends RefCounted

## Dinding interior: satu mesh per potongan peta (hanya muka terbuka) + strip puncak menyala,
## pudar per sel lewat tekstur topeng yang digerakkan Occlusion.

const CHUNK := 13


class BuiltMap:
	extends RefCounted
	var cols := 1
	var rows := 1
	var cell := 14.0
	var x0 := 0.0
	var z0 := 0.0
	var grid: Array[String] = []
	var fade_img: Image
	var fade_tex: ImageTexture
	var faded_cells: Dictionary = {} # Vector2i -> tingkat pudar 0..1
	var ghosts: Array[MeshInstance3D] = []

	func char_at(c: int, r: int) -> String:
		if r < 0 or r >= rows or c < 0 or c >= grid[r].length():
			return "#"
		return grid[r].substr(c, 1)


static func build_walls(root: Node3D, bm: BuiltMap, wall_h: float, accent: Color) -> void:
	bm.fade_img = Image.create(bm.cols, bm.rows, false, Image.FORMAT_RF)
	bm.fade_img.fill(Color.BLACK)
	bm.fade_tex = ImageTexture.create_from_image(bm.fade_img)
	var mats := Pal.build_wall_mats(accent, bm.fade_tex)
	var r0 := 0
	while r0 < bm.rows:
		var c0 := 0
		while c0 < bm.cols:
			var mesh := _wall_chunk(bm, c0, r0, wall_h)
			if mesh:
				var mi := MeshInstance3D.new()
				mi.mesh = mesh
				mi.material_override = mats[0]
				root.add_child(mi)
				var gh := MeshInstance3D.new()
				gh.mesh = mesh
				gh.material_override = mats[1]
				gh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				gh.visible = false
				root.add_child(gh)
				bm.ghosts.append(gh)
			c0 += CHUNK
		r0 += CHUNK


## Tiap sel '#': sisi atas + muka ke lantai; muka antar-dinding ikut dibuat tetapi hanya
## tampil (lewat shader) saat tetangganya sedang dipudarkan.
static func _wall_chunk(bm: BuiltMap, c0: int, r0: int, wall_h: float) -> ArrayMesh:
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var uvs := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	var s := bm.cell
	for r in range(r0, mini(r0 + CHUNK, bm.rows)):
		for c in range(c0, mini(c0 + CHUNK, bm.cols)):
			if bm.char_at(c, r) != "#":
				continue
			var x := bm.x0 + float(c) * s
			var z := bm.z0 + float(r) * s
			var id := Vector2(float(c) + 0.25, float(r) + 0.25)
			var flags := 0
			for f in 4:
				var d: Vector2i = [Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1)][f]
				var outside := c + d.x < 0 or r + d.y < 0 or c + d.x >= bm.cols or r + d.y >= bm.rows
				var open := outside or bm.char_at(c + d.x, r + d.y) != "#"
				if open:
					flags |= 1 << f
				var n := Vector3(d.x, 0, d.y)
				var t := Vector3(-d.y, 0, d.x) # arah kanan bila dilihat dari luar
				var mid := Vector3(x + s * 0.5, 0, z + s * 0.5) + n * s * 0.5
				var a := mid - t * s * 0.5
				var b := mid + t * s * 0.5
				var h := absi(c * 37 + r * 61 + f * 17) % 23
				var variant := 1 if h == 3 else (2 if h == 9 else (3 if h == 15 else 0))
				var u0 := (float(variant) + 0.008) * 0.25
				var u1 := (float(variant) + 0.992) * 0.25
				var base := verts.size()
				verts.append_array([a + Vector3(0, wall_h, 0), b + Vector3(0, wall_h, 0), b, a])
				norms.append_array([n, n, n, n])
				uvs.append_array([Vector2(u0, 0.004), Vector2(u1, 0.004), Vector2(u1, 0.996), Vector2(u0, 0.996)])
				uv2.append_array([id, id, id, id])
				var inner := 0.0 if open else 1.0
				cols.append_array([Color(inner, 0, 0, 1), Color(inner, 0, 0, 1), Color(inner, 0, 0, 0), Color(inner, 0, 0, 0)])
				_wind(idx, verts, n, base)
			var tb := verts.size()
			verts.append_array([Vector3(x, wall_h, z), Vector3(x + s, wall_h, z), Vector3(x + s, wall_h, z + s), Vector3(x, wall_h, z + s)])
			norms.append_array([Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP])
			uvs.append_array([Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)])
			uv2.append_array([id, id, id, id])
			var fc := Color(0, 1, float(flags) / 15.0, 1)
			cols.append_array([fc, fc, fc, fc])
			_wind(idx, verts, Vector3.UP, tb)
	if verts.is_empty():
		return null
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


static func _wind(idx: PackedInt32Array, verts: PackedVector3Array, n: Vector3, b: int) -> void:
	if (verts[b + 1] - verts[b]).cross(verts[b + 2] - verts[b]).dot(n) > 0.0:
		idx.append_array([b, b + 2, b + 1, b, b + 3, b + 2])
	else:
		idx.append_array([b, b + 1, b + 2, b, b + 2, b + 3])
