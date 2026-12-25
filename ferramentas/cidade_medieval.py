"""Redesenha a cidade: muralha maior com torres, castelo murado, bairros, feira, porto, arena e fazendas do lado de fora.
Parte sempre do mapa guardado no commit ORIGEM, então pode rodar de novo (mas apaga o que o editor de mapas tiver mudado depois).
  python ferramentas/cidade_medieval.py            (rodar na pasta do projeto)"""
import json, random, subprocess, collections, math

ORIGEM = "06a94c11"
D = "godot/data/"
rnd = random.Random(25)


def antigo(nome): return subprocess.check_output(["git", "show", ORIGEM + ":" + D + nome]).decode("utf-8")
def gravar(nome, dado, compacto=False):
    txt = json.dumps(dado, ensure_ascii=False, separators=(",", ":")) if compacto else json.dumps(dado, ensure_ascii=False, indent=1)
    open(D + nome, "w", encoding="utf-8", newline="\n").write(txt + "\n")


G = [list(l) for l in antigo("maps/mundo.txt").split("\n") if l.strip()]
W, H = len(G[0]), len(G)
X0, Y0, X1, Y1 = 222, 296, 318, 372                                  # linha da muralha
CIDADE = (223, 297, 95, 75)


def por(x, y, w, h, c):
    for j in range(y, y + h):
        for i in range(x, x + w): G[j][i] = c
def rua(x, y, w, h, c="#"): por(x, y, w, h, c)
def borda(x, y, w, h, c, chance=.35):
    """Beirada irregular em volta de um retângulo (para a rua não acabar numa linha reta)."""
    for j in range(y - 1, y + h + 1):
        for i in range(x - 1, x + w + 1):
            if (j in (y - 1, y + h) or i in (x - 1, x + w)) and G[j][i] in ".f:" and rnd.random() < chance: G[j][i] = c


# ---------------------------------------------------------------- terreno limpo
velho = {(x, y): G[y][x] for y in range(H) for x in range(W)}
por(X0 - 3, Y0 - 1, X1 - X0 + 7, Y1 - Y0 + 5, ".")
for y in range(Y0 - 1, Y1 + 4):                                      # fora do muro, a leste, fica o que havia
    for x in range(X1 + 2, X1 + 5): G[y][x] = velho[(x, y)] if velho[(x, y)] not in "RrMQI#" else "."
for y in range(373, 403):                                            # campos do sul (a lagoa do canto fica)
    for x in range(222, 302):
        if G[y][x] != "~": G[y][x] = "."
for y in range(296, 334):                                            # encosta de pedra a oeste da muralha
    for x in range(214, X0 - 1):
        if G[y][x] == "R" and x > X0 - 4: G[y][x] = "r"

# ---------------------------------------------------------------- ruas
rua(287, 280, 4, 52); borda(287, 297, 4, 34, ":")                     # avenida do norte
rua(292, 341, 40, 4); rua(200, 335, 64, 4)                           # avenidas do leste e do oeste
rua(262, 346, 4, 45); borda(262, 373, 4, 18, ":", .6)                 # avenida do sul, até as fazendas
rua(264, 329, 29, 18); borda(264, 329, 29, 18, ":")                   # praça da feira
rua(254, 339, 10, 9); borda(254, 339, 10, 9, ":")                     # praça do portal
rua(255, 328, 10, 3)
rua(236, 324, 4, 12)                                                 # do castelo à avenida
rua(226, 314, 25, 4); rua(233, 312, 10, 12)                          # pátio do castelo
rua(255, 305, 32, 3, "#"); borda(255, 305, 32, 3, ":")               # rua dos sábios
rua(255, 316, 32, 3, ":")                                            # travessa do correio
rua(292, 306, 24, 3); borda(292, 306, 24, 3, ":")                    # rua dos ofícios
rua(292, 317, 24, 3, ":"); rua(292, 328, 24, 3)                       # travessa do alfaiate e rua do mercador
rua(292, 338, 24, 3)
rua(290, 345, 3, 26, ":"); rua(266, 357, 26, 3, ":"); rua(292, 361, 24, 2, ":"); rua(292, 369, 24, 2, ":"); rua(266, 368, 26, 2, ":"); rua(305, 354, 12, 3)
rua(224, 347, 39, 3, ":"); rua(224, 361, 39, 3, ":"); rua(239, 350, 3, 11, ":")      # moradas
rua(224, 333, 12, 2, ":"); rua(240, 333, 13, 2, ":")
rua(276, 293, 12, 3, ":"); por(293, 283, 21, 3, "~"); rua(292, 286, 21, 9); borda(292, 286, 21, 9, ":")        # cais
rua(207, 333, 14, 8, ":")
for y in range(373, 402):                                            # estrada de terra do sul e das fazendas
    for x in range(228, 300):
        if 383 <= y <= 385 or 250 <= x <= 252 or (y == 374 and x < 290) or (y in (392, 393) and 262 <= x <= 297): G[y][x] = ":"
por(299, 356, 6, 1, "."); por(293, 347, 12, 13, ","); borda(293, 347, 12, 13, ",", .5)   # areia da arena
por(229, 366, 8, 3, "~"); por(230, 365, 6, 1, "~"); por(231, 369, 5, 1, "~")              # lago das moradas
por(286, 360, 4, 7, "f"); por(254, 351, 1, 1, ".")

# cais de madeira dentro do lago
for x0, y0, w, h in ((302, 279, 2, 7), (308, 277, 2, 9), (302, 279, 4, 1), (308, 277, 4, 1)): por(x0, y0, w, h, "=")

# ---------------------------------------------------------------- muralha, torres e portões
def muro(x, y, w, h): por(x, y, w, h, "M")
def torre(cx, cy): por(cx - 1, cy - 1, 3, 3, "Q")
muro(X0, Y0, X1 - X0 + 1, 1); muro(X0, Y1, X1 - X0 + 1, 1); muro(X0, Y0, 1, Y1 - Y0 + 1); muro(X1, Y0, 1, Y1 - Y0 + 1)
muro(253, Y0, 1, 30); muro(X0, 325, 32, 1)                            # castelo
PORTOES = [([287, 296, 4, 1], [0, 1]), ([318, 341, 1, 4], [-1, 0]), ([222, 335, 1, 4], [1, 0]), ([262, 372, 4, 1], [0, -1]), ([236, 325, 4, 1], [0, -1])]
for x in (222, 238, 253, 270, 285, 292, 305, 318): torre(x, Y0)
for x in (222, 241, 260, 267, 285, 302, 318): torre(x, Y1)
for y in (311, 325, 333, 340, 356): torre(X0, y)
for y in (312, 326, 339, 346, 359): torre(X1, y)
torre(253, 325); torre(253, 311); torre(234, 325); torre(241, 325)
for (x, y, w, h), _ in PORTOES: por(x, y, w, h, "#")

# ---------------------------------------------------------------- prédios
TIPOS = json.loads(antigo("tipos_predio.json"))["tipos"]
velhos = {b["id"]: b for b in json.loads(antigo("predios.json"))}
LISTA = [  # id, tipo, aparência, x, y, giro, nome da placa, venda [preço, espaços]
    ("salao", "salao", "castelo", 229, 302, 0, "", None), ("guilda", "guilda", "guilda", 255, 320, 0, "", None), ("templo", "templo", "catedral", 270, 321, 0, "", None),
    ("casa_elyra", "casa_a", "escriba", 257, 299, 0, "", None), ("casa_zaira", "casa_b", "livraria", 267, 299, 0, "", None), ("casa_lira", "casa_a", "druida", 278, 299, 0, "", None),
    ("correio", "casa_a", "correio", 256, 310, 0, "", None), ("botica", "casinha_b", "botica", 266, 312, 0, "", None), ("joalheiro", "casinha_a", "joalheiro", 275, 312, 0, "", None),
    ("ferraria", "ferraria", "ferraria", 295, 299, 0, "", None), ("casa_12", "casa_a", "serraria", 307, 300, 0, "", None), ("casa_samira", "casa_b", "olaria", 294, 311, 0, "", None), ("casa_tarek", "casa_a", "alfaiate", 306, 311, 0, "", None),
    ("loja", "loja", "mercador", 294, 321, 0, "", None), ("casa_nadira", "casa_a", "padaria", 306, 322, 0, "", None), ("casa_9", "casa_b", "taverna", 294, 332, 0, "", None), ("estabulo", "ferraria", "estabulo", 306, 331, 0, "", None),
    ("quartel", "loja", "quartel", 306, 347, 0, "", None), ("casa_de_guilda", "guilda", "casa_de_guilda", 272, 349, 0, "", None), ("peixaria", "casinha_b", "peixaria", 295, 287, 0, "", None),
    ("casa_10", "casa_a", "cabana", 225, 341, 0, "Casa do Beco", [1500, 40]), ("casa_11", "casa_b", "chale", 234, 341, 0, "Casa do Poço", [3500, 70]), ("casa_13", "casa_b", "sobrado", 244, 341, 0, "Sobrado do Sul", [6000, 100]),
    ("casa_torre", "casinha_a", "torre_casa", 227, 328, 0, "Torre do Vigia", [12000, 140]), ("casa_mansao", "guilda", "mansao", 226, 353, 0, "Mansão do Lago", [30000, 220]),
    ("morada_ilsa", "casa_a", "casa_azul", 244, 354, 0, "", None), ("morada_caio", "casinha_b", "casebre", 253, 356, 0, "", None), ("morada_tobias", "casa_b", "casa_musgo", 241, 364, 0, "", None), ("morada_rufus", "casinha_b", "casebre", 253, 365, 0, "", None),
    ("morada_tarek", "casa_b", "casa_vinho", 294, 363, 0, "", None), ("morada_hilda", "casa_a", "casa_azul", 305, 363, 0, "", None), ("morada_marlon", "casa_b", "casa_musgo", 268, 361, 0, "", None), ("morada_bento", "casinha_b", "casebre", 279, 363, 0, "", None),
    ("morada_cecilia", "casinha_b", "casebre", 244, 328, 0, "", None), ("celeiro", "ferraria", "estabulo", 237, 387, 0, "", None)]
novos, em = [], {}
for id_, tipo, pele, x, y, giro, nome, venda in LISTA:
    t = TIPOS[tipo]; w, h = (t["h"], t["w"]) if giro else (t["w"], t["h"]); b = dict(velhos.get(id_, {})); b.update({"id": id_, "tipo": tipo, "x": x, "y": y, "w": w, "h": h, "pele": pele})
    if nome: b["nome"] = nome
    if venda: b["venda"] = {"preco": venda[0], "espacos": venda[1]}
    for j in range(y, y + h):
        for i in range(x, x + w): assert G[j][i] not in "MQI~=", (id_, i, j, G[j][i])
    por(x, y, w, h, "I"); p = t["porta"]; por(int(x + p - 1), y + h, 3, 2, "#" if G[y + h + 2][int(x + p)] == "#" else ":"); novos.append(b); em[id_] = b
# caminhos da porta até a rua
for id_, x, y, w, h in (("casa_mansao", 231, 361, 3, 1), ("celeiro", 242, 394, 7, 2), ("celeiro", 247, 385, 2, 11)): por(x, y, w, h, ":")
gravar("predios.json", novos)
VAGO = collections.Counter()


def livre(x, y): return 0 <= x < W and 0 <= y < H and G[y][x] not in "~HRMQlI"


# ---------------------------------------------------------------- cidade.json
c = json.loads(antigo("cidade.json"))
c["portoes"] = [{"vao": v, "dentro": d} for v, d in PORTOES]
c["castelo"] = [221, 295, 35, 33]
OCUPA = json.load(open("ferramentas/predios3d/ocupa.json"))
objetos = []
def obj(nome, x, y, flip=False, escala=1., chao=False):
    o = OCUPA.get(nome)
    if o is None: objetos.append({"nome": nome, "x": x, "y": y, "cx": round(x - .16, 2), "cy": round(y - .16, 2), "w": .32, "h": .32, "flip": flip, "sombra": True, "escala": escala}); return
    ox, oy, w, h = o
    if flip: ox, oy, w, h = oy, ox, h, w
    ruins = [(int(x + ox + a * w), int(y + oy + b * h)) for a in (0, .5, .99) for b in (0, .5, .99) if not livre(int(x + ox + a * w), int(y + oy + b * h))]
    if not chao and ruins: print("não cabe:", nome, x, y, [round(v, 2) for v in o], ruins[:3]); return
    objetos.append({"nome": nome, "x": x, "y": y, "cx": round(x + ox, 2), "cy": round(y + oy, 2), "w": round(w, 2), "h": round(h, 2), "flip": flip, "sombra": False, "escala": escala, **({"agua": True} if chao else {})})


obj("fonte", 275, 335)                                               # a feira
for n, x, y in (("barraca_frutas", 266.2, 331.2), ("barraca_paes", 270.4, 331.2), ("barraca_pocoes", 284.2, 331.2), ("barraca_tecidos", 288.2, 331.2), ("barraca_peixe", 266.2, 342.6), ("barraca_armas", 272.4, 342.6)): obj(n, x, y)
obj("carroca_feira", 288.6, 335.6); obj("mural", 268.4, 328.2); obj("mural", 257.2, 329.6); obj("placa_rua", 291.4, 339.4); obj("placa_rua", 263.4, 339.0); obj("placa_rua", 286.2, 308.4); obj("caixa_correio", 263.3, 316.0); obj("caixa_correio", 283.2, 328.6)
for x, y in ((273.2, 335.4), (273.2, 338.0)): obj("banco_praca", x, y, True)
for x, y in ((279.6, 333.4), (275.4, 340.2)): obj("banco_praca", x, y)
for x, y in ((264.6, 334.8), (264.6, 340.6), (291.6, 333.2), (281.6, 344.6)): obj("canteiro", x, y, x < 266 or x > 290)
for x, y in ((269.2, 329.0), (281.4, 329.0), (253.8, 328.2), (286.0, 299.0), (291.4, 299.0), (286.0, 325.2), (291.4, 325.2), (235.2, 320.2), (240.2, 320.2), (235.2, 328.4), (240.2, 328.4), (272.2, 358.2), (283.4, 358.2)): obj("estandarte_rua", x, y)
obj("poco_pedra", 247.6, 351.0); obj("poco_pedra", 313.2, 314.2); obj("poco_pedra", 283.4, 309.2)
for x, y in ((226.4, 319.2), (246.2, 319.2), (226.4, 311.6), (247.4, 311.6)): obj("canteiro", x, y)
obj("armas_arena", 243.4, 313.0); obj("lenha", 314.4, 305.2) if livre(315, 306) else None
obj("lenha", 256.2, 361.0); obj("varal", 250.8, 351.6); obj("varal", 300.6, 359.6)
obj("canteiro", 232.6, 349.9); obj("canteiro", 252.4, 345.6); obj("banco_praca", 235.6, 364.2); obj("banco_praca", 231.4, 364.0); obj("banco_praca", 286.4, 358.2); obj("canteiro", 285.8, 368.4); obj("canteiro", 267.8, 326.2) if livre(268, 326) and livre(269, 326) else None
obj("feno", 303.8, 334.2); obj("feno", 315.0, 336.0)
for i in range(6): obj("arena_x", 293 + i * 2, 346.5); obj("arena_x", 293 + i * 2, 359.0) if i not in (3,) else None      # arena
for q in ((292.5, 346.5), (305.0, 346.5), (292.5, 359.0), (305.0, 359.0)): obj("arena_quina", *q)
for i in range(6): obj("arena_y", 292.5, 347 + i * 2); obj("arena_y", 305.0, 347 + i * 2) if i not in (4,) else None
obj("armas_arena", 302.0, 361.4); obj("armas_arena", 313.4, 354.8)
obj("redes", 303.0, 287.6); obj("barraca_peixe", 305.6, 288.4); obj("lenha", 310.0, 291.2)
objetos += [{"nome": n, "x": x, "y": y, "cx": x, "cy": y, "w": 1, "h": 1, "flip": False, "sombra": False, "escala": 1., "chao": True} for n, x, y in (("pier_a", 302, 279), ("pier_b", 308, 277))]
obj("barco", 297.6, 282.0, chao=True); obj("barco", 304.6, 283.0, chao=True); obj("barco_vela", 310.6, 280.0, chao=True); obj("barco", 303.6, 276.0, chao=True)
obj("placa_rua", 286.0, 293.0); obj("placa_rua", 266.4, 376.2); obj("moinho", 253.4, 376.6)
for x, y in ((233.6, 388.4), (233.8, 391.6), (250.6, 389.2), (258.2, 386.6)): obj("feno", x, y)
obj("carroca_feira", 257.8, 381.2); obj("lenha", 230.6, 386.2)
for n, x, y in (("npc_anfora", 303.4, 314.6), ("npc_anfora", 303.9, 315.2), ("npc_balde2", 249.4, 353.2), ("npc_cesto_banana", 283.6, 333.3), ("npc_cesto_batata", 275.0, 332.9), ("npc_caixote", 301.6, 290.6), ("npc_balde", 304.6, 291.6)): obj(n, x, y)
# árvores, moitas e flores nos gramados, longe de porta, rua e enfeite
verde = random.Random(7); usados = [(o["cx"] + o["w"] / 2, o["cy"] + o["h"] / 2, max(o["w"], o["h"]) / 2) for o in objetos]
sitios_ = [(231, 379, 4.6), (241, 379, 4.6), (272, 379, 4.6), (282, 379, 4.6)] + [(271 + 7 * i, 389, 3.6) for i in range(4)] + [(271.5, 286.5, 8.5)]
def cabe(x, y, perto, chars):
    return all(G[int(y) + b][int(x) + a_] in chars for a_ in (-1, 0, 1) for b in (-1, 0, 1)) and not any(math.hypot(x - u[0], y - u[1]) < u[2] + perto for u in usados) and not any(max(abs(x - q[0]), abs(y - q[1])) < q[2] for q in sitios_)
for nome, quantos, perto, chars, area in (("arvore", 46, 2.6, ".f", CIDADE), ("arvore_outono", 16, 2.6, ".f", CIDADE), ("pinheiro", 14, 2.4, ".f", (223, 297, 30, 27)), ("arbusto", 60, 1.1, ".f:MI", CIDADE), ("flores", 110, .8, ".f:", CIDADE), ("arvore", 22, 3., ".", (224, 386, 72, 15)), ("flores", 40, 1., ".", (224, 375, 74, 26)), ("arvore", 12, 2.6, ".f", (264, 275, 26, 19))):
    for _ in range(quantos * 40):
        x, y = area[0] + verde.random() * area[2], area[1] + verde.random() * area[3]
        if quantos and G[int(y)][int(x)] in ".f" and cabe(x, y, perto, chars): objetos.append({"nome": nome, "x": round(x, 2), "y": round(y, 2), "cx": round(x - (.17 if nome[0] in "ap" and nome != "arbusto" else 0), 2), "cy": round(y - (.17 if nome[0] in "ap" and nome != "arbusto" else 0), 2), "w": .34 if nome[0] in "ap" and nome != "arbusto" else .05, "h": .34 if nome[0] in "ap" and nome != "arbusto" else .05, "flip": verde.random() < .5, "sombra": False, "escala": round(verde.uniform(.85, 1.15), 2)}); usados.append((x, y, .4)); quantos -= 1
c["objetos"] = objetos
c["lampioes"] = [[x, y] for x, y in ((286.4, 301.5), (291.6, 301.5), (286.4, 311), (291.6, 311), (286.4, 320.5), (291.6, 322.5), (264.3, 331.3), (264.3, 345.4), (283.4, 341.4), (292.4, 345.6), (273.4, 333.4), (281.2, 334.4),
    (257, 308.3), (266, 308.3), (277, 308.3), (297.5, 309.3), (306.6, 309.3), (314.6, 309.3), (305, 319.8), (299, 338.3), (311, 345.4), (300, 345.4), (316.2, 345.4), (228, 334.6), (244, 334.6), (252, 339.5), (232.7, 339.6), (242.8, 347.0),
    (225.4, 350.3), (238.4, 350.4), (238.4, 360.6), (252, 360.6), (261.4, 352), (266.4, 352), (261.4, 366), (266.4, 366), (291, 357), (303.4, 361.4), (291.8, 368.8), (228, 313.4), (249, 313.4), (228, 318.4), (249, 318.4), (293.5, 293.6), (301.6, 286.5), (307.6, 286.5), (312.4, 293.4), (302.6, 293.6),
    (261.6, 376.5), (266.6, 382), (249.6, 382.5), (261.6, 388), (218.5, 334.4), (321, 340.4), (321, 345.6), (255, 341), (262.6, 347.6))]
c["guardas"] = [{"nome": "Jorge, Soldado", "rota": [[256, 306.5], [285, 306.5], [288, 317.5], [257, 317.5]], "face": "S"}, {"nome": "Marcos, Soldado", "rota": [[228, 315.5], [249, 315.5], [249, 317], [228, 317]], "face": "N"},
    {"nome": "Tiago, Cabo", "rota": [[286.3, 294.3]], "face": "S"}, {"nome": "Bruno, Soldado", "rota": [[320.4, 340.2]], "face": "S"}, {"nome": "Helena, Sargento", "rota": [[293, 307.5], [314, 307.5], [314, 318.4], [293, 318.4]], "face": "S"},
    {"nome": "Valéria, Tenente", "rota": [[235.4, 316.5], [235.4, 319.4]], "face": "N"}, {"nome": "Otávio, Tenente", "rota": [[240.8, 323.2]], "face": "N"}, {"nome": "Davi, Soldado", "rota": [[294, 292.9], [311, 293.9]], "face": "S"},
    {"nome": "Lúcia, Cabo", "rota": [[320.4, 345.8]], "face": "S"}, {"nome": "Renan, Sargento", "rota": [[219.6, 339.6]], "face": "S"}, {"nome": "Sérgio, Soldado", "rota": [[261.4, 374.4]], "face": "S"}, {"nome": "Íris, Cabo", "rota": [[219.6, 334.2]], "face": "S"},
    {"nome": "Caetano, Mestre de Armas", "rota": [[307.4, 356.4]], "face": "S"}]
c["viajante"] = [[288.8, 290], [288.8, 330.4], [282.8, 330.4], [282.8, 343.2], [315, 343.2], [282.8, 343.2], [282.8, 330.4], [288.8, 330.4]]
c["pescador"] = [305.4, 279.6]
c["bonecos"] = [[244.6, 316.4], [308.6, 357.8], [311.4, 357.8]]
c["praca"] = {"centro": [284.4, 337.6], "avenida": 289, "caminho": [[288.8, 330.4], [284.4, 337.6]]}
c["plantacao"] = [231, 379]; c["plantacoes"] = [[231, 379], [241, 379], [272, 379], [282, 379]]
c["criadouro"] = [271, 389]; c["criadouros"] = [[271, 389], [278, 389], [285, 389], [292, 389]]
c["cemiterio"] = [271.5, 286.5]
c["runas"] = {"agua": [291.4, 283.4], "terra": [281.4, 281.9], "raio": [292.4, 276.8], "vento": [287.1, 275.6], "natureza": [283.6, 279.4], "gelo": [295.4, 276.2], "fogo": [285.0, 277.3], "lava": [281.6, 277.4]}
c["portal"] = [257.5, 343.5]

# moradores: quem fica dentro de casa anda junto com ela
def anda(id_, pos): a, b = velhos[id_], em[id_]; return [round(b["x"] + pos[0] - a["x"], 2), round(b["y"] + pos[1] - a["y"], 2)]
for m in c["moradores"]:
    if m.get("casa") and m.get("pos"): m["pos"] = anda(m["casa"], m["pos"])
ROTAS = {"Caio, o Lenhador": [[263, 349], [263, 370], [276, 369], [263, 369]], "Rufus, o Lenhador": [[291.4, 349], [291.4, 369.8], [303, 369.8], [291.4, 369.8]], "Ilsa, a Lavadeira": [[226, 348.4], [246, 348.4], [246, 351.6], [246, 348.4]]}
for m in c["moradores"]:
    if m["nome"] in ROTAS: m["rota"] = ROTAS[m["nome"]]
def novo(nome, modelo, casa=None, rota=None):
    d = {"nome": nome, "modelo": modelo}
    if casa: d["casa"] = casa
    else: d["rota"] = rota
    c["moradores"].append(d)
novo("Selene, a Boticária", "sacerdotisa", "botica"); novo("Rubi, a Joalheira", "vendedora", "joalheiro"); novo("Anselmo, o Carteiro", "viajante", "correio"); novo("Iara, a Peixeira", "aguadeira", "peixaria"); novo("Breno, o Cavalariço", "carregador", "estabulo")
novo("Lívia, a Feirante", "vendedora", rota=[[267.4, 333.6], [271.6, 333.6]]); novo("Matias, o Feirante", "fregues", rota=[[285.4, 333.6], [289.4, 333.6]]); novo("Olavo, o Moleiro", "carregador", rota=[[251.5, 382], [251.5, 376]])
c["dorme"] = {"Caio, o Lenhador": "morada_caio", "Zaira, a Aguadeira": "casa_zaira", "Samira, a Oleira": "casa_samira", "Tarek, o Carregador": "morada_tarek", "Aveline, a Druida": "casa_lira", "Dona Hilda, a Cozinheira": "morada_hilda", "Tobias, o Lenhador": "morada_tobias",
    "Rufus, o Lenhador": "morada_rufus", "Ilsa, a Lavadeira": "morada_ilsa", "Lívia, a Feirante": "morada_bento", "Matias, o Feirante": "morada_marlon", "Olavo, o Moleiro": "celeiro", "Breno, o Cavalariço": "estabulo"}
gravar("cidade.json", c)

# ---------------------------------------------------------------- zonas, portal, monstros e chefes fora da cidade
k = json.loads(antigo("continente.json")); Z = [list(l) for l in k["grade"]]
for y in range(Y0 - 2, 403):
    for x in range(X0 - 3, X1 + 5 if y < 375 else 301): Z[y][x] = "B"
k["grade"] = ["".join(l) for l in Z]; gravar("continente.json", k, True)
il = json.loads(antigo("ilhas.json")); il["portal_cidade"] = c["portal"]; gravar("ilhas.json", il)


def proibido(p): return X0 - 8 <= p[0] <= X1 + 5 and Y0 - 4 <= p[1] <= 408 and not (p[1] > 376 and p[0] > 306)
VZ = k_velha = json.loads(antigo("continente.json"))["grade"]
sp = json.loads(antigo("spawns.json")); ocup = [s["pos"] for s in sp if not proibido(s["pos"])]


def muda(p, minimo=6., raio=95):
    """Lugar novo na mesma área do mundo, perto do antigo e longe dos outros."""
    z = VZ[int(p[1])][int(p[0])]
    while minimo > 1.5:
        melhor = None
        for _ in range(2600):
            q = (p[0] + rnd.uniform(-raio, raio), p[1] + rnd.uniform(-raio, raio)); x, y = int(q[0]), int(q[1])
            if not (0 < x < W - 1 and 0 < y < H - 1) or proibido((x, y)) or VZ[y][x] != z or G[y][x] in "#=" or not all(livre(x + a, y + b) for a in (-1, 0, 1) for b in (-1, 0, 1)): continue
            if any((x - o[0]) ** 2 + (y - o[1]) ** 2 < minimo * minimo for o in ocup): continue
            d = math.hypot(x - p[0], y - p[1])
            if melhor is None or d < melhor[0]: melhor = (d, x, y)
        if melhor: q = [melhor[1] + .5, melhor[2] + .5]; ocup.append(q); return q
        minimo -= 1.
    raise SystemExit("sem lugar para %s" % (p,))


n = 0
for s in sp:
    if proibido(s["pos"]): s["pos"] = muda(s["pos"]); n += 1
gravar("spawns.json", sp)
r = json.loads(antigo("regioes.json")); q = 0
for a in r:
    for b in a.get("chefes", []):
        if proibido(b["pos"]): b["pos"] = muda(b["pos"], 9.); q += 1
gravar("regioes.json", r); a = json.loads(antigo("acampamentos.json"))
for t in a:
    if t.get("pos") and proibido(t["pos"]): t["pos"] = muda(t["pos"], 9.); q += 1
gravar("acampamentos.json", a)
for nome, i in (("rochas.json", 1), ("arvores.json", 1), ("colmeias.json", 1)):
    d = json.loads(antigo(nome)); m = 0
    for e in d:
        if proibido((e[i], e[i + 1])) or not livre(int(e[i]), int(e[i + 1])): e[i:i + 2] = muda([e[i], e[i + 1]], 4.); m += 1
    if m: gravar(nome, d); print(nome, m, "mudados")
open(D + "maps/mundo.txt", "w", encoding="utf-8", newline="\n").write("\n".join("".join(l) for l in G) + "\n")

# ---------------------------------------------------------------- conferência
ini = (274, 330); vis = {ini}; fila = collections.deque([ini]); solido = set()
for o in objetos:
    for y in range(int(o["cy"] * 4), int((o["cy"] + o["h"]) * 4) + 1):
        for x in range(int(o["cx"] * 4), int((o["cx"] + o["w"]) * 4) + 1): solido.add((x, y))
while fila:
    x, y = fila.popleft()
    for q_ in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
        if q_ not in vis and livre(*q_) and not all((q_[0] * 4 + i, q_[1] * 4 + j) in solido for i in (1, 2) for j in (1, 2)): vis.add(q_); fila.append(q_)
ruim = 0
for b in novos:
    p = TIPOS[b["tipo"]]["porta"]; f = (int(b["x"] + p), b["y"] + b["h"])
    if f not in vis: print("porta sem caminho:", b["id"], f, G[f[1]][f[0]]); ruim += 1
for nome, l in [("lampião", c["lampioes"])] + [(g["nome"], g["rota"]) for g in c["guardas"]] + [(m["nome"], m["rota"]) for m in c["moradores"] if "rota" in m] + [("viajante", c["viajante"]), ("pescador", [c["pescador"]]), ("portal", [c["portal"]]), ("runas", list(c["runas"].values()))]:
    for p in l:
        if (int(p[0]), int(p[1])) not in vis: print("inalcançável:", nome, p, G[int(p[1])][int(p[0])]); ruim += 1
print(n, "monstros e", q, "chefes mudados de lugar;", len(novos), "prédios;", len(objetos), "objetos;", "RUIM %d" % ruim if ruim else "OK")
