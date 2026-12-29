extends RefCounted

# port dari src/entities/robots.js

const Achv = preload("res://src/game/engine/achv.gd")
const Cfg = preload("res://src/game/engine/cfg.gd")
const Dom = preload("res://src/game/engine/dom.gd")
const Dress = preload("res://src/game/engine/dress.gd")
const Drops = preload("res://src/game/rules/entities/drops.gd")
const Fx = preload("res://src/game/engine/fx.gd")
const Game = preload("res://src/game/rules/core/game.gd")
const Geo = preload("res://src/game/engine/geo.gd")
const Gore = preload("res://src/game/rules/entities/gore.gd")
const Hud = preload("res://src/game/engine/hud.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Mth = preload("res://src/game/rules/core/mth.gd")
const Nav = preload("res://src/game/engine/nav.gd")
const Rig = preload("res://src/game/engine/rig.gd")
const SceneMan = preload("res://src/game/rules/core/scene_man.gd")
const Sfx = preload("res://src/game/engine/sfx.gd")
const St = preload("res://src/game/rules/core/st.gd")
const TimeScale = preload("res://src/game/rules/core/time_scale.gd")

const EYE_RED := 0xff2020
const CLAW_TIME := 0.4
const RECOIL_T := 0.25
const GUN_IDLE_Y := -3.9
const GUN_IDLE_RX := PI / 2.0
const TAU_R := PI * 2.0
const HEAD_BASE_Y := 10.3
const PLAYER_BLOOD_HEX := 0xb51a1a

static var CLASS_LOOK = null
static var RG = null
static var pending_booms = null
static var pending_splash = null
static var _eb_dir = null
static var _eb_pos = null


static func _boot():
	CLASS_LOOK = {
		C = {armor = 0x5d371d, glow = 0xca6421}, B = {armor = 0x4d545b, glow = 0xa6bbc9},
		A = {armor = 0x796620, glow = 0xe3b81c}, boss = {armor = 0x3a2f42, glow = 0xcc253d},
	}
	var _fn1 = func():
		var g = Geo.cylinder(1.5, 1.0, 4.4, 10.0, 1.0)
		g.scale(1.0, 1.0, 0.68)
		return g
	var _fn2 = func():
		var g = Geo.cylinder(0.95, 1.05, 1.8, 10.0, 1.0)
		g.scale(1.0, 1.0, 0.9)
		return g
	RG = {
		torso = _fn1.call(), chest = ellip_geo(1.32, 1.42, 0.95, 0.6, 10.0, 6.0),
		pelvis = ellip_geo(0.92, 1.32, 0.6, 0.95, 8.0, 5.0), core = ellip_geo(0.4, 1.0, 1.3, 0.7, 8.0, 5.0),
		pack = Geo.box(1.85, 2.3, 0.95), shoulders = ellip_geo(1.0, 2.05, 0.66, 0.92, 10.0, 6.0),
		pad = ellip_geo(0.7, 1.05, 0.8, 1.0, 8.0, 5.0), neck = Geo.cylinder(0.34, 0.46, 0.9, 8.0),
		head = _fn2.call(), crown = ellip_geo(1.0, 0.98, 0.55, 0.9, 10.0, 5.0),
		visor = Geo.box(1.5, 0.42, 0.5), antenna = Geo.cylinder(0.06, 0.06, 1.4, 5.0),
		antennaTip = ellip_geo(0.16, 1.0, 1.0, 1.0, 6.0, 4.0), arm = Geo.cylinder(0.46, 0.36, 3.7, 8.0),
		elbow = ellip_geo(0.5, 1.0, 1.0, 1.0, 7.0, 5.0), claw = Geo.cone(0.52, 1.35, 6.0),
		gunBody = Geo.box(0.46, 0.66, 2.4), gun = Geo.cylinder(0.14, 0.14, 1.9, 8.0),
		gunMuzzle = Geo.cylinder(0.24, 0.24, 0.45, 8.0), gunMag = Geo.box(0.26, 0.85, 0.5),
		gunStock = Geo.box(0.38, 0.55, 1.0), thigh = Geo.cylinder(0.64, 0.5, 3.0, 8.0),
		hipBall = ellip_geo(0.62, 1.0, 1.0, 1.0, 7.0, 5.0),
		kneePad = ellip_geo(0.56, 1.0, 0.85, 1.0, 7.0, 5.0), shin = Geo.cylinder(0.42, 0.58, 2.7, 8.0),
		foot = ellip_geo(0.62, 1.1, 0.55, 1.85, 7.0, 5.0),
	}
	pending_booms = []
	pending_splash = []
	_eb_dir = Vector3()
	_eb_pos = Vector3()


static func attacker_angle(ax, az):
	var dx = ax - Rig.camera.position.x
	var dz = az - Rig.camera.position.z
	return atan2(dx, -dz)


static func reach_for_scale(scl, base = 1.0):
	if base == null:
		base = 1.0
	var need = (Cfg.data.robot.bodyBlockRadius * scl + 0.5 - Cfg.data.player.radius) / Cfg.data.robot.stopRange
	return maxf(base, need)


static func ellip_geo(r, sx, sy, sz, ws = 8.0, hs = 6.0):
	var g = Geo.sphere(r, ws, hs)
	g.scale(sx, sy, sz)
	return g


static func build_robot_mesh(cls = "C"):
	return Dress.robot(cls if cls else "C")


static func wrap_ang_r(a):
	a = fmod(a, TAU_R)
	if a > PI:
		a -= TAU_R
	elif a < -PI:
		a += TAU_R
	return a


static func ang_bump_r(th, c, w):
	var d = wrap_ang_r(th - c)
	return exp(-(d * d) / (2.0 * w * w))


static var _sep_xs := PackedFloat64Array()
static var _sep_zs := PackedFloat64Array()
static var _sep_rad := PackedFloat64Array()
static var _sep_mode := PackedByteArray()
static var _sep_awake := PackedInt32Array()
static var _compat_checked := false
static var _is_compat := false


static func _gl_compat() -> bool:
	if not _compat_checked:
		_compat_checked = true
		_is_compat = RenderingServer.get_current_rendering_method() == "gl_compatibility"
	return _is_compat


static func _pose_leg(th: float, hip: Node3D, knee: Node3D, ankle: Node3D, sw: float, kn_swing: float, kn_stance: float) -> void:
	var sw2 := sin(th)
	hip.rotation.x = -signf(sw2) * pow(absf(sw2), 0.8) * sw
	var k: float = kn_swing * ang_bump_r(th, 0.15, 0.8) + kn_stance * ang_bump_r(th, PI, 0.75)
	knee.rotation.x = k
	if ankle:
		ankle.rotation.x = -0.28 * k + 0.26 * ang_bump_r(th, 4.55, 0.55) - 0.15 * ang_bump_r(th, 1.62, 0.5)


static func animate_robot_rig(z, dt):
	var r = z.get("rig")
	if not Kit.truthy(r):
		return
	var st: String = z.state
	if st == "idle" or z.get("navIdle"):
		animate_robot_idle(z, r, dt)
		return
	var mesh: Node3D = z.get("mesh")
	if dt > 0.0 and mesh:
		var yaw_now = mesh.rotation.y
		var dy = wrap_ang_r(yaw_now - (z.get("_prevYaw") if z.get("_prevYaw") != null else yaw_now))
		z._prevYaw = yaw_now
		var target = clampf(-(float(dy) / dt) * 0.055, -0.2, 0.2)
		z._bank = Kit.or_(z.get("_bank"), 0.0) + (target - Kit.or_(z.get("_bank"), 0.0)) * minf(1.0, dt * 7.0)
	if st == "jumping":
		r.thighL.rotation.x = -1.1
		r.thighR.rotation.x = -1.1
		r.shinL.rotation.x = 1.3
		r.shinR.rotation.x = 1.3
		r.armL.rotation.x = -1.7
		r.armR.rotation.x = -1.7
		r.inner.position.y = 0.0
		return
	var on_scr := mesh != null and mesh.visible and Rig.on_screen(mesh.position, 18.0)
	if not on_scr:
		if z.get("moving") == false:
			z._gaitLean = 0.0
			z._gaitTwist = 0.0
			z._gaitHeadX = 0.0
			z.phase += dt * 1.5
		else:
			if z.get("gaitVar") == null:
				z.gaitVar = 0.88 + Kit.rnd() * 0.26
			var mass_o: float = Kit.or_(z.get("scl"), 1.0)
			z.phase += dt * (7.5 + z.get("speed") * 7.0) * z.get("gaitVar") / mass_o
			if z.get("phase", NAN) > TAU_R:
				z.phase -= TAU_R
			var beat_o = Kit.band(floorf((z.get("phase") + PI / 2.0) / PI), 1.0)
			if z.get("_stepBeat") != beat_o:
				z._stepBeat = beat_o
				z.stepPulse = 1.0
		if z.get("stepPulse", NAN) > 0.0:
			z.stepPulse = maxf(0.0, z.get("stepPulse") - dt * 5.0)
		if z.get("ranged"):
			z.aimT = Kit.or_(z.get("aimT"), 0.0) + ((1.0 if z.get("aiming") else 0.0) - Kit.or_(z.get("aimT"), 0.0)) * minf(1.0, dt * 8.0)
			if z.get("recoilT", NAN) > 0.0:
				z.recoilT -= dt
		if not (z.get("windT", NAN) > 0.0) and z.get("clawT", NAN) > 0.0:
			z.clawT -= dt
		return
	if z.has("_k8"):
		idle_pose(z, r)
	var d_clr = minf(1.0, dt * 6.0)
	r.head.rotation.y += (0.0 - r.get("head").rotation.y) * d_clr
	r.inner.rotation.z += (0.0 - r.get("inner").rotation.z) * d_clr
	r.inner.position.x += (0.0 - r.get("inner").position.x) * d_clr
	if r.get("gunR") and r.get("gunR").position.y != GUN_IDLE_Y:
		r.gunR.position.y = GUN_IDLE_Y
		r.gunR.rotation.x = GUN_IDLE_RX
	if z.get("moving") == false:
		var damp = minf(1.0, dt * 8.0)
		r.thighL.rotation.x += (0.0 - r.get("thighL").rotation.x) * damp
		r.thighR.rotation.x += (0.0 - r.get("thighR").rotation.x) * damp
		r.shinL.rotation.x += (0.0 - r.get("shinL").rotation.x) * damp
		r.shinR.rotation.x += (0.0 - r.get("shinR").rotation.x) * damp
		r.inner.position.y += (0.0 - r.get("inner").position.y) * damp
		if r.get("ankleL"):
			r.ankleL.rotation.x += (0.0 - r.get("ankleL").rotation.x) * damp
			r.ankleR.rotation.x += (0.0 - r.get("ankleR").rotation.x) * damp
		r.inner.position.x += (0.0 - r.get("inner").position.x) * damp
		r.head.position.y += (HEAD_BASE_Y - r.get("head").position.y) * damp
		r.inner.rotation.z = Kit.or_(z.get("_bank"), 0.0)
		if not z.get("ranged"):
			r.armL.rotation.z += (0.0 - r.get("armL").rotation.z) * damp
			r.armR.rotation.z += (0.0 - r.get("armR").rotation.z) * damp
		z._gaitLean = 0.0
		z._gaitTwist = 0.0
		z._gaitHeadX = 0.0
		z.phase += dt * 1.5
		var s2 = sin(z.get("phase"))
		if not z.get("ranged"):
			r.armL.rotation.x = -1.15 + s2 * 0.06
			r.armR.rotation.x = -1.15 - s2 * 0.06
		r.head.rotation.z = s2 * 0.04
	else:
		if z.get("gaitVar") == null:
			z.gaitVar = 0.88 + Kit.rnd() * 0.26
		var mass = Kit.or_(z.get("scl"), 1.0)
		var run_k = clampf((z.get("speed") - 0.5) / 0.5, 0.0, 1.0)
		z.phase += dt * (7.5 + z.get("speed") * 7.0) * z.get("gaitVar") / mass
		if z.get("phase", NAN) > TAU_R:
			z.phase -= TAU_R
		var ph = z.get("phase")
		var sw = (0.68 + 0.2 * run_k) * z.get("gaitVar")
		var kn_swing = 0.8 + 0.18 * run_k
		var kn_stance = 0.34 + 0.2 * run_k
		_pose_leg(ph, r.get("thighL"), r.get("shinL"), r.get("ankleL"), sw, kn_swing, kn_stance)
		_pose_leg(ph + PI, r.get("thighR"), r.get("shinR"), r.get("ankleR"), sw, kn_swing, kn_stance)
		var k_stance = kn_stance * (ang_bump_r(ph, PI, 0.75) + ang_bump_r(ph + PI, PI, 0.75))
		var bob = -2.7 * (1.0 - cos(k_stance))
		r.inner.position.y = bob
		var wt = cos(ph)
		r.inner.position.x = wt * (0.18 + 0.14 * run_k)
		r.inner.rotation.z = -wt * (0.045 + 0.045 * run_k) * mass + Kit.or_(z.get("_bank"), 0.0)
		z._gaitTwist = -sin(ph) * (0.04 + 0.04 * run_k)
		z._gaitLean = 0.03 + 0.07 * run_k
		z._gaitHeadX = -0.02 - 0.03 * run_k
		r.head.position.y = HEAD_BASE_Y - bob * 0.4
		r.head.rotation.z = sin(ph) * 0.03 + sin(ph * 0.5) * 0.025
		if not z.get("ranged"):
			var sw2 = sin(ph - 0.55)
			var ar = 0.15 + 0.12 * run_k
			r.armL.rotation.x = -1.15 + sw2 * ar
			r.armR.rotation.x = -1.15 - sw2 * ar
			r.armL.rotation.z = 0.05 + sw2 * 0.04
			r.armR.rotation.z = -0.05 + sw2 * 0.04
		var beat = Kit.band(floorf((ph + PI / 2.0) / PI), 1.0)
		if z.get("_stepBeat") != beat:
			z._stepBeat = beat
			z.stepPulse = 1.0
	if z.get("stepPulse", NAN) > 0.0:
		z.stepPulse = maxf(0.0, z.get("stepPulse") - dt * 5.0)
	if z.get("ranged"):
		z.aimT = Kit.or_(z.get("aimT"), 0.0) + ((1.0 if z.get("aiming") else 0.0) - Kit.or_(z.get("aimT"), 0.0)) * minf(1.0, dt * 8.0)
		if z.get("recoilT", NAN) > 0.0:
			z.recoilT -= dt
		var s = sin(z.get("phase"))
		var a = z.get("aimT")
		var lock = a * clampf(1.0 - Kit.or_(z.get("fireCd"), 0.0) / 0.3, 0.0, 1.0)
		var swing = (s * 0.05 if z.get("moving") == false else s * 0.35) * (1.0 - 0.85 * lock)
		var aim = -1.52
		var u = 1.0 - z.get("recoilT") / RECOIL_T if z.get("recoilT", NAN) > 0.0 else 1.0
		var env = exp(-5.5 * u) if z.get("recoilT", NAN) > 0.0 else 0.0
		var kick = 0.46 * env * cos(u * 15.0)
		var fired = -1.0 if z.get("recoilSide") == -1.0 else 1.0
		r.armR.rotation.x = (-0.12 - swing) * (1.0 - a) + aim * a - (kick if fired > 0.0 else kick * 0.25)
		r.armR.rotation.z = 0.0
		r.armL.rotation.x = (-0.12 + swing) * (1.0 - a) + aim * a - (kick if fired < 0.0 else kick * 0.25) if z.get("kind") == "A" else -0.12 + swing
		r.armL.rotation.z = 0.0
		if r.get("eyeMat"):
			var ei = 1.0 + 1.1 * lock + 2.4 * env
			r.eyeMat.emissiveIntensity = 1.0 if ei < 1.001 else ei
		if z.get("moving") == false and a > 0.05:
			r.thighR.rotation.x = -0.3 * a
			r.shinR.rotation.x = 0.34 * a
			r.thighL.rotation.x = 0.22 * a
			r.shinL.rotation.x = 0.16 * a
		z._recEnv = env
		z._recSide = fired
	var atk_arm = r.get("armR") if z.get("clawSide", NAN) > 0.0 else r.get("armL")
	var off_arm = r.get("armL") if z.get("clawSide", NAN) > 0.0 else r.get("armR")
	var s_side = 1.0 if z.get("clawSide", NAN) > 0.0 else -1.0
	var z_out = -1.0 if z.get("clawSide", NAN) > 0.0 else 1.0
	var leg_back = r.get("thighR") if s_side > 0.0 else r.get("thighL")
	var leg_fwd = r.get("thighL") if s_side > 0.0 else r.get("thighR")
	var shin_back = r.get("shinR") if s_side > 0.0 else r.get("shinL")
	var shin_fwd = r.get("shinL") if s_side > 0.0 else r.get("shinR")
	if z.get("windT", NAN) > 0.0:
		var k = 1.0 - float(z.get("windT")) / Kit.or_(z.get("windDur"), 0.5)
		var e = 1.0 - pow(1.0 - minf(1.0, k * 1.35), 3.0)
		var tremor = sin(z.get("phase") * 30.0) * 0.05 * e
		atk_arm.rotation.x = -1.15 + (-1.75 + tremor) * e
		atk_arm.rotation.z = z_out * 0.85 * e
		off_arm.rotation.x = -1.15 + 0.75 * e
		r.inner.rotation.y = s_side * 0.42 * e
		r.inner.rotation.x = -0.14 * e
		r.inner.position.y += (-0.55 * e - r.get("inner").position.y) * minf(1.0, dt * 10.0)
		r.head.rotation.x = 0.2 * e
		leg_back.rotation.x = 0.55 * e
		shin_back.rotation.x = 0.95 * e
		leg_fwd.rotation.x = -0.35 * e
		shin_fwd.rotation.x = 0.3 * e
		if r.get("eyeMat"):
			r.eyeMat.emissiveIntensity = 1.0 + 2.2 * e
	elif z.get("clawT", NAN) > 0.0:
		z.clawT -= dt
		var k = 1.0 - maxf(0.0, z.get("clawT")) / CLAW_TIME
		if k < 0.38:
			var s = pow(k / 0.38, 3.0)
			atk_arm.rotation.x = -2.9 + 3.2 * s
			atk_arm.rotation.z = z_out * (0.85 - 1.4 * s)
			off_arm.rotation.x = -0.4 + 0.75 * s
			r.inner.rotation.y = s_side * (0.42 - 0.87 * s)
			r.inner.rotation.x = -0.14 + 0.46 * s
			r.inner.position.z = 2.6 * s
			r.inner.position.y += (-0.8 - r.get("inner").position.y) * minf(1.0, dt * 14.0)
			r.head.rotation.x = 0.2 - 0.1 * s
			leg_back.rotation.x = 0.55 - 1.05 * s
			shin_back.rotation.x = 0.95 - 0.75 * s
			leg_fwd.rotation.x = -0.35 - 0.35 * s
			shin_fwd.rotation.x = 0.3 + 0.55 * s
			if r.get("eyeMat"):
				r.eyeMat.emissiveIntensity = 3.2 - 2.2 * s
		else:
			var s = (k - 0.38) / 0.62
			var ss = s * s * (3.0 - 2.0 * s)
			var j = exp(-7.0 * s) * sin(s * 26.0) * 0.12
			atk_arm.rotation.x = 0.3 + (-1.15 - 0.3) * ss + j
			atk_arm.rotation.z = z_out * -0.55 * (1.0 - ss)
			off_arm.rotation.x = 0.35 + (-1.15 - 0.35) * ss - j
			r.inner.rotation.y = s_side * -0.45 * (1.0 - ss)
			r.inner.rotation.x = 0.32 * (1.0 - ss) + j * 0.5
			r.inner.position.z = 2.6 * (1.0 - ss)
			r.head.rotation.x = 0.1 * (1.0 - ss) + j
			leg_back.rotation.x = -0.5 * (1.0 - ss)
			shin_back.rotation.x = 0.2 * (1.0 - ss)
			leg_fwd.rotation.x = -0.7 * (1.0 - ss)
			shin_fwd.rotation.x = 0.85 * (1.0 - ss)
			if r.get("eyeMat"):
				r.eyeMat.emissiveIntensity = 1.0 + (1.0 - ss)
	else:
		var d2 = minf(1.0, dt * 7.0)
		r.inner.rotation.x += (Kit.or_(z.get("_gaitLean"), 0.0) - r.get("inner").rotation.x) * d2
		r.inner.rotation.y += (Kit.or_(z.get("_gaitTwist"), 0.0) - r.get("inner").rotation.y) * d2
		r.inner.position.z += (0.0 - r.get("inner").position.z) * d2
		r.head.rotation.x += (Kit.or_(z.get("_gaitHeadX"), 0.0) - r.get("head").rotation.x) * d2
		if r.get("eyeMat") and not z.get("ranged") and r.get("eyeMat").get("emissiveIntensity") != 1.0:
			r.eyeMat.emissiveIntensity += (1.0 - r.get("eyeMat").get("emissiveIntensity")) * d2
			if absf(r.get("eyeMat").get("emissiveIntensity") - 1.0) < 0.01:
				r.eyeMat.emissiveIntensity = 1.0
	if z.get("ranged"):
		var env = Kit.or_(z.get("_recEnv"), 0.0)
		if env > 0.001:
			var sd = Kit.or_(z.get("_recSide"), 1.0)
			r.inner.position.z = -1.15 * env
			r.inner.rotation.x = -0.13 * env
			r.inner.rotation.y = 0.16 * env * sd
			r.head.rotation.x = -0.1 * env
		if z.get("aimT", NAN) > 0.05 and env <= 0.001:
			r.inner.rotation.x = 0.07 * z.get("aimT")


## Di luar layar pose ditunda: peredamannya dikumpulkan di _k8/_k6 lalu ditulis sekaligus
## saat robot terlihat atau berhenti diam, jadi hasilnya sama dengan menulis tiap frame.
static func animate_robot_idle(z, r, dt):
	var mesh: Node3D = z["mesh"]
	if not mesh.visible:
		return
	var mp := mesh.position
	var cp := Rig.camera.position
	var dx := mp.x - cp.x
	var dz := mp.z - cp.z
	if dx * dx + dz * dz > 52900.0: # 230^2 — jauh di luar layar
		return
	if not Rig.on_screen(mp, 16.0):
		return
	var dtf: float = float(dt)
	if _gl_compat():
		if ((Engine.get_process_frames() + mesh.get_instance_id()) & 1) != 0 and z.has("idleInit"):
			return
		dtf *= 2.0
	if not z.has("idleInit"):
		z["idleInit"] = 1.0
		z["scanA"] = 0.0
		z["scanTarget"] = (Kit.rnd() * 2.0 - 1.0) * 0.85
		z["scanHold"] = 0.5 + Kit.rnd() * 1.2
		z["idleTempo"] = 0.85 + Kit.rnd() * 0.4
		z["gest"] = 0.0
		z["gestActive"] = false
		z["gestSide"] = 1.0
		z["gestT"] = 1.5 + Kit.rnd() * 3.0
	z["phase"] = float(z["phase"]) + dtf * float(z["idleTempo"])
	var sh: float = float(z["scanHold"]) - dtf
	if sh <= 0.0:
		z["scanTarget"] = (Kit.rnd() * 2.0 - 1.0) * 0.85
		sh = 0.5 + Kit.rnd() * 1.3
	z["scanHold"] = sh
	var sa: float = float(z["scanA"])
	sa += (float(z["scanTarget"]) - sa) * minf(1.0, dtf * 3.2)
	z["scanA"] = sa
	var kind_a: bool = z["kind"] == "A"
	if not z["gestActive"]:
		var gt: float = float(z["gestT"]) - dtf
		if gt <= 0.0:
			z["gestActive"] = true
			z["gest"] = 0.0
			z["gestSide"] = 1.0 if Kit.rnd() < 0.5 else -1.0
		else:
			z["gestT"] = gt
	else:
		var gv: float = float(z["gest"]) + dtf / (0.95 if kind_a else 1.15)
		if gv >= 1.0:
			z["gestActive"] = false
			z["gest"] = 0.0
			z["gestT"] = 2.0 + Kit.rnd() * 3.5
		else:
			z["gest"] = gv
	z["_k8"] = float(z.get("_k8", 1.0)) * (1.0 - minf(1.0, dtf * 8.0))
	z["_k6"] = float(z.get("_k6", 1.0)) * (1.0 - minf(1.0, dtf * 6.0))
	idle_pose(z, r)


static func idle_pose(z, r):
	var k8: float = z["_k8"]
	var k6: float = z["_k6"]
	z.erase("_k8")
	z.erase("_k6")
	var kind_a: bool = z["kind"] == "A"
	var inner: Node3D = r["inner"]
	var v := inner.position
	if v.length_squared() > 1e-8:
		inner.position = v * k8
	v = inner.rotation
	if absf(v.z) > 1e-4:
		inner.rotation = Vector3(v.x, v.y, v.z * k8)
	var leg: Node3D = r["thighL"]
	v = leg.rotation
	if absf(v.x) > 1e-4: leg.rotation = Vector3(v.x * k6, v.y, v.z)
	leg = r["thighR"]
	v = leg.rotation
	if absf(v.x) > 1e-4: leg.rotation = Vector3(v.x * k6, v.y, v.z)
	leg = r["shinL"]
	v = leg.rotation
	if absf(v.x) > 1e-4: leg.rotation = Vector3(v.x * k6, v.y, v.z)
	leg = r["shinR"]
	v = leg.rotation
	if absf(v.x) > 1e-4: leg.rotation = Vector3(v.x * k6, v.y, v.z)
	var head: Node3D = r["head"]
	v = head.rotation
	head.rotation = Vector3(v.x * k6, float(z["scanA"]), v.z * k6)
	var g: float = z.gest if z.gestActive else 0.0
	var env := sin(g * PI)
	var arm_l: Node3D = r.armL
	var arm_r: Node3D = r.armR
	if kind_a:
		arm_r.rotation = Vector3(-0.24 - env * 0.35, arm_r.rotation.y, 0.0)
		arm_l.rotation = Vector3(-0.24, arm_l.rotation.y, 0.0)
		if r.get("gunR"):
			r.gunR.position.y = GUN_IDLE_Y + env * 8.0
			r.gunR.rotation.x = GUN_IDLE_RX + (g * PI * 4.0 if z.gestActive else 0.0)
	elif z.get("ranged"):
		arm_r.rotation = Vector3(-0.24, arm_r.rotation.y, 0.0)
		var rub := sin(g * PI * 7.0) * 0.16 * env
		arm_l.rotation = Vector3(-0.06 - 0.89 * env + rub, arm_l.rotation.y, 0.45 * env)
	else:
		var rest := -0.28 - env * 1.75
		arm_l.rotation = Vector3(rest, arm_l.rotation.y, 0.12)
		arm_r.rotation = Vector3(rest, arm_r.rotation.y, -0.12)


static func dispose_robot(z):
	var _fn3 = func(o):
		if not o.get("isMesh") or not Kit.g(o, "material") != null:
			return
		if o.get("material") is Array:
			for m in o.get("material"):
				if m.get("dispose"):
					m.dispose()
		elif o.get("material").get("dispose"):
			o.get("material").dispose()
	z.get("mesh").traverse(_fn3)


static func damage_player_hp(raw):
	if St.god_mode:
		return
	if raw > 0.0 and St.player.get("hp", NAN) > 0.0:
		Achv.record_achievement_hit()
	if St.player.get("armorLvl", NAN) > 0.0 and St.player.get("armor", NAN) > 0.0:
		var tier = Kit.or_((Kit.at(Cfg.data.armor.tiers, St.player.get("armorLvl") - 1.0) if Kit.truthy(Cfg.data.get("armor")) else null), {})
		St.player.hp -= raw * (1.0 - Kit.or_(tier.get("reduce"), 0.0))
		St.player.armor -= raw
		if St.player.get("armor", NAN) <= 0.0:
			break_player_armor()
	else:
		St.player.hp -= raw


static func damage_player_impact(raw, x, z):
	if St.god_mode or St.player.get("hp", NAN) <= 0.0:
		return false
	damage_player_hp(raw)
	Sfx.play_sfx(Sfx.sfx_hit)
	Hud.update_ui()
	Dom.flash_damage()
	Dom.show_hit_dir(attacker_angle(x, z))
	if St.player.get("hp", NAN) <= 0.0:
		Game.start_player_death(Rig.camera.position.x - x, Rig.camera.position.z - z)
	return true


static func damage_player_electric(raw, x, z):
	if St.god_mode or St.dodge_invuln or St.player.get("hp", NAN) <= 0.0:
		return false
	damage_player_hp(raw)
	Sfx.play_sfx(Sfx.sfx_hit_electric)
	Hud.update_ui()
	Dom.show_hit_dir(attacker_angle(x, z))
	if St.player.get("hp", NAN) <= 0.0:
		Game.start_player_death(Rig.camera.position.x - x, Rig.camera.position.z - z)
	return true


static func break_player_armor():
	St.player.armorLvl = 0.0
	St.player.armor = 0.0
	St.player.armorMax = 0.0
	var fy = Rig.camera.position.y - Cfg.data.player.eyeHeight
	Gore.spawn_gibs(Rig.camera.position.x, fy + 8.0, Rig.camera.position.z, 5.0, 1.0, 0.4, 1.3, 0x6a7178, fy + 0.3)
	Gore.spawn_gibs(Rig.camera.position.x, fy + 7.0, Rig.camera.position.z, 4.0, -0.8, -0.6, 1.2, 0x373d44, fy + 0.3)
	Fx.spawn_ground_puff(Rig.camera.position.x, Rig.camera.position.z, 0xd8dee6, 6.0, fy + 6.0)
	Sfx.play_sfx(Sfx.sfx_armor_break)
	Dom.show_pickup("ARMOR DESTROYED!", "#ff6b6b")
	Hud.update_ui()


static func _wrap_a(a):
	a = fmod(a + PI, PI * 2.0)
	if a < 0.0:
		a += PI * 2.0
	return a - PI


static func celebrate_robot(z, dt):
	var r = z.get("rig")
	if not Kit.truthy(r):
		return
	if z.get("celebT") == null:
		z.celebT = -(0.1 + Kit.rnd() * 0.8)
		z.celebRate = 5.5 + Kit.rnd() * 3.5
		z.celebPhase = Kit.rnd() * 6.283
		z.celebHop = 1.4 + Kit.rnd() * 1.8
		z.celebAlt = Kit.rnd() < 0.35
		z.aiming = false
		z.clawT = 0.0
		z.windT = 0.0
		z.recoilT = 0.0
		z.moving = false
	z.celebT += dt
	var damp = minf(1.0, dt * 6.0)
	var snap = minf(1.0, dt * 10.0)
	var want = atan2(Rig.camera.position.x - z.get("mesh").position.x, Rig.camera.position.z - z.get("mesh").position.z)
	var dy = _wrap_a(want - z.get("mesh").rotation.y)
	var mx = dt * 5.0
	z.mesh.rotation.y = want if absf(dy) <= mx else z.get("mesh").rotation.y + signf(dy) * mx
	z.mesh.rotation.x = 0.0
	z.mesh.rotation.z = 0.0
	if z.get("celebT", NAN) < 0.0:
		r.thighL.rotation.x += (0.0 - r.get("thighL").rotation.x) * damp
		r.thighR.rotation.x += (0.0 - r.get("thighR").rotation.x) * damp
		r.shinL.rotation.x += (0.0 - r.get("shinL").rotation.x) * damp
		r.shinR.rotation.x += (0.0 - r.get("shinR").rotation.x) * damp
		r.armL.rotation.x += (-0.2 - r.get("armL").rotation.x) * damp
		r.armR.rotation.x += (-0.2 - r.get("armR").rotation.x) * damp
		r.armL.rotation.z += (0.0 - r.get("armL").rotation.z) * damp
		r.armR.rotation.z += (0.0 - r.get("armR").rotation.z) * damp
		r.inner.position.y += (0.0 - r.get("inner").position.y) * damp
		z.mesh.position.y += (Kit.or_(z.get("groundY"), 0.0) - z.get("mesh").position.y) * damp
		return
	var t = z.get("celebT") * z.get("celebRate") + z.get("celebPhase")
	var hop_s = sin(t * 0.38)
	var leg_k = maxf(0.0, hop_s)
	z.mesh.position.y += (Kit.or_(z.get("groundY"), 0.0) + pow(leg_k, 0.7) * z.get("celebHop") - z.get("mesh").position.y) * snap
	var pump_l = sin(t)
	var pump_r = sin(t + PI) if z.get("celebAlt") else pump_l
	var up = -2.75
	r.armL.rotation.x += (up + pump_l * 0.32 - r.get("armL").rotation.x) * snap
	r.armR.rotation.x += (up + pump_r * 0.32 - r.get("armR").rotation.x) * snap
	r.armL.rotation.z += (0.38 - r.get("armL").rotation.z) * damp
	r.armR.rotation.z += (-0.38 - r.get("armR").rotation.z) * damp
	var thigh = -0.5 * leg_k - 0.12 * (1.0 - leg_k)
	var shin = 0.65 * leg_k + 0.2 * (1.0 - leg_k)
	r.thighL.rotation.x += (thigh - r.get("thighL").rotation.x) * snap
	r.thighR.rotation.x += (thigh - r.get("thighR").rotation.x) * snap
	r.shinL.rotation.x += (shin - r.get("shinL").rotation.x) * snap
	r.shinR.rotation.x += (shin - r.get("shinR").rotation.x) * snap
	r.inner.position.y += (leg_k * 0.9 - r.get("inner").position.y) * snap
	r.inner.rotation.x += (-0.1 - r.get("inner").rotation.x) * damp
	r.head.rotation.x += (-0.3 + sin(t * 1.35) * 0.07 - r.get("head").rotation.x) * snap
	r.head.rotation.z += (sin(t * 0.7) * 0.1 - r.get("head").rotation.z) * snap


static func queue_boom(x, y, z, r, hurt_player = false, player_dmg = 0.0, dmg = null, sfx = null):
	if player_dmg == null:
		player_dmg = 0.0
	pending_booms.append({pos = Vector3(x, y, z), r = r, hurtPlayer = hurt_player, playerDmg = player_dmg, dmg = dmg, sfx = sfx})


static func reset_robots_fx():
	pending_booms.clear()
	pending_splash.clear()


static func bullet_splash_radius():
	var m = Cfg.data.weapons.splashRadiusMeters
	return (m if m != null else 0.0) * Cfg.CAMP_M


static func queue_bullet_splash(x, y, z, dmg, skip):
	if bullet_splash_radius() > 0.0:
		pending_splash.append({x = x, y = y, z = z, dmg = dmg, victimBot = skip})


static func process_pending_splash():
	if not pending_splash.size():
		return
	var r = bullet_splash_radius()
	var r2 = r * r
	var killed = false
	while pending_splash.size():
		var s = pending_splash.pop_front()
		for i in range(St.robots.size() - 1, -1, -1):
			var z = St.robots[i]
			if Kit.same(z, s.get("victimBot")) or z.get("invuln"):
				continue
			var dx = z.get("mesh").position.x - s.x
			var dz = z.get("mesh").position.z - s.z
			if dx * dx + dz * dz >= r2:
				continue
			if SceneMan.active_scene and SceneMan.active_scene.has_hook("blast_blocked") and SceneMan.active_scene.blast_blocked(s.x, s.z, z.get("mesh").position.x, z.get("mesh").position.z, s.y):
				continue
			z.hp -= maxf(1.0, s.get("dmg") - Kit.or_(z.get("armor"), 0.0))
			if z.get("state") == "idle":
				z.state = "chasing"
				z.groundY = 0.0
			if z.get("hp", NAN) > 0.0:
				continue
			Drops.spawn_drop(z.get("mesh").position)
			kill_robot(i, {dirx = z.get("mesh").position.x - s.x, dirz = z.get("mesh").position.z - s.z})
			killed = true
	if killed:
		Hud.update_ui()


static func robot_score(z):
	if z.get("kind") == "boss":
		return Cfg.data.campaign.bosses.giant.score
	var s = Cfg.data.robot.score
	return s.get("specialKill") if z.get("kind") == "A" or z.get("kind") == "B" else s.get("normalKill")


static func kill_robot(i, opts = {}):
	var z = St.robots[i]
	if not z:
		return
	St.robots.remove_at(i)
	St.stats.kills += 1.0
	Achv.record_achievement_robot_kill()
	if SceneMan.active_scene.has_hook("award_kill"):
		SceneMan.active_scene.award_kill(z)
	else:
		St.add_score(robot_score(z))
	var scl = Kit.or_(z.get("scl"), 1.0)
	var dirx = opts.get("dirx") if opts.get("dirx") != null else Kit.rnd() - 0.5
	var dirz = opts.get("dirz") if opts.get("dirz") != null else Kit.rnd() - 0.5
	var rest_y = Kit.or_(z.get("groundY"), 0.0) + 0.3
	var body_y = z.get("mesh").position.y + 7.0 * scl
	if opts.get("cause") == "explosion":
		Fx.spawn_blood_burst(z.get("mesh").position.x, body_y, z.get("mesh").position.z, dirx, dirz, 34.0, 2.0, 6.283)
		Fx.spawn_blood_burst(z.get("mesh").position.x, z.get("mesh").position.y + 3.0 * scl, z.get("mesh").position.z, dirx, dirz, 18.0, 1.2, 6.283)
		Gore.gib_robot(z.get("rig"), z.get("mesh"), "heavy", dirx, dirz, rest_y)
		Gore.spawn_gibs(z.get("mesh").position.x, body_y, z.get("mesh").position.z, 10.0, dirx, dirz, 1.8, 0x3d444c, rest_y)
		Gore.spawn_corpse(z.get("mesh"), z.get("rig"), {dirx = dirx, dirz = dirz, dur = 1.2, fast = true})
		Gore.spawn_blood_decal(z.get("mesh").position.x, z.get("mesh").position.z, 4.0 + Kit.rnd() * 3.0, null, rest_y - 0.3)
		for d in 8:
			var a = Kit.rnd() * 6.283
			var r = (2.0 + Kit.rnd() * 15.0) * scl
			Gore.spawn_blood_decal(z.get("mesh").position.x + cos(a) * r, z.get("mesh").position.z + sin(a) * r, 1.8 + Kit.rnd() * 3.0, null, rest_y - 0.3)
	elif opts.get("cause") == "melee":
		var cut_y = z.get("mesh").position.y + 6.35 * scl
		Fx.spawn_blood_burst(z.get("mesh").position.x, cut_y, z.get("mesh").position.z, dirx, dirz, 14.0, 1.4, 2.6)
		Fx.spawn_blood_burst(z.get("mesh").position.x, cut_y, z.get("mesh").position.z, dirx, dirz, 8.0, 0.8, 6.283)
		Gore.spawn_gibs(z.get("mesh").position.x, cut_y, z.get("mesh").position.z, 2.0, dirx, dirz, 0.8, 0x3d444c, rest_y)
		Gore.bisect_corpse(z.get("mesh"), z.get("rig"), {dirx = dirx, dirz = dirz, restY = rest_y})
		Gore.spawn_blood_decal(z.get("mesh").position.x, z.get("mesh").position.z, 3.5 + Kit.rnd() * 2.0, null, rest_y - 0.3)
	else:
		Fx.spawn_blood_burst(z.get("mesh").position.x, body_y, z.get("mesh").position.z, dirx, dirz, 9.0, 1.0)
		Gore.gib_robot(z.get("rig"), z.get("mesh"), "light", dirx, dirz, rest_y)
		Gore.spawn_corpse(z.get("mesh"), z.get("rig"), {dirx = dirx, dirz = dirz})
		Gore.spawn_blood_decal(z.get("mesh").position.x, z.get("mesh").position.z, 3.0 + Kit.rnd() * 2.0, null, rest_y - 0.3)


static func process_pending_booms():
	while pending_booms.size():
		var b = pending_booms.pop_front()
		Fx.explode_at(b.get("pos"), b.r, b.get("dmg"), b.get("sfx"))
		if b.get("hurtPlayer") and not St.dodge_invuln and St.player.get("hp", NAN) > 0.0:
			var d = Kit.hypot(b.get("pos").x - Rig.camera.position.x, b.get("pos").z - Rig.camera.position.z)
			if d < b.r:
				damage_player_hp(b.get("playerDmg"))
				Sfx.play_sfx(Sfx.sfx_hit)
				Fx.spawn_blood_burst(Rig.camera.position.x, Rig.camera.position.y - 3.0, Rig.camera.position.z, Rig.camera.position.x - b.get("pos").x, Rig.camera.position.z - b.get("pos").z, 8.0, 1.0, 1.8, PLAYER_BLOOD_HEX)
				Hud.update_ui()
				Dom.flash_damage()
				Dom.show_hit_dir(attacker_angle(b.get("pos").x, b.get("pos").z))
				if St.player.get("hp", NAN) <= 0.0:
					Game.start_player_death(Rig.camera.position.x - b.get("pos").x, Rig.camera.position.z - b.get("pos").z)


static func fire_robot_bullet(z, tx = null, ty = null, tz = null, monas_dmg = 0.0):
	if monas_dmg == null:
		monas_dmg = 0.0
	var mz = (z.get("rig").get("muzzle") if Kit.truthy(z.get("rig")) else null)
	var side = 1.0
	if z.get("kind") == "A" and Kit.truthy(z.get("rig")) and z.get("rig").get("muzzleL"):
		z.fireSide = -Kit.or_(z.get("fireSide"), 1.0)
		if z.get("fireSide", NAN) < 0.0:
			mz = z.get("rig").get("muzzleL")
			side = -1.0
	if mz:
		_eb_pos = mz.world_pos()
	else:
		_eb_pos = Vector3(z.get("mesh").position.x, z.get("mesh").position.y + 8.0 * Kit.or_(z.get("scl"), 1.0), z.get("mesh").position.z)
	var gx = tx if tx != null else Rig.camera.position.x
	var gz = tz if tz != null else Rig.camera.position.z
	var dx = gx - _eb_pos.x
	var dz = gz - _eb_pos.z
	var d = Kit.or_(Kit.hypot(dx, dz), 1.0)
	var m = St.make_enemy_bullet_mesh(dx / d, dz / d)
	m.position = _eb_pos
	_eb_dir = Vector3(dx / d, 0.0, dz / d)
	var b = {
		mesh = m, dir = _eb_dir, speed = z.get("bulletSpeed"), life = Cfg.data.robot.rangedBulletLife,
		dmg = z.get("attack"), monasDmg = monas_dmg, px = _eb_pos.x, py = _eb_pos.y, pz = _eb_pos.z,
	}
	Rig.scene.add(m)
	var muzzle_blocked = SceneMan.active_scene.bullet_blocked(b)
	var body_to_muzzle_blocked = (SceneMan.active_scene.bullet_blocked(Kit.merge([b, {px = z.get("mesh").position.x, pz = z.get("mesh").position.z}])) if Kit.g(z.get("mesh"), "position") != null else null)
	if muzzle_blocked or body_to_muzzle_blocked:
		Rig.scene.remove(m)
	else:
		St.enemy_bullets.append(b)
	var pd = Kit.hypot(_eb_pos.x - Rig.camera.position.x, _eb_pos.z - Rig.camera.position.z)
	if pd < 400.0:
		var is_heavy_bot = z.get("kind") == "A"
		var shot_key = Sfx.sfx_robot_shot_heavy if is_heavy_bot else Sfx.sfx_robot_shot
		var base_vol = 0.68 if is_heavy_bot else 0.58
		Sfx.play_sfx(shot_key, maxf(0.16, base_vol * (1.0 - pd / 400.0)))
	z.recoilT = RECOIL_T
	z.recoilSide = side
	Fx.spawn_muzzle_flash(_eb_pos.x, _eb_pos.y, _eb_pos.z, atan2(dx / d, dz / d), (7.6 if z.get("kind") == "A" else 6.0) * Kit.or_(z.get("scl"), 1.0))


static func spawn_turret_bullet(x, y, z, tx, tz, speed, dmg):
	var dx = tx - x
	var dz = tz - z
	var d = Kit.or_(Kit.hypot(dx, dz), 1.0)
	var m = St.make_enemy_bullet_mesh(float(dx) / d, float(dz) / d)
	m.position = Vector3(x, y, z)
	Rig.scene.add(m)
	St.enemy_bullets.append({
		mesh = m, dir = Vector3(float(dx) / d, 0.0, float(dz) / d), speed = speed,
		life = Cfg.data.robot.rangedBulletLife, dmg = dmg, monasDmg = 0.0, px = x, py = y, pz = z,
	})
	var pd = Kit.hypot(x - Rig.camera.position.x, z - Rig.camera.position.z)
	if pd < 400.0:
		Sfx.play_sfx(Sfx.sfx_turret_shot, maxf(0.12, 0.45 * (1.0 - pd / 400.0)))
	Fx.spawn_muzzle_flash(x, y, z, atan2(float(dx) / d, float(dz) / d), 6.9)
	return m


static func update_enemy_bullets(dt, step_):
	var hit_r2 = St.player.get("radius") * St.player.get("radius")
	for i in range(St.enemy_bullets.size() - 1, -1, -1):
		var b = St.enemy_bullets[i]
		b.px = b.get("mesh").position.x
		b.pz = b.get("mesh").position.z
		b.mesh.position = b.get("mesh").position + b.get("dir") * (b.get("speed") * step_)
		b.life -= step_
		if Mth.seg_point_dist2(b.get("px"), 0.0, b.get("pz"), b.get("mesh").position.x, 0.0, b.get("mesh").position.z, Rig.camera.position.x, 0.0, Rig.camera.position.z) < hit_r2:
			if St.dodge_invuln or St.player.get("hp", NAN) <= 0.0:
				Rig.scene.remove(b.get("mesh"))
				St.enemy_bullets.remove_at(i)
				continue
			damage_player_hp(maxf(1.0, b.get("dmg")))
			Fx.spawn_blood_burst(Rig.camera.position.x, Rig.camera.position.y - 3.0, Rig.camera.position.z, b.get("dir").x, b.get("dir").z, 10.0, 1.15, 1.7, PLAYER_BLOOD_HEX)
			Hud.update_ui()
			Dom.flash_damage()
			Dom.show_hit_dir(attacker_angle(b.get("px"), b.get("pz")))
			Sfx.play_sfx(Sfx.sfx_hit)
			Rig.scene.remove(b.get("mesh"))
			St.enemy_bullets.remove_at(i)
			if St.player.get("hp", NAN) <= 0.0:
				Game.start_player_death(b.get("dir").x, b.get("dir").z)
			continue
		if b.get("life", NAN) <= 0.0 or SceneMan.active_scene.bullet_blocked(b):
			if b.get("monasDmg") and b.get("life", NAN) > 0.0:
				if SceneMan.active_scene.has_hook("enemy_bullet_hit_monas"):
					SceneMan.active_scene.enemy_bullet_hit_monas(b.get("monasDmg"), b.get("mesh").position)
				elif SceneMan.active_scene.has_hook("enemy_bullet_hit_structure"):
					SceneMan.active_scene.enemy_bullet_hit_structure(b.get("monasDmg"), b.get("mesh").position)
			Rig.scene.remove(b.get("mesh"))
			St.enemy_bullets.remove_at(i)


static func update_robots(dt, step_):
	Nav.nav_frame()
	var sc = SceneMan.active_scene
	var dying_or_cel: bool = Game.is_player_dying() or (sc.has_hook("robots_celebrate") and sc.robots_celebrate())
	for i in range(St.robots.size() - 1, -1, -1):
		var z: Dictionary = St.robots[i]
		if dying_or_cel:
			if z.state != "idle":
				celebrate_robot(z, dt)
		else:
			var res = sc.robot_ai(z, dt, step_)
			if res is Dictionary and res.get("skip"):
				continue
			if z["state"] == "idle" and (res == null or not res.has("chaseDist")):
				var r_idle = z.get("rig")
				if r_idle != null:
					animate_robot_idle(z, r_idle, dt)
			else:
				if res == null:
					res = {}
				if float(z.get("windT", 0.0)) > 0.0:
					z.windT -= dt
					if z.get("windT", NAN) <= 0.0:
						z.windT = 0.0
						z.clawT = CLAW_TIME
						Sfx.play_sfx(Sfx.sfx_robot_bite)
						if z.get("windTarget") == "monas":
							if SceneMan.active_scene.has_hook("monas_gnaw_hit"):
								SceneMan.active_scene.monas_gnaw_hit(z)
						elif z.get("windTarget") == "structure":
							if SceneMan.active_scene.has_hook("robot_structure_claw"):
								SceneMan.active_scene.robot_structure_claw(z)
						elif not St.dodge_invuln and St.player.get("hp", NAN) > 0.0:
							var wdx = Rig.camera.position.x - z.get("mesh").position.x
							var wdz = Rig.camera.position.z - z.get("mesh").position.z
							var reach = St.player.get("radius") + (Cfg.data.robot.clawRange + Kit.or_(Cfg.data.robot.get("clawStrikeGrace"), 0.0)) * Kit.or_(z.get("reachMul"), 1.0)
							if Kit.hypot(wdx, wdz) < reach:
								damage_player_hp(z.get("clawDmg") if z.get("clawDmg") != null else z.get("attack"))
								Fx.spawn_blood_burst(Rig.camera.position.x, Rig.camera.position.y - 3.0, Rig.camera.position.z, wdx, wdz, 7.0, 0.9, 1.6, PLAYER_BLOOD_HEX)
								TimeScale.add_hit_stop(0.05, 0.12)
								Rig.add_cam_shake(2.6)
								var cx = Rig.camera.position.x - wdx * 0.35
								var cz = Rig.camera.position.z - wdz * 0.35
								var cy = Rig.camera.position.y - 3.0
								Fx.spawn_ground_puff(cx, cz, 0xffc27a, 2.8, cy)
								Gore.spawn_gibs(cx, cy, cz, 3.0, -wdx, -wdz, 0.7, 0x9aa1a8, cy - 8.0, 0x14171a)
								Hud.update_ui()
								Dom.flash_damage()
								Dom.show_hit_dir(attacker_angle(z.get("mesh").position.x, z.get("mesh").position.z))
								Sfx.play_sfx(Sfx.sfx_hit)
								if St.player.get("hp", NAN) <= 0.0:
									Game.start_player_death(wdx, wdz)
									return
				if res.get("chaseDist") != null:
					if z.get("ranged"):
						if z.get("fireCd", NAN) > 0.0:
							z.fireCd -= dt
						if z.get("losOK") != false and res.get("chaseDist", NAN) < Kit.or_(z.get("range"), 70.0) and z.get("fireCd", NAN) <= 0.0:
							z.fireCd = z.get("fireDelaySec")
							fire_robot_bullet(z)
					else:
						if z.get("attackCd", NAN) > 0.0:
							z.attackCd -= dt
						if not z.get("windT", NAN) > 0.0 and res.get("chaseDist", NAN) < St.player.get("radius") + Cfg.data.robot.clawRange * Kit.or_(z.get("reachMul"), 1.0) and z.get("attackCd", NAN) <= 0.0:
							z.attackCd = Cfg.data.robot.clawCooldownSec
							z.windDur = Kit.or_(Cfg.data.robot.get("clawWindupSec"), 0.5)
							z.windT = z.get("windDur")
							z.windTarget = "player"
							z.clawSide = -z.get("clawSide")
				animate_robot_rig(z, dt)
		if St.bullets.is_empty():
			continue
		var scl = Kit.or_(z.get("scl"), 1.0)
		var hit_r = (Cfg.data.robot.bodyHitRadius if z.get("isModel") else 4.5) * scl
		var hit_y = z.get("mesh").position.y + (6.0 if z.get("isModel") else 0.0) * scl
		var j = St.bullets.size() - 1.0
		var _go1 = false
		while true:
			if _go1:
				j -= 1.0
			_go1 = true
			if not (not z.get("invuln") and j >= 0.0):
				break
			var b = St.bullets[j]
			var bx = b.get("mesh").position.x
			var bz = b.get("mesh").position.z
			if Mth.seg_point_dist2(b.get("px"), 0.0, b.get("pz"), bx, 0.0, bz, z.get("mesh").position.x, 0.0, z.get("mesh").position.z) < hit_r * hit_r:
				Sfx.start_battle_music()
				if b.get("explosive"):
					queue_boom(b.get("mesh").position.x, b.get("mesh").position.y, b.get("mesh").position.z, b.get("explodeR"), false, 0.0, b.get("damage"), b.get("boomSfx"))
					Rig.scene.remove(b.get("mesh"))
					St.bullets.remove_at(j)
					continue
				var base = (b.get("damage") if b.get("damage") != null else Cfg.data.weapons.bulletDamage) * Kit.or_(St.player.get("dmgMul"), 1.0)
				St.stats.hits += 1.0
				z.hp -= maxf(1.0, base - Kit.or_(z.get("armor"), 0.0))
				var abx = bx - b.get("px")
				var abz = bz - b.get("pz")
				var al2 = abx * abx + abz * abz
				var at = clampf(((z.get("mesh").position.x - b.get("px")) * abx + (z.get("mesh").position.z - b.get("pz")) * abz) / al2, 0.0, 1.0) if al2 > 0.0 else 0.0
				Fx.spawn_blood_burst(b.get("px") + abx * at, hit_y, b.get("pz") + abz * at, b.get("dir").x, b.get("dir").z, 3.0, 0.6)
				queue_bullet_splash(b.get("px") + abx * at, hit_y, b.get("pz") + abz * at, base, z)
				Rig.scene.remove(b.get("mesh"))
				St.bullets.remove_at(j)
				Dom.hit_marker()
				if z.get("state") == "idle":
					z.state = "chasing"
					z.groundY = 0.0
				if z.get("hp", NAN) <= 0.0:
					Drops.spawn_drop(z.get("mesh").position)
					kill_robot(i)
					Hud.update_ui()
					break
	process_pending_booms()
	process_pending_splash()
	separate_robots()


static func separate_robots():
	var list: Array = St.robots
	var n := list.size()
	if n < 2:
		return
	_sep_awake.clear()
	for i in n:
		var z: Dictionary = list[i]
		var st: String = z["state"]
		if st != "idle" and st != "jumping" and not z.get("mounted"):
			_sep_awake.append(i)
	if _sep_awake.is_empty():
		return
	var base: float = Kit.or_(Cfg.data.robot.get("separationRadius"), 5.5)
	var relax: float = Kit.nn(Cfg.data.robot.get("separationRelax"), 0.5)
	if _sep_xs.size() < n:
		_sep_xs.resize(n)
		_sep_zs.resize(n)
		_sep_rad.resize(n)
		_sep_mode.resize(n)
	var max_rad := base
	var aw_min_x := INF; var aw_max_x := -INF
	var aw_min_z := INF; var aw_max_z := -INF
	for i in _sep_awake:
		var z: Dictionary = list[i]
		var p: Vector3 = z["mesh"].position
		var px := p.x; var pz := p.z
		_sep_xs[i] = px
		_sep_zs[i] = pz
		z["_sepOX"] = px
		z["_sepOZ"] = pz
		var scl = z.get("scl")
		var r: float = base * (float(scl) if scl else 1.0)
		_sep_rad[i] = r
		_sep_mode[i] = 0
		if r > max_rad: max_rad = r
		if px < aw_min_x: aw_min_x = px
		if px > aw_max_x: aw_max_x = px
		if pz < aw_min_z: aw_min_z = pz
		if pz > aw_max_z: aw_max_z = pz
	var pad := max_rad * 3.0 + 16.0
	aw_min_x -= pad; aw_max_x += pad
	aw_min_z -= pad; aw_max_z += pad
	var active_ids := PackedInt32Array()
	for i in n:
		var z: Dictionary = list[i]
		var st: String = z["state"]
		if st == "jumping" or z.get("mounted"):
			_sep_mode[i] = 2
			continue
		if st == "idle":
			var p: Vector3 = z["mesh"].position
			if n > 24 and (p.x < aw_min_x or p.x > aw_max_x or p.z < aw_min_z or p.z > aw_max_z):
				_sep_mode[i] = 2
				continue
			_sep_xs[i] = p.x
			_sep_zs[i] = p.z
			var scl = z.get("scl")
			var r: float = base * (float(scl) if scl else 1.0)
			_sep_rad[i] = r
			if r > max_rad: max_rad = r
			_sep_mode[i] = 1
			if n > 24:
				active_ids.append(i)
		elif n > 24:
			active_ids.append(i)
	var touched := {}
	if n <= 24:
		var from := 0
		var awn := _sep_awake.size()
		for i in n:
			if _sep_mode[i] == 2:
				continue
			while from < awn and _sep_awake[from] <= i:
				from += 1
			var a_fixed := _sep_mode[i] == 1
			var ax := _sep_xs[i]
			var az := _sep_zs[i]
			var ra := _sep_rad[i]
			for q in range(from if a_fixed else i + 1, awn if a_fixed else n):
				var j := _sep_awake[q] if a_fixed else q
				if _sep_mode[j] == 2 or (a_fixed and _sep_mode[j] == 1):
					continue
				var dx := _sep_xs[j] - ax
				var min_d := ra + _sep_rad[j]
				if dx >= min_d or dx <= -min_d:
					continue
				var dz := _sep_zs[j] - az
				var d2 := dx * dx + dz * dz
				if d2 >= min_d * min_d:
					continue
				var d := sqrt(d2)
				if d < 0.0001:
					var ang: float = Kit.rnd() * PI * 2.0
					dx = cos(ang)
					dz = sin(ang)
					d = 1.0
				var push := (min_d - d) * relax
				var nx := dx / d
				var nz := dz / d
				if a_fixed:
					_sep_xs[j] += nx * push
					_sep_zs[j] += nz * push
					touched[j] = true
				elif _sep_mode[j] == 1:
					ax -= nx * push
					az -= nz * push
					touched[i] = true
				else:
					var h := push * 0.5
					ax -= nx * h
					az -= nz * h
					_sep_xs[j] += nx * h
					_sep_zs[j] += nz * h
					touched[i] = true
					touched[j] = true
			_sep_xs[i] = ax
			_sep_zs[i] = az
	else:
		# Grid hash spasial: menghindari sapuan O(N^2) saat 100-200 robot aktif di Stage 7/9.
		var inv_cell := 1.0 / maxf(24.0, max_rad * 2.0 + 1.0)
		var grid := {}
		for i in active_ids:
			var cx := floori(_sep_xs[i] * inv_cell)
			var cz := floori(_sep_zs[i] * inv_cell)
			var key := (cx + 100000) * 200001 + (cz + 100000)
			var bucket = grid.get(key)
			if bucket == null:
				grid[key] = [i]
			else:
				bucket.append(i)
		for i in _sep_awake:
			var ax := _sep_xs[i]
			var az := _sep_zs[i]
			var ra := _sep_rad[i]
			var cx := floori(ax * inv_cell)
			var cz := floori(az * inv_cell)
			for ox in range(-1, 2):
				var row_k := (cx + ox + 100000) * 200001
				for oz in range(-1, 2):
					var bucket = grid.get(row_k + (cz + oz + 100000))
					if bucket == null:
						continue
					for j: int in bucket:
						var mj := _sep_mode[j]
						if mj == 0 and j <= i:
							continue
						var dx := _sep_xs[j] - ax
						var min_d := ra + _sep_rad[j]
						if dx >= min_d or dx <= -min_d:
							continue
						var dz := _sep_zs[j] - az
						var d2 := dx * dx + dz * dz
						if d2 >= min_d * min_d:
							continue
						var d := sqrt(d2)
						if d < 0.0001:
							var ang: float = Kit.rnd() * PI * 2.0
							dx = cos(ang)
							dz = sin(ang)
							d = 1.0
						var push := (min_d - d) * relax
						var nx := dx / d
						var nz := dz / d
						if mj == 1:
							ax -= nx * push
							az -= nz * push
							touched[i] = true
						else:
							var h := push * 0.5
							ax -= nx * h
							az -= nz * h
							_sep_xs[j] += nx * h
							_sep_zs[j] += nz * h
							touched[i] = true
							touched[j] = true
			_sep_xs[i] = ax
			_sep_zs[i] = az
	if touched.is_empty():
		return
	var clamp_ok: bool = SceneMan.active_scene.has_hook("clamp_robot")
	var ids := touched.keys()
	ids.sort()
	for i in ids:
		var z: Dictionary = list[i]
		z.mesh.position.x = _sep_xs[i]
		z.mesh.position.z = _sep_zs[i]
		if clamp_ok and _sep_mode[i] == 0:
			SceneMan.active_scene.clamp_robot(z, z._sepOX, z._sepOZ)
