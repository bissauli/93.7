class_name Bicho
extends Node2D
## Quien vive en el planeta. Es siempre la misma silueta de catorce puntos: celula, pez, pez con patas y persona son solo donde estan esos puntos.
## Mira a la derecha (mira = 1). De pez el origen es el medio del cuerpo; con patas, el suelo entre los pies.

enum { CELULA, PEZ, PATAS, GENTE }
const TINTA := Pantalla.TINTA
# Un color para cada uno que pasa: [cuerpo, sombra, panza]
const TONOS := [[Color(0.76, 0.68, 0.92), Color(0.57, 0.48, 0.79), Color(0.93, 0.88, 0.97)], [Color(0.98, 0.70, 0.52), Color(0.90, 0.49, 0.38), Color(1.0, 0.90, 0.78)],
	[Color(0.62, 0.86, 0.74), Color(0.36, 0.68, 0.60), Color(0.90, 0.97, 0.86)], [Color(0.97, 0.68, 0.76), Color(0.84, 0.44, 0.58), Color(1.0, 0.90, 0.90)],
	[Color(0.60, 0.80, 0.95), Color(0.36, 0.56, 0.82), Color(0.90, 0.95, 0.99)], [Color(0.86, 0.84, 0.60), Color(0.66, 0.62, 0.36), Color(0.97, 0.95, 0.82)]]
# Desde la punta del hocico, por arriba, hasta la cola y de vuelta por la panza.
const FORMAS := [[],
	[Vector2(60, 0), Vector2(51, -14), Vector2(33, -25), Vector2(8, -31), Vector2(-16, -26), Vector2(-38, -13), Vector2(-52, -5), Vector2(-82, -27), Vector2(-68, 0), Vector2(-82, 25), Vector2(-52, 6), Vector2(-22, 22), Vector2(14, 27), Vector2(44, 16)],
	[Vector2(70, -62), Vector2(60, -82), Vector2(38, -97), Vector2(10, -104), Vector2(-16, -98), Vector2(-36, -82), Vector2(-46, -66), Vector2(-74, -80), Vector2(-63, -60), Vector2(-72, -42), Vector2(-46, -50), Vector2(-20, -34), Vector2(16, -33), Vector2(44, -48)],
	[Vector2(60, -101), Vector2(74, -119), Vector2(46, -146), Vector2(9, -161), Vector2(-17, -146), Vector2(-24, -106), Vector2(-29, -76), Vector2(-41, -67), Vector2(-45, -58), Vector2(-39, -50), Vector2(-24, -43), Vector2(0, -39), Vector2(28, -60), Vector2(25, -98)]]
const APOYO := 0.60 # parte del paso en que un pie esta en el suelo
const VERSIONES := 5
const REDIBUJA := 10.0 # dibujos por segundo: animado a las apuradas
const HOJA := Color(0.972, 0.962, 0.945)
const LISO := 8 # puntos entre clave y clave
const TALON := -7.0
const PUNTA := 17.0

var forma := 0.0 # se mueve suave de CELULA a GENTE
var tono := 1
var mira := 1.0
var tiempo := 0.0
var fase := 0.0 # del paso; la mueve lo que se avanza
var anda := 0.0 # 0 = quieto, 1 = caminando
var nada := 1.0 # cuanto colea
var agacha := 0.0
var mano := Vector2.INF # donde va la mano de adelante, en su lugar propio; INF = la que toque
var mano_b := Vector2.INF
var lleva := "" # "camara", "walkman", "todo" o nada
var parpadea := 0.0
var abre := 0.0 # la boca, para morder
var suelo := Callable() # x del mundo -> y del mundo; sin nada, es plano
var tam := 1.0 # el tamaño de la celula
var clavado := true # el dibujo se queda en su lugar hasta el que sigue, asi lo que pisa no patina
var _hoja := Node2D.new() # donde se dibuja
var _dib := -1 # cual de los dibujos va
var _alli := Vector2.ZERO # donde estaba al dibujarlo

func _init() -> void:
	_hoja.material = Comer.material("mano")
	_hoja.draw.connect(_dibujar)
	add_child(_hoja)

static func largo_del_paso(f: float) -> float: return lerpf(44.0, 66.0, clampf(f - PATAS, 0.0, 1.0))

## Avanza esa distancia caminando: el paso sale de lo que se camino, asi el pie apoyado queda donde piso.
func caminar(dx: float) -> void:
	position.x += dx
	fase = fposmod(fase + absf(dx) / scale.x * APOYO / largo_del_paso(forma), 1.0)
	if absf(dx) > 0.001: mira = signf(dx)

func _process(dt: float) -> void:
	tiempo += dt
	parpadea -= dt
	if parpadea < -0.13: parpadea = 1.8 + fposmod(tiempo * 7.31, 3.0)
	poner()

## Un dibujo nuevo, si ya toca; si no, sigue el de antes donde estaba.
func poner(ya := false) -> void:
	var k := int(tiempo * REDIBUJA)
	if k != _dib or ya:
		_dib = k
		_alli = position
		(_hoja.material as ShaderMaterial).set_shader_parameter("version", float((k / 2 + tono) % VERSIONES)) # el color cambia la mitad de las veces
		_hoja.queue_redraw()
	_hoja.position = ((_alli - position) / scale).rotated(-rotation) if clavado else Vector2.ZERO

# ---------- la silueta ----------
func _claves(k: int) -> Array:
	if k > 0: return FORMAS[k]
	var r := []
	for i in 14:
		var g := -TAU * i / 14.0
		r.append(Vector2(cos(g) * 42.0, sin(g) * 33.0) * (1.0 + 0.045 * sin(g * 3.0 + tiempo * 1.7) + 0.03 * sin(g * 2.0 - tiempo * 1.1)) * tam)
	return r

func silueta() -> PackedVector2Array:
	var k := clampi(int(forma), 0, 2)
	var u := smoothstep(0.0, 1.0, forma - k)
	var a := _claves(k)
	var b := _claves(k + 1)
	var c := PackedVector2Array()
	var agua := (1.0 - clampf(forma - PEZ, 0.0, 1.0)) * clampf(forma, 0.0, 1.0) * nada
	for i in 14:
		var p: Vector2 = (a[i] as Vector2).lerp(b[i], u)
		var atras := clampf((40.0 - p.x) / 122.0, 0.0, 1.0)
		p.y += sin(tiempo * 7.0 - atras * 3.4) * 13.0 * atras * atras * agua
		if abre > 0.0 and i in [0, 1, 13]: p += [Vector2(-34, 2), Vector2(3, -9), Vector2(1, 10)][[0, 1, 13].find(i)] * abre * tam
		if forma > PEZ: # el cuerpo sube y baja con el paso, y la cola se demora
			p.y += _sube() + (sin(fase * TAU * 2.0 + 1.0) * 2.5 * anda if i in [7, 8, 9] else 0.0)
			p = _doblar(p)
		c.append(p)
	var r := PackedVector2Array()
	for i in 14: # una curva que pasa por todos
		var p0 := c[(i + 13) % 14]
		var p1 := c[i]
		var p2 := c[(i + 1) % 14]
		var p3 := c[(i + 2) % 14]
		for j in LISO: r.append(p1.cubic_interpolate(p2, p0, p3, j / float(LISO)))
	return r

func _sube() -> float: # lo mas bajo, con los dos pies en el suelo
	return -2.6 * anda * (0.5 - 0.5 * cos((fase - APOYO * 0.5) * TAU * 2.0 + PI)) + agacha * 26.0 + 1.1 * sin(tiempo * 2.0) * (1.0 - anda)

## Agacharse: la cintura se queda y lo de arriba se inclina para adelante.
func _doblar(p: Vector2) -> Vector2:
	var eje := Vector2(0, -50 + _sube())
	return eje + (p - eje).rotated(0.75 * agacha * smoothstep(-40.0, -110.0, p.y - eje.y - 50.0) + 0.03 * anda)

## Squigglevision: la misma linea dibujada VERSIONES veces a pulso, que se turnan en bucle. Solo tiembla el trazo; el color queda quieto.
static func _tiembla(p: PackedVector2Array, k: int, cuanto := 1.7, puntas := true) -> PackedVector2Array:
	var r := PackedVector2Array()
	var s := k * 2.399
	for i in p.size():
		var q := p[i]
		var d := Vector2(sin(q.y * 0.060 + q.x * 0.021 + s) + 0.55 * sin(q.y * 0.17 - s * 1.7), cos(q.x * 0.055 - q.y * 0.018 - s * 1.3) + 0.55 * sin(q.x * 0.16 + s * 2.1)) * cuanto * 0.8
		if not puntas: d *= sin(PI * i / maxf(p.size() - 1, 1.0))
		r.append(p[i] + d)
	return r

## Una linea de tinta que engorda y afina, como hecha a pulso.
func _tinta(p: PackedVector2Array, ancho: float, cerrada := false, c := TINTA) -> void:
	var n := p.size()
	if n < 2: return
	var tira := PackedVector2Array()
	var otra := PackedVector2Array()
	for i in n:
		var v := p[(i + 1) % n if cerrada else mini(i + 1, n - 1)] - p[(i - 1 + n) % n if cerrada else maxi(i - 1, 0)]
		var q := v.normalized().orthogonal() * ancho * 0.5 * (0.78 + 0.30 * sin(i * 0.31 + 0.8) + (0.0 if cerrada else -0.35 * absf(2.0 * i / (n - 1) - 1.0)))
		tira.append(p[i] + q)
		otra.append(p[i] - q)
	for i in n if cerrada else n - 1:
		var j := (i + 1) % n
		_hoja.draw_primitive(PackedVector2Array([tira[i], tira[j], otra[j], otra[i]]), PackedColorArray([c, c, c, c]), PackedVector2Array())
	for q: PackedVector2Array in [tira, otra]: # el borde, suave
		if cerrada: q.append(q[0])
		_hoja.draw_polyline(q, c, 0.9, true)

# ---------- patas y brazos ----------
## Donde esta el tobillo y cuanto gira el pie. uno = 0 o 0.5. El talon llega primero, la punta se va ultima.
func pie(uno: float) -> Array:
	var s := largo_del_paso(forma)
	var f := fposmod(fase + uno, 1.0)
	var g := 0.0
	var p := Vector2.ZERO
	if f < APOYO:
		var u := f / APOYO
		p.x = s * (0.5 - u) # para atras a la misma velocidad con que avanza el cuerpo
		if u < 0.22: # apoya el talon y baja la punta
			g = -0.42 * (1.0 - u / 0.22)
			p += Vector2(TALON, 0) - Vector2(TALON, 0).rotated(g)
		elif u > 0.62: # despega el talon y empuja con la punta
			g = 0.72 * pow((u - 0.62) / 0.38, 1.4)
			p += Vector2(PUNTA, 0) - Vector2(PUNTA, 0).rotated(g)
	else:
		var u := (f - APOYO) / (1.0 - APOYO)
		var de := Vector2(-s * 0.5, 0) + Vector2(PUNTA, 0) - Vector2(PUNTA, 0).rotated(0.72)
		var a := Vector2(s * 0.5, 0) + Vector2(TALON, 0) - Vector2(TALON, 0).rotated(-0.42)
		p = de.lerp(a, smoothstep(0.0, 1.0, u)) + Vector2(0, -15.0 * sin(PI * pow(u, 0.8)))
		g = lerpf(0.72, -0.42, smoothstep(0.05, 0.85, u))
	var quieto := Vector2(9.0 if uno == 0.0 else -9.0, 0)
	return [quieto.lerp(p, anda), g * anda]

func _codo(a: Vector2, b: Vector2, l1: float, l2: float, lado: float) -> Vector2:
	var d := b - a
	var l := clampf(d.length(), 0.01, l1 + l2 - 0.01)
	var h := (l1 * l1 - l2 * l2 + l * l) / (2.0 * l)
	return a + d.normalized() * h + d.normalized().orthogonal() * lado * sqrt(maxf(l1 * l1 - h * h, 0.0))

func _miembro(pts: PackedVector2Array, ancho: float, relleno: Color) -> void:
	var curva := PackedVector2Array()
	for i in 15:
		var t := i / 14.0
		curva.append(pts[0].lerp(pts[1], t).lerp(pts[1].lerp(pts[2], t), t).lerp(pts[1], 0.55 * (1.0 - absf(2.0 * t - 1.0))))
	_hoja.draw_polyline(_tiembla(curva, _pulso(), 1.5, false), TINTA, ancho + 5.0, true)
	_hoja.draw_circle(curva[-1], ancho * 0.5 + 2.4, TINTA, true, -1.0, true)
	_hoja.draw_polyline(curva, HOJA, ancho, true)
	var agua := PackedVector2Array()
	for p in curva: agua.append(p + Vector2(-1.2, 0.8))
	_hoja.draw_polyline(agua, relleno, ancho * 0.86, true)
	_hoja.draw_circle(curva[0], ancho * 0.5, relleno, true, -1.0, true)

func _pata(uno: float, relleno: Color, a: float) -> void:
	var q := pie(uno)
	var p: Vector2 = q[0]
	var giro: float = q[1]
	if suelo.is_valid(): # cada pie sigue el terreno donde pisa
		var y0: float = suelo.call(position.x)
		var y1: float = suelo.call(position.x + p.x * mira * scale.x)
		var y2: float = suelo.call(position.x + (p.x + 8.0) * mira * scale.x)
		p.y += (y1 - y0) / scale.y
		giro += atan2((y2 - y1) / scale.y, 8.0) * (1.0 if p.y > -4.0 else 0.5)
	var alta := lerpf(14.0, -44.0, clampf(forma - PEZ, 0.0, 1.0)) - 6.0 * clampf(forma - PATAS, 0.0, 1.0) # salen de la panza
	p.y = lerpf(alta + 8.0, p.y - 5.0, a)
	p.x *= a
	var cadera := Vector2(5.0 if uno == 0.0 else -5.0, alta + _sube())
	var media := lerpf(24.0, 27.0, clampf(forma - PATAS, 0.0, 1.0)) * maxf(a, 0.2)
	_miembro(PackedVector2Array([cadera, _codo(cadera, p, media, media, 1.0), p + Vector2(0, -3) * a]), 10.0 * a, relleno)
	var zapato := PackedVector2Array()
	for v: Vector2 in [Vector2(TALON, 4), Vector2(-8, -2), Vector2(-3, -7), Vector2(5, -7), Vector2(14, -3), Vector2(PUNTA, 2), Vector2(14, 5), Vector2(4, 5)]: zapato.append(p + Vector2(0, 5) * a + (v - Vector2(0, 5)).rotated(giro) * a)
	_hoja.draw_colored_polygon(zapato, relleno)
	var trazo := _tiembla(zapato, _pulso() + int(uno * 4.0), 1.1)
	for i in [0, 5, 6, 7]: trazo[i] = zapato[i] # la suela no: lo que pisa queda quieto
	_tinta(trazo, 2.6, true)

func _brazo(uno: float, relleno: Color, a: float, va: Vector2) -> void:
	var hombro := _doblar(Vector2(9.0 if uno == 0.0 else -2.0, -96 + _sube()))
	# Con la pierna contraria: la de adelante va con el brazo de atras.
	var g := cos((fase + uno + 0.5) * TAU) * 0.62 * anda + 0.06 * sin(tiempo * 1.6 + uno * 5.0)
	var m := hombro + Vector2(0, 47).rotated(-g) + Vector2(5.0 * maxf(sin(-g), 0.0), 0)
	if va != Vector2.INF: m = va
	m = hombro.lerp(m, a)
	var l := 26.0 * a
	if hombro.distance_to(m) > l * 2.0: l = hombro.distance_to(m) * 0.505
	var codo := _codo(hombro, m, l, l, -1.0)
	_miembro(PackedVector2Array([hombro, codo, m]), 7.0 * a, relleno)
	var d := (m - codo).normalized()
	for k in 3: # tres dedos
		var w := d.rotated((k - 1) * 0.62)
		_hoja.draw_line(m, m + w * 9.0 * a, TINTA, 8.0 * a, true)
		_hoja.draw_circle(m + w * 9.0 * a, 4.0 * a, TINTA, true, -1.0, true)
	for k in 3:
		var w := d.rotated((k - 1) * 0.62)
		_hoja.draw_line(m - d * 3.0, m + w * 8.6 * a, relleno, 3.6 * a, true)
		_hoja.draw_circle(m + w * 8.6 * a, 1.8 * a, relleno, true, -1.0, true)

func _pulso() -> int: return (_dib + tono) % VERSIONES

# ---------- el dibujo ----------
func _dibujar() -> void:
	_hoja.draw_set_transform(Vector2.ZERO, 0.0, Vector2(mira, 1.0))
	var c: Array = TONOS[tono % TONOS.size()]
	var s := silueta()
	var patas := clampf((forma - 1.35) / 0.6, 0.0, 1.0)
	var brazos := clampf((forma - 2.3) / 0.6, 0.0, 1.0)
	var lejos: Color = (c[0] as Color).lerp(c[1], 0.55)
	if brazos > 0.12:
		_brazo(0.5, lejos, brazos, mano_b)
	if patas > 0.02: _pata(0.5, lejos, patas)
	if forma < 0.6: _pelitos(s)
	_aleta(s, c)
	_aguada(s, c)
	_adentro(s, c)
	_contorno(s)
	if patas > 0.02:
		_pata(0.0, c[0], patas)
		_tapar(c[0], patas)
	_cara(c)
	if brazos > 0.12:
		if lleva == "walkman" or lleva == "todo": _walkman(_doblar(Vector2(-7, -60 + _sube()))) # colgado de la cintura
		if lleva == "camara" or lleva == "todo": _camara(mano if mano != Vector2.INF else Vector2(30, -50))
		_brazo(0.0, c[0], brazos, mano)

func _tapar(c: Color, a: float) -> void: # la cadera, sin linea en el medio
	_hoja.draw_circle(Vector2(5, lerpf(14.0, -44.0, clampf(forma - PEZ, 0.0, 1.0)) - 6.0 * clampf(forma - PATAS, 0.0, 1.0) + _sube()), 6.4 * a, c, true, -1.0, true)

## El contorno, en cinco trazos apurados que arrancan antes y se pasan; alguno se repasa.
func _contorno(s: PackedVector2Array) -> void:
	var k := _pulso()
	var n := s.size()
	for i in 5:
		var de := int(n * (i / 5.0) + 5.0 * sin(k * 2.1 + i * 3.0)) - 2
		var cuantos := n / 5 + 5 + (k + i) % 4
		var tramo := PackedVector2Array()
		for j in cuantos: tramo.append(s[posmod(de + j, n)])
		var suelta := (tramo[-1] - tramo[-3]).normalized() # sigue de largo
		tramo.append(tramo[-1] + suelta * (3.0 + (k * 3 + i * 5) % 6))
		_tinta(_tiembla(tramo, k + i * 7, 1.5), 3.2 + 1.0 * sin(i * 2.7 + k))
		if (i + k) % 5 < 2: _tinta(_tiembla(tramo, k + i * 3 + 2, 2.9), 1.7, false, Color(TINTA, 0.75))

## Papel, y arriba el color, que no coincide con la linea: corrido, mas chico de un lado, y con el pigmento en la orilla.
func _aguada(s: PackedVector2Array, c: Array) -> void:
	_hoja.draw_colored_polygon(s, HOJA)
	var k: int = (_dib / 2 + tono) % VERSIONES
	var medio := Vector2.ZERO
	for p in s: medio += p / s.size()
	var corre := Vector2(-3.5, 2.5) + Vector2(sin(k * 2.4), cos(k * 1.7)) * 1.8
	var agua := PackedVector2Array()
	for p in _tiembla(s, k * 3 + 1, 3.0): agua.append(medio + (p - medio) * 0.985 + corre)
	if Geometry2D.triangulate_polygon(agua).is_empty(): agua = s
	_hoja.draw_colored_polygon(agua, c[0])
	_sombra(agua, c)
	agua.append(agua[0])
	_hoja.draw_polyline(agua, Color(c[1], 0.50), 2.6, true)

## La acuarela junta color de un lado: la silueta menos ella misma corrida.
func _sombra(s: PackedVector2Array, c: Array) -> void:
	var corrida := PackedVector2Array()
	for p in s: corrida.append(p + Vector2(9, -8))
	for q in Geometry2D.clip_polygons(s, corrida):
		if q.size() > 3 and not Geometry2D.triangulate_polygon(q).is_empty(): _hoja.draw_colored_polygon(q, Color(c[1], 0.55))
	var luz := PackedVector2Array()
	for p in s: luz.append(p + Vector2(-7, 9))
	for q in Geometry2D.clip_polygons(s, luz):
		if q.size() > 3 and not Geometry2D.triangulate_polygon(q).is_empty(): _hoja.draw_colored_polygon(q, Color(c[2], 0.60))

## La aleta del lomo se vuelve cresta: es lo unico de pez que le queda.
func _aleta(s: PackedVector2Array, c: Array) -> void:
	var a := clampf(forma - 0.35, 0.0, 0.65) / 0.65
	if a <= 0.0: return
	var chica := lerpf(1.0, 0.72, clampf(forma - PATAS, 0.0, 1.0))
	var base := [s[2 * LISO + 3], s[3 * LISO], s[3 * LISO + 5], s[4 * LISO + (3 if forma < 2.0 else 1)]]
	var medio: Vector2 = ((base[0] as Vector2) + base[3]) * 0.5
	var fuera: Vector2 = ((base[3] as Vector2) - base[0]).orthogonal().normalized()
	if fuera.y > 0.3: fuera = -fuera
	var pts := PackedVector2Array([base[0]])
	var rayos := []
	for i in 21: # cuatro lomos redondos que caen para atras
		var u := i / 20.0
		var alto := (9.0 + 23.0 * pow(sin(PI * lerpf(0.12, 0.90, u)), 0.8) * (0.80 + 0.20 * absf(sin(u * PI * 4.0))) * (1.0 + 0.08 * sin(tiempo * 5.0 - u * 5.0))) * a * chica
		var p := (base[0] as Vector2).lerp(base[3], u) + fuera * alto + Vector2(-13.0 * u - 5.0, 3.0 * u) * a * chica
		pts.append(p)
		if i in [5, 10, 15]: rayos.append(PackedVector2Array([(base[0] as Vector2).lerp(base[3], u * 0.8 + 0.1) + fuera * 6.0, p]))
	pts.append(base[3])
	pts.append(medio - fuera * 10.0)
	if Geometry2D.triangulate_polygon(pts).is_empty(): return
	_hoja.draw_colored_polygon(pts, c[1])
	pts.remove_at(pts.size() - 1)
	for q: PackedVector2Array in rayos: _hoja.draw_line(q[0], q[1], Color(TINTA, 0.6), 1.8, true)
	_tinta(_tiembla(pts, _pulso() + 1, 1.5, false), 2.8)

func _pelitos(s: PackedVector2Array) -> void: # la celula se mueve con esto
	var a := 1.0 - forma / 0.6
	for i in range(0, s.size(), 5):
		var fuera := s[i].normalized()
		var g := fuera.rotated(0.55 * sin(tiempo * 9.0 - i * 0.5))
		_hoja.draw_polyline(PackedVector2Array([s[i], s[i] + fuera * 6.0 * a * tam, s[i] + (fuera * 5.0 + g * 8.0) * a * tam]), Color(TINTA, a), 2.0, true)

## Lo que se ve por adentro: el nucleo de la celula es despues el ojo; las rayas del pez le quedan en la panza.
func _adentro(s: PackedVector2Array, c: Array) -> void:
	var a := clampf(1.0 - forma * 1.4, 0.0, 1.0)
	if a > 0.0:
		for q: Array in [[Vector2(-16, 9), 5.0], [Vector2(-22, -8), 3.4], [Vector2(-3, 16), 3.0], [Vector2(19, 12), 3.6], [Vector2(-8, -17), 2.6]]:
			var p: Vector2 = (q[0] + Vector2(sin(tiempo * 0.9 + q[1]), cos(tiempo * 0.7 + q[1] * 2.0)) * 2.5) * tam
			_hoja.draw_circle(p, q[1] * tam, Color(c[1], 0.8 * a), true, -1.0, true)
			_hoja.draw_arc(p, q[1] * tam, 0.3, TAU, 16, Color(TINTA, 0.8 * a), 1.4, true)
	var r := clampf(forma - 0.4, 0.0, 0.6) / 0.6
	if r <= 0.0: return
	for i in 3:
		var arriba := s[(5 * LISO + 1 + i * 5) if forma < 1.5 else (4 * LISO + 6 + i * 5)]
		var hacia := (Vector2(0, -2 if forma < 1.5 else -70) - arriba) * (0.42 - 0.05 * i)
		var p := PackedVector2Array()
		for j in 6: p.append(arriba + hacia * (j / 5.0) + hacia.orthogonal() * 0.18 * sin(j / 5.0 * PI))
		_tinta(_tiembla(p, _pulso() + i, 1.2), 2.4, false, Color(TINTA, 0.75 * r))

func _cara(c: Array) -> void:
	var u := clampf(forma, 0.0, 1.0)
	var ojo := Vector2(6, -4) * tam
	ojo = ojo.lerp(Vector2(35, -7), u)
	if forma > PEZ: ojo = Vector2(35, -7).lerp(Vector2(38, -76), clampf(forma - 1.0, 0.0, 1.0)).lerp(Vector2(28, -131), clampf(forma - 2.0, 0.0, 1.0))
	if forma > PEZ: ojo = _doblar(ojo + Vector2(0, _sube()))
	if forma < 1.0:
		var r := lerpf(13.0 * tam, 8.0, u)
		_hoja.draw_circle(ojo, r, Color(c[2]), true, -1.0, true)
		_hoja.draw_arc(ojo, r, 0.4, TAU + 0.2, 24, TINTA, 2.2, true)
	else: # con patas ya mira distinto: dos ojos juntos, sin blanco
		pass
	ojo += Vector2(sin(_pulso() * 2.4), cos(_pulso() * 3.9)) * 0.7
	if parpadea > 0.0 or forma < 0.5:
		_hoja.draw_circle(ojo + Vector2(1.5, 0.5), lerpf(5.0 * tam, 4.0, u), TINTA, true, -1.0, true)
		if forma > 1.5: _hoja.draw_circle(ojo + Vector2(13.0, 1.5), 3.4, TINTA, true, -1.0, true)
	else:
		_hoja.draw_line(ojo + Vector2(-4, 1), ojo + Vector2(6, 1), TINTA, 2.6, true)
		if forma > 1.5: _hoja.draw_line(ojo + Vector2(9, 2.5), ojo + Vector2(17, 2.5), TINTA, 2.4, true)
	# La boca: una linea que sale de abajo del hocico.
	var b := clampf(forma - 0.5, 0.0, 0.5) * 2.0
	if b > 0.0:
		var de := Vector2(50, 9)
		if forma > PEZ: de = Vector2(50, 9).lerp(Vector2(52, -55), clampf(forma - 1.0, 0.0, 1.0)).lerp(Vector2(46, -106), clampf(forma - 2.0, 0.0, 1.0))
		var linea := PackedVector2Array()
		for j in 7:
			var t := j / 6.0
			var p := de + Vector2(-25.0 * t, 5.0 * sin(PI * t) - 5.0 * t * t)
			linea.append(_doblar(p + Vector2(0, _sube())) if forma > PEZ else p)
		_tinta(_tiembla(linea, _pulso() + 2, 1.2), 2.8, false, Color(TINTA, b))
	if forma > 1.6: # el cachete
		_hoja.draw_circle(_doblar(Vector2(36, -62).lerp(Vector2(10, -117), clampf(forma - 2.0, 0.0, 1.0)) + Vector2(0, _sube())), 6.5, Color(c[1], 0.55), true, -1.0, true)

# ---------- lo que se encuentra en la orilla ----------
func _camara(p: Vector2) -> void: camara(_hoja, p + Vector2(4, 2), 0.0, mira)
func _walkman(p: Vector2) -> void: walkman(_hoja, p, 0.12, mira)

## La instantanea y el Walkman (x para adelante), apoyados en p.y + 11. Los dibuja enseres.gd con los modelos del valle.
static func camara(n: CanvasItem, p: Vector2, giro := 0.0, mira_ := 1.0) -> void:
	Enseres.dibujar(n, "camara", p + Vector2(0, -12), 64.0, giro, mira_)

static func walkman(n: CanvasItem, p: Vector2, giro := 0.0, mira_ := 1.0) -> void:
	Enseres.dibujar(n, "walkman", p + Vector2(0, -6), 42.0, giro, mira_)
