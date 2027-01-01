#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Validacao estatica do projeto (sem IDE GameMaker).

O sandbox nao tem a IDE, entao este script faz o que da para conferir a seco:
  1. balanceamento de chaves/parênteses/colchetes em todos os .gml;
  2. surface_set_target / surface_reset_target balanceados por funcao;
  3. arquivos de evento ORFAOS (o .gml existe, mas o objeto nao registra o evento
     no .yy -- o GameMaker simplesmente nao executa esse arquivo);
  4. .yyp: entradas de "resources" validas (no array, sem duplicatas, com arquivo).

Uso:  python3 arte/gerador/validar.py
Saida: lista de problemas; sai com codigo 1 se houver algum.
"""
import json
import os
import re
import sys

RAIZ = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
PROJ = os.path.join(RAIZ, "detetive", "detetive")

# eventos que o GameMaker registra num .yy de objeto
EVENTOS = {
    (0, 0): "Create",
    (3, 0): "Step",
    (8, 0): "Draw",
    (8, 64): "Draw_GUI",
}

problemas = []


def rel(p):
    return os.path.relpath(p, PROJ).replace(os.sep, "/")


def gmls():
    for raiz, _, files in os.walk(PROJ):
        for f in files:
            if f.endswith(".gml"):
                yield os.path.join(raiz, f)


def limpa(codigo):
    """Tira comentarios e strings: o texto delas nao e codigo e ja enganou a
    contagem (ex.: um ')' dentro de uma fala, ou um surface_set_target citado
    num comentario)."""
    s = re.sub(r"//[^\n]*", "", codigo)
    s = re.sub(r"/\*.*?\*/", "", s, flags=re.S)
    s = re.sub(r'"(?:\\.|[^"\\])*"', '""', s)
    s = re.sub(r"'(?:\\.|[^'\\])*'", "''", s)
    return s


def confere_balanceamento(caminho, texto):
    s = limpa(texto)
    pilha = {"{": 0, "(": 0, "[": 0}
    par = {"}": "{", ")": "(", "]": "["}
    for ch in s:
        if ch in pilha:
            pilha[ch] += 1
        elif ch in par:
            pilha[par[ch]] -= 1
    if any(pilha.values()):
        problemas.append("%s: balanceamento %s" % (rel(caminho), pilha))


def confere_superficies(caminho, texto):
    """surface_set_target e surface_reset_target precisam se balancear por funcao
    (empilhar sem desempilhar no mesmo frame e o que causa 'Unbalanced surface
    stack' em runtime)."""
    for bloco in re.split(r"(?=^function )", texto, flags=re.M):
        nome = re.match(r"function\s+([A-Za-z_]\w*)", bloco)
        nome = nome.group(1) if nome else os.path.basename(caminho)
        limpo = limpa(bloco)
        so = len(re.findall(r"surface_set_target\s*\(", limpo))
        sr = len(re.findall(r"surface_reset_target\s*\(", limpo))
        if so != sr:
            problemas.append("%s :: %s: surface_set_target=%d reset=%d"
                             % (rel(caminho), nome, so, sr))


def confere_orfaos(obj, yy, pasta):
    """O .gml do evento existe, mas o .yy nao registra o evento: o arquivo e morto."""
    texto = open(yy, encoding="utf-8").read()
    registrados = set()
    for en, et in re.findall(r'"eventNum":(\d+),"eventType":(\d+)', texto):
        registrados.add(EVENTOS.get((int(et), int(en)), "%s/%s" % (et, en)))
    for f in os.listdir(pasta):
        m = re.match(r"(\w+?)(?:_(\d+))?\.gml$", f)
        if not m:
            continue
        base, num = m.group(1), m.group(2)
        if base == "Create":
            ev = "Create"
        elif base == "Step":
            ev = "Step"
        elif base == "Draw":
            ev = "Draw_GUI" if num == "64" else "Draw"
        else:
            continue
        if ev not in registrados:
            problemas.append("objeto %s: %s e ORFAO (o .yy nao registra %s)"
                             % (obj, f, ev))


def confere_yyp():
    yyp = os.path.join(PROJ, "detetive.yyp")
    texto = open(yyp, encoding="utf-8").read()
    if '"resources":[' not in texto:
        problemas.append("detetive.yyp: sem o array resources")
        return
    i = texto.index('"resources":[')
    j = texto.index('"resourceType":"GMProject",')
    bloco = texto[i:j]
    k = bloco.rindex("  ],")
    dentro = bloco[:k]
    recs = re.findall(r'\{"id":\{"name":"([^"]+)","path":"([^"]+)",?\}', dentro)
    nomes = [n for n, _ in recs]
    dup = sorted({n for n in nomes if nomes.count(n) > 1})
    if dup:
        problemas.append("detetive.yyp: recursos duplicados: %s" % dup)
    for nome, path in recs:
        if not os.path.exists(os.path.join(PROJ, path)):
            problemas.append("detetive.yyp: %s -> %s (arquivo inexistente)" % (nome, path))
    fora = re.findall(r'"id":\{"name":"([^"]+)"', bloco[k:])
    if fora:
        problemas.append("detetive.yyp: entradas FORA do array resources: %s" % fora)
    # O GameMaker carrega o .yyp como JSON (com vírgulas finais toleradas). Um
    # JSON quebrado deixa o projeto sem abrir: foi o caso do PR #39 (linha 180).
    try:
        json.loads(re.sub(r",(\s*[}\]])", r"\1", texto))
    except ValueError as e:
        problemas.append("detetive.yyp: JSON inválido (%s)" % e)
    print("  recursos no .yyp: %d (sons: %d)"
          % (len(recs), len([n for n in nomes if n.startswith("snd_")])))


def confere_fundo_casa():
    # Cada cômodo novo precisa de base (parede e chão) no despacho casa_base_propria.
    # Sem ela o fundo sai preto (o quarto ficou assim quando o caso foi perdido).
    caminho = os.path.join(PROJ, "scripts", "scr_casa", "scr_casa.gml")
    texto = open(caminho, encoding="utf-8").read()
    m = re.search(r"function casa_base_propria\(\) \{(.*?)\n\}", texto, re.S)
    if not m:
        problemas.append("scr_casa.gml: casa_base_propria nao encontrada")
        return
    corpo = m.group(1)
    for cena, base in [("quarto", "casa_quarto_base"), ("banheiro", "casa_banheiro_base"),
                       ("cozinha", "casa_cozinha_base"), ("sala", "casa_sala_base")]:
        if ('"%s"' % cena) not in corpo or (base + "(") not in corpo:
            problemas.append("scr_casa.gml: cômodo '%s' sem base no casa_base_propria (fundo preto)" % cena)
    if "casa_base_propria();" not in texto:
        problemas.append("scr_casa.gml: casa_draw nao chama casa_base_propria")


def main():
    print("validando", rel(PROJ))
    for caminho in gmls():
        texto = open(caminho, encoding="utf-8").read()
        confere_balanceamento(caminho, texto)
        confere_superficies(caminho, texto)
    print("  .gml conferidos:", sum(1 for _ in gmls()))
    confere_fundo_casa()

    objs = os.path.join(PROJ, "objects")
    for obj in sorted(os.listdir(objs)):
        yy = os.path.join(objs, obj, obj + ".yy")
        if os.path.exists(yy):
            confere_orfaos(obj, yy, os.path.join(objs, obj))
    print("  objetos conferidos:", len(os.listdir(objs)))

    confere_yyp()

    if problemas:
        print("\nPROBLEMAS (%d):" % len(problemas))
        for p in problemas:
            print("  -", p)
        return 1
    print("\nOK: nenhum problema encontrado.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
