class_name Ella
extends Node3D
## Ella, lista para usar: mira hacia -Z, con los pies en y = 0. El pelo, las cintas, la falda y el conejo se mueven solos.

# hueso raiz -> [hueso final, rigidez, freno, gravedad, radio, choca con el cuerpo]
const RESORTES := {
	"colita_L_1": ["colita_L_6", 3.2, 0.5, 0.6, 0.015, true], "colita_R_1": ["colita_R_6", 3.2, 0.5, 0.6, 0.015, true],
	"mechon_L_1": ["mechon_L_5", 3.5, 0.55, 0.6, 0.008, true], "mechon_R_1": ["mechon_R_5", 3.5, 0.55, 0.6, 0.008, true],
	"melena_L_1": ["melena_L_5", 3.8, 0.55, 0.6, 0.012, true], "melena_C_1": ["melena_C_5", 3.8, 0.55, 0.6, 0.012, true], "melena_R_1": ["melena_R_5", 3.8, 0.55, 0.6, 0.012, true],
	"antena_L_1": ["antena_L_3", 4.0, 0.35, 0.0, 0.0, false], "antena_R_1": ["antena_R_3", 4.0, 0.35, 0.0, 0.0, false],
	"cinta_La_1": ["cinta_La_2", 3.0, 0.45, 0.4, 0.0, false], "cinta_Lb_1": ["cinta_Lb_2", 3.0, 0.45, 0.4, 0.0, false],
	"cinta_Ra_1": ["cinta_Ra_2", 3.0, 0.45, 0.4, 0.0, false], "cinta_Rb_1": ["cinta_Rb_2", 3.0, 0.45, 0.4, 0.0, false],
	"falda_1_1": ["falda_1_3", 3.0, 0.5, 0.3, 0.03, true], "falda_2_1": ["falda_2_3", 3.0, 0.5, 0.3, 0.03, true],
	"falda_3_1": ["falda_3_3", 3.0, 0.5, 0.3, 0.03, true], "falda_4_1": ["falda_4_3", 3.0, 0.5, 0.3, 0.03, true],
	"falda_5_1": ["falda_5_3", 3.0, 0.5, 0.3, 0.03, true], "falda_6_1": ["falda_6_3", 3.0, 0.5, 0.3, 0.03, true],
	"falda_7_1": ["falda_7_3", 3.0, 0.5, 0.3, 0.03, true], "falda_8_1": ["falda_8_3", 3.0, 0.5, 0.3, 0.03, true],
	"conejo_1": ["conejo_3", 0.8, 0.4, 3.0, 0.0, false], "conejo_oreja_1": ["conejo_oreja_3", 2.5, 0.4, 1.0, 0.0, false],
}
# hueso -> [radio, desde, hasta] a lo largo del hueso, en metros
const CUERPO := {
	"Spine": [0.062, 0.0, 0.10], "Chest": [0.068, 0.0, 0.12],
	"UpperLeg_L": [0.056, 0.02, 0.30], "UpperLeg_R": [0.056, 0.02, 0.30],
	"LowerLeg_L": [0.050, 0.0, 0.22], "LowerLeg_R": [0.050, 0.0, 0.22],
}

# De pie, con el conejo de la mano derecha: hueso -> giro sobre el reposo (el reposo es en T).
const PARADA := {
	"IndexDistal_L": Quaternion(-0.0768, 0.0058, -0.0215, 0.9968), "IndexDistal_R": Quaternion(-0.3518, -0.0267, 0.0984, 0.9305),
	"IndexIntermediate_L": Quaternion(-0.077, 0.0057, -0.0206, 0.9968), "IndexIntermediate_R": Quaternion(-0.544, -0.0401, 0.1457, 0.8253),
	"IndexProximal_L": Quaternion(-0.0769, 0.0057, -0.0209, 0.9968), "IndexProximal_R": Quaternion(-0.4403, -0.0328, 0.1194, 0.8893),
	"LittleDistal_L": Quaternion(-0.1124, -0.0018, 0.0332, 0.9931), "LittleDistal_R": Quaternion(-0.3512, 0.0057, -0.1038, 0.9305),
	"LittleIntermediate_L": Quaternion(-0.1121, -0.0019, 0.0342, 0.9931), "LittleIntermediate_R": Quaternion(-0.54, 0.0092, -0.1647, 0.8253),
	"LittleProximal_L": Quaternion(-0.1126, -0.0018, 0.0326, 0.9931), "LittleProximal_R": Quaternion(-0.5102, 0.008, -0.1478, 0.8473),
	"LowerArm_L": Quaternion(0.0, 0.0, -0.0799, 0.9968), "LowerArm_R": Quaternion(0.0, 0.0, 0.05, 0.9988),
	"MiddleDistal_L": Quaternion(-0.0924, 0.0011, 0.0, 0.9957), "MiddleDistal_R": Quaternion(-0.3662, -0.0044, 0.0, 0.9305),
	"MiddleIntermediate_L": Quaternion(-0.0924, 0.0011, 0.0, 0.9957), "MiddleIntermediate_R": Quaternion(-0.5851, -0.0072, 0.0001, 0.811),
	"MiddleProximal_L": Quaternion(-0.0924, 0.0011, 0.0, 0.9957), "MiddleProximal_R": Quaternion(-0.4881, -0.0059, 0.0, 0.8727),
	"RingDistal_L": Quaternion(-0.1069, -0.0028, 0.0092, 0.9942), "RingDistal_R": Quaternion(-0.3648, 0.0095, -0.0313, 0.9305),
	"RingIntermediate_L": Quaternion(-0.1069, -0.0028, 0.0088, 0.9942), "RingIntermediate_R": Quaternion(-0.5829, 0.0152, -0.0481, 0.811),
	"RingProximal_L": Quaternion(-0.1069, -0.0028, 0.0088, 0.9942), "RingProximal_R": Quaternion(-0.5122, 0.0133, -0.0424, 0.8577),
	"ThumbDistal_R": Quaternion(-0.221, 0.0682, 0.0401, 0.9721), "ThumbIntermediate_R": Quaternion(-0.1474, 0.044, 0.0335, 0.9875),
	"ThumbProximal_R": Quaternion(-0.1749, 0.0172, -0.0127, 0.9844), "UpperArm_L": Quaternion(-0.617, 0.0053, 0.0, 0.7869),
	"UpperArm_R": Quaternion(-0.5055, -0.0044, 0.0, 0.8628), "conejo_1": Quaternion(-0.1878, -0.0198, -0.0033, 0.982),
}

@onready var esqueleto: Skeleton3D = find_children("*", "Skeleton3D", true, false)[0]
@onready var cara: MeshInstance3D = find_child("Cara", true, false)
@onready var cara_linea: MeshInstance3D = find_child("Cara_linea", true, false)
var resortes: SpringBoneSimulator3D
var _antes := Vector3.ZERO

func _ready() -> void:
	for mi: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		for k in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(k) as ShaderMaterial
			if m != null:
				m.set_shader_parameter("papel", load("res://luna/papel.png"))
	posar(PARADA)
	resortes = SpringBoneSimulator3D.new()
	for h: String in CUERPO:
		var c := SpringBoneCollisionCapsule3D.new()
		c.name = h
		c.bone_name = h
		c.radius = CUERPO[h][0]
		c.height = CUERPO[h][2] - CUERPO[h][1] + 2.0 * c.radius
		c.position_offset = Vector3(0, (CUERPO[h][1] + CUERPO[h][2]) * 0.5, 0)
		resortes.add_child(c)
	esqueleto.add_child(resortes)
	resortes.setting_count = RESORTES.size()
	var i := 0
	for raiz: String in RESORTES:
		var r: Array = RESORTES[raiz]
		resortes.set_root_bone_name(i, raiz)
		resortes.set_end_bone_name(i, r[0])
		resortes.set_extend_end_bone(i, true)
		resortes.set_end_bone_length(i, 0.05)
		resortes.set_stiffness(i, r[1])
		resortes.set_drag(i, r[2])
		resortes.set_gravity(i, r[3])
		resortes.set_radius(i, r[4])
		# El pelo choca solo con el torso y la falda solo con las piernas.
		resortes.set_enable_all_child_collisions(i, false)
		var topes: Array = [] if not r[5] else CUERPO.keys().filter(func(h: String): return h.contains("Leg") == raiz.begins_with("falda"))
		resortes.set_collision_count(i, topes.size())
		for k in topes.size():
			resortes.set_collision_path(i, k, NodePath(topes[k]))
		if raiz.begins_with("falda"): # La mueven las piernas, no el viaje: asi no se levanta al correr ni al girar.
			resortes.set_center_from(i, SpringBoneSimulator3D.CENTER_FROM_NODE)
			resortes.set_center_node(i, resortes.get_path_to(esqueleto))
		i += 1
	visibility_changed.connect(_segun_se_vea)
	_segun_se_vea()

func _segun_se_vea() -> void:
	resortes.active = is_visible_in_tree()

func _process(_delta: float) -> void:
	if global_position.distance_to(_antes) > 0.7: # Aparecio en otro lado: que el pelo no salga volando.
		resortes.reset()
	_antes = global_position

## Gira huesos sobre su reposo; los que no estan en la lista no cambian.
func posar(giros: Dictionary) -> void:
	for h: String in giros:
		var i := esqueleto.find_bone(h)
		esqueleto.set_bone_pose_rotation(i, esqueleto.get_bone_rest(i).basis.get_rotation_quaternion() * giros[h])

## Pone una expresion y apaga las demas. Ejemplo: expresion({"sonrisa": 0.8, "cejas_arriba": 0.2})
func expresion(valores: Dictionary) -> void:
	for i in cara.get_blend_shape_count():
		var v: float = valores.get(String(cara.mesh.get_blend_shape_name(i)), 0.0)
		if v != cara.get_blend_shape_value(i): # Solo lo que cambia: en web, mover la cara en cada cuadro cuesta unos 4 ms.
			cara.set_blend_shape_value(i, v)
			cara_linea.set_blend_shape_value(i, v)
