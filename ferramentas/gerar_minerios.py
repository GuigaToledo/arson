"""Mineração: escreve godot/data/metais.json (os minérios do plano, docs/producao.md), coloca as
rochas no mapa (godot/data/rochas.json), cadastra os minérios no saque (para guardar, vender e
trocar) e desenha as rochas (rochedo 3D com os veios do metal).

  python ferramentas/gerar_minerios.py   (na raiz do repositório)
"""
import json, math, random
from collections import deque
import numpy as np
from PIL import Image, ImageDraw, ImageFilter, ImageEnhance

D = 'godot/data/'
OBJ = 'godot/assets/objetos/'
rnd = random.Random(1612)

# id, nome, nível de mineração, XP, segundos por minério, minutos para voltar, cor, preço, raridade, áreas
METAIS = [
    ('cobre', 'Cobre', 1, 18, 3.0, 1, '#d97b3f', 6, 'comum', ['Vila dos Slimes', 'Floresta dos Goblins']),
    ('ferro', 'Ferro', 30, 38, 3.5, 2, '#8d96a8', 14, 'comum', ['Planícies Orc', 'Colinas dos Ogros', 'Colinas dos Gigantes', 'Penhascos do Trovão']),
    ('prata', 'Prata', 70, 78, 4.0, 3, '#e8eef8', 30, 'incomum', ['Brejo dos Basiliscos', 'Labirinto do Minotauro']),
    ('mithril', 'Mithril', 90, 98, 4.0, 3, '#63e0d8', 42, 'incomum', ['Campos Vulcânicos', 'Tundra Gelada']),
    ('ouro', 'Ouro', 90, 98, 4.0, 3, '#ffd23a', 70, 'incomum', ['Campos Vulcânicos', 'Caldeira Infernal']),
    ('adamante', 'Adamante', 120, 128, 4.5, 4, '#59d67a', 62, 'raro', ['Montanhas do Dragão de Pedra', 'Picos do Dragão Vermelho', 'Pântano do Dragão Verde']),
    ('obsidiana', 'Obsidiana', 150, 158, 4.5, 4, '#8a4ac8', 84, 'raro', ['Abismo do Dragão Negro', 'Bosque Carmesim', 'Geleira do Dragão Glacial']),
    ('draconio', 'Dracônio', 180, 188, 5.0, 5, '#ff4a2a', 115, 'muito raro', ['Floresta Assombrada', 'Picos Gelados', 'Caldeira Infernal']),
    ('aco_ancestral', 'Aço Ancestral', 230, 238, 5.0, 6, '#c8a860', 150, 'muito raro', ['Covil do Dragão Ancião', 'Ilha do Vendaval']),
    ('ecoita', 'Ecoíta', 250, 258, 5.0, 6, '#ffb060', 180, 'épico', ['Ilha dos Ecos Antigos']),
    ('platina', 'Platina', 250, 258, 5.0, 6, '#cfe8ff', 240, 'épico', ['Ilha dos Ecos Antigos', 'Ilha dos Cristais do Tempo']),
    ('cronita', 'Cronita', 300, 308, 5.5, 7, '#6a8aff', 230, 'épico', ['Ilha dos Cristais do Tempo']),
    ('umbrita', 'Umbrita', 350, 358, 5.5, 7, '#b060ff', 280, 'épico', ['Ilha Etérea das Sombras']),
    ('glacita', 'Glacita', 400, 408, 6.0, 8, '#9ae8ff', 340, 'lendário', ['Ilha Pétrea do Gelo Eterno']),
    ('caosita', 'Caosita', 450, 458, 6.0, 8, '#ff48b0', 410, 'lendário', ['Ilha do Caos Primordial']),
    ('ferro_fim', 'Ferro do Fim', 500, 508, 6.0, 10, '#ff2030', 500, 'lendário', ['Cidadela do Fim dos Tempos']),
]
ROCHAS_POR_METAL = {'cobre': 24, 'ferro': 24}
PADRAO = 14


def gravar(nome, dado, **k):
    open(D + nome, 'w', encoding='utf-8', newline='\n').write(json.dumps(dado, ensure_ascii=False, **k) + '\n')


gravar('metais.json', [{'id': i, 'nome': n, 'nivel': lv, 'xp': xp, 'tempo': t, 'volta': v * 60, 'cor': cor, 'raridade': r}
                       for i, n, lv, xp, t, v, cor, preco, r, areas in METAIS], indent=1)

# ---------------- os minérios são saque: empilham, vendem-se e trocam-se como os outros
saque = json.load(open(D + 'saque.json', encoding='utf-8'))
for i, n, lv, xp, t, v, cor, preco, r, areas in METAIS:
    saque['min_' + i] = {'nome': 'Minério de ' + n, 'preco': preco, 'cor': cor, 'forma': 'cristal'}
    saque['lingote_' + i] = {'nome': 'Lingote de ' + n, 'preco': preco * 4, 'cor': cor, 'forma': 'pedra'}
for g, (nome_g, preco_g, cor_g) in {'quartzo': ('Quartzo', 60, '#dfe8f2'), 'ametista': ('Ametista', 140, '#a960e0'), 'topazio': ('Topázio', 320, '#f0b030'),
        'safira': ('Safira', 650, '#3a78ff'), 'esmeralda': ('Esmeralda', 1200, '#30c870'), 'rubi': ('Rubi', 2400, '#e8283c'),
        'diamante': ('Diamante', 5000, '#f4feff'), 'coracao_fim': ('Coração do Fim', 12000, '#ff2a90')}.items():
    saque['gema_' + g] = {'nome': nome_g, 'preco': preco_g, 'cor': cor_g, 'forma': 'cristal'}
gravar('saque.json', saque, indent=1)

# ---------------- rochas no mapa
mapa = open(D + 'maps/mundo.txt', encoding='utf-8').read().split('\n')[:600]
cont = json.load(open(D + 'continente.json', encoding='utf-8'))
ALFA = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghij'
ilhas = json.load(open(D + 'ilhas.json', encoding='utf-8'))


def area(x, y):
    return cont['zonas'][ALFA.index(cont['grade'][y][x])]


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
fixos = [c['pos'] for c in json.load(open(D + 'acampamentos.json', encoding='utf-8'))]
fixos += [il[k] for il in ilhas['ilhas'] for k in ('chegada', 'volta')]
tiles = {}
for y in range(4, 596):
    for x in range(4, 596):
        if (x, y) not in alcancavel or mapa[y][x] in ':#=I':
            continue
        if 255 <= x <= 325 and 284 <= y <= 386:
            continue
        if all(anda(x + a, y + b) for a in (-1, 0, 1) for b in (-1, 0, 1)):
            tiles.setdefault(area(x, y), []).append((x, y))

rochas, postas = [], []
for i, n, lv, xp, t, v, cor, preco, r, areas in METAIS:
    quantas = ROCHAS_POR_METAL.get(i, PADRAO)
    for k in range(quantas):
        onde = tiles[areas[k % len(areas)]]
        for minimo in (16, 12, 8, 5, 3):
            cand = rnd.sample(onde, min(400, len(onde)))
            p = next((p for p in cand if all((p[0] - q[0]) ** 2 + (p[1] - q[1]) ** 2 >= minimo * minimo for q in postas)
                      and all((p[0] - q[0]) ** 2 + (p[1] - q[1]) ** 2 >= 36 for q in fixos)), None)
            if p:
                postas.append(p)
                rochas.append([i, p[0] + 0.5, p[1] + 0.5])
                break
gravar('rochas.json', rochas, separators=(',', ':'))

# ---------------- desenhos: rochedo 3D menor, com veios e cristais do metal
base = Image.open(OBJ + 'rochedo.png').convert('RGBA').resize((120, 140), Image.LANCZOS)


def rocha(cor, seed):
    g = np.random.default_rng(seed)
    img = Image.new('RGBA', (150, 160))
    img.alpha_composite(base, (15, 14))
    if cor is None:  # esgotada: mais baixa e apagada
        img = img.resize((150, 122), Image.LANCZOS)
        fundo = Image.new('RGBA', (150, 160))
        fundo.alpha_composite(img, (0, 38))
        cinza = ImageEnhance.Brightness(ImageEnhance.Color(fundo.convert('RGB')).enhance(0.35)).enhance(0.62)
        cinza.putalpha(fundo.split()[3])
        return cinza
    c = tuple(int(cor[i:i + 2], 16) for i in (1, 3, 5))
    claro = tuple(min(255, int(v * 0.45 + 140)) for v in c)
    escuro = tuple(int(v * 0.55) for v in c)
    alfa = np.asarray(img.split()[3]) > 200
    dentro = np.argwhere(alfa[24:140, 26:124]) + (24, 26)
    cam = Image.new('RGBA', img.size)
    d = ImageDraw.Draw(cam)
    for _ in range(11):  # pepitas facetadas sobre a pedra
        y, x = dentro[g.integers(len(dentro))]
        s = float(g.uniform(5, 12))
        topo, dir_, baixo, esq = (x, y - s), (x + s * 0.8, y), (x, y + s * 0.6), (x - s * 0.8, y)
        d.polygon([topo, dir_, baixo, esq], fill=c + (255,), outline=(20, 16, 14, 255))
        d.polygon([topo, (x, y), esq], fill=claro + (255,))
        d.polygon([(x, y), dir_, baixo], fill=escuro + (255,))
    for _ in range(3):  # cristais que saltam para fora, no alto
        x, y = float(g.uniform(45, 105)), float(g.uniform(34, 60))
        h, w = float(g.uniform(18, 32)), float(g.uniform(5, 8))
        d.polygon([(x - w, y), (x - w * 0.8, y - h * 0.6), (x, y - h), (x, y + 3)], fill=claro + (255,), outline=(20, 16, 14, 255))
        d.polygon([(x, y + 3), (x, y - h), (x + w * 0.8, y - h * 0.6), (x + w, y)], fill=c + (255,), outline=(20, 16, 14, 255))
    brilho = cam.filter(ImageFilter.GaussianBlur(4))
    img.alpha_composite(brilho)
    img.alpha_composite(cam)
    return img


for k, m in enumerate(METAIS):
    rocha(m[6], 500 + k).save(OBJ + 'rocha_%s.png' % m[0])
rocha(None, 1).save(OBJ + 'rocha_vazia.png')
print('metais', len(METAIS), 'rochas', len(rochas))
