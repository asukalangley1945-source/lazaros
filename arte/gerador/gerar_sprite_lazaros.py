#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Gera o sprite 16x32 do Lazaros (4 direcoes x 4 quadros).

Reusa o montador de sprites de personagem (montar_sprites_npc.monta), que
escreve os quadros com nome UUID, a camada e o .yy — o mesmo formato dos
outros personagens. As entradas de spr_lazaros_* ja existem no detetive.yyp,
entao o .yyp nao precisa de alteracao.

Uso:  python3 arte/gerador/gerar_sprite_lazaros.py
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from montar_sprites_npc import DIRS, monta  # noqa: E402

ID = 'lazaros'

if __name__ == '__main__':
    monta(ID, DIRS)
    print('Lazaros: identidade propria (cabelo ambar, casaco escuro, camisa clara).')
    print('Antes ele reusava o sprite do Joao — agora nao reusa.')
