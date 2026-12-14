"""Liga o mundo de 600x600 (gerar_mundo.py) ao jogo: reescreve o mapa e os dados com posições em
godot/data. Lê os dados do mundo antigo de um commit fixo, então pode rodar de novo à vontade
(mas apaga o que o editor de mapa tiver mudado nesses arquivos depois).

  python ferramentas/gerar_mundo.py && python ferramentas/ligar_mundo.py
"""
import json, math, random, subprocess, collections
from collections import deque

ORIGEM = 'c51964a'   # último commit com o mundo antigo
D = 'godot/data/'
L = 600
BLOQ = set('~HRMQl')
rnd = random.Random(20261214)


def antigo(nome):
    return json.loads(subprocess.check_output(['git', 'show', ORIGEM + ':' + D + nome]).decode('utf-8'))


def gravar(nome, dado, compacto=False):
    txt = json.dumps(dado, ensure_ascii=False, separators=(',', ':')) if compacto else json.dumps(dado, ensure_ascii=False, indent=1)
    open(D + nome, 'w', encoding='utf-8', newline='\n').write(txt + '\n')


info = json.load(open('ferramentas/mundo/info.json', encoding='utf-8'))
dx, dy = info['desloca']
grade = open('ferramentas/mundo/mundo600.txt', encoding='utf-8').read().split('\n')[:L]
zonas = open('ferramentas/mundo/zonas600.txt', encoding='utf-8').read().split('\n')[:L]
LETRAS = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefg'
NOMES = [a['nome'] for a in info['areas']]
CENTRO = [a['centro'] for a in info['areas']]
ilhas_ant = antigo('ilhas.json')
# as ilhas de teleporte usam os nomes que o jogo já conhece
for k, i in enumerate(range(27, 33)):
    NOMES[i] = ilhas_ant['ilhas'][k]['nome']
niveis = antigo('niveis_zonas.json')
niveis['Vila dos Slimes'] = [1, 8]
CIDADE = (6 + dx, 60 + dy, 45, 77)      # área murada
praca_ant = antigo('cidade.json')['praca']['centro']
PRACA = (praca_ant[0] + dx, praca_ant[1] + dy)

# ---------------------------------------------------------------- terreno e áreas
open(D + 'maps/mundo.txt', 'w', encoding='utf-8', newline='\n').write('\n'.join(grade) + '\n')
# índice 0 = mar; a área i vale i + 1
ALFA = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghij'   # o mesmo que o jogo usa em nome_regiao
linhas = [''.join('A' if z == '.' else ALFA[LETRAS.index(z) + 1] for z in l) for l in zonas]
gravar('continente.json', {'y0': 0, 'zonas': ['Mar'] + NOMES, 'grade': linhas}, True)
gravar('niveis_zonas.json', niveis)


def area_de(x, y):
    z = zonas[int(y)][int(x)]
    return -1 if z == '.' else LETRAS.index(z)


def anda(x, y):
    return 0 <= x < L and 0 <= y < L and grade[y][x] not in BLOQ


def alcance(ini):
    d = {ini: 0}
    fila = deque([ini])
    while fila:
        x, y = fila.popleft()
        for n in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if n not in d and anda(*n):
                d[n] = d[(x, y)] + 1
                fila.append(n)
    return d


def livre_perto(x, y, folga=1):
    """Tile andável (com vizinhança livre) mais perto de (x, y)."""
    for r in range(0, 60):
        for ax in range(-r, r + 1):
            for ay in range(-r, r + 1):
                if max(abs(ax), abs(ay)) != r:
                    continue
                cx, cy = int(x) + ax, int(y) + ay
                if all(anda(cx + i, cy + j) for i in range(-folga, folga + 1) for j in range(-folga, folga + 1)):
                    return (cx, cy)
    raise SystemExit('sem lugar perto de %s' % ((x, y),))


saida = livre_perto(*PRACA, folga=0)
DIST = alcance(saida)      # passos a partir da praça

# tiles de cada área onde pode nascer monstro
TILES = collections.defaultdict(list)
for y in range(L):
    for x in range(L):
        i = area_de(x, y) if grade[y][x] not in BLOQ else -1
        if i <= 0:
            continue
        if CIDADE[0] - 12 <= x <= CIDADE[0] + CIDADE[2] + 12 and CIDADE[1] - 12 <= y <= CIDADE[1] + CIDADE[3] + 12:
            continue  # nada colado na muralha
        TILES[i].append((x, y))
# nas áreas a pé, só o que se alcança; nas de teleporte, o maior pedaço da própria área
for i in list(TILES):
    if i < 27:
        TILES[i] = [p for p in TILES[i] if p in DIST]
    else:
        resto, maior = set(TILES[i]), set()
        while resto:
            parte = set(alcance(next(iter(resto)))) & resto
            resto -= parte
            if len(parte) > len(maior):
                maior = parte
        TILES[i] = sorted(maior)

# ---------------------------------------------------------------- cidade e prédios
def mv(p):
    return [round(p[0] + dx, 2), round(p[1] + dy, 2)]


c = antigo('cidade.json')
for g in c['portoes']:
    g['vao'] = mv(g['vao']) + g['vao'][2:]
c['castelo'] = mv(c['castelo']) + c['castelo'][2:]
c['lampioes'] = [mv(p) for p in c['lampioes']]
for o in c['objetos']:
    o['x'], o['y'] = mv((o['x'], o['y']))
    o['cx'], o['cy'] = mv((o['cx'], o['cy']))
for g in c['guardas']:
    g['rota'] = [mv(p) for p in g['rota']]
c['viajante'] = [mv(p) for p in c['viajante']]
c['pescador'] = mv(c['pescador'])
c['bonecos'] = [mv(p) for p in c['bonecos'] if 6 <= p[0] <= 51 and 60 <= p[1] <= 137]
c['praca'] = {'centro': mv(c['praca']['centro']), 'avenida': c['praca']['avenida'] + dx, 'caminho': [mv(p) for p in c['praca']['caminho']]}
gravar('cidade.json', c)
predios = [p for p in antigo('predios.json') if not p['id'].startswith('vila_')]
for p in predios:
    p['x'], p['y'] = p['x'] + dx, p['y'] + dy
gravar('predios.json', predios)

# ---------------------------------------------------------------- chefes e monstros
pop = json.load(open('ferramentas/mundo/populacao_antiga.json', encoding='utf-8'))
camps = antigo('acampamentos.json')
regioes = antigo('regioes.json')
tipos_camp_nomes = ('Monstro_', 'Lider_')
de_camp = lambda m: m['volta'] == 240 and m['nome'].startswith(tipos_camp_nomes)


def area_por_nivel(nivel):
    for i in range(1, 27):
        f = niveis.get(NOMES[i])
        if f and f[0] <= nivel <= f[1]:
            return i
    return 1 if nivel < 1 else 26


def area_do_antigo(m):
    """Área nova de um monstro antigo: a de mesmo nome; senão, a da faixa do nível dele."""
    if m['regiao'] in NOMES and NOMES.index(m['regiao']) < 27:
        return NOMES.index(m['regiao'])
    return area_por_nivel(m['nivel'])


ocupado = []


def longe(p, minimo):
    return all((p[0] - q[0]) ** 2 + (p[1] - q[1]) ** 2 >= minimo * minimo for q in ocupado)


def chefe_em(i):
    """Perto do meio da área, afastado de outros chefes, com espaço em volta."""
    ts = TILES[i]
    mx, my = CENTRO[i]
    for minimo in (22, 16, 11, 7, 4):
        for p in sorted(ts, key=lambda p: (p[0] - mx) ** 2 + (p[1] - my) ** 2 + rnd.random() * 120):
            if longe(p, minimo) and all(anda(p[0] + a, p[1] + b) for a in (-2, 0, 2) for b in (-2, 0, 2)):
                ocupado.append(p)
                return p
    p = rnd.choice(ts)
    ocupado.append(p)
    return p


def meio(p):
    return [p[0] + 0.5, p[1] + 0.5]


# chefes das regiões (têm ajudantes reservas)
for r in regioes:
    for b in r.get('chefes', []):
        atual = next((m for m in pop if m['tipo'] == b['tipo'] and m['chefe'] and not m['reserva']), None)
        i = area_do_antigo(atual) if atual else area_por_nivel(1)
        b['pos'] = meio(chefe_em(i))
gravar('regioes.json', regioes)

# acampamentos
for n, k in enumerate(camps):
    lider = next((m for m in pop if de_camp(m) and m['nome'].startswith('Lider_') and m['tipo'] == k.get('lider')), None)
    membros = [m for m in pop if de_camp(m) and m['tipo'] in k.get('monstros', [])]
    ref = lider or (membros[0] if membros else None)
    i = area_do_antigo(ref) if ref else min(1 + n * 3, 26)
    lo, hi = niveis.get(NOMES[i], [1, 8])
    p = chefe_em(i)
    k['area'] = NOMES[i]
    k['pos'] = meio(p)
    k['nivel'] = hi
gravar('acampamentos.json', camps)

# monstros postos no mapa
spawns_fixos_antigos = {m['nome'] for m in pop if m['nome'].startswith('Fixo_')}
grupos = collections.defaultdict(list)
chefes_fixos = []
for m in pop:
    if m['reserva'] or m['tipo'] == 'boneco' or de_camp(m) or m['nome'].startswith(('Ilha_', 'Chefe_', 'Ajudante_')):
        continue
    if m['nome'].startswith('Ilha'):
        continue
    if m['chefe']:
        chefes_fixos.append(m)
    else:
        grupos[area_do_antigo(m)].append(m)

spawns = []
for m in chefes_fixos:
    i = area_do_antigo(m)
    lo, hi = niveis.get(NOMES[i], [1, 8])
    spawns.append({'tipo': m['tipo'], 'pos': meio(chefe_em(i)), 'elite': False, 'respawn': m['volta'], 'nivel': min(250, hi + 3)})

for i in range(1, 27):
    lista = grupos.get(i, [])
    if not lista:
        viz = grupos.get(i - 1) or grupos.get(i + 1) or []
        lista = viz[:10]
    alvo = max(len(lista), 16)
    lista = [lista[k % len(lista)] for k in range(alvo)] if lista else []
    lo, hi = niveis.get(NOMES[i], [1, 8])
    ts = list(TILES[i])
    rnd.shuffle(ts)
    escolhidos = []
    minimo = 7.0
    while len(escolhidos) < len(lista) and minimo >= 1.5:
        for p in ts:
            if len(escolhidos) >= len(lista):
                break
            if longe(p, minimo):
                escolhidos.append(p)
                ocupado.append(p)
        minimo -= 1.0
    # nível sobe com a distância da cidade; os tipos mais fracos ficam nos lugares mais fáceis
    escolhidos.sort(key=lambda p: DIST.get(p, 0))
    lista.sort(key=lambda m: m['nivel'])
    for k, (p, m) in enumerate(zip(escolhidos, lista)):
        nivel = lo + int(round((hi - lo) * k / max(1, len(escolhidos) - 1)))
        spawns.append({'tipo': m['tipo'], 'pos': meio(p), 'elite': bool(m['elite']), 'respawn': m['volta'], 'nivel': max(1, min(250, nivel))})
gravar('spawns.json', spawns)

# ---------------------------------------------------------------- ilhas de teleporte
def centro_de(i):
    xs, ys = [p[0] for p in TILES[i]], [p[1] for p in TILES[i]]
    return (sum(xs) / len(xs), sum(ys) / len(ys)), ((max(xs) - min(xs)) / 2 + 1, (max(ys) - min(ys)) / 2 + 1)


ilhas = ilhas_ant
ilhas.pop('x0', None)
for k, il in enumerate(ilhas['ilhas']):
    i = 27 + k
    (cx, cy), (rx, ry) = centro_de(i)
    meio_area = min(TILES[i], key=lambda p: (p[0] - cx) ** 2 + (p[1] - cy) ** 2)
    il['centro'] = meio(meio_area)
    il['raios'] = [round(rx), round(ry)]
    if k == 5:
        il['dens'] = round(il['dens'] * 2.4, 5)  # a área da Cidadela é menor que a do mapa antigo
    # chegada: o ponto da área mais distante do chefe, com folga
    bons = [p for p in TILES[i] if all(anda(p[0] + a, p[1] + b) for a in range(-3, 4) for b in range(-3, 4))]
    chegada = max(bons or TILES[i], key=lambda p: (p[0] - meio_area[0]) ** 2 + (p[1] - meio_area[1]) ** 2)
    il['chegada'] = meio(chegada)
    il['volta'] = meio(livre_perto(chegada[0] - 4, chegada[1]))
    usados = [meio_area, chegada]
    for m in il.get('menores', []):
        p = max(rnd.sample(TILES[i], min(400, len(TILES[i]))), key=lambda p: min((p[0] - q[0]) ** 2 + (p[1] - q[1]) ** 2 for q in usados))
        usados.append(p)
        m['pos'] = meio(p)
ilhas['portal_cidade'] = [round(10.5 + dx, 1), round(110.5 + dy, 1)]
ilhas['chegada'] = ilhas['ilhas'][0]['chegada']
gravar('ilhas.json', ilhas)

print('deslocamento', (dx, dy), 'cidade', CIDADE, 'praça', PRACA)
print('monstros em spawns:', len(spawns), ' chefes fixos:', len(chefes_fixos), ' acampamentos:', len(camps))
por = collections.Counter()
for s in spawns:
    por[area_de(*s['pos'])] += 1
print('por área:', {i: por[i] for i in range(1, 27)})
