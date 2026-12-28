class_name Modelo
## Las piezas de luna/modelos, por nombre: cosas.glb (modelos.py) y valle.glb (objetos.py). Se cargan una sola vez.

static var _piezas := {}
static var _del_valle := {}

static func malla(cual: String) -> Mesh:
	if _piezas.is_empty():
		for de: String in ["cosas", "valle"]:
			var n: Node = (load("res://luna/modelos/%s.glb" % de) as PackedScene).instantiate()
			for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
				_piezas[String(m.name)] = m.mesh
				if de == "valle": _del_valle[String(m.name)] = true
			n.free()
	return _piezas[cual]

## tono = el color de lo que en Blender quedo sin pintar.
static func poner(padre: Node3D, cual: String, tono := Color.WHITE, p := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = malla(cual)
	mi.material_override = pintura(tono, "mascara_valle" if _del_valle.has(cual) else "mascara")
	mi.position = p
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	padre.add_child(mi)
	return mi

static func pintura(tono := Color.WHITE, cual := "mascara") -> ShaderMaterial:
	return Mundo.cosa(tono, "modelo", {"mascara": load("res://luna/modelos/%s.png" % cual)})
