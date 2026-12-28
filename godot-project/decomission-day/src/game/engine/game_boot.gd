extends RefCounted

## Menyalakan ulang modul aturan inti; modul stage menyusul saat stage dimuat.

const Dom = preload("res://src/game/engine/dom.gd")
const Ground = preload("res://src/game/engine/ground.gd")
const Inp = preload("res://src/game/engine/inp.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Lighting = preload("res://src/game/engine/lighting.gd")
const Look = preload("res://src/game/engine/look.gd")
const N3 = preload("res://src/game/engine/n3.gd")
const PauseMenu = preload("res://src/game/engine/pause_menu.gd")
const Stages = preload("res://src/game/engine/stages.gd")
const WorldReg = preload("res://src/game/engine/world_reg.gd")


static func boot() -> void:
	for r in [Stages, WorldReg, Lighting, Look, Ground, Dom, Inp, PauseMenu]:
		r.reset()
	Stages.ensure("core")


static func shutdown() -> void:
	Kit.clear_timers()
	N3.sweep(true)
	Dom.reset()
