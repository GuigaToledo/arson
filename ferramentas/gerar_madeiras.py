"""Corte e marcenaria: escreve godot/data/madeiras.json (as árvores raras do plano), coloca as
árvores no mapa (godot/data/arvores.json), cadastra toras e joias de foco no saque e desenha as
árvores (as do jogo repintadas, com frutos de luz).

  python ferramentas/gerar_madeiras.py   (na raiz do repositório)
"""
import json, random
from collections import deque
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

D = 'godot/data/'
OBJ = 'godot/assets/objetos/'
rnd = random.Random(1613)

# id, nome, nível de corte, XP, minutos para voltar, cor da copa, desenho base, preço, áreas
MADEIRAS = [
    ('salgueiro', 'Salgueiro', 1, 18, 3, '#b7d86a', 'arvore', 6, ['Vila dos Slimes', 'Floresta dos Goblins']),
    ('teca', 'Teca', 30, 38, 4, '#e2b24a', 'arvore3', 14, ['Selva Tropical', 'Planícies Orc']),
    ('ebano', 'Ébano', 70, 78, 5, '#6a4a7a', 'arvore2', 30, ['Labirinto do Minotauro', 'Bosque Sombrio']),
    ('cinzaviva', 'Cinzaviva', 90, 98, 5, '#ff7a3a', 'arvore', 42, ['Campos Vulcânicos']),
    ('pinho_gelo', 'Pinho de Gelo', 120, 128, 6, '#9fdcff', 'pinheiro', 62, ['Tundra Gelada', 'Geleira do Dragão Glacial']),
    ('sangueira', 'Sangueira', 150, 158, 6, '#e0303a', 'arvore2', 84, ['Bosque Carmesim']),
    ('assombro', 'Assombro', 180, 188, 7, '#4ae0b0', 'arvore_escura', 115, ['Floresta Assombrada']),
    ('anciao', 'Ancião', 230, 238, 8, '#ffd24a', 'arvore3', 150, ['Covil do Dragão Ancião', 'Ilha do Vendaval']),
    ('raiz_eco', 'Raiz-Eco', 250, 258, 8, '#ffa870', 'arvore', 180, ['Ilha dos Ecos Antigos']),
    ('cronomadeira', 'Cronomadeira', 300, 308, 9, '#6a90ff', 'arvore2', 230, ['Ilha dos Cristais do Tempo']),
    ('umbral', 'Umbral', 350, 358, 9, '#a050e0', 'arvore_escura', 280, ['Ilha Etérea das Sombras']),
    ('cristalina', 'Cristalina', 400, 408, 10, '#e0ffff', 'pinheiro', 340, ['Ilha Pétrea do Gelo Eterno']),
    ('caotica', 'Caótica', 450, 458, 10, '#ff50c0', 'arvore3', 410, ['Ilha do Caos Primordial']),
    ('fim', 'Árvore do Fim', 500, 508, 12, '#ff2838', 'arvore_escura2', 500, ['Cidadela do Fim dos Tempos']),
]
anc = json.load(open(OBJ + 'ancoras.json', encoding='utf-8'))


def gravar(nome, dado, **k):
    open(D + nome, 'w', encoding='utf-8', newline='\n').write(json.dumps(dado, ensure_ascii=False, **k) + '\n')


gravar('madeiras.json', [{'id': i, 'nome': n, 'nivel': lv, 'xp': xp, 'volta': v * 60, 'cor': cor, 'prof': 'corte', 'prof_nome': 'Corte',
                          'ferramenta': 'machado', 'item': 'tora_', 'gema': 0.0, 'img': 'rara_' + i, 'vazia': 'rara_toco',
                          'apoio': anc[base]} for i, n, lv, xp, v, cor, base, preco, areas in MADEIRAS], indent=1)

saque = json.load(open(D + 'saque.json', encoding='utf-8'))
for i, n, lv, xp, v, cor, base, preco, areas in MADEIRAS:
    saque['tora_' + i] = {'nome': 'Tora de ' + n, 'preco': preco, 'cor': cor, 'forma': 'osso'}
for metal, nome, preco, cor in (('cobre', 'cobre', 90, '#d97b3f'), ('prata', 'prata', 260, '#e8eef8'), ('ouro', 'ouro', 520, '#ffd23a'), ('platina', 'platina', 1600, '#cfe8ff')):
    saque['foco_' + metal] = {'nome': 'Joia de foco de ' + nome, 'preco': preco, 'cor': cor, 'forma': 'olho'}
gravar('saque.json', saque, indent=1)

# ---------------- árvores no mapa (mesmas regras das rochas, sem encostar nelas)
mapa = open(D + 'maps/mundo.txt', encoding='utf-8').read().split('\n')[:600]
cont = json.load(open(D + 'continente.json', encoding='utf-8'))
ALFA = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghij'
ilhas = json.load(open(D + 'ilhas.json', encoding='utf-8'))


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
ocupados = [(r[1], r[2]) for r in json.load(open(D + 'rochas.json', encoding='utf-8'))]
ocupados += [c['pos'] for c in json.load(open(D + 'acampamentos.json', encoding='utf-8'))]
ocupados += [il[k] for il in ilhas['ilhas'] for k in ('chegada', 'volta')]
tiles = {}
for y in range(4, 596):
    for x in range(4, 596):
        if (x, y) not in alcancavel or mapa[y][x] in ':#=I' or (255 <= x <= 325 and 284 <= y <= 386):
            continue
        if all(anda(x + a, y + b) for a in (-1, 0, 1) for b in (-1, 0, 1)):
            tiles.setdefault(cont['zonas'][ALFA.index(cont['grade'][y][x])], []).append((x, y))
arvores, postas = [], []
for i, n, lv, xp, v, cor, base, preco, areas in MADEIRAS:
    for k in range(20 if i in ('salgueiro', 'teca') else 12):
        onde = tiles[areas[k % len(areas)]]
        for minimo in (14, 10, 7, 4):
            cand = rnd.sample(onde, min(400, len(onde)))
            p = next((p for p in cand if all((p[0] - q[0]) ** 2 + (p[1] - q[1]) ** 2 >= minimo * minimo for q in postas)
                      and all((p[0] - q[0]) ** 2 + (p[1] - q[1]) ** 2 >= 25 for q in ocupados)), None)
            if p:
                postas.append(p)
                arvores.append([i, p[0] + 0.5, p[1] + 0.5])
                break
gravar('arvores.json', arvores, separators=(',', ':'))


# ---------------- desenhos: a árvore do jogo com a copa na cor da madeira e frutos de luz
def rara(base, cor, seed):
    g = np.random.default_rng(seed)
    img = Image.open(OBJ + base + '.png').convert('RGBA')
    a = np.asarray(img, np.float32) / 255.0
    rgb, al = a[..., :3].copy(), a[..., 3]
    copa = (rgb[..., 1] >= rgb[..., 0] * 0.98) & (al > 0.3)  # folhas (verdes); tronco fica
    c = np.array([int(cor[i:i + 2], 16) for i in (1, 3, 5)], np.float32) / 255.0
    luz = rgb.mean(-1, keepdims=True)
    pintado = np.clip(c[None, None, :] * (luz * 2.3 + 0.08), 0, 1)
    rgb = np.where(copa[..., None], rgb * 0.18 + pintado * 0.82, rgb)
    out = Image.fromarray((np.dstack([rgb, al]) * 255).astype(np.uint8), 'RGBA')
    cam = Image.new('RGBA', out.size)
    d = ImageDraw.Draw(cam)
    pts = np.argwhere(copa)
    claro = tuple(int(min(255, v * 255 * 0.4 + 150)) for v in c)
    for _ in range(16):
        y, x = pts[g.integers(len(pts))]
        s = float(g.uniform(3.5, 6.5))
        d.ellipse([x - s, y - s, x + s, y + s], fill=claro + (255,))
        d.ellipse([x - s * 0.45, y - s * 0.6, x + s * 0.2, y], fill=(255, 255, 255, 255))
    halo = cam.filter(ImageFilter.GaussianBlur(5))
    out.alpha_composite(halo)
    out.alpha_composite(halo)
    out.alpha_composite(cam)
    return out


for k, m in enumerate(MADEIRAS):
    rara(m[6], m[5], 700 + k).save(OBJ + 'rara_%s.png' % m[0])
# toco, no tamanho das árvores, com o pé no mesmo ponto de cada uma (a âncora é a da árvore)
toco = Image.new('RGBA', (150, 100))
d = ImageDraw.Draw(toco)
d.rectangle([45, 40, 105, 76], fill=(86, 58, 36, 255))
d.ellipse([45, 60, 105, 92], fill=(70, 46, 28, 255))
d.ellipse([45, 24, 105, 56], fill=(176, 134, 86, 255), outline=(40, 26, 16, 255), width=3)
for r in (20, 11, 4):
    d.ellipse([75 - r, 40 - r * 0.53, 75 + r, 40 + r * 0.53], outline=(110, 78, 46, 255), width=2)
toco.save(OBJ + 'rara_toco.png')
print('madeiras', len(MADEIRAS), 'árvores', len(arvores))
