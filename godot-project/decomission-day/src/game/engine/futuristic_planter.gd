extends RefCounted

const Grp = preload("res://src/game/engine/grp.gd")
const Props = preload("res://src/game/engine/props.gd")


static func build_futuristic_planter_mesh(sx, sy, sz) -> Grp:
	return Props.furniture("planter", sx, sy, sz)
