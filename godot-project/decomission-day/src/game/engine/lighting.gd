extends RefCounted

## Lampu global dan lampu ruangan per stage.

const Kit = preload("res://src/game/engine/kit.gd")
const Look = preload("res://src/game/engine/look.gd")
const Rig = preload("res://src/game/engine/rig.gd")


class Lum:
	extends RefCounted
	var intensity := 1.0:
		set(v):
			intensity = v
			Look.on_lum()
	var color := Color.WHITE


const LIGHT_PRESETS := {
	outdoor = {fogNear = 220.0, fogFar = 1700.0, amb = 0.3, hemi = 0.4, dir = 0.7},
	flight = {fogNear = 220.0, fogFar = 1700.0, amb = 0.225, hemi = 0.3, dir = 0.525, rim = 0.165},
	indoor = {fogNear = 50.0, fogFar = 700.0, amb = 0.34, hemi = 0.42, dir = 0.5},
	night = {fogNear = 160.0, fogFar = 1150.0, amb = 0.15, hemi = 0.2, dir = 0.32},
	midnight = {fogNear = 190.0, fogFar = 1050.0, amb = 0.04, hemi = 0.045, dir = 0.06},
}

static var amb_light: Lum = Lum.new()
static var hemi_light: Lum = Lum.new()
static var dir_light: Lum = Lum.new()
static var preset := "outdoor"
static var _lights: Array = []
static var _active = null


static func reset():
	_lights = []
	_active = null


static func drop(key: String):
	_lights = _lights.filter(func(e): return not Kit.of_stage(e.key, key) and is_instance_valid(e.light))


static func apply_light_preset(sc, name_):
	preset = str(name_)
	var p: Dictionary = LIGHT_PRESETS[preset]
	sc.fog.near = p.fogNear
	sc.fog.far = p.fogFar
	amb_light.intensity = p.amb
	hemi_light.intensity = p.hemi
	dir_light.intensity = p.dir
	Look.on_preset(preset)


static func register_stage_light(key, light):
	_lights.append({key = key, light = light})
	if _active != null:
		light.visible = key == _active


static func set_active_stage_lights(key):
	if not key or key == _active:
		return
	if key in ["campaign-intro", "survival"]:
		Rig.scene.use_box("intro" if key == "campaign-intro" else "monas-park")
		Look.set_mood("intro")
	_active = key
	for e in _lights:
		if is_instance_valid(e.light):
			e.light.visible = e.key == key


static func precompile_stage_light_sets(_sc) -> float:
	return 0.0
