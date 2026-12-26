"""La tapa del album, llena de calcos: todo sale del arte del juego.
Uso: python luna/tapa_album.py  (deja luna/modelos/album.webp; numpy, pillow, opencv)"""
import math, os, random
import cv2, numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
AQUI = os.path.dirname(os.path.abspath(__file__))
W, H, K = 1024, 1267, 2 # se dibuja al doble
random.seed(7)
FRANJAS = [(194, 168, 230), (250, 178, 153), (245, 194, 87), (230, 102, 71), (168, 173, 194), (133, 199, 117)]
TINTA, PAPEL = (32, 27, 51), (246, 243, 234)
def letra(n): return ImageFont.truetype(os.path.join(AQUI, "letra.ttf"), n * K)
def vista(n): return Image.open(os.path.join(AQUI, "vistas", n + ".webp")).convert("RGBA")
def nuevo(w, h, c=(0, 0, 0, 0)): return Image.new("RGBA", (int(w * K), int(h * K)), c)

def lamina(nombre, x, y, l, a, b, lado):
    """Un dibujo de las laminas: R la tinta, B elige entre los dos colores."""
    q = np.asarray(Image.open(os.path.join(AQUI, nombre + ".png")).convert("RGBA").crop((x, y, x + l, y + l)).resize((lado * K, lado * K), Image.LANCZOS)).astype(float) / 255
    t = q[..., 2:3]; c = (np.array(a) * (1 - t) + np.array(b) * t) * (0.62 + 0.38 * np.maximum(q[..., 1:2], t))
    c = c * (1 - q[..., :1]) + np.array(TINTA) * q[..., :1]
    return Image.fromarray(np.dstack([c, q[..., 3] * 255]).clip(0, 255).astype(np.uint8), "RGBA")

def calco(im, borde=9):
    """Recortado con un borde blanco, como los que vienen en plancha."""
    m = borde * K + 6; g = Image.new("RGBA", (im.width + 2 * m, im.height + 2 * m)); g.alpha_composite(im, (m, m))
    a = (np.asarray(g)[..., 3] > 90).astype(np.uint8); r = 2 * borde * K + 1
    a = cv2.dilate(a, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (r, r)))
    c, _ = cv2.findContours(a, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE); a[:] = 0; cv2.drawContours(a, c, -1, 255, -1)
    f = Image.new("RGBA", g.size, PAPEL + (255,)); f.putalpha(Image.fromarray(a).filter(ImageFilter.GaussianBlur(1.6)))
    f.alpha_composite(g); return f

def redondo(im, lado, aro):
    im = im.resize((lado * K, lado * K), Image.LANCZOS); m = Image.new("L", im.size); ImageDraw.Draw(m).ellipse((2, 2, lado * K - 3, lado * K - 3), fill=255)
    im.putalpha(m); d = ImageDraw.Draw(im)
    for i in range(22): d.arc((2, 2, lado * K - 3, lado * K - 3), i * 360 / 22, (i + 1) * 360 / 22, aro[i % 2], 9 * K)
    return im

def mano(d, xy, t, n, c, ancla="mm"): d.text((xy[0] * K, xy[1] * K), t, font=letra(n), fill=c, anchor=ancla)

hoja = nuevo(W, H, (38, 34, 50, 255))
def pegar(im, x, y, giro=0.0, sombra=True):
    im = im.rotate(giro, Image.BICUBIC, expand=True); p = (int(x * K - im.width / 2), int(y * K - im.height / 2))
    capa = Image.new("RGBA", hoja.size)
    if sombra:
        s = Image.new("RGBA", im.size, (10, 6, 22, 255)); s.putalpha(im.getchannel("A").point(lambda v: v // 2)); capa.paste(s, (p[0] + 5, p[1] + 9), s); capa = capa.filter(ImageFilter.GaussianBlur(5)); hoja.alpha_composite(capa); capa = Image.new("RGBA", hoja.size)
    capa.paste(im, p, im); hoja.alpha_composite(capa)

# Abajo, una foto vieja grande que ya se gasto contra la tapa.
f = vista("mushrooms").crop((70, 70, 930, 930)).resize((690 * K, 690 * K)); g = np.asarray(f.convert("L")).astype(float) / 255
f = Image.fromarray(np.dstack([48 + g * 92, 44 + g * 88, 62 + g * 98, np.full_like(g, 235)]).astype(np.uint8), "RGBA"); pegar(f, 560, 1010, 1.2, False)
# La cinta de correo aereo.
c = nuevo(1100, 104, (232, 226, 214, 255)); d = ImageDraw.Draw(c)
for i in range(-1, 12): d.polygon([(x * K, y * K) for x, y in ((i * 104 + 62, 0), (i * 104 + 122, 0), (i * 104 + 60, 104), (i * 104, 104))], fill=((206, 70, 62), (74, 72, 140))[i % 2])
pegar(c, 610, 58, 0.5)
# Pintado a mano con verde.
t = nuevo(330, 150); d = ImageDraw.Draw(t)
for dx, dy in ((0, 0), (3, 1), (1, 3), (-2, 1)): mano(d, (165 + dx, 42 + dy), "rain or", 70, (164, 178, 84, 235)); mano(d, (178 + dx, 108 + dy), "shine", 70, (164, 178, 84, 235))
pegar(t, 292, 210, 4, False)
pegar(calco(redondo(vista("cat").crop((280, 270, 780, 770)), 150, ((120, 98, 176), (246, 243, 234))), 5), 560, 208, -7)
pegar(calco(lamina("peces", 512, 0, 512, (255, 176, 84), (242, 98, 74), 250)), 850, 270, 14)
# La etiqueta de papel madera, con dos papelitos.
e = nuevo(500, 290); d = ImageDraw.Draw(e); q = [(random.uniform(0, 7), y) for y in range(0, 290, 24)] + [(x, 283 + random.uniform(0, 6)) for x in range(0, 500, 26)] + [(493 + random.uniform(0, 6), y) for y in range(283, 0, -24)] + [(x, random.uniform(0, 5)) for x in range(495, 0, -26)]
d.polygon([(x * K, y * K) for x, y in q], fill=(170, 128, 78, 255))
for v in range(2): # la guarda, en birome
    b = 32 + v * 10; l = []
    for (x0, y0), (x1, y1) in zip([(b, b), (500 - b, b), (500 - b, 290 - b), (b, 290 - b)], [(500 - b, b), (500 - b, 290 - b), (b, 290 - b), (b, b)]):
        n = int(math.hypot(x1 - x0, y1 - y0) / 4)
        l += [((x0 + (x1 - x0) * i / n + random.uniform(-3, 3)) * K, (y0 + (y1 - y0) * i / n + (8 if i % 2 else -4) + random.uniform(-2, 2)) * K) for i in range(n)]
    d.line(l, fill=(112, 58, 52, 210), width=3)
for y, w, txt in ((104, 340, "A whisper"), (188, 300, "and a sigh")):
    d.rectangle([(250 - w / 2) * K, (y - 36) * K, (250 + w / 2) * K, (y + 34) * K], fill=PAPEL + (255,)); mano(d, (250, y), txt, 60, (70, 78, 170, 255))
pegar(e, 500, 460, 1.5)
b = nuevo(86, 86, (110, 152, 214, 255)); x = vista("paperboat").crop((270, 270, 690, 640)).resize((74 * K, 74 * K)); b.paste(x, (6 * K, 6 * K)); pegar(calco(b, 4), 708, 556, -5)
# Los demas.
m = Image.open(os.path.join(AQUI, "..", "docs", "calco_camara.png")).convert("RGBA"); m.thumbnail((330 * K, 330 * K), Image.LANCZOS)
pegar(calco(m, 11), 806, 715, -5)
pegar(calco(redondo(vista("moon").crop((280, 130, 700, 550)), 176, ((226, 92, 66), (150, 186, 226))), 5), 214, 690, 6)
pegar(calco(lamina("plantas2", 0, 1536, 512, (120, 150, 104), (240, 120, 96), 150), 7), 372, 800, -9)
s = nuevo(270, 204, PAPEL + (255,)); x = vista("deer").crop((60, 200, 940, 830)).resize((242 * K, 176 * K), Image.LANCZOS); s.paste(x, (14 * K, 14 * K)); d = ImageDraw.Draw(s); mano(d, (42, 44), "35", 38, TINTA + (255,))
a = Image.new("L", s.size, 255); da = ImageDraw.Draw(a)
for i in range(19): [da.ellipse([(i * 15 - 5) * K, (y - 5) * K, (i * 15 + 5) * K, (y + 5) * K], fill=0) for y in (0, 204)]
for i in range(15): [da.ellipse([(x_ - 5) * K, (i * 14.6 - 5) * K, (x_ + 5) * K, (i * 14.6 + 5) * K], fill=0) for x_ in (0, 270)]
s.putalpha(a); pegar(s, 240, 1010, 4)
# La boleta de las seis zonas, con el borde en zigzag.
r = nuevo(430, 160); d = ImageDraw.Draw(r)
z = [(x, 12 if i % 2 else 0) for i, x in enumerate(range(0, 431, 14))]; z += [(x, 160 - y) for x, y in z[::-1]]
d.polygon([(x * K, y * K) for x, y in z], fill=TINTA + (255,)); d.rectangle([0, 24 * K, 430 * K, 136 * K], fill=PAPEL + (255,))
for i in range(6): d.rectangle([(16 + i * 67) * K, 104 * K, (77 + i * 67) * K, 126 * K], fill=FRANJAS[i] + (255,))
for o in range(3): mano(d, (215 + o, 66), "SIX PLACES", 76, TINTA + (255,))
pegar(calco(r, 8), 736, 945, 5)
k = nuevo(250, 100); d = ImageDraw.Draw(k); d.rounded_rectangle([0, 0, 250 * K - 1, 100 * K - 1], 12 * K, fill=(66, 64, 146, 255))
for o in range(3): mano(d, (125 + o, 50), "KEEP DRY", 56, PAPEL + (255,))
pegar(k, 600, 1160, 2)

# Papel, manchas y tela: que no parezca impreso.
im = hoja.convert("RGB").resize((W, H), Image.LANCZOS); a = np.asarray(im).astype(float) / 255
p = np.asarray(Image.open(os.path.join(AQUI, "papel.png")).convert("RGB")); p = np.tile(p, (2 + H // p.shape[0], 2 + W // p.shape[1], 1))[:H, :W].astype(float) / 255
a = a * (0.90 + 0.24 * p[..., 1:2]) * (0.93 + 0.14 * p[..., 2:3])
Image.fromarray((a.clip(0, 1) * 255).astype(np.uint8)).save(os.path.join(AQUI, "modelos", "album.webp"), quality=90)
