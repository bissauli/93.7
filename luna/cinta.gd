class_name Cinta
extends Node3D
## Un casete o un disco en su funda. Mide 1 de ancho, mira a +Z y tiene el origen en el medio.

const ALTO := 408.0 / 640.0 # del casete
const EJES := [Vector2(-0.1375, -0.0469), Vector2(0.1375, -0.0469)] # donde van los dos carretes

var id := ""
var carretes: Array[Node3D] = []

func _init(cual: String) -> void:
	id = cual
	var f := Musica.fila(id)
	var disco: bool = f[2] == "vinilo"
	Modelo.poner(self, "funda" if disco else "cinta", f[3])
	var papel := Modelo.poner(self, "cubierta" if disco else "etiqueta")
	papel.material_override = Mundo.cosa(f[3], "etiqueta", {"impreso": dibujo(id), "gastada": 1.0 if disco else 0.0})
	if disco: return
	for e: Vector2 in EJES: carretes.append(Modelo.poner(self, "carrete", Color.WHITE, Vector3(e.x, e.y, 0)))

static func dibujo(cual: String) -> Texture2D:
	return load("res://luna/musica/%s.webp" % cual)
