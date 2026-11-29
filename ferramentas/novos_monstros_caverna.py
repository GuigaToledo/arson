#!/usr/bin/env python3
"""Caverna Uivante com níveis altos (fica ao lado dos dragões). Idempotente.
Cria variantes mais fortes dos monstros da caverna e sobe a Matriarca; atualiza a tabela da região."""
import json, copy
G = 'godot/data'
M = json.load(open(f'{G}/monstros.json')); R = json.load(open(f'{G}/regioes.json'))
hp = lambda l: 30 + 22 * l + 1.1 * l * l
atk = lambda l: 7 + 1.1 * l
xp = lambda l: 10 + 4 * l + 0.6 * l * l

def variante(chave, de, nome, desc, lvl, cores=None, escala=None, regiao='Caverna Uivante'):
    o = M[de]; l0 = o['nivel']; d = copy.deepcopy(o)
    f_hp, f_atk, f_xp = hp(lvl) / hp(l0), atk(lvl) / atk(l0), xp(lvl) / xp(l0)
    d.update(name=nome, desc=desc, nivel=lvl, regiao=regiao, sem_teto=True,
             hp=round(o['hp'] * f_hp), atk=round(o['atk'] * f_atk, 1), xp=round(o['xp'] * f_xp),
             hp_base=round(o.get('hp_base', o['hp'] / 3) * f_hp), atk_base=round(o.get('atk_base', o['atk'] / 2) * f_atk))
    d['def'] = round(o['def'] * lvl / l0 * 0.8, 1)
    d['gold'] = [round(o['gold'][0] * f_xp ** 0.5), round(o['gold'][1] * f_xp ** 0.5)]
    if cores: d['colors'].update(cores)
    if escala: d['scale'] = escala
    M[chave] = d

variante('morcego_sangrento', 'morcego_vampiro', 'Morcego Sangrento', 'Morcego enorme de asas rasgadas, sempre em bando.', 36,
         {'main': '#6a1020', 'dark': '#2a0610', 'belly': '#9a3040'}, 1.7)
variante('lobo_sombrio', 'lobo_caverna', 'Lobo Sombrio', 'Lobo imenso de pelo preto como a caverna. Caça em matilhas.', 40,
         {'main': '#1a1a24', 'dark': '#08080c', 'belly': '#34344a', 'eyes': '#ff5030'}, 1.5)
variante('aranha_cavernosa', 'aranha_gigante', 'Aranha Cavernosa', 'Aranha pálida que tece teias no teto da caverna.', 38,
         {'main': '#3a4048', 'dark': '#14181c', 'belly': '#5a6470', 'mark': '#9ad8ff'}, 1.6)
variante('troll_das_pedras', 'troll_caverna', 'Troll das Pedras', 'Troll coberto de rocha. Quase nada o fere.', 42,
         {'skin': '#6a6a72', 'under': '#2a2a30', 'eyes': '#ffb030'}, 1.7)
if M['matriarca_uivante']['nivel'] < 44:
    variante('matriarca_uivante', 'matriarca_uivante', 'Matriarca Uivante', M['matriarca_uivante']['desc'], 44)

cav = next(r for r in R if r['nome'] == 'Caverna Uivante')
cav['tabela'] = {'k': ['morcego_sangrento', 'morcego_sangrento', 'lobo_sombrio', 'lobo_sombrio', 'aranha_cavernosa',
                       'troll_das_pedras', 'troll_caverna']}
selva = next(r for r in R if r['nome'] == 'Selva Rubra')   # os lobos antigos da caverna passam a viver na selva
for t in ('lobo_caverna', 'lobo_caverna'):
    if selva['tabela']['j'].count('lobo_caverna') < 2:
        selva['tabela']['j'].append(t)
for c in cav['chefes']:
    if c['tipo'] == 'dragao_rubro':
        c['pos'] = [147.5, 24.5]  # guarda a saída leste da caverna, rumo ao vulcão
json.dump(M, open(f'{G}/monstros.json', 'w'), ensure_ascii=False, indent=1)
json.dump(R, open(f'{G}/regioes.json', 'w'), ensure_ascii=False, indent=1)
print('ok')
