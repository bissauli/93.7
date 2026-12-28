"""Prepara las canciones de luna/musica (los ruidos de la casetera, grabados.py). Uso: python luna/canciones.py <carpeta de las canciones> <ffmpeg>  (numpy, scipy)

Las canciones quedan LIMPIAS: lo de casete lo hace el juego (luna/musica.gd). Para sumar una:
una fila en CANCIONES, su dibujo en MUSICA de arte.py y su fila en Musica.LISTA.

El lado B (las grabaciones originales, en luna/musica/original; no van al repo):
python luna/canciones.py --originales <carpeta> <ffmpeg>   (soundfile), despues de tener los lados A.
"""
import os, re, subprocess as sp, sys
from concurrent.futures import ThreadPoolExecutor
import numpy as np
from scipy.signal import fftconvolve, butter, sosfilt

AQUI = os.path.join(os.path.dirname(os.path.abspath(__file__)), "musica")
R = 44100
FUERZA = -16.0 # LUFS, todas igual

# Son todas de 8 bits. FICHIN le baja el brillo a la mas chillona; a las otras les falta aire y se lo da la suya.
FICHIN = "highpass=f=42,equalizer=f=3000:t=q:w=0.8:g=-3,highshelf=f=6000:g=-7,lowpass=f=11000"
CLARA = "highpass=f=42,lowshelf=f=95:g=-2,equalizer=f=2400:t=q:w=0.7:g=2.5,lowpass=f=12000"
OSCURA = "highpass=f=42,lowshelf=f=95:g=-1,equalizer=f=2200:t=q:w=0.7:g=5,highshelf=f=4500:g=5,lowpass=f=12000"
OTRAS = "A Whisper and a Sigh - 8-bit/"
CANCIONES = { # id: [archivo, ecualizacion, sala, [silencio desde, hasta, cuanto queda]]
    "stoneman": ["Stone Man - Chiptune.mp3", FICHIN, 0.20, None],
    "tired": [OTRAS + "Tired Young Man - 8-bit.mp3", OSCURA, 0.20, [267.4, 276.0, 3.0]],
    "bones": [OTRAS + "Bones - 8-bit.mp3", OSCURA, 0.20, None],
    "eyes": [OTRAS + "Black & White Eyes - 8-bit.mp3", CLARA, 0.20, None],
    "olympus": [OTRAS + "Battle of Olympus - 8-bit.mp3", CLARA, 0.20, None],
}

# El lado B: [archivo, segundos que hay que sacarle al principio para que caiga justo sobre el lado A].
# Medidos comparando los golpes de cada una con los de su 8-bit: no se corren a lo largo del tema.
ORIGINALES = {
    "stoneman": ["Y2Mate.is - Syd Matters - Stone Man Official Audio.mp3", 0.058],
    "tired": ["Syd Matters - Tired Young Man (Official Audio).mp3", 0.169],
    "bones": ["Syd Matters - Bones (Official Audio).mp3", 0.300],
    "eyes": ["Syd Matters - Black & White Eyes (Official Audio).mp3", 0.145],
    "olympus": ["Syd Matters - Battle of Olympus (Official Audio).mp3", 0.261],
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

def sin_silencio(x, corte):
    """Acorta un silencio largo: se funde su final con lo que sigue. Los dos lados igual."""
    if not corte: return x
    a, b, queda = corte
    i, j, f = int((a + queda) * R), int(b * R), R // 2
    k = np.linspace(0, 1, f)[:, None].astype("f")
    return np.vstack([x[:i - f], x[i - f:i] * (1 - k) + x[j - f:j] * k, x[j:]])

def escribir_cancion(ff, x, sale):
    x *= 10 ** ((FUERZA - fuerza(ff, x)) / 20)
    correr(ff, [*CRUDO, "-i", "-", "-af", "alimiter=limit=0.84:level=0:latency=1", "-map_metadata", "-1", "-c:a", "libvorbis", "-q:a", "4", "-y", sale], x.astype("<f4").tobytes())
    return sale

def original(ff, de, que):
    """Sin ecualizar ni sala: solo el mismo reloj y la misma fuerza que el lado A."""
    import soundfile as sf
    archivo, adelanto = ORIGINALES[que]
    x = np.frombuffer(correr(ff, ["-i", os.path.join(de, archivo), *CRUDO, "-"]), "<f4").reshape(-1, 2).copy()
    x = sin_silencio(x, CANCIONES[que][3])[int(round(adelanto * R)):]
    largo = sf.info(os.path.join(AQUI, que + ".ogg")).frames
    fin = max(np.where(np.abs(x).max(1) > 0.002)[0][-1] + R // 2, largo) # nunca mas corto que el lado A
    x = np.vstack([x, np.zeros((max(fin - len(x), 0), 2), "f")])[:fin]
    x[:400] *= np.linspace(0, 1, 400)[:, None]
    os.makedirs(os.path.join(AQUI, "original"), exist_ok=True)
    sale = escribir_cancion(ff, x, os.path.join(AQUI, "original", que + ".ogg"))
    return "%-9s %6.1f s  %4.1f MB  (lado A %.1f s)" % (que, len(x) / R, os.path.getsize(sale) / 1e6, largo / R)

def cancion(ff, de, que):
    archivo, eq, cuarto, corte = CANCIONES[que]
    x = np.frombuffer(correr(ff, ["-i", os.path.join(de, archivo), "-af", eq, *CRUDO, "-"]), "<f4").reshape(-1, 2).copy()
    if cuarto: x = sala(x, cuarto)
    x = sin_silencio(x, corte)
    suena = np.where(np.abs(x).max(1) > 0.002)[0]
    x = x[max(suena[0] - int(0.05 * R), 0):suena[-1] + R // 2].copy()
    x[:400] *= np.linspace(0, 1, 400)[:, None]
    x[-R // 2:] *= np.linspace(1, 0, R // 2)[:, None]
    sale = escribir_cancion(ff, x, os.path.join(AQUI, que + ".ogg"))
    return "%-9s %6.1f s  %4.1f MB" % (que, len(x) / R, os.path.getsize(sale) / 1e6)


if __name__ == "__main__":
    os.makedirs(AQUI, exist_ok=True)
    if sys.argv[1:2] == ["--originales"]:
        with ThreadPoolExecutor(5) as p:
            for r in p.map(lambda q: original(sys.argv[3], sys.argv[2], q), ORIGINALES): print(r, flush=True)
        sys.exit()
    if len(sys.argv) > 2:
        with ThreadPoolExecutor(5) as p:
            for r in p.map(lambda q: cancion(sys.argv[2], sys.argv[1], q), CANCIONES): print(r, flush=True)
