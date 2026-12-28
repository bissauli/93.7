class_name Lapiz
## El lapiz de los menus: un trazo al pasar por una opcion y un garabato al elegirla.

static var mudo := false # cuando el que elige es el juego, no la mano
static var _pasa: AudioStreamPlayer
static var _elige: AudioStreamPlayer

static func pasar() -> void: _sonar(false)
static func elegir() -> void: _sonar(true)

static func _sonar(elige: bool) -> void:
	if mudo: return
	if not is_instance_valid(_pasa):
		_pasa = _voz(range(4).map(func(i: int) -> String: return "lapiz%d" % i), -19.0)
		_elige = _voz(["garabato"], -14.0)
	(_elige if elige else _pasa).play()

## Cuelga de la raiz: el garabato termina aunque el menu se vaya o el mundo se arme de nuevo.
static func _voz(cuales: Array, db: float) -> AudioStreamPlayer:
	var s := AudioStreamRandomizer.new()
	s.playback_mode = AudioStreamRandomizer.PLAYBACK_RANDOM_NO_REPEATS
	s.random_pitch = 1.08
	for c: String in cuales: s.add_stream(-1, load("res://luna/sonidos/%s.wav" % c))
	var p := AudioStreamPlayer.new()
	p.process_mode = Node.PROCESS_MODE_ALWAYS
	p.max_polyphony = 3
	p.stream = s
	p.volume_db = db
	(Engine.get_main_loop() as SceneTree).root.add_child(p)
	return p
