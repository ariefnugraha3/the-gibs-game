extends RefCounted

## Modul aturan per stage dimuat saat diperlukan, dengan urutan penyalaan tetap.

const Fx = preload("res://src/game/engine/fx.gd")
const Ground = preload("res://src/game/engine/ground.gd")
const Lighting = preload("res://src/game/engine/lighting.gd")
const Occlusion = preload("res://src/game/engine/occlusion.gd")
const Rig = preload("res://src/game/engine/rig.gd")
const WorldReg = preload("res://src/game/engine/world_reg.gd")

const SCENES := {
	1: "res://src/game/rules/scenes/campaign/stages/stage1/stage1.gd",
	2: "res://src/game/rules/scenes/campaign/stages/stage2/stage2.gd",
	3: "res://src/game/rules/scenes/campaign/stages/stage3/stage3.gd",
	4: "res://src/game/rules/scenes/campaign/stages/stage4/stage4.gd",
	5: "res://src/game/rules/scenes/campaign/stages/stage5/stage5.gd",
	6: "res://src/game/rules/scenes/campaign/stages/stage6/stage6.gd",
	7: "res://src/game/rules/scenes/campaign/stages/stage7/stage7.gd",
	8: "res://src/game/rules/scenes/campaign/stages/stage8/stage8.gd",
	9: "res://src/game/rules/scenes/campaign/stages/stage9/stage9.gd",
	10: "res://src/game/rules/scenes/campaign/stages/stage10/stage10_flight.gd",
	11: "res://src/game/rules/scenes/campaign/stages/stage11/stage11.gd",
	12: "res://src/game/rules/scenes/campaign/stages/stage12/stage12.gd",
}
const GROUPS := {
	"core": [
		"res://src/game/rules/core/st.gd",
		"res://src/game/rules/core/scene_man.gd",
		"res://src/game/rules/entities/ammo_pickups.gd",
		"res://src/game/rules/entities/drops.gd",
		"res://src/game/rules/entities/gore.gd",
		"res://src/game/rules/entities/avatar.gd",
		"res://src/game/rules/core/death_cine.gd",
		"res://src/game/rules/core/time_scale.gd",
		"res://src/game/rules/entities/robots.gd",
		"res://src/game/rules/entities/barrels.gd",
		"res://src/game/rules/entities/crates.gd",
		"res://src/game/rules/entities/plr.gd",
		"res://src/game/rules/entities/grenades.gd",
		"res://src/game/rules/entities/weapons.gd",
		"res://src/game/rules/scenes/survival/shop.gd",
		"res://src/game/rules/scenes/campaign/utility/transition.gd",
		"res://src/game/rules/core/cheats.gd",
		"res://src/game/rules/core/game.gd",
		"res://src/game/rules/world/decor.gd",
	],
	"1": [
		"res://src/game/rules/scenes/campaign/utility/doors.gd",
		"res://src/game/rules/scenes/campaign/utility/hack_minigame.gd",
		"res://src/game/rules/scenes/campaign/utility/barricade.gd",
		"res://src/game/rules/scenes/campaign/utility/stairwell.gd",
		"res://src/game/rules/scenes/campaign/utility/lift.gd",
		"res://src/game/rules/scenes/campaign/utility/cityscape.gd",
		"res://src/game/rules/scenes/campaign/stages/stage1/stage1.gd",
	],
	"2": [
		"res://src/game/rules/scenes/campaign/utility/doors.gd",
		"res://src/game/rules/scenes/campaign/utility/barricade.gd",
		"res://src/game/rules/scenes/campaign/utility/stairwell.gd",
		"res://src/game/rules/scenes/campaign/utility/lift.gd",
		"res://src/game/rules/scenes/campaign/utility/cityscape.gd",
		"res://src/game/rules/scenes/campaign/utility/repair_minigame.gd",
		"res://src/game/rules/scenes/campaign/stages/stage2/stage2.gd",
	],
	"3": [
		"res://src/game/rules/scenes/campaign/utility/doors.gd",
		"res://src/game/rules/scenes/campaign/utility/hack_minigame.gd",
		"res://src/game/rules/scenes/campaign/utility/stairwell.gd",
		"res://src/game/rules/scenes/campaign/utility/lift.gd",
		"res://src/game/rules/scenes/campaign/utility/cityscape.gd",
		"res://src/game/rules/scenes/campaign/stages/stage3/stage3_machine_deploy.gd",
		"res://src/game/rules/scenes/campaign/stages/stage3/stage3.gd",
	],
	"4": [
		"res://src/game/rules/entities/helicopter.gd",
		"res://src/game/rules/scenes/campaign/utility/cityscape.gd",
		"res://src/game/rules/entities/tank.gd",
		"res://src/game/rules/entities/smash_building.gd",
		"res://src/game/rules/scenes/campaign/cutscenes/stage4/tank_boss_intro.gd",
		"res://src/game/rules/scenes/campaign/cutscenes/stage4/tank_boss_outro.gd",
		"res://src/game/rules/scenes/campaign/stages/stage4/stage4.gd",
	],
	"5": [
		"res://src/game/rules/entities/vehicle_wreck.gd",
		"res://src/game/rules/entities/enemy_pickup.gd",
		"res://src/game/rules/scenes/campaign/utility/doors.gd",
		"res://src/game/rules/scenes/campaign/utility/cityscape.gd",
		"res://src/game/rules/scenes/campaign/utility/repair_minigame.gd",
		"res://src/game/rules/scenes/campaign/stages/stage5/stage5_props.gd",
		"res://src/game/rules/scenes/campaign/stages/stage5/stage5_world.gd",
		"res://src/game/rules/scenes/campaign/stages/stage5/stage5_highway.gd",
		"res://src/game/rules/scenes/campaign/stages/stage5/stage5_loco.gd",
		"res://src/game/rules/scenes/campaign/stages/stage5/stage5_runtime.gd",
		"res://src/game/rules/scenes/campaign/utility/signal_trace_minigame.gd",
		"res://src/game/rules/scenes/campaign/cutscenes/stage5/finish.gd",
		"res://src/game/rules/scenes/campaign/stages/stage5/stage5_journey.gd",
		"res://src/game/rules/scenes/campaign/cutscenes/stage5/departure.gd",
		"res://src/game/rules/scenes/campaign/stages/stage5/stage5_station.gd",
		"res://src/game/rules/scenes/campaign/stages/stage5/stage5.gd",
	],
	"6": [
		"res://src/game/rules/scenes/campaign/utility/doors.gd",
		"res://src/game/rules/scenes/campaign/utility/cityscape.gd",
		"res://src/game/rules/scenes/campaign/utility/repair_minigame.gd",
		"res://src/game/rules/scenes/campaign/utility/signal_trace_minigame.gd",
		"res://src/game/rules/scenes/campaign/stages/stage6/stage6_world.gd",
		"res://src/game/rules/scenes/campaign/stages/stage6/stage6_hq_world.gd",
		"res://src/game/rules/scenes/campaign/stages/stage6/stage6_runtime.gd",
		"res://src/game/rules/scenes/campaign/stages/stage6/stage6_hq.gd",
		"res://src/game/rules/scenes/campaign/stages/stage6/stage6_arrival.gd",
		"res://src/game/rules/scenes/campaign/stages/stage6/stage6.gd",
	],
	"7": [
		"res://src/game/rules/entities/vehicle_wreck.gd",
		"res://src/game/rules/scenes/campaign/utility/cityscape.gd",
		"res://src/game/rules/entities/tank.gd",
		"res://src/game/rules/entities/tactical_vehicle.gd",
		"res://src/game/rules/scenes/campaign/stages/stage7/stage7_city.gd",
		"res://src/game/rules/scenes/campaign/stages/stage7/stage7.gd",
	],
	"8": [
		"res://src/game/rules/entities/vehicle_wreck.gd",
		"res://src/game/rules/entities/enemy_pickup.gd",
		"res://src/game/rules/entities/combat_gunship.gd",
		"res://src/game/rules/scenes/campaign/utility/cityscape.gd",
		"res://src/game/rules/entities/tactical_vehicle.gd",
		"res://src/game/rules/scenes/campaign/stages/stage8/stage8_barrel_dropper.gd",
		"res://src/game/rules/scenes/campaign/stages/stage8/stage8.gd",
	],
	"9": [
		"res://src/game/rules/scenes/campaign/utility/doors.gd",
		"res://src/game/rules/scenes/campaign/utility/barricade.gd",
		"res://src/game/rules/scenes/campaign/utility/cityscape.gd",
		"res://src/game/rules/scenes/campaign/stages/stage9/stage9_world.gd",
		"res://src/game/rules/scenes/campaign/stages/stage9/stage9_runtime.gd",
		"res://src/game/rules/scenes/campaign/stages/stage9/stage9_fuel_defense.gd",
		"res://src/game/rules/scenes/campaign/stages/stage9/stage9_runway.gd",
		"res://src/game/rules/scenes/campaign/stages/stage9/stage9_interior.gd",
		"res://src/game/rules/scenes/campaign/stages/stage9/stage9_front.gd",
		"res://src/game/rules/scenes/campaign/stages/stage9/stage9.gd",
	],
	"10": [
		"res://src/game/rules/scenes/campaign/utility/cityscape.gd",
		"res://src/game/rules/scenes/campaign/stages/stage10/stage10_flight_world.gd",
		"res://src/game/rules/scenes/campaign/stages/stage10/stage10_flight.gd",
	],
	"11": [
		"res://src/game/rules/entities/combat_gunship.gd",
		"res://src/game/rules/scenes/campaign/utility/hack_minigame.gd",
		"res://src/game/rules/scenes/campaign/utility/cityscape.gd",
		"res://src/game/rules/entities/tank.gd",
		"res://src/game/rules/entities/nusantara_warden.gd",
		"res://src/game/rules/scenes/campaign/stages/stage11/stage11_weapon_vehicles.gd",
		"res://src/game/rules/scenes/campaign/stages/stage11/stage11_forest_checkpoints.gd",
		"res://src/game/rules/scenes/campaign/stages/stage11/stage11_forest_mortar.gd",
		"res://src/game/rules/scenes/campaign/stages/stage11/stage11_forest_world.gd",
		"res://src/game/rules/scenes/campaign/stages/stage11/stage11_city_roads.gd",
		"res://src/game/rules/scenes/campaign/stages/stage11/stage11_city_blockades.gd",
		"res://src/game/rules/scenes/campaign/stages/stage11/stage11_surface_world.gd",
		"res://src/game/rules/scenes/campaign/stages/stage11/stage11_root_display.gd",
		"res://src/game/rules/scenes/campaign/stages/stage11/stage11_root_world.gd",
		"res://src/game/rules/scenes/campaign/stages/stage11/stage11_runtime.gd",
		"res://src/game/rules/scenes/campaign/stages/stage11/stage11_chapter_camera.gd",
		"res://src/game/rules/scenes/campaign/cutscenes/stage11/warden_reveal.gd",
		"res://src/game/rules/scenes/campaign/stages/stage11/stage11_root.gd",
		"res://src/game/rules/scenes/campaign/stages/stage11/stage11_surface.gd",
		"res://src/game/rules/scenes/campaign/stages/stage11/stage11_forest.gd",
		"res://src/game/rules/scenes/campaign/stages/stage11/stage11.gd",
	],
	"12": [
		"res://src/game/rules/scenes/campaign/utility/doors.gd",
		"res://src/game/rules/scenes/survival/survival_world.gd",
		"res://src/game/rules/scenes/campaign/stages/stage12/stage12_world.gd",
		"res://src/game/rules/scenes/campaign/utility/cityscape.gd",
		"res://src/game/rules/entities/tank.gd",
		"res://src/game/rules/scenes/campaign/stages/stage12/stage12_epilogue.gd",
		"res://src/game/rules/entities/mahapatih_combat_fx.gd",
		"res://src/game/rules/entities/mahapatih.gd",
		"res://src/game/rules/scenes/campaign/stages/stage12/stage12.gd",
	],
	"intro": [
		"res://src/game/rules/entities/helicopter.gd",
		"res://src/game/rules/scenes/campaign/cutscenes/intro_scene.gd",
	],
	"survival": [
		"res://src/game/rules/scenes/survival/survival_world.gd",
		"res://src/game/rules/scenes/survival/survival.gd",
		"res://src/game/rules/scenes/survival/cutscenes/monas_intro.gd",
	],
}

## Modul yang hanya dipakai satu stage, jadi boleh disetel ulang saat stage itu dilepas.
const OWN := {
	1: [
		"res://src/game/rules/scenes/campaign/stages/stage1/stage1.gd",
	],
	2: [
		"res://src/game/rules/scenes/campaign/stages/stage2/stage2.gd",
	],
	3: [
		"res://src/game/rules/scenes/campaign/stages/stage3/stage3_machine_deploy.gd",
		"res://src/game/rules/scenes/campaign/stages/stage3/stage3.gd",
	],
	4: [
		"res://src/game/rules/entities/helicopter.gd",
		"res://src/game/rules/entities/smash_building.gd",
		"res://src/game/rules/scenes/campaign/cutscenes/stage4/tank_boss_intro.gd",
		"res://src/game/rules/scenes/campaign/cutscenes/stage4/tank_boss_outro.gd",
		"res://src/game/rules/scenes/campaign/stages/stage4/stage4.gd",
	],
	5: [
		"res://src/game/rules/scenes/campaign/stages/stage5/stage5_props.gd",
		"res://src/game/rules/scenes/campaign/stages/stage5/stage5_world.gd",
		"res://src/game/rules/scenes/campaign/stages/stage5/stage5_highway.gd",
		"res://src/game/rules/scenes/campaign/stages/stage5/stage5_loco.gd",
		"res://src/game/rules/scenes/campaign/stages/stage5/stage5_runtime.gd",
		"res://src/game/rules/scenes/campaign/cutscenes/stage5/finish.gd",
		"res://src/game/rules/scenes/campaign/stages/stage5/stage5_journey.gd",
		"res://src/game/rules/scenes/campaign/cutscenes/stage5/departure.gd",
		"res://src/game/rules/scenes/campaign/stages/stage5/stage5_station.gd",
		"res://src/game/rules/scenes/campaign/stages/stage5/stage5.gd",
	],
	6: [
		"res://src/game/rules/scenes/campaign/stages/stage6/stage6_world.gd",
		"res://src/game/rules/scenes/campaign/stages/stage6/stage6_hq_world.gd",
		"res://src/game/rules/scenes/campaign/stages/stage6/stage6_runtime.gd",
		"res://src/game/rules/scenes/campaign/stages/stage6/stage6_hq.gd",
		"res://src/game/rules/scenes/campaign/stages/stage6/stage6_arrival.gd",
		"res://src/game/rules/scenes/campaign/stages/stage6/stage6.gd",
	],
	7: [
		"res://src/game/rules/scenes/campaign/stages/stage7/stage7_city.gd",
		"res://src/game/rules/scenes/campaign/stages/stage7/stage7.gd",
	],
	8: [
		"res://src/game/rules/scenes/campaign/stages/stage8/stage8_barrel_dropper.gd",
		"res://src/game/rules/scenes/campaign/stages/stage8/stage8.gd",
	],
	9: [
		"res://src/game/rules/scenes/campaign/stages/stage9/stage9_world.gd",
		"res://src/game/rules/scenes/campaign/stages/stage9/stage9_runtime.gd",
		"res://src/game/rules/scenes/campaign/stages/stage9/stage9_fuel_defense.gd",
		"res://src/game/rules/scenes/campaign/stages/stage9/stage9_runway.gd",
		"res://src/game/rules/scenes/campaign/stages/stage9/stage9_interior.gd",
		"res://src/game/rules/scenes/campaign/stages/stage9/stage9_front.gd",
		"res://src/game/rules/scenes/campaign/stages/stage9/stage9.gd",
	],
	10: [
		"res://src/game/rules/scenes/campaign/stages/stage10/stage10_flight_world.gd",
		"res://src/game/rules/scenes/campaign/stages/stage10/stage10_flight.gd",
	],
	11: [
		"res://src/game/rules/entities/nusantara_warden.gd",
		"res://src/game/rules/scenes/campaign/stages/stage11/stage11_weapon_vehicles.gd",
		"res://src/game/rules/scenes/campaign/stages/stage11/stage11_forest_checkpoints.gd",
		"res://src/game/rules/scenes/campaign/stages/stage11/stage11_forest_mortar.gd",
		"res://src/game/rules/scenes/campaign/stages/stage11/stage11_forest_world.gd",
		"res://src/game/rules/scenes/campaign/stages/stage11/stage11_city_roads.gd",
		"res://src/game/rules/scenes/campaign/stages/stage11/stage11_city_blockades.gd",
		"res://src/game/rules/scenes/campaign/stages/stage11/stage11_surface_world.gd",
		"res://src/game/rules/scenes/campaign/stages/stage11/stage11_root_display.gd",
		"res://src/game/rules/scenes/campaign/stages/stage11/stage11_root_world.gd",
		"res://src/game/rules/scenes/campaign/stages/stage11/stage11_runtime.gd",
		"res://src/game/rules/scenes/campaign/stages/stage11/stage11_chapter_camera.gd",
		"res://src/game/rules/scenes/campaign/cutscenes/stage11/warden_reveal.gd",
		"res://src/game/rules/scenes/campaign/stages/stage11/stage11_root.gd",
		"res://src/game/rules/scenes/campaign/stages/stage11/stage11_surface.gd",
		"res://src/game/rules/scenes/campaign/stages/stage11/stage11_forest.gd",
		"res://src/game/rules/scenes/campaign/stages/stage11/stage11.gd",
	],
	12: [
		"res://src/game/rules/scenes/survival/survival_world.gd",
		"res://src/game/rules/scenes/campaign/stages/stage12/stage12_world.gd",
		"res://src/game/rules/scenes/campaign/stages/stage12/stage12_epilogue.gd",
		"res://src/game/rules/entities/mahapatih_combat_fx.gd",
		"res://src/game/rules/entities/mahapatih.gd",
		"res://src/game/rules/scenes/campaign/stages/stage12/stage12.gd",
	],
}

static var _done := {}
static var _keep := 0
static var _now := 0


static func reset() -> void:
	_done = {}
	_keep = 0
	_now = 0


## Stage n mulai dimainkan. Semua stage dimulai di sekitar titik nol, jadi sisa stage
## sebelumnya dibersihkan dulu; dunianya dilepas pada awal frame berikutnya.
static func arrive(n: int) -> void:
	_keep = n
	if n == _now:
		return
	if _now != 0:
		var d := "res://src/game/rules/"
		var st: GDScript = load(d + "core/st.gd")
		var bots: GDScript = load(d + "entities/robots.gd")
		for z in st.robots:
			bots.dispose_robot(z)
			Rig.scene.remove(z.mesh)
		st.robots.clear()
		bots.reset_robots_fx()
		for a in [st.bullets, st.enemy_bullets, st.grenades, st.explosions, st.drops]:
			st.clear_array(a, Rig.scene)
		Fx.reset_blood_pool()
		Fx.reset_shell_casings()
		load(d + "entities/gore.gd").reset_gore()
		load(d + "entities/barrels.gd").reset_barrels()
		load(d + "entities/crates.gd").reset_crates()
		load(d + "entities/drops.gd").reset_loot_flights()
	_now = n


static func flush() -> void:
	if _keep == 0:
		return
	var n := _keep
	_keep = 0
	for k in OWN:
		if k == n or not OWN[k].any(func(p): return _done.has(p)):
			continue
		for key in ["campaign-%d" % k] + (["monas-park"] if k == 12 else []):
			Rig.scene.drop_box(key)
			for r in [Lighting, Occlusion, WorldReg, Ground]:
				r.drop(key)
		for p in OWN[k]:
			if _done.has(p):
				(load(p) as GDScript).call("_boot")
	var dec: GDScript = load("res://src/game/rules/world/decor.gd")
	dec.water_jets = dec.water_jets.filter(func(j): return is_instance_valid(j))
	dec.fire_sprites = dec.fire_sprites.filter(func(f): return is_instance_valid(f.sprite))
	for v in ["flame_light", "flame_glow"]:
		if not is_instance_valid(dec.get(v)):
			dec.set(v, null)


static func ensure(key: String) -> void:
	for p in GROUPS[key]:
		if not _done.has(p):
			_done[p] = true
			(load(p) as GDScript).call("_boot")


static func module(n: int) -> GDScript:
	ensure(str(n))
	return load(SCENES[n])


static func scene(n: int):
	return module(n).get("stage%d_scene" % n)


static func named(key: String, cls_path: String) -> GDScript:
	ensure(key)
	return load(cls_path)
