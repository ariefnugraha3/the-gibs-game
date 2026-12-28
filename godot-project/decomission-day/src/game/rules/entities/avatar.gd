extends RefCounted

# port dari src/entities/playerAvatar.js

const Cfg = preload("res://src/game/engine/cfg.gd")
const Geo = preload("res://src/game/engine/geo.gd")
const Grp = preload("res://src/game/engine/grp.gd")
const Inp = preload("res://src/game/engine/inp.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Msh = preload("res://src/game/engine/msh.gd")
const Mtl = preload("res://src/game/engine/mtl.gd")
const Palette = preload("res://src/game/engine/palette_.gd")
const Plr = preload("res://src/game/rules/entities/plr.gd")
const Rig = preload("res://src/game/engine/rig.gd")
const St = preload("res://src/game/rules/core/st.gd")
const Tex = preload("res://src/game/engine/tex.gd")
const Weapons = preload("res://src/game/rules/entities/weapons.gd")

const LEAN_TILT := 0.15
const LEAN_SHIFT := 0.9
const LEAN_CAGE_FRAC := 0.45
const LEAN_K := 150.0
const LEAN_DAMP := 15.0
const AFK_WAVE := 30.0
const AFK_CROUCH := 60.0
const AFK_LIE := 90.0
const AFK_WAVE_DUR := 5.0
const HEAD_PIVOT_Y := 9.9
const ARMOR_EQUIP_SEC := 0.5
const ARMOR_FAIL_FRAC := 0.3
const ARMOR_EMIS_MAX := 0.9
const FIRE_ATTACK := 0.15
const DODGE_ROT_A := 0.1
const DODGE_ROT_B := 0.88
const DODGE_BANK := 0.62
const DODGE_AIR := 3.4
const DODGE_PIV := 5.2
const LAND_DUR := 0.22
const TAU_ := PI * 2.0
const MAX_TWIST := 1.05
const HEAD_TWIST := 0.62
const D_IMPACT := 0.13
const D_BUCKLE := 0.34
const D_FALL := 0.26
const D_SETTLE := 0.52
const D_TOTAL := D_IMPACT + D_BUCKLE + D_FALL + D_SETTLE
const LIE_Y := 1.25
const BUCKLE_Y := -2.0
const HALF_PI := PI / 2.0

static var avatar_group = null
static var electric_t = null
static var electric_duration = null
static var electric_pitch = null
static var electric_roll = null
static var avatar_gun_tip = null
static var upper_g = null
static var head_g = null
static var hip_l = null
static var hip_r = null
static var knee_l = null
static var knee_r = null
static var hand_l = null
static var hand_r = null
static var arm_up_l = null
static var arm_lo_l = null
static var arm_up_r = null
static var arm_lo_r = null
static var elbow_l = null
static var elbow_r = null
static var phase = null
static var last_x = null
static var last_z = null
static var aim_yaw = null
static var leg_yaw = null
static var twist_cur = null
static var head_yaw_cur = null
static var gait_sign = null
static var backped = null
static var realign = null
static var death_t = null
static var death_dir_x = null
static var death_dir_z = null
static var death_phase = null
static var death_spin = null
static var death_hand0 = null
static var gun_fly = null
static var dbg_fall = null
static var dbg_roll = null
static var dbg_sink = null
static var dodge_side = null
static var dodge_side_alt = null
static var dodge_prev = null
static var land_t = null
static var marker = null
static var marker_t = null
static var fire_head_cur = null
static var afk_t = null
static var afk_mode = null
static var afk_pose_t = null
static var last_aim_x = null
static var last_aim_z = null
static var gun_grp_ref = null
static var radio_pose_active = null
static var radio_pose_yaw = null
static var radio_pose_gesture = null
static var radio_pose_progress = null
static var radio_pose_t = null
static var vehicle_pose_active = null
static var vehicle_pose_height = null
static var mission_case = null
static var mission_case_indicator = null
static var mission_case_kind = null
static var carried_pose = null
static var vehicle_lean_target = null
static var vehicle_lean = null
static var vehicle_lean_vel = null
static var lean_cage = null
static var radio_pose_dbg = null
static var props = null
static var prop_key = null
static var armor_nodes = null
static var armor_key = null
static var armor_plate_mats = null
static var armor_glow_mat = null
static var armor_equip_t = null
static var armor_pulse = null
static var knife_r = null
static var knife_l = null
static var swoosh_r = null
static var swoosh_l = null
static var swoosh_mat_r = null
static var swoosh_mat_l = null
static var blade_mat = null
static var blade_flash = null
static var _q_t = null
static var _tumble_axis = null
static var _q_r = null
static var _roll_axis = null
static var _wp = null
static var _seg_dir = null
static var _y_unit = null
static var SHOULDER = null
static var GUN_OFF = null
static var GRIPS = null
static var TIPS = null
static var TUCK = null
static var KNIFE_GRIP = null
static var fire_dbg = null
static var DA_COIL = null
static var DA_TUCK = null
static var DA_REACH = null
static var DA_BALANCE = null
static var gait_dbg = null
static var rappel_active = null
static var rappel_k = null
static var rappel_yaw = null
static var rappel_clock = null
static var DH_THROWN = null
static var DH_BRACE = null
static var DH_LIMP = null


static func _boot():
	avatar_group = null
	electric_t = 0.0
	electric_duration = 0.0
	electric_pitch = 0.0
	electric_roll = 0.0
	avatar_gun_tip = null
	upper_g = null
	head_g = null
	hip_l = null
	hip_r = null
	knee_l = null
	knee_r = null
	hand_l = null
	hand_r = null
	arm_up_l = null
	arm_lo_l = null
	arm_up_r = null
	arm_lo_r = null
	elbow_l = null
	elbow_r = null
	phase = 0.0
	last_x = 0.0
	last_z = 0.0
	aim_yaw = 0.0
	leg_yaw = 0.0
	twist_cur = 0.0
	head_yaw_cur = 0.0
	gait_sign = 1.0
	backped = false
	realign = false
	death_t = -1.0
	death_dir_x = 0.0
	death_dir_z = 1.0
	death_phase = "none"
	death_spin = 1.0
	death_hand0 = null
	gun_fly = null
	dbg_fall = 0.0
	dbg_roll = 0.0
	dbg_sink = 0.0
	dodge_side = 1.0
	dodge_side_alt = 1.0
	dodge_prev = false
	land_t = 0.0
	marker = null
	marker_t = 0.0
	fire_head_cur = 0.0
	afk_t = 0.0
	afk_mode = "none"
	afk_pose_t = 0.0
	last_aim_x = 0.0
	last_aim_z = 0.0
	gun_grp_ref = null
	radio_pose_active = false
	radio_pose_yaw = 0.0
	radio_pose_gesture = "gibranCall"
	radio_pose_progress = 0.0
	radio_pose_t = 0.0
	vehicle_pose_active = false
	vehicle_pose_height = 0.0
	mission_case = null
	mission_case_indicator = null
	mission_case_kind = ""
	carried_pose = false
	vehicle_lean_target = 0.0
	vehicle_lean = 0.0
	vehicle_lean_vel = 0.0
	lean_cage = 0.0
	radio_pose_dbg = {
		active = false, yaw = 0.0, gesture = "", progress = 0.0, t = 0.0, leftY = 0.0, rightY = 0.0,
		gunPitch = 0.0, torsoPitch = 0.0, headYaw = 0.0, bodyY = 0.0,
	}
	props = null
	prop_key = ""
	armor_nodes = null
	armor_key = -1.0
	armor_plate_mats = null
	armor_glow_mat = null
	armor_equip_t = 0.0
	armor_pulse = 0.0
	knife_r = null
	knife_l = null
	swoosh_r = null
	swoosh_l = null
	swoosh_mat_r = null
	swoosh_mat_l = null
	blade_mat = null
	blade_flash = 0.0
	_q_t = Quaternion()
	_tumble_axis = Vector3()
	_q_r = Quaternion()
	_roll_axis = Vector3()
	_wp = Vector3()
	_seg_dir = Vector3()
	_y_unit = Vector3(0.0, 1.0, 0.0)
	SHOULDER = {L = {x = -1.55, y = 9.1, z = 0.35}, R = {x = 1.6, y = 9.1, z = 0.15}}
	GUN_OFF = {x = 0.65, y = 7.5, z = 1.2}
	GRIPS = {
		rifle = {R = {x = 0.0, y = -0.62, z = -0.08}, L = {x = 0.0, y = -0.3, z = 2.2}},
		pistol = {R = {x = 0.0, y = -0.5, z = 1.4}, L = {x = -0.08, y = -0.66, z = 1.22}},
		shotgun = {R = {x = 0.0, y = -0.36, z = -0.35}, L = {x = 0.0, y = -0.44, z = 2.3}},
		launcher = {R = {x = 0.0, y = -0.62, z = 0.5}, L = {x = 0.0, y = -0.52, z = 2.35}},
		medkit = {R = {x = 0.15, y = -1.45, z = -0.2}, L = {x = -1.45, y = -1.45, z = -0.2}},
		pistol3 = {R = {x = 0.0, y = -0.55, z = 1.05}, L = {x = -0.1, y = -0.72, z = 0.9}},
		shotgun3 = {R = {x = 0.0, y = -0.38, z = -0.4}, L = {x = 0.0, y = -0.5, z = 2.6}},
		rifle3 = {R = {x = 0.0, y = -0.6, z = -1.15}, L = {x = 0.0, y = -0.68, z = 1.5}},
		launcher3 = {R = {x = 0.95, y = 1.55, z = 0.15}, L = {x = 0.95, y = 1.6, z = 1.4}},
	}
	TIPS = {default = {x = 0.0, y = 0.15, z = 4.5}, launcher3 = {x = 0.95, y = 2.45, z = 2.6}}
	TUCK = {L = {x = -0.95, y = 7.2, z = 0.95}, R = {x = 0.95, y = 7.0, z = 0.95}}
	KNIFE_GRIP = {y = -0.55, z = 1.15}
	fire_dbg = {k = 0.0, pitch = 0.0, push = 0.0, torso = 0.0, twist = 0.0, dip = 0.0, shove = 0.0, climb = 0.0}
	DA_COIL = {lx = -1.9, ly = 6.6, lz = -0.5, rx = 1.9, ry = 6.4, rz = -0.4}
	DA_TUCK = {
		lx = TUCK.get("L").x, ly = TUCK.get("L").y, lz = TUCK.get("L").z, rx = TUCK.get("R").x,
		ry = TUCK.get("R").y, rz = TUCK.get("R").z,
	}
	DA_REACH = {lx = -1.5, ly = 6.8, lz = 1.0, rx = 2.4, ry = 6.0, rz = 1.5}
	DA_BALANCE = {lx = -2.9, ly = 7.4, lz = 0.2, rx = 2.9, ry = 7.2, rz = 0.6}
	gait_dbg = {phase = 0.0, runK = 0.0, bob = 0.0, counter = 0.0, gunY = 0.0, gunX = 0.0, lean = 0.0}
	rappel_active = false
	rappel_k = 0.0
	rappel_yaw = 0.0
	rappel_clock = 0.0
	DH_THROWN = {lx = -3.5, ly = 11.4, lz = -1.1, rx = 3.4, ry = 11.2, rz = -0.9}
	DH_BRACE = {lx = -2.9, ly = 7.2, lz = -0.4, rx = 2.6, ry = 6.4, rz = 1.9}
	DH_LIMP = {lx = -2.3, ly = 5.5, lz = 0.2, rx = 2.4, ry = 5.6, rz = 0.7}


static func set_avatar_electric_hit(sec = 0.0):
	if sec == null:
		sec = 0.0
	electric_duration = maxf(0.0, sec)
	electric_t = electric_duration


static func set_avatar_carried(on):
	carried_pose = not (not on)


static func set_avatar_vehicle_lean(accel):
	vehicle_lean_target = maxf(-1.0, minf(1.0, Kit.or_(Kit.to_num(accel), 0.0)))


static func set_avatar_vehicle_lean_cage(half_width):
	lean_cage = maxf(0.0, Kit.or_(Kit.to_num(half_width), 0.0))


static func lean_shift_max():
	return minf(LEAN_SHIFT, lean_cage * LEAN_CAGE_FRAC) if lean_cage > 0.0 else LEAN_SHIFT


static func smoothstep_(t):
	t = maxf(0.0, minf(1.0, t))
	return t * t * (3.0 - 2.0 * t)


static func grip_anchor(g, pitch):
	var c = cos(pitch)
	var s = sin(pitch)
	return [GUN_OFF.x + g.x, GUN_OFF.y + g.y * c - g.z * s, GUN_OFF.z + g.y * s + g.z * c]


static func lerp_head_pitch(target, k):
	if not head_g:
		return
	head_g.rotation.x += (target - head_g.rotation.x) * k
	var c = cos(head_g.rotation.x)
	var s = sin(head_g.rotation.x)
	head_g.position = Vector3(0.0, HEAD_PIVOT_Y * (1.0 - c), -HEAD_PIVOT_Y * s)


static func smootherstep(t):
	t = maxf(0.0, minf(1.0, t))
	return t * t * t * (t * (t * 6.0 - 15.0) + 10.0)


static func bump(t, a, b):
	var u = float(t - a) / (b - a)
	return 0.0 if u <= 0.0 or u >= 1.0 else sin(PI * u)


static func clamp01(t):
	return 0.0 if t < 0.0 else 1.0 if t > 1.0 else t


static func fire_curve(u):
	if u <= 0.0 or u >= 1.0:
		return 0.0
	if u < FIRE_ATTACK:
		var t = u / FIRE_ATTACK
		return t * t * (3.0 - 2.0 * t)
	var v = (u - FIRE_ATTACK) / (1.0 - FIRE_ATTACK)
	return exp(-4.4 * v) * cos(v * PI * 2.3)


static func dodge_curves(p):
	var rot = smootherstep((p - DODGE_ROT_A) / (DODGE_ROT_B - DODGE_ROT_A))
	return {
		rot = rot, coil = bump(p, 0.0, 0.16), tuck = sin(PI * clamp01((p - 0.06) / 0.78)),
		plant = smoothstep_((p - 0.84) / 0.16), open = clamp01((p - 0.68) / 0.32),
	}


static func mix_hands3(coil_p, tuck_p, reach_p, bal_p, c):
	var a = mix_hands(coil_p, tuck_p, c.get("tuck"))
	var b = mix_hands(a, reach_p, c.get("open") * (1.0 - c.get("plant")))
	return mix_hands(b, bal_p, c.get("plant"))


static func ang_bump(a, c, w_lo, w_hi):
	var dd = wrap_pi(a - c)
	var d = float(dd) / (w_lo if dd < 0.0 else w_hi)
	return exp(-d * d)


static func leg_cycle(th, ah, ak):
	var hip = -ah * (sin(th) + 0.14)
	var knee = ak * (ang_bump(th, -0.65, 0.55, 1.05) + 0.44 * ang_bump(th, 2.8, 0.6, 0.9))
	return [hip, knee]


static func wrap_pi(a):
	a = fmod(a + PI, PI * 2.0)
	if a < 0.0:
		a += PI * 2.0
	return a - PI


static func clamp_t(a):
	return maxf(-MAX_TWIST, minf(MAX_TWIST, a))


static func approach_angle(cur, target, max_step):
	var d = wrap_pi(target - cur)
	if absf(d) <= max_step:
		return target
	return wrap_pi(cur + signf(d) * max_step)


static func init_player_avatar(sc):
	var mat = func(c, sh = 10.0): return Mtl.phong({color = c, shininess = sh, specular = 0x1c1a16})
	var skin = mat.call(0xd09a66)
	var fatig = mat.call(0x4d5640)
	var vest = mat.call(0x262a30, 20.0)
	var strap = mat.call(0x1b1e22)
	var pants = mat.call(0x39404a)
	var boots = mat.call(0x1d2024)
	var helmet = mat.call(0x3c4433)
	var gun = mat.call(0x171a1e, 30.0)
	var wood = mat.call(0x5a4530)
	var white = mat.call(0xe8e4dc, 24.0)
	var cross = mat.call(0xc0392b)
	var dark = mat.call(0x14171a)
	var accent = mat.call(0xc8862c, 16.0)
	var glove = mat.call(0x25272b, 14.0)
	var rubber = mat.call(0x141619, 6.0)
	var metal = mat.call(0x9aa1a8, 70.0)
	var glass = mat.call(0x86531c, 95.0)
	var cloth = mat.call(0x394132, 8.0)
	var accent_dk = mat.call(0x8a5c1e, 12.0)
	var ellip = func(r, sx, sy, sz, ws = 10.0, hs = 8.0):
		var g = Geo.sphere(r, ws, hs)
		g.scale(sx, sy, sz)
		return g
	avatar_group = Grp.new()
	upper_g = Grp.new()
	avatar_group.add(upper_g)
	head_g = Grp.new()
	upper_g.add(head_g)
	var mk = func(geo, m, x, y, z, parent = avatar_group, shadow = true):
		if parent == null:
			parent = avatar_group
		if shadow == null:
			shadow = true
		var b = Msh.new(geo, m)
		b.position = Vector3(x, y, z)
		b.cast_shadow = Kit.truthy(shadow)
		parent.add(b)
		return b
	var box = func(w, h, d, m, x, y, z, parent, shadow = false): return mk.call(Geo.box(w, h, d), m, x, y, z, parent, shadow)
	var cyl = func(r1, r2, len_, m, x, y, z, parent, rot_x = 0.0, shadow = false):
		var b = mk.call(Geo.cylinder(r1, r2, len_, 10.0), m, x, y, z, parent, shadow)
		if rot_x:
			b.rotation.x = rot_x
		return b
	var mk_leg = func(sx):
		var side = -1.0 if sx < 0.0 else 1.0
		var hip = Grp.new()
		hip.position = Vector3(sx, 6.0, 0.0)
		avatar_group.add(hip)
		mk.call(Geo.cylinder(0.78, 0.62, 2.6, 10.0), pants, 0.0, -1.3, 0.0, hip)
		box.call(0.72, 0.85, 0.22, strap, side * 0.55, -1.35, 0.34, hip, false)
		box.call(0.74, 0.14, 0.24, dark, side * 0.55, -0.95, 0.36, hip, false)
		box.call(0.55, 0.32, 0.55, strap, 0.0, -1.95, 0.0, hip, false)
		var knee = Grp.new()
		knee.position = Vector3(0.0, -2.6, 0.0)
		hip.add(knee)
		mk.call(ellip.call(0.56, 1.0, 0.85, 1.05, 10.0, 7.0), rubber, 0.0, 0.12, 0.34, knee, false)
		mk.call(ellip.call(0.32, 1.0, 0.7, 0.85, 8.0, 6.0), strap, 0.0, 0.16, 0.52, knee, false)
		mk.call(Geo.cylinder(0.56, 0.44, 2.4, 10.0), pants, 0.0, -1.2, 0.0, knee, false)
		box.call(0.62, 0.32, 0.42, cloth, 0.0, -1.7, 0.12, knee, false)
		mk.call(ellip.call(0.6, 1.05, 0.6, 1.4, 8.0, 6.0), boots, 0.0, -2.3, 0.3, knee, false)
		box.call(1.0, 0.28, 2.4, rubber, 0.0, -2.78, 0.55, knee, false)
		mk.call(ellip.call(0.48, 1.0, 0.72, 0.85, 8.0, 6.0), boots, 0.0, -2.34, 1.1, knee, false)
		box.call(0.46, 0.5, 0.1, strap, 0.0, -2.05, 0.86, knee, false)
		if side > 0.0:
			box.call(0.64, 1.1, 0.46, strap, 0.8, -1.55, 0.18, hip, false)
			box.call(0.32, 0.66, 0.32, gun, 0.86, -1.08, 0.22, hip, false)
			box.call(0.5, 0.16, 0.5, dark, 0.8, -0.95, 0.18, hip, false)
		return {hip = hip, knee = knee}
	var l_l = mk_leg.call(-0.95)
	var l_r = mk_leg.call(0.95)
	hip_l = l_l.get("hip")
	knee_l = l_l.get("knee")
	hip_r = l_r.get("hip")
	knee_r = l_r.get("knee")
	var torso_g = Geo.cylinder(1.5, 1.05, 3.9, 12.0, 1.0)
	torso_g.scale(1.0, 1.0, 0.72)
	mk.call(torso_g, fatig, 0.0, 7.85, 0.0, upper_g)
	var vest_g = Geo.cylinder(1.66, 1.28, 2.95, 12.0, 1.0, true)
	vest_g.scale(1.0, 1.0, 0.78)
	mk.call(vest_g, vest, 0.0, 7.95, 0.0, upper_g, false)
	box.call(0.12, 2.6, 0.16, dark, 0.0, 8.0, 1.16, upper_g)
	var i = -1.0
	while i <= 1.0:
		box.call(0.56, 0.84, 0.34, strap, i * 0.66, 8.32, 1.06, upper_g)
		box.call(0.6, 0.16, 0.36, dark, i * 0.66, 8.7, 1.08, upper_g)
		i += 1.0
	box.call(0.82, 0.62, 0.32, strap, -0.02, 7.32, 1.1, upper_g)
	box.call(0.5, 0.92, 0.42, strap, -1.02, 7.7, 0.6, upper_g)
	cyl.call(0.06, 0.05, 2.4, dark, -1.12, 9.4, 0.5, upper_g, 0.0)
	box.call(0.34, 0.5, 0.3, dark, 0.98, 8.5, 0.72, upper_g)
	box.call(0.72, 0.3, 0.08, accent, 0.0, 8.98, 1.14, upper_g)
	box.call(0.26, 2.5, 0.16, strap, -0.62, 8.2, 1.04, upper_g).rotation.z = 0.16
	box.call(0.26, 2.5, 0.16, strap, 0.62, 8.2, 1.04, upper_g).rotation.z = -0.16
	mk.call(ellip.call(0.92, 1.2, 0.6, 1.15, 12.0, 7.0), accent, 0.0, 9.32, 0.12, upper_g, false)
	box.call(0.68, 1.0, 0.24, accent, -0.16, 8.55, 1.22, upper_g).rotation.z = 0.13
	box.call(0.32, 0.66, 0.18, accent_dk, -0.22, 7.95, 1.24, upper_g).rotation.z = 0.22
	mk.call(ellip.call(0.95, 1.5, 0.32, 0.95, 10.0, 5.0), strap, 0.0, 5.95, 0.0, avatar_group, false)
	box.call(0.68, 0.5, 0.2, metal, 0.0, 5.95, 0.98, avatar_group, false)
	box.call(0.64, 0.62, 0.4, strap, -1.2, 5.85, 0.35, avatar_group, false)
	box.call(0.64, 0.62, 0.4, strap, 1.2, 5.85, 0.35, avatar_group, false)
	mk.call(Geo.cylinder(0.4, 0.4, 0.9, 10.0), fatig, 0.55, 5.9, -1.0, avatar_group, false)
	mk.call(ellip.call(1.0, 2.05, 0.7, 0.95, 12.0, 6.0), fatig, 0.0, 9.55, 0.0, upper_g, false)
	box.call(1.7, 2.0, 0.85, strap, 0.0, 8.3, -1.28, upper_g)
	box.call(1.72, 0.85, 0.72, cloth, 0.0, 9.0, -1.4, upper_g, false)
	box.call(0.48, 1.5, 0.62, strap, -1.02, 8.1, -1.28, upper_g, false)
	box.call(0.48, 1.5, 0.62, strap, 1.02, 8.1, -1.28, upper_g, false)
	box.call(1.4, 0.14, 0.12, dark, 0.0, 8.62, -1.74, upper_g, false)
	box.call(1.4, 0.14, 0.12, dark, 0.0, 7.9, -1.74, upper_g, false)
	cyl.call(0.32, 0.32, 1.7, fatig, 0.0, 9.5, -1.25, upper_g, 0.0).rotation.z = PI / 2.0
	cyl.call(0.05, 0.04, 2.6, dark, 0.72, 9.4, -1.6, upper_g, 0.0).rotation.x = -0.18
	mission_case = Grp.new()
	mission_case.position = Vector3(1.75, 7.25, -1.15)
	mission_case.rotation.z = -0.12
	upper_g.add(mission_case)
	box.call(1.45, 1.8, 0.62, gun, 0.0, 0.0, 0.0, mission_case, false)
	box.call(1.52, 0.14, 0.7, metal, 0.0, 0.48, 0.0, mission_case, false)
	box.call(1.52, 0.14, 0.7, metal, 0.0, -0.48, 0.0, mission_case, false)
	for sx in [-1.0, 1.0]:
		for sy in [-1.0, 1.0]:
			box.call(0.18, 0.28, 0.72, rubber, sx * 0.67, sy * 0.72, 0.0, mission_case, false)
	for y in [-0.22, 0.22]:
		box.call(1.12, 0.09, 0.68, strap, 0.0, y, 0.0, mission_case, false)
	box.call(0.55, 0.18, 0.18, metal, 0.0, 0.92, 0.0, mission_case, false)
	var case_light = Mtl.phong({
		color = Palette.PAL.amber, emissive = Palette.PAL.amber,
		emissiveIntensity = Palette.EMISSIVE_MAX * 0.55, shininess = 12.0, specular = Palette.PAL.ink,
	})
	mission_case_indicator = box.call(0.42, 0.22, 0.08, case_light, 0.0, 0.18, 0.35, mission_case, false)
	mission_case.visible = false
	mk.call(ellip.call(0.6, 1.1, 0.85, 1.05, 10.0, 7.0), fatig, SHOULDER.get("L").x, SHOULDER.get("L").y + 0.15, SHOULDER.get("L").z, upper_g, false)
	mk.call(ellip.call(0.6, 1.1, 0.85, 1.05, 10.0, 7.0), fatig, SHOULDER.get("R").x, SHOULDER.get("R").y + 0.15, SHOULDER.get("R").z, upper_g, false)
	box.call(0.5, 0.32, 0.5, accent, SHOULDER.get("L").x, SHOULDER.get("L").y + 0.5, SHOULDER.get("L").z + 0.18, upper_g, false)
	mk.call(ellip.call(0.5, 1.0, 0.5, 1.0, 8.0, 6.0), strap, SHOULDER.get("R").x, SHOULDER.get("R").y + 0.42, SHOULDER.get("R").z + 0.1, upper_g, false)
	mk.call(Geo.cylinder(0.5, 0.62, 0.9, 8.0), skin, 0.0, 9.95, 0.0, head_g, false)
	mk.call(ellip.call(1.05, 0.95, 1.08, 0.98, 12.0, 10.0), skin, 0.0, 10.62, 0.0, head_g)
	mk.call(ellip.call(0.86, 1.0, 0.6, 0.95, 10.0, 7.0), cloth, 0.0, 10.2, 0.48, head_g, false)
	box.call(0.86, 0.5, 0.18, cloth, 0.0, 10.12, 0.9, head_g, false)
	var dome_g = Geo.sphere(1.22, 12.0, 7.0, 0.0, PI * 2.0, 0.0, PI * 0.55)
	dome_g.scale(1.04, 0.94, 1.08)
	mk.call(dome_g, helmet, 0.0, 10.78, -0.02, head_g, false)
	mk.call(Geo.cylinder(1.24, 1.32, 0.2, 12.0), helmet, 0.0, 10.7, 0.0, head_g, false)
	box.call(0.12, 0.4, 1.4, dark, -1.16, 10.95, 0.0, head_g, false)
	box.call(0.12, 0.4, 1.4, dark, 1.16, 10.95, 0.0, head_g, false)
	box.call(0.5, 0.42, 0.32, dark, 0.0, 11.2, 0.92, head_g, false)
	cyl.call(0.05, 0.05, 0.9, dark, 0.0, 11.34, 1.1, head_g, PI / 2.0)
	box.call(0.12, 0.85, 0.12, strap, 0.88, 10.16, 0.5, head_g, false)
	mk.call(Geo.cylinder(1.16, 1.16, 0.44, 14.0, 1.0, true), rubber, 0.0, 10.64, 0.0, head_g, false)
	mk.call(ellip.call(0.32, 1.05, 0.82, 0.5, 8.0, 6.0), glass, -0.4, 10.66, 0.86, head_g, false)
	mk.call(ellip.call(0.32, 1.05, 0.82, 0.5, 8.0, 6.0), glass, 0.4, 10.66, 0.86, head_g, false)
	box.call(0.24, 0.22, 0.2, dark, 0.0, 10.62, 0.9, head_g, false)
	mk.call(ellip.call(0.42, 0.7, 1.0, 1.0, 8.0, 6.0), dark, -1.14, 10.5, 0.05, head_g, false)
	mk.call(ellip.call(0.42, 0.7, 1.0, 1.0, 8.0, 6.0), dark, 1.14, 10.5, 0.05, head_g, false)
	cyl.call(0.045, 0.045, 1.5, dark, -1.12, 10.15, 0.7, head_g, 0.0).rotation.x = -0.7
	mk.call(ellip.call(0.12, 1.0, 1.0, 1.0, 6.0, 5.0), dark, -0.68, 10.02, 1.16, head_g, false)
	mk.call(ellip.call(0.7, 1.35, 0.5, 0.8, 10.0, 6.0), cloth, 0.0, 10.05, -0.7, head_g, false)
	var up_geo = Geo.cylinder(0.38, 0.32, 1.0, 8.0)
	var lo_geo = Geo.cylinder(0.31, 0.25, 1.0, 8.0)
	arm_up_l = mk.call(up_geo, fatig, 0.0, 0.0, 0.0, upper_g, false)
	arm_lo_l = mk.call(lo_geo, fatig, 0.0, 0.0, 0.0, upper_g, false)
	arm_up_r = mk.call(up_geo, fatig, 0.0, 0.0, 0.0, upper_g, false)
	arm_lo_r = mk.call(lo_geo, fatig, 0.0, 0.0, 0.0, upper_g, false)
	elbow_l = mk.call(ellip.call(0.34, 1.0, 0.95, 1.0, 8.0, 6.0), rubber, 0.0, 0.0, 0.0, upper_g, false)
	elbow_r = mk.call(ellip.call(0.34, 1.0, 0.95, 1.0, 8.0, 6.0), rubber, 0.0, 0.0, 0.0, upper_g, false)
	var mk_hand = func():
		var g = Grp.new()
		mk.call(ellip.call(0.44, 1.0, 0.82, 1.05, 8.0, 6.0), glove, 0.0, 0.0, 0.0, g, false)
		mk.call(ellip.call(0.3, 1.2, 0.5, 1.0, 7.0, 5.0), dark, 0.0, 0.24, 0.16, g, false)
		upper_g.add(g)
		return g
	hand_l = mk_hand.call()
	hand_r = mk_hand.call()
	var gun_grp = Grp.new()
	gun_grp.position = Vector3(GUN_OFF.x, GUN_OFF.y, GUN_OFF.z)
	upper_g.add(gun_grp)
	gun_grp_ref = gun_grp
	avatar_gun_tip = Grp.new()
	avatar_gun_tip.position = Vector3(0.0, 0.15, 4.5)
	gun_grp.add(avatar_gun_tip)
	var prop = func():
		var g = Grp.new()
		gun_grp.add(g)
		return g
	var p_rifle = prop.call()
	box.call(0.5, 0.72, 2.6, gun, 0.0, 0.0, 0.6, p_rifle, true)
	box.call(0.42, 0.52, 1.5, gun, 0.0, -0.02, 2.2, p_rifle)
	cyl.call(0.12, 0.12, 1.6, gun, 0.0, 0.12, 3.6, p_rifle, PI / 2.0)
	box.call(0.08, 0.3, 0.12, gun, 0.0, 0.36, 3.3, p_rifle)
	box.call(0.1, 0.24, 0.5, gun, 0.0, 0.42, 0.2, p_rifle)
	box.call(0.26, 0.95, 0.55, gun, 0.0, -0.72, 1.0, p_rifle).rotation.x = 0.18
	box.call(0.38, 0.6, 1.3, gun, 0.0, -0.08, -1.15, p_rifle)
	box.call(0.28, 0.7, 0.4, gun, 0.0, -0.6, -0.1, p_rifle).rotation.x = 0.25
	var p_pistol = prop.call()
	box.call(0.32, 0.38, 1.35, gun, 0.0, 0.3, 1.9, p_pistol, true)
	box.call(0.3, 0.3, 1.05, gun, 0.0, 0.02, 1.85, p_pistol)
	box.call(0.28, 0.85, 0.42, gun, 0.0, -0.42, 1.45, p_pistol).rotation.x = 0.2
	box.call(0.07, 0.16, 0.1, gun, 0.0, 0.56, 2.4, p_pistol)
	var p_shotgun = prop.call()
	box.call(0.46, 0.6, 1.5, gun, 0.0, 0.0, 0.3, p_shotgun, true)
	cyl.call(0.16, 0.16, 3.4, gun, 0.0, 0.14, 2.2, p_shotgun, PI / 2.0)
	cyl.call(0.11, 0.11, 2.6, gun, 0.0, -0.16, 2.0, p_shotgun, PI / 2.0)
	box.call(0.5, 0.44, 0.9, wood, 0.0, -0.18, 2.3, p_shotgun)
	box.call(0.42, 0.62, 1.25, wood, 0.0, -0.1, -1.05, p_shotgun)
	var p_launcher = prop.call()
	cyl.call(0.42, 0.42, 2.8, gun, 0.0, 0.05, 1.7, p_launcher, PI / 2.0, true)
	cyl.call(0.5, 0.5, 0.4, dark, 0.0, 0.05, 3.15, p_launcher, PI / 2.0)
	box.call(0.55, 0.7, 1.0, gun, 0.0, -0.05, 0.1, p_launcher)
	box.call(0.28, 0.65, 0.4, gun, 0.0, -0.58, 0.5, p_launcher).rotation.x = 0.25
	box.call(0.1, 0.35, 0.3, gun, 0.0, 0.5, 0.6, p_launcher)
	var p_medkit = prop.call()
	box.call(1.5, 1.05, 1.15, white, -0.65, -1.5, -0.2, p_medkit, true)
	box.call(0.9, 0.14, 0.3, cross, -0.65, -0.95, -0.2, p_medkit)
	box.call(0.3, 0.14, 0.9, cross, -0.65, -0.95, -0.2, p_medkit)
	var chrome = mat.call(0xc3c9cf, 45.0)
	var olive = mat.call(0x4f5731)
	var band = mat.call(0xc9a227)
	var shell_red = mat.call(0x8e2f23)
	var p_pistol3 = prop.call()
	box.call(0.5, 0.56, 2.6, chrome, 0.0, 0.26, 1.6, p_pistol3, true)
	box.call(0.34, 0.2, 2.5, gun, 0.0, 0.62, 1.55, p_pistol3)
	box.call(0.4, 0.34, 1.5, chrome, 0.0, -0.05, 1.5, p_pistol3)
	box.call(0.52, 0.1, 0.12, dark, 0.0, 0.5, 2.62, p_pistol3)
	box.call(0.52, 0.1, 0.12, dark, 0.0, 0.5, 2.4, p_pistol3)
	box.call(0.3, 0.95, 0.5, dark, 0.0, -0.62, 1.05, p_pistol3).rotation.x = 0.22
	box.call(0.1, 0.34, 0.62, gun, 0.0, -0.28, 1.62, p_pistol3)
	box.call(0.12, 0.2, 0.16, gun, 0.0, 0.3, 0.42, p_pistol3)
	box.call(0.08, 0.18, 0.12, dark, 0.0, 0.66, 0.5, p_pistol3)
	box.call(0.08, 0.2, 0.12, dark, 0.0, 0.68, 2.72, p_pistol3)
	var p_shotgun3 = prop.call()
	box.call(0.52, 0.68, 1.7, gun, 0.0, 0.0, 0.2, p_shotgun3, true)
	cyl.call(0.18, 0.18, 4.2, gun, 0.0, 0.16, 2.5, p_shotgun3, PI / 2.0)
	cyl.call(0.2, 0.2, 0.34, dark, 0.0, 0.16, 4.5, p_shotgun3, PI / 2.0)
	cyl.call(0.13, 0.13, 3.6, gun, 0.0, -0.18, 2.3, p_shotgun3, PI / 2.0)
	box.call(0.3, 0.08, 0.5, dark, 0.0, 0.42, 1.4, p_shotgun3)
	box.call(0.3, 0.08, 0.5, dark, 0.0, 0.42, 2.1, p_shotgun3)
	box.call(0.3, 0.08, 0.5, dark, 0.0, 0.42, 2.8, p_shotgun3)
	box.call(0.56, 0.5, 1.05, dark, 0.0, -0.2, 2.6, p_shotgun3)
	box.call(0.14, 0.3, 0.5, shell_red, 0.34, 0.14, -0.1, p_shotgun3)
	box.call(0.46, 0.66, 1.4, wood, 0.0, -0.12, -1.2, p_shotgun3)
	box.call(0.5, 0.72, 0.22, dark, 0.0, -0.12, -1.95, p_shotgun3)
	var p_rifle3 = prop.call()
	box.call(0.72, 0.9, 2.2, gun, 0.0, -0.05, -0.5, p_rifle3, true)
	cyl.call(0.5, 0.55, 1.3, dark, 0.0, 0.05, 0.9, p_rifle3, PI / 2.0)
	for i2 in 6:
		var a = i2 * PI / 3.0
		cyl.call(0.09, 0.09, 3.4, gun, cos(a) * 0.28, 0.05 + sin(a) * 0.28, 3.0, p_rifle3, PI / 2.0)
	cyl.call(0.4, 0.4, 0.22, dark, 0.0, 0.05, 4.0, p_rifle3, PI / 2.0)
	cyl.call(0.42, 0.42, 0.22, dark, 0.0, 0.05, 2.2, p_rifle3, PI / 2.0)
	box.call(0.5, 0.9, 0.9, dark, 0.0, -0.95, -0.55, p_rifle3)
	box.call(0.24, 0.6, 0.34, gun, 0.0, -0.62, -1.2, p_rifle3).rotation.x = 0.25
	box.call(0.2, 0.7, 0.3, gun, 0.0, -0.7, 1.5, p_rifle3)
	box.call(0.16, 0.24, 1.2, gun, 0.0, 0.62, -0.5, p_rifle3)
	var p_launcher3 = prop.call()
	cyl.call(0.5, 0.5, 7.0, olive, 0.95, 2.45, -1.0, p_launcher3, PI / 2.0, true)
	cyl.call(0.62, 0.58, 0.55, dark, 0.95, 2.45, 2.35, p_launcher3, PI / 2.0)
	cyl.call(0.58, 0.7, 0.6, dark, 0.95, 2.45, -4.35, p_launcher3, PI / 2.0)
	cyl.call(0.52, 0.52, 0.35, band, 0.95, 2.45, 1.5, p_launcher3, PI / 2.0)
	box.call(0.32, 0.42, 1.05, dark, 0.95, 3.15, 0.3, p_launcher3)
	box.call(0.26, 0.62, 0.3, gun, 0.95, 1.75, 0.15, p_launcher3)
	box.call(0.26, 0.56, 0.3, gun, 0.95, 1.8, 1.4, p_launcher3)
	props = {
		rifle = p_rifle, pistol = p_pistol, shotgun = p_shotgun, launcher = p_launcher, medkit = p_medkit,
		pistol3 = p_pistol3, shotgun3 = p_shotgun3, rifle3 = p_rifle3, launcher3 = p_launcher3,
	}
	for k in props:
		props[k].visible = false
	p_rifle.visible = true
	prop_key = "rifle"
	var steel = mat.call(0xc9d3dc, 60.0)
	blade_mat = steel
	var build_knife = func(sh, reverse):
		var piv = Grp.new()
		piv.position = Vector3(sh.x, sh.y, sh.z)
		piv.rotation_order = EULER_ORDER_YXZ
		upper_g.add(piv)
		var kg = Grp.new()
		kg.position = Vector3(0.0, KNIFE_GRIP.y, KNIFE_GRIP.z)
		if reverse:
			kg.rotation.x = PI
		piv.add(kg)
		box.call(0.17, 0.2, 0.16, dark, 0.0, 0.0, -0.36, kg)
		box.call(0.18, 0.23, 0.62, dark, 0.0, 0.0, 0.0, kg)
		box.call(0.2, 0.25, 0.1, rubber, 0.0, 0.0, -0.14, kg)
		box.call(0.2, 0.25, 0.1, rubber, 0.0, 0.0, 0.14, kg)
		box.call(0.46, 0.14, 0.14, gun, 0.0, 0.0, 0.4, kg)
		box.call(0.09, 0.32, 1.5, steel, 0.0, 0.0, 1.22, kg, true)
		box.call(0.11, 0.08, 1.0, dark, 0.0, 0.02, 1.15, kg)
		var tip_geo = Geo.cone(0.22, 0.6, 4.0)
		tip_geo.rotate_x(PI / 2.0)
		tip_geo.scale(0.4, 1.0, 1.0)
		mk.call(tip_geo, steel, 0.0, 0.0, 2.24, kg, false)
		piv.visible = false
		return piv
	knife_r = build_knife.call(SHOULDER.get("R"), false)
	knife_l = build_knife.call(SHOULDER.get("L"), true)
	var mk_swoosh = func(sh):
		var m = Mtl.basic({color = 0xd8ecf4, transparent = true, opacity = 0.0, side = Mtl.DOUBLE_SIDE, depthWrite = false})
		var mesh = Msh.new(Geo.ring(1.0, 3.3, 16.0, 1.0, 0.0, 1.0), m)
		mesh.rotation.x = -PI / 2.0
		var grp = Grp.new()
		grp.position = Vector3(sh.x, 7.7, sh.z)
		grp.add(mesh)
		grp.visible = false
		upper_g.add(grp)
		return {grp = grp, m = m}
	var sw_r = mk_swoosh.call(SHOULDER.get("R"))
	var sw_l = mk_swoosh.call(SHOULDER.get("L"))
	swoosh_r = sw_r.get("grp")
	swoosh_mat_r = sw_r.get("m")
	swoosh_l = sw_l.get("grp")
	swoosh_mat_l = sw_l.get("m")
	var a_plate = mat.call(0x6a7178, 32.0)
	var a_trim = mat.call(0x373d44, 22.0)
	var a_dark = mat.call(0x4a5057, 30.0)
	var a_red = mat.call(0x8e2f23, 26.0)
	var a_white = mat.call(0xd8d2c4, 24.0)
	var a_amber = mat.call(0xc8862c, 18.0)
	var a_glow = Mtl.phong({color = 0x3a2c14, emissive = 0xffb03b, emissiveIntensity = 0.5, shininess = 40.0, specular = 0x1c1a16})
	armor_plate_mats = [a_plate, a_trim, a_dark, a_red, a_white, a_amber]
	armor_glow_mat = a_glow
	armor_nodes = [[], [], []]
	var reg = func(lv, node):
		node.visible = false
		armor_nodes[lv].append(node)
		return node
	var plate = func(lv, w, h, d, m, x, y, z, parent, rx = null, ry = null, rz = null):
		var b = box.call(w, h, d, m, x, y, z, parent)
		if rx:
			b.rotation.x = rx
		if ry:
			b.rotation.y = ry
		if rz:
			b.rotation.z = rz
		return reg.call(lv, b)
	var sh = [{s = -1.0, p = SHOULDER.get("L")}, {s = 1.0, p = SHOULDER.get("R")}]
	plate.call(0.0, 1.9, 1.4, 0.34, a_plate, 0.0, 8.35, 1.22, upper_g)
	plate.call(0.0, 1.9, 0.42, 0.3, a_trim, 0.0, 9.08, 1.12, upper_g, -0.55)
	plate.call(0.0, 1.62, 0.5, 0.3, a_plate, 0.0, 7.5, 1.16, upper_g, 0.38)
	plate.call(0.0, 0.72, 0.5, 0.28, a_trim, -0.78, 9.3, 0.95, upper_g, 0.0, 0.0, 0.55)
	plate.call(0.0, 0.72, 0.5, 0.28, a_trim, 0.78, 9.3, 0.95, upper_g, 0.0, 0.0, -0.55)
	for _e1 in sh:
		var s = _e1.get("s")
		var p = _e1.get("p")
		plate.call(0.0, 1.2, 0.3, 1.3, a_plate, p.x + s * 0.16, p.y + 0.5, p.z, upper_g, 0.0, 0.0, -s * 0.26)
		plate.call(0.0, 0.98, 0.28, 1.1, a_trim, p.x + s * 0.1, p.y + 0.8, p.z, upper_g, 0.0, 0.0, -s * 0.2)
	plate.call(0.0, 0.62, 1.5, 0.34, a_plate, -0.06, -1.3, 0.5, hip_l)
	plate.call(0.0, 0.62, 1.5, 0.34, a_plate, 0.06, -1.3, 0.5, hip_r)
	plate.call(0.0, 0.5, 0.2, 0.12, a_amber, 0.52, 8.85, 1.45, upper_g)
	for _e1 in sh:
		var s = _e1.get("s")
		var p = _e1.get("p")
		plate.call(1.0, 1.55, 0.34, 1.45, a_plate, p.x + s * 0.42, p.y + 0.62, p.z, upper_g, 0.0, 0.0, -s * 0.34)
		plate.call(1.0, 1.38, 0.32, 1.3, a_trim, p.x + s * 0.32, p.y + 0.98, p.z, upper_g, 0.0, 0.0, -s * 0.28)
		plate.call(1.0, 1.12, 0.3, 1.1, a_plate, p.x + s * 0.2, p.y + 1.28, p.z, upper_g, 0.0, 0.0, -s * 0.22)
	plate.call(1.0, 1.85, 2.0, 0.25, a_plate, 0.0, 8.3, -1.78, upper_g)
	plate.call(1.0, 0.68, 2.3, 0.5, a_trim, 0.0, 8.5, -2.02, upper_g)
	reg.call(1.0, cyl.call(0.3, 0.3, 1.5, a_plate, -0.95, 8.2, -2.05, upper_g, 0.0))
	reg.call(1.0, cyl.call(0.3, 0.3, 1.5, a_plate, 0.95, 8.2, -2.05, upper_g, 0.0))
	plate.call(1.0, 1.45, 0.75, 0.4, a_plate, 0.0, 5.95, 0.85, avatar_group)
	plate.call(1.0, 0.8, 0.9, 0.36, a_trim, -1.0, 5.8, 0.7, avatar_group, 0.0, 0.0, 0.3)
	plate.call(1.0, 0.8, 0.9, 0.36, a_trim, 1.0, 5.8, 0.7, avatar_group, 0.0, 0.0, -0.3)
	plate.call(1.0, 0.56, 1.3, 0.3, a_plate, 0.0, -1.35, 0.5, knee_l)
	plate.call(1.0, 0.56, 1.3, 0.3, a_plate, 0.0, -1.35, 0.5, knee_r)
	plate.call(1.0, 1.6, 0.4, 0.35, a_trim, 0.0, 11.02, 0.88, head_g)
	plate.call(1.0, 0.3, 0.5, 0.75, a_plate, -1.02, 10.85, 0.15, head_g, 0.0, 0.3, 0.0)
	plate.call(1.0, 0.3, 0.5, 0.75, a_plate, 1.02, 10.85, 0.15, head_g, 0.0, -0.3, 0.0)
	plate.call(1.0, 0.44, 1.25, 0.12, a_red, -0.42, 8.35, 1.44, upper_g)
	plate.call(1.0, 0.44, 1.25, 0.12, a_white, 0.02, 8.35, 1.44, upper_g)
	reg.call(2.0, cyl.call(1.02, 1.24, 0.62, a_dark, 0.0, 9.62, 0.0, upper_g, 0.0))
	plate.call(2.0, 0.9, 0.7, 0.3, a_dark, -0.92, 9.95, 0.15, upper_g, 0.0, 0.0, 0.6)
	plate.call(2.0, 0.9, 0.7, 0.3, a_dark, 0.92, 9.95, 0.15, upper_g, 0.0, 0.0, -0.6)
	plate.call(2.0, 0.62, 2.7, 0.62, a_dark, 0.0, 8.6, -2.25, upper_g)
	for i2 in 4:
		plate.call(2.0, 0.34, 0.34, 0.34, a_glow, 0.0, 7.5 + i2 * 0.72, -2.6, upper_g)
	for _e1 in sh:
		var s = _e1.get("s")
		var p = _e1.get("p")
		plate.call(2.0, 0.36, 0.55, 1.35, a_dark, p.x + s * 0.24, p.y + 1.58, p.z, upper_g, 0.0, 0.0, -s * 0.18)
		plate.call(2.0, 1.05, 0.16, 1.2, a_amber, p.x + s * 0.44, p.y + 1.4, p.z, upper_g, 0.0, 0.0, -s * 0.28)
		plate.call(2.0, 0.5, 0.12, 0.5, a_glow, p.x + s * 0.72, p.y + 1.3, p.z + 0.5, upper_g)
	plate.call(2.0, 0.5, 0.5, 0.16, a_glow, 0.0, 8.62, 1.58, upper_g)
	plate.call(2.0, 0.16, 1.5, 0.12, a_amber, -0.74, 8.3, 1.54, upper_g)
	plate.call(2.0, 0.16, 1.5, 0.12, a_amber, 0.74, 8.3, 1.54, upper_g)
	plate.call(2.0, 0.34, 0.66, 0.9, a_dark, -1.14, 10.55, 0.08, head_g)
	plate.call(2.0, 0.34, 0.66, 0.9, a_dark, 1.14, 10.55, 0.08, head_g)
	plate.call(2.0, 1.15, 0.2, 0.12, a_glow, 0.0, 10.62, 1.12, head_g)
	plate.call(2.0, 0.18, 0.5, 1.7, a_dark, 0.0, 11.5, -0.15, head_g, 0.15)
	plate.call(2.0, 0.1, 0.2, 1.5, a_amber, 0.0, 11.78, -0.12, head_g, 0.15)
	var d = Tex.dress_avatar({
		group = avatar_group, upper = upper_g, head = head_g, hipL = hip_l, hipR = hip_r, kneeL = knee_l,
		kneeR = knee_r, handL = hand_l, handR = hand_r, armUpL = arm_up_l, armUpR = arm_up_r,
		armLoL = arm_lo_l, armLoR = arm_lo_r, elbowL = elbow_l, elbowR = elbow_r, props = props,
		knifeL = knife_l, knifeR = knife_r, armor = armor_nodes, glow = a_glow,
	})
	arm_up_l = d.get("armUpL")
	arm_up_r = d.get("armUpR")
	arm_lo_l = d.get("armLoL")
	arm_lo_r = d.get("armLoR")
	elbow_l = d.get("elbowL")
	elbow_r = d.get("elbowR")
	armor_nodes = d.get("armor")
	armor_plate_mats = d.get("plates")
	blade_mat = d.get("blade")
	sc.add(avatar_group)
	marker = Msh.new(St.GEO.get("ring"), Mtl.basic({color = 0x6fd26a, transparent = true, opacity = 0.85, side = Mtl.DOUBLE_SIDE, depthWrite = false}))
	marker.rotation.x = -PI / 2.0
	marker.visible = false
	sc.add(marker)


static func show_move_marker(x, y, z):
	if not marker:
		return
	marker.position = Vector3(x, y + 0.5, z)
	marker.visible = true
	marker_t = 0.0


static func hide_move_marker():
	if marker:
		marker.visible = false


static func clear_armor_flash():
	if armor_plate_mats != null:
		for m in armor_plate_mats:
			m.emissive = Color(0.0, 0.0, 0.0)


static func update_armor_fx(dt, lvl):
	if armor_equip_t > 0.0:
		armor_equip_t = maxf(0.0, armor_equip_t - dt / ARMOR_EQUIP_SEC)
		var k = armor_equip_t
		var s = 1.0 + 0.18 * k * k
		for i in armor_nodes.size():
			if i < lvl:
				for n in armor_nodes[i]:
					n.scale = Vector3.ONE * s
		for m in armor_plate_mats:
			m.emissive = Color(k * 0.55, k * 0.34, k * 0.1)
		if armor_equip_t == 0.0:
			for i in armor_nodes.size():
				for n in armor_nodes[i]:
					n.scale = Vector3.ONE * 1.0
			clear_armor_flash()
	if not armor_glow_mat:
		return
	if lvl < 3.0:
		armor_glow_mat.emissiveIntensity = 0.5
		return
	armor_pulse += dt
	var k = 0.5 + 0.22 * sin(armor_pulse * 2.2)
	var dur = float(St.player.get("armor")) / St.player.get("armorMax") if St.player.get("armorMax", NAN) > 0.0 else 0.0
	if dur < ARMOR_FAIL_FRAC:
		var f = sin(armor_pulse * 17.0) * sin(armor_pulse * 6.3)
		k *= 0.3 + 0.7 * maxf(0.0, f)
	armor_glow_mat.emissiveIntensity = minf(ARMOR_EMIS_MAX, k)


static func show_melee_gear(on):
	if knife_r:
		knife_r.visible = Kit.truthy(on)
	if knife_l:
		knife_l.visible = Kit.truthy(on)
	if not on:
		if swoosh_r:
			swoosh_r.visible = false
		if swoosh_l:
			swoosh_l.visible = false


static func knife_arc(u, s, down):
	var p0 = -0.6 if down else 0.46
	var p1 = 0.4 if down else -0.34
	var y0 = 1.42
	var y1 = -1.48
	var r0 = 0.5
	var r1 = -0.58
	if u <= 0.0:
		var a = clamp01(1.0 + u * 2.2)
		return {yaw = y0 * s * a, pitch = p0 * a, roll = r0 * s * a, sw = 0.0}
	if u >= 1.0:
		var t = u - 1.0
		var d = exp(-5.5 * t)
		var ov = 0.26 * d * cos(t * 14.0)
		return {
			yaw = (y1 - 0.2 * d + ov) * s, pitch = p1 * (1.0 - 0.25 * (1.0 - d)),
			roll = r1 * s * (1.0 - 0.2 * (1.0 - d)), sw = maxf(0.0, 0.5 * (1.0 - t / 0.5)),
		}
	var e = u * u
	return {yaw = (y0 + (y1 - y0) * e) * s, pitch = p0 + (p1 - p0) * e, roll = (r0 + (r1 - r0) * e) * s, sw = e * 0.5}


static func knife_hand_target(sh, pitch, yaw):
	var gy0 = KNIFE_GRIP.y
	var gz0 = KNIFE_GRIP.z
	var cp = cos(pitch)
	var sp = sin(pitch)
	var y1 = gy0 * cp - gz0 * sp
	var z1 = gy0 * sp + gz0 * cp
	var cy = cos(yaw)
	var sy = sin(yaw)
	return {x = sh.x + z1 * sy, y = sh.y + y1, z = sh.z + z1 * cy}


static func flash_melee_blades():
	blade_flash = 1.0


static func play_avatar_death(dirx, dirz):
	var d = Kit.hypot(dirx, dirz)
	death_dir_x = dirx / d if d > 0.0001 else 0.0
	death_dir_z = dirz / d if d > 0.0001 else 1.0
	death_t = 0.0
	death_phase = "impact"
	death_spin = -1.0 if Kit.rnd() < 0.5 else 1.0
	death_hand0 = {
		lx = hand_l.position.x, ly = hand_l.position.y, lz = hand_l.position.z, rx = hand_r.position.x,
		ry = hand_r.position.y, rz = hand_r.position.z,
	} if hand_l and hand_r else null


static func avatar_death_phase():
	return death_phase


static func set_avatar_rappel(on, k = 0.0, yaw = 0.0):
	if on and not rappel_active:
		rappel_clock = 0.0
	rappel_active = not (not on)
	rappel_k = k
	rappel_yaw = yaw


static func pose_rappel(dt):
	rappel_clock += dt
	var s = sin(rappel_clock * 2.2)
	var s2 = sin(rappel_clock * 1.3)
	var land = (rappel_k - 0.82) / 0.18 if rappel_k > 0.82 else 0.0
	avatar_group.rotation = Vector3(0.0, rappel_yaw + s2 * 0.12, s * 0.05)
	leg_yaw = rappel_yaw
	upper_g.rotation = Vector3(-0.08, s2 * 0.18, s * 0.06)
	upper_g.position = Vector3(0.0, 0.0, 0.0)
	var lp = minf(1.0, dt * 6.0)
	lerp_head_pitch(0.34, lp)
	head_g.rotation.y += (s2 * 0.18 - head_g.rotation.y) * lp
	hip_l.rotation.x = 0.3 + s * 0.12 + land * 0.3
	hip_r.rotation.x = 0.26 - s * 0.12 + land * 0.3
	knee_l.rotation.x = 0.5 + land * 0.6
	knee_r.rotation.x = 0.46 + land * 0.6
	hip_l.rotation.z = 0.05
	hip_r.rotation.z = -0.05
	knee_l.rotation.z = 0.0
	knee_r.rotation.z = 0.0
	place_arm("R", 0.7, 12.0 + s * 0.25, 1.3)
	place_arm("L", -0.7, 12.2 - s * 0.25, 1.1)
	if props != null and prop_key != "__rappel":
		for q in props:
			props[q].visible = false
		show_melee_gear(false)
		prop_key = "__rappel"


static func lerp_(a, b, t):
	return a + (b - a) * t


static func mix_hands(a, b, t):
	return {
		lx = lerp_(a.get("lx"), b.get("lx"), t), ly = lerp_(a.get("ly"), b.get("ly"), t),
		lz = lerp_(a.get("lz"), b.get("lz"), t), rx = lerp_(a.get("rx"), b.get("rx"), t),
		ry = lerp_(a.get("ry"), b.get("ry"), t), rz = lerp_(a.get("rz"), b.get("rz"), t),
	}


static func release_gun(feet_y):
	if gun_fly != null or not gun_grp_ref or not avatar_group:
		return
	var sc = avatar_group.get("parent")
	if not sc:
		return
	_wp = gun_grp_ref.world_pos()
	sc.add(gun_grp_ref)
	gun_grp_ref.position = _wp
	gun_grp_ref.rotation = Vector3(0.0, leg_yaw, 0.0)
	var sx = death_dir_z
	var sz = -death_dir_x
	var side = (Kit.rnd() - 0.5) * 2.0
	gun_fly = {
		vx = death_dir_x * 15.0 + sx * side * 11.0, vy = 29.0, vz = death_dir_z * 15.0 + sz * side * 11.0,
		wx = 6.0 + Kit.rnd() * 4.0, wy = 3.0 + Kit.rnd() * 3.0, wz = 5.0 + Kit.rnd() * 4.0,
		restY = feet_y + 0.45, bounced = false, landed = false,
	}


static func update_gun_fly(dt):
	if gun_fly == null or gun_fly.get("landed") or not gun_grp_ref:
		return
	var g = Kit.or_((Cfg.data.player.get("gravity") if Kit.truthy(Cfg.data.get("player")) else null), 70.0)
	gun_fly.vy -= g * dt
	gun_grp_ref.position.x += gun_fly.get("vx") * dt
	gun_grp_ref.position.y += gun_fly.get("vy") * dt
	gun_grp_ref.position.z += gun_fly.get("vz") * dt
	gun_grp_ref.rotation.x += gun_fly.get("wx") * dt
	gun_grp_ref.rotation.y += gun_fly.get("wy") * dt
	gun_grp_ref.rotation.z += gun_fly.get("wz") * dt
	if gun_grp_ref.position.y > gun_fly.get("restY", NAN):
		return
	gun_grp_ref.position.y = gun_fly.get("restY")
	if not gun_fly.get("bounced"):
		gun_fly.bounced = true
		gun_fly.vy = -gun_fly.get("vy") * 0.3
		gun_fly.vx *= 0.42
		gun_fly.vz *= 0.42
		gun_fly.wx *= 0.4
		gun_fly.wy *= 0.55
		gun_fly.wz *= 0.4
		return
	gun_fly.landed = true
	gun_grp_ref.rotation = Vector3(0.05, gun_grp_ref.rotation.y, 1.35 * (1.0 if death_spin > 0.0 else -1.0))


static func pose_death(dt, feet_y):
	death_t += dt
	var t = death_t
	var ph = null
	var u = null
	if t < D_IMPACT:
		ph = "impact"
		u = t / D_IMPACT
	elif t < D_IMPACT + D_BUCKLE:
		ph = "buckle"
		u = (t - D_IMPACT) / D_BUCKLE
	elif t < D_IMPACT + D_BUCKLE + D_FALL:
		ph = "fall"
		u = (t - D_IMPACT - D_BUCKLE) / D_FALL
	elif t < D_TOTAL:
		ph = "settle"
		u = (t - D_IMPACT - D_BUCKLE - D_FALL) / D_SETTLE
	else:
		ph = "still"
		u = 1.0
	death_phase = ph
	var fall = null
	var sink = null
	var spin = null
	var roll = null
	var torso_x = null
	var head_p = null
	var head_y = null
	var hip_lx = null
	var hip_rx = null
	var knee_lx = null
	var knee_rx = null
	var hand = DH_LIMP
	var hand_mix = 1.0
	var jig = 0.0
	if ph == "impact":
		var s = sin(u * HALF_PI)
		fall = -0.3 * s
		sink = 0.4 * s
		spin = 0.42 * s * death_spin
		roll = 0.0
		torso_x = -0.62 * s
		head_p = -0.62 * s
		head_y = 0.0
		hip_lx = -0.14 * s
		hip_rx = 0.1 * s
		knee_lx = 0.1
		knee_rx = 0.06
		hand = DH_THROWN
		hand_mix = smoothstep_(u * 1.6)
	elif ph == "buckle":
		var e = smoothstep_(u)
		fall = lerp_(-0.3, 0.42, e * e)
		sink = lerp_(0.4, BUCKLE_Y, e)
		spin = death_spin * lerp_(0.42, 0.18, e)
		roll = 0.0
		torso_x = lerp_(-0.62, 0.52, e)
		head_p = lerp_(-0.62, 0.55, e)
		head_y = 0.22 * e * death_spin
		hip_lx = -0.14 - 0.55 * e
		hip_rx = 0.1 + 0.42 * e
		knee_lx = 0.1 + 1.55 * e
		knee_rx = 0.06 + 1.02 * e
		hand = mix_hands(DH_THROWN, DH_BRACE, e)
		hand_mix = 1.0
	elif ph == "fall":
		var a = u * u
		fall = lerp_(0.42, HALF_PI + 0.14, a)
		sink = lerp_(BUCKLE_Y, LIE_Y, a)
		spin = death_spin * 0.18
		roll = 0.3 * a
		torso_x = lerp_(0.52, 0.14, a)
		head_p = lerp_(0.55, 0.1, a)
		head_y = death_spin * lerp_(0.22, 0.52, a)
		hip_lx = -0.69 + 0.35 * a
		hip_rx = 0.52 - 0.28 * a
		knee_lx = 1.65 - 0.85 * a
		knee_rx = 1.08 - 0.62 * a
		hand = mix_hands(DH_BRACE, DH_LIMP, a)
		hand_mix = 1.0
	else:
		var d = 0.0 if ph == "still" else exp(-5.5 * u)
		fall = HALF_PI + 0.14 * d * cos(u * 17.0)
		sink = LIE_Y + 0.32 * d * maxf(0.0, sin(u * 13.0))
		spin = death_spin * 0.18
		roll = 0.3 + 0.12 * (1.0 - d)
		torso_x = 0.06 + 0.08 * d + 0.1 * d * sin(u * 11.0)
		head_p = lerp_(0.26, 0.1, d)
		head_y = death_spin * (0.52 + 0.1 * (1.0 - d))
		hip_lx = -0.34
		hip_rx = 0.24
		jig = 0.16 * d * sin(u * 21.0)
		knee_lx = 0.8 - 0.18 * (1.0 - d) + jig
		knee_rx = 0.46 - 0.16 * (1.0 - d) - jig
	dbg_fall = fall
	dbg_roll = roll
	dbg_sink = sink
	avatar_group.position = Vector3(Rig.camera.position.x, feet_y + sink, Rig.camera.position.z)
	avatar_group.rotation = Vector3(0.0, leg_yaw + spin, 0.0)
	_tumble_axis = Vector3(death_dir_z, 0.0, -death_dir_x)
	_q_t = Quaternion(_tumble_axis, fall)
	avatar_group.quaternion = _q_t * avatar_group.quaternion
	if roll:
		_roll_axis = Vector3(death_dir_x, 0.0, death_dir_z)
		_q_r = Quaternion(_roll_axis, roll * death_spin)
		avatar_group.quaternion = _q_r * avatar_group.quaternion
	var tw_decay = maxf(0.0, 1.0 - t / (D_IMPACT + D_BUCKLE * 0.6))
	upper_g.rotation = Vector3(torso_x, twist_cur * tw_decay, 0.0)
	upper_g.position.y = 0.0
	head_g.rotation.y = head_y + head_yaw_cur * tw_decay
	lerp_head_pitch(head_p, 1.0)
	hip_l.rotation.x = hip_lx
	hip_r.rotation.x = hip_rx
	knee_l.rotation.x = knee_lx
	knee_r.rotation.x = knee_rx
	hip_l.rotation.z = 0.0
	hip_r.rotation.z = 0.0
	if props != null and prop_key != "__dead":
		var held = prop_key if Kit.at(props, prop_key) else ""
		for q in props:
			props[q].visible = q == held
		show_melee_gear(false)
		prop_key = "__dead"
		if held:
			release_gun(feet_y)
		elif gun_grp_ref:
			gun_grp_ref.visible = false
	update_gun_fly(dt)
	var lx = hand.get("lx")
	var ly = hand.get("ly")
	var lz = hand.get("lz")
	var rx = hand.get("rx")
	var ry = hand.get("ry")
	var rz = hand.get("rz")
	if hand_mix < 1.0 and death_hand0 != null:
		lx = lerp_(death_hand0.get("lx"), lx, hand_mix)
		ly = lerp_(death_hand0.get("ly"), ly, hand_mix)
		lz = lerp_(death_hand0.get("lz"), lz, hand_mix)
		rx = lerp_(death_hand0.get("rx"), rx, hand_mix)
		ry = lerp_(death_hand0.get("ry"), ry, hand_mix)
		rz = lerp_(death_hand0.get("rz"), rz, hand_mix)
	place_arm("R", rx, ry + jig, rz)
	place_arm("L", lx, ly - jig, lz)


static func reset_avatar_death():
	set_avatar_electric_hit(0.0)
	electric_roll = 0.0
	electric_pitch = electric_roll
	rappel_active = false
	radio_pose_active = false
	vehicle_pose_active = false
	vehicle_pose_height = 0.0
	carried_pose = false
	vehicle_lean_target = 0.0
	vehicle_lean = 0.0
	vehicle_lean_vel = 0.0
	lean_cage = 0.0
	set_avatar_mission_case(false)
	if hip_l:
		hip_l.visible = true
	if hip_r:
		hip_r.visible = true
	radio_pose_gesture = "gibranCall"
	radio_pose_progress = 0.0
	radio_pose_t = 0.0
	radio_pose_dbg = {
		active = false, yaw = 0.0, gesture = "", progress = 0.0, t = 0.0, leftY = 0.0, rightY = 0.0,
		gunPitch = 0.0, torsoPitch = 0.0, headYaw = 0.0, bodyY = 0.0,
	}
	death_t = -1.0
	death_phase = "none"
	death_hand0 = null
	dbg_fall = 0.0
	dbg_roll = 0.0
	dbg_sink = 0.0
	land_t = 0.0
	dodge_prev = false
	if upper_g:
		upper_g.rotation.x = 0.0
		upper_g.rotation.z = 0.0
		upper_g.position.y = 0.0
	if gun_fly != null and gun_grp_ref and upper_g:
		upper_g.add(gun_grp_ref)
	gun_fly = null
	if gun_grp_ref:
		gun_grp_ref.visible = true
	prop_key = ""
	afk_t = 0.0
	afk_mode = "none"
	afk_pose_t = 0.0
	if gun_grp_ref:
		gun_grp_ref.position = Vector3(GUN_OFF.x, GUN_OFF.y, GUN_OFF.z)
		gun_grp_ref.rotation = Vector3(0.0, 0.0, 0.0)
	if head_g:
		head_g.rotation.x = 0.0
		head_g.position = Vector3(0.0, 0.0, 0.0)
	if avatar_group:
		avatar_group.visible = true


static func place_seg(mesh, ax, ay, az, bx, by, bz):
	_seg_dir = Vector3(bx - ax, by - ay, bz - az)
	var len_ = Kit.or_(_seg_dir.length(), 0.001)
	mesh.position = Vector3((ax + bx) / 2.0, (ay + by) / 2.0, (az + bz) / 2.0)
	_seg_dir = _seg_dir * (1.0 / len_)
	mesh.quaternion = Quaternion(_y_unit, _seg_dir)
	mesh.scale = Vector3(1.0, len_, 1.0)


static func place_arm(side, hx, hy, hz):
	var s = SHOULDER[side]
	var dx = hx - s.x
	var dy = hy - s.y
	var dz = hz - s.z
	var d = Kit.or_(Kit.hypot(dx, dy, dz), 0.001)
	var slack = maxf(0.0, 3.45 - d)
	var out = (-1.0 if side == "L" else 1.0) * (0.12 + slack * 0.22)
	var ex = s.x + dx * 0.5 + out
	var ey = s.y + dy * 0.5 - (0.3 + slack * 0.6)
	var ez = s.z + dz * 0.5 - 0.1
	if side == "L":
		place_seg(arm_up_l, s.x, s.y, s.z, ex, ey, ez)
		place_seg(arm_lo_l, ex, ey, ez, hx, hy, hz)
		elbow_l.position = Vector3(ex, ey, ez)
		hand_l.position = Vector3(hx, hy, hz)
	else:
		place_seg(arm_up_r, s.x, s.y, s.z, ex, ey, ez)
		place_seg(arm_lo_r, ex, ey, ez, hx, hy, hz)
		elbow_r.position = Vector3(ex, ey, ez)
		hand_r.position = Vector3(hx, hy, hz)


static func set_avatar_radio_pose(on, yaw = 0.0, gesture = "gibranCall", progress = 0.0):
	if yaw == null:
		yaw = 0.0
	if gesture == null:
		gesture = "gibranCall"
	var active = not (not on)
	if not active or gesture != radio_pose_gesture:
		radio_pose_t = 0.0
	radio_pose_active = active
	radio_pose_yaw = yaw
	radio_pose_gesture = gesture
	radio_pose_progress = maxf(0.0, minf(1.0, progress))
	radio_pose_dbg.active = radio_pose_active
	radio_pose_dbg.yaw = yaw
	radio_pose_dbg.gesture = gesture if active else ""
	radio_pose_dbg.progress = radio_pose_progress


static func set_avatar_vehicle_pose(on, height = 10.2):
	if height == null:
		height = 10.2
	vehicle_pose_active = not (not on)
	vehicle_pose_height = height if vehicle_pose_active else 0.0
	if hip_l:
		hip_l.visible = not vehicle_pose_active
	if hip_r:
		hip_r.visible = not vehicle_pose_active


static func set_avatar_mission_case(on, kind = "flight-core"):
	mission_case_kind = kind if on else ""
	if mission_case:
		mission_case.visible = not (not on)
	if Kit.g(Kit.g(mission_case_indicator, "material"), "color") != null:
		var hex = Palette.PAL.hazard if kind == "kill-switch" else Palette.PAL.amber
		mission_case_indicator.material.color = Kit.hex(hex)
		if Kit.g(mission_case_indicator.get("material"), "emissive") != null:
			mission_case_indicator.material.emissive = Kit.hex(hex)


static func pose_radio(dt):
	radio_pose_t += dt
	var base = Weapons.current_weapon
	var key = base + "3" if props != null and Kit.at(props, base + "3") and (St.player.get("weaponLvl")[base] if St.player.get("weaponLvl") != null and Kit.at(St.player.get("weaponLvl"), base) != null else 0.0) >= 3.0 else base
	var g = Kit.or_(Kit.at(GRIPS, key), GRIPS.get("rifle"))
	var t = radio_pose_t
	var p = radio_pose_progress
	var breathe = sin(t * 2.15)
	var slow = sin(t * 1.15)
	var torso_pitch = 0.04
	var torso_yaw = 0.0
	var torso_roll = 0.0
	var head_yaw = -0.08
	var head_pitch = 0.08
	var body_y = 0.0
	var gun_lower = 0.0
	var gun_lift = 0.0
	var stance = 0.04
	var hand_l2 = null
	if radio_pose_gesture == "gibranCall":
		torso_pitch = 0.075 + breathe * 0.018
		torso_yaw = slow * 0.045
		head_yaw = -0.1 + sin(t * 1.45) * 0.11
		head_pitch = 0.015 + breathe * 0.025
		body_y = -0.025 + breathe * 0.025
		gun_lift = 0.05 + sin(t * 2.8) * 0.025
		stance = 0.08
	elif radio_pose_gesture == "commandNoExfil":
		torso_pitch = 0.015 + breathe * 0.012
		torso_yaw = -0.055 + slow * 0.028
		torso_roll = slow * 0.022
		head_yaw = -0.18 + sin(t * 0.82) * 0.055
		head_pitch = 0.065 + breathe * 0.016
		body_y = -0.07 + breathe * 0.018
		gun_lower = 0.08
		stance = -0.045
	elif radio_pose_gesture == "gibranShock":
		var confront = smoothstep_((p - 0.12) / 0.38)
		torso_pitch = -0.09 + confront * 0.21 + breathe * 0.022
		torso_yaw = sin(t * 3.7) * 0.065
		torso_roll = sin(t * 4.4) * 0.028
		head_yaw = sin(t * 5.6) * (0.15 - p * 0.035)
		head_pitch = -0.055 + confront * 0.045 + breathe * 0.02
		body_y = -0.025 - sin(minf(1.0, p * 2.0) * PI) * 0.07
		gun_lift = 0.16 + sin(t * 3.4) * 0.035
		stance = 0.12
	elif radio_pose_gesture == "commandFinal":
		torso_pitch = 0.025 + breathe * 0.01
		torso_yaw = -0.035 + slow * 0.018
		torso_roll = -0.035 + slow * 0.012
		head_yaw = -0.11 + sin(t * 0.7) * 0.028
		head_pitch = 0.15 + p * 0.055 + breathe * 0.012
		body_y = -0.14 - p * 0.06 + breathe * 0.012
		gun_lower = 0.15 + p * 0.08
		stance = -0.025
	elif radio_pose_gesture == "gibranAccepts":
		var nod = sin(minf(1.0, p * 1.45) * PI)
		torso_pitch = 0.055 + p * 0.035 + breathe * 0.012
		torso_yaw = slow * 0.018
		torso_roll = slow * 0.012
		head_yaw = -0.035 + slow * 0.018
		head_pitch = 0.22 + nod * 0.11 + breathe * 0.012
		body_y = -0.2 + breathe * 0.012
		gun_lower = 0.25 + p * 0.1
		stance = 0.03
	elif radio_pose_gesture == "consoleWork":
		var tap = sin(t * 4.6)
		torso_pitch = 0.19 + breathe * 0.014
		torso_yaw = 0.05 + slow * 0.02
		torso_roll = -0.03 + slow * 0.01
		head_yaw = 0.04 + sin(t * 0.9) * 0.03
		head_pitch = 0.3 + breathe * 0.014
		body_y = -0.16 + breathe * 0.01
		gun_lower = 0.3
		stance = 0.02
		hand_l2 = {x = -0.35 + tap * 0.06, y = 7.35 + tap * 0.12, z = 2.95}
	elif radio_pose_gesture == "wardenSighted":
		var brace = smoothstep_((p - 0.1) / 0.45)
		torso_pitch = -0.05 + brace * 0.09 + breathe * 0.014
		torso_yaw = -0.03 + slow * 0.02
		torso_roll = slow * 0.014
		head_yaw = -0.03 + slow * 0.022
		head_pitch = -0.16 + brace * 0.12 + breathe * 0.014
		body_y = -0.05 - brace * 0.05 + breathe * 0.012
		gun_lower = 0.12 + brace * 0.08
		stance = 0.07
		hand_l2 = {x = -2.35, y = 6.6 + breathe * 0.05, z = 0.35}
	var gun_pitch = 0.9 + gun_lower * 0.18
	var gx = 1.35
	var gy = 6.9 - gun_lower + gun_lift
	var gz = 0.45
	avatar_group.rotation = Vector3(0.0, radio_pose_yaw, 0.0)
	avatar_group.position.y += body_y
	upper_g.rotation = Vector3(torso_pitch, torso_yaw, torso_roll)
	upper_g.position.y = body_y * 0.18
	head_g.rotation.y = head_yaw
	lerp_head_pitch(head_pitch, minf(1.0, dt * 12.0))
	hip_l.rotation = Vector3(stance, 0.0, 0.045 + slow * 0.018)
	hip_r.rotation = Vector3(-stance * 0.55, 0.0, -0.045 - slow * 0.018)
	knee_l.rotation = Vector3(maxf(0.0, stance) * 0.8 + 0.06, 0.0, 0.0)
	knee_r.rotation = Vector3(maxf(0.0, -stance) * 0.65 + 0.08, 0.0, 0.0)
	if props != null:
		for k in props:
			props[k].visible = k == key
		show_melee_gear(false)
		prop_key = "__radio"
	if gun_grp_ref:
		gun_grp_ref.visible = true
		gun_grp_ref.position = Vector3(gx, gy, gz)
		gun_grp_ref.rotation = Vector3(0.0, 0.0, 0.0)
	if props != null and Kit.at(props, key):
		props[key].position = Vector3(0.0, 0.0, 0.0)
		props[key].rotation = Vector3(gun_pitch, 0.0, 0.0)
	var lx = hand_l2.x if hand_l2 != null else -0.92 + torso_yaw * 0.2
	var ly = hand_l2.y if hand_l2 != null else 10.72 + body_y * 0.12
	var lz = hand_l2.z if hand_l2 != null else 0.02 + head_yaw * 0.08
	var c = cos(gun_pitch)
	var s = sin(gun_pitch)
	var rx = gx + g.get("R").x
	var ry = gy + g.get("R").y * c - g.get("R").z * s
	var rz = gz + g.get("R").y * s + g.get("R").z * c
	place_arm("L", lx, ly, lz)
	place_arm("R", rx, ry, rz)
	radio_pose_dbg = {
		active = true, yaw = radio_pose_yaw, gesture = radio_pose_gesture, progress = radio_pose_progress,
		t = radio_pose_t, leftY = ly, rightY = ry, gunPitch = gun_pitch, torsoPitch = torso_pitch,
		headPitch = head_pitch, headYaw = head_yaw, bodyY = body_y,
		leftHand = "anchored" if hand_l2 != null else "earpiece",
	}


static func update_player_avatar(dt):
	electric_t = maxf(0.0, electric_t - dt)
	if not avatar_group:
		return
	upper_g.rotation.x -= electric_pitch
	upper_g.rotation.z -= electric_roll
	electric_roll = 0.0
	electric_pitch = electric_roll
	var feet_y = Rig.camera.position.y - Plr.eye_h_cur
	var px = Rig.camera.position.x
	var pz = Rig.camera.position.z
	avatar_group.position = Vector3(px, feet_y, pz)
	if vehicle_pose_active:
		avatar_group.position.y += vehicle_pose_height
	if hip_l:
		hip_l.visible = not vehicle_pose_active
	if hip_r:
		hip_r.visible = not vehicle_pose_active
	var a_lvl = Kit.or_(St.player.get("armorLvl"), 0.0)
	if Kit.truthy(armor_nodes) and a_lvl != armor_key:
		for s in armor_nodes.size():
			for n in armor_nodes[s]:
				n.visible = s < a_lvl
				n.scale = Vector3.ONE * 1.0
		armor_equip_t = 1.0 if armor_key >= 0.0 and a_lvl > armor_key else 0.0
		if armor_equip_t == 0.0:
			clear_armor_flash()
		armor_key = a_lvl
	if Kit.truthy(armor_nodes):
		update_armor_fx(dt, a_lvl)
	if rappel_active:
		pose_rappel(dt)
		return
	if death_t >= 0.0:
		pose_death(dt, feet_y)
		return
	if radio_pose_active:
		pose_radio(dt)
		return
	if Inp.aim_point != null:
		var adx = Inp.aim_point.x - px
		var adz = Inp.aim_point.z - pz
		if adx * adx + adz * adz > 0.25:
			aim_yaw = atan2(adx, adz)
	if Weapons.melee_t > 0.0 and (Weapons.melee_dir_x or Weapons.melee_dir_z):
		aim_yaw = atan2(Weapons.melee_dir_x, Weapons.melee_dir_z)
	var vx = (px - last_x) / dt if dt > 0.0 else 0.0
	var vz = (pz - last_z) / dt if dt > 0.0 else 0.0
	var sp = 0.0 if carried_pose else Kit.hypot(vx, vz)
	last_x = px
	last_z = pz
	var moving = sp > 1.0
	var in_melee = Weapons.melee_t > 0.0
	var move_yaw_now = leg_yaw
	var aim_dx = Inp.aim_point.x - last_aim_x if Inp.aim_point != null else 0.0
	var aim_dz = Inp.aim_point.z - last_aim_z if Inp.aim_point != null else 0.0
	var aim_moved = aim_dx * aim_dx + aim_dz * aim_dz > 1.0
	if Inp.aim_point != null:
		last_aim_x = Inp.aim_point.x
		last_aim_z = Inp.aim_point.z
	var any_threat = false
	for i in St.robots.size():
		var s = St.robots[i].get("state")
		if s == "chasing" or s == "jumping":
			any_threat = true
			break
	var _v1 = Kit.or_(Kit.or_(Kit.or_(Kit.or_(Kit.or_(Inp.aim_point == null, St.is_paused), moving), in_melee), Plr.dodge_active), Weapons.medkit_mode)
	var _v2 = (_v1 if Kit.truthy(_v1) else Weapons.gun_recoil > 0.05)
	var afk_blocked = Kit.or_(Kit.or_(Kit.or_((_v2 if Kit.truthy(_v2) else Weapons.switch_anim >= 0.0), aim_moved), any_threat), vehicle_pose_active)
	if afk_blocked:
		afk_t = 0.0
	else:
		afk_t += dt
	var mode = "none"
	if afk_t >= AFK_LIE:
		mode = "lie"
	elif afk_t >= AFK_CROUCH:
		mode = "crouch"
	elif afk_t >= AFK_WAVE and afk_t < AFK_WAVE + AFK_WAVE_DUR:
		mode = "wave"
	if mode != afk_mode:
		afk_mode = mode
		afk_pose_t = 0.0
	afk_pose_t += dt
	if mode != "none":
		if props != null:
			prop_key = "__afk"
		var base = Weapons.current_weapon
		var key = base + "3" if props != null and Kit.at(props, base + "3") and (St.player.get("weaponLvl")[base] if St.player.get("weaponLvl") != null and Kit.at(St.player.get("weaponLvl"), base) != null else 0.0) >= 3.0 else base
		var g = Kit.or_(Kit.at(GRIPS, key), GRIPS.get("rifle"))
		var cam_yaw = atan2(Rig.view_cam.position.x - px, Rig.view_cam.position.z - pz)
		var lp = minf(1.0, dt * 6.0)
		if mode == "wave":
			var p = (afk_t - AFK_WAVE) / AFK_WAVE_DUR
			var turn = smoothstep_(p / 0.22)
			leg_yaw = approach_angle(leg_yaw, cam_yaw, dt * 5.0)
			avatar_group.rotation = Vector3(0.0, leg_yaw, 0.0)
			upper_g.rotation.y += (0.0 - upper_g.rotation.y) * lp
			head_yaw_cur += (sin(afk_pose_t * 3.0) * 0.1 - head_yaw_cur) * lp
			head_g.rotation.y = head_yaw_cur
			lerp_head_pitch(-0.42 * turn, lp)
			var dl = minf(1.0, dt * 8.0)
			hip_l.rotation.x *= 1.0 - dl
			hip_r.rotation.x *= 1.0 - dl
			knee_l.rotation.x *= 1.0 - dl
			knee_r.rotation.x *= 1.0 - dl
			hip_l.rotation.z *= 1.0 - dl
			hip_r.rotation.z *= 1.0 - dl
			upper_g.position.y += (0.0 - upper_g.position.y) * dl
			var gp = 0.7 * turn
			if Kit.at(props, key):
				props[key].rotation.x = gp
			var la = grip_anchor(g.get("L"), gp)
			place_arm("L", la[0], la[1], la[2])
			var wamt = smoothstep_((p - 0.18) / 0.14) * (1.0 - smoothstep_((p - 0.82) / 0.18))
			var ra = grip_anchor(g.get("R"), gp)
			var sway = sin(afk_pose_t * 9.0)
			var w_x = 1.5 + sway * 0.95
			var w_y = 10.0
			var w_z = 1.7
			place_arm("R", ra[0] + (w_x - ra[0]) * wamt, ra[1] + (w_y - ra[1]) * wamt, ra[2] + (w_z - ra[2]) * wamt)
			return
		if mode == "crouch":
			var ci = smoothstep_(afk_pose_t / 1.0)
			avatar_group.rotation = Vector3(0.0, leg_yaw, 0.0)
			var cyc = fmod(afk_pose_t, 6.5)
			var peek = sin(cyc / 1.8 * PI) if cyc < 1.8 else 0.0
			var rel = wrap_pi(cam_yaw - leg_yaw)
			twist_cur = approach_angle(twist_cur, clamp_t(rel) * 0.55 * peek, dt * 6.0)
			upper_g.rotation.y = twist_cur
			var hd = wrap_pi(cam_yaw - leg_yaw - twist_cur)
			head_yaw_cur = approach_angle(head_yaw_cur, maxf(-HEAD_TWIST, minf(HEAD_TWIST, hd)) * peek, dt * 8.0)
			head_g.rotation.y = head_yaw_cur
			lerp_head_pitch(-0.3 * peek, lp)
			hip_l.rotation.x = -0.72 * ci
			hip_r.rotation.x = -0.72 * ci
			knee_l.rotation.x = 1.35 * ci
			knee_r.rotation.x = 1.35 * ci
			hip_l.rotation.z = 0.1 * ci
			hip_r.rotation.z = -0.1 * ci
			avatar_group.position.y = feet_y - 1.7 * ci
			upper_g.position.y += (0.0 - upper_g.position.y) * lp
			if Kit.at(props, key):
				props[key].rotation.x = 0.0
			var ra = grip_anchor(g.get("R"), 0.0)
			var la = grip_anchor(g.get("L"), 0.0)
			place_arm("R", ra[0], ra[1], ra[2])
			place_arm("L", la[0], la[1], la[2])
			return
		var li = smoothstep_(afk_pose_t / 1.4)
		leg_yaw = approach_angle(leg_yaw, 0.0, dt * 4.0)
		avatar_group.rotation = Vector3(-(PI / 2.0) * li, leg_yaw, 0.0)
		avatar_group.position.y = feet_y + 1.5 * li
		upper_g.rotation.y += (0.0 - upper_g.rotation.y) * lp
		twist_cur = upper_g.rotation.y
		upper_g.position.y += (0.0 - upper_g.position.y) * lp
		head_yaw_cur += (0.0 - head_yaw_cur) * lp
		head_g.rotation.y = head_yaw_cur
		lerp_head_pitch(0.14 * li, lp)
		hip_l.rotation.x = 0.0
		knee_l.rotation.x = 0.12 + 0.04 * sin(afk_pose_t * 1.1)
		hip_r.rotation.x = -0.12 * li
		knee_r.rotation.x = 0.45 * li
		hip_l.rotation.z = 0.0
		hip_r.rotation.z = 0.0
		place_arm("L", -1.05, 10.95, -0.9)
		place_arm("R", 1.05, 10.95, -0.9)
		if Kit.at(props, key):
			props[key].rotation.x = 0.0
			gun_grp_ref.position = Vector3(GUN_OFF.x + (2.5 - GUN_OFF.x) * li, GUN_OFF.y + (6.8 - GUN_OFF.y) * li, GUN_OFF.z + (-1.3 - GUN_OFF.z) * li)
			gun_grp_ref.rotation.x = -(PI / 2.0) * li
		return
	if gun_grp_ref and (gun_grp_ref.rotation.x != 0.0 or gun_grp_ref.position.z != GUN_OFF.z):
		gun_grp_ref.position = Vector3(GUN_OFF.x, GUN_OFF.y, GUN_OFF.z)
		gun_grp_ref.rotation = Vector3(0.0, 0.0, 0.0)
	if head_g.rotation.x != 0.0 or head_g.position.y != 0.0:
		lerp_head_pitch(0.0, minf(1.0, dt * 8.0))
	if Plr.dodge_active or in_melee:
		leg_yaw = approach_angle(leg_yaw, aim_yaw, dt * 20.0)
		gait_sign = 1.0
		backped = false
		realign = false
	elif moving:
		move_yaw_now = atan2(vx, vz)
		var rel = wrap_pi(move_yaw_now - aim_yaw)
		if backped:
			if absf(rel) < 1.75:
				backped = false
		elif absf(rel) > 1.92:
			backped = true
		gait_sign = -1.0 if backped else 1.0
		var leg_target = wrap_pi(move_yaw_now + PI) if backped else move_yaw_now
		leg_target = wrap_pi(aim_yaw - clamp_t(wrap_pi(aim_yaw - leg_target)))
		leg_yaw = approach_angle(leg_yaw, leg_target, dt * 12.0)
		realign = false
	elif realign or absf(wrap_pi(aim_yaw - leg_yaw)) > 0.92:
		leg_yaw = approach_angle(leg_yaw, aim_yaw, dt * 7.5)
		realign = absf(wrap_pi(aim_yaw - leg_yaw)) > 0.12
	avatar_group.rotation = Vector3(0.0, leg_yaw, 0.0)
	var tw_target = 0.0 if Plr.dodge_active else clamp_t(wrap_pi(aim_yaw - leg_yaw))
	twist_cur = approach_angle(twist_cur, tw_target, dt * 15.0)
	upper_g.rotation.y = twist_cur
	var hd_res = wrap_pi(aim_yaw - leg_yaw - twist_cur)
	var hd_target = 0.0 if Plr.dodge_active else maxf(-HEAD_TWIST, minf(HEAD_TWIST, hd_res))
	head_yaw_cur = approach_angle(head_yaw_cur, hd_target, dt * 24.0)
	head_g.rotation.y = head_yaw_cur
	var fire = clamp01(Weapons.gun_recoil * 2.2)
	var run_k = 0.0
	var body_bob = 0.0
	var lean_f = 0.0
	var lean_s = 0.0
	var torso_pitch = 0.0
	var torso_counter = 0.0
	var gun_dx = 0.0
	var gun_dy = 0.0
	var gun_pitch = 0.0
	var hip_xl = 0.0
	var hip_xr = 0.0
	var knee_xl = 0.0
	var knee_xr = 0.0
	var hip_z = 0.0
	if moving and not Plr.dodge_active:
		var rel_l = wrap_pi(move_yaw_now - leg_yaw)
		var f_comp = cos(rel_l)
		var l_comp = sin(rel_l)
		run_k = clamp01((sp - 8.0) / 62.0)
		phase += dt * gait_sign * (6.0 + 7.0 * run_k)
		phase = fmod(fmod(phase, TAU_) + TAU_, TAU_)
		var dir_amp = maxf(0.32, absf(f_comp))
		var leg_l = leg_cycle(phase, (0.3 + 0.5 * run_k) * dir_amp, (0.5 + 1.05 * run_k) * dir_amp)
		var leg_r = leg_cycle(phase + PI, (0.3 + 0.5 * run_k) * dir_amp, (0.5 + 1.05 * run_k) * dir_amp)
		hip_xl = leg_l[0]
		knee_xl = leg_l[1]
		hip_xr = leg_r[0]
		knee_xr = leg_r[1]
		var sw = sin(phase)
		hip_z = sw * ((0.24 + 0.3 * run_k) * l_comp + 0.07 * dir_amp)
		body_bob = -(0.28 + 0.62 * run_k) * dir_amp * (0.5 + 0.5 * cos(2.0 * phase))
		lean_f = (0.03 + 0.07 * run_k) * f_comp
		lean_s = -(0.04 + 0.09 * run_k) * l_comp
		torso_pitch = (0.02 + 0.05 * run_k) * maxf(0.0, f_comp) * (1.0 - 0.55 * fire)
		torso_counter = -(0.05 + 0.11 * run_k) * sw * (1.0 - 0.7 * fire)
		var steady = 1.0 - 0.7 * fire
		gun_dy = -body_bob * 0.42 * steady
		gun_dx = (0.07 + 0.13 * run_k) * sw * steady
		gun_pitch = -(0.02 + 0.07 * run_k) * cos(2.0 * phase) * steady
	gait_dbg.phase = phase
	gait_dbg.runK = run_k
	gait_dbg.bob = body_bob
	gait_dbg.counter = torso_counter
	gait_dbg.gunY = gun_dy
	gait_dbg.gunX = gun_dx
	gait_dbg.lean = lean_f
	var base = "medkit" if Weapons.medkit_mode else Weapons.current_weapon
	var key = base + "3" if not Weapons.medkit_mode and props != null and Kit.at(props, base + "3") and (St.player.get("weaponLvl")[base] if St.player.get("weaponLvl") != null and Kit.at(St.player.get("weaponLvl"), base) != null else 0.0) >= 3.0 else base
	var show_key = "__melee" if in_melee else key
	if props != null and show_key != prop_key:
		for k in props:
			props[k].visible = not in_melee and k == key
		show_melee_gear(in_melee)
		var tp = Kit.or_(Kit.at(TIPS, key), TIPS.get("default"))
		avatar_gun_tip.position = Vector3(tp.x, tp.y, tp.z)
		prop_key = show_key
	var rc = Kit.or_(Cfg.data.weapons.get("recoil"), {})
	var fire_k = fire_curve(float(Weapons.shot_t) / Weapons.shot_dur) if Weapons.shot_t >= 0.0 and Weapons.shot_dur > 0.0 else 0.0
	var fire_amp = fire_k * Kit.or_(Weapons.shot_kick, 0.0)
	var climb = Kit.or_(Weapons.recoil_stack, 0.0) * Kit.or_(Weapons.shot_kick, 0.0)
	var can_fire_anim = not Plr.dodge_active and not in_melee and death_t < 0.0
	var f_a = fire_amp if can_fire_anim else 0.0
	var f_c = climb if can_fire_anim else 0.0
	var gun_push = -f_a * Kit.or_(rc.get("gunPush"), 26.0)
	fire_dbg.k = fire_k
	fire_dbg.climb = f_c
	fire_dbg.pitch = -(f_a * Kit.or_(rc.get("gunPitch"), 6.5) + f_c * Kit.or_(rc.get("climbPitch"), 4.0))
	fire_dbg.push = gun_push
	fire_dbg.torso = -f_a * Kit.or_(rc.get("torso"), 3.2)
	fire_dbg.twist = f_a * Kit.or_(rc.get("twist"), 2.4) * Kit.or_(Weapons.shot_side, 1.0)
	fire_dbg.dip = -f_a * Kit.or_(rc.get("bodyDip"), 12.0)
	fire_dbg.shove = f_a * Kit.or_(rc.get("shove"), 40.0) * (1.0 if Weapons.shot_kick >= Kit.or_(rc.get("heavyKick"), 0.02) else Kit.or_(rc.get("shoveLightMul"), 0.45))
	var rec_c = 1.0
	var rec_s = 0.0
	if props != null and Kit.at(props, key):
		var a = fire_dbg.get("pitch") + gun_pitch
		props[key].rotation.x = a
		props[key].rotation.y = f_a * Kit.or_(rc.get("gunYaw"), 2.4) * Kit.or_(Weapons.shot_side, 1.0)
		props[key].position = Vector3(gun_dx, gun_dy, gun_push)
		rec_c = cos(a)
		rec_s = sin(a)
	if Plr.dodge_active and not dodge_prev:
		var cr = sin(aim_yaw) * Plr.dodge_dir_z - cos(aim_yaw) * Plr.dodge_dir_x
		if absf(cr) > 0.25:
			dodge_side = -signf(cr)
		else:
			dodge_side_alt = -dodge_side_alt
			dodge_side = dodge_side_alt
		land_t = 0.0
	elif not Plr.dodge_active and dodge_prev:
		land_t = LAND_DUR
	dodge_prev = Plr.dodge_active
	var g = Kit.or_(Kit.at(GRIPS, key), GRIPS.get("rifle"))
	var r_tx = GUN_OFF.x + gun_dx + g.get("R").x
	var r_ty = GUN_OFF.y + gun_dy + g.get("R").y * rec_c - g.get("R").z * rec_s
	var r_tz = GUN_OFF.z + gun_push + g.get("R").y * rec_s + g.get("R").z * rec_c
	var l_tx = GUN_OFF.x + gun_dx + g.get("L").x
	var l_ty = GUN_OFF.y + gun_dy + g.get("L").y * rec_c - g.get("L").z * rec_s
	var l_tz = GUN_OFF.z + gun_push + g.get("L").y * rec_s + g.get("L").z * rec_c
	var melee_dip = 0.0
	if Plr.dodge_active:
		var c = dodge_curves(Plr.dodge_progress)
		var arm = mix_hands3(DA_COIL, DA_TUCK, DA_REACH, DA_BALANCE, c)
		r_tx = arm.get("rx")
		r_ty = arm.get("ry")
		r_tz = arm.get("rz")
		l_tx = arm.get("lx")
		l_ty = arm.get("ly")
		l_tz = arm.get("lz")
	elif in_melee:
		var m = Kit.or_(Weapons.melee_side, 1.0)
		var k = 1.0 - maxf(0.0, Weapons.melee_t) / Weapons.MELEE_TIME
		var a0 = 0.18
		var a1 = 0.52
		var a2 = 0.74
		var knife_lag = 0.12
		var twist = null
		var lunge = null
		if k < a0:
			var t = k / a0
			var e = 1.0 - (1.0 - t) * (1.0 - t)
			twist = 0.3 * e
			lunge = -0.4 * e
		elif k < a1:
			var t = (k - a0) / (a1 - a0)
			var e = t * t * t
			twist = 0.3 - 0.75 * e
			lunge = -0.4 + 2.8 * e
			melee_dip = 0.9 * e
		elif k < a2:
			var t = (k - a1) / (a2 - a1)
			var d = exp(-4.2 * t)
			twist = -0.45 + 0.08 * d
			lunge = 2.4 - 0.35 * (1.0 - d)
			melee_dip = 0.9 - 0.12 * (1.0 - d)
		else:
			var t = (k - a2) / (1.0 - a2)
			var e = t * t * (3.0 - 2.0 * t)
			twist = -0.37 * (1.0 - e)
			lunge = 2.05 * (1.0 - e)
			melee_dip = 0.78 * (1.0 - e)
		twist *= m
		var dur = a1 - a0
		var lead_r = m > 0.0
		var u_r = (k - a0 - (0.0 if lead_r else knife_lag)) / dur
		var u_l = (k - a0 - (knife_lag if lead_r else 0.0)) / dur
		var a_r = knife_arc(u_r, m, lead_r)
		var a_l = knife_arc(u_l, -m, not lead_r)
		knife_r.rotation = Vector3(a_r.get("pitch"), a_r.get("yaw"), a_r.get("roll"))
		knife_l.rotation = Vector3(a_l.get("pitch"), a_l.get("yaw"), a_l.get("roll"))
		avatar_group.turn_y(twist)
		avatar_group.translate_z(lunge)
		avatar_group.position.y = feet_y - melee_dip * 0.55
		var lay = func(grp, m2, arc, s):
			grp.visible = arc.get("sw", NAN) > 0.02
			if not grp.visible:
				return
			m2.opacity = arc.get("sw")
			grp.rotation.y = arc.get("yaw") - s * PI / 2.0
		lay.call(swoosh_r, swoosh_mat_r, a_r, m)
		lay.call(swoosh_l, swoosh_mat_l, a_l, -m)
		var h_r = knife_hand_target(SHOULDER.get("R"), a_r.get("pitch"), a_r.get("yaw"))
		var h_l = knife_hand_target(SHOULDER.get("L"), a_l.get("pitch"), a_l.get("yaw"))
		r_tx = h_r.x
		r_ty = h_r.y
		r_tz = h_r.z
		l_tx = h_l.x
		l_ty = h_l.y
		l_tz = h_l.z
	if not in_melee:
		if swoosh_r and swoosh_r.visible:
			swoosh_r.visible = false
		if swoosh_l and swoosh_l.visible:
			swoosh_l.visible = false
	if blade_flash > 0.0:
		blade_flash = maxf(0.0, blade_flash - dt * 7.0)
		if blade_mat:
			blade_mat.emissive = Color(blade_flash, blade_flash * 0.85, blade_flash * 0.55)
	place_arm("R", r_tx, r_ty, r_tz)
	place_arm("L", l_tx, l_ty, l_tz)
	if Plr.dodge_active:
		var p = Plr.dodge_progress
		var c = dodge_curves(p)
		var th = c.get("rot") * PI * 2.0
		_tumble_axis = Vector3(Plr.dodge_dir_z, 0.0, -Plr.dodge_dir_x)
		var al = Kit.hypot(_tumble_axis.x, _tumble_axis.z)
		if al > 0.0001:
			_tumble_axis = _tumble_axis * (1.0 / al)
			_q_t = Quaternion(_tumble_axis, th)
			avatar_group.quaternion = _q_t * avatar_group.quaternion
			var bank = DODGE_BANK * sin(PI * c.get("rot")) * dodge_side
			if bank:
				_roll_axis = Vector3(Plr.dodge_dir_x, 0.0, Plr.dodge_dir_z)
				_q_r = Quaternion(_roll_axis, bank)
				avatar_group.quaternion = _q_r * avatar_group.quaternion
			var s = sin(th)
			var c2 = cos(th)
			avatar_group.position.x -= DODGE_PIV * s * Plr.dodge_dir_x
			avatar_group.position.z -= DODGE_PIV * s * Plr.dodge_dir_z
			avatar_group.position.y = feet_y + DODGE_PIV * (1.0 - c2) + DODGE_AIR * sin(PI * clamp01((p - 0.1) / 0.8)) - 0.95 * c.get("coil") - 1.15 * c.get("plant")
		upper_g.rotation.x = -0.32 * c.get("coil") + 1.0 * c.get("tuck") + 0.45 * c.get("plant")
		upper_g.position.y = -0.35 * c.get("tuck")
		lerp_head_pitch(0.62 * c.get("tuck") - 0.22 * c.get("plant"), 1.0)
		var inn = 1.0 if dodge_side > 0.0 else 0.0
		var t_in = c.get("tuck")
		var t_out = sin(PI * clamp01((p - 0.02) / 0.8))
		var hip_in = -1.95 * t_in - 0.55 * c.get("coil") + 0.65 * c.get("plant")
		var hip_out = -1.45 * t_out - 0.35 * c.get("coil") - 0.5 * c.get("plant")
		var knee_in = 2.35 * t_in + 0.85 * c.get("coil") + 0.95 * c.get("plant")
		var knee_out = 1.85 * t_out + 0.6 * c.get("coil") + 1.25 * c.get("plant")
		hip_l.rotation.x = hip_in if inn else hip_out
		hip_r.rotation.x = hip_out if inn else hip_in
		knee_l.rotation.x = knee_in if inn else knee_out
		knee_r.rotation.x = knee_out if inn else knee_in
		hip_l.rotation.z = 0.16 * c.get("tuck") * dodge_side
		hip_r.rotation.z = 0.16 * c.get("tuck") * dodge_side
		if gun_grp_ref:
			gun_grp_ref.position = Vector3(GUN_OFF.x + (0.15 - GUN_OFF.x) * c.get("tuck"), GUN_OFF.y + (6.9 - GUN_OFF.y) * c.get("tuck"), GUN_OFF.z + (0.85 - GUN_OFF.z) * c.get("tuck"))
			gun_grp_ref.rotation = Vector3(-0.35 * c.get("tuck"), 0.6 * c.get("tuck"), 0.0)
	elif moving:
		hip_l.rotation.x = hip_xl
		hip_r.rotation.x = hip_xr
		knee_l.rotation.x = knee_xl
		knee_r.rotation.x = knee_xr
		hip_l.rotation.z = hip_z
		hip_r.rotation.z = hip_z
		upper_g.position.y = body_bob * 0.22
		upper_g.rotation.x = torso_pitch
		upper_g.rotation.y = twist_cur + torso_counter
		avatar_group.position.y += body_bob
		if lean_f:
			avatar_group.turn_x(lean_f)
		if lean_s:
			avatar_group.turn_z(lean_s)
		head_g.position.y -= body_bob * 0.55
	elif realign:
		phase += dt * 9.0
		var s = sin(phase)
		hip_l.rotation.x = s * 0.16
		hip_r.rotation.x = -s * 0.16
		knee_l.rotation.x = maxf(0.0, -s) * 0.2
		knee_r.rotation.x = maxf(0.0, s) * 0.2
		hip_l.rotation.z *= 0.85
		hip_r.rotation.z *= 0.85
		upper_g.position.y *= maxf(0.0, 1.0 - dt * 8.0)
		upper_g.rotation.x *= maxf(0.0, 1.0 - dt * 8.0)
	else:
		var damp = maxf(0.0, 1.0 - dt * 10.0)
		hip_l.rotation.x *= damp
		hip_r.rotation.x *= damp
		knee_l.rotation.x *= damp
		knee_r.rotation.x *= damp
		hip_l.rotation.z *= damp
		hip_r.rotation.z *= damp
		upper_g.position.y *= damp
		upper_g.rotation.x *= damp
	if land_t > 0.0:
		land_t -= dt
		var w = maxf(0.0, land_t) / LAND_DUR
		var we = smoothstep_(w)
		var inn = 1.0 if dodge_side > 0.0 else 0.0
		var h_in = 0.65
		var h_out = -0.5
		var k_in = 0.95
		var k_out = 1.25
		var bl = func(cur, tgt): return cur * (1.0 - we) + tgt * we
		hip_l.rotation.x = bl.call(hip_l.rotation.x, h_in if inn else h_out)
		hip_r.rotation.x = bl.call(hip_r.rotation.x, h_out if inn else h_in)
		knee_l.rotation.x = bl.call(knee_l.rotation.x, k_in if inn else k_out)
		knee_r.rotation.x = bl.call(knee_r.rotation.x, k_out if inn else k_in)
		upper_g.rotation.x = 0.45 * we
		avatar_group.position.y = feet_y - 1.15 * we
	if in_melee and not Plr.dodge_active and melee_dip > 0.01:
		hip_l.rotation.x = -0.5 * melee_dip
		knee_l.rotation.x = 0.7 * melee_dip
		hip_r.rotation.x = 0.35 * melee_dip
		knee_r.rotation.x = 0.95 * melee_dip
		hip_l.rotation.z *= 0.8
		hip_r.rotation.z *= 0.8
	if fire_dbg.get("k") != 0.0 or fire_head_cur != 0.0:
		upper_g.rotation.x += fire_dbg.get("torso")
		upper_g.rotation.y += fire_dbg.get("twist")
		avatar_group.position.y += fire_dbg.get("dip")
		if fire_dbg.get("shove"):
			avatar_group.position.x -= sin(aim_yaw) * fire_dbg.get("shove")
			avatar_group.position.z -= cos(aim_yaw) * fire_dbg.get("shove")
		var flex = fire_dbg.get("dip") * Kit.or_(rc.get("kneeFlex"), 0.9)
		hip_l.rotation.x += flex * 0.35
		hip_r.rotation.x += flex * 0.35
		knee_l.rotation.x -= flex * 0.8
		knee_r.rotation.x -= flex * 0.8
		var nod = fire_dbg.get("k") * Kit.or_(Weapons.shot_kick, 0.0) * Kit.or_(rc.get("headNod"), 1.8)
		fire_head_cur = nod
		lerp_head_pitch(nod, 1.0)
	if electric_t > 0.0 and St.player.get("hp", NAN) > 0.0 and not Plr.dodge_active:
		var fade = electric_t / maxf(0.001, electric_duration)
		var twitch = sin(electric_t * 95.0) * fade
		electric_roll = twitch * 0.13
		electric_pitch = absf(twitch) * 0.09
		upper_g.rotation.z += electric_roll
		upper_g.rotation.x += electric_pitch
		avatar_group.position.x += twitch * 0.45
	if marker and marker.visible:
		marker_t += dt
		var k = 1.0 + sin(marker_t * 6.0) * 0.18
		marker.scale = Vector3.ONE * (3.2 * k)
		marker.material.opacity = 0.55 + sin(marker_t * 6.0) * 0.25
	if vehicle_pose_active:
		vehicle_lean_vel += ((vehicle_lean_target - vehicle_lean) * LEAN_K - vehicle_lean_vel * LEAN_DAMP) * dt
		vehicle_lean += vehicle_lean_vel * dt
		avatar_group.rotation.x = -vehicle_lean * LEAN_TILT
		avatar_group.position.z -= vehicle_lean * lean_shift_max()
	elif vehicle_lean or vehicle_lean_vel:
		vehicle_lean = 0.0
		vehicle_lean_vel = 0.0
		vehicle_lean_target = 0.0
		avatar_group.rotation.x = 0.0
