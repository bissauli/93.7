class_name Sora
extends Node3D
## Sora, de AI-Empire. Aca es quien falta. Mira hacia -Z, con los pies en y = 0.
## Los giros van en sus ejes: X su derecha, Y arriba, -Z al frente, desde los brazos abiertos.

const ACOSTADA := {
	"UpperArm_R": ["X", -0.55, "Z", -0.98], "LowerArm_R": ["X", -0.55, "Z", 0.30], "Hand_R": ["X", -0.35],
	"UpperArm_L": ["Z", 1.35], "Neck": ["X", -0.12], "Head": ["X", -0.10, "Y", -0.16],
}
const SENTADA := {
	"UpperLeg_L": ["X", 1.50], "UpperLeg_R": ["X", 1.50], "LowerLeg_L": ["X", -1.36], "LowerLeg_R": ["X", -1.44], "Foot_L": ["X", -0.3], "Foot_R": ["X", -0.3],
	"UpperArm_L": ["Z", 0.95, "Y", -0.55], "LowerArm_L": ["Z", 0.10, "Y", -0.75], "Hand_L": ["X", 2.4],
	"UpperArm_R": ["Z", -1.30, "X", 0.30], "LowerArm_R": ["Z", -0.50, "Y", 0.80], "Hand_R": ["X", 0.8],
	"Spine": ["X", -0.05, "Z", 0.04], "Neck": ["Y", 0.25, "X", 0.05], "Head": ["Z", 0.08, "X", 0.10, "Y", 0.35],
}
const ALTO := 0.90 # A la escala de Louise

var esqueleto: Skeleton3D
var cara: MeshInstance3D
var _faldas := {} # Lado -> hueso de esa mitad del regazo
var _materiales: Array[ShaderMaterial] = []

func _ready() -> void:
	var modelo: Node3D = load("res://modelos/sora/sora.glb").instantiate()
	add_child(modelo)
	esqueleto = modelo.find_children("*", "Skeleton3D", true, false)[0]
	for mi: MeshInstance3D in modelo.find_children("*", "MeshInstance3D", true, false):
		if mi.find_blend_shape_by_name("blink") >= 0:
			cara = mi
		for i in mi.mesh.get_surface_count():
			mi.set_surface_override_material(i, _material(mi.mesh.surface_get_material(i), mi.name == "Gloves"))
	_regazo(modelo.find_children("Gear*", "MeshInstance3D", true, false)[0])
	# La cola queda fuera: acostada o sentada en el muelle atravesaria todo.
	for h in ["Tail.001", "Tail_001", "TailL.001", "TailL_001", "TailR.001", "TailR_001"]:
		var i := esqueleto.find_bone(h)
		if i >= 0:
			esqueleto.set_bone_pose_scale(i, Vector3.ONE * 0.001)

func _material(de: Material, guante: bool) -> ShaderMaterial:
	var nombre := de.resource_name.get_slice(".", 0)
	var m := ShaderMaterial.new()
	m.shader = load("res://modelos/sora/sora.gdshader")
	m.set_shader_parameter("papel", load("res://luna/papel.png"))
	var dibujo := "res://modelos/sora/%s.webp" % nombre
	if ResourceLoader.exists(dibujo):
		m.set_shader_parameter("dibujo", load(dibujo))
	else:
		m.set_shader_parameter("tinta", Color(1.0, 0.87, 0.79) if guante else (de as BaseMaterial3D).albedo_color)
	m.set_shader_parameter("plano", nombre in ["face", "iris"] or nombre.begins_with("lash"))
	_materiales.append(m)
	if not (nombre in ["face", "iris"] or nombre.begins_with("lash")):
		var c := ShaderMaterial.new()
		c.shader = load("res://modelos/sora/contorno.gdshader")
		m.next_pass = c
		_materiales.append(c)
	return m

func posar(giros: Dictionary) -> void:
	for h: String in giros:
		var b := Basis.IDENTITY
		for i in range(0, giros[h].size(), 2):
			b = Basis({"X": Vector3.RIGHT, "Y": Vector3.UP, "Z": Vector3.BACK}[giros[h][i]], giros[h][i + 1]) * b
		var hueso := esqueleto.find_bone(h)
		var reposo := esqueleto.get_bone_global_rest(hueso).basis.orthonormalized()
		esqueleto.set_bone_pose_rotation(hueso, esqueleto.get_bone_rest(hueso).basis.get_rotation_quaternion() * (reposo.inverse() * b * reposo).get_rotation_quaternion())

## Sentada en un borde a la altura y = 0.
func sentar() -> void:
	posar(SENTADA)
	scale = Vector3.ONE * ALTO
	position.y -= (esqueleto.get_bone_global_rest(esqueleto.find_bone("Hips")).origin.y - 0.10) * ALTO
	for lado: String in _faldas:
		var pierna := esqueleto.find_bone("UpperLeg_" + lado)
		var va := esqueleto.get_bone_global_pose(pierna) * esqueleto.get_bone_global_rest(pierna).affine_inverse()
		var cadera := esqueleto.get_bone_global_rest(pierna).origin * Vector3(0, 1, 1)
		var chata := Transform3D(Basis.from_scale(Vector3(0.92, 1.0, 0.48)), Vector3.ZERO) # apoyada en las piernas, no como campana
		va = va * Transform3D(Basis.IDENTITY, cadera) * chata * Transform3D(Basis.IDENTITY, -cadera)
		esqueleto.set_bone_global_pose(_faldas[lado], va * esqueleto.get_bone_global_rest(_faldas[lado]))

## De figure.gd (AI-Empire): la falda va con los muslos al sentarse.
func _regazo(cloth: MeshInstance3D) -> void:
	var skin: Skin = cloth.skin.duplicate()
	var names := {}
	for i in skin.get_bind_count():
		var bound := str(skin.get_bind_name(i))
		names[bound if bound != "" else esqueleto.get_bone_name(skin.get_bind_bone(i))] = i
	if not (names.has("Hips") and names.has("UpperLeg_L") and names.has("UpperLeg_R")):
		return
	var lap := {}
	for side: String in ["L", "R"]:
		var bone := esqueleto.add_bone("Lap_" + side)
		esqueleto.set_bone_rest(bone, esqueleto.get_bone_global_rest(esqueleto.find_bone("Hips")))
		_faldas[side] = bone
		lap[side] = skin.get_bind_count()
		skin.add_named_bind("Lap_" + side, skin.get_bind_pose(names["Hips"]))
	var made := ArrayMesh.new()
	for s in cloth.mesh.get_surface_count():
		var arrays := cloth.mesh.surface_get_arrays(s)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
		var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
		var es_cola := cloth.mesh.surface_get_material(s).resource_name.begins_with("hair")
		for v in points.size():
			# La falda y el delantal, sin las botas, los brazos ni el mono de la cola.
			if es_cola or points[v].y < 0.425 or points[v].y > 0.95 or points[v].z > 0.25:
				continue
			var en_regazo := smoothstep(0.94, 0.80, points[v].y)
			var k := v * 4
			bones[k] = lap["R" if points[v].x > 0.0 else "L"]
			weights[k] = en_regazo
			bones[k + 1] = names["Hips"]
			weights[k + 1] = 1.0 - en_regazo
			weights[k + 2] = 0.0
			weights[k + 3] = 0.0
		arrays[Mesh.ARRAY_BONES] = bones
		arrays[Mesh.ARRAY_WEIGHTS] = weights
		made.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		made.surface_set_material(s, cloth.mesh.surface_get_material(s))
	var looks: Array[Material] = []
	for s in made.get_surface_count():
		looks.append(cloth.get_surface_override_material(s))
	cloth.mesh = made
	cloth.skin = skin
	for s in looks.size():
		cloth.set_surface_override_material(s, looks[s])

## Palida, sin rubor, y con los guantes afinados hasta hacer de mano.
func demacrar() -> void:
	for mi: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var m := mi.get_surface_override_material(i) as ShaderMaterial
			var nombre: String = mi.mesh.surface_get_material(i).resource_name.get_slice(".", 0)
			if nombre in ["face", "skin"] or mi.name == "Gloves":
				m.set_shader_parameter("palidez", 0.62)
			if nombre == "face":
				m.set_shader_parameter("sin_rubor", true)
			if mi.name == "Gloves": # el mismo tono que la piel del brazo
				m.set_shader_parameter("tinta", Color(0.99, 0.84, 0.74))
	_afinar(find_children("Gloves*", "MeshInstance3D", true, false)[0])

## El borde del guante es mas ancho que el brazo y se ve como una pieza pegada: se ajusta.
func _afinar(guante: MeshInstance3D) -> void:
	var piel: MeshInstance3D = find_children("Skin*", "MeshInstance3D", true, false)[0]
	var brazo: PackedVector3Array = piel.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
	var hecho := ArrayMesh.new()
	var miradas: Array[Material] = []
	for s in guante.mesh.get_surface_count():
		var a := guante.mesh.surface_get_arrays(s)
		var p: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		for lado: float in [-1.0, 1.0]:
			var borde := INF
			for v in p:
				if v.x * lado > 0.0:
					borde = minf(borde, absf(v.x))
			var g := _corte(p, lado, borde, borde + 0.02)
			var b := _corte(brazo, lado, borde - 0.02, borde + 0.02)
			if g.z <= 0.0 or b.z <= 0.0:
				continue
			var cuanto := clampf(b.z / g.z, 0.5, 1.0)
			for i in p.size():
				if p[i].x * lado <= 0.0:
					continue
				var k := smoothstep(borde, borde + 0.09, absf(p[i].x))
				var eje := Vector2(b.x, b.y).lerp(Vector2(g.x, g.y), k)
				var r := (Vector2(p[i].y, p[i].z) - eje) * lerpf(cuanto, 1.0, k)
				p[i] = Vector3(p[i].x, eje.x + r.x, eje.y + r.y)
		a[Mesh.ARRAY_VERTEX] = p
		hecho.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, (guante.mesh as ArrayMesh).surface_get_format(s))
		hecho.surface_set_material(s, guante.mesh.surface_get_material(s))
		miradas.append(guante.get_surface_override_material(s))
	guante.mesh = hecho
	for s in miradas.size():
		guante.set_surface_override_material(s, miradas[s])

## Centro (y, z) y radio del brazo entre dos distancias al medio del cuerpo.
func _corte(p: PackedVector3Array, lado: float, x0: float, x1: float) -> Vector3:
	var lo := Vector2(INF, INF)
	var hi := Vector2(-INF, -INF)
	for v in p:
		if v.x * lado > 0.0 and absf(v.x) >= x0 and absf(v.x) <= x1:
			lo = lo.min(Vector2(v.y, v.z))
			hi = hi.max(Vector2(v.y, v.z))
	if lo.x > hi.x:
		return Vector3.ZERO
	var c := (lo + hi) * 0.5
	return Vector3(c.x, c.y, (hi - lo).length() * 0.5)

## El punto mas al frente de la cara en (x, y), en ejes del esqueleto en reposo.
func en_la_cara(x: float, y: float) -> Vector3:
	var mejor := Vector3(x, y, INF)
	var cerca := 0.012
	while is_inf(mejor.z) and cerca < 0.1:
		for s in cara.mesh.get_surface_count():
			var p: PackedVector3Array = cara.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
			for v in p:
				if v.z < mejor.z and Vector2(v.x - x, v.y - y).length() < cerca and cara.mesh.surface_get_material(s).resource_name.begins_with("face"):
					mejor.z = v.z
		cerca *= 1.6
	return mejor

func cara_de(valores: Dictionary) -> void:
	for i in cara.get_blend_shape_count():
		cara.set_blend_shape_value(i, valores.get(String(cara.mesh.get_blend_shape_name(i)), 0.0))

func poner(nombre: String, valor: Variant) -> void:
	for m in _materiales:
		m.set_shader_parameter(nombre, valor)

func hueso_en(nombre: String) -> Vector3:
	return esqueleto.global_transform * esqueleto.get_bone_global_pose(esqueleto.find_bone(nombre)).origin
