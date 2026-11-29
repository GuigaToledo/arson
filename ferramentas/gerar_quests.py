#!/usr/bin/env python3
"""Gera godot/data/quests.json: a cadeia de missões da Elyra (guilda). Sempre em pares:
matar N de um monstro e, em seguida, coletar M itens que esse monstro solta. Valida que cada
monstro existe, aparece no mapa (regioes.json, tabelas da vila em island.gd e chefes) e solta o item."""
import json, re, sys
G = 'godot/data'
M = json.load(open(f'{G}/monstros.json'))
S = json.load(open(f'{G}/saque.json'))
R = json.load(open(f'{G}/regioes.json'))
isl = open('godot/scripts/world/island.gd').read()

# (monstro, nível mínimo do jogador, quantos matar, item, quantos coletar)
CADEIA = [
    ('rato', 1, 8, 'rabo_rato', 6), ('cobra', 2, 8, 'pele_cobra', 6), ('aranha_jovem', 3, 10, 'seda_fina', 6),
    ('bandido_novato', 4, 10, 'faca_enferrujada', 6), ('slime_agua', 5, 12, 'gosma_azul', 8), ('goblin', 6, 12, 'orelha_goblin', 8),
    ('esqueleto', 7, 12, 'osso', 10), ('morcego', 8, 12, 'asa_morcego', 8), ('lobo', 9, 12, 'pele_lobo', 6),
    ('bandido', 10, 12, 'pano_rasgado', 10), ('troll_jovem', 12, 10, 'couro_troll', 6), ('zumbi', 13, 12, 'carne_podre', 10),
    ('fantasma', 14, 10, 'ectoplasma', 6), ('aranha', 16, 10, 'seda_aranha', 8), ('esqueleto_guerreiro', 17, 12, 'cranio', 4),
    ('lobo_caverna', 19, 12, 'presa_lobo', 6), ('onca', 21, 10, 'pele_onca', 5), ('orc', 23, 12, 'dente_orc', 8),
    ('orc_xama', 25, 10, 'penas_xama', 6), ('necromante', 26, 8, 'pano_sombrio', 6), ('urso', 28, 8, 'garra_urso', 5),
    ('troll_caverna', 30, 8, 'dente_troll', 6), ('ciclope_jovem', 32, 8, 'lasca_pedra', 12), ('aranha_gigante', 34, 8, 'glandula_veneno', 5),
    ('ciclope', 36, 6, 'lasca_pedra', 12),
    # dragões: encosta do Vulcão Rubro e os dois chefes
    ('dragao_filhote', 40, 6, 'garra_dragao', 5), ('dragao_cinzento', 43, 6, 'escama_cinzenta', 5),
    ('dragao_rubro', 46, 1, 'escama_dragao', 1), ('dragao_magma', 48, 5, 'escama_magma', 4),
    ('dragao_obsidiana', 52, 4, 'obsidiana_negra', 3), ('ignarion', 56, 1, 'coracao_vulcao', 1),
]
if len(sys.argv) > 1 and sys.argv[1] == '--extra':
    pass

# monstros que aparecem no mapa
no_mapa = set()
for r in R:
    for tab in r.get('tabela', {}).values():
        no_mapa |= set(tab)
    for c in r.get('chefes', []):
        no_mapa.add(c['tipo'])
for arr in re.findall(r't = \[((?:"\w+",? ?)+)\]\[', isl):
    no_mapa |= set(re.findall(r'"(\w+)"', arr))
no_mapa |= {'golem', 'cultista'}  # rochas ao norte da vila (ch == "r")

erros = []
Q = []
for mon, lv, n_m, item, n_c in CADEIA:
    if mon not in M: erros.append(f'{mon}: não existe em monstros.json'); continue
    if mon not in no_mapa: erros.append(f'{mon}: não aparece no mapa')
    if item not in S: erros.append(f'{item}: não existe em saque.json')
    ch = dict((a, b) for a, b in M[mon].get('saque', [])).get(item)
    if ch is None: erros.append(f'{mon} não solta {item}')
    nome = M[mon]['name']
    xp = M[mon]['xp']
    ouro = M[mon]['gold'][1]
    Q.append({'tipo': 'matar', 'monstro': mon, 'min': lv, 'qtd': n_m,
              'titulo': f'Caçada: {nome}', 'xp': round(xp * n_m * 1.5), 'ouro': n_m * ouro})
    Q.append({'tipo': 'coletar', 'monstro': mon, 'item': item, 'min': lv, 'qtd': n_c,
              'titulo': f'Coleta: {S[item]["nome"]}', 'xp': round(xp * n_c / max(ch or 0.3, 0.05) * 0.5),
              'ouro': n_c * S[item]['preco'] * 2 + ouro})
if erros:
    print('\n'.join(erros)); sys.exit(1)
json.dump(Q, open(f'{G}/quests.json', 'w'), ensure_ascii=False, indent=1)
print('ok', len(Q), 'missões; monstros distintos:', len({q['monstro'] for q in Q}))
