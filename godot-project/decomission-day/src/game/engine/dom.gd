extends RefCounted

## Pintu tunggal modul aturan ke antarmuka layar.

const Cvs = preload("res://src/game/engine/cvs.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Look = preload("res://src/game/engine/look.gd")
const Modals = preload("res://src/game/engine/modals.gd")

static var hud: GameHUD = null
static var over: Overlay = null

static var _skip_cb = null
static var _walk_cb = null
static var _bars := false
static var _dl_label := ""
static var _hit_t := 0.0


static func reset():
	hud = null
	over = null
	_skip_cb = null
	_walk_cb = null
	_bars = false
	Modals.close()


static func show_download_bar(label = null):
	if label:
		_dl_label = str(label)
	set_download_progress(0.0)


static func set_download_progress(k):
	if hud: hud.show_progress_bar(_dl_label, k)


static func hide_download_bar():
	if hud: hud.hide_progress_bar()


static func set_boss_hud(o = {}):
	if hud: hud.show_boss_hud(Kit.s(Kit.or_(o.get("name"), "")), Kit.or_(o.get("hp"), 0.0), Kit.or_(o.get("maxHp"), 1.0))


static func hide_boss_hud():
	if hud: hud.hide_boss_hud()


static func flash_damage():
	if hud: hud.flash_damage()


static func set_death_fx(k):
	if hud: hud.set_death_fx(clampf(k, 0.0, 1.0))


static func set_death_grade(k):
	Look.death_grade(clampf(k, 0.0, 1.0))


static func show_hit_dir(rel):
	if hud: hud.show_hit_dir(rel)


static func show_pickup(text, color = "#ffffff"):
	if hud: hud.show_pickup(Kit.s(text), Cvs.css(color))


static func set_cine_bars(on):
	_bars = Kit.truthy(on)
	if hud: hud.set_cine_bars(_bars)


static func cine_bars_on() -> bool:
	return _bars


static func set_cine_fade(k, sec = 0.0):
	if hud: hud.set_cine_fade(k, sec)


static func show_cutscene_skip(cb):
	_skip_cb = cb
	if hud: hud.set_skip_visible(true)


static func hide_cutscene_skip():
	_skip_cb = null
	if hud: hud.set_skip_visible(false)


static func trigger_cutscene_skip() -> bool:
	if _skip_cb == null:
		return false
	var cb: Callable = _skip_cb
	_skip_cb = null
	cb.call()
	return true


static func show_cine_caption(text):
	if hud: hud.show_caption(Kit.s(text))


static func hide_cine_caption():
	if hud: hud.show_caption("")


static func show_stage_radio_dialogue(speaker, text, typing = false, distorted = false):
	if hud: hud.show_radio_dialogue(Kit.s(speaker), Kit.s(text), Kit.truthy(typing), Kit.truthy(distorted))


static func hide_stage_radio_dialogue():
	if hud: hud.hide_radio_dialogue()


static func show_stage_msg(text, dur = 4200.0):
	if hud: hud.show_stage_msg(Kit.s(text), dur / 1000.0)


static func hide_stage_msg():
	if hud: hud.show_stage_msg("", 0.0)


static func hit_marker(): pass
static func set_crosshair_alpha(_a): pass


static func set_medkit_bar(k):
	if hud: hud.set_medkit_bar(0.0 if k == null else k)


static func set_stamina_bar(k, exhausted = false, high = false):
	if hud: hud.set_stamina(k, Kit.truthy(exhausted), Kit.truthy(high))


static func show_game_over(o):
	if over: over.show_game_over(o)


static func hide_game_over():
	if over: over.hide_game_over()


static func show_intro_dialogue(on):
	if hud and not Kit.truthy(on): hud.hide_radio_dialogue()


static func set_intro_dialogue(text, typing):
	if hud: hud.show_radio_dialogue("MISSION BRIEFING", Kit.s(text), Kit.truthy(typing), false)


static func ending_card(kicker, title, copy):
	if over: over.ending_card(Kit.s(kicker), Kit.s(title), Kit.s(copy))


static func ending_card_alpha(a):
	if over: over.ending_alpha(a)


static func ending_objective(text):
	if over: over.ending_objective(Kit.s(Kit.or_(text, "")))


static func set_epilogue_ui(on):
	if hud: hud.set_epilogue(Kit.truthy(on))
	if over and not Kit.truthy(on):
		over.ending_alpha(0.0)
		over.ending_objective("")


## Lompat adegan epilog dengan Space/Enter selagi pemain masih memegang kendali.
static func set_walk_skip(cb):
	_walk_cb = cb


static func start_wind(): AudioManager.start_wind()
static func stop_wind(): AudioManager.stop_wind()
static func set_wind(k): AudioManager.set_wind(k)
static func carrier_tone(): AudioManager.play_carrier_beep()


static func open_modal(kind, api):
	if over: Modals.open(str(kind), api, over.get_parent())


static func paint_modal(what = ""): Modals.paint(str(what))
static func modal_banner(text, cls = ""): Modals.banner(Kit.s(text), str(cls))
static func close_modal(): Modals.close()


static func exit_to_menu():
	SceneRouter.go_to_menu.call_deferred()
