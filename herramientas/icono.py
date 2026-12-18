"""Icono del juego: retrato de Rex (dibujo de Erik) con la Tierra reflejada en el visor."""
from PIL import Image, ImageDraw
import numpy as np
from scipy import ndimage

import os
RAIZ = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..')
S = os.path.join(RAIZ, 'assets', 'sprites') + os.sep
rex = np.array(Image.open(S + 'rex_normal.png').convert('RGB')).astype(np.uint8)
H, W, _ = rex.shape
dark = rex.astype(int).sum(2) < 300
lab, _ = ndimage.label(dark)
visor = lab == lab[56, 62]
# El tramado de la derecha del casco toca el visor: se separa con una apertura y se queda la parte grande
abierto = ndimage.binary_opening(visor, structure=np.ones((3, 3)))
lab2, _ = ndimage.label(abierto)
visor = ndimage.binary_dilation(lab2 == lab2[56, 62], iterations=1) & visor

out = rex.copy()
# 1) Interior del visor: azul noche en franjas, más claro arriba (reflejo del espacio)
ys, xs = np.where(visor)
y0, y1 = ys.min(), ys.max()
bandas = [(30, 44, 96), (24, 34, 78), (18, 25, 60), (13, 18, 45), (9, 12, 32)]
for y, x in zip(ys, xs):
    t = (y - y0) / max(1, (y1 - y0))
    out[y, x] = bandas[min(len(bandas) - 1, int(t * len(bandas)))]

# 2) La Tierra del juego, reducida, con la paleta del fondo del menú
menu = Image.open(S + 'fondo_menu.png').convert('RGB')
c = menu.crop((552, 16, 624, 88))  # Tierra centrada en (36, 36), radio ~31
D = 25
peq = np.array(c.resize((D, D), Image.LANCZOS)).astype(int)
paleta = np.array([(63, 163, 77), (47, 111, 214), (111, 168, 255), (25, 61, 117), (255, 107, 61)])
cx, cy = 53, 49   # arriba a la izquierda del visor
for j in range(D):
    for i in range(D):
        dx, dy = i - (D - 1) / 2, j - (D - 1) / 2
        if dx * dx + dy * dy > (D / 2 - 0.3) ** 2:
            continue
        x, y = cx - D // 2 + i, cy - D // 2 + j
        if not (0 <= x < W and 0 <= y < H) or not visor[y, x]:
            continue
        col = paleta[np.argmin(((paleta - peq[j, i]) ** 2).sum(1))]
        out[y, x] = col

# 3) Unas estrellas reflejadas
for x, y in [(74, 36), (84, 62), (40, 70), (68, 78), (58, 30), (90, 46)]:
    if visor[y, x]:
        out[y, x] = (238, 243, 238)

img = Image.fromarray(out)

# 4) Icono cuadrado 256 x 256 con esquinas redondeadas
FONDO = (35, 37, 36)
lienzo = Image.new('RGBA', (256, 256), (0, 0, 0, 0))
mascara = Image.new('L', (256, 256), 0)
ImageDraw.Draw(mascara).rounded_rectangle([0, 0, 255, 255], radius=44, fill=255)
base = Image.new('RGBA', (256, 256), FONDO + (255,))
grande = img.resize((244, 244), Image.NEAREST)
base.paste(grande, (6, 10))
lienzo.paste(base, (0, 0), mascara)
lienzo.save(os.path.join(RAIZ, 'assets', 'icono.png'))
tamanos = [(16, 16), (24, 24), (32, 32), (48, 48), (64, 64), (128, 128), (256, 256)]
lienzo.save(os.path.join(RAIZ, 'assets', 'icono.ico'), sizes=tamanos)
print('ok')
