class_name Album
extends Cuaderno

signal toca(id: String) # un casete
signal cerrado
signal guia(id: String) # llevame a esa que falta
signal deja(id: String) # la foto que queda para el que sigue
## El cuaderno de fotos de Explorar: una hoja por zona, con el lapiz de lo que falta, y al final el rollo entero.

const LUGAR := [[Vector2(190, 236), -0.06], [Vector2(478, 214), 0.05], [Vector2(352, 494), -0.035], [Vector2(806, 330), 0.06], [Vector2(1090, 292), -0.05]]
const TONOS := [Color(0.79, 0.70, 0.89), Color(0.98, 0.74, 0.64), Color(0.94, 0.78, 0.42), Color(0.88, 0.46, 0.33), Color(0.72, 0.73, 0.78), Color(0.58, 0.82, 0.52), Color(0.68, 0.85, 0.94), Color(0.60, 0.62, 0.86), Color(0.97, 0.93, 0.84)]
const POR_HOJA := 8
const MUSICA := 7 # la hoja de los casetes, despues de las de fotos
const ROLLO := 8 # y de ahi en adelante, el rollo
const LUGAR_CASETE := [[Vector2(180, 232), -0.05], [Vector2(486, 262), 0.04], [Vector2(330, 486), -0.025], [Vector2(838, 262), -0.035], [Vector2(1066, 474), 0.045]]

var guiando := "" # la que falta y se esta buscando
var es_noche := false # en el valle, ahora
var elige := false # se esta por dejar una
var _rollo := PackedStringArray()

const ABRE := 3.8 # segundos
const CIERRA := 1.9
const APURO := 3.5 # veces mas rapido, si se aprieta algo
const LEIBLE := 0.84 # desde aca se ven las hojas de siempre sobre el libro
var _libro := Libro.new()
var _vista := TextureRect.new()
var _u := 0.0 # 0 = guardado, 1 = abierto
var _en_mano := false # sobre el mundo, y no sobre la mesa
var _apuro := 1.0
var _toco := Vector2.INF # donde se apreto el mouse, hasta saber si es un clic o una hoja
var _en_la_mano := false # la hoja
var _venia := [] # [par, uno] de antes de pasarla
var _rapidez := 0.0
var _va := 0 # 1 = se abre, -1 = se cierra

func _ready() -> void:
	super()
	add_child(_libro)
	_vista.texture = _libro.get_texture()
	_vista.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_vista.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	_vista.material = m
	add_child(_vista)
	_vista.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	move_child(_vista, _mesa.get_index()) # sobre la mesa y bajo lo pegado
	_pasa.termino.connect(_paso)
	visible = false
	set_process(false)

func abrir(en_mano := false) -> void:
	mostrar()
	if not visible or _va == 0: _u = 0.0
	_en_mano = en_mano
	_libro.sobre_la_mesa(not en_mano)
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	_va = 1
	_apuro = 1.0
	_libro.cargar(par, _hojas())
	set_process(true)
	_posar()

func cerrar() -> void:
	if not visible or _va < 0: return
	_pasa.acabar()
	_toco = Vector2.INF
	_va = -1
	_apuro = 1.0
	uno = ""
	mouse_filter = Control.MOUSE_FILTER_IGNORE # el menu ya contesta mientras se cierra
	for b: Control in _mesa.find_children("*", "Control", true, false):
		b.focus_mode = Control.FOCUS_NONE
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_u = minf(_u, 1.0)
	_libro.cargar(par, _hojas())
	set_process(true)

## De una vez, sin animar.
func guardar() -> void:
	visible = false
	_va = 0
	_u = 0.0
	_libro.render_target_update_mode = SubViewport.UPDATE_DISABLED
	set_process(false)

func _process(dt: float) -> void:
	_u = clampf(_u + minf(dt, 0.05) * _apuro * (1.0 / ABRE if _va > 0 else -1.0 / CIERRA), 0.0, 1.0)
	_posar()
	if _va < 0 and _u <= 0.0:
		guardar()
		cerrado.emit()
	elif _va > 0 and _u >= 1.0:
		_va = 0
		_libro.render_target_update_mode = SubViewport.UPDATE_DISABLED
		set_process(false)

func _posar() -> void:
	var f := _fondo.material as ShaderMaterial
	modulate.a = smoothstep(0.0, 0.09, _u)
	f.set_shader_parameter("mesa_sola", 1.0 - smoothstep(LEIBLE, LEIBLE + 0.03, _u))
	_fondo.self_modulate.a = lerpf(0.30, 1.0, smoothstep(0.62, LEIBLE, _u)) if _en_mano else 1.0
	var a := 1.0 - smoothstep(LEIBLE + 0.03, 0.97, _u)
	var k := a * modulate.a # premultiplicado: el alfa del padre no llega al color
	_vista.self_modulate = Color(k, k, k, a)
	_vista.visible = a > 0.0
	_mesa.modulate.a = smoothstep(LEIBLE + 0.05, 1.0, _u)
	if _vista.visible: _libro.posar(_u, get_viewport().get_texture().get_size())

## Cualquier tecla o clic mientras se abre lo apura, sin saltos.
func _input(e: InputEvent) -> void:
	if _va == 0 and is_visible_in_tree(): _agarrar(e)
	if _va <= 0 or _u >= LEIBLE or not is_visible_in_tree(): return
	if not (e is InputEventKey or e is InputEventMouseButton or e is InputEventJoypadButton) or not e.is_pressed() or e.is_echo() or e.is_action("ui_cancel") or e.is_action("album"): return
	_apuro = APURO
	get_viewport().set_input_as_handled()

## Con el boton apretado, de derecha a izquierda avanza y al reves vuelve. Un clic sin mover sigue siendo un clic.
func _agarrar(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed:
			var sobre := get_viewport().gui_get_hovered_control()
			_toco = Vector2.INF if sobre and _fijo.is_ancestor_of(sobre) else e.position
			if _toco != Vector2.INF: _pasa.acabar()
		else:
			_toco = Vector2.INF
			if _en_la_mano: _soltar()
	elif e is InputEventMouseMotion and _toco != Vector2.INF:
		if not e.button_mask & MOUSE_BUTTON_MASK_LEFT: # se solto fuera de la ventana
			_toco = Vector2.INF
			if _en_la_mano: _soltar()
			return
		var d: Vector2 = e.position - _toco
		if not _en_la_mano:
			if absf(d.x) < 14.0 or absf(d.x) < absf(d.y): return
			if not _dar_vuelta(-1 if d.x > 0.0 else 1):
				_toco = Vector2.INF
				return
			_en_la_mano = true
			_rapidez = 0.0
			_pasa.agarrar(_toco.x)
		_rapidez = lerpf(_rapidez, e.velocity.x, 0.4)
		_pasa.seguir(e.position.x)
		get_viewport().set_input_as_handled()

func _soltar() -> void:
	_en_la_mano = false
	var v := -_rapidez * _pasa._lado / maxf(size.x, 1.0) # pantallas por segundo
	var sigue := v > 0.45 or v > -0.45 and _pasa.u > 0.42
	_pasa.soltar(1 if sigue else -1, 0.5)

## Lo que hay pasa a la hoja que se dobla, y abajo se arma lo que sigue. Dice si habia hacia donde.
func _dar_vuelta(cuanto: int, a := -1) -> bool:
	_pasa.acabar()
	if a < 0 and (uno == "" and clampi(par + cuanto, 0, _hojas() - 1) == par or uno != "" and _vecino(cuanto) == ""): return false
	_venia = [par, uno]
	_pasa.empezar(cuanto, _fondo.material.duplicate(), _pegado.get_children(), _mesa.position)
	if a >= 0:
		par = a
		uno = ""
	elif uno == "": par += cuanto
	else:
		uno = _vecino(cuanto)
		var f := Fotos.fila(uno)
		par = f[2] if f.size() else ROLLO + _rollo.find(uno) / POR_HOJA
	_armar("", cuanto if a < 0 else 0)
	return true

func _paso(si: bool) -> void:
	_en_la_mano = false
	if si or _venia.is_empty(): return
	par = _venia[0]
	uno = _venia[1]
	_armar()

func mostrar() -> void:
	_pasa.acabar()
	uno = ""
	_rollo = Fotos.rollo()
	par = clampi(par, 0, _hojas() - 1)
	_armar()

func _hojas() -> int:
	return ROLLO + maxi(ceili(_rollo.size() / float(POR_HOJA)), 1)

func _mirar(que: String) -> void:
	uno = que
	_armar()

## Lo que hay para mirar de cerca en orden: las encontradas de esta hoja, o el rollo.
func _orden() -> Array:
	if par >= ROLLO: return Array(_rollo)
	var si := uno == "" or Fotos.tiene(uno) # mirando una que falta, se pasa por las que faltan
	return Fotos.LISTA.map(func(f: Array) -> String: return f[0]).filter(func(id: String) -> bool: return Fotos.tiene(id) == si)

func _vecino(cuanto: int) -> String:
	var o := _orden()
	var i := o.find(uno) + cuanto
	return o[i] if i >= 0 and i < o.size() else ""

func _pasar(cuanto: int) -> void:
	if _dar_vuelta(cuanto): _pasa.soltar(1, 0.75)

func _armar(foco := "", paso := 0) -> void:
	for c: Control in [_pegado, _fijo]:
		for h in c.get_children():
			c.remove_child(h)
			h.queue_free()
	(_fondo.material as ShaderMaterial).set_shader_parameter("par", 0.0 if par % 2 == 0 else 1.0)
	var elegida: Control = null
	var en_rollo := par >= ROLLO
	var falta := false
	var jugando := is_inside_tree() and get_tree().paused # desde el titulo no hay a donde ir
	for i in ROLLO + 1:
		var t := Lengueta.new(TONOS[i], i == mini(par, ROLLO))
		t.position = Vector2(112 + i * 62, -4)
		t.pressed.connect(func() -> void:
			if i == mini(par, ROLLO) and uno == "": return
			if _dar_vuelta(-1 if i < par else 1, i): _pasa.soltar(1, 0.75))
		_fijo.add_child(t)
	if uno == "" and par == MUSICA:
		elegida = _musica(foco)
	elif uno == "" and not en_rollo:
		var ids := Fotos.de_hoja(par)
		for i in ids.size():
			var id := ids[i]
			var si := Fotos.tiene(id)
			var p := Polaroid.new(id, si, 196.0, Fotos.textura(Fotos.archivo(id)) if si else Fotos.vista(id), Fotos.fila(id)[1])
			var solo := i == 3 and ids.size() == 4 # la unica de la hoja derecha, mas al medio
			p.position = (Vector2(948, 350) if solo else LUGAR[i][0]) - p.size * 0.5
			p.rotation = LUGAR[i][1]
			if si or not elige: p.pressed.connect(_mirar.bind(id))
			if id == Vuelta.dejada: # la que dejo el de antes, en su lugar; con la nueva encima, asoma
				var vieja := Origen.Gastada.new(196.0)
				vieja.position = p.position + (Vector2(26, -20) if si else Vector2.ZERO)
				vieja.rotation = p.rotation + (0.13 if si else 0.0)
				_pegado.add_child(vieja)
				if not si: # se toca igual que un lapiz
					vieja.focus_mode = Control.FOCUS_ALL
					vieja.mouse_filter = Control.MOUSE_FILTER_STOP
					if not elige: vieja.pressed.connect(_mirar.bind(id))
					if id == foco: elegida = vieja
					p.free()
					continue
			_pegado.add_child(p)
			if id == foco or elegida == null and si: elegida = p
		_escribir(Fotos.HOJAS[par], Vector2(700, 40), 46)
		_escribir("One of these stays." if elige else "%d of %d" % [Fotos.cuantas(), Fotos.LISTA.size()], Vector2(42, 646), 38)
	elif uno == "":
		_escribir("Every photo", Vector2(700, 40), 46)
		var desde := (par - ROLLO) * POR_HOJA
		for i in POR_HOJA:
			if desde + i >= _rollo.size(): break
			var cual := _rollo[desde + i]
			var p := Polaroid.new(cual, true, 176.0, Fotos.textura(cual), " ")
			p.position = Vector2(150 + (i % 4) * 292 + (40 if i % 4 > 1 else 0), 212 + (i / 4) * 262 + (i % 2) * 14) - p.size * 0.5
			p.rotation = sin((desde + i) * 2.3) * 0.06
			p.pressed.connect(_mirar.bind(cual))
			_pegado.add_child(p)
			if cual == foco or elegida == null: elegida = p
		_escribir("%d photos" % _rollo.size() if _rollo.size() != 1 else "1 photo", Vector2(42, 646), 38)
	else:
		var f := Fotos.fila(uno)
		falta = f.size() > 0 and not Fotos.tiene(uno)
		var p: Polaroid
		if falta and uno == Vuelta.dejada: p = Origen.Gastada.new(440.0)
		elif falta:
			p = Polaroid.new(uno, false, 440.0, Fotos.vista(uno), " ")
			((p.get_child(0) as TextureRect).material as ShaderMaterial).set_shader_parameter("fuerza", 1.0)
		else: p = Polaroid.new(uno, true, 440.0, Fotos.textura(Fotos.archivo(uno) if f.size() else uno), " ")
		p.titulo = false
		p.position = Vector2(318, 372) - p.size * 0.5
		p.rotation = -0.035
		p.focus_mode = Control.FOCUS_NONE
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_pegado.add_child(p)
		if f.size():
			_escribir(Fotos.HOJAS[f[2]], Vector2(730, 175), 36, Color(Piezas.TINTA, 0.6))
			_escribir(f[1], Vector2(728, 215), 50)
			_escribir("It's out there right now." if falta and es_noche and jugando and uno in ["moon", "fireflies"] else Fotos.cuando(uno) if falta else f[3], Vector2(740, 330), 38, Color(0.43, 0.14, 0.33))
	var pie := HBoxContainer.new()
	pie.add_theme_constant_override("separation", 16)
	var tira := Tira.new()
	_fijo.add_child(tira)
	_fijo.add_child(pie)
	if not OS.has_feature("web") and en_rollo and _rollo.size():
		_pie(pie, "Open folder", func() -> void: OS.shell_open(ProjectSettings.globalize_path(Fotos.carpeta)), true)
	if elige and uno != "" and Fotos.fila(uno).size(): _pie(pie, "Leave this one", func() -> void: deja.emit(uno), true)
	if falta and jugando: elegida = _pie(pie, "Stop looking" if guiando == uno else "Take me there", func() -> void: guia.emit(uno), true)
	var antes := _pie(pie, "Previous", _pasar.bind(-1), par > 0 if uno == "" else _vecino(-1) != "")
	var despues := _pie(pie, "Next", _pasar.bind(1), par < _hojas() - 1 if uno == "" else _vecino(1) != "")
	var atras := _pie(pie, "Back", func() -> void: volver.emit(), true)
	pie.position = Vector2(1250 - pie.get_combined_minimum_size().x, 652)
	tira.position = pie.position - Vector2(34, 0)
	tira.size = Vector2(1400, 80)
	if paso < 0 and not antes.disabled: elegida = antes
	elif paso > 0 and not despues.disabled: elegida = despues
	(elegida if elegida else atras).grab_focus()

## Los casetes; lo que falta, en lapiz.
func _musica(foco: String) -> Control:
	var elegida: Control = null
	for i in Musica.LISTA.size():
		var f: Array = Musica.LISTA[i]
		var p := Pieza.new(f, Musica.tiene(f[0]))
		p.position = LUGAR_CASETE[i][0] - p.size * 0.5
		p.rotation = LUGAR_CASETE[i][1]
		if p.vivida:
			p.pressed.connect(func() -> void:
				toca.emit(f[0])
				_armar(f[0]))
			if f[0] == foco or elegida == null: elegida = p
		_pegado.add_child(p)
	_escribir("Tapes", Vector2(700, 40), 46)
	_escribir("%d of %d" % [Musica.LISTA.filter(func(f: Array) -> bool: return Musica.tiene(f[0])).size(), Musica.LISTA.size()], Vector2(42, 646), 38)
	return elegida

## Un casete pegado en la hoja. Abajo dice si esta sonando.
class Pieza extends Piezas.Tocable:
	var vivida := false
	var dice := ""
	func _init(f: Array, si: bool) -> void:
		super("", 32)
		lapiz = false
		vivida = si
		size = Vector2(264, 264 * Cinta.ALTO)
		pivot_offset = size * 0.5
		focus_mode = Control.FOCUS_ALL if si else Control.FOCUS_NONE
		if not si: mouse_filter = Control.MOUSE_FILTER_IGNORE
		elif Musica.sonando == f[0]: dice = "playing"
		var t := TextureRect.new()
		t.texture = Cinta.dibujo(f[0])
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		t.size = size
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if not si:
			var boceto := ShaderMaterial.new()
			boceto.shader = load("res://luna/boceto.gdshader")
			t.material = boceto
		add_child(t)
		focus_entered.connect(func() -> void: scale = Vector2.ONE * 1.05)
		focus_exited.connect(func() -> void: scale = Vector2.ONE)
	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		for k in 4: draw_rect(Rect2(Vector2(1, 2) * (k + 1), size).grow(-k * 0.5), Color(0.15, 0.08, 0.22, 0.07))
		if has_focus(): draw_rect(r.grow(4.0), Color(Pantalla.MANDARINA, 0.95))
		if dice != "": escribir((size.x - ancho(dice)) * 0.5, size.y + 26.0, dice, Piezas.ROJO)

## Una cinta de color por zona.
class Lengueta extends Piezas.Tocable:
	var tono: Color
	var activa := false
	func _init(c: Color, a: bool) -> void:
		super("", 30)
		lapiz = false
		tono = c
		activa = a
		size = Vector2(50, 60 if a else 42)
	func _draw() -> void:
		var pts := PackedVector2Array([Vector2(2, 0), Vector2(size.x - 2, 0), Vector2(size.x - 3, size.y), Vector2(size.x * 0.5, size.y - 11), Vector2(3, size.y - 1)])
		draw_colored_polygon(pts, tono)
		pts.append(pts[0])
		draw_polyline(pts, Piezas.ROJO if has_focus() else Color(Piezas.TINTA, 0.8 if activa else 0.4), 2.6 if has_focus() else 1.6, true)
