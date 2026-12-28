extends RefCounted

## Suasana visual per dunia: langit, kabut, cahaya, dan cuaca dari rig pencahayaan
## yang sudah ada. Modul aturan hanya memberi tahu dunia mana yang aktif.

const Rig = preload("res://src/game/engine/rig.gd")

const MOODS := {
	"campaign-1": ["indoor", ["motes"]], "campaign-2": ["indoor", ["motes"]], "campaign-3": ["indoor", ["motes"]],
	"campaign-4": ["night", ["embers", "ash"]], "campaign-5": ["night", ["motes"]],
	"campaign-6": ["night", ["motes"]], "campaign-6-hq": ["indoor", ["motes"]],
	"campaign-7": ["night", ["rain"]], "campaign-8": ["night", ["ash"]],
	"campaign-9": ["night", ["rain"]], "campaign-9-interior": ["indoor", ["motes"]], "campaign-9-runway": ["night", ["rain"]],
	"campaign-10-flight": ["flight", ["motes"]],
	"campaign-11-forest": ["night", ["motes"]], "campaign-11-surface": ["night", ["ash"]], "campaign-11-root": ["indoor", ["motes"]],
	"campaign-12": ["night", ["embers", "ash"]], "monas-park": ["night", ["embers", "ash"]],
	"intro": ["night", ["embers", "ash"]],
}

static var rig: Dictionary = {}
static var mood := ""
static var _dawn := 0.0


static func reset():
	rig = {}
	mood = ""
	_dawn = 0.0


static func set_mood(key: String):
	if key == mood or not MOODS.has(key) or Rig.scene == null:
		return
	mood = key
	_dawn = 0.0
	var m: Array = MOODS[key]
	rig = ProceduralBuilder.setup_lighting(Rig.scene.get_parent(), m[0], m[1])


static func on_world(keys: Array):
	for k in keys:
		if MOODS.has(k):
			set_mood(k)
			return


## Warna memudar saat pemain gugur.
static func death_grade(k: float):
	if rig.is_empty() or not is_instance_valid(rig.world_env):
		return
	var env: Environment = rig.env
	if not rig.has("grade"):
		rig["grade"] = [env.adjustment_enabled, env.adjustment_saturation, env.adjustment_brightness, env.adjustment_contrast]
	var g: Array = rig.grade
	env.adjustment_enabled = g[0] or k > 0.0
	env.adjustment_saturation = g[1] * (1.0 - 0.86 * k)
	env.adjustment_brightness = g[2] * (1.0 - 0.34 * k)
	env.adjustment_contrast = g[3] * (1.0 + 0.18 * k)


static func on_preset(_name: String):
	pass


static func on_lum():
	pass


## Fajar epilog: beralih dari malam ke matahari terbit.
static func sunrise(k: float):
	if rig.is_empty():
		return
	if k > 0.02 and _dawn <= 0.02:
		rig = ProceduralBuilder.setup_lighting(Rig.scene.get_parent(), "sunrise", ["motes"])
	_dawn = k
	var sun: DirectionalLight3D = rig.sun
	if k > 0.02 and is_instance_valid(sun):
		sun.light_energy = lerpf(0.5, 1.7, k)
		(rig.env as Environment).ambient_light_energy = lerpf(0.3, 0.7, k)
