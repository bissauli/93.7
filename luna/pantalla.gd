class_name Pantalla
extends CanvasLayer
## Titulo, nombres de lugar, frases, la marca de lo que se puede hacer ahora y los fundidos.

const LETRA := preload("res://luna/letra.ttf")
const TINTA := Color(0.125, 0.105, 0.20)
const PAPEL := Color(0.965, 0.96, 0.945)
const MANDARINA := Color(0.98, 0.55, 0.17)
const CIRUELA := Color(0.43, 0.14, 0.33) # las frases

var fundido := 1.0
var color := Color(0.055, 0.04, 0.075)
var marca := "" # palabra de la marca; vacia = no hay
var marca_en := Vector3.ZERO
var marca_lleno := 0.0
var marca_donde := Vector2.INF # el redondel, en la pantalla
## Lo que se resalta mientras hay marca.
var resalta: Node3D:
	set(v):
		resalta = v
		if marca != "": _resaltar()
var letras: Array[Label] = []
var _capa: ShaderMaterial
var _mancha: ColorRect
var _verso := Label.new()
var _voz := Label.new()
var _dibujo := Control.new()
var _marca_a := 0.0
var _palabra := ""
var _marcada := ""
var _resalte: ShaderMaterial
var _brillan: Array[GeometryInstance3D] = []
var _tw := {}

func _ready() -> void:
	ThemeDB.get_default_theme().default_font = LETRA
	_capa = _hoja("pantalla").material
	_hoja("grano")
	_mancha = _hoja("mancha")
	_mancha.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_mancha.anchor_top = 0.21
	_mancha.anchor_bottom = 0.21
	_mancha.offset_left = -560
	_mancha.offset_right = 560
	_mancha.offset_top = -190
	_mancha.offset_bottom = 190
	_dibujo.set_anchors_preset(Control.PRESET_FULL_RECT)
	_dibujo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dibujo.draw.connect(_marcar)
	add_child(_dibujo)
	_texto(_verso, 0.800, 37, TINTA)
	_texto(_voz, 0.905, 33, CIRUELA)
	_titulo("A whisper and a sigh")
	_resalte = _material("resalte")

func _hoja(nombre: String) -> ColorRect:
	var r := ColorRect.new()
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.material = _material(nombre)
	add_child(r)
	return r

func _material(nombre: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://luna/%s.gdshader" % nombre)
	m.set_shader_parameter("papel", load("res://luna/papel.png"))
	return m

## Cada letra va suelta, torcida a su manera; despues se las lleva el viento.
func _titulo(texto: String) -> void:
	const CUERPO := 128
	var ancla := Control.new()
	ancla.set_anchors_preset(Control.PRESET_CENTER_TOP)
	ancla.anchor_top = 0.21
	ancla.anchor_bottom = 0.21
	ancla.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(ancla)
	var cera := _material("letra")
	cera.set_shader_parameter("seca", 0.9)
	var x := -LETRA.get_string_size(texto, HORIZONTAL_ALIGNMENT_LEFT, -1, CUERPO).x * 0.5
	for i in texto.length():
		var ancho := LETRA.get_string_size(texto[i], HORIZONTAL_ALIGNMENT_LEFT, -1, CUERPO).x
		var t := Label.new()
		t.text = texto[i]
		t.material = cera
		t.add_theme_font_override("font", LETRA)
		t.add_theme_font_size_override("font_size", CUERPO)
		t.add_theme_color_override("font_color", TINTA)
		ancla.add_child(t)
		t.position = Vector2(x, -CUERPO * 0.62 + sin(i * 2.7) * 5.0)
		t.pivot_offset = Vector2(ancho * 0.5, CUERPO * 0.6)
		t.rotation = sin(i * 4.3 + 0.6) * 0.045
		x += ancho
		letras.append(t)

func _texto(l: Label, alto: float, cuerpo: int, c: Color) -> void:
	l.anchor_left = 0.06
	l.anchor_right = 0.94
	l.anchor_top = alto
	l.anchor_bottom = alto
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.material = _material("letra")
	l.add_theme_font_override("font", LETRA)
	l.add_theme_font_size_override("font_size", cuerpo)
	l.add_theme_color_override("font_color", c)
	l.add_theme_color_override("font_outline_color", Color(PAPEL, 0.92))
	l.add_theme_constant_override("outline_size", 20)
	l.modulate.a = 0.0
	add_child(l)

func _mostrar(l: Label, texto: String, dura: float) -> void:
	if _tw.has(l):
		_tw[l].kill()
	l.text = texto
	l.modulate.a = 0.0
	var tw := create_tween()
	_tw[l] = tw
	tw.tween_property(l, "modulate:a", 1.0, 0.9)
	tw.tween_interval(dura)
	tw.tween_property(l, "modulate:a", 0.0, 1.1)

func verso(texto: String, dura := 5.0) -> void:
	_mostrar(_verso, texto, dura)

func voz(texto: String, quien: Color, dura := 3.2) -> void:
	_voz.add_theme_color_override("font_color", quien)
	_mostrar(_voz, texto, dura)

func volar_titulo() -> void:
	create_tween().tween_property(_mancha, "color:a", 0.0, 2.2)
	for i in letras.size():
		var t := letras[i]
		var tw := create_tween().set_parallel()
		var d := 0.035 * i
		tw.tween_property(t, "position", t.position + Vector2(260 + 22 * i, -150 - 34 * (i % 3)), 1.5).set_delay(d).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(t, "rotation", 0.5 + 0.2 * (i % 3), 1.5).set_delay(d)
		tw.tween_property(t, "modulate:a", 0.0, 1.1).set_delay(d + 0.3)

func _process(dt: float) -> void:
	_capa.set_shader_parameter("fundido", fundido)
	_capa.set_shader_parameter("fondo", color)
	_capa.set_shader_parameter("relacion", _dibujo.size.x / maxf(_dibujo.size.y, 1.0))
	_marca_a = move_toward(_marca_a, 1.0 if marca != "" else 0.0, dt * 2.2)
	if marca != "":
		_palabra = marca
	if marca != _marcada:
		_marcada = marca
		_resaltar()
	if _marca_a > 0.0 or _marcada_antes: _dibujo.queue_redraw()
	_marcada_antes = _marca_a > 0.0
var _marcada_antes := true

## Una linea clara a mano alrededor de la cosa que se puede tocar.
func _resaltar() -> void:
	for g in _brillan:
		if is_instance_valid(g) and g.material_overlay == _resalte:
			g.material_overlay = null
	_brillan.clear()
	if marca == "":
		return
	if not is_instance_valid(resalta):
		return
	var todas := resalta.find_children("*", "MeshInstance3D", true, false)
	if resalta is MeshInstance3D:
		todas.append(resalta)
	for g: MeshInstance3D in todas:
		_brillan.append(g)
	for g in _brillan:
		g.material_overlay = _resalte

## Una tecla en un redondel de papel; p es el borde derecho.
static func tecla(donde: CanvasItem, p: Vector2, letra: String, a: float) -> void:
	const CUERPO := 40
	var w := LETRA.get_string_size(letra, HORIZONTAL_ALIGNMENT_LEFT, -1, CUERPO).x
	var m := Vector2(maxf(w * 0.5 + 16.0, 29.0), 29.0)
	p.x -= m.x
	var pts := PackedVector2Array()
	for i in 41:
		var g := i * TAU / 38.0 - 1.9
		pts.append(p + Vector2.from_angle(g) * m + Vector2(sin(g * 2.0), sin(g * 3.0)) * 1.1)
	donde.draw_colored_polygon(pts.slice(0, 38), Color(PAPEL, 0.92 * a))
	donde.draw_polyline(pts, Color(TINTA, 0.9 * a), 2.2, true)
	donde.draw_string(LETRA, p + Vector2(-w * 0.5, (LETRA.get_ascent(CUERPO) - LETRA.get_descent(CUERPO)) * 0.5), letra, HORIZONTAL_ALIGNMENT_LEFT, -1, CUERPO, Color(TINTA, a))

func _linea(p: PackedVector2Array, c: Color, ancho: float) -> void:
	_dibujo.draw_polyline(p, Color(PAPEL, c.a * 0.85), ancho + 5.0, true)
	_dibujo.draw_polyline(p, c, ancho, true)

func _marcar() -> void:
	var cam := get_viewport().get_camera_3d()
	if _marca_a <= 0.0 or cam == null:
		return
	const CUERPO := 36
	const R := 27.0
	var t := _dibujo.size
	var ahi := marca_en
	if _brillan.size() == 1 and is_instance_valid(_brillan[0]) and _brillan[0].is_visible_in_tree(): # la flecha va justo a la cosa
		ahi = _brillan[0].global_transform * _brillan[0].get_aabb().get_center()
	ahi = Mundo.doblar(ahi, cam.global_position)
	var p := cam.unproject_position(ahi)
	var q := cam.global_transform.affine_inverse() * ahi
	var w := LETRA.get_string_size(_palabra, HORIZONTAL_ALIGNMENT_LEFT, -1, CUERPO).x
	var margen := maxf(w * 0.5 + 34.0, 70.0)
	var atras := q.z > -0.05 # la marca queda en el borde del lado al que hay que girar
	if atras:
		p = Vector2(t.x + 60.0 if q.x > 0.0 else -60.0, t.y * 0.45)
	var a := _marca_a * (1.0 - fundido)
	var tinta := Color(TINTA, a)
	# El raton va a un costado de la cosa, del lado donde hay lugar.
	var lado := -1.0 if p.x > t.x * 0.62 else 1.0
	var o := (p + Vector2(lado * 128.0, -92.0)).clamp(Vector2(margen + 250.0, 190) if Tactil.hay else Vector2(margen, 104), t - Vector2(margen + (100.0 if Tactil.hay else 0.0), 215)) # con los dedos, sin tapar los botones ni la brujula
	marca_donde = o
	# Una linea curva y fina que sale del redondel y termina en flecha.
	var fin := p.clamp(Vector2(26, 26), t - Vector2(26, 26))
	var va := (fin - o).normalized() if fin.distance_to(o) > 1.0 else Vector2.DOWN
	fin -= va * (0.0 if atras else 15.0)
	if o.distance_to(fin) > R + 14.0:
		var medio := (o + fin) * 0.5 + va.orthogonal() * lado * -0.16 * o.distance_to(fin)
		var sale := o + (medio - o).normalized() * (R + 4.0)
		var hilo := PackedVector2Array()
		for i in 19:
			var u := i / 18.0
			hilo.append(sale.lerp(medio, u).lerp(medio.lerp(fin, u), u) + Vector2(0, sin(i * 1.9) * 0.5))
		var d := (fin - medio).normalized()
		var n := d.orthogonal()
		var punta := PackedVector2Array([fin + d * 4.0, fin - d * 11.0 + n * 6.5, fin - d * 8.0, fin - d * 11.0 - n * 6.0])
		_linea(hilo, tinta, 2.0)
		_dibujo.draw_colored_polygon(punta, tinta)
	if _brillan.is_empty() and not atras: # lo que no es una cosa suelta lleva unos trazos alrededor
		for k in 3:
			_dibujo.draw_polyline(_redondel(p, 30.0 + k % 2 * 3.0, 0.22, k + 2, k * TAU / 3.0 + 0.5), Color(1.0, 0.80, 0.42, 0.95 * a), 3.0, true)
	_dibujo.draw_circle(o, R + 3.0, Color(PAPEL, 0.90 * a), true, -1.0, true)
	_dibujo.draw_polyline(_redondel(o, R, 1.0, 0), Color(tinta, 0.9 * a), 2.0, true)
	if marca_lleno > 0.0:
		_dibujo.draw_polyline(_redondel(o, R + 0.5, clampf(marca_lleno, 0.03, 1.0), 1), Color(MANDARINA, a), 6.5, true)
	_raton(o, a)
	var x := o + Vector2(-w * 0.5, -R - 15.0)
	_dibujo.draw_string_outline(LETRA, x, _palabra, HORIZONTAL_ALIGNMENT_LEFT, -1, CUERPO, 16, Color(PAPEL, 0.92 * a))
	_dibujo.draw_string(LETRA, x, _palabra, HORIZONTAL_ALIGNMENT_LEFT, -1, CUERPO, tinta)

## Un ratoncito torcido con el boton izquierdo garabateado: mandarina cuando se aprieta.
func _raton(o: Vector2, a: float) -> void:
	if Tactil.hay:
		_dibujo.draw_set_transform(o, 0.0, Vector2.ONE * 1.1)
		Tactil.mano(_dibujo, a, marca_lleno > 0.0)
		_dibujo.draw_set_transform(Vector2.ZERO)
		return
	_dibujo.draw_set_transform(o, 0.16)
	var c := Color(TINTA, a)
	var cuerpo := PackedVector2Array()
	for i in 31:
		var g := i * TAU / 30.0
		cuerpo.append(Vector2(signf(cos(g)) * pow(absf(cos(g)), 0.75) * 10.5, signf(sin(g)) * pow(absf(sin(g)), 0.80) * 15.5))
	var boton := PackedVector2Array([Vector2(-1.5, -3.5), Vector2(-9.0, -2.6), Vector2(-9.0, -8.0), Vector2(-6.5, -12.5), Vector2(-1.5, -14.2)])
	if marca_lleno > 0.0:
		_dibujo.draw_colored_polygon(boton, Color(MANDARINA, a))
	else:
		_dibujo.draw_polyline([Vector2(-8.4, -4.2), Vector2(-3, -12.6), Vector2(-7.4, -4.0), Vector2(-2.2, -10.4), Vector2(-4.6, -3.8), Vector2(-2, -6.6)], c, 1.5, true)
	_dibujo.draw_polyline(cuerpo, c, 1.9, true)
	_dibujo.draw_polyline([Vector2(-10.2, -2.6), Vector2(-3, -3.6), Vector2(4, -3.4), Vector2(10.3, -2.4)], c, 1.7, true)
	_dibujo.draw_polyline([Vector2(0.2, -15.4), Vector2(-0.4, -9), Vector2(0.1, -3.4)], c, 1.7, true)
	_dibujo.draw_set_transform(Vector2.ZERO)

func _redondel(c: Vector2, r: float, cuanto: float, cual: int, desde := -PI / 2) -> PackedVector2Array:
	var s := floorf(Time.get_ticks_msec() / 240.0) * 1.7 + cual * 2.0 # se redibuja unas veces por segundo
	var pts := PackedVector2Array()
	var n := maxi(int(38 * cuanto), 2)
	for i in n + 1:
		var u := cuanto * i / n
		var g := desde + u * (TAU + (0.35 if cuanto >= 1.0 and cual == 0 else 0.0))
		pts.append(c + Vector2.from_angle(g) * (r + sin(g * 2.0 + s) * 0.9 + sin(g * 5.0 - s) * 0.5 - u * 1.2))
	return pts
