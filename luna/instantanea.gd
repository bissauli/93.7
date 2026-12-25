class_name Instantanea
extends Node3D
## La camara instantanea, de papel y tinta como todo lo demas. Mira a +Z; mide 1 de ancho y se apoya en y = 0.
## Las seis franjas son las seis zonas. No sabe nada de fotos: la mueve el visor.

const CREMA := Color(0.97, 0.92, 0.84)
const CIRUELA := Color(0.42, 0.34, 0.55)
const RANURA := Vector3(0, 0.155, 0.53) # por donde sale la foto
const OCULAR := Vector3(-0.25, 0.79, -0.13) # por donde se mira, atras
const FRANJAS := [Color(0.76, 0.66, 0.90), Color(0.98, 0.70, 0.60), Color(0.96, 0.76, 0.34), Color(0.90, 0.40, 0.28), Color(0.66, 0.68, 0.76), Color(0.52, 0.78, 0.46)]

func _init() -> void:
	var caja := func(a: Vector3, r := 0.02) -> ArrayMesh:
		var p := Vector2(a.z, a.y) * 0.5
		return prisma([Vector2(-p.x, -p.y), Vector2(p.x, -p.y), p, Vector2(-p.x, p.y)], r, a.x)
	_pon(prisma([Vector2(-0.50, 0.0), Vector2(0.53, 0.0), Vector2(0.53, 0.29), Vector2(-0.50, 0.29)], 0.05, 1.0), CIRUELA)
	_pon(prisma([Vector2(-0.49, 0.27), Vector2(0.40, 0.27), Vector2(0.40, 0.90), Vector2(0.12, 0.90), Vector2(-0.49, 0.46)], 0.05, 0.97), CREMA)
	_pon(caja.call(Vector3(0.74, 0.030, 0.02), 0.009), Color(0.16, 0.12, 0.24), RANURA) # la ranura
	# La cara: el lente, el flash, la ventanita y el boton.
	_pon(caja.call(Vector3(0.86, 0.50, 0.05)), CIRUELA.lightened(0.10), Vector3(0, 0.595, 0.405))
	for q: Array in [[0.205, 0.10, 0.455, CREMA], [0.165, 0.14, 0.475, CIRUELA.darkened(0.25)], [0.115, 0.15, 0.480, Color(0.55, 0.74, 0.88)], [0.060, 0.16, 0.480, Color(0.17, 0.13, 0.28)]]:
		_pon(rosca(q[0], q[1]), q[3], Vector3(0, 0.56, q[2]))
	_pon(Valle.bola(0.022), Color(1, 1, 1), Vector3(-0.055, 0.625, 0.560))
	_pon(caja.call(Vector3(0.21, 0.13, 0.05)), Color(1.0, 0.95, 0.76), Vector3(-0.285, 0.745, 0.425))
	for i in 3: _pon(caja.call(Vector3(0.17, 0.006, 0.01), 0.002), Color(0.86, 0.74, 0.55), Vector3(-0.285, 0.715 + i * 0.03, 0.453))
	_pon(caja.call(Vector3(0.15, 0.12, 0.05)), CREMA, Vector3(0.29, 0.745, 0.425))
	_pon(caja.call(Vector3(0.09, 0.065, 0.05), 0.01), Color(0.40, 0.52, 0.72), Vector3(0.29, 0.745, 0.437))
	_pon(rosca(0.058, 0.07), Pantalla.MANDARINA, Vector3(0.30, 0.475, 0.44))
	# Las franjas bajan del lente a la ranura, y por atras cruzan toda la espalda.
	var caida := atan2(0.44, 0.61)
	for i in 6:
		var x := (i - 2.5) * 0.036
		_pon(caja.call(Vector3(0.036, 0.062, 0.02), 0.004), FRANJAS[i], Vector3(x, 0.232, 0.532))
		_pon(caja.call(Vector3(0.036, 0.012, 0.66), 0.004), FRANJAS[i], Vector3(x + 0.12, 0.684, -0.188), Vector3(-caida, 0, 0))
	# El ocular.
	_pon(caja.call(Vector3(0.26, 0.24, 0.30), 0.04), CIRUELA, OCULAR + Vector3(0, 0, 0.15))
	_pon(caja.call(Vector3(0.18, 0.16, 0.03), 0.014), Color(0.90, 0.95, 0.97), OCULAR)
	# La correa.
	_pon(Mundo.tubo([Vector3(0.49, 0.52, 0.10), Vector3(0.62, 0.42, 0.12), Vector3(0.66, 0.02, 0.05), Vector3(0.60, -0.34, -0.02), Vector3(0.53, -0.02, -0.10), Vector3(0.49, 0.36, -0.16)], [0.020, 0.022, 0.022, 0.022, 0.022, 0.020], 8, 7), Color(0.90, 0.46, 0.36))

func _pon(malla: Mesh, c: Color, p := Vector3.ZERO, giro := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = malla
	mi.material_override = Mundo.cosa(c)
	mi.position = p
	mi.rotation = giro
	add_child(mi)
	return mi

## Un cilindro corto que mira a +Z, con el canto redondeado.
static func rosca(r: float, alto: float) -> ArrayMesh:
	var p := []
	for i in 28: p.append(Vector2.from_angle(i * TAU / 28.0) * r)
	var m := prisma(p, 0.0, alto, minf(alto * 0.25, 0.015))
	var st := SurfaceTool.new()
	st.append_from(m, 0, Transform3D(Basis(Vector3.UP, -PI / 2), Vector3.ZERO))
	return st.commit()

## Un perfil convexo [z, y], de esquinas redondas, estirado a lo largo de X. Sin cantos vivos: asi la tinta no se corta.
static func prisma(perfil: Array, r: float, ancho: float, bisel := -1.0) -> ArrayMesh:
	var n := perfil.size()
	if bisel < 0.0: bisel = r * 0.8
	var pts := PackedVector2Array()
	var nor := PackedVector2Array()
	for i in n:
		var p: Vector2 = perfil[i]
		var a := (p - (perfil[(i + n - 1) % n] as Vector2)).normalized()
		var b := ((perfil[(i + 1) % n] as Vector2) - p).normalized()
		var na := Vector2(a.y, -a.x) # hacia afuera, girando al reves de las agujas
		var nb := Vector2(b.y, -b.x)
		var medio := (na + nb).normalized()
		var c := p - medio * r / maxf(medio.dot(na), 0.2)
		var pasos := 5 if r > 0.0 else 1
		for k in pasos:
			var u := na.slerp(nb, k / (pasos - 1.0)) if pasos > 1 else medio
			pts.append(c + u * r)
			nor.append(u)
	var m := pts.size()
	var centro := Vector2.ZERO
	for q in pts: centro += q / m
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for j in 10: # cinco vueltas de bisel de cada lado
		var lado := -1.0 if j < 5 else 1.0
		var g := (j if j < 5 else 9 - j) * PI / 8.0 # 0 = la tapa
		var x := lado * (ancho * 0.5 - bisel * (1.0 - cos(g)))
		for i in m:
			var q := pts[i] - nor[i] * bisel * (1.0 - sin(g))
			st.set_normal(Vector3(lado * cos(g), nor[i].y * sin(g), nor[i].x * sin(g)).normalized())
			st.set_uv(Vector2(float(i) / m, j / 9.0))
			st.add_vertex(Vector3(x, q.y, q.x))
	for j in 9:
		for i in m:
			var a := j * m + i
			var b := j * m + (i + 1) % m
			for v: int in [a, b, a + m, b, b + m, a + m]: st.add_index(v)
	for lado: int in [0, 1]:
		st.set_normal(Vector3(lado * 2 - 1, 0, 0))
		st.set_uv(Vector2.ZERO)
		st.add_vertex(Vector3((lado * 2 - 1) * ancho * 0.5, centro.y, centro.x))
		for i in m:
			var a := lado * 9 * m + i
			var b := lado * 9 * m + (i + 1) % m
			for v: int in ([b, a, 10 * m] if lado == 0 else [a, b, 10 * m + 1]): st.add_index(v)
	return st.commit()
