class_name Cama
extends Node3D
## La cama en medio del rio: Sora enferma, la maquina que respira por ella y la mano.

const TOPE := 0.55 # donde apoya el cuerpo
const MANO := Vector3(-0.07, 0.60, 0.46)
const CICLO := 4.5
const LARGO := CICLO * 3.0 # tres respiraciones distintas; la tercera se traba
const ESCALA := 0.9 # la misma que sentada: a la medida de Louise
# Cuerpo bajo la frazada: x, alto, medio ancho.
const PERFIL := [
	[-0.47, 0.195, 0.20], [-0.28, 0.200, 0.18], [-0.06, 0.165, 0.20], [0.18, 0.105, 0.17],
	[0.40, 0.100, 0.14], [0.62, 0.075, 0.12], [0.76, 0.135, 0.13], [0.86, 0.060, 0.12], [0.98, 0.0, 0.10],
]

var respira := 1.0 # 0 = se detuvo
var fase := 0.0
var agarrada := 0.0
var sora: Sora
var _frazada := ArrayMesh.new()
var _doblez := ArrayMesh.new()
var _telas: Array[ShaderMaterial] = []
var _fuelle: MeshInstance3D
var _linea: ShaderMaterial
var _base := {} # hueso -> giro acostada, sobre el que se suma lo de cada cuadro
var _gotas: Array = []
var _lagrima: MeshInstance3D
var _ruta_lagrima: Array[Vector3] = []

## Aire en los pulmones (0..1) segun el segundo: entra a los tirones, retiene, sale y espera.
static func aire(t: float) -> float:
	var n := int(floorf(t / CICLO)) % 3
	var s := fposmod(t, CICLO)
	if n == 2: # se traba: dos intentos cortos antes de que entre
		var tiron := 0.30 * _campana(s, 0.30, 0.22) + 0.42 * _campana(s, 0.90, 0.24)
		var hondo := smoothstep(1.35, 2.2, s) * (1.0 - smoothstep(2.5, 3.9, s))
		return maxf(tiron, hondo)
	var entra := 0.55 * smoothstep(0.0, 0.55, s) + 0.45 * smoothstep(0.75, 1.45, s)
	return entra * (1.0 - smoothstep(1.85, 3.4 + 0.3 * n, s))

static func _campana(x: float, centro: float, ancho: float) -> float:
	var q := (x - centro) / ancho
	return exp(-q * q)

# ---------- manos ----------
## Cierra los dedos hacia la palma. `base` guarda la pose de partida de cada hueso.
static func curvar(e: Skeleton3D, lado: String, cuanto: float, base: Dictionary) -> void:
	var mano := e.find_bone("Hand_" + lado)
	var palma := e.get_bone_global_rest(mano).basis.inverse() * Vector3.DOWN
	var normal := (e.get_bone_global_pose(mano).basis * palma).normalized()
	for dedo in ["Index", "Middle", "Ring", "Little"]:
		var k := 0.85 if dedo == "Index" else (1.0 if dedo == "Middle" else 1.15)
		for tramo in ["Proximal", "Intermediate", "Distal"]:
			var i := e.find_bone(dedo + tramo + "_" + lado)
			if i < 0:
				continue
			if not base.has(i):
				base[i] = e.get_bone_pose_rotation(i)
			e.set_bone_pose_rotation(i, base[i])
		for tramo in ["Proximal", "Intermediate", "Distal"]:
			var i := e.find_bone(dedo + tramo + "_" + lado)
			if i < 0:
				continue
			var g := e.get_bone_global_pose(i)
			var hijos := e.get_bone_children(i)
			var largo := (e.get_bone_global_pose(hijos[0]).origin - g.origin) if hijos.size() else g.basis.y
			_rotar(e, i, Basis(largo.normalized().cross(normal).normalized(), cuanto * k))

static func _rotar(e: Skeleton3D, i: int, giro: Basis) -> void:
	var padre := e.get_bone_global_pose(e.get_bone_parent(i)).basis.orthonormalized()
	var nuevo := giro * e.get_bone_global_pose(i).basis.orthonormalized()
	e.set_bone_pose_rotation(i, (padre.inverse() * nuevo).get_rotation_quaternion())

## Gira `hueso` para que `hijo` apunte a `meta` (en ejes del esqueleto).
func _apuntar(hueso: String, hijo: String, meta: Vector3) -> void:
	var e := sora.esqueleto
	var i := e.find_bone(hueso)
	var o := e.get_bone_global_pose(i).origin
	var va := (e.get_bone_global_pose(e.find_bone(hijo)).origin - o).normalized()
	_rotar(e, i, Basis(Quaternion(va, (meta - o).normalized())))

## Un punto de la cama en ejes del esqueleto.
func _al_hueso(p: Vector3) -> Vector3:
	return sora.esqueleto.global_transform.affine_inverse() * to_global(p)

func _brazo() -> void:
	# El brazo descansa en el colchon: codo, muneca y la palma hacia abajo.
	_apuntar("UpperArm_R", "LowerArm_R", _al_hueso(Vector3(-0.33, TOPE + 0.050, 0.31)))
	_apuntar("LowerArm_R", "Hand_R", _al_hueso(Vector3(-0.15, TOPE + 0.043, 0.43)))
	var e := sora.esqueleto
	var mano := e.find_bone("Hand_R")
	var medio := e.find_bone("MiddleProximal_R")
	var inv := e.global_transform.basis.inverse() * global_transform.basis
	var dedos := (inv * Vector3(0.80, -0.05, 0.45)).normalized()
	var abajo := (inv * Vector3.DOWN)
	abajo = (abajo - dedos * abajo.dot(dedos)).normalized()
	var va := (e.get_bone_global_pose(medio).origin - e.get_bone_global_pose(mano).origin).normalized()
	_rotar(e, mano, Basis(Quaternion(va, dedos)))
	var palma := e.get_bone_global_pose(mano).basis * (e.get_bone_global_rest(mano).basis.inverse() * Vector3.DOWN)
	palma = (palma - dedos * palma.dot(dedos)).normalized()
	_rotar(e, mano, Basis(dedos, palma.signed_angle_to(abajo, dedos)))

# ---------- mallas ----------
func _pieza(malla: Mesh, m: Material, p: Vector3, padre: Node3D = self) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = malla
	mi.material_override = m
	mi.position = p
	padre.add_child(mi)
	return mi

static func caja(t: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = t
	return b

## Caja de cantos redondeados. `hundido` marca un hueco donde apoya la cabeza.
static func _blanda(t: Vector3, r: float, hundido := 0.0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var medio := t * 0.5
	var nucleo := (medio - Vector3.ONE * r).max(Vector3.ZERO)
	const N := 12
	for eje in 3:
		for lado: float in [-1.0, 1.0]:
			for i in N:
				for j in N:
					var q: Array[Vector2] = [Vector2(i, j), Vector2(i + 1, j), Vector2(i + 1, j + 1), Vector2(i, j + 1)]
					var orden := [0, 2, 1, 0, 3, 2] if lado > 0.0 else [0, 1, 2, 0, 2, 3]
					for k: int in orden:
						var u := q[k] / N * 2.0 - Vector2.ONE
						var p := Vector3.ZERO
						p[eje] = lado * medio[eje]
						p[(eje + 1) % 3] = signf(u.x) * pow(absf(u.x), 0.7) * medio[(eje + 1) % 3]
						p[(eje + 2) % 3] = signf(u.y) * pow(absf(u.y), 0.7) * medio[(eje + 2) % 3]
						var dentro := p.clamp(-nucleo, nucleo)
						var n := (p - dentro).normalized()
						var v := dentro + n * r
						if hundido > 0.0 and v.y > 0.0:
							v.y -= hundido * exp(-(v.x * v.x + v.z * v.z) / 0.012)
						st.set_normal(n)
						st.add_vertex(v)
	return st.commit()

func _tubo(puntos: Array, radio: float, m: Material) -> void:
	var r := []
	r.resize(puntos.size())
	r.fill(radio)
	_pieza(Mundo.tubo(puntos, r, 8), m, Vector3.ZERO)

static func _mate(c: Color, alfa := 1.0) -> ShaderMaterial:
	return Mundo.cosa(c, alfa)

func _tela(x: float, z: float, pecho: float) -> float:
	var alto := 0.0
	var ancho := 0.2
	for i in PERFIL.size() - 1:
		var a: Array = PERFIL[i]
		var b: Array = PERFIL[i + 1]
		if x >= a[0] and x <= b[0]:
			var k := smoothstep(0.0, 1.0, (x - a[0]) / (b[0] - a[0]))
			alto = lerpf(a[1], b[1], k)
			ancho = lerpf(a[2], b[2], k)
	alto += pecho * _campana(x, -0.42, 0.17)
	var u := absf(z) / (ancho * 1.35)
	var cuerpo := alto * pow(maxf(1.0 - u * u, 0.0), 0.65)
	if x > 0.12: # las dos piernas se adivinan
		cuerpo *= 1.0 - 0.28 * _campana(z, 0.0, 0.035) * smoothstep(0.12, 0.3, x)
	var pliegues := 0.006 * sin(x * 23.0 + z * 9.0) * sin(z * 31.0 - x * 7.0) + 0.004 * sin((x + absf(z) * 1.7) * 41.0)
	var y := TOPE + 0.014 + cuerpo + pliegues * smoothstep(0.0, 0.09, absf(z) - ancho * 0.45)
	# Pasado el borde del colchon, cae.
	var fuera := maxf(absf(z) - 0.445, 0.0)
	return y - fuera * (3.6 + 0.10 * sin(x * 9.0) + 0.05 * sin(x * 23.0))

## Arma la frazada (o la sabana doblada) entre dos x, una sola vez. El alto crece parejo con el aire:
## UV.x = cuanto sube cada punto por metro de pecho, UV2 = su pendiente. Lo mueve tela.gdshader.
func _tender(malla: ArrayMesh, x0: float, x1: float, sube: float, nx: int) -> void:
	const NZ := 44
	var v := PackedVector3Array()
	var n := PackedVector3Array()
	var aire_y := PackedVector2Array()
	var aire_n := PackedVector2Array()
	var idx := PackedInt32Array()
	for i in nx + 1:
		var x := lerpf(x0, x1, float(i) / nx)
		for j in NZ + 1:
			var z := lerpf(-0.53, 0.53, float(j) / NZ)
			# del lado del brazo se recoge, por dentro, para no taparlo
			z = minf(z, clampf(0.11 + (x + 0.47) * 1.15, 0.11, 0.53))
			var y := _tela(x, z, 0.0)
			var d := _pendiente(x, z, 0.0)
			v.append(Vector3(x, y + sube, z))
			n.append(Vector3(-d.x, 1.0, -d.y).normalized())
			aire_y.append(Vector2(_tela(x, z, 1.0) - y, 0.0))
			aire_n.append(_pendiente(x, z, 1.0) - d)
	for i in nx:
		for j in NZ:
			var a := i * (NZ + 1) + j
			var b := a + NZ + 1
			idx.append_array([a, b, a + 1, a + 1, b, b + 1])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = v
	arr[Mesh.ARRAY_NORMAL] = n
	arr[Mesh.ARRAY_TEX_UV] = aire_y
	arr[Mesh.ARRAY_TEX_UV2] = aire_n
	arr[Mesh.ARRAY_INDEX] = idx
	malla.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)

func _pendiente(x: float, z: float, pecho: float) -> Vector2:
	return Vector2(_tela(x + 0.006, z, pecho) - _tela(x - 0.006, z, pecho), _tela(x, z + 0.006, pecho) - _tela(x, z - 0.006, pecho)) / 0.012

# ---------- armado ----------
func _ready() -> void:
	_muebles()
	_paciente()
	_maquinas()

func _muebles() -> void:
	var metal := _mate(Color(0.62, 0.66, 0.82))
	var panel := _mate(Color(0.86, 0.85, 0.92))
	var goma := _mate(Color(0.24, 0.21, 0.34))
	var sabana := _mate(Color(0.93, 0.93, 0.95))
	_pieza(_blanda(Vector3(2.0, 0.17, 0.88), 0.06), sabana, Vector3(0, TOPE - 0.085, 0))
	_pieza(_blanda(Vector3(2.08, 0.08, 0.90), 0.025), metal, Vector3(0, TOPE - 0.21, 0))
	# cabecera y piecera: dos postes y un panel
	for c: Array in [[-1.07, 1.02], [1.07, 0.80]]:
		for z: float in [-0.48, 0.48]:
			_tubo([Vector3(c[0], -0.6, z), Vector3(c[0], c[1], z)], 0.024, metal)
		_tubo([Vector3(c[0], c[1], -0.48), Vector3(c[0], c[1] + 0.05, 0), Vector3(c[0], c[1], 0.48)], 0.022, metal)
		_pieza(_blanda(Vector3(0.035, c[1] - 0.52, 0.86), 0.016), panel, Vector3(c[0], (c[1] + 0.46) * 0.5, 0))
		for z: float in [-0.48, 0.48]:
			var rueda := CylinderMesh.new()
			rueda.top_radius = 0.07
			rueda.bottom_radius = 0.07
			rueda.height = 0.05
			_pieza(rueda, goma, Vector3(c[0], -0.64, z)).rotation.x = PI / 2
	# baranda del lado de atras; la de este lado esta baja para poder tocarla
	_tubo([Vector3(-0.85, TOPE - 0.18, -0.50), Vector3(-0.82, TOPE + 0.24, -0.50), Vector3(0.45, TOPE + 0.24, -0.50), Vector3(0.48, TOPE - 0.18, -0.50)], 0.018, metal)
	for x: float in [-0.55, -0.25, 0.05, 0.30]:
		_tubo([Vector3(x, TOPE - 0.18, -0.50), Vector3(x, TOPE + 0.235, -0.50)], 0.009, metal)
	_tubo([Vector3(-0.85, TOPE - 0.24, 0.455), Vector3(0.48, TOPE - 0.24, 0.455)], 0.018, metal)
	_pieza(_blanda(Vector3(0.46, 0.13, 0.66), 0.062, 0.050), _mate(Color(0.975, 0.97, 0.965)), Vector3(-0.73, TOPE + 0.045, 0))
	_tender(_frazada, -0.47, 1.02, 0.0, 70)
	_tender(_doblez, -0.485, -0.35, 0.012, 8)
	_telas = [Mundo.cosa(Color(0.74, 0.80, 0.92), 1.0, "tela", {"tejido": 1.0, "puntas": Vector2(-0.47, 1.02)}), Mundo.cosa(Color(0.95, 0.945, 0.95), 1.0, "tela", {"puntas": Vector2(-0.485, -0.35)})]
	_pieza(_frazada, _telas[0], Vector3.ZERO).extra_cull_margin = 0.1
	_pieza(_doblez, _telas[1], Vector3.ZERO).extra_cull_margin = 0.1

func _paciente() -> void:
	sora = Sora.new()
	add_child(sora)
	sora.transform = Transform3D(Basis(Vector3(0, 0, 1), Vector3(-1, 0, 0), Vector3(0, -1, 0)) * ESCALA, Vector3(0.66, TOPE + 0.085, 0))
	sora.posar(Sora.ACOSTADA)
	var e := sora.esqueleto
	for h in ["LowerArm_L", "LowerLeg_L", "LowerLeg_R", "UpperLeg_L", "UpperLeg_R"]: # quedan bajo la frazada
		e.set_bone_pose_scale(e.find_bone(h), Vector3.ONE * 0.01)
	for h in ["Breast_Root"]:
		e.set_bone_pose_scale(e.find_bone(h), Vector3.ONE * 0.6)
	# Que la cabeza quede sobre la almohada.
	var cabeza := to_local(sora.hueso_en("Head"))
	sora.position += Vector3(-0.66 - cabeza.x, TOPE + 0.125 - cabeza.y, 0)
	sora.demacrar()
	for mi: MeshInstance3D in sora.find_children("*", "MeshInstance3D", true, false):
		if mi.name == "Pants":
			mi.visible = false
		if mi.name == "Gear": # sin delantal ni cofia: quedan solo las orejas
			for i in mi.mesh.get_surface_count():
				if mi.mesh.surface_get_material(i).resource_name.get_slice(".", 0) != "hair":
					(mi.get_surface_override_material(i) as ShaderMaterial).set_shader_parameter("fuerza", 0.0)
					((mi.get_surface_override_material(i) as ShaderMaterial).next_pass as ShaderMaterial).set_shader_parameter("fuerza", 0.0)
		if mi.name == "Shirt": # camison de hospital
			(mi.get_surface_override_material(0) as ShaderMaterial).set_shader_parameter("tinta", Color(0.90, 0.94, 1.0))
	for h in ["Chest", "Neck", "Head", "Shoulder_L", "Shoulder_R"]:
		_base[h] = e.get_bone_pose_rotation(e.find_bone(h))

	# Sudor, lagrima y canula van pegados a la cabeza.
	var pegado := BoneAttachment3D.new()
	e.add_child(pegado)
	pegado.bone_name = "Head"
	var a_cabeza := e.get_bone_global_rest(e.find_bone("Head")).affine_inverse()
	var h0 := e.get_bone_global_rest(e.find_bone("Head")).origin
	var en_cara := func(x: float, y: float) -> Vector3:
		return sora.en_la_cara(h0.x + x, h0.y + y) + Vector3(0, 0, -0.003)
	var agua := _mate(Color(0.62, 0.78, 0.94), 0.80)
	var gota := SphereMesh.new()
	gota.radius = 0.0026
	gota.height = 0.007
	for d: Vector2 in [Vector2(0.052, 0.082), Vector2(-0.034, 0.094), Vector2(-0.080, 0.050), Vector2(0.074, 0.004)]:
		var g := _pieza(gota, agua, a_cabeza * (en_cara.call(d.x, d.y) as Vector3), pegado)
		_gotas.append([g, g.position])
	for y: float in [0.030, 0.014, -0.004, -0.022]:
		_ruta_lagrima.append(a_cabeza * (en_cara.call(0.066, y) as Vector3))
	_lagrima = _pieza(gota, agua, _ruta_lagrima[0], pegado)
	var canula := _mate(Color(0.60, 0.78, 0.82), 0.9)
	var nariz: Vector3 = a_cabeza * ((en_cara.call(0.0, 0.006) as Vector3) + Vector3(0, 0, -0.004))
	for lado: float in [-1.0, 1.0]:
		var mejilla: Vector3 = a_cabeza * ((en_cara.call(lado * 0.050, 0.004) as Vector3) + Vector3(0, 0, -0.003))
		var sien: Vector3 = a_cabeza * (h0 + Vector3(lado * 0.105, 0.030, -0.015))
		var puntos := [nariz, mejilla, sien]
		for i in 2:
			var cil := CylinderMesh.new()
			var d: Vector3 = puntos[i + 1] - puntos[i]
			cil.top_radius = 0.0017
			cil.bottom_radius = 0.0017
			cil.height = d.length() + 0.003
			_pieza(cil, canula, (puntos[i] + puntos[i + 1]) * 0.5, pegado).quaternion = Quaternion(Vector3.UP, d.normalized())

func _maquinas() -> void:
	var caja_m := _mate(Color(0.78, 0.76, 0.87))
	var oscuro := _mate(Color(0.33, 0.32, 0.50))
	var metal := _mate(Color(0.62, 0.66, 0.82))
	_pieza(_blanda(Vector3(0.40, 0.80, 0.32), 0.04), caja_m, Vector3(-1.12, 0.62, -0.80))
	_tubo([Vector3(-1.12, -0.6, -0.80), Vector3(-1.12, 0.25, -0.80)], 0.03, metal)
	var f := CylinderMesh.new()
	f.top_radius = 0.09
	f.bottom_radius = 0.09
	f.height = 0.24
	_fuelle = _pieza(f, _mate(Color(0.50, 0.68, 0.84), 0.8), Vector3(-1.12, 1.15, -0.80))
	for i in 3:
		_pieza(caja(Vector3(0.05, 0.05, 0.02)), oscuro, Vector3(-1.22 + i * 0.09, 0.90, -0.635))
	_tubo([Vector3(-0.66, TOPE + 0.11, -0.12), Vector3(-0.80, TOPE + 0.06, -0.28), Vector3(-0.98, TOPE + 0.05, -0.48), Vector3(-1.08, 0.92, -0.66)], 0.006, _mate(Color(0.60, 0.78, 0.82), 0.9))
	# suero
	_tubo([Vector3(0.20, -0.6, -0.78), Vector3(0.20, 1.72, -0.78)], 0.014, metal)
	_tubo([Vector3(0.10, 1.72, -0.78), Vector3(0.30, 1.72, -0.78)], 0.010, metal)
	_pieza(_blanda(Vector3(0.11, 0.20, 0.05), 0.025), _mate(Color(0.62, 0.74, 0.88), 0.85), Vector3(0.10, 1.58, -0.78))
	_tubo([Vector3(0.10, 1.48, -0.78), Vector3(0.04, 1.0, -0.66), Vector3(-0.05, TOPE + 0.24, -0.35), Vector3(-0.22, TOPE + 0.31, 0.02), Vector3(-0.20, TOPE + 0.072, 0.40)], 0.0032, _mate(Color(0.46, 0.56, 0.74), 0.95))
	_tubo([Vector3(-0.21, TOPE + 0.074, 0.388), Vector3(-0.17, TOPE + 0.066, 0.425)], 0.007, _mate(Color(0.80, 0.82, 0.84)))
	# monitor
	_tubo([Vector3(-0.42, -0.6, -0.86), Vector3(-0.42, 1.25, -0.86)], 0.018, metal)
	_pieza(_blanda(Vector3(0.50, 0.36, 0.08), 0.025), oscuro, Vector3(-0.42, 1.38, -0.86))
	var q := QuadMesh.new()
	q.size = Vector2(0.44, 0.29)
	var s := Shader.new()
	s.code = """shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
uniform float vivo = 1.0;
uniform float reloj = 0.0;
void fragment() {
	float x = UV.x * 4.0;
	float q = abs(fract(x + 0.11 * sin(floor(x) * 7.0)) - 0.5);
	float y = 0.5 - vivo * (0.34 * exp(-q * q * 900.0) - 0.12 * exp(-(q - 0.06) * (q - 0.06) * 1500.0));
	y += 0.006 * sin(UV.x * 40.0);
	float l = smoothstep(0.034, 0.012, abs(UV.y - y));
	float cuadro = max(step(0.94, fract(UV.x * 11.0)), step(0.94, fract(UV.y * 7.0)));
	float barrido = fract(UV.x - reloj / 3.2);
	vec3 fondo = mix(vec3(0.17, 0.17, 0.31), vec3(0.27, 0.27, 0.44), 0.6 * cuadro);
	ALBEDO = mix(fondo, vec3(0.74, 0.93, 0.86), l * (0.2 + 0.8 * barrido));
}"""
	_linea = ShaderMaterial.new()
	_linea.shader = s
	_pieza(q, _linea, Vector3(-0.42, 1.38, -0.815))

# ---------- cada cuadro ----------
func _giro(hueso: String, eje: Vector3, cuanto: float) -> void:
	var e := sora.esqueleto
	var i := e.find_bone(hueso)
	var reposo := e.get_bone_global_rest(i).basis.orthonormalized()
	e.set_bone_pose_rotation(i, _base[hueso] * (reposo.inverse() * Basis(eje, cuanto) * reposo).get_rotation_quaternion())

func _process(dt: float) -> void:
	if not is_visible_in_tree():
		return
	fase += dt
	var r := aire(fase) * respira
	# Cada tanto una punzada: aprieta la cara y gira la cabeza.
	var punzada := _campana(fposmod(fase, 8.7), 3.4, 0.55) * respira
	var alivio := 0.25 * agarrada
	var dolor := clampf(respira * (0.75 + 0.25 * punzada - alivio * (1.0 - punzada)), 0.0, 1.0)
	_giro("Chest", Vector3.RIGHT, 0.085 * r)
	_giro("Shoulder_L", Vector3.BACK, -0.09 * r)
	_giro("Shoulder_R", Vector3.BACK, 0.09 * r)
	_giro("Neck", Vector3.RIGHT, 0.10 * r + 0.07 * punzada)
	_giro("Head", Vector3.UP, 0.22 * punzada - 0.04 * sin(fase * 0.7) * respira)
	_brazo()
	curvar(sora.esqueleto, "R", 0.16 + 0.20 * agarrada * respira + 0.22 * punzada, _base)
	# Sin respirar queda quieta y seria, no sonriendo.
	sora.cara_de({
		"blink": 1.0,
		"sad": lerpf(0.75, 1.0, dolor),
		"frown": lerpf(0.45, 1.0, dolor) * (1.0 - smoothstep(0.15, 0.7, r)),
		"angry": 0.35 * dolor + 0.45 * punzada,
		"oh": 0.55 * smoothstep(0.05, 0.75, r),
		"ee": 0.35 * punzada,
	})
	for k in _gotas.size():
		var baja := fposmod(fase / 9.0 + k * 0.37, 1.0)
		(_gotas[k][0] as Node3D).position = _gotas[k][1] + Vector3(0, -0.012 * baja, 0.0008 * baja)
		(_gotas[k][0] as Node3D).scale = Vector3.ONE * smoothstep(0.0, 0.15, baja)
	var t := fposmod(fase / 7.0, 1.0) * (_ruta_lagrima.size() - 1)
	var i := int(t)
	_lagrima.position = _ruta_lagrima[i].lerp(_ruta_lagrima[i + 1], t - i)
	for m in _telas:
		m.set_shader_parameter("pecho", 0.055 * r)
	_fuelle.scale.y = 0.45 + 0.55 * r
	_fuelle.position.y = 1.02 + 0.12 * _fuelle.scale.y
	_linea.set_shader_parameter("reloj", fase)
	_linea.set_shader_parameter("vivo", respira)
