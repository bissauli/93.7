class_name Cuaderno
extends Control
## Un cuaderno abierto con polaroids pegadas: lo comun que usa el album.

signal volver

var par := 0
var uno := "" # el que se mira de cerca
var _fondo := ColorRect.new()
var _mesa := Control.new()
var _pegado := Control.new() # lo que esta en las hojas
var _pasa := PasaHoja.new() # la hoja que se esta dando vuelta
var _fijo := Control.new() # las cintas y el pie: no se doblan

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
	for c: Control in [_pegado, _pasa, _fijo]:
		_mesa.add_child(c)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(_medir)
	_medir()

func _medir() -> void:
	(_fondo.material as ShaderMaterial).set_shader_parameter("tam", size.max(Vector2.ONE))
	_mesa.size = Vector2(1280, 720)
	_mesa.position = Vector2((size.x - 1280.0) * 0.5, size.y - 720.0)
	_pasa.acabar()
	_pasa.position = -_mesa.position
	_pasa.size = size

## Si se mira uno de cerca, vuelve a las hojas. Dice si habia algo que cerrar.
func cerrar_uno() -> bool:
	if uno == "":
		return false
	var cual := uno
	uno = ""
	_armar(cual)
	return true

func _armar(_foco := "", _paso := 0) -> void: # cada cuaderno arma la suya
	pass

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
	_pegado.add_child(l)

## Una foto pegada con cinta: la que se saco, o el lapiz de lo que falta.
class Polaroid extends Piezas.Tocable:
	var id := ""
	var vivida := false
	var titulo := true
	var _lado := 0.0
	var _candado := false
	func _init(cual: String, si: bool, lado: float, tex: Texture2D, nombre: String) -> void:
		super("", int(lado * 0.145))
		lapiz = false
		id = cual
		vivida = si
		_lado = lado
		palabra = nombre
		size = Vector2(lado + lado * 0.14, lado * 1.30)
		pivot_offset = size * 0.5
		var f := TextureRect.new()
		f.texture = tex
		f.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		f.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		f.position = Vector2.ONE * lado * 0.07
		f.size = Vector2.ONE * lado
		f.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if not si: # un lapiz palido
			var boceto := ShaderMaterial.new()
			boceto.shader = load("res://luna/boceto.gdshader")
			f.material = boceto
		add_child(f)
		var encima := Control.new() # la cinta va sobre la foto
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

## El papel del pie, donde estan las palabras.
class Tira extends Control:
	func _init() -> void: mouse_filter = Control.MOUSE_FILTER_IGNORE
	func _draw() -> void:
		var pts := PackedVector2Array([Vector2(4, 80), Vector2(0, 14)])
		for i in 40: pts.append(Vector2(i * 36.0 + 8.0, 5.0 + sin(i * 1.9) * 2.0))
		pts.append(Vector2(1440, 80))
		draw_colored_polygon(pts, Color(0.955, 0.90, 0.74, 0.93))
		draw_polyline(pts.slice(1, 41), Color(0.55, 0.42, 0.30, 0.45), 1.5, true)
