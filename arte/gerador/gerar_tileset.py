#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Gera o tileset 256x256 de "Lazaros" (spr_tiles) e uma prévia da praça.

Uso:
    python3 arte/gerador/gerar_tileset.py

Saída (em arte/tileset/):
    spr_tiles_novo.png   tileset 256x256 pronto para copiar para o projeto
    previa_tileset.png   o tileset ampliado 2x, para inspeção
    previa_praca.png     a praça desenhada com o tileset novo, ampliada 2x

O layout é o mesmo do tileset original, então não é preciso mexer em
.yy/.yyp nem no GML que desenha o chão (obj_background/Draw_0.gml).
"""

import math
import os
import re

from PIL import Image

W = H = 256
RAIZ = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SAIDA = os.path.join(RAIZ, "arte", "tileset")

# ---------------------------------------------------------------- paleta ----
def C(r, g, b, a=255):
    return (r, g, b, a)


def clara(c, f=1.30):
    return C(min(255, int(c[0] * f)), min(255, int(c[1] * f)), min(255, int(c[2] * f)))


def escura(c, f=0.76):
    return C(max(0, int(c[0] * f)), max(0, int(c[1] * f)), max(0, int(c[2] * f)))


OUT = C(10, 11, 9)          # contorno quase preto
DARK = C(26, 28, 25)
BLACK = C(44, 46, 50)
MORT = C(56, 54, 72)        # argamassa / pedra escura
STONE = C(84, 84, 128)      # ardósia
STONE2 = C(104, 102, 122)
STONE3 = C(116, 114, 134)
GREY = C(94, 92, 112)
ROOF_D = C(44, 46, 50)
ROOF = C(64, 66, 72)
ROOF_L = C(80, 82, 90)
WALL = C(62, 62, 102)
CREAM = C(217, 227, 184)
ORANGE = C(217, 119, 47)
ORANGE_L = C(232, 150, 60)
ORANGE_D = C(205, 112, 42)
PURPLE = C(122, 56, 110)
PURPLE_L = C(156, 84, 140)
WOOD = C(120, 76, 44)
WOOD_L = C(150, 100, 60)
WOOD_D = C(76, 48, 30)
WOOD_DD = C(46, 40, 36)
TAN = C(120, 96, 70)
GROUND = C(168, 98, 42)
RED = C(140, 52, 48)
RED_D = C(100, 34, 36)
MAROON = C(112, 58, 86)
MAROON_D = C(84, 40, 66)
GREEN = C(108, 149, 100)
GREEN_D = C(60, 92, 58)
GREEN_L = C(139, 181, 125)
SOMBRA = C(10, 11, 9, 74)   # sombra de contato


def h(x, y, s=0):
    """Hash determinístico (nada de random no Draw)."""
    return ((x * 73856093) ^ (y * 19349663) ^ (s * 83492791)) & 0x7FFFFFFF


# ------------------------------------------------------------ canvas --------
class Canvas:
    def __init__(self, w, h):
        self.img = Image.new("RGBA", (w, h), (0, 0, 0, 0))
        self.px = self.img.load()
        self.w = w
        self.h = h

    def set(self, x, y, c):
        x = int(round(x))
        y = int(round(y))
        if 0 <= x < self.w and 0 <= y < self.h:
            self.px[x, y] = c

    def rect(self, x, y, w, hh, c):
        for j in range(int(y), int(y + hh)):
            for i in range(int(x), int(x + w)):
                self.set(i, j, c)

    def hline(self, x0, x1, y, c):
        for i in range(int(x0), int(x1) + 1):
            self.set(i, y, c)

    def vline(self, x, y0, y1, c):
        for j in range(int(y0), int(y1) + 1):
            self.set(x, j, c)

    def poly(self, pts, c):
        ys = [p[1] for p in pts]
        for y in range(int(min(ys)), int(max(ys)) + 1):
            xs = []
            n = len(pts)
            for i in range(n):
                x1, y1 = pts[i]
                x2, y2 = pts[(i + 1) % n]
                if (y1 <= y < y2) or (y2 <= y < y1):
                    t = (y - y1) / float(y2 - y1)
                    xs.append(x1 + t * (x2 - x1))
            xs.sort()
            for k in range(0, len(xs) - 1, 2):
                for x in range(int(round(xs[k])), int(round(xs[k + 1])) + 1):
                    self.set(x, y, c)

    def ellipse(self, cx, cy, rx, ry, c):
        for y in range(int(cy - ry), int(cy + ry) + 1):
            for x in range(int(cx - rx), int(cx + rx) + 1):
                dx = (x - cx) / float(rx)
                dy = (y - cy) / float(ry)
                if dx * dx + dy * dy <= 1.0:
                    self.set(x, y, c)

    def save(self, path):
        self.img.save(path)


# ------------------------------------------------------------ chão ---------
def _laje(cv, x0, y0, base, rachadura=False):
    """Laje 4x4 com bisel discreto, poros e, se pedirem, rachadura."""
    for j in range(4):
        for i in range(4):
            c = base
            if j == 0:
                c = clara(base, 1.13)
            elif j == 3:
                c = escura(base, 0.87)
            if i == 3 and 0 < j < 3:
                c = escura(base, 0.94)
            cv.set(x0 + i, y0 + j, c)
    # poros da pedra
    for k in range(2):
        if h(x0, y0, 31 + k) % 3 == 0:
            cv.set(x0 + 1 + h(x0, y0, 41 + k) % 2, y0 + 1 + h(x0, y0, 51 + k) % 2,
                   escura(base, 0.82))
    if rachadura:
        cv.set(x0 + 1, y0 + 1, escura(base, 0.7))
        cv.set(x0 + 2, y0 + 2, escura(base, 0.7))
        cv.set(x0 + 2, y0 + 3, escura(base, 0.7))


def tile_pedra(cv, ox, variante):
    """Calçada de lajes 3x3: bisel, poros, musgo e rachadura."""
    mats = {
        0: [[STONE2, STONE, STONE3], [STONE, STONE3, STONE2], [STONE3, STONE2, STONE]],
        1: [[STONE3, STONE2, STONE], [STONE2, STONE, GREY], [STONE, STONE3, STONE2]],
        2: [[STONE, STONE3, STONE2], [STONE3, GREY, STONE], [STONE2, STONE, STONE3]],
    }[variante]
    for gy in range(3):
        for gx in range(3):
            x0 = ox + 1 + gx * 5
            y0 = 1 + gy * 5
            rach = (variante == 2 and gx == 1 and gy == 1)
            _laje(cv, x0, y0, mats[gy][gx], rach)
    # argamassa com pequenas variações
    for k in range(16):
        for g in (0, 5, 10, 15):
            c = MORT
            if h(ox + g, k, 61) % 5 == 0:
                c = escura(MORT, 0.85)
            cv.set(ox + g, k, c)
            c = MORT
            if h(k, g, 62) % 5 == 0:
                c = escura(MORT, 0.85)
            cv.set(k, g, c)
    # musgo na argamassa
    musgo = [(0, 7), (5, 12), (10, 3), (15, 9), (7, 0), (12, 15)]
    for i, (x, y) in enumerate(musgo):
        if (i + variante) % 3 == 0:
            continue
        cv.set(ox + x, y, escura(GREEN, 0.95))
        if (i + variante) % 2 == 0:
            cv.set(ox + x + (1 if x < 15 else -1), y, GREEN_D)


def _mancha(cv, ox, cx, cy, rx, ry, c, semente=0, ymax=15):
    """Mancha orgânica (não retangular) para dar leitura de terreno."""
    for y in range(int(cy - ry) - 1, min(int(cy + ry) + 2, ymax + 1)):
        for x in range(int(cx - rx) - 1, int(cx + rx) + 2):
            dx = (x - cx) / float(rx)
            dy = (y - cy) / float(ry)
            d = math.hypot(dx, dy)
            ang = math.atan2(dy, dx)
            r = (1.0 + 0.30 * math.sin(3 * ang + semente)
                 + 0.16 * math.sin(5 * ang + 2.0 * semente)
                 + 0.08 * math.sin(8 * ang))
            if d <= r:
                cv.set(ox + x, y, c)


def _tufos(cv, ox, variante, n):
    """Tufos de capim: 3 lâminas cada, em verde com ponta clara."""
    base = [(2, 5), (12, 7), (6, 12), (13, 13), (9, 3), (4, 9), (11, 10)]
    for i in range(n):
        x, y = base[(i + variante * 3) % len(base)]
        cv.set(ox + x, y, GREEN_D)
        cv.set(ox + x + 1, y, GREEN)
        cv.set(ox + x + 1, y + 1, GREEN_L)
        cv.set(ox + x + 2, y, GREEN_D)
        cv.set(ox + x, y + 1, GREEN)


def tile_terra(cv, ox, variante):
    """Campo: base quente com manchas orgânicas, tufos, flores e seixos."""
    base = GROUND
    cv.rect(ox, 0, 16, 16, base)
    # manchas orgânicas (esfumaçado, sem arestas retas)
    esc = escura(base, 0.84)
    clar = clara(base, 1.13)
    manchas = [
        (3, 3, 4.5, 3.5, esc, 0.4),
        (12, 2, 4.0, 3.0, clar, 1.7),
        (5, 12, 5.5, 4.0, esc, 2.9),
        (13, 12, 4.0, 3.5, clar, 4.1),
        (9, 7, 3.5, 3.0, escura(base, 0.90), 5.3),
    ]
    for i, (cx, cy, rx, ry, c, s) in enumerate(manchas):
        if (i + variante) % 4 == 3:
            continue
        _mancha(cv, ox, cx, cy, rx, ry, c, s)
    # mancha de grama (verde) para quebrar o marrom
    if variante != 1:
        _mancha(cv, ox, 12.5, 6.0, 3.2, 2.6, escura(GREEN, 1.05), 2.2)
    # tufos de capim
    _tufos(cv, ox, variante, 4 if variante != 2 else 3)
    # lâminas secas
    for i in range(4):
        x = (i * 6 + variante * 4 + 1) % 15
        y = (i * 8 + variante * 3 + 2) % 14
        cv.set(ox + x, y, ORANGE_D)
        cv.set(ox + x, y + 1, escura(ORANGE_D, 0.9))
    # flor (só nas variantes 1 e 2)
    if variante == 1:
        fx, fy = 5, 7
    elif variante == 2:
        fx, fy = 12, 4
    else:
        fx = fy = -1
    if fy >= 0:
        cv.set(ox + fx, fy, CREAM)
        cv.set(ox + fx + 1, fy, PURPLE_L)
        cv.set(ox + fx, fy + 1, PURPLE_L)
        cv.set(ox + fx + 1, fy + 1, CREAM)
    # seixos
    for i in range(3):
        x = (i * 7 + variante * 5 + 3) % 15
        y = (i * 5 + variante * 2 + 9) % 15
        cv.set(ox + x, y, GREY)
        if i == 0:
            cv.set(ox + x + 1, y, escura(GREY, 0.85))
    # grão esparso
    for i in range(9):
        x = (i * 5 + variante * 3 + 1) % 16
        y = (i * 7 + variante * 2 + 4) % 16
        cv.set(ox + x, y, escura(base, 0.90) if i % 2 else clara(base, 1.05))


def tile_caminho(cv, ox):
    """Terra batida: manchas orgânicas, seixos e sulcos discretos."""
    base = TAN
    cv.rect(ox, 0, 16, 16, base)
    manchas = [
        (3, 3, 4.0, 3.0, escura(base, 0.88), 0.6),
        (12, 6, 4.5, 3.5, clara(base, 1.07), 1.9),
        (5, 12, 5.0, 3.5, escura(base, 0.92), 3.1),
        (13, 13, 3.5, 3.0, clara(base, 1.05), 4.4),
    ]
    for cx, cy, rx, ry, c, s in manchas:
        _mancha(cv, ox, cx, cy, rx, ry, c, s)
    # sulcos (rodas)
    for k in range(2):
        y = 4 + k * 7
        for x in range(16):
            if h(ox + x, y, 71) % 6 == 0:
                cv.set(ox + x, y, escura(base, 0.9))
    # seixos
    for i in range(5):
        x = (i * 6 + 2) % 15
        y = (i * 9 + 5) % 15
        cv.set(ox + x, y, GREY)
    for i in range(4):
        x = (i * 7 + 4) % 15
        y = (i * 5 + 10) % 15
        cv.set(ox + x, y, escura(base, 0.85))


def tile_anel(cv, ox):
    """Medalhão do anel da praça: mármore escuro, losango claro e ponto crema."""
    cv.rect(ox, 0, 16, 16, MAROON_D)
    cv.rect(ox + 1, 1, 14, 14, MAROON)
    for k in range(14):
        cv.set(ox + 1 + k, 1, clara(MAROON, 1.10))
        cv.set(ox + 1, 1 + k, clara(MAROON, 1.10))
        cv.set(ox + 14, 1 + k, escura(MAROON, 0.85))
        cv.set(ox + 1 + k, 14, escura(MAROON, 0.85))
    # losango preenchido
    for dy in range(-4, 5):
        w = 4 - abs(dy)
        for dx in range(-w, w + 1):
            cv.set(ox + 8 + dx, 8 + dy, clara(RED, 1.12))
    for dy in range(-2, 3):
        w = 2 - abs(dy)
        for dx in range(-w, w + 1):
            cv.set(ox + 8 + dx, 8 + dy, RED)
    cv.set(ox + 8, 8, CREAM)


def tile_tapete(cv, ox):
    """Tapete de feira: vermelho com borda crema, losango e trama."""
    cv.rect(ox, 0, 16, 16, RED_D)
    cv.rect(ox + 1, 1, 14, 14, RED)
    cv.rect(ox + 3, 3, 10, 10, escura(RED, 0.92))
    cv.rect(ox + 4, 4, 8, 8, RED)
    # borda crema
    for k in range(10):
        cv.set(ox + 3 + k, 3, CREAM)
        cv.set(ox + 3 + k, 12, CREAM)
        cv.set(ox + 3, 4 + k, CREAM)
        cv.set(ox + 12, 4 + k, CREAM)
    # losango preenchido
    for dy in range(-3, 4):
        w = 3 - abs(dy)
        for dx in range(-w, w + 1):
            cv.set(ox + 8 + dx, 8 + dy, CREAM)
    cv.set(ox + 8, 8, RED_D)
    # tramas
    for k in range(16):
        if h(ox + k, 0, 5) % 7 == 0:
            cv.set(ox + k, 0, escura(RED_D, 0.9))
        if h(0, k, 6) % 7 == 0:
            cv.set(ox, k, escura(RED_D, 0.9))


# ------------------------------------------------------------ props ---------
def sombra_contato(cv, cx, y_base, meia_largura, cor=SOMBRA):
    """Sombra suave no chão, para o objeto não parecer flutuar."""
    for dy in range(4):
        f = 1.0 - dy / 4.5
        rx = meia_largura * f
        for x in range(int(cx - rx), int(cx + rx) + 1):
            cv.set(x, y_base - 1 - dy, cor)


def arvore(cv, ox, oy, base, claro, escuro, fosco, sementes=0):
    """Copa orgânica (elipse com bordas irregulares) + tronco com raízes.

    A copa fica dentro da área 48x64: o draw_sprite_part_ext corta o que
    passar dos limites do recorte.
    """
    cx, cy, rx, ry = ox + 24, oy + 24, 19.0, 20.0
    for y in range(oy, oy + 49):
        for x in range(ox, ox + 48):
            dx = (x - cx) / rx
            dy = (y - cy) / ry
            d = math.hypot(dx, dy)
            ang = math.atan2(dy, dx)
            re = (1.0 + 0.11 * math.sin(3 * ang + 0.7) + 0.07 * math.sin(5 * ang + 2.1)
                  + 0.03 * math.sin(8 * ang + 4.0))
            if d > re:
                continue
            if d > re - 0.11:
                cv.set(x, y, OUT)
                continue
            l = (dx + dy) / 2.0
            if l < -0.30:
                c = claro
            elif l > 0.34:
                c = fosco
            else:
                c = base
            # cachos de folhas
            rr = h(x, y, sementes)
            if rr % 7 == 0:
                c = escuro
            elif rr % 11 == 0:
                c = claro
            # parte de baixo da copa mais escura (volume)
            if dy > 0.45 and rr % 5 == 0:
                c = escura(fosco, 0.9)
            cv.set(x, y, c)
    # frutinhas / flores
    frutas = [(ox + 12, oy + 14), (ox + 30, oy + 10), (ox + 20, oy + 26), (ox + 34, oy + 28)]
    for i, (x, y) in enumerate(frutas):
        if i % 2 == sementes % 2:
            cv.set(x, y, CREAM)
            cv.set(x + 1, y, claro)
    # tronco
    for y in range(oy + 42, oy + 64):
        meia = 3 + max(0, (y - (oy + 52)) // 3)
        for x in range(cx - meia - 1, cx + meia + 2):
            borda = (x == cx - meia - 1 or x == cx + meia + 1)
            c = OUT if borda else WOOD
            if not borda:
                if x < cx - 1:
                    c = WOOD_L
                elif x > cx + 1:
                    c = WOOD_D
                if h(x, y, 4) % 9 == 0:
                    c = WOOD_DD
            cv.set(x, y, c)
    # raízes
    for i, d in enumerate((-1, 1)):
        for k in range(4):
            cv.set(cx + d * (3 + k), oy + 60 + k, WOOD_D)
            cv.set(cx + d * (3 + k) + d, oy + 60 + k, OUT)
    sombra_contato(cv, cx, oy + 63, 15)


def casa(cv, ox, oy):
    """Casa 6x6 com telhado, chaminé, janelas acesas e porta."""
    topo = oy
    # chaminé
    cv.rect(ox + 66, topo + 2, 18, 10, OUT)
    cv.rect(ox + 67, topo + 3, 16, 9, escura(ROOF))
    for k in range(3):
        cv.hline(ox + 67, ox + 83, topo + 5 + k * 3, ROOF_D)
    cv.rect(ox + 65, topo, 20, 2, OUT)
    cv.rect(ox + 66, topo + 1, 18, 1, ROOF_L)
    # telhado (trapezoide)
    cv.poly([(ox + 4, topo + 6), (ox + 92, topo + 6), (ox + 96, topo + 40), (ox, topo + 40)], ROOF)
    cv.poly([(ox + 4, topo + 6), (ox + 92, topo + 6), (ox + 93, topo + 10), (ox + 3, topo + 10)], ROOF_L)
    for k in range(8):
        y = topo + 10 + k * 4
        f = (k + 1) / 8.0
        x0 = ox + 4 - 4 * f
        x1 = ox + 92 + 4 * f
        cor = ROOF_L if k % 2 == 0 else ROOF_D
        cv.hline(int(x0), int(x1), y, cor)
        cv.hline(int(x0), int(x1), y + 1, escura(cor, 0.85))
    for k in range(6):
        x = ox + 6 + k * 14
        cv.vline(int(x), topo + 10, topo + 40, escura(ROOF, 0.8))
    # beiral
    cv.rect(ox, topo + 40, 96, 4, OUT)
    cv.rect(ox, topo + 40, 96, 1, ROOF_L)
    # sombra do beiral na parede
    cv.rect(ox + 2, topo + 44, 92, 3, escura(WALL, 0.8))
    # parede
    cv.rect(ox + 1, topo + 44, 94, 50, OUT)
    cv.rect(ox + 2, topo + 45, 92, 48, WALL)
    for k in range(0, 92, 8):
        cv.hline(ox + 2 + k, ox + 2 + k + 7, topo + 45, clara(WALL, 1.06))
    for k in range(4):
        cv.hline(ox + 2, ox + 93, topo + 57 + k * 9, escura(WALL, 0.9))
    # cantos
    cv.vline(ox + 2, topo + 45, topo + 92, clara(WALL, 1.12))
    cv.vline(ox + 93, topo + 45, topo + 92, escura(WALL, 0.85))
    # janelas
    for wx in (ox + 10, ox + 70):
        cv.rect(wx, topo + 54, 20, 22, OUT)
        cv.rect(wx + 1, topo + 55, 18, 20, WOOD_DD)
        cv.rect(wx + 2, topo + 56, 16, 18, CREAM)
        for k in range(16):
            cv.set(wx + 2 + k, topo + 56, clara(CREAM))
            cv.set(wx + 2 + k, topo + 73, escura(CREAM, 0.85))
        cv.rect(wx + 9, topo + 56, 2, 18, WOOD_D)
        cv.rect(wx + 2, topo + 64, 16, 2, WOOD_D)
        cv.rect(wx - 1, topo + 76, 22, 2, STONE3)
    # porta
    cv.rect(ox + 41, topo + 62, 16, 32, OUT)
    cv.rect(ox + 42, topo + 63, 14, 31, WOOD)
    cv.rect(ox + 43, topo + 64, 12, 13, WOOD_L)
    cv.rect(ox + 43, topo + 80, 12, 13, WOOD_D)
    cv.set(ox + 52, topo + 79, CREAM)
    cv.rect(ox + 39, topo + 94, 20, 2, STONE3)
    # rodapé de pedra
    for k in range(6):
        cv.rect(ox + 2 + k * 15, topo + 92, 14, 3, STONE2)
        cv.vline(ox + 2 + k * 15, topo + 92, topo + 94, MORT)
    sombra_contato(cv, ox + 48, topo + 96, 46)


def fachada_porta(cv, ox, oy, variante):
    """Moldura de entrada gerada como sobreposição transparente 64x48."""
    if variante == 0:
        moldura = STONE2
        moldura_l = STONE3
        porta = MAROON_D
        painel = WOOD_D
        painel_l = WOOD
        degrau = STONE2
    else:
        moldura = WOOD_DD
        moldura_l = WOOD_L
        porta = GREEN_D
        painel = GREEN
        painel_l = GREEN_L
        degrau = TAN

    cv.rect(ox + 20, oy + 10, 24, 38, OUT)
    cv.rect(ox + 21, oy + 11, 22, 35, moldura)
    cv.vline(ox + 22, oy + 12, oy + 44, moldura_l)
    cv.hline(ox + 19, ox + 44, oy + 10, moldura_l)
    cv.rect(ox + 24, oy + 14, 16, 33, OUT)
    cv.rect(ox + 25, oy + 15, 14, 31, porta)
    cv.rect(ox + 27, oy + 17, 10, 10, painel)
    cv.rect(ox + 28, oy + 18, 8, 1, painel_l)
    cv.hline(ox + 27, ox + 37, oy + 29, painel_l)
    cv.rect(ox + 27, oy + 31, 10, 12, painel)
    cv.rect(ox + 28, oy + 32, 8, 1, painel_l)
    cv.set(ox + 36, oy + 30, moldura_l)
    cv.rect(ox + 18, oy + 45, 28, 3, OUT)
    cv.rect(ox + 19, oy + 45, 26, 1, degrau)
    cv.rect(ox + 21, oy + 46, 22, 1, moldura_l)


def barraca(cv, ox, oy):
    """Barraca de feira com toldo listrado e balcão de madeira."""
    topo = oy
    # postes
    for px in (ox + 2, ox + 60):
        cv.rect(px, topo + 34, 3, 28, OUT)
        cv.rect(px + 1, topo + 35, 1, 27, WOOD_L)
    # toldo
    cv.poly([(ox + 1, topo + 8), (ox + 63, topo + 8), (ox + 58, topo + 34), (ox + 6, topo + 34)], OUT)
    for k in range(6):
        f0 = k / 6.0
        f1 = (k + 1) / 6.0
        xa0 = ox + 1 + (63 - 1) * f0
        xb0 = ox + 1 + (63 - 1) * f1
        xa1 = ox + 6 + (58 - 6) * f0
        xb1 = ox + 6 + (58 - 6) * f1
        cor = CREAM if k % 2 == 0 else ORANGE
        cv.poly([(xa0, topo + 8), (xb0, topo + 8), (xb1, topo + 34), (xa1, topo + 34)], cor)
        cv.poly([(xa0, topo + 8), (xb0, topo + 8), (xb0 - 1, topo + 9), (xa0 + 1, topo + 9)], clara(cor))
    # borda do toldo (sanefa)
    for k in range(8):
        x = ox + 4 + k * 7
        cv.rect(x, topo + 34, 6, 4, CREAM if k % 2 == 0 else ORANGE)
        cv.set(x, topo + 38, OUT)
    cv.hline(ox + 2, ox + 62, topo + 38, OUT)
    # balcão
    cv.rect(ox + 4, topo + 44, 56, 4, OUT)
    cv.rect(ox + 5, topo + 45, 54, 2, WOOD_L)
    cv.rect(ox + 4, topo + 48, 56, 14, OUT)
    cv.rect(ox + 5, topo + 49, 54, 12, WOOD)
    for k in range(4):
        cv.hline(ox + 5, ox + 59, topo + 52 + k * 3, WOOD_D)
    cv.rect(ox + 5, topo + 62, 54, 2, WOOD_DD)
    # mercadorias
    cv.ellipse(ox + 16, topo + 44, 5, 3, OUT)
    cv.ellipse(ox + 16, topo + 43, 4, 2, ORANGE)
    cv.ellipse(ox + 28, topo + 44, 5, 3, OUT)
    cv.ellipse(ox + 28, topo + 43, 4, 2, RED)
    cv.rect(ox + 40, topo + 40, 8, 5, OUT)
    cv.rect(ox + 41, topo + 41, 6, 3, CREAM)
    sombra_contato(cv, ox + 32, topo + 64, 32)


def barril(cv, ox, oy):
    cv.rect(ox + 2, oy + 2, 12, 12, OUT)
    cv.rect(ox + 3, oy + 3, 10, 10, WOOD)
    cv.rect(ox + 3, oy + 3, 10, 2, WOOD_L)
    cv.rect(ox + 3, oy + 6, 10, 2, WOOD_D)
    cv.rect(ox + 3, oy + 10, 10, 2, WOOD_D)
    cv.vline(ox + 6, oy + 3, oy + 12, WOOD_D)
    cv.vline(ox + 9, oy + 3, oy + 12, WOOD_D)
    cv.ellipse(ox + 8, oy + 3, 5, 2, OUT)
    cv.ellipse(ox + 8, oy + 3, 4, 1, WOOD_L)


def poste(cv, ox, oy):
    """Poste de luz com halo quente."""
    for k in range(10):
        f = 1.0 - k / 12.0
        cv.ellipse(ox + 8, oy + 14 + k, 7.5 * f, 4 * f, C(232, 150, 60, 26))
    cv.rect(ox + 6, oy + 34, 5, 12, OUT)
    cv.rect(ox + 7, oy + 35, 3, 10, escura(WOOD))
    cv.rect(ox + 5, oy + 44, 7, 3, OUT)
    cv.rect(ox + 6, oy + 45, 5, 2, WOOD_D)
    # lampada
    cv.rect(ox + 4, oy + 24, 9, 10, OUT)
    cv.rect(ox + 5, oy + 25, 7, 8, CREAM)
    cv.set(ox + 6, oy + 26, ORANGE_L)
    cv.set(ox + 9, oy + 27, ORANGE_L)
    cv.rect(ox + 3, oy + 22, 11, 3, OUT)
    cv.rect(ox + 5, oy + 21, 7, 1, ROOF_L)
    cv.rect(ox + 6, oy + 20, 5, 1, OUT)


def banca(cv, ox, oy):
    """Banca de feira simples."""
    cv.rect(ox + 1, oy + 8, 46, 3, OUT)
    cv.rect(ox + 2, oy + 9, 44, 2, WOOD_L)
    cv.rect(ox + 1, oy + 11, 46, 16, OUT)
    cv.rect(ox + 2, oy + 12, 44, 14, WOOD)
    for k in range(3):
        cv.hline(ox + 2, ox + 45, oy + 15 + k * 4, WOOD_D)
    cv.rect(ox + 2, oy + 25, 44, 2, WOOD_DD)
    cv.ellipse(ox + 12, oy + 8, 6, 3, OUT)
    cv.ellipse(ox + 12, oy + 7, 5, 2, RED)
    cv.ellipse(ox + 24, oy + 8, 6, 3, OUT)
    cv.ellipse(ox + 24, oy + 7, 5, 2, ORANGE)
    cv.ellipse(ox + 36, oy + 8, 6, 3, OUT)
    cv.ellipse(ox + 36, oy + 7, 5, 2, CREAM)
    sombra_contato(cv, ox + 24, oy + 31, 22)


def arbusto(cv, ox, oy):
    for cx, cy, r in ((ox + 5, oy + 9, 4), (ox + 10, oy + 7, 5), (ox + 12, oy + 11, 3)):
        cv.ellipse(cx, cy, r, r, OUT)
    for cx, cy, r in ((ox + 5, oy + 8, 3), (ox + 10, oy + 6, 4), (ox + 12, oy + 10, 2)):
        cv.ellipse(cx, cy, r, r, GREEN_D)
    cv.set(ox + 10, oy + 4, GREEN)
    cv.set(ox + 8, oy + 6, GREEN_L)
    cv.set(ox + 12, oy + 7, GREEN)
    cv.set(ox + 6, oy + 7, GREEN)
    cv.set(ox + 7, oy + 10, GREEN_L)
    for x, y in ((ox + 7, oy + 5), (ox + 12, oy + 9)):
        cv.set(x, y, CREAM)
        cv.set(x + 1, y, PURPLE_L)


def tile_rua(cv, ox, variante):
    """Rua de pedra molhada: paralelepípedos quentes e brilhos discretos."""
    mort = C(58, 50, 46)
    mats = [[C(137, 118, 94), C(124, 107, 86)],
            [C(123, 106, 88), C(109, 92, 74)],
            [C(109, 91, 73), C(136, 115, 90)]]
    brilhos = [C(170, 137, 92), C(148, 141, 126), C(132, 139, 144)]
    reflexos_frios = [C(110, 122, 128), C(105, 119, 131), C(99, 114, 127)]
    cv.rect(ox, 0, 16, 16, mort)
    for gy in range(4):
        for gx in range(2):
            x0 = ox + 1 + gx * 8
            y0 = 1 + gy * 4
            base = mats[gy % 3][gx]
            for j in range(3):
                for i in range(7):
                    c = base
                    if j == 0:
                        c = clara(base, 1.14)
                    elif j == 2:
                        c = escura(base, 0.86)
                    if i == 6:
                        c = escura(base, 0.94)
                    cv.set(x0 + i, y0 + j, c)
            # poros e desgaste
            for k in range(2):
                if h(x0, y0, 91 + k) % 3 == 0:
                    cv.set(x0 + 1 + h(x0, y0, 93 + k) % 5,
                           y0 + h(x0, y0, 95 + k) % 3, escura(base, 0.80))
            if h(x0, y0, 97) % 4 == 0:
                cv.set(x0 + 2, y0 + 1, clara(base, 1.22))
            # Reflexos curtos e espaçados: legíveis em 16 px sem parecerem pistas.
            if h(gx + variante * 3, gy, 103) % 2 == 0:
                px = x0 + 1 + h(gx, gy + variante, 107) % 5
                py = y0 + h(gx + variante, gy, 109) % 2
                cv.set(px, py, brilhos[variante])
                cv.set(px + 1, py, brilhos[variante])
                if h(gx, gy, 113 + variante) % 2 == 0:
                    cv.set(px, min(y0 + 2, py + 1), reflexos_frios[variante])
    # argamassa irregular
    for k in range(12):
        if h(ox, k, 99) % 4 == 0:
            cv.set(ox + h(ox, k, 101) % 16, k, escura(mort, 0.88))


def poco(cv, ox, oy):
    """Poço de pedra com telhado e balde (32x48)."""
    # base: anel de pedras
    for y in range(oy + 26, oy + 48):
        for x in range(ox, ox + 32):
            dx = (x - (ox + 16)) / 14.0
            dy = (y - (oy + 38)) / 9.0
            d = math.hypot(dx, dy)
            if d > 1.05:
                continue
            if d > 0.92:
                cv.set(x, y, OUT)
                continue
            if d < 0.55:
                cv.set(x, y, C(24, 26, 32))
                continue
            c = STONE2 if (x + y) % 3 else STONE3
            if d > 0.80:
                c = escura(c, 0.88)
            cv.set(x, y, c)
    # topo do poço (boca)
    cv.ellipse(ox + 16, oy + 30, 13, 5, OUT)
    cv.ellipse(ox + 16, oy + 29, 12, 4, STONE)
    cv.ellipse(ox + 16, oy + 29, 9, 3, C(18, 20, 26))
    # postes
    for px in (ox + 6, ox + 24):
        cv.rect(px, oy + 8, 3, 22, OUT)
        cv.rect(px + 1, oy + 9, 1, 20, WOOD_L)
    # telhado
    cv.poly([(ox + 2, oy + 12), (ox + 30, oy + 12), (ox + 16, oy + 1)], OUT)
    cv.poly([(ox + 4, oy + 12), (ox + 28, oy + 12), (ox + 16, oy + 3)], ROOF)
    for k in range(4):
        cv.hline(ox + 6 + k * 2, ox + 26 - k * 2, oy + 12 - k, ROOF_L)
    cv.hline(ox + 2, ox + 30, oy + 12, OUT)
    # balde
    cv.rect(ox + 13, oy + 18, 6, 5, OUT)
    cv.rect(ox + 14, oy + 19, 4, 3, WOOD)
    cv.rect(ox + 13, oy + 16, 6, 2, OUT)
    cv.vline(ox + 16, oy + 12, oy + 16, WOOD_D)
    sombra_contato(cv, ox + 16, oy + 47, 14)


def banco(cv, ox, oy):
    """Banco de praça de madeira (32x24)."""
    # encosto
    cv.rect(ox + 2, oy + 2, 28, 3, OUT)
    cv.rect(ox + 3, oy + 3, 26, 2, WOOD_L)
    cv.rect(ox + 2, oy + 6, 28, 3, OUT)
    cv.rect(ox + 3, oy + 7, 26, 2, WOOD)
    # assento
    cv.rect(ox + 1, oy + 11, 30, 5, OUT)
    cv.rect(ox + 2, oy + 12, 28, 2, WOOD_L)
    cv.rect(ox + 2, oy + 14, 28, 1, WOOD_D)
    # pernas
    for px in (ox + 4, ox + 25):
        cv.rect(px, oy + 16, 3, 7, OUT)
        cv.rect(px + 1, oy + 17, 1, 5, WOOD_D)
    cv.rect(ox + 4, oy + 21, 24, 2, OUT)
    sombra_contato(cv, ox + 16, oy + 23, 13)


def fonte(cv, ox, oy):
    """Fonte de pedra com duas bacias (48x64)."""
    AGUA = C(72, 116, 158)
    AGUA_L = C(120, 168, 200)
    # bacia inferior
    cv.ellipse(ox + 24, oy + 54, 21, 8, OUT)
    cv.ellipse(ox + 24, oy + 53, 20, 7, STONE)
    cv.ellipse(ox + 24, oy + 52, 17, 5, AGUA)
    cv.ellipse(ox + 20, oy + 51, 6, 2, AGUA_L)
    # coluna
    cv.rect(ox + 20, oy + 26, 8, 28, OUT)
    cv.rect(ox + 21, oy + 27, 6, 26, STONE2)
    cv.vline(ox + 22, oy + 28, oy + 52, STONE3)
    cv.rect(ox + 18, oy + 44, 12, 3, OUT)
    cv.rect(ox + 19, oy + 45, 10, 1, STONE3)
    # bacia superior
    cv.ellipse(ox + 24, oy + 26, 13, 6, OUT)
    cv.ellipse(ox + 24, oy + 25, 12, 5, STONE)
    cv.ellipse(ox + 24, oy + 24, 10, 4, AGUA)
    cv.ellipse(ox + 21, oy + 23, 4, 1, AGUA_L)
    # jorro
    cv.rect(ox + 23, oy + 10, 2, 14, OUT)
    cv.rect(ox + 23, oy + 11, 1, 12, AGUA_L)
    cv.set(ox + 24, oy + 8, AGUA_L)
    cv.set(ox + 22, oy + 9, AGUA)
    cv.set(ox + 26, oy + 9, AGUA)
    cv.set(ox + 21, oy + 12, AGUA)
    cv.set(ox + 27, oy + 12, AGUA)
    sombra_contato(cv, ox + 24, oy + 62, 20)


def cerca(cv, ox, oy):
    """Segmento de cerca de madeira (16x16) -- repita na horizontal."""
    cv.rect(ox, oy + 4, 16, 2, OUT)
    cv.rect(ox + 1, oy + 5, 14, 1, WOOD_L)
    cv.rect(ox, oy + 10, 16, 2, OUT)
    cv.rect(ox + 1, oy + 11, 14, 1, WOOD_L)
    for px in (ox + 1, ox + 12):
        cv.rect(px, oy + 1, 3, 15, OUT)
        cv.rect(px + 1, oy + 2, 1, 13, WOOD)
        cv.set(px + 1, oy, WOOD_L)


# ------------------------------------------------------------ montagem ------
def gerar():
    cv = Canvas(W, H)
    tile_pedra(cv, 0, 0)
    tile_pedra(cv, 16, 1)
    tile_pedra(cv, 32, 2)
    tile_terra(cv, 48, 0)
    tile_terra(cv, 64, 1)
    tile_terra(cv, 80, 2)
    tile_caminho(cv, 96)
    tile_rua(cv, 112, 0)
    tile_rua(cv, 128, 1)
    tile_rua(cv, 144, 2)
    tile_anel(cv, 208)
    tile_tapete(cv, 224)

    arvore(cv, 0, 32, ORANGE, ORANGE_L, ORANGE_D, escura(ORANGE_D), sementes=0)
    arvore(cv, 48, 32, PURPLE, PURPLE_L, escura(PURPLE), escura(PURPLE, 0.7), sementes=1)
    barraca(cv, 96, 32)
    casa(cv, 0, 112)
    barril(cv, 112, 112)
    poste(cv, 128, 112)
    banca(cv, 160, 112)
    arbusto(cv, 208, 112)
    fachada_porta(cv, 0, 208, 0)
    fachada_porta(cv, 64, 208, 1)

    # props novos (lote 1): cerca, banco, poço e fonte
    cerca(cv, 144, 160)
    banco(cv, 160, 160)
    poco(cv, 160, 208)
    fonte(cv, 200, 192)
    return cv


# ------------------------------------------------------------ preview -------
def ler_mapa():
    """Lê ground, props e as dimensões do obj_background/Create_0.gml."""
    caminho = os.path.join(RAIZ, "detetive", "detetive", "objects",
                           "obj_background", "Create_0.gml")
    texto = open(caminho, encoding="utf-8").read()
    def bloco(nome):
        m = re.search(nome + r"\s*=\s*\[(.*?)\];", texto, re.S)
        return re.findall(r'"([^"]*)"', m.group(1))
    mw = int(re.search(r"global\.map_w\s*=\s*(\d+)", texto).group(1))
    mh = int(re.search(r"global\.map_h\s*=\s*(\d+)", texto).group(1))
    return bloco("ground"), bloco("props"), mw, mh


def indice_chao(ch, tx, ty):
    r = h(tx, ty) % 10
    if ch == "#":
        return 0 if r < 7 else (1 if r < 9 else 2)
    if ch == ",":
        return 3 if r < 6 else (4 if r < 9 else 5)
    if ch == ".":
        return 6
    if ch == "r":
        return 7 if r < 7 else (8 if r < 9 else 9)
    if ch == "o":
        return 13
    if ch == "c":
        return 14
    return None


PROPS = {"T": (0, 32, 48, 64), "P": (48, 32, 48, 64), "X": (96, 32, 64, 64),
         "H": (0, 112, 96, 96), "B": (112, 112, 16, 16), "L": (128, 112, 16, 48),
         "S": (160, 112, 48, 32), "b": (208, 112, 16, 16),
         "C": (144, 160, 16, 16), "N": (160, 160, 32, 24),
         "W": (160, 208, 32, 48), "F": (200, 192, 48, 64)}


def previa_praca(tileset, escala=2):
    """Desenha a praça como o jogo desenha, usando um tileset 256x256."""
    ground, props, mw, mh = ler_mapa()
    tmp = Canvas(mw * 16, mh * 16)
    for ty in range(mh):
        for tx in range(mw):
            i = indice_chao(ground[ty][tx], tx, ty)
            if i is None:
                continue
            for y in range(16):
                for x in range(16):
                    tmp.set(tx * 16 + x, ty * 16 + y, tileset.getpixel((i * 16 + x, y)))
    lista = []
    for ty in range(mh):
        for tx in range(mw):
            ch = props[ty][tx]
            if ch == " ":
                continue
            lista.append((ty, tx, ch))
    lista.sort()
    for ty, tx, ch in lista:
        d = PROPS.get(ch)
        if not d:
            continue
        sx, sy, w, hh = d
        base_x = tx * 16
        base_y = (ty + 1) * 16
        for y in range(hh):
            for x in range(w):
                c = tileset.getpixel((sx + x, sy + y))
                if c[3]:
                    tmp.set(base_x + x, base_y - hh + y, c)
    for ty in (5, 47):
        for tx, ch in enumerate(props[ty]):
            if ch != "H":
                continue
            variante = ((tx // 16) + ty) % 2
            sx = variante * 64
            base_x = tx * 16 + 16
            base_y = (ty + 1) * 16 - 48
            for y in range(48):
                for x in range(64):
                    c = tileset.getpixel((sx + x, 208 + y))
                    if c[3]:
                        tmp.set(base_x + x, base_y + y, c)
    return tmp.img.resize((mw * 16 * escala, mh * 16 * escala), Image.NEAREST)


def main():
    os.makedirs(SAIDA, exist_ok=True)
    cv = gerar()
    cv.save(os.path.join(SAIDA, "spr_tiles_novo.png"))
    cv.img.resize((W * 2, H * 2), Image.NEAREST).save(os.path.join(SAIDA, "previa_tileset.png"))

    novo = cv.img
    caminho_antigo = os.path.join(RAIZ, "detetive", "detetive", "sprites",
                                  "spr_tiles", "fb2caebe-d530-4c90-bfe6-289d8490e927.png")
    antigo = Image.open(caminho_antigo, "r").convert("RGBA")

    p_novo = previa_praca(novo, 2)
    p_antigo = previa_praca(antigo, 2)
    larg = p_novo.width + p_antigo.width + 12
    comp = Image.new("RGBA", (larg, max(p_novo.height, p_antigo.height)), (24, 24, 28, 255))
    comp.paste(p_antigo, (0, 0), p_antigo)
    comp.paste(p_novo, (p_antigo.width + 12, 0), p_novo)
    comp.save(os.path.join(SAIDA, "comparacao_praca.png"))
    p_novo.save(os.path.join(SAIDA, "previa_praca.png"))

    # close-up do canto da praça (pedra + campo), 3x em cima da prévia 2x
    close = p_novo.crop((200, 120, 480, 400)).resize((840, 840), Image.NEAREST)
    close.save(os.path.join(SAIDA, "close_up.png"))
    print("ok ->", SAIDA)


if __name__ == "__main__":
    main()
