"""Arma a Ella.

blender -b --factory-startup --python build.py -- <carpeta con haku/ y siroinosotai/> <texturas> <salida.blend> [etapa]

Cuerpo: SiroinoSotai_PC con sus shape keys slim. Cara: Haku, deformada. Pelo, ropa, zapatos y conejo se hacen aca.
"""
import sys, math, pathlib
sys.dont_write_bytecode = True
sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import bpy, bmesh
import numpy as np
from mathutils import Matrix, Vector
from mathutils.kdtree import KDTree
from kit import *
from paint import swatch
import mats
from pelo import shell_in

ARGS = sys.argv[sys.argv.index("--") + 1:]
SRC, TEX, OUT = pathlib.Path(ARGS[0]), pathlib.Path(ARGS[1]), pathlib.Path(ARGS[2])
STAGE = ARGS[3] if len(ARGS) > 3 else "todo"

BODY = 1.10          # Escala del cuerpo de Siroino.
LIFT = -0.018        # Deja lugar a la suela.
HEAD = 1.05          # Escala de la cabeza de Haku.
CHIN_Z = 1.212
SLIM = 0.80
IRIS_OUT = 0.0030      # Hacia afuera: si no, mira bizco.
# Proporciones medidas sobre las laminas de cuerpo entero.
SMALL, DROP = 0.88, 0.040   # Tamano de la cabeza y cuanto baja (cuello mas corto).
NECK_FORWARD = 0.020        # El cuello nace mas cerca del menton.
NECK, LEG, FOOT = 1.30, 1.10, 1.07   # Ancho del cuello, de las piernas y del pie.
FRINGE = 0.021         # Cuanto se acerca el flequillo a la frente.
CROWN = 0.020          # Cuanto sube la coronilla.
IRIS = (1.13, 1.10)   # Cuanto crece ademas el iris (ancho, alto).
NOSE = 0.0085        # Metros que se mete la nariz.
EYE_X, EYE_BIG = 0.0455, (1.21, 1.12)   # Centro del ojo y cuanto crece (ancho, alto) sobre la escala de la cabeza.

SHAPES = {
    "REST": [("eye_round", 0.35), ("eyelid_center_up", 0.25), ("mouth_small", 0.65), ("eyelid_thick", 0.8), ("eyelid_tail_long", 0.5)],
    "parpadeo": [("eye_close", 1)], "parpadeo_L": [("eye_close_L", 1)], "parpadeo_R": [("eye_close_R", 1)],
    "ojos_felices": [("eye_joy", 1)], "entrecerrar": [("eye_zitome1", 1)], "ojos_grandes": [("eye_hatyu", 0.0), ("eyeWideLeft", 1), ("eyeWideRight", 1)],
    "ojos_enojo": [("eye_angry1", 1)], "ojos_tristes": [("eye_sad1", 1)],
    "sonrisa": [("mouth_happy", 1)], "boca_triste": [("mouth_sad", 1)], "boca_feliz": [("mouth_wa", 1)], "puchero": [("mouth_mu", 1)],
    "cachetes": [("cheek_Puff", 1)],
    "a": [("mouth_a", 1)], "i": [("mouth_i", 1)], "u": [("mouth_u", 1)], "e": [("mouth_e", 1)], "o": [("mouth_o", 1)],
    "cejas_arriba": [("brow_up", 1)], "cejas_enojo": [("brow_anger", 1)], "cejas_tristes": [("brow_sad", 1)],
}


def load():
    """Devuelve (rig, piel, cara) en su lugar y a escala."""
    bpy.ops.wm.open_mainfile(filepath=str(SRC / "siroinosotai/SiroinoSotai.blend"))
    for o in list(bpy.data.objects):
        if o.name not in ("Armature", "SiroinoSotai_PC"):
            bpy.data.objects.remove(o)
    rig, skin = bpy.data.objects["Armature"], bpy.data.objects["SiroinoSotai_PC"]
    keep_shapes(skin, {"REST": [("All_Slim", SLIM), ("Breasts_flat", 1.0), ("Nail_Round_UV1", 0.0)]})
    skin.shape_key_clear()
    before = set(bpy.data.objects)
    bpy.ops.import_scene.fbx(filepath=str(SRC / "haku/Haku.fbx"))
    new = set(bpy.data.objects) - before
    face = next(o for o in new if o.type == "MESH" and o.name.startswith("Body"))
    keep_shapes(face, SHAPES)
    bake_transform(face)
    for m in list(face.modifiers):
        face.modifiers.remove(m)
    for o in new - {face}:
        bpy.data.objects.remove(o)
    for o in (rig, skin):
        for m in list(o.modifiers):
            o.modifiers.remove(m)
    bake_transform(skin)
    rig.data.transform(rig.matrix_world)
    rig.matrix_world = Matrix.Identity(4)
    m = Matrix.Translation((0, 0, LIFT)) @ Matrix.Scale(BODY, 4)
    rig.data.transform(m)
    skin.data.transform(m)
    rig.name = rig.data.name = "Ella"
    print("SIMETRIA de huesos estaba en", rig.data.use_mirror_x)
    rig.data.use_mirror_x = False          # Si no, cada cambio de un lado se repite en el otro.
    skin.name = skin.data.name = "Piel"
    face.name = face.data.name = "Cara"
    for o in (rig, skin, face):
        for c in list(o.users_collection):
            c.objects.unlink(o)
        bpy.context.scene.collection.objects.link(o)
    for c in list(bpy.data.collections):
        bpy.data.collections.remove(c)
    rig.show_in_front = True
    for b in rig.data.bones:
        b.hide = False
    return rig, skin, face


def parts_of_face(face):
    """Tira lo que Haku trae para efectos, y da a cada parte su material."""
    me = face.data
    gone, use = [], {}
    for faces, box in islands(face):
        vs = {v for f in faces for v in me.polygons[f].vertices}
        co = np.array([me.vertices[v].co[:] for v in vs])
        bones = {n for v in list(vs)[:3] for n in weights(face, v)}
        lo, hi = co.min(0), co.max(0)
        kind = "cara"
        if "eye_L" in bones or "eye_R" in bones:
            kind = "iris" if len(faces) == 96 and lo[1] < -0.08 else None          # Pupila y brillos van pintados.
        elif len(faces) in (64,) or (len(faces) in (32,) and hi[1] > -0.045):
            kind = None                                                              # Efectos guardados dentro de la cabeza.
        elif len(faces) == 2:
            kind = "nose"
        elif len(faces) == 24 and lo[2] > 1.43:
            kind = "brow"
        elif len(faces) in (27,):
            kind = "crease"
        elif len(faces) == 384:
            kind = "tongue"
        elif len(faces) == 360:
            kind = "teeth"
        elif len(faces) <= 40:
            kind = "lash"
        if kind is None:
            gone += faces
        else:
            for f in faces:
                use[f] = kind
    me.materials.clear()
    slots = {}
    for n in ("cara", "iris", "linea", "ceja"):
        slots[n] = len(me.materials)
        me.materials.append(bpy.data.materials.new(n))
    while len(me.uv_layers) > 1:
        me.uv_layers.remove(me.uv_layers[-1])
    uv = me.uv_layers[0]
    uv.name = "UVMap"
    for s in (-1, 1):
        fs = [f for f, k in use.items() if k == "iris" and me.polygons[f].center.x * s > 0]
        pts = np.array([me.vertices[v].co[:] for f in fs for v in me.polygons[f].vertices])
        lo, hi = pts.min(0), pts.max(0)
        for f in fs:
            for i in me.polygons[f].loop_indices:
                p = me.vertices[me.loops[i].vertex_index].co
                uv.data[i].uv = ((p.x - lo[0]) / (hi[0] - lo[0]), (p.z - lo[2]) / (hi[2] - lo[2]))
    for f, k in use.items():
        p = me.polygons[f]
        p.use_smooth = True
        p.material_index = slots[k if k in slots else "ceja" if k == "brow" else "linea"]
        if k not in slots:
            for i in p.loop_indices:
                uv.data[i].uv = swatch(k)
    delete_faces(face, gone)


# Contorno de frente medido sobre la referencia: distancia bajo los ojos -> medio ancho, los dos en largos ojo-menton.
JAW = [(0.32, 0.795), (0.40, 0.760), (0.475, 0.722), (0.576, 0.662), (0.677, 0.580), (0.778, 0.462), (0.84, 0.366), (0.88, 0.283), (0.93, 0.180), (0.975, 0.085), (1.0, 0.035)]
JAW_LIFT = 0.10       # Cuanto sube la mandibula hacia la oreja, por metro.


# Perfil medido: cuanto queda detras de la nariz cada altura (0 = ojos, 1 = menton), en distancias ojo-menton.
PROFILE = [(0.30, 0.0), (0.45, 0.075), (0.60, 0.165), (0.70, 0.205), (0.80, 0.235), (0.90, 0.270), (0.97, 0.315), (1.0, 0.345)]


ROUND = 0.60           # Cuanto mas retroceden las mejillas que el centro, a la altura de la boca.


def convex_mouth(face):
    """Rellena el surco entre los labios y las mejillas: cada corte horizontal queda convexo, sin contornos adentro de la cara."""
    from mathutils.bvhtree import BVHTree
    me = face.data
    names = [m.name for m in me.materials]
    base = coords(me.vertices)
    iris = np.array(sorted({v for p in me.polygons if names[p.material_index] == "iris" for v in p.vertices}))
    ez = (base[iris, 2].min() + base[iris, 2].max()) / 2
    mid = base[(np.abs(base[:, 0]) < 0.006) & (base[:, 1] < -0.060)]
    full = ez - mid[:, 2].min()
    tree = BVHTree.FromPolygons([tuple(c) for c in base], [tuple(p.vertices) for p in me.polygons if names[p.material_index] == "cara"])
    xs = np.linspace(-0.48, 0.48, 65) * full
    ds = np.linspace(0.36, 0.96, 61)
    gap = np.zeros((len(ds), len(xs)))
    for r, d in enumerate(ds):
        hits = [tree.ray_cast(Vector((x, -1.0, ez - d * full)), Vector((0, 1, 0)))[0] for x in xs]
        y = np.array([h.y if h else np.nan for h in hits])
        ok = ~np.isnan(y) & (y < -0.02)
        if ok.sum() < 8:
            continue
        hull = []
        for x, v in zip(xs[ok], y[ok]):
            while len(hull) > 1 and (hull[-1][0] - hull[-2][0]) * (v - hull[-2][1]) - (hull[-1][1] - hull[-2][1]) * (x - hull[-2][0]) <= 0:
                hull.pop()
            hull.append((x, v))
        env = np.interp(xs, *zip(*hull))
        gap[r, ok] = np.minimum(env - y, 0)[ok]
    print("SURCO mm max", round(float(-gap.min() * 1000), 2), "por altura", [(round(float(ds[r]), 2), round(float(-gap[r].min() * 1000), 1)) for r in range(0, 61, 6)])
    gap = np.maximum(gap, -0.006)
    k = np.array([1, 2, 3, 2, 1]) / 9
    for _ in range(2):
        gap = np.apply_along_axis(lambda a: np.convolve(np.pad(a, 2, "edge"), k, "valid"), 0, gap)
        gap = np.apply_along_axis(lambda a: np.convolve(np.pad(a, 2, "edge"), k, "valid"), 1, gap)
    ease = lambda t: (lambda u: u * u * (3 - 2 * u))(np.clip(t, 0, 1))
    d = (ez - base[:, 2]) / full
    c = np.clip((base[:, 0] - xs[0]) / (xs[1] - xs[0]), 0, len(xs) - 1.001)
    r = np.clip((d - ds[0]) / (ds[1] - ds[0]), 0, len(ds) - 1.001)
    ci, ri = c.astype(int), r.astype(int)
    cf, rf = c - ci, r - ri
    g = (gap[ri, ci] * (1 - cf) + gap[ri, ci + 1] * cf) * (1 - rf) + (gap[ri + 1, ci] * (1 - cf) + gap[ri + 1, ci + 1] * cf) * rf
    g *= ease((d - 0.36) / 0.08) * ease((1.0 - d) / 0.08) * (1 - ease((base[:, 1] + 0.060) / 0.030)) * ease((0.48 * full - np.abs(base[:, 0])) / (0.06 * full))

    def move(q):
        q = q.copy()
        q[:, 1] += g
        return q
    remap(face, move)


def chin_volume(face):
    """El menton retrocede desde la nariz y se redondea en las tres direcciones; antes era un filo plano."""
    me = face.data
    names = [m.name for m in me.materials]
    base = coords(me.vertices)
    iris = np.array(sorted({v for p in me.polygons if names[p.material_index] == "iris" for v in p.vertices}))
    ez = (base[iris, 2].min() + base[iris, 2].max()) / 2
    mid = base[(np.abs(base[:, 0]) < 0.006) & (base[:, 1] < -0.060)]
    low = mid[mid[:, 2].argmin()]
    full = ez - low[2]
    nose = mid[(mid[:, 2] < ez) & (mid[:, 2] > ez - 0.55 * full)][:, 1].min()
    # Perfil actual en el centro.
    levels = np.linspace(0.30, 1.0, 36)
    now = np.array([mid[np.abs((ez - mid[:, 2]) / full - t) < 0.035][:, 1].min() - nose for t in levels]) / full
    want = np.interp(levels, [a for a, _ in PROFILE], [w for _, w in PROFILE])
    push = np.convolve(np.pad(np.clip(want - now, -0.02, 0.25), 4, "edge"), np.ones(9) / 9, "valid")
    d = (ez - base[:, 2]) / full
    ease = lambda t: (lambda u: u * u * (3 - 2 * u))(np.clip(t, 0, 1))
    # Los costados retroceden mas que el centro: asi la cara curva de mejilla a mejilla. Nada en la oreja.
    side = 1 + ROUND * ease(np.abs(base[:, 0]) / (0.50 * full))
    reach = 1 - ease((base[:, 1] + 0.070) / 0.055)
    move_y = np.interp(d, levels, push) * full * side * reach * ease((d - 0.34) / 0.14)
    print("PERFIL antes", [(round(float(t), 2), round(float(n), 2)) for t, n in zip(levels[::5], now[::5])], "empuje", push[::5].round(3))

    def move(q):
        q = q.copy()
        q[:, 1] += move_y
        return q
    remap(face, move)


def contour(face, lift_by=None):
    """Lleva la mandibula y el menton a la curva medida, en todas las shape keys por igual."""
    me = face.data
    names = [m.name for m in me.materials]
    base = coords(me.vertices)
    iris = np.array(sorted({v for p in me.polygons if names[p.material_index] == "iris" for v in p.vertices}))
    ez = (base[iris, 2].min() + base[iris, 2].max()) / 2
    mid = base[(np.abs(base[:, 0]) < 0.004) & (base[:, 1] < -0.075)]
    chin = mid[mid[:, 2].argmin()]
    full = ez - chin[2]
    skin = np.zeros(len(base), bool)
    edges = set()
    for p in me.polygons:
        if names[p.material_index] == "cara":
            vs = list(p.vertices)
            skin[vs] = True
            edges |= {(min(a, b), max(a, b)) for a, b in zip(vs, vs[1:] + vs[:1])}
    edges = np.array(list(edges))
    p = base.copy()
    d = (ez - p[:, 2]) / full
    ahead = lambda q: 1 - np.clip((q[:, 1] + 0.050) / 0.040, 0, 1)
    ramp = np.clip((d - 0.40) / 0.35, 0, 1)
    p[:, 2] += (JAW_LIFT if lift_by is None else lift_by) * np.clip(p[:, 1] - (chin[1] + 0.012), 0, 0.050) * ramp * ramp * (3 - 2 * ramp)
    lift = p[:, 2] - base[:, 2]
    # Medio ancho actual a cada altura, solo de la parte de adelante.
    a, b = p[edges[:, 0]], p[edges[:, 1]]
    levels = np.linspace(-0.1, 1.0, 111)
    now = []
    for level in levels:
        z = ez - level * full
        m = (a[:, 2] - z) * (b[:, 2] - z) <= 0
        m &= a[:, 2] != b[:, 2]
        t = ((z - a[m, 2]) / (b[m, 2] - a[m, 2]))[:, None]
        q = a[m] + (b[m] - a[m]) * t
        q = q[q[:, 1] < -0.030]
        now.append(np.abs(q[:, 0]).max() / full if len(q) else 0.0)
    now = np.array(now)
    want = np.interp(levels, [j[0] for j in JAW], [j[1] for j in JAW])
    ratio = np.where(levels < 0.32, 1.0, want / np.maximum(now, 0.02))
    first = ratio[np.searchsorted(levels, 0.33)]
    ratio = np.where(levels < 0.32, 1 + (first - 1) * np.clip((levels - 0.10) / 0.22, 0, 1), ratio)
    ratio = np.convolve(np.pad(np.clip(ratio, 0.70, 1.20), 3, "edge"), np.ones(7) / 7, "valid")
    d = (ez - p[:, 2]) / full
    scale = 1 + (np.interp(d, levels, ratio) - 1) * ahead(base)
    print("CONTORNO factor", [(round(x, 2), round(float(np.interp(x, levels, ratio)), 2)) for x in (0.2, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9, 0.95, 1.0)])

    def move(q):
        q = q.copy()
        q[:, 0] *= scale
        q[:, 2] += lift
        return q
    remap(face, move)


def place_head(rig, face):
    """Lleva la cabeza a su lugar y le da las proporciones de Ella."""
    me = face.data
    iris = [v for p in me.polygons if me.materials[p.material_index].name == "iris" and p.center.x > 0 for v in p.vertices]
    c = np.array([me.vertices[v].co[:] for v in iris])
    eye = (c.min(0) + c.max(0)) / 2
    co = coords(me.vertices)
    front = co[(np.abs(co[:, 0]) < 0.004) & (co[:, 1] < -0.085)]
    chin = front[front[:, 2].argmin()]
    pivot = np.array((0.0, -0.025, 1.348))
    print("HAKU ojo", eye.round(4), "menton", chin.round(4), "iris", (c.max(0) - c.min(0)).round(4))
    drop = CHIN_Z - (pivot[2] + (chin[2] - pivot[2]) * HEAD)
    neck = rig.data.bones["Neck"].head_local
    shift = np.array((0.0, neck.y - 0.004 + 0.021 * HEAD, 0.0))

    def move(p):
        q = p.copy()
        # Cada ojo crece y se separa; alrededor el efecto se apaga de a poco.
        for s in (-1, 1):
            e = eye * (s, 1, 1)
            d = (p - e) / (0.040, 0.075, 0.040)
            near = np.exp(-np.maximum(0, np.linalg.norm(d, axis=1)) ** 4)[:, None]
            grow = (p - e) * (EYE_BIG[0] - 1, 0.0, EYE_BIG[1] - 1)
            out = np.array(((EYE_X / HEAD - eye[0]) * s, 0, 0.0))
            wide = np.exp(-(np.linalg.norm((p - e) / (0.050, 0.080, 0.060), axis=1)) ** 2)[:, None]
            q = q + grow * near + out * wide
        # Mandibula un poco mas redonda y menton menos en punta.
        depth = np.clip((eye[2] - q[:, 2]) / (eye[2] - chin[2]), 0, 1.1)
        ahead = np.clip((-0.045 - q[:, 1]) / 0.03, 0, 1)
        q[:, 0] *= 1 + ahead * np.interp(depth, [0, 0.45, 0.75, 0.92, 1.1], [0.0, 0.0, 0.0, 0.0, 0.0])
        # La nariz de Haku es muy larga de perfil.
        tip = np.array((0.0, -0.1318, 1.378))
        q[:, 1] += NOSE * np.exp(-((q[:, 0] / 0.016) ** 2 + ((q[:, 2] - tip[2] - 0.002) / 0.018) ** 2)) * np.clip((-0.100 - q[:, 1]) / 0.02, 0, 1)
        # Nariz y boca un poco mas arriba, como en las referencias.
        full = eye[2] - chin[2]
        d = (eye[2] - q[:, 2]) / full
        up = d - np.interp(d, [-9, 0.0, 0.20, 0.42, 0.70, 1.0, 9], [-9, 0.0, 0.20, 0.345, 0.590, 1.0, 9])
        q[:, 2] += up * full * np.clip((-0.03 - q[:, 1]) / 0.04, 0, 1)
        q = pivot + (q - pivot) * HEAD
        q[:, 2] += drop
        return shell_in(q + shift)
    remap(face, move)
    contour(face)
    for _ in range(3):
        contour(face, 0.0)
    chin_volume(face)
    convex_mouth(face)
    convex_mouth(face)
    # El iris crece un poco mas que el ojo.
    ids = [np.array(sorted({v for p in me.polygons if me.materials[p.material_index].name == "iris" and p.center.x * s > 0 for v in p.vertices})) for s in (1, -1)]

    def bigger(p):
        p = p.copy()
        for i, s in zip(ids, (1, -1)):
            m = (p[i].min(0) + p[i].max(0)) / 2
            p[i] = m + (p[i] - m) * (IRIS[0], 1, IRIS[1]) + (IRIS_OUT * s, IRIS_OUT * 0.25, 0.0006)
        return p
    remap(face, bigger)
    activate(rig)
    bpy.ops.object.mode_set(mode="EDIT")
    eb = rig.data.edit_bones
    skull = eb["Head"]
    skull.tail = Vector((0, skull.head.y, 1.47))
    for s, n in ((1, "L"), (-1, "R")):
        c = [me.vertices[v].co for p in me.polygons if me.materials[p.material_index].name == "iris" and p.center.x * s > 0 for v in p.vertices]
        mid = sum(c, Vector()) / len(c)
        b = eb.new("eye_" + n)
        b.head, b.tail = mid + Vector((0, 0.045, 0)), mid + Vector((0, -0.005, 0))
        b.parent = skull
    bpy.ops.object.mode_set(mode="OBJECT")
    c = coords(me.vertices)
    print("CARA ancho", np.ptp(c[:, 0]).round(3), "alto", c[:, 2].min().round(3), c[:, 2].max().round(3), "y", c[:, 1].min().round(3), c[:, 1].max().round(3))


def body_bones(rig, skin):
    """Saca los huesos que aca no se usan y pasa su peso al hueso de al lado."""
    skip = {"Breast_Root": "Chest"}
    for s in "LR":
        skip.update({f"Breast_{s}": "Chest", f"Breast_{s}_end": "Chest", f"UpperArm_Twist_{s}": f"UpperArm_{s}", f"LowerArm_Twist_{s}": f"LowerArm_{s}"})
    merge_groups(skin, skip)
    activate(rig)
    bpy.ops.object.mode_set(mode="EDIT")
    for n in skip:
        if n in rig.data.edit_bones:
            rig.data.edit_bones.remove(rig.data.edit_bones[n])
    bpy.ops.object.mode_set(mode="OBJECT")
    me = skin.data
    while len(me.uv_layers) > 1:
        me.uv_layers.remove(me.uv_layers[-1])
    me.uv_layers[0].name = "UVMap"
    me.materials.clear()
    me.materials.append(bpy.data.materials.new("piel"))
    # El cuello del cuerpo es mas fino que el de la cabeza.
    n = rig.data.bones["Neck"].head_local

    def neck(p):
        k = np.clip((p[:, 2] - (n.z + 0.004)) / 0.030, 0, 1)
        k = (k * k * (3 - 2 * k) * 0.20 * (np.abs(p[:, 0]) < 0.06))[:, None]
        q = p.copy()
        q[:, :2] += (p[:, :2] - (0, n.y - 0.004)) * k
        q[:, 2] += 0.17 * k[:, 0]                      # Entra bien en la cabeza.
        return q
    remap(skin, neck)
    for p in me.polygons:
        p.material_index, p.use_smooth = 0, True
        for i in p.loop_indices:
            me.uv_layers[0].data[i].uv = swatch("skin")


def blush(rig, face):
    """Rubor: una copia fina de los cachetes, escondida bajo la piel hasta que la forma "rubor" la saca."""
    eye = rig.data.bones["eye_L"].tail_local
    me = face.data
    me.materials.append(bpy.data.materials.get("rubor") or bpy.data.materials.new("rubor"))
    skin_slot = [m.name for m in me.materials].index("cara")
    bm = bmesh.new()
    bm.from_mesh(me)
    new = bm.verts.layers.shape.new("rubor")
    bm.normal_update()
    uv = bm.loops.layers.uv.active
    # Lejos de los bordes del ojo y de la boca, para que la copia escondida no se asome por ahi.
    edge = [e.verts[0].co.copy() for e in bm.edges if e.verts[0].co.y < -0.03 and sum(f.material_index == skin_slot for f in e.link_faces) == 1]
    rim = KDTree(len(edge))
    for i, p in enumerate(edge):
        rim.insert(p, i)
    rim.balance()
    zone = [f for f in bm.faces if f.material_index == skin_slot and f.normal.y < -0.10 and f.calc_center_median().y < -0.040
            and eye.z - 0.056 < f.calc_center_median().z < eye.z - 0.004 and min(rim.find(v.co)[2] for v in f.verts) > 0.0042]
    normals = {v: v.normal.copy() for f in zone for v in f.verts}
    twin = bmesh.ops.duplicate(bm, geom=zone)["vert_map"]
    keys = [bm.verts.layers.shape[k] for k in bm.verts.layers.shape.keys() if k != "rubor"]
    for v, n in normals.items():
        w = twin[v]
        for k in keys:
            w[k] = w[k] - n * 0.0040
        w.co = w.co - n * 0.0040
    for v in bm.verts:
        v[new] = v.co
    copies = {twin[v]: n for v, n in normals.items()}
    for w, n in copies.items():
        w[new] = w.co + n * 0.0044
    for f in {f for w in copies for f in w.link_faces}:
        f.material_index = len(me.materials) - 1
        for l in f.loops:
            l[uv].uv = (l.vert.co.x / 0.170 + 0.5, (l.vert.co.z - eye.z + 0.026) / 0.064 + 0.5)
    bm.to_mesh(me)
    bm.free()
    if "rubor" not in me.shape_keys.key_blocks:
        raise SystemExit("falta la forma rubor")


def raise_crown(rig, objects):
    """La coronilla sube y el flequillo se acerca a la frente: de perfil llega apenas mas alla de la nariz."""
    def move(p):
        p.y += FRINGE * smooth(-0.050, -0.145, p.y) * smooth(1.235, 1.285, p.z)
        p.z += CROWN * smooth(1.335, 1.455, p.z)
    for o in objects:
        for v in o.data.vertices:
            move(v.co)
    activate(rig)
    bpy.ops.object.mode_set(mode="EDIT")
    for e in rig.data.edit_bones:
        if e.name.split("_")[0] in ("mechon", "colita", "melena", "antena", "cinta"):
            for end in ("head", "tail"):
                p = getattr(e, end).copy()
                move(p)
                setattr(e, end, p)
    bpy.ops.object.mode_set(mode="OBJECT")


def proportions(rig, skin, head):
    """Lleva el cuerpo a las proporciones de las laminas: cuello corto y mas ancho, cabeza a 5,9 del alto, brazos cortos, piernas con carne."""
    bones = rig.data.bones
    pivot = np.array((0.0, bones["Head"].head_local.y, CHIN_Z))
    base, axis_y = bones["Neck"].head_local.z + 0.004, bones["Neck"].head_local.y
    legs = [[np.array(bones[n + s].head_local) for n in ("UpperLeg_", "LowerLeg_", "Foot_")] for s in ("L", "R")]
    ease = lambda a, b, v: (lambda t: t * t * (3 - 2 * t))(np.clip((v - a) / (b - a), 0, 1))

    def with_head(p):
        q = p.copy()
        up = p[:, 2] >= pivot[2]
        s = SMALL + (1 - SMALL) * ease(pivot[2], 1.05, p[:, 2])
        q[:, :2] = pivot[:2] + (p[:, :2] - pivot[:2]) * s[:, None]
        q[up, 2] = pivot[2] + (p[up, 2] - pivot[2]) * SMALL
        q[:, 2] -= DROP
        return q

    def with_body(p):
        q = p.copy()
        x, y, z = p.T
        arm = ease(0.98, 1.04, z)
        q[:, 0] = np.sign(x) * (np.abs(x) + (arm_x(np.abs(x)) - np.abs(x)) * arm)
        hand = (1 - 0.06 * ease(0.47, 0.53, np.abs(x)) * arm)
        ay, az = bones["Hand_L"].head_local.y, bones["Hand_L"].head_local.z
        q[:, 1], q[:, 2] = ay + (y - ay) * hand, az + (z - az) * hand
        # Cuello.
        col = (np.abs(x) < 0.09) & (z > base - 0.02)
        wide = 1 + (NECK - 1) * ease(base - 0.012, base + 0.030, z) * ease(0.085, 0.055, np.abs(x))
        q[col, 0] = q[col, 0] * wide[col]
        q[col, 1] = axis_y + (y[col] - axis_y) * (1 + (wide[col] - 1) * 0.75)
        q[col, 1] -= (NECK_FORWARD * ease(base - 0.005, base + 0.050, z) * ease(0.085, 0.055, np.abs(x)))[col]
        top = z > base
        long = (CHIN_Z - DROP - base) / (CHIN_Z - base)
        t = np.clip(z - base, 0, None)
        q[top & col, 2] = (base + t * (long + (1 - long) * ease(CHIN_Z - base, CHIN_Z - base + 0.05, t) * 0.5))[top & col]
        # Piernas: mas anchas alrededor de su eje.
        low = z < 0.75
        for side, (a, b, c) in zip((1, -1), legs):
            on = low & (x * side > 0)
            zz = z[on]
            cx, cy = (np.interp(zz, [c[2], b[2], a[2]], [c[i], b[i], a[i]]) for i in (0, 1))
            f = 1 + (LEG - 1) * ease(0.75, 0.50, zz) * ease(0.055, 0.13, zz) + (FOOT - 1) * ease(0.13, 0.055, zz)
            q[on, 0] = cx + (x[on] - cx) * f
            q[on, 1] = np.where(zz > 0.10, cy + (y[on] - cy) * f, y[on])
        return q
    remap(skin, with_body)
    for o in head:
        remap(o, with_head)
    activate(rig)
    bpy.ops.object.mode_set(mode="EDIT")
    top = ("eye", "mechon", "colita", "melena", "antena", "cinta")
    for e in rig.data.edit_bones:
        e.use_connect = False
    for e in rig.data.edit_bones:
        f = with_head if e.name.split("_")[0] in top else with_body
        ends = [f(np.array([getattr(e, n)[:]]))[0] for n in ("head", "tail")]
        if e.name == "Head":
            ends[1] = with_head(np.array([e.tail[:]]))[0]
        e.head, e.tail = Vector(ends[0]), Vector(ends[1])
    bpy.ops.object.mode_set(mode="OBJECT")


def shade(o, tint, amount):
    """Sombra pintada en el color de vertices: `amount(punto, normal)` de 0 a 1."""
    while o.data.color_attributes:
        o.data.color_attributes.remove(o.data.color_attributes[0])
    layer = o.data.color_attributes.new("Color", "BYTE_COLOR", "POINT")
    for d, v in zip(layer.data, o.data.vertices):
        k = amount(v.co, v.normal)
        d.color_srgb = (*(1 + (t - 1) * k for t in tint), 1)


SHADOW = (0.925, 0.775, 0.715)     # Sombra calida bajo la mandibula, como en los fotogramas.


def neck_shadow(face, skin, chin):
    """El cuello usa la luz plana de la cara y va entero en sombra: asi no se corta en parches al girar."""
    me = face.data
    spot = min((v for p in me.polygons if me.materials[p.material_index].name == "cara" for v in p.vertices), key=lambda i: (me.vertices[i].co - Vector((0.012, -0.10, chin + 0.115))).length)
    at = next(tuple(me.uv_layers[0].data[l].uv) for p in me.polygons if me.materials[p.material_index].name == "cara" for l, v in zip(p.loop_indices, p.vertices) if v == spot)
    sk = skin.data
    sk.materials.append(bpy.data.materials["cara"])
    slot = len(sk.materials) - 1
    for p in sk.polygons:
        if p.center.z > chin - 0.052 and abs(p.center.x) < 0.07 and p.center.z > 1.114:
            p.material_index = slot
            for l in p.loop_indices:
                sk.uv_layers[0].data[l].uv = at
    shade(skin, SHADOW, lambda p, n: smooth(1.112, 1.120, p.z) * (1.0 if abs(p.x) < 0.075 else 0.0))


def paint_white(objects):
    for o in objects:
        if "Color" not in o.data.color_attributes:
            while o.data.color_attributes:
                o.data.color_attributes.remove(o.data.color_attributes[0])
            layer = o.data.color_attributes.new("Color", "BYTE_COLOR", "POINT")
            for d in layer.data:
                d.color_srgb = (1, 1, 1, 1)


def finish(rig, objects):
    for o in objects:
        o.parent = rig
        if not any(m.type == "ARMATURE" for m in o.modifiers):
            o.modifiers.new("Armature", "ARMATURE").object = rig
    paint_white(objects)
    mats.toon(TEX)
    # Alrededor de los ojos no va contorno: en el dibujo el lagrimal queda abierto.
    eyes = [rig.data.bones["eye_" + n].tail_local for n in "LR"]
    def near_eye(p):
        if p.y > -0.015:
            return 1.0
        return smooth(1.0, 1.35, min(math.hypot((p.x - e.x) / (0.044 if (p.x - e.x) * e.x > 0 else 0.032), (p.z - e.z) / 0.0265) for e in eyes))
    mouth = Vector((0, -0.10, min(v.co.z for v in face.data.vertices if abs(v.co.x) < 0.004 and v.co.y < -0.08) + 0.030))
    mats.outlines(objects, {"Cara": lambda p: near_eye(p) * (0.45 + 0.55 * smooth(1.0, 1.4, math.hypot(p.x / 0.024, (p.z - mouth.z) / 0.016)) if p.y < -0.06 else 1.0)})
    bpy.ops.outliner.orphans_purge(do_recursive=True)
    OUT.parent.mkdir(parents=True, exist_ok=True)
    for o in objects:                      # Las expresiones arrancan apagadas.
        for k in (o.data.shape_keys.key_blocks[1:] if o.data.shape_keys else []):
            k.value = 0.0
    bpy.ops.file.pack_all()                # El .blend queda completo, con sus texturas adentro.
    bpy.ops.wm.save_as_mainfile(filepath=str(OUT), compress=True)
    print("GUARDADO", OUT, {o.name: sum(len(p.vertices) - 2 for p in o.data.polygons) for o in objects})


if __name__ == "__main__":
    rig, skin, face = load()
    parts_of_face(face)
    place_head(rig, face)
    blush(rig, face)
    body_bones(rig, skin)
    made = [face, skin]
    hair = []
    if STAGE != "cara":
        import pelo
        hair = pelo.build(rig, face, skin)
        raise_crown(rig, hair)
        made += hair
    proportions(rig, skin, [face, *hair])
    if STAGE != "cara":
        eye = sum(rig.data.bones["eye_" + n].head_local.z for n in "LR") / 2
        # Sombra del flequillo en la frente y de la cabeza en el cuello.
        jaw = eye - 0.045
        def under(p, n):
            """1 debajo de la mandibula: mira hacia abajo, o queda detras del borde, del lado del cuello."""
            return smooth(-0.30, -0.48, n.z) * smooth(jaw, jaw - 0.010, p.z) * smooth(-0.088, -0.074, p.y)
        front = lambda p: smooth(eye + 0.018, eye + 0.036, p.z) * smooth(-0.02, -0.05, p.y) * 0.45
        shade(face, SHADOW, lambda p, n: max(front(p), under(p, n)))
    if STAGE not in ("cara", "pelo"):
        import ropa
        made += ropa.build(rig, face, skin)
        chin = min(v.co.z for v in face.data.vertices if abs(v.co.x) < 0.01 and v.co.y < -0.08)
        neck_shadow(face, skin, chin)
        eyes = [rig.data.bones["eye_" + n].head_local.z for n in "LR"]
        iris = [v.co.z for p in face.data.polygons if face.data.materials[p.material_index].name == "iris" for v in (face.data.vertices[i] for i in p.vertices)]
        print("OJOS hueso", [round(z, 4) for z in eyes], "iris", round((min(iris) + max(iris)) / 2, 4), "ALTO", round(max(v.co.z for v in bpy.data.objects["Pelo"].data.vertices if abs(v.co.x) < 0.02), 3), "menton", round(chin, 3))
    finish(rig, made)
