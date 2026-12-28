class_name Tiempo
extends Node
## Volver atras: guarda los ultimos segundos del mundo y los recorre al reves mientras se sostiene.
## Vuelve el mundo; quien mira se queda donde esta, con sus fotos y sus casetes.
## Lo que se oyo tambien se guarda, y suena de atras para adelante.

const MEMORIA := 30.0 # segundos
const PASO := 1.0 / 12.0 # cada cuanto se guarda un cuadro; en el medio se interpola
const LENTO := 1.3 # segundos del mundo por segundo, al empezar
const TOPE := 4.5
const RITMO := 22050.0 # del sonido al reves
const ADELANTO := 1500 # muestras listas de antemano: 0.07 s

var ritmo := 0.0 # segundos del mundo que vuelven por segundo
var vuelto := 0.0 # cuanto se volvio esta vez
var paso := 0.0 # y en este cuadro
var fuerza := 0.0 # 0 = todo normal, 1 = volviendo
var agotado := false # no queda nada mas atras
var _activo := false
var _hace := 0.0
var _cuadros: Array[Array] = [] # [cuando, ...], del mas viejo al mas nuevo
var _despues := [] # el cuadro que sigue al ultimo de la lista
var _corrido := 0.0
# El sonido.
var _oye := not OS.has_feature("web") # ahi los sonidos no pasan por los canales
var _oido: AudioEffectCapture
var _mundo := 0 # el canal
var _trozos: Array[PackedVector2Array] = []
var _largo := 0
var _trozo := PackedVector2Array()
var _i := 0.0
var _cabe := 0
var _reves := AudioStreamPlayer.new()
var _zumba := AudioStreamPlayer.new()
var _golpe := AudioStreamPlayer.new()

func _ready() -> void:
	RenderingServer.global_shader_parameter_set("corrido", 0.0)
	_mundo = Sonido.canal("Mundo")
	while AudioServer.get_bus_effect_count(_mundo) > 0: AudioServer.remove_bus_effect(_mundo, 0)
	AudioServer.set_bus_volume_db(_mundo, 0.0)
	if _oye:
		_oido = AudioEffectCapture.new()
		_oido.buffer_length = 0.5
		AudioServer.add_bus_effect(_mundo, _oido)
	var g := AudioStreamGenerator.new()
	g.mix_rate = RITMO
	g.buffer_length = 0.1
	_reves.stream = g
	var cinta := Sonido.canal("Cinta") # una casetera, no el mundo
	if AudioServer.get_bus_effect_count(cinta) == 0:
		var hp := AudioEffectHighPassFilter.new()
		hp.cutoff_hz = 180.0
		var lp := AudioEffectLowPassFilter.new()
		lp.cutoff_hz = 5200.0
		AudioServer.add_bus_effect(cinta, hp)
		AudioServer.add_bus_effect(cinta, lp)
	var z: AudioStreamWAV = load("res://luna/sonidos/atras.wav")
	z.loop_mode = AudioStreamWAV.LOOP_FORWARD
	z.loop_end = int(z.get_length() * z.mix_rate)
	_zumba.stream = z
	for p: AudioStreamPlayer in [_reves, _zumba, _golpe]:
		p.bus = "Cinta"
		add_child(p)

func _exit_tree() -> void:
	AudioServer.set_bus_volume_db(_mundo, 0.0)

func activo() -> bool: return _activo

## Segundos que se pueden volver.
func queda(ahora: float) -> float:
	return maxf(ahora - _cuadros[0][0], 0.0) if _cuadros.size() else 0.0

# ---------- para adelante ----------
func toca(ahora: float) -> bool: # es hora de guardar otro cuadro
	return _cuadros.is_empty() or ahora - _cuadros[-1][0] >= PASO

func guardar(cuadro: Array) -> void:
	_cuadros.append(cuadro)
	while _cuadros.size() > 2 and cuadro[0] - _cuadros[1][0] >= MEMORIA: _cuadros.pop_front()

func _escuchar() -> void:
	if not _oye: return
	var n := _oido.get_frames_available()
	if n <= 0: return
	_trozos.append(_oido.get_buffer(n))
	_largo += n
	while _largo > MEMORIA * AudioServer.get_mix_rate(): _largo -= _trozos.pop_front().size()

## Lo que se oyo en la pausa no cuenta.
func despejar() -> void:
	if _oye: _oido.clear_buffer()

# ---------- para atras ----------
func empezar(cuadro: Array) -> void:
	if _cuadros.is_empty() or cuadro[0] > _cuadros[-1][0]: guardar(cuadro)
	_activo = true
	_hace = 0.0
	vuelto = 0.0
	_despues = []
	if _oye:
		_reves.play()
		_cabe = 0
	_zumba.volume_db = -80.0
	_zumba.play()
	_sonar_golpe("tecla")

## Un cuadro. Devuelve si se esta volviendo; `paso` es cuanto.
func avanzar(dt: float, quiere: bool, ahora: float) -> bool:
	paso = 0.0
	if not _activo:
		agotado = false
		fuerza = move_toward(fuerza, 0.0, dt * 3.0)
		_escuchar()
		return false
	_hace += dt
	var resta := queda(ahora)
	agotado = resta < 0.04
	var va := 0.0
	if quiere and not agotado: va = minf(lerpf(LENTO, TOPE, smoothstep(0.5, 3.2, _hace)), 0.25 + resta * 3.0) # cerca del final frena
	ritmo = move_toward(ritmo, va, dt * (7.0 if va > 0.0 else 22.0))
	paso = minf(ritmo * dt, resta)
	vuelto += paso
	fuerza = move_toward(fuerza, 1.0, dt * 4.5)
	# TIME sigue para adelante: se le resta eso y lo que se vuelve.
	_corrido -= get_process_delta_time() + paso
	RenderingServer.global_shader_parameter_set("corrido", _corrido)
	AudioServer.set_bus_volume_db(_mundo, linear_to_db(maxf(1.0 - _hace * 9.0, 0.0001)))
	_sonar()
	if not quiere and ritmo <= 0.0: return false # falta soltar()
	return true

## El cuadro de antes, el de despues y cuanto entre los dos.
func buscar(ahora: float) -> Array:
	while _cuadros.size() > 1 and _cuadros[-1][0] > ahora: _despues = _cuadros.pop_back()
	var a: Array = _cuadros[-1]
	if _despues.is_empty(): _despues = a
	var entre: float = _despues[0] - a[0]
	return [a, _despues, clampf((ahora - a[0]) / entre, 0.0, 1.0) if entre > 0.0001 else 0.0]

func soltar() -> void:
	_activo = false
	ritmo = 0.0
	paso = 0.0
	_despues = []
	_reves.stop()
	_zumba.stop()
	if _i >= 1.0: # lo que quedo sin sonar sigue siendo lo ultimo que se oyo
		_trozos.append(_trozo.slice(0, int(_i)))
		_largo += int(_i)
	_trozo = PackedVector2Array()
	_i = 0.0
	despejar()
	AudioServer.set_bus_volume_db(_mundo, 0.0)
	_sonar_golpe("salta")

func _sonar_golpe(cual: String) -> void:
	_golpe.stream = load("res://luna/musica/%s.wav" % cual)
	_golpe.volume_db = -17.0
	_golpe.play()

func _sonar() -> void:
	var va := minf(ritmo, 1.0)
	_zumba.pitch_scale = 0.55 + 0.17 * ritmo
	_zumba.volume_db = -25.0 + linear_to_db(maxf(va * fuerza, 0.0001))
	if not _oye: return
	var sale := _reves.get_stream_playback() as AudioStreamGeneratorPlayback
	if sale == null: return
	var n := sale.get_frames_available()
	_cabe = maxi(_cabe, n)
	n -= _cabe - mini(ADELANTO, _cabe)
	if n <= 0: return
	var salto := ritmo * AudioServer.get_mix_rate() / RITMO
	var hay := PackedVector2Array()
	hay.resize(n)
	for j in n:
		_i -= salto
		while _i < 0.0:
			if _trozos.is_empty(): # silencio
				_i = 0.0
				_trozo = PackedVector2Array()
				break
			_trozo = _trozos.pop_back()
			_largo -= _trozo.size()
			_i += _trozo.size()
		if _trozo.is_empty(): break
		hay[j] = _trozo[mini(int(_i), _trozo.size() - 1)] * va
	sale.push_buffer(hay)
