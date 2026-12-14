"""Gera o mundo novo de 600x600 a partir do modelo desenhado (prompts/mapa-arson-final.svg).
Por enquanto só o terreno e as áreas, para aprovação: nada aqui é usado pelo jogo ainda.

  python ferramentas/gerar_mundo.py
  -> ferramentas/mundo/mundo600.txt (um caractere por tile, como em godot/data/maps)
     ferramentas/mundo/zonas600.txt (a área de cada tile)
     docs/producao-mundo.png        (prévia com as áreas numeradas)

Camadas: a imagem base do modelo dá o mar, os rios e os lagos; os símbolos (montanhas, árvores,
vulcões) e a estrada entram por posição; cada tile de terra é da área cujo centro está mais perto
(com um ruído, para as divisas não ficarem retas).
"""
import io, os, re, base64, math
import xml.etree.ElementTree as ET
from collections import deque
import numpy as np
from PIL import Image, ImageDraw, ImageFont

L = 600
rng = np.random.default_rng(600)

# (nome, níveis, x, y no SVG de 1200, chão principal, chão secundário, quanto do secundário)
AREAS = [
    ('Cidade e fazendas', 'segura', 600, 625, '.', ':', .04), ('Vila dos Slimes', '1-8', 712, 648, '.', 'f', .18),
    ('Floresta dos Goblins', '8-12', 790, 732, 'f', '.', .30), ('Selva Tropical', '12-18', 668, 790, 'j', '.', .15),
    ('Savana dos Ankhegs', '18-24', 545, 762, '.', ',', .35), ('Acampamento Xamã', '24-30', 452, 698, ':', '.', .40),
    ('Planícies Orc', '30-36', 338, 745, '.', ':', .30), ('Colinas dos Ogros', '36-44', 362, 876, '.', 'r', .30),
    ('Colinas dos Gigantes', '44-52', 498, 918, 'r', '.', .40), ('Penhascos do Trovão', '52-60', 642, 930, 'r', ':', .25),
    ('Brejo dos Basiliscos', '60-68', 790, 880, '.', '~', .12), ('Labirinto do Minotauro', '68-76', 905, 776, ',', 'r', .12),
    ('Bosque Sombrio', '76-86', 886, 648, 'g', 'f', .30), ('Fortaleza do Lorde', '86-92', 802, 552, ':', 'r', .35),
    ('Campos Vulcânicos', '92-102', 702, 494, 'v', 'l', .05), ('Tundra Gelada', '102-112', 572, 462, 'n', 'r', .06),
    ('Montanhas do Dragão de Pedra', '112-122', 448, 532, 'r', ':', .30), ('Picos do Dragão Vermelho', '122-132', 322, 600, 'v', 'r', .25),
    ('Pântano do Dragão Verde', '132-142', 215, 704, 'g', '~', .10), ('Abismo do Dragão Negro', '142-154', 196, 540, 'w', 'r', .15),
    ('Bosque Carmesim', '154-166', 292, 428, 'f', '.', .30), ('Geleira do Dragão Glacial', '166-178', 428, 348, 'n', '~', .05),
    ('Floresta Assombrada', '178-192', 580, 314, 'g', 'f', .35), ('Picos Gelados', '192-206', 724, 338, 'n', 'r', .12),
    ('Caldeira Infernal', '206-222', 862, 404, 'v', 'l', .09), ('Covil do Dragão Ancião', '222-236', 976, 500, 'v', 'r', .20),
    ('Ilha do Vendaval', '236-250', 1070, 655, '.', 'f', .30), ('Ilha dos Ecos Antigos', '250-299', 1078, 928, ',', 'r', .15),
    ('Ilha dos Cristais do Tempo', '300-349', 122, 960, 'k', 'n', .25), ('Sombras Etéreas', '350-399', 912, 226, 'w', 'g', .25),
    ('Gelo Eterno', '400-449', 282, 222, 'n', 'k', .15), ('Caos Primordial', '450-499', 94, 348, 'v', 'w', .30),
    ('Cidadela do Fim dos Tempos', '500', 1086, 158, 'v', '#', .20),
]
SO_TELEPORTE = range(27, 33)
CIDADE = 0


def t(v):
    """SVG (1200) -> tile (600)."""
    return v / 2.0


def ruido(escala, seed):
    r = np.random.default_rng(seed)
    p = r.random((L // escala + 2, L // escala + 2))
    return np.asarray(Image.fromarray((p * 255).astype(np.uint8)).resize((L, L), Image.BICUBIC), np.float32) / 255.0


raiz = ET.parse('prompts/mapa-arson-final.svg').getroot()
def tag(e):
    return e.tag.split('}')[-1]
def href(e):
    return e.get('href') or e.get('{http://www.w3.org/1999/xlink}href')

# ---------------- mar, rios e lagos
base = next(e for e in raiz.iter() if tag(e) == 'image')
img = Image.open(io.BytesIO(base64.b64decode(href(base).split(',', 1)[1]))).convert('RGB')
px = np.asarray(img.resize((L, L), Image.BILINEAR), np.int16)
r_, g_, b_ = px[..., 0], px[..., 1], px[..., 2]
agua = ((g_ - r_ > 28) & (b_ - r_ > 34) & (b_ <= g_ + 22)) | ((r_ < 45) & (b_ > 55) & (b_ > r_ * 1.6))
# a ilha dos Cristais é azul-clara como o mar raso: dentro do contorno dela é terra
yy, xx = np.mgrid[0:L, 0:L]
for nome, cx, cy, rx, ry in (('cristais', t(122), t(972), 40, 36),):
    dentro = ((xx - cx) / rx) ** 2 + ((yy - cy) / ry) ** 2 <= 1.0
    agua[dentro] = ((r_ < 70) & (b_ > 55))[dentro]
# a do Vendaval é verde-azulada: dentro do contorno, mar é só o azul escuro e o raso bem claro
dentro = ((xx - t(1062)) / 30) ** 2 + ((yy - t(628)) / 46) ** 2 <= 1.0
agua[dentro] = ((r_ < 55) | (g_ > 172))[dentro]

# ---------------- áreas: o centro mais próximo, com divisas tortas
dx = (ruido(22, 1) - 0.5) * 34 + (ruido(7, 2) - 0.5) * 9
dy = (ruido(22, 3) - 0.5) * 34 + (ruido(7, 4) - 0.5) * 9
dist = np.stack([np.hypot(xx + dx - t(a[2]), yy + dy - t(a[3])) for a in AREAS])
dist[CIDADE] += 10  # a área segura não engole a Vila dos Slimes
zona = dist.argmin(0).astype(np.int16)

# ---------------- cada ilha de teleporte é o seu pedaço de terra inteiro, e nada além dele
def pedaco(ini):
    """Terra ligada ao ponto de terra mais próximo de `ini`."""
    terra = np.argwhere(~agua)
    y0, x0 = terra[((terra[:, 0] - ini[1]) ** 2 + (terra[:, 1] - ini[0]) ** 2).argmin()]
    visto = np.zeros((L, L), bool)
    visto[y0, x0] = True
    fila = deque([(x0, y0)])
    while fila:
        x, y = fila.popleft()
        for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if 0 <= nx < L and 0 <= ny < L and not visto[ny, nx] and not agua[ny, nx]:
                visto[ny, nx] = True
                fila.append((nx, ny))
    return visto

sem_ilhas = dist.copy()
for i in (27, 28, 31, 32):
    sem_ilhas[i] = 1e9
for i in (27, 28, 31, 32):
    ilha = pedaco((t(AREAS[i][2]), t(AREAS[i][3])))
    fora = (zona == i) & ~ilha
    zona[fora] = sem_ilhas.argmin(0)[fora]
    zona[ilha] = i

g = np.full((L, L), '.', dtype='U1')
mistura = ruido(9, 5) * 0.6 + ruido(3, 6) * 0.4
for i, a in enumerate(AREAS):
    m = zona == i
    g[m] = a[4]
    if a[6] > 0 and m.any():
        corte = np.quantile(mistura[m], 1 - a[6])
        g[m & (mistura > corte)] = a[5]

# ---------------- símbolos do desenho
def disco(cx, cy, r, c, so_terra=True):
    d = (xx - cx) ** 2 + (yy - cy) ** 2 <= r * r
    if so_terra:
        d &= ~agua
    g[d] = c

borda = ruido(3, 7)
for e in raiz.iter():
    if tag(e) != 'use':
        continue
    mm = re.match(r'translate\(([-\d.]+)[ ,]+([-\d.]+)\)(?:\s*scale\(([-\d.]+)\))?', e.get('transform', ''))
    if not mm:
        continue
    x, y, s = float(mm.group(1)), float(mm.group(2)), float(mm.group(3) or 1)
    cx, cy, h = t(x), t(y), href(e)
    if h in ('#monte', '#monteN', '#monteG', '#monteR'):
        disco(cx, cy - 2 * s, 5.2 * s, 'R', False)
    elif h == '#vulcao':
        disco(cx, cy - 2 * s, 6.0 * s, 'R', False)
        disco(cx, cy - 3 * s, 2.2 * s, 'l', False)
    elif h in ('#arvore', '#pinheiro', '#rubra', '#palma'):
        disco(cx + (borda[int(cy) % L, int(cx) % L] - .5) * 3, cy, 3.0 * s, 'j' if h == '#palma' else 'f')
    elif h == '#seca':
        disco(cx, cy, 2.4 * s, 'g')
    elif h == '#morro':
        disco(cx, cy, 2.0 * s, 'r')

# ---------------- fecha os vales (só por teleporte) com um anel de montanhas
for i in (29, 30):
    m = zona == i
    viz = np.zeros_like(m)
    for k in range(1, 6):
        viz |= np.roll(m, k, 0) | np.roll(m, -k, 0) | np.roll(m, k, 1) | np.roll(m, -k, 1)
    g[viz & ~m & ~agua] = 'R'

# mar por cima de tudo (menos das montanhas que avançam na costa)
g[agua & (g != 'R')] = '~'

# ---------------- estrada
def curvas(d):
    """Pontos ao longo de um caminho SVG feito de M, C e L."""
    partes = re.findall(r'[MCLZ]|[-\d.]+', d)
    pts, i, cmd, atual = [], 0, 'M', (0.0, 0.0)
    while i < len(partes):
        if partes[i] in 'MCLZ':
            cmd = partes[i]
            i += 1
            continue
        if cmd in ('M', 'L'):
            p = (float(partes[i]), float(partes[i + 1]))
            i += 2
            if cmd == 'L':
                pts += [(atual[0] + (p[0] - atual[0]) * k / 40, atual[1] + (p[1] - atual[1]) * k / 40) for k in range(41)]
            atual = p
        else:
            c1 = (float(partes[i]), float(partes[i + 1]))
            c2 = (float(partes[i + 2]), float(partes[i + 3]))
            p = (float(partes[i + 4]), float(partes[i + 5]))
            i += 6
            for k in range(121):
                u = k / 120
                pts.append(tuple((1 - u) ** 3 * atual[j] + 3 * (1 - u) ** 2 * u * c1[j] + 3 * (1 - u) * u * u * c2[j] + u ** 3 * p[j] for j in (0, 1)))
            atual = p
    return pts

estrada = next(e for e in raiz if tag(e) == 'path' and e.get('stroke') == '#f6e2a8')
for x, y in curvas(estrada.get('d')):
    cx, cy = t(x), t(y)
    d = (xx - cx) ** 2 + (yy - cy) ** 2 <= 2.3 ** 2
    g[d & (g == '~')] = '='                      # ponte
    g[d & (g != '=')] = ':'
# a estrada não pode entrar nas áreas de teleporte
for i in SO_TELEPORTE:
    g[(zona == i) & (g == '=')] = '~'

# ---------------- a cidade: o bloco murado de hoje, copiado para o centro
atual = open('godot/data/maps/ilha.txt', encoding='utf-8').read().split('\n')
atual = [l.rstrip('\r') for l in atual if l.strip()]
CX0, CY0, CW, CH = 5, 58, 48, 81     # cidade (6,60 45x77) e uma folga
bloco = np.array([list(l[CX0:CX0 + CW].ljust(CW, '~')) for l in atual[CY0:CY0 + CH]])
def agua_no_lugar(ox, oy):
    return int(np.isin(g[oy - 8:oy + CH + 8, ox - 2:ox + CW + 2], ['~', 'R']).sum())
# perto do centro do mundo; um pouco de montanha no lugar pode ser retirado
opcoes = [(agua_no_lugar(ox, oy) * 0.06 + math.hypot(ox + CW / 2 - 300, oy + CH / 2 - 312), ox, oy)
          for ox in range(230, 331, 2) for oy in range(240, 341, 2)]
_, OX, OY = min(opcoes)
terra = bloco != '~'
folga = g[OY - 4:OY + CH + 4, OX - 4:OX + CW + 4]
folga[folga == 'R'] = '.'
g[OY:OY + CH, OX:OX + CW][terra] = bloco[terra]
zona[OY:OY + CH, OX:OX + CW][terra] = CIDADE
# saídas da cidade ligadas à estrada
meio = (OX + CW // 2, OY + CH // 2)
for x0, y0, x1, y1 in ((meio[0], OY, meio[0], OY - 6), (meio[0], OY + CH - 1, meio[0], OY + CH + 8), (OX + CW - 1, meio[1], OX + CW + 14, meio[1])):
    for k in range(41):
        x, y = int(x0 + (x1 - x0) * k / 40), int(y0 + (y1 - y0) * k / 40)
        for ax in range(-1, 2):
            for ay in range(-1, 2):
                c = g[y + ay, x + ax]
                if c not in ('M', 'Q', 'H', 'I', 'T', 'G', 'L', 'F', 'C'):
                    g[y + ay, x + ax] = '=' if c == '~' else ':'

# borda do mundo é sempre mar
g[:3], g[-3:], g[:, :3], g[:, -3:] = '~', '~', '~', '~'

# ---------------- o que se alcança a pé
BLOQ = set('~HRMQl')
def alcance(ini):
    d = np.full((L, L), -1, np.int32)
    d[ini[1], ini[0]] = 0
    fila = deque([ini])
    anda = ~np.isin(g, list(BLOQ))
    while fila:
        x, y = fila.popleft()
        for nx, ny in ((x + 1, y), (x - 1, y), (x, y + 1), (x, y - 1)):
            if 0 <= nx < L and 0 <= ny < L and d[ny, nx] < 0 and anda[ny, nx]:
                d[ny, nx] = d[y, x] + 1
                fila.append((nx, ny))
    return d

anda = ~np.isin(g, list(BLOQ))
cand = np.argwhere(anda[OY:OY + CH, OX:OX + CW])
c = cand[np.argmin(((cand - [CH // 2, CW // 2]) ** 2).sum(1))]
d = alcance((int(OX + c[1]), int(OY + c[0])))

os.makedirs('ferramentas/mundo', exist_ok=True)
import json
json.dump({'desloca': [int(OX) - CX0, int(OY) - CY0], 'areas': [{'nome': a[0], 'centro': [t(a[2]), t(a[3])]} for a in AREAS]},
          open('ferramentas/mundo/info.json', 'w', encoding='utf-8'), ensure_ascii=False, indent=1)
open('ferramentas/mundo/mundo600.txt', 'w', encoding='utf-8', newline='\n').write('\n'.join(''.join(l) for l in g) + '\n')
letras = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefg'
open('ferramentas/mundo/zonas600.txt', 'w', encoding='utf-8', newline='\n').write(
    '\n'.join(''.join(letras[z] if g[y, x] != '~' else '.' for x, z in enumerate(l)) for y, l in enumerate(zona)) + '\n')

# ---------------- relatório e prévia
print('cidade em', (OX, OY, CW, CH), 'terra %.0f%%' % (100 * (g != '~').mean()))
problemas = []
for i, a in enumerate(AREAS):
    m = (zona == i) & anda
    chega = (d >= 0) & m
    frac = chega.sum() / max(1, m.sum())
    passos = int(np.median(d[chega])) if chega.any() else -1
    print('%2d %-28s tiles=%6d alcanca=%3.0f%% passos=%4d' % (i, a[0], m.sum(), 100 * frac, passos))
    if (i in SO_TELEPORTE) == (frac > 0.05):
        problemas.append(a[0])
print('PROBLEMAS:', problemas if problemas else 'nenhum')

COR = {'~': (22, 50, 84), '.': (86, 130, 60), ':': (150, 116, 76), ',': (208, 184, 128), '#': (140, 138, 134), 'f': (42, 92, 46),
       'r': (132, 122, 108), 'R': (84, 74, 72), 'n': (226, 234, 242), 'j': (30, 120, 78), 'g': (92, 92, 76), 'v': (112, 52, 40),
       'w': (72, 46, 92), 'k': (96, 150, 170), 'l': (240, 118, 30), '=': (170, 130, 80), 'M': (190, 186, 178), 'Q': (210, 205, 196),
       'H': (176, 82, 60), 'I': (176, 82, 60), 'T': (230, 220, 180)}
rgb = np.zeros((L, L, 3), np.uint8)
rgb[:] = (150, 150, 150)
for ch, cor in COR.items():
    rgb[g == ch] = cor
esc = 2
prev = Image.fromarray(rgb).resize((L * esc, L * esc), Image.NEAREST)
tela = Image.new('RGB', (L * esc + 330, L * esc), (24, 22, 20))
tela.paste(prev, (0, 0))
dr = ImageDraw.Draw(tela)
f = ImageFont.truetype('C:/Windows/Fonts/arialbd.ttf', 17)
fp = ImageFont.truetype('C:/Windows/Fonts/arial.ttf', 17)
for i, a in enumerate(AREAS):
    m = zona == i
    ys, xs = np.nonzero(m & (g != '~'))
    if i == CIDADE:
        px_, py_ = (OX + CW / 2) * esc, (OY + CH / 2) * esc
    elif len(xs):
        k = np.argmin((xs - t(a[2])) ** 2 + (ys - t(a[3])) ** 2)
        px_, py_ = xs[k] * esc, ys[k] * esc
    else:
        px_, py_ = a[2], a[3]
    dr.ellipse([px_ - 13, py_ - 13, px_ + 13, py_ + 13], fill=(18, 14, 10), outline=(255, 220, 120), width=2)
    s = str(i)
    dr.text((px_ - dr.textlength(s, font=f) / 2, py_ - 10), s, font=f, fill=(255, 236, 170))
    dr.text((L * esc + 14, 12 + i * 36), '%d. %s' % (i, a[0]), font=f, fill=(245, 236, 214))
    dr.text((L * esc + 38, 30 + i * 36), 'nível ' + a[1], font=fp, fill=(165, 155, 135))
tela.save('docs/producao-mundo.png', optimize=True)
