"""La ropa de Ella: vestido, cuello, monos, medias y zapatos. Todo se mide sobre el cuerpo ya armado."""
import math
import bpy, bmesh
import numpy as np
import conejo
from mathutils import Matrix, Vector
from kit import *
from paint import swatch, uv_front, uv_skirt, uv_sleeve
from pelo import Chain, bow, strip
from tela import *

WAIST, HEM = 0.907, 0.322
GROUND = 0.0085                # Suela fina: al final todo baja esta altura.
YOKE = 1.112, 1.084, 0.040     # Abertura del canesu: vertice, base y medio ancho.


def tailor(src, name, mat, test, loose, rounds=3, cuts=(), subdivide=False):
    """Tela cortada del propio cuerpo: conserva los pesos. `cuts`: (punto, normal) por donde termina derecho."""
    o = copy(src, name)
    bm = bmesh.new()
    bm.from_mesh(o.data)
    for at, way in cuts:
        bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=Vector(at), plane_no=Vector(way), dist=1e-5)
    bmesh.ops.delete(bm, geom=[f for f in bm.faces if not test(f.calc_center_median())], context="FACES")
    bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0003)
    bm.normal_update()
    move = [v.normal * loose(v.co) for v in bm.verts]
    for v, m in zip(bm.verts, move):
        v.co += m
    inner = [v for v in bm.verts if not v.is_boundary]
    for _ in range(rounds):
        bmesh.ops.smooth_vert(bm, verts=inner, factor=0.5, use_axis_x=True, use_axis_y=True, use_axis_z=True)
    bm.normal_update()
    bm.to_mesh(o.data)
    bm.free()
    o.data.materials.clear()
    o.data.materials.append(bpy.data.materials.get(mat) or bpy.data.materials.new(mat))
    for p in o.data.polygons:
        p.material_index, p.use_smooth = 0, True
    return o


def ink_folds(o):
    """Pasa la sombra de los pliegues al color de vertices."""
    me = o.data
    layer = me.color_attributes.new("Color", "BYTE_COLOR", "POINT")
    depth = me.attributes.get("pliegue")
    for i, d in enumerate(layer.data):
        k = depth.data[i].value if depth else 0.0
        d.color_srgb = (*(1 + (t - 1) * k for t in FOLD), 1)
    if depth:
        me.attributes.remove(depth)


FOLD = (0.835, 0.825, 0.875)


def solid(o, name):
    for l in o.data.uv_layers[0].data:
        l.uv = swatch(name)


def join(objects, name):
    activate(objects[0])
    for o in objects:
        o.select_set(True)
    bpy.ops.object.join()
    objects[0].name = objects[0].data.name = name
    return objects[0]


def triangle(x, z):
    """Si el punto cae en la abertura del canesu."""
    top, low, half = YOKE
    return low < z < top and abs(x) < half * (top - z) / (top - low)


def torso(skin):
    """Secciones convexas del torso: angulo y alto -> radio de la tela, desde el eje (0, cy)."""
    tree = tree_of([skin], lambda c: abs(c.x) < 0.108 and 0.86 < c.z < 1.16)
    angles = [k * math.tau / 96 for k in range(96)]
    table, heights = [], np.linspace(0.900, 1.095, 27)
    for z in heights:
        row = []
        for a in angles:
            way = Vector((math.sin(a), -math.cos(a), 0))
            hit = tree.ray_cast(Vector((0, BODY_Y, z)), way, 0.3)[0]
            row.append(min((hit - Vector((0, BODY_Y, z))).length if hit else 9, 0.100 / max(0.05, abs(way.x)), 0.14))
        table.append(hull_radius(angles, row))
    table = even(np.array(table)[:, :, None], 4)[:, :, 0]

    def radius(a, z):
        i = np.clip((z - heights[0]) / (heights[1] - heights[0]), 0, len(heights) - 1.001)
        k = (a % math.tau) / math.tau * 96
        i0, k0 = int(i), int(k) % 96
        f, g = i - i0, k - int(k)
        k1 = (k0 + 1) % 96
        return (table[i0, k0] * (1 - g) + table[i0, k1] * g) * (1 - f) + (table[i0 + 1, k0] * (1 - g) + table[i0 + 1, k1] * g) * f
    return radius


BODY_Y = -0.044
BUST = 1.052          # Desde aca la tela cae derecha hasta la cintura.


def fold(a, spots, sharp=0.55):
    """Pliegues: lomo redondo y fondo angosto. `spots`: (angulo, medio ancho, hondura)."""
    d = 0.0
    for at, half, deep in spots:
        x = abs(math.remainder(a - at, math.tau)) / half
        if x < 1:
            d += deep * (1 - x) ** (1 / sharp)
    return d


def bodice(skin, g):
    """Corpino: cae suelto desde el busto, hace bolsa sobre la cintura y se junta en la cinta con fruncidos."""
    radius = torso(skin)
    near = Pull(skin, lambda p: abs(p.x) < 0.115 and 0.85 < p.z < 1.12)
    rng = np.random.default_rng(3)
    cols, rows = 176, 18
    spots, a = [], 0.42
    while a < math.tau - 0.42:
        half = rng.uniform(0.075, 0.125)
        spots.append((a + half, half * 0.9, rng.uniform(0.0035, 0.0065), rng.uniform(0.35, 0.95)))
        a += half * 1.9
    top = lambda a: 1.0940

    def at(a, u):
        """u: 0 en la cintura, 1 arriba."""
        z = WAIST + (top(a) - WAIST) * u
        low, bust = radius(a, WAIST) + 0.0075, max(radius(a, BUST), radius(a, 1.02)) + 0.0085
        if z >= BUST:
            r = max(radius(a, z) + 0.0060, bust - (z - BUST) * 1.15)
        else:
            v = (z - WAIST) / (BUST - WAIST)
            r = low + (bust - low) * (1 - (1 - v) ** 1.55) + 0.0045 * math.sin(math.pi * min(1, v * 1.9)) ** 2 * (v < 0.527)
        calm = smooth(0.30, 0.50, abs(math.remainder(a, math.tau)))
        d = sum(fold(a, [(s, h, k)]) * smooth(long, 0.0, u) for s, h, k, long in spots)
        # Tensiones cortas que bajan del borde de arriba.
        d += fold(a, [(s + 0.06, h * 0.7, k * 0.55) for s, h, k, _ in spots[::2]]) * smooth(0.70, 1.0, u)
        r -= d * calm
        under = smooth(0.46, 0.66, abs(math.remainder(a, math.tau))) * smooth(1.040, 1.064, z)
        r += (radius(a, z) + 0.0035 - r) * under
        return Vector((math.sin(a) * r, BODY_Y - math.cos(a) * r, z))
    us = [0, 0.02, 0.05, 0.09, 0.14, 0.20, 0.27, 0.35, 0.43, 0.51, 0.59, 0.67, 0.75, 0.82, 0.88, 0.93, 0.97, 1.0][:rows]
    angles = [k * math.tau / cols for k in range(cols)]
    lines = [[at(a, u) for a in angles] for u in us]
    dark = valleys(lines, True, 40, 0.0009, 0.0018, np.array((0, BODY_Y, 1.0)), True)
    # Sombra que el canesu proyecta sobre el corpino.
    hem = lambda x: np.interp(abs(x), [0, YOKE[2], 0.068, 0.090], [YOKE[0], YOKE[1], YOKE[1] - 0.015, YOKE[1] - 0.020])
    for i, row in enumerate(lines):
        for k, p in enumerate(row):
            if p.y < BODY_Y and abs(p.x) > 0.030:
                dark[i, k] = max(dark[i, k], smooth(0.0125, 0.0095, hem(p.x) - p.z) * smooth(0.030, 0.042, abs(p.x)))
    clean = facing(even(lines, 10), True, (0, BODY_Y, 1.0))
    half = cols // 2
    for lo, back in ((-half // 2, False), (half // 2, True)):
        idx = [(lo + k) % cols for k in range(half + 1)]
        vs = g.grid([[row[i] for i in idx] for row in lines], "vestido", lambda p, i, k: near(p), lambda i, k, idx=idx, back=back: uv_front(lines[i][idx[k]].x, lines[i][idx[k]].z, back), dark=[[row[i] for i in idx] for row in dark])
        g.light(vs, clean[:, idx])
    # Vivo del borde de arriba: una tirita pareja que se mete debajo del canesu en las dos puntas.
    side = next(k for k in range(cols // 2) if lines[-1][k].x > 0.046)   # Por ancho real: a esta altura el eje queda casi en el pecho.
    idx = [k % cols for k in range(-side, side + 1)]
    out = [(Vector((math.sin(angles[k]), -math.cos(angles[k]), 0)) + Vector((0, -1.5, 0))).normalized() for k in idx]
    edge = [[lines[-1][k] + w * d + Vector((0, 0, h)) for k, w in zip(idx, out)] for d, h in ((0.0002, -0.0040), (0.0013, -0.0034), (0.0014, -0.0004), (0.0004, 0.0004), (-0.0022, -0.0006))]
    vs = g.grid(edge, "tela", lambda p, i, k: near(p), lambda i, k: swatch("cloth"))
    g.light(vs, [out] * 5)
    return lines


def yoke(skin, g, foot):
    """Canesu: pieza aparte que apoya en los hombros, abierta en pico adelante, despegada del corpino."""
    top, low, half = YOKE
    near = Pull(skin, lambda p: abs(p.x) < 0.125 and p.z > 1.02)
    body = tree_of([skin], lambda c: abs(c.x) < 0.16 and c.z > 0.98)
    turns, radii, lows, cy = foot
    # Ruedo de un lado, del centro de adelante al centro de atras: (x, y, z).
    side = [(0.0, -0.13, top), (half * 0.5, -0.13, (top + low) / 2), (half, -0.13, low), (0.068, -0.12, low - 0.015), (0.088, -0.10, low - 0.020), (0.092, -0.075, low - 0.002), (0.085, -0.045, 1.135), (0.091, -0.010, 1.100), (0.088, 0.02, 1.066), (0.060, 0.05, 1.052), (0.0, 0.06, 1.050)]
    us = [0, 0.10, 0.20, 0.30, 0.39, 0.46, 0.55, 0.64, 0.73, 0.87, 1.0]
    n, rows = 40, 11
    line = np.array([[np.interp(k / n, us, [q[i] for q in side]) for i in range(3)] for k in range(n + 1)])

    def outside(q, off):
        at, way, _, _ = body.find_nearest(q)
        gap = (q - at).dot(way)
        return q + way * (off - gap) if gap < off else q

    def drop(q):
        """El ruedo apoya: baja hasta el cuerpo por adelante o por atras."""
        q = Vector(q)
        if abs(q.x) < 0.105 and q.z < 1.125:
            way = Vector((0, 1 if q.y < BODY_Y else -1, 0))
            hit = body.ray_cast(Vector((q.x, -0.5 * way.y, q.z)), way)[0]
            if hit:
                return hit - way * (0.0130 - 0.0090 * smooth(0.070, 0.092, abs(q.x)))
        return outside(q, 0.0040)
    room = lambda q, t: 0.0045 + 0.0060 * t * (1 - smooth(0.066, 0.092, abs(q[0])))      # Cerca de la sisa se mete debajo de la manga.
    grid = []
    for i in range(rows):
        t = i / (rows - 1)
        row = []
        for k in range(n + 1):
            a = k / n * math.pi
            r, z = np.interp(a, turns, radii), np.interp(a, turns, lows)
            start = Vector((math.sin(a) * r * 0.97, cy - math.cos(a) * r * 0.97, z + 0.004))
            end = drop(line[k])
            row.append(outside(start.lerp(end, t), room(start.lerp(end, t), t)))
        grid.append(row)
    p = even(grid, 6, False, (0, -1))
    p[:, 0, 0] = p[:, -1, 0] = 0
    p = np.array([[outside(Vector(q), room(q, i / (rows - 1)))[:] for q in row] for i, row in enumerate(p)])
    p = even(p, 2, False, (0,))
    p[:, 0, 0] = p[:, -1, 0] = 0
    clean = facing(even(p, 4, False), False, (0, BODY_Y, 1.03))
    b = lambda q, i, k: near(q)
    hems = []
    for s in (1, -1):
        m = [[Vector((q[0] * s, q[1], q[2])) for q in row] for row in p]
        mid = n // 2
        for lo, hi, back in ((0, mid, False), (mid, n, True)):
            vs = g.grid([row[lo:hi + 1] for row in m], "vestido", b, lambda i, k, m=m, lo=lo, back=back: uv_front(max(-0.158, min(0.158, m[i][lo + k].x)), 1.150 + 0.02 * (1 - i / rows), back))
            g.light(vs, clean[:, lo:hi + 1] * (s, 1, 1))
        # Dobladillo con grosor: se ve que es una tela sobre otra. En la sisa lo tapa la manga.
        edge = m[-1]
        for lo, hi in ((0, round(n * 0.40)), (round(n * 0.76), n)):
            part = edge[lo:hi + 1]
            inward = [Vector((-q.x * 0.4, BODY_Y - q.y, 0)).normalized() for q in part]
            vs = g.grid([part, [q + Vector((0, 0, -0.0014)) + w * 0.0006 for q, w in zip(part, inward)], [q + w * 0.0026 + Vector((0, 0, 0.0004)) for q, w in zip(part, inward)]], "tela", b, lambda i, k: swatch("cloth"), bare=1.0)
            g.light(vs, [[-w for w in inward]] * 3)
        hems.append(edge)
    # Costura del medio, del cuello al pico.
    seam = [Vector((0.0012, q[1] - 0.0012, q[2])) for q in p[1:, 0]]
    g.tube(seam, 0.0006, "tela", lambda q, i, k: near(q), 5, 1.0, False, swatch("seam"))
    return hems


def ring_of(tree, z, centre, count, start=0.0):
    """Radio del cuerpo a la altura z, visto desde el eje."""
    out = []
    for k in range(count):
        a = start + k * math.tau / count
        way = Vector((math.sin(a), -math.cos(a), 0))
        hit = tree.ray_cast(Vector((0, centre, z)) + way * 0.5, -way, 0.5)[0]
        out.append((hit - Vector((0, centre, z))).length if hit else 0.05)
    return out


SKIRT_CHAINS = 8


VALLEYS = [  # Tablas de la falda: angulo, media abertura en el ruedo, hondura
    (0.165, 0.040, 0.022), (0.660, 0.070, 0.032), (1.215, 0.078, 0.034), (1.760, 0.070, 0.032), (2.290, 0.074, 0.034), (2.850, 0.066, 0.030),
    (3.420, 0.072, 0.032), (3.950, 0.066, 0.034), (4.520, 0.076, 0.032), (5.060, 0.070, 0.034), (5.590, 0.074, 0.032), (6.118, 0.040, 0.022)]


def skirt(rig, skin, g, tree):
    """Falda en A de paneles planos y tablas hondas, y un forro cerrado debajo."""
    rows = 24
    base = even(np.array(ring_of(tree, WAIST, BODY_Y, 72))[None, :, None], 3)[0, :, 0]
    rng = np.random.default_rng(8)

    def cone(a, t):
        i = (a % math.tau) / math.tau * 72
        k = int(i) % 72
        w = base[k] + (base[(k + 1) % 72] - base[k]) * (i - int(i)) + 0.0085
        return w + (0.276 + 0.006 * math.cos(2 * a) - w) * (0.86 * t ** 0.80 + 0.14 * t ** 2.2)
    centre = lambda t: BODY_Y + 0.022 * smooth(0, 0.7, t)

    def spot(a, t, r, dz=0.0):
        return Vector((math.sin(a) * r, centre(t) - math.cos(a) * r, WAIST + (HEM - WAIST) * t + dz))

    def point(a, t, inner=False):
        """Un punto liso de la falda (o del forro, que va por adentro de las tablas)."""
        r = cone(a, t)
        if inner:
            return spot(a, t * (1 - 0.045 * t), r - 0.008 - 0.038 * t)
        return spot(a, t, r * (0.9885 if t > 0.2 else 1))
    # Huesos: ocho cadenas de tres alrededor.
    chains = []
    for k in range(SKIRT_CHAINS):
        a = (k + 0.5) * math.tau / SKIRT_CHAINS
        c = Chain(f"falda_{k + 1}", [point(a, t, True) for t in (0.10, 0.38, 0.68, 0.99)], "Hips")
        c.make(rig)
        chains.append(c)
    near = Pull(skin, lambda p: abs(p.x) < 0.12 and 0.80 < p.z < 1.0)

    def pull(a, p):
        s = a / math.tau * SKIRT_CHAINS - 0.5
        i = math.floor(s)
        t = smooth(0, 1, s - i)
        out = {}
        up = smooth(0.840, 0.915, p.z)
        for j, w in ((i, 1 - t), (i + 1, t)):
            for n, x in chains[j % SKIRT_CHAINS](p).items():
                out[n] = out.get(n, 0) + x * w * (1 - up)
        if up:
            for n, x in near(p).items():
                out[n] = out.get(n, 0) + x * up
        best = sorted(out.items(), key=lambda e: -e[1])[:4]
        total = sum(w for _, w in best)
        return {n: w / total for n, w in best}
    a_of = lambda k, n: k * math.tau / n
    lining = [[point(a_of(k, 48), i / 10, True) for k in range(48)] for i in range(11)]
    g.grid(lining, "tela", lambda p, i, k: pull(a_of(k, 48), p), lambda i, k: swatch("lining"), True, dark=[[1.0] * 48] * 11, bare=1.0)
    # Cada panel tiene su caida: inclinacion del ruedo y un quiebre suave que baja de la cintura o sube del ruedo.
    count = len(VALLEYS)
    tilt = [rng.uniform(-0.006, 0.006) for _ in range(count)]
    crease = [(rng.uniform(0.30, 0.70), rng.uniform(0.35, 0.62), rng.uniform(0.0050, 0.0085), rng.uniform(-0.12, 0.12)) for _ in range(count)]
    sway = [(rng.uniform(-0.030, 0.030), rng.uniform(0, 6.3)) for _ in range(count)]
    steps = [0, 0.03, 0.14, 0.27, 0.40, 0.52, 0.64, 0.76, 0.88, 0.97, 1]
    lines, angles, dark = [], [], []
    for i in range(rows + 1):
        t = i / rows
        row, ang, shadow = [], [], []

        def valley(j):
            v, open_, deep = VALLEYS[j % count]
            amp, ph = sway[j % count]
            still = 0.25 if j % count in (0, count - 1) else 1.0
            return v + amp * still * math.sin(2.6 * t + ph) * t, open_ * (0.05 + 0.95 * t ** 1.15), 0.0016 + deep * t ** 0.75
        for j in range(count):
            v0, o0, d0 = valley(j - 1)
            v1, o1, d1 = valley(j)
            if v0 > v1:
                v0 -= math.tau
            a, b = v0 + o0, v1 - o1
            hem = lambda f: t ** 5 * (-0.0050 * abs(2 * f - 1) ** 2 + tilt[j] * (2 * f - 1))
            p, q = spot(a, t, cone(a, t)), spot(b, t, cone(b, t))
            mid, half_, size, lean = crease[j]
            for f in steps:
                c = a + (b - a) * f
                flat, round_ = p.lerp(q, f), spot(c, t, cone(c, t))
                x = flat.lerp(round_, 0.22 + 0.60 * (1 - t))
                push = 0.0
                if j:                                             # El panel del medio va liso por la botonadura.
                    where_ = (f - mid - lean * t) / 0.17
                    push = size * math.exp(-where_ ** 2) * (smooth(half_, 0.05, t) * 0.55 + smooth(half_, 1.0, t) * (1 if j % 2 else -0.6))
                out = Vector((math.sin(c), -math.cos(c), 0))
                row.append(x - out * push + Vector((0, 0, hem(f))))
                ang.append(c)
                shadow.append(0.0)
            # La tabla: una pared a cada lado y el fondo, todo en sombra.
            for f, k in ((-0.96, 0.10), (-0.88, 1.0), (0.88, 1.0), (0.96, 0.10)):
                c = v1 + o1 * f
                row.append(spot(c, t, cone(c, t) - d1 * k, 0.010 * t ** 5 * k))
                ang.append(c)
                shadow.append(1.0)
        lines.append(row)
        angles.append(ang)
        dark.append(shadow)
    cols = len(lines[0])
    per = len(steps) + 4
    clean = facing(lines, True, (0, BODY_Y, 0.8), [k // per * 2 + (k % per >= len(steps)) for k in range(cols)])
    # Dos mitades, para que el uv no cruce la costura de atras.
    first = angles[0]
    split = min(range(cols), key=lambda k: abs(first[k] - math.pi))

    def half_grid(idx, back):
        def uv(i, k):
            a = math.remainder(angles[i][idx[k]], math.tau)
            if abs(a) > 3.0:
                a = abs(a) * back
            return uv_skirt(max(-0.81, min(0.81, a * cone(0, i / rows))), WAIST + (HEM - WAIST) * i / rows)
        vs = g.grid([[row[k] for k in idx] for row in lines], "vestido", lambda p, i, k: pull(angles[i][idx[k]] % math.tau, p), uv, dark=[[row[k] for k in idx] for row in dark], bare=[[row[k] for k in idx] for row in dark])
        g.light(vs, clean[:, idx])
    front = min(range(cols), key=lambda k: abs(first[k]))
    half_grid([*range(front, split + 1)], 1)
    half_grid([*range(split, cols), *range(0, front + 1)], -1)
    # Dobladillo: vuelve hacia adentro para que la tela tenga grosor.
    hem = [lines[-1], [p + Vector((-math.sin(a), math.cos(a), 0)) * 0.0022 + Vector((0, 0, -0.0008)) for p, a in zip(lines[-1], angles[-1])], [p + Vector((-math.sin(a), math.cos(a), 0)) * 0.0040 + Vector((0, 0, 0.014)) for p, a in zip(lines[-1], angles[-1])]]
    g.grid(hem, "tela", lambda p, i, k: pull(angles[-1][k] % math.tau, lines[-1][k]), lambda i, k: swatch("cloth"), True, dark=[dark[-1], dark[-1], [1.0] * cols], bare=1.0)
    # Cinta de la cintura, finita: la tela hace bolsa encima.
    band = [[spot(a_of(k, 72), 0.0, cone(a_of(k, 72), 0.0) + d, h) for k in range(72)] for d, h in ((-0.003, 0.0060), (0.0010, 0.0050), (0.0010, -0.0050), (-0.003, -0.0060))]
    g.grid(band, "tela", lambda p, i, k: near(p), lambda i, k: swatch("cloth"), True)
    return point, pull


TIE_X = 0.288


def where(x):
    """Del brazo base al brazo corto; el volado despues del lazo es un poco mas largo."""
    return float(arm_x(min(x, TIE_X))) + max(0.0, x - TIE_X) * 1.11


def sleeves(rig, skin, g):
    """Manga simulada: nace fruncida en el hombro, cae, hace bolsa sobre la cinta y abre en un volado."""
    joint, elbow = rig.data.bones["UpperArm_L"].head_local, rig.data.bones["LowerArm_L"].head_local
    n, puff, cuff = 46, 15, 6
    near = Pull(skin, lambda p: p.x > 0.05 and p.z > 0.98)
    tie, end = where(TIE_X), where(0.385)

    def pull(p):
        x = p[0]
        arm = smooth(elbow.x - 0.022, elbow.x + 0.022, x)
        out = {"UpperArm_L": 1 - arm, "LowerArm_L": arm}
        body = 1 - smooth(0.088, 0.128, x)
        if body > 0:
            out = {b: w * (1 - body) for b, w in out.items()}
            for b, w in near(Vector(p)).items():
                out[b] = out.get(b, 0) + w * body
        return {b: w for b, w in sorted(out.items(), key=lambda e: -e[1])[:4] if w > 0.004}
    # Posicion inicial en la pose base, y el molde: mas ancho y mas largo que el lugar que ocupa.
    rows, flat = [], []
    rng = np.random.default_rng(4)
    along = 0.0
    for i in range(puff + 2 + cuff):
        if i <= puff:
            t = i / puff
            x = 0.086 + (tie - 0.0045 - 0.086) * t
            r = 0.0425 + 0.0125 * smooth(0.0, 0.75, t) if i < puff else 0.0310
            wide, step = 0.0590 + 0.0110 * smooth(0, 0.8, t), (tie - 0.0045 - 0.086) / puff * (1.05 + 0.16 * smooth(0.4, 1.0, t))
        elif i == puff + 1:
            x, r, wide, step = tie + 0.0045, 0.0310, 0.0500, 0.009
        else:
            t = (i - puff - 1) / cuff
            x = tie + 0.0045 + (end - tie - 0.0045) * t
            r, wide, step = 0.034 + 0.038 * t ** 0.8, 0.0500 + 0.0300 * t, (end - tie) / cuff * 1.04
        along += step if i else 0
        cy = joint.y + (elbow.y - joint.y) * min(1.2, (x - joint.x) / (elbow.x - joint.x))
        row, cut = [], []
        for k in range(n):
            a = k * math.tau / n
            lean = -0.012 * math.cos(a) * max(0.0, 1 - i / 3)                # La sisa sigue al hombro.
            # Pliegues largos: nacen en el fruncido, giran apenas y se abren hacia la mitad.
            turn = a + 0.35 * t
            crest = 0.60 * math.cos(8 * turn + 0.7) + 0.40 * math.cos(5 * turn + 2.1)
            deep = 0.0085 * math.sin(math.pi * min(1, 0.12 + t * 0.88)) ** 0.5 if 0 < i < puff else 0.0060 * t if i > puff + 1 else 0.0
            w = r + deep * crest
            row.append((x + lean, cy - math.sin(a) * w, joint.z + math.cos(a) * w))
            # La copa de la manga: arriba del hombro sobra mas tela que en la axila.
            head = 0.020 * max(0.0, math.cos(a)) * smooth(0, 5, i) if i <= puff else 0.020 * max(0.0, math.cos(a))
            cut.append((along + head, -math.sin(a) * wide, math.cos(a) * wide))
        rows.append(row)
        flat.append(cut)
    flat_pts = [p for row in rows for p in row]
    bones = [pull(p) for p in flat_pts]
    pose(rig, DOWN)
    moves = bone_moves(rig)
    start = skin_with(moves, flat_pts, bones)
    # Cuerpo en la misma pose, para que la tela se apoye.
    ids = [v.index for v in skin.data.vertices if v.co.x > -0.02 and v.co.z > 0.85]
    new = {v: j for j, v in enumerate(ids)}
    solid_ = bpy.data.meshes.new("brazo")
    solid_.from_pydata([tuple(p) for p in skin_with(moves, [skin.data.vertices[v].co for v in ids], [weights(skin, v) for v in ids])], [], [[new[v] for v in p.vertices] for p in skin.data.polygons if all(v in new for v in p.vertices)])
    arm = bpy.data.objects.new("brazo", solid_)
    bpy.context.scene.collection.objects.link(arm)
    total = len(rows)
    faces = [(i * n + k, i * n + (k + 1) % n, (i + 1) * n + (k + 1) % n, (i + 1) * n + k) for i in range(total - 1) for k in range(n)]
    pins = [k for k in range(n)] + [i * n + k for i in (puff, puff + 1) for k in range(n)]
    done = drape(start, [p for row in flat for p in row], faces, pins, arm, bend=0.10, gravity=1.0, quality=14)
    bpy.data.objects.remove(arm, do_unlink=True)
    q = finer(done.reshape(total, n, 3))
    calm = even(q, 5, True, (0,))                                     # La costura de la sisa va prolija.
    for i in range(7):
        q[i] = calm[i] + (q[i] - calm[i]) * smooth(1, 7, i)
    fine = finer(rows)
    bones = [pull(p) for p in fine.reshape(-1, 3)]
    n, puff, total = n * 2, puff * 2, total * 2 - 1
    axis_ = q.mean(1, keepdims=True)
    dark = valleys(q, True, 30, 0.0016, 0.0030, axis_)
    dark = even(dark[:, :, None], 3)[:, :, 0]
    clean = facing(even(q, 16, True, (puff, puff + 2)), True, axis_)
    print("MANGA tela mm: ancho", [round(float(np.ptp(row[:, 0]) * 1000)) for row in q[::4]], "alto", [round(float(row[:, 2].mean()), 3) for row in q[::4]])
    back = skin_with(moves, q.reshape(-1, 3), bones, True).reshape(total, n, 3)
    # Las normales vuelven a la pose base con el mismo giro de sus huesos.
    tips = skin_with(moves, (q + clean * 0.001).reshape(-1, 3), bones, True).reshape(total, n, 3) - back
    clean = tips / np.linalg.norm(tips, axis=2, keepdims=True)
    wall = facing(even(back, 1, True, (total - 1,)), True, back.mean(1, keepdims=True))
    pose(rig, {})
    swap = lambda w, s: w if s > 0 else {b[:-2] + "_R" if b.endswith("_L") else b[:-2] + "_L" if b.endswith("_R") else b: k for b, k in w.items()}
    for s, letter in ((1, "L"), (-1, "R")):
        m = [[Vector((p[0] * s, p[1], p[2])) for p in row] for row in back]
        b = lambda p, i, k, s=s: swap(bones[i * n + k], s)
        vs = g.grid(m, "vestido", b, lambda i, k: uv_sleeve(k / n, i / (total - 1)), True, dark=dark, flip=s < 0, bare=[[1.0 if i < 2 else 0.0] * n for i in range(total)])
        g.light(vs, clean * (s, 1, 1))
        # Reves del volado: se ve al mirar desde abajo o con el brazo levantado.
        first = puff + 2
        inside = [[p - Vector(w * (s, 1, 1)) * (0.0003 if i == total - 1 - first else 0.0022) for p, w in zip(row, wall[first + i])] for i, row in enumerate(m[first:])]
        vs = g.grid(inside, "tela", lambda p, i, k, b=b: b(p, i + first, k), lambda i, k: swatch("lining"), True, dark=[[0.6] * n] * len(inside), bare=1.0)
        g.light(vs, -wall[first:] * (s, 1, 1))
        # Cinta y mono, del lado de afuera del brazo.
        hold = {"UpperArm_" + letter: 0.75, "LowerArm_" + letter: 0.25}
        cy = joint.y + (elbow.y - joint.y) * (tie - joint.x) / (elbow.x - joint.x)
        g.tube([Vector((tie * s, cy - math.sin(a) * 0.0318, joint.z + math.cos(a) * 0.0318)) for a in [k * math.tau / 28 for k in range(28)]], 0.0030, "tela", hold, 8, 1.0, True, swatch("bow_w"), up=lambda i, s=s: (s, 0, 0.001))
        bow(g, (tie * s, cy - 0.006, joint.z + 0.0350), (0, -1, 0), (-s, 0, 0), (0, 0, 1), 0.032, "tela", swatch("bow_w"), swatch("bow_w"), hold, 2.5, None, 0.35, 0.50, 0.40)


def collar(rig, skin, g):
    """Cuello mao: una banda pareja alrededor del cuello, cerrada adelante con las puntas redondeadas."""
    neck = rig.data.bones["Neck"]
    near = Pull(skin, lambda p: abs(p.x) < 0.09 and p.z > 1.08)
    body = tree_of([skin], lambda c: abs(c.x) < 0.12 and c.z > 1.0)
    n, tall, cy = 56, 7, neck.head_local.y - 0.006
    turns, radii, lows, outer = [], [], [], [[] for _ in range(tall + 1)]

    def reach(way, z):
        hit = body.ray_cast(Vector((0, cy, z)) + way * 0.2, -way, 0.2)[0]
        return (hit - Vector((0, cy, z))).length if hit else 0.040
    band = lambda a: (1.1370 - 0.0100 * (0.5 + 0.5 * math.cos(a)), 1.1670 - 0.0120 * (0.5 + 0.5 * math.cos(a)))
    ways = [Vector((math.sin(k / n * math.tau), -math.cos(k / n * math.tau), 0)) for k in range(n)]
    size = np.array([[reach(w, band(k / n * math.tau)[0] + (band(k / n * math.tau)[1] - band(k / n * math.tau)[0]) * i / tall) for k, w in enumerate(ways)] for i in range(tall + 1)])
    print("CUELLO radio mm adelante/costado/atras", [[round(float(row[k]) * 1000, 1) for k in (0, 4, n // 4, n // 2)] for row in size])
    size = np.minimum(size, size[-1] + 0.012)                      # Que el hombro no ensanche el pie.
    size = np.maximum(size, even(size[:, :, None], 5)[:, :, 0]) + np.linspace(0.0060, 0.0048, tall + 1)[:, None]
    size = even(size[:, :, None], 3)[:, :, 0]
    for k in range(n + 1):
        a = k / n * math.tau
        low, high = band(a)
        turns.append(a)
        radii.append(size[0, k % n])
        lows.append(low)
        u = a / math.pi - 1                                        # -1 y 1 son las dos puntas de adelante.
        corner = smooth(0.90, 1.0, abs(u))
        for i in range(tall + 1):
            t = i / tall
            turn = u * (math.pi - 0.012 - 0.055 * t ** 2 - 0.10 * smooth(0.6, 1.0, t) * corner) + math.pi
            q = size[i, k % n]
            outer[i].append(Vector((math.sin(turn) * q, cy - math.cos(turn) * q, low + (high - low) * t - 0.0050 * corner ** 3 * t ** 2)))
    inner = [[Vector((p.x * 0.955, cy + (p.y - cy) * 0.955, p.z)) for p in row] for row in outer]
    b = lambda p, i, k: near(p)
    paint = lambda i, k: swatch("collar")
    g.grid(outer, "tela", b, paint)
    g.grid(inner, "tela", b, paint, flip=True)
    g.grid([outer[-1], inner[-1]], "tela", b, paint)
    for k in (0, n):
        g.grid([[r[k] for r in outer], [r[k] for r in inner]], "tela", b, paint)
    return turns, radii, lows, cy


def front_of(tree, x, z, off=0.0):
    p = tree.ray_cast(Vector((x, -0.6, z)), Vector((0, 1, 0)))[0]
    return p + Vector((0, -off, 0)) if p else Vector((x, -0.1, z))


def trims(rig, skin, g, body_tree, point, pull):
    near = Pull(skin, lambda p: abs(p.x) < 0.12 and p.z > 0.85)
    top, low, half = YOKE
    # Mono del pecho: dos lazos y dos puntas largas que apoyan en la tela.
    at = front_of(body_tree, 0, low - 0.006, 0.0055)
    hold = {"Chest": 1.0}
    bow(g, at, (1, 0, 0), (0, 0, 1), (0, -1, 0), 0.046, "tela", swatch("bow_w"), swatch("bow_w"), hold, 0.25, None, 0.42, 0.46, 0.20)
    for s, long in ((1, 0.078), (-1, 0.070)):
        path = []
        for i in range(8):
            t = i / 7
            x, z = s * (0.003 + 0.024 * t ** 0.85 + 0.0025 * math.sin(4.2 * t)), low - 0.009 - long * t
            path.append(front_of(body_tree, x, z, 0.0060 - 0.0030 * smooth(0, 0.4, t) + 0.0012 * math.sin(6 * t)))
        lean = [Vector((1, 0, 0.32 * s * smooth(0.1, 0.6, i / 7) + (0.55 * s if i == 7 else 0))) for i in range(8)]
        strip(g, path, lean, [0.0065 + 0.0065 * smooth(0, 0.35, i / 7) for i in range(8)], "tela", lambda p, *_: near(p), swatch("bow_w"), 0.0007)
    # Botones: los del pecho y los de la falda.
    def button(p, way, bone):
        turn = way.to_track_quat("Z", "Y").to_matrix()
        g.ball((0.0043, 0.0043, 0.0018), p, "tela", bone, 12, turn, swatch("button"))
        for d in (-1, 1):
            g.ball((0.0007, 0.0007, 0.0004), p + way * 0.0018 + turn @ Vector((0.0012 * d, 0, 0)), "linea", bone, 6, turn, swatch("crease"))
    for z in (1.030, 0.985, 0.940):
        p = front_of(body_tree, 0, z, 0.0012)
        button(p, Vector((0, -1, 0)), near(p))
    for z in (0.880, 0.825, 0.765, 0.698, 0.630, 0.560, 0.500):
        t = (z - WAIST) / (HEM - WAIST)
        p, q = point(0, t), point(0, min(1, t + 0.02))
        way = Vector((0, (q - p).z, -(q - p).y)).normalized()
        way = way if way.y < 0 else -way
        button(p + way * 0.0014, way, pull(0.0, p))


def legs(rig, skin):
    """Medias con el borde doblado y pantaloncito blanco debajo de la falda."""
    under = tailor(skin, "Pantaloncito", "tela", lambda p: 0.560 < p.z < 0.90 and abs(p.x) < 0.2, lambda p: 0.0050 + 0.0030 * smooth(0.66, 0.57, p.z), 2, [((0, 0, 0.560), (0, 0, 1)), ((0, 0, 0.90), (0, 0, 1))])
    solid(under, "sock")
    socks = tailor(skin, "Medias", "tela", lambda p: p.z < 0.128 and abs(p.x) < 0.2, lambda p: 0.0030, 3, [((0, 0, 0.128), (0, 0, 1))])
    # Los dedos no se marcan en la media.
    co = coords(socks.data.vertices)
    solid(socks, "sock")
    g = Maker("Bordes")
    for s, letter in ((1, "L"), (-1, "R")):
        tree = tree_of([skin], lambda c, s=s: 0 < c.x * s < 0.2 and c.z < 0.4)
        pts = [v.co for v in skin.data.vertices if v.co.x * s > 0 and abs(v.co.x) < 0.2 and abs(v.co.z - 0.115) < 0.012]
        c = sum(pts, Vector()) / len(pts)
        rows = []
        for z, off in ((0.128, 0.0020), (0.1335, 0.0060), (0.1330, 0.0095), (0.127, 0.0118), (0.112, 0.0118), (0.098, 0.0108), (0.0925, 0.0088), (0.0940, 0.0050), (0.100, 0.0020)):
            row = []
            for k in range(28):
                a = k * math.tau / 28
                way = Vector((math.sin(a), -math.cos(a), 0))
                hit = tree.ray_cast(Vector((c.x, c.y, min(z, 0.128))) + way * 0.12, -way, 0.12)[0]
                r = (hit - Vector((c.x, c.y, hit.z))).length if hit else 0.02
                row.append(Vector((c.x, c.y, z)) + way * (r + off + 0.0005 * math.cos(14 * a)))
            rows.append(row)
        g.grid(rows, "tela", {"LowerLeg_" + letter: 0.85, "Foot_" + letter: 0.15}, lambda i, k: swatch("sock"), True)
    return under, socks, g.done()


def shoes(rig, socks):
    """Merceditas: puntera redonda, tira con hebilla, suela y taquito."""
    g = Maker("Zapatos")
    n = 40
    for s, letter in ((1, "L"), (-1, "R")):
        tree = tree_of([socks], lambda c, s=s: c.x * s > 0)
        foot = np.array([v.co[:] for v in socks.data.vertices if v.co.x * s > 0 and v.co.z < 0.05])
        y_toe, y_heel = foot[:, 1].min() - 0.0065, foot[:, 1].max() + 0.0050
        ball = foot[foot[:, 1] < y_toe + 0.075]
        cx = (ball[:, 0].min() + ball[:, 0].max()) / 2
        w_ball = (ball[:, 0].max() - ball[:, 0].min()) / 2 + 0.0045
        back = foot[foot[:, 1] > y_heel - 0.045]
        hx, w_heel = (back[:, 0].min() + back[:, 0].max()) / 2, (back[:, 0].max() - back[:, 0].min()) / 2 + 0.0042
        ym, half = (y_toe + y_heel) / 2, (y_heel - y_toe) / 2

        def plan(a, more=0.0):
            """Contorno de la suela; a = 0 en la punta."""
            c, d = math.cos(a), math.sin(a)
            y = ym - math.copysign(abs(c) ** 0.92, c) * (half + more)
            f = (y - y_toe) / (y_heel - y_toe)
            w = np.interp(f, [0, 0.14, 0.32, 0.60, 0.82, 1.0], [w_ball * 0.98, w_ball, w_ball, w_heel * 0.98, w_heel, w_heel])
            mid = np.interp(f, [0, 0.30, 0.70, 1.0], [cx - 0.002 * s, cx, hx, hx])
            return Vector((mid + math.copysign(abs(d) ** 0.80, d) * (w + more), y, 0))
        z0, vamp = 0.0205, y_toe + 0.062

        def mouth(a):
            """Borde de la boca del zapato: baja a los costados, sube en el talon."""
            c, d = math.cos(a), math.sin(a)
            y = np.interp(c, [-1, 1], [y_heel - 0.0035, vamp])
            f = (y - y_toe) / (y_heel - y_toe)
            w = np.interp(f, [0.3, 0.60, 0.82, 1.0], [w_ball * 0.86, w_heel * 1.02, w_heel * 0.99, w_heel * 0.96])
            mid = np.interp(f, [0.3, 0.70, 1.0], [cx, hx, hx])
            z = np.interp(c, [-1, -0.7, 0.0, 0.7, 1], [0.0665, 0.0560, 0.0445, 0.0440, 0.0470])
            return Vector((mid + math.copysign(abs(d) ** 0.86, d) * w, y, z))

        def bones(p, *_):
            k = smooth(y_toe + 0.078, y_toe + 0.052, p.y)
            return {"Foot_" + letter: 1 - k, "Toe_" + letter: k}
        rows = []
        for i in range(10):
            t = i / 9 * math.pi / 2
            row = []
            for k in range(n):
                a = k * math.tau / n
                p, q = plan(a), mouth(a)
                bulge = 0.0030 * math.sin(2 * t)
                h, v = 1 - math.cos(t), math.sin(t)
                row.append(Vector((p.x + (q.x - p.x) * h, p.y + (q.y - p.y) * h, z0 + (q.z - z0) * v)) + Vector((p.x - cx, p.y - ym, 0)).normalized() * bulge)
            rows.append(row)
        for row in rows:
            for q in row:
                at, way, _, far = tree.find_nearest(q)
                if (q - at).dot(way) < 0.0032:
                    q += way * (0.0032 - (q - at).dot(way))
        rows.append([p + Vector(((cx - p.x) * 0.07, (ym - p.y) * 0.03, -0.0030)) for p in rows[-1]])
        rows.append([Vector((p.x, p.y, 0.030)) + Vector(((cx - p.x) * 0.10, (ym - p.y) * 0.05, 0)) for p in rows[-1]])
        dark, sole = swatch("shoe"), swatch("sole")
        g.grid(rows, "oscuro", bones, lambda i, k: dark if i < 10 else swatch("insole"), True)
        # Suela con vira, y taco.
        ring = lambda z, more: [Vector((p.x, p.y, z)) for p in (plan(k * math.tau / n, more) for k in range(n))]
        g.grid([ring(z0 + 0.0025, 0.0005), ring(z0 + 0.0015, 0.0034), ring(z0 - 0.0045, 0.0034), ring(z0 - 0.0060, 0.0022)], "oscuro", bones, lambda i, k: sole, True, (False, True))
        heel = [Vector((max(-1, min(1, (p.x - hx) / w_heel)) * w_heel * 0.97 + hx, max(p.y, y_heel - 0.052), 0)) for p in (plan(k * math.tau / n, 0.0022) for k in range(n))]
        g.grid([[Vector((p.x, p.y, z)) for p in heel] for z in (z0 - 0.005, GROUND)], "oscuro", {"Foot_" + letter: 1.0}, lambda i, k: sole, True, (False, True))
        front_sole = [Vector((p.x, min(p.y, y_toe + 0.098), 0)) for p in (plan(k * math.tau / n, 0.0018) for k in range(n))]
        g.grid([[Vector((p.x, p.y, z)) for p in front_sole] for z in (z0 - 0.005, GROUND)], "oscuro", bones, lambda i, k: sole, True, (False, True))
        # Tira sobre el empeine.
        y = y_toe + 0.098
        path = []
        for k in range(13):
            a = -1.32 + 2.64 * k / 12
            way = Vector((math.sin(a), 0, math.cos(a)))
            start = Vector((hx * 0.6 + cx * 0.4, y + 0.004 * math.cos(a), 0.034))
            hit = tree.ray_cast(start + way * 0.12, -way, 0.12)[0]
            path.append((hit if hit else start + way * 0.03) + way * 0.0022)
        path = [Vector(p) for p, in [(q[:3],) for q in resample(curve(path, 3), 16)[0]]]
        strip(g, path, [(0, -1, 0.35 * 0)] * len(path), [0.0125] * len(path), "oscuro", {"Foot_" + letter: 1.0}, dark, 0.0013)
        # Hebilla del lado de afuera.
        i = 14 if s > 0 else 2
        p, q = path[i], path[i - 1] if s > 0 else path[i + 1]
        up = (q - p).normalized()
        out = Vector((0, -1, 0)).cross(up) * (1 if Vector((0, -1, 0)).cross(up).x * s > 0 else -1)
        c = p + out * 0.0032
        frame = [c + up * u * 0.0062 + Vector((0, v * 0.0078, 0)) for u, v in ((1, 1), (1, 0), (1, -1), (0, -1), (-1, -1), (-1, 0), (-1, 1), (0, 1))]
        g.tube(frame, 0.0011, "tela", {"Foot_" + letter: 1.0}, 6, 1.0, True, swatch("metal"), up=lambda i, o=out: o)
        g.tube([c + up * 0.006, c - up * 0.006], 0.0008, "tela", {"Foot_" + letter: 1.0}, 6, 1.0, False, swatch("metal"), up=out)
    return g.done()


def trim_skin(skin, socks):
    """Saca la piel que queda siempre tapada, y la parte de la media dentro del zapato."""
    c = np.array([p.center[:] for p in skin.data.polygons])
    x, z = np.abs(c[:, 0]), c[:, 2]
    hidden = (z < 0.112) & (x < 0.2)
    hidden |= (z > 0.590) & (z < 1.070) & (x < 0.2)
    hidden |= (x > 0.117) & (x < where(0.262)) & (z > 1.0)
    hidden |= (z >= 1.070) & (z < 1.122) & (x < 0.125) & ((c[:, 1] > -0.030) | (x > 0.062))
    hidden |= (z >= 1.070) & (z < 1.079) & (x < 0.125)
    hidden |= (z >= 1.079) & (z < 1.143) & (x > 0.050) & (x < 0.125)
    hidden |= (z >= 1.116) & (z < 1.143) & (x < 0.125)
    delete_faces(skin, np.nonzero(hidden)[0])
    t = np.array([min(v.co.y for v in socks.data.vertices)])
    s = np.array([p.center[:] for p in socks.data.polygons])
    delete_faces(socks, np.nonzero((s[:, 2] < 0.036) | (s[:, 1] < t[0] + 0.050))[0])


def build(rig, face, skin):
    g = Maker("Tela")
    foot = collar(rig, skin, g)
    lines = bodice(skin, g)
    yoke(skin, g, foot)
    n = len(lines[0])
    tree = BVHTree.FromPolygons([tuple(p) for row in lines for p in row], [(i * n + k, i * n + (k + 1) % n, (i + 1) * n + (k + 1) % n, (i + 1) * n + k) for i in range(len(lines) - 1) for k in range(n)])
    point, pull = skirt(rig, skin, g, tree_of([skin], lambda c: abs(c.x) < 0.13))
    sleeves(rig, skin, g)
    trims(rig, skin, g, tree, point, pull)
    dress = g.done(recalc=True)
    dress.name = dress.data.name = "Vestido"
    ink_folds(dress)
    under, socks, cuffs = legs(rig, skin)
    feet = shoes(rig, socks)
    trim_skin(skin, socks)
    toy = conejo.build(rig)
    low = join([socks, cuffs, under], "Medias")
    down = Matrix.Translation((0, 0, -GROUND))
    for o in [o for o in bpy.data.objects if o.type == "MESH"]:
        if o.data.shape_keys:
            o.data.transform(down, shape_keys=True)
        else:
            o.data.transform(down)
    rig.data.transform(down)
    return [dress, low, feet, toy]
