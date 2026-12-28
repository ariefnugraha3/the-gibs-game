extends RefCounted

# port dari src/scenes/campaign/stages/stage11/rootDisplay.js

const Kit = preload("res://src/game/engine/kit.gd")
const Palette = preload("res://src/game/engine/palette_.gd")
const Tex = preload("res://src/game/engine/tex.gd")

const W := 512.0
const H := 470.0
const REFRESH_HZ := 8.0
const LOG_ROWS := 5.0
const FONT := "\"Gasalt\", sans-serif"

static var C = null
static var BOOT_LOG = null
static var canvas = null
static var ctx = null
static var texture = null
static var t = null
static var tick = null
static var redraws = null
static var last_percent = null
static var last_state = null
static var state = null
static var percent = null


static func _boot():
	C = {
		bg = "#050b0c", frame = css(Palette.PAL.techDim), tech = css(Palette.PAL.tech),
		dim = css(Palette.PAL.techDim), text = css(Palette.PAL.white), amber = css(Palette.PAL.amber),
		amberDim = css(Palette.PAL.amberDim), hazard = css(Palette.PAL.hazard),
		grid = "rgba(47,184,166,0.10)", scan = "rgba(0,0,0,0.22)",
	}
	BOOT_LOG = [
		"mount /dev/root/media0 .............. OK", "verify kill-switch signature ........ OK",
		"authority: PHYSICAL MEDIA ........... OK", "open national uplink ................ OK",
		"sector map 64 blocks ................ OK",
	]
	canvas = null
	ctx = null
	texture = null
	t = 0.0
	tick = 0.0
	redraws = 0.0
	last_percent = -1.0
	last_state = ""
	state = "idle"
	percent = 0.0


static func css(hex):
	return hex


static func build_root_display_texture():
	if texture:
		return texture
	canvas = Tex.new_canvas(W, H)
	ctx = canvas.get("ctx")
	texture = Tex.canvas_texture(canvas)
	draw()
	return texture


static func line(y, x0, x1, color, w = 1.0):
	ctx.strokeStyle = color
	ctx.lineWidth = w
	ctx.beginPath.call()
	ctx.move_to(x0, y)
	ctx.line_to(x1, y)
	ctx.stroke.call()


static func draw():
	if not Kit.truthy(ctx):
		return
	redraws += 1.0
	var stalled = state == "stalled"
	var jammed = state == "jammed"
	var accent = C.get("hazard") if stalled else C.get("amber") if jammed else C.get("tech")
	var blink = fmod(tick, 2.0) == 0.0
	ctx.fillStyle = C.get("bg")
	ctx.fillRect.call(0.0, 0.0, W, H)
	ctx.strokeStyle = C.get("grid")
	ctx.lineWidth = 1.0
	var x = 0.0
	while x <= W:
		ctx.beginPath.call()
		ctx.move_to(x + 0.5, 0.0)
		ctx.line_to(x + 0.5, H)
		ctx.stroke.call()
		x += 32.0
	var y = 0.0
	while y <= H:
		ctx.beginPath.call()
		ctx.move_to(0.0, y + 0.5)
		ctx.line_to(W, y + 0.5)
		ctx.stroke.call()
		y += 32.0
	ctx.fillStyle = accent
	ctx.fillRect.call(0.0, 0.0, W, 34.0)
	ctx.fillStyle = C.get("bg")
	ctx.font = "bold 20px %s" % [FONT]
	ctx.textBaseline = "middle"
	ctx.fillText.call("ROOT BROADCAST CONTROL", 14.0, 18.0)
	for i in 3:
		ctx.fillRect.call(W - 26.0 - i * 18.0, 12.0, 12.0, 12.0)
	ctx.strokeStyle = C.get("frame")
	ctx.lineWidth = 2.0
	ctx.strokeRect.call(6.0, 40.0, W - 12.0, H - 48.0)
	ctx.font = "15px %s" % [FONT]
	ctx.fillStyle = C.get("dim")
	ctx.fillText.call("NODE  N-ROOT-01", 20.0, 62.0)
	ctx.fillText.call("AUTH  PHYSICAL MEDIA", 20.0, 84.0)
	ctx.fillStyle = C.get("text")
	ctx.fillText.call("TASK  NATIONAL DECOMMISSION", 20.0, 106.0)
	line(120.0, 20.0, W - 20.0, C.get("frame"))
	var pct_text = Kit.s(percent) + "%"
	ctx.font = "bold 108px %s" % [FONT]
	ctx.fillStyle = accent
	ctx.fillText.call(pct_text, 26.0, 190.0)
	ctx.font = "15px %s" % [FONT]
	ctx.fillStyle = C.get("dim")
	ctx.fillText.call("UPLINK", 26.0, 240.0)
	var bx = 26.0
	var by = 258.0
	var bw = W - 52.0
	var bh = 26.0
	ctx.strokeStyle = C.get("frame")
	ctx.lineWidth = 2.0
	ctx.strokeRect.call(bx, by, bw, bh)
	ctx.fillStyle = accent
	ctx.fillRect.call(bx + 3.0, by + 3.0, maxf(0.0, (bw - 6.0) * percent / 100.0), bh - 6.0)
	ctx.fillStyle = C.get("grid")
	for i in 32:
		var sx = bx + 3.0 + (bw - 6.0) * (i / 32.0)
		if (i + 0.5) / 32.0 * 100.0 <= percent:
			continue
		ctx.fillRect.call(sx + 1.0, by + 3.0, (bw - 6.0) / 32.0 - 2.0, bh - 6.0)
	ctx.font = "bold 19px %s" % [FONT]
	ctx.fillStyle = accent
	ctx.fillText.call("STATUS  HALTED — EXTERNAL AUTHORITY" if stalled else "STATUS  JAMMED — CHANNEL SEIZED" if jammed else "STATUS  TRANSMITTING" if percent > 0.0 else "STATUS  AWAITING ROOT MEDIA", 26.0, 312.0)
	line(332.0, 20.0, W - 20.0, C.get("frame"))
	ctx.font = "15px %s" % [FONT]
	for i in Kit.count(LOG_ROWS):
		var y2 = 356.0 + i * 22.0
		var last = i == LOG_ROWS - 1.0
		if not last:
			ctx.fillStyle = C.get("dim")
			ctx.fillText.call("> " + Kit.s(BOOT_LOG[i]), 26.0, y2)
			continue
		ctx.fillStyle = accent
		var sector = maxf(1.0, minf(64.0, floorf(percent / 100.0 * 64.0 + 0.5)))
		var body = "broadcast halted at sector " + Kit.s(sector) + "/64" if stalled else "channel jammed — holding sector " + Kit.s(sector) + "/64" if jammed else "broadcasting sector " + Kit.s(sector) + "/64" if percent > 0.0 else "waiting for physical root media"
		ctx.fillText.call("> " + body + (" _" if blink else ""), 26.0, y2)
	ctx.fillStyle = C.get("scan")
	var y2 = 0.0
	while y2 < H:
		ctx.fillRect.call(0.0, y2, W, 1.0)
		y2 += 4.0
	if texture:
		texture.needsUpdate = true


static func paint_root_display(dt, progress = 0.0, stalled = false, jammed = false):
	if progress == null:
		progress = 0.0
	if stalled == null:
		stalled = false
	if jammed == null:
		jammed = false
	if not Kit.truthy(ctx):
		return
	t += maxf(0.0, dt)
	percent = maxf(0.0, minf(100.0, floorf(Kit.or_(progress, 0.0) * 100.0 + 0.5)))
	state = "stalled" if stalled else "jammed" if jammed else "live" if percent > 0.0 else "idle"
	var next_tick = floorf(t * REFRESH_HZ)
	if percent == last_percent and state == last_state and next_tick == tick:
		return
	tick = next_tick
	last_percent = percent
	last_state = state
	draw()


static func reset_root_display():
	t = 0.0
	tick = 0.0
	last_percent = -1.0
	last_state = ""
	percent = 0.0
	state = "idle"
	draw()
