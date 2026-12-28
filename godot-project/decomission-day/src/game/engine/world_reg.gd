extends RefCounted

## Daftar akar dunia kampanye: hanya dunia stage aktif yang tampil.

const Kit = preload("res://src/game/engine/kit.gd")
const Look = preload("res://src/game/engine/look.gd")
const Rig = preload("res://src/game/engine/rig.gd")

static var records: Dictionary = {}
static var active: Array = []


static func reset():
	records = {}
	active = []


static func _roots(rec) -> Array:
	if rec == null:
		return []
	return rec.root.filter(func(r): return r != null) if rec.root is Array else [rec.root]


static func register_campaign_world_root(o):
	records[o.key] = o
	for r in _roots(o):
		r.visible = active.has(o.key)
	return o.root


static func active_campaign_world_roots() -> Array:
	return active.duplicate()


static func drop(key: String):
	for k in records.keys():
		if Kit.of_stage(k, key):
			records.erase(k)


static func set_active_campaign_world_roots(keys) -> Array:
	active = keys.duplicate() if keys is Array else ([keys] if keys else [])
	if active.size():
		Rig.scene.use_box("-".join(str(active[0]).split("-").slice(0, 2)))
	for k in records:
		for r in _roots(records[k]):
			if is_instance_valid(r):
				r.visible = active.has(k)
	Look.on_world(active)
	return active.duplicate()


static func prewarm_campaign_world_roots() -> float:
	return 0.0
