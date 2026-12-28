extends RefCounted

## Dinding sel '#' interior: bentuk dan materialnya dari WallBuilder (satu mesh per
## potongan), pudarnya per sel lewat tekstur topeng yang digerakkan Occlusion.

const Ground = preload("res://src/game/engine/ground.gd")
const Grp = preload("res://src/game/engine/grp.gd")
const Occlusion = preload("res://src/game/engine/occlusion.gd")

static func build_fadeable_walls(o: Dictionary) -> Dictionary:
	var cells: Array = o.cells
	var cell: float = o.cell
	var wall_h: float = o.wallH
	var bm := WallBuilder.BuiltMap.new()
	bm.cell = cell
	var c1 := 0
	var r1 := 0
	for p in cells:
		c1 = maxi(c1, int(p.c))
		r1 = maxi(r1, int(p.r))
	bm.cols = c1 + 1
	bm.rows = r1 + 1
	bm.x0 = cells[0].x - (cells[0].c + 0.5) * cell
	bm.z0 = cells[0].z - (cells[0].r + 0.5) * cell
	var rows := []
	for r in bm.rows:
		var line := PackedByteArray()
		line.resize(bm.cols)
		line.fill(46)
		rows.append(line)
	for p in cells:
		rows[int(p.r)][int(p.c)] = 35
	for r in bm.rows:
		bm.grid.append(rows[r].get_string_from_ascii())
	var root := Grp.new()
	root.name = "Walls"
	o.parent.add(root)
	var accent: Color = Pal.TECH
	if o.get("detail"):
		accent = Pal.HAZARD
	WallBuilder.build_walls(root, bm, wall_h, accent)
	if Ground.indoor:
		Ground.apply_ao(bm)
	var details := 0.0
	for p in cells:
		var at := Vector2i(int(p.c), int(p.r))
		var on_fade := func(f, _occ = null):
			var k := clampf((1.0 - float(f)) / 0.8, 0.0, 1.0)
			var was := bm.faded_cells.has(at)
			if k <= 0.0:
				bm.faded_cells.erase(at)
			else:
				bm.faded_cells[at] = k
			if was or k > 0.0:
				bm.fade_img.set_pixel(at.x, at.y, Color(k, 0, 0))
				Occlusion.dirty[bm] = true
		Occlusion.register_occluder(o.key, null, {x = p.x, z = p.z, hx = cell / 2.0, hz = cell / 2.0, top = wall_h, onFade = on_fade})
	if o.get("detail"):
		details = cells.size() * 7.0
	return {body = root, dressing = [], proxies = [], cells = cells, details = details, map = bm,
		debug = func(): return {cells = cells.size(), active = bm.faded_cells.size()}}
