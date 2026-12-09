#!/usr/bin/env python3
"""Preview do prólogo (F1): o quarto do Lazaros, desenhado em PIL.

Reproduz, com as mesmas primitivas, o que o scr_casa.gml desenha numa surface
426x240 ampliada 3x. Serve para medir a cena (luminância, contraste, paleta)
antes de mexer mais no código.

Uso:  python3 arte/gerador/preview_casa.py [fase] [luz]
      fase: 0 adormecido | 1 sentado | 2 em pe | 3 livre
      luz:  0..1  (luz da manha)
"""
import os
import sys

import numpy as np
from PIL import Image, ImageDraw, ImageFont

RAIZ = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
PIXEL = os.path.join(RAIZ, "arte", "fontes", "Silkscreen-Regular.ttf")

CS_W, CS_H, CS_Z = 426, 240, 3
FASE = int(sys.argv[1]) if len(sys.argv) > 1 else 3
LUZ = float(sys.argv[2]) / 100.0 if len(sys.argv) > 2 else 75

# paleta do quarto (a mesma do GML)
TETO = (60, 58, 50)
PAREDE = (104, 98, 76)
PAREDE2 = (86, 82, 64)
CHAO = (98, 78, 54)
CHAO2 = (76, 60, 40)
MAD = (122, 96, 62)
MAD2 = (92, 70, 44)
TEC = (150, 140, 120)
TEC2 = (190, 182, 158)
PAPEL = (216, 210, 186)
PAPEL2 = (186, 178, 150)
METAL = (170, 162, 140)
TINTA = (26, 28, 25)

W, H = CS_W * CS_Z, CS_H * CS_Z
img = Image.new("RGB", (W, H), (0, 0, 0))
d = ImageDraw.Draw(img)


def r(x0, y0, x1, y1, c):
    """retângulo em coordenadas de arte (426x240); ignora área vazia"""
    if x1 < x0 or y1 < y0:
        return
    d.rectangle([x0 * CS_Z, y0 * CS_Z, (x1 + 1) * CS_Z - 1, (y1 + 1) * CS_Z - 1], fill=c)


def luz_cor(c, l):
    return tuple(int(v * (0.35 + 0.65 * l)) for v in c)


# ---------- cena ----------
r(0, 0, 425, 25, TETO)
r(0, 26, 425, 191, PAREDE)
for wx in range(0, 426, 32):
    r(wx + 6, 150, wx + 8, 152, PAREDE2)
    r(wx + 6, 158, wx + 8, 160, PAREDE2)
r(0, 188, 425, 193, PAREDE2)
r(0, 194, 425, 239, CHAO)
for tx in range(0, 426, 32):
    r(tx, 194, tx, 239, CHAO2)
r(0, 194, 425, 196, MAD)
for t2 in range(8, 426, 64):
    r(t2, 200, t2, 239, CHAO2)

# janela
wx, wy, ww, wh = 294, 56, 44, 58
r(wx - 4, wy - 4, wx + ww + 3, wy + wh + 3, MAD2)
ceu = tuple(int(150 + 92 * LUZ) if i == 0 else int(152 + 88 * LUZ) if i == 1 else int(146 + 60 * LUZ) for i in range(3))
r(wx, wy, wx + ww - 1, wy + wh - 1, ceu)
rua = tuple(int(64 + 44 * LUZ) if i == 0 else int(68 + 42 * LUZ) if i == 1 else int(62 + 36 * LUZ) for i in range(3))
r(wx + 4, wy + 32, wx + 15, wy + wh - 1, rua)
r(wx + 24, wy + 40, wx + 35, wy + wh - 1, rua)
r(wx + ww // 2 - 1, wy, wx + ww // 2, wy + wh - 1, MAD)
r(wx, wy + wh // 2 - 1, wx + ww - 1, wy + wh // 2, MAD)
# cortina: FECHADA com o quarto escuro (LUZ 0), corre para as bordas com a luz
meia = 3 + int((1 - LUZ) * (ww / 2 + 6))
r(wx - 9, wy - 9, wx + ww + 8, wy - 6, TEC)
r(wx - 9, wy - 5, wx - 9 + meia, wy + wh - 1, MAD2)
r(wx + ww + 9 - meia, wy - 5, wx + ww + 8, wy + wh - 1, MAD2)
for p in range(1, 4):
    f1 = wx - 9 + meia * p // 4
    f2 = wx + ww + 9 - meia + meia * p // 4
    r(f1, wy - 5, f1, wy + wh - 1, MAD)
    r(f2, wy - 5, f2, wy + wh - 1, MAD)
# facho de luz
fx = wx + ww // 2
d.polygon([(fx * CS_Z, (wy + wh) * CS_Z), ((fx + 8) * CS_Z, (wy + wh) * CS_Z),
           ((fx + 30) * CS_Z, 194 * CS_Z)], fill=(186, 180, 142))

# cama
bx, by = 58, 178
r(bx - 3, by - 6, bx + 81, by + 1, MAD2)
r(bx, by + 2, bx + 87, by + 19, MAD)
r(bx, by + 20, bx + 87, 193, CHAO2)
r(bx + 4, by - 4, bx + 27, by + 7, TEC)
r(bx + 2, by + 6, bx + 85, by + 19, TEC2)
r(bx + 2, by + 6, bx + 41, by + 13, TEC)

# criado-mudo + livro
r(152, 160, 189, 193, MAD)
r(155, 164, 186, 177, MAD2)
r(160, 152, 181, 159, PAPEL)
r(166, 154, 175, 157, TINTA)

# relógio de parede
rel = [
    ".....WWWWW.....",
    "....WWWWWWW....",
    "...WWWWWWWWW...",
    "...WW.....WW...",
    "...WW..N..WW...",
    "...WW.....WW...",
    "...WW.....WW...",
    "...WWWWWWWWW...",
    "....WWWWWWW....",
    ".....WWWWW.....",
]
for rr, line in enumerate(rel):
    for cc, ch in enumerate(line):
        if ch == ".":
            continue
        cor = (228, 222, 208) if ch == "W" else TINTA
        r(210 + cc * 2, 74 + rr * 2, 211 + cc * 2, 75 + rr * 2, cor)

# foto
r(244, 82, 265, 105, MAD)
r(247, 85, 262, 102, PAPEL2)
r(250, 94, 253, 100, TINTA)
r(256, 92, 259, 100, TINTA)

# roupa
r(274, 188, 293, 193, (142, 130, 104))
r(278, 186, 289, 189, (112, 102, 84))

# porta
r(392, 144, 411, 193, MAD)
r(395, 148, 408, 191, MAD2)
r(405, 168, 408, 171, METAL)

# personagem
px, py = 120, 206
if FASE == 0:
    r(px - 18, py - 12, px + 17, py + 3, TEC2)
    r(px - 14, py - 16, px - 5, py - 9, TINTA)
else:
    try:
        f = ImageFont.truetype(PIXEL, 20)
    except Exception:
        f = ImageFont.load_default()
    if FASE == 1:
        r(px - 6, py - 26, px + 5, py - 3, (44, 46, 44))
        r(px - 6, py - 32, px + 5, py - 24, (217, 119, 47))
    else:
        r(px - 6, py - 26, px + 5, py - 3, (44, 46, 44))
        r(px - 6, py - 32, px + 5, py - 24, (217, 119, 47))

# escurecer conforme a luz
esc = (1 - LUZ) * 0.66
if esc > 0.01:
    ov = Image.new("RGB", (W, H), (0, 0, 0))
    img = Image.blend(img, ov, esc)
    d = ImageDraw.Draw(img)

# vinheta
for v in range(7):
    a = 0.45 * (1 - v / 7)
    ov = Image.new("RGBA", (W, H), (0, 0, 0, 0))
    dd = ImageDraw.Draw(ov)
    dd.rectangle([v * 4 * CS_Z, 0, v * 4 * CS_Z + 3 * CS_Z, H], fill=(0, 0, 0, int(255 * a)))
    dd.rectangle([W - v * 4 * CS_Z - 3 * CS_Z, 0, W - v * 4 * CS_Z, H], fill=(0, 0, 0, int(255 * a)))
    img = Image.alpha_composite(img.convert("RGBA"), ov).convert("RGB")

out = os.path.join(RAIZ, "arte", "gerador", "preview_casa_f%d_l%d.png" % (FASE, int(LUZ * 100)))
img.save(out)

a = np.array(img.convert("L"), dtype=float)
print("salvo:", os.path.relpath(out, RAIZ))
print("  luminancia mediana: %.1f" % np.median(a))
print("  escuro (<60): %.0f%%" % (100 * (a < 60).mean()))
print("  claro (>200): %.0f%%" % (100 * (a > 200).mean()))
print("  media RGB: %s" % (tuple(int(v) for v in np.array(img).reshape(-1, 3).mean(0)),))
