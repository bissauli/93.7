"""El pelo de Ella: una cupula lisa, el flequillo calcado del diseno de frente, dos colitas altas con mono y la melena de atras."""
import math
import numpy as np
from mathutils import Vector
from kit import *
from paint import swatch

# El volumen del pelo sobre la cabeza: elipsoide arriba, cilindro abajo.
C = np.array((0.0, -0.002, 1.346))
R = np.array((0.114, 0.130, 0.126))
TIE = np.array((0.118, 0.034, 1.390))
END_Z = 0.72


def shell_in(p):
    """Mete dentro del volumen lo que lo pase (la frente de Haku es mas alta)."""
    up = p[:, 2] > C[2]
    d = (p - C) / (R - 0.009)
    n = np.linalg.norm(d, axis=1)
    out = up & (n > 1)
    q = p.copy()
    q[out] = C + (p[out] - C) / n[out][:, None]
    return q


def front(x, z, lift=0.0):
    """Punto del volumen visto de frente en (x, z)."""
    k = 1.0 if z <= C[2] else math.sqrt(max(0.0, 1 - ((z - C[2]) / R[2]) ** 2))
    rx = max(1e-4, R[0] * k)
    s = max(-0.985, min(0.985, x / rx))
    y = C[1] - R[1] * k * math.sqrt(1 - s * s)
    p = np.array((s * rx, y, z))
    n = (p - C) / R ** 2
    if z < C[2]:
        n[2] = 0
        y += 0.10 * (C[2] - z)      # Abajo de los ojos se acerca a la cara.
        p[1] = y
    n /= np.linalg.norm(n)
    return p + n * lift


def on(az, el, lift=0.0):
    """Punto del volumen por angulos: az 0 adelante, + hacia su izquierda; el 90 en la coronilla."""
    a, e = math.radians(az), math.radians(el)
    d = np.array((math.sin(a) * math.cos(max(0, e)), -math.cos(a) * math.cos(max(0, e)), math.sin(e)))
    p = C + d * R
    n = d / R
    return p + n / np.linalg.norm(n) * lift


def hair_v(p):
    """Alto en la textura segun el lugar: el brillo queda a la misma altura en todos los mechones."""
    if p[2] >= C[2]:
        s = min(1.0, (p[2] - C[2]) / R[2])
        return 1 - 0.35 * (1 - math.asin(s) / (math.pi / 2))
    return max(0.01, 0.65 - 0.63 * (C[2] - p[2]) / (C[2] - END_Z + 0.02))


class Chain:
    """Huesos a lo largo de una linea, y el peso de cada punto segun donde cae."""

    def __init__(self, name, points, parent, soften=0.5):
        self.names = [f"{name}_{i + 1}" for i in range(len(points) - 1)]
        self.p, self.parent, self.soften = [np.array(q, float) for q in points], parent, soften

    def make(self, rig):
        add_chain(rig, self.names, [Vector(q) for q in self.p], self.parent)

    def __call__(self, p, *_):
        p = np.array(p)
        best, at = 9, 0.0
        for i in range(len(self.p) - 1):
            a, d = self.p[i], self.p[i + 1] - self.p[i]
            t = np.dot(p - a, d) / np.dot(d, d)
            t = min(1.0, max(-1.0 if i == 0 else 0.0, t))
            far = np.linalg.norm(p - a - d * max(0, t))
            if far < best - 1e-9:
                best, at = far, i + t
        n = len(self.names)
        out = {}
        # Entre los centros de dos huesos el peso pasa de uno a otro; el arranque queda pegado a la cabeza.
        s = at - 0.5
        i = math.floor(s)
        t = smooth(0, 1, s - i)
        for j, w in ((i, 1 - t), (i + 1, t)):
            name = self.parent if j < 0 else self.names[min(n - 1, j)]
            out[name] = out.get(name, 0) + w
        return {k: w for k, w in out.items() if w > 0.004}


FOLD_HAIR = (0.80, 0.755, 0.745)


def body_n(p):
    """Direccion lisa hacia afuera del volumen del pelo: la misma para todas las piezas, asi los empalmes no se ven."""
    d = (np.asarray(p, float) - C) / R ** 2
    d[2] = 0.5 * (d[2] + math.sqrt(d[2] ** 2 + 3.0)) - 0.35 * smooth(0, -6, d[2])      # Pasa de cupula a caida sin quiebre en la sombra.
    return d / max(1e-9, np.linalg.norm(d))


CELLS = [(0.42, 1.255), (0.88, 1.330), (0.30, 1.200), (0.66, 1.290), (0.15, 1.225), (0.55, 1.345), (0.80, 1.240), (0.35, 1.300), (0.60, 1.215)]


def back_n(p):
    """La misma direccion, pero cada mechon de la melena tiene su lomo: el borde de la sombra cae en puntas, a distintas alturas."""
    x = max(-1.0, min(1.0, p[0] / (0.114 if p[2] > C[2] else BACK_W(p[2]))))
    a = math.asin(x)
    at = (a / math.pi + 0.5) * len(CELLS) * 0.9999
    j = int(at)
    k = 0.42 * smooth(CELLS[j][1] + 0.02, CELLS[j][1] - 0.09, p[2])
    q = body_n(p) + np.array((math.cos(a), -math.sin(a), 0)) * k * ((at - j) * 2 - 1)
    return q / np.linalg.norm(q)


def gather(p):
    """Junto a cada mono la cupula se estira en punta hacia la colita."""
    p = np.array(p, float)
    for s in (1, -1):
        t = TIE * (s, 1, 1) + (0.002 * s, 0, 0)
        d = np.linalg.norm(p - t)
        p += (t - p) * 0.92 * math.exp(-(d / 0.027) ** 2)
    return p


def band_u(p):
    """Lugar en la textura segun el angulo alrededor de la cabeza: el brillo sigue de un mechon a otro."""
    return 0.27 + 0.71 * ((math.degrees(math.atan2(p[0], -(p[1] - C[1]))) % 360) / 360)


class Hair(Maker):
    def __init__(self, name):
        super().__init__(name)
        self.normals = []

    def ring(self, rings, bone, inks, darks, mat="pelo", wrap=True):
        """Une anillos de (punto, normal). `inks`: grosor de la linea por fila. `darks`: sombra por fila."""
        n = len(rings[0])
        us = [[band_u(p) for p, _ in r] for r in rings]
        for r in us:                                                  # Que un mechon no cruce el borde de la textura.
            if max(r) - min(r) > 0.4:
                r[:] = [u if u > 0.6 else 0.98 for u in r]
        vs = self.grid([[p for p, _ in r] for r in rings], mat, bone, lambda i, k: (us[i][k % n], hair_v(rings[i][k % n][0])), wrap, (wrap, wrap),
                       dark=[d if hasattr(d, '__len__') else [d] * n for d in darks], bare=[[1 - i] * n for i in inks])
        for r, row in zip(rings, vs):
            for (_, q), v in zip(r, row):
                self.normals.append((v, Vector(q)))
        return vs

    def blade(self, path, width, bone, out, rows=24, deep=0.008, rear=0.3, front=5, back=1, ink=None, lens=None, dark=None, base=body_n, warp=1.0):
        """Mechon: frente curvo y reves casi plano. `width`, `ink`, `lens`, `dark`: funciones de t (0 raiz, 1 punta).
        `lens`: cuanto manda su propia curva en la luz; 0 lo funde con la cabeza."""
        ts = [(i / rows) ** warp for i in range(rows + 1)]            # `warp` > 1 junta las filas cerca de la raiz.
        line, _ = resample(curve(path, 12), rows * 8)
        line = [np.array([np.interp(t * rows * 8, range(rows * 8 + 1), line[:, c]) for c in range(3)]) for t in ts]
        ink, lens, dark = ink or (lambda t: 1.0), lens or (lambda t: 0.5), dark or (lambda t: 0.0)
        rings = []
        for i, (t, p) in enumerate(zip(ts, line)):
            along = line[min(rows, i + 1)] - line[max(0, i - 1)]
            along /= np.linalg.norm(along)
            o = np.array(out(p), float)
            o -= along * np.dot(o, along)
            o /= max(1e-6, np.linalg.norm(o))
            side = np.cross(along, o)
            w = max(0.0003, width(t) / 2)
            h = min(w * 0.75, deep)
            smooth_ = np.asarray(base(p), float)
            ring = []
            for f in np.linspace(-1, 1, front):
                own = o + side * f * min(1.6, 2 * h / w)
                own /= np.linalg.norm(own)
                q = smooth_ * (1 - lens(t)) + own * lens(t)
                ring.append((p + side * f * w + o * h * (1 - f * f), q / np.linalg.norm(q)))
            for f in np.linspace(1, -1, back + 2)[1:-1]:
                own = -o + side * f
                q = own / np.linalg.norm(own)
                ring.append((p + side * f * w - o * h * rear * (1 - f * f), q))
            rings.append(ring)
        return self.ring(rings, bone, [ink(t) for t in ts], [dark(t) for t in ts])

    def panel(self, left, right, lift, rows=20, deep=0.0052, dark=0.55, tuck=0.0):
        """Mechon del flequillo calcado del dibujo por sus dos bordes, apoyado en el volumen de la cabeza."""
        a, _ = resample(curve([(*trace(*q), 0.0) for q in left], 8), rows)
        b, _ = resample(curve([(*trace(*q), 0.0) for q in right], 8), rows)
        rings, inks, darks = [], [], []
        for i in range(rows + 1):
            t = i / rows
            up = -0.0035 + (lift + 0.0035) * smooth(0.0, 0.34, t)
            wide = abs(b[i][0] - a[i][0])
            h = min(deep, wide * 0.32)
            at = lambda f, d: front(a[i][0] + (b[i][0] - a[i][0]) * f, min(a[i][1] + (b[i][1] - a[i][1]) * f, C[2] + R[2] * 0.985), d)
            def back(q):                                              # De perfil el costado queda detras del ojo.
                q[1] = C[1] + (q[1] - C[1]) * (1 - tuck * smooth(1.400, 1.320, q[2]))
                return q
            row = [back(at(f, up + h * (1 - (2 * f - 1) ** 2))) for f in (0, 0.22, 0.5, 0.78, 1)]
            own = smooth(0.25, 0.60, t) * 0.50
            side = np.array(row[-1]) - np.array(row[0])
            side /= max(1e-6, np.linalg.norm(side))
            ring = []
            for f, p in zip((0, 0.22, 0.5, 0.78, 1), row):
                n = body_n(p)
                q = n + side * (2 * f - 1) * min(1.4, 4 * h / max(1e-4, wide)) * own
                ring.append((p, q / np.linalg.norm(q)))
            p = back(at(0.5, up - 0.0012))
            ring.append((p, -body_n(p)))
            rings.append(ring)
            inks.append(smooth(0.06, 0.26, t))
            darks.append(dark * smooth(0.55, 1.0, t))
        self.ring(rings, "Head", inks, darks)

    def stroke(self, path, width, bone, lift=0.0009, rows=12, out=body_n, taper=(0.0, 1.0)):
        """Linea dibujada sobre el pelo, afinada en las puntas. `taper`: donde llega a su grosor y desde donde se afina."""
        line, _ = resample(curve(path, 8), rows)
        pts, ns = [], []
        for i, p in enumerate(line):
            t = i / rows
            along = line[min(rows, i + 1)] - line[max(0, i - 1)]
            o = np.array(out(p), float)
            side = np.cross(along, o)
            side /= max(1e-9, np.linalg.norm(side))
            a, b = taper
            w = width / 2 * min(1.0, (t / a) if a > 0 else 1.0) * min(1.0, ((1 - t) / (1 - b)) ** 0.8 if b < 1 else 1.0)
            pts.append([p + o * lift - side * w, p + o * lift + side * w])
            ns.append(Vector(o))
        vs = self.grid(pts, "linea", bone, lambda i, k: swatch("hairline"), bare=1.0)
        for row, n in zip(vs, ns):
            self.normals += [(v, n) for v in row]

    def done(self):
        self.bm.verts.index_update()
        wanted = {v.index: n for v, n in self.normals}
        o = super().done(recalc=False)
        me = o.data
        # Que las caras miren hacia donde dicen sus normales.
        flips = [p.index for p in me.polygons if sum(wanted.get(v, Vector()).dot(p.normal) for v in p.vertices) < 0]
        if flips:
            import bmesh
            bm = bmesh.new()
            bm.from_mesh(me)
            bm.faces.ensure_lookup_table()
            bmesh.ops.reverse_faces(bm, faces=[bm.faces[i] for i in flips])
            bm.to_mesh(me)
            bm.free()
        me.normals_split_custom_set_from_vertices([wanted.get(v.index, v.normal) for v in me.vertices])
        # La sombra de las capas de abajo pasa al color de vertices.
        layer, depth = me.color_attributes.new("Color", "BYTE_COLOR", "POINT"), me.attributes["pliegue"]
        for d, k in zip(layer.data, depth.data):
            d.color_srgb = (*(1 + (t - 1) * k.value for t in FOLD_HAIR), 1)
        me.attributes.remove(me.attributes["pliegue"])
        return o


# Dibujo de frente: pixeles de la hoja de expresiones -> metros.
def px(x, y):
    return (x - 388) * 0.00052, 1.212 + (562 - y) * 0.00052


def trace(X, Y):
    """Pixel del recorte ampliado con el que se calco el flequillo -> metros. Hacia la sien se comprime para rodear la cabeza."""
    x, z = px(60 + X / 1.2879, 40 + Y / 1.2857)
    if abs(x) > 0.085:
        x = math.copysign(0.085 + (abs(x) - 0.085) * 0.72, x)
    return x, z


# Bordes izquierdo y derecho de cada mechon, de la raiz a la punta, y cuanto se despega.
BANGS = [
    # Abajo de todo: hebras que asoman en los huecos.
    ([(360, 90), (326, 170), (300, 245), (296, 312), (316, 378)], [(384, 90), (366, 170), (346, 245), (326, 312), (316, 378)], 0.0022, 0),
    ([(464, 90), (478, 170), (500, 245), (522, 312), (532, 376)], [(488, 90), (524, 170), (548, 245), (552, 312), (532, 376)], 0.0022, 0),
    ([(268, 170), (236, 260), (222, 350), (228, 435), (268, 520)], [(304, 170), (270, 260), (250, 350), (248, 435), (268, 520)], 0.0030, 0.11),
    ([(546, 170), (580, 260), (598, 350), (596, 435), (560, 516)], [(584, 170), (616, 260), (628, 350), (620, 435), (560, 516)], 0.0030, 0.11),
    ([(158, 250), (133, 340), (136, 420), (158, 486), (210, 560)], [(208, 250), (182, 340), (174, 420), (186, 486), (210, 560)], 0.0034, 0.13),
    ([(634, 250), (662, 340), (666, 420), (656, 486), (622, 560)], [(686, 250), (712, 340), (706, 420), (684, 486), (622, 560)], 0.0034, 0.13),
    # Pegados al centro: asoman a los dos lados de la punta grande.
    ([(384, 86), (342, 160), (322, 228), (330, 296), (350, 352), (378, 408)], [(420, 86), (396, 160), (380, 228), (374, 296), (374, 352), (378, 408)], 0.0040, 0),
    ([(432, 86), (462, 160), (476, 228), (482, 290), (490, 332), (506, 366)], [(462, 86), (504, 160), (522, 228), (522, 286), (516, 330), (506, 366)], 0.0040, 0),
    # Los dos de cada lado del centro.
    ([(350, 86), (292, 158), (254, 232), (243, 300), (256, 350), (290, 394)], [(392, 86), (358, 158), (334, 226), (314, 290), (302, 344), (290, 394)], 0.0056, 0),
    ([(454, 86), (494, 158), (518, 226), (532, 290), (542, 342), (558, 388)], [(492, 86), (554, 158), (592, 232), (604, 300), (592, 348), (558, 388)], 0.0056, 0),
    # Los grandes de los costados, que cierran la cara.
    ([(318, 76), (214, 138), (154, 214), (126, 300), (126, 390), (152, 462), (204, 516), (276, 552)], [(362, 80), (302, 146), (264, 222), (240, 300), (228, 380), (230, 446), (246, 502), (276, 552)], 0.0066, 0.17),
    ([(486, 80), (548, 146), (584, 222), (606, 300), (618, 380), (614, 446), (598, 502), (566, 550)], [(530, 76), (632, 138), (692, 214), (718, 300), (716, 390), (688, 462), (638, 516), (566, 550)], 0.0066, 0.17),
    # El del centro: el mas grande, termina entre los ojos.
    ([(398, 84), (370, 150), (356, 220), (360, 285), (380, 345), (408, 402), (443, 456)], [(444, 84), (478, 150), (494, 220), (492, 285), (480, 345), (464, 402), (443, 456)], 0.0082, 0),
]
# Lineas sueltas sobre los mechones: puntos del mismo calco, grosor.
BANG_LINES = [
    ([(394, 150), (384, 205), (396, 262), (424, 318)], 0.0010, 0.0142), ([(466, 170), (470, 235), (458, 300), (446, 352)], 0.0008, 0.0142),
    ([(280, 205), (270, 262), (274, 316)], 0.0008, 0.0108), ([(566, 200), (572, 258), (566, 312)], 0.0008, 0.0108),
    ([(214, 210), (180, 290), (172, 370), (188, 440)], 0.0009, 0.0122), ([(640, 215), (664, 290), (668, 366), (654, 436)], 0.0009, 0.0122),
]


def cap(h):
    """La cupula: una sola superficie lisa de la coronilla a la nuca, que se junta en los dos monos."""
    n, rows = 104, 24
    pts, ns = [], []
    for i in range(rows + 1):
        row, nrow = [], []
        for k in range(n):
            az = 360 * k / n
            a = min(az, 360 - az)
            low = np.interp(a, [0, 40, 62, 80, 100, 125, 180], [21, 20, 8, -10, -14, -28, -34])
            el = 89.5 + (low - 89.5) * i / rows
            p = on(az, el)
            if el < 0:
                p[2] = C[2] + 0.16 * math.sin(math.radians(el)) * (1 + 1.25 * smooth(95, 135, a))      # Atras baja hasta tapar la nuca.
                p[0] *= 1 - 0.35 * smooth(0, -34, el)
                p[1] = C[1] + (p[1] - C[1]) * (1 - 0.30 * smooth(0, -34, el))
            nrow.append(back_n(p) if a > 90 else body_n(p))
            row.append(gather(p))
        pts.append(row)
        ns.append(nrow)
    vs = h.grid(pts, "pelo", "Head", lambda i, k: (0.27 + 0.71 * k / n, hair_v(pts[i][k % n])), True, (True, False),
                bare=[[smooth(-1, -8, 89.5 + ((-20) - 89.5) * i / rows)] * n for i in range(rows + 1)])
    for row, r in zip(vs, ns):
        h.normals += [(v, Vector(q)) for v, q in zip(row, r)]
    # Tirantes: lineas que salen del mono y se pierden en la cupula.
    for s in (1, -1):
        for az, el, bend, wide, reach in ((74, 62, 6, 0.0011, 0.72), (92, 70, 4, 0.0008, 0.62), (62, 46, 5, 0.0009, 0.60), (126, 68, 5, 0.0011, 0.70), (146, 60, 6, 0.0012, 0.72),
                                          (157, 47, 4, 0.0009, 0.60), (158, 35, 2, 0.0012, 0.66), (152, 22, -1, 0.0009, 0.52), (148, 8, -5, 0.0011, 0.60), (136, -4, -7, 0.0008, 0.56)):
            path = []
            for j in range(7):
                t = 0.10 + (reach - 0.10) * j / 6
                path.append(gather(on((105 + (az - 105) * t) * s, 20 + (el - 20) * t + bend * math.sin(t * math.pi))))
            h.stroke(path, wide, "Head", taper=(0.0, 0.25))
    for pts_, wide in (([(172, 80), (150, 70), (138, 58)], 0.0009), ([(196, 82), (214, 72), (222, 62)], 0.0007), ([(-24, 78), (-34, 66), (-36, 54)], 0.0008), ([(20, 79), (30, 68), (33, 57)], 0.0008)):
        h.stroke([on(a, e) for a, e in pts_], wide, "Head", rows=8, taper=(0.25, 0.4))


# Contorno de la melena: medio ancho y profundidad segun la altura. La nuca es la parte mas angosta.
_Z = [0.700, 0.800, 0.880, 0.980, 1.080, 1.170, 1.230, 1.290, 1.346]
BACK_W = lambda z: float(np.interp(z, _Z, [0.158, 0.146, 0.129, 0.107, 0.088, 0.079, 0.082, 0.096, 0.110]))
BACK_Y = lambda z: float(np.interp(z, _Z, [0.176, 0.160, 0.145, 0.127, 0.112, 0.106, 0.112, 0.122, 0.128]))


def curtain(u, z, inset=0.0):
    """Punto de la melena: `u` de -1 (su derecha) a 1, sobre media elipse detras de la cabeza."""
    a = u * math.radians(82)
    return np.array(((BACK_W(z) - inset) * math.sin(a), C[1] + (BACK_Y(z) - inset - C[1]) * math.cos(a) ** 0.8, z))


def nape(h, face, skin):
    """Pelo corto pegado a la nuca, de oreja a oreja, con el borde en puntitas: redondea la base del craneo."""
    tree = tree_of([face, skin], lambda c: abs(c.x) < 0.16 and 1.15 < c.z < 1.42)
    n, rows = 72, 9
    grid = []

    def edge(k, a):
        saw = abs((k / 4) % 2 - 1) * (0.6 + 0.4 * math.sin(k * 1.7))
        return np.interp(a, [78, 88, 102, 125, 150, 180], [1.284, 1.262, 1.249, 1.240, 1.233, 1.230]) - 0.017 * saw * smooth(80, 96, a)
    for i in range(rows):
        t = i / (rows - 1)
        row = []
        for k in range(n + 1):
            az = 78 + 204 * k / n
            a = min(az, 360 - az)                                     # 78 detras de la oreja, 180 en el medio.
            z = 1.352 + (edge(k, a) - 1.352) * t
            way = Vector((math.sin(math.radians(az)), -math.cos(math.radians(az)), 0))
            base = Vector((0, 0.010, z))
            hit = tree.ray_cast(base + way * 0.3, -way, 0.3)[0]
            bowl = np.interp(z, [1.225, 1.250, 1.275, 1.300, 1.330, 1.352], [0.026, 0.037, 0.055, 0.072, 0.088, 0.094])      # Redondea el craneo, que abajo es muy angosto.
            row.append(max((hit - base).length if hit else 0.0, bowl * (1 - 0.12 * smooth(0.8, 1.0, t))))
        grid.append(row)
    r = np.array(grid)
    first = r.copy()
    for _ in range(6):                                                # Sin las esquinas del craneo base.
        r[:, 1:-1] = np.maximum(r[:, 1:-1] * 0.5 + (r[:, 2:] + r[:, :-2]) * 0.25, first[:, 1:-1])
        r[1:-1] = np.maximum(r[1:-1] * 0.5 + (r[2:] + r[:-2]) * 0.25, first[1:-1])
    pts = []
    for i in range(rows):
        t = i / (rows - 1)
        row = []
        for k in range(n + 1):
            az = 78 + 204 * k / n
            q = r[i, k] + 0.0050 - 0.0035 * smooth(0.6, 1.0, t)
            row.append(np.array((math.sin(math.radians(az)) * q, 0.010 - math.cos(math.radians(az)) * q, 1.352 + (edge(k, min(az, 360 - az)) - 1.352) * t)))
        pts.append(row)
    vs = h.grid(pts, "pelo", "Head", lambda i, k: (0.27 + 0.71 * k / n, 0.60 - 0.12 * i / rows), dark=[[0.85] * (n + 1)] * rows, bare=[[1.0 - 0.6 * smooth(rows - 3, rows - 1, i)] * (n + 1) for i in range(rows)])
    for row, line in zip(vs, pts):
        for v, q in zip(row, line):
            h.normals.append((v, Vector((q[0], q[1] - 0.010, 0)).normalized()))


def tail(h, s, letter):
    """Una colita: bucle redondo sobre el mono, cuerpo lleno que se arquea hacia afuera y puntas que vuelven hacia adentro."""
    m = np.array((s, 1, 1))
    axis = [np.array(q) * m for q in ((0.108, 0.035, 1.386), (0.117, 0.039, 1.404), (0.130, 0.046, 1.416), (0.145, 0.054, 1.415), (0.158, 0.062, 1.398), (0.167, 0.070, 1.345), (0.181, 0.085, 1.225),
                                      (0.204, 0.100, 1.110), (0.228, 0.118, 0.990), (0.249, 0.130, 0.885), (0.252, 0.134, 0.800), (0.224, 0.127, 0.712))]
    c = Chain("colita_" + letter, [axis[3], *axis[5:]][:7], "Head")
    fine, _ = resample(curve(axis, 10), 60)

    def centre(t):
        x = t * 60
        i = min(59, int(x))
        return fine[i] + (fine[i + 1] - fine[i]) * (x - i)

    def outward(p):
        near = fine[int(np.argmin(np.linalg.norm(fine - p, axis=1)))]
        return p - near
    fat = lambda t: 0.020 + 0.035 * smooth(0.0, 0.17, t)
    lit = lambda p: np.array((s * 0.80, -0.55, 0.10))
    turn = lambda p: np.array((s * 1.0, -0.35, 0.9 * smooth(1.355, 1.40, p[2])))
    trim = lambda t, a, k=1.7: 1 - np.clip((t - a) / (1 - a), 0, 1) ** k
    # Cuerpo.
    body = [centre(t) for t in np.linspace(0, 0.93, 14)]
    h.blade(body, lambda t: fat(t) * trim(t, 0.58), c, turn, rows=48, warp=1.7, deep=0.020, rear=1.0, front=7, back=3, lens=lambda t: 0.85, base=lit)
    # Mechones que salen del cuerpo y se abren abajo: angulo alrededor, largo, ancho, cuanto se abren.
    for phi, end, wide, flare in ((-70, 0.985, 0.030, 1.00), (-20, 0.940, 0.027, 1.15), (35, 1.000, 0.032, 1.10), (95, 0.955, 0.030, 1.05), (150, 0.900, 0.026, 1.10), (205, 0.965, 0.029, 0.95), (255, 0.880, 0.022, 1.20)):
        a = math.radians(phi)
        way = np.array((math.cos(a) * s, math.sin(a), 0))
        path = []
        for j in range(12):
            t = 0.20 + (end - 0.20) * j / 11
            spread = 0.45 * smooth(0.20, 0.42, t) + 0.85 * flare * smooth(0.42, 0.84, t) - 0.55 * smooth(0.84, 1.0, t)
            path.append(centre(t) + way * np.array((0.021, 0.025, 0)) * spread + np.array((0.004 * math.sin(t * 9 + phi), 0, 0)))
        h.blade(path, lambda t, wide=wide: wide * (0.35 + 0.65 * smooth(0, 0.25, t)) * trim(t, 0.50, 1.8), c, lambda p, way=way: way + np.array((0, 0, 0.02)), rows=30, deep=0.0075, front=5,
                ink=lambda t: smooth(0.10, 0.42, t), lens=lambda t: 0.30 + 0.35 * smooth(0.2, 0.7, t), base=lambda p, way=way: lit(p) * 0.6 + way * 0.7)
    # Hebras finas que se despegan.
    for phi, end, wide, away in ((10, 0.93, 0.0062, 0.034), (120, 0.97, 0.0070, 0.030), (-60, 0.86, 0.0055, 0.026)):
        a = math.radians(phi)
        way = np.array((math.cos(a) * s, math.sin(a), 0))
        path = [centre(t) + way * (0.012 + away * math.sin(math.pi * min(1.0, (t - 0.25) / 0.80)) ** 1.3) for t in np.linspace(0.25, end, 10)]
        h.blade(path, lambda t, wide=wide: wide * smooth(0, 0.2, t) * trim(t, 0.35, 1.4) + 0.0004, c, lambda p, way=way: way, rows=26, deep=0.0025, front=3, base=lit)
    # Lineas largas sobre el cuerpo.
    for phi, a0, a1, wide in ((-50, 0.10, 0.50, 0.0010), (5, 0.12, 0.62, 0.0009), (60, 0.10, 0.46, 0.0011), (125, 0.12, 0.55, 0.0009), (185, 0.10, 0.48, 0.0010)):
        a = math.radians(phi)
        way = np.array((math.cos(a) * s, math.sin(a), 0))
        path = []
        for t in np.linspace(a0, a1, 8):
            tt = t / 0.93
            half, thick = fat(tt) * trim(tt, 0.58) / 2, 0.019
            o = turn(centre(t)); o[2] = 0; o /= np.linalg.norm(o)
            q = np.array((-o[1], o[0], 0))
            f = float(np.dot(way, q))
            path.append(centre(t) + q * f * half * 0.92 + o * math.copysign(min(thick, half * 0.75) * (1 - (f * 0.92) ** 2), float(np.dot(way, o))))
        h.stroke(path, wide, c, lift=0.0007, rows=16, out=lambda p, way=way: way, taper=(0.12, 0.45))
    return c


def build(rig, face, skin):
    h = Hair("Pelo")
    cap(h)
    for left, right, lift, tuck in BANGS:
        h.panel(left, right, lift, rows=22 if lift > 0.003 else 16, tuck=tuck)
    for pts, wide, lift in BANG_LINES:
        line = [front(*trace(*q), lift) for q in pts]
        if lift > 0.0120 and lift < 0.0130:
            for q in line:
                q[1] = C[1] + (q[1] - C[1]) * (1 - 0.17 * smooth(1.400, 1.320, q[2]))
        h.stroke(line, wide, "Head", lift=0.0004, rows=12, taper=(0.3, 0.4))
    chains = []
    for s, letter in ((1, "L"), (-1, "R")):
        chains.append(tail(h, s, letter))
        # Mechon largo delante del hombro: nace escondido bajo el mechon del costado.
        side = [np.array((x * s, y, z)) for x, y, z in ((0.090, -0.030, 1.345), (0.089, -0.054, 1.298), (0.084, -0.074, 1.220), (0.079, -0.096, 1.130), (0.081, -0.111, 1.050), (0.071, -0.111, 0.965))]
        c = Chain("mechon_" + letter, side, "Head")
        chains.append(c)
        out = lambda p, s=s: np.array((0.75 * s, -1.0, 0.0))
        for dx, dy, top, end, wide, curl in ((0, 0, 0, 0, 0.0220, 0.0), (0.009, 0.005, 0, 0.045, 0.0140, 0.007), (-0.009, 0.004, 0, 0.085, 0.0090, -0.004)):
            path = [q + np.array((s * (dx * min(1, j / 2) + curl * (j / 5) ** 2), dy, end * (j / 5) ** 2)) for j, q in enumerate(side)]
            h.blade(path, lambda t, wide=wide: wide * (0.25 + 0.75 * smooth(0, 0.22, t)) * (1 - max(0, (t - 0.45) / 0.55) ** 1.6), c, out, rows=26, deep=0.0055, lens=lambda t: 0.45, base=out)
    nape(h, face, skin)
    # Huesos de la melena.
    back = {}
    for name, u in (("L", 0.62), ("C", 0.0), ("R", -0.62)):
        back[name] = Chain("melena_" + name, [curtain(u, z) for z in (1.290, 1.170, 1.060, 0.940, 0.830, 0.730)], "Head")
        chains.append(back[name])

    def fall(p, *_):
        t = smooth(-0.075, 0.075, p[0])
        mix = {}
        for name, w in (("R", max(0, 1 - 2 * t)), ("C", 1 - abs(2 * t - 1)), ("L", max(0, 2 * t - 1))):
            if w > 0.01:
                for b, k in back[name](p).items():
                    mix[b] = mix.get(b, 0) + w * k
        return dict(sorted(mix.items(), key=lambda e: -e[1])[:4])
    behind = lambda p: np.array((p[0] / BACK_W(p[2]) ** 2, (p[1] - C[1]) / BACK_Y(p[2]) ** 2, 0.0)) * 0.01 + np.array((0, 0.02, 0))
    # La melena: arriba una sola tela lisa que sigue a la cupula; desde los omoplatos se abre en mechones.
    n, rings, inks, darks = 54, [], [], []
    zs = [1.400, 1.385, 1.366, 1.346, 1.320, 1.290, 1.260, 1.225, 1.190, 1.150, 1.110, 1.070, 1.030, 0.990]
    for z in zs:
        def spot(u, inset=0.0):
            q = curtain(u, z)
            if z > C[2]:
                q = gather(on(180 - u * 82, math.degrees(math.asin((z - C[2]) / R[2])), -0.002 + 0.0025 * smooth(1.400, 1.366, z)))
            return q + body_n(q) * (0.0006 - 0.010 * smooth(1.090, 1.000, z) - inset)
        row = [(q, back_n(q)) for q in (spot(k / n * 2 - 1) for k in range(n + 1))]
        for u in (1.0, 0.94, 0.6, 0.2, -0.2, -0.6, -0.94, -1.0):          # Reves.
            q = spot(u, 0.0035 if abs(u) == 1 else 0.0075)
            row.append((q, np.array((math.copysign(1.0, u), 0, 0)) if abs(u) == 1 else -body_n(q)))
        rings.append(row)
        inks.append(smooth(1.395, 1.350, z) * smooth(1.04, 1.09, z))
        darks.append([0.0] * (n + 1) + [0.4] + [0.85] * 6 + [0.4])
    h.ring(rings, fall, inks, darks)
    # Mechones: posicion, punta, ancho relativo, alto donde se separa, curva de la punta.
    outer_ = [(-0.93, 0.790, 1.15, 1.200, 0.030), (-0.74, 0.742, 1.45, 1.100, 0.026), (-0.50, 0.715, 1.40, 1.190, 0.034), (-0.27, 0.752, 1.35, 1.085, 0.020), (-0.05, 0.722, 1.40, 1.240, 0.018),
              (0.18, 0.758, 1.30, 1.110, -0.016), (0.40, 0.718, 1.45, 1.215, -0.030), (0.64, 0.745, 1.40, 1.090, -0.026), (0.83, 0.728, 1.35, 1.170, -0.034), (0.95, 0.800, 1.05, 1.205, -0.026)]
    for j, (u, end, wide, part, curl) in enumerate(outer_):
        path = []
        for z in np.linspace(part + 0.05, end, 12):
            p = curtain(u, z, -0.0014 if part > 1.15 else 0.0010)           # Los que se separan mas arriba van por encima.
            down = smooth(1.02, 0.76, z)
            p = p + body_n(p) * (-0.0135 + 0.0145 * smooth(part + 0.045, part - 0.040, z))
            p[0] += down * 0.010 * math.sin((1.1 - z) * 8 + j * 1.9) + curl * max(0.0, (0.880 - z) / (0.880 - end)) ** 2.0
            p[1] -= 0.010 * smooth(0.86, end, z) ** 2
            path.append(p)
        long = part + 0.05 - end
        slim = lambda t, long=long, part=part: 0.72 + 0.28 * smooth(1.18, 1.00, part + 0.05 - long * t)
        h.blade(path, lambda t, wide=wide, slim=slim: 0.0350 * wide * slim(t) * (0.12 + 0.88 * smooth(0, 0.22, t)) * (1 - max(0, (t - 0.50) / 0.50) ** 1.9), fall, behind, rows=36, deep=0.0080,
                ink=lambda t: smooth(0.10, 0.32, t), lens=lambda t: 0.55 * smooth(0.22, 0.60, t), base=back_n)
    # Capa de abajo, en sombra: llena los huecos y da profundidad.
    for j, (u, end) in enumerate(((-0.86, 0.835), (-0.62, 0.790), (-0.40, 0.800), (-0.17, 0.775), (0.06, 0.800), (0.29, 0.780), (0.52, 0.795), (0.76, 0.785), (0.93, 0.840))):
        path = [curtain(u, z, 0.013) + np.array((0.006 * math.sin(z * 14 + j * 2.3) * smooth(1.05, 0.85, z), 0, 0)) for z in (1.330, 1.240, 1.150, 1.050, 0.960, 0.880, end)]
        h.blade(path, lambda t: 0.036 * (0.15 + 0.85 * smooth(0, 0.18, t)) * (1 - max(0, (t - 0.55) / 0.45) ** 1.9), fall, behind, rows=20, ink=lambda t: 0.7 * smooth(0.35, 0.60, t), deep=0.005, front=3, lens=lambda t: 0.25, dark=lambda t: 0.80, base=back_n)
    # Lineas de la melena: nacen y mueren sobre la tela lisa.
    for u0, u1, z0, z1, wide in ((-0.70, -0.65, 1.300, 1.090, 0.0010), (-0.36, -0.39, 1.275, 1.130, 0.0011), (-0.10, -0.15, 1.320, 1.250, 0.0008), (0.06, 0.07, 1.290, 1.150, 0.0011), (0.30, 0.29, 1.310, 1.225, 0.0009), (0.54, 0.53, 1.265, 1.120, 0.0011), (0.80, 0.76, 1.310, 1.110, 0.0009)):
        path = [curtain(u0 + (u1 - u0) * t, z0 + (z1 - z0) * t) for t in np.linspace(0, 1, 6)]
        h.stroke(path, wide, fall, lift=0.0016, rows=12, taper=(0.55, 0.75))
    # Las dos antenas: una cae hacia su derecha, la otra cruza el flequillo hacia su izquierda.
    c = Chain("antena_R", [(-0.004, -0.030, 1.464), (-0.048, -0.056, 1.496), (-0.098, -0.078, 1.470), (-0.140, -0.090, 1.400)], "Head")
    chains.append(c)
    fine = lambda top: lambda t: top * (0.45 + 0.55 * smooth(0, 0.35, t)) * (1 - max(0, (t - 0.45) / 0.55) ** 1.4)
    h.blade([(0.000, -0.020, 1.458), (-0.020, -0.040, 1.486), (-0.056, -0.060, 1.499), (-0.096, -0.077, 1.475), (-0.126, -0.087, 1.430), (-0.143, -0.090, 1.372)], fine(0.0068), c, lambda p: np.array((-0.5, -0.3, 1.0)), rows=26, deep=0.0018, front=3)
    line = [on(5, 72, 0.010), on(22, 60, 0.019), on(33, 44, 0.022), on(44, 27, 0.021), on(56, 13, 0.022), on(68, 4, 0.028)]
    d = Chain("antena_L", [line[0], line[2], line[4], line[5]], "Head")
    chains.append(d)
    h.blade([(0.000, -0.020, 1.458), *line], fine(0.0060), d, body_n, rows=26, deep=0.0018, front=3)
    for c in chains:
        c.make(rig)
    hair = h.done()
    bows = ribbons(rig)
    return [hair, bows]


def strip(g, path, ups, widths, mat, bone, uv, thick=0.0012, edge=None):
    """Cinta con grosor: `path` el centro, `ups` hacia donde va el ancho."""
    rows = []
    n = len(path)
    for i in range(n):
        p = np.array(path[i], float)
        along = np.array(path[min(n - 1, i + 1)], float) - np.array(path[max(0, i - 1)], float)
        u = np.array(ups[i], float)
        u /= np.linalg.norm(u)
        nor = np.cross(along, u)
        nor /= max(1e-9, np.linalg.norm(nor))
        w = widths[i] / 2
        rows.append([p + u * w + nor * thick, p + nor * thick * 1.25, p - u * w + nor * thick, p - u * w - nor * thick, p - nor * thick * 1.25, p + u * w - nor * thick])
    g.grid(rows, mat, bone, lambda i, k: uv, True, (True, True))


def bow(g, at, right, up, out, size, mat, uv, knot_uv, bone, tail=1.6, tail_bones=None, droop=0.25, wide=1.0, spread=0.45):
    """Mono: dos lazos en abanico, dos puntas y el nudo. Todo en funcion de `size` (largo de un lazo)."""
    at, right, up, out = (np.array(v, float) for v in (at, right, up, out))
    for s in (-1, 1):
        r = right * s
        ring = [(0.04, 0.02, 0.24), (0.32, 0.20, 0.50), (0.72, 0.27, 0.78), (1.00, 0.15, 0.88), (1.02, 0.02, 0.88), (0.74, -0.08, 0.76), (0.34, -0.07, 0.46), (0.04, -0.02, 0.22)]
        path = [at + (r * a - up * droop * a * a + out * b) * size for a, b, _ in ring]
        ups = [up + r * droop * 1.2 * a for a, _, _ in ring]
        strip(g, path, ups, [w * size * wide for *_, w in ring], mat, bone, uv)
        t = tail
        run = [(0.05, 0.02, 0.0, 0.20), (0.18, 0.07, 0.30, 0.34), (0.30, 0.06, 0.70, 0.44), (0.40 * (spread / 0.45), 0.03, 1.10, 0.52), (spread * 1.05, 0.02, 1.0 * t, 0.56)]
        path = [at + (r * a - up * c + out * b) * size for a, b, c, _ in run]
        cut = [r - up * 0.0, r - up * 0.05, r - up * 0.08, r - up * 0.05, r + up * 0.45]
        tb = tail_bones[0 if s < 0 else 1] if tail_bones else bone
        strip(g, path, cut, [w * size * wide * 0.92 for *_, w in run], mat, tb, uv)
    turn = Matrix((Vector(right), Vector(up), Vector(out))).transposed()
    g.ball((size * 0.13, size * 0.17, size * 0.12), Vector(at + out * size * 0.05), mat, bone, 12, turn, knot_uv)


def ribbons(rig):
    g = Maker("Monos")
    dark, inner = swatch("ribbon"), swatch("ribbon_in")
    chains = []
    for s, letter in ((1, "L"), (-1, "R")):
        at = TIE * (s, 1, 1) + (0.022 * s, -0.012, 0.004)
        out = np.array((0.78 * s, -0.626, 0.0))
        right = np.array((0.626 * s, 0.78, 0.0)) * s
        ring = TIE * (s, 1, 1) + (0.001 * s, 0.004, 0.008)
        g.tube([ring + np.array((0.35 * s * math.sin(t), math.cos(t), -math.sin(t))) * 0.0125 for t in [k * math.tau / 20 for k in range(20)]], 0.0030, "oscuro", "Head", 8, 1.0, True, inner)
        tails = []
        for k in (-1, 1):
            a = at + right * k * 0.010
            c = Chain(f"cinta_{letter}{'a' if k < 0 else 'b'}", [a, a + right * k * 0.008 - np.array((0, 0, 0.040)), a + right * k * 0.012 - np.array((0, 0, 0.085))], "Head")
            chains.append(c)
            tails.append(c)
        bow(g, at + out * 0.006, right, (0, 0, 1), out, 0.052, "oscuro", dark, inner, "Head", 1.62, tails, 0.30, 0.92)
    for c in chains:
        c.make(rig)
    return g.done()
