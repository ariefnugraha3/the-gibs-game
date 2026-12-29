extends Node3D

## Tuan rumah permainan: menyalakan modul aturan, menyusun layar, lalu menjalankan
## putaran per frame dengan urutan tetap.

const Achv = preload("res://src/game/engine/achv.gd")
const AsciiCine = preload("res://src/game/engine/ascii_cine.gd")
const Avatar = preload("res://src/game/rules/entities/avatar.gd")
const Decor = preload("res://src/game/rules/world/decor.gd")
const Dom = preload("res://src/game/engine/dom.gd")
const Fx = preload("res://src/game/engine/fx.gd")
const Game = preload("res://src/game/rules/core/game.gd")
const GameBoot = preload("res://src/game/engine/game_boot.gd")
const Gore = preload("res://src/game/rules/entities/gore.gd")
const Ground = preload("res://src/game/engine/ground.gd")
const Hud = preload("res://src/game/engine/hud.gd")
const Inp = preload("res://src/game/engine/inp.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const N3 = preload("res://src/game/engine/n3.gd")
const PauseMenu = preload("res://src/game/engine/pause_menu.gd")
const Plr = preload("res://src/game/rules/entities/plr.gd")
const Preload_ = preload("res://src/game/engine/preload_.gd")
const Rig = preload("res://src/game/engine/rig.gd")
const SceneMan = preload("res://src/game/rules/core/scene_man.gd")
const St = preload("res://src/game/rules/core/st.gd")
const Stages = preload("res://src/game/engine/stages.gd")
const TimeScale = preload("res://src/game/rules/core/time_scale.gd")
const Transition = preload("res://src/game/rules/scenes/campaign/utility/transition.gd")
const Weapons = preload("res://src/game/rules/entities/weapons.gd")

const CUTSCENE_FPS := 24
const INTRO := "res://src/game/rules/scenes/campaign/cutscenes/intro_scene.gd"
const SURVIVAL := "res://src/game/rules/scenes/survival/survival.gd"
const SURVIVAL_INTRO := "res://src/game/rules/scenes/survival/cutscenes/monas_intro.gd"

var hud: GameHUD
var _t := 0.0
var _live := false
var _radar := 0
var _was_cine := false
var _fps_keep := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameBoot.boot()
	Rig.init_rig(self)
	Fx.init_effects(self)
	hud = GameHUD.new()
	add_child(hud)
	var over := Overlay.new()
	add_child(over)
	Dom.hud = hud
	Dom.over = over
	_fps_keep = Engine.max_fps
	await _start()


func _exit_tree() -> void:
	Engine.max_fps = _fps_keep
	GameBoot.shutdown()


func _start() -> void:
	var start_mode: String = SceneRouter.game_start.mode
	var start_stage: int = SceneRouter.game_start.stage
	var play_intro: bool = SceneRouter.game_start.intro
	St.set_mode(start_mode)
	St.set_difficulty(SaveSystem.get_difficulty())
	St.configure_player()
	var intro := play_intro and start_stage <= 1
	Preload_.show_loading()
	await Preload_.loading_step(8.0, "Starting the engine…")
	Gore.init_gore(Rig.scene)
	Avatar.init_player_avatar(Rig.scene)
	Weapons.init_weapons()
	Plr.reset_player_state()
	await Preload_.loading_step(35.0, "Building the world…")
	if start_mode == "survival":
		Achv.start_achievement_session("survival")
		Stages.ensure("survival")
		SceneMan.set_scene(load(SURVIVAL_INTRO).survival_intro_scene if intro else load(SURVIVAL).survival_scene)
	elif start_stage > 1:
		Achv.start_achievement_session("campaign", start_stage)
		Transition.campaign_jump_to_stage(float(start_stage))
	else:
		Achv.start_achievement_session("campaign")
		Stages.ensure("intro")
		SceneMan.set_scene(load(INTRO).intro_scene if intro else Stages.scene(1), {"deferCampaignWorlds": true})
	if St.god_mode:
		Achv.invalidate_achievement_run()
	Rig.follow_view_cam()
	await Preload_.loading_step(75.0, "Warming up the renderer…")
	if intro:
		if start_mode == "survival":
			load(SURVIVAL_INTRO).begin_survival_intro()
		else:
			load(INTRO).begin_intro()
	_live = true
	for i in 3:
		await Preload_.loading_step(85.0 + float(i) * 5.0, "Warming up the renderer…")
	Preload_.hide_loading()
	Hud.update_ui()
	if not intro:
		PauseMenu.show_start_prompt()


func _process(delta: float) -> void:
	Kit.tick_timers()
	N3.sweep()
	Ground.tick()
	if not _live:
		return
	frame(minf(delta, 0.05))


## Satu frame permainan; urutannya bagian dari aturan.
func frame(dt_real: float) -> void:
	Stages.flush()
	if St.cinematic_active != _was_cine:
		_was_cine = St.cinematic_active
		Engine.max_fps = CUTSCENE_FPS if _was_cine else _fps_keep
	GameState.is_paused = St.is_paused
	GameState.is_game_over = St.is_game_over
	GameState.cinematic_active = St.cinematic_active
	var dt: float = dt_real * TimeScale.global_time_scale()
	_t += dt_real
	Inp.pump_touch(hud.touch_controls)
	Inp.update_topdown_aim()
	Game.update_game(dt, dt * 60.0, _t, dt_real)
	AsciiCine.tick(dt_real)
	Rig.follow_view_cam(dt)
	Avatar.update_player_avatar(dt)
	Decor.update_world_decor(dt, _t, Rig.camera)
	Weapons.update_weapon_visuals(dt)
	if not St.is_paused and not St.is_game_over:
		_radar += 1
		if _radar & 1:
			Hud.draw_radar()


func _input(ev: InputEvent) -> void:
	if not _live:
		return
	if ev is InputEventMouseMotion:
		if not St.cinematic_active:
			Inp.cursor = ev.position
	elif ev is InputEventMouseButton and not SceneRouter.is_touch_active():
		Inp.cursor = ev.position
		Inp.pointer(ev.button_index, ev.pressed)
	elif ev is InputEventKey:
		if Inp.key(ev):
			get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and _live and not St.cinematic_active:
		Inp.pause_game()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST and _live:
		Inp.pause_game()
