class_name MeshKit
extends RefCounted

## Pembentuk mesh prosedural di atas primitif kotak/silinder: hull (loft penampang
## bertakik), prism (siluet diekstrusi dengan bevel), lathe (bubut), tube, dan limb.
## Normal dihaluskan sampai batas lipatan sehingga pelat tetap tegas dan lekuk tetap mulus.



static var _compat_checked := false
static var _is_compat := false


static func _gl_compat() -> bool:
	if not _compat_checked:
		_compat_checked = true
		_is_compat = RenderingServer.get_current_rendering_method() == "gl_compatibility"
	return _is_compat


static func _tri(out: PackedVector3Array, a: Vector3, b: Vector3, c: Vector3, hint: Vector3) -> void:
	var n := (a - c).cross(a - b)
	if n.length_squared() < 1e-10:
		return
	if n.dot(hint) < 0.0:
		out.append_array([a, c, b])
	else:
		out.append_array([a, b, c])


static func _quad(out: PackedVector3Array, a: Vector3, b: Vector3, c: Vector3, d: Vector3, hint: Vector3) -> void:
	_tri(out, a, b, c, hint)
	_tri(out, a, c, d, hint)


static func _finish(t: PackedVector3Array, crease: float) -> ArrayMesh:
	var nf := t.size() / 3
	var fn := PackedVector3Array(); fn.resize(nf)
	var at: Dictionary = {}
	var keys: Array = []; keys.resize(t.size())
	for f in nf:
		fn[f] = (t[f * 3] - t[f * 3 + 2]).cross(t[f * 3] - t[f * 3 + 1])
		for k in 3:
			var key := Vector3i((t[f * 3 + k] * 500.0).round())
			keys[f * 3 + k] = key
			if not at.has(key):
				at[key] = PackedInt32Array()
			at[key].append(f)
	var lim := cos(deg_to_rad(crease))
	var verts := PackedVector3Array(); var norms := PackedVector3Array(); var cols := PackedColorArray()
	var idx := PackedInt32Array(); idx.resize(t.size())
	var seen: Dictionary = {}
	for i in t.size():
		var me := fn[i / 3].normalized()
		var n := Vector3.ZERO
		for f in at[keys[i]]:
			if fn[f].normalized().dot(me) >= lim:
				n += fn[f]
		n = n.normalized()
		var id := [keys[i], Vector3i((n * 60.0).round())]
		if not seen.has(id):
			seen[id] = verts.size()
			verts.append(t[i])
			norms.append(n)
			# ao semu: sisi menghadap bawah lebih gelap
			var k := lerpf(0.42, 1.0, smoothstep(-0.9, 0.55, n.y))
			cols.append(Color(k, k, k, 1.0))
		idx[i] = seen[id]
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_COLOR] = cols
	arr[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return m


static func place(g: Node3D, mesh: Mesh, mat: Material, pos: Vector3, rot: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot
	g.add_child(mi)
	return mi


static func _map(axis: String, a: float, b: float, t: float) -> Vector3:
	match axis:
		"x": return Vector3(t, a, b)
		"z": return Vector3(a, b, t)
	return Vector3(a, t, b)


## secs: [t, ha, hb, takik=0.3, oa=0, ob=0] sepanjang sumbu. y: a=x b=z | x: a=y b=z | z: a=x b=y
static func hull(g: Node3D, mat: Material, secs: Array, pos: Vector3 = Vector3.ZERO, rot: Vector3 = Vector3.ZERO, axis: String = "y", crease: float = 32.0) -> MeshInstance3D:
	var rings: Array = []
	var mids: Array[Vector3] = []
	for s: Array in secs:
		var ha: float = s[1]; var hb: float = s[2]
		var c: float = minf(ha, hb) * (float(s[3]) if s.size() > 3 else 0.3)
		var oa: float = float(s[4]) if s.size() > 4 else 0.0
		var ob: float = float(s[5]) if s.size() > 5 else 0.0
		var r := PackedVector3Array()
		for p: Vector2 in [Vector2(ha, -hb + c), Vector2(ha, hb - c), Vector2(ha - c, hb), Vector2(-ha + c, hb), Vector2(-ha, hb - c), Vector2(-ha, -hb + c), Vector2(-ha + c, -hb), Vector2(ha - c, -hb)]:
			r.append(_map(axis, p.x + oa, p.y + ob, s[0]))
		rings.append(r)
		mids.append(_map(axis, oa, ob, s[0]))
	var t := PackedVector3Array()
	for i in rings.size() - 1:
		var m := (mids[i] + mids[i + 1]) * 0.5
		for k in 8:
			var j := (k + 1) % 8
			var a: Vector3 = rings[i][k]; var b: Vector3 = rings[i][j]; var c: Vector3 = rings[i + 1][j]; var d: Vector3 = rings[i + 1][k]
			_quad(t, a, b, c, d, (a + b + c + d) * 0.25 - m)
	var dir := (mids[-1] - mids[0]).normalized()
	for k in range(1, 7):
		_tri(t, rings[0][0], rings[0][k], rings[0][k + 1], -dir)
		_tri(t, rings[-1][0], rings[-1][k], rings[-1][k + 1], dir)
	return place(g, _finish(t, crease), mat, pos, rot)


## Siluet 2D diekstrusi. axis z: (x,y) | x: (z,y) untuk profil samping | y: (x,z) untuk pelat atas
static func prism(g: Node3D, mat: Material, pts: Array, depth: float, pos: Vector3 = Vector3.ZERO, rot: Vector3 = Vector3.ZERO, bevel: float = 0.08, axis: String = "z") -> MeshInstance3D:
	var poly := PackedVector2Array(pts)
	if Geometry2D.is_polygon_clockwise(poly):
		poly.reverse()
	var n := poly.size()
	var en: Array[Vector2] = []
	for i in n:
		var e := (poly[(i + 1) % n] - poly[i]).normalized()
		en.append(Vector2(e.y, -e.x))
	var at := func(p: Vector2, w: float) -> Vector3:
		match axis:
			"x": return Vector3(w, p.y, p.x)
			"y": return Vector3(p.x, w, p.y)
		return Vector3(p.x, p.y, w)
	var h := depth * 0.5
	var t := PackedVector3Array()
	var up: Vector3 = at.call(Vector2.ZERO, 1.0)
	if _gl_compat() and bevel <= 0.25:
		for i in n:
			var j := (i + 1) % n
			var o: Vector3 = at.call(en[i], 0.0)
			_quad(t, at.call(poly[i], -h), at.call(poly[j], -h), at.call(poly[j], h), at.call(poly[i], h), o)
		var ti := Geometry2D.triangulate_polygon(poly)
		for i in range(0, ti.size(), 3):
			for s: float in [1.0, -1.0]:
				_tri(t, at.call(poly[ti[i]], h * s), at.call(poly[ti[i + 1]], h * s), at.call(poly[ti[i + 2]], h * s), up * s)
		return place(g, _finish(t, 20.0), mat, pos, rot)
	var inner := PackedVector2Array()
	for i in n:
		var m := (en[i] + en[(i + n - 1) % n]).normalized()
		inner.append(poly[i] - m * bevel / maxf(0.35, m.dot(en[i])))
	var hb := maxf(0.0, h - bevel)
	for i in n:
		var j := (i + 1) % n
		var o: Vector3 = at.call(en[i], 0.0)
		_quad(t, at.call(poly[i], -hb), at.call(poly[j], -hb), at.call(poly[j], hb), at.call(poly[i], hb), o)
		_quad(t, at.call(poly[i], hb), at.call(poly[j], hb), at.call(inner[j], h), at.call(inner[i], h), o + up)
		_quad(t, at.call(poly[i], -hb), at.call(poly[j], -hb), at.call(inner[j], -h), at.call(inner[i], -h), o - up)
	var ti := Geometry2D.triangulate_polygon(inner)
	for i in range(0, ti.size(), 3):
		for s: float in [1.0, -1.0]:
			_tri(t, at.call(inner[ti[i]], h * s), at.call(inner[ti[i + 1]], h * s), at.call(inner[ti[i + 2]], h * s), up * s)
	return place(g, _finish(t, 20.0), mat, pos, rot)


## prof: [r, y] dari bawah ke atas menyusuri kulit luar; r=0 menutup ujung
static func lathe(g: Node3D, mat: Material, prof: Array, seg: int = 12, pos: Vector3 = Vector3.ZERO, rot: Vector3 = Vector3.ZERO, crease: float = 50.0) -> MeshInstance3D:
	if _gl_compat() and seg > 7:
		seg = 7
	var t := PackedVector3Array()
	for i in prof.size() - 1:
		var r0: float = prof[i][0]; var y0: float = prof[i][1]; var r1: float = prof[i + 1][0]; var y1: float = prof[i + 1][1]
		for k in seg:
			var a0 := TAU * float(k) / seg; var a1 := TAU * float(k + 1) / seg
			var d0 := Vector3(cos(a0), 0, sin(a0)); var d1 := Vector3(cos(a1), 0, sin(a1))
			_quad(t, d0 * r0 + Vector3.UP * y0, d1 * r0 + Vector3.UP * y0, d1 * r1 + Vector3.UP * y1, d0 * r1 + Vector3.UP * y1,
				(d0 + d1) * 0.5 * (y1 - y0) + Vector3.UP * (r0 - r1))
	return place(g, _finish(t, crease), mat, pos, rot)


static func tube(g: Node3D, mat: Material, pts: Array, r: float, seg: int = 6) -> MeshInstance3D:
	var radii: Array = []
	for _p in pts:
		radii.append(r)
	return _sweep(g, mat, pts, radii, seg)


## Anggota badan meruncing dari a ke b dengan otot di sepertiga atas.
static func limb(g: Node3D, mat: Material, a: Vector3, b: Vector3, r0: float, r1: float, seg: int = 8) -> MeshInstance3D:
	return _sweep(g, mat, [a.lerp(b, -0.06), a.lerp(b, 0.06), a.lerp(b, 0.35), b], [r0 * 0.6, r0 * 0.96, r0 * 1.08, r1], seg)


static func _sweep(g: Node3D, mat: Material, pts: Array, radii: Array, seg: int) -> MeshInstance3D:
	var rings: Array = []
	for i in pts.size():
		var d: Vector3 = ((pts[mini(i + 1, pts.size() - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
		var u := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT).normalized()
		var v := u.cross(d)
		var ring := PackedVector3Array()
		for k in seg:
			var an := TAU * float(k) / seg
			ring.append((pts[i] as Vector3) + (u * cos(an) + v * sin(an)) * float(radii[i]))
		rings.append(ring)
	var t := PackedVector3Array()
	for i in pts.size() - 1:
		var m: Vector3 = ((pts[i] as Vector3) + (pts[i + 1] as Vector3)) * 0.5
		for k in seg:
			var j := (k + 1) % seg
			_quad(t, rings[i][k], rings[i][j], rings[i + 1][j], rings[i + 1][k], (rings[i][k] + rings[i][j]) * 0.25 + (rings[i + 1][k] + rings[i + 1][j]) * 0.25 - m)
	for k in range(1, seg - 1):
		_tri(t, rings[0][0], rings[0][k], rings[0][k + 1], (pts[0] as Vector3) - (pts[1] as Vector3))
		_tri(t, rings[-1][0], rings[-1][k], rings[-1][k + 1], (pts[-1] as Vector3) - (pts[-2] as Vector3))
	return place(g, _finish(t, 65.0), mat, Vector3.ZERO, Vector3.ZERO)


static func mir(pts: Array, s: float) -> Array:
	return pts.map(func(p: Vector2) -> Vector2: return Vector2(p.x * s, p.y))


## Tajuk dari kartu daun: normal bundar dari pusat, warna gelap di bawah/dalam.
static func foliage(g: Node3D, blobs: Array, cards: int, size: float, seed_val: int, tones: Array) -> MeshInstance3D:
	if _gl_compat() and cards > 8:
		cards = maxi(8, int(round(float(cards) * 0.55)))
	var rng := RandomNumberGenerator.new(); rng.seed = seed_val
	var mid := Vector3.ZERO; var lo := INF; var hi := -INF; var tot := 0.0
	for b in blobs:
		mid += (b[0] as Vector3) / float(blobs.size())
		lo = minf(lo, b[0].y - b[1]); hi = maxf(hi, b[0].y + b[1]); tot += float(b[1]) * float(b[1])
	var v := PackedVector3Array(); var n := PackedVector3Array(); var c := PackedColorArray()
	var uv := PackedVector2Array(); var ix := PackedInt32Array()
	for b in blobs:
		for _k in maxi(3, roundi(float(cards) * float(b[1]) * float(b[1]) / tot)):
			var y := rng.randf_range(-0.45, 1.0)
			var a := rng.randf() * TAU
			var h := sqrt(1.0 - y * y)
			var d := Vector3(cos(a) * h, y, sin(a) * h)
			var p: Vector3 = b[0] + d * Vector3(1, 0.84, 1) * float(b[1]) * rng.randf_range(0.72, 1.0)
			var nn := (d + Vector3(rng.randf_range(-0.6, 0.6), rng.randf_range(-0.1, 0.7), rng.randf_range(-0.6, 0.6))).normalized()
			var t := nn.cross(Vector3.UP if absf(nn.y) < 0.9 else Vector3.RIGHT).normalized().rotated(nn, rng.randf() * TAU)
			var u := nn.cross(t)
			var s := size * rng.randf_range(0.8, 1.2) * 0.5
			var q := Vector2(rng.randi() % 2, rng.randi() % 2) * 0.5
			var col: Color = tones[rng.randi() % tones.size()]
			var o := v.size()
			for e in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
				var pt: Vector3 = p + (t * e.x + u * e.y) * s
				var ao := lerpf(0.42, 1.12, clampf((pt.y - lo) / maxf(1.0, hi - lo), 0.0, 1.0))
				v.append(pt)
				n.append(((pt - mid).normalized() * 0.8 + d * 0.5 + Vector3(0, 0.25, 0)).normalized())
				c.append(Color(minf(1.0, col.r * ao), minf(1.0, col.g * ao), minf(1.0, col.b * ao), clampf((pt.y - lo) / 20.0, 0.1, 1.0)))
				uv.append(q + (e * 0.5 + Vector2(0.5, 0.5)) * 0.5)
			ix.append_array([o, o + 1, o + 2, o, o + 2, o + 3])
	return _cards(g, v, n, c, uv, ix, Pal.leaf_mat())


static func _cards(g: Node3D, v: PackedVector3Array, n: PackedVector3Array, c: PackedColorArray, uv: PackedVector2Array, ix: PackedInt32Array, mat: Material) -> MeshInstance3D:
	var arr := []; arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v; arr[Mesh.ARRAY_NORMAL] = n; arr[Mesh.ARRAY_COLOR] = c
	arr[Mesh.ARRAY_TEX_UV] = uv; arr[Mesh.ARRAY_INDEX] = ix
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	return place(g, m, mat, Vector3.ZERO, Vector3.ZERO)
