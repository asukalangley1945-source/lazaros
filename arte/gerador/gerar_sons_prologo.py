#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Gera os sons do prologo (a manha do Lazaros).

Tudo sintetizado com numpy, em 44100 Hz mono 16 bits — o mesmo formato dos
sons que o projeto ja tem (snd_tique). Os .wav ficam soltos em sounds/; o
montar_sons_yy.py move para a pasta do recurso e registra no .yyp.

Uso:  python3 arte/gerador/gerar_sons_prologo.py
       python3 arte/gerador/montar_sons_yy.py
"""
import os
import wave

import numpy as np

RAIZ = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SOM = os.path.join(RAIZ, "detetive", "detetive", "sounds")
SR = 44100


def _t(_s):
    return np.arange(int(_s * SR)) / SR


def _env(n, a=0.01, r=0.08):
    """Envelope subida/descida simples (frações do comprimento)."""
    e = np.ones(n)
    na = max(1, int(n * a))
    nr = max(1, int(n * r))
    e[:na] = np.linspace(0, 1, na)
    e[-nr:] = np.linspace(1, 0, nr)
    return e


def _lowpass(x, fc):
    """One-pole lowpass (barato, o bastante para rumble)."""
    a = 1.0 - np.exp(-2 * np.pi * fc / SR)
    y = np.empty_like(x)
    acc = 0.0
    for i in range(len(x)):
        acc += a * (x[i] - acc)
        y[i] = acc
    return y


def _bandpass(x, f0, f1):
    """Filtro de banda por convolução com senoide janelado."""
    n = len(x)
    t = np.arange(n) / SR
    fc = (f0 + f1) / 2
    bw = max(1.0, (f1 - f0) / 2)
    ker = np.cos(2 * np.pi * fc * t[:int(4 * SR / bw)]) * np.hanning(int(4 * SR / bw))
    ker /= np.sum(np.abs(ker))
    return np.convolve(x, ker, mode="same")


def salvar(nome, x):
    x = np.clip(x, -1.0, 1.0)
    caminho = os.path.join(SOM, nome + ".wav")
    with wave.open(caminho, "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes((x * 32767).astype("<i2").tobytes())
    print("  %-18s %5.2f s" % (nome + ".wav", len(x) / SR))


def passaro():
    """Quatro piados de manha, com duas notas cada."""
    d = 3.0
    t = _t(d)
    x = np.zeros_like(t)
    acordes = [(0.25, 0.34), (0.70, 0.22), (1.20, 0.30), (1.75, 0.26), (2.25, 0.34)]
    for (inicio, dur) in acordes:
        n = int(dur * SR)
        tt = np.arange(n) / SR
        f = 2800 + 900 * np.sin(tt * 22) + 500 * (tt / dur)
        s = np.sin(2 * np.pi * np.cumsum(f) / SR)
        s *= 0.5 + 0.5 * np.sin(2 * np.pi * 26 * tt)          # trinado
        s *= _env(n, 0.18, 0.30) * 0.20
        i = int(inicio * SR)
        x[i:i + n] += s
    return x


def transito():
    """Rumble de transito longe, em loop."""
    d = 5.0
    n = int(d * SR)
    rng = np.random.default_rng(7)
    ruido = rng.standard_normal(n)
    x = _lowpass(ruido, 220) * 3.0
    t = np.arange(n) / SR
    x *= 0.75 + 0.25 * np.sin(2 * np.pi * 0.7 * t)            # respiração
    # alguns carros passando (a frequencia sobe e desce)
    for centro, larg in ((1.1, 0.5), (3.4, 0.6)):
        m = np.exp(-((t - centro) / larg) ** 2)
        x += _lowpass(ruido, 620) * m * 0.8
    return x / max(1e-6, np.max(np.abs(x))) * 0.55


def chaleira():
    """Apito da chaleira subindo, com vapor."""
    d = 2.8
    n = int(d * SR)
    t = np.arange(n) / SR
    f = 1050 + 750 * (t / d) ** 1.6
    f += 60 * np.sin(2 * np.pi * 9 * t)                       # vibrato
    s = np.sin(2 * np.pi * np.cumsum(f) / SR)
    s = 0.6 * s + 0.4 * np.sign(s) * (np.abs(s) ** 0.6)       # corpo
    rng = np.random.default_rng(3)
    vapor = _bandpass(rng.standard_normal(n), 2200, 5200) * 0.5
    x = (s * 0.30 + vapor) * _env(n, 0.25, 0.20)
    return x / max(1e-6, np.max(np.abs(x))) * 0.6


def agua():
    """Agua correndo na pia."""
    d = 2.0
    n = int(d * SR)
    rng = np.random.default_rng(11)
    ruido = rng.standard_normal(n)
    x = _bandpass(ruido, 900, 3400)
    t = np.arange(n) / SR
    x *= 0.8 + 0.2 * np.sin(2 * np.pi * 11 * t)
    x += _lowpass(ruido, 500) * 0.4
    return x / max(1e-6, np.max(np.abs(x))) * 0.5


def cachorro():
    """Dois latidos curtos."""
    d = 1.0
    n = int(d * SR)
    t = np.arange(n) / SR
    x = np.zeros(n)
    for inicio, dur in ((0.05, 0.16), (0.34, 0.20)):
        m = (t >= inicio) & (t < inicio + dur)
        tt = t[m] - inicio
        f = 260 - 140 * (tt / dur)
        s = np.sign(np.sin(2 * np.pi * np.cumsum(f) / SR))
        s = s * np.exp(-tt * 16) * (tt < dur)
        x[m] += s * 0.5
    rng = np.random.default_rng(5)
    x += _bandpass(rng.standard_normal(n), 700, 2400) * _env(n, 0.02, 0.4) * 0.5
    return x / max(1e-6, np.max(np.abs(x))) * 0.6


def main():
    os.makedirs(SOM, exist_ok=True)
    print("sons do prologo:")
    salvar("snd_passaro", passaro())
    salvar("snd_transito", transito())
    salvar("snd_chaleira", chaleira())
    salvar("snd_agua", agua())
    salvar("snd_cachorro", cachorro())
    print("agora rode: python3 arte/gerador/montar_sons_yy.py")


if __name__ == "__main__":
    main()
