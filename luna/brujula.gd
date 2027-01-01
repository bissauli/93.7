class_name Brujula
extends CanvasLayer
## Un planetita dibujado en la esquina: arriba de la bola esta quien mira, y cada zona es un dibujito parado hacia donde queda.
## Gira con la mirada: lo que esta arriba queda adelante. Las distancias son por el lado mas corto de la vuelta.

const R := 60.0
const ALTO := 39.0 # de cada dibujito
const RINCON := Vector2(126, -146) # el centro de la bola, desde la esquina de abajo a la izquierda
const RINCON_DEDOS := Vector2(140, 146) # desde arriba a la izquierda: abajo va el pulgar
const ARO := 1.27
const AL_PIE := Vector2(0, 1.40) # donde se para el dibujito de la zona en la que se esta, en radios
# Los mismos que en brujula.gdshader
const ALZADA := 1.17
const BORDE := 1.12
const LEJOS := 113.2 # la esquina mas lejana del mapa
const ESTIRA := 0.6

var zona := -1 # donde se esta
var adelante := -1 # la zona hacia la que se mira
var busca := "" # el titulo de la foto que se busca: una polaroid chiquita parada hacia alla
var vistas := {} # las conocidas van en color; las otras, a lapiz
var a := 0.0
var _giro := 0.0
var _va: Array[Vector2] = [] # hacia donde queda cada una, en metros del mapa
var _ve := PackedFloat32Array() # cuanto se ve cada dibujito
var _aca := PackedFloat32Array() # 1 = se esta ahi: baja al pie del aro
var _color := PackedFloat32Array()
var _mira := PackedFloat32Array() # crece un poco cuando se la mira
var _bola := ColorRect.new()
var _abajo := Control.new()
var _dibujos := Control.new()
var _letras := Control.new()
var _foto: Texture2D
var _foto_va := Vector2.ZERO
var _foto_ve := 0.0
var _foto_mira := 0.0
var _hoja: Texture2D = preload("res://luna/brujula.png")

func _ready() -> void:
	for lista: PackedFloat32Array in [_ve, _aca, _color, _mira]: lista.resize(6)
	_va.resize(6)
	var papel := load("res://luna/papel.png")
	var m := ShaderMaterial.new()
	m.shader = load("res://luna/brujula.gdshader")
	m.set_shader_parameter("papel", papel)
	var v := PackedVector4Array()
	for s: Array in Valle.SENDAS: v.append(Vector4(s[0].x, s[0].y, s[1].x, s[1].y))
	m.set_shader_parameter("cuantas", v.size())
	v.resize(16)
	m.set_shader_parameter("sendas", v)
	_bola.material = m
	var medio := R * 1.45
	m.set_shader_parameter("medio", medio / R)
	var d := ShaderMaterial.new()
	d.shader = load("res://luna/brujula_dibujo.gdshader")
	d.set_shader_parameter("papel", papel)
	_dibujos.material = d
	_dibujos.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for c: Control in [_bola, _abajo, _dibujos, _letras]:
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(c)
	acomodar()
	_abajo.draw.connect(_aro)
	_dibujos.draw.connect(_parados)
	_letras.draw.connect(_escribir)
	visible = false

func acomodar() -> void:
	var en := RINCON_DEDOS + Vector2(Radio.hueco, 0) if Tactil.hay else RINCON
	var medio := R * 1.45
	for c: Control in [_bola, _abajo, _dibujos, _letras]:
		c.set_anchors_preset(Control.PRESET_TOP_LEFT if Tactil.hay else Control.PRESET_BOTTOM_LEFT)
		c.offset_left = en.x - (medio if c == _bola else 0.0)
		c.offset_top = en.y - (medio if c == _bola else 0.0)
		c.offset_right = en.x + (medio if c == _bola else 0.0)
		c.offset_bottom = en.y + (medio if c == _bola else 0.0)

# ---------- cuentas ----------
## De los metros del mapa a [derecha, adelante] de quien mira.
static func girado(d: Vector2, giro: float) -> Vector2:
	return Vector2(d.x * cos(giro) - d.y * sin(giro), -d.x * sin(giro) - d.y * cos(giro))

## Donde cae sobre la bola algo que esta a d metros [derecha, adelante]: x, y en la pantalla y z hacia quien mira, en radios.
static func en_la_bola(d: Vector2) -> Vector3:
	var g := BORDE * pow(minf(d.length() / LEJOS, 1.0), ESTIRA)
	var u := d.normalized() * sin(g)
	return Vector3(u.x, -(cos(g) * cos(ALZADA) + u.y * sin(ALZADA)), cos(g) * sin(ALZADA) - u.y * cos(ALZADA))

## Cuanto falta, y hacia donde, para llegar a una zona. El rio da toda la vuelta: vale la orilla mas cercana.
static func hacia(z: int, p: Vector2) -> Vector2:
	if z == Valle.ORILLA:
		var y := Valle.corta(Vector2(0, -11.5 - p.y)).y
		return Vector2(0, signf(y) * maxf(absf(y) - 13.5, 0.0))
	return Valle.corta(Valle.CENTROS[z] - p)

# ---------- la foto que se busca ----------
## Sin titulo, ninguna.
func buscar(titulo: String, dibujo: Texture2D = null) -> void:
	busca = titulo
	if titulo == "": return
	_foto_ve = 0.0
	_foto_mira = 0.0
	_foto = dibujo
	var im := dibujo.get_image() if dibujo else null
	if im == null or im.is_empty(): return
	if im.is_compressed(): im.decompress()
	im.resize(56, 56, Image.INTERPOLATE_LANCZOS)
	im.convert(Image.FORMAT_L8) # todavia es un lapiz
	_foto = ImageTexture.create_from_image(im)

## d: metros del mapa hasta alla. Va antes que vivir().
func hacia_la_foto(d: Vector2, giro: float, dt: float) -> void:
	var salta := d.distance_to(_foto_va) > 12.0 and _foto_ve > 0.0
	if not salta: _foto_va = d
	_foto_ve = move_toward(_foto_ve, 0.0 if salta else 1.0, dt * 3.5)
	var g := girado(d, giro)
	_foto_mira = move_toward(_foto_mira, 1.0 if absf(atan2(g.x, g.y)) < 0.30 else 0.0, dt * 4.0)

func _polaroid() -> void:
	var n := en_la_bola(girado(_foto_va, _giro))
	var s := _pulso()
	var e := lerpf(0.86, 1.0, clampf(n.z, 0.0, 1.0)) + 0.18 * smoothstep(0.0, 1.0, _foto_mira)
	var v := a * _foto_ve
	_letras.draw_set_transform(Vector2(n.x, n.y) * R, n.x * 0.42 + sin(s * 2.3) * 0.05, Vector2.ONE * e)
	var r := Rect2(-14, -35, 28, 34)
	_letras.draw_rect(r.grow(2.6), Color(Pantalla.MANDARINA, v))
	_letras.draw_rect(r, Color(Pantalla.PAPEL, v))
	if _foto: _letras.draw_texture_rect(_foto, Rect2(-11, -32, 22, 22), false, Color(1, 1, 1, v))
	var p := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), r.position])
	for i in p.size(): p[i] += Vector2(sin(s * 1.3 + i * 2.0), cos(s * 1.7 + i * 1.4)) * 0.5
	_letras.draw_polyline(p, Color(Pantalla.TINTA, v), 1.5, true)
	_letras.draw_set_transform(Vector2.ZERO)

# ---------- cada cuadro ----------
func vivir(dt: float, p: Vector2, giro: float, cuanto: float, dia: float, tarde: float) -> void:
	a = cuanto
	visible = a > 0.01
	_giro = giro
	zona = Valle.zona(p)
	adelante = -1
	var mejor := 0.30 # radianes
	for i in 6:
		var d := hacia(i, p)
		if i != zona and d.length() > 1.0:
			var g := girado(d, giro)
			var corrida := absf(atan2(g.x, g.y))
			if corrida < mejor:
				mejor = corrida
				adelante = i
		# Del otro lado del mundo cambia cual es el lado mas corto: ahi se borra y se vuelve a dibujar.
		var salta := d.distance_to(_va[i]) > 12.0 and _ve[i] > 0.0
		if not salta: _va[i] = d
		_ve[i] = move_toward(_ve[i], 0.0 if salta else 1.0, dt * 3.5)
		_aca[i] = move_toward(_aca[i], 1.0 if i == zona else 0.0, dt * 1.6)
		_color[i] = move_toward(_color[i], 1.0 if vistas.has(i) else 0.0, dt * 0.8)
	for i in 6: _mira[i] = move_toward(_mira[i], 1.0 if i == adelante else 0.0, dt * 4.0)
	if not visible: return
	for m: ShaderMaterial in [_bola.material, _dibujos.material]:
		m.set_shader_parameter("dia", dia)
		m.set_shader_parameter("tarde", tarde)
	_bola.material.set_shader_parameter("ojo", Valle.corta(p))
	_bola.material.set_shader_parameter("giro", giro)
	_bola.material.set_shader_parameter("a", a)
	for c: Control in [_abajo, _dibujos, _letras]: c.queue_redraw()

func _pulso() -> float:
	return floorf(Time.get_ticks_msec() / 280.0)

## El aro de la brujula, acostado alrededor de la bola: gira con el norte del mapa.
func _aro() -> void:
	var s := _pulso()
	var chato := sin(ALZADA)
	var pts := PackedVector2Array()
	for i in 73:
		var g := i * TAU / 72.0
		pts.append(Vector2(cos(g), sin(g) * chato) * (R * ARO + sin(g * 3.0 + s * 1.7) * 0.7 + sin(g * 8.0 - s) * 0.35))
	_abajo.draw_polyline(pts, Color(Pantalla.PAPEL, 0.85 * a), 6.0, true)
	_abajo.draw_polyline(pts, Color(Pantalla.TINTA, 0.80 * a), 1.6, true)
	for i in 8:
		var u := Vector2.from_angle(i * TAU / 8.0 + _giro - PI / 2)
		var l := 0.085 if i % 2 == 0 else 0.045
		var t := PackedVector2Array([Vector2(u.x, u.y * chato) * R * (ARO - l), Vector2(u.x, u.y * chato) * R * (ARO + l)])
		_abajo.draw_polyline(t, Color(Pantalla.PAPEL, 0.85 * a), 6.0, true)
		_abajo.draw_polyline(t, Color(Pantalla.TINTA, 0.85 * a), 2.0, true)
	# El norte.
	var n := Vector2.from_angle(_giro - PI / 2)
	n = Vector2(n.x, n.y * chato) * R * ARO
	_abajo.draw_circle(n, 10.0, Color(Pantalla.PAPEL, a), true, -1.0, true)
	var w := Pantalla.LETRA.get_string_size("N", HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
	_abajo.draw_string(Pantalla.LETRA, n + Vector2(-w * 0.5, 7.0), "N", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color(Pantalla.CIRUELA, a))

func lugar(i: int) -> Vector3:
	var n := en_la_bola(girado(_va[i], _giro))
	return n.lerp(Vector3(AL_PIE.x, AL_PIE.y, 1.0), smoothstep(0.0, 1.0, _aca[i]))

func _parados() -> void:
	var orden := range(6)
	orden.sort_custom(func(i: int, j: int) -> bool: return lugar(i).y < lugar(j).y) # lo de atras primero
	var s := _pulso()
	for i: int in orden:
		var n := lugar(i)
		var e := lerpf(lerpf(0.86, 1.0, clampf(n.z, 0.0, 1.0)), 1.22, smoothstep(0.0, 1.0, _aca[i])) + 0.16 * smoothstep(0.0, 1.0, _mira[i])
		var l := ALTO * e
		_dibujos.draw_set_transform(Vector2(n.x, n.y) * R, n.x * 0.42 + sin(s * 2.1 + i * 1.9) * 0.018)
		_dibujos.draw_texture_rect_region(_hoja, Rect2(-l * 0.5, -l * 0.93, l, l), Rect2(i % 4 * 512, i / 4 * 512, 512, 512), Color(_color[i], 0, 0, a * _ve[i]))
	_dibujos.draw_set_transform(Vector2.ZERO)

func _escribir() -> void:
	# Quien mira: una flechita mandarina apoyada en la punta de la bola.
	var o := en_la_bola(Vector2.ZERO)
	var f := PackedVector2Array()
	for q: Vector2 in [Vector2(0, -8), Vector2(7, 6), Vector2(0, 2.5), Vector2(-7, 6)]: f.append(Vector2(o.x, o.y) * R + Vector2(q.x, q.y * 0.9))
	var borde := PackedVector2Array(f)
	borde.append_array([f[0], f[1]])
	_letras.draw_polyline(borde, Color(Pantalla.PAPEL, a), 6.0, true)
	_letras.draw_colored_polygon(f, Color(Pantalla.MANDARINA, a))
	_letras.draw_polyline(borde, Color(Pantalla.TINTA, a), 1.7, true)
	var foto := _foto_mira * 2.0 - 1.0 if busca != "" else -1.0
	if busca != "": _polaroid()
	for i in 6:
		_palabra(Valle.NOMBRES[i], R * AL_PIE.y + 27.0, 30, _aca[i] * 2.0 - 1.0)
		_palabra(Valle.NOMBRES[i], -R - 49.0, 23, minf((_mira[i] * 2.0 - 1.0) * 0.9, -foto if busca != "" else 1.0))
	_palabra(busca, -R - 49.0, 26, foto)

func _palabra(t: String, y: float, cuerpo: int, cuanto: float) -> void:
	if cuanto <= 0.01: return
	var w := Pantalla.LETRA.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, cuerpo).x
	var p := Vector2(-w * 0.5, y)
	_letras.draw_string_outline(Pantalla.LETRA, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, cuerpo, 14, Color(Pantalla.PAPEL, 0.92 * a * cuanto))
	_letras.draw_string(Pantalla.LETRA, p, t, HORIZONTAL_ALIGNMENT_LEFT, -1, cuerpo, Color(Pantalla.TINTA, a * cuanto))
