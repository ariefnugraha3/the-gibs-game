class_name GameIntroScene
extends "res://src/game/engine/scene_hooks.gd"

# port dari src/scenes/campaign/cutscenes/intro.js

const Avatar = preload("res://src/game/rules/entities/avatar.gd")
const Cfg = preload("res://src/game/engine/cfg.gd")
const Decor = preload("res://src/game/rules/world/decor.gd")
const Dlg = preload("res://src/game/engine/dlg.gd")
const Dom = preload("res://src/game/engine/dom.gd")
const Facades = preload("res://src/game/engine/facades.gd")
const Fx = preload("res://src/game/engine/fx.gd")
const Geo = preload("res://src/game/engine/geo.gd")
const Grp = preload("res://src/game/engine/grp.gd")
const Helicopter = preload("res://src/game/rules/entities/helicopter.gd")
const Inp = preload("res://src/game/engine/inp.gd")
const Inst = preload("res://src/game/engine/inst.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Lamp = preload("res://src/game/engine/lamp.gd")
const Lighting = preload("res://src/game/engine/lighting.gd")
const Msh = preload("res://src/game/engine/msh.gd")
const Mtl = preload("res://src/game/engine/mtl.gd")
const Palette = preload("res://src/game/engine/palette_.gd")
const PauseMenu = preload("res://src/game/engine/pause_menu.gd")
const Rig = preload("res://src/game/engine/rig.gd")
const SceneMan = preload("res://src/game/rules/core/scene_man.gd")
const Sfx = preload("res://src/game/engine/sfx.gd")
const Sky_ = preload("res://src/game/engine/sky_.gd")
const St = preload("res://src/game/rules/core/st.gd")
const Stages = preload("res://src/game/engine/stages.gd")
const Tex = preload("res://src/game/engine/tex.gd")
const Transition = preload("res://src/game/rules/scenes/campaign/utility/transition.gd")

const IX := 0.0
const IZ := 0.0
const ROOF_Y := 0.0
const HALF_X := 168.0
const HALF_Z := 150.0
const BRIEF_Y := 64.0
const CITY_GROUND := -520.0
const CITY_FILL := 2550.0
const CITY_PLANE := 6600.0
const FOG_HEX := 0x2c3742
const MOON_AZ := 212.0
const MOON_EL := 3.4
const MOON_DIST := 2650.0
const SKY_RADIUS := 2900.0
const CAM_SETTLE := 3.6
const FADE_IN_SEC := 1.1
const FADE_OUT_SEC := 0.9
const FADE_BACK_SEC := 0.7
const RB_R := 220.0

static var LAND = null
static var DOOR = null
static var HELI_YAW = null
static var BRIEF_START = null
static var CABIN_EXIT = null
static var ROOF_EXIT = null
static var DOOR_APPROACH = null
static var INTRO_DIALOGUE = null
static var built = null
static var roof = null
static var intro_sky = null
static var saved_fog = null
static var heli = null
static var heli_snd = null
static var step_t = null
static var cine = null
static var eye_h = null
static var dialogue_shown_text = null
static var dialogue_on = null
static var cam_off = null
static var cam_target = null
static var GAMEPLAY_AZ = null
static var GAMEPLAY_DIST = null
static var INTRO_SHOT = null
static var RB = null
static var LM_MONAS = null
static var LM_GBK = null
static var SUDIRMAN = null
static var THAMRIN = null
static var TOLL = null
static var MAIN_ROADS = null
static var SEMANGGI = null
static var SCHOOL = null
static var city_stats = null
static var tree_reach = null
static var house_reach = null
static var moon_mesh = null
static var intro_scene = null


static func _boot():
	LAND = at(-8.0, 40.0)
	DOOR = at(-90.0, -HALF_Z + 40.0)
	HELI_YAW = atan2(DOOR.x - LAND.x, DOOR.z - LAND.z)
	BRIEF_START = local_point(0.0, -620.0)
	CABIN_EXIT = local_point(5.8, 1.5)
	ROOF_EXIT = local_point(16.0, 3.5)
	DOOR_APPROACH = {x = DOOR.x, z = DOOR.z + 10.0}
	INTRO_DIALOGUE = ""
	built = false
	roof = null
	intro_sky = null
	saved_fog = null
	heli = null
	heli_snd = null
	step_t = 0.0
	cine = null
	eye_h = 11.4
	dialogue_shown_text = ""
	dialogue_on = false
	cam_off = {x = -70.7, y = 116.0, z = 70.7}
	cam_target = {x = -70.7, y = 116.0, z = 70.7, near = 240.0, far = 2050.0}
	GAMEPLAY_AZ = fmod(atan2(Rig.CAM_OFF_DEFAULT.x, Rig.CAM_OFF_DEFAULT.z) * 180.0 / PI + 360.0, 360.0)
	GAMEPLAY_DIST = Kit.hypot(Rig.CAM_OFF_DEFAULT.x, Rig.CAM_OFF_DEFAULT.z)
	INTRO_SHOT = {
		frontRight = heli_shot(70.0, 92.0, 42.0, 240.0, 2050.0),
		right = heli_shot(96.0, 0.0, 34.0, 220.0, 1850.0),
		front = heli_shot(0.0, 112.0, 45.0, 230.0, 1950.0),
		door = [GAMEPLAY_AZ, GAMEPLAY_DIST, Rig.CAM_OFF_DEFAULT.y, 230.0, 1800.0],
	}
	RB = {x = IX, z = IZ + 470.0}
	LM_MONAS = {x = IX + 700.0, z = IZ - 500.0, r = 330.0}
	LM_GBK = {x = IX - 900.0, z = IZ + 700.0, r = 360.0}
	SUDIRMAN = {x0 = -1450.0, z0 = 1500.0, x1 = 0.0, z1 = 470.0, w = 96.0}
	THAMRIN = {x0 = 0.0, z0 = 470.0, x1 = 507.0, z1 = -232.0, w = 96.0}
	TOLL = {x0 = -1228.0, z0 = -492.0, x1 = 392.0, z1 = 1789.0, w = 118.0}
	MAIN_ROADS = [SUDIRMAN, THAMRIN, TOLL]
	SEMANGGI = {x = -360.0, z = 730.0, r = 178.0}
	SCHOOL = {x = 476.0, z = 67.0}
	city_stats = null
	tree_reach = 0.0
	house_reach = 0.0
	moon_mesh = null
	intro_scene = GameIntroScene.new()


func _init():
	_hk = {id = true, lights_key = true, cam_offset = true, enter = true, exit = true, restart_scene = true, cheat_skip_to_stage = true, update_mode = true, player_collide = true, ground_height = true, bullet_blocked = true, grenade_collide = true, robot_ai = true, clamp_robot = true, clamp_drop_pos = true, hud_status = true, radar_landmarks = true}


static func at(dx, dz):
	return {x = IX + dx, z = IZ + dz}


static func local_point(lx, lz):
	return {x = LAND.x + lx * cos(HELI_YAW) + lz * sin(HELI_YAW), z = LAND.z - lx * sin(HELI_YAW) + lz * cos(HELI_YAW)}


static func get_intro_dialogue():
	INTRO_DIALOGUE = Dlg.dialogue_text("campaign.intro.briefing")
	return INTRO_DIALOGUE


static func render_dialogue(chars):
	var text = get_intro_dialogue()
	var n = maxf(0.0, minf(text.length(), Kit.i32(chars)))
	dialogue_shown_text = Kit.substr(text, 0.0, n)
	Dom.set_intro_dialogue(dialogue_shown_text, n < text.length())
	if cine != null:
		cine.dialogueChars = n


static func show_dialogue(on):
	dialogue_on = not (not on)
	Dom.show_intro_dialogue(not (not on))


static func lerp_(a, b, k):
	return a + (b - a) * k


static func smooth(k):
	return k * k * (3.0 - 2.0 * k)


static func set_shot_cam(az_deg, dist, height, fog_near, fog_far):
	var a = az_deg * PI / 180.0
	cam_target.x = sin(a) * dist
	cam_target.z = cos(a) * dist
	cam_target.y = height
	if fog_near != null:
		cam_target.near = fog_near
		cam_target.far = fog_far


static func settle_cam(dt, snap):
	var k = 1.0 if snap else 1.0 - exp(-CAM_SETTLE * dt)
	cam_off.x += (cam_target.x - cam_off.x) * k
	cam_off.y += (cam_target.y - cam_off.y) * k
	cam_off.z += (cam_target.z - cam_off.z) * k
	if Rig.scene and Rig.scene.get("fog"):
		Rig.scene.fog.near += (cam_target.get("near") - Rig.scene.get("fog").get("near")) * k
		Rig.scene.fog.far += (cam_target.get("far") - Rig.scene.get("fog").get("far")) * k


static func shot_cam(a, b, k):
	set_shot_cam(lerp_(a[0], b[0], k), lerp_(a[1], b[1], k), lerp_(a[2], b[2], k), lerp_(a[3], b[3], k), lerp_(a[4], b[4], k))


static func heli_shot(lx, lz, height, fog_near = 220.0, fog_far = 1900.0):
	var wx = lx * cos(HELI_YAW) + lz * sin(HELI_YAW)
	var wz = -lx * sin(HELI_YAW) + lz * cos(HELI_YAW)
	return [atan2(wx, wz) * 180.0 / PI, Kit.hypot(wx, wz), height, fog_near, fog_far]


static func build_roof():
	var g = Grp.new()
	var concrete = Mtl.lambert({color = Palette.PAL.concrete})
	var panel = Mtl.lambert({color = Palette.PAL.panel})
	var steel = Mtl.lambert({color = Palette.PAL.steel})
	var ink = Mtl.lambert({color = Palette.PAL.ink})
	var wood = Mtl.lambert({color = Palette.PAL.wood})
	var gun = Mtl.lambert({color = Palette.PAL.gunmetal})
	var amber_glow = Mtl.basic({color = Palette.PAL.amber, toneMapped = false})
	var mk = func(geo, mat, x, y, z, rx = null, ry = null, rz = null):
		var m = Msh.new(geo, mat)
		m.position = Vector3(x, y, z)
		if rx:
			m.rotation.x = rx
		if ry:
			m.rotation.y = ry
		if rz:
			m.rotation.z = rz
		m.cast_shadow = true
		m.receive_shadow = true
		g.add(m)
		return m
	var _fn1 = func(c = null, w = null, h = null):
		c.fillStyle = "#3b3833"
		c.fillRect.call(0.0, 0.0, w, h)
		Tex.speckle(c, w, h, ["#332f2a", "#454039", "#2b2824", "#4d473e"], 300.0, 1.0, 4.0)
		c.strokeStyle = "rgba(20,18,15,0.5)"
		c.lineWidth = 2.0
		for i in range(1, 6):
			c.beginPath.call()
			c.move_to(i * w / 6.0, 0.0)
			c.line_to(i * w / 6.0, h)
			c.stroke.call()
	var deck_tex = Tex.make_texture(128.0, 128.0, _fn1, 10.0, 10.0)
	var deck = Msh.new(Geo.plane(HALF_X * 2.0, HALF_Z * 2.0), Mtl.lambert({map = deck_tex}))
	deck.rotation.x = -PI / 2.0
	deck.position = Vector3(IX, ROOF_Y + 0.02, IZ)
	deck.receive_shadow = true
	g.add(deck)
	var par_h = 6.0
	var par_t = 4.0
	mk.call(Geo.box(HALF_X * 2.0 + par_t, par_h, par_t), concrete, IX, par_h / 2.0, IZ - HALF_Z)
	mk.call(Geo.box(HALF_X * 2.0 + par_t, par_h, par_t), concrete, IX, par_h / 2.0, IZ + HALF_Z)
	mk.call(Geo.box(par_t, par_h, HALF_Z * 2.0 + par_t), concrete, IX - HALF_X, par_h / 2.0, IZ)
	mk.call(Geo.box(par_t, par_h, HALF_Z * 2.0 + par_t), concrete, IX + HALF_X, par_h / 2.0, IZ)
	var bw = 38.0
	var bh = 25.0
	var bd = 28.0
	var bx = DOOR.x
	var bz = IZ - HALF_Z + bd / 2.0 + 6.0
	mk.call(Geo.box(bw, bh, bd), panel, bx, bh / 2.0, bz)
	mk.call(Geo.box(bw + 5.0, 3.0, bd + 5.0), gun, bx, bh + 1.5, bz)
	var dfw = 8.0
	var dfh = 16.5
	var door_z = bz + bd / 2.0 + 0.4
	mk.call(Geo.box(dfw + 4.0, dfh + 3.0, 1.2), steel, DOOR.x, dfh / 2.0, door_z)
	mk.call(Geo.box(dfw, dfh, 1.0), ink, DOOR.x, dfh / 2.0, door_z + 0.6)
	mk.call(Geo.box(6.0, 1.6, 1.6), amber_glow, DOOR.x, dfh + 3.0, door_z + 0.5)
	var door_light = Lamp.new(Palette.PAL.amber, 0.8, 110.0, 2.0)
	door_light.position = Vector3(DOOR.x, dfh + 4.0, door_z + 6.0)
	g.add(door_light)
	Lighting.register_stage_light("campaign-intro", door_light)
	var tk = at(110.0, -96.0)
	var tr_ = 12.0
	var tbody = 18.0
	var tleg = 22.0
	for _e1 in [[-1.0, -1.0], [1.0, -1.0], [-1.0, 1.0], [1.0, 1.0]]:
		var lx = _e1[0]
		var lz = _e1[1]
		mk.call(Geo.box(2.4, tleg, 2.4), steel, tk.x + lx * 8.0, tleg / 2.0, tk.z + lz * 8.0)
	mk.call(Geo.cylinder(tr_, tr_, tbody, 16.0), wood, tk.x, tleg + tbody / 2.0, tk.z)
	mk.call(Geo.cylinder(tr_ + 0.8, tr_ + 0.8, 1.6, 16.0), steel, tk.x, tleg + 4.0, tk.z)
	mk.call(Geo.cylinder(tr_ + 0.8, tr_ + 0.8, 1.6, 16.0), steel, tk.x, tleg + tbody - 4.0, tk.z)
	mk.call(Geo.cone(tr_ + 1.5, 9.0, 16.0), wood, tk.x, tleg + tbody + 4.5, tk.z)
	var hvac = func(hx, hz, w, d):
		mk.call(Geo.box(w, 11.0, d), steel, hx, 5.5, hz)
		mk.call(Geo.box(w - 5.0, 2.4, d - 5.0), gun, hx, 11.0, hz)
		mk.call(Geo.circle(minf(w, d) * 0.32, 12.0), ink, hx, 12.3, hz, -PI / 2.0, 0.0, 0.0)
	hvac.call(IX + 100.0, IZ + 66.0, 24.0, 20.0)
	hvac.call(IX - 60.0, IZ + 100.0, 18.0, 18.0)
	mk.call(Geo.cylinder(3.0, 3.0, 13.0, 10.0), gun, IX + 124.0, 6.5, IZ - 30.0)
	mk.call(Geo.cylinder(2.5, 2.5, 10.0, 10.0), gun, IX - 122.0, 5.0, IZ + 20.0)
	var pipe = Geo.cylinder(1.5, 1.5, 90.0, 8.0)
	pipe.rotate_z(PI / 2.0)
	mk.call(pipe, steel, IX - 10.0, 2.0, IZ - 30.0)
	Rig.scene.add(g)
	return g


static func seg_len(s):
	return Kit.hypot(s.get("x1") - s.get("x0"), s.get("z1") - s.get("z0"))


static func dist_seg(px, pz, s):
	var dx = s.get("x1") - s.get("x0")
	var dz = s.get("z1") - s.get("z0")
	var l2 = dx * dx + dz * dz
	var t = float((px - s.get("x0")) * dx + (pz - s.get("z0")) * dz) / l2 if l2 else 0.0
	t = maxf(0.0, minf(1.0, t))
	return Kit.hypot(px - (s.get("x0") + dx * t), pz - (s.get("z0") + dz * t))


static func dist_main_road(px, pz):
	return Kit.min_of(MAIN_ROADS.map(func(s): return dist_seg(px, pz, s) - s.w / 2.0))


static func inst_boxes(parent, list, mat):
	if not Kit.len_of(list):
		return null
	var inst = Inst.new(Geo.box(1.0, 1.0, 1.0), mat, Kit.len_of(list))
	var _m = Transform3D()
	var _q = Quaternion()
	var _e = Vector3()
	var _p = Vector3()
	var _s = Vector3()
	var _c = Color.WHITE
	for i in list.size():
		var b = list[i]
		_e = Vector3(0.0, Kit.or_(b.get("ry"), 0.0), 0.0)
		_p = Vector3(b.x, b.y, b.z)
		_q = Kit.euler_quat(_e)
		_s = Vector3(b.get("sx"), b.get("sy"), b.get("sz"))
		_m = Kit.compose(_p, _q, _s)
		inst.set_matrix_at(i, _m)
		if Kit.g(b, "color") != null:
			_c = Kit.hex(b.get("color"))
			inst.set_color_at(i, _c)
	if Kit.g(inst, "instance_color"):
		inst.instance_color.needsUpdate = true
	if Kit.g(inst, "instance_matrix"):
		inst.instance_matrix.needsUpdate = true
	inst.frustum_culled = false
	parent.add(inst)
	return inst


static func make_jkt_lit_tex():
	var sy = 16.0
	var sx = 13.0
	var ww = 9.0
	var wh = 10.0
	var _fn1 = func(g = null, w = null, h = null):
		g.fillStyle = "#000000"
		g.fillRect.call(0.0, 0.0, w, h)
		var y = 8.0
		while y < h - 8.0:
			var x = 6.0
			while x < w - 6.0:
				var r = Kit.rnd()
				if r < 0.3:
					g.fillStyle = "#ffcf92" if r < 0.16 else "#f2e4c0" if r < 0.24 else "#c6d4e2"
					g.fillRect.call(x, y, ww, wh)
				x += sx
			y += sy
	return Tex.make_texture(256.0, 512.0, _fn1)


static func build_city(parent):
	var col = {red = [], white = [], lamp = [], pole = []}
	var _fn1 = func(c = null, w = null, h = null):
		c.fillStyle = "#14161b"
		c.fillRect.call(0.0, 0.0, w, h)
		Tex.speckle(c, w, h, ["#1a1c21", "#101115", "#191a1e", "#1e2026"], 170.0, 1.0, 4.0)
		for i in 150:
			c.fillStyle = "rgba(255,188,116,0.5)" if Kit.rnd() < 0.72 else "rgba(208,218,232,0.32)"
			var s = 1.0 + Kit.rnd() * 1.7
			c.fillRect.call(Kit.rnd() * w, Kit.rnd() * h, s, s)
		c.strokeStyle = "rgba(255,200,140,0.08)"
		c.lineWidth = 2.0
		for i in range(1, 4):
			c.beginPath.call()
			c.move_to(i * w / 4.0, 0.0)
			c.line_to(i * w / 4.0, h)
			c.move_to(0.0, i * h / 4.0)
			c.line_to(w, i * h / 4.0)
			c.stroke.call()
	var city_tex = Tex.make_texture(256.0, 256.0, _fn1, 24.0, 24.0)
	var ground = Msh.new(Geo.plane(CITY_PLANE, CITY_PLANE), Mtl.lambert({map = city_tex}))
	ground.rotation.x = -PI / 2.0
	ground.position = Vector3(IX, CITY_GROUND, IZ)
	ground.receive_shadow = true
	parent.add(ground)
	var river = Msh.new(Geo.plane(CITY_PLANE, 900.0), Mtl.lambert({color = 0x2c3a42}))
	river.rotation.x = -PI / 2.0
	river.position = Vector3(IX, CITY_GROUND + 1.0, IZ - 1850.0)
	parent.add(river)
	var facade_tex = Facades.make_facade_tex()
	var lit_tex = Facades.make_lit_tex()
	var hero_mat = Mtl.lambert({color = 0x2b2f37, map = facade_tex, emissive = 0xff9a4a, emissiveMap = lit_tex, emissiveIntensity = 0.3})
	var hero_tier = func(w, d, y0, y1):
		var m = Msh.new(Geo.box(w, y1 - y0, d), hero_mat)
		m.position = Vector3(IX, (y0 + y1) / 2.0, IZ)
		m.cast_shadow = true
		m.receive_shadow = true
		parent.add(m)
	hero_tier.call(HALF_X * 2.0 + 70.0, HALF_Z * 2.0 + 70.0, CITY_GROUND, -210.0)
	hero_tier.call(HALF_X * 2.0 + 8.0, HALF_Z * 2.0 + 8.0, -210.0, -4.0)
	build_roads(parent, col)
	build_semanggi(parent, col)
	build_roundabout(parent, col)
	build_landmarks(parent, col)
	var grass_mat = Mtl.lambert({color = 0x2c4a24})
	var park = func(px, pz, r):
		var m = Msh.new(Geo.circle(r, 22.0), grass_mat)
		m.rotation.x = -PI / 2.0
		m.position = Vector3(IX + px, CITY_GROUND + 0.6, IZ + pz)
		m.receive_shadow = true
		parent.add(m)
	park.call(-760.0, 280.0, 155.0)
	park.call(980.0, -260.0, 130.0)
	park.call(-400.0, -880.0, 120.0)
	park.call(900.0, 600.0, 165.0)
	park.call(220.0, 1180.0, 140.0)
	var tower_mat = Mtl.lambert({
		color = 0xffffff, map = facade_tex, emissive = 0xffffff, emissiveMap = make_jkt_lit_tex(),
		emissiveIntensity = 0.8,
	})
	var list = []
	var crowns = []
	var crown_colors = [0xffb35c, 0xcfd8e4, Palette.PAL.tech]
	var cell = 150.0
	var gx = -CITY_FILL
	while gx <= CITY_FILL:
		var gz = -CITY_FILL
		var _go1 = false
		while true:
			if _go1:
				gz += cell
			_go1 = true
			if not (gz <= CITY_FILL):
				break
			if absf(gx) < HALF_X + 120.0 and absf(gz) < HALF_Z + 120.0:
				continue
			if Kit.hypot(gx, gz - (RB.z - IZ)) < RB_R + 40.0:
				continue
			if absf(gx - (LM_MONAS.x - IX)) < 400.0 and absf(gz - (LM_MONAS.z - IZ)) < 400.0:
				continue
			if Kit.hypot(gx - (LM_GBK.x - IX), gz - (LM_GBK.z - IZ)) < LM_GBK.r + 40.0:
				continue
			if Kit.hypot(gx - SEMANGGI.x, gz - SEMANGGI.z) < SEMANGGI.r + 70.0:
				continue
			if Kit.hypot(gx - SCHOOL.x, gz - SCHOOL.z) < 170.0:
				continue
			if dist_main_road(gx, gz) < 42.0:
				continue
			var canyon = minf(dist_seg(gx, gz, SUDIRMAN), dist_seg(gx, gz, THAMRIN)) < 300.0
			var outer = maxf(absf(gx), absf(gz)) > 1700.0
			if Kit.rnd() > (0.5 if canyon else 0.06 if outer else 0.14):
				continue
			var jx = (Kit.rnd() - 0.5) * 36.0
			var jz = (Kit.rnd() - 0.5) * 36.0
			var w = null
			var d = null
			var h = null
			if canyon:
				w = 36.0 + Kit.rnd() * 30.0
				d = 36.0 + Kit.rnd() * 30.0
				h = 240.0 + Kit.rnd() * 320.0
				if Kit.rnd() < 0.12:
					h = 560.0 + Kit.rnd() * 120.0
			else:
				w = 44.0 + Kit.rnd() * 46.0
				d = 44.0 + Kit.rnd() * 46.0
				h = 60.0 + Kit.rnd() * 140.0
			var ry = (Kit.rnd() - 0.5) * 0.25
			list.append({
				x = IX + gx + jx, z = IZ + gz + jz, w = w, d = d, h = h, ry = ry, rz = 0.0,
				color = Facades.CITY_PALETTE[Kit.i32(Kit.rnd() * Facades.CITY_PALETTE.size())],
			})
			if h > 280.0:
				crowns.append({
					x = IX + gx + jx, y = h + 2.0, z = IZ + gz + jz, sx = w * 0.85, sy = 4.0, sz = d * 0.85, ry = ry,
					color = crown_colors[Kit.i32(Kit.rnd() * crown_colors.size())],
				})
		gx += cell
	var city_g = Grp.new()
	city_g.position.y = CITY_GROUND
	parent.add(city_g)
	Facades.fill_building_instances(city_g, list, tower_mat)
	inst_boxes(city_g, crowns, Mtl.basic({color = 0xffffff, toneMapped = false}))
	var n_houses = build_kampung(parent)
	var n_ruko = build_ruko_rows(parent)
	build_school(parent)
	inst_boxes(parent, col.get("pole"), Mtl.lambert({color = 0x2c3036}))
	inst_boxes(parent, col.get("lamp"), Mtl.basic({color = 0xffe2ae, toneMapped = false}))
	inst_boxes(parent, col.get("red"), Mtl.basic({color = 0xe8442e, toneMapped = false}))
	inst_boxes(parent, col.get("white"), Mtl.basic({color = 0xfff1cf, toneMapped = false}))
	build_trees(parent)
	city_stats = {
		roads = MAIN_ROADS.size(), towers = list.size(), crowns = crowns.size(), houses = n_houses,
		rukos = n_ruko, carDots = Kit.len_of(col.get("red")) + Kit.len_of(col.get("white")),
		lampHeads = Kit.len_of(col.get("lamp")), fill = CITY_FILL, plane = CITY_PLANE,
		reach = maxf(maxf(tree_reach, house_reach), list.reduce(func(m, b): return maxf(maxf(m, absf(b.x - IX)), absf(b.z - IZ)), 0.0)),
	}


static func build_roundabout(parent, col):
	var y = CITY_GROUND
	var asphalt = Mtl.lambert({color = 0x23262c})
	var grass = Mtl.lambert({color = 0x2f5227})
	var water = Mtl.lambert({color = 0x2f5a66, emissive = 0x14343c, emissiveIntensity = 0.45})
	var stone = Mtl.lambert({color = 0x8f8b80})
	var monu = Mtl.lambert({color = 0xb7a98a, emissive = 0x2a2214, emissiveIntensity = 0.35})
	var flat = func(geo, mat, dy):
		var m = Msh.new(geo, mat)
		m.rotation.x = -PI / 2.0
		m.position = Vector3(RB.x, y + dy, RB.z)
		m.receive_shadow = true
		parent.add(m)
	flat.call(Geo.ring(120.0, 210.0, 44.0), asphalt, 2.0)
	flat.call(Geo.circle(118.0, 36.0), grass, 2.6)
	flat.call(Geo.circle(86.0, 36.0), water, 3.2)
	var ped = Msh.new(Geo.cylinder(9.0, 12.0, 12.0, 14.0), stone)
	ped.position = Vector3(RB.x, y + 9.0, RB.z)
	ped.cast_shadow = true
	parent.add(ped)
	var spire = Msh.new(Geo.cylinder(2.6, 3.4, 36.0, 10.0), monu)
	spire.position = Vector3(RB.x, y + 33.0, RB.z)
	spire.cast_shadow = true
	parent.add(spire)
	for s in [-1.0, 1.0]:
		var fig = Msh.new(Geo.box(3.0, 12.0, 1.5), monu)
		fig.position = Vector3(RB.x + s * 2.8, y + 57.0, RB.z)
		fig.rotation.z = s * 0.12
		parent.add(fig)
	var jet_mat = Mtl.basic({color = 0xcfe2ea, toneMapped = false})
	for i in 6:
		var a = i / 6.0 * PI * 2.0
		var jet = Msh.new(Geo.cone(2.2, 11.0, 8.0), jet_mat)
		jet.position = Vector3(RB.x + cos(a) * 42.0, y + 8.5, RB.z + sin(a) * 42.0)
		parent.add(jet)
	for i in 12:
		var a = i / 12.0 * PI * 2.0
		var x = RB.x + cos(a) * 222.0
		var z = RB.z + sin(a) * 222.0
		col.get("pole").append({x = x, y = y + 12.0, z = z, sx = 1.3, sy = 24.0, sz = 1.3})
		col.get("lamp").append({x = x, y = y + 25.0, z = z, sx = 2.6, sy = 1.5, sz = 2.6})
	for i in 16:
		var a = Kit.rnd() * PI * 2.0
		var r = 128.0 + Kit.rnd() * 74.0
		(col.get("red") if fmod(i, 2.0) else col.get("white")).append({x = RB.x + cos(a) * r, y = y + 2.4, z = RB.z + sin(a) * r, sx = 2.8, sy = 1.4, sz = 2.8})


static func build_landmarks(parent, col):
	var y = CITY_GROUND
	var grass = Mtl.lambert({color = 0x2c4a24})
	var marble = Mtl.lambert({color = Palette.PAL.white, emissive = 0x8a8474, emissiveIntensity = 0.5})
	var stone = Mtl.lambert({color = 0x8f8b80})
	var flame = Mtl.lambert({color = 0xd8a437, emissive = 0x8a5a14, emissiveIntensity = 0.85})
	if true:
		var mx = LM_MONAS.x
		var mz = LM_MONAS.z
		var park = Msh.new(Geo.plane(600.0, 600.0), grass)
		park.rotation.x = -PI / 2.0
		park.position = Vector3(mx, y + 0.6, mz)
		park.receive_shadow = true
		parent.add(park)
		var put = func(geo, mat, py):
			var m = Msh.new(geo, mat)
			m.position = Vector3(mx, py, mz)
			m.cast_shadow = true
			parent.add(m)
		put.call(Geo.box(120.0, 18.0, 120.0), stone, y + 9.0)
		put.call(Geo.box(64.0, 14.0, 64.0), marble, y + 25.0)
		put.call(Geo.cylinder(6.5, 10.5, 250.0, 8.0), marble, y + 157.0)
		put.call(Geo.cylinder(11.0, 8.0, 8.0, 8.0), marble, y + 285.0)
		put.call(Geo.cone(7.0, 16.0, 8.0), flame, y + 296.0)
		var ring_mat = Mtl.lambert({color = 0x21242b})
		var mk_ring = func(w_, h_, ox, oz):
			var m = Msh.new(Geo.plane(w_, h_), ring_mat)
			m.rotation.x = -PI / 2.0
			m.position = Vector3(mx + ox, y + 1.2, mz + oz)
			parent.add(m)
		mk_ring.call(760.0, 34.0, 0.0, -350.0)
		mk_ring.call(760.0, 34.0, 0.0, 350.0)
		mk_ring.call(34.0, 760.0, -350.0, 0.0)
		mk_ring.call(34.0, 760.0, 350.0, 0.0)
		for i in 10:
			var side = Kit.i32(Kit.rnd() * 4.0)
			var t = (Kit.rnd() - 0.5) * 660.0
			var ox = t if side == 0.0 or side == 1.0 else -350.0 if side == 2.0 else 350.0
			var oz = -350.0 if side == 0.0 else 350.0 if side == 1.0 else t
			(col.get("red") if fmod(i, 2.0) else col.get("white")).append({x = mx + ox, y = y + 2.4, z = mz + oz, sx = 2.8, sy = 1.4, sz = 2.8})
	if true:
		var g = Grp.new()
		g.position = Vector3(LM_GBK.x, y, LM_GBK.z)
		g.scale.x = 1.35
		var add = func(m):
			g.add(m)
			return m
		var bowl = add.call(Msh.new(Geo.cylinder(215.0, 250.0, 62.0, 28.0, 1.0, true), Mtl.lambert({color = 0x9a958a, side = Mtl.DOUBLE_SIDE})))
		bowl.position.y = 31.0
		bowl.cast_shadow = true
		var rim = add.call(Msh.new(Geo.cylinder(224.0, 224.0, 7.0, 28.0, 1.0, true), Mtl.lambert({color = 0x71757d, side = Mtl.DOUBLE_SIDE})))
		rim.position.y = 64.0
		var track = add.call(Msh.new(Geo.circle(190.0, 28.0), Mtl.lambert({color = 0x7a4a3a})))
		track.rotation.x = -PI / 2.0
		track.position.y = 1.2
		var field = add.call(Msh.new(Geo.circle(140.0, 24.0), Mtl.lambert({color = 0x2f6b2a})))
		field.rotation.x = -PI / 2.0
		field.position.y = 1.8
		var lamp_mat = Mtl.basic({color = 0xcfd8e4, toneMapped = false})
		for _e1 in [[-1.0, -1.0], [1.0, -1.0], [-1.0, 1.0], [1.0, 1.0]]:
			var sx = _e1[0]
			var sz = _e1[1]
			var pole = add.call(Msh.new(Geo.cylinder(2.4, 3.2, 110.0, 6.0), stone))
			pole.position = Vector3(sx * 235.0, 55.0, sz * 200.0)
			var head = add.call(Msh.new(Geo.box(26.0, 10.0, 3.0), lamp_mat))
			head.position = Vector3(sx * 235.0, 116.0, sz * 200.0)
		parent.add(g)


static func build_trees(parent):
	var n = 430.0
	tree_reach = 0.0
	var field = Tex.tree_field(parent)
	var spot_ok = func(dx, dz):
		if absf(dx) < HALF_X + 120.0 and absf(dz) < HALF_Z + 120.0:
			return false
		if Kit.hypot(dx, dz - (RB.z - IZ)) < 128.0:
			return false
		if absf(dx - (LM_MONAS.x - IX)) < 300.0 and absf(dz - (LM_MONAS.z - IZ)) < 300.0:
			return false
		if Kit.hypot(dx - (LM_GBK.x - IX), dz - (LM_GBK.z - IZ)) < LM_GBK.r:
			return false
		if Kit.hypot(dx - SEMANGGI.x, dz - SEMANGGI.z) < SEMANGGI.r + 16.0:
			return false
		if Kit.hypot(dx - SCHOOL.x, dz - SCHOOL.z) < 90.0:
			return false
		if dist_main_road(dx, dz) < 8.0:
			return false
		return true
	for i in Kit.count(n):
		var dx = 0.0
		var dz = 0.0
		for t in 8:
			if t < 4.0 and fmod(i, 2.0) == 0.0:
				var s = MAIN_ROADS[Kit.i32(Kit.rnd() * MAIN_ROADS.size())]
				var len_ = seg_len(s)
				var ddx = float(s.get("x1") - s.get("x0")) / len_
				var ddz = float(s.get("z1") - s.get("z0")) / len_
				var d = Kit.rnd() * len_
				var side = -1.0 if Kit.rnd() < 0.5 else 1.0
				var off = side * (s.w / 2.0 + 12.0 + Kit.rnd() * 14.0)
				dx = s.get("x0") + ddx * d - ddz * off
				dz = s.get("z0") + ddz * d + ddx * off
			else:
				dx = (Kit.rnd() - 0.5) * 2.0 * CITY_FILL
				dz = (Kit.rnd() - 0.5) * 2.0 * CITY_FILL
			if spot_ok.call(dx, dz):
				break
		tree_reach = maxf(maxf(tree_reach, absf(dx)), absf(dz))
		var sc = 8.0 + Kit.rnd() * 11.0
		field.sow.call("far", IX + dx, CITY_GROUND, IZ + dz, sc / 19.0, sc / 19.0, sc / 19.0, i, i)
	field.flush.call()


static func build_roads(parent, col):
	var median_mat = Mtl.lambert({color = 0x24381e})
	for s in MAIN_ROADS:
		var len_ = seg_len(s)
		var _fn1 = func(c = null, w = null, h = null):
			c.fillStyle = "#20232a"
			c.fillRect.call(0.0, 0.0, w, h)
			Tex.speckle(c, w, h, ["#181b21", "#262a32", "#141619"], 90.0, 1.0, 3.0)
			c.fillStyle = "rgba(214,208,190,0.30)"
			c.fillRect.call(4.0, 0.0, 3.0, h)
			c.fillRect.call(w - 7.0, 0.0, 3.0, h)
			c.fillStyle = "rgba(214,208,190,0.16)"
			for lx in [22.0, 38.0, 54.0, 74.0, 90.0, 106.0]:
				var y = 0.0
				while y < h:
					c.fillRect.call(lx, y, 2.0, 12.0)
					y += 26.0
		var tex = Tex.make_texture(128.0, 256.0, _fn1, 1.0, maxf(2.0, floorf(len_ / 300.0 + 0.5)))
		var g = Grp.new()
		g.position = Vector3(IX + (s.get("x0") + s.get("x1")) / 2.0, CITY_GROUND + 1.4, IZ + (s.get("z0") + s.get("z1")) / 2.0)
		g.rotation.y = atan2(s.get("x1") - s.get("x0"), s.get("z1") - s.get("z0"))
		var m = Msh.new(Geo.plane(s.w, len_), Mtl.lambert({map = tex}))
		m.rotation.x = -PI / 2.0
		m.receive_shadow = true
		g.add(m)
		var med = Msh.new(Geo.plane(7.0, len_), median_mat)
		med.rotation.x = -PI / 2.0
		med.position.y = 0.25
		g.add(med)
		parent.add(g)
		dress_road(col, s)


static func dress_road(col, s):
	var len_ = seg_len(s)
	var dx = float(s.get("x1") - s.get("x0")) / len_
	var dz = float(s.get("z1") - s.get("z0")) / len_
	var px = -dz
	var pz = dx
	var d = 45.0
	while d < len_ - 30.0:
		for side in [-1.0, 1.0]:
			var off = side * (s.w / 2.0 + 7.0)
			var x = IX + s.get("x0") + dx * d + px * off
			var z = IZ + s.get("z0") + dz * d + pz * off
			col.get("pole").append({x = x, y = CITY_GROUND + 16.0, z = z, sx = 1.4, sy = 32.0, sz = 1.4})
			col.get("lamp").append({x = x, y = CITY_GROUND + 33.0, z = z, sx = 3.0, sy = 1.6, sz = 3.0})
		d += 115.0
	var cars_per_side = floorf(len_ / 26.0)
	for i in Kit.count(cars_per_side):
		for _e1 in [[col.get("red"), -1.0], [col.get("white"), 1.0]]:
			var list_arr = _e1[0]
			var side = _e1[1]
			var d2 = Kit.rnd() * len_
			var off = side * (7.0 + Kit.rnd() * (s.w / 2.0 - 16.0))
			var cx = s.get("x0") + dx * d2 + px * off
			var cz = s.get("z0") + dz * d2 + pz * off
			for q in [-1.7, 1.7]:
				list_arr.append({x = IX + cx + px * q, y = CITY_GROUND + 2.4, z = IZ + cz + pz * q, sx = 2.8, sy = 1.4, sz = 2.8})


static func build_semanggi(parent, col):
	var cx = IX + SEMANGGI.x
	var cz = IZ + SEMANGGI.z
	var h = 30.0
	var deck = Msh.new(Geo.ring(122.0, SEMANGGI.r, 40.0), Mtl.lambert({color = 0x23262c, side = Mtl.DOUBLE_SIDE}))
	deck.rotation.x = -PI / 2.0
	deck.position = Vector3(cx, CITY_GROUND + h, cz)
	parent.add(deck)
	var glow_mat = Mtl.basic({color = 0xffdca0, toneMapped = false, side = Mtl.DOUBLE_SIDE})
	for _e1 in [[122.0, 126.0], [SEMANGGI.r - 4.0, SEMANGGI.r]]:
		var r0 = _e1[0]
		var r1 = _e1[1]
		var e = Msh.new(Geo.ring(r0, r1, 40.0), glow_mat)
		e.rotation.x = -PI / 2.0
		e.position = Vector3(cx, CITY_GROUND + h + 0.4, cz)
		parent.add(e)
	var col_mat = Mtl.lambert({color = 0x6a655c})
	for i in 10:
		var a = i / 10.0 * PI * 2.0
		var p = Msh.new(Geo.cylinder(4.5, 5.5, h, 8.0), col_mat)
		p.position = Vector3(cx + cos(a) * 150.0, CITY_GROUND + h / 2.0, cz + sin(a) * 150.0)
		parent.add(p)
	for i in 18:
		var a = Kit.rnd() * PI * 2.0
		var r = 132.0 + Kit.rnd() * 36.0
		(col.get("red") if fmod(i, 2.0) else col.get("white")).append({x = cx + cos(a) * r, y = CITY_GROUND + h + 2.2, z = cz + sin(a) * r, sx = 2.8, sy = 1.4, sz = 2.8})


static func build_kampung(parent):
	var houses = []
	var glow = []
	var house_colors = [0x2e2a24, 0x38322a, 0x27251f, 0x403830, 0x33291f]
	var tries = 0.0
	while houses.size() < 1760.0 and tries < 16000.0:
		tries += 1.0
		var dx = (Kit.rnd() - 0.5) * 2.0 * CITY_FILL
		var dz = (Kit.rnd() - 0.5) * 2.0 * CITY_FILL
		if absf(dx) < HALF_X + 150.0 and absf(dz) < HALF_Z + 150.0:
			continue
		if Kit.hypot(dx, dz - (RB.z - IZ)) < RB_R + 30.0:
			continue
		if absf(dx - (LM_MONAS.x - IX)) < 385.0 and absf(dz - (LM_MONAS.z - IZ)) < 385.0:
			continue
		if Kit.hypot(dx - (LM_GBK.x - IX), dz - (LM_GBK.z - IZ)) < LM_GBK.r + 30.0:
			continue
		if Kit.hypot(dx - SEMANGGI.x, dz - SEMANGGI.z) < SEMANGGI.r + 60.0:
			continue
		if Kit.hypot(dx - SCHOOL.x, dz - SCHOOL.z) < 150.0:
			continue
		if dist_main_road(dx, dz) < 20.0:
			continue
		if minf(dist_seg(dx, dz, SUDIRMAN), dist_seg(dx, dz, THAMRIN)) < 240.0:
			continue
		var w = 8.0 + Kit.rnd() * 13.0
		var d = 8.0 + Kit.rnd() * 13.0
		var h = 5.0 + Kit.rnd() * 8.0
		houses.append({
			x = IX + dx, y = CITY_GROUND + h / 2.0, z = IZ + dz, sx = w, sy = h, sz = d,
			ry = (Kit.rnd() - 0.5) * 0.9, color = house_colors[Kit.i32(Kit.rnd() * house_colors.size())],
		})
		if Kit.rnd() < 0.3:
			glow.append({
				x = IX + dx + (Kit.rnd() - 0.5) * 20.0, y = CITY_GROUND + 2.5 + Kit.rnd() * 4.0,
				z = IZ + dz + (Kit.rnd() - 0.5) * 20.0, sx = 1.8, sy = 1.1, sz = 1.8,
			})
	inst_boxes(parent, houses, Mtl.lambert({color = 0xffffff}))
	inst_boxes(parent, glow, Mtl.basic({color = 0xffc98c, toneMapped = false}))
	house_reach = houses.reduce(func(m, b): return maxf(maxf(m, absf(b.x - IX)), absf(b.z - IZ)), 0.0)
	return houses.size()


static func build_ruko_rows(parent):
	var rukos = []
	var signs = []
	var sign_colors = [Palette.PAL.amber, Palette.PAL.white, Palette.PAL.hazard, Palette.PAL.tech]
	var ruko_colors = [0x433c32, 0x3a362e, 0x4a4034, 0x36322c]
	var along = func(s, d0, step_):
		var len_ = seg_len(s)
		var dx = float(s.get("x1") - s.get("x0")) / len_
		var dz = float(s.get("z1") - s.get("z0")) / len_
		var px = -dz
		var pz = dx
		var yaw = atan2(dx, dz)
		var d = d0
		while d < len_ - 40.0:
			for side in [-1.0, 1.0]:
				if Kit.rnd() < 0.3:
					continue
				var off = side * (s.w / 2.0 + 24.0)
				var x = s.get("x0") + dx * d + px * off
				var z = s.get("z0") + dz * d + pz * off
				if absf(x) < 235.0 and absf(z) < 250.0:
					continue
				if Kit.hypot(x, z - (RB.z - IZ)) < RB_R + 26.0:
					continue
				if Kit.hypot(x - SEMANGGI.x, z - SEMANGGI.z) < SEMANGGI.r + 40.0:
					continue
				if Kit.hypot(x - SCHOOL.x, z - SCHOOL.z) < 130.0:
					continue
				var h = 14.0 + Kit.rnd() * 17.0
				rukos.append({
					x = IX + x, y = CITY_GROUND + h / 2.0, z = IZ + z, sx = 15.0, sy = h, sz = 20.0, ry = yaw,
					color = ruko_colors[Kit.i32(Kit.rnd() * ruko_colors.size())],
				})
				signs.append({
					x = IX + x - side * px * 8.6, y = CITY_GROUND + h * 0.55, z = IZ + z - side * pz * 8.6, sx = 1.1,
					sy = 3.4, sz = 13.0, ry = yaw, color = sign_colors[Kit.i32(Kit.rnd() * sign_colors.size())],
				})
			d += step_
	along.call(THAMRIN, 70.0, 26.0)
	along.call(SUDIRMAN, 220.0, 40.0)
	along.call(TOLL, 260.0, 44.0)
	inst_boxes(parent, rukos, Facades.make_city_mat(Facades.make_facade_tex(4.0), Facades.make_lit_tex(4.0)))
	inst_boxes(parent, signs, Mtl.basic({color = 0xffffff, toneMapped = false}))
	return rukos.size()


static func build_school(parent):
	var g = Grp.new()
	g.position = Vector3(IX + SCHOOL.x, CITY_GROUND, IZ + SCHOOL.z)
	g.rotation.y = atan2(THAMRIN.get("x1") - THAMRIN.get("x0"), THAMRIN.get("z1") - THAMRIN.get("z0"))
	var wall = Mtl.lambert({color = Palette.PAL.white})
	var roof_m = Mtl.lambert({color = 0x7c3b2c})
	var add = func(geo, mat, x, yy, z):
		var m = Msh.new(geo, mat)
		m.position = Vector3(x, yy, z)
		m.cast_shadow = true
		g.add(m)
		return m
	var field = Msh.new(Geo.plane(92.0, 62.0), Mtl.lambert({color = 0x555045}))
	field.rotation.x = -PI / 2.0
	field.position = Vector3(0.0, 1.4, 24.0)
	g.add(field)
	add.call(Geo.box(96.0, 13.0, 16.0), wall, 0.0, 6.5, -16.0)
	add.call(Geo.box(100.0, 3.4, 20.0), roof_m, 0.0, 14.6, -16.0)
	add.call(Geo.box(16.0, 13.0, 46.0), wall, -44.0, 6.5, 12.0)
	add.call(Geo.box(20.0, 3.4, 50.0), roof_m, -44.0, 14.6, 12.0)
	var lit = Msh.new(Geo.box(92.0, 3.2, 0.7), Mtl.basic({color = 0xffd9a0, toneMapped = false}))
	lit.position = Vector3(0.0, 6.8, -7.4)
	g.add(lit)
	add.call(Geo.cylinder(0.5, 0.5, 26.0, 6.0), wall, 26.0, 13.0, 16.0)
	add.call(Geo.box(5.0, 1.9, 0.4), Mtl.lambert({color = Palette.PAL.hazard}), 28.9, 24.4, 16.0)
	add.call(Geo.box(5.0, 1.9, 0.4), wall, 28.9, 22.5, 16.0)
	parent.add(g)


static func build_intro_sky(parent):
	var tex = Tex.intro_sky_texture()
	intro_sky = Msh.new(Geo.sphere(SKY_RADIUS, 32.0, 20.0), Mtl.basic({map = tex, side = Mtl.BACK_SIDE, fog = false, depthWrite = false, toneMapped = false}))
	intro_sky.position = Vector3(IX, 0.0, IZ)
	parent.add(intro_sky)
	build_moon(intro_sky)


static func build_moon(dome):
	var _fn1 = func(g2 = null, w = null, h = null):
		g2.fillStyle = "#efe7d2"
		g2.fillRect.call(0.0, 0.0, w, h)
		for i in 30:
			var r = 4.0 + Kit.rnd() * 13.0
			var x = Kit.rnd() * w
			var y = Kit.rnd() * h
			var rg = g2.createRadialGradient.call(x - r * 0.3, y - r * 0.3, r * 0.1, x, y, r)
			rg.addColorStop.call(0.0, "rgba(150,142,124,0.30)")
			rg.addColorStop.call(0.8, "rgba(126,119,104,0.22)")
			rg.addColorStop.call(1.0, "rgba(126,119,104,0)")
			g2.fillStyle = rg
			g2.beginPath.call()
			g2.arc.call(x, y, r, 0.0, PI * 2.0)
			g2["fill"].call()
		var sh = g2.createLinearGradient.call(0.0, 0.0, w, h)
		sh.addColorStop.call(0.0, "rgba(255,250,235,0.16)")
		sh.addColorStop.call(0.6, "rgba(0,0,0,0)")
		sh.addColorStop.call(1.0, "rgba(18,20,26,0.42)")
		g2.fillStyle = sh
		g2.fillRect.call(0.0, 0.0, w, h)
	var moon_tex = Tex.make_texture(128.0, 128.0, _fn1)
	var a = MOON_AZ * PI / 180.0
	var e = MOON_EL * PI / 180.0
	var mx = sin(a) * cos(e) * MOON_DIST
	var my = sin(e) * MOON_DIST
	var mz = cos(a) * cos(e) * MOON_DIST
	moon_mesh = Msh.new(Geo.sphere(94.0, 20.0, 14.0), Mtl.basic({map = moon_tex, fog = false, toneMapped = false}))
	moon_mesh.position = Vector3(mx, my, mz)
	dome.add(moon_mesh)
	var _fn2 = func(gg = null, _a1 = null, _a2 = null):
		var rg = gg.createRadialGradient.call(64.0, 64.0, 6.0, 64.0, 64.0, 62.0)
		rg.addColorStop.call(0.0, "rgba(214,224,240,0.42)")
		rg.addColorStop.call(0.45, "rgba(178,196,224,0.14)")
		rg.addColorStop.call(1.0, "rgba(178,196,224,0)")
		gg.fillStyle = rg
		gg.fillRect.call(0.0, 0.0, 128.0, 128.0)
	var halo_tex = Tex.make_texture(128.0, 128.0, _fn2)
	var halo = Msh.new(Geo.plane(650.0, 650.0), Mtl.basic({
		map = halo_tex, transparent = true, fog = false, depthWrite = false, blending = Mtl.ADDITIVE,
		toneMapped = false,
	}))
	var hk = (MOON_DIST - 50.0) / MOON_DIST
	halo.position = Vector3(mx * hk, my * hk, mz * hk)
	dome.add(halo)
	halo.look_to(IX, 0.0, IZ)


static func position_intro_sky():
	if intro_sky:
		intro_sky.position = Vector3(Rig.camera.position.x, 0.0, Rig.camera.position.z)


static func setup_three_scene_intro():
	eye_h = Cfg.data.player.eyeHeight
	Inp.release_inputs()
	St.set_cinematic_active(true)
	Dom.set_cine_bars(true)
	Rig.set_cine_focus(null)
	St.set_paused(false)
	Sky_.set_embers_visible(false)
	Avatar.set_avatar_rappel(false)
	if Avatar.avatar_group:
		Avatar.avatar_group.visible = false
	heli = Helicopter.spawn_helicopter(BRIEF_START.x, BRIEF_START.z, HELI_YAW)
	heli.parts.group.position.y = BRIEF_Y
	Helicopter.set_helicopter_door(heli, 0.0)
	Rig.camera.position = Vector3(BRIEF_START.x, BRIEF_Y + 10.0, BRIEF_START.z)
	set_shot_cam.callv(Kit.list(INTRO_SHOT.get("frontRight")))
	settle_cam(0.0, true)
	Dom.set_cine_fade(1.0)
	cine = {
		phase = "briefing", scene = 1.0, t = 0.0, bob = 0.0, washT = 0.0, live = false, fading = false,
		dialogueChars = 0.0,
	}
	render_dialogue(0.0)
	show_dialogue(false)
	step_t = 0.12


static func begin_intro():
	get_intro_dialogue()
	setup_three_scene_intro()


static func skip_intro():
	if cine != null:
		finish_intro()


static func pulse_beacon(t):
	var bm = (heli.get("parts").get("beaconM") if heli != null and Kit.truthy(heli.get("parts")) else null)
	if not bm:
		return
	var b = sin(t * 6.5)
	bm.emissiveIntensity = 2.6 if b > 0.55 else 0.35


static func wash_roof(dt, strength):
	if strength <= 0.02:
		return
	cine.washT = Kit.or_(cine.get("washT"), 0.0) - dt * strength
	if cine.get("washT", NAN) > 0.0:
		return
	cine.washT = 0.055
	var a = Kit.rnd() * 6.283
	var r = 14.0 + Kit.rnd() * 46.0
	Fx.spawn_ground_puff(LAND.x + sin(a) * r, LAND.z + cos(a) * r, 0x8f877b, 3.0 + Kit.rnd() * 3.5, ROOF_Y + 1.0 + Kit.rnd() * 2.0)


static func set_intro_phase(phase, scene_no):
	if cine == null:
		return
	cine.phase = phase
	cine.scene = scene_no
	cine.t = 0.0
	cine.fading = false


static func update_three_scene_intro(dt):
	if cine == null or heli == null:
		return
	if not cine.get("live"):
		Sfx.stop_music()
		cine.live = true
		cine.total = 0.0
		heli_snd = Sfx.play_loop_sfx(Sfx.sfx_heli, 0.5)
		Dom.show_cutscene_skip(skip_intro)
		show_dialogue(true)
		Dom.set_cine_fade(1.0)
		Dom.set_cine_fade(0.0, FADE_IN_SEC)
	var i = Cfg.data.campaign.intro
	cine.t += dt
	cine.total += dt
	position_intro_sky()
	pulse_beacon(cine.get("total"))
	if cine.get("phase") == "briefing":
		var cps = maxf(1.0, i.get("dialogueCps"))
		var text = get_intro_dialogue()
		var type_sec = text.length() / cps
		var flight_sec = type_sec + i.get("dialogueHoldSec")
		var flight_k = smooth(minf(1.0, cine.get("t") / maxf(0.01, flight_sec)))
		cine.bob += dt
		heli.parts.group.position = Vector3(lerp_(BRIEF_START.x, LAND.x, flight_k), BRIEF_Y + sin(cine.get("bob") * 1.35) * 1.1, lerp_(BRIEF_START.z, LAND.z, flight_k))
		heli.parts.group.rotation.x = sin(cine.get("bob") * 0.72) * 0.018
		heli.parts.group.rotation.z = sin(cine.get("bob") * 0.91) * 0.022
		set_shot_cam.callv(Kit.list(INTRO_SHOT.get("frontRight")))
		Rig.camera.position = Vector3(heli.get("parts").get("group").position.x, heli.get("parts").get("group").position.y + 10.0, heli.get("parts").get("group").position.z)
		render_dialogue(floorf(cine.get("t") * cps))
		Helicopter.update_helicopter(heli, dt)
		if cine.get("t", NAN) >= type_sec + i.get("dialogueHoldSec"):
			render_dialogue(text.length())
			show_dialogue(false)
			heli.parts.group.rotation.x = 0.0
			heli.parts.group.rotation.z = 0.0
			heli.parts.group.position = Vector3(LAND.x, BRIEF_Y, LAND.z)
			set_intro_phase("scene1Fade", 1.0)
			Dom.set_cine_fade(1.0, i.get("sceneFadeSec"))
	elif cine.get("phase") == "scene1Fade":
		heli.parts.group.position = Vector3(LAND.x, BRIEF_Y, LAND.z)
		Rig.camera.position = Vector3(LAND.x, BRIEF_Y + 10.0, LAND.z)
		set_shot_cam.callv(Kit.list(INTRO_SHOT.get("frontRight")))
		Helicopter.update_helicopter(heli, dt)
		if cine.get("t", NAN) >= i.get("sceneFadeSec", NAN):
			set_shot_cam.callv(Kit.list(INTRO_SHOT.get("right")))
			settle_cam(0.0, true)
			set_intro_phase("landing", 2.0)
			Dom.set_cine_fade(0.0, i.get("sceneFadeSec"))
	elif cine.get("phase") == "landing":
		var k = minf(1.0, cine.get("t") / maxf(0.01, i.get("landingSec")))
		var e = smooth(k)
		heli.parts.group.position = Vector3(LAND.x, lerp_(BRIEF_Y, ROOF_Y, e), LAND.z)
		heli.parts.group.rotation.x = 0.045 * sin(PI * k)
		heli.parts.group.rotation.z = -0.035 * sin(PI * k)
		set_shot_cam.callv(Kit.list(INTRO_SHOT.get("right")))
		Rig.camera.position = Vector3(LAND.x, heli.get("parts").get("group").position.y + 10.0, LAND.z)
		Helicopter.update_helicopter(heli, dt)
		wash_roof(dt, 0.25 + 0.75 * e)
		if k >= 1.0:
			heli.parts.group.position.y = ROOF_Y
			heli.parts.group.rotation.x = 0.0
			heli.parts.group.rotation.z = 0.0
			Rig.add_cam_shake(2.4)
			Sfx.play_sfx(Sfx.sfx_footstep, 0.55)
			set_intro_phase("exit", 2.0)
	elif cine.get("phase") == "exit":
		var door_sec = maxf(0.01, i.get("doorOpenSec"))
		var exit_sec = maxf(door_sec, i.get("exitSec"))
		var door_k = smooth(minf(1.0, cine.get("t") / door_sec))
		var move_start = door_sec * 0.42
		var move_k = maxf(0.0, minf(1.0, (cine.get("t") - move_start) / maxf(0.01, exit_sec - move_start)))
		var e = smooth(move_k)
		Helicopter.set_helicopter_door(heli, door_k)
		set_shot_cam.callv(Kit.list(INTRO_SHOT.get("right")))
		Helicopter.update_helicopter(heli, dt)
		wash_roof(dt, 0.75)
		if move_k > 0.0:
			if Avatar.avatar_group:
				Avatar.avatar_group.visible = true
			Rig.camera.position = Vector3(lerp_(CABIN_EXIT.x, ROOF_EXIT.x, e), lerp_(ROOF_Y + 7.5, ROOF_Y, e) + eye_h, lerp_(CABIN_EXIT.z, ROOF_EXIT.z, e))
			face_avatar(DOOR.x, DOOR.z)
		else:
			Rig.camera.position = Vector3(LAND.x, ROOF_Y + 10.0, LAND.z)
		if cine.get("t", NAN) >= exit_sec:
			Helicopter.set_helicopter_door(heli, 1.0)
			if Avatar.avatar_group:
				Avatar.avatar_group.visible = true
			Rig.camera.position = Vector3(ROOF_EXIT.x, ROOF_Y + eye_h, ROOF_EXIT.z)
			step_t = 0.08
			set_intro_phase("run", 3.0)
	elif cine.get("phase") == "run":
		var k = minf(1.0, cine.get("t") / maxf(0.01, i.get("runSec")))
		var e = smooth(k)
		set_shot_cam.callv(Kit.list(INTRO_SHOT.get("front")))
		Rig.camera.position = Vector3(lerp_(ROOF_EXIT.x, DOOR_APPROACH.x, e), ROOF_Y + eye_h, lerp_(ROOF_EXIT.z, DOOR_APPROACH.z, e))
		face_avatar(DOOR.x, DOOR.z - 24.0)
		Helicopter.update_helicopter(heli, dt)
		step_t -= dt
		if step_t <= 0.0:
			Sfx.play_sfx(Sfx.sfx_footstep, 0.43)
			step_t = 0.34
		if k >= 1.0:
			set_intro_phase("enter", 3.0)
	elif cine.get("phase") == "enter":
		var dur = maxf(0.01, i.get("enterSec"))
		var k = minf(1.0, cine.get("t") / dur)
		shot_cam(INTRO_SHOT.get("front"), INTRO_SHOT.get("door"), smooth(k))
		Rig.camera.position = Vector3(DOOR.x, ROOF_Y + eye_h, lerp_(DOOR_APPROACH.z, DOOR.z - 14.0, smooth(k)))
		face_avatar(DOOR.x, DOOR.z - 40.0)
		Helicopter.update_helicopter(heli, dt)
		step_t -= dt
		if step_t <= 0.0:
			Sfx.play_sfx(Sfx.sfx_footstep, 0.4)
			step_t = 0.34
		if not cine.get("fading") and cine.get("t", NAN) >= maxf(0.0, dur - FADE_OUT_SEC):
			cine.fading = true
			Dom.set_cine_fade(1.0, minf(FADE_OUT_SEC, dur))
		if k >= 1.0:
			if Avatar.avatar_group:
				Avatar.avatar_group.visible = false
			finish_intro()
	if cine != null:
		settle_cam(dt, false)


static func face_avatar(tx, tz):
	if Inp.aim_point != null:
		Inp.aim_point = Vector3(tx, Rig.camera.position.y - eye_h, tz)


static func finish_intro():
	show_dialogue(false)
	cine = null
	Dom.hide_cutscene_skip()
	Avatar.set_avatar_rappel(false)
	St.set_cinematic_active(false)
	Dom.set_cine_bars(false)
	Rig.set_cine_focus(null)
	if Decor.sky_dome:
		Decor.sky_dome.visible = true
	Sky_.set_embers_visible(true)
	if saved_fog != null and Rig.scene.get("fog") and Kit.g(Rig.scene.get("fog"), "color") != null:
		Rig.scene.fog.color = Kit.hex(saved_fog.get("hex"))
		Rig.scene.fog.near = saved_fog.get("near")
		Rig.scene.fog.far = saved_fog.get("far")
	saved_fog = null
	if Avatar.avatar_group:
		Avatar.avatar_group.visible = true
	dispose_intro_world()
	SceneMan.set_scene(SceneMan.stage_scene_for(1.0), {fresh = true})
	St.set_paused(true)
	PauseMenu.show_start_prompt()
	Dom.set_cine_fade(0.0, FADE_BACK_SEC)


static func dispose_intro_world():
	Sfx.stop_loop_sfx(heli_snd)
	heli_snd = null
	if heli != null:
		Helicopter.dispose_helicopter(heli)
		heli = null
	if roof:
		var _fn1 = func(o):
			if o.get("isMesh") and Kit.g(o, "material") != null and o.get("material").get("dispose"):
				o.get("material").dispose()
		roof.traverse(_fn1)
		Rig.scene.remove(roof)
		roof = null
	intro_sky = null
	moon_mesh = null
	built = false


func id():
	return "campaign-intro"


func lights_key():
	return "campaign-intro"


func cam_offset():
	return cam_off


func enter(opts = {}):
	if opts == null:
		opts = {}
	if not built:
		built = true
		roof = build_roof()
		build_city(roof)
		build_intro_sky(roof)
	if not opts.get("deferCampaignWorlds"):
		Stages.module(1).ensure_world()
	Lighting.apply_light_preset(Rig.scene, "night")
	if Decor.sky_dome:
		Decor.sky_dome.visible = false
	if Rig.scene.get("fog") and Kit.g(Rig.scene.get("fog"), "color") != null:
		saved_fog = {
			hex = Kit.get_hex(Rig.scene.get("fog").get("color")), near = Rig.scene.get("fog").get("near"),
			far = Rig.scene.get("fog").get("far"),
		}
		Rig.scene.fog.color = Kit.hex(FOG_HEX)
		Rig.scene.fog.near = INTRO_SHOT.get("frontRight")[3]
		Rig.scene.fog.far = INTRO_SHOT.get("frontRight")[4]
	Rig.camera.position = Vector3(LAND.x, ROOF_Y + eye_h, LAND.z)
	Rig.camera.quaternion = Quaternion(0.0, 0.0, 0.0, 1.0)


func exit():
	show_dialogue(false)
	cine = null
	Dom.hide_cutscene_skip()
	Avatar.set_avatar_rappel(false)
	St.set_cinematic_active(false)
	Dom.set_cine_bars(false)
	Dom.set_cine_fade(0.0, 0.0)
	Rig.set_cine_focus(null)
	if Decor.sky_dome:
		Decor.sky_dome.visible = true
	Sky_.set_embers_visible(true)
	if saved_fog != null and Rig.scene.get("fog") and Kit.g(Rig.scene.get("fog"), "color") != null:
		Rig.scene.fog.color = Kit.hex(saved_fog.get("hex"))
		Rig.scene.fog.near = saved_fog.get("near")
		Rig.scene.fog.far = saved_fog.get("far")
	saved_fog = null
	if Avatar.avatar_group:
		Avatar.avatar_group.visible = true
	dispose_intro_world()


func restart_scene():
	return SceneMan.stage_scene_for(1.0)


func cheat_skip_to_stage(n = null):
	return Transition.campaign_jump_to_stage(n)


func update_mode(dt = null, _a1 = null):
	if cine != null:
		update_three_scene_intro(dt)


func player_collide(_a0 = null, _a1 = null, _a2 = null, _a3 = null):
	pass


func ground_height(_a0 = null, _a1 = null, _a2 = null):
	return ROOF_Y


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
