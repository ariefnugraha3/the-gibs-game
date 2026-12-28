extends RefCounted

const Grp = preload("res://src/game/engine/grp.gd")
const Props = preload("res://src/game/engine/props.gd")


static func build_futuristic_console_mesh(sx, sy, sz) -> Grp:
	return Props.furniture("console", sx, sy, sz)
