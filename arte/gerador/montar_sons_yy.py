#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Monta os recursos de som do GameMaker a partir de detetive/detetive/sounds/.

O GameMaker nao importa uma pasta inteira de uma vez, entao este script faz o
trabalho de "importar": para cada snd_<nome>.wav/.mp3 cria
    sounds/snd_<nome>/snd_<nome>.<ext>
    sounds/snd_<nome>/snd_<nome>.yy     (recurso GMSound, formato v2)
e registra tudo no detetive.yyp (pasta Folders/Sounds.yy + entradas em Resources).

Formato conferido num projeto GameMaker 2026 real (recurso "$GMSound":"v2").

Uso:  python3 arte/gerador/montar_sons_yy.py
"""
import json
import os
import re
import shutil
import wave

RAIZ = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
PROJ = os.path.join(RAIZ, "detetive", "detetive")
SOM_DIR = os.path.join(PROJ, "sounds")
YYP = os.path.join(PROJ, "detetive.yyp")
PASTAS = os.path.join(PROJ, "folders")
NOME_PASTA_SONS = "Sounds"


def info_wav(caminho):
    with wave.open(caminho, "rb") as w:
        n = w.getnframes()
        sr = w.getframerate()
        ch = w.getnchannels()
        sw = w.getsampwidth()
    return {
        "duration": round(n / float(sr), 4) if sr else 0.0,
        "sampleRate": sr,
        "channelFormat": 0 if ch == 1 else 1,
        "bitDepth": 1 if sw == 2 else 0,
    }


def yy_do_som(nome, ext, info):
    return {
        "$GMSound": "v2",
        "%Name": nome,
        "audioGroupId": {
            "name": "audiogroup_default",
            "path": "audiogroups/audiogroup_default",
        },
        "bitDepth": info["bitDepth"],
        "channelFormat": info["channelFormat"],
        "compression": 0,
        "compressionQuality": 4,
        "conversionMode": 0,
        "duration": info["duration"],
        "exportDir": "",
        "name": nome,
        "parent": {
            "name": NOME_PASTA_SONS,
            "path": "folders/Sounds.yy",
        },
        "preload": True,
        "resourceType": "GMSound",
        "resourceVersion": "2.0",
        "sampleRate": info["sampleRate"],
        "soundFile": nome + "." + ext,
        "volume": 1.0,
    }


def gravar_yy(caminho, dados):
    with open(caminho, "w", encoding="utf-8") as f:
        json.dump(dados, f, ensure_ascii=False, indent=2)
        f.write("\n")


def garante_pasta_sons():
    caminho = os.path.join(PASTAS, "Sounds.yy")
    if not os.path.exists(caminho):
        with open(caminho, "w", encoding="utf-8") as f:
            f.write('{"$GMFolder":"","%Name":"Sounds","folderPath":"folders/Sounds.yy",'
                    '"name":"Sounds","resourceType":"GMFolder","resourceVersion":"2.0",}')
        print("criado folders/Sounds.yy")


def atualiza_yyp(novos):
    """novos: lista de (nome, path relativo do .yy). Insere sem duplicar."""
    with open(YYP, "r", encoding="utf-8") as f:
        txt = f.read()

    # 1) a pasta "Sounds" no .yyp
    if '"folderPath":"folders/Sounds.yy"' not in txt:
        trecho = '    {"$GMFolder":"","%Name":"Sounds","folderPath":"folders/Sounds.yy",' \
                 '"name":"Sounds","resourceType":"GMFolder","resourceVersion":"2.0",},\n'
        alvo = '  "Folders":[\n'
        i = txt.index(alvo) + len(alvo)
        txt = txt[:i] + trecho + txt[i:]
        print("registrada a pasta Sounds no .yyp")

    # 2) as entradas em Resources
    linhas = []
    for nome, path in novos:
        if '"name":"%s"' % nome in txt:
            continue
        linhas.append('    {"id":{"name":"%s","path":"%s",},},\n' % (nome, path))
    if linhas:
        alvo = '  "resourceType":"GMProject",'
        i = txt.index(alvo)
        # O array "resources" fecha na ultima linha "  ],\n" antes de
        # "resourceType". A entrada nova entra DEPOIS do ultimo item e ANTES
        # do colchete -- inserir depois do "  ],\n" deixava o recurso fora do
        # array (o GameMaker nao enxergava o som). Mesmo molde do
        # montar_scripts_yy.py.
        j = txt.rindex("  ],\n", 0, i)
        txt = txt[:j] + "".join(linhas) + txt[j:]

    with open(YYP, "w", encoding="utf-8") as f:
        f.write(txt)
    return len(linhas)


def main():
    if not os.path.isdir(SOM_DIR):
        print("pasta sounds/ não existe")
        return
    garante_pasta_sons()

    arquivos = sorted(x for x in os.listdir(SOM_DIR)
                      if x.startswith("snd_") and x.lower().endswith((".wav", ".mp3")))
    novos = []
    for arq in arquivos:
        nome, ext = os.path.splitext(arq)
        ext = ext.lstrip(".").lower()
        destino_dir = os.path.join(SOM_DIR, nome)
        os.makedirs(destino_dir, exist_ok=True)
        origem = os.path.join(SOM_DIR, arq)
        destino = os.path.join(destino_dir, nome + "." + ext)
        if os.path.abspath(origem) != os.path.abspath(destino):
            if os.path.exists(destino):
                os.remove(destino)
            shutil.move(origem, destino)

        if ext == "wav":
            info = info_wav(destino)
        else:
            # MP3: não há decodificador aqui; o GameMaker preenche a duração ao abrir
            info = {"duration": 0.0, "sampleRate": 44100, "channelFormat": 1, "bitDepth": 1}
        gravar_yy(os.path.join(destino_dir, nome + ".yy"), yy_do_som(nome, ext, info))
        novos.append((nome, "sounds/%s/%s.yy" % (nome, nome)))

    add = atualiza_yyp(novos)

    # validação: todo .yy de som tem que estar no .yyp, e o arquivo tem que existir
    with open(YYP, "r", encoding="utf-8") as f:
        txt = f.read()
    yys = [os.path.join(dp, fn) for dp, _, fs in os.walk(SOM_DIR) for fn in fs if fn.endswith(".yy")]
    faltando = []
    for caminho in yys:
        rel = os.path.relpath(caminho, PROJ).replace(os.sep, "/")
        nome = os.path.splitext(os.path.basename(caminho))[0]
        if '"path":"%s"' % rel not in txt:
            faltando.append(rel)
        if not os.path.exists(os.path.join(os.path.dirname(caminho), nome + ".wav")) \
           and not os.path.exists(os.path.join(os.path.dirname(caminho), nome + ".mp3")):
            faltando.append("sem áudio: " + rel)
    print("%d sons, %d entradas novas no .yyp" % (len(arquivos), add))
    print("recursos de som no .yyp: %d" % len(re.findall(r'"id":\{"name":"snd_', txt)))
    print("FALTANDO: %s" % (faltando if faltando else "nada"))


if __name__ == "__main__":
    main()
