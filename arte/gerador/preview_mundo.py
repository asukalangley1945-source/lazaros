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
      cam  : canto superior da visão em pixels do mundo (padrão: spawn, 179,477)
"""
import os
import re
import sys
import math
import json

import numpy as np
from PIL import Image, ImageDraw

RAIZ = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
PROJ = os.path.join(RAIZ, "detetive", "detetive")
CREATE = os.path.join(PROJ, "objects", "obj_background", "Create_0.gml")
LUZ = os.path.join(PROJ, "scripts", "scr_luz", "scr_luz.gml")
TILES = os.path.join(PROJ, "sprites", "spr_tiles", "fb2caebe-d530-4c90-bfe6-289d8490e927.png")

LOOP = int(sys.argv[1]) if len(sys.argv) > 1 else 0
CAM_X = int(sys.argv[2]) if len(sys.argv) > 2 else 179
CAM_Y = int(sys.argv[3]) if len(sys.argv) > 3 else 477
# override de tint para experimentar paletas: preview_mundo.py 0 179 477 150,120,84
# parâmetros também podem ser controlados pelo ambiente para comparar combinações.
FORCA = float(os.environ.get("FORCA", "2.2"))
NUCLEO = float(os.environ.get("NUCLEO", "0.62"))
RAIO = float(os.environ.get("RAIO", "42"))
SOMBRA = float(os.environ.get("SOMBRA", "0.08"))
NEVOA = float(os.environ.get("NEVOA", "0.03"))
REFLEXO = float(os.environ.get("REFLEXO", "0.70"))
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

# ---------- fontes e props do obj_background ----------
defs = {m[0]: m[1:] for m in re.findall(
    r"(\w):\s*\{\s*sx:\s*(\d+),\s*sy:\s*(\d+),\s*w:\s*(\d+),\s*h:\s*(\d+)",
    open(CREATE, encoding="utf-8").read())}
lamps = [(tx * 16 + 8, (ty + 1) * 16)
         for ty in range(len(props)) for tx in range(len(props[ty]))
         if props[ty][tx] == "L"]
houses = [(tx * 16, (ty + 1) * 16)
          for ty in range(len(props)) for tx in range(len(props[ty]))
          if props[ty][tx] == "H"]

# ---------- sombra de ambiente (longe dos postes o mundo afunda) ----------
QL = (255, 198, 96)
arr = np.array(img, dtype=np.float32)
if SOMBRA > 0:
    arr *= 1 - SOMBRA

# ---------- luz dos postes (scr_luz.luz_desenha) ----------
def somar_elipse(cx, cy, rx, ry, cor, alpha):
    """Soma uma elipse aditiva, espelhando draw_ellipse sob bm_add."""
    if rx <= 0 or ry <= 0 or alpha <= 0:
        return
    x0 = max(0, int(cx - rx) - 1)
    x1 = min(W, int(cx + rx) + 2)
    y0 = max(0, int(cy - ry) - 1)
    y1 = min(H, int(cy + ry) + 2)
    if x1 <= x0 or y1 <= y0:
        return
    yy, xx = np.ogrid[y0:y1, x0:x1]
    cobre = ((xx - cx) / rx) ** 2 + ((yy - cy) / ry) ** 2 < 1
    arr[y0:y1, x0:x1][cobre] += alpha * np.array(cor, dtype=np.float32)


def piscina(cx, cy, raio, cor, forca, nucleo=0.0):
    """Reproduz as doze elipses e o núcleo de luz_piscina no GML."""
    for i in range(1, 13):
        t = i / 12
        a_i = forca * (1 - (i - 1) / 12) / 12
        somar_elipse(cx, cy, raio * t, raio * 0.22 * t, cor, a_i)
    if nucleo > 0:
        somar_elipse(cx, cy, raio * 0.22, raio * 0.22 * 0.22, cor, forca * nucleo)


def somar_circulo(cx, cy, raio, cor, alpha):
    somar_elipse(cx, cy, raio, raio, cor, alpha)


def janela_estado(hx, hy, indice, loop):
    h = int(np.floor(hx * 7 + hy * 3 + loop * 5)) % 12
    if indice == 0:
        return h % 3
    w2 = (h + 1) % 4
    return 3 if w2 == 3 else w2 % 3


def janela_visual(hx, hy, indice, loop):
    estado = janela_estado(hx, hy, indice, loop)
    cor = (150, 196, 206) if estado == 3 else QL
    alfa = 0.52
    if estado == 1:
        alfa = 0.045
    elif estado == 2:
        alfa = 0.22
    elif estado == 3:
        fase = 0 if indice == 0 else hx
        alfa = 0.50 if np.sin(fase) > 0.35 else 0.28
    return estado, cor, alfa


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
            if -90 * Z < lx < W + 90 * Z:
                piscina(lx, ly, RAIO * Z, QL, FORCA, NUCLEO)
        elif props[ty][tx] == "H":
            hx, hy = tx * 16, (ty + 1) * 16
            lx = (hx - CAM_X) * Z
            if -120 * Z < lx < W + 120 * Z:
                for indice in range(2):
                    estado, cor, _ = janela_visual(hx, hy, indice, LOOP)
                    if estado == 1:
                        continue
                    wx = hx + (20 if indice == 0 else 60)
                    forca = 0.55 if estado == 3 else (0.8 if estado == 2 else 1.15)
                    piscina((wx - CAM_X) * Z, (hy + 2 - CAM_Y) * Z,
                            (26 + indice * 6) * Z, cor, forca, NUCLEO)

# ---------- camadas normais do fundo (ainda dentro de obj_background) ----------
img = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8))
d = ImageDraw.Draw(img, "RGBA")

# poças refletidas; luz_poca usa alpha normal, não blend aditivo
for lxw, lyw in lamps:
    lx, ly = (lxw - CAM_X) * Z, (lyw - CAM_Y) * Z
    if -90 * Z < lx < W + 90 * Z:
        for ox, oy in ((-14, 7), (12, 11)):
            ex, ey = lx + ox * Z, ly + oy * Z
            d.ellipse([ex - 8 * Z, ey - 2 * Z, ex + 8 * Z, ey + 2 * Z],
                      fill=QL + (round(26 * REFLEXO),))
            d.ellipse([ex - 3 * Z, ey - 1 * Z, ex + 3 * Z, ey + 1 * Z],
                      fill=QL + (round(46 * REFLEXO),))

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
        sx0 = (ax + (bx - ax) * t0 - CAM_X) * Z
        sx1 = (ax + (bx - ax) * t1 - CAM_X) * Z
        d.line([sx0, fy + 4 * t0 * (1 - t0) * 12 * Z,
                sx1, fy + 4 * t1 * (1 - t1) * 12 * Z],
               fill=(34, 38, 46, 230), width=Z)

# ---------- névoa + chuva ----------
_nf = (154, 151, 140)
for f in range(3):
    fy = 250 + f * 130 - CAM_Y
    off = 0
    for kx in range(-1, 4):
        bx = kx * 220 + off - 220 - CAM_X
        alpha = round(255 * NEVOA)
        d.rectangle([bx * Z, fy * Z, (bx + 220) * Z, (fy + 26) * Z],
                    fill=_nf + (alpha,))
for r in range(42):
    sp = 0.10 + (r % 4) * 0.02
    rx = ((r * 173.3) + TEMPO_MS * 0.03 * (1 + (r % 3))) % (VW + 40) - 20 + CAM_X
    ry = ((r * 97.7) + TEMPO_MS * sp) % (VH + 20) - 10 + CAM_Y
    sx, sy = (rx - CAM_X) * Z, (ry - CAM_Y) * Z
    d.line([sx, sy, sx - Z, sy + 5 * Z],
           fill=(190, 190, 180, round(255 * (0.055 + (r % 3) * 0.018))),
           width=Z)

# Props aparecem depois do Draw de obj_background (depth = -y). O brilho fica
# imediatamente após cada sprite, como em obj_prop Draw.
for ty in range(y0, y1 + 1):
    for tx in range(x0, x1 + 1):
        ch = props[ty][tx]
        if ch == " " or ch not in defs:
            continue
        sx, sy, pw, ph = (int(v) for v in defs[ch][:4])
        px = tx * 16 - CAM_X
        py = (ty + 1) * 16 - CAM_Y - ph
        blit((sx, sy, sx + pw, sy + ph), px, py, tint)
        if ch == "H" and ty in (5, 47):
            variante = ((tx // 16) + ty) % 2
            blit((variante * 64, 208, (variante + 1) * 64, 256),
                 px + 16, py + 48, tint)
        if ch == "L":
            hx, hy = tx * 16 + 8, (ty + 1) * 16
            cx, cy = (hx + 8 - CAM_X) * Z, (hy - 44 - CAM_Y) * Z
            arr = np.array(img, dtype=np.float32)
            for i in range(12, 0, -1):
                somar_circulo(cx, cy, 14 * i / 12 * Z, QL, 0.008 + (12 - i) * 0.004)
            img = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8))
            d = ImageDraw.Draw(img, "RGBA")
            d.ellipse([cx - 2 * Z, cy - 2 * Z, cx + 2 * Z, cy + 2 * Z],
                      fill=QL + (230,))
        elif ch == "H":
            hx, hy = tx * 16, (ty + 1) * 16
            arr = np.array(img, dtype=np.float32)
            for indice in range(2):
                estado, cor, alfa = janela_visual(hx, hy, indice, LOOP)
                cx = hx + (20 if indice == 0 else 60) - CAM_X
                cy = hy - (67 if indice == 0 else 49) - CAM_Y
                if estado != 1:
                    somar_elipse((cx) * Z, cy * Z, 16 * Z, 15 * Z, cor, alfa * 0.05)
                    somar_elipse(cx * Z, cy * Z, 9 * Z, 8.5 * Z, cor, alfa * 0.10)
            img = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8))
            d = ImageDraw.Draw(img, "RGBA")
            for indice in range(2):
                estado, cor, alfa = janela_visual(hx, hy, indice, LOOP)
                cx = hx + (20 if indice == 0 else 60) - CAM_X
                cy = hy - (67 if indice == 0 else 49) - CAM_Y
                d.rectangle([(cx - 3) * Z, (cy - 3) * Z,
                             (cx + 3) * Z, (cy + 4) * Z],
                            fill=cor + (round(alfa * 255),))
                if estado != 1:
                    d.rectangle([(cx - 1) * Z, (cy - 2) * Z,
                                 (cx + 1) * Z, (cy + 2) * Z],
                                fill=cor + (round(alfa * 0.55 * 255),))

# Personagem de teste: frame real do Lazaros, tint e origem do Draw atual.
actor_meta = open(os.path.join(PROJ, "sprites", "spr_lazaros_down",
                               "spr_lazaros_down.yy"), encoding="utf-8").read()
actor_frame = re.search(r'"frames":\[\s*\{"\$GMSpriteFrame":"v1","%Name":"([^"]+)"',
                        actor_meta).group(1)
actor = Image.open(os.path.join(PROJ, "sprites", "spr_lazaros_down",
                                actor_frame + ".png")).convert("RGBA")
actor_pixels = np.array(actor, dtype=np.uint16)
actor_pixels[:, :, :3] = (actor_pixels[:, :, :3]
                           * np.array((196, 172, 138), dtype=np.uint16)) // 255
actor = Image.fromarray(actor_pixels.astype(np.uint8), "RGBA")
actor = actor.resize((actor.width * Z, actor.height * Z), Image.Resampling.NEAREST)
spawn_x, spawn_y = 24 * 16 + 8, 37 * 16 + 15
actor_x = (spawn_x - CAM_X) * Z - actor.width // 2
actor_y = (spawn_y - CAM_Y) * Z - actor.height
img = img.convert("RGBA")
img.alpha_composite(actor, (actor_x, actor_y))

# ---------- segunda camada, em primeiro plano (obj_clock/Draw_64) ----------
d = ImageDraw.Draw(img, "RGBA")
frame = TEMPO_MS // 16
for i in range(RAIN_GUI_COUNT):
    rx = ((i * 97 + frame * RAIN_GUI_DRIFT) % (W + 80)) - 40
    ry = ((i * 71 + frame * RAIN_GUI_SPEED) % (H + 40)) - 20
    d.line([rx, ry, rx - RAIN_GUI_SLANT, ry + RAIN_GUI_LENGTH],
           fill=(172, 192, 214, RAIN_GUI_ALPHA))
img = img.convert("RGB")

preview_dir = os.environ.get(
    "PREVIEW_DIR", os.path.join(RAIZ, "arte", "gerador", "previews_mundo"))
tag = os.environ.get("PREVIEW_TAG", "")
suffix = "_" + tag if tag else ""
out = os.environ.get("PREVIEW_OUT")
if out:
    if not os.path.isabs(out):
        out = os.path.join(RAIZ, out)
else:
    out = os.path.join(preview_dir, "mundo_l%d%s.png" % (LOOP, suffix))
os.makedirs(os.path.dirname(out), exist_ok=True)
img.save(out)

a = np.array(img.convert("L"), dtype=float)
rgb = np.array(img, dtype=float).reshape(-1, 3)
quente = 100 * ((rgb[:, 0] > rgb[:, 2] + 12) & (rgb[:, 0] > 60)).mean()
print("salvo:", out)
print("  loop %d | tint %s | cam (%d,%d)" % (LOOP, tint, CAM_X, CAM_Y))
print("  FORCA %.2f | NUCLEO %.2f | RAIO %.1f | SOMBRA %.3f | NEVOA %.3f | REFLEXO %.2f"
      % (FORCA, NUCLEO, RAIO, SOMBRA, NEVOA, REFLEXO))
print("  luminancia mediana: %.1f" % np.median(a))
print("  escuro (<60): %.1f%%   claro (>160): %.1f%%"
      % (100 * (a < 60).mean(), 100 * (a > 160).mean()))
print("  media RGB: %s" % (tuple(int(v) for v in rgb.mean(0)),))
bright = rgb[a.reshape(-1) > 80]
if len(bright):
    sat = 100 * ((bright.max(axis=1) - bright.min(axis=1))
                 / np.maximum(bright.max(axis=1), 1)).mean()
    print("  pixels quentes (R>B+12): %.1f%% | saturacao em areas luminosas: %.1f%%"
          % (quente, sat))
actor_gray = np.array(actor.convert("L"), dtype=float)
actor_mask = np.array(actor.getchannel("A")) > 0
print("  ator teste: mediana %.1f | pixels opacos %d"
      % (np.median(actor_gray[actor_mask]), int(actor_mask.sum())))
# mapa 8x8 de luminância (para ver se a luz tem fonte)
mapa = []
for my in range(8):
    linha = []
    for mx in range(8):
        bloco = a[my * H // 8:(my + 1) * H // 8, mx * W // 8:(mx + 1) * W // 8]
        linha.append(int(np.median(bloco)))
    mapa.append(linha)
print("  mapa 8x8:", mapa)
