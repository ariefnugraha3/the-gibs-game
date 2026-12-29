extends RefCounted

## Rig kamera: pivot logika (posisi mata + arah bidik) dan kamera tampilan yang
## mengikuti dengan zona mati, fokus sinematik, batas, guncangan, dan kamera kematian.

const Cam = preload("res://src/game/engine/cam.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const SceneMan = preload("res://src/game/rules/core/scene_man.gd")
const Scn = preload("res://src/game/engine/scn.gd")

const CAM_OFF_DEFAULT := {x = -70.7, y = 116.0, z = 70.7}
const CAM_LOOK_DROP := 8.0
const DEAD := 16.0
const RECENTER_RATE := 3.0
const CINE_PAN_RATE := 1.5

static var scene: Scn = null
static var camera: Cam = null
static var view_cam: Cam = null
static var CAM_OFF := {x = -70.7, y = 116.0, z = 70.7}
static var SCREEN_UP := {x = 0.0, z = 0.0}
static var SCREEN_LEFT := {x = 0.0, z = 0.0}

static var _focus := Vector3.ZERO
static var _ready := false
static var _prev := Vector2.ZERO
static var _shake := 0.0
static var _dc := Vector3(1.0, 0.0, 0.0)
static var _cine = null


static func init_rig(host: Node):
	scene = Scn.new()
	scene.name = "World"
	host.add_child(scene)
	camera = Cam.new(70.0)
	camera.name = "Pivot"
	host.add_child(camera)
	view_cam = Cam.new(50.0)
	view_cam.name = "ViewCam"
	host.add_child(view_cam)
	view_cam.make_current()
	CAM_OFF = CAM_OFF_DEFAULT.duplicate()
	_ready = false
	_shake = 0.0
	_cine = null
	reset_death_cam()
	_basis()


static func cam_offset_active() -> Dictionary:
	return CAM_OFF.duplicate()


static func _basis():
	var h := Kit.hypot(CAM_OFF.x, CAM_OFF.z)
	if h == 0.0:
		h = 1.0
	SCREEN_UP.x = -CAM_OFF.x / h
	SCREEN_UP.z = -CAM_OFF.z / h
	SCREEN_LEFT.x = SCREEN_UP.z
	SCREEN_LEFT.z = -SCREEN_UP.x


static func _apply_offset():
	var w = SceneMan.active_scene.cam_offset() if SceneMan.active_scene else null
	if w == null:
		w = CAM_OFF_DEFAULT
	if w.x == CAM_OFF.x and w.y == CAM_OFF.y and w.z == CAM_OFF.z:
		return
	CAM_OFF.x = float(w.x)
	CAM_OFF.y = float(w.y)
	CAM_OFF.z = float(w.z)
	_basis()


static func cam_focus_pos() -> Dictionary:
	return {x = _focus.x, y = _focus.y, z = _focus.z}


static var _vk_off := Vector3.INF
static var _vk_focus := Vector3.INF
static var _vk_piv := Vector3.INF
static var _vk_lens := Vector2.INF
static var _vk_frame := -1
static var _ve := Vector3.ZERO
static var _vf := Vector3.ZERO
static var _vr := Vector3.ZERO
static var _vu := Vector3.ZERO
static var _vt := Vector2.ONE


## Basis kamera untuk uji pandang; dihitung ulang hanya bila fokus, pivot, atau offset berubah.
static func _view_basis(off):
	var o := Vector3(off.x, off.y, off.z)
	var piv := camera.position
	var pf := Engine.get_process_frames()
	if o == _vk_off and _focus == _vk_focus and piv == _vk_piv and pf == _vk_frame and view_cam.fov == _vk_lens.x:
		return
	var lens := Vector2(view_cam.fov, view_cam.lens_aspect())
	_vk_frame = pf
	if o == _vk_off and _focus == _vk_focus and piv == _vk_piv and lens == _vk_lens:
		return
	_vk_off = o
	_vk_focus = _focus
	_vk_piv = piv
	_vk_lens = lens
	var at := _focus
	if Vector2(at.x - camera.position.x, at.z - camera.position.z).length() > 400.0:
		at = camera.position
	_ve = at + o
	_vf = Vector3(-o.x, -o.y - CAM_LOOK_DROP, -o.z).normalized()
	_vr = Vector3(-_vf.z, 0.0, _vf.x).normalized()
	_vu = Vector3(-_vf.y * _vr.z, _vf.x * _vr.z - _vf.z * _vr.x, _vf.y * _vr.x)
	var ty := tan(deg_to_rad(view_cam.fov) / 2.0)
	_vt = Vector2(ty * lens.y, ty)


static func in_view(x: float, y: float, z: float, off, edge := 1.0) -> bool:
	_view_basis(off)
	var d := Vector3(x, y, z) - _ve
	var depth := d.dot(_vf)
	if depth <= 1.0:
		return false
	return absf(d.dot(_vr)) <= depth * _vt.x * edge and absf(d.dot(_vu)) <= depth * _vt.y * edge


static var _os := [Transform3D(), 0.0, Vector4.ZERO]
static var _os_frame := -1
static var _os_x := Transform3D()
static var _os_t := Vector4.ZERO


## Apakah bola berjari-jari r tertangkap kamera yang sedang dipakai menggambar.
static func on_screen(p: Vector3, r: float) -> bool:
	if view_cam == null:
		return true
	var pf := Engine.get_process_frames()
	if pf != _os_frame:
		_os_frame = pf
		var x := view_cam.transform
		var fov := view_cam.fov
		if x != _os[0] or fov != _os[1]:
			var ty := tan(deg_to_rad(fov) / 2.0)
			var tx := ty * view_cam.lens_aspect()
			_os_t = Vector4(tx, ty, sqrt(1.0 + tx * tx), sqrt(1.0 + ty * ty))
			_os = [x, fov, _os_t]
		_os_x = x
	var d := p - _os_x.origin
	var depth := -d.dot(_os_x.basis.z)
	return depth > -r and absf(d.dot(_os_x.basis.x)) <= depth * _os_t.x + r * _os_t.z and absf(d.dot(_os_x.basis.y)) <= depth * _os_t.y + r * _os_t.w


static func ball_in_view(p: Vector3, r: float, off) -> bool:
	_view_basis(off)
	var d := p + Vector3(0.0, r, 0.0) - _ve
	var depth := d.dot(_vf)
	return depth + r > 1.0 and absf(d.dot(_vr)) <= depth * _vt.x + r * sqrt(1.0 + _vt.x * _vt.x) and absf(d.dot(_vu)) <= depth * _vt.y + r * sqrt(1.0 + _vt.y * _vt.y)


static func robot_in_view(a, z, y, off, edge := 1.0) -> bool:
	if a is Dictionary:
		var p = a.get("mesh")
		p = p.position if p != null else (a.position if a.get("position") != null else a)
		var s = a.get("scl")
		return in_view(p.x, p.y + (s if s else 1.0) * 6.5, p.z, off, edge)
	return in_view(a, y if y != null else 0.0, z if z != null else 0.0, off, edge)


static func add_cam_shake(a):
	_shake = maxf(_shake, a)


static func reset_cam_shake():
	_shake = 0.0


static func set_death_cam(zoom_mul = 1.0, orbit_rad = 0.0, tilt_rad = 0.0):
	_dc = Vector3(zoom_mul, orbit_rad, tilt_rad)


static func reset_death_cam():
	_dc = Vector3(1.0, 0.0, 0.0)


static func set_cine_focus(x, z = null, snap = false):
	_cine = null if x == null else Vector2(x, z)
	if snap and _cine != null and _ready:
		_focus.x = x
		_focus.z = z


static func ground_view_extents(focus_y, plane_y = 0.0, offset = null) -> Dictionary:
	if offset == null:
		offset = CAM_OFF
	var f := Vector3(-offset.x, -offset.y - 8.0, -offset.z).normalized()
	var rh := Kit.hypot(f.x, f.z)
	if rh == 0.0:
		rh = 1.0
	var r := Vector3(-f.z / rh, 0.0, f.x / rh)
	var u := Vector3(-f.y * r.z, f.x * r.z - f.z * r.x, f.y * r.x)
	var ty := tan(deg_to_rad(view_cam.fov if view_cam else 50.0) / 2.0)
	var tx := ty * (view_cam.aspect if view_cam else 1.0)
	var eye_h: float = focus_y + offset.y - plane_y
	var o := {minX = 0.0, maxX = 0.0, minZ = 0.0, maxZ = 0.0}
	var got := false
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			var d: Vector3 = f + r * tx * sx + u * ty * sy
			if d.y >= -1e-4:
				continue
			var t: float = -eye_h / d.y
			var ox: float = offset.x + d.x * t
			var oz: float = offset.z + d.z * t
			if not got:
				o = {minX = ox, maxX = ox, minZ = oz, maxZ = oz}
				got = true
			else:
				o.minX = minf(o.minX, ox)
				o.maxX = maxf(o.maxX, ox)
				o.minZ = minf(o.minZ, oz)
				o.maxZ = maxf(o.maxZ, oz)
	return o


static func _clamp_centered(v: float, lo: float, hi: float) -> float:
	return (lo + hi) / 2.0 if lo > hi else clampf(v, lo, hi)


static func follow_view_cam(dt := 0.0):
	if view_cam == null or camera == null:
		return
	_apply_offset()
	var sc = SceneMan.active_scene
	var p := camera.position
	if not _ready or (_cine == null and (absf(p.x - _focus.x) > 400.0 or absf(p.z - _focus.z) > 400.0)):
		_focus = p
		_ready = true
		_prev = Vector2(p.x, p.z)
	var anchor = sc.camera_anchor() if sc else null
	if anchor != null:
		_focus = Vector3(anchor.x, Kit.nn(Kit.g(anchor, "y"), 0.0), anchor.z)
	var moved := Vector2(p.x, p.z).distance_squared_to(_prev)
	_prev = Vector2(p.x, p.z)
	if anchor != null:
		pass
	elif _cine != null:
		var kc := 1.0 - exp(-CINE_PAN_RATE * dt)
		_focus.x += (_cine.x - _focus.x) * kc
		_focus.z += (_cine.y - _focus.z) * kc
	elif moved > 0.01:
		_focus.x = clampf(_focus.x, p.x - DEAD, p.x + DEAD)
		_focus.z = clampf(_focus.z, p.z - DEAD, p.z + DEAD)
	else:
		var k := 1.0 - exp(-RECENTER_RATE * dt)
		_focus.x += (p.x - _focus.x) * k
		_focus.z += (p.z - _focus.z) * k
	if anchor == null:
		_focus.y = p.y
	var cb = sc.cam_bounds() if sc else null
	if cb != null:
		var e := ground_view_extents(_focus.y, Kit.nn(cb.get("groundY"), 0.0))
		_focus.x = _clamp_centered(_focus.x, cb.x0 - e.minX, cb.x1 - e.maxX)
		_focus.z = _clamp_centered(_focus.z, cb.z0 - e.minZ, cb.z1 - e.maxZ)
	var co := cos(_dc.y)
	var so := sin(_dc.y)
	var pos := Vector3(_focus.x + (CAM_OFF.x * co - CAM_OFF.z * so) * _dc.x, _focus.y + CAM_OFF.y * _dc.x, _focus.z + (CAM_OFF.x * so + CAM_OFF.z * co) * _dc.x)
	var up = sc.camera_up() if sc else null
	var upv := Vector3.UP if up == null else Vector3(up.x, up.y, up.z)
	var drop := 0.0 if sc and sc.exact_top_down() else CAM_LOOK_DROP
	var ly = sc.cam_look_y() if sc else null
	var at := Vector3(_focus.x, _focus.y - drop if ly == null else float(ly), _focus.z)
	var dir := at - pos
	if dir.length_squared() < 1e-6:
		dir = Vector3.FORWARD
	if absf(dir.normalized().dot(upv.normalized())) > 0.99999:
		dir += Vector3(0, 0, -0.001)
	view_cam.basis = Basis.looking_at(dir, upv)
	if _dc.z != 0.0:
		view_cam.basis = view_cam.basis * Basis(Vector3.BACK, _dc.z)
	if _shake > 0.05:
		pos += Vector3(Kit.rnd() - 0.5, Kit.rnd() - 0.5, Kit.rnd() - 0.5) * _shake
		_shake *= 0.86
	else:
		_shake = 0.0
	view_cam.position = pos
