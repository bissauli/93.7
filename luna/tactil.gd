class_name Tactil
extends CanvasLayer
## Jugar con los dedos: un palito donde se apoya el pulgar izquierdo, el resto de la pantalla para mirar, y unos papelitos con lo demas.
## No sabe del juego mas que sus acciones: aprieta las mismas que el teclado. En los menus el dedo es el mouse, como siempre.

const PALO := 92.0 # hasta donde llega el palito
const CORRE := 1.15 # pasandose del borde, corre
const MIRA := 1.7 # un dedo recorre menos que un mouse
const APRENDE := 3.0 # segundos
const AIRE := 14.0 # lo que se le perdona a la punteria

static var hay := false
static var dedo := Vector2.INF # donde esta el ultimo dedo que se apoyo
static var nada := Vector2.INF # al principio: hacia donde se nada
static var _seguro := false # es un telefono: no va a aparecer un mouse

var juego: Node # explorar.gd
var jugando := false
var nadando := false # la celula y el pez: se maneja, aunque no sea el valle
var _dibujo := Control.new()
var _dedos := {} # dedo -> que esta haciendo
var _base := Vector2.ZERO # donde se apoyo el palito
var _punta := Vector2.ZERO
var _ve := 0.0
var _estado := [] # lo ultimo que se dibujo
var _sigue := 0.0 # despues de un toque corto se sigue nadando un poco
var armada := false # un toque corto deja la camara arriba; el que sigue saca la foto
var _era_mano := false # al apoyar el dedo habia algo para agarrar
var _termina := 0.0 # un toque corto alcanza para agarrar: se sostiene solo lo que falta
var _vuelve := 0.0 # y para volver un poco atras
var _toco := 0.0 # hace cuanto se apoyo el ultimo boton
static var _aprendio := 0.0 # segundos que ya nado: con unos pocos se va el cartel
static var _camino := 0.0 # lo mismo en el valle: segundos caminando
static var _miro := 0.0 # y cuanto arrastro el dedo para mirar

static func mirar() -> void:
	_seguro = OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios") or "--tactil" in OS.get_cmdline_user_args()
	if OS.has_feature("web") and JavaScriptBridge.eval("window.conDedos === true"): _seguro = true # lo que diga la pagina vale mas que el nombre del navegador
	hay = hay or _seguro or OS.has_feature("web_macos") and DisplayServer.is_touchscreen_available() # un iPad dice que es una Mac

func _init(quien: Node) -> void:
	juego = quien
	layer = 8 # sobre lo dibujado y debajo del menu
	process_mode = Node.PROCESS_MODE_ALWAYS

func _ready() -> void:
	Input.emulate_mouse_from_touch = true
	_dibujo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dibujo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dibujo.draw.connect(_pintar)
	add_child(_dibujo)

func _exit_tree() -> void:
	_soltar_todo()
	Input.emulate_mouse_from_touch = true

# ---------- donde va cada cosa ----------
func _botones() -> Dictionary: # nombre -> [centro, radio]
	var t := _dibujo.size
	if not jugando: return {"pausa": [Vector2(t.x - 68, 64), 42.0], "saltar": [Vector2(t.x - 174, 64), 42.0]}
	var b := {"camara": [Vector2(t.x - 130, t.y - 134), 74.0]}
	if juego.alza > 0.3:
		var x := 92.0 if Radio.hueco < 1.0 else t.x - 130.0 # a la izquierda esta el reproductor
		b.mas = [Vector2(x, t.y * 0.30), 42.0]
		b.menos = [Vector2(x, t.y * 0.30 + 112.0), 42.0]
		if armada: b.bajar = [Vector2(t.x - 68, 64), 42.0]
		return b
	b.volver = [Vector2(t.x - 292, t.y - 86), 46.0]
	b.pausa = [Vector2(t.x - 68, 64), 38.0]
	b.album = [Vector2(t.x - 166, 64), 42.0]
	b.walkman = [Vector2(t.x - 268, 64), 42.0]
	return b

func _que_hay(p: Vector2) -> String:
	var b := _botones()
	for n: String in b:
		if p.distance_to(b[n][0]) < b[n][1] + AIRE: return n
	if not jugando:
		return "" if not nadando else "palo" if _del_palo(p) else "nada"
	if (juego._gesto.size() or juego.ui.marca != "") and p.distance_to(juego.ui.marca_donde) < 76.0: return "camara" # tocar la marca es lo mismo
	return "palo" if _del_palo(p) else "mira"

func _del_palo(p: Vector2) -> bool:
	return p.x < maxf(_dibujo.size.x * (0.42 if jugando else 0.30), _reposo().x + PALO + 20.0) and p.y > _dibujo.size.y * 0.25 and "palo" not in _dedos.values()

func _reposo() -> Vector2: # en una pantalla muy baja el reproductor llega hasta ahi: se corre al costado
	var y := _dibujo.size.y - 172
	return Vector2(176 if y - PALO > Radio.bajo else Radio.hueco + PALO + 24.0, y)

# ---------- los dedos ----------
func _input(e: InputEvent) -> void:
	if e is InputEventScreenTouch and e.pressed or e is InputEventScreenDrag: dedo = e.position
	if e is InputEventScreenTouch:
		if not hay:
			hay = true
			juego.cambio_de_manos()
		if e.pressed: _apoyar(e)
		else: _levantar(e)
	elif e is InputEventScreenDrag: _mover(e)
	elif hay and not _seguro and (e is InputEventMouseMotion or e is InputEventKey) and e.device != InputEvent.DEVICE_ID_EMULATION: # volvio el mouse
		hay = false
		_soltar_todo()
		Input.emulate_mouse_from_touch = true
		juego.cambio_de_manos()

func _apoyar(e: InputEventScreenTouch) -> void:
	var que := _que_hay(e.position) if jugando and not Input.emulate_mouse_from_touch or _en_el_cine() else ""
	_dedos[e.index] = que
	if que == "": return
	get_viewport().set_input_as_handled()
	match que:
		"palo":
			_base = e.position
			_punta = e.position
		"nada":
			nada = e.position
			_sigue = INF
		"camara":
			_era_mano = juego._gesto.size() > 0
			_termina = 0.0
			Input.action_press("sostener")
		"volver":
			_vuelve = 0.0
			Input.action_press("rebobinar")
	_toco = 0.0

func _levantar(e: InputEventScreenTouch) -> void:
	var que: String = _dedos.get(e.index, "")
	_dedos.erase(e.index)
	if que == "": return
	get_viewport().set_input_as_handled()
	match que:
		"palo": _soltar_palo()
		"nada": _sigue = 0.9
		"camara":
			if _era_mano: _termina = 2.5
			elif juego.alza > 0.85 or e.canceled and not armada: _soltar_camara() # ya estaba arriba: ahi sale la foto
			else: armada = true
		"volver": _vuelve = 1.2 if _toco < 0.35 else 0.01
		"pausa", "album", "walkman", "saltar", "bajar":
			if e.canceled or _que_hay(e.position) != que: return
			if que == "pausa": juego.pausar()
			elif que == "saltar": juego._saltear()
			elif que == "bajar":
				juego.bajar_camara()
				_soltar_camara()
			elif que == "album": juego.sacar_album()
			else: juego.sacar_walkman()

func _mover(e: InputEventScreenDrag) -> void:
	match _dedos.get(e.index, ""):
		"palo":
			_punta = e.position
			var d := _punta - _base
			if d.length() > PALO * 1.5: _base = _punta - d.limit_length(PALO * 1.5) # el palito sigue al dedo
			_empujar((_punta - _base) / PALO)
		"nada": nada = e.position
		"mira", "camara": # con la camara apretada se apunta sin levantar el dedo
			if jugando:
				juego.girar(e.relative * MIRA)
				_miro += e.relative.length()
		_: return
	get_viewport().set_input_as_handled()

func _empujar(d: Vector2) -> void:
	var v := d.limit_length()
	for a: Array in [["derecha", v.x], ["izquierda", -v.x], ["atras", v.y], ["adelante", -v.y]]:
		if a[1] > 0.0: Input.action_press(a[0], a[1])
		else: Input.action_release(a[0])
	if d.length() > CORRE: Input.action_press("correr")
	elif d.length() < CORRE - 0.15: Input.action_release("correr")

func _soltar_palo() -> void:
	for a: String in ["derecha", "izquierda", "atras", "adelante", "correr"]: Input.action_release(a)

func _soltar_camara() -> void:
	armada = false
	Input.action_release("sostener")

func _soltar_todo() -> void:
	_soltar_palo()
	armada = false
	_termina = 0.0
	_vuelve = 0.0
	nada = Vector2.INF
	_sigue = 0.0
	for a: String in ["sostener", "rebobinar"]: Input.action_release(a)
	for i: int in _dedos: _dedos[i] = ""

# ---------- cada cuadro ----------
func _en_el_cine() -> bool: # lo dibujado: la llegada, la ida y los creditos. Solo se puede pausar
	return hay and not get_tree().paused and juego.menu.pagina == "" and juego.arrugado == null and (juego.origen != null and not juego.origen._saltar or juego.creditos != null and not juego.creditos._listo)

func _process(dt: float) -> void:
	var antes := jugando
	jugando = hay and juego.listo and not get_tree().paused and juego.menu.pagina == "" and juego.origen == null and juego.creditos == null
	var nadaba := nadando
	nadando = _en_el_cine() and juego.origen != null and juego.origen._paso == "comer"
	if antes and not jugando or nadaba and not nadando: _soltar_todo()
	if nadando:
		if nada != Vector2.INF:
			_sigue -= dt
			if _sigue <= 0.0: nada = Vector2.INF
		if nada != Vector2.INF or _dedos.values().has("palo"): _aprendio += dt
	_toco += dt
	if _termina > 0.0:
		_termina -= dt
		if _termina <= 0.0 or juego._con == "hecho" or _toco > 0.6 and juego._con != "gesto":
			_termina = 0.0
			_soltar_camara()
	if _vuelve > 0.0:
		_vuelve -= dt
		if _vuelve <= 0.0: Input.action_release("rebobinar")
	if jugando and "palo" in _dedos.values() and _punta.distance_to(_base) > 20.0: _camino += dt
	if _dedos.is_empty(): Input.emulate_mouse_from_touch = not jugando # cambiarlo con un dedo apoyado dejaria el boton apretado
	var cine := _en_el_cine()
	_ve = move_toward(_ve, (1.0 - juego.ui.fundido if jugando else 1.0 if nadando else 0.8) if jugando or cine else 0.0, dt * 3.0)
	_dibujo.visible = _ve > 0.01 and (jugando or cine)
	if not _dibujo.visible: return
	_dibujo.modulate.a = _ve
	if jugando and juego.alza > 0.3:
		for i: int in _dedos:
			if _dedos[i] in ["mas", "menos"]: juego.zoom = clampf(juego.zoom + (0.9 if _dedos[i] == "mas" else -0.9) * dt, 0.0, 1.0)
	var ahora := [jugando, nadando, nada, _aprendio < APRENDE, armada, _falta_aprender(), Radio.hueco, _dedos.values(), _punta, _dibujo.size, int(Time.get_ticks_msec() / 260.0), snappedf(juego.ui.marca_lleno, 0.05), juego._gesto.is_empty(), juego.alza > 0.3, juego.visor.nuevo, juego.bolsillo.se_ve()]
	if ahora != _estado:
		_estado = ahora
		_dibujo.queue_redraw()

# ---------- lo que se ve ----------
func _pintar() -> void:
	var b := _botones()
	for n: String in b:
		if n in ["camara", "volver"] and juego.bolsillo.se_ve() and n not in _dedos.values() and not armada: continue # ahi esta el Walkman; igual contestan
		var p: Vector2 = b[n][0]
		var r: float = b[n][1]
		var toca: bool = n in _dedos.values() or n == "camara" and (armada or _termina > 0.0) or n == "volver" and _vuelve > 0.0
		var falta: bool = n == "album" and not juego.menu.sabe_album and juego.fotos > 0 or n == "walkman" and not Musica.sabe and Musica.casete != "" # todavia no lo abrio nunca: se lo marca
		_papelito(p, r, toca or falta and int(Time.get_ticks_msec() / 520.0) % 2 == 0)
		_dibujo.draw_set_transform(p, 0.0, Vector2.ONE * r / 30.0)
		match n:
			"camara":
				if juego._gesto.is_empty(): _camara(juego.visor.nuevo)
				else: mano(_dibujo, 1.0, false)
			"volver": _espiral()
			"saltar": for x: float in [-9.0, 3.0]: _linea([Vector2(x, -10), Vector2(x + 9.0, 0), Vector2(x, 10)], 3.2)
			"pausa": for x: float in [-6.0, 6.0]: _linea([Vector2(x, -10), Vector2(x * 0.9, 0), Vector2(x, 10)], 3.4)
			"album": _libro()
			"walkman": _casete()
			"bajar":
				_linea([Vector2(-9, -9), Vector2(0, 0.5), Vector2(9, 9)], 3.0)
				_linea([Vector2(9, -9), Vector2(-0.5, 0), Vector2(-9, 9)], 3.0)
			"mas", "menos":
				_linea([Vector2(-11, 0), Vector2(0, 0.6), Vector2(11, 0)], 3.0)
				if n == "mas": _linea([Vector2(0, -11), Vector2(0.6, 0), Vector2(0, 11)], 3.0)
		_dibujo.draw_set_transform(Vector2.ZERO)
		if n == "camara" and juego.ui.marca_lleno > 0.0 and not juego._gesto.is_empty():
			_dibujo.draw_arc(p, r, -PI / 2, -PI / 2 + TAU * juego.ui.marca_lleno, 48, Pantalla.MANDARINA, 8.0, true)
	if nadando:
		if nada != Vector2.INF: # donde va el dedo
			_dibujo.draw_circle(nada, 58.0, Color(Pantalla.MANDARINA, 0.22), true, -1.0, true)
			_aro(nada, 58.0, Pantalla.MANDARINA, 4.0)
		if _aprendio < APRENDE: _cartel(["Hold your finger where you want to swim", "or use the ring on the left. Eat the small ones."], _dibujo.size.y - 104.0)
	elif _falta_aprender(): _cartel(["Use the ring to walk. Drag anywhere else to look.", "Tap the camera to raise it, tap again for the photo."], 196.0)
	if not jugando and not nadando: return
	# El palito: un aro a lapiz y una mandarina.
	var va := "palo" in _dedos.values()
	var o := _base if va else _reposo()
	var d := ((_punta - _base) / PALO).limit_length() * PALO if va else Vector2.ZERO
	var corre := va and _punta.distance_to(_base) > PALO * CORRE
	_dibujo.draw_circle(o, PALO, Color(Pantalla.PAPEL, 0.45 if nadando else 0.30 if va else 0.18), true, -1.0, true)
	_aro(o, PALO, Pantalla.MANDARINA if corre else Color(Pantalla.TINTA, 0.75 if va else 0.45), 4.0 if corre else 2.4)
	_dibujo.draw_circle(o + d, 33.0, Color(Pantalla.MANDARINA, 0.95 if va else 0.60), true, -1.0, true)
	_aro(o + d, 33.0, Color(Pantalla.TINTA, 0.9 if va else 0.55), 2.2)

## La primera vez en el valle, hasta que camine y mire un poco.
func _falta_aprender() -> bool: return jugando and juego.fotos == 0 and juego._encontradas.is_empty() and juego.alza < 0.05 and (_camino < 1.5 or _miro < 400.0)

## Lo que nadie adivina: en el agua se nada con el dedo, y en el valle el palito camina.
func _cartel(l: Array, y: float) -> void:
	var medio := Radio.hueco + (_dibujo.size.x - Radio.hueco) * 0.5
	for i in 2:
		var w := Pantalla.LETRA.get_string_size(l[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x
		var p := Vector2(maxf(medio - w * 0.5, _reposo().x + PALO + 30.0), y + 46.0 * i)
		_dibujo.draw_string_outline(Pantalla.LETRA, p, l[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 40, 14, Pantalla.TINTA)
		_dibujo.draw_string(Pantalla.LETRA, p, l[i], HORIZONTAL_ALIGNMENT_LEFT, -1, 40, Pantalla.PAPEL)

func _aro(c: Vector2, r: float, tinta: Color, ancho: float) -> void:
	var s := floorf(Time.get_ticks_msec() / 260.0) * 1.7 + c.x
	var pts := PackedVector2Array()
	for i in 49:
		var g := i * TAU / 46.0
		pts.append(c + Vector2.from_angle(g) * (r + sin(g * 2.0 + s) * 1.2 + sin(g * 5.0 - s) * 0.6))
	_dibujo.draw_polyline(pts, tinta, ancho, true)

func _papelito(p: Vector2, r: float, prendido: bool) -> void:
	_dibujo.draw_circle(p + Vector2(2, 4), r, Color(0.10, 0.06, 0.16, 0.14), true, -1.0, true)
	_dibujo.draw_circle(p, r, Color(Pantalla.PAPEL.lerp(Pantalla.MANDARINA, 0.35 if prendido else 0.0), 0.82), true, -1.0, true)
	_aro(p, r, Color(Pantalla.TINTA, 0.85), 2.4)

func _linea(p: PackedVector2Array, ancho := 1.9, c := Pantalla.TINTA) -> void: _dibujo.draw_polyline(p, c, ancho, true)

func _camara(nuevo: bool) -> void:
	_linea([Vector2(-15, -8), Vector2(-6, -8), Vector2(-4, -13), Vector2(5, -13), Vector2(8, -8), Vector2(15, -8), Vector2(15, 11), Vector2(-15, 11), Vector2(-15, -8)], 1.7)
	_dibujo.draw_circle(Vector2(1, 1.5), 7.5 if nuevo else 6.2, Pantalla.MANDARINA, true, -1.0, true)
	_dibujo.draw_arc(Vector2(1, 1.5), 7.5 if nuevo else 6.2, 0.2, TAU + 0.1, 24, Pantalla.TINTA, 1.5, true)
	_linea([Vector2(-11.5, -4.5), Vector2(-8.5, -4.5)], 1.5)

func _espiral() -> void: # la de tiza del medidor
	var pts := PackedVector2Array()
	for i in 46:
		var u := i / 45.0
		pts.append(Vector2.from_angle(-u * TAU * 2.2 - 0.6) * (2.0 + 15.0 * u))
	_linea(pts, 2.2)
	var fin := pts[-1]
	_linea([fin + Vector2(-7.5, -1.5), fin, fin + Vector2(1.0, -8.0)], 2.2)

func _libro() -> void:
	_linea([Vector2(0, -10), Vector2(-7, -12.5), Vector2(-16, -10), Vector2(-16, 10), Vector2(-7, 8), Vector2(0, 11), Vector2(7, 8), Vector2(16, 10), Vector2(16, -10), Vector2(7, -12.5), Vector2(0, -10), Vector2(0, 11)])
	_dibujo.draw_rect(Rect2(-12.5, -6, 8.5, 8.5), Pantalla.MANDARINA)
	_linea([Vector2(-12.5, -6), Vector2(-4, -6), Vector2(-4, 2.5), Vector2(-12.5, 2.5), Vector2(-12.5, -6)], 1.3)

func _casete() -> void:
	_linea([Vector2(-16, -10), Vector2(16, -10), Vector2(16, 11), Vector2(-16, 11), Vector2(-16, -10)])
	_linea([Vector2(-9, 11), Vector2(-7, 6.5), Vector2(7, 6.5), Vector2(9, 11)], 1.5)
	for x: float in [-7.0, 7.0]:
		_dibujo.draw_circle(Vector2(x, -2), 4.0, Pantalla.MANDARINA, true, -1.0, true)
		_dibujo.draw_arc(Vector2(x, -2), 4.0, 0.2, TAU + 0.1, 16, Pantalla.TINTA, 1.5, true)

## Un dedo que senala, en el lugar del raton.
static func mano(donde: CanvasItem, a: float, lleno: bool) -> void:
	var p := PackedVector2Array([Vector2(-4, -3), Vector2(-4.5, -13), Vector2(-2.5, -15.5), Vector2(0, -15), Vector2(1, -12.5), Vector2(1.2, -3), Vector2(4.4, -4), Vector2(6.2, -2.4), Vector2(8.6, -2.8), Vector2(10, -0.6), Vector2(12, 0), Vector2(12.5, 3), Vector2(11.5, 10), Vector2(8.5, 15), Vector2(-2.5, 15), Vector2(-6.5, 9), Vector2(-10.5, 3), Vector2(-9.5, 0.5), Vector2(-7, 1), Vector2(-4, 5)])
	donde.draw_colored_polygon(p, Color(Pantalla.MANDARINA if lleno else Color.WHITE, a))
	p.append(p[0])
	donde.draw_polyline(p, Color(Pantalla.TINTA, a), 1.9, true)
