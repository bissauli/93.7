class_name Ballena
extends Node3D
## La ballena dormida. Si le tocan la cabeza abre la boca, despacio: adentro hay espinas de pescado y lo que se le deje.
## Mira hacia -X. El cuerpo son anillos; de la bisagra para adelante, cada anillo se parte en la linea de la boca.

const HOCICO := -6.25
const BISAGRA := -3.5
const OJO := -5.35 # se le ven de frente
const LARGO := BISAGRA - HOCICO
const CUERPO := [Vector4(-4.6, 1.2, 0, 1.7), Vector4(-2.6, 1.3, 0, 2.25), Vector4(0.2, 1.1, 0, 2.15), Vector4(3.0, 0.7, 0.3, 1.45), Vector4(5.2, 0.6, 1.0, 0.75), Vector4(6.6, 1.5, 1.7, 0.36), Vector4(7.6, 2.2, 2.2, 0.1)]
const TINTE := Color(0.42, 0.18, 0.13)

var abre := 0.0: # 0 dormida, 1 con la boca abierta
	set(a):
		abre = clampf(a, 0.0, 1.0)
		_acomodar()
var mandibula := Node3D.new()
var cabeza := Marker3D.new() # donde se la toca
var cola := Node3D.new()
var _dientes := Node3D.new()
var _adentro := Node3D.new()
var _dormido := Node3D.new()
var _despierto := Node3D.new()

## x -> (alto, costado, radio) del anillo.
static func anillo(x: float) -> Vector3:
	if x <= -2.6:
		var u := clampf((-2.6 - x) / 3.65, 0.0, 1.0)
		return Vector3(1.3 - 0.66 * pow(u, 1.6), 0.0, 2.25 * sqrt(maxf(1.0 - pow(u, 2.3), 0.0)))
	var i := 1
	while i < CUERPO.size() - 3 and x > CUERPO[i + 1].x: i += 1
	var t: float = (x - CUERPO[i].x) / (CUERPO[i + 1].x - CUERPO[i].x)
	var v: Vector4 = CUERPO[i].cubic_interpolate(CUERPO[i + 1], CUERPO[i - 1], CUERPO[i + 2], t)
	return Vector3(v.y, v.z, v.w)

## La linea de la boca: baja apenas y sube en la comisura.
static func labio(x: float) -> float:
	var u := clampf((x - HOCICO) / LARGO, 0.0, 1.0)
	return 0.64 - 0.13 * sin(PI * u) + 0.62 * u * u * u

static func punto(x: float, a: float) -> Vector3:
	var q := anillo(x)
	return Vector3(x, q.x + sin(a) * q.z, q.y + cos(a) * q.z)

static func piel(x: float, y: float, lado: float) -> Vector3:
	var q := anillo(x)
	return Vector3(x, y, q.y + lado * sqrt(maxf(q.z * q.z - (y - q.x) * (y - q.x), 0.0)))

static func _angulo(x: float) -> float: # donde el anillo se cruza con la boca, del lado +Z
	var q := anillo(x)
	return asin(clampf((labio(x) - q.x) / maxf(q.z, 0.001), -1.0, 1.0))

static func _fuera(x: float, a: float) -> Vector3:
	var e := 0.02
	var va := punto(minf(x + e, 6.6), a) - punto(maxf(x - e, HOCICO), a)
	var gira := Vector3(0, cos(a), -sin(a))
	return gira.cross(va).normalized() * -1.0 if gira.cross(va).dot(Vector3(0, sin(a), cos(a))) < 0.0 else gira.cross(va).normalized()

## arcos: Callable(x) -> [angulo de un lado, angulo del otro]
static func _cascara(xs: Array, arcos: Callable, n: int, menos := Vector3.ZERO) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x: float in xs:
		var ab: Array = arcos.call(x)
		for j in n + 1:
			var a := lerpf(ab[0], ab[1], float(j) / n)
			st.set_normal(Vector3.LEFT if x <= HOCICO + 0.001 else _fuera(x, a))
			st.set_uv(Vector2(float(j) / n, x))
			st.add_vertex(punto(x, a) - menos)
	_coser(st, xs.size(), n)
	return st.commit()

static func _coser(st: SurfaceTool, filas: int, n: int) -> void:
	for i in filas - 1:
		for j in n:
			var a := i * (n + 1) + j
			for k: int in [a, a + 1, a + n + 1, a + 1, a + n + 2, a + n + 1]: st.add_index(k)

## Lo de adentro: de labio a labio, hundido o abovedado.
static func _paladar(xs: Array, hondo: float, menos := Vector3.ZERO) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x: float in xs:
		var ancho := piel(x, labio(x), 1.0).z
		for j in 15:
			var s := j / 7.0 - 1.0
			st.set_uv(Vector2(j / 14.0, x))
			st.add_vertex(Vector3(x, labio(x) + hondo * _hoyo(x) * (1.0 - pow(absf(s), 3.0)), s * ancho) - menos)
	_coser(st, xs.size(), 14)
	st.generate_normals()
	return st.commit()

static func _hoyo(x: float) -> float:
	var u := (x - HOCICO) / LARGO
	return smoothstep(0.02, 0.34, u) * smoothstep(1.0, 0.72, u)

func _pon(padre: Node, malla: Mesh, m: Material, p := Vector3.ZERO, giro := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = "Ballena%d" % padre.get_child_count() # con nombre: el valle no la junta con nada
	mi.mesh = malla
	mi.material_override = m
	mi.position = p
	mi.rotation = giro
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	padre.add_child(mi, true)
	return mi

func _init() -> void:
	var crema := Valle.oxido(Color(0.975, 0.925, 0.845), Color(0.56, 0.23, 0.13))
	var linea := Mundo.cosa(TINTE)
	var gris := Mundo.cosa(Color(0.24, 0.16, 0.18))
	var carne := Mundo.cosa(Color(0.83, 0.42, 0.42))
	var gozne := Vector3(BISAGRA, labio(BISAGRA), 0)
	var cara := []
	for i in 27: cara.append(HOCICO + LARGO * pow(i / 26.0, 1.7)) # mas anillos en el hocico, que es donde dobla
	var lomo := []
	for i in 45: lomo.append(lerpf(BISAGRA, 6.6, i / 44.0))
	_pon(self, _cascara(lomo, func(_x: float) -> Array: return [0.0, TAU], 40), crema)
	_pon(self, _cascara(cara, func(x: float) -> Array: return [_angulo(x), PI - _angulo(x)], 24), crema)
	_pon(self, _paladar(cara, 0.62), carne)
	add_child(mandibula)
	mandibula.position = gozne
	_pon(mandibula, _cascara(cara, func(x: float) -> Array: return [PI - _angulo(x), TAU + _angulo(x)], 22, gozne), crema)
	_pon(mandibula, _paladar(cara, -0.34, gozne), carne)
	# La cola y las aletas.
	add_child(cola)
	cola.position = Vector3(6.6, 1.6, 1.7)
	cola.rotation = Vector3(0, -0.5, 0.6)
	for lado: float in [-1.0, 1.0]:
		_pon(cola, Mundo.tubo([Vector3(-0.2, 0, 0), Vector3(0.5, 0.05, lado * 0.8), Vector3(0.9, 0.0, lado * 1.6), Vector3(1.6, 0.0, lado * 2.1)], [0.30, 0.42, 0.32, 0.02], 12, 6), crema).scale.y = 0.42
		_pon(self, Mundo.tubo([Vector3(-2.6, 0.5, lado * 1.8), Vector3(-1.8, 0.0, lado * 3.0), Vector3(-0.6, -0.45, lado * 3.7)], [0.40, 0.45, 0.03], 12, 6), crema).scale.y = 0.7
	# Los labios: una linea arriba y otra abajo, que cerrada son la misma.
	for abajo: bool in [false, true]:
		var p := []
		var r := []
		for i in 23:
			var u := (i - 11) / 11.0
			var x := HOCICO + 0.05 + (LARGO - 0.12) * pow(absf(u), 1.6)
			p.append(piel(x, labio(x), signf(u)) * Vector3(1, 1, 1.004) - (gozne if abajo else Vector3.ZERO))
			r.append(0.014 if absf(u) > 0.99 else 0.034)
		_pon(mandibula if abajo else self, Mundo.tubo(p, r, 7, 3), linea)
	# Los surcos de la garganta.
	for k in 7:
		var p := []
		var r := []
		for i in 9:
			var x := lerpf(HOCICO + 0.42 + 0.10 * absf(k - 3.0), BISAGRA - 0.10, i / 8.0)
			var a := lerpf(PI - _angulo(x), TAU + _angulo(x), (k + 1.0) / 8.0)
			p.append(punto(x, a) + _fuera(x, a) * 0.004 - gozne)
			r.append(0.004 + 0.012 * sin(PI * i / 8.0))
		_pon(mandibula, Mundo.tubo(p, r, 5, 2), linea)
	# Los ojos: cerrados, o apenas abiertos cuando la tocan.
	add_child(_dormido)
	add_child(_despierto)
	for lado: float in [-1.0, 1.0]:
		var p := []
		for i in 5: p.append(piel(OJO - 0.30 + i * 0.15, 1.42 - sin(i / 4.0 * PI) * 0.15, lado))
		_pon(_dormido, Mundo.tubo(p, [0.02, 0.05, 0.06, 0.05, 0.02], 7, 4), gris)
		var en := piel(OJO, 1.38, lado)
		_pon(_despierto, Valle.bola(0.12, 1.0), gris, en)
		_pon(_despierto, Valle.bola(0.030, 1.0), Mundo.cosa(Color(0.98, 0.95, 0.88)), en + Vector3(-0.085, 0.05, lado * 0.06))
		var ceja := []
		for i in 5: ceja.append(piel(OJO - 0.30 + i * 0.15, 1.80 - 0.045 * i + sin(i / 4.0 * PI) * 0.10, lado))
		_pon(_despierto, Mundo.tubo(ceja, [0.012, 0.028, 0.034, 0.028, 0.012], 6, 3), gris)
	# Los cachetes, colorados.
	for lado: float in [-1.0, 1.0]:
		var ch := _pon(self, Valle.bola(0.21, 1.0), Mundo.cosa(Color(0.96, 0.62, 0.56)), piel(OJO + 0.42, 1.10, lado))
		ch.basis = Basis.looking_at(_fuera(OJO + 0.42, PI * 0.5 - lado * PI * 0.5 + lado * asin(clampf((1.10 - anillo(OJO + 0.42).x) / anillo(OJO + 0.42).z, -1.0, 1.0))))
		ch.scale = Vector3(1.0, 0.72, 0.10)
	# Pocos dientes, cortos y redondos, separados: asoman del paladar al abrir.
	add_child(_dientes)
	_dientes.position.y = 0.5
	var diente := Mundo.cosa(Color(0.99, 0.965, 0.90))
	for lado: float in [-1.0, 1.0]:
		for i in 4:
			var x := HOCICO + 0.10 + LARGO * 0.62 * pow((i + 0.45) / 4.0, 1.7)
			var e := 0.115 + 0.012 * sin(i * 2.3 + lado)
			var d := _pon(_dientes, Valle.bola(1.0, 1.0), diente, Vector3(x + 0.17, labio(x) - 0.5 - 0.07, piel(x, labio(x), lado).z * 0.86), Vector3(0, i * 0.5 * lado, 0.06 * sin(i * 3.0)))
			d.scale = Vector3(e, e * 1.05, e * 0.92)
	mandibula.add_child(_adentro)
	for q: Array in [[-5.02, 0.52, 0.5, 0.62], [-4.72, -0.55, -2.5, 0.78], [-5.62, -0.36, 1.9, 0.42], [-4.30, 0.25, 2.7, 0.70]]:
		var e := _espina()
		_adentro.add_child(e)
		e.position = piso_boca(q[0], q[1]) + Vector3(0, 0.05, 0)
		e.rotation = Vector3(0.05, q[2], 0.04)
		e.scale = Vector3.ONE * q[3]
	add_child(cabeza)
	cabeza.position = Vector3(-5.85, 1.45, 0)
	_acomodar()

## Un lugar del fondo de la boca, en las medidas de la mandibula.
func piso_boca(x: float, z: float) -> Vector3:
	var s := z / maxf(piel(x, labio(x), 1.0).z, 0.01)
	return Vector3(x, labio(x) - 0.34 * _hoyo(x) * (1.0 - pow(absf(s), 3.0)), z) - mandibula.position

## Lo que queda de un pescado: cabeza, espinazo, costillas y cola.
func _espina() -> Node3D:
	var n := Node3D.new()
	var hueso := Mundo.cosa(Color(0.985, 0.955, 0.89))
	var st := SurfaceTool.new()
	var pon := func(p: Array, r: Array) -> void: st.append_from(Mundo.tubo(p, r, 6, 3), 0, Transform3D.IDENTITY)
	pon.call([Vector3(-0.30, 0.02, 0), Vector3(0, 0.05, 0), Vector3(0.42, 0.02, 0)], [0.020, 0.018, 0.012])
	for i in 7:
		var x := -0.22 + i * 0.085
		var l := 0.19 * sin(PI * (i + 1.6) / 9.0) + 0.02
		for lado: float in [-1.0, 1.0]: pon.call([Vector3(x, 0.04, 0), Vector3(x + 0.03, 0.055, lado * l * 0.6), Vector3(x + 0.07, 0.02, lado * l)], [0.012, 0.011, 0.004])
	for lado: float in [-1.0, 1.0]: pon.call([Vector3(0.40, 0.02, 0), Vector3(0.50, 0.03, lado * 0.07), Vector3(0.60, 0.02, lado * 0.15)], [0.012, 0.016, 0.004])
	var craneo := SurfaceTool.new()
	craneo.append_from(Valle.bola(0.13, 0.62), 0, Transform3D(Basis.from_scale(Vector3(1.25, 0.8, 0.85)), Vector3(-0.42, 0.04, 0)))
	_pon(n, st.commit(), hueso)
	_pon(n, craneo.commit(), hueso)
	for lado: float in [-1.0, 1.0]: _pon(n, Valle.bola(0.030, 1.0), Mundo.cosa(Color(0.24, 0.16, 0.18)), Vector3(-0.46, 0.085, lado * 0.062))
	return n

func dejar_adentro(n: Node3D) -> void: _adentro.add_child(n)

func _acomodar() -> void:
	var a := smoothstep(0.0, 1.0, abre)
	rotation.z = -0.13 * a # levanta el hocico
	mandibula.rotation.z = 0.37 * a
	_dientes.scale.y = maxf(a, 0.02)
	_dientes.visible = a > 0.02
	_adentro.visible = a > 0.02
	_despierto.visible = a > 0.35
	_dormido.visible = not _despierto.visible
