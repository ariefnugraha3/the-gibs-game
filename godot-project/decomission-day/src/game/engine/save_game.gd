extends RefCounted

## Simpanan kampanye dan skor tertinggi.

const Kit = preload("res://src/game/engine/kit.gd")


static func load_high_score(name_) -> float:
	return float(SaveSystem.get_high_score(str(name_)))


static func store_high_score(name_, v):
	SaveSystem.set_high_score(str(name_), int(v))


static func save_campaign_stage(n):
	SaveSystem.save_campaign_stage(int(n))


static func load_campaign_stage():
	var n := SaveSystem.load_campaign_stage()
	return float(n) if n > 0 else null


static func clear_campaign_save():
	SaveSystem.clear_campaign_save()


const FLAGS := "user://flags.cfg"


static func load_flag(name_) -> bool:
	var f := ConfigFile.new()
	return f.load(FLAGS) == OK and bool(f.get_value("flags", str(name_), false))


static func store_flag(name_, v):
	var f := ConfigFile.new()
	f.load(FLAGS)
	f.set_value("flags", str(name_), Kit.truthy(v))
	f.save(FLAGS)
