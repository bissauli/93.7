"""Las cosas del valle modeladas en Blender: el bote, el gato, los faroles, la manta, las tazas y el papelito.
Uso: blender -b --factory-startup -P luna/objetos.py   (deja luna/modelos/valle.glb y mascara_valle.png)
Usa las herramientas y el horno de modelos.py. Cada cosa va a la escala que le conviene al horno; valle.gd la lleva a la suya."""
import bpy, bmesh, math, os, sys, time
from math import pi, sin, cos, tau, exp, floor
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); sys.dont_write_bytecode = True
import modelos as M
from modelos import V, Matrix, noise, pieza, prisma, caja, torno, tubo, rr, claro, oscuro, TENIDO
from mathutils import Euler

M.SALE = ("valle.glb", "mascara_valle.png")
LILA, CIRUELA, DURAZNO = (0.74, 0.64, 0.87), (0.40, 0.27, 0.46), (0.99, 0.74, 0.60)
MANDARINA, CREMA, MADERA = (0.99, 0.66, 0.36), (0.985, 0.94, 0.87), (0.86, 0.79, 0.84)

def mezcla(a, b, k): k = min(max(k, 0), 1); return tuple(x + (y - x) * k for x, y in zip(a, b))
def ss(a, b, x): x = min(max((x - a) / (b - a), 0), 1); return x * x * (3 - 2 * x)
def ruido(p, f, s=0.0): return noise.noise(V(p) * f + V((s, s * 1.7, -s)))

def malla(grupo, filas, color, cierra=False, m=None, pinta=None):
    """Una tela o una cascara: filas de puntos."""
    bm = bmesh.new(); f = [[bm.verts.new(p) for p in fila] for fila in filas]
    for a, b in zip(f, f[1:]):
        for i in range(len(a) - (0 if cierra else 1)): bm.faces.new((a[i], a[(i + 1) % len(a)], b[(i + 1) % len(a)], b[i]))
    return pieza(grupo, bm, color, 0, 0, m, 2, pinta)

def cuerda(grupo, puntos, radios, color, n=8, pasos=5):
    """Tubo de ancho variable que pasa por los puntos."""
    p, r = [], []
    P = [V(x) for x in puntos]
    for i in range(len(P) - 1):
        a, b, c, d = P[max(i - 1, 0)], P[i], P[i + 1], P[min(i + 2, len(P) - 1)]
        for k in range(pasos):
            t = k / pasos
            p.append(0.5 * ((2 * b) + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3)); r.append(radios[i] + (radios[i + 1] - radios[i]) * t)
    p.append(P[-1]); r.append(radios[-1]); lado = None; filas = []
    for i, q in enumerate(p):
        va = (p[min(i + 1, len(p) - 1)] - p[max(i - 1, 0)]).normalized()
        if lado is None: lado = va.cross(V((1, 0, 0)) if abs(va.x) < 0.8 else V((0, 1, 0)))
        lado = (lado - va * lado.dot(va)).normalized(); otro = va.cross(lado)
        filas.append([q + (lado * cos(tau * k / n) + otro * sin(tau * k / n)) * r[i] for k in range(n)])
    filas = [[p[0]] * n] + filas + [[p[-1]] * n]
    bm = bmesh.new(); f = [[bm.verts.new(x) for x in l] for l in filas]
    for a, b in zip(f, f[1:]):
        for i in range(n): bm.faces.new((a[i], a[(i + 1) % n], b[(i + 1) % n], b[i]))
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-6)
    return pieza(grupo, bm, color)

# ---------- el bote: 1 = un metro y medio de largo por lado ----------
def bote():
    g = "bote"; M.temblor[g] = 0.006
    N, K = 30, 14
    ancho = lambda u: 0.60 * (max(1 - abs(2 * u - 0.94) ** 2.5, 0) if u < 0.47 else max(1 - abs((u - 0.47) / 0.53) ** 2.2 * 0.62, 0)) + 0.012
    borde = lambda u: 0.36 + 0.26 * abs(2 * u - 1.06) ** 2.3 + (0.07 * (1 - u / 0.2) ** 2 if u < 0.2 else 0)
    quilla = lambda u: -0.17 + 0.34 * max(1 - u / 0.22, 0) ** 2.0 + 0.10 * max((u - 0.8) / 0.2, 0) ** 2
    def corte(u, adentro):
        w, b, q = ancho(u) - adentro, borde(u), quilla(u) + adentro; r = []
        w = max(w, 0.004); z = (u - 0.5) * 3.0
        z += adentro * (1 if u < 0.06 else -1 if u > 0.97 else 0)
        for j in range(K + 1):
            a = pi * j / K; c, s = -cos(a), sin(a)
            tabla = 0.010 * (1 - abs(((j * 3 / K) % 1) * 2 - 1)) if not adentro else 0 # tingladillo: tres tablas por lado
            r.append(V((math.copysign(abs(c) ** 0.72, c) * (w + tabla), b - (b - q) * s ** 0.62, z)))
        return r
    us = [i / N for i in range(N + 1)]
    fuera, dentro = [corte(u, 0) for u in us], [corte(u, 0.045) for u in us]
    def tablas(p):
        franja = 0.5 + 0.5 * sin(p.y * 46); c = mezcla((0.80, 0.72, 0.90), (0.93, 0.88, 0.95), 0.5 + 0.8 * ruido(p, 2.1))
        c = mezcla(c, (0.52, 0.62, 0.80), ss(0.10, -0.04, p.y)); return mezcla(c, CIRUELA, 0.18 * franja) # la linea del agua
    malla(g, fuera, LILA, pinta=tablas)
    malla(g, [list(reversed(f)) for f in dentro], CREMA, pinta=lambda p: mezcla((0.95, 0.89, 0.90), (0.80, 0.70, 0.82), 0.35 + ruido(p, 2.7)))
    malla(g, [fuera[-1], [V((0, borde(1) - 0.01, 1.5))] * (K + 1)], LILA, pinta=tablas) # la popa
    malla(g, [dentro[-1], [V((0, borde(1) - 0.01, 1.44))] * (K + 1)], CREMA)
    for j in (0, K): # la regala entera, de proa a popa
        cuerda(g, [(f[j] + d[j]) / 2 + V((0, 0.012, 0)) for f, d in list(zip(fuera, dentro))[::3]], [0.030] + [0.036] * 9 + [0.034], (0.56, 0.42, 0.72), 8, 3)
    cuerda(g, [fuera[-1][0] + V((0, .012, 0)), V((0, borde(1) + 0.035, 1.5)), fuera[-1][K] + V((0, .012, 0))], [0.036] * 3, (0.56, 0.42, 0.72))
    cuerda(g, [V((0, borde(0) + 0.10, -1.52)), V((0, 0.42, -1.52)), V((0, 0.18, -1.44)), V((0, 0.0, -1.25))], [0.034, 0.040, 0.034, 0.02], (0.56, 0.42, 0.72)) # la roda
    # El piso de tablas, mas alto que el rio: por aca entraba el agua.
    for k in range(-3, 4):
        x = k * 0.125; largo = [u for u in us if ancho(u) * abs(sin(1.15)) ** .72 - 0.10 > abs(x) + 0.05]
        a, b = (largo[0] - 0.5) * 3 + 0.04 * abs(k), (largo[-1] - 0.5) * 3 - 0.05
        caja(g, (0.116, 0.026, b - a), (x, 0.115 + 0.004 * (k % 2), (a + b) / 2), mezcla((0.88, 0.80, 0.84), (0.78, 0.66, 0.78), 0.5 + 0.5 * sin(k * 2.3)), 0.006, paso=0.22)
    for u in (0.24, 0.42, 0.60, 0.78, 0.92): # cuadernas
        i = round(u * N); cuerda(g, [d * 0.985 + V((0, 0, d.z * 0.015)) for d in dentro[i][1:-1:2]], [0.017] * len(dentro[i][1:-1:2]), (0.70, 0.56, 0.74), 6, 2)
    for z, c in ((-0.62, DURAZNO), (0.18, (0.80, 0.70, 0.86)), (0.98, (0.80, 0.70, 0.86))): # bancos
        w = 2 * ancho(z / 3 + 0.5) - 0.07; caja(g, (w, 0.042, 0.25), (0, 0.285, z), mezcla(c, CREMA, 0.12), 0.012, paso=0.12)
        for x in (-w * 0.3, w * 0.3): caja(g, (0.05, 0.16, 0.10), (x, 0.19, z), (0.66, 0.54, 0.72), 0.008)
    for l in (-1, 1): # los remos descansan a lo largo, uno en cada banda
        m = Matrix.Translation((l * 0.27, 0.345, 0.10)) @ Euler((0.035, l * 0.07, 0)).to_matrix().to_4x4()
        for o in (cuerda(g, [m @ V((0, 0, -1.12)), m @ V((0, 0, 0)), m @ V((0, 0, 0.98))], [0.020, 0.024, 0.021], (0.90, 0.76, 0.72), 8, 6),): pass
        prisma(g, [(-0.02, 0), (0.02, 0), (0.075, -0.13), (0.085, -0.36), (0.045, -0.42), (-0.045, -0.42), (-0.085, -0.36), (-0.075, -0.13)], -0.010, 0.010, (0.98, 0.70, 0.55), 0.006, m=m @ Matrix.Translation((0, 0, -0.70)) @ Matrix.Rotation(pi / 2, 4, "X"))
        cuerda(g, [m @ V((0.0, 0, 0.80)), m @ V((0, 0, 0.98))], [0.029, 0.027], CIRUELA, 8, 2)
        tolete = V((l * (ancho(0.52) - 0.015), borde(0.52), 0.06)); torno(g, [(0, 0), (0.030, 0), (0.026, 0.07), (0, 0.075)], tolete, (0.95, 0.78, 0.44), 10)
    # Una soga enrollada en la proa.
    cuerda(g, [V((0.13 * (1 - i * 0.008) * cos(i * 0.62), 0.145 + 0.0036 * i, -0.98 + 0.13 * (1 - i * .008) * sin(i * 0.62))) for i in range(34)] + [V((0.05, 0.36, -1.22)), V((0.0, 0.60, -1.46))], [0.015] * 36, (0.96, 0.86, 0.66), 6, 2)

# ---------- el gato: 3 veces su tamano ----------
PELO, RAYA = (0.985, 0.70, 0.42), (0.70, 0.36, 0.40)
def gato():
    g = "gato"; M.temblor[g] = 0.004
    E = 3.0; bm = bmesh.new()
    def bola(p, r, giro=(0, 0, 0)):
        bmesh.ops.create_uvsphere(bm, u_segments=26, v_segments=16, radius=1, matrix=Matrix.Translation(V(p) * E) @ Euler(giro).to_matrix().to_4x4() @ Matrix.Diagonal((*(V(r) * E), 1)))
    bola((-0.015, 0.082, -0.03), (0.178, 0.092, 0.125)); bola((-0.105, 0.080, 0.035), (0.088, 0.082, 0.082)); bola((0.095, 0.072, 0.02), (0.085, 0.072, 0.080))
    C = V((0.105, 0.112, 0.108)) # la cabeza, apoyada en las patas
    bola(C, (0.084, 0.066, 0.068), (0.12, 0.25, -0.05)); bola(C + V((-0.028, -0.020, 0.040)), (0.040, 0.030, 0.034)); bola(C + V((0.040, -0.020, 0.032)), (0.040, 0.030, 0.034))
    bola((0.050, 0.030, 0.150), (0.034, 0.024, 0.056), (0, -0.3, 0)); bola((0.150, 0.030, 0.140), (0.034, 0.024, 0.056), (0, 0.45, 0)); bola((-0.060, 0.026, 0.105), (0.070, 0.026, 0.034), (0, 0.2, 0))
    giro = Euler((0.12, 0.25, -0.05)).to_matrix()
    for l in (-1, 1): # orejas grandes, un poco caidas; una mordida
        base = C + giro @ V((l * 0.047, 0.050, -0.006)); punta = base + giro @ V((l * 0.030, 0.066, 0.004))
        vs = []
        for k in range(8):
            t = k / 7; vs.append((base.lerp(punta, t), 0.034 * (1 - t) ** 0.75 + 0.007))
        for p, r in vs: bola(p, (r, r * 0.8, r * 0.42), (0.12, 0.25 + l * 0.35, -l * 0.42))
    me = bpy.data.meshes.new("g"); bm.to_mesh(me); bm.free(); o = bpy.data.objects.new("g", me); bpy.context.scene.collection.objects.link(o)
    r = o.modifiers.new("r", "REMESH"); r.mode = "VOXEL"; r.voxel_size = 0.0125
    s = o.modifiers.new("s", "SMOOTH"); s.factor = 0.5; s.iterations = 5
    d = o.modifiers.new("d", "DECIMATE"); d.ratio = 0.42
    me2 = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); bpy.data.objects.remove(o)
    inv = giro.inverted()
    def pelo(p):
        q = p / E; c = mezcla(PELO, (1.0, 0.80, 0.56), 0.5 + 0.9 * ruido(q, 9)); h = inv @ (q - C)
        cabeza = h.length < 0.125 and h.z > -0.075 and q.y > 0.055
        t = ruido(q, 22) * 0.012
        if cabeza:
            for x in (-0.020, 0.0, 0.020): c = mezcla(c, RAYA, 0.85 * ss(0.0062, 0.0025, abs(h.x - x + t * 0.3)) * ss(0.026, 0.036, h.y) * ss(0.075, 0.06, h.y) * ss(-0.03, 0.0, h.z)) # la M de la frente
            for y in (-0.004, 0.014): c = mezcla(c, RAYA, 0.8 * ss(0.006, 0.002, abs(h.y - y - (abs(h.x) - 0.06) * 0.4)) * ss(0.050, 0.062, abs(h.x)))
            c = mezcla(c, CREMA, ss(0.046, 0.030, math.hypot(h.x, (h.y + 0.030) * 1.15)) * ss(0.02, 0.045, h.z))
            c = mezcla(c, (0.97, 0.62, 0.62), 0.75 * ss(0.066, 0.078, h.y) * ss(0.026, 0.012, abs(abs(h.x) - 0.058)) * ss(0.001, 0.008, h.z)) # adentro de las orejas
        else:
            arco = q.x * 1.0 + 0.35 * abs(q.z + 0.02) + t
            c = mezcla(c, RAYA, 0.88 * ss(0.10, 0.55, sin(arco * 104)) * ss(0.080, 0.125, q.y) * ss(0.16, 0.12, abs(q.x + 0.01)))
            e = q - V((-0.112, 0.080, 0.112)); a = math.atan2(e.y, e.x); r_ = math.hypot(e.x, e.y) # el rulo del planeta, en el anca
            if q.z > 0.055 and r_ < 0.064: c = mezcla(c, RAYA, 0.9 * ss(0.30, 0.70, cos((r_ / 0.0185) * pi - a)) * ss(0.064, 0.054, r_))
            c = mezcla(c, CREMA, ss(0.050, 0.030, q.y) * ss(0.02, 0.07, q.z)) # medias
        return c
    b2 = bmesh.new(); b2.from_mesh(me2); pieza(g, b2, PELO, pinta=pelo)
    # La cola da la vuelta y termina en un rulo, como los del rio.
    cola = [(-0.165, 0.055, -0.03), (-0.205, 0.036, 0.055), (-0.165, 0.032, 0.150), (-0.075, 0.032, 0.196), (-0.005, 0.040, 0.215), (0.040, 0.064, 0.222)]
    for i in range(1, 13): a = -0.9 + i * 0.52; r_ = 0.046 * (1 - i / 16.5); cola.append((0.022 + r_ * cos(a), 0.107 + r_ * sin(a), 0.222 + 0.0015 * i))
    n = len(cola); o = cuerda(g, [V(p) * E for p in cola], [E * x for x in [0.034, 0.033, 0.031, 0.028, 0.025, 0.022]] + [E * (0.0195 - 0.0085 * i / 11) for i in range(12)], PELO, 10, 5)
    at = o.data.color_attributes["Color"]; P = [V(p) * E for p in cola]
    for v in o.data.vertices:
        i = min(range(n), key=lambda k: (P[k] - v.co).length); f = i + (v.co - P[i]).dot((P[min(i + 1, n - 1)] - P[max(i - 1, 0)]).normalized()) / E / 0.05
        c = mezcla(PELO, RAYA, 0.88 * ss(0.15, 0.6, sin(f * 3.6))); at.data[v.index].color = (*mezcla(c, CREMA, ss(n - 5, n - 3, i)), 1)
    en = lambda x, y, z: (C + giro @ V((x, y, z))) * E
    for l in (-1, 1):
        cuerda(g, [en(l * 0.016, 0.006, 0.0665), en(l * 0.030, -0.003, 0.0655), en(l * 0.044, -0.002, 0.0600), en(l * 0.054, 0.009, 0.0510)], [0.004, 0.0085, 0.0085, 0.004], (0.20, 0.13, 0.24), 6, 4) # ojos cerrados, contentos
        cuerda(g, [en(0, -0.0235, 0.0815), en(l * 0.009, -0.0300, 0.0790), en(l * 0.018, -0.0255, 0.0755)], [0.004, 0.0055, 0.003], (0.30, 0.16, 0.24), 6, 4)
        for k in range(3): cuerda(g, [en(l * 0.040, -0.018 - k * 0.006, 0.066), en(l * 0.072, -0.012 - k * 0.012, 0.070), en(l * 0.104, -0.014 - k * 0.018, 0.058)], [0.0035, 0.0030, 0.0012], (0.99, 0.96, 0.92), 5, 3)
    torno(g, [(0, 0), (0.020, 0.004), (0.024, 0.014), (0.012, 0.024), (0, 0.026)], (0, 0, 0), (0.93, 0.47, 0.47), 10, Matrix.Translation(en(0, -0.017, 0.0745)) @ Matrix.Rotation(pi / 2, 4, "X"))
    # Una flor del manzano que le cayo encima.
    f = Matrix.Translation(en(-0.024, 0.066, 0.022)) @ giro.to_4x4() @ Euler((0.55, 0.0, 0.25)).to_matrix().to_4x4()
    for k in range(5):
        a = k * tau / 5; m = f @ Matrix.Rotation(a, 4, "Y") @ Matrix.Translation((0.036, 0.006, 0)) @ Matrix.Rotation(0.30, 4, "Z")
        prisma(g, [(0.040 * cos(t * tau / 12) * (1 + 0.1 * cos(t * tau / 12)), 0.029 * sin(t * tau / 12)) for t in range(12)], -0.0035, 0.0035, mezcla((0.99, 0.84, 0.88), (0.95, 0.62, 0.72), 0.25 * (k % 3)), 0.002, m=m @ Matrix.Rotation(-pi / 2, 4, "X"), seg=1)
    torno(g, [(0, 0), (0.015, 0.004), (0.012, 0.016), (0, 0.020)], (0, 0, 0), (0.98, 0.80, 0.36), 9, f @ Matrix.Translation((0, 0.004, 0)))

# ---------- los faroles de papel: 2 veces su tamano ----------
def faroles():
    for g, n, costillas, alto, color in (("farol", 40, 9, 0.34, None), ("farolito", 18, 5, 0.34, TENIDO)):
        M.temblor[g] = 0.006 if g == "farol" else 0.003
        perfil = []
        for i in range(costillas * 4 + 1):
            t = i / (costillas * 4); perfil.append((0.10 + 0.165 * sin(pi * t) ** 0.62 - 0.012 * abs(sin(pi * t * costillas)) ** 0.5 + 0.012, alto * (t * 2 - 1) * 0.86))
        def papel(p, a=alto):
            c = mezcla((1.0, 0.70, 0.42), (1.0, 0.93, 0.76), ss(-a, a * 0.55, p.y)); c = mezcla(c, (0.99, 0.80, 0.72), 0.5 + ruido(p, 4.0))
            ang = math.atan2(p.z, p.x)
            for k in range(3): # tres rulos pintados a mano
                e = ((ang - k * tau / 3 + pi) % tau - pi) * 0.24; q = math.hypot(e, p.y); r = 0.13
                if q < r: c = mezcla(c, (0.80, 0.40, 0.44), 0.8 * ss(0.35, 0.8, cos(q / 0.042 * pi - math.atan2(p.y, e))) * ss(r, r * 0.8, q))
            return c
        torno(g, perfil, (0, 0, 0), color or CREMA, n, onda=lambda i: 1 + 0.018 * sin(i * tau / n * 3 + 1), pinta=papel if g == "farol" else None)
        for y, r in ((alto * 0.86, 0.118), (-alto * 0.86, 0.118)): torno(g, [(0, -0.018), (r, -0.018), (r * 1.06, 0), (r, 0.018), (0, 0.018)], (0, y, 0), CIRUELA, max(n // 2, 10))
        if g == "farol":
            for k in range(1, 9): y = alto * 0.86 * (k / 4.5 - 1); r = 0.10 + 0.165 * sin(pi * k / 9) ** 0.62 + 0.014; cuerda(g, [V((r * cos(i * tau / 24), y + 0.004 * sin(i + k), r * sin(i * tau / 24))) for i in range(25)], [0.0042] * 25, (0.72, 0.44, 0.40), 5, 1)
            cuerda(g, [(0, alto * 0.86, 0), (0.012, 0.36, 0), (0, 0.42, 0)], [0.009] * 3, CIRUELA, 6)
            cuerda(g, [(0, -0.30, 0), (0.006, -0.40, 0)], [0.008, 0.008], (0.86, 0.40, 0.40), 6)
            torno(g, [(0, 0.02), (0.022, 0.012), (0.024, -0.012), (0, -0.02)], (0.006, -0.40, 0), (0.98, 0.78, 0.40), 10)
            for k in range(7): a = k * tau / 7; cuerda(g, [(0.006 + 0.010 * cos(a), -0.415, 0.010 * sin(a)), (0.006 + 0.022 * cos(a), -0.50, 0.022 * sin(a)), (0.006 + 0.028 * cos(a), -0.57 - 0.02 * sin(k * 3), 0.028 * sin(a))], [0.008, 0.007, 0.003], (0.90, 0.46, 0.42), 5, 3)

# ---------- la manta: un tercio ----------
def manta():
    g = "manta"; M.temblor[g] = 0.0
    W, H, E = 2.9, 2.2, 0.36; NX, NZ = 116, 88
    F = [(0.95, 0.60, 0.52), (0.70, 0.62, 0.86), (0.98, 0.78, 0.44), (0.56, 0.76, 0.74)]
    def alto(x, z):
        b = 0.030 * max(ruido((x * 1.0, 0, z * 1.0), 1.5, 3), -0.1) + 0.026 * max(sin(x * 2.1 + z * 3.4 + 2.2 * ruido((x, 0, z), 0.9)), 0) ** 7 # arrugas largas
        for sx, sz, k in ((1, -1, 0.15), (-1, -1, 0.07)): # puntas que levanto el viento
            d = math.hypot(x - sx * W / 2, z - sz * H / 2); b += k * max(1 - d / 0.46, 0) ** 1.8
        return max(b, 0) + 0.008
    def punto(x, z):
        x2, z2 = x + 0.045 * sin(z * 2.6 + 0.7) + 0.02 * sin(z * 7), z + 0.040 * sin(x * 2.2) + 0.015 * sin(x * 6.0 + 1)
        d = math.hypot(x - W / 2, z + H / 2); k = max(1 - d / 0.46, 0) ** 1.8 * 0.13
        return V((x2 - k, alto(x, z), z2 + k)) * E
    filas = [[punto((i / NX - 0.5) * W, (j / NZ - 0.5) * H) for i in range(NX + 1)] for j in range(NZ + 1)]
    o = malla(g, filas, CREMA); at = o.data.color_attributes["Color"]
    for j in range(NZ + 1):
        for i in range(NX + 1):
            x, z = (i / NX - 0.5) * W, (j / NZ - 0.5) * H; t = ruido((x, 0, z), 5) * 0.035; c = mezcla(CREMA, (0.99, 0.87, 0.78), 0.45 + 0.8 * ruido((x, 0, z), 1.6))
            for k, (cx, an) in enumerate(((-1.16, .085), (-0.98, .025), (-0.58, .085), (-0.40, .025), (0, .085), (0.18, .025), (0.58, .085), (0.76, .025), (1.16, .085))):
                c = mezcla(c, F[(k // 2) % 4], (0.88 + 0.5 * ruido((x, k, z), 4)) * ss(an + .014, an - .012, abs(x - cx + t)))
            for k, cz in enumerate((-0.92, -0.80, 0.80, 0.92)): c = mezcla(c, mezcla(c, CIRUELA, 0.42), ss(.030, .010, abs(z - cz + t)))
            at.data[j * (NX + 1) + i].color = (*c, 1)
    borde = [punto((i / 58 - 0.5) * W, s * H / 2) for s in (-1, 1) for i in range(59)]
    for i, p in enumerate(borde): # flecos
        s = -1 if i < 59 else 1; cuerda(g, [p, p + V((0.006 * sin(i * 2.1), -0.002, s * 0.018)), p + V((0.014 * sin(i * 3.7), -p.y * 0.4, s * (0.034 + 0.006 * sin(i))))], [0.0042, 0.0036, 0.0018], mezcla(CREMA, F[i % 4], 0.35), 4, 2)

def almohadon():
    g = "almohadon"; M.temblor[g] = 0.006
    N = 34
    def cara(s):
        r = []
        for j in range(N + 1):
            fila = []
            for i in range(N + 1):
                u, v = i / N * 2 - 1, j / N * 2 - 1; e = (1 - u ** 4) * (1 - v ** 4)
                h = 0.17 * max(e, 0) ** 0.42 * (1 + 0.10 * ruido((u, s, v), 1.7)); h -= 0.075 * exp(-(u * u + v * v) / 0.022) if s > 0 else 0
                for k in range(8): a = k * tau / 8 + 0.2; d = abs(-sin(a) * u + cos(a) * v); l = cos(a) * u + sin(a) * v; h -= 0.018 * ss(0.05, 0.0, d) * (ss(0.0, 0.05, l) * ss(0.55, 0.1, l))
                k = 1 - 0.07 * (1 - abs(u) ** 3) * abs(v) ** 6; q = 1 - 0.07 * (1 - abs(v) ** 3) * abs(u) ** 6 # las orejas de las puntas
                fila.append(V((u * 0.44 * q, s * h, v * 0.39 * k)))
            r.append(fila)
        return r if s > 0 else [list(reversed(f)) for f in r]
    def tela(p):
        t = ruido(p, 6) * 0.014; k = max(ss(0.034, 0.020, abs(abs(p.z) - 0.21 + t)), ss(0.014, 0.006, abs(abs(p.z) - 0.27 + t)))
        return TENIDO if k < 0.5 else (0.985, 0.94, 0.88, 1)
    for s in (1, -1): malla(g, cara(s), TENIDO, pinta=tela)
    a = cara(1); vuelta = a[0][::3] + [f[-1] for f in a[::3]][1:] + a[-1][::-3][1:] + [f[0] for f in a[::-3]][1:]
    cuerda(g, vuelta, [0.013] * len(vuelta), (0.985, 0.94, 0.88), 6, 2)
    torno(g, [(0, 0), (0.034, 0.002), (0.030, 0.018), (0, 0.022)], (0, 0.092, 0), (0.98, 0.80, 0.46), 12)

# ---------- las tazas: 6 veces ----------
def taza():
    g = "taza"; M.temblor[g] = 0.010
    n = 36; onda = lambda i: 1 + 0.012 * sin(i * tau / n * 2 + 0.6) + 0.008 * sin(i * tau / n * 5)
    perfil = [(0, 0), (0.19, 0), (0.215, 0.025), (0.225, 0.05), (0.27, 0.14), (0.305, 0.27), (0.312, 0.40), (0.308, 0.50), (0.318, 0.575), (0.312, 0.598), (0.290, 0.600), (0.278, 0.575), (0.272, 0.50)]
    def barro(p): # el esmalte chorreado sobre el barro crudo
        a = math.atan2(p.z, p.x); y = 0.17 + 0.055 * sin(a * 3 + 1) + 0.045 * sin(a * 7) + 0.02 * sin(a * 13)
        if abs(p.y - y) < 0.022: return (0.985, 0.95, 0.90, 1)
        if p.y < y: return (*mezcla((0.90, 0.72, 0.62), (0.80, 0.58, 0.52), 0.5 + ruido(p, 6)), 1)
        return TENIDO
    fino = [perfil[0]]
    for a, b in zip(perfil, perfil[1:]):
        k = max(int(math.dist(a, b) / 0.022), 1); fino += [(a[0] + (b[0] - a[0]) * i / k, a[1] + (b[1] - a[1]) * i / k) for i in range(1, k + 1)]
    torno(g, fino, (0, 0, 0), TENIDO, n, onda=onda, pinta=barro)
    def cafe(p):
        r, a = math.hypot(p.x, p.z), math.atan2(p.z, p.x); c = mezcla((0.44, 0.25, 0.22), (0.62, 0.38, 0.28), 0.5 + ruido(p, 7))
        c = mezcla(c, (0.99, 0.90, 0.78), 0.92 * ss(0.25, 0.75, cos(r / 0.070 * pi - a)) * ss(0.21, 0.15, r)); return mezcla(c, (0.84, 0.60, 0.42), ss(0.245, 0.268, r)) # la espuma, en rulo
    torno(g, [(0.276 * i / 14, 0.512 + (0.006 if i == 14 else 0)) for i in range(15)], (0, 0, 0), CREMA, n, onda=onda, pinta=cafe)
    cuerda(g, [(0.295, 0.475, 0), (0.40, 0.505, 0.01), (0.485, 0.43, 0.012), (0.475, 0.30, 0.008), (0.385, 0.215, 0), (0.285, 0.215, 0)], [0.050, 0.040, 0.037, 0.036, 0.038, 0.046], TENIDO, 10, 5)

# ---------- el papelito: 3 veces ----------
def papelito():
    g = "papelito"; M.temblor[g] = 0.0
    W, H, NX, NY = 1.08, 0.72, 44, 30
    def cara(z0):
        r = []
        for j in range(NY + 1):
            f = []
            for i in range(NX + 1):
                u, v = i / NX - 0.5, j / NY - 0.5
                x = u * W + 0.010 * ruido((v * 9, 1, 0), 2.0) * abs(2 * u) ** 8; y = v * H + (0.030 * (ruido((u * 14, 5, 0), 1.6) + 0.5 * ruido((u * 40, 2, 0), 1.0)) if j == 0 else 0) # abajo esta arrancado
                e1, e2 = max(u - v - 0.52, 0), max(-u - v - 0.72, 0); z = 0.62 * e1 ** 1.5 + 0.60 * e2 ** 1.5 + 0.014 * ruido((u, v, 0), 3.0) + 0.012 * exp(-((u - 0.06) / 0.012) ** 2) # puntas levantadas y un doblez
                f.append(V((x - e1 * 0.35 + e2 * 0.25, y + (e1 + e2) * 0.30, z + z0)))
            r.append(f)
        return r
    def hoja(p):
        c = mezcla((0.99, 0.91, 0.58), (0.985, 0.83, 0.42), 0.45 + 0.9 * ruido(p, 2.2)); b = max(abs(p.x) / (W / 2), abs(p.y) / (H / 2))
        c = mezcla(c, (0.90, 0.64, 0.30), 0.55 * ss(0.86, 1.0, b)); d = math.hypot(p.x + 0.34, p.y + 0.18)
        c = mezcla(c, (0.82, 0.56, 0.34), 0.5 * ss(0.018, 0.006, abs(d - 0.115 + 0.012 * ruido(p, 9)))) # donde alguien apoyo una taza
        return mezcla(c, CREMA, 0.8 * ss(-H / 2 + 0.030, -H / 2 + 0.004, p.y))
    a, b = cara(0), cara(-0.008); bm = bmesh.new(); va, vb = ([[bm.verts.new(p) for p in f] for f in c] for c in (a, b))
    for j in range(NY):
        for i in range(NX):
            bm.faces.new((va[j][i], va[j][i + 1], va[j + 1][i + 1], va[j + 1][i])); bm.faces.new((vb[j][i], vb[j + 1][i], vb[j + 1][i + 1], vb[j][i + 1]))
    vuelta = lambda v: v[0][:-1] + [f[-1] for f in v[:-1]] + v[-1][:0:-1] + [f[0] for f in v[:0:-1]]
    p, q = vuelta(va), vuelta(vb)
    for i in range(len(p)): k = (i + 1) % len(p); bm.faces.new((p[k], p[i], q[i], q[k]))
    pieza(g, bm, CREMA, pinta=hoja)
    for x, a, c in ((-0.40, 0.55, (0.72, 0.64, 0.86)), (0.39, -0.62, (0.97, 0.66, 0.56))): # cinta de papel
        borde = [(-0.15 + 0.012 * (k % 2), -0.052 + 0.104 * k / 6) for k in range(7)]; borde = [(-x_, y_) for x_, y_ in borde] + borde[::-1]
        prisma(g, borde, 0.0, 0.006, mezcla(c, CREMA, 0.35), 0.0, paso=0.05, m=Matrix.Translation((x, 0.325, 0.016)) @ Matrix.Rotation(a, 4, "Z"))

def mandarina():
    g = "mandarina"; M.temblor[g] = 0.010
    torno(g, [(0, -0.155)] + [(0.20 * sin(pi * i / 20) ** 0.86, -0.165 * cos(pi * i / 20) - 0.020 * exp(-((20 - i) / 2.2) ** 2)) for i in range(1, 20)] + [(0, 0.142)], (0, 0, 0), MANDARINA, 30, onda=lambda i: 1 + 0.018 * cos(i * tau / 30 * 9),
        pinta=lambda p: mezcla((1.0, 0.56, 0.16), (1.0, 0.72, 0.30), 0.45 + 1.1 * ruido(p, 8) + 0.6 * p.y))
    cuerda(g, [(0, 0.135, 0), (0.012, 0.175, 0), (0.035, 0.205, 0.006)], [0.014, 0.011, 0.013], (0.46, 0.38, 0.30), 6)
    for a, k in ((0.5, 1.0), (2.9, 0.75)):
        m = Matrix.Translation((0.008, 0.165, 0)) @ Matrix.Rotation(a, 4, "Y") @ Matrix.Rotation(-0.25, 4, "Z"); filas = []
        for i in range(13): t = i / 12; w = 0.062 * k * sin(pi * t ** 0.8) ** 0.9 + 0.001; filas.append([m @ V((0.21 * k * t, 0.05 * sin(pi * t) + 0.35 * abs(s) * w, s * w)) for s in (-1, -0.5, 0, 0.5, 1)])
        malla(g, filas, CREMA, pinta=lambda p: mezcla((0.42, 0.66, 0.44), (0.62, 0.78, 0.46), 0.5 + ruido(p, 9)))

if __name__ == "__main__":
    bpy.ops.wm.read_factory_settings(use_empty=True)
    for f in (bote, gato, faroles, manta, almohadon, taza, papelito, mandarina): f()
    M.temblar(); M.juntar()
    t = time.time(); M.mapa(); print("mapa y horno: %.0f s" % (time.time() - t)); M.guardar(); print("LISTO")
