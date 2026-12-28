class_name Cinta
extends Node3D
## Un casete. Mide 1 de ancho, mira a +Z y tiene el origen en el medio.

const ALTO := 408.0 / 640.0
const EJES := [Vector2(-0.1375, -0.0469), Vector2(0.1375, -0.0469)] # donde van los dos carretes

var id := ""
var carretes: Array[Node3D] = []
var _etiqueta: ShaderMaterial

func _init(cual: String) -> void:
	id = cual
	var f := Musica.fila(id)
	Modelo.poner(self, "cinta", f[2])
	_etiqueta = Mundo.cosa(f[2], "etiqueta", {"impreso": dibujo(id), "letras": load("res://luna/musica/lados.png")})
	Modelo.poner(self, "etiqueta").material_override = _etiqueta
	marcar()
	for e: Vector2 in EJES: carretes.append(Modelo.poner(self, "carrete", Color.WHITE, Vector3(e.x, e.y, 0)))

## La letra del lado que quedo para arriba.
func marcar() -> void:
	_etiqueta.set_shader_parameter("lado", 1.0 if Musica.en_b(id) else 0.0)

static func dibujo(cual: String) -> Texture2D:
	return load("res://luna/musica/%s.webp" % cual)
