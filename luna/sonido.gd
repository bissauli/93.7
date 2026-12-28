class_name Sonido
extends Node
## Lo que suena en el planeta. Son grabaciones (luna/sonidos/CREDITOS.md) que corta luna/grabados.py.

const NOTAS := [0, 7, 12, 14, 16, 19, 16, 14] # re mayor abierto
const TOMAS := {"pasto": 5, "arena": 5, "madera": 5, "vado": 4, "trago": 5, "burbuja": 4, "burbujeo": 3, "levanta": 2, "apoya": 2, "mordida": 0, "ballena": 0, "arruga": 0, "desarruga": 0, "garabato": 0, "salpica": 0}
var rio: AudioStreamPlayer
var viento: AudioStreamPlayer
var hondo: AudioStreamPlayer # debajo del agua
var cuerdas: Array[AudioStreamPlayer] = []
var _nota := 0
var _tomas := {} # nombre -> grabaciones
var _ultima := {}
var _manos: Array[AudioStreamPlayer] = []
var _mano := 0
var _sube := 2.0 # segundos hasta las proximas burbujas

func _ready() -> void:
	canal("Mundo")
	rio = _voz(bucle("rio"), -60)
	viento = _voz(bucle("viento"), -60)
	hondo = _voz(bucle("hondo"), -80)
	for n: String in TOMAS:
		var van: Array[AudioStream] = []
		if TOMAS[n] == 0: van.append(load("res://luna/sonidos/%s.wav" % n))
		for i: int in TOMAS[n]: van.append(load("res://luna/sonidos/%s%d.wav" % [n, i]))
		_tomas[n] = van
	for i in 8: _manos.append(_voz(null, -20))
	var nota_de := load("res://luna/sonidos/nota.wav") as AudioStream
	for i in 4: cuerdas.append(_voz(nota_de, -22))

static func bucle(n: String) -> AudioStreamOggVorbis:
	var s: AudioStreamOggVorbis = load("res://luna/sonidos/%s.ogg" % n)
	s.loop = true
	return s

## Una de las tomas de eso, nunca la misma dos veces seguidas.
func suena(que: String, db: float, tono := 1.0) -> void:
	var van: Array[AudioStream] = _tomas[que]
	var k := randi() % van.size()
	if van.size() > 1 and k == _ultima.get(que, -1): k = (k + 1) % van.size()
	_ultima[que] = k
	var p := _manos[_mano]
	_mano = (_mano + 1) % _manos.size()
	p.stream = van[k]
	p.volume_db = db
	p.pitch_scale = tono * randf_range(0.94, 1.06)
	p.play()

## Un canal con ese nombre, que va a parar a otro. Los que ya estan se usan como estan.
static func canal(nombre: String, sale := "Master") -> int:
	var b := AudioServer.get_bus_index(nombre)
	if b < 0:
		b = AudioServer.bus_count
		AudioServer.add_bus(b)
		AudioServer.set_bus_name(b, nombre)
		AudioServer.set_bus_send(b, sale)
	return b

func _voz(s: AudioStream, db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.bus = "Mundo"
	p.volume_db = db
	add_child(p)
	return p

func empezar() -> void:
	rio.play()
	viento.play()

## bajo: 0 = al aire, 1 = debajo del agua.
func avanzar(soplo: float, lejos: float, apagar: float, bajo := 0.0) -> void:
	rio.volume_db = linear_to_db(maxf(0.10 * apagar * (1.0 - lejos), 0.0001))
	viento.volume_db = linear_to_db(maxf((0.020 + 0.10 * soplo) * apagar, 0.0001))
	hondo.volume_db = linear_to_db(maxf(0.10 * bajo, 0.0001))
	if bajo > 0.01 and not hondo.playing: hondo.play()
	elif bajo <= 0.01 and hondo.playing: hondo.stop()
	if bajo < 0.5: return
	_sube -= get_process_delta_time()
	if _sube < 0.0:
		_sube = randf_range(3.5, 9.0)
		suena("burbujeo", randf_range(-30.0, -24.0), randf_range(0.8, 1.1))

## Una sola nota de la melodia, apenas: algo se cumplio.
func nota() -> void:
	var c := cuerdas[_nota % cuerdas.size()]
	c.pitch_scale = pow(2.0, NOTAS[_nota % NOTAS.size()] / 12.0)
	c.volume_db = -28.0
	c.play()
	_nota += 1
