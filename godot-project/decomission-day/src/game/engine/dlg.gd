extends RefCounted

## Pembaca naskah dialog dari config.

const Cfg = preload("res://src/game/engine/cfg.gd")


static func _read(path: String):
	var v = Cfg.data.get("dialogue")
	for k in path.split("."):
		if v is Dictionary:
			v = v.get(k)
		elif v is Array:
			v = v[int(k)]
		else:
			return null
	return v


static func dialogue_map(path: String) -> Dictionary:
	var v = _read(path)
	return v if v is Dictionary else {}


static func dialogue_list(path: String) -> Array:
	var v = _read(path)
	return v if v is Array else []


static func dialogue_text(path: String) -> String:
	var v = _read(path)
	return "" if v == null else str(v)
