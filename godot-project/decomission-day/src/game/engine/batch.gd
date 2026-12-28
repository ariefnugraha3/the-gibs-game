extends RefCounted

## Pelebur dekor statis: semua warna polos jadi satu mesh padat + satu mesh menyala per
## potongan peta, material bertekstur dilebur per material. Bagian yang bergerak,
## tembus pandang, atau berupa lampu dibiarkan berdiri sendiri.

const Flora = preload("res://src/game/engine/flora.gd")
const Ground = preload("res://src/game/engine/ground.gd")
const Grp = preload("res://src/game/engine/grp.gd")
const Msh = preload("res://src/game/engine/msh.gd")
const Mtl = preload("res://src/game/engine/mtl.gd")
const N3 = preload("res://src/game/engine/n3.gd")
const Walls = preload("res://src/game/engine/walls.gd")

const CHUNK := 240.0
const GLOW_MIN := 0.3


class Pile:
	extends RefCounted
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var c := PackedColorArray()
	var u := PackedVector2Array()
	var i := PackedInt32Array()
	var parts := {} # Mtl -> [[awal, jumlah], ...] pada larik indeks

	func mesh() -> ArrayMesh:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_NORMAL] = n
		a[Mesh.ARRAY_COLOR] = c
		a[Mesh.ARRAY_TEX_UV] = u
		a[Mesh.ARRAY_INDEX] = i
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		return m


static func can_merge(o) -> bool:
	return o is Msh and o.geometry != null and o.material != null and not o.material.is_clear() and o.material.blending != Mtl.ADDITIVE


static func _push(pile: Pile, o: Msh, xf: Transform3D, m: Mtl):
	var a: Array = o.geometry.arrays(m.textured)
	if a.is_empty():
		return
	var sv: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var base := pile.v.size()
	pile.v.append_array(xf * sv)
	var nb := Transform3D(xf.basis.inverse().transposed(), Vector3.ZERO)
	pile.n.append_array(nb * (a[Mesh.ARRAY_NORMAL] as PackedVector3Array))
	if m.textured:
		pile.c.append_array(a[Mesh.ARRAY_COLOR])
		var uv = a[Mesh.ARRAY_TEX_UV]
		if uv is PackedVector2Array and uv.size() == sv.size():
			pile.u.append_array(uv)
		else:
			var z := PackedVector2Array()
			z.resize(sv.size())
			pile.u.append_array(z)
	else:
		var glow := is_glow(m)
		var col := PackedColorArray()
		col.resize(sv.size())
		if glow:
			col.fill(glow_color(m))
		else:
			var sc: PackedColorArray = a[Mesh.ARRAY_COLOR]
			var al := m.color
			var last := -1.0
			var cc := al
			for k in sv.size():
				var s := sc[k].r
				if s != last:
					last = s
					var q := pow(s, 0.4545)
					cc = Color(al.r * q, al.g * q, al.b * q, 1.0)
				col[k] = cc
		pile.c.append_array(col)
		var uv := PackedVector2Array()
		uv.resize(sv.size())
		uv.fill(Vector2(clampf(m.roughness, 0.05, 1.0), clampf(m.metalness, 0.0, 1.0) * 0.6))
		pile.u.append_array(uv)
	var si: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var st := pile.i.size()
	pile.i.resize(st + si.size())
	if xf.basis.determinant() < 0.0:
		for k in si.size():
			pile.i[st + k] = si[si.size() - 1 - k] + base
	else:
		for k in si.size():
			pile.i[st + k] = si[k] + base
	if not pile.parts.has(m):
		pile.parts[m] = []
	pile.parts[m].append([st, si.size()])


static func is_glow(m: Mtl) -> bool:
	return m.kind == "basic" or m.glow_energy() >= GLOW_MIN


static func glow_color(m: Mtl) -> Color:
	if m.kind == "basic":
		return Color(m.color.r, m.color.g, m.color.b, 0.3 if m.toneMapped else 0.36)
	var e := m.emissive
	var k := m.emissiveIntensity * Mtl.GLOW
	return Color(maxf(m.color.r * 0.6, e.r), maxf(m.color.g * 0.6, e.g), maxf(m.color.b * 0.6, e.b), clampf(k / 4.0, 0.0, 1.0))


static func _bucket(m: Mtl, cast: bool, cx: int, cz: int) -> String:
	if m.textured:
		return "%d|%d|%d|%d" % [m.gd.get_instance_id(), int(cast), cx, cz]
	return "%s|%d|%d|%d" % ["g" if is_glow(m) else ("d" if m.side == 2.0 else "s"), int(cast), cx, cz]


static func _collect(o: Node3D, xf: Transform3D, piles: Dictionary, loose: Array, chunked: bool):
	if o is Flora:
		loose.append([o, xf])
		return
	if o is Msh and o.material != null and o.material.user_data.has("drop"):
		return
	if can_merge(o) and o.visible and Walls.is_wall(o):
		var w := Vector2i(floori(xf.origin.x / 480.0), floori(xf.origin.z / 480.0)) if chunked else Vector2i.ZERO
		var fk := "w|%d|%d" % [w.x, w.y]
		if not piles.has(fk):
			piles[fk] = {walls = []}
		piles[fk].walls.append([xf, o])
	elif can_merge(o) and o.visible:
		var cx := 0
		var cz := 0
		if chunked:
			cx = floori(xf.origin.x / CHUNK)
			cz = floori(xf.origin.z / CHUNK)
		var land := Ground.pick(o, xf)
		var m: Mtl = land if land else o.material
		var cast: bool = o.cast_shadow != 0 and not is_glow(m)
		var k := _bucket(m, cast, cx, cz)
		if not piles.has(k):
			piles[k] = {pile = Pile.new(), mat = m, cast = cast}
		_push(piles[k].pile, o, xf, m)
	elif not o is Grp:
		loose.append([o, xf])
		return
	for c in o.get_children():
		if c is Node3D:
			_collect(c, xf * c.transform, piles, loose, chunked)


static var _baked: Dictionary = {}


static func baked_mtl(id: int) -> Mtl:
	if not _baked.has(id):
		var m := Mtl.new()
		m.kind = "baked"
		m.gd = Pal.baked_mat(id)
		_baked[id] = m
	return _baked[id]


static func _emit(piles: Dictionary, parent: Node3D) -> Array:
	var out := []
	for k in piles:
		var e: Dictionary = piles[k]
		if e.has("walls"):
			out.append(Walls.emit(e.walls, parent))
			continue
		var pile: Pile = e.pile
		if pile.v.is_empty():
			continue
		var n := Msh.new()
		n.mesh = pile.mesh()
		if e.mat.textured:
			n.material = e.mat
		else:
			n.material = baked_mtl(2 if k.begins_with("g") else 0)
			for m in pile.parts:
				m.baked_in.append([n, pile.parts[m]])
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if e.cast else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(n)
		if Ground.moving and e.mat.name.begins_with("tanah-"):
			Ground.track(n)
		out.append(n)
	return out


static func add_merged_static(parent, objects) -> Array:
	if objects == null or objects.is_empty():
		return []
	var piles := {}
	var loose := []
	var inv: Transform3D = N3.world(parent).affine_inverse()
	for o in objects:
		_collect(o, inv * N3.world(o), piles, loose, true)
	var out := _emit(piles, parent)
	for e in loose:
		N3.adopt(parent, e[0])
		e[0].transform = e[1]
		out.append(e[0])
	for o in objects:
		if is_instance_valid(o) and o.get_parent() == null:
			o.free()
	return out


static func add_merged_static_shadow_aware(parent, objects) -> Array:
	return add_merged_static(parent, objects)


static func merge_object_in_place(obj):
	if obj == null or not obj is Node3D:
		return obj
	var piles := {}
	var loose := []
	var kids: Array = obj.get_children()
	for c in kids:
		if c is Node3D:
			_collect(c, c.transform, piles, loose, false)
	if piles.is_empty():
		return obj
	for e in loose:
		N3.adopt(obj, e[0])
		e[0].transform = e[1]
	for c in kids:
		if c is Node3D and not loose.any(func(e): return e[0] == c):
			obj.remove_child(c)
			c.queue_free()
	_emit(piles, obj)
	return obj


static func material_key(m) -> String:
	return str(m.get_instance_id()) if m else ""


## Material yang sudah dilebur ternyata diubah: segitiganya dipindah ke mesh sendiri.
static func release(m: Mtl):
	var recs := m.baked_in
	m.baked_in = []
	for r in recs:
		var n = r[0]
		if not is_instance_valid(n) or n.mesh == null or n.mesh.get_surface_count() == 0:
			continue
		var a: Array = n.mesh.surface_get_arrays(0)
		var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var remap := {}
		var v := PackedVector3Array()
		var nn := PackedVector3Array()
		var ii := PackedInt32Array()
		for span in r[1]:
			for k in range(span[0], span[0] + span[1]):
				var q := ix[k]
				if not remap.has(q):
					remap[q] = v.size()
					v.append(a[Mesh.ARRAY_VERTEX][q])
					nn.append(a[Mesh.ARRAY_NORMAL][q])
				ii.append(remap[q])
				ix[k] = ix[span[0]]
		var keep := a.duplicate()
		keep[Mesh.ARRAY_INDEX] = ix
		var old := ArrayMesh.new()
		old.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, keep)
		n.mesh = old
		var b := []
		b.resize(Mesh.ARRAY_MAX)
		var wc := PackedColorArray()
		wc.resize(v.size())
		wc.fill(Color.WHITE)
		b[Mesh.ARRAY_VERTEX] = v
		b[Mesh.ARRAY_NORMAL] = nn
		b[Mesh.ARRAY_COLOR] = wc
		b[Mesh.ARRAY_INDEX] = ii
		var am := ArrayMesh.new()
		am.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b)
		var s := Msh.new()
		s.mesh = am
		s.material = m
		s.transform = n.transform
		s.cast_shadow = n.cast_shadow
		if n.get_parent():
			n.get_parent().add_child(s)
