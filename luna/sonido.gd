class_name Sonido
extends Node
## Todo generado al arrancar: rio, viento, la caida al agua y unas notas sueltas.

const RITMO := 22050
const NOTAS := [0, 7, 12, 14, 16, 19, 16, 14] # re mayor abierto
var rio: AudioStreamPlayer
var viento: AudioStreamPlayer
var agua: AudioStreamPlayer
var aire: AudioStreamPlayer
var pip: AudioStreamPlayer
var paso: AudioStreamPlayer
var cuerdas: Array[AudioStreamPlayer] = []
var _nota := 0
var _falta := 0.0

func _ready() -> void:
	rio = _voz(_soplido(0.10, 0.45), -60)
	viento = _voz(_soplido(0.035, 0.12), -60)
	var pl := PackedFloat32Array()
	var fase := 0.0
	for i in int(RITMO * 0.5):
		var t := float(i) / RITMO
		fase += TAU * (260.0 + 520.0 * t / 0.5) / RITMO
		pl.append(sin(fase) * exp(-t * 11.0) * 0.5 + randf_range(-1, 1) * exp(-t * 45.0) * 0.25)
	agua = _voz(_onda(pl, false), -20)
	# La respiracion sigue la misma curva que el pecho (Cama.aire): se oye cuando el aire se mueve.
	# El pip del monitor es la misma nota con la que despues empieza la musica.
	var re := PackedFloat32Array()
	var a := 0.0
	var antes := 0.0
	for i in int(RITMO * Cama.LARGO):
		var t := float(i) / RITMO
		if i % 64 == 0:
			antes = (Cama.aire(t + 0.01) - Cama.aire(t - 0.01)) / 0.02
		var flujo := clampf(absf(antes) / 1.8, 0.0, 1.0)
		a = lerpf(a, randf_range(-1, 1), 0.06 + 0.10 * flujo if antes > 0.0 else 0.04 + 0.05 * flujo)
		re.append(a * pow(flujo, 0.8) * (1.2 if antes > 0.0 else 0.9))
	aire = _voz(_onda(re, true), -60)
	var pi_ := PackedFloat32Array()
	var pa := PackedFloat32Array()
	for i in int(RITMO * 0.22):
		var t := float(i) / RITMO
		pi_.append(sin(TAU * 587.33 * t) * 0.4 * minf(t * 300.0, 1.0) * clampf((0.13 - t) * 60.0, 0.0, 1.0))
		pa.append(randf_range(-1, 1) * exp(-t * 26.0) * 0.22 * minf(t * 60.0, 1.0))
	pip = _voz(_onda(pi_, false), -28)
	paso = _voz(_onda(pa, false), -27)
	var cu := PackedFloat32Array()
	for i in int(RITMO * 2.6):
		var t := float(i) / RITMO
		var f := TAU * 146.83 * t
		cu.append((sin(f) * exp(-t * 1.6) + 0.35 * sin(f * 2.0) * exp(-t * 2.8) + 0.12 * sin(f * 4.02) * exp(-t * 6.0)) * 0.5 * minf(t * 180.0, 1.0) * minf((2.6 - t) * 5.0, 1.0))
	var cuerda := _onda(cu, false)
	for i in 4:
		cuerdas.append(_voz(cuerda, -22))

func _soplido(corte: float, agudo: float) -> AudioStreamWAV:
	# Ruido filtrado con el final fundido sobre el principio, para que el bucle no se note.
	var largo := RITMO * 4
	var cola := RITMO
	var x := PackedFloat32Array()
	var a := 0.0
	var b := 0.0
	for i in largo + cola:
		a = lerpf(a, randf_range(-1, 1), agudo)
		b = lerpf(b, a, corte)
		x.append(b)
	var pico := 0.001
	for i in cola:
		var k := float(i) / cola
		x[i] = x[i] * sqrt(k) + x[largo + i] * sqrt(1.0 - k)
	x.resize(largo)
	for v in x:
		pico = maxf(pico, absf(v))
	for i in largo:
		x[i] *= 0.8 / pico
	return _onda(x, true)

func _onda(x: PackedFloat32Array, bucle: bool) -> AudioStreamWAV:
	var d := PackedByteArray()
	d.resize(x.size() * 2)
	for i in x.size():
		d.encode_s16(i * 2, int(clampf(x[i], -1, 1) * 32000))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RITMO
	s.data = d
	if bucle:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_end = x.size()
	return s

func _voz(s: AudioStream, db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.volume_db = db
	add_child(p)
	return p

## El aliento arranca en el mismo punto en que esta el pecho.
func respirar(fase: float, se_oye: bool) -> void:
	if se_oye and not aire.playing:
		aire.play(fposmod(fase, Cama.LARGO))
	elif not se_oye and aire.playing:
		aire.stop()

func empezar() -> void:
	rio.play()
	viento.play()

func avanzar(dt: float, soplo: float, musica: float, maquina: float, apagar: float) -> void:
	rio.volume_db = linear_to_db(maxf(0.04 * apagar * (1.0 - maquina), 0.0001))
	aire.volume_db = linear_to_db(maxf(0.07 * maquina * apagar, 0.0001))
	viento.volume_db = linear_to_db(maxf((0.012 + 0.06 * soplo) * apagar, 0.0001))
	_falta -= dt
	if musica > 0.05 and apagar > 0.2 and _falta <= 0.0:
		_falta = [0.75, 0.75, 1.5, 0.75, 0.75, 1.5, 0.75, 2.25][_nota % 8]
		_tocar(0.05 * musica * apagar)

## Una sola nota de la melodia, apenas: algo se cumplio.
func nota() -> void:
	_tocar(0.02)

func _tocar(fuerza: float) -> void:
	var c := cuerdas[_nota % cuerdas.size()]
	c.pitch_scale = pow(2.0, NOTAS[_nota % NOTAS.size()] / 12.0)
	c.volume_db = linear_to_db(fuerza)
	c.play()
	_nota += 1
