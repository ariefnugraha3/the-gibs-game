extends RefCounted

## Fungsi bantu untuk modul aturan game: semantik angka, larik, dan kamus yang sama
## dengan versi web supaya hasil hitungnya identik.

static var seeded := false
static var _seed := 0
static var clock_ms := -1.0
static var _timers: Array = []


static func seed_with(n: int):
	seeded = true
	_seed = n & 0xffffffff


static func rnd() -> float:
	if seeded:
		_seed = (_seed * 1664525 + 1013904223) & 0xffffffff
		return _seed / 4294967296.0
	return randf()


static func now() -> float:
	return clock_ms if clock_ms >= 0.0 else float(Time.get_ticks_msec())


static func hypot(a: float, b: float, c: float = 0.0) -> float:
	return sqrt(a * a + b * b + c * c)


static func hypot_of(l: Array) -> float:
	var s := 0.0
	for v in l:
		s += v * v
	return sqrt(s)


static func truthy(a) -> bool:
	if a:
		var t := typeof(a)
		if t == TYPE_FLOAT:
			return a == a
		return t != TYPE_OBJECT or is_instance_valid(a)
	if a == null:
		return false
	# kosong tapi tetap benar di aturan aslinya
	var t := typeof(a)
	return t == TYPE_DICTIONARY or t == TYPE_ARRAY or t == TYPE_VECTOR3 or t == TYPE_COLOR or t == TYPE_CALLABLE


static func or_(a, b):
	return a if truthy(a) else b


static func or_lazy(a, f: Callable):
	return a if truthy(a) else f.call()


static func nn(a, b):
	return b if a == null else a


static func g(o, k: String):
	if o is Dictionary or o is Object:
		return o.get(k)
	return null if o == null or k.length() > 1 else o[k]


static func at(a, i):
	if a == null or i == null:
		return null
	if a is Dictionary:
		return a[i] if a.has(i) else (a.get(float(i), a.get(s(i))) if i is float or i is int else null)
	if a is Object:
		return a.get(i)
	if i is String:
		return null
	var n := int(i)
	return a[n] if n >= 0 and n < a.size() and n == i else null


static func s(v) -> String:
	match typeof(v):
		TYPE_FLOAT:
			if v == floorf(v) and absf(v) < 1e15:
				return str(int(v))
			return str(v)
		TYPE_NIL: return "null"
	return str(v)


static func fixed(v, n: int = 0) -> String:
	return "%.*f" % [n, float(v)]


static func count(n, incl: bool = false) -> int:
	if n == null:
		return 0
	return maxi(0, floori(n) + 1 if incl else ceili(n))


static func merge(l: Array) -> Dictionary:
	var out := {}
	for d in l:
		if d is Dictionary:
			out.merge(d, true)
	return out


static func assign(dst, a = null, b = null, c = null):
	for src in [a, b, c]:
		if src is Dictionary:
			if dst is Dictionary:
				dst.merge(src, true)
			else:
				for k in src:
					dst.set(k, src[k])
	return dst


static func _i(x) -> int:
	if x is float and not is_finite(x):
		return 0
	if x == null:
		return 0
	var n := int(x) & 0xffffffff
	return n - 0x100000000 if n >= 0x80000000 else n


static func i32(x) -> float:
	return float(_i(x))


static func u32(x) -> float:
	return float(_i(x) & 0xffffffff)


static func trunc(x: float) -> float:
	return float(int(x))


static func bor(a, b) -> float: return float(_i(_i(a) | _i(b)))
static func band(a, b) -> float: return float(_i(_i(a) & _i(b)))
static func bxor(a, b) -> float: return float(_i(_i(a) ^ _i(b)))
static func shl(a, b) -> float: return float(_i(_i(a) << (int(b) & 31)))
static func shr(a, b) -> float:
	var n := _i(a)
	var k := int(b) & 31
	return float(n >> k) if n >= 0 else float(-((-n + (1 << k) - 1) >> k))
static func ushr(a, b) -> float: return float((_i(a) & 0xffffffff) >> (int(b) & 31))
static func imul(a, b) -> float: return float(_i((_i(a) * _i(b)) & 0xffffffff))


static func hex(c) -> Color:
	if c is Color:
		return c
	if c is String:
		return Color(c)
	if c == null:
		return Color.WHITE
	var n := int(c)
	return Color8((n >> 16) & 255, (n >> 8) & 255, n & 255)


static func get_hex(c) -> float:
	if not c is Color:
		return float(c) if is_num(c) else 0.0
	return float((c.r8 << 16) | (c.g8 << 8) | c.b8)


static func cmul(c: Color, k: float) -> Color:
	return Color(c.r * k, c.g * k, c.b * k, c.a)


static func get_hsl(c: Color, out = null) -> Dictionary:
	var mx := maxf(c.r, maxf(c.g, c.b))
	var mn := minf(c.r, minf(c.g, c.b))
	var l := (mx + mn) * 0.5
	var h := 0.0
	var sat := 0.0
	if mx != mn:
		var d := mx - mn
		sat = d / (mx + mn) if l <= 0.5 else d / (2.0 - mx - mn)
		if mx == c.r:
			h = (c.g - c.b) / d + (6.0 if c.g < c.b else 0.0)
		elif mx == c.g:
			h = (c.b - c.r) / d + 2.0
		else:
			h = (c.r - c.g) / d + 4.0
		h /= 6.0
	var res := {h = h, s = sat, l = l}
	if out is Dictionary:
		out.merge(res, true)
	return res


static func hsl(h: float, sat: float, l: float) -> Color:
	h = fposmod(h, 1.0)
	sat = clampf(sat, 0.0, 1.0)
	l = clampf(l, 0.0, 1.0)
	if sat == 0.0:
		return Color(l, l, l)
	var p := l * (1.0 + sat) if l <= 0.5 else l + sat - l * sat
	var q := 2.0 * l - p
	return Color(_hue(q, p, h + 1.0 / 3.0), _hue(q, p, h), _hue(q, p, h - 1.0 / 3.0))


static func _hue(p: float, q: float, t: float) -> float:
	t = fposmod(t, 1.0)
	if t < 1.0 / 6.0: return p + (q - p) * 6.0 * t
	if t < 0.5: return q
	if t < 2.0 / 3.0: return p + (q - p) * 6.0 * (2.0 / 3.0 - t)
	return p


static func offset_hsl(c: Color, dh: float, ds: float, dl: float) -> Color:
	var k := get_hsl(c)
	return hsl(k.h + dh, k.s + ds, k.l + dl)


## Kunci "campaign-6-hq" termasuk stage "campaign-6".
static func of_stage(k, stage: String) -> bool:
	return k != null and (str(k) == stage or str(k).begins_with(stage + "-"))


static func same(a, b) -> bool:
	var ta := typeof(a)
	var tb := typeof(b)
	if ta == TYPE_DICTIONARY or ta == TYPE_ARRAY:
		return is_same(a, b)
	if ta != tb:
		if (ta == TYPE_FLOAT or ta == TYPE_INT) and (tb == TYPE_FLOAT or tb == TYPE_INT):
			return a == b
		if (ta == TYPE_STRING or ta == TYPE_STRING_NAME) and (tb == TYPE_STRING or tb == TYPE_STRING_NAME):
			return a == b
		return false
	return a == b


static func index_of(a, v) -> float:
	for i in a.size():
		if same(a[i], v):
			return float(i)
	return -1.0


static func includes(a, v) -> bool:
	if a is Dictionary:
		return a.has(v)
	if a is String:
		return str(v) in a
	return index_of(a, v) >= 0.0


static func find(a, f: Callable):
	for v in a:
		if f.call(v):
			return v
	return null


static func find_i(a, f: Callable):
	for i in a.size():
		if f.call(a[i], float(i)):
			return a[i]
	return null


static func find_index(a, f: Callable) -> float:
	for i in a.size():
		if f.call(a[i]):
			return float(i)
	return -1.0


static func some_i(a, f: Callable) -> bool:
	for i in a.size():
		if f.call(a[i], float(i)):
			return true
	return false


static func every_i(a, f: Callable) -> bool:
	for i in a.size():
		if not f.call(a[i], float(i)):
			return false
	return true


static func filter_i(a, f: Callable) -> Array:
	var out := []
	for i in a.size():
		if f.call(a[i], float(i)):
			out.append(a[i])
	return out


static func map(a, f: Callable) -> Array:
	var out := []
	for v in list(a):
		out.append(f.call(v))
	return out


static func map_i(a, f: Callable) -> Array:
	var out := []
	for i in a.size():
		out.append(f.call(a[i], float(i)))
	return out


static func flat_map(a, f: Callable) -> Array:
	var out := []
	for v in a:
		var r = f.call(v)
		if r is Array:
			out.append_array(r)
		else:
			out.append(r)
	return out


static func flat_map_i(a, f: Callable) -> Array:
	var out := []
	for i in a.size():
		var r = f.call(a[i], float(i))
		if r is Array:
			out.append_array(r)
		else:
			out.append(r)
	return out


static func reduce_i(a, f: Callable, init = null):
	var acc = init
	for i in a.size():
		acc = f.call(acc, a[i], float(i))
	return acc


static func for_each(a, f: Callable):
	for v in (a.values() if a is Dictionary else a):
		f.call(v)


static func for_each_i(a, f: Callable):
	if a is Dictionary:
		for k in a:
			f.call(a[k], k)
		return
	for i in a.size():
		f.call(a[i], float(i))


static func gen(n, f = null) -> Array:
	var out := []
	var c := count(n)
	out.resize(c)
	if f is Callable:
		var two: bool = f.get_argument_count() > 1
		var one: bool = f.get_argument_count() == 1
		for i in c:
			out[i] = f.call(null, float(i)) if two else (f.call(null) if one else f.call())
	return out


static func fill(a: Array, v) -> Array:
	a.fill(v)
	return a


static func zeros(n) -> Array:
	var out := []
	out.resize(count(n))
	out.fill(0.0)
	return out


static func list(x) -> Array:
	if x is Array:
		return x
	if x is Dictionary:
		return x.keys()
	if x is String:
		return Array(x.split(""))
	return [] if x == null else Array(x)


static func set_of(a) -> Dictionary:
	var out := {}
	for v in (a.keys() if a is Dictionary else a):
		out[nk(v)] = true
	return out


## kunci angka selalu disimpan sebagai float: 1 dan 1.0 adalah kunci yang sama di aslinya.
static func nk(v):
	return float(v) if v is int else v


static func put(d: Dictionary, key, v) -> Dictionary:
	d[nk(key)] = v
	return d


static func entries(d) -> Array:
	var out := []
	if d is Dictionary:
		for k in d:
			out.append([k, d[k]])
	elif d is Array:
		for i in d.size():
			out.append([float(i), d[i]])
	return out


static func from_entries(l) -> Dictionary:
	var out := {}
	for e in l:
		out[nk(e[0])] = e[1]
	return out


static func truthy_only(l) -> Array:
	return l.filter(func(v): return truthy(v))


static func reversed(a: Array) -> Array:
	a.reverse()
	return a


static func sort(a: Array, f = null) -> Array:
	if a.size() < 2:
		return a
	if f == null:
		a.sort()
		return a
	var idx := []
	for i in a.size():
		idx.append([i, a[i]])
	var fc: Callable = f
	idx.sort_custom(func(x, y):
		var r: float = float(fc.call(x[1], y[1]))
		return x[0] < y[0] if r == 0.0 else r < 0.0
	)
	for i in a.size():
		a[i] = idx[i][1]
	return a


static func slice(a, b = 0, e = null):
	if a is String:
		return substr(a, b, e)
	return a.slice(int(b)) if e == null else a.slice(int(b), int(e))


static func substr(t, b = 0, e = null) -> String:
	var str_ := str(t)
	var n := str_.length()
	var i := int(b)
	var j := n if e == null else int(e)
	if i < 0: i = maxi(0, n + i)
	if j < 0: j = maxi(0, n + j)
	j = mini(j, n)
	return str_.substr(i, j - i) if j > i else ""


static func splice(a: Array, start, del = null, x = null, y = null, z = null) -> Array:
	var n := a.size()
	var i := int(start)
	if i < 0: i = maxi(0, n + i)
	i = mini(i, n)
	var k := n - i if del == null else clampi(int(del), 0, n - i)
	var out := a.slice(i, i + k)
	for _q in k:
		a.remove_at(i)
	for v in [z, y, x]:
		if v != null:
			a.insert(i, v)
	return out


static func join(a, sep: String = ",") -> String:
	var parts := PackedStringArray()
	for v in a:
		parts.append("" if v == null else s(v))
	return sep.join(parts)


static func min_of(l: Array) -> float:
	var m := INF
	for v in l:
		m = minf(m, v)
	return m


static func max_of(l: Array) -> float:
	var m := -INF
	for v in l:
		m = maxf(m, v)
	return m


## `.length` pada nilai yang jenisnya baru diketahui saat jalan; kamus memakai kunci "length".
static func len_of(x):
	if x == null:
		return 0
	return x.get("length") if x is Dictionary else len(x)


static func to_num(v) -> float:
	if v is String:
		return v.to_float() if v.strip_edges().is_valid_float() else (0.0 if v.strip_edges() == "" else NAN)
	if v == null:
		return 0.0
	return float(v) if v is float or v is int or v is bool else NAN


static func is_num(v) -> bool:
	return v is float or v is int


static func is_integer(v) -> bool:
	return is_num(v) and is_finite(v) and v == floorf(v)


static func finite(v) -> bool:
	return is_num(v) and is_finite(v)


static func is_obj(v) -> bool:
	return v == null or v is Dictionary or v is Array or v is Object


static func type_name(v) -> String:
	match typeof(v):
		TYPE_NIL: return "undefined"
		TYPE_FLOAT, TYPE_INT: return "number"
		TYPE_BOOL: return "boolean"
		TYPE_STRING, TYPE_STRING_NAME: return "string"
		TYPE_CALLABLE: return "function"
	return "object"


static func opt_call(f, args: Array = []):
	return f.callv(args) if f is Callable and f.is_valid() else null


static func clone(v):
	if v is Dictionary or v is Array:
		return v.duplicate()
	if v is Object and v.has_method("clone_self"):
		return v.clone_self()
	return v


static func compose(p: Vector3, q: Quaternion, sc: Vector3) -> Transform3D:
	return Transform3D(Basis(q) * Basis.from_scale(sc), p)


static func euler_basis(e: Vector3) -> Basis:
	return Basis.from_euler(e, EULER_ORDER_XYZ)


static func euler_quat(e: Vector3) -> Quaternion:
	return Basis.from_euler(e, EULER_ORDER_XYZ).get_rotation_quaternion()


static func quat_euler(q: Quaternion) -> Vector3:
	return Basis(q).get_euler(EULER_ORDER_XYZ)


static func vec_of(a) -> Vector3:
	return Vector3(a[0], a[1], a[2])


static func to_array(v) -> Array:
	return [v.x, v.y, v.z]


static func with_x(v: Vector3, k: float) -> Vector3: return Vector3(k, v.y, v.z)
static func with_y(v: Vector3, k: float) -> Vector3: return Vector3(v.x, k, v.z)
static func with_z(v: Vector3, k: float) -> Vector3: return Vector3(v.x, v.y, k)


## setTimeout: dihitung dari waktu nyata, dipanggil lewat tick_timers.
static func after(ms, f: Callable) -> Array:
	var h := [now() + float(ms), f]
	_timers.append(h)
	return h


## setInterval: menjadwalkan dirinya lagi sampai dibatalkan.
static func every(ms, f: Callable) -> Array:
	var h := [now() + float(ms), f, float(ms)]
	_timers.append(h)
	return h


static func cancel(h):
	if h is Array:
		h[1] = Callable()


static func tick_timers():
	if _timers.is_empty():
		return
	var t := now()
	var due := _timers.filter(func(h): return h[0] <= t)
	if due.is_empty():
		return
	_timers = _timers.filter(func(h): return h[0] > t)
	for h in due:
		if h[1].is_valid():
			h[1].call()
			if h.size() > 2 and h[1].is_valid():
				h[0] = maxf(h[0] + h[2], t - h[2] * 3.0)
				_timers.append(h)


static func clear_timers():
	_timers.clear()


static func view_w() -> float:
	return _view().x


static func view_h() -> float:
	return _view().y


static var _vsize := Vector2(1280, 720)
static var _vframe := -1


static func _view() -> Vector2:
	var f := Engine.get_process_frames()
	if f != _vframe:
		_vframe = f
		var t := Engine.get_main_loop() as SceneTree
		if t and t.root:
			_vsize = t.root.get_visible_rect().size
	return _vsize
