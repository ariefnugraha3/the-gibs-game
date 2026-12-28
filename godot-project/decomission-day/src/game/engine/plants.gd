extends RefCounted

## Bentuk tanaman siap pakai untuk Flora.


static func pack(kind_: String, v: int) -> Dictionary:
	match kind_:
		"tree": return PropFactory.tree_pack(v)
		"far": return PropFactory.far_tree_pack(v)
		"bush": return MeshBaker.baked("bush_%d" % (v % 2), _bush.bind(v % 2))
		_: return MeshBaker.baked("palm_%d" % (v % 2), _palm.bind(v % 2))


## Semak seukuran bola satuan: skala memberi ukuran jadinya.
static func _bush(g: Node3D, v: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 60 + v
	var blobs := [[Vector3(0, 0.1, 0), 0.8], [Vector3(0.42, -0.1, 0.2), 0.55], [Vector3(-0.4, -0.12, -0.24), 0.55]]
	ProceduralBuilder.add_sphere(g, 0.72, Pal.mat(Color("#223018"), Color.BLACK, 0.0, 1.0), Vector3(0, -0.05, 0), Vector3(1, 0.8, 1), 7, 4)
	MeshKit.foliage(g, blobs, 34, 0.95, 950 + v, PropFactory.LEAF_TONES)


## Kelapa setinggi 26 satuan: batang melengkung dan pelepah menjuntai.
static func _palm(g: Node3D, v: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 80 + v
	var bark := Pal.mat(Color("#6a5640"), Color.BLACK, 0.0, 0.95)
	var top := Vector3(rng.randf_range(-1.6, 1.6), 22.0, rng.randf_range(-1.6, 1.6))
	MeshKit.tube(g, bark, [Vector3(0, -0.4, 0), Vector3(top.x * 0.25, 8, top.z * 0.25), Vector3(top.x * 0.65, 16, top.z * 0.65), top], 0.85, 7)
	MeshKit.lathe(g, bark, [[0.0, -0.4], [1.9, -0.4], [1.2, 1.6], [0.8, 3.0]], 7)
	for k in 11:
		var a := TAU * k / 11.0 + rng.randf_range(-0.16, 0.16)
		var out := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-out.z, 0, out.x)
		var rise := rng.randf_range(0.6, 2.6)
		var tone := Pal.mat([Color("#55703a"), Color("#66803f"), Color("#465f33")][k % 3], Color.BLACK, 0.0, 0.8)
		var len_ := rng.randf_range(8.2, 10.4)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var prev: Array = []
		for i in 6:
			var t := i / 5.0
			var c := top + out * len_ * t * (1.0 - 0.16 * t) + Vector3.UP * (rise * sin(t * PI * 0.6) * 1.3 - 6.2 * t * t)
			var w := 1.25 * sin(clampf(t * 0.86 + 0.14, 0.0, 1.0) * PI) + 0.06
			var row := [c - side * w - Vector3.UP * w * 0.45, c, c + side * w - Vector3.UP * w * 0.45]
			if i > 0:
				for q in 2:
					for tri in [[prev[q], row[q], row[q + 1]], [prev[q], row[q + 1], prev[q + 1]]]:
						var nn: Vector3 = (tri[1] - tri[0]).cross(tri[2] - tri[0]).normalized()
						if nn.y < 0.0:
							nn = -nn
							tri = [tri[0], tri[2], tri[1]]
						for e in [[tri, nn], [[tri[0], tri[2], tri[1]], -nn]]:
							for p in e[0]:
								st.set_normal(e[1])
								st.add_vertex(p)
			prev = row
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		mi.material_override = tone
		g.add_child(mi)
