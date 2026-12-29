class_name GameSignalTraceMinigame
extends "res://src/game/engine/scene_hooks.gd"

# port dari src/scenes/campaign/utility/signalTraceMinigame.js

const Cfg = preload("res://src/game/engine/cfg.gd")
const Dom = preload("res://src/game/engine/dom.gd")
const Inp = preload("res://src/game/engine/inp.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Plr = preload("res://src/game/rules/entities/plr.gd")
const SceneMan = preload("res://src/game/rules/core/scene_man.gd")
const Sfx = preload("res://src/game/engine/sfx.gd")
const St = preload("res://src/game/rules/core/st.gd")
const Transition = preload("res://src/game/rules/scenes/campaign/utility/transition.gd")

const FINISH_MS := 850.0
const ALARM_MS := 1150.0

static var open = null
static var phase = null
static var game = null
static var cb = null
static var prev_scene = null
static var return_scene = null
static var pending_opts = null
static var tick_timer = null
static var finish_timer = null
static var head_text = null
static var sub_text = null
static var signal_trace_scene = null


static func _boot():
	open = false
	phase = "idle"
	game = null
	cb = null
	prev_scene = null
	return_scene = null
	pending_opts = null
	tick_timer = 0.0
	finish_timer = 0.0
	head_text = ""
	sub_text = ""
	signal_trace_scene = GameSignalTraceMinigame.new()


func _init():
	_hk = {id = true, enter = true, exit = true, restart_scene = true, cheat_skip_to_stage = true, shop_active = true, shop_key = true, player_collide = true, ground_height = true, bullet_blocked = true, blast_blocked = true, grenade_collide = true, robot_ai = true, clamp_robot = true, clamp_drop_pos = true, hud_status = true, radar_landmarks = true}


static func wrap01(v):
	return fmod(fmod(v, 1.0) + 1.0, 1.0)


static func circular_distance(a, b):
	return minf(absf(a - b), 1.0 - absf(a - b))


static func shuffle(a):
	for i in range(Kit.len_of(a) - 1, 0, -1):
		var j = Kit.i32(Kit.rnd() * (i + 1.0))
		var _d1 = [a[j], a[i]]
		a[i] = _d1[0]
		a[j] = _d1[1]
	return a


static func build_signal_game(count = Cfg.data.campaign.signalTrace.channels):
	var s = Cfg.data.campaign.signalTrace
	var n = maxf(2.0, Kit.i32(count))
	var order = shuffle(Kit.gen(n, func(_u = null, i = null): return i))
	var _fn1 = func(_u, i):
		return {
			phase = Kit.rnd(), target = wrap01(0.12 + order[i] / n * 0.76),
			speed = s.get("speedMin") + (s.get("speedMax") - s.get("speedMin")) * (i / maxf(1.0, n - 1.0)),
			dir = -1.0 if Kit.band(i, 1.0) else 1.0, locked = false,
		}
	var channels = Kit.map_i(Kit.fill(Kit.gen(n), null), _fn1)
	return {
		"channels": channels, "active": 0.0, "strikes": 0.0, "left": s.get("traceSec"),
		"max": s.get("traceSec"), "tolerance": s.get("lockTolerance"), "solved": false, "failed": false,
	}


static func advance_signal_game(g, dt):
	if not g or g.get("solved") or g.get("failed") or dt <= 0.0:
		return g
	g.left = maxf(0.0, g.get("left") - dt)
	var i = g.get("active")
	while i < g.get("channels").size():
		var c = g.get("channels")[i]
		if not c.get("locked"):
			c.phase = wrap01(c.get("phase") + c.get("speed") * c.get("dir") * dt)
		i += 1.0
	if g.get("left", NAN) <= 0.0:
		g.failed = true
	return g


static func lock_signal_game(g):
	if not g or g.get("solved") or g.get("failed"):
		return "none"
	var c = g.get("channels")[g.get("active")]
	if not c:
		return "none"
	if circular_distance(c.get("phase"), c.get("target")) > g.get("tolerance", NAN):
		g.strikes += 1.0
		g.left = maxf(0.0, g.get("left") - Cfg.data.campaign.signalTrace.missPenaltySec)
		c.dir *= -1.0
		if g.get("left", NAN) <= 0.0:
			g.failed = true
		return "lost" if g.get("failed") else "miss"
	c.phase = c.get("target")
	c.locked = true
	g.active += 1.0
	if g.get("active", NAN) >= g.get("channels").size():
		g.solved = true
		return "won"
	return "lock"


static func signal_capture_windows(target = null, tolerance = null):
	if tolerance >= 0.5:
		return [{left = 0.0, width = 1.0}]
	var left = wrap01(target) - tolerance
	var right = wrap01(target) + tolerance
	if left < 0.0:
		return [{left = 0.0, width = right}, {left = 1.0 + left, width = -left}]
	if right > 1.0:
		return [{left = left, width = 1.0 - left}, {left = 0.0, width = right - 1.0}]
	return [{left = left, width = right - left}]


static func render():
	Dom.open_modal("signal", {
		head = head_text, sub = sub_text, state = signal_trace_debug, windows = signal_capture_windows,
		lock = signal_lock, abort = func(): return finish("abort"),
	})


static func paint():
	Dom.paint_modal()


static func show_banner(text, cls):
	Dom.modal_banner(text, cls)


static func win():
	if phase != "play":
		return
	phase = "won"
	stop_tick()
	Sfx.play_sfx(Sfx.sfx_purchase)
	show_banner("SIGNAL CAPTURED", "ok")
	finish_timer = Kit.after(FINISH_MS, func(): return finish("ok"))


static func lose():
	if phase != "play":
		return
	phase = "lost"
	stop_tick()
	Sfx.play_sfx(Sfx.sfx_hack_error, 0.7)
	Sfx.play_sfx(Sfx.sfx_alarm, 0.85)
	show_banner("TRACE LOST - ALARM TRIGGERED", "bad")
	finish_timer = Kit.after(ALARM_MS, func(): return finish("fail"))


static func signal_lock():
	if not open or phase != "play" or game == null:
		return false
	var result = lock_signal_game(game)
	if result == "none":
		return false
	if result == "miss":
		Sfx.play_sfx(Sfx.sfx_hack_error, 0.65)
		show_banner("CAPTURE MISSED - CARRIER REVERSED", "bad")
	else:
		Sfx.play_sfx(Sfx.sfx_signal_lock, 0.72)
		show_banner(sub_text, "")
	paint()
	if result == "won":
		win()
	elif result == "lost":
		lose()
	return true


static func signal_tick(dt):
	if not open or phase != "play" or game == null:
		return
	advance_signal_game(game, dt)
	paint()
	if game.get("failed"):
		lose()


static func start_tick():
	stop_tick()
	tick_timer = Kit.every(50.0, func(): return signal_tick(0.05))


static func stop_tick():
	if tick_timer:
		Kit.cancel(tick_timer)
	tick_timer = 0.0


static func finish(result):
	if not open or result == "abort" and phase != "play":
		return
	open = false
	phase = "idle"
	stop_tick()
	if finish_timer:
		Kit.cancel(finish_timer)
		finish_timer = 0.0
	Dom.close_modal()
	game = null
	var c = cb
	cb = null
	if prev_scene:
		SceneMan.resume_scene(prev_scene)
	prev_scene = null
	if result == "ok":
		if Kit.g(c, "onSuccess"):
			c.onSuccess.call()
	elif Kit.g(c, "onFail"):
		c.onFail.call(result)
	if not open:
		resume_play()


static func resume_play():
	Inp.request_lock()


static func begin_signal_trace_minigame(opts = {}):
	if open:
		return false
	pending_opts = opts
	return_scene = SceneMan.active_scene
	Plr.clear_move_target()
	St.keys.d = false
	St.keys.s = St.keys.get("d")
	St.keys.a = St.keys.get("s")
	St.keys.w = St.keys.get("a")
	SceneMan.set_scene(signal_trace_scene, {})
	return true


static func signal_trace_debug():
	return {
		"open": open, "phase": phase, "active": Kit.nn(Kit.g(game, "active"), 0.0),
		"total": Kit.nn(Kit.len_of(Kit.g(game, "channels")), 0.0), "left": Kit.nn(Kit.g(game, "left"), 0.0),
		"max": Kit.nn(Kit.g(game, "max"), 0.0), "strikes": Kit.nn(Kit.g(game, "strikes"), 0.0),
		"solved": not (not Kit.g(game, "solved")), "failed": not (not Kit.g(game, "failed")), "game": game,
	}


func id():
	return "campaign-signal-trace"


func enter(_a0 = null):
	var o = Kit.or_(pending_opts, {})
	pending_opts = null
	prev_scene = Kit.or_(return_scene, null)
	cb = {onSuccess = o.get("onSuccess"), onFail = o.get("onFail")}
	head_text = Kit.or_(o.get("head"), "SECURE TERMINAL")
	sub_text = Kit.or_(o.get("sub"), "Capture the encrypted carriers to override security.")
	game = build_signal_game()
	open = true
	phase = "play"
	St.set_paused(true)
	render()
	start_tick()


func exit():
	open = false
	phase = "idle"
	stop_tick()
	if finish_timer:
		Kit.cancel(finish_timer)
		finish_timer = 0.0
	game = null
	cb = null
	prev_scene = null
	Dom.close_modal()


func restart_scene():
	return SceneMan.stage_scene_for(1.0)


func cheat_skip_to_stage(n = null):
	return Transition.campaign_jump_to_stage(n)


func shop_active():
	return true


func shop_key(key = null):
	if key == "escape" and phase == "play":
		finish("abort")
		return true
	if (key == " " or key == "space" or key == "enter") and phase == "play":
		signal_lock()
	return true


func player_collide(_a0 = null, _a1 = null, _a2 = null, _a3 = null):
	pass


func ground_height(x = null, z = null, feet_y = null):
	return feet_y


func bullet_blocked(_a0 = null):
	return false


func blast_blocked(_a0 = null, _a1 = null, _a2 = null, _a3 = null, _a4 = null):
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
	return "TRACING SECURE SIGNAL"


func radar_landmarks(_a0 = null):
	pass
