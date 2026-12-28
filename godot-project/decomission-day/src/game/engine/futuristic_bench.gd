extends RefCounted

const Grp = preload("res://src/game/engine/grp.gd")
const Props = preload("res://src/game/engine/props.gd")


static func build_futuristic_bench_mesh(sx, sy, sz) -> Grp:
	return Props.furniture("bench", sx, sy, sz)
