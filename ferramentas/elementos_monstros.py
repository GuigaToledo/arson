#!/usr/bin/env python3
"""Fraquezas (dano x1.4) e resistências (dano x0.55) elementais dos monstros -> monstros.json.
Elementos: fogo lava agua gelo vento raio natureza terra luz. Rodar depois dos novos_monstros_*.py."""
import json, pathlib
P = pathlib.Path(__file__).resolve().parent.parent / 'godot/data/monstros.json'
T = {
 'esqueleto': (['luz','terra'], ['gelo','raio']), 'esqueleto_arqueiro': (['luz','terra'], ['gelo','raio']),
 'esqueleto_guerreiro': (['luz','terra'], ['gelo','raio']),
 'carnical': (['fogo','luz'], ['gelo','natureza']), 'zumbi': (['fogo','luz'], ['gelo','natureza']),
 'fantasma': (['luz','raio'], ['terra','gelo']), 'necromante': (['luz','fogo'], ['gelo']),
 'lich_mortecinza': (['luz','fogo'], ['gelo','raio']),
 'cultista': (['agua','gelo'], ['fogo','lava']),
 'golem': (['agua','raio'], ['terra','fogo','natureza']), 'golem_ancestral': (['agua','raio'], ['terra','fogo','natureza']),
 'slime_verde': (['fogo'], ['natureza','terra']), 'slime_agua': (['raio','gelo'], ['agua']),
 'slime_magma': (['agua','gelo'], ['fogo','lava']), 'slime_rei': (['fogo','raio'], ['natureza']),
 'goblin': (['fogo','vento'], ['natureza']), 'goblin_lanceiro': (['fogo','vento'], ['natureza']),
 'goblin_xama': (['raio','vento'], ['natureza']), 'rei_goblin': (['fogo','vento'], ['natureza','terra']),
 'troll_jovem': (['fogo','lava'], ['terra','natureza']), 'troll_caverna': (['fogo','lava'], ['terra','natureza']),
 'troll_das_pedras': (['agua','raio'], ['terra','vento']),
 'morcego': (['luz','raio'], ['vento']), 'morcego_vampiro': (['luz','fogo'], ['vento','gelo']),
 'morcego_sangrento': (['luz','fogo'], ['vento','gelo']),
 'lobo': (['fogo','raio'], ['gelo']), 'lobo_caverna': (['fogo','luz'], ['gelo']),
 'lobo_sombrio': (['luz','fogo'], ['gelo','raio']), 'matriarca_uivante': (['luz','fogo'], ['gelo','raio']),
 'urso': (['fogo','raio'], ['gelo','natureza']),
 'pantera': (['gelo','fogo'], ['natureza','vento']), 'onca': (['gelo','fogo'], ['natureza','vento']),
 'aranha': (['fogo','gelo'], ['natureza','terra']), 'aranha_jovem': (['fogo','gelo'], ['natureza']),
 'aranha_gigante': (['fogo','luz'], ['natureza','gelo']), 'aranha_cavernosa': (['fogo','luz'], ['natureza','terra']),
 'rainha_aracnidea': (['fogo','luz'], ['natureza','gelo','terra']),
 'rato': (['fogo','gelo'], ['natureza']), 'cobra': (['gelo','fogo'], ['natureza','terra']),
 'orc': (['raio','gelo'], ['terra']), 'chefe_orc': (['raio','gelo'], ['terra','fogo']),
 'orc_xama': (['agua','gelo'], ['fogo','lava']),
 'ciclope_jovem': (['agua','gelo'], ['fogo','lava']), 'ciclope': (['agua','gelo'], ['fogo','lava']),
 'polifemo': (['agua','gelo'], ['fogo','lava','terra']),
 'capitao_korvo': (['raio','fogo'], ['agua']),
 'dragao_filhote': (['agua','gelo'], ['fogo','lava']), 'dragao_rubro': (['agua','gelo'], ['fogo','lava']),
 'dragao_cinzento': (['gelo','raio'], ['fogo','vento']), 'dragao_magma': (['agua','gelo'], ['fogo','lava']),
 'dragao_obsidiana': (['agua','raio'], ['fogo','lava','terra']), 'ignarion': (['agua','gelo'], ['fogo','lava','terra']),
}
d = json.load(open(P))
n = 0
for k, (f, r) in T.items():
    if k in d:
        d[k]['fraco'] = f; d[k]['resiste'] = r; n += 1
    else:
        print('monstro ausente:', k)
json.dump(d, open(P, 'w'), ensure_ascii=False, indent=1)
print('ok', n, 'monstros com elementos')
