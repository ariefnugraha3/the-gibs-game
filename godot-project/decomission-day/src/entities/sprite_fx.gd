class_name SpriteFx
extends Node3D

## Partikel sprite CPU berbasis dua MultiMesh (aditif + campuran): satu draw call per
## jenis berapa pun jumlah partikelnya, tanpa node atau material baru saat bertempur.

const GLOW := 0
const SMOKE := 1
const FLAME := 2
const STREAK := 3
const MUZZLE := 4
const EMBER := 7

const STRIDE := 20
const CAP_ADD := 260
const CAP_MIX := 220


class Particle:
	extends RefCounted
	var pos := Vector3.ZERO
	var vel := Vector3.ZERO
	var life := 0.0
	var max_life := 1.0
	var s0 := 1.0
	var s1 := 1.0
	var c0 := Color.WHITE
	var c1 := Color.WHITE
	var rot := 0.0
	var spin := 0.0
	var drag := 0.0
	var grav := 0.0
	var stretch := 1.0
	var frame := 0
	var fade_in := 0.0


var density := 1.0
var rng := RandomNumberGenerator.new()

var _live: Array = [[], []]
var _free: Array[Particle] = []
var _mm: Array[MultiMesh] = []
var _buf: Array[PackedFloat32Array] = []
var _imm: Array[int] = [0, 0]
var _shown: Array[int] = [0, 0]


func _ready() -> void:
	rng.seed = 77
	density = float(SceneRouter.quality("fx"))
	SceneRouter.world_quality_changed.connect(_on_quality_changed)
	tree_exiting.connect(func() -> void:
		if SceneRouter.world_quality_changed.is_connected(_on_quality_changed):
			SceneRouter.world_quality_changed.disconnect(_on_quality_changed)
	)
	for i in 2:
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = quad
		mm.instance_count = CAP_ADD if i == 0 else CAP_MIX
		mm.visible_instance_count = 0
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		var m := ShaderMaterial.new()
		m.shader = Pal.shader("sprite_add" if i == 0 else "sprite_mix")
		m.set_shader_parameter("atlas", Pal.fx_atlas())
		m.set_shader_parameter("energy", 1.25 if i == 0 else 1.0)
		m.render_priority = 2 if i == 0 else 1
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.custom_aabb = AABB(Vector3(-4000, -400, -4000), Vector3(8000, 1200, 8000))
		add_child(mi)
		_mm.append(mm)
		var b := PackedFloat32Array()
		b.resize(mm.instance_count * STRIDE)
		_buf.append(b)


func clear() -> void:
	for l in _live:
		for p in l:
			_free.append(p)
		l.clear()
	for i in 2:
		_mm[i].visible_instance_count = 0


func amount(n: int) -> int:
	return maxi(1, roundi(float(n) * density))


func _on_quality_changed(_tier: int) -> void:
	density = float(SceneRouter.quality("fx"))


func emit(additive: bool, frame: int, pos: Vector3, vel: Vector3, life: float, s0: float, s1: float, c0: Color, c1: Color, grav: float = 0.0, drag: float = 0.0, stretch: float = 1.0, fade_in: float = 0.0) -> void:
	var list: Array = _live[0 if additive else 1]
	var p: Particle
	if list.size() >= (CAP_ADD - 60 if additive else CAP_MIX):
		# penuh: daur ulang yang paling tua dari beberapa contoh
		p = list[rng.randi() % list.size()]
		for i in 5:
			var q: Particle = list[rng.randi() % list.size()]
			if q.life / q.max_life < p.life / p.max_life:
				p = q
	else:
		p = _free.pop_back() if not _free.is_empty() else Particle.new()
		list.append(p)
	p.pos = pos
	p.vel = vel
	p.life = life
	p.max_life = maxf(life, 0.01)
	p.s0 = s0
	p.s1 = s1
	p.c0 = c0
	p.c1 = c1
	p.rot = rng.randf() * TAU
	p.spin = rng.randf_range(-0.9, 0.9)
	p.drag = drag
	p.grav = grav
	p.stretch = stretch
	# dua varian asap dan api supaya gumpalan tidak kembar
	p.frame = frame + 4 if (frame == SMOKE or frame == FLAME) and rng.randf() < 0.5 else frame
	p.fade_in = fade_in


func step(dt: float) -> void:
	for i in 2:
		var list: Array = _live[i]
		var b := _buf[i]
		var j := list.size() - 1
		while j >= 0:
			var p: Particle = list[j]
			p.life -= dt
			if p.life <= 0.0:
				_free.append(p)
				list[j] = list[list.size() - 1]
				list.pop_back()
			else:
				p.vel.y -= p.grav * dt
				if p.drag > 0.0:
					p.vel *= maxf(0.0, 1.0 - p.drag * dt)
				p.pos += p.vel * dt
				if p.grav > 0.0 and p.pos.y < 0.3 and p.vel.y < 0.0:
					p.pos.y = 0.3
					p.vel = Vector3(p.vel.x * 0.4, -p.vel.y * 0.25, p.vel.z * 0.4)
				p.rot += p.spin * dt
			j -= 1
		var o := 0
		for p: Particle in list:
			var k := 1.0 - p.life / p.max_life
			var s := lerpf(p.s0, p.s1, 1.0 - (1.0 - k) * (1.0 - k))
			var c := p.c0.lerp(p.c1, k)
			if p.fade_in > 0.0 and k < p.fade_in:
				c.a *= k / p.fade_in
			_write(b, o, p.pos, p.vel, s, p.rot, c, p.frame, p.stretch, k)
			o += STRIDE
		_buf[i] = b
		_imm[i] = list.size()


## Sprite satu frame (jejak peluru): dipanggil di antara step() dan flush().
func immediate(additive: bool, frame: int, pos: Vector3, dir: Vector3, size: float, stretch: float, col: Color) -> void:
	var i := 0 if additive else 1
	if _imm[i] >= _mm[i].instance_count:
		return
	_write(_buf[i], _imm[i] * STRIDE, pos, dir, size, 0.0, col, frame, stretch)
	_imm[i] += 1


func flush() -> void:
	for i in 2:
		var n := _imm[i]
		if n > 0:
			_mm[i].buffer = _buf[i]
		if n != _shown[i]:
			_mm[i].visible_instance_count = n
			_shown[i] = n


func _write(b: PackedFloat32Array, o: int, pos: Vector3, dir: Vector3, s: float, rot: float, c: Color, frame: int, stretch: float, age: float = 0.0) -> void:
	b[o] = s
	b[o + 1] = dir.x
	b[o + 2] = 0.0
	b[o + 3] = pos.x
	b[o + 4] = rot
	b[o + 5] = dir.y
	b[o + 6] = 0.0
	b[o + 7] = pos.y
	b[o + 8] = 0.0
	b[o + 9] = dir.z
	b[o + 10] = 1.0
	b[o + 11] = pos.z
	b[o + 12] = c.r
	b[o + 13] = c.g
	b[o + 14] = c.b
	b[o + 15] = c.a
	b[o + 16] = float(frame)
	b[o + 17] = 1.0 if frame == STREAK or frame == MUZZLE else 0.0
	b[o + 18] = stretch
	b[o + 19] = age
