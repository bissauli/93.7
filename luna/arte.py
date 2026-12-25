"""Dibuja letra.ttf, plantas.png, papel.png y el icono. Uso: python luna/arte.py  (numpy, opencv, fonttools)

plantas.png no lleva colores, los pone cada shader:
R = tinta, G = claro del relleno, B = 1 donde va el segundo color, A = lo que se ve.
"""
import os, sys
import cv2, numpy as np
from fontTools.fontBuilder import FontBuilder
from fontTools.pens.ttGlyphPen import TTGlyphPen

AQUI = os.path.dirname(os.path.abspath(__file__))
az = np.random.default_rng(93)
TAU = 2 * np.pi

def curva(p, n=14):
    """Catmull-Rom por los puntos."""
    p = np.asarray(p, float)
    if len(p) < 3:
        return np.linspace(p[0], p[-1], n)
    q = np.vstack([2 * p[0] - p[1], p, 2 * p[-1] - p[-2]])
    t = np.linspace(0, 1, n, endpoint=False)[:, None]
    s = [0.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t**2 + (3 * b - a - 3 * c + d) * t**3)
         for a, b, c, d in zip(q, q[1:], q[2:], q[3:])]
    return np.vstack(s + [p[-1:]])

def parejo(p, paso):
    p = np.asarray(p, float)
    l = np.concatenate([[0], np.cumsum(np.hypot(*np.diff(p, axis=0).T))])
    s = np.linspace(0, l[-1], max(int(l[-1] / paso), 2))
    return np.stack([np.interp(s, l, p[:, 0]), np.interp(s, l, p[:, 1])], 1)

def temblor(n, largo, cuanto):
    k = max(int(n / largo), 1) + 3
    return np.interp(np.linspace(0, k - 1, n), np.arange(k), az.normal(0, cuanto, k))

def grano(t, escala, s=0):
    r = np.random.default_rng(s).random((t // escala + 2, t // escala + 2)).astype(np.float32)
    return cv2.resize(r, (t, t), interpolation=cv2.INTER_CUBIC)

# ---------- plantas ----------
LADO = 512
S = LADO * 2
G1 = grano(S, 3, 1) * 0.6 + grano(S, 7, 2) * 0.4

class Hoja:
    """Una celda: (0,0) abajo al medio, y hacia arriba, 1 = alto de la celda."""
    def __init__(self):
        self.t, self.g, self.b, self.a = (np.zeros((S, S), np.float32) for _ in range(4))
    def px(self, p):
        p = np.asarray(p, float)
        return np.stack([(p[:, 0] + 0.5) * S, (1 - p[:, 1]) * S], 1)
    def masc(self, p):
        m = np.zeros((S, S), np.uint8)
        cv2.fillPoly(m, [np.round(p * 16).astype(np.int32)], 255, cv2.LINE_AA, 4)
        return m.astype(np.float32) / 255
    def llenar(self, p, claro=0.8, seg=0.0, caida=0.25):
        p = self.px(p)
        m = self.masc(p)
        y = np.linspace(0, 1, S)[:, None]
        y0, y1 = p[:, 1].min() / S, p[:, 1].max() / S
        c = claro * (1 - caida * np.clip((y - y0) / max(y1 - y0, 1e-3), 0, 1)) + (G1 - 0.5) * 0.10
        self.t *= 1 - m
        self.g = self.g * (1 - m) + c * m
        self.b = self.b * (1 - m) + seg * m
        self.a = np.maximum(self.a, m)
        return m
    def linea(self, p, w=5.0, dentro=None, afina=0.6, fuerza=1.0, tiembla=1.6):
        p = parejo(self.px(p), 2.5)
        n = len(p)
        p = p + np.stack([temblor(n, 14, tiembla), temblor(n, 14, tiembla)], 1)
        u = np.linspace(0, 1, n)
        g = w * (1 - afina * np.abs(2 * u - 1) ** 2.2) * (1 + temblor(n, 9, 0.22))
        m = np.zeros((S, S), np.uint8)
        for (x0, y0), (x1, y1), k in zip(p, p[1:], g):
            cv2.line(m, (int(x0 * 16), int(y0 * 16)), (int(x1 * 16), int(y1 * 16)), 255, max(int(round(k)), 1), cv2.LINE_AA, 4)
        m = m.astype(np.float32) / 255 * np.clip((G1 - 0.16) * 6, 0, 1) * fuerza
        if dentro is not None:
            m = m * dentro
        self.t = np.maximum(self.t, m)
        self.a = np.maximum(self.a, m)
    def forma(self, p, claro=0.8, seg=0.0, w=6.0, caida=0.25):
        m = self.llenar(p, claro, seg, caida)
        q = np.vstack([p, p[:3]]) + az.normal(0, 0.0015, 2) # la linea nunca cae justo sobre el color
        self.linea(q, w, afina=0.25)
        return m
    def rayar(self, m, ang, paso=0.012, w=2.4, lado=1.0, largo=0.12, cuanto=0.8, centro=None):
        """Rayitas a lapiz, mas juntas hacia un lado de la forma."""
        ys, xs = np.nonzero(m > 0.5)
        if len(xs) == 0: return
        x0, x1 = xs.min() / S - 0.5, xs.max() / S - 0.5
        y0, y1 = 1 - ys.max() / S, 1 - ys.min() / S
        d = np.array([np.cos(ang), np.sin(ang)])
        for _ in range(int((x1 - x0) * (y1 - y0) / paso / largo * cuanto) + 4):
            u = az.random() ** 1.8
            x = x1 - u * (x1 - x0) if lado > 0 else x0 + u * (x1 - x0)
            y = az.uniform(y0, y1)
            l = largo * az.uniform(0.35, 1.0)
            c = np.array([x, y])
            self.linea(curva([c - d * l / 2, c + az.normal(0, 0.004, 2), c + d * l / 2], 6), w * az.uniform(0.7, 1.2), m, 0.9, 0.85)

def tallo(a, b, comba, n=16):
    a, b = np.array(a, float), np.array(b, float)
    d = b - a
    return curva([a, (a + b) / 2 + np.array([-d[1], d[0]]) * comba, b], n)

def cinta(p, w0, w1=0.0, panza=0.0):
    """Poligono de una hoja o tallo de ancho variable alrededor de una curva."""
    d = np.gradient(p, axis=0)
    n = np.stack([-d[:, 1], d[:, 0]], 1) / np.maximum(np.hypot(*d.T), 1e-6)[:, None]
    u = np.linspace(0, 1, len(p))
    w = (w0 + (w1 - w0) * u + panza * np.sin(np.pi * u ** 0.8))[:, None] / 2
    return np.vstack([p + n * w, (p - n * w)[::-1]])

def espiral(c, r, vueltas, desde, sentido=1, n=70):
    u = np.linspace(0, 1, n)
    a = desde + sentido * vueltas * TAU * u
    k = r * (1 - u) ** 0.8 + r * 0.05
    return np.stack([c[0] + np.cos(a) * k, c[1] + np.sin(a) * k], 1)

def redondo(c, rx, ry, n=40, bulto=0.04):
    a = np.linspace(0, TAU, n, endpoint=False)
    k = 1 + bulto * np.sin(a * 3 + az.uniform(0, 6)) * 0.6 + bulto * np.sin(a * 5 + az.uniform(0, 6)) * 0.4
    return np.stack([c[0] + np.cos(a) * rx * k, c[1] + np.sin(a) * ry * k], 1)

def mata(h):
    for i in range(17):
        x = az.uniform(-0.10, 0.10)
        punta = np.array([x * 3.0 + az.uniform(-0.16, 0.16), az.uniform(0.42, 0.90)])
        p = tallo([x, 0.0], np.clip(punta, -0.44, 0.93), -np.sign(punta[0]) * az.uniform(0.05, 0.28))
        m = h.forma(cinta(p, 0.030, 0.003, 0.014), az.uniform(0.62, 0.95), 0.0, 4.2)
        if i % 3 == 0: h.linea(p[2:-3], 2.6, m)
    for x, y, l in [(-0.33, 0.52, -1), (0.31, 0.62, 1)]:
        p = np.vstack([tallo([x * 0.2, 0], [x, y], l * 0.22), espiral((x + l * 0.045, y), 0.045, 1.4, np.pi if l > 0 else 0, -l)])
        h.linea(p, 6)

def faroles(h):
    """Faroles de papel: gajos cerrados que cuelgan de tallos finos."""
    for x, y, r, l in [(-0.27, 0.70, 0.085, -1), (0.24, 0.80, 0.10, 1), (0.02, 0.55, 0.080, 1), (-0.13, 0.86, 0.070, -1), (0.34, 0.47, 0.065, 1), (-0.38, 0.40, 0.055, -1)]:
        p = np.vstack([tallo([x * 0.12, 0], [x - l * 0.05, y + r * 1.0], -l * 0.12), [[x - l * 0.02, y + r * 1.75], [x, y + r * 1.25]]])
        h.linea(curva(p[::3], 8), 5.5, afina=0.3)
        a = np.linspace(0, TAU, 60, endpoint=False)
        c = np.stack([x + np.sin(a) * r * (0.92 + 0.10 * np.abs(np.cos(a * 2.5))), y + np.cos(a) * r * 1.25], 1)
        m = h.forma(c, 0.92, 1.0 if r > 0.075 else 0.0, 6)
        for k in (-0.62, -0.22, 0.22, 0.62):
            t = np.linspace(-1, 1, 14)
            h.linea(np.stack([x + k * r * np.sqrt(np.maximum(1 - t ** 2, 0)) * 1.25, y + t * r * 1.2], 1), 3.2, m)
        h.rayar(m, 1.35, 0.010, 2.2, 1, 0.07, 0.9)
        for k in (-0.02, 0.0, 0.022):
            h.linea(np.array([[x + k * 0.4, y - r * 1.2], [x + k, y - r * 1.55]]), 3)
    for x in (-0.16, 0.12, 0.25):
        p = tallo([x * 0.2, 0], [x, 0.24], -np.sign(x) * 0.25)
        m = h.forma(cinta(p, 0.01, 0.004, 0.062), 0.70, 0.0, 4.5)
        h.linea(p, 2.6, m)

def helecho(h):
    for x, y, r, l in [(-0.20, 0.66, 0.135, -1), (0.21, 0.52, 0.10, 1), (0.05, 0.80, 0.075, 1)]:
        sube = tallo([x * 0.25, 0], [x - l * r * 0.05 + (0 if l > 0 else 0), y], l * 0.10, 22)
        eje = np.vstack([sube, espiral((x + l * r, y), r, 1.7, np.pi if l > 0 else 0, -l)[2:]])
        eje = parejo(eje, 0.006)
        n = int(len(eje) * 0.62)
        d = np.gradient(eje, axis=0)
        for k in range(8, n, 5): # hojitas hacia afuera
            nor = np.array([-d[k][1], d[k][0]]); nor /= np.hypot(*nor) + 1e-9
            largo = 0.055 * np.sin(np.pi * min(k / n + 0.12, 1)) + 0.018
            p = tallo(eje[k], eje[k] + nor * l * largo + d[k] * 3, 0.12, 6)
            h.forma(cinta(p, 0.006, 0.003, 0.020), 0.72 + 0.2 * (k % 2), 1.0, 3.2)
        m = h.forma(cinta(eje, 0.034, 0.012), 0.86, 0.0, 5.5)
        h.linea(eje[4:n], 2.4, m)

def paraguas(h):
    for x, y, r in [(-0.24, 0.62, 0.17), (0.20, 0.79, 0.19), (0.30, 0.42, 0.12), (-0.06, 0.40, 0.09)]:
        h.linea(tallo([x * 0.15, 0], [x, y], -np.sign(x) * 0.10), 6, afina=0.2)
        for a in np.linspace(0.10, np.pi - 0.10, 13):
            f = np.array([x + np.cos(a) * r, y + np.sin(a) * r * 0.72])
            h.linea(tallo([x, y], f, 0.05 * np.cos(a), 6), 3)
            m = h.forma(redondo(f, r * 0.105, r * 0.105, 16), 0.95, 1.0, 4)
        m = h.forma(redondo((x, y), r * 0.15, r * 0.11, 16), 0.6, 0.0, 4)
    for i in range(7):
        x = az.uniform(-0.08, 0.08)
        h.linea(tallo([x, 0], [x * 4, az.uniform(0.12, 0.26)], az.uniform(-0.2, 0.2)), 4.5)

def juncos(h):
    for x, y in [(-0.20, 0.74), (-0.06, 0.92), (0.10, 0.80), (0.24, 0.90), (0.34, 0.58), (-0.34, 0.55)]:
        p = tallo([x * 0.3, 0], [x, y], -np.sign(x) * 0.06, 20)
        h.linea(p, 6, afina=0.2)
        eje = p[-7:]
        m = h.forma(cinta(eje, 0.020, 0.018, 0.032), 0.80, 1.0, 5)
        for k in np.linspace(0.1, 0.9, 7):
            q = eje[int(k * 6)] + (eje[min(int(k * 6) + 1, 6)] - eje[int(k * 6)]) * ((k * 6) % 1)
            h.linea(np.array([q + [-0.03, -0.012], q + [0, 0.004], q + [0.03, -0.012]]), 3, m)
        h.linea(np.array([p[-1], p[-1] + [0.004, 0.045]]), 4)
    for i in range(9):
        x = az.uniform(-0.10, 0.10)
        p = tallo([x, 0], [np.clip(x * 4.2, -0.44, 0.44), az.uniform(0.35, 0.72)], -np.sign(x) * 0.2)
        h.forma(cinta(p, 0.020, 0.002, 0.012), az.uniform(0.6, 0.85), 0, 4)

def escamas(h):
    """Una loma de arcos apilados, para llenar lo lejos."""
    for f in range(8, -1, -1):
        y = f * 0.088
        ancho = 0.44 * np.sqrt(max(1 - (f / 9.2) ** 2, 0))
        n = max(int(ancho / 0.052), 1)
        for i in range(n):
            x = -ancho + (i + 0.5 + 0.25 * (f % 2)) * 2 * ancho / n
            r = 0.062 * az.uniform(0.85, 1.15)
            a = np.linspace(0, np.pi, 16)
            c = np.vstack([np.stack([x + np.cos(a) * r, y + 0.05 + np.sin(a) * r * 1.25], 1), [[x - r * 0.55, y - 0.03], [x + r * 0.55, y - 0.03]]])
            c[:, 1] = np.maximum(c[:, 1], 0)
            m = h.forma(c, 0.68 + 0.035 * f + az.uniform(-0.06, 0.06), float(az.random() < 0.22), 4.4)
            for k in (-0.35, 0.0, 0.35):
                h.linea(np.array([[x + k * r * 0.4, y], [x + k * r * 1.5, y + 0.05 + r * 0.75]]), 2.4, m)

def roseta(h):
    for a in list(np.linspace(0.12, np.pi - 0.12, 9)) + [0.6, 1.15, 1.57, 2.0, 2.55]:
        l = az.uniform(0.33, 0.45) * (0.72 + 0.4 * np.sin(a))
        f = np.array([np.cos(a) * l, 0.02 + np.sin(a) * l * 0.95])
        p = tallo([0, 0.0], f, 0.16 * np.sign(np.cos(a) + 1e-6), 16)
        m = h.forma(cinta(p, 0.02, 0.004, 0.120), az.uniform(0.70, 0.95), float(az.random() < 0.3), 5.5)
        h.linea(p, 3.2, m)
        d = (p[-1] - p[0]) / np.hypot(*(p[-1] - p[0]))
        nn = np.array([-d[1], d[0]])
        for k in range(3, 13, 2):
            for s in (-1, 1):
                h.linea(np.array([p[k], p[k] + d * 0.035 + nn * s * 0.05]), 2.0, m)

def campanas(h):
    for x, y, r, l in [(-0.22, 0.60, 0.085, -1), (0.17, 0.76, 0.095, 1), (0.31, 0.44, 0.07, 1), (-0.04, 0.44, 0.07, -1)]:
        h.linea(tallo([x * 0.2, 0], [x, y], -l * 0.12), 5.5, afina=0.2)
        for k in range(6): # petalos largos
            a = k / 6 * TAU + 0.3
            p = tallo([x, y], [x + np.cos(a) * r * 1.35, y + np.sin(a) * r * 1.10], 0.18, 10)
            m = h.forma(cinta(p, 0.012, 0.008, r * 0.72), 0.96, 1.0, 4.6)
            h.linea(p[2:8], 2.2, m)
        m = h.forma(redondo((x, y), r * 0.26, r * 0.24, 18), 0.55, 0.0, 4)
    for x in (-0.13, 0.10, 0.22, -0.26):
        p = tallo([x * 0.2, 0], [x, 0.26], np.sign(x) * -0.2)
        m = h.forma(cinta(p, 0.01, 0.004, 0.052), 0.70, 0.0, 4.4)
        h.linea(p, 2.4, m)

def semilla(h, abre):
    """Bicho-semilla: un cuerpito con dos alas de pluma y una antena."""
    for s in (-1, 1):
        for k in range(5):
            a = np.pi / 2 - s * (abre + k * 0.30)
            l = 0.36 - k * 0.035
            p = tallo([s * 0.02, 0.50], [s * 0.02 + np.cos(a) * l, 0.50 + np.sin(a) * l], s * 0.14, 12)
            m = h.forma(cinta(p, 0.012, 0.012, 0.075), 0.92 - k * 0.05, 1.0, 9)
            h.linea(p[2:10], 4.5, m)
    c = curva([[0, 0.54], [0.05, 0.46], [0.035, 0.34], [0, 0.20], [-0.035, 0.34], [-0.05, 0.46], [0, 0.54]], 8)
    m = h.forma(c, 0.62, 0.0, 10)
    h.rayar(m, 1.2, 0.012, 4, 1, 0.06, 1.0)
    h.linea(np.vstack([tallo([0, 0.20], [-0.05, 0.10], 0.2), espiral((-0.02, 0.10), 0.03, 1.1, np.pi, 1, 20)]), 6)

def ramita(h, flor):
    n = 15 if flor else 17
    if not flor:
        h.llenar(redondo((0, 0.5), 0.16, 0.16), 0.62, 0.0)
        for a in np.linspace(0, TAU, n, endpoint=False):
            l = az.uniform(0.20, 0.46)
            p = tallo([np.cos(a) * 0.05, 0.5 + np.sin(a) * 0.05], [np.cos(a) * l, 0.5 + np.sin(a) * l], az.uniform(-0.25, 0.25), 12)
            m = h.forma(cinta(p, 0.01, 0.004, 0.110), az.uniform(0.68, 0.96), float(az.random() < 0.25), 6)
            h.linea(p[:-1], 3.2, m)
        return
    for x, y, r in [(-0.20, 0.68, 0.15), (0.20, 0.70, 0.16), (-0.22, 0.32, 0.15), (0.21, 0.30, 0.14), (0.0, 0.50, 0.18)]:
        for k in range(5):
            a = k / 5 * TAU + r * 9
            m = h.forma(redondo((x + np.cos(a) * r * 0.58, y + np.sin(a) * r * 0.58), r * 0.46, r * 0.46, 26, 0.10), 0.97, 1.0, 6)
            h.linea(np.array([[x, y], [x + np.cos(a) * r * 0.6, y + np.sin(a) * r * 0.6]]), 3, m)
        for k in range(7):
            a = k / 7 * TAU
            h.linea(np.array([[x, y], [x + np.cos(a) * r * 0.26, y + np.sin(a) * r * 0.26]]), 4)

def soplo(h):
    for y, l in [(0.62, 0.42), (0.47, 0.46), (0.34, 0.30)]:
        eje = curva([[-0.46, y - 0.05], [-0.15, y + 0.03], [l - 0.16, y - 0.01]], 20)
        h.linea(np.vstack([eje, espiral((l - 0.16, y - 0.07), 0.06, 1.2, np.pi / 2, -1, 30)]), 8, afina=0.8)

def perla(h):
    """Una perla en el rulo de un tallo."""
    p = np.vstack([tallo([0.03, 0], [-0.17, 0.62], 0.16, 20), espiral((-0.02, 0.62), 0.15, 0.80, np.pi, -1, 40)])
    m = h.forma(redondo((-0.01, 0.60), 0.115, 0.115, 40, 0.012), 1.0, 1.0, 6, 0.06)
    h.rayar(m, 0.9, 0.02, 2.2, 1, 0.05, 0.35)
    m = h.forma(cinta(p, 0.040, 0.010), 0.80, 0.0, 5.5)
    h.linea(p[3:-6], 2.6, m)
    for x, l in [(0.20, 0.30), (-0.22, 0.22), (0.11, 0.42)]:
        q = tallo([0.02, 0], [x, l], -np.sign(x) * 0.22)
        m = h.forma(cinta(q, 0.012, 0.004, 0.060), 0.72, 0.0, 4.6)
        h.linea(q, 2.6, m)

def rayitas(h):
    for i in range(46):
        a, r = az.uniform(0, TAU), np.sqrt(az.random()) * 0.40
        c = np.array([np.cos(a) * r, 0.5 + np.sin(a) * r])
        d = np.array([0.05, 0.022]) * az.uniform(0.5, 1.2)
        h.linea(curva([c - d, c + [0, 0.008], c + d], 6), 4, afina=0.9)

def plantas():
    hojas = [mata, faroles, helecho, paraguas, juncos, escamas, roseta, campanas, lambda h: semilla(h, 0.25), lambda h: semilla(h, 1.0),
             lambda h: ramita(h, False), lambda h: ramita(h, True), soplo, perla, rayitas]
    lamina(hojas, "plantas.png")

def lamina(hojas, archivo):
    todo = np.zeros((LADO * -(-len(hojas) // 4), LADO * 4, 4), np.uint8)
    for i, f in enumerate(hojas):
        h = Hoja()
        f(h)
        # El color sigue por debajo del borde: si no, de lejos sale un halo.
        capa = np.stack([h.t, h.g, h.b, h.a], 2)
        peso = np.maximum(h.a, 1e-4)[..., None]
        borroso = cv2.GaussianBlur(capa[..., :3] * peso, (0, 0), 9) / np.maximum(cv2.GaussianBlur(peso, (0, 0), 9), 1e-5)[..., None]
        capa[..., :3] = np.where(peso > 0.02, capa[..., :3], borroso)
        chica = cv2.resize(capa, (LADO, LADO), interpolation=cv2.INTER_AREA)
        y, x = i // 4 * LADO, i % 4 * LADO
        chica[[0, 1, -1, -2], :, 3] = 0
        chica[:, [0, 1, -1, -2], 3] = 0
        todo[y:y + LADO, x:x + LADO] = np.clip(chica * 255, 0, 255)
    cv2.imwrite(os.path.join(AQUI, archivo), todo[..., [2, 1, 0, 3]])

# ---------- plantas del valle ----------
def ala(h, borde, abajo, gajos, lunares):
    """Un ala derecha entera (la de arriba y la de abajo). La bisagra es el borde izquierdo; la otra es su espejo."""
    b = np.array([-0.47, 0.50])
    for pts, n in [(abajo, max(gajos - 2, 3)), (borde, gajos)]:
        c = curva(np.vstack([[b], pts, [b]]), 12)
        h.forma(c, 0.42, 0.0, 9, 0.05)
        orilla = parejo(curva(pts, 12), 0.004)
        for i in range(n): # gajos claros entre las venas
            u0, u1 = i / n, (i + 1) / n
            arco = orilla[int(u0 * (len(orilla) - 1)):int(u1 * (len(orilla) - 1)) + 1]
            g = np.vstack([[b + (arco[0] - b) * 0.16], b + (arco - b) * 0.84, [b + (arco[-1] - b) * 0.16]])
            m0 = g.mean(0)
            m = h.forma(m0 + (g - m0) * 0.88, 0.98 - 0.05 * (i % 2), 1.0, 4.5, 0.10)
            h.rayar(m, 0.5, 0.02, 2.4, 1, 0.07, 0.4)
            q = b + (arco[len(arco) // 2] - b) * 0.92
            h.llenar(redondo(q, 0.013, 0.013, 14), 1.0, 1.0)
            if lunares and i % 2 == 0:
                q = b + (arco[len(arco) // 2] - b) * 0.62
                h.forma(redondo(q, 0.040, 0.040, 24), 0.30, 0.0, 5)
                h.llenar(redondo(q, 0.016, 0.016, 14), 1.0, 1.0)

def coral(h):
    def rama(p, a, l, w, n):
        q = p + np.array([np.cos(a), np.sin(a)]) * l
        h.forma(cinta(tallo(p, q, az.uniform(-0.14, 0.14), 8), w, w * 0.72), az.uniform(0.80, 0.95), 1.0, 4.5)
        if n == 0:
            h.forma(redondo(q, w * 0.62, w * 0.62, 14), 1.0, 1.0, 4)
            return
        for d in (-0.42, 0.40):
            rama(q, a + d + az.uniform(-0.12, 0.12), l * az.uniform(0.66, 0.82), w * 0.72, n - 1)
    for x, a, l in [(-0.12, 2.05, 0.22), (0.12, 1.10, 0.22), (0.0, 1.57, 0.27)]:
        rama(np.array([x * 0.5, 0.0]), a, l, 0.050, 3)

def olitas(h):
    """Formas que se encastran: medias lunas crema con la panza a lapiz."""
    for x, y, r, l in [(-0.26, 0.36, 0.20, 1), (0.22, 0.44, 0.22, -1), (-0.05, 0.52, 0.17, 1), (-0.31, 0.13, 0.17, -1), (0.31, 0.16, 0.18, 1), (0.02, 0.22, 0.22, -1), (-0.14, 0.05, 0.16, 1), (0.16, 0.04, 0.16, -1)]:
        afuera = curva([[x - l * r, y - r * 0.35], [x - l * r * 0.8, y + r * 0.55], [x, y + r * 0.95], [x + l * r * 0.9, y + r * 0.50], [x + l * r * 1.15, y - r * 0.20]], 8)
        adentro = curva([[x + l * r * 1.15, y - r * 0.20], [x + l * r * 0.45, y + r * 0.25], [x - l * r * 0.1, y - r * 0.05], [x - l * r * 0.35, y - r * 0.55], [x - l * r, y - r * 0.35]], 8)
        c = np.vstack([afuera, adentro]); c[:, 1] = np.maximum(c[:, 1], 0)
        m = h.forma(c, 0.98, 0.0, 6, 0.45)
        h.rayar(m, 0.9 * l, 0.009, 3.0, -l, 0.08, 1.2)

def amapolas(h):
    for x, y, r in [(-0.24, 0.66, 0.095), (0.18, 0.80, 0.110), (0.33, 0.50, 0.080), (-0.04, 0.50, 0.085)]:
        h.linea(tallo([x * 0.2, 0], [x, y], -np.sign(x) * 0.13), 5.5, afina=0.2)
        for a in (2.6, 0.55, 1.57):
            m = h.forma(redondo((x + np.cos(a) * r * 0.5, y + np.sin(a) * r * 0.35), r * 0.82, r * 0.72, 30, 0.10), 0.98 - 0.08 * (a == 1.57), 1.0, 5)
            h.rayar(m, a, 0.012, 2.2, 1, 0.05, 0.5)
        h.forma(redondo((x, y + r * 0.12), r * 0.25, r * 0.22, 16), 0.35, 0.0, 4)
    for x in (-0.14, 0.09, 0.22, -0.28):
        p = tallo([x * 0.2, 0], [x, 0.30], -np.sign(x) * 0.25)
        h.linea(p, 4)
        for k in range(4, 15, 3):
            for s in (-1, 1):
                h.forma(cinta(tallo(p[k], p[k] + [s * 0.045, 0.03], 0.1, 5), 0.008, 0.002, 0.010), 0.7, 0.0, 3)

def margaritas(h):
    for x, y, r in [(-0.28, 0.56, 0.10), (0.02, 0.76, 0.12), (0.29, 0.62, 0.105), (0.12, 0.40, 0.085), (-0.16, 0.34, 0.075)]:
        h.linea(tallo([x * 0.2, 0], [x, y], -np.sign(x) * 0.10), 5, afina=0.2)
        n = 12
        for k in range(n):
            a = k / n * TAU + x
            p = tallo([x, y], [x + np.cos(a) * r, y + np.sin(a) * r * 0.86], 0.03, 7)
            h.forma(cinta(p, 0.010, 0.012, r * 0.20), 1.0, 1.0, 3.4)
        h.forma(redondo((x, y), r * 0.30, r * 0.27, 18), 0.62, 0.0, 4)
    for x in (-0.20, 0.15, 0.26, -0.08):
        h.forma(cinta(tallo([x * 0.2, 0], [x, 0.24], -np.sign(x) * 0.2), 0.012, 0.004, 0.034), 0.72, 0.0, 4)

def lavanda(h):
    for x, y in [(-0.34, 0.62), (-0.20, 0.80), (-0.07, 0.70), (0.06, 0.92), (0.19, 0.76), (0.33, 0.64)]:
        p = tallo([x * 0.3, 0], [x, y], -np.sign(x) * 0.08, 24)
        h.linea(p, 4.5, afina=0.2)
        for k in range(22, 49, 3):
            r = 0.021 * (1.25 - (k - 22) / 42)
            for s in (-1, 1):
                h.forma(redondo((p[k][0] + s * r * 0.95, p[k][1]), r, r * 0.8, 12), 0.90, 1.0, 3)
    for i in range(8):
        x = az.uniform(-0.1, 0.1)
        h.forma(cinta(tallo([x, 0], [x * 3.6, az.uniform(0.2, 0.42)], -np.sign(x) * 0.15), 0.014, 0.002, 0.006), 0.74, 0.0, 3.6)

def treboles(h):
    for x, y, r in [(-0.32, 0.26, 0.075), (-0.14, 0.42, 0.085), (0.08, 0.30, 0.080), (0.28, 0.40, 0.085), (0.38, 0.18, 0.060), (-0.02, 0.14, 0.06)]:
        h.linea(tallo([x * 0.35, 0], [x, y], -np.sign(x) * 0.10), 4.5, afina=0.2)
        for a in (0.52, 1.57 + 1.05, 1.57 + 3.14):
            c = np.array([x + np.cos(a) * r * 0.62, y + np.sin(a) * r * 0.56])
            m = h.forma(redondo(c, r * 0.56, r * 0.50, 24, 0.10), 0.92, 0.0, 4.4)
            h.linea(np.array([[x, y], c + (c - [x, y]) * 0.5]), 2.4, m)
    for x, y in [(-0.24, 0.56), (0.17, 0.60)]:
        h.linea(tallo([x * 0.3, 0], [x, y], 0.08), 4.5, afina=0.2)
        for k in range(14):
            a = k / 14 * TAU
            h.forma(redondo((x + np.cos(a) * 0.032, y + np.sin(a) * 0.030), 0.017, 0.017, 10), 0.98, 1.0, 3)

def ojos(h):
    """Tallos finos con un sol a rayas en la punta."""
    for x, y, r in [(-0.24, 0.72, 0.10), (0.16, 0.84, 0.115), (0.34, 0.52, 0.075), (-0.06, 0.48, 0.07)]:
        h.linea(tallo([x * 0.3, 0], [x, y - r], -np.sign(x) * 0.03), 6, afina=0.15)
        m = h.forma(redondo((x, y), r, r * 0.94, 36, 0.02), 0.90, 1.0, 6)
        for k in np.linspace(-0.7, 0.7, 7):
            w = np.sqrt(1 - k * k) * r
            h.linea(np.array([[x - w, y + k * r], [x + w, y + k * r]]), 3.4, m)
        h.forma(redondo((x, y), r * 0.42, r * 0.36, 24), 0.35, 0.0, 4.5)
    for x in (-0.12, 0.10, 0.22):
        p = tallo([x * 0.2, 0], [x, 0.20], -np.sign(x) * 0.25)
        h.forma(cinta(p, 0.01, 0.004, 0.040), 0.70, 0.0, 4)

def candelabro(h):
    """Un arbolito de brazos, como un cacto."""
    ejes = [[[0, 0], [0.01, 0.4], [-0.01, 0.9]], [[0, 0.30], [-0.20, 0.33], [-0.23, 0.70]], [[0, 0.42], [0.18, 0.44], [0.21, 0.80]], [[-0.21, 0.42], [-0.35, 0.45], [-0.37, 0.62]], [[0.20, 0.55], [0.33, 0.57], [0.35, 0.72]]]
    for k, e in enumerate(ejes):
        p = curva(e, 12)
        w = 0.075 if k == 0 else 0.052 if k < 3 else 0.036
        h.forma(redondo(p[-1], w * 0.5, w * 0.5, 16), 0.75, 0.0, 5)
        m = h.forma(cinta(p, w, w), 0.70, 0.0, 5.5)
        h.rayar(m, 1.5, 0.010, 2.6, 1, 0.08, 1.0)
        h.forma(redondo(p[-1] + [0, w * 0.55], w * 0.40, w * 0.36, 14), 0.98, 1.0, 4)

def hongos(h):
    for x, y, r in [(-0.22, 0.34, 0.13), (0.12, 0.52, 0.17), (0.34, 0.26, 0.10), (-0.38, 0.16, 0.07), (-0.02, 0.20, 0.08)]:
        h.forma(cinta(tallo([x * 0.85, 0], [x, y], 0.05), r * 0.36, r * 0.26), 0.95, 0.0, 5)
        a = np.linspace(0, np.pi, 30)
        c = np.vstack([np.stack([x + np.cos(a) * r, y + np.sin(a) * r * 0.80], 1), curva([[x - r, y], [x, y - r * 0.20], [x + r, y]], 6)])
        m = h.forma(c, 0.90, 1.0, 6)
        h.rayar(m, 1.2, 0.012, 2.4, 1, 0.06, 0.6)
        for q in [(-0.45, 0.30), (0.05, 0.52), (0.48, 0.24)]:
            h.forma(redondo((x + q[0] * r, y + q[1] * r), r * 0.11, r * 0.09, 12), 1.0, 0.0, 3)

def ramas(h):
    """Un matorral pelado de invierno."""
    def r_(p, a, l, w, n):
        q = p + np.array([np.cos(a), np.sin(a)]) * l
        h.linea(tallo(p, q, az.uniform(-0.12, 0.12), 8), w, afina=0.25)
        if n == 0:
            if az.random() < 0.6: h.forma(redondo(q, 0.011, 0.011, 10), 0.98, 1.0, 3)
            return
        for d in (-0.45, 0.38) + ((0.02,) if n > 2 else ()):
            r_(q, a + d + az.uniform(-0.15, 0.15), l * az.uniform(0.62, 0.80), w * 0.74, n - 1)
    for a in (1.05, 1.57, 2.10):
        r_(np.array([0.0, 0.0]), a, 0.25, 9, 3)

def espigas(h):
    for i in range(11):
        x = -0.40 + i * 0.08 + az.uniform(-0.02, 0.02)
        y = az.uniform(0.55, 0.90)
        p = tallo([x * 0.3, 0], [x, y], -np.sign(x) * 0.10, 22)
        h.linea(p, 4, afina=0.2)
        for k in range(27, 45, 2):
            for s in (-1, 1):
                q = p[k] + [s * 0.014, 0.006]
                h.forma(cinta(tallo(q - [0, 0.012], q + [s * 0.008, 0.022], 0.1, 5), 0.004, 0.002, 0.014), 0.94, 1.0, 2.6)

def penacho(h):
    """Pasto alto con plumas."""
    for x, y in [(-0.26, 0.78), (0.02, 0.92), (0.27, 0.74)]:
        p = tallo([x * 0.25, 0], [x, y], -np.sign(x) * 0.18, 26)
        h.linea(p, 4.5, afina=0.2)
        for k in range(27, 53, 2):
            for s in (-1, 1):
                l = 0.060 * np.sin(np.pi * (k - 25) / 30) + 0.014
                h.forma(cinta(tallo(p[k], p[k] + [s * l * 0.7, l], s * 0.15, 6), 0.004, 0.002, 0.012), 0.95, 1.0, 2.6)
    for i in range(12):
        x = az.uniform(-0.1, 0.1)
        h.forma(cinta(tallo([x, 0], [np.clip(x * 4.4, -0.45, 0.45), az.uniform(0.28, 0.60)], -np.sign(x) * 0.22), 0.016, 0.002, 0.010), az.uniform(0.62, 0.86), 0.0, 3.8)

def plantas2():
    az.bit_generator.state = np.random.default_rng(37).bit_generator.state
    A = lambda *p: np.array(p, float)
    hojas = [
        lambda h: ala(h, A((-0.30, 0.86), (0.18, 0.96), (0.44, 0.84), (0.34, 0.62), (0.10, 0.52)), A((0.10, 0.46), (0.26, 0.28), (0.12, 0.06), (-0.16, 0.10), (-0.38, 0.34)), 6, False),
        lambda h: ala(h, A((-0.34, 0.80), (0.02, 0.92), (0.38, 0.90), (0.30, 0.66), (0.16, 0.50)), A((0.14, 0.48), (0.30, 0.34), (0.20, 0.20), (0.16, 0.03), (0.02, 0.18), (-0.30, 0.28)), 5, True),
        lambda h: ala(h, A((-0.26, 0.76), (0.08, 0.84), (0.34, 0.74), (0.36, 0.60), (0.12, 0.50)), A((0.16, 0.48), (0.34, 0.36), (0.24, 0.16), (-0.04, 0.10), (-0.36, 0.32)), 7, True),
        lambda h: ala(h, A((-0.36, 0.88), (-0.10, 0.97), (0.22, 0.88), (0.26, 0.70), (0.04, 0.52)), A((0.06, 0.48), (0.14, 0.30), (0.04, 0.12), (-0.18, 0.05), (-0.40, 0.32)), 4, False),
        coral, olitas, amapolas, margaritas, lavanda, treboles, ojos, candelabro, hongos, ramas, espigas, penacho]
    lamina(hojas, "plantas2.png")

# ---------- peces ----------
def pez(h, lomo, panza, cola, aletas, dibujo, ojo=(0.27, 0.54), r_ojo=0.040):
    """Un pez que mira a la derecha. lomo y panza van de la boca a la cola; el dibujo llena el cuerpo de ondas, soles o escamas."""
    for f in aletas + [cola]: # detras del cuerpo: gajos largos que ondulan
        pts, n = np.array(f[0], float), f[1]
        base, punta = curva(pts[0], 16) if len(pts[0]) > 2 else np.linspace(pts[0][0], pts[0][-1], 24), curva(pts[1], 16)
        ib, ip = (lambda u: base[int(u * (len(base) - 1))]), (lambda u: punta[int(u * (len(punta) - 1))])
        for i in range(n):
            a, b, c, d = ib(i / n), ip(i / n), ip((i + 1) / n), ib((i + 1) / n)
            va = (b + c) / 2 - (a + d) / 2
            nor = np.array([-va[1], va[0]]) * 0.10
            g = np.vstack([curva([a, (a + b) / 2 + nor, b], 8), curva([b, (b + c) / 2 + va * 0.10, c], 8), curva([c, (c + d) / 2 + nor, d], 8)])
            m = h.forma(g, 0.98 - 0.12 * (i % 2), float(i % 2), 4.5, 0.08)
            h.linea(curva([(a + d) / 2, ((a + d) / 2 + (b + c) / 2) / 2 + nor, (b + c) / 2], 8), 2.2, m)
    c = np.vstack([curva(lomo, 16), curva(panza, 16)[::-1]])
    m = h.forma(c, 0.94, 0.0, 7.5, 0.10)
    x0, x1 = c[:, 0].min(), c[:, 0].max()
    fuera = h.a.copy()
    antes = [h.t.copy(), h.g.copy(), h.b.copy()]
    if dibujo == "ondas":
        for i in range(9):
            x = x0 + (x1 - x0) * (0.06 + i * 0.078)
            t = np.linspace(-0.05, 1.05, 60)
            p = np.stack([x + 0.024 * np.sin(t * TAU * 2.6 + i * 0.5), t], 1)
            h.forma(cinta(p, 0.030, 0.030), 1.0 - 0.10 * (i % 3), 1.0, 3.6, 0.0)
    elif dibujo == "soles":
        for x, y, r in [(-0.02, 0.56, 0.085), (-0.18, 0.47, 0.060), (0.09, 0.40, 0.050), (-0.13, 0.63, 0.042), (0.12, 0.66, 0.042), (-0.27, 0.55, 0.036), (-0.03, 0.36, 0.036)]:
            for k in range(11):
                a = k / 11 * TAU
                h.forma(cinta(tallo([x, y], [x + np.cos(a) * r * 1.25, y + np.sin(a) * r * 1.25], 0.12, 6), 0.004, 0.003, r * 0.42), 0.98, 1.0, 2.8)
            q = h.forma(redondo((x, y), r * 0.60, r * 0.60, 24, 0.02), 1.0, 0.0, 3.6)
            h.linea(espiral((x, y), r * 0.48, 1.8, x * 9, 1, 40), 3.0, q)
    elif dibujo == "escamas":
        for f in range(16):
            for k in range(9):
                r = 0.036
                x, y = x0 + 0.02 + f * 0.036, 0.30 + k * 0.058 + (f % 2) * 0.029
                if x > x0 + (x1 - x0) * 0.74: continue
                a = np.linspace(PI_ / 2, PI_ * 1.5, 14)
                q = h.forma(np.vstack([np.stack([x + 0.03 + np.cos(a) * r, y + np.sin(a) * r * 0.86], 1)]), 0.97 - 0.10 * ((f + k) % 3), float((f + 2 * k) % 3 == 0), 3.0, 0.0)
    elif dibujo == "arcos": # franjas que se abren desde el ojo
        for i in range(8, 0, -1):
            r = 0.055 + i * 0.062
            h.forma(redondo(ojo, r, r * 1.05, 60, 0.045), 1.0 - 0.09 * (i % 2), float(i % 2), 3.8, 0.0)
    # Lo que se paso del cuerpo se borra.
    for capa, v in zip((h.t, h.g, h.b), antes):
        capa[:] = v * (1 - m) + capa * m
    h.a[:] = fuera
    h.linea(np.vstack([c, c[:3]]), 7.5, afina=0.2)
    q = curva([[ojo[0] - r_ojo * 2.1, ojo[1] + 0.13], [ojo[0] - r_ojo * 2.9, ojo[1]], [ojo[0] - r_ojo * 2.0, ojo[1] - 0.12]], 10)
    h.linea(q, 5, m)
    h.forma(redondo(ojo, r_ojo * 1.25, r_ojo * 1.25, 30, 0.02), 1.0, 0.0, 5, 0.0)
    h.forma(redondo((ojo[0] + r_ojo * 0.15, ojo[1]), r_ojo * 0.72, r_ojo * 0.72, 24, 0.02), 0.95, 1.0, 3.5, 0.0)
    h.linea(np.array([[ojo[0] + r_ojo * 0.2, ojo[1] + 0.002], [ojo[0] + r_ojo * 0.2, ojo[1] - 0.004]]), r_ojo * S * 0.55, afina=0.0)
    for k in (-0.5, 0.1, 0.7): # pestanas
        a = PI_ / 2 + k
        h.linea(np.array([[ojo[0] + np.cos(a) * r_ojo * 1.3, ojo[1] + np.sin(a) * r_ojo * 1.3], [ojo[0] + np.cos(a) * r_ojo * 1.95, ojo[1] + np.sin(a) * r_ojo * 1.95]]), 4)
    b = np.array(lomo[0], float)
    h.linea(curva([b + [0.002, 0.0], b + [-0.035, -0.012], b + [-0.060, 0.006]], 6), 5)

PI_ = np.pi

def peces():
    az.bit_generator.state = np.random.default_rng(68).bit_generator.state
    lamina([
        # el de las ondas, de aletas largas
        lambda h: pez(h, [[0.42, 0.50], [0.26, 0.64], [0.02, 0.69], [-0.20, 0.58]], [[0.42, 0.50], [0.26, 0.39], [0.02, 0.33], [-0.20, 0.46]],
            ([[[-0.18, 0.57], [-0.21, 0.52], [-0.18, 0.47]], [[-0.42, 0.86], [-0.36, 0.52], [-0.45, 0.18]]], 7),
            [([[[0.18, 0.64], [0.02, 0.67], [-0.14, 0.60]], [[0.08, 0.86], [-0.14, 0.90], [-0.34, 0.80]]], 6), ([[[0.12, 0.38], [0.02, 0.36], [-0.10, 0.40]], [[-0.02, 0.16], [-0.14, 0.13], [-0.28, 0.20]]], 5)], "ondas"),
        # el redondo, lleno de soles
        lambda h: pez(h, [[0.40, 0.50], [0.27, 0.70], [0.00, 0.78], [-0.24, 0.66], [-0.32, 0.54]], [[0.40, 0.50], [0.27, 0.32], [0.00, 0.25], [-0.24, 0.35], [-0.32, 0.47]],
            ([[[-0.30, 0.56], [-0.32, 0.50], [-0.30, 0.45]], [[-0.46, 0.70], [-0.41, 0.50], [-0.46, 0.31]]], 5),
            [([[[0.16, 0.74], [0.00, 0.77], [-0.16, 0.71]], [[0.12, 0.90], [-0.06, 0.94], [-0.26, 0.84]]], 7), ([[[0.12, 0.28], [0.00, 0.26], [-0.14, 0.30]], [[0.06, 0.12], [-0.06, 0.09], [-0.22, 0.16]]], 5)], "soles", (0.26, 0.56), 0.044),
        # el alto, de velas
        lambda h: pez(h, [[0.30, 0.50], [0.18, 0.66], [0.00, 0.72], [-0.17, 0.57]], [[0.30, 0.50], [0.18, 0.35], [0.00, 0.29], [-0.17, 0.45]],
            ([[[-0.15, 0.56], [-0.17, 0.51], [-0.15, 0.46]], [[-0.36, 0.70], [-0.30, 0.50], [-0.36, 0.32]]], 5),
            [([[[0.12, 0.68], [0.02, 0.71], [-0.10, 0.63]], [[0.02, 0.95], [-0.12, 0.97], [-0.30, 0.86]]], 6), ([[[0.12, 0.33], [0.02, 0.30], [-0.10, 0.38]], [[0.02, 0.06], [-0.12, 0.03], [-0.30, 0.15]]], 6)], "arcos", (0.17, 0.54), 0.034),
        # el largo, de escamas
        lambda h: pez(h, [[0.46, 0.52], [0.32, 0.61], [0.05, 0.60], [-0.18, 0.60], [-0.34, 0.55]], [[0.46, 0.52], [0.32, 0.43], [0.05, 0.40], [-0.18, 0.44], [-0.34, 0.49]],
            ([[[-0.32, 0.56], [-0.34, 0.52], [-0.32, 0.48]], [[-0.47, 0.72], [-0.44, 0.52], [-0.47, 0.34]]], 5),
            [([[[0.22, 0.61], [-0.02, 0.60], [-0.24, 0.58]], [[0.16, 0.74], [-0.08, 0.77], [-0.34, 0.71]]], 11), ([[[0.18, 0.42], [0.12, 0.41], [0.06, 0.41]], [[0.12, 0.28], [0.04, 0.24], [-0.06, 0.26]]], 4), ([[[-0.10, 0.43], [-0.18, 0.44], [-0.26, 0.46]], [[-0.18, 0.32], [-0.26, 0.31], [-0.35, 0.36]]], 4)], "escamas", (0.35, 0.53), 0.026),
    ], "peces.png")

# ---------- la brujula ----------
def bote_(h):
    h.linea(tallo([-0.30, 0.66], [0.16, 0.40], 0.05), 26, afina=0.1) # el remo
    h.forma(redondo((-0.33, 0.685), 0.065, 0.040, 20), 0.95, 0.0, 22)
    c = np.vstack([curva([[-0.41, 0.56], [-0.12, 0.43], [0.16, 0.44], [0.41, 0.60]], 10), curva([[0.41, 0.60], [0.29, 0.30], [0.02, 0.20], [-0.26, 0.28], [-0.41, 0.56]], 10)])
    m = h.forma(c, 0.92, 0.0, 34)
    h.linea(curva([[-0.36, 0.45], [-0.10, 0.33], [0.16, 0.34], [0.36, 0.48]], 10), 20, m)
    c = np.vstack([curva([[-0.44, 0.24], [-0.30, 0.31], [-0.15, 0.23], [0.0, 0.30], [0.15, 0.23], [0.30, 0.31], [0.44, 0.24]], 8), curva([[0.40, 0.12], [0.0, 0.07], [-0.40, 0.12]], 8)])
    h.forma(c, 0.95, 1.0, 26)
    h.linea(curva([[-0.20, 0.155], [-0.06, 0.18], [0.10, 0.15]], 8), 18)

def gato_(h):
    h.linea(curva([[0.17, 0.12], [0.36, 0.13], [0.40, 0.32], [0.30, 0.42]], 10), 74, afina=0.1) # la cola: tinta gorda y color encima
    h.llenar(cinta(curva([[0.17, 0.12], [0.36, 0.13], [0.40, 0.32], [0.30, 0.42]], 10), 0.042, 0.036), 0.92, 0.0)
    m = h.forma(curva([[-0.21, 0.08], [-0.24, 0.26], [-0.14, 0.50], [0.05, 0.54], [0.19, 0.34], [0.22, 0.08], [-0.21, 0.08]], 10), 0.92, 0.0, 34)
    h.llenar(redondo((-0.06, 0.25), 0.085, 0.13, 24), 1.0, 1.0)
    h.linea(curva([[0.03, 0.09], [0.02, 0.18], [0.07, 0.25]], 8), 20, m)
    cara = curva([[-0.31, 0.62], [-0.30, 0.90], [-0.17, 0.79], [0.03, 0.80], [0.16, 0.92], [0.17, 0.63], [0.07, 0.47], [-0.20, 0.46], [-0.31, 0.62]], 8)
    h.forma(cara, 0.97, 0.0, 34)
    h.llenar(redondo((-0.07, 0.55), 0.10, 0.055, 24), 1.0, 1.0)
    for x in (-0.19, 0.05): # dormido
        h.linea(curva([[x - 0.055, 0.665], [x, 0.635], [x + 0.055, 0.67]], 8), 22, afina=0.2)
    h.linea(np.array([[-0.09, 0.585], [-0.05, 0.585]]), 26, afina=0.0)

def candelabro_(h):
    for x, y, s in [(-0.30, 0.62, 0.34), (0.29, 0.72, 0.42)]:
        h.forma(cinta(curva([[0, s - 0.06], [x * 0.75, s - 0.03], [x, s + 0.10], [x, y]], 8), 0.10, 0.085), 0.85, 0.0, 30)
    m = h.forma(cinta(tallo([0.0, 0.07], [0.01, 0.80], 0.03), 0.15, 0.11), 0.92, 0.0, 32)
    for y in np.arange(0.18, 0.76, 0.115):
        h.linea(curva([[-0.09, y + 0.012], [0.0, y - 0.018], [0.09, y + 0.012]], 6), 17, m, 0.2)
    for x, y, r in [(-0.30, 0.68, 0.095), (0.29, 0.78, 0.095), (0.01, 0.86, 0.10)]:
        h.forma(redondo((x, y), r, r, 26), 1.0, 1.0, 30, 0.10)

def coral_(h):
    h.forma(curva([[-0.42, 0.09], [-0.40, 0.40], [-0.16, 0.60], [0.16, 0.56], [0.38, 0.34], [0.42, 0.09], [-0.42, 0.09]], 10), 0.98, 1.0, 26) # la valva, atras
    for x in (-0.24, 0.24):
        h.linea(curva([[x * 0.5, 0.10], [x, 0.30], [x * 1.05, 0.46]], 8), 16)
    ramas_ = [([[0.0, 0.38], [-0.16, 0.48], [-0.24, 0.72]], 0.095), ([[-0.20, 0.55], [-0.33, 0.60], [-0.38, 0.72]], 0.075), ([[0.0, 0.42], [0.17, 0.52], [0.25, 0.80]], 0.095),
        ([[0.20, 0.62], [0.33, 0.62], [0.39, 0.70]], 0.075), ([[0.0, 0.08], [0.02, 0.40], [0.0, 0.84]], 0.115)]
    for p, w in ramas_: h.linea(curva(p, 10), w * S + 32, afina=0.05, tiembla=3) # primero todo el borde, despues el color: queda una sola pieza
    for p, w in ramas_:
        q = curva(p, 10)
        h.llenar(np.vstack([cinta(q, w, w * 0.8)]), 0.92, 0.0, 0.1)
        h.llenar(redondo(q[-1], w * 0.42, w * 0.42, 16), 0.98, 0.0, 0.0)

def hamaca_(h):
    for c, rx, ry in [((-0.27, 0.80), 0.16, 0.12), ((0.12, 0.83), 0.24, 0.12), ((-0.08, 0.87), 0.20, 0.10)]:
        h.linea(redondo(c, rx, ry, 40, 0.10)[np.r_[0:40, 0:2]], 56, afina=0.0)
    for c, rx, ry in [((-0.27, 0.80), 0.16, 0.12), ((0.12, 0.83), 0.24, 0.12), ((-0.08, 0.87), 0.20, 0.10)]:
        h.llenar(redondo(c, rx, ry, 40, 0.06), 0.95, 0.0, 0.2)
    m = h.forma(np.vstack([curva([[-0.36, 0.07], [-0.28, 0.20], [-0.28, 0.72]], 8), curva([[-0.16, 0.74], [-0.17, 0.20], [-0.09, 0.07]], 8)]), 0.80, 0.0, 30)
    h.forma(cinta(tallo([-0.20, 0.62], [0.36, 0.72], -0.06), 0.085, 0.055), 0.80, 0.0, 28)
    for y in (0.24, 0.40, 0.55): h.linea(np.array([[-0.29, y], [-0.20, y + 0.012]]), 20, m, 0.3)
    for x in (0.06, 0.29): h.linea(tallo([x, 0.66], [x + 0.01, 0.26], 0.01), 20, afina=0.0)
    h.forma(np.array([[-0.01, 0.27], [0.37, 0.29], [0.37, 0.20], [-0.01, 0.18]]), 1.0, 1.0, 28)

def loma_(h):
    m = h.forma(curva([[-0.44, 0.08], [-0.30, 0.27], [-0.06, 0.42], [0.18, 0.33], [0.44, 0.08], [0.0, 0.06], [-0.44, 0.08]], 10), 0.95, 0.0, 34)
    h.linea(curva([[-0.17, 0.14], [-0.04, 0.24], [0.08, 0.26]], 8), 18, m)
    h.linea(curva([[0.10, 0.17], [0.18, 0.21], [0.25, 0.18]], 8), 18, m)
    h.linea(curva([[-0.06, 0.42], [0.02, 0.52], [-0.08, 0.60], [0.06, 0.68]], 10), 18, afina=0.1)
    q = np.array([[0.06, 0.62], [-0.10, 0.82], [0.17, 0.93], [0.31, 0.72]])
    h.forma(q, 1.0, 1.0, 34)
    h.linea(q[[0, 2]], 20)
    h.linea(q[[1, 3]], 20)

def brujula():
    """Un dibujito por zona, en el orden de Valle.NOMBRES. Trazo gordo: en la pantalla miden menos de 60 pixeles."""
    az.bit_generator.state = np.random.default_rng(51).bit_generator.state
    lamina([bote_, gato_, candelabro_, coral_, hamaca_, loma_], "brujula.png")

# ---------- papel ----------
def nube(t, celdas, s):
    """Ruido suave que se repite."""
    r = np.random.default_rng(s).random((celdas, celdas)).astype(np.float32)
    r = np.pad(r, 3, mode="wrap")
    e = t // celdas
    g = cv2.resize(r, None, fx=e, fy=e, interpolation=cv2.INTER_CUBIC)
    return g[3 * e:3 * e + t, 3 * e:3 * e + t]

def papel():
    """R = grano del papel, G = pigmento de acuarela que se junta en los bordes, B = trazo de lapiz a lo largo de X. Se repite."""
    t = 512
    fino = nube(t, 256, 1) * 0.5 + nube(t, 128, 2) * 0.3 + nube(t, 64, 3) * 0.2
    fino = (fino - fino.mean()) / fino.std() * 0.16 + 0.5
    a = sum(nube(t, c, 10 + c) * k for c, k in [(4, 0.45), (8, 0.27), (16, 0.16), (32, 0.12)])
    a = (a - a.min()) / (a.max() - a.min())
    borde = np.abs(((a * 3.0) % 1.0) - 0.5) * 2 # orillas donde se seco el agua
    agua = np.clip(a * 0.72 + borde ** 6 * 0.28, 0, 1)
    r = np.random.default_rng(5).random((t, 32)).astype(np.float32)
    r = np.pad(r, ((3, 3), (3, 3)), mode="wrap")
    lapiz = cv2.resize(r, (38 * 16, t + 6), interpolation=cv2.INTER_CUBIC)[3:-3, 48:48 + t]
    lapiz = np.clip(lapiz * 0.6 + fino * 0.4, 0, 1)
    cv2.imwrite(os.path.join(AQUI, "papel.png"), np.clip(np.stack([fino, agua, lapiz], 2) * 255, 0, 255).astype(np.uint8))

def icono():
    """La luna de mandarina sobre una mancha de agua, en papel."""
    h = Hoja()
    c = (0.0, 0.53)
    m = h.forma(redondo(c, 0.30, 0.30, 60, 0.012), 1.0, 1.0, 22, 0.05)
    h.llenar(redondo(c, 0.262, 0.262, 60, 0.012), 1.0, 0.0, 0.0)
    for k in range(9):
        a = k / 9 * TAU + 0.2
        u = np.array([np.cos(a), np.sin(a)]); v = np.array([-u[1], u[0]])
        g = curva([c + u * 0.035, c + u * 0.17 - v * 0.070, c + u * 0.235 - v * 0.066, c + u * 0.243, c + u * 0.235 + v * 0.066, c + u * 0.17 + v * 0.070, c + u * 0.035], 8)
        h.rayar(h.forma(g, 0.94, 0.8, 7, 0.10), a, 0.02, 4, 1, 0.07, 0.6)
    for y, l in [(0.155, 0.30), (0.105, 0.20), (0.06, 0.11)]:
        h.linea(curva([[-l, y], [-l * 0.3, y + 0.012], [l * 0.4, y - 0.008], [l, y + 0.006]]), 13)
    ag = cv2.resize(nube(512, 4, 21) * 0.6 + nube(512, 8, 22) * 0.4, (S, S))
    yy, xx = np.mgrid[0:S, 0:S] / S - 0.5
    r = np.hypot(xx, yy + 0.02) + (0.5 - ag) * 0.45
    col = np.array([0.955, 0.955, 0.94]) * np.ones((S, S, 3))
    lila = np.array([0.66, 0.60, 0.84]) + (np.array([0.60, 0.80, 0.87]) - [0.66, 0.60, 0.84]) * np.clip(0.5 - xx * 2 + (ag - 0.5), 0, 1)[..., None]
    col += (lila - col) * (np.clip((0.52 - r) * 9, 0, 1) * 0.95)[..., None]
    fruta = np.array([1.0, 0.93, 0.76]) + (np.array([0.99, 0.56, 0.17]) - [1.0, 0.93, 0.76]) * h.b[..., None]
    col += (fruta * (0.35 + 0.65 * h.g[..., None]) - col) * h.a[..., None]
    col += (np.array([0.125, 0.105, 0.20]) - col) * h.t[..., None]
    q = np.maximum(np.abs(np.stack([xx, yy], 2)) - 0.5 + 0.17, 0)
    alfa = np.clip((0.165 - np.hypot(q[..., 0], q[..., 1])) * S, 0, 1)
    todo = np.dstack([col[..., ::-1], alfa]).astype(np.float32)
    cv2.imwrite(os.path.join(AQUI, "..", "icono.png"), np.clip(cv2.resize(todo, (256, 256), interpolation=cv2.INTER_AREA) * 255, 0, 255).astype(np.uint8))

def suave(a, r):
    return cv2.GaussianBlur(a, (0, 0), r)

def acuarela(entra, sale, s):
    """Pinta un momento del juego en acuarela y tinta: aguadas que se corren de la linea, borde de papel y salpicaduras."""
    t = 1000
    ruido = np.random.default_rng(s)
    im = cv2.imread(entra)[:, :, :3]
    im = cv2.resize(im, (t, t), interpolation=cv2.INTER_AREA)
    yy, xx = np.mgrid[0:t, 0:t].astype(np.float32)
    def nubes(celdas, k):
        r = np.random.default_rng(s * 50 + k).random((celdas + 3, celdas + 3)).astype(np.float32)
        return cv2.resize(r, (t, t), interpolation=cv2.INTER_CUBIC)
    # Las aguadas: manchas planas y grandes, corridas de su lugar.
    base = cv2.pyrMeanShiftFiltering(cv2.medianBlur(im, 5), 9, 20).astype(np.float32) / 255
    base = suave(base, 1.1)
    dx, dy = (nubes(9, 1) - 0.5) * 11 + (nubes(40, 2) - 0.5) * 4, (nubes(9, 3) - 0.5) * 11 + (nubes(40, 4) - 0.5) * 4
    agua = cv2.remap(base, xx + dx, yy + dy, cv2.INTER_LINEAR, borderMode=cv2.BORDER_REFLECT)
    gris = agua.mean(2, keepdims=True)
    agua = np.clip(gris + (agua - gris) * 1.35, 0, 1)
    # El pigmento se junta donde cambia el color.
    gx = sum(np.abs(cv2.Sobel(agua[:, :, c], cv2.CV_32F, 1, 0)) + np.abs(cv2.Sobel(agua[:, :, c], cv2.CV_32F, 0, 1)) for c in range(3))
    junta = np.clip(suave(gx, 1.2) * 0.55, 0, 0.30)
    flor = nubes(5, 5) * 0.6 + nubes(11, 6) * 0.4 # aureolas de agua
    aureola = np.clip(1 - np.abs(flor - 0.60) / 0.05, 0, 1) * (flor > 0.60) * 0.05
    dens = 0.95 + 0.55 * (flor - 0.5) + 0.05 * (nubes(256, 7) - 0.5)
    hoja_ = np.array([0.93, 0.955, 0.965], np.float32) # papel, BGR
    tinte = np.clip(agua / hoja_, 0, 1)
    pinta = hoja_ * np.clip(tinte, 0.02, 1) ** (dens + junta + aureola)[..., None] * (1 - 0.5 * junta - aureola)[..., None]
    # La mancha no llega al borde de la hoja.
    orilla = np.minimum(np.minimum(xx, t - xx), np.minimum(yy, t - yy)) / t + (nubes(6, 8) - 0.5) * 0.050 + (nubes(17, 9) - 0.5) * 0.016 + (nubes(120, 14) - 0.5) * 0.006
    m = np.clip((orilla - 0.045) * 110, 0, 1)
    filo = np.exp(-((orilla - 0.057) / 0.006) ** 2) * 0.16
    todo = hoja_ + (pinta * (1 - filo)[..., None] - hoja_) * m[..., None]
    # Salpicaduras del color del cuadro.
    for _ in range(26):
        x, y = ruido.uniform(0, t, 2)
        if 0.10 * t < x < 0.90 * t and 0.10 * t < y < 0.90 * t:
            continue
        c = agua[int(np.clip(y, t * 0.12, t * 0.88)), int(np.clip(x, t * 0.12, t * 0.88))]
        g = np.zeros((t, t), np.uint8)
        cv2.circle(g, (int(x * 16), int(y * 16)), int(16 * (1.2 + 6 * ruido.random() ** 3)), 255, -1, cv2.LINE_AA, 4)
        todo += (c * 0.96 - todo) * (g.astype(np.float32) / 255 * ruido.uniform(0.35, 0.8))[..., None]
    # La tinta: las lineas del dibujo, finas, con un temblor propio y cortes.
    l = cv2.cvtColor(cv2.bilateralFilter(im, 7, 30, 5), cv2.COLOR_BGR2GRAY).astype(np.float32) / 255
    fondo = suave(l, 5.0)
    linea = np.clip((fondo - l - 0.055) * 8, 0, 1) # lo oscuro y angosto
    bordes = suave(l, 0.8) - 0.985 * suave(l, 1.8)
    linea = np.maximum(linea, np.clip((-bordes - 0.004) * 22, 0, 1) * 0.55)
    linea = cv2.remap(linea, xx + (nubes(60, 10) - 0.5) * 2.6, yy + (nubes(60, 11) - 0.5) * 2.6, cv2.INTER_LINEAR)
    linea *= np.clip((nubes(150, 12) - 0.14) * 5, 0.25, 1) * np.clip((orilla - 0.030) * 40, 0, 1)
    claro = float(np.median(l))
    tinta = np.array([0.24, 0.13, 0.16], np.float32) if claro > 0.4 else np.array([0.16, 0.07, 0.08], np.float32)
    todo += (tinta - todo) * (linea * 0.88)[..., None]
    todo *= (0.975 + 0.05 * nubes(380, 13))[..., None]
    cv2.imwrite(sale, np.clip(todo * 255, 0, 255).astype(np.uint8), [cv2.IMWRITE_WEBP_QUALITY, 90])

def recuerdos():
    """Uso: python luna/arte.py recuerdos <carpeta con un PNG cuadrado del juego por recuerdo> [recuerdos | vistas]"""
    va = os.path.join(AQUI, sys.argv[3] if len(sys.argv) > 3 else "recuerdos")
    os.makedirs(va, exist_ok=True)
    for k, f in enumerate(sorted(os.listdir(sys.argv[2]))):
        if f.endswith(".png"):
            acuarela(os.path.join(sys.argv[2], f), os.path.join(va, f[:-4] + ".webp"), k + 1)

# ---------- letra ----------
# ancho, trazos. "~" curvo, "-" recto, "." punto. Minusculas de 50, mayusculas de 100.
LETRAS = {
 "a": (48, "~38,42 22,50 6,38 4,18 14,2 28,6 38,26", "~40,50 39,16 47,1"), "b": (46, "-6,100 7,2", "~7,30 18,48 34,44 40,24 30,3 16,1 7,12"),
 "c": (43, "~38,41 24,51 8,38 5,18 16,2 30,2 40,11"), "d": (48, "~36,38 22,49 7,36 5,16 16,1 30,6 37,24", "-38,100 37,20 43,0"),
 "e": (46, "~6,24 22,27 38,32 34,46 20,51 7,36 5,18 16,2 30,2 40,11"), "f": (34, "~35,91 25,100 15,88 14,50 13,0", "-2,51 31,55"),
 "g": (46, "~37,40 22,50 7,38 6,18 18,4 32,12 37,28", "~38,49 38,10 36,-18 22,-30 6,-22"), "h": (44, "-6,100 7,0", "~7,28 18,47 30,46 35,30 37,0"),
 "i": (17, "-7,48 9,0", ".7,70"), "j": (22, "~12,48 13,0 10,-22 -2,-28", ".12,70"), "k": (42, "-6,98 7,0", "-34,49 8,20", "-17,27 38,0"),
 "l": (17, "-7,100 9,0"), "m": (60, "-5,48 6,0", "~6,28 14,46 24,46 28,28 28,0", "~28,28 36,46 46,46 51,28 53,0"), "n": (44, "-5,48 6,0", "~6,26 16,46 29,47 35,28 37,0"),
 "o": (45, "~22,51 7,40 4,20 14,2 30,2 40,20 36,42 19,51"), "p": (46, "-6,48 7,-34", "~7,28 18,49 34,44 40,24 30,3 16,2 7,12"),
 "q": (48, "~38,42 22,50 6,38 4,18 14,2 28,6 38,26", "-38,49 37,-34 46,-25"), "r": (35, "-6,48 7,0", "~7,26 14,42 24,49 34,43"),
 "s": (39, "~34,43 22,51 9,43 12,30 28,22 34,10 22,0 5,6"), "t": (36, "~17,84 15,40 16,8 24,0 34,5", "-2,53 33,57"),
 "u": (48, "~6,48 6,18 14,2 28,4 36,22", "~37,49 37,14 44,0"), "v": (40, "-4,49 19,0 37,51"), "w": (58, "-4,48 15,0 28,37 41,0 55,51"),
 "x": (40, "-5,49 36,0", "-34,51 4,0"), "y": (42, "-5,49 21,6", "-38,51 20,2 8,-30"), "z": (42, "-5,47 34,49 5,2 37,3"),
 "A": (57, "-2,0 28,100 54,0", "-11,35 45,38"), "B": (54, "-6,100 7,0", "~6,98 34,96 40,78 28,56 8,53", "~8,53 40,50 48,26 34,4 7,1"),
 "C": (56, "~50,84 34,100 12,84 4,48 14,12 34,0 52,12"), "D": (60, "-6,100 7,0", "~6,99 36,92 54,56 44,16 7,0"), "E": (50, "-44,97 7,99 7,1 46,3", "-7,52 38,54"),
 "F": (46, "-44,97 7,99 7,0", "-7,52 36,54"), "G": (62, "~52,84 34,100 12,86 4,48 14,10 34,0 52,14 54,40", "-34,41 59,43"), "H": (58, "-6,100 7,0", "-50,100 51,0", "-7,50 50,54"),
 "I": (20, "-9,100 11,0"), "J": (42, "~34,100 35,30 26,2 8,4 2,20"), "K": (54, "-6,100 7,0", "-48,98 8,44", "-20,55 52,0"), "L": (48, "-7,100 7,1 45,3"),
 "M": (68, "-4,0 10,99 33,34 56,99 63,0"), "N": (58, "-6,0 7,99 50,2 51,100"), "O": (66, "~32,100 10,84 4,48 14,10 34,0 56,18 60,54 48,90 28,101"),
 "P": (50, "-6,100 7,0", "~6,98 38,96 46,74 34,50 8,47"), "Q": (68, "~32,100 10,84 4,48 14,10 34,0 56,18 60,54 48,90 28,101", "-38,24 64,-8"),
 "R": (55, "-6,100 7,0", "~6,98 38,96 46,74 34,50 8,47", "-24,48 53,0"), "S": (54, "~47,86 28,100 8,86 12,62 36,46 48,24 32,1 6,8"),
 "T": (58, "-2,97 57,100", "-29,98 28,0"), "U": (58, "~6,100 6,34 18,4 36,4 50,30 52,100"), "V": (56, "-3,100 28,0 54,101"), "W": (84, "-3,100 21,0 41,70 61,0 81,101"),
 "X": (54, "-4,100 51,0", "-50,101 3,0"), "Y": (56, "-3,100 28,50 54,101", "-28,50 27,0"), "Z": (58, "-5,97 50,99 4,1 54,4"),
 "0": (52, "~26,100 8,80 5,44 14,6 30,1 45,24 47,64 36,94 24,100"), "1": (30, "-6,80 20,100 20,0"), "2": (50, "~6,80 20,99 38,94 40,72 24,38 5,4", "-5,3 46,5"),
 "3": (48, "~6,90 24,100 38,86 34,64 18,54", "~18,54 38,48 44,24 28,1 5,10"), "4": (52, "-32,100 4,34 48,36", "-36,66 35,0"), "5": (48, "-42,98 11,98 8,58", "~8,57 28,62 43,42 38,12 20,0 4,9"),
 "6": (48, "~38,96 16,74 5,34 14,3 32,2 43,22 34,44 18,44 7,30"), "7": (48, "-4,97 44,99 16,0"), "8": (50, "~26,54 10,70 14,94 30,100 41,84 34,64 14,40 6,18 20,0 38,5 44,26 26,54"),
 "9": (48, "~40,72 26,54 9,62 7,84 20,100 36,94 41,72 38,36 26,0"),
 ".": (16, ".7,2"), ",": (17, "~8,5 9,-6 3,-17"), "'": (14, "-7,100 6,78"), "’": (15, "~8,100 9,90 4,78"), "‘": (15, "~9,100 5,90 8,78"), '"': (24, "-7,100 6,78", "-17,100 16,78"),
 "“": (25, "~9,100 5,90 8,78", "~19,100 15,90 18,78"), "”": (25, "~8,100 9,90 4,78", "~18,100 19,90 14,78"), "!": (18, "-9,100 8,26", ".8,2"),
 "?": (44, "~5,82 18,99 35,92 36,72 22,52 19,28", ".19,2"), "¡": (18, "-8,48 9,-26", ".8,68"), "¿": (44, "~39,-14 26,-31 9,-24 8,-4 22,16 25,40", ".25,66"),
 "-": (34, "-5,28 29,30"), "–": (50, "-4,28 46,30"), "—": (78, "~4,28 38,31 74,29"), "…": (50, ".7,2", ".24,3", ".41,2"), ":": (16, ".7,6", ".8,38"), ";": (17, "~8,7 9,-5 3,-16", ".8,38"),
 "(": (26, "~22,108 8,80 6,30 20,-12"), ")": (26, "~5,108 19,80 21,30 6,-12"), "/": (40, "-34,104 4,-8"), "&": (58, "~54,2 34,30 14,66 18,94 32,98 38,82 24,58 6,34 8,8 24,0 42,12 52,34"),
 "+": (44, "-22,50 22,8", "-3,29 41,30"), "=": (44, "-4,38 40,39", "-4,20 40,21"), "%": (70, "~14,98 5,84 14,70 24,84 15,98", "-56,100 12,0", "~56,30 46,15 56,1 66,15 57,30"),
 "*": (36, "-18,98 17,62", "-4,88 32,72", "-31,90 4,70"), "_": (50, "-0,-14 50,-13"), " ": (30,),
}
ACENTOS = {"´": "-0,68 12,82", "~": "~-12,68 -4,76 5,69 13,77", "¨": None}
for base, medio in [("a", 22), ("e", 22), ("i", 7), ("o", 22), ("u", 22), ("n", 22), ("A", 28), ("E", 26), ("I", 9), ("O", 32), ("U", 28), ("N", 28)]:
    sube = 48 if base.isupper() else 0
    cual = {"n": "ñ", "N": "Ñ"}.get(base)
    trazos = [t for t in LETRAS[base][1:] if not (base == "i" and t[0] == ".")]
    mover = lambda t: t[0] + " ".join("%g,%g" % (float(p.split(",")[0]) + medio, float(p.split(",")[1]) + sube) for p in t[1:].split())
    LETRAS[cual or dict(zip("aeiouAEIOU", "áéíóúÁÉÍÓÚ"))[base]] = (LETRAS[base][0], *trazos, mover(ACENTOS["~" if cual else "´"]))
LETRAS["ü"] = (*LETRAS["u"], ".14,70", ".29,71")

def letra():
    E = 7.2 # unidades de la letra por unidad de fuente
    R = 5 # pixeles por unidad de letra
    pone, anchos, mapa = {}, {}, {}
    def contorno(nombre, ancho, trazos):
        pen = TTGlyphPen(None)
        W, H = int((ancho + 60) * R), int(230 * R)
        m = np.zeros((H, W), np.uint8)
        aXY = lambda p: np.stack([(p[:, 0] + 30) * R, (170 - p[:, 1]) * R], 1)
        for t in trazos:
            p = np.array([[float(v) for v in q.split(",")] for q in t[1:].split()])
            if t[0] == ".":
                c = aXY(redondo(p[0], 5.6, 5.9, 18, 0.16))
                cv2.fillPoly(m, [c.astype(np.int32)], 255)
                continue
            p = parejo(aXY(curva(p, 16) if t[0] == "~" else p), 3)
            n = len(p)
            p += np.stack([temblor(n, 26, 2.6), temblor(n, 26, 2.6)], 1)
            g = 4.1 * R * (1 + temblor(n, 18, 0.09)) * (1 - 0.22 * np.linspace(-1, 1, n) ** 4)
            for (x, y), k in zip(p, g):
                cv2.circle(m, (int(x * 8), int(y * 8)), int(k * 8), 255, -1, cv2.LINE_AA, 3)
        m = (cv2.GaussianBlur(m, (0, 0), 2) > 127).astype(np.uint8)
        cs, _ = cv2.findContours(m, cv2.RETR_CCOMP, cv2.CHAIN_APPROX_NONE)
        for c in cs:
            c = cv2.approxPolyDP(c, 1.1, True)[:, 0]
            if len(c) < 4: continue
            q = [(int(round((x / R - 30) * E)), int(round((170 - y / R) * E))) for x, y in c]
            pen.moveTo(q[0])
            for v in q[1:]: pen.lineTo(v)
            pen.closePath()
        pone[nombre] = pen.glyph()
        anchos[nombre] = int(ancho * E + 34)
    contorno(".notdef", 40, ["-4,0 36,0 36,90 4,90 4,0"])
    for c, d in LETRAS.items():
        n = "u%04X" % ord(c)
        contorno(n, d[0], d[1:])
        mapa[ord(c)] = n
    mapa[0xA0] = mapa[32]
    orden = [".notdef"] + [n for n in pone if n != ".notdef"]
    fb = FontBuilder(1000, isTTF=True)
    fb.setupGlyphOrder(orden)
    fb.setupCharacterMap(mapa)
    fb.setupGlyf(pone)
    fb.setupHorizontalMetrics({n: (anchos[n], fb.font["glyf"][n].xMin if fb.font["glyf"][n].numberOfContours else 0) for n in orden})
    fb.setupHorizontalHeader(ascent=900, descent=-270)
    fb.setupNameTable({"familyName": "Whisper", "styleName": "Regular"})
    fb.setupOS2(sTypoAscender=900, sTypoDescender=-270, usWinAscent=950, usWinDescent=290)
    fb.setupPost()
    fb.save(os.path.join(AQUI, "letra.ttf"))

if __name__ == "__main__":
    que = sys.argv[1:] or ["letra", "papel", "plantas", "icono"]
    for q in que[:1] if que[0] == "recuerdos" else que: globals()[q]()
