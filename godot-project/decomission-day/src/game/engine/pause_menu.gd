extends RefCounted

## Layar "Press Any Key" dan menu jeda.

const Dom = preload("res://src/game/engine/dom.gd")
const Inp = preload("res://src/game/engine/inp.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const SceneMan = preload("res://src/game/rules/core/scene_man.gd")

const TUTORIALS := {
	default = [
		["WASD", "Move"], ["Mouse", "Aim"], ["L-Click", "Shoot / Use"], ["R-Click", "Move to cursor"],
		["1 2 3", "Weapons"], ["Q", "Swap Weapon"], ["4", "Medkit"], ["F", "Melee"], ["Shift", "Dodge"],
	],
	stage8 = [
		["WASD", "Steer the vehicle"], ["Mouse", "Aim"], ["L-Click", "Shoot raiders"], ["1 2 3", "Weapons"],
		["Q", "Swap Weapon"], ["4", "Medkit"], ["A / D", "Change lanes"], ["W / S", "Push forward / fall back"],
	],
	stage10 = [
		["WASD", "Fly"], ["Guns", "Auto-fire forward"], ["L-Click", "Manual guns"], ["Space", "Drop bomb"],
		["R-Click", "Drop bomb"], ["Enter", "Manual guns"], ["Drops", "Collect repairs / bombs"],
	],
}

const TOUCH_TUTORIALS := {
	default = [
		["Left Stick", "Move 360°"], ["Right Stick", "Aim & Auto-Fire"], ["Tap Right", "Snap-Fire nearest"],
		["Weapon Bar", "Tap slot to switch"], ["DODGE", "Roll in move dir"], ["MELEE", "Close strike"],
		["MED", "Use Medkit"], ["II / FULL", "Pause / Fullscreen"],
	],
	stage8 = [
		["Left Stick", "Steer & speed"], ["Right Stick", "Aim & Auto-Fire"], ["Tap Right", "Snap-Fire raider"],
		["Weapon Bar", "Tap slot to switch"], ["MED", "Use Medkit"], ["II / FULL", "Pause / Fullscreen"],
	],
	stage10 = [
		["Left Drag", "Fly aircraft"], ["Guns", "Auto-fire forward"], ["BOMB", "Drop bomb"],
		["Drops", "Collect repairs & bombs"], ["II / FULL", "Pause / Fullscreen"],
	],
}

static var _open := false
static var _prompt := false


static func reset():
	_open = false
	_prompt = false


static func _scene_id() -> String:
	return Kit.s(SceneMan.active_scene.id()) if SceneMan.active_scene else ""


static func tutorial_profile() -> String:
	var p = SceneMan.active_scene.tutorial_profile() if SceneMan.active_scene else null
	if p != null and TUTORIALS.has(p):
		return p
	match _scene_id():
		"campaign-8": return "stage8"
		"campaign-10": return "stage10"
	return "default"


static func start_profile():
	return "default" if _scene_id() == "campaign-1" else null


static func is_pause_menu_open() -> bool: return _open
static func is_start_prompt_open() -> bool: return _prompt


static func show_start_prompt():
	_open = false
	_prompt = true
	Inp.free_mouse()
	if Dom.over:
		var p = start_profile()
		var book := TOUCH_TUTORIALS if SceneRouter.is_touch_active() else TUTORIALS
		Dom.over.start_prompt(book[p] if p != null else [])


static func show_pause_menu():
	_open = true
	_prompt = false
	Inp.free_mouse()
	if Dom.over:
		var p := tutorial_profile()
		var book := TOUCH_TUTORIALS if SceneRouter.is_touch_active() else TUTORIALS
		Dom.over.pause(true, {stage8 = "STAGE 8 CONTROLS", stage10 = "STAGE 10 CONTROLS"}.get(p, "HOW TO PLAY"), book[p])


static func hide_pause_menu():
	_open = false
	_prompt = false
	if Dom.over:
		Dom.over.pause(false, "", [])
		Dom.over.hide_prompt()
