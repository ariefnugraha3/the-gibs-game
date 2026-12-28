extends RefCounted

## Kait adegan: nilai netral untuk semua kait; has_hook menandai kait yang benar-benar dimiliki adegan.

var _hk := {}


func has_hook(k: String) -> bool:
	return _hk.has(k)


func aircraft_ordnance_status():
	return null


func allow_battle_music():
	return null


func allows_player_action(_a0 = null):
	return null


func award_kill(_a0 = null):
	return null


func blast_blocked(_a0 = null, _a1 = null, _a2 = null, _a3 = null, _a4 = null):
	return null


func bullet_blocked(_a0 = null):
	return null


func cam_bounds():
	return null


func cam_look_y():
	return null


func cam_offset():
	return null


func camera_anchor():
	return null


func camera_up():
	return null


func chapter():
	return null


func cheat_skip_to_chapter(_a0 = null):
	return null


func cheat_skip_to_stage(_a0 = null):
	return null


func cheat_skip_to_wave(_a0 = null):
	return null


func check_win():
	return null


func clamp_drop_pos(_a0 = null, _a1 = null):
	return null


func clamp_robot(_a0 = null, _a1 = null, _a2 = null):
	return null


func count_stage_robots():
	return null


func enemy_bullet_hit_monas(_a0 = null, _a1 = null):
	return null


func enemy_bullet_hit_structure(_a0 = null, _a1 = null):
	return null


func enter(_a0 = null):
	return null


func exact_top_down():
	return null


func exit():
	return null


func grenade_collide(_a0 = null, _a1 = null, _a2 = null):
	return null


func ground_height(_a0 = null, _a1 = null, _a2 = null):
	return null


func hud_profile():
	return null


func hud_status():
	return null


func id():
	return null


func key_input(_a0 = null, _a1 = null, _a2 = null):
	return null


func lights_key():
	return null


func monas_gnaw_hit(_a0 = null):
	return null


func on_player_death(_a0 = null, _a1 = null):
	return null


func player_collide(_a0 = null, _a1 = null, _a2 = null, _a3 = null):
	return null


func pointer_input(_a0 = null, _a1 = null):
	return null


func prev():
	return null


func radar_landmarks(_a0 = null):
	return null


func release_scene_inputs():
	return null


func restart_scene():
	return null


func robot_ai(_a0 = null, _a1 = null, _a2 = null):
	return null


func robot_structure_claw(_a0 = null):
	return null


func robots_celebrate():
	return null


func shop_active():
	return null


func shop_key(_a0 = null):
	return null


func skip_render():
	return null


func tutorial_profile():
	return null


func update_mode(_a0 = null, _a1 = null):
	return null


func update_player_combat(_a0 = null, _a1 = null):
	return null


func update_player_control(_a0 = null, _a1 = null):
	return null
