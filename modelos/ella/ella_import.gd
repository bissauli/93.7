@tool
extends EditorScenePostImport
## Corre solo al importar ella.glb: pone los materiales de dibujo y prepara el contorno.

const CARPETA := "res://modelos/ella/"
const LINEA := 0.0011
# material -> [textura, tono de la sombra, plano, color de la linea o null]
const TABLA := {
	"cara": ["ella_cara", Color(0.957, 0.866, 0.858), true, Color(0.36, 0.22, 0.20)],
	"iris": ["ella_iris", Color.WHITE, true, null],
	"linea": ["ella_paleta", Color.WHITE, true, null],
	"ceja": ["ella_paleta", Color.WHITE, true, null],
	"rubor": ["ella_rubor", Color.WHITE, true, null],
	"piel": ["ella_paleta", Color(0.957, 0.866, 0.858), false, Color(0.36, 0.22, 0.20)],
	"pelo": ["ella_pelo", Color(0.835, 0.79, 0.79), false, Color(0.30, 0.25, 0.25)],
	"vestido": ["ella_vestido", Color(0.83, 0.82, 0.865), false, Color(0.33, 0.31, 0.36)],
	"tela": ["ella_paleta", Color(0.83, 0.82, 0.865), false, Color(0.33, 0.31, 0.36)],
	"oscuro": ["ella_paleta", Color(0.62, 0.60, 0.68), false, Color(0.05, 0.045, 0.06)],
}

var hechos := {}

func _post_import(escena: Node) -> Object:
	for n: MeshInstance3D in escena.find_children("*", "MeshInstance3D", true, false):
		var vieja: ArrayMesh = n.mesh
		n.mesh = dibujo(vieja)
		n.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		var c := MeshInstance3D.new()
		c.name = n.name + "_linea"
		c.mesh = casco(vieja)
		c.skin = n.skin
		c.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.add_sibling(c)
		c.owner = escena
		c.transform = n.transform
		c.skeleton = n.skeleton
	return escena

func vacia(vieja: ArrayMesh) -> ArrayMesh:
	var m := ArrayMesh.new()
	m.resource_name = vieja.resource_name
	m.blend_shape_mode = vieja.blend_shape_mode
	for i in vieja.get_blend_shape_count():
		m.add_blend_shape(vieja.get_blend_shape_name(i))
	return m

func dibujo(vieja: ArrayMesh) -> ArrayMesh:
	var m := vacia(vieja)
	for s in vieja.get_surface_count():
		var a := vieja.surface_get_arrays(s)
		a[Mesh.ARRAY_TEX_UV2] = null
		a[Mesh.ARRAY_TANGENT] = null
		var formas := vieja.surface_get_blend_shape_arrays(s)
		for f in formas:
			f[Mesh.ARRAY_TANGENT] = null
		var nombre := vieja.surface_get_material(s).resource_name
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, formas)
		m.surface_set_name(s, nombre)
		m.surface_set_material(s, material(nombre))
	return m

## El contorno: la misma malla, soldada, solo donde hay linea. Su normal es la real, que viaja en el segundo UV;
## la del dibujo no sirve, porque en el pelo es la de la cabeza. Color = tinta, alfa = grosor.
func casco(vieja: ArrayMesh) -> ArrayMesh:
	var m := vacia(vieja)
	var cuantas := vieja.get_blend_shape_count()
	var pos := PackedVector3Array()
	var nor := PackedVector3Array()
	var col := PackedColorArray()
	var hue := PackedInt32Array()
	var pes := PackedFloat32Array()
	var ind := PackedInt32Array()
	var fpos: Array[PackedVector3Array] = []
	for i in cuantas:
		fpos.append(PackedVector3Array())
	var vistos := {}
	for s in vieja.get_surface_count():
		var tinta = TABLA[vieja.surface_get_material(s).resource_name][3]
		if tinta == null:
			continue
		var a := vieja.surface_get_arrays(s)
		var formas := vieja.surface_get_blend_shape_arrays(s)
		var p: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var uv2: PackedVector2Array = a[Mesh.ARRAY_TEX_UV2]
		var c: PackedColorArray = a[Mesh.ARRAY_COLOR]
		var h: PackedInt32Array = a[Mesh.ARRAY_BONES]
		var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
		var t: PackedInt32Array = a[Mesh.ARRAY_INDEX]
		for k in range(0, t.size(), 3):
			if maxf(c[t[k]].a, maxf(c[t[k + 1]].a, c[t[k + 2]].a)) < 0.02:
				continue
			for q in 3:
				var v := t[k + q]
				var clave := [p[v], Vector2i(uv2[v] * 2000.0), s]
				var j: int = vistos.get(clave, -1)
				if j < 0:
					j = pos.size()
					vistos[clave] = j
					pos.append(p[v])
					nor.append(abrir(uv2[v]))
					col.append(Color(tinta, c[v].a))
					hue.append_array(h.slice(v * 4, v * 4 + 4))
					pes.append_array(w.slice(v * 4, v * 4 + 4))
					for f in cuantas:
						fpos[f].append(formas[f][Mesh.ARRAY_VERTEX][v])
				ind.append(j)
	var b := []
	b.resize(Mesh.ARRAY_MAX)
	b[Mesh.ARRAY_VERTEX] = pos
	b[Mesh.ARRAY_NORMAL] = nor
	b[Mesh.ARRAY_COLOR] = col
	b[Mesh.ARRAY_BONES] = hue
	b[Mesh.ARRAY_WEIGHTS] = pes
	b[Mesh.ARRAY_INDEX] = ind
	var quieta := nor.duplicate()
	if m.blend_shape_mode == Mesh.BLEND_SHAPE_MODE_RELATIVE:
		quieta.fill(Vector3.ZERO)
	var fs: Array[Array] = []
	for f in cuantas:
		var x := []
		x.resize(Mesh.ARRAY_MAX)
		x[Mesh.ARRAY_VERTEX] = fpos[f]
		x[Mesh.ARRAY_NORMAL] = quieta
		fs.append(x)
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, b, fs)
	if not hechos.has("contorno"):
		var mt := ShaderMaterial.new()
		mt.shader = load(CARPETA + "contorno.gdshader")
		mt.set_shader_parameter("grosor", LINEA)
		mt.resource_name = "contorno"
		hechos["contorno"] = mt
	m.surface_set_material(0, hechos["contorno"])
	return m

## Direccion guardada en dos numeros (octaedro); la escribe exportar.py.
func abrir(uv: Vector2) -> Vector3:
	var o := uv * 2.0 - Vector2.ONE
	var d := Vector3(o.x, o.y, 1.0 - absf(o.x) - absf(o.y))
	if d.z < 0.0:
		d = Vector3((1.0 - absf(o.y)) * (1.0 if o.x >= 0.0 else -1.0), (1.0 - absf(o.x)) * (1.0 if o.y >= 0.0 else -1.0), d.z)
	return d.normalized()

func material(nombre: String) -> Material:
	if hechos.has(nombre):
		return hechos[nombre]
	var t: Array = TABLA[nombre]
	var r: Material
	if nombre == "rubor":
		var b := StandardMaterial3D.new()
		b.albedo_texture = load(CARPETA + t[0] + ".png")
		b.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		b.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		r = b
	else:
		var d := ShaderMaterial.new()
		d.shader = load(CARPETA + "ella.gdshader")
		d.set_shader_parameter("dibujo", load(CARPETA + t[0] + ".png"))
		d.set_shader_parameter("sombra", t[1])
		d.set_shader_parameter("plano", t[2])
		if nombre == "pelo":
			d.set_shader_parameter("corte", Vector2(0.42, 0.445))
		r = d
	r.resource_name = nombre
	hechos[nombre] = r
	return r
