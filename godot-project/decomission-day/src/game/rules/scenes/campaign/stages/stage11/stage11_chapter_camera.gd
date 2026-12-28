extends RefCounted

# port dari src/scenes/campaign/stages/stage11/chapterCamera.js

const Rig = preload("res://src/game/engine/rig.gd")

static var STAGE11_CHAPTER_CAMERA = null


static func _boot():
	STAGE11_CHAPTER_CAMERA = {x = absf(Rig.CAM_OFF_DEFAULT.x), y = Rig.CAM_OFF_DEFAULT.y, z = absf(Rig.CAM_OFF_DEFAULT.z)}
