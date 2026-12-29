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
	var warmup := _spawn_shader_warmup()
	if intro:
		if start_mode == "survival":
			load(SURVIVAL_INTRO).begin_survival_intro()
		else:
			load(INTRO).begin_intro()
	_live = true
	for i in 3:
		await Preload_.loading_step(85.0 + float(i) * 5.0, "Warming up the renderer…")
	if is_instance_valid(warmup):
		warmup.queue_free()
	Preload_.hide_loading()
	Hud.update_ui()
	if not intro:
		PauseMenu.show_start_prompt()


## Pre-kompilasi shader tempur, efek, dan penghalang selama layar muat tertutup agar tidak
## terjadi stutter saat tembakan, ledakan, atau gedung memudar pertama kali di WebGL/OpenGL.
func _spawn_shader_warmup() -> Node3D:
	if DisplayServer.get_name() == "headless" or Rig.camera == null:
		return null
	var host := Node3D.new()
	host.name = "ShaderWarmup"
	host.position = Vector3(0.0, 0.0, -25.0)
	Rig.camera.add_child(host)
	var quad := QuadMesh.new()
	quad.size = Vector2(0.35, 0.35)
	var shock_m := ShaderMaterial.new()
	shock_m.shader = Pal.shader("shock")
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
	var mats: Array[Material] = [
		Pal.baked_mat(0),
		Pal.baked_mat(1),
		Pal.baked_mat(2),
		Pal.ghost_mat("prop_ghost"),
		Pal.ghost_mat("glow_ghost"),
		Pal.leaf_mat(),
		Pal.leaf_ghost(),
		Pal.city_building_mat(),
		Pal.wall_ghost(),
		Pal.contact_mat(),
		Pal.road_paint_mat(),
		Pal.water_ripple_mat(),
		Pal.monas_plaza_mat(),
		Pal.paddy_mat(),
		Pal.land_mat(Color.WHITE, 0.0, 0.0),
		Pal.park_grass_mat(),
		Pal.grass_blade_mat(),
		Pal.energy_mat(Color("#54b8ff"), 2.0, 0.0, Vector3(6.0, 1.5, 20.0)),
		Pal.asphalt_mat(),
		shock_m,
		wall_m,
		wall_g,
	]
	for i in mats.size():
		var mi := MeshInstance3D.new()
		mi.mesh = quad
		mi.material_override = mats[i]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = Vector3((float(i % 6) - 2.5) * 0.45, (float(i / 6) - 1.0) * 0.45, 0.0)
		host.add_child(mi)
	var w_mm := MultiMesh.new()
	w_mm.transform_format = MultiMesh.TRANSFORM_3D
	w_mm.use_custom_data = true
	w_mm.mesh = quad
	w_mm.instance_count = 1
	w_mm.set_instance_transform(0, Transform3D.IDENTITY)
	w_mm.set_instance_custom_data(0, Color(0.5, 0.5, 0.5, 0.5))
	var w_mi := MultiMeshInstance3D.new()
	w_mi.multimesh = w_mm
	var w_mat := ShaderMaterial.new()
	w_mat.shader = Pal.shader("weather")
	w_mat.set_shader_parameter("col", Color(1.0, 1.0, 1.0, 0.01))
	w_mi.material_override = w_mat
	w_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(w_mi)
	if Fx.pool and Fx.pool.sprites:
		var front := Rig.camera.global_position - Rig.camera.global_basis.z * 25.0
		Fx.pool.sprites.emit(true, SpriteFx.GLOW, front, Vector3.ZERO, 0.05, 0.5, 0.5, Color(1, 1, 1, 0.01), Color(1, 1, 1, 0.0))
		Fx.pool.sprites.emit(false, SpriteFx.SMOKE, front, Vector3.ZERO, 0.05, 0.5, 0.5, Color(1, 1, 1, 0.01), Color(1, 1, 1, 0.0))
		Fx.pool.sprites.flush()
	return host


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
		if (_radar & 3) == 0:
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
