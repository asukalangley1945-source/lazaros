#!/usr/bin/env python3
"""Gera as fontes do jogo (fonts/fnt_jogo, fnt_jogo_peq, fnt_menu, fnt_titulo).

O GameMaker precisa de um recurso GMFont com um atlas de glifos (PNG) mais um
.yy descrevendo cada glifo (x, y, w, h, shift, offset).  Sem isso o jogo usa a
fonte padrao, que so tem os caracteres 32-127 (ASCII) e por isso corta
"a~", "c,", "e'", "o'" etc.

Layout do atlas: grade de celulas, todas com a mesma baseline (BASELINE
pixels do topo da celula).  O .yy guarda, para cada caractere, o recorte do
glifo dentro da celula; o GameMaker desenha o recorte em cursor + offset e
avanca shift.

Uso:
  python3 arte/gerador/gerar_fonte.py            # so as fontes que faltam
  python3 arte/gerador/gerar_fonte.py --todas    # regera todas (sobescreve)
"""
import json
import math
import os
import sys

from PIL import Image, ImageDraw, ImageFont

RAIZ = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
PROJ = os.path.join(RAIZ, "detetive", "detetive")
TTF = os.path.join(RAIZ, "arte", "fontes", "Silkscreen-Regular.ttf")
DEJAVU_SERIF = "/usr/share/fonts/truetype/dejavu/DejaVuSerif.ttf"
DEJAVU_SERIF_BOLD = "/usr/share/fonts/truetype/dejavu/DejaVuSerif-Bold.ttf"

ATLAS_W = 1024
ATLAS_MAX_H = 2048

# 32-255 cobre ASCII + Latin-1 (acentos, cedilha, ordinais); 8212 = travessao,
# 8220/8221 = aspas curvas usadas nas falas do jogo.
EXTRAS = [8212, 8220, 8221]
LATIN1 = [{"lower": 32, "upper": 255}, {"lower": 8212, "upper": 8212},
          {"lower": 8220, "upper": 8221}]
# O titulo so precisa de caixa alta, numeros e pontuacao simples.
TITULO = [{"lower": 32, "upper": 126}]

FONTES = [
    # as duas fontes originais (pixel art) — nao regerar sem --todas
    {"nome": "fnt_jogo", "size": 16.0, "ttf": TTF, "font_name": "Silkscreen",
     "cell_w": 24, "ranges": LATIN1, "limiar": 127, "anti_alias": 0},
    {"nome": "fnt_jogo_peq", "size": 10.0, "ttf": TTF, "font_name": "Silkscreen",
     "cell_w": 24, "ranges": LATIN1, "limiar": 127, "anti_alias": 0},
    # serifada da capa (a proposta do menu "Noite Ambar")
    {"nome": "fnt_menu", "size": 22.0, "ttf": DEJAVU_SERIF, "font_name": "DejaVu Serif",
     "ranges": LATIN1, "limiar": None, "anti_alias": 1},
    {"nome": "fnt_titulo", "size": 80.0, "ttf": DEJAVU_SERIF_BOLD, "font_name": "DejaVu Serif",
     "ranges": TITULO, "limiar": None, "anti_alias": 1},
]


def caracteres(ranges):
    codigos = []
    for r in ranges:
        codigos.extend(range(r["lower"], r["upper"] + 1))
    # espaco e nbsp sempre presentes, mesmo que um range cubra
    for c in (32, 160):
        if c not in codigos:
            codigos.append(c)
    return sorted(set(codigos))


def medir(font, codigos):
    """Renderiza uma vez para descobrir a baseline e a largura maxima."""
    ascent, descent = font.getmetrics()
    max_larg = 0
    min_off = 0
    for code in codigos:
        ch = chr(code)
        bb = font.getbbox(ch)
        if bb is None:
            continue
        min_off = min(min_off, bb[0])
        max_larg = max(max_larg, bb[2] - bb[0])
    return ascent, descent, min_off, max_larg


def gerar(cfg, forcar=False):
    nome = cfg["nome"]
    size = cfg["size"]
    outdir = os.path.join(PROJ, "fonts", nome)
    caminho_yy = os.path.join(outdir, nome + ".yy")
    if os.path.exists(caminho_yy) and not forcar:
        print(f"{nome}: ja existe (use --todas para regerar)")
        return
    if not os.path.exists(cfg["ttf"]):
        sys.exit(f"{nome}: TTF nao encontrado: {cfg['ttf']}")

    font = ImageFont.truetype(cfg["ttf"], int(size))
    codigos = caracteres(cfg["ranges"])
    ascent, descent, min_off, max_larg = medir(font, codigos)

    baseline = ascent + 1
    cell_h = ascent + descent + 2
    cursor_x = max(4, -min_off + 1)
    cell_w = cfg.get("cell_w") or (max_larg + cursor_x + 6)
    if cursor_x + max_larg > cell_w:
        cell_w = cursor_x + max_larg + 2

    colunas = max(1, ATLAS_W // cell_w)
    linhas = math.ceil(len(codigos) / colunas)
    atlas_h = linhas * cell_h
    if atlas_h > ATLAS_MAX_H:
        sys.exit(f"{nome}: atlas alto demais ({atlas_h} > {ATLAS_MAX_H}); "
                 f"reduza o tamanho ou o charset")

    atlas = Image.new("RGBA", (ATLAS_W, atlas_h), (0, 0, 0, 0))
    glyphs = {}
    so_advance = []
    for i, code in enumerate(codigos):
        ch = chr(code)
        col = i % colunas
        row = i // colunas
        cx = col * cell_w + cursor_x
        cy = row * cell_h

        img = Image.new("L", (cell_w * 3, cell_h * 3), 0)
        ImageDraw.Draw(img).text((cell_w * 1.5, cell_h * 1.5), ch, font=font,
                                 fill=255, anchor="ls")
        if cfg.get("limiar") is not None:
            # pixel art: pixel solido, sem borda cinza
            img = img.point(lambda p: 255 if p > cfg["limiar"] else 0)
        bb = img.getbbox()
        if bb is None:
            so_advance.append(code)
            glyphs[str(code)] = {
                "character": code, "h": cell_h, "offset": 0,
                "shift": int(math.ceil(font.getlength(ch) - 1e-6)),
                "w": 1, "x": int(cx), "y": int(cy),
            }
            continue
        l, t, r, b = bb
        off = l - cell_w * 1.5
        crop = img.crop((l, t, r, b))
        rgba = Image.new("RGBA", crop.size, (255, 255, 255, 0))
        rgba.putalpha(crop)
        atlas.alpha_composite(rgba, (int(cx + off), int(cy + baseline + (t - cell_h * 1.5))))
        glyphs[str(code)] = {
            "character": code,
            "h": cell_h,
            "offset": int(off),
            "shift": int(math.ceil(font.getlength(ch) - 1e-6)),
            "w": int(r - l),
            "x": int(cx + off),
            "y": int(cy),
        }

    os.makedirs(outdir, exist_ok=True)
    png = os.path.join(outdir, nome + ".png")
    atlas.save(png)

    yy = {
        "$GMFont": "",
        "%Name": nome,
        "AntiAlias": cfg.get("anti_alias", 0),
        "applyKerning": 0,
        "ascender": baseline,
        "ascenderOffset": 0,
        "bold": "Bold" in cfg.get("font_name", "") or cfg.get("bold", False),
        "canGenerateBitmap": True,
        "charset": 0,
        "first": 0,
        "fontName": cfg.get("font_name", "DejaVu Serif"),
        "glyphOperations": 0,
        "glyphs": glyphs,
        "hinting": 0,
        "includeTTF": False,
        "interpreter": 0,
        "italic": False,
        "kerningPairs": [],
        "last": 0,
        "lineHeight": cell_h,
        "maintainGms1Font": False,
        "name": nome,
        "parent": {"name": "Fonts", "path": "folders/Fonts.yy"},
        "pointRounding": 0,
        "ranges": cfg["ranges"],
        "regenerateBitmap": False,
        "resourceType": "GMFont",
        "resourceVersion": "2.0",
        "sampleText": (
            "abcdef ABCDEF\n0123456789 .,<>\"'&!?\n"
            "the quick brown fox jumps over the lazy dog\n"
            "THE QUICK BROWN FOX JUMPS OVER THE LAZY DOG\n"
            "Amanha, detetive: pao, ceu, coracao, porta, relogio.\n"
            "Default character: ▯ (9647)"
        ),
        "sdfSpread": 8,
        "size": size,
        "styleName": "Regular",
        "textureGroupId": {"name": "Default", "path": "texturegroups/Default"},
        "TTFName": "",
        "usesSDF": False,
    }
    with open(caminho_yy, "w", encoding="utf-8") as f:
        json.dump(yy, f, ensure_ascii=False, indent=2)
        f.write("\n")

    print(f"{nome}: size={size} cell={cell_w}x{cell_h} baseline={baseline} "
          f"glifos={len(glyphs)} so_advance={[chr(c) for c in so_advance]}")
    print("   atlas:", png, atlas.size)
    print("   yy   :", caminho_yy)


def main():
    forcar = "--todas" in sys.argv
    for cfg in FONTES:
        gerar(cfg, forcar)
    return 0


if __name__ == "__main__":
    sys.exit(main())
