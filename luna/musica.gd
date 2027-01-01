class_name Musica
extends Node
## Los casetes: cuales hay, cuales se encontraron, y como suenan.
## Las canciones estan limpias en luna/musica; lo viejo lo pone el canal "Walkman", que se arma aca.
## Cada casete tiene dos lados: el A es la de 8 bits y el B la original (luna/musica/original), con el mismo reloj.
## Para sumar una cancion: el .ogg y el .webp con su id en luna/musica, una fila en LISTA y su lugar en valle.gd.

const LISTA := [ # id, titulo, plastico, lo que se lee al encontrarlo; en el orden de los lugares
	["stoneman", "Stone Man", Color(0.60, 0.52, 0.78), "The stone man was looking after it."], # el rio
	["olympus", "Battle of Olympus", Color(0.56, 0.76, 0.76), "It was leaning on the door."], # las lomas de los dos soles
	["bones", "Bones", Color(0.90, 0.52, 0.41), "It smells like fish. A lot like fish."], # la marea seca, con la ballena
	["eyes", "Black & White Eyes", Color(0.42, 0.39, 0.48), "The birches were watching it."], # el bosque gris
	["tired", "Tired Young Man", Color(0.62, 0.68, 0.76), "Somebody sat down to rest."], # el banco de la loma
]
# Que tan viejo suena.
const CORTE := 6500.0 # una cinta comun, no un telefono
const FUERZA := -1.0
const RUIDO := -28.0
const VAIVEN := 0.0034
const TIEMBLA := 0.0012
# Los tiempos del Walkman, en segundos; los mismos que sigue bolsillo.gd.
const TAPA := 0.55 # entra el casete
const TECLA_NUEVA := 1.85
const TECLA := 0.42

static var archivo := "user://music.cfg"
static var sonando := "" # id de lo que suena
static var casete := "" # el que quedo en el Walkman
static var volumen := 1.0 # la perilla del Walkman
static var sabe := false # ya abrio el Walkman alguna vez
static var _tengo := {}
static var _lado_b := {} # id -> true si quedo del lado B
static var _leido := ""

var radio: Radio
var marcha := 0.0 # 0 = quieto, 1 = a su velocidad
var _cancion: AudioStreamPlayer
var _ruido: AudioStreamPlayer
var _golpes: AudioStreamPlayer
var _anda := false
var _reloj := 0.0
var _falta := [] # [cuando, que hacer]
var _vuelve := -1.0 # hasta cuando rebobina
var _donde := {} # por donde quedo cada casete
var _corte := AudioEffectLowPassFilter.new()
var _azar := FastNoiseLite.new()
var _entra := 0.0 # el cabezal: la musica entra de a poco
var _sonaba := false # al empezar a volver atras
# La otra habitacion: en el titulo y en la pausa la musica se oye tapada.
const TAPADO := 520.0 # hasta que agudos pasan por la puerta
var lejos: Callable # dice si ahora se oye de lejos
var puerta := 1.0 # 1 = cerrada
var _pared := AudioEffectLowPassFilter.new()
var _cuarto := AudioEffectReverb.new()
# La del titulo: una cualquiera de las cinco, distinta cada vez. Tambien acompaña mientras se lee el album.
const FUERZA_TITULO := -5.0 # con la puerta abierta
const FUERZA_TAPADA := 2.0 # cerrada: sin los agudos suena mucho mas bajo
var leyendo: Callable # dice si ahora se esta mirando el album
var _se_va := 7.0 # cuanto tarda en irse: del titulo al valle, despacio
static var _ultima := ""
var _titulo: AudioStreamPlayer
var _en_titulo := false
var _titulo_a := 0.0

# ---------- cuales ----------
static func fila(id: String) -> Array:
	for f: Array in LISTA:
		if f[0] == id: return f
	return []

static func _leer() -> void:
	if _leido == archivo: return
	_leido = archivo
	_tengo = {}
	_lado_b = {}
	casete = ""
	var c := ConfigFile.new()
	c.load(archivo) # si no esta o esta roto, no se encontro nada
	for f: Array in LISTA:
		if c.get_value("found", f[0], false) is bool and c.get_value("found", f[0], false): _tengo[f[0]] = true
		var l: Variant = c.get_value("side", f[0], false)
		if l is bool and l: _lado_b[f[0]] = true
	var k: Variant = c.get_value("now", "tape", "")
	if k is String and _tengo.has(k): casete = k
	var v: Variant = c.get_value("now", "volume", 1.0)
	volumen = clampf(v, 0.0, 1.0) if (v is float or v is int) and is_finite(v) else 1.0
	sabe = c.get_value("now", "opened", false) is bool and c.get_value("now", "opened", false)

static func tiene(id: String) -> bool:
	_leer()
	return _tengo.has(id)

static func encontrar(id: String) -> void:
	_leer()
	_tengo[id] = true
	casete = id
	guardar()

## Los casetes vuelven a su lugar. La perilla y el lado de cada uno quedan como estaban.
static func olvidar() -> void:
	_leer()
	_tengo = {}
	casete = ""
	guardar()

static func guardar() -> void:
	var c := ConfigFile.new()
	for id: String in _tengo: c.set_value("found", id, true)
	for id: String in _lado_b: c.set_value("side", id, true)
	c.set_value("now", "tape", casete)
	c.set_value("now", "opened", sabe)
	c.set_value("now", "volume", volumen)
	var e := c.save(archivo)
	if e != OK: push_warning("could not save the music: " + error_string(e))

# ---------- los dos lados ----------
## El repositorio publico no trae las canciones: un casete sin su .ogg se encuentra y se pone igual, en silencio.
static func pista(ruta_: String) -> AudioStream:
	return load(ruta_) if ResourceLoader.exists(ruta_) else null

static func hay_b(id: String) -> bool:
	return ResourceLoader.exists("res://luna/musica/original/%s.ogg" % id)

static func en_b(id: String) -> bool:
	_leer()
	return _lado_b.has(id) and hay_b(id)

static func ruta(id: String) -> String:
	return "res://luna/musica/%s%s.ogg" % ["original/" if en_b(id) else "", id]

## Da vuelta el casete. Si es el que suena (o el que se esta frenando), el otro lado sigue en el mismo segundo.
func dar_vuelta(id: String) -> void:
	if not hay_b(id): return
	_leer()
	if _lado_b.has(id): _lado_b.erase(id)
	else: _lado_b[id] = true
	guardar()
	var s := _cancion.stream
	if s == null or s.resource_path.get_file().get_basename() != id: return
	var nueva: AudioStream = pista(ruta(id))
	var suena := _cancion.playing
	var en := _cancion.get_playback_position() + (AudioServer.get_time_since_last_mix() if suena and not _cancion.stream_paused else 0.0)
	_cancion.stream = nueva
	if suena: _cancion.play(clampf(en, 0.0, nueva.get_length() - 0.05)) # un lado puede ser unos segundos mas largo

# ---------- el sonido viejo ----------
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS # sigue mientras se mira el album
	_leer()
	sonando = ""
	_azar.frequency = 1.0
	_canal()
	poner_volumen(volumen)
	_cancion = _voz()
	_ruido = _voz()
	_golpes = _voz()
	_titulo = _voz()
	_titulo.bus = "Cuarto"
	_titulo.finished.connect(func() -> void: if _acompana(): _otra_del_titulo())
	_cancion.finished.connect(_termino)

func _exit_tree() -> void:
	sonando = ""

func _voz() -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.playback_type = AudioServer.PLAYBACK_TYPE_STREAM # en la web, si no, los canales no tienen efectos
	add_child(p)
	return p

## Cinta comun y auriculares de espuma: sin graves hondos, un poco saturado, los dos lados mezclados y tapado arriba.
func _canal() -> void:
	var c := Sonido.canal("Cuarto", "Mundo")
	while AudioServer.get_bus_effect_count(c) > 0: AudioServer.remove_bus_effect(c, 0)
	_pared.db = AudioEffectFilter.FILTER_18DB
	_cuarto.room_size = 0.42
	_cuarto.damping = 0.85
	_cuarto.hipass = 0.05
	for x: AudioEffect in [_pared, _cuarto]: AudioServer.add_bus_effect(c, x)
	_mover_puerta()
	var b := Sonido.canal("Walkman", "Cuarto")
	while AudioServer.get_bus_effect_count(b) > 0: AudioServer.remove_bus_effect(b, 0)
	var hp := AudioEffectHighPassFilter.new()
	hp.cutoff_hz = 120.0
	var d := AudioEffectDistortion.new()
	d.mode = AudioEffectDistortion.MODE_ATAN
	d.pre_gain = 8.0 # que la cinta sature un poco en los golpes
	d.drive = 0.30
	d.post_gain = 3.0 # este modo baja unos 9 dB: sin esto, al tope suena bajito
	d.keep_hf_hz = 20000.0
	var e := AudioEffectEQ6.new()
	for i in 6: e.set_band_gain_db(i, [-6.0, -1.0, 0.0, 1.5, 3.0, -4.0][i])
	_corte.cutoff_hz = CORTE
	_corte.db = AudioEffectFilter.FILTER_12DB
	var st := AudioEffectStereoEnhance.new()
	st.pan_pullout = 0.6
	for x: AudioEffect in [hp, d, e, _corte, st]: AudioServer.add_bus_effect(b, x)

## Cerrada pasan los graves y algo del eco del cuarto; abierta no toca nada.
func _mover_puerta() -> void:
	var c := AudioServer.get_bus_index("Cuarto")
	var k := smoothstep(0.0, 1.0, puerta)
	_pared.cutoff_hz = 18000.0 * pow(TAPADO / 18000.0, k)
	_cuarto.wet = 0.22 * k
	_cuarto.dry = 1.0 - 0.18 * k
	AudioServer.set_bus_volume_db(c, -2.5 * k)
	for i in 2: AudioServer.set_bus_effect_enabled(c, i, puerta > 0.0)

# ---------- la del titulo ----------
func empezar_titulo() -> void:
	_en_titulo = true
	_otra_del_titulo()

func dejar_titulo() -> void:
	_en_titulo = false
	_se_va = 7.0

func _acompana() -> bool: return _en_titulo or leyendo.is_valid() and leyendo.call()

func _otra_del_titulo() -> void:
	var cuales := LISTA.map(func(f: Array) -> String: return f[0]).filter(func(id: String) -> bool: return id != _ultima and ResourceLoader.exists("res://luna/musica/%s.ogg" % id))
	if cuales.is_empty(): return
	_ultima = cuales.pick_random()
	_titulo.stream = load("res://luna/musica/%s.ogg" % _ultima)
	_titulo_a = 0.0
	_titulo.volume_db = -80.0
	_titulo.play()

func _acompanar(dt: float) -> void:
	if lejos.is_valid():
		var va := 1.0 if lejos.call() else 0.0
		if va != puerta:
			puerta = move_toward(puerta, va, dt / (0.45 if va > 0.0 else 1.6))
			_mover_puerta()
	var acompana := _acompana()
	var suena := acompana and sonando == "" # un casete puesto a mano le gana
	if suena and not _titulo.playing: _otra_del_titulo()
	if not _titulo.playing: return
	if acompana and not _en_titulo: _se_va = 1.2 # al cerrar el album, enseguida
	_titulo_a = move_toward(_titulo_a, 1.0 if suena else 0.0, dt / (2.5 if suena else 0.8 if acompana else _se_va))
	_titulo.volume_db = lerpf(FUERZA_TITULO, FUERZA_TAPADA, puerta) + linear_to_db(maxf(_titulo_a * _titulo_a, 0.0001))
	if not acompana and _titulo_a <= 0.0:
		_titulo.stop()
		_titulo.stream = null

# ---------- volver atras ----------
func cuadro() -> Array: return [sonando, _cancion.get_playback_position() if _cancion.playing else Radio.segundo() if Radio.cual != "" else -1.0]

func frenar() -> void:
	_sonaba = _cancion.playing
	Radio.quieta = true
	for p: AudioStreamPlayer in [_cancion, _ruido, _titulo]: p.stream_paused = true

## La cinta sigue desde donde quedo, y toma velocidad de a poco.
func seguir_desde(q: Array) -> void:
	for p: AudioStreamPlayer in [_cancion, _ruido, _titulo]: p.stream_paused = false
	Radio.quieta = false
	if Radio.cual != "" and q.size() and q[0] == Radio.cual and q[1] >= 0.0:
		Radio.ir_a(q[1])
		marcha = 0.0
	if not _sonaba: return
	if q.size() and q[0] == sonando and q[1] >= 0.0: _cancion.play(q[1])
	marcha = 0.0
	_entra = 0.0

# ---------- poner y sacar ----------
## Pone un casete en el Walkman. entra = cuando se oye que entra (negativo = ya estaba puesto); tecla = cuando se aprieta.
func poner(id: String, entra := -1.0, tecla := TECLA) -> void:
	if fila(id).is_empty(): return
	_cortar()
	sonando = id
	casete = id
	guardar()
	if entra >= 0.0: _en(entra, func() -> void: _golpe("tapa", -13.0))
	_en(tecla, func() -> void: _golpe("tecla", -13.0))
	_en(tecla + 0.08, func() -> void: _arrancar(_donde.get(id, 0.0)))

func parar(tecla := TECLA) -> void:
	if sonando == "": return
	_falta.clear()
	_vuelve = -1.0
	_en(tecla, func() -> void:
		_golpe("salta", -13.0)
		_guardar_lugar()
		Radio.callar()
		_anda = false) # la cinta se frena sola, y con ella la voz
	sonando = ""

## Al principio de la cinta; si estaba sonando, sigue desde ahi.
func rebobinar() -> void:
	if casete == "": return
	_cortar()
	_donde.erase(casete)
	_vuelve = _reloj + 1.3
	_en(0.04, func() -> void: _golpe("tecla", -13.0))
	_en(1.3, func() -> void:
		_golpe("salta", -13.0)
		if sonando != "": _arrancar(0.0))

## A cuanto giran los carretes: para atras, muy rapido.
func carretes() -> float:
	return -8.0 if _reloj < _vuelve else marcha

func _en(t: float, que: Callable) -> void:
	_falta.append([_reloj + t, que])

func _golpe(cual: String, db: float) -> void:
	_golpes.stream = load("res://luna/musica/%s.wav" % cual)
	_golpes.volume_db = db
	_golpes.play()

func _arrancar(desde: float) -> void:
	var s: AudioStreamWAV = load("res://luna/musica/soplido.wav")
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_end = int(s.get_length() * s.mix_rate)
	_ruido.stream = s
	_cancion.stream = pista(ruta(sonando))
	for p: AudioStreamPlayer in [_ruido, _cancion]:
		p.bus = "Walkman"
		p.volume_db = -80.0
	_ruido.play()
	marcha = 0.0
	_entra = 0.0
	_anda = true
	_en(0.45, func() -> void:
		if _cancion.stream: _cancion.play(desde)
		else: Radio.poner(sonando, desde))

func _cortar() -> void:
	_falta.clear()
	_vuelve = -1.0
	_guardar_lugar()
	Radio.callar()
	_anda = false
	marcha = 0.0
	_cancion.stop()
	_ruido.stop()

func _guardar_lugar() -> void:
	if _cancion.playing: _donde[_cancion.stream.resource_path.get_file().get_basename()] = _cancion.get_playback_position()
	elif Radio.cual != "" and not fila(Radio.cual).is_empty(): _donde[Radio.cual] = Radio.segundo()

## YouTube llego al final de la cancion, no pudo, o le dijeron basta.
func termino_la_radio() -> void:
	var id := sonando
	parar(0.0)
	Radio.callar()
	_donde.erase(id)

## Se acabo: un rato de ruido y vuelve a empezar, hasta que alguien la pare.
func _termino() -> void:
	if not _anda: return
	_donde.erase(sonando)
	_en(1.6, func() -> void: _golpe("salta", -16.0))
	_en(2.6, func() -> void: _cancion.play())

func _notification(que: int) -> void:
	if _cancion == null: return
	if que == NOTIFICATION_APPLICATION_FOCUS_OUT and Radio.cual != "" and await radio.tocada(): return
	if que == NOTIFICATION_APPLICATION_FOCUS_OUT or que == NOTIFICATION_APPLICATION_FOCUS_IN:
		for p: AudioStreamPlayer in [_cancion, _ruido, _titulo]: p.stream_paused = que == NOTIFICATION_APPLICATION_FOCUS_OUT

# ---------- cada cuadro ----------
## La perilla: al tope suena como siempre, abajo de todo no suena.
func poner_volumen(v: float) -> void:
	volumen = clampf(v, 0.0, 1.0)
	var b := AudioServer.get_bus_index("Walkman")
	AudioServer.set_bus_volume_db(b, linear_to_db(maxf(volumen * volumen, 0.0001)))
	AudioServer.set_bus_mute(b, volumen <= 0.0)

## Cuanto tapan los auriculares lo de afuera: bajito, se vuelve a escuchar el lugar.
func auriculares() -> float:
	return marcha * volumen

func _process(dt: float) -> void:
	if _cancion.stream_paused: return
	_acompanar(minf(dt, 0.1))
	_reloj += dt
	for q: Array in _falta.duplicate():
		if _falta.has(q) and q[0] <= _reloj:
			_falta.erase(q)
			q[1].call()
	if not _ruido.playing: return
	marcha = move_toward(marcha, 1.0 if _anda else 0.0, dt / (0.35 if _anda else 0.55))
	if marcha <= 0.0 and not _anda: # termino de frenar
		_cortar()
		return
	if _cancion.playing: _entra = move_toward(_entra, 1.0, dt / 0.6)
	# El vaiven de la cinta. Y cada tanto se despega un poco del cabezal.
	var v := sin(_reloj * TAU / 2.3) + 0.45 * sin(_reloj * TAU / 0.83 + 1.0)
	var paso := 1.0 + VAIVEN * v * 0.7 + TIEMBLA * sin(_reloj * TAU * 6.3)
	var flojo := smoothstep(0.28, 0.55, _azar.get_noise_1d(_reloj * 0.7))
	_cancion.pitch_scale = maxf(paso * marcha, 0.05)
	_ruido.pitch_scale = maxf(marcha, 0.2)
	_cancion.volume_db = FUERZA + linear_to_db(maxf(marcha * _entra * (1.0 - 0.28 * flojo), 0.0001))
	_ruido.volume_db = RUIDO + linear_to_db(maxf(marcha, 0.0001)) if Radio.cual == "" else -80.0 # a esa no se le agrega nada
	_corte.cutoff_hz = CORTE * (1.0 - 0.45 * flojo)
