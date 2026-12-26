"""Prepara las canciones y los ruidos de luna/musica. Uso: python luna/canciones.py <carpeta de las canciones> <ffmpeg>  (numpy, scipy)

Las canciones quedan LIMPIAS: el casete y el vinilo los hace el juego (luna/musica.gd). Para sumar una:
una fila en CANCIONES, su dibujo en MUSICA de arte.py y su fila en Musica.LISTA.
Sin argumentos rehace solo los ruidos.
"""
import os, re, subprocess as sp, sys
from concurrent.futures import ThreadPoolExecutor
import numpy as np
from scipy.signal import fftconvolve, butter, sosfilt

AQUI = os.path.join(os.path.dirname(os.path.abspath(__file__)), "musica")
R = 44100
FUERZA = -16.0 # LUFS, todas igual

# A las acuarelas les sobran medios graves y les falta aire; a la de 8 bits, al reves.
PIANO = "highpass=f=38,equalizer=f=330:t=q:w=0.8:g=-3,lowshelf=f=95:g=1.5,equalizer=f=2600:t=q:w=0.7:g=3,highshelf=f=5000:g=5"
FICHIN = "highpass=f=42,equalizer=f=3000:t=q:w=0.8:g=-3,highshelf=f=6000:g=-7,lowpass=f=11000"
CANCIONES = { # id: [archivo, ecualizacion, sala, [silencio desde, hasta, cuanto queda]]
    "stoneman": ["Stone Man - Chiptune.mp3", FICHIN, 0.20, None],
    "tired": ["Acuarelas/Tired Young Man.mp3", PIANO, 0.0, [267.4, 276.0, 3.0]],
    "bones": ["Acuarelas/Bones.mp3", PIANO, 0.0, None],
    "eyes": ["Acuarelas/Black & White Eyes.mp3", PIANO, 0.0, None],
    "olympus": ["Acuarelas/Battle of Olympus.mp3", PIANO, 0.0, None],
}

def correr(ff, args, x=None):
    return sp.run([ff, "-v", "error", "-threads", "1", *args], input=x, stdout=sp.PIPE, check=True).stdout

CRUDO = ["-f", "f32le", "-ar", str(R), "-ac", "2"]

def fuerza(ff, x):
    e = sp.run([ff, "-hide_banner", "-nostats", *CRUDO, "-i", "-", "-af", "ebur128", "-f", "null", "-"], input=x.tobytes(), stderr=sp.PIPE).stderr.decode(errors="replace")
    return float(re.search(r"I:\s+(-?[\d.]+)", e[e.rindex("Summary"):]).group(1))

def sala(x, cuanto):
    """Un cuarto chico, distinto de cada lado: le da ancho a lo que era mono."""
    r = np.random.default_rng(937)
    t = np.arange(int(R * 0.9)) / R
    lp = butter(2, 3200, fs=R, output="sos")
    for c in range(2):
        ir = sosfilt(lp, r.normal(size=len(t)) * np.exp(-t * 7.5) * np.clip((t - 0.012) * 60, 0, 1))
        ir *= cuanto / np.sqrt((ir ** 2).sum())
        x[:, c] += fftconvolve(x.mean(1), ir)[:len(x)].astype("f")
    return x

def cancion(ff, de, que):
    archivo, eq, cuarto, corte = CANCIONES[que]
    x = np.frombuffer(correr(ff, ["-i", os.path.join(de, archivo), "-af", eq, *CRUDO, "-"]), "<f4").reshape(-1, 2).copy()
    if cuarto: x = sala(x, cuarto)
    if corte: # se funde el final del silencio con lo que sigue
        a, b, queda = corte
        i, j, f = int((a + queda) * R), int(b * R), R // 2
        k = np.linspace(0, 1, f)[:, None].astype("f")
        x = np.vstack([x[:i - f], x[i - f:i] * (1 - k) + x[j - f:j] * k, x[j:]])
    suena = np.where(np.abs(x).max(1) > 0.002)[0]
    x = x[max(suena[0] - int(0.05 * R), 0):suena[-1] + R // 2].copy()
    x[:400] *= np.linspace(0, 1, 400)[:, None]
    x[-R // 2:] *= np.linspace(1, 0, R // 2)[:, None]
    x *= 10 ** ((FUERZA - fuerza(ff, x)) / 20)
    sale = os.path.join(AQUI, que + ".ogg")
    correr(ff, [*CRUDO, "-i", "-", "-af", "alimiter=limit=0.84:level=0:latency=1", "-map_metadata", "-1", "-c:a", "libvorbis", "-q:a", "4", "-y", sale], x.astype("<f4").tobytes())
    return "%-9s %6.1f s  %4.1f MB" % (que, len(x) / R, os.path.getsize(sale) / 1e6)

# ---------- los ruidos ----------
az = np.random.default_rng(1977)

def filtro(x, tipo, f, orden=2): return sosfilt(butter(orden, f, tipo, fs=R, output="sos"), x)

def bucle(x, n):
    """El sobrante se funde con el principio: la vuelta no se nota."""
    c = len(x) - n
    k = np.linspace(0, 1, c)
    x[:c] = x[:c] * np.sqrt(k) + x[n:] * np.sqrt(1 - k)
    return x[:n]

def golpe(x, t, tonos, fuerza_, cae, ruido=0.6):
    """Plastico contra plastico: unas resonancias cortas y un chasquido."""
    i = int(t * R)
    n = min(int(R * 0.25), len(x) - i)
    u = np.arange(n) / R
    y = sum(np.sin(2 * np.pi * f * u + az.uniform(0, 6)) * np.exp(-u * cae * (0.7 + f / 2500)) / (1 + k * 0.6) for k, f in enumerate(tonos))
    y += ruido * filtro(az.normal(size=n), "low", 5200) * np.exp(-u * cae * 2.6)
    x[i:i + n] += fuerza_ * y * np.minimum(u * 2500, 1)

def roce(x, t, dura, f, fuerza_):
    i, n = int(t * R), int(dura * R)
    u = np.linspace(0, 1, n)
    x[i:i + n] += fuerza_ * filtro(az.normal(size=n), "band", f) * np.sin(np.pi * u) ** 1.5 * (0.7 + 0.3 * np.sin(u * 70))

def escribir(nombre, x, pico):
    from scipy.io import wavfile
    wavfile.write(os.path.join(AQUI, nombre + ".wav"), R, (np.clip(x / np.abs(x).max() * pico, -1, 1) * 32767).astype("<i2"))

def ruidos():
    # El casete: soplido, un zumbido de motor y la cinta que raspa.
    n = R * 7
    x = filtro(filtro(az.normal(size=n + R), "low", 6500, 1), "high", 500, 1)
    x *= 1 + 0.10 * np.interp(np.arange(n + R), np.linspace(0, n + R, 60), az.normal(size=60))
    x = bucle(x, n)
    t = np.arange(n) / R
    x = x / x.std() + 0.22 * np.sin(2 * np.pi * 100 * t) + 0.10 * np.sin(2 * np.pi * 300 * t)
    escribir("soplido", x, 0.5)
    # El vinilo: seis vueltas de 33 y 1/3. Rumor, polvo parejo y unas pocas marcas que vuelven con cada vuelta.
    v = 1.8
    n = int(R * v * 6)
    rumor = bucle(filtro(filtro(az.normal(size=n + R), "low", 90), "high", 22), n)
    polvo = bucle(filtro(az.normal(size=n + R), "band", (900, 6000), 1), n)
    x = 1.1 * rumor / rumor.std() + 0.30 * polvo / polvo.std()
    def chispa(i, f):
        k = int(R * az.uniform(0.0004, 0.0022))
        u = np.arange(k * 6) / k
        y = np.exp(-u) * np.sin(u * az.uniform(2, 7) + az.uniform(0, 6)) * f
        for a in range(len(y)): x[(i + a) % n] += y[a]
    for _ in range(int(v * 6 * 26)): chispa(az.integers(n), 1.6 * az.pareto(2.6) + 0.8)
    for f in (0.13, 0.41, 0.78): # la raya
        for k in range(6): chispa(int((k + f + az.normal(0, 0.002)) * v * R), az.uniform(5, 9))
    escribir("fritura", np.tanh(x / 16) * 16, 0.6)
    x = np.zeros(int(R * 1.3)) # entra el casete, se acomoda y cierra la tapa
    roce(x, 0.02, 0.34, (900, 4200), 0.25)
    golpe(x, 0.36, [520, 1340, 2650], 0.45, 55)
    golpe(x, 0.42, [780, 1900], 0.22, 80)
    golpe(x, 0.98, [240, 610, 1480], 1.0, 34)
    golpe(x, 1.015, [900, 2200], 0.35, 70)
    escribir("tapa", x, 0.8)
    x = np.zeros(int(R * 0.5)) # la tecla
    golpe(x, 0.01, [1150, 2600], 0.4, 90)
    golpe(x, 0.075, [290, 820, 1700], 1.0, 42)
    escribir("tecla", x, 0.8)
    x = np.zeros(int(R * 0.6)) # la tecla que salta
    golpe(x, 0.01, [340, 980, 2100], 1.0, 48)
    golpe(x, 0.055, [700, 1650], 0.4, 70)
    golpe(x, 0.10, [420, 1200], 0.15, 60)
    escribir("salta", x, 0.8)
    x = np.zeros(int(R * 0.9)) # la pua: un golpe sordo y el surco
    golpe(x, 0.02, [62, 118, 190], 1.0, 16, 0.25)
    golpe(x, 0.05, [900, 1700], 0.12, 60)
    roce(x, 0.06, 0.6, (300, 3000), 0.10)
    escribir("pua", x, 0.8)

if __name__ == "__main__":
    os.makedirs(AQUI, exist_ok=True)
    ruidos()
    if len(sys.argv) > 2:
        with ThreadPoolExecutor(5) as p:
            for r in p.map(lambda q: cancion(sys.argv[2], sys.argv[1], q), CANCIONES): print(r, flush=True)
