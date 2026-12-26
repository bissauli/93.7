class_name Musica
extends Node
## Los casetes y los discos: cuales hay, cuales se encontraron, y como suenan.
## Las canciones estan limpias en luna/musica; lo viejo lo ponen los canales "Walkman" y "Vinilo", que se arman aca.
## Para sumar una cancion: el .ogg y el .webp con su id en luna/musica, una fila en LISTA y su lugar en valle.gd.

signal cambio

const LISTA := [ # id, titulo, donde suena, plastico o carton, lo que se lee al encontrarlo
	["stoneman", "Stone Man", "casete", Color(0.60, 0.52, 0.78), "Somebody left it by the bench."],
	["tired", "Tired Young Man", "casete", Color(0.62, 0.68, 0.76), "It was riding the swing."],
	["bones", "Bones", "casete", Color(0.90, 0.52, 0.41), "There's sand in the reels."],
	["eyes", "Black & White Eyes", "vinilo", Color(0.95, 0.60, 0.50), "It was already on the player."],
	["olympus", "Battle of Olympus", "vinilo", Color(0.56, 0.76, 0.76), "It was leaning on the door."],
]
const PRIMERO := "eyes" # el que ya esta puesto en el tocadiscos
# Que tan viejo suena cada uno.
const CASETE := {"corte": 3000.0, "volumen": -1.0, "ruido": -18.0, "vaiven": 0.0032, "tiembla": 0.0007}
const VINILO := {"corte": 4000.0, "volumen": -1.5, "ruido": -13.0, "vaiven": 0.0026, "tiembla": 0.0003}
const VUELTA := 1.8 # segundos: 33 y 1/3
# Los tiempos del Walkman, en segundos; los mismos que sigue bolsillo.gd.
const TAPA := 0.55 # entra el casete
const TECLA_NUEVA := 1.85
const TECLA := 0.42

static var archivo := "user://music.cfg"
static var sonando := "" # id de lo que suena
static var plato := PRIMERO # el disco que esta puesto
static var casete := "" # el que quedo en el Walkman
static var _tengo := {}
static var _leido := ""

var medio := "" # "casete", "vinilo" o nada: lo que suena
var marcha := 0.0 # 0 = quieto, 1 = a su velocidad
var _cancion: AudioStreamPlayer
var _ruido: AudioStreamPlayer
var _golpes: AudioStreamPlayer
var _anda := false
var _reloj := 0.0
var _falta := [] # [cuando, que hacer]
var _donde := {} # por donde quedo cada casete
var _corte := {} # canal -> su filtro
var _pan: AudioEffectPanner
var _azar := FastNoiseLite.new()
var _entra := 0.0 # la pua o el cabezal: la musica entra de a poco

# ---------- cuales ----------
static func fila(id: String) -> Array:
	for f: Array in LISTA:
		if f[0] == id: return f
	return []

static func _leer() -> void:
	if _leido == archivo: return
	_leido = archivo
	_tengo = {}
	plato = PRIMERO
	casete = ""
	var c := ConfigFile.new()
	c.load(archivo) # si no esta o esta roto, no se encontro nada
	for f: Array in LISTA:
		if c.get_value("found", f[0], false) is bool and c.get_value("found", f[0], false): _tengo[f[0]] = true
	var p: Variant = c.get_value("now", "record", PRIMERO)
	if p is String and _tengo.has(p) and fila(p)[2] == "vinilo": plato = p
	var k: Variant = c.get_value("now", "tape", "")
	if k is String and _tengo.has(k) and fila(k)[2] == "casete": casete = k

static func tiene(id: String) -> bool:
	_leer()
	return _tengo.has(id)

## Los encontrados de un tipo, en el orden de la lista.
static func tengo(tipo: String) -> Array:
	return LISTA.filter(func(f: Array) -> bool: return f[2] == tipo and tiene(f[0])).map(func(f: Array) -> String: return f[0])

static func encontrar(id: String) -> void:
	_leer()
	_tengo[id] = true
	if fila(id)[2] == "vinilo": plato = id
	else: casete = id
	guardar()

static func guardar() -> void:
	var c := ConfigFile.new()
	for id: String in _tengo: c.set_value("found", id, true)
	c.set_value("now", "record", plato)
	c.set_value("now", "tape", casete)
	var e := c.save(archivo)
	if e != OK: push_warning("could not save the music: " + error_string(e))

# ---------- el sonido viejo ----------
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS # sigue mientras se mira el album
	_leer()
	sonando = ""
	_azar.frequency = 1.0
	_canal("Walkman", CASETE, 150.0, 0.24, [0.0, 0.0, 2.0, 1.5, -1.0, -6.0], 0.45)
	_canal("Vinilo", VINILO, 85.0, 0.18, [-2.0, 2.5, 2.0, 0.0, -1.0, -5.0], 0.25)
	_pan = AudioEffectPanner.new()
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Vinilo"), _pan)
	_cancion = _voz()
	_ruido = _voz()
	_golpes = _voz()
	_cancion.finished.connect(_termino)

func _exit_tree() -> void:
	sonando = ""

func _voz() -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.playback_type = AudioServer.PLAYBACK_TYPE_STREAM # en la web, si no, los canales no tienen efectos
	add_child(p)
	return p

## Un parlante viejo: sin graves hondos, saturado, casi mono y tapado arriba.
func _canal(nombre: String, como: Dictionary, graves: float, sucio: float, eq: Array, ancho: float) -> void:
	var b := AudioServer.get_bus_index(nombre)
	if b < 0:
		b = AudioServer.bus_count
		AudioServer.add_bus(b)
		AudioServer.set_bus_name(b, nombre)
	while AudioServer.get_bus_effect_count(b) > 0: AudioServer.remove_bus_effect(b, 0)
	var hp := AudioEffectHighPassFilter.new()
	hp.cutoff_hz = graves
	var d := AudioEffectDistortion.new()
	d.mode = AudioEffectDistortion.MODE_ATAN
	d.drive = sucio
	d.keep_hf_hz = 20000.0
	var e := AudioEffectEQ6.new()
	for i in 6: e.set_band_gain_db(i, eq[i])
	var lp := AudioEffectLowPassFilter.new()
	lp.cutoff_hz = como.corte
	lp.db = AudioEffectFilter.FILTER_12DB
	var st := AudioEffectStereoEnhance.new()
	st.pan_pullout = ancho
	for x: AudioEffect in [hp, d, e, lp, st]: AudioServer.add_bus_effect(b, x)
	_corte[nombre] = lp

# ---------- poner y sacar ----------
## Pone un casete en el Walkman o un disco en el plato. nuevo = se ve entrar en la mano.
func poner(id: String, nuevo := false) -> void:
	var f := fila(id)
	if f.is_empty(): return
	_cortar()
	sonando = id
	medio = f[2]
	if medio == "vinilo": plato = id
	else: casete = id
	guardar()
	if medio == "vinilo":
		_en(0.10, func() -> void: _golpe("pua", "Vinilo", -14.0))
		_en(0.12, func() -> void: _arrancar("fritura", 0.0))
	else:
		if nuevo: _en(TAPA, func() -> void: _golpe("tapa", "Master", -13.0))
		var t := TECLA_NUEVA if nuevo else TECLA
		_en(t, func() -> void: _golpe("tecla", "Master", -13.0))
		_en(t + 0.08, func() -> void: _arrancar("soplido", _donde.get(id, 0.0)))
	cambio.emit()

func parar() -> void:
	if medio == "": return
	_falta.clear()
	if medio == "vinilo":
		_golpe("tecla", "Vinilo", -20.0) # se levanta la pua
		_cortar()
	else:
		_en(TECLA, func() -> void:
			_golpe("salta", "Master", -13.0)
			_anda = false) # la cinta se frena sola, y con ella la voz
	sonando = ""
	medio = ""
	cambio.emit()

## La tecla del Walkman. Dice si habia algo que hacer.
func alternar() -> bool:
	if medio == "casete": parar()
	elif casete != "": poner(casete)
	else: return false
	return true

## El disco que sigue, de los que se tienen.
func otro_disco() -> void:
	var d := tengo("vinilo")
	if d.size() < 2: return
	poner(d[(d.find(plato) + 1) % d.size()])

func _en(t: float, que: Callable) -> void:
	_falta.append([_reloj + t, que])

func _golpe(cual: String, canal: String, db: float) -> void:
	_golpes.stream = load("res://luna/musica/%s.wav" % cual)
	_golpes.bus = canal
	_golpes.volume_db = db
	_golpes.play()

func _arrancar(ruido: String, desde: float) -> void:
	var canal := "Vinilo" if medio == "vinilo" else "Walkman"
	var s: AudioStreamWAV = load("res://luna/musica/%s.wav" % ruido)
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_end = int(s.get_length() * s.mix_rate)
	_ruido.stream = s
	_cancion.stream = load("res://luna/musica/%s.ogg" % sonando)
	for p: AudioStreamPlayer in [_ruido, _cancion]:
		p.bus = canal
		p.volume_db = -80.0
	_ruido.play()
	marcha = 1.0 if medio == "vinilo" else 0.0
	_entra = 0.0
	_anda = true
	_en(1.0 if medio == "vinilo" else 0.45, func() -> void: _cancion.play(desde))

func _cortar() -> void:
	_falta.clear()
	_guardar_lugar()
	_anda = false
	marcha = 0.0
	_cancion.stop()
	_ruido.stop()

func _guardar_lugar() -> void:
	if _cancion.playing and _cancion.bus == &"Walkman":
		_donde[_cancion.stream.resource_path.get_file().get_basename()] = _cancion.get_playback_position()

## Se acabo: un rato de ruido y vuelve a empezar, hasta que alguien la pare.
func _termino() -> void:
	if not _anda: return
	_donde.erase(sonando)
	_en(3.0 if medio == "vinilo" else 1.6, func() -> void: _golpe("pua" if medio == "vinilo" else "salta", "Vinilo" if medio == "vinilo" else "Master", -16.0))
	_en(4.2 if medio == "vinilo" else 2.6, func() -> void: _cancion.play())

func _notification(que: int) -> void:
	if _cancion == null: return
	if que == NOTIFICATION_APPLICATION_FOCUS_OUT or que == NOTIFICATION_APPLICATION_FOCUS_IN:
		for p: AudioStreamPlayer in [_cancion, _ruido]: p.stream_paused = que == NOTIFICATION_APPLICATION_FOCUS_OUT

# ---------- cada cuadro ----------
## Desde donde se escucha el tocadiscos: cerca de 0 a 1, y de que lado queda, de -1 a 1.
func escuchar(cerca: float, lado: float) -> void:
	_cerca = cerca
	_pan.pan = lado * 0.7
var _cerca := 1.0

## Cuanto tapan los auriculares lo de afuera.
func auriculares() -> float:
	return marcha if _cancion.bus == &"Walkman" else 0.0

func _process(dt: float) -> void:
	if _cancion.stream_paused: return
	_reloj += dt
	for q: Array in _falta.duplicate():
		if _falta.has(q) and q[0] <= _reloj:
			_falta.erase(q)
			q[1].call()
	if not _ruido.playing: return
	var disco := _cancion.bus == &"Vinilo"
	var como := VINILO if disco else CASETE
	marcha = move_toward(marcha, 1.0 if _anda else 0.0, dt / (0.35 if _anda else 0.55))
	if marcha <= 0.0 and not _anda: # termino de frenar
		_cortar()
		return
	if _cancion.playing: _entra = move_toward(_entra, 1.0, dt / 0.6)
	# El vaiven: el disco, con cada vuelta; la cinta, mas perezosa. Y cada tanto la cinta se despega un poco.
	var v := sin(_reloj * TAU / (VUELTA if disco else 2.3)) + 0.45 * sin(_reloj * TAU / (VUELTA / 2.0 if disco else 0.83) + 1.0)
	var paso: float = 1.0 + como.vaiven * v * 0.7 + como.tiembla * sin(_reloj * TAU * 6.3)
	var flojo := 0.0 if disco else smoothstep(0.28, 0.55, _azar.get_noise_1d(_reloj * 0.7))
	_cancion.pitch_scale = maxf(paso * marcha, 0.05)
	_ruido.pitch_scale = maxf(marcha, 0.2)
	var lejos := (1.0 - _cerca) if disco else 0.0
	var fuerza := marcha * (_cerca * _cerca if disco else 1.0)
	_cancion.volume_db = como.volumen + linear_to_db(maxf(fuerza * _entra * (1.0 - 0.28 * flojo), 0.0001))
	_ruido.volume_db = como.ruido + linear_to_db(maxf(fuerza * (1.0 - lejos), 0.0001))
	var lp: AudioEffectLowPassFilter = _corte["Vinilo" if disco else "Walkman"]
	lp.cutoff_hz = como.corte * (1.0 - 0.45 * flojo) * lerpf(1.0, 0.28, lejos)
