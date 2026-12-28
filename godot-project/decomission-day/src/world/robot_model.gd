extends RefCounted

## Bentuk robot per kelas: C bercakar, B prajurit, A tank berjalan, boss gabungan.

var kind := "C"


func _mats() -> Dictionary:
	var look: Dictionary = Pal.CLASS_LOOK.get(kind, Pal.CLASS_LOOK["C"])
	return {
		"armor": Pal.mat(look["armor"], Color.BLACK, 0.0, 0.42, 0.62),
		"metal": Pal.mat(Pal.GUNMETAL, Color.BLACK, 0.0, 0.6, 0.42),
		"joint": Pal.mat(Pal.INK, Color.BLACK, 0.0, 0.78, 0.25),
		"dark": Pal.mat(Color("#14171b"), Color.BLACK, 0.0, 0.82, 0.2),
		"blade": Pal.mat(Color("#8d949b"), Color.BLACK, 0.0, 0.3, 0.8),
		"glow": Pal.mat(look["glow"], look["glow"], 1.15, 0.25, 0.1, false, 1.0, true),
		"eye": Pal.mat(Pal.EYE_RED, Pal.EYE_RED, 1.9, 0.2, 0.0, false, 1.0, true),
	}


func _heavy() -> bool:
	return kind == "A" or kind == "boss"


func _part_torso(g: Node3D) -> void:
	var m := _mats()
	var w := 1.2 if _heavy() else (1.0 if kind == "B" else 0.92)
	MeshKit.hull(g, m["metal"], [[6.0, 0.8, 0.62], [6.7, 0.66, 0.52], [7.4, 0.95 * w, 0.66], [8.5, 1.5 * w, 0.92], [9.5, 1.62 * w, 0.86], [10.05, 0.8, 0.55]])
	for k in 3:
		MeshKit.hull(g, m["dark"], [[0.0, 0.78 - 0.06 * k, 0.2], [0.4, 0.86 - 0.06 * k, 0.26]], Vector3(0, 7.15 - 0.47 * k, 0.55), Vector3(-6, 0, 0))
	for sx: float in [-1.0, 1.0]:
		# pelat dada bersudut + lampu dada
		MeshKit.prism(g, m["armor"], MeshKit.mir([Vector2(0.16, 0.0), Vector2(1.05, 0.25), Vector2(1.62, 1.1), Vector2(1.45, 1.85), Vector2(0.34, 1.95), Vector2(0.16, 1.5)], sx * w), 0.55, Vector3(0, 7.65, 0.92), Vector3(-9, sx * 13.0, 0), 0.12)
		MeshKit.prism(g, m["metal"], MeshKit.mir([Vector2(0.5, 0.0), Vector2(1.3, 0.2), Vector2(1.2, 0.75), Vector2(0.55, 0.6)], sx * w), 0.3, Vector3(0, 7.0, 0.78), Vector3(8, sx * 16.0, 0), 0.07)
		ProceduralBuilder.add_box(g, Vector3(0.62, 0.13, 0.12), m["glow"], Vector3(sx * 0.98 * w, 9.15, 1.16), Vector3(-9, sx * 13.0, sx * 8.0))
		# rok pinggul, kabel tulang belakang
		MeshKit.tube(g, m["dark"], [Vector3(sx * 0.62, 6.4, -0.6), Vector3(sx * 1.05, 7.2, -0.95), Vector3(sx * 0.95, 8.0, -1.5)], 0.13, 5)
		MeshKit.tube(g, m["dark"], [Vector3(sx * 0.4, 9.7, -1.4), Vector3(sx * 0.62, 10.5, -1.0), Vector3(sx * 0.42, 10.8, -0.45)], 0.12, 5)
	MeshKit.hull(g, m["joint"], [[-2.0 * w, 0.38, 0.4], [-1.2, 0.52, 0.62], [1.2, 0.52, 0.62], [2.0 * w, 0.38, 0.4]], Vector3(0, 9.55, -0.05), Vector3.ZERO, "x")
	MeshKit.lathe(g, m["dark"], [[0.5, 9.9], [0.42, 10.2], [0.5, 10.3], [0.4, 10.6]], 8)
	# reaktor dada
	var rr := 0.55 if _heavy() else 0.42
	MeshKit.lathe(g, m["joint"], [[0.0, 0.0], [rr + 0.2, 0.0], [rr + 0.2, 0.2], [rr, 0.3], [rr, 0.1]], 10, Vector3(0, 8.35, 1.0), Vector3(82, 0, 0))
	MeshKit.lathe(g, m["glow"], [[rr, 0.12], [rr * 0.7, 0.24], [0.0, 0.3]], 10, Vector3(0, 8.35, 1.0), Vector3(82, 0, 0))
	# ransel daya dengan kisi menyala
	MeshKit.hull(g, m["dark"], [[6.9, 0.6, 0.3], [7.3, 0.98 * w, 0.52], [9.2, 1.08 * w, 0.58], [9.85, 0.7 * w, 0.34]], Vector3(0, 0, -1.42))
	for sx: float in [-1.0, 1.0]:
		MeshKit.hull(g, m["armor"], [[7.2, 0.14, 0.4], [9.4, 0.18, 0.5]], Vector3(sx * 0.98 * w, 0, -1.5))
	for k in 3:
		ProceduralBuilder.add_box(g, Vector3(0.95, 0.12, 0.14), m["glow"], Vector3(0, 7.7 + 0.42 * k, -2.0))
	if kind == "C" or kind == "boss":
		for k in 3:
			MeshKit.prism(g, m["armor"], [Vector2(0.3, -0.5), Vector2(0.2, 0.55), Vector2(-1.25, 1.0), Vector2(-0.35, -0.2)], 0.2, Vector3(0, 9.9 - 0.95 * k, -1.7), Vector3.ZERO, 0.05, "x")
	if kind == "B":
		MeshKit.hull(g, m["metal"], [[0.0, 0.3, 0.3], [1.3, 0.3, 0.3]], Vector3(-1.45, 7.0, -1.25))
		MeshKit.tube(g, m["dark"], [Vector3(-0.8, 9.6, -1.7), Vector3(-0.85, 12.6, -2.05)], 0.06, 4)
		ProceduralBuilder.add_sphere(g, 0.15, m["eye"], Vector3(-0.85, 12.7, -2.05), Vector3.ONE, 6, 4)
	if _heavy():
		for sx: float in [-1.0, 1.0]:
			MeshKit.lathe(g, m["metal"], [[0.0, 0.0], [0.42, 0.0], [0.42, 1.5], [0.5, 1.6], [0.5, 1.95], [0.34, 1.95], [0.34, 1.7]], 9, Vector3(sx * 0.72, 9.0, -1.7), Vector3(-16, 0, sx * -10.0))
			MeshKit.lathe(g, m["glow"], [[0.33, 1.72], [0.0, 1.75]], 9, Vector3(sx * 0.72, 9.0, -1.7), Vector3(-16, 0, sx * -10.0))
			MeshKit.prism(g, m["armor"], MeshKit.mir([Vector2(0.3, 0.0), Vector2(1.5, -0.2), Vector2(1.75, 0.75), Vector2(0.9, 1.0)], sx), 0.24, Vector3(0, 9.75, 0.55), Vector3(-24, sx * 20.0, 0), 0.07)


## Panggul dan rok: ikut kaki saat badan terbelah.
func _part_pelvis(g: Node3D) -> void:
	var m := _mats()
	for sx: float in [-1.0, 1.0]:
		MeshKit.prism(g, m["armor"], [Vector2(-0.72, 0.1), Vector2(0.72, 0.1), Vector2(0.62, -1.1), Vector2(0.1, -1.75), Vector2(-0.5, -1.2)], 0.26, Vector3(sx * 1.62, 6.0, 0.05), Vector3(0, 0, sx * 9.0), 0.07, "x")
	MeshKit.prism(g, m["armor"], [Vector2(-0.52, 0.1), Vector2(0.52, 0.1), Vector2(0.4, -0.95), Vector2(0.0, -1.35), Vector2(-0.4, -0.95)], 0.3, Vector3(0, 5.95, 0.9), Vector3(6, 0, 0), 0.08)
	MeshKit.hull(g, m["joint"], [[5.05, 0.6, 0.55], [5.5, 1.3, 0.78], [6.05, 1.18, 0.74], [6.25, 0.8, 0.6]])


func _part_head(g: Node3D) -> void:
	var m := _mats()
	if _heavy():
		MeshKit.hull(g, m["metal"], [[0.25, 0.75, 0.75], [0.7, 1.05, 0.95], [1.6, 1.1, 0.98], [2.1, 0.75, 0.7]])
		MeshKit.prism(g, m["armor"], [Vector2(-1.25, 0.0), Vector2(1.25, 0.0), Vector2(1.05, 0.55), Vector2(0.4, 0.8), Vector2(-0.4, 0.8), Vector2(-1.05, 0.55)], 1.9, Vector3(0, 1.62, 0.05), Vector3(8, 0, 0), 0.16)
		MeshKit.prism(g, m["armor"], [Vector2(-0.85, 0.0), Vector2(0.85, 0.0), Vector2(0.6, -0.62), Vector2(-0.6, -0.62)], 0.4, Vector3(0, 0.92, 0.95), Vector3(-10, 0, 0), 0.08)
		ProceduralBuilder.add_box(g, Vector3(1.9, 0.52, 0.5), m["dark"], Vector3(0, 1.28, 0.82))
		for ex: float in [-0.58, 0.0, 0.58]:
			MeshKit.lathe(g, m["eye"], [[0.22, 0.0], [0.17, 0.12], [0.0, 0.15]], 8, Vector3(ex, 1.28, 1.04), Vector3(90, 0, 0))
		ProceduralBuilder.add_box(g, Vector3(0.5, 0.16, 0.9), m["glow"], Vector3(0, 2.48, -0.1))
	elif kind == "B":
		MeshKit.hull(g, m["metal"], [[0.3, 0.55, 0.6], [0.75, 0.82, 0.86], [1.5, 0.88, 0.95], [2.1, 0.62, 0.72], [2.32, 0.25, 0.35]])
		MeshKit.hull(g, m["armor"], [[1.55, 0.95, 1.0], [2.05, 0.74, 0.84], [2.42, 0.3, 0.42]], Vector3(0, 0, -0.04))
		MeshKit.prism(g, m["armor"], [Vector2(-1.35, 0.35), Vector2(-0.2, 0.95), Vector2(0.95, 0.4), Vector2(0.7, 0.05), Vector2(-1.0, 0.0)], 0.2, Vector3(0, 2.1, -0.05), Vector3.ZERO, 0.05, "x")
		for sx: float in [-1.0, 1.0]:
			ProceduralBuilder.add_box(g, Vector3(0.95, 0.26, 0.3), m["eye"], Vector3(sx * 0.4, 1.3, 0.86), Vector3(0, sx * 24.0, sx * 13.0))
			MeshKit.lathe(g, m["joint"], [[0.0, 0.0], [0.36, 0.0], [0.3, 0.28], [0.0, 0.3]], 8, Vector3(sx * 0.8, 1.2, -0.05), Vector3(0, 0, sx * -90.0))
			MeshKit.prism(g, m["armor"], MeshKit.mir([Vector2(0.1, 0.0), Vector2(0.72, 0.2), Vector2(0.6, -0.62), Vector2(0.15, -0.8)], sx), 0.24, Vector3(0, 1.0, 0.82), Vector3(-12, sx * 22.0, 0), 0.06)
	else:
		# tengkorak baji yang menjorok ke depan
		MeshKit.hull(g, m["metal"], [[-1.05, 0.5, 0.42, 0.4, 0, 1.45], [-0.55, 0.82, 0.74, 0.4, 0, 1.35], [0.35, 0.86, 0.72, 0.35, 0, 1.25], [1.1, 0.52, 0.42, 0.35, 0, 1.0], [1.35, 0.3, 0.24, 0.3, 0, 0.92]], Vector3.ZERO, Vector3.ZERO, "z")
		MeshKit.prism(g, m["armor"], [Vector2(-1.2, 0.3), Vector2(-0.55, 0.62), Vector2(0.55, 0.42), Vector2(1.35, -0.18), Vector2(1.15, -0.34), Vector2(0.4, 0.05), Vector2(-1.05, 0.02)], 1.36, Vector3(0, 1.72, 0.0), Vector3.ZERO, 0.14, "x")
		ProceduralBuilder.add_box(g, Vector3(1.6, 0.24, 0.36), m["eye"], Vector3(0, 1.34, 0.74), Vector3(-14, 0, 0))
		for sx: float in [-1.0, 1.0]:
			MeshKit.prism(g, m["armor"], [Vector2(-0.35, 0.3), Vector2(0.5, 0.15), Vector2(1.25, -0.42), Vector2(0.35, -0.3), Vector2(-0.3, -0.1)], 0.16, Vector3(sx * 0.7, 0.75, 0.2), Vector3(0, sx * -10.0, 0), 0.04, "x")
			MeshKit.prism(g, m["armor"], [Vector2(0.2, -0.2), Vector2(0.1, 0.35), Vector2(-1.0, 0.75), Vector2(-0.45, 0.0)], 0.14, Vector3(sx * 0.78, 1.7, -0.3), Vector3(0, 0, sx * -20.0), 0.04, "x")


func _part_thigh(g: Node3D) -> void:
	var m := _mats()
	var w := 1.18 if _heavy() else 1.0
	ProceduralBuilder.add_sphere(g, 0.6, m["joint"], Vector3.ZERO, Vector3.ONE, 8, 5)
	MeshKit.hull(g, m["metal"], [[-3.0, 0.34, 0.38], [-2.2, 0.48, 0.5], [-0.6, 0.56 * w, 0.62], [-0.1, 0.36, 0.42]])
	MeshKit.hull(g, m["armor"], [[-2.35, 0.42, 0.2], [-1.9, 0.6 * w, 0.3], [-0.65, 0.68 * w, 0.36], [-0.25, 0.4, 0.2]], Vector3(0, 0, 0.42), Vector3(-3, 0, 0))
	MeshKit.tube(g, m["dark"], [Vector3(0, -0.6, -0.62), Vector3(0, -2.5, -0.5)], 0.12, 5)


func _part_shin(g: Node3D) -> void:
	var m := _mats()
	var w := 1.2 if _heavy() else 1.0
	MeshKit.lathe(g, m["joint"], [[0.0, -0.5], [0.44, -0.5], [0.44, 0.5], [0.0, 0.5]], 9, Vector3(0, 0.05, 0.05), Vector3(0, 0, 90))
	MeshKit.prism(g, m["armor"], [Vector2(-0.46, 0.1), Vector2(-0.28, 0.6), Vector2(0.28, 0.6), Vector2(0.46, 0.1), Vector2(0.0, -0.55)], 0.32, Vector3(0, 0.05, 0.56), Vector3(-6, 0, 0), 0.09)
	MeshKit.hull(g, m["metal"], [[-2.6, 0.32, 0.34], [-1.9, 0.42, 0.44], [-0.7, 0.48, 0.52, 0.3, 0, -0.08], [-0.1, 0.32, 0.36]])
	MeshKit.hull(g, m["armor"], [[-2.45, 0.4 * w, 0.24], [-1.8, 0.52 * w, 0.34], [-0.85, 0.54 * w, 0.32], [-0.45, 0.3, 0.18]], Vector3(0, 0, 0.32), Vector3(3, 0, 0))
	MeshKit.tube(g, m["dark"], [Vector3(0, -0.4, -0.52), Vector3(0, -1.5, -0.62), Vector3(0, -2.4, -0.34)], 0.13, 5)


func _part_foot(g: Node3D) -> void:
	var m := _mats()
	MeshKit.hull(g, m["dark"], [[-0.95, 0.4, 0.2, 0.3, 0, -0.1], [-0.4, 0.58, 0.3, 0.3, 0, -0.01], [0.9, 0.62, 0.26, 0.3, 0, -0.05], [1.75, 0.46, 0.14, 0.3, 0, -0.17]], Vector3.ZERO, Vector3.ZERO, "z")
	for sx: float in [-1.0, 1.0]:
		MeshKit.prism(g, m["armor"], [Vector2(-0.25, 0.42), Vector2(0.45, 0.36), Vector2(1.5, 0.0), Vector2(1.45, -0.16), Vector2(-0.2, -0.05)], 0.46, Vector3(sx * 0.28, 0.12, 0.3), Vector3(0, sx * 5.0, 0), 0.07, "x")
	MeshKit.hull(g, m["metal"], [[-0.1, 0.34, 0.36], [0.5, 0.28, 0.3]])


func _part_arm(g: Node3D, side: float, has_gun: bool) -> void:
	var m := _mats()
	ProceduralBuilder.add_sphere(g, 0.6, m["joint"], Vector3.ZERO, Vector3.ONE, 9, 5)
	if _heavy():
		# bahu tank dua lapis bergaris lampu
		MeshKit.hull(g, m["armor"], [[-1.0, 0.72, 1.05, 0.3, side * 0.62], [-0.3, 1.05, 1.32, 0.3, side * 0.48], [0.5, 0.95, 1.15, 0.35, side * 0.3], [0.95, 0.5, 0.66, 0.35, side * 0.1]])
		MeshKit.hull(g, m["metal"], [[-1.7, 0.5, 0.8, 0.3, side * 0.6], [-0.9, 0.72, 0.98, 0.3, side * 0.55]])
		ProceduralBuilder.add_box(g, Vector3(0.16, 0.18, 1.5), m["glow"], Vector3(side * 1.5, -0.25, 0))
	elif kind == "B":
		MeshKit.prism(g, m["armor"], [Vector2(-0.85, -0.7), Vector2(-0.95, 0.2), Vector2(-0.45, 0.72), Vector2(0.45, 0.72), Vector2(0.95, 0.2), Vector2(0.8, -0.7), Vector2(0.0, -1.05)], 0.5, Vector3(side * 0.55, 0.1, 0), Vector3(0, 0, side * -16.0), 0.14, "x")
		ProceduralBuilder.add_box(g, Vector3(0.12, 0.62, 0.16), m["glow"], Vector3(side * 0.86, 0.05, 0.4), Vector3(0, 0, side * -16.0))
	else:
		MeshKit.hull(g, m["armor"], [[-0.75, 0.42, 0.62, 0.35, side * 0.32], [0.0, 0.66, 0.84, 0.35, side * 0.2], [0.6, 0.4, 0.5, 0.35, side * 0.05]])
		MeshKit.prism(g, m["armor"], MeshKit.mir([Vector2(0.0, -0.3), Vector2(0.5, 0.0), Vector2(1.35, 0.95), Vector2(0.1, 0.35)], side), 0.3, Vector3(side * 0.3, 0.2, -0.1), Vector3.ZERO, 0.06)
	MeshKit.hull(g, m["metal"], [[-1.95, 0.32, 0.34], [-1.2, 0.42, 0.44], [-0.3, 0.38, 0.42]])
	MeshKit.lathe(g, m["joint"], [[0.0, -0.44], [0.4, -0.44], [0.4, 0.44], [0.0, 0.44]], 8, Vector3(0, -1.95, 0), Vector3(0, 0, 90))
	var fw := 1.25 if _heavy() else 1.0
	MeshKit.hull(g, m["armor"], [[-3.55, 0.36 * fw, 0.4 * fw], [-3.0, 0.52 * fw, 0.56 * fw], [-2.3, 0.5 * fw, 0.52 * fw], [-2.05, 0.3, 0.34]])
	MeshKit.tube(g, m["dark"], [Vector3(side * 0.36, -1.3, -0.3), Vector3(side * 0.62, -2.1, -0.42), Vector3(side * 0.42, -3.0, -0.4)], 0.1, 5)
	MeshKit.hull(g, m["joint"], [[-4.2, 0.26, 0.34], [-3.75, 0.36, 0.42], [-3.45, 0.26, 0.3]])
	if has_gun:
		pass
	else:
		for cx: float in [-0.34, 0.0, 0.34]:
			var bl := 1.25 if kind == "boss" else 1.0
			MeshKit.prism(g, m["blade"], [Vector2(-0.2, 0.15), Vector2(0.24, 0.1), Vector2(0.5, -0.6 * bl), Vector2(0.42, -1.35 * bl), Vector2(0.02, -2.1 * bl), Vector2(0.14, -1.25 * bl), Vector2(0.02, -0.6 * bl)], 0.16, Vector3(cx, -4.0, 0.12), Vector3(0, 0, cx * 34.0), 0.05, "x")
		MeshKit.prism(g, m["blade"], [Vector2(-0.1, 0.1), Vector2(0.2, 0.0), Vector2(0.28, -0.7), Vector2(0.0, -1.2), Vector2(-0.02, -0.55)], 0.15, Vector3(-side * 0.42, -3.85, 0.0), Vector3(0, -side * 60.0, -side * 26.0), 0.04, "x")


func _part_gun(g: Node3D) -> void:
	var m := _mats()
	var y := -3.78
	if _heavy():
		MeshKit.prism(g, m["dark"], [Vector2(-1.1, -0.5), Vector2(-1.2, 0.3), Vector2(-0.3, 0.62), Vector2(1.7, 0.62), Vector2(2.2, 0.35), Vector2(2.2, -0.35), Vector2(1.2, -0.6)], 0.95, Vector3(0, y, 0), Vector3.ZERO, 0.12, "x")
		MeshKit.prism(g, m["armor"], [Vector2(-0.6, 0.1), Vector2(-0.1, 0.55), Vector2(1.6, 0.55), Vector2(1.4, 0.0)], 1.12, Vector3(0, y + 0.12, 0), Vector3.ZERO, 0.08, "x")
		var ribs: Array = [[0.0, 0.0]]
		for k in 5:
			ribs.append_array([[0.44, 0.36 * k], [0.44, 0.36 * k + 0.2], [0.32, 0.36 * k + 0.22], [0.32, 0.36 * k + 0.34]])
		ribs.append([0.0, 1.8])
		MeshKit.lathe(g, m["metal"], ribs, 9, Vector3(0, y, 2.1), Vector3(90, 0, 0), 30.0)
		MeshKit.lathe(g, m["joint"], [[0.2, 0.0], [0.2, 0.35], [0.36, 0.42], [0.36, 0.9], [0.22, 0.9], [0.22, 0.6]], 9, Vector3(0, y, 3.8), Vector3(90, 0, 0))
		MeshKit.lathe(g, m["metal"], [[0.0, -0.42], [0.62, -0.42], [0.62, 0.42], [0.0, 0.42]], 10, Vector3(0, y - 0.75, 0.6), Vector3(0, 0, 90))
		ProceduralBuilder.add_box(g, Vector3(1.0, 0.12, 0.9), m["glow"], Vector3(0, y + 0.3, 1.0))
		return
	MeshKit.prism(g, m["dark"], [Vector2(-1.5, -0.28), Vector2(-1.55, 0.18), Vector2(-0.6, 0.24), Vector2(-0.3, 0.4), Vector2(1.7, 0.4), Vector2(2.0, 0.24), Vector2(2.0, -0.2), Vector2(0.5, -0.28), Vector2(-0.6, -0.06)], 0.42, Vector3(0, y, 0.1), Vector3.ZERO, 0.07, "x")
	MeshKit.prism(g, m["metal"], [Vector2(0.0, -0.2), Vector2(1.9, -0.2), Vector2(1.9, 0.2), Vector2(0.0, 0.26)], 0.52, Vector3(0, y, 1.3), Vector3.ZERO, 0.06, "x")
	MeshKit.prism(g, m["armor"], [Vector2(-0.2, 0.0), Vector2(0.34, 0.0), Vector2(0.62, -0.95), Vector2(0.14, -1.05)], 0.28, Vector3(0, y - 0.2, 0.75), Vector3.ZERO, 0.05, "x")
	MeshKit.lathe(g, m["metal"], [[0.0, 0.0], [0.13, 0.0], [0.13, 1.0], [0.22, 1.05], [0.22, 1.5], [0.1, 1.5]], 8, Vector3(0, y, 3.15), Vector3(90, 0, 0))
	MeshKit.lathe(g, m["joint"], [[0.0, -0.45], [0.17, -0.45], [0.14, 0.1], [0.2, 0.45], [0.0, 0.45]], 8, Vector3(0, y + 0.62, 0.7), Vector3(90, 0, 0))
	ProceduralBuilder.add_box(g, Vector3(0.18, 0.18, 0.08), m["eye"], Vector3(0, y + 0.62, 1.18))
