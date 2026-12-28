class_name Mariposas
extends MultiMeshInstance3D
## Seis especies, una por zona. Van de flor en flor, se posan, y si se las corre se van.

const POR_ESPECIE := 16
const BORDES := [Vector3(0.40, 0.34, 0.62), Vector3(0.66, 0.30, 0.32), Vector3(0.45, 0.28, 0.15), Vector3(0.55, 0.19, 0.13), Vector3(0.36, 0.37, 0.44), Vector3(0.10, 0.36, 0.32)]
const CENTROS := [Vector3(0.70, 0.74, 0.98), Vector3(1.0, 0.70, 0.60), Vector3(0.99, 0.79, 0.36), Vector3(0.99, 0.91, 0.80), Vector3(0.97, 0.97, 0.96), Vector3(0.64, 0.92, 0.58)]
const ALA := [0, 3, 2, 1, 0, 1]

var valle: Valle
var lugar: Array[Vector3] = []
var _hacia: Array[Vector3] = []
var _posada: Array[float] = [] # segundos que le quedan quieta; < 0 = vuela
var _giro: Array[float] = []
var _seguida := 0
var _tam: Array[float] = []
var _rng := RandomNumberGenerator.new()
var _t := 0.0
var calma := 0.0 # segundos en que nadie las corre

func _init(v: Valle) -> void:
	valle = v

func _ready() -> void:
	_rng.seed = 77
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var punto := func(x: float, z: float, u: float, ala: bool, y := 0.0) -> void:
		st.set_uv(Vector2(u if ala else -1.0, 0.5 - z))
		st.add_vertex(Vector3(x, y, z))
	for lado: float in [-1.0, 1.0]:
		for q: Vector2 in [Vector2(0, -0.5), Vector2(1, -0.5), Vector2(0, 0.5), Vector2(0, 0.5), Vector2(1, -0.5), Vector2(1, 0.5)]:
			punto.call(lado * (q.x * 0.97 + 0.001), q.y, 0.03 + q.x * 0.97, true)
	for a: Vector3 in [Vector3(0.028, 0, 0), Vector3(0, 0.035, 0)]: # el cuerpo y las antenas
		for q: Array in [[-a, -0.20], [a, -0.20], [a * 0.3, 0.26], [-a, -0.20], [a * 0.3, 0.26], [-a * 0.3, 0.26]]:
			punto.call(q[0].x, q[1], 0.0, false, q[0].y)
	for lado: float in [-1.0, 1.0]:
		for q: Vector2 in [Vector2(0.0, -0.18), Vector2(0.012, -0.18), Vector2(0.10, -0.42)]:
			punto.call(q.x * lado, q.y, 0.0, false, 0.02)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = st.commit()
	mm.instance_count = POR_ESPECIE * 6
	multimesh = mm
	var m := valle.material("mariposa")
	m.set_shader_parameter("plantas2", load("res://luna/plantas2.png"))
	m.set_shader_parameter("orillas", PackedVector3Array(BORDES))
	m.set_shader_parameter("centros", PackedVector3Array(CENTROS))
	material_override = m
	custom_aabb = AABB(Vector3.ONE * -1e5, Vector3.ONE * 2e5) # van con quien mira
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in mm.instance_count:
		lugar.append(_flor(i))
		_hacia.append(lugar[i])
		_posada.append(_rng.randf_range(0.5, 8.0))
		_giro.append(_rng.randf() * TAU)
		_tam.append(_rng.randf_range(0.085, 0.125))
		_poner(i, 0.4)

func _flor(i: int, desde := Vector3.INF) -> Vector3:
	var e := i / POR_ESPECIE
	if e == 0 and i % 3: # las del rio tambien van al muelle y al manzano
		return [Vector3(_rng.randf_range(-0.9, 0.9), 0.64, _rng.randf_range(-2.2, 1.5)), Vector3(Mundo.ARBOL.x + _rng.randf_range(-1.5, 1.5), 2.6 + _rng.randf(), Mundo.ARBOL.y - 1.2)][i % 2]
	var flores := valle.donde_flores[e]
	if flores.is_empty():
		return valle.en(Valle.CENTROS[e].x, Valle.CENTROS[e].y, 0.6)
	var mejor := flores[_rng.randi() % flores.size()]
	if desde != Vector3.INF:
		for k in 7: # una cercana, sin cruzar el valle
			var f := flores[_rng.randi() % flores.size()]
			if _lejos(f, desde) < _lejos(mejor, desde) and _lejos(f, desde) > 2.0:
				mejor = f
	return mejor

func _lejos(a: Vector3, b: Vector3) -> float:
	return Valle.corta(Vector2(a.x - b.x, a.z - b.z)).length()

func _poner(i: int, abre: float) -> void:
	var b := Basis(Vector3.UP, _giro[i]) * Basis(Vector3.RIGHT, 0.25 if _posada[i] < 0.0 else 0.5)
	multimesh.set_instance_transform(i, Transform3D(b.scaled(Vector3.ONE * _tam[i]), lugar[i]))
	multimesh.set_instance_custom_data(i, Color(i / POR_ESPECIE, ALA[i / POR_ESPECIE], abre, fposmod(i * 0.618, 1.0)))

func _aletea(i: int) -> float:
	return 0.75 + 0.58 * sin(_t * 1.5 + i * 1.7) if _posada[i] >= 0.0 else 0.35 + 0.95 * sin(_t * 21.0 + i * 1.7)

## Como estan ahora, para poder volver.
func cuadro() -> Array:
	return [PackedVector3Array(lugar), PackedVector3Array(_hacia), PackedFloat32Array(_posada), PackedFloat32Array(_giro)]

## Entre dos cuadros guardados; dt es cuanto tiempo se vuelve.
func volver(dt: float, quien: Vector3, a: Array, b: Array, k: float) -> void:
	_t -= dt
	for i in lugar.size():
		var p := valle.cerca(a[0][i])
		var va: Vector3 = b[0][i] - a[0][i]
		var d := Valle.corta(Vector2(va.x, va.z)) # entre los dos pudo dar la vuelta al mapa
		lugar[i] = p + Vector3(d.x, va.y, d.y) * k
		_hacia[i] = a[1][i]
		_posada[i] = a[2][i]
		_giro[i] = lerp_angle(a[3][i], b[3][i], k)
		if p.distance_squared_to(quien) < 1600.0: _poner(i, _aletea(i))

func vivir(dt: float, quien: Vector3, rapido: float) -> void:
	_t += dt
	calma = maxf(calma - dt, 0.0)
	for i in lugar.size():
		lugar[i] = valle.cerca(lugar[i])
		_hacia[i] = valle.cerca(_hacia[i])
		var d := lugar[i].distance_squared_to(quien)
		if d > 1600.0: # no se ve
			continue
		var f := i * 1.7
		if _posada[i] >= 0.0:
			_posada[i] -= dt
			if calma <= 0.0 and d < (2.6 if rapido > 3.4 else 0.35): # corriendo se espantan; despacio dejan acercarse
				_posada[i] = -1.0
			if _posada[i] < 0.0:
				_posada[i] = -1.0
				_hacia[i] = valle.cerca(_flor(i, lugar[i]))
			_poner(i, _aletea(i))
			continue
		var va := _hacia[i] - lugar[i]
		var l := va.length()
		if l < 0.10:
			lugar[i] = _hacia[i]
			_posada[i] = _rng.randf_range(3.0, 11.0)
			continue
		va /= l
		var suelto := smoothstep(0.2, 2.0, l) # llega derecho, vuela a los tumbos
		var salto := Vector3(sin(_t * 2.1 + f) * 0.8, sin(_t * 5.3 + f * 2.0) * 0.9 + 0.35, cos(_t * 1.7 + f * 1.3) * 0.8) * suelto
		var p := lugar[i] + (va + salto).limit_length(1.6) * dt * minf(1.25, 0.3 + l)
		p.y = maxf(p.y, valle.piso(p) + 0.25 * suelto)
		var paso := p - lugar[i]
		if Vector2(paso.x, paso.z).length() > 0.0005:
			_giro[i] = lerp_angle(_giro[i], atan2(-paso.x, -paso.z), 1.0 - exp(-6.0 * dt))
		lugar[i] = p
		_poner(i, _aletea(i))

## La mas cercana de esa especie, sin cambiar de una a otra a cada paso.
func mas_cerca(especie: int, quien: Vector3) -> Vector3:
	if _seguida / POR_ESPECIE != especie: _seguida = especie * POR_ESPECIE
	for i in range(especie * POR_ESPECIE, (especie + 1) * POR_ESPECIE):
		if _lejos(lugar[i], quien) < _lejos(lugar[_seguida], quien) * 0.7: _seguida = i
	return lugar[_seguida]

## La de esa especie que este mas al centro de la mira.
func mirada(especie: int, cam: Camera3D) -> Vector3:
	var mejor := Vector3.INF
	var a := 0.0
	for i in range(especie * POR_ESPECIE, (especie + 1) * POR_ESPECIE):
		var p := valle.visto(lugar[i])
		var va := p - cam.global_position
		var l := va.length()
		var c := -cam.global_basis.z.dot(va / maxf(l, 0.01)) / (1.0 + l * 0.02)
		if l < 12.0 and c > a:
			a = c
			mejor = p
	return mejor
