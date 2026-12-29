extends RefCounted

# port dari src/entities/weapons.js

const Avatar = preload("res://src/game/rules/entities/avatar.gd")
const Cfg = preload("res://src/game/engine/cfg.gd")
const Crates = preload("res://src/game/rules/entities/crates.gd")
const Dom = preload("res://src/game/engine/dom.gd")
const Drops = preload("res://src/game/rules/entities/drops.gd")
const Fx = preload("res://src/game/engine/fx.gd")
const Geo = preload("res://src/game/engine/geo.gd")
const Gore = preload("res://src/game/rules/entities/gore.gd")
const Grenades = preload("res://src/game/rules/entities/grenades.gd")
const Grp = preload("res://src/game/engine/grp.gd")
const Hud = preload("res://src/game/engine/hud.gd")
const Inp = preload("res://src/game/engine/inp.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Lamp = preload("res://src/game/engine/lamp.gd")
const Msh = preload("res://src/game/engine/msh.gd")
const Mth = preload("res://src/game/rules/core/mth.gd")
const Mtl = preload("res://src/game/engine/mtl.gd")
const Plr = preload("res://src/game/rules/entities/plr.gd")
const Rig = preload("res://src/game/engine/rig.gd")
const Robots = preload("res://src/game/rules/entities/robots.gd")
const Sfx = preload("res://src/game/engine/sfx.gd")
const St = preload("res://src/game/rules/core/st.gd")
const Tex = preload("res://src/game/engine/tex.gd")
const TimeScale = preload("res://src/game/rules/core/time_scale.gd")

const BASE_FOV := 70.0
const AIM_ZOOM := 1.2
const SWITCH_TIME := 0.5
const MELEE_TIME := 0.45
const SG_PUMP_Z := -3.3

static var current_weapon = null
static var is_aiming = null
static var switch_anim = null
static var melee_t = null
static var grenade_mode = null
static var medkit_mode = null
static var aim_t = null
static var switch_target = null
static var melee_cd = null
static var melee_s = null
static var melee_hit_done = null
static var melee_dir_x = null
static var melee_dir_z = null
static var melee_side = null
static var gun_recoil = null
static var shot_t = null
static var shot_dur = null
static var shot_kick = null
static var shot_side = null
static var recoil_stack = null
static var gun_heat = null
static var gun_bob_t = null
static var gun_rot_x = null
static var gun_rot_z = null
static var reload_start_time = null
static var reload_sfx_node = null
static var empty_ready = null
static var medkit_channel = null
static var fps_holder = null
static var gun_mesh = null
static var pistol_mesh = null
static var shotgun_mesh = null
static var launcher_mesh = null
static var medkit_hand_mesh = null
static var mk_lid = null
static var mk_work_hand = null
static var muzzle_flash = null
static var muzzle_point = null
static var muzzle_sprite = null
static var flash_cone = null
static var flash_scale = null
static var left_hand = null
static var left_forearm = null
static var right_arm = null
static var gun_mag_mesh = null
static var bolt_handle = null
static var pistol_slide = null
static var pistol_mag_mesh = null
static var pistol_muzzle = null
static var rifle_muzzle = null
static var p_left_hand = null
static var p_left_forearm = null
static var sg_left_hand = null
static var sg_left_forearm = null
static var sg_pump = null
static var sg_mag_mesh = null
static var shotgun_muzzle = null
static var last_weapon = null
static var LEFT_HAND_REST = null
static var MAG_REST = null
static var P_LEFT_REST = null
static var SG_LEFT_REST = null
static var SG_MAG_REST = null
static var _axis_z = null
static var WEAPON_DEF = null
static var RELOAD_KF = null
static var SHOTGUN_KF = null
static var PISTOL_KF = null


static func _boot():
	current_weapon = "rifle"
	is_aiming = false
	switch_anim = -1.0
	melee_t = 0.0
	grenade_mode = false
	medkit_mode = false
	aim_t = 0.0
	switch_target = null
	melee_cd = 0.0
	melee_s = 0.0
	melee_hit_done = false
	melee_dir_x = 0.0
	melee_dir_z = -1.0
	melee_side = 1.0
	gun_recoil = 0.0
	shot_t = -1.0
	shot_dur = 0.2
	shot_kick = 0.0
	shot_side = 1.0
	recoil_stack = 0.0
	gun_heat = 0.0
	gun_bob_t = 0.0
	gun_rot_x = 0.0
	gun_rot_z = 0.0
	reload_start_time = 0.0
	reload_sfx_node = null
	empty_ready = true
	medkit_channel = 0.0
	fps_holder = null
	gun_mesh = null
	pistol_mesh = null
	shotgun_mesh = null
	launcher_mesh = null
	medkit_hand_mesh = null
	mk_lid = null
	mk_work_hand = null
	muzzle_flash = null
	muzzle_point = null
	muzzle_sprite = null
	flash_cone = null
	flash_scale = 3.2
	left_hand = null
	left_forearm = null
	right_arm = null
	gun_mag_mesh = null
	bolt_handle = null
	pistol_slide = null
	pistol_mag_mesh = null
	pistol_muzzle = null
	rifle_muzzle = null
	p_left_hand = null
	p_left_forearm = null
	sg_left_hand = null
	sg_left_forearm = null
	sg_pump = null
	sg_mag_mesh = null
	shotgun_muzzle = null
	last_weapon = "pistol"
	LEFT_HAND_REST = Vector3(0.0, -0.35, -3.0)
	MAG_REST = {x = 0.0, y = -1.35, z = -1.15, rx = 0.16}
	P_LEFT_REST = Vector3(-0.12, -0.72, -0.5)
	SG_LEFT_REST = Vector3(0.0, -0.5, -3.3)
	SG_MAG_REST = {x = 0.0, y = -1.05, z = -0.6, rx = 0.1}
	_axis_z = Vector3(0.0, 0.0, 1.0)
	WEAPON_DEF = {
		rifle = {
			name = "Assault Rifle", hipX = 3.0, hipY = -2.5, adsY = -0.78, baseZ = -6.0, kick = 2.5,
			muzzle = [0.0, 0.1, -7.4], muzzleScale = 1.0, kfBase = 3.0, mesh = null, muzzlePoint = null,
		},
		pistol = {
			name = "Pistol", hipX = 2.6, hipY = -2.3, adsY = -0.7, baseZ = -5.0, kick = 1.6,
			muzzle = [0.0, 0.42, -2.7], muzzleScale = 0.75, kfBase = 2.2, mesh = null, muzzlePoint = null,
		},
		shotgun = {
			name = "Shotgun", hipX = 3.0, hipY = -2.5, adsY = -0.55, baseZ = -6.0, kick = 3.2,
			muzzle = [0.0, 0.15, -6.9], muzzleScale = 1.15, kfBase = 2.6, mesh = null, muzzlePoint = null,
		},
		launcher = {
			name = "Grenade Launcher", hipX = 3.0, hipY = -2.5, adsY = -0.6, baseZ = -6.0, kick = 3.4,
			muzzle = [0.0, 0.15, -6.6], muzzleScale = 1.3, kfBase = 2.6, mesh = null, muzzlePoint = null,
		},
	}
	RELOAD_KF = [
		[0.0, 0.0, -0.35, -3.0], [0.35, 0.0, -1.35, -1.1], [0.8, 0.5, -3.6, -0.1], [1.3, 0.5, -3.6, -0.1],
		[1.75, 0.0, -1.45, -1.1], [2.05, 0.0, -1.15, -1.1], [2.3, 0.5, 0.12, 0.4], [2.55, 0.5, 0.12, 1.15],
		[2.68, 0.5, 0.12, 0.45], [3.0, 0.0, -0.35, -3.0],
	]
	SHOTGUN_KF = [
		[0.0, 0.0, -0.5, -3.3], [0.3, 0.0, -1.3, -0.6], [0.7, 0.5, -3.4, 0.0], [1.1, 0.5, -3.4, 0.0],
		[1.5, 0.0, -1.4, -0.6], [1.75, 0.0, -1.05, -0.6], [2.0, 0.0, -0.5, -3.3], [2.25, 0.0, -0.5, -2.5],
		[2.38, 0.0, -0.5, -3.25], [2.6, 0.0, -0.5, -3.3],
	]
	PISTOL_KF = [
		[0.0, -0.12, -0.72, -0.5], [0.25, 0.0, -1.0, -0.2], [0.6, 0.35, -3.0, 0.3], [0.95, 0.35, -3.0, 0.3],
		[1.3, 0.0, -1.15, -0.25], [1.55, 0.0, -0.9, -0.22], [1.75, 0.0, 0.5, -0.7], [1.95, 0.0, 0.5, 0.0],
		[2.05, 0.0, 0.5, -0.55], [2.2, -0.12, -0.72, -0.5],
	]


static func muzzle_debug():
	return {
		"intensity": muzzle_flash.get("intensity") if muzzle_flash else 0.0,
		"range": muzzle_flash.get("distance") if muzzle_flash else 0.0,
		"cone": not (not (flash_cone and flash_cone.visible)),
		"coneOpacity": flash_cone.get("material").get("opacity") if flash_cone else 0.0,
		"scale": flash_scale,
	}


static func place_limb(mesh, ax, ay, az, bx, by, bz):
	St._dir = Vector3(bx - ax, by - ay, bz - az)
	var len_ = St._dir.length()
	mesh.position = Vector3((ax + bx) / 2.0, (ay + by) / 2.0, (az + bz) / 2.0)
	mesh.scale.z = len_
	St._dir = St._dir.normalized()
	mesh.quaternion = Quaternion(_axis_z, St._dir)


static func reload_hand_pos(kf, t, out):
	if t <= kf[0][0]:
		var k = kf[0]
		out = Vector3(k[1], k[2], k[3])
		return out
	for i in Kit.count(Kit.len_of(kf) - 1.0):
		var a = kf[i]
		var b = kf[i + 1]
		if t <= b[0]:
			var u = Mth.smooth01(float(t - a[0]) / (b[0] - a[0]))
			out = Vector3(a[1] + (b[1] - a[1]) * u, a[2] + (b[2] - a[2]) * u, a[3] + (b[3] - a[3]) * u)
			return out
	var k = kf[Kit.len_of(kf) - 1]
	out = Vector3(k[1], k[2], k[3])
	return out


static func init_weapons():
	fps_holder = Grp.new()
	fps_holder.visible = false
	Rig.camera.add(fps_holder)
	gun_mesh = Grp.new()
	var _fn1 = func(g = null, w = null, h = null):
		g.fillStyle = "#23262b"
		g.fillRect.call(0.0, 0.0, w, h)
		Tex.speckle(g, w, h, ["#1b1e22", "#2b2f35", "#202329"], 90.0, 1.0, 3.0)
	var gun_steel_tex = Tex.make_texture(64.0, 64.0, _fn1)
	var _fn2 = func(g = null, w = null, h = null):
		g.fillStyle = "#15171a"
		g.fillRect.call(0.0, 0.0, w, h)
		Tex.speckle(g, w, h, ["#0e1013", "#1c1f24", "#111318"], 80.0, 1.0, 3.0)
	var poly_tex = Tex.make_texture(64.0, 64.0, _fn2)
	var steel = Mtl.phong({map = gun_steel_tex, shininess = 60.0, specular = 0x555a66})
	var steel_dark = Mtl.phong({color = 0x121417, shininess = 40.0, specular = 0x33363c})
	var polymer = Mtl.phong({map = poly_tex, shininess = 14.0, specular = 0x24262b})
	var mk_part = func(geo, mat, x, y, z, rx = 0.0, rz = 0.0):
		var m = Msh.new(geo, mat)
		m.position = Vector3(x, y, z)
		m.rotation.x = rx
		m.rotation.z = rz
		gun_mesh.add(m)
		return m
	mk_part.call(Geo.box(0.66, 0.46, 3.4), steel, 0.0, 0.26, -0.3)
	mk_part.call(Geo.box(0.7, 0.44, 2.9), steel, 0.0, -0.17, -0.15)
	mk_part.call(Geo.box(0.05, 0.28, 1.0), steel_dark, 0.34, 0.26, 0.25)
	mk_part.call(Geo.box(0.06, 0.06, 1.4), steel_dark, 0.34, 0.15, 0.75)
	mk_part.call(Geo.box(0.1, 0.12, 0.5), steel_dark, -0.36, -0.04, 0.55)
	mk_part.call(Geo.box(0.66, 0.5, 1.0), steel, 0.0, -0.55, -1.1)
	mk_part.call(Geo.box(0.72, 0.14, 1.06), steel_dark, 0.0, -0.76, -1.1)
	for sx in [-0.18, 0.18]:
		mk_part.call(Geo.box(0.09, 0.44, 0.55), steel_dark, sx, 0.66, 0.5)
		mk_part.call(Geo.box(0.09, 0.44, 0.55), steel_dark, sx, 0.66, -1.3)
	mk_part.call(Geo.box(0.44, 0.16, 2.6), steel_dark, 0.0, 0.95, -0.4)
	mk_part.call(Geo.box(0.28, 0.07, 2.6), steel, 0.0, 1.06, -0.4)
	mk_part.call(Geo.box(0.07, 0.2, 0.24), steel_dark, -0.11, 0.72, 0.42)
	mk_part.call(Geo.box(0.07, 0.2, 0.24), steel_dark, 0.11, 0.72, 0.42)
	mk_part.call(Geo.box(0.66, 0.72, 2.5), polymer, 0.0, -0.02, -3.15)
	for i in 7:
		mk_part.call(Geo.box(0.72, 0.78, 0.09), polymer, 0.0, -0.02, -2.2 - i * 0.36)
	mk_part.call(Geo.box(0.54, 0.6, 0.45), polymer, 0.0, -0.02, -4.55)
	mk_part.call(Geo.cylinder(0.12, 0.13, 2.9, 10.0), steel_dark, 0.0, 0.1, -5.5, PI / 2.0)
	mk_part.call(Geo.cylinder(0.08, 0.08, 1.3, 8.0), steel_dark, 0.0, 0.34, -4.9, PI / 2.0)
	mk_part.call(Geo.cylinder(0.19, 0.22, 0.95, 10.0), steel_dark, 0.0, 0.1, -7.0, PI / 2.0)
	mk_part.call(Geo.cylinder(0.24, 0.24, 0.16, 10.0), steel_dark, 0.0, 0.1, -6.5, PI / 2.0)
	mk_part.call(Geo.box(0.1, 0.55, 0.1), steel_dark, 0.0, 0.5, -6.25)
	mk_part.call(Geo.box(0.08, 0.5, 0.3), steel_dark, -0.17, 0.5, -6.25)
	mk_part.call(Geo.box(0.08, 0.5, 0.3), steel_dark, 0.17, 0.5, -6.25)
	mk_part.call(Geo.box(0.06, 0.2, 0.12), steel_dark, 0.0, -0.12, -6.25)
	gun_mag_mesh = Grp.new()
	for _e1 in [[0.15, 0.0, 0.12], [-0.45, -0.17, 0.28], [-1.0, -0.42, 0.44]]:
		var my = _e1[0]
		var mz = _e1[1]
		var mrx = _e1[2]
		var seg = Msh.new(Geo.box(0.56, 0.8, 0.84), steel)
		seg.position = Vector3(0.0, my, mz)
		seg.rotation.x = mrx
		gun_mag_mesh.add(seg)
	var mag_base = Msh.new(Geo.box(0.64, 0.16, 0.95), steel_dark)
	mag_base.position = Vector3(0.0, -1.42, -0.58)
	mag_base.rotation.x = 0.48
	gun_mag_mesh.add(mag_base)
	gun_mag_mesh.position = Vector3(MAG_REST.x, MAG_REST.y, MAG_REST.z)
	gun_mag_mesh.rotation.x = MAG_REST.get("rx")
	gun_mesh.add(gun_mag_mesh)
	mk_part.call(Geo.box(0.46, 1.0, 0.55), polymer, 0.0, -0.95, 0.7, 0.3)
	mk_part.call(Geo.box(0.5, 0.2, 0.62), polymer, 0.0, -0.48, 0.64, 0.3)
	mk_part.call(Geo.box(0.14, 0.42, 1.02), steel_dark, 0.0, -0.62, 1.3)
	mk_part.call(Geo.box(0.07, 0.28, 0.09), steel_dark, 0.0, -0.5, 1.12, 0.25)
	mk_part.call(Geo.box(0.26, 0.26, 2.2), polymer, 0.0, 0.1, 2.5)
	mk_part.call(Geo.box(0.3, 1.45, 0.3), polymer, 0.0, -0.42, 3.5)
	mk_part.call(Geo.box(0.34, 1.55, 0.16), steel_dark, 0.0, -0.42, 3.68)
	mk_part.call(Geo.box(0.24, 0.22, 1.1), polymer, 0.0, 0.29, 2.8)
	var strut = Msh.new(Geo.box(0.22, 0.22, 1.0), polymer)
	place_limb(strut, 0.0, -0.5, 1.4, 0.0, -1.05, 3.42)
	gun_mesh.add(strut)
	bolt_handle = mk_part.call(Geo.box(0.44, 0.16, 0.46), steel, 0.45, 0.15, 0.4)
	var glove = Mtl.phong({color = 0x3a3d42, shininess = 16.0, specular = 0x22242a})
	var sleeve = Mtl.phong({color = 0x4a4d3c, shininess = 8.0, specular = 0x181a14})
	var skin = Mtl.phong({color = 0xd09a66, shininess = 10.0, specular = 0x241a12})
	var wrap_finger = func(parent, mat, cx, cy, cz, r, a0, a1, seg, thick, wrap_z, tip_mat):
		var l = absf(a1 - a0) * r / (seg - 1.0) * 1.3
		for k in Kit.count(seg):
			var a = a0 + (a1 - a0) * (k / (seg - 1.0))
			var m = tip_mat if tip_mat and k >= seg - 2.0 else mat
			var b = Msh.new(Geo.box(thick, l, thick) if wrap_z else Geo.box(l, thick, thick), m)
			if wrap_z:
				b.position = Vector3(cx + cos(a) * r, cy + sin(a) * r, cz)
				b.rotation.z = a
			else:
				b.position = Vector3(cx + cos(a) * r, cy, cz + sin(a) * r)
				b.rotation.y = a + PI / 2.0
			parent.add(b)
	right_arm = Grp.new()
	var grip_hand = Grp.new()
	grip_hand.position = Vector3(0.0, -0.95, 0.72)
	grip_hand.rotation.z = 0.25
	var palm_r = Msh.new(Geo.box(0.36, 0.85, 0.6), glove)
	palm_r.position = Vector3(0.3, -0.05, 0.0)
	grip_hand.add(palm_r)
	for i in 3:
		wrap_finger.call(grip_hand, glove, 0.0, 0.24 - i * 0.24, 0.02, 0.34, -0.15, -2.85, 4.0, 0.16, false, skin)
	var trig_f = Msh.new(Geo.box(0.14, 0.14, 0.5), glove)
	trig_f.position = Vector3(0.08, 0.55, -0.32)
	trig_f.rotation.x = 0.35
	grip_hand.add(trig_f)
	var thumb_r = Msh.new(Geo.box(0.16, 0.44, 0.2), glove)
	thumb_r.position = Vector3(0.24, 0.4, 0.1)
	thumb_r.rotation.x = -0.2
	grip_hand.add(thumb_r)
	right_arm.add(grip_hand)
	var cuff_r = Msh.new(Geo.box(0.62, 0.62, 0.5), sleeve)
	cuff_r.position = Vector3(0.45, -1.32, 1.0)
	right_arm.add(cuff_r)
	var fore_r = Msh.new(Geo.box(0.8, 0.8, 1.0), sleeve)
	place_limb(fore_r, 0.45, -1.4, 1.05, 1.7, -3.8, 3.2)
	right_arm.add(fore_r)
	gun_mesh.add(right_arm)
	left_hand = Grp.new()
	var back_l = Msh.new(Geo.box(0.3, 0.9, 1.05), glove)
	back_l.position = Vector3(-0.44, 0.22, -0.05)
	back_l.rotation.z = 0.3
	left_hand.add(back_l)
	var knuck_l = Msh.new(Geo.box(0.26, 0.34, 1.05), glove)
	knuck_l.position = Vector3(-0.3, 0.6, -0.05)
	knuck_l.rotation.z = 0.62
	left_hand.add(knuck_l)
	for i in 4:
		wrap_finger.call(left_hand, glove, 0.0, 0.33, -0.44 + i * 0.26, 0.5, 2.5, 0.15, 4.0, 0.16, true, skin)
	var thumb_l = Msh.new(Geo.box(0.2, 0.24, 0.62), glove)
	thumb_l.position = Vector3(-0.48, -0.1, -0.5)
	thumb_l.rotation = Vector3(-0.25, 0.0, 0.35)
	left_hand.add(thumb_l)
	var thumb_tip_l = Msh.new(Geo.box(0.17, 0.2, 0.3), skin)
	thumb_tip_l.position = Vector3(-0.44, -0.2, -0.9)
	thumb_tip_l.rotation = Vector3(-0.35, 0.0, 0.3)
	left_hand.add(thumb_tip_l)
	var palm_heel = Msh.new(Geo.box(0.3, 0.5, 0.95), glove)
	palm_heel.position = Vector3(-0.42, -0.28, 0.05)
	palm_heel.rotation.z = 0.15
	left_hand.add(palm_heel)
	var wrist_l = Msh.new(Geo.box(0.42, 0.5, 0.5), skin)
	wrist_l.position = Vector3(-0.42, -0.55, 0.42)
	wrist_l.rotation.z = 0.2
	left_hand.add(wrist_l)
	var cuff_l = Msh.new(Geo.box(0.6, 0.55, 0.5), sleeve)
	cuff_l.position = Vector3(-0.45, -0.8, 0.72)
	cuff_l.rotation.z = 0.25
	left_hand.add(cuff_l)
	left_hand.position = LEFT_HAND_REST
	gun_mesh.add(left_hand)
	left_forearm = Msh.new(Geo.box(0.75, 0.75, 1.0), sleeve)
	gun_mesh.add(left_forearm)
	pistol_mesh = Grp.new()
	pistol_slide = Grp.new()
	var p_slide_part = func(geo, mat, x, y, z, rx = 0.0):
		var m = Msh.new(geo, mat)
		m.position = Vector3(x, y, z)
		m.rotation.x = rx
		pistol_slide.add(m)
		return m
	p_slide_part.call(Geo.box(0.46, 0.4, 2.55), steel, 0.0, 0.0, 0.0)
	p_slide_part.call(Geo.box(0.3, 0.09, 2.5), steel_dark, 0.0, 0.23, 0.0)
	for k in 5:
		p_slide_part.call(Geo.box(0.48, 0.3, 0.045), steel_dark, 0.0, 0.0, 0.85 + k * 0.09)
	p_slide_part.call(Geo.box(0.05, 0.22, 0.7), steel_dark, 0.23, 0.06, -0.45)
	p_slide_part.call(Geo.cylinder(0.1, 0.1, 0.2, 8.0), steel_dark, 0.0, 0.0, -1.3, PI / 2.0)
	p_slide_part.call(Geo.box(0.08, 0.16, 0.1), steel_dark, 0.0, 0.28, -1.1)
	p_slide_part.call(Geo.box(0.07, 0.14, 0.12), steel_dark, -0.1, 0.28, 1.15)
	p_slide_part.call(Geo.box(0.07, 0.14, 0.12), steel_dark, 0.1, 0.28, 1.15)
	pistol_slide.position = Vector3(0.0, 0.42, -1.2)
	pistol_mesh.add(pistol_slide)
	var p_part = func(geo, mat, x, y, z, rx = 0.0):
		var m = Msh.new(geo, mat)
		m.position = Vector3(x, y, z)
		m.rotation.x = rx
		pistol_mesh.add(m)
		return m
	p_part.call(Geo.box(0.42, 0.32, 2.15), steel_dark, 0.0, 0.06, -1.0)
	p_part.call(Geo.box(0.44, 0.07, 0.28), steel_dark, 0.0, -0.06, -1.7)
	p_part.call(Geo.box(0.44, 0.07, 0.28), steel_dark, 0.0, -0.06, -1.35)
	p_part.call(Geo.box(0.36, 0.12, 0.42), steel_dark, 0.0, 0.1, 0.18)
	p_part.call(Geo.box(0.1, 0.16, 0.14), steel_dark, 0.0, 0.4, 0.12, 0.4)
	p_part.call(Geo.box(0.1, 0.09, 0.66), steel_dark, 0.0, -0.4, -0.7)
	p_part.call(Geo.box(0.1, 0.32, 0.09), steel_dark, 0.0, -0.26, -1.0)
	p_part.call(Geo.box(0.07, 0.26, 0.07), steel, 0.0, -0.22, -0.58, 0.2)
	p_part.call(Geo.box(0.42, 1.12, 0.56), steel_dark, 0.0, -0.5, -0.18, 0.12)
	p_part.call(Geo.box(0.05, 0.85, 0.46), polymer, -0.22, -0.48, -0.2, 0.12)
	p_part.call(Geo.box(0.05, 0.85, 0.46), polymer, 0.22, -0.48, -0.2, 0.12)
	p_part.call(Geo.box(0.38, 0.07, 0.07), steel_dark, 0.0, -0.35, -0.47, 0.12)
	p_part.call(Geo.box(0.38, 0.07, 0.07), steel_dark, 0.0, -0.58, -0.5, 0.12)
	p_part.call(Geo.box(0.48, 0.15, 0.62), steel_dark, 0.0, -1.03, -0.25, 0.12)
	pistol_mag_mesh = Grp.new()
	var p_mag_body = Msh.new(Geo.box(0.28, 0.92, 0.4), steel)
	pistol_mag_mesh.add(p_mag_body)
	var p_mag_base = Msh.new(Geo.box(0.38, 0.14, 0.52), steel_dark)
	p_mag_base.position = Vector3(0.0, -0.51, -0.03)
	pistol_mag_mesh.add(p_mag_base)
	pistol_mag_mesh.position = Vector3(0.0, -0.72, -0.26)
	pistol_mag_mesh.rotation.x = 0.12
	pistol_mesh.add(pistol_mag_mesh)
	pistol_muzzle = Grp.new()
	pistol_muzzle.position = Vector3(0.0, 0.42, -2.7)
	pistol_mesh.add(pistol_muzzle)
	var p_grip_hand = Grp.new()
	p_grip_hand.position = Vector3(0.0, -0.5, -0.2)
	p_grip_hand.rotation.x = 0.12
	var p_palm = Msh.new(Geo.box(0.32, 0.8, 0.5), glove)
	p_palm.position = Vector3(0.27, -0.05, 0.02)
	p_grip_hand.add(p_palm)
	for i in 3:
		wrap_finger.call(p_grip_hand, glove, 0.0, 0.2 - i * 0.22, -0.02, 0.3, -0.2, -2.8, 4.0, 0.15, false, skin)
	var p_thumb = Msh.new(Geo.box(0.14, 0.38, 0.18), glove)
	p_thumb.position = Vector3(0.22, 0.3, 0.12)
	p_thumb.rotation.x = -0.15
	p_grip_hand.add(p_thumb)
	var p_trig = Msh.new(Geo.box(0.12, 0.13, 0.42), glove)
	p_trig.position = Vector3(0.08, 0.42, -0.5)
	p_trig.rotation.x = 0.25
	p_grip_hand.add(p_trig)
	pistol_mesh.add(p_grip_hand)
	var p_cuff_r = Msh.new(Geo.box(0.55, 0.55, 0.45), sleeve)
	p_cuff_r.position = Vector3(0.32, -1.28, 0.5)
	pistol_mesh.add(p_cuff_r)
	var p_fore_r = Msh.new(Geo.box(0.75, 0.75, 1.0), sleeve)
	place_limb(p_fore_r, 0.32, -1.3, 0.55, 1.6, -3.7, 2.8)
	pistol_mesh.add(p_fore_r)
	p_left_hand = Grp.new()
	var p_palm_l = Msh.new(Geo.box(0.3, 0.75, 0.6), glove)
	p_palm_l.position = Vector3(-0.12, 0.0, 0.02)
	p_left_hand.add(p_palm_l)
	for i in 3:
		wrap_finger.call(p_left_hand, glove, 0.1, 0.24 - i * 0.22, -0.08, 0.36, -0.35, -2.9, 4.0, 0.15, false, skin)
	var p_thumb_l = Msh.new(Geo.box(0.15, 0.14, 0.55), glove)
	p_thumb_l.position = Vector3(-0.28, 0.55, -0.55)
	p_left_hand.add(p_thumb_l)
	var p_thumb_tip = Msh.new(Geo.box(0.13, 0.12, 0.32), glove)
	p_thumb_tip.position = Vector3(-0.26, 0.57, -0.95)
	p_left_hand.add(p_thumb_tip)
	var p_cuff_l = Msh.new(Geo.box(0.55, 0.5, 0.4), sleeve)
	p_cuff_l.position = Vector3(-0.2, -0.35, 0.4)
	p_left_hand.add(p_cuff_l)
	p_left_hand.position = P_LEFT_REST
	pistol_mesh.add(p_left_hand)
	p_left_forearm = Msh.new(Geo.box(0.7, 0.7, 1.0), sleeve)
	pistol_mesh.add(p_left_forearm)
	pistol_mesh.position = Vector3(2.6, -2.3, -5.0)
	pistol_mesh.visible = false
	fps_holder.add(pistol_mesh)
	shotgun_mesh = Grp.new()
	var sg_part = func(geo, mat, x, y, z, rx = 0.0, rz = 0.0):
		var m = Msh.new(geo, mat)
		m.position = Vector3(x, y, z)
		m.rotation.x = rx
		m.rotation.z = rz
		shotgun_mesh.add(m)
		return m
	sg_part.call(Geo.box(0.68, 0.82, 2.7), steel, 0.0, -0.04, 0.1)
	sg_part.call(Geo.box(0.52, 0.24, 2.7), steel, 0.0, 0.44, 0.1)
	sg_part.call(Geo.box(0.05, 0.3, 1.05), steel_dark, 0.35, 0.0, -0.15)
	sg_part.call(Geo.cylinder(0.13, 0.13, 5.4, 10.0), steel_dark, 0.0, 0.15, -4.0, PI / 2.0)
	sg_part.call(Geo.box(0.14, 0.05, 4.9), steel_dark, 0.0, 0.34, -3.95)
	sg_part.call(Geo.cylinder(0.1, 0.1, 4.6, 8.0), steel_dark, 0.0, -0.22, -3.5, PI / 2.0)
	sg_part.call(Geo.box(0.32, 0.62, 0.16), steel_dark, 0.0, -0.03, -5.75)
	sg_part.call(Geo.cylinder(0.15, 0.15, 0.28, 10.0), steel, 0.0, 0.15, -6.6, PI / 2.0)
	sg_pump = Grp.new()
	var sg_pump_body = Msh.new(Geo.box(0.78, 0.6, 1.45), polymer)
	sg_pump.add(sg_pump_body)
	for i in 4:
		var rib = Msh.new(Geo.box(0.86, 0.68, 0.08), polymer)
		rib.position.z = -0.48 + i * 0.32
		sg_pump.add(rib)
	var sg_pump_nose = Msh.new(Geo.box(0.62, 0.48, 0.24), polymer)
	sg_pump_nose.position.z = -0.82
	sg_pump.add(sg_pump_nose)
	sg_pump.position = Vector3(0.0, -0.05, SG_PUMP_Z)
	shotgun_mesh.add(sg_pump)
	sg_part.call(Geo.box(0.1, 0.16, 0.14), steel_dark, 0.0, 0.52, -6.45)
	sg_part.call(Geo.box(0.16, 0.14, 0.35), steel_dark, 0.0, 0.5, 0.9)
	sg_mag_mesh = Grp.new()
	var sg_mag_body = Msh.new(Geo.box(0.48, 1.15, 0.72), steel)
	sg_mag_mesh.add(sg_mag_body)
	var sg_mag_base = Msh.new(Geo.box(0.56, 0.14, 0.8), steel_dark)
	sg_mag_base.position.y = -0.62
	sg_mag_mesh.add(sg_mag_base)
	sg_mag_mesh.position = Vector3(SG_MAG_REST.x, SG_MAG_REST.y, SG_MAG_REST.z)
	sg_mag_mesh.rotation.x = SG_MAG_REST.get("rx")
	shotgun_mesh.add(sg_mag_mesh)
	sg_part.call(Geo.box(0.46, 0.92, 0.62), polymer, 0.0, -0.85, 0.95, 0.3)
	sg_part.call(Geo.box(0.46, 0.5, 2.0), polymer, 0.0, 0.08, 2.4, 0.05)
	sg_part.call(Geo.box(0.5, 0.88, 1.75), polymer, 0.0, -0.42, 2.6, 0.16)
	sg_part.call(Geo.box(0.54, 1.05, 0.18), steel_dark, 0.0, -0.32, 3.56, 0.1)
	sg_part.call(Geo.box(0.12, 0.09, 0.6), steel_dark, 0.0, -0.76, 0.32)
	sg_part.call(Geo.box(0.12, 0.34, 0.09), steel_dark, 0.0, -0.62, 0.04)
	sg_part.call(Geo.box(0.07, 0.26, 0.07), steel, 0.0, -0.58, 0.28, 0.2)
	shotgun_muzzle = Grp.new()
	shotgun_muzzle.position = Vector3(0.0, 0.15, -6.9)
	shotgun_mesh.add(shotgun_muzzle)
	var sg_grip_hand = Grp.new()
	sg_grip_hand.position = Vector3(0.0, -0.85, 0.97)
	sg_grip_hand.rotation.z = 0.25
	var sg_palm = Msh.new(Geo.box(0.36, 0.8, 0.58), glove)
	sg_palm.position = Vector3(0.29, -0.05, 0.0)
	sg_grip_hand.add(sg_palm)
	for i in 3:
		wrap_finger.call(sg_grip_hand, glove, 0.0, 0.24 - i * 0.23, 0.0, 0.33, -0.15, -2.85, 4.0, 0.16, false, skin)
	var sg_thumb_r = Msh.new(Geo.box(0.16, 0.42, 0.2), glove)
	sg_thumb_r.position = Vector3(0.23, 0.38, 0.1)
	sg_thumb_r.rotation.x = -0.2
	sg_grip_hand.add(sg_thumb_r)
	shotgun_mesh.add(sg_grip_hand)
	var sg_cuff_r = Msh.new(Geo.box(0.62, 0.62, 0.5), sleeve)
	sg_cuff_r.position = Vector3(0.45, -1.3, 1.25)
	shotgun_mesh.add(sg_cuff_r)
	var sg_fore_r = Msh.new(Geo.box(0.8, 0.8, 1.0), sleeve)
	place_limb(sg_fore_r, 0.45, -1.38, 1.3, 1.7, -3.8, 3.3)
	shotgun_mesh.add(sg_fore_r)
	sg_left_hand = Grp.new()
	var sg_back_l = Msh.new(Geo.box(0.3, 0.88, 1.0), glove)
	sg_back_l.position = Vector3(-0.46, 0.34, -0.02)
	sg_back_l.rotation.z = 0.3
	sg_left_hand.add(sg_back_l)
	var sg_knuck_l = Msh.new(Geo.box(0.26, 0.32, 1.0), glove)
	sg_knuck_l.position = Vector3(-0.31, 0.72, -0.02)
	sg_knuck_l.rotation.z = 0.62
	sg_left_hand.add(sg_knuck_l)
	for i in 4:
		wrap_finger.call(sg_left_hand, glove, 0.0, 0.45, -0.4 + i * 0.24, 0.52, 2.5, 0.15, 4.0, 0.16, true, skin)
	var sg_thumb_l = Msh.new(Geo.box(0.2, 0.24, 0.6), glove)
	sg_thumb_l.position = Vector3(-0.5, 0.02, -0.45)
	sg_thumb_l.rotation = Vector3(-0.25, 0.0, 0.35)
	sg_left_hand.add(sg_thumb_l)
	var sg_thumb_tip = Msh.new(Geo.box(0.17, 0.2, 0.3), skin)
	sg_thumb_tip.position = Vector3(-0.46, -0.08, -0.82)
	sg_thumb_tip.rotation = Vector3(-0.35, 0.0, 0.3)
	sg_left_hand.add(sg_thumb_tip)
	var sg_palm_heel = Msh.new(Geo.box(0.3, 0.5, 0.9), glove)
	sg_palm_heel.position = Vector3(-0.44, -0.16, 0.08)
	sg_palm_heel.rotation.z = 0.15
	sg_left_hand.add(sg_palm_heel)
	var sg_wrist_l = Msh.new(Geo.box(0.42, 0.5, 0.5), skin)
	sg_wrist_l.position = Vector3(-0.44, -0.45, 0.44)
	sg_wrist_l.rotation.z = 0.2
	sg_left_hand.add(sg_wrist_l)
	var sg_cuff_l = Msh.new(Geo.box(0.6, 0.55, 0.5), sleeve)
	sg_cuff_l.position = Vector3(-0.47, -0.7, 0.74)
	sg_cuff_l.rotation.z = 0.25
	sg_left_hand.add(sg_cuff_l)
	sg_left_hand.position = SG_LEFT_REST
	shotgun_mesh.add(sg_left_hand)
	sg_left_forearm = Msh.new(Geo.box(0.75, 0.75, 1.0), sleeve)
	shotgun_mesh.add(sg_left_forearm)
	shotgun_mesh.position = Vector3(3.0, -2.5, -6.0)
	shotgun_mesh.visible = false
	fps_holder.add(shotgun_mesh)
	WEAPON_DEF.rifle.mesh = gun_mesh
	WEAPON_DEF.pistol.mesh = pistol_mesh
	WEAPON_DEF.shotgun.mesh = shotgun_mesh
	WEAPON_DEF.pistol.muzzlePoint = pistol_muzzle
	WEAPON_DEF.shotgun.muzzlePoint = shotgun_muzzle
	muzzle_point = Grp.new()
	muzzle_point.position = Vector3(0.0, 0.1, -7.4)
	gun_mesh.add(muzzle_point)
	rifle_muzzle = muzzle_point
	WEAPON_DEF.rifle.muzzlePoint = rifle_muzzle
	muzzle_flash = Lamp.new(0xffaa33, 0.0, 60.0, 2.0)
	muzzle_flash.position = Vector3(0.0, 0.0, 0.3)
	Avatar.avatar_gun_tip.add(muzzle_flash)
	var _fn3 = func(g = null, _a1 = null, _a2 = null):
		var grad = g.createRadialGradient.call(32.0, 32.0, 2.0, 32.0, 32.0, 30.0)
		grad.addColorStop.call(0.0, "rgba(255,240,180,1)")
		grad.addColorStop.call(0.35, "rgba(255,170,60,0.85)")
		grad.addColorStop.call(1.0, "rgba(255,120,20,0)")
		g.fillStyle = grad
		g.fillRect.call(0.0, 0.0, 64.0, 64.0)
		g.translate(32.0, 32.0)
		g.fillStyle = "rgba(255,210,120,0.9)"
		for i in 4:
			g.rotate.call(PI / 2.0)
			g.beginPath.call()
			g.move_to(0.0, -2.5)
			g.line_to(30.0, 0.0)
			g.line_to(0.0, 2.5)
			g.close_path()
			g["fill"].call()
	var flash_tex = Tex.make_texture(64.0, 64.0, _fn3)
	muzzle_sprite = Msh.new(Geo.plane(3.2, 3.2), Mtl.basic({
		map = flash_tex, transparent = true, opacity = 0.0, blending = Mtl.ADDITIVE, depthWrite = false,
		depthTest = false, toneMapped = false,
	}))
	muzzle_sprite.position = Vector3(0.0, 0.55, 0.6)
	muzzle_sprite.rotation.x = -PI / 2.0
	muzzle_sprite.render_order = 9.0
	Avatar.avatar_gun_tip.add(muzzle_sprite)
	var cone_geo = Geo.cone(0.55, 2.6, 10.0, 1.0, true)
	cone_geo.rotate_x(PI / 2.0)
	cone_geo.translate(0.0, 0.0, 1.3)
	flash_cone = Msh.new(cone_geo, Mtl.basic({
		color = 0xffca7a, transparent = true, opacity = 0.0, blending = Mtl.ADDITIVE, depthWrite = false,
		depthTest = false, toneMapped = false,
	}))
	flash_cone.position = Vector3(0.0, 0.3, 0.35)
	flash_cone.render_order = 9.0
	Avatar.avatar_gun_tip.add(flash_cone)
	gun_mesh.position = Vector3(3.0, -2.5, -6.0)
	fps_holder.add(gun_mesh)
	Rig.scene.add(Rig.camera)
	launcher_mesh = Grp.new()
	var laun_body = Mtl.phong({color = 0x2c2f26, shininess = 20.0, specular = 0x14160f})
	var laun_metal = Mtl.phong({color = 0x1a1c18, shininess = 40.0, specular = 0x20242a})
	var l_mk = func(geo, mat, x, y, z, rx = 0.0):
		var m = Msh.new(geo, mat)
		m.position = Vector3(x, y, z)
		m.rotation.x = rx
		launcher_mesh.add(m)
		return m
	l_mk.call(Geo.cylinder(0.62, 0.66, 6.4, 12.0), laun_metal, 0.0, 0.15, -3.4, PI / 2.0)
	l_mk.call(Geo.cylinder(0.74, 0.74, 0.5, 12.0), laun_metal, 0.0, 0.15, -6.5, PI / 2.0)
	l_mk.call(Geo.box(1.15, 1.25, 2.8), laun_body, 0.0, 0.0, -0.4)
	l_mk.call(Geo.box(0.72, 1.5, 0.8), laun_body, 0.0, -1.1, 0.5)
	l_mk.call(Geo.box(0.5, 0.6, 2.3), laun_body, 0.0, -0.2, 2.0)
	var launcher_muzzle = Grp.new()
	launcher_muzzle.position = Vector3(0.0, 0.15, -6.6)
	launcher_mesh.add(launcher_muzzle)
	launcher_mesh.position = Vector3(3.0, -2.5, -6.0)
	launcher_mesh.visible = false
	fps_holder.add(launcher_mesh)
	WEAPON_DEF.launcher.mesh = launcher_mesh
	WEAPON_DEF.launcher.muzzlePoint = launcher_muzzle
	medkit_hand_mesh = Grp.new()
	var mk_body = Msh.new(Geo.box(2.3, 0.75, 2.3), Drops.MEDKIT_MAT.get("box"))
	mk_body.position.y = -0.08
	medkit_hand_mesh.add(mk_body)
	var mk_roll = Msh.new(Geo.cylinder(0.24, 0.24, 1.2, 10.0), Drops.MEDKIT_MAT.get("box"))
	mk_roll.rotation.z = PI / 2.0
	mk_roll.position = Vector3(-0.4, 0.3, 0.25)
	medkit_hand_mesh.add(mk_roll)
	var mk_vial = Msh.new(Geo.box(0.38, 0.44, 0.38), Drops.MEDKIT_MAT.get("cross"))
	mk_vial.position = Vector3(0.5, 0.4, -0.35)
	medkit_hand_mesh.add(mk_vial)
	mk_lid = Grp.new()
	mk_lid.position = Vector3(0.0, 0.62, 1.15)
	var mk_lid_plate = Msh.new(Geo.box(2.3, 0.14, 2.3), Drops.MEDKIT_MAT.get("box"))
	mk_lid_plate.position = Vector3(0.0, 0.0, -1.15)
	mk_lid.add(mk_lid_plate)
	var mk_skirt_f = Msh.new(Geo.box(2.34, 0.3, 0.1), Drops.MEDKIT_MAT.get("box"))
	mk_skirt_f.position = Vector3(0.0, -0.18, -2.25)
	mk_lid.add(mk_skirt_f)
	for sx in [-1.14, 1.14]:
		var sk = Msh.new(Geo.box(0.1, 0.3, 2.3), Drops.MEDKIT_MAT.get("box"))
		sk.position = Vector3(sx, -0.18, -1.15)
		mk_lid.add(sk)
	var mk_c1 = Msh.new(Geo.box(1.6, 0.12, 0.5), Drops.MEDKIT_MAT.get("cross"))
	mk_c1.position = Vector3(0.0, 0.12, -1.15)
	mk_lid.add(mk_c1)
	var mk_c2 = Msh.new(Geo.box(0.5, 0.12, 1.6), Drops.MEDKIT_MAT.get("cross"))
	mk_c2.position = Vector3(0.0, 0.12, -1.15)
	mk_lid.add(mk_c2)
	medkit_hand_mesh.add(mk_lid)
	var mk_palm = Msh.new(Geo.box(1.25, 0.32, 1.55), glove)
	mk_palm.position = Vector3(0.0, -0.6, 0.05)
	medkit_hand_mesh.add(mk_palm)
	for i in 4:
		var f = Msh.new(Geo.box(0.2, 0.55, 0.24), glove)
		f.position = Vector3(1.2, -0.28, -0.5 + i * 0.34)
		medkit_hand_mesh.add(f)
	var mk_thumb = Msh.new(Geo.box(0.24, 0.62, 0.26), glove)
	mk_thumb.position = Vector3(-1.2, -0.22, 0.15)
	medkit_hand_mesh.add(mk_thumb)
	var mk_cuff = Msh.new(Geo.box(0.66, 0.66, 0.5), sleeve)
	mk_cuff.position = Vector3(0.2, -0.98, 0.72)
	medkit_hand_mesh.add(mk_cuff)
	var mk_fore = Msh.new(Geo.box(0.8, 0.8, 1.0), sleeve)
	place_limb(mk_fore, 0.22, -1.05, 0.78, 1.7, -3.6, 3.0)
	medkit_hand_mesh.add(mk_fore)
	mk_work_hand = Grp.new()
	var w_palm = Msh.new(Geo.box(0.75, 0.3, 0.95), glove)
	mk_work_hand.add(w_palm)
	for i in 4:
		var wf = Msh.new(Geo.box(0.16, 0.42, 0.2), glove)
		wf.position = Vector3(-0.26 + i * 0.17, -0.16, -0.52)
		wf.rotation.x = -0.55
		mk_work_hand.add(wf)
	var w_thumb = Msh.new(Geo.box(0.18, 0.34, 0.2), glove)
	w_thumb.position = Vector3(0.42, -0.08, -0.05)
	w_thumb.rotation.z = -0.4
	mk_work_hand.add(w_thumb)
	var w_cuff = Msh.new(Geo.box(0.6, 0.5, 0.45), sleeve)
	w_cuff.position = Vector3(0.12, 0.12, 0.55)
	mk_work_hand.add(w_cuff)
	mk_work_hand.position = Vector3(1.15, 1.5, 0.2)
	mk_work_hand.visible = false
	medkit_hand_mesh.add(mk_work_hand)
	medkit_hand_mesh.position = Vector3(2.6, -2.9, -4.8)
	medkit_hand_mesh.visible = false
	fps_holder.add(medkit_hand_mesh)
	apply_start_loadout()


static func attach_muzzle(wpn):
	muzzle_point = Avatar.avatar_gun_tip
	muzzle_sprite.scale = Vector3.ONE * WEAPON_DEF[wpn].get("muzzleScale")


static func start_switch(target):
	switch_target = target
	switch_anim = 0.0
	cancel_reload()
	Sfx.play_sfx(Sfx.sfx_switch)
	Hud.update_ui()


static func pick_start_weapon():
	var w = Kit.or_(St.player.get("weapons"), [])
	return Kit.or_(Kit.at(w, 0.0), "pistol")


static func apply_start_loadout():
	medkit_mode = false
	medkit_channel = 0.0
	if medkit_hand_mesh:
		medkit_hand_mesh.visible = false
	current_weapon = pick_start_weapon()
	last_weapon = Kit.or_((Kit.at(St.player.get("weapons"), 1.0) if Kit.truthy(St.player.get("weapons")) else null), current_weapon)
	for k in WEAPON_DEF:
		WEAPON_DEF[k].mesh.visible = k == current_weapon
	attach_muzzle(current_weapon)


static func try_switch_key(key):
	if switch_anim >= 0.0 or melee_t > 0.0:
		return
	var w = Kit.or_(St.player.get("weapons"), [])
	if not w.size():
		return
	var target = null
	if key == "1":
		target = Kit.at(w, 0.0)
	elif key == "2":
		target = Kit.at(w, 1.0)
	elif key == "3":
		target = Kit.at(w, 2.0)
	else:
		var idx = int(Kit.index_of(w, current_weapon))
		if idx < 0:
			idx = 0
		for n in range(1, w.size() + 1):
			var t = w[(idx + n) % w.size()]
			if t:
				target = t
				break
	if not target:
		return
	if medkit_mode:
		medkit_mode = false
		medkit_channel = 0.0
		if medkit_hand_mesh:
			medkit_hand_mesh.visible = false
		start_switch(target)
		return
	if target != current_weapon:
		start_switch(target)


static func refresh_owned_weapon():
	var w = Kit.or_(St.player.get("weapons"), [])
	if not Kit.at(St.player.get("owned"), current_weapon):
		current_weapon = Kit.or_(Kit.at(w, 0.0), "pistol")
		if not grenade_mode:
			for k in WEAPON_DEF:
				WEAPON_DEF[k].mesh.visible = k == current_weapon
		attach_muzzle(current_weapon)
	if not Kit.at(St.player.get("owned"), last_weapon):
		last_weapon = Kit.or_(Kit.find(w, func(w2): return w2 != current_weapon), current_weapon)
	Hud.update_ui()


static func use_medkit():
	if St.player.get("medkits", NAN) <= 0.0:
		Dom.show_pickup("No medkit", "#b8b8b8")
		return
	if St.player.get("hp", NAN) >= St.player.get("maxHp", NAN):
		Dom.show_pickup("Health already full", "#b8b8b8")
		return
	St.player.medkits -= 1.0
	St.player.hp = minf(St.player.get("maxHp"), St.player.get("hp") + floorf(St.player.get("maxHp") * Cfg.data.player.medkitHealPct + 0.5))
	Sfx.play_sfx(Sfx.sfx_heal)
	Dom.show_pickup("Medkit used", "#ff6b81")
	Hud.update_ui()


static func holster_medkit():
	medkit_mode = false
	medkit_channel = 0.0
	if medkit_hand_mesh:
		medkit_hand_mesh.visible = false
	Dom.set_medkit_bar(null)
	start_switch(current_weapon)


static func finish_medkit():
	St.player.medkits -= 1.0
	St.player.hp = minf(St.player.get("maxHp"), St.player.get("hp") + floorf(St.player.get("maxHp") * Cfg.data.player.medkitHealPct + 0.5))
	Sfx.play_sfx(Sfx.sfx_heal)
	Dom.show_pickup("Medkit used", "#ff6b81")
	holster_medkit()


static func cancel_reload():
	Kit.cancel(St.player.get("reloadTimer"))
	St.player.isReloading = false
	if reload_sfx_node:
		reload_sfx_node.pause.call()
		reload_sfx_node.currentTime = 0.0
		reload_sfx_node = null
	Hud.update_ui()


static func pick_melee_dir():
	var bx = 0.0
	var bz = 0.0
	var bd = INF
	for z in St.robots:
		var dx = z.get("mesh").position.x - Rig.camera.position.x
		var dz = z.get("mesh").position.z - Rig.camera.position.z
		var d = Kit.hypot(dx, dz)
		if d > Cfg.data.melee.get("range") + Cfg.data.robot.bodyHitRadius * Kit.or_(z.get("scl"), 1.0):
			continue
		if d < bd:
			bd = d
			bx = dx
			bz = dz
	if bd < INF and bd > 0.001:
		melee_dir_x = float(bx) / bd
		melee_dir_z = float(bz) / bd
	else:
		St._dir = Rig.camera.world_dir()
		St._dir.y = 0.0
		St._dir = St._dir.normalized()
		melee_dir_x = St._dir.x
		melee_dir_z = St._dir.z


static func try_melee():
	if grenade_mode or medkit_mode or Plr.dodge_active:
		return
	if melee_cd > 0.0 or switch_anim >= 0.0:
		return
	if Plr.stamina < Cfg.data.stamina.meleeCost:
		return
	if St.player.get("isReloading"):
		cancel_reload()
	Plr.drain_stamina(Cfg.data.stamina.meleeCost)
	pick_melee_dir()
	melee_side = -melee_side
	melee_t = MELEE_TIME
	melee_cd = Cfg.data.melee.cooldownSec
	melee_hit_done = false


static func set_aiming(v):
	is_aiming = v


static func do_melee_hit():
	var dmg = Cfg.data.melee.damage if Cfg.data.melee.get("damage") != null else 9999.0
	var dirx = melee_dir_x
	var dirz = melee_dir_z
	var hit = false
	for i in range(St.robots.size() - 1, -1, -1):
		var z = St.robots[i]
		if z.get("invuln"):
			continue
		var dx = z.get("mesh").position.x - Rig.camera.position.x
		var dz = z.get("mesh").position.z - Rig.camera.position.z
		var d = Kit.hypot(dx, dz)
		var scl = Kit.or_(z.get("scl"), 1.0)
		if d > Cfg.data.melee.get("range") + Cfg.data.robot.bodyHitRadius * scl:
			continue
		if (dx * dirx + dz * dirz) / Kit.or_(d, 1.0) < 0.35:
			continue
		hit = true
		z.hp -= maxf(1.0, dmg - Kit.or_(z.get("armor"), 0.0))
		if z.get("hp", NAN) <= 0.0:
			Drops.spawn_drop(z.get("mesh").position)
			Robots.kill_robot(i, {cause = "melee", dirx = dirx, dirz = dirz})
		else:
			Fx.spawn_blood_burst(z.get("mesh").position.x, z.get("mesh").position.y + 7.0 * scl, z.get("mesh").position.z, dirx, dirz, 5.0, 0.9)
			if z.get("state") == "idle":
				z.state = "chasing"
				z.groundY = 0.0
	if Crates.crate_melee_hit(Rig.camera.position.x, Rig.camera.position.z, dirx, dirz, Cfg.data.melee.get("range"), dmg):
		hit = true
	Sfx.play_sfx(Sfx.sfx_melee_hit if hit else Sfx.sfx_melee_swing)
	if hit:
		Dom.hit_marker()
		Hud.update_ui()
		TimeScale.add_hit_stop(0.075, 0.06)
		Rig.add_cam_shake(2.2)
		var hx = Rig.camera.position.x + dirx * Cfg.data.melee.get("range") * 0.8
		var hz = Rig.camera.position.z + dirz * Cfg.data.melee.get("range") * 0.8
		var hy = Rig.camera.position.y - 2.0
		Fx.spawn_ground_puff(hx, hz, 0xffd28a, 3.4, hy)
		Gore.spawn_gibs(hx, hy, hz, 4.0, dirx, dirz, 0.85, 0x9aa1a8, hy - 8.0, 0x14171a)
		Avatar.flash_melee_blades()


static func update_weapon_timers(dt):
	if switch_anim >= 0.0:
		var prev = switch_anim
		switch_anim += dt
		if prev < SWITCH_TIME / 2.0 and switch_anim >= SWITCH_TIME / 2.0 and switch_target:
			if switch_target != current_weapon:
				last_weapon = current_weapon
			current_weapon = switch_target
			switch_target = null
			for k in WEAPON_DEF:
				WEAPON_DEF[k].mesh.visible = k == current_weapon
			attach_muzzle(current_weapon)
			Hud.update_ui()
		if switch_anim >= SWITCH_TIME:
			switch_anim = -1.0
	if melee_cd > 0.0:
		melee_cd -= dt
	if melee_t > 0.0:
		melee_t -= dt
		var k = 1.0 - maxf(0.0, melee_t) / MELEE_TIME
		melee_s = sin(PI * minf(1.0, k))
		if not melee_hit_done and k >= 0.45:
			melee_hit_done = true
			do_melee_hit()
	else:
		melee_s = 0.0
	if medkit_mode:
		if St.mouse.get("isDown") and St.player.get("medkits", NAN) > 0.0 and St.player.get("hp", NAN) < St.player.get("maxHp", NAN):
			medkit_channel += dt
			if medkit_channel >= Cfg.data.player.medkitUseSec:
				finish_medkit()
		else:
			medkit_channel = 0.0


static func update_weapon_state(dt):
	gun_recoil = maxf(0.0, gun_recoil - dt * 6.0)
	var rc = Kit.or_(Cfg.data.weapons.get("recoil"), {})
	if shot_t >= 0.0:
		shot_t += dt
		if shot_t > shot_dur:
			shot_t = -1.0
	recoil_stack = maxf(0.0, recoil_stack - dt * Kit.or_(rc.get("climbDecayPerSec"), 1.8))
	gun_heat = maxf(0.0, gun_heat - dt * Cfg.data.weapons.heatCoolPerSec)
	var def = WEAPON_DEF[current_weapon]
	def.mesh.position.z = def.get("baseZ") + aim_t * 0.8 + gun_recoil * def.get("kick") - 1.9 * melee_s
	if muzzle_flash.get("intensity") > 0.0:
		muzzle_flash.intensity = maxf(0.0, muzzle_flash.get("intensity") - dt * 42.0)


static func weapon_damage(w):
	var wc = Cfg.data.weapons[w]
	var base = wc.get("damage") if wc and wc.get("damage") != null else Cfg.data.weapons.bulletDamage
	var lvl = St.player.get("weaponLvl")[w] if St.player.get("weaponLvl") != null and Kit.at(St.player.get("weaponLvl"), w) != null else 0.0
	return base * (1.0 + Kit.or_(Cfg.data.weapons.get("upgradeDamagePct"), 0.3) * lvl)


static func weapon_fire_delay(w, lvl = null):
	var wc = Kit.or_(Kit.at(Cfg.data.weapons, w), {})
	var tbl = wc.get("fireDelayByLevel")
	if not tbl is Array or not Kit.len_of(tbl):
		return wc.get("fireDelayMs")
	var l = lvl if lvl != null else St.player.get("weaponLvl")[w] if St.player.get("weaponLvl") != null and Kit.at(St.player.get("weaponLvl"), w) != null else 0.0
	var v = tbl[minf(Kit.len_of(tbl) - 1.0, maxf(0.0, l))]
	return v if v != null else wc.get("fireDelayMs")


static func weapon_fire_sfx(w: String, lvl: float) -> Dictionary:
	var l := int(clampf(roundf(lvl), 0.0, 4.0))
	match w:
		"pistol":
			if l <= 0:
				return {key = Sfx.sfx_pistol, vol = 0.72, rate = 1.00}
			elif l == 1:
				return {key = Sfx.sfx_pistol_t2, vol = 0.76, rate = 1.04}
			elif l == 2:
				return {key = Sfx.sfx_pistol_t2, vol = 0.80, rate = 0.96}
			elif l == 3:
				return {key = Sfx.sfx_pistol_t3, vol = 0.86, rate = 1.02}
			else:
				return {key = Sfx.sfx_pistol_t3, vol = 0.92, rate = 0.94}
		"shotgun":
			if l <= 0:
				return {key = Sfx.sfx_shotgun, vol = 0.80, rate = 1.02}
			elif l == 1:
				return {key = Sfx.sfx_shotgun, vol = 0.84, rate = 0.95}
			elif l == 2:
				return {key = Sfx.sfx_shotgun_t2, vol = 0.88, rate = 1.00}
			elif l == 3:
				return {key = Sfx.sfx_shotgun_t3, vol = 0.90, rate = 1.03}
			else:
				return {key = Sfx.sfx_shotgun_t3, vol = 0.95, rate = 0.95}
		"launcher":
			if l <= 0:
				return {key = Sfx.sfx_launcher_shot, vol = 0.82, rate = 1.02}
			elif l == 1:
				return {key = Sfx.sfx_launcher_shot, vol = 0.86, rate = 0.95}
			elif l == 2:
				return {key = Sfx.sfx_launcher_t2, vol = 0.90, rate = 1.00}
			elif l == 3:
				return {key = Sfx.sfx_rocket_shot, vol = 0.92, rate = 1.02}
			else:
				return {key = Sfx.sfx_rocket_t2, vol = 0.96, rate = 0.96}
		_:
			if l <= 0:
				return {key = Sfx.sfx_shoot, vol = 0.70, rate = 1.00}
			elif l == 1:
				return {key = Sfx.sfx_rifle_t2, vol = 0.74, rate = 1.04}
			elif l == 2:
				return {key = Sfx.sfx_rifle_t2, vol = 0.78, rate = 0.96}
			elif l == 3:
				return {key = Sfx.sfx_rifle_t3, vol = 0.82, rate = 1.03}
			else:
				return {key = Sfx.sfx_rifle_t3, vol = 0.88, rate = 0.95}


static func update_shooting():
	if grenade_mode or medkit_mode or Plr.dodge_active:
		return
	var wpn = St.player[current_weapon]
	var wcfg = Cfg.data.weapons[current_weapon]
	var is_launcher = current_weapon == "launcher"
	var is_rocket = ((St.player.get("weaponLvl").get("launcher") if St.player.get("weaponLvl") != null and St.player.get("weaponLvl").get("launcher") != null else 0.0) >= 3.0 if is_launcher else false)
	if St.mouse.get("isDown") and not St.player.get("isReloading") and switch_anim < 0.0 and melee_t <= 0.0 and Kit.now() - St.player.get("lastShot") > weapon_fire_delay(current_weapon) and wpn.get("ammo", NAN) > 0.0:
		St._tip = muzzle_point.world_pos()
		St._v3 = Rig.camera.world_dir()
		var bdx = St._v3.x
		var bdy = St._v3.y
		var bdz = St._v3.z
		var acc = Cfg.data.weapons.adsAccuracy if is_aiming else 1.0
		var move_pen = Cfg.data.movement.walkSpreadPenalty if Kit.g(St.keys, "w") or St.keys.get("a") or St.keys.get("s") or St.keys.get("d") else 1.0
		var spread = 0.006 if is_launcher else (Cfg.data.weapons.spreadBase + gun_heat * Cfg.data.weapons.spreadBloom) * acc * move_pen
		St._s_right = Rig.camera.matrix_world.basis[int(0.0)]
		St._s_up = Rig.camera.matrix_world.basis[int(1.0)]
		var aim_max = Kit.hypot(Inp.aim_point.x - Rig.camera.position.x, Inp.aim_point.z - Rig.camera.position.z)
		var pellets = Kit.or_(wcfg.get("pellets"), 1.0)
		for pi in Kit.count(pellets):
			var b_mesh = (Grenades.build_rocket_mesh(0.7) if is_rocket else Grenades.build_grenade_mesh(0.7)) if is_launcher else Msh.new(St.GEO.get("bullet"), St.MAT.get("bullet"))
			b_mesh.position = St._tip
			var s_ang = Kit.rnd() * PI * 2.0
			var s_rad = Kit.rnd() * (spread + Kit.or_(wcfg.get("pelletSpread"), 0.0))
			St._v3 = (Vector3(bdx, bdy, bdz) + St._s_right * (cos(s_ang) * s_rad)).normalized()
			if is_launcher:
				if is_rocket:
					b_mesh.look_to(St._tip.x + St._v3.x, St._tip.y + St._v3.y, St._tip.z + St._v3.z)
			else:
				b_mesh.look_to(St._tip.x + St._v3.x, St._tip.y + St._v3.y, St._tip.z + St._v3.z)
				b_mesh.scale = Vector3(1.0, 1.0, 8.5)
			Rig.scene.add(b_mesh)
			St.bullets.append({
				mesh = b_mesh, dir = St._v3,
				speed = Cfg.data.weapons.launcher.roundSpeed if is_launcher else Cfg.data.weapons.bulletSpeed,
				life = Cfg.data.weapons.bulletLife, first = true, damage = weapon_damage(current_weapon),
				explosive = Kit.or_(is_launcher, null),
				explodeR = Cfg.data.grenade.killRadius + 3.5 if is_launcher else null,
				boomSfx = Sfx.sfx_rocket_explode if is_rocket else null, maxDist = aim_max,
				sx = Rig.camera.position.x, sz = Rig.camera.position.z, fx = Kit.or_(pi == 0.0, null),
				px = Rig.camera.position.x, py = Rig.camera.position.y, pz = Rig.camera.position.z,
			})
			St.stats.shots += 1.0
		gun_heat = minf(1.0, gun_heat + Cfg.data.weapons.heatPerShot)
		var cur_lvl = float(St.player.get("weaponLvl")[current_weapon]) if St.player.get("weaponLvl") != null and Kit.at(St.player.get("weaponLvl"), current_weapon) != null else 0.0
		var fire_snd := weapon_fire_sfx(str(current_weapon), cur_lvl)
		Sfx.play_sfx(fire_snd.key, fire_snd.vol, fire_snd.rate)
		wpn.ammo -= 1.0
		St.player.lastShot = Kit.now()
		gun_recoil = 1.0
		fire_burst_fx(wcfg, is_launcher, weapon_fire_delay(current_weapon))
		Hud.update_ui()
	elif St.mouse.get("isDown") and empty_ready and switch_anim < 0.0 and melee_t <= 0.0 and wpn.get("ammo") == 0.0:
		Sfx.play_sfx(Sfx.sfx_empty, 0.6)
		empty_ready = false
	if not St.mouse.get("isDown"):
		empty_ready = true


static func fire_burst_fx(wcfg, is_launcher, delay_ms):
	var rc = Kit.or_(Cfg.data.weapons.get("recoil"), {})
	var kick = Kit.or_((wcfg.get("cameraKick") if wcfg else null), 0.015)
	shot_t = 0.0
	shot_dur = maxf(Kit.or_(rc.get("durMin"), 0.17), minf(Kit.or_(rc.get("durMax"), 0.5), Kit.or_((delay_ms if delay_ms else (wcfg.get("fireDelayMs") if wcfg else null)), 200.0) / 1000.0 * Kit.or_(rc.get("durMul"), 1.7)))
	shot_kick = kick
	shot_side = -1.0 if Kit.rnd() < 0.5 else 1.0
	recoil_stack = minf(1.0, recoil_stack + Kit.or_(rc.get("climbPerShot"), 0.3))
	muzzle_flash.intensity = 3.0 + kick * Kit.or_(rc.get("flashFromKick"), 180.0)
	muzzle_sprite.rotation.z = Kit.rnd() * 6.28
	flash_scale = 3.2 * (0.85 + kick * 22.0 + Kit.rnd() * 0.35)
	if flash_cone:
		flash_cone.visible = true
		flash_cone.rotation.z = Kit.rnd() * 6.28
		var cw = 0.7 + kick * 14.0
		flash_cone.scale = Vector3(cw, cw, 1.0)
	if not is_launcher and Avatar.avatar_gun_tip:
		St._tip = Avatar.avatar_gun_tip.world_pos()
		St._dir = Rig.camera.world_dir()
		var n = Kit.or_(Kit.hypot(St._dir.x, St._dir.z), 1.0)
		Fx.spawn_shell_casing(St._tip.x - St._dir.x / n * 2.5, St._tip.y + 0.6, St._tip.z - St._dir.z / n * 2.5, St._dir.x / n, St._dir.z / n, 0.85 + kick * 12.0)
	if gun_heat > Kit.or_(rc.get("heatSmoke"), 0.75) and Kit.rnd() < 0.3 and Avatar.avatar_gun_tip:
		St._tip = Avatar.avatar_gun_tip.world_pos()
		Fx.spawn_ground_puff(St._tip.x, St._tip.z, 0x9a8f7e, 3.0, St._tip.y + 1.2)
	if kick >= Kit.or_(rc.get("heavyKick"), 0.02) and Avatar.avatar_gun_tip:
		St._tip = Avatar.avatar_gun_tip.world_pos()
		Fx.spawn_ground_puff(St._tip.x, St._tip.z, 0x9a8f7e, 5.0, St._tip.y + 0.4)
		Fx.spawn_ground_puff(St._tip.x, St._tip.z, 0x8f8579, 9.0, Rig.camera.position.y - Plr.eye_h_cur + 0.5)
	Rig.add_cam_shake(kick * Kit.or_(rc.get("camShake"), 26.0))


static func update_weapon_visuals(dt):
	if muzzle_sprite:
		var k = minf(1.0, muzzle_flash.get("intensity") / 3.0)
		muzzle_sprite.material.opacity = k
		muzzle_sprite.scale = Vector3.ONE * (flash_scale / 3.2 * (1.25 - 0.45 * k))
	if flash_cone:
		var kc = minf(1.0, maxf(0.0, (muzzle_flash.get("intensity") - 1.2) / 3.0))
		flash_cone.material.opacity = kc * 0.85
		if kc <= 0.0 and flash_cone.visible:
			flash_cone.visible = false
		elif kc > 0.0:
			flash_cone.scale.z = (0.9 + flash_scale * 0.09) * (1.7 - 0.7 * kc)
	aim_t += ((1.0 if is_aiming else 0.0) - aim_t) * minf(1.0, dt * 12.0)
	var fov = BASE_FOV / (1.0 + (AIM_ZOOM - 1.0) * aim_t)
	if absf(Rig.camera.get("fov") - fov) > 0.01:
		Rig.camera.fov = fov
		Rig.camera.updateProjectionMatrix.call()
	Dom.set_crosshair_alpha(1.0 - aim_t * 0.85)
	var d = WEAPON_DEF[current_weapon]
	var grp = d.get("mesh")
	var moving = (not St.is_game_over if (Kit.g(St.keys, "w") or St.keys.get("a") or St.keys.get("s") or St.keys.get("d")) and not St.is_paused else false)
	gun_bob_t += dt * (7.5 if moving else 2.2)
	var bob_a = (0.09 if moving else 0.03) * (1.0 - aim_t * 0.8)
	var sw_off = 0.0
	var sw_rot = 0.0
	if switch_anim >= 0.0:
		var h = SWITCH_TIME / 2.0
		var p = switch_anim / h if switch_anim < h else maxf(0.0, 1.0 - (switch_anim - h) / h)
		sw_off = -3.4 * p
		sw_rot = 1.0 * p
	grp.position.x = d.get("hipX") * (1.0 - aim_t) + sin(gun_bob_t) * bob_a
	grp.position.y = d.get("hipY") + (d.get("adsY") - d.get("hipY")) * aim_t + absf(cos(gun_bob_t)) * bob_a * 1.4 + sw_off
	var reload_dur = Kit.or_(St.player.get("reloadDurMs"), Cfg.data.weapons[current_weapon].get("reloadMs"))
	if St.player.get("isReloading") and current_weapon == "rifle":
		var rt = float((Kit.now() - reload_start_time) * WEAPON_DEF.get("rifle").get("kfBase")) / reload_dur
		left_hand.position = reload_hand_pos(RELOAD_KF, rt, left_hand.position)
		var env = minf(1.0, rt / 0.25) * clampf((3.0 - rt) / 0.3, 0.0, 1.0)
		gun_rot_x = -0.3 * env
		gun_rot_z = 0.1 * env
		if rt >= 0.35 and rt < 2.05:
			gun_mag_mesh.position = Vector3(left_hand.position.x, left_hand.position.y - 0.35, left_hand.position.z)
			gun_mag_mesh.rotation = Vector3(-0.25, 0.0, 0.35)
		else:
			gun_mag_mesh.position = Vector3(MAG_REST.x, MAG_REST.y, MAG_REST.z)
			gun_mag_mesh.rotation = Vector3(MAG_REST.get("rx"), 0.0, 0.0)
		if rt >= 2.3 and rt < 2.55:
			bolt_handle.position.z = 0.4 + Mth.smooth01((rt - 2.3) / 0.25) * 0.72
		elif rt >= 2.55 and rt < 2.68:
			bolt_handle.position.z = 1.12 - Mth.smooth01((rt - 2.55) / 0.13) * 0.72
		else:
			bolt_handle.position.z = 0.4
	elif St.player.get("isReloading") and current_weapon == "shotgun":
		var rt = float((Kit.now() - reload_start_time) * WEAPON_DEF.get("shotgun").get("kfBase")) / reload_dur
		sg_left_hand.position = reload_hand_pos(SHOTGUN_KF, rt, sg_left_hand.position)
		var env = minf(1.0, rt / 0.25) * clampf((2.6 - rt) / 0.3, 0.0, 1.0)
		gun_rot_x = -0.28 * env
		gun_rot_z = 0.1 * env
		if rt >= 0.3 and rt < 1.75:
			sg_mag_mesh.position = Vector3(sg_left_hand.position.x, sg_left_hand.position.y - 0.35, sg_left_hand.position.z)
			sg_mag_mesh.rotation = Vector3(-0.25, 0.0, 0.35)
		else:
			sg_mag_mesh.position = Vector3(SG_MAG_REST.x, SG_MAG_REST.y, SG_MAG_REST.z)
			sg_mag_mesh.rotation = Vector3(SG_MAG_REST.get("rx"), 0.0, 0.0)
		if rt >= 2.25 and rt < 2.38:
			sg_pump.position.z = SG_PUMP_Z + Mth.smooth01((rt - 2.25) / 0.13) * 0.8
		elif rt >= 2.38 and rt < 2.5:
			sg_pump.position.z = SG_PUMP_Z + 0.8 - Mth.smooth01((rt - 2.38) / 0.12) * 0.8
		else:
			sg_pump.position.z = SG_PUMP_Z
	elif St.player.get("isReloading") and current_weapon == "pistol":
		var rt = float((Kit.now() - reload_start_time) * WEAPON_DEF.get("pistol").get("kfBase")) / reload_dur
		p_left_hand.position = reload_hand_pos(PISTOL_KF, rt, p_left_hand.position)
		var env = minf(1.0, rt / 0.2) * clampf((2.2 - rt) / 0.25, 0.0, 1.0)
		gun_rot_x = -0.22 * env
		gun_rot_z = 0.14 * env
		if rt >= 0.28 and rt < 1.5:
			pistol_mag_mesh.position = Vector3(p_left_hand.position.x, p_left_hand.position.y - 0.45, p_left_hand.position.z)
			pistol_mag_mesh.rotation = Vector3(0.12, 0.0, 0.0)
		else:
			pistol_mag_mesh.position = Vector3(0.0, -0.72, -0.26)
			pistol_mag_mesh.rotation = Vector3(0.12, 0.0, 0.0)
		if rt >= 1.75 and rt < 1.95:
			pistol_slide.position.z = -1.2 + Mth.smooth01((rt - 1.75) / 0.2) * 0.55
		elif rt >= 1.95 and rt < 2.05:
			pistol_slide.position.z = -0.65 - Mth.smooth01((rt - 1.95) / 0.1) * 0.55
		else:
			pistol_slide.position.z = -1.2
	else:
		left_hand.position = left_hand.position.lerp(LEFT_HAND_REST, minf(1.0, dt * 10.0))
		p_left_hand.position = p_left_hand.position.lerp(P_LEFT_REST, minf(1.0, dt * 10.0))
		sg_left_hand.position = sg_left_hand.position.lerp(SG_LEFT_REST, minf(1.0, dt * 10.0))
		gun_rot_x += (0.0 - gun_rot_x) * minf(1.0, dt * 10.0)
		gun_rot_z += (0.0 - gun_rot_z) * minf(1.0, dt * 10.0)
		gun_mag_mesh.position = Vector3(MAG_REST.x, MAG_REST.y, MAG_REST.z)
		gun_mag_mesh.rotation = Vector3(MAG_REST.get("rx"), 0.0, 0.0)
		bolt_handle.position.z = 0.4
		pistol_mag_mesh.position = Vector3(0.0, -0.72, -0.26)
		pistol_mag_mesh.rotation = Vector3(0.12, 0.0, 0.0)
		pistol_slide.position.z = -1.2 + (minf(0.5, gun_recoil * 0.5) if current_weapon == "pistol" else 0.0)
		sg_mag_mesh.position = Vector3(SG_MAG_REST.x, SG_MAG_REST.y, SG_MAG_REST.z)
		sg_mag_mesh.rotation = Vector3(SG_MAG_REST.get("rx"), 0.0, 0.0)
		sg_pump.position.z = SG_PUMP_Z + (minf(0.6, gun_recoil * 0.6) if current_weapon == "shotgun" else 0.0)
	var m_rot_x = 0.0
	var m_rot_y = 0.0
	if melee_s > 0.0:
		if current_weapon != "pistol":
			m_rot_y = 1.15 * melee_s
			m_rot_x = 0.35 * melee_s
		else:
			m_rot_x = -1.2 * melee_s
	grp.rotation.x = gun_rot_x - sw_rot + m_rot_x
	grp.rotation.y = m_rot_y
	grp.rotation.z = gun_rot_z
	place_limb(left_forearm, -1.8, -3.4, -0.5, left_hand.position.x - 0.45, left_hand.position.y - 0.75, left_hand.position.z + 0.8)
	place_limb(p_left_forearm, -1.7, -3.5, 0.3, p_left_hand.position.x - 0.15, p_left_hand.position.y - 0.3, p_left_hand.position.z + 0.35)
	place_limb(sg_left_forearm, -1.8, -3.4, -0.4, sg_left_hand.position.x - 0.45, sg_left_hand.position.y - 0.65, sg_left_hand.position.z + 0.8)
	if medkit_hand_mesh:
		if medkit_mode:
			var p = minf(1.0, float(medkit_channel) / Kit.or_(Cfg.data.player.get("medkitUseSec"), 2.0))
			var mx = 2.6
			var my = -2.9
			var mz = -4.8
			var mrx = 0.0
			var mry = 0.0
			var mrz = 0.0
			if medkit_channel > 0.0:
				var lift = Mth.smooth01(minf(1.0, p * 2.4))
				mx -= 1.9 * lift
				my += 2.05 * lift
				mz += 0.9 * lift
				mrx -= 0.3 * lift
				mry -= 0.35 * lift
				var pump = 0.5 - 0.5 * cos(medkit_channel * 10.0)
				my -= 0.12 * pump * lift
				mrx += 0.07 * pump * lift
				mrz = 0.04 * sin(medkit_channel * 5.0) * lift
				if mk_lid:
					mk_lid.rotation.x = 1.25 * lift
				if mk_work_hand:
					mk_work_hand.visible = lift > 0.55
					mk_work_hand.position = Vector3(1.15 - 0.12 * pump, 1.5 - 0.85 * pump, 0.2)
					mk_work_hand.rotation = Vector3(-0.35 - 0.3 * pump, -0.15, 0.15)
			else:
				mx += sin(gun_bob_t) * 0.06
				my += absf(cos(gun_bob_t)) * 0.05
				if mk_lid:
					mk_lid.rotation.x += (0.0 - mk_lid.rotation.x) * minf(1.0, dt * 10.0)
				if mk_work_hand:
					mk_work_hand.visible = false
			medkit_hand_mesh.position = Vector3(mx, my, mz)
			medkit_hand_mesh.rotation = Vector3(mrx, mry, mrz)
			Dom.set_medkit_bar(p)
		else:
			Dom.set_medkit_bar(null)


static func reset_weapons():
	cancel_reload()
	switch_anim = -1.0
	switch_target = null
	melee_t = 0.0
	melee_cd = 0.0
	melee_s = 0.0
	melee_dir_x = 0.0
	melee_dir_z = -1.0
	for k in WEAPON_DEF:
		WEAPON_DEF[k].mesh.rotation = Vector3(0.0, 0.0, 0.0)
	apply_start_loadout()
	gun_rot_x = 0.0
	gun_rot_z = 0.0
	gun_heat = 0.0
	empty_ready = true
	gun_recoil = 0.0
	shot_t = -1.0
	shot_kick = 0.0
	recoil_stack = 0.0
	if muzzle_flash:
		muzzle_flash.intensity = 0.0
	if flash_cone:
		flash_cone.visible = false
		flash_cone.material.opacity = 0.0
	if muzzle_sprite:
		muzzle_sprite.material.opacity = 0.0
		muzzle_sprite.scale = Vector3.ONE * 1.0
