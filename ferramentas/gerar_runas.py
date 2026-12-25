"""Runas: cadastra no saque os fragmentos e as runas dos 8 elementos e dos 3 do Necromancer (sangue, osso e
sombra), nos 10 graus (docs/producao.md, seção 12), para guardar, empilhar e trocar como qualquer material.
Também os frascos de almas, as joias do Necromancer e o osso que cada chefe deixa (game/almas.gd).

  python ferramentas/gerar_runas.py   (na raiz do repositório)
"""
import json

D = 'godot/data/'
ELEMENTOS = {'fogo': ('Fogo', '#ff7320'), 'lava': ('Lava', '#e6400d'), 'agua': ('Água', '#4d99ff'), 'gelo': ('Gelo', '#b3ebff'),
             'vento': ('Vento', '#b3f2cc'), 'raio': ('Raio', '#b3a6ff'), 'terra': ('Terra', '#c79452'), 'natureza': ('Natureza', '#66d94d'),
             'sangue': ('Sangue', '#d0182c'), 'osso': ('Osso', '#d8caa4'), 'sombra': ('Sombra', '#8a4dff')}
ROMANOS = ['I', 'II', 'III', 'IV', 'V', 'VI', 'VII', 'VIII', 'IX', 'X']
TAMANHOS = ['pequena', 'média', 'grande', 'gigante']
JOIAS = {'rubi_sangue': ('Rubi-Sangue', 1500, '#d0182c'), 'perola_osso': ('Pérola de Osso', 1500, '#e8dcc0'), 'onix_sombra': ('Ônix das Sombras', 1500, '#8a4dff')}
FEMININO = {'Matriarca', 'Rainha', 'Dama', 'Lâmina', 'Serpe'}
SEM_ARTIGO = {'Polifemo', 'Ignarion', 'Fenrir', 'Grumak', 'Skoll', 'Morwen', 'Hrimnir', 'Sir', 'Jotun', 'Azghul', 'Vorash', "Zug'ra", 'Gorr', 'Brontar', 'Astério', 'Ômega'}

saque = json.load(open(D + 'saque.json', encoding='utf-8'))
for el, (nome, cor) in ELEMENTOS.items():
    for g in range(1, 11):
        saque['frag_%s_%d' % (el, g)] = {'nome': 'Fragmento de %s %s' % (nome, ROMANOS[g - 1]), 'preco': 2 + g, 'cor': cor, 'forma': 'cristal'}
        for t, tam in enumerate(TAMANHOS):
            saque['runa_%s_%d_%d' % (el, g, t)] = {'nome': 'Runa %s de %s %s' % (tam, nome, ROMANOS[g - 1]), 'preco': (2 + g) * 4 ** (t + 1), 'cor': cor, 'forma': 'olho'}
for g in range(1, 11):
    saque['almas_%d' % g] = {'nome': 'Frasco de Almas %s' % ROMANOS[g - 1], 'preco': 10 * g, 'cor': '#58e8a0', 'forma': 'frasco'}
for k, (nome, preco, cor) in JOIAS.items():
    saque['gema_' + k] = {'nome': nome, 'preco': preco, 'cor': cor, 'forma': 'cristal'}
monstros = json.load(open(D + 'monstros.json', encoding='utf-8'))
for k, m in monstros.items():
    if not m.get('chefe'):
        continue
    nome = m['name'].split(',')[0]
    p = nome.split()[0]
    liga = 'de' if p in SEM_ARTIGO else ('da' if p in FEMININO else 'do')
    corpo = m.get('body')
    forma, oque = ('presa_dragao', 'Presa') if corpo == 'dragao' else (('garra_fera', 'Garras') if corpo in ('quadrupede', 'aranha') else ('osso_chefe', 'Osso'))
    saque['ossochefe_' + k] = {'nome': '%s %s %s' % (oque, liga, nome), 'preco': 20 + 8 * int(m['nivel']), 'cor': '#d8caa4', 'forma': forma, 'chefe': int(m['nivel'])}
open(D + 'saque.json', 'w', encoding='utf-8', newline='\n').write(json.dumps(saque, ensure_ascii=False, indent=1) + '\n')
print(len(saque), 'saques')
