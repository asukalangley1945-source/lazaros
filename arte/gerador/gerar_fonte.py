#!/usr/bin/env python3
"""Gera as fontes do jogo (fonts/fnt_jogo e fonts/fnt_jogo_peq).

O GameMaker precisa de um recurso GMFont com um atlas de glifos (PNG) mais um
.yy descrevendo cada glifo (x, y, w, h, shift, offset).  Sem isso o jogo usa a
fonte padrao, que so tem os caracteres 32-127 (ASCII) e por isso corta
"a~", "c,", "e'", "o'" etc.

Layout do atlas: grade de celulas, todas com a mesma baseline (BASELINE
pixels do topo da celula).  O .yy guarda, para cada caractere, o recorte do
glifo dentro da celula; o GameMaker desenha o recorte em cursor + offset e
avanca shift.

Uso:  python3 arte/gerador/gerar_fonte.py
"""
import json
import math
import os
import sys

from PIL import Image, ImageDraw, ImageFont

RAIZ = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
PROJ = os.path.join(RAIZ, "detetive", "detetive")
TTF = os.path.join(RAIZ, "arte", "fontes", "Silkscreen-Regular.ttf")

# A GUI do jogo tem 1278x720; o mundo e a tela de teoria sao desenhados em
# coordenadas de room (426x240), entao pedem uma versao menor.
FONTES = [
    {"nome": "fnt_jogo", "size": 16.0},
    {"nome": "fnt_jogo_peq", "size": 10.0},
]

CELL_W = 24
COLS = 21
ATLAS_W = 512
ATLAS_H = 512

# 32-255 cobre ASCII + Latin-1 (acentos, cedilha, ordinais); 8212 = travessao,
# 8220/8221 = aspas curvas usadas nas falas do jogo.
EXTRAS = [8212, 8220, 8221]
RANGES = [
    {"lower": 32, "upper": 255},
    {"lower": 8212, "upper": 8212},
    {"lower": 8220, "upper": 8221},
]


def caracteres():
    return list(range(32, 256)) + EXTRAS


def medir(font, codigos):
    """Renderiza uma vez para descobrir a baseline e o lado esquerdo minimo."""
    ascent, descent = font.getmetrics()
    min_off = 0
    max_r = 0
    for code in codigos:
        ch = chr(code)
        img = Image.new("L", (120, 120), 0)
        ImageDraw.Draw(img).text((60, 60), ch, font=font, fill=255, anchor="ls")
        bb = img.getbbox()
        if bb is None:
            continue
        min_off = min(min_off, bb[0] - 60)
        max_r = max(max_r, bb[2] - 60)
    return ascent, descent, min_off, max_r


def gerar(cfg):
    nome = cfg["nome"]
    size = cfg["size"]
    font = ImageFont.truetype(TTF, int(size))
    codigos = caracteres()
    ascent, descent, min_off, max_r = medir(font, codigos)

    baseline = ascent + 1
    cell_h = ascent + descent + 2
    cursor_x = max(4, -min_off + 1)
    if cursor_x + max_r > CELL_W:
        sys.exit(f"{nome}: celula estreita demais ({cursor_x}+{max_r} > {CELL_W})")

    atlas = Image.new("RGBA", (ATLAS_W, ATLAS_H), (0, 0, 0, 0))
    glyphs = {}
    so_advance = []
    for i, code in enumerate(codigos):
        ch = chr(code)
        col = i % COLS
        row = i // COLS
        cx = col * CELL_W + cursor_x
        cy = row * cell_h
        if cy + cell_h > ATLAS_H:
            sys.exit("atlas pequeno demais: aumente ATLAS_H")

        img = Image.new("L", (120, 120), 0)
        ImageDraw.Draw(img).text((60, 60), ch, font=font, fill=255, anchor="ls")
        # pixel solido (fonte de pixel art nao pode ter borda cinza)
        img = img.point(lambda p: 255 if p > 127 else 0)
        bb = img.getbbox()
        if bb is None:
            # espaco e nbsp: sem pixels, mas o GameMaker precisa do advance
            so_advance.append(code)
            glyphs[str(code)] = {
                "character": code, "h": cell_h, "offset": 0,
                "shift": int(math.ceil(font.getlength(ch) - 1e-6)),
                "w": 1, "x": int(cx), "y": int(cy),
            }
            continue
        l, t, r, b = bb
        off = l - 60
        # O atlas tem que ser branco com alpha: o GameMaker multiplica o RGB
        # pela cor do texto. Se o fundo do recorte ficar preto opaco, cada
        # letra ganha um retangulo preto atras (e texto escuro some).
        crop = img.crop((l, t, r, b))
        rgba = Image.new("RGBA", crop.size, (255, 255, 255, 0))
        rgba.putalpha(crop)
        atlas.alpha_composite(rgba, (cx + off, cy + baseline + (t - 60)))
        glyphs[str(code)] = {
            "character": code,
            "h": cell_h,
            "offset": int(off),
            "shift": int(math.ceil(font.getlength(ch) - 1e-6)),
            "w": int(r - l),
            "x": int(cx + off),
            "y": int(cy),
        }

    outdir = os.path.join(PROJ, "fonts", nome)
    os.makedirs(outdir, exist_ok=True)
    png = os.path.join(outdir, nome + ".png")
    atlas.save(png)

    yy = {
        "$GMFont": "",
        "%Name": nome,
        "AntiAlias": 0,
        "applyKerning": 0,
        "ascender": baseline,
        "ascenderOffset": 0,
        "bold": False,
        "canGenerateBitmap": True,
        "charset": 0,
        "first": 0,
        "fontName": "Silkscreen",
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
        "ranges": RANGES,
        "regenerateBitmap": False,
        "resourceType": "GMFont",
        "resourceVersion": "2.0",
        "sampleText": (
            "abcdef ABCDEF\n0123456789 .,<>\"'&!?\n"
            "the quick brown fox jumps over the lazy dog\n"
            "THE QUICK BROWN FOX JUMPS OVER THE LAZY DOG\n"
            "Amanha, detetive: pao, ceu, coracao, porta, relogio.\n"
            "Default character: \u25af (9647)"
        ),
        "sdfSpread": 8,
        "size": size,
        "styleName": "Regular",
        "textureGroupId": {"name": "Default", "path": "texturegroups/Default"},
        "TTFName": "",
        "usesSDF": False,
    }
    caminho_yy = os.path.join(outdir, nome + ".yy")
    with open(caminho_yy, "w", encoding="utf-8") as f:
        json.dump(yy, f, ensure_ascii=False, indent=2)
        f.write("\n")

    print(f"{nome}: size={size} cell={CELL_W}x{cell_h} baseline={baseline} "
          f"glifos={len(glyphs)} so_advance={[chr(c) for c in so_advance]}")
    print("   atlas:", png, atlas.size)
    print("   yy   :", caminho_yy)


def main():
    if not os.path.exists(TTF):
        sys.exit("TTF nao encontrado: " + TTF)
    for cfg in FONTES:
        gerar(cfg)
    return 0


if __name__ == "__main__":
    sys.exit(main())
