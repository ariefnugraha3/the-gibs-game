extends RefCounted

## Pegangan satu pemutaran suara.

var p: AudioStreamPlayer
var stream: AudioStream
var own := false
var currentTime := 0.0
var playbackRate := 1.0:
	set(v):
		playbackRate = v
		if live():
			p.pitch_scale = maxf(0.05, v)
var volume := 1.0:
	set(v):
		volume = v
		if live():
			p.volume_db = linear_to_db(clampf(v, 0.0001, 1.0))


func live() -> bool:
	return is_instance_valid(p) and p.stream == stream


func pause() -> void:
	if not live():
		return
	p.stop()
	if own:
		p.queue_free()
		p = null
