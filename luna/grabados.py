"""Corta las grabaciones del mundo: agua, pasos, bocados, viento, grillos. Todas CC0; de donde sale cada una, en luna/sonidos/CREDITOS.md.
Uso: python luna/grabados.py CARPETA   (soundfile, numpy, scipy). En CARPETA van con el numero de freesound (574869.mp3) o el nombre de opengameart (oga_*.wav, zip/*.ogg)."""
import math, pathlib, sys
import numpy as np, soundfile as sf
from scipy.signal import butter, sosfiltfilt, resample_poly

R = 44100
SALE = pathlib.Path(__file__).parent / "sonidos"
DE = pathlib.Path(sys.argv[1])

def leer(n):
    x, r = sf.read(DE / n, dtype="float64", always_2d=True)
    x = x.mean(1)
    if r != R:
        g = math.gcd(r, R)
        x = resample_poly(x, R // g, r // g)
    return x

pasa = lambda x, a, b: sosfiltfilt(butter(2, [a, b], "band", fs=R, output="sos"), x)
db = lambda x: 20 * np.log10(np.sqrt((x ** 2).mean()) + 1e-9)

def bordes(y, entra, sale):
    y = y.copy()
    i, o = max(int(entra * R), 1), max(int(sale * R), 1)
    y[:i] *= np.linspace(0, 1, i)
    y[-o:] *= np.linspace(1, 0, o) ** 2
    return y

def corte(x, a, b, entra=0.004, sale=0.06): return bordes(x[int(a * R):int(b * R)], entra, sale)

def grabar(n, x, fuerza, tope=0.89):
    """fuerza: rms en dB de la parte que suena; si algun pico no entra, baja todo."""
    e = np.sqrt(np.convolve(x ** 2, np.ones(882) / 882, "same"))
    x = x * 10 ** (fuerza / 20) / np.sqrt((x[e > e.max() * 0.25] ** 2).mean())
    x *= min(1.0, tope / np.abs(x).max())
    with sf.SoundFile(SALE / n, "w", R, 1, "VORBIS" if n.endswith("ogg") else "PCM_16") as f:
        for i in range(0, len(x), 4096): f.write(x[i:i + 4096].astype("float32")) # de una vez, libsndfile se cae con el ogg
    print(f"{n:16} {len(x) / R:5.2f} s  rms {db(x):6.1f}  pico {20 * np.log10(np.abs(x).max()):5.1f}")

def bucle(n, x, a, dura, cruza, fuerza):
    """El final se funde sobre el principio: se repite sin que se note."""
    c, d = int(cruza * R), int(dura * R)
    y = x[int(a * R):int(a * R) + d + c].copy()
    s = np.sqrt(np.linspace(0, 1, c))
    y[:c] = y[:c] * s + y[d:d + c] * s[::-1]
    grabar(n, y[:d], fuerza)

def parejo(x, dura, cruza):
    """Donde empieza el tramo mas parejo: el que menos sobresale."""
    k = R // 10
    e = np.sqrt((x[:len(x) // k * k].reshape(-1, k) ** 2).mean(1)) + 1e-9
    v = int((dura + cruza) * 10)
    return min(range(0, len(e) - v, 3), key=lambda i: np.percentile(e[i:i + v], 97) / np.median(e[i:i + v])) / 10

def golpes(x, cuantos, largo, separa=0.32, antes=0.03):
    """Los golpes que mas se destacan de lo que suena justo antes, con fuerza parecida entre si."""
    k = R // 100
    e = np.sqrt((x[:len(x) // k * k].reshape(-1, k) ** 2).mean(1)) + 1e-9
    s = int(separa * 100)
    c = []
    for i in range(20, len(e) - int(largo * 100) - 2):
        if e[i] == e[max(i - s, 0):i + s].max():
            j = i
            while j > i - 12 and e[j - 1] > e[i] * 0.18: j -= 1 # donde arranca
            c.append((20 * np.log10(e[i] / np.median(e[max(j - 14, 0):max(j - 3, 1)])), 20 * np.log10(e[i]), j / 100))
    medio = np.median([q[1] for q in c])
    c = sorted((q for q in c if abs(q[1] - medio) < 5.0), reverse=True)[:cuantos]
    print("   destacan", [f"{q[0]:.0f} dB en {q[2]:.2f}" for q in c])
    return [corte(x, max(q[2] - antes, 0), q[2] - antes + largo, 0.012, largo * 0.45) for q in c]

def serie(n, lista, fuerza):
    for i, y in enumerate(lista): grabar(f"{n}{i}.wav", y, fuerza)

def tono(x):
    """La nota, por autocorrelacion."""
    y = x[int(0.08 * R):int(0.60 * R)] * np.hanning(int(0.60 * R) - int(0.08 * R))
    f = np.abs(np.fft.rfft(y, 1 << 18)) ** 2
    a = np.fft.irfft(f)
    i = np.arange(int(R / 1400), int(R / 90))
    p = a[i] / a[0]
    return R / i[np.where(p > p.max() * 0.93)[0][0]:][:40][np.argmax(p[np.where(p > p.max() * 0.93)[0][0]:][:40])]

# El rio, debajo de un muelle; el viento, en hojas; los grillos, en la sierra, sin el rumor del camino.
x = pasa(leer("574869.mp3"), 90, 12000)
bucle("rio.ogg", x, parejo(x, 16, 2), 16, 2, -20)
x = pasa(leer("718411.mp3"), 120, 9000)
bucle("viento.ogg", x, parejo(x, 18, 3), 18, 3, -20)
x = pasa(leer("552157.mp3"), 2200, 15000)
bucle("grillos.ogg", x, parejo(x, 12, 2), 12, 2, -24)
x = pasa(leer("366159.mp3"), 45, 5000)
bucle("hondo.ogg", x, parejo(x, 14, 3), 14, 3, -20)
grabar("pajaro.wav", corte(pasa(leer("164483.mp3"), 900, 15000), 1.90, 3.95, 0.02, 0.15), -20)
x = pasa(leer("364893.mp3"), 35, 6000)
a = parejo(x, 4.5, 0.1)
grabar("ronroneo.wav", corte(x, a, a + 4.5, 0.5, 1.2), -20)

# Los pasos: pasto seco, arena mojada, tablas y el agua a las rodillas.
serie("pasto", golpes(pasa(leer("578453.mp3"), 120, 13000), 5, 0.42), -20)
serie("arena", golpes(pasa(leer("455062.mp3"), 70, 13000), 5, 0.36), -20)
serie("madera", golpes(pasa(leer("798870.mp3"), 60, 11000), 5, 0.34), -20)
serie("vado", golpes(pasa(leer("553863.mp3"), 90, 13000), 4, 0.75, 0.6), -20)

# Comer: tragos cortos; el mordisco que se recibe; burbujas; salir del agua y volver a entrar.
serie("trago", golpes(pasa(leer("272228.mp3"), 80, 9000), 5, 0.26, 0.5), -18)
grabar("mordida.wav", bordes(pasa(leer("zip/splash_04.ogg"), 60, 9000), 0.004, 0.2), -18)
serie("burbuja", [bordes(pasa(leer(n), 120, 9000), 0.01, 0.08) for n in ["oga_bubbles-single1.wav", "oga_bubbles-single2.wav", "zip/bubble_01.ogg", "zip/bubble_02.ogg"]], -20)
serie("burbujeo", golpes(pasa(leer("529383.mp3"), 120, 9000), 3, 1.3, 1.6, 0.1), -20)
x = pasa(leer("oga_splash1_0.wav"), 70, 13000)
grabar("salpica.wav", corte(x, 0.50, 2.3, 0.02, 0.8), -18)

# Levantar la camara y apoyarla en la madera.
serie("levanta", golpes(pasa(leer("569534.mp3"), 120, 14000), 2, 0.7, 0.8), -22)
serie("apoya", golpes(pasa(leer("481870.mp3"), 70, 12000), 2, 0.6, 0.9), -20)

# Una nota de kalimba de verdad, llevada a re: Sonido la sube y la baja.
x = pasa(leer("659909.mp3"), 90, 14000)
i = int(np.argmax(np.abs(x) > np.abs(x).max() * 0.2))
x = x[max(i - 200, 0):]
f = tono(x)
k = 293.66 / f
k *= 2.0 ** -round(math.log2(k)) # el re mas cercano
print(f"   la kalimba da {f:.1f} Hz; queda en {f * k:.1f}")
y = np.interp(np.arange(int(len(x) / k)) * k, np.arange(len(x)), x)
grabar("nota.wav", bordes(y[:int(2.6 * R)], 0.001, 0.9), -18)

# La casetera, con la misma fuerza que tenian los de antes. Los golpes caen donde los esperan los gestos: la tapa cierra a los
# 0.98 s, la tecla baja a los 0.075 y salta apenas empieza (musica.gd y estuche.gd).
def en_musica(n, x, fuerza):
    global SALE
    antes, SALE = SALE, SALE.parent / "musica"
    grabar(n, x, fuerza)
    SALE = antes

x = pasa(leer("662965.mp3"), 110, 14000)
en_musica("tapa.wav", corte(x, 3.54, 4.84, 0.02, 0.2), -17)
x = pasa(leer("624637.mp3"), 110, 14000)
en_musica("tecla.wav", corte(x, 4.365, 4.80, 0.006, 0.2), -17)
en_musica("salta.wav", corte(x, 2.42, 2.95, 0.003, 0.2), -17)
x = pasa(leer("443339.mp3"), 260, 9000)
a, c, d = int(parejo(x, 7, 1) * R), R, 7 * R
y = x[a:a + d + c].copy()
y[:c] = y[:c] * np.sqrt(np.linspace(0, 1, c)) + y[d:] * np.sqrt(np.linspace(1, 0, c))
en_musica("soplido.wav", y[:d], -18)
x = pasa(leer("545835.mp3"), 180, 11000)
a, c, d = int(parejo(x, 2, 0.4) * R), int(0.4 * R), 2 * R # tiempo.gd la repite mas rapido o mas lento
y = x[a:a + d + c].copy()
y[:c] = y[:c] * np.sqrt(np.linspace(0, 1, c)) + y[d:] * np.sqrt(np.linspace(1, 0, c))
grabar("atras.wav", y[:d], -17)

# ---------- la ballena y la hoja de papel ----------
x = leer("361423.mp3") # un canto de ballena, mas grave: esta es mas grande y tiene sueno
y = corte(x, 3.85, 6.35, 0.15, 0.7)
grabar("ballena.wav", bordes(pasa(np.interp(np.arange(0, len(y), 0.68), np.arange(len(y)), y), 50, 6000), 0.2, 1.0), -18)
grabar("arruga.wav", corte(pasa(leer("725251.mp3"), 90, 15000), 0.45, 4.2, 0.03, 0.5), -19)
grabar("desarruga.wav", corte(pasa(leer("344369.mp3"), 90, 15000), 0.9, 5.6, 0.05, 0.9), -21)
