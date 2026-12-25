extends CanvasLayer
## El menu del principio (Story y Explore), la hoja de la pausa, las opciones, las teclas y lo que se guarda. Las piezas estan en piezas.gd.

signal elegir(estrofa: int)
signal seguir
signal recargar
signal al_titulo
signal explorar

const CAPITULOS := ["The morning", "The waterline", "Do not cry", "The apple tree"]
# accion: [como se llama, tecla primaria, secundaria]; un boton del mouse se guarda en negativo
const TECLAS := {"adelante": ["Move forward", KEY_W, KEY_UP], "izquierda": ["Move left", KEY_A, KEY_LEFT], "derecha": ["Move right", KEY_D, KEY_RIGHT],
	"atras": ["Move backward", KEY_S, KEY_DOWN], "sostener": ["Hold", -MOUSE_BUTTON_LEFT, KEY_SPACE], "correr": ["Run", KEY_SHIFT, 0]}
const RATON := {MOUSE_BUTTON_LEFT: "Left Mouse Button", MOUSE_BUTTON_RIGHT: "Right Mouse Button", MOUSE_BUTTON_MIDDLE: "Middle Mouse Button", MOUSE_BUTTON_XBUTTON1: "Mouse Button 4", MOUSE_BUTTON_XBUTTON2: "Mouse Button 5"}
static var archivo := "user://a_whisper_and_a_sigh.cfg"

var en := 0 # donde se sigue: la ultima estrofa empezada; 0 = nada para seguir
var alcanzada := 0
var volumen := 1.0
var mouse := 1.0
var completa := true
var recuerdos: Array[String] = [] # los ya vividos
var teclas := {} # accion -> [primaria, secundaria]

var hoja := Control.new() # el papel de la pausa y las opciones
var _fondo := ColorRect.new()
var _centro := CenterContainer.new() # etiquetas del titulo
var _lista := CenterContainer.new() # renglones de la hoja
var _version: Piezas.Etiqueta
var pagina := "" # "", titulo, historia, capitulos, pausa, opciones, teclas, recuerdos, fotos
var _pila: Array[String] = []
var cuaderno := Cuaderno.new()
var album := Album.new()
var en_valle := false # la pausa de Explorar es otra
var _pluma := Piezas.Pluma.new()
var _espera := [] # [accion, cual, casilla] mientras se elige una tecla

func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	leer()
	_llenar(self, hoja)
	var m := ShaderMaterial.new()
	m.shader = load("res://luna/hoja.gdshader")
	m.set_shader_parameter("papel", load("res://luna/papel.png"))
	_fondo.material = m
	_llenar(hoja, _fondo)
	_llenar(hoja, _pluma)
	_llenar(hoja, _lista)
	_llenar(self, _centro)
	_llenar(self, cuaderno)
	cuaderno.mouse_filter = Control.MOUSE_FILTER_STOP
	cuaderno.volver.connect(atras)
	_llenar(self, album)
	album.mouse_filter = Control.MOUSE_FILTER_STOP
	album.volver.connect(atras)
	cuaderno.salir.connect(func():
		if "pausa" in _pila: seguir.emit()
		else: _raiz("titulo"))
	_centro.anchor_top = 0.35
	_centro.anchor_bottom = 0.97
	_version = Piezas.Etiqueta.new("v " + str(ProjectSettings.get_setting("application/config/version", "1.0")), 3, 24)
	_version.suelta = true
	add_child(_version)
	_version.anchor_left = 1.0
	_version.anchor_right = 1.0
	_version.offset_left = -30.0 - _version.custom_minimum_size.x
	_version.offset_right = -30.0
	_version.offset_top = 24.0
	_version.offset_bottom = 24.0 + _version.custom_minimum_size.y
	ir("")

func _llenar(padre: Node, c: Control) -> void:
	padre.add_child(c)
	c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	c.mouse_filter = Control.MOUSE_FILTER_STOP if c == hoja else Control.MOUSE_FILTER_IGNORE

func _process(_dt: float) -> void:
	if hoja.visible:
		(_fondo.material as ShaderMaterial).set_shader_parameter("relacion", hoja.size.x / maxf(hoja.size.y, 1.0))

# ---------- lo que se guarda ----------
func leer() -> void:
	var c := ConfigFile.new()
	c.load(archivo) # si no esta o esta roto quedan los valores de fabrica
	en = clampi(int(_numero(c, "story", "at", 0)), 0, 4)
	alcanzada = clampi(maxi(int(_numero(c, "story", "reached", 0)), en), 0, 4)
	volumen = clampf(_numero(c, "options", "volume", 1.0), 0.0, 1.0)
	mouse = clampf(_numero(c, "options", "mouse", 1.0), 0.25, 2.5)
	completa = _numero(c, "options", "fullscreen", 0.0 if OS.has_feature("web") else 1.0) > 0.5
	recuerdos.clear()
	var vistos: Variant = c.get_value("story", "memories", [])
	if vistos is Array:
		for id: String in Recuerdos.ids():
			if id in vistos: recuerdos.append(id)
	for a: String in TECLAS:
		var v: Variant = c.get_value("keys", a, [])
		teclas[a] = [TECLAS[a][1], TECLAS[a][2]]
		if v is Array and v.size() == 2 and v[0] is int and v[1] is int and (v[0] != 0 or v[1] != 0):
			teclas[a] = [v[0], v[1]]
	_aplicar_teclas()
	_aplicar_volumen()
	if OS.has_feature("template") and not OS.has_feature("web"):
		_aplicar_pantalla()

func _numero(c: ConfigFile, seccion: String, clave: String, si_no: float) -> float:
	var v: Variant = c.get_value(seccion, clave, si_no)
	return float(v) if (v is int or v is float) and is_finite(v) else si_no

func guardar() -> void:
	var c := ConfigFile.new()
	c.set_value("story", "at", en)
	c.set_value("story", "reached", alcanzada)
	c.set_value("story", "memories", recuerdos)
	for a: String in teclas:
		c.set_value("keys", a, teclas[a])
	c.set_value("options", "volume", volumen)
	c.set_value("options", "mouse", mouse)
	c.set_value("options", "fullscreen", 1 if completa else 0)
	var e := c.save(archivo)
	if e != OK:
		push_warning("could not save: " + error_string(e))

func llegar(estrofa: int) -> void: # 0 = termino
	en = estrofa
	alcanzada = maxi(alcanzada, estrofa)
	guardar()

func recordar(id: String) -> void:
	if not id in recuerdos:
		recuerdos.append(id)
		guardar()

func _aplicar_teclas() -> void:
	for a: String in teclas:
		if InputMap.has_action(a):
			InputMap.action_erase_events(a)
		else:
			InputMap.add_action(a)
		for k: int in teclas[a]:
			if k > 0:
				var e := InputEventKey.new()
				e.physical_keycode = k as Key
				InputMap.action_add_event(a, e)
			elif k < 0:
				var b := InputEventMouseButton.new()
				b.button_index = -k as MouseButton
				InputMap.action_add_event(a, b)

func nombre(k: int) -> String:
	if k == 0:
		return "-"
	if k < 0:
		return RATON.get(-k, "Mouse Button %d" % -k)
	var real := KEY_NONE # el nombre, segun el teclado de cada uno
	if DisplayServer.get_name() != "headless":
		real = DisplayServer.keyboard_get_keycode_from_physical(k as Key)
	return OS.get_keycode_string(real if real != KEY_NONE else k as Key)

## Una tecla que ya usaba otra accion se cambia de lugar con la vieja: nada queda sin tecla.
func cambiar_tecla(accion: String, cual: int, k: int) -> void:
	var antes: int = teclas[accion][cual]
	for a: String in teclas:
		for i in 2:
			if teclas[a][i] == k:
				teclas[a][i] = antes
	teclas[accion][cual] = k
	_aplicar_teclas()
	guardar()

func _aplicar_volumen() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volumen * volumen, 0.0001)))
	AudioServer.set_bus_mute(0, volumen < 0.01)

func _aplicar_pantalla() -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if completa else DisplayServer.WINDOW_MODE_WINDOWED)

# ---------- paginas ----------
## Abre una pagina encima de la que esta; atras() vuelve.
func abrir(a: String) -> void:
	_pila.append(pagina)
	ir(a)

func _raiz(a: String) -> void:
	_pila.clear()
	ir(a)

func ir(a: String) -> void:
	pagina = a
	_espera = []
	if a in ["", "titulo", "pausa"]:
		_pila.clear()
	for c in [_centro, _lista]:
		for h in c.get_children():
			c.remove_child(h)
			h.queue_free()
	visible = a != ""
	var en_hoja := a in ["pausa", "opciones", "teclas"]
	hoja.visible = en_hoja
	_pluma.manchas = a != "teclas" # que no tapen la tabla
	_pluma.queue_redraw()
	_lista.offset_right = -190.0 if a == "teclas" else 0.0
	cuaderno.visible = a == "recuerdos"
	album.visible = a == "fotos"
	_version.visible = a == "titulo"
	if a == "":
		return
	if a == "recuerdos":
		cuaderno.abrir(recuerdos)
		return
	if a == "fotos":
		album.mostrar()
		return
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 0 if a == "teclas" else 4 if en_hoja else 10)
	(_lista if en_hoja else _centro).add_child(col)
	var web := OS.has_feature("web")
	match a:
		"titulo":
			_palabra(col, "Story", abrir.bind("historia"))
			_palabra(col, "Explore", func(): explorar.emit())
			_palabra(col, "Photos", abrir.bind("fotos"))
			_palabra(col, "Options", abrir.bind("opciones"))
			if not web:
				_palabra(col, "Exit", func(): get_tree().quit())
		"historia":
			if en > 0:
				_palabra(col, "Continue", func(): elegir.emit(en))
			_palabra(col, "New game", func(): elegir.emit(1))
			if alcanzada > 0:
				_palabra(col, "Chapters", abrir.bind("capitulos"))
			_palabra(col, "Memories", abrir.bind("recuerdos"))
			_palabra(col, "Back", atras)
		"capitulos":
			for i in alcanzada:
				_palabra(col, CAPITULOS[i], func(): elegir.emit(i + 1))
			_palabra(col, "Back", atras)
		"pausa":
			_palabra(col, "Resume game", func(): seguir.emit())
			if en_valle:
				_palabra(col, "Photos", abrir.bind("fotos"))
			else:
				_palabra(col, "Memories", abrir.bind("recuerdos"))
			_palabra(col, "Settings", abrir.bind("opciones"))
			if not en_valle:
				_palabra(col, "Reload last checkpoint", func(): recargar.emit())
			_palabra(col, "Exit to main menu", func(): al_titulo.emit())
		"opciones":
			var v := Piezas.Deslizador.new("Volume", volumen)
			v.cambio.connect(func(x: float):
				volumen = x
				_aplicar_volumen())
			v.listo.connect(guardar)
			col.add_child(v)
			# La mitad de la linea es la sensibilidad normal.
			var s := Piezas.Deslizador.new("Mouse sensitivity", (mouse - 0.25) / 1.5 if mouse <= 1.0 else 0.5 + (mouse - 1.0) / 3.0)
			s.cambio.connect(func(x: float): mouse = 0.25 + x * 1.5 if x <= 0.5 else 1.0 + (x - 0.5) * 3.0)
			s.listo.connect(guardar)
			col.add_child(s)
			var b := Piezas.Renglon.new("Fullscreen", 470)
			b.lado = "yes" if completa else "no"
			b.pressed.connect(func():
				completa = not completa
				b.lado = "yes" if completa else "no"
				b.queue_redraw()
				_aplicar_pantalla()
				guardar())
			col.add_child(b)
			_palabra(col, "Keybinding", abrir.bind("teclas"))
			_palabra(col, "Back", atras)
		"teclas":
			_tabla(col)
	var primero := col.find_children("*", "Button", true, false)[0] as Control
	primero.grab_focus()
	var hojas: Control = hoja if en_hoja else _centro
	hojas.modulate.a = 0.0
	create_tween().tween_property(hojas, "modulate:a", 1.0, 0.3)

func _palabra(col: Node, texto: String, hace: Callable) -> void:
	var b: Button = Piezas.Renglon.new(texto) if hoja.visible else Piezas.Etiqueta.new(texto, col.get_child_count())
	b.pressed.connect(hace)
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN if hoja.visible else Control.SIZE_SHRINK_CENTER
	col.add_child(b)

func _tabla(col: VBoxContainer) -> void:
	var tinta := func(t: String, cuerpo: int, ancho: float) -> Label:
		var l := Label.new()
		l.text = t
		l.custom_minimum_size.x = ancho
		l.add_theme_font_override("font", Pantalla.LETRA)
		l.add_theme_font_size_override("font_size", cuerpo)
		l.add_theme_color_override("font_color", Pantalla.TINTA)
		return l
	col.add_child(tinta.call("Keybinding", 58, 0))
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 6)
	g.add_theme_constant_override("v_separation", 2)
	col.add_child(g)
	for t in ["", "Primary key", "Secondary key"]:
		var l: Label = tinta.call(t, 32, 230 if t == "" else 250)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.modulate.a = 0.7
		g.add_child(l)
	for a: String in TECLAS:
		g.add_child(tinta.call(TECLAS[a][0], 36, 230))
		for i in 2:
			var c := Piezas.Tecla.new()
			c.name = "%s_%d" % [a, i]
			c.poner(nombre(teclas[a][i]))
			c.pressed.connect(func(): _esperar(a, i, c))
			g.add_child(c)
	var aire := Control.new()
	aire.custom_minimum_size.y = 14
	col.add_child(aire)
	var pie := HBoxContainer.new()
	pie.add_theme_constant_override("separation", 40)
	pie.alignment = BoxContainer.ALIGNMENT_END
	col.add_child(pie)
	for p: Array in [["Reset changes", _de_fabrica], ["Back", atras]]:
		var b := Piezas.Pie.new(p[0])
		b.pressed.connect(p[1])
		pie.add_child(b)

func _esperar(accion: String, cual: int, c: Piezas.Tecla) -> void:
	_espera = [accion, cual]
	c.poner("press a key...", true)

func _de_fabrica() -> void:
	for a: String in TECLAS:
		teclas[a] = [TECLAS[a][1], TECLAS[a][2]]
	_aplicar_teclas()
	guardar()
	ir("teclas")

func atras() -> void:
	if pagina == "recuerdos" and cuaderno.cerrar_uno() or pagina == "fotos" and album.cerrar_uno():
		return
	if pagina in ["opciones", "teclas"]:
		guardar()
	if pagina == "pausa":
		seguir.emit()
	elif _pila.size():
		var a: String = _pila.pop_back()
		var resto := _pila.duplicate()
		ir(a)
		_pila = resto

func _input(e: InputEvent) -> void:
	if not visible:
		return
	if _espera.size() and (e is InputEventKey or e is InputEventMouseButton) and e.pressed and not e.is_echo():
		get_viewport().set_input_as_handled()
		var k: int = -e.button_index if e is InputEventMouseButton else e.physical_keycode if e.physical_keycode else e.keycode
		if k in [-MOUSE_BUTTON_WHEEL_UP, -MOUSE_BUTTON_WHEEL_DOWN, -MOUSE_BUTTON_WHEEL_LEFT, -MOUSE_BUTTON_WHEEL_RIGHT, 0]:
			return
		var quien := _espera
		if k != KEY_ESCAPE: # Esc es de la pausa: aca solo se arrepiente
			cambiar_tecla(quien[0], quien[1], k)
		ir("teclas")
		(_lista.find_child("%s_%d" % quien, true, false) as Control).grab_focus()
	elif e.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		atras()
