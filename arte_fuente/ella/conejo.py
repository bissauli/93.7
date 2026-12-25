"""El conejo de peluche: cuelga de una oreja, agarrada en el puno derecho.

En la pose de reposo el brazo esta horizontal, asi que el conejo se modela "acostado": su arriba es +X.
Al bajar el brazo queda colgando."""
import math
import numpy as np
from mathutils import Matrix, Vector
from kit import *
from paint import swatch
from pelo import Chain, bow

SIZE, TILT = 1.06, math.radians(-12)


def build(rig):
    g = Maker("Conejo")
    fist = rig.data.bones["MiddleProximal_R"].head_local + Vector((-0.002, 0, -0.030))
    turn = Matrix(((0, 0, 1), (0, 1, 0), (-1, 0, 0))) @ Matrix.Rotation(TILT, 3, "Y")
    root = Vector((0.030, 0.0, 0.052))                                # La oreja agarrada es la de su lado; la suelta cae hacia afuera.
    top = fist + Vector((-0.118, 0.046, -0.002))
    centre = top - turn @ (root * SIZE)
    P = lambda *v: centre + turn @ (Vector(v) * SIZE)
    W = lambda *v: turn @ Vector(v)
    fur, inner, line, dark = (swatch(n) for n in ("plush", "plush_in", "plush_line", "plush_eye"))
    # Huesos.
    spine = Chain("conejo", [fist + Vector((-0.004, 0.034, 0)), top, P(0, 0, -0.052), P(0, 0, -0.185)], "Hand_R")
    spine.make(rig)
    grab, head, body = spine.names
    limbs = {}
    for s, k in ((1, "L"), (-1, "R")):
        limbs["mano", s] = Chain(f"conejo_mano_{k}", [P(0.036 * s, 0, -0.074), P(0.078 * s, -0.010, -0.138)], body)
        limbs["pata", s] = Chain(f"conejo_pata_{k}", [P(0.028 * s, 0, -0.176), P(0.046 * s, -0.012, -0.268)], body)
    flop = Chain("conejo_oreja", [P(-0.034, 0, 0.050), P(-0.088, -0.003, 0.034), P(-0.099, -0.006, -0.030), P(-0.088, -0.008, -0.118)], head)
    for c in (*limbs.values(), flop):
        c.make(rig)
    # Cabeza y cuerpo.
    big = lambda *r: tuple(x * SIZE for x in r)
    g.ball(big(0.069, 0.060, 0.059), P(0, 0, 0), "tela", head, 28, turn, fur, lambda v: Vector((v.x * (1 - 0.13 * v.z), v.y * (1 - 0.06 * v.z), v.z)))
    g.ball(big(0.050, 0.043, 0.074), P(0, 0, -0.118), "tela", lambda p: {body: 1.0}, 24, turn, fur, lambda v: Vector((v.x * (1 - 0.30 * v.z), v.y * (1 - 0.30 * v.z), v.z)))
    # Brazos y piernas: rellenos, mas gordos en la punta.
    for (kind, s), c in limbs.items():
        if kind == "mano":
            path = [(0.026, 0, -0.066), (0.042, -0.001, -0.080), (0.058, -0.004, -0.104), (0.070, -0.008, -0.126), (0.077, -0.010, -0.141), (0.080, -0.011, -0.150)]
            radii = [0.012, 0.0165, 0.0195, 0.0215, 0.0185, 0.0080]
        else:
            path = [(0.022, 0, -0.160), (0.029, -0.002, -0.180), (0.037, -0.006, -0.212), (0.044, -0.010, -0.244), (0.047, -0.012, -0.266), (0.048, -0.013, -0.277)]
            radii = [0.018, 0.0240, 0.0265, 0.0290, 0.0255, 0.0130]
        line_, _ = resample(curve([(*p, r) for p, r in zip(path, radii)], 4), 12)
        g.tube([P(q[0] * s, q[1], q[2]) for q in line_], [q[3] * SIZE for q in line_], "tela", lambda p, i, k, c=c: {c.names[0]: smooth(0, 4, i), body: 1 - smooth(0, 4, i)}, 14, 1.0, False, fur, W(0, -1, 0))
        if kind == "pata":                                              # Plantita clara.
            way = Vector((0.12 * s, -0.10, -1)).normalized()
            t2 = turn @ way.to_track_quat("Z", "Y").to_matrix()
            g.ball(big(0.0190, 0.0190, 0.0060), P(0.0480 * s, -0.0130, -0.2745), "tela", c.names[0], 16, t2, inner)

    def ear(points, widths, thick, bone, face, count=20):
        """Oreja chata: por delante clara, con borde del color del cuerpo."""
        q, _ = resample(curve([(*p, w, t) for p, w, t in zip(points, widths, thick)], 5), count)
        rows = []
        for i in range(count):
            p = Vector(q[i][:3])
            along = (Vector(q[min(count - 1, i + 1)][:3]) - Vector(q[max(0, i - 1)][:3])).normalized()
            f = Vector(face(i / (count - 1)))
            side = along.cross(f).normalized()
            f = side.cross(along).normalized()
            w, h = q[i][3], q[i][4]
            row = []
            for x, z in ((-1, 0), (-0.86, 0.72), (-0.70, 0.66), (-0.35, 0.42), (0, 0.34), (0.35, 0.42), (0.70, 0.66), (0.86, 0.72), (1, 0), (0.72, -0.80), (0.25, -1.0), (-0.25, -1.0), (-0.72, -0.80)):
                row.append(p + side * x * w + f * z * h)
            rows.append(row)
        g.grid(rows, "tela", bone, lambda i, k: inner if 2 <= k <= 6 and 0 < i < count - 2 else fur, True, (True, True))
    # Oreja libre, caida.
    pts = [(0.026, 0, 0.044), (0.042, 0.000, 0.064), (0.066, -0.002, 0.066), (0.088, -0.004, 0.040), (0.099, -0.006, -0.005), (0.101, -0.008, -0.055), (0.095, -0.009, -0.098), (0.088, -0.009, -0.122)]
    ear([P(-p[0], *p[1:]) for p in pts], [x * SIZE for x in (0.013, 0.018, 0.023, 0.027, 0.030, 0.0305, 0.024, 0.006)], [x * SIZE for x in (0.010, 0.010, 0.009, 0.008, 0.008, 0.008, 0.007, 0.004)],
        lambda p, i, k: flop(p), lambda t: W(0.45 - 0.1 * t, -1, 0))
    # Oreja agarrada: pasa por el puno y asoma la punta adelante.
    path = [P(0.026, 0, 0.044), top, fist + Vector((-0.080, 0.050, -0.002)), fist + Vector((-0.044, 0.052, 0)), fist + Vector((-0.012, 0.042, 0)), fist + Vector((0.000, 0.020, 0)), fist + Vector((0.000, -0.012, 0)), fist + Vector((-0.004, -0.036, -0.002)), fist + Vector((-0.022, -0.054, -0.007)), fist + Vector((-0.044, -0.060, -0.010))]
    ear(path, [x * SIZE for x in (0.013, 0.019, 0.025, 0.024, 0.015, 0.0095, 0.0095, 0.0150, 0.0170, 0.005)], [x * SIZE for x in (0.010, 0.009, 0.008, 0.008, 0.008, 0.0085, 0.0085, 0.008, 0.006, 0.003)],
        lambda p, i, k: {grab: 1 - smooth(3, 0, i), head: smooth(3, 0, i)} if i < 9 else {grab: smooth(12, 9, i), "Hand_R": 1 - smooth(12, 9, i)},
        lambda t: Vector((0, -1, 0)).lerp(Vector((-0.4, 0, -1)), smooth(0.40, 0.60, t)))
    # Cara: ojos de boton, hociquito bordado y costura.
    skull = lambda x, z: -0.060 * math.sqrt(max(0, 1 - (x / 0.069) ** 2 - (z / 0.059) ** 2))
    for s in (-1, 1):
        x, z = 0.0275 * s, 0.002
        way = Vector((x / 0.069 ** 2, skull(x, z) / 0.060 ** 2, z / 0.059 ** 2)).normalized()
        t2 = turn @ way.to_track_quat("Z", "Y").to_matrix()
        at = P(x, skull(x, z), z)
        w2 = turn @ way
        g.ball(big(0.0098, 0.0098, 0.0030), at + w2 * 0.0012, "oscuro", head, 18, t2, dark)
        g.tube([at + w2 * 0.0032 + t2 @ Vector((math.cos(a), math.sin(a), 0)) * 0.0088 * SIZE for a in [k * math.tau / 20 for k in range(20)]], 0.0013, "oscuro", head, 6, 1.0, True, swatch("ribbon_in"), w2)
        for a in (0.78, 2.36):
            d = t2 @ Vector((math.cos(a), math.sin(a), 0)) * 0.0034
            g.tube([at + w2 * 0.0044 - d, at + w2 * 0.0050, at + w2 * 0.0044 + d], 0.0007, "tela", head, 5, 1.0, False, inner, w2)
    on = lambda x, z, lift=0.0006: P(x, skull(x, z) - lift, z)
    g.ball(big(0.0052, 0.0030, 0.0036), on(0, -0.0135), "oscuro", head, 12, turn, dark)
    for pts in ([(0, -0.016), (0, -0.0225)], [(0, -0.0225), (0.004, -0.0262), (0.0092, -0.0250), (0.0115, -0.0215)], [(0, -0.0225), (-0.004, -0.0262), (-0.0092, -0.0250), (-0.0115, -0.0215)]):
        g.tube([on(*p) for p in pts], 0.0009, "oscuro", head, 5, 1.0, False, line, W(0, -1, 0))
    g.tube([P(0, -0.0603 * math.cos(a), 0.0593 * math.sin(a)) for a in np.linspace(0.05, 2.9, 22)], 0.0007, "oscuro", head, 5, 1.0, False, line, W(1, 0, 0))
    belly = lambda t: P(0, -0.0433 * math.cos(t) * (1 - 0.30 * math.sin(t)), -0.118 + 0.0743 * math.sin(t))
    g.tube([belly(a) for a in np.linspace(-1.35, 0.85, 16)], 0.0007, "oscuro", body, 5, 1.0, False, line, W(1, 0, 0))
    # Cinta blanca.
    white = swatch("bow_w")
    g.tube([P(math.sin(a) * 0.0385, -math.cos(a) * 0.0350, -0.0600) for a in [k * math.tau / 24 for k in range(24)]], 0.0052, "tela", {head: 0.4, body: 0.6}, 6, 0.55, True, white, W(0, 0, 1))
    bow(g, P(0, -0.0415, -0.0610), W(1, 0, 0), W(0, 0, 1), W(0, -1, 0), 0.036, "tela", white, white, {head: 0.3, body: 0.7}, 1.75, None, 0.30, 0.62, 0.36)
    return g.done()
