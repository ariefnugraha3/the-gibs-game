class_name GameHackMinigame
extends "res://src/game/engine/scene_hooks.gd"

# port dari src/scenes/campaign/utility/hackMinigame.js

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

static var DC = null
static var DR = null
static var open = null
static var phase = null
static var N = null
static var tiles = null
static var power_on = null
static var solved = null
static var moves = null
static var trace_left = null
static var trace_max = null
static var cb = null
static var prev_scene = null
static var return_scene = null
static var pending_opts = null
static var tick_timer = null
static var finish_timer = null
static var head_text = null
static var hack_scene = null


static func _boot():
	DC = [0.0, 1.0, 0.0, -1.0]
	DR = [-1.0, 0.0, 1.0, 0.0]
	open = false
	phase = "idle"
	N = 5.0
	tiles = []
	power_on = []
	solved = false
	moves = 0.0
	trace_left = 0.0
	trace_max = 0.0
	cb = null
	prev_scene = null
	return_scene = null
	pending_opts = null
	tick_timer = 0.0
	finish_timer = 0.0
	head_text = ""
	hack_scene = GameHackMinigame.new()


func _init():
	_hk = {id = true, enter = true, exit = true, restart_scene = true, cheat_skip_to_stage = true, shop_active = true, shop_key = true, player_collide = true, ground_height = true, bullet_blocked = true, blast_blocked = true, grenade_collide = true, robot_ai = true, clamp_robot = true, clamp_drop_pos = true, hud_status = true, radar_landmarks = true}


static func rot_m(m, r):
	return Kit.band(Kit.bor(Kit.shl(m, r), Kit.shr(m, 4.0 - r)), 15.0)


static func opp(d):
	return Kit.band(d + 2.0, 3.0)


static func idx(c, r):
	return r * N + c


static func random_path(size, sc, sr, tc, tr_):
	var seen = Kit.fill(Kit.gen(size * size), false)
	var path = []
	var walk = [null]
	var _fn1 = func(c, r):
		seen[r * size + c] = true
		path.append([c, r])
		if Kit.same(c, tc) and Kit.same(r, tr_):
			return true
		var dirs = [0.0, 1.0, 2.0, 3.0]
		for i in range(dirs.size() - 1, 0, -1):
			var j = Kit.i32(Kit.rnd() * (i + 1.0))
			var _d1 = [dirs[j], dirs[i]]
			dirs[i] = _d1[0]
			dirs[j] = _d1[1]
		for d in dirs:
			var nc = c + DC[d]
			var nr = r + DR[d]
			if nc < 0.0 or nr < 0.0 or nc >= size or nr >= size:
				continue
			if Kit.at(seen, nr * size + nc):
				continue
			if walk[0].call(nc, nr):
				return true
		path.pop_back()
		return false
	walk[0] = _fn1
	walk[0].call(sc, sr)
	return path


static func build_puzzle(size):
	N = size
	var mid = Kit.shr(N - 1.0, 1.0)
	var path = random_path(N, 0.0, mid, N - 1.0, mid)
	var sol = Kit.fill(Kit.gen(N * N), 0.0)
	for k in path.size():
		var _d1 = path[k]
		var c = _d1[0]
		var r = _d1[1]
		var m = 0.0
		if k == 0.0:
			m = Kit.bor(m, Kit.shl(1.0, 3.0))
		else:
			var _d2 = path[k - 1]
			var pc = _d2[0]
			var pr = _d2[1]
			m = Kit.bor(m, Kit.shl(1.0, 1.0 if pc > c else 3.0 if pc < c else 2.0 if pr > r else 0.0))
		if k == path.size() - 1.0:
			m = Kit.bor(m, Kit.shl(1.0, 1.0))
		else:
			var _d2 = path[k + 1]
			var nc = _d2[0]
			var nr = _d2[1]
			m = Kit.bor(m, Kit.shl(1.0, 1.0 if nc > c else 3.0 if nc < c else 2.0 if nr > r else 0.0))
		sol[idx(c, r)] = m
	var decoy = [3.0, 5.0, 7.0, 1.0]
	var chance = Cfg.data.campaign.hack.decoyChance
	tiles = Kit.gen(N * N)
	for i in Kit.count(N * N):
		if Kit.at(sol, i):
			tiles[i] = {mask = sol[i], rot = 0.0, sol = sol[i], spin = 0.0}
		elif Kit.rnd() < chance:
			var m = decoy[Kit.i32(Kit.rnd() * decoy.size())]
			tiles[i] = {mask = rot_m(m, Kit.i32(Kit.rnd() * 4.0)), rot = 0.0, sol = null, spin = 0.0}
		else:
			tiles[i] = {mask = 0.0, rot = 0.0, sol = null, spin = 0.0}
	for t in tiles:
		if not t.get("mask"):
			continue
		if t.get("sol"):
			var r = 1.0 + Kit.i32(Kit.rnd() * 3.0)
			while rot_m(t.get("mask"), r) == t.get("sol"):
				r = Kit.band(r + 1.0, 3.0)
			t.rot = r
		else:
			t.rot = Kit.i32(Kit.rnd() * 4.0)
		t.spin = t.get("rot")
	compute_power()


static func eff(i):
	return rot_m(tiles[i].get("mask"), tiles[i].get("rot"))


static func compute_power():
	var mid = Kit.shr(N - 1.0, 1.0)
	power_on = Kit.fill(Kit.gen(N * N), false)
	solved = false
	var start = idx(0.0, mid)
	if not Kit.band(eff(start), Kit.shl(1.0, 3.0)):
		return
	var stack = [start]
	power_on[start] = true
	while stack.size():
		var i = stack.pop_back()
		var c = fmod(i, N)
		var r = Kit.i32(float(i) / N)
		var m = eff(i)
		for d in 4:
			if not Kit.band(m, Kit.shl(1.0, d)):
				continue
			var nc = c + DC[d]
			var nr = r + DR[d]
			if nc < 0.0 or nr < 0.0 or nc >= N or nr >= N:
				continue
			var ni = idx(nc, nr)
			if Kit.at(power_on, ni) or not Kit.band(eff(ni), Kit.shl(1.0, opp(d))):
				continue
			power_on[ni] = true
			stack.append(ni)
	var goal = idx(N - 1.0, mid)
	solved = (not (not Kit.band(eff(goal), Kit.shl(1.0, 1.0))) if Kit.at(power_on, goal) else null)


static func hack_grid_size(_step = 0.0):
	return Cfg.data.campaign.hack.gridSize


static func render():
	Dom.open_modal("ice", {head = head_text, state = hack_debug, turn = hack_rotate, abort = func(): return finish("abort")})


static func paint():
	Dom.paint_modal()


static func paint_trace():
	Dom.paint_modal("trace")


static func banner(text, cls):
	Dom.modal_banner(text, cls)


static func hack_rotate(i = null, dir = 1.0):
	if dir == null:
		dir = 1.0
	if not open or phase != "play":
		return false
	var t = tiles[i]
	if not t or not t.get("mask"):
		return false
	t.rot = Kit.band(t.get("rot") + (3.0 if dir < 0.0 else 1.0), 3.0)
	t.spin += -1.0 if dir < 0.0 else 1.0
	moves += 1.0
	compute_power()
	paint()
	Sfx.play_sfx(Sfx.sfx_hack_rotate, 0.65)
	if solved:
		win()
	return true


static func win():
	phase = "won"
	stop_tick()
	Sfx.play_sfx(Sfx.sfx_purchase)
	banner("ACCESS GRANTED", "ok")
	finish_timer = Kit.after(FINISH_MS, func(): return finish("ok"))


static func lose():
	phase = "lost"
	stop_tick()
	Sfx.play_sfx(Sfx.sfx_hack_error, 0.7)
	Sfx.play_sfx(Sfx.sfx_alarm, 0.85)
	banner("ALARM TRIGGERED / LOCKED OUT", "bad")
	finish_timer = Kit.after(ALARM_MS, func(): return finish("fail"))


static func hack_tick(dt):
	if not open or phase != "play":
		return
	trace_left -= dt
	if trace_left <= 0.0:
		trace_left = 0.0
		paint_trace()
		lose()
		return
	paint_trace()


static func start_tick():
	stop_tick()
	tick_timer = Kit.every(100.0, func(): return hack_tick(0.1))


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
	var c = cb
	cb = null
	if prev_scene:
		SceneMan.resume_scene(prev_scene)
	prev_scene = null
	if result == "ok":
		if c != null and c.get("onSuccess"):
			c.onSuccess.call()
	elif c != null and c.get("onFail"):
		c.onFail.call(result)
	resume_play()


static func resume_play():
	Inp.request_lock()


static func begin_hack_minigame(opts = {}):
	if open:
		return false
	pending_opts = opts
	return_scene = SceneMan.active_scene
	Plr.clear_move_target()
	St.keys.d = false
	St.keys.s = St.keys.get("d")
	St.keys.a = St.keys.get("s")
	St.keys.w = St.keys.get("a")
	SceneMan.set_scene(hack_scene, {})
	return true


static func is_hack_open():
	return open


static func hack_debug():
	var _fn1 = func(t, i):
		return {
			i = i, mask = t.get("mask"), rot = t.get("rot"), spin = t.get("spin"), path = t.get("sol") != null,
			ok = true if t.get("sol") == null else rot_m(t.get("mask"), t.get("rot")) == t.get("sol"),
			on = not (not Kit.at(power_on, i)),
		}
	return {
		open = open, phase = phase, size = N, moves = moves, solved = solved, traceLeft = trace_left,
		traceMax = trace_max, tiles = Kit.map_i(tiles, _fn1),
	}


func id():
	return "campaign-hack"


func enter(_a0 = null):
	var o = Kit.or_(pending_opts, {})
	pending_opts = null
	prev_scene = Kit.or_(return_scene, null)
	cb = {onSuccess = o.get("onSuccess"), onFail = o.get("onFail")}
	head_text = Kit.or_(o.get("head"), "TERMINAL")
	moves = 0.0
	trace_left = Cfg.data.campaign.hack.traceSec
	trace_max = trace_left
	build_puzzle(hack_grid_size())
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
	return "BREACHING TERMINAL"


func radar_landmarks(_a0 = null):
	pass
