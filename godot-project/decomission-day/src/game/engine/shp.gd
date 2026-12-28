class_name GameShp
extends RefCounted

## Siluet 2D untuk pelat datar dan ekstrusi.

var pts: Array = []
var holes: Array = []


func move_to(x, y) -> GameShp:
	pts = [Vector2(x, y)]
	return self


func line_to(x, y) -> GameShp:
	pts.append(Vector2(x, y))
	return self


func close_path() -> GameShp:
	return self


func absarc(x, y, r, a0, a1, cw = false) -> GameShp:
	var n := 16
	for i in n + 1:
		var a: float = lerpf(a0, a1, float(i) / n)
		pts.append(Vector2(x + cos(a) * r, y + sin(a) * r))
	return self
