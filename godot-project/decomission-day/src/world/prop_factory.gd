class_name PropFactory
extends RefCounted

## Pabrik prop 3D low-poly bergaya GIBS 2045 (perabot kantor futuristik,
## kendaraan taktis GRD LTV-45, pickup musuh, pintu geser, tangga, lift, marker).

static func build_furniture(kind: String, sx: float, sy: float, sz: float) -> Node3D:
	var root := Node3D.new()
	root.name = "Prop_%s" % kind
	MeshBaker.attach(root, "furn_%s_%.1f_%.1f_%.1f" % [kind, sx, sy, sz], _furniture_parts.bind(kind, sx, sy, sz))
	ProceduralBuilder.add_contact(root, sx + 5.0, sz + 5.0, 0.6, 0.5)
	return root


static func _screen(g: Node3D, w: float, h: float, col: Color, pos: Vector3, rot: Vector3, variant: int = 0) -> MeshInstance3D:
	var q := QuadMesh.new(); q.size = Vector2(w, h)
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = Pal.screen_mat(col, 1.5, variant)
	mi.position = pos
	mi.rotation_degrees = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_child(mi)
	return mi


static func _monitor(g: Node3D, w: float, h: float, at: Vector3, yaw: float, variant: int) -> void:
	var n := Node3D.new(); n.position = at; n.rotation_degrees = Vector3(0, yaw, 0); g.add_child(n)
	var dark := Pal.mat(Color("#1a1c1f"), Color.BLACK, 0.0, 0.5, 0.3)
	MeshKit.lathe(n, dark, [[0.0, 0.0], [1.2, 0.0], [1.1, 0.2], [0.25, 0.3], [0.25, 1.4], [0.0, 1.4]], 9)
	MeshKit.prism(n, dark, [Vector2(-w * 0.5, 0.9), Vector2(w * 0.5, 0.9), Vector2(w * 0.5, 0.9 + h), Vector2(-w * 0.5, 0.9 + h)], 0.5, Vector3(0, 0, 0), Vector3(-6, 0, 0), 0.12)
	_screen(n, w * 0.92, h * 0.88, Pal.TECH, Vector3(0, 0.9 + h * 0.5, 0.18), Vector3(-6, 0, 0), variant)


static func _furniture_parts(root: Node3D, kind: String, sx: float, sy: float, sz: float) -> void:
	var m_metal := Pal.mat(Color("#4a4f52"), Color.BLACK, 0.0, 0.52, 0.45)
	var m_steel := Pal.mat(Color("#757c80"), Color.BLACK, 0.0, 0.42, 0.6)
	var m_panel := Pal.mat(Color("#8a8578"), Color.BLACK, 0.0, 0.72, 0.05)
	var m_wood := Pal.mat(Color("#6b4e33"), Color.BLACK, 0.0, 0.6, 0.02)
	var m_ink := Pal.mat(Color("#1c1e21"), Color.BLACK, 0.0, 0.62, 0.2)
	var m_cloth := Pal.mat(Color("#4d5a58"), Color.BLACK, 0.0, 0.95)
	var m_tech := Pal.mat(Pal.TECH, Pal.TECH, 1.3, 0.35, 0.0, false, 1.0, true)
	var m_amb := Pal.mat(Pal.AMBER, Pal.AMBER, 1.3, 0.35, 0.0, false, 1.0, true)
	var rng := RandomNumberGenerator.new(); rng.seed = hash("%s_%.1f_%.1f" % [kind, sx, sz])
	var compat := RenderingServer.get_current_rendering_method() == "gl_compatibility"
	var hx := sx * 0.5; var hz := sz * 0.5
	match kind:
		"cupboard", "rack":
			# rak server: rangka siku, bilah berjajar, LED, pintu kisi di kedua muka panjang
			var long_x := sx >= sz
			ProceduralBuilder.add_box(root, Vector3(sx * 0.94, sy * 0.96, sz * 0.94), m_ink, Vector3(0, sy * 0.49, 0))
			for cx: float in [-1.0, 1.0]:
				for cz: float in [-1.0, 1.0]:
					ProceduralBuilder.add_box(root, Vector3(0.9, sy, 0.9), m_steel, Vector3(cx * (hx - 0.45), sy * 0.5, cz * (hz - 0.45)))
			ProceduralBuilder.add_box(root, Vector3(sx, 0.7, sz), m_metal, Vector3(0, sy - 0.35, 0))
			ProceduralBuilder.add_box(root, Vector3(sx, 0.8, sz), m_metal, Vector3(0, 0.4, 0))
			var ln := (sx if long_x else sz) - 2.0
			var cols := maxi(1, roundi(ln / 9.0))
			var rows := maxi(2, roundi(sy / 4.2)) if compat else maxi(3, roundi(sy / 2.4))
			for f: float in [-1.0, 1.0]:
				var n := Node3D.new(); n.rotation_degrees = Vector3(0, (0.0 if long_x else 90.0) + (180.0 if f < 0.0 else 0.0), 0); root.add_child(n)
				var d := (hz if long_x else hx) * 0.97
				for c in cols:
					var w := ln / float(cols)
					var x := -ln * 0.5 + w * (float(c) + 0.5)
					for r in rows:
						var y := 1.4 + (sy - 2.6) * (float(r) + 0.5) / float(rows)
						var hh := (sy - 2.6) / float(rows)
						ProceduralBuilder.add_box(n, Vector3(w * 0.9, hh * 0.78, 0.5), m_metal if rng.randf() < 0.7 else m_steel, Vector3(x, y, d))
						if not compat:
							for q in 3:
								ProceduralBuilder.add_box(n, Vector3(w * 0.42, hh * 0.09, 0.12), m_ink, Vector3(x + w * 0.12, y - hh * 0.2 + hh * 0.2 * float(q), d + 0.26))
						if rng.randf() < 0.72:
							ProceduralBuilder.add_box(n, Vector3(0.5, 0.3, 0.12), m_tech if rng.randf() < 0.75 else m_amb, Vector3(x - w * 0.34, y, d + 0.28))
					ProceduralBuilder.add_box(n, Vector3(0.35, sy - 1.6, 0.8), m_steel, Vector3(x - w * 0.5, sy * 0.5, d))
			if not compat:
				for k in 3:
					MeshKit.tube(root, m_ink, [Vector3(-hx * 0.5 + sx * 0.25 * k, sy, -hz * 0.3), Vector3(-hx * 0.5 + sx * 0.25 * k, sy + 1.0, 0), Vector3(-hx * 0.4 + sx * 0.25 * k, sy, hz * 0.3)], 0.28, 5)
		"desk", "meeting":
			var th := maxf(0.7, sy * 0.1)
			var mt := m_panel if kind == "meeting" else m_wood
			MeshKit.prism(root, mt, [Vector2(-hx, -hz + 0.8), Vector2(-hx + 0.8, -hz), Vector2(hx - 0.8, -hz), Vector2(hx, -hz + 0.8), Vector2(hx, hz - 0.8), Vector2(hx - 0.8, hz), Vector2(-hx + 0.8, hz), Vector2(-hx, hz - 0.8)], th, Vector3(0, sy - th * 0.5, 0), Vector3.ZERO, 0.16, "y")
			if kind == "desk":
				for s: float in [-1.0, 1.0]:
					var pw := minf(5.0, sx * 0.26)
					ProceduralBuilder.add_box(root, Vector3(pw, sy - th, sz * 0.82), m_metal, Vector3(s * (hx - pw * 0.5 - 0.5), (sy - th) * 0.5, 0))
					if not compat:
						for k in 3:
							ProceduralBuilder.add_box(root, Vector3(pw * 0.88, (sy - th) * 0.27, 0.3), m_steel, Vector3(s * (hx - pw * 0.5 - 0.5), (sy - th) * (0.19 + 0.31 * k), hz * 0.83))
							ProceduralBuilder.add_box(root, Vector3(pw * 0.34, 0.2, 0.3), m_ink, Vector3(s * (hx - pw * 0.5 - 0.5), (sy - th) * (0.23 + 0.31 * k), hz * 0.83 + 0.2))
				ProceduralBuilder.add_box(root, Vector3(sx * 0.6, (sy - th) * 0.6, 0.4), m_metal, Vector3(0, (sy - th) * 0.62, -hz * 0.7))
				var mw := minf(5.4, sx * 0.3)
				_monitor(root, mw, mw * 0.62, Vector3(-mw * 0.56, sy, -sz * 0.22), 10, rng.randi() % 3)
				if sx > 13.0:
					_monitor(root, mw, mw * 0.62, Vector3(mw * 0.56, sy, -sz * 0.22), -10, rng.randi() % 3)
				ProceduralBuilder.add_box(root, Vector3(minf(4.6, sx * 0.3), 0.3, 1.5), m_ink, Vector3(0, sy + 0.15, sz * 0.14))
				if not compat:
					ProceduralBuilder.add_box(root, Vector3(0.7, 0.3, 1.0), m_ink, Vector3(minf(3.4, sx * 0.22), sy + 0.15, sz * 0.14))
					for k in 3:
						ProceduralBuilder.add_box(root, Vector3(1.8, 0.1, 2.4), Pal.mat(Color("#b7b1a0"), Color.BLACK, 0.0, 0.9), Vector3(sx * 0.36, sy + 0.08 + 0.1 * k, sz * 0.06), Vector3(0, 14.0 - 17.0 * k, 0))
					MeshKit.lathe(root, Pal.mat(Color("#93402f"), Color.BLACK, 0.0, 0.4), [[0.0, 0.0], [0.44, 0.0], [0.5, 1.0], [0.4, 1.0], [0.36, 0.3]], 9, Vector3(-sx * 0.38, sy, sz * 0.14))
			else:
				for s: float in [-1.0, 1.0]:
					MeshKit.hull(root, m_metal, [[0.0, sx * 0.13, sz * 0.32, 0.2], [0.6, sx * 0.12, sz * 0.28, 0.2], [1.0, sx * 0.04, sz * 0.12, 0.2], [sy - th, sx * 0.05, sz * 0.16, 0.2]], Vector3(s * sx * 0.27, 0, 0))
				ProceduralBuilder.add_box(root, Vector3(sx * 0.5, 0.16, sz * 0.12), m_ink, Vector3(0, sy + 0.05, 0))
				ProceduralBuilder.add_box(root, Vector3(sx * 0.46, 0.14, 0.24), m_tech, Vector3(0, sy + 0.12, 0))
				for k in maxi(2, roundi(sx / 9.0)):
					var x := -hx * 0.7 + sx * 0.7 * float(k) / float(maxi(1, roundi(sx / 9.0) - 1))
					ProceduralBuilder.add_box(root, Vector3(2.4, 0.18, 1.7), m_ink, Vector3(x, sy + 0.1, hz * 0.55 * (1.0 if k % 2 == 0 else -1.0)), Vector3(0, rng.randf_range(-16, 16), 0))
		"console":
			MeshKit.prism(root, m_metal, [Vector2(-hz, 0.0), Vector2(hz * 0.8, 0.0), Vector2(hz, sy * 0.5), Vector2(hz * 0.86, sy * 0.62), Vector2(-hz * 0.1, sy * 0.74), Vector2(-hz * 0.5, sy * 1.18), Vector2(-hz, sy * 1.18)], sx, Vector3.ZERO, Vector3.ZERO, 0.3, "x")
			var cn := maxi(1, roundi(sx / 8.0))
			for k in cn:
				var x := -hx + sx * (float(k) + 0.5) / float(cn)
				_screen(root, sx / cn * 0.82, sy * 0.44, Pal.TECH, Vector3(x, sy * 0.98, -hz * 0.26), Vector3(-42, 0, 0), k)
				for q in 6:
					ProceduralBuilder.add_box(root, Vector3(0.6, 0.24, 0.5), [m_ink, m_steel, m_amb, m_tech][rng.randi() % 4], Vector3(x - sx / cn * 0.3 + sx / cn * 0.12 * q, sy * 0.71, hz * 0.4), Vector3(8, 0, 0))
				ProceduralBuilder.add_box(root, Vector3(sx / cn * 0.7, sy * 0.3, 0.3), m_ink, Vector3(x, sy * 0.24, hz * 0.88), Vector3(-10, 0, 0))
		"planter":
			MeshKit.hull(root, m_panel, [[0.0, hx * 0.82, hz * 0.82, 0.12], [sy * 0.4, hx, hz, 0.12], [sy * 0.46, hx, hz, 0.12], [sy * 0.46, hx * 0.86, hz * 0.86, 0.12]])
			ProceduralBuilder.add_box(root, Vector3(sx * 0.86, 0.3, sz * 0.86), Pal.mat(Color("#33261a"), Color.BLACK, 0.0, 1.0), Vector3(0, sy * 0.44, 0))
			var pr := minf(sx, sz) * 0.42
			var bl: Array = []
			var pn := maxi(1, roundi(maxf(sx, sz) / minf(sx, sz)))
			for k in pn:
				var t := (float(k) + 0.5) / float(pn) - 0.5
				bl.append([Vector3(t * sx if sx >= sz else 0.0, sy * 0.44 + pr * 0.7, t * sz if sz > sx else 0.0), pr])
			MeshKit.foliage(root, bl, 26 * pn, pr * 1.3, 77, LEAF_TONES)
		"sofa", "bench":
			ProceduralBuilder.add_box(root, Vector3(sx * 0.96, sy * 0.22, sz * 0.9), m_ink, Vector3(0, sy * 0.13, 0))
			var cn := maxi(1, roundi(sx / 7.0))
			var cw := (sx - 2.4) / float(cn)
			for k in cn:
				var x := -hx + 1.2 + cw * (float(k) + 0.5)
				MeshKit.hull(root, m_cloth, [[sy * 0.22, cw * 0.46, sz * 0.36, 0.12], [sy * 0.3, cw * 0.49, sz * 0.39, 0.14], [sy * 0.46, cw * 0.49, sz * 0.39, 0.14], [sy * 0.52, cw * 0.42, sz * 0.32, 0.2]], Vector3(x, 0, sz * 0.09))
				MeshKit.hull(root, m_cloth, [[-sz * 0.14, cw * 0.44, sy * 0.24, 0.2], [0.0, cw * 0.49, sy * 0.27, 0.16], [sz * 0.1, cw * 0.44, sy * 0.24, 0.2]], Vector3(x, sy * 0.68, -sz * 0.33), Vector3(-9, 0, 0), "z")
			for s: float in [-1.0, 1.0]:
				MeshKit.hull(root, m_cloth if kind == "sofa" else m_steel, [[0.0, 0.7, sz * 0.46, 0.2], [sy * 0.6, 0.8, sz * 0.47, 0.2], [sy * 0.68, 0.6, sz * 0.42, 0.3]], Vector3(s * (hx - 0.7), 0, 0))
		"chair":
			for k in 5:
				MeshKit.limb(root, m_ink, Vector3(0, 0.9, 0), Vector3(cos(TAU * k / 5.0) * sx * 0.44, 0.4, sin(TAU * k / 5.0) * sx * 0.44), 0.3, 0.22, 5)
			MeshKit.lathe(root, m_steel, [[0.0, 0.4], [0.42, 0.4], [0.3, sy * 0.4], [0.0, sy * 0.4]], 8)
			MeshKit.hull(root, m_cloth, [[sy * 0.4, sx * 0.38, sz * 0.38, 0.25], [sy * 0.46, sx * 0.47, sz * 0.46, 0.25], [sy * 0.52, sx * 0.43, sz * 0.42, 0.28]])
			MeshKit.prism(root, m_cloth, [Vector2(-sx * 0.38, sy * 0.52), Vector2(sx * 0.38, sy * 0.52), Vector2(sx * 0.44, sy * 0.8), Vector2(sx * 0.32, sy * 1.02), Vector2(-sx * 0.32, sy * 1.02), Vector2(-sx * 0.44, sy * 0.8)], 0.7, Vector3(0, 0, -hz * 0.84), Vector3(-7, 0, 0), 0.22)
			for s: float in [-1.0, 1.0]:
				ProceduralBuilder.add_box(root, Vector3(0.5, 0.36, sz * 0.5), m_ink, Vector3(s * sx * 0.48, sy * 0.68, 0))
		"sink", "stall":
			var white := Pal.mat(Color("#a9aca6"), Color.BLACK, 0.0, 0.3, 0.05)
			ProceduralBuilder.add_box(root, Vector3(sx, sy * 0.86, sz), m_panel, Vector3(0, sy * 0.43, 0))
			ProceduralBuilder.add_box(root, Vector3(sx + 0.4, 0.8, sz + 0.4), white, Vector3(0, sy * 0.9, 0))
			var cn := maxi(1, roundi(sx / 8.0))
			for k in cn:
				var x := -hx + sx * (float(k) + 0.5) / float(cn)
				MeshKit.lathe(root, m_ink, [[0.0, 0.0], [minf(2.6, sz * 0.32), 0.05]], 14, Vector3(x, sy * 0.9 + 0.42, 0))
				MeshKit.lathe(root, white, [[minf(2.5, sz * 0.31), 0.0], [minf(2.9, sz * 0.36), 0.3], [minf(3.0, sz * 0.38), 0.0]], 14, Vector3(x, sy * 0.9 + 0.4, 0))
				MeshKit.tube(root, m_steel, [Vector3(x, sy * 0.92, -hz * 0.7), Vector3(x, sy * 0.92 + 2.0, -hz * 0.7), Vector3(x, sy * 0.92 + 1.8, -hz * 0.2)], 0.2, 6)
		"rubble":
			for k in 9:
				var r := rng.randf_range(0.18, 0.34)
				var p := Vector3(rng.randf_range(-0.32, 0.32) * sx, rng.randf_range(0.1, 0.45) * sy, rng.randf_range(-0.32, 0.32) * sz)
				MeshKit.hull(root, [m_panel, Pal.mat(Color("#6d6a63"), Color.BLACK, 0.0, 0.95), m_steel][k % 3], [[-sy * 0.24, sx * r, sz * r * 0.8, 0.35], [0.0, sx * r * 1.1, sz * r, 0.3], [sy * 0.2, sx * r * 0.7, sz * r * 0.6, 0.35]], p, Vector3(rng.randf_range(-24, 24), rng.randf_range(0, 360), rng.randf_range(-24, 24)), "y", 14.0)
			for k in 4:
				var a := Vector3(rng.randf_range(-0.3, 0.3) * sx, sy * 0.3, rng.randf_range(-0.3, 0.3) * sz)
				MeshKit.tube(root, Pal.mat(Color("#6a4a34"), Color.BLACK, 0.0, 0.7, 0.4), [a, a + Vector3(rng.randf_range(-1, 1), sy * 0.4, rng.randf_range(-1, 1)), a + Vector3(rng.randf_range(-2.4, 2.4), sy * 0.75, rng.randf_range(-2.4, 2.4))], 0.16, 4)
		_:
			ProceduralBuilder.add_box(root, Vector3(sx, sy, sz) * 0.95, m_metal, Vector3(0, sy * 0.48, 0))
			for y: float in [0.05, 0.5, 0.95]:
				ProceduralBuilder.add_box(root, Vector3(sx, sy * 0.08, sz), m_steel, Vector3(0, sy * y, 0))
			for cx: float in [-1.0, 1.0]:
				for cz: float in [-1.0, 1.0]:
					ProceduralBuilder.add_box(root, Vector3(1.0, sy, 1.0), m_steel, Vector3(cx * (hx - 0.4), sy * 0.5, cz * (hz - 0.4)))


const VEHICLE_TONES := {"sedan": Color("#7a2f28"), "suv": Color("#39464d"), "pickup": Color("#8c8877")}


static func _car_side(l: float, arch: float, wx: float, low: float, upper: Array) -> Array:
	var p: Array = [Vector2(-l * 0.5, low + 1.2), Vector2(-l * 0.485, low)]
	for cx: float in [-wx, wx]:
		for k in 9:
			var a := PI - PI * float(k) / 8.0
			p.append(Vector2(cx + cos(a) * arch, maxf(low, 3.0 + sin(a) * arch)))
	p.append_array([Vector2(l * 0.485, low), Vector2(l * 0.5, low + 1.2)])
	p.append_array(upper)
	return p


static func _wheel(g: Node3D, pos: Vector3, r: float, w: float, m_tire: Material, m_rim: Material, m_dark: Material) -> void:
	var out := signf(pos.z)
	var n := Node3D.new(); n.position = pos; n.rotation_degrees = Vector3(90.0 * out, 0, 0); g.add_child(n)
	MeshKit.lathe(n, m_tire, [[r * 0.62, -w * 0.5], [r * 0.9, -w * 0.5], [r, -w * 0.34], [r, w * 0.34], [r * 0.9, w * 0.5], [r * 0.64, w * 0.5], [r * 0.6, w * 0.3]], 18)
	MeshKit.lathe(n, m_dark, [[0.0, w * 0.12], [r * 0.62, w * 0.12]], 12)
	MeshKit.lathe(n, m_rim, [[r * 0.54, w * 0.3], [r * 0.64, w * 0.5], [r * 0.6, w * 0.52], [r * 0.5, w * 0.3]], 18)
	MeshKit.lathe(n, m_rim, [[r * 0.2, w * 0.2], [r * 0.18, w * 0.46], [0.0, w * 0.5]], 8)
	for k in 5:
		var a := TAU * float(k) / 5.0
		ProceduralBuilder.add_box(n, Vector3(r * 0.46, w * 0.14, r * 0.15), m_rim, Vector3(cos(a) * r * 0.36, w * 0.3, -sin(a) * r * 0.36), Vector3(0, rad_to_deg(a), 0))


## Kabin: kaca gelap miring, atap, dan tiang di keempat sudut + tengah.
static func _cabin(g: Node3D, m_body: Material, m_glass: Material, y0: float, y1: float, x0: float, x1: float, t0: float, t1: float, hw: float, tw: float) -> void:
	var c0 := (x0 + x1) * 0.5; var c1 := (t0 + t1) * 0.5
	MeshKit.hull(g, m_glass, [[y0, (x1 - x0) * 0.5, hw, 0.08, c0], [y1, (t1 - t0) * 0.5, tw, 0.1, c1]])
	MeshKit.hull(g, m_body, [[y1 - 0.12, (t1 - t0) * 0.5 + 0.12, tw + 0.12, 0.12, c1], [y1 + 0.34, (t1 - t0) * 0.5 - 0.1, tw - 0.1, 0.16, c1], [y1 + 0.62, (t1 - t0) * 0.5 - 1.1, tw - 0.9, 0.3, c1]])
	for s: float in [-1.0, 1.0]:
		for q in [[x0, t0], [x1, t1], [lerpf(x0, x1, 0.46), lerpf(t0, t1, 0.46)]]:
			MeshKit.tube(g, m_body, [Vector3(q[0], y0 - 0.1, s * (hw - 0.02)), Vector3(q[1], y1 + 0.1, s * (tw - 0.02))], 0.34, 4)


static func _vehicle_parts(g: Node3D, kind: String, tone: Color, l: float, w: float) -> void:
	var m_body := Pal.mat(tone, Color.BLACK, 0.0, 0.34, 0.45)
	var m_trim := Pal.mat(Pal.INK, Color.BLACK, 0.0, 0.8, 0.2)
	var m_dark := Pal.mat(Color("#0d0f12"), Color.BLACK, 0.0, 0.9, 0.1)
	var m_glass := Pal.mat(Color("#10161b"), Color.BLACK, 0.0, 0.08, 0.3)
	var m_tire := Pal.mat(Pal.RUBBER, Color.BLACK, 0.0, 0.92, 0.05)
	var m_rim := Pal.mat(Color("#8b9197"), Color.BLACK, 0.0, 0.32, 0.8)
	var m_head := Pal.mat(Color("#ffe2b0"), Color("#ffe2b0"), 2.2, 0.3, 0.0, false, 1.0, true)
	var m_drl := Pal.mat(Pal.AMBER, Pal.AMBER, 0.85, 0.3, 0.0, false, 1.0, true)
	var m_tail := Pal.mat(Pal.HAZARD, Pal.HAZARD, 1.5, 0.3, 0.0, false, 1.0, true)
	var h := l * 0.5
	var hw := w * 0.5
	var wx := l * 0.31
	var r := 3.0
	var belt := 7.4
	match kind:
		"suv":
			r = 3.3; belt = 8.6
			MeshKit.prism(g, m_body, _car_side(l, 3.9, wx, 2.5, [Vector2(h - 0.1, 6.6), Vector2(h - 0.9, 7.7), Vector2(h * 0.42, 8.6), Vector2(-h + 0.5, 8.7), Vector2(-h, 7.8)]), w, Vector3.ZERO, Vector3.ZERO, 0.7)
			_cabin(g, m_body, m_glass, belt - 0.1, 12.9, -h + 0.6, h * 0.46, -h + 1.7, h * 0.18, hw - 0.7, hw - 1.7)
			for s: float in [-1.0, 1.0]:
				MeshKit.tube(g, m_trim, [Vector3(-h + 2.6, 13.6, s * 4.6), Vector3(h * 0.1, 13.6, s * 4.6)], 0.18, 5)
			for x: float in [-9.0, -4.5, 0.0]:
				ProceduralBuilder.add_box(g, Vector3(0.5, 0.3, 9.6), m_trim, Vector3(x, 13.7, 0))
			var sp := Node3D.new(); sp.position = Vector3(-h - 0.7, 7.0, 0); sp.rotation_degrees = Vector3(0, 90, 0); g.add_child(sp)
			_wheel(sp, Vector3(0, 0, -0.01), 2.6, 1.5, m_tire, m_rim, m_dark)
		"pickup":
			r = 3.3; belt = 8.2
			MeshKit.prism(g, m_body, _car_side(l, 3.9, wx, 2.5, [Vector2(h - 0.1, 6.2), Vector2(h - 0.9, 7.3), Vector2(h * 0.58, 8.1), Vector2(-h + 0.2, 8.2), Vector2(-h, 7.2)]), w, Vector3.ZERO, Vector3.ZERO, 0.65)
			_cabin(g, m_body, m_glass, belt - 0.1, 12.2, -2.6, h * 0.6, -1.9, h * 0.34, hw - 0.7, hw - 1.6)
			ProceduralBuilder.add_box(g, Vector3(12.0, 0.4, w - 2.2), m_dark, Vector3(-h + 6.6, 8.35, 0))
			for s: float in [-1.0, 1.0]:
				MeshKit.hull(g, m_body, [[-h + 0.4, 0.75, 0.42], [-2.8, 0.75, 0.42]], Vector3(0, 8.9, s * (hw - 0.6)), Vector3.ZERO, "x")
				MeshKit.tube(g, m_trim, [Vector3(-3.4, 8.8, s * 5.2), Vector3(-3.7, 12.6, s * 4.8), Vector3(-3.7, 12.9, 0)], 0.26, 5)
			ProceduralBuilder.add_box(g, Vector3(0.8, 1.5, w - 1.0), m_body, Vector3(-h + 0.6, 8.9, 0))
			for k in 5:
				ProceduralBuilder.add_box(g, Vector3(11.4, 0.16, 0.5), m_trim, Vector3(-h + 6.6, 8.6, -4.4 + 2.2 * k))
		"grd":
			_grd_parts(g, m_trim, m_dark, m_glass, h, hw)
			r = 3.7; belt = 0.0
		_:
			MeshKit.prism(g, m_body, _car_side(l, 3.6, wx, 2.0, [Vector2(h - 0.1, 5.2), Vector2(h - 1.0, 6.3), Vector2(h * 0.4, 7.3), Vector2(-h * 0.66, 7.5), Vector2(-h + 0.7, 7.0), Vector2(-h - 0.05, 5.8)]), w, Vector3.ZERO, Vector3.ZERO, 0.8)
			_cabin(g, m_body, m_glass, belt - 0.15, 11.2, -h * 0.74, h * 0.46, -h * 0.42, h * 0.14, hw - 0.75, hw - 1.8)
	# kolong gelap di balik lengkung roda
	ProceduralBuilder.add_box(g, Vector3(l * 0.9, 3.8, w * 0.7), m_dark, Vector3(0, 4.0, 0))
	for x: float in [-wx, wx]:
		for s: float in [-1.0, 1.0]:
			_wheel(g, Vector3(x, r, s * (hw - 1.0)), r, 2.3, m_tire, m_rim, m_dark)
	if kind == "grd":
		return
	var ly := belt - 2.4
	for s: float in [-1.0, 1.0]:
		var zs := s * hw
		ProceduralBuilder.add_box(g, Vector3(0.8, 0.95, 2.7), m_trim, Vector3(h - 0.25, ly, s * (hw - 2.2)))
		ProceduralBuilder.add_box(g, Vector3(0.5, 0.62, 1.2), m_head, Vector3(h - 0.02, ly, s * (hw - 1.7)))
		ProceduralBuilder.add_box(g, Vector3(0.45, 0.2, 1.1), m_drl, Vector3(h - 0.02, ly, s * (hw - 3.0)))
		ProceduralBuilder.add_box(g, Vector3(0.5, 0.7, 2.6), m_tail, Vector3(-h + 0.02, ly + 0.5, s * (hw - 2.0)))
		# garis pintu, gagang, spion, lis bawah
		for x: float in [-l * 0.16, l * 0.03, l * 0.2]:
			ProceduralBuilder.add_box(g, Vector3(0.14, belt - 3.6, 0.1), m_dark, Vector3(x, (belt + 3.0) * 0.5, zs))
		ProceduralBuilder.add_box(g, Vector3(l * 0.38, 0.12, 0.1), m_dark, Vector3(l * 0.02, belt - 1.3, zs))
		for x: float in [-l * 0.12, l * 0.07]:
			ProceduralBuilder.add_box(g, Vector3(1.3, 0.3, 0.3), m_trim, Vector3(x, belt - 1.0, zs + s * 0.08))
		MeshKit.hull(g, m_body, [[-0.4, 0.42, 0.55], [0.4, 0.34, 0.45]], Vector3(h * 0.4, belt + 0.9, s * (hw + 0.35)), Vector3.ZERO, "x")
		ProceduralBuilder.add_box(g, Vector3(l * 0.36, 0.7, 0.35), m_trim, Vector3(0, 2.75, zs))
	ProceduralBuilder.add_box(g, Vector3(0.7, 1.3, w * 0.42), m_dark, Vector3(h - 0.1, ly - 0.1, 0))
	for k in 3:
		ProceduralBuilder.add_box(g, Vector3(0.75, 0.14, w * 0.42), m_rim, Vector3(h - 0.05, ly - 0.5 + 0.42 * k, 0))
	for e: float in [-1.0, 1.0]:
		MeshKit.hull(g, m_trim, [[-hw + 0.3, 0.55, 0.5], [hw - 0.3, 0.55, 0.5]], Vector3(e * h, 3.2, 0), Vector3.ZERO, "z")
		ProceduralBuilder.add_box(g, Vector3(0.2, 0.8, 2.7), Pal.mat(Pal.WHITE, Color.BLACK, 0.0, 0.6), Vector3(e * (h + 0.55), 3.6, 0))


## GRD LTV-45: pelat baja bersudut, bull bar, bar lampu, cincin palka penembak di atas.
static func _grd_parts(g: Node3D, m_trim: Material, m_dark: Material, m_glass: Material, h: float, hw: float) -> void:
	var m_arm := Pal.mat(Color("#5a5444"), Color.BLACK, 0.0, 0.55, 0.4)
	var m_arm2 := Pal.mat(Color("#474234"), Color.BLACK, 0.0, 0.6, 0.4)
	var m_steel := Pal.mat(Pal.STEEL, Color.BLACK, 0.0, 0.45, 0.6)
	var m_head := Pal.mat(Color("#ffe2b0"), Color("#ffe2b0"), 2.4, 0.3, 0.0, false, 1.0, true)
	var m_tail := Pal.mat(Pal.HAZARD, Pal.HAZARD, 1.5, 0.3, 0.0, false, 1.0, true)
	MeshKit.prism(g, m_arm, _car_side(h * 2.0, 4.4, h * 0.62, 3.0, [Vector2(h - 0.2, 6.2), Vector2(h - 2.2, 8.2), Vector2(h * 0.5, 9.0), Vector2(-h + 1.6, 9.0), Vector2(-h, 7.4)]), hw * 2.0 - 1.4, Vector3.ZERO, Vector3.ZERO, 0.9)
	# kabin lapis baja: dinding miring, kaca sempit
	MeshKit.hull(g, m_arm, [[8.8, 7.6, hw - 0.9, 0.12, 2.6], [10.2, 7.0, hw - 1.1, 0.14, 2.3], [12.9, 4.9, hw - 2.4, 0.2, 1.4], [13.3, 4.3, hw - 2.9, 0.25, 1.3]])
	ProceduralBuilder.add_box(g, Vector3(0.5, 2.3, hw * 1.25), m_glass, Vector3(8.35, 11.4, 0), Vector3(0, 0, 38))
	ProceduralBuilder.add_box(g, Vector3(0.6, 2.5, 0.5), m_arm2, Vector3(8.4, 11.4, 0), Vector3(0, 0, 38))
	for s: float in [-1.0, 1.0]:
		ProceduralBuilder.add_box(g, Vector3(3.0, 1.7, 0.4), m_glass, Vector3(4.2, 11.4, s * (hw - 1.62)), Vector3(s * -24.0, 0, 0))
		ProceduralBuilder.add_box(g, Vector3(2.6, 1.7, 0.4), m_glass, Vector3(0.2, 11.4, s * (hw - 1.62)), Vector3(s * -24.0, 0, 0))
		# spatbor menonjol, tangga, jeriken, kotak perkakas
		for x: float in [-h * 0.62, h * 0.62]:
			MeshKit.prism(g, m_arm2, [Vector2(-5.2, 6.4), Vector2(-3.6, 8.2), Vector2(3.6, 8.2), Vector2(5.2, 6.4), Vector2(4.6, 6.2), Vector2(3.2, 7.4), Vector2(-3.2, 7.4), Vector2(-4.6, 6.2)], 1.9, Vector3(x, 0, s * (hw - 0.6)), Vector3.ZERO, 0.2)
		ProceduralBuilder.add_box(g, Vector3(7.0, 0.5, 1.6), m_trim, Vector3(0, 3.0, s * (hw - 0.3)))
		MeshKit.prism(g, m_arm2, [Vector2(-3.2, 4.0), Vector2(3.2, 4.0), Vector2(3.2, 8.2), Vector2(-3.2, 8.2)], 0.5, Vector3(1.2, 0, s * (hw - 0.62)), Vector3.ZERO, 0.16)
		ProceduralBuilder.add_box(g, Vector3(1.4, 0.35, 0.35), m_dark, Vector3(2.8, 7.2, s * (hw - 0.3)))
		for k in 2:
			MeshKit.hull(g, m_arm2, [[0.0, 0.55, 0.9], [0.3, 0.7, 1.05], [2.6, 0.7, 1.05], [2.9, 0.5, 0.8]], Vector3(-h + 2.2 + 1.7 * k, 9.0, s * (hw - 2.2)))
		ProceduralBuilder.add_box(g, Vector3(0.6, 1.0, 1.7), m_head, Vector3(h - 0.35, 6.9, s * (hw - 2.4)))
		ProceduralBuilder.add_box(g, Vector3(0.5, 1.0, 1.5), m_tail, Vector3(-h + 0.05, 6.6, s * (hw - 2.2)))
		MeshKit.tube(g, m_steel, [Vector3(h - 0.4, 3.4, s * 3.0), Vector3(h + 1.3, 4.0, s * 3.0), Vector3(h + 1.3, 7.4, s * 2.6), Vector3(h - 0.8, 8.0, s * 2.4)], 0.32, 6)
	for y: float in [4.3, 5.9, 7.3]:
		MeshKit.tube(g, m_steel, [Vector3(h + 1.3, y, -3.0), Vector3(h + 1.3, y, 3.0)], 0.28, 6)
	ProceduralBuilder.add_box(g, Vector3(0.5, 0.7, 5.6), Pal.mat(Pal.HAZARD, Color.BLACK, 0.0, 0.6), Vector3(h + 0.9, 3.4, 0))
	for k in 5:
		ProceduralBuilder.add_box(g, Vector3(0.5, 1.9, 0.5), m_dark, Vector3(h - 0.15, 6.4, -2.0 + 1.0 * k))
	# bar lampu atap
	MeshKit.tube(g, m_trim, [Vector3(4.6, 14.0, -4.0), Vector3(4.6, 14.0, 4.0)], 0.34, 6)
	for k in 4:
		ProceduralBuilder.add_box(g, Vector3(0.4, 0.8, 1.3), m_head, Vector3(5.05, 14.0, -2.7 + 1.8 * k))
	# palka penembak
	MeshKit.lathe(g, m_trim, [[2.4, 9.4], [3.5, 9.4], [3.5, 10.7], [3.1, 11.1], [2.6, 11.1], [2.4, 10.4]], 14, Vector3(-h * 0.44, 0, 0))
	MeshKit.lathe(g, m_dark, [[2.5, 9.7], [0.0, 9.7]], 14, Vector3(-h * 0.44, 0, 0))
	ProceduralBuilder.add_box(g, Vector3(h * 0.8, 0.5, hw * 1.5), m_arm2, Vector3(-h * 0.5, 9.2, 0))
	MeshKit.tube(g, m_dark, [Vector3(-h + 1.4, 9.0, -hw + 1.6), Vector3(-h + 0.8, 19.0, -hw + 1.2)], 0.12, 5)


static func build_stand_marker(color: Color, size_x: float = 12.0, size_z: float = 12.0) -> MeshInstance3D:
	var mat := Pal.unique_mat(color, color, 0.8, 0.4, 0.0, true, 0.55, true)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hx := size_x * 0.5
	var hz := size_z * 0.5
	var ring := minf(1.8, minf(hx, hz) * 0.25)
	var outer := [Vector3(-hx, 0, -hz), Vector3(hx, 0, -hz), Vector3(hx, 0, hz), Vector3(-hx, 0, hz)]
	var inner := [Vector3(-hx + ring, 0, -hz + ring), Vector3(hx - ring, 0, -hz + ring), Vector3(hx - ring, 0, hz - ring), Vector3(-hx + ring, 0, hz - ring)]
	for i in 4:
		var ni := (i + 1) % 4
		st.set_normal(Vector3.UP)
		st.add_vertex(outer[i]); st.add_vertex(outer[ni]); st.add_vertex(inner[ni])
		st.add_vertex(outer[i]); st.add_vertex(inner[ni]); st.add_vertex(inner[i])
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = mat
	mi.position.y = 0.25
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


static func build_split_door(width: float, height: float, thick: float, dir_axis: String, locked: bool = false, broken: bool = false) -> Dictionary:
	var root := Node3D.new()
	root.name = "SplitDoor"
	var m_frame := Pal.mat(Pal.INK, Color.BLACK, 0.0, 0.78, 0.35)
	var lamp_col := Pal.HAZARD if (locked or broken) else Pal.EXIT_GREEN
	var m_lamp := Pal.unique_mat(lamp_col, lamp_col, 0.85, 0.3, 0.0, false, 1.0, true)

	var leaf_a := _door_leaf(width * 0.5, height, thick, 1.0)
	var leaf_b := _door_leaf(width * 0.5, height, thick, -1.0)
	root.add_child(leaf_a); root.add_child(leaf_b)
	var ns := dir_axis == "ns"
	if not ns:
		leaf_a.rotation.y = -PI * 0.5
		leaf_b.rotation.y = -PI * 0.5
	leaf_a.position = Vector3(-width * 0.25, height * 0.5, 0) if ns else Vector3(0, height * 0.5, -width * 0.25)
	leaf_b.position = Vector3(width * 0.25, height * 0.5, 0) if ns else Vector3(0, height * 0.5, width * 0.25)
	var fr := Node3D.new(); fr.rotation.y = 0.0 if ns else -PI * 0.5; root.add_child(fr)
	for s: float in [-1.0, 1.0]:
		var px := s * (width * 0.5 + 0.8)
		MeshKit.hull(fr, m_frame, [[0.0, 1.3, thick * 0.5 + 1.4, 0.3], [2.0, 0.85, thick * 0.5 + 0.8, 0.3], [height - 1.0, 0.85, thick * 0.5 + 0.8, 0.3], [height + 0.4, 1.2, thick * 0.5 + 1.2, 0.3]], Vector3(px, 0, 0))
		ProceduralBuilder.add_box(fr, Vector3(1.0, 5.0, thick + 2.3), m_lamp, Vector3(px, height * 0.66, 0), Vector3.ZERO, false)

	return {
		"root": root, "leaf_a": leaf_a, "leaf_b": leaf_b,
		"lamp_mat": m_lamp, "width": width, "height": height, "thick": thick,
		"dir": dir_axis, "locked": locked, "broken": broken,
		"open": 0.0, "target": 0.0, "timer": 0.0,
	}


## Daun pintu: pelat berusuk, jendela sempit, garis hazard di bibir temu (inner = arah bibir +x/-x).
static func _door_leaf(w: float, h: float, t: float, inner: float) -> MeshInstance3D:
	var pack := MeshBaker.baked("door_%.1f_%.1f_%.1f_%.0f" % [w, h, t, inner], func(g: Node3D) -> void:
		var m_leaf := Pal.mat(Color("#6b7276"), Color.BLACK, 0.0, 0.42, 0.55)
		var m_rib := Pal.mat(Color("#474c50"), Color.BLACK, 0.0, 0.5, 0.5)
		var m_dark := Pal.mat(Color("#15171a"), Color.BLACK, 0.0, 0.3, 0.3)
		ProceduralBuilder.add_box(g, Vector3(w, h, t * 0.7), m_leaf, Vector3.ZERO)
		for y: float in [-0.44, -0.12, 0.2, 0.46]:
			ProceduralBuilder.add_box(g, Vector3(w * 0.98, h * 0.07, t), m_rib, Vector3(0, h * y, 0))
		ProceduralBuilder.add_box(g, Vector3(minf(1.4, w * 0.12), h, t), m_rib, Vector3(inner * (w * 0.5 - minf(1.4, w * 0.12) * 0.5), 0, 0))
		ProceduralBuilder.add_box(g, Vector3(w * 0.5, h * 0.12, t * 0.8), m_dark, Vector3(-inner * w * 0.06, h * 0.32, 0))
		for k in 4:
			ProceduralBuilder.add_box(g, Vector3(minf(1.5, w * 0.13), h * 0.045, t * 1.04), Pal.mat(Pal.AMBER, Color.BLACK, 0.0, 0.55), Vector3(inner * (w * 0.5 - minf(1.4, w * 0.12) * 0.5), h * (-0.36 + 0.09 * k), 0), Vector3(0, 0, 24.0 * inner))
		for s: float in [-1.0, 1.0]:
			ProceduralBuilder.add_box(g, Vector3(0.5, h * 0.18, 0.5), m_dark, Vector3(inner * w * 0.28, 0.02 * h, s * t * 0.44))
	)
	var mi := MeshInstance3D.new()
	mi.mesh = pack["solid"]
	mi.material_override = Pal.baked_mat(0)
	return mi


static func set_door_locked(d: Dictionary, locked: bool) -> void:
	if d.is_empty():
		return
	d["locked"] = locked
	var m: StandardMaterial3D = d["lamp_mat"]
	var col := Pal.HAZARD if (locked or bool(d["broken"])) else Pal.EXIT_GREEN
	m.albedo_color = col
	m.emission = col


static func build_generator() -> Node3D:
	var root := Node3D.new()
	root.name = "Generator"
	MeshBaker.attach(root, "generator", func(g: Node3D) -> void:
		var body := Pal.mat(Color("#6a5a2e"), Color.BLACK, 0.0, 0.5, 0.35)
		var dark := Pal.mat(Color("#1c1e21"), Color.BLACK, 0.0, 0.68, 0.3)
		var steel := Pal.mat(Pal.STEEL, Color.BLACK, 0.0, 0.38, 0.65)
		var amb := Pal.mat(Pal.AMBER, Pal.AMBER, 1.5, 0.3, 0.0, false, 1.0, true)
		ProceduralBuilder.add_box(g, Vector3(23, 1.6, 12.6), dark, Vector3(0, 0.8, 0))
		MeshKit.hull(g, body, [[-9.8, 3.8, 4.6, 0.2, 6.0], [-9.0, 4.4, 5.2, 0.2, 6.2], [2.2, 4.4, 5.2, 0.2, 6.2], [3.0, 3.8, 4.6, 0.2, 6.0]], Vector3.ZERO, Vector3.ZERO, "x")
		for k in 5:
			ProceduralBuilder.add_box(g, Vector3(0.7, 8.4, 11.2), dark, Vector3(-8.6 + 2.5 * k, 6.2, 0))
		for k in 4:
			MeshKit.lathe(g, steel, [[0.0, 10.4], [0.9, 10.4], [0.9, 11.6], [0.5, 12.2], [0.0, 12.2]], 8, Vector3(-7.4 + 2.5 * k, 0, 2.2))
		MeshKit.tube(g, steel, [Vector3(-7.4, 11.8, 2.2), Vector3(-7.4, 13.0, -1.0), Vector3(0.2, 13.0, -1.0), Vector3(0.2, 11.8, 2.2)], 0.36, 6)
		MeshKit.lathe(g, steel, [[3.8, 3.0], [4.4, 3.4], [4.4, 6.6], [3.4, 7.2], [1.0, 7.4], [0.0, 7.4]], 14, Vector3(0, 6.2, 0), Vector3(0, 0, -90))
		for k in 10:
			ProceduralBuilder.add_box(g, Vector3(2.4, 0.4, 0.7), dark, Vector3(5.0, 6.2 + cos(TAU * k / 10.0) * 4.4, sin(TAU * k / 10.0) * 4.4), Vector3(rad_to_deg(TAU * k / 10.0), 0, 0))
		MeshKit.prism(g, dark, [Vector2(7.8, 1.4), Vector2(11.4, 1.4), Vector2(11.4, 13.4), Vector2(9.0, 13.8), Vector2(7.8, 12.0)], 9.6, Vector3.ZERO, Vector3.ZERO, 0.3)
		for s: float in [-1.0, 1.0]:
			for k in 3:
				MeshKit.lathe(g, amb if k == 0 else steel, [[0.0, 0.0], [0.9, 0.0], [0.8, 0.25], [0.0, 0.3]], 10, Vector3(9.6, 11.0 - 2.6 * k, s * 4.9), Vector3(90.0 * s, 0, 0))
			ProceduralBuilder.add_box(g, Vector3(2.6, 0.5, 0.3), amb, Vector3(9.6, 3.6, s * 4.9))
		for k in 3:
			ProceduralBuilder.add_box(g, Vector3(0.3, 1.0, 2.0), amb, Vector3(11.5, 10.6 - 2.2 * k, -2.0))
		MeshKit.lathe(g, dark, [[0.0, 10.0], [1.1, 10.0], [1.1, 16.0], [1.5, 16.2], [1.5, 17.4], [1.0, 17.4], [1.0, 16.0]], 10, Vector3(-8.2, 0, -3.0))
		MeshKit.tube(g, dark, [Vector3(11.0, 2.4, 3.0), Vector3(13.6, 0.7, 3.6), Vector3(17.0, 0.4, 5.6)], 0.5, 6)
	)
	ProceduralBuilder.add_contact(root, 28, 18, 0.7, 0.45)
	return root


static func build_terminal(accent: Color = Pal.TECH) -> Dictionary:
	var root := Node3D.new()
	root.name = "Terminal"
	var m_scr := Pal.unique_mat(accent, accent, 0.85, 0.3, 0.1, false, 1.0, true)
	m_scr.albedo_texture = Pal.screen_tex(0)
	MeshBaker.attach(root, "terminal_%s" % accent.to_html(), func(g: Node3D) -> void:
		var body := Pal.mat(Color("#4c5154"), Color.BLACK, 0.0, 0.48, 0.45)
		var dark := Pal.mat(Color("#1a1c1f"), Color.BLACK, 0.0, 0.6, 0.25)
		var steel := Pal.mat(Pal.STEEL, Color.BLACK, 0.0, 0.4, 0.6)
		var glow := Pal.mat(accent, accent, 1.4, 0.3, 0.0, false, 1.0, true)
		MeshKit.prism(g, body, [Vector2(-3.2, 0.0), Vector2(2.2, 0.0), Vector2(2.6, 6.0), Vector2(4.0, 8.4), Vector2(3.8, 9.4), Vector2(-0.6, 10.6), Vector2(-3.2, 10.6)], 10.6, Vector3.ZERO, Vector3.ZERO, 0.35, "x")
		for s: float in [-1.0, 1.0]:
			MeshKit.prism(g, dark, [Vector2(-3.4, 0.0), Vector2(1.4, 0.0), Vector2(1.8, 9.0), Vector2(-0.8, 11.0), Vector2(-1.6, 16.0), Vector2(-3.4, 16.0)], 0.9, Vector3(s * 5.6, 0, 0), Vector3.ZERO, 0.25, "x")
			ProceduralBuilder.add_box(g, Vector3(0.3, 7.0, 0.5), glow, Vector3(s * 6.1, 5.0, 0.6))
		MeshKit.prism(g, dark, [Vector2(-5.2, 9.4), Vector2(5.2, 9.4), Vector2(5.2, 15.2), Vector2(4.4, 16.0), Vector2(-4.4, 16.0), Vector2(-5.2, 15.2)], 1.2, Vector3(0, 0.6, 2.4), Vector3(-20, 0, 0), 0.25)
		ProceduralBuilder.add_box(g, Vector3(8.6, 0.3, 2.4), dark, Vector3(0, 10.1, 1.9), Vector3(15, 0, 0))
		for r in 3:
			for k in 9:
				ProceduralBuilder.add_box(g, Vector3(0.7, 0.24, 0.5), glow if (r + k) % 11 == 3 else steel, Vector3(-3.6 + 0.9 * k, 10.44 - 0.19 * r, 1.2 + 0.7 * r), Vector3(15, 0, 0))
		for k in 4:
			ProceduralBuilder.add_box(g, Vector3(6.4, 0.4, 0.3), dark, Vector3(0, 2.0 + 1.1 * k, 2.5), Vector3(-4, 0, 0))
		MeshKit.tube(g, dark, [Vector3(-3.0, 1.0, -3.0), Vector3(-3.4, 0.5, -5.4), Vector3(-6.0, 0.3, -7.6)], 0.4, 5)
	)
	var q := QuadMesh.new(); q.size = Vector2(9.2, 5.4)
	var scr := MeshInstance3D.new(); scr.mesh = q; scr.material_override = m_scr
	scr.position = Vector3(0, 12.8, -1.05); scr.rotation_degrees = Vector3(-20, 0, 0)
	scr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(scr)
	ProceduralBuilder.add_contact(root, 16, 12, 0.62, 0.5)
	return {"root": root, "screen_mat": m_scr}


static func build_lift_bank() -> Node3D:
	var root := Node3D.new()
	root.name = "LiftBank"
	MeshBaker.attach(root, "lift_bank", func(g: Node3D) -> void:
		var frame := Pal.mat(Color("#3b3f43"), Color.BLACK, 0.0, 0.5, 0.45)
		var steel := Pal.mat(Color("#8a9094"), Color.BLACK, 0.0, 0.26, 0.8)
		var dark := Pal.mat(Color("#15171a"), Color.BLACK, 0.0, 0.5, 0.3)
		var amb := Pal.mat(Pal.AMBER, Pal.AMBER, 1.8, 0.3, 0.0, false, 1.0, true)
		ProceduralBuilder.add_box(g, Vector3(22, 22, 11), frame, Vector3(0, 11, -0.5))
		for s: float in [-1.0, 1.0]:
			ProceduralBuilder.add_box(g, Vector3(6.7, 17.4, 0.9), steel, Vector3(s * 3.45, 8.8, 5.4))
			for k in 3:
				ProceduralBuilder.add_box(g, Vector3(5.6, 0.2, 0.2), dark, Vector3(s * 3.45, 4.4 + 4.4 * k, 5.9))
			MeshKit.hull(g, dark, [[0.0, 1.2, 1.2, 0.3], [18.4, 1.0, 1.0, 0.3], [19.0, 1.3, 1.3, 0.3]], Vector3(s * 8.4, 0, 5.8))
			ProceduralBuilder.add_box(g, Vector3(0.3, 14.0, 0.3), amb, Vector3(s * 9.7, 9.0, 5.2))
		ProceduralBuilder.add_box(g, Vector3(19.0, 1.4, 1.8), dark, Vector3(0, 18.4, 5.8))
		ProceduralBuilder.add_box(g, Vector3(4.4, 1.4, 0.4), amb, Vector3(0, 20.2, 5.2))
		ProceduralBuilder.add_box(g, Vector3(1.6, 3.0, 0.4), steel, Vector3(10.2, 9.0, 5.3))
		ProceduralBuilder.add_box(g, Vector3(0.7, 0.7, 0.3), amb, Vector3(10.2, 9.6, 5.6))
	)
	return root


## Pohon peneduh rendah poli: batang + gumpal tajuk bernada beda.
static func tree_pack(variant: int) -> Dictionary:
	var v := posmod(variant, 3)
	return MeshBaker.baked("tree_%d" % v, _tree_parts.bind(v))


const LEAF_TONES := [Color("#4c6a35"), Color("#5f7a3c"), Color("#718a45"), Color("#3f5c33")]


static func _trunk(g: Node3D, rng: RandomNumberGenerator, blobs: Array, seg: int) -> void:
	var bark := Pal.mat(Color("#4d3d2d"), Color.BLACK, 0.0, 0.95)
	var lean := Vector3(rng.randf_range(-0.8, 0.8), 0, rng.randf_range(-0.8, 0.8))
	var fork := Vector3(0, 9.5, 0) + lean
	MeshKit.limb(g, bark, Vector3(0, -0.4, 0), Vector3(0, 2.2, 0), 2.3, 1.5, seg)
	MeshKit.limb(g, bark, Vector3(0, 2.0, 0), fork, 1.5, 1.05, seg)
	for b in blobs:
		MeshKit.limb(g, bark, fork - Vector3(0, 0.8, 0), (b[0] as Vector3) + Vector3(0, 0.5, 0), 0.85, 0.3, maxi(4, seg - 2))


static func _tree_blobs(rng: RandomNumberGenerator, n: int) -> Array:
	var out: Array = []
	for k in n:
		var a := TAU * float(k) / float(n) + rng.randf_range(-0.35, 0.35)
		out.append([Vector3(cos(a) * rng.randf_range(4.2, 6.2), rng.randf_range(14.5, 18.4), sin(a) * rng.randf_range(4.2, 6.2)), rng.randf_range(4.8, 6.4)])
	out.append([Vector3(rng.randf_range(-1, 1), 21.2, rng.randf_range(-1, 1)), rng.randf_range(5.0, 6.2)])
	return out


static func _tree_parts(g: Node3D, v: int) -> void:
	var rng := RandomNumberGenerator.new(); rng.seed = 700 + v
	var blobs := _tree_blobs(rng, 4)
	_trunk(g, rng, blobs, 8)
	for b in blobs:
		ProceduralBuilder.add_sphere(g, float(b[1]) * 0.58, Pal.mat(Color("#263519"), Color.BLACK, 0.0, 1.0), b[0], Vector3(1, 0.8, 1), 7, 5)
	MeshKit.foliage(g, blobs, 120, 6.6, 910 + v, LEAF_TONES)


## Pohon latar di luar arena: kartu daun lebih besar dan lebih sedikit.
static func far_tree_pack(variant: int) -> Dictionary:
	var v := posmod(variant, 3)
	return MeshBaker.baked("fartree_%d" % v, func(g: Node3D) -> void:
		var rng := RandomNumberGenerator.new(); rng.seed = 740 + v
		var blobs := _tree_blobs(rng, 3)
		ProceduralBuilder.add_cyl(g, 1.0, 1.9, 14.0, Pal.mat(Color("#4a3a2a"), Color.BLACK, 0.0, 0.95), Vector3(0, 7, 0), Vector3.ZERO, 5, false)
		for b in blobs:
			ProceduralBuilder.add_sphere(g, float(b[1]) * 0.56, Pal.mat(Color("#2c3d20"), Color.BLACK, 0.0, 1.0), b[0], Vector3(1, 0.8, 1), 6, 4)
		MeshKit.foliage(g, blobs, 58, 9.6, 930 + v, LEAF_TONES)
	)


static func build_tree(sc: float = 1.0, variant: int = 0) -> Node3D:
	var root := Node3D.new()
	root.name = "Tree"
	var v := posmod(variant, 3)
	MeshBaker.attach(root, "tree_%d" % v, _tree_parts.bind(v))
	ProceduralBuilder.add_contact(root, 24, 24, 0.5, 1.0)
	root.scale = Vector3.ONE * sc
	return root
