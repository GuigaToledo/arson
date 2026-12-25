# Lugares de pesca (godot/data/pesqueiros.json): em cada lago ou rio que dá para alcançar a pé a partir da cidade, os pontos de margem por onde o cardume passeia.
# Os peixes de cada lago seguem o nível dos minérios em volta. uso: python gerar_pesqueiros.py   (rodar de novo se o mapa mudar)
import json, os
from collections import deque
D = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "godot", "data")
L = open(os.path.join(D, "maps", "mundo.txt"), encoding="utf8").read().split("\n"); H = len(L)
le = lambda n: json.load(open(os.path.join(D, n), encoding="utf8"))
g = lambda x, y: L[y][x] if 0 <= y < H and 0 <= x < len(L[y]) else "~"
FECHA = "~HRMQlI"; V4 = ((1, 0), (-1, 0), (0, 1), (0, -1))
def mancha(ini, ok):
    v = {ini}; q = deque([ini])
    while q:
        a, b = q.popleft()
        for dx, dy in V4:
            n = (a + dx, b + dy)
            if n not in v and 0 <= n[1] < H and 0 <= n[0] < len(L[n[1]]) and ok(g(*n)): v.add(n); q.append(n)
    return v
chao = mancha((264, 380), lambda c: c not in FECHA); metais = {m["id"]: m["nivel"] for m in le("metais.json")}; rochas = [(metais.get(r[0], 1), r[1], r[2]) for r in le("rochas.json")]; peixes = le("peixes.json")
vis = set(); saida = []
for y in range(H):
    for x in range(len(L[y])):
        if g(x, y) != "~" or (x, y) in vis: continue
        c = mancha((x, y), lambda k: k == "~"); vis |= c
        if len(c) < 40: continue
        mar = len(c) > 20000; pts = []
        for a, b in sorted(c, key=lambda p: (p[0] * 7919 + p[1] * 104729) % 10007):
            m = [(a + dx, b + dy) for dx, dy in V4 if (a + dx, b + dy) in chao]
            if not m or any((a - p[0]) ** 2 + (b - p[1]) ** 2 < (100 if mar else 12) for p in pts): continue
            if sum((a + dx, b + dy) in c for dx in (-1, 0, 1) for dy in (-1, 0, 1)) < 4: continue      # canto apertado
            pts.append((a, b, *m[0]))
        if len(pts) < 2: continue
        grupos = {}
        for p in pts: grupos.setdefault((p[0] // 30, p[1] // 30) if len(c) > 700 else 0, []).append(p)
        for l in grupos.values():
            if len(l) < 2: continue
            cx = sum(p[0] for p in l) / len(l); cy = sum(p[1] for p in l) / len(l)
            n = sorted(r[0] for r in sorted(rochas, key=lambda r: (r[1] - cx) ** 2 + (r[2] - cy) ** 2)[:5])[2]
            if 215 < cx < 330 and 260 < cy < 400: n = 70                                               # os lagos da cidade servem do começo até a carpa
            ps = [p["id"] for p in peixes if p["nivel"] <= n * 1.35 + 10][-3:]
            saida.append({"n": max(1, min(4, len(l) // 3)), "peixes": ps, "pts": [[p[0] + .5, p[1] + .5, p[2] + .5, p[3] + .5] for p in l[:24]]})
json.dump(saida, open(os.path.join(D, "pesqueiros.json"), "w", newline="\n"), separators=(",", ":"))
from collections import Counter
print(len(saida), "pesqueiros,", sum(s["n"] for s in saida), "cardumes;", Counter(s["peixes"][-1] for s in saida))
