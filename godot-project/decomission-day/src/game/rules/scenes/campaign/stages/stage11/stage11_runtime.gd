extends RefCounted

# port dari src/scenes/campaign/stages/stage11/runtime.js

const Avatar = preload("res://src/game/rules/entities/avatar.gd")
const Cfg = preload("res://src/game/engine/cfg.gd")
const Dlg = preload("res://src/game/engine/dlg.gd")
const Dom = preload("res://src/game/engine/dom.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Rig = preload("res://src/game/engine/rig.gd")
const Robots = preload("res://src/game/rules/entities/robots.gd")
const St = preload("res://src/game/rules/core/st.gd")

static var STAGE11_DIALOGUE = null
static var phase = null
static var sub = null
static var complete = null
static var completion_hook = null
static var current = null
static var queue = null
static var seen = null
static var dialogue_t = null
static var chars = null
static var hook = null


static func _boot():
	STAGE11_DIALOGUE = Dlg.dialogue_map("campaign.stage11.lines")
	phase = "opening"
	sub = null
	complete = false
	completion_hook = null
	current = null
	queue = []
	seen = {}
	dialogue_t = 0.0
	chars = 0.0
	hook = null


static func set_stage11_phase(p):
	phase = p


static func set_stage11_complete(v):
	complete = not (not v)


static func set_stage11_completion_hook(fn):
	completion_hook = fn if fn is Callable else null


static func invoke_stage11_completion(payload = {}):
	if not completion_hook:
		return false
	completion_hook.call(payload)
	return true


static func enter_stage11_sub(next2, opts = {}):
	if (sub != null and sub.has_hook("exit")):
		sub.exit()
	sub = next2
	Kit.opt_call(Kit.g(next2, "enter"), [opts])


static func reset_stage11_sub():
	sub = null


static func render():
	if not current:
		Dom.hide_stage_radio_dialogue()
		return
	chars = maxf(0.0, minf(current.get("text").length(), Kit.i32(chars)))
	Dom.show_stage_radio_dialogue(current.get("speaker"), Kit.substr(current.get("text"), 0.0, chars), chars < current.get("text").length(), not (not current.get("distorted")))


static func next():
	current = Kit.or_(queue.pop_front(), null)
	dialogue_t = 0.0
	chars = 0.0
	if current:
		Kit.opt_call(hook, [current.get("key")])
	else:
		Avatar.set_avatar_radio_pose(false)
	render()


static func queue_stage11_dialogue(key, repeat = false):
	var line = STAGE11_DIALOGUE[key]
	if not line or not repeat and seen.has(Kit.nk(key)):
		return false
	if not repeat:
		seen[key] = true
	queue.append(Kit.merge([{key = key}, line]))
	if not current:
		next()
	return true


static func update_stage11_dialogue(dt):
	if not current:
		return
	var d = Cfg.data.campaign.dialogue
	dialogue_t += dt
	while current:
		var sec = current.get("text").length() / maxf(1.0, d.get("cps")) + maxf(0.0, d.get("holdSec"))
		if dialogue_t < sec:
			chars = floorf(dialogue_t * maxf(1.0, d.get("cps")))
			render()
			return
		chars = current.get("text").length()
		render()
		dialogue_t -= sec
		next()


static func stage11_dialogue_idle():
	return not current and not queue.size()


static func reset_stage11_dialogue():
	clear_stage11_dialogue_queue()
	seen = {}
	hook = null


static func clear_stage11_dialogue_queue():
	current = null
	queue = []
	dialogue_t = 0.0
	chars = 0.0
	Dom.hide_stage_radio_dialogue()
	Avatar.set_avatar_radio_pose(false)


static func stage11_dialogue_debug():
	return {
		key = Kit.or_(Kit.g(current, "key"), null), speaker = Kit.or_(Kit.g(current, "speaker"), ""),
		text = Kit.or_(Kit.g(current, "text"), ""), chars = chars,
		shown = Kit.substr(current.get("text"), 0.0, chars) if current else "",
		typing = not (not current) and chars < current.get("text").length(),
		queued = queue.map(func(x): return x.get("key")), seen = Kit.list(seen).duplicate(),
	}


static func clear_stage11_robots():
	for i in range(St.robots.size() - 1, -1, -1):
		if St.robots[i].get("stage") != 11.0:
			continue
		Robots.dispose_robot(St.robots[i])
		Rig.scene.remove(St.robots[i].get("mesh"))
		St.robots.remove_at(i)
