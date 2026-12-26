class_name Valle
extends Mundo
## El mapa de Explorar: un planetita con el rio y el muelle de siempre y cinco zonas mas. Derecho para cualquier lado se da la vuelta.
## Las cuentas son en un mapa plano de LADO x LADO que se repite; la curva la hacen los shaders (planeta.gdshaderinc).
## Cada zona toma el aire de una tapa distinta; los dibujos son propios. No sabe nada de la camara ni del album.

enum { ORILLA, CLARO, PERGAMINO, MAREA, GRIS, VERDE }
const NOMBRES := ["The river", "The clearing", "The parchment hills", "The dry tide", "The grey wood", "The bright hill"]
const CENTROS := [Vector2(0, 2), Vector2(2, 50), Vector2(50, 40), Vector2(40, 88), Vector2(-38, 88), Vector2(-50, 36)] # los de zonas.gdshaderinc
const AIRE := [Color(0.93, 0.915, 0.945, 0.0), Color(0.99, 0.90, 0.80, 0.45), Color(0.97, 0.83, 0.55, 0.85), Color(0.98, 0.90, 0.79, 0.75), Color(0.85, 0.86, 0.88, 0.90), Color(0.76, 0.93, 0.68, 0.75)]
const LADO := 160.0 # metros hasta volver al mismo lugar; tambien esta en zonas.gdshaderinc
const RADIO := 60.0 # mas curvo que lo que corresponde a LADO se veria muy poco; menos, no parece un planeta
const PUENTE := Rect2(21.05, -29.5, 1.9, 34.0) # x, z
const SENDAS := [[Vector2(0, 20), Vector2(0, 34)], [Vector2(0, 34), Vector2(2, 46)], [Vector2(2, 50), Vector2(-20, 45)], [Vector2(-20, 45), Vector2(-46, 40)], [Vector2(2, 50), Vector2(24, 46)], [Vector2(24, 46), Vector2(47, 40)],
	[Vector2(2, 50), Vector2(-16, 68)], [Vector2(-16, 68), Vector2(-34, 84)], [Vector2(2, 50), Vector2(18, 68)], [Vector2(18, 68), Vector2(37, 84)], [Vector2(-34, 84), Vector2(0, 97)], [Vector2(0, 97), Vector2(37, 84)],
	[Vector2(0, 97), Vector2(10, 114)], [Vector2(10, 114), Vector2(22, 130.5)], [Vector2(22, 4.5), Vector2(14, 16)], [Vector2(14, 16), Vector2(0, 20)]] # la vuelta entera, por el puente
const LAGO := Vector2(48, 96)
const LAGO_ALTO := 2.15
const LOMA := Vector2(-50, 36)
const CAMPO := Vector2(2, 50)
const DESPEJADO := [Vector3(47, 35.1, 3.2), Vector3(33.5, 39, 2.4), Vector3(-43, 85, 2.4), Vector3(-27.6, 81.6, 1.6), Vector3(-29.5, 90.5, 1.8),
	Vector3(21.5, 101.5, 4.5), Vector3(-46, 94, 3.4), Vector3(-30, 98, 3.4), Vector3(-52, 82, 3.4), Vector3(-38, 104, 3.4)] # x, z, radio: nada tapa lo que se viene a ver

# Celdas de plantas2.png
enum { CORAL = 4, OLITAS, AMAPOLAS, MARGARITAS, LAVANDA, TREBOLES, OJOS, CANDELABRO, HONGOS, RAMAS, ESPIGAS, PENACHO }
# por zona: [lamina, celda, alto minimo, alto maximo]
const FLORA := [
	[[0, MATA, 0.45, 0.8], [1, LAVANDA, 0.5, 0.9], [0, FAROLES, 0.6, 1.0], [0, CAMPANAS, 0.5, 0.9], [0, ROSETA, 0.6, 0.9], [0, PERLA, 0.6, 1.0]],
	[[1, MARGARITAS, 0.45, 0.8], [1, AMAPOLAS, 0.5, 0.95], [1, TREBOLES, 0.35, 0.6], [1, ESPIGAS, 0.6, 1.0], [0, MATA, 0.4, 0.7], [1, LAVANDA, 0.5, 0.9]],
	[[1, ESPIGAS, 0.6, 1.1], [1, PENACHO, 0.7, 1.3], [1, OJOS, 0.7, 1.3], [1, ESPIGAS, 0.5, 0.9], [1, CANDELABRO, 0.6, 1.2], [0, PERLA, 0.6, 1.0]],
	[[1, OLITAS, 0.6, 1.1], [1, CORAL, 0.6, 1.1], [1, OLITAS, 0.5, 0.9], [0, PARAGUAS, 0.6, 1.0], [1, AMAPOLAS, 0.5, 0.8], [0, HELECHO, 0.6, 1.0]],
	[[1, RAMAS, 0.6, 1.1], [0, HELECHO, 0.5, 1.0], [0, MATA, 0.4, 0.8], [1, PENACHO, 0.6, 1.1], [1, HONGOS, 0.3, 0.55], [0, CAMPANAS, 0.4, 0.7]],
	[[1, TREBOLES, 0.4, 0.7], [0, MATA, 0.4, 0.75], [1, MARGARITAS, 0.45, 0.8], [0, HELECHO, 0.5, 1.0], [1, TREBOLES, 0.5, 0.8], [1, LAVANDA, 0.5, 0.9]]]

static var _mallas := {} # medidas -> bola o rollo ya hechos
var bultos: Array[Vector3] = [] # x, z, radio: lo que no se atraviesa
var sujetos := {} # id -> [Node3D o Vector3, radio]: lo que vale una foto
var gestos: Array[Dictionary] = [] # lo que se puede hacer de cerca: {en, palabra, hace, ojos, giro}
var donde_flores: Array[PackedVector3Array] = [] # por zona, donde se posan las mariposas
var disco: Node3D
var _marbete: MeshInstance3D # el circulo del medio, del color del disco puesto
var _funda: Node3D # la tapa de otro disco, al lado del tocadiscos
var gato: Node3D
var cierva: Node3D
var _plantas2: Texture2D
var _reloj := 0.0
var _bote: Node3D
var _barquito: Node3D
var _barrilete: Node3D
var _hilo_ := Vector3.ZERO
var _hamaca: Node3D
var _molinos: Array[Node3D] = []
var _ballena: Node3D
var _cola: Node3D
var _borrar := 0.0
var _cierva_en := 0
var _lejos_t := 0.0
const CIERVA := [Vector3(-46, 0, 94), Vector3(-30, 0, 98), Vector3(-52, 0, 82), Vector3(-38, 0, 104)]

func _init() -> void:
	super()
	_mallas.clear()
	radio = RADIO
	RenderingServer.global_shader_parameter_set("planeta", Vector4(1.0 / RADIO, LADO, 0, 0))

func _exit_tree() -> void:
	radio = 0.0
	RenderingServer.global_shader_parameter_set("planeta", Vector4.ZERO)

func _ready() -> void:
	_plantas2 = load("res://luna/plantas2.png")
	super()
	arbol.crecer(1.0)
	arbol.florecer(1.0)
	_faroles()
	_rio()
	_claro()
	_pergamino()
	_marea()
	_gris()
	_verde()
	_puente()
	_juntar()
	_repartir()

## Las piezas quietas de un mismo color que cuelgan de la misma cosa se dibujan de una sola vez.
func _juntar() -> void:
	var sueltas := {} # lo que alguien busca despues: queda como esta
	for s: Array in sujetos.values(): sueltas[s[0]] = true
	for g: Dictionary in gestos: sueltas[g.en] = true
	var grupos := {} # [padre, material] -> piezas
	for mi: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		var m := mi.material_override as ShaderMaterial
		if mi.get_parent() == self or mi.get_child_count() > 0 or sueltas.has(mi) or not String(mi.name).begins_with("@") or m == null or not m.shader.resource_path.get_file() in ["objeto.gdshader", "oxido.gdshader"]:
			continue
		grupos.get_or_add([mi.get_parent(), m], []).append(mi)
	for clave: Array in grupos:
		var piezas: Array = grupos[clave]
		if piezas.size() < 2: continue
		_pon(clave[0], _unir(piezas), clave[1])
		for mi: MeshInstance3D in piezas: mi.free()

## Una sola malla. CUSTOM0 guarda el lugar de cada punto en su pieza, para que el lapiz no cambie (w = 2 lo avisa).
static func _unir(piezas: Array) -> ArrayMesh:
	var puntos := PackedVector3Array()
	var normales := PackedVector3Array()
	var uvs := PackedVector2Array()
	var propios := PackedFloat32Array()
	var indices := PackedInt32Array()
	var leidas := {} # malla -> sus datos, que varias piezas repiten
	for mi: MeshInstance3D in piezas:
		if not leidas.has(mi.mesh):
			leidas[mi.mesh] = (mi.mesh as PrimitiveMesh).get_mesh_arrays() if mi.mesh is PrimitiveMesh else mi.mesh.surface_get_arrays(0)
		var a: Array = leidas[mi.mesh]
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var t := mi.transform
		var base := puntos.size()
		puntos.append_array(t * v)
		normales.append_array(Transform3D(t.basis.inverse().transposed()) * (a[Mesh.ARRAY_NORMAL] as PackedVector3Array))
		if a[Mesh.ARRAY_TEX_UV] != null:
			uvs.append_array(a[Mesh.ARRAY_TEX_UV])
		else:
			uvs.resize(puntos.size())
		var propio := Transform3D(Basis.from_scale(t.basis.get_scale().abs())) * v
		var k := propios.size()
		propios.resize(k + v.size() * 4)
		for p in propio:
			propios[k] = p.x
			propios[k + 1] = p.y
			propios[k + 2] = p.z
			propios[k + 3] = 2.0
			k += 4
		var ind: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var al_reves := t.basis.determinant() < 0.0
		var n := indices.size()
		indices.resize(n + ind.size())
		for i in ind.size():
			indices[n + i] = base + ind[i + [0, 1, -1][i % 3] if al_reves else i]
	var todo := []
	todo.resize(Mesh.ARRAY_MAX)
	todo[Mesh.ARRAY_VERTEX] = puntos
	todo[Mesh.ARRAY_NORMAL] = normales
	todo[Mesh.ARRAY_TEX_UV] = uvs
	todo[Mesh.ARRAY_CUSTOM0] = propios
	todo[Mesh.ARRAY_INDEX] = indices
	var malla := ArrayMesh.new()
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, todo, [], {}, Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
	return malla

# ---------- la vuelta ----------
## Una distancia, por el lado mas corto de la vuelta.
static func corta(d: Vector2) -> Vector2:
	return d - (d / LADO).round() * LADO

## El mismo lugar, dentro del mapa sin repetir: x de -80 a 80, z de -44 a 116.
static func doblez(p: Vector3) -> Vector3:
	return Vector3(fposmod(p.x + 80.0, LADO) - 80.0, p.y, fposmod(p.z + 44.0, LADO) - 44.0)

## La copia de un lugar que esta mas cerca de quien mira.
func cerca(p: Vector3) -> Vector3:
	var d := corta(Vector2(p.x - ojo.x, p.z - ojo.z))
	return Vector3(ojo.x + d.x, p.y, ojo.z + d.y)

## Donde se ve en la pantalla, ya curvado.
func visto(p: Vector3) -> Vector3:
	return doblar(cerca(p), ojo)

var ojo := Vector3(0, 0, 13)
var _partes := [] # [nodo, posicion, centro, medio ancho]: cada cosa se dibuja en su copia mas cercana
var _repartido := Vector3.INF

func _caja_de(n: Node3D, t: Transform3D) -> AABB:
	var a := AABB()
	if n is GeometryInstance3D:
		n.extra_cull_margin = 20.0 # al curvarse, lo que esta lejos baja
		a = t * n.get_aabb()
	for h in n.get_children():
		if h is Node3D and not h is CPUParticles3D:
			var b := _caja_de(h, t * h.transform)
			if b.has_surface(): a = b if not a.has_surface() else a.merge(b)
	return a

func _repartir() -> void:
	for n in get_children():
		if not n is Node3D or n in [cupula, luz, _bote, _barquito, _barrilete, _barrilete.get_meta("hilo"), cierva]: continue
		var a := _caja_de(n, n.transform)
		var ancho := maxf(a.size.x, a.size.z)
		if n is MultiMeshInstance3D and ancho > 60.0: # repartido por todo el mapa: cada lamina se acomoda en su shader
			n.custom_aabb = AABB(Vector3.ONE * -1e5, Vector3.ONE * 2e5)
			continue
		var c := a.get_center()
		_partes.append([n, n.position, Vector2(c.x, c.z), ancho * 0.71])
	for n: Node3D in [_bote, _barquito, _barrilete, _barrilete.get_meta("hilo"), cierva]: _caja_de(n, n.transform)
	acercar(ojo)

func acercar(quien: Vector3) -> void:
	ojo = quien
	if Vector2(ojo.x - _repartido.x, ojo.z - _repartido.z).length() < 1.0: return
	_repartido = ojo
	var o := Vector2(ojo.x, ojo.z)
	for q: Array in _partes:
		var vuelta: Vector2 = ((o - q[2]) / LADO).round() * LADO
		q[0].position = q[1] + Vector3(vuelta.x, 0, vuelta.y)
		q[0].visible = o.distance_to(q[2] + vuelta) < 72.0 + q[3] # mas alla lo tapa el horizonte

# ---------- relieve ----------
## Ruido que da la vuelta: en los ultimos metros se funde con el del otro lado.
func _ruido_en(x: float, z: float, e: float, corre: float) -> float:
	var a := _ruido.get_noise_2d(x * e + corre, z * e)
	var tx := smoothstep(66.0, 80.0, x)
	var tz := smoothstep(102.0, 116.0, z)
	if tx > 0.0: a = lerpf(a, _ruido.get_noise_2d((x - LADO) * e + corre, z * e), tx)
	if tz > 0.0:
		var b := _ruido.get_noise_2d(x * e + corre, (z - LADO) * e)
		if tx > 0.0: b = lerpf(b, _ruido.get_noise_2d((x - LADO) * e + corre, (z - LADO) * e), tx)
		a = lerpf(a, b, tz)
	return a

func altura(x: float, z: float) -> float:
	x = fposmod(x + 80.0, LADO) - 80.0
	z = fposmod(z + 44.0, LADO) - 44.0
	var ruido := _ruido_en(x, z, 1.0, 0.0)
	if z < -10.0: # la otra orilla, que sube hasta encontrarse con el fondo del mapa
		var otra := -z - 26.0 + sin(x * TAU * 5.0 / LADO) * 1.5
		var t := smoothstep(-30.0, -44.0, z)
		return -0.9 + 2.0 * smoothstep(-2.0, 4.0, otra) + 1.55 * smoothstep(4.0, 15.0, otra) + lerpf(ruido * 0.8, ruido * 0.18 + _ruido_en(x, z, 0.17, 300.0) * 3.4, t)
	var orilla_ := z + sin(x * TAU * 9.0 / LADO) * 0.7 + ruido * 1.2
	var y := -0.9 + 1.55 * smoothstep(-2.5, 3.5, orilla_) + 0.9 * smoothstep(4.0, 18.0, orilla_) + ruido * 0.18
	if z < 12.0:
		return y
	var p := Vector2(x, z)
	var k := smoothstep(13.0, 28.0, z)
	y += k * (1.1 + _ruido_en(x, z, 0.17, 300.0) * 3.4)
	y += 7.0 * exp(-corta(p - LOMA).length_squared() / 230.0) * smoothstep(12.0, 24.0, z)
	var r := corta(p - Vector2(60, 46)).rotated(0.6)
	y += 5.0 * exp(-r.x * r.x / 420.0 - r.y * r.y / 50.0) * k # el lomo largo del pergamino
	y = lerpf(y, 2.75, smoothstep(11.0, 5.5, p.distance_to(CAMPO)))
	var l := p.distance_to(LAGO)
	y = lerpf(y, 2.55, smoothstep(17.0, 10.0, l))
	return y - 1.1 * smoothstep(8.6, 5.6, l + ruido * 1.6)

var _tramos: Array[PackedVector2Array] = [] # medio, mitad, costado y [hasta donde alcanza, 0] de cada senda

## Metros hasta la senda mas cercana; de 6 en adelante da lo mismo.
func senda(p: Vector2) -> float:
	if _tramos.is_empty():
		for s: Array in SENDAS:
			var h: Vector2 = (s[1] - s[0]) * 0.5
			_tramos.append(PackedVector2Array([s[0] + h, h, Vector2(-h.y, h.x).normalized() * 1.1, Vector2(h.length() + 1.1, 0)]))
	var d := minf(absf(p.x + sin(p.y * 0.5) * 0.25), 6.0) if p.y > 0.0 and p.y < 20.5 else 6.0
	for s in _tramos:
		var q := corta(p - s[0])
		var tope := s[3].x + d
		if q.length_squared() > tope * tope: continue
		var u := clampf(q.dot(s[1]) / s[1].length_squared(), -1.0, 1.0)
		d = minf(d, (q - s[1] * u - s[2] * sin((u + 1.0) * 4.71)).length())
	return d

## Cuanto pesa cada zona en un punto; igual que pesos() en zonas.gdshaderinc.
static func pesos(p: Vector2) -> PackedFloat32Array:
	var w := PackedFloat32Array()
	var menor := INF
	for i in 6:
		var d := corta(p - CENTROS[i])
		if i == 0: # el rio da toda la vuelta
			d = Vector2(0.0, maxf(absf(corta(p + Vector2(0, 11.5)).y) - 13.5, 0.0))
		w.append(d.length_squared() / 420.0)
		menor = minf(menor, w[i])
	var suma := 0.0
	for i in 6:
		w[i] = exp(menor - w[i])
		suma += w[i]
	for i in 6:
		w[i] /= suma
	return w

static func zona(p: Vector2) -> int:
	var w := pesos(p)
	var z := 0
	for i in 6:
		if w[i] > w[z]: z = i
	return z

func _suelo(m: Material) -> void:
	var v := PackedVector4Array()
	for s: Array in SENDAS:
		v.append(Vector4(s[0].x, s[0].y, s[1].x, s[1].y))
	v.resize(16)
	m.set_shader_parameter("sendas", v)
	m.set_shader_parameter("cuantas", SENDAS.size())
	# En cuadras de 20 m: cada una se dibuja en su copia mas cercana.
	for b in 64:
		var mi := _malla(_cuadra(-80.0 + b % 8 * 20.0, -44.0 + b / 8 * 20.0, 20.0, 20.0, 16, altura), m, Vector3.ZERO)
		mi.name = "Suelo%d" % b

func _cuadra(x0: float, z0: float, ancho: float, largo: float, n: int, alto: Callable) -> ArrayMesh:
	var pts := PackedVector3Array()
	var ind := PackedInt32Array()
	for j in n + 1:
		for i in n + 1:
			var x := x0 + ancho * i / n
			var z := z0 + largo * j / n
			pts.append(Vector3(x, alto.call(x, z), z))
	for j in n:
		for i in n:
			var a := j * (n + 1) + i
			ind.append_array([a, a + 1, a + n + 1, a + 1, a + n + 2, a + n + 1])
	var t := []
	t.resize(Mesh.ARRAY_MAX)
	t[Mesh.ARRAY_VERTEX] = pts
	t[Mesh.ARRAY_INDEX] = ind
	var malla := ArrayMesh.new()
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, t)
	return malla

func _agua(m: Material) -> void: # un rio que da toda la vuelta
	for i in 8:
		_malla(_cuadra(-80.0 + i * 20.0, -30.0, 20.0, 34.0, 16, func(_x: float, _z: float) -> float: return 0.0), m, Vector3.ZERO)

# ---------- plantas ----------
func _crece(x: float, z: float) -> bool:
	return senda(Vector2(x, z)) > (0.85 if z > 0.0 else 2.0) and not PUENTE.grow(1.0).has_point(Vector2(x, z))

func _hojas(lamina: int, alcance := 1000.0) -> ShaderMaterial:
	var m := material("pasto_valle")
	if lamina == 1:
		m.set_shader_parameter("plantas", _plantas2)
	m.set_shader_parameter("alcance", alcance)
	return m

## Las plantas salen siempre iguales, y sortearlas tarda: quedan calculadas en HORNO (se rehace con luna/hornear.gd).
const HORNO := "res://luna/pasto.res"

func _pasto(m: Material) -> void:
	(m as ShaderMaterial).shader = load("res://luna/pasto_valle.gdshader")
	super(m)
	var hecho: Dictionary = load(HORNO).get_meta("pasto") if ResourceLoader.exists(HORNO) else sortear_pasto()
	donde_flores.assign(hecho.flores)
	var cerca := [_hojas(0, 40.0), _hojas(1, 40.0)]
	var lejos := [_hojas(0, 100.0), _hojas(1, 100.0)]
	var parcelas: Dictionary = hecho.parcelas
	for clave: Array in parcelas:
		var lista: Array = parcelas[clave]
		var mi := sembrar(self, (lejos if clave[2] else cerca)[clave[1]], lista)
		mi.visibility_range_end = (100.0 if clave[2] else 40.0) + 13.0

## {parcelas: {[celda, lamina, grande]: plantas}, flores: por zona, donde se posan las mariposas}
func sortear_pasto() -> Dictionary:
	var flores: Array[PackedVector3Array] = []
	for i in 6:
		flores.append(PackedVector3Array())
	var rng := RandomNumberGenerator.new()
	rng.seed = 29
	var parcelas := {} # [celda del mapa, lamina, grande] -> plantas; lo que esta lejos no se dibuja
	for i in 60000:
		var x := rng.randf_range(-80, 80)
		var z := rng.randf_range(-44, 116)
		if z < -1.5 and z > -26.0 or absf(x) < 20.5 and z > -2.0 and z < 17.5 or PUENTE.grow(0.5).has_point(Vector2(x, z)): # la pradera de la base ya esta plantada
			continue
		var p := Vector2(x, z)
		var s := senda(p)
		var campo := p.distance_to(CAMPO)
		if s < 0.95 or campo < 4.6 or p.distance_to(LAGO) < 8.2 or p.distance_to(LOMA) < 1.5:
			continue
		var tapa := false
		for c: Vector3 in DESPEJADO:
			tapa = tapa or p.distance_squared_to(Vector2(c.x, c.y)) < c.z * c.z
		if tapa: continue
		var mancha := _ruido.get_noise_2d(x * 0.8 + 40.0, z * 0.8)
		if _ruido.get_noise_2d(x * 1.1 - 70.0, z * 1.1 + 20.0) < -0.24 and rng.randf() < 0.85: # claros de papel
			continue
		var y := altura(x, z)
		if y < 0.05:
			continue
		var w := pesos(p)
		var r := rng.randf()
		var zn := 5
		for k in 6: # donde se tocan dos zonas crecen las dos
			r -= w[k]
			if r < 0.0:
				zn = k
				break
		var tipos: Array = FLORA[zn]
		var cual := int((mancha + 0.55) * 7.0) if rng.randf() < 0.68 else rng.randi()
		var f: Array = tipos[posmod(cual, 6)]
		var e := rng.randf_range(f[2], f[3]) * lerpf(0.55, 1.0, smoothstep(0.9, 2.4, s))
		var grande := rng.randf() < 0.045 and s > 2.6 and campo > 8.0
		if grande:
			e *= rng.randf_range(1.9, 2.9)
		elif flores[zn].size() < 260 and rng.randf() < 0.12:
			flores[zn].append(Vector3(x, y + e * 0.80, z))
		if y < 0.30 and zn == ORILLA and rng.randf() < 0.6:
			f = [0, JUNCOS]
		var clave := [Vector2i(floori(x / 18.0), floori(z / 18.0)), f[0], grande]
		if not parcelas.has(clave):
			parcelas[clave] = []
		parcelas[clave].append([f[1], Vector3(x, y - 0.03, z), e * rng.randf_range(0.95, 1.2), e, clampf(0.5 + mancha * 1.1 + rng.randf_range(-0.28, 0.28), 0.0, 1.0), rng.randf()])
	return {"parcelas": parcelas, "flores": flores}

func _en_el_aire() -> void:
	super()
	var rng := RandomNumberGenerator.new()
	rng.seed = 19
	var bichos := []
	for i in 170:
		var x := rng.randf_range(-80, 80)
		var z := rng.randf_range(18, 128)
		var e := rng.randf_range(0.16, 0.28)
		bichos.append([SEMILLA, Vector3(x, altura(x, z) + rng.randf_range(1.4, 5.5), z), e, e, rng.randf(), 0.0])
	sembrar(self, material("semilla"), bichos)

# ---------- piezas ----------
func _pon(padre: Node, malla: Mesh, m: Material, p := Vector3.ZERO, giro := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = malla
	mi.material_override = m
	mi.position = p
	mi.rotation = giro
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	padre.add_child(mi)
	return mi

func _nodo(p: Vector3, giro := 0.0) -> Node3D:
	var n := Node3D.new()
	n.position = p
	n.rotation.y = giro
	add_child(n)
	return n

func en(x: float, z: float, sube := 0.0) -> Vector3:
	return Vector3(x, altura(x, z) + sube, z)

static func bola(r: float, achata := 1.0) -> SphereMesh:
	var clave := Vector2(r, achata)
	if _mallas.has(clave): return _mallas[clave]
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2.0 * achata
	s.radial_segments = 22
	s.rings = 11
	_mallas[clave] = s
	return s

static func rollo(r: float, alto: float, arriba := -1.0) -> CylinderMesh:
	var clave := Vector3(r, alto, arriba)
	if _mallas.has(clave): return _mallas[clave]
	var c := CylinderMesh.new()
	c.bottom_radius = r
	c.top_radius = arriba if arriba >= 0.0 else r
	c.height = alto
	c.radial_segments = 26
	c.rings = 1
	_mallas[clave] = c
	return c

static func liston(t: Vector3) -> ArrayMesh:
	return _blanda(t, minf(minf(t.x, t.y), t.z) * 0.25)

static func oxido(tono: Color, sombra: Color, corteza := 0.0) -> ShaderMaterial:
	return Mundo.cosa(tono, "oxido", {"sombra": Vector3(sombra.r, sombra.g, sombra.b), "corteza": corteza})

## Un casete o un disco para levantar. Los que ya se tienen no estan mas.
func _dejar(id: String, padre: Node3D, p: Vector3, giro: Vector3, ancho: float) -> void:
	if Musica.tiene(id): return
	var c := Cinta.new(id)
	padre.add_child(c)
	c.position = p
	c.rotation = giro
	c.scale = Vector3.ONE * ancho
	gestos.append({"en": c, "palabra": "pick up the tape" if Musica.fila(id)[2] == "casete" else "pick up the record", "hace": "cinta", "id": id})

func levantar(g: Dictionary) -> void:
	gestos.erase(g)
	g.en.visible = false

## El color del disco puesto, y la funda del que sigue si hay mas de uno.
func poner_disco() -> void:
	_marbete.material_override = Modelo.pintura(Musica.fila(Musica.plato)[3])
	for h in _funda.get_children():
		_funda.remove_child(h)
		h.queue_free()
	gestos.assign(gestos.filter(func(g: Dictionary) -> bool: return g.hace != "otro disco"))
	var d := Musica.tengo("vinilo")
	if d.size() < 2: return
	var c := Cinta.new(d[(d.find(Musica.plato) + 1) % d.size()])
	_funda.add_child(c)
	gestos.append({"en": _funda, "palabra": "change the record", "hace": "otro disco"})

func _halos(lista: Array, tono: Color) -> void:
	var m := material("luz")
	m.set_shader_parameter("tono", Vector3(tono.r, tono.g, tono.b))
	m.render_priority = 1
	sembrar(self, m, lista)

func _sentarse(donde: Vector3, ojos: Vector3, giro: float) -> void:
	gestos.append({"en": donde, "palabra": "sit down", "hace": "sentarse", "ojos": ojos, "giro": giro})

## Un arbol redondo: tronco torcido, tres bolas y una capa de hojas dibujadas.
func _arbolito(p: Vector3, alto: float, giro: float, copa: Color, hojas: Array, tonos: int) -> void:
	var t := _nodo(p, giro)
	t.scale = Vector3.ONE * alto / 4.0
	_pon(t, _tronco_malla(), Mundo.cosa(Color(0.56, 0.47, 0.55), "objeto", {"veta": 0.4}))
	for b: Array in [[Vector3(0.1, 3.0, 0), 1.15], [Vector3(-0.8, 2.6, 0.3), 0.80], [Vector3(0.95, 2.55, -0.25), 0.85]]:
		_pon(t, bola(b[1], 0.8), Mundo.cosa(copa), b[0])
		var n := int(95 * b[1])
		for i in n:
			var y := 1.0 - 1.75 * (i + 0.5) / n # parejo por toda la bola, menos la panza
			var d := Vector3(sin(i * 2.39996) * sqrt(1.0 - y * y), y, cos(i * 2.39996) * sqrt(1.0 - y * y))
			var e := (0.62 + 0.30 * fposmod(i * 0.37, 1.0)) * alto / 4.0
			hojas.append([FLORES if i % 4 == tonos else HOJAS, t.transform * ((b[0] as Vector3) + d * Vector3(1, 0.8, 1) * b[1]), e, e, fposmod(i * 0.77, 1.0), fposmod(i * 0.31, 1.0)])
	bultos.append(Vector3(p.x, p.z, 0.35 * alto / 4.0 + 0.15))

var _tronco_: ArrayMesh
func _tronco_malla() -> ArrayMesh:
	if _tronco_ == null:
		_tronco_ = tubo([Vector3(0, -0.3, 0), Vector3(0.10, 0.6, 0.03), Vector3(-0.06, 1.4, 0), Vector3(0.05, 2.6, 0)], [0.26, 0.17, 0.13, 0.08])
	return _tronco_

func _copas(hojas: Array, uno: Color, dos: Color, tres: Color) -> void:
	var m := material("pasto")
	m.set_shader_parameter("plena", true)
	m.set_shader_parameter("uno", uno)
	m.set_shader_parameter("dos", dos)
	m.set_shader_parameter("tres", tres)
	sembrar(self, m, hojas)

# ---------- faroles de las sendas ----------
func _faroles() -> void:
	var halos := []
	var poste := tubo([Vector3(0, -0.3, 0), Vector3(0.03, 0.6, 0), Vector3(0.0, 1.25, 0), Vector3(0.10, 1.48, 0), Vector3(0.24, 1.46, 0)], [0.045, 0.036, 0.030, 0.024, 0.016])
	var papel_ := Mundo.cosa(Color(1.0, 0.93, 0.76), "objeto", {"gajos": 0.6})
	for i in SENDAS.size():
		var a: Vector2 = SENDAS[i][0]
		var ab: Vector2 = SENDAS[i][1] - a
		for u: float in [0.30, 0.78] if ab.length() > 16.0 else [0.55]:
			var n := Vector2(-ab.y, ab.x).normalized()
			var q := a + ab * u + n * (sin(u * 9.42) * 1.1 + 1.55)
			if q.distance_to(CAMPO) < 5.0:
				continue
			var f := _nodo(en(q.x, q.y), atan2(n.y, -n.x))
			_pon(f, poste, Mundo.cosa(Color(0.42, 0.36, 0.48)))
			_pon(f, bola(0.13, 1.2), papel_, Vector3(0.24, 1.29, 0))
			halos.append([0.0, f.transform * Vector3(0.24, 1.29 - 0.55, 0) + Vector3(0, 0.55, 0), 1.5, 1.5, 0.10, 0.0])
			bultos.append(Vector3(q.x, q.y, 0.2))
	_halos(halos, Color(1.0, 0.66, 0.32))

# ---------- el rio ----------
func _rio() -> void:
	for q in [Vector2(-12.5, 6.0), Vector2(-14.5, 13.5), Vector2(15.0, 11.0), Vector2(13.5, 2.2),
			Vector2(-19, -31), Vector2(-27, -36), Vector2(17.5, -31.5), Vector2(25, -35), Vector2(-39, -33), Vector2(38, -32)]:
		bultos.append(Vector3(q.x, q.y, 0.9 if q.y > 0.0 else 1.5))
	bultos.append(Vector3(ARBOL.x, ARBOL.y, 0.5))
	sujetos.dock = [Vector3(0, MUELLE_ALTO, -0.6), 2.2]
	sujetos.appletree = [arbol.position + Vector3(0, 2.3, 0), 2.0]
	sujetos.curls = [en(15.0, 11.0, 3.6), 2.2]
	# Una mandarina en el muelle.
	var fruta := _pon(self, bola(0.055, 0.93), Mundo.cosa(Color(1.0, 0.55, 0.14)), Vector3(0.43, MUELLE_ALTO + 0.05, -2.28))
	_pon(fruta, bola(0.018, 0.3), Mundo.cosa(Color(0.25, 0.46, 0.26)), Vector3(0.01, 0.052, 0))
	_bote = _nodo(Vector3(-6.2, 0.02, -3.4), 0.55)
	var pts := PackedVector3Array()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 17:
		var u := i / 16.0
		var w := 0.58 * pow(sin(PI * lerpf(0.06, 0.97, u)), 0.55)
		var sube := 0.30 + 0.24 * pow(absf(u - 0.5) * 2.0, 2.4)
		for j in 11:
			var a := PI * j / 10.0
			pts.append(Vector3(-cos(a) * w, sube - sin(a) * (sube + 0.16) * pow(sin(PI * lerpf(0.10, 0.92, u)), 0.4), (u - 0.5) * 3.0))
			st.set_uv(Vector2(u, j / 10.0))
			st.add_vertex(pts[-1])
	for i in 16:
		for j in 10:
			var a := i * 11 + j
			for k: int in [a, a + 11, a + 1, a + 1, a + 11, a + 12]: st.add_index(k)
	st.generate_normals()
	_pon(_bote, st.commit(), Mundo.cosa(Color(0.94, 0.90, 0.93), "objeto", {"veta": 0.5}))
	for lado: int in [0, 10]:
		var filo := []
		var anchos := []
		for i in range(0, 17, 2):
			filo.append(pts[i * 11 + lado])
			anchos.append(0.032)
		_pon(_bote, tubo(filo, anchos, 8, 3), Mundo.cosa(Color(0.62, 0.50, 0.76)))
	for z: float in [-0.45, 0.55]:
		_pon(_bote, liston(Vector3(1.05, 0.05, 0.24)), Mundo.cosa(Color(0.78, 0.70, 0.84), "objeto", {"veta": 0.8}), Vector3(0, 0.20, z))
	var remo := tubo([Vector3(0, 0, -1.1), Vector3(0, 0, 0), Vector3(0, 0, 0.9)], [0.02, 0.022, 0.022], 8, 2)
	for lado: float in [-1.0, 1.0]:
		var r := _pon(_bote, remo, Mundo.cosa(Color(0.80, 0.70, 0.78)), Vector3(lado * 0.16, 0.33, 0.15), Vector3(0.05, lado * 0.16, 0))
		_pon(r, liston(Vector3(0.15, 0.025, 0.42)), Mundo.cosa(Color(0.98, 0.80, 0.70)), Vector3(0, 0, -1.25))
	sujetos.rowboat = [_bote, 1.5]
	_sentarse(Vector3(-0.42, MUELLE_ALTO + 0.05, -2.0), Vector3(-0.42, MUELLE_ALTO + 0.78, -2.1), 0.0)

# ---------- el claro ----------
func _claro() -> void:
	var c := en(CAMPO.x, CAMPO.y)
	var grande := Arbol.new()
	var pa := Vector2(CAMPO.x + 4.6, CAMPO.y + 4.2)
	grande.position = en(pa.x, pa.y, -0.05)
	grande.scale = Vector3.ONE * 1.7
	add_child(grande)
	grande.crecer(1.0)
	grande.florecer(1.0)
	grande._matas.visible = false # que no crezcan en la manta
	bultos.append(Vector3(pa.x, pa.y, 0.7))
	# Guirnaldas de luces, del arbol a tres postes.
	var halos := []
	var foco := bola(0.055, 1.25)
	var tonos := [Color(1.0, 0.80, 0.42), Color(1.0, 0.62, 0.52), Color(0.80, 0.72, 1.0), Color(0.62, 0.86, 0.90)]
	var alto := grande.position + Vector3(-0.6, 4.4, -0.8)
	var n := 0
	var centro_luces := Vector3.ZERO
	for q: Vector2 in [Vector2(-4.4, 3.6), Vector2(-3.6, -4.6), Vector2(4.8, -4.0)]:
		var pie := en(CAMPO.x + q.x, CAMPO.y + q.y)
		var punta := pie + Vector3(0, 2.9, 0)
		_pon(self, tubo([pie - Vector3(0, 0.3, 0), pie + Vector3(0.05, 1.4, 0), punta], [0.06, 0.05, 0.035]), Mundo.cosa(Color(0.62, 0.52, 0.60)))
		bultos.append(Vector3(pie.x, pie.z, 0.2))
		var cable := []
		var fino := []
		for i in 13:
			var u := i / 12.0
			cable.append(alto.lerp(punta, u) - Vector3(0, sin(PI * u) * 1.05, 0))
			fino.append(0.009)
		_pon(self, tubo(cable, fino, 5, 2), Mundo.cosa(Color(0.30, 0.25, 0.36)))
		for i in range(1, 12):
			var p: Vector3 = cable[i] - Vector3(0, 0.09, 0)
			_pon(self, foco, Mundo.cosa(tonos[n % 4]), p)
			halos.append([0.0, p, 0.85, 0.85, 0.30, 0.0])
			n += 1
		centro_luces += cable[6] / 3.0
	_halos(halos, Color(1.0, 0.70, 0.40))
	sujetos.lights = [centro_luces, 1.6]
	# La manta, con franjas, y los almohadones.
	var manta := _nodo(c + Vector3(-0.3, 0.03, 0.2), 0.28)
	_pon(manta, liston(Vector3(2.9, 0.05, 2.2)), Mundo.cosa(Color(0.98, 0.90, 0.80)))
	for i in 5:
		_pon(manta, liston(Vector3(0.17, 0.012, 2.21)), Mundo.cosa([Color(0.95, 0.62, 0.52), Color(0.72, 0.66, 0.88), Color(0.98, 0.78, 0.44)][i % 3]), Vector3(-1.16 + i * 0.58, 0.028, 0))
	for a: Array in [[Vector3(-1.05, 0.13, 0.72), Color(0.78, 0.70, 0.92), 0.3], [Vector3(-0.35, 0.13, 0.86), Color(0.99, 0.74, 0.62), -0.2], [Vector3(1.05, 0.12, 0.62), Color(0.66, 0.80, 0.72), 0.5]]:
		_pon(manta, _blanda(Vector3(0.52, 0.20, 0.46), 0.095), Mundo.cosa(a[1]), a[0], Vector3(0.10, a[2], 0))
	# Dos tazas.
	var tazas := Node3D.new()
	manta.add_child(tazas)
	tazas.position = Vector3(0.18, 0.045, -0.30)
	for k in 2:
		var t := Node3D.new()
		tazas.add_child(t)
		t.position = Vector3(k * 0.24, 0, k * 0.09)
		t.rotation.y = 0.5 + k * 2.4
		_pon(t, rollo(0.050, 0.10, 0.058), Mundo.cosa([Color(0.72, 0.66, 0.90), Color(0.99, 0.76, 0.52)][k]), Vector3(0, 0.05, 0))
		_pon(t, rollo(0.050, 0.004), Mundo.cosa(Color(0.46, 0.27, 0.20)), Vector3(0, 0.1005, 0))
		_pon(t, tubo([Vector3(0.052, 0.078, 0), Vector3(0.092, 0.070, 0), Vector3(0.090, 0.034, 0), Vector3(0.050, 0.024, 0)], [0.009, 0.009, 0.009, 0.009], 7, 4), Mundo.cosa([Color(0.72, 0.66, 0.90), Color(0.99, 0.76, 0.52)][k]))
	sujetos.mugs = [tazas, 0.30]
	# El tocadiscos.
	var toca := Node3D.new()
	manta.add_child(toca)
	toca.position = Vector3(0.98, 0.03, -0.55)
	toca.rotation.y = -0.45
	Modelo.poner(toca, "toca")
	disco = Node3D.new()
	toca.add_child(disco)
	disco.position = Vector3(-0.05, 0.152, 0)
	Modelo.poner(disco, "disco")
	_marbete = Modelo.poner(disco, "marbete")
	sujetos.record = [toca, 0.38]
	_funda = Node3D.new()
	manta.add_child(_funda)
	_funda.position = Vector3(0.56, 0.225, -0.80)
	_funda.rotation = Vector3(-0.22, 0.25, 0.03)
	_funda.scale = Vector3.ONE * 0.40
	poner_disco()
	gestos.append({"en": toca, "palabra": "play the record", "hace": "disco"})
	_gato(manta)
	_sentarse(manta.transform * Vector3(-0.7, 0.10, 0.45), manta.transform * Vector3(-0.7, 0.72, 0.55), 0.28 - 0.45)
	# Alrededor, arboles en flor.
	var hojas := []
	for q: Array in [[-9, 6, 4.6], [-11.5, -3, 5.4], [-5, 11.5, 5.0], [9.5, -8.5, 5.2], [13, 1.5, 4.4], [-7.5, -10.5, 4.2], [3.5, 14, 5.6], [15, 9, 4.8]]:
		_arbolito(en(CAMPO.x + q[0], CAMPO.y + q[1]), q[2], q[0], Color(0.95, 0.74, 0.66), hojas, 1)
	_copas(hojas, Color(0.97, 0.80, 0.68), Color(0.99, 0.70, 0.66), Color(0.80, 0.82, 0.70))

## Enroscado sobre un almohadon. Respira.
func _gato(manta: Node3D) -> void:
	gato = Node3D.new()
	manta.add_child(gato)
	gato.position = Vector3(-1.05, 0.225, 0.70)
	gato.rotation.y = 0.8
	var pelo := Mundo.cosa(Color(0.99, 0.76, 0.52))
	var blanco := Mundo.cosa(Color(0.99, 0.95, 0.90))
	var tinta := Mundo.cosa(Color(0.22, 0.17, 0.28))
	_pon(gato, bola(0.17, 0.62), pelo, Vector3(0, 0.05, 0)).scale = Vector3(1.0, 1.0, 0.84)
	_pon(gato, tubo([Vector3(-0.13, 0.04, 0.06), Vector3(-0.17, 0.03, -0.06), Vector3(-0.08, 0.025, -0.16), Vector3(0.05, 0.03, -0.17), Vector3(0.12, 0.045, -0.13)], [0.042, 0.038, 0.034, 0.030, 0.020], 9, 5), pelo)
	var cabeza := Node3D.new()
	gato.add_child(cabeza)
	cabeza.position = Vector3(0.145, 0.075, -0.02)
	cabeza.rotation = Vector3(0, -0.4, -0.15)
	_pon(cabeza, bola(0.080, 0.86), pelo)
	_pon(cabeza, bola(0.036, 0.7), blanco, Vector3(0.056, -0.018, 0))
	_pon(cabeza, bola(0.009, 0.8), Mundo.cosa(Color(0.95, 0.55, 0.55)), Vector3(0.090, -0.006, 0))
	for lado: float in [-1.0, 1.0]:
		_pon(cabeza, rollo(0.030, 0.055, 0.003), pelo, Vector3(-0.004, 0.078, lado * 0.046), Vector3(lado * 0.30, 0, 0))
		_pon(cabeza, tubo([Vector3(0.069, 0.016, lado * 0.018), Vector3(0.071, 0.008, lado * 0.030), Vector3(0.063, 0.015, lado * 0.042)], [0.003, 0.004, 0.003], 5, 4), tinta)
	for i in 3: # rayas del lomo
		_pon(gato, tubo([Vector3(-0.07 + i * 0.055, 0.120, -0.09), Vector3(-0.08 + i * 0.055, 0.153, 0.0), Vector3(-0.07 + i * 0.055, 0.120, 0.09)], [0.004, 0.010, 0.004], 6, 4), Mundo.cosa(Color(0.88, 0.54, 0.32)))
	sujetos.cat = [gato, 0.30]
	gestos.append({"en": gato, "palabra": "pet the cat", "hace": "gato"})

# ---------- el pergamino ----------
func _pergamino() -> void:
	# Los dos soles, en tallos altisimos.
	var tallo := Mundo.cosa(Color(0.48, 0.36, 0.24))
	var medio := Vector3.ZERO
	for q: Array in [[Vector2(57, 47), 11.5, 1.15], [Vector2(62.5, 43), 10.2, 1.0]]:
		var p := en(q[0].x, q[0].y)
		var arriba := p + Vector3(0, q[1], 0)
		_pon(self, tubo([p - Vector3(0, 0.4, 0), p + Vector3(0.25, q[1] * 0.35, 0), p + Vector3(-0.15, q[1] * 0.7, 0), arriba], [0.13, 0.09, 0.07, 0.05]), tallo)
		var s := Node3D.new()
		add_child(s)
		s.position = arriba + Vector3(0, q[2], 0)
		_pon(s, bola(q[2], 0.92), Mundo.cosa(Color(1.0, 0.80, 0.38), "objeto", {"gajos": 0.35}))
		_pon(s, bola(q[2] * 0.42), Mundo.cosa(Color(0.36, 0.25, 0.20)), Vector3(-0.55, 0, 0.55).normalized() * q[2] * 0.68)
		for i in 12: # rayitos
			var a := TAU * i / 12.0
			var fuera := Vector3(cos(a), sin(a), cos(a)).normalized()
			_pon(s, tubo([fuera * q[2] * 1.12, fuera * q[2] * 1.42], [0.045, 0.012], 6, 1), tallo)
		medio += s.position * 0.5
		bultos.append(Vector3(p.x, p.z, 0.3))
	sujetos.twosuns = [medio, 3.4]
	# La gente de brazos levantados: arboles como candelabros.
	var brazos: Array[ArrayMesh] = []
	for r: Array in [
			[[Vector3(0, -0.3, 0), Vector3(0.04, 1.2, 0), Vector3(-0.03, 2.9, 0)], [0.20, 0.16, 0.14]],
			[[Vector3(0, 1.0, 0), Vector3(-0.55, 1.10, 0.05), Vector3(-0.72, 1.45, 0.05), Vector3(-0.72, 2.3, 0.05)], [0.11, 0.11, 0.11, 0.10]],
			[[Vector3(0, 1.45, 0), Vector3(0.50, 1.55, 0), Vector3(0.66, 1.9, -0.05), Vector3(0.68, 2.65, -0.05)], [0.11, 0.11, 0.10, 0.09]],
			[[Vector3(-0.72, 1.75, 0.05), Vector3(-1.05, 1.85, 0.2), Vector3(-1.12, 2.35, 0.2)], [0.07, 0.07, 0.06]]]:
		brazos.append(tubo(r[0], r[1], 10, 4))
	var fruta := [Vector3(-0.03, 3.05, 0), Vector3(-0.72, 2.42, 0.05), Vector3(0.68, 2.76, -0.05), Vector3(-1.12, 2.44, 0.2)]
	var pardo := Mundo.cosa(Color(0.55, 0.38, 0.24), "objeto", {"gajos": 0.5})
	var lugares := [[42, 47, 1.5], [44, 51, 1.0], [38.5, 50, 0.8], [47, 49.5, 1.25], [55, 36, 1.1], [60, 33, 1.4], [51, 28, 0.9], [38, 32, 1.2], [64, 53, 1.3], [52, 56, 1.0], [30, 33, 0.9], [57, 61, 1.2]]
	for q: Array in lugares:
		var t := _nodo(en(q[0], q[1]), q[0] * 1.7)
		t.scale = Vector3.ONE * q[2]
		for b in brazos: _pon(t, b, pardo)
		for f: Vector3 in fruta: _pon(t, bola(0.15), Mundo.cosa(Color(0.98, 0.78, 0.40)), f)
		bultos.append(Vector3(q[0], q[1], 0.35 * q[2] + 0.15))
	sujetos.orchard = [en(42, 47, 2.6), 2.4]
	# Una puerta sin casa.
	var puerta := _nodo(en(33.5, 39.0), -0.95)
	var marco := Mundo.cosa(Color(0.70, 0.46, 0.28), "objeto", {"veta": 0.5})
	for x: float in [-0.56, 0.56]: _pon(puerta, liston(Vector3(0.13, 2.35, 0.16)), marco, Vector3(x, 1.10, 0))
	_pon(puerta, liston(Vector3(1.40, 0.15, 0.20)), marco, Vector3(0, 2.32, 0))
	_pon(puerta, liston(Vector3(1.30, 0.10, 0.40)), marco, Vector3(0, 0.0, 0))
	var hoja := Node3D.new()
	puerta.add_child(hoja)
	hoja.position = Vector3(-0.49, 0, 0)
	hoja.rotation.y = 1.05
	_pon(hoja, liston(Vector3(0.97, 2.16, 0.06)), Mundo.cosa(Color(0.46, 0.68, 0.72)), Vector3(0.49, 1.14, 0))
	for y: float in [0.62, 1.60]: _pon(hoja, liston(Vector3(0.66, 0.74, 0.085)), Mundo.cosa(Color(0.60, 0.80, 0.80)), Vector3(0.49, y, 0))
	_pon(hoja, bola(0.045), Mundo.cosa(Color(1.0, 0.80, 0.36)), Vector3(0.88, 1.08, 0.07))
	bultos.append(Vector3(33.5 - 0.56 * cos(0.95), 39.0 - 0.56 * sin(0.95), 0.25))
	bultos.append(Vector3(33.5 + 0.56 * cos(0.95), 39.0 + 0.56 * sin(0.95), 0.25))
	_dejar("olympus", puerta, Vector3(0.80, 0.27, 0.16), Vector3(-0.24, 0.12, -0.03), 0.46)
	sujetos.door = [puerta.position + Vector3(0, 1.15, 0), 1.2]
	# Molinetes de papel.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 4:
		var a := TAU * i / 4.0
		for v: Vector3 in [Vector3.ZERO, Vector3(cos(a), sin(a), 0.0) * 0.30, Vector3(cos(a + 0.75), sin(a + 0.75), 0.18) * 0.24]: st.add_vertex(v)
	st.generate_normals()
	var aspa := st.commit()
	var grupo := Vector3.ZERO
	for i in 9:
		var x := 45.0 + (i % 5) * 0.95 + sin(i * 3.1) * 0.3
		var z := 34.6 + (i / 5) * 1.1 + cos(i * 2.3) * 0.3
		var h := 1.0 + 0.5 * fposmod(i * 0.62, 1.0)
		var p := en(x, z)
		_pon(self, tubo([p - Vector3(0, 0.2, 0), p + Vector3(0.02, h * 0.5, 0), p + Vector3(0, h, 0)], [0.016, 0.014, 0.012], 6, 2), tallo)
		var m := _nodo(p + Vector3(0, h, 0.04))
		m.rotation.y = 0.5
		_pon(m, aspa, Mundo.cosa([Color(0.98, 0.62, 0.40), Color(0.99, 0.88, 0.62), Color(0.56, 0.76, 0.78)][i % 3]))
		_molinos.append(m)
		grupo += p / 9.0
	sujetos.pinwheels = [grupo + Vector3(0, 1.2, 0), 1.7]

# ---------- la marea ----------
func _marea() -> void:
	_malla(_cuadra(LAGO.x - 9.5, LAGO.y - 9.5, 19.0, 19.0, 14, func(_x: float, _z: float) -> float: return LAGO_ALTO), material("agua"), Vector3.ZERO)
	bultos.append(Vector3(LAGO.x, LAGO.y, 6.9))
	var crema := oxido(Color(0.975, 0.925, 0.845), Color(0.56, 0.23, 0.13))
	# La ballena dormida.
	_ballena = _nodo(en(29, 96, 0.55), 0.5)
	_pon(_ballena, tubo([Vector3(-5.6, 0.7, 0), Vector3(-4.8, 1.1, 0), Vector3(-2.6, 1.3, 0), Vector3(0.2, 1.1, 0), Vector3(3.0, 0.7, 0.3), Vector3(5.2, 0.6, 1.0), Vector3(6.6, 1.5, 1.7)], [1.05, 1.75, 2.25, 2.15, 1.45, 0.75, 0.36], 26, 7), crema)
	_cola = Node3D.new()
	_ballena.add_child(_cola)
	_cola.position = Vector3(6.6, 1.6, 1.7)
	_cola.rotation = Vector3(0, -0.5, 0.6)
	for lado: float in [-1.0, 1.0]:
		_pon(_cola, tubo([Vector3(-0.2, 0, 0), Vector3(0.5, 0.05, lado * 0.8), Vector3(0.9, 0.0, lado * 1.6), Vector3(1.6, 0.0, lado * 2.1)], [0.30, 0.42, 0.32, 0.02], 12, 6), crema).scale.y = 0.42
		_pon(_ballena, tubo([Vector3(-2.6, 0.5, lado * 1.8), Vector3(-1.8, 0.0, lado * 3.0), Vector3(-0.6, -0.45, lado * 3.7)], [0.40, 0.45, 0.03], 12, 6), crema).scale.y = 0.7
		var ojo_ := []
		for i in 5: ojo_.append(_en_la_cabeza(-4.75 + i * 0.16, 1.72 - sin(i / 4.0 * PI) * 0.16, lado))
		_pon(_ballena, tubo(ojo_, [0.02, 0.05, 0.06, 0.05, 0.02], 7, 4), Mundo.cosa(Color(0.24, 0.16, 0.18))) # un ojo cerrado
	var boca := [] # una sola linea que da la vuelta por el hocico, siempre apoyada en la piel
	var fino := []
	for i in 19:
		var u := (i - 9) / 9.0
		boca.append(_en_la_cabeza(-6.12 + 2.5 * pow(absf(u), 1.5), 0.62 - 0.16 * sin(absf(u) * PI) + 0.34 * pow(absf(u), 3.0), signf(u)))
		fino.append(0.015 if absf(u) > 0.99 else 0.035)
	_pon(_ballena, tubo(boca, fino, 7, 3), Mundo.cosa(Color(0.42, 0.18, 0.13)))
	for q: Array in [[-4.4, -0.3, 1.7], [-2.6, -1.0, 2.3], [0.2, -0.2, 2.2], [3.0, 1.4, 1.5], [5.2, 2.6, 1.0]]:
		var d := Vector2(q[0], 0).rotated(-0.5) # lo mismo que gira el nodo, visto en x, z
		var lado := Vector2(0, 0.35 if q[0] > 2.0 else 0.0).rotated(-0.5)
		bultos.append(Vector3(29 + d.x + lado.x, 96 + d.y + lado.y, q[2] + 0.35))
	sujetos.whale = [_ballena, 4.6]
	# Medias lunas encastradas.
	var luna_ := tubo([Vector3(-1.0, -0.15, 0), Vector3(-0.82, 0.48, 0.02), Vector3(-0.25, 0.88, 0.06), Vector3(0.45, 0.80, 0.05), Vector3(0.95, 0.35, 0), Vector3(1.18, -0.22, -0.02)], [0.03, 0.20, 0.33, 0.31, 0.18, 0.02], 14, 6)
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for i in 62:
		var p := Vector2(41, 86) + Vector2(rng.randfn(0, 11), rng.randfn(0, 9.5))
		if senda(p) < 2.2 or p.distance_to(LAGO) < 9.8 or p.distance_to(Vector2(29, 96)) < 8.5:
			continue
		var e := rng.randf_range(0.7, 1.9)
		var m := _pon(self, luna_, crema, en(p.x, p.y, -0.05), Vector3(rng.randf_range(-0.25, 0.25), rng.randf() * TAU, rng.randf_range(-0.2, 0.2)))
		m.scale = Vector3(e, e * rng.randf_range(0.8, 1.3), e * 1.3)
		bultos.append(Vector3(p.x, p.y, e * 0.75))
	# Corales.
	var rojo := Mundo.cosa(Color(0.88, 0.36, 0.26))
	var corales: Array[ArrayMesh] = []
	for k in 2:
		var st := SurfaceTool.new()
		_rama(st, Vector3(0, -0.1, 0), Vector3(0.05, 1, 0.05).normalized(), 0.85, 0.12, 4, rng)
		corales.append(st.commit())
	for q: Array in [[33, 82, 1.5], [34.6, 81, 1.1], [32, 80.6, 0.9], [44, 80, 1.3], [53, 86, 1.6], [57, 92, 1.2], [39, 101, 1.3], [24, 86, 1.0]]:
		_pon(self, corales[int(q[0]) % 2], rojo, en(q[0], q[1]), Vector3(0, q[1], 0)).scale = Vector3.ONE * q[2]
		bultos.append(Vector3(q[0], q[1], 0.5 * q[2]))
	sujetos.coral = [en(33.3, 81.4, 1.1), 1.7]
	# Rayos plisados que bajan del cielo.
	var amarillo := Mundo.cosa(Color(0.97, 0.80, 0.36))
	for q: Array in [[Vector2(56, 82), 15.0, 0.3], [Vector2(59, 85.5), 12.0, 1.0], [Vector2(20, 101), 13.0, -0.4], [Vector2(43, 107), 16.0, 0.0]]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in 8:
			var a := Vector3(-0.42 + i * 0.105, 0, 0.14 if i % 2 else -0.14)
			var b := Vector3(-0.42 + (i + 1) * 0.105, 0, -0.14 if i % 2 else 0.14)
			for v: Vector3 in [a * 2.6, b * 2.6, a * 1.1 + Vector3(0, q[1], 0), a * 1.1 + Vector3(0, q[1], 0), b * 2.6, b * 1.1 + Vector3(0, q[1], 0)]: st.add_vertex(v)
		st.generate_normals()
		_pon(self, st.commit(), amarillo, en(q[0].x, q[0].y, -0.3), Vector3(0.10, q[2], 0.16))
		bultos.append(Vector3(q[0].x, q[0].y, 1.2))
	sujetos.rays = [en(57.2, 83.5, 6.0), 4.0]
	# Un barquito de papel.
	_barquito = _nodo(Vector3(LAGO.x - 2.6, LAGO_ALTO, LAGO.y - 4.4), 0.7)
	var pliegue := Mundo.cosa(Color(0.36, 0.26, 0.34))
	for vela: bool in [false, true]:
		var b := SurfaceTool.new()
		b.begin(Mesh.PRIMITIVE_TRIANGLES)
		for lado: float in [-1.0, 1.0]:
			var pts := [Vector3(-0.25, 0.12, lado * 0.02), Vector3(0.25, 0.12, lado * 0.02), Vector3(0, 0.50, 0)] if vela else [Vector3(-0.52, 0.26, 0), Vector3(-0.27, 0, lado * 0.13), Vector3(0.27, 0, lado * 0.13), Vector3(0.52, 0.26, 0), Vector3(0, 0.15, lado * 0.24)]
			for k: int in [0, 1, 2] if vela else [0, 1, 4, 1, 2, 4, 2, 3, 4]: b.add_vertex(pts[k])
			for k in pts.size(): # los dobleces, a pluma
				var de: Vector3 = pts[k]
				var a: Vector3 = pts[(k + 1) % pts.size()]
				_pon(_barquito, tubo([de, (de + a) * 0.5, a], [0.007, 0.009, 0.007], 5, 1), pliegue)
		b.generate_normals()
		_pon(_barquito, b.commit(), Mundo.cosa(Color(1.0, 0.95, 0.84) if vela else Color(1.0, 0.76, 0.62)))
	sujetos.paperboat = [_barquito, 0.55]
	var orilla := Vector2(LAGO.x - 5.5, LAGO.y - 7.8)
	var arena := _nodo(en(43.3, 89.4), PI + 0.62) # medio enterrado, en la orilla
	_dejar("bones", arena, Vector3(0, 0.075, 0), Vector3(-0.42, 0, 0.16), 0.34)
	_sentarse(en(orilla.x, orilla.y, 0.1), en(orilla.x, orilla.y, 0.78), PI + 0.62)

## Un punto de la piel de la ballena, del lomo hacia el hocico, a esa altura.
func _en_la_cabeza(x: float, y: float, lado: float) -> Vector3:
	var r := remap(x, -6.23, -5.6, 0.0, 1.05) if x < -5.6 else (remap(x, -5.6, -4.8, 1.05, 1.75) if x < -4.8 else remap(x, -4.8, -2.6, 1.75, 2.25))
	var medio := remap(x, -5.6, -4.8, 0.7, 1.1) if x < -4.8 else remap(x, -4.8, -2.6, 1.1, 1.3)
	return Vector3(x, y, lado * sqrt(maxf(r * r - (y - medio) * (y - medio), 0.0)))

func _rama(st: SurfaceTool, p: Vector3, d: Vector3, l: float, w: float, n: int, rng: RandomNumberGenerator) -> void:
	var q := p + d * l
	st.append_from(tubo([p, (p + q) * 0.5 + Vector3(rng.randf_range(-0.05, 0.05), 0, rng.randf_range(-0.05, 0.05)), q], [w, w * 0.86, w * 0.74], 7, 2), 0, Transform3D.IDENTITY)
	if n == 0:
		st.append_from(bola(w * 0.95), 0, Transform3D(Basis.IDENTITY, q))
		return
	var giro := rng.randf() * TAU
	for k in 2 + int(n == 4):
		var eje := d.cross(Vector3(cos(giro + k * 2.1), 0.2, sin(giro + k * 2.1))).normalized()
		_rama(st, q, d.rotated(eje, 0.55), l * rng.randf_range(0.62, 0.76), w * 0.72, n - 1, rng)

# ---------- el bosque gris ----------
func _gris() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 44
	var abedul := oxido(Color(0.95, 0.95, 0.94), Color(0.42, 0.43, 0.50), 1.0)
	var troncos: Array[ArrayMesh] = []
	for k in 3:
		var st := SurfaceTool.new()
		var d := 0.18 * (k - 1)
		st.append_from(tubo([Vector3(0, -0.4, 0), Vector3(d, 2.2, 0.08), Vector3(d * 0.4, 5.0, -0.1), Vector3(d * 1.6, 8.2, 0)], [0.21, 0.16, 0.12, 0.04], 10, 6), 0, Transform3D.IDENTITY)
		for i in 5:
			var y := 3.0 + i * 0.95
			var a := i * 2.4 + k
			var f := Vector3(cos(a), 0, sin(a))
			st.append_from(tubo([Vector3(d * 0.7, y, 0), Vector3(d * 0.7, y + 0.35, 0) + f * 0.7, Vector3(d * 0.7, y + 0.95, 0) + f * 1.35], [0.055, 0.036, 0.012], 7, 4), 0, Transform3D.IDENTITY)
		troncos.append(st.commit())
	var hojas := []
	var puestos: Array[Vector2] = []
	for i in 400:
		var p := Vector2(-38, 88) + Vector2(rng.randfn(0, 10.5), rng.randfn(0, 9.5))
		if puestos.size() >= 62: break
		if senda(p) < 2.0 or p.distance_to(Vector2(-29.5, 90.5)) < 3.6 or p.distance_to(Vector2(-43, 85)) < 3.0 or puestos.any(func(o: Vector2) -> bool: return o.distance_to(p) < 2.1) \
				or CIERVA.any(func(c: Vector3) -> bool: return Vector2(c.x, c.z).distance_to(p) < 2.2):
			continue
		puestos.append(p)
		var e := rng.randf_range(0.8, 1.25)
		var t := _pon(self, troncos[i % 3], abedul, en(p.x, p.y), Vector3(0, rng.randf() * TAU, 0))
		t.scale = Vector3.ONE * e
		bultos.append(Vector3(p.x, p.y, 0.38))
		for k in 24:
			var l := rng.randf_range(0.65, 1.35)
			hojas.append([HOJAS, t.position + Vector3(rng.randfn(0, 1.0), rng.randf_range(4.2, 8.8), rng.randfn(0, 1.0)) * e, l, l, rng.randf(), rng.randf()])
	_copas(hojas, Color(0.80, 0.81, 0.83), Color(0.56, 0.57, 0.63), Color(0.93, 0.93, 0.92))
	# El papelito amarillo, clavado en un tronco junto a la senda.
	var pt := Vector2(-27.6, 81.6)
	var t := _pon(self, troncos[1], abedul, en(pt.x, pt.y))
	bultos.append(Vector3(pt.x, pt.y, 0.38))
	var nota := Node3D.new()
	t.add_child(nota)
	nota.position = Vector3(0.12, 1.42, 0)
	nota.rotation.y = 0.75 # hacia la senda
	_pon(nota, liston(Vector3(0.36, 0.22, 0.012)), Mundo.cosa(Color(0.99, 0.90, 0.42)), Vector3(0, 0, 0.215), Vector3(-0.05, 0, 0.06))
	var letra := TextMesh.new() # malla y no Label3D: se tiene que curvar con todo lo demas
	letra.text = "still here"
	letra.font = load("res://luna/letra.ttf")
	letra.font_size = 64
	letra.pixel_size = 0.0014
	letra.depth = 0.002
	var tinta_ := material("objeto")
	tinta_.set_shader_parameter("tono", Color(0.22, 0.17, 0.28))
	_pon(nota, letra, tinta_, Vector3(0, 0.002, 0.224), Vector3(-0.05, 0, 0.06))
	_pon(nota, bola(0.013), Mundo.cosa(Color(0.86, 0.36, 0.32)), Vector3(0, 0.085, 0.225))
	sujetos.note = [nota, 0.42]
	# La hamaca.
	var h := _nodo(en(-29.5, 90.5), 0.4)
	for x: float in [-1.15, 1.15]:
		_pon(h, tubo([Vector3(x * 1.25, -0.4, 0.5), Vector3(x, 2.55, 0)], [0.075, 0.055], 9, 2), abedul)
		_pon(h, tubo([Vector3(x * 1.25, -0.4, -0.5), Vector3(x, 2.55, 0)], [0.075, 0.055], 9, 2), abedul)
	_pon(h, tubo([Vector3(-1.45, 2.52, 0), Vector3(0, 2.58, 0), Vector3(1.45, 2.52, 0)], [0.06, 0.065, 0.06], 9, 4), abedul)
	_hamaca = Node3D.new()
	h.add_child(_hamaca)
	_hamaca.position = Vector3(0, 2.52, 0)
	for x: float in [-0.30, 0.30]: _pon(_hamaca, tubo([Vector3(x, 0, 0), Vector3(x, -2.0, 0)], [0.013, 0.013], 6, 3), Mundo.cosa(Color(0.40, 0.38, 0.46)))
	_pon(_hamaca, liston(Vector3(0.74, 0.05, 0.27)), Mundo.cosa(Color(0.99, 0.87, 0.46), "objeto", {"veta": 0.6}), Vector3(0, -2.0, 0))
	_dejar("tired", _hamaca, Vector3(0.02, -1.95, 0.0), Vector3(-PI / 2, PI + 0.25, 0), 0.30)
	for lado: float in [-1.0, 1.0]:
		var f := h.transform * Vector3(lado * 1.3, 0, 0)
		bultos.append(Vector3(f.x, f.z, 0.5))
	sujetos.swing = [h.position + Vector3(0, 1.3, 0), 1.5]
	_sentarse(h.position + Vector3(0, 0.55, 0), h.position + Vector3(0, 1.18, 0), 0.4)
	# Un anillo de hongos.
	var aro := en(-43, 85)
	for i in 13:
		var a := TAU * i / 13.0
		var p := en(aro.x + cos(a) * 1.35, aro.z + sin(a) * 1.35)
		var e := 0.7 + 0.6 * fposmod(i * 0.618, 1.0)
		var n := _nodo(p, a)
		n.scale = Vector3.ONE * e
		_pon(n, tubo([Vector3(0, -0.05, 0), Vector3(0.015, 0.10, 0), Vector3(0, 0.20, 0)], [0.040, 0.028, 0.030], 8, 3), Mundo.cosa(Color(0.96, 0.95, 0.93)))
		var s := bola(0.115, 0.75)
		s.is_hemisphere = true
		s.height *= 0.6
		_pon(n, s, Mundo.cosa([Color(0.80, 0.81, 0.86), Color(0.99, 0.88, 0.48)][int(i % 4 == 0)]), Vector3(0, 0.17, 0))
	sujetos.mushrooms = [aro + Vector3(0, 0.15, 0), 1.5]
	_cierva()

func _cierva() -> void:
	cierva = _nodo(en(CIERVA[0].x, CIERVA[0].z), 2.2)
	var m := ShaderMaterial.new()
	m.shader = load("res://luna/fantasma.gdshader")
	m.set_shader_parameter("papel", papel)
	materiales.append(m)
	cierva.set_meta("piel", m)
	# Mira a +X.
	for r: Array in [
			[[Vector3(-0.62, 1.10, 0), Vector3(-0.50, 1.10, 0), Vector3(-0.05, 1.04, 0), Vector3(0.38, 1.10, 0), Vector3(0.55, 1.22, 0)], [0.06, 0.20, 0.205, 0.225, 0.12]],
			[[Vector3(0.42, 1.18, 0), Vector3(0.60, 1.42, 0), Vector3(0.70, 1.70, 0)], [0.155, 0.095, 0.080]],
			[[Vector3(0.62, 1.74, 0), Vector3(0.74, 1.76, 0), Vector3(0.90, 1.67, 0), Vector3(1.00, 1.62, 0)], [0.075, 0.092, 0.058, 0.036]],
			[[Vector3(-0.64, 1.16, 0), Vector3(-0.74, 1.10, 0), Vector3(-0.77, 0.98, 0)], [0.045, 0.050, 0.012]],
			[[Vector3(0.40, 1.02, 0.11), Vector3(0.41, 0.55, 0.11), Vector3(0.39, 0.02, 0.11)], [0.080, 0.036, 0.030]],
			[[Vector3(0.44, 1.02, -0.11), Vector3(0.50, 0.55, -0.11), Vector3(0.47, 0.02, -0.11)], [0.080, 0.036, 0.030]],
			[[Vector3(-0.46, 1.06, 0.11), Vector3(-0.42, 0.72, 0.11), Vector3(-0.57, 0.44, 0.11), Vector3(-0.52, 0.02, 0.11)], [0.130, 0.070, 0.036, 0.030]],
			[[Vector3(-0.50, 1.06, -0.11), Vector3(-0.48, 0.72, -0.11), Vector3(-0.64, 0.44, -0.11), Vector3(-0.60, 0.02, -0.11)], [0.130, 0.070, 0.036, 0.030]]]:
		_pon(cierva, tubo(r[0], r[1], 14, 6), m)
	for lado: float in [-1.0, 1.0]:
		_pon(cierva, tubo([Vector3(0.64, 1.80, lado * 0.05), Vector3(0.56, 1.90, lado * 0.16), Vector3(0.52, 1.92, lado * 0.25)], [0.020, 0.040, 0.004], 9, 5), m)
		_pon(cierva, tubo([Vector3(0.68, 1.83, lado * 0.04), Vector3(0.60, 2.06, lado * 0.14), Vector3(0.66, 2.32, lado * 0.24)], [0.018, 0.014, 0.004], 7, 5), m)
		_pon(cierva, tubo([Vector3(0.61, 2.04, lado * 0.13), Vector3(0.74, 2.18, lado * 0.15)], [0.012, 0.004], 7, 3), m)
		_pon(cierva, bola(0.014), Mundo.cosa(Color(0.20, 0.17, 0.28)), Vector3(0.795, 1.755, lado * 0.076))
	_pon(cierva, bola(0.020), Mundo.cosa(Color(0.20, 0.17, 0.28)), Vector3(1.022, 1.625, 0))
	sujetos.deer = [cierva, 1.3]

# ---------- la loma verde ----------
func _verde() -> void:
	var tabla := Mundo.cosa(Color(0.92, 0.84, 0.66), "objeto", {"veta": 0.8})
	var hierro := Mundo.cosa(Color(0.24, 0.42, 0.38))
	var b := _nodo(en(LOMA.x, LOMA.y), 0.0)
	for i in 3: _pon(b, liston(Vector3(1.7, 0.045, 0.13)), tabla, Vector3(0, 0.46, -0.15 + i * 0.15))
	for i in 2: _pon(b, liston(Vector3(1.7, 0.13, 0.04)), tabla, Vector3(0, 0.68 + i * 0.18, 0.28 + i * 0.03), Vector3(0.15, 0, 0))
	for x: float in [-0.68, 0.68]:
		_pon(b, tubo([Vector3(x, -0.15, -0.20), Vector3(x, 0.42, -0.18), Vector3(x, 0.43, 0.18), Vector3(x, 0.95, 0.35)], [0.026, 0.024, 0.024, 0.02], 8, 5), hierro)
		_pon(b, tubo([Vector3(x, -0.15, 0.30), Vector3(x, 0.42, 0.18)], [0.026, 0.024], 8, 3), hierro)
	bultos.append(Vector3(LOMA.x, LOMA.y + 0.1, 0.85))
	_dejar("stoneman", b, Vector3(0.60, 0.575, 0.10), Vector3(0.30, PI - 0.15, 0), 0.30)
	sujetos.bench = [b.position + Vector3(0, 0.55, 0), 1.0]
	_sentarse(b.position + Vector3(0, 0.5, 0), b.position + Vector3(0, 1.18, 0.05), 0.0)
	# El barrilete, atado a una estaca.
	var e := en(-43.5, 31.5)
	_pon(self, tubo([e - Vector3(0, 0.2, 0), e + Vector3(0.05, 0.75, 0)], [0.04, 0.03], 8, 2), tabla)
	_hilo_ = e + Vector3(0.05, 0.68, 0)
	_barrilete = _nodo(_hilo_ + Vector3(4.5, 7.5, -5.5))
	var st := SurfaceTool.new()
	var telas := [Color(0.99, 0.74, 0.60), Color(0.99, 0.92, 0.62), Color(0.72, 0.68, 0.94), Color(0.56, 0.84, 0.80)]
	var esq := [Vector3(0, 0.85, 0), Vector3(0.62, 0.18, 0), Vector3(0, -0.95, 0), Vector3(-0.62, 0.18, 0)]
	for i in 4:
		st.clear()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for v: Vector3 in [Vector3(0, 0.18, 0.10), esq[i], esq[(i + 1) % 4]]: st.add_vertex(v)
		st.generate_normals()
		_pon(_barrilete, st.commit(), Mundo.cosa(telas[i]))
	for i in 6:
		var mono := _pon(_barrilete, bola(0.11, 0.6), Mundo.cosa(telas[i % 4]))
		mono.name = "Cola%d" % i
	var hilo := _pon(self, tubo([Vector3.ZERO, Vector3(0, 0, -0.5), Vector3(0, 0, -1)], [0.008, 0.008, 0.008], 4, 1), Mundo.cosa(Color(0.35, 0.40, 0.42)))
	hilo.name = "Hilo"
	_barrilete.set_meta("hilo", hilo)
	sujetos.kite = [_barrilete, 1.3]
	# Luciernagas: de dia no se ven.
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	var luces := []
	for i in 130:
		var p := Vector2(-44, 47) + Vector2(rng.randfn(0, 7.5), rng.randfn(0, 6.0))
		luces.append([rng.randf_range(0.4, 0.9), en(p.x, p.y, rng.randf_range(0.5, 2.6)), 0.36, 0.36, 0.0, 0.0])
	for i in 70:
		var p := Vector2(rng.randf_range(-60, 60), rng.randf_range(16, 104))
		luces.append([rng.randf_range(0.4, 0.9), en(p.x, p.y, rng.randf_range(0.5, 2.4)), 0.32, 0.32, 0.0, 0.0])
	_halos(luces, Color(0.86, 1.0, 0.46))
	sujetos.fireflies = [en(-44, 47, 1.4), 4.5]
	var hojas := []
	for q: Array in [[-60, 44, 4.8], [-63, 34, 4.2], [-56, 52, 5.4], [-38, 53, 4.6], [-33, 34, 5.0], [-40, 24, 4.4], [-58, 25, 4.8], [-49, 57, 4.4]]:
		_arbolito(en(q[0], q[1]), q[2], q[0], Color(0.44, 0.72, 0.46), hojas, 2)
	_copas(hojas, Color(0.58, 0.84, 0.48), Color(0.90, 0.98, 0.56), Color(0.34, 0.66, 0.48))

# ---------- el puente ----------
func _alto_puente(z: float) -> float:
	var u := (z - PUENTE.position.y) / PUENTE.size.y
	return lerpf(altura(22, PUENTE.position.y), altura(22, PUENTE.end.y), u) + 0.05 + 1.5 * sin(PI * u)

func _en_puente(p: Vector3) -> bool: # p ya en el mapa sin repetir
	return PUENTE.has_point(Vector2(p.x, p.z))

func _puente() -> void:
	var n := _nodo(Vector3.ZERO)
	var st := SurfaceTool.new()
	var tablas := int(PUENTE.size.y / 0.34)
	var tabla := liston(Vector3(PUENTE.size.x + 0.2, 0.07, 0.31))
	for i in tablas:
		var z := PUENTE.position.y + (i + 0.5) * PUENTE.size.y / tablas
		var cae := atan2(_alto_puente(z - 0.2) - _alto_puente(z + 0.2), 0.4)
		st.append_from(tabla, 0, Transform3D(Basis(Vector3.RIGHT, cae) * Basis(Vector3.UP, sin(i * 4.1) * 0.02), Vector3(22 + sin(i * 7.3) * 0.04, _alto_puente(z) - 0.035, z)))
	_pon(n, st.commit(), Mundo.cosa(Color(0.80, 0.74, 0.86), "objeto", {"veta": 0.8}))
	var madera := Mundo.cosa(Color(0.64, 0.55, 0.76))
	for x: float in [PUENTE.position.x - 0.05, PUENTE.end.x + 0.05]:
		var baranda := []
		var viga := []
		var a := []
		var b := []
		for i in 12:
			var z := PUENTE.position.y + PUENTE.size.y * i / 11.0
			var y := _alto_puente(z)
			baranda.append(Vector3(x, y + 0.92 + 0.05 * sin(i * 2.3), z))
			viga.append(Vector3(x, y - 0.12, z))
			a.append(0.038)
			b.append(0.075)
			_pon(n, tubo([Vector3(x, minf(y - 0.4, altura(x, z)) - 0.2, z), Vector3(x + 0.02, y, z), Vector3(x, y + 1.02, z)], [0.075, 0.065, 0.05], 8, 3), madera)
			_pon(n, bola(0.075), Mundo.cosa(Color(0.985, 0.98, 0.965)), Vector3(x, y + 1.08, z))
		_pon(n, tubo(baranda, a, 8, 4), madera)
		_pon(n, tubo(viga, b, 8, 4), madera)

# ---------- cada cuadro ----------
func vivir(dt: float, quien: Vector3, gira: float) -> void:
	acercar(quien)
	_reloj += dt
	var t := _reloj
	_bote.position = cerca(Vector3(-6.2, 0.02 + sin(t * 0.9) * 0.025, -3.4))
	_bote.rotation = Vector3(sin(t * 0.7) * 0.02, 0.55 + sin(t * 0.23) * 0.06, sin(t * 1.1) * 0.035)
	_barquito.position = cerca(Vector3(LAGO.x - 2.6 + sin(t * 0.11) * 1.0, LAGO_ALTO + sin(t * 1.3) * 0.012, LAGO.y - 4.0 + cos(t * 0.13) * 0.5))
	_barquito.rotation = Vector3(sin(t * 1.5) * 0.05, 0.7 + sin(t * 0.17) * 0.8, sin(t * 1.2) * 0.04)
	_hamaca.rotation.x = sin(t * 1.35) * (0.10 + 0.05 * sin(t * 0.21))
	_ballena.scale = Vector3(1.0, 1.0 + 0.022 * sin(t * 0.8), 1.0 + 0.012 * sin(t * 0.8))
	_cola.rotation.z = 0.6 + 0.10 * sin(t * 0.8 - 0.8)
	gato.scale.y = 1.0 + 0.030 * sin(t * 2.0)
	disco.rotation.y -= dt * gira * TAU / Musica.VUELTA
	for i in _molinos.size():
		_molinos[i].rotation.z += dt * (1.8 + sin(t * 0.6 + i) * 1.3 + i * 0.12)
	var estaca := cerca(_hilo_)
	_barrilete.position = estaca + Vector3(4.5 + sin(t * 0.5) * 1.1, 7.5 + sin(t * 0.83) * 0.6, -5.5 + cos(t * 0.41) * 0.8)
	_barrilete.rotation = Vector3(-0.45, -0.5 + sin(t * 0.5) * 0.25, 0.25 + sin(t * 1.1) * 0.16)
	for i in 6:
		_barrilete.get_node("Cola%d" % i).position = Vector3(sin(t * 2.2 - i * 0.8) * 0.05 * (i + 1), -1.12 - i * 0.24, sin(t * 1.6 - i * 0.6) * 0.04 * (i + 1))
	var hilo: Node3D = _barrilete.get_meta("hilo")
	hilo.position = estaca
	hilo.look_at(_barrilete.position)
	hilo.scale = Vector3(1, 1, estaca.distance_to(_barrilete.position))
	_rondar(dt, quien)

## Si te acercas demasiado se borra, y aparece en otro claro del bosque. No camina: esta en un lugar o en otro.
func _rondar(dt: float, quien: Vector3) -> void:
	cierva.position = cerca(cierva.position)
	var d := Vector2(quien.x - cierva.position.x, quien.z - cierva.position.z).length()
	if _lejos_t > 0.0:
		_borrar = move_toward(_borrar, 1.0, dt / 1.6)
		_lejos_t -= dt
		if _lejos_t <= 0.0:
			var mejor := _cierva_en
			for i in CIERVA.size():
				if i != _cierva_en and corta(Vector2(CIERVA[i].x - quien.x, CIERVA[i].z - quien.z)).length() > 12.0:
					mejor = i
					break
			_cierva_en = mejor
			cierva.position = cerca(en(CIERVA[mejor].x, CIERVA[mejor].z))
	else:
		_borrar = move_toward(_borrar, 0.0, dt / 2.2)
		if d < 5.0 and _borrar < 0.1:
			_lejos_t = 4.0
	cierva.visible = _borrar < 0.98
	(cierva.get_meta("piel") as ShaderMaterial).set_shader_parameter("borrar", _borrar)

func se_ve_la_cierva() -> bool:
	return _borrar < 0.35

## Corre a quien camina afuera de lo que no se atraviesa. No hay borde: el mapa da la vuelta.
func acomodar(p: Vector3, antes: Vector3) -> Vector3:
	for b in bultos:
		var c := corta(Vector2(p.x - b.x, p.z - b.y))
		var r := b.z + 0.28
		if absf(c.x) < r and absf(c.y) < r:
			var l := c.length()
			if l < r:
				var n := c / l if l > 0.001 else Vector2.RIGHT
				p.x += n.x * r - c.x
				p.z += n.y * r - c.y
	if not _pisable(p): # al agua no se entra: se sigue por la orilla
		if _pisable(Vector3(p.x, 0, antes.z)): p.z = antes.z
		elif _pisable(Vector3(antes.x, 0, p.z)): p.x = antes.x
		else: p = Vector3(antes.x, p.y, antes.z)
	return p

func _pisable(p: Vector3) -> bool:
	p = doblez(p)
	return absf(p.x) < 0.95 and p.z > -2.25 and p.z < 3.2 or PUENTE.grow_individual(-0.2, 0, -0.2, 0).has_point(Vector2(p.x, p.z)) or altura(p.x, p.z) > 0.10

func piso(p: Vector3) -> float:
	p = doblez(p)
	if _en_puente(p): return maxf(_alto_puente(p.z), altura(p.x, p.z))
	return super(p) if absf(p.z) < 12.0 else altura(p.x, p.z)

func de_madera(p: Vector3) -> bool: # como suena el paso
	p = doblez(p)
	return absf(p.x) < 1.1 and absf(p.z) < 3.0 or _en_puente(p)

## Metros hasta la orilla mas cercana.
func al_rio(p: Vector3) -> float:
	return maxf(absf(corta(Vector2(0, p.z + 13.0)).y) - 13.0, 0.0)
