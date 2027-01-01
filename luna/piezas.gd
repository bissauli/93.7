class_name Piezas
extends RefCounted
## Las piezas de papel y tinta que usan el menu y el cuaderno. Dibujadas a mano, sin imagenes.

const ROJO := Color(0.43, 0.08, 0.15)
const LETRA := Pantalla.LETRA
const TINTA := Pantalla.TINTA
const PAPEL := Pantalla.PAPEL
const ALTO_DEDOS := 76.0 # un renglon que se toca con el dedo
const CINTA := Color(0.95, 0.86, 0.60, 0.62)

class Tocable extends Button:
	var palabra := ""
	var cuerpo := 40
	var lapiz := true # suena como un lapiz
	func _init(t: String, c: int) -> void:
		palabra = t
		cuerpo = c
		for s in ["normal", "hover", "pressed", "focus", "hover_pressed", "disabled"]:
			add_theme_stylebox_override(s, StyleBoxEmpty.new())
		mouse_entered.connect(func() -> void:
			if has_focus() and lapiz: Lapiz.pasar()
			grab_focus())
		focus_entered.connect(func() -> void: if lapiz: Lapiz.pasar())
		pressed.connect(func() -> void: if lapiz: Lapiz.elegir())
		focus_entered.connect(queue_redraw)
		focus_exited.connect(queue_redraw)
	func ancho(t := palabra, c := cuerpo) -> float:
		return LETRA.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, c).x
	func escribir(x: float, medio: float, t: String, c: Color, cu := cuerpo) -> void:
		var y := medio + (LETRA.get_ascent(cu) - LETRA.get_descent(cu)) * 0.5
		draw_string(LETRA, Vector2(x, y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, cu, c)

## Un papelito pegado con cinta; el elegido se vuelve rojo.
class Etiqueta extends Tocable:
	var semilla := 0
	var suelta := false # sin cinta y sin elegir: la version
	func _init(t: String, s: int, c := 40) -> void:
		if Tactil.hay and c == 40: c = 48
		super(t, c)
		semilla = s + 1
		custom_minimum_size = Vector2(maxf(ancho() + c * 1.7, c * 2.6), c * 1.45)
	func _ready() -> void:
		if suelta:
			focus_mode = Control.FOCUS_NONE
			mouse_filter = Control.MOUSE_FILTER_IGNORE
	## El borde de un papel cortado a mano; m es la mitad del tamano.
	static func rasgado(m: Vector2, semilla: int, tiembla := 1.7) -> PackedVector2Array:
		var r := RandomNumberGenerator.new()
		r.seed = semilla * 7919 + 13
		var esq: Array[Vector2] = []
		for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			esq.append(s * m + Vector2(r.randf_range(-3, 3), r.randf_range(-3, 3)))
		var pts := PackedVector2Array()
		for i in 4:
			var a := esq[i]
			var b := esq[(i + 1) % 4]
			var n := maxi(int(a.distance_to(b) / 7.0), 2)
			var afuera := (b - a).normalized().orthogonal()
			for k in n:
				pts.append(a.lerp(b, float(k) / n) + afuera * r.randf_range(-tiembla, tiembla))
		return pts
	func _papel(m: Vector2, c: Color, s: int) -> void:
		var p := rasgado(m, s)
		draw_colored_polygon(p, c)
		p.append(p[0])
		draw_polyline(p, c, 1.2, true)
	func _draw() -> void:
		var prendida := has_focus() and not suelta
		var m := size * 0.5
		var giro := [0.030, -0.034, 0.018, -0.040, 0.026][semilla % 5] as float
		if not suelta and not prendida:
			for lado: float in [-1.0, 1.0]:
				var o := Vector2(lado * (m.x + 3.0), lado * 3.0).rotated(giro)
				draw_set_transform(m + o, giro + lado * 0.05 + 0.04)
				draw_colored_polygon(rasgado(Vector2(12, m.y * 0.60), semilla + 20, 0.8), Color(0.085, 0.07, 0.12, 0.90))
		draw_set_transform(m + Vector2(2, 4), giro)
		_papel(m + Vector2.ONE, Color(0.10, 0.06, 0.16, 0.20), semilla)
		draw_set_transform(m, giro)
		_papel(m + (Vector2(5, 4) if prendida else Vector2.ZERO), PAPEL, semilla)
		if prendida:
			draw_set_transform(m, giro - 0.012)
			_papel(m - Vector2(4, 4), ROJO, semilla + 40)
		draw_set_transform(m, giro)
		escribir(-ancho() * 0.5, 0.0, palabra, Color(0.99, 0.95, 0.90) if prendida else TINTA)

## Un renglon escrito en la hoja; el elegido crece y se corre al margen.
class Renglon extends Tocable:
	var lado := ""
	func _init(t: String, minimo := 0.0) -> void:
		super(t, 42)
		custom_minimum_size = Vector2(maxf(ancho(t, 50) + 30.0, minimo), ALTO_DEDOS if Tactil.hay else 56.0)
	func _draw() -> void:
		var si := has_focus()
		escribir(0.0 if si else 20.0, size.y * 0.5, palabra, ROJO if si else TINTA, 50 if si else 42)
		if lado != "":
			escribir(300.0, size.y * 0.5, lado, ROJO if si else TINTA, 42)

## Una linea a pulso y una mandarina que se corre.
class Deslizador extends Tocable:
	signal cambio(x: float)
	signal listo
	const X0 := 300.0
	const X1 := 460.0
	var valor := 0.0
	var _agarrado := false
	func _init(t: String, v: float) -> void:
		super(t, 42)
		valor = clampf(v, 0.0, 1.0)
		custom_minimum_size = Vector2(X1 + 30.0, ALTO_DEDOS if Tactil.hay else 56.0)
	func _poner(v: float) -> void:
		valor = clampf(v, 0.0, 1.0)
		cambio.emit(valor)
		queue_redraw()
	func _gui_input(e: InputEvent) -> void:
		if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
			_agarrado = e.pressed and e.position.x > X0 - 20.0
			if _agarrado: _poner((e.position.x - X0) / (X1 - X0))
			elif not e.pressed: listo.emit()
			accept_event()
		elif e is InputEventMouseMotion and _agarrado:
			_poner((e.position.x - X0) / (X1 - X0))
		elif e.is_action_pressed("ui_left", true) or e.is_action_pressed("ui_right", true):
			_poner(valor + (0.05 if e.is_action_pressed("ui_right", true) else -0.05))
			listo.emit()
			accept_event()
	func _draw() -> void:
		var si := has_focus()
		var y := size.y * 0.5
		escribir(0.0 if si else 20.0, y, palabra, ROJO if si else TINTA, 46 if si and ancho(palabra, 46) < X0 - 24.0 else 40 if ancho(palabra, 42) < X0 - 40.0 else 36)
		var l := PackedVector2Array()
		for i in 25:
			l.append(Vector2(lerpf(X0, X1, i / 24.0), y + 3.0 + sin(i * 1.3) * 1.2 + sin(i * 0.4) * 1.5))
		draw_polyline(l, Color(TINTA, 0.75), 2.6, true)
		var c := Vector2(lerpf(X0, X1, valor), y + 3.0)
		draw_circle(c, 12.0 if si else 10.0, Pantalla.MANDARINA, true, -1.0, true)
		draw_arc(c, 12.0 if si else 10.0, 0.4, TAU + 0.2, 28, TINTA, 2.0, true)
		draw_line(c + Vector2(1, -11), c + Vector2(6, -17), Color(0.25, 0.46, 0.26), 4.0, true)

## La pluma y las manchas de tinta de la hoja.
class Pluma extends Control:
	var manchas := true
	func _punto(u: float) -> Vector2:
		var a := Vector2(-235, 610)
		var b := Vector2(-215, 330)
		var c := Vector2(-95, 60)
		return a.lerp(b, u).lerp(b.lerp(c, u), u)
	func _draw() -> void:
		var r := RandomNumberGenerator.new()
		r.seed = 41
		var e := size.y / 720.0
		draw_set_transform(Vector2(size.x, 0), 0.0, Vector2.ONE * e)
		for i in 46 if manchas else 0: # salpicaduras
			var q := Vector2(-400 + r.randfn(0, 60), 470 + r.randfn(0, 75))
			draw_circle(q, absf(r.randfn(0, 3.2)) + 0.8, Color(0.33, 0.24, 0.45, r.randf_range(0.25, 0.7)), true, -1.0, true)
		for k in 3 if manchas else 0: # tres gotas gordas, con patas
			var o: Vector2 = [Vector2(-425, 505), Vector2(-372, 440), Vector2(-60, 655)][k]
			var g: float = [24.0, 12.0, 30.0][k]
			var pts := PackedVector2Array()
			for i in 40:
				var pata := pow(maxf(sin(i * 0.93 + k * 2.0), 0.0), 6.0) * 0.55
				pts.append(o + Vector2.from_angle(i * TAU / 40.0) * g * (0.85 + 0.10 * sin(i * 0.47 + k) + pata * r.randf_range(0.3, 1.0)))
			draw_colored_polygon(pts, Color(0.27, 0.19, 0.38, 0.80))
			pts.append(pts[0])
			draw_polyline(pts, Color(0.27, 0.19, 0.38, 0.80), 1.5, true)
		const N := 150
		for i in N:
			var u := lerpf(0.17, 0.995, float(i) / N)
			var p := _punto(u)
			var t := (_punto(minf(u + 0.01, 1.0)) - _punto(u - 0.01)).normalized()
			var s := (u - 0.17) / 0.825
			var ancho := 58.0 * pow(sin(PI * pow(s, 0.72) * 0.97 + 0.05), 0.65)
			for lado: float in [-1.0, 1.0]:
				var pelusa := s < 0.12
				var w := ancho * (0.80 if lado > 0.0 else 1.0) * r.randf_range(0.90, 1.05)
				if fposmod(s * 6.3 + lado * 0.21, 1.0) < 0.05: w *= 0.62 # barbas separadas
				if pelusa: w = r.randf_range(18, 46)
				var punta := p + t.orthogonal() * -lado * w + t * (w * (r.randf_range(-0.5, 0.6) if pelusa else 0.75))
				var c := Color(0.62, 0.42, 0.48).lerp(Color(0.36, 0.22, 0.46), smoothstep(0.05, 0.45, s)).lerp(Color(0.27, 0.31, 0.56), smoothstep(0.45, 1.0, s))
				c = c.lerp(Color(0.88, 0.58, 0.42), 0.28 * maxf(sin(s * 9.0 + lado), 0.0)).lightened(r.randf_range(0.0, 0.16))
				c.a = 0.45 if pelusa else 0.88
				var medio := p.lerp(punta, 0.55) + t * w * -0.10
				draw_polyline_colors([p, medio, punta], [c, c, Color(c, c.a * 0.55)], 1.6 if pelusa else 4.6, true)
		var eje := PackedVector2Array()
		for i in 41: eje.append(_punto(i / 40.0 * 0.97))
		draw_polyline(eje, Color(0.30, 0.20, 0.30, 0.55), 6.0, true)
		draw_polyline(eje, Color(0.95, 0.90, 0.84), 3.4, true)

## Una palabra suelta al pie de la hoja.
class Pie extends Tocable:
	func _init(t: String, c := 36) -> void:
		super(t, c)
		custom_minimum_size = Vector2(ancho() + 26.0, c + 16.0) + (Vector2(26, 14) if Tactil.hay else Vector2.ZERO)
	func _draw() -> void:
		var c := Color(TINTA, 0.28) if disabled else ROJO if has_focus() else TINTA
		escribir((size.x - ancho()) * 0.5, size.y * 0.5, palabra, c)
		if has_focus():
			var l := PackedVector2Array()
			for i in 13: l.append(Vector2(10.0 + (size.x - 20.0) * i / 12.0, size.y - 5.0 + sin(i * 1.7) * 1.2))
			draw_polyline(l, ROJO, 2.0, true)

## La casilla de una tecla.
class Tecla extends Tocable:
	var esperando := false
	func _init() -> void:
		super("", 34)
		custom_minimum_size = Vector2(250, 48)
	func poner(t: String, espera := false) -> void:
		palabra = t
		esperando = espera
		queue_redraw()
	func _draw() -> void:
		var c := ROJO if has_focus() else TINTA
		if esperando:
			draw_colored_polygon(PackedVector2Array([Vector2(18, 6), Vector2(size.x - 14, 3), Vector2(size.x - 18, size.y - 4), Vector2(14, size.y - 6)]), Color(CINTA, 0.8))
		escribir((size.x - ancho()) * 0.5, size.y * 0.5, palabra, c)
