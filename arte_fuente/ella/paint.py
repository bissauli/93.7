"""Pinta las texturas de Ella.   python paint.py <Haku_Face.png> <carpeta de salida>"""
import math, sys, pathlib
import numpy as np
try:
    from PIL import Image, ImageDraw, ImageFilter
except ImportError:  # Blender solo usa swatch().
    Image = None

# Muestras de color solido: nombre -> color. kit y build las ubican con swatch().
SWATCHES = ["skin fdebe2", "lash 2a2026", "brow 8f7d73", "crease a87f78", "nose d79a8c", "teeth fffaf7", "mouth 9c4a4c", "tongue e48f8c",
            "ribbon 35343a", "ribbon_in 232228", "shoe 2f2e33", "sole 1f1e22", "metal b9b6b4", "cloth fdfbf7", "lining e4e0e3", "button f4efe6",
            "sock fbfaf7", "plush 53525a", "plush_in 6d6a72", "plush_eye 1d1c20", "plush_line 2c2b31", "bow_w f3f1f2", "insole 6b5a52", "hairdark a89a90", "collar cdccd8", "seam 9a95a4", "hairline 8c7d74"]


def swatch(name):
    i = [s.split()[0] for s in SWATCHES].index(name)
    return ((i % 8 + 0.5) / 8, 1 - (i // 8 + 0.5) / 8)


def rgb(code):
    return np.array([int(code[i:i + 2], 16) for i in (0, 2, 4)], np.float32) / 255


def soft(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


def blur(mask, radius):
    im = Image.fromarray((np.clip(mask, 0, 1) * 255).astype(np.uint8))
    return np.asarray(im.filter(ImageFilter.GaussianBlur(radius)), np.float32) / 255


def save(a, path):
    Image.fromarray((np.clip(a, 0, 1) * 255 + 0.5).astype(np.uint8)).save(path)


class Canvas:
    def __init__(self, h, w, code):
        self.c = np.ones((h, w, 3), np.float32) * rgb(code)

    def lay(self, mask, code, strength=1.0):
        m = np.clip(mask * strength, 0, 1)[..., None]
        self.c = self.c * (1 - m) + (rgb(code) if isinstance(code, str) else code) * m


def palette(out):
    a = np.ones((256, 256, 3), np.float32)
    for i, s in enumerate(SWATCHES):
        a[i // 8 * 32:i // 8 * 32 + 32, i % 8 * 32:i % 8 * 32 + 32] = rgb(s.split()[1])
    save(a, out / "ella_paleta.png")


def face(src, out):
    im = np.asarray(Image.open(src).convert("RGB").resize((1024, 1024), Image.LANCZOS), np.float32) / 255
    base = np.array([252, 242, 243], np.float32) / 255
    r, g, b = im[..., 0], im[..., 1], im[..., 2]
    # La piel de Haku es rosada y clara: pasa al tono de Ella. El blanco del ojo y la boca quedan aparte.
    pink = soft(0.012, 0.03, r - g) * soft(0.70, 0.80, r)
    # Las zonas que Haku pinta mas oscuras (cuello, bajo la mandibula) usan el mismo tono de sombra que el cuerpo.
    deep = soft(0.965, 0.90, g / base[1])[..., None]
    skin = rgb("fdebe2") * (1 - deep) + rgb("f1c9bb") * deep
    warm = np.clip((r - g) - 0.055, 0, 1)[..., None] * (1 - deep)
    skin = skin - warm * np.array([0.0, 0.9, 0.8], np.float32)
    c = im * (1 - pink[..., None]) + skin * pink[..., None]
    y, x = np.mgrid[0:1024, 0:1024].astype(np.float32) / 1024
    white = ((y < 0.153) & (np.abs(x - 0.5) > 0.15) & (np.abs(x - 0.5) < 0.336)).astype(np.float32) * (1 - soft(0.02, 0.04, r - g))
    # Sombra del parpado sobre el blanco, en dos tonos.
    lid = np.clip(soft(0.088, 0.040, y) + 0.55 * soft(0.27, 0.33, np.abs(x - 0.5)), 0, 1)
    eye = rgb("f8f4f6") * (1 - lid[..., None]) + rgb("d5ccd9") * lid[..., None]
    c = c * (1 - white[..., None]) + eye * white[..., None]
    # Haku trae un brillito blanco bajo cada ojo: Ella no lo lleva.
    spark = soft(0.962, 0.980, im.min(-1)) * (1 - white)
    c = c * (1 - spark[..., None]) + rgb("fdebe2") * spark[..., None]
    save(c, out / "ella_cara.png")


def iris(out):
    h, w = 1024, 768
    rng = np.random.default_rng(937)
    v, u = np.mgrid[0:h, 0:w].astype(np.float32)
    x, y = (u + 0.5) / w * 2 - 1, 1 - (v + 0.5) / h * 2
    r, ang = np.hypot(x, y), np.arctan2(y, x)
    k = Canvas(h, w, "1e161d")
    lay = k.lay
    # Casi negro bajo el parpado, ciruela gris al medio, malva apagado abajo.
    lay(soft(0.50, -0.15, y + 0.12 * x * x), "3b2e37")
    lay(soft(0.00, -0.66, y - 0.16 * x * x), "66495a")
    lay(soft(0.78, 0.10, np.hypot(x * 0.95, (y + 0.74) * 1.5)), "9c7886", 0.85)
    turn = ang / (2 * np.pi) + 0.5
    strands = np.zeros_like(x)
    for count, weight in ((40, 0.5), (96, 0.35), (210, 0.25)):
        n = rng.random(count)
        at = turn * count + 0.3 * np.sin(r * 8 + count)
        i = np.floor(at).astype(int)
        t = at - i
        t = t * t * (3 - 2 * t)
        strands += weight * (n[i % count] * (1 - t) + n[(i + 1) % count] * t)
    light, dark = soft(0.55, 0.88, strands), soft(0.50, 0.20, strands)
    low = soft(0.40, -0.5, y)
    lay(light * soft(0.34, 0.50, r) * soft(0.93, 0.70, r) * (0.10 + 0.9 * low), "b79ca2", 0.34)
    lay(dark * soft(0.38, 0.60, r), "3a2836", 0.38)
    # Pupila grande y suave, como en las referencias.
    d = np.hypot(x / 0.40, (y - 0.02) / 0.47)
    lay(blur(d < 1.0, 22), "1c131d", 0.9)
    lay(soft(1.0, 0.94, d), "150e16", 0.9)
    lay(soft(0.05, 0.0, np.abs(d - 1.16)) * low, "b58c98", 0.35)
    # Sombra del parpado, borde oscuro y luz fina por dentro del borde.
    lay(soft(0.28, 0.78, y + 0.10 * x * x), "1a1119", 0.85)
    lay(soft(0.80, 0.965, r), "22161f", 0.95)
    lay(soft(0.03, 0.0, np.abs(r - 0.80)) * soft(-0.25, -0.65, y), "dcc4c6", 0.45)

    def blob(cx, cy, rx, ry, tilt=0.0, strength=1.0, code="ffffff", hard=0.06):
        c, s = np.cos(tilt), np.sin(tilt)
        dx, dy = x - cx, (y - cy) * h / w
        q = np.hypot((dx * c + dy * s) / rx, (-dx * s + dy * c) / ry)
        lay(soft(1 + hard, 1 - hard, q), code, strength)
    blob(-0.40, 0.36, 0.34, 0.36, 0.0, 0.30, "f6e4ee", 0.6)
    blob(-0.40, 0.37, 0.215, 0.27, -0.25)
    blob(-0.16, 0.02, 0.065, 0.07, 0.0, 0.92)
    blob(0.40, -0.50, 0.135, 0.105, 0.6, 0.80, "fbeaf0", 0.25)
    blob(0.46, 0.30, 0.10, 0.085, 0.3, 0.45, "d8c0d2", 0.4)
    save(k.c, out / "ella_iris.png")


def hair(out):
    """Color liso con las puntas apenas mas calidas y una franja de brillo; las lineas van modeladas aparte."""
    h, w = 2048, 1024
    rng = np.random.default_rng(11)
    v, u = np.mgrid[0:h, 0:w].astype(np.float32)
    y, x = (v + 0.5) / h, (u + 0.5) / w   # y: 0 coronilla, 0.35 altura de los ojos, 1 puntas.
    k = Canvas(h, w, "ebe6db")
    k.lay(soft(0.35, 1.0, y), "ded3c7", 0.9)
    k.lay(soft(0.10, 0.0, y), "ded6c9", 0.7)
    shine = np.zeros((h, w), np.float32)
    teeth, teeth2 = (np.interp(x, np.linspace(0, 1, 73), rng.random(73) * (np.arange(73) % 2 * 0.7 + 0.3)) for _ in range(2))
    gap = np.interp(x, np.linspace(0, 1, 25), rng.random(25))                # El brillo se corta de a tramos.
    for mid, half, power in ((0.215, 0.013, 0.80), (0.70, 0.012, 0.35)):
        up, down = mid - half * (0.2 + 1.3 * teeth), mid + half * (0.2 + 1.9 * teeth2)
        shine = np.maximum(shine, soft(up - 0.004, up + 0.004, y) * soft(down + 0.006, down - 0.004, y) * soft(0.16, 0.34, gap) * power)
    k.lay(blur(shine, 2), "fffdf6", 0.9)
    save(k.c, out / "ella_pelo.png")


# Lugares del vestido en su textura de 2048: metros -> uv.
def uv_front(x, z, back=False):
    return ((1440 - x * 3000 if back else 480 + x * 3000) / 2048, 1 - (20 + (1.18 - z) * 3000) / 2048)


# Radio de la falda por adelante, de la cintura al ruedo (lo mide ropa.py).
SKIRT_FRONT = [0.08 + 0.17 * (i / 10) ** 0.86 for i in range(11)]


def uv_skirt(arc, z):
    return ((1024 + arc * 1250) / 2048, 1 - (1110 + (0.94 - z) * 1500) / 2048)


def uv_sleeve(turn, t):
    return ((8 + turn * 2032) / 2048, 1 - (840 + t * 250) / 2048)


def blush(out):
    """Rubor: una franja suave de cachete a cachete, mas fuerte bajo los ojos."""
    h, w = 256, 640
    v, u = np.mgrid[0:h, 0:w].astype(np.float32)
    x, y = np.abs((u + 0.5) / w * 2 - 1), 1 - (v + 0.5) / h * 2
    cheek = np.exp(-(((x - 0.56) / 0.26) ** 2 + ((y - 0.02) / 0.42) ** 2))
    band = 0.42 * np.exp(-((x / 0.60) ** 4 + ((y - 0.02) / 0.34) ** 2))
    a = np.clip(cheek * 0.78 + band * (1 - cheek), 0, 1) * soft(1.0, 0.75, np.abs(y)) * soft(1.0, 0.88, x)
    im = np.dstack([np.broadcast_to(rgb("f2847e"), (h, w, 3)), a * 0.80])
    Image.fromarray((im * 255 + 0.5).astype(np.uint8), "RGBA").save(out / "ella_rubor.png")


def dress(out):
    n = 2048
    rng = np.random.default_rng(5)
    big = Image.new("L", (n * 2, n * 2), 0)
    faint = Image.new("L", (n * 2, n * 2), 0)
    d, f = ImageDraw.Draw(big), ImageDraw.Draw(faint)
    F = lambda x, z, b=False: tuple(2 * v for v in ((1440 - x * 3000 if b else 480 + x * 3000), 20 + (1.18 - z) * 3000))
    K = lambda a, z: (2 * (1024 + a * 1250), 2 * (1110 + (0.94 - z) * 1500))
    # Canesu: tablitas a los lados de la tapeta, borde de puntilla.
    for s in (-1, 1):
        d.line([F(s * 0.0115, 1.085), F(s * 0.0115, 0.90)], fill=210, width=5)
        for x, w in ((0.018, 4), (0.0235, 4), (0.029, 4), (0.0345, 4)):
            d.line([F(s * x, 1.080), F(s * x * 0.94, 0.90)], fill=150, width=w)
        zig = [F(s * (0.0415 + (0.0016 if i % 2 else -0.0016)), 1.080 - i * 0.0030) for i in range(60)]
        d.line(zig, fill=190, width=4)
        for i in range(9):                                            # Fruncido sobre la cintura.
            x = 0.050 + i * 0.0068 + rng.uniform(-0.002, 0.002)
            f.line([F(s * x, 0.903), F(s * (x + 0.002), 0.905 + rng.uniform(0.020, 0.070))], fill=170, width=5)
    for i in range(24):
        x = -0.095 + i * 0.0082 + rng.uniform(-0.002, 0.002)
        f.line([F(x, 0.903, True), F(x, 0.905 + rng.uniform(0.020, 0.055), True)], fill=160, width=5)
    # Falda.
    for s in (-1, 1):
        d.line([K(s * 0.0125, 0.94), K(s * 0.0125, 0.31)], fill=200, width=4)
        d.line([K(s * 0.0195, 0.94), K(s * 0.0205, 0.31)], fill=120, width=3)
        d.line([K(s * 0.0265, 0.94), K(s * 0.0285, 0.31)], fill=120, width=3)
        d.line([K(s * (0.0355 + 0.004 * i / 210 + (0.0019 if i % 2 else -0.0019)), 0.94 - i * 0.0030) for i in range(210)], fill=190, width=3)
    d.line([K(-0.81, 0.334), K(0.81, 0.334)], fill=110, width=3)
    for i in range(64):
        a = -0.27 + i * 0.0085 + rng.uniform(-0.003, 0.003)
        if abs(a) > 0.045:
            k = rng.uniform(0.04, 0.16)
            f.line([K(a, 0.915), K(a * (1 + k * 1.9), 0.915 - k)], fill=int(rng.uniform(90, 190)), width=4)
    # Mangas: fruncido del hombro, del lazo y del volado.
    for i in range(40):
        x = (i + rng.uniform(0.2, 0.8)) / 40
        S = lambda t: (2 * (8 + x * 2032), 2 * (840 + t * 250))
        f.line([S(0.0), S(rng.uniform(0.04, 0.12))], fill=120, width=5)
        f.line([S(0.695), S(0.695 - rng.uniform(0.05, 0.13))], fill=170, width=5)
        f.line([S(0.735), S(0.735 + rng.uniform(0.04, 0.12))], fill=170, width=5)
    f.line([(0, 2 * (840 + 0.965 * 250)), (4096, 2 * (840 + 0.965 * 250))], fill=170, width=4)
    small = lambda im: np.asarray(im.resize((n, n), Image.LANCZOS), np.float32) / 255
    k = Canvas(n, n, "fdfbf8")
    k.lay(blur(small(faint), 1.2), "cfc8d2", 0.9)
    k.lay(small(big), "aaa3b0", 0.95)
    save(k.c, out / "ella_vestido.png")


if __name__ == "__main__":
    out = pathlib.Path(sys.argv[2])
    out.mkdir(parents=True, exist_ok=True)
    palette(out)
    face(sys.argv[1], out)
    iris(out)
    hair(out)
    dress(out)
    blush(out)
    print("PINTADO", out)
