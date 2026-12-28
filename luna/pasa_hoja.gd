class_name PasaHoja
extends Control
## Una hoja del album que se da vuelta: sigue al mouse o pasa sola. Lo de antes se dibuja aparte; lo de ahora ya esta debajo.

signal termino(paso: bool) # false = se arrepintio

const TIRAS := 44
const ATRASO := 0.55 # el borde va adelante y el resto lo sigue
const HONDO := 0.20 # cuanto se agranda al levantarse

var u := 0.0 # 0 = sin pasar, 1 = pasada
var va := 0 # 1 o -1 = se acomoda sola; 0 = en la mano
var _lado := 1.0 # 1 = avanza, de derecha a izquierda
var _antes := SubViewport.new()
var _s := 1.0 # de que parte de la hoja se la agarro
var _corre := 0.0
var _ritmo := 1.0

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_antes.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_antes.size_2d_override_stretch = true
	add_child(_antes)
	var m := ShaderMaterial.new()
	m.shader = load("res://luna/pasa_hoja.gdshader")
	m.set_shader_parameter("antes", _antes.get_texture())
	material = m
	visible = false
	set_process(false)

func activa() -> bool: return visible

## fondo y cosas = lo que habia en las hojas; se lo queda hasta terminar.
func empezar(lado: int, fondo: Material, cosas: Array, donde: Vector2) -> void:
	_lado = lado
	u = 0.0
	va = 0
	_antes.size = Vector2i(get_viewport().get_texture().get_size())
	_antes.size_2d_override = Vector2i(size)
	var f := ColorRect.new()
	f.size = size
	f.material = fondo
	_antes.add_child(f)
	var mesa := Control.new()
	mesa.position = donde
	_antes.add_child(mesa)
	for c: Node in cosas:
		c.get_parent().remove_child(c)
		mesa.add_child(c)
	(material as ShaderMaterial).set_shader_parameter("alto", size.y / 720.0)
	_antes.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	visible = true
	set_process(true)
	queue_redraw()

func agarrar(x: float) -> void:
	var h := (x - size.x * 0.5) * _lado
	_s = clampf(h / (size.x * 0.5), 0.35, 1.0)
	_corre = _s * size.x * 0.5 - h

## La parte agarrada queda debajo del mouse.
func seguir(x: float) -> void:
	var h := (x - size.x * 0.5) * _lado + _corre
	var a := 0.0
	var b := 1.0
	for i in 14:
		var m := (a + b) * 0.5
		if _forma(m, _s)[-1].x > h: a = m
		else: b = m
	u = (a + b) * 0.5 if h < _s * size.x * 0.5 else 0.0
	queue_redraw()

func soltar(hacia: int, dura := 0.55) -> void:
	va = hacia
	_ritmo = 1.0 / dura

func acabar() -> void:
	if not visible: return
	visible = false
	set_process(false)
	_antes.render_target_update_mode = SubViewport.UPDATE_DISABLED
	for c in _antes.get_children(): c.queue_free()
	termino.emit(va >= 0)

func _process(dt: float) -> void:
	if va == 0: return
	# Arranca y frena suave, este donde este.
	u = clampf(u + va * minf(dt, 0.05) * _ritmo * (0.45 + 2.2 * sqrt(maxf(u * (1.0 - u), 0.0))), 0.0, 1.0)
	queue_redraw()
	if u >= 1.0 and va > 0 or u <= 0.0 and va < 0: acabar()

## El perfil de la hoja, del lomo hacia el borde: [x en pantalla, cuanto se agranda, inclinacion].
func _forma(t: float, hasta := 1.0) -> Array[Vector3]:
	var w := size.x * 0.5
	var p := Vector2.ZERO
	var r: Array[Vector3] = [Vector3(0, 1, 0)]
	for i in TIRAS:
		var s := (i + 0.5) / TIRAS
		var g := smoothstep(0.0, 1.0, clampf(t * (1.0 + ATRASO) - ATRASO * (1.0 - s), 0.0, 1.0)) * PI
		p += Vector2(cos(g), sin(g)) / TIRAS
		var k := 1.0 / (1.0 - HONDO * p.y)
		r.append(Vector3(p.x * w * k, k, g))
		if (i + 1.0) / TIRAS >= hasta: break
	return r

func _draw() -> void:
	var c := size.x * 0.5
	var w := size.x * 0.5
	var medio := size.y * 0.55
	var pts := PackedVector2Array()
	var col := PackedColorArray()
	var uvs := PackedVector2Array()
	var ind := PackedInt32Array()
	# Una franja entre dos x: k = cuanto se agranda, v = de que parte de la hoja es.
	var franja := func(x0: float, x1: float, k0: float, k1: float, v0: float, v1: float, a: Color, b: Color) -> void:
		var n := pts.size()
		for q: Array in [[x0, k0, v0, a], [x1, k1, v1, b]]:
			for y: float in [0.0, size.y]:
				pts.append(Vector2(c + _lado * q[0], medio + (y - medio) * q[1]))
				uvs.append(Vector2(0.5 + _lado * q[2] * 0.5, y / size.y))
				col.append(q[3])
		ind.append_array([n, n + 1, n + 2, n + 1, n + 3, n + 2])
	var plena := Color(0.0, 0.8, 0.0)
	franja.call(-w, 0.0, 1.0, 1.0, -1.0, 0.0, plena, plena) # la otra pagina, como estaba
	var f := _forma(u)
	var x_max := 0.0
	var x_min := 0.0
	for q in f:
		x_max = maxf(x_max, q.x)
		x_min = minf(x_min, q.x)
	var noche := sin(u * PI)
	var osc := Color(0.66, 0.0, 0.0, 0.36 * noche)
	var nada := Color(0.66, 0.0, 0.0, 0.0)
	var largo := w * (0.12 + 0.30 * noche)
	franja.call(x_max, x_max + largo, 1.0, 1.0, x_max / w, (x_max + largo) / w, osc, nada)
	if x_min < 0.0: franja.call(x_min - largo * 0.7, x_min, 1.0, 1.0, (x_min - largo * 0.7) / w, x_min / w, nada, osc)
	for i in TIRAS:
		var a := f[i]
		var b := f[i + 1]
		var s0 := float(i) / TIRAS
		var s1 := (i + 1.0) / TIRAS
		var luz := func(g: float, atras: bool) -> Color:
			var l := 1.0 - 0.20 * sin(g) if atras else 1.0 - 0.34 * sin(g)
			return Color(0.33 if atras else 0.0, 0.8 * l, 0.0)
		if b.x >= a.x: franja.call(a.x, b.x, a.y, b.y, s0, s1, luz.call(a.z, false), luz.call(b.z, false))
		else: franja.call(a.x, b.x, a.y, b.y, -s0, -s1, luz.call(a.z, true), luz.call(b.z, true))
	var e := f[TIRAS]
	var tinta := Color(1.0, 0.0, 0.0, 0.55 * smoothstep(0.0, 0.03, u) * smoothstep(1.0, 0.97, u))
	franja.call(e.x - 0.9, e.x + 0.9, e.y, e.y, 1.0, 1.0, tinta, tinta)
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), ind, pts, col, uvs)
