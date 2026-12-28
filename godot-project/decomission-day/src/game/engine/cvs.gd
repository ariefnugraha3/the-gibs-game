class_name GameCvs
extends RefCounted

## Kanvas 2D: merekam perintah gambar lalu memindahkannya ke tekstur lewat SubViewport.

const Kit = preload("res://src/game/engine/kit.gd")
const Rig = preload("res://src/game/engine/rig.gd")


class Grad:
	extends RefCounted
	var a := Vector2.ZERO
	var b := Vector2.ZERO
	var r0 := 0.0
	var r1 := -1.0
	var stops: Array = []

	func addColorStop(k, c) -> void:
		stops.append([float(k), GameCvs.css(c)])

	func at(p: Vector2) -> Color:
		var k := 0.0
		if r1 >= 0.0:
			k = (p.distance_to(b) - r0) / maxf(0.001, r1 - r0)
		else:
			var d := b - a
			k = (p - a).dot(d) / maxf(0.001, d.length_squared())
		if stops.is_empty():
			return Color.TRANSPARENT
		if k <= stops[0][0]:
			return stops[0][1]
		for i in range(1, stops.size()):
			if k <= stops[i][0]:
				return (stops[i - 1][1] as Color).lerp(stops[i][1], (k - stops[i - 1][0]) / maxf(0.0001, stops[i][0] - stops[i - 1][0]))
		return stops[-1][1]


class Board:
	extends Control
	var ops: Array = []

	func _draw() -> void:
		for o in ops:
			match o[0]:
				"rect":
					draw_set_transform_matrix(o[1])
					draw_rect(o[2], o[3])
				"poly":
					draw_set_transform_matrix(o[1])
					if o[2].size() >= 3 and not Geometry2D.triangulate_polygon(o[2]).is_empty():
						draw_polygon(o[2], o[3])
				"line":
					draw_set_transform_matrix(o[1])
					if o[2].size() >= 2:
						draw_polyline(o[2], o[3], o[4], true)
				"fan":
					draw_set_transform_matrix(o[1])
					for q in o[2]:
						if not Geometry2D.triangulate_polygon(q[0]).is_empty():
							draw_polygon(q[0], q[1])
				"text":
					draw_set_transform_matrix(o[1])
					draw_string(o[2], o[3], o[4], HORIZONTAL_ALIGNMENT_LEFT, -1, o[5], o[6])


var width := 1.0
var height := 1.0
var ctx: GameCvs:
	get: return self
var fillStyle = "#000000"
var strokeStyle = "#000000"
var lineWidth := 1.0
var globalAlpha := 1.0
var font := "16px Gasalt"
var textAlign := "left"
var textBaseline := "alphabetic"
var lineCap := ""
var lineJoin := ""
var shadowColor := ""
var shadowBlur := 0.0
var letterSpacing := ""

var _ops: Array = []
var _x := Transform2D.IDENTITY
var _saved: Array = []
var _subs: Array = []
var _cur := PackedVector2Array()
var _vp: SubViewport
var _board: Board
var _img: ImageTexture


func _init(w := 1.0, h := 1.0) -> void:
	width = w
	height = h


static func css(c) -> Color:
	if c is Color:
		return c
	if c is float or c is int:
		return Color.hex((int(c) << 8) | 0xff)
	var t := str(c).strip_edges()
	if t.begins_with("rgb"):
		var l := t.substr(t.find("(") + 1).trim_suffix(")").split(",")
		return Color(float(l[0]) / 255.0, float(l[1]) / 255.0, float(l[2]) / 255.0, float(l[3]) if l.size() > 3 else 1.0)
	return Color.from_string(t, Color.WHITE)


func _paint_at(st, p: Vector2) -> Color:
	var c: Color = st.at(p) if st is Grad else css(st)
	c.a *= globalAlpha
	return c


func fillRect(x, y, w, h) -> void:
	if fillStyle is Grad:
		beginPath()
		rect(x, y, w, h)
		fill()
		return
	_ops.append(["rect", _x, Rect2(x, y, w, h), _paint_at(fillStyle, Vector2.ZERO)])


func clearRect(x, y, w, h) -> void:
	if x <= 0.0 and y <= 0.0 and w >= width and h >= height:
		_ops.clear()


func strokeRect(x, y, w, h) -> void:
	_ops.append(["line", _x, PackedVector2Array([Vector2(x, y), Vector2(x + w, y), Vector2(x + w, y + h), Vector2(x, y + h), Vector2(x, y)]), _paint_at(strokeStyle, Vector2.ZERO), lineWidth])


func beginPath() -> void:
	_subs = []
	_cur = PackedVector2Array()


func _cut() -> void:
	if _cur.size() > 1:
		_subs.append(_cur)
	_cur = PackedVector2Array()


func move_to(x, y) -> void:
	_cut()
	_cur.append(Vector2(x, y))


func line_to(x, y) -> void:
	_cur.append(Vector2(x, y))


func close_path() -> void:
	if _cur.size() > 1:
		_cur.append(_cur[0])
	_cut()


func rect(x, y, w, h) -> void:
	_cut()
	_subs.append(PackedVector2Array([Vector2(x, y), Vector2(x + w, y), Vector2(x + w, y + h), Vector2(x, y + h), Vector2(x, y)]))


func arc(x, y, r, a0, a1, _ccw = false) -> void:
	ellipse(x, y, r, r, 0.0, a0, a1)


func ellipse(x, y, rx, ry, rot, a0, a1) -> void:
	var n := maxi(8, int(ceil(absf(a1 - a0) / TAU * 40.0)))
	for i in n + 1:
		var a := lerpf(a0, a1, float(i) / n)
		_cur.append(Vector2(x, y) + Vector2(cos(a) * rx, sin(a) * ry).rotated(rot))


func bezierCurveTo(x1, y1, x2, y2, x, y) -> void:
	var p := _cur[-1] if _cur.size() else Vector2(x1, y1)
	for i in range(1, 15):
		_cur.append(p.bezier_interpolate(Vector2(x1, y1), Vector2(x2, y2), Vector2(x, y), i / 14.0))


func quadraticCurveTo(x1, y1, x, y) -> void:
	var p := _cur[-1] if _cur.size() else Vector2(x1, y1)
	for i in range(1, 13):
		var t := i / 12.0
		_cur.append(p.lerp(Vector2(x1, y1), t).lerp(Vector2(x1, y1).lerp(Vector2(x, y), t), t))


func fill() -> void:
	for s in _subs + ([_cur] if _cur.size() > 2 else []):
		var p := PackedVector2Array(s)
		if p.size() > 1 and p[0].is_equal_approx(p[-1]):
			p.remove_at(p.size() - 1)
		if p.size() < 3:
			continue
		if fillStyle is Grad and (fillStyle as Grad).r1 >= 0.0:
			_fan(p)
		else:
			var c := PackedColorArray()
			for q in p:
				c.append(_paint_at(fillStyle, q))
			_ops.append(["poly", _x, p, c])


# gradasi melingkar: cincin konsentris dari titik pusat gradasi ke tepi bentuk
func _fan(p: PackedVector2Array) -> void:
	var mid: Vector2 = (fillStyle as Grad).b
	var quads := []
	for i in p.size():
		var a := p[i]
		var b := p[(i + 1) % p.size()]
		for k in 10:
			var k0 := k / 10.0
			var k1 := (k + 1) / 10.0
			var v := PackedVector2Array([mid.lerp(a, k0), mid.lerp(a, k1), mid.lerp(b, k1), mid.lerp(b, k0)])
			if k == 0:
				v = PackedVector2Array([mid, v[1], v[2]])
			var c := PackedColorArray()
			for q in v:
				c.append(_paint_at(fillStyle, q))
			quads.append([v, c])
	_ops.append(["fan", _x, quads])


func stroke() -> void:
	for s in _subs + ([_cur] if _cur.size() > 1 else []):
		_ops.append(["line", _x, s, _paint_at(strokeStyle, Vector2.ZERO), lineWidth])


func _px() -> float:
	for t in font.split(" "):
		if t.ends_with("px"):
			return float(t.trim_suffix("px"))
	return 16.0


func _face() -> Font:
	return Pal.font_black() if font.contains("bold") or font.contains("700") or font.contains("900") else Pal.font_regular()


func measureText(t) -> Dictionary:
	return {width = _face().get_string_size(str(t), HORIZONTAL_ALIGNMENT_LEFT, -1, int(_px())).x}


func fillText(t, x, y, _max = null) -> void:
	var f := _face()
	var px := int(_px())
	var s := Kit.s(t)
	var p := Vector2(x, y)
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	if textAlign == "center":
		p.x -= w / 2.0
	elif textAlign == "right" or textAlign == "end":
		p.x -= w
	if textBaseline == "middle":
		p.y += (f.get_ascent(px) - f.get_descent(px)) / 2.0
	elif textBaseline == "top":
		p.y += f.get_ascent(px)
	_ops.append(["text", _x, f, p, s, px, _paint_at(fillStyle, p)])


func save() -> void:
	_saved.append([_x, fillStyle, strokeStyle, globalAlpha, lineWidth])


func restore() -> void:
	if _saved.size():
		var s = _saved.pop_back()
		_x = s[0]; fillStyle = s[1]; strokeStyle = s[2]; globalAlpha = s[3]; lineWidth = s[4]


func translate(x, y) -> void: _x = _x * Transform2D(0.0, Vector2(x, y))
func rotate(a) -> void: _x = _x * Transform2D(a, Vector2.ZERO)
func scale(x, y) -> void: _x = _x * Transform2D(Vector2(x, 0), Vector2(0, y), Vector2.ZERO)
func clip() -> void: pass
func setLineDash(_a) -> void: pass


func createRadialGradient(x0, y0, r0, x1, y1, r1) -> Grad:
	var g := Grad.new()
	g.a = Vector2(x0, y0); g.b = Vector2(x1, y1); g.r0 = r0; g.r1 = r1
	return g


func createLinearGradient(x0, y0, x1, y1) -> Grad:
	var g := Grad.new()
	g.a = Vector2(x0, y0); g.b = Vector2(x1, y1)
	return g


## Mengirim gambar terkini ke tekstur. Sekali pakai -> ImageTexture; live -> tekstur viewport.
func texture(live := false) -> Texture2D:
	if DisplayServer.get_name() == "headless" or Rig.scene == null:
		if _img == null:
			_img = ImageTexture.create_from_image(Image.create(4, 4, false, Image.FORMAT_RGBA8))
		return _img
	if _vp == null:
		_vp = SubViewport.new()
		_vp.size = Vector2i(int(width), int(height))
		_vp.transparent_bg = true
		_vp.disable_3d = true
		_board = Board.new()
		_vp.add_child(_board)
		Rig.scene.get_parent().add_child(_vp)
	_board.ops = _ops.duplicate()
	_board.queue_redraw()
	_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	if live:
		return _vp.get_texture()
	if _img == null:
		_img = ImageTexture.create_from_image(Image.create(int(width), int(height), true, Image.FORMAT_RGBA8))
		_bake()
	return _img


func repaint() -> void:
	texture(true)


func _bake() -> void:
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	if not is_instance_valid(_vp):
		return
	var im := _vp.get_texture().get_image()
	if im and not im.is_empty():
		im.convert(Image.FORMAT_RGBA8)
		im.fix_alpha_edges()
		im.generate_mipmaps()
		_img.set_image(im)
	_vp.queue_free()
	_vp = null
