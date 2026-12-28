extends SceneTree

## Uji headless Decommission Day:
## godot --headless --path . -s res://tests/smoke_test.gd
## Bagian yang memakai autoload ada di smoke_suite.gd dan dimuat setelah pohon scene siap.

var _failures := 0
var _passes := 0


func _init() -> void:
	call_deferred("_run_all")


func _assert(cond: bool, msg: String) -> void:
	if cond:
		_passes += 1
		print("PASS: " + msg)
	else:
		_failures += 1
		printerr("FAIL: " + msg)


func _run_all() -> void:
	print("=== DECOMMISSION DAY HEADLESS SMOKE SUITE ===")
	_test_config()
	_test_save_and_achievements()
	var suite: Node = load("res://tests/smoke_suite.gd").new()
	root.add_child(suite)
	await suite.run(self, _assert)

	if _failures == 0:
		print("=== ALL %d SMOKE CHECKS PASSED ===" % _passes)
		quit(0)
	else:
		printerr("=== %d OF %d SMOKE CHECKS FAILED ===" % [_failures, _failures + _passes])
		quit(1)


func _test_config() -> void:
	var cfg := root.get_node("Config")
	_assert(not cfg.section("player").is_empty(), "gameplay.json loaded player section")
	_assert(not cfg.stage_cfg(10).get("flight", {}).is_empty(), "stage10.json merged under campaign.stage10.flight")

	cfg.apply_difficulty("normal")
	var norm_hp := float(cfg.section("robot").get("classes", {}).get("C", {}).get("hp", 50.0))
	cfg.apply_difficulty("hard")
	var hard_hp := float(cfg.section("robot").get("classes", {}).get("C", {}).get("hp", 50.0))
	cfg.apply_difficulty("hard")
	var hard2_hp := float(cfg.section("robot").get("classes", {}).get("C", {}).get("hp", 50.0))
	_assert(hard_hp > norm_hp, "Hard difficulty scales robot HP above Normal")
	_assert(is_equal_approx(hard_hp, hard2_hp), "apply_difficulty is idempotent")
	cfg.apply_difficulty("normal")


func _test_save_and_achievements() -> void:
	var save := root.get_node("SaveSystem")
	var ach := root.get_node("AchievementManager")
	save.set_save_path_for_test("user://smoke_test_save.cfg")
	save.save_campaign_stage(6)
	_assert(save.load_campaign_stage() == 6, "SaveSystem persists campaign stage checkpoint")
	save.clear_campaign_save()
	_assert(save.load_campaign_stage() == 0, "SaveSystem clears campaign checkpoint")

	# Stage 1 sampai 12 berurutan tanpa kena, mati, atau cheat
	ach.start_session("campaign", 1)
	for s in range(1, 13):
		ach.visit_stage(s)
		if s < 12:
			ach.complete_stage(s)
	ach.complete_campaign()
	_assert(ach.is_unlocked("campaign_deathless"), "Deathless award unlocked after ordered clean run")
	_assert(ach.is_unlocked("campaign_untouched"), "Untouched award unlocked after clean run")
