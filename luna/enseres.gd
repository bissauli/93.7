class_name Enseres
extends Node
## La camara y el Walkman de las cinematicas: los mismos modelos de Blender del valle, con su pintura y su tinta,
## dibujados aparte en chico y puestos en la escena 2D, donde mano.gdshader les da el trazo y el papel de lo demas.

const PIXELES := 192
const GROSOR := 0.032 # del borde de tinta: tiene que leerse con el objeto a 40 pixeles
static var _fotos := {}

func _ready() -> void:
	var c := Instantanea.new()
	c.rotation.y = 0.55 # el lente hacia adelante
	_retratar("camara", c, Vector3(0.04, 0.45, 0.0), 1.5)
	var w := Walkman.new()
	var cuerpo := w.get_child(0) as MeshInstance3D
	cuerpo.mesh = _sin_cable(cuerpo.mesh)
	w.cargar("stoneman")
	w.vivir(0.0, 0.0)
	w.rotation.y = 0.35
	_retratar("walkman", w, Vector3.ZERO, 1.4)

func _retratar(cual: String, cosa: Node3D, mira: Vector3, mide: float) -> void:
	var v := SubViewport.new()
	v.size = Vector2i(PIXELES, PIXELES)
	v.own_world_3d = true
	v.transparent_bg = true
	v.msaa_3d = Viewport.MSAA_4X
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(v)
	v.add_child(cosa)
	var ojo := Camera3D.new()
	ojo.projection = Camera3D.PROJECTION_ORTHOGONAL
	ojo.size = mide
	v.add_child(ojo)
	ojo.position = mira + Vector3(0, 0.38, 1.5) # cerca: con proyeccion paralela no cambia el tamaño, y el planeta casi no la curva
	ojo.look_at(mira)
	_aparte(cosa)
	_fotos[cual] = v.get_texture()

## Copias de los materiales: de manana, en un mundo plano, y sin que la hora del valle las toque.
func _aparte(n: Node) -> void:
	if n is MeshInstance3D and n.material_override:
		var m := n.material_override.duplicate() as ShaderMaterial
		if m.next_pass:
			m.next_pass = m.next_pass.duplicate()
			(m.next_pass as ShaderMaterial).set_shader_parameter("grosor", GROSOR)
		for x: ShaderMaterial in [m, m.next_pass]:
			if not x: continue
			for q: Array in [["radio", 0.0], ["dia", 1.0], ["claro", 1.0], ["tarde", 0.0], ["clima", Vector4.ZERO]]: x.set_shader_parameter(q[0], q[1])
		n.material_override = m
	for h: Node in n.get_children(): _aparte(h)

## El cable de los auriculares llega a 2.4 para abajo: en la mano y en el muelle, el Walkman va suelto.
static func _sin_cable(malla: Mesh) -> ArrayMesh:
	var r := ArrayMesh.new()
	for s in malla.get_surface_count():
		var a := malla.surface_get_arrays(s)
		var p: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var i: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		var quedan := PackedInt32Array()
		for t in range(0, i.size(), 3):
			var fuera := false
			for k in 3:
				var q := p[i[t + k]]
				fuera = fuera or q.x > 0.70 or q.y > 0.645
			if not fuera: quedan.append_array(PackedInt32Array([i[t], i[t + 1], i[t + 2]]))
		a[Mesh.ARRAY_INDEX] = quedan
		r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, (malla as ArrayMesh).surface_get_format(s))
	return r

## p = el medio del dibujo; lado = cuanto mide el cuadro entero en la escena.
static func dibujar(n: CanvasItem, cual: String, p: Vector2, lado: float, giro: float, mira: float) -> void:
	if not _fotos.has(cual): return
	n.draw_set_transform(p * Vector2(mira, 1), giro * mira, Vector2(mira, 1))
	n.draw_texture_rect(_fotos[cual], Rect2(-lado * 0.5, -lado * 0.5, lado, lado), false)
	n.draw_set_transform(Vector2.ZERO, 0.0, Vector2(mira, 1))
