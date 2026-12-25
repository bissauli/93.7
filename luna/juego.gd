extends Node3D
# Louise. La historia completa esta en HISTORIA.md; el gesto es uno solo: sostener y soltar.

enum Modo { QUIETO, LOUISE, SENTADA, FANTASMA }
const ASIENTO := Vector3(-0.42, Mundo.MUELLE_ALTO, -2.22)
const VACIO := ASIENTO + Vector3(0.95, 0, 0)
const CANASTA := ASIENTO + Vector3(0.43, 0, 0.44)
const CAMA := Vector3(-3.6, 0, -6.4)
const RADIO := 0.055
const GIRO := 0.9 # como se sienta al lado de la cama, para que el brazo llegue
const NOCHE := Color(0.055, 0.04, 0.075)
const LUZ := Color(0.98, 0.92, 0.84)
const L := Pantalla.LOUISE
const F := Pantalla.FANTASMA

var parte := 0 # estrofa; 0 = titulo, 5 = termino
var modo := Modo.QUIETO
var reloj := 0.0
var soplo := 0.0 # viento a la vista
var sopla_sola := 0.0 # viento que no hace quien juega
var yaw := 0.0
var pitch := 0.03
var centro_yaw := 0.0 # sentada no puede girar del todo
var vel := Vector3.ZERO
var pasos := 0.0
var puede_soplar := false

var dia := 1.0
var bruma := 0.0
var claro := 0.0
var claro_meta := 0.0
var maquina := 0.0
var musica := 0.0
var recuerdo := 0.0
var presencia := 0.0 # la sombra al lado de ella, sin recuerdo
var lagrimas := 0
var cerca_arbol := false
var nubes: Array[Vector3] = []
var casas: Array[Vector2] = []
var nubes_libres := false

var mundo: Mundo
var louise: Louise
var sonido: Sonido
var ui: Pantalla
var cam: Camera3D
var rafaga: CPUParticles3D
var canasta: Node3D
var fruta: MeshInstance3D
var mitades: Array[Node3D] = []
var hoja: MeshInstance3D
var petalo: MeshInstance3D
var cama: Cama
var sora: Sora # al lado de Louise, en los recuerdos
const Menu := preload("res://luna/menu.gd")
static var desde := 0 # estrofa por la que entra la escena al recargarse; 0 = por el titulo
var menu: Menu
var _perdona := false # en la web, el clic que recupera el mouse no cuenta
var _tweens := {} # [objeto, propiedad] -> el ultimo; dos a la vez se pelean
var _mira := Vector2(0.0, 0.03) # yaw y pitch suavizados, lo que ve la camara
var _asomo := Vector2.ZERO
var _sin_mouse := 9.0
var _destino := Vector3.ZERO # adonde lleva sostener
var _alcance := 0.0 # 0 = no lleva a ningun lado
var _apreton := 0.0
var _insiste := 0.0
var _latente := false
var _dentro := false
var _sostenia := false
var _tuvo_mouse := false
var _dedos := {} # pose de partida de la mano de Louise

func _ready() -> void:
	mundo = Mundo.new()
	add_child(mundo)
	louise = Louise.new()
	add_child(louise)
	louise.sentar(ASIENTO, 0, false)
	louise.visible = false
	louise.lagrimas = false
	louise.cayo_lagrima.connect(func(): lagrimas += 1)
	sonido = Sonido.new()
	add_child(sonido)
	cam = Camera3D.new()
	cam.fov = 62
	cam.near = 0.04
	cam.far = 400
	cam.position = Vector3(0.0, 2.7, 13.0)
	add_child(cam)
	var c := Mundo.LUNA_ALTURA
	for p: Array in [[0.0, 0.0, 0.13], [-0.13, 0.03, 0.13], [0.14, -0.02, 0.13], [-0.05, 0.09, 0.11], [0.08, 0.08, 0.11], [-0.04, -0.07, 0.11], [0.30, 0.05, 0.13], [-0.32, -0.02, 0.14]]:
		casas.append(Vector2(Mundo.LUNA_LADO + p[0], c + p[1]))
		nubes.append(Vector3(casas[-1].x, casas[-1].y, p[2]))
	_objetos()
	_rafaga()
	cama = Cama.new()
	cama.position = CAMA
	cama.visible = false
	add_child(cama)
	sora = Sora.new()
	sora.position = VACIO + Vector3(-0.16, 0.0, 0.0)
	add_child(sora)
	sora.sentar()
	sora.cara_de({"smile_eye": 1.0, "grin": 0.7, "blush": 0.4})
	sora.visible = false
	ui = Pantalla.new()
	ui.color = LUZ
	add_child(ui)
	menu = Menu.new()
	add_child(menu)
	menu.seguir.connect(seguir)
	menu.recargar.connect(func(): de_nuevo(parte))
	menu.al_titulo.connect(de_nuevo)
	menu.explorar.connect(explorar)
	_historia()

# ---------- objetos ----------
func _pieza(padre: Node3D, malla: Mesh, c: Color, p: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = malla
	mi.material_override = Mundo.color(c)
	mi.position = p
	padre.add_child(mi)
	return mi

func _esfera(r: float, media := false) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * (0.93 if media else 1.86)
	s.is_hemisphere = media
	s.radial_segments = 20
	s.rings = 10
	return s

func _objetos() -> void:
	canasta = Node3D.new()
	cam.add_child(canasta)
	canasta.position = Vector3(0.34, -0.56, -0.86)
	var mimbre := Color(0.60, 0.42, 0.28)
	for i in 5:
		var t := TorusMesh.new()
		var r := 0.125 + i * 0.010
		t.inner_radius = r - 0.018
		t.outer_radius = r + 0.010
		t.rings = 24
		t.ring_segments = 8
		_pieza(canasta, t, mimbre * (1.0 if i % 2 else 0.86), Vector3(0, 0.014 + i * 0.026, 0))
	var base := CylinderMesh.new()
	base.top_radius = 0.14
	base.bottom_radius = 0.12
	base.height = 0.07
	_pieza(canasta, base, mimbre * 0.6, Vector3(0, 0.04, 0))
	var asa := TorusMesh.new()
	asa.inner_radius = 0.145
	asa.outer_radius = 0.165
	asa.rings = 28
	asa.ring_segments = 8
	_pieza(canasta, asa, mimbre, Vector3(0, 0.12, 0)).rotation.x = PI / 2
	for p: Vector3 in [Vector3(0.05, 0.115, 0.05), Vector3(-0.06, 0.11, 0.03), Vector3(0.0, 0.12, -0.065), Vector3(0.075, 0.105, -0.03), Vector3(-0.065, 0.105, -0.05)]:
		_pieza(canasta, _esfera(0.045), Color(0.78, 0.16, 0.17), p)
		var cabo := CylinderMesh.new()
		cabo.top_radius = 0.003
		cabo.bottom_radius = 0.003
		cabo.height = 0.03
		_pieza(canasta, cabo, Color(0.25, 0.17, 0.13), p + Vector3(0, 0.05, 0))
	fruta = _pieza(canasta, _esfera(RADIO), Color(1.0, 0.55, 0.14), Vector3(0.0, 0.165, 0.01))
	for k in 2:
		_pieza(fruta, _esfera(0.018), Color(0.25, 0.46, 0.26), Vector3(0.014 - k * 0.028, RADIO * 0.95, 0)).scale = Vector3(1.0, 0.25, 0.5)
	for k in 2: # las dos mitades: la grande para el lugar vacio
		var r := RADIO * (1.0 if k == 0 else 0.86)
		var m := Node3D.new()
		add_child(m)
		_pieza(m, _esfera(r, true), Color(1.0, 0.55, 0.14), Vector3.ZERO).rotation.x = PI
		var tapa := CylinderMesh.new()
		tapa.top_radius = r * 0.93
		tapa.bottom_radius = r * 0.93
		tapa.height = 0.003
		_pieza(m, tapa, Color(1.0, 0.74, 0.36), Vector3(0, 0.001, 0))
		for g in 8:
			var raya := _pieza(m, Cama.caja(Vector3(r * 1.7, 0.001, 0.0022)), Color(1.0, 0.92, 0.74), Vector3(0, 0.0035, 0))
			raya.rotation.y = g * PI / 8
		m.visible = false
		mitades.append(m)
	hoja = _pieza(self, Mundo.malla_hoja(), Color(0.80, 0.52, 0.22), Vector3.ZERO)
	hoja.visible = false
	petalo = _pieza(self, _esfera(0.032), Color(1.0, 0.70, 0.76), Vector3.ZERO)
	petalo.scale = Vector3(1.0, 0.18, 0.75)
	petalo.visible = false

func _rafaga() -> void:
	rafaga = CPUParticles3D.new()
	var tira := BoxMesh.new()
	tira.size = Vector3(0.004, 0.55, 0.004)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.disable_fog = true
	tira.material = m
	rafaga.mesh = tira
	rafaga.amount = 46
	rafaga.lifetime = 0.9
	rafaga.local_coords = false
	rafaga.particle_flag_align_y = true
	rafaga.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	rafaga.emission_box_extents = Vector3(0.9, 0.6, 0.3)
	rafaga.position = Vector3(0, -0.1, -1.6)
	rafaga.direction = Vector3(0, 0, -1)
	rafaga.spread = 5
	rafaga.gravity = Vector3.ZERO
	rafaga.initial_velocity_min = 7
	rafaga.initial_velocity_max = 13
	var g := Gradient.new()
	g.colors = PackedColorArray([Color(1, 1, 1, 0), Color(0.92, 0.96, 1, 0.38), Color(1, 1, 1, 0)])
	g.offsets = PackedFloat32Array([0, 0.35, 1])
	rafaga.color_ramp = g
	rafaga.emitting = false
	cam.add_child(rafaga)

# ---------- herramientas de la historia ----------
func sostiene() -> bool:
	return _latente or Input.is_action_pressed("sostener")

signal _nunca

## Un cuadro de la historia; en pausa no pasa ninguno.
func cuadro() -> float:
	# Fuera del arbol (al volver al menu) la historia vieja se queda esperando para siempre.
	if not is_inside_tree():
		await _nunca
	await get_tree().process_frame
	while is_inside_tree() and get_tree().paused:
		await get_tree().process_frame
	if not is_inside_tree():
		await _nunca
	return minf(get_process_delta_time(), 0.05)

func pausa(t: float) -> void:
	while t > 0.0:
		var dt: float = await cuadro()
		t -= dt

func verso(texto: String, dura: float) -> void:
	ui.verso(texto, "", dura)

## Muestra la marca y espera a que se sostenga, cerca, el tiempo pedido.
## Si esta lejos, sostener tambien acerca: con el boton solo alcanza para llegar.
func accion(palabra: String, donde: Vector3, alcance: float, dura: float) -> void:
	var lleno := 0.0
	var visto := 0.0
	var suelto := not sostiene()
	ui.marca = palabra
	while lleno < dura:
		ui.marca_en = donde
		var dt: float = await cuadro()
		visto += dt
		# Un boton que ya venia apretado cuenta recien cuando la marca se pudo leer.
		suelto = suelto or not sostiene() or visto > 0.8
		var va := suelto and sostiene()
		_destino = donde
		_alcance = alcance if va else 0.0
		if va and cam.position.distance_to(donde) < alcance:
			lleno += dt
		else:
			lleno = maxf(lleno - dt * 0.7, 0.0)
		_apreton = minf(lleno / dura, 1.0)
		ui.marca_lleno = _apreton
	ui.marca = ""
	ui.marca_lleno = 0.0
	_alcance = 0.0
	_apreton = 0.0
	sonido.nota()

## Espera a que se suelte, sin apuro ni limite. Soltar es una decision: antes de poder
## leer la marca no cuenta, y un dedo que se resbala tampoco.
func soltar(donde: Vector3, vuelve := "") -> void:
	if not sostiene():
		if vuelve == "":
			return
		await accion(vuelve, donde, INF, 0.35)
	ui.marca = "let go"
	ui.marca_en = donde
	ui.marca_lleno = 1.0
	var visto := 0.0
	var libre := 0.0
	while libre < 0.35:
		var dt: float = await cuadro()
		visto += dt
		libre = libre + dt if visto > 0.9 and not sostiene() else 0.0
		ui.marca_lleno = 1.0 - minf(libre / 0.35, 1.0)
	ui.marca = ""
	ui.marca_lleno = 0.0

func ir(objeto: Object, que: String, valor: Variant, t: float) -> Tween:
	_cortar(objeto, que)
	var tw := create_tween()
	_tweens[[objeto.get_instance_id(), que]] = tw
	tw.tween_property(objeto, que, valor, t).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	return tw

func _cortar(objeto: Object, que: String) -> void:
	var antes: Tween = _tweens.get([objeto.get_instance_id(), que])
	if antes:
		antes.kill()

func fundir(a: float, t: float, color := ui.color) -> void:
	ui.color = color
	await ir(ui, "fundido", a, t).finished

func plantarse(p: Vector3, y: float, x: float) -> void:
	_cortar(cam, "position")
	_cortar(self, "yaw")
	_cortar(self, "pitch")
	cam.position = p
	yaw = y
	pitch = x
	_mira = Vector2(y, x)
	_asomo = Vector2.ZERO
	centro_yaw = y
	vel = Vector3.ZERO

func mirar_a(p: Vector3) -> Vector2: # yaw, pitch desde la camara
	return _angulo(cam.position, p)

func _angulo(desde: Vector3, p: Vector3) -> Vector2:
	var d := (p - desde).normalized()
	return Vector2(atan2(-d.x, -d.z), asin(d.y))

## Quien dio varias vueltas no las desanda.
func _desenrollar() -> void:
	var n := wrapf(yaw, -PI, PI)
	_mira.x += n - yaw
	yaw = n

## Lleva la camara sola, sin girar de mas.
func camara(hasta: Vector3, mira: Vector3, t: float) -> void:
	modo = Modo.QUIETO
	vel = Vector3.ZERO
	_desenrollar()
	var a := _angulo(hasta, mira)
	ir(cam, "position", hasta, t)
	ir(self, "yaw", yaw + angle_difference(yaw, a.x), t)
	ir(self, "pitch", a.y, t)

func encuadrar(p: Vector3, mira: Vector3) -> void:
	var a := _angulo(p, mira)
	plantarse(p, a.x, a.y)

func caer(cosa: Node3D, desde: Vector3, hasta: Vector3, t: float) -> void:
	cosa.visible = true
	var tw := create_tween()
	tw.tween_method(func(k: float):
		cosa.position = desde.lerp(hasta, k) + Vector3(sin(k * 11.0) * 0.10, 0, cos(k * 8.0) * 0.06) * (1.0 - k)
		cosa.rotation = Vector3(sin(k * 9.0) * 0.8, k * 5.0, cos(k * 7.0) * 0.8) * (1.0 - k), 0.0, 1.0, t)

func a_la_mano(k: float) -> void:
	# La fruta sube del regazo a la palma mientras el brazo se estira.
	louise.ofrece = k

# ---------- la historia ----------
func _historia() -> void:
	var estrofa := desde
	desde = 0
	var titulo: Control = ui.letras[0].get_parent()
	var aguada: Control = ui.get("_mancha")
	if estrofa == 0:
		# El titulo sube para dejarle lugar a los papelitos.
		for c: Control in [titulo, aguada]:
			if c:
				c.anchor_top = 0.215
				c.anchor_bottom = 0.215
		fundir(0.0, 2.0)
		await pausa(0.7)
		menu.ir("titulo")
		estrofa = await menu.elegir
		menu.ir("")
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		sonido.empezar()
		ui.volar_titulo()
		if estrofa == 1:
			ir(self, "sopla_sola", 0.7, 0.6)
			await pausa(1.4)
			ir(self, "sopla_sola", 0.0, 1.5)
		else:
			await fundir(1.0, 1.8)
	else:
		titulo.visible = false
		if aguada:
			aguada.visible = false
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		sonido.empezar()
		if estrofa == 1:
			fundir(0.0, 2.0)
	if estrofa > 1:
		_preparar(estrofa)
	for n in range(estrofa, 5):
		menu.llegar(n)
		await [_manana, _orilla, _no_llores, _manzano][n - 1].call()
	menu.llegar(0)
	de_nuevo()

## Deja todo como lo habrian dejado las estrofas anteriores.
func _preparar(n: int) -> void:
	canasta.reparent(self)
	canasta.position = CANASTA
	canasta.rotation = Vector3(0, 0.4, 0)
	fruta.reparent(self)
	fruta.rotation = Vector3.ZERO
	louise.animo = 0.6
	louise.levantada = 1.0
	if n > 2:
		maquina_fuerza = 0.0
		cama.respira = 0.0
	if n > 3:
		fruta.visible = false
		nubes_libres = true

func _manana() -> void:
	parte = 1
	modo = Modo.LOUISE
	verso("Louise went swimming in the river in the morning", 4.5)
	_despues(6.8, func(): verso("She brought a basket full of apples and a tangerine", 4.5))
	await accion("sit down", ASIENTO + Vector3(0.3, 0.1, 0.4), 2.2, 0.4)
	# Se sienta: el cuerpo aparece debajo de los ojos.
	modo = Modo.QUIETO
	_desenrollar()
	canasta.reparent(self)
	ir(canasta, "position", CANASTA, 1.0)
	ir(canasta, "rotation", Vector3(0, 0.4, 0), 1.0)
	louise.visible = false # el cuerpo aparece recien cuando la camara es sus ojos
	louise.levantada = 1.0
	louise.animo = 0.6
	louise.mirar = VACIO + Vector3(-0.2, 0.3, -2)
	ir(self, "yaw", 0.0, 1.5)
	ir(self, "pitch", -0.12, 1.5)
	await ir(cam, "position", _ojos(), 1.7).finished
	louise.visible = true
	_cabeza()
	menu.recordar("river")
	centro_yaw = -0.35
	modo = Modo.SENTADA
	await pausa(1.5)
	ui.voz("I brought apples. And your tangerine.", L)
	await pausa(4.0)
	await accion("offer the tangerine", VACIO + Vector3(-0.25, 0.25, -0.1), 9.0, 0.35)
	menu.recordar("basket")
	await _ofrece_y_nadie(false)
	verso("But she couldn't find the friend she wanted to bring", 4.5)
	await pausa(5.5)
	await fundir(1.0, 2.5, Color(0.86, 0.90, 0.93))
	louise.visible = false

## El mismo momento, dos veces: la primera desde ella, la segunda desde el lugar vacio.
func _ofrece_y_nadie(desde_afuera: bool) -> void:
	fruta.reparent(self)
	fruta.rotation = Vector3.ZERO
	ir(louise, "ofrece", 1.0, 1.6)
	_en_mano = true
	if desde_afuera:
		await pausa(2.2)
		await accion("take it", louise.palma(), 9.0, 0.7)
	else:
		var a := mirar_a(VACIO + Vector3(-0.30, 0.22, -0.16)) # la mirada acompana a la mano
		ir(self, "yaw", a.x, 1.8)
		ir(self, "pitch", a.y * 0.8, 1.8)
		await pausa(3.0)
	# El viento: alla vino de ningun lado; aca somos nosotros.
	ir(self, "sopla_sola", 0.0 if desde_afuera else 0.75, 0.7)
	caer(hoja, louise.palma() + Vector3(0.5, 0.9, -0.2), VACIO + Vector3(-0.30, 0.008, 0.08), 2.6)
	await pausa(3.4)
	ir(self, "sopla_sola", 0.0, 1.2)
	menu.recordar("leaf")
	if not desde_afuera:
		await soltar(louise.palma())
	else:
		await pausa(0.8)
	ui.voz("Alright. I'll leave it here for you.", L)
	await pausa(0.8)
	_en_mano = false
	var tw := ir(fruta, "position", VACIO + Vector3(-0.10, RADIO, -0.06), 1.3)
	ir(louise, "ofrece", 0.0, 2.2)
	await tw.finished
	await pausa(1.5)

func _orilla() -> void:
	parte = 2
	hoja.visible = false
	fruta.visible = false
	canasta.visible = false
	cama.visible = true
	cama.respira = 1.0
	plantarse(Vector3(CAMA.x + 0.2, 1.7, 3.6), 0.0, -0.05)
	bruma = 0.25
	modo = Modo.LOUISE
	fundir(0.0, 2.5)
	verso("When she entered the waterline with a trembling voice", 5.0)
	var mano := CAMA + Cama.MANO
	await accion("hold her hand", mano, 1.9, 0.35)
	modo = Modo.QUIETO
	# Se ve desde sus ojos. Primero se busca, sin mostrarla, donde se sienta para que la palma caiga en la mano.
	louise.visible = false
	louise.levantada = 1.0
	louise.mirar = mano + Vector3(0, 0.3, -3)
	louise.sentar(Vector3.ZERO, GIRO, false)
	louise.ofrece = 1.0
	await cuadro()
	await cuadro()
	louise.sentar(mano - Vector3(0, 0.075, -0.01) - louise.palma(), GIRO, false)
	louise.ofrece = 0.0
	camara(_ojos() + Vector3(-0.10, 0.16, -0.16), CAMA + Vector3(-0.30, 0.60, 0.28), 1.8) # apenas delante de la cara: se ven las dos manos
	await pausa(1.85)
	louise.visible = true
	_cabeza()
	ir(louise, "ofrece", 1.0, 1.2)
	await pausa(0.9)
	_junta = true
	ir(cama, "agarrada", 1.0, 0.8)
	await pausa(0.8)
	# Mientras se sostiene, se acuerda. Si se suelta antes, la maquina sigue y hay que volver a darle la mano.
	var frases := ["You used to say the moon was a tangerine somebody left behind in the sky.", "That one day you'd bring it down for me.", "I was the one they asked.", ""]
	for f: String in frases:
		if f != "":
			ui.voz(f, L, 3.4)
		var falta := 5.6 if f != "" else 1.5
		while falta > 0.0:
			var dt: float = await cuadro()
			if sostiene():
				falta -= dt
				ui.marca = ""
			else:
				ui.marca = "hold her hand"
				ui.marca_en = mano
			ir_mano(sostiene(), dt)
	verso("She wondered why she chose to turn a living man into a ghost", 5.5)
	menu.recordar("bed")
	await soltar(mano, "hold her hand")
	_junta = false
	ir(louise, "ofrece", 0.0, 2.4)
	ir(cama, "agarrada", 0.0, 0.6)
	# Termina el aire que estaba saliendo, y no vuelve a entrar.
	await ir(cama, "respira", 0.0, 3.2).finished
	ir(self, "maquina_fuerza", 0.0, 1.0)
	await pausa(4.0)
	verso("But she couldn't blame anyone for having the choice", 5.0)
	ir(cama, "position", CAMA + Vector3(0, -2.4, -0.4), 7.0)
	for i in 5:
		mundo.onda(CAMA + Vector3(randf_range(-0.8, 0.8), 0, randf_range(-0.3, 0.6)), 0.25)
		await pausa(1.1)
	await fundir(1.0, 3.0, NOCHE)
	louise.visible = false
	louise.sentar(ASIENTO, 0, false)
	cama.visible = false
	await pausa(1.0)

var maquina_fuerza := 1.0
var _en_mano := false
var _junta := false # la palma de ella sigue a la mano de la cama
func ir_mano(si: bool, dt: float) -> void:
	cama.agarrada = move_toward(cama.agarrada, 1.0 if si else 0.0, 1.8 * dt)

func _no_llores() -> void:
	parte = 3
	bruma = 0.0
	dia = 1.0
	modo = Modo.SENTADA
	# El lugar vacio, esa misma manana. Estuvimos siempre.
	canasta.visible = true
	fruta.visible = true
	louise.visible = true
	louise.levantada = 1.0
	louise.animo = 0.6
	louise.mirar = VACIO + Vector3(0, 0.62, 0)
	louise.ofrece = 0.0
	fruta.position = ASIENTO + Vector3(0.1, 0.16, -0.25)
	encuadrar(VACIO + Vector3(0.16, 0.70, -0.16), ASIENTO + Vector3(0.05, 0.42, -0.06))
	await fundir(0.0, 3.0)
	ui.voz("I brought apples. And your tangerine.", L)
	await pausa(3.0)
	puede_soplar = true
	await _ofrece_y_nadie(true)
	ui.voz("I'm here.", F)
	await pausa(4.0)
	verso("Louise do not cry, you did the right thing and I'll come back sometimes", 6.0)
	# Pasa el dia y ella no se mueve.
	modo = Modo.FANTASMA
	ir(self, "dia", 0.0, 9.0)
	ir(louise, "animo", 0.0, 6.0)
	await pausa(4.0)
	louise.levantada = 0.0
	louise.lagrimas = true
	lagrimas = 0
	await pausa(4.0)
	# Cada lagrima trae el recuerdo, y en el recuerdo estamos.
	var frases := ["You were a terrible swimmer. You laughed anyway.", "Just the one tangerine. I always peeled it."]
	for f: String in frases:
		var antes := lagrimas
		await accion("touch her hair", louise.cabeza(), 5.0, 1.0)
		var espera := 1.6 # la lagrima que esta cayendo, sin quedarse colgado de ella
		while lagrimas == antes and espera > 0.0:
			var dt: float = await cuadro()
			espera -= dt
		await _recordar(f, f == frases[1])
	verso("With the wind blowing high, the moon of tangerine hanging from the sky", 6.0)
	await _abrir_cielo()
	menu.recordar("moon")
	louise.levantada = 1.0
	louise.mirar = cam.position + mundo.luna_dir * 100.0
	musica = 1.0
	await pausa(2.8)
	puede_soplar = false
	louise.mirar = ASIENTO + mundo.luna_dir * 100.0
	camara(Vector3(0.30, 1.32, -3.75), Vector3(-0.08, 1.10, -2.3), 3.6)
	await pausa(3.8)
	ui.voz("…A tangerine.", L)
	ir(louise, "animo", 0.75, 4.5)
	await pausa(4.8)
	# La parte, y la mitad mas grande ya no es para ella.
	louise.lagrimas = false
	louise.mirar = VACIO + Vector3(-0.1, 0.0, 0)
	fruta.visible = false
	mitades[0].visible = true
	mitades[0].position = VACIO + Vector3(-0.12, RADIO * 0.93, -0.06)
	mitades[1].visible = true
	mitades[1].position = ASIENTO + Vector3(0.02, 0.155, -0.24)
	ui.voz("I'll leave you the bigger half.", L)
	menu.recordar("half")
	ir(louise, "animo", 1.0, 4.0)
	await pausa(5.0)
	sora.visible = true
	ir(self, "presencia", 0.55, 4.0)
	verso("Oh I'll be the shadow of the memory falling from your eye", 5.5)
	await pausa(6.5)
	await fundir(1.0, 3.0, NOCHE)
	sora.visible = false
	presencia = 0.0

## Unos segundos de cuando estaban los dos. Se ve de frente, y ella se rie.
func _recordar(frase: String, con_fruta: bool) -> void:
	var volver := [cam.position, yaw, pitch, fruta.position]
	await fundir(1.0, 0.7, LUZ)
	modo = Modo.QUIETO
	puede_soplar = false
	sora.visible = true
	hoja.visible = false
	fruta.visible = con_fruta
	recuerdo = 1.0
	louise.lagrimas = false
	louise.animo = 1.0
	louise.levantada = 1.0
	louise.mirar = VACIO + Vector3(-0.3, 0.62, -0.25)
	louise.ojos_cerrados = 0.0
	if con_fruta:
		fruta.position = sora.hueso_en("MiddleProximal_L") + Vector3(0, 0.07, 0)
	encuadrar(Vector3(0.45, 1.42, -4.15), Vector3(-0.02, 1.10, -2.3))
	ir(cam, "position", cam.position + Vector3(-0.25, 0, 0.30), 7.0)
	await pausa(0.9)
	await fundir(0.0, 1.0)
	ui.voz(frase, F)
	louise.risa = 1.0
	menu.recordar("two")
	await pausa(4.0)
	await fundir(1.0, 0.9, LUZ)
	louise.risa = 0.0
	recuerdo = 0.0
	sora.visible = false
	hoja.visible = true
	fruta.visible = true
	fruta.position = volver[3]
	louise.animo = 0.0
	louise.levantada = 0.0
	louise.lagrimas = true
	plantarse(volver[0], volver[1], volver[2])
	await pausa(1.0)
	modo = Modo.FANTASMA
	puede_soplar = true
	await fundir(0.0, 1.4)

func _abrir_cielo() -> void:
	ui.marca = "blow"
	var tapada := _luna_tapada()
	var inicio := maxf(tapada, 0.6)
	while tapada > 0.32:
		_destino = cam.position + mundo.luna_dir * 50.0
		_alcance = INF if sostiene() else 0.0
		ui.marca_en = _destino
		ui.marca_lleno = clampf(inverse_lerp(inicio, 0.32, tapada), 0.0, 1.0)
		var dt: float = await cuadro()
		_insiste += dt if sostiene() else 0.0
		tapada = _luna_tapada()
	ui.marca = ""
	ui.marca_lleno = 0.0
	_alcance = 0.0
	_insiste = 0.0
	sonido.nota()
	nubes_libres = true
	claro_meta = 1.0

func _manzano() -> void:
	parte = 4
	puede_soplar = false
	musica = 0.0
	for m in mitades:
		m.visible = false
	hoja.visible = false
	var pie := mundo.arbol.position
	var frente_arbol := pie + Vector3(1.35, 0, -0.75) # donde se sienta
	frente_arbol.y = mundo.altura(frente_arbol.x, frente_arbol.z) + 0.02
	encuadrar(pie + Vector3(0.35, 1.45, 2.9), pie + Vector3(0.5, 0.75, -0.6))
	cerca_arbol = true
	modo = Modo.FANTASMA
	claro_meta = 0.0
	claro = 0.0
	dia = 1.0
	louise.sentar(frente_arbol, 0.25, true)
	louise.lagrimas = false
	louise.ofrece = 0.0
	louise.animo = 0.55
	louise.levantada = 0.0
	canasta.position = frente_arbol + Vector3(-0.62, 0, -0.15)
	# tamano, cuanto florece, esta ella, lo que se dice
	var anios := [[0.10, 0.0, true, "She planted a seed from one of her apples. The first year, she came every day."], [0.36, 0.0, true, "Then, on Sundays."], [0.70, 0.0, false, "One year, she didn't come."]]
	for a: Array in anios:
		mundo.arbol.crecer(a[0])
		louise.visible = a[2]
		canasta.visible = a[2]
		await fundir(0.0, 1.8)
		ui.voz(a[3], F, 4.0)
		await pausa(3.8 if a[2] else 5.0)
		if not a[2]:
			ui.voz("I was glad.", F, 3.0)
			await pausa(4.0)
			verso("But the land of this country has no mercy for a shadow host", 5.0)
			await pausa(4.0)
		sopla_sola = 0.0
		puede_soplar = true
		await accion("let time pass", pie + Vector3(0, 0.3 + 1.6 * a[0], 0), 9.0, 1.6)
		menu.recordar("seed")
		puede_soplar = false
		ir(self, "dia", 0.0, 1.1)
		await fundir(1.0, 1.4, NOCHE)
		dia = 1.0
	# Vuelve, con el arbol en flor.
	mundo.arbol.crecer(1.0)
	mundo.arbol.florecer(1.0)
	musica = 0.8
	louise.visible = true
	canasta.visible = true
	louise.levantada = 1.0
	louise.animo = 0.9
	var lugar := frente_arbol + Basis(Vector3.UP, 0.25) * Vector3(0.80, 0, 0)
	louise.mirar = lugar + Vector3(0, 0.6, 0)
	encuadrar(pie + Vector3(3.1, 1.25, -5.0), pie + Vector3(0.55, 1.75, 0))
	modo = Modo.QUIETO
	ir(cam, "position", cam.position + Vector3(-0.5, 0, 0.8), 9.0)
	verso("There are flowers in bloom around the apple tree that I love the most", 6.0)
	await fundir(0.0, 3.0, LUZ)
	await pausa(3.5)
	ui.voz("She came back.", F, 2.5)
	menu.recordar("bloom")
	await pausa(2.6)
	camara(lugar + Basis(Vector3.UP, 0.25) * Vector3(0.35, 0.95, -1.05), frente_arbol + Vector3(0.12, 0.52, 0), 4.0)
	await pausa(4.2)
	mitades[0].visible = true
	_mitad_en_mano = true
	ir(louise, "ofrece", 1.0, 2.0)
	ui.voz("I brought apples. And your tangerine.", L)
	await pausa(3.5)
	camara(lugar + Basis(Vector3.UP, 0.25) * Vector3(0.18, 0.80, -0.85), frente_arbol + Vector3(0.16, 0.50, -0.06), 2.0)
	await pausa(2.1)
	puede_soplar = true
	await accion("stay", louise.palma(), 9.0, 0.5)
	# Esta vez algo llega a su mano.
	_mitad_en_mano = false
	var regazo := louise.to_global(Vector3(0.10, 0.17, -0.22))
	ir(mitades[0], "position", regazo, 1.4)
	caer(petalo, louise.palma() + Vector3(0.2, 1.1, 0.2), louise.palma() - Vector3(0, 0.040, 0), 3.4)
	await pausa(3.5)
	_petalo_en_mano = true
	menu.recordar("petal")
	louise.mirar = louise.palma()
	louise.animo = 1.0
	await pausa(3.0)
	louise.mirar = lugar + Vector3(0, 0.6, 0)
	ir(louise, "ojos_cerrados", 1.0, 0.7)
	verso("Well I cannot blame anyone for being a ghost", 6.0)
	await pausa(4.5)
	await soltar(louise.palma() + Vector3(0, 0.12, 0), "stay")
	puede_soplar = false
	# Nos vamos despacio, hacia arriba, sin dejar de mirarla.
	camara(pie + Vector3(3.6, 3.4, -6.5), pie + Vector3(0.5, 1.5, 0), 9.0)
	await pausa(4.0)
	ir(louise, "ojos_cerrados", 0.0, 1.0)
	await fundir(1.0, 5.0, LUZ)
	musica = 0.0
	await pausa(2.5)

var _mitad_en_mano := false
var _petalo_en_mano := false

func _despues(t: float, f: Callable) -> void:
	await pausa(t)
	if parte == 1 and modo == Modo.LOUISE:
		f.call()

# ---------- cada cuadro ----------
func _unhandled_input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel"):
		pausar()
	elif e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		girar(e.relative)
	elif e is InputEventMouseButton and e.pressed and parte > 0 and parte < 5 and Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func girar(r: Vector2) -> void:
	_sin_mouse = 0.0
	r *= menu.mouse
	if modo == Modo.SENTADA and r.length() > 2.0:
		_cortar(self, "yaw")
		_cortar(self, "pitch")
	if modo == Modo.QUIETO: # la camara va sola, pero la cabeza se puede mover un poco
		_asomo = (_asomo - r * 0.0008).clamp(Vector2(-0.10, -0.07), Vector2(0.10, 0.07))
		return
	yaw -= r.x * 0.0021
	pitch = clampf(pitch - r.y * 0.0021, -1.35, 1.35)

func _notification(que: int) -> void:
	if (que == NOTIFICATION_APPLICATION_FOCUS_OUT or que == NOTIFICATION_WM_WINDOW_FOCUS_OUT) and is_node_ready():
		pausar()

func pausar() -> void:
	if parte < 1 or parte > 4 or get_tree().paused:
		return
	_latente = _sostenia # al volver, la mano sigue donde estaba hasta que se vuelva a apretar
	get_tree().paused = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	menu.ir("pausa")

func seguir() -> void:
	menu.ir("")
	get_tree().paused = false
	_tuvo_mouse = false
	_perdona = OS.has_feature("web")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func de_nuevo(estrofa := 0) -> void:
	desde = estrofa
	parte = 5
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	set_process(false)
	get_tree().reload_current_scene.call_deferred()

## El valle es otra escena: la historia no se entera.
func explorar() -> void:
	menu.ir("")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED # en la web solo se puede pedir durante el clic
	ui.volar_titulo()
	await fundir(1.0, 1.3, LUZ)
	parte = 5
	get_tree().change_scene_to_file("res://explorar.tscn")

func frente() -> Vector3:
	return -cam.global_basis.z

func _ojos() -> Vector3:
	return louise.position + Basis(Vector3.UP, louise.rotation.y) * Vector3(0, 0.555, -0.11)

## La cabeza se esconde solo mientras la camara esta en sus ojos; vista de afuera, siempre la tiene.
func _cabeza() -> void:
	var dentro := louise.visible and cam.position.distance_to(_ojos()) < 0.2
	if dentro != _dentro:
		_dentro = dentro
		louise.desde_adentro(dentro)

func viento_en(p: Vector3) -> float:
	var d := p - cam.position
	var l := maxf(d.length(), 0.01)
	return maxf(soplo * smoothstep(0.80, 0.97, frente().dot(d / l)) * smoothstep(17.0, 3.0, l), sopla_sola)

func _luna_tapada() -> float:
	var peor := 0.0
	for o: Vector2 in [Vector2.ZERO, Vector2(0.06, 0), Vector2(-0.06, 0), Vector2(0, 0.06), Vector2(0, -0.06)]:
		var s := 0.0
		for n in nubes:
			var e: Vector2 = (Vector2(Mundo.LUNA_LADO, Mundo.LUNA_ALTURA) + o - Vector2(n.x, n.y)) / (Vector2(1.5, 0.85) * n.z)
			s += exp(-e.length_squared())
		peor = maxf(peor, s)
	return peor

func _process(dt: float) -> void:
	dt = minf(dt, 0.05)
	reloj += dt
	_sin_mouse += dt
	if Input.is_action_just_pressed("sostener"):
		_latente = _latente and _perdona
		_perdona = false
	_sostenia = sostiene()
	if OS.has_feature("web") and parte > 0: # Esc suelta el mouse sin avisarle al juego
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			_tuvo_mouse = true
		elif _tuvo_mouse:
			_tuvo_mouse = false
			pausar()
	cam.fov = lerpf(cam.fov, 62.0 - 2.5 * _apreton, 1.0 - exp(-5.0 * dt))
	soplo = move_toward(soplo, 1.0 if puede_soplar and sostiene() else 0.0, dt * 2.6)
	rafaga.emitting = soplo > 0.25 and parte == 3
	claro = lerpf(claro, claro_meta, 1.0 - exp(-0.9 * dt))
	_caminar(dt)
	_cabeza()
	_nubes(dt)
	if parte == 2:
		var entro := 1.0 - clampf((cam.position.z - CAMA.z - 1.6) / 7.5, 0.0, 1.0)
		bruma = lerpf(bruma, 0.25 + 0.75 * entro if maquina_fuerza > 0.5 else 0.0, 1.0 - exp(-0.8 * dt))
		maquina = entro * maquina_fuerza * smoothstep(0.0, 0.3, cama.respira)
		var antes := floorf((cama.fase - dt - 0.75) / 1.1)
		if cama.respira > 0.55 and floorf((cama.fase - 0.75) / 1.1) != antes and maquina > 0.15:
			sonido.pip.volume_db = linear_to_db(0.035 * maquina)
			sonido.pip.play()
	else:
		maquina = 0.0
	sonido.respirar(cama.fase, maquina > 0.01)
	if _junta:
		Cama.curvar(louise.ella.esqueleto, "R", 0.55 * cama.agarrada, _dedos)
		louise.position = louise.position.lerp(louise.position + cama.sora.hueso_en("MiddleProximal_R") + Vector3(0.0, 0.015, 0.02) - louise.palma(), 1.0 - exp(-4.0 * dt))
	if _en_mano:
		fruta.position = fruta.position.lerp(louise.palma() + Vector3(0, RADIO * 0.55, 0), 1.0 - exp(-5.0 * dt))
	if _mitad_en_mano:
		mitades[0].position = louise.palma() + Vector3(0, 0.02, 0)
	if _petalo_en_mano:
		petalo.position = louise.palma() - Vector3(0, 0.040, 0)
	if sora.visible:
		sora.poner("fuerza", maxf(recuerdo, presencia))
		sora.poner("sombra_sola", 0.45 if presencia > 0.0 else 0.0)
	# Lejos del arbol no hay lugar para una sombra.
	if parte == 4 and modo == Modo.FANTASMA:
		var l := Vector2(cam.position.x - Mundo.ARBOL.x, cam.position.z - Mundo.ARBOL.y).length()
		bruma = lerpf(bruma, smoothstep(3.7, 6.4, l) * 0.97, 1.0 - exp(-3.0 * dt))
	elif parte == 4:
		bruma = lerpf(bruma, 0.0, 1.0 - exp(-2.0 * dt))
	var d := maxf(dia, recuerdo * 0.9)
	var viento := maxf(soplo, sopla_sola)
	mundo.poner("nubes", nubes)
	mundo.poner("soplo_pos", cam.position if soplo >= sopla_sola else cam.position - Vector3(4, 0, -4))
	mundo.poner("soplo_dir", frente() if soplo >= sopla_sola else Vector3(0.7, 0, -0.7))
	mundo.poner("soplo", viento)
	mundo.avanzar(dt, claro, d, bruma, cam.position)
	var f := frente() if soplo >= sopla_sola else Vector3(0.8, 0, -0.5)
	louise.avanzar(dt, Vector3(f.x, f.y * 0.4, f.z) * viento_en(louise.cabeza()) * (2.4 + 0.8 * sin(reloj * 13.0)) + Vector3(0.05, 0, 0.03) * (0.5 + 0.5 * sin(reloj * 0.8)))
	sonido.avanzar(dt, viento, musica, maquina, 1.0 - ui.fundido if parte > 0 else 0.0)

func _caminar(dt: float) -> void:
	if modo == Modo.SENTADA:
		yaw = clampf(yaw, centro_yaw - 1.25, centro_yaw + 1.25)
	if _alcance > 0.0 and _sin_mouse > 0.5 and modo != Modo.QUIETO:
		var a := mirar_a(_destino)
		yaw += angle_difference(yaw, a.x) * (1.0 - exp(-1.4 * dt))
		pitch = lerpf(pitch, a.y, 1.0 - exp(-1.1 * dt))
	_mira = _mira.lerp(Vector2(yaw, pitch), 1.0 - exp(-24.0 * dt))
	_asomo *= exp(-(0.35 if modo == Modo.QUIETO else 4.0) * dt)
	cam.rotation = Vector3(_mira.y + _asomo.y, _mira.x + _asomo.x, 0)
	if modo == Modo.QUIETO or modo == Modo.SENTADA:
		if modo == Modo.SENTADA and parte == 1:
			cam.position = _ojos() + Vector3(0, sin(reloj * 1.7) * 0.004, 0)
		return
	var i := Input.get_vector("izquierda", "derecha", "adelante", "atras")
	var rapido := 2.3 if modo == Modo.FANTASMA else 1.9
	var p := cam.position
	if parte == 2:
		rapido = lerpf(1.7, 0.85, smoothstep(1.5, -3.0, p.z))
	var hacia := Basis(Vector3.UP, yaw) * Vector3(i.x, 0, i.y)
	if i == Vector2.ZERO and _alcance > 0.0 and p.distance_to(_destino) > _alcance * 0.85:
		hacia = Vector3(_destino.x - p.x, 0, _destino.z - p.z).limit_length(1.0) * 0.85
	vel = vel.lerp(hacia * rapido, 1.0 - exp(-6.0 * dt))
	p += vel * dt
	if modo == Modo.FANTASMA:
		if parte == 4: # la tierra no la deja ir mas lejos
			var c := Vector2(p.x - Mundo.ARBOL.x, p.z - Mundo.ARBOL.y).limit_length(6.0)
			p.x = Mundo.ARBOL.x + c.x
			p.z = Mundo.ARBOL.y + c.y
		p.x = clampf(p.x, -9.0, 11.0)
		p.z = clampf(p.z, -13.0, 11.5)
		var e := Vector2(p.x - louise.position.x, p.z - louise.position.z)
		if louise.visible and e.length() < 0.55:
			e = (e if e.length() > 0.01 else Vector2.RIGHT).normalized() * 0.55
			p.x = louise.position.x + e.x
			p.z = louise.position.z + e.y
		p.y = lerpf(p.y, mundo.piso(p) + 1.32 + sin(reloj * 0.9) * 0.025, 1.0 - exp(-2.5 * dt))
	else:
		var suelo := 0.0
		if parte == 1: # no se moja: senda, orilla y muelle
			var ancho := lerpf(0.85, 4.0, smoothstep(3.0, 8.0, p.z)) # la orilla se cierra de a poco hacia el muelle
			p.x = clampf(p.x, -ancho, ancho)
			p.z = clampf(p.z, -1.75, 13.5)
			suelo = mundo.piso(p)
		else:
			p.x = clampf(p.x, CAMA.x - 1.2, CAMA.x + 1.4)
			p.z = clampf(p.z, CAMA.z + 1.0, 4.5)
			suelo = maxf(mundo.altura(p.x, p.z), -0.42)
		var v := Vector2(vel.x, vel.z).length()
		pasos += v * dt
		if pasos > 0.72:
			pasos = 0.0
			if suelo > 0.0:
				sonido.paso.pitch_scale = randf_range(0.85, 1.15) * (0.7 if p.z < 3.0 and parte == 1 else 1.0)
				sonido.paso.play()
			else:
				mundo.onda(p, 0.35)
				sonido.agua.pitch_scale = randf_range(0.5, 0.7)
				sonido.agua.volume_db = -35
				sonido.agua.play()
		p.y = lerpf(p.y, suelo + 1.30 + absf(sin(pasos / 0.72 * PI)) * 0.03, 1.0 - exp(-7.0 * dt))
		if canasta.get_parent() == cam:
			canasta.position.y = -0.56 + absf(sin(pasos / 0.72 * PI)) * 0.012
	cam.position = p

func _nubes(dt: float) -> void:
	var f := frente()
	var aim := Vector2(atan2(f.x, -f.z), asin(clampf(f.y, -1, 1)))
	for k in nubes.size():
		var n := Vector2(nubes[k].x, nubes[k].y)
		var d := n - aim
		var l := d.length()
		var dir := d / l if l > 0.01 else Vector2.from_angle(k * 2.4)
		n += dir * soplo * exp(-pow(l / 0.30, 2.0)) * 0.10 * minf(1.0 + _insiste * 0.12, 3.0) * dt
		if not nubes_libres:
			n = n.lerp(casas[k], 0.12 * (1.0 - soplo) * dt)
		else:
			var fuera := n - Vector2(Mundo.LUNA_LADO, Mundo.LUNA_ALTURA)
			if fuera.length() < 0.42:
				n += fuera.normalized() * 0.03 * dt
		nubes[k].x = n.x
		nubes[k].y = clampf(n.y, -0.05, 1.2)
