extends RefCounted

# port dari src/core/timeScale.js

const DeathCine = preload("res://src/game/rules/core/death_cine.gd")

static var stop_t = null
static var stop_dur = null
static var stop_scale = null


static func _boot():
	stop_t = 0.0
	stop_dur = 0.0
	stop_scale = 1.0


static func add_hit_stop(sec = 0.07, scale_ = 0.08):
	if sec <= stop_t:
		return
	stop_t = sec
	stop_dur = sec
	stop_scale = scale_


static func update_time_scale(dt_real):
	if stop_t > 0.0:
		stop_t -= dt_real
		if stop_t < 0.0:
			stop_t = 0.0


static func hit_stop_scale():
	if stop_t <= 0.0:
		return 1.0
	var k = float(stop_t) / stop_dur
	var rel = 0.0 if k > 0.35 else 1.0 - k / 0.35
	return stop_scale + (1.0 - stop_scale) * rel * rel


static func global_time_scale():
	return DeathCine.death_time_scale() * hit_stop_scale()


static func reset_time_scale():
	stop_t = 0.0
	stop_dur = 0.0
	stop_scale = 1.0
