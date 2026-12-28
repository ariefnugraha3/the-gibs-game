extends RefCounted

const Grp = preload("res://src/game/engine/grp.gd")
const Props = preload("res://src/game/engine/props.gd")


class futuristic_sedan:
	extends RefCounted
	var group: Grp

	func _init(o = null) -> void:
		group = Props.vehicle("sedan", o.get("bodyColor") if o is Dictionary else o)


static func build_futuristic_sedan_mesh(scale_ = 7.0, body_color = null) -> Grp:
	var g := Props.vehicle("sedan", body_color)
	g.scale = Vector3.ONE * (scale_ / 7.0)
	g.rotation.y = PI / 2.0
	return g
