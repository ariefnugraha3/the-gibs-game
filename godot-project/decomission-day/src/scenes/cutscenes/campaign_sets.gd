extends "res://src/scenes/cutscenes/ascii_stage.gd"

## Adegan briefing helikopter, pembuka stage, dan upload yang gagal.


func _ground(tint: Vector3, y := -0.5, o := {}) -> MeshInstance3D:
	return _box(root, Vector3(1600, 1, 1600), _clay(tint, {vcol = 0.0, rim_col = Vector3.ZERO}.merged(o)), Vector3(0, y, 0))


func _lamp(tint := AMBER, gain := 1.1) -> ShaderMaterial:
	return _clay(tint, {glow = 1.0, vcol = 0.0, gain = gain})


func _stars(n: int, at: Vector3, span := Vector3(1400, 420, 30)) -> void:
	_drift(root, n, {tint = PALE, box = span, dot_size = Vector2(2.6, 2.6), power = 0.55, twinkle = 0.9}, at)


func _wheel(host: Node3D, r: float, w: float, at: Vector3, rubber: Material, rim: Material) -> Node3D:
	var n := _node(host, at)
	n.rotation.z = PI / 2.0
	var spin := _node(n)
	MeshKit.lathe(spin, rubber, [[0.0, -w], [r * 0.86, -w], [r, -w * 0.7], [r, w * 0.7], [r * 0.86, w], [0.0, w]], 14)
	MeshKit.lathe(spin, rim, [[0.0, -w * 1.1], [r * 0.5, -w * 1.1], [r * 0.5, w * 1.1], [0.0, w * 1.1]], 6)
	for i in 3:
		_box(spin, Vector3(r * 0.9, w * 2.3, r * 0.16), rubber, Vector3.ZERO, Vector3(0, i * 60.0, 0))
	return spin


# --- briefing helikopter

## Hidung menghadap +z, panjang 62 unit.
func _heli(host: Node3D) -> Dictionary:
	var g := _node(host)
	var skin := _clay(Vector3(0.8, 0.82, 0.84))
	var dark := _clay(Vector3(0.36, 0.38, 0.42))
	var glass := _clay(TEAL * 0.55, {vcol = 0.0, amb = 0.5, gain = 1.0})
	MeshKit.hull(g, skin, [[-12, 2.6, 2.4, 0.35, 0, 12.4], [-7, 5.0, 4.6, 0.35, 0, 10.8], [1, 5.7, 5.3, 0.35, 0, 10.0], [8, 5.3, 4.9, 0.35, 0, 9.6], [12.5, 3.8, 3.3, 0.35, 0, 8.6], [15.6, 1.4, 1.3, 0.3, 0, 7.6]], Vector3.ZERO, Vector3.ZERO, "z")
	MeshKit.hull(g, glass, [[4.5, 4.6, 2.2, 0.35, 0, 13.0], [8.5, 4.3, 2.4, 0.35, 0, 12.0], [12.2, 2.9, 1.7, 0.35, 0, 10.4], [14.0, 1.2, 0.8, 0.35, 0, 9.2]], Vector3.ZERO, Vector3.ZERO, "z")
	MeshKit.hull(g, dark, [[-10, 1.6, 1.4, 0.35, 0, 15.4], [-5, 3.4, 2.2, 0.35, 0, 15.8], [3, 3.2, 2.0, 0.35, 0, 15.8], [6, 1.6, 0.9, 0.35, 0, 15.2]], Vector3.ZERO, Vector3.ZERO, "z")
	MeshKit.limb(g, skin, Vector3(0, 12.6, -9), Vector3(0, 14.6, -36), 2.5, 1.0, 10)
	MeshKit.prism(g, skin, [Vector2(-31.5, 14.0), Vector2(-37.0, 24.0), Vector2(-40.0, 24.0), Vector2(-37.6, 13.4)], 0.9, Vector3.ZERO, Vector3.ZERO, 0.2, "x")
	_box(g, Vector3(12, 0.6, 3.2), skin, Vector3(0, 15.0, -31))
	_box(g, Vector3(11.7, 1.3, 12), _clay(AMBER, {vcol = 0.0, gain = 0.9}), Vector3(0, 7.4, 1.0))
	for s: float in [-1.0, 1.0]:
		MeshKit.tube(g, dark, [Vector3(s * 6, 0.6, -10), Vector3(s * 6, 0.4, 10), Vector3(s * 6, 2.0, 13.5)], 0.55, 6)
		for z: float in [-5.0, 6.0]:
			MeshKit.tube(g, dark, [Vector3(s * 6, 0.6, z), Vector3(s * 3.6, 5.4, z)], 0.45, 5)
	# kabin terang di balik pintu geser sisi +x
	_box(g, Vector3(0.5, 7.4, 8.4), _lamp(AMBER, 0.8), Vector3(5.5, 10.4, 0.4))
	var door := _box(g, Vector3(0.8, 7.8, 8.8), skin, Vector3(5.9, 10.4, 0.4))
	var rotor := _node(g, Vector3(0, 20.4, 0))
	MeshKit.limb(g, dark, Vector3(0, 16, 0), Vector3(0, 21, 0), 0.9, 0.7)
	_ball(rotor, 1.5, dark, Vector3.ZERO, 8)
	for i in 4:
		var b := _node(rotor)
		b.rotation.y = TAU * i / 4.0
		_box(b, Vector3(2.0, 0.3, 32), dark, Vector3(0, 0.2, 17), Vector3(1.5, 0, 0))
		_box(b, Vector3(2.1, 0.4, 2.4), _lamp(AMBER, 1.0), Vector3(0, -0.4, 32.5))
	_torus(rotor, 33.0, 0.16, _clay(PALE * 0.5, {vcol = 0.0, glow = 1.0}))
	var tail := _node(g, Vector3(-1.4, 18.0, -37.6))
	for i in 3:
		_box(tail, Vector3(0.4, 11, 0.9), dark, Vector3.ZERO, Vector3(i * 60.0, 0, 0))
	var red := _lamp(RED, 1.3)
	_ball(g, 0.8, red, Vector3(0, 24.8, -38.6), 6)
	_ball(g, 0.8, red, Vector3(0, 4.6, -4), 6)
	var beam := _beam(g, 0.8, 9.0, 74.0, PALE, 0.62).get_parent() as Node3D
	beam.position = Vector3(0, 5.6, 12)
	beam.rotation.x = 2.2
	return {g = g, rotor = rotor, tail = tail, door = door, beam = beam, red = red}


static func _spin(h: Dictionary, t: float) -> void:
	h.rotor.rotation.y = t * 19.0
	h.tail.rotation.x = t * 27.0
	h.red.set_shader_parameter("gain", 1.4 if fmod(t, 0.96) < 0.2 else 0.25)


func _night_city(n: int, near: float, far: float, tall: float, lit := 0.34) -> void:
	_blocks(_skyline(n, near, far, tall), _clay(Vector3(0.4, 0.43, 0.48), {win = Vector2(5.0, 6.0), lit = lit, vcol = 0.0, win_a = AMBER * 0.75, win_b = TEAL * 0.6}))


## Heli di atas Jakarta malam; kota bergeser di bawahnya.
func _heli_flight() -> void:
	_light.merge({key_dir = Vector3(0.5, 0.6, 0.6), key_col = Vector3(0.78, 0.84, 0.92) * 0.95, rim_col = Vector3(0.3, 0.36, 0.42), amb = 0.13, fog = Vector2(230, 640)}, true)
	_n.town = _node(root)
	var was := root
	root = _n.town
	var list := []
	for i in 190:
		var x := _rng.randf_range(-1.0, 1.0)
		var h := lerpf(16, 92, pow(_rng.randf(), 2.0))
		list.append([Vector3(x * 330.0, -150, _rng.randf_range(-900, 560)), _rng.randf_range(16, 34), h, _rng.randf_range(16, 34)])
	_blocks(list, _clay(Vector3(0.4, 0.43, 0.48), {win = Vector2(6.0, 7.0), lit = 0.42, vcol = 0.0, win_a = AMBER * 0.8, win_b = TEAL * 0.7}))
	root = was
	for x: float in [-70.0, 64.0]:
		_drift(root, 60, {tint = AMBER, tint_b = RED, box = Vector3(6, 2, 900), vel = Vector3(0, 0, -86), dot_size = Vector2(3.4, 3.4), twinkle = 0.0}, Vector3(x, -147, -60))
	_drift(root, 60, {tint = PALE * 0.5, box = Vector3(260, 90, 380), vel = Vector3(0, 0, -170), dot_size = Vector2(0.4, 26.0), power = 0.5, twinkle = 0.0}, Vector3(0, 6, 0))
	_stars(90, Vector3(0, 210, -760))
	_ball(root, 40.0, _lamp(PALE, 0.9), Vector3(-300, 190, -780), 20)
	_n.heli = _heli(root)


func _heli_flight_go(t: float, k: float) -> void:
	var a := lerpf(0.95, 0.32, k)
	_look(Vector3(sin(a) * 78.0, lerpf(4, 26, k), cos(a) * 78.0), Vector3(0, lerpf(9, 5, k), -6), 40.0)
	var h: Dictionary = _n.heli
	_spin(h, t)
	h.g.position = Vector3(3.0 * sin(t * 0.6), 2.0 * sin(t * 1.1), 0)
	h.g.rotation = Vector3(0.14 + 0.03 * sin(t * 0.8), 0.08 * sin(t * 0.4), -0.1 * sin(t * 0.6 + 0.6))
	h.beam.rotation = Vector3(2.35 + 0.2 * sin(t * 0.7), 0, 0.3 * sin(t * 0.9))
	_n.town.position.z = -t * 42.0


## Pindaian termal menara N.U.S.A.: titik panas di tiap lantai, dengan server di jantungnya.
func _heli_scan() -> void:
	_light.merge({key_dir = Vector3(-0.4, 0.5, 0.7), key_col = TEAL * 0.35, rim_col = TEAL * 0.6, amb = 0.07, fog = Vector2(300, 700)}, true)
	var frame := _clay(TEAL * 0.65, {vcol = 0.0, glow = 1.0, gain = 0.62})
	var slab := _clay(TEAL * 0.2, {vcol = 0.0, glow = 1.0, gain = 0.8})
	var tower := _node(root)
	_n.tower = tower
	for i in 11:
		_box(tower, Vector3(44, 0.7, 44), slab, Vector3(0, i * 9.0, 0))
		for s: float in [-1.0, 1.0]:
			_box(tower, Vector3(44, 0.7, 0.7), frame, Vector3(0, i * 9.0, s * 22))
			_box(tower, Vector3(0.7, 0.7, 44), frame, Vector3(s * 22, i * 9.0, 0))
	for x: float in [-22.0, 0.0, 22.0]:
		for z: float in [-22.0, 22.0]:
			_box(tower, Vector3(0.9, 92, 0.9), frame, Vector3(x, 45, z))
	MeshKit.tube(tower, frame, [Vector3(0, 90, 0), Vector3(0, 116, 0)], 0.6, 5)
	_n.hot = []
	for i in 34:
		var m := _lamp(EMBER if i % 3 else RED, 1.3)
		var n := _node(tower, Vector3(_rng.randf_range(-18, 18), 9.0 * _rng.randi_range(0, 9), _rng.randf_range(-18, 18)))
		_ball(n, 1.1, m, Vector3(0, 5.4, 0), 7)
		MeshKit.limb(n, m, Vector3(0, 4.6, 0), Vector3(0, 1.0, 0), 1.3, 0.8, 6)
		_n.hot.append([n, m, n.position])
	_n.core = _lamp(AMBER, 1.2)
	_n.box = _box(tower, Vector3(9, 7, 9), _n.core, Vector3(0, 40.8, 0))
	_n.ring = _node(tower)
	for r: float in [31.0, 33.5]:
		_torus(_n.ring, r, 0.35, _lamp(TEAL, 1.2))
	_box(_n.ring, Vector3(48, 0.3, 48), _clay(TEAL * 0.35, {vcol = 0.0, glow = 1.0}), Vector3.ZERO)
	for r: float in [40.0, 58.0, 80.0]:
		_torus(root, r, 0.3, slab, Vector3(0, -1, 0))
	_drift(root, 90, {tint = TEAL, box = Vector3(120, 130, 120), vel = Vector3(0, 9, 0), dot_size = Vector2(0.7, 0.7), power = 0.6}, Vector3(0, 50, 0))
	label = "KILL-SWITCH SERVER"


func _heli_scan_go(t: float, k: float) -> void:
	var c := smoothstep(0.55, 0.95, k)
	var a := 0.5 + t * 0.16
	_look(Vector3(sin(a) * lerpf(172, 118, c), lerpf(66, 58, c), cos(a) * lerpf(172, 118, c)), Vector3(0, lerpf(46, 38, c), 0), 40.0)
	var y := 45.0 - 47.0 * cos(t * 0.75)
	_n.ring.position.y = y
	for e: Array in _n.hot:
		var p: Vector3 = e[2]
		e[0].position = p + Vector3(2.5 * sin(t * 0.7 + p.x), 0, 2.5 * cos(t * 0.6 + p.z))
		e[1].set_shader_parameter("gain", 0.35 + 1.1 * exp(-absf(p.y + 4.0 - y) * 0.09))
	var on := smoothstep(0.18, 0.3, k)
	_n.core.set_shader_parameter("gain", lerpf(0.1, 1.1 + 0.3 * sin(t * 6.0), on))
	_n.box.rotation.y = -t * 0.8
	label = "KILL-SWITCH SERVER" if on > 0.5 else ""
	label_at = Vector3(0, 50.4, 0)


## Mendekati atap: tubuh gedung, lingkaran helipad, dan heli dilihat dari belakang.
func _heli_near() -> void:
	_light.merge({key_dir = Vector3(-0.55, 0.6, 0.55), key_col = Vector3(0.8, 0.85, 0.92) * 0.85, rim_col = Vector3(0.3, 0.36, 0.42), amb = 0.13, fog = Vector2(260, 760)}, true)
	_night_city(210, 190, 620, 150, 0.36)
	_ground(Vector3(0.1, 0.11, 0.13), -0.5, {pool = 520.0})
	var wall := _clay(Vector3(0.46, 0.48, 0.52), {win = Vector2(7.0, 8.0), lit = 0.2, vcol = 0.0, win_a = RED * 0.9, win_b = AMBER * 0.6})
	_box(root, Vector3(120, 190, 120), wall, Vector3(0, 95, 0))
	_box(root, Vector3(126, 5, 126), _clay(Vector3(0.6, 0.62, 0.66), {vcol = 0.0}), Vector3(0, 189, 0))
	_n.pad = _roof(Vector3(0, 191.6, 0))
	_stars(80, Vector3(0, 480, -860))
	_n.heli = _heli(root)


## Helipad dan rumah tangga di atap.
func _roof(at: Vector3) -> Node3D:
	var r := _node(root, at)
	var line := _clay(PALE, {vcol = 0.0, gain = 1.0})
	_box(r, Vector3(120, 0.4, 120), _clay(Vector3(0.24, 0.26, 0.29), {vcol = 0.0, rim_col = Vector3.ZERO}))
	_torus(r, 27.0, 0.9, line, Vector3(0, 0.3, 0))
	for s: float in [-1.0, 1.0]:
		_box(r, Vector3(3, 0.5, 20), line, Vector3(s * 7.5, 0.3, 0))
	_box(r, Vector3(14, 0.5, 3), line, Vector3(0, 0.3, 0))
	_n.edge = []
	for i in 12:
		var a := TAU * i / 12.0
		_n.edge.append(_ball(r, 0.9, _lamp(AMBER, 1.2), Vector3(cos(a) * 32, 0.9, sin(a) * 32), 6))
	return r


func _heli_near_go(t: float, k: float) -> void:
	var p := Vector3(lerpf(-54, -4, k), lerpf(262, 222, k), lerpf(150, 34, k))
	var h: Dictionary = _n.heli
	_spin(h, t)
	h.g.position = p + Vector3(0, 1.5 * sin(t * 1.2), 0)
	h.g.rotation = Vector3(lerpf(0.16, -0.1, smoothstep(0.5, 1.0, k)), PI - 0.35 + 0.25 * k, 0.08 * sin(t * 0.8))
	_look(p + Vector3(lerpf(34, 60, k), lerpf(26, 34, k), lerpf(86, 78, k)), Vector3(lerpf(-10, 0, k), lerpf(214, 200, k), lerpf(40, 0, k)), 42.0)
	for i in 12:
		_n.edge[i].visible = fmod(t * 2.0 - i / 12.0, 1.0) < 0.55


## Mendarat, pintu bergeser, lalu Gibran turun.
func _heli_land() -> void:
	_light.merge({key_dir = Vector3(0.55, 0.6, 0.55), key_col = Vector3(0.8, 0.85, 0.92) * 0.95, rim_col = Vector3(0.3, 0.36, 0.42), amb = 0.13, lamp_col = AMBER * 0.7, lamp_r = 30.0, fog = Vector2(150, 520)}, true)
	_roof(Vector3.ZERO)
	_night_city(170, 130, 480, 90, 0.36)
	for c in root.get_children():
		if c is MultiMeshInstance3D:
			c.position.y = -70.0
	_n.dust = _drift(root, 90, {tint = PALE * 0.6, box = Vector3(130, 9, 130), sway = Vector3(9, 1, 9), dot_size = Vector2(3.0, 3.0), power = 0.3, twinkle = 0.3}, Vector3(0, 4, 0))
	_stars(70, Vector3(0, 230, -700))
	_n.heli = _heli(root)
	_n.man = _gibran(root)


func _heli_land_go(t: float, _k: float) -> void:
	var down := smoothstep(0.0, 1.0, minf(1.0, t / 3.9))
	var out := clampf((t - 4.4) / 1.7, 0.0, 1.0)
	_look(Vector3(lerpf(72, 48, down), lerpf(16, 9.5, down), lerpf(34, 25, down)), Vector3(lerpf(0, 5, down), lerpf(30, 10.5, down), 0), 46.0)
	var h: Dictionary = _n.heli
	_spin(h, t)
	h.g.position = Vector3(0, lerpf(30, 0.2, down) + 0.3 * sin(t * 9.0) * (1.0 - down), 0)
	h.g.rotation = Vector3(0.05 * sin(PI * down), 0, -0.05 * sin(PI * down))
	h.beam.visible = down < 0.9
	h.door.position.z = 0.4 - 9.2 * smoothstep(4.0, 5.0, t)
	_n.dust.material_override.set_shader_parameter("power", 0.4 * smoothstep(0.35, 0.9, down))
	_n.dust.material_override.set_shader_parameter("vel", Vector3(0, 2, 0))
	var g: Dictionary = _n.man
	var hop := sin(PI * clampf(out * 2.2, 0.0, 1.0))
	g.g.visible = t > 4.3
	_run(g, t * 7.0, 0.55 * smoothstep(0.3, 0.5, out))
	g.g.position = Vector3(lerpf(4.5, 21.0, smoothstep(0.0, 1.0, out)), lerpf(5.6, 0.2, clampf(out * 2.2, 0.0, 1.0)) + 1.3 * hop, 0.4)
	g.g.rotation.y = PI / 2.0
	_scarf(g, t, 2.4)
	_all("lamp_pos", Vector3(9, 11, 0.4))
	_all("lamp_col", AMBER * 0.8 * smoothstep(4.0, 5.0, t))


## Lari ke pintu tangga; heli menunggu di belakang.
func _heli_run() -> void:
	_light.merge({key_dir = Vector3(-0.4, 0.55, 0.7), key_col = Vector3(0.84, 0.86, 0.9) * 0.9, rim_col = Vector3(0.34, 0.4, 0.46), amb = 0.13, lamp_col = AMBER * 0.8, lamp_r = 44.0, lamp_pos = Vector3(0, 15, 52), fog = Vector2(120, 520)}, true)
	var r := _roof(Vector3(0, 0, -50))
	_box(r, Vector3(220, 0.3, 240), _clay(Vector3(0.24, 0.26, 0.29), {vcol = 0.0, rim_col = Vector3.ZERO}), Vector3(0, -0.2, 60))
	_night_city(170, 170, 520, 110, 0.36)
	for c in root.get_children():
		if c is MultiMeshInstance3D:
			c.position.y = -60.0
	_drift(root, 90, {tint = PALE * 0.6, box = Vector3(110, 10, 120), vel = Vector3(2, 0.5, 16), sway = Vector3(3, 0, 0), dot_size = Vector2(0.8, 0.8), power = 0.5}, Vector3(0, 5, 0))
	_stars(70, Vector3(0, 230, -700))
	_n.heli = _heli(root)
	_n.heli.g.position = Vector3(0, 0.2, -50)
	_n.heli.beam.visible = false
	_n.heli.door.position.z = -8.8
	var steel := _clay(Vector3(0.6, 0.62, 0.66), {vcol = 0.0})
	for s: float in [-1.0, 1.0]:
		_box(root, Vector3(3, 22, 3), steel, Vector3(s * 9.0, 11, 60))
	_box(root, Vector3(21, 3, 3), steel, Vector3(0, 23, 60))
	_n.man = _gibran(root)


func _heli_run_go(t: float, k: float) -> void:
	var u := minf(1.0, t / 5.3)
	var z := lerpf(-28.0, 74.0, u)
	_look(Vector3(lerpf(9, 2.5, k), lerpf(6, 8.5, k), lerpf(26, 104, smoothstep(0.0, 1.0, u))), Vector3(lerpf(-4, 0, k), lerpf(9, 9.5, k), z - 10.0), lerpf(46, 40, k))
	_spin(_n.heli, t)
	_run(_n.man, t * 9.4, 0.85)
	_n.man.g.position.z = z
	_scarf(_n.man, t, 1.8)


# --- kereta: depo malam (stage 5) dan stasiun Bandung (stage 6)

## Lokomotif lapis baja, moncong menghadap +z, panjang 104 unit.
func _loco(host: Node3D, awake: bool) -> Dictionary:
	var g := _node(host)
	var skin := _clay(Vector3(0.62, 0.65, 0.68))
	var dark := _clay(Vector3(0.32, 0.34, 0.38))
	var body := _clay(Vector3(0.5, 0.53, 0.56))
	MeshKit.prism(g, body, [Vector2(-52, 3.5), Vector2(-52, 25), Vector2(26, 25), Vector2(40, 20), Vector2(51, 11), Vector2(52, 4.5), Vector2(48, 3.5)], 24.0, Vector3.ZERO, Vector3.ZERO, 1.4, "x")
	MeshKit.prism(g, skin, [Vector2(30, 23.6), Vector2(41, 19.6), Vector2(46, 15.2), Vector2(43, 14.6), Vector2(30, 18)], 18.0, Vector3(0, 0.7, 0), Vector3.ZERO, 0.3, "x")
	var glass := _clay(TEAL * (0.9 if awake else 0.22), {vcol = 0.0, glow = 0.7})
	_box(g, Vector3(17, 4.6, 0.8), glass, Vector3(0, 18.6, 43.2), Vector3(-42, 0, 0))
	_box(g, Vector3(25, 1.6, 74), _clay(AMBER, {vcol = 0.0, gain = 0.85}), Vector3(0, 9.0, -14))
	for i in 7:
		_box(g, Vector3(25.2, 13, 1.0), dark, Vector3(0, 16.5, 20.0 - i * 11.0))
	for i in 5:
		_box(g, Vector3(12, 2.6, 8), dark, Vector3(0, 26, 12.0 - i * 14.0))
	MeshKit.prism(g, dark, [Vector2(-12.6, 1.2), Vector2(12.6, 1.2), Vector2(9, 7.5), Vector2(-9, 7.5)], 3.0, Vector3(0, 0, 52), Vector3.ZERO, 0.4)
	for i in 6:
		for s: float in [-1.0, 1.0]:
			MeshKit.lathe(g, dark, [[0.0, -1.0], [3.4, -1.0], [3.4, 1.0], [0.0, 1.0]], 12, Vector3(s * 9.6, 3.4, 36.0 - i * 15.0), Vector3(0, 0, 90))
	var eye := _lamp(PALE, 1.4 if awake else 0.12)
	for s: float in [-1.0, 1.0]:
		_box(g, Vector3(4.6, 2.2, 1.0), eye, Vector3(s * 7.6, 11.6, 50.6))
	var beams := []
	for s: float in [-1.0, 1.0]:
		var b := _beam(g, 1.0, 9.0, 100.0, PALE, 0.2 if awake else 0.0).get_parent() as Node3D
		b.position = Vector3(s * 7.6, 11.6, 51)
		b.rotation.x = PI / 2.0 + 0.05
		b.visible = awake
		beams.append(b)
	return {g = g, eye = eye, glass = glass, beams = beams}


func _boxcar(host: Node3D, z: float) -> void:
	var skin := _clay(Vector3(0.44, 0.46, 0.5))
	var dark := _clay(Vector3(0.26, 0.28, 0.31))
	MeshKit.prism(host, skin, [Vector2(-11.5, 4), Vector2(-11.5, 21), Vector2(-9, 24), Vector2(9, 24), Vector2(11.5, 21), Vector2(11.5, 4)], 92.0, Vector3(0, 0, z), Vector3.ZERO, 0.8)
	for i in 9:
		_box(host, Vector3(24, 17, 1.0), dark, Vector3(0, 12.5, z - 42.0 + i * 10.5))
	_box(host, Vector3(18, 2.4, 80), dark, Vector3(0, 2.6, z))


func _rails(x: float, len_: float, mid := 0.0) -> void:
	var steel := _clay(PALE * 0.8, {vcol = 0.0})
	for s: float in [-1.0, 1.0]:
		_box(root, Vector3(1.0, 1.0, len_), steel, Vector3(x + s * 7.0, 0.3, mid))
	var ties := []
	for i in int(len_ / 9.0):
		ties.append([Vector3(x, -0.5, mid - len_ * 0.5 + i * 9.0), 21.0, 0.6, 3.0])
	_blocks(ties, _clay(Vector3(0.28, 0.23, 0.19), {vcol = 0.0, rim_col = Vector3.ZERO}))


## Kereta militer mati di jalur depo; penjaga berpatroli, Gibran mengintip dari balik peti.
func _depot() -> void:
	_light.merge({key_dir = Vector3(-0.55, 0.6, 0.5), key_col = Vector3(0.8, 0.86, 0.92) * 0.75, rim_col = Vector3(0.32, 0.38, 0.44), amb = 0.1, lamp_col = AMBER * 0.7, lamp_r = 62.0, lamp_pos = Vector3(34, 40, 8), fog = Vector2(110, 360)}, true)
	_ground(Vector3(0.15, 0.16, 0.18), -1.0, {pool = 300.0})
	_rails(0.0, 460.0, -60.0)
	_rails(-42.0, 460.0, -60.0)
	_n.train = _loco(root, false)
	for i in 3:
		_boxcar(root, -101.0 - i * 96.0)
	var deck := _clay(Vector3(0.34, 0.35, 0.37), {vcol = 0.0})
	_box(root, Vector3(44, 5, 420), deck, Vector3(38, 1.5, -90))
	_box(root, Vector3(1.6, 0.6, 420), _clay(AMBER, {vcol = 0.0, gain = 0.8}), Vector3(18, 4.2, -90))
	var steel := _clay(Vector3(0.44, 0.47, 0.52))
	for i in 6:
		var z := 46.0 - i * 46.0
		MeshKit.tube(root, steel, [Vector3(56, 4, z), Vector3(56, 42, z), Vector3(48, 51, z), Vector3(-66, 58, z)], 1.0, 6)
		_box(root, Vector3(9, 1.0, 3), _lamp(AMBER, 1.1 if i != 2 else 0.1), Vector3(34, 49, z))
		if i != 2:
			var b := _beam(root, 2.0, 15.0, 44.0, AMBER, 0.24).get_parent() as Node3D
			b.position = Vector3(34, 48, z)
			b.rotation.x = PI
	var crate := _clay(Vector3(0.46, 0.35, 0.2))
	for e: Array in [[30, -22, 11], [44, -30, 14], [32, -76, 12], [48, -84, 9], [30, 70, 13], [45, 60, 10], [33, 84, 9]]:
		_box(root, Vector3(e[2], e[2], e[2]), crate, Vector3(e[0], 4.0 + e[2] * 0.5, e[1]), Vector3(0, _rng.randf_range(-20, 20), 0))
		_box(root, Vector3(e[2] * 1.04, 1.2, e[2] * 1.04), steel, Vector3(e[0], 4.0 + e[2] * 0.5, e[1]))
	_n.guard = []
	for i in 5:
		var r := _robot(root, ["B", "C", "C", "A", "C"][i], Vector3.ZERO, 0.0, {gain = 2.6})
		var torch := _beam(r.group, 0.5, 6.5, 40.0, RED, 0.5).get_parent() as Node3D
		torch.position = Vector3(0, 10.5, 1.4)
		torch.rotation.x = PI / 2.0 + 0.16
		_n.guard.append([r, [36.0, 28.0, -21.0, 40.0, -20.0][i], [10.0, -52.0, 30.0, -100.0, -60.0][i], 4.0 if i in [0, 1, 3] else 0.0])
	_drift(root, 90, {tint = PALE * 0.6, box = Vector3(130, 50, 240), vel = Vector3(2, 0.5, 3), dot_size = Vector2(0.6, 0.6), power = 0.45}, Vector3(10, 26, -20))
	# peti besar dan Gibran di latar depan
	_box(root, Vector3(20, 15, 16), crate, Vector3(33, 7.5, 124))
	_box(root, Vector3(21, 1.4, 17), steel, Vector3(33, 11, 124))
	_n.man = _gibran(root)
	_n.man.g.position = Vector3(17, 0, 126)
	_n.man.g.rotation.y = PI + 0.12


func _depot_go(t: float, k: float) -> void:
	var c := smoothstep(0.35, 0.95, k)
	_look(Vector3(lerpf(-34, 25, c), lerpf(34, 13.5, c), lerpf(96, 156, c)), Vector3(lerpf(6, 9, c), lerpf(12, 13.5, c), lerpf(-20, 20, c)), 42.0)
	for i in 5:
		var e: Array = _n.guard[i]
		var r: Dictionary = e[0]
		var w: float = t * 0.32 + i * 0.7
		var dir := signf(cos(w))
		r.group.position = Vector3(e[1], e[3], e[2] + 26.0 * sin(w))
		r.group.rotation.y = lerp_angle(r.group.rotation.y, 0.0 if dir > 0.0 else PI, 0.12)
		_stride(r.rig, t * 3.4 + i, 0.42)
		r.rig.head.rotation.y = 0.5 * sin(t * 0.9 + i)
	var h: Dictionary = _n.man
	_lean(h, 0.3 - 0.16 * smoothstep(0.7, 0.9, k) + 0.02 * sin(t * 2.0))
	h.head.rotation = Vector3(-0.1, 0.4 * sin(t * 0.7), 0)
	_scarf(h, t, 0.7)
	# lampu depan kereta berkedip lemah: masih ada harapan
	var blink := 1.0 if fmod(t, 1.9) < 0.12 or absf(fmod(t, 1.9) - 0.3) < 0.05 else 0.12
	_n.train.eye.set_shader_parameter("gain", blink if k > 0.45 else 0.12)


func _hall(z0: float, n: int) -> void:
	var steel := _clay(Vector3(0.5, 0.53, 0.58))
	for i in n:
		var z := z0 - i * 44.0
		var arc := []
		for j in 13:
			var a := PI * j / 12.0
			arc.append(Vector3(cos(a) * 88.0, 26.0 + sin(a) * 52.0, z))
		MeshKit.tube(root, steel, arc, 1.3, 6)
		for s: float in [-1.0, 1.0]:
			MeshKit.tube(root, steel, [Vector3(s * 88, 0, z), Vector3(s * 88, 27, z)], 1.8, 6)
			_box(root, Vector3(3, 1.2, 12), _lamp(AMBER, 1.0), Vector3(s * 44, 62, z))


## Kereta Gibran masuk dan mengerem di stasiun.
func _bandung_rail() -> void:
	_light.merge({key_dir = Vector3(0.5, 0.6, 0.55), key_col = Vector3(0.92, 0.88, 0.82) * 0.8, rim_col = Vector3(0.34, 0.36, 0.4), amb = 0.11, fog = Vector2(130, 430)}, true)
	_ground(Vector3(0.15, 0.15, 0.17), -1.0, {pool = 420.0})
	_rails(0.0, 640.0, -150.0)
	_rails(-40.0, 640.0, -150.0)
	_box(root, Vector3(46, 5, 640), _clay(Vector3(0.36, 0.37, 0.39), {vcol = 0.0}), Vector3(38, 1.5, -150))
	_box(root, Vector3(1.8, 0.6, 640), _clay(AMBER, {vcol = 0.0, gain = 0.9}), Vector3(17.6, 4.2, -150))
	_hall(40.0, 8)
	var crate := _clay(Vector3(0.44, 0.33, 0.2))
	for i in 7:
		var s := _rng.randf_range(8, 13)
		_box(root, Vector3(s, s, s), crate, Vector3(_rng.randf_range(34, 54), 4.0 + s * 0.5, 20.0 - i * 36.0), Vector3(0, _rng.randf_range(-30, 30), 0))
	_n.train = _loco(root, true)
	_boxcar(_n.train.g, -101.0)
	_n.steam = _drift(root, 90, {tint = PALE * 0.8, box = Vector3(54, 26, 70), vel = Vector3(2, 9, 2), sway = Vector3(5, 0, 3), dot_size = Vector2(2.6, 2.6), power = 0.3, twinkle = 0.2}, Vector3.ZERO)
	_n.spark = _drift(root, 50, {tint = AMBER, tint_b = EMBER, box = Vector3(30, 6, 60), vel = Vector3(0, 6, -40), dot_size = Vector2(0.6, 0.6)}, Vector3.ZERO)


func _bandung_rail_go(t: float, k: float) -> void:
	var u := clampf(t / 3.6, 0.0, 1.0)
	var z := lerpf(-250.0, 8.0, 1.0 - pow(1.0 - u, 2.2))
	_n.train.g.position.z = z
	_n.steam.position = Vector3(0, 12, z + 40.0)
	_n.steam.material_override.set_shader_parameter("power", 0.1 + 0.3 * smoothstep(0.6, 1.0, u))
	_n.spark.position = Vector3(0, 2, z)
	_n.spark.material_override.set_shader_parameter("power", 1.0 - smoothstep(0.75, 1.0, u))
	_look(Vector3(lerpf(-24, -33, k), lerpf(7, 13, k), lerpf(98, 116, k)), Vector3(lerpf(3, 6, k), lerpf(18, 19, k), 0), 46.0)
	for b: Node3D in _n.train.beams:
		b.rotation.x = PI / 2.0 + 0.05


## Bandung dikepung: markas di tengah kota dan lorong rahasia di bawah tanah menuju ke sana.
func _bandung_city() -> void:
	_light.merge({key_dir = Vector3(-0.5, 0.5, 0.6), key_col = Vector3(0.8, 0.82, 0.88) * 0.6, rim_col = EMBER * 0.3, amb = 0.12, fog = Vector2(420, 1000)}, true)
	for i in 2:
		_ridge([-520.0, -430.0][i], [96.0, 56.0][i], [64.0, 44.0][i], i * 2.9 + 0.4, _clay([Vector3(0.24, 0.27, 0.31), Vector3(0.15, 0.17, 0.2)][i], {vcol = 0.0, amb = 0.8, key_col = Vector3.ZERO, rim_col = Vector3.ZERO, fog = Vector2(900, 1500)}))
	var list := []
	while list.size() < 230:
		var p := Vector3(_rng.randf_range(-330, 330), 0, _rng.randf_range(-330, 60))
		if Vector2(p.x - 90.0, p.z + 110.0).length() < 52.0:
			continue
		list.append([p, _rng.randf_range(12, 26), lerpf(9, 46, pow(_rng.randf(), 2.4)), _rng.randf_range(12, 26)])
	_blocks(list, _clay(Vector3(0.42, 0.42, 0.44), {win = Vector2(5.0, 5.0), lit = 0.08, burn = 0.55, vcol = 0.0, win_a = EMBER, win_b = AMBER}))
	# tepi kota terpotong; lapisan tanah di bawahnya terlihat
	_box(root, Vector3(700, 3, 420), _clay(Vector3(0.24, 0.24, 0.25), {vcol = 0.0, rim_col = Vector3.ZERO}), Vector3(0, -1.6, -140))
	for i in 5:
		_box(root, Vector3(700, 15.4, 2), _clay(Vector3(0.3, 0.22, 0.15) * (0.66 - i * 0.1), {vcol = 0.0, amb = 0.5, rim_col = Vector3.ZERO}), Vector3(0, -11.0 - i * 16.0, 69))
	# markas
	var steel := _clay(Vector3(0.75, 0.78, 0.82), {amb = 0.3})
	MeshKit.hull(root, steel, [[0, 26, 26, 0.2], [30, 22, 22, 0.2], [34, 17, 17, 0.2], [82, 13, 13, 0.2], [86, 16, 16, 0.2], [92, 16, 16, 0.2]], Vector3(90, 0, -110))
	MeshKit.tube(root, steel, [Vector3(90, 92, -110), Vector3(90, 132, -110)], 1.4, 6)
	_n.beacon = _lamp(TEAL, 1.3)
	_ball(root, 4.2, _n.beacon, Vector3(90, 134, -110), 10)
	for i in 4:
		_box(root, Vector3(27, 1.6, 27), _n.beacon, Vector3(90, 42.0 + i * 11.0, -110))
	_n.wave = []
	for i in 3:
		var m := _lamp(TEAL, 0.8)
		_n.wave.append([_torus(root, 10.0, 0.3, m, Vector3(90, 134, -110)), m])
	# lorong servis: titik cahaya mengalir dari stasiun ke markas
	_n.path = []
	var way := [Vector3(-190, 4, 71), Vector3(-190, -34, 71), Vector3(-40, -40, 71), Vector3(60, -34, 71), Vector3(90, -30, 71), Vector3(90, 2, 71)]
	for i in 5:
		var a: Vector3 = way[i]
		var b: Vector3 = way[i + 1]
		var n := int(a.distance_to(b) / 8.0)
		for j in n:
			var m := _lamp(AMBER, 0.2)
			_box(root, Vector3(3.6, 3.6, 1), m, a.lerp(b, float(j) / n))
			_n.path.append(m)
	_box(root, Vector3(70, 13, 20), _clay(Vector3(0.66, 0.66, 0.68), {win = Vector2(9, 13), lit = 0.8, vcol = 0.0, win_a = AMBER}), Vector3(-190, 6.5, 56))
	var red := _drift(root, 210, {tint = RED, tint_b = EMBER, box = Vector3(560, 1, 330), sway = Vector3(9, 0, 9), dot_size = Vector2(2.6, 2.6), power = 1.0, twinkle = 0.5}, Vector3(0, 5, -110))
	red.position.z = -110
	for i in 5:
		_drift(root, 34, {tint = EMBER, tint_b = AMBER, box = Vector3(22, 48, 14), vel = Vector3(5, 26, 0), dot_size = Vector2(3, 3)}, Vector3([-250.0, -90.0, 10.0, 190.0, 280.0][i], 24, [-60.0, -190.0, -30.0, -210.0, -20.0][i]))
	label = "HEADQUARTERS"
	label_at = Vector3(90, 150, -110)


func _bandung_city_go(t: float, k: float) -> void:
	_look(Vector3(lerpf(-120, 40, k), lerpf(60, 74, k), lerpf(300, 268, k)), Vector3(lerpf(-60, 30, k), lerpf(26, 34, k), -30), 46.0)
	_n.beacon.set_shader_parameter("gain", 0.9 + 0.5 * sin(t * 3.0))
	for i in 3:
		var w := fmod(t * 0.5 + i / 3.0, 1.0)
		_n.wave[i][0].scale = Vector3.ONE * (0.6 + 7.0 * w)
		_n.wave[i][1].set_shader_parameter("gain", 0.9 * (1.0 - w))
	var n: int = _n.path.size()
	var head := clampf(k * 1.5, 0.0, 1.0) * n
	for i in n:
		var on := 0.55 + 0.6 * pow(0.5 + 0.5 * sin(i * 0.55 - t * 7.0), 3.0) if i < head else 0.1
		_n.path[i].set_shader_parameter("gain", on)


## Drive kill-switch di tangan.
func _bandung_man() -> void:
	_light.merge({key_dir = Vector3(-0.5, 0.55, 0.65), key_col = Vector3(0.95, 0.88, 0.78) * 0.85, rim_col = Vector3(0.4, 0.44, 0.5), amb = 0.14, lamp_col = TEAL * 0.8, lamp_r = 7.0, fog = Vector2(60, 300)}, true)
	_box(root, Vector3(150, 1, 400), _clay(Vector3(0.34, 0.35, 0.37), {vcol = 0.0, rim_col = Vector3.ZERO, fog = Vector2(40, 260)}), Vector3(30, -0.5, -120))
	_box(root, Vector3(1.8, 0.4, 400), _clay(AMBER, {vcol = 0.0, gain = 0.9, fog = Vector2(40, 260)}), Vector3(-17, 0.2, -120))
	_hall(-20.0, 6)
	var tr := _loco(root, true)
	tr.g.position = Vector3(-36, -4, -62)
	_drift(root, 60, {tint = PALE * 0.8, box = Vector3(70, 24, 50), vel = Vector3(2, 7, 0), sway = Vector3(5, 0, 3), dot_size = Vector2(1.8, 1.8), power = 0.22, twinkle = 0.2}, Vector3(-30, 9, -10))
	_n.man = _gibran(root, false)
	_n.man.g.rotation.y = 0.2
	var hand: Node3D = _n.man.arms[1][2]
	_n.drive = _node(hand, Vector3(0, -0.9, 0.5))
	_n.glow = _lamp(TEAL, 1.4)
	_box(_n.drive, Vector3(1.5, 0.45, 2.3), _clay(PALE, {vcol = 0.0}))
	_box(_n.drive, Vector3(0.9, 0.6, 1.5), _n.glow)
	_drift(_n.drive, 26, {tint = TEAL, tint_b = PALE, box = Vector3(4, 7, 4), vel = Vector3(0, 2.4, 0), dot_size = Vector2(0.2, 0.2)}, Vector3(0, -3, 0))


func _bandung_man_go(t: float, k: float) -> void:
	var up := smoothstep(0.45, 0.7, k)
	_look(Vector3(lerpf(9, 5, k), lerpf(9.5, 8.6, k), lerpf(25, 19, k)), Vector3(lerpf(-1.4, -1.0, k), lerpf(8.4, 8.6, k), 0), 38.0)
	var h: Dictionary = _n.man
	_lean(h, lerpf(0.07, 0.0, up) + 0.01 * sin(t * 1.8))
	h.head.rotation = Vector3(lerpf(0.42, -0.04, up), lerpf(-0.24, 0.16, up), 0)
	h.arms[1][0].rotation = Vector3(lerpf(-0.75, -0.6, up), 0.0, 0.1)
	h.arms[1][1].rotation.x = -1.5 + 0.03 * sin(t * 1.8)
	h.arms[0][0].rotation = Vector3(0.08, 0, -0.16)
	h.arms[0][1].rotation.x = -0.3
	_scarf(h, t, 0.8)
	_n.glow.set_shader_parameter("gain", 1.1 + 0.35 * sin(t * 4.0))
	_all("lamp_pos", _n.drive.global_position + Vector3(0, 0.5, 1.0))


# --- jalan layang Pasupati di malam hujan (stage 7)

func _car(host: Node3D, mat: Material, tall := 0.0) -> void:
	MeshKit.prism(host, mat, [Vector2(-16, 1.6), Vector2(-16, 6.2), Vector2(-9 - tall, 7.4), Vector2(-6 - tall, 11.0 + tall), Vector2(5, 11.0 + tall), Vector2(9, 7.0), Vector2(16, 5.8), Vector2(16, 1.6)], 13.0, Vector3.ZERO, Vector3.ZERO, 0.6, "x")
	for z: float in [-10.0, 10.0]:
		_box(host, Vector3(14, 4.6, 5), _clay(Vector3(0.16, 0.16, 0.17), {vcol = 0.0}), Vector3(0, 2.3, z))


func _span(wet: bool) -> void:
	_box(root, Vector3(190, 6, 1500), _clay(Vector3(0.2, 0.21, 0.24), {vcol = 0.0, rim_col = Vector3.ZERO, fog = Vector2(160, 760)}), Vector3(0, -3, -560))
	var paint := _clay(PALE * 0.75, {vcol = 0.0, fog = Vector2(160, 620)})
	var dash := []
	for i in 34:
		for x: float in [-70.0, -49.0, -28.0, 28.0, 49.0, 70.0]:
			dash.append([Vector3(x, 0, 120.0 - i * 32.0), 1.1, 0.25, 15.0])
	_blocks(dash, paint)
	for x: float in [-7.0, 7.0, -88.0, 88.0]:
		_box(root, Vector3(1.0, 0.3, 1500), paint, Vector3(x, 0.1, -560))
	var wall := _clay(Vector3(0.52, 0.54, 0.58), {vcol = 0.0, fog = Vector2(200, 800)})
	for s: float in [-1.0, 1.0]:
		_box(root, Vector3(3, 9, 1500), wall, Vector3(s * 95, 4.5, -560))
	_box(root, Vector3(9, 2.4, 1500), wall, Vector3(0, 1.2, -560))
	# pilon dan kabelnya
	var stone := _clay(Vector3(0.86, 0.86, 0.88), {amb = 0.3, fog = Vector2(700, 1300)})
	MeshKit.hull(root, stone, [[0, 9, 13, 0.2], [70, 6.5, 9, 0.2], [205, 4.4, 6, 0.2], [212, 6, 7.4, 0.2], [230, 5, 6.4, 0.2]], Vector3(0, 0, -430))
	_n.crown = _lamp(RED, 1.3)
	_box(root, Vector3(11, 4, 13), _n.crown, Vector3(0, 218, -430))
	var rope := _clay(PALE * 0.95, {vcol = 0.0, amb = 0.5, fog = Vector2(700, 1300)})
	for i in 7:
		for s: float in [-1.0, 1.0]:
			MeshKit.limb(root, rope, Vector3(0, 200.0 - i * 9.0, -430), Vector3(0, 2, -430.0 + s * (330.0 - i * 38.0)), 0.8, 0.8, 5)
	var steel := _clay(Vector3(0.44, 0.47, 0.52))
	for i in 7:
		var z := 30.0 - i * 105.0
		for s: float in [-1.0, 1.0]:
			MeshKit.tube(root, steel, [Vector3(s * 95, 6, z), Vector3(s * 95, 58, z), Vector3(s * 74, 63, z)], 0.9, 6)
			_box(root, Vector3(11, 1.4, 4), _lamp(AMBER, 1.1 if (i * 3 + int(s)) % 4 else 0.1), Vector3(s * 72, 62, z))
	var town := []
	for i in 230:
		var s := -1.0 if i % 2 else 1.0
		var z := _rng.randf_range(-900, 60)
		town.append([Vector3(s * _rng.randf_range(135, 520), -70, z), _rng.randf_range(26, 54), lerpf(40, 190, pow(_rng.randf(), 2.0)), _rng.randf_range(26, 54)])
	_blocks(town, _clay(Vector3(0.34, 0.36, 0.42), {win = Vector2(8.0, 9.0), lit = 0.2, burn = 0.12, vcol = 0.0, win_a = AMBER * 0.7, win_b = RED * 0.7, fog = Vector2(420, 1050)}))
	if wet:
		_drift(root, 260, {tint = Vector3(0.6, 0.68, 0.78), box = Vector3(200, 130, 240), vel = Vector3(-26, -190, 0), dot_size = Vector2(0.28, 8.0), power = 0.55, twinkle = 0.0}, Vector3(0, 56, 0))
	var dead := _clay(Vector3(0.4, 0.41, 0.44))
	for e: Array in [[-58, -70, 0.3, 0], [-22, -118, -0.5, 1], [40, -96, 1.2, 3], [62, -160, 0.1, 0], [-68, -210, -0.2, 4], [20, -236, 0.9, 0], [-36, -290, 0.2, 0], [54, -318, -0.7, 2], [-60, -380, 1.4, 0]]:
		var c := _node(root, Vector3(e[0], 0, e[1]))
		c.rotation.y = e[2]
		_car(c, dead, e[3])
	for e: Array in [[-22, -118], [54, -318]]:
		_drift(root, 44, {tint = EMBER, tint_b = AMBER, box = Vector3(13, 26, 13), vel = Vector3(-3, 20, 0), dot_size = Vector2(2.0, 2.0)}, Vector3(e[0], 18, e[1]))


func _storm(t: float) -> float:
	var f := maxf(exp(-fposmod(t - 1.3, 4.7) * 7.0), 0.7 * exp(-fposmod(t - 1.55, 4.7) * 9.0))
	return f


func _deck() -> void:
	_light.merge({key_dir = Vector3(-0.5, 0.65, 0.55), key_col = Vector3(0.72, 0.8, 0.95) * 0.75, rim_col = Vector3(0.3, 0.36, 0.46), amb = 0.1, fog = Vector2(220, 760)}, true)
	_span(true)
	_n.bots = []
	for i in 7:
		_n.bots.append([_robot(root, ["C", "B", "C", "A", "C", "C", "B"][i], Vector3([-40.0, 14.0, 60.0, -14.0, 36.0, -66.0, 76.0][i], 0, [-160.0, -178.0, -205.0, -226.0, -262.0, -256.0, -120.0][i]), 0.0, {gain = 3.0}), i * 1.3])
	_n.man = _gibran(root)
	_n.man.g.rotation.y = PI


func _deck_go(t: float, k: float) -> void:
	var c := smoothstep(0.0, 0.9, k)
	_look(Vector3(lerpf(-120, -46, c), lerpf(150, 16, c), lerpf(110, 48, c)), Vector3(lerpf(0, -8, c), lerpf(46, 26, c), lerpf(-300, -130, c)), lerpf(48, 46, c))
	_run(_n.man, t * 4.4, 0.4)
	_n.man.g.position = Vector3(-34, _n.man.g.position.y, 6.0 - t * 1.2)
	_scarf(_n.man, t, 1.5)
	for e: Array in _n.bots:
		var r: Dictionary = e[0]
		r.group.position.z += 0.0
		r.rig.head.rotation.y = 0.7 * sin(t * 0.8 + e[1])
		r.group.rotation.y = 0.35 * sin(t * 0.4 + e[1])
	_n.crown.set_shader_parameter("gain", 1.4 if fmod(t, 1.4) < 0.7 else 0.3)
	_all("key_col", Vector3(0.72, 0.8, 0.95) * (0.75 + 1.1 * _storm(t)))


func _deck_man() -> void:
	_light.merge({key_dir = Vector3(-0.55, 0.5, 0.65), key_col = Vector3(0.72, 0.8, 0.95) * 0.9, rim_col = AMBER * 0.5, amb = 0.12, fog = Vector2(220, 760)}, true)
	_span(true)
	_drift(root, 70, {tint = Vector3(0.7, 0.78, 0.88), box = Vector3(60, 2, 60), vel = Vector3(0, 6, 0), dot_size = Vector2(0.4, 0.4), power = 0.6, twinkle = 0.9}, Vector3(0, 0.8, 0))
	_n.bots = []
	for i in 5:
		_n.bots.append([_robot(root, ["C", "B", "A", "C", "C"][i], Vector3([-62.0, -14.0, -24.0, 16.0, -80.0][i], 0, [-62.0, -78.0, -104.0, -110.0, -92.0][i]), 0.0, {gain = 2.8}), i * 1.1])
	_n.man = _gibran(root)


func _deck_man_go(t: float, k: float) -> void:
	_look(Vector3(lerpf(-46, -29, k), lerpf(3.2, 5.0, k), lerpf(27, 23, k)), Vector3(lerpf(-32, -31.4, k), lerpf(10.0, 8.6, k), 0), 46.0)
	var h: Dictionary = _n.man
	h.g.position.x = -34.0
	h.g.rotation.y = lerpf(0.5, -0.12, smoothstep(0.1, 0.5, k))
	_lean(h, 0.03 + 0.012 * sin(t * 2.0))
	h.head.rotation = Vector3(0, lerpf(0.5, 0.0, smoothstep(0.0, 0.4, k)), 0)
	_scarf(h, t, 1.7)
	for e: Array in _n.bots:
		var r: Dictionary = e[0]
		r.group.position.z = lerpf(-100, -46, k) - e[1] * 12.0
		_stride(r.rig, t * 4.0 + e[1], 0.5)
	_n.crown.set_shader_parameter("gain", 1.4 if fmod(t, 1.4) < 0.7 else 0.3)
	_all("key_col", Vector3(0.72, 0.8, 0.95) * (0.9 + 1.1 * _storm(t + 0.6)))


# --- tol Cisumdawu (stage 8)

## GRD LTV-45, moncong +z, panjang 37 unit.
func _ltv(host: Node3D) -> Dictionary:
	var g := _node(host)
	var skin := _clay(Vector3(0.62, 0.64, 0.56))
	var dark := _clay(Vector3(0.24, 0.25, 0.27))
	var glass := _clay(TEAL * 0.5, {vcol = 0.0, amb = 0.5})
	MeshKit.prism(g, skin, [Vector2(-18, 4), Vector2(-18.6, 10.6), Vector2(-15.5, 15.6), Vector2(3.6, 15.6), Vector2(8.4, 11.2), Vector2(16.6, 9.8), Vector2(18.6, 7.0), Vector2(17.2, 3.6)], 14.0, Vector3.ZERO, Vector3.ZERO, 0.8, "x")
	_box(g, Vector3(11.6, 0.5, 5.0), glass, Vector3(0, 13.6, 6.1), Vector3(42, 0, 0))
	for s: float in [-1.0, 1.0]:
		for z: float in [-9.0, -1.0]:
			_box(g, Vector3(0.5, 3.0, 6.0), glass, Vector3(s * 7.1, 12.6, z))
		_box(g, Vector3(0.6, 1.0, 30), _clay(AMBER, {vcol = 0.0, gain = 0.9}), Vector3(s * 7.2, 8.4, -1))
		MeshKit.tube(g, dark, [Vector3(s * 5.4, 4, 17.6), Vector3(s * 5.4, 9.6, 19.6), Vector3(0, 10.2, 19.8)], 0.55, 6)
		_box(g, Vector3(3.0, 1.5, 0.8), _lamp(PALE, 1.5), Vector3(s * 4.6, 7.6, 18.4))
		_box(g, Vector3(2.6, 1.2, 0.6), _lamp(RED, 1.2), Vector3(s * 5.0, 9.2, -18.5))
	_box(g, Vector3(9, 3.2, 0.8), dark, Vector3(0, 7.4, 18.0))
	var spins := []
	for s: float in [-1.0, 1.0]:
		for z: float in [-11.0, 11.0]:
			spins.append(_wheel(g, 3.9, 1.7, Vector3(s * 7.3, 3.9, z), dark, _clay(PALE * 0.6, {vcol = 0.0})))
	var ring := _torus(g, 3.9, 0.7, dark, Vector3(0, 15.9, -5))
	var beams := []
	for s: float in [-1.0, 1.0]:
		var b := _beam(g, 0.8, 8.0, 74.0, PALE, 0.24).get_parent() as Node3D
		b.position = Vector3(s * 4.6, 7.6, 19)
		b.rotation.x = PI / 2.0 + 0.07
		beams.append(b)
	return {g = g, spins = spins, ring = ring, beams = beams}


## Pickup lapis baja musuh dengan dua robot di baknya.
func _raider(host: Node3D) -> Dictionary:
	var g := _node(host)
	var skin := _clay(Vector3(0.42, 0.4, 0.42), {rim_col = RED * 0.5})
	var dark := _clay(Vector3(0.2, 0.2, 0.22))
	MeshKit.prism(g, skin, [Vector2(-19, 4), Vector2(-19, 9.4), Vector2(-3, 9.4), Vector2(-1.6, 14.6), Vector2(5.4, 14.6), Vector2(9.0, 10.0), Vector2(18, 8.6), Vector2(19, 4)], 13.6, Vector3.ZERO, Vector3.ZERO, 0.6, "x")
	_box(g, Vector3(11.4, 0.5, 4.8), dark, Vector3(0, 12.6, 7.4), Vector3(50, 0, 0))
	for s: float in [-1.0, 1.0]:
		_box(g, Vector3(3.4, 1.3, 0.8), _lamp(RED, 1.6), Vector3(s * 4.4, 7.4, 18.8))
	_box(g, Vector3(10, 0.9, 1.4), _lamp(RED, 1.3), Vector3(0, 15.4, 2))
	var spins := []
	for s: float in [-1.0, 1.0]:
		for z: float in [-12.0, 11.0]:
			spins.append(_wheel(g, 3.9, 1.7, Vector3(s * 7.0, 3.9, z), dark, skin))
	var bots := []
	for s: float in [-1.0, 1.0]:
		bots.append(_robot(g, "B" if s < 0.0 else "A", Vector3(s * 3.4, 7.6, -10.0 + s * 2.0), 0.0, {gain = 2.7}))
	return {g = g, spins = spins, bots = bots}


func _toll(dusk: Vector3) -> void:
	_ground(Vector3(0.16, 0.2, 0.15), -1.0, {pool = 700.0})
	_box(root, Vector3(150, 1, 1500), _clay(Vector3(0.2, 0.2, 0.22), {vcol = 0.0, rim_col = Vector3.ZERO, fog = Vector2(120, 620)}), Vector3(0, -0.5, -300))
	for i in 3:
		_ridge([-820.0, -700.0, -580.0][i], [150.0, 96.0, 50.0][i], [90.0, 66.0, 44.0][i], i * 3.7 + 1.0, _clay([dusk * 0.5, dusk * 0.32, dusk * 0.18][i], {vcol = 0.0, amb = 1.0, key_col = Vector3.ZERO, rim_col = Vector3.ZERO, fog = Vector2(1200, 2000)}))
	_n.pass = []
	var paint := _clay(PALE * 0.8, {vcol = 0.0, fog = Vector2(120, 520)})
	for i in 22:
		for x: float in [-24.0, 24.0]:
			_n.pass.append([_box(root, Vector3(1.4, 0.3, 16), paint, Vector3(x, 0.1, 0)), i * 36.0])
	for x: float in [-70.0, 70.0]:
		_box(root, Vector3(1.4, 0.3, 1500), paint, Vector3(x, 0.1, -300))
	var steel := _clay(Vector3(0.6, 0.62, 0.66), {vcol = 0.0, fog = Vector2(160, 620)})
	for s: float in [-1.0, 1.0]:
		_box(root, Vector3(1.2, 3.4, 1500), steel, Vector3(s * 78, 6.0, -300))
		for i in 26:
			_n.pass.append([_box(root, Vector3(1.6, 7, 1.6), steel, Vector3(s * 78, 3.5, 0)), i * 30.0])
	for i in 8:
		var s := -1.0 if i % 2 else 1.0
		var p := _node(root)
		MeshKit.tube(p, steel, [Vector3(s * 84, 0, 0), Vector3(s * 84, 56, 0), Vector3(s * 60, 62, 0)], 1.0, 6)
		_box(p, Vector3(12, 1.6, 4), _lamp(AMBER, 1.1), Vector3(s * 58, 61, 0))
		_n.pass.append([p, i * 98.0])
	var leaf := _clay(Vector3(0.16, 0.27, 0.17), {fog = Vector2(120, 560)})
	for i in 26:
		var tr := _node(root, Vector3((-1.0 if i % 2 else 1.0) * _rng.randf_range(104, 190), 0, 0))
		for j in 3:
			_ball(tr, _rng.randf_range(12, 20), leaf, Vector3(_rng.randf_range(-10, 10), _rng.randf_range(12, 28), _rng.randf_range(-8, 8)), 7)
		_n.pass.append([tr, i * 30.0])
	_n.streak = _drift(root, 70, {tint = PALE * 0.7, box = Vector3(130, 40, 260), vel = Vector3(0, 0, -260), dot_size = Vector2(0.5, 0.5), power = 0.5, twinkle = 0.0}, Vector3(0, 24, -40))


func _toll_roll(t: float) -> void:
	_pass(_n.pass, -t * 150.0, 90.0, 780.0)


func _toll_ride(v: Dictionary, t: float, ph := 0.0) -> void:
	v.g.position.y = 0.25 * sin(t * 11.0 + ph)
	v.g.rotation = Vector3(0.012 * sin(t * 7.0 + ph), 0.02 * sin(t * 0.9 + ph), 0.01 * sin(t * 5.0 + ph))
	for w: Node3D in v.spins:
		w.rotation.y = -t * 22.0


func _toll_drive() -> void:
	_light.merge({key_dir = Vector3(-0.55, 0.5, 0.6), key_col = Vector3(1.0, 0.86, 0.68) * 0.85, rim_col = EMBER * 0.5, amb = 0.13, fog = Vector2(260, 900)}, true)
	_toll(Vector3(0.62, 0.42, 0.34))
	_n.car = _ltv(root)
	_n.man = _gibran(_n.car.g)
	_n.man.g.position = Vector3(0, 8.6, -5)
	_drift(root, 60, {tint = Vector3(0.5, 0.45, 0.4), box = Vector3(26, 9, 60), vel = Vector3(0, 3, -90), dot_size = Vector2(2.2, 2.2), power = 0.35, twinkle = 0.0}, Vector3(0, 4, -52))


func _toll_drive_go(t: float, k: float) -> void:
	_toll_roll(t)
	_toll_ride(_n.car, t)
	_look(Vector3(lerpf(-62, -30, k), lerpf(8, 15, k), lerpf(66, 72, k)), Vector3(lerpf(6, 3, k), lerpf(13, 10.5, k), lerpf(-10, -6, k)), 40.0)
	_scarf(_n.man, t, 2.2)
	_n.man.g.rotation.y = 0.5 * sin(t * 0.8)


func _toll_gunner() -> void:
	_light.merge({key_dir = Vector3(-0.55, 0.45, 0.65), key_col = Vector3(1.0, 0.86, 0.68) * 0.95, rim_col = EMBER * 0.6, amb = 0.14, fog = Vector2(260, 900)}, true)
	_toll(Vector3(0.62, 0.42, 0.34))
	_n.car = _ltv(root)
	for b: Node3D in _n.car.beams:
		b.visible = false
	_n.man = _gibran(_n.car.g)
	_n.man.g.position = Vector3(0, 9.0, -5)


func _toll_gunner_go(t: float, k: float) -> void:
	_toll_roll(t)
	_toll_ride(_n.car, t)
	_look(Vector3(lerpf(-20, -10, k), lerpf(16, 18.5, k), lerpf(14, 16, k)), Vector3(lerpf(0.6, 0.2, k), lerpf(15.6, 16.0, k), -5), 42.0)
	var h: Dictionary = _n.man
	h.g.rotation.y = lerpf(-0.75, 0.1, smoothstep(0.3, 0.8, k))
	h.head.rotation.y = lerpf(0.35, -0.5, smoothstep(0.15, 0.6, k))
	_lean(h, 0.06 + 0.02 * sin(t * 7.0))
	_scarf(h, t, 2.4)


func _toll_pursuit() -> void:
	_light.merge({key_dir = Vector3(-0.5, 0.5, 0.65), key_col = Vector3(1.0, 0.86, 0.68) * 0.75, rim_col = RED * 0.45, amb = 0.12, fog = Vector2(260, 900)}, true)
	_toll(Vector3(0.62, 0.36, 0.3))
	_n.car = _ltv(root)
	_n.man = _gibran(_n.car.g)
	_n.man.g.position = Vector3(0, 8.6, -5)
	_n.foe = []
	for i in 4:
		var f := _raider(root)
		f.g.position.x = [-46.0, 47.0, -14.0, 22.0][i]
		_n.foe.append([f, [-92.0, -118.0, -176.0, -230.0][i], i * 1.4])
	# kapal tempur mengintai jauh di belakang
	_n.ship = _node(root)
	var dark := _clay(Vector3(0.36, 0.36, 0.4), {rim_col = RED * 0.7, fog = Vector2(900, 1500)})
	MeshKit.hull(_n.ship, dark, [[-34, 4, 4], [-14, 11, 8], [10, 10, 8], [28, 4, 4]], Vector3.ZERO, Vector3.ZERO, "z")
	for s: float in [-1.0, 1.0]:
		MeshKit.prism(_n.ship, dark, [Vector2(s * 8, 8), Vector2(s * 42, -6), Vector2(s * 42, -14), Vector2(s * 8, -12)], 2.4, Vector3.ZERO, Vector3.ZERO, 0.3, "y")
		_ball(_n.ship, 3.0, _lamp(RED, 1.5), Vector3(s * 41, 0, -4), 8)
	_n.eye = _beam(_n.ship, 2.0, 24.0, 230.0, PALE, 0.4).get_parent()


func _toll_pursuit_go(t: float, k: float) -> void:
	_toll_roll(t)
	_toll_ride(_n.car, t)
	_look(Vector3(lerpf(26, -20, k), lerpf(26, 32, k), lerpf(66, 74, k)), Vector3(lerpf(0, 2, k), lerpf(6, 9, k), -40), 46.0)
	_n.man.g.rotation.y = PI + 0.4 * sin(t * 1.2)
	_scarf(_n.man, t, 2.2)
	for e: Array in _n.foe:
		var f: Dictionary = e[0]
		_toll_ride(f, t, e[2])
		f.g.position.z = e[1] - 90.0 * (1.0 - smoothstep(0.0, 0.8, k)) + 5.0 * sin(t * 1.1 + e[2])
		for r: Dictionary in f.bots:
			r.rig.armR.rotation.x = -1.4 + 0.06 * sin(t * 9.0)
			r.rig.armL.rotation.x = -1.2
	_n.ship.position = Vector3(90.0 * sin(t * 0.35), 118.0 + 4.0 * sin(t), -420)
	_n.eye.rotation = Vector3(PI - 0.9, 0, 0.35 * sin(t * 0.8))


# --- bandara Kertajati (stage 9)

## Pesawat angkut, moncong +z, panjang 104 unit.
func _plane(host: Node3D) -> Dictionary:
	var g := _node(host)
	var skin := _clay(Vector3(0.78, 0.8, 0.83))
	var dark := _clay(Vector3(0.34, 0.36, 0.4))
	MeshKit.hull(g, skin, [[-52, 2.4, 2.0, 0.4, 0, 19], [-34, 6.0, 6.0, 0.4, 0, 15.6], [-14, 8.4, 8.4, 0.4, 0, 13.4], [24, 8.4, 8.4, 0.4, 0, 13.0], [38, 6.8, 6.6, 0.4, 0, 12.0], [47, 3.8, 3.6, 0.4, 0, 10.6], [51, 1.2, 1.2, 0.4, 0, 10.0]], Vector3.ZERO, Vector3.ZERO, "z")
	_box(g, Vector3(9.0, 2.6, 1.0), _clay(TEAL * 0.8, {vcol = 0.0, glow = 0.6}), Vector3(0, 16.0, 41.8), Vector3(-48, 0, 0))
	for s: float in [-1.0, 1.0]:
		MeshKit.prism(g, skin, [Vector2(s * 4, 14), Vector2(s * 62, -4), Vector2(s * 62, -12), Vector2(s * 4, -8)], 1.8, Vector3(0, 21.4, 0), Vector3.ZERO, 0.4, "y")
		MeshKit.prism(g, skin, [Vector2(s * 1, -40), Vector2(s * 23, -48), Vector2(s * 23, -54), Vector2(s * 1, -53)], 1.2, Vector3(0, 41, 0), Vector3.ZERO, 0.3, "y")
		for x: float in [20.0, 38.0]:
			var e := _node(g, Vector3(s * x, 16.4, 11.0 - x * 0.24))
			e.rotation.x = PI / 2.0
			MeshKit.lathe(e, dark, [[0.0, -9], [2.4, -9], [4.6, -2], [4.9, 6], [4.2, 8], [3.4, 6.4], [0.0, 5.4]], 12)
			_torus(e, 4.6, 0.32, _lamp(TEAL, 1.0), Vector3(0, 7.8, 0))
		MeshKit.hull(g, dark, [[-12, 1.8, 2.2, 0.3, s * 9.2, 6.4], [10, 1.8, 2.2, 0.3, s * 9.2, 6.4]], Vector3.ZERO, Vector3.ZERO, "z")
		_ball(g, 1.2, _lamp(RED if s < 0.0 else PALE, 1.4), Vector3(s * 62, 21.6, -8), 6)
		for z: float in [-8.0, 0.0, 6.0]:
			MeshKit.lathe(g, dark, [[0.0, -1.2], [2.9, -1.2], [2.9, 1.2], [0.0, 1.2]], 12, Vector3(s * 8.6, 2.9, z), Vector3(0, 0, 90))
	for x: float in [-1.8, 1.8]:
		MeshKit.lathe(g, dark, [[0.0, -0.9], [2.4, -0.9], [2.4, 0.9], [0.0, 0.9]], 12, Vector3(x, 2.4, 36), Vector3(0, 0, 90))
	MeshKit.limb(g, dark, Vector3(0, 3, 36), Vector3(0, 8, 36), 0.8, 0.8)
	MeshKit.prism(g, skin, [Vector2(-34, 20), Vector2(-46, 42), Vector2(-54, 42), Vector2(-52, 19)], 1.6, Vector3.ZERO, Vector3.ZERO, 0.4, "x")
	_box(g, Vector3(17.2, 1.4, 64), _clay(AMBER, {vcol = 0.0, gain = 0.85}), Vector3(0, 11.0, -2))
	return {g = g}


## Bandara dari arah gerbang: atap bergelombang, menara, dan lampu sorot musuh.
func _air_field() -> void:
	_light.merge({key_dir = Vector3(-0.5, 0.5, 0.65), key_col = Vector3(0.95, 0.82, 0.68) * 0.75, rim_col = Vector3(0.34, 0.36, 0.42), amb = 0.13, fog = Vector2(330, 900)}, true)
	_ground(Vector3(0.18, 0.2, 0.17), -1.0, {pool = 700.0})
	for i in 2:
		_ridge([-820.0, -700.0][i], [92.0, 48.0][i], [52.0, 38.0][i], i * 4.1 + 2.0, _clay([Vector3(0.3, 0.24, 0.24), Vector3(0.18, 0.16, 0.17)][i], {vcol = 0.0, amb = 0.9, key_col = Vector3.ZERO, rim_col = Vector3.ZERO, fog = Vector2(1200, 2000)}))
	var road := _clay(Vector3(0.24, 0.24, 0.26), {vcol = 0.0, rim_col = Vector3.ZERO})
	_box(root, Vector3(64, 1, 420), road, Vector3(0, -0.4, 150))
	_box(root, Vector3(460, 1, 90), road, Vector3(0, -0.4, -36))
	var paint := _clay(PALE * 0.8, {vcol = 0.0})
	for i in 16:
		_box(root, Vector3(1.6, 0.3, 11), paint, Vector3(0, 0.2, 20.0 + i * 22.0))
	var skin := _clay(Vector3(0.84, 0.84, 0.86), {vcol = 0.0, amb = 0.28})
	# atap terminal: lima lengkung yang makin tinggi ke tengah
	for i in 5:
		var h: float = [34.0, 48.0, 64.0, 48.0, 34.0][i]
		var x := (i - 2) * 62.0
		var arc := []
		for j in 11:
			var a := PI * j / 10.0
			arc.append(Vector2(x - cos(a) * 36.0, h - 13.0 + sin(a) * 13.0))
		for j in 11:
			var a := PI - PI * j / 10.0
			arc.append(Vector2(x - cos(a) * 33.5, h - 14.6 + sin(a) * 11.0))
		for j in 10:
			MeshKit.prism(root, skin, [arc[j], arc[j + 1], arc[20 - j], arc[21 - j]], 74.0 + h * 0.3, Vector3(0, 0, -130), Vector3.ZERO, 0.0)
		_box(root, Vector3(60, h - 12.0, 54), _clay(Vector3(0.34, 0.37, 0.4), {win = Vector2(7.0, 9.0), lit = 0.5, vcol = 0.0, win_a = AMBER * 0.8, win_b = RED * 0.8}), Vector3(x, (h - 12.0) * 0.5, -134))
	# menara pengawas
	MeshKit.lathe(root, skin, [[8.0, 0], [5.4, 20], [5.0, 92], [12.0, 100], [12.4, 103], [9.0, 116], [10.0, 118], [0.0, 122]], 14, Vector3(196, 0, -150))
	MeshKit.lathe(root, _clay(RED, {glow = 0.9, vcol = 0.0, gain = 0.8}), [[12.3, 103.6], [9.6, 114.6]], 14, Vector3(196, 0, -150))
	_n.eye = _beam(root, 2.0, 30.0, 300.0, PALE, 0.4).get_parent()
	_n.eye.position = Vector3(196, 122, -150)
	var steel := _clay(Vector3(0.5, 0.52, 0.56))
	for i in 9:
		for s: float in [-1.0, 1.0]:
			var z := 300.0 - i * 38.0
			MeshKit.tube(root, steel, [Vector3(s * 38, 0, z), Vector3(s * 38, 26, z), Vector3(s * 28, 29, z)], 0.6, 5)
			_box(root, Vector3(6, 1.0, 2.4), _lamp(AMBER, 1.1 if (i + int(s)) % 3 else 0.1), Vector3(s * 27, 28.4, z))
	var dead := _clay(Vector3(0.38, 0.39, 0.42))
	for i in 26:
		var c := _node(root, Vector3((-1.0 if i % 2 else 1.0) * _rng.randf_range(56, 190), 0, _rng.randf_range(8, 190)))
		c.scale = Vector3.ONE * 0.42
		c.rotation.y = PI / 2.0
		_car(c, dead, 3.0 if i % 4 == 0 else 0.0)
	_drift(root, 190, {tint = RED, tint_b = EMBER, box = Vector3(330, 1, 210), sway = Vector3(8, 0, 8), dot_size = Vector2(2.4, 2.4), twinkle = 0.4}, Vector3(0, 4, 40))
	for x: float in [-150.0, 90.0]:
		_drift(root, 40, {tint = EMBER, tint_b = AMBER, box = Vector3(18, 40, 12), vel = Vector3(5, 24, 0), dot_size = Vector2(2.6, 2.6)}, Vector3(x, 18, 10))
		_drift(root, 26, {tint = Vector3(0.32, 0.27, 0.25), box = Vector3(50, 130, 30), vel = Vector3(14, 22, 0), dot_size = Vector2(12, 12), power = 0.32, twinkle = 0.0}, Vector3(x + 26, 96, 0))


func _air_field_go(t: float, k: float) -> void:
	_look(Vector3(lerpf(-96, -18, k), lerpf(30, 58, k), lerpf(300, 214, k)), Vector3(lerpf(30, 34, k), lerpf(44, 38, k), -120), 44.0)
	_n.eye.rotation = Vector3(PI / 2.0 + 0.5, 0.0 + 1.1 * sin(t * 0.55), 0)


## Pesawat angkut menunggu di landasan.
func _air_transport() -> void:
	_light.merge({key_dir = Vector3(-0.55, 0.5, 0.6), key_col = Vector3(0.95, 0.84, 0.72) * 0.9, rim_col = Vector3(0.36, 0.4, 0.48), amb = 0.13, fog = Vector2(240, 800)}, true)
	_ground(Vector3(0.17, 0.18, 0.2), -0.5, {pool = 600.0})
	_ridge(-700, 60, 46, 3.1, _clay(Vector3(0.24, 0.2, 0.2), {vcol = 0.0, amb = 0.9, key_col = Vector3.ZERO, rim_col = Vector3.ZERO, fog = Vector2(1200, 2000)}))
	var paint := _clay(PALE * 0.8, {vcol = 0.0, fog = Vector2(160, 640)})
	for i in 12:
		_box(root, Vector3(3, 0.3, 26), paint, Vector3(30, 0.2, 60.0 - i * 50.0))
	for i in 18:
		for x: float in [-62.0, 122.0]:
			_box(root, Vector3(1.6, 1.6, 1.6), _lamp(AMBER if i % 2 else PALE, 1.3), Vector3(x, 1.0, 50.0 - i * 34.0))
	_n.plane = _plane(root)
	_n.plane.g.scale = Vector3.ONE * 1.5
	_n.plane.g.position = Vector3(32, 0, -150)
	_n.plane.g.rotation.y = -0.55
	_n.guard = []
	for i in 4:
		var r := _robot(root, ["C", "B", "C", "A"][i], Vector3([-14.0, 74.0, 24.0, -40.0][i], 0, [-84.0, -76.0, -58.0, -120.0][i]), 0.0, {gain = 2.6})
		var torch := _beam(r.group, 0.5, 6.0, 38.0, RED, 0.45).get_parent() as Node3D
		torch.position = Vector3(0, 10.5, 1.4)
		torch.rotation.x = PI / 2.0 + 0.16
		_n.guard.append([r, i * 1.7, r.group.position])
	_n.man = _gibran(root)
	_n.man.g.position = Vector3(-9, 0, 18)
	_n.man.g.rotation.y = PI - 0.3


func _air_transport_go(t: float, k: float) -> void:
	_look(Vector3(lerpf(-22, -14, k), lerpf(8, 14, k), lerpf(58, 46, k)), Vector3(lerpf(10, 14, k), lerpf(16, 15, k), -90), 44.0)
	for e: Array in _n.guard:
		var r: Dictionary = e[0]
		var w: float = t * 0.5 + e[1]
		r.group.position = e[2] + Vector3(14.0 * sin(w), 0, 0)
		r.group.rotation.y = PI / 2.0 * signf(cos(w))
		_stride(r.rig, t * 3.6 + e[1], 0.42)
	var h: Dictionary = _n.man
	_lean(h, 0.05 + 0.012 * sin(t * 1.9))
	h.head.rotation.y = -0.2 + 0.15 * sin(t * 0.7)
	_scarf(h, t, 1.2)


# --- ibu kota Nusantara (stage 11)

func _palace(host: Node3D, s: float) -> Node3D:
	var g := _node(host)
	g.scale = Vector3.ONE * s
	var stone := _clay(Vector3(0.7, 0.7, 0.72), {vcol = 0.0, amb = 0.2, fog = Vector2(900, 1700)})
	for i in 4:
		_box(g, Vector3(150.0 - i * 18.0, 5, 62.0 - i * 9.0), stone, Vector3(0, 2.5 + i * 5.0, 0))
	_box(g, Vector3(84, 15, 26), _clay(Vector3(0.34, 0.36, 0.4), {win = Vector2(6.0, 7.5), lit = 0.6, vcol = 0.0, win_a = RED * 0.9, win_b = AMBER * 0.7}), Vector3(0, 27, 0))
	var bird := _node(g, Vector3(0, 56, 2))
	bird.scale = Vector3.ONE * 1.35
	var far := {vcol = 0.0, amb = 0.34, gain = 1.5, fog = Vector2(1200, 2000)}
	_bird(bird, _clay(Vector3(0.86, 0.68, 0.36), far), _clay(Vector3(0.6, 0.5, 0.36), far), _clay(Vector3(0.36, 0.33, 0.3), far))
	_n.core.set_shader_parameter("tint", RED)
	return g


func _ikn_axis() -> void:
	_light.merge({key_dir = Vector3(-0.45, 0.5, 0.7), key_col = Vector3(0.95, 0.86, 0.72) * 0.85, rim_col = Vector3(0.36, 0.36, 0.42), amb = 0.13, fog = Vector2(420, 1150)}, true)
	_ground(Vector3(0.13, 0.19, 0.13), -1.0, {pool = 900.0})
	for i in 2:
		_ridge([-900.0, -780.0][i], [110.0, 62.0][i], [58.0, 44.0][i], i * 2.3 + 5.0, _clay([Vector3(0.16, 0.24, 0.2), Vector3(0.1, 0.16, 0.13)][i], {vcol = 0.0, amb = 1.0, key_col = Vector3.ZERO, rim_col = Vector3.ZERO, fog = Vector2(1300, 2200)}))
	var pal := _palace(root, 2.5)
	pal.position = Vector3(0, 0, -470)
	_box(root, Vector3(96, 1, 900), _clay(Vector3(0.3, 0.3, 0.32), {vcol = 0.0, rim_col = Vector3.ZERO}), Vector3(0, -0.4, 40))
	var paint := _clay(PALE * 0.8, {vcol = 0.0})
	for s: float in [-1.0, 1.0]:
		_box(root, Vector3(1.6, 0.3, 900), paint, Vector3(s * 44, 0.2, 40))
	for i in 20:
		_box(root, Vector3(1.6, 0.3, 16), paint, Vector3(0, 0.2, 280.0 - i * 34.0))
	var leaf := _clay(Vector3(0.2, 0.36, 0.22), {rim_col = AMBER * 0.2})
	var balls := []
	for i in 15:
		for s: float in [-1.0, 1.0]:
			var z := 270.0 - i * 40.0
			_ball(root, 11.0, leaf, Vector3(s * 66, 17, z), 7)
			_ball(root, 8.0, leaf, Vector3(s * 70, 27, z + 4), 7)
			_box(root, Vector3(2, 12, 2), leaf, Vector3(s * 66, 6, z))
			_ball(root, 2.0, _lamp(AMBER, 1.1), Vector3(s * 52, 13, z + 20), 6)
	var list := []
	while list.size() < 150:
		var p := Vector3(_rng.randf_range(-430, 430), 0, _rng.randf_range(-420, 240))
		if absf(p.x) < 96.0:
			continue
		list.append([p, _rng.randf_range(22, 44), lerpf(20, 96, pow(_rng.randf(), 1.8)), _rng.randf_range(22, 44)])
	_blocks(list, _clay(Vector3(0.44, 0.46, 0.48), {win = Vector2(6.0, 7.0), lit = 0.26, vcol = 0.0, win_a = TEAL * 0.34, win_b = RED * 0.6}))
	_drift(root, 130, {tint = RED, tint_b = EMBER, box = Vector3(86, 1, 520), sway = Vector3(8, 0, 8), dot_size = Vector2(3.0, 3.0), twinkle = 0.4}, Vector3(0, 4, -80))
	_n.beams = []
	for s: float in [-1.0, 1.0]:
		var b := _beam(root, 3.0, 26.0, 460.0, RED, 0.4).get_parent() as Node3D
		b.position = Vector3(s * 175.0, 20, -470)
		_n.beams.append([b, s])


func _ikn_axis_go(t: float, k: float) -> void:
	_look(Vector3(lerpf(-30, 0, k), lerpf(16, 86, k), lerpf(300, 250, k)), Vector3(0, lerpf(92, 104, k), -400), 44.0)
	_bird_pose(t * 0.35, 1.0)
	_n.core.set_shader_parameter("gain", 1.1 + 0.5 * sin(t * 2.4))
	for e: Array in _n.beams:
		e[0].rotation = Vector3(-0.1, 0, e[1] * (0.18 + 0.22 * sin(t * 0.6)))


## Penampang: pemancar induk jauh di bawah markas, akarnya menjalar ke seluruh jaringan.
func _ikn_root() -> void:
	_light.merge({key_dir = Vector3(-0.45, 0.5, 0.7), key_col = Vector3(0.9, 0.84, 0.76) * 0.75, rim_col = RED * 0.35, amb = 0.14, lamp_col = RED * 0.9, lamp_r = 150.0, lamp_pos = Vector3(0, -190, 60), fog = Vector2(700, 1400)}, true)
	_palace(root, 0.95).position = Vector3(0, 0, -34)
	_box(root, Vector3(900, 6, 130), _clay(Vector3(0.2, 0.3, 0.2), {vcol = 0.0, rim_col = Vector3.ZERO}), Vector3(0, -3, -40))
	for i in 8:
		_box(root, Vector3(900, 40, 4), _clay(Vector3(0.3, 0.23, 0.17) * (0.62 - i * 0.05), {vcol = 0.0, amb = 0.4, rim_col = Vector3.ZERO}), Vector3(0, -26.0 - i * 40.0, -20.0 - (i % 2) * 5.0))
	var steel := _clay(Vector3(0.62, 0.64, 0.68))
	for s: float in [-1.0, 1.0]:
		_box(root, Vector3(3, 130, 8), steel, Vector3(s * 15, -68, -10))
	_n.lift = []
	for i in 9:
		_n.lift.append(_box(root, Vector3(24, 1.6, 4), _lamp(RED, 1.0), Vector3(0, 0, -9)))
	# ruang pemancar
	var c := _node(root, Vector3(0, -196, -6))
	for r: float in [66.0, 60.0]:
		var ring := _torus(c, r, 1.8, steel)
		ring.rotation.x = PI / 2.0
	MeshKit.lathe(c, steel, [[26, -56], [30, -48], [13, -40], [8, -10], [14, 0], [8, 10], [12, 40], [22, 52]], 16)
	_n.heart = _lamp(RED, 1.5)
	_ball(c, 15.0, _n.heart, Vector3(0, 0, 8), 18)
	_n.rings = []
	for i in 3:
		var n := _node(c, Vector3(0, 0, 8))
		_torus(n, 24.0 + i * 8.0, 0.9, _lamp([EMBER, RED, AMBER][i], 1.1))
		_n.rings.append(n)
	_n.net = []
	for i in 14:
		var s := -1.0 if i % 2 else 1.0
		var a := lerpf(-0.75, 0.75, (i / 2) / 6.0)
		var p := Vector3(s * 64.0, -196.0 + sin(a) * 50.0, -4)
		var pts := [p]
		for j in 5:
			p += Vector3(s * _rng.randf_range(34, 54), a * 26.0 + _rng.randf_range(-15, 15), 0)
			pts.append(p)
		MeshKit.tube(root, _clay(RED * 0.45, {vcol = 0.0, glow = 0.7}), pts, 0.8, 5)
		var m := _lamp(EMBER, 1.6)
		_n.net.append([_ball(root, 2.6, m, pts[0], 8), pts, i * 0.13])
	_drift(root, 80, {tint = RED, tint_b = EMBER, box = Vector3(110, 110, 30), vel = Vector3(0, 9, 0), dot_size = Vector2(1.4, 1.4)}, Vector3(0, -196, 10))
	label = "ROOT TRANSMITTER"
	label_at = Vector3(0, -118, 0)


func _ikn_root_go(t: float, k: float) -> void:
	var d := smoothstep(0.08, 0.7, k)
	_look(Vector3(lerpf(-30, 0, d), lerpf(46, -176, d), lerpf(250, 262, d)), Vector3(0, lerpf(34, -186, d), -20), 44.0)
	_bird_pose(t * 0.35, 1.0)
	for i in 9:
		_n.lift[i].position.y = -6.0 - fmod(t * 46.0 + i * 14.0, 126.0)
	_n.heart.set_shader_parameter("gain", 1.2 + 0.5 * sin(t * 5.0))
	for i in 3:
		_n.rings[i].rotation = Vector3(t * (0.7 + 0.2 * i), t * (0.5 - 0.3 * i), i * 1.1)
	for e: Array in _n.net:
		var u := fmod(t * 0.45 + e[2], 1.0) * 5.0
		var i := mini(4, int(u))
		e[0].position = (e[1][i] as Vector3).lerp(e[1][i + 1], u - i)
	label = "ROOT TRANSMITTER" if k > 0.5 else ""


# --- upload yang gagal di markas Bandung (stage 6)

## Ruang server: lorong rak yang menuju layar besar.
func _racks(tint: Vector3) -> void:
	_box(root, Vector3(220, 1, 420), _clay(Vector3(0.26, 0.28, 0.31), {vcol = 0.0, rim_col = Vector3.ZERO, fog = Vector2(60, 300)}), Vector3(0, -0.5, -120))
	var body := _clay(Vector3(0.3, 0.32, 0.36))
	_n.led = []
	for i in 7:
		for s: float in [-1.0, 1.0]:
			var z := -14.0 - i * 24.0
			_box(root, Vector3(14, 34, 18), body, Vector3(s * 40, 17, z))
			for j in 7:
				var m := _lamp(tint if _rng.randf() < 0.75 else AMBER, 0.9)
				_box(root, Vector3(0.6, 1.1, _rng.randf_range(4, 14)), m, Vector3(s * 32.8, 5.0 + j * 4.2, z))
				_n.led.append([m, _rng.randf() * TAU, _rng.randf_range(2.0, 7.0)])


func _blink(t: float, dead := 0.0) -> void:
	for e: Array in _n.led:
		e[0].set_shader_parameter("gain", (0.35 + 0.75 * float(sin(t * e[2] + e[1]) > -0.2)) * (1.0 - dead))


func _up_insert() -> void:
	_light.merge({key_dir = Vector3(-0.5, 0.55, 0.6), key_col = Vector3(0.84, 0.88, 0.94) * 0.7, rim_col = TEAL * 0.4, amb = 0.12, lamp_col = TEAL * 0.8, lamp_r = 26.0, fog = Vector2(80, 330)}, true)
	_racks(TEAL)
	var skin := _clay(Vector3(0.56, 0.6, 0.64))
	MeshKit.prism(root, skin, [Vector2(-5, 0), Vector2(-5, 9.4), Vector2(4.6, 6.6), Vector2(4.6, 0)], 26.0, Vector3(0, 0, -7), Vector3.ZERO, 0.5, "x")
	_box(root, Vector3(22, 0.4, 6.0), _clay(TEAL * 0.5, {vcol = 0.0, glow = 0.8}), Vector3(0, 8.3, -7.2), Vector3(16, 0, 0))
	_n.slot = _lamp(AMBER, 1.2)
	_box(root, Vector3(3.4, 0.7, 2.0), _n.slot, Vector3(1.6, 7.4, -3.4), Vector3(16, 0, 0))
	_box(root, Vector3(46, 26, 1.6), skin, Vector3(0, 27, -30))
	_n.wall = _clay(TEAL * 0.24, {vcol = 0.0, glow = 1.0})
	_box(root, Vector3(43, 23, 1.0), _n.wall, Vector3(0, 27, -28.8))
	_n.bars = []
	for i in 8:
		var m := _lamp(TEAL, 0.9)
		_n.bars.append(_box(root, Vector3(1, 1.2, 0.6), m, Vector3(-19, 36.0 - i * 2.6, -28)))
	_n.man = _gibran(root, false)
	_n.man.g.position = Vector3(2.4, 0, 3.4)
	_n.man.g.rotation.y = PI + 0.12
	var hand: Node3D = _n.man.arms[0][2]
	_n.drive = _node(hand, Vector3(0, -0.9, 0.4))
	_box(_n.drive, Vector3(1.3, 0.5, 2.2), _lamp(TEAL, 1.5))


func _up_insert_go(t: float, k: float) -> void:
	var push := smoothstep(0.32, 0.5, k)
	_look(Vector3(lerpf(19, 14, k), lerpf(12, 14, k), lerpf(17, 13, k)), Vector3(lerpf(-1, -2.0, k), lerpf(10.4, 11.6, k), lerpf(-6, -8, k)), 48.0)
	_blink(t)
	var h: Dictionary = _n.man
	_lean(h, lerpf(0.05, 0.2, push))
	h.head.rotation.x = 0.16
	h.arms[0][0].rotation = Vector3(lerpf(-0.6, -1.12, push), 0, -0.1)
	h.arms[0][1].rotation.x = lerpf(-1.25, -0.42, push)
	h.arms[1][0].rotation = Vector3(-0.7, 0, 0.16)
	h.arms[1][1].rotation.x = -0.8
	_scarf(h, t, 0.5)
	var on := smoothstep(0.5, 0.62, k)
	_n.slot.set_shader_parameter("tint", AMBER.lerp(TEAL, on))
	_n.slot.set_shader_parameter("gain", 0.7 + 0.7 * absf(sin(t * 4.0)) + on * 0.4)
	_n.wall.set_shader_parameter("tint", TEAL * lerpf(0.12, 0.3, on))
	for i in 8:
		var w := lerpf(2.0, 14.0 + 22.0 * absf(sin(i * 2.1)), smoothstep(0.0, 1.0, on * 1.6 - i * 0.08))
		var b: Node3D = _n.bars[i]
		b.scale.x = w
		b.position.x = -19.0 + w * 0.5
	_all("lamp_pos", Vector3(1.6, 9.5, -1.0))


## Inti pengirim: cincin terisi mengikuti kemajuan upload.
func _core(tint: Vector3) -> void:
	var steel := _clay(Vector3(0.5, 0.54, 0.58))
	MeshKit.lathe(root, steel, [[34, -6], [30, 0], [15, 3], [9, 9], [0, 9]], 18)
	for s: float in [-1.0, 1.0]:
		MeshKit.lathe(root, steel, [[3, 0], [5, 6], [2.4, 16], [0, 17]], 8, Vector3(s * 26, 0, 12))
	_n.heart = _lamp(tint, 1.3)
	_n.gem = _node(root, Vector3(0, 40, 0))
	MeshKit.lathe(_n.gem, _n.heart, [[0, -9], [6.5, 0], [0, 9]], 6)
	_n.seg = []
	for i in 48:
		var a := PI / 2.0 - TAU * i / 48.0
		var m := _lamp(tint, 0.1)
		var b := _box(root, Vector3(4.6, 2.2, 2.2), m, Vector3(cos(a) * 25.0, 40.0 + sin(a) * 25.0, 0), Vector3(0, 0, rad_to_deg(a)))
		_n.seg.append([m, b, b.position, a])


func _up_send() -> void:
	_light.merge({key_dir = Vector3(-0.4, 0.5, 0.75), key_col = Vector3(0.8, 0.88, 0.92) * 0.5, rim_col = TEAL * 0.5, amb = 0.1, lamp_col = TEAL * 0.6, lamp_r = 90.0, lamp_pos = Vector3(0, 40, 24), fog = Vector2(140, 420)}, true)
	_racks(TEAL)
	_core(TEAL)
	_drift(root, 150, {tint = TEAL, tint_b = PALE, box = Vector3(30, 90, 20), vel = Vector3(0, 46, 0), dot_size = Vector2(0.7, 2.4), power = 0.9, twinkle = 0.0}, Vector3(0, 46, -4))
	_n.far = []
	for i in 12:
		var s := -1.0 if i % 2 else 1.0
		var p := Vector3(s * _rng.randf_range(48, 92), 18.0 + (i / 2) * 11.0, -30)
		var m := _lamp(TEAL, 0.1)
		_ball(root, 2.2, m, p, 8)
		var wire := _clay(TEAL * 0.3, {vcol = 0.0, glow = 0.6})
		MeshKit.tube(root, wire, [Vector3(s * 27, 40, 0), Vector3(s * 38, p.y, -16), p], 0.35, 5)
		_n.far.append([m, _rng.randf_range(0.08, 0.86)])
	label_at = Vector3(0, 74, 0)


func _up_send_go(t: float, k: float) -> void:
	var p: float = feed.get("progress", 0.0)
	_look(Vector3(lerpf(-16, 12, k), lerpf(24, 30, k), lerpf(118, 104, k)), Vector3(0, 35, 0), 44.0)
	_blink(t)
	_n.gem.rotation.y = t * 1.6
	_n.heart.set_shader_parameter("gain", 1.1 + 0.35 * sin(t * 7.0))
	for i in 48:
		_n.seg[i][0].set_shader_parameter("gain", 1.25 if i < p * 48.0 else 0.13)
	for e: Array in _n.far:
		e[0].set_shader_parameter("gain", 1.4 if p > e[1] else 0.15)
	label = "KILL-SWITCH %d%%" % int(p * 100.0)


func _up_denied() -> void:
	_light.merge({key_dir = Vector3(-0.4, 0.5, 0.75), key_col = Vector3(0.9, 0.7, 0.66) * 0.45, rim_col = RED * 0.7, amb = 0.1, lamp_col = RED * 0.9, lamp_r = 90.0, lamp_pos = Vector3(0, 40, 24), fog = Vector2(140, 420)}, true)
	_racks(RED)
	_core(RED)
	_n.spark = _drift(root, 120, {tint = AMBER, tint_b = RED, box = Vector3(80, 70, 30), vel = Vector3(0, -44, 0), sway = Vector3(4, 0, 4), dot_size = Vector2(1.0, 1.0)}, Vector3(0, 40, 0))
	_n.man = _gibran(root)
	_n.man.g.position = Vector3(-15, 0, 62)
	_n.man.g.rotation.y = PI - 0.25
	label = "BROADCAST AUTHORITY DENIED"
	label_col = Color("#ff4a35")
	label_at = Vector3(0, 74, 0)


func _up_denied_go(t: float, k: float) -> void:
	var shake := exp(-t * 2.2) * 3.0
	_look(Vector3(lerpf(4, -25, smoothstep(0.2, 1.0, k)) + shake * sin(t * 47.0), lerpf(20, 15, k) + shake * sin(t * 61.0), lerpf(112, 92, k)), Vector3(lerpf(0, -3, k), lerpf(31, 22, k), 0), 46.0)
	_blink(t, clampf(t * 0.7, 0.0, 0.7))
	_n.heart.set_shader_parameter("gain", 1.5 if fmod(t, 0.9) < 0.5 else 0.35)
	_n.gem.rotation = Vector3(0.3 * sin(t * 21.0) * exp(-t), t * 0.3, 0)
	for i in 48:
		var e: Array = _n.seg[i]
		# cincin pecah dan jatuh satu per satu
		var d := maxf(0.0, t - 0.25 - fmod(i * 0.377, 1.0) * 8.0)
		var out := Vector3(cos(e[3]), sin(e[3]), 0.25 * sin(i * 2.3))
		var at: Vector3 = e[2] + out * minf(d, 1.6) * 7.0 - Vector3(0, 16.0 * d * d, 0)
		at.y = maxf(at.y, 1.2)
		e[1].position = at
		e[1].rotation.x = minf(d, 2.0) * 5.0 * sin(i)
		e[0].set_shader_parameter("gain", (1.3 if fmod(t + i * 0.03, 0.5) < 0.3 else 0.5) * maxf(0.4, 1.0 - d * 0.5))
	_n.spark.material_override.set_shader_parameter("power", 0.45 + 0.8 * exp(-t * 0.5))
	var h: Dictionary = _n.man
	_lean(h, lerpf(-0.12, 0.05, smoothstep(0.0, 0.3, k)))
	h.head.rotation.x = -0.1
	_scarf(h, t, 0.8)


## Peta: satu-satunya pemancar ada di pulau lain, dan jalannya lewat Kertajati.
func _up_map() -> void:
	_light.merge({key_dir = Vector3(-0.35, 0.8, 0.45), key_col = TEAL * 0.95, rim_col = Vector3.ZERO, amb = 0.26, fog = Vector2(500, 1100)}, true)
	_map(_clay(Vector3(0.8, 0.9, 0.9), {vcol = 0.0}))
	_grid()
	var home := _geo(107.6, -6.9, 2.0)
	var air := _geo(108.9, -6.4, 2.0)
	var ikn := _geo(116.5, -0.97, 2.0)
	_n.home = _pin(home, PALE, 9.0)
	_n.air = _pin(air, AMBER, 12.0)
	_n.ikn = _pin(ikn, RED, 26.0)
	_n.near = _arc(home, ikn, 15.0, 30, RED)
	_n.trip = _arc(home, air, 1.0, 6, AMBER) + _arc(air, ikn, 24.0, 30, AMBER)
	_n.web = []
	for e: Array in [[98.7, 3.5], [104.7, -2.9], [112.7, -7.2], [119.5, -4.9], [124.8, 1.3], [138.5, -4.0], [128.2, -3.1]]:
		_n.web.append(_arc(ikn, _geo(e[0], e[1], 2.0), 10.0, 20, RED * 0.7))


func _grid() -> void:
	var line := _clay(TEAL * 0.2, {vcol = 0.0, glow = 1.0})
	for i in 11:
		_box(root, Vector3(0.3, 0.2, 150), line, Vector3(-160.0 + i * 32.0, -0.6, 0))
	for i in 5:
		_box(root, Vector3(340, 0.2, 0.3), line, Vector3(0, -0.6, -70.0 + i * 35.0))


func _pin(at: Vector3, tint: Vector3, h: float) -> Array:
	var m := _lamp(tint, 1.3)
	var g := _node(root, at)
	MeshKit.lathe(g, m, [[0, 0], [1.6, h], [0, h + 2.4]], 5)
	var r := _torus(g, 5.0, 0.4, _lamp(tint, 1.0), Vector3(0, 0.6, 0))
	return [g, m, r]


func _ping(p: Array, t: float, on: float) -> void:
	p[0].visible = on > 0.01
	p[0].scale = Vector3(1, maxf(0.02, on), 1)
	var w := fmod(t * 0.7, 1.0)
	p[2].scale = Vector3(0.3 + 2.0 * w, 1, 0.3 + 2.0 * w)
	(p[2] as MeshInstance3D).material_override.set_shader_parameter("gain", 1.2 * (1.0 - w))


func _up_map_go(t: float, k: float) -> void:
	var a := smoothstep(0.04, 0.3, k)
	var b := smoothstep(0.6, 0.72, k)
	var from := Vector3(-66, 58, 104).lerp(Vector3(-26, 82, 124), a).lerp(Vector3(-52, 62, 98), b)
	var at := Vector3(-68, 0, 30).lerp(Vector3(-16, 4, 8), a).lerp(Vector3(-46, 4, 20), b)
	_look(from + Vector3(sin(t * 0.3) * 3.0, 0, 0), at, 44.0)
	_ping(_n.home, t, smoothstep(0.0, 0.06, k))
	_ping(_n.ikn, t + 0.3, smoothstep(0.24, 0.32, k))
	_ping(_n.air, t + 0.6, smoothstep(0.66, 0.72, k))
	_trace(_n.near, smoothstep(0.08, 0.27, k) * (1.0 - b), t)
	_trace(_n.trip, smoothstep(0.7, 0.92, k), t)
	for i in _n.web.size():
		_trace(_n.web[i], smoothstep(0.32 + i * 0.02, 0.46 + i * 0.02, k), -t)
	if k < 0.24:
		label = "BANDUNG"
		label_at = _n.home[0].position + Vector3(0, 19, 0)
	elif k < 0.66:
		label = "ROOT TRANSMITTER"
		label_at = _n.ikn[0].position + Vector3(0, 36, 0)
	else:
		label = "KERTAJATI"
		label_at = _geo(109.6, -9.6)


## Markas dikunci: dua pabrik robot naik dan mulai mencetak.
func _up_lockdown() -> void:
	_light.merge({key_dir = Vector3(-0.5, 0.5, 0.65), key_col = Vector3(0.95, 0.86, 0.8) * 0.6, rim_col = RED * 0.8, amb = 0.1, lamp_col = RED * 0.9, lamp_r = 120.0, lamp_pos = Vector3(0, 46, -40), fog = Vector2(120, 420)}, true)
	_racks(RED)
	var steel := _clay(Vector3(0.5, 0.52, 0.56))
	_n.fab = []
	for s: float in [-1.0, 1.0]:
		var g := _node(root, Vector3(s * 19, 0, -62))
		for x: float in [-9.0, 9.0]:
			_box(g, Vector3(4, 28, 12), steel, Vector3(x, 14, 0))
		_box(g, Vector3(24, 5, 14), steel, Vector3(0, 30, 0))
		_box(g, Vector3(26, 2, 16), steel, Vector3(0, 1, 0))
		_box(g, Vector3(14, 25, 1), _clay(EMBER, {glow = 1.0, vcol = 0.0, gain = 0.6}), Vector3(0, 14.6, -4))
		for i in 3:
			_torus(g, 4.0 + i * 2.2, 0.5, _lamp(EMBER, 1.2), Vector3(0, 33.4 + i * 1.6, 0))
		var out := []
		for i in 3:
			out.append(_robot(root, ["C", "B", "A"][i], Vector3.ZERO, 0.0, {gain = 2.8}))
		_n.fab.append([g, out, s])
	_n.siren = []
	for s: float in [-1.0, 1.0]:
		var b := _beam(root, 1.0, 16.0, 90.0, RED, 0.5).get_parent() as Node3D
		b.position = Vector3(s * 30, 46, -34)
		_n.siren.append(b)
	_drift(root, 70, {tint = EMBER, tint_b = AMBER, box = Vector3(80, 40, 50), vel = Vector3(0, 12, 6), dot_size = Vector2(0.7, 0.7)}, Vector3(0, 18, -40))
	_n.man = _gibran(root)
	label = "LOCKDOWN"
	label_col = Color("#ff4a35")
	label_at = Vector3(0, 47, -62)


func _up_lockdown_go(t: float, k: float) -> void:
	var up := smoothstep(0.08, 0.36, k)
	_look(Vector3(lerpf(14, -11, k), lerpf(7, 11, k), lerpf(40, 34, k)), Vector3(0, lerpf(15, 13.5, k), -22), 46.0)
	_blink(t, 0.3)
	for e: Array in _n.fab:
		e[0].position.y = lerpf(-39.0, 0.0, up)
		for i in 3:
			var r: Dictionary = e[1][i]
			var c := t - 5.0 - i * 3.4 - (0.9 if e[2] > 0.0 else 0.0)
			r.group.visible = c > 0.0
			var z := minf(-14.0 - i * 9.0, -58.0 + c * 6.5)
			r.group.position = Vector3(e[2] * (19.0 - 2.5 * i), 2.0 if z < -53.0 else 0.0, z)
			_stride(r.rig, t * 4.6 + i, 0.5 if z < -14.5 - i * 9.0 else 0.0)
	for i in 2:
		_n.siren[i].rotation = Vector3(PI / 2.0, 0, 0) + Vector3(0.5, t * 4.0 + i * PI, 0)
	_all("rim_col", RED * (0.35 + 0.7 * maxf(0.0, sin(t * 6.0))))
	var h: Dictionary = _n.man
	h.g.position = Vector3(-7, 0, 4)
	h.g.rotation.y = lerpf(0.2, PI - 0.25, smoothstep(0.12, 0.3, k))
	_lean(h, 0.1 + 0.015 * sin(t * 2.4))
	_scarf(h, t, 1.0)
