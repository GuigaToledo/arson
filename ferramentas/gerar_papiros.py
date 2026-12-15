"""Papiro e livros (docs/producao.md, seções 9 e 10): cadastra no saque as sementes, os papiros, as
fibras e as folhas das 10 faixas, para guardar, empilhar e trocar como qualquer material.

  python ferramentas/gerar_papiros.py   (na raiz do repositório)
"""
import json

D = 'godot/data/'
FAIXAS = [(1, 'Papiro do Brejo', '#9ab36a'), (30, 'Papiro Verde', '#5ec870'), (70, 'Papiro Dourado', '#e8c84a'),
          (120, 'Papiro Cinzento', '#a8a8b8'), (150, 'Papiro Rubro', '#d8384a'), (180, 'Papiro Espectral', '#9af0d8'),
          (250, 'Papiro Temporal', '#ffc870'), (350, 'Papiro das Sombras', '#8a5ae0'), (400, 'Papiro Glacial', '#c8f0ff'),
          (450, 'Papiro do Caos', '#ff58b8')]
saque = json.load(open(D + 'saque.json', encoding='utf-8'))
for f, nome, cor in FAIXAS:
    preco = 6 + f
    saque['semente_%d' % f] = {'nome': 'Semente de ' + nome, 'preco': 2 + f // 4, 'cor': cor, 'forma': 'gota'}
    saque['papiro_%d' % f] = {'nome': nome, 'preco': preco, 'cor': cor, 'forma': 'pano'}
    saque['fibra_%d' % f] = {'nome': 'Fibra de ' + nome, 'preco': preco * 2, 'cor': cor, 'forma': 'seda'}
    saque['folha_%d' % f] = {'nome': 'Folha de ' + nome, 'preco': preco * 4, 'cor': cor, 'forma': 'pano'}
open(D + 'saque.json', 'w', encoding='utf-8', newline='\n').write(json.dumps(saque, ensure_ascii=False, indent=1) + '\n')
print(len(saque), 'saques')
