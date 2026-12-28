extends RefCounted

## Bentuk Major Gibran: tubuh, zirah dan senjata.

const WEAPON_AT := {
	"pistol": Vector3(0, 0.05, 1.45),
	"rifle": Vector3(0, 0, -0.35),
	"shotgun": Vector3(0, 0, -0.45),
	"launcher": Vector3(0, 0, 0.2),
	"medkit": Vector3(-0.05, -1.4, -0.9),
}

var m_olive := Pal.mat(Color("#55624a"), Color.BLACK, 0.0, 0.78)
var m_cloth := Pal.mat(Color("#3d433b"), Color.BLACK, 0.0, 0.84)
var m_skin := Pal.mat(Color("#c49a74"), Color.BLACK, 0.0, 0.7)
var m_ink := Pal.mat(Pal.INK, Color.BLACK, 0.0, 0.78, 0.18)
var m_scarf := Pal.mat(Pal.AMBER, Pal.AMBER_DIM, 0.28, 0.72)
var m_visor := Pal.mat(Pal.TECH, Pal.TECH, 0.75, 0.25, 0.2)
var m_pack := Pal.mat(Pal.GUNMETAL, Color.BLACK, 0.0, 0.72, 0.28)
var m_pouch := Pal.mat(Color("#2f342d"), Color.BLACK, 0.0, 0.82)
var m_plate := Pal.mat(Color("#2b3034"), Color.BLACK, 0.0, 0.66, 0.2)
var m_strap := Pal.mat(Color("#6a6148"), Color.BLACK, 0.0, 0.86)
var m_metal := Pal.mat(Pal.STEEL, Color.BLACK, 0.0, 0.4, 0.65)
var m_arm := Pal.mat(Pal.STEEL, Color.BLACK, 0.0, 0.36, 0.7)
var m_gun := Pal.mat(Pal.GUNMETAL, Color.BLACK, 0.0, 0.48, 0.55)
var m_steel := Pal.mat(Pal.STEEL, Color.BLACK, 0.0, 0.42, 0.62)
var m_dark := Pal.mat(Pal.INK, Color.BLACK, 0.0, 0.75, 0.25)
var m_wood := Pal.mat(Pal.WOOD)
var m_amber := Pal.mat(Pal.AMBER, Pal.AMBER, 0.75)
var m_tech := Pal.mat(Pal.TECH, Pal.TECH, 0.8)
var m_blade := Pal.mat(Pal.WHITE, Pal.TECH, 0.45, 0.2, 0.8)


func thigh(h: Node3D, sd: float) -> void:
	MeshKit.hull(h, m_cloth, [[-2.75, 0.6, 0.64], [-1.9, 0.78, 0.8], [-0.6, 0.94, 1.0], [0.25, 0.8, 0.84]])
	MeshKit.hull(h, m_pouch, [[-1.9, 0.18, 0.5], [-1.75, 0.26, 0.6], [-0.7, 0.26, 0.6], [-0.6, 0.16, 0.5]], Vector3(sd * 0.88, 0, -0.05))
	if sd > 0.0:
		MeshKit.prism(h, m_ink, [Vector2(-0.35, 0.1), Vector2(0.45, 0.1), Vector2(0.4, -0.5), Vector2(0.12, -1.3), Vector2(-0.22, -1.3)], 0.36, Vector3(1.24, -0.45, 0.15), Vector3.ZERO, 0.06, "x")
		ProceduralBuilder.add_box(h, Vector3(2.0, 0.16, 2.06), m_strap, Vector3(0, -1.35, 0))



func shin(kn: Node3D, _sd: float) -> void:
	MeshKit.prism(kn, m_plate, [Vector2(-0.52, 0.15), Vector2(-0.34, 0.68), Vector2(0.34, 0.68), Vector2(0.52, 0.15), Vector2(0.3, -0.62), Vector2(-0.3, -0.62)], 0.42, Vector3(0, 0, 0.66), Vector3(-5, 0, 0), 0.13)
	MeshKit.hull(kn, m_cloth, [[-1.75, 0.54, 0.58], [-0.8, 0.66, 0.72, 0.3, 0, -0.08], [0.1, 0.58, 0.62]])
	MeshKit.hull(kn, m_ink, [[-2.5, 0.52, 0.6], [-1.9, 0.6, 0.66], [-1.35, 0.64, 0.7], [-1.2, 0.5, 0.56]])
	MeshKit.hull(kn, m_ink, [[-0.62, 0.42, 0.3, 0.3, 0, -2.3], [0.1, 0.6, 0.42, 0.3, 0, -2.2], [1.05, 0.62, 0.32, 0.35, 0, -2.32], [1.55, 0.42, 0.2, 0.35, 0, -2.42]], Vector3.ZERO, Vector3.ZERO, "z")
	MeshKit.hull(kn, m_plate, [[-0.7, 0.46, 0.1, 0.3, 0, -2.64], [1.15, 0.66, 0.1, 0.3, 0, -2.64], [1.62, 0.44, 0.08, 0.3, 0, -2.6]], Vector3.ZERO, Vector3.ZERO, "z")



func upper(upper_g: Node3D) -> void:
	MeshKit.hull(upper_g, m_cloth, [[-0.55, 1.1, 0.78], [-0.1, 1.42, 0.95], [0.55, 1.4, 0.95]])
	MeshKit.hull(upper_g, m_olive, [[0.3, 1.38, 0.9], [1.4, 1.5, 0.98], [2.9, 1.78, 1.06], [3.8, 1.68, 0.92], [4.35, 0.85, 0.66]])
	MeshKit.hull(upper_g, m_plate, [[1.0, 1.46, 1.08], [1.35, 1.66, 1.24], [3.0, 1.66, 1.28], [3.65, 1.2, 1.12], [3.95, 0.95, 0.9]])
	MeshKit.prism(upper_g, m_plate, [Vector2(-0.95, 0.0), Vector2(0.95, 0.0), Vector2(1.05, 0.75), Vector2(0.7, 1.35), Vector2(-0.7, 1.35), Vector2(-1.05, 0.75)], 0.34, Vector3(0, 2.45, 1.28), Vector3(-5, 0, 0), 0.1)
	for px: float in [-0.98, 0.0, 0.98]:
		MeshKit.hull(upper_g, m_pouch, [[1.15, 0.34, 0.24], [1.3, 0.42, 0.3], [2.2, 0.42, 0.28], [2.32, 0.32, 0.2]], Vector3(px, 0, 1.42))
		ProceduralBuilder.add_box(upper_g, Vector3(0.88, 0.4, 0.16), m_plate, Vector3(px, 2.14, 1.68))
	MeshKit.hull(upper_g, m_strap, [[0.36, 1.5, 1.04], [0.42, 1.56, 1.1], [0.82, 1.56, 1.1], [0.88, 1.5, 1.04]])
	MeshKit.hull(upper_g, m_metal, [[0.44, 0.34, 0.1], [0.8, 0.34, 0.1]], Vector3(0, 0, 1.12))
	for sx: float in [-1.0, 1.0]:
		MeshKit.hull(upper_g, m_pouch, [[-0.15, 0.26, 0.42], [0.0, 0.34, 0.5], [0.85, 0.34, 0.5], [0.95, 0.24, 0.4]], Vector3(sx * 1.66, 0, -0.1))
		MeshKit.prism(upper_g, m_strap, [Vector2(-1.15, 3.3), Vector2(-0.6, 4.16), Vector2(0.5, 4.16), Vector2(1.18, 3.2), Vector2(1.05, 3.05), Vector2(0.4, 3.95), Vector2(-0.5, 3.95), Vector2(-1.05, 3.2)], 0.42, Vector3(sx * 0.98, 0, 0), Vector3.ZERO, 0.05, "x")
	MeshKit.hull(upper_g, m_ink, [[2.75, 0.26, 0.2], [3.75, 0.26, 0.2]], Vector3(-1.28, 0, 1.28), Vector3(0, 0, 4))
	MeshKit.tube(upper_g, m_ink, [Vector3(-1.42, 3.7, 1.25), Vector3(-1.62, 5.4, 0.9)], 0.05, 4)
	MeshKit.hull(upper_g, m_olive, [[0.9, 0.95, 0.46], [1.3, 1.24, 0.72], [3.3, 1.26, 0.76], [3.9, 0.95, 0.5]], Vector3(0, 0, -1.62))
	MeshKit.hull(upper_g, m_pouch, [[1.2, 0.72, 0.24], [1.4, 0.86, 0.36], [2.5, 0.86, 0.34], [2.65, 0.7, 0.22]], Vector3(0, 0, -2.42))
	for sx: float in [-1.0, 1.0]:
		MeshKit.hull(upper_g, m_pouch, [[1.2, 0.26, 0.42], [2.5, 0.3, 0.46], [2.7, 0.2, 0.34]], Vector3(sx * 1.4, 0, -1.65))
		ProceduralBuilder.add_box(upper_g, Vector3(0.2, 3.1, 1.62), m_strap, Vector3(sx * 0.6, 2.5, -1.68))
	MeshKit.lathe(upper_g, m_strap, [[0.0, -1.45], [0.4, -1.45], [0.56, -1.3], [0.56, 1.3], [0.4, 1.45], [0.0, 1.45]], 10, Vector3(0, 4.25, -1.6), Vector3(0, 0, 90))
	for px: float in [-0.7, 0.7]:
		MeshKit.lathe(upper_g, m_ink, [[0.6, -0.1], [0.6, 0.1]], 10, Vector3(px, 4.25, -1.6), Vector3(0, 0, 90))
	# syal amber: lilitan dua lapis + dua ekor
	MeshKit.lathe(upper_g, m_scarf, [[1.0, 3.75], [1.42, 3.95], [1.5, 4.25], [1.3, 4.45], [1.36, 4.65], [1.2, 4.95], [0.8, 5.0]], 11, Vector3(0, 0, 0.1), Vector3(5, 0, 0))
	MeshKit.prism(upper_g, m_scarf, [Vector2(-0.45, 0.0), Vector2(0.45, 0.0), Vector2(0.36, -1.9), Vector2(0.1, -1.7), Vector2(-0.3, -2.1)], 0.22, Vector3(-0.72, 4.3, -1.35), Vector3(24, 14, -14), 0.05)
	MeshKit.prism(upper_g, m_scarf, [Vector2(-0.4, 0.0), Vector2(0.4, 0.0), Vector2(0.42, -1.2), Vector2(0.0, -1.55), Vector2(-0.34, -1.25)], 0.2, Vector3(0.6, 4.2, 1.15), Vector3(-16, 0, 10), 0.05)
	for sx: float in [-1.0, 1.0]:
		ProceduralBuilder.add_sphere(upper_g, 0.72, m_olive, Vector3(sx * 1.76, 3.72, 0.15), Vector3(1.0, 0.92, 1.0), 10, 6)



func head(head_g: Node3D) -> void:
	MeshKit.hull(head_g, m_ink, [[0.1, 0.62, 0.66], [0.55, 0.92, 0.98], [1.4, 1.0, 1.06], [1.7, 0.9, 0.95]])
	ProceduralBuilder.add_box(head_g, Vector3(1.3, 0.34, 0.2), m_skin, Vector3(0, 0.86, 1.0))
	MeshKit.lathe(head_g, m_olive, [[1.16, 1.12], [1.32, 1.18], [1.36, 1.5], [1.24, 1.98], [0.92, 2.36], [0.48, 2.56], [0.0, 2.62]], 14, Vector3(0, 0, -0.06), Vector3(-4, 0, 0)).scale = Vector3(0.96, 1.0, 1.08)
	MeshKit.prism(head_g, m_olive, [Vector2(-1.05, 0.0), Vector2(1.05, 0.0), Vector2(0.8, 0.42), Vector2(-0.8, 0.42)], 0.2, Vector3(0, 1.36, 1.36), Vector3(-62, 0, 0), 0.06)
	for sx: float in [-1.0, 1.0]:
		MeshKit.hull(head_g, m_plate, [[-0.75, 0.1, 0.16], [0.75, 0.1, 0.16]], Vector3(sx * 1.3, 1.62, 0), Vector3.ZERO, "z")
		MeshKit.lathe(head_g, m_ink, [[0.0, 0.0], [0.48, 0.0], [0.52, 0.2], [0.4, 0.42], [0.0, 0.46]], 9, Vector3(sx * 0.95, 0.98, 0.0), Vector3(0, 0, sx * -90.0))
	MeshKit.tube(head_g, m_ink, [Vector3(-1.25, 0.8, 0.2), Vector3(-1.1, 0.4, 0.9), Vector3(-0.5, 0.38, 1.15)], 0.07, 5)
	MeshKit.hull(head_g, m_ink, [[1.75, 0.3, 0.14], [2.15, 0.24, 0.12]], Vector3(0, 0, 1.22), Vector3(-12, 0, 0))
	MeshKit.hull(head_g, m_ink, [[0.98, 1.0, 0.3], [1.52, 1.04, 0.3]], Vector3(0, 0, 0.9))
	for sx: float in [-1.0, 1.0]:
		ProceduralBuilder.add_box(head_g, Vector3(0.9, 0.42, 0.2), m_visor, Vector3(sx * 0.46, 1.24, 1.14), Vector3(0, sx * 16.0, 0), false)
	ProceduralBuilder.add_box(head_g, Vector3(0.44, 0.3, 0.12), m_scarf, Vector3(0, 1.75, -1.42))



func armor1(a1: Node3D) -> void:
	MeshKit.prism(a1, m_arm, [Vector2(-1.2, 0.1), Vector2(1.2, 0.1), Vector2(1.62, 0.9), Vector2(1.3, 1.62), Vector2(0.4, 1.45), Vector2(-0.4, 1.45), Vector2(-1.3, 1.62), Vector2(-1.62, 0.9)], 0.3, Vector3(0, 2.3, 1.58), Vector3(-6, 0, 0), 0.12)
	MeshKit.prism(a1, m_arm, [Vector2(-0.8, 0.0), Vector2(0.8, 0.0), Vector2(0.95, 0.9), Vector2(-0.95, 0.9)], 0.24, Vector3(0, 0.7, 1.36), Vector3(5, 0, 0), 0.08)



func armor2(a2: Node3D) -> void:
	for sx: float in [-1.0, 1.0]:
		MeshKit.hull(a2, m_arm, [[-0.95, 0.5, 0.86, 0.3, sx * 0.42], [-0.2, 0.86, 1.12, 0.35, sx * 0.22], [0.55, 0.66, 0.86, 0.4, 0.0], [0.8, 0.3, 0.4, 0.4, -sx * 0.1]], Vector3(sx * 2.15, 3.75, 0))



func armor3(a3: Node3D) -> void:
	for sx: float in [-1.0, 1.0]:
		ProceduralBuilder.add_box(a3, Vector3(0.18, 1.5, 0.14), Pal.mat(Pal.TECH, Pal.TECH, 0.8), Vector3(sx * 1.02, 3.05, 1.78), Vector3(-6, 0, sx * -16.0), false)
		ProceduralBuilder.add_box(a3, Vector3(0.14, 0.16, 1.7), Pal.mat(Pal.TECH, Pal.TECH, 0.8), Vector3(sx * 1.74, 2.4, 0), Vector3.ZERO, false)
	MeshKit.hull(a3, m_arm, [[1.3, 0.62, 0.3], [1.6, 0.86, 0.46], [3.3, 0.86, 0.46], [3.6, 0.6, 0.3]], Vector3(0, 0, -2.72))
	ProceduralBuilder.add_box(a3, Vector3(0.9, 1.3, 0.24), Pal.mat(Pal.AMBER, Pal.AMBER, 0.85), Vector3(0, 2.5, -3.14), Vector3.ZERO, false)



## Ruas lengan: tinggi satu satuan, pangkal di bawah; dipanjangkan oleh rangka.
func arm_up(g: Node3D, sd: float) -> void:
	MeshKit.limb(g, m_olive, Vector3(0, -0.5, 0), Vector3(0, 0.5, 0), 0.6, 0.48, 8)
	MeshKit.lathe(g, m_scarf if sd < 0.0 else m_strap, [[0.6, -0.16], [0.6, 0.0]], 9)


func arm_lo(g: Node3D) -> void:
	MeshKit.limb(g, m_cloth, Vector3(0, -0.5, 0), Vector3(0, 0.42, 0), 0.48, 0.35, 8)
	MeshKit.limb(g, m_ink, Vector3(0, 0.12, 0), Vector3(0, 0.46, 0), 0.43, 0.4, 8)


func elbow(g: Node3D) -> void:
	ProceduralBuilder.add_sphere(g, 0.52, m_plate, Vector3(0, -0.04, -0.06), Vector3.ONE, 8, 5)


func hand(g: Node3D) -> void:
	ProceduralBuilder.add_box(g, Vector3(0.7, 0.62, 0.76), m_ink, Vector3.ZERO)
	ProceduralBuilder.add_box(g, Vector3(0.74, 0.18, 0.46), m_plate, Vector3(0, 0.33, -0.02))



func wpn_pistol(wp: Node3D) -> void:
	MeshKit.prism(wp, m_gun, [Vector2(-0.2, 0.1), Vector2(2.2, 0.1), Vector2(2.2, 0.62), Vector2(2.05, 0.72), Vector2(-0.1, 0.72), Vector2(-0.3, 0.5)], 0.46, Vector3.ZERO, Vector3.ZERO, 0.08, "x")
	MeshKit.prism(wp, m_dark, [Vector2(-0.25, 0.12), Vector2(1.9, 0.12), Vector2(1.7, -0.16), Vector2(0.75, -0.2), Vector2(0.45, -0.95), Vector2(-0.4, -0.95), Vector2(-0.15, -0.2)], 0.38, Vector3.ZERO, Vector3.ZERO, 0.06, "x")
	for k in 4:
		ProceduralBuilder.add_box(wp, Vector3(0.5, 0.34, 0.07), m_dark, Vector3(0, 0.46, 0.0 + 0.15 * k))
	MeshKit.lathe(wp, m_steel, [[0.0, 0.0], [0.17, 0.0], [0.17, 0.5], [0.08, 0.5]], 8, Vector3(0, 0.42, 2.1), Vector3(90, 0, 0))
	MeshKit.hull(wp, m_dark, [[0.8, 0.16, 0.14], [1.7, 0.16, 0.14]], Vector3(0, -0.12, 0), Vector3.ZERO, "z")
	ProceduralBuilder.add_box(wp, Vector3(0.2, 0.18, 0.3), m_tech, Vector3(0, 0.8, 0.3), Vector3.ZERO, false)



func wpn_rifle(wr: Node3D) -> void:
	MeshKit.prism(wr, m_gun, [Vector2(-0.2, -0.24), Vector2(-0.3, 0.42), Vector2(0.1, 0.6), Vector2(2.7, 0.6), Vector2(2.9, 0.45), Vector2(2.9, -0.1), Vector2(1.5, -0.28)], 0.5, Vector3.ZERO, Vector3.ZERO, 0.08, "x")
	MeshKit.prism(wr, m_dark, [Vector2(-0.25, 0.05), Vector2(-0.3, 0.4), Vector2(-1.75, 0.42), Vector2(-1.9, -0.55), Vector2(-1.55, -0.6), Vector2(-0.9, -0.1)], 0.36, Vector3.ZERO, Vector3.ZERO, 0.07, "x")
	MeshKit.prism(wr, m_dark, [Vector2(0.0, -0.2), Vector2(0.55, -0.2), Vector2(0.3, -1.15), Vector2(-0.28, -1.05)], 0.34, Vector3.ZERO, Vector3.ZERO, 0.06, "x")
	MeshKit.prism(wr, m_steel, [Vector2(1.35, -0.2), Vector2(2.05, -0.2), Vector2(2.25, -0.85), Vector2(2.6, -1.4), Vector2(2.0, -1.62), Vector2(1.6, -1.0)], 0.3, Vector3.ZERO, Vector3.ZERO, 0.06, "x")
	MeshKit.hull(wr, m_dark, [[2.8, 0.24, 0.28, 0.35, 0, 0.22], [3.0, 0.3, 0.34, 0.35, 0, 0.22], [4.3, 0.27, 0.3, 0.35, 0, 0.22], [4.45, 0.2, 0.22, 0.35, 0, 0.22]], Vector3.ZERO, Vector3.ZERO, "z")
	for k in 3:
		ProceduralBuilder.add_box(wr, Vector3(0.62, 0.12, 0.26), m_gun, Vector3(0, 0.26, 3.2 + 0.42 * k))
	MeshKit.lathe(wr, m_steel, [[0.0, 0.0], [0.13, 0.0], [0.13, 0.75], [0.21, 0.8], [0.21, 1.3], [0.1, 1.3]], 8, Vector3(0, 0.24, 4.4), Vector3(90, 0, 0))
	ProceduralBuilder.add_box(wr, Vector3(0.22, 0.12, 2.6), m_dark, Vector3(0, 0.66, 1.3))
	MeshKit.hull(wr, m_dark, [[0.55, 0.22, 0.24, 0.4, 0, 0.98], [0.8, 0.26, 0.28, 0.4, 0, 0.98], [1.7, 0.24, 0.26, 0.4, 0, 0.98]], Vector3.ZERO, Vector3.ZERO, "z")
	ProceduralBuilder.add_box(wr, Vector3(0.3, 0.3, 0.12), m_tech, Vector3(0, 0.98, 1.74), Vector3.ZERO, false)



func wpn_shotgun(ws: Node3D) -> void:
	MeshKit.prism(ws, m_wood, [Vector2(0.2, 0.42), Vector2(0.2, -0.2), Vector2(-0.5, -0.38), Vector2(-1.75, -0.72), Vector2(-1.9, 0.12), Vector2(-0.6, 0.28)], 0.44, Vector3.ZERO, Vector3.ZERO, 0.1, "x")
	MeshKit.prism(ws, m_gun, [Vector2(0.0, -0.26), Vector2(-0.05, 0.42), Vector2(0.35, 0.62), Vector2(2.4, 0.62), Vector2(2.5, 0.2), Vector2(2.3, -0.26)], 0.58, Vector3.ZERO, Vector3.ZERO, 0.1, "x")
	MeshKit.lathe(ws, m_steel, [[0.0, 0.0], [0.2, 0.0], [0.2, 2.7], [0.26, 2.75], [0.26, 2.95], [0.12, 2.95]], 9, Vector3(0, 0.4, 2.4), Vector3(90, 0, 0))
	MeshKit.lathe(ws, m_dark, [[0.0, 0.0], [0.18, 0.0], [0.18, 2.3], [0.22, 2.35], [0.0, 2.55]], 9, Vector3(0, -0.02, 2.4), Vector3(90, 0, 0))
	var ribs: Array = [[0.0, 0.0]]
	for k in 5:
		ribs.append_array([[0.36, 0.28 * k], [0.36, 0.28 * k + 0.18], [0.3, 0.28 * k + 0.2], [0.3, 0.28 * k + 0.27]])
	ribs.append([0.0, 1.4])
	MeshKit.lathe(ws, m_wood, ribs, 9, Vector3(0, -0.02, 2.6), Vector3(90, 0, 0), 30.0)
	for k in 4:
		MeshKit.lathe(ws, Pal.mat(Pal.HAZARD, Color.BLACK, 0.0, 0.5), [[0.0, -0.28], [0.12, -0.28], [0.12, 0.28], [0.0, 0.28]], 6, Vector3(0.38, 0.2, 0.55 + 0.36 * k))



func wpn_launcher(wl: Node3D) -> void:
	MeshKit.lathe(wl, m_gun, [[0.0, 0.0], [0.5, 0.0], [0.5, 1.7], [0.62, 1.75], [0.62, 2.1], [0.5, 2.15], [0.5, 2.3], [0.36, 2.3], [0.34, 1.2]], 11, Vector3(0, 0.24, 2.3), Vector3(90, 0, 0))
	var drum: Array = [[0.0, 0.0], [0.72, 0.0], [0.95, 0.16], [0.95, 1.34], [0.72, 1.5], [0.0, 1.5]]
	MeshKit.lathe(wl, m_steel, drum, 12, Vector3(0, 0.1, 0.75), Vector3(90, 0, 0))
	for k in 6:
		var an := TAU * float(k) / 6.0
		MeshKit.lathe(wl, m_dark, [[0.0, 0.0], [0.2, 0.0], [0.2, 1.62], [0.0, 1.62]], 7, Vector3(cos(an) * 0.78, 0.1 + sin(an) * 0.78, 0.69), Vector3(90, 0, 0))
	MeshKit.prism(wl, m_dark, [Vector2(0.75, 0.5), Vector2(0.75, -0.3), Vector2(0.2, -0.4), Vector2(0.05, -1.2), Vector2(-0.45, -1.15), Vector2(-0.4, -0.2), Vector2(-1.7, -0.5), Vector2(-1.85, 0.4), Vector2(-0.4, 0.42)], 0.42, Vector3.ZERO, Vector3.ZERO, 0.08, "x")
	MeshKit.hull(wl, m_dark, [[2.6, 0.2, 0.42], [3.5, 0.2, 0.42]], Vector3(0, -0.55, 0), Vector3.ZERO, "z")
	ProceduralBuilder.add_box(wl, Vector3(0.44, 0.42, 0.7), m_amber, Vector3(0, 1.2, 2.2), Vector3.ZERO, false)



func wpn_medkit(wm: Node3D) -> void:
	ProceduralBuilder.add_box(wm, Vector3(1.85, 1.45, 1.25), Pal.mat(Pal.WHITE), Vector3(-0.6, -0.1, 0.7))
	ProceduralBuilder.add_box(wm, Vector3(0.95, 0.32, 1.3), Pal.mat(Pal.HAZARD), Vector3(-0.6, -0.1, 0.7), Vector3.ZERO, false)
	ProceduralBuilder.add_box(wm, Vector3(0.32, 0.95, 1.3), Pal.mat(Pal.HAZARD), Vector3(-0.6, -0.1, 0.7), Vector3.ZERO, false)



func blade(n: Node3D) -> void:
	MeshKit.prism(n, m_blade, [Vector2(0.0, -0.2), Vector2(0.0, 0.2), Vector2(1.9, 0.28), Vector2(3.1, -0.05), Vector2(2.2, -0.26)], 0.16, Vector3.ZERO, Vector3.ZERO, 0.07, "x")
	MeshKit.lathe(n, Pal.mat(Pal.INK, Color.BLACK, 0.0, 0.8), [[0.0, -1.0], [0.2, -1.0], [0.16, -0.5], [0.2, 0.0], [0.0, 0.05]], 7, Vector3.ZERO, Vector3(90, 0, 0))
	ProceduralBuilder.add_box(n, Vector3(0.3, 0.7, 0.16), Pal.mat(Pal.STEEL, Color.BLACK, 0.0, 0.4, 0.6), Vector3(0, 0, 0.04))
