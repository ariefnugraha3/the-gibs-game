class_name GameGeo
extends RefCounted

## Resep geometri: parameter + transformasi, mesh dibangun saat dipakai dan dibagi
## antar pemakai yang resepnya sama.

const Kit = preload("res://src/game/engine/kit.gd")

static var _mesh_cache: Dictionary = {}
static var _arr_cache: Dictionary = {}

var type := ""
var p: Array = []
var xf := Transform3D.IDENTITY
var attrs := {}
var index = null
var _own: Array = []
var _mesh: Mesh


static func _make(t: String, params: Array) -> GameGeo:
	var g := GameGeo.new()
	g.type = t
	g.p = params
	return g


static func box(w = 1.0, h = 1.0, d = 1.0, _a = 1, _b = 1, _c = 1) -> GameGeo: return _make("box", [w, h, d])
static func cylinder(rt = 1.0, rb = 1.0, h = 1.0, seg = 8.0, _hs = 1.0, open = false, t0 = 0.0, tl = TAU) -> GameGeo: return _make("cylinder", [rt, rb, h, seg, open, t0, tl])
static func cone(r = 1.0, h = 1.0, seg = 8.0, _hs = 1.0, open = false, t0 = 0.0, tl = TAU) -> GameGeo: return _make("cone", [0.0, r, h, seg, open, t0, tl])
static func sphere(r = 1.0, ws = 8.0, hs = 6.0, p0 = 0.0, pl = TAU, t0 = 0.0, tl = PI) -> GameGeo: return _make("sphere", [r, ws, hs, p0, pl, t0, tl])
static func plane(w = 1.0, h = 1.0, sx = 1.0, sy = 1.0) -> GameGeo: return _make("plane", [w, h, sx, sy])
static func ring(ri = 0.5, ro = 1.0, seg = 8.0, ps = 1.0, t0 = 0.0, tl = TAU) -> GameGeo: return _make("ring", [ri, ro, seg, ps, t0, tl])
static func circle(r = 1.0, seg = 8.0, t0 = 0.0, tl = TAU) -> GameGeo: return _make("ring", [0.0, r, seg, 1.0, t0, tl])
static func torus(r = 1.0, tube = 0.4, rs = 8.0, ts = 6.0, arc = TAU) -> GameGeo: return _make("torus", [r, tube, rs, ts, arc])
static func icosahedron(r = 1.0, detail = 0.0) -> GameGeo: return _make("icosahedron", [r, detail])
static func dodecahedron(r = 1.0, detail = 0.0) -> GameGeo: return _make("dodecahedron", [r, detail])
static func octahedron(r = 1.0, detail = 0.0) -> GameGeo: return _make("octahedron", [r, detail])
static func buffer() -> GameGeo: return _make("buffer", [])


static func shape(s, _seg = null) -> GameGeo:
	var g := _make("shape", [])
	g._own = _poly_arrays(s.pts, 0.0)
	return g


static func extrude(s, o = {}) -> GameGeo:
	var g := _make("extrude", [])
	g._own = _poly_arrays(s.pts, float(Kit.nn(o.get("depth"), 1.0)))
	return g


## Mesh yang sudah jadi (hasil PropFactory) dipakai apa adanya.
static func ready(m: Mesh) -> GameGeo:
	var g := _make("ready", [])
	g._mesh = m
	return g


static func _mesh_arrays(m: Mesh) -> Array:
	var id := m.get_instance_id()
	if _arr_cache.has(id):
		return _arr_cache[id]
	if m.get_surface_count() == 0:
		return []
	var a := m.surface_get_arrays(0)
	var n: int = a[Mesh.ARRAY_VERTEX].size()
	if a[Mesh.ARRAY_COLOR] == null:
		var c := PackedColorArray()
		c.resize(n)
		c.fill(Color.WHITE)
		a[Mesh.ARRAY_COLOR] = c
	if a[Mesh.ARRAY_INDEX] == null:
		var ix := PackedInt32Array()
		ix.resize(n)
		for i in n:
			ix[i] = i
		a[Mesh.ARRAY_INDEX] = ix
	_arr_cache[id] = a
	return a


static func attr(arr, n = 3.0) -> Dictionary:
	return {array = arr, itemSize = n, count = arr.size() / float(n), needsUpdate = false}


func set_attribute(n: String, a) -> GameGeo:
	attrs[n] = a
	_own = []
	return self


func set_index(i) -> GameGeo:
	index = i.array if i is Dictionary else i
	_own = []
	return self


func compute_vertex_normals() -> GameGeo: return self
func compute_bounding_sphere() -> void: pass
func compute_bounding_box() -> void: pass
func dispose() -> void: pass


func clone_self() -> GameGeo:
	var g := _make(type, p)
	g.xf = xf
	g.attrs = attrs
	g.index = index
	g._own = _own
	g._mesh = _mesh
	return g


func rotate_x(a: float) -> GameGeo:
	xf = Transform3D(Basis(Vector3.RIGHT, a), Vector3.ZERO) * xf
	return self


func rotate_y(a: float) -> GameGeo:
	xf = Transform3D(Basis(Vector3.UP, a), Vector3.ZERO) * xf
	return self


func rotate_z(a: float) -> GameGeo:
	xf = Transform3D(Basis(Vector3.BACK, a), Vector3.ZERO) * xf
	return self


func translate(x, y = 0.0, z = 0.0) -> GameGeo:
	xf = Transform3D(Basis(), x if x is Vector3 else Vector3(x, y, z)) * xf
	return self


func scale(x: float, y: float, z: float) -> GameGeo:
	xf = Transform3D(Basis.from_scale(Vector3(x, y, z)), Vector3.ZERO) * xf
	return self


func apply_matrix4(m: Transform3D) -> GameGeo:
	xf = m * xf
	return self


func _key(tex: bool) -> String:
	var k := type
	for v in p:
		k += "|%.3f" % float(v)
	if tex:
		k += "|t"
	if xf != Transform3D.IDENTITY:
		k += str(xf)
	return k


func _shared() -> bool:
	return _mesh == null and type != "buffer" and type != "shape" and type != "extrude"


## Setengah ukuran [x, y, z] sebelum transformasi, untuk menghitung puncak prop.
func half_dims() -> Array:
	match type:
		"box": return [p[0] / 2.0, p[1] / 2.0, p[2] / 2.0]
		"cylinder", "cone":
			var r := maxf(p[0], p[1])
			return [r, p[2] / 2.0, r]
		"sphere", "icosahedron", "dodecahedron", "octahedron": return [p[0], p[0], p[0]]
		"plane": return [p[0] / 2.0, p[1] / 2.0, 0.0]
		"ring": return [p[1], 0.0, p[1]]
	return [0.0, 0.0, 0.0]


func get_mesh(tex: bool) -> Mesh:
	if _mesh and xf == Transform3D.IDENTITY:
		return _mesh
	if not _shared():
		return _to_mesh(arrays(tex))
	var k := _key(tex)
	if not _mesh_cache.has(k):
		_mesh_cache[k] = _to_mesh(arrays(tex))
	return _mesh_cache[k]


static func _to_mesh(a: Array) -> ArrayMesh:
	var m := ArrayMesh.new()
	if a.is_empty() or (a[Mesh.ARRAY_VERTEX] as PackedVector3Array).is_empty():
		return m
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	return m


func line_mesh() -> ArrayMesh:
	var m := ArrayMesh.new()
	var v := _attr_vecs("position")
	if v.is_empty():
		return m
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = xf * v
	m.add_surface_from_arrays(Mesh.PRIMITIVE_LINES, a)
	return m


## Larik permukaan (titik, normal, warna gradasi, uv, indeks) setelah transformasi resep.
func arrays(tex: bool) -> Array:
	var k := ""
	if _shared():
		k = _key(tex)
		if _arr_cache.has(k):
			return _arr_cache[k]
	var a := _mesh_arrays(_mesh) if _mesh else _raw(tex)
	if xf != Transform3D.IDENTITY and not a.is_empty():
		a = a.duplicate()
		a[Mesh.ARRAY_VERTEX] = xf * (a[Mesh.ARRAY_VERTEX] as PackedVector3Array)
		var nb := xf.basis.inverse().transposed()
		var ns: PackedVector3Array = Transform3D(nb, Vector3.ZERO) * (a[Mesh.ARRAY_NORMAL] as PackedVector3Array)
		if absf(nb.determinant() - 1.0) > 0.001:
			for i in ns.size():
				ns[i] = ns[i].normalized()
		a[Mesh.ARRAY_NORMAL] = ns
		if xf.basis.determinant() < 0.0:
			var ix: PackedInt32Array = a[Mesh.ARRAY_INDEX].duplicate()
			ix.reverse()
			a[Mesh.ARRAY_INDEX] = ix
	if k != "":
		_arr_cache[k] = a
	return a


static var _compat_checked := false
static var _is_compat := false


static func _gl_compat() -> bool:
	if not _compat_checked:
		_compat_checked = true
		_is_compat = RenderingServer.get_current_rendering_method() == "gl_compatibility"
	return _is_compat


func _raw(tex: bool) -> Array:
	var compat := _gl_compat()
	match type:
		"box":
			var sz := Vector3(maxf(absf(p[0]), 0.001), maxf(absf(p[1]), 0.001), maxf(absf(p[2]), 0.001))
			# Di WebGL 2 (gl_compatibility), kotak 12-segitiga menghemat ~3.7x segitiga dibanding bevel-box 44-segitiga.
			if not compat and not tex and minf(sz.x, minf(sz.y, sz.z)) >= 0.35:
				return ProceduralBuilder._get_bevel_box(sz).surface_get_arrays(0)
			return _box_arrays(sz)
		"cylinder", "cone":
			var cseg := maxi(3, int(p[3]))
			if compat and cseg > 8:
				cseg = 8
			return _cyl(p[0], p[1], p[2], cseg, true if p[4] else false, p[5], p[6])
		"sphere":
			var ws := maxi(3, int(p[1]))
			var hs := maxi(2, int(p[2]))
			if compat:
				ws = mini(ws, 8)
				hs = mini(hs, 5)
			return _sph(p[0], ws, hs, p[3], p[4], p[5], p[6])
		"plane": return _plane(p[0], p[1], maxi(1, int(p[2])), maxi(1, int(p[3])))
		"ring": return _ring(p[0], p[1], mini(maxi(3, int(p[2])), 16) if compat else maxi(3, int(p[2])), p[4], p[5])
		"torus":
			var rs := maxi(3, int(p[2]))
			var ts := maxi(3, int(p[3]))
			if compat:
				rs = mini(rs, 8)
				ts = mini(ts, 6)
			return _torus(p[0], p[1], rs, ts, p[4])
		"icosahedron", "dodecahedron", "octahedron": return _poly(type, p[0], int(p[1]))
		"buffer": return _buffer_arrays()
	return _own


class Acc:
	extends RefCounted
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var u := PackedVector2Array()
	var c := PackedColorArray()
	var i := PackedInt32Array()

	func add(q: Vector3, nn: Vector3, uv: Vector2, k: float = 1.0) -> int:
		v.append(q)
		n.append(nn)
		u.append(uv)
		c.append(Color(k, k, k, 1.0))
		return v.size() - 1

	# urutan a,b,c berlawanan jarum jam dari luar; Godot memakai arah sebaliknya
	func tri(a: int, b: int, d: int) -> void:
		i.append(a)
		i.append(d)
		i.append(b)

	func done() -> Array:
		var out := []
		out.resize(Mesh.ARRAY_MAX)
		out[Mesh.ARRAY_VERTEX] = v
		out[Mesh.ARRAY_NORMAL] = n
		out[Mesh.ARRAY_TEX_UV] = u
		out[Mesh.ARRAY_COLOR] = c
		out[Mesh.ARRAY_INDEX] = i
		return out


static func _box_arrays(s: Vector3) -> Array:
	var a := Acc.new()
	var h := s * 0.5
	for f in [[Vector3.RIGHT, Vector3(0, 0, -1), Vector3.UP], [Vector3.LEFT, Vector3(0, 0, 1), Vector3.UP], [Vector3.UP, Vector3.RIGHT, Vector3(0, 0, -1)], [Vector3.DOWN, Vector3.RIGHT, Vector3(0, 0, 1)], [Vector3(0, 0, 1), Vector3.RIGHT, Vector3.UP], [Vector3(0, 0, -1), Vector3.LEFT, Vector3.UP]]:
		var n: Vector3 = f[0]
		var u: Vector3 = f[1]
		var v: Vector3 = f[2]
		var b := a.v.size()
		for q in [[-1, 1, 0, 0], [1, 1, 1, 0], [-1, -1, 0, 1], [1, -1, 1, 1]]:
			a.add((n + u * q[0] + v * q[1]) * h, n, Vector2(q[2], q[3]))
		a.tri(b, b + 2, b + 1)
		a.tri(b + 2, b + 3, b + 1)
	return a.done()


static func _cyl(rt: float, rb: float, h: float, seg: int, open: bool, t0: float, tl: float) -> Array:
	var a := Acc.new()
	var slope := (rb - rt) / h if h != 0.0 else 0.0
	var full := tl >= TAU - 0.001
	var low := 0.62 if h > 2.0 else 0.82
	for i in seg + 1:
		var th := t0 + tl * i / seg
		var d := Vector3(sin(th), 0, cos(th))
		var n := Vector3(d.x, slope, d.z).normalized()
		a.add(d * rt + Vector3(0, h * 0.5, 0), n, Vector2(float(i) / seg, 0))
		a.add(d * rb - Vector3(0, h * 0.5, 0), n, Vector2(float(i) / seg, 1), low)
	for i in seg:
		var k := i * 2
		if rt > 0.0:
			a.tri(k, k + 1, k + 2)
		if rb > 0.0:
			a.tri(k + 1, k + 3, k + 2)
	if not open:
		for side in [1.0, -1.0]:
			var r: float = rt if side > 0.0 else rb
			if r <= 0.0:
				continue
			var nn := Vector3(0, side, 0)
			var kk: float = 1.0 if side > 0.0 else low
			var c := a.add(nn * h * 0.5, nn, Vector2(0.5, 0.5), kk)
			for i in seg + 1:
				var th := t0 + tl * i / seg
				a.add(Vector3(sin(th) * r, side * h * 0.5, cos(th) * r), nn, Vector2(sin(th) * 0.5 + 0.5, cos(th) * 0.5 + 0.5), kk)
			for i in seg:
				if side > 0.0:
					a.tri(c, c + 1 + i, c + 2 + i)
				else:
					a.tri(c, c + 2 + i, c + 1 + i)
	if not full:
		pass
	return a.done()


static func _sph(r: float, ws: int, hs: int, p0: float, pl: float, t0: float, tl: float) -> Array:
	var a := Acc.new()
	for iy in hs + 1:
		var v := float(iy) / hs
		var th := t0 + v * tl
		for ix in ws + 1:
			var u := float(ix) / ws
			var ph := p0 + u * pl
			var n := Vector3(-cos(ph) * sin(th), cos(th), sin(ph) * sin(th))
			a.add(n * r, n, Vector2(u, v), lerpf(0.55, 1.0, smoothstep(-0.9, 0.4, n.y)))
	for iy in hs:
		for ix in ws:
			var q := iy * (ws + 1) + ix
			var b := q + ws + 1
			if iy != 0 or t0 > 0.0:
				a.tri(q + 1, q, b + 1)
			if iy != hs - 1 or t0 + tl < PI:
				a.tri(q, b, b + 1)
	return a.done()


static func _plane(w: float, h: float, sx: int, sy: int) -> Array:
	var a := Acc.new()
	for iy in sy + 1:
		for ix in sx + 1:
			a.add(Vector3((float(ix) / sx - 0.5) * w, (0.5 - float(iy) / sy) * h, 0), Vector3.BACK, Vector2(float(ix) / sx, float(iy) / sy))
	for iy in sy:
		for ix in sx:
			var q := iy * (sx + 1) + ix
			var b := q + sx + 1
			a.tri(q, b, q + 1)
			a.tri(b, b + 1, q + 1)
	return a.done()


static func _ring(ri: float, ro: float, seg: int, t0: float, tl: float) -> Array:
	var a := Acc.new()
	for i in seg + 1:
		var th := t0 + tl * i / seg
		var d := Vector3(cos(th), sin(th), 0)
		a.add(d * ri, Vector3.BACK, Vector2(d.x * ri / ro, d.y * ri / ro) * 0.5 + Vector2(0.5, 0.5))
		a.add(d * ro, Vector3.BACK, Vector2(d.x, d.y) * 0.5 + Vector2(0.5, 0.5))
	for i in seg:
		var k := i * 2
		if ri > 0.0:
			a.tri(k, k + 1, k + 2)
		a.tri(k + 1, k + 3, k + 2)
	return a.done()


static func _torus(r: float, tube: float, rs: int, ts: int, arc: float) -> Array:
	var a := Acc.new()
	for j in rs + 1:
		for i in ts + 1:
			var u := float(i) / ts * arc
			var v := float(j) / rs * TAU
			var q := Vector3((r + tube * cos(v)) * cos(u), (r + tube * cos(v)) * sin(u), tube * sin(v))
			a.add(q, (q - Vector3(r * cos(u), r * sin(u), 0)).normalized(), Vector2(float(i) / ts, float(j) / rs))
	for j in range(1, rs + 1):
		for i in range(1, ts + 1):
			var k0 := (ts + 1) * j + i - 1
			var k1 := (ts + 1) * (j - 1) + i - 1
			var k2 := (ts + 1) * (j - 1) + i
			var k3 := (ts + 1) * j + i
			a.tri(k0, k1, k3)
			a.tri(k1, k2, k3)
	return a.done()


static func _poly(kind: String, r: float, detail: int) -> Array:
	var vs: Array = []
	var ix: Array = []
	var t := (1.0 + sqrt(5.0)) / 2.0
	match kind:
		"icosahedron":
			vs = [-1, t, 0, 1, t, 0, -1, -t, 0, 1, -t, 0, 0, -1, t, 0, 1, t, 0, -1, -t, 0, 1, -t, t, 0, -1, t, 0, 1, -t, 0, -1, -t, 0, 1]
			ix = [0, 11, 5, 0, 5, 1, 0, 1, 7, 0, 7, 10, 0, 10, 11, 1, 5, 9, 5, 11, 4, 11, 10, 2, 10, 7, 6, 7, 1, 8, 3, 9, 4, 3, 4, 2, 3, 2, 6, 3, 6, 8, 3, 8, 9, 4, 9, 5, 2, 4, 11, 6, 2, 10, 8, 6, 7, 9, 8, 1]
		"octahedron":
			vs = [1, 0, 0, -1, 0, 0, 0, 1, 0, 0, -1, 0, 0, 0, 1, 0, 0, -1]
			ix = [0, 2, 4, 0, 4, 3, 0, 3, 5, 0, 5, 2, 1, 2, 5, 1, 5, 3, 1, 3, 4, 1, 4, 2]
		_:
			var q := 1.0 / t
			vs = [-1, -1, -1, -1, -1, 1, -1, 1, -1, -1, 1, 1, 1, -1, -1, 1, -1, 1, 1, 1, -1, 1, 1, 1, 0, -q, -t, 0, -q, t, 0, q, -t, 0, q, t, -q, -t, 0, -q, t, 0, q, -t, 0, q, t, 0, -t, 0, -q, t, 0, -q, -t, 0, q, t, 0, q]
			ix = [3, 11, 7, 3, 7, 15, 3, 15, 13, 7, 19, 17, 7, 17, 6, 7, 6, 15, 17, 4, 8, 17, 8, 10, 17, 10, 6, 8, 0, 16, 8, 16, 2, 8, 2, 10, 0, 12, 1, 0, 1, 18, 0, 18, 16, 6, 10, 2, 6, 2, 13, 6, 13, 15, 2, 16, 18, 2, 18, 3, 2, 3, 13, 18, 1, 9, 18, 9, 11, 18, 11, 3, 4, 14, 12, 4, 12, 0, 4, 0, 8, 11, 9, 5, 11, 5, 19, 11, 19, 7, 19, 5, 14, 19, 14, 4, 19, 4, 17, 1, 12, 14, 1, 14, 5, 1, 5, 9]
	var tris: Array = []
	for i in range(0, ix.size(), 3):
		var tri := []
		for k in 3:
			var o: int = ix[i + k] * 3
			tri.append(Vector3(vs[o], vs[o + 1], vs[o + 2]).normalized())
		tris.append(tri)
	for _d in detail:
		var nxt := []
		for q in tris:
			var ab: Vector3 = (q[0] + q[1]).normalized()
			var bc: Vector3 = (q[1] + q[2]).normalized()
			var ca: Vector3 = (q[2] + q[0]).normalized()
			nxt.append_array([[q[0], ab, ca], [ab, q[1], bc], [ca, bc, q[2]], [ab, bc, ca]])
		tris = nxt
	var a := Acc.new()
	for q in tris:
		var n: Vector3 = (q[1] - q[0]).cross(q[2] - q[0]).normalized()
		var b := a.v.size()
		for k in 3:
			a.add(q[k] * r, n if detail == 0 else q[k], Vector2.ZERO, lerpf(0.55, 1.0, smoothstep(-0.9, 0.4, n.y)))
		a.tri(b, b + 1, b + 2)
	return a.done()


static func _poly_arrays(pts: Array, depth: float) -> Array:
	var poly := PackedVector2Array(pts)
	if poly.size() > 1 and poly[0].is_equal_approx(poly[poly.size() - 1]):
		poly.remove_at(poly.size() - 1)
	if Geometry2D.is_polygon_clockwise(poly):
		poly.reverse()
	var ix := Geometry2D.triangulate_polygon(poly)
	var a := Acc.new()
	for side in ([1.0] if depth <= 0.0 else [1.0, -1.0]):
		var b := a.v.size()
		var n := Vector3(0, 0, side)
		for q in poly:
			a.add(Vector3(q.x, q.y, depth if side > 0.0 else 0.0), n, q)
		for i in range(0, ix.size(), 3):
			var o := [b + ix[i], b + ix[i + 1], b + ix[i + 2]]
			var ccw := (poly[ix[i + 1]] - poly[ix[i]]).cross(poly[ix[i + 2]] - poly[ix[i]]) > 0.0
			if ccw == (side > 0.0):
				a.tri(o[0], o[1], o[2])
			else:
				a.tri(o[0], o[2], o[1])
	if depth > 0.0:
		for i in poly.size():
			var u := poly[i]
			var v := poly[(i + 1) % poly.size()]
			var e := (v - u).normalized()
			var n := Vector3(e.y, -e.x, 0)
			var b := a.v.size()
			for q in [[u, 0.0], [v, 0.0], [v, depth], [u, depth]]:
				a.add(Vector3(q[0].x, q[0].y, q[1]), n, Vector2.ZERO)
			a.tri(b, b + 1, b + 2)
			a.tri(b, b + 2, b + 3)
	return a.done()


func _attr_vecs(n: String) -> PackedVector3Array:
	var out := PackedVector3Array()
	if attrs.has(n):
		var src = attrs[n].array
		out.resize(src.size() / 3)
		for i in out.size():
			out[i] = Vector3(src[i * 3], src[i * 3 + 1], src[i * 3 + 2])
	return out


func _buffer_arrays() -> Array:
	if not _own.is_empty():
		return _own
	var v := _attr_vecs("position")
	if v.is_empty():
		return []
	var ix := PackedInt32Array()
	var src: Array = Kit.list(index) if index != null else range(v.size())
	ix.resize(src.size())
	var n := PackedVector3Array()
	n.resize(v.size())
	for i in range(0, src.size(), 3):
		var a := int(src[i]); var b := int(src[i + 1]); var c := int(src[i + 2])
		ix[i] = a
		ix[i + 1] = c
		ix[i + 2] = b
		var f := (v[b] - v[a]).cross(v[c] - v[a])
		n[a] += f
		n[b] += f
		n[c] += f
	var cols := PackedColorArray()
	cols.resize(v.size())
	cols.fill(Color.WHITE)
	for i in n.size():
		n[i] = n[i].normalized()
	var uv := PackedVector2Array()
	uv.resize(v.size())
	if attrs.has("uv"):
		var us = attrs.uv.array
		for i in v.size():
			uv[i] = Vector2(us[i * 2], us[i * 2 + 1])
	_own = []
	_own.resize(Mesh.ARRAY_MAX)
	_own[Mesh.ARRAY_VERTEX] = v
	_own[Mesh.ARRAY_NORMAL] = n
	_own[Mesh.ARRAY_TEX_UV] = uv
	_own[Mesh.ARRAY_COLOR] = cols
	_own[Mesh.ARRAY_INDEX] = ix
	return _own
