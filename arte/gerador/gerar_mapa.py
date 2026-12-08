#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Gera o mapa 80x48 (ground/props) do obj_background/Create_0.gml.

Uso:
    python3 arte/gerador/gerar_mapa.py          # imprime os dois blocos GML
    python3 arte/gerador/gerar_mapa.py previa   # grava arte/tileset/previa_mapa.png

O layout (80x48 tiles de 16px = 1280x768):
    y 0..6    bairro norte   (casas, árvores)
    y 7..9    rua de pedra
    y 10..37  praça          (pedra, anel, fonte, poço, bancos, barracas)
    y 38..40  rua de pedra
    y 41..47  bairro sul
    x 7..9 e x 70..72  ruas de pedra verticais
"""

import os
import sys

from PIL import Image

RAIZ = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
sys.path.insert(0, os.path.join(RAIZ, 'arte', 'gerador'))
from gerar_tileset import Canvas, PROPS, indice_chao  # noqa: E402

W, H = 80, 48

# praça: x 16..63, y 10..37
PX0, PY0, PX1, PY1 = 16, 10, 63, 37
CX, CY = (PX0 + PX1) / 2.0, (PY0 + PY1) / 2.0     # 39.5, 23.5


def _branco():
    return [[',' for _ in range(W)] for _ in range(H)]


def _ret(g, x0, y0, x1, y1, ch):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            if 0 <= x < W and 0 <= y < H:      # nada fora do mapa
                g[y][x] = ch


def _prop(p, x, y, k):
    if 0 <= x < W and 0 <= y < H:
        p[y][x] = k


def monta():
    g = _branco()
    p = [[' ' for _ in range(W)] for _ in range(H)]

    # ---- ruas de pedra (anel em volta da praça) ----
    _ret(g, 0, 7, W - 1, 9, 'r')
    _ret(g, 0, 38, W - 1, 40, 'r')
    _ret(g, 7, 0, 9, H - 1, 'r')
    _ret(g, 70, 0, 72, H - 1, 'r')

    # ---- praça ----
    _ret(g, PX0, PY0, PX1, PY1, '#')
    # anel de medalhões ao redor do centro
    for y in range(PY0, PY1 + 1):
        for x in range(PX0, PX1 + 1):
            d = abs(x - CX) + abs(y - CY)
            if 5.0 <= d <= 7.0:
                g[y][x] = 'o'
    # tapetes na parte de baixo da praça
    for (tx0, ty0) in ((PX0 + 5, PY1 - 6), (PX1 - 8, PY1 - 6)):
        _ret(g, tx0, ty0, tx0 + 3, ty0 + 1, 'c')

    # ---- as duas casas da investigação (dentro da praça, de frente para o sul) ----
    _prop(p, 20, 14, 'H')                       # casa da esquerda: abre
    _prop(p, 42, 14, 'H')                       # casa da direita: trancada

    # ---- bairro norte e sul: casas decorativas ----
    for hx in (1, 20, 40, 55, 74):
        _prop(p, hx, 5, 'H')
        _prop(p, hx, 47, 'H')

    # ---- árvores ----
    for tx in (12, 28, 48, 64):
        _prop(p, tx, 3, 'T')
        _prop(p, tx, 43, 'P')
    for ty in (13, 21, 29, 35):
        _prop(p, 2, ty, 'P')
        _prop(p, 77, ty, 'T')
    _prop(p, 11, 28, 'T')
    _prop(p, 68, 28, 'T')

    # ---- praça: fonte, poço, bancos, barracas, cercas ----
    _prop(p, 39, 23, 'F')                       # fonte no centro
    _prop(p, 25, 17, 'W')                       # poço
    for bx, by in ((31, 31), (46, 31), (31, 16), (46, 16)):
        _prop(p, bx, by, 'N')                   # bancos
    _prop(p, 52, 12, 'X')                       # barraca de feira
    _prop(p, 58, 12, 'S')                       # banca
    _prop(p, 56, 36, 'X')
    _prop(p, 20, 36, 'S')
    for cy in range(14, 23):
        _prop(p, 13, cy, 'C')                   # cerca na faixa oeste
        _prop(p, 66, cy, 'C')                   # cerca na faixa leste

    # ---- postes ao longo das ruas ----
    for lx in (4, 20, 40, 60, 76):
        _prop(p, lx, 8, 'L')
        _prop(p, lx, 39, 'L')

    # ---- barris e arbustos ----
    for bx, by in ((10, 6), (63, 6), (10, 41), (63, 41)):
        _prop(p, bx, by, 'B')
    for bx, by in ((10, 10), (69, 10), (10, 37), (69, 37)):
        _prop(p, bx, by, 'b')

    return g, p


def gml(g, p):
    """Imprime os dois blocos prontos para colar no Create_0.gml."""
    print('ground = [')
    for linha in g:
        print('    "%s",' % ''.join(linha))
    print('];')
    print()
    print('props = [')
    for linha in p:
        print('    "%s",' % ''.join(linha))
    print('];')


def previa(g, p, tileset, caminho, escala=2):
    """Desenha o mapa como o jogo desenha (chão + props)."""
    tmp = Canvas(W * 16, H * 16)
    for ty in range(H):
        for tx in range(W):
            i = indice_chao(g[ty][tx], tx, ty)
            if i is None:
                continue
            for y in range(16):
                for x in range(16):
                    tmp.set(tx * 16 + x, ty * 16 + y,
                            tileset.getpixel((i * 16 + x, y)))
    lista = [(ty, tx) for ty in range(H) for tx in range(W) if p[ty][tx] != ' ']
    lista.sort()
    for ty, tx in lista:
        d = PROPS.get(p[ty][tx])
        if not d:
            continue
        sx, sy, w, hh = d
        for y in range(hh):
            for x in range(w):
                c = tileset.getpixel((sx + x, sy + y))
                if c[3]:
                    tmp.set(tx * 16 + x, (ty + 1) * 16 - hh + y, c)
    tmp.img.resize((W * 16 * escala, H * 16 * escala), Image.NEAREST).save(caminho)
    print('previa ->', caminho)


def main():
    g, p = monta()
    if len(sys.argv) > 1 and sys.argv[1] == 'previa':
        ts = Image.open(os.path.join(RAIZ, 'arte', 'tileset', 'spr_tiles_novo.png')).convert('RGBA')
        previa(g, p, ts, os.path.join(RAIZ, 'arte', 'tileset', 'previa_mapa.png'))
        # conferência: tamanhos e tiles desconhecidos
        assert all(len(l) == W for l in g) and len(g) == H
        assert all(len(l) == W for l in p) and len(p) == H
        print('mapa %dx%d OK' % (W, H))
    else:
        gml(g, p)


if __name__ == '__main__':
    main()
