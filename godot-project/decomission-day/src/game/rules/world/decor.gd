extends RefCounted

# port dari src/world/decor.js

static var water_jets = null
static var fire_sprites = null
static var flame_light = null
static var flame_glow = null
static var burning_mat = null
static var water_tex = null
static var sky_dome = null


static func _boot():
	water_jets = []
	fire_sprites = []
	flame_light = null
	flame_glow = null
	burning_mat = null
	water_tex = null
	sky_dome = null


static func set_flame_light(l):
	flame_light = l


static func set_flame_glow(g):
	flame_glow = g


static func set_water_tex(t):
	water_tex = t


static func update_world_decor(dt, t, camera):
	if sky_dome:
		sky_dome.position.x = camera.position.x
		sky_dome.position.z = camera.position.z
	if flame_light:
		flame_light.intensity = 1.1 + sin(t * 6.1) * 0.12 + sin(t * 17.0) * 0.06
	if flame_glow:
		var s = 30.0 + sin(t * 5.2) * 2.4 + sin(t * 13.0) * 1.2
		flame_glow.scale = Vector3(s, s, 1.0)
	if burning_mat:
		burning_mat.emissiveIntensity = 1.1 + sin(t * 5.3) * 0.35 + sin(t * 13.0) * 0.15
	for i in fire_sprites.size():
		var f = fire_sprites[i]
		f.sprite.material.opacity = 0.42 + absf(sin(t * 3.7 + f.get("phase"))) * 0.3 + sin(t * 11.0 + f.get("phase") * 3.0) * 0.08
	for i in water_jets.size():
		var j = water_jets[i]
		j.scale.y = 1.0 + sin(t * 2.2 + i * 2.1) * 0.12
		j.scale.z = 1.0 + sin(t * 3.1 + i) * 0.05
		j.scale.x = j.scale.z
	if water_tex:
		water_tex.offset.x = t * 0.018
		water_tex.offset.y = t * 0.011
