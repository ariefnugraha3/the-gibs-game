extends RefCounted

## Tabrakan lingkaran lawan kotak berputar, aturan sama dengan game asli; bertipe agar ringan.

const Kit = preload("res://src/game/engine/kit.gd")


static func slide_walk(walkable, pos, old_x, old_z, r):
	var fn: Callable = walkable
	var x: float = pos.x
	var z: float = pos.z
	if fn.call(x, z, r):
		return
	if fn.call(x, old_z, r):
		pos.z = old_z
		return
	if fn.call(old_x, z, r):
		pos.x = old_x
		return
	pos.x = old_x
	pos.z = old_z


static var _auto := []


static func _boot() -> void:
	_auto = []


# daftar panjang yang isinya sudah tetap otomatis diindeks; berubah jumlah = susun ulang
static func _index_of(list: Array):
	if list.size() < 40:
		return null
	var n := list.size()
	for e in _auto:
		if not is_same(e[0], list):
			continue
		var same_tail: bool = e[1] <= n and is_same(list[e[1] - 1], e[4])
		if e[1] != n or not same_tail:
			if e[3] != null and same_tail:
				e[3].grow(e[1])
			else:
				e[2] = 0
				e[3] = null
			e[1] = n
			e[4] = list[n - 1]
		elif e[3] == null:
			e[2] += 1
			if e[2] >= 8:
				var ix := Index.new()
				ix.blockers = list
				ix.cell = 56.0
				e[3] = ix
		return e[3]
	_auto.append([list, n, 0, null, list[n - 1]])
	return null


# kotak-kotak yang bisa menyentuh lingkaran di titik ini, urutan asli
static func _near(list: Array, x: float, z: float, r: float) -> Array:
	var ix = _index_of(list)
	return list if ix == null else ix.at(x, z, r)[0]


static func near_at(list, x, z, r) -> Array:
	return _near(list, x, z, r)


static func near_seg(list, x0, z0, x1, z1) -> Array:
	var ix = _index_of(list)
	return list if ix == null else ix.along(x0, z0, x1, z1)


static func seg_hits_box(x0: float, z0: float, x1: float, z1: float, b: Dictionary) -> bool:
	var ax: float = x0 - b.x
	var az: float = z0 - b.z
	var bx: float = x1 - b.x
	var bz: float = z1 - b.z
	var tx: float = ax * b.axx + az * b.axz
	var tz: float = ax * b.azx + az * b.azz
	var dx: float = bx * b.axx + bz * b.axz - tx
	var dz: float = bx * b.azx + bz * b.azz - tz
	var enter := 0.0
	var leave := 1.0
	for k in 2:
		var d := dx if k == 0 else dz
		var t := tx if k == 0 else tz
		var h: float = b.hx if k == 0 else b.hz
		if absf(d) < 1e-9:
			if absf(t) > h:
				return false
			continue
		var a := (-h - t) / d
		var c := (h - t) / d
		enter = maxf(enter, minf(a, c))
		leave = minf(leave, maxf(a, c))
		if enter > leave:
			return false
	return true


static func _push(p: PackedFloat64Array, b: Dictionary, radius: float, feet: float) -> int:
	var dx: float = p[0] - b.x
	var dz: float = p[1] - b.z
	var pre: float = b.rad + radius + 1.0
	if dx * dx + dz * dz > pre * pre or feet >= b.top - 0.4:
		return 0
	var axx: float = b.axx
	var axz: float = b.axz
	var azx: float = b.azx
	var azz: float = b.azz
	var lx := dx * axx + dz * axz
	var lz := dx * azx + dz * azz
	var px: float = b.hx + radius - absf(lx)
	var pz: float = b.hz + radius - absf(lz)
	if px <= 0.0 or pz <= 0.0:
		return 0
	if px < pz:
		if lx < 0.0:
			px = -px
		p[0] += px * axx
		p[1] += px * axz
	else:
		if lz < 0.0:
			pz = -pz
		p[0] += pz * azx
		p[1] += pz * azz
	return 2 if b.get("standable") else 1


static var _p := PackedFloat64Array([0.0, 0.0])


static func resolve_blockers(pos, radius_, feet_, blockers_) -> bool:
	var list: Array = blockers_
	var radius := float(radius_)
	var feet := float(feet_)
	var hit := false
	var moved := false
	var p := _p
	p[0] = pos.x
	p[1] = pos.z
	var ix = _index_of(list)
	if ix == null:
		for b in list:
			var k := _push(p, b, radius, feet)
			if k:
				moved = true
				hit = hit or k == 2
	else:
		# sesudah terdorong, lanjut ke kotak berikutnya di sekitar titik baru
		var got: Array = ix.at(p[0], p[1], radius)
		var i := 0
		while i < got[0].size():
			var k := _push(p, got[0][i], radius, feet)
			if k:
				moved = true
				hit = hit or k == 2
				var last: int = got[1][i]
				got = ix.at(p[0], p[1], radius)
				i = got[1].bsearch(last, false)
			else:
				i += 1
	if moved:
		pos.x = p[0]
		pos.z = p[1]
	return hit


static func blockers_ground_height(x_, z_, feet_, blockers_) -> float:
	var blockers: Array = _near(blockers_, x_, z_, 2.0)
	var x := float(x_)
	var z := float(z_)
	var feet := float(feet_) if feet_ != null else NAN
	var h := 0.0
	for b: Dictionary in blockers:
		if not b.get("standable"):
			continue
		var dx: float = x - b.x
		var dz: float = z - b.z
		var pre: float = b.rad + 2.0
		if dx * dx + dz * dz > pre * pre:
			continue
		if absf(dx * b.axx + dz * b.axz) <= b.hx + 1.0 and absf(dx * b.azx + dz * b.azz) <= b.hz + 1.0 and feet >= b.top - 2.0:
			h = maxf(h, b.top)
	return h


static func resolve_cylinders(pos, radius_, cylinders_):
	var cylinders: Array = cylinders_
	var radius := float(radius_)
	for t in cylinders:
		var tx: float = t.x
		var tz: float = t.z
		var dx: float = pos.x - tx
		var dz: float = pos.z - tz
		var min_d: float = t.r + radius
		var d2 := dx * dx + dz * dz
		if d2 < min_d * min_d and d2 > 0.000001:
			var d := sqrt(d2)
			pos.x = tx + dx / d * min_d
			pos.z = tz + dz / d * min_d


# indeks kotak: daftar per rentang sel disimpan, urutannya tetap urutan asli
class Index:
	extends RefCounted
	var blockers: Array
	var cell := 28.0
	var x0 := 0.0
	var z0 := 0.0
	var pad := 0.0
	var _cells := {}
	var _ranges := {}
	var _aabb := {}
	var _exact := {}

	func rebuild() -> void:
		_cells.clear()
		_ranges.clear()
		pad = 0.0
		for i in blockers.size():
			var b: Dictionary = blockers[i]
			var hx: float = b.hx
			var hz: float = b.hz
			pad = maxf(pad, maxf(hx, hz))
			for gx in range(floori((b.x - hx - x0) / cell), floori((b.x + hx - x0) / cell) + 1):
				for gz in range(floori((b.z - hz - z0) / cell), floori((b.z + hz - z0) / cell) + 1):
					var k := Vector2i(gx, gz)
					if not _cells.has(k):
						_cells[k] = []
					_cells[k].append(i)

	func gather(x_, z_, radius = 0.0, moving = true) -> Array:
		if _cells.is_empty():
			return blockers
		var x := float(x_) - x0
		var z := float(z_) - z0
		var reach: float = (radius if radius != null else 0.0) + (pad if moving == null or moving else 0.0)
		var key := Vector4i(floori((x - reach) / cell), floori((x + reach) / cell), floori((z - reach) / cell), floori((z + reach) / cell))
		var hit = _ranges.get(key)
		if hit != null:
			return hit
		var seen := {}
		for gx in range(key.x, key.y + 1):
			for gz in range(key.z, key.w + 1):
				for i in _cells.get(Vector2i(gx, gz), []):
					seen[i] = true
		var ids := seen.keys()
		ids.sort()
		var out := []
		for i in ids:
			out.append(blockers[i])
		if _ranges.size() > 6000:
			_ranges.clear()
		_ranges[key] = out
		return out

	func grow(from: int) -> void:
		_exact.clear()
		if not _aabb.is_empty():
			_build(from)

	func _build(from := 0) -> void:
		for i in range(from, blockers.size()):
			var b: Dictionary = blockers[i]
			var ex: float = absf(b.axx) * b.hx + absf(b.azx) * b.hz
			var ez: float = absf(b.axz) * b.hx + absf(b.azz) * b.hz
			for gx in range(floori((b.x - ex) / cell), floori((b.x + ex) / cell) + 1):
				for gz in range(floori((b.z - ez) / cell), floori((b.z + ez) / cell) + 1):
					var k := Vector2i(gx, gz)
					if not _aabb.has(k):
						_aabb[k] = PackedInt32Array()
					_aabb[k].append(i)

	# [kotak, nomor urut] yang AABB-nya menyentuh lingkaran di titik ini
	func at(x: float, z: float, r: float) -> Array:
		var key := Vector4i(floori((x - r - 1.0) / cell), floori((x + r + 1.0) / cell), floori((z - r - 1.0) / cell), floori((z + r + 1.0) / cell))
		var hit = _exact.get(key)
		if hit != null:
			return hit
		if _aabb.is_empty():
			_build()
		var seen := {}
		for gx in range(key.x, key.y + 1):
			for gz in range(key.z, key.w + 1):
				for i in _aabb.get(Vector2i(gx, gz), PackedInt32Array()):
					seen[i] = true
		var ids := PackedInt32Array(seen.keys())
		ids.sort()
		var out := []
		for i in ids:
			out.append(blockers[i])
		if _exact.size() > 6000:
			_exact.clear()
		_exact[key] = [out, ids]
		return _exact[key]

	# kotak di sekitar ruas garis
	func along(x0: float, z0: float, x1: float, z1: float) -> Array:
		var dx := x1 - x0
		var dz := z1 - z0
		if absf(dx) < cell and absf(dz) < cell:
			return at((x0 + x1) * 0.5, (z0 + z1) * 0.5, maxf(absf(dx), absf(dz)) * 0.5)[0]
		if _aabb.is_empty():
			_build()
		var seen := {}
		var n := ceili(maxf(absf(dx), absf(dz)) / (cell * 0.5))
		var last := Vector2i(1 << 30, 0)
		for i in n + 1:
			var x := x0 + dx * i / n
			var z := z0 + dz * i / n
			var c := Vector2i(floori(x / cell), floori(z / cell))
			if c == last:
				continue
			# sel tetangga yang terpotong di sudut ikut diambil
			for k in ([c] if last.x == 1 << 30 or (last.x == c.x or last.y == c.y) else [c, Vector2i(last.x, c.y), Vector2i(c.x, last.y)]):
				var got = _aabb.get(k)
				if got != null:
					for q in got:
						seen[q] = true
			last = c
		var out := []
		for i in seen:
			out.append(blockers[i])
		return out

	func debug() -> Dictionary:
		return {cells = _cells.size(), blockers = blockers.size(), cell = cell, pad = pad}


static func make_blocker_index(blockers, opts = {}):
	var ix := Index.new()
	ix.blockers = blockers
	if Kit.or_(opts.get("cell"), 0.0) > 0.0:
		ix.cell = opts.cell
	ix.x0 = Kit.or_(opts.get("x0"), 0.0)
	ix.z0 = Kit.or_(opts.get("z0"), 0.0)
	return {rebuild = ix.rebuild, gather = ix.gather, debug = ix.debug, _ix = ix}
