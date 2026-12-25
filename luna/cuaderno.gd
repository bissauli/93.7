class_name Cuaderno
extends Control
## La galeria de recuerdos: un cuaderno abierto con polaroids pegadas. Lo que todavia no se vivio tiene candado.

signal volver
signal salir

const PAR := [["river", "basket", "leaf", "bed", "two"], ["moon", "half", "seed", "bloom", "petal"]]
# centro y giro de cada polaroid, en una mesa de 1280 x 720
const SITIO := [
	[[Vector2(172, 214), -0.07], [Vector2(466, 208), 0.05], [Vector2(345, 494), -0.04], [Vector2(800, 330), 0.07], [Vector2(1085, 300), -0.06]],
	[[Vector2(180, 250), 0.06], [Vector2(455, 370), -0.07], [Vector2(790, 245), -0.05], [Vector2(1090, 215), 0.08], [Vector2(965, 485), -0.03]]]
# Lo que se dijo en ese momento.
const DICHO := {"basket": "I brought apples.\nAnd your tangerine.", "leaf": "Alright. I'll leave it\nhere for you.", "bed": "I was the one\nthey asked.",
	"two": "You were a terrible swimmer.\nYou laughed anyway.", "moon": "You used to say the moon\nwas a tangerine somebody\nleft behind in the sky.", "half": "I'll leave you\nthe bigger half.",
	"seed": "The first year,\nshe came every day.", "bloom": "She came back."}
const CAPITULO := ["The morning", "The waterline", "Do not cry", "The apple tree"]

var vistos: Array[String] = []
var par := 0
var uno := "" # el que se mira de cerca
var _fondo := ColorRect.new()
var _mesa := Control.new()

func _ready() -> void:
	var m := ShaderMaterial.new()
	m.shader = load("res://luna/cuaderno.gdshader")
	m.set_shader_parameter("papel", load("res://luna/papel.png"))
	_fondo.material = m
	_fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fondo)
	_fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_mesa)
	_mesa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(_medir)
	_medir()

func _medir() -> void:
	(_fondo.material as ShaderMaterial).set_shader_parameter("tam", size.max(Vector2.ONE))
	_mesa.size = Vector2(1280, 720)
	_mesa.position = Vector2((size.x - 1280.0) * 0.5, size.y - 720.0)

func abrir(ya: Array[String]) -> void:
	vistos = ya
	uno = ""
	_armar()

## Si se mira uno de cerca, vuelve a las hojas. Dice si habia algo que cerrar.
func cerrar_uno() -> bool:
	if uno == "":
		return false
	var cual := uno
	uno = ""
	_armar(cual)
	return true

func _mirar(id: String) -> void:
	if id in vistos:
		uno = id
		_armar()

func _pasar(cuanto: int) -> void:
	if uno == "":
		par = clampi(par + cuanto, 0, PAR.size() - 1)
	else:
		uno = _vecino(cuanto)
		par = 0 if uno in PAR[0] else 1
	_armar("", cuanto)

func _vecino(cuanto: int) -> String:
	var orden := Recuerdos.ids().filter(func(id): return id in vistos)
	var i := orden.find(uno) + cuanto
	return orden[i] if i >= 0 and i < orden.size() else ""

func _armar(foco := "", paso := 0) -> void:
	for h in _mesa.get_children():
		_mesa.remove_child(h)
		h.queue_free()
	(_fondo.material as ShaderMaterial).set_shader_parameter("par", float(par))
	var elegida: Control = null
	for i in PAR.size():
		var t := Solapa.new(i, i == par)
		t.position = Vector2(150 + i * 92, -4)
		t.pressed.connect(func():
			par = i
			uno = ""
			_armar())
		_mesa.add_child(t)
	if uno == "":
		for i in 5:
			var id: String = PAR[par][i]
			var p := Polaroid.new(id, id in vistos, 200.0)
			p.position = SITIO[par][i][0] - p.size * 0.5
			p.rotation = SITIO[par][i][1]
			p.pressed.connect(_mirar.bind(id))
			_mesa.add_child(p)
			if id == foco or elegida == null and id in vistos:
				elegida = p
		_escribir("%d of %d" % [vistos.size(), Recuerdos.ids().size()], Vector2(42, 646), 38)
	else:
		var p := Polaroid.new(uno, true, 440.0)
		p.titulo = false
		p.position = Vector2(318, 372) - p.size * 0.5
		p.rotation = -0.035
		p.focus_mode = Control.FOCUS_NONE
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_mesa.add_child(p)
		_escribir(CAPITULO[Recuerdos.estrofa(uno) - 1], Vector2(730, 175), 36, Color(Piezas.TINTA, 0.6))
		_escribir(Recuerdos.titulo(uno), Vector2(728, 215), 52)
		_escribir(DICHO.get(uno, ""), Vector2(760, 330), 42, Color(0.43, 0.14, 0.33))
	var pie := HBoxContainer.new()
	pie.add_theme_constant_override("separation", 16)
	var tira := Tira.new()
	_mesa.add_child(tira)
	_mesa.add_child(pie)
	var antes := _pie(pie, "Previous", _pasar.bind(-1), par > 0 if uno == "" else _vecino(-1) != "")
	var despues := _pie(pie, "Next", _pasar.bind(1), par < PAR.size() - 1 if uno == "" else _vecino(1) != "")
	var atras := _pie(pie, "Back", func(): volver.emit(), true)
	_pie(pie, "Exit", func(): salir.emit(), true)
	pie.position = Vector2(1250 - pie.get_combined_minimum_size().x, 652)
	tira.position = pie.position - Vector2(34, 0)
	tira.size = Vector2(1400, 80)
	if paso < 0 and not antes.disabled: elegida = antes
	elif paso > 0 and not despues.disabled: elegida = despues
	(elegida if elegida else atras).grab_focus()

func _pie(donde: Control, t: String, hace: Callable, si: bool) -> Piezas.Pie:
	var b := Piezas.Pie.new(t)
	b.disabled = not si
	b.focus_mode = Control.FOCUS_ALL if si else Control.FOCUS_NONE
	b.pressed.connect(hace)
	donde.add_child(b)
	return b

func _escribir(t: String, p: Vector2, cuerpo: int, c := Piezas.TINTA) -> void:
	var l := Label.new()
	l.text = t
	l.position = p
	l.rotation = -0.02
	l.add_theme_font_override("font", Piezas.LETRA)
	l.add_theme_font_size_override("font_size", cuerpo)
	l.add_theme_color_override("font_color", c)
	_mesa.add_child(l)

## Una foto pegada con cinta: la acuarela, o el lapiz y un candado si todavia no paso.
class Polaroid extends Piezas.Tocable:
	var id := ""
	var vivida := false
	var titulo := true
	var _lado := 0.0
	var _candado := false
	func _init(cual: String, si: bool, lado: float, tex: Texture2D = null, nombre := "") -> void:
		super("", int(lado * 0.145))
		id = cual
		vivida = si
		_lado = lado
		_candado = not si and tex == null # lo que falta encontrar en el valle no esta cerrado: solo falta
		palabra = nombre if tex else Recuerdos.titulo(id) if si else ""
		size = Vector2(lado + lado * 0.14, lado * 1.30)
		pivot_offset = size * 0.5
		var f := TextureRect.new()
		f.texture = tex if tex else Recuerdos.textura(id)
		f.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		f.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		f.position = Vector2.ONE * lado * 0.07
		f.size = Vector2.ONE * lado
		f.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if not si: f.material = Recuerdos.boceto()
		add_child(f)
		var encima := Control.new() # el candado y la cinta van sobre la foto
		encima.mouse_filter = Control.MOUSE_FILTER_IGNORE
		encima.draw.connect(_encima.bind(encima))
		add_child(encima)
		focus_entered.connect(func(): scale = Vector2.ONE * 1.05)
		focus_exited.connect(func(): scale = Vector2.ONE)
	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		for k in 4: draw_rect(Rect2(r.position + Vector2(1, 2) * (k + 1), size).grow(-k * 0.5), Color(0.15, 0.08, 0.22, 0.07))
		if has_focus(): draw_rect(r.grow(4.0), Color(Pantalla.MANDARINA, 0.95))
		draw_rect(r, Color(0.955, 0.950, 0.930))
		draw_rect(r, Color(0.62, 0.58, 0.60, 0.5), false, 1.0, true)
		if titulo and vivida:
			var c := cuerpo
			while ancho(palabra, c) > size.x - 16.0 and c > 12: c -= 1
			escribir((size.x - ancho(palabra, c)) * 0.5, _lado * 1.185, palabra, Piezas.ROJO if has_focus() else Piezas.TINTA, c)
	func _encima(e: Control) -> void:
		for q: Vector2 in [Vector2(0, 0), Vector2(size.x, 0), Vector2(0, size.y), size]:
			var hacia := (size * 0.5 - q).sign()
			e.draw_set_transform(q + hacia * 4.0, PI / 4 * -hacia.x * hacia.y)
			e.draw_rect(Rect2(-_lado * 0.13, -_lado * 0.045, _lado * 0.26, _lado * 0.09), Piezas.CINTA)
		e.draw_set_transform(Vector2(size.x * 0.5, _lado * 0.60), 0.03, Vector2.ONE * _lado / 176.0)
		if not _candado: return
		var t := Piezas.TINTA
		var arco := PackedVector2Array()
		for i in 17: arco.append(Vector2(-cos(i * PI / 16.0) * 17.0, -18.0 - sin(i * PI / 16.0) * 22.0))
		e.draw_polyline(arco, t, 6.5, true)
		e.draw_polyline(arco, Color(0.96, 0.95, 0.93), 3.0, true)
		var cuerpo_ := PackedVector2Array([Vector2(-27, -19), Vector2(26, -21), Vector2(28, 22), Vector2(-26, 24)])
		e.draw_colored_polygon(cuerpo_, Color(0.96, 0.95, 0.93))
		for i in 7: e.draw_line(Vector2(-24 + i * 8, 20), Vector2(-19 + i * 7.4, -16), Color(t, 0.30), 1.4, true)
		cuerpo_.append(cuerpo_[0])
		e.draw_polyline(cuerpo_, t, 2.4, true)
		e.draw_circle(Vector2(0, -2), 5.0, t, true, -1.0, true)
		e.draw_line(Vector2(0, 0), Vector2(1, 11), t, 4.0, true)

## Las lenguetas de arriba: el sol para la primera mitad, la luna para la segunda.
class Solapa extends Piezas.Tocable:
	var cual := 0
	var activa := false
	func _init(c: int, a: bool) -> void:
		super("", 30)
		cual = c
		activa = a
		size = Vector2(82, 62 if a else 50)
	func _draw() -> void:
		var pts := PackedVector2Array([Vector2(3, 0), Vector2(size.x - 2, 0), Vector2(size.x - 5, size.y - 5)])
		for i in 9: pts.append(Vector2(lerpf(size.x - 8, 6, i / 8.0), size.y - 3.0 + sin(i * 2.3 + cual) * 2.5))
		draw_colored_polygon(pts, Pantalla.MANDARINA if activa else Color(0.93, 0.92, 0.90))
		var c := Vector2(size.x * 0.5, size.y * 0.5 + 2.0)
		var t := Piezas.ROJO if has_focus() else Piezas.TINTA
		if cual == 0:
			draw_arc(c, 9.0, 0.2, TAU + 0.3, 24, t, 2.4, true)
			for i in 8: draw_line(c + Vector2.from_angle(i * TAU / 8) * 13.0, c + Vector2.from_angle(i * TAU / 8 + 0.06) * 18.0, t, 2.2, true)
		else:
			draw_arc(c, 15.0, 0.9, TAU - 0.9, 24, t, 2.4, true)
			draw_arc(c + Vector2(12.0, 0), 12.4, PI * 0.5 + 0.35, PI * 1.5 - 0.35, 18, t, 2.4, true)
		if has_focus(): draw_line(Vector2(16, size.y - 9), Vector2(size.x - 16, size.y - 10), t, 2.0, true)

## El papel del pie, donde estan las palabras.
class Tira extends Control:
	func _init() -> void: mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var pts := PackedVector2Array([Vector2(4, 80), Vector2(0, 14)])
		for i in 40: pts.append(Vector2(i * 36.0 + 8.0, 5.0 + sin(i * 1.9) * 2.0))
		pts.append(Vector2(1440, 80))
		draw_colored_polygon(pts, Color(0.955, 0.90, 0.74, 0.93))
		draw_polyline(pts.slice(1, 41), Color(0.55, 0.42, 0.30, 0.45), 1.5, true)
