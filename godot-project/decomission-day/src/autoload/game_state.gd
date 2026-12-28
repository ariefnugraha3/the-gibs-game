extends Node

## Status permainan yang dibaca di luar aturan game: menu, kontrol sentuh, dan pengatur FPS.

var mode := "campaign" # "survival" | "campaign"
var difficulty := "normal"
var is_paused := true
var is_game_over := false
var cinematic_active := false


func _ready() -> void:
	difficulty = SaveSystem.get_difficulty()


func set_difficulty(diff_name: String) -> void:
	difficulty = diff_name
	SaveSystem.set_difficulty(diff_name)
	Config.apply_difficulty(diff_name)
