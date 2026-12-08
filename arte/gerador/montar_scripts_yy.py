#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Registra no detetive.yyp os scripts de scripts/<nome>/<nome>.yy que faltarem.

O GameMaker monta o projeto pelo .yyp: um script criado na pasta mas nao
registrado la nao existe para o jogo. Este script faz o registro, sem duplicar.

Uso:  python3 arte/gerador/montar_scripts_yy.py
"""
import json
import os
import re

RAIZ = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
PROJ = os.path.join(RAIZ, "detetive", "detetive")
YYP = os.path.join(PROJ, "detetive.yyp")


def yy_do_script(nome):
    return {
        "$GMScript": "v1",
        "%Name": nome,
        "isCompatibility": False,
        "isDnD": False,
        "name": nome,
        "parent": {"name": "detetive", "path": "detetive.yyp"},
        "resourceType": "GMScript",
        "resourceVersion": "2.0",
    }


def gravar_yy(caminho, dados):
    with open(caminho, "w", encoding="utf-8") as f:
        json.dump(dados, f, ensure_ascii=False, indent=2)
        f.write("\n")


def main():
    with open(YYP, "r", encoding="utf-8") as f:
        txt = f.read()

    nomes = []
    base = os.path.join(PROJ, "scripts")
    for pasta in sorted(os.listdir(base)):
        gml = os.path.join(base, pasta, pasta + ".gml")
        if not os.path.exists(gml):
            continue
        caminho = os.path.join(base, pasta, pasta + ".yy")
        if not os.path.exists(caminho):
            # cria o .yy no molde do projeto (o do scr_dialog)
            gravar_yy(caminho, yy_do_script(pasta))
            print("criado %s" % os.path.relpath(caminho, PROJ).replace(os.sep, "/"))
        nomes.append(pasta)

    novas = []
    for nome in nomes:
        if '"name":"%s"' % nome in txt:
            continue
        rel = "scripts/%s/%s.yy" % (nome, nome)
        novas.append('    {"id":{"name":"%s","path":"%s",},},\n' % (nome, rel))

    if novas:
        alvo = '  "resourceType":"GMProject",'
        i = txt.index(alvo)
        # O array "resources" fecha na ultima linha "  ],\n" antes de
        # "resourceType". A entrada nova entra DEPOIS do ultimo item e ANTES
        # do colchete -- inserir depois do "  ],\n" deixava o recurso fora do
        # array (o GameMaker nao enxergava o script).
        j = txt.rindex("  ],\n", 0, i)
        txt = txt[:j] + "".join(novas) + txt[j:]

    with open(YYP, "w", encoding="utf-8") as f:
        f.write(txt)

    registrados = re.findall(r'"id":\{"name":"(scr_\w+)"', txt)
    print("scripts no .yyp: %d -> %s" % (len(registrados), ", ".join(sorted(registrados))))
    print("entradas novas: %d" % len(novas))


if __name__ == "__main__":
    main()
