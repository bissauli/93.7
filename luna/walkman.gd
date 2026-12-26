class_name Walkman
extends Node3D
## El Walkman (modelos.py). Mira a +Z, mide 1.3 de ancho y tiene el origen en el medio.
## La tapa se abre con `abre` y el casete entra con `mete`: lo mueve bolsillo.gd.

const HUECO := Vector3(0, -0.075, 0.115) # donde queda el casete

var abre := 0.0
var mete := 1.0
var aprieta := 0.0 # la tecla
var _tapa := Node3D.new()
var _teclas: Array[Node3D] = []
var _casete: Cinta

func _init() -> void:
	Modelo.poner(self, "walkman")
	for i in 3:
		var t := Node3D.new()
		add_child(t)
		t.position = Vector3(-0.06 + i * 0.20, 0.55, 0.02)
		Modelo.poner(t, "tecla%d" % i)
		_teclas.append(t)
	add_child(_tapa) # la bisagra, abajo
	_tapa.position = Vector3(0, -0.47, 0.13)
	Modelo.poner(_tapa, "tapa")

func cargar(id: String) -> void:
	if _casete and _casete.id == id: return
	if _casete: _casete.queue_free()
	_casete = Cinta.new(id)
	add_child(_casete)

func vivir(dt: float, marcha: float) -> void:
	_tapa.rotation.x = 1.15 * abre
	_teclas[0].position.y = 0.55 - 0.045 * aprieta
	if _casete:
		_casete.scale = Vector3.ONE * 0.985
		_casete.position = HUECO + Vector3(0, 1.25, 0.46) * (1.0 - mete)
		_casete.rotation = Vector3(-0.35, 0, 0.10) * (1.0 - mete)
		for i in 2: _casete.carretes[i].rotation.z -= dt * marcha * [2.0, 3.3][i]
