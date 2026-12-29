extends Node
## Bagian uji yang memakai autoload; dimuat smoke_test.gd saat jalan.
## legacy_parity.json direkam dari versi Three.js dengan benih acak, jam, dan input yang sama:
## "layout" = isi awal tiap stage/bab (relatif ke posisi mulai pemain),
## "runs" = urutan misi saat stage dimainkan pilot otomatis sampai habis.

const AsciiCine = preload("res://src/game/engine/ascii_cine.gd")
const Barrels = preload("res://src/game/rules/entities/barrels.gd")
const Cfg = preload("res://src/game/engine/cfg.gd")
const Cheats = preload("res://src/game/rules/core/cheats.gd")
const Crates = preload("res://src/game/rules/entities/crates.gd")
const Dom = preload("res://src/game/engine/dom.gd")
const Drops = preload("res://src/game/rules/entities/drops.gd")
const Game = preload("res://src/game/rules/core/game.gd")
const GameRoot = preload("res://src/game/engine/game_root.gd")
const Inp = preload("res://src/game/engine/inp.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Msh = preload("res://src/game/engine/msh.gd")
const PauseMenu = preload("res://src/game/engine/pause_menu.gd")
const Plr = preload("res://src/game/rules/entities/plr.gd")
const Rig = preload("res://src/game/engine/rig.gd")
const Robots = preload("res://src/game/rules/entities/robots.gd")
const SaveGame = preload("res://src/game/engine/save_game.gd")
const SceneMan = preload("res://src/game/rules/core/scene_man.gd")
const St = preload("res://src/game/rules/core/st.gd")
const Stages = preload("res://src/game/engine/stages.gd")
const Transition = preload("res://src/game/rules/scenes/campaign/utility/transition.gd")
const V3 = preload("res://src/game/engine/v3.gd")
const Weapons = preload("res://src/game/rules/entities/weapons.gd")

const Hack = preload("res://src/game/rules/scenes/campaign/utility/hack_minigame.gd")
const Sig = preload("res://src/game/rules/scenes/campaign/utility/signal_trace_minigame.gd")
const Rep = preload("res://src/game/rules/scenes/campaign/utility/repair_minigame.gd")
const Shop_ = preload("res://src/game/rules/scenes/survival/shop.gd")
const STAGES := "res://src/game/rules/scenes/campaign/stages/stage%d/"

var tree: SceneTree
var check: Callable
var gr: GameRoot


func run(t: SceneTree, assert_fn: Callable) -> void:
	tree = t
	check = assert_fn
	tree.root.size = Vector2i(1280, 720)
	var fx: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/legacy_parity.json"))
	_kit()
	await _menus()
	SceneRouter.apply_quality_tier(4)
	SceneRouter.game_start = {mode = "campaign", stage = 1, intro = false}
	gr = (load("res://src/game/game_root.tscn") as PackedScene).instantiate()
	tree.root.add_child(gr)
	check.call(await _until(func(): return gr._live), "GameRoot loads Stage 1")
	Inp.has_started = true
	# "-- layout", "-- runs", atau "-- flow" menjalankan satu bagian saja; "-- layout s7 s8" dua skenario saja
	var only := OS.get_cmdline_user_args()
	if only.size() > 1:
		for k in ["layout", "runs"]:
			fx[k] = fx[k].filter(func(s): return s.name in only)
	if only.is_empty() or "flow" in only:
		await _modals()
	_manual()
	if only.is_empty() or "layout" in only:
		for s in fx.layout:
			await _layout(s)
	if only.is_empty() or "runs" in only:
		for s in fx.runs:
			await _play(s)
	if only.is_empty() or "flow" in only:
		await _flow()
	if only.is_empty() or "flow" in only or "cheats" in only:
		await _cheats()
	if only.is_empty() or "flow" in only or "surfaces" in only:
		await _surfaces()
	if only.is_empty() or "cines" in only:
		_cines()
	if only.is_empty() or "stories" in only:
		_stories()


func _manual() -> void:
	gr.set_process(false)
	gr.set_process_input(false)
	PauseMenu.hide_pause_menu()
	St.set_paused(false)


func _until(f: Callable, sec := 40.0) -> bool:
	var t0 := Time.get_ticks_msec()
	while not f.call():
		if Time.get_ticks_msec() - t0 > sec * 1000.0:
			return false
		await tree.process_frame
	return true


func _press(code: Key) -> void:
	for d in [true, false]:
		var ev := InputEventKey.new()
		ev.keycode = code
		ev.physical_keycode = code
		ev.pressed = d
		Input.parse_input_event(ev)


# --- semantik JavaScript yang ditiru aturan game

func _kit() -> void:
	check.call(Kit.nk(3) is float and Kit.nk("a") == "a", "Kit.nk keeps one key type for numbers")
	check.call(Kit.len_of({length = 4.7, width = 1.9}) == 4.7 and Kit.len_of([1, 2]) == 2 and Kit.len_of(null) == 0, "Kit.len_of follows JavaScript .length")
	check.call(Kit.at({"8": "x"}, 8.0) == "x", "Kit.at finds numeric object keys")
	Kit.seed_with(777)
	var a: float = Kit.rnd()
	Kit.seed_with(777)
	check.call(a == Kit.rnd(), "Kit.rnd repeats for the same seed")


func _menus() -> void:
	for p in ["res://src/scenes/menu/main_menu.tscn", "res://src/scenes/cutscenes/prologue.tscn"]:
		var n: Node = (load(p) as PackedScene).instantiate()
		tree.root.add_child(n)
		for i in 5:
			await tree.process_frame
		check.call(n.is_inside_tree(), "%s ticks cleanly" % p.get_file())
		n.queue_free()
		await tree.process_frame
	_prologue()


## Tiap era harus punya adegan ASCII yang benar-benar bergerak, tanpa menggeser urutan klik.
func _prologue() -> void:
	var p: Node = (load("res://src/scenes/cutscenes/prologue.tscn") as PackedScene).instantiate()
	tree.root.add_child(p)
	p.set_process(false)
	var view: GDScript = p._art.get_script()
	check.call(Marshalls.base64_to_raw(view.SHAPES).size() == view.GLYPHS.length() * 8, "Every ASCII glyph has a measured shape")
	var still := []
	var bad := []
	for i in p._chapters.size():
		p._enter_era(i)
		var seen := {}
		for k: float in [0.02, 0.3, 0.6, 0.99]:
			p._sets.update(p._total() * k, k)
			seen[p._sets.cam.global_transform] = true
		if seen.size() < 4 or p._sets.root.get_child_count() == 0:
			still.append(i)
		for c in p._sets.label + view.RAMP:
			if not c in view.GLYPHS:
				bad.append(c)
	check.call(p._chapters.size() == 9 and still.is_empty(), "All 9 prologue eras stage a moving ASCII scene (still: %s)" % str(still))
	check.call(bad.is_empty(), "ASCII labels and shading only use glyphs from the atlas")
	p._enter_era(0)
	var order := []
	for i in 5:
		var ph: Array = p._phase_at(p._t)
		order.append([p._era, ph[0], ph[2] >= p._chars[p._era]])
		for down in [true, false]:
			var e := InputEventMouseButton.new()
			e.button_index = MOUSE_BUTTON_LEFT
			e.pressed = down
			e.position = Vector2(300, 300)
			tree.root.push_input(e, true)
	check.call(order == [[0, 0, false], [0, 1, false], [0, 2, false], [0, 2, true], [1, 0, false]], "Prologue clicks go year, title, body, full text, next era")
	p.free()


# --- minigame dan toko

func _modals() -> void:
	St.score = 25000.0
	Stages.ensure("5")
	for e in ["ice", "signal", "wires", "chips", "valves", "sync", "rotor"]:
		var res := [""]
		var cb := {onSuccess = func(): res[0] = "OK", onFail = func(r = null): res[0] = "FAIL " + str(r), onProgress = func(n = null): res[0] = "STEP " + str(n)}
		var i := ["wires", "chips", "valves"].find(e)
		match e:
			"ice": Hack.begin_hack_minigame(cb.merged({head = "TEST"}))
			"signal": Sig.begin_signal_trace_minigame(cb.merged({head = "TEST"}))
			"sync", "rotor": Rep.begin_repair_minigame(cb.merged({head = "TEST", parts = Rep.ADVANCED_REPAIR_PARTS, startIndex = float(["sync", "rotor"].find(e))}))
			_: Rep.begin_repair_minigame(cb.merged({head = "TEST", startIndex = float(i)}))
		for w in 12:
			await tree.process_frame
		_solve(e)
		await _until(func(): return res[0] != "", 4.0)
		check.call(res[0] == "OK" or res[0].begins_with("STEP"), "Minigame %s can be solved (%s)" % [e, res[0]])
		await _until(func():
			if Rep.open:
				Rep.finish("abort")
			return not Rep.open and SceneMan.active_scene.id() == "campaign-1", 6.0)
	St.score = 0.0


func _solve(e: String) -> void:
	match e:
		"ice":
			for i in Hack.tiles.size():
				var g := 0
				while Hack.tiles[i].sol != null and Hack.rot_m(Hack.tiles[i].mask, Hack.tiles[i].rot) != Hack.tiles[i].sol and g < 4:
					Hack.hack_rotate(float(i), 1.0)
					g += 1
		"signal":
			for k in Sig.game.channels.size():
				Sig.game.channels[k].phase = Sig.game.channels[k].target
				Sig.signal_lock()
		"wires":
			for r in Rep.G.right.size():
				Rep.repair_wire_pick("l", Rep.G.right[r])
				Rep.repair_wire_pick("r", float(r))
		"chips":
			for c in Rep.G.chips.size():
				for k in Rep.G.sockets.size():
					if Rep.G.chips[c].at < 0.0 and Rep.G.sockets[k].fill < 0.0 and Rep.G.sockets[k].w == Rep.G.chips[c].w and Rep.G.sockets[k].h == Rep.G.chips[c].h:
						Rep.repair_chip_drop(float(c), "socket", float(k))
		"valves":
			for i in int(Rep.G.n):
				while Rep.G != null and Rep.G.pos[i] != Rep.G.target[i]:
					Rep.repair_valve_turn(float(i), 1.0)
		"sync":
			for k in 40:
				for i in int(Rep.G.n):
					Rep.repair_sync_set(float(i), Rep.G.target[i])
		"rotor":
			var a: Dictionary = Cfg.data.campaign.repair.advanced
			while Rep.G.rpm < a.rotorGreenMin:
				Rep.repair_rotor_turn(a.rotorCrankStepRad)
			Rep.repair_rotor_ignition()
			Rep.repair_master_breaker()


# --- kesetaraan dengan versi Three.js

func _chapter(n: int, ch: int) -> void:
	var d := STAGES % n
	if n == 6:
		load(d + "stage6_runtime.gd").enter_sub(load(d + "stage6_hq.gd").hq_scene, {fade = false})
	elif n == 9:
		load(d + "stage9_runtime.gd").enter_stage9_sub(load(d + "stage9_interior.gd").interior_scene if ch == 2 else load(d + "stage9_runway.gd").runway_scene, {fade = false})
	else:
		Cheats.run_command("skip-to-stage-%d-ch-%d" % [n, ch])


func _enter(s: Dictionary) -> void:
	var n := int(s.stage)
	var ch := int(s.ch)
	# masuk pertama membangun dunia, masuk kedua memakai benih tetap
	for pass_no in 2:
		if pass_no == 1:
			for i in 3:
				await tree.process_frame
			Kit.clear_timers()
			Kit.seed_with(777)
			Kit.clock_ms = 1e6
			St.set_paused(false)
			St.set_game_over(false)
			St.set_cinematic_active(false)
			St.player.lastShot = 0.0
			St.player.weapons = ["pistol"]
			St.score = 0.0
			Weapons.reset_weapons()
			Plr.reset_player_state()
			Crates.reset_crates()
			Barrels.reset_barrels()
			Inp.cursor = Vector2(640, 360)
		if s.mode == "survival":
			for z in St.robots:
				Rig.scene.remove(z.mesh)
			St.robots.clear()
			for q in St.drops:
				Rig.scene.remove(q.mesh)
			St.drops.clear()
			St.set_mode("survival")
			Stages.ensure("survival")
			SceneMan.set_scene(load("res://src/game/rules/scenes/survival/survival.gd").survival_scene, {})
		else:
			St.set_mode("campaign")
			Transition.campaign_jump_to_stage(float(n))
			if ch > 1:
				Rig.set_cine_focus(-9e5, -9e5, true)
				Rig.set_cine_focus(null)
				for k in Rig.CAM_OFF_DEFAULT:
					Rig.CAM_OFF[k] = Rig.CAM_OFF_DEFAULT[k]
				_chapter(n, ch)
	St.set_paused(false)
	St.set_game_over(false)
	Rig.follow_view_cam()


func _far(a: Array, b: Array) -> int:
	var bad := absi(a.size() - b.size())
	for i in mini(a.size(), b.size()):
		for k in a[i].size():
			var same: bool = absf(a[i][k] - b[i][k]) < 0.06 if a[i][k] is float else a[i][k] == b[i][k]
			if not same:
				bad += 1
				break
	return bad


func _layout(s: Dictionary) -> void:
	await _enter(s)
	var c: Vector3 = Rig.camera.position
	var spot := func(e): return [float(e.x if e.has("x") else e.mesh.position.x) - c.x, float(e.z if e.has("z") else e.mesh.position.z) - c.z]
	var got := {
		robots = St.robots.map(func(z): return [z.get("kind", ""), z.mesh.position.x - c.x, z.mesh.position.y, z.mesh.position.z - c.z, float(z.hp), z.get("state", "")]),
		crates = Crates.crates.map(spot),
		barrels = Barrels.barrels.map(spot),
		drops = St.drops.map(func(d): return [d.type, Kit.or_(d.get("weapon"), ""), d.mesh.position.x - c.x, d.mesh.position.z - c.z]),
	}
	# sisa bab sebelumnya ada belasan ribu unit dari pemain dan tidak terjangkau
	var near := func(d): return absf(d[2]) < 9000.0
	s.drops = s.drops.filter(near)
	got.drops = got.drops.filter(near)
	for k in got:
		check.call(_far(s[k], got[k]) == 0, "%s %s match the Three.js game (%d)" % [s.name, k, s[k].size()])
	var walls := []
	var p := V3.new()
	for q in s.walls:
		var x: float = c.x + q[0]
		var z: float = c.z + q[1]
		var y: float = 11.4 + SceneMan.active_scene.ground_height(x, z, 0.0)
		p.x = x
		p.y = y
		p.z = z
		SceneMan.active_scene.player_collide(p, x, z, y - 11.4)
		walls.append([q[0], q[1], p.x - x, p.z - z, y])
	# pohon taman Monas di versi lama ditanam acak tiap kali dimuat
	var slack := ceili(s.walls.size() * (0.03 if s.name in ["s12", "sv"] else 0.005))
	check.call(_far(s.walls, walls) <= slack, "%s collision and ground match the Three.js game (%d points)" % [s.name, walls.size()])
	if int(s.stage) == 8:
		var view: Camera3D = gr.get_viewport().get_camera_3d()
		var a2 := view.unproject_position(Vector3(c.x, 0, c.z))
		var b2 := view.unproject_position(Vector3(c.x + 60.0, 0, c.z))
		check.call(b2.x > a2.x + 5.0 and b2.y < a2.y - 5.0, "Stage 8 highway runs from the lower left to the upper right")


# bunuh semua robot, pindah ke penanda radar, tembak penanda, lewati adegan
func _play(s: Dictionary) -> void:
	await _enter(s)
	var c = Rig.camera
	var at0: Vector3 = c.position
	var mods := {"campaign-hack": Hack, "campaign-repair": Rep, "campaign-signal-trace": Sig}
	var last := ""
	var log_ := []
	St.set_god_mode(false)
	for f in int(s.frames):
		Kit.seed_with((f * 2654435 + 12345) % 4294967296)
		Kit.clock_ms = 1e6 + f * 1000.0 / 60.0
		Kit.tick_timers()
		for k in ["w", "a", "s", "d"]:
			St.keys[k] = false
		St.mouse.isDown = false
		if f % 30 == 0:
			Dom.trigger_cutscene_skip()
		var id = SceneMan.active_scene.id()
		if mods.has(id):
			if f % 60 == 10:
				mods[id].finish("ok")
		elif not St.cinematic_active:
			if f % 120 == 0:
				for i in range(St.robots.size() - 1, -1, -1):
					if i < St.robots.size() and not St.robots[i].get("invuln"):
						Robots.kill_robot(i, {dirx = 1.0, dirz = 0.0})
			if f % 30 == 20:
				var marks := []
				if SceneMan.active_scene.has_hook("radar_landmarks"):
					SceneMan.active_scene.radar_landmarks(func(x, z, _a = null, _b = null, _c = null): marks.append([x + c.position.x, z + c.position.z]))
				if marks.size():
					var l: Array = marks[(f / 30) % marks.size()]
					if not s.get("notp", false) and not (int(s.stage) == 5 and marks.size() > 2):
						c.position.x = l[0]
						c.position.z = l[1]
					var m := Msh.new(St.GEO.get("bullet"), St.MAT.get("bullet"))
					m.position = Vector3(l[0] - 1.0, c.position.y, l[1])
					Rig.scene.add(m)
					St.bullets.append({mesh = m, dir = Vector3(1, 0, 0), speed = 1.0, life = 3.0, first = true, damage = 250.0, sx = l[0], sz = l[1], px = l[0] - 1.0, py = c.position.y, pz = l[1]})
			if f % 60 == 50 and f / 60 < s.go.size() and s.go[f / 60]:
				c.position.x = at0.x + s.go[f / 60][0]
				c.position.z = at0.z + s.go[f / 60][1]
		if St.is_paused and not mods.has(SceneMan.active_scene.id()):
			St.set_paused(false)
		St.player.hp = 1e6
		St.player.armor = 0.0
		if not (St.is_paused or St.is_game_over or St.cinematic_active):
			Inp.cursor = Vector2(900, 300)
		gr.frame(1.0 / 60.0)
		var hs = SceneMan.active_scene.hud_status() if SceneMan.active_scene.has_hook("hud_status") else ""
		var key := "%s|%s|%d|%d" % [SceneMan.active_scene.id(), str(hs), 1 if St.cinematic_active else 0, 1 if St.is_game_over else 0]
		if key != last:
			last = key
			log_.append([f, key])
		if St.is_game_over:
			break
	var diff := absi(log_.size() - s.events.size())
	for i in mini(log_.size(), s.events.size()):
		if log_[i][1] != s.events[i][1] or absf(log_[i][0] - s.events[i][0]) > 20.0:
			diff += 1
			if diff < 3:
				print("  %s: %s, Three.js: %s" % [s.name, log_[i], s.events[i]])
	check.call(diff == 0, "%s mission order and timing match the Three.js game (%d steps)" % [s.name, s.events.size()])


# --- layar hasil, toko, stage berikut, mati, ulang

func _flow() -> void:
	Kit.seeded = false
	Kit.clock_ms = -1.0
	Kit.clear_timers()
	St.set_game_over(false)
	St.set_mode("campaign")
	Transition.campaign_jump_to_stage(3.0)
	St.set_cinematic_active(false)
	St.set_paused(false)
	gr.set_process(true)
	gr.set_process_input(true)
	St.score = 9000.0
	Drops.spawn_loot(Rig.camera.position.x + 60.0, Rig.camera.position.z, 50.0)
	for i in 20:
		await tree.process_frame
	Transition.begin_stage_transition(SceneMan.stage_scene_for(4.0))
	await tree.process_frame
	check.call(St.is_game_over, "Stage result screen opens")
	_press(KEY_SPACE)
	check.call(await _until(func(): return Kit.truthy(Shop_.is_shop_open())), "Field Shop opens after the result screen")
	Shop_.shop_purchase("rifle")
	check.call(St.player.weapons.has("rifle") and St.score < 9000.0, "Field Shop sells a weapon")
	_press(KEY_ENTER)
	for i in 4:
		await tree.process_frame
	_press(KEY_ENTER)
	check.call(await _until(func(): return SceneMan.active_scene.id() == "campaign-4" and Kit.truthy(PauseMenu.is_start_prompt_open())), "Next stage starts after the shop")
	check.call(SaveGame.load_campaign_stage() == 4, "Checkpoint moves to the next stage")
	check.call(St.drops.all(func(d): return d.type != "loot") and Crates.crates.is_empty(), "Loot and crates of the previous stage are gone")
	check.call(Rig.scene._boxes.keys() == ["campaign-4"], "World of the previous stage is released")
	PauseMenu.hide_pause_menu()
	St.set_paused(false)
	St.set_god_mode(false)
	for i in 30:
		await tree.process_frame
	St.set_cinematic_active(false)
	St.player.armor = 0.0
	Robots.damage_player_impact(99999.0, Rig.camera.position.x + 5.0, Rig.camera.position.z)
	check.call(await _until(func(): return St.is_game_over), "Death ends the run")
	Game.activate_game_over_primary()
	check.call(await _until(func(): return not St.is_game_over and St.player.hp > 0.0), "Retry restarts from the checkpoint")
	check.call(SceneMan.active_scene.id() == "campaign-4", "Retry returns to Stage 4")


func _cheats() -> void:
	Kit.seeded = false
	Kit.clock_ms = -1.0
	Kit.clear_timers()
	_manual()
	await _until(func(): return not Dom.over.is_loading(), 5.0)
	PauseMenu.hide_pause_menu()
	St.set_paused(false)
	St.set_game_over(false)
	St.set_god_mode(false)
	St.set_mode("campaign")
	St.configure_player()
	Weapons.reset_weapons()
	Transition.campaign_jump_to_stage(1.0)
	check.call(Cheats.GIVE_WEAPON != null and Cheats.GIVE_WEAPON.size() == 5, "Cheats booted via Stages core group")

	# Weapon switch keys with only 1 weapon must not crash
	Weapons.try_switch_key("2")
	Weapons.try_switch_key("3")
	Weapons.try_switch_key("q")
	check.call(Weapons.current_weapon == "pistol", "Weapon switch keys safe when player only carries Pistol")

	# give-weapon valid & invalid/OOB
	for bad in ["give-weapon-0", "give-weapon-1", "give-weapon-5", "give-weapon-99", "give-weapon-+2", "give-weapon-1e1", "give-weapon-abc"]:
		var r: Dictionary = Cheats.run_cheat_command(bad)
		check.call(not r.ok, "Invalid weapon cheat rejected safely: %s" % bad)
	for good in ["give-weapon-2", "give-weapon-3", "give-weapon-4", "give-weapon-2"]:
		var r: Dictionary = Cheats.run_cheat_command(good)
		check.call(r.ok, "Weapon cheat applied: %s" % good)
		for _i in 6:
			gr.frame(1.0 / 60.0)
	check.call(St.player.weapons == ["shotgun", "rifle", "launcher"], "give-weapon-2/3/4 equips all three and drops Pistol")

	# give-armor valid & invalid/OOB (tier 0 must not wrap to last tier)
	St.player.armorLvl = 0.0
	St.player.armor = 0.0
	St.player.armorMax = 0.0
	for bad in ["give-armor-0", "give-armor-5", "give-armor-99", "give-armor-abc"]:
		var r: Dictionary = Cheats.run_cheat_command(bad)
		check.call(not r.ok and St.player.armorLvl == 0.0, "Invalid armor cheat rejected safely: %s" % bad)
	for tier in [1, 2, 3, 4]:
		var r: Dictionary = Cheats.run_cheat_command("give-armor-%d" % tier)
		check.call(r.ok and int(St.player.armorLvl) == tier and St.player.armor == St.player.armorMax, "give-armor-%d equips full armor" % tier)

	# god-mode & more-money
	var score0: float = St.score
	check.call(Cheats.run_cheat_command("more-money").ok and St.score == score0 + 100000.0, "more-money adds 100000 score")
	check.call(Cheats.run_cheat_command("god-mode").ok and St.god_mode, "god-mode toggles ON")
	var hp0: float = St.player.hp
	var arm0: float = St.player.armor
	Robots.damage_player_impact(999.0, 0.0, 0.0)
	Robots.damage_player_electric(999.0, 0.0, 0.0)
	check.call(St.player.hp == hp0 and St.player.armor == arm0, "god-mode blocks impact and electric player damage")
	check.call(Cheats.run_cheat_command("god-mode").ok and not St.god_mode, "god-mode toggles OFF")

	# Stage & chapter skip cheats (valid + invalid/OOB)
	for bad in ["skip-to-stage-0", "skip-to-stage-13", "skip-to-stage-abc", "skip-to-wave-5"]:
		check.call(not Cheats.run_cheat_command(bad).ok, "Invalid campaign skip rejected safely: %s" % bad)
	for spec in [
		["skip-to-stage-4", "campaign-4", true],
		["skip-to-stage-5-ch-2", "campaign-5", true],
		["skip-to-stage-5-ch-3", "campaign-5", false],
		["skip-to-stage-6-ch-2", "campaign-6", true],
		["skip-to-stage-6-ch-0", "campaign-6", false],
		["skip-to-stage-9-ch-2", "campaign-9", true],
		["skip-to-stage-9-ch-3", "campaign-9", true],
		["skip-to-stage-9-ch-4", "campaign-9", false],
		["skip-to-stage-10", "campaign-10", true],
		["skip-to-stage-11-ch-2", "campaign-11", true],
		["skip-to-stage-11-ch-3", "campaign-11", true],
		["skip-to-stage-11-ch-4", "campaign-11", false],
		["skip-to-stage-11-ch-0", "campaign-11", false],
		["skip-to-stage-12", "campaign-12", true],
		["skip-to-stage-1-ch-2", "campaign-1", false],
	]:
		var r: Dictionary = Cheats.run_cheat_command(spec[0])
		check.call(r.ok == spec[2] and SceneMan.active_scene.id() == spec[1], "Stage/chapter cheat %s behaves cleanly" % spec[0])
		for _i in 3:
			gr.frame(1.0 / 60.0)
			await tree.process_frame

	# Jumping out of Stage 4 tank intro clears cinematic state & camera focus
	Cheats.run_cheat_command("skip-to-stage-4")
	gr.frame(1.0 / 60.0)
	load(STAGES % 4 + "stage4.gd").intro.start.call()
	gr.frame(1.0 / 60.0)
	Cheats.run_cheat_command("skip-to-stage-1")
	gr.frame(1.0 / 60.0)
	check.call(not St.cinematic_active and not Dom.cine_bars_on() and Rig._cine == null, "Jumping out of Stage 4 intro clears cine focus and bars")

	# Jumping out of Game Over, Campaign Shop, Minigames, and Campaign Intro
	Game.game_over(false, "GAME OVER")
	check.call(Cheats.run_cheat_command("skip-to-stage-2").ok and not St.is_game_over and SceneMan.active_scene.id() == "campaign-2", "skip-to-stage recovers from Game Over")

	Shop_.open_shop({mode = "campaign", head = "FIELD SHOP", stage = 3.0, nextLabel = "Next", confirmHead = "Next?", confirmMsg = "Go?", onNext = func(): pass})
	check.call(Shop_.is_shop_open() and St.is_paused, "Field Shop pauses gameplay on open")
	check.call(Cheats.run_cheat_command("skip-to-stage-3").ok and not Shop_.is_shop_open() and SceneMan.active_scene.id() == "campaign-3", "skip-to-stage closes open Field Shop")

	St.set_paused(false)
	Hack.begin_hack_minigame({head = "TEST"})
	check.call(Cheats.run_cheat_command("skip-to-stage-1").ok and not Hack.open and SceneMan.active_scene.id() == "campaign-1", "skip-to-stage exits Hack minigame cleanly")
	Rep.begin_repair_minigame({head = "TEST"})
	check.call(Cheats.run_cheat_command("skip-to-stage-1").ok and not Rep.open and SceneMan.active_scene.id() == "campaign-1", "skip-to-stage exits Repair minigame cleanly")
	Sig.begin_signal_trace_minigame({head = "TEST"})
	check.call(Cheats.run_cheat_command("skip-to-stage-1").ok and not Sig.open and SceneMan.active_scene.id() == "campaign-1", "skip-to-stage exits Signal Trace minigame cleanly")

	Stages.ensure("intro")
	SceneMan.set_scene(load("res://src/game/rules/scenes/campaign/cutscenes/intro_scene.gd").intro_scene, {})
	check.call(Cheats.run_cheat_command("skip-to-stage-2").ok and SceneMan.active_scene.id() == "campaign-2", "skip-to-stage works during campaign-intro")

	# Survival mode & survival-intro cheats + console pause ownership over Field Shop
	St.set_mode("survival")
	Stages.ensure("survival")
	var sv = load("res://src/game/rules/scenes/survival/survival.gd")
	SceneMan.set_scene(load("res://src/game/rules/scenes/survival/cutscenes/monas_intro.gd").survival_intro_scene, {})
	check.call(Cheats.run_cheat_command("skip-to-wave-4").ok and SceneMan.active_scene.id() == "survival" and Shop_.is_shop_open(), "skip-to-wave works during survival-intro")
	Dom.over.console(true)
	check.call(Cheats.run_cheat_command("skip-to-wave-7").ok and sv.wave.queuedNum == 7.0, "skip-to-wave-7 queues wave 7")
	check.call(not Cheats.run_cheat_command("skip-to-stage-1").ok, "skip-to-stage rejected in Survival")
	Dom.over.console(false)
	check.call(Shop_.is_shop_open() and St.is_paused, "Closing console over Survival Field Shop keeps game paused")
	sv.start_next_wave()
	check.call(not Shop_.is_shop_open() and not St.is_paused and sv.wave.num == 7.0, "Start Next Wave launches queued wave unpaused")
	Cheats.run_cheat_command("god-mode")
	var mhp0: float = sv.monas_hp
	sv.damage_monas(9999.0)
	check.call(sv.monas_hp == mhp0 and not sv.monas_falling, "god-mode protects Monas in Survival")
	Cheats.run_cheat_command("god-mode")

	# Backtick console open/close in live gameplay
	var ev := InputEventKey.new()
	ev.keycode = KEY_QUOTELEFT
	ev.physical_keycode = KEY_QUOTELEFT
	ev.pressed = true
	Inp.key(ev)
	check.call(Dom.over.console_open() and St.is_paused, "Backtick opens cheat console and pauses gameplay")
	Inp.key(ev)
	check.call(not Dom.over.console_open() and not St.is_paused, "Backtick closes cheat console and resumes gameplay")


# --- cutscene ASCII

func _cines() -> void:
	var still := []
	var bad := []
	var total := 0
	for book: String in AsciiCine.BOOKS:
		var view := AsciiCine.View.new()
		tree.root.add_child(view)
		var glyphs: String = view.GLYPHS + view.LABEL_GLYPHS
		for m: Dictionary in AsciiCine.BOOKS[book].get_script_method_list():
			var shot: String = m.name.trim_prefix("_").trim_suffix("_go")
			if not m.name.ends_with("_go"):
				continue
			total += 1
			var s = AsciiCine.BOOKS[book].new(view.view)
			s.build(shot)
			var seen := {}
			for k: float in [0.02, 0.3, 0.6, 0.99]:
				s.feed["progress"] = k
				s.update(k * 10.0, k)
				seen[s.cam.global_transform] = true
				for c in s.label:
					if not c in glyphs:
						bad.append(c)
				if s.label.length() > view.LABEL_MAX:
					bad.append(s.label)
			if seen.size() < 3:
				still.append(shot)
			s.root.free()
		view.free()
	check.call(total >= 28 and still.is_empty(), "All %d cutscene ASCII scenes build and move (still: %s)" % [total, still])
	check.call(bad.is_empty(), "Cutscene labels only use glyphs from the atlas: %s" % str(bad))

	_cine_ready()
	for e: Array in [
		[5, "depot"], [6, "bandung_rail bandung_city bandung_man"], [7, "deck deck_man"],
		[8, "toll_drive toll_gunner toll_pursuit"], [9, "air_field air_transport"], [11, "ikn_axis ikn_root"],
	]:
		Transition.campaign_jump_to_stage(float(e[0]))
		if e[0] == 11:
			_chapter(11, 2)
		_watch("Stage %d opening" % e[0], e[1])


func _cine_ready() -> void:
	_manual()
	Kit.seeded = false
	Kit.clock_ms = -1.0
	St.set_game_over(false)
	St.set_mode("campaign")


func _stories() -> void:
	_cine_ready()
	Transition.campaign_jump_to_stage(6.0)
	for i in 20:
		gr.frame(0.05)
	check.call(AsciiCine.current() == "bandung_rail" and tree.root.disable_3d, "The 3D world rests behind an ASCII cutscene")
	Dom.trigger_cutscene_skip()
	check.call(not tree.root.disable_3d and not St.cinematic_active, "Skipping a cutscene shows the 3D world at once")
	for i in 30:
		gr.frame(0.05)
	check.call(not is_instance_valid(AsciiCine._on), "The ASCII letters fall away after a skip")
	_chapter(6, 2)
	load(STAGES % 6 + "stage6_runtime.gd").clear_dialogue_queue()
	load(STAGES % 6 + "stage6_hq.gd").start_upload()
	_watch("Failed upload", "up_insert up_send up_denied up_map up_lockdown")

	Transition.campaign_jump_to_stage(12.0)
	var ep = load(STAGES % 12 + "stage12_epilogue.gd")
	load(STAGES % 12 + "stage12.gd").start_ending()
	gr.frame(0.05)
	check.call(not AsciiCine.on(), "Epilogue keeps the wreck and the walk in 3D")
	ep.enter("archive")
	_watch("Epilogue", "open send dawn quiet relay")
	check.call(St.is_game_over, "Epilogue still ends the campaign")
	St.set_game_over(false)

	Stages.ensure("intro")
	var heli = load("res://src/game/rules/scenes/campaign/cutscenes/intro_scene.gd")
	SceneMan.set_scene(heli.intro_scene, {deferCampaignWorlds = true})
	heli.begin_intro()
	_watch("Helicopter briefing", "heli_flight heli_scan heli_near heli_land heli_run")
	check.call(SceneMan.active_scene.id() == "campaign-1", "Helicopter briefing hands over to Stage 1")
	St.set_mode("survival")
	Stages.ensure("survival")
	var sv = load("res://src/game/rules/scenes/survival/cutscenes/monas_intro.gd")
	for i in 2:
		SceneMan.set_scene(sv.survival_intro_scene, {})
		sv.begin_survival_intro()
		if i == 0:
			for j in 12:
				gr.frame(0.05)
			Cheats.run_cheat_command("skip-to-wave-2")
			check.call(not is_instance_valid(AsciiCine._on) and not tree.root.disable_3d and not St.cinematic_active, "A cheat jump out of a cutscene closes it")
			Shop_.close_shop()
	_watch("Survival opening", "city flee horde refuge stand")
	check.call(SceneMan.active_scene.id() == "survival", "Survival opening hands over to the first wave")


## Putar cutscene tanpa dilewati dan catat gambar yang muncul.
func _watch(what: String, want: String) -> void:
	var seen := PackedStringArray()
	var hid := false
	var ran := {}
	St.set_paused(false)
	St.set_god_mode(false)
	var hp: float = St.player.hp
	for i in 2400:
		gr.frame(0.05)
		var now := AsciiCine.current()
		if now != "" and (seen.is_empty() or seen[-1] != now):
			seen.append(now)
		if now != "":
			ran[now] = maxf(ran.get(now, 0.0), AsciiCine._on._t / AsciiCine._on._sec)
		hid = hid or tree.root.disable_3d
		if not St.cinematic_active:
			if hp >= 0.0:
				check.call(St.player.hp >= hp, "%s never hurts the player" % what)
				hp = -1.0
			if not is_instance_valid(AsciiCine._on):
				break
	check.call(" ".join(seen) == want and hid, "%s plays its ASCII scenes in order (%s)" % [what, " ".join(seen)])
	var cut_short := ran.keys().filter(func(k): return ran[k] < 0.7 or ran[k] > 1.8)
	check.call(cut_short.is_empty(), "%s gives every scene its full time %s" % [what, "" if cut_short.is_empty() else str(ran)])
	var left := [tree.root.disable_3d, St.cinematic_active, Dom.cine_bars_on()]
	check.call(not true in left, "%s gives the 3D view and controls back %s" % [what, "" if not true in left else str(left + [St.is_game_over, St.player.hp])])


func _surface_tag(n: Node) -> String:
	if not (n is GeometryInstance3D):
		return ""
	var mat: Material = (n as GeometryInstance3D).material_override
	if mat == null and n is MeshInstance3D and n.mesh != null and n.mesh.get_surface_count() > 0:
		mat = n.mesh.surface_get_material(0)
	if mat is ShaderMaterial and mat.shader != null:
		var code: String = mat.shader.code
		if code.find("vec2 p = top ? wpos.xz") != -1:
			return "GROUND_SLIDE" if code.find("#define SLIDE") != -1 else "GROUND_WORLD"
		if code.find("vec2 p = (wpos.xz + scroll) * scale;") != -1:
			return "WATER_SLIDE" if code.find("#define SLIDE") != -1 else "WATER_WORLD"
	return ""


func _count_surfaces(root_node: Node) -> Dictionary:
	var counts := {"GROUND_WORLD": 0, "GROUND_SLIDE": 0, "WATER_WORLD": 0, "WATER_SLIDE": 0, "UNANCHORED": 0}
	if root_node == null:
		return counts
	var stack: Array = [root_node]
	while not stack.is_empty():
		var n = stack.pop_back()
		var tag := _surface_tag(n)
		if not tag.is_empty():
			counts[tag] += 1
			if tag in ["GROUND_SLIDE", "WATER_SLIDE"] and not n.get("_slide_anchored"):
				counts["UNANCHORED"] += 1
		for c in n.get_children():
			stack.append(c)
	return counts


func _surfaces() -> void:
	St.set_mode("campaign")
	St.set_paused(false)
	St.set_game_over(false)

	# Stage 5: moving highway + journey + arrival use anchored SLIDE; static station/cityscape stay world-space; trains never hijacked
	Transition.campaign_jump_to_stage(5.0)
	await tree.process_frame
	var s5w := load(STAGES % 5 + "stage5_world.gd")
	var hw := _count_surfaces(s5w.highway.group)
	check.call(hw.GROUND_SLIDE >= 32 and hw.GROUND_WORLD == 0 and hw.UNANCHORED == 0, "Stage 5 highway uses anchored object-local GROUND_SLIDE (%d slabs)" % hw.GROUND_SLIDE)
	var arr := _count_surfaces(s5w.journey.arrival)
	check.call(arr.GROUND_SLIDE > 0 and arr.GROUND_WORLD == 0 and arr.UNANCHORED == 0, "Stage 5 Bandung arrival terminal uses anchored GROUND_SLIDE")
	var st := _count_surfaces(s5w.station_root)
	check.call(st.GROUND_SLIDE == 0 and st.WATER_SLIDE == 0, "Stage 5 static station and cityscape do not leak SLIDE shaders")
	var pt := _count_surfaces(s5w.train.group)
	var et := _count_surfaces(s5w.enemy_train.group)
	check.call(pt.GROUND_WORLD + pt.GROUND_SLIDE == 0 and et.GROUND_WORLD + et.GROUND_SLIDE == 0, "Stage 5 player and enemy trains are never dressed as ground slabs")

	# Stage 8: moving highway + rice paddy water use anchored SLIDE; vehicles/gunship never hijacked
	Transition.campaign_jump_to_stage(8.0)
	await tree.process_frame
	var s8 := load(STAGES % 8 + "stage8.gd")
	var r8 := {"GROUND_WORLD": 0, "GROUND_SLIDE": 0, "UNANCHORED": 0}
	for mod in s8.road_modules:
		var c := _count_surfaces(mod)
		r8.GROUND_WORLD += c.GROUND_WORLD
		r8.GROUND_SLIDE += c.GROUND_SLIDE
		r8.UNANCHORED += c.UNANCHORED
	check.call(r8.GROUND_SLIDE >= 100 and r8.GROUND_WORLD == 0 and r8.UNANCHORED == 0, "Stage 8 highway modules use anchored GROUND_SLIDE (%d slabs)" % r8.GROUND_SLIDE)
	var sc8 := _count_surfaces(s8.scenery.group)
	check.call(sc8.WATER_SLIDE >= 16 and sc8.WATER_WORLD == 0 and sc8.UNANCHORED == 0, "Stage 8 rice paddy and canal water uses anchored WATER_SLIDE (%d chunks)" % sc8.WATER_SLIDE)
	var v8_bad: int = int(_count_surfaces(s8.tactical_vehicle.group).GROUND_WORLD) + int(_count_surfaces(s8.gunship.parts.group).GROUND_WORLD)
	for trk in s8.barrel_rig.trucks:
		v8_bad += int(_count_surfaces(trk.parts.group).GROUND_WORLD)
	check.call(v8_bad == 0, "Stage 8 tactical vehicle, combat gunship, and barrel trucks are never dressed as ground")

	# Stage 9 & Stage 10 aircraft + bomber boss + helicopter + tank never dressed as ground
	Transition.campaign_jump_to_stage(10.0)
	await tree.process_frame
	var s10w = load(STAGES % 10 + "stage10_flight_world.gd").world
	var a10 := _count_surfaces(s10w.playerAircraft)
	var b10 := _count_surfaces(s10w.boss)
	check.call(a10.GROUND_WORLD + a10.GROUND_SLIDE == 0 and b10.GROUND_WORLD + b10.GROUND_SLIDE == 0, "Stage 10 player aircraft and bomber boss wings are never dressed as ground")

	var heli = load("res://src/game/rules/entities/helicopter.gd").build_helicopter_mesh()
	Rig.scene.add(heli.group)
	var tank = load("res://src/game/rules/entities/tank.gd").build_tank_mesh()
	Rig.scene.add(tank.group)
	await tree.process_frame
	var hc := _count_surfaces(heli.group)
	var tc := _count_surfaces(tank.group)
	check.call(hc.GROUND_WORLD + hc.GROUND_SLIDE == 0 and tc.GROUND_WORLD + tc.GROUND_SLIDE == 0, "Helicopter rotor blades and boss tank hull are never dressed as ground")
	Rig.scene.remove(heli.group)
	Rig.scene.remove(tank.group)
	heli.group.queue_free()
	tank.group.queue_free()
