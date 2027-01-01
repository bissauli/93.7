class_name Arrugado
extends CanvasLayer
## "& start again": la pantalla blanca se hace un bollo y el bollo se abre en una hoja. Arriba esta lo que escribio el de antes;
## abajo escribe el que se va, para el que sigue. El punto final es una gota de tinta donde ya nada el microbio que sigue.

signal termino

const HOJA_TXT := "res://luna/musica/original/hoja.txt" # lo primero que se lee, cuando todavia no escribio nadie: solo en esta PC, como las canciones
const DICE := "I came up from the river.\nSomebody was waiting on the dock.\nIt took me a while to see who."
const ARRUGA := Vector2(0.25, 2.7)
const ABRE := Vector2(3.7, 6.1)
const ESCRIBE := 6.5
const LETRA := 0.060 # segundos por letra
const FOV := 40.0

var t := 0.0
var sonido: Sonido
var _escribe_hasta := 0.0
var _texto := DICE
var _cuerpo := 70
var _vista := SubViewport.new()
var _cam := Camera3D.new()
var _hoja := MeshInstance3D.new()
var _papel := SubViewport.new()
var _label := Label.new()
var _m := ShaderMaterial.new()
var _gota := ColorRect.new()
var _agua := ColorRect.new()
var _celula := Bicho.new()
var _todo := Control.new()
var _hecho := {}
var _saltar := false
const LINEAS := 3
const ANCHO := 1030.0
var _mio := PackedStringArray([""]) # lo que se escribe para el que sigue
var _suyo := Label.new()
var _punta := Control.new() # donde va a caer la proxima letra
var _boton: Piezas.Etiqueta
var _leido := 0.0 # cuando se termino de leer lo de antes
var _escribiendo := false
var _baja := 0.0 # la hoja sube para dejar lugar
var _pasa := 0.0
var _teclas: Teclado # sin teclado de verdad, uno de papel

func _init(antes: Texture2D = null, tono := 0) -> void:
	layer = 6
	_m.shader = load("res://luna/hoja_escrita.gdshader")
	_m.set_shader_parameter("papel", load("res://luna/papel.png"))
	if antes == null:
		var im := Image.create(8, 8, false, Image.FORMAT_RGB8)
		im.fill(Pantalla.PAPEL)
		antes = ImageTexture.create_from_image(im)
	_m.set_shader_parameter("antes", antes)
	_celula.tono = tono
	var de_antes := Vuelta.mensaje()
	if de_antes != "": _texto = de_antes
	elif FileAccess.file_exists(HOJA_TXT):
		var suyo := FileAccess.get_file_as_string(HOJA_TXT).strip_edges()
		if suyo != "": _texto = suyo.replace("\r", "").trim_prefix("\ufeff")
	for l: String in _texto.split("\n"): # una linea larga achica la letra: tiene que entrar en lo que muestra la camara
		_cuerpo = mini(_cuerpo, int(70.0 * ANCHO / maxf(Pantalla.LETRA.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1, 70).x, 1.0)))

func _ready() -> void:
	_llenar(_todo, self)
	_todo.mouse_filter = Control.MOUSE_FILTER_STOP
	_agua.material = Comer.material("fondo") # atras de la hoja ya esta el agua honda
	(_agua.material as ShaderMaterial).set_shader_parameter("orilla", 0.0)
	(_agua.material as ShaderMaterial).set_shader_parameter("hondo", 0.80)
	_agua.modulate = Color(0.62, 0.58, 0.78)
	_llenar(_agua, _todo)
	_papel.size = Vector2i(1920, 1080)
	_papel.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_papel)
	var renglones := Control.new()
	renglones.size = _papel.size
	renglones.draw.connect(_rayar.bind(renglones))
	_papel.add_child(renglones)
	_label.position = Vector2(330, 172)
	_label.add_theme_font_override("font", Pantalla.LETRA)
	_label.add_theme_font_size_override("font_size", _cuerpo)
	_label.add_theme_color_override("font_color", Pantalla.TINTA)
	_label.add_theme_constant_override("line_spacing", int(Pantalla.LETRA.get_height(70) - Pantalla.LETRA.get_height(_cuerpo)))
	_label.material = Comer.material("letra")
	_label.text = _texto
	_label.visible_characters = 0
	_papel.add_child(_label)
	_suyo.position = _label.position + Vector2(0, (_texto.get_slice_count("\n") + 1) * RENGLON)
	_suyo.add_theme_font_override("font", Pantalla.LETRA)
	_suyo.add_theme_font_size_override("font_size", 70)
	_suyo.add_theme_color_override("font_color", Pantalla.TINTA)
	_suyo.add_theme_constant_override("line_spacing", 0)
	_suyo.material = Comer.material("letra")
	_papel.add_child(_suyo)
	_punta.draw.connect(func() -> void: _punta.draw_polyline(PackedVector2Array([Vector2(1, -52), Vector2(-1, -30), Vector2(2, -12), Vector2(0, 8)]), Pantalla.CIRUELA, 5.0, true))
	_punta.visible = false
	_papel.add_child(_punta)
	_m.set_shader_parameter("escrita", _papel.get_texture())
	_vista.own_world_3d = true
	_vista.transparent_bg = true
	_vista.msaa_3d = Viewport.MSAA_4X
	add_child(_vista)
	var q := PlaneMesh.new()
	q.orientation = PlaneMesh.FACE_Z
	q.size = Vector2(32.0 / 9.0, 2.0)
	q.subdivide_width = 256
	q.subdivide_depth = 144
	_hoja.mesh = q
	_hoja.material_override = _m
	_hoja.extra_cull_margin = 8.0
	_vista.add_child(_hoja)
	_cam.fov = FOV
	_cam.near = 0.02
	_vista.add_child(_cam)
	_cam.current = true
	var se_ve := TextureRect.new()
	se_ve.texture = _vista.get_texture()
	se_ve.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_llenar(se_ve, _todo)
	_gota.material = Comer.material("gota")
	_llenar(_gota, _todo)
	_celula.clavado = false
	_celula.modulate.a = 0.0
	_todo.add_child(_celula)
	var grano := ColorRect.new()
	grano.material = Comer.material("grano")
	_llenar(grano, self)
	_boton = Piezas.Etiqueta.new("Leave it here", 4)
	_boton.modulate.a = 0.0
	_boton.visible = false
	_boton.pressed.connect(terminar)
	_todo.add_child(_boton)
	if Tactil.hay:
		_teclas = Teclado.new()
		_llenar(_teclas, _todo)
		_teclas.visible = false
		_teclas.letra.connect(poner)
		_teclas.borrar.connect(_borrar)
		_teclas.renglon.connect(_renglon)
	_leido = ESCRIBE + _texto.length() * LETRA
	_escribe_hasta = 1e9 # hasta que deje la suya
	vivir(0.0)

func _llenar(c: Control, padre: Node) -> void:
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	padre.add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

const RENGLON := 84.0
func _rayar(c: Control) -> void: # una hoja de cuaderno, rayada a mano
	c.draw_rect(Rect2(Vector2.ZERO, c.size), Pantalla.PAPEL)
	var raya := func(a: Vector2, b: Vector2, color: Color, ancho: float, i: int) -> void:
		var p := PackedVector2Array()
		for j in 41: p.append(a.lerp(b, j / 40.0) + (b - a).orthogonal().normalized() * (1.8 * sin(j * 0.31 + i * 2.1) + 1.0 * sin(j * 0.9 + i)))
		c.draw_polyline(p, color, ancho, true)
	for i in 10: raya.call(Vector2(0, 250 + i * RENGLON), Vector2(c.size.x, 250 + i * RENGLON), Color(0.55, 0.66, 0.86, 0.75), 2.6, i)
	raya.call(Vector2(262, 0), Vector2(262, c.size.y), Color(0.93, 0.50, 0.52, 0.8), 3.0, 3)
	for y: float in [190.0, 540.0, 890.0]: c.draw_circle(Vector2(118, y), 25.0, Color(0.42, 0.38, 0.58), true, -1.0, true)

func saltar() -> void:
	if _escribiendo: terminar()
	else: _saltar = true

## Lo que quedo escrito pasa al que sigue, y la hoja se moja.
func terminar() -> void:
	if not _escribiendo: return
	_escribiendo = false
	while _mio.size() > 1 and _mio[-1].strip_edges() == "": _mio.remove_at(_mio.size() - 1)
	_mostrar()
	_punta.visible = false
	_boton.visible = false
	if _teclas: _teclas.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_HIDDEN
	Vuelta.escribir("\n".join(_mio))
	_escribe_hasta = t

static func _mide(s: String) -> float: return Pantalla.LETRA.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 70).x

## Una letra mas. Si no entra, la palabra baja al renglon siguiente; en el ultimo no hay mas lugar.
func poner(letra: String) -> void:
	if not _escribiendo or not Pantalla.LETRA.has_char(letra.unicode_at(0)): return
	var l := _mio[-1] + letra
	if _mide(l) > ANCHO:
		if _mio.size() >= LINEAS: return
		var corte := l.rfind(" ")
		if letra == " ":
			_mio.append("")
		elif corte > 0:
			_mio[-1] = l.left(corte)
			_mio.append(l.substr(corte + 1))
		else: _mio.append(letra)
	else: _mio[-1] = l
	if _pasa <= 0.0:
		_pasa = 0.16
		Lapiz.pasar()
	_mostrar()

func _borrar() -> void:
	if _mio[-1] != "": _mio[-1] = _mio[-1].left(-1)
	elif _mio.size() > 1: _mio.remove_at(_mio.size() - 1)
	_mostrar()

func _renglon() -> void: # Enter: otro renglon, o ya esta
	if _mio[-1].strip_edges() == "" or _mio.size() >= LINEAS: terminar()
	else:
		_mio.append("")
		_mostrar()

func _mostrar() -> void:
	_suyo.text = "\n".join(_mio)
	_punta.position = _suyo.position + Vector2(_mide(_mio[-1]) + 10.0, (_mio.size() - 1 + 0.72) * RENGLON)

func _input(e: InputEvent) -> void:
	if e.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		if t > 0.5: saltar()
		return
	if e is InputEventJoypadButton and e.is_action_pressed("ui_accept"): terminar()
	var k := e as InputEventKey
	if k == null or not _escribiendo or k.keycode >= KEY_F1 and k.keycode <= KEY_F35: return
	get_viewport().set_input_as_handled() # mientras se escribe, las letras son letras
	if not k.pressed: return
	if k.keycode == KEY_BACKSPACE: _borrar()
	elif k.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		if not k.echo and not k.alt_pressed: _renglon()
	elif k.unicode >= 32 and k.unicode != 127 and (not k.ctrl_pressed or k.alt_pressed): poner(char(k.unicode))

func _process(dt: float) -> void: vivir(minf(dt, 0.05))

func _una_vez(que: String, hace: Callable) -> void:
	if _hecho.has(que): return
	_hecho[que] = true
	if sonido: hace.call()

## Donde queda, en la hoja, el punto final.
func _punto() -> Vector2:
	if _mio[-1].strip_edges() != "":
		var fin := _mio[-1].strip_edges(false, true)
		return _suyo.position + Vector2(_mide(fin) + (-5.0 if fin.ends_with(".") else 18.0), (_mio.size() - 1 + 0.755) * RENGLON)
	var l := maxi(_label.get_line_count() - 1, 0)
	var ultima := _texto.get_slice("\n", _texto.get_slice_count("\n") - 1)
	var ancho := Pantalla.LETRA.get_string_size(ultima, HORIZONTAL_ALIGNMENT_LEFT, -1, _cuerpo).x
	return _label.position + Vector2(ancho + (-5.0 if ultima.ends_with(".") else 18.0), (l + 0.755) * RENGLON)

func _en_la_hoja(p: Vector2) -> Vector3: return Vector3((p.x / 1920.0 - 0.5) * 32.0 / 9.0, (0.5 - p.y / 1080.0) * 2.0, 0.0)

func vivir(dt: float) -> void:
	if _hecho.has("fin"): return
	t += dt
	_pasa -= dt
	if _escribe_hasta > 1e8:
		if _saltar and t < _leido: t = _leido + 0.7
		_saltar = false
		if t >= _leido + 0.7:
			t = _leido + 0.7 if not _escribiendo else t
			if not _escribiendo:
				_escribiendo = true
				_mostrar()
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		if _escribiendo:
			_baja = move_toward(_baja, 1.0, dt / 1.6)
			_punta.visible = fposmod(t, 1.0) < 0.62
			_boton.visible = _baja > 0.6
			_boton.modulate.a = move_toward(_boton.modulate.a, 1.0, dt)
			_boton.position = _todo.size - _boton.custom_minimum_size - Vector2(70, 56)
			if _teclas: # la hoja queda arriba, y el papelito en la esquina
				_teclas.visible = _baja > 0.3
				_teclas.modulate.a = _boton.modulate.a if _boton.visible else 0.0
				_boton.position = Vector2(_todo.size.x - _boton.custom_minimum_size.x - 50.0, 36.0)
	elif _saltar and t < _escribe_hasta + 3.2: t = _escribe_hasta + 3.2
	var tam := _todo.size
	if Vector2(_vista.size) != tam and tam.x > 8.0: _vista.size = Vector2i(tam)
	var cierra := smoothstep(ARRUGA.x, ARRUGA.y, t)
	var abre := smoothstep(ABRE.x, ABRE.y, t)
	var bollo := pow(cierra, 0.85) * (1.0 - abre)
	_una_vez("arruga", func() -> void: sonido.suena("arruga", -5.0))
	if t > ABRE.x: _una_vez("abre", func() -> void: sonido.suena("desarruga", -3.0))
	_m.set_shader_parameter("bollo", bollo)
	_m.set_shader_parameter("marca", 0.010 * smoothstep(ARRUGA.x, ARRUGA.y, t) * lerpf(1.0, 0.55, smoothstep(ABRE.y, ABRE.y + 1.5, t)))
	_m.set_shader_parameter("cual", 1.0 if t > (ARRUGA.y + ABRE.x) * 0.5 else 0.0)
	# El bollo cae un poco, gira, y vuelve a la mano.
	var solo := smoothstep(0.4, 1.0, bollo)
	_hoja.rotation = Vector3(0.7 * sin(t * 1.3), t * 1.1 - 3.5, 0.5 * sin(t * 0.9)) * solo
	_hoja.position = Vector3(0, -0.16 * sin(PI * clampf((t - 2.2) / 2.0, 0.0, 1.0)), 0.0)
	# La camara: de lejos, a los renglones, y adentro del punto.
	var lejos := 1.0 / tan(deg_to_rad(FOV * 0.5))
	var p := _en_la_hoja(_punto())
	var lee := smoothstep(ABRE.y - 0.6, ABRE.y + 2.4, t)
	var entra := smoothstep(_escribe_hasta + 0.7, _escribe_hasta + 4.4, t)
	var mira := Vector3(0, 0, 0).lerp(Vector3(-0.30, lerpf(0.42, -0.17 if _teclas else 0.14, smoothstep(0.0, 1.0, _baja)), 0), lee).lerp(p, smoothstep(0.0, 0.55, entra))
	_cam.position = mira + Vector3(0, 0, lerpf(lejos, lejos * lerpf(0.62, 0.90 if _teclas else 0.72, smoothstep(0.0, 1.0, _baja)), lee) * pow(0.045, entra))
	_label.visible_characters = clampi(int((t - ESCRIBE) / LETRA), 0, _texto.length())
	_label.modulate.a = lerpf(1.0, 0.62, _baja) # tinta de hace mucho
	if t > ESCRIBE and t < _leido: _una_vez("lapiz%d" % int((t - ESCRIBE) / 1.5), func() -> void: sonido.suena("garabato", -12.0))
	# La gota.
	var moja := clampf((t - _escribe_hasta - 0.25) / 4.4, 0.0, 1.0)
	var g := _gota.material as ShaderMaterial
	var en := Vector2(0.5, 0.5) * tam
	if is_inside_tree() and moja > 0.0: en = _cam.unproject_position(p) * tam / Vector2(_vista.size)
	g.set_shader_parameter("tam", tam)
	g.set_shader_parameter("donde", en)
	g.set_shader_parameter("radio", 0.0 if moja <= 0.0 else lerpf(5.0, 13.0, smoothstep(0.0, 0.2, moja)) * pow(170.0, smoothstep(0.12, 1.0, moja)))
	g.set_shader_parameter("hondo", smoothstep(0.5, 0.95, moja))
	if moja > 0.0: _una_vez("gota", func() -> void: sonido.suena("burbuja", -14.0, 0.7))
	_celula.position = en.lerp(tam * 0.5, smoothstep(0.35, 0.9, moja)) + Vector2(sin(t * 1.3), cos(t * 1.7)) * 9.0 * moja
	_celula.scale = Vector2.ONE * lerpf(0.05, 30.0 / 42.0, smoothstep(0.30, 0.95, moja))
	_celula.rotation = lerpf(-2.4, 0.0, smoothstep(0.3, 1.0, moja))
	var se_va := smoothstep(_escribe_hasta + 5.3, _escribe_hasta + 6.1, t)
	_celula.modulate = Color(0.74, 0.71, 0.90, smoothstep(0.34, 0.60, moja) * (1.0 - se_va))
	if se_va >= 1.0:
		_hecho["fin"] = true
		termino.emit()
