class_name Visor
extends CanvasLayer
## Lo que se ve al levantar la camara: el marco, las esquinas, el destello y la polaroid que se revela.

signal motor # la foto empieza a salir

const CUADRO := 0.80 # lado de la foto, en alturas de pantalla
const LADO := 400.0 # la foto en la mano, en pixeles
const HOJA := Vector2(0.86, 0.86 * 1.30 / 1.14)
# Los tiempos, en segundos desde el disparo.
const SALE := 1.05
const SUELTA := 1.85
const AGITA := 2.40
const QUIETA := 3.75
const ESCRIBE := 4.70
const SE_VA := 6.70
const FIN := 7.25
var alza := 0.0 # 0 = la camara abajo, 1 = en el ojo
var hay := false # algo de la lista esta en foco
var nuevo := false # y todavia no tiene foto
var zoom := 0.0
var aviso := "" # una palabra abajo del marco
var letra := "" # la tecla del album, al lado de la foto, hasta que se la use una vez
var cerca := {} # id -> [Vector3, cuanto se ve]: camaritas sobre lo que falta encontrar
var cintas := {} # lo mismo, para los casetes que faltan
var _dibujo := Control.new()
var _destello := ColorRect.new()
var _vista := TextureRect.new()
var _mano: SubViewport # lo que se tiene en la mano vive en su propio mundo: no se mezcla con las plantas ni sale en la foto
var _copia: SubViewport # la polaroid dibujada, que despues es la textura de la hoja
var _camara := Instantanea.new()
var _foto := MeshInstance3D.new()
var _papel := ShaderMaterial.new()
var _hecha: Control
var _t := FIN # segundos desde el disparo
var _ancho := 0.83 # medio ancho de la pantalla a un metro
var _antes_alza := 0.0
var _calienta := 3

func _ready() -> void:
	layer = 2
	_armar()
	for c: Control in [_dibujo, _vista, _destello]:
		c.set_anchors_preset(Control.PRESET_FULL_RECT)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(c)
	_destello.color = Color(1.0, 0.99, 0.95, 0.0)
	_dibujo.draw.connect(_pintar)

func _process(dt: float) -> void:
	_animar(dt)
	_poner_marcas()
	var hay_que := alza > 0.01 or _t < FIN
	if hay_que or _dibujado: _dibujo.queue_redraw() # una vez de mas, para borrar
	_dibujado = hay_que

# ---------- la camara y la foto, en la mano ----------
## Saca: se cierra el obturador, la camara baja, se da vuelta y escupe la foto, que se agita y se revela.
func disparar(tex: Texture2D, titulo: String) -> void:
	if is_instance_valid(_hecha): _hecha.queue_free()
	_hecha = Cuaderno.Polaroid.new("", true, LADO, tex, titulo)
	_hecha.focus_mode = Control.FOCUS_NONE
	_hecha.get_child(1).visible = false # recien hecha: todavia nadie la pego con cinta
	_copia.add_child(_hecha)
	_copia.render_target_update_mode = SubViewport.UPDATE_ONCE
	_papel.set_shader_parameter("semilla", randf())
	_t = 0.0
	_destello.color.a = 0.0
	var tw := create_tween()
	tw.tween_interval(0.07)
	tw.tween_property(_destello, "color:a", 0.95, 0.03)
	tw.tween_property(_destello, "color:a", 0.0, 0.50).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)

func _armar() -> void:
	_mano = SubViewport.new()
	_mano.own_world_3d = true
	_mano.transparent_bg = true
	_mano.msaa_3d = Viewport.MSAA_4X
	add_child(_mano)
	var ojo := Camera3D.new()
	ojo.fov = 50.0
	ojo.near = 0.02
	ojo.far = 20.0
	_mano.add_child(ojo)
	ojo.current = true
	_mano.add_child(_camara)
	_camara.position = Vector3(0, -0.4, -3.0)
	_copia = SubViewport.new()
	_copia.size = Vector2i(roundi(LADO * 1.14), roundi(LADO * 1.30))
	_copia.disable_3d = true
	add_child(_copia)
	_papel.shader = load("res://luna/revelado.gdshader")
	_papel.set_shader_parameter("papel", load("res://luna/papel.png"))
	_papel.set_shader_parameter("foto", _copia.get_texture())
	_papel.set_shader_parameter("cuadro", Vector4(0.07 / 1.14, 0.07 / 1.30, 1.0 / 1.14, 1.0 / 1.30))
	var q := PlaneMesh.new()
	q.orientation = PlaneMesh.FACE_Z
	q.size = HOJA
	q.subdivide_depth = 14
	q.subdivide_width = 4
	_foto.mesh = q
	_foto.material_override = _papel
	_foto.position = Vector3(0, 0, -2.0)
	_mano.add_child(_foto)
	_vista.texture = _mano.get_texture()
	_vista.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_PREMULT_ALPHA
	_vista.material = m
	_vista.self_modulate = Color(0, 0, 0, 0)
	_mano.render_target_update_mode = SubViewport.UPDATE_ONCE # una vez de entrada: que el primer uso no se trabe

static func _entre(a: float, b: float, t: float) -> float:
	return smoothstep(a, b, t)

func _con_ocular(giro: Vector3, donde: Vector3) -> Transform3D:
	var b := Basis.from_euler(giro)
	return Transform3D(b, donde - b * Instantanea.OCULAR)

## De abajo a la cara: sube de costado, se endereza y uno se mete por el ocular.
func subida(u: float) -> Transform3D:
	var k := u * u * (3.0 - 2.0 * u)
	var abajo := Vector3(0.95, -2.5, -3.0)
	var medio := Vector3(0.10, 0.10, -2.7)
	var ojo := Vector3(0.0, 0.0, -0.24)
	var p := abajo.lerp(medio, k).lerp(medio.lerp(ojo, k), k)
	return _con_ocular(Vector3(0.75, PI + 1.0, 0.30) * (1.0 - k) + Vector3(0, PI, 0) * k, p)

## Baja de la cara dandose vuelta, y despues de escupir la foto se va.
func bajada(t: float) -> Transform3D:
	var k := _entre(0.24, 0.98, t)
	var giro := Vector3(0.0, PI, 0.0).lerp(Vector3(0.44, TAU - 0.34, 0.05), k)
	var p := Vector3(0, 0, -0.24).lerp(Vector3(_ancho * 3.5 - 1.15, 0.02, -3.65), k) + Vector3(-0.25, -0.30, 0) * sin(PI * k)
	var x := _con_ocular(giro, p)
	if t > SALE and t < SUELTA: # el motorcito
		x.origin += Vector3(sin(t * 97.0), cos(t * 83.0), 0) * 0.006
		x.basis = x.basis.rotated(Vector3.BACK, sin(t * 71.0) * 0.005)
	x.origin.y += 0.05 * _golpe(t, SUELTA) # y el envion cuando termina
	x.origin.y -= 2.6 * pow(clampf((t - SUELTA - 0.05) / 0.75, 0.0, 1.0), 2.0)
	x.origin.x += 0.5 * pow(clampf((t - SUELTA - 0.05) / 0.75, 0.0, 1.0), 2.0)
	return x

func _golpe(t: float, cuando: float) -> float:
	return exp(-(t - cuando) * 9.0) * sin((t - cuando) * 22.0) if t > cuando else 0.0

func foto_en(t: float) -> Transform3D:
	var c := bajada(minf(t, SUELTA))
	var s := clampf((t - SALE) / (SUELTA - SALE), 0.0, 1.0)
	s = 0.985 * (s + 0.018 * sin(s * TAU * 5.0)) # a tironcitos
	var ranura := c * Transform3D(Basis(Vector3.RIGHT, Vector3.FORWARD, Vector3.UP), Instantanea.RANURA + Vector3(0, 0, (s - 0.5) * HOJA.y))
	if t <= SUELTA: return ranura
	var quieta := Transform3D(Basis.from_euler(Vector3(0.0, sin(t * 0.9) * 0.05, -0.055 + sin(t * 1.3) * 0.012)), Vector3(_ancho * 2.5 - 0.575 - (1.05 if Tactil.hay else 0.0), (-0.355 if Tactil.hay else -0.545) + sin(t * 1.1) * 0.008, -2.5))
	# Agitarla: cuelga de arriba y barre como un abanico.
	var fuerza := _entre(AGITA, AGITA + 0.2, t) * (1.0 - _entre(QUIETA - 0.45, QUIETA, t))
	var g := sin((t - AGITA) * 15.0) * 0.30 * fuerza
	var arriba := Vector3(0, HOJA.y * 0.5, 0)
	quieta = quieta * Transform3D(Basis(Vector3.BACK, g), arriba - Basis(Vector3.BACK, g) * arriba) * Transform3D(Basis(Vector3.UP, g * 0.9), Vector3.ZERO)
	var k := _entre(SUELTA, SUELTA + 0.65, t)
	var x := ranura.interpolate_with(quieta, k)
	x.origin += Vector3(-0.32, 0.30, 0.45) * sin(PI * k) # se acerca a la cara antes de ir a su lugar
	var ida := pow(clampf((t - SE_VA) / (FIN - SE_VA), 0.0, 1.0), 2.0)
	x.origin += Vector3(0.25, -1.7, 0.2) * ida
	x.basis = x.basis * Basis(Vector3.BACK, -0.5 * ida)
	return x

func _animar(dt: float) -> void:
	var antes := _t
	if _t < FIN:
		_t += dt
		if antes < SALE and _t >= SALE and alza < 0.9: motor.emit()
		if _t > 0.6 and _t < SUELTA + 0.8 and (alza > _antes_alza or alza > 0.5): _t = SUELTA + 0.8 # se vuelve a levantar la camara: la foto ya esta afuera
	_antes_alza = alza
	var baja := _t > 0.0 and _t < SUELTA + 0.8
	var ve := _entre(0.26, 0.46, _t) if baja else (1.0 - _entre(0.80, 1.0, alza)) * float(alza > 0.0)
	var hay_foto := _t > SALE and _t < FIN
	_camara.visible = ve > 0.0
	_foto.visible = hay_foto
	_vista.visible = ve > 0.0 or hay_foto
	if not _vista.visible:
		if _calienta > 0: _calienta -= 1
		else: _mano.render_target_update_mode = SubViewport.UPDATE_DISABLED
		return
	_mano.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var t := Vector2(get_viewport().get_texture().get_size())
	if t.y > 1200.0: t *= 1200.0 / t.y
	if _mano.size != Vector2i(t): _mano.size = Vector2i(t)
	_ancho = tan(deg_to_rad(25.0)) * t.x / maxf(t.y, 1.0)
	var a := 1.0 if hay_foto else ve
	_vista.self_modulate = Color(a, a, a, a)
	_camara.transform = bajada(_t) if baja else subida(alza)
	if not hay_foto: return
	_foto.transform = foto_en(_t)
	var fuerza := _entre(AGITA, AGITA + 0.2, _t) * (1.0 - _entre(QUIETA - 0.45, QUIETA, _t))
	_papel.set_shader_parameter("comba", cos((_t - AGITA) * 15.0) * 0.16 * fuerza + 0.05 * _entre(SALE, SUELTA, _t) * (1.0 - _entre(QUIETA, QUIETA + 1.0, _t)))
	_papel.set_shader_parameter("revela", clampf((_t - AGITA) / 2.7, 0.0, 1.0))
	_papel.set_shader_parameter("escribe", clampf((_t - ESCRIBE) / 0.8, 0.0, 1.0))

## Las hojas del obturador, girando mientras cierran.
func _obturador(r: Rect2) -> void:
	if _t >= 0.32: return
	var ab := 1.0 - _entre(0.0, 0.075, _t) + _entre(0.11, 0.30, _t)
	if ab >= 0.999: return
	var marco_ := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	var radio := maxf(r.size.x * 0.80 * ab, 1.5)
	var c := r.get_center()
	for i in 7:
		var g0 := i * TAU / 7.0 + (1.0 - ab) * 1.1
		var g1 := g0 + TAU / 7.0
		var hoja := PackedVector2Array([c + Vector2.from_angle(g0) * radio, c + Vector2.from_angle(g1) * radio, c + Vector2.from_angle(g1 + 0.30) * r.size.x * 1.6, c + Vector2.from_angle(g0 + 0.30) * r.size.x * 1.6])
		for q in Geometry2D.intersect_polygons(hoja, marco_):
			if q.size() < 3: continue
			_dibujo.draw_colored_polygon(q, Instantanea.CIRUELA.darkened(0.30 + 0.10 * (i % 3)))
			var linea := PackedVector2Array(q)
			linea.append(q[0])
			_dibujo.draw_polyline(linea, Pantalla.TINTA, 2.4, true)

func marco() -> Rect2:
	var t := _dibujo.size
	var l := t.y * CUADRO
	return Rect2((t - Vector2(l, l)) * 0.5 - Vector2(0, t.y * 0.02), Vector2(l, l))

func _pintar() -> void:
	if letra != "" and _foto.visible and alza <= 0.01:
		var ojo := _mano.get_camera_3d()
		var p := ojo.unproject_position(Mundo.doblar(_foto.global_transform * Vector3(-HOJA.x * 0.5, HOJA.y * 0.28, 0), ojo.global_position)) * _dibujo.size / Vector2(_mano.size)
		var se_ve := _entre(QUIETA, QUIETA + 0.4, _t) * (1.0 - _entre(SE_VA - 0.1, SE_VA + 0.15, _t))
		if se_ve > 0.0: Pantalla.tecla(_dibujo, p - Vector2(22, 0), letra, se_ve)
	if alza <= 0.01: return
	var t := _dibujo.size
	var r := marco()
	var a := smoothstep(0.55, 0.95, alza)
	if a <= 0.0: return
	var crece := lerpf(0.42, 1.0, smoothstep(0.55, 1.0, alza)) # nace en el ocular y crece hasta la cara
	r = Rect2(r.get_center() - r.size * 0.5 * crece, r.size * crece)
	r.position += Vector2(5.0, -16.0) * _golpe(_t, 0.05) # el retroceso
	var sombra := Color(0.10, 0.08, 0.16, 0.50 * a)
	var m := 26.0 * crece
	var f := Rect2(r.position - Vector2(m, m), r.size + Vector2(m * 2.0, m * 3.0))
	for q: Rect2 in [Rect2(0, 0, f.position.x, t.y), Rect2(f.end.x, 0, t.x - f.end.x, t.y), Rect2(f.position.x, 0, f.size.x, maxf(f.position.y, 0.0)), Rect2(f.position.x, f.end.y, f.size.x, maxf(t.y - f.end.y, 0.0))]:
		if q.size.x > 0.0 and q.size.y > 0.0: _dibujo.draw_rect(q, sombra)
	_obturador(r)
	var papel := Color(Pantalla.PAPEL, a)
	for q: Rect2 in [Rect2(f.position, Vector2(f.size.x, m)), Rect2(Vector2(f.position.x, r.end.y), Vector2(f.size.x, f.end.y - r.end.y)), Rect2(Vector2(f.position.x, r.position.y), Vector2(m, r.size.y)), Rect2(Vector2(r.end.x, r.position.y), Vector2(m, r.size.y))]:
		_dibujo.draw_rect(q, papel)
	var tinta := Color(Pantalla.TINTA, a)
	_temblor([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), r.position], Color(tinta, 0.75 * a), 1.8)
	# Las esquinas se cierran y se ponen mandarina cuando hay algo para guardar.
	var c := r.get_center()
	var l := r.size.x * (0.30 if hay else 0.40)
	var tono := Color(Pantalla.MANDARINA, a) if nuevo else Color(Pantalla.PAPEL, a)
	for s: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var e := c + s * l
		var pts := [e - Vector2(s.x * 34.0, 0), e, e - Vector2(0, s.y * 34.0)]
		_temblor(pts, Color(tinta, 0.55 * a), 7.0)
		_temblor(pts, tono, 3.6)
	# El zoom: una linea y una mandarinita.
	var y := r.end.y + 25.0
	_temblor([Vector2(c.x - 90, y), Vector2(c.x + 90, y)], Color(tinta, 0.5 * a), 1.8)
	var z := Vector2(c.x - 90.0 + 180.0 * zoom, y)
	_dibujo.draw_circle(z, 7.0, Color(Pantalla.MANDARINA, a), true, -1.0, true)
	_dibujo.draw_arc(z, 7.0, 0.3, TAU + 0.1, 20, tinta, 1.6, true)
	if aviso != "":
		var w := Pantalla.LETRA.get_string_size(aviso, HORIZONTAL_ALIGNMENT_LEFT, -1, 36).x
		var o := Vector2(c.x - w * 0.5, r.position.y + 52.0) # arriba: abajo aparece el nombre de la zona
		_dibujo.draw_string_outline(Pantalla.LETRA, o, aviso, HORIZONTAL_ALIGNMENT_LEFT, -1, 36, 16, Color(Pantalla.PAPEL, 0.92 * a))
		_dibujo.draw_string(Pantalla.LETRA, o, aviso, HORIZONTAL_ALIGNMENT_LEFT, -1, 36, tinta)

func _temblor(p: Array, c: Color, ancho: float, en: CanvasItem = _dibujo) -> void:
	var s := floorf(Time.get_ticks_msec() / 260.0)
	var l := PackedVector2Array()
	for i in p.size() - 1:
		var n := maxi(int((p[i] as Vector2).distance_to(p[i + 1]) / 24.0), 1)
		for k in n:
			var q: Vector2 = (p[i] as Vector2).lerp(p[i + 1], float(k) / n)
			l.append(q + Vector2(sin(q.x * 0.31 + q.y * 0.17 + s), cos(q.y * 0.29 + q.x * 0.13 + s)) * 0.8)
	l.append(p[-1])
	en.draw_polyline(l, c, ancho, true)

## La camara baja o la foto se esta revelando.
func ocupada() -> bool: return _t < FIN

## Una camara chiquita dibujada a mano, flotando sobre lo que falta; o un casete. Cada una es un nodo que se mueve en todos los
## cuadros, y se redibuja cuando cambia el pulso.
var _marcas: Array[Node2D] = []
var _dibujado := true

func _poner_marcas() -> void:
	var i := 0
	var cam := get_viewport().get_camera_3d()
	if alza < 0.6 and cam != null and visible:
		for casete: bool in [false, true]:
			var lista := cintas if casete else cerca
			for id: String in lista:
				var donde: Vector3 = lista[id][0]
				var a: float = lista[id][1] * (1.0 - alza / 0.6)
				if a <= 0.02 or cam.is_position_behind(donde): continue
				if i == _marcas.size():
					var nueva := Node2D.new()
					nueva.show_behind_parent = true
					_dibujo.add_child(nueva)
					nueva.draw.connect(_camarita.bind(nueva))
					_marcas.append(nueva)
				var n := _marcas[i]
				var pulso := [casete, int(Time.get_ticks_msec() / 260.0)]
				if n.get_meta("pulso", []) != pulso:
					n.set_meta("pulso", pulso)
					n.queue_redraw()
				n.position = cam.unproject_position(donde) + Vector2(0, sin(Time.get_ticks_msec() * 0.002 + donde.x) * 3.0)
				n.modulate.a = a
				n.visible = true
				i += 1
	for j in range(i, _marcas.size()): _marcas[j].visible = false

func _camarita(n: Node2D) -> void:
	var t := Pantalla.TINTA
	n.draw_circle(Vector2.ZERO, 23.0, Color(Pantalla.PAPEL, 0.88), true, -1.0, true)
	if n.get_meta("pulso")[0]:
		_temblor([Vector2(-14, -9), Vector2(14, -9), Vector2(14, 9), Vector2(-14, 9), Vector2(-14, -9)], t, 1.9, n)
		_temblor([Vector2(-8, 9), Vector2(-6, 5), Vector2(6, 5), Vector2(8, 9)], t, 1.5, n)
		for x: float in [-6.0, 6.0]:
			n.draw_circle(Vector2(x, -2), 3.6, Pantalla.MANDARINA, true, -1.0, true)
			n.draw_arc(Vector2(x, -2), 3.6, 0.2, TAU + 0.1, 14, t, 1.5, true)
		return
	_temblor([Vector2(-13, -7), Vector2(-5, -7), Vector2(-3, -11), Vector2(5, -11), Vector2(7, -7), Vector2(13, -7), Vector2(13, 9), Vector2(-13, 9), Vector2(-13, -7)], t, 1.9, n)
	n.draw_circle(Vector2(1, 1), 5.2, Pantalla.MANDARINA, true, -1.0, true)
	n.draw_arc(Vector2(1, 1), 5.2, 0.2, TAU + 0.1, 18, t, 1.6, true)
