class_name Radio
extends Node
## En la web la musica la pone YouTube: su reproductor de siempre, a la vista, con los videos que subieron Syd Matters o su discografica.
## La otra mitad, la que lo maneja, esta en web/pagina.html (casetera). Fuera de la web, o si YouTube no contesta, todo sigue en silencio.

const VIDEOS := { # id -> el video
	"pier": ["GJgsi2ulS0I", "My Lover's on the Pier"],
	"stoneman": ["CLth5Ce5-Gk", "Stone Man"],
	"olympus": ["tUygeA9YYwM", "Battle of Olympus"],
	"bones": ["xlkqx-VijlM", "Bones"],
	"eyes": ["AiyU0wVnMkA", "Black & White Eyes"],
	"tired": ["Vq8SgIntLCk", "Tired Young Man"],
	"endstart": ["X0x8YbdmZ4o", "End & Start Again"],
}

static var cual := "" # lo que esta puesto
static var sube := 1.0 # que tan fuerte la quiere la escena, de 0 a 1
static var quieta := false # el tiempo va para atras: espera
static var hueco := 0.0 # cuanto ocupa a la izquierda, en las medidas del juego: lo demas se corre
static var bajo := 0.0 # hasta donde llega para abajo, si esta arriba
static var _js: Object
static var _busco := false
static var _general := 1.0 # el volumen de las opciones

var juego: Node # explorar.gd
var _fuerza := -1
var _donde := "?"
var _quieta := false

func _init(quien: Node) -> void:
	juego = quien
	process_mode = Node.PROCESS_MODE_ALWAYS

func _ready() -> void: callar()

func _exit_tree() -> void:
	callar()
	hueco = 0.0
	bajo = 0.0

# ---------- lo que le piden ----------
static func hay() -> bool:
	if not _busco:
		_busco = true
		if OS.has_feature("web"): _js = JavaScriptBridge.get_interface("casetera")
	return _js != null

static func poner(id: String, desde := 0.0) -> void:
	if not hay() or not VIDEOS.has(id): return
	cual = id
	quieta = false
	sube = 0.0 if id == "pier" else 1.0 # esa aparece de a poco
	_js.fuerza(0 if id == "pier" else _medida())
	_js.poner(VIDEOS[id][0], desde)

static func callar() -> void:
	if cual != "": _js.sacar()
	cual = ""
	quieta = false

static func ir_a(t: float) -> void:
	if cual != "": _js.ir(t)

## "espera", "suena", "pausa", "fin", "falla", o "basta" si tocaron su boton de parar.
static func estado() -> String: return str(_js.como()) if cual != "" else ""

static func segundo() -> float: return float(_js.segundo()) if cual != "" else 0.0

## Un toque en el reproductor le saca el foco al juego. Eso no es irse.
func tocada() -> bool:
	if cual == "": return false
	await get_tree().create_timer(0.12, true, false, true).timeout # recien ahi la pagina sabe quien tiene el foco
	return bool(_js.tocada())

static func _medida() -> int: return roundi(100.0 * sube * pow(_general * (Musica.volumen if cual == Musica.sonando else 1.0), 2.0))

## El reloj de una escena que va con la cancion: s = por donde va. Si viene atras (una publicidad, la conexion), la escena va a media marcha hasta que la alcanza.
static func al_compas(id: String, s: float, t: float, dt: float, aguanta: float) -> float:
	if cual != id or estado() != "suena": return t
	var d := s - t
	if s < 0.3 or absf(d) < 0.3 or d > 4.0 or -d > aguanta: return t # la adelantaron, o va por su cuenta
	return s if d > 0.0 else t - dt * 0.5

# ---------- cada cuadro ----------
## Donde se lo ve. Nunca suena escondido: si no hay lugar, espera.
func _lugar() -> String:
	var p: String = juego.menu.pagina
	if p == "titulo": return "abajo"
	if p == "walkman": return "medio"
	return "arriba" if p == "" else ""

func _process(dt: float) -> void:
	var va := 0.0
	if cual != "":
		match estado():
			"fin", "falla", "basta": _acabo()
	if cual != "":
		var d := _lugar()
		if d != _donde:
			_donde = d
			_js.mostrar(d)
		if quieta != _quieta:
			_quieta = quieta
			_js.esperar(quieta)
		_general = juego.menu.volumen
		if d == "abajo" and cual == "pier": sube = pow(clampf(segundo() / 30.0, 0.0, 1.0), 0.8) * 0.7 # en el titulo, de fondo
		var f := _medida()
		if f != _fuerza:
			_fuerza = f
			_js.fuerza(f)
		if d in ["arriba", "medio"]: va = float(_js.ocupa()) * get_viewport().get_visible_rect().size.x
	else:
		_donde = "?"
		_quieta = false
	bajo = float(_js.llega()) * get_viewport().get_visible_rect().size.y if va > 0.0 and _donde == "arriba" else 0.0
	if is_equal_approx(va, hueco): return
	hueco = lerpf(hueco, va, 1.0 - exp(-7.0 * minf(dt, 0.1)))
	if absf(hueco - va) < 0.5: hueco = va
	juego.brujula.acomodar()
	juego.rebobinado.acomodar()

## La cinta llego al final, o le dijeron basta: el Walkman se frena solo.
func _acabo() -> void:
	if cual == Musica.sonando and estado() != "falla": juego.musica.termino_la_radio() # si no se pudo, la cinta gira en silencio
	else: callar()
