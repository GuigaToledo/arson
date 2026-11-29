#!/usr/bin/env python3
"""Vila inicial com prédios entráveis: troca as casas 3x3 e o templo pequeno por prédios com interior
(mesmo sistema da cidade). Rode depois de gerar_cidade.py. Acrescenta os prédios em predios.json."""
import json, os, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from tipos_predio import TIPOS
PATH = 'godot/data/maps/ilha.txt'
rows = [list(r) for r in open(PATH).read().rstrip('\n').split('\n')]
rows = [['#' if c == '@' else c for c in r] for r in rows]  # o início do jogo é o templo da cidade
W = max(len(r) for r in rows)
for r in rows:
    r.extend('~' * (W - len(r)))


def rect(x0, y0, x1, y1, c, only=None):
    for y in range(y0, y1 + 1):
        for x in range(x0, x1 + 1):
            if only is None or rows[y][x] in only:
                rows[y][x] = c


# limpa o que existia (casas H, templo T e interiores antigos da vila)
for y in range(0, 55):
    for x in range(0, 58):
        c = rows[y][x]
        if c == 'H':
            rows[y][x] = '.'
        elif c == 'T':
            rows[y][x] = '#'
        elif c == 'I':
            rows[y][x] = '.'
rect(8, 36, 28, 37, '.', only=':'); rect(18, 44, 28, 45, '.', only=':'); rect(22, 23, 33, 23, '.', only='#')  # caminhos antigos


def _checar(lst):
    for i, (pid, tipo, x, y, w, h) in enumerate(lst):
        assert (TIPOS[tipo]['w'], TIPOS[tipo]['h']) == (w, h), f'{pid}: tamanho difere do tipo {tipo}'
        for pid2, _t, x2, y2, w2, h2 in lst[i + 1:]:
            assert not (x - 1 < x2 + w2 and x2 - 1 < x + w and y - 1 < y2 + h2 and y2 - 1 < y + h), f'{pid} e {pid2} sem espaço entre si'


VILA = [
    ('vila_templo', 'capela', 25, 17, 7, 5),
    ('vila_casa1', 'casinha_a', 7, 22, 5, 4),
    ('vila_casa2', 'casinha_b', 15, 22, 6, 4),
    ('vila_casa3', 'casinha_a', 10, 30, 5, 4),
    ('vila_casa4', 'casinha_b', 17, 38, 6, 4),
]
_checar(VILA)
for pid, tipo, x, y, w, h in VILA:
    rect(x, y, x + w - 1, y + h - 1, 'I')
rect(8, 34, 28, 35, ':', only='.,fr')      # caminho na frente da casa 3
rect(18, 42, 28, 43, ':', only='.,f')      # caminho na frente da casa 4
rect(22, 22, 33, 22, '#')                   # calçada na frente do templo
open(PATH, 'w').write('\n'.join(''.join(r) for r in rows) + '\n')
lst = [d for d in json.load(open('godot/data/predios.json')) if not d['id'].startswith('vila_')]
lst += [dict(id=p[0], tipo=p[1], x=p[2], y=p[3], w=p[4], h=p[5]) for p in VILA]
json.dump(lst, open('godot/data/predios.json', 'w'), ensure_ascii=False, indent=1)
print('ok', len(lst))
