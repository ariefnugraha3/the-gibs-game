extends RefCounted

# port dari src/core/deathCine.js

const Avatar = preload("res://src/game/rules/entities/avatar.gd")
const Cfg = preload("res://src/game/engine/cfg.gd")
const Dom = preload("res://src/game/engine/dom.gd")
const Fx = preload("res://src/game/engine/fx.gd")
const Gore = preload("res://src/game/rules/entities/gore.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Rig = preload("res://src/game/engine/rig.gd")
const Robots = preload("res://src/game/rules/entities/robots.gd")
const Sfx = preload("res://src/game/engine/sfx.gd")

const RAMP_IN := 0.12
const RAMP_OUT := 0.8
const PUSH_SEC := 2.6
const ORBIT_RAD := 0.2
const TILT_RAD := 0.1
const FLASH_TAU := 0.1
const CLOSE_DELAY := 0.5
const CLOSE_SEC := 2.6
const GRADE_SEC := 2.2
const DUCK_SEC := 1.6
const POOL_TONE := 0x8f1616

static var active = null
static var t = null
static var dir_x = null
static var dir_z = null
static var px = null
static var py = null
static var pz = null
static var last_phase = null
static var bars_owned = null
static var pool_t = null


static func _boot():
	active = false
	t = 0.0
	dir_x = 0.0
	dir_z = 1.0
	px = 0.0
	py = 0.0
	pz = 0.0
	last_phase = "none"
	bars_owned = false
	pool_t = -1.0


static func blood():
	return Robots.PLAYER_BLOOD_HEX


static func smoothstep_(t2):
	t2 = maxf(0.0, minf(1.0, t2))
	return t2 * t2 * (3.0 - 2.0 * t2)


static func death_time_scale():
	if not active:
		return 1.0
	var d = Kit.or_((Cfg.data.player.get("death") if Kit.truthy(Cfg.data.get("player")) else null), {})
	var s = d.get("slowMoScale") if d.get("slowMoScale") != null else 0.45
	var hold = d.get("slowMoHoldSec") if d.get("slowMoHoldSec") != null else 1.0
	if t < RAMP_IN:
		return 1.0 + (s - 1.0) * (t / RAMP_IN)
	if t < RAMP_IN + hold:
		return s
	var k = (t - RAMP_IN - hold) / RAMP_OUT
	return 1.0 if k >= 1.0 else s + (1.0 - s) * k


static func start_death_cine(x, y, z, dx, dz):
	active = true
	t = 0.0
	pool_t = -1.0
	px = x
	py = y
	pz = z
	dir_x = dx
	dir_z = dz
	last_phase = "none"
	bars_owned = not Dom.cine_bars_on()
	if bars_owned:
		Dom.set_cine_bars(true)
	Sfx.play_sfx(Sfx.sfx_explode, 0.24, 0.4)
	Fx.spawn_blood_burst(x, y + 8.0, z, dir_x, dir_z, 14.0, 1.1, 2.4, blood())
	Gore.spawn_blood_decal(x, z, 5.0, POOL_TONE)


static func update_death_cine(dt_real):
	if not active:
		return
	t += dt_real
	var d = Kit.or_((Cfg.data.player.get("death") if Kit.truthy(Cfg.data.get("player")) else null), {})
	var k = smoothstep_(t / PUSH_SEC)
	var zoom = d.get("camZoom") if d.get("camZoom") != null else 0.42
	Rig.set_death_cam(1.0 - zoom * k, ORBIT_RAD * k, TILT_RAD * k)
	var punch = 0.55 * exp(-t / FLASH_TAU)
	var close = 0.92 * smoothstep_((t - CLOSE_DELAY) / CLOSE_SEC)
	Dom.set_death_fx(maxf(punch, close))
	Dom.set_death_grade(smoothstep_(t / GRADE_SEC))
	Sfx.duck_music(1.0 - smoothstep_(t / DUCK_SEC))
	var ph = Avatar.avatar_death_phase()
	if ph != last_phase:
		if ph == "settle":
			ground_impact()
		last_phase = ph
	if pool_t > 0.0:
		pool_t -= dt_real
		if pool_t <= 0.0:
			Gore.spawn_blood_decal(px + dir_x * 3.5, pz + dir_z * 3.5, 8.5, POOL_TONE)
			Gore.spawn_blood_decal(px + dir_x * 8.0, pz + dir_z * 8.0, 5.5, POOL_TONE)


static func ground_impact():
	var d = Kit.or_((Cfg.data.player.get("death") if Kit.truthy(Cfg.data.get("player")) else null), {})
	var mx = px + dir_x * 5.0
	var mz = pz + dir_z * 5.0
	Fx.spawn_ground_puff(mx, mz, 0xb8a58c, 9.0, py + 1.2)
	Fx.spawn_ground_puff(px + dir_x * 9.0, pz + dir_z * 9.0, 0xb8a58c, 6.0, py + 1.0)
	Fx.spawn_blood_burst(mx, py + 2.2, mz, dir_x, dir_z, 18.0, 0.75, 4.2, blood())
	Gore.spawn_blood_decal(mx, mz, 6.5, POOL_TONE)
	Gore.spawn_blood_decal(px + dir_x * 9.5, pz + dir_z * 9.5, 4.5, POOL_TONE)
	Rig.add_cam_shake(d.get("camShake") if d.get("camShake") != null else 7.0)
	Sfx.play_sfx(Sfx.sfx_explode, 0.34, 0.55)
	Sfx.play_sfx(Sfx.sfx_melee, 0.45)
	pool_t = 1.2


static func end_death_cine():
	active = false
	if bars_owned:
		Dom.set_cine_bars(false)
		bars_owned = false


static func reset_death_cine():
	end_death_cine()
	t = 0.0
	pool_t = -1.0
	last_phase = "none"
	Rig.reset_death_cam()
	Dom.set_death_fx(0.0)
	Dom.set_death_grade(0.0)
