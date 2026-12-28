class_name Instantanea
extends Node3D
## La camara instantanea (modelos.py). Mira a +Z; mide 1 de ancho y se apoya en y = 0.
## Las seis franjas son las seis zonas. No sabe nada de fotos: la mueve el visor.

const CIRUELA := Color(0.42, 0.34, 0.55)
const RANURA := Vector3(0, 0.155, 0.53) # por donde sale la foto
const OCULAR := Vector3(-0.25, 0.79, -0.13) # por donde se mira, atras

func _init() -> void: Modelo.poner(self, "camara")
