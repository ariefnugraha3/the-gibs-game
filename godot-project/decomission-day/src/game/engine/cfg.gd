extends RefCounted

## Konfigurasi gameplay dalam bentuk yang dibaca modul aturan.

const CAMP_M := 7.0

static var data: Dictionary:
	get: return Config.cfg


static func apply_difficulty(name_: String):
	Config.apply_difficulty(name_)
