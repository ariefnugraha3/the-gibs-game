class_name GameIntroScene
extends "res://src/game/engine/scene_hooks.gd"

# alur dari src/scenes/campaign/cutscenes/intro.js; gambarnya adegan ASCII

const AsciiCine = preload("res://src/game/engine/ascii_cine.gd")
const Avatar = preload("res://src/game/rules/entities/avatar.gd")
const Cfg = preload("res://src/game/engine/cfg.gd")
const Dlg = preload("res://src/game/engine/dlg.gd")
const Dom = preload("res://src/game/engine/dom.gd")
const Inp = preload("res://src/game/engine/inp.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Lighting = preload("res://src/game/engine/lighting.gd")
const PauseMenu = preload("res://src/game/engine/pause_menu.gd")
const Rig = preload("res://src/game/engine/rig.gd")
const SceneMan = preload("res://src/game/rules/core/scene_man.gd")
const Sfx = preload("res://src/game/engine/sfx.gd")
const St = preload("res://src/game/rules/core/st.gd")
const Stages = preload("res://src/game/engine/stages.gd")
const Transition = preload("res://src/game/rules/scenes/campaign/utility/transition.gd")

const FADE_IN_SEC := 1.1
const FADE_OUT_SEC := 0.9
const FADE_BACK_SEC := 0.7

static var heli_snd = null
static var step_t = null
static var cine = null
static var intro_scene = null


static func _boot():
	heli_snd = null
	step_t = 0.0
	cine = null
	intro_scene = GameIntroScene.new()


func _init():
	_hk = {id = true, lights_key = true, enter = true, exit = true, restart_scene = true, cheat_skip_to_stage = true, update_mode = true, player_collide = true, ground_height = true, bullet_blocked = true, grenade_collide = true, robot_ai = true, clamp_robot = true, clamp_drop_pos = true, hud_status = true, radar_landmarks = true}


static func _brief(chars):
	Dom.set_intro_dialogue(cine.text.left(int(chars)), chars < cine.text.length())


static func begin_intro():
	Inp.release_inputs()
	St.set_cinematic_active(true)
	Dom.set_cine_bars(true)
	Rig.set_cine_focus(null)
	St.set_paused(false)
	Dom.set_cine_fade(1.0)
	var i = Cfg.data.campaign.intro
	var text: String = Dlg.dialogue_text("campaign.intro.briefing")
	# tiap paragraf briefing punya gambarnya sendiri
	var shots := []
	var from := 0
	for name_ in ["heli_flight", "heli_scan", "heli_near"]:
		var to := text.find("\n\n", from + 2)
		var last: bool = to < 0 or name_ == "heli_near"
		var end := text.length() if last else to
		shots.append([name_, from, (end - from) / maxf(1.0, i.dialogueCps) + (i.dialogueHoldSec + i.sceneFadeSec if last else 0.0)])
		if last:
			break
		from = to
	cine = {phase = "briefing", t = 0.0, live = false, fading = false, text = text, shots = shots}
	AsciiCine.start("campaign", ["heli_flight", "heli_scan", "heli_near", "heli_land", "heli_run"], shots[0][2])
	_brief(0.0)
	Dom.show_intro_dialogue(false)
	step_t = 0.12


static func skip_intro():
	if cine != null:
		finish_intro()


static func _phase(next):
	cine.phase = next
	cine.t = 0.0
	cine.fading = false


static func _footstep(dt, gain):
	step_t -= dt
	if step_t <= 0.0:
		Sfx.play_sfx(Sfx.sfx_footstep, gain)
		step_t = 0.34


static func _update(dt):
	var i = Cfg.data.campaign.intro
	if not cine.live:
		Sfx.stop_music()
		cine.live = true
		heli_snd = Sfx.play_loop_sfx(Sfx.sfx_heli, 0.5)
		Dom.show_cutscene_skip(skip_intro)
		Dom.show_intro_dialogue(true)
		Dom.set_cine_fade(0.0, FADE_IN_SEC)
	cine.t += dt
	if cine.phase == "briefing":
		var cps: float = maxf(1.0, i.dialogueCps)
		var n: float = minf(cine.text.length(), floorf(cine.t * cps))
		_brief(n)
		var now: Array = cine.shots[0]
		for s in cine.shots:
			if n >= s[1]:
				now = s
		AsciiCine.cut(now[0], now[2])
		if cine.t >= cine.text.length() / cps + i.dialogueHoldSec:
			Dom.show_intro_dialogue(false)
			_phase("scene1Fade")
			Dom.set_cine_fade(1.0, i.sceneFadeSec)
	elif cine.phase == "scene1Fade":
		if cine.t >= i.sceneFadeSec:
			_phase("landing")
			AsciiCine.cut("heli_land", i.landingSec + i.exitSec)
			Dom.set_cine_fade(0.0, i.sceneFadeSec)
	elif cine.phase == "landing":
		if cine.t >= i.landingSec:
			Sfx.play_sfx(Sfx.sfx_footstep, 0.55)
			_phase("exit")
	elif cine.phase == "exit":
		if cine.t >= maxf(i.doorOpenSec, i.exitSec):
			step_t = 0.08
			_phase("run")
			AsciiCine.cut("heli_run", i.runSec + i.enterSec)
	elif cine.phase == "run":
		_footstep(dt, 0.43)
		if cine.t >= i.runSec:
			_phase("enter")
	elif cine.phase == "enter":
		_footstep(dt, 0.4)
		if not cine.fading and cine.t >= maxf(0.0, i.enterSec - FADE_OUT_SEC):
			cine.fading = true
			Dom.set_cine_fade(1.0, minf(FADE_OUT_SEC, i.enterSec))
		if cine.t >= i.enterSec:
			finish_intro()


static func finish_intro():
	_cleanup()
	SceneMan.set_scene(SceneMan.stage_scene_for(1.0), {fresh = true})
	St.set_paused(true)
	PauseMenu.show_start_prompt()
	Dom.set_cine_fade(0.0, FADE_BACK_SEC)


static func _cleanup():
	Dom.show_intro_dialogue(false)
	cine = null
	Dom.hide_cutscene_skip()
	St.set_cinematic_active(false)
	Dom.set_cine_bars(false)
	Rig.set_cine_focus(null)
	Sfx.stop_loop_sfx(heli_snd)
	heli_snd = null


func id():
	return "campaign-intro"


func lights_key():
	return "campaign-intro"


func enter(opts = {}):
	if not Kit.g(opts, "deferCampaignWorlds"):
		Stages.module(1).ensure_world()
	Lighting.apply_light_preset(Rig.scene, "night")
	if Avatar.avatar_group:
		Avatar.avatar_group.visible = true


func exit():
	_cleanup()
	Dom.set_cine_fade(0.0, 0.0)


func restart_scene():
	return SceneMan.stage_scene_for(1.0)


func cheat_skip_to_stage(n = null):
	return Transition.campaign_jump_to_stage(n)


func update_mode(dt = null, _a1 = null):
	if cine != null:
		_update(dt)


func player_collide(_a0 = null, _a1 = null, _a2 = null, _a3 = null):
	pass


func ground_height(_a0 = null, _a1 = null, _a2 = null):
	return 0.0


func bullet_blocked(_a0 = null):
	return false


func grenade_collide(_a0 = null, _a1 = null, _a2 = null):
	pass


func robot_ai(_a0 = null, _a1 = null, _a2 = null):
	return {skip = true}


func clamp_robot(_a0 = null, _a1 = null, _a2 = null):
	pass


func clamp_drop_pos(x = null, z = null):
	return [x, z]


func hud_status():
	return ""


func radar_landmarks(_a0 = null):
	pass
