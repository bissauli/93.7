"""El album, la camara instantanea, el Walkman, el casete, el disco con su funda y el tocadiscos, modelados en Blender.
Uso: blender -b --factory-startup -P luna/modelos.py   (deja luna/modelos/cosas.glb y mascara.png)
Ya van en los ejes de Godot: Y arriba, +Z hacia quien mira. El color va en los vertices; con alfa 0 lo tine el juego.
La mascara: R = rincones, G = cantos gastados, B = donde se junta la tinta. La usa modelo.gdshader."""
import bpy, bmesh, math, os
from math import pi, sin, cos, tau
from mathutils import Vector as V, Matrix, noise

AQUI = os.path.join(os.path.dirname(os.path.abspath(__file__)), "modelos")
LADO = 1024 if os.environ.get("BORRADOR") else 2048
AZUL, CREMA, OSCURO = (0.38, 0.52, 0.74), (0.97, 0.92, 0.84), (0.20, 0.16, 0.28)
MANDARINA, METAL, CORAL = (1.0, 0.54, 0.13), (0.78, 0.78, 0.83), (0.95, 0.60, 0.50)
LATON, CUERO, NEGRO = (0.93, 0.76, 0.46), (0.56, 0.34, 0.30), (0.24, 0.20, 0.32)
FRANJAS = [(0.79, 0.70, 0.89), (0.98, 0.74, 0.64), (0.95, 0.72, 0.30), (0.92, 0.42, 0.29), (0.60, 0.62, 0.68), (0.50, 0.76, 0.44)]
TENIDO = (1, 1, 1, 0) # el color lo pone el juego
grupos, temblor = {}, {}
az = 7

def claro(c, k): return tuple(x + (1 - x) * k for x in c)
def oscuro(c, k): return tuple(x * (1 - k) for x in c)

# ---------- formas ----------
def rr(cx, cy, w, h, r, n=5):
    q = []
    for sx, sy, a in ((1, 1, 0), (-1, 1, pi / 2), (-1, -1, pi), (1, -1, 1.5 * pi)):
        for i in range(n + 1):
            b = a + pi / 2 * i / n
            q.append((cx + sx * (w / 2 - r) + r * cos(b), cy + sy * (h / 2 - r) + r * sin(b)))
    return q

def ronda(cx, cy, r, n=24): return [(cx + r * cos(tau * i / n), cy + r * sin(tau * i / n)) for i in range(n)]

def pieza(grupo, bm, color, bisel=0.0, paso=0.0, m=None, seg=3, pinta=None):
    """Corta en cuadricula para que los bordes puedan temblar, bisela y deja las caras planas planas."""
    if paso:
        for e in range(3):
            c = [v.co[e] for v in bm.verts]; a, b = min(c), max(c)
            for i in range(1, int((b - a) / paso) + 1):
                no = V((0, 0, 0)); no[e] = 1; co = V((0, 0, 0)); co[e] = a + (b - a) * i / (int((b - a) / paso) + 1)
                bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=co, plane_no=no)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(grupo); bm.to_mesh(me); bm.free()
    for _ in range(2): me.materials.append(None)
    o = bpy.data.objects.new(grupo, me); bpy.context.scene.collection.objects.link(o)
    if bisel:
        b = o.modifiers.new("b", "BEVEL"); b.width = bisel; b.segments = seg; b.limit_method = "ANGLE"; b.angle_limit = math.radians(38); b.use_clamp_overlap = True; b.material = 1
    me.shade_smooth()
    w = o.modifiers.new("w", "WEIGHTED_NORMAL"); w.weight = 100; w.keep_sharp = False
    o2 = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get()))
    o.modifiers.clear(); o.data = o2; me = o2
    while me.uv_layers: me.uv_layers.remove(me.uv_layers[0]) # el tubo trae el suyo
    if m: me.transform(m)
    canto = me.attributes.new("canto", "FLOAT", "CORNER") # lo que hizo el bisel es lo que se gasta
    for f in me.polygons:
        for i in f.loop_indices: canto.data[i].value = float(bool(bisel) and f.material_index == 1)
    a = me.color_attributes.new("Color", "FLOAT_COLOR", "POINT")
    for v in me.vertices:
        c = pinta(v.co) if pinta else color
        a.data[v.index].color = tuple(c) if len(c) == 4 else tuple(c) + (1,)
    grupos.setdefault(grupo, []).append(o)
    return o

def prisma(grupo, borde, z0, z1, color, bisel=0.01, huecos=(), paso=0.14, m=None, seg=3):
    bm = bmesh.new(); ar = []
    for l in [borde, *huecos]:
        vs = [bm.verts.new((x, y, z0)) for x, y in l]
        ar += [bm.edges.new((vs[i], vs[(i + 1) % len(vs)])) for i in range(len(vs))]
    bmesh.ops.triangle_fill(bm, use_beauty=True, edges=ar)
    bmesh.ops.dissolve_limit(bm, angle_limit=0.01, verts=bm.verts, edges=bm.edges) if not huecos else None
    r = bmesh.ops.extrude_face_region(bm, geom=bm.faces[:])
    bmesh.ops.translate(bm, vec=(0, 0, z1 - z0), verts=[g for g in r["geom"] if isinstance(g, bmesh.types.BMVert)])
    return pieza(grupo, bm, color, bisel, paso, m, seg)

def caja(grupo, t, p, color, bisel=0.01, giro=None, r=0.0, paso=0.14):
    m = Matrix.Translation(p) @ (giro or Matrix())
    return prisma(grupo, rr(0, 0, t[0], t[1], max(r, 0.0001), 5) if r else [(-t[0] / 2, -t[1] / 2), (t[0] / 2, -t[1] / 2), (t[0] / 2, t[1] / 2), (-t[0] / 2, t[1] / 2)], -t[2] / 2, t[2] / 2, color, bisel, (), paso, m)

def torno(grupo, perfil, p, color, n=32, giro=None, onda=None, pinta=None, bisel=0.0):
    """Perfil [(radio, alto)] que gira alrededor de Y. giro lo acuesta."""
    bm = bmesh.new(); f = []
    for r, y in perfil:
        f.append([bm.verts.new((0, y, 0))] if r < 1e-5 else [bm.verts.new((r * (onda(i) if onda else 1) * cos(tau * i / n), y, r * (onda(i) if onda else 1) * sin(tau * i / n))) for i in range(n)])
    for a, b in zip(f, f[1:]):
        for i in range(n):
            j = (i + 1) % n
            q = [a[i % len(a)], a[j % len(a)], b[j % len(b)], b[i % len(b)]]
            q = list(dict.fromkeys(q))
            if len(q) > 2: bm.faces.new(q)
    return pieza(grupo, bm, color, bisel, 0, Matrix.Translation(p) @ (giro or Matrix()), 2, pinta)

def tubo(grupo, puntos, r, color, n=8, m=None):
    cu = bpy.data.curves.new("t", "CURVE"); cu.dimensions = "3D"; cu.bevel_depth = r; cu.bevel_resolution = n // 4; cu.resolution_u = 8; cu.use_fill_caps = True
    s = cu.splines.new("NURBS"); s.points.add(len(puntos) - 1); s.use_endpoint_u = True; s.order_u = 3
    for q, p in zip(s.points, puntos): q.co = (*p, 1)
    o = bpy.data.objects.new("t", cu); bpy.context.scene.collection.objects.link(o)
    me = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); bpy.data.objects.remove(o)
    bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
    return pieza(grupo, bm, color, 0, 0, m)

ACOSTADO = Matrix.Rotation(pi / 2, 4, "X") # el eje del torno pasa a +Z
def tornillo(grupo, x, y, z, r, color=METAL, m=None):
    g = (m or Matrix())
    torno(grupo, [(0, 0.0), (r, 0.0), (r, 0.008), (r * 0.75, 0.012), (0, 0.012)], (0, 0, 0), color, 16, g @ Matrix.Translation((x, y, z)) @ ACOSTADO)
    a = 0.4 + x * 9 + y * 5 # cada uno quedo girado distinto
    for k in (0, pi / 2): caja(grupo, (r * 1.25, r * 0.26, 0.006), (0, 0, 0), OSCURO, 0.0, g @ Matrix.Translation((x, y, z + 0.011)) @ Matrix.Rotation(a + k, 4, "Z"))

# ---------- el casete: 1 de ancho, el dibujo mide 640 x 408 ----------
def px(x, y): return ((x - 320) / 640, (204 - y) / 640)
EJES = [px(232, 234), px(408, 234)]
VENTANA = rr(0, px(0, 234)[1], 296 / 640, 96 / 640, 45 / 640, 8)
def casete():
    g = "cinta"
    pies = [ronda(*px(212, 374), 0.019, 14), ronda(*px(428, 374), 0.019, 14), rr(*px(275, 380), 0.024, 0.024, 0.004, 2), rr(*px(365, 380), 0.024, 0.024, 0.004, 2)]
    fuera = rr(0, 0, 1.0, 0.6375, 0.035, 6)
    prisma(g, fuera, 0.0025, 0.055, TENIDO, 0.011, [VENTANA] + pies)
    prisma(g, fuera, -0.055, -0.0025, TENIDO, 0.011, [ronda(*e, 0.051) for e in EJES] + pies)
    pie = [px(150, 334), px(134, 407), px(506, 407), px(490, 334)]
    for z in ((0.050, 0.066), (-0.066, -0.050)): prisma(g, pie, *z, (0.90, 0.90, 0.92, 0), 0.007, pies)
    prisma(g, rr(0, 0, 0.95, 0.59, 0.02), -0.004, 0.003, OSCURO, 0.0, [ronda(*e, 0.052) for e in EJES])
    for e, r, k in ((EJES[0], 78 / 640, 11), (EJES[1], 46 / 640 + 0.012, 3)): # la cinta enrollada, vuelta sobre vuelta
        perfil = [(0.050, 0.002)]
        for i in range(k + 1):
            a = 0.050 + (r - 0.050) * i / (k + 1); b = 0.050 + (r - 0.050) * (i + 1) / (k + 1)
            perfil += [(a + 0.0012, 0.028), (b - 0.0012, 0.028), (b, 0.0255)]
        torno(g, perfil + [(r, 0.002)], (*e, 0), (0.50, 0.33, 0.29), 40, ACOSTADO)
    for x, y in ((22, 22), (618, 22), (22, 386), (618, 386), (320, 328)): tornillo(g, *px(x, y), 0.053, 0.014)
    for x in (-1, 1): caja(g, (0.055, 0.010, 0.030), (x * 0.40, 0.3175, 0), OSCURO, 0.0) # las lengüetas para no grabar encima
    # El papel de la etiqueta, con su ventanita.
    temblor["etiqueta"] = temblor[g] = 0.0022
    prisma("etiqueta", rr(0, px(0, 174)[1], 548 / 640, 276 / 640, 0.022), 0.0545, 0.0585, CREMA, 0.0012, [VENTANA], 0.10, None, 1)
    # Un carrete, que gira.
    bm = "carrete"; temblor[bm] = 0
    dientes = []
    for i in range(36):
        dentro = 0.0175 if i % 6 in (0, 1) else 0.031
        dientes.append((dentro * cos(tau * i / 36), dentro * sin(tau * i / 36)))
    prisma(bm, ronda(0, 0, 0.0475, 36), -0.045, 0.036, CREMA, 0.0030, [dientes], 0, None, 2)

# ---------- el Walkman ----------
def walkman():
    g = "walkman"; temblor[g] = 0.0045
    fuera = rr(0, 0, 1.32, 1.02, 0.075, 7)
    prisma(g, fuera, -0.19, -0.088, oscuro(AZUL, 0.10), 0.030)
    prisma(g, rr(0, 0, 1.285, 0.985, 0.06, 7), -0.10, -0.07, OSCURO, 0.0)
    prisma(g, fuera, -0.080, 0.040, AZUL, 0.018)
    prisma(g, rr(0, -0.085, 1.30, 0.85, 0.06, 6), 0.030, 0.100, AZUL, 0.016, [rr(0, -0.075, 1.07, 0.70, 0.045, 6)])
    prisma(g, rr(0, -0.075, 1.09, 0.72, 0.02), 0.038, 0.046, OSCURO, 0.0)
    # Adentro: los dos ejes, el cabezal y las rueditas de goma.
    for e in EJES:
        q = (e[0] * 0.985, -0.075 + e[1] * 0.985)
        torno(g, [(0, 0), (0.040, 0), (0.040, 0.010), (0.022, 0.014), (0.020, 0.080), (0.010, 0.092), (0, 0.092)], (*q, 0.045), CREMA, 20, ACOSTADO)
        for k in range(3): caja(g, (0.052, 0.008, 0.055), (*q, 0.090), CREMA, 0.002, Matrix.Rotation(k * pi / 3, 4, "Z"))
    caja(g, (0.20, 0.060, 0.050), (0, -0.375, 0.068), METAL, 0.008)
    caja(g, (0.07, 0.030, 0.012), (0, -0.365, 0.096), oscuro(METAL, 0.45), 0.003)
    for x in (-0.19, 0.19): torno(g, [(0, 0), (0.030, 0), (0.030, 0.040), (0.010, 0.044), (0, 0.044)], (x, -0.375, 0.045), NEGRO, 18, ACOSTADO)
    # La banda de arriba, con las seis franjas pintadas, el volumen y la perilla.
    prisma(g, rr(0, 0.425, 1.345, 0.178, 0.050, 6), -0.195, 0.128, CREMA, 0.022)
    prisma(g, rr(-0.435, 0.425, 0.325, 0.108, 0.022), 0.124, 0.1295, oscuro(CREMA, 0.12), 0.002)
    for i in range(6): prisma(g, rr(-0.56 + i * 0.05, 0.425, 0.048, 0.086, 0.004, 2), 0.127, 0.1345, FRANJAS[i], 0.003)
    prisma(g, rr(0.13, 0.425, 0.40, 0.030, 0.0145, 5), 0.124, 0.1295, OSCURO, 0.0)
    caja(g, (0.060, 0.070, 0.040), (0.20, 0.425, 0.140), METAL, 0.010, r=0.012)
    for k in (-1, 0, 1): caja(g, (0.006, 0.048, 0.006), (0.20 + k * 0.014, 0.425, 0.161), oscuro(METAL, 0.4), 0.0)
    for i in range(7): caja(g, (0.007, 0.012 + 0.003 * i, 0.004), (-0.05 + i * 0.06, 0.380 , 0.129), OSCURO, 0.0)
    torno(g, [(0, 0), (0.064, 0), (0.064, 0.006), (0, 0.006)], (0.55, 0.425, 0.126), OSCURO, 28, ACOSTADO)
    torno(g, [(0, 0), (0.056, 0), (0.054, 0.034), (0.044, 0.042), (0, 0.040)], (0.55, 0.425, 0.128), MANDARINA, 48, ACOSTADO, lambda i: 1 if i % 4 < 2 else 0.93)
    caja(g, (0.009, 0.034, 0.006), (0.562, 0.440, 0.171), CREMA, 0.002, Matrix.Rotation(-0.7, 4, "Z"))
    prisma(g, [(x, -z) for x, z in rr(0.14, 0.02, 0.66, 0.21, 0.03)], 0.505, 0.520, OSCURO, 0.004, m=Matrix.Rotation(-pi / 2, 4, "X")) # la cama de las teclas
    for x in (-0.52, -0.58): torno(g, [(0, 0), (0.016, 0), (0.016, 0.016), (0, 0.018)], (x, 0.510, 0.0), METAL, 14)
    # La ficha y el cable de los auriculares.
    torno(g, [(0, 0), (0.044, 0), (0.044, 0.014), (0, 0.014)], (0.58, 0.508, 0), METAL, 24)
    torno(g, [(0, 0), (0.026, 0), (0.026, 0.010), (0.031, 0.014), (0.031, 0.070), (0.026, 0.074), (0.022, 0.078), (0.026, 0.082), (0.022, 0.090), (0.024, 0.094), (0.018, 0.106), (0, 0.106)], (0.58, 0.520, 0), CREMA, 20)
    tubo(g, [(0.58, 0.60, 0), (0.58, 0.72, 0.01), (0.66, 0.82, 0.03), (0.82, 0.74, 0.06), (0.90, 0.30, 0.10), (0.84, -0.40, 0.08), (0.98, -1.30, 0), (0.90, -2.40, 0)], 0.0145, NEGRO)
    for x, y in ((-0.60, -0.45), (0.60, -0.45)): tornillo(g, x, y, 0.098, 0.017)
    # La tapa, con la bisagra en el origen.
    t = "tapa"; temblor[t] = 0.0035
    vano = rr(0, 0.400, 1.030, 0.655, 0.040, 6)
    prisma(t, rr(0, 0.397, 1.20, 0.800, 0.060, 7), 0.018, 0.085, claro(AZUL, 0.16), 0.016, [vano])
    prisma(t, rr(0, 0.397, 1.150, 0.752, 0.050, 7), 0.080, 0.108, claro(AZUL, 0.26), 0.010, [rr(0, 0.400, 1.055, 0.680, 0.045, 6)])
    for i in range(6): caja(t, (0.010, 0.030, 0.012), (-0.06 + i * 0.024, 0.7480, 0.108), oscuro(AZUL, 0.25), 0.003) # donde se apoya el pulgar
    for x in (-0.43, 0.43): torno(t, [(0, -0.08), (0.028, -0.08), (0.028, 0.08), (0, 0.08)], (x, 0.0, 0.035), METAL, 16, Matrix.Rotation(pi / 2, 4, "Z"), bisel=0.004)
    # Las tres teclas, hundidas donde va el dedo.
    perfil = [(-0.08, -0.05), (0.08, -0.05), (0.08, 0.035), (0.062, 0.050), (0.03, 0.043), (-0.02, 0.038), (-0.06, 0.046), (-0.08, 0.050)] # (z, y)
    iconos = [[[(-0.016, -0.022), (0.024, 0), (-0.016, 0.022)]], [rr(0, 0, 0.040, 0.040, 0.004, 2)], [[(0.0, -0.020), (0.0, 0.020), (-0.030, 0)], [(0.030, -0.020), (0.030, 0.020), (0.0, 0)]]]
    for i in range(3):
        k = "tecla%d" % i; temblor[k] = 0.002
        prisma(k, [(-z, y) for z, y in perfil], -0.085, 0.085, [MANDARINA, (0.82, 0.81, 0.86), (0.82, 0.81, 0.86)][i], 0.010, m=Matrix.Rotation(pi / 2, 4, "Y"))
        for q in iconos[i]: prisma(k, [(x, y - 0.004) for x, y in q], 0.078, 0.0835, OSCURO, 0.0)

# ---------- el disco y su funda ----------
def surcos(r, dentro, k=9, alto=0.005):
    q = [(0, -alto), (r - 0.004, -alto), (r, 0), (r - 0.004, alto)]
    for i in range(k):
        a = r - 0.010 - (r - 0.010 - dentro) * i / k
        q += [(a, alto), (a - r * 0.010, alto * 0.45), (a - r * 0.020, alto)]
    return q + [(0, alto)]

def brillo(eje):
    def f(p):
        q = p - V(eje); a = math.atan2(q.z, q.x) if eje[2] == 0 and temblor.get("disco") == 0 else math.atan2(q.y, q.x)
        return claro(NEGRO, 0.17 * max(0, cos(2 * (a - 0.7))) ** 7) # dos cunas de luz, como en los dibujos
    return f

def disco():
    temblor["disco"] = temblor["marbete"] = 0
    torno("disco", surcos(0.150, 0.060), (0, 0, 0), NEGRO, 72, pinta=lambda p: claro(NEGRO, 0.20 * max(0, cos(2 * (math.atan2(p.z, p.x) - 0.7))) ** 7))
    torno("disco", [(0, 0), (0.011, 0.004), (0.011, 0.007), (0, 0.007)], (0.034, 0.0045, 0), MANDARINA, 14)
    torno("marbete", [(0, 0), (0.053, 0), (0.053, 0.0062), (0.044, 0.0068), (0.043, 0.0055), (0.041, 0.0068), (0, 0.0068)], (0, 0, 0), TENIDO, 40)
    g = "funda"; temblor[g] = temblor["cubierta"] = 0.0035
    hoja = rr(0, 0, 1, 1, 0.014, 3)
    prisma(g, hoja, 0.0065, 0.0165, TENIDO, 0.004, paso=0.10)
    prisma(g, hoja, -0.0165, -0.0065, TENIDO, 0.004, paso=0.10)
    caja(g, (0.012, 0.985, 0.022), (-0.492, 0, 0), (0.86, 0.86, 0.88, 0), 0.003, paso=0.10)
    for y in (-0.492, 0.492): caja(g, (0.985, 0.012, 0.022), (0, y, 0), (0.86, 0.86, 0.88, 0), 0.003, paso=0.10)
    torno(g, [(a, b * 0.8) for a, b in surcos(0.46, 0.20, 9, 0.0055)], (0.16, 0, 0), NEGRO, 72, ACOSTADO)
    for z in ((0.0163, 0.0185), (-0.0185, -0.0163)): prisma("cubierta", rr(0, 0, 0.982, 0.982, 0.016, 3), *z, CREMA, 0.0, paso=0.10)

# ---------- el tocadiscos: una valijita ----------
def tocadiscos():
    g = "toca"; temblor[g] = 0.0022
    piso = Matrix.Rotation(-pi / 2, 4, "X") # lo dibujado en XY queda acostado: Y pasa a -Z
    prisma(g, rr(0, 0, 0.46, 0.38, 0.045, 7), 0.012, 0.140, CORAL, 0.010, m=piso, paso=0.10)
    prisma(g, rr(0, 0, 0.466, 0.386, 0.047, 7), 0.104, 0.114, CREMA, 0.003, m=piso, paso=0.10)
    prisma(g, rr(0, 0, 0.425, 0.345, 0.032, 6), 0.136, 0.143, CREMA, 0.003, m=piso, paso=0.10)
    for x in (-0.18, 0.18):
        for z in (-0.14, 0.14): torno(g, [(0, 0), (0.018, 0), (0.021, 0.014), (0, 0.014)], (x, 0.002, z), OSCURO, 14)
    # Las esquinas de laton.
    for sx in (-1, 1):
        for sz in (-1, 1):
            q = [(0.2335 * sx, -0.128 * sz)] + [((0.185 + 0.0485 * cos(a)) * sx, -(0.145 + 0.0485 * sin(a)) * sz) for a in [pi / 2 * i / 6 for i in range(7)]] + [(0.168 * sx, -0.1935 * sz), (0.168 * sx, -0.188 * sz), (0.228 * sx, -0.128 * sz)]
            prisma(g, q[1:-1] + [(0.186 * sx, -0.146 * sz), (0.2335 * sx - 0.006 * sx, -0.128 * sz)], 0.008, 0.052, LATON, 0.002, m=piso, paso=0)
    # Adelante: el parlante, el broche y la manija.
    prisma(g, rr(-0.125, 0.062, 0.120, 0.066, 0.012), 0.186, 0.1925, OSCURO, 0.0, m=Matrix.Rotation(pi, 4, "Y"))
    for i in range(5): caja(g, (0.112, 0.0062, 0.008), (0.125, 0.037 + i * 0.0125, -0.193), CREMA, 0.002)
    caja(g, (0.046, 0.040, 0.010), (0, 0.112, -0.194), LATON, 0.003, r=0.008)
    caja(g, (0.018, 0.020, 0.010), (0, 0.108, -0.200), oscuro(LATON, 0.25), 0.003)
    for x in (-0.055, 0.055): torno(g, [(0, 0), (0.012, 0), (0.010, 0.012), (0, 0.013)], (x, 0.064, -0.189), LATON, 14, Matrix.Rotation(-pi / 2, 4, "X"))
    tubo(g, [(-0.055, 0.064, -0.196), (-0.056, 0.050, -0.216), (-0.035, 0.040, -0.224), (0.035, 0.040, -0.224), (0.056, 0.050, -0.216), (0.055, 0.064, -0.196)], 0.0085, CUERO)
    # El plato, con los puntitos del borde.
    dientes = lambda p: OSCURO if math.hypot(p.x + 0.05, p.z) > 0.1565 and int(round((math.atan2(p.z, p.x + 0.05) + pi) / tau * 48)) % 2 else METAL
    torno(g, [(0, 0), (0.160, 0), (0.160, 0.0055), (0.153, 0.0060), (0, 0.0060)], (-0.05, 0.1405, 0), METAL, 48, pinta=dientes)
    torno(g, [(0, 0), (0.004, 0), (0.0035, 0.024), (0, 0.026)], (-0.05, 0.143, 0), METAL, 10)
    # El brazo: la base, el contrapeso, el cano y la pua.
    torno(g, [(0, 0), (0.034, 0), (0.032, 0.008), (0.020, 0.012), (0.017, 0.036), (0.012, 0.042), (0, 0.043)], (0.175, 0.141, 0.115), METAL, 24)
    va = V((0.175, 0.192, 0.115)); cabeza = V((0.060, 0.168, -0.070))
    tubo(g, [(0.182, 0.194, 0.150), va, (0.170, 0.190, 0.02), (0.135, 0.180, -0.035), cabeza], 0.0050, claro(METAL, 0.5))
    torno(g, [(0, -0.014), (0.015, -0.014), (0.017, -0.010), (0.017, 0.010), (0.015, 0.014), (0, 0.014)], (0.182, 0.194, 0.152), OSCURO, 18, ACOSTADO)
    caja(g, (0.020, 0.010, 0.036), cabeza + V((-0.012, -0.002, -0.010)), MANDARINA, 0.003, Matrix.Rotation(0.95, 4, "Y"))
    caja(g, (0.004, 0.012, 0.004), cabeza + V((-0.018, -0.010, -0.014)), METAL, 0.0)
    for z, c, r in ((-0.125, MANDARINA, 0.017), (-0.080, CREMA, 0.013)):
        torno(g, [(0, 0), (r, 0), (r * 0.9, 0.013), (r * 0.7, 0.016), (0, 0.016)], (0.186, 0.142, z), c, 24, onda=lambda i: 1 if i % 4 < 2 else 0.92)
    # La tapa abierta: forro, dos correas y las bisagras.
    t = Matrix.Translation((0, 0.30, 0.225)) @ Matrix.Rotation(0.22, 4, "X")
    prisma(g, rr(0, 0, 0.46, 0.38, 0.045, 7), 0.004, 0.028, CORAL, 0.010, m=t, paso=0.10)
    prisma(g, rr(0, 0, 0.46, 0.38, 0.045, 7), -0.028, 0.012, CORAL, 0.007, [rr(0, 0, 0.415, 0.335, 0.030, 6)], m=t, paso=0.10)
    prisma(g, rr(0, 0, 0.466, 0.386, 0.047, 7), -0.012, -0.004, CREMA, 0.003, [rr(0, 0, 0.44, 0.36, 0.04, 6)], m=t, paso=0.10)
    prisma(g, rr(0, 0, 0.42, 0.34, 0.03, 6), -0.001, 0.006, (0.80, 0.72, 0.90), 0.0, m=t, paso=0.10)
    prisma(g, rr(0, -0.105, 0.36, 0.105, 0.012, 4), -0.010, 0.0, (0.70, 0.62, 0.83), 0.004, m=t, paso=0.06) # el bolsillo
    caja(g, (0.36, 0.010, 0.008), t @ V((0, -0.054, -0.011)), CREMA, 0.002, Matrix.Rotation(0.22, 4, "X"), paso=0.06)
    for x in (-0.12, 0.12):
        for y in range(5): caja(g, (0.004, 0.012, 0.003), t @ V((x, -0.145 + y * 0.018, -0.0105)), CREMA, 0.0, Matrix.Rotation(0.22, 4, "X"))
        torno(g, [(0, -0.026), (0.010, -0.026), (0.010, 0.026), (0, 0.026)], (x, 0.140, 0.190), LATON, 14, Matrix.Rotation(pi / 2, 4, "Z"), bisel=0.002)
    for sx in (-1, 1):
        for sy in (-1, 1): prisma(g, [((0.185 + 0.0485 * cos(a)) * sx, (0.145 + 0.0485 * sin(a)) * sy) for a in [pi / 2 * i / 6 for i in range(7)]] + [(0.166 * sx, 0.166 * sy)], -0.030, 0.030, LATON, 0.002, m=t, paso=0)
        tubo(g, [(0.222 * sx, 0.141, 0.090), (0.222 * sx, 0.20, 0.145), t @ V((0.219 * sx, -0.02, -0.027))], 0.0035, METAL)

# ---------- la camara instantanea: 1 de ancho, apoyada en y = 0 ----------
CIRUELA = (0.42, 0.34, 0.55)
def redondear(pts, r, n=4):
    """Las esquinas de un perfil convexo, con radio."""
    q = []
    for i, p in enumerate(pts):
        a, b, c = V(pts[i - 1]), V(p), V(pts[(i + 1) % len(pts)])
        u, w = (a - b).normalized(), (c - b).normalized(); t = r / math.tan(u.angle(w) / 2)
        o = b + (u + w).normalized() * r / sin(u.angle(w) / 2)
        d, e = b + u * t - o, b + w * t - o
        for k in range(n + 1): q.append(tuple(o + (d * (1 - k / n) + e * k / n).normalized() * r))
    return q

def camara():
    g = "camara"; temblor[g] = 0.0042
    lado = Matrix.Rotation(-pi / 2, 4, "Y") # un perfil (z, y) estirado a lo largo de X
    def boton(x, y, z, perfil, color, n=32, **k): return torno(g, [(a, b) for a, b in perfil], (x, y, z), color, n, ACOSTADO, **k)
    # La base, con la ranura de verdad: la foto (0.86) pasa por el medio.
    prisma(g, redondear([(-0.50, 0.0), (0.476, 0.0), (0.476, 0.29), (-0.50, 0.29)], 0.05), -0.50, 0.50, CIRUELA, 0.028, m=lado)
    prisma(g, rr(0, 0.145, 0.985, 0.275, 0.045, 6), 0.470, 0.488, OSCURO, 0.0)
    prisma(g, rr(0, 0.145, 1.0, 0.29, 0.050, 6), 0.482, 0.530, CIRUELA, 0.012, [rr(0, 0.155, 0.905, 0.044, 0.021, 5)])
    prisma(g, rr(0, 0.155, 0.945, 0.078, 0.036, 6), 0.526, 0.536, claro(CIRUELA, 0.22), 0.004, [rr(0, 0.155, 0.905, 0.044, 0.021, 5)])
    prisma(g, rr(0, 0.155, 0.915, 0.054, 0.026, 5), 0.484, 0.528, (0.13, 0.10, 0.20), 0.0, [rr(0, 0.155, 0.893, 0.036, 0.0175, 5)]) # el forro
    for x in (-0.38, 0.38):
        for z in (-0.36, 0.36): torno(g, [(0, -0.012), (0.036, -0.012), (0.042, 0.006), (0, 0.006)], (x, 0, z), OSCURO, 18)
    # El cuerpo crema, en cuna.
    prisma(g, redondear([(-0.49, 0.27), (0.40, 0.27), (0.40, 0.90), (0.12, 0.90), (-0.49, 0.46)], 0.05), -0.485, 0.485, CREMA, 0.028, m=lado)
    prisma(g, redondear([(-0.505, 0.278), (0.415, 0.278), (0.415, 0.300), (-0.505, 0.300)], 0.008, 2), -0.492, 0.492, oscuro(CREMA, 0.22), 0.004, m=lado)
    for sx in (-1, 1):
        q = Matrix.Rotation(sx * pi / 2, 4, "Y")
        for z, y in ((0.32, 0.36), (0.32, 0.82), (-0.38, 0.36)): tornillo(g, -sx * z, y, 0.483, 0.017, m=q)
        for i in range(6): caja(g, (0.016, 0.26 - 0.018 * i, 0.020), (sx * 0.485, 0.56 - 0.022 * i, 0.20 - i * 0.045), oscuro(CREMA, 0.10), 0.006) # para agarrarla
    for i in range(4): caja(g, (0.30, 0.012, 0.014), (0.0, 0.900, 0.19 + i * 0.035), oscuro(CREMA, 0.14), 0.004)
    # La cara, con su cordon y sus tornillos.
    prisma(g, rr(0, 0.595, 0.885, 0.525, 0.062, 6), 0.380, 0.412, oscuro(CREMA, 0.16), 0.008)
    prisma(g, rr(0, 0.595, 0.860, 0.500, 0.052, 6), 0.380, 0.432, claro(CIRUELA, 0.12), 0.013)
    for x in (-0.395, 0.395):
        for y in (0.380, 0.810): tornillo(g, x, y, 0.430, 0.013)
    # El lente: aro de metal, anillo estriado, tubo y vidrio.
    c = (0.0, 0.56)
    boton(*c, 0.425, [(0, 0), (0.222, 0), (0.222, 0.012), (0.214, 0.020), (0, 0.020)], METAL, 56)
    boton(*c, 0.440, [(0.15, 0), (0.200, 0), (0.205, 0.006), (0.205, 0.048), (0.198, 0.056), (0.15, 0.056)], CREMA, 128, onda=lambda i: 1 if i % 4 < 2 else 0.962)
    boton(*c, 0.470, [(0.10, 0), (0.172, 0), (0.172, 0.068), (0.166, 0.076), (0.154, 0.076), (0.148, 0.070), (0.144, 0.050), (0.134, 0.050), (0.130, 0.034), (0.120, 0.034), (0.116, 0.018), (0.10, 0.018)], oscuro(CIRUELA, 0.30), 56)
    def vidrio(p): # como se dibuja un ojo: borde oscuro, azul, pupila, y dos reflejos
        x, y = p.x - c[0], p.y - c[1]; r = math.hypot(x, y)
        if r < 0.050: return (0.17, 0.13, 0.28)
        if r < 0.058: return (0.30, 0.38, 0.58)
        k = max(0.0, cos(math.atan2(y, x) - 2.3)) ** 3
        b = (0.55, 0.74, 0.88) if r < 0.098 else (0.36, 0.50, 0.70)
        return claro(b, 0.75 * k if r < 0.092 else 0.15 * k)
    aros = [0.121, 0.112, 0.100, 0.096, 0.090, 0.080, 0.070, 0.060, 0.056, 0.052, 0.048, 0.030]
    boton(*c, 0.484, [(0.121, -0.004)] + [(a, 0.040 * (1 - (a / 0.121) ** 2)) for a in aros] + [(0, 0.040)], (1, 1, 1), 48, pinta=vidrio)
    for x, y, a in ((-0.040, 0.043, 0.019), (0.036, -0.034, 0.009)):
        boton(c[0] + x, c[1] + y, 0.484 + 0.040 * (1 - (x * x + y * y) / 0.0146) - 0.002, [(0, 0), (a, 0), (a * 0.8, 0.006), (0, 0.007)], (1, 1, 1), 16)
    for i in range(6): # las marcas de distancia
        a = math.radians(42 + i * 19.2); caja(g, (0.026 if i % 2 else 0.016, 0.006, 0.004), (c[0] + 0.243 * cos(a), c[1] + 0.243 * sin(a), 0.432), CREMA, 0.0, Matrix.Rotation(a, 4, "Z"))
    caja(g, (0.018, 0.010, 0.012), (0, c[1] + 0.190, 0.497), MANDARINA, 0.002)
    # El flash, con su reflector acanalado.
    prisma(g, rr(-0.285, 0.745, 0.222, 0.142, 0.026, 5), 0.425, 0.456, METAL, 0.007, [rr(-0.285, 0.745, 0.186, 0.106, 0.014, 4)])
    prisma(g, rr(-0.285, 0.745, 0.196, 0.116, 0.014, 4), 0.426, 0.438, (1.0, 0.94, 0.72), 0.0)
    for i in range(8): caja(g, (0.0055, 0.102, 0.006), (-0.285 + (i - 3.5) * 0.0225, 0.745, 0.439), (0.88, 0.75, 0.50), 0.0)
    # La ventanita del visor.
    prisma(g, rr(0.29, 0.745, 0.160, 0.130, 0.026, 5), 0.425, 0.462, CREMA, 0.008, [rr(0.29, 0.745, 0.098, 0.070, 0.012, 4)])
    prisma(g, rr(0.29, 0.745, 0.108, 0.080, 0.012, 4), 0.426, 0.440, (0.40, 0.52, 0.72), 0.0)
    prisma(g, [(0.255, 0.722), (0.268, 0.722), (0.292, 0.768), (0.279, 0.768)], 0.438, 0.4425, (0.80, 0.89, 0.95), 0.0)
    # El disparador y la perilla de claro y oscuro.
    boton(0.30, 0.475, 0.428, [(0, 0), (0.074, 0), (0.074, 0.010), (0.066, 0.017), (0, 0.017)], METAL)
    boton(0.30, 0.475, 0.440, [(0, 0), (0.056, 0), (0.056, 0.030), (0.050, 0.037), (0.034, 0.034), (0, 0.030)], MANDARINA)
    boton(-0.30, 0.470, 0.428, [(0, 0), (0.054, 0), (0.054, 0.007), (0, 0.007)], OSCURO)
    boton(-0.30, 0.470, 0.432, [(0, 0), (0.046, 0), (0.043, 0.024), (0.036, 0.029), (0, 0.028)], CREMA, 48, onda=lambda i: 1 if i % 4 < 2 else 0.93)
    caja(g, (0.008, 0.030, 0.006), (-0.292, 0.484, 0.460), CIRUELA, 0.0, Matrix.Rotation(-0.5, 4, "Z"))
    # Las seis franjas: del lente a la ranura, y por atras toda la espalda.
    caida = math.atan2(0.44, 0.61)
    for i in range(6):
        x = (i - 2.5) * 0.036
        caja(g, (0.0355, 0.062, 0.016), (x, 0.234, 0.528), FRANJAS[i], 0.003)
        caja(g, (0.0355, 0.012, 0.66), (x + 0.12, 0.684, -0.188), FRANJAS[i], 0.003, Matrix.Rotation(-caida, 4, "X"))
    # Atras: la puerta de la pelicula, el broche y el contador.
    prisma(g, rr(0, 0.145, 0.86, 0.205, 0.030, 5), -0.512, -0.490, oscuro(CIRUELA, 0.10), 0.007)
    caja(g, (0.12, 0.030, 0.022), (0, 0.225, -0.512), METAL, 0.006, r=0.012)
    atras = Matrix.Rotation(-pi / 2, 4, "X")
    torno(g, [(0, 0), (0.044, 0), (0.044, 0.008), (0.036, 0.012), (0.034, 0.004), (0, 0.004)], (0.32, 0.135, -0.508), METAL, 28, atras)
    torno(g, [(0, 0), (0.034, 0), (0.034, 0.003), (0, 0.003)], (0.32, 0.135, -0.511), CREMA, 24, atras)
    caja(g, (0.005, 0.022, 0.003), (0.326, 0.143, -0.5145), CORAL, 0.0, Matrix.Rotation(-0.5, 4, "Z"))
    # El ocular, con su goma.
    prisma(g, rr(-0.25, 0.79, 0.26, 0.24, 0.050, 6), -0.122, 0.17, CIRUELA, 0.016)
    prisma(g, rr(-0.25, 0.79, 0.236, 0.216, 0.044, 6), -0.148, -0.116, OSCURO, 0.009, [rr(-0.25, 0.79, 0.170, 0.150, 0.026, 5)])
    prisma(g, rr(-0.25, 0.79, 0.180, 0.160, 0.026, 5), -0.132, -0.120, (0.90, 0.95, 0.97), 0.0)
    # La correa, con sus dos argollas y el pasador de cuero.
    for z in (0.10, -0.16):
        torno(g, [(0, 0), (0.030, 0), (0.030, 0.010), (0.018, 0.016), (0.018, 0.026), (0, 0.028)], (0.480, 0.52 if z > 0 else 0.38, z), METAL, 18, Matrix.Rotation(-pi / 2, 4, "Z"))
    tubo(g, [(0.496, 0.52, 0.10), (0.60, 0.46, 0.12), (0.66, 0.02, 0.05), (0.60, -0.34, -0.02), (0.53, -0.02, -0.10), (0.496, 0.38, -0.16)], 0.021, (0.90, 0.46, 0.36), 8)
    torno(g, [(0, -0.030), (0.030, -0.030), (0.032, -0.024), (0.032, 0.024), (0.030, 0.030), (0, 0.030)], (0.640, 0.115, 0.062), CUERO, 16, Matrix.Rotation(0.12, 4, "Z"))

# ---------- el album: acostado, con el lomo en x = 0 y la hoja de 0.92 x 1.12 ----------
TELA, MADERA = (0.150, 0.133, 0.196), (0.70, 0.54, 0.36)
def album():
    piso = Matrix.Rotation(-pi / 2, 4, "X") # se dibuja de frente y se acuesta
    g = "album_tapa"; temblor[g] = 0.0030 # la bisagra en el origen; se abre hacia -X, con la cara de afuera abajo
    prisma(g, rr(-0.030, 0, 0.056, 1.20, 0.010, 3), 0.004, 0.024, TELA, 0.007, m=piso)
    prisma(g, rr(-0.485, 0, 0.960, 1.185, 0.010, 3), 0.009, 0.020, oscuro(TELA, 0.3), 0.0, m=piso) # la canaleta
    prisma(g, rr(-0.520, 0, 0.900, 1.20, 0.022, 5), 0.0, 0.028, TELA, 0.008, m=piso)
    prisma(g, rr(-0.500, 0, 0.900, 1.140, 0.010, 3), 0.0275, 0.0300, MADERA, 0.001, m=piso) # la guarda
    g = "album_lomo"; temblor[g] = 0.0030
    prisma(g, rr(-0.085, 0, 0.166, 1.20, 0.014, 4), 0.0, 0.026, TELA, 0.009, m=piso)
    for y in (-0.57, 0.57): prisma(g, rr(-0.085, y, 0.120, 0.022, 0.008, 3), 0.024, 0.034, (0.86, 0.40, 0.32), 0.004, m=piso) # la cabezada
    g = "album_taco"; temblor[g] = 0.0018 # las hojas que no se mueven, con lo que asoma entre medio
    corre = [0, 0.005, -0.004, 0.003, -0.007, 0.004, -0.002, 0.006, -0.005, 0.002, -0.003, 0]
    for i, c in enumerate(corre):
        prisma(g, rr(0.46 + c / 2, c * 0.6, 0.918 + c, 1.118, 0.012, 3), i * 0.0095, i * 0.0095 + 0.0080, claro(MADERA, 0.80 if i % 4 else 0.62), 0.0016, m=piso, seg=1)
    for i, (x, y, w, h, a, c) in enumerate([(0.90, 0.34, 0.09, 0.07, 0, FRANJAS[2]), (0.89, 0.05, 0.12, 0.16, 0.10, (0.96, 0.95, 0.92)), (0.90, -0.20, 0.08, 0.07, 0, FRANJAS[3]), (0.55, 0.545, 0.20, 0.08, -0.08, (0.62, 0.72, 0.86)), (0.25, 0.55, 0.07, 0.10, 0.06, FRANJAS[0]), (0.90, -0.40, 0.07, 0.12, -0.05, FRANJAS[5])]):
        prisma(g, rr(0, 0, w, h, 0.008, 2), 0, 0.0014, c, 0.0, m=piso @ Matrix.Translation((x, y, 0.0080 + 0.0095 * (1 + (i * 3) % 10))) @ Matrix.Rotation(a, 4, "Z"))

# ---------- pulso, mapa, horneado ----------
def temblar():
    for g, l in grupos.items():
        k = temblor[g]; corre = V((len(g) if g not in ("etiqueta", "cinta", "funda", "cubierta") else 3, 1.7, 0.3))
        for o in l:
            for v in o.data.vertices if k else []:
                for f, a in ((2.3, 1.0), (6.0, 0.35)): v.co += noise.noise_vector(v.co * f / (0.45 if g == "toca" else 1) + corre) * k * a
            o.data.update()

def juntar():
    for g, l in grupos.items():
        bpy.ops.object.select_all(action="DESELECT")
        for o in l: o.select_set(True)
        bpy.context.view_layer.objects.active = l[0]
        if len(l) > 1: bpy.ops.object.join()
        o = bpy.context.view_layer.objects.active; o.name = o.data.name = g; grupos[g] = [o]

def mapa():
    sc = bpy.context.scene
    todos = [o for g, l in grupos.items() if g not in ("etiqueta", "cubierta") for o in l]
    for g in ("etiqueta", "cubierta"): # el papel usa el dibujo entero, de frente (y espejado atras)
        for o in grupos[g]:
            uv = o.data.uv_layers.new(name="UV"); alto = 1.0 if g == "cubierta" else 0.6375
            for p in o.data.polygons:
                for i in p.loop_indices:
                    c = o.data.vertices[o.data.loops[i].vertex_index].co
                    s = -1 if g == "cubierta" and c.z < 0 else 1
                    e = 1 / 0.985 if g == "cubierta" else 1
                    uv.data[i].uv = (0.5 + c.x * s * e, 0.5 + c.y * e / alto)
    bpy.ops.object.select_all(action="DESELECT")
    for o in todos: o.data.uv_layers.new(name="UV"); o.select_set(True)
    bpy.context.view_layer.objects.active = todos[0]
    bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=0.0)
    bpy.ops.uv.select_all(action="SELECT"); bpy.ops.uv.average_islands_scale()
    bpy.ops.uv.pack_islands(margin=0.0015, margin_method="FRACTION", rotate=True, shape_method="AABB")
    bpy.ops.object.mode_set(mode="OBJECT")
    im = bpy.data.images.new("mascara", LADO, LADO, alpha=False, float_buffer=False); im.colorspace_settings.name = "Non-Color"
    im.generated_color = (1, 0, 1, 1)
    m = bpy.data.materials.new("horno"); m.use_nodes = True; n = m.node_tree.nodes; n.clear(); k = m.node_tree.links
    sal, em, cc, ti = n.new("ShaderNodeOutputMaterial"), n.new("ShaderNodeEmission"), n.new("ShaderNodeCombineColor"), n.new("ShaderNodeTexImage")
    ti.image = im; n.active = ti
    for i, d in ((0, 0.16), (2, 0.016)):
        a = n.new("ShaderNodeAmbientOcclusion"); a.samples = 16; a.inputs["Distance"].default_value = d
        k.new(a.outputs["AO"], cc.inputs[i])
    at, no = n.new("ShaderNodeAttribute"), n.new("ShaderNodeMath"); at.attribute_name = "canto"; no.operation = "SUBTRACT"; no.inputs[0].default_value = 1
    k.new(at.outputs["Fac"], no.inputs[1]); k.new(no.outputs[0], cc.inputs[1])
    k.new(cc.outputs[0], em.inputs[0]); k.new(em.outputs[0], sal.inputs[0])
    for l in grupos.values():
        for o in l: o.data.materials.clear(); o.data.materials.append(m)
    sc.render.engine = "CYCLES"; sc.cycles.samples = 12; sc.cycles.use_denoising = False; sc.cycles.device = "CPU"
    sc.render.threads_mode = "FIXED"; sc.render.threads = max(2, (os.cpu_count() or 4) - 2)
    sc.render.bake.use_clear = False; sc.render.bake.margin = 5
    for g in grupos:
        if g in ("etiqueta", "cubierta"): continue
        ve = {g, "etiqueta"} if g == "cinta" else {g}
        for h, l in grupos.items():
            for o in l: o.hide_render = h not in ve
        bpy.ops.object.select_all(action="DESELECT")
        for o in grupos[g]: o.select_set(True)
        bpy.context.view_layer.objects.active = grupos[g][0]
        bpy.ops.object.bake(type="EMIT", use_clear=False, margin=5)
    im.filepath_raw = os.path.join(AQUI, "mascara.png"); im.file_format = "PNG"; im.save()

def guardar():
    bpy.ops.object.select_all(action="DESELECT")
    for g, (o,) in grupos.items():
        o.data.materials.clear(); o.hide_render = False
        print("PIEZA %-9s %6d triangulos  %s" % (g, sum(len(p.vertices) - 2 for p in o.data.polygons), [round(x, 3) for x in o.dimensions]))
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=os.path.join(AQUI, "cosas.glb"), export_format="GLB", use_selection=True, export_yup=False, export_materials="NONE", export_vertex_color="ACTIVE", export_all_vertex_colors=False, export_active_vertex_color_when_no_material=True, export_animations=False, export_apply=False)

if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    for f in (casete, walkman, disco, tocadiscos, camara, album): f()
    temblar(); juntar()
    import time; t = time.time()
    mapa(); print("mapa y horno: %.0f s" % (time.time() - t)); guardar()
    print("LISTO")
