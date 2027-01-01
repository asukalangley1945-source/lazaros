#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Previews e metricas do mundo, espelhando a composicao do GameMaker."""
import argparse
import math
import os
import re
import sys
import json
import time

import numpy as np
from PIL import Image, ImageDraw

RAIZ = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
PROJ = os.path.join(RAIZ, "detetive", "detetive")
CREATE = os.path.join(PROJ, "objects", "obj_background", "Create_0.gml")
LUZ = os.path.join(PROJ, "scripts", "scr_luz", "scr_luz.gml")
TILES = os.path.join(PROJ, "sprites", "spr_tiles",
                     "fb2caebe-d530-4c90-bfe6-289d8490e927.png")

VW, VH, Z = 426, 240, 3
W, H = VW * Z, VH * Z
LUZ_QUENTE = (255, 198, 96)


def le_mapa(nome):
    """Le as linhas de strings de um array do Create_0.gml."""
    with open(CREATE, encoding="utf-8") as arquivo:
        texto = arquivo.read()
    achado = re.search(r"%s\s*=\s*\[(.*?)\];" % re.escape(nome), texto, re.S)
    if not achado:
        raise ValueError("array %s nao encontrado em %s" % (nome, CREATE))
    return re.findall(r'"([^"]*)"', achado.group(1))


def le_tint():
    """Le as cores de luz_tint() no scr_luz.gml."""
    with open(LUZ, encoding="utf-8") as arquivo:
        texto = arquivo.read()
    achado = re.search(r"function luz_tint.*?_a\s*=\s*\[(.*?)\];", texto, re.S)
    if not achado:
        raise ValueError("paleta luz_tint nao encontrada em %s" % LUZ)
    return [tuple(int(v) for v in cor) for cor in re.findall(
        r"make_color_rgb\(\s*(\d+)\s*,\s*(\d+)\s*,\s*(\d+)\s*\)",
        achado.group(1))]


def le_defs():
    with open(CREATE, encoding="utf-8") as arquivo:
        texto = arquivo.read()
    return {m[0]: tuple(int(v) for v in m[1:]) for m in re.findall(
        r"(\w):\s*\{\s*sx:\s*(\d+),\s*sy:\s*(\d+),\s*w:\s*(\d+),\s*h:\s*(\d+)",
        texto)}


def world_hash(tx, ty):
    return abs((tx * 73856093) ^ (ty * 19349663)) % 1000


def mul(cor, tint):
    return tuple(int(cor[i] * tint[i] / 255) for i in range(3))


def estado_janela(hx, hy, indice, loop):
    """Replica luz_janela_estado() para a fachada e o reflexo no chao."""
    h = int(hx * 7 + hy * 3 + loop * 5) % 12
    if indice == 0:
        return h % 3
    segundo = (h + 1) % 4
    return 3 if segundo == 3 else segundo % 3


def add_elipse(arr, cx, cy, rx, ry, cor, alpha):
    """Soma uma elipse preenchida a um buffer RGB, como bm_add."""
    if rx <= 0 or ry <= 0 or alpha <= 0:
        return
    altura, largura = arr.shape[:2]
    x0 = max(0, int(math.floor(cx - rx)))
    x1 = min(largura, int(math.ceil(cx + rx)) + 1)
    y0 = max(0, int(math.floor(cy - ry)))
    y1 = min(altura, int(math.ceil(cy + ry)) + 1)
    if x1 <= x0 or y1 <= y0:
        return
    xs = np.arange(x0, x1, dtype=np.float32)
    ys = np.arange(y0, y1, dtype=np.float32)
    mascara = (((xs[None, :] - cx) / rx) ** 2
               + ((ys[:, None] - cy) / ry) ** 2) <= 1
    arr[y0:y1, x0:x1] += mascara[:, :, None] * (
        np.asarray(cor, dtype=np.float32) * alpha)


def piscina(arr, cx, cy, raio, cor, forca):
    """Oito elipses aditivas achatadas e o nucleo de luz de luz_piscina()."""
    for i in range(1, 9):
        t = i / 8
        alpha = forca * (1 - (i - 1) / 8) / 8
        add_elipse(arr, cx, cy, raio * t, raio * 0.22 * t, cor, alpha)
    add_elipse(arr, cx, cy, raio * 0.22, raio * 0.22 * 0.22,
               cor, forca * 0.62)


def blit(img, tiles, rec, dx, dy, cor):
    """Desenha um recorte do tileset a 3x, mantendo a transparencia."""
    parte = tiles.crop(rec).convert("RGBA")
    if cor != (255, 255, 255):
        rgba = np.asarray(parte, dtype=np.uint16).copy()
        rgba[:, :, :3] = (rgba[:, :, :3] * np.asarray(cor, dtype=np.uint16)) // 255
        parte = Image.fromarray(rgba.astype(np.uint8), "RGBA")
    parte = parte.resize((parte.width * Z, parte.height * Z), Image.NEAREST)
    img.paste(parte, (int(dx * Z), int(dy * Z)), parte.getchannel("A"))


def draw_poca(draw, cx, cy):
    """Reflexo no chao molhado, com os alphas de luz_poca()."""
    draw.ellipse([cx - 8 * Z, cy - 2 * Z, cx + 8 * Z, cy + 2 * Z],
                 fill=LUZ_QUENTE + (int(255 * 0.10),))
    draw.ellipse([cx - 3 * Z, cy - 1 * Z, cx + 3 * Z, cy + 1 * Z],
                 fill=LUZ_QUENTE + (int(255 * 0.18),))


def desenha_chao(img, tiles, ground, tint, cam_x, cam_y):
    x0, y0 = max(0, cam_x // 16), max(0, cam_y // 16)
    x1 = min(79, (cam_x + VW) // 16)
    y1 = min(47, (cam_y + VH) // 16)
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
            blit(img, tiles, (i * 16, 0, i * 16 + 16, 16),
                 tx * 16 - cam_x, ty * 16 - cam_y, tint)


def desenha_luzes_chao(img, props, loop, cam_x, cam_y, tempo_ms):
    arr = np.asarray(img, dtype=np.float32).copy()
    lampadas = []
    casas = []
    for ty, linha in enumerate(props):
        for tx, kind in enumerate(linha):
            if kind == "L":
                lampadas.append((tx * 16 + 8, (ty + 1) * 16, tx * 16))
            elif kind == "H":
                casas.append((tx * 16, (ty + 1) * 16))

    for lx, ly, _ in lampadas:
        if not (lx < cam_x - 90 or lx > cam_x + VW + 90):
            flicker = 1 + math.sin(tempo_ms * 0.004 + lx * 0.7) * 0.06
            piscina(arr, (lx - cam_x) * Z, (ly - cam_y) * Z,
                    46 * Z, LUZ_QUENTE, 2.4 * flicker)
    img = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGB")
    draw = ImageDraw.Draw(img, "RGBA")

    # Os reflexos sao desenhados depois de todas as piscinas dos postes.
    for lx, ly, _ in lampadas:
        if not (lx < cam_x - 90 or lx > cam_x + VW + 90):
            for ox, oy in ((-14, 7), (12, 11)):
                draw_poca(draw, (lx + ox - cam_x) * Z, (ly + oy - cam_y) * Z)

    arr = np.asarray(img, dtype=np.float32).copy()
    for hx, hy in casas:
        if hx < cam_x - 120 or hx > cam_x + VW + 120:
            continue
        for indice in range(2):
            estado = estado_janela(hx, hy, indice, loop)
            if estado == 1:
                continue
            wx = hx + (20 if indice == 0 else 60)
            cor = (150, 196, 206) if estado == 3 else LUZ_QUENTE
            forca = 0.55 if estado == 3 else (0.8 if estado == 2 else 1.15)
            piscina(arr, (wx - cam_x) * Z, (hy + 2 - cam_y) * Z,
                    (26 + indice * 6) * Z, cor, forca)
    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGB"), lampadas


def desenha_clima(img, lampadas, cam_x, cam_y, tempo_ms):
    draw = ImageDraw.Draw(img, "RGBA")
    for i in range(len(lampadas) - 1):
        ax, ay, _ = lampadas[i]
        bx, by, _ = lampadas[i + 1]
        if ay != by or ax > cam_x + VW + 40 or bx < cam_x - 40:
            continue
        fy = (ay - 44 - cam_y) * Z
        for k in range(12):
            t0, t1 = k / 12, (k + 1) / 12
            x0 = (ax + (bx - ax) * t0 - cam_x) * Z
            x1 = (ax + (bx - ax) * t1 - cam_x) * Z
            y0 = fy + 4 * t0 * (1 - t0) * 12 * Z
            y1 = fy + 4 * t1 * (1 - t1) * 12 * Z
            draw.line([x0, y0, x1, y1], fill=(34, 38, 46, int(255 * 0.9)))

    for faixa in range(3):
        faixa_y = (250 + faixa * 130 - cam_y) * Z
        offset = (tempo_ms * 0.006 * (faixa + 1)) % 220
        for kx in range(-1, 4):
            bx = (kx * 220 + offset - 220) * Z
            if -26 * Z < faixa_y < H:
                draw.rectangle([bx, faixa_y, bx + 220 * Z,
                                faixa_y + 26 * Z],
                               fill=(150, 160, 180, int(255 * 0.045)))

    # Uma fase temporal por render; velocidade e alpha seguem scr_luz.gml.
    for r in range(42):
        velocidade = 0.10 + (r % 4) * 0.02
        rx = ((r * 173.3) + tempo_ms * 0.03 * (1 + (r % 3))) % (VW + 40) - 20
        ry = ((r * 97.7) + tempo_ms * velocidade) % (VH + 20) - 10
        sx, sy = rx * Z, ry * Z
        alpha = 0.07 + (r % 3) * 0.025
        draw.line([sx, sy, sx - Z, sy + 5 * Z],
                  fill=(190, 200, 220, int(255 * alpha)))


def desenha_props(img, tiles, props, defs, tint, cam_x, cam_y):
    for ty, linha in enumerate(props):
        for tx, kind in enumerate(linha):
            if kind == " " or kind not in defs:
                continue
            sx, sy, pw, ph = defs[kind]
            px = tx * 16 - cam_x
            py = (ty + 1) * 16 - cam_y - ph
            blit(img, tiles, (sx, sy, sx + pw, sy + ph),
                 px, py, tint)


def desenha_emissoes(img, props, cam_x, cam_y, loop, tempo_ms):
    arr = np.asarray(img, dtype=np.float32).copy()
    emissoes = []
    for ty, linha in enumerate(props):
        for tx, kind in enumerate(linha):
            if kind == "L":
                obj_x, obj_y = tx * 16, (ty + 1) * 16
                center_x, center_y = (obj_x + 8 - cam_x) * Z, (obj_y - 44 - cam_y) * Z
                flicker = 1 + math.sin(tempo_ms * 0.004 + obj_x * 0.7) * 0.06
                for i in range(6, 0, -1):
                    alpha = (0.018 + (6 - i) * 0.009) * flicker
                    raio = 14 * i / 6 * Z
                    add_elipse(arr, center_x, center_y, raio, raio, LUZ_QUENTE, alpha)
                add_elipse(arr, center_x, center_y, 2 * Z, 2 * Z,
                           LUZ_QUENTE, 0.9)
            elif kind == "H":
                hx, hy = tx * 16, (ty + 1) * 16
                for indice in range(2):
                    estado = estado_janela(hx, hy, indice, loop)
                    wx = hx + (20 if indice == 0 else 60)
                    wy = hy + (-67 if indice == 0 else -49)
                    cor = (150, 196, 206) if estado == 3 else LUZ_QUENTE
                    alpha = 0.52
                    if estado == 1:
                        alpha = 0.045
                    elif estado == 2:
                        alpha = 0.22
                    elif estado == 3:
                        alpha = (0.50 if math.sin(tempo_ms * 0.011 + hx) > 0.35
                                 else 0.28)
                    if estado != 1:
                        cx, cy = (wx - cam_x) * Z, (wy - cam_y) * Z
                        add_elipse(arr, cx, cy, 16 * Z, 15 * Z,
                                   cor, alpha * 0.035)
                        add_elipse(arr, cx, cy, 9 * Z, 8.5 * Z,
                                   cor, alpha * 0.07)
                    emissoes.append((wx, wy, estado, cor, alpha))

    img = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGB")
    draw = ImageDraw.Draw(img, "RGBA")
    for wx, wy, estado, cor, alpha in emissoes:
        x, y = (wx - cam_x) * Z, (wy - cam_y) * Z
        draw.rectangle([x - 3 * Z, y - 3 * Z, x + 3 * Z, y + 4 * Z],
                       fill=cor + (int(255 * alpha),))
        if estado != 1:
            draw.rectangle([x - 1 * Z, y - 2 * Z, x + 1 * Z, y + 2 * Z],
                           fill=cor + (int(255 * alpha * 0.55),))
    return img


def renderiza(loop, cam_x, cam_y, tint_fixo, tempo_ms):
    ground = le_mapa("ground")
    props = le_mapa("props")
    paleta = le_tint()
    indice_tint = min(max(loop, 0), len(paleta) - 1)
    tint = tint_fixo if tint_fixo else paleta[indice_tint]
    tiles = Image.open(TILES).convert("RGBA")
    img = Image.new("RGB", (W, H), (0, 0, 0))

    # 1. Chao
    desenha_chao(img, tiles, ground, tint, cam_x, cam_y)
    # 2. Sombra ambiente
    ImageDraw.Draw(img, "RGBA").rectangle(
        [0, 0, W, H], fill=(0, 0, 0, int(255 * 0.12)))
    # 3–6. Luzes, reflexos, projecoes, fios, nevoa e chuva
    img, lampadas = desenha_luzes_chao(img, props, loop, cam_x, cam_y, tempo_ms)
    desenha_clima(img, lampadas, cam_x, cam_y, tempo_ms)
    # 7. Sprites dos objetos/construcoes
    desenha_props(img, tiles, props, le_defs(), tint, cam_x, cam_y)
    # 8. Emissao luminosa final dos postes e das janelas
    img = desenha_emissoes(img, props, cam_x, cam_y, loop, tempo_ms)
    return img, tint


def metricas(img):
    rgb = np.asarray(img.convert("RGB"), dtype=np.uint8)
    luminancia = np.asarray(img.convert("L"), dtype=np.uint8)
    buckets = rgb // 32
    ids = buckets[:, :, 0] * 64 + buckets[:, :, 1] * 8 + buckets[:, :, 2]
    contagens = np.bincount(ids.ravel(), minlength=512)
    cores = []
    for indice in np.argsort(contagens)[-6:][::-1]:
        if contagens[indice] == 0:
            continue
        r, g, b = int(indice // 64), int((indice // 8) % 8), int(indice % 8)
        cores.append("#%02X%02X%02X %.1f%%" % (
            min(255, r * 32 + 16), min(255, g * 32 + 16),
            min(255, b * 32 + 16), 100 * contagens[indice] / ids.size))
    mapa = []
    for my in range(8):
        linha = []
        for mx in range(8):
            bloco = luminancia[my * H // 8:(my + 1) * H // 8,
                               mx * W // 8:(mx + 1) * W // 8]
            linha.append(int(np.median(bloco)))
        mapa.append(linha)
    return {
        "rgb": rgb,
        "luminancia": luminancia,
        "media_rgb": tuple(int(v) for v in rgb.mean(axis=(0, 1))),
        "media_luma": float(luminancia.mean()),
        "mediana_luma": float(np.median(luminancia)),
        "escuro": float((luminancia < 60).mean() * 100),
        "claro": float((luminancia > 160).mean() * 100),
        "quente": float(((rgb[:, :, 0] > rgb[:, :, 2] + 12)
                         & (rgb[:, :, 0] > 60)).mean() * 100),
        "paleta": cores,
        "mapa": mapa,
    }


def imprime_metricas(loop, tint, img, antes=None):
    m = metricas(img)
    print("  loop %d · tint %s · enquadramento %dx%d" % (loop, tint, VW, VH))
    print("  luminancia: media %.1f, mediana %.1f; escuro (<60) %.1f%%; claro (>160) %.1f%%"
          % (m["media_luma"], m["mediana_luma"], m["escuro"], m["claro"]))
    print("  media RGB: %s · pixels quentes (R>B+12): %.1f%%"
          % (m["media_rgb"], m["quente"]))
    print("  paleta dominante (RGB quantizado): %s" % ", ".join(m["paleta"]))
    print("  distribuicao espacial de luminancia 8x8:", m["mapa"])
    if antes is None:
        print("  comparacao antes/depois: sem imagem anterior compativel.")
        return
    old = metricas(antes)
    diff = np.abs(m["rgb"].astype(np.int16) - old["rgb"].astype(np.int16))
    mudados = np.any(diff != 0, axis=2)
    delta_luma = m["luminancia"].astype(np.int16) - old["luminancia"].astype(np.int16)
    print("  antes/depois: MAE RGB %.2f; pixels alterados %.1f%%; delta luma medio %+.2f"
          % (float(diff.mean()), float(mudados.mean() * 100), float(delta_luma.mean())))
    print("    mediana luma %.1f -> %.1f; escuro %.1f%% -> %.1f%%"
          % (old["mediana_luma"], m["mediana_luma"], old["escuro"], m["escuro"]))


def compara_anterior(pasta, loop, tamanho):
    if not pasta:
        return None
    candidatos = [os.path.join(pasta, "mundo_l%d.png" % loop),
                  os.path.join(pasta, "antes_mundo_l%d.png" % loop)]
    caminho = next((p for p in candidatos if os.path.isfile(p)), None)
    if caminho is None:
        return None
    antes = Image.open(caminho).convert("RGB")
    if antes.size != tamanho:
        print("  comparacao antes/depois indisponivel: tamanho anterior %s != %s"
              % (antes.size, tamanho))
        return None
    return antes


def imprime_diferencas_gml():
    print("  fidelidade GML / diferencas renderer antigo -> regra atual:")
    print("    iluminacao: disco radial -> 8 elipses rx=R*i/8, ry=0.22*rx + nucleo rx=0.22R, ry=0.0484R")
    print("    composicao: sombra > postes > reflexos > janelas no chao > fios/nevoa/chuva > props > emissoes")
    print("    chuva: 70 estaticas -> 42; velocidade, alpha e fase temporal seguem scr_luz.gml")
    print("    janelas: estado por posicao/loop, reflexo de chao, vidro, halo e luz fria de TV seguem GML")


def argumentos():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("loop", nargs="?", type=int, default=0,
                        help="loop 0..3 (padrao: 0)")
    parser.add_argument("cam_x", nargs="?", type=int, default=179,
                        help="canto esquerdo da camera em pixels do mundo")
    parser.add_argument("cam_y", nargs="?", type=int, default=150,
                        help="canto superior da camera em pixels do mundo")
    parser.add_argument("tint", nargs="?",
                        help="override opcional de tint, por exemplo 150,120,84")
    parser.add_argument("--todos-loops", action="store_true",
                        help="gera os quatro loops com camera e fase temporal comuns")
    parser.add_argument("--tempo-ms", type=float, default=None,
                        help="fase de current_time em ms; por padrao varia a cada execucao")
    parser.add_argument("--antes-dir",
                        help="pasta com mundo_lN.png ou antes_mundo_lN.png para comparar")
    return parser.parse_args()


def main():
    args = argumentos()
    tint_fixo = (tuple(int(v) for v in args.tint.split(","))
                 if args.tint else None)
    loops = range(4) if args.todos_loops else (args.loop,)
    tempo_ms = args.tempo_ms if args.tempo_ms is not None else time.monotonic() * 1000
    imprime_diferencas_gml()
    for loop in loops:
        img, tint = renderiza(loop, args.cam_x, args.cam_y, tint_fixo, tempo_ms)
        out = os.path.join(RAIZ, "arte", "gerador", "previews_mundo",
                           "mundo_l%d.png" % loop)
        os.makedirs(os.path.dirname(out), exist_ok=True)
        antes = compara_anterior(args.antes_dir, loop, img.size)
        img.save(out)
        print("salvo:", os.path.relpath(out, RAIZ))
        imprime_metricas(loop, tint, img, antes)


if __name__ == "__main__":
    main()
