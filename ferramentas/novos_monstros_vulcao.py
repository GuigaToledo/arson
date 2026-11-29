#!/usr/bin/env python3
"""Dragões e boss do Vulcão Rubro + materiais de saque. Idempotente.
Todos usam o sprite 3D do dragão com uma 'tinta' diferente. Atributos pelas fórmulas de Rules."""
import json, copy
G = 'godot/data'
M = json.load(open(f'{G}/monstros.json')); S = json.load(open(f'{G}/saque.json'))
hp = lambda l: 30 + 22 * l + 1.1 * l * l
atk = lambda l: 7 + 1.1 * l
xp = lambda l: 10 + 4 * l + 0.6 * l * l
REG = 'Vulcão Rubro'
base = M['dragao_rubro']
S['escama_cinzenta'] = {'nome': 'Escama Cinzenta', 'preco': 60, 'cor': '#8a8078', 'forma': 'cristal'}
S['garra_dragao'] = {'nome': 'Garra de Dragão', 'preco': 85, 'cor': '#d8c8a0', 'forma': 'osso'}
S['escama_magma'] = {'nome': 'Escama de Magma', 'preco': 120, 'cor': '#ff6a20', 'forma': 'cristal'}
S['obsidiana_negra'] = {'nome': 'Obsidiana Negra', 'preco': 170, 'cor': '#2a2a38', 'forma': 'cristal'}
S['coracao_vulcao'] = {'nome': 'Coração do Vulcão', 'preco': 900, 'cor': '#ff3a10', 'forma': 'gota'}

def dragao(chave, nome, desc, lvl, hm, am, xm, escala, tinta, olhos, saque, habs, boss=False):
    d = copy.deepcopy(base)
    d.update({'name': nome, 'regiao': REG, 'desc': desc, 'nivel': lvl,
              'hp': round(hp(lvl) * hm), 'atk': round(atk(lvl) * am, 1), 'def': round(lvl * 0.3, 1),
              'xp': round(xp(lvl) * xm), 'gold': [lvl * 2, lvl * (8 if boss else 4)], 'scale': escala,
              'hp_base': round(hp(lvl) * hm / 3), 'atk_base': round(atk(lvl) * am / 2),
              'colors': {**base['colors'], 'tinta': tinta, 'eyes': olhos}, 'saque': saque,
              'habilidades': habs, 'chefe': boss, 'sem_teto': True, 'respawn': 900 if boss else 240})
    M[chave] = d

fogo = base['habilidades'][0]; asas = base['habilidades'][1]; rugido = base['habilidades'][2]
def hab(h, **k): h = copy.deepcopy(h); h.update(k); return h
chuva = {'tipo': 'onda', 'nome': 'Chuva de Brasas', 'desc': 'Faz brasas explodirem ao redor do dragão.', 'cd': 9, 'raio': 3.4, 'poder': 1.5, 'cor': '#ff5a1a'}

dragao('dragao_filhote', 'Filhote de Dragão', 'Dragões jovens que nasceram nas encostas do vulcão. Pequenos, mas já cospem fogo.', 46, 2.0, 1.15, 2.2, 0.85,
       [2.2, 1.9, 1.7], '#ffd060', [['garra_dragao', 0.35], ['escama_cinzenta', 0.4], ['nucleo_magma', 0.3]], [hab(fogo, poder=1.3, cd=7), hab(asas, cd=12)])
dragao('dragao_cinzento', 'Dragão Cinzento', 'Dragão coberto de cinzas vulcânicas, que ataca sem aviso das encostas.', 50, 2.3, 1.25, 2.5, 1.0,
       [1.5, 2.1, 2.3], '#ffe080', [['escama_cinzenta', 0.6], ['garra_dragao', 0.4], ['escama_dragao', 0.25]], [fogo, hab(asas, cd=10)])
dragao('dragao_magma', 'Dragão de Magma', 'Dragão incandescente que nada nos rios de lava. Seu sopro derrete pedra.', 54, 2.5, 1.35, 2.8, 1.15,
       [2.7, 2.0, 1.2], '#ffffa0', [['escama_magma', 0.55], ['nucleo_magma', 0.6], ['presa_dragao', 0.3]], [hab(fogo, poder=2.0, area=2.4), chuva, hab(asas, cd=9)])
dragao('dragao_obsidiana', 'Dragão de Obsidiana', 'Guardião negro como vidro vulcânico, rápido e implacável. Protege o coração do vulcão.', 58, 2.8, 1.45, 3.2, 1.25,
       [0.9, 1.1, 1.9], '#ff5030', [['obsidiana_negra', 0.55], ['escama_magma', 0.35], ['presa_dragao', 0.35]], [hab(fogo, poder=2.2, cd=5), chuva, hab(asas, cd=8), rugido])
dragao('ignarion', 'Ignarion, o Coração do Vulcão', 'Dragão ancestral nascido da primeira erupção. Dorme sobre a lava há mil anos e acorda quando alguém invade sua arena.', 64, 14.0, 2.0, 18.0, 1.8,
       [3.0, 2.2, 1.4], '#fff0a0', [['coracao_vulcao', 1], ['escama_magma', 1], ['obsidiana_negra', 0.8], ['escama_dragao', 1]],
       [hab(fogo, poder=2.6, area=3.0, cd=4, nome='Erupção de Fogo'), chuva, hab(asas, raio=3.4, cd=8), hab(rugido, dur=10, cd=14)], boss=True)
json.dump(M, open(f'{G}/monstros.json', 'w'), ensure_ascii=False, indent=1)
json.dump(S, open(f'{G}/saque.json', 'w'), ensure_ascii=False, indent=1)

R = json.load(open(f'{G}/regioes.json'))
cav = next(r for r in R if r['nome'] == 'Caverna Uivante')
cav['chefes'] = [c for c in cav['chefes'] if c['tipo'] != 'dragao_rubro'] + [{'tipo': 'dragao_rubro', 'pos': [147.5, 24.5]}]
R = [r for r in R if r['nome'] != REG]
R.append({'nome': REG, 'desc': 'Ilha vulcânica a leste do estreito do Dragão Rubro. Rios de lava, encostas de cinza e um ninho de dragões de vários tamanhos em volta da arena do Ignarion.',
          'chars': 'vw', 'dens': {'v': 0.012, 'w': 0.014},
          'tabela': {'v': ['dragao_filhote', 'dragao_filhote', 'dragao_cinzento', 'dragao_cinzento', 'dragao_magma'],
                     'w': ['dragao_cinzento', 'dragao_magma', 'dragao_magma', 'dragao_obsidiana']},
          'chefes': [{'tipo': 'ignarion', 'pos': [176.5, 28.5]}]})
json.dump(R, open(f'{G}/regioes.json', 'w'), ensure_ascii=False, indent=1)
print('ok')
