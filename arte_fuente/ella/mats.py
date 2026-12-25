"""Materiales de dibujo para Blender: dos tonos segun la luz, linea oscura alrededor. Godot arma los suyos con el mismo criterio."""
import bpy, pathlib

# material -> (textura, tono de la sombra, luz plana, grosor de la linea en metros, color de la linea)
LOOK = {
    "cara": ("ella_cara.png", (0.957, 0.866, 0.858), 1.0, 0.0011, (0.36, 0.22, 0.20)),
    "iris": ("ella_iris.png", (1, 1, 1), 1.0, 0.0, None),
    "linea": ("ella_paleta.png", (1, 1, 1), 1.0, 0.0, None),
    "ceja": ("ella_paleta.png", (1, 1, 1), 1.0, 0.0, None),
    "rubor": ("ella_rubor.png", (1, 1, 1), 1.0, 0.0, None),
    "piel": ("ella_paleta.png", (0.957, 0.866, 0.858), 0.0, 0.0011, (0.36, 0.22, 0.20)),
    "pelo": ("ella_pelo.png", (0.835, 0.79, 0.79), 0.0, 0.0011, (0.30, 0.25, 0.25)),
    "vestido": ("ella_vestido.png", (0.83, 0.82, 0.865), 0.0, 0.0011, (0.33, 0.31, 0.36)),
    "tela": ("ella_paleta.png", (0.83, 0.82, 0.865), 0.0, 0.0010, (0.33, 0.31, 0.36)),
    "oscuro": ("ella_paleta.png", (0.62, 0.60, 0.68), 0.0, 0.0010, (0.05, 0.045, 0.06)),
}


def lin(c):
    return tuple(((v + 0.055) / 1.055) ** 2.4 if v > 0.04045 else v / 12.92 for v in c) + (1,)


def simple(folder):
    """Para exportar: solo la textura, sin nada mas."""
    for name, (tex, *_ ) in LOOK.items():
        m = bpy.data.materials.get(name)
        if not m:
            continue
        m.use_nodes = True
        nt = m.node_tree
        nt.nodes.clear()
        out, bsdf, img = nt.nodes.new("ShaderNodeOutputMaterial"), nt.nodes.new("ShaderNodeBsdfPrincipled"), nt.nodes.new("ShaderNodeTexImage")
        img.image = bpy.data.images.load(str(pathlib.Path(folder) / tex), check_existing=True)
        bsdf.inputs["Roughness"].default_value = 1.0
        nt.links.new(img.outputs[0], bsdf.inputs["Base Color"])
        if name == "rubor":
            nt.links.new(img.outputs[1], bsdf.inputs["Alpha"])
            m.surface_render_method = "BLENDED"
        nt.links.new(bsdf.outputs[0], out.inputs[0])


def toon(folder):
    for name, (tex, shade, flat, wide, ink) in LOOK.items():
        m = bpy.data.materials.get(name)
        if not m:
            continue
        m.use_nodes = True
        nt = m.node_tree
        nt.nodes.clear()
        new, link = nt.nodes.new, nt.links.new
        out, em, img = new("ShaderNodeOutputMaterial"), new("ShaderNodeEmission"), new("ShaderNodeTexImage")
        path = pathlib.Path(folder) / tex
        if path.exists():
            img.image = bpy.data.images.load(str(path), check_existing=True)
        color = img.outputs[0]
        vc = new("ShaderNodeVertexColor")
        vc.layer_name = "Color"
        mul = new("ShaderNodeMix"); mul.data_type = "RGBA"; mul.blend_type = "MULTIPLY"; mul.inputs[0].default_value = 1.0
        link(color, mul.inputs[6]); link(vc.outputs[0], mul.inputs[7])
        color = mul.outputs[2]
        if flat < 1:
            dif, s2r, ramp = new("ShaderNodeBsdfDiffuse"), new("ShaderNodeShaderToRGB"), new("ShaderNodeValToRGB")
            ramp.color_ramp.elements[0].position, ramp.color_ramp.elements[1].position = (0.322, 0.340) if name == "pelo" else (0.30, 0.36)
            dark = new("ShaderNodeMix"); dark.data_type = "RGBA"; dark.blend_type = "MULTIPLY"; dark.inputs[0].default_value = 1.0
            dark.inputs[7].default_value = lin(shade)
            mix = new("ShaderNodeMix"); mix.data_type = "RGBA"
            link(dif.outputs[0], s2r.inputs[0]); link(s2r.outputs[0], ramp.inputs[0]); link(ramp.outputs[0], mix.inputs[0])
            link(color, dark.inputs[6]); link(dark.outputs[2], mix.inputs[6]); link(color, mix.inputs[7])
            color = mix.outputs[2]
        link(color, em.inputs[0]); link(em.outputs[0], out.inputs[0])
        if name == "rubor":
            clear, fade = new("ShaderNodeBsdfTransparent"), new("ShaderNodeMixShader")
            link(img.outputs[1], fade.inputs[0]); link(clear.outputs[0], fade.inputs[1]); link(em.outputs[0], fade.inputs[2]); link(fade.outputs[0], out.inputs[0])
            m.surface_render_method = "BLENDED"
        m.use_backface_culling = False


def outlines(objects, thin={}):
    """Casco invertido por objeto; el grosor sale del primer material que tenga linea.
    `thin`: objeto -> funcion(punto) de 0 a 1 que afina la linea; queda tambien en el alfa del color, para Godot."""
    for o in objects:
        looks = [LOOK[m.name] for m in o.data.materials if m and m.name in LOOK and LOOK[m.name][3] > 0]
        if not looks:
            continue
        wide, ink = looks[0][3], looks[0][4]
        name = "tinta_%s" % o.name
        m = bpy.data.materials.get(name) or bpy.data.materials.new(name)
        m.use_nodes = True
        nt = m.node_tree
        nt.nodes.clear()
        em, out = nt.nodes.new("ShaderNodeEmission"), nt.nodes.new("ShaderNodeOutputMaterial")
        em.inputs[0].default_value = lin(ink)
        # Donde el grosor es cero no hay linea: ni en los ojos ni en el rubor escondido.
        vc, on = nt.nodes.new("ShaderNodeVertexColor"), nt.nodes.new("ShaderNodeMath")
        vc.layer_name, on.operation, on.inputs[1].default_value = "Color", "GREATER_THAN", 0.02
        clear, pick = nt.nodes.new("ShaderNodeBsdfTransparent"), nt.nodes.new("ShaderNodeMixShader")
        nt.links.new(vc.outputs[1], on.inputs[0]); nt.links.new(on.outputs[0], pick.inputs[0])
        nt.links.new(clear.outputs[0], pick.inputs[1]); nt.links.new(em.outputs[0], pick.inputs[2]); nt.links.new(pick.outputs[0], out.inputs[0])
        m.use_backface_culling = True
        if name not in o.data.materials:
            o.data.materials.append(m)
        g = o.vertex_groups.get("linea") or o.vertex_groups.new(name="linea")
        thick = {v for p in o.data.polygons if o.data.materials[p.material_index].name in LOOK and LOOK[o.data.materials[p.material_index].name][3] > 0 for v in p.vertices}
        slim = thin.get(o.name, lambda p: 1.0)
        layer = o.data.color_attributes["Color"].data
        bare = o.data.attributes.get("sin_linea")
        for v in o.data.vertices:
            k = slim(v.co) if v.index in thick else 0.0
            if bare:                                              # 1 sin linea; en el medio, linea mas fina.
                k *= 1 - min(1.0, max(0.0, bare.data[v.index].value))
            if v.index in thick:
                g.add([v.index], k, "REPLACE")
            c = layer[v.index].color_srgb
            layer[v.index].color_srgb = (c[0], c[1], c[2], k)
        s = o.modifiers.new("Linea", "SOLIDIFY")
        s.thickness, s.offset, s.use_flip_normals, s.use_rim = wide, 1.0, True, False
        s.vertex_group = "linea"
        s.material_offset = len(o.data.materials) - 1
        s.show_in_editmode = False
