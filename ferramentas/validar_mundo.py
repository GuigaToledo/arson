#!/usr/bin/env python3
"""Validador geométrico do mundo: mapa, prédios, portas, móveis e alcance dos NPCs.
Sai com código 1 se achar problema. Rode depois de gerar_cidade.py / gerar_vila.py / layout_interiores.py.
  python3 ferramentas/validar_mundo.py"""
import json, re, sys, math, collections
T = 0.643
TW = 0.27            # espessura da parede em tiles (igual a Building.TW_T)
DOOR_W = 1.7
R = 0.2              # raio do personagem em tiles (com folga)
rows = open('godot/data/maps/ilha.txt').read().rstrip('\n').split('\n')
H = len(rows); W = max(map(len, rows))
at = lambda x, y: rows[y][x] if 0 <= y < H and 0 <= x < len(rows[y]) else '~'
pred = json.load(open('godot/data/predios.json'))
lay = json.load(open('godot/data/interiores.json'))
bgd = open('godot/scripts/world/building.gd').read()
PORTAS = {k: float(v) for k, v in re.findall(r'"(\w+)": ([\d.]+)', re.search(r'const PORTAS := \{(.*?)\}', bgd).group(1) and 'x' and re.search(r'const PORTAS := (\{.*?\})', bgd).group(1))}
err = []
warn = []


def E(m): err.append(m)


# --- A. caracteres legados
for ch in 'HTGLFC':
    n = sum(r.count(ch) for r in rows)
    if n: E(f'mapa: {n} tiles do caractere legado {ch!r} (sem interior)')

# --- B. prédios
rects = {}
for b in pred:
    x, y, w, h = b['x'], b['y'], b['w'], b['h']
    rects[b['id']] = (x, y, w, h)
    for yy in range(y, y + h):
        for xx in range(x, x + w):
            if at(xx, yy) != 'I':
                E(f"{b['id']}: tile ({xx},{yy}) é {at(xx,yy)!r}, esperado 'I'"); break
        else:
            continue
        break
ids = list(rects)
for i in range(len(ids)):
    for j in range(i + 1, len(ids)):
        a, b = rects[ids[i]], rects[ids[j]]
        if a[0] < b[0] + b[2] and b[0] < a[0] + a[2] and a[1] < b[1] + b[3] and b[1] < a[1] + a[3]:
            E(f'{ids[i]} e {ids[j]} se sobrepõem')
for i in range(len(ids)):
    for j in range(i + 1, len(ids)):
        a, b = rects[ids[i]], rects[ids[j]]
        if a[0] - 1 < b[0] + b[2] and b[0] - 1 < a[0] + a[2] and a[1] - 1 < b[1] + b[3] and b[1] - 1 < a[1] + a[3] and not (a[0] < b[0] + b[2] and b[0] < a[0] + a[2] and a[1] < b[1] + b[3] and b[1] < a[1] + a[3]):
            warn.append(f'{ids[i]} encosta em {ids[j]} (sem espaço entre as paredes)')
# tamanho do tipo
tip = {'casa_a': (7, 6), 'casa_b': (8, 6), 'loja': (9, 7), 'ferraria': (9, 7), 'guilda': (12, 8), 'templo': (11, 7), 'salao': (16, 11)}
for b in pred:
    if tip[b['tipo']] != (b['w'], b['h']):
        E(f"{b['id']}: tamanho {b['w']}x{b['h']} difere do casco desenhado {tip[b['tipo']]}")
    if b['tipo'] not in PORTAS: E(f"{b['id']}: tipo sem porta em building.gd")
# portas: tiles na frente livres e conectados
BLOCK = set('~HRMQI')
def walk(x, y): return at(x, y) not in BLOCK
spawn = next((x + .5, y + .5) for y, r in enumerate(rows) for x, c in enumerate(r) if c == '@')
seen = {(int(spawn[0]), int(spawn[1]))}
dq = collections.deque(seen)
while dq:
    x, y = dq.popleft()
    for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        q = (x + dx, y + dy)
        if q not in seen and walk(*q):
            seen.add(q); dq.append(q)
for b in pred:
    x, y, w, h = b['x'], b['y'], b['w'], b['h']
    d = PORTAS[b['tipo']]
    for xx in range(int(x + d - DOOR_W / 2), int(x + d + DOOR_W / 2) + 1):
        for yy in (y + h, y + h + 1):
            if not walk(xx, yy): E(f"{b['id']}: a frente da porta ({xx},{yy}) é {at(xx,yy)!r} (bloqueada)")
    if (int(x + d), y + h) not in seen: E(f"{b['id']}: porta não é alcançável a pé a partir do spawn")
    # paredes vizinhas
    for xx in range(x - 1, x + w + 1):
        for yy in (y - 1,):
            if at(xx, yy) in 'MQ': warn.append(f"{b['id']}: encostado em muralha/torre em ({xx},{yy})")

# --- C. porta do jogo x porta do desenho
src = open('ferramentas/desenhar_interiores.py').read()
for tipo, dr in re.findall(r"'(\w+)': dict\(wall=.*?door=([\d.]+)", src, re.S):
    if tipo in PORTAS and abs(PORTAS[tipo] - float(dr)) > 1e-6:
        E(f'porta de {tipo}: jogo {PORTAS[tipo]} x desenho {dr}')

# --- D. móveis e alcance
def inter(a, b): return a[0] < b[2] and b[0] < a[2] and a[1] < b[3] and b[1] < a[3]
for b in pred:
    L = lay[b['tipo']]; w, h = b['w'], b['h']
    d = PORTAS[b['tipo']]
    rects_c = []
    for m in L['moveis']:
        n, mx, my, mw, md = m[:5]; col = m[5] if len(m) > 5 else 0
        r = (mx, my, mx + mw, my + md)
        if mx < TW - 1e-6 or my < TW - 1e-6 or r[2] > w - TW + 1e-6 or r[3] > h - TW + 1e-6:
            E(f"{b['tipo']}: {n} em ({mx},{my}) sai das paredes internas")
        if col: rects_c.append((n, r))
    corr = (d - DOOR_W / 2, h - 2.2, d + DOOR_W / 2, h)
    for n, r in rects_c:
        if inter(r, corr): E(f"{b['tipo']}: {n} bloqueia o corredor da porta")
    for i in range(len(rects_c)):
        for j in range(i + 1, len(rects_c)):
            if inter(rects_c[i][1], rects_c[j][1]):
                warn.append(f"{b['tipo']}: {rects_c[i][0]} e {rects_c[j][0]} se tocam")
    npc = L['npc']
    if any(inter((npc[0] - .1, npc[1] - .1, npc[0] + .1, npc[1] + .1), r) for n, r in rects_c):
        E(f"{b['tipo']}: NPC em {npc} dentro de um móvel com colisão")
    # alcance (grade de 0.1 tile, personagem de raio R)
    S = 0.1
    nx, ny = int(w / S), int(h / S)
    free = [[True] * nx for _ in range(ny)]
    for j in range(ny):
        for i in range(nx):
            px, py = (i + .5) * S, (j + .5) * S
            if px < TW + R or py < TW + R or px > w - TW - R or py > h - TW - R:
                free[j][i] = False
            for n, r in rects_c:
                if r[0] - R < px < r[2] + R and r[1] - R < py < r[3] + R: free[j][i] = False
    # abertura da porta
    for j in range(ny):
        for i in range(nx):
            px, py = (i + .5) * S, (j + .5) * S
            if py > h - TW - R and d - DOOR_W / 2 + R <= px <= d + DOOR_W / 2 - R and not any(r[0] - R < px < r[2] + R and r[1] - R < py < r[3] + R for n, r in rects_c):
                free[j][i] = True
    st = (int((h - 0.3) / S), int(d / S))
    goal = (int(npc[1] / S), int(npc[0] / S))
    q = collections.deque([st]); vis = {st}
    while q:
        j, i = q.popleft()
        for dj, di in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            a = (j + dj, i + di)
            if 0 <= a[0] < ny and 0 <= a[1] < nx and a not in vis and free[a[0]][a[1]]:
                vis.add(a); q.append(a)
    if st not in vis or goal not in vis:
        # NPC atrás do balcão pode estar isolado de propósito (balcão): só avisa se nem a vizinhança alcança
        near = any((goal[0] + dj, goal[1] + di) in vis for dj in range(-8, 9) for di in range(-8, 9))
        (warn if near else err).append(f"{b['tipo']}: NPC em {npc} " + ('atrás de móvel (balcão?), ' if near else 'inalcançável, ') + 'conferir')
    tot = sum(1 for j in range(ny) for i in range(nx) if free[j][i])
    if tot and len(vis) / tot < 0.6:
        E(f"{b['tipo']}: só {len(vis)*100//tot}% do chão é alcançável a partir da porta")

# --- E. muralha e torres
Q = [(x, y) for y in range(H) for x in range(len(rows[y])) if at(x, y) == 'Q']
seenq = set(); blocos = []
for p in Q:
    if p in seenq: continue
    st = [p]; seenq.add(p); comp = [p]
    while st:
        a = st.pop()
        for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            b = (a[0] + dx, a[1] + dy)
            if b not in seenq and at(*b) == 'Q': seenq.add(b); st.append(b); comp.append(b)
    xs = [c[0] for c in comp]; ys = [c[1] for c in comp]
    wq, hq = max(xs) - min(xs) + 1, max(ys) - min(ys) + 1
    if wq % 3 or hq % 3 or wq * hq != len(comp): E(f'torre em {min(xs)},{min(ys)}: bloco {wq}x{hq} não é múltiplo de 3x3')
    blocos.append((min(xs), min(ys), wq, hq))
for y in range(H):
    for x in range(len(rows[y])):
        if at(x, y) == 'M':
            vizinhos = sum(at(x + dx, y + dy) in 'MQ' for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))
            if vizinhos == 0: E(f'muralha solta (sem vizinhos) em ({x},{y})')
print(f'{len(pred)} prédios, {len(blocos)} blocos de torre')
for w_ in sorted(set(warn)): print('AVISO', w_)
for e in err: print('ERRO ', e)
print('RESULTADO:', 'FALHOU' if err else 'OK', f'({len(err)} erros, {len(set(warn))} avisos)')
sys.exit(1 if err else 0)
