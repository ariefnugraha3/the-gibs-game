extends RefCounted

const Grp = preload("res://src/game/engine/grp.gd")
const Props = preload("res://src/game/engine/props.gd")


static func build_futuristic_chair_mesh(scale_ = 4.5) -> Grp:
	var s: float = scale_ * 1.3
	return Props.furniture("chair", s, s * 1.15, s)
