class_name Mundo
extends Node3D
## El cielo, el muelle y lo demas que sostiene al valle; el suelo, el agua y el relieve los pone valle.gd.

const MUELLE := Rect2(-1.1, -2.4, 2.2, 5.4) # x, z, ancho, largo
const MUELLE_ALTO := 0.62
const LUNA_ALTURA := 0.28 # radianes sobre el horizonte
const LUNA_LADO := 0.03
const ARBOL := Vector2(5.2, 5.6) # x, z

# Celdas de plantas.png, en el orden en que las dibuja arte.py
enum { MATA, FAROLES, HELECHO, PARAGUAS, JUNCOS, ESCAMAS, ROSETA, CAMPANAS, SEMILLA, SEMILLA_B, HOJAS, FLORES, SOPLO, PERLA, RAYITAS }

static var _cosas := {} # color -> material: el mismo tono se comparte
static var _luz_de_ahora := {} # lo que se crea en pausa nace con la hora que es
static var _cajas := {} # medidas -> caja ya hecha
static var papel: Texture2D
static var plantas: Texture2D
static var radio := 0.0 # del planetita de Explorar; 0 = el mundo es plano

var _hora := Vector2(-1, -1)
var luna_dir := Vector3(sin(LUNA_LADO) * cos(LUNA_ALTURA), sin(LUNA_ALTURA), -cos(LUNA_LADO) * cos(LUNA_ALTURA))
var materiales: Array[ShaderMaterial] = []
var cupula: MeshInstance3D
var luz: DirectionalLight3D
var env := Environment.new()
var arbol: Arbol
var _ruido := FastNoiseLite.new()

func _init() -> void:
	_cosas.clear()
	_cajas.clear()
	papel = load("res://luna/papel.png")
	plantas = load("res://luna/plantas.png")
	_ruido.seed = 7
	_ruido.frequency = 0.12

func _ready() -> void:
	get_viewport().msaa_3d = Viewport.MSAA_2X if OS.has_feature("web") else Viewport.MSAA_4X
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.955, 0.955, 0.94)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.fog_enabled = true # solo para los personajes; el resto se aclara en su shader
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	luz = DirectionalLight3D.new()
	add_child(luz)
	luz.look_at_from_position(luna_dir + Vector3(0, 0.25, 0), Vector3.ZERO)
	var esfera := SphereMesh.new()
	esfera.radius = 150
	esfera.height = 300
	cupula = _malla(esfera, material("cupula"), Vector3.ZERO)
	cupula.extra_cull_margin = 16000
	_agua(material("agua"))
	_suelo(material("suelo_valle"))
	var hoja := material("pasto")
	_pasto(hoja)
	_otra_orilla(hoja)
	_muelle()
	_rulos()
	_en_el_aire()
	arbol = Arbol.new()
	arbol.position = Vector3(ARBOL.x, altura(ARBOL.x, ARBOL.y) - 0.05, ARBOL.y)
	add_child(arbol)

## Un material que sigue la hora, la bruma y el viento.
func material(nombre: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://luna/%s.gdshader" % nombre)
	m.set_shader_parameter("papel", papel)
	m.set_shader_parameter("plantas", plantas)
	m.set_shader_parameter("luna_dir", luna_dir)
	materiales.append(m)
	return m

func _malla(malla: Mesh, m: Material, p: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = malla
	mi.material_override = m
	mi.position = p
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi

static func cosa(c: Color, nombre := "objeto", extra := {}) -> ShaderMaterial:
	var clave := [c, nombre, extra]
	if _cosas.has(clave):
		return _cosas[clave]
	var m := ShaderMaterial.new()
	m.shader = load("res://luna/%s.gdshader" % nombre)
	m.set_shader_parameter("papel", papel)
	m.set_shader_parameter("tono", Color(c, 1.0))
	for k: String in extra:
		m.set_shader_parameter(k, extra[k])
	var t := ShaderMaterial.new()
	t.shader = load("res://luna/tinta.gdshader")
	t.set_shader_parameter("papel", papel)
	m.next_pass = t
	for k: String in _luz_de_ahora:
		for x: ShaderMaterial in [m, t]: x.set_shader_parameter(k, _luz_de_ahora[k])
	_cosas[clave] = m
	return m

## Donde se ve algo del mapa cuando el suelo se curva. Igual que curvar() en planeta.gdshaderinc.
static func doblar(p: Vector3, ojo: Vector3) -> Vector3:
	var d := Vector2(p.x - ojo.x, p.z - ojo.z)
	var l := d.length()
	if radio <= 0.0 or l < 0.0001: return p
	var a := minf(l / radio, 3.0)
	var r := radio + p.y - ojo.y
	d *= r * sin(a) / l
	return Vector3(ojo.x + d.x, ojo.y + r * cos(a) - radio, ojo.z + d.y)

## Lo contrario: que punto del mapa plano se ve en ese lugar.
static func enderezar(p: Vector3, ojo: Vector3) -> Vector3:
	var d := Vector2(p.x - ojo.x, p.z - ojo.z)
	var l := d.length()
	if radio <= 0.0 or l < 0.0001: return p
	var y := p.y - ojo.y + radio
	d *= atan2(l, y) * radio / l
	return Vector3(ojo.x + d.x, ojo.y + Vector2(l, y).length() - radio, ojo.z + d.y)

func poner(nombre: String, valor: Variant) -> void:
	if _es_nuevo(nombre, valor, materiales.size()):
		for m in materiales: _dar(m, nombre, valor)

## Lo mismo para las cosas sueltas y su linea de tinta.
func poner_cosas(nombre: String, valor: Variant) -> void:
	_luz_de_ahora[nombre] = valor
	if not _es_nuevo("cosas " + nombre, valor, _cosas.size()): return
	for m: ShaderMaterial in _cosas.values():
		_dar(m, nombre, valor)
		if m.next_pass: _dar(m.next_pass, nombre, valor)

# La luz cambia de a poquito: avisarle a cada material en cada cuadro costaba mas que dibujar. Se avisa cuando la diferencia
# con lo ultimo que se dijo podria verse (la mitad de la mitad de un paso de color de la pantalla), y solo a quien la usa.
const SE_NOTA := 0.0008
var _dichos := {} # nombre -> [valor, cuantos lo escucharon]
static var _usos := {} # shader -> los nombres que tiene

func _es_nuevo(nombre: String, valor: Variant, cuantos: int) -> bool:
	var q: Array = _dichos.get(nombre, [])
	if q.size() and q[1] == cuantos and _parecido(q[0], valor): return false
	_dichos[nombre] = [valor, cuantos]
	return true

static func _parecido(a: Variant, b: Variant) -> bool:
	if typeof(a) != typeof(b): return false
	if a is float: return absf(a - b) < SE_NOTA and (a == b or b != 0.0 and b != 1.0) # a los extremos se llega justo
	if a is Color: return maxf(maxf(absf(a.r - b.r), absf(a.g - b.g)), maxf(absf(a.b - b.b), absf(a.a - b.a))) < SE_NOTA
	if a is Array:
		if a.size() != b.size(): return false
		for i in a.size():
			if (a[i] as Vector3).distance_squared_to(b[i]) > 1e-8: return false # nubes: una decima de pixel
		return true
	return a == b

static func _dar(m: ShaderMaterial, nombre: String, valor: Variant) -> void:
	if m.shader == null: return
	if not _usos.has(m.shader):
		var tiene := {}
		for u: Dictionary in m.shader.get_shader_uniform_list(): tiene[u.name] = true
		_usos[m.shader] = tiene
	var de: Dictionary = _usos[m.shader]
	if de.is_empty() or de.has(nombre): m.set_shader_parameter(nombre, valor) # sin pantalla la lista viene vacia

func avanzar(claro: float, dia: float, ojo: Vector3) -> void:
	poner("claro", claro)
	poner("dia", dia)
	poner_cosas("claro", claro)
	poner_cosas("dia", dia)
	cupula.position = ojo
	luz.light_color = Color(0.50, 0.56, 0.86).lerp(Color(1.0, 0.84, 0.70), claro).lerp(Color(1.0, 0.97, 0.95), dia)
	luz.light_energy = lerpf(lerpf(0.60, 1.15, claro), 1.7, dia)
	luz.look_at_from_position((luna_dir + Vector3(0, 0.25, 0)).lerp(Vector3(0.75, 0.75, -0.55), dia), Vector3.ZERO)
	env.ambient_light_color = Color(0.36, 0.42, 0.62).lerp(Color(0.52, 0.48, 0.60), claro).lerp(Color(0.86, 0.85, 0.90), dia)
	env.fog_light_color = Color(0.20, 0.21, 0.36).lerp(Color(0.26, 0.23, 0.37), claro).lerp(Color(0.93, 0.915, 0.945), dia)
	env.fog_density = lerpf(0.010, 0.006, dia)

func altura(_x: float, _z: float) -> float: # la pone el valle, como el agua y el suelo
	return 0.0

## Donde se apoya quien camina; sobre el rio, en el agua misma.
func piso(p: Vector3) -> float:
	if MUELLE.has_point(Vector2(p.x, p.z)):
		return maxf(MUELLE_ALTO, altura(p.x, p.z))
	return maxf(0.0, altura(p.x, p.z))

func _agua(_m: Material) -> void:
	pass

func _suelo(_m: Material) -> void:
	pass

## Laminas dibujadas. Cada una: [celda, lugar, ancho, alto, tono, giro].
static func sembrar(padre: Node3D, m: Material, lista: Array) -> MultiMeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const TRAMOS := 3 # para que se doblen con el viento
	for i in TRAMOS + 1:
		for x: float in [-0.5, 0.5]:
			st.set_uv(Vector2(x + 0.5, float(i) / TRAMOS))
			st.add_vertex(Vector3(x, float(i) / TRAMOS, 0))
	for i in TRAMOS:
		for k: int in [0, 1, 2, 2, 1, 3]:
			st.add_index(i * 2 + k)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = st.commit()
	mm.instance_count = lista.size()
	for i in lista.size():
		var a: Array = lista[i]
		mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(a[2], a[3], a[2])), a[1]))
		mm.set_instance_custom_data(i, Color(a[0], a[4], fposmod(i * 0.61803, 1.0), a[5]))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.extra_cull_margin = 3.0
	padre.add_child(mi)
	return mi

func _pasto(m: Material) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var lista := []
	var asiento := ARBOL + Vector2(1.7, -1.1) # donde se sientan bajo el arbol
	for i in 6200:
		var x := rng.randf_range(-20, 20)
		var z := rng.randf_range(-2.0, 17.5)
		var y := altura(x, z)
		var senda := absf(x + sin(z * 0.5) * 0.25)
		var al_arbol := Vector2(x, z).distance_to(ARBOL)
		if y < 0.04 or (absf(x) < 1.45 and z < 3.1) or senda < 0.80 or al_arbol < 0.7 or Vector2(x, z).distance_to(asiento) < 1.45 or not _crece(x, z):
			continue
		var mancha := _ruido.get_noise_2d(x * 1.3 + 40.0, z * 1.3) # cada especie crece junta
		var otra := _ruido.get_noise_2d(x * 1.1 - 70.0, z * 1.1 + 20.0)
		if otra < -0.22 and rng.randf() < 0.85: # claros de papel
			continue
		var celda := MATA
		var e := rng.randf_range(0.42, 0.70)
		var tono := clampf(0.5 + mancha * 1.1 + rng.randf_range(-0.22, 0.22), 0.0, 1.0)
		if y < 0.30 and rng.randf() < 0.55:
			celda = JUNCOS
			e = rng.randf_range(0.75, 1.35)
			tono = rng.randf_range(0.55, 1.0)
		elif mancha > 0.16:
			celda = FAROLES if rng.randf() < 0.55 else MATA
			e *= 1.25
		elif mancha < -0.18:
			celda = ROSETA
			e *= 1.15
			tono = rng.randf_range(0.0, 0.5)
		elif rng.randf() < 0.24:
			celda = [PARAGUAS, HELECHO, CAMPANAS, PERLA][int((otra + 0.5) * 4.0) & 3]
			e *= 1.35
		var bajo := smoothstep(2.0, 5.5, al_arbol) * smoothstep(0.75, 1.9, senda) # nada tapa el arbol ni la senda
		e *= lerpf(0.45, 1.0, bajo)
		lista.append([celda, Vector3(x, y - 0.03, z), e * rng.randf_range(0.9, 1.2), e, tono, rng.randf()])
	lista.sort_custom(func(a: Array, b: Array) -> bool: return a[1].z > b[1].z) # lo de adelante primero: tapa y no se pinta dos veces
	sembrar(self, m, lista)

func _crece(_x: float, _z: float) -> bool: # el valle tiene mas sendas
	return true

## Del otro lado del rio: lomas lilas y plantas enormes, lejos de donde sale la luna.
func _otra_orilla(m: Material) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var lista := []
	for i in 620:
		var x := rng.randf_range(-66, 66)
		var z := -27.5 - pow(rng.randf(), 0.8) * 20.0
		var y := altura(x, z)
		if y < 0.05 or not _crece(x, z):
			continue
		var celda := ESCAMAS
		var e := rng.randf_range(1.6, 3.4)
		var k := rng.randf()
		if k < 0.30:
			celda = [FAROLES, PARAGUAS, HELECHO, ROSETA, PERLA][rng.randi() % 5]
			e *= lerpf(1.0, 1.9, smoothstep(6.0, 16.0, absf(x)))
		lista.append([celda, Vector3(x, y - 0.15, z), e * 1.25, e, clampf(0.45 + _ruido.get_noise_2d(x * 0.6, z) * 1.4, 0.0, 1.0), rng.randf()])
	lista.sort_custom(func(a: Array, b: Array) -> bool: return a[1].z > b[1].z)
	sembrar(self, m, lista)

func _caja(a: Vector3, b: Vector3, m: Material) -> void:
	_malla(_blanda(b - a, 0.012), m, (a + b) * 0.5)

func _muelle() -> void:
	var tablas: Array[Material] = []
	for c in [Color(0.78, 0.74, 0.84), Color(0.70, 0.66, 0.79), Color(0.85, 0.80, 0.86)]:
		tablas.append(cosa(c, "objeto", {"veta": 0.8}))
	var largo := 18
	var paso := MUELLE.size.y / largo
	var tabla := _blanda(Vector3(MUELLE.size.x, 0.06, paso - 0.022), 0.012)
	for i in largo:
		var z := MUELLE.position.y + (i + 0.5) * paso
		var t := _malla(tabla, tablas[i * 7 % 3], Vector3(sin(i * 7.3) * 0.04, MUELLE_ALTO - 0.03, z))
		t.rotation.y = sin(i * 4.1) * 0.012
	for x in [MUELLE.position.x + 0.15, MUELLE.end.x - 0.27]:
		_caja(Vector3(x, MUELLE_ALTO - 0.17, MUELLE.position.y + 0.05), Vector3(x + 0.12, MUELLE_ALTO - 0.06, MUELLE.end.y), tablas[1])
		for z in [MUELLE.position.y + 0.12, 0.0]:
			_malla(tubo([Vector3(x + 0.06, -1.2, z + 0.06), Vector3(x + 0.075, -0.2, z + 0.05), Vector3(x + 0.06, MUELLE_ALTO - 0.05, z + 0.06)], [0.075, 0.068, 0.062]), tablas[1], Vector3.ZERO)

## Una caja de aristas blandas, hundida al medio si se quiere.
static func _blanda(t: Vector3, r: float, hundido := 0.0) -> ArrayMesh:
	var clave := [t, r, hundido]
	if _cajas.has(clave):
		return _cajas[clave]
	var puntos := PackedVector3Array()
	var normales := PackedVector3Array()
	var indices := PackedInt32Array()
	var medio := t * 0.5
	var nucleo := (medio - Vector3.ONE * r).max(Vector3.ZERO)
	const N := 12
	for eje in 3:
		for lado: float in [-1.0, 1.0]:
			var base := puntos.size()
			for j in N + 1: # cada punto de la cara una sola vez
				for i in N + 1:
					var u := Vector2(i, j) / N * 2.0 - Vector2.ONE
					var p := Vector3.ZERO
					p[eje] = lado * medio[eje]
					p[(eje + 1) % 3] = signf(u.x) * pow(absf(u.x), 0.7) * medio[(eje + 1) % 3]
					p[(eje + 2) % 3] = signf(u.y) * pow(absf(u.y), 0.7) * medio[(eje + 2) % 3]
					var dentro := p.clamp(-nucleo, nucleo)
					var n := (p - dentro).normalized()
					var v := dentro + n * r
					if hundido > 0.0 and v.y > 0.0:
						v.y -= hundido * exp(-(v.x * v.x + v.z * v.z) / 0.012)
					puntos.append(v)
					normales.append(n)
			for j in N:
				for i in N:
					var a := base + j * (N + 1) + i
					var q := [a, a + 1, a + N + 2, a + N + 1]
					for k: int in ([0, 2, 1, 0, 3, 2] if lado > 0.0 else [0, 1, 2, 0, 2, 3]):
						indices.append(q[k])
	var todo := []
	todo.resize(Mesh.ARRAY_MAX)
	todo[Mesh.ARRAY_VERTEX] = puntos
	todo[Mesh.ARRAY_NORMAL] = normales
	todo[Mesh.ARRAY_INDEX] = indices
	var malla := ArrayMesh.new()
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, todo)
	_cajas[clave] = malla
	return malla

## Tubo de ancho variable por una curva suave que pasa por los puntos.
static func tubo(puntos: Array, radios: Array, lados := 10, pasos := 6) -> ArrayMesh:
	var p := PackedVector3Array()
	var r := PackedFloat32Array()
	for i in puntos.size() - 1:
		var a: Vector3 = puntos[maxi(i - 1, 0)]
		var d: Vector3 = puntos[mini(i + 2, puntos.size() - 1)]
		for k in pasos:
			var t := float(k) / pasos
			p.append((puntos[i] as Vector3).cubic_interpolate(puntos[i + 1], a, d, t))
			r.append(lerpf(radios[i], radios[i + 1], t))
	p.append(puntos[-1])
	r.append(radios[-1])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var lado := Vector3.ZERO
	var n := p.size()
	for i in n:
		var va := (p[mini(i + 1, n - 1)] - p[maxi(i - 1, 0)]).normalized()
		if lado == Vector3.ZERO:
			lado = va.cross(Vector3.RIGHT if absf(va.x) < 0.8 else Vector3.UP)
		lado = (lado - va * lado.dot(va)).normalized()
		var otro := va.cross(lado)
		for k in lados + 1:
			var ang := TAU * k / lados
			var f := lado * cos(ang) + otro * sin(ang)
			st.set_normal(f)
			st.set_uv(Vector2(float(k) / lados, float(i) / (n - 1)))
			st.add_vertex(p[i] + f * r[i])
	for i in n - 1:
		for k in lados:
			var a := i * (lados + 1) + k
			var b := a + lados + 1
			for v: int in [a, b, a + 1, a + 1, b, b + 1]:
				st.add_index(v)
	for punta: int in [0, n - 1]: # tapas redondas
		var va := (p[n - 1] - p[n - 2] if punta else p[0] - p[1]).normalized()
		var medio := n * (lados + 1) + (1 if punta else 0)
		st.set_normal(va)
		st.set_uv(Vector2(0, 1.0 if punta else 0.0))
		st.add_vertex(p[punta] + va * r[punta] * 0.6)
		for k in lados:
			var a := punta * (lados + 1) + k
			for v: int in ([a, a + 1, medio] if punta == 0 else [a + 1, a, medio]):
				st.add_index(v)
	return st.commit()

## Los brotes gigantes: un tallo que se enrosca y guarda una perla.
func _rulos() -> void:
	var puntos := [Vector3(0, -0.06, 0), Vector3(-0.05, 0.16, 0), Vector3(-0.07, 0.36, 0.01), Vector3(-0.03, 0.56, 0.01)]
	var radios := [0.085, 0.066, 0.055, 0.047]
	var centro := Vector3(0.17, 0.70, 0)
	for i in 15:
		var k := i / 14.0
		var a := PI * 0.97 - k * TAU * 1.42
		var r := lerpf(0.205, 0.075, pow(k, 0.8))
		puntos.append(centro + Vector3(cos(a), sin(a), 0.02 * k) * r)
		radios.append(lerpf(0.044, 0.013, k))
	var malla := tubo(puntos, radios, 12, 4)
	var bola := SphereMesh.new()
	bola.radius = 0.052
	bola.height = 0.104
	bola.radial_segments = 24
	bola.rings = 12
	var perla := cosa(Color(0.985, 0.98, 0.965))
	# x, z, alto, giro, color
	for q: Array in [[-19.0, -31.0, 13.0, 0.35, 0], [-27.0, -36.0, 17.0, -0.2, 1], [17.5, -31.5, 11.0, 3.0, 1], [25.0, -35.0, 16.0, 3.4, 0], [-39.0, -33.0, 12.0, 0.5, 2], [38.0, -32.0, 12.5, 2.9, 2],
			[-12.5, 6.0, 4.6, 0.6, 1], [-14.5, 13.5, 6.0, 0.1, 0], [15.0, 11.0, 5.6, 3.3, 0], [13.5, 2.2, 3.6, 2.7, 2]]:
		var m := cosa([Color(0.50, 0.57, 0.79), Color(0.66, 0.56, 0.80), Color(0.62, 0.42, 0.62)][q[4]], "objeto", {"gajos": 1.0})
		var t := _malla(malla, m, Vector3(q[0], altura(q[0], q[1]) - 0.1, q[1]))
		t.scale = Vector3.ONE * q[2]
		t.rotation = Vector3(0, q[3], sin(q[0]) * 0.06)
		var b := _malla(bola, perla, Vector3.ZERO)
		b.reparent(t, false)
		b.position = centro
	# Perlas que el rio dejo quietas.
	for q: Array in [[-6.5, -9.0, 0.34], [-8.2, -10.5, 0.20], [6.0, -11.0, 0.42], [4.4, -6.2, 0.16], [9.5, -7.0, 0.26], [-11.0, -15.0, 0.55], [12.5, -17.0, 0.65], [-4.6, 0.4, 0.13]]:
		_malla(bola, perla, Vector3(q[0], q[2] * 0.35, q[1])).scale = Vector3.ONE * q[2] / 0.052

## Bichos-semilla a la deriva.
func _en_el_aire() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var bichos := []
	for i in 64:
		var x := rng.randf_range(-15, 15)
		var z := rng.randf_range(-20, 13)
		var e := rng.randf_range(0.17, 0.30) * (1.8 if z < -10.0 else 1.0)
		bichos.append([SEMILLA, Vector3(x, maxf(altura(x, z), 0.0) + rng.randf_range(1.2, 5.0), z), e, e, rng.randf(), 0.0])
	sembrar(self, material("semilla"), bichos)

## Una hoja caida, de unos 13 cm, acostada en XZ y con la punta hacia +X.
static func malla_hoja() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 14:
		for lado: float in [-1.0, 1.0]:
			var v: Array[Vector3] = []
			for j in 2:
				var u := (k + j) / 14.0
				var w := 0.034 * pow(sin(PI * pow(u, 0.75)), 0.8) if u < 1.0 else 0.0
				var alto := 0.012 * sin(u * 5.0) + 0.012
				v.append(Vector3(u * 0.13 - 0.065, alto, 0))
				v.append(Vector3(u * 0.13 - 0.065, alto + w * 0.22, w * lado))
			for i: int in ([0, 1, 2, 1, 3, 2] if lado > 0.0 else [0, 2, 1, 1, 2, 3]):
				st.add_vertex(v[i])
	# el cabito y la nervadura
	for t: Array in [[Vector3(-0.105, 0.020, 0.010), Vector3(-0.062, 0.013, 0), 0.0030], [Vector3(-0.062, 0.015, 0), Vector3(0.052, 0.006, 0), 0.0012]]:
		for i: int in [0, 1, 2, 2, 1, 3]:
			var lado := Vector3(0, 0, t[2] * (1.0 if i % 2 else -1.0))
			var u := float(i / 2)
			var p: Vector3 = (t[0] as Vector3).lerp(t[1], u)
			if t[2] < 0.002:
				p.y = 0.0145 + 0.012 * sin((u * 0.88 + 0.02) * 5.0)
			st.add_vertex(p + lado)
	st.generate_normals()
	return st.commit()
