extends "res://src/game/engine/grp.gd"

## Akar dunia permainan. Tiap stage punya kotaknya sendiri: isi stage yang sedang
## tidak dimainkan ikut tersembunyi. Kabut dan latar versi web hanya data.

const Grp = preload("res://src/game/engine/grp.gd")


class Fog:
	extends RefCounted
	var near := 220.0
	var far := 1700.0
	var color := Color.BLACK


var fog := Fog.new()
var background = Color.BLACK
var _boxes := {}
var _box: Grp = null


func use_box(key) -> void:
	if key == null:
		_box = null
	elif not _boxes.has(key):
		var g := Grp.new()
		g.name = "Box-%s" % key
		add_child(g)
		_boxes[key] = g
	for k in _boxes:
		_boxes[k].visible = k == key
	if key != null:
		_box = _boxes[key]


func add(c):
	N3.adopt(_box if _box else self, c)
	return self


## Membuang seluruh isi kotak satu stage dari memori.
func drop_box(key) -> void:
	var g: Grp = _boxes.get(key)
	if g == null or g == _box:
		return
	_boxes.erase(key)
	remove_child(g)
	g.free()


func remove(c = null, c2 = null, c3 = null):
	for n in [c, c2, c3]:
		if n == null or not is_instance_valid(n):
			continue
		var p = n.get_parent()
		if p == self or _boxes.values().has(p):
			p.remove_child(n)
			N3.limbo(n)
	return self
