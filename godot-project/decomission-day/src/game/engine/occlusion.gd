extends RefCounted

## Penghalang pandangan memudar bila menutupi pemain atau robot. Aturan ambang, sapuan,
## dan laju pudarnya dari game asli; node yang pudar memakai material hantu bersama.

const Batch = preload("res://src/game/engine/batch.gd")
const Box3 = preload("res://src/game/engine/box3.gd")
const Cfg = preload("res://src/game/engine/cfg.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Rig = preload("res://src/game/engine/rig.gd")
const St = preload("res://src/game/rules/core/st.gd")

const SWEEP_EVERY := 3

static var sets := {}
static var _ghost := {}
static var dirty := {} # denah dinding yang tekstur topengnya perlu dikirim ulang


class Occ:
	extends RefCounted
	var obj: Node3D
	var x := 0.0
	var z := 0.0
	var hx := 0.0
	var hz := 0.0
	var radius := 0.0
	var top := 0.0
	var base_top := 0.0
	var dynamic := false
	var off_x := 0.0
	var off_z := 0.0
	var f := 1.0
	var occ := false
	var in_active := false
	var stamp := 0
	var on_fade: Callable
	var parts = null


class Set_:
	extends RefCounted
	var list: Array[Occ] = []
	var dyn: Array[Occ] = []
	var active: Array[Occ] = []
	var grid := {}
	var cell := 0.0
	var max_top := 0.0
	var max_radius := 0.0
	var stamp := 0
	var tick := 0
	var hold := false


static func _boot() -> void:
	sets = {}
	dirty = {}


static func cfg() -> Dictionary:
	return Kit.nn(Cfg.data.campaign.get("occlusion"), {})


static func occlusion_opacity() -> float:
	return Kit.nn(cfg().get("opacity"), 0.2)


static func _set_for(key) -> Set_:
	if not sets.has(key):
		sets[key] = Set_.new()
	return sets[key]


static func register_occluder(key, obj, opts = {}):
	var cb = opts.get("onFade")
	if obj == null and cb == null:
		return null
	var s := _set_for(key)
	var o := Occ.new()
	o.obj = obj
	var need_box: bool = obj != null and (opts.get("radius") == null or opts.get("top") == null) and opts.get("hx") == null
	var r := 8.0
	var top := 20.0
	if need_box:
		var b := Box3.new().set_from_object(obj)
		if b.max.x >= b.min.x and is_finite(b.min.x):
			r = maxf(b.max.x - b.min.x, b.max.z - b.min.z) / 2.0
			top = b.max.y
	o.x = Kit.nn(opts.get("x"), obj.position.x if obj else 0.0)
	o.z = Kit.nn(opts.get("z"), obj.position.z if obj else 0.0)
	var rad: float = Kit.nn(opts.get("radius"), r)
	o.hx = Kit.nn(opts.get("hx"), rad)
	o.hz = Kit.nn(opts.get("hz"), rad)
	o.top = Kit.nn(opts.get("top"), top)
	o.base_top = o.top
	o.radius = sqrt(o.hx * o.hx + o.hz * o.hz)
	o.dynamic = Kit.truthy(opts.get("dynamic"))
	o.off_x = Kit.or_(opts.get("offX"), 0.0)
	o.off_z = Kit.or_(opts.get("offZ"), 0.0)
	if cb != null:
		o.on_fade = cb
	s.list.append(o)
	if o.dynamic:
		s.dyn.append(o)
	else:
		s.grid.clear()
		s.cell = 0.0
	return o


static func weld_occluder(key, parent, obj, opts = {}):
	var node = Batch.merge_object_in_place(obj)
	parent.add(node)
	register_occluder(key, node, opts)
	return node


static func _index(s: Set_) -> void:
	var cell := maxf(16.0, Kit.or_(cfg().get("gridCell"), 48.0))
	s.cell = cell
	s.grid.clear()
	s.max_top = 0.0
	s.max_radius = 0.0
	for o in s.list:
		if is_nan(o.top):
			continue
		s.max_top = maxf(s.max_top, o.top)
		s.max_radius = maxf(s.max_radius, o.radius)
		if o.dynamic:
			continue
		for c in range(floori((o.x - o.radius) / cell), floori((o.x + o.radius) / cell) + 1):
			for r in range(floori((o.z - o.radius) / cell), floori((o.z + o.radius) / cell) + 1):
				var k := Vector2i(c, r)
				if not s.grid.has(k):
					var fresh: Array[Occ] = []
					s.grid[k] = fresh
				s.grid[k].append(o)


static func _mats(o: Occ) -> Array:
	var out := []
	var stack: Array = [o.obj]
	while not stack.is_empty():
		var n = stack.pop_back()
		stack.append_array(n.get_children())
		if not n is GeometryInstance3D:
			continue
		var base = n.material_override
		if base == null:
			continue
		var g: Material
		var own := false
		if base == Pal.baked_mat(0):
			g = _ghost_mat("prop_ghost")
		elif base == Pal.baked_mat(2):
			g = _ghost_mat("glow_ghost")
		elif base == Pal.leaf_mat():
			g = Pal.leaf_ghost()
		elif base == Pal.city_building_mat():
			g = Pal.wall_ghost()
		elif base is BaseMaterial3D:
			g = base.duplicate()
			g.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			own = true
		else:
			continue
		out.append([n, base, g, own, base.albedo_color.a if own else 1.0])
	return out


static func _ghost_mat(id: String) -> ShaderMaterial:
	if not _ghost.has(id):
		_ghost[id] = Pal.ghost_mat(id)
	return _ghost[id]


static func _apply(o: Occ) -> void:
	if o.on_fade.is_valid():
		o.on_fade.call(o.f, o)
		return
	if o.obj == null or not is_instance_valid(o.obj):
		return
	if o.f >= 0.995:
		if o.parts != null:
			for p in o.parts:
				if is_instance_valid(p[0]):
					p[0].material_override = p[1]
			o.parts = null
		return
	if o.parts == null:
		o.parts = _mats(o)
		for p in o.parts:
			p[0].material_override = p[2]
	for p in o.parts:
		if not is_instance_valid(p[0]):
			continue
		if p[3]:
			var c: Color = p[2].albedo_color
			c.a = p[4] * o.f
			p[2].albedo_color = c
		else:
			p[0].set_instance_shader_parameter("fade", o.f)


static func set_stage_occluders_hold(key, on) -> bool:
	var s: Set_ = sets.get(key)
	if s == null:
		return false
	s.hold = Kit.truthy(on)
	if s.hold:
		for o in s.active:
			o.occ = false
			o.in_active = false
			if o.f != 1.0:
				o.f = 1.0
				_apply(o)
		s.active.clear()
	return s.hold


static func update_stage_occluders(key, dt):
	var s: Set_ = sets.get(key)
	if s == null or s.list.is_empty() or s.hold:
		return
	if s.cell == 0.0:
		_index(s)
	var c := cfg()
	s.tick += 1
	var every := 6 if (OS.get_name() == "Web" or RenderingServer.get_current_rendering_method() == "gl_compatibility") else SWEEP_EVERY
	if s.tick % every == 1:
		_sweep_all(s, c)
	if s.active.is_empty():
		return
	var target := occlusion_opacity()
	var k := minf(1.0, maxf(0.0, dt) * float(Kit.nn(c.get("fadeRate"), 9.0)))
	for i in range(s.active.size() - 1, -1, -1):
		var o: Occ = s.active[i]
		var want := target if o.occ else 1.0
		if o.f != want:
			o.f += (want - o.f) * k
			if absf(o.f - want) < 0.004:
				o.f = want
			_apply(o)
		if not o.occ and o.f == 1.0:
			o.in_active = false
			s.active.remove_at(i)
	_flush()


static func _flush() -> void:
	if dirty.is_empty():
		return
	for bm in dirty:
		bm.fade_tex.update(bm.fade_img)
		for g in bm.ghosts:
			if is_instance_valid(g):
				g.visible = not bm.faded_cells.is_empty()
	dirty.clear()


static func _sweep_all(s: Set_, c: Dictionary) -> void:
	var range_: float = Kit.nn(c.get("robotRange"), 320.0)
	var pad: float = Kit.nn(c.get("lateralPad"), 3.0)
	var eye_h: float = Kit.or_(Cfg.data.player.get("eyeHeight"), 11.4)
	var body: float = eye_h
	if Kit.or_(c.get("bodyHeight"), 0.0) > 0.0:
		body = c.bodyHeight
	var need: float = body * float(Kit.nn(c.get("coverFraction"), 0.5))
	var off = Rig.cam_offset_active()
	var l: float = sqrt(off.x * off.x + off.z * off.z)
	if l == 0.0:
		l = 1.0
	var slope: float = off.y / l
	var dir := Vector2(-Rig.SCREEN_UP.x, -Rig.SCREEN_UP.z)
	for o in s.active:
		o.occ = false
	for o in s.dyn:
		if o.obj:
			var p := o.obj.position
			o.x = p.x + o.off_x
			o.z = p.z + o.off_z
			o.top = o.base_top + maxf(0.0, p.y)
	var cam: Vector3 = Rig.camera.position
	_sweep(s, cam.x, cam.y - eye_h, cam.z, dir.x, dir.y, l, slope, pad, need)
	for z: Dictionary in St.robots:
		var m: Node3D = z["mesh"]
		if m == null or not m.visible:
			continue
		var p: Vector3 = m.position
		if absf(p.x - cam.x) > range_ or absf(p.z - cam.z) > range_:
			continue
		if not Rig.on_screen(p, 16.0):
			continue
		var sy: float = m.scale.y
		_sweep(s, p.x, p.y, p.z, dir.x, dir.y, l, slope, pad, need * (sy if sy else 1.0))


static var _seen_cells := {}


static func _mark_occ(s: Set_, o: Occ) -> void:
	o.occ = true
	if not o.in_active:
		o.in_active = true
		s.active.append(o)


static func _sweep(s: Set_, ex: float, ey: float, ez: float, ux: float, uz: float, l: float, slope: float, pad: float, need: float) -> void:
	for o in s.dyn:
		if not o.occ and _cover(o, ex, ey, ez, ux, uz, l, slope, pad) >= need:
			_mark_occ(s, o)
	var reach := minf(l, (s.max_top - ey - need) / slope + s.max_radius)
	if not reach > 0.0:
		return
	s.stamp += 1
	var stamp := s.stamp
	var cell := s.cell
	var step := cell * 0.5
	var seen := _seen_cells
	seen.clear()
	var a := 0.0
	while a <= reach + step:
		var t := minf(a, reach)
		for k in range(-1, 2):
			var q := Vector2i(floori((ex + ux * t - uz * k * cell) / cell), floori((ez + uz * t + ux * k * cell) / cell))
			if seen.has(q):
				continue
			seen[q] = true
			var bucket = s.grid.get(q)
			if bucket == null:
				continue
			for o: Occ in bucket:
				if o.occ or o.stamp == stamp:
					continue
				o.stamp = stamp
				if _cover(o, ex, ey, ez, ux, uz, l, slope, pad) >= need:
					_mark_occ(s, o)
		if t >= reach:
			break
		a += step


static func _cover(o: Occ, ex: float, ey: float, ez: float, ux: float, uz: float, l: float, slope: float, pad: float) -> float:
	var dx := o.x - ex
	var dz := o.z - ez
	var hx := o.hx + pad
	var hz := o.hz + pad
	var tmin := 0.0
	var tmax := l
	if absf(ux) < 0.000001:
		if absf(dx) > hx:
			return -1.0
	else:
		var a := (dx - hx) / ux
		var b := (dx + hx) / ux
		tmin = maxf(tmin, minf(a, b))
		tmax = minf(tmax, maxf(a, b))
	if absf(uz) < 0.000001:
		if absf(dz) > hz:
			return -1.0
	else:
		var a := (dz - hz) / uz
		var b := (dz + hz) / uz
		tmin = maxf(tmin, minf(a, b))
		tmax = minf(tmax, maxf(a, b))
	if tmin > tmax:
		return -1.0
	return (o.top - ey) - slope * maxf(0.0, tmin)


static func reset_stage_occluders(key):
	var s: Set_ = sets.get(key)
	if s == null:
		return
	s.hold = false
	s.tick = 0
	for o in s.active:
		o.occ = false
		o.in_active = false
		if o.f != 1.0:
			o.f = 1.0
			_apply(o)
	s.active.clear()
	_flush()


static func clear_stage_occluders(key):
	var s: Set_ = sets.get(key)
	if s == null:
		return
	s.list.clear()
	s.dyn.clear()
	s.active.clear()
	s.grid.clear()
	s.cell = 0.0
	s.max_top = 0.0


static func drop(key: String):
	for k in sets.keys():
		if Kit.of_stage(k, key):
			sets.erase(k)
	dirty.clear()


static func occlusion_debug(key) -> Dictionary:
	var s: Set_ = sets.get(key)
	if s == null:
		return {count = 0, faded = 0}
	var faded := 0
	for o in s.list:
		if o.f < 0.995:
			faded += 1
	return {count = s.list.size(), faded = faded, hold = s.hold}
