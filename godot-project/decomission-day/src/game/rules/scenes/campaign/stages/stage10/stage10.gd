extends RefCounted

# port dari src/scenes/campaign/stages/stage10/index.js

const Rig = preload("res://src/game/engine/rig.gd")
const Stage10FlightWorld = preload("res://src/game/rules/scenes/campaign/stages/stage10/stage10_flight_world.gd")


static func ensure_stage10_world(parent = Rig.scene):
	return Stage10FlightWorld.ensure_stage10_flight_world(parent)
