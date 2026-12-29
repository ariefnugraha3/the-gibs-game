class_name GameFlora
extends "res://src/game/engine/grp.gd"

## Tanaman jadi (kartu daun) untuk modul aturan: letak dari aturan game, bentuk dari
## pustaka prop. Tanaman satu induk dikumpulkan menjadi beberapa MultiMesh per petak.

const Plants = preload("res://src/game/engine/plants.gd")

const CELL := 480.0

static var _wait: Array = []

var plant := "tree"
var seed_ := 0
var solo := false
var _done := false


static func tree_model(kind_, seed_v = 0.0, solo_ = false) -> GameFlora:
	var f := GameFlora.new()
	f.plant = kind_
	f.seed_ = absi(int(seed_v))
	f.solo = solo_
	return f


func _enter_tree() -> void:
	if _done:
		return
	_done = true
	if solo:
		_dress()
		return
	if _wait.is_empty():
		_gather.call_deferred()
	_wait.append(self)


func _dress() -> void:
	var p := Plants.pack(plant, seed_)
	if p["solid"]:
		_part(p["solid"], Pal.baked_mat(0), true)
	for e in p["extra"]:
		_part(e["mesh"], e["mat"], true)


func _part(m: Mesh, mat: Material, cast: bool) -> void:
	var n := MeshInstance3D.new()
	n.mesh = m
	n.material_override = mat
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)


static func _gather() -> void:
	var beds := {}
	for f in _wait:
		if not is_instance_valid(f) or f.get_parent() == null:
			continue
		var host: Node3D = f.get_parent()
		if not beds.has(host):
			beds[host] = Bed.new(host)
		beds[host].put(f.plant, f.transform, f.seed_)
		f.queue_free()
	_wait = []
	for h in beds:
		beds[h].flush()


static func tree_field(host) -> Bed:
	return Bed.new(host)


class Bed:
	extends RefCounted
	var host: Node3D
	var piles := {}

	func _init(h) -> void:
		host = h

	func sow(kind_, x, y, z, sx, sy, sz, yaw = 0.0, seed_v = 0.0) -> void:
		put(kind_, Transform3D(Basis(Vector3.UP, yaw).scaled_local(Vector3(sx, sy, sz)), Vector3(x, y, z)), absi(int(seed_v)))

	func put(kind_: String, xf: Transform3D, s: int) -> void:
		var compat := RenderingServer.get_current_rendering_method() == "gl_compatibility"
		var cell_sz := CELL * 4.0 if compat else CELL
		var vars := (1 if kind_ == "far" else 2) if compat else (3 if kind_ in ["tree", "far"] else 2)
		var k := [kind_, s % vars, floori(xf.origin.x / cell_sz), floori(xf.origin.z / cell_sz)]
		if not piles.has(k):
			piles[k] = []
		piles[k].append(xf)

	func flush() -> void:
		for k in piles:
			var p := Plants.pack(k[0], k[1])
			var parts: Array = []
			if p["solid"]:
				parts.append([p["solid"], Pal.baked_mat(0)])
			for e in p["extra"]:
				parts.append([e["mesh"], e["mat"]])
			var list: Array = piles[k]
			for q in parts:
				var mm := MultiMesh.new()
				mm.transform_format = MultiMesh.TRANSFORM_3D
				mm.mesh = q[0]
				mm.instance_count = list.size()
				for i in list.size():
					mm.set_instance_transform(i, list[i])
				var n := MultiMeshInstance3D.new()
				n.multimesh = mm
				n.material_override = q[1]
				n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if k[0] == "tree" else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				host.add_child(n)
		piles = {}
