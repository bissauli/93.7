extends Node3D
# El juego: el titulo sobre el planetita y despues el valle entero, sin apuro. El gesto es el mismo: sostener levanta la camara y soltar saca la foto.

const Menu := preload("res://luna/menu.gd")
const LUZ := Color(0.98, 0.92, 0.84)
const OJOS := 1.45
const DIA_ENTERO := 840.0 # segundos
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
var menu: Menu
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

func _ready() -> void:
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
	menu = Menu.new()
	add_child(menu)
	menu.seguir.connect(seguir)
	menu.al_titulo.connect(salir)
	menu.explorar.connect(empezar)
	menu.album.toca.connect(_del_album)
	musica.cambio.connect(mundo.poner_disco)
	for f: Array in Fotos.LISTA:
		if Fotos.tiene(f[0]):
			_encontradas[f[0]] = true
			if f[2] < 6: brujula.vistas[f[2]] = true # donde ya hay una foto, ya se estuvo
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	create_tween().tween_property(ui, "fundido", 0.0, 1.6).set_trans(Tween.TRANS_SINE)
	menu.ir("titulo")

## Del titulo al valle: las letras se vuelan y la camara baja hasta donde se empieza a caminar.
func empezar() -> void:
	if not en_titulo or _llegada: return
	menu.ir("")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED # en la web solo se puede pedir durante el clic
	_perdona = true
	sonido.empezar()
	ui.volar_titulo()
	_llegada = create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
	_llegada.tween_property(cam, "position", mundo.en(0, 9.0, OJOS), 1.6)
	_llegada.tween_property(cam, "rotation", Vector3(pitch, yaw, 0), 1.6)
	_llegada.tween_property(cam, "fov", 64.0, 1.6)
	_llegada.chain().tween_callback(func() -> void:
		en_titulo = false
		reloj = 0.0
		listo = true)

# ---------- sonidos de aca ----------
func _sonidos() -> void:
	var r := Sonido.RITMO
	var clic := PackedFloat32Array()
	for i in int(r * 0.28):
		var t := float(i) / r
		var golpe := exp(-t * 170.0) + 0.7 * exp(-absf(t - 0.085) * 210.0) + 0.10 * exp(-absf(t - 0.17) * 26.0)
		clic.append(randf_range(-1, 1) * golpe * 0.6)
	_clic = sonido._voz(sonido._onda(clic, false), -21)
	var mot := PackedFloat32Array() # el motorcito que escupe la foto
	var gira := 0.0
	for i in int(r * 0.86):
		var t := float(i) / r
		gira += TAU * (118.0 + 16.0 * sin(t * TAU * 6.0) - 30.0 * exp(-t * 18.0)) / r
		var x := 0.5 * sin(gira) + 0.28 * sin(gira * 2.0 + 0.6) + 0.20 * sin(gira * 5.0) + randf_range(-0.16, 0.16)
		mot.append(x * smoothstep(0.0, 0.03, t) * smoothstep(0.86, 0.78, t) * 0.6 + randf_range(-1, 1) * 0.5 * exp(-absf(t - 0.80) * 220.0))
	_motor = sonido._voz(sonido._onda(mot, false), -25)
	var ron := PackedFloat32Array()
	var a := 0.0
	for i in r * 2:
		var t := float(i) / r
		a = lerpf(a, randf_range(-1, 1), 0.10)
		ron.append(a * (0.5 + 0.5 * sin(TAU * 25.0 * t)) * pow(sin(PI * fposmod(t, 1.0)), 0.6) * (1.0 if t < 1.0 else 0.7) * 1.6)
	_ronroneo = sonido._voz(sonido._onda(ron, false), -17)
	var pio := PackedFloat32Array()
	var fase := 0.0
	for i in int(r * 0.62):
		var t := float(i) / r
		var u := fposmod(t, 0.155) / 0.155
		fase += TAU * (2300.0 + 700.0 * sin(u * PI) - 260.0 * floorf(t / 0.155)) / r
		pio.append(sin(fase) * pow(sin(PI * u), 1.5) * 0.4)
	_pajaro = sonido._voz(sonido._onda(pio, false), -36)
	var gri := PackedFloat32Array()
	for i in r:
		var t := float(i) / r
		gri.append(sin(TAU * 4200.0 * t) * pow(maxf(sin(TAU * 16.0 * t), 0.0), 2.0) * smoothstep(0.0, 0.08, t) * smoothstep(0.56, 0.44, t) * 0.35)
	_grillo = sonido._voz(sonido._onda(gri, true), -80)

func _ambiente(dt: float, noche: float) -> void:
	var va := 1.0 - ui.fundido
	_grillo.volume_db = linear_to_db(maxf(0.018 * noche * va, 0.0001))
	if noche > 0.02 and not _grillo.playing: _grillo.play()
	elif noche <= 0.02 and _grillo.playing: _grillo.stop()
	_canto -= dt
	if _canto < 0.0:
		_canto = randf_range(4.0, 13.0)
		if noche < 0.3 and va > 0.5:
			_pajaro.pitch_scale = randf_range(0.75, 1.25)
			_pajaro.volume_db = randf_range(-42.0, -34.0)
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
	for m: ShaderMaterial in Mundo._cosas.values():
		for x: ShaderMaterial in [m, m.next_pass]:
			if x != null:
				x.set_shader_parameter("clima", _aire)
				x.set_shader_parameter("tarde", tarde)
	# De noche las nubes se corren solas: aca la luna no esta tapada.
	var nubes: Array[Vector3] = []
	for i in 8:
		var lado := -1.0 if i % 2 else 1.0
		nubes.append(Vector3(Mundo.LUNA_LADO + lado * (0.52 + 0.19 * i) + sin(reloj * 0.01 + i) * 0.03, 0.20 + 0.06 * (i % 3), 0.12 + 0.02 * (i % 3)))
	mundo.poner("nubes", nubes)
	var brisa := 0.10 + 0.10 * sin(reloj * 0.23)
	mundo.avanzar(1.0 - dia, dia, cam.position)
	var lejos_del_rio := smoothstep(6.0, 34.0, mundo.al_rio(cam.position))
	var al_disco := mundo.disco.global_position - cam.position
	musica.escuchar(smoothstep(34.0, 3.0, al_disco.length()), cam.global_basis.x.dot(al_disco.normalized()) * smoothstep(0.5, 3.0, al_disco.length()))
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
		if e > 0.0 and not _encontradas.has(f[0]): e += 1.0 # primero lo que falta
		if e > a:
			a = e
			mejor = f[0]
	return mejor

func _buscar_cerca() -> void: # camaritas sobre lo que falta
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
	visor.cintas.clear()
	for g in mundo.gestos:
		if g.hace != "cinta": continue
		var p := mundo.visto(g.en.global_position)
		var d := cam.position.distance_to(p)
		if d < 15.0 and not _tapado(p): visor.cintas[g.id] = [p + Vector3(0, 0.42, 0), smoothstep(15.0, 11.0, d) * smoothstep(1.4, 2.4, d)]

# ---------- sostener y soltar ----------
func sostiene() -> bool:
	return Input.is_action_pressed("sostener") and not _perdona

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
	bolsillo.marcha = musica.auriculares()
	visor.alza = alza
	visor.zoom = zoom
	visor.hay = foco != ""
	visor.nuevo = foco != "" and not _encontradas.has(foco)
	visor.aviso = "let go" if fotos == 0 and _encontradas.is_empty() and visor.nuevo else ""
	_marcas()

func _marcas() -> void:
	var tenia := _gesto if _con == "gesto" else {} # lo que ya se esta agarrando no se cambia por lo de al lado, aunque se meza
	_gesto = {}
	var mejor := 0.80
	if alza < 0.05 and not _sacando and not (sentada and Input.get_vector("izquierda", "derecha", "adelante", "atras") == Vector2.ZERO and _hecho > 0.0):
		for g in mundo.gestos:
			if sentada and g.hace == "sentarse": continue
			var p: Vector3 = mundo.visto(g.en.global_position if g.en is Node3D else g.en)
			var d := p - cam.position
			var a := -cam.global_basis.z.dot(d.normalized()) + (0.25 if tenia.size() and is_same(g, tenia) else 0.0)
			if d.length() < 2.3 and a > mejor:
				mejor = a
				_gesto = g
	if _con == "camara": _gesto = {}
	var palabra := ""
	if _gesto.size():
		palabra = "stop the record" if _gesto.hace == "disco" and musica.medio == "vinilo" else _gesto.palabra
		ui.marca_en = _gesto.en.global_position if _gesto.en is Node3D else mundo.cerca(_gesto.en)
		ui.marca_lleno = clampf(_hecho / 0.4, 0.0, 1.0)
	elif _encontradas.is_empty() and fotos == 0 and alza < 0.05: # la primera vez se dice; despues alcanza con la camarita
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
		"sentarse":
			if not sentada: _de_pie = cam.position
			sentada = true
			vel = Vector3.ZERO
			_baja = create_tween().set_parallel().set_trans(Tween.TRANS_SINE)
			_baja.tween_property(cam, "position", mundo.cerca(g.ojos), 1.2)
			yaw = wrapf(yaw, -PI, PI)
			_mira.x = yaw
			_baja.tween_property(self, "yaw", yaw + angle_difference(yaw, g.giro), 1.4)
			_baja.tween_property(self, "pitch", 0.03, 1.4)
		"disco":
			if musica.medio == "vinilo":
				musica.parar()
			else:
				if not Musica.tiene(Musica.plato): _encontrar(Musica.plato)
				musica.poner(Musica.plato)
		"otro disco":
			musica.otro_disco()
			ui.verso(Musica.fila(Musica.plato)[1], 2.6)
		"cinta":
			mundo.levantar(g)
			_encontrar(g.id)
			if Musica.fila(g.id)[2] == "casete": # al Walkman, y a escuchar
				musica.poner(g.id, true)
				bolsillo.sacar(g.id, true)
		"gato":
			_ronroneo.play()

func _encontrar(id: String) -> void:
	Musica.encontrar(id)
	mundo.poner_disco()
	var f := Musica.fila(id)
	ui.verso(f[1], 3.6)
	ui.voz(f[4], Pantalla.CIRUELA, 3.6)

## La tecla del Walkman: sigue o para el casete que tiene puesto.
func tocar_walkman() -> void:
	if musica.alternar() and not visor.ocupada(): bolsillo.sacar(Musica.casete, false)

## Un toque en el album: un casete suena ahi mismo; un disco queda puesto en el tocadiscos.
func _del_album(id: String) -> void:
	if Musica.fila(id)[2] == "vinilo":
		if musica.medio == "vinilo": musica.poner(id)
		else:
			Musica.plato = id
			Musica.guardar()
		mundo.poner_disco()
	elif Musica.sonando == id: musica.parar()
	else: musica.poner(id)

func sacar() -> void:
	if _sacando: return
	_sacando = true
	_queda = 0.28
	foco = buscar_foco()
	var id := foco
	var nueva := id != "" and not _encontradas.has(id)
	for c: Control in [ui._verso, ui._voz, ui._dibujo]: c.visible = false
	visor.visible = false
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
	_clic.play()
	fotos += 1
	var e := Fotos.guardar(im, id)
	var f := Fotos.fila(id)
	cam.fov *= 0.965
	visor.disparar(ImageTexture.create_from_image(im), f[1] if f.size() else " ")
	if e != OK:
		ui.voz("The photo couldn't be saved (%s)." % error_string(e), Pantalla.CIRUELA, 4.0)
	elif nueva:
		_encontradas[id] = true
		sonido.nota()
		if _encontradas.size() == Fotos.LISTA.size():
			ui.voz("That's all of it. I'll show you everything.", Pantalla.CIRUELA, 6.0)
		else:
			ui.voz(f[3], Pantalla.CIRUELA, 3.6)
	_sacando = false

# ---------- moverse ----------
func _unhandled_input(e: InputEvent) -> void:
	if en_titulo: return
	if e.is_action_pressed("ui_cancel"):
		pausar()
	elif e.is_action_pressed("walkman") and not e.is_echo():
		tocar_walkman()
	elif e.is_action_pressed("album") and not e.is_echo():
		sacar_album()
	elif e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		girar(e.relative)
	elif e is InputEventMouseButton and e.pressed:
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
	cam.fov = lerpf(cam.fov, lerpf(lerpf(64.0, 56.0, alza), 20.0, zoom * alza), 1.0 - exp(-9.0 * dt))
	var i := Input.get_vector("izquierda", "derecha", "adelante", "atras")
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
		sonido.paso.pitch_scale = randf_range(0.85, 1.15) * (0.7 if mundo.de_madera(p) else 1.0)
		sonido.paso.play()
	p.y = lerpf(antes.y, mundo.piso(p) + OJOS + absf(sin(_pasos / 0.85 * PI)) * 0.035 * (1.0 - alza), 1.0 - exp(-9.0 * dt))
	cam.position = p

## Al levantarse del asiento se queda al lado, no adentro.
func _parar() -> void:
	if _baja: _baja.kill()
	cam.position = mundo.acomodar(cam.position, _de_pie) # si el asiento da al agua, vuelve a donde estaba

func _process(dt: float) -> void:
	dt = minf(dt, 0.05)
	reloj += dt
	if en_titulo: # el mundo vive, pero todavia no hay nadie caminando
		mundo.vivir(dt, cam.position, 0.0)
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
	_caminar(dt)
	mundo.vivir(dt, cam.position, musica.marcha if musica.medio == "vinilo" else 0.0)
	mariposas.vivir(dt, cam.position, vel.length())
	peces.vivir(dt, cam.position)
	_mano(dt)
	_luz(dt)
	# La brujula se guarda al levantar la camara.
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
	if (que == NOTIFICATION_APPLICATION_FOCUS_OUT or que == NOTIFICATION_WM_WINDOW_FOCUS_OUT) and listo:
		pausar()

func pausar() -> void:
	if _frenar(): menu.ir("pausa")

## El album en la mano, sin pasar por la pausa: al cerrarlo se sigue donde se estaba.
func sacar_album() -> void:
	if _frenar(): menu.ir("fotos")

func _frenar() -> bool:
	if not listo or get_tree().paused: return false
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
	get_tree().paused = false
	_tuvo_mouse = false
	_perdona = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func salir() -> void: # al titulo: el valle se arma de nuevo, como recien abierto
	listo = false
	set_process(false)
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().reload_current_scene.call_deferred()
