class_name Peces
extends MultiMeshInstance3D
## Peces de acuarela que nadan por el aire. Cada cardumen da vueltas sobre una parte del valle.

# centro, radios, altura sobre el suelo, dibujo (0 ondas, 1 soles, 2 velas, 3 escamas), cuantos, largo, metros por segundo
const CARDUMENES := [
	[Vector2(0, -3), Vector2(13, 7), 2.6, 0, 11, 1.25, 1.1], [Vector2(3, 8), Vector2(10, 5), 3.4, 3, 9, 1.10, -0.9], [Vector2(-5, 4), Vector2(15, 11), 5.2, 1, 1, 3.8, 0.6], [Vector2(0, 28), Vector2(11, 7), 3.2, 2, 7, 1.15, 0.8],
	[Vector2(2, 50), Vector2(9, 8), 3.9, 2, 9, 1.05, 0.8], [Vector2(0, 46), Vector2(17, 13), 5.4, 1, 4, 2.0, -0.8], [Vector2(-22, 46), Vector2(9, 7), 3.2, 0, 8, 1.10, 1.0], [Vector2(24, 48), Vector2(9, 8), 3.4, 3, 9, 1.10, -1.0],
	[Vector2(48, 42), Vector2(12, 10), 3.8, 3, 13, 1.35, 1.2], [Vector2(50, 40), Vector2(18, 14), 7.0, 0, 1, 4.6, -0.6], [Vector2(43, 41), Vector2(8, 7), 2.8, 1, 6, 1.10, -0.7],
	[Vector2(40, 88), Vector2(12, 11), 3.4, 0, 12, 1.20, 1.0], [Vector2(38, 88), Vector2(17, 12), 5.8, 2, 5, 2.3, -0.8], [Vector2(46, 95), Vector2(6, 5), 2.0, 3, 9, 0.80, 0.9],
	[Vector2(-37, 87), Vector2(12, 11), 3.0, 2, 8, 1.15, 0.7], [Vector2(-38, 90), Vector2(15, 12), 4.8, 3, 9, 1.25, -0.9], [Vector2(0, 90), Vector2(16, 9), 4.4, 1, 3, 2.6, 0.8],
	[Vector2(-49, 38), Vector2(11, 10), 3.4, 1, 8, 1.25, 0.9], [Vector2(-46, 36), Vector2(17, 13), 6.4, 2, 1, 4.4, 0.6], [Vector2(-52, 44), Vector2(8, 7), 2.6, 0, 9, 0.95, -0.9]]

var valle: Valle
var lugar: Array[Vector3] = []
var tipo: Array[int] = []
var largo: Array[float] = []
var _de: Array[int] = [] # cardumen
var _corre: Array[Vector3] = [] # lugar en el cardumen: atras, arriba, al costado
var _vuelta: Array[float] = []
var _suelo: Array[float] = []
var _t := 0.0
var _seguido := -1

func _init(v: Valle) -> void:
	valle = v

func _ready() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 68
	for c in CARDUMENES.size():
		_vuelta.append(rng.randf() * TAU)
		_suelo.append(-1.0)
		var q: Array = CARDUMENES[c]
		for i: int in q[4]:
			_de.append(c)
			tipo.append(q[3])
			largo.append(q[5] * rng.randf_range(0.82, 1.18))
			_corre.append(Vector3.ZERO if i == 0 else Vector3(-(0.5 + i * 0.34), rng.randf_range(-0.8, 0.8), rng.randf_range(-1.1, 1.1)) * float(q[5]) * 1.15)
			lugar.append(Vector3.ZERO)
	# Una lamina con tramos, para que ondule.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 15:
		for j in 5:
			st.set_uv(Vector2(i / 14.0, j / 4.0))
			st.add_vertex(Vector3(i / 14.0 - 0.5, j / 4.0 - 0.5, 0))
	for i in 14:
		for j in 4:
			var a := i * 5 + j
			for k: int in [a, a + 5, a + 1, a + 1, a + 5, a + 6]: st.add_index(k)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = st.commit()
	mm.instance_count = lugar.size()
	multimesh = mm
	for i in lugar.size():
		mm.set_instance_custom_data(i, Color(tipo[i], fposmod(_de[i] * 0.29 + rng.randf_range(-0.09, 0.09), 1.0), rng.randf(), 5.2 / sqrt(largo[i])))
	var m := valle.material("pez")
	m.set_shader_parameter("peces", load("res://luna/peces.png"))
	material_override = m
	custom_aabb = AABB(Vector3.ONE * -1e5, Vector3.ONE * 2e5) # van con quien mira
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	vivir(0.0, Vector3.INF)

func _camino(c: int, a: float) -> Vector3:
	var q: Array = CARDUMENES[c]
	var r: Vector2 = q[1]
	var k := 1.0 + 0.16 * sin(a * 3.0 + c)
	return Vector3(q[0].x + cos(a) * r.x * k, _suelo[c] + q[2] + sin(a * 2.0 + c * 1.3) * 0.9, q[0].y + sin(a) * r.y * k)

func vivir(dt: float, quien: Vector3) -> void:
	_t += dt
	for c in CARDUMENES.size():
		var q: Array = CARDUMENES[c]
		var r: Vector2 = q[1]
		_vuelta[c] += dt * q[6] / ((r.x + r.y) * 0.5)
		var p := _camino(c, _vuelta[c])
		var y := maxf(valle.altura(p.x, p.z), 0.0)
		_suelo[c] = y if _suelo[c] < 0.0 else lerpf(_suelo[c], y, 1.0 - exp(-0.5 * dt))
	_nadar(quien)

func cuadro() -> PackedFloat32Array: return PackedFloat32Array(_suelo)

## Para atras: las vueltas se deshacen solas; lo unico guardado es la altura del suelo.
func volver(dt: float, quien: Vector3, a: PackedFloat32Array, b: PackedFloat32Array, k: float) -> void:
	_t -= dt
	for c in CARDUMENES.size():
		var q: Array = CARDUMENES[c]
		_vuelta[c] -= dt * q[6] / ((q[1].x + q[1].y) * 0.5)
		_suelo[c] = lerpf(a[c], b[c], k)
	_nadar(quien)

func _nadar(quien: Vector3) -> void:
	for i in lugar.size():
		var c := _de[i]
		var q: Array = CARDUMENES[c]
		var sentido := signf(q[6])
		var medio: float = (q[1].x + q[1].y) * 0.5
		var o := _corre[i]
		var a := _vuelta[c] + sentido * (o.x + 0.25 * sin(_t * 0.6 + i)) / medio
		var p := _camino(c, a)
		var va := (_camino(c, a + sentido * 0.03) - p).normalized()
		var lado := va.cross(Vector3.UP).normalized()
		var arriba := lado.cross(va)
		p += lado * (o.z + 0.18 * sin(_t * 0.8 + i * 2.0)) + Vector3.UP * (o.y + 0.12 * sin(_t * 1.1 + i * 1.3))
		p = valle.cerca(p)
		var d := p - quien
		var l := d.length()
		if l < largo[i] * 1.2 + 0.6: # curiosos, pero no atropellan
			p += d.normalized() * (largo[i] * 1.2 + 0.6 - l)
		lugar[i] = p
		multimesh.set_instance_transform(i, Transform3D(Basis(va, arriba, lado).scaled(Vector3.ONE * largo[i]), p))

## [lugar, radio] del pez de ese dibujo que mejor se ve; vacio si no hay.
func mirado(cual: int, cam: Camera3D) -> Array:
	var mejor := []
	var a := 0.0
	for i in lugar.size():
		if tipo[i] != cual: continue
		var p := valle.visto(lugar[i])
		var va := p - cam.global_position
		var l := va.length()
		var c := -cam.global_basis.z.dot(va / maxf(l, 0.01)) / (1.0 + l / largo[i] * 0.01)
		if l < 30.0 and c > a:
			a = c
			mejor = [p, largo[i] * 0.42]
	return mejor

## El mas cercano con ese dibujo, o con -1 el del medio de un cardumen de los grandes. No cambia de uno a otro a cada paso.
func mas_cerca(cual: int, quien: Vector3) -> Vector3:
	var lejos := func(i: int) -> float: return Valle.corta(Vector2(lugar[i].x - quien.x, lugar[i].z - quien.z)).length()
	var va := 0
	var mejor := -1
	var sigue := false # el de antes todavia sirve
	for q: Array in CARDUMENES:
		var i: int = va + q[4] / 2
		va += q[4]
		if (q[3] != cual) if cual >= 0 else (q[4] < 9): continue
		if i == _seguido: sigue = true
		if mejor < 0 or lejos.call(i) < lejos.call(mejor): mejor = i
	if sigue and lejos.call(_seguido) * 0.7 < lejos.call(mejor): mejor = _seguido
	_seguido = mejor
	return lugar[mejor]

## Cuantos entran en una mirada de ese ancho (coseno).
func juntos(cam: Camera3D, coseno: float) -> int:
	var n := 0
	for p in lugar:
		var va := valle.visto(p) - cam.global_position
		if va.length() < 26.0 and -cam.global_basis.z.dot(va.normalized()) > coseno: n += 1
	return n
