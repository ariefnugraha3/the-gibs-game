extends RefCounted

# port dari src/entities/player.js

const Avatar = preload("res://src/game/rules/entities/avatar.gd")
const Cfg = preload("res://src/game/engine/cfg.gd")
const Dom = preload("res://src/game/engine/dom.gd")
const Fx = preload("res://src/game/engine/fx.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Rig = preload("res://src/game/engine/rig.gd")
const SceneMan = preload("res://src/game/rules/core/scene_man.gd")
const Sfx = preload("res://src/game/engine/sfx.gd")
const St = preload("res://src/game/rules/core/st.gd")
const V3 = preload("res://src/game/engine/v3.gd")
const Weapons = preload("res://src/game/rules/entities/weapons.gd")

static var stamina = null
static var sta_exhausted = null
static var eye_h_cur = null
static var dodge_active = null
static var dodge_progress = null
static var dodge_dir_x = null
static var dodge_dir_z = null
static var dodge_t = null
static var dodge_cd = null
static var _fwd = null
static var foot_t = null
static var z_step_t = null
static var DODGE_SHAPE_AREA = null
static var DODGE_SPEED_NORM = null
static var move_target = null
static var move_last_d = null
static var move_stuck_t = null
static var analog_move := Vector2.ZERO


static func _boot():
	stamina = 100.0
	sta_exhausted = false
	eye_h_cur = 11.4
	dodge_active = false
	dodge_progress = 0.0
	dodge_dir_x = 0.0
	dodge_dir_z = 0.0
	dodge_t = 0.0
	dodge_cd = 0.0
	_fwd = Vector3()
	foot_t = 0.0
	z_step_t = 0.0
	var _fn1 = func():
		var s = 0.0
		var n = 2000.0
		for i in Kit.count(n):
			s += dodge_speed_shape((i + 0.5) / n)
		return s / n
	DODGE_SHAPE_AREA = _fn1.call()
	DODGE_SPEED_NORM = 0.5 / DODGE_SHAPE_AREA
	move_target = null
	move_last_d = INF
	move_stuck_t = 0.0
	analog_move = Vector2.ZERO


static func dodge_speed_shape(p):
	var rise = minf(1.0, maxf(0.0, (p - 0.08) / 0.1))
	var fall = 1.0 - minf(1.0, maxf(0.0, (p - 0.18) / 0.82))
	return rise * rise * (3.0 - 2.0 * rise) * fall * fall


static func dir_speed_mul(mx, mz):
	_fwd = Rig.camera.world_dir()
	var al = Kit.or_(Kit.hypot(_fwd.x, _fwd.z), 1.0)
	var dot = (mx * _fwd.x + mz * _fwd.z) / al
	var m = Cfg.data.movement
	return m.get("strafeWeight") + (1.0 - m.get("strafeWeight")) * dot if dot >= 0.0 else m.get("strafeWeight") + (m.get("backpedalWeight") - m.get("strafeWeight")) * -dot


static func drain_stamina(n):
	stamina -= n
	if stamina <= 0.0:
		stamina = 0.0
		sta_exhausted = true


static func try_dodge():
	if dodge_active or dodge_cd > 0.0 or sta_exhausted or Weapons.medkit_mode:
		return
	if stamina < Cfg.data.dodge.staminaCost:
		return
	drain_stamina(Cfg.data.dodge.staminaCost)
	var fwd = (1.0 if Kit.g(St.keys, "w") else 0.0) - (1.0 if St.keys.get("s") else 0.0)
	var side = (1.0 if St.keys.get("a") else 0.0) - (1.0 if St.keys.get("d") else 0.0)
	if fwd == 0.0 and side == 0.0 and analog_move.length_squared() > 0.015:
		fwd = -analog_move.y
		side = -analog_move.x
	if fwd != 0.0 or side != 0.0:
		var mx = fwd * Rig.SCREEN_UP.x + side * Rig.SCREEN_LEFT.x
		var mz = fwd * Rig.SCREEN_UP.z + side * Rig.SCREEN_LEFT.z
		var inv = 1.0 / Kit.hypot(mx, mz)
		dodge_dir_x = mx * inv
		dodge_dir_z = mz * inv
	else:
		_fwd = Rig.camera.world_dir()
		var h = Kit.or_(Kit.hypot(_fwd.x, _fwd.z), 1.0)
		dodge_dir_x = -_fwd.x / h
		dodge_dir_z = -_fwd.z / h
	dodge_active = true
	dodge_progress = 0.0
	dodge_t = Cfg.data.dodge.durationSec
	dodge_cd = Cfg.data.dodge.cooldownSec
	St.set_dodge_invuln(true)
	clear_move_target()
	var fy = Rig.camera.position.y - eye_h_cur
	Fx.spawn_ground_puff(Rig.camera.position.x, Rig.camera.position.z, 0xb8a58c, 4.5, fy + 0.5)
	Sfx.play_sfx(Sfx.sfx_dodge, 0.55)


static func set_move_target(x, z):
	move_target = {x = x, z = z}
	move_last_d = INF
	move_stuck_t = 0.0
	Avatar.show_move_marker(x, Rig.camera.position.y - eye_h_cur, z)


static func clear_move_target():
	move_target = null
	Avatar.hide_move_marker()


static func reset_player_state():
	St.player.vy = 0.0
	St.player.onGround = true
	eye_h_cur = Cfg.data.player.eyeHeight
	stamina = Cfg.data.stamina.get("max")
	sta_exhausted = false
	dodge_active = false
	dodge_progress = 0.0
	dodge_t = 0.0
	dodge_cd = 0.0
	St.set_dodge_invuln(false)
	Dom.set_stamina_bar(1.0, false, true)


static func update_player_movement(dt, step_):
	var old_x = Rig.camera.position.x
	var old_z = Rig.camera.position.z
	var fwd = (1.0 if Kit.g(St.keys, "w") else 0.0) - (1.0 if St.keys.get("s") else 0.0)
	var side = (1.0 if St.keys.get("a") else 0.0) - (1.0 if St.keys.get("d") else 0.0)
	var analog_mag := 0.0
	if fwd == 0.0 and side == 0.0 and analog_move.length_squared() > 0.014:
		analog_mag = clampf((analog_move.length() - 0.12) / 0.88, 0.25, 1.0)
		fwd = -analog_move.y
		side = -analog_move.x
	var key_move = fwd != 0.0 or side != 0.0
	if key_move and move_target != null:
		clear_move_target()
	var moving = (key_move if key_move else move_target != null)
	stamina = minf(Cfg.data.stamina.get("max"), stamina + Cfg.data.stamina.regenPerSec * dt)
	if sta_exhausted and stamina >= Cfg.data.stamina.recoverThreshold:
		sta_exhausted = false
	Dom.set_stamina_bar(float(stamina) / Cfg.data.stamina.get("max"), sta_exhausted, stamina > Cfg.data.stamina.get("max") * 0.45)
	if dodge_cd > 0.0:
		dodge_cd -= dt
	var medkit_mul = Cfg.data.player.medkitSlowMul if Weapons.medkit_mode else 1.0
	if dodge_active:
		dodge_t -= dt
		dodge_progress = minf(1.0, 1.0 - maxf(0.0, dodge_t) / Cfg.data.dodge.durationSec)
		var spd = Cfg.data.dodge.speed * DODGE_SPEED_NORM * dodge_speed_shape(dodge_progress) * step_
		Rig.camera.position.x += dodge_dir_x * spd
		Rig.camera.position.z += dodge_dir_z * spd
		if dodge_t <= 0.0:
			dodge_active = false
			dodge_progress = 1.0
			St.set_dodge_invuln(false)
			var ly = Rig.camera.position.y - eye_h_cur
			Fx.spawn_ground_puff(Rig.camera.position.x, Rig.camera.position.z, 0xb8a58c, 5.5, ly + 0.6)
			Sfx.play_sfx(Sfx.sfx_footstep_land, 0.55)
			Rig.add_cam_shake(1.4)
	else:
		var move_speed = St.player.get("speed") * medkit_mul * step_
		if key_move:
			var h = Kit.hypot(fwd, side)
			var mx = fwd * Rig.SCREEN_UP.x + side * Rig.SCREEN_LEFT.x
			var mz = fwd * Rig.SCREEN_UP.z + side * Rig.SCREEN_LEFT.z
			var mul = dir_speed_mul(mx / h, mz / h)
			var k = move_speed * (analog_mag if analog_mag > 0.0 else 1.0) * mul / h
			Rig.camera.position.x += mx * k
			Rig.camera.position.z += mz * k
		elif move_target != null:
			var dx = move_target.x - Rig.camera.position.x
			var dz = move_target.z - Rig.camera.position.z
			var d = Kit.hypot(dx, dz)
			if d < 3.5:
				clear_move_target()
			else:
				var mul = dir_speed_mul(dx / d, dz / d)
				var k = minf(move_speed * mul, d) / d
				Rig.camera.position.x += dx * k
				Rig.camera.position.z += dz * k
				if d < move_last_d - 0.05:
					move_last_d = d
					move_stuck_t = 0.0
				else:
					move_stuck_t += dt
					if move_stuck_t > 1.2:
						clear_move_target()
	var zbody_r: float = Cfg.data.robot.bodyBlockRadius
	var cp := Rig.camera.position
	var cx := cp.x
	var cz := cp.z
	var max_br := zbody_r * 2.5
	for zi in St.robots.size():
		var zb: Dictionary = St.robots[zi]
		var st: String = zb.state
		if st != "chasing" and st != "idle":
			continue
		var zm: Node3D = zb.mesh
		if not zm.visible:
			continue
		var zp := zm.position
		var zdx := cx - zp.x
		if zdx >= max_br or zdx <= -max_br:
			continue
		var zdz := cz - zp.z
		if zdz >= max_br or zdz <= -max_br:
			continue
		var scl = zb.get("scl")
		var br: float = zbody_r * (float(scl) if scl else 1.0)
		var d2 := zdx * zdx + zdz * zdz
		if d2 < br * br and d2 > 1e-6:
			var zd := sqrt(d2)
			var push := (br - zd) / zd
			cx += zdx * push
			cz += zdz * push
	if cx != cp.x or cz != cp.z:
		Rig.camera.position.x = cx
		Rig.camera.position.z = cz
	var feet_now = Rig.camera.position.y - eye_h_cur
	var _p1 := V3.of(Rig.camera.position)
	SceneMan.active_scene.player_collide(_p1, old_x, old_z, feet_now)
	Rig.camera.position = _p1.v()
	var feet_y = Rig.camera.position.y - eye_h_cur
	var g_h = SceneMan.active_scene.ground_height(Rig.camera.position.x, Rig.camera.position.z, feet_y)
	var was_airborne = not St.player.get("onGround")
	St.player.vy -= Cfg.data.player.gravity * dt
	var new_feet = feet_y + St.player.get("vy") * dt
	if new_feet <= g_h and St.player.get("vy", NAN) <= 0.0:
		new_feet = g_h
		St.player.vy = 0.0
		St.player.onGround = true
		if was_airborne:
			Sfx.play_sfx(Sfx.sfx_footstep_land, 0.55)
	else:
		St.player.onGround = false
	eye_h_cur = Cfg.data.player.eyeHeight
	Rig.camera.position.y = new_feet + eye_h_cur
	if St.player.get("onGround") and moving and not dodge_active:
		foot_t -= dt
		if foot_t <= 0.0:
			Sfx.play_sfx(Sfx.sfx_footstep, 0.4)
			foot_t = 0.42
	else:
		foot_t = 0.12
	z_step_t -= dt
	if z_step_t <= 0.0:
		var nd = 120.0
		var nz = null
		for zi in St.robots.size():
			var zz = St.robots[zi]
			if zz.get("state") != "chasing" or zz.get("moving") == false:
				continue
			var d = Kit.hypot(zz.get("mesh").position.x - Rig.camera.position.x, zz.get("mesh").position.z - Rig.camera.position.z)
			if d < nd:
				nd = d
				nz = zz
		if nz and nz.get("stepPulse", NAN) > 0.6:
			nz.stepPulse = 0.0
			z_step_t = 0.34
			Sfx.play_sfx(Sfx.sfx_robot_step, maxf(0.08, 0.5 * (1.0 - nd / 120.0)))
		elif not nz:
			z_step_t = 0.3
