class_name Walkman
extends Node3D
## El Walkman (modelos.py). Mira a +Z, mide 1.3 de ancho y tiene el origen en el medio.
## La tapa se abre con `abre` y el casete entra con `mete`: lo mueven bolsillo.gd y estuche.gd.

const HUECO := Vector3(0, -0.075, 0.115) # donde queda el casete

var abre := 0.0
var mete := 1.0
var sube := 1.25 # desde que alto entra el casete
var vuelta := 0.0 # cuanto va girado el casete, al darlo vuelta
var aprieta := 0.0 # la tecla
var cual := 0 # que tecla: tocar, parar, rebobinar
var puesta := false # la de tocar queda hundida mientras suena
var perilla := Node3D.new() # el volumen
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
	add_child(perilla)
	perilla.position = Vector3(0.55, 0.425, 0.128)
	Modelo.poner(perilla, "perilla")
	add_child(_tapa) # la bisagra, abajo
	_tapa.position = Vector3(0, -0.47, 0.13)
	Modelo.poner(_tapa, "tapa")

func cargar(id: String) -> void:
	if tiene() == id: return
	if _casete: _casete.free()
	_casete = null
	if id == "": return
	_casete = Cinta.new(id)
	_casete.scale = Vector3.ONE * 0.985
	add_child(_casete)

func tiene() -> String: return _casete.id if _casete else ""

func marcar() -> void:
	if _casete: _casete.marcar()

func tecla(i: int) -> Node3D: return _teclas[i]

## Donde esta el casete segun cuanto entro.
func lugar(cuanto: float) -> Transform3D:
	return Transform3D(Basis.from_euler(Vector3(-0.35, 0, 0.10) * (1.0 - cuanto)).scaled(Vector3.ONE * 0.985), HUECO + Vector3(0, sube, 0.46) * (1.0 - cuanto))

func vivir(dt: float, marcha: float) -> void:
	_tapa.rotation.x = 1.15 * abre
	perilla.rotation.z = lerpf(2.4, -2.4, Musica.volumen)
	for i in 3: _teclas[i].position.y = 0.55 - maxf(0.045 * aprieta if i == cual else 0.0, 0.026 if puesta and i == 0 else 0.0)
	if _casete:
		_casete.transform = lugar(mete) * Transform3D(Basis(Vector3.UP, vuelta))
		for i in 2: _casete.carretes[i].rotation.z -= dt * marcha * [2.0, 3.3][i]
