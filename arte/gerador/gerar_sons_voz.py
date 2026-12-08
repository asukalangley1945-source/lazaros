#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Gera os "blips" de voz da caixa de diálogo (o bip de cada letra, estilo 8-bit).

São três variações curtas para o texto não soar repetitivo. Saída em
detetive/detetive/sounds/ -- o montar_sons_yy.py depois empacota e registra.

Uso:  python3 arte/gerador/gerar_sons_voz.py
"""
import array
import math
import os
import wave

RAIZ = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
DEST = os.path.join(RAIZ, "detetive", "detetive", "sounds")
SR = 44100

# (nome, frequência, duração em segundos, ciclo da onda)
VOZES = [
    ("snd_voz", 880.0, 0.050, 0.55),
    ("snd_voz2", 740.0, 0.055, 0.50),
    ("snd_voz3", 990.0, 0.042, 0.60),
]


def blip(freq, dur, ciclo):
    n = int(SR * dur)
    out = []
    for i in range(n):
        t = i / float(SR)
        fase = (t * freq) % 1.0
        # onda quadrada suavizada (duas passagens de média móvel)
        v = 1.0 if fase < ciclo else -1.0
        # envelope: ataque de 2 ms e decaimento exponencial
        ataque = min(1.0, t / 0.002)
        dec = math.exp(-t * 26.0)
        out.append(v * ataque * dec)
    # suaviza as bordas da onda quadrada para não ficar estridente
    suave = []
    for i in range(len(out)):
        a = out[max(0, i - 1)]
        b = out[i]
        c = out[min(len(out) - 1, i + 1)]
        suave.append((a + b + c) / 3.0)
    return suave


def grava(nome, amostras):
    pico = max(abs(x) for x in amostras) or 1.0
    b = array.array("h", [int(x / pico * 0.75 * 32767) for x in amostras])
    caminho = os.path.join(DEST, nome + ".wav")
    with wave.open(caminho, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(b.tobytes())
    return caminho


def main():
    os.makedirs(DEST, exist_ok=True)
    for nome, freq, dur, ciclo in VOZES:
        caminho = grava(nome, blip(freq, dur, ciclo))
        print("%s  %.3fs" % (os.path.basename(caminho), dur))


if __name__ == "__main__":
    main()
