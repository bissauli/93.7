class_name Mirada
extends CanvasLayer
## El mundo visto de otra manera (mirada.gdshader). El juego es "daydream"; las otras se eligen solo en la version de prueba.

const NOMBRES := ["as it is", "wet watercolor", "pencil and wash", "record sleeve", "daydream"]
static var cual := 4
var _pasada := ColorRect.new()

func _init() -> void:
	layer = 0 # sobre el mundo y debajo de todo lo dibujado: ni la camara, ni los papeles, ni los fundidos
	_pasada.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pasada.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var m := ShaderMaterial.new()
	m.shader = load("res://luna/mirada.gdshader")
	m.set_shader_parameter("papel", load("res://luna/papel.png"))
	_pasada.material = m
	add_child(_pasada)
	poner(cual)

func poner(n: int) -> void:
	cual = posmod(n, NOMBRES.size())
	visible = cual > 0
	(_pasada.material as ShaderMaterial).set_shader_parameter("modo", cual)
