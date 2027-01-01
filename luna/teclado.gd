class_name Teclado
extends Control
## Las teclas para escribirle al que sigue, cuando no hay teclado: papelitos abajo de la hoja. Se puede escribir con dos pulgares.

signal letra(l: String)
signal borrar
signal renglon

const LETRAS := ["qwertyuiop", "asdfghjklñ", "^zxcvbnm<", "#', .?~"]
const SIGNOS := ["1234567890", "áéíóúü¡¿!\"", "^-:;()&%<", "#', .?~"]
const ALTO := 66.0 # de cada fila
const ANCHO := {"^": 1.5, "<": 1.5, "#": 1.5, " ": 3.0, "~": 1.5}

var mayus := true # la primera, en mayuscula
var signos := false
var _teclas: Array[Array] = [] # [lugar, letra]
var _toca := {} # dedo -> tecla

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(_armar)
	_armar()

static func alto() -> float: return ALTO * 4.0 + 16.0

func _armar() -> void:
	_teclas.clear()
	var w := minf(size.x - 40.0, 1180.0) / 10.0
	var filas: Array = SIGNOS if signos else LETRAS
	for j in 4:
		var f: String = filas[j]
		var largo := 0.0
		for l in f: largo += ANCHO.get(l, 1.0)
		var x := (size.x - largo * w) * 0.5
		for l in f:
			var a: float = ANCHO.get(l, 1.0) * w
			_teclas.append([Rect2(x, size.y - alto() + 8.0 + j * ALTO, a, ALTO), l])
			x += a
	queue_redraw()

func _dice(l: String) -> String:
	match l:
		"#": return "abc" if signos else "123"
		" ": return "space"
		"~": return "enter"
		"^", "<": return ""
	return l.to_upper() if mayus else l

func _input(e: InputEvent) -> void:
	if not is_visible_in_tree() or not e is InputEventScreenTouch: return
	if not e.pressed:
		if _toca.erase(e.index): queue_redraw()
		return
	var p: Vector2 = get_global_transform().affine_inverse() * e.position
	for t in _teclas:
		if not (t[0] as Rect2).has_point(p): continue
		_toca[e.index] = t[1]
		get_viewport().set_input_as_handled()
		_apretar(t[1])
		queue_redraw()
		return

func _apretar(l: String) -> void:
	match l:
		"^": mayus = not mayus
		"<": borrar.emit()
		"~":
			mayus = true
			renglon.emit()
		"#":
			signos = not signos
			_armar()
		_:
			letra.emit(_dice(l) if l != " " else " ")
			mayus = false

func _draw() -> void:
	for i in _teclas.size():
		var r: Rect2 = (_teclas[i][0] as Rect2).grow_individual(-4, -4, -4, -5)
		var l: String = _teclas[i][1]
		var toca: bool = l in _toca.values()
		var c := r.get_center()
		draw_set_transform(c + Vector2(2, 3), 0.0)
		draw_colored_polygon(Piezas.Etiqueta.rasgado(r.size * 0.5, i + 3, 0.8), Color(0.10, 0.06, 0.16, 0.18))
		draw_set_transform(c, sin(i * 2.3) * 0.012)
		draw_colored_polygon(Piezas.Etiqueta.rasgado(r.size * 0.5, i + 3, 0.8), Piezas.ROJO if toca else Color(Pantalla.PAPEL, 0.96))
		var tinta := Pantalla.PAPEL if toca else Pantalla.TINTA
		if l == "^":
			draw_polyline(PackedVector2Array([Vector2(-6, 11), Vector2(-6, 0), Vector2(-14, 0), Vector2(0, -14), Vector2(14, 0), Vector2(6, 0), Vector2(6, 11), Vector2(-6, 11)]), Pantalla.MANDARINA if mayus and not toca else tinta, 4.0 if mayus else 2.4, true)
		elif l == "<":
			draw_polyline(PackedVector2Array([Vector2(-20, 0), Vector2(-9, -12), Vector2(18, -12), Vector2(18, 12), Vector2(-9, 12), Vector2(-20, 0)]), tinta, 2.4, true)
			for s: float in [-1.0, 1.0]: draw_line(Vector2(-2, -5 * s), Vector2(9, 5 * s), tinta, 2.4, true)
		else:
			var t := _dice(l)
			var cu := 42 if t.length() == 1 else 32
			var w := Pantalla.LETRA.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, cu).x
			draw_string(Pantalla.LETRA, Vector2(-w * 0.5, (Pantalla.LETRA.get_ascent(cu) - Pantalla.LETRA.get_descent(cu)) * 0.5), t, HORIZONTAL_ALIGNMENT_LEFT, -1, cu, tinta)
	draw_set_transform(Vector2.ZERO)
