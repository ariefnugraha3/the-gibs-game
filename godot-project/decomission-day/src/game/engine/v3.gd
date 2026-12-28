class_name GameV3
extends RefCounted

## Vektor yang bisa diubah di tempat, untuk fungsi tabrakan yang mendorong posisi.

var x := 0.0
var y := 0.0
var z := 0.0


static func of(p) -> GameV3:
	if p is GameV3:
		return p
	var r := GameV3.new()
	r.x = p.x
	r.y = p.y
	r.z = p.z
	return r


func v() -> Vector3:
	return Vector3(x, y, z)
