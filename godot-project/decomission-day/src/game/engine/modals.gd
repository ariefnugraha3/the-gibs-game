extends RefCounted

## Layar shop/minigame yang sedang terbuka.

const IceView = preload("res://src/game/engine/ice_view.gd")
const ModalView = preload("res://src/game/engine/modal_view.gd")
const RepairView = preload("res://src/game/engine/repair_view.gd")
const ShopView = preload("res://src/game/engine/shop_view.gd")
const SignalView = preload("res://src/game/engine/signal_view.gd")

static var cur: ModalView = null
static var _kind := ""


static func open(kind: String, api: Dictionary, host: Node) -> void:
	if is_instance_valid(cur) and _kind == kind:
		cur.api = api
		cur.refresh("board")
		return
	close()
	_kind = kind
	match kind:
		"ice": cur = IceView.new()
		"signal": cur = SignalView.new()
		"repair": cur = RepairView.new()
		_: cur = ShopView.new()
	cur.api = api
	host.add_child(cur)
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)


static func paint(what: String) -> void:
	if is_instance_valid(cur):
		cur.refresh(what)


static func banner(text: String, cls: String) -> void:
	if is_instance_valid(cur):
		cur.banner(text, cls)


static func close() -> void:
	if is_instance_valid(cur):
		cur.queue_free()
	cur = null
	_kind = ""


## Tombol selain Esc diteruskan ke fokus antarmuka; trace memakai Space/Enter sendiri.
static func wants_ui_keys() -> bool:
	return is_instance_valid(cur) and _kind in ["ice", "repair"]
