extends SceneTree
## Mengukur sebaran tinta tiap huruf Courier Prime dalam petak 2x4 untuk ascii_view.gd.
## godot --path . -s tools/bake_ascii_shapes.gd   (butuh layar, tanpa --headless)

const CW := 24
const CH := 42


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	# dimuat belakangan: autoload Pal belum ada saat skrip utama dikompilasi
	var View: GDScript = load("res://src/scenes/cutscenes/ascii_view.gd")
	var n: int = View.GLYPHS.length()
	var vp := SubViewport.new()
	vp.size = Vector2i(CW * n, CH)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var pen: Control = View.make_pen(CW, CH)
	vp.add_child(pen)
	for i in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := vp.get_texture().get_image()
	var cov: Array[float] = []
	var top := 0.0
	for g in n:
		for r in 8:
			var x0 := g * CW + (r % 2) * CW / 2
			var y0 := int(floorf(r / 2 * CH / 4.0))
			var y1 := int(floorf((r / 2 + 1) * CH / 4.0))
			var s := 0.0
			for y in range(y0, y1):
				for x in CW / 2:
					s += img.get_pixel(x0 + x, y).a
			s /= (y1 - y0) * CW / 2.0
			cov.append(s)
			top = maxf(top, s)
	var bytes := PackedByteArray()
	for c in cov:
		bytes.append(roundi(c / top * 255.0))
	print("SHAPES := \"", Marshalls.raw_to_base64(bytes), "\"")
	quit()
