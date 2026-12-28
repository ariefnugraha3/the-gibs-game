extends RefCounted

## Aturan ledakan dan efek; tampilannya dikerjakan FxPool.

const Barrels = preload("res://src/game/rules/entities/barrels.gd")
const Cfg = preload("res://src/game/engine/cfg.gd")
const Crates = preload("res://src/game/rules/entities/crates.gd")
const Drops = preload("res://src/game/rules/entities/drops.gd")
const FxPool = preload("res://src/game/engine/fx_pool.gd")
const Hud = preload("res://src/game/engine/hud.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Robots = preload("res://src/game/rules/entities/robots.gd")
const SceneMan = preload("res://src/game/rules/core/scene_man.gd")
const Sfx = preload("res://src/game/engine/sfx.gd")
const St = preload("res://src/game/rules/core/st.gd")

const COOLANT_HEX := 0x49e07c

static var pool: FxPool = null


static func init_effects(host: Node):
	pool = FxPool.new()
	pool.name = "Fx"
	host.add_child(pool)


static func scene_ground_y(x, z, feet_y = 0.0):
	if SceneMan.active_scene and SceneMan.active_scene.has_hook("ground_height"):
		return Kit.nn(SceneMan.active_scene.ground_height(x, z, feet_y), 0.0)
	return 0.0


static func explode_at(pos, radius = null, dmg = null, sfx = null):
	var gy = scene_ground_y(pos.x, pos.z, pos.y)
	var r = radius if radius != null else Cfg.data.grenade.killRadius + 3.5
	pool.spawn_explosion(pos, clampf(r * 0.62, 13.0, 27.0), gy)
	Sfx.play_sfx(sfx if sfx else Sfx.sfx_explode)
	for i in range(St.robots.size() - 1, -1, -1):
		if i >= St.robots.size():
			continue
		var z = St.robots[i]
		if z.get("invuln"):
			continue
		var zp: Vector3 = z.mesh.position
		if zp.distance_to(pos) < r:
			if SceneMan.active_scene and SceneMan.active_scene.blast_blocked(pos.x, pos.z, zp.x, zp.z, pos.y):
				continue
			var d = Cfg.data.campaign.bosses.giant.grenadeDamage if z.get("kind") == "boss" else (dmg if dmg != null else Cfg.data.grenade.damage)
			z.hp -= maxf(1.0, d - Kit.or_(z.get("armor"), 0.0))
			if z.hp > 0.0:
				continue
			Drops.spawn_drop(zp)
			Robots.kill_robot(i, {cause = "explosion", dirx = zp.x - pos.x, dirz = zp.z - pos.z})
	Barrels.detonate_barrels_in_radius(pos.x, pos.z, r)
	Crates.crate_blast_hits(pos.x, pos.z, r)
	Hud.update_ui()


static func spawn_ground_puff(x, z, color, scale_, y = 0.6):
	pool.puff(Vector3(x, y, z), Kit.hex(color), float(scale_))


static func spawn_bullet_floor_hit(x, z, y = 0.0):
	var gy = scene_ground_y(x, z, y)
	pool.spark(Vector3(x, gy + 0.6, z), Vector3.DOWN, Pal.BULLET_GOLD)
	pool.puff(Vector3(x, gy + 0.5, z), Color("#8f8579"), 5.0)


static func spawn_blood_burst(x, y, z, dirx, dirz, n, power = 1.0, spread = 2.1, color = COOLANT_HEX):
	var base := atan2(float(dirz), float(dirx))
	var c := Kit.hex(color)
	for i in Kit.count(n):
		var ang = base + (Kit.rnd() - 0.5) * spread
		var spd = (7.0 + Kit.rnd() * 24.0) * power
		pool.spray(Vector3(x + (Kit.rnd() - 0.5) * 3.0, y + (Kit.rnd() - 0.5) * 3.0, z + (Kit.rnd() - 0.5) * 3.0), Vector3(cos(ang) * spd, 5.0 + Kit.rnd() * 22.0 * power, sin(ang) * spd), c)


static func spawn_muzzle_flash(x, y, z, yaw = 0.0, scale_ = 4.0):
	pool.spawn_muzzle_flash(Vector3(x, y, z), Vector3(sin(yaw), 0.0, cos(yaw)), Pal.PLASMA_BLUE, clampf(scale_ / 7.0, 0.5, 1.6))


static func player_muzzle(at: Vector3, dir: Vector3, k := 1.0):
	pool.spawn_muzzle_flash(at, dir, Color("#ffe38a"), k)


static func spawn_shell_casing(x, y, z, dir_x, dir_z, power = 1.0):
	pool.spawn_casing(Vector3(x, y, z), Vector3(dir_x, 0.0, dir_z), power, scene_ground_y(x, z, y))


static func update_explosions(dt):
	pool.step(dt)


static func update_blood_pool(_dt): pass
static func reset_blood_pool(): pool.clear_all()
static func reset_muzzle_flashes(): pass
static func reset_shell_casings(): pass
