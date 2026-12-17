"""Genera los gráficos en pixel art del juego (tiles, astronauta, alien, meta, corazones, lunas y fondos)."""
import os
from PIL import Image, ImageDraw
import random, math
OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', 'sprites') + os.sep

def hexc(h, a=255):
    h = h.lstrip('#'); return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16), a)

def from_ascii(rows, pal, w=16, h=16):
    im = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    for y, r in enumerate(rows):
        for x, ch in enumerate(r):
            if ch in pal and pal[ch] is not None:
                im.putpixel((x, y), pal[ch])
    return im

# ---------------------------------------------------------------- tiles
def tiles(pal, nombre, seed):
    rnd = random.Random(seed)
    L, M, D, C, K = (hexc(pal[k]) for k in ('light', 'mid', 'dark', 'crater', 'outline'))
    def base(top):
        im = Image.new('RGBA', (16, 16), M)
        px = im.load()
        if top:
            for x in range(16):
                px[x, 0] = K
                for y in range(1, 4): px[x, y] = L
                if rnd.random() < 0.35: px[x, 4] = L
        for _ in range(14):
            x, y = rnd.randrange(16), rnd.randrange(5 if top else 0, 16)
            px[x, y] = D
        for _ in range(4):
            x, y = rnd.randrange(16), rnd.randrange(5 if top else 0, 16)
            px[x, y] = L
        return im
    def crater(im, cx, cy, r):
        px = im.load()
        for y in range(16):
            for x in range(16):
                d = ((x - cx) / r) ** 2 + ((y - cy) / (r * 0.75)) ** 2
                if d <= 1.0: px[x, y] = C
                if 1.0 < d <= 1.6 and (x - cx) + (y - cy) > 0: px[x, y] = L
                if 1.0 < d <= 1.6 and (x - cx) + (y - cy) <= 0: px[x, y] = D
    t0 = base(True); crater(t0, 10, 10, 2.6)
    t1 = base(False); crater(t1, 5, 6, 2.8)
    t3 = base(False); crater(t3, 11, 11, 2.2); crater(t3, 4, 12, 1.5)
    t2 = Image.new('RGBA', (16, 16), (0, 0, 0, 0))
    d2 = ImageDraw.Draw(t2)
    d2.rectangle([0, 0, 15, 6], fill=M, outline=K)
    d2.line([1, 1, 14, 1], fill=L)
    for x in (3, 8, 12): t2.putpixel((x, 4), D)
    atlas = Image.new('RGBA', (64, 16), (0, 0, 0, 0))
    for i, t in enumerate((t0, t1, t2, t3)): atlas.paste(t, (i * 16, 0))
    atlas.save(OUT + nombre)

tiles(dict(light='#d4d4dc', mid='#a3a3b1', dark='#7a7a8e', crater='#62627a', outline='#2b2b3a'), 'tiles_luna1.png', 1)
tiles(dict(light='#c3cbf0', mid='#8f97cc', dark='#666ea3', crater='#4f5589', outline='#232644'), 'tiles_luna2.png', 2)

# ---------------------------------------------------------------- astronauta (mirando a la derecha)
PA = {'.': None, 'K': hexc('#1b1b2a'), 'W': hexc('#ecedf5'), 'G': hexc('#a9abbd'), 'V': hexc('#2f6fd6'),
      'v': hexc('#9fd3ff'), 'O': hexc('#e07a2f'), 'D': hexc('#6b6d80')}
cabeza = [
    "................",
    "......KKKKK.....",
    ".....KWWWWWK....",
    "....KWWWVVVVK...",
    "....KWWVvvVVK...",
    "....KWWVVVVVK...",
    "....KWWWWWWWK...",
    "...KKKKKKKKKK...",
    "..KDDKWWWOWWK...",
    "..KDDKWWWWWKWK..",
    "..KDDKWWWWWKWK..",
    "..KKKKWWGWWKK...",
]
piernas = {
    'quieto': ["....KWWKWWK.....", "....KWWKWWK.....", "....KGGKGGK.....", "....KKKKKKK....."],
    'paso1':  ["....KWWKKWWK....", "...KWWK..KWWK...", "...KGGK...KGGK..", "...KKKK...KKKK.."],
    'paso2':  ["....KWWKWWK.....", ".....KWWWWK.....", ".....KGGGGK.....", ".....KKKKKK....."],
    'salto':  ["....KWWWWWWK....", "...KWWKKKWWK....", "...KGGK..KGGK...", "....KK....KK...."],
}
cuadros = [cabeza + piernas[k] for k in ('quieto', 'paso1', 'paso2', 'salto')]
hoja = Image.new('RGBA', (16 * len(cuadros), 16), (0, 0, 0, 0))
for i, c in enumerate(cuadros):
    rows = [r.ljust(16, '.')[:16] for r in c]
    hoja.paste(from_ascii(rows, PA), (i * 16, 0))
hoja.save(OUT + 'astronauta.png')

# ---------------------------------------------------------------- alien de un ojo
PE = {'.': None, 'K': hexc('#1b1b2a'), 'G': hexc('#7bd25a'), 'g': hexc('#4a9e3c'), 'W': hexc('#ffffff'),
      'P': hexc('#1b1b2a'), 'L': hexc('#d8ff8a')}
alien_cuerpo = [
    "................",
    "....L......L....",
    "....K......K....",
    ".....K....K.....",
    ".....KKKKKK.....",
    "....KGGGGGGK....",
    "...KGGKKKKGGK...",
    "...KGKWWWWKGK...",
    "...KGKWPPWKGK...",
    "...KGKWPPWKGK...",
    "...KGGKKKKGGK...",
    "...KGGGGGGGGK...",
    "...KgGGGGGGgK...",
    "....KgggggggK...",
]
alien_pies = [["....KGK..KGK....", "....KK....KK...."], [".....KGKKGK.....", ".....KK..KK....."]]
aplastado = ["................"] * 9 + [
    "................",
    "....KKKKKKKK....",
    "...KGGGGGGGGK...",
    "..KGGKWWWWKGGK..",
    "..KGGGKKKKGGGK..",
    "..KgggggggggggK.",
    "..KKKKKKKKKKKKK.",
]
hoja = Image.new('RGBA', (48, 16), (0, 0, 0, 0))
for i, p in enumerate(alien_pies):
    hoja.paste(from_ascii([r.ljust(16, '.') for r in alien_cuerpo + p], PE), (i * 16, 0))
hoja.paste(from_ascii([r.ljust(16, '.')[:16] for r in aplastado], PE), (32, 0))
hoja.save(OUT + 'alien.png')

# ---------------------------------------------------------------- bandera de meta (16 x 32)
meta = Image.new('RGBA', (16, 32), (0, 0, 0, 0))
d = ImageDraw.Draw(meta)
d.rectangle([2, 2, 4, 31], fill=hexc('#1b1b2a')); d.line([3, 3, 3, 30], fill=hexc('#d8d8e0'))
d.rectangle([1, 0, 5, 2], fill=hexc('#f2c94c'), outline=hexc('#1b1b2a'))
for y in range(4, 14):
    for x in range(5, 15):
        negro = ((x - 5) // 2 + (y - 4) // 2) % 2 == 0
        meta.putpixel((x, y), hexc('#1b1b2a') if negro else hexc('#ffffff'))
d.rectangle([5, 3, 15, 14], outline=hexc('#1b1b2a'))
meta.save(OUT + 'meta.png')

# ---------------------------------------------------------------- corazones (lleno y vacío)
corazon = [
    "................", "................", "................", "................",
    "....KKK..KKK....", "...KRRRKKRRRK...", "..KRrRRRRRRRRK..", "..KRrRRRRRRRRK..",
    "..KRRRRRRRRRRK..", "...KRRRRRRRRK...", "....KRRRRRRK....", ".....KRRRRK.....",
    "......KRRK......", ".......KK.......", "................", "................",
]
PC = {'.': None, 'K': hexc('#1b1b2a'), 'R': hexc('#e5484d'), 'r': hexc('#ffb3b3')}
PV = {'.': None, 'K': hexc('#1b1b2a'), 'R': hexc('#3a3a4e'), 'r': hexc('#4c4c63')}
hoja = Image.new('RGBA', (32, 16), (0, 0, 0, 0))
hoja.paste(from_ascii(corazon, PC), (0, 0)); hoja.paste(from_ascii(corazon, PV), (16, 0))
hoja.save(OUT + 'corazon.png')

# ---------------------------------------------------------------- iconos de las lunas (48 x 48)
def luna(path, base, sombra, crater, seed, r=21, size=48):
    rnd = random.Random(seed)
    im = Image.new('RGBA', (size, size), (0, 0, 0, 0)); px = im.load()
    c = size / 2 - 0.5
    for y in range(size):
        for x in range(size):
            dx, dy = x - c, y - c
            if dx * dx + dy * dy <= r * r:
                px[x, y] = hexc(sombra) if dx + dy > r * 0.55 else hexc(base)
            elif dx * dx + dy * dy <= (r + 1.2) ** 2:
                px[x, y] = hexc('#1b1b2a')
    for _ in range(6):
        ang, dist = rnd.random() * 6.28, rnd.random() * r * 0.7
        cx, cy, cr = c + math.cos(ang) * dist, c + math.sin(ang) * dist, rnd.choice((2, 3, 4))
        for y in range(size):
            for x in range(size):
                if (x - cx) ** 2 + (y - cy) ** 2 <= cr * cr and (x - c) ** 2 + (y - c) ** 2 <= (r - 1) ** 2:
                    px[x, y] = hexc(crater)
    im.save(path)
luna(OUT + 'luna1.png', '#cfd0da', '#a3a4b4', '#8d8ea2', 3)
luna(OUT + 'luna2.png', '#b9c2ee', '#8a93c8', '#6e77ad', 4)

# ---------------------------------------------------------------- fondos (640 x 360)
def tierra(px, W, H, cx, cy, r, seed):
    rnd = random.Random(seed)
    manchas = [(cx + rnd.uniform(-r, r) * 0.7, cy + rnd.uniform(-r, r) * 0.7, rnd.uniform(r * 0.2, r * 0.45)) for _ in range(6)]
    for y in range(int(cy - r - 2), int(cy + r + 3)):
        for x in range(int(cx - r - 2), int(cx + r + 3)):
            dx, dy = x - cx, y - cy; d2 = dx * dx + dy * dy
            if d2 <= r * r:
                col = hexc('#2f6fd6')
                if any((x - mx) ** 2 + (y - my) ** 2 < mr * mr for mx, my, mr in manchas): col = hexc('#3fa34d')
                # la parte "enferma" de la Tierra: grietas rojas
                if abs((dx * 0.8 + dy) - r * 0.15) < 1.2 or abs((dx - dy * 0.6) + r * 0.35) < 1.0: col = hexc('#ff6b3d')
                if dx + dy > r * 0.9: col = tuple(int(v * 0.55) for v in col[:3]) + (255,)
                px[x, y] = col
            elif d2 <= (r + 2) ** 2:
                px[x, y] = hexc('#6fa8ff', 255)

def fondo(path, top, bottom, seed, tierra_pos=None, luna_grande=None):
    W, H = 640, 360
    im = Image.new('RGBA', (W, H)); px = im.load()
    t, b = hexc(top), hexc(bottom)
    for y in range(H):
        k = y / (H - 1)
        col = tuple(int(t[i] + (b[i] - t[i]) * k) for i in range(3)) + (255,)
        for x in range(W): px[x, y] = col
    rnd = random.Random(seed)
    for _ in range(260):
        x, y, v = rnd.randrange(W), rnd.randrange(H), rnd.choice((120, 160, 200, 255))
        px[x, y] = (v, v, min(255, v + 20), 255)
    for _ in range(22):
        x, y = rnd.randrange(2, W - 2), rnd.randrange(2, H - 2)
        for ddx, ddy in ((0, 0), (1, 0), (-1, 0), (0, 1), (0, -1)): px[x + ddx, y + ddy] = (255, 255, 255, 255)
    if luna_grande:
        cx, cy, r = luna_grande
        for y in range(cy - r, cy + r + 1):
            for x in range(cx - r, cx + r + 1):
                dx, dy = x - cx, y - cy
                if dx * dx + dy * dy <= r * r:
                    px[x, y] = hexc('#b9bac8') if dx + dy < r * 0.6 else hexc('#8d8ea2')
        for ox, oy, rr in ((-12, -8, 7), (10, 6, 5), (-4, 15, 4), (15, -14, 3)):
            for y in range(cy + oy - rr, cy + oy + rr + 1):
                for x in range(cx + ox - rr, cx + ox + rr + 1):
                    if (x - cx - ox) ** 2 + (y - cy - oy) ** 2 <= rr * rr: px[x, y] = hexc('#7d7e93')
    if tierra_pos: tierra(px, W, H, *tierra_pos, seed)
    im.convert('RGB').save(path)

fondo(OUT + 'fondo_luna1.png', '#03030c', '#141634', 11, tierra_pos=(530, 70, 30))
fondo(OUT + 'fondo_luna2.png', '#0a0418', '#2a1846', 12, tierra_pos=(110, 55, 14), luna_grande=(540, 95, 42))
fondo(OUT + 'fondo_menu.png', '#03030c', '#10122c', 13, tierra_pos=(588, 52, 30))
print('ok')

# ---------------------------------------------------------------- alien saltarín (mismo dibujo, en morado)
PS = dict(PE, G=hexc('#b06be0'), g=hexc('#7a3fb0'), L=hexc('#ffd36b'))
hoja = Image.new('RGBA', (48, 16), (0, 0, 0, 0))
for i, p in enumerate(alien_pies):
    hoja.paste(from_ascii([r.ljust(16, '.') for r in alien_cuerpo + p], PS), (i * 16, 0))
hoja.paste(from_ascii([r.ljust(16, '.')[:16] for r in aplastado], PS), (32, 0))
hoja.save(OUT + 'alien_saltarin.png')
