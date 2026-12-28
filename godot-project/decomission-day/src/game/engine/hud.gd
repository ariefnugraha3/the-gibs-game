extends RefCounted

## Menyalin status pemain dari St ke HUD.

const AmmoPickups = preload("res://src/game/rules/entities/ammo_pickups.gd")
const Cvs = preload("res://src/game/engine/cvs.gd")
const Dom = preload("res://src/game/engine/dom.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Rig = preload("res://src/game/engine/rig.gd")
const SceneMan = preload("res://src/game/rules/core/scene_man.gd")
const St = preload("res://src/game/rules/core/st.gd")


static func update_ui():
	var h := Dom.hud
	if h == null:
		return
	var sc = SceneMan.active_scene
	var air: bool = sc != null and Kit.s(sc.hud_profile()) == "aircraft"
	h.sync_player(air)
	if air:
		var o = sc.aircraft_ordnance_status()
		h.set_bombs(int(maxf(0.0, Kit.or_(Kit.g(o, "bombs"), 0.0))), Kit.s(Kit.or_(Kit.g(o, "hint"), "SPACE / RMB")))
	if sc and sc.has_hook("hud_status"):
		h.set_objective(Kit.s(Kit.or_(sc.hud_status(), "")))


static func draw_radar():
	var h := Dom.hud
	if h == null or not Kit.truthy(St.player.hasRadar):
		return
	var marks: Array = []
	var plot := func(dx, dz, color, size, clamp_edge = false):
		marks.append([float(dx), float(dz), Cvs.css(color), float(size), Kit.truthy(clamp_edge)])
	if SceneMan.active_scene:
		SceneMan.active_scene.radar_landmarks(plot)
	var p := Rig.camera.position
	for z in St.robots:
		if z.mesh.visible:
			marks.append([z.mesh.position.x - p.x, z.mesh.position.z - p.z, Color("#ff4757"), 3.0, false])
	for d in St.drops:
		var c = "#2ecc71"
		match d.type:
			"ammo": c = Kit.or_(AmmoPickups.AMMO_KINDS.get(d.weapon), AmmoPickups.AMMO_KINDS.pistol).color
			"medkit": c = "#ff6b81"
			"loot": c = "#ffb03b"
		marks.append([d.mesh.position.x - p.x, d.mesh.position.z - p.z, Cvs.css(c), 2.5, false])
	h.set_radar(marks, Rig.camera.world_dir())
