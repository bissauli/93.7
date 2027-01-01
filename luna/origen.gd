class_name Origen
extends CanvasLayer
## Como se llega al planeta y como se lo deja. Llegar: comer y crecer (comer.gd), la subida del agua, y lo que dejo el de antes en el muelle.
## Irse es la misma orilla desde el otro lado: quien se cruzaba al subir ahora es uno, y el que sube es el que sigue.

signal llego # al muelle: lo que sigue ya es el valle
signal se_fue # ya esta en el agua

const PASO_PATAS := 118.0 # pixeles por segundo
const PASO_GENTE := 140.0
const COSAS := 428.0 # donde quedan la camara y el walkman
const TABLAS := Vector2(236.0, 1100.0) # el muelle
const TABLAS_Y := -46.0

var irse := false
var de_la_gota := false # viene de la tinta: se abre desde lo oscuro
var tapa := 1.0 # el papel que cubre todo
var _escena := Control.new() # todo lo dibujado
var _comer: Comer
var _fondo := ColorRect.new()
var _dibujo := Node2D.new() # lo que esta en el mundo
var _enseres := Node2D.new() # la camara y el Walkman en el suelo
var _atras := Node2D.new()
var _yo := Bicho.new()
var _otro := Bicho.new()
var _cam := Vector2.ZERO
var _zoom := 1.0
var _t := 0.0
var _paso := ""
var _hace := 0.0
var _tiene := false # ya levanto las cosas
var _foto: Control
var _polvo: Array[Array] = [] # burbujas y gotas: [lugar, velocidad, vida, radio]
var _papel := ColorRect.new()
var _sonido: Sonido
var _saltar := false
var _pisada := 0.0
var _una: Texture2D = load("res://luna/plantas.png")
var _otra: Texture2D = load("res://luna/plantas2.png")

## Igual que arena() en fondo.gdshader.
static func arena(x: float) -> float:
	var y := 420.0 * (1.0 - smoothstep(-1500.0, -20.0, x)) - 46.0 * smoothstep(-160.0, 190.0, x) + 260.0 * smoothstep(420.0, 900.0, x)
	return y + (13.0 * sin(x * 0.011) + 5.0 * sin(x * 0.027)) * smoothstep(-120.0, -420.0, x)

static func suelo(x: float) -> float:
	return TABLAS_Y if x > TABLAS.x else arena(x)

func _init(se_va := false, sonido: Sonido = null) -> void:
	irse = se_va
	_sonido = sonido
	layer = 4

func _ready() -> void:
	_escena.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_escena.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_escena)
	_fondo.material = Comer.material("fondo")
	_fondo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fondo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_escena.add_child(_fondo)
	_atras.material = Comer.material("lamina")
	_escena.add_child(_atras)
	_atras.draw.connect(_plantas)
	_dibujo.draw.connect(_cosas)
	add_child(Enseres.new())
	_enseres.material = Comer.material("mano")
	_enseres.draw.connect(_dejadas)
	_dibujo.add_child(_enseres)
	for b: Bicho in [_otro, _yo]:
		b.suelo = suelo
		_dibujo.add_child(b)
	_escena.add_child(_dibujo)
	var n: int = Vuelta.van()
	if irse:
		_yo.tono = n + 1
		_otro.tono = n + 2
		_yo.forma = Bicho.GENTE
		_yo.position = Vector2(COSAS + 210.0, TABLAS_Y)
		_yo.lleva = "todo"
		_yo.mira = -1.0
		_cam = Vector2(COSAS - 40.0, -150.0)
		_otro.position = Vector2(-1240.0, 0)
		_otro.forma = Bicho.PATAS
		_ir("camina")
	else:
		_yo.tono = n + 1
		_otro.tono = n
		_escena.visible = true
		_poner_llegada()
		_dibujo.visible = false
		_atras.visible = false
		_comer = Comer.new()
		_comer.sonido = _sonido
		_escena.add_child(_comer)
		_comer.listo.connect(_subir)
		_paso = "comer"
	var grano := ColorRect.new()
	grano.material = Comer.material("grano")
	grano.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	grano.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(grano)
	_papel.material = Comer.material("pantalla")
	_papel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_papel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	(_papel.material as ShaderMaterial).set_shader_parameter("fondo", Color(0.05, 0.04, 0.115) if de_la_gota else Color(0.96, 0.95, 0.94))
	add_child(_papel)

func _poner_llegada() -> void:
	_yo.forma = Bicho.PEZ
	_yo.nada = 1.0
	_yo.position = Vector2(-1960.0, 250.0)
	_yo.mira = 1.0
	_otro.forma = Bicho.GENTE
	_otro.mira = -1.0
	_otro.anda = 1.0
	_otro.position = Vector2(-330.0, 0)
	_cam = _yo.position

## Se acabo la cancion: del pez grande a la subida, con una aguada en el medio.
func _subir() -> void:
	_paso = "aguada"
	_hace = 0.0

func _ir(a: String) -> void:
	_paso = a
	_hace = 0.0

## Solo lo que ya se vio alguna vez se puede saltear.
func saltar() -> void:
	_saltar = true

func _process(dt: float) -> void:
	dt = minf(dt, 0.6)
	while dt > 0.0 and is_processing():
		vivir(minf(dt, 0.05))
		dt -= 0.05

func vivir(dt: float) -> void:
	_t += dt
	_hace += dt
	if _saltar and _paso not in ["fin", ""]:
		tapa = move_toward(tapa, 1.0, dt * 1.6)
		if tapa >= 1.0: _acabar()
	elif irse: _yendo(dt)
	else: _llegando(dt)
	_ver(dt)

func _acabar() -> void:
	_paso = "fin"
	set_process(false)
	(se_fue if irse else llego).emit()

func _tapar(a: float, dt: float, rapido := 0.8) -> void: tapa = move_toward(tapa, a, dt * rapido)

# ---------- llegar ----------
func _llegando(dt: float) -> void:
	match _paso:
		"comer":
			_tapar(0.0, dt, 0.5)
			if de_la_gota and tapa <= 0.0:
				de_la_gota = false
				(_papel.material as ShaderMaterial).set_shader_parameter("fondo", Color(0.96, 0.95, 0.94))
		"aguada":
			_tapar(1.0, dt, 0.75)
			if tapa >= 1.0:
				_comer.queue_free()
				_comer = null
				_dibujo.visible = true
				_atras.visible = true
				_ir("nada")
		"nada": # el pez busca el fondo, y al tocarlo le salen las patas
			_tapar(0.0, dt, 0.7)
			var x := _yo.position.x
			var u := smoothstep(-1700.0, -1230.0, x)
			_yo.position.x += lerpf(205.0, PASO_PATAS, u) * dt
			var flota := suelo(x) - 170.0 + 16.0 * sin(_t * 1.7)
			_yo.forma = Bicho.PEZ + u
			_yo.position.y = lerpf(flota, suelo(_yo.position.x), u)
			_yo.anda = smoothstep(0.55, 1.0, u)
			_yo.fase = fposmod(_yo.fase + PASO_PATAS * u * dt * Bicho.APOYO / Bicho.largo_del_paso(_yo.forma), 1.0) if u > 0.4 else 0.0
			_yo.mira = 1.0
			_burbujear(dt, _yo.position + Vector2(50, -40), 5.0)
			_cruzar(_otro, dt)
			if u >= 1.0: _ir("patas")
		"patas": # sube caminando; se cruza con quien baja
			_yo.forma = move_toward(_yo.forma, Bicho.PATAS, dt)
			_andar(_yo, PASO_PATAS, dt)
			_cruzar(_otro, dt)
			_burbujear(dt, _yo.position + Vector2(50, -70), 2.0)
			if _yo.position.x > -250.0:
				if _sonido: _sonido.suena("salpica", -13.0)
				_ir("sale")
		"sale": # al asomar se para derecho
			var u := smoothstep(-250.0, 40.0, _yo.position.x)
			_yo.forma = Bicho.PATAS + u
			_andar(_yo, lerpf(PASO_PATAS, PASO_GENTE, u), dt)
			if _yo.position.x > -120.0 and _yo.position.x < 130.0: _gotear(dt)
			if u >= 1.0: _ir("camina")
		"camina":
			_yo.forma = Bicho.GENTE
			var falta := COSAS - 46.0 - _yo.position.x
			_andar(_yo, PASO_GENTE, dt, falta)
			if falta <= 0.5: _ir("mira")
		"mira":
			_yo.anda = move_toward(_yo.anda, 0.0, dt * 5.0)
			if _hace > 0.7: _ir("levanta")
		"levanta":
			_agacharse(_hace / 1.7)
			if _hace > 0.85 and not _tiene:
				_tiene = true
				_yo.lleva = "todo"
				if _sonido:
					_sonido.suena("levanta", -11.0)
					_sonido.nota()
			if _hace > 1.9:
				_mostrar_foto()
				_ir("foto")
		"foto": # estaba en la camara
			var u := smoothstep(0.0, 0.9, _hace) * (1.0 - smoothstep(3.6, 4.3, _hace))
			_foto.modulate.a = u
			_foto.position = _escena.size * 0.5 - _foto.size * 0.5 + Vector2(0, 90.0 * (1.0 - smoothstep(0.0, 1.1, _hace)))
			_foto.rotation = -0.05 + 0.02 * sin(_hace * 0.9)
			if _hace > 4.3:
				_foto.queue_free()
				_foto = null
				_ir("ojo")
		"ojo": # la camara va al ojo, y lo que se ve ya es el valle
			var u := smoothstep(0.0, 0.8, _hace)
			_yo.mano = Vector2(30, -50).lerp(Vector2(46, -128), u)
			_zoom = lerpf(1.35, 3.4, smoothstep(0.5, 2.1, _hace))
			if _hace > 1.0: _tapar(1.0, dt, 1.0)
			if tapa >= 1.0: _acabar()

## El que baja: camina hacia lo hondo, se cruza, y se va deshaciendo en el agua.
func _cruzar(b: Bicho, dt: float) -> void:
	if b.position.x < -1150.0 and not irse:
		b.visible = false
		return
	_andar(b, -PASO_GENTE * 0.72, dt)
	b.modulate.a = smoothstep(-1150.0, -760.0, b.position.x)
	if b.modulate.a < 0.98: _burbujear(dt, b.position + Vector2(randf_range(-20, 20), randf_range(-150, 0)), 14.0 * (1.0 - b.modulate.a))
	var d := absf(b.position.x - _yo.position.x) # al pasar, saluda
	var u := smoothstep(330.0, 210.0, d)
	b.mano = Vector2(30, -52).lerp(Vector2(38 + 6.0 * sin(_t * 7.0), -142), u) if u > 0.0 else Vector2.INF

func _andar(b: Bicho, v: float, dt: float, falta := INF) -> void:
	var dx := v * dt
	if absf(falta) < absf(dx): dx = falta
	b.anda = move_toward(b.anda, 1.0, dt * 4.0)
	b.caminar(dx * b.anda if falta != INF else dx)
	b.position.y = suelo(b.position.x)
	if b != _yo: return
	var antes := _pisada
	_pisada = fposmod(b.fase * 2.0, 1.0)
	if _sonido and _pisada < antes:
		if b.position.x > TABLAS.x: _sonido.suena("madera", -17.0)
		elif b.position.x > -40.0: _sonido.suena("arena", -17.0)
		elif b.position.x > -330.0: _sonido.suena("vado", -18.0)

## 1 = la cabeza debajo del agua, 0 = afuera.
func hondo() -> float:
	return 1.0 - smoothstep(-330.0, -120.0, _yo.position.x) if _paso not in ["comer", "aguada"] else 1.0

func _agacharse(u: float) -> void:
	_yo.agacha = sin(PI * clampf(u, 0.0, 1.0))
	var piso := Vector2(46, -10)
	_yo.mano = Vector2(30, -50).lerp(piso, smoothstep(0.0, 0.5, u) * (1.0 - smoothstep(0.55, 1.0, u)))
	_yo.mano_b = Vector2(20, -52).lerp(piso + Vector2(-26, 0), smoothstep(0.0, 0.5, u) * (1.0 - smoothstep(0.55, 1.0, u)))

func _mostrar_foto() -> void:
	_foto = Gastada.new(400.0)
	_foto.modulate.a = 0.0
	_escena.add_child(_foto)

# ---------- irse ----------
func _yendo(dt: float) -> void:
	match _paso:
		"camina":
			_tapar(0.0, dt, 0.7)
			_yo.mano = Vector2(30, -50)
			_yo.mano_b = Vector2(20, -52)
			var falta := COSAS + 46.0 - _yo.position.x
			_andar(_yo, -PASO_GENTE * 0.8, dt, falta)
			if falta >= -0.5: _ir("deja")
		"deja":
			_yo.anda = move_toward(_yo.anda, 0.0, dt * 5.0)
			_agacharse((_hace - 0.5) / 1.7)
			if _hace > 1.35 and _yo.lleva != "":
				_yo.lleva = ""
				if _sonido:
					_sonido.suena("apoya", -11.0)
					_sonido.nota()
			if _hace > 3.0:
				_yo.mano = Vector2.INF
				_yo.mano_b = Vector2.INF
				_ir("baja")
		"baja":
			_andar(_yo, -PASO_GENTE * 0.9, dt)
			if _yo.position.x < 60.0 and _yo.position.x > -170.0: _gotear(dt)
			if _yo.position.x < -60.0 and not _otro.visible:
				_otro.visible = true
				if _sonido: _sonido.suena("salpica", -15.0, 0.9)
			if _yo.position.x < -200.0:
				_otro.position.x = maxf(_otro.position.x, -1130.0)
				_andar(_otro, PASO_PATAS * 0.9, dt)
			var d := absf(_otro.position.x - _yo.position.x)
			var u := smoothstep(330.0, 210.0, d)
			_yo.mano = Vector2(30, -52).lerp(Vector2(38 + 6.0 * sin(_t * 7.0), -142), u) if u > 0.0 else Vector2.INF
			_yo.modulate.a = 1.0 - smoothstep(-860.0, -1130.0, _yo.position.x)
			if _yo.modulate.a < 0.98: _burbujear(dt, _yo.position + Vector2(randf_range(-20, 20), randf_range(-150, 0)), 16.0 * (1.0 - _yo.modulate.a))
			if _yo.modulate.a <= 0.02: _acabar()

# ---------- lo que se ve ----------
func _ver(dt: float) -> void:
	var m := _papel.material as ShaderMaterial
	m.set_shader_parameter("fundido", tapa)
	m.set_shader_parameter("relacion", _escena.size.x / maxf(_escena.size.y, 1.0))
	if _paso in ["comer", "aguada"]: return
	var va := _yo.position + Vector2(90.0 * _yo.mira, -100.0)
	if _yo.position.x > 60.0 or irse and _paso != "baja": va = Vector2(lerpf(va.x, COSAS + 20.0, 0.7), -150.0)
	if _paso == "ojo": va = _yo.position + Vector2(40, -130)
	elif _paso in ["levanta", "foto", "mira", "deja"]: _zoom = lerpf(_zoom, 1.35, 1.0 - exp(-1.4 * dt))
	elif not _paso in ["ojo"]: _zoom = lerpf(_zoom, 1.0, 1.0 - exp(-1.2 * dt))
	_cam = _cam.lerp(va, 1.0 - exp(-(5.0 if _paso == "ojo" else 1.9) * dt)) if _t > 0.1 and _hace + _t > 0.2 else va
	_dibujo.position = _escena.size * 0.5 - _cam * _zoom
	_dibujo.scale = Vector2.ONE * _zoom
	_atras.position = _dibujo.position
	_atras.scale = _dibujo.scale
	var f := _fondo.material as ShaderMaterial
	f.set_shader_parameter("tam", _escena.size)
	f.set_shader_parameter("cam", _cam)
	f.set_shader_parameter("zoom", _zoom)
	f.set_shader_parameter("tono", Bicho.TONOS[_yo.tono % Bicho.TONOS.size()][0])
	# La aguada que se abre con cada cambio: una al salir las patas, otra al salir del agua.
	var x := _yo.position.x
	var uno := smoothstep(-1640.0, -1260.0, x) * (1.0 - smoothstep(-1160.0, -820.0, x))
	var dos := smoothstep(-260.0, -20.0, x) * (1.0 - smoothstep(60.0, 300.0, x)) if not irse else 0.0
	var donde := _yo.position + Vector2(0, -80)
	f.set_shader_parameter("mancha", Vector4(donde.x, donde.y, 330.0 * maxf(smoothstep(-1640.0, -1200.0, x) if uno > 0.0 else 0.0, smoothstep(-260.0, 20.0, x) if dos > 0.0 else 0.0), maxf(uno, dos) if not irse else 0.0))
	for i in range(_polvo.size() - 1, -1, -1):
		var q := _polvo[i]
		q[0] += q[1] * dt
		q[1] += Vector2(sin(_t * 4.0 + i) * 14.0, -26.0 if q[0].y > 0.0 else 620.0) * dt
		q[2] -= dt
		if q[2] <= 0.0 or q[0].y < 6.0 and q[1].y < 0.0 and q[4]: _polvo.remove_at(i)
	_dibujo.queue_redraw()
	_enseres.queue_redraw()

func _burbujear(dt: float, p: Vector2, cuantas: float) -> void:
	if p.y > 16.0 and randf() < cuantas * dt: _polvo.append([p, Vector2(randf_range(-12, 12), -40), 3.5, randf_range(2.0, 6.0), true])

func _gotear(dt: float) -> void:
	if randf() < 26.0 * dt: _polvo.append([_yo.position + Vector2(randf_range(-26, 30), randf_range(-110, -40)), Vector2(randf_range(-60, 60), randf_range(-60, 20)), 0.55, randf_range(1.6, 3.4), false])

func _cosas() -> void:
	# El muelle: postes, tablas y la linea de tinta, redibujada como todo lo demas.
	var k := int(_t * Bicho.REDIBUJA) % Bicho.VERSIONES
	for i in 5:
		var x := TABLAS.x + 40.0 + i * 205.0
		var pts := PackedVector2Array([Vector2(x - 9, TABLAS_Y + 8), Vector2(x + 9, TABLAS_Y + 8), Vector2(x + 8, 420), Vector2(x - 8, 420)])
		_dibujo.draw_colored_polygon(pts, Color(0.60, 0.50, 0.70))
		_dibujo.draw_polyline(Bicho._tiembla(PackedVector2Array([pts[3], pts[0], pts[1], pts[2]]), k + i, 1.6), Pantalla.TINTA, 2.6, true)
	for i in 26:
		var x := TABLAS.x + i * 34.0
		var r := PackedVector2Array([Vector2(x + 1, TABLAS_Y + 3), Vector2(x + 33, TABLAS_Y + 3 + sin(i * 2.0)), Vector2(x + 33, TABLAS_Y + 15), Vector2(x + 1, TABLAS_Y + 15 + cos(i * 3.0))])
		_dibujo.draw_colored_polygon(r, Color(0.86, 0.79, 0.88).lerp(Color(0.95, 0.84, 0.80), 0.5 + 0.5 * sin(i * 4.1)))
		r.append(r[0])
		_dibujo.draw_polyline(Bicho._tiembla(r, k + i, 1.3), Pantalla.TINTA, 2.2, true)
	for q in _polvo:
		var a := clampf(q[2] * 1.5, 0.0, 1.0)
		if q[4]:
			_dibujo.draw_circle(q[0], q[3], Color(0.97, 0.96, 0.98, 0.30 * a), true, -1.0, true)
			_dibujo.draw_arc(q[0], q[3], 0.4, TAU, 16, Color(Pantalla.TINTA, 0.55 * a), 1.3, true)
		else: _dibujo.draw_circle(q[0], q[3], Color(0.52, 0.56, 0.84, 0.9 * a), true, -1.0, true)

func _dejadas() -> void:
	if not (not _tiene if not irse else _yo.lleva == ""): return
	(_enseres.material as ShaderMaterial).set_shader_parameter("version", float(int(_t * Bicho.REDIBUJA / 2.0) % Bicho.VERSIONES))
	Bicho.walkman(_enseres, Vector2(COSAS + (50.0 if not irse else -50.0), TABLAS_Y - 11), 0.05)
	Bicho.camara(_enseres, Vector2(COSAS + (6.0 if not irse else -6.0), TABLAS_Y - 10), -0.04)

## Lo que crece en el fondo y en la arena: [x, lamina, celda, alto, color].
func _plantas() -> void:
	for i in 44:
		var x := -2300.0 + i * 57.0 + 26.0 * sin(i * 3.7)
		if x > 190.0: break
		var hondo := x < -90.0
		var q: Array = ([[_otra, Valle.CORAL, 130.0], [_una, Mundo.HELECHO, 150.0], [_otra, Valle.OLITAS, 88.0], [_una, Mundo.MATA, 120.0], [_otra, Valle.PENACHO, 140.0], [_una, Mundo.ROSETA, 74.0]] if hondo else [[_otra, Valle.LAVANDA, 78.0], [_una, Mundo.JUNCOS, 96.0], [_otra, Valle.MARGARITAS, 66.0]])[(i * 7 + i / 3) % (6 if hondo else 3)]
		var alto: float = q[2] * (0.75 + 0.45 * absf(sin(i * 1.9)))
		var celda: int = q[1]
		var c := Color.from_hsv(fposmod(0.62 + 0.42 * sin(i * 2.3), 1.0), 0.32, 0.93)
		c = c.lerp(Color(0.44, 0.38, 0.66), clampf(arena(x) / 640.0, 0.0, 0.62))
		_atras.draw_texture_rect_region(q[0], Rect2(x - alto * 0.5, arena(x) + 5.0 - alto, alto, alto), Rect2(celda % 4 * 512, celda / 4 * 512, 512, 512), c)

## La foto que dejo el de antes, con la fecha escrita abajo.
class Gastada extends Cuaderno.Polaroid:
	func _init(lado: float, con_fecha := true) -> void:
		super("", true, lado, Vuelta.foto(), Vuelta.fecha if con_fecha else " ")
		focus_mode = Control.FOCUS_NONE
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		(get_child(0) as TextureRect).material = Comer.material("gastada")
		get_child(1).visible = false # nadie la pego
