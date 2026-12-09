#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Auditoria de paleta de um script GML: cores, temperatura e legibilidade.

Extrai todos os make_color_rgb(...) do arquivo e mede:
  - quantas cores e quantas distintas;
  - média RGB e temperatura (R-B): negativo = frio, positivo = quente;
  - % quentes (R > B+12), % frias (B > R+12), % neutras;
  - % "verde-sálvia" (G > R e G > B) — a paleta que a Noite Âmbar substituiu;
  - maior e menor luminância (contraste da paleta).

Uso: python3 arte/gerador/medir_paleta.py [arquivo.gml]
"""
import os
import re
import sys

RAIZ = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
PADRAO = os.path.join(RAIZ, "detetive", "detetive", "scripts", "scr_interior", "scr_interior.gml")


def cores_de(texto):
    return [tuple(int(v) for v in c) for c in re.findall(
        r"make_color_rgb\(\s*(\d+)\s*,\s*(\d+)\s*,\s*(\d+)\s*\)", texto)]


def medir(cor):
    r, g, b = cor
    lum = 0.299 * r + 0.587 * g + 0.114 * b
    return lum


def main():
    caminho = sys.argv[1] if len(sys.argv) > 1 else PADRAO
    if not os.path.isabs(caminho) and not os.path.exists(caminho):
        caminho = os.path.join(RAIZ, caminho)
    texto = open(caminho, encoding="utf-8").read()
    cores = cores_de(texto)
    if not cores:
        print("nenhuma make_color_rgb em", caminho)
        return 1

    n = len(cores)
    dist = sorted(set(cores))
    medio = tuple(sum(c[i] for c in cores) / n for i in range(3))
    quente = 100 * sum(1 for c in cores if c[0] > c[2] + 12) / n
    fria = 100 * sum(1 for c in cores if c[2] > c[0] + 12) / n
    verde = 100 * sum(1 for c in cores if c[1] > c[0] and c[1] > c[2]) / n
    lums = [medir(c) for c in cores]

    print("arquivo:", os.path.relpath(caminho, RAIZ))
    print("  cores: %d (%d distintas)" % (n, len(dist)))
    print("  media RGB: (%.0f, %.0f, %.0f)   temperatura R-B: %+.0f"
          % (medio[0], medio[1], medio[2], medio[0] - medio[2]))
    print("  quentes %.0f%%   frias %.0f%%   neutras %.0f%%"
          % (quente, fria, 100 - quente - fria))
    print("  verde-salvia (G>R e G>B): %.0f%%" % verde)
    print("  luminancia da paleta: min %.0f  mediana %.0f  max %.0f"
          % (min(lums), sorted(lums)[len(lums) // 2], max(lums)))
    return 0


if __name__ == "__main__":
    sys.exit(main())
