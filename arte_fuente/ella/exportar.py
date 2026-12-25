"""blender -b --factory-startup ella.blend --python exportar.py -- <texturas> <salida.glb>
Deja el modelo para Godot: malla, huesos y expresiones. Los materiales y el contorno los arma ella_import.gd."""
import bpy, sys, pathlib
sys.path.insert(0, str(pathlib.Path(__file__).parent))
import mats

TEX, OUT = (pathlib.Path(p) for p in sys.argv[sys.argv.index("--") + 1:])


def octa(n):
    """Direccion en dos numeros de 0 a 1."""
    k = abs(n[0]) + abs(n[1]) + abs(n[2])
    x, y, z = (n[0] / k, n[1] / k, n[2] / k) if k > 1e-9 else (0.0, 0.0, 1.0)
    if z < 0:
        x, y = (1 - abs(y)) * (1 if x >= 0 else -1), (1 - abs(x)) * (1 if y >= 0 else -1)
    return x * 0.5 + 0.5, y * 0.5 + 0.5


meshes = [o for o in bpy.data.objects if o.type == "MESH"]
for o in meshes:
    me = o.data
    assert o.matrix_world.is_identity, o.name
    # El contorno crece por la normal real de la malla, que no es la que se usa para la luz: viaja en un segundo UV.
    # `vertex_normals` devuelve las personalizadas si las hay: se leen de una copia que no las tiene.
    plain = me.copy()
    if "custom_normal" in plain.attributes:
        plain.attributes.remove(plain.attributes["custom_normal"])
    code = [octa((n.vector.x, n.vector.z, -n.vector.y)) for n in plain.vertex_normals]
    bpy.data.meshes.remove(plain)
    layer = me.uv_layers.new(name="casco", do_init=False).data
    for i, l in enumerate(me.loops):
        u, v = code[l.vertex_index]
        layer[i].uv = (u, 1 - v)                                   # El exportador da vuelta la V.
    me.uv_layers["UVMap"].active_render = True
    o.modifiers.remove(o.modifiers["Linea"])
    used = {p.material_index for p in me.polygons}
    for i in reversed(range(len(me.materials))):
        if i not in used:
            me.materials.pop(index=i)
    for name in ("pliegue", "sin_linea"):
        if name in me.attributes:
            me.attributes.remove(me.attributes[name])
    if "linea" in o.vertex_groups:
        o.vertex_groups.remove(o.vertex_groups["linea"])
    print("X", o.name, [m.name for m in me.materials], [u.name for u in me.uv_layers], len(me.vertices))
mats.simple(TEX)
# Sin nodos de color de vertice en los materiales, "NAME" exporta el color entero, con su alfa (el grosor de la linea).
bpy.ops.export_scene.gltf(filepath=str(OUT), export_format="GLB", export_image_format="NONE", export_yup=True, export_animations=False,
                          export_morph=True, export_morph_normal=True, export_skins=True, export_vertex_color="NAME", export_vertex_color_name="Color", export_apply=False)
print("X GLB", OUT.stat().st_size)
