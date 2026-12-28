"""Corta y arma los sonidos grabados del juego: python luna/sonidos.py CARPETA_CON_ORIGINALES ffmpeg
Originales (CC0): 345906.mp3 de freesound.org/s/345906 (Polaroid, satanicupsman) y pencil_write.ogg de opengameart.org/node/132692. Lo demas lo corta grabados.py."""
import subprocess, sys, wave, pathlib
import numpy as np
from scipy.signal import butter, sosfiltfilt

R = 44100
SALE = pathlib.Path(__file__).parent / "sonidos"
de, ffmpeg = pathlib.Path(sys.argv[1]), sys.argv[2]

def leer(n):
    return np.frombuffer(subprocess.run([ffmpeg, "-v", "error", "-i", str(de / n), "-f", "f32le", "-ac", "1", "-ar", str(R), "-"], capture_output=True, check=True).stdout, np.float32).astype(float)

def corte(x, a, b, entra=0.003, sale=0.02):
    y = x[int(a * R):int(b * R)].copy()
    i, o = int(entra * R), int(sale * R)
    y[:i] *= np.linspace(0, 1, i)
    y[-o:] *= np.linspace(1, 0, o) ** 2
    return y

def grabar(n, x, pico):
    x = x / np.abs(x).max() * pico
    with wave.open(str(SALE / n), "wb") as w:
        w.setparams((1, 2, R, 0, "NONE", ""))
        w.writeframes((x * 32767).astype("<i2").tobytes())
    print(f"{n:14} {len(x) / R:.2f} s  rms {20 * np.log10(np.sqrt((x ** 2).mean())):.1f} dB")

pasa = lambda x, a, b: sosfiltfilt(butter(2, [a, b], "band", fs=R, output="sos"), x)

# La Polaroid: el espejo, y el motor recortado para que el golpe del final caiga a los 0.80 s, cuando la foto termina de salir (visor.gd).
p = pasa(leer("345906.mp3"), 70, 14000)
grabar("disparo.wav", corte(p, 0.93, 1.38, 0.002, 0.08), 0.8)
golpe = 2.90 + np.abs(p[int(2.90 * R):int(3.05 * R)]).argmax() / R
f = 0.06
a, b = corte(p, 1.385, 1.385 + 0.42 + f, 0.004, f), corte(p, golpe - 0.38, golpe + 0.62, f, 0.25)
m = np.zeros(int(0.42 * R) + len(b))
a[-int(f * R):] = p[int(1.385 * R) + len(a) - int(f * R):int(1.385 * R) + len(a)] * np.sqrt(np.linspace(1, 0, int(f * R)))
b[:int(f * R)] = p[int((golpe - 0.38) * R):int((golpe - 0.38) * R) + int(f * R)] * np.sqrt(np.linspace(0, 1, int(f * R)))
m[:len(a)] += a
m[len(m) - len(b):] += b
grabar("motor.wav", m, 0.8)
print("golpe en", np.abs(m[int(.6 * R):]).argmax() / R + .6)

# El lapiz: cuatro trazos cortos para pasar por encima, y un garabato para elegir.
l = pasa(leer("pencil_write.ogg"), 250, 13000)
for i, (x, y) in enumerate([(0.00, 0.20), (0.20, 0.40), (0.34, 0.51), (0.62, 0.79)]):
    grabar(f"lapiz{i}.wav", corte(l, x, y, 0.012, 0.07), 0.5)
grabar("garabato.wav", corte(l, 0.80, 1.27, 0.01, 0.12), 0.7)
