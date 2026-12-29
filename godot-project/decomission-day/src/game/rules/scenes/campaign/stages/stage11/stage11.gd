class_name GameStage11
extends "res://src/game/engine/scene_hooks.gd"

# port dari src/scenes/campaign/stages/stage11/index.js

const Barrels = preload("res://src/game/rules/entities/barrels.gd")
const CampCommon = preload("res://src/game/rules/scenes/campaign/utility/camp_common.gd")
const Crates = preload("res://src/game/rules/entities/crates.gd")
const Dom = preload("res://src/game/engine/dom.gd")
const Hud = preload("res://src/game/engine/hud.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const NusantaraWarden = preload("res://src/game/rules/entities/nusantara_warden.gd")
const Rig = preload("res://src/game/engine/rig.gd")
const SaveGame = preload("res://src/game/engine/save_game.gd")
const SceneMan = preload("res://src/game/rules/core/scene_man.gd")
const Stage11Forest = preload("res://src/game/rules/scenes/campaign/stages/stage11/stage11_forest.gd")
const Stage11ForestWorld = preload("res://src/game/rules/scenes/campaign/stages/stage11/stage11_forest_world.gd")
const Stage11Root = preload("res://src/game/rules/scenes/campaign/stages/stage11/stage11_root.gd")
const Stage11RootWorld = preload("res://src/game/rules/scenes/campaign/stages/stage11/stage11_root_world.gd")
const Stage11Runtime = preload("res://src/game/rules/scenes/campaign/stages/stage11/stage11_runtime.gd")
const Stage11Surface = preload("res://src/game/rules/scenes/campaign/stages/stage11/stage11_surface.gd")
const Stage11SurfaceWorld = preload("res://src/game/rules/scenes/campaign/stages/stage11/stage11_surface_world.gd")
const Transition = preload("res://src/game/rules/scenes/campaign/utility/transition.gd")

static var worlds_ready = null
static var warden = null
static var stage11_scene = null


static func _boot():
	worlds_ready = false
	warden = null
	stage11_scene = GameStage11.new()


func _init():
	_hk = {id = true, lights_key = true, enter = true, exit = true, restart_scene = true, cheat_skip_to_stage = true, cheat_skip_to_chapter = true, award_kill = true, update_mode = true, player_collide = true, ground_height = true, cam_offset = true, cam_look_y = true, bullet_blocked = true, blast_blocked = true, grenade_collide = true, robot_ai = true, clamp_robot = true, clamp_drop_pos = true, hud_status = true, radar_landmarks = true}


static func ensure_stage11_world(parent = Rig.scene):
	if worlds_ready:
		return {
			forest = Stage11ForestWorld.ensure_stage11_forest_world(parent),
			surface = Stage11SurfaceWorld.ensure_stage11_surface_world(parent),
			root = Stage11RootWorld.ensure_stage11_root_world(parent), warden = warden,
		}
	worlds_ready = true
	var forest = Stage11ForestWorld.ensure_stage11_forest_world(parent)
	var surface = Stage11SurfaceWorld.ensure_stage11_surface_world(parent)
	var root = Stage11RootWorld.ensure_stage11_root_world(parent)
	warden = NusantaraWarden.create_nusantara_warden(root)
	return {forest = forest, surface = surface, root = root, warden = warden}


static func get_stage11_warden():
	return warden


static func active_sub():
	return Kit.or_(Stage11Runtime.sub, Stage11Forest.forest_scene)


static func reset_stage():
	Stage11Runtime.set_stage11_phase("opening")
	Stage11Runtime.set_stage11_complete(false)
	Stage11Forest.reset_forest()
	Stage11Surface.reset_surface()
	Stage11Root.reset_root()
	Stage11Runtime.reset_stage11_sub()
	Stage11Runtime.reset_stage11_dialogue()
	Dom.hide_download_bar()
	Dom.hide_boss_hud()


static func cheat_skip_to_chapter_(n = null):
	if not Kit.is_integer(n) or n < 1.0 or n > 3.0:
		return null
	var target = Kit.at([null, Stage11Forest.forest_scene, Stage11Surface.surface_scene, Stage11Root.root_scene], n)
	if not target:
		return null
	Kit.opt_call(Kit.g(Kit.or_(Stage11Runtime.sub, Stage11Forest.forest_scene), "exit"), [])
	NusantaraWarden.cleanup_nusantara_warden(warden, false)
	reset_stage()
	Stage11Runtime.clear_stage11_robots()
	Crates.reset_crates()
	Barrels.reset_barrels()
	Stage11Runtime.enter_stage11_sub(target, {fade = false})
	Hud.update_ui()
	return n


func id():
	return "campaign-11"


func lights_key():
	return Stage11ForestWorld.STAGE11_FOREST_LIGHTS_KEY


func enter(_a0 = null):
	SaveGame.save_campaign_stage(11.0)
	ensure_stage11_world(Rig.scene)
	Stage11Runtime.set_stage11_completion_hook(func(_a0 = null, _a1 = null, _a2 = null, _a3 = null, _a4 = null): return Transition.begin_stage_transition(SceneMan.stage_scene_for(12.0)))
	Stage11Runtime.clear_stage11_robots()
	Crates.reset_crates()
	Barrels.reset_barrels()
	reset_stage()
	Stage11Runtime.enter_stage11_sub(Stage11Forest.forest_scene, {fade = false})
	Hud.update_ui()


func exit():
	if active_sub():
		active_sub().exit()
	NusantaraWarden.cleanup_nusantara_warden(warden, false)
	Dom.hide_stage_radio_dialogue()
	Dom.hide_download_bar()
	Dom.hide_boss_hud()


func restart_scene():
	return SceneMan.stage_scene_for(1.0)


func cheat_skip_to_stage(n = null):
	return Transition.campaign_jump_to_stage(n)


func cheat_skip_to_chapter(_a0 = null):
	return cheat_skip_to_chapter_(_a0)


func award_kill(_a0 = null):
	return CampCommon.campaign_award_kill(_a0)


func update_mode(dt = null, _a1 = null):
	Stage11Runtime.update_stage11_dialogue(dt)
	active_sub().update_mode(dt)
	Hud.update_ui()


func player_collide(pos = null, old_x = null, old_z = null, feet_y = null):
	active_sub().player_collide(pos, old_x, old_z, feet_y)


func ground_height(x = null, z = null, feet_y = null):
	return active_sub().ground_height(x, z, feet_y)


func cam_offset():
	return Kit.or_(active_sub().cam_offset(), null)


func cam_look_y():
	var v = active_sub().cam_look_y()
	return null if v == null else v


func bullet_blocked(b = null):
	return active_sub().bullet_blocked(b)


func blast_blocked(x0 = null, z0 = null, x1 = null, z1 = null, y = 0.0):
	if y == null:
		y = 0.0
	return active_sub().blast_blocked(x0, z0, x1, z1, y)


func grenade_collide(g = null, old_x = null, old_z = null):
	active_sub().grenade_collide(g, old_x, old_z)


func robot_ai(bot = null, dt = null, step_ = null):
	return active_sub().robot_ai(bot, dt, step_)


func clamp_robot(bot = null, old_x = null, old_z = null):
	active_sub().clamp_robot(bot, old_x, old_z)


func clamp_drop_pos(x = null, z = null):
	return active_sub().clamp_drop_pos(x, z)


func hud_status():
	return active_sub().hud_status()


func radar_landmarks(plot = null):
	active_sub().radar_landmarks(plot)
