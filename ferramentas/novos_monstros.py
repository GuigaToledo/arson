#!/usr/bin/env python3
"""Adiciona (ou atualiza) os monstros e materiais de saque da vila abandonada em
godot/data/monstros.json e godot/data/saque.json. Idempotente."""
import json, copy
G = 'godot/data'
M = json.load(open(f'{G}/monstros.json'))
S = json.load(open(f'{G}/saque.json'))

REG = 'Vila Abandonada'
M['rato'] = {
    'name': 'Rato Imundo', 'regiao': REG, 'desc': 'Ratazanas grandes que tomaram as casas vazias. Mordem em bando.',
    'hp': 38, 'atk': 5.0, 'def': 0.0, 'xp': 10, 'gold': [0, 2], 'speed': 105, 'range': 0.9, 'aspd': 1.2, 'aggro': 5, 'scale': 0.8,
    'colors': {'main': '#7a6a5a', 'dark': '#4a3f35', 'belly': '#a89a8a', 'eyes': '#ff4040'}, 'body': 'quadrupede', 'variant': 'rato', 'items': [],
    'saque': [['rabo_rato', 0.5], ['queijo_roido', 0.15]], 'nivel': 1, 'hp_base': 18, 'atk_base': 3}
M['cobra'] = {
    'name': 'Cobra Verde', 'regiao': REG, 'desc': 'Serpente de veneno fraco que se esconde no mato da vila e dá o bote em quem passa.',
    'hp': 85, 'atk': 8.0, 'def': 0.5, 'xp': 26, 'gold': [1, 5], 'speed': 85, 'range': 0.9, 'aspd': 1.5, 'aggro': 5, 'scale': 1.0,
    'colors': {'main': '#4f7a3a', 'dark': '#2a4a22', 'belly': '#c8c090', 'eyes': '#ffe040'}, 'body': 'cobra', 'items': [],
    'habilidades': [{'tipo': 'salto', 'nome': 'Bote', 'desc': 'Dá o bote em cima do alvo.', 'cd': 6, 'alcance': 3.5, 'poder': 1.3, 'cor': '#b8d890'}],
    'efeito_ataque': {'tipo': 'veneno', 'dur': 3, 'poder': 2, 'chance': 0.4},
    'saque': [['pele_cobra', 0.5], ['presa_cobra', 0.25]], 'nivel': 3, 'hp_base': 36, 'atk_base': 6}
M['aranha_jovem'] = {
    'name': 'Aranha Jovem', 'regiao': REG, 'desc': 'Aranha pequena, mas rápida. Faz teia nos cantos das casas abandonadas.',
    'hp': 96, 'atk': 8.6, 'def': 1.0, 'xp': 33, 'gold': [0, 4], 'speed': 100, 'range': 0.9, 'aspd': 1.4, 'aggro': 5, 'scale': 0.65,
    'colors': {'main': '#5a4a3a', 'dark': '#2a2018', 'belly': '#7a6a5a', 'eyes': '#ff4a2a', 'mark': '#a8480e'}, 'body': 'aranha', 'items': [],
    'efeito_ataque': {'tipo': 'veneno', 'dur': 3, 'poder': 2, 'chance': 0.3},
    'saque': [['seda_fina', 0.55], ['presa_aranha', 0.2]], 'nivel': 4, 'hp_base': 34, 'atk_base': 6}
b = copy.deepcopy(M['bandido'])
b.update({'name': 'Bandido Novato', 'regiao': REG, 'desc': 'Gatunos que se instalaram na vila deserta. Mal armados, mas atrevidos.',
          'hp': 129, 'atk': 10.0, 'def': 1.2, 'xp': 43, 'gold': [3, 12], 'speed': 95, 'items': ['capuz_aprendiz', 'calca_tecido', 'botas_couro'],
          'saque': [['pano_rasgado', 0.5], ['faca_enferrujada', 0.3], ['bolsa_moedas', 0.12]], 'nivel': 5, 'hp_base': 44, 'atk_base': 7})
M['bandido_novato'] = b
json.dump(M, open(f'{G}/monstros.json', 'w'), ensure_ascii=False, indent=1)

NOVOS = {
    'rabo_rato': ('Rabo de Rato', 2, '#8a7a6a', 'carne'), 'queijo_roido': ('Queijo Roído', 3, '#e8c85a', 'saco'),
    'pele_cobra': ('Pele de Cobra', 6, '#4f7a3a', 'pele'), 'presa_cobra': ('Presa de Cobra', 9, '#f0e8c0', 'dente'),
    'seda_fina': ('Seda Fina', 5, '#e8e8e0', 'seda'), 'presa_aranha': ('Presa de Aranha', 8, '#3a2e22', 'dente'),
    'faca_enferrujada': ('Faca Enferrujada', 6, '#9a6a4a', 'garra'),
}
for k, (n, p, c, f) in NOVOS.items():
    S[k] = {'nome': n, 'preco': p, 'cor': c, 'forma': f}
json.dump(S, open(f'{G}/saque.json', 'w'), ensure_ascii=False, indent=1)
print('ok', len(M), len(S))
