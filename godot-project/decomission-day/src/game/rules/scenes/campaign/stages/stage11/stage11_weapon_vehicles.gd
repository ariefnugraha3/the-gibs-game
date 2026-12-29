extends RefCounted

# port dari src/scenes/campaign/stages/stage11/weaponVehicles.js

const CampCommon = preload("res://src/game/rules/scenes/campaign/utility/camp_common.gd")
const Cfg = preload("res://src/game/engine/cfg.gd")
const CombatGunship = preload("res://src/game/rules/entities/combat_gunship.gd")
const Dom = preload("res://src/game/engine/dom.gd")
const Drops = preload("res://src/game/rules/entities/drops.gd")
const Fx = preload("res://src/game/engine/fx.gd")
const Geo = preload("res://src/game/engine/geo.gd")
const Grp = preload("res://src/game/engine/grp.gd")
const Hud = preload("res://src/game/engine/hud.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Msh = preload("res://src/game/engine/msh.gd")
const Mth = preload("res://src/game/rules/core/mth.gd")
const Mtl = preload("res://src/game/engine/mtl.gd")
const Palette = preload("res://src/game/engine/palette_.gd")
const Rig = preload("res://src/game/engine/rig.gd")
const Robots = preload("res://src/game/rules/entities/robots.gd")
const Sfx = preload("res://src/game/engine/sfx.gd")
const St = preload("res://src/game/rules/core/st.gd")
const Stage7RoadVehicles = preload("res://src/game/rules/scenes/campaign/stages/stage7/stage7_road_vehicles.gd")

const STAGE11_FOREST_VEHICLE_GROUP := "forest"
const STAGE11_CITY_VEHICLE_GROUP := "city"
const RIDER_ANCHOR := {x = -1.72, y = 1.48, z = 0.0}

static var STAGE11_DOUBLE_CABIN_METERS = null
static var pools_built = null
static var groups = null
static var rigs = null
static var mg_pool = null
static var missiles = null
static var mount_pos = null
static var muzzle_pos = null


static func _boot():
	STAGE11_DOUBLE_CABIN_METERS = Stage7RoadVehicles.STAGE7_ROAD_VEHICLE_SPECS.get("pickup")
	pools_built = false
	groups = {}
	rigs = []
	mg_pool = []
	missiles = []
	mount_pos = Vector3()
	muzzle_pos = Vector3()


static func group_state(group):
	var g = groups.get(Kit.nk(group))
	if not Kit.truthy(g):
		g = {
			root = null, shotsFired = 0.0, missilesFired = 0.0, completedBursts = 0.0, vehiclesCleared = 0.0,
			vehicleHits = 0.0,
		}
		groups[group] = g
	return g


static func group_rigs(group):
	return rigs.filter(func(r): return Kit.same(r.get("group"), group))


static func cfg():
	return Cfg.data.campaign.stage11.forestVehicles


static func mk(parent, geo, material, x, y, z, rx = 0.0, ry = 0.0, rz = 0.0):
	var m = Msh.new(geo, material)
	m.position = Vector3(x, y, z)
	m.rotation = Vector3(rx, ry, rz)
	m.cast_shadow = false
	m.receive_shadow = false
	parent.add(m)
	return m


static func build_vehicle_wreck_fx(parent, index):
	var w = cfg().get("wreck")
	var group = Grp.new()
	group.name = "stage11-vehicle-wreck-fx-%s" % [Kit.s(index + 1.0)]
	group.visible = false
	parent.add(group)
	var blast_offsets = [{x = 0.0, y = 8.0, z = 0.0}, {x = -10.0, y = 10.0, z = 5.0}, {x = 8.0, y = 6.0, z = -6.0}]
	var blasts = []
	for i in Kit.count(w.get("blastCount")):
		var holder = Grp.new()
		group.add(holder)
		holder.visible = false
		var o = blast_offsets[fmod(i, blast_offsets.size())]
		holder.position = Vector3(o.x, o.y, o.z)
		var core_mat = Mtl.basic({
			color = 0xffe1a3 if i == 2.0 else 0xff7a24, transparent = true, opacity = 0.0, depthWrite = false,
			toneMapped = false,
		})
		var ring_mat = Mtl.basic({
			color = Palette.PAL.amber, transparent = true, opacity = 0.0, side = Mtl.DOUBLE_SIDE,
			blending = Mtl.ADDITIVE, depthWrite = false, toneMapped = false,
		})
		var core = mk(holder, Geo.sphere(1.0, 9.0, 7.0), core_mat, 0.0, 0.0, 0.0)
		var ring = mk(holder, Geo.ring(0.45, 1.0, 22.0), ring_mat, 0.0, -o.y + 0.7, 0.0, -PI / 2.0)
		blasts.append({holder = holder, core = core, ring = ring, coreMat = core_mat, ringMat = ring_mat})
	var fires = []
	for i in Kit.count(w.get("fireCount")):
		var material = Mtl.basic({
			color = 0xffa52b if fmod(i, 2.0) else 0xff5a1f, transparent = true, opacity = 0.0,
			depthWrite = false, toneMapped = false,
		})
		var mesh = mk(group, Geo.sphere(1.0, 8.0, 6.0), material, (i - 1.0) * 7.0, 4.0 + fmod(i, 2.0) * 2.0, (1.0 if fmod(i, 2.0) else -1.0) * 3.5)
		mesh.visible = false
		fires.append({mesh = mesh, material = material, phase = i * 1.7})
	var smoke = []
	for i in Kit.count(w.get("smokeCount")):
		var material = Mtl.lambert({color = 0x353230 if fmod(i, 2.0) else 0x262524, transparent = true, opacity = 0.0, depthWrite = false})
		var mesh = mk(group, Geo.sphere(1.0, 7.0, 5.0), material, (fmod(i, 3.0) - 1.0) * 5.0, 6.0, (1.0 if fmod(i, 2.0) else -1.0) * 3.0)
		mesh.visible = false
		smoke.append({
			mesh = mesh, material = material, delay = i * 0.16, x = (fmod(i, 3.0) - 1.0) * 5.0,
			z = (1.0 if fmod(i, 2.0) else -1.0) * 3.0,
		})
	var sparks = []
	for i in Kit.count(w.get("sparkCount")):
		var material = Mtl.basic({color = Palette.PAL.amber if fmod(i, 3.0) else Palette.PAL.white, toneMapped = false})
		var mesh = mk(group, Geo.box(0.48, 0.38, 2.5 + fmod(i, 3.0)), material, 0.0, 8.0, 0.0)
		mesh.visible = false
		sparks.append({mesh = mesh, vx = 0.0, vy = 0.0, vz = 0.0, spin = 0.0})
	return {group = group, blasts = blasts, fires = fires, smoke = smoke, sparks = sparks}


static func build_vehicle_hit_fx(parent, index):
	var h = cfg().get("hitReaction")
	var group = Grp.new()
	group.name = "stage11-vehicle-hit-fx-%s" % [Kit.s(index + 1.0)]
	group.visible = false
	parent.add(group)
	var flash_mat = Mtl.basic({color = Palette.PAL.white, transparent = true, opacity = 0.0, depthWrite = false, toneMapped = false})
	var ring_mat = Mtl.basic({
		color = Palette.PAL.amber, transparent = true, opacity = 0.0, side = Mtl.DOUBLE_SIDE,
		blending = Mtl.ADDITIVE, depthWrite = false, toneMapped = false,
	})
	var flash = mk(group, Geo.sphere(1.0, 8.0, 6.0), flash_mat, 0.0, 0.0, 0.0)
	var ring = mk(group, Geo.ring(0.45, 1.0, 18.0), ring_mat, 0.0, 0.0, 0.0, -PI / 2.0)
	var sparks = []
	for i in Kit.count(h.get("sparkCount")):
		var material = Mtl.basic({color = Palette.PAL.amber if fmod(i, 3.0) else Palette.PAL.white, toneMapped = false})
		var mesh = mk(group, Geo.box(0.34, 0.28, 1.5 + fmod(i, 2.0)), material, 0.0, 0.0, 0.0)
		mesh.visible = false
		sparks.append({mesh = mesh, vx = 0.0, vy = 0.0, vz = 0.0, spin = 0.0})
	var hp_bar = Grp.new()
	group.add(hp_bar)
	hp_bar.visible = false
	var hp_back = mk(hp_bar, Geo.box(1.0, 0.22, 1.05), Mtl.basic({color = Palette.PAL.ink}), 0.0, 0.0, 0.0)
	var hp_fill = mk(hp_bar, Geo.box(1.0, 0.28, 0.72), Mtl.basic({color = Palette.PAL.hazard}), 0.0, 0.08, 0.0)
	return {
		group = group, flash = flash, ring = ring, flashMat = flash_mat, ringMat = ring_mat, sparks = sparks,
		hpBar = hp_bar, hpBack = hp_back, hpFill = hp_fill,
	}


static func reset_vehicle_hit_reaction(rig):
	rig.hitAge = 0.0
	rig.hitHudT = rig.get("hitAge")
	rig.hitT = rig.get("hitHudT")
	rig.hitDirLocalZ = 0.0
	rig.hitDirLocalX = rig.get("hitDirLocalZ")
	rig.lastHitDamage = 0.0
	var fx = rig.get("hitFx")
	fx.group.visible = false
	fx.ringMat.opacity = 0.0
	fx.flashMat.opacity = fx.get("ringMat").get("opacity")
	fx.ring.visible = false
	fx.flash.visible = fx.get("ring").visible
	fx.hpBar.visible = false
	for s in fx.get("sparks"):
		s.mesh.visible = false
		s.spin = 0.0
		s.vz = s.get("spin")
		s.vy = s.get("vz")
		s.vx = s.get("vy")


static func start_vehicle_hit_reaction(rig, hit_x, hit_y, hit_z, dir_x, dir_z, damage):
	var h = cfg().get("hitReaction")
	var p = rig.get("pickup")
	var fx = rig.get("hitFx")
	rig.hitT = h.get("durationSec")
	rig.hitHudT = h.get("hpBarSec")
	rig.hitAge = 0.0
	rig.lastHitDamage = damage
	var yaw = p.get("group").rotation.y
	var cy = cos(yaw)
	var sy = sin(yaw)
	rig.hitDirLocalX = dir_x * cy - dir_z * sy
	rig.hitDirLocalZ = dir_x * sy + dir_z * cy
	fx.group.visible = true
	fx.flash.position = Vector3(hit_x, hit_y, hit_z)
	fx.flash.visible = true
	fx.ring.position = Vector3(hit_x, h.get("ringHeightUnits"), hit_z)
	fx.ring.visible = true
	fx.flash.scale = Vector3.ONE * (h.get("flashScale") * 0.45)
	fx.ring.scale = Vector3.ONE * (h.get("ringScale") * 0.45)
	fx.flashMat.opacity = 1.0
	fx.ringMat.opacity = 0.9
	var hp_frac = clampf(rig.get("rider").get("hp") / maxf(1.0, rig.get("rider").get("maxHp")), 0.0, 1.0) if rider_alive(rig) else 0.0
	fx.hpBar.visible = rider_alive(rig)
	fx.hpBar.position = Vector3(p.get("group").position.x, STAGE11_DOUBLE_CABIN_METERS.get("height") * Cfg.CAMP_M + h.get("hpBarLiftUnits"), p.get("group").position.z)
	fx.hpBack.scale = Vector3(h.get("hpBarWidthUnits"), 1.0, 1.0)
	fx.hpFill.scale = Vector3(h.get("hpBarWidthUnits") * hp_frac, 1.0, 1.0)
	fx.hpFill.position.x = -h.get("hpBarWidthUnits") * (1.0 - hp_frac) * 0.5
	var base_angle = atan2(dir_z, dir_x) + PI
	for i in Kit.len_of(fx.get("sparks")):
		var s = fx.get("sparks")[i]
		var a = base_angle + (i - (Kit.len_of(fx.get("sparks")) - 1.0) * 0.5) * h.get("sparkSpreadRad") / maxf(1.0, Kit.len_of(fx.get("sparks")) - 1.0)
		var speed = h.get("sparkSpeed") * (0.76 + fmod(i, 3.0) * 0.12)
		s.mesh.position = Vector3(hit_x, hit_y, hit_z)
		s.mesh.rotation = Vector3(0.0, -a, a * 0.3)
		s.mesh.visible = true
		s.vx = cos(a) * speed
		s.vz = sin(a) * speed
		s.vy = speed * (0.42 + fmod(i, 2.0) * 0.16)
		s.spin = (-1.0 if fmod(i, 2.0) else 1.0) * (8.0 + i * 0.5)


static func update_vehicle_hit_reaction(rig, dt):
	var h = cfg().get("hitReaction")
	var p = rig.get("pickup")
	var fx = rig.get("hitFx")
	rig.hitT = maxf(0.0, rig.get("hitT") - dt)
	rig.hitHudT = maxf(0.0, rig.get("hitHudT") - dt)
	rig.hitAge = minf(h.get("durationSec"), rig.get("hitAge") + dt)
	if rig.get("hitT", NAN) > 0.0:
		var q = clampf(rig.get("hitAge") / maxf(0.01, h.get("durationSec")), 0.0, 1.0)
		var fade = 1.0 - q
		var kick = sin(q * PI) * fade
		p.group.position.y = kick * h.get("bodyLiftUnits")
		p.group.rotation.x = -rig.get("hitDirLocalZ") * h.get("recoilTiltRad") * kick
		p.group.rotation.z = rig.get("hitDirLocalX") * h.get("recoilTiltRad") * kick
		fx.flash.scale = Vector3.ONE * (h.get("flashScale") * (0.45 + q * 1.15))
		fx.ring.scale = Vector3.ONE * (h.get("ringScale") * (0.45 + q * 1.7))
		fx.flashMat.opacity = fade
		fx.ringMat.opacity = fade * 0.86
		for s in fx.get("sparks"):
			if s.get("mesh").visible:
				s.mesh.position.x += s.get("vx") * dt
				s.mesh.position.y += s.get("vy") * dt
				s.mesh.position.z += s.get("vz") * dt
				s.vy -= h.get("sparkGravity") * dt
				s.mesh.rotation.x += s.get("spin") * dt
				s.mesh.rotation.z += s.get("spin") * 0.7 * dt
				if q >= 0.86 or s.get("mesh").position.y < 0.2:
					s.mesh.visible = false
	else:
		fx.ring.visible = false
		fx.flash.visible = fx.get("ring").visible
		fx.ringMat.opacity = 0.0
		fx.flashMat.opacity = fx.get("ringMat").get("opacity")
		for s in fx.get("sparks"):
			s.mesh.visible = false
		p.group.position.y = 0.0
		p.group.rotation.x = 0.0
		p.group.rotation.z = 0.0
	var show_hp = (rider_alive(rig) if rig.get("hitHudT", NAN) > 0.0 and rig.get("active") else null)
	fx.hpBar.visible = Kit.truthy(show_hp)
	if show_hp:
		var hp_frac = clampf(rig.get("rider").get("hp") / maxf(1.0, rig.get("rider").get("maxHp")), 0.0, 1.0)
		fx.hpBar.position = Vector3(p.get("group").position.x, STAGE11_DOUBLE_CABIN_METERS.get("height") * Cfg.CAMP_M + h.get("hpBarLiftUnits"), p.get("group").position.z)
		fx.hpBack.scale = Vector3(h.get("hpBarWidthUnits"), 1.0, 1.0)
		fx.hpFill.scale = Vector3(h.get("hpBarWidthUnits") * hp_frac, 1.0, 1.0)
		fx.hpFill.position.x = -h.get("hpBarWidthUnits") * (1.0 - hp_frac) * 0.5
	fx.group.visible = rig.get("hitT", NAN) > 0.0 or show_hp


static func char_hex(hex):
	var r = Kit.band(Kit.shr(hex, 16.0), 255.0)
	var g = Kit.band(Kit.shr(hex, 8.0), 255.0)
	var b = Kit.band(hex, 255.0)
	return Kit.bor(Kit.bor(Kit.shl(Kit.i32(maxf(13.0, r * 0.24)), 16.0), Kit.shl(Kit.i32(maxf(12.0, g * 0.22)), 8.0)), Kit.i32(maxf(10.0, b * 0.2)))


static func capture_wreck_state(pickup, weapon):
	var _fn1 = func(o, i):
		return {
			o = o, role = o.user_data.get("stage7WreckLoose"), index = i, px = o.position.x, py = o.position.y,
			pz = o.position.z, rx = o.rotation.x, ry = o.rotation.y, rz = o.rotation.z, vx = 0.0, vy = 0.0,
			vz = 0.0, vrx = 0.0, vry = 0.0, vrz = 0.0, landed = false,
		}
	var breakaways = Kit.map_i(pickup.get("group").get_children().filter(func(o): return o.user_data.get("stage7WreckLoose")), _fn1)
	breakaways.append({
		o = weapon.get("turret"), role = "weapon-turret", index = breakaways.size(),
		px = weapon.get("turret").position.x, py = weapon.get("turret").position.y,
		pz = weapon.get("turret").position.z, rx = weapon.get("turret").rotation.x,
		ry = weapon.get("turret").rotation.y, rz = weapon.get("turret").rotation.z, vx = 0.0, vy = 0.0,
		vz = 0.0, vrx = 0.0, vry = 0.0, vrz = 0.0, landed = false,
	})
	var materials = []
	var seen = {}
	var _fn2 = func(o):
		var list = o.get("material") if o.get("material") is Array else [o.get("material")]
		for m in list:
			if m and Kit.g(m, "color") != null and not seen.has(Kit.nk(m)):
				seen[m] = true
				materials.append({
					m = m, color = Kit.get_hex(m.get("color")),
					emissive = Kit.get_hex(m.get("emissive")) if Kit.g(m, "emissive") != null else null,
					emissiveIntensity = m.get("emissiveIntensity"),
				})
	pickup.get("group").traverse(_fn2)
	return {breakaways = breakaways, materials = materials}


static func reset_vehicle_wreck(rig):
	rig.destroying = false
	rig.destructionT = 0.0
	rig.blastStage = 0.0
	rig.charred = false
	for p in rig.get("breakaways"):
		p.o.position = Vector3(p.get("px"), p.get("py"), p.get("pz"))
		p.o.rotation = Vector3(p.get("rx"), p.get("ry"), p.get("rz"))
		p.vrz = 0.0
		p.vry = p.get("vrz")
		p.vrx = p.get("vry")
		p.vz = p.get("vrx")
		p.vy = p.get("vz")
		p.vx = p.get("vy")
		p.landed = false
		p.o.visible = true
	for x in rig.get("wreckMaterials"):
		x.m.color = Kit.hex(x.get("color"))
		if Kit.g(x, "emissive") != null and Kit.g(x.get("m"), "emissive") != null:
			x.m.emissive = Kit.hex(x.get("emissive"))
		x.m.emissiveIntensity = x.get("emissiveIntensity")
	var fx = rig.get("wreckFx")
	fx.group.visible = false
	for b in fx.get("blasts"):
		b.holder.visible = false
		b.ringMat.opacity = 0.0
		b.coreMat.opacity = b.get("ringMat").get("opacity")
	for f in fx.get("fires"):
		f.mesh.visible = false
		f.material.opacity = 0.0
	for s in fx.get("smoke"):
		s.mesh.visible = false
		s.material.opacity = 0.0
	for s in fx.get("sparks"):
		s.mesh.visible = false


static func start_vehicle_wreck(rig):
	var w = cfg().get("wreck")
	var p = rig.get("pickup")
	reset_vehicle_hit_reaction(rig)
	rig.cleared = true
	rig.active = false
	rig.engaged = false
	rig.inView = false
	rig.destroying = true
	rig.destructionT = 0.0
	rig.blastStage = 1.0
	rig.charred = true
	rig.weapon.flashMat.opacity = 0.0
	group_state(rig.group).vehiclesCleared += 1.0
	p.passengers = []
	for x in rig.get("wreckMaterials"):
		x.m.color = Kit.hex(char_hex(x.get("color")))
		if Kit.g(x.get("m"), "emissive") != null:
			x.m.emissive = Kit.hex(0x100906)
		x.m.emissiveIntensity = 0.0
	for part in rig.get("breakaways"):
		var a = (part.get("index") + 1.0) * 2.399963 + rig.get("id") * 0.61
		var f = w.get("partForce") * (0.78 + fmod(part.get("index"), 4.0) * 0.11)
		part.vx = cos(a) * f
		part.vz = sin(a) * f
		part.vy = w.get("partLift") * (0.82 + fmod(part.get("index"), 3.0) * 0.16)
		part.vrx = 2.6 + fmod(part.get("index"), 3.0) * 0.9
		part.vry = (-1.0 if fmod(part.get("index"), 2.0) else 1.0) * (2.2 + part.get("index") * 0.18)
		part.vrz = (fmod(part.get("index"), 3.0) - 1.0) * 2.8
		part.landed = false
	var fx = rig.get("wreckFx")
	fx.group.position = Vector3(p.get("group").position.x, 0.0, p.get("group").position.z)
	fx.group.rotation.y = p.get("group").rotation.y
	fx.group.visible = true
	for i in Kit.len_of(fx.get("sparks")):
		var s = fx.get("sparks")[i]
		var a = i * 2.399963 + rig.get("id") * 0.43
		var speed = w.get("sparkSpeed") * (0.7 + fmod(i, 4.0) * 0.12)
		s.mesh.position = Vector3(0.0, 8.0, 0.0)
		s.mesh.rotation = Vector3(0.0, a, a * 0.35)
		s.mesh.visible = true
		s.vx = cos(a) * speed
		s.vz = sin(a) * speed
		s.vy = speed * (0.65 + fmod(i, 3.0) * 0.16)
		s.spin = (-1.0 if fmod(i, 2.0) else 1.0) * (7.0 + i * 0.3)
	Rig.add_cam_shake(w.get("cameraShake"))
	Sfx.play_sfx(Sfx.sfx_tank_explode, 0.72)


static func update_vehicle_wreck(rig, dt):
	var w = cfg().get("wreck")
	var p = rig.get("pickup")
	var fx = rig.get("wreckFx")
	rig.destructionT = minf(w.get("durationSec"), rig.get("destructionT") + dt)
	p.wreckT = rig.get("destructionT")
	var t = rig.get("destructionT")
	if rig.get("blastStage", NAN) < 2.0 and t >= w.get("secondaryBlastSec", NAN):
		rig.blastStage = 2.0
		Rig.add_cam_shake(w.get("secondaryShake"))
		Sfx.play_sfx(Sfx.sfx_tank_explode, 0.48)
	if rig.get("blastStage", NAN) < 3.0 and t >= w.get("finalBlastSec", NAN):
		rig.blastStage = 3.0
		Rig.add_cam_shake(w.get("secondaryShake") * 0.8)
		Sfx.play_sfx(Sfx.sfx_tank_explode, 0.4)
	var starts = [0.0, w.get("secondaryBlastSec"), w.get("finalBlastSec")]
	for i in fx.get("blasts").size():
		var b = fx.get("blasts")[i]
		var age = t - starts[fmod(i, starts.size())]
		var live = age >= 0.0 and age < w.get("blastLifeSec", NAN)
		b.holder.visible = Kit.truthy(live)
		if not live:
			continue
		var q = float(age) / w.get("blastLifeSec")
		var scale_ = Kit.or_(Kit.at(w.get("blastScales"), i), Kit.at(w.get("blastScales"), 0.0))
		b.core.scale = Vector3.ONE * (scale_ * (0.28 + q * 0.9))
		b.ring.scale = Vector3.ONE * (scale_ * (0.6 + q * 2.6))
		b.coreMat.opacity = (1.0 - q) * 0.95
		b.ringMat.opacity = (1.0 - q) * 0.82
	var fire_age = t - w.get("fireStartSec")
	var fade = maxf(0.0, minf(1.0, (w.get("durationSec") - t) / 1.1))
	for i in Kit.len_of(fx.get("fires")):
		var f = fx.get("fires")[i]
		f.mesh.visible = fire_age >= 0.0
		if not f.get("mesh").visible:
			continue
		var pulse = 0.88 + sin(t * 13.0 + f.get("phase")) * 0.18
		f.mesh.scale = Vector3(5.2 * pulse, 8.6 * pulse, 5.2 * pulse)
		f.mesh.position.y = 4.0 + sin(t * 9.0 + f.get("phase")) * 1.2
		f.material.opacity = 0.82 * fade
	for s in fx.get("smoke"):
		var age = fire_age - s.get("delay")
		s.mesh.visible = age >= 0.0
		if not s.get("mesh").visible:
			continue
		s.mesh.position = Vector3(s.x + sin(age * 1.7 + s.get("delay")) * 2.0, 7.0 + age * w.get("smokeRisePerSec"), s.z + cos(age * 1.3) * 1.5)
		var scale_ = 5.5 + age * 3.2
		s.mesh.scale = Vector3(scale_ * 1.15, scale_, scale_ * 0.9)
		s.material.opacity = minf(0.68, age * 1.8) * fade
	for s in fx.get("sparks"):
		if s.get("mesh").visible:
			s.mesh.position.x += s.get("vx") * dt
			s.mesh.position.y += s.get("vy") * dt
			s.mesh.position.z += s.get("vz") * dt
			s.vy -= w.get("sparkGravity") * dt
			s.mesh.rotation.x += s.get("spin") * dt
			s.mesh.rotation.z += s.get("spin") * 0.7 * dt
			if t > 1.25 or s.get("mesh").position.y < 0.3:
				s.mesh.visible = false
	for part in rig.get("breakaways"):
		if not part.get("landed"):
			part.o.position.x += part.get("vx") * dt
			part.o.position.y += part.get("vy") * dt
			part.o.position.z += part.get("vz") * dt
			part.vy -= w.get("partGravity") * dt
			part.o.rotation.x += part.get("vrx") * dt
			part.o.rotation.y += part.get("vry") * dt
			part.o.rotation.z += part.get("vrz") * dt
			if part.get("o").position.y > w.get("partFloor", NAN):
				continue
			part.o.position.y = w.get("partFloor")
			part.vy = absf(part.get("vy")) * w.get("partBounce")
			var drag = maxf(0.0, 1.0 - dt * w.get("partDragPerSec"))
			part.vx *= drag
			part.vz *= drag
			part.vrx *= drag
			part.vry *= drag
			part.vrz *= drag
			if absf(part.get("vy")) < 0.45:
				part.vy = 0.0
				part.landed = true
	var hop_k = minf(1.0, t / maxf(0.05, w.get("bodyHopSec")))
	var hop = sin(hop_k * PI) * w.get("bodyHopUnits")
	var settle = 1.0 - exp(-maxf(0.0, t - w.get("bodyHopSec")) * w.get("settlePerSec"))
	p.group.position.y = hop - settle * w.get("sinkUnits")
	var pose = 1.0 - exp(-t * w.get("tiltResponsePerSec"))
	p.group.rotation.x = w.get("tiltX") * pose
	p.group.rotation.z = (1.0 if fmod(rig.get("id"), 2.0) else -1.0) * w.get("tiltZ") * pose
	if t < w.get("durationSec", NAN):
		return
	rig.destroying = false
	fx.group.visible = false
	for b in fx.get("blasts"):
		b.holder.visible = false
	for f in fx.get("fires"):
		f.mesh.visible = false
		f.material.opacity = 0.0
	for s in fx.get("smoke"):
		s.mesh.visible = false
		s.material.opacity = 0.0
	for s in fx.get("sparks"):
		s.mesh.visible = false
	p.group.position.y = -w.get("sinkUnits")
	p.group.rotation.x = w.get("tiltX")
	p.group.rotation.z = (1.0 if fmod(rig.get("id"), 2.0) else -1.0) * w.get("tiltZ")


static func add_double_cab_and_weapon(g, type, index, body_color):
	var m = {
		armor = Mtl.lambert({color = body_color}), dark = Mtl.lambert({color = Palette.PAL.ink}),
		steel = Mtl.lambert({color = Palette.PAL.steel}),
		glass = Mtl.lambert({color = Palette.PAL.screenBg, emissive = Palette.PAL.techDim, emissiveIntensity = 0.08}),
	}
	mk(g, Geo.box(1.15, 0.88, 1.98), m.get("armor"), -0.12, 1.68, 0.0)
	mk(g, Geo.box(1.34, 0.12, 2.08), m.get("dark"), -0.08, 2.18, 0.0)
	for side in [-1.0, 1.0]:
		mk(g, Geo.box(0.68, 0.42, 0.055), m.get("glass"), -0.1, 1.78, side * 1.01)
	var turret = Grp.new()
	turret.position = Vector3(-1.42, 1.88, 0.0)
	g.add(turret)
	var weapon_dark = Mtl.lambert({color = Palette.PAL.ink})
	var weapon_steel = Mtl.lambert({color = Palette.PAL.steel})
	var hazard = Mtl.lambert({color = Palette.PAL.hazard, emissive = Palette.PAL.hazard, emissiveIntensity = Palette.EMISSIVE_MAX * 0.42})
	mk(turret, Geo.cylinder(0.52, 0.68, 0.28, 10.0), weapon_dark, 0.0, 0.0, 0.0)
	var muzzle_offsets = null
	if type == "machineGun":
		mk(turret, Geo.box(1.15, 0.78, 1.15), weapon_steel, 0.15, 0.34, 0.0)
		for z in [-0.22, 0.22]:
			mk(turret, Geo.cylinder(0.1, 0.1, 2.35, 7.0), weapon_dark, 1.45, 0.38, z, 0.0, 0.0, PI / 2.0)
		mk(turret, Geo.box(0.18, 0.92, 1.42), hazard, -0.52, 0.42, 0.0)
		muzzle_offsets = [{x = 2.65, y = 0.38, z = -0.22}, {x = 2.65, y = 0.38, z = 0.22}]
	else:
		mk(turret, Geo.box(1.7, 0.66, 1.65), weapon_dark, 0.15, 0.36, 0.0)
		for z in [-0.46, 0.46]:
			mk(turret, Geo.cylinder(0.24, 0.24, 1.85, 8.0), weapon_steel, 1.05, 0.38, z, 0.0, 0.0, PI / 2.0)
			mk(turret, Geo.cone(0.24, 0.68, 7.0), hazard, 2.3, 0.38, z, 0.0, 0.0, -PI / 2.0)
		muzzle_offsets = [{x = 2.58, y = 0.38, z = -0.46}, {x = 2.58, y = 0.38, z = 0.46}]
	var flash_mat = Mtl.basic({color = Palette.PAL.amber, transparent = true, opacity = 0.0, depthWrite = false, toneMapped = false})
	var flash = mk(turret, Geo.sphere(0.42, 7.0, 5.0), flash_mat, 2.65 if type == "machineGun" else 2.58, 0.38, 0.0)
	flash.visible = true
	return {turret = turret, muzzleOffsets = muzzle_offsets, flash = flash, flashMat = flash_mat, index = index}


static func muzzle_world(rig, local, out):
	var p = rig.get("pickup")
	var turret = rig.get("weapon").get("turret")
	var tc = cos(turret.rotation.y)
	var ts = sin(turret.rotation.y)
	var tx = turret.position.x + local.x * tc + local.z * ts
	var tz = turret.position.z - local.x * ts + local.z * tc
	var lx = tx * p.get("scaleX")
	var ly = (turret.position.y + local.y) * p.get("scaleY")
	var lz = tz * p.get("scaleZ")
	var yaw = p.get("group").rotation.y
	var cy = cos(yaw)
	var sy = sin(yaw)
	out = Vector3(p.get("group").position.x + lx * cy + lz * sy, p.get("group").position.y + ly, p.get("group").position.z - lx * sy + lz * cy)
	return out


static func rider_world(rig, out):
	var p = rig.get("pickup")
	var o = RIDER_ANCHOR
	var yaw = p.get("group").rotation.y
	var lx = o.x * Cfg.CAMP_M
	var lz = o.z * Cfg.CAMP_M
	var cy = cos(yaw)
	var sy = sin(yaw)
	out = Vector3(p.get("group").position.x + lx * cy + lz * sy, p.get("group").position.y + o.y * Cfg.CAMP_M, p.get("group").position.z - lx * sy + lz * cy)
	return out


static func update_pickup_visual(rig, dt):
	var p = rig.get("pickup")
	p.group.visible = true
	if rig.get("destroying"):
		update_vehicle_wreck(rig, dt)
		return
	if not rig.get("cleared"):
		p.wreckT = 0.0
		update_vehicle_hit_reaction(rig, dt)


static func desired_yaw(rig):
	var dx = Rig.camera.position.x - rig.get("pickup").get("group").position.x
	var dz = Rig.camera.position.z - rig.get("pickup").get("group").position.z
	return atan2(-dz, dx) - rig.get("pickup").get("group").rotation.y


static func wrap_angle(a):
	while a > PI:
		a -= PI * 2.0
	while a < -PI:
		a += PI * 2.0
	return a


static func rider_alive(rig):
	return not (not rig.get("rider")) and Kit.includes(St.robots, rig.get("rider"))


static func segment_aabb_t(x0, z0, x1, z1, half_x, half_z):
	var enter = 0.0
	var exit = 1.0
	var dx = x1 - x0
	var dz = z1 - z0
	if absf(dx) < 1.0e-9:
		if x0 < -half_x or x0 > half_x:
			return null
	else:
		var a = float(-half_x - x0) / dx
		var b = float(half_x - x0) / dx
		if a > b:
			var swap = a
			a = b
			b = swap
		enter = maxf(enter, a)
		exit = minf(exit, b)
		if enter > exit:
			return null
	if absf(dz) < 1.0e-9:
		if z0 < -half_z or z0 > half_z:
			return null
	else:
		var a = float(-half_z - z0) / dz
		var b = float(half_z - z0) / dz
		if a > b:
			var swap = a
			a = b
			b = swap
		enter = maxf(enter, a)
		exit = minf(exit, b)
		if enter > exit:
			return null
	return enter


static func vehicle_segment_hit_t(rig, x0, z0, x1, z1):
	var yaw = rig.get("pickup").get("group").rotation.y
	var cy = cos(yaw)
	var sy = sin(yaw)
	var adx = x0 - rig.get("pickup").get("group").position.x
	var adz = z0 - rig.get("pickup").get("group").position.z
	var bdx = x1 - rig.get("pickup").get("group").position.x
	var bdz = z1 - rig.get("pickup").get("group").position.z
	var ax = adx * cy - adz * sy
	var az = adx * sy + adz * cy
	var bx = bdx * cy - bdz * sy
	var bz = bdx * sy + bdz * cy
	var dims = rig.get("pickup").get("dimensionsMeters")
	return segment_aabb_t(ax, az, bx, bz, Kit.len_of(dims) * Cfg.CAMP_M * 0.5, dims.get("width") * Cfg.CAMP_M * 0.5)


static func stage11_weapon_vehicle_bullet_hit(group, b):
	if not b or b.get("damage") == null or not Kit.g(b.get("mesh"), "position") != null:
		return false
	var x0 = b.get("px") if Kit.finite(b.get("px")) else b.get("mesh").position.x
	var z0 = b.get("pz") if Kit.finite(b.get("pz")) else b.get("mesh").position.z
	var x1 = b.get("mesh").position.x
	var z1 = b.get("mesh").position.z
	var best = null
	var best_t = INF
	for rig in group_rigs(group):
		if not rig.get("active") or rig.get("cleared") or not rider_alive(rig):
			continue
		var t = vehicle_segment_hit_t(rig, x0, z0, x1, z1)
		if t != null and t < best_t:
			best = rig
			best_t = t
	if not best:
		return false
	var end_y = b.get("mesh").position.y if Kit.finite(b.get("mesh").position.y) else 0.0
	var start_y = b.get("py") if Kit.finite(b.get("py")) else end_y
	var hit_x = x0 + (x1 - x0) * best_t
	var hit_z = z0 + (z1 - z0) * best_t
	var hit_y = start_y + (end_y - start_y) * best_t
	b.mesh.position = Vector3(hit_x, hit_y, hit_z)
	var sx = x1 - x0
	var sz = z1 - z0
	var sl = Kit.or_(Kit.hypot(sx, sz), 1.0)
	var dir_x = Kit.nn(Kit.g(b.get("dir"), "x"), sx / sl)
	var dir_z = Kit.nn(Kit.g(b.get("dir"), "z"), sz / sl)
	var dealt = 0.0
	if not b.get("explosive"):
		var base = b.get("damage") * Kit.or_(St.player.get("dmgMul"), 1.0)
		dealt = maxf(1.0, base - Kit.or_(best.get("rider").get("armor"), 0.0))
		best.rider.hp -= dealt
		St.stats.hits += 1.0
		Sfx.start_battle_music()
		Dom.hit_marker()
	best.hitCount += 1.0
	group_state(group).vehicleHits += 1.0
	start_vehicle_hit_reaction(best, hit_x, maxf(2.0, hit_y), hit_z, dir_x, dir_z, dealt)
	if not b.get("explosive") and best.get("rider").get("hp", NAN) <= 0.0:
		var i = Kit.index_of(St.robots, best.get("rider"))
		if i >= 0.0:
			Drops.spawn_drop(best.get("rider").get("mesh").position)
			Robots.kill_robot(i, {dirx = dir_x, dirz = dir_z})
			Hud.update_ui()
		start_vehicle_wreck(best)
	return true


static func acquire_mg_bullet():
	for p in mg_pool:
		if not p.get("bullet") in St.enemy_bullets:
			return p
	return null


static func fire_mg(rig):
	var c = cfg().get("machineGun")
	var pooled = acquire_mg_bullet()
	if not pooled:
		return false
	var slot = fmod(rig.get("shotsInBurst"), rig.get("weapon").get("muzzleOffsets").size())
	muzzle_pos = muzzle_world(rig, rig.get("weapon").get("muzzleOffsets")[slot], muzzle_pos)
	var dx = Rig.camera.position.x - muzzle_pos.x
	var dz = Rig.camera.position.z - muzzle_pos.z
	var d = Kit.or_(Kit.hypot(dx, dz), 1.0)
	var b = pooled.get("bullet")
	b.dir = Vector3(dx / d, 0.0, dz / d)
	b.mesh.position = muzzle_pos
	b.mesh.rotation.y = atan2(b.get("dir").x, b.get("dir").z)
	b.mesh.visible = true
	Rig.scene.add(b.get("mesh"))
	b.speed = c.get("bulletSpeed")
	b.life = c.get("bulletLifeSec") * 60.0
	b.dmg = c.get("damage")
	b.monasDmg = 0.0
	b.px = muzzle_pos.x
	b.py = muzzle_pos.y
	b.pz = muzzle_pos.z
	b.source = "stage11-double-cabin-mg"
	b.vehicleId = rig.get("id")
	St.enemy_bullets.append(b)
	rig.weapon.flashMat.opacity = 1.0
	rig.shotsFired += 1.0
	rig.shotsInBurst += 1.0
	group_state(rig.group).shotsFired += 1.0
	if rig.get("audioT", NAN) <= 0.0:
		Sfx.play_sfx(Sfx.sfx_turret_shot, 0.44, 0.90)
		rig.audioT = c.get("audioGapSec")
	return true


static func fire_missile(rig):
	var c = cfg().get("homingMissile")
	var m = Kit.find(missiles, func(x): return not x.get("active"))
	if not m:
		return false
	var slot = fmod(rig.get("missilesFired"), rig.get("weapon").get("muzzleOffsets").size())
	muzzle_pos = muzzle_world(rig, rig.get("weapon").get("muzzleOffsets")[slot], muzzle_pos)
	var dx = Rig.camera.position.x - muzzle_pos.x
	var dz = Rig.camera.position.z - muzzle_pos.z
	var d = Kit.or_(Kit.hypot(dx, dz), 1.0)
	m.active = true
	m.source = rig
	m.hp = c.get("projectileHp")
	m.life = c.get("lifeSec")
	m.speed = c.get("speed")
	m.dirx = dx / d
	m.dirz = dz / d
	m.mesh.position = muzzle_pos
	m.mesh.visible = true
	m.mesh.rotation.y = -atan2(m.get("dirz"), m.get("dirx"))
	rig.missilesFired += 1.0
	group_state(rig.group).missilesFired += 1.0
	rig.weapon.flashMat.opacity = 1.0
	Sfx.play_sfx(Sfx.sfx_missile_launch, 0.62)
	return true


static func hide_missile(m):
	m.active = false
	m.source = null
	m.mesh.visible = false


static func update_missiles(dt):
	var c = cfg().get("homingMissile")
	for m in missiles:
		if m.get("active"):
			var want = atan2(Rig.camera.position.z - m.get("mesh").position.z, Rig.camera.position.x - m.get("mesh").position.x)
			var cur = atan2(m.get("dirz"), m.get("dirx"))
			cur += clampf(wrap_angle(want - cur), -c.get("turnRadPerSec") * dt, c.get("turnRadPerSec") * dt)
			m.dirx = cos(cur)
			m.dirz = sin(cur)
			m.px = m.get("mesh").position.x
			m.pz = m.get("mesh").position.z
			m.mesh.position.x += m.get("dirx") * m.get("speed") * dt
			m.mesh.position.z += m.get("dirz") * m.get("speed") * dt
			m.mesh.position.y += (8.0 - m.get("mesh").position.y) * minf(1.0, dt * 2.0)
			m.mesh.rotation.y = -cur
			m.life -= dt
			var flame = m.get("mesh").user_data.get("flame")
			if flame:
				flame.scale.y = 0.82 + sin(m.get("life") * 18.0) * 0.16
			var shot_down = false
			for bi in range(St.bullets.size() - 1, -1, -1):
				var b = St.bullets[bi]
				if Mth.seg_point_dist2(b.get("px"), 0.0, b.get("pz"), b.get("mesh").position.x, 0.0, b.get("mesh").position.z, m.get("mesh").position.x, 0.0, m.get("mesh").position.z) >= pow(c.get("hitRadius"), 2.0):
					continue
				m.hp -= b.get("damage") if b.get("damage") != null else Cfg.data.weapons.bulletDamage
				St.stats.hits += 1.0
				Rig.scene.remove(b.get("mesh"))
				St.bullets.remove_at(bi)
				if m.get("hp", NAN) <= 0.0:
					Fx.explode_at(Vector3(m.get("mesh").position.x, 6.0, m.get("mesh").position.z), 8.0, 1.0, Sfx.sfx_rocket_explode)
					hide_missile(m)
					shot_down = true
				break
			if shot_down:
				continue
			if Kit.hypot(m.get("mesh").position.x - Rig.camera.position.x, m.get("mesh").position.z - Rig.camera.position.z) < St.player.get("radius") + 5.0:
				Robots.queue_boom(m.get("mesh").position.x, 6.0, m.get("mesh").position.z, c.get("blastRadius"), true, c.get("damage"), 1.0, Sfx.sfx_rocket_explode)
				hide_missile(m)
				Rig.add_cam_shake(2.5)
			elif m.get("life", NAN) <= 0.0:
				hide_missile(m)


static func clear_projectiles(home):
	for p in mg_pool:
		var i = Kit.index_of(St.enemy_bullets, p.get("bullet"))
		if i >= 0.0:
			St.enemy_bullets.remove_at(i)
		Rig.scene.remove(p.get("bullet").get("mesh"))
		p.bullet.mesh.visible = false
		if home:
			home.add(p.get("bullet").get("mesh"))
	for m in missiles:
		hide_missile(m)


static func ensure_stage11_weapon_vehicles(group, parent, placements):
	var s = group_state(group)
	if Kit.truthy(s.get("root")):
		return group_rigs(group)
	if cfg().get("asset") != "stage7Pickup":
		push_error("Unsupported Stage 11 weapon vehicle asset: %s" % [Kit.s(cfg().get("asset"))])
	s.root = parent
	for i in Kit.len_of(placements):
		var placement = placements[i]
		var colors = cfg().get("bodyColors")
		var id = rigs.size() + 1.0
		var body_color = colors[fmod(id - 1.0, Kit.len_of(colors))]
		var body = Stage7RoadVehicles.build_stage7_road_vehicle("pickup", body_color, Cfg.CAMP_M)
		var pickup = {
			group = body, scaleX = Cfg.CAMP_M, scaleY = Cfg.CAMP_M, scaleZ = Cfg.CAMP_M,
			dimensionsMeters = Stage7RoadVehicles.STAGE7_ROAD_VEHICLE_SPECS.get("pickup"), passengers = [],
			wreckT = 0.0,
		}
		pickup.group.name = "stage11-double-cabin-%s" % [Kit.s(id)]
		pickup.group.user_data.stage11AssetSource = "stage7-roadVehicles"
		var weapon = add_double_cab_and_weapon(pickup.get("group"), placement.get("type"), id - 1.0, body_color)
		parent.add(pickup.get("group"))
		var wreck_fx = build_vehicle_wreck_fx(parent, id - 1.0)
		var hit_fx = build_vehicle_hit_fx(parent, id - 1.0)
		var wreck_state = capture_wreck_state(pickup, weapon)
		rigs.append({
			id = id, group = group, key = placement.get("key"),
			meter = placement.get("meter") if placement.get("meter") != null else placement.get("key"),
			type = placement.get("type"), placement = Kit.merge([placement]), pickup = pickup, weapon = weapon,
			rider = null, active = false, cleared = false, engaged = false, inView = false, viewT = 0.0,
			fireReady = false, shotT = 0.0, cooldownT = 0.0, burstLeft = 0.0, shotsInBurst = 0.0,
			shotsFired = 0.0, burstsCompleted = 0.0, audioT = 0.0, missileT = 0.0, missilesFired = 0.0,
			destroying = false, destructionT = 0.0, blastStage = 0.0, charred = false, wreckFx = wreck_fx,
			breakaways = wreck_state.get("breakaways"), wreckMaterials = wreck_state.get("materials"),
			hitFx = hit_fx, hitT = 0.0, hitHudT = 0.0, hitAge = 0.0, hitCount = 0.0, hitDirLocalX = 0.0,
			hitDirLocalZ = 0.0, lastHitDamage = 0.0,
		})
	if pools_built:
		return group_rigs(group)
	pools_built = true
	var m = cfg().get("machineGun")
	for i in Kit.count(m.get("poolSize")):
		var bullet = {
			mesh = St.make_enemy_bullet_mesh(1.0, 0.0), dir = Vector3(), speed = m.get("bulletSpeed"),
			life = 0.0, dmg = m.get("damage"), monasDmg = 0.0, px = 0.0, py = 0.0, pz = 0.0,
			source = "stage11-double-cabin-mg", vehicleId = 0.0,
		}
		bullet.mesh.visible = false
		parent.add(bullet.get("mesh"))
		mg_pool.append({bullet = bullet})
	for i in Kit.count(cfg().get("homingMissile").get("poolSize")):
		var mesh = CombatGunship.build_combat_gunship_missile_mesh()
		parent.add(mesh)
		missiles.append({
			mesh = mesh, active = false, source = null, hp = 0.0, life = 0.0, speed = 0.0, dirx = 0.0,
			dirz = 0.0, px = 0.0, pz = 0.0,
		})
	return group_rigs(group)


static func reset_stage11_weapon_vehicles(group):
	var s = group_state(group)
	clear_projectiles(s.get("root"))
	s.vehicleHits = 0.0
	s.vehiclesCleared = s.get("vehicleHits")
	s.completedBursts = s.get("vehiclesCleared")
	s.missilesFired = s.get("completedBursts")
	s.shotsFired = s.get("missilesFired")
	var m = cfg().get("machineGun")
	for rig in group_rigs(group):
		reset_vehicle_wreck(rig)
		reset_vehicle_hit_reaction(rig)
		rig.hitCount = 0.0
		rig.pickup.group.rotation = Vector3(0.0, rig.get("placement").get("yaw"), 0.0)
		rig.pickup.group.position = Vector3(rig.get("placement").x, 0.0, rig.get("placement").z)
		rig.pickup.group.visible = true
		rig.pickup.wreckT = 0.0
		rig.active = true
		rig.cleared = false
		rig.engaged = false
		rig.inView = false
		rig.viewT = 0.0
		rig.fireReady = false
		rig.shotT = 0.0
		rig.cooldownT = 0.0
		rig.burstLeft = m.get("roundsPerBurst")
		rig.shotsInBurst = 0.0
		rig.shotsFired = 0.0
		rig.burstsCompleted = 0.0
		rig.audioT = 0.0
		rig.missileT = cfg().get("homingMissile").get("launchDelaySec")
		rig.missilesFired = 0.0
		rig.weapon.turret.rotation.y = 0.0
		rig.weapon.flashMat.opacity = 0.0
		var v = cfg()[rig.get("type")]
		CampCommon.spawn_campaign_robot(rig.get("placement").x, rig.get("placement").z, 11.0, v.get("robotClass"), true)
		var bot = St.robots[St.robots.size() - 1]
		bot.hp = v.get("hp")
		bot.maxHp = v.get("hp")
		bot.mounted = true
		bot.state = "mounted"
		bot.moving = false
		bot.aiming = true
		bot.ranged = false
		bot.stage11Vehicle = rig
		bot.encounter = "%s-vehicle-%s-%s" % [Kit.s(rig.get("group")), Kit.s(rig.get("key")), Kit.s(rig.get("id"))]
		rig.rider = bot
		rig.pickup.passengers = [bot]


static func stage11_weapon_vehicle_robot_ai(bot):
	var rig = Kit.g(bot, "stage11Vehicle")
	if not rig:
		return null
	mount_pos = rider_world(rig, mount_pos)
	bot.mesh.position = mount_pos
	bot.groundY = mount_pos.y
	bot.state = "mounted"
	bot.moving = false
	bot.aiming = true
	bot.losOK = true
	var dx = Rig.camera.position.x - bot.get("mesh").position.x
	var dz = Rig.camera.position.z - bot.get("mesh").position.z
	bot.mesh.rotation.y = atan2(dx, dz)
	return {}


static func update_stage11_weapon_vehicles(group, dt, context = {}):
	var c = cfg()
	var m = c.get("machineGun")
	var s = group_state(group)
	for rig in group_rigs(group):
		rig.audioT = maxf(0.0, rig.get("audioT") - dt)
		rig.weapon.flashMat.opacity *= maxf(0.0, 1.0 - dt * c.get("muzzleFlashFadePerSec"))
		if not rig.get("cleared") and not rider_alive(rig):
			start_vehicle_wreck(rig)
		update_pickup_visual(rig, dt)
		if not rig.get("active"):
			continue
		var want = desired_yaw(rig)
		rig.weapon.turret.rotation.y += wrap_angle(want - rig.get("weapon").get("turret").rotation.y) * minf(1.0, dt * c.get("aimResponsePerSec"))
		var d = Kit.hypot(Rig.camera.position.x - rig.get("pickup").get("group").position.x, Rig.camera.position.z - rig.get("pickup").get("group").position.z)
		var _v1 = not context.get("inView")
		rig.inView = (_v1 if Kit.truthy(_v1) else context.inView.call(rig.get("pickup").get("group").position.x, rig.get("pickup").get("group").position.z, STAGE11_DOUBLE_CABIN_METERS.get("height") * Cfg.CAMP_M * 0.65))
		rig.viewT = minf(c.get("engagementDelaySec"), rig.get("viewT") + dt) if rig.get("inView") else 0.0
		rig.fireReady = rig.get("viewT", NAN) >= c.get("engagementDelaySec", NAN)
		rig.engaged = (Kit.or_lazy(not context.get("los"), func(): return context.los.call(rig.get("pickup").get("group").position.x, rig.get("pickup").get("group").position.z, Rig.camera.position.x, Rig.camera.position.z)) if rig.get("inView") and d <= c.get("activationRangeMeters") * Cfg.CAMP_M else false)
		if not rig.get("engaged") or not rig.get("fireReady"):
			continue
		if rig.get("type") == "machineGun":
			if rig.get("cooldownT", NAN) > 0.0:
				rig.cooldownT -= dt
				if rig.get("cooldownT", NAN) <= 0.0:
					rig.burstLeft = m.get("roundsPerBurst")
					rig.shotsInBurst = 0.0
				continue
			rig.shotT -= dt
			if rig.get("burstLeft", NAN) > 0.0 and rig.get("shotT", NAN) <= 0.0 and fire_mg(rig):
				rig.burstLeft -= 1.0
				rig.shotT = m.get("roundGapSec")
				if rig.get("burstLeft") == 0.0:
					rig.cooldownT = m.get("burstGapSec")
					rig.burstsCompleted += 1.0
					s.completedBursts += 1.0
		else:
			rig.missileT -= dt
			var own_active = missiles.any(func(m2): return (m2.get("source") == rig if m2.get("active") else null))
			if rig.get("missileT", NAN) <= 0.0 and not own_active and fire_missile(rig):
				rig.missileT = c.get("homingMissile").get("fireGapSec")
	update_missiles(dt)


static func cleanup_stage11_weapon_vehicles(group):
	clear_projectiles(group_state(group).get("root"))
	for rig in group_rigs(group):
		reset_vehicle_hit_reaction(rig)
		rig.active = false
		rig.engaged = false
		rig.inView = false
		rig.weapon.flashMat.opacity = 0.0
		rig.viewT = 0.0
		rig.fireReady = false
		rig.wreckFx.group.visible = false


static func stage11_weapon_vehicles_all_cleared(group):
	var list = group_rigs(group)
	return list.size() > 0.0 and list.all(func(r): return Kit.or_(r.get("cleared"), not rider_alive(r)))


static func stage11_nearest_weapon_vehicle(group):
	var best = null
	var d2 = INF
	for rig in group_rigs(group):
		if not rig.get("cleared") and rider_alive(rig):
			var dx = rig.get("placement").x - Rig.camera.position.x
			var dz = rig.get("placement").z - Rig.camera.position.z
			var q = dx * dx + dz * dz
			if q < d2:
				d2 = q
				best = rig
	return {
		x = best.get("placement").x, z = best.get("placement").z, key = best.get("key"),
		meter = best.get("meter"), type = best.get("type"),
	} if best else null


static func stage11_visible_weapon_vehicle(group):
	var best = null
	var d2 = INF
	for rig in group_rigs(group):
		if rig.get("active") and rig.get("inView") and rider_alive(rig):
			var dx = rig.get("placement").x - Rig.camera.position.x
			var dz = rig.get("placement").z - Rig.camera.position.z
			var q = dx * dx + dz * dz
			if q < d2:
				d2 = q
				best = rig
	return {id = best.get("id"), key = best.get("key"), meter = best.get("meter"), type = best.get("type")} if best else null


static func stage11_weapon_vehicles_alive_at(group, key):
	var n = 0.0
	for rig in group_rigs(group):
		if Kit.same(rig.get("key"), key) and not rig.get("cleared") and rider_alive(rig):
			n += 1.0
	return n


static func stage11_weapon_vehicle_group_cleared(group, key):
	var list = group_rigs(group).filter(func(r): return Kit.same(r.get("key"), key))
	return list.size() > 0.0 and list.all(func(r): return (not r.get("destroying") or r.get("destructionT", NAN) >= cfg().get("wreck").get("cameraHoldSec", NAN) if r.get("cleared") else false))
