extends RefCounted

const Grp = preload("res://src/game/engine/grp.gd")
const Props = preload("res://src/game/engine/props.gd")


static func build_futuristic_rubble_mesh(sx, sy, sz) -> Grp:
	return Props.furniture("rubble", sx, sy, sz)
