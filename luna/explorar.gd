extends Node3D
# El juego: el titulo sobre el planetita y despues el valle entero, sin apuro. El gesto es el mismo: sostener levanta la camara y soltar saca la foto.

const Menu := preload("res://luna/menu.gd")
const LUZ := Color(0.98, 0.92, 0.84)
const OJOS := 1.45
const DIA_ENTERO := 840.0 # segundos
const HUELLA := Vector3(0.36, Mundo.MUELLE_ALTO + 0.006, 0.55)
const APURO := 16.0 # sentada, el tiempo pasa mas rapido

var hora := 0.40 # 0.55 cae la tarde, 0.72 es de noche, 0.96 amanece
var yaw := 0.0
var pitch := 0.02
var vel := Vector3.ZERO
var reloj := 0.0
var sentada := false
var alza := 0.0
var zoom := 0.0
var foco := "" # lo de la lista que esta en la mira
var fotos := 0 # las de esta salida
var listo := false
var en_titulo := true # el mundo ya esta puesto detras del titulo: Explore no carga nada

var mundo: Valle
var mariposas: Mariposas
var peces: Peces
var sonido: Sonido
var ui: Pantalla
var visor: Visor
var musica: Musica
var bolsillo: Bolsillo
var brujula: Brujula
var guia := "" # la foto que falta y que se esta buscando
var menu: Menu
var tiempo: Tiempo
var tactil: Tactil
var radio: Radio
var alivio: Alivio
var rebobinado: Rebobinado
var cam: Camera3D
var _mira := Vector2(0, 0.02)
var _aire := Color(0.93, 0.915, 0.945, 0.0)
var _pasos := 0.0
var _apretado := 0.0 # hace cuanto se sostiene
var _con := "" # que empezo al apretar: "camara", "gesto" o nada
var _gesto := {} # lo que hay a mano
var _hecho := 0.0
var _baja: Tween # sentarse
var _de_pie := Vector3.ZERO # donde estaba antes de sentarse
var _sacando := false
var _queda := 0.0 # el ojo sigue un momento en el visor despues de sacar
var _zona := -1
var _vistas := {} # zonas ya nombradas
var _encontradas := {}
var _buscar := 0.0
var _tuvo_mouse := false
var _perdona := false
var _llegada: Tween # del titulo a los ojos de quien camina
var _nada := Node3D.new() # para las marcas que no son una cosa
var _clic: AudioStreamPlayer
var _motor: AudioStreamPlayer
var _ronroneo: AudioStreamPlayer
var _pajaro: AudioStreamPlayer
var _grillo: AudioStreamPlayer
var _canto := 4.0
var _voz := -9.0
var origen: Origen # la llegada, o la ida
var creditos: Creditos
var arrugado: Arrugado
var momentos: Momentos
var _se_deja := "" # la foto que queda para el que sigue
var _salio := Vector3.INF # de donde se empezo a caminar
var _camino := 0.0

func _ready() -> void:
	Tactil.mirar()
	Partidas.apartar()
	Partidas.leer()
	mundo = Valle.new()
	add_child(mundo)
	mariposas = Mariposas.new(mundo)
	mundo.add_child(mariposas)
	peces = Peces.new(mundo)
	mundo.add_child(peces)
	add_child(_nada)
	sonido = Sonido.new()
	add_child(sonido)
	_sonidos()
	musica = Musica.new()
	add_child(musica)
	tiempo = Tiempo.new()
	add_child(tiempo)
	cam = Camera3D.new()
	cam.fov = 62
	cam.near = 0.05
	cam.far = 400
	cam.position = Vector3(0.0, 4.5, 9.0) # alto: desde el suelo la curva taparia el rio
	cam.rotation = Vector3(-0.14, 0, 0)
	add_child(cam)
	ui = Pantalla.new()
	ui.color = LUZ
	add_child(ui)
	for c: Control in [ui.letras[0].get_parent(), ui.get("_mancha")]: # el titulo sube para dejarle lugar a los papelitos
		c.anchor_top = 0.215
		c.anchor_bottom = 0.215
	brujula = Brujula.new()
	add_child(brujula)
	visor = Visor.new()
	add_child(visor)
	visor.motor.connect(func() -> void: _motor.play())
	brujula.visible = false
	bolsillo = Bolsillo.new()
	add_child(bolsillo)
	rebobinado = Rebobinado.new()
	add_child(rebobinado)
	menu = Menu.new()
	add_child(menu)
	tactil = Tactil.new(self)
	add_child(tactil)
	alivio = Alivio.new(self)
	add_child(alivio)
	radio = Radio.new(self)
	add_child(radio)
	musica.radio = radio
	musica.lejos = menu.de_lejos
	musica.leyendo = func() -> bool: return menu.pagina == "fotos"
	menu.seguir.connect(seguir)
	menu.al_titulo.connect(salir)
	menu.explorar.connect(empezar)
	menu.otra_partida.connect(salir)
	menu.album.toca.connect(_del_album)
	menu.album.deja.connect(_irse)
	menu.album.guia.connect(_guiar)
	menu.saltear.connect(_saltear)
	menu.todas.connect(_todas)
	var mirada := Mirada.new()
	add_child(mirada)
	menu.mirar.connect(func() -> void: mirada.poner(Mirada.cual + 1))
	menu.estuche.musica = musica
	menu.estuche.visibility_changed.connect(_despejar)
	for f: Array in Fotos.LISTA:
		if Fotos.tiene(f[0]):
			_encontradas[f[0]] = true
			if f[2] < 6: brujula.vistas[f[2]] = true # donde ya hay una foto, ya se estuvo
	momentos = Momentos.new()
	_huellas()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if Partidas.despues == "nacer" and not Vuelta.visto:
		Partidas.despues = ""
		menu.ir("")
		ui.volar_titulo()
		ui.color = Pantalla.PAPEL
		_al_agua(true)
		return
	create_tween().tween_property(ui, "fundido", 0.0, 1.6).set_trans(Tween.TRANS_SINE)
	menu.ir("titulo")
	musica.empezar_titulo()
	if Partidas.despues != "jugar" and (Vuelta.visto or Fotos.cuantas() > 0): Radio.poner("pier") # si no, suena enseguida: al salir del agua
	match Partidas.despues:
		"jugar": empezar.call_deferred()
		"partidas": menu.abrir("partidas")
	Partidas.despues = ""

## Del titulo al valle: las letras se vuelan y la camara baja hasta donde se empieza a caminar.
func empezar() -> void:
	if not en_titulo or _llegada or origen: return
	if not Vuelta.visto and Fotos.cuantas() == 0:
		_nacer()
		return
	menu.ir("")
	_atrapar() # en la web solo se puede pedir durante el clic
	_perdona = true
	sonido.empezar()
	musica.dejar_titulo()
	if Radio.cual == "pier": Radio.callar()
	ui.volar_titulo()
	_llegada = create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	_llegada.tween_property(cam, "position", mundo.en(0, 9.0, OJOS), 1.6)
	_llegada.tween_property(cam, "rotation", Vector3(pitch, yaw, 0), 1.6)
	_llegada.tween_property(cam, "fov", 64.0, 1.6)
	_llegada.chain().tween_callback(func() -> void:
		en_titulo = false
		reloj = 0.0
		listo = true)

# ---------- el principio y el final ----------
## La primera vez en cada vuelta: del agua al muelle.
func _nacer() -> void:
	menu.ir("")
	musica.dejar_titulo()
	musica._se_va = 1.4
	ui.volar_titulo()
	ui.color = Pantalla.PAPEL
	_llegada = create_tween()
	_llegada.tween_property(ui, "fundido", 1.0, 1.6).set_trans(Tween.TRANS_SINE)
	_llegada.tween_callback(_al_agua)

func _al_agua(de_la_gota := false) -> void:
	origen = Origen.new(false, sonido)
	origen.de_la_gota = de_la_gota
	_solo_dibujo(true)
	add_child(origen)
	sonido.empezar()
	origen.llego.connect(_en_el_muelle)

## Mientras todo es dibujo, el valle no se pinta.
func _solo_dibujo(si: bool) -> void:
	en_titulo = false
	get_viewport().disable_3d = si
	for c: Node in [brujula, visor, bolsillo, rebobinado]: c.set("visible", not si)

func _en_el_muelle() -> void:
	origen.queue_free()
	origen = null
	Vuelta.llegar()
	_solo_dibujo(false)
	cam.position = mundo.en(0.0, 1.9, 0.0)
	cam.position.y = mundo.piso(cam.position) + OJOS
	yaw = 0.0
	pitch = 0.02
	_mira = Vector2(yaw, pitch)
	cam.rotation = Vector3(pitch, yaw, 0)
	cam.fov = 56.0
	alza = 1.0 # recien levantada: baja sola
	_queda = 0.9
	_perdona = true
	reloj = 0.0
	listo = true
	_atrapar()
	create_tween().tween_property(ui, "fundido", 0.0, 1.8).set_trans(Tween.TRANS_SINE)

func _saltear() -> void:
	get_tree().paused = false
	menu.ir("")
	if origen: origen.saltar()
	elif creditos: creditos.saltar()

## Con los dedos no hay mouse que atrapar.
func _atrapar() -> void:
	if not Tactil.hay: Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

## Se paso del mouse a los dedos, o al reves.
func cambio_de_manos() -> void:
	_tuvo_mouse = false
	brujula.acomodar()
	rebobinado.acomodar()

## La camara y el walkman dejaron su dibujo en las tablas. Cuando no falta ninguna foto, ahi se pueden volver a dejar.
func _huellas() -> void:
	var d := Huella.new()
	d.position = HUELLA
	mundo.add_child(d)
	mundo.sujetos_quietos.append(d)
	if _encontradas.size() == Fotos.LISTA.size(): _se_puede_dejar(d)

var _de_a_una := false # como en la web
## Solo en la version de prueba: las que faltan se llenan con los dibujos del juego. Las que ya estaban quedan.
func _todas() -> void:
	if not Partidas.truco: return
	var faltan := Fotos.LISTA.filter(func(f: Array) -> bool: return not Fotos.tiene(f[0]))
	var dibujo := func(i: int) -> Image: return (load("res://luna/vistas/%s.webp" % faltan[i][0]) as Texture2D).get_image()
	var hechas: Array[PackedByteArray] = []
	hechas.resize(faltan.size())
	if OS.has_feature("web") or _de_a_una: # hay un solo hilo y poca memoria: de a una, y contandolas
		for i in faltan.size():
			menu.revelar(i + 1, faltan.size())
			for k in 2: await get_tree().process_frame # que llegue a verse
			hechas[i] = (dibujo.call(i) as Image).save_webp_to_buffer(true, 0.92)
	elif faltan.size(): # comprimirlas de a una dejaba el juego quieto cuatro segundos
		var dibujos := range(faltan.size()).map(dibujo)
		WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(func(i: int) -> void: hechas[i] = dibujos[i].save_webp_to_buffer(true, 0.92), faltan.size(), -1, true))
	DirAccess.make_dir_recursive_absolute(Fotos.carpeta)
	var rollo := Fotos.rollo()
	var n := rollo[0].get_file().trim_prefix("photo_").to_int() if rollo.size() else 0
	for i in faltan.size():
		for donde: String in ["%s/photo_%05d.webp" % [Fotos.carpeta, n + i + 1], Fotos.archivo(faltan[i][0])]:
			var a := FileAccess.open(donde, FileAccess.WRITE)
			if a == null or not a.store_buffer(hechas[i]): push_warning("could not save the photo: " + donde)
		Fotos._vistas.erase(Fotos.archivo(faltan[i][0]))
	for f: Array in Fotos.LISTA:
		if not Fotos.tiene(f[0]): continue
		_encontradas[f[0]] = true
		if f[2] < 6: brujula.vistas[f[2]] = true
	if not Vuelta.visto: Vuelta.llegar()
	if guia != "": _buscar_foto("")
	if _encontradas.size() == Fotos.LISTA.size(): _se_puede_dejar(mundo.sujetos_quietos[0])
	menu.revelar(0, 0)
	menu.abrir("fotos")

func _se_puede_dejar(d: Node3D) -> void:
	if mundo.gestos.any(func(g: Dictionary) -> bool: return g.hace == "dejar"): return
	mundo.gestos.append({"en": d, "palabra": "put them back", "hace": "dejar"})

func _irse(id: String) -> void:
	_se_deja = id
	get_tree().paused = false
	menu.ir("")
	menu.album.guardar()
	menu.visible = false
	listo = false
	momentos.cerrar()
	musica.parar()
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	ui.color = Pantalla.PAPEL
	ui.marca = ""
	var tw := create_tween()
	tw.tween_property(ui, "fundido", 1.0, 1.8).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func() -> void:
		_solo_dibujo(true)
		origen = Origen.new(true, sonido)
		add_child(origen)
		origen.se_fue.connect(_ver_creditos))

func _ver_creditos() -> void:
	origen.queue_free()
	origen = null
	creditos = Creditos.new()
	creditos.ojo = cam
	creditos.actuar = _actuar
	add_child(creditos)
	creditos.termino.connect(_dejar_todo)
	creditos.otra_vez.connect(_otra_vez)

## La pantalla se arruga, y del punto final sale el que sigue: empieza sin pasar por el titulo.
func _otra_vez() -> void:
	if arrugado: return
	var im := get_viewport().get_texture().get_image() if DisplayServer.get_name() != "headless" else null
	arrugado = Arrugado.new(ImageTexture.create_from_image(im) if im else null, Vuelta.van() + 1)
	arrugado.sonido = sonido
	add_child(arrugado)
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	Radio.callar() # el papel y el teclado necesitan todo el lugar
	creditos._todo.visible = false
	creditos.set_process(false)
	arrugado.termino.connect(func() -> void:
		Partidas.despues = "nacer"
		salir())

## Recien aca se guarda: si algo se corta antes, no se perdio nada.
func _dejar_todo() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var e := Vuelta.dejar(_se_deja)
	if e != OK: push_warning("could not leave the planet: " + error_string(e))

## El valle vuelve a un momento grabado.
func _actuar(a: Array, b: Array, k: float) -> void:
	var ca: PackedFloat32Array = a[1]
	var cb: PackedFloat32Array = b[1]
	cam.position = Vector3(ca[0], ca[1], ca[2]).lerp(Vector3(cb[0], cb[1], cb[2]), k)
	cam.rotation = Vector3(lerp_angle(ca[4], cb[4], k), lerp_angle(ca[3], cb[3], k), 0)
	cam.fov = lerpf(ca[5], cb[5], k)
	hora = fposmod(a[2] + (fposmod(b[2] - a[2] + 0.5, 1.0) - 0.5) * k, 1.0)
	var ra: PackedFloat32Array = a[6]
	var rb: PackedFloat32Array = b[6]
	mundo.volver(mundo._reloj - lerpf(ra[0], rb[0], k), cam.position, a[3], b[3], k)
	mariposas._t = lerpf(ra[1], rb[1], k)
	mariposas.volver(0.0, cam.position, a[4], b[4], k)
	peces._t = lerpf(ra[2], rb[2], k)
	for i in peces._vuelta.size(): peces._vuelta[i] = lerpf(ra[3 + i], rb[3 + i], k)
	peces.volver(0.0, cam.position, a[5], b[5], k)
	_aire = Valle.AIRE[Valle.zona(Vector2(cam.position.x, cam.position.z))]
	_luz(0.0)

## Lo que hace falta para actuarlo de nuevo.
func _toma() -> Array:
	var r := PackedFloat32Array([mundo._reloj, mariposas._t, peces._t])
	r.append_array(PackedFloat32Array(peces._vuelta))
	return [PackedFloat32Array([cam.position.x, cam.position.y, cam.position.z, cam.rotation.y, cam.rotation.x, cam.fov, alza]), hora, mundo.cuadro(), mariposas.cuadro(), peces.cuadro(), r, tiempo.fuerza]

func _recordar(dt: float) -> void:
	momentos.vivir(dt, _toma)
	var p := cam.position
	if _salio == Vector3.INF: _salio = p
	_camino += vel.length() * dt
	if _camino > 1.2: momentos.marcar("steps", 2.0, 6.0)
	if maxf(absf(p.x - _salio.x), absf(p.z - _salio.z)) >= Valle.LADO - 6.0: momentos.marcar("around", 6.0, 3.0)
	if tiempo.activo() and tiempo.vuelto > 0.6: momentos.marcar("rewind", 2.2, 5.0)

func _exit_tree() -> void:
	if momentos and creditos == null: momentos.cerrar()
	get_viewport().disable_3d = false

# ---------- sonidos de aca ----------
func _sonidos() -> void:
	_clic = sonido._voz(load("res://luna/sonidos/disparo.wav"), -14) # una Polaroid de verdad
	_motor = sonido._voz(load("res://luna/sonidos/motor.wav"), -13)
	_ronroneo = sonido._voz(load("res://luna/sonidos/ronroneo.wav"), -14)
	_pajaro = sonido._voz(load("res://luna/sonidos/pajaro.wav"), -30)
	_grillo = sonido._voz(Sonido.bucle("grillos"), -80)

func _ambiente(dt: float, noche: float) -> void:
	var va := 1.0 - ui.fundido
	_grillo.volume_db = linear_to_db(maxf(0.075 * noche * va, 0.0001))
	if noche > 0.02 and not _grillo.playing: _grillo.play()
	elif noche <= 0.02 and _grillo.playing: _grillo.stop()
	_canto -= dt
	if _canto < 0.0:
		_canto = randf_range(9.0, 26.0)
		if noche < 0.3 and va > 0.5:
			_pajaro.pitch_scale = randf_range(0.88, 1.10)
			_pajaro.volume_db = randf_range(-36.0, -27.0)
			_pajaro.play()

# ---------- la hora ----------
func es_de_noche() -> bool:
	return _dia() < 0.35

func _dia() -> float:
	return 1.0 - smoothstep(0.64, 0.73, hora) * (1.0 - smoothstep(0.92, 0.99, hora))

func _tarde() -> float:
	return smoothstep(0.47, 0.61, hora) * (1.0 - smoothstep(0.67, 0.73, hora)) + 0.6 * smoothstep(0.92, 0.97, hora) + 0.6 * smoothstep(0.08, 0.0, hora)

func _luz(dt: float) -> void:
	hora = fposmod(hora + dt / DIA_ENTERO * (APURO if sentada and alza < 0.1 else 1.0), 1.0)
	var dia := _dia()
	var tarde := _tarde()
	var w := Valle.pesos(Vector2(cam.position.x, cam.position.z))
	var aire := Color(0, 0, 0, 0)
	for i in 6: aire += Valle.AIRE[i] * w[i]
	_aire = _aire.lerp(aire, 1.0 - exp(-1.2 * dt))
	mundo.poner("clima", _aire)
	mundo.poner("tarde", tarde)
	mundo.poner_cosas("clima", _aire)
	mundo.poner_cosas("tarde", tarde)
	# De noche las nubes se corren solas: aca la luna no esta tapada.
	var nubes: Array[Vector3] = []
	for i in 8:
		var lado := -1.0 if i % 2 else 1.0
		nubes.append(Vector3(Mundo.LUNA_LADO + lado * (0.52 + 0.19 * i) + sin(reloj * 0.01 + i) * 0.03, 0.20 + 0.06 * (i % 3), 0.12 + 0.02 * (i % 3)))
	mundo.poner("nubes", nubes)
	var brisa := 0.10 + 0.10 * sin(reloj * 0.23)
	mundo.avanzar(1.0 - dia, dia, cam.position)
	var lejos_del_rio := smoothstep(6.0, 34.0, mundo.al_rio(cam.position))
	sonido.avanzar(brisa, lejos_del_rio * 0.93, (1.0 - ui.fundido) * (1.0 - 0.55 * musica.auriculares()))
	_ambiente(dt, 1.0 - dia)

# ---------- que hay en la mira ----------
## [lugar, radio] de algo de la lista, o vacio si ahora no esta.
func donde(id: String) -> Array:
	if id.begins_with("fly"):
		var p := mariposas.mirada(id.trim_prefix("fly").to_int(), cam)
		return [p, 0.17] if p != Vector3.INF else []
	if id.begins_with("fish"):
		return peces.mirado(id.trim_prefix("fish").to_int(), cam)
	if id == "school":
		return [cam.position - cam.global_basis.z * 8.0, 3.0] if peces.juntos(cam, cos(deg_to_rad(cam.fov * 0.5 * Visor.CUADRO))) >= 6 else []
	if id == "moon":
		return [cam.position + mundo.luna_dir * 60.0, 60.0 * 0.088] if es_de_noche() else []
	if id == "fireflies" and not es_de_noche() or id == "deer" and not mundo.se_ve_la_cierva() or not mundo.sujetos.has(id):
		return []
	var s: Array = mundo.sujetos[id]
	return [mundo.visto((s[0].global_position + (Vector3(0, 1.1, 0) if id == "deer" else Vector3.ZERO)) if s[0] is Node3D else s[0]), s[1]]

func _tapado(p: Vector3) -> bool: # por una loma o por el horizonte
	for i in range(1, 8):
		var q := Mundo.enderezar(cam.position.lerp(p, i / 8.0), cam.position)
		if mundo.altura(q.x, q.z) > q.y + 0.15: return true
	return false

## 0 = no sale en la foto; mas = mejor encuadrado.
func encuadre(id: String) -> float:
	var s := donde(id)
	if s.is_empty(): return 0.0
	var q := cam.global_transform.affine_inverse() * (s[0] as Vector3)
	if q.z > -0.1: return 0.0
	var alto := tan(deg_to_rad(cam.fov * 0.5)) * Visor.CUADRO # medio lado de la foto a un metro
	var fuera := maxf(absf(q.x), absf(q.y + alto * 0.025 * q.z)) / (-q.z * alto)
	var ocupa: float = s[1] / (-q.z * alto)
	if fuera > 0.72 or ocupa < 0.13 and id != "moon" or ocupa < 0.06: return 0.0
	if id not in ["moon", "school"] and _tapado(s[0]): return 0.0
	return (1.05 - fuera) * minf(ocupa * 1.8, 1.0)

func buscar_foco() -> String:
	var mejor := ""
	var a := 0.0
	for f: Array in Fotos.LISTA:
		var e := encuadre(f[0])
		if e > 0.0 and not _encontradas.has(f[0]): e += 2.0 if f[0] == guia else 1.0 # primero lo que falta
		if e > a:
			a = e
			mejor = f[0]
	return mejor

func _buscar_cerca() -> void: # camaritas sobre lo que falta
	mundo.sujetos_quietos[0].position = mundo.cerca(HUELLA) # en la copia del muelle que se tiene cerca
	visor.cerca.clear()
	for f: Array in Fotos.LISTA:
		var id: String = f[0]
		if _encontradas.has(id) or id in ["school", "moon"]: continue
		var s := donde(id)
		if s.is_empty(): continue
		var alcance: float = clampf(s[1] * 7.0, 5.0, 24.0)
		var d := cam.position.distance_to(s[0])
		if d < alcance and not _tapado(s[0]):
			var alto: float = maxf(s[1] * 0.9, 0.22)
			visor.cerca[id] = [(s[0] as Vector3) + Vector3(0, alto, 0), smoothstep(alcance, alcance * 0.65, d)]
	if guia != "": # la que se busca se ve de mas lejos
		var q := _adonde(guia)
		if guia != "moon": q = mundo.visto(q)
		var d := cam.position.distance_to(q)
		var ahora := es_de_noche() if guia in ["moon", "fireflies"] else mundo.se_ve_la_cierva() if guia == "deer" else true
		if ahora and d < 70.0 and (guia == "moon" or not _tapado(q)): visor.cerca[guia] = [q + Vector3(0, 0.0 if guia in ["moon", "school"] else 0.35, 0), smoothstep(70.0, 58.0, d) if guia != "moon" else 1.0]
	visor.cintas.clear()
	for g in mundo.gestos:
		if g.hace == "dejar": # se ve de lejos: es lo unico que queda
			var q := mundo.visto(g.en.global_position)
			var l := cam.position.distance_to(q)
			if l < 60.0 and not _tapado(q + Vector3(0, 0.6, 0)): visor.cerca["dejar"] = [q + Vector3(0, 0.55, 0), smoothstep(60.0, 45.0, l) * smoothstep(1.3, 2.3, l)]
		if g.hace != "cinta": continue
		var p := mundo.visto(g.en.global_position)
		var d := cam.position.distance_to(p)
		if d < 15.0 and not _tapado(p): visor.cintas[g.id] = [p + Vector3(0, 0.42, 0), smoothstep(15.0, 11.0, d) * smoothstep(1.4, 2.4, d)]

# ---------- sostener y soltar ----------
func sostiene() -> bool:
	return Input.is_action_pressed("sostener") and not _perdona

func bajar_camara() -> void: # sin sacar la foto
	_con = ""
	_apretado = 0.0
	_perdona = true

func _mano(dt: float) -> void:
	if _perdona and not Input.is_action_pressed("sostener"): _perdona = false
	var va := sostiene()
	if va and _apretado == 0.0 and not _sacando:
		_con = "gesto" if _gesto.size() else "camara"
		_hecho = 0.0
	if va: _apretado += dt
	_queda = maxf(_queda - dt, 0.0)
	alza = move_toward(alza, 1.0 if va and _con == "camara" and _apretado > 0.12 or _queda > 0.0 else 0.0, dt * 2.8)
	if _con == "gesto":
		_hecho = _hecho + dt if va and _gesto.size() else 0.0
		if _hecho > 0.4:
			_con = "hecho"
			_hacer(_gesto)
	if not va and _apretado > 0.0:
		if _con == "camara" and alza > 0.85: sacar()
		_con = ""
		_hecho = 0.0
		_apretado = 0.0
	if alza <= 0.0: zoom = 0.0
	_buscar -= dt
	if _buscar < 0.0:
		_buscar = 0.12
		_buscar_cerca()
		foco = buscar_foco() if alza > 0.5 else ""
	bolsillo.alto = alza > 0.1
	bolsillo.marcha = musica.carretes()
	visor.alza = alza
	visor.zoom = zoom
	visor.hay = foco != ""
	visor.nuevo = foco != "" and not _encontradas.has(foco)
	visor.aviso = ("tap the camera" if tactil.armada else "let go") if fotos == 0 and _encontradas.is_empty() and visor.nuevo else ""
	_marcas()

func _marcas() -> void:
	var tenia := _gesto if _con == "gesto" else {} # lo que ya se esta agarrando no se cambia por lo de al lado, aunque se meza
	_gesto = {}
	var mejor := 0.80
	if alza < 0.05 and not _sacando and not (sentada and Input.get_vector("izquierda", "derecha", "adelante", "atras") == Vector2.ZERO and _hecho > 0.0):
		for g in mundo.gestos:
			if sentada and g.hace == "sentarse" or mundo.espera(g): continue
			var p: Vector3 = mundo.visto(g.en.global_position if g.en is Node3D else g.en)
			var d := p - cam.position
			var a := -cam.global_basis.z.dot(d.normalized()) + (0.25 if tenia.size() and is_same(g, tenia) else 0.0) + (0.3 if g.hace == "cinta" and d.length() < 2.3 else 0.0) # el casete, antes que el asiento
			if d.length() < 2.3 and a > mejor:
				mejor = a
				_gesto = g
	if _con == "camara": _gesto = {}
	var palabra := ""
	if _gesto.size():
		palabra = _gesto.palabra
		ui.marca_en = _gesto.en.global_position if _gesto.en is Node3D else mundo.cerca(_gesto.en)
		ui.marca_lleno = clampf(_hecho / 0.4, 0.0, 1.0)
	elif _encontradas.is_empty() and fotos == 0 and alza < 0.05 and not tactil._falta_aprender(): # la primera vez se dice; despues alcanza con la camarita
		var a := 0.0
		for id: String in visor.cerca:
			if visor.cerca[id][1] > a and not cam.is_position_behind(visor.cerca[id][0]):
				a = visor.cerca[id][1]
				palabra = "take a photo"
				ui.marca_en = Mundo.enderezar(visor.cerca[id][0], cam.position) # la pantalla la vuelve a curvar
		ui.marca_lleno = 0.0
	if ui.marca != palabra:
		ui.resalta = _gesto.en if _gesto.size() and _gesto.en is Node3D else _nada
		ui.marca = palabra

func _hacer(g: Dictionary) -> void:
	sonido.nota()
	match g.hace:
		"dejar":
			if _frenar(): menu.ir("dejar")
		"sentarse":
			momentos.marcar("sit", 2.5, 5.0)
			if not sentada: _de_pie = cam.position
			sentada = true
			vel = Vector3.ZERO
			_baja = create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
			_baja.tween_property(cam, "position", mundo.cerca(g.ojos), 1.2)
			yaw = wrapf(yaw, -PI, PI)
			_mira.x = yaw
			_baja.tween_property(self, "yaw", yaw + angle_difference(yaw, g.giro), 1.4)
			_baja.tween_property(self, "pitch", 0.03, 1.4)
		"cinta":
			mundo.levantar(g)
			momentos.marcar("tape", 3.0, 4.0)
			_encontrar(g.id)
			musica.poner(g.id, Musica.TAPA, Musica.TECLA_NUEVA) # al Walkman, y a escuchar
			bolsillo.sacar(g.id, "" if Musica.sabe or Tactil.hay else menu.nombre(menu.teclas.walkman[0]))
		"ballena":
			mundo.abrir_boca()
			sonido.suena("ballena", -9.0)
			momentos.marcar("whale", 2.0, 5.0)
		"gato":
			momentos.marcar("cat", 3.0, 4.0)
			_ronroneo.play()

func _encontrar(id: String) -> void:
	Musica.encontrar(id)
	var f := Musica.fila(id)
	ui.verso(f[1], 3.6)
	ui.voz(f[3], Pantalla.CIRUELA, 3.6)

## El Walkman en la mano: se mira, se maneja y se le cambia el casete.
func sacar_walkman() -> void:
	if not _frenar(): return
	Musica.sabe = true
	Musica.guardar()
	menu.ir("walkman")

## Lo dibujado encima del mundo se corre mientras hay algo en la mano.
func _despejar() -> void:
	var libre: bool = not menu.estuche.visible
	for c: Node in [brujula, visor, ui._verso, ui._voz, ui._dibujo]: c.set("visible", libre)
	if not libre: bolsillo.guardar()

## Un toque en el album: suena ahi mismo.
func _del_album(id: String) -> void:
	if Musica.sonando == id: musica.parar()
	else:
		musica.poner(id)
		if Radio.hay(): menu.abrir("walkman") # en la web la musica se ve: al lado del Walkman hay lugar

# ---------- hacia una que falta ----------
## Se elige en el album y se cierra: la brujula muestra para donde queda. Elegirla otra vez la suelta.
func _guiar(id: String) -> void:
	_buscar_foto("" if guia == id else id)
	if listo and get_tree().paused: seguir()

func _buscar_foto(id: String) -> void:
	guia = id
	menu.album.guiando = id
	if id == "": brujula.buscar("")
	else: brujula.buscar(Fotos.fila(id)[1], Fotos.vista(id))

## Donde esta ahora, en el mapa. De dia no hay luna: hasta la noche, el banco de la colina.
func _adonde(id: String) -> Vector3:
	if id == "moon" and es_de_noche(): return cam.position + mundo.luna_dir * 60.0
	if id == "school": return peces.mas_cerca(-1, cam.position)
	if id.begins_with("fly"): return mariposas.mas_cerca(id.trim_prefix("fly").to_int(), cam.position)
	if id.begins_with("fish"): return peces.mas_cerca(id.trim_prefix("fish").to_int(), cam.position)
	var s: Array = mundo.sujetos["bench" if id == "moon" else id]
	return s[0].global_position if s[0] is Node3D else s[0]

func sacar() -> void:
	if _sacando: return
	_sacando = true
	_queda = 0.28
	foco = buscar_foco()
	var id := foco
	var nueva := id != "" and not _encontradas.has(id)
	for c: Control in [ui._verso, ui._voz, ui._dibujo]: c.visible = false
	visor.visible = false
	tactil.visible = false
	rebobinado.visible = false # que la cinta no salga en la foto
	var im: Image
	if DisplayServer.get_name() == "headless": # sin pantalla no hay imagen: alcanza para probar el resto
		await get_tree().process_frame
		im = Image.create(64, 64, false, Image.FORMAT_RGB8)
		im.fill(Color(0.8, 0.7, 0.9))
	else:
		await RenderingServer.frame_post_draw
		im = get_viewport().get_texture().get_image()
		var t := Vector2(im.get_size())
		var r := visor.marco()
		var k := t.y / visor._dibujo.size.y
		var l := int(r.size.y * k)
		im = im.get_region(Rect2i(int((t.x - l) * 0.5), int(r.position.y * k), l, l))
		im.convert(Image.FORMAT_RGB8)
		if l > 900: im.resize(900, 900, Image.INTERPOLATE_LANCZOS)
	for c: Control in [ui._verso, ui._voz, ui._dibujo]: c.visible = true
	visor.visible = true
	tactil.visible = true
	rebobinado.visible = true
	_clic.play()
	fotos += 1
	momentos.marcar("photo", 4.5, 2.0)
	if id != "": momentos.marcar("p_" + id, 4.6, 0.1)
	var e := Fotos.guardar(im, id)
	var f := Fotos.fila(id)
	cam.fov *= 0.965
	visor.letra = "" if menu.sabe_album or Tactil.hay else menu.nombre(menu.teclas.album[0])
	visor.disparar(ImageTexture.create_from_image(im), f[1] if f.size() else " ")
	if e != OK:
		ui.voz("The photo couldn't be saved (%s)." % error_string(e), Pantalla.CIRUELA, 4.0)
	elif nueva:
		_encontradas[id] = true
		if id == guia: _buscar_foto("")
		sonido.nota()
		if _encontradas.size() == Fotos.LISTA.size():
			ui.voz("That's all of it. The camera was waiting on the dock.", Pantalla.CIRUELA, 7.0)
			_se_puede_dejar(mundo.sujetos_quietos[0])
		else:
			ui.voz(f[3], Pantalla.CIRUELA, 3.6)
	_sacando = false

# ---------- moverse ----------
func _unhandled_input(e: InputEvent) -> void:
	if en_titulo: return
	if e.is_action_pressed("ui_cancel"):
		pausar()
	elif not listo: return
	elif e.is_action_pressed("walkman") and not e.is_echo():
		sacar_walkman()
	elif e.is_action_pressed("album") and not e.is_echo():
		sacar_album()
	elif e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		girar(e.relative)
	elif e is InputEventMouseButton and e.pressed and not Tactil.hay:
		if e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and alza > 0.2:
			zoom = clampf(zoom + (0.12 if e.button_index == MOUSE_BUTTON_WHEEL_UP else -0.12), 0.0, 1.0)
		elif Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			_perdona = true

func girar(r: Vector2) -> void:
	r *= menu.mouse * 0.0021 * cam.fov / 64.0
	yaw -= r.x
	pitch = clampf(pitch - r.y, -1.35, 1.35)

func _caminar(dt: float) -> void:
	_mira = _mira.lerp(Vector2(yaw, pitch), 1.0 - exp(-(24.0 - 12.0 * alza) * dt))
	cam.rotation = Vector3(_mira.y, _mira.x, 0)
	cam.fov = lerpf(cam.fov, lerpf(lerpf(64.0, 56.0, alza), 20.0, zoom * alza) - 4.0 * tiempo.fuerza, 1.0 - exp(-9.0 * dt))
	var i := Vector2.ZERO if tiempo.activo() else Input.get_vector("izquierda", "derecha", "adelante", "atras") # mientras vuelve, se queda quieta
	if sentada:
		if i.length() > 0.5 and _con != "camara":
			sentada = false
			_parar()
		else:
			return
	var rapido := lerpf(4.9 if Input.is_action_pressed("correr") else 2.7, 1.3, alza)
	vel = vel.lerp(Basis(Vector3.UP, yaw) * Vector3(i.x, 0, i.y) * rapido, 1.0 - exp(-6.0 * dt))
	var antes := cam.position
	var p := mundo.acomodar(antes + vel * dt, antes)
	var paso := Vector2(p.x - antes.x, p.z - antes.z).length()
	_pasos += paso
	if _pasos > 0.85:
		_pasos = 0.0
		sonido.suena("madera" if mundo.de_madera(p) else "pasto", -20.0 if mundo.de_madera(p) else -22.0)
	p.y = lerpf(antes.y, mundo.piso(p) + OJOS + absf(sin(_pasos / 0.85 * PI)) * 0.035 * (1.0 - alza), 1.0 - exp(-9.0 * dt))
	cam.position = p

## Al levantarse del asiento se queda al lado, no adentro.
func _parar() -> void:
	if _baja: _baja.kill()
	cam.position = mundo.acomodar(cam.position, _de_pie) # si el asiento da al agua, vuelve a donde estaba

# ---------- volver atras ----------
func _cuadro() -> Array:
	return [reloj, hora, mundo.cuadro(), mariposas.cuadro(), peces.cuadro(), musica.cuadro()]

func _quiere_volver() -> bool: # con la camara en la mano no
	return Input.is_action_pressed("rebobinar") and alza <= 0.0 and _hecho <= 0.0 and not _sacando

## Un cuadro del mundo para atras. Devuelve si se esta volviendo.
func _volver(dt: float) -> bool:
	var quiere := _quiere_volver()
	if quiere and not tiempo.activo():
		tiempo.empezar(_cuadro())
		musica.frenar()
	var va := tiempo.avanzar(dt, quiere, reloj)
	if not tiempo.activo(): return false
	if not va:
		_soltar_tiempo()
		return false
	var d := tiempo.paso
	reloj -= d
	var q := tiempo.buscar(reloj)
	var a: Array = q[0]
	var b: Array = q[1]
	var k: float = q[2]
	hora = fposmod(a[1] + (fposmod(b[1] - a[1] + 0.5, 1.0) - 0.5) * k, 1.0) # puede cruzar la medianoche
	mundo.volver(d, cam.position, a[2], b[2], k)
	mariposas.volver(d, cam.position, a[3], b[3], k)
	peces.volver(d, cam.position, a[4], b[4], k)
	mundo.arbol.petalos.speed_scale = 0.0 # los petalos no saben volver: esperan en el aire
	# Lo que se estaba por hacer se olvida.
	_perdona = true
	_con = ""
	_apretado = 0.0
	_gesto = {}
	ui.marca = ""
	visor.aviso = ""
	visor.cerca.clear()
	visor.cintas.clear()
	return true

## El mundo sigue su curso desde aca. Por un rato nadie se asusta: hay tiempo de sacar la foto.
func _soltar_tiempo() -> void:
	musica.seguir_desde(tiempo.buscar(reloj)[0][5])
	tiempo.soltar()
	mundo.arbol.petalos.speed_scale = 1.0
	mundo.calma = 4.0
	mariposas.calma = 4.0

func _process(dt: float) -> void:
	dt = minf(dt, 0.1 if Tactil.hay else 0.05)
	if origen or creditos: # el valle espera
		var suena := 0.0
		if origen: suena = 0.0 if origen._paso in ["comer", "aguada"] else 1.0 - origen.tapa
		sonido.avanzar(0.08, 0.0, suena, origen.hondo() if origen else 0.0)
		return
	if en_titulo: # el mundo vive, pero todavia no hay nadie caminando
		reloj += dt
		mundo.vivir(dt, cam.position)
		mariposas.vivir(dt, cam.position, 0.0)
		peces.vivir(dt, cam.position)
		hora = 0.40
		_luz(dt)
		return
	if OS.has_feature("web"): # Esc suelta el mouse sin avisarle al juego
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED: _tuvo_mouse = true
		elif _tuvo_mouse:
			_tuvo_mouse = false
			pausar()
	var vuelve := _volver(dt)
	_caminar(dt)
	if not vuelve:
		reloj += dt
		mundo.vivir(dt, cam.position)
		mariposas.vivir(dt, cam.position, vel.length())
		peces.vivir(dt, cam.position)
		_mano(dt)
	_luz(0.0 if vuelve else dt)
	if not vuelve and tiempo.toca(reloj): tiempo.guardar(_cuadro())
	_recordar(dt)
	rebobinado.vivir(dt, tiempo, tiempo.queda(reloj) / Tiempo.MEMORIA)
	# La brujula se guarda al levantar la camara.
	if guia != "":
		var q := _adonde(guia)
		brujula.hacia_la_foto(Valle.corta(Vector2(q.x - cam.position.x, q.z - cam.position.z)), cam.rotation.y, dt)
	brujula.vivir(dt, Vector2(cam.position.x, cam.position.z), cam.rotation.y, (1.0 - ui.fundido) * (1.0 - smoothstep(0.0, 0.5, alza)), _dia(), _tarde())
	var z := brujula.zona
	if z != _zona and reloj > 2.5:
		_zona = z
		brujula.vistas[z] = true
		if not _vistas.has(z):
			_vistas[z] = true
			ui.verso(Valle.NOMBRES[z], 2.6)

# ---------- pausa ----------
func _notification(que: int) -> void:
	if (que == NOTIFICATION_APPLICATION_FOCUS_OUT or que == NOTIFICATION_WM_WINDOW_FOCUS_OUT) and (listo or origen or creditos):
		if radio == null or not await radio.tocada(): pausar()

func pausar() -> void:
	if origen or creditos:
		if get_tree().paused or creditos and creditos._listo or origen and origen._saltar: return
		get_tree().paused = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		menu.ir("pausa_dibujo")
	elif _frenar(): menu.ir("pausa")

## El album en la mano, sin pasar por la pausa: al cerrarlo se sigue donde se estaba.
func sacar_album() -> void:
	if not _frenar(): return
	if not menu.sabe_album:
		menu.sabe_album = true
		menu.guardar()
	menu.ir("fotos")

func _frenar() -> bool:
	if not listo or get_tree().paused: return false
	if tiempo.activo(): _soltar_tiempo()
	menu.album.es_noche = es_de_noche()
	rebobinado.cortar()
	_con = ""
	_apretado = 0.0
	_queda = 0.0
	alza = 0.0
	visor.alza = 0.0
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	return true

func seguir() -> void:
	menu.ir("")
	tiempo.despejar()
	get_tree().paused = false
	if origen or creditos:
		if origen == null or origen.irse: Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
		return
	_tuvo_mouse = false
	_perdona = true
	_atrapar()

func salir() -> void: # al titulo: el valle se arma de nuevo, como recien abierto
	listo = false
	set_process(false)
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().reload_current_scene.call_deferred()

## Lo que queda en la madera cuando algo estuvo mucho tiempo en el mismo lugar.
class Huella extends MeshInstance3D:
	func _init() -> void:
		var q := PlaneMesh.new()
		q.size = Vector2(0.62, 0.36)
		mesh = q
		var m := ShaderMaterial.new()
		m.shader = load("res://luna/huella.gdshader")
		m.set_shader_parameter("papel", load("res://luna/papel.png"))
		material_override = m
		cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		rotation.y = 0.22
