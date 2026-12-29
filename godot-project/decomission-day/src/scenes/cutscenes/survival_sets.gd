extends "res://src/scenes/cutscenes/ascii_stage.gd"

## Pembuka Survival: Jakarta jatuh, seorang warga lari ke Monas, lalu berbalik melawan.


## Kota yang terbakar dilihat dari jauh; 1 unit = 1 m.
func _burning(n: int, near: float, far: float, tall: float) -> void:
	var wall := _clay(Vector3(0.36, 0.33, 0.32), {win = Vector2(5.0, 6.0), lit = 0.05, burn = 0.95, vcol = 0.0, win_a = EMBER, win_b = AMBER, rim_col = EMBER * 0.25, key_col = EMBER * 0.4})
	_blocks(_skyline(n, near, far, tall), wall)


# --- kota jatuh

func _city() -> void:
	_light.merge({key_dir = Vector3(-0.6, 0.3, 0.5), key_col = EMBER * 0.8, rim_col = EMBER * 0.6, amb = 0.12, fog = Vector2(300, 760)}, true)
	_burning(360, 70, 470, 118)
	_box(root, Vector3(1200, 1, 1200), _clay(Vector3(0.34, 0.24, 0.18), {vcol = 0.0, pool = 380.0, rim_col = Vector3.ZERO}), Vector3(0, -0.6, 0))
	_monas(root, _clay(Vector3(0.95, 0.88, 0.8), {amb = 0.5, key_col = PALE * 0.9}), _clay(AMBER, {glow = 1.0, vcol = 0.0, gain = 1.2}))
	for i in 9:
		var a := TAU * i / 9.0 + 0.3
		var p := Vector3(cos(a), 0, sin(a)) * _rng.randf_range(80, 230)
		_drift(root, 46, {tint = EMBER, tint_b = AMBER, box = Vector3(26, 60, 26), vel = Vector3(6, 34, 0), sway = Vector3(5, 0, 3), dot_size = Vector2(3.4, 3.4), twinkle = 0.5}, p + Vector3(0, 32, 0))
		_drift(root, 26, {tint = Vector3(0.3, 0.25, 0.22), box = Vector3(60, 150, 40), vel = Vector3(16, 26, 0), sway = Vector3(8, 0, 6), dot_size = Vector2(17, 17), power = 0.34, twinkle = 0.0}, p + Vector3(26, 120, 0))
	_drift(root, 160, {tint = EMBER, tint_b = AMBER, box = Vector3(520, 190, 460), vel = Vector3(14, 12, 0), sway = Vector3(6, 0, 4), dot_size = Vector2(1.5, 1.5), twinkle = 0.7}, Vector3(0, 95, 0))
	# kapal pengangkut robot menyapu kota dengan lampu sorot
	_n.ships = []
	for i in 4:
		var s := _node(root)
		var hull := _clay(Vector3(0.42, 0.44, 0.48), {rim_col = RED * 0.6})
		MeshKit.hull(s, hull, [[-26, 5, 3], [-14, 11, 5], [8, 10, 5], [22, 4, 2.4], [27, 1, 1]], Vector3.ZERO, Vector3.ZERO, "z")
		for x: float in [-1.0, 1.0]:
			MeshKit.prism(s, hull, [Vector2(x * 8, 8), Vector2(x * 24, -8), Vector2(x * 24, -14), Vector2(x * 8, -12)], 1.4, Vector3.ZERO, Vector3.ZERO, 0.2, "y")
			_ball(s, 2.0, _clay(RED, {glow = 1.0, vcol = 0.0, gain = 1.3}), Vector3(x * 23, 0, -12), 8)
		var b := _beam(s, 2.0, 20.0, 150.0, PALE, 0.42).get_parent() as Node3D
		b.rotation.x = PI
		_n.ships.append([s, b])


func _city_go(t: float, k: float) -> void:
	var a := lerpf(-0.42, -0.08, k)
	_look(Vector3(sin(a) * 330.0, lerpf(120, 96, k), cos(a) * lerpf(360, 300, k)), Vector3(0, 46, 0), 40.0)
	for i in 4:
		var e: Array = _n.ships[i]
		e[0].position = Vector3([-150.0, 120.0, -40.0, 190.0][i] + t * [16.0, -13.0, 11.0, -15.0][i], [128.0, 146.0, 168.0, 120.0][i], [40.0, 20.0, -150.0, -90.0][i])
		e[0].rotation.y = [1.4, -1.5, 1.3, -1.6][i]
		e[1].rotation = Vector3(PI + 0.32 * sin(t * 1.1 + i), 0, 0.4 * sin(t * 0.9 + i * 2.0))


# --- lari

func _road(len_: float, half: float) -> void:
	_box(root, Vector3(half * 2.0, 1, len_), _clay(Vector3(0.2, 0.19, 0.19), {vcol = 0.0, rim_col = Vector3.ZERO, fog = Vector2(40, 210)}), Vector3(0, -0.5, 0))


func _flee() -> void:
	_light.merge({key_dir = Vector3(0.5, 0.55, 0.65), key_col = Vector3(1.0, 0.82, 0.6) * 0.85, rim_col = EMBER * 0.9, amb = 0.12, lamp_r = 60.0, fog = Vector2(70, 260)}, true)
	_road(620, 34.0)
	var steel := _clay(Vector3(0.5, 0.5, 0.52))
	var paint := _clay(PALE * 0.6, {vcol = 0.0})
	_n.pass = []
	for i in 16:
		_n.pass.append([_box(root, Vector3(1.2, 0.2, 9), paint, Vector3(0, 0.1, 0)), i * 20.0])
	for i in 8:
		for s: float in [-1.0, 1.0]:
			var p := _node(root, Vector3(s * 34.0, 0, 0))
			MeshKit.tube(p, steel, [Vector3(0, 0, 0), Vector3(0, 30, 0), Vector3(-s * 4, 34, 0), Vector3(-s * 9, 34, 0)], 0.55, 6)
			_box(p, Vector3(4.6, 0.8, 2), _clay(AMBER, {glow = 1.0, vcol = 0.0, gain = 0.9 if i % 3 else 0.12}), Vector3(-s * 9, 33.4, 0))
			_n.pass.append([p, i * 40.0 + (20.0 if s > 0.0 else 0.0)])
	var dark := _clay(Vector3(0.36, 0.34, 0.34))
	for i in 7:
		var c := _node(root, Vector3([22.0, 27.0, 21.0, 25.0, 23.0, 28.0, 22.0][i], 0, 0))
		c.rotation.y = _rng.randf_range(-0.6, 0.6)
		MeshKit.prism(c, dark, [Vector2(-15, 1.2), Vector2(-15, 5.4), Vector2(-8, 6.4), Vector2(-5, 10), Vector2(5, 10), Vector2(9, 6.2), Vector2(15, 5.0), Vector2(15, 1.2)], 12.0, Vector3.ZERO, Vector3.ZERO, 0.6, "x")
		if i % 2 == 0:
			_drift(c, 40, {tint = EMBER, tint_b = AMBER, box = Vector3(9, 20, 9), vel = Vector3(1, 17, 0), dot_size = Vector2(1.6, 1.6)}, Vector3(0, 16, 0))
		_n.pass.append([c, i * 45.0])
	var sky := []
	for i in 44:
		sky.append([Vector3(-430.0 + i * 20.0, -10, _rng.randf_range(-300, -240)), 18.0, _rng.randf_range(40, 150), 20.0])
	_blocks(sky, _clay(Vector3(0.36, 0.32, 0.3), {win = Vector2(5.0, 6.0), lit = 0.05, burn = 1.3, vcol = 0.0, win_a = EMBER * 0.7, win_b = AMBER * 0.7, key_col = EMBER * 0.2, rim_col = Vector3.ZERO, fog = Vector2(260, 620)}))
	_drift(root, 130, {tint = EMBER, tint_b = AMBER, box = Vector3(110, 46, 150), vel = Vector3(5, 5, -46), sway = Vector3(3, 0, 0), dot_size = Vector2(0.5, 0.5), twinkle = 0.5}, Vector3(0, 22, -20))
	_n.man = _gibran(root, false)
	_n.bots = []
	for i in 6:
		_n.bots.append([_robot(root, "C" if i % 3 else "B", Vector3.ZERO, 0.0, {gain = 2.9}), [8.0, 19.0, -7.0, 13.0, 1.0, 24.0][i], [-21.0, -27.0, -37.0, -43.0, -50.0, -62.0][i]])


func _flee_go(t: float, k: float) -> void:
	var c := smoothstep(0.55, 0.95, k)
	_look(Vector3(lerpf(lerpf(-14, -9, k), -27, c), lerpf(5.5, 9.0, c), lerpf(31, 13, c)), Vector3(lerpf(4, 1, c), lerpf(7.0, 5.4, c), lerpf(-4, -16, c)), 42.0)
	var ph := t * 10.5
	_run(_n.man, ph, 0.95)
	_scarf(_n.man, t, 1.8)
	# menengok ke belakang
	_n.man.head.rotation = Vector3(0, 0.95 * smoothstep(0.3, 0.38, k) * (1.0 - smoothstep(0.52, 0.6, k)), 0)
	_pass(_n.pass, -t * 46.0, 60.0, 320.0)
	for i in 6:
		var e: Array = _n.bots[i]
		var r: Dictionary = e[0]
		r.group.position = Vector3(e[1] + 1.2 * sin(t * 1.3 + i), 0, e[2] + 7.0 * k + 1.5 * sin(t * 1.7 + i * 2.0))
		_stride(r.rig, t * (8.4 + 0.5 * i) + i * 1.3, 0.85)
		r.rig.inner.rotation.x = 0.24
		r.rig.armL.rotation = Vector3(-1.35 + 0.3 * sin(t * 7.0 + i), 0, -0.2)
		r.rig.armR.rotation = Vector3(-1.35 - 0.3 * sin(t * 7.0 + i), 0, 0.2)
	_all("lamp_pos", Vector3(-22, 14, 8.0 - fmod(t * 46.0, 90.0)))
	_all("lamp_col", EMBER * 0.75)


# --- pasukan mesin melompati pagar

func _horde() -> void:
	_light.merge({key_dir = Vector3(-0.55, 0.6, 0.55), key_col = PALE * 0.72, rim_col = EMBER * 0.6, amb = 0.1, fog = Vector2(60, 270)}, true)
	_box(root, Vector3(700, 1, 500), _clay(Vector3(0.18, 0.19, 0.15), {vcol = 0.0, rim_col = Vector3.ZERO}), Vector3(0, -0.5, -80))
	var iron := _clay(Vector3(0.5, 0.52, 0.55))
	var bars := []
	for i in 70:
		bars.append([Vector3(-122.0 + i * 3.5, 0, 0), 0.6, 13.0, 0.6])
	_blocks(bars, iron)
	for y: float in [2.0, 11.0]:
		_box(root, Vector3(246, 0.8, 0.8), iron, Vector3(0, y, 0))
	for i in 5:
		_box(root, Vector3(2.4, 15, 2.4), _clay(Vector3(0.6, 0.58, 0.55)), Vector3(-112.0 + i * 56.0, 7.5, 0))
	# kobaran di belakang barisan membentuk siluet mereka
	_box(root, Vector3(620, 70, 1), _clay(EMBER * 0.22, {glow = 1.0, vcol = 0.0, fog = Vector2(900, 1500)}), Vector3(0, 20, -200))
	for i in 7:
		_drift(root, 60, {tint = EMBER, tint_b = AMBER, box = Vector3(46, 66, 10), vel = Vector3(4, 40, 0), sway = Vector3(5, 0, 0), dot_size = Vector2(4.4, 4.4), power = 0.8}, Vector3(-165.0 + i * 55.0, 30, -186))
	var spots := []
	for row in 9:
		for i in 13:
			spots.append(Vector3(-96.0 + i * 16.0 + (8.0 if row % 2 else 0.0) + _rng.randf_range(-1.5, 1.5), 0, -26.0 - row * 15.0))
	_n.far = _legion("C", spots, {gain = 2.6})
	_n.jump = []
	for i in 9:
		_n.jump.append([_robot(root, ["C", "B", "A"][i % 3], Vector3.ZERO, 0.0, {gain = 3.0, amb = 0.16}), -66.0 + i * 16.5 + _rng.randf_range(-3, 3), i * 0.37 + _rng.randf() * 0.3])
	_drift(root, 90, {tint = PALE * 0.6, box = Vector3(190, 8, 70), vel = Vector3(4, 1, 6), dot_size = Vector2(0.7, 0.7), power = 0.6}, Vector3(0, 3, 10))
	_n.beams = []
	for s: float in [-1.0, 1.0]:
		var b := _beam(root, 2.0, 26.0, 190.0, PALE, 0.5).get_parent() as Node3D
		b.position = Vector3(s * 92.0, 40, -150)
		_n.beams.append(b)


func _horde_go(t: float, k: float) -> void:
	_look(Vector3(lerpf(-22, 14, k), lerpf(5.0, 27.0, k), lerpf(46, 66, k)), Vector3(0, lerpf(13.0, 7.0, k), lerpf(0, -20, k)), 44.0)
	var ph := t * 5.4
	var rig: Dictionary = _n.far.rig
	_stride(rig, ph, 0.62)
	rig.armL.rotation = Vector3(-1.1 + 0.2 * sin(ph), 0, -0.1)
	rig.armR.rotation = Vector3(-1.1 - 0.2 * sin(ph), 0, 0.1)
	_march(_n.far, Vector3(0, 0, t * 3.4))
	for i in 9:
		var e: Array = _n.jump[i]
		var r: Dictionary = e[0]
		var c: float = t - e[2]
		var u := clampf(c / 0.95, 0.0, 1.0)
		var walk := maxf(0.0, c - 0.95)
		r.group.position = Vector3(e[1], 19.0 * sin(PI * u), lerpf(-15.0, 13.0, u) + walk * 7.5)
		if u <= 0.0 or u >= 1.0:
			_stride(r.rig, t * 5.8 + i, 0.62)
			r.rig.inner.rotation.x = 0.0
		else:
			for s in ["L", "R"]:
				r.rig["thigh" + s].rotation.x = -1.1 * sin(PI * u)
				r.rig["shin" + s].rotation.x = 1.5 * sin(PI * u)
			r.rig.inner.rotation.x = 0.35 * cos(PI * u)
		r.rig.armL.rotation.x = -1.2 - 1.3 * sin(PI * u)
		r.rig.armR.rotation.x = -1.2 - 1.3 * sin(PI * u)
	for i in 2:
		_n.beams[i].rotation = Vector3(0.9 + 0.2 * sin(t * 0.8 + i * 2.0), 0, 0.5 * sin(t * 0.7 + i * PI))


# --- menuju Monas

func _refuge() -> void:
	_light.merge({key_dir = Vector3(-0.5, 0.55, 0.6), key_col = PALE * 0.6, rim_col = PALE * 0.3, amb = 0.12, fog = Vector2(120, 760)}, true)
	_box(root, Vector3(900, 1, 1300), _clay(Vector3(0.2, 0.2, 0.17), {vcol = 0.0, rim_col = Vector3.ZERO}), Vector3(0, -0.5, -400))
	var m := _monas(root, _clay(Vector3(1.0, 0.95, 0.86), {key_col = Vector3(1.0, 0.92, 0.78), key_dir = Vector3(-0.35, 0.1, 0.93), amb = 0.35, fog = Vector2(900, 1500)}), _clay(AMBER, {glow = 1.0, vcol = 0.0, gain = 1.3}))
	m.position = Vector3(0, 0, -430)
	m.scale = Vector3.ONE * 3.0
	for s: float in [-1.0, 1.0]:
		var b := _beam(root, 3.0, 26.0, 430.0, AMBER * 0.8, 0.28).get_parent() as Node3D
		b.position = Vector3(s * 95.0, 0, -380)
		b.rotation.z = s * 0.2
	_n.pass = []
	var tile := _clay(PALE * 0.42, {vcol = 0.0, fog = Vector2(60, 330)})
	for i in 24:
		_n.pass.append([_box(root, Vector3(44, 0.2, 1.0), tile, Vector3(0, 0.1, 0)), i * 18.0])
	for x: float in [-22.0, 22.0]:
		_box(root, Vector3(1.4, 0.8, 900), _clay(PALE * 0.7, {vcol = 0.0, fog = Vector2(80, 420)}), Vector3(x, 0.4, -380))
	var steel := _clay(Vector3(0.5, 0.5, 0.52))
	var leaf := _clay(Vector3(0.24, 0.42, 0.24), {rim_col = AMBER * 0.25})
	for i in 11:
		for s: float in [-1.0, 1.0]:
			var p := _node(root, Vector3(s * 28.0, 0, 0))
			MeshKit.tube(p, steel, [Vector3.ZERO, Vector3(0, 17, 0)], 0.5, 6)
			_ball(p, 2.0, _clay(AMBER, {glow = 1.0, vcol = 0.0}), Vector3(0, 18.5, 0), 8)
			_n.pass.append([p, i * 40.0])
			var tr := _node(root, Vector3(s * _rng.randf_range(46, 60), 0, 0))
			MeshKit.limb(tr, _clay(Vector3(0.36, 0.28, 0.2)), Vector3.ZERO, Vector3(0, 14, 0), 1.3, 0.8)
			for j in 4:
				_ball(tr, _rng.randf_range(6, 9), leaf, Vector3(_rng.randf_range(-6, 6), _rng.randf_range(15, 25), _rng.randf_range(-5, 5)), 7)
			_n.pass.append([tr, i * 40.0 + 20.0])
	_drift(root, 110, {tint = PALE, box = Vector3(1200, 420, 30), dot_size = Vector2(2.6, 2.6), power = 0.6, twinkle = 0.9}, Vector3(0, 330, -700))
	_drift(root, 80, {tint = EMBER, tint_b = AMBER, box = Vector3(120, 50, 160), vel = Vector3(5, 5, 24), sway = Vector3(3, 0, 0), dot_size = Vector2(0.55, 0.55), twinkle = 0.6}, Vector3(0, 24, -40))
	_n.man = _gibran(root, false)
	_n.man.g.rotation.y = PI


func _refuge_go(t: float, k: float) -> void:
	var slow := smoothstep(0.62, 0.98, k)
	_look(Vector3(lerpf(9, -7, k), lerpf(4.5, 13.0, k), lerpf(27, 47, k)), Vector3(0, lerpf(15.0, 17.0, k), -40), 46.0)
	_n.ph = _n.get("ph", 0.0) + (t - _n.get("t", 0.0)) * lerpf(10.0, 5.0, slow)
	_n.way = _n.get("way", 0.0) + (t - _n.get("t", 0.0)) * lerpf(44.0, 12.0, slow)
	_n.t = t
	_run(_n.man, _n.ph, lerpf(0.95, 0.5, slow))
	_scarf(_n.man, t, 1.6)
	_n.man.head.rotation.x = -0.3 * slow
	for e: Array in _n.pass:
		e[0].position.z = fposmod(e[1] + _n.way, 440.0) - 390.0


# --- "I WILL FIGHT."

func _stand() -> void:
	_light.merge({key_dir = Vector3(-0.5, 0.45, 0.75), key_col = Vector3(1.0, 0.8, 0.55) * 0.9, rim_col = EMBER * 0.7, amb = 0.16, fog = Vector2(120, 760)}, true)
	_box(root, Vector3(900, 1, 1300), _clay(Vector3(0.24, 0.21, 0.18), {vcol = 0.0, rim_col = Vector3.ZERO, fog = Vector2(40, 330)}), Vector3(0, -0.5, -300))
	var m := _monas(root, _clay(Vector3(1.0, 0.95, 0.86), {key_col = Vector3(1.0, 0.88, 0.7) * 0.8, key_dir = Vector3(-0.35, 0.1, 0.93), amb = 0.3, fog = Vector2(900, 1500)}), _clay(AMBER, {glow = 1.0, vcol = 0.0, gain = 1.3}))
	m.position = Vector3(30, 0, -300)
	m.scale = Vector3.ONE * 2.0
	for r: float in [36.0, 58.0, 92.0]:
		_torus(root, r, 0.5, _clay(PALE * 0.5, {vcol = 0.0, fog = Vector2(60, 330)}), Vector3(0, 0.1, 0))
	for s: float in [-1.0, 1.0]:
		var b := _beam(root, 3.0, 24.0, 330.0, AMBER * 0.8, 0.3).get_parent() as Node3D
		b.position = Vector3(30.0 + s * 70.0, 0, -270)
		b.rotation.z = s * 0.2
	_drift(root, 110, {tint = PALE, box = Vector3(1200, 360, 30), dot_size = Vector2(2.6, 2.6), power = 0.6, twinkle = 0.9}, Vector3(0, 300, -700))
	_drift(root, 150, {tint = EMBER, tint_b = AMBER, box = Vector3(80, 40, 70), vel = Vector3(9, 5, 0), sway = Vector3(2, 0, 2), dot_size = Vector2(0.34, 0.34), twinkle = 0.6}, Vector3(0, 18, 0))
	_n.man = _gibran(root)
	# punggung mesin-mesin yang mengepung, di depan kamera
	_n.ring = []
	for i in 4:
		_n.ring.append(_robot(root, ["B", "C", "C", "A"][i], Vector3([-15.0, 17.0, -27.0, 30.0][i], 0, [19.0, 21.0, 12.0, 9.0][i]), PI + [0.55, -0.6, 1.0, -1.1][i], {gain = 1.5, amb = 0.05}))


func _stand_go(t: float, k: float) -> void:
	var turn := smoothstep(0.04, 0.27, k)
	var up := smoothstep(0.36, 0.5, k)
	var push := smoothstep(0.3, 1.0, k)
	_look(Vector3(lerpf(-9, -5, push), lerpf(9.5, 4.6, push), lerpf(44, 23, push)), Vector3(lerpf(2, 1.4, push), lerpf(9.0, 8.4, push), 0), 40.0)
	var h: Dictionary = _n.man
	h.g.rotation.y = lerpf(PI, -0.18, turn)
	var step := sin(PI * clampf(k / 0.27, 0.0, 1.0))
	for i in 2:
		h.legs[i][0].rotation = Vector3((-0.35 if i else 0.35) * step + (-0.12 if i == 0 else 0.1), 0, (0.12 if i else -0.12))
		h.legs[i][1].rotation.x = 0.1 + 0.4 * step
	var breath := sin(t * 3.4) * lerpf(0.05, 0.015, up)
	_lean(h, lerpf(0.34, -0.03, up) + breath)
	h.head.rotation = Vector3(lerpf(0.35, -0.1, up), 0, 0)
	_scarf(h, t, 1.1)
	for i in 4:
		var r: Dictionary = _n.ring[i]
		r.rig.inner.rotation.x = 0.16 + 0.05 * sin(t * 1.3 + i)
		r.rig.armL.rotation = Vector3(-0.7 + 0.12 * sin(t * 1.7 + i), 0, -0.25)
		r.rig.armR.rotation = Vector3(-0.7 - 0.12 * sin(t * 1.5 + i), 0, 0.25)
		r.group.position.y = -3.0 * push
