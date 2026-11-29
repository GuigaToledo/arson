#!/usr/bin/env python3
"""Vulcão Rubro: ilha a leste do estreito do Dragão Rubro (x >= 150). Reescreve a região do
vulcão em godot/data/maps/ilha.txt (idempotente) e valida o alcance de tudo a pé.
Caracteres: v encosta de cinzas (fora) · w passagens internas · z arena do boss · l lava (bloqueia)
· R paredes de rocha · = ponte · , areia.
  python3 ferramentas/gerar_vulcao.py"""
import math, random, collections, json, sys
PATH = 'godot/data/maps/ilha.txt'
rows = open(PATH).read().rstrip('\n').split('\n')
W = 200
rows = [list(r.ljust(W, '~')) for r in rows]
H = len(rows)
for y in range(H):  # limpa a região do vulcão (x >= 149) para regerar
    for x in range(149, W):
        rows[y][x] = '~'
rnd = random.Random(7)
CX, CY = 176.0, 28.0
def raio(a):  # contorno irregular da ilha
    return 24.0 + 1.6 * math.sin(3 * a + 0.5) + 1.1 * math.sin(5 * a + 2.0)
def polar(x, y):
    dx, dy = x + 0.5 - CX, y + 0.5 - CY
    return math.hypot(dx, dy), math.atan2(dy, dx)
for y in range(H):
    for x in range(150, W):
        r, a = polar(x, y)
        R = raio(a)
        if r > R: continue
        if r > R - 1.8: c = ','
        elif r > 11.5: c = 'v'
        elif r > 6.8: c = 'w'
        else: c = 'z'
        rows[y][x] = c
# anel de rocha entre o exterior e o interior (r 11.5..13.3) com 3 passagens
for y in range(H):
    for x in range(150, W):
        r, a = polar(x, y)
        if rows[y][x] in 'vw' and 11.0 <= r <= 13.0:
            deg = (math.degrees(a) + 360) % 360
            gap = any(abs(((deg - g + 180) % 360) - 180) < 9 for g in (200, 320, 80))
            if not gap: rows[y][x] = 'R'
# anel de lava em volta da arena (r 6.8..8.4) com 4 pontes de pedra
for y in range(H):
    for x in range(150, W):
        r, a = polar(x, y)
        if 6.4 <= r <= 8.2 and rows[y][x] in 'wz':
            deg = (math.degrees(a) + 360) % 360
            ponte = any(abs(((deg - g + 180) % 360) - 180) < 10 for g in (20, 110, 200, 290))
            rows[y][x] = 'w' if ponte else 'l'
# rios de lava na encosta externa + pedras soltas
for y in range(H):
    for x in range(150, W):
        r, a = polar(x, y)
        if rows[y][x] == 'v' and 15.0 < r < 21.0:
            deg = (math.degrees(a) + 360) % 360
            rio = any(abs(((deg + 7 * math.sin(r / 2.2) - g + 180) % 360) - 180) < 3.6 for g in (30, 110, 160, 250, 270))
            if rio: rows[y][x] = 'l'
            elif rnd.random() < 0.045: rows[y][x] = 'R'
        elif rows[y][x] == 'w' and r > 8.6 and r < 11.0 and rnd.random() < 0.05:
            rows[y][x] = 'R'
# entrada: ponte leste (y 23..25) da praia da caverna até a margem oeste da ilha
for x in range(149, 156):
    for y in (23, 24, 25):
        rows[y][x] = '='
for y in (23, 24, 25):      # a margem oeste da ilha vira areia/encosta para encontrar a ponte
    for x in range(154, 160):
        if rows[y][x] in '~Rl': rows[y][x] = ','
# caverna: fecha a saída norte (x 122..126) e abre a saída leste (y 23..25) para a praia
for y in range(4, 9):
    for x in range(121, 128):
        if rows[y][x] in 'k,.': rows[y][x] = 'R'
for y in (23, 24, 25):
    x = 138
    while x < 149 and rows[y][x] != '~':
        if rows[y][x] == 'R': rows[y][x] = 'k'
        x += 1
# cantos livres do anel: garante pelo menos uma passagem real (BFS abaixo valida)
open(PATH, 'w').write('\n'.join(''.join(r).rstrip('~') if len(''.join(r).rstrip('~')) >= 150 else ''.join(r)[:150] for r in rows) + '\n')

# ------------------------------------------------------------ validação de alcance
L = open(PATH).read().rstrip('\n').split('\n')
at = lambda x, y: L[y][x] if 0 <= y < len(L) and 0 <= x < len(L[y]) else '~'
livre = lambda x, y: at(x, y) not in '~HRMQl'
ini = (147, 24)
vis = {ini}; fila = collections.deque([ini])
while fila:
    x, y = fila.popleft()
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        q = (x + dx, y + dy)
        if q not in vis and livre(*q):
            vis.add(q); fila.append(q)
erros = []
for nome, (x, y) in {'centro da arena': (int(CX), int(CY)), 'passagem interna': (int(CX + 9), int(CY)), 'encosta externa': (int(CX - 18), int(CY))}.items():
    if (x, y) not in vis: erros.append(f'{nome} {x},{y} inalcançável a partir do estreito')
cont = collections.Counter(c for r in L for c in r)
tot = sum(1 for y, r in enumerate(L) for x, c in enumerate(r) if c in 'vwz')
alc = sum(1 for (x, y) in vis if at(x, y) in 'vwz')
print('tiles v/w/z:', tot, 'alcançáveis:', alc)
if alc < tot * 0.9: erros.append(f'só {alc * 100 // tot}% do vulcão é alcançável')
if erros:
    print('ERRO:', *erros, sep='\n  '); sys.exit(1)
print('ok: vulcão gerado e alcançável', dict(cont))
