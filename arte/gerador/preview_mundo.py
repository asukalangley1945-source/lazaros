#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Preview/medição do MUNDO (praça e rua), desenhado em PIL.

Reproduz, com as mesmas primitivas, o que o jogo desenha:
  - obj_background/Draw_0  -> tiles 16x16 com world_hash + world_tint
  - obj_prop/Draw_0        -> props recortados do tileset, com world_tint
  - scr_luz.luz_desenha    -> cones dos postes (aditivo), poças, névoa, chuva
  - scr_luz.luz_prop_brilho-> janelas acesas das casas

A paleta do mundo (luz_tint) é LIDA do scr_luz.gml, por isso a medição
acompanha o código: basta editar o GML e rodar de novo.

Uso:  python3 arte/gerador/preview_mundo.py [loop] [cam_x] [cam_y]
      loop : 0..3 (paleta do world_tint)
      cam  : canto superior da visão em pixels do mundo (padrão: 179,150)
"""
import os
import re
import sys
import math

import numpy as np
from PIL import Image, ImageDraw

RAIZ = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
PROJ = os.path.join(RAIZ, "detetive", "detetive")
CREATE = os.path.join(PROJ, "objects", "obj_background", "Create_0.gml")
LUZ = os.path.join(PROJ, "scripts", "scr_luz", "scr_luz.gml")
TILES = os.path.join(PROJ, "sprites", "spr_tiles", "fb2caebe-d530-4c90-bfe6-289d8490e927.png")

LOOP = int(sys.argv[1]) if len(sys.argv) > 1 else 0
CAM_X = int(sys.argv[2]) if len(sys.argv) > 2 else 179
CAM_Y = int(sys.argv[3]) if len(sys.argv) > 3 else 150
# override de tint para experimentar paletas:  preview_mundo.py 0 179 150 150,120,84
# valores padrão = os do scr_luz.gml (luz_piscina e luz_prop_brilho)
FORCA = float(os.environ.get("FORCA", "1.7"))
SOMBRA = float(os.environ.get("SOMBRA", "0.12"))
TEMPO_MS = int(os.environ.get("TEMPO_MS", "0"))
RAIN_GUI_COUNT = int(os.environ.get("RAIN_GUI_COUNT", "28"))
RAIN_GUI_DRIFT = int(os.environ.get("RAIN_GUI_DRIFT", "1"))
RAIN_GUI_SPEED = int(os.environ.get("RAIN_GUI_SPEED", "4"))
RAIN_GUI_SLANT = int(os.environ.get("RAIN_GUI_SLANT", "4"))
RAIN_GUI_LENGTH = int(os.environ.get("RAIN_GUI_LENGTH", "10"))
RAIN_GUI_ALPHA = int(os.environ.get("RAIN_GUI_ALPHA", "36"))
TINT_FIXO = None
if len(sys.argv) > 4:
    TINT_FIXO = tuple(int(v) for v in sys.argv[4].split(","))
PREVIEW_OUT = os.environ.get("PREVIEW_OUT")
VW, VH, Z = 426, 240, 3
W, H = VW * Z, VH * Z


def le_mapa(_nome):
    """As linhas de strings de um array do Create_0.gml."""
    txt = open(CREATE, encoding="utf-8").read()
    m = re.search(r"%s\s*=\s*\[(.*?)\];" % _nome, txt, re.S)
    return re.findall(r'"([^"]*)"', m.group(1))


def le_tint():
    """As 4 cores de luz_tint() no scr_luz.gml."""
    txt = open(LUZ, encoding="utf-8").read()
    m = re.search(r"function luz_tint.*?_a\s*=\s*\[(.*?)\];", txt, re.S)
    return [tuple(int(v) for v in c) for c in re.findall(
        r"make_color_rgb\(\s*(\d+)\s*,\s*(\d+)\s*,\s*(\d+)\s*\)", m.group(1))]


def world_hash(tx, ty):
    return abs((tx * 73856093) ^ (ty * 19349663)) % 1000


def mul(cor, tint):
    return tuple(int(cor[i] * tint[i] / 255) for i in range(3))


ground = le_mapa("ground")
props = le_mapa("props")
tint = TINT_FIXO if TINT_FIXO else le_tint()[LOOP % len(le_tint())]

tiles = Image.open(TILES).convert("RGB")
img = Image.new("RGB", (W, H), (0, 0, 0))
d = ImageDraw.Draw(img, "RGBA")


def blit(rec, dx, dy, cor):
    """recorte do tileset em pixels de arte, desenhado a 3x com tint"""
    parte = tiles.crop(rec)
    if cor != (255, 255, 255):
        a = np.array(parte, dtype=np.int16)
        a = (a * np.array(cor, dtype=np.int16)) // 255
        parte = Image.fromarray(a.astype(np.uint8))
    img.paste(parte.resize((parte.width * Z, parte.height * Z), Image.NEAREST),
              (dx * Z, dy * Z))


# ---------- chão (obj_background/Draw_0) ----------
x0, y0 = CAM_X // 16, CAM_Y // 16
x1 = min(79, (CAM_X + VW) // 16)
y1 = min(47, (CAM_Y + VH) // 16)
for ty in range(y0, y1 + 1):
    for tx in range(x0, x1 + 1):
        ch = ground[ty][tx]
        h = world_hash(tx, ty) % 10
        i = 3
        if ch == "#":
            i = 0 if h < 7 else (1 if h < 9 else 2)
        elif ch == ",":
            i = 3 if h < 6 else (4 if h < 9 else 5)
        elif ch == ".":
            i = 6
        elif ch == "r":
            i = 7 if h < 7 else (8 if h < 9 else 9)
        elif ch == "o":
            i = 13
        elif ch == "c":
            i = 14
        blit((i * 16, 0, i * 16 + 16, 16), tx * 16 - CAM_X, ty * 16 - CAM_Y, tint)

# ---------- props (obj_prop/Draw_0) ----------
defs = {m[0]: m[1:] for m in re.findall(
    r"(\w):\s*\{\s*sx:\s*(\d+),\s*sy:\s*(\d+),\s*w:\s*(\d+),\s*h:\s*(\d+)",
    open(CREATE, encoding="utf-8").read())}
for ty in range(y0, y1 + 1):
    for tx in range(x0, x1 + 1):
        ch = props[ty][tx]
        if ch == " " or ch not in defs:
            continue
        sx, sy, pw, ph = (int(v) for v in defs[ch][:4])
        px = tx * 16 - CAM_X
        py = (ty + 1) * 16 - CAM_Y - ph
        blit((sx, sy, sx + pw, sy + ph), px, py, tint)

lamps = [(tx * 16 + 8, (ty + 1) * 16)
         for ty in range(len(props)) for tx in range(len(props[ty]))
         if props[ty][tx] == "L"]

# ---------- sombra de ambiente (longe dos postes o mundo afunda) ----------
if SOMBRA > 0:
    d.rectangle([0, 0, W, H], fill=(0, 0, 0, int(255 * SOMBRA)))

# ---------- luz dos postes (scr_luz.luz_desenha) ----------
QL = (255, 198, 96)
arr = np.array(img, dtype=np.float32)


def piscina(cx, cy, raio, cor, forca, nucleo=None):
    """Queda quadratica I0*(1-d/R)^2 aproximada por 8 discos aditivos.
    Cada disco i (raio R*i/8) recebe alpha forca*(1-(i-1)/8)/8; a soma dos
    discos que cobrem o pixel dá o perfil. nucleo = disco quente central."""
    x0 = max(0, int(cx - raio) - 1)
    x1 = min(W, int(cx + raio) + 2)
    y0 = max(0, int(cy - raio) - 1)
    y1 = min(H, int(cy + raio) + 2)
    if x1 <= x0 or y1 <= y0:
        return
    yy, xx = np.mgrid[y0:y1, x0:x1]
    dist = np.sqrt((xx - cx) ** 2 + (yy - cy) ** 2)
    cobre = np.zeros_like(dist)
    for i in range(1, 9):
        a_i = forca * (1 - (i - 1) / 8) / 8
        cobre += (dist < raio * i / 8) * a_i
    if nucleo is None:
        nucleo = forca * 0.62
    if nucleo > 0:
        cobre += (dist < raio * 0.22) * nucleo
    arr[y0:y1, x0:x1] += cobre[:, :, None] * np.array(cor, dtype=np.float32)


def glow(cx, cy, raio, cor, alpha):
    x0, x1 = max(0, int(cx - raio)), min(W, int(cx + raio) + 1)
    y0, y1 = max(0, int(cy - raio)), min(H, int(cy + raio) + 1)
    if x1 <= x0 or y1 <= y0:
        return
    yy, xx = np.mgrid[y0:y1, x0:x1]
    cobre = (np.sqrt((xx - cx) ** 2 + (yy - cy) ** 2) <= raio) * alpha
    arr[y0:y1, x0:x1] += cobre[:, :, None] * np.array(cor, dtype=np.float32)


def janela_estado(hx, hy, indice):
    h = math.floor(hx * 7 + hy * 3 + LOOP * 5) % 12
    if indice == 0:
        return h % 3
    w2 = (h + 1) % 4
    return 3 if w2 == 3 else w2 % 3


def janela_luz(estado, fase):
    if estado == 1:
        return QL, 0.045
    if estado == 2:
        return QL, 0.22
    if estado == 3:
        acesa = math.sin(TEMPO_MS * 0.011 + fase) > 0.35
        return (150, 196, 206), (0.50 if acesa else 0.28)
    return QL, 0.52


lamp_cores = []
for ty in range(len(props)):
    for tx in range(len(props[ty])):
        if props[ty][tx] == "L":
            lx = (tx * 16 + 8 - CAM_X) * Z
            ly = ((ty + 1) * 16 - CAM_Y) * Z
            if -140 < lx < W + 140 and -140 < ly < H + 140:
                piscina(lx, ly, 46 * Z, QL, FORCA)
                # Halo pequeno da cabeça, conforme luz_prop_brilho.
                fl = 1 + math.sin(TEMPO_MS * 0.004 + (tx * 16) * 0.7) * 0.06
                for i in range(6, 0, -1):
                    glow(lx, ly - 44 * Z, 14 * Z * i / 6, QL,
                         (0.018 + (6 - i) * 0.009) * fl)
                lamp_cores.append((lx, ly - 44 * Z))

# Halos das janelas acesas, com os mesmos estados por casa e loop do jogo.
windows = []
for ty in range(len(props)):
    for tx in range(len(props[ty])):
        if props[ty][tx] != "H":
            continue
        hx, hy = tx * 16, (ty + 1) * 16
        for indice, ox, oy in ((0, 20, -67), (1, 60, -49)):
            estado = janela_estado(hx, hy, indice)
            cor, alfa = janela_luz(estado, hx)
            cx, cy = (hx + ox - CAM_X) * Z, (hy + oy - CAM_Y) * Z
            if estado != 1:
                glow(cx, cy, 16 * Z, cor, alfa * 0.035)
                glow(cx, cy, 9 * Z, cor, alfa * 0.07)
            windows.append((cx, cy, cor, alfa, estado))

# fios entre postes da mesma fileira
for i in range(len(lamps) - 1):
    ax, ay = lamps[i]
    bx, by = lamps[i + 1]
    if ay != by:
        continue
    if ax > CAM_X + VW + 40 or bx < CAM_X - 40:
        continue
    fy = (ay - 44 - CAM_Y) * Z
    for k in range(12):
        t0, t1 = k / 12, (k + 1) / 12
        x0 = (ax + (bx - ax) * t0 - CAM_X) * Z
        x1 = (ax + (bx - ax) * t1 - CAM_X) * Z
        d.line([x0, fy + 4 * t0 * (1 - t0) * 12 * Z,
                x1, fy + 4 * t1 * (1 - t1) * 12 * Z], fill=(34, 38, 46, 230))

# devolve a luz aditiva para a imagem antes dos overlays normais
img = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8))
d = ImageDraw.Draw(img, "RGBA")

# ---------- poças (reflexo do poste no chão molhado) ----------
for ty in range(len(props)):
    for tx in range(len(props[ty])):
        if props[ty][tx] != "L":
            continue
        lx = (tx * 16 + 8 - CAM_X) * Z
        ly = ((ty + 1) * 16 - CAM_Y) * Z
        if -140 < lx < W + 140 and -140 < ly < H + 140:
            for ox, oy in ((-14, 7), (12, 11)):
                ex, ey = lx + ox * Z, ly + oy * Z
                d.ellipse([ex - 8 * Z, ey - 2 * Z, ex + 8 * Z, ey + 2 * Z],
                          fill=QL + (26,))
                d.ellipse([ex - 3 * Z, ey - 1 * Z, ex + 3 * Z, ey + 1 * Z],
                          fill=QL + (46,))

# ---------- névoa + chuva no mundo (scr_luz.luz_desenha) ----------
for f in range(3):
    fy = (250 + f * 130 - CAM_Y) * Z
    if -30 < fy < H:
        d.rectangle([0, fy, W, fy + 26 * Z], fill=(150, 160, 180, 12))
for r in range(42):
    sp = 0.10 + (r % 4) * 0.02
    rx = ((r * 173.3) + TEMPO_MS * 0.03 * (1 + (r % 3))) % (VW + 40) - 20 + CAM_X
    ry = ((r * 97.7) + TEMPO_MS * sp) % (VH + 20) - 10 + CAM_Y
    sx, sy = (rx - CAM_X) * Z, (ry - CAM_Y) * Z
    if -10 < sx < W + 10 and -10 < sy < H + 10:
        alpha = round((0.07 + (r % 3) * 0.025) * 255)
        d.line([sx, sy, sx - Z, sy + 5 * Z], fill=(190, 200, 220, alpha))

# ---------- janelas e núcleos dos postes (luz_prop_brilho) ----------
for cx, cy, cor, alfa, estado in windows:
    d.rectangle([cx - 3 * Z, cy - 3 * Z, cx + 3 * Z, cy + 4 * Z],
                fill=cor + (round(alfa * 255),))
    if estado != 1:
        d.rectangle([cx - Z, cy - 2 * Z, cx + Z, cy + 2 * Z],
                    fill=cor + (round(alfa * 0.55 * 255),))
for cx, cy in lamp_cores:
    d.ellipse([cx - 2 * Z, cy - 2 * Z, cx + 2 * Z, cy + 2 * Z],
              fill=QL + (230,))

# ---------- segunda camada, em primeiro plano (obj_clock/Draw_64) ----------
frame = TEMPO_MS // 16
for i in range(RAIN_GUI_COUNT):
    rx = ((i * 97 + frame * RAIN_GUI_DRIFT) % (W + 80)) - 40
    ry = ((i * 71 + frame * RAIN_GUI_SPEED) % (H + 40)) - 20
    d.line([rx, ry, rx - RAIN_GUI_SLANT, ry + RAIN_GUI_LENGTH],
           fill=(172, 192, 214, RAIN_GUI_ALPHA))

out = PREVIEW_OUT or os.path.join(RAIZ, "arte", "gerador", "previews_mundo", "mundo_l%d.png" % LOOP)
if not os.path.isabs(out):
    out = os.path.join(RAIZ, out)
os.makedirs(os.path.dirname(out), exist_ok=True)
img.save(out)

a = np.array(img.convert("L"), dtype=float)
rgb = np.array(img, dtype=float).reshape(-1, 3)
quente = 100 * ((rgb[:, 0] > rgb[:, 2] + 12) & (rgb[:, 0] > 60)).mean()
print("salvo:", os.path.relpath(out, RAIZ))
print("  loop %d · tint %s · cam (%d,%d)" % (LOOP, tint, CAM_X, CAM_Y))
print("  luminancia mediana: %.1f" % np.median(a))
print("  escuro (<60): %.0f%%   claro (>160): %.0f%%" % (100 * (a < 60).mean(), 100 * (a > 160).mean()))
print("  media RGB: %s" % (tuple(int(v) for v in rgb.mean(0)),))
print("  pixels quentes (R>B+12): %.1f%%" % quente)
# mapa 8x8 de luminância (para ver se a luz tem fonte)
mapa = []
for my in range(8):
    linha = []
    for mx in range(8):
        bloco = a[my * H // 8:(my + 1) * H // 8, mx * W // 8:(mx + 1) * W // 8]
        linha.append(int(np.median(bloco)))
    mapa.append(linha)
print("  mapa 8x8:", mapa)
