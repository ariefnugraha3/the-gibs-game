extends RefCounted

# port dari src/entities/bullets.js

const Fx = preload("res://src/game/engine/fx.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Rig = preload("res://src/game/engine/rig.gd")
const Robots = preload("res://src/game/rules/entities/robots.gd")
const SceneMan = preload("res://src/game/rules/core/scene_man.gd")
const St = preload("res://src/game/rules/core/st.gd")


static func update_bullets(step_):
	for i in range(St.bullets.size() - 1, -1, -1):
		var b = St.bullets[i]
		if b.get("ended"):
			if b.get("explosive"):
				Robots.queue_boom(b.get("mesh").position.x, b.get("mesh").position.y, b.get("mesh").position.z, b.get("explodeR"), false, 0.0, b.get("damage"), b.get("boomSfx"))
			elif Kit.truthy(b.get("fx")):
				Fx.spawn_bullet_floor_hit(b.get("mesh").position.x, b.get("mesh").position.z, b.get("mesh").position.y)
			Rig.scene.remove(b.get("mesh"))
			St.bullets.remove_at(i)
			continue
		if b.get("first"):
			b.first = false
		else:
			b.px = b.get("mesh").position.x
			b.py = b.get("mesh").position.y
			b.pz = b.get("mesh").position.z
		b.mesh.position = b.get("mesh").position + b.get("dir") * (b.get("speed") * step_)
		b.life -= step_
		if b.get("maxDist") != null:
			var dx = b.get("mesh").position.x - b.get("sx")
			var dz = b.get("mesh").position.z - b.get("sz")
			var d = Kit.hypot(dx, dz)
			if d >= b.get("maxDist", NAN):
				if d > 0.000001:
					var dh = Kit.or_(Kit.hypot(b.get("dir").x, b.get("dir").z), 1.0)
					b.mesh.position = b.get("mesh").position + b.get("dir") * (-(d - b.get("maxDist")) / dh)
				b.ended = true
				continue
		var hit_wall = SceneMan.active_scene.bullet_blocked(b)
		if b.get("life", NAN) <= 0.0 or hit_wall:
			if b.get("explosive") and hit_wall:
				Robots.queue_boom(b.get("mesh").position.x, b.get("mesh").position.y, b.get("mesh").position.z, b.get("explodeR"), false, 0.0, b.get("damage"), b.get("boomSfx"))
			Rig.scene.remove(b.get("mesh"))
			St.bullets.remove_at(i)
