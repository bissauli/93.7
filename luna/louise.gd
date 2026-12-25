class_name Louise
extends Node3D
## Louise sentada. Se le dice que siente; no sabe quien sopla.

signal cayo_lagrima

const CADERA := 0.685 # de la planta de los pies a donde apoya, en el modelo de pie

# hueso -> [eje, giro, eje, giro...] en ejes del esqueleto (X derecha de pantalla, Y arriba, Z al frente)
const SENTADA := {
	"UpperLeg_L": ["Y", 0.05, "X", -1.50], "UpperLeg_R": ["Y", -0.05, "X", -1.50],
	"LowerLeg_L": ["X", 1.42], "LowerLeg_R": ["X", 1.36], "Foot_L": ["X", 0.35], "Foot_R": ["X", 0.28],
	"UpperArm_L": ["Z", -1.30, "X", -0.30], "UpperArm_R": ["Z", 1.30, "X", -0.30],
	"LowerArm_L": ["Z", -0.55, "Y", -0.75], "LowerArm_R": ["Z", 0.55, "Y", 0.75],
	"Hand_L": ["X", -0.9], "Hand_R": ["X", -0.9],
	"falda_1_1": ["X", -1.40], "falda_8_1": ["X", -1.40], "falda_1_3": ["X", 0.75], "falda_8_3": ["X", 0.75],
	"falda_2_1": ["X", -1.30], "falda_7_1": ["X", -1.30], "falda_2_3": ["X", 0.65], "falda_7_3": ["X", 0.65],
	"falda_3_1": ["X", -0.95, "Z", 0.35], "falda_6_1": ["X", -0.95, "Z", -0.35],
	"falda_4_1": ["X", 0.85], "falda_5_1": ["X", 0.85],
}

# Encima de SENTADA, cuando esta en el pasto y no en el borde del muelle.
const EN_EL_PASTO := {
	"UpperLeg_L": ["Y", 0.06, "X", -1.47], "UpperLeg_R": ["Y", -0.06, "X", -1.47],
	"LowerLeg_L": ["X", 0.05], "LowerLeg_R": ["X", 0.12], "Foot_L": ["X", -0.15], "Foot_R": ["X", -0.10],
	"falda_1_3": ["X", 0.0], "falda_8_3": ["X", 0.0], "falda_2_3": ["X", 0.0], "falda_7_3": ["X", 0.0],
}
# El brazo que ofrece algo al lugar de al lado, palma arriba.
const OFRECE := {"UpperArm_R": ["Z", 0.80, "Y", 0.50], "LowerArm_R": ["Z", -0.35, "Y", 0.15], "Hand_R": ["X", 2.5]}

var ofrece := 0.0
var ella: Ella
var ritmo := 0.0
var animo := 0.0 # 0 llora, 1 en calma
var levantada := 0.0 # 0 mira el regazo, 1 mira lo que tiene enfrente
var mirar := Vector3.ZERO # punto del mundo
var ojos_cerrados := 0.0
var risa := 0.0
var lagrimas := true
var _giro := Vector2.ZERO # hacia los costados, hacia arriba
var _parpadeo := 3.0
var _gota: MeshInstance3D
var _gota_t := 0.0

func _ready() -> void:
	ella = load("res://modelos/ella/ella.tscn").instantiate()
	add_child(ella)
	ella.position.y = -CADERA
	for n in ["Conejo", "Conejo_linea"]:
		ella.find_child(n, true, false).visible = false
	var manos := {}
	for h: String in Ella.PARADA: # la derecha venia cerrada para llevar el conejo: la copia de la izquierda
		if h.ends_with("_R") and h.trim_suffix("_R") + "_L" in Ella.PARADA and not h.contains("Arm"):
			var q: Quaternion = Ella.PARADA[h.trim_suffix("_R") + "_L"]
			manos[h] = Quaternion(q.x, -q.y, -q.z, q.w)
		elif h.begins_with("Thumb"):
			manos[h] = Quaternion.IDENTITY
	ella.posar(manos)
	for h: String in SENTADA:
		_girar(h, SENTADA[h])
	_gota = MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.0048
	s.height = 0.013
	s.radial_segments = 8
	s.rings = 4
	_gota.mesh = s
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.58, 0.75, 0.95, 0.90)
	_gota.material_override = m
	add_child(_gota)

## Sentarla en un lugar. Por defecto mira hacia -Z.
func sentar(p: Vector3, giro: float, pasto: bool) -> void:
	position = p
	rotation.y = giro
	for h: String in EN_EL_PASTO:
		_girar(h, EN_EL_PASTO[h] if pasto else SENTADA[h])

## Mirar desde sus ojos: se esconde lo que taparia la vista.
func desde_adentro(si: bool) -> void:
	for n in ["Cara", "Cara_linea", "Pelo", "Pelo_linea", "Monos", "Monos_linea"]:
		(ella.find_child(n, true, false) as Node3D).visible = not si
	var cuello := ella.esqueleto.find_bone("Neck")
	ella.esqueleto.set_bone_pose_scale(cuello, Vector3.ONE * (0.05 if si else 1.0))
	if not si:
		ella.resortes.reset()

func palma() -> Vector3:
	var e := ella.esqueleto
	return e.global_transform * e.get_bone_global_pose(e.find_bone("MiddleProximal_R")).origin + Vector3(0, 0.052, 0)

func _girar(hueso: String, giros: Array) -> void:
	ella.posar({hueso: _giro_de(hueso, giros)})

func _giro_de(hueso: String, giros: Array) -> Quaternion:
	var b := Basis.IDENTITY
	for i in range(0, giros.size(), 2):
		var eje: Vector3 = {"X": Vector3.RIGHT, "Y": Vector3.UP, "Z": Vector3.BACK}[giros[i]]
		b = Basis(eje, giros[i + 1]) * b
	var reposo := ella.esqueleto.get_bone_global_rest(ella.esqueleto.find_bone(hueso)).basis.orthonormalized()
	return (reposo.inverse() * b * reposo).get_rotation_quaternion()

func cabeza() -> Vector3:
	var e := ella.esqueleto
	return e.global_transform * (e.get_bone_global_pose(e.find_bone("Head")) * Vector3(0, 0.09, 0))

func avanzar(dt: float, viento: Vector3) -> void:
	ritmo += dt
	ella.resortes.external_force = viento
	var suave := 1.0 - exp(-1.6 * dt)
	var quiere := Vector2.ZERO
	if levantada > 0.5:
		var d := to_local(mirar) - to_local(cabeza())
		quiere = Vector2(clampf(atan2(-d.x, -d.z), -0.95, 0.95), clampf(atan2(d.y, Vector2(d.x, d.z).length()), -0.55, 0.35))
	else:
		quiere = Vector2(0.0, -0.62)
	_giro = _giro.lerp(quiere, suave)
	var aire := sin(ritmo * 1.7)
	# El sollozo: dos sacudidas cortas y una pausa larga.
	var ciclo := fmod(ritmo, 4.6)
	var sollozo := (1.0 - animo) * (exp(-pow((ciclo - 0.6) * 7.0, 2.0)) + 0.8 * exp(-pow((ciclo - 1.05) * 7.0, 2.0)))
	var encogida := lerpf(0.20, 0.04, animo)
	_girar("Spine", ["X", encogida * 0.6 + aire * 0.006])
	_girar("Chest", ["X", encogida + aire * 0.012 - sollozo * 0.05, "Y", _giro.x * 0.18])
	_girar("Neck", ["X", -_giro.y * 0.35 - encogida * 0.5 * levantada, "Y", _giro.x * 0.30])
	_girar("Head", ["X", -_giro.y * 0.60 - encogida * 0.7 * levantada + sollozo * 0.05, "Y", _giro.x * 0.52])
	var o := smoothstep(0.0, 1.0, ofrece)
	for h: String in OFRECE:
		ella.posar({h: _giro_de(h, SENTADA[h]).slerp(_giro_de(h, OFRECE[h]), o)})
	_parpadeo -= dt
	if _parpadeo < 0.0:
		_parpadeo = randf_range(2.2, 5.0)
	var cierre := maxf(ojos_cerrados, smoothstep(0.0, 0.07, _parpadeo) * smoothstep(0.17, 0.08, _parpadeo))
	var pena := 1.0 - animo
	ella.expresion({"parpadeo": (1.0 - risa) * maxf(cierre, pena * 0.25 * (1.0 - levantada * 0.5)), "ojos_tristes": pena * 0.8, "cejas_tristes": pena * 0.9 + 0.1,
		"boca_triste": pena, "puchero": pena * 0.7, "sonrisa": animo * 0.75 * (1.0 - risa), "ojos_felices": risa, "boca_feliz": risa * 0.8, "rubor": 0.25 + pena * 0.35})
	_llorar(dt)

func _llorar(dt: float) -> void:
	if lagrimas or _gota_t > 0.0:
		_gota_t += dt / 3.0
	if _gota_t > 1.0:
		_gota_t = 0.0
		cayo_lagrima.emit()
	_gota.visible = _gota_t > 0.0 and _gota_t < 0.75
	var e := ella.esqueleto
	var i := e.find_bone("Head")
	var lado := -1.0 if fmod(ritmo, 9.6) > 4.8 else 1.0
	# Del borde del ojo baja por la mejilla, en ejes del esqueleto en reposo.
	var p := Vector3(lado * 0.040, 1.222, 0.0905).lerp(Vector3(lado * 0.030, 1.180, 0.0905), smoothstep(0.12, 0.75, _gota_t))
	_gota.global_position = e.global_transform * (e.get_bone_global_pose(i) * (e.get_bone_global_rest(i).affine_inverse() * p))
	_gota.scale = Vector3.ONE * smoothstep(0.0, 0.12, _gota_t)
