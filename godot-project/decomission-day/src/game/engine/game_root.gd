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
	SceneRouter.pause_governor(5.0)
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
	await _run_shader_warmup()
	if intro:
		if start_mode == "survival":
			load(SURVIVAL_INTRO).begin_survival_intro()
		else:
			load(INTRO).begin_intro()
	SceneRouter.pause_governor(3.5)
	_live = true
	await Preload_.loading_step(98.0, "Ready…")
	Preload_.hide_loading()
	Hud.update_ui()
	if not intro:
		PauseMenu.show_start_prompt()


## Pre-kompilasi shader tempur inti secara bertahap selama layar muat tertutup agar tidak
## memblokir main-thread browser puluhan detik dan tidak membangkitkan tekstur stage lain.
func _run_shader_warmup() -> void:
	if DisplayServer.get_name() == "headless" or Rig.camera == null:
		return
	var host := Node3D.new()
	host.name = "ShaderWarmup"
	host.position = Vector3(0.0, 0.0, -25.0)
	Rig.camera.add_child(host)
	var quad := QuadMesh.new()
	quad.size = Vector2(0.35, 0.35)
	var shock_m := ShaderMaterial.new()
	shock_m.shader = Pal.shader("shock")
	var mats: Array[Material] = [
		Pal.baked_mat(0),
		Pal.baked_mat(1),
		Pal.baked_mat(2),
		Pal.ghost_mat("prop_ghost"),
		Pal.ghost_mat("glow_ghost"),
		Pal.contact_mat(),
		shock_m,
	]
	if OS.get_name() != "Web":
		var fade_img := Image.create(1, 1, false, Image.FORMAT_R8)
		fade_img.set_pixel(0, 0, Color(1.0, 1.0, 1.0, 1.0))
		var fade_tex := ImageTexture.create_from_image(fade_img)
		var wall_m := ShaderMaterial.new()
		wall_m.shader = Pal.shader("wall")
		wall_m.set_shader_parameter("tex_wall", Pal._wall_tex())
		wall_m.set_shader_parameter("tex_fade", fade_tex)
		var wall_g := ShaderMaterial.new()
		wall_g.shader = Pal.shader("wall_ghost")
		wall_g.set_shader_parameter("tex_wall", Pal._wall_tex())
		wall_g.set_shader_parameter("tex_fade", fade_tex)
		mats.append_array([
			Pal.city_building_mat(),
			Pal.wall_ghost(),
			wall_m,
			wall_g,
		])
	var batch := 2 if OS.get_name() == "Web" else mats.size()
	var idx := 0
	while idx < mats.size():
		var end_i := mini(idx + batch, mats.size())
		for i in range(idx, end_i):
			var mi := MeshInstance3D.new()
			mi.mesh = quad
			mi.material_override = mats[i]
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mi.position = Vector3((float(i % 6) - 2.5) * 0.45, (float(i / 6) - 1.0) * 0.45, 0.0)
			host.add_child(mi)
		var pct := 78.0 + 16.0 * (float(end_i) / float(mats.size()))
		await Preload_.loading_step(pct, "Warming up the renderer…")
		idx = end_i
	if Fx.pool and Fx.pool.sprites:
		var front := Rig.camera.global_position - Rig.camera.global_basis.z * 25.0
		Fx.pool.sprites.emit(true, SpriteFx.GLOW, front, Vector3.ZERO, 0.05, 0.5, 0.5, Color(1, 1, 1, 0.01), Color(1, 1, 1, 0.0))
		Fx.pool.sprites.emit(false, SpriteFx.SMOKE, front, Vector3.ZERO, 0.05, 0.5, 0.5, Color(1, 1, 1, 0.01), Color(1, 1, 1, 0.0))
		Fx.pool.sprites.flush()
		await Preload_.loading_step(95.0, "Warming up the renderer…")
	if is_instance_valid(host):
		host.queue_free()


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
	Inp.pump_touch(hud.touch_controls, dt_real)
	Inp.update_topdown_aim()
	Game.update_game(dt, dt * 60.0, _t, dt_real)
	AsciiCine.tick(dt_real)
	Rig.follow_view_cam(dt)
	Avatar.update_player_avatar(dt)
	Decor.update_world_decor(dt, _t, Rig.camera)
	Weapons.update_weapon_visuals(dt)
	if not St.is_paused and not St.is_game_over:
		_radar += 1
		var r_step := 6 if OS.get_name() == "Web" else 4
		if _radar >= r_step:
			_radar = 0
			Hud.draw_radar()


func _input(ev: InputEvent) -> void:
	if not _live:
		return
	if ev is InputEventMouseMotion and not SceneRouter.is_touch_active():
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
