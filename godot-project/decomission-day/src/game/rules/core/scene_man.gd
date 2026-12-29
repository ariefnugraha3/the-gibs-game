extends RefCounted

# port dari src/core/sceneManager.js

const AsciiCine = preload("res://src/game/engine/ascii_cine.gd")
const Dom = preload("res://src/game/engine/dom.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Lighting = preload("res://src/game/engine/lighting.gd")
const St = preload("res://src/game/rules/core/st.gd")
const Stages = preload("res://src/game/engine/stages.gd")
const WorldReg = preload("res://src/game/engine/world_reg.gd")

static var active_scene = null


static func _boot():
	active_scene = null


static func stage_no_of(next_scene):
	var id = (next_scene.id() if next_scene else null)
	if not id or not id.begins_with("campaign-"):
		return 0.0
	var n = Kit.to_num(Kit.slice(id, 9.0))
	return n if Kit.is_integer(n) and n > 0.0 else 0.0


static func stage_scene_for(n):
	return Stages.scene(int(n))


static func world_key_for(id, n):
	if n == 10.0:
		return "campaign-10-flight"
	if n == 11.0:
		return "campaign-11-forest"
	return id if n > 0.0 and n <= 12.0 else null


static func set_scene(next_scene, opts = {}):
	SceneRouter.pause_governor(3.0)
	if active_scene and active_scene.has_hook("exit"):
		active_scene.exit()
	AsciiCine.drop()
	AudioManager.stop_ambient_loops()
	Dom.hide_boss_hud()
	var is_campaign_stage = stage_no_of(next_scene) > 0.0
	var world_key = world_key_for((next_scene.id() if next_scene else null), stage_no_of(next_scene))
	if world_key:
		WorldReg.set_active_campaign_world_roots(world_key)
	active_scene = next_scene
	if is_campaign_stage:
		St.begin_stage_stats(next_scene.id())
	if next_scene.lights_key():
		Lighting.set_active_stage_lights(next_scene.lights_key())
	if is_campaign_stage and St.player.get("maxHp", NAN) > 0.0:
		St.player.hp = St.player.get("maxHp")
	if is_campaign_stage:
		Stages.arrive(int(stage_no_of(next_scene)))
	next_scene.enter(opts)
	if is_campaign_stage and St.player.get("maxHp", NAN) > 0.0:
		St.player.hp = St.player.get("maxHp")
	if world_key and not WorldReg.active_campaign_world_roots().size():
		WorldReg.set_active_campaign_world_roots(world_key)


static func resume_scene(next_scene):
	if not next_scene:
		return
	SceneRouter.pause_governor(2.5)
	if active_scene and active_scene.has_hook("exit"):
		active_scene.exit()
	active_scene = next_scene
	if next_scene.lights_key():
		Lighting.set_active_stage_lights(next_scene.lights_key())
