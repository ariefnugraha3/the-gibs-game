class_name GameMonasIntro
extends "res://src/game/engine/scene_hooks.gd"

# alur dari src/scenes/survival/cutscenes/monasIntro.js; gambarnya adegan ASCII

const AsciiCine = preload("res://src/game/engine/ascii_cine.gd")
const Avatar = preload("res://src/game/rules/entities/avatar.gd")
const Cfg = preload("res://src/game/engine/cfg.gd")
const Dlg = preload("res://src/game/engine/dlg.gd")
const Dom = preload("res://src/game/engine/dom.gd")
const Inp = preload("res://src/game/engine/inp.gd")
const Lighting = preload("res://src/game/engine/lighting.gd")
const PauseMenu = preload("res://src/game/engine/pause_menu.gd")
const Rig = preload("res://src/game/engine/rig.gd")
const SceneMan = preload("res://src/game/rules/core/scene_man.gd")
const Sfx = preload("res://src/game/engine/sfx.gd")
const St = preload("res://src/game/rules/core/st.gd")
const Survival = preload("res://src/game/rules/scenes/survival/survival.gd")
const SurvivalWorld = preload("res://src/game/rules/scenes/survival/survival_world.gd")

## Urutan babak: [nama, kunci durasi, gambar baru di awal babak, ada teksnya].
const PHASES := [
	["city", "citySec", "city", true], ["flee", "fleeSec", "flee", true], ["pursuit", "pursuitSec", "", false],
	["horde", "hordeSec", "horde", true], ["refuge", "refugeSec", "refuge", true], ["arrive", "arriveSec", "", false],
	["turn", "turnSec", "stand", true], ["stand", "standSec", "", true], ["settle", "settleSec", "", false],
]
const RUNNING := ["city", "flee", "pursuit", "horde", "refuge", "arrive"]

static var PLAZA = null
static var CAP = null
static var cine = null
static var step_t = null
static var march_t = null
static var survival_intro_scene = null


static func _boot():
	PLAZA = {x = 0.0, z = 120.0}
	CAP = Dlg.dialogue_map("survival.monasIntro.captions")
	cine = null
	step_t = 0.0
	march_t = 0.0
	survival_intro_scene = GameMonasIntro.new()


func _init():
	_hk = {id = true, lights_key = true, enter = true, exit = true, restart_scene = true, cheat_skip_to_wave = true, update_mode = true, player_collide = true, ground_height = true, bullet_blocked = true, grenade_collide = true, robot_ai = true, clamp_robot = true, clamp_drop_pos = true, hud_status = true, radar_landmarks = true}


static func _sec(key):
	return Cfg.data.survival.intro[key]


## Lama satu gambar: babaknya sendiri ditambah babak berikutnya yang masih memakai gambar itu.
static func _shot_sec(i):
	var out: float = _sec(PHASES[i][1])
	for j in range(i + 1, PHASES.size()):
		if PHASES[j][2] != "":
			break
		out += _sec(PHASES[j][1])
	return out


static func begin_survival_intro():
	Inp.release_inputs()
	St.set_cinematic_active(true)
	Dom.set_cine_bars(true)
	Rig.set_cine_focus(null)
	St.set_paused(false)
	AsciiCine.start("survival", ["city", "flee", "horde", "refuge", "stand"], _shot_sec(0))
	cine = {i = 0, t = 0.0, live = false, caption = null}
	step_t = 0.1
	march_t = 0.0


static func skip_survival_intro():
	if cine != null:
		finish_survival_intro()


static func finish_survival_intro():
	_cleanup()
	SceneMan.set_scene(Survival.survival_scene, {fresh = true})
	St.set_paused(true)
	PauseMenu.show_start_prompt()


static func _cleanup():
	cine = null
	Dom.hide_cutscene_skip()
	Dom.hide_cine_caption()
	St.set_cinematic_active(false)
	Dom.set_cine_bars(false)
	Rig.set_cine_focus(null)
	Sfx.stop_music()


static func _sounds(phase, dt):
	if phase in RUNNING:
		step_t -= dt
		if step_t <= 0.0:
			step_t = 0.27
			Sfx.play_sfx(Sfx.sfx_footstep, 0.5)
	if phase in ["horde", "refuge", "arrive", "turn", "stand"]:
		march_t -= dt
		if march_t <= 0.0:
			march_t = 0.5
			Sfx.play_sfx(Sfx.sfx_robot_step, 0.5)
			if phase == "horde" and cine.t < 2.0:
				Sfx.play_sfx(Sfx.sfx_robot_spawn, 0.32)


func id():
	return "survival-intro"


func lights_key():
	return "survival"


func enter(_a0 = null):
	SurvivalWorld.ensure_park_world()
	Lighting.apply_light_preset(Rig.scene, "outdoor")
	if Avatar.avatar_group:
		Avatar.avatar_group.visible = true
	Rig.camera.position = Vector3(PLAZA.x, Cfg.data.player.eyeHeight, PLAZA.z)
	Rig.camera.quaternion = Quaternion(0.0, 0.0, 0.0, 1.0)


func exit():
	_cleanup()


func restart_scene():
	return Survival.survival_scene


func cheat_skip_to_wave(n = null):
	SceneMan.set_scene(Survival.survival_scene, {fresh = true})
	return Survival.survival_scene.cheat_skip_to_wave(n)


func update_mode(dt = null, _a1 = null):
	if cine == null:
		return
	if not cine.live:
		cine.live = true
		Dom.show_cutscene_skip(skip_survival_intro)
	cine.t += dt
	var p: Array = PHASES[cine.i]
	var k: float = minf(1.0, cine.t / maxf(0.01, _sec(p[1])))
	if p[3] and cine.caption != p[0] and (p[0] != "stand" or k > 0.18):
		cine.caption = p[0]
		Dom.show_cine_caption(CAP.get(p[0]))
	_sounds(p[0], dt)
	if p[0] == "settle":
		if k > 0.25:
			Dom.hide_cine_caption()
		Sfx.duck_music(1.0 - k * k * (3.0 - 2.0 * k))
	if k < 1.0:
		return
	if p[0] == "settle":
		finish_survival_intro()
		return
	cine.i += 1
	cine.t = 0.0
	var next: Array = PHASES[cine.i]
	if next[2] != "":
		AsciiCine.cut(next[2], _shot_sec(cine.i))
	if next[0] == "horde":
		Sfx.start_battle_music()
	elif next[0] == "turn":
		Sfx.play_sfx(Sfx.sfx_switch, 0.7)
	elif next[0] == "settle":
		AsciiCine.close(_sec("settleSec") * 0.8)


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
