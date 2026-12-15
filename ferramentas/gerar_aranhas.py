"""Criação de aranhas (docs/producao.md, seções 6 a 8): cadastra as aranhas novas (o mesmo
modelo, em outras cores) e os lugares onde elas vivem, as teias, tecidos e colmeias no saque e os
lugares das colmeias no mapa (godot/data/colmeias.json). Pode rodar de novo.

  python ferramentas/gerar_aranhas.py   (na raiz do repositório)
"""
import json, random, copy
from collections import deque

D = 'godot/data/'
rnd = random.Random(1612)
ler = lambda n: json.load(open(D + n, encoding='utf-8'))

# faixa, aranha, nome, cor do corpo (None = já existe), tecido, cor do tecido, onde
ESPECIES = [
    (1, 'aranha_jovem', None, None, 'Linho de Aranha', '#d8d0bc', ['Vila dos Slimes', 'Floresta dos Goblins']),
    (30, 'aranha_gigante', None, None, 'Seda', '#e8d8f0', ['Selva Tropical']),
    (70, 'aranha_cavernosa', None, None, 'Seda Grossa', '#b8c8e8', ['Colinas dos Ogros']),
    (120, 'tecela_rochosa', 'Tecelã Rochosa', [0.75, 0.68, 0.6], 'Veludo Sombrio', '#6a5a78', ['Montanhas do Dragão de Pedra']),
    (150, 'aranha_rubra', 'Aranha Rubra', [1.25, 0.3, 0.3], 'Brocado Rubro', '#d8384a', ['Bosque Carmesim']),
    (180, 'aranha_espectral', 'Aranha Espectral', [0.7, 1.25, 1.1], 'Seda Espectral', '#9af0d8', ['Floresta Assombrada']),
    (250, 'aranha_eco', 'Aranha do Eco', [1.3, 1.05, 0.55], 'Tecido Temporal', '#ffc870', ['Ilha dos Ecos Antigos']),
    (350, 'aranha_sombria', 'Aranha Sombria', [0.45, 0.3, 0.7], 'Manto de Sombras', '#8a5ae0', ['Ilha Etérea das Sombras']),
    (400, 'aranha_gelida', 'Aranha Gélida', [0.8, 1.15, 1.5], 'Seda Glacial', '#c8f0ff', ['Ilha Pétrea do Gelo Eterno']),
    (450, 'aranha_caos', 'Aranha do Caos', [1.35, 0.45, 1.1], 'Trama do Caos', '#ff58b8', ['Ilha do Caos Primordial']),
]


def gravar(nome, dado, **k):
    open(D + nome, 'w', encoding='utf-8', newline='\n').write(json.dumps(dado, ensure_ascii=False, **k) + '\n')


# ---------------- aranhas novas (inseridas no texto, sem reformatar o arquivo)
monstros = ler('monstros.json')
texto = open(D + 'monstros.json', encoding='utf-8', newline='').read()
novos = []
for faixa, tipo, nome, cor, tec, cor_tec, areas in ESPECIES:
    if cor is None or tipo in monstros:
        continue
    m = copy.deepcopy(monstros['aranha_cavernosa'])
    m.update({'name': nome, 'nivel': min(faixa, 250), 'regiao': areas[0],
              'desc': 'Tece a matéria-prima de %s. Pode ser capturada com o Laço de Captura.' % tec,
              'saque': [['glandula_veneno', 0.4], ['olho_aranha', 0.2]]})
    m['colors'] = dict(m.get('colors', {}), tinta=cor)
    novos.append('"%s": %s' % (tipo, json.dumps(m, ensure_ascii=False)))
if novos:
    corpo = texto.rstrip()
    assert corpo.endswith('}')
    nl = '\r\n' if '\r\n' in texto else '\n'
    texto = corpo[:-1].rstrip() + ',' + nl + (',' + nl).join(novos) + nl + '}' + nl
    open(D + 'monstros.json', 'w', encoding='utf-8', newline='').write(texto)
    json.loads(texto)

# ---------------- onde andar: aranhas e colmeias
mapa = open(D + 'maps/mundo.txt', encoding='utf-8').read().split('\n')[:600]
cont, ilhas, spawns = ler('continente.json'), ler('ilhas.json'), ler('spawns.json')
ALFA = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghij'


def anda(x, y):
    return 0 <= x < 600 and 0 <= y < 600 and mapa[y][x] not in '~HRMQl'


def alcance(ini):
    visto = {ini}
    fila = deque([ini])
    while fila:
        x, y = fila.popleft()
        for n in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if n not in visto and anda(*n):
                visto.add(n)
                fila.append(n)
    return visto


alcancavel = alcance((289, 364))
for il in ilhas['ilhas']:
    alcancavel |= alcance((int(il['chegada'][0]), int(il['chegada'][1])))
ocupados = [(r[1], r[2]) for r in ler('rochas.json')] + [(a[1], a[2]) for a in ler('arvores.json')]
ocupados += [c['pos'] for c in ler('acampamentos.json')]
ocupados += [il[k] for il in ilhas['ilhas'] for k in ('chegada', 'volta')]
tiles = {}
for y in range(4, 596):
    for x in range(4, 596):
        if (x, y) not in alcancavel or mapa[y][x] in ':#=I' or (255 <= x <= 325 and 284 <= y <= 386):
            continue
        if all(anda(x + a, y + b) for a in (-1, 0, 1) for b in (-1, 0, 1)):
            tiles.setdefault(cont['zonas'][ALFA.index(cont['grade'][y][x])], []).append((x, y))


def sortear(areas, k, longe):
    onde = tiles[areas[k % len(areas)]]
    for minimo in (longe, longe // 2, 3):
        cand = rnd.sample(onde, min(600, len(onde)))
        p = next((p for p in cand if all((p[0] - q[0]) ** 2 + (p[1] - q[1]) ** 2 >= minimo * minimo for q in ocupados)), None)
        if p:
            ocupados.append(p)
            return p
    raise SystemExit('sem lugar em ' + areas[k % len(areas)])


spawns = [s for s in spawns if s.get('gerado') != 'aranhas']
colmeias = []
for faixa, tipo, nome, cor, tec, cor_tec, areas in ESPECIES:
    for k in range(8):
        p = sortear(areas, k, 8)
        spawns.append({'tipo': tipo, 'pos': [p[0] + 0.5, p[1] + 0.5], 'elite': False, 'respawn': 0.0, 'gerado': 'aranhas'})
    for k in range(4):
        p = sortear(areas, k, 10)
        colmeias.append([faixa, p[0] + 0.5, p[1] + 0.5])
gravar('spawns.json', spawns, indent=1)
gravar('colmeias.json', colmeias, separators=(',', ':'))

# ---------------- teias, tecidos e colmeias são saque
saque = ler('saque.json')
for faixa, tipo, nome, cor, tec, cor_tec, areas in ESPECIES:
    preco = 8 + faixa
    saque['teia_%d' % faixa] = {'nome': 'Teia para ' + tec, 'preco': preco, 'cor': cor_tec, 'forma': 'gota'}
    saque['tecido_%d' % faixa] = {'nome': tec, 'preco': preco * 3, 'cor': cor_tec, 'forma': 'pele'}
    saque['colmeia_%d' % faixa] = {'nome': 'Colmeia de nível %d' % faixa, 'preco': preco * 4, 'cor': '#f0b428', 'forma': 'gema'}
gravar('saque.json', saque, indent=1)
print('especies', len(ESPECIES), 'novas', len(novos), 'spawns', len(spawns), 'colmeias', len(colmeias))
