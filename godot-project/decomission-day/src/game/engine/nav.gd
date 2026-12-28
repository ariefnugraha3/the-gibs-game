extends RefCounted

## Pencari jalan robot. Algoritma dan hasilnya sama dengan game asli
## (LOS per 0.45 sel, A* 8 arah dengan batas 2600 pop, lalu diluruskan), tapi bertipe agar ringan.

const Cfg = preload("res://src/game/engine/cfg.gd")
const Kit = preload("res://src/game/engine/kit.gd")

const ZR := 3.5
const POP_BUDGET := 2600
const PATH_CAP := 80


static var _aim := {x = 0.0, z = 0.0, direct = true, reachable = true}
static var _gen := 0
static var _extras := {}
static var _g := PackedFloat32Array()
static var _f := PackedFloat32Array()
static var _parent := PackedInt32Array()
static var _stamp := PackedInt32Array()
static var _closed := PackedByteArray()
static var _heap := PackedInt32Array()


static func _boot() -> void:
	_gen = 0
	_extras = {}
	_g = PackedFloat32Array()
	_f = PackedFloat32Array()
	_parent = PackedInt32Array()
	_stamp = PackedInt32Array()
	_closed = PackedByteArray()
	_heap = PackedInt32Array()


static func nav_frame() -> void:
	Extra.frame += 1


static func make_nav_grid(x0, z0, cell, cols, rows, sample):
	var nc := int(cols)
	var nr := int(rows)
	var ox := float(x0)
	var oz := float(z0)
	var cs := float(cell)
	var fn: Callable = sample
	var walk := PackedByteArray()
	walk.resize(nc * nr)
	for r in nr:
		for c in nc:
			walk[r * nc + c] = 1 if fn.call(ox + (c + 0.5) * cs, oz + (r + 0.5) * cs) else 0
	return {x0 = ox, z0 = oz, cell = cs, cols = nc, rows = nr, walk = walk, clear = _clearance(walk, nc, nr)}


# jarak Chebyshev ke sel tertutup terdekat, untuk melompati area terbuka
static func _clearance(walk: PackedByteArray, nc: int, nr: int) -> PackedByteArray:
	var d := PackedByteArray()
	d.resize(nc * nr)
	for r in nr:
		for c in nc:
			var i := r * nc + c
			if walk[i] == 0:
				continue
			if r == 0 or c == 0 or c == nc - 1:
				d[i] = 1
				continue
			d[i] = mini(mini(mini(d[i - 1], d[i - nc]), mini(d[i - nc - 1], d[i - nc + 1])), 249) + 1
	for r in range(nr - 1, -1, -1):
		for c in range(nc - 1, -1, -1):
			var i := r * nc + c
			var v := d[i]
			if v <= 1:
				continue
			if r == nr - 1 or c == nc - 1 or c == 0:
				d[i] = 1
				continue
			d[i] = mini(v, mini(mini(d[i + 1], d[i + nc]), mini(d[i + nc + 1], d[i + nc - 1])) + 1)
	return d


# penghalang dinamis: kotak pintu tertutup, dihitung sekali per frame
class Extra:
	extends RefCounted
	var doors := []
	var more: Callable
	static var frame := 0
	var _frame := -1
	var _box := PackedFloat64Array()
	var _over := {}

	func boxes() -> PackedFloat64Array:
		if _frame == frame:
			return _box
		_frame = frame
		var b := PackedFloat64Array()
		for d: Dictionary in doors:
			if float(d.open) >= 0.5:
				continue
			var k = d.get("blocker")
			if k == null:
				k = d
			b.append_array([float(d.get("cx", k.get("x", 0.0))), float(d.get("cz", k.get("z", 0.0))),
				float(d.get("hx", k.get("hx", 0.0))), float(d.get("hz", k.get("hz", 0.0)))])
		if more.is_valid():
			for e in more.call():
				b.append_array([float(e[0]), float(e[1]), float(e[2]), float(e[3])])
		if b != _box:
			_box = b
			_over.clear()
		return _box

	func test(x: float, z: float, rad: float) -> bool:
		var b := boxes()
		for i in range(0, b.size(), 4):
			if absf(x - b[i]) < b[i + 2] + rad and absf(z - b[i + 1]) < b[i + 3] + rad:
				return false
		return true

	# grid jalan yang sudah dikurangi pintu tertutup
	func overlay(g: Dictionary) -> PackedByteArray:
		var b := boxes()
		if b.is_empty():
			return g.walk
		var key: int = g.walk.size()
		if _over.has(key):
			return _over[key]
		var w: PackedByteArray = g.walk
		w = w.duplicate()
		var nc: int = g.cols
		var nr: int = g.rows
		var cs: float = g.cell
		for i in range(0, b.size(), 4):
			var ex := b[i + 2] + ZR
			var ez := b[i + 3] + ZR
			for r in range(maxi(0, floori((b[i + 1] - ez - g.z0) / cs) - 1), mini(nr, ceili((b[i + 1] + ez - g.z0) / cs) + 1)):
				for c in range(maxi(0, floori((b[i] - ex - g.x0) / cs) - 1), mini(nc, ceili((b[i] + ex - g.x0) / cs) + 1)):
					if absf(g.x0 + (c + 0.5) * cs - b[i]) < ex and absf(g.z0 + (r + 0.5) * cs - b[i + 1]) < ez:
						w[r * nc + c] = 0
		_over[key] = w
		return w


static func door_extra(key, doors, more = null):
	var e = _extras.get(key)
	if e == null:
		e = Extra.new()
		_extras[key] = e
	e.doors = doors if doors != null else []
	if more != null:
		e.more = more
	return e


static func _overlay(g: Dictionary, extra) -> PackedByteArray:
	if extra == null:
		return g.walk
	if extra is Extra:
		return extra.overlay(g)
	var w: PackedByteArray = g.walk.duplicate()
	var fn: Callable = extra
	var nc: int = g.cols
	for i in w.size():
		if w[i] == 1 and not fn.call(g.x0 + (i % nc + 0.5) * g.cell, g.z0 + (i / nc + 0.5) * g.cell, ZR):
			w[i] = 0
	return w


static func grid_los(grid, ax, az, bx, bz, rad_ = ZR, extra = null) -> bool:
	var g: Dictionary = grid
	var x1 := float(ax)
	var z1 := float(az)
	var dx := float(bx) - x1
	var dz := float(bz) - z1
	var cs: float = g.cell
	var rad := float(rad_) if rad_ != null else ZR
	var steps := maxi(1, ceili(sqrt(dx * dx + dz * dz) / (cs * 0.45)))
	var walk: PackedByteArray = g.walk
	var clear: PackedByteArray = g.clear
	var ox: float = g.x0
	var oz: float = g.z0
	var nc: int = g.cols
	var nr: int = g.rows
	var small := rad <= cs
	var i := 1
	while i <= steps:
		var t := float(i) / steps
		var x := x1 + dx * t
		var z := z1 + dz * t
		if small:
			var c := floori((x - ox) / cs)
			var r := floori((z - oz) / cs)
			if c < 0 or r < 0 or c >= nc or r >= nr:
				return false
			var d := clear[r * nc + c]
			if d >= 2:
				i += 1 if d < 4 else 1 + int((d - 3) / 0.45)
				continue
			if d == 0:
				return false
		var c1 := floori((x + rad - ox) / cs)
		var r1 := floori((z + rad - oz) / cs)
		var c0 := floori((x - rad - ox) / cs)
		var r0 := floori((z - rad - oz) / cs)
		if c0 < 0 or r0 < 0 or c1 >= nc or r1 >= nr:
			return false
		for r in range(r0, r1 + 1):
			for c in range(c0, c1 + 1):
				if walk[r * nc + c] == 0:
					return false
		i += 1
	if extra == null:
		return true
	if extra is Extra:
		return _doors_clear(extra.boxes(), x1, z1, dx, dz, steps, rad)
	var fn: Callable = extra
	for k in range(1, steps + 1):
		var t := float(k) / steps
		if not fn.call(x1 + dx * t, z1 + dz * t, rad):
			return false
	return true


static func _doors_clear(b: PackedFloat64Array, x1: float, z1: float, dx: float, dz: float, steps: int, rad: float) -> bool:
	for i in range(0, b.size(), 4):
		var ex := b[i + 2] + rad
		var ez := b[i + 3] + rad
		var px := x1 - b[i]
		var pz := z1 - b[i + 1]
		if minf(px, px + dx) >= ex or maxf(px, px + dx) <= -ex or minf(pz, pz + dz) >= ez or maxf(pz, pz + dz) <= -ez:
			continue
		var t0 := 0.0
		var t1 := 1.0
		if absf(dx) > 1e-9:
			var a := (-ex - px) / dx
			var c := (ex - px) / dx
			t0 = maxf(t0, minf(a, c))
			t1 = minf(t1, maxf(a, c))
		if absf(dz) > 1e-9:
			var a := (-ez - pz) / dz
			var c := (ez - pz) / dz
			t0 = maxf(t0, minf(a, c))
			t1 = minf(t1, maxf(a, c))
		if t0 > t1:
			continue
		for k in range(maxi(1, floori(t0 * steps)), mini(steps, ceili(t1 * steps)) + 1):
			var t := float(k) / steps
			if absf(px + dx * t) < ex and absf(pz + dz * t) < ez:
				return false
	return true


static func _snap(g: Dictionary, w: PackedByteArray, x: float, z: float) -> int:
	var nc: int = g.cols
	var nr: int = g.rows
	var c := floori((x - g.x0) / g.cell)
	var r := floori((z - g.z0) / g.cell)
	if c >= 0 and r >= 0 and c < nc and r < nr and w[r * nc + c] == 1:
		return r * nc + c
	for ring in range(1, 7):
		for dr in range(-ring, ring + 1):
			for dc in range(-ring, ring + 1):
				if maxi(absi(dc), absi(dr)) != ring:
					continue
				var cc := c + dc
				var rr := r + dr
				if cc >= 0 and rr >= 0 and cc < nc and rr < nr and w[rr * nc + cc] == 1:
					return rr * nc + cc
	return -1


static func _push(i: int) -> void:
	_heap.append(i)
	var k := _heap.size() - 1
	var fi := _f[i]
	while k > 0:
		var p := (k - 1) >> 1
		var hp := _heap[p]
		if _f[hp] <= fi:
			break
		_heap[k] = hp
		k = p
	_heap[k] = i


static func _pop() -> int:
	var top := _heap[0]
	var n := _heap.size() - 1
	var last := _heap[n]
	_heap.resize(n)
	if n == 0:
		return top
	var fl := _f[last]
	var k := 0
	while true:
		var a := k * 2 + 1
		if a >= n:
			break
		var m := a
		var fm := _f[_heap[a]]
		if a + 1 < n:
			var fb := _f[_heap[a + 1]]
			if fb < fm:
				m = a + 1
				fm = fb
		if fm >= fl:
			break
		_heap[k] = _heap[m]
		k = m
	_heap[k] = last
	return top


static func find_path(grid, sx, sz, tx, tz, extra = null):
	var g: Dictionary = grid
	var w := _overlay(g, extra)
	var start := _snap(g, w, sx, sz)
	var goal := _snap(g, w, tx, tz)
	if start < 0 or goal < 0 or start == goal:
		return null
	var cols: int = g.cols
	var rows: int = g.rows
	var n := cols * rows
	if _stamp.size() < n:
		_g.resize(n)
		_f.resize(n)
		_parent.resize(n)
		_stamp.resize(n)
		_closed.resize(n)
	_gen += 1
	var gen := _gen
	_heap.clear()
	var step_: float = g.cell
	var diag := step_ * 1.41421
	var extra_d := diag - step_
	var bc := goal % cols
	var br := goal / cols
	var ac := absi(start % cols - bc)
	var ar := absi(start / cols - br)
	_stamp[start] = gen
	_closed[start] = 0
	_g[start] = 0.0
	_f[start] = step_ * maxi(ac, ar) + extra_d * mini(ac, ar)
	_parent[start] = -1
	_push(start)
	var found := false
	var pops := 0
	while not _heap.is_empty():
		var cur := _pop()
		if _closed[cur] == 1:
			continue
		_closed[cur] = 1
		if cur == goal:
			found = true
			break
		pops += 1
		if pops > POP_BUDGET:
			break
		var cc := cur % cols
		var cr := cur / cols
		var gc := _g[cur]
		var left := cc > 0 and w[cur - 1] == 1
		var right := cc < cols - 1 and w[cur + 1] == 1
		for dr in range(-1, 2):
			var nr := cr + dr
			if nr < 0 or nr >= rows:
				continue
			var base := nr * cols + cc
			var mid := dr == 0 or w[base] == 1
			for dc in range(-1, 2):
				if dc == 0:
					if dr == 0 or not mid:
						continue
				elif dc < 0:
					if not left:
						continue
				elif not right:
					continue
				var ni := base + dc
				var ng := gc + step_
				if dc != 0 and dr != 0:
					if not mid or w[ni] != 1:
						continue
					ng = gc + diag
				var fresh := _stamp[ni] != gen
				if not fresh and (_closed[ni] == 1 or ng >= _g[ni]):
					continue
				_stamp[ni] = gen
				_closed[ni] = 0
				_g[ni] = ng
				var hc := absi(cc + dc - bc)
				var hr := absi(nr - br)
				_f[ni] = ng + step_ * maxi(hc, hr) + extra_d * mini(hc, hr)
				_parent[ni] = cur
				_push(ni)
	if not found:
		return null
	var cells := PackedInt32Array()
	var i := goal
	while i != -1:
		cells.append(i)
		i = _parent[i]
	cells.reverse()
	var pts := []
	for k in range(1, mini(cells.size(), PATH_CAP + 1)):
		pts.append({x = g.x0 + (cells[k] % cols + 0.5) * step_, z = g.z0 + (cells[k] / cols + 0.5) * step_})
	return _smooth(g, sx, sz, pts, extra)


static func _smooth(g: Dictionary, sx: float, sz: float, pts: Array, extra) -> Array:
	var out := []
	var cx := sx
	var cz := sz
	var i := 0
	while i < pts.size():
		var best := i
		var j := mini(pts.size() - 1, i + 24)
		while j > i:
			if grid_los(g, cx, cz, pts[j].x, pts[j].z, ZR, extra):
				best = j
				break
			j -= 1
		out.append(pts[best])
		cx = pts[best].x
		cz = pts[best].z
		i = best + 1
	return out


static func nav_aim(robot, grid, tx, tz, dt, step_, extra = null) -> Dictionary:
	_aim.x = tx
	_aim.z = tz
	_aim.direct = true
	_aim.reachable = true
	if not grid:
		return _aim
	var z: Dictionary = robot
	var at: Vector3 = z.mesh.position
	var zx := float(at.x)
	var zz := float(at.z)
	var stuck_t: float = Kit.or_(z.get("navStuck"), 0.0)
	if z.get("navHasP") and z.get("moving"):
		var mx: float = zx - z.navPX
		var mz: float = zz - z.navPZ
		stuck_t = stuck_t + dt if sqrt(mx * mx + mz * mz) < z.speed * step_ * 0.25 else 0.0
		z.navStuck = stuck_t
	z.navHasP = true
	z.navPX = zx
	z.navPZ = zz
	var nav_t: float = Kit.nn(z.get("navT"), 0.0) - dt
	z.navT = nav_t
	var stuck: bool = stuck_t >= Cfg.data.robot.stuckSec
	if not stuck and grid_los(grid, zx, zz, tx, tz, ZR, extra):
		z.navPath = null
		z.navFailed = false
		return _aim
	var cell: float = grid.cell
	var path = z.get("navPath")
	var ni := int(Kit.or_(z.get("navI"), 0.0))
	if path != null and ni < path.size():
		if not grid_los(grid, zx, zz, path[ni].x, path[ni].z, ZR, extra):
			path = null
			z.navPath = null
			nav_t = 0.0
			z.navT = 0.0
	var need_new: bool = path == null or stuck
	if not need_new:
		var gx: float = tx - z.navGX
		var gz: float = tz - z.navGZ
		need_new = sqrt(gx * gx + gz * gz) > cell * 2.5
	if need_new and nav_t <= 0.0:
		path = find_path(grid, zx, zz, tx, tz, extra)
		z.navPath = path
		ni = 0
		z.navI = 0.0
		z.navGX = tx
		z.navGZ = tz
		z.navT = Cfg.data.robot.repathSec * (0.75 + Kit.rnd() * 0.5)
		z.navFailed = path == null
		if stuck:
			z.navStuck = 0.0
	if path == null:
		_aim.direct = false
		_aim.reachable = false
		return _aim
	var n: int = path.size()
	while ni < n:
		var wx: float = path[ni].x - zx
		var wz: float = path[ni].z - zz
		if sqrt(wx * wx + wz * wz) >= cell * 0.75:
			break
		ni += 1
	while ni < n - 1 and grid_los(grid, zx, zz, path[ni + 1].x, path[ni + 1].z, ZR, extra):
		ni += 1
	z.navI = float(ni)
	if ni >= n:
		z.navPath = null
		z.navFailed = true
		_aim.direct = false
		_aim.reachable = false
		return _aim
	_aim.x = path[ni].x
	_aim.z = path[ni].z
	_aim.direct = false
	return _aim


static func turn_toward(robot, desired, dt) -> float:
	var z: Dictionary = robot
	if z.get("navHead") == null:
		z.navHead = desired
		return desired
	var head: float = z.navHead
	var d := fmod(fmod(desired - head + PI, TAU) + TAU, TAU) - PI
	var lim: float = Cfg.data.robot.turnRadPerSec * dt
	head += clampf(d, -lim, lim)
	if head > PI:
		head -= TAU
	elif head < -PI:
		head += TAU
	z.navHead = head
	return head
