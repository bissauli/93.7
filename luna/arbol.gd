class_name Arbol
extends Node3D
## El manzano que sale de la semilla. crecer(0..1) y florecer(0..1).

var _tronco := Node3D.new()
var _copa := Node3D.new()
var _flores: Array[Node3D] = []
var _matas := Node3D.new()
var petalos := CPUParticles3D.new()

func _ready() -> void:
	add_child(_tronco)
	add_child(_copa)
	add_child(_matas)
	var mundo: Mundo = get_parent()
	var corteza := Mundo.cosa(Color(0.53, 0.45, 0.62), 1.0, "objeto", {"veta": 0.4})
	# puntos y anchos de cada rama; las puntas se enroscan apenas
	for r: Array in [
			[[Vector3(-0.04, -0.15, 0), Vector3(0.07, 0.35, 0.03), Vector3(0.12, 0.9, 0.04), Vector3(-0.02, 1.35, 0.02), Vector3(0.02, 1.9, 0)], [0.23, 0.15, 0.125, 0.115, 0.08]],
			[[Vector3(0, 1.45, 0), Vector3(-0.45, 1.85, 0.08), Vector3(-0.85, 2.15, 0.16), Vector3(-1.05, 2.65, 0.2)], [0.095, 0.075, 0.055, 0.03]],
			[[Vector3(0, 1.55, 0), Vector3(0.42, 1.95, -0.16), Vector3(0.80, 2.2, -0.3), Vector3(0.95, 2.7, -0.38)], [0.09, 0.07, 0.05, 0.03]],
			[[Vector3(0.0, 1.45, 0), Vector3(0.10, 1.9, 0.4), Vector3(0.2, 2.6, 0.8)], [0.08, 0.055, 0.03]],
			[[Vector3(-0.42, 1.80, 0.08), Vector3(-0.75, 1.72, 0.3), Vector3(-0.98, 1.86, 0.4), Vector3(-0.92, 2.02, 0.42), Vector3(-0.82, 1.96, 0.4)], [0.04, 0.03, 0.024, 0.018, 0.012]],
			[[Vector3(0.05, 0.0, 0.05), Vector3(0.30, 0.04, 0.16), Vector3(0.55, -0.08, 0.22)], [0.10, 0.06, 0.02]], [[Vector3(-0.05, 0.0, 0), Vector3(-0.32, 0.03, -0.10), Vector3(-0.60, -0.08, -0.22)], [0.10, 0.06, 0.02]]]:
		var mi := MeshInstance3D.new()
		mi.mesh = Mundo.tubo(r[0], r[1], 10, 5)
		mi.material_override = corteza
		_tronco.add_child(mi)
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var bolas := [[Vector3(0, 3.05, 0), 0.95], [Vector3(-1.1, 2.75, 0.2), 0.72], [Vector3(1.05, 2.8, -0.4), 0.75], [Vector3(0.25, 2.75, 0.95), 0.70], [Vector3(-0.3, 2.85, -0.9), 0.70],
		[Vector3(-0.65, 3.35, 0.35), 0.62], [Vector3(0.6, 3.4, 0.25), 0.60], [Vector3(0.1, 3.5, -0.45), 0.58], [Vector3(-0.75, 2.6, 0.95), 0.48], [Vector3(1.0, 2.6, 0.6), 0.50], [Vector3(-1.0, 2.6, -0.6), 0.50], [Vector3(0.55, 2.7, -1.0), 0.50]]
	var esfera := SphereMesh.new()
	esfera.radial_segments = 24
	esfera.rings = 12
	var copa := Mundo.cosa(Color(0.58, 0.50, 0.68))
	var hojas := []
	var flores := []
	for b: Array in bolas:
		var mi := MeshInstance3D.new()
		mi.mesh = esfera
		mi.material_override = copa
		mi.position = b[0]
		mi.scale = Vector3(b[1], b[1] * 0.75, b[1]) * 1.9
		_copa.add_child(mi)
		for i in int(120 * b[1]):
			var d := Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized()
			var e := rng.randf_range(0.34, 0.60)
			hojas.append([Mundo.HOJAS, b[0] + d * Vector3(1, 0.75, 1) * b[1] * 0.98, e, e, rng.randf(), rng.randf()])
		for i in int(210 * b[1]):
			var d := Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized()
			var e := rng.randf_range(0.18, 0.36)
			flores.append([Mundo.FLORES, b[0] + d * Vector3(1, 0.75, 1) * b[1] * 1.07, e, e, 0.0, rng.randf()])
	var m_hojas := mundo.material("pasto")
	m_hojas.set_shader_parameter("plena", true)
	Mundo.sembrar(_copa, m_hojas, hojas)
	var m_flores := mundo.material("pasto")
	m_flores.set_shader_parameter("plena", true)
	m_flores.set_shader_parameter("dos", Color(1.0, 0.90, 0.90))
	_flores.append(Mundo.sembrar(_copa, m_flores, flores))
	var suelo := []
	for i in 170:
		var a := rng.randf() * TAU
		var l := sqrt(rng.randf()) * 3.6 + 0.6
		var p := Vector3(cos(a) * l, 0, sin(a) * l)
		if Vector2(p.x - 1.7, p.z + 1.1).length() < 0.95: # aca se sientan
			continue
		p.y = mundo.altura(position.x + p.x, position.z + p.z) - position.y - 0.02
		var e := rng.randf_range(0.20, 0.36)
		suelo.append([Mundo.CAMPANAS, p, e, e, rng.randf_range(0.2, 0.6), rng.randf()])
	var m_suelo := mundo.material("pasto")
	m_suelo.set_shader_parameter("dos", Color(0.99, 0.86, 0.80))
	Mundo.sembrar(_matas, m_suelo, suelo)
	petalos.amount = 70
	petalos.lifetime = 5.0
	petalos.preprocess = 4.0
	petalos.local_coords = false
	petalos.position.y = 2.7
	petalos.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	petalos.emission_sphere_radius = 1.6
	petalos.gravity = Vector3(0.05, -0.16, 0)
	petalos.initial_velocity_max = 0.25
	petalos.spread = 180
	petalos.particle_flag_rotate_y = true
	petalos.angular_velocity_max = 90
	# Petalos inclinados: de canto y de frente, segun como giran.
	var st := SurfaceTool.new()
	st.append_from(Mundo.malla_hoja(), 0, Transform3D(Basis(Vector3.RIGHT, 1.1).scaled(Vector3(0.45, 0.45, 0.6)), Vector3.ZERO))
	var p := st.commit()
	p.surface_set_material(0, Mundo.cosa(Color(0.99, 0.84, 0.86)))
	petalos.mesh = p
	petalos.emitting = false
	add_child(petalos)
	crecer(0.0)
	florecer(0.0)

func crecer(v: float) -> void:
	visible = v > 0.0
	var e := maxf(v, 0.02)
	_tronco.scale = Vector3(e, e, e)
	_copa.scale = Vector3(e, e, e)

func florecer(v: float) -> void:
	_flores[0].visible = v > 0.0
	_matas.visible = v > 0.0
	petalos.emitting = v > 0.5
