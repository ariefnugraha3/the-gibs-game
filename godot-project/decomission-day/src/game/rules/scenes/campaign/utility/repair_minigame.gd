class_name GameRepairMinigame
extends "res://src/game/engine/scene_hooks.gd"

# port dari src/scenes/campaign/utility/repairMinigame.js

const Cfg = preload("res://src/game/engine/cfg.gd")
const Dom = preload("res://src/game/engine/dom.gd")
const Inp = preload("res://src/game/engine/inp.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Plr = preload("res://src/game/rules/entities/plr.gd")
const SaveGame = preload("res://src/game/engine/save_game.gd")
const SceneMan = preload("res://src/game/rules/core/scene_man.gd")
const Sfx = preload("res://src/game/engine/sfx.gd")
const St = preload("res://src/game/rules/core/st.gd")
const Transition = preload("res://src/game/rules/scenes/campaign/utility/transition.gd")

const STEP_MS := 700.0
const FINISH_MS := 850.0
const BAD_MS := 260.0
const ROTOR_TICK_MS := 50.0
const SYNC_TICK_MS := 50.0
const CB_KEY := "gibsRepairColorblind"
const SYNC_COUPLING_SAFETY := 0.9

static var REPAIR_PARTS = null
static var ADVANCED_REPAIR_PARTS = null
static var WIRE_COL = null
static var WIRE_GLYPH = null
static var BUS_LABEL = null
static var CHIP_POOL = null
static var open = null
static var phase = null
static var parts = null
static var gi = null
static var done = null
static var G = null
static var cb = null
static var prev_scene = null
static var return_scene = null
static var pending_opts = null
static var step_timer = null
static var bad_timer = null
static var head_text = null
static var cb_mode = null
static var rotor_timer = null
static var sync_timer = null
static var SYNC_NAMES = null
static var repair_scene = null


static func _boot():
	REPAIR_PARTS = [
		{
			id = "harness", label = "POWER HARNESS", type = "wires",
			sub = "Restore each feed to its matching bus terminal.",
		},
		{
			id = "board", label = "CONTROL BOARD", type = "chips",
			sub = "Restore the control board with matching chips.",
		},
		{id = "pump", label = "COOLANT PUMP", type = "valves", sub = "Align the coolant valves with their marks."},
	]
	ADVANCED_REPAIR_PARTS = [
		{id = "sync", label = "PHASE SYNC", type = "sync", sub = "Synchronise the generator phases with the bus."},
		{id = "kickstart", label = "ROTOR KICKSTART", type = "kickstart", sub = "Bring the generator online."},
	]
	WIRE_COL = {
		std = ["#b3402e", "#7c848c", "#2fb8a6", "#ffb03b", "#d8d2c4"],
		cb = ["#e69f00", "#56b4e9", "#009e73", "#f0e442", "#cc79a7"],
	}
	WIRE_GLYPH = ["●", "▲", "■", "◆", "★"]
	BUS_LABEL = ["A", "B", "C", "D", "E"]
	CHIP_POOL = [[2.0, 2.0], [3.0, 2.0], [2.0, 4.0], [4.0, 3.0], [3.0, 3.0], [5.0, 2.0], [4.0, 4.0], [5.0, 3.0]]
	open = false
	phase = "idle"
	parts = []
	gi = 0.0
	done = 0.0
	G = null
	cb = null
	prev_scene = null
	return_scene = null
	pending_opts = null
	step_timer = 0.0
	bad_timer = 0.0
	head_text = ""
	cb_mode = false
	rotor_timer = 0.0
	sync_timer = 0.0
	SYNC_NAMES = ["PHASE R", "PHASE S", "PHASE T", "PHASE N"]
	repair_scene = GameRepairMinigame.new()


func _init():
	_hk = {id = true, enter = true, exit = true, restart_scene = true, cheat_skip_to_stage = true, shop_active = true, shop_key = true, player_collide = true, ground_height = true, bullet_blocked = true, blast_blocked = true, grenade_collide = true, robot_ai = true, clamp_robot = true, clamp_drop_pos = true, hud_status = true, radar_landmarks = true}


static func shuffle(a):
	for i in range(Kit.len_of(a) - 1, 0, -1):
		var j = Kit.i32(Kit.rnd() * (i + 1.0))
		var _d1 = [a[j], a[i]]
		a[i] = _d1[0]
		a[j] = _d1[1]
	return a


static func mod(v, m):
	return fmod(fmod(v, m) + m, m)


static func repair_count(diff = St.difficulty):
	var r = Cfg.data.campaign.repair
	return r.get("count")[diff] if Kit.at(r.get("count"), diff) != null else r.get("count").get("normal")


static func build_wires(count):
	var n = maxf(2.0, minf(WIRE_COL.get("std").size(), count))
	var right = shuffle(Kit.gen(n, func(_u = null, i = null): return i))
	var t = 0.0
	while t < 20.0 and Kit.every_i(right, func(v, i): return Kit.same(v, i)):
		shuffle(right)
		t += 1.0
	return {type = "wires", n = n, right = right, links = Kit.fill(Kit.gen(n), -1.0), sel = null, bad = null}


static func build_chips(count):
	var n = maxf(2.0, minf(CHIP_POOL.size(), count))
	var sizes = Kit.slice(shuffle(CHIP_POOL.map(func(s): return s.duplicate())), 0.0, n)
	var _fn1 = func(_p1):
		var w = _p1[0]
		var h = _p1[1]
		return {w = w, h = h, at = -1.0}
	var chips = shuffle(sizes.map(func(s): return s.duplicate())).map(_fn1)
	var _fn2 = func(_p1):
		var w = _p1[0]
		var h = _p1[1]
		return {w = w, h = h, fill = -1.0}
	var sockets = shuffle(sizes.map(func(s): return s.duplicate())).map(_fn2)
	return {type = "chips", n = n, chips = chips, sockets = sockets, sel = -1.0, bad = null}


static func build_valves(count, steps):
	var n = maxf(2.0, count)
	var target = Kit.gen(n, func(): return Kit.i32(Kit.rnd() * steps))
	var pos = target.duplicate()
	var press = func(i, amt):
		var j = i
		while j < n:
			pos[j] = mod(pos[j] + amt, steps)
			j += 1.0
	for k in Kit.count(n + 2.0):
		press.call(Kit.i32(Kit.rnd() * n), 1.0 + Kit.i32(Kit.rnd() * (steps - 1.0)))
	if Kit.every_i(pos, func(v, i): return Kit.same(v, target[i])):
		press.call(0.0, 1.0)
	return {type = "valves", n = n, steps = steps, pos = pos, target = target, bad = null}


static func sync_count(diff = St.difficulty):
	var s = Cfg.data.campaign.repair.advanced.syncPhases
	if not s:
		return 3.0
	return s[diff] if Kit.at(s, diff) != null else s.get("normal")


static func sync_tolerance():
	return Kit.or_(Cfg.data.campaign.repair.advanced.get("syncTolerance"), 0.05)


static func sync_coupling(n):
	var raw = absf(Kit.or_(Cfg.data.campaign.repair.advanced.get("syncCoupling"), 0.0))
	var cap = SYNC_COUPLING_SAFETY / maxf(1.0, n - 1.0)
	return minf(raw, cap)


static func clamp01(v):
	return 0.0 if v < 0.0 else 1.0 if v > 1.0 else v


static func build_sync(count):
	var n = maxf(2.0, minf(SYNC_NAMES.size(), Kit.i32(count)))
	var tol = sync_tolerance()
	var target = []
	var v = []
	for i in Kit.count(n):
		target.append(0.22 + Kit.rnd() * 0.56)
		v.append(0.0)
	for i in Kit.count(n):
		var x = null
		while true:
			x = 0.05 + Kit.rnd() * 0.9
			if not (absf(x - target[i]) < tol * 4.0):
				break
		v[i] = x
	return {
		"type": "sync", "n": n, "target": target, "v": v, "coupling": sync_coupling(n), "tol": tol,
		"names": Kit.slice(SYNC_NAMES, 0.0, n), "seed": Kit.gen(n, func(): return Kit.rnd() * PI * 2.0),
		"t": 0.0, "last": -1.0, "moves": 0.0,
	}


static func sync_error(g = null, i = null):
	return g.get("v")[i] - g.get("target")[i]


static func sync_locked(g = null, i = null):
	return absf(sync_error(g, i)) <= g.get("tol", NAN)


static func sync_aligned(g = null):
	return Kit.every_i(g.get("v"), func(_u, i): return sync_locked(g, i))


static func sync_hz(g = null, i = null):
	var a = Cfg.data.campaign.repair.advanced
	return Kit.or_(a.get("syncBusHz"), 50.0) + sync_error(g, i) * Kit.or_(a.get("syncHzSpan"), 6.0)


static func sync_amp(g = null, i = null):
	return 1.0 - minf(1.0, absf(sync_error(g, i)) * 1.35)


static func apply_sync_set(g, i, value):
	if not g or g.get("type") != "sync" or i < 0.0 or i >= g.get("n", NAN) or not Kit.finite(value):
		return "none"
	var next = clamp01(value)
	var delta = next - g.get("v")[i]
	if absf(delta) < 0.000001:
		return "none"
	g.v[i] = next
	for j in Kit.count(g.get("n")):
		if j != i:
			g.v[j] = clamp01(g.get("v")[j] + delta * g.get("coupling"))
	g.last = i
	g.moves += 1.0
	return "link" if sync_locked(g, i) else "select"


static func apply_sync_tick(g, dt):
	if not g or g.get("type") != "sync" or not Kit.finite(dt):
		return "none"
	g.t += dt
	return "none"


static func build_kickstart(segments):
	return {
		type = "kickstart", n = maxf(8.0, Kit.i32(segments)), angle = 0.0, rpm = 0.0, phase = "spin",
		ignited = false, breaker = false, stalls = 0.0, bad = false,
	}


static func build_repair_game(type, n):
	if type == "wires":
		return build_wires(n)
	if type == "chips":
		return build_chips(n)
	if type == "sync":
		return build_sync(n)
	if type == "kickstart":
		return build_kickstart(n)
	return build_valves(n, Cfg.data.campaign.repair.valveSteps)


static func repair_is_solved(g):
	if not g:
		return false
	if g.get("type") == "wires":
		return g.get("links").all(func(v): return v >= 0.0)
	if g.get("type") == "chips":
		return g.get("chips").all(func(c): return c.get("at", NAN) >= 0.0)
	if g.get("type") == "sync":
		return sync_aligned(g)
	if g.get("type") == "kickstart":
		return g.get("breaker")
	return Kit.every_i(g.get("pos"), func(v, i): return Kit.same(v, g.get("target")[i]))


static func apply_wire_pick(g, side, i):
	if not g or g.get("type") != "wires" or i < 0.0 or i >= g.get("n", NAN):
		return "none"
	var left = side == "l"
	if left and g.get("links")[i] >= 0.0:
		g.links[i] = -1.0
		g.sel = null
		return "unlink"
	if not left:
		var k = Kit.index_of(g.get("links"), i)
		if k >= 0.0:
			g.links[k] = -1.0
			g.sel = null
			return "unlink"
	if not Kit.truthy(g.get("sel")) or g.get("sel").get("side") == side:
		g.sel = {side = side, i = i}
		return "select"
	var l = i if left else g.get("sel").get("i")
	var r = g.get("sel").get("i") if left else i
	if g.get("right")[r] != l:
		g.bad = {side = side, i = i}
		return "reject"
	g.sel = null
	g.links[l] = r
	return "link"


static func apply_chip_pick(g, zone, i):
	if not g or g.get("type") != "chips" or i < 0.0 or i >= g.get("n", NAN):
		return "none"
	if zone == "chip":
		var c = g.get("chips")[i]
		if c.get("at", NAN) >= 0.0:
			g.sockets[c.at]["fill"] = -1.0
			c.at = -1.0
			g.sel = -1.0
			return "unlink"
		g.sel = -1.0 if g.get("sel") == i else i
		return "select"
	var s = g.get("sockets")[i]
	if s.get("fill", NAN) >= 0.0:
		g.chips[s["fill"]].at = -1.0
		s["fill"] = -1.0
		g.sel = -1.0
		return "unlink"
	if g.get("sel", NAN) < 0.0:
		return "none"
	var c = g.get("chips")[g.get("sel")]
	if c.w != s.w or c.get("h") != s.get("h"):
		g.bad = {zone = zone, i = i}
		return "reject"
	c.at = i
	s["fill"] = g.get("sel")
	g.sel = -1.0
	return "link"


static func apply_wire_drop(g, from_side, from_i, to_side, to_i):
	if not g or g.get("type") != "wires" or Kit.same(from_side, to_side):
		return "none"
	var l = from_i if from_side == "l" else to_i
	var r = to_i if from_side == "l" else from_i
	if l < 0.0 or r < 0.0 or l >= g.get("n", NAN) or r >= g.get("n", NAN):
		return "none"
	g.sel = null
	if not Kit.same(g.get("right")[r], l):
		g.bad = {side = to_side, i = to_i}
		return "reject"
	var k = Kit.index_of(g.get("links"), r)
	if k >= 0.0:
		g.links[k] = -1.0
	g.links[l] = r
	return "link"


static func apply_chip_drop(g, ci, to_zone, to_i):
	if not g or g.get("type") != "chips" or ci < 0.0 or ci >= g.get("n", NAN):
		return "none"
	var c = g.get("chips")[ci]
	g.sel = -1.0
	if to_zone == "tray":
		if c.get("at", NAN) < 0.0:
			return "none"
		g.sockets[c.at]["fill"] = -1.0
		c.at = -1.0
		return "unlink"
	var s = g.get("sockets")[to_i]
	if not s:
		return "none"
	if s.get("fill") == ci:
		return "none"
	if s.get("fill", NAN) >= 0.0 or c.w != s.w or c.get("h") != s.get("h"):
		g.bad = {zone = "socket", i = to_i}
		return "reject"
	if c.get("at", NAN) >= 0.0:
		g.sockets[c.at]["fill"] = -1.0
	c.at = to_i
	s["fill"] = ci
	return "link"


static func apply_valve_turn(g, i, dir = 1.0):
	if dir == null:
		dir = 1.0
	if not g or g.get("type") != "valves" or i < 0.0 or i >= g.get("n", NAN):
		return "none"
	var j = i
	while j < g.get("n", NAN):
		g.pos[j] = mod(g.get("pos")[j] + (-1.0 if dir < 0.0 else 1.0), g.get("steps"))
		j += 1.0
	return "link"


static func apply_rotor_turn(g, delta_rad):
	if not g or g.get("type") != "kickstart" or g.get("phase") != "spin" or not Kit.finite(delta_rad):
		return "none"
	var a = Cfg.data.campaign.repair.advanced
	g.angle += delta_rad
	if delta_rad > 0.0:
		g.rpm = minf(1.0, g.get("rpm") + delta_rad / (PI * 2.0) * a.get("rotorRpmPerTurn"))
	else:
		g.rpm = maxf(0.0, g.get("rpm") + delta_rad / (PI * 2.0) * a.get("rotorReverseLossPerTurn"))
	g.bad = false
	return "link"


static func apply_rotor_decay(g, dt):
	if not g or g.get("type") != "kickstart" or g.get("phase") != "spin" or not dt > 0.0:
		return false
	if g.get("rpm", NAN) <= 0.0:
		return false
	var a = Cfg.data.campaign.repair.advanced
	g.rpm = maxf(0.0, g.get("rpm") - a.get("rotorDecayPerSec") * dt)
	g.angle += g.get("rpm") * dt * PI * 2.0
	return true


static func apply_rotor_ignition(g):
	if not g or g.get("type") != "kickstart" or g.get("phase") != "spin":
		return "none"
	var a = Cfg.data.campaign.repair.advanced
	if g.get("rpm", NAN) >= a.get("rotorGreenMin", NAN) and g.get("rpm", NAN) <= a.get("rotorGreenMax", NAN):
		g.phase = "ignited"
		g.ignited = true
		g.bad = false
		return "link"
	g.rpm *= a.get("rotorStallRetain")
	g.stalls += 1.0
	g.bad = true
	return "reject"


static func apply_master_breaker(g):
	if not g or g.get("type") != "kickstart" or g.get("phase") != "ignited":
		return "none"
	g.phase = "online"
	g.breaker = true
	g.bad = false
	return "link"


static func wire_col(i = null):
	return (WIRE_COL.get("cb") if cb_mode else WIRE_COL.get("std"))[fmod(i, 5.0)]


static func wire_glyph(i = null):
	return WIRE_GLYPH[fmod(i, 5.0)]


static func shell():
	Dom.open_modal("repair", {
		head = head_text, parts = parts, state = repair_debug, col = wire_col, glyph = wire_glyph,
		bus = BUS_LABEL, wirePick = repair_wire_pick, chipPick = repair_chip_pick,
		wireDrop = repair_wire_drop, chipDrop = repair_chip_drop, valve = repair_valve_turn,
		syncSet = repair_sync_set, hz = sync_hz, amp = sync_amp, locked = sync_locked, err = sync_error,
		aligned = sync_aligned, rotor = repair_rotor_turn, ignite = repair_rotor_ignition,
		breaker = repair_master_breaker, rotorText = rotor_state_text, inBand = rotor_in_band,
		toggleCb = repair_toggle_colorblind, abort = func(): return finish("abort"),
	})


static func render_board():
	Dom.paint_modal("board")


static func paint_sync(wave_only = false):
	Dom.paint_modal("wave" if wave_only else "sync")


static func start_sync_tick():
	stop_sync_tick()
	sync_timer = Kit.every(SYNC_TICK_MS, func(): return repair_sync_tick(SYNC_TICK_MS / 1000.0))


static func stop_sync_tick():
	if sync_timer:
		Kit.cancel(sync_timer)
	sync_timer = 0.0


static func rotor_in_band():
	var a = Cfg.data.campaign.repair.advanced
	return not G == null and G.get("type") == "kickstart" and G.get("rpm", NAN) >= a.get("rotorGreenMin", NAN) and G.get("rpm", NAN) <= a.get("rotorGreenMax", NAN)


static func rotor_state_text():
	if Kit.truthy(G.get("bad")):
		return "ENGINE STALLED"
	if G.get("phase") == "ignited":
		return "COMBUSTION STABLE"
	if G.get("phase") == "online":
		return "GENERATOR COUPLED"
	return "IGNITION READY" if rotor_in_band() else "CRANKING"


static func paint_rotor():
	Dom.paint_modal("rotor")


static func repair_rotor_tick(dt):
	if not open or phase != "play" or G == null or G.get("type") != "kickstart":
		return false
	if not apply_rotor_decay(G, dt):
		return false
	paint_rotor()
	return true


static func start_rotor_tick():
	stop_rotor_tick()
	rotor_timer = Kit.every(ROTOR_TICK_MS, func(): return repair_rotor_tick(ROTOR_TICK_MS / 1000.0))


static func stop_rotor_tick():
	if rotor_timer:
		Kit.cancel(rotor_timer)
	rotor_timer = 0.0


static func banner(text, cls):
	Dom.modal_banner(text, cls)


static func clear_banner():
	Dom.modal_banner("", "")


static func after_action(ev):
	var gtype = G.get("type") if G != null else ""
	if ev == "link":
		if gtype == "valves":
			Sfx.play_sfx(Sfx.sfx_repair_valve, 0.65)
		elif gtype == "sync":
			Sfx.play_sfx(Sfx.sfx_signal_lock, 0.62)
		elif gtype == "kickstart":
			Sfx.play_sfx(Sfx.sfx_generator_start, 0.68)
		else:
			Sfx.play_sfx(Sfx.sfx_repair_wire, 0.65)
	elif ev == "unlink" or ev == "select":
		if gtype == "valves":
			Sfx.play_sfx(Sfx.sfx_repair_valve, 0.55)
		else:
			Sfx.play_sfx(Sfx.sfx_hack_rotate, 0.55)
	elif ev == "reject":
		Sfx.play_sfx(Sfx.sfx_hack_error, 0.65)
	render_board()
	if G != null and Kit.truthy(G.get("bad")):
		if bad_timer:
			Kit.cancel(bad_timer)
		var _fn1 = func():
			bad_timer = 0.0
			if G != null:
				G.bad = null
				render_board()
		bad_timer = Kit.after(BAD_MS, _fn1)
	if repair_is_solved(G):
		step_solved()


static func repair_wire_pick(side = null, i = null):
	if not open or phase != "play" or G == null or G.get("type") != "wires":
		return false
	var ev = apply_wire_pick(G, side, i)
	if ev == "none":
		return false
	after_action(ev)
	return true


static func repair_chip_pick(zone = null, i = null):
	if not open or phase != "play" or G == null or G.get("type") != "chips":
		return false
	var ev = apply_chip_pick(G, zone, i)
	if ev == "none":
		return false
	after_action(ev)
	return true


static func repair_wire_drop(from_side = null, from_i = null, to_side = null, to_i = null):
	if not open or phase != "play" or G == null or G.get("type") != "wires":
		return false
	var ev = apply_wire_drop(G, from_side, from_i, to_side, to_i)
	if ev == "none":
		return false
	after_action(ev)
	return true


static func repair_chip_drop(ci = null, to_zone = null, to_i = null):
	if not open or phase != "play" or G == null or G.get("type") != "chips":
		return false
	var ev = apply_chip_drop(G, ci, to_zone, to_i)
	if ev == "none":
		return false
	after_action(ev)
	return true


static func repair_valve_turn(i = null, dir = 1.0):
	if dir == null:
		dir = 1.0
	if not open or phase != "play" or G == null or G.get("type") != "valves":
		return false
	var ev = apply_valve_turn(G, i, dir)
	if ev == "none":
		return false
	after_action(ev)
	return true


static func repair_sync_set(i = null, value = null):
	if not open or phase != "play" or G == null or G.get("type") != "sync":
		return false
	var ev = apply_sync_set(G, i, value)
	if ev == "none":
		return false
	paint_sync()
	if repair_is_solved(G):
		after_action(ev)
	elif ev == "link":
		Sfx.play_sfx(Sfx.sfx_signal_lock, 0.55)
	return true


static func repair_sync_tick(dt):
	if not open or phase != "play" or G == null or G.get("type") != "sync":
		return false
	apply_sync_tick(G, dt)
	paint_sync(true)
	return true


static func repair_rotor_turn(delta_rad = null):
	if not open or phase != "play" or G == null or G.get("type") != "kickstart":
		return false
	var ev = apply_rotor_turn(G, delta_rad)
	if ev == "none":
		return false
	Sfx.play_sfx(Sfx.sfx_repair_crank, 0.45)
	paint_rotor()
	return true


static func repair_rotor_ignition():
	if not open or phase != "play" or G == null or G.get("type") != "kickstart":
		return false
	var ev = apply_rotor_ignition(G)
	if ev == "none":
		return false
	after_action(ev)
	return true


static func repair_master_breaker():
	if not open or phase != "play" or G == null or G.get("type") != "kickstart":
		return false
	var ev = apply_master_breaker(G)
	if ev == "none":
		return false
	after_action(ev)
	return true


static func repair_toggle_colorblind():
	if open and phase != "play":
		return cb_mode
	cb_mode = not cb_mode
	SaveGame.store_flag(CB_KEY, cb_mode)
	Sfx.play_sfx(Sfx.sfx_switch, 0.5)
	render_board()
	return cb_mode


static func step_solved():
	if phase != "play":
		return
	phase = "step"
	stop_sync_tick()
	stop_rotor_tick()
	if bad_timer:
		Kit.cancel(bad_timer)
		bad_timer = 0.0
	done = minf(parts.size(), done + 1.0)
	Sfx.play_sfx(Sfx.sfx_purchase)
	if Kit.at(parts, gi) and (parts[gi].get("type") == "sync" or parts[gi].get("type") == "kickstart"):
		Sfx.play_sfx(Sfx.sfx_generator_start, 0.62)
	if cb != null and cb.get("onProgress"):
		cb.onProgress.call(done)
	var last = gi + 1.0 >= parts.size()
	banner("GENERATOR ONLINE" if last else "%s RESTORED" % [parts[gi].get("label")], "ok")
	Dom.paint_modal("board")
	if step_timer:
		Kit.cancel(step_timer)
	var _fn1 = func():
		step_timer = 0.0
		if last:
			finish("ok")
		else:
			clear_banner()
			load_game(gi + 1.0)
	step_timer = Kit.after(FINISH_MS if last else STEP_MS, _fn1)


static func load_game(k):
	gi = k
	stop_rotor_tick()
	stop_sync_tick()
	var type = parts[k].get("type")
	var a = Cfg.data.campaign.repair.advanced
	var count = a.get("rotorSegments") if type == "kickstart" else sync_count() if type == "sync" else repair_count()
	G = build_repair_game(type, count)
	phase = "play"
	render_board()
	if type == "kickstart":
		start_rotor_tick()
	if type == "sync":
		start_sync_tick()


static func finish(result):
	if not open or result == "abort" and phase != "play":
		return
	open = false
	phase = "idle"
	if step_timer:
		Kit.cancel(step_timer)
		step_timer = 0.0
	if bad_timer:
		Kit.cancel(bad_timer)
		bad_timer = 0.0
	stop_rotor_tick()
	stop_sync_tick()
	Dom.close_modal()
	G = null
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
	if not open:
		resume_play()


static func resume_play():
	Inp.request_lock()


static func begin_repair_minigame(opts = {}):
	if open:
		return false
	pending_opts = opts
	return_scene = SceneMan.active_scene
	Plr.clear_move_target()
	St.keys.d = false
	St.keys.s = St.keys.get("d")
	St.keys.a = St.keys.get("s")
	St.keys.w = St.keys.get("a")
	SceneMan.set_scene(repair_scene, {})
	return true


static func repair_debug():
	return {
		open = open, phase = phase, index = gi, total = parts.size(), done = done,
		type = G.get("type") if G != null else null, n = G.get("n") if G != null else 0.0,
		solved = repair_is_solved(G), colorblind = cb_mode,
		part = parts[gi].get("id") if Kit.at(parts, gi) else null, game = G,
	}


func id():
	return "campaign-repair"


func enter(_a0 = null):
	var o = Kit.or_(pending_opts, {})
	pending_opts = null
	prev_scene = Kit.or_(return_scene, null)
	cb = {onSuccess = o.get("onSuccess"), onFail = o.get("onFail"), onProgress = o.get("onProgress")}
	head_text = Kit.or_(o.get("head"), "GENERATOR")
	parts = Kit.or_(o.get("parts"), REPAIR_PARTS)
	done = maxf(0.0, minf(parts.size(), Kit.or_(o.get("startIndex"), 0.0)))
	cb_mode = SaveGame.load_flag(CB_KEY)
	gi = minf(done, parts.size() - 1.0)
	open = true
	St.set_paused(true)
	shell()
	load_game(gi)


func exit():
	open = false
	phase = "idle"
	if step_timer:
		Kit.cancel(step_timer)
		step_timer = 0.0
	if bad_timer:
		Kit.cancel(bad_timer)
		bad_timer = 0.0
	stop_rotor_tick()
	stop_sync_tick()
	G = null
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
	return "INSTALLING COMPONENTS"


func radar_landmarks(_a0 = null):
	pass
