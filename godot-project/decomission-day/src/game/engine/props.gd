extends RefCounted

## Prop rinci dari PropFactory dalam bentuk node yang bisa ikut dilebur Batch.

const Geo = preload("res://src/game/engine/geo.gd")
const Grp = preload("res://src/game/engine/grp.gd")
const Kit = preload("res://src/game/engine/kit.gd")
const Msh = preload("res://src/game/engine/msh.gd")
const Mtl = preload("res://src/game/engine/mtl.gd")


static func pack_node(pack: Dictionary) -> Grp:
	var g := Grp.new()
	for e in [[pack["solid"], 0], [pack["glow"], 2]]:
		if e[0]:
			var m := Msh.new(Geo.ready(e[0]), _baked(e[1]))
			if e[1] == 0:
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			g.add(m)
	for x in pack["extra"]:
		var m := Msh.new(Geo.ready(x["mesh"]), Mtl.surface(x["mat"]))
		m.transform = x["xf"]
		m.cast_shadow = x["cast"]
		g.add(m)
	return g


static var _mats: Dictionary = {}


static func _baked(id: int) -> Mtl:
	if not _mats.has(id):
		_mats[id] = Mtl.surface(Pal.baked_mat(id))
	return _mats[id]


static func furniture(kind: String, sx, sy, sz) -> Grp:
	return pack_node(MeshBaker.baked("furn_%s_%.1f_%.1f_%.1f" % [kind, sx, sy, sz], PropFactory._furniture_parts.bind(kind, float(sx), float(sy), float(sz))))


const CARS := {"sedan": [28.0, 13.0, 33.6, 14.0], "suv": [30.0, 14.0, 33.6, 15.4], "pickup": [31.0, 14.0, 37.1, 15.4], "grd": [32.0, 15.0, 36.4, 15.4]}


## Kendaraan menghadap +x, panjang dan lebar mengikuti ukuran aturan (meter x 7).
static func vehicle(kind: String, tone) -> Grp:
	var c: Array = CARS[kind]
	var col: Color = Color(PropFactory.VEHICLE_TONES.get(kind, Color("#3d4a52"))) if tone == null else Kit.hex(tone)
	var g := pack_node(MeshBaker.baked("veh_%s_%s" % [kind, col.to_html()], PropFactory._vehicle_parts.bind(kind, col, c[0], c[1])))
	var o := Grp.new()
	g.scale = Vector3(c[2] / c[0], (c[2] / c[0] + c[3] / c[1]) * 0.5, c[3] / c[1])
	o.add(g)
	return o
