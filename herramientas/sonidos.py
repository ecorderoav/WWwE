"""Genera los efectos de sonido y una música ambiental sencilla en WAV."""
import os
import numpy as np, wave
SR = 22050
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', 'audio') + os.sep
def guardar(nombre, s):
    s = np.clip(s, -1, 1); d = (s * 32000).astype('<i2')
    with wave.open(OUT + nombre, 'wb') as w:
        w.setnchannels(1); w.setsampwidth(2); w.setframerate(SR); w.writeframes(d.tobytes())
def t(seg): return np.arange(int(SR * seg)) / SR
def env(n, a=0.005, r=0.08):
    e = np.ones(n); na, nr = int(SR * a), int(SR * r)
    e[:na] = np.linspace(0, 1, na); e[-nr:] = np.linspace(1, 0, nr); return e
def cuadrada(f): return np.sign(np.sin(2 * np.pi * np.cumsum(f) / SR))
# salto: barrido ascendente
x = t(0.16); f = np.linspace(330, 880, x.size); guardar('salto.wav', 0.35 * cuadrada(f) * env(x.size, r=0.06))
# pisar: "boing" descendente
x = t(0.14); f = np.linspace(520, 160, x.size); guardar('pisar.wav', 0.45 * np.sin(2*np.pi*np.cumsum(f)/SR) * env(x.size, r=0.05))
# golpe: ruido y tono que baja
x = t(0.25); f = np.linspace(300, 90, x.size)
s = 0.3 * cuadrada(f) + 0.25 * np.random.default_rng(1).uniform(-1, 1, x.size) * np.linspace(1, 0, x.size)
guardar('golpe.wav', s * env(x.size, r=0.1))
# victoria: arpegio
notas = [523.25, 659.25, 783.99, 1046.5]; partes = []
for i, n in enumerate(notas):
    x = t(0.13 if i < 3 else 0.4); partes.append(0.3 * cuadrada(np.full(x.size, n)) * env(x.size, r=0.05 if i < 3 else 0.3))
guardar('victoria.wav', np.concatenate(partes))
# música ambiental (bucle de 16 s): acordes suaves
x = t(16.0); s = np.zeros(x.size)
acordes = [(220.0, 261.63, 329.63), (196.0, 246.94, 293.66), (174.61, 220.0, 261.63), (196.0, 246.94, 329.63)]
for i, ac in enumerate(acordes):
    a, b = i * 4 * SR, (i + 1) * 4 * SR; seg = x[a:b] - x[a]
    e = np.minimum(1, np.minimum(seg / 0.8, (4 - seg) / 0.8))
    for k, n in enumerate(ac):
        s[a:b] += 0.09 * np.sin(2 * np.pi * n * seg + k) * e * (1 + 0.2 * np.sin(2 * np.pi * 0.25 * seg))
    s[a:b] += 0.04 * np.sin(2 * np.pi * ac[0] / 2 * seg) * e
guardar('musica.wav', s)
print('ok')
