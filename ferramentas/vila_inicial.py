"""Ilha da Vila do Cais Velho (treinamento de quem acabou de criar o personagem), no mar ao sul do continente.
Parte dos dados guardados no commit ORIGEM: rodar de novo apaga o que o editor de mapas tiver mudado depois.
  python ferramentas/vila_inicial.py            (rodar na pasta do projeto)"""
import json, math, random, subprocess

ORIGEM = "26679439"
D = "godot/data/"
NOME = "Vila do Cais Velho"
rnd = random.Random(1225)
CX, CY = 418, 546


def antigo(nome): return subprocess.check_output(["git", "show", ORIGEM + ":" + D + nome]).decode("utf-8")
def ler(nome): return json.loads(antigo(nome))
def gravar(nome, dado, modo):
    t = {"linha": lambda: "[\n" + ",\n".join(json.dumps(x, ensure_ascii=False) for x in dado) + "\n]", "compacto": lambda: json.dumps(dado, ensure_ascii=False, separators=(",", ":")),
         "um": lambda: json.dumps(dado, ensure_ascii=False, indent=1)}[modo]()
    open(D + nome, "w", encoding="utf-8", newline="\n").write(t + "\n")


def modo_de(nome):
    t = antigo(nome)
    return "um" if t[:3] in ("{\n ", "[\n ") else ("linha" if t[:2] == "[\n" else "compacto")


G = [list(l.rstrip("\r")) for l in antigo("maps/mundo.txt").split("\n") if l.strip()]
W, H = len(G[0]), len(G)


def por(x, y, w, h, c, so=None):
    for j in range(y, y + h):
        for i in range(x, x + w):
            if so is None or G[j][i] in so: G[j][i] = c
def trilha(pontos, larg, c, so=".f,jr"):
    for (xa, ya), (xb, yb) in zip(pontos, pontos[1:]):
        n = int(max(abs(xb - xa), abs(yb - ya)) * 2) + 1
        for k in range(n + 1):
            x, y = xa + (xb - xa) * k / n, ya + (yb - ya) * k / n
            por(int(round(x - larg / 2 + rnd.random() * .8 - .4)), int(round(y - larg / 2 + rnd.random() * .8 - .4)), larg, larg, c, so)


# ---------------------------------------------------------------- contorno da ilha
ondas = [(rnd.uniform(1.0, 2.6), k, rnd.uniform(0, math.tau)) for k in range(2, 9)]
def raio(a): return 43 + sum(q * math.sin(a * k + f) for q, k, f in ondas)
for y in range(CY - 50, CY + 51):
    for x in range(CX - 52, CX + 53):
        if not (2 <= x < W - 2 and 2 <= y < H - 4): continue
        d = math.hypot((x - CX) / 1.04, (y - CY) / .96); r = raio(math.atan2(y - CY, x - CX))
        if x > CX + 28: r = min(r, 34 + (abs(y - 544) * .55 if abs(y - 544) < 20 else 11))   # enseada do cais
        if d < r:
            assert G[y][x] == "~", (x, y, G[y][x])
            G[y][x] = "," if d > r - 3.2 else "."
# mata ao norte, pedras a oeste, bosque das aranhas ao sudoeste
def mancha(cx, cy, rx, ry, c, falha=.12):
    for y in range(cy - ry, cy + ry + 1):
        for x in range(cx - rx, cx + rx + 1):
            if ((x - cx) / rx) ** 2 + ((y - cy) / ry) ** 2 < 1 + rnd.uniform(-.25, .1) and G[y][x] == "." and rnd.random() > falha: G[y][x] = c
mancha(402, 518, 12, 9, "f"); mancha(435, 517, 13, 9, "f"); mancha(449, 528, 7, 6, "f"); mancha(386, 531, 7, 8, "r"); mancha(388, 566, 9, 9, "f"); mancha(446, 571, 8, 8, "f")

# ---------------------------------------------------------------- vila: ruas, praça e caminhos
VILA = (400, 533, 39, 30)
por(399, 532, 41, 32, ".", ".fr,")
por(400, 543, 39, 3, ":"); por(417, 532, 3, 32, ":"); por(411, 547, 15, 7, "#"); por(410, 546, 17, 9, ":", ".")
trilha([(418, 532), (418, 524), (420, 516), (418, 508)], 3, ":"); trilha([(400, 544), (390, 545), (383, 542), (381, 535)], 3, ":"); trilha([(390, 545), (386, 556), (388, 564)], 2, ":")
trilha([(439, 544), (451, 544)], 3, ":", ".f,"); trilha([(418, 563), (418, 572)], 3, ":"); por(406, 570, 25, 2, ":", ".,f")
por(411, 503, 15, 10, ".", "f"); por(414, 505, 9, 6, ":", ".")
for x in range(449, 460): por(x, 543, 1, 2, "=")                      # píer
por(456, 541, 2, 6, "=")

TIPOS = ler("tipos_predio.json")["tipos"]
LISTA = [("vila_ferraria", "ferraria", "ferraria", 402, 535), ("vila_tecelagem", "casa_a", "alfaiate", 409 + 3, 536 - 0), ("vila_serraria", "casa_a", "serraria", 421, 536), ("vila_escola", "casa_b", "livraria", 430, 536),
         ("vila_salao", "casa_b", "chale", 401, 548), ("vila_peixaria", "casinha_b", "peixaria", 431, 548), ("vila_joalheiro", "casinha_a", "joalheiro", 432, 556), ("vila_casa1", "casinha_b", "casebre", 402, 557),
         ("vila_casa2", "casa_a", "cabana", 410, 556), ("vila_casa3", "casa_b", "casa_musgo", 421, 556)]
velhos = ler("predios.json"); em = {}
de = {b["id"]: b for b in velhos}
BANCADAS = {"vila_ferraria": "ferraria", "vila_escola": "casa_zaira", "vila_serraria": "casa_12", "vila_tecelagem": "casa_tarek", "vila_joalheiro": "joalheiro", "vila_peixaria": "peixaria"}
for id_, tipo, pele, x, y in LISTA:
    t = TIPOS[tipo]; w, h = t["w"], t["h"]; b = {"id": id_, "tipo": tipo, "x": x, "y": y, "w": w, "h": h, "pele": pele}
    irmao = de.get(BANCADAS.get(id_, ""), {})
    if irmao.get("tipo") == tipo:
        for k in ("moveis", "bancadas", "enfeites"):
            if k in irmao: b[k] = irmao[k]
    for j in range(y, y + h):
        for i in range(x, x + w): assert G[j][i] in ".:#", (id_, i, j, G[j][i])
    por(x, y, w, h, "I"); p = t["porta"]; por(int(x + p - 1), y + h, 3, 1, ":", ".")
    velhos.append(b); em[id_] = b
gravar("predios.json", velhos, modo_de("predios.json"))

# ---------------------------------------------------------------- cidade.json: objetos, moradores, guardas, lampiões, bonecos
OCUPA = json.load(open("ferramentas/predios3d/ocupa.json"))
c = ler("cidade.json"); objetos = c["objetos"]
def livre(x, y): return 0 <= x < W and 0 <= y < H and G[int(y)][int(x)] not in "~HRMQlI"
def obj(nome, x, y, flip=False, escala=1., chao=False):
    ox, oy, w, h = OCUPA.get(nome, (-.16, -.16, .32, .32))
    if flip: ox, oy, w, h = oy, ox, h, w
    if not chao and any(not livre(x + ox + a * w, y + oy + b * h) for a in (0, .5, .99) for b in (0, .5, .99)): print("não cabe:", nome, x, y); return
    objetos.append({"nome": nome, "x": x, "y": y, "cx": round(x + ox, 2), "cy": round(y + oy, 2), "w": round(w, 2), "h": round(h, 2), "flip": flip, "sombra": False, "escala": escala, **({"agua": True} if chao else {})})
def cerca(x0, y0, x1, y1, vaos):
    """Paliçada em volta da vila, com os portões abertos."""
    for x in [x0 + 2.05 * k for k in range(int((x1 - x0) / 2.05) + 1)]:
        for y in (y0, y1):
            if not any(vx - 1.6 < x < vx + vw and abs(y - vy) < 2 for vx, vy, vw, vh in vaos): objetos.append({"nome": "palicada", "x": round(x, 2), "y": y, "cx": round(x, 2), "cy": y, "w": 1.9, "h": .25, "flip": False, "sombra": False, "escala": 1.})
    for y in [y0 + 2.05 * k for k in range(int((y1 - y0) / 2.05) + 1)]:
        for x in (x0, x1):
            if not any(vy - 1.6 < y < vy + vh and abs(x - vx) < 2 for vx, vy, vw, vh in vaos): objetos.append({"nome": "palicada", "x": x, "y": round(y, 2), "cx": x, "cy": round(y, 2), "w": .25, "h": 1.9, "flip": True, "sombra": False, "escala": 1.})
cerca(399.4, 532.6, 439.6, 563.4, [(416.6, 532.6, 3.6, 0), (416.6, 563.4, 3.6, 0), (399.4, 542.6, 0, 3.6), (439.6, 542.6, 0, 3.6)])
obj("poco_pedra", 417.6, 549.6); obj("mural", 412.0, 547.2); obj("banco_praca", 414.0, 552.6); obj("banco_praca", 422.0, 552.6); obj("canteiro", 411.6, 551.4); obj("canteiro", 423.6, 551.4)
obj("barraca_peixe", 422.6, 547.6); obj("carroca_feira", 427.2, 552.0); obj("lenha", 410.0, 541.0); obj("lenha", 408.6, 555.0); obj("varal", 428.6, 554.6); obj("redes", 441.0, 541.6); obj("redes", 444.0, 546.6); obj("feno", 429.8, 561.2)
obj("placa_rua", 415.6, 531.2); obj("placa_rua", 440.6, 546.2); obj("placa_rua", 397.6, 542.0); obj("placa_rua", 420.8, 564.4)
obj("barco_vela", 458.6, 546.6, chao=True); obj("barco", 451.6, 546.0, chao=True); obj("barco", 453.0, 540.4, chao=True); obj("barco", 459.6, 540.8, chao=True)
for n, x, y in (("npc_caixote", 446.4, 542.2), ("npc_caixote", 447.2, 542.6), ("npc_cesto", 433.6, 553.0), ("npc_balde2", 419.4, 551.2), ("npc_anfora", 420.4, 543.0 - .4), ("barril", 438.2, 547.4), ("barril", 401.0, 546.6)): obj(n, x, y)
for x, y in ((416.0, 542.4), (421.0, 546.2), (410.6, 546.2), (427.2, 546.4), (401.4, 542.4), (437.8, 542.4), (415.8, 555.6), (420.8, 562.0), (448.2, 542.0), (416.2, 533.6), (430.4, 554.8)): c["lampioes"].append([x, y])
# árvores da vila
verde = random.Random(5)
usados = [(o["cx"] + o["w"] / 2, o["cy"] + o["h"] / 2, max(o["w"], o["h"]) / 2) for o in objetos if o["y"] > 490]
postas = 0
for _ in range(1500):
    x, y = round(verde.uniform(400.5, 438.5), 2), round(verde.uniform(533.6, 562.4), 2)
    if G[int(y)][int(x)] != "." or any(G[int(y + j)][int(x + i)] in "I" for i in (-1, 0, 1) for j in (-1, 0, 1, 2)) or any(math.hypot(x - a, y - b) < r + 1.3 for a, b, r in usados): continue
    nome = verde.choice(["arvore", "arbusto", "flores", "flores", "arbusto", "pinheiro"])
    objetos.append({"nome": nome, "x": x, "y": y, "cx": round(x - .16, 2), "cy": round(y - .16, 2), "w": .32, "h": .32, "flip": verde.random() < .5, "sombra": True, "escala": round(verde.uniform(.8, 1.05), 2)})
    usados.append((x, y, .8)); postas += 1
    if postas >= 26: break
c["bonecos"] = c["bonecos"] + [[413.4, 541.4], [424.4, 541.6 + .4]] if False else c["bonecos"]
c["vila"] = {"nome": NOME, "area": list(VILA), "fazendas": [402, 563, 33, 20], "chegada": [404.8, 556.0], "barco": [448.6, 545.2], "porto_cidade": [293.5, 291.5], "bonecos": [[414.4, 545.0 + 9.4], [421.6, 554.4]],
             "plantacao": [411.5, 577.0], "criadouro": [425.5, 577.0], "colmeia": [443.5, 565.5], "ataque": [418.5, 523.5], "runa": [408.5, 566.6]}
p = lambda i, dx, dy: [em[i]["x"] + dx, em[i]["y"] + dy]
c["vila"]["gente"] = [  # nome, corpo, prédio (dono de oficina fica dentro) ou lugar
    {"nome": "Mestre Tomé, o Chefe da Vila", "modelo": "rei" if False else "fregues_pe", "pos": [418.4, 548.2]},
    {"nome": "Gonçalo, o Ferreiro", "modelo": "ferreiro", "casa": "vila_ferraria"}, {"nome": "Isaura, a Tecelã", "modelo": "vendedora", "casa": "vila_tecelagem"},
    {"nome": "Zeca, o Lenhador", "modelo": "carregador", "casa": "vila_serraria"}, {"nome": "Dora, a Mestra", "modelo": "aguadeira", "casa": "vila_escola"},
    {"nome": "Nilo, o Peixeiro", "modelo": "taverneira" if False else "carregador", "casa": "vila_peixaria"}, {"nome": "Âmbar, a Joalheira", "modelo": "anfora", "casa": "vila_joalheiro"},
    {"nome": "Raul, o Barqueiro", "modelo": "viajante", "pos": [448.2, 543.2]}, {"nome": "Vó Lina", "modelo": "aguadeira", "rota": [[412.5, 545.2], [425.5, 545.2], [424.5, 554.6], [413, 554.6]]},
    {"nome": "Ciro, o Aprendiz", "modelo": "carregador", "rota": [[418.4, 556], [418.4, 566], [418.4, 545]]}]
c["guardas"] += [{"nome": "Nestor, Vigia da Vila", "rota": [[416, 531.4]], "face": "N"}, {"nome": "Marta, Vigia da Vila", "rota": [[420.8, 531.4]], "face": "N"}]
gravar("cidade.json", c, modo_de("cidade.json"))

# ---------------------------------------------------------------- monstros, árvores, rochas, cardumes, colmeia
ruim = []
def solto(x, y, chars=".f:,rj"): return all(G[y + j][x + i] in chars for i in (-1, 0, 1) for j in (-1, 0, 1))
def espalha(cx, cy, r, n, dist, chars=".f:,r", semente=1):
    s = random.Random(semente * 977 + cx); out = []
    for _ in range(4000):
        a, d = s.uniform(0, math.tau), r * math.sqrt(s.random()); x, y = int(cx + math.cos(a) * d), int(cy + math.sin(a) * d)
        if not solto(x, y, chars) or any(math.hypot(x - i, y - j) < dist for i, j in out + ruim) or (397 <= x <= 441 and 530 <= y <= 584): continue
        out.append((x, y))
        if len(out) == n: break
    assert len(out) == n, (cx, cy, len(out)); return out
sp = ler("spawns.json")
def bicho(tipo, lugares, niveis, elite=False):
    for k, (x, y) in enumerate(lugares): sp.append({"tipo": tipo, "pos": [x + .5, y + .5], "elite": elite, "respawn": 25.0, "nivel": niveis[k % len(niveis)]})
roch = [(x, y) for x, y in espalha(385, 533, 9, 12, 2.6, ".r:,", 2)]; ruim += roch
arv = [(x, y) for x, y in espalha(403, 519, 10, 9, 3, ".f", 3)]; ruim += arv
bicho("rato", espalha(391, 547, 8, 9, 3, ".f:,r", 4), [1, 1, 2]); bicho("cobra", espalha(384, 551, 8, 4, 4, ".f:,", 5), [2, 3]); bicho("aranha_jovem", espalha(388, 566, 8, 6, 4, ".f:,", 6), [2, 3])
bicho("slime_verde", espalha(446, 528, 8, 5, 3.5, ".f:,", 7), [1, 2]); bicho("bandido_novato", espalha(419, 510, 11, 6, 3, ".f:,", 8), [3, 4])
gravar("spawns.json", sp, modo_de("spawns.json"))
gravar("rochas.json", ler("rochas.json") + [["cobre", x + .5, y + .5] for x, y in roch], modo_de("rochas.json"))
gravar("arvores.json", ler("arvores.json") + [["salgueiro", x + .5, y + .5] for x, y in arv], modo_de("arvores.json"))
# cardumes: [água x, água y, margem x, margem y]
margens = []
for y in range(536, 553):
    for x in range(445, 466):
        if G[y][x] in ",=." and G[y][x + 1] == "~" and G[y][x + 2] == "~": margens.append([x + 2.0 if G[y][x + 2] == "~" else x + 1.5, y + .5, x + .5, y + .5])
pesq = ler("pesqueiros.json"); print("margens", len(margens), pesq[0])
pesq.append({"n": 4, "peixes": ["lambari"], "pts": [[int(a) + .5, b, m, n] for a, b, m, n in margens]})
gravar("pesqueiros.json", pesq, modo_de("pesqueiros.json"))
col = ler("colmeias.json"); col.append([1] + c["vila"]["colmeia"]); gravar("colmeias.json", col, modo_de("colmeias.json"))

# ---------------------------------------------------------------- região
co = ler("continente.json"); co["zonas"].append(NOME); letra = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghij"[len(co["zonas"]) - 1]
gr = [list(l) for l in co["grade"]]
for y in range(CY - 52, min(H, CY + 52)):
    for x in range(CX - 54, min(W, CX + 54)):
        if G[y][x] != "~": gr[y][x] = letra
co["grade"] = ["".join(l) for l in gr]; gravar("continente.json", co, modo_de("continente.json"))
nz = ler("niveis_zonas.json"); nz[NOME] = [1, 4]; gravar("niveis_zonas.json", nz, modo_de("niveis_zonas.json"))
open(D + "maps/mundo.txt", "w", encoding="utf-8", newline="\n").write("\n".join("".join(l) for l in G) + "\n")
for y in range(CY - 48, min(H, CY + 48), 2): print("".join(G[y][x] for x in range(CX - 52, CX + 53)))
