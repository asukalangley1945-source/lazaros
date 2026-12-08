#!/usr/bin/env python3
"""Mockup do menu proposto (Noite Âmbar, capa da casa).

Desenha em PIL exatamente o que o scr_menu vai desenhar em GML: o mesmo
layout, as mesmas cores e as mesmas proporções (1278x720). Serve para aprovar
a direção antes de mexer no código do jogo.

Uso:  python3 arte/gerador/preview_menu.py
"""
import math
import os
import random
import sys

from PIL import Image, ImageDraw, ImageFont

RAIZ = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SERIF = "/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf"
SANS = "/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf"
PIXEL = os.path.join(RAIZ, "arte", "fontes", "Silkscreen-Regular.ttf")

# "serif" (a proposta) ou "pixel" (so a fonte que o jogo ja tem)
MODO = sys.argv[1] if len(sys.argv) > 1 else "serif"

W, H = 1278, 720

# ---------- paleta ----------
INK = (16, 11, 7)
INK2 = (10, 8, 5)
SKY_TOP = (20, 14, 9)
SKY_HOR = (152, 102, 50)
STREET = (80, 56, 28)
LUZ = (240, 208, 150)
LUZ2 = (232, 194, 122)
TITULO = (245, 239, 226)
TEXTO = (216, 201, 168)
TEXTO_FRACO = (150, 135, 110)
LARANJA = (217, 119, 47)


def letra_caixa(_fonte, _txt, _x, _y, _cor, _esp=0, _sombra=None):
    """Texto com tracking (espaço entre letras), como o draw_text do GML."""
    _x = float(_x)
    for _ch in _txt:
        if _sombra is not None:
            ImageDraw.Draw(img).text((_x + 2, _y + 3), _ch, font=_fonte, fill=_sombra)
        ImageDraw.Draw(img).text((_x, _y), _ch, font=_fonte, fill=_cor)
        _x += _fonte.getlength(_ch) + _esp
    return _x


def gradiente(_y0, _y1, _c0, _c1):
    for _y in range(_y0, _y1):
        _t = (_y - _y0) / max(1, _y1 - _y0)
        _c = tuple(int(_c0[i] + (_c1[i] - _c0[i]) * _t) for i in range(3))
        ImageDraw.Draw(img).line([0, _y, W, _y], fill=_c)


def predio(_x0, _y0, _x1, _y1, _cor, _janelas, _acesas, _quadro=26):
    d = ImageDraw.Draw(img)
    d.rectangle([_x0, _y0, _x1, _y1], fill=_cor)
    for _jy in range(_y0 + 14, _y1 - 10, _quadro + 12):
        for _jx in range(_x0 + 12, _x1 - 10, _quadro + 14):
            _aco = _jy * 7 + _jx * 13
            if _aco % 100 < _acesas:
                _c = _janelas[_aco % len(_janelas)]
                d.rectangle([_jx, _jy, _jx + _quadro - 8, _jy + _quadro - 6], fill=_c)
            else:
                d.rectangle([_jx, _jy, _jx + _quadro - 8, _jy + _quadro - 6], fill=INK2)


img = Image.new("RGB", (W, H), INK)

# ---------- céu ----------
gradiente(0, 470, SKY_TOP, SKY_HOR)

d = ImageDraw.Draw(img)
rnd = random.Random(7)

# ---------- skyline longe ----------
_x = -20
while _x < W:
    _bw = rnd.randint(70, 170)
    _bh = rnd.randint(120, 260)
    d.rectangle([_x, 470 - _bh, _x + _bw, 470], fill=(20, 14, 9))
    for _jy in range(470 - _bh + 12, 460, 22):
        for _jx in range(_x + 10, _x + _bw - 12, 20):
            if rnd.random() < 0.10:
                d.rectangle([_jx, _jy, _jx + 7, _jy + 9], fill=LUZ2)
    _x += _bw + rnd.randint(6, 26)

# ---------- prédio grande à direita (janelas acesas) ----------
predio(800, 88, 1278, 560, (84, 60, 34), [(238, 200, 132), (226, 178, 100), (246, 220, 170)], 74)
predio(640, 210, 800, 560, (52, 36, 20), [LUZ2], 34)

# ---------- poste ----------
_px = 980
d.rectangle([_px - 3, 268, _px + 3, 560], fill=(12, 9, 6))
d.rectangle([_px - 26, 258, _px + 26, 268], fill=(12, 9, 6))
d.ellipse([_px - 14, 246, _px + 14, 272], fill=(30, 22, 12))
d.ellipse([_px - 9, 250, _px + 9, 268], fill=LUZ)

# ---------- halo do poste (aditivo, como o bm_add do GML) ----------
import numpy as _np
_base = _np.asarray(img).astype(_np.float64)
_acum = _np.zeros((H, W, 3))
_yy, _xx = _np.mgrid[0:H, 0:W]
for _r in range(190, 0, -6):
    _a = 0.04 * (1 - _r / 190) ** 1.6
    _m = (((_xx - _px) / _r) ** 2 + ((_yy - 258) / (_r * 0.75)) ** 2) <= 1.0
    for _c in range(3):
        _acum[:, :, _c] += _m * _a * (196, 148, 62)[_c]
img = Image.fromarray(_np.clip(_base + _acum, 0, 255).astype(_np.uint8))
d = ImageDraw.Draw(img)

# ---------- rua molhada ----------
d.rectangle([0, 560, W, H], fill=STREET)
for _i in range(180):
    _y = 560 + rnd.randint(0, 150)
    _x = rnd.randint(0, W)
    _w = rnd.randint(20, 120)
    _c = (70 + rnd.randint(0, 50), 46 + rnd.randint(0, 34), 18 + rnd.randint(0, 16))
    d.rectangle([_x, _y, _x + _w, _y + 1], fill=_c)
# reflexo do poste
for _i in range(80):
    _t = _i / 80
    _w = 150 * (1 - _t) + 20
    _y = 566 + _i * 2
    d.rectangle([_px - _w / 2, _y, _px + _w / 2, _y + 1],
                fill=(int(150 + 100 * (1 - _t)), int(104 + 70 * (1 - _t)), int(36 + 24 * (1 - _t))))

# ---------- o Lazaros sob o poste (silhueta no molhado) ----------
_spr = Image.open(os.path.join(RAIZ, "detetive", "detetive", "sprites",
                               "spr_lazaros_down", "0b1b6f0d-c5a9-4146-931c-ac60ad1b4e16.png")).convert("RGBA")
_spr = _spr.resize((_spr.width * 4, _spr.height * 4), Image.NEAREST)
_mask = _spr.split()[3].point(lambda v: int(v * 0.92))
_img_sombra = Image.new("RGBA", _spr.size, (8, 6, 4, 255))
img.paste(Image.composite(_img_sombra, _spr, _mask), (936, 560 - _spr.height), _mask)
# reflexo dele
_ref = _spr.transpose(Image.FLIP_TOP_BOTTOM)
_ref = _ref.point(lambda v: int(v * 0.30))
img.paste(_ref, (936, 562), _ref.split()[3])


# ---------- chuva ----------
for _i in range(180):
    _x = rnd.randint(0, W)
    _y = rnd.randint(0, H)
    _l = rnd.randint(8, 22)
    d.line([_x, _y, _x - 2, _y + _l], fill=(90, 78, 60), width=1)

# ---------- vinheta (as bordas afundam) ----------
_sombra = Image.new("L", (W, H), 0)
_ds = ImageDraw.Draw(_sombra)
_ds.ellipse([-W * 0.20, -H * 0.30, W * 1.20, H * 1.30], fill=255)
_inv = _sombra.point(lambda v: int(130 * (1 - v / 255)))
img = Image.composite(Image.new("RGB", (W, H), (0, 0, 0)), img, _inv)
d = ImageDraw.Draw(img)

# ---------- título ----------
if MODO == "pixel":
    f_tit = ImageFont.truetype(PIXEL, 64)
    f_sub = ImageFont.truetype(PIXEL, 12)
    f_op = ImageFont.truetype(PIXEL, 14)
    f_rod = ImageFont.truetype(PIXEL, 10)
else:
    f_tit = ImageFont.truetype(SERIF, 80)
    f_sub = ImageFont.truetype(SERIF, 22)
    f_op = ImageFont.truetype(SERIF, 22)
    f_rod = ImageFont.truetype(PIXEL, 10)
_ty = 78
letra_caixa(f_tit, "LAZAROS", 84, _ty, TITULO, _esp=6, _sombra=(0, 0, 0))

# régua do título
d.rectangle([88, 200, 556, 202], fill=(90, 66, 40))
d.rectangle([88, 200, 250, 202], fill=LARANJA)
d.polygon([(566, 201), (578, 195), (590, 201), (578, 207)], fill=LARANJA)

letra_caixa(f_sub, "UM DETETIVE. UMA PRACA. UM LOOP.", 90, 222, TEXTO, _esp=3)

# ---------- menu ----------
ops = ["Novo Jogo", "Continuar", "Como Jogar", "Sair"]
sel = 0
for _i, _op in enumerate(ops):
    _y = 322 + _i * 48
    _ativo = (_i == sel)
    _cor = TITULO if _ativo else TEXTO
    if _ativo:
        d.rectangle([72, _y + 4, 75, _y + 26], fill=LARANJA)
        d.rectangle([118, _y + 14, 520, _y + 15], fill=(70, 54, 34))
    letra_caixa(f_op, _op.upper(), 92, _y, _cor, _esp=2,
                _sombra=(0, 0, 0) if _ativo else None)

# ---------- rodapé ----------
_rod = "W/S ou setas: escolher      Enter: confirmar      F9: salvar"
_d = ImageDraw.Draw(img)
_d.text((639 - f_rod.getlength(_rod) / 2, 660), _rod, font=f_rod, fill=TEXTO_FRACO)

# ---------- granulado ----------
_rnd = random.Random(11)
_px = img.load()
for _i in range(9000):
    _x = _rnd.randrange(W)
    _y = _rnd.randrange(H)
    _r, _g, _b = _px[_x, _y]
    _v = _rnd.randint(-9, 9)
    _px[_x, _y] = (max(0, min(255, _r + _v)), max(0, min(255, _g + _v)), max(0, min(255, _b + _v)))

img.save(os.path.join(RAIZ, "detetive", "preview_menu_proposta_%s.png" % MODO))
print("ok", img.size, MODO)
