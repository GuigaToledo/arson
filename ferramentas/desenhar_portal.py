"""Arco de pedra dos portais (portal_arco.png) e as runas que brilham por cima (portal_runas.png).
As pedras são os recortes da foto do portão. O redemoinho do vão é desenhado no jogo (portal.gd):
mudar as medidas aqui pede mudar as constantes de lá.

  python ferramentas/desenhar_portal.py   (na raiz do repositório)
"""
import math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from desenhar_cidade import PEDRAS

K = 2
W, H = 440, 520
CX, CHAO = 220, 470      # meio do vão no chão
VAO = 100                # meia largura do vão (= raio do arco)
RETO = 150               # altura dos pilares até o começo do arco
ESP = 54                 # largura das pedras
FUNDO = (16, -11)        # espessura em perspectiva

r = np.random.default_rng(3)
foto = Image.open('ferramentas/hunyuan/pedras_portao.webp').convert('RGB')
cortes = [foto.crop(p) for p in PEDRAS]
tela = Image.new('RGBA', (W * K, H * K))
runas = Image.new('RGBA', (W * K, H * K))


def p(x, y):
    return (x * K, y * K)


def pedra(quad, tom=1.0):
    """Bloco: quatro cantos no sentido horário a partir do alto à esquerda, com lados de profundidade."""
    d = ImageDraw.Draw(tela)
    base = np.asarray(cortes[int(r.integers(len(cortes)))], np.float32)
    media = base.reshape(-1, 3).mean(0)
    for a, b in zip(quad, quad[1:] + quad[:1]):
        nx, ny = b[1] - a[1], a[0] - b[0]          # normal para fora
        if nx * FUNDO[0] + ny * FUNDO[1] > 0:       # lado voltado para onde a peça recua
            cor = media * (0.95 if ny < -abs(nx) else 0.48) * tom
            d.polygon([p(*a), p(*b), p(b[0] + FUNDO[0], b[1] + FUNDO[1]), p(a[0] + FUNDO[0], a[1] + FUNDO[1])],
                      fill=tuple(int(min(255, v)) for v in cor) + (255,))
    xs, ys = [q[0] for q in quad], [q[1] for q in quad]
    x0, y0, x1, y1 = min(xs), min(ys), max(xs), max(ys)
    tex = cortes[int(r.integers(len(cortes)))].resize((int((x1 - x0) * K) + 2, int((y1 - y0) * K) + 2), Image.LANCZOS)
    tex = Image.fromarray(np.clip(np.asarray(tex, np.float32) * tom * float(r.uniform(0.92, 1.12)), 0, 255).astype(np.uint8))
    m = Image.new('L', tex.size)
    ImageDraw.Draw(m).polygon([((x - x0) * K, (y - y0) * K) for x, y in quad], fill=255)
    tela.paste(tex, (int(x0 * K), int(y0 * K)), m)
    for i, (a, b) in enumerate(zip(quad, quad[1:] + quad[:1])):
        nx, ny = b[1] - a[1], a[0] - b[0]
        luz = (-nx * 0.5 - ny) > 0
        d.line([p(*a), p(*b)], fill=(225, 220, 205, 170) if luz else (18, 16, 14, 230), width=int((2.0 if luz else 3.0) * K))


def runa(x, y, tam, seed):
    g = np.random.default_rng(seed)
    d = ImageDraw.Draw(runas)
    pts = [(-.5, -1), (.5, -1), (-.5, 0), (.5, 0), (-.5, 1), (.5, 1), (0, -.5), (0, .5)]
    escolha = g.choice(len(pts), 5, replace=False)
    traco = [(x + pts[i][0] * tam, y + pts[i][1] * tam) for i in escolha]
    d.line([p(*q) for q in traco], fill=(255, 255, 255, 255), width=int(3.2 * K), joint='curve')
    d.line([p(x, y - tam), p(x, y + tam)], fill=(255, 255, 255, 255), width=int(2.6 * K))


def degrau(rx, ry, y, alt, tom):
    d = ImageDraw.Draw(tela)
    c = np.asarray(cortes[3], np.float32).reshape(-1, 3).mean(0) * tom
    lado = tuple(int(v * 0.55) for v in c) + (255,)
    topo = tuple(int(min(255, v)) for v in c) + (255,)
    d.ellipse([*p(CX - rx, y - ry + alt), *p(CX + rx, y + ry + alt)], fill=lado)
    d.rectangle([*p(CX - rx, y), *p(CX + rx, y + alt)], fill=lado)
    d.ellipse([*p(CX - rx, y - ry), *p(CX + rx, y + ry)], fill=topo, outline=(200, 195, 180, 200), width=2 * K)
    for k in range(14):
        a = k / 14 * 6.283 + 0.2
        d.line([p(CX + math.cos(a) * rx * 0.62, y + math.sin(a) * ry * 0.62), p(CX + math.cos(a) * rx, y + math.sin(a) * ry)],
               fill=(30, 28, 24, 220), width=2 * K)
        d.line([p(CX + math.cos(a) * rx, y + math.sin(a) * ry + 1), p(CX + math.cos(a) * rx, y + math.sin(a) * ry + alt)],
               fill=(30, 28, 24, 220), width=2 * K)
    d.ellipse([*p(CX - rx * 0.62, y - ry * 0.62), *p(CX + rx * 0.62, y + ry * 0.62)], outline=(30, 28, 24, 220), width=2 * K)


# o piso em degraus vai numa imagem separada: quem pisa nele tem que aparecer por cima
degrau(168, 52, CHAO - 6, 14, 0.5)
degrau(130, 38, CHAO - 14, 10, 0.64)
tela.resize((W, H), Image.LANCZOS).save('godot/assets/objetos/portal_chao.png')
tela = Image.new('RGBA', (W * K, H * K))

# pilares (de baixo para cima) com base larga e capitel
for lado in (-1, 1):
    x_in, x_out = CX + lado * VAO, CX + lado * (VAO + ESP)
    a, b = sorted((x_in, x_out))
    y = CHAO
    pedra([(a - 10, y - 30), (b + 10, y - 30), (b + 10, y), (a - 10, y)], 0.8)
    y -= 30
    for i in range(3):
        h = (RETO - 30 - 18) / 3
        pedra([(a, y - h), (b, y - h), (b, y), (a, y)], 0.95 if i % 2 else 1.08)
        y -= h
    pedra([(a - 8, y - 18), (b + 8, y - 18), (b + 8, y), (a - 8, y)], 1.15)
    for i, yy in enumerate((CHAO - 58, CHAO - 92, CHAO - 126)):
        runa((a + b) / 2, yy, 9, 20 + i + (lado > 0) * 5)

# arco de aduelas, das pontas para o meio
ay = CHAO - RETO
n = 11
ordem = sorted(range(n), key=lambda i: -abs(i - n // 2))
for i in ordem:
    a0, a1 = math.pi - math.pi * i / n, math.pi - math.pi * (i + 1) / n
    fora = VAO + ESP + (16 if i == n // 2 else 0)
    dentro = VAO - (6 if i == n // 2 else 0)
    quad = [(CX + math.cos(a0) * fora, ay - math.sin(a0) * fora), (CX + math.cos(a1) * fora, ay - math.sin(a1) * fora),
            (CX + math.cos(a1) * dentro, ay - math.sin(a1) * dentro), (CX + math.cos(a0) * dentro, ay - math.sin(a0) * dentro)]
    pedra(quad, 1.2 if i == n // 2 else (0.95 if i % 2 else 1.08))
    if i != n // 2 and i % 2 == 1:
        am = (a0 + a1) / 2
        runa(CX + math.cos(am) * (VAO + ESP * 0.5), ay - math.sin(am) * (VAO + ESP * 0.5), 8, 40 + i)

# cristal na pedra-chave
d = ImageDraw.Draw(tela)
dr = ImageDraw.Draw(runas)
topo = ay - VAO - ESP - 16
for dx, alt, larg in ((-17, 26, 8), (17, 30, 8), (0, 48, 12)):
    pts = [(CX + dx - larg, topo + 4), (CX + dx - larg, topo - alt * 0.6), (CX + dx, topo - alt), (CX + dx + larg, topo - alt * 0.6), (CX + dx + larg, topo + 4)]
    d.polygon([p(*q) for q in pts], fill=(70, 66, 82, 255), outline=(20, 18, 24, 255))
    dr.polygon([p(CX + dx - larg * 0.5, topo), p(CX + dx - larg * 0.5, topo - alt * 0.55), p(CX + dx, topo - alt * 0.85), p(CX + dx, topo)], fill=(255, 255, 255, 235))
    dr.polygon([p(CX + dx, topo), p(CX + dx, topo - alt * 0.85), p(CX + dx + larg * 0.5, topo - alt * 0.55), p(CX + dx + larg * 0.5, topo)], fill=(255, 255, 255, 150))
dr.polygon([p(CX, ay - VAO - 40), p(CX + 13, ay - VAO - 24), p(CX, ay - VAO - 8), p(CX - 13, ay - VAO - 24)], fill=(255, 255, 255, 255))

# musgo no pé e contorno
a = np.asarray(tela, np.float32) / 255.0
rgb, al = a[..., :3], a[..., 3]
ruido = np.asarray(Image.fromarray((r.random((H // 8, W // 8)) * 255).astype(np.uint8)).resize((W * K, H * K), Image.BICUBIC), np.float32) / 255.0
alto = np.arange(H * K)[:, None] / K
musgo = np.clip((alto - (CHAO - 80)) / 80, 0, 1) * np.clip(ruido * 2.4 - 1.0, 0, 1)
rgb = rgb * (1 - 0.6 * musgo[..., None]) + np.array([0.16, 0.24, 0.09]) * 0.6 * musgo[..., None]
rgb = rgb * 0.7
anel = (np.asarray(Image.fromarray((al * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(2 * K + 1)), np.float32) / 255.0) * (1 - al)
rgb = rgb * al[..., None] + np.array([0.04, 0.035, 0.03]) * anel[..., None]
al = np.clip(al + anel * 0.85, 0, 1)
final = Image.fromarray((np.dstack([np.clip(rgb, 0, 1), al]) * 255).astype(np.uint8), 'RGBA').resize((W, H), Image.LANCZOS)
final.save('godot/assets/objetos/portal_arco.png')

brilho = runas.filter(ImageFilter.GaussianBlur(3 * K))
brilho.alpha_composite(runas)
brilho.resize((W, H), Image.LANCZOS).save('godot/assets/objetos/portal_runas.png')
print('portal', final.size, 'apoio', (CX, CHAO), 'vao', VAO, 'reto', RETO)
