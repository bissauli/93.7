class_name Album
extends Cuaderno

signal toca(id: String) # un casete o un disco
signal cerrado
## El cuaderno de fotos de Explorar: una hoja por zona, con el lapiz de lo que falta, y al final el rollo entero.

const LUGAR := [[Vector2(190, 236), -0.06], [Vector2(478, 214), 0.05], [Vector2(352, 494), -0.035], [Vector2(806, 330), 0.06], [Vector2(1090, 292), -0.05]]
const TONOS := [Color(0.79, 0.70, 0.89), Color(0.98, 0.74, 0.64), Color(0.94, 0.78, 0.42), Color(0.88, 0.46, 0.33), Color(0.72, 0.73, 0.78), Color(0.58, 0.82, 0.52), Color(0.68, 0.85, 0.94), Color(0.60, 0.62, 0.86), Color(0.97, 0.93, 0.84)]
const POR_HOJA := 8
const MUSICA := 7 # la hoja de los casetes y los discos, despues de las de fotos
const ROLLO := 8 # y de ahi en adelante, el rollo
const LUGAR_CASETE := [[Vector2(180, 232), -0.05], [Vector2(486, 262), 0.04], [Vector2(330, 486), -0.025]]
const LUGAR_DISCO := [[Vector2(820, 330), -0.035], [Vector2(1096, 362), 0.045]]

var _rollo := PackedStringArray()

const ABRE := 2.0 # segundos
const CIERRA := 0.85
const LEIBLE := 0.84 # desde aca se ven las hojas de siempre sobre el libro
var _libro := Libro.new()
var _vista := TextureRect.new()
var _u := 0.0 # 0 = guardado, 1 = abierto
var _en_mano := false # sobre el mundo, y no sobre la mesa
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
	_libro.cargar(par, _hojas())
	set_process(true)
	_posar()

func cerrar() -> void:
	if not visible or _va < 0: return
	_va = -1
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
	_u = clampf(_u + minf(dt, 0.05) * (1.0 / ABRE if _va > 0 else -1.0 / CIERRA), 0.0, 1.0)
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

## Cualquier tecla o clic mientras se abre lo termina de abrir.
func _input(e: InputEvent) -> void:
	if _va <= 0 or _u >= LEIBLE or not is_visible_in_tree(): return
	if not (e is InputEventKey or e is InputEventMouseButton or e is InputEventJoypadButton) or not e.is_pressed() or e.is_echo() or e.is_action("ui_cancel") or e.is_action("album"): return
	_u = LEIBLE
	get_viewport().set_input_as_handled()

func mostrar() -> void:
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
	return Fotos.LISTA.map(func(f: Array) -> String: return f[0]).filter(func(id: String) -> bool: return Fotos.tiene(id))

func _vecino(cuanto: int) -> String:
	var o := _orden()
	var i := o.find(uno) + cuanto
	return o[i] if i >= 0 and i < o.size() else ""

func _pasar(cuanto: int) -> void:
	if uno == "":
		par = clampi(par + cuanto, 0, _hojas() - 1)
	else:
		uno = _vecino(cuanto)
		var f := Fotos.fila(uno)
		par = f[2] if f.size() else ROLLO + _rollo.find(uno) / POR_HOJA
	_armar("", cuanto)

func _armar(foco := "", paso := 0) -> void:
	for h in _mesa.get_children():
		_mesa.remove_child(h)
		h.queue_free()
	(_fondo.material as ShaderMaterial).set_shader_parameter("par", 0.0 if par % 2 == 0 else 1.0)
	var elegida: Control = null
	var en_rollo := par >= ROLLO
	for i in ROLLO + 1:
		var t := Lengueta.new(TONOS[i], i == mini(par, ROLLO))
		t.position = Vector2(112 + i * 62, -4)
		t.pressed.connect(func() -> void:
			par = i
			uno = ""
			_armar())
		_mesa.add_child(t)
	if uno == "" and par == MUSICA:
		elegida = _musica(foco)
	elif uno == "" and not en_rollo:
		var ids := Fotos.de_hoja(par)
		for i in ids.size():
			var id := ids[i]
			var si := Fotos.tiene(id)
			var p := Polaroid.new(id, si, 196.0, Fotos.textura(Fotos.archivo(id)) if si else Fotos.vista(id), Fotos.fila(id)[1])
			p.position = LUGAR[i][0] - p.size * 0.5
			p.rotation = LUGAR[i][1]
			if si: p.pressed.connect(_mirar.bind(id))
			_mesa.add_child(p)
			if id == foco or elegida == null and si: elegida = p
		_escribir(Fotos.HOJAS[par], Vector2(700, 40), 46)
		_escribir("%d of %d" % [Fotos.cuantas(), Fotos.LISTA.size()], Vector2(42, 646), 38)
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
			_mesa.add_child(p)
			if cual == foco or elegida == null: elegida = p
		_escribir("%d photos" % _rollo.size() if _rollo.size() != 1 else "1 photo", Vector2(42, 646), 38)
	else:
		var f := Fotos.fila(uno)
		var p := Polaroid.new(uno, true, 440.0, Fotos.textura(Fotos.archivo(uno) if f.size() else uno), " ")
		p.titulo = false
		p.position = Vector2(318, 372) - p.size * 0.5
		p.rotation = -0.035
		p.focus_mode = Control.FOCUS_NONE
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_mesa.add_child(p)
		if f.size():
			_escribir(Fotos.HOJAS[f[2]], Vector2(730, 175), 36, Color(Piezas.TINTA, 0.6))
			_escribir(f[1], Vector2(728, 215), 50)
			_escribir(f[3], Vector2(740, 330), 38, Color(0.43, 0.14, 0.33))
	var pie := HBoxContainer.new()
	pie.add_theme_constant_override("separation", 16)
	var tira := Tira.new()
	_mesa.add_child(tira)
	_mesa.add_child(pie)
	if not OS.has_feature("web") and en_rollo and _rollo.size():
		_pie(pie, "Open folder", func() -> void: OS.shell_open(ProjectSettings.globalize_path(Fotos.carpeta)), true)
	var antes := _pie(pie, "Previous", _pasar.bind(-1), par > 0 if uno == "" else _vecino(-1) != "")
	var despues := _pie(pie, "Next", _pasar.bind(1), par < _hojas() - 1 if uno == "" else _vecino(1) != "")
	var atras := _pie(pie, "Back", func() -> void: volver.emit(), true)
	pie.position = Vector2(1250 - pie.get_combined_minimum_size().x, 652)
	tira.position = pie.position - Vector2(34, 0)
	tira.size = Vector2(1400, 80)
	if paso < 0 and not antes.disabled: elegida = antes
	elif paso > 0 and not despues.disabled: elegida = despues
	(elegida if elegida else atras).grab_focus()

## Los casetes de un lado y los discos del otro; lo que falta, en lapiz.
func _musica(foco: String) -> Control:
	var elegida: Control = null
	var van := {"casete": 0, "vinilo": 0}
	for f: Array in Musica.LISTA:
		var n: int = van[f[2]]
		van[f[2]] += 1
		var lugares: Array = LUGAR_DISCO if f[2] == "vinilo" else LUGAR_CASETE
		if n >= lugares.size(): continue
		var p := Pieza.new(f, Musica.tiene(f[0]))
		p.position = lugares[n][0] - p.size * 0.5
		p.rotation = lugares[n][1]
		if p.vivida:
			p.pressed.connect(func() -> void:
				toca.emit(f[0])
				_armar(f[0]))
			if f[0] == foco or elegida == null: elegida = p
		_mesa.add_child(p)
	_escribir("Tapes and records", Vector2(700, 40), 46)
	_escribir("%d of %d" % [Musica.LISTA.filter(func(f: Array) -> bool: return Musica.tiene(f[0])).size(), Musica.LISTA.size()], Vector2(42, 646), 38)
	return elegida

## Un casete o la tapa de un disco, pegado en la hoja. Abajo dice si esta sonando.
class Pieza extends Piezas.Tocable:
	var vivida := false
	var dice := ""
	func _init(f: Array, si: bool) -> void:
		super("", 32)
		vivida = si
		size = Vector2(256, 256) if f[2] == "vinilo" else Vector2(264, 264 * Cinta.ALTO)
		pivot_offset = size * 0.5
		focus_mode = Control.FOCUS_ALL if si else Control.FOCUS_NONE
		if not si: mouse_filter = Control.MOUSE_FILTER_IGNORE
		elif Musica.sonando == f[0]: dice = "playing"
		elif f[2] == "vinilo" and Musica.plato == f[0]: dice = "on the player"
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
		tono = c
		activa = a
		size = Vector2(50, 60 if a else 42)
	func _draw() -> void:
		var pts := PackedVector2Array([Vector2(2, 0), Vector2(size.x - 2, 0), Vector2(size.x - 3, size.y), Vector2(size.x * 0.5, size.y - 11), Vector2(3, size.y - 1)])
		draw_colored_polygon(pts, tono)
		pts.append(pts[0])
		draw_polyline(pts, Piezas.ROJO if has_focus() else Color(Piezas.TINTA, 0.8 if activa else 0.4), 2.6 if has_focus() else 1.6, true)
