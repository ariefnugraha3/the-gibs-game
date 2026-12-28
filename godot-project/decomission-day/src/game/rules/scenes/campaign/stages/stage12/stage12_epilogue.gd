extends RefCounted

# port dari src/scenes/campaign/stages/stage12/epilogue.js

const Avatar = preload("res://src/game/rules/entities/avatar.gd")
const Cfg = preload("res://src/game/engine/cfg.gd")
const Coll = preload("res://src/game/engine/coll.gd")
const Dom = preload("res://src/game/engine/dom.gd")
const Geo = preload("res://src/game/engine/geo.gd")
const Grp = preload("res://src/game/engine/grp.gd")
const Inp = preload("res://src/game/engine/inp.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Lighting = preload("res://src/game/engine/lighting.gd")
const MenuScene = preload("res://src/game/engine/menu_scene.gd")
const Msh = preload("res://src/game/engine/msh.gd")
const Mtl = preload("res://src/game/engine/mtl.gd")
const Palette = preload("res://src/game/engine/palette_.gd")
const Plr = preload("res://src/game/rules/entities/plr.gd")
const Rig = preload("res://src/game/engine/rig.gd")
const Sfx = preload("res://src/game/engine/sfx.gd")
const St = preload("res://src/game/rules/core/st.gd")
const Stage12World = preload("res://src/game/rules/scenes/campaign/stages/stage12/stage12_world.gd")
const Tex = preload("res://src/game/engine/tex.gd")

static var S12_ARCHIVE = null
static var S12_ARCHIVE_STAND = null
static var archive_blockers = null
static var cam = null
static var rig = null
static var marker = null
static var display = null
static var canvas = null
static var ctx = null
static var texture = null
static var state = null
static var t = null
static var progress = null
static var sent = null
static var credit_page = null
static var look_y = null
static var hooks = null
static var last_paint = null
static var completed = null
static var visited = null
static var bg_start = null
static var fog_start = null
static var light_start = null
static var new_dawn_color = null


static func _boot():
	S12_ARCHIVE = {x = Stage12World.S12_BOSS_CENTER.x + 28.0, z = Stage12World.S12_BOSS_CENTER.z + 52.0}
	S12_ARCHIVE_STAND = {x = S12_ARCHIVE.x + 13.0, z = S12_ARCHIVE.z}
	archive_blockers = [
		{
			x = S12_ARCHIVE.x, z = S12_ARCHIVE.z, hx = 6.0, hz = 11.5, axx = 1.0, axz = 0.0, azx = 0.0,
			azz = 1.0, rad = Kit.hypot(6.0, 11.5), top = 27.0, standable = false,
		},
	]
	cam = {x = 0.0, y = 0.0, z = 0.0}
	rig = null
	marker = null
	display = null
	canvas = null
	ctx = null
	texture = null
	state = "idle"
	t = 0.0
	progress = 0.0
	sent = false
	credit_page = -1.0
	look_y = null
	hooks = null
	last_paint = ""
	completed = false
	visited = []
	bg_start = null
	fog_start = null
	light_start = null
	new_dawn_color = null


static func resolve_stage12_archive(pos, radius, feet_y):
	return Coll.resolve_blockers(pos, radius, feet_y, archive_blockers)


static func cfg():
	return Cfg.data.campaign.stage12.ending


static func clamp_(n):
	return maxf(0.0, minf(1.0, n))


static func css(n):
	return n


static func ensure_stage12_epilogue(parent):
	if rig:
		return
	rig = Grp.new()
	rig.name = "Stage12-Archive"
	rig.position = Vector3(S12_ARCHIVE.x, 0.0, S12_ARCHIVE.z)
	parent.add(rig)
	var metal = Mtl.lambert({color = Palette.PAL.gunmetal})
	var trim = Mtl.lambert({color = Palette.PAL.steel})
	var box = func(w, h, d, x, y, z, material):
		var m = Msh.new(Geo.box(w, h, d), material)
		m.position = Vector3(x, y, z)
		rig.add(m)
		return m
	box.call(12.0, 2.0, 22.0, 0.0, 1.0, 0.0, trim)
	box.call(8.0, 12.0, 17.0, 0.0, 8.0, 0.0, metal)
	box.call(5.0, 13.0, 23.0, 0.0, 20.0, 0.0, trim)
	box.call(10.0, 1.5, 20.0, 5.0, 7.3, 0.0, metal)
	box.call(2.0, 37.0, 2.0, -4.0, 19.0, -9.0, trim)
	canvas = Tex.new_canvas(768.0, 448.0)
	ctx = canvas.get("ctx")
	texture = Tex.canvas_texture(canvas)
	display = Msh.new(Geo.plane(21.0, 12.0), Mtl.basic({map = texture}))
	display.rotation.y = PI / 2.0
	display.position = Vector3(2.6, 20.0, 0.0)
	rig.add(display)
	marker = Msh.new(Geo.plane(12.0, 19.0), Mtl.basic({color = Palette.PAL.amber, transparent = true, opacity = 0.55, side = Mtl.DOUBLE_SIDE, depthWrite = false}))
	marker.rotation.x = -PI / 2.0
	marker.position = Vector3(S12_ARCHIVE_STAND.x, 0.45, S12_ARCHIVE_STAND.z)
	marker.name = "Stage12-Archive-Stand"
	parent.add(marker)
	marker.visible = false
	paint("STANDBY", 0.0)


static func paint(label, fraction):
	var pct = floorf(clamp_(fraction) * 100.0)
	var key = label + Kit.s(pct)
	if not Kit.truthy(ctx) or key == last_paint:
		return
	last_paint = key
	ctx.fillStyle = css(Palette.PAL.ink)
	ctx.fillRect.call(0.0, 0.0, 768.0, 448.0)
	ctx.fillStyle = css(Palette.PAL.amber)
	ctx.font = "28px Gasalt"
	ctx.fillText.call("CIVIL ARCHIVE / MONAS", 32.0, 52.0)
	ctx.fillStyle = css(Palette.PAL.white)
	ctx.font = "22px Gasalt"
	for i in ["OPERATION ORDERS", "MISSING PERSONS", "MANDATE SIGNATORIES"].size():
		var s = ["OPERATION ORDERS", "MISSING PERSONS", "MANDATE SIGNATORIES"][i]
		ctx.fillText.call(s, 32.0, 108.0 + i * 38.0)
	ctx.fillStyle = css(Palette.PAL.tech)
	ctx.font = "38px Gasalt"
	ctx.fillText.call(label, 32.0, 282.0)
	ctx.fillStyle = css(Palette.PAL.steel)
	ctx.fillRect.call(32.0, 314.0, 704.0, 12.0)
	ctx.fillStyle = css(Palette.PAL.amber)
	ctx.fillRect.call(32.0, 314.0, 704.0 * clamp_(fraction), 12.0)
	ctx.font = "24px Gasalt"
	ctx.fillText.call("%s%% / ALL CIVILIAN CHANNELS" % [Kit.s(pct)] if label == "TRANSMITTING" else "PUBLIC COPIES VERIFIED / POWERING DOWN" if sent else "READ ONLY / LOCAL RECORD", 32.0, 390.0)
	texture.needsUpdate = true


static func start_ambience():
	Dom.start_wind()


static func stop_ambience():
	Dom.stop_wind()


static func carrier():
	Dom.carrier_tone()


static func card(kicker = "", title = "", copy = ""):
	if title == null:
		title = ""
	Dom.ending_card(kicker, title, copy)


static func objective(text = ""):
	Dom.ending_objective(text)


static func lock(on):
	Inp.release_inputs()
	Plr.clear_move_target()
	St.set_cinematic_active(on)
	Dom.set_cine_bars(on)
	if not on:
		look_y = null
		Rig.set_cine_focus(null)
		Avatar.set_avatar_radio_pose(false)


static func walk_skip():
	if state != "walk" or St.is_paused:
		return
	finish_stage12_epilogue()


static func shot(x, z, height, dx, dy, dz, snap = false):
	if snap == null:
		snap = false
	look_y = height
	cam.x = dx
	cam.y = height + dy - Rig.camera.position.y
	cam.z = dz
	Rig.set_cine_focus(x, z, snap)


static func terminal_shot(snap = false):
	var half_fov = Kit.or_(Kit.g(Rig.view_cam, "fov"), 50.0) * PI / 360.0
	var _v1 = Kit.g(Rig.view_cam, "aspect")
	var d = maxf(10.0 / tan(half_fov), 16.0 / (tan(half_fov) * (_v1 if Kit.truthy(_v1) else 16.0 / 9.0)))
	shot(S12_ARCHIVE.x + 2.6, S12_ARCHIVE.z, 20.0, d, 0.0, 0.0, snap)


static func sunrise(k):
	k = clamp_(k)
	Stage12World.set_stage12_sunrise(k)
	for _e1 in [[Lighting.amb_light, "amb"], [Lighting.hemi_light, "hemi"], [Lighting.dir_light, "dir"]]:
		var light = _e1[0]
		var key = _e1[1]
		if light:
			light.intensity = Lighting.LIGHT_PRESETS.get("night")[key] + (Lighting.LIGHT_PRESETS.get("outdoor")[key] - Lighting.LIGHT_PRESETS.get("night")[key]) * k
	if bg_start:
		Rig.scene.background = Tex.mix_color(bg_start, new_dawn_color, k)
	if fog_start:
		Rig.scene.fog.color = Tex.mix_color(fog_start, new_dawn_color, k * 0.65)


static func enter(next):
	state = next
	t = 0.0
	visited.append(next)
	if next == "walk":
		lock(false)
		marker.visible = true
		paint("ARCHIVE AVAILABLE", 0.0)
		objective("THE LAST SIGNAL / Reach the amber marker at the vault terminal")
		for key in ["networkSafe", "civilianNorth", "civilianShelter", "archiveBeacon"]:
			hooks.say.call(key)
	elif next == "archive":
		lock(true)
		marker.visible = false
		objective()
		Rig.camera.position = Vector3(S12_ARCHIVE_STAND.x, Cfg.data.player.eyeHeight, S12_ARCHIVE_STAND.z)
		St.player.vy = 0.0
		St.player.onGround = true
		hooks.say.call("archiveFound")
		hooks.say.call("archiveChoice")
		shot(S12_ARCHIVE.x + 9.0, S12_ARCHIVE.z, 15.0, 52.0, 18.0, 58.0, true)
	elif next == "transmit":
		terminal_shot(true)
		paint("TRANSMITTING", 0.0)
	elif next == "dawn":
		sent = true
		progress = 1.0
		paint("ARCHIVE RELEASED", 1.0)
		hooks.say.call("archiveSent")
		hooks.say.call("finalGibran")
		shot(S12_ARCHIVE_STAND.x, S12_ARCHIVE_STAND.z, 14.0, 120.0, 75.0, 150.0, true)
	elif next == "title":
		Avatar.set_avatar_radio_pose(false)
		paint("TRANSMITTER OFFLINE", 1.0)
		card("JAKARTA / FIRST LIGHT", "THE SIGNAL IS OURS.", "The signal has returned.\nNow the city must learn to listen to itself.")
	elif next == "credits":
		credit_page = -1.0
		show_credits(0.0)
	elif next == "relay":
		card("CIVILIAN RECEIVER / ARCHIVE COPY CONFIRMED", "UNKNOWN RELAY", "SIGNAL ORIGIN: OUTSIDE JAVA\n\nThank you for playing.\nFor carrying the signal all the way home.")
		carrier()
	elif next == "fade":
		Dom.set_cine_fade(1.0, 0.0)


static func show_credits(page):
	if page == credit_page:
		return
	credit_page = page
	var groups = Kit.slice(MenuScene.MENU_CREDITS.get("groups"), page * 2.0, page * 2.0 + 2.0)
	card("DECOMMISSION DAY", "Sunday Afternoon Games" if page == 0.0 else "CREDITS", Kit.join(groups.map(func(g): return "%s\n%s" % [g.get("role"), g.get("name")]), "\n\n") + "\n\n" + MenuScene.MENU_CREDITS.get("footer"))


static func begin_stage12_epilogue(callbacks, wreck):
	reset_stage12_epilogue()
	hooks = callbacks
	Sfx.stop_music()
	completed = false
	visited = []
	bg_start = Rig.scene.get("background")
	fog_start = Rig.scene.get("fog").get("color")
	light_start = [Lighting.amb_light, Lighting.hemi_light, Lighting.dir_light].map(func(light): return Kit.g(light, "intensity"))
	new_dawn_color = Palette.PAL.amberDim
	Dom.set_epilogue_ui(true)
	lock(true)
	Dom.set_cine_fade(0.0, 0.0)
	enter("settle")
	var angle = atan2(wreck.x, wreck.z)
	shot(wreck.x, wreck.z, 24.0, sin(angle) * 260.0, 125.0, cos(angle) * 260.0, true)
	Dom.show_cutscene_skip(finish_stage12_epilogue)
	start_ambience()
	Dom.set_walk_skip(walk_skip)


static func update_stage12_epilogue(dt):
	if not hooks or completed:
		return
	t += maxf(0.0, dt)
	Dom.set_wind(0.25 if state == "relay" else 1.0)
	if state == "settle" and t >= cfg().get("settleSec") + cfg().get("dialogueDelaySec"):
		enter("walk")
	elif state == "walk":
		Avatar.set_avatar_radio_pose(false)
		if hooks.idle.call() and Kit.hypot(Rig.camera.position.x - S12_ARCHIVE_STAND.x, Rig.camera.position.z - S12_ARCHIVE_STAND.z) <= cfg().get("interactionRange", NAN):
			enter("archive")
	elif state == "archive":
		Avatar.set_avatar_radio_pose(true, -PI / 2.0, "consoleWork", clamp_(float(t) / cfg().get("transmitSec")))
		if hooks.idle.call():
			enter("transmit")
	elif state == "transmit":
		terminal_shot()
		progress = clamp_(float(t) / cfg().get("transmitSec"))
		paint("TRANSMITTING", progress)
		Avatar.set_avatar_radio_pose(true, -PI / 2.0, "consoleWork", progress)
		if progress >= 1.0:
			enter("dawn")
	elif state == "dawn":
		var k = clamp_(float(t) / cfg().get("sunriseSec"))
		sunrise(k)
		var motion = k
		shot(S12_ARCHIVE_STAND.x * (1.0 - motion * 0.7), S12_ARCHIVE_STAND.z, 14.0 + 100.0 * motion, 120.0 + 170.0 * motion, 75.0 + 70.0 * motion, 150.0 + 210.0 * motion)
		if k >= 1.0 and hooks.idle.call():
			enter("title")
	elif state == "title" and t >= cfg().get("titleSec", NAN):
		enter("credits")
	elif state == "credits":
		var page = floorf(float(t) / cfg().get("creditPageSec"))
		if page >= ceilf(MenuScene.MENU_CREDITS.get("groups").size() / 2.0):
			enter("relay")
		else:
			show_credits(page)
	elif state == "relay" and t >= cfg().get("relaySec", NAN):
		enter("fade")
	elif state == "fade":
		Dom.ending_card_alpha(1.0 - clamp_(float(t) / cfg().get("fadeSec")))
		if t >= cfg().get("fadeSec", NAN):
			finish_stage12_epilogue()


static func finish_stage12_epilogue():
	if not hooks or completed:
		return
	completed = true
	sent = true
	progress = 1.0
	sunrise(1.0)
	paint("TRANSMITTER OFFLINE", 1.0)
	marker.visible = false
	state = "done"
	var done = hooks.get("done")
	hooks = null
	cleanup()
	done.call()


static func cleanup():
	Dom.set_walk_skip(null)
	stop_ambience()
	Dom.hide_cutscene_skip()
	card()
	objective()
	Dom.set_epilogue_ui(false)
	Avatar.set_avatar_radio_pose(false)
	look_y = null
	Rig.set_cine_focus(null)
	Dom.set_cine_bars(false)
	St.set_cinematic_active(false)
	Dom.set_cine_fade(0.0, 0.0)


static func reset_stage12_epilogue():
	cleanup()
	hooks = null
	state = "idle"
	t = 0.0
	progress = 0.0
	sent = false
	if bg_start:
		Rig.scene.background = bg_start
	if fog_start:
		Rig.scene.fog.color = fog_start
	if light_start != null:
		for i in [Lighting.amb_light, Lighting.hemi_light, Lighting.dir_light].size():
			var light = [Lighting.amb_light, Lighting.hemi_light, Lighting.dir_light][i]
			if light and Kit.at(light_start, i) != null:
				light.intensity = light_start[i]
	light_start = null
	fog_start = light_start
	bg_start = fog_start
	Stage12World.set_stage12_sunrise(0.0)
	completed = false
	credit_page = -1.0
	visited = []
	last_paint = ""
	if marker:
		marker.visible = false
	paint("STANDBY", 0.0)


static func stage12_epilogue_camera():
	return cam if state != "idle" and state != "walk" and state != "done" else null


static func stage12_epilogue_look_y():
	return look_y


static func stage12_epilogue_debug():
	return {
		state = state, time = t, progress = progress, sent = sent, completed = completed,
		markerVisible = not (not Kit.g(marker, "visible")), creditPage = credit_page,
		visited = visited.duplicate(), terminal = S12_ARCHIVE, stand = S12_ARCHIVE_STAND,
	}
