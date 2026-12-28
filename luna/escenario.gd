class_name Escenario
extends RefCounted
## El rio donde se come (comer.gd): un fondo de rocas, tallos que suben y una superficie con hojas flotando.
## Cada capa tiene su lugar en el rio y se corre segun lo lejos que esta: al subir, el fondo queda abajo.
## Todo se dibuja una sola vez; despues solo se mueve. Las medidas son para una pantalla de 720 de alto.

const ALTO := 1700.0 # cuanto se puede subir desde el fondo
const ANCHO := 3000.0 # cada capa se repite, dos copias alcanzan
const MARGEN := 250.0 # hasta donde se aleja del medio quien nada
# cuanto se corre, donde queda el suelo cuando se esta abajo, tamaño, bruma
const CAPAS := [[0.10, 0.66, 0.62, 0.76], [0.22, 0.75, 0.80, 0.55], [0.42, 0.87, 1.0, 0.30], [0.72, 1.0, 1.15, 0.06], [1.35, 1.17, 1.7, 0.80]]
const COLUMNAS := [[[420, 170, 330], [1300, 120, 240], [2250, 210, 300]], [[820, 130, 500], [1080, 80, 300], [2480, 160, 420]], [[250, 110, 700], [1720, 150, 480], [1930, 80, 260]], [[1250, 90, 170], [2700, 130, 230]], []]
const PIEDRA := [Color(0.60, 0.62, 0.88), Color(0.42, 0.66, 0.80), Color(0.72, 0.48, 0.70), Color(0.42, 0.36, 0.64)]
const VERDES := [Color(0.42, 0.68, 0.66), Color(0.56, 0.72, 0.54), Color(0.80, 0.56, 0.72), Color(0.86, 0.76, 0.50), Color(0.52, 0.56, 0.84), Color(0.88, 0.62, 0.60)]
const TINTA := Color(0.125, 0.105, 0.20)
const HOJAS := [[0.45, 0.30, 0.62], [0.80, 0.0, 1.0]] # las de la superficie: cuanto se corren, bruma, tamaño

var atras := Node2D.new()
var adelante := Node2D.new()
var vista := Vector2(0, -240.0) # donde esta la camara: y va de 0, el fondo, a -ALTO
var _copias: Array = [] # por capa, dos nodos
var _pintas: Array = [] # por capa, sus materiales
var _corrido: Array[float] = []
var _azar := RandomNumberGenerator.new()
var _una: Texture2D = load("res://luna/plantas.png")
var _otra: Texture2D = load("res://luna/plantas2.png")

func _init() -> void:
	_azar.seed = 1967
	for i in CAPAS.size(): _sumar(i, false)
	for i in HOJAS.size(): _sumar(i, true)

func _sumar(i: int, arriba: bool) -> void:
	var roca := Comer.material("roca")
	var tallo := Comer.material("roca")
	var planta := Comer.material("lamina")
	tallo.set_shader_parameter("vaiven", 0.0 if arriba else 14.0)
	var tallos := _que_tallos(i) if not arriba else _que_hojas(i)
	var plantas := _que_plantas(i) if not arriba else []
	var trazos := _hacer_hojas(tallos) if arriba else _hacer_tallos(tallos)
	var piedra: ArrayMesh = null if arriba or i == 4 else _hacer_roca(i)
	var par: Array[Node2D] = []
	for k in 2:
		var n := Node2D.new()
		(adelante if i == 4 and not arriba else atras).add_child(n)
		for q: Array in [[tallo, trazos], [planta, null], [roca, piedra]]:
			if arriba and q[0] != tallo or i == 4 and q[0] == roca: continue
			var h := Node2D.new()
			h.material = q[0]
			n.add_child(h)
			if q[0] == planta: h.draw.connect(_dibujar_plantas.bind(plantas).bind(h))
			else: h.draw.connect(func() -> void: h.draw_mesh(q[1], null))
		par.append(n)
	_copias.append(par)
	_pintas.append([roca, tallo, planta])
	_corrido.append(_azar.randf() * ANCHO)

# ---------- donde queda cada cosa ----------
## Mueve la camara; devuelve cuanto se movio de verdad: en el fondo y en la superficie se frena.
func mover(d: Vector2) -> Vector2:
	var y := clampf(vista.y + d.y, -ALTO, 0.0)
	var va := Vector2(d.x, y - vista.y)
	vista += va
	for i in _corrido.size(): _corrido[i] += d.x * _cuanto(i) / _escala(i)
	return va

var _crecido := 1.0
func _cuanto(i: int) -> float: return CAPAS[i][0] if i < CAPAS.size() else HOJAS[i - CAPAS.size()][0]
func _escala(i: int) -> float: return (CAPAS[i][2] if i < CAPAS.size() else HOJAS[i - CAPAS.size()][2]) * _crecido

## Cuanto se subio, de 0 a 1.
func subido() -> float: return -vista.y / ALTO
## A que alto de la pantalla (de 720) esta la superficie.
func techo() -> float: return 72.0 - (vista.y + ALTO)

## crecido: lo de alrededor se achica a medida que uno se agranda. agua: el color de lo que hay en el medio.
func ver(tam: Vector2, crecido: float, agua: Color, claro: float, ve: float) -> void:
	_crecido = crecido
	var e := tam.y / 720.0
	for i in _copias.size():
		var k := _escala(i) * e
		var y: float
		var niebla: Color = agua
		if i < CAPAS.size():
			y = CAPAS[i][1] * 720.0 - vista.y * _cuanto(i)
			niebla = Color(0.13, 0.12, 0.27) if i == 4 else agua
			niebla.a = CAPAS[i][3]
		else:
			y = 72.0 + 26.0 * (i - CAPAS.size() - 1) - (vista.y + ALTO) * _cuanto(i)
			niebla.a = HOJAS[i - CAPAS.size()][1]
		var x := tam.x * 0.5 - fposmod(_corrido[i] - tam.x * 0.5 / k, ANCHO) * k - tam.x * 0.5
		for c in 2:
			var n: Node2D = _copias[i][c]
			n.position = Vector2(x + c * ANCHO * k, y * e)
			n.scale = Vector2.ONE * k
			n.visible = ve > 0.01 and n.position.x < tam.x + 300.0 * k and n.position.x > -(ANCHO + 300.0) * k
			n.modulate = Color(0.74, 0.71, 0.90).lerp(Color.WHITE, claro)
		for m: ShaderMaterial in _pintas[i]:
			m.set_shader_parameter("bruma", niebla)
			m.set_shader_parameter("ve", ve)

# ---------- que hay ----------
## La linea de arriba de las rocas. Se repite justo cada ANCHO.
func alto_en(i: int, x: float) -> float:
	var w := TAU * x / ANCHO
	var h := 34.0 * sin(w * 2.0 + i * 1.9) + 22.0 * sin(w * 5.0 + i * 4.1) + 9.0 * sin(w * 13.0 + i) + 3.0 * sin(w * 37.0 + i * 2.0)
	if i == 4: return 0.0
	for q: Array in COLUMNAS[i]: # redondas arriba, torcidas, y mas anchas al pie
		var lejos := fposmod(x - q[0] + ANCHO * 0.5, ANCHO) - ANCHO * 0.5
		var d: float = absf(lejos + q[1] * 0.16 * sin(lejos * 0.021 + i)) / q[1]
		var bulto := pow(maxf(1.0 - pow(d / 0.86, 2.6), 0.0), 0.42) * (0.80 + 0.07 * sin(lejos * 0.055 + q[0]) - 0.16 * lejos / (q[1] as float))
		h += q[2] * (0.88 * bulto + 0.14 * (1.0 - smoothstep(0.35, 1.7, d)))
	return h

func _que_plantas(i: int) -> Array:
	var todas := [[[_una, 4], [_otra, 4], [_una, 2]], [[_otra, 5], [_otra, 4], [_una, 3], [_una, 2]], [[_una, 0], [_otra, 4], [_una, 2], [_otra, 12], [_una, 5], [_una, 1]], [[_una, 2], [_otra, 4], [_una, 3], [_una, 6], [_otra, 15], [_una, 13], [_otra, 5], [_otra, 10]], [[_una, 0], [_otra, 15], [_una, 13]]]
	var r := []
	var x := 30.0
	while x < ANCHO - 20.0:
		var q: Array = todas[i][_azar.randi() % todas[i].size()]
		var c: Color = VERDES[_azar.randi() % VERDES.size()]
		var varias := 1 + _azar.randi() % 3 # en matas de lo mismo, con lugar entre una y otra
		for j in varias:
			var a := _azar.randf_range(110.0, 215.0) * (1.0 if j == 0 else 0.7)
			var xx := fposmod(x + j * a * 0.42, ANCHO)
			r.append([q, xx, a, Color(c.r, c.g, clampf(c.b + _azar.randf_range(-0.05, 0.05), 0, 1)).lightened(_azar.randf() * 0.12), _azar.randf_range(-0.08, 0.08), _azar.randf() < 0.5, -alto_en(i, xx)])
		x += _azar.randf_range(120.0, 270.0) * (2.6 if i == 4 else 1.0)
	r.sort_custom(func(a: Array, b: Array) -> bool: return a[2] > b[2]) # lo chico, adelante
	return r

func _que_tallos(i: int) -> Array:
	var r := []
	for j in [5, 6, 5, 4, 2][i]:
		var x := fposmod((j + _azar.randf_range(0.15, 0.85)) * ANCHO / [5, 6, 5, 4, 2][i], ANCHO)
		for k in 1 + _azar.randi() % 3 if i < 4 else 1:
			var xx := fposmod(x + k * _azar.randf_range(26.0, 60.0), ANCHO)
			r.append([xx, -alto_en(i, xx), _azar.randf_range(0.45, 1.0) * [420.0, 640.0, 900.0, 1150.0, 900.0][i], VERDES[_azar.randi() % 5], _azar.randf() * TAU, _azar.randi() % 2])
	return r

func _que_hojas(i: int) -> Array:
	var r := []
	var x := 0.0
	while x < ANCHO - 150.0:
		x += _azar.randf_range(90.0, 330.0)
		r.append([x, _azar.randf_range(55.0, 120.0), VERDES[[0, 1, 2, 1, 0][_azar.randi() % 5]], _azar.randf_range(120.0, 520.0), _azar.randf() * TAU])
	return r

# ---------- dibujar, una vez ----------
## Todos los trazos de una capa en una sola malla: sueltos eran miles de dibujos por cuadro.
class Tinta:
	var v := PackedVector2Array()
	var co := PackedColorArray()
	var ind := PackedInt32Array()
	func linea(pts: PackedVector2Array, c: Color, ancho: float) -> void:
		if pts.size() < 2: return
		var cerrada := pts[0].is_equal_approx(pts[-1])
		var n := pts.size()
		var nada := Color(c, 0.0)
		for j in n:
			var a := pts[j - 1] if j > 0 else (pts[n - 2] if cerrada else pts[0])
			var b := pts[j + 1] if j < n - 1 else (pts[1] if cerrada else pts[-1])
			var u := (pts[j] - a).normalized()
			var w := (b - pts[j]).normalized()
			var lado := ((u + w).normalized() if (u + w).length() > 0.1 else w).orthogonal()
			var k := 1.0 / maxf(lado.dot((w if w != Vector2.ZERO else u).orthogonal()), 0.6)
			for q: Array in [[ancho * 0.5 + 0.6, nada], [maxf(ancho * 0.5 - 0.5, 0.05), c], [-maxf(ancho * 0.5 - 0.5, 0.05), c], [-ancho * 0.5 - 0.6, nada]]: # el borde se deshace en un pixel
				v.append(pts[j] + lado * k * (q[0] as float))
				co.append(q[1])
			if j == 0: continue
			for f in 3:
				var o := v.size() - 8 + f
				ind.append_array([o, o + 4, o + 1, o + 1, o + 4, o + 5])
	func relleno(pts: PackedVector2Array, c: Color) -> void:
		var o := v.size()
		for t in Geometry2D.triangulate_polygon(pts): ind.append(o + t)
		for q in pts:
			v.append(q)
			co.append(c)
	func malla() -> ArrayMesh:
		var a := []
		a.resize(Mesh.ARRAY_MAX)
		a[Mesh.ARRAY_VERTEX] = v
		a[Mesh.ARRAY_COLOR] = co
		a[Mesh.ARRAY_INDEX] = ind
		var m := ArrayMesh.new()
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
		return m

func _hacer_roca(i: int) -> ArrayMesh:
	var n := Tinta.new()
	var c: Color = PIEDRA[i]
	var linea := PackedVector2Array()
	var pasos := 600
	for j in pasos + 1:
		var x := ANCHO * j / pasos
		var y := -alto_en(i, x)
		linea.append(Vector2(x, y))
		for q: Array in [[y, c.lightened(0.22)], [y + 26.0, c], [maxf(y + 200.0, 60.0), c.darkened(0.22)], [1100.0, c.darkened(0.45)]]:
			n.v.append(Vector2(x, q[0]))
			n.co.append(q[1])
		if j == 0: continue
		for f in 3:
			var a := (j - 1) * 4 + f
			n.ind.append_array([a, a + 4, a + 1, a + 1, a + 4, a + 5])
	n.linea(linea, TINTA, 3.2)
	var otra := PackedVector2Array() # la segunda pasada de la pluma, que no cae justo
	for j in linea.size():
		var p := linea[j] + Vector2(2.0 * sin(j * 0.31), 2.4 * sin(j * 0.17 + i))
		if fposmod(j * 0.013 + i * 0.3, 1.0) < 0.62: otra.append(p)
		elif otra.size() > 1:
			n.linea(otra, TINTA, 1.3)
			otra = PackedVector2Array()
		else: otra.clear()
	for q: Array in COLUMNAS[i]: # las vetas
		for j in int(q[2] / 34.0):
			var y := -(q[2] as float) * 0.62 + j * 34.0 + 9.0 * sin(j * 5.0)
			var largo: float = q[1] * (0.22 + 0.34 * absf(sin(j * 2.3 + i)))
			var x: float = q[0] + (q[1] as float) * 0.30 * sin(j * 4.7)
			var veta := PackedVector2Array()
			for k in 9: veta.append(Vector2(clampf(x + (k / 8.0 - 0.5) * largo, q[0] - q[1] * 0.50, q[0] + q[1] * 0.50), y + 5.0 * sin(k * 0.7 + j)))
			n.linea(veta, Color(TINTA, 0.55), 1.4)
	return n.malla()

func _dibujar_plantas(n: Node2D, plantas: Array) -> void:
	for q: Array in plantas:
		var celda: int = q[0][1]
		var a: float = q[2]
		n.draw_set_transform(Vector2(q[1], q[6] + a * 0.05), q[4], Vector2(-1.0 if q[5] else 1.0, 1.0))
		n.draw_texture_rect_region(q[0][0], Rect2(-a * 0.5, -a, a, a), Rect2(celda % 4 * 512, celda / 4 * 512, 512, 512), q[3])

func _hacer_tallos(tallos: Array) -> ArrayMesh:
	var n := Tinta.new()
	for q: Array in tallos:
		var pts := PackedVector2Array()
		var largo: float = q[2]
		var m := int(largo / 22.0) + 2
		for j in m + 1:
			var u := float(j) / m
			pts.append(Vector2(q[0] + 30.0 * sin(u * largo * 0.006 + q[4]) * u - 0.0, q[1] + 14.0 - u * (largo + 14.0)))
		var c: Color = q[3]
		n.linea(pts, TINTA, 9.0)
		n.linea(pts, c.darkened(0.12), 5.4)
		for j in range(3, m, 3):
			var lado := 1.0 if (j / 3 + int(q[5])) % 2 else -1.0
			_hoja(n, pts[j], (-0.55 - 0.25 * sin(j * 1.7 + q[4])) * lado + (0.0 if lado > 0.0 else PI), 74.0 * (1.0 - 0.45 * j / m), c)
		_hoja(n, pts[m], -PI * 0.5 + 0.2 * sin(q[4]), 48.0, c.lightened(0.15))
		_hoja(n, pts[m], -PI * 0.5 + 0.75, 36.0, c)
		_hoja(n, pts[m], -PI * 0.5 - 0.70, 38.0, c)
	return n.malla()

func _hoja(n: Tinta, en: Vector2, giro: float, l: float, c: Color) -> void:
	var borde := PackedVector2Array()
	for j in 17:
		var u := j / 8.0 if j <= 8 else (16 - j) / 8.0
		var y := sin(pow(u, 0.75) * PI) * l * 0.17 * (1.0 if j <= 8 else -0.85)
		borde.append(en + Vector2(u * l, y + l * 0.12 * sin(u * 2.4)).rotated(giro))
	var adentro := borde.slice(0, 16)
	n.relleno(adentro, c)
	n.linea(borde, TINTA, 2.0)
	var nervio := PackedVector2Array()
	for j in 6: nervio.append(en + Vector2(j * 0.15 * l, l * 0.12 * sin(j * 0.15 * 2.4)).rotated(giro))
	n.linea(nervio, Color(TINTA, 0.6), 1.2)

## Las hojas redondas que flotan, vistas desde abajo, con el tallo colgando.
func _hacer_hojas(hojas: Array) -> ArrayMesh:
	var n := Tinta.new()
	for q: Array in hojas:
		var r: float = q[1]
		var c: Color = q[2]
		var cuelga := PackedVector2Array()
		for j in 25:
			var u := j / 24.0
			cuelga.append(Vector2(q[0] + 26.0 * sin(u * 4.0 + q[4]) * u, 8.0 + u * q[3]))
		n.linea(cuelga, TINTA, 5.0)
		n.linea(cuelga, c.darkened(0.15), 2.4)
		var borde := PackedVector2Array()
		for j in 33:
			var w := TAU * j / 32.0
			borde.append(Vector2(q[0] + cos(w) * r, sin(w) * r * (0.24 if sin(w) > 0.0 else 0.10) + 2.0 * sin(w * 5.0 + q[4])))
		n.relleno(borde.slice(0, 32), c.darkened(0.18))
		for j in range(1, 8): # las nervaduras de abajo
			var w := PI * j / 8.0
			n.linea(PackedVector2Array([Vector2(q[0], 6.0), Vector2(q[0] + cos(w) * r * 0.92, sin(w) * r * 0.21)]), Color(TINTA, 0.5), 1.2)
		n.linea(borde, TINTA, 2.4)
	return n.malla()
