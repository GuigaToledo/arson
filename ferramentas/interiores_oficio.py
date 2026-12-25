#!/usr/bin/env python3
"""Arruma o interior de cada casa conforme o ofício: python ferramentas/interiores_oficio.py [prévia.jpg] (rodar em arson-servidor).
Escreve "moveis", "luzes", "npc" e "bancadas" em godot/data/predios.json (o editor de mapas mexe nos mesmos campos) e o lugar de quem atende em cidade.json.
Medidas em tiles a partir do canto de trás. Peça com "v" no fim fica encostada na parede da esquerda (desenho espelhado)."""
import json, os, sys
G = "godot/"; J = lambda p: json.load(open(G + p, encoding="utf8"))
TAM = json.load(open("ferramentas/predios3d/moveis_tam.json")); ANC = J("assets/objetos/ancoras.json"); TIPOS = J("data/tipos_predio.json")["tipos"]
LIVRE = {"cadeira", "banqueta", "tapete_g", "tapete_p", "pele_urso", "palha_chao", "quadro", "mapa", "arreios", "ervas", "balde", "estandarte"}
PISO = {"tapete_g", "tapete_p", "pele_urso", "palha_chao"}
P = lambda t: [q.strip() for q in t.replace("\n", ";").split(";") if q.strip()]
FERR = dict(m=P("forja .5 .3; bigorna .6 3.0; tina 2.5 1.8; mesa_trabalho 3.6 .3; armas 5.2 .3; bau 2.5 .3; balcao_x 3.3 3.5; minerio .5 4.2; lenha .45 5.4; barril 1.6 5.5; armadura 8.0 2.2; armadura 8.0 3.1; caixotes 7.7 4.3; barril 8.2 5.8; barril 8.2 6.25"),
    b={"joalheria": [6.96, .3]}, luz=[(1.3, 1.2, "fogo"), (6, 3, "sala")], npc=(4.2, 2.9))
TECE = dict(m=P("armario .6 .3; balcao_x 1.9 2.8; penteadeira .35 3.0 v; bau 6.0 1.6; roupas .4 4.6; tapete_p 4.6 3.9; candelabro 4.5 5.1"), b={"tear": [2.24, .49], "corte": [4.4, .44]}, luz=[(1.2, 1.3, "sala"), (4.5, 3.4, "sala")], npc=(2.6, 2.1))
SERR = dict(m=P("lenha .4 .35; lenha 1.35 .35; lenha .35 1.2 v; lenha .35 2.2 v; ferramentas_campo .3 3.3 v; balcao_x 2.0 2.7; barris 5.2 2.2; mesa_trabalho 4.8 3.9; bau .5 5.1; barril 6.2 5.2"), b={"marcenaria": [2.9, .4], "curtume": [4.8, .4]}, luz=[(1.2, 1.5, "sala"), (5, 3, "sala")], npc=(3.0, 2.2))
PEIX = dict(m=P("rede_pesca .4 .3; fogao 2.2 .3; barris 3.2 .3; mesa_cozinha 4.35 1.1; peixes 1.5 1.75; tina .4 1.9; barril .4 3.1; caixotes 4.6 2.7"), luz=[(2.6, 1.1, "fogo"), (4, 2, "sala")], npc=(2.4, 1.35))
JOAL = dict(m=P("cofre 2.3 .3; estante 3.2 .3; vitrine 1.7 1.7; vitrine .3 1.7 v; candelabro 4.25 1.1; tapete_p 3.6 2.4; vaso 4.3 3.2"), b={"joalheria": [.4, .3]}, luz=[(1.2, 1.1, "sala"), (3.6, 1.6, "sala")], npc=(2.4, 1.3))
CASA = {
 "ferraria": FERR, "vila_ferraria": FERR, "casa_tarek": TECE, "vila_tecelagem": {**TECE, "b": {**TECE["b"], "curtume": [4.4, 2.3]}}, "casa_12": SERR, "vila_serraria": SERR, "peixaria": PEIX, "vila_peixaria": PEIX, "joalheiro": JOAL, "vila_joalheiro": JOAL,
 "casa_elyra": dict(m=P("estante 2.1 .3; estante 3.2 .3; estante 4.3 .3; estante 5.4 .3; estante .3 1.4 v; estante .3 2.5 v; estante .3 3.6 v; balcao_x 1.9 2.5; mesa_livros 5.0 1.6; cadeira 5.5 2.4; globo 5.9 3.2; mesa_livros 4.9 4.6; candelabro 1.0 5.0; bau 5.9 3.9"),
    b={"escrita": [.3, .3]}, luz=[(3.2, 1.4, "sala"), (5.3, 3.8, "sala")], npc=(2.8, 1.9)),
 "casa_zaira": dict(m=P("estante 2.2 .3; estante 3.3 .3; estante 4.4 .3; armario 6.0 .3; tina .4 2.0; tina .4 3.1; balcao_x 2.2 2.6; mesa_livros 5.6 2.2; pacotes 6.5 3.6; caixotes .4 4.6; tapete_p 3.2 3.6; barril 7.2 5.2"),
    b={"livraria": [.3, .3]}, luz=[(3, 1.5, "sala"), (6, 3.5, "sala")], npc=(3.2, 2.1)),
 "casa_lira": dict(m=P("lareira .4 .3; ervas 1.9 .3; estante 3.5 .3; ervas .3 1.2 v; caldeirao .5 2.6; balcao_x 2.1 2.7; poleiro 5.7 2.0; pele_urso 4.6 3.3; vaso .4 4.0; vaso .4 4.6; vaso .4 5.2; alambique 4.9 4.7; vaso 6.2 3.6"),
    b={"uniao": [4.8, .4]}, luz=[(1.0, 1.0, "fogo"), (4, 3, "sala")], npc=(3.0, 2.2)),
 "correio": dict(m=P("escaninhos .5 .3; escaninhos 2.2 .3; mural_rotas 3.9 .3; poleiro 5.8 .5; balcao_x 2.0 2.4; pacotes .4 1.7 v; sacos .4 3.0 v; caixotes 5.6 2.0; pacotes 5.6 3.2; banco_p 5.0 4.6; tapete_p 2.8 3.6; vaso .4 5.2; vaso 6.2 5.2"), luz=[(2.2, 1.3, "sala"), (5, 3.4, "sala")], npc=(3.0, 1.9)),
 "botica": dict(m=P("garrafas .4 .3; alambique 2.2 .3; potes 3.9 .3; ervas .3 .9 v; balcao_x 1.6 1.75; caldeirao 4.6 1.2; vitrine 4.1 2.8; vaso .4 3.2; barril .4 2.6"), luz=[(1.4, 1.1, "sala"), (4.6, 2.0, "sala")], npc=(2.6, 1.3)),
 "casa_samira": dict(m=P("forno_barro .4 .35; potes 2.0 .3; potes 3.7 .3; despensa 5.5 .3; torno 2.6 1.5; torno 4.3 1.5; potes .3 2.1 v; balcao_x 2.2 3.0; tina 6.7 1.2; sacos .4 4.0; caixotes 6.6 2.7; vaso .4 5.2; vaso 1.0 5.2; bau 6.9 4.6; barril 6.3 5.2"), luz=[(1.2, 1.4, "fogo"), (5, 3, "sala")], npc=(3.5, 2.6)),
 "loja": dict(m=P("despensa .5 .3; prateleira 1.95 .3; garrafas 3.4 .3; estante 5.2 .3; armario 6.5 .3; cofre 7.8 .3; caixotes .4 1.5; barris .4 2.6; sacos .4 3.6; balcao_x 3.4 2.9; vitrine 6.6 1.9; vitrine 6.6 3.4; pacotes .4 4.8; bau 1.7 5.9; barril .5 6.1; vaso 8.2 5.9"), luz=[(3, 1.7, "sala"), (6.6, 3, "sala")], npc=(4.4, 2.2)),
 "casa_nadira": dict(m=P("lareira .4 .3; fogao 1.8 .3; despensa 2.8 .3; panelas 4.1 .3; bau 5.8 .3; sacos .4 1.4; graos .35 2.5 v; mesa_cozinha 4.8 1.3; balcao_x 1.9 2.7; mesa 5.2 2.9; barril .4 4.5; lenha .4 5.2; mesa_redonda 5.1 4.3; banqueta 4.75 4.6; banqueta 6.15 4.6"), luz=[(1.0, 1.0, "fogo"), (4.5, 2.6, "sala")], npc=(2.9, 2.2)),
 "casa_9": dict(m=P("garrafas .5 .3; garrafas 2.2 .3; barris 4.0 .3; lareira 5.8 .3; fogao .35 .9 v; bar 1.5 1.6; banqueta 1.7 2.35; banqueta 2.4 2.35; banqueta 3.1 2.35; mesa_redonda 5.7 1.7; banqueta 5.35 2.0; banqueta 6.75 2.0; mesa_redonda 5.7 3.8; banqueta 5.35 4.1; banqueta 6.75 4.1; banqueta 6.0 4.85; mesa_redonda .9 3.8; banqueta .5 4.1; banqueta 1.95 4.1; trofeus .3 2.1 v; bau .4 5.3; barril 7.2 5.2"), luz=[(6.4, 1.0, "fogo"), (2, 2.4, "sala")], npc=(2.6, 1.2)),
 "estabulo": dict(m=P("palha_chao .5 .5; palha_chao 2.65 .5; palha_chao 4.8 .5; cocho .8 .3; cocho 2.95 .3; cocho 5.1 .3; baia_y .3 .3; baia_y 2.47 .3; baia_y 4.62 .3; baia_y 6.77 .3; porteira .45 2.7; porteira 2.6 2.7; porteira 4.75 2.7; selas 7.1 .3; arreios 7.3 1.1; ferramentas_campo .3 4.9 v; feno .5 3.7 v; feno 1.5 5.7; bebedouro 3.4 4.4; balde 4.7 4.7; sacos 7.7 2.4; graos 7.1 3.8; barril 8.2 5.6; balde 7.6 5.6; bau 3.0 6.1"),
    luz=[(3.6, 3.3, "sala"), (7.3, 2.2, "sala")], npc=(3.6, 3.4), ronda=[(1.4, 3.4), (3.6, 3.4), (5.75, 3.4), (6.75, 3.35), (3.6, 3.4)], bichos=[["lhama", 1.45, 1.75, 1], ["tigre", 3.6, 1.75, 2], ["cavalo", 5.75, 1.75, 3]]),
 "celeiro": dict(m=P("graos .4 .35; moega 2.4 .35; mo 3.7 .9; peneiras 5.6 .35; despensa 6.9 .3; sacos .4 1.5; sacos .4 2.4; sacos 1.5 1.5; caixotes 7.7 1.2; balcao_x 2.9 3.7; barris .4 3.7; ferramentas_campo .3 4.7 v; mesa 1.2 5.5; cadeira 2.3 5.6; cama 7.3 3.3; bau 8.0 4.5; feno 3.7 5.7"), luz=[(4.4, 1.2, "sala"), (3, 4.4, "sala")], npc=(3.9, 3.1), ronda=[(2.7, 3.1), (4.2, 3.1), (6.2, 2.6), (6.2, 1.6), (6.2, 2.6), (4.2, 3.1)]),
 "quartel": dict(m=P("beliche .4 .35; beliche 1.9 .35; armadura 3.5 .35; armas 4.3 .3; armadura 5.6 .35; mapa 6.4 .3; alvo 7.8 .35; mesa_mapa 4.0 2.0; boneco 7.6 1.9; boneco 7.6 3.3; armario .3 1.5 v; armario .3 2.6 v; mesa_longa 1.3 4.1; banco_p 1.9 3.65; banco_p 1.9 4.9; bau .5 6.1; barril 8.2 6.1; trofeus .3 3.9 v"), luz=[(4.6, 1.6, "sala"), (2.4, 4.2, "sala")], npc=(4.7, 1.6)),
 "guilda": dict(m=P("trofeus .6 .3; estante 2.6 .3; armadura 4.0 .35; estante 6.9 .3; lareira 5.2 .3; bau 8.3 .3; armas 9.2 .3; armadura 11.1 .35; trofeus .3 2.2 v; balcao_x 4.9 3.4; tapete_g 5.0 4.7; mesa_longa 1.2 3.1; banco_p 1.8 2.6; banco_p 1.8 3.9; mesa_mapa 9.2 2.3; mesa_redonda 9.4 4.7; banqueta 9.05 5.0; banqueta 10.45 5.0; banqueta 9.8 5.75; barris .5 6.8; candelabro 4.3 6.9; candelabro 7.3 6.9; vaso 11.2 7.2"), luz=[(5.8, 1.2, "fogo"), (2.4, 3.8, "sala"), (9.8, 3.8, "sala")], npc=(6.0, 2.8)),
 "casa_de_guilda": dict(m=P("trofeus .6 .3; trofeus 2.3 .3; armadura 4.2 .35; lareira 5.3 .3; armadura 6.8 .35; cofre 7.7 .3; armas 8.6 .3; mapa 10.3 .3; tapete_g 5.0 1.4; sofa 5.2 3.1; mesa_mapa 9.2 1.8; mesa_longa 1.0 3.6; banco_p 1.7 3.1; banco_p 1.7 4.4; mesa_longa 8.6 4.6; banco_p 9.3 4.1; banco_p 9.3 5.4; estante .3 1.4 v; boneco .6 6.3; barris 1.7 6.9; candelabro 4.3 6.9; candelabro 7.3 6.9; vaso 11.2 7.2"), luz=[(5.9, 1.2, "fogo"), (2.4, 3.8, "sala"), (9.8, 4, "sala")], npc=(4.3, 2.4)),
 "casa_oficios": dict(m=P("lareira .4 .3; mural_rotas 1.9 .3; escaninhos 3.7 .3; estante 5.6 .3; mapa .3 1.3 v; ferramentas_campo .3 3.0 v; balcao_x 3.0 2.3; caixotes 6.7 .5; banco_p 5.0 5.0; tapete_p 3.4 3.6; vaso 7.2 5.2; bau .4 5.0"), luz=[(1.0, 1.0, "fogo"), (4.6, 3, "sala")], npc=(3.8, 1.6)),
 "vila_escola": dict(m=P("lousa 2.2 .3; estante 4.1 .3; estante 5.2 .3; mapa 6.3 .3; globo .4 4.2; mesa_livros 2.3 1.35; carteira 1.5 2.9; carteira 2.8 2.9; carteira 5.2 2.9; carteira 6.5 2.9; carteira 1.5 4.1; carteira 5.2 4.1; carteira 6.5 4.1; estante .3 1.6 v; estante .3 2.8 v; vaso .4 5.2; vaso 7.2 5.2"), b={"livraria": [.3, .3], "uniao": [5.6, 1.4]}, luz=[(3, 1.6, "sala"), (5.5, 3.6, "sala")], npc=(4.4, 1.7)),
 "vila_salao": dict(m=P("trofeus .4 .3; lareira 3.3 .3; quadro 5.0 .3; armario 6.7 .3; mapa .3 1.2 v; mesa_longa 2.8 2.2; banco_p 3.4 1.7; banco_p 3.4 3.0; mesa_mapa 6.0 1.8; barris .5 3.5; candelabro .8 4.9; candelabro 6.8 4.9; tapete_p 3.3 4.0"), luz=[(3.9, 1.1, "fogo"), (5.5, 3.2, "sala")], npc=(5.5, 2.6)),
 "morada_ilsa": dict(m=P("lareira .4 .3; fogao 1.8 .3; despensa 2.7 .3; armario 3.9 .3; cama 5.2 .35; tina .5 1.7; tina .5 2.8; varal_p 4.9 2.3; mesa 2.4 2.2; cadeira 2.0 2.3; cadeira 3.5 2.3; tapete_p 5.3 1.4; roupas .4 4.3; bau 6.0 5.2; vaso 6.2 3.6"), luz=[(1, 1, "fogo"), (4, 2.8, "sala")]),
 "morada_caio": dict(m=P("lareira .4 .3; lenha 1.8 .3; lenha 2.75 .3; cama 4.2 .35; mesa .6 1.8; cadeira 1.7 1.9; pele_urso 3.7 1.5; ferramentas_campo .3 2.7 v; bau 5.0 3.2; barril 5.2 2.4"), luz=[(1, 1, "fogo"), (4, 2, "sala")]),
 "morada_rufus": dict(m=P("cama .4 .35; lenha 1.9 .3; lenha 2.85 .3; lareira 4.3 .3; mesa_redonda 4.3 1.7; banqueta 3.95 2.0; banqueta 5.35 2.0; pele_urso .7 1.5; trofeus .3 2.0 v; bau 5.0 3.2; barril .9 3.3"), luz=[(4.9, 1, "fogo"), (2, 2, "sala")]),
 "morada_tobias": dict(m=P("cama .4 .35; armario 2.0 .3; lenha 3.1 .3; fogao 4.6 .3; lareira 5.8 .3; mesa_redonda 2.6 2.1; banqueta 2.25 2.4; banqueta 3.65 2.4; pele_urso 5.7 1.4; lenha .35 1.8 v; lenha .35 2.8 v; barris 6.3 3.2; sofa 5.6 2.4; bau 7.0 5.1; vaso .4 5.2"), luz=[(6.4, 1, "fogo"), (3, 3, "sala")]),
 "morada_tarek": dict(m=P("cama .4 .35; armario 2.0 .3; estante 3.1 .3; fogao 4.6 .3; lareira 5.8 .3; pacotes .4 1.7; caixotes .4 2.7; sacos .4 3.8; mesa 3.0 2.2; cadeira 2.6 2.3; cadeira 4.05 2.3; caixotes 6.6 3.0; pacotes 6.5 4.2; tapete_g 5.0 1.3; bau 7.0 5.2; barril .5 5.1"), luz=[(6.4, 1, "fogo"), (3.4, 3, "sala")]),
 "morada_hilda": dict(m=P("lareira .4 .3; fogao 1.8 .3; panelas 2.7 .3; despensa 4.1 .3; cama 5.3 .35; mesa_cozinha 2.0 1.6; graos .35 1.5 v; mesa_redonda 4.6 2.6; banqueta 4.25 2.9; banqueta 5.65 2.9; barril .4 3.4; barril .4 3.9; vaso .4 5.2; bau 6.0 5.2; tapete_p 5.5 1.4"), luz=[(1, 1, "fogo"), (4, 2.8, "sala")]),
 "morada_marlon": dict(m=P("cama .4 .35; armario 2.0 .3; rede_pesca 3.0 .3; fogao 4.8 .3; lareira 5.8 .3; mesa 2.9 2.2; cadeira 2.5 2.3; cadeira 3.95 2.3; barris 6.3 2.3; caixotes 6.6 3.4; tapete_p .7 1.4; quadro .3 2.0 v; bau 7.0 5.2; vaso .4 5.2; sofa .35 3.4 v"), luz=[(6.4, 1, "fogo"), (3.4, 3, "sala")]),
 "morada_bento": dict(m=P("cama .4 .35; armario 1.9 .3; lareira 3.0 .3; estante 4.5 .3; mesa 4.2 1.6; cadeira 3.8 1.7; tapete_p .7 1.4; bau 5.0 3.2; barris .4 2.6; vaso 5.3 2.5"), luz=[(3.6, 1, "fogo"), (4.4, 2.2, "sala")]),
 "morada_cecilia": dict(m=P("lareira .4 .3; penteadeira 1.9 .3; armario 3.0 .3; cama 4.2 .35; mesa .6 1.8; cadeira 1.7 1.9; tapete_g 3.4 1.4; vaso .4 3.2; vaso 5.3 1.5; bau 5.0 3.2"), luz=[(1, 1, "fogo"), (4, 2, "sala")]),
 "vila_casa1": dict(m=P("lareira .4 .3; fogao 1.8 .3; cama 4.2 .35; ervas 2.7 .3; mesa .6 1.8; cadeira 1.7 1.9; tapete_p 4.3 1.4; vaso .4 3.2; vaso 5.3 1.5; bau 5.0 3.2"), luz=[(1, 1, "fogo"), (4, 2, "sala")]),
 "vila_casa2": dict(m=P("cama .4 .35; armario 2.0 .3; rede_pesca 3.0 .3; lareira 5.2 .3; mesa_redonda 4.4 2.0; banqueta 4.05 2.3; banqueta 5.45 2.3; barris .4 2.2; caixotes .4 3.2; pele_urso .6 1.3; bau 6.0 5.2; vaso .4 5.2"), luz=[(5.8, 1, "fogo"), (2.6, 3, "sala")]),
 "vila_casa3": dict(m=P("lareira .4 .3; fogao 1.8 .3; despensa 2.7 .3; estante 4.0 .3; cama 5.8 .35; mesa_longa 2.2 2.0; banco_p 2.8 1.55; banco_p 2.8 2.8; tapete_p 6.0 1.4; sofa .35 2.2 v; bau 7.0 5.2; vaso .4 5.2; penteadeira 6.4 3.0"), luz=[(1, 1, "fogo"), (5, 3, "sala")]),
}
QUEM = {"casa_oficios": "Otília", "casa_nadira": "Dona Berta", "casa_tarek": "Mara", "casa_zaira": "Zaira", "loja": "Nadira", "casa_samira": "Samira", "ferraria": "Borin", "casa_lira": "Aveline", "casa_elyra": "Corvin", "casa_9": "Dona Hilda", "casa_12": "Tobias"}
OUTROS = {"Joana": ("casa_tarek", (4.2, 1.8)), "Tarek": ("casa_9", (4.6, 1.6))}


def pega(t, tipo):
    q = t.split(); n = "mov_" + q[0]; w, d = TAM[n]; v = len(q) > 3; return [n, float(q[1]), float(q[2]), d if v else w, w if v else d, 0 if q[0] in LIVRE else 1] + ([0 if not v else 1] if v else [])


def confere(id_, tipo, ms, c):
    t = TIPOS[tipo]; W, H, du = t["w"], t["h"], t["porta"]; e = []; sol = [m for m in ms if m[5]]; b = [["bancada_" + k, v[0], v[1], 1.6, .8, 1] for k, v in c.get("b", {}).items()]
    for m in ms:
        if m[1] < .24 or m[2] < .24 or m[1] + m[3] > W - .24 or m[2] + m[4] > H - .22: e.append("fora " + m[0])
    todos = sol + b
    for i, a in enumerate(todos):
        for q in todos[i + 1:]:
            if a[1] < q[1] + q[3] - .03 and q[1] < a[1] + a[3] - .03 and a[2] < q[2] + q[4] - .03 and q[2] < a[2] + a[4] - .03 and "baia" not in a[0] + q[0]: e.append(a[0] + " x " + q[0])
    P_ = 10; ocup = [[False] * int(W * P_) for _ in range(int(H * P_))]; r = .20                          # anda-se da porta até onde?
    for y in range(len(ocup)):
        for x in range(len(ocup[0])):
            X, Y = (x + .5) / P_, (y + .5) / P_; ocup[y][x] = X < .27 + r or X > W - .27 - r or Y < .27 + r or (Y > H - .27 - r and abs(X - du) > .85 - r) or any(m[1] - r < X < m[1] + m[3] + r and m[2] - r < Y < m[2] + m[4] + r for m in todos)
    f = [(int(du * P_), len(ocup) - 1)]; vis = set(f)
    while f:
        x, y = f.pop()
        for a, d in ((1, 0), (-1, 0), (0, 1), (0, -1)):
            q = (x + a, y + d)
            if 0 <= q[0] < len(ocup[0]) and 0 <= q[1] < len(ocup) and q not in vis and not ocup[q[1]][q[0]]: vis.add(q); f.append(q)
    npc = c.get("npc")
    if npc and ocup[int(npc[1] * P_)][int(npc[0] * P_)]: e.append("npc dentro de móvel")
    perto = lambda x, y, d: any(((a + .5) / P_ - x) ** 2 + ((b_ + .5) / P_ - y) ** 2 < d * d for a, b_ in vis)
    if npc and not perto(npc[0], npc[1], 1.6): e.append("não chega perto de quem atende")
    for m in b:
        if not perto(m[1] + .8, m[2] + 1.0, .5): e.append("não chega na " + m[0])
    reta = lambda a, b_: all(not ocup[int((a[1] + (b_[1] - a[1]) * k / 40) * P_)][int((a[0] + (b_[0] - a[0]) * k / 40) * P_)] for k in range(41))
    ro = c.get("ronda", [])
    for a, b_ in zip(ro, ro[1:] + ro[:1]):
        if not reta(a, b_): e.append("ronda bate em móvel %s-%s" % (a, b_))
    pt = (du, H - .8); bons = [(abs(x - W * .45) + abs(y - H * .5), x, y) for x, y in (((a + .5) / P_, (b_ + .5) / P_) for a, b_ in vis) if y < H - 1.3 and .6 < x < W - .6 and all(not ocup[int((y + v) * P_)][int((x + u) * P_)] for u in (-.45, 0, .45) for v in (0, .2)) and all(reta(pt, (x + u, y + .1)) for u in (-.45, .45))]
    if bons: c["repouso"] = [round(v, 2) for v in min(bons)[1:]]
    else: e.append("sem canto de repouso")
    if len(vis) < 60: e.append("porta tapada (%d)" % len(vis))
    return e


def main():
    p = J("data/predios.json"); cid = J("data/cidade.json"); ruins = 0; por = {b["id"]: b for b in p}
    for id_, c in CASA.items():
        b = por[id_]; ms = [pega(t, b["tipo"]) for t in c["m"]]; e = confere(id_, b["tipo"], ms, c); ruins += len(e)
        if e: print(id_, b["tipo"], e)
        b["moveis"] = ms; b["luzes"] = [list(l) for l in c["luz"]]
        for k, de in (("npc", "npc"), ("bancadas", "b"), ("bichos", "bichos"), ("ronda", "ronda"), ("repouso", "repouso")):
            if de in c: b[k] = list(c[de]) if k == "npc" else c[de]
        if id_ == "celeiro": b["pele"] = "moleiro"
        if id_ in QUEM or id_ in [v[0] for v in OUTROS.values()]:
            for m in cid["moradores"]:
                n = m["nome"].split(",")[0]; onde = c["npc"] if n == QUEM.get(id_) else (OUTROS[n][1] if n in OUTROS and OUTROS[n][0] == id_ else None)
                if onde: m["pos"] = [round(b["x"] + onde[0], 2), round(b["y"] + onde[1], 2)]
    print("problemas:", ruins)
    if ruins == 0 or "--forca" in sys.argv:
        json.dump(p, open(G + "data/predios.json", "w", encoding="utf8", newline="\n"), ensure_ascii=False, indent=1); json.dump(cid, open(G + "data/cidade.json", "w", encoding="utf8", newline="\n"), ensure_ascii=False, indent=1)


if __name__ == "__main__": main()
