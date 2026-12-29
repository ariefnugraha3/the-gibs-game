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
	_test_fonts()
	_test_web_colors()
	_test_audio()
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


## Build web tidak punya font sistem: setiap karakter dalam teks harus ada di font game sendiri.
func _test_fonts() -> void:
	var pal := root.get_node("Pal")
	var fonts: Array = [pal.font_regular(), pal.font_black(), pal.font_thin(), pal.font_mono()]
	var strings := RegEx.create_from_string("\"((?:[^\"\\\\]|\\\\.)*)\"")
	var dirs := ["res://src", "res://config"]
	var used := {}
	var missing := {}
	while not dirs.is_empty():
		var d: String = dirs.pop_back()
		for sub in DirAccess.get_directories_at(d):
			dirs.append(d.path_join(sub))
		for f in DirAccess.get_files_at(d):
			if not f.get_extension() in ["gd", "json"]:
				continue
			for line in FileAccess.get_file_as_string(d.path_join(f)).split("\n"):
				if line.strip_edges().begins_with("#"):
					continue
				for m in strings.search_all(line):
					for c in m.get_string(1).c_unescape():
						if c.unicode_at(0) > 126:
							used[c] = true
							for font: Font in fonts:
								if not font.has_char(c.unicode_at(0)):
									missing[c] = f
	_assert(used.has("\u2014") and missing.is_empty(), "All %d special characters in game text exist in the bundled fonts (missing: %s)" % [used.size(), str(missing)])


## Renderer web tidak mengubah linear ke sRGB; shader yang menghitung linear harus mengodekannya sendiri.
func _test_web_colors() -> void:
	var linear := RegEx.create_from_string("vec3\\(2\\.[24]\\)|COLOR\\.rgb \\* \\(0\\.78")
	var dir := "res://src/world/shaders"
	var seen := 0
	var dark := []
	for f in DirAccess.get_files_at(dir):
		if not f.ends_with(".gdshader"):
			continue
		var src := FileAccess.get_file_as_string(dir.path_join(f))
		if linear.search(src):
			seen += 1
			if not src.contains("OUTPUT_IS_SRGB"):
				dark.append(f)
	_assert(seen >= 7 and dark.is_empty(), "All %d linear-math shaders encode colour for the web renderer (missing: %s)" % [seen, str(dark)])


func _test_audio() -> void:
	var am := root.get_node("AudioManager")
	_assert(am.SFX_FILES.size() >= 93, "AudioManager registers full custom SFX catalog (%d)" % am.SFX_FILES.size())
	var missing := []
	for key in am.SFX_FILES.keys():
		if not am._streams.has(key):
			missing.append(key)
	_assert(missing.is_empty(), "All %d custom SFX WAV streams loaded cleanly (missing: %s)" % [am.SFX_FILES.size(), str(missing)])
	var bad_loops := []
	for key in am.LOOP_SFX.keys():
		var s: AudioStream = am._streams.get(key)
		if not (s is AudioStreamWAV) or (s as AudioStreamWAV).loop_mode != AudioStreamWAV.LOOP_FORWARD or (s as AudioStreamWAV).loop_end <= 0:
			bad_loops.append(key)
	_assert(bad_loops.is_empty(), "All %d looping machine/ambient SFX configured for LOOP_FORWARD" % am.LOOP_SFX.size())
	var music_ok := true
	for key in am.MUSIC_FILES.keys():
		if not am._music_streams.has(key):
			music_ok = false
	_assert(music_ok, "All 4 background music tracks loaded cleanly")
	# Pastikan setiap mesin utama memakai file audio berbeda
	var machine_keys := ["heli", "gunship_rotor", "tank_move", "tank_turret", "tactical_vehicle", "train", "loco_engine", "aircraft_engine", "aircraft_takeoff", "fuel_pump", "generator_hum", "fabricator_hum", "server_hum"]
	var unique_paths := {}
	for mk in machine_keys:
		unique_paths[am.SFX_FILES[mk]] = true
	_assert(unique_paths.size() == machine_keys.size(), "Every machine/engine type has its own unique audio asset (%d distinct)" % unique_paths.size())
	# Pastikan semua tier senjata pemain dan senjata musuh utama memakai aset audio unik & terbedakan per level
	var gunfire_keys := [
		"pistol", "pistol_t2", "pistol_t3",
		"shoot", "rifle_t2", "rifle_t3",
		"shotgun", "shotgun_t2", "shotgun_t3",
		"launcher_shot", "launcher_t2", "rocket_shot", "rocket_t2",
		"robot_shot", "robot_shot_heavy", "turret_shot", "loco_grenade",
		"tank_mg", "tank_cannon", "tank_mortar", "tank_incoming",
		"gunship_mg", "gunship_cannon", "missile_launch",
		"aircraft_mg", "fighter_shot", "bomber_cannon",
		"warden_rail", "warden_burst", "warden_sector",
		"mahapatih_cannon", "mahapatih_wave", "mahapatih_electric",
	]
	var gun_paths := {}
	for gk in gunfire_keys:
		gun_paths[am.SFX_FILES[gk]] = true
	_assert(gun_paths.size() == gunfire_keys.size(), "Every player weapon tier and enemy/boss firearm has its own unique WAV (%d distinct)" % gun_paths.size())
	var WeaponsScript := load("res://src/game/rules/entities/weapons.gd")
	for w in ["pistol", "rifle", "shotgun", "launcher"]:
		var s0: Dictionary = WeaponsScript.weapon_fire_sfx(w, 0.0)
		var s2: Dictionary = WeaponsScript.weapon_fire_sfx(w, 2.0)
		var s3: Dictionary = WeaponsScript.weapon_fire_sfx(w, 3.0)
		var s4: Dictionary = WeaponsScript.weapon_fire_sfx(w, 4.0)
		_assert(am._streams.has(s0.key) and am._streams.has(s2.key) and am._streams.has(s3.key) and am._streams.has(s4.key), "%s weapon_fire_sfx resolves loaded keys across Lv0..4" % w)
		_assert(s0.key != s3.key, "%s upgrades to a distinct Lv3+ firing SFX (%s -> %s)" % [w, s0.key, s3.key])
		_assert(s4.vol > s0.vol, "%s Lv4 firing volume scales above Lv0" % w)
	am.set_ambient_loop("test_gen", "generator_hum", 0.3)
	_assert(am._ambient_loops.has("test_gen"), "Ambient machine loop starts cleanly")
	am.stop_ambient_loop("test_gen")
	_assert(not am._ambient_loops.has("test_gen"), "Ambient machine loop stops cleanly")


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
