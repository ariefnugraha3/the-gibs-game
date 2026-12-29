extends RefCounted

# port dari src/scenes/campaign/stages/stage6/runtime.js

const AsciiCine = preload("res://src/game/engine/ascii_cine.gd")
const Avatar = preload("res://src/game/rules/entities/avatar.gd")
const CampCommon = preload("res://src/game/rules/scenes/campaign/utility/camp_common.gd")
const Cfg = preload("res://src/game/engine/cfg.gd")
const Dlg = preload("res://src/game/engine/dlg.gd")
const Dom = preload("res://src/game/engine/dom.gd")
const Fx = preload("res://src/game/engine/fx.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Mth = preload("res://src/game/rules/core/mth.gd")
const Preload_ = preload("res://src/game/engine/preload_.gd")
const Rig = preload("res://src/game/engine/rig.gd")
const Robots = preload("res://src/game/rules/entities/robots.gd")
const SpawnRig = preload("res://src/game/rules/entities/spawn_rig.gd")
const St = preload("res://src/game/rules/core/st.gd")

static var STAGE6_DIALOGUE = null
static var phase = null
static var complete = null
static var cine = null
static var cine_cam = null
static var sub = null
static var sub_loading = null
static var sub_loading_run = null
static var dialogue_current = null
static var dialogue_queue = null
static var dialogue_seen = null
static var dialogue_t = null
static var dialogue_chars = null
static var dialogue_hook = null


static func _boot():
	STAGE6_DIALOGUE = Dlg.dialogue_map("campaign.stage6.lines")
	phase = "opening"
	complete = false
	cine = null
	cine_cam = {x = Rig.CAM_OFF_DEFAULT.x, y = Rig.CAM_OFF_DEFAULT.y, z = Rig.CAM_OFF_DEFAULT.z}
	sub = null
	sub_loading = false
	sub_loading_run = 0.0
	dialogue_current = null
	dialogue_queue = []
	dialogue_seen = {}
	dialogue_t = 0.0
	dialogue_chars = 0.0
	dialogue_hook = null


static func set_phase(p):
	phase = p


static func set_complete(v):
	complete = v


static func set_cine(c):
	cine = c


static func cleanup_cine(reveal_sec = 0.0):
	if reveal_sec == null:
		reveal_sec = 0.0
	cine = null
	AsciiCine.drop()
	Dom.hide_cutscene_skip()
	Rig.set_cine_focus(null)
	Dom.set_cine_bars(false)
	Dom.set_cine_fade(0.0, reveal_sec)
	St.set_cinematic_active(false)
	Avatar.set_avatar_radio_pose(false)


static func chapter_loading_min_ms():
	var v = Kit.g(Cfg.data.campaign.get("stage6"), "chapterLoadingMinMs")
	return maxf(0.0, v) if Kit.is_num(v) else 900.0


static func min_chapter_hold(t0):
	var rem = chapter_loading_min_ms() - (Kit.now() - t0)
	if rem > 0.0:
		await Preload_.sleep_ms(rem)


static func enter_sub_now(next, opts = {}):
	if opts == null:
		opts = {}
	if sub and sub.has_hook("exit"):
		sub.exit()
	sub = next
	if next and next.get("enter"):
		next.enter.call(opts)


static func run_sub_loading(next, opts = {}):
	if opts == null:
		opts = {}
	var t0 = Kit.now()
	sub_loading_run += 1.0
	var run = sub_loading_run
	sub_loading = true
	St.set_cinematic_active(true)
	Preload_.show_loading()
	await Preload_.loading_step(12.0, Kit.or_(opts.get("loadingLabel"), "Loading headquarters..."))
	if run != sub_loading_run:
		return
	enter_sub_now(next, Kit.merge([opts, {loading = false, fade = false}]))
	St.set_cinematic_active(true)
	Dom.set_cine_bars(false)
	Dom.set_cine_fade(1.0, 0.0)
	await Preload_.loading_step(58.0, "Preparing headquarters...")
	if run != sub_loading_run:
		return
	await Preload_.loading_step(76.0, "Warming up...")
	for i in 3:
		await Preload_.loading_step(84.0 + i * 5.0, "Warming up...")
		if run != sub_loading_run:
			return
	await Preload_.loading_step(100.0, "Ready!")
	if run != sub_loading_run:
		return
	await min_chapter_hold(t0)
	if run != sub_loading_run:
		return
	Preload_.hide_loading()
	St.set_cinematic_active(false)
	Dom.set_cine_fade(0.0, Kit.nn(Kit.g(Cfg.data.campaign.get("stage6"), "fadeSec"), 0.5))
	sub_loading = false


static func enter_sub(next, opts = {}):
	if opts.get("loading"):
		if not sub_loading:
			run_sub_loading(next, opts)
		return
	enter_sub_now(next, opts)


static func update_sub_fade():
	return sub_loading


static func reset_sub():
	sub = null
	sub_loading = false
	sub_loading_run += 1.0
	Preload_.hide_loading()


static func set_dialogue_hook(fn):
	dialogue_hook = fn


static func render_dialogue():
	if not dialogue_current:
		Dom.hide_stage_radio_dialogue()
		return
	dialogue_chars = maxf(0.0, minf(dialogue_current.get("text").length(), Kit.i32(dialogue_chars)))
	Dom.show_stage_radio_dialogue(dialogue_current.get("speaker"), Kit.substr(dialogue_current.get("text"), 0.0, dialogue_chars), dialogue_chars < dialogue_current.get("text").length())


static func next_dialogue():
	dialogue_current = Kit.or_(dialogue_queue.pop_front(), null)
	dialogue_t = 0.0
	dialogue_chars = 0.0
	if dialogue_current:
		if dialogue_hook:
			dialogue_hook.call(dialogue_current.get("key"))
	else:
		Avatar.set_avatar_radio_pose(false)
	render_dialogue()


static func queue_dialogue(key, repeat = false):
	var line = STAGE6_DIALOGUE[key]
	if not line or not repeat and dialogue_seen.has(Kit.nk(key)):
		return false
	if not repeat:
		dialogue_seen[key] = true
	dialogue_queue.append(Kit.merge([{key = key}, line]))
	if not dialogue_current:
		next_dialogue()
	return true


static func update_dialogue(dt):
	if not dialogue_current:
		return
	var d = Cfg.data.campaign.dialogue
	dialogue_t += dt
	while dialogue_current:
		var sec = dialogue_current.get("text").length() / maxf(1.0, d.get("cps")) + maxf(0.0, d.get("holdSec"))
		if dialogue_t < sec:
			dialogue_chars = floorf(dialogue_t * maxf(1.0, d.get("cps")))
			render_dialogue()
			return
		dialogue_chars = dialogue_current.get("text").length()
		render_dialogue()
		dialogue_t -= sec
		next_dialogue()


static func reset_dialogue():
	dialogue_current = null
	dialogue_queue = []
	dialogue_seen = {}
	dialogue_t = 0.0
	dialogue_chars = 0.0
	Dom.hide_stage_radio_dialogue()


static func clear_dialogue_queue():
	dialogue_current = null
	dialogue_queue = []
	dialogue_t = 0.0
	dialogue_chars = 0.0
	Dom.hide_stage_radio_dialogue()
	Avatar.set_avatar_radio_pose(false)


static func dialogue_idle():
	return not dialogue_current and not dialogue_queue.size()


static func dialogue_current_line():
	return dialogue_current


static func dialogue_char_count():
	return dialogue_chars


static func count_encounter(name_):
	var n = 0.0
	for z in St.robots:
		if z.get("stage") == 6.0 and z.get("encounter") == name_:
			n += 1.0
	return n


static func spawn_one(cls, p, encounter, active = true):
	if active == null:
		active = true
	CampCommon.spawn_campaign_robot(p.x + Mth.rand(-2.5, 2.5), p.z + Mth.rand(-2.5, 2.5), 6.0, cls, active)
	var z = St.robots[St.robots.size() - 1]
	z.encounter = encounter
	return z


static func scaled_encounter(counts):
	var n = CampCommon.scale_spawn_counts([Kit.i32(counts.get("C")), Kit.i32(counts.get("B")), Kit.i32(counts.get("A"))], 6.0)
	return {C = n[0], B = n[1], A = n[2]}


static func spawn_encounter(points, name_, counts, active = true):
	if not points or not counts:
		return 0.0
	var want = scaled_encounter(counts)
	var k = 0.0
	for cls in ["C", "B", "A"]:
		var i = 0.0
		while i < maxf(0.0, Kit.i32(want[cls])):
			spawn_one(cls, points[fmod(k, Kit.len_of(points))], name_, active)
			i += 1.0
			k += 1.0
	return k


static func clear_stage_robots():
	for i in range(St.robots.size() - 1, -1, -1):
		if St.robots[i].get("stage") != 6.0:
			continue
		Robots.dispose_robot(St.robots[i])
		Rig.scene.remove(St.robots[i].get("mesh"))
		St.robots.remove_at(i)


static func circle_entry_t(x0, z0, x1, z1, cx, cz, r2):
	var dx = x1 - x0
	var dz = z1 - z0
	var fx = x0 - cx
	var fz = z0 - cz
	var a = dx * dx + dz * dz
	var c = fx * fx + fz * fz - r2
	if c < 0.0:
		return 0.0
	if a < 1.0e-9:
		return null
	var q = 2.0 * (fx * dx + fz * dz)
	var disc = q * q - 4.0 * a * c
	if disc <= 0.0:
		return null
	var t = (-q - sqrt(disc)) / (2.0 * a)
	return t if t >= 0.0 and t <= 1.0 else null


static func machine_bullet_hit(b, list, hit_radius, blocked_before_hit = null):
	var r2 = pow(maxf(1.0, hit_radius), 2.0)
	var bx = b.get("mesh").position.x
	var bz = b.get("mesh").position.z
	var hit = null
	var hit_t = INF
	for m in list:
		if not m.get("alive"):
			continue
		if Mth.seg_point_dist2(b.get("px"), 0.0, b.get("pz"), bx, 0.0, bz, m.x, 0.0, m.z) >= r2:
			continue
		var t = circle_entry_t(b.get("px"), b.get("pz"), bx, bz, m.x, m.z, r2)
		if t == null or t >= hit_t:
			continue
		var x = b.get("px") + (bx - b.get("px")) * t
		var z = b.get("pz") + (bz - b.get("pz")) * t
		if blocked_before_hit and blocked_before_hit.call(b, m, b.get("px"), b.get("pz"), x, z):
			continue
		hit = m
		hit_t = t
	if not hit:
		return false
	if b.get("explosive"):
		hit.hp -= b.get("damage") if b.get("damage") != null else Cfg.data.grenade.damage
	else:
		hit.hp -= (b.get("damage") if b.get("damage") != null else Cfg.data.weapons.bulletDamage) * Kit.or_(St.player.get("dmgMul"), 1.0)
		St.stats.hits += 1.0
		Fx.spawn_blood_burst(bx, 12.0 + Kit.rnd() * 6.0, bz, b.get("dir").x, b.get("dir").z, 2.0, 0.5, 1.4, 0xffb24a)
	hit.hitT = 1.0
	return true


static func machine_bullet_hits(list, hit_radius):
	for j in range(St.bullets.size() - 1, -1, -1):
		var b = St.bullets[j]
		if not machine_bullet_hit(b, list, hit_radius):
			continue
		if b.get("explosive"):
			Robots.queue_boom(b.get("mesh").position.x, b.get("mesh").position.y, b.get("mesh").position.z, b.get("explodeR"), false, 0.0, b.get("damage"), b.get("boomSfx"))
		Rig.scene.remove(b.get("mesh"))
		St.bullets.remove_at(j)


static func machine_wreck_fx(x, z):
	SpawnRig.spawn_machine_wreck_fx(x, z)
