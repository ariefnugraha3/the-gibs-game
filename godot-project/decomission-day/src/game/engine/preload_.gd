extends RefCounted

## Layar loading dan jeda antarlangkah.

const Dom = preload("res://src/game/engine/dom.gd")


static func show_loading():
	if Dom.over:
		Dom.over.loading(true)


static func hide_loading():
	if Dom.over:
		Dom.over.loading(false)


static func loading_step(pct, label):
	if Dom.over:
		Dom.over.loading_to(float(pct), str(label))
	await _tree().process_frame
	if DisplayServer.get_name() != "headless":
		await _tree().process_frame


static func sleep_ms(ms):
	await _tree().create_timer(maxf(0.0, ms) / 1000.0).timeout


static func _tree() -> SceneTree:
	return Engine.get_main_loop() as SceneTree
