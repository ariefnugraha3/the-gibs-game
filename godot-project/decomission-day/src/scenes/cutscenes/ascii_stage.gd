extends RefCounted

## Panggung adegan 3D kecil di balik gambar ASCII. Bahan dan cahayanya dihitung satu
## shader ringan, jadi hasilnya sama di desktop maupun browser.
## Adegan "x" disusun oleh _x() lalu digerakkan oleh _x_go(t, k).
## Satuan: manusia dan robot setinggi 12 unit; kota memakai 1 unit = 1 m.

const RobotDress = preload("res://src/game/engine/dress.gd")
const AvatarModel = preload("res://src/world/avatar_model.gd")

const CLAY := "
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled;
uniform vec3 tint = vec3(1.0);
uniform float gain = 1.0;
uniform float vcol = 1.0;
uniform float glow = 0.0;
uniform vec3 key_dir = vec3(0.4, 0.7, 0.6);
uniform vec3 key_col = vec3(1.0);
uniform vec3 rim_col = vec3(0.3);
uniform float amb = 0.1;
uniform vec3 lamp_pos = vec3(0.0);
uniform vec3 lamp_col = vec3(0.0);
uniform float lamp_r = 20.0;
uniform vec2 fog = vec2(1000.0, 2000.0);
uniform vec2 clip = vec2(0.0);
uniform vec2 win = vec2(0.0);
uniform float lit = 0.0;
uniform float wave = 1e6;
uniform vec3 win_a = vec3(1.0, 0.69, 0.23);
uniform vec3 win_b = vec3(0.18, 0.72, 0.65);
uniform float burn = 0.0;
uniform float pool = 0.0;
uniform float now = 0.0;
varying vec3 wp;
varying vec3 wn;
varying flat float id;

float h1(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

void vertex() {
	wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wn = normalize(mat3(MODEL_MATRIX) * (NORMAL / vec3(dot(MODEL_MATRIX[0].xyz, MODEL_MATRIX[0].xyz), dot(MODEL_MATRIX[1].xyz, MODEL_MATRIX[1].xyz), dot(MODEL_MATRIX[2].xyz, MODEL_MATRIX[2].xyz))));
	id = h1(MODEL_MATRIX[3].xz);
}

void fragment() {
	if (clip.y != 0.0 && (wp.y - clip.x) * clip.y > 0.0) {
		discard;
	}
	vec3 v = CAMERA_POSITION_WORLD - wp;
	float dist = length(v);
	v /= max(dist, 1e-4);
	vec3 n = normalize(wn);
	if (dot(n, v) < 0.0) {
		n = -n;
	}
	vec3 base = tint * gain * mix(vec3(1.0), COLOR.rgb, vcol);
	vec3 l = lamp_pos - wp;
	float ld = length(l);
	float lamp_k = clamp(1.0 - ld / max(lamp_r, 1e-4), 0.0, 1.0);
	float lamp = (lamp_k > 0.0 ? pow(max(lamp_k, 1e-5), 1.6) : 0.0) * (0.35 + 0.65 * max(0.0, dot(n, l / max(ld, 0.001))));
	vec3 c = base * (key_col * max(0.0, dot(n, key_dir)) + amb * (0.3 + 0.7 * max(0.0, dot(n, v))));
	float rim_k = clamp(1.0 - max(0.0, dot(n, v)), 0.0, 1.0);
	c += (0.35 + 0.65 * min(vec3(1.0), base)) * (rim_col * (rim_k > 0.0 ? pow(max(rim_k, 1e-5), 2.2) : 0.0) + lamp_col * lamp);
	if (win.x > 0.0 && abs(n.y) < 0.5) {
		vec2 g = vec2(abs(n.x) > abs(n.z) ? wp.z : wp.x, wp.y) / win;
		vec2 f = fract(g);
		float r = h1(floor(g) + id * 91.0);
		float reach = smoothstep(0.0, 24.0, wave - length(wp.xz) - r * 40.0);
		float on = step(r, lit) * reach * step(0.24, f.x) * step(0.3, f.y);
		on *= 0.75 + 0.25 * sin(now * (0.6 + 3.0 * r) + r * 40.0);
		c += mix(win_a, win_b, step(0.72, h1(floor(g) * 1.7 + 5.0))) * on;
		c += vec3(1.0, 0.36, 0.08) * burn * exp(-wp.y * 0.035) * (0.35 + 0.65 * h1(floor(vec2(g.x, g.y - now * 1.3)))) * step(0.62, id);
	}
	c += win_b * 0.7 * (1.0 - smoothstep(0.0, 7.0, abs(length(wp.xz) - wave))) * step(1.0, win.x);
	c = mix(c, base, glow);
	c *= 1.0 - smoothstep(fog.x, fog.y, dist);
	if (pool > 0.0) {
		float pk = clamp(1.0 - length(wp.xz) / max(pool, 1e-4), 0.0, 1.0);
		c *= pk > 0.0 ? pow(max(pk, 1e-5), 1.5) : 0.0;
	}
	vec3 cc = clamp(c, vec3(0.0), vec3(1.0));
	ALBEDO = OUTPUT_IS_SRGB ? cc : mix(vec3(0.0), pow(max(cc, vec3(1e-5)), vec3(2.2)), greaterThan(cc, vec3(0.0)));
}
"

## Titik-titik yang hanyut lalu berputar ulang di dalam kotak: bintang, bara, hujan data, mobil.
const DRIFT := "
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec3 tint = vec3(1.0);
uniform vec3 tint_b = vec3(1.0);
uniform vec3 box = vec3(100.0);
uniform vec3 vel = vec3(0.0);
uniform vec3 sway = vec3(0.0);
uniform vec2 dot_size = vec2(1.0);
uniform float power = 1.0;
uniform float twinkle = 0.4;
uniform float now = 0.0;
varying float a;
varying vec3 col;

void vertex() {
	vec4 s = INSTANCE_CUSTOM;
	vec3 base = MODEL_MATRIX[3].xyz - NODE_POSITION_WORLD;
	vec3 p = base + vel * now * (0.55 + 0.9 * s.x) + sway * sin(now * (0.5 + s.y) + s.z * 6.283);
	p = mod(p + box * 0.5, box) - box * 0.5;
	vec3 e = abs(p) / (box * 0.5 + 0.001);
	a = 1.0 - smoothstep(0.82, 1.0, max(e.x, max(e.y, e.z)));
	a *= mix(1.0, 0.5 + 0.5 * sin(now * (1.0 + 4.0 * s.y) + s.z * 40.0), twinkle);
	col = mix(tint, tint_b, step(0.6, s.w)) * power;
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	vec3 up = INV_VIEW_MATRIX[1].xyz;
	if (dot_size.y > dot_size.x * 1.5) {
		up = normalize(vel);
		right = normalize(cross(up, INV_VIEW_MATRIX[2].xyz) + vec3(0.0001));
	}
	float k = 0.6 + 0.8 * s.y;
	vec3 at = p + right * VERTEX.x * dot_size.x * k + up * VERTEX.y * dot_size.y * k;
	VERTEX = at - base;
}

void fragment() {
	vec3 cc = clamp(col * a, vec3(0.0), vec3(1.0));
	ALBEDO = OUTPUT_IS_SRGB ? cc : mix(vec3(0.0), pow(max(cc, vec3(1e-5)), vec3(2.2)), greaterThan(cc, vec3(0.0)));
}
"

## Kerucut lampu sorot, jejak uap, dan jalur data.
const BEAM := "
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec3 tint = vec3(1.0);
uniform float power = 0.4;
uniform float flow = 0.0;
uniform float now = 0.0;
void fragment() {
	float bk = clamp(1.0 - UV.y, 0.0, 1.0);
	float k = flow > 0.0 ? 0.22 + smoothstep(0.7, 1.0, fract(UV.y * flow - now * 0.45)) : (bk > 0.0 ? pow(max(bk, 1e-5), 1.4) : 0.0);
	vec3 cc = clamp(tint * power * k, vec3(0.0), vec3(1.0));
	ALBEDO = OUTPUT_IS_SRGB ? cc : mix(vec3(0.0), pow(max(cc, vec3(1e-5)), vec3(2.2)), greaterThan(cc, vec3(0.0)));
}
"

const TEAL := Vector3(0.18, 0.72, 0.65)
const AMBER := Vector3(1.0, 0.69, 0.23)
const EMBER := Vector3(1.0, 0.42, 0.12)
const RED := Vector3(1.0, 0.2, 0.14)
const PALE := Vector3(0.85, 0.82, 0.77)
## Android sipil: kulit pucat dan mata teal, sebelum dijadikan prajurit.
const CIVIL := {eye = TEAL, gain = 1.25, tint = Vector3(0.92, 0.95, 0.98), vcol = 0.4}

static var _shaders := {}

var root: Node3D
var cam: Camera3D
var label := ""
var label_at := Vector3.ZERO
var label_col := Color("#2fb8a6")
var feed := {}
var _scene := ""
var _mats: Array[ShaderMaterial] = []
var _light := {}
var _n := {}
var _rng := RandomNumberGenerator.new()


func _init(host: Node) -> void:
	root = Node3D.new()
	host.add_child(root)
	cam = Camera3D.new()
	cam.near = 0.5
	cam.far = 1600.0
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	cam.environment = env
	host.add_child(cam)
	cam.current = true


func build(scene: String, sd := 0) -> void:
	for c in root.get_children():
		root.remove_child(c)
		c.free()
	_mats.clear()
	_n = {}
	label = ""
	_scene = scene
	_rng.seed = sd if sd else hash(scene)
	_light = {key_dir = Vector3(0.45, 0.65, 0.6), key_col = PALE, rim_col = PALE * 0.35, amb = 0.12, fog = Vector2(900, 1500)}
	call("_" + scene)
	_light.key_dir = (_light.key_dir as Vector3).normalized()
	for m in _mats:
		for k: String in _light:
			if not k in m.get_meta("own"):
				m.set_shader_parameter(k, _light[k])


## t = detik sejak adegan mulai, k = kemajuannya 0..1 yang sudah dihaluskan
func update(t: float, k: float) -> void:
	for m in _mats:
		m.set_shader_parameter("now", t)
	call("_%s_go" % _scene, t, k)


# --- alat bantu

static func _shader(code: String) -> Shader:
	if not _shaders.has(code):
		var s := Shader.new()
		s.code = code
		_shaders[code] = s
	return _shaders[code]


func _mat(code: String, o: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _shader(code)
	m.set_meta("own", o.keys())
	for k: String in o:
		m.set_shader_parameter(k, o[k])
	_mats.append(m)
	return m


func _clay(tint: Vector3, o := {}) -> ShaderMaterial:
	return _mat(CLAY, {tint = tint}.merged(o))


func _all(key: String, v: Variant) -> void:
	for m in _mats:
		m.set_shader_parameter(key, v)


func _look(from: Vector3, at: Vector3, fov: float) -> void:
	cam.fov = fov
	cam.look_at_from_position(from, at)


func _node(host: Node3D, pos := Vector3.ZERO) -> Node3D:
	var n := Node3D.new()
	n.position = pos
	host.add_child(n)
	return n


func _put(host: Node3D, mesh: Mesh, mat: Material, pos := Vector3.ZERO, rot := Vector3.ZERO) -> MeshInstance3D:
	return MeshKit.place(host, mesh, mat, pos, rot)


func _box(host: Node3D, size: Vector3, mat: Material, pos := Vector3.ZERO, rot := Vector3.ZERO) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	return _put(host, b, mat, pos, rot)


func _ball(host: Node3D, r: float, mat: Material, pos := Vector3.ZERO, seg := 16) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0
	s.radial_segments = seg
	s.rings = seg / 2
	return _put(host, s, mat, pos)


func _torus(host: Node3D, r: float, w: float, mat: Material, pos := Vector3.ZERO) -> MeshInstance3D:
	var s := TorusMesh.new()
	s.inner_radius = r - w
	s.outer_radius = r + w
	s.rings = 40
	s.ring_segments = 6
	return _put(host, s, mat, pos)


## Pangkal di titik nol, memanjang ke +y.
func _beam(host: Node3D, r0: float, r1: float, h: float, tint: Vector3, power: float, flow := 0.0) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.bottom_radius = r0
	c.top_radius = r1
	c.height = h
	c.radial_segments = 12
	c.rings = 1
	c.cap_top = false
	c.cap_bottom = false
	var n := _node(host)
	var m := _put(n, c, _mat(BEAM, {tint = tint, power = power, flow = flow}), Vector3(0, h * 0.5, 0), Vector3(0, 0, 0))
	if flow == 0.0:
		# uv.y silinder 0 di atas; dibalik supaya pangkal yang paling terang
		m.rotation_degrees.x = 180.0
		c.bottom_radius = r1
		c.top_radius = r0
	return m


func _drift(host: Node3D, count: int, o: Dictionary, pos := Vector3.ZERO) -> MultiMeshInstance3D:
	var q := QuadMesh.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = q
	mm.instance_count = count
	var b: Vector3 = o.box
	for i in count:
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(_rng.randf() - 0.5, _rng.randf() - 0.5, _rng.randf() - 0.5) * b))
		mm.set_instance_custom_data(i, Color(_rng.randf(), _rng.randf(), _rng.randf(), _rng.randf()))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = _mat(DRIFT, {tint_b = o.tint}.merged(o, true))
	mi.custom_aabb = AABB(-b, b * 2.0)
	mi.position = pos
	host.add_child(mi)
	return mi


## Gedung-gedung kotak dalam satu multimesh: tiap entri [pusat, lebar, tinggi, dalam].
func _blocks(list: Array, mat: Material) -> MultiMeshInstance3D:
	var b := BoxMesh.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = b
	mm.instance_count = list.size()
	for i in list.size():
		var e: Array = list[i]
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(e[1], e[2], e[3])), (e[0] as Vector3) + Vector3(0, e[2] * 0.5, 0)))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.custom_aabb = AABB(Vector3(-900, -50, -900), Vector3(1800, 500, 1800))
	root.add_child(mi)
	return mi


func _monas(host: Node3D, stone: Material, flame: Material) -> Node3D:
	var g := _node(host)
	MeshKit.hull(g, stone, [[0.0, 24, 24, 0.05], [3.0, 23, 23, 0.05], [3.1, 9, 9, 0.05], [9.0, 10, 10, 0.05], [13.0, 16, 16, 0.05], [17.0, 23, 23, 0.05], [19.5, 23, 23, 0.05]])
	MeshKit.hull(g, stone, [[19.5, 7, 7, 0.05], [26.0, 4.6, 4.6, 0.05], [60.0, 3.1, 3.1, 0.05], [113.0, 2.0, 2.0, 0.05]])
	MeshKit.hull(g, stone, [[112.0, 2.1, 2.1, 0.05], [115.0, 6.2, 6.2, 0.05], [118.5, 6.2, 6.2, 0.05]])
	MeshKit.lathe(g, flame, [[0.0, 118.0], [3.2, 119.0], [4.6, 122.5], [3.4, 127.0], [1.4, 131.5], [0.0, 135.0]], 10)
	return g


## Robot kelas C/B/A dari model game, dicat ulang untuk adegan ini.
func _robot(host: Node3D, cls: String, pos: Vector3, yaw: float, o := {}) -> Dictionary:
	var r: Dictionary = RobotDress.robot(cls)
	var g: Node3D = r.group
	host.add_child(g)
	g.position = pos
	g.rotation.y = yaw
	r["paint"] = _paint(g, o)
	return r


## Model game memakai warna di tiap titik; di sini cukup diterangkan dan diberi cahaya adegan.
func _paint(g: Node3D, o := {}) -> Array[ShaderMaterial]:
	var solid := _clay(o.get("tint", Vector3.ONE), {gain = o.get("gain", 2.7), vcol = o.get("vcol", 1.0), amb = o.get("amb", _light.amb), fog = o.get("fog", _light.fog)})
	var eye: Variant = o.get("eye")
	var glow := _clay(eye if eye != null else Vector3.ONE, {glow = 1.0, vcol = 0.0 if eye != null else 1.0, gain = 1.25})
	var stack: Array[Node] = [g]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		stack.append_array(n.get_children())
		var mi := n as MeshInstance3D
		if mi == null:
			continue
		if mi.mesh is PlaneMesh:
			mi.visible = false
		else:
			mi.material_override = glow if mi.material_override == Pal.baked_mat(2) else solid
	return [solid, glow]


static func _stride(rig: Dictionary, ph: float, amp: float) -> void:
	for e: Array in [["L", ph], ["R", ph + PI]]:
		var th: float = e[1]
		rig["thigh" + e[0]].rotation.x = -sin(th) * amp
		rig["shin" + e[0]].rotation.x = amp * (0.25 + 1.15 * pow(maxf(0.0, cos(th - 0.15)), 1.5))
		rig["ankle" + e[0]].rotation.x = -0.25 * amp * maxf(0.0, cos(th - 0.15))
	rig.inner.position.y = -0.28 * amp * absf(sin(ph))
	rig.inner.rotation.z = -0.05 * cos(ph)


## Warga atau teknisi: sendi lengan dan kepala dikembalikan.
func _person(host: Node3D, pos: Vector3, yaw: float, coat: Vector3) -> Dictionary:
	var g := _node(host, pos)
	g.rotation.y = yaw
	var cloth := _clay(coat)
	var dark := _clay(Vector3(0.46, 0.48, 0.52))
	var skin := _clay(Vector3(0.98, 0.76, 0.58), {amb = 0.3})
	for s: float in [-1.0, 1.0]:
		MeshKit.limb(g, dark, Vector3(s * 0.75, 6.0, 0), Vector3(s * 0.85, 0.5, 0), 0.85, 0.5)
		_box(g, Vector3(0.9, 0.6, 2.0), dark, Vector3(s * 0.88, 0.3, 0.4))
	MeshKit.hull(g, cloth, [[4.2, 1.7, 1.1], [6.0, 1.45, 0.95], [8.6, 1.9, 1.05], [9.7, 1.5, 0.8], [10.1, 0.6, 0.5]])
	var head := _node(g, Vector3(0, 10.2, 0.1))
	_ball(head, 1.1, skin, Vector3(0, 1.1, 0), 12)
	MeshKit.lathe(head, _clay(AMBER, {gain = 1.05, amb = 0.25}), [[0.0, 1.5], [1.75, 1.5], [1.7, 1.75], [1.3, 1.85], [1.15, 2.5], [0.6, 2.95], [0.0, 3.05]], 12)
	var arms := []
	for s: float in [-1.0, 1.0]:
		var sh := _node(g, Vector3(s * 2.0, 9.2, 0))
		MeshKit.limb(sh, cloth, Vector3.ZERO, Vector3(0, -2.6, 0), 0.6, 0.5)
		var el := _node(sh, Vector3(0, -2.6, 0))
		MeshKit.limb(el, cloth, Vector3.ZERO, Vector3(0, -2.3, 0), 0.5, 0.38)
		_ball(el, 0.45, skin, Vector3(0, -2.6, 0), 8)
		arms.append([sh, el])
	return {group = g, head = head, arms = arms}


func _skyline(n: int, near: float, far: float, tall: float) -> Array:
	var out := []
	while out.size() < n:
		var a := _rng.randf() * TAU
		var r := lerpf(near, far, sqrt(_rng.randf()))
		var p := Vector3(cos(a) * r, 0, sin(a) * r)
		# lorong jalan dan garis pandang ke tugu tetap kosong
		if absf(p.x) < 24.0 and p.z > 0.0 or absf(p.z) < 14.0 or p.z > 120.0:
			continue
		var h := lerpf(14.0, tall, pow(_rng.randf(), 2.2)) * lerpf(0.75, 1.25, r / far)
		out.append([p, _rng.randf_range(15, 30), h, _rng.randf_range(15, 30)])
		if _rng.randf() < 0.3:
			out.append([p + Vector3(0, h, 0), 6.0, h * 0.16, 6.0])
	return out


## Benda yang bergeser melewati kamera lalu muncul lagi di ujung: [simpul, z awal].
func _pass(list: Array, travel: float, near: float, span: float) -> void:
	for e: Array in list:
		e[0].position.z = near - fposmod(e[1] + travel, span)


## Garis luar pulau dalam bujur dan lintang.
const ISLES := [
	[95.3, 5.6, 97.5, 5.2, 98.3, 4.2, 100.3, 2.6, 101.5, 1.8, 103.0, 0.6, 103.8, -1.0, 104.6, -1.9, 105.9, -2.8, 106.0, -3.6, 105.8, -5.8, 104.6, -5.9, 103.4, -4.9, 102.2, -3.7, 101.0, -2.5, 100.3, -0.9, 99.1, 0.3, 98.6, 1.8, 97.3, 3.2, 95.6, 4.6],
	[105.2, -6.8, 106.1, -5.9, 107.0, -5.95, 108.3, -6.3, 108.6, -6.8, 110.4, -6.9, 110.9, -6.4, 111.6, -6.7, 112.7, -6.9, 113.0, -7.6, 114.4, -7.7, 114.5, -8.7, 113.2, -8.3, 111.0, -8.3, 109.3, -7.75, 107.8, -7.7, 106.5, -7.4],
	[109.0, 1.5, 109.6, 2.0, 110.3, 1.7, 111.4, 2.4, 113.0, 3.2, 114.0, 4.5, 115.3, 5.4, 116.8, 6.9, 119.2, 5.2, 117.7, 4.1, 117.9, 2.5, 119.0, 0.9, 117.6, 0.3, 116.6, -1.5, 116.3, -3.0, 114.7, -4.1, 113.0, -3.2, 111.7, -3.4, 110.2, -2.9, 110.0, -1.3, 109.1, -0.2],
	[119.8, 0.5, 121.0, 1.3, 123.3, 0.9, 124.6, 1.6, 125.1, 1.5, 124.3, 0.4, 123.0, 0.5, 120.9, 0.5, 120.1, -0.8, 121.3, -0.9, 123.2, -0.8, 123.3, -1.1, 121.6, -1.9, 122.3, -3.2, 122.8, -4.3, 121.5, -4.7, 120.9, -2.8, 120.3, -3.0, 120.4, -5.5, 119.5, -5.5, 119.5, -3.5, 118.8, -2.7, 119.3, -1.3],
	[131.0, -0.8, 132.5, -0.4, 134.1, -0.8, 134.3, -2.3, 135.0, -3.3, 137.0, -1.8, 139.0, -2.0, 141.0, -2.6, 141.0, -9.1, 139.9, -8.1, 138.5, -8.3, 138.8, -7.0, 138.0, -5.5, 135.5, -4.5, 133.0, -4.1, 132.7, -2.9, 133.7, -2.4, 132.2, -2.2],
	[114.5, -8.1, 115.7, -8.2, 115.2, -8.9], [116.0, -8.2, 119.1, -8.2, 119.0, -8.95, 116.0, -8.95], [119.9, -8.2, 122.9, -8.1, 122.8, -8.8, 119.9, -8.9], [123.5, -10.4, 125.2, -8.7, 127.2, -8.3, 125.0, -9.6], [119.0, -9.4, 120.8, -10.0, 120.2, -10.5, 119.0, -9.9],
	[127.4, 1.2, 128.0, 1.9, 128.6, 1.2, 127.9, 0.2, 128.3, -0.9, 127.5, -0.6], [128.0, -2.8, 130.7, -3.0, 130.5, -3.6, 128.0, -3.5],
]


static func _geo(lon: float, lat: float, y := 0.0) -> Vector3:
	return Vector3((lon - 118.0) * 7.0, y, -(lat + 2.0) * 7.0)


## Peta Nusantara dari kotak-kotak kecil.
func _map(mat: Material, step := 0.52) -> MultiMeshInstance3D:
	var out := []
	for isle: Array in ISLES:
		var poly := PackedVector2Array()
		var lo := Vector2(999, 999)
		var hi := -lo
		for i in range(0, isle.size(), 2):
			var p := Vector2(isle[i], isle[i + 1])
			poly.append(p)
			lo = lo.min(p)
			hi = hi.max(p)
		for i in int((hi.x - lo.x) / step) + 2:
			for j in int((hi.y - lo.y) / step) + 2:
				var p := Vector2((floorf(lo.x / step) + i) * step, (floorf(lo.y / step) + j) * step)
				if Geometry2D.is_point_in_polygon(p, poly):
					out.append([_geo(p.x, p.y), step * 5.6, _rng.randf_range(0.8, 2.6), step * 5.6])
	return _blocks(out, mat)


## Titik-titik lengkung antara dua tempat; dinyalakan berurutan.
func _arc(a: Vector3, b: Vector3, high: float, n: int, tint: Vector3, r := 1.0) -> Array:
	var out := []
	for i in n:
		var u := float(i) / (n - 1)
		var m := _clay(tint, {glow = 1.0, vcol = 0.0, gain = 0.0})
		_ball(root, r, m, a.lerp(b, u) + Vector3(0, high * 4.0 * u * (1.0 - u), 0), 6)
		out.append(m)
	return out


static func _trace(dots: Array, head: float, t: float) -> void:
	for i in dots.size():
		var on: float = 1.0 if float(i) / dots.size() < head else 0.0
		dots[i].set_shader_parameter("gain", on * (0.7 + 0.8 * pow(0.5 + 0.5 * sin(i * 0.7 - t * 8.0), 4.0)))


func _feather(host: Node3D, mat: Material, w: float, l: float) -> MeshInstance3D:
	return MeshKit.prism(host, mat, [Vector2(-w * 0.35, 0), Vector2(w * 0.35, 0), Vector2(w * 0.5, -l * 0.62), Vector2(w * 0.12, -l), Vector2(-w * 0.3, -l * 0.86), Vector2(-w * 0.5, -l * 0.5)], 0.5, Vector3.ZERO, Vector3.ZERO, 0.12)


## Menaruh lengan dua ruas (panjang sama) dari a ke b.
static func _reach(up: Node3D, lo: Node3D, a: Vector3, b: Vector3, l: float, bend: Vector3) -> void:
	var d := (b - a).limit_length(l * 1.98)
	var mid := a + d * 0.5 + (bend - d.normalized() * bend.dot(d.normalized())).normalized() * sqrt(maxf(0.0, l * l - d.length_squared() * 0.25))
	up.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, (mid - a).normalized())), a)
	lo.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, (a + d - mid).normalized())), mid)


func _ridge(z: float, base: float, amp: float, seed_x: float, mat: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 90
	var h := func(x: float) -> float:
		var u := x * 0.011 + seed_x
		return base + amp * (0.55 * sin(u * 1.7) + 0.32 * sin(u * 4.3 + 1.0) + 0.17 * absf(sin(u * 11.0)) + 0.1 * sin(u * 23.0))
	for i in n:
		var x0 := -460.0 + 920.0 * i / n
		var x1 := -460.0 + 920.0 * (i + 1) / n
		var a := Vector3(x0, h.call(x0), z)
		var b := Vector3(x1, h.call(x1), z)
		var lo := Vector3(0, 0, 60)
		var c := Vector3(x1, -90, z) + lo
		var d := Vector3(x0, -90, z) + lo
		for v: Vector3 in [a, b, c, a, c, d]:
			st.set_normal((b - a).cross(d - a).normalized() * -1.0)
			st.add_vertex(v)
	_put(root, st.commit(), mat)


## Lengan "armed" memegang senapan; tanpa itu bahu dan siku bisa diayun untuk berlari.
func _gibran(host: Node3D, armed := true) -> Dictionary:
	var g := _node(host)
	var h := AvatarModel.new()
	var legs := []
	var arms := []
	var gun: Node3D = null
	for s: float in [-1.0, 1.0]:
		var tag := "player_%s_" % ("L" if s < 0.0 else "R")
		var hip := _node(g, Vector3(s * 0.75, 6.0, 0))
		hip.rotation = Vector3(-0.12 if s < 0.0 else 0.1, 0, s * 0.09)
		MeshBaker.attach(_node(hip, Vector3(s * 0.18, -0.05, 0)), tag + "thigh", h.thigh.bind(s), MeshBaker.SOLID_CHARACTER)
		var knee := _node(hip, Vector3(0, -2.6, 0))
		knee.rotation.x = 0.1
		MeshBaker.attach(_node(knee, Vector3(s * 0.18, -0.18, 0)), tag + "shin", h.shin.bind(s), MeshBaker.SOLID_CHARACTER)
		legs.append([hip, knee])
	var up := _node(g)
	var body := _node(up, Vector3(0, 5.4, 0))
	body.scale = Vector3(0.9, 0.98, 0.94)
	MeshBaker.attach(body, "player_upper", h.upper, MeshBaker.SOLID_CHARACTER)
	var head := _node(up, Vector3(0, 9.9, 0))
	head.scale = Vector3.ONE * 0.96
	MeshBaker.attach(head, "player_head", h.head, MeshBaker.SOLID_CHARACTER)
	if armed:
		# senapan melintang rendah di depan dada
		gun = _node(up, Vector3(0.2, 7.6, 2.0))
		gun.rotation = Vector3(0.62, -0.95, 0)
		MeshBaker.attach(gun, "player_wpn_rifle", h.wpn_rifle, MeshBaker.SOLID_CHARACTER)
	for e: Array in [["L", Vector3(-1.55, 9.1, 0.35), Vector3(-1.3, 6.9, 2.9), Vector3(-1, -0.5, -0.2)], ["R", Vector3(1.6, 9.1, 0.15), Vector3(0.7, 7.7, 1.6), Vector3(1, -0.6, -0.5)]]:
		var tag := "player_%s_" % e[0]
		var a: Vector3 = e[1]
		var b: Vector3 = e[2]
		var up_arm := h.arm_up.bind(-1.0 if e[0] == "L" else 1.0)
		if not armed:
			var sh := _node(up, a)
			var el := _node(sh, Vector3(0, -2.1, 0))
			for seg: Array in [[sh, "up", up_arm], [el, "lo", h.arm_lo]]:
				var n := _node(seg[0], Vector3(0, -1.05, 0))
				n.rotation.x = PI
				n.scale.y = 2.1
				MeshBaker.attach(n, tag + seg[1], seg[2], MeshBaker.SOLID_CHARACTER)
			MeshBaker.attach(_node(el), tag + "elbow", h.elbow, MeshBaker.SOLID_CHARACTER)
			var hand := _node(el, Vector3(0, -2.1, 0))
			MeshBaker.attach(hand, tag + "hand", h.hand, MeshBaker.SOLID_CHARACTER)
			arms.append([sh, el, hand])
			continue
		var mid := (a + b) * 0.5 + (e[3] as Vector3).normalized() * 1.25
		for seg: Array in [[a, mid, "up", up_arm], [mid, b, "lo", h.arm_lo]]:
			var n := _node(up, (seg[0] + seg[1]) * 0.5)
			var d: Vector3 = seg[1] - seg[0]
			n.quaternion = Quaternion(Vector3.UP, d.normalized())
			n.scale.y = d.length()
			MeshBaker.attach(n, tag + seg[2], seg[3], MeshBaker.SOLID_CHARACTER)
		MeshBaker.attach(_node(up, mid), tag + "elbow", h.elbow, MeshBaker.SOLID_CHARACTER)
		MeshBaker.attach(_node(up, b), tag + "hand", h.hand, MeshBaker.SOLID_CHARACTER)
	_paint(g, {gain = 1.9, amb = 0.42})
	# ujung syal amber berkibar
	var tails := []
	for i in 2:
		var host_n := _node(up, Vector3(-0.5 + i * 0.9, 9.5, -1.1))
		var link := host_n
		var cloth := _clay(AMBER, {vcol = 0.0, gain = 1.05})
		for j in 5:
			var w := 0.55 - j * 0.06
			MeshKit.prism(link, cloth, [Vector2(0, -w), Vector2(0, w), Vector2(1.25, w * 0.9), Vector2(1.25, -w * 0.9)], 0.16, Vector3.ZERO, Vector3.ZERO, 0.03)
			tails.append([link, i, j])
			link = _node(link, Vector3(1.2, 0, 0))
	return {g = g, up = up, head = head, tails = tails, gun = gun, legs = legs, arms = arms, sway = [0.34, 0.5, -0.35]}


## Condong dari pinggul, bukan dari telapak kaki.
static func _lean(h: Dictionary, a: float, dy := 0.0) -> void:
	h.up.rotation.x = a
	h.up.position = Vector3(0, 6.0 + dy - 6.0 * cos(a), -6.0 * sin(a))


## Lari atau jalan: ph fase langkah, amp panjang langkah.
static func _run(h: Dictionary, ph: float, amp: float) -> void:
	for i in 2:
		var th := ph + PI * i
		h.legs[i][0].rotation = Vector3(-sin(th) * amp, 0, 0)
		h.legs[i][1].rotation.x = amp * (0.25 + 1.25 * pow(maxf(0.0, cos(th - 0.15)), 1.5))
		if h.arms:
			h.arms[i][0].rotation = Vector3(sin(th) * amp * 0.95 + 0.1, 0, (0.14 if i else -0.14))
			h.arms[i][1].rotation.x = -1.15 * minf(1.0, amp * 1.3) - 0.2
	_lean(h, amp * 0.22, -0.45 * amp * absf(sin(ph)))
	h.g.position.y = 0.5 * amp * absf(cos(ph))


static func _scarf(h: Dictionary, t: float, wind := 1.0) -> void:
	for e: Array in h.tails:
		var j: int = e[2]
		var w: float = t * 5.2 * wind - j * 0.95 + e[1] * 1.4
		e[0].rotation = Vector3(0, h.sway[0] * sin(w) + (h.sway[1] if j == 0 else 0.0), (0.12 * sin(w * 0.8) + (h.sway[2] if j == 0 else 0.05)))


## Satu rangka jadi acuan pose untuk satu barisan; tiap bagian tubuhnya satu multimesh.
func _legion(cls: String, spots: Array, o := {}) -> Dictionary:
	var lead := _robot(root, cls, Vector3.ZERO, 0.0, o)
	lead.group.visible = false
	var parts := []
	var stack: Array[Node] = [lead.group]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		stack.append_array(n.get_children())
		var mi := n as MeshInstance3D
		if mi == null or not mi.visible or mi.mesh is PlaneMesh:
			continue
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mi.mesh
		mm.instance_count = spots.size()
		var out := MultiMeshInstance3D.new()
		out.multimesh = mm
		out.material_override = mi.material_override
		out.custom_aabb = AABB(Vector3(-600, -50, -600), Vector3(1200, 200, 1200))
		root.add_child(out)
		parts.append([mi, mm])
	return {rig = lead.rig, group = lead.group, paint = lead.paint, parts = parts, spots = spots, turn = Basis.IDENTITY}


static func _march(l: Dictionary, shift := Vector3.ZERO) -> void:
	var base: Transform3D = l.group.global_transform.affine_inverse()
	var turn: Basis = l.turn
	for e: Array in l.parts:
		var local: Transform3D = Transform3D(turn, Vector3.ZERO) * (base * (e[0] as MeshInstance3D).global_transform)
		for i in l.spots.size():
			var w := local
			w.origin += l.spots[i] + shift
			e[1].set_instance_transform(i, w)


func _bird(host: Node3D, gold: Material, plate: Material, dark: Material) -> void:
	_n.core = _clay(TEAL, {glow = 1.0, vcol = 0.0, gain = 1.3})
	_n.pale = _clay(PALE)
	var b := _node(host)
	_n.bird = b
	MeshKit.hull(b, gold, [[-13, 2.0, 1.6], [-8, 4.6, 3.6], [0, 6.6, 4.8], [6, 6.2, 4.4], [10, 3.4, 3.0], [13, 2.6, 2.6]])
	# perisai dada
	MeshKit.prism(b, _n.pale, [Vector2(-4.2, 6.2), Vector2(4.2, 6.2), Vector2(4.6, 0.6), Vector2(0, -6.4), Vector2(-4.6, 0.6)], 1.6, Vector3(0, 0, 4.9), Vector3(-4, 0, 0), 0.6)
	MeshKit.prism(b, _n.core, [Vector2(0, 3.0), Vector2(2.6, 1.4), Vector2(2.6, -1.4), Vector2(0, -3.0), Vector2(-2.6, -1.4), Vector2(-2.6, 1.4)], 0.7, Vector3(0, 1.2, 6.1), Vector3(-4, 0, 0), 0.2)
	for i in 3:
		for s: float in [-1.0, 1.0]:
			MeshKit.prism(b, dark, [Vector2(0, 0), Vector2(s * 2.6, 0.8), Vector2(s * 2.2, -1.4), Vector2(0, -2.2)], 0.8, Vector3(0, -6.6 - i * 2.0, 3.6 - i * 0.8), Vector3.ZERO, 0.2)
	var hd := _node(b, Vector3(0, 13.5, 0.6))
	_n.head = hd
	MeshKit.hull(hd, _n.pale, [[-1.6, 2.3, 2.3], [1.4, 2.7, 3.0, 0.3, 0, 0.4], [4.0, 2.3, 2.6, 0.3, 0, 0.6], [5.4, 1.0, 1.2]])
	MeshKit.prism(hd, plate, [Vector2(2.4, 3.4), Vector2(5.4, 3.0), Vector2(7.4, 1.6), Vector2(7.6, -0.6), Vector2(6.4, 0.5), Vector2(2.6, 0.7)], 1.7, Vector3.ZERO, Vector3.ZERO, 0.4, "x")
	for s: float in [-1.0, 1.0]:
		_box(hd, Vector3(0.9, 0.7, 1.7), _n.core, Vector3(s * 2.2, 2.7, 1.9))
	for i in 5:
		MeshKit.prism(hd, gold, [Vector2(-0.6, 0), Vector2(0.6, 0), Vector2(0.25, 4.6 - absf(i - 2.0) * 0.7), Vector2(-0.25, 4.0)], 0.4, Vector3(0, 4.6, -0.4 - i * 0.5), Vector3(-18.0 - i * 13.0, 0, 0), 0.1)
	var tail := _node(b, Vector3(0, -11, -1))
	_n.tail = []
	for i in 9:
		var f := _node(tail)
		_feather(f, gold if i % 2 == 0 else plate, 2.6, 19.0 - absf(i - 4.0) * 1.2)
		_n.tail.append(f)
	for s: float in [-1.0, 1.0]:
		MeshKit.limb(b, dark, Vector3(s * 2.6, -9, 1.2), Vector3(s * 4.2, -14, 3.0), 1.2, 0.8)
		for c in 3:
			MeshKit.limb(b, plate, Vector3(s * 4.2, -14, 3.0), Vector3(s * 4.2 + (c - 1) * 1.5, -17.4, 4.6), 0.55, 0.1, 5)
	_n.wings = []
	for s: float in [-1.0, 1.0]:
		var sh := _node(b, Vector3(s * 5.4, 7.0, -0.6))
		sh.scale.x = s
		MeshKit.limb(sh, gold, Vector3.ZERO, Vector3(12, 0, 0), 2.2, 1.6)
		var el := _node(sh, Vector3(12, 0, 0))
		MeshKit.limb(el, gold, Vector3.ZERO, Vector3(14, 0, 0), 1.6, 1.1)
		var wr := _node(el, Vector3(14, 0, 0))
		_ball(el, 1.9, _n.core, Vector3(0, 0, 0.6), 10)
		var fe := []
		for i in 7:
			var f := _node(sh, Vector3(0.8 + i * 1.8, -0.6, -0.5 - 0.05 * i))
			_feather(f, plate if i % 2 else gold, 1.75, 13.0 + i * 0.7)
			fe.append([f, -0.02 * i, 0.1])
		for i in 8:
			var f := _node(el, Vector3(0.6 + i * 1.8, -0.5, -0.6 - 0.05 * i))
			_feather(f, gold if i % 2 else plate, 1.75, 18.0 + i * 0.9)
			fe.append([f, 0.06 + 0.035 * i, 0.3])
		for i in 9:
			var f := _node(wr, Vector3(-0.4, 0, -1.0 - 0.05 * i))
			_feather(f, plate if i % 2 else gold, 2.1, 27.0 - absf(i - 4.0) * 1.1)
			fe.append([f, 0.32 + 0.17 * i, 1.0])
		for i in 9:
			var f := _node(sh if i < 4 else el, Vector3(1.4 + (i if i < 4 else i - 4) * 2.7, 0.2, 0.9))
			_feather(f, _n.pale, 2.0, 6.0)
			fe.append([f, 0.05, 0.1])
		_n.wings.append([sh, el, wr, fe, s])


func _bird_pose(t: float, open: float) -> void:
	var flap := sin(t * 1.35) * open
	for w: Array in _n.wings:
		w[0].rotation = Vector3(0, -w[4] * lerpf(0.9, 0.12, open) * 1.0, w[4] * (lerpf(-1.05, 0.72, open) + flap * 0.13))
		w[1].rotation.z = lerpf(-0.5, -0.3, open) - 0.12 * sin(t * 1.35 - 0.7) * open
		w[2].rotation.z = lerpf(-0.8, 0.12, open) - 0.15 * sin(t * 1.35 - 1.2) * open
		for f: Array in w[3]:
			f[0].rotation.z = f[1] * lerpf(0.12, 1.0, open) - 0.05 * f[2] * sin(t * 1.35 - 1.6) * open
	for i in 9:
		_n.tail[i].rotation.z = (i - 4) * lerpf(0.03, 0.2, open)
	_n.bird.position.y = 2.0 * sin(t * 1.35 - 1.9) * open - 2.0
