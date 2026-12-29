extends "res://src/scenes/cutscenes/ascii_stage.gd"

## Penutup kampanye: arsip dibuka, disiarkan, lalu fajar.


func _lamp(tint := AMBER, gain := 1.1) -> ShaderMaterial:
	return _clay(tint, {glow = 1.0, vcol = 0.0, gain = gain})


# --- terminal arsip di kaki Monas

func _open() -> void:
	_light.merge({key_dir = Vector3(-0.5, 0.5, 0.65), key_col = Vector3(0.8, 0.84, 0.92) * 0.65, rim_col = AMBER * 0.45, amb = 0.12, lamp_col = AMBER * 0.95, lamp_r = 40.0, lamp_pos = Vector3(0, 16, -6), fog = Vector2(150, 620)}, true)
	_box(root, Vector3(900, 1, 900), _clay(Vector3(0.22, 0.22, 0.22), {vcol = 0.0, rim_col = Vector3.ZERO, fog = Vector2(40, 300)}), Vector3(0, -0.5, -200))
	var m := _monas(root, _clay(Vector3(0.8, 0.8, 0.82), {amb = 0.25, fog = Vector2(900, 1500)}), _clay(AMBER, {glow = 1.0, vcol = 0.0, gain = 1.0}))
	m.position = Vector3(62, 0, -300)
	m.scale = Vector3.ONE * 1.8
	var steel := _clay(Vector3(0.52, 0.55, 0.6))
	_box(root, Vector3(30, 2.4, 14), steel, Vector3(0, 1.2, -16))
	_box(root, Vector3(24, 34, 7), steel, Vector3(0, 19, -18))
	MeshKit.prism(root, steel, [Vector2(-12, 0), Vector2(-12, 8.2), Vector2(-6.6, 6.4), Vector2(-6.6, 0)], 22.0, Vector3.ZERO, Vector3.ZERO, 0.4, "x")
	_n.glass = _lamp(AMBER, 0.3)
	_box(root, Vector3(20, 19, 0.6), _n.glass, Vector3(0, 22, -14.2))
	_n.rows = []
	for i in 8:
		_n.rows.append([_box(root, Vector3(1, 1.0, 0.5), _lamp(AMBER if i % 3 else PALE, 1.25), Vector3(0, 29.6 - i * 2.2, -13.6)), _rng.randf_range(7, 17)])
	# halaman arsip melayang keluar dari layar
	_n.page = []
	for i in 38:
		var p := _node(root)
		_box(p, Vector3(3.4, 4.6, 0.14), _clay(PALE, {vcol = 0.0, amb = 0.4}))
		for j in 4:
			_box(p, Vector3([2.5, 1.9, 2.4, 1.3][j], 0.34, 0.2), _clay(Vector3(0.3, 0.27, 0.24), {vcol = 0.0}), Vector3(0, 1.5 - j * 0.9, 0.06))
		_n.page.append([p, _rng.randf(), _rng.randf() * TAU, _rng.randf_range(0.7, 1.4)])
	_drift(root, 70, {tint = AMBER, tint_b = PALE, box = Vector3(60, 60, 40), vel = Vector3(0, 7, 0), sway = Vector3(3, 0, 3), dot_size = Vector2(0.4, 0.4)}, Vector3(0, 26, -14))
	_drift(root, 90, {tint = PALE, box = Vector3(1200, 360, 30), dot_size = Vector2(2.6, 2.6), power = 0.5, twinkle = 0.9}, Vector3(0, 280, -700))
	_n.man = _gibran(root, false)
	_n.man.g.rotation.y = PI


func _open_go(t: float, k: float) -> void:
	var on := smoothstep(0.03, 0.18, k)
	_look(Vector3(lerpf(-21, 13, k), lerpf(9, 13, k), lerpf(32, 28, k)), Vector3(lerpf(1, 3, k), lerpf(15, 17, k), -14), 46.0)
	_n.glass.set_shader_parameter("gain", 0.3 * on)
	for i in 8:
		var e: Array = _n.rows[i]
		var w: float = e[1] * smoothstep(0.0, 1.0, on * 1.8 - i * 0.1)
		e[0].scale.x = maxf(0.01, w)
		e[0].position.x = -9.0 + w * 0.5
	for e: Array in _n.page:
		var u := fmod(t * 0.13 * e[3] + e[1], 1.0)
		var p: Node3D = e[0]
		var a: float = e[2] + t * 0.5 * e[3]
		var r := lerpf(3.0, 26.0, u)
		p.position = Vector3(cos(a) * r, 18.0 + 40.0 * u * u + 3.0 * sin(a * 1.7), -13.0 + sin(a) * r * 0.45 + 6.0 * u)
		p.rotation = Vector3(0.5 * sin(t + e[2]), a, 0.4 * sin(t * 0.8 + e[2]))
		p.scale = Vector3.ONE * maxf(0.01, on * sin(PI * minf(1.0, u * 1.15 + 0.04)) * 0.9)
	var h: Dictionary = _n.man
	_lean(h, 0.05)
	h.head.rotation.x = lerpf(0.05, -0.18, on)
	h.arms[1][0].rotation = Vector3(-1.0, 0, 0.1)
	h.arms[1][1].rotation.x = -0.55 + 0.06 * sin(t * 5.0)
	h.arms[0][0].rotation = Vector3(-0.85 + 0.05 * sin(t * 4.0), 0, -0.12)
	h.arms[0][1].rotation.x = -0.7
	_scarf(h, t, 0.7)


# --- disiarkan ke seluruh kepulauan

func _send() -> void:
	_light.merge({key_dir = Vector3(-0.35, 0.8, 0.45), key_col = Vector3(0.5, 0.56, 0.6) * 0.5, rim_col = Vector3.ZERO, amb = 0.13, lamp_col = AMBER * 1.5, fog = Vector2(600, 1200)}, true)
	_map(_clay(Vector3(0.8, 0.86, 0.9), {vcol = 0.0}))
	var home := _geo(106.83, -6.18, 2.0)
	_n.home = home
	_all("lamp_pos", home + Vector3(0, 30, 0))
	_monas(root, _lamp(PALE, 0.9), _lamp(AMBER, 1.5)).position = home
	root.get_child(root.get_child_count() - 1).scale = Vector3.ONE * 0.24
	_n.ring = []
	for i in 5:
		var m := _lamp(AMBER, 1.0)
		_n.ring.append([_torus(root, 10.0, 0.12, m, home), m])
	_n.arcs = []
	for e: Array in [[98.7, 3.5], [104.7, -2.9], [110.4, -7.0], [116.6, -1.0], [115.2, -8.5], [119.5, -4.9], [124.8, 1.3], [128.2, -3.2], [123.6, -10.1], [138.5, -4.0], [140.5, -8.0]]:
		var p := _geo(e[0], e[1], 2.0)
		var m := _lamp(AMBER, 0.0)
		_ball(root, 2.2, m, p + Vector3(0, 2, 0), 8)
		_n.arcs.append([_arc(home, p, 8.0 + home.distance_to(p) * 0.16, 30, AMBER, 0.62), m, clampf(home.distance_to(p) / 260.0, 0.08, 0.9)])
	_drift(root, 90, {tint = PALE, box = Vector3(360, 60, 180), vel = Vector3(3, 2, 0), dot_size = Vector2(0.6, 0.6), power = 0.5, twinkle = 0.8}, Vector3(0, 40, 0))
	label_col = Color("#ffb03b")


func _send_go(t: float, k: float) -> void:
	var p: float = feed.get("progress", 0.0)
	_look(Vector3(lerpf(-78, 0, k), lerpf(46, 126, k), lerpf(88, 158, k)), Vector3(lerpf(-70, 0, k), 4, lerpf(24, 8, k)), 44.0)
	label_at = Vector3(lerpf(-70, 0, k), 0, lerpf(48, 62, k))
	_all("lamp_r", lerpf(20.0, 330.0, p))
	for i in 5:
		var w := fmod(t * 0.28 + i * 0.2, 1.0)
		_n.ring[i][0].scale = Vector3(1, 1, 1) * (0.4 + 26.0 * w * maxf(0.15, p))
		_n.ring[i][1].set_shader_parameter("gain", 0.9 * (1.0 - w))
	for e: Array in _n.arcs:
		_trace(e[0], clampf(p * 1.25 / (e[2] + 0.1), 0.0, 1.0), t)
		e[1].set_shader_parameter("gain", 1.5 if p * 1.25 > e[2] + 0.1 else 0.1)
	label = "TRANSMITTING %d%%" % int(p * 100.0)


# --- fajar

func _dawn() -> void:
	_light.merge({key_dir = Vector3(0.3, 0.35, -0.75), key_col = AMBER * 0.2, rim_col = AMBER * 0.5, amb = 0.14, fog = Vector2(300, 900)}, true)
	_n.sky = []
	for i in 9:
		var m := _clay(AMBER, {glow = 1.0, vcol = 0.0, fog = Vector2(3000, 4000)})
		_box(root, Vector3(1700, 46, 2), m, Vector3(0, -10.0 + i * 44.0, -880))
		_n.sky.append(m)
	_n.sun = _clay(Vector3(1.0, 0.86, 0.6), {glow = 1.0, vcol = 0.0, gain = 1.5, fog = Vector2(3000, 4000)})
	_n.disc = _ball(root, 62.0, _n.sun, Vector3(66, -70, -860), 28)
	_ridge(-760, 46, 40, 1.3, _clay(Vector3(0.3, 0.2, 0.16), {vcol = 0.0, amb = 0.8, key_col = Vector3.ZERO, rim_col = Vector3.ZERO, fog = Vector2(3000, 4000)}))
	_box(root, Vector3(1500, 1, 1500), _clay(Vector3(0.26, 0.27, 0.2), {vcol = 0.0, fog = Vector2(200, 900)}), Vector3(0, -0.5, -400))
	var m := _monas(root, _clay(Vector3(0.95, 0.86, 0.74), {amb = 0.35, rim_col = AMBER * 0.8, fog = Vector2(900, 1700)}), _clay(AMBER, {glow = 1.0, vcol = 0.0, gain = 1.4}))
	m.position = Vector3(-34, 0, -330)
	m.scale = Vector3.ONE * 2.2
	var list := []
	for i in 90:
		var x := _rng.randf_range(-560, 560)
		if absf(x + 34.0) < 70.0:
			continue
		list.append([Vector3(x, 0, _rng.randf_range(-640, -430)), _rng.randf_range(22, 46), lerpf(26, 130, pow(_rng.randf(), 1.9)), 26.0])
	_blocks(list, _clay(Vector3(0.36, 0.28, 0.24), {win = Vector2(7.0, 8.0), lit = 0.1, vcol = 0.0, win_a = AMBER * 0.8, win_b = PALE * 0.7, fog = Vector2(700, 1700)}))
	var tile := _clay(PALE * 0.5, {vcol = 0.0, fog = Vector2(60, 420)})
	for i in 16:
		_box(root, Vector3(70, 0.2, 1.2), tile, Vector3(-10, 0.1, 20.0 - i * 22.0))
	# bangkai robot yang sudah diam
	for i in 9:
		var r := _robot(root, "C", Vector3([-46.0, 34.0, -30.0, 52.0, -62.0, 22.0, 64.0, -18.0, 44.0][i], 1.0, -34.0 - i * 17.0), _rng.randf() * TAU, {eye = Vector3.ZERO, gain = 0.7, amb = 0.05})
		r.group.rotation.x = -1.45
	_n.fly = []
	var wing := _clay(Vector3(0.16, 0.12, 0.1), {vcol = 0.0, amb = 0.4, fog = Vector2(3000, 4000)})
	for i in 11:
		var b := _node(root)
		var pair := []
		for s: float in [-1.0, 1.0]:
			var w := _node(b)
			MeshKit.prism(w, wing, [Vector2(0, -1.2), Vector2(s * 7.0, -2.2), Vector2(s * 7.4, -1.4), Vector2(0, 1.6)], 0.3, Vector3.ZERO, Vector3.ZERO, 0.0, "y")
			pair.append(w)
		_n.fly.append([b, pair, Vector3(-absf(i - 5) * 13.0, (i % 3) * 5.0, (i - 5) * 15.0), i * 0.8])
	_n.man = _gibran(root)
	_n.man.g.rotation.y = PI + 0.12


func _dawn_go(t: float, k: float) -> void:
	_look(Vector3(lerpf(-16, -24, k), lerpf(8, 13, k), lerpf(36, 58, k)), Vector3(lerpf(6, 4, k), lerpf(26, 42, k), -200), 46.0)
	_n.disc.position.y = lerpf(-60, 176, smoothstep(0.0, 1.0, k))
	_all("key_col", (AMBER.lerp(Vector3(1.0, 0.9, 0.74), k)) * lerpf(0.25, 0.95, k))
	_all("amb", lerpf(0.1, 0.4, k))
	for i in 9:
		var h := i / 8.0
		var c := Vector3(0.95, 0.42, 0.16).lerp(Vector3(0.36, 0.3, 0.36), h) * lerpf(0.2, 1.15, k) * lerpf(1.0, 0.3, h)
		_n.sky[i].set_shader_parameter("tint", c)
		_n.sky[i].set_shader_parameter("key_col", Vector3.ONE)
	for e: Array in _n.fly:
		e[0].position = Vector3(-230.0 + t * 17.0, 128.0, -300.0) + e[2]
		e[0].rotation.y = -PI / 2.0
		var f := 0.55 * sin(t * 7.0 + e[3])
		e[1][0].rotation.z = -f
		e[1][1].rotation.z = f
	var g: Dictionary = _n.man
	g.g.position = Vector3(-9, 0, 6)
	_lean(g, 0.02 + 0.012 * sin(t * 1.5))
	g.head.rotation.x = -0.14
	_scarf(g, t, 0.8)


# --- mesin yang padam, rumput yang tumbuh

func _quiet() -> void:
	_light.merge({key_dir = Vector3(0.6, 0.5, 0.4), key_col = Vector3(1.0, 0.86, 0.66) * 0.85, rim_col = AMBER * 0.4, amb = 0.2, fog = Vector2(90, 420)}, true)
	_box(root, Vector3(900, 1, 900), _clay(Vector3(0.24, 0.32, 0.18), {vcol = 0.0, rim_col = Vector3.ZERO}), Vector3(0, -0.5, -200))
	for i in 20:
		var s := 1.0 if i % 2 else -1.0
		var z := 22.0 - (i / 2) * 19.0
		var r := _robot(root, ["C", "B", "C", "A"][i % 4], Vector3(s * (_rng.randf_range(15, 26) + (i / 2) * 3.4), 0, z), -s * _rng.randf_range(0.0, 0.8), {eye = Vector3.ZERO, gain = 2.2, amb = 0.14})
		r.rig.head.rotation.x = 0.5
		r.rig.inner.rotation.x = 0.16
	var blade := []
	for i in 900:
		blade.append([Vector3(_rng.randf_range(-130, 130), 0, _rng.randf_range(-230, 46)), 0.22, _rng.randf_range(1.0, 3.6), 0.2])
	_blocks(blade, _clay(Vector3(0.4, 0.62, 0.26), {vcol = 0.0, amb = 0.3}))
	_drift(root, 80, {tint = PALE, tint_b = AMBER, box = Vector3(200, 46, 180), vel = Vector3(5, 1.6, 0), sway = Vector3(4, 2, 3), dot_size = Vector2(0.7, 0.7), power = 0.8, twinkle = 0.5}, Vector3(0, 20, -60))
	var m := _monas(root, _clay(Vector3(0.95, 0.86, 0.74), {amb = 0.35, fog = Vector2(900, 1700)}), _clay(AMBER, {glow = 1.0, vcol = 0.0, gain = 1.4}))
	m.position = Vector3(0, 0, -420)
	m.scale = Vector3.ONE * 2.4


func _quiet_go(t: float, _k: float) -> void:
	_look(Vector3(5.0 * sin(t * 0.12), 10.0, 66.0 - t * 1.3), Vector3(0, 17, -120), 46.0)


# --- penerima di luar Jawa

func _relay() -> void:
	_light.merge({key_dir = Vector3(-0.5, 0.6, 0.5), key_col = Vector3(0.62, 0.72, 0.86) * 0.6, rim_col = TEAL * 0.35, amb = 0.12, lamp_col = AMBER * 0.8, lamp_r = 34.0, lamp_pos = Vector3(-6, 20, 14), fog = Vector2(240, 760)}, true)
	_box(root, Vector3(1500, 1, 1500), _clay(Vector3(0.1, 0.17, 0.22), {vcol = 0.0, rim_col = Vector3.ZERO}), Vector3(0, -0.5, -300))
	_drift(root, 220, {tint = Vector3(0.5, 0.62, 0.72), box = Vector3(420, 0.4, 340), vel = Vector3(4, 0, 0), dot_size = Vector2(6.0, 0.4), power = 0.5, twinkle = 0.8}, Vector3(0, 0.6, -60))
	var rock := _clay(Vector3(0.34, 0.34, 0.32))
	MeshKit.lathe(root, rock, [[52, -1], [46, 3], [32, 7], [18, 10], [0, 11]], 11)
	var steel := _clay(Vector3(0.62, 0.64, 0.68))
	var hut := _node(root, Vector3(-12, 8, 6))
	_box(hut, Vector3(18, 12, 14), _clay(Vector3(0.5, 0.42, 0.32)), Vector3(0, 6, 0))
	MeshKit.prism(hut, steel, [Vector2(-11, 12), Vector2(0, 18), Vector2(11, 12)], 17.0, Vector3.ZERO, Vector3.ZERO, 0.3)
	_n.window = _lamp(AMBER, 1.2)
	_box(hut, Vector3(5, 5, 0.6), _n.window, Vector3(3.6, 6.4, 7.2))
	var top := Vector3(14, 92, -4)
	for e: Vector3 in [Vector3(6, 9, 2), Vector3(22, 9, 2), Vector3(14, 9, -12)]:
		MeshKit.limb(root, steel, e, top, 0.7, 0.35, 5)
	for i in 6:
		var u := (i + 1) / 7.0
		var a := Vector3(6, 9, 2).lerp(top, u)
		var b := Vector3(22, 9, 2).lerp(top, u)
		MeshKit.limb(root, steel, a, b, 0.35, 0.35, 5)
		MeshKit.limb(root, steel, a, Vector3(22, 9, 2).lerp(top, u + 0.13), 0.28, 0.28, 5)
	var dish := _node(root, Vector3(14, 58, 1))
	dish.rotation = Vector3(1.1, 0, 0.35)
	MeshKit.lathe(dish, steel, [[0, 0], [6, 1.4], [10.5, 4.6], [10.2, 5.2], [6, 2.2], [0, 0.8]], 14)
	_n.eye = _lamp(RED, 1.4)
	_ball(root, 1.9, _n.eye, top, 8)
	_n.ring = []
	for i in 4:
		var m := _lamp(TEAL, 1.0)
		var n := _node(root, top)
		n.rotation.x = PI / 2.0
		_n.ring.append([_torus(n, 10.0, 0.14, m), m])
	_drift(root, 130, {tint = PALE, box = Vector3(1300, 380, 30), dot_size = Vector2(2.6, 2.6), power = 0.65, twinkle = 0.9}, Vector3(0, 230, -700))


func _relay_go(t: float, k: float) -> void:
	_look(Vector3(lerpf(-46, -22, k), lerpf(17, 24, k), lerpf(150, 132, k)), Vector3(4, 50, 0), 44.0)
	var on := smoothstep(0.1, 0.2, k)
	_n.eye.set_shader_parameter("tint", RED.lerp(TEAL, on))
	_n.eye.set_shader_parameter("gain", 1.6 if fmod(t, 1.0) < 0.5 else 0.3)
	_n.window.set_shader_parameter("gain", lerpf(0.25, 1.2, on))
	for i in 4:
		var w := fmod(t * 0.4 + i * 0.25, 1.0)
		# gelombang datang menyempit ke antena
		_n.ring[i][0].scale = Vector3.ONE * lerpf(8.0, 0.3, w)
		_n.ring[i][1].set_shader_parameter("gain", w * 1.1)
