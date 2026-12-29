extends "res://src/scenes/cutscenes/ascii_stage.gd"

## Sembilan era prolog.

const ERAS := ["city", "nusa", "garuda", "coexist", "jets", "mahapatih", "fortress", "zero_hour", "last_stand"]


# --- 2028: Jakarta terbangun

func _city() -> void:
	_light.merge({key_dir = Vector3(-0.7, 0.35, 0.45), key_col = PALE * 0.62, rim_col = Vector3(0.2, 0.23, 0.25), amb = 0.14, fog = Vector2(330, 820)}, true)
	var walls := _clay(Vector3(0.5, 0.53, 0.56), {win = Vector2(5.0, 6.0), lit = 0.56, vcol = 0.0})
	_n.walls = [walls, _clay(Vector3(0.2, 0.21, 0.23), {win = Vector2(1.0, 1.0), vcol = 0.0, pool = 330.0})]
	_blocks(_skyline(420, 66, 480, 128), walls)
	_box(root, Vector3(1200, 1, 1200), _n.walls[1], Vector3(0, -0.6, 0))
	_n.stone = _clay(Vector3(0.95, 0.93, 0.88), {gain = 1.0, key_col = PALE * 1.1, amb = 0.2})
	_monas(root, _n.stone, _clay(AMBER, {glow = 1.0, vcol = 0.0, gain = 1.1}))
	for x: float in [-9.0, 9.0]:
		_drift(root, 34, {tint = AMBER if x < 0.0 else RED, box = Vector3(3, 1, 420), vel = Vector3(0, 0, 30.0 * -signf(x)), dot_size = Vector2(2.4, 2.4), twinkle = 0.0}, Vector3(x, 1.5, 60))
	for z: float in [-9.0, 9.0]:
		_drift(root, 40, {tint = AMBER, tint_b = RED, box = Vector3(620, 1, 3), vel = Vector3(26.0 * signf(z), 0, 0), dot_size = Vector2(2.4, 2.4), twinkle = 0.0}, Vector3(0, 1.5, z * 4.0))
	_drift(root, 90, {tint = PALE, box = Vector3(700, 150, 20), dot_size = Vector2(1.5, 1.5), power = 0.55, twinkle = 0.8}, Vector3(0, 190, -420))
	_n.data = _drift(root, 130, {tint = TEAL, tint_b = AMBER, box = Vector3(300, 130, 220), vel = Vector3(0, 7, 0), sway = Vector3(3, 0, 3), dot_size = Vector2(1.7, 1.7), power = 0.0}, Vector3(0, 70, -30))


func _city_go(t: float, k: float) -> void:
	var a := lerpf(-0.5, 0.3, k)
	_look(Vector3(sin(a) * 235.0, lerpf(15.0, 66.0, k), cos(a) * 235.0), Vector3(0, lerpf(66.0, 58.0, k), 0), 38.0)
	var wave := maxf(0.0, t - 0.8) * 34.0
	_n.walls[0].set_shader_parameter("wave", wave)
	_n.walls[1].set_shader_parameter("wave", fmod(wave, 420.0))
	_n.data.material_override.set_shader_parameter("power", smoothstep(3.0, 8.0, t) * 0.9)


# --- 2029: inti komputasi PT N.U.S.A

func _nusa() -> void:
	_light.merge({key_dir = Vector3(-0.45, 0.6, 0.6), key_col = PALE * 0.55, rim_col = PALE * 0.12, amb = 0.09, lamp_pos = Vector3(0, 21, -8), lamp_col = TEAL, lamp_r = 34.0, fog = Vector2(70, 190)}, true)
	var steel := _clay(Vector3(0.62, 0.65, 0.68))
	var dark := _clay(Vector3(0.3, 0.32, 0.35), {vcol = 0.0})
	_box(root, Vector3(140, 1, 220), _clay(Vector3(0.3, 0.32, 0.35), {vcol = 0.0, pool = 46.0}), Vector3(0, -0.5, -40))
	var rack := _clay(Vector3(0.4, 0.43, 0.46), {win = Vector2(1.5, 1.9), lit = 0.42, vcol = 0.0, win_a = TEAL * 0.7, win_b = AMBER * 0.8})
	var racks := []
	for i in 9:
		for s: float in [-1.0, 1.0]:
			racks.append([Vector3(s * 27.0, 0, 18.0 - i * 14.0), 9.0, 25.0, 9.5])
			racks.append([Vector3(s * 41.0, 0, 11.0 - i * 14.0), 9.0, 34.0, 9.5])
	_blocks(racks, rack)
	var core := _node(root, Vector3(0, 0, -8))
	MeshKit.lathe(core, steel, [[0.0, 0.0], [17.0, 0.0], [17.0, 1.6], [13.0, 1.7], [13.0, 3.2], [9.0, 3.4], [6.0, 8.0], [3.2, 10.5], [0.0, 10.6]], 24)
	MeshKit.lathe(core, steel, [[0.0, 32.0], [2.6, 32.0], [4.6, 34.5], [6.4, 38.0], [5.0, 44.0], [5.0, 70.0], [0.0, 70.0]], 24)
	for i in 6:
		var a := TAU * i / 6.0
		MeshKit.tube(core, steel, [Vector3(cos(a) * 14, 3, sin(a) * 14), Vector3(cos(a) * 15.5, 20, sin(a) * 15.5), Vector3(cos(a) * 5.5, 39, sin(a) * 5.5)], 0.45, 5)
	_n.heart = _clay(TEAL, {glow = 1.0, vcol = 0.0})
	_n.ball = _ball(core, 5.6, _n.heart, Vector3(0, 21, 0), 18)
	_n.rings = []
	var bright := _clay(PALE, {gain = 1.1, vcol = 0.0})
	for e: Array in [[8.6, 0.42], [10.9, 0.5], [13.2, 0.36]]:
		var h := _node(core, Vector3(0, 21, 0))
		_torus(h, e[0], e[1], bright)
		for s: float in [-1.0, 1.0]:
			_box(h, Vector3(1.6, 1.6, 1.6), _n.heart, Vector3(s * e[0], 0, 0))
		_n.rings.append(h)
	_n.staff = [
		_person(root, Vector3(-9, 0, 13), 2.75, Vector3(0.95, 0.94, 0.9)),
		_person(root, Vector3(-4, 0, 16.5), 3.5, Vector3(0.6, 0.62, 0.64)),
		_person(root, Vector3(10.5, 0, 12), -2.7, Vector3(0.95, 0.94, 0.9)),
	]
	_drift(root, 120, {tint = TEAL, tint_b = PALE, box = Vector3(24, 40, 24), vel = Vector3(0, 9, 0), dot_size = Vector2(0.55, 0.55)}, Vector3(0, 21, -8))
	label = "N.U.S.A"
	label_at = Vector3(0, 35.6, 0)


func _nusa_go(t: float, k: float) -> void:
	_look(Vector3(lerpf(-19, 12, k), lerpf(9, 17, k), lerpf(60, 50, k)), Vector3(0, lerpf(18, 19.5, k), -8), 40.0)
	var on := smoothstep(0.4, 5.0, t)
	var beat := 0.86 + 0.14 * sin(t * 2.3)
	_n.heart.set_shader_parameter("gain", lerpf(0.25, 1.35, on) * beat)
	_n.ball.scale = Vector3.ONE * (lerpf(0.4, 1.0, on) * (0.97 + 0.03 * sin(t * 2.3)))
	_all("lamp_col", TEAL * lerpf(0.1, 0.85, on) * beat)
	for i in 3:
		var h: Node3D = _n.rings[i]
		var s: float = t * [0.9, -0.63, 0.41][i] * lerpf(0.35, 1.0, on)
		h.rotation = Vector3(0.5 + s, s * 0.7 + i, 0.3 * i + s * 0.3)
	for i in 3:
		var p: Dictionary = _n.staff[i]
		p.head.rotation = Vector3(-0.28 + 0.08 * sin(t * 0.7 + i), 0.25 * sin(t * 0.45 + i * 2.0), 0)
		p.arms[1][0].rotation.x = -0.75 + 0.2 * sin(t * 1.1 + i * 1.7)
		p.arms[1][1].rotation.x = -1.2 + 0.25 * sin(t * 1.9 + i)


# --- 2030: G.A.R.U.D.A membuka sayap

func _garuda() -> void:
	_light.merge({key_dir = Vector3(0.35, 0.55, 0.75), key_col = Vector3(0.95, 0.88, 0.74), rim_col = AMBER * 0.2, amb = 0.1, lamp_pos = Vector3(0, 3, 12), lamp_col = TEAL * 0.8, lamp_r = 20.0, fog = Vector2(300, 600)}, true)
	var gold := _clay(Vector3(1.0, 0.82, 0.5))
	var plate := _clay(Vector3(0.5, 0.36, 0.17))
	var dark := _clay(Vector3(0.34, 0.35, 0.37))
	_bird(root, gold, plate, dark)
	# sepuluh simpul konsorsium ASEAN mengalirkan data ke inti
	for i in 10:
		var a := TAU * (i + 0.5) / 10.0
		var p := Vector3(cos(a) * 44.0, -25.0 + sin(a) * 5.0, sin(a) * 24.0)
		_ball(root, 1.1, _n.core, p, 8)
		var l := _beam(root, 0.32, 0.32, p.distance_to(Vector3(0, -9, 0)), TEAL, 0.95, 2.0)
		var h := l.get_parent() as Node3D
		h.position = p
		h.quaternion = Quaternion(Vector3.UP, (Vector3(0, -9, 0) - p).normalized())
	_drift(root, 90, {tint = PALE, tint_b = TEAL, box = Vector3(170, 120, 60), vel = Vector3(0, 2.5, 0), dot_size = Vector2(0.7, 0.7), power = 0.5, twinkle = 0.9}, Vector3(0, 0, -50))
	label = "G.A.R.U.D.A"
	label_at = Vector3(0, -31, 10)


func _garuda_go(t: float, k: float) -> void:
	var a := lerpf(-0.34, 0.3, k)
	_look(Vector3(sin(a) * 146.0, lerpf(-14, 12, k), cos(a) * 146.0), Vector3(0, 2.0, 0), 38.0)
	var open := smoothstep(0.6, 5.5, t)
	open = open * open * (3.0 - 2.0 * open)
	_bird_pose(t, open)
	_n.head.rotation = Vector3(0.08 * sin(t * 0.8), lerpf(0.0, -1.0, smoothstep(5.0, 7.5, t)) + 0.1 * sin(t * 0.5), 0)
	var on := smoothstep(2.0, 4.5, t) * (0.88 + 0.12 * sin(t * 3.0))
	_n.core.set_shader_parameter("gain", lerpf(0.15, 1.35, on))
	_all("lamp_col", TEAL * on * 0.9)


# --- 2032: robot dan manusia di lini kerja yang sama

func _coexist() -> void:
	_light.merge({key_dir = Vector3(-0.5, 0.62, 0.6), key_col = Vector3(0.95, 0.9, 0.82), rim_col = PALE * 0.3, amb = 0.12, lamp_pos = Vector3(0, 8.5, 1), lamp_col = TEAL, lamp_r = 11.0, fog = Vector2(60, 330)}, true)
	var steel := _clay(Vector3(0.55, 0.57, 0.6))
	var dark := _clay(Vector3(0.26, 0.28, 0.3), {vcol = 0.0})
	_box(root, Vector3(220, 1, 120), _clay(Vector3(0.14, 0.15, 0.16), {vcol = 0.0, pool = 40.0}), Vector3(0, -0.5, -10))
	# meja kerja di antara keduanya, dengan inti android setengah jadi di atasnya
	MeshKit.hull(root, steel, [[5.6, 3.9, 2.6, 0.2], [6.2, 4.2, 2.9, 0.2]])
	for s: float in [-1.0, 1.0]:
		_box(root, Vector3(0.9, 5.6, 4.0), dark, Vector3(s * 3.0, 2.7, 0))
	_n.core = _node(root, Vector3(0, 8.7, 0))
	_n.glow = _clay(TEAL, {glow = 1.0, vcol = 0.0, gain = 1.25})
	_ball(_n.core, 0.95, _n.glow, Vector3.ZERO, 10)
	for r: float in [1.5, 2.0]:
		_torus(_node(_n.core), r, 0.13, _clay(PALE, {gain = 1.2, vcol = 0.0}))
	MeshKit.lathe(root, steel, [[0.0, 6.2], [1.5, 6.2], [1.1, 6.7], [0.5, 6.9]], 10)
	_n.bot = _robot(root, "C", Vector3(6.6, 0, -0.6), -0.95, CIVIL)
	_n.tech = _person(root, Vector3(-6.4, 0, -0.6), 0.95, Vector3(0.98, 0.95, 0.88))
	_box(_n.tech.arms[0][1], Vector3(1.9, 0.2, 2.5), _clay(TEAL, {glow = 1.0, vcol = 0.0, gain = 0.75}), Vector3(0.6, -2.8, 0.7), Vector3(50, 0, 0))
	# ban berjalan dan android pengangkut di belakang
	var crate := _clay(Vector3(0.42, 0.31, 0.17))
	var belt := _clay(Vector3(0.28, 0.29, 0.31))
	_box(root, Vector3(150, 0.9, 6), belt, Vector3(0, 20.4, -36))
	for i in 5:
		_box(root, Vector3(1.0, 20, 4.4), belt, Vector3(-56.0 + i * 28.0, 10, -36))
	_n.crates = []
	for i in 8:
		var c := _node(root, Vector3(0, 20.9, -36))
		_box(c, Vector3(5.0, 4.2, 4.4), crate, Vector3(0, 2.1, 0))
		_box(c, Vector3(5.2, 0.5, 4.6), dark, Vector3(0, 2.1, 0))
		_n.crates.append(c)
	_n.walkers = []
	for i in 3:
		var w := _robot(root, "C", Vector3(0, 0, -22.0 - i * 24.0), PI / 2, CIVIL.merged({gain = 0.62, amb = 0.05}, true))
		_box(w.rig.inner, Vector3(5, 4, 4), crate, Vector3(0, 7.6, 4.2))
		w.rig.armL.rotation.x = -1.35
		w.rig.armR.rotation.x = -1.35
		_n.walkers.append(w)
	var sky := []
	for i in 34:
		sky.append([Vector3(-190.0 + i * 11.5, -20, _rng.randf_range(-230, -180)), 10.0, _rng.randf_range(34, 104), 14.0])
	_blocks(sky, _clay(Vector3(0.26, 0.28, 0.31), {win = Vector2(4.4, 5.6), lit = 0.3, vcol = 0.0, win_a = AMBER * 0.6, win_b = TEAL * 0.6}))
	_drift(root, 60, {tint = TEAL, tint_b = PALE, box = Vector3(4.5, 8, 4.5), vel = Vector3(0, 2.4, 0), dot_size = Vector2(0.24, 0.24), power = 0.9}, Vector3(0, 11, 0))


func _coexist_go(t: float, k: float) -> void:
	_look(Vector3(lerpf(-11, 11, k), lerpf(8.5, 12, k), lerpf(34, 28, k)), Vector3(0, 7.7, -1), 37.0)
	for i in 8:
		_n.crates[i].position.x = fposmod(i * 14.0 + t * 4.2, 112.0) - 56.0
	_n.core.rotation.y = t * 0.8
	_n.core.position.y = 8.9 + 0.18 * sin(t * 1.3)
	for i in 2:
		_n.core.get_child(1 + i).rotation = Vector3(t * [1.1, -0.8][i] + 0.7, 0, t * [0.4, 0.7][i])
	var beat := 0.85 + 0.15 * sin(t * 2.6)
	_n.glow.set_shader_parameter("gain", 1.3 * beat)
	_all("lamp_col", TEAL * 0.95 * beat)
	var rig: Dictionary = _n.bot.rig
	rig.armL.rotation = Vector3(-1.05 + 0.12 * sin(t * 1.7), 0, 0.16 + 0.08 * sin(t * 2.3))
	rig.armR.rotation = Vector3(-1.05 + 0.12 * sin(t * 1.7 + 1.9), 0, -0.16 - 0.08 * sin(t * 2.0))
	rig.inner.rotation = Vector3(0.08 + 0.02 * sin(t * 0.9), 0, 0)
	# keduanya saling menoleh di tengah pekerjaan
	var meet := smoothstep(0.52, 0.6, k) * (1.0 - smoothstep(0.86, 0.94, k))
	rig.head.rotation = Vector3(0.32 * (1.0 - meet), 0.12 * sin(t * 0.5) * (1.0 - meet), 0.1 * meet)
	var p: Dictionary = _n.tech
	p.head.rotation = Vector3(0.36 * (1.0 - meet), 0.1 * sin(t * 0.6), -0.08 * meet)
	p.arms[0][0].rotation = Vector3(-0.5, 0, -0.1)
	p.arms[0][1].rotation.x = -1.1
	p.arms[1][0].rotation = Vector3(-1.0 + 0.1 * sin(t * 2.2), 0, 0.1)
	p.arms[1][1].rotation = Vector3(-0.7 + 0.14 * sin(t * 3.1), 0, 0.1)
	for i in 3:
		var w: Dictionary = _n.walkers[i]
		w.group.position.x = fposmod(i * 47.0 + t * (6.5 + i * 0.6), 150.0) - 75.0
		_stride(w.rig, t * 4.4 + i * 1.9, 0.5)


# --- 2039: jet tempur di atas kota

func _jet(host: Node3D) -> Dictionary:
	var g := _node(host)
	var skin := _clay(Vector3(0.74, 0.77, 0.8))
	var dark := _clay(Vector3(0.34, 0.36, 0.4))
	# hidung menghadap +z
	MeshKit.hull(g, skin, [[-11, 2.0, 1.1], [-4, 2.7, 1.5], [4, 2.3, 1.5], [10, 1.4, 1.1, 0.3, 0, -0.1], [16, 0.6, 0.5, 0.3, 0, -0.2], [19.5, 0.08, 0.08, 0.3, 0, -0.3]], Vector3.ZERO, Vector3.ZERO, "z")
	MeshKit.hull(g, _clay(AMBER, {gain = 0.9, vcol = 0.0}), [[4.0, 0.4, 0.3, 0.4, 0, 1.4], [6.5, 0.85, 0.85, 0.4, 0, 1.5], [9.5, 0.75, 0.6, 0.4, 0, 1.15], [12, 0.15, 0.1, 0.4, 0, 0.7]], Vector3.ZERO, Vector3.ZERO, "z")
	for s: float in [-1.0, 1.0]:
		MeshKit.prism(g, skin, [Vector2(s * 2.0, 7.0), Vector2(s * 14.0, -5.0), Vector2(s * 14.0, -7.6), Vector2(s * 9.0, -7.0), Vector2(s * 2.0, -8.6)], 0.45, Vector3(0, -0.2, 0), Vector3.ZERO, 0.12, "y")
		MeshKit.prism(g, skin, [Vector2(s * 1.8, -8.5), Vector2(s * 7.6, -12.6), Vector2(s * 7.4, -14.4), Vector2(s * 1.8, -13.0)], 0.35, Vector3(0, -0.2, 0), Vector3.ZERO, 0.1, "y")
		MeshKit.prism(g, dark, [Vector2(-5.5, 0), Vector2(-10.5, 6.2), Vector2(-13.0, 6.2), Vector2(-12.0, 0)], 0.35, Vector3(s * 2.0, 0.9, 0), Vector3(0, 0, -s * 24.0), 0.1, "x")
		MeshKit.hull(g, dark, [[-8, 0.9, 0.9], [5.5, 1.0, 1.1], [6.6, 1.0, 0.7]], Vector3(s * 2.5, -0.5, 0), Vector3.ZERO, "z")
		MeshKit.hull(g, dark, [[-2.0, 0.28, 0.28], [2.5, 0.28, 0.28], [3.6, 0.05, 0.05]], Vector3(s * 8.5, -0.9, -3.0), Vector3.ZERO, "z")
	var burn := []
	for s: float in [-1.0, 1.0]:
		_ball(g, 0.95, _clay(AMBER, {glow = 1.0, vcol = 0.0, gain = 1.3}), Vector3(s * 1.25, 0, -11.2), 8)
		var f := _beam(g, 1.15, 0.1, 13.0, EMBER * 1.2, 1.0)
		var h := f.get_parent() as Node3D
		h.position = Vector3(s * 1.25, 0, -11.0)
		h.rotation_degrees.x = -90.0
		burn.append(h)
		var tr := _beam(g, 0.35, 0.9, 95.0, PALE, 0.34)
		h = tr.get_parent() as Node3D
		h.position = Vector3(s * 14.0, -0.2, -7.0)
		h.rotation_degrees.x = -90.0
	return {g = g, burn = burn}


func _jets() -> void:
	_light.merge({key_dir = Vector3(0.55, 0.62, 0.5), key_col = Vector3(0.84, 0.88, 0.92), rim_col = Vector3(0.3, 0.33, 0.36), amb = 0.16, fog = Vector2(260, 560)}, true)
	_n.jets = []
	for i in 3:
		_n.jets.append(_jet(root))
	_drift(root, 900, {tint = AMBER * 0.8, tint_b = PALE * 0.8, box = Vector3(420, 1, 560), vel = Vector3(0, 0, -62), dot_size = Vector2(1.7, 1.7), power = 0.7, twinkle = 0.3}, Vector3(0, -95, 60))
	_drift(root, 46, {tint = PALE * 0.5, box = Vector3(300, 60, 460), vel = Vector3(0, 0, -150), dot_size = Vector2(0.5, 30.0), power = 0.5, twinkle = 0.0}, Vector3(0, -6, 0))
	_drift(root, 60, {tint = PALE, box = Vector3(700, 260, 30), dot_size = Vector2(1.4, 1.4), power = 0.5, twinkle = 0.8}, Vector3(0, 120, -420))
	_n.beams = []
	for i in 4:
		var b := _beam(root, 1.5, 15.0, 170.0, Vector3(0.75, 0.8, 0.85), 0.2).get_parent() as Node3D
		b.position = Vector3(-150.0 + i * 95.0, -95, -210)
		_n.beams.append(b)
	_n.flash = _ball(root, 1.0, _clay(EMBER, {glow = 1.0, vcol = 0.0, gain = 1.4}), Vector3.ZERO, 10)
	var ms := _node(root)
	MeshKit.hull(ms, _clay(PALE), [[-2.6, 0.4, 0.4], [2.4, 0.4, 0.4], [4.2, 0.05, 0.05]], Vector3.ZERO, Vector3.ZERO, "z")
	var tr := _beam(ms, 0.6, 1.6, 44.0, EMBER, 0.95).get_parent() as Node3D
	tr.position.z = -2.4
	tr.rotation_degrees.x = -90.0
	_n.missile = ms


func _jets_go(t: float, k: float) -> void:
	var a := lerpf(0.72, -0.62, k)
	_look(Vector3(sin(a) * 60.0, lerpf(22.0, 60.0, k), cos(a) * 60.0), Vector3(0, -1, lerpf(0, -6, k)), 42.0)
	for i in 3:
		var j: Dictionary = _n.jets[i]
		var ph := t * 0.55 - i * 0.5
		j.g.position = [Vector3(0, 0, 10), Vector3(-27, -7, -20), Vector3(27, 3, -24)][i] + Vector3(4.0 * sin(ph), 1.6 * sin(t * 0.9 + i * 2.1), 2.0 * sin(t * 0.4 + i))
		j.g.rotation = Vector3(-0.05 * sin(t * 0.9 + i * 2.1), 0.1 * cos(ph), -0.42 * cos(ph))
		for f: Node3D in j.burn:
			f.scale = Vector3(1, 0.75 + 0.35 * absf(sin(t * 31.0 + i * 2.0 + f.position.x)), 1)
	for i in 4:
		var b: Node3D = _n.beams[i]
		b.rotation = Vector3(0.3 * sin(t * 0.37 + i * 1.9), 0, 0.5 * sin(t * 0.29 + i * 1.3))
	# kilatan di cakrawala dan rudal yang dilepas pesawat pemimpin
	var c := fmod(t, 3.1)
	_n.flash.position = Vector3(-130.0 + 90.0 * fmod(floorf(t / 3.1) * 1.618, 1.0) * 3.0, -78, -170)
	_n.flash.scale = Vector3.ONE * (0.01 + 20.0 * exp(-c * 5.0) * smoothstep(0.0, 0.06, c))
	var m := fmod(t + 5.0, 9.0) - 1.0
	_n.missile.visible = m > 0.0 and m < 2.6
	if m > 0.0:
		var j: Node3D = _n.jets[0].g
		_n.missile.position = j.position + Vector3(8.5, -1.5 - 5.0 * minf(m, 0.8), -3.0 + 95.0 * m * m)


# --- 2040: Protokol Mahapatih, robot pekerja menjadi prajurit

func _mahapatih() -> void:
	_light.merge({key_dir = Vector3(-0.5, 0.6, 0.6), key_col = PALE * 0.62, rim_col = PALE * 0.55, amb = 0.09, lamp_r = 15.0, fog = Vector2(46, 120)}, true)
	var steel := _clay(Vector3(0.6, 0.62, 0.65))
	var dark := _clay(Vector3(0.3, 0.32, 0.35), {vcol = 0.0})
	_box(root, Vector3(160, 1, 160), _clay(Vector3(0.24, 0.25, 0.27), {vcol = 0.0, pool = 34.0}), Vector3(0, -2.0, -30))
	MeshKit.lathe(root, steel, [[0.0, -1.5], [9.5, -1.5], [9.5, -0.6], [8.0, 0.0], [0.0, 0.0]], 20)
	for s: float in [-1.0, 1.0]:
		_box(root, Vector3(2.0, 34, 2.6), steel, Vector3(s * 13.0, 15, -5))
		for i in 6:
			_box(root, Vector3(2.6, 0.7, 3.2), _clay(AMBER, {vcol = 0.0, gain = 0.8}), Vector3(s * 13.0, 2.0 + i * 5.0, -5))
	_box(root, Vector3(30, 2.4, 3.0), steel, Vector3(0, 27, -5))
	for x: float in [-3.0, 0.0, 3.0]:
		MeshKit.tube(root, dark, [Vector3(x, 27, -5), Vector3(x * 1.6, 21, -5.5), Vector3(x * 0.5, 12.0, -2.4)], 0.32, 5)
	_n.old = _robot(root, "C", Vector3.ZERO, 0.0, CIVIL)
	_n.new = _robot(root, "A", Vector3.ZERO, 0.0, {gain = 3.0})
	for r: Dictionary in [_n.old, _n.new]:
		r.rig.armL.rotation = Vector3(-0.12, 0, -0.16)
		r.rig.armR.rotation = Vector3(-0.12, 0, 0.16)
	_n.ring = _node(root)
	_n.scan = _clay(AMBER, {glow = 1.0, vcol = 0.0, gain = 1.1})
	_torus(_n.ring, 6.6, 0.22, _n.scan)
	_torus(_n.ring, 7.6, 0.12, _n.scan)
	_n.arms = []
	for s: float in [-1.0, 1.0]:
		var b := _node(root, Vector3(s * 12.5, 0, 3.0))
		MeshKit.lathe(b, steel, [[0.0, -1.5], [2.4, -1.5], [2.0, 1.5], [0.0, 1.8]], 10)
		var up := _node(b, Vector3(0, 1.5, 0))
		var lo := _node(root)
		for e: Array in [[up, 9.0, 1.15], [lo, 9.0, 0.85]]:
			MeshKit.limb(e[0], _clay(Vector3(0.95, 0.72, 0.34)), Vector3.ZERO, Vector3(0, e[1], 0), e[2], e[2] * 0.65)
			_ball(e[0], e[2] * 1.25, dark, Vector3.ZERO, 10)
		var tip := _ball(root, 0.5, _clay(Vector3.ONE, {glow = 1.0, vcol = 0.0, gain = 1.4}), Vector3.ZERO, 8)
		var sp := _drift(root, 40, {tint = AMBER, tint_b = Vector3.ONE, box = Vector3(5, 7, 5), vel = Vector3(-s * 2.0, -15, 3), sway = Vector3(1, 0, 1), dot_size = Vector2(0.28, 0.28), twinkle = 0.6})
		_n.arms.append([b, up, lo, tip, sp, s])
	# barisan tubuh lain menunggu di belakang
	for i in 4:
		var r := _robot(root, "A", Vector3([-24.0, 24.0, -21.0, 21.0][i], -1.5, [-20.0, -20.0, -46.0, -46.0][i]), 0.0, {gain = 1.6, eye = Vector3(0.35, 0.08, 0.06)})
		r.rig.head.rotation.x = 0.4


func _mahapatih_go(t: float, k: float) -> void:
	var a := lerpf(-0.62, 0.36, k)
	var close := smoothstep(0.72, 1.0, k)
	var r := lerpf(43.0, 25.0, close)
	_look(Vector3(sin(a) * r, lerpf(lerpf(6, 11, k), 11.5, close), cos(a) * r), Vector3(0, lerpf(8.0, 10.4, close), 0), 38.0)
	var y := lerpf(-0.6, 15.5, smoothstep(0.1, 0.78, k))
	for m: ShaderMaterial in _n.old.paint:
		m.set_shader_parameter("clip", Vector2(y, -1.0))
	for m: ShaderMaterial in _n.new.paint:
		m.set_shader_parameter("clip", Vector2(y, 1.0))
	_n.ring.position.y = y
	_n.ring.rotation.y = t
	_n.ring.visible = y < 15.0
	var work := y > 0.0 and y < 14.0
	var flick := (0.55 + 0.45 * sin(t * 47.0) * sin(t * 29.0)) if work else 0.0
	for e: Array in _n.arms:
		var s: float = e[5]
		var on := work and sin(t * 1.7 + s) > -0.45
		var at := Vector3(s * (2.7 + 0.5 * sin(t * 2.3 + s)), clampf(y, 1.0, 12.5) + 0.7 * sin(t * 3.1 + s), 2.4)
		if not work:
			at = Vector3(s * 11.0, 14.0, 6.0)
		var was: Vector3 = _n.get("at%d" % s, at)
		at = was.lerp(at, 0.3)
		_n["at%d" % s] = at
		_reach(e[1], e[2], Vector3(s * 12.5, 1.5, 3.0), at, 9.0, Vector3(s * 0.4, 1.0, 0.5))
		e[3].position = at
		e[3].visible = on
		e[4].position = at + Vector3(0, -3.0, 0)
		e[4].visible = on
	var hot: Array = _n.arms[0 if sin(t * 1.7 - 1.0) > -0.45 else 1]
	_all("lamp_pos", hot[3].position + Vector3(0, 0, 2.5))
	_all("lamp_col", Vector3(1.0, 0.85, 0.6) * flick * 1.3)
	# mata merah menyala setelah cincin melewati kepala
	var wake := smoothstep(0.8, 0.86, k)
	_n.new.paint[1].set_shader_parameter("gain", lerpf(0.3, 1.35, wake))
	_n.new.rig.head.rotation.x = lerpf(0.42, 0.0, wake)
	_n.old.rig.head.rotation.x = 0.42


# --- 2043: batalion besi di gerbang benteng

func _fortress() -> void:
	_light.merge({key_dir = Vector3(-0.55, 0.62, 0.5), key_col = PALE * 0.8, rim_col = Vector3(0.2, 0.21, 0.23), amb = 0.1, fog = Vector2(44, 230)}, true)
	var stone := _clay(Vector3(0.36, 0.37, 0.39), {vcol = 0.0})
	var steel := _clay(Vector3(0.7, 0.72, 0.74))
	_box(root, Vector3(300, 1, 400), _clay(Vector3(0.16, 0.17, 0.18), {vcol = 0.0, rim_col = Vector3.ZERO}), Vector3(0, -0.5, -80))
	for s: float in [-1.0, 1.0]:
		_box(root, Vector3(90, 46, 16), stone, Vector3(s * 72.0, 23, -110))
		MeshKit.hull(root, stone, [[0, 15, 13, 0.2], [44, 12, 11, 0.2], [50, 14.5, 13, 0.2], [58, 14.5, 13, 0.2]], Vector3(s * 34.0, 0, -104))
		MeshKit.hull(root, steel, [[58, 9, 8, 0.2], [66, 7, 6, 0.2]], Vector3(s * 34.0, 0, -104))
		for i in 3:
			_box(root, Vector3(5.5, 1.6, 0.6), _clay(AMBER, {glow = 1.0, vcol = 0.0}), Vector3(s * 34.0, 16.0 + i * 11.0, -91.5))
		for i in 7:
			_box(root, Vector3(5, 5, 17), stone, Vector3(s * (56.0 + i * 11.0), 48, -110))
	_box(root, Vector3(56, 12, 18), stone, Vector3(0, 50, -110))
	_box(root, Vector3(40, 2.4, 1.0), _clay(RED, {glow = 1.0, vcol = 0.0, gain = 0.85}), Vector3(0, 46.5, -100.5))
	# cahaya dari dalam gerbang membingkai kepala barisan
	_box(root, Vector3(58, 46, 0.5), _clay(PALE * 0.17, {glow = 1.0, vcol = 0.0, fog = Vector2(900, 1500)}), Vector3(0, 23, -132))
	_n.marks = []
	for i in 10:
		for x: float in [-13.0, 13.0]:
			_n.marks.append([_box(root, Vector3(0.6, 0.2, 7), _clay(PALE * 0.6, {vcol = 0.0}), Vector3(x, 0.1, 0)), i * 16.0])
	_n.beams = []
	for s: float in [-1.0, 1.0]:
		var b := _beam(root, 1.6, 20.0, 150.0, PALE, 0.5).get_parent() as Node3D
		b.position = Vector3(s * 34.0, 66, -100)
		_n.beams.append(b)
	var spots := []
	for row in 9:
		for x: float in [-30.0, -19.5, -9.0, 9.0, 19.5, 30.0]:
			spots.append(Vector3(x, 0, -2.0 - row * 13.0))
	_n.lead = _legion("B", spots, {gain = 2.7})
	_n.chief = _robot(root, "A", Vector3(0, 0, 13), 0.0, {gain = 3.0, amb = 0.2, fog = Vector2(400, 900)})
	_drift(root, 80, {tint = PALE * 0.6, box = Vector3(80, 7, 120), vel = Vector3(5, 0.6, 7), dot_size = Vector2(0.35, 0.35), power = 0.6}, Vector3(0, 3, -20))


## Kamera berjalan mundur bersama barisan; yang bergeser marka jalannya.
func _fortress_go(t: float, k: float) -> void:
	_look(Vector3(lerpf(-13, 11, k), lerpf(4.0, 17.0, k), lerpf(43, 47, k)), Vector3(0, lerpf(12.0, 9.0, k), 6), 40.0)
	var ph := t * 4.6
	var rig: Dictionary = _n.lead.rig
	_stride(rig, ph, 0.62)
	rig.armR.rotation = Vector3(-0.95, 0, 0)
	rig.armL.rotation = Vector3(0.45 * sin(ph), 0, -0.05)
	var c: Dictionary = _n.chief.rig
	_stride(c, ph, 0.58)
	c.armL.rotation = Vector3(-0.28 + 0.16 * sin(ph), 0, -0.1)
	c.armR.rotation = Vector3(-0.28 - 0.16 * sin(ph), 0, 0.1)
	# komandan menoleh ke arah penonton
	c.head.rotation.y = 0.32 * smoothstep(0.66, 0.74, k)
	_march(_n.lead)
	for e: Array in _n.marks:
		e[0].position.z = 45.0 - fposmod(e[1] + ph / TAU * 6.6, 160.0)
	for i in 2:
		_n.beams[i].rotation = Vector3(0.75 + 0.18 * sin(t * 0.5 + i * 2.0), 0, (0.42 * sin(t * 0.42 + i * PI)))


# --- 2044: Jakarta terbakar

func _zero_hour() -> void:
	_light.merge({key_dir = Vector3(-0.6, 0.35, -0.35), key_col = EMBER * 0.9, rim_col = EMBER * 0.7, amb = 0.13, lamp_r = 30.0, fog = Vector2(240, 620)}, true)
	var wall := _clay(Vector3(0.36, 0.33, 0.32), {win = Vector2(5.0, 6.0), lit = 0.04, burn = 0.8, vcol = 0.0, win_a = EMBER, win_b = AMBER, rim_col = EMBER * 0.2, key_col = EMBER * 0.35})
	var list := []
	for i in 46:
		var z := _rng.randf_range(-330, -120)
		var x := _rng.randf_range(-1.0, 1.0) * (70.0 - z * 0.42)
		if absf(x + 34.0) < 24.0 and z > -230.0:
			continue
		var h := _rng.randf_range(24, 105)
		list.append([Vector3(x, 0, z), _rng.randf_range(16, 30), h, 20.0])
		if _rng.randf() < 0.5:
			list.append([Vector3(x + _rng.randf_range(-5, 5), h, z), 8.0, _rng.randf_range(4, 16), 8.0])
	_blocks(list, wall)
	_box(root, Vector3(900, 1, 900), _clay(Vector3(0.3, 0.24, 0.2), {vcol = 0.0, pool = 60.0, rim_col = Vector3.ZERO}), Vector3(0, -0.5, -200))
	var m := _monas(root, _clay(Vector3(0.95, 0.85, 0.76), {amb = 0.4}), _clay(EMBER, {glow = 1.0, vcol = 0.0, gain = 1.2}))
	m.position = Vector3(-46, 0, -215)
	m.rotation_degrees = Vector3(0, 20, 11)
	var rubble := _clay(Vector3(0.46, 0.42, 0.4), {vcol = 0.0})
	for i in 46:
		var s := _rng.randf_range(1.0, 4.4)
		_box(root, Vector3(s * 1.5, s, s * 1.2), rubble, Vector3(_rng.randf_range(-40, 40), s * 0.2, _rng.randf_range(-46, 14)), Vector3(_rng.randf_range(-40, 40), _rng.randf_range(0, 180), _rng.randf_range(-40, 40)))
	_n.fires = []
	for p: Vector3 in [Vector3(-19, 0, -26), Vector3(26, 0, -52), Vector3(-44, 0, -84), Vector3(58, 0, -120)]:
		var s := 1.0 + absf(p.z) * 0.02
		_drift(root, 70, {tint = EMBER, tint_b = AMBER, box = Vector3(9, 17, 5) * s, vel = Vector3(1.5, 15, 0) * s, sway = Vector3(1.6, 0, 0) * s, dot_size = Vector2(1.5, 1.5) * s, twinkle = 0.5}, p + Vector3(0, 7.5 * s, 0))
	_drift(root, 150, {tint = EMBER, tint_b = AMBER, box = Vector3(80, 44, 60), vel = Vector3(6, 7, 0), sway = Vector3(3, 0, 2), dot_size = Vector2(0.36, 0.36), twinkle = 0.7}, Vector3(0, 20, -8))
	_n.hero = _robot(root, "A", Vector3(4.6, 0.4, 0), -0.75, {gain = 3.0, amb = 0.3})
	_n.squad = []
	for i in 4:
		_n.squad.append(_robot(root, "B", Vector3(0, 0, [-24.0, -34.0, -46.0, -60.0][i]), -PI / 2, {gain = 2.6}))
	_n.shots = _drift(root, 12, {tint = AMBER, tint_b = RED, box = Vector3(130, 3, 34), vel = Vector3(-170, 0, 0), dot_size = Vector2(0.4, 9.0), twinkle = 0.0}, Vector3(-20, 9, -40))
	_n.muzzle = _ball(root, 1.0, _clay(Vector3(1.0, 0.86, 0.5), {glow = 1.0, vcol = 0.0, gain = 1.4}), Vector3.ZERO, 8)
	_n.tracer = _beam(root, 0.16, 0.04, 34.0, AMBER, 0.9).get_parent()


func _zero_hour_go(t: float, k: float) -> void:
	var a := lerpf(0.5, -0.12, k)
	_look(Vector3(sin(a) * lerpf(42, 25, k), lerpf(12, 7.5, k), cos(a) * lerpf(42, 25, k)), Vector3(lerpf(-1.0, 3.0, k), lerpf(11.5, 9.2, k), -4), 42.0)
	var rig: Dictionary = _n.hero.rig
	var turn := smoothstep(0.8, 0.88, k)
	var c := fmod(t, 2.6)
	var fire := c < 1.1 and turn < 0.5 and t > 1.0
	var kick := absf(sin(t * 34.0)) if fire else 0.0
	rig.armR.rotation = Vector3(-1.42 + 0.05 * kick, 0.18 * sin(t * 0.8), 0) * (1.0 - 0.45 * turn)
	rig.armL.rotation = Vector3(-1.1, 0, 0.05) * (1.0 - 0.45 * turn)
	rig.inner.rotation.y = 0.18 * sin(t * 0.8) * (1.0 - turn)
	rig.inner.position.y = 0.12 * sin(t * 1.6)
	rig.head.rotation = Vector3(-0.05, lerpf(0.12 * sin(t * 0.8), 0.72, turn), 0)
	var mz: Node3D = rig.muzzle
	var on := fire and kick > 0.45
	_n.muzzle.visible = on
	_n.tracer.visible = on
	if on:
		var at := mz.global_position
		var dir := (mz.global_basis.z).normalized()
		_n.muzzle.position = at + dir * 0.8
		_n.muzzle.scale = Vector3.ONE * (0.4 + 0.5 * kick)
		_n.tracer.position = at
		_n.tracer.quaternion = Quaternion(Vector3.UP, dir)
	var glow := 0.55 + 0.25 * sin(t * 7.3) * sin(t * 4.1 + 1.0)
	_all("lamp_pos", mz.global_position if on else Vector3(-17, 9, -20))
	_all("lamp_col", Vector3(1.0, 0.8, 0.45) * 0.7 if on else EMBER * glow)
	_n.shots.material_override.set_shader_parameter("power", 1.0 if fmod(t, 1.7) < 0.8 else 0.0)
	for i in 4:
		var w: Dictionary = _n.squad[i]
		w.group.position.x = 60.0 - fposmod(i * 31.0 + t * 6.0, 124.0)
		_stride(w.rig, t * 4.4 + i * 1.7, 0.55)
		w.rig.armR.rotation.x = -1.25


# --- 2045: Mayor Gibran di atas Bandung

func _last_stand() -> void:
	_light.merge({key_dir = Vector3(-0.35, 0.3, -0.75), key_col = Vector3(1.0, 0.76, 0.45), rim_col = Vector3(0.95, 0.66, 0.34) * 0.8, amb = 0.12, fog = Vector2(700, 1300)}, true)
	var rock := _clay(Vector3(0.3, 0.28, 0.26), {rim_col = EMBER * 0.25})
	MeshKit.hull(root, rock, [[-34, 40, 26, 0.35, 3, 8], [-16, 26, 17, 0.35, 2, 4], [-5, 17, 11, 0.4, 1, 1], [-1.2, 10, 7.5, 0.45], [0, 7.4, 5.4, 0.45]])
	for i in 16:
		var s := _rng.randf_range(0.8, 2.6)
		var a := _rng.randf() * TAU
		_ball(root, s, rock, Vector3(cos(a) * _rng.randf_range(7, 15), -1.4 - s * 0.2, sin(a) * _rng.randf_range(5, 10)), 5)
	for i in 3:
		_ridge([-560.0, -430.0, -330.0][i], [22.0, -4.0, -34.0][i], [34.0, 26.0, 18.0][i], i * 2.3 + 0.7, _clay([Vector3(0.42, 0.3, 0.22), Vector3(0.2, 0.15, 0.12), Vector3.ZERO][i], {vcol = 0.0, amb = 0.7, key_col = Vector3.ZERO, rim_col = Vector3.ZERO}))
	_n.sun = _ball(root, 62.0, _clay(Vector3(1.0, 0.74, 0.36), {glow = 1.0, vcol = 0.0}), Vector3(212, 0, -640), 24)
	_n.halo = []
	for i in 3:
		_n.halo.append(_ball(root, 104.0 + i * 62.0, _clay(EMBER * [0.42, 0.24, 0.13][i], {glow = 1.0, vcol = 0.0}), Vector3(212 + i * 50, 0, -760 - i * 160), 24))
	# lampu terakhir Kota Bandung di lembah
	_drift(root, 520, {tint = AMBER, tint_b = PALE, box = Vector3(520, 3, 190), dot_size = Vector2(2.5, 2.5), power = 0.85, twinkle = 0.55}, Vector3(0, -64, -240))
	_drift(root, 60, {tint = PALE, box = Vector3(900, 260, 20), dot_size = Vector2(3, 3), power = 0.5, twinkle = 0.9}, Vector3(0, 300, -700))
	_drift(root, 70, {tint = EMBER, tint_b = AMBER, box = Vector3(60, 30, 40), vel = Vector3(9, 1.6, 0), sway = Vector3(0, 1.5, 2), dot_size = Vector2(0.24, 0.24), twinkle = 0.6}, Vector3(0, 10, -4))
	_n.hero = _gibran(root)
	_n.hero.g.rotation.y = PI + 0.15


func _last_stand_go(t: float, k: float) -> void:
	var a := lerpf(0.5, -0.33, k)
	var r := lerpf(36.0, 24.0, smoothstep(0.0, 1.0, k))
	_look(Vector3(sin(a) * r, lerpf(12.5, 9.2, k), cos(a) * r), Vector3(0, lerpf(8.2, 8.6, k), 0), 38.0)
	var rise := smoothstep(0.0, 1.0, k)
	_n.sun.position.y = lerpf(-30.0, 66.0, rise)
	for h: Node3D in _n.halo:
		h.position.y = lerpf(-40.0, 70.0, rise)
	var g: Dictionary = _n.hero
	g.up.position.y = 0.09 * sin(t * 1.5)
	g.up.rotation.x = 0.012 * sin(t * 1.5)
	g.head.rotation = Vector3(lerpf(0.3, -0.06, smoothstep(0.3, 0.55, k)), lerpf(0.0, 0.62, smoothstep(0.58, 0.8, k)), 0)
	_scarf(g, t)
