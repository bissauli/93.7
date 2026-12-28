"""Las dos canciones de la vuelta. Salen en luna/musica/original: no van al repo.
pier: entera, solo sin el silencio del final; el minijuego dura lo que ella (Comer.DURA).
endstart: mas corta, para los creditos: el comienzo de verdad y el final de verdad, unidos en el mismo golpe del compas.
Uso: python luna/creditos.py "<End & Start Again.mp3>" "<My Lover's On The Pier.mp3>"  (numpy, scipy, soundfile)"""
import os, sys
import numpy as np, soundfile as sf
from scipy.signal import stft

AQUI = os.path.join(os.path.dirname(os.path.abspath(__file__)), "musica", "original")
DE, A = 44.46, 252.14 # donde se deja la primera parte y donde se entra a la ultima: los dos compases que mas se parecen
FIN = 346.0
CRUZA = 0.35 # segundos
FUERZA = 0.155 # rms de la parte llena, como los otros lados B

def golpes(x, r):
    _, _, z = stft(x, r, nperseg=1024, noverlap=1024 - 64)
    return np.maximum(np.diff(np.log1p(200 * np.abs(z)), axis=1), 0).sum(0)

def main():
    x, r = sf.read(sys.argv[1], dtype="float32")
    m = x.mean(1)
    # Ajuste fino: se corre la entrada hasta que los golpes caen juntos.
    w = 6.0
    a = golpes(m[int((DE - w / 2) * r):int((DE + w / 2) * r)], r); a -= a.mean()
    mejor = max(((float((a * (lambda b: b[:len(a)] - b[:len(a)].mean())(golpes(m[int((A + d - w / 2) * r):int((A + d + w / 2) * r) + 128], r))).sum()), d) for d in np.arange(-0.06, 0.0601, 0.002)))[1]
    i, j, n = int(DE * r), int((A + mejor) * r), int(CRUZA * r)
    k = np.linspace(0, np.pi / 2, n, dtype="float32")[:, None]
    y = np.vstack([x[:i - n // 2], x[i - n // 2:i - n // 2 + n] * np.cos(k) + x[j - n // 2:j - n // 2 + n] * np.sin(k), x[j - n // 2 + n:int(FIN * r)]])
    y[-r:] *= np.linspace(1, 0, r, dtype="float32")[:, None]
    print("corrido %.3f s, union en %.2f s" % (mejor, DE))
    escribir(y, r, 60, 110, "endstart")
    if len(sys.argv) > 2:
        x, r = sf.read(sys.argv[2], dtype="float32")
        x = x[:np.where(np.abs(x).max(1) > 0.003)[0][-1] + r // 4]
        x[-r // 4:] *= np.linspace(1, 0, r // 4, dtype="float32")[:, None]
        escribir(x, r, 0, len(x) / r, "pier")

def escribir(y, r, de, a, nombre):
    y = y * FUERZA / np.sqrt((y[int(de * r):int(a * r)] ** 2).mean())
    y = np.where(np.abs(y) > 0.8, np.sign(y) * (0.8 + 0.18 * np.tanh((np.abs(y) - 0.8) / 0.18)), y)
    os.makedirs(AQUI, exist_ok=True)
    sale = os.path.join(AQUI, nombre + ".ogg")
    with sf.SoundFile(sale, "w", r, 2, format="OGG", subtype="VORBIS") as f:
        for q in range(0, len(y), r): f.write(y[q:q + r]) # de a poco: de una vez se cuelga
    print("%-9s %.2f s, %.1f MB, pico %.2f" % (nombre, len(y) / r, os.path.getsize(sale) / 1e6, np.abs(y).max()))

if __name__ == "__main__": main()
