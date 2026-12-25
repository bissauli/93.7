class_name Recuerdos
extends RefCounted
## Los recuerdos de la galeria, en el orden de la historia. Todo es estatico:
##   Recuerdos.ids()        -> Array[String]: "river", "basket", ... (sirven para guardar la partida)
##   Recuerdos.titulo(id)   -> String: el titulo, en ingles, para el pie de la polaroid
##   Recuerdos.estrofa(id)  -> int: 1 a 4, la parte del juego donde pasa
##   Recuerdos.textura(id)  -> Texture2D: acuarela cuadrada con su propio margen de papel
## Tienen mipmaps: el que los muestre chicos use texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS.
##   Recuerdos.boceto()     -> ShaderMaterial: para mostrar uno que todavia no se vio (solo un lapiz palido)
## Los dibujos se rehacen con: python luna/arte.py recuerdos <carpeta con un PNG cuadrado por id>

const LISTA := [ # id, titulo, estrofa
	["river", "The river, in the morning", 1],
	["basket", "Apples, and your tangerine", 1],
	["leaf", "The leaf that fell", 1],
	["bed", "Her hand", 2],
	["two", "The two of us", 3],
	["moon", "A tangerine in the sky", 3],
	["half", "The bigger half", 3],
	["seed", "The first year", 4],
	["bloom", "The apple tree, in bloom", 4],
	["petal", "A petal", 4],
]

static func ids() -> Array[String]:
	var r: Array[String] = []
	for f: Array in LISTA:
		r.append(f[0])
	return r

static func titulo(id: String) -> String:
	return _fila(id)[1]

static func estrofa(id: String) -> int:
	return _fila(id)[2]

static func textura(id: String) -> Texture2D:
	return load("res://luna/recuerdos/%s.webp" % _fila(id)[0])

static func boceto() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://luna/boceto.gdshader")
	return m

static func _fila(id: String) -> Array:
	for f: Array in LISTA:
		if f[0] == id:
			return f
	push_error("No hay un recuerdo llamado " + id)
	return LISTA[0]
