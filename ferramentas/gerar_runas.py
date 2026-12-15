"""Runas: cadastra no saque os fragmentos e as runas dos 8 elementos, nos 10 graus
(docs/producao.md, seção 12), para guardar, empilhar e trocar como qualquer material.

  python ferramentas/gerar_runas.py   (na raiz do repositório)
"""
import json

D = 'godot/data/'
ELEMENTOS = {'fogo': ('Fogo', '#ff7320'), 'lava': ('Lava', '#e6400d'), 'agua': ('Água', '#4d99ff'), 'gelo': ('Gelo', '#b3ebff'),
             'vento': ('Vento', '#b3f2cc'), 'raio': ('Raio', '#b3a6ff'), 'terra': ('Terra', '#c79452'), 'natureza': ('Natureza', '#66d94d')}
ROMANOS = ['I', 'II', 'III', 'IV', 'V', 'VI', 'VII', 'VIII', 'IX', 'X']
TAMANHOS = ['pequena', 'média', 'grande', 'gigante']

saque = json.load(open(D + 'saque.json', encoding='utf-8'))
for el, (nome, cor) in ELEMENTOS.items():
    for g in range(1, 11):
        saque['frag_%s_%d' % (el, g)] = {'nome': 'Fragmento de %s %s' % (nome, ROMANOS[g - 1]), 'preco': 2 + g, 'cor': cor, 'forma': 'cristal'}
        for t, tam in enumerate(TAMANHOS):
            saque['runa_%s_%d_%d' % (el, g, t)] = {'nome': 'Runa %s de %s %s' % (tam, nome, ROMANOS[g - 1]), 'preco': (2 + g) * 4 ** (t + 1), 'cor': cor, 'forma': 'olho'}
open(D + 'saque.json', 'w', encoding='utf-8', newline='\n').write(json.dumps(saque, ensure_ascii=False, indent=1) + '\n')
print(len(saque), 'saques')
