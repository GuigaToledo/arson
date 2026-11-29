#!/usr/bin/env python3
"""Fonte única da geometria dos tipos de prédio: tamanho do chão (tiles) e posição da porta
(tiles, a partir da quina esquerda da fachada). Usada por desenhar_interiores, layout_interiores,
gerar_cidade/gerar_vila (via predios.json), validar_mundo e pelo jogo (data/tipos_predio.json).

Rodar este arquivo regrava godot/data/tipos_predio.json."""
import json, os

TIPOS = {
    'casa_a':   {'w': 7,  'h': 6,  'porta': 3.2},
    'casa_b':   {'w': 8,  'h': 6,  'porta': 3.8},
    'loja':     {'w': 9,  'h': 7,  'porta': 6.2},
    'ferraria': {'w': 9,  'h': 7,  'porta': 6.2},
    'guilda':   {'w': 12, 'h': 8,  'porta': 6.0},
    'templo':   {'w': 11, 'h': 7,  'porta': 5.5},
    'casinha_a': {'w': 5, 'h': 4, 'porta': 2.5},   # ruínas da vila: pequenas e sem porta
    'casinha_b': {'w': 6, 'h': 4, 'porta': 3.0},
    'capela':   {'w': 7,  'h': 5,  'porta': 3.5},
    'salao':    {'w': 16, 'h': 11, 'porta': 8.0},
}
PORTA_LARGURA = 1.7      # tiles
PAREDE_ESPESSURA = 0.27  # tiles

if __name__ == '__main__':
    d = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'godot', 'data', 'tipos_predio.json')
    json.dump({'tipos': TIPOS, 'porta_largura': PORTA_LARGURA, 'parede': PAREDE_ESPESSURA}, open(d, 'w'), indent=1)
    print('ok', len(TIPOS))
