"""La cara de cada casete (640 x 408) y la tapa de cada disco (640 x 640): lo mismo en el mundo que en el album.
Uso: python luna/etiquetas.py  (numpy, opencv, pillow, fonttools)"""
import os
import cv2, numpy as np
from PIL import Image, ImageDraw, ImageFont
import arte
from arte import AQUI, TAU, Hoja, cinta, curva, redondo

def luna(h):
    c = np.array([0.0, 0.56])
    h.forma(redondo(c, 0.27, 0.27, 50, 0.012), 1.0, 1.0, 14, 0.05)
    h.llenar(redondo(c, 0.232, 0.232, 50, 0.012), 1.0, 0.0, 0.0)
    for k in range(9):
        a = k / 9 * TAU + 0.2
        u = np.array([np.cos(a), np.sin(a)]); v = np.array([-u[1], u[0]])
        h.forma(curva([c + u * 0.03, c + u * 0.15 - v * 0.062, c + u * 0.21 - v * 0.058, c + u * 0.216, c + u * 0.21 + v * 0.058, c + u * 0.15 + v * 0.062, c + u * 0.03], 8), 0.94, 0.8, 7, 0.1)
    agua(h, [(0.20, 0.36), (0.145, 0.25), (0.095, 0.14)], 11)

def agua(h, renglones, w):
    for y, l in renglones: h.linea(curva([[-l, y], [-l * 0.3, y + 0.014], [l * 0.4, y - 0.010], [l, y + 0.008]]), w)

def ventana(h):
    """Una ventana de noche y unos zapatos que alguien dejo."""
    h.forma(np.array([[-0.24, 0.36], [0.24, 0.36], [0.24, 0.92], [-0.24, 0.92]]), 0.72, 1.0, 14, 0.2)
    h.forma(redondo((0.11, 0.78), 0.075, 0.075, 30, 0.02), 1.0, 0.0, 9)
    h.linea(np.array([[0.0, 0.36], [0.0, 0.92]]), 13, afina=0)
    h.linea(np.array([[-0.24, 0.63], [0.24, 0.63]]), 13, afina=0)
    h.linea(np.array([[-0.32, 0.35], [0.32, 0.355]]), 18, afina=0.2)
    for x in (-0.22, 0.05):
        m = h.forma(curva([[x - 0.07, 0.08], [x - 0.08, 0.24], [x + 0.03, 0.24], [x + 0.06, 0.17], [x + 0.17, 0.13], [x + 0.17, 0.08], [x - 0.07, 0.08]], 8), 0.95, 0.0, 12)
        for k in range(3): h.linea(np.array([[x + 0.01 + k * 0.028, 0.225 - k * 0.02], [x + 0.055 + k * 0.028, 0.235 - k * 0.022]]), 6, m)
    h.linea(np.array([[-0.38, 0.075], [0.38, 0.08]]), 9)

def costillas(h):
    """El esqueleto de una ballena, en la arena."""
    lomo = curva([[-0.40, 0.44], [-0.16, 0.66], [0.12, 0.64], [0.33, 0.45], [0.41, 0.58]], 12)
    for k in range(7):
        q = lomo[8 + k * 4]; l = 0.40 * np.sin(np.pi * (k + 1.6) / 9.0)
        h.forma(cinta(curva([q, q + [-0.055, -l * 0.5], q + [0.0, -l]], 10), 0.040, 0.016), 0.98, 0.0, 9)
    h.forma(cinta(lomo, 0.065, 0.022, 0.020), 0.98, 0.0, 11)
    h.forma(curva([[-0.47, 0.37], [-0.45, 0.52], [-0.32, 0.61], [-0.23, 0.50], [-0.28, 0.37], [-0.47, 0.37]], 8), 0.98, 0.0, 12)
    h.forma(redondo((-0.35, 0.49), 0.024, 0.024, 18), 0.6, 1.0, 9)
    for s in (-1, 1): h.forma(cinta(curva([[0.41, 0.57], [0.40 + s * 0.045, 0.67], [0.37 + s * 0.09, 0.73]], 8), 0.05, 0.01), 0.98, 1.0, 9)
    agua(h, [(0.13, 0.43), (0.085, 0.27)], 10)

def miradas(h):
    """Dos ojos en la corteza de un abedul: uno negro y uno blanco."""
    for x, y, blanco in [(-0.225, 0.62, 0), (0.225, 0.56, 1)]:
        o = np.vstack([curva([[x - 0.20, y], [x - 0.06, y + 0.125], [x + 0.09, y + 0.115], [x + 0.20, y]], 10), curva([[x + 0.20, y], [x + 0.07, y - 0.105], [x - 0.08, y - 0.11], [x - 0.20, y]], 10)])
        h.forma(o, 1.0, 0.0, 15, 0.05)
        h.forma(redondo((x, y), 0.088, 0.088, 34, 0.02), 0.95 if blanco else 0.05, 1.0, 11)
        h.forma(redondo((x, y), 0.036, 0.036, 24), 0.0 if blanco else 1.0, 0.0, 8)
        for k in range(6):
            a = 0.55 + k * 0.40
            p = np.array([x + np.cos(a) * 0.18, y + 0.045 + np.sin(a) * 0.10])
            h.linea(np.array([p, p + [np.cos(a) * 0.075, 0.075]]), 9)
    for x, y, l in [(-0.30, 0.90, 0.09), (0.12, 0.86, 0.12), (0.33, 0.32, 0.08), (-0.10, 0.27, 0.13), (-0.34, 0.36, 0.06), (0.04, 0.13, 0.09)]:
        h.linea(np.array([[x - l, y], [x + l, y + 0.008]]), 14, afina=0.9)

def olimpo(h):
    """Un monte con un templito arriba y el sol atras."""
    s = np.array([0.12, 0.70])
    h.forma(redondo(s, 0.19, 0.19, 40, 0.02), 1.0, 1.0, 12, 0.05)
    for k in range(9):
        a = -0.2 + k * 0.42; u = np.array([np.cos(a), np.sin(a)])
        h.linea(np.array([s + u * 0.215, s + u * 0.27]), 10)
    m = h.forma(curva([[-0.46, 0.08], [-0.25, 0.30], [-0.15, 0.50], [0.11, 0.50], [0.24, 0.27], [0.46, 0.08], [0.0, 0.05], [-0.46, 0.08]], 8), 0.88, 0.0, 13)
    h.rayar(m, 1.0, 0.03, 5, 1, 0.12, 0.5)
    for x in (-0.125, -0.055, 0.015, 0.085): h.forma(np.array([[x - 0.018, 0.50], [x + 0.018, 0.50], [x + 0.018, 0.655], [x - 0.018, 0.655]]), 1.0, 0.0, 8, 0.05)
    h.forma(np.array([[-0.17, 0.655], [0.13, 0.655], [-0.02, 0.76]]), 1.0, 0.0, 10, 0.05)
    h.linea(np.array([[-0.17, 0.495], [0.13, 0.495]]), 12, afina=0)

# id: [dibujo, renglones del titulo, papel, un color, otro color, plastico o carton] en RGB. El ultimo es el mismo de Musica.LISTA.
MUSICA = {
    "stoneman": (luna, ["Stone Man"], (0.97, 0.94, 0.85), (1.0, 0.93, 0.76), (0.99, 0.56, 0.17), (0.60, 0.52, 0.78)),
    "tired": (ventana, ["Tired", "Young Man"], (0.94, 0.95, 0.94), (0.99, 0.88, 0.48), (0.46, 0.52, 0.74), (0.62, 0.68, 0.76)),
    "bones": (costillas, ["Bones"], (0.98, 0.93, 0.85), (0.99, 0.96, 0.89), (0.88, 0.40, 0.29), (0.90, 0.52, 0.41)),
    "eyes": (miradas, ["Black & White Eyes"], (0.90, 0.88, 0.92), (0.985, 0.98, 0.97), (0.62, 0.52, 0.80), (0.95, 0.60, 0.50)),
    "olympus": (olimpo, ["Battle of Olympus"], (0.985, 0.88, 0.66), (0.86, 0.66, 0.42), (0.98, 0.52, 0.30), (0.56, 0.76, 0.76)),
}
DISCOS = ("eyes", "olympus")
TINTA = np.array([0.125, 0.105, 0.20])
K = 2 # se dibuja al doble

def nubes(w, l, c, s):
    r = np.random.default_rng(s).random((c + 3, c + 3)).astype(np.float32)
    return cv2.resize(r, (w, l), interpolation=cv2.INTER_CUBIC)

def pinta(im, m, c, a=1.0): im += (np.array(c) - im) * (np.clip(m, 0, 1) * a)[..., None]

def filo(m, g):
    m = m.astype(np.float32)
    n = cv2.dilate(m, np.ones((3, 3))) - cv2.erode(m, np.ones((3, 3)))
    return np.clip(cv2.GaussianBlur(n, (0, 0), g) * 1.6, 0, 1)

def marco(xx, yy, x0, y0, x1, y1, r):
    q = np.hypot(np.maximum(np.maximum(x0 + r - xx, xx - x1 + r), 0), np.maximum(np.maximum(y0 + r - yy, yy - y1 + r), 0))
    return np.clip((r - q) * K + 0.5, 0, 1)

def hacer(k, que):
    dibujo, titulo, papel, uno, dos, cuerpo = MUSICA[que]
    arte.az.bit_generator.state = np.random.default_rng(300 + k).bit_generator.state
    disco = que in DISCOS
    ancho, alto = 640, 640 if disco else 408
    W, L = ancho * K, alto * K
    g = nubes(W, L, 5, k * 9) * 0.6 + nubes(W, L, 17, k * 9 + 1) * 0.4
    fino = nubes(W, L, 300, k * 9 + 2)
    yy, xx = np.mgrid[0:L, 0:W].astype(np.float32) / K
    tx, ty = xx + (nubes(W, L, 14, k * 9 + 3) - 0.5) * 5, yy + (nubes(W, L, 14, k * 9 + 4) - 0.5) * 5 # a pulso
    im = np.ones((L, W, 3)) * np.array(cuerpo) * (0.93 + 0.14 * g)[..., None]
    hoja = marco(tx, ty, 30, 30, 610, 610, 6) if disco else marco(tx, ty, 42, 32, 598, 316, 14)
    pinta(im, hoja, papel)
    # Una aguada detras del dibujo, que no llega a la orilla del papel.
    if disco: r = np.hypot((xx - 320) / 285, (yy - 270) / 235)
    else: r = np.minimum(np.hypot((xx - 512) / 92, (yy - 106) / 80), np.hypot((xx - 320) / 320, (yy - 250) / 62))
    r = r + (0.5 - g) * 0.55
    pinta(im, np.clip((0.95 - r) * 9, 0, 1) * hoja, np.array(dos) * 0.55 + 0.45 * np.array(uno), 0.52)
    pinta(im, np.exp(-((r - 0.93) / 0.03) ** 2) * hoja, dos, 0.40)
    h = Hoja()
    dibujo(h)
    lado = (480 if disco else 172) * K
    x, y = (80 * K, 36 * K) if disco else (424 * K, 26 * K)
    capa = cv2.resize(np.dstack([h.t, h.g, h.b, h.a]), (lado, lado), interpolation=cv2.INTER_AREA)
    if not disco: capa[..., 0] = np.clip(capa[..., 0] * 1.35, 0, 1)
    z = im[y:y + lado, x:x + lado]
    col = np.array(uno) + (np.array(dos) - np.array(uno)) * capa[..., 2:3]
    z += (col * (0.35 + 0.65 * capa[..., 1:2]) * (0.94 + 0.12 * g[y:y + lado, x:x + lado, None]) - z) * capa[..., 3:4]
    z += (TINTA - z) * capa[..., 0:1]
    escrito = Image.new("L", (W, L), 0)
    d = ImageDraw.Draw(escrito)
    f = ImageFont.truetype(os.path.join(AQUI, "letra.ttf"), (76 if disco else 92 if len(titulo) == 1 else 64) * K)
    for i, t in enumerate(titulo):
        d.text(((W - d.textlength(t, font=f)) / 2, 505 * K) if disco else (74 * K, (56 if len(titulo) == 1 else 34 + i * 58) * K), t, fill=255, font=f)
    pinta(im, np.asarray(escrito, np.float32) / 255 * np.clip((fino - 0.05) * 6, 0.55, 1), TINTA, 0.94)
    if not disco: # la ventanita con los dos carretes, el pie y los tornillos
        pinta(im, np.exp(-((yy - 164 + np.sin(xx * 0.03) * 1.2) / 1.3) ** 2) * hoja * (xx < 410) * (xx > 72), TINTA, 0.35)
        v = marco(tx, ty, 172, 186, 468, 282, 46)
        pinta(im, v, (0.27, 0.22, 0.35))
        for cx, rr in ((232, 78), (408, 46)): # la cinta enrollada
            pinta(im, (rr - np.hypot(xx - cx, yy - 234)) * 2 * v, (0.46, 0.30, 0.27))
        for cx in (232, 408):
            q = np.hypot(xx - cx, yy - 234)
            pinta(im, (31 - q) * 2, (0.96, 0.95, 0.92))
            pinta(im, (19 - q) * 2, (0.20, 0.16, 0.27))
            pinta(im, np.clip((19.5 - q) * 2, 0, 1) * (q > 11) * (np.cos(np.arctan2(yy - 234, xx - cx) * 6) > 0.62), (0.96, 0.95, 0.92))
            pinta(im, 1.6 - np.abs(q - 31), TINTA)
        pinta(im, filo(v, 1.6 * K), TINTA, 0.95)
        pie = np.clip(np.minimum((ty - 334) * 2, np.minimum(tx - (150 - (yy - 334) * 0.22), (490 + (yy - 334) * 0.22) - tx) * 2), 0, 1)
        pinta(im, pie, np.array(cuerpo) * 0.86)
        pinta(im, filo(pie, 1.3 * K), TINTA, 0.85)
        for cx, cy, rr, s in [(212, 374, 12, 0.42), (428, 374, 12, 0.42), (275, 380, 8, 0.42), (365, 380, 8, 0.42), (22, 22, 8, 0.7), (618, 22, 8, 0.7), (22, 386, 8, 0.7), (618, 386, 8, 0.7)]:
            pinta(im, (rr - np.hypot(xx - cx, yy - cy)) * 2, np.array(cuerpo) * s)
    pinta(im, filo(hoja, 1.0 * K), TINTA, 0.16 if disco else 0.42)
    im *= (0.965 + 0.07 * fino)[..., None]
    im = cv2.resize(np.clip(im * 255, 0, 255).astype(np.uint8), (ancho, alto), interpolation=cv2.INTER_AREA)
    cv2.imwrite(os.path.join(AQUI, "musica", que + ".webp"), im[..., ::-1], [cv2.IMWRITE_WEBP_QUALITY, 94])

if __name__ == "__main__":
    for k, que in enumerate(MUSICA): hacer(k, que)
