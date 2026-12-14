"""Árvores e plantas: tronco com raízes e galhos, copa feita folha a folha, pinheiros em
camadas de ramos, samambaias de frondes, arbustos e flores. Chamado no fim de desenhar_pecas.py.

  python3 ferramentas/desenhar_arvores.py [nome ...]
"""
import os, json, math
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from desenhar_pecas_base import OUT, ANCHORS, smooth_noise

K = 2  # superamostragem sobre a imagem final (o jogo usa escala 0.5 nela)
ARVORES = {}


class Tela:
    def __init__(self, w, h, apoio):
        self.w, self.h = w * K, h * K
        self.ox, self.oy = apoio[0] * K, apoio[1] * K
        self.img = Image.new('RGBA', (self.w, self.h))
        self.d = ImageDraw.Draw(self.img)

    def p(self, x, y):
        """x para a direita e y para CIMA, em pixels da imagem final, a partir do pé."""
        return (self.ox + x * K, self.oy - y * K)

    def poli(self, pts, cor):
        self.d.polygon([self.p(*q) for q in pts], fill=_rgb(cor))

    def linha(self, a, b, cor, larg):
        self.d.line([self.p(*a), self.p(*b)], fill=_rgb(cor), width=max(1, int(larg * K)))

    def disco(self, x, y, rx, ry, cor):
        cx, cy = self.p(x, y)
        self.d.ellipse([cx - rx * K, cy - ry * K, cx + rx * K, cy + ry * K], fill=_rgb(cor))

    def salvar(self, nome, contorno=True):
        a = np.asarray(self.img, np.float32) / 255.0
        rgb, al = a[..., :3], a[..., 3]
        # manchas de luz e sombra para a folhagem não ficar uniforme
        big = smooth_noise(self.w, self.h, 30 * K, 5)
        fino = smooth_noise(self.w, self.h, 3 * K, 6)
        rgb = rgb * (0.86 + 0.28 * big)[..., None] * (0.92 + 0.16 * fino)[..., None]
        # tom do jogo: um pouco menos saturado e mais fechado
        cinza = rgb.mean(-1, keepdims=True)
        rgb = (cinza + (rgb - cinza) * 0.86) * 0.88
        if contorno:
            m = Image.fromarray((al * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(2 * K + 1))
            anel = (np.asarray(m, np.float32) / 255.0) * (1 - al)
            rgb = rgb * al[..., None] + np.array([0.05, 0.05, 0.03]) * anel[..., None]
            al = np.clip(al + anel * 0.8, 0, 1)
        img = Image.fromarray((np.dstack([np.clip(rgb, 0, 1), al]) * 255).astype(np.uint8), 'RGBA')
        img = img.resize((self.w // K, self.h // K), Image.LANCZOS)
        bb = img.getchannel('A').point(lambda v: 255 if v > 6 else 0).getbbox()
        img = img.crop(bb)
        img.save(os.path.join(OUT, nome + '.png'))
        ANCHORS[nome] = [round(self.ox / K - bb[0], 1), round(self.oy / K - bb[1], 1)]
        print(nome, img.size, ANCHORS[nome])


def _rgb(c):
    return tuple(int(max(0, min(1, v)) * 255) for v in c[:3]) + (255,)


def mix(a, b, t):
    return tuple(a[i] + (b[i] - a[i]) * t for i in range(3))


def vezes(c, f):
    return tuple(v * f for v in c)


def arvore(nome):
    def dec(fn):
        ARVORES[nome] = lambda: fn(nome)
        return fn
    return dec


# ------------------------------------------------------------ madeira
def galho(t, r, pts, l0, l1, casca):
    """Galho afilado ao longo de uma linha quebrada, com o lado direito na sombra e casca riscada."""
    n = 14
    cam = []
    for i in range(n + 1):
        u = i / n
        a = [(1 - u) * pts[0][k] + u * pts[1][k] for k in (0, 1)]
        b = [(1 - u) * pts[1][k] + u * pts[2][k] for k in (0, 1)]
        cam.append(((1 - u) * a[0] + u * b[0], (1 - u) * a[1] + u * b[1], l0 + (l1 - l0) * u))
    for (x0, y0, w0), (x1, y1, w1) in zip(cam, cam[1:]):
        dx, dy = x1 - x0, y1 - y0
        d = math.hypot(dx, dy) or 1
        nx, ny = -dy / d, dx / d
        if nx < 0:
            nx, ny = -nx, -ny
        for f0, f1, tom in ((-0.5, -0.2, 1.3), (-0.2, 0.18, 1.0), (0.18, 0.5, 0.62)):
            t.poli([(x0 + nx * w0 * f0, y0 + ny * w0 * f0), (x0 + nx * w0 * f1, y0 + ny * w0 * f1),
                    (x1 + nx * w1 * f1, y1 + ny * w1 * f1), (x1 + nx * w1 * f0, y1 + ny * w1 * f0)], vezes(casca, tom))
        t.disco(x1 - w1 * 0.02, y1, w1 * 0.3, w1 * 0.3, casca)
    for _ in range(int(l0 * 1.3)):
        i = int(r.integers(0, n))
        x, y, w = cam[i]
        if w < 11:
            continue
        fx = float(r.uniform(-0.45, 0.45)) * w
        t.linha((x + fx, y), (x + fx + float(r.uniform(-1.5, 1.5)), y + float(r.uniform(5, 14))),
                vezes(casca, float(r.choice([0.5, 0.62, 1.42]))), 1.3)


def tronco(t, r, alt, larg, casca, curva=10, raizes=5):
    for i in range(raizes):
        lado = -1 if i % 2 == 0 else 1
        fim = lado * float(r.uniform(larg * 0.6, larg * 1.15))
        galho(t, r, [(lado * larg * 0.12, larg * 0.9), (lado * larg * 0.42, larg * 0.08), (fim, float(r.uniform(-4, 5)))],
              larg * 0.42, 3, casca)
    topo = (curva * 0.4, alt)
    galho(t, r, [(0, 3), (curva, alt * 0.5), topo], larg, larg * 0.62, casca)
    return topo


# ------------------------------------------------------------ folhagem
def folha(t, x, y, comp, ang, cor):
    ca, sa = math.cos(ang), math.sin(ang)
    lg = comp * 0.34
    ponta, pe = (x + ca * comp * 0.6, y + sa * comp * 0.6), (x - ca * comp * 0.45, y - sa * comp * 0.45)
    t.poli([pe, (x - sa * lg, y + ca * lg), ponta], vezes(cor, 1.14))
    t.poli([pe, (x + sa * lg, y - ca * lg), ponta], vezes(cor, 0.86))


def copa(t, r, cachos, escura, media, clara, comp=11.0, dens=1.0):
    """cachos = [(x, y, profundidade, raio)]. Os de trás são desenhados primeiro."""
    for cx, cy, z, rad in sorted(cachos, key=lambda c: c[2]):
        fundo = 0.72 + 0.28 * max(0.0, min(1.0, (z + 1) / 2))
        for _ in range(9):  # miolo escuro para não aparecer buraco
            a, d = r.uniform(0, 6.28), r.uniform(0, 0.45) * rad
            t.disco(cx + math.cos(a) * d, cy + math.sin(a) * d * 0.8, rad * 0.55, rad * 0.45, vezes(escura, fundo * 0.9))
        pontos = []
        for _ in range(int(rad * rad * 0.16 * dens)):
            a, d = r.uniform(0, 6.28), math.sqrt(r.uniform(0, 1.12))
            dx, dy = math.cos(a) * d, math.sin(a) * d
            nz = math.sqrt(max(0.0, 1 - min(1.0, d * d)))
            luz = max(0.0, min(1.0, 0.18 - dx * 0.34 + dy * 0.62 + nz * 0.22 + r.uniform(-0.16, 0.16)))
            pontos.append((luz, cx + dx * rad, cy + dy * rad * 0.86))
        for luz, x, y in sorted(pontos, key=lambda p: p[0]):
            cor = mix(escura, media, luz * 2) if luz < 0.5 else mix(media, clara, (luz - 0.5) * 2)
            folha(t, x, y, comp * r.uniform(0.75, 1.2), r.uniform(-2.6, -0.5), vezes(cor, fundo))


def frondosa(nome, seed, escura, media, clara, casca=(0.33, 0.24, 0.16), alt=190, larg=44, raio=1.0, alta=1.0, comp=11.5):
    r = np.random.default_rng(seed)
    t = Tela(540, 600, (270, 560))
    topo = (float(r.uniform(-6, 10)), alt)
    centro_y = alt + 110 * alta
    cachos = [(0.0, centro_y + 30 * alta, -0.2, 100 * raio)]
    for i in range(6):
        a = math.pi * (i / 5) * 1.3 - math.pi * 0.15 + r.uniform(-0.2, 0.2)
        cachos.append((math.cos(a) * 112 * raio + r.uniform(-12, 12), centro_y + (math.sin(a) * 92 - 20) * alta + r.uniform(-10, 10),
                       r.uniform(-1, 0.4), r.uniform(62, 78) * raio))
    for i in range(3):
        cachos.append((r.uniform(-70, 70) * raio, centro_y + r.uniform(-50, 40) * alta, r.uniform(0.5, 1.0), r.uniform(56, 70) * raio))
    # ramos de trás da copa primeiro, depois o tronco na frente
    for cx, cy, z, rad in cachos[1:6]:
        if z < 0:
            galho(t, r, [(topo[0] * 0.5, alt * 0.78), (cx * 0.35, cy - 45), (cx * 0.85, cy)], larg * 0.3, 3, vezes(casca, 0.8))
    topo = tronco(t, r, alt, larg, casca, curva=float(r.uniform(-14, 14)))
    for cx, cy, z, rad in (cachos[1], cachos[3], cachos[5], cachos[0]):
        galho(t, r, [(topo[0], alt - 14), (cx * 0.3, alt + 34), (cx * 0.7, cy - 12)], larg * 0.42, 4, casca)
    copa(t, r, cachos, escura, media, clara, comp)
    t.salvar(nome)


VERDE = ((0.07, 0.15, 0.07), (0.19, 0.34, 0.13), (0.45, 0.58, 0.21))
VERDE_AZ = ((0.05, 0.13, 0.11), (0.12, 0.28, 0.21), (0.30, 0.48, 0.31))
OUTONO = ((0.28, 0.09, 0.05), (0.62, 0.26, 0.08), (0.90, 0.58, 0.14))
AMARELO = ((0.30, 0.17, 0.05), (0.66, 0.45, 0.09), (0.93, 0.76, 0.24))
MUSGO = ((0.05, 0.09, 0.06), (0.12, 0.20, 0.11), (0.27, 0.36, 0.17))
SELVA = ((0.02, 0.12, 0.08), (0.05, 0.30, 0.16), (0.24, 0.55, 0.20))
SELVA2 = ((0.07, 0.14, 0.03), (0.22, 0.35, 0.07), (0.53, 0.64, 0.14))

arvore('arvore')(lambda n: frondosa(n, 11, *VERDE))
arvore('arvore2')(lambda n: frondosa(n, 512, *VERDE, alt=215, larg=38, raio=0.88, alta=1.2))
arvore('arvore3')(lambda n: frondosa(n, 913, *VERDE, alt=165, larg=50, raio=1.08, alta=0.82))
arvore('arvore_outono')(lambda n: frondosa(n, 12, *OUTONO, alt=200))
arvore('arvore_outono2')(lambda n: frondosa(n, 612, *AMARELO, casca=(0.62, 0.58, 0.5), alt=215, larg=34, raio=0.86, alta=1.18))
arvore('arvore_escura')(lambda n: frondosa(n, 13, *MUSGO, casca=(0.24, 0.19, 0.14)))
arvore('arvore_escura2')(lambda n: frondosa(n, 713, *MUSGO, casca=(0.24, 0.19, 0.14), alt=205, larg=40, raio=0.9, alta=1.12))


def cipos(t, r, quantos, largura, y0, cor):
    for _ in range(quantos):
        x = float(r.uniform(-largura, largura))
        y = y0 + float(r.uniform(-20, 40))
        comp = float(r.uniform(50, 130))
        ant = (x, y)
        for i in range(1, 13):
            q = (x + math.sin(i * 0.7 + x) * 3, y - comp * i / 12)
            t.linha(ant, q, vezes(cor, 0.7), 1.6)
            ant = q
            if i % 2 == 0:
                folha(t, q[0], q[1], 9, r.uniform(-2.8, -0.3), cor)


def selva(nome, seed, cores, **kw):
    r = np.random.default_rng(seed)
    t = Tela(560, 610, (280, 570))
    alt = kw.get('alt', 215)
    casca = (0.28, 0.22, 0.14)
    tronco(t, r, alt, 50, casca, curva=float(r.uniform(-12, 12)), raizes=7)
    cy = alt + 100
    cachos = [(0.0, cy + 25, -0.2, 104)]
    for i in range(7):
        a = math.pi * (i / 6) * 1.25 - math.pi * 0.12
        cachos.append((math.cos(a) * 150 + r.uniform(-10, 10), cy + math.sin(a) * 62 - 14, r.uniform(-1, 0.5), r.uniform(56, 72)))
    cachos += [(-55.0, cy - 12, 0.8, 70), (60.0, cy - 5, 0.9, 66), (5.0, cy + 75, 0.6, 62)]
    for cx, y, z, rad in (cachos[1], cachos[3], cachos[5], cachos[7]):
        galho(t, r, [(0, alt - 25), (cx * 0.28, alt + 40), (cx * 0.75, y - 8)], 20, 4, casca)
    copa(t, r, cachos, *cores, comp=15.0, dens=0.72)
    # trepadeira subindo pelo tronco e cipós pendurados
    for i in range(60):
        y = i / 60 * alt
        folha(t, math.sin(i * 0.55) * 22 + float(r.uniform(-4, 4)), y, 10, r.uniform(-2.8, -0.3), vezes(cores[1], float(r.uniform(0.9, 1.3))))
    cipos(t, r, 7, 150, cy - 38, cores[1])
    t.salvar(nome)


arvore('arvore_selva')(lambda n: selva(n, 120, SELVA))
arvore('arvore_selva2')(lambda n: selva(n, 121, SELVA2, alt=240))


def morta(nome, seed):
    r = np.random.default_rng(seed)
    t = Tela(420, 500, (210, 450))
    casca = (0.34, 0.29, 0.25)
    alt = 190
    topo = tronco(t, r, alt, 42, casca, curva=float(r.uniform(-22, 22)), raizes=6)

    def ramo(x, y, ang, comp, lg, nivel):
        fx, fy = x + math.cos(ang) * comp, y + math.sin(ang) * comp
        meio = ((x + fx) / 2 + float(r.uniform(-14, 14)), (y + fy) / 2 + float(r.uniform(-4, 16)))
        galho(t, r, [(x, y), meio, (fx, fy)], lg, max(1.5, lg * 0.45), vezes(casca, 1.0 - 0.06 * nivel))
        if nivel < 3:
            for s in (-1, 1):
                ramo(fx, fy, ang + s * float(r.uniform(0.35, 0.85)), comp * float(r.uniform(0.55, 0.75)), lg * 0.5, nivel + 1)

    for ang, comp, h in ((2.45, 90, 0.82), (0.75, 98, 0.9), (1.75, 112, 1.0), (1.2, 74, 1.0)):
        ramo(topo[0] * h, alt * h - 4, ang + float(r.uniform(-0.2, 0.2)), comp, 24, 1)
    t.disco(-4, alt * 0.55, 7, 13, vezes(casca, 0.55))  # oco no tronco
    t.disco(-3, alt * 0.55 - 1, 4.5, 9.5, (0.09, 0.07, 0.05))
    t.salvar(nome)


arvore('arvore_morta')(lambda n: morta(n, 90))
arvore('arvore_morta2')(lambda n: morta(n, 190))


def pinheiro(nome, seed, neve=False, andares=8, larg=118, alt=400):
    r = np.random.default_rng(seed)
    t = Tela(340, 520, (170, 480))
    tronco(t, r, alt * 0.55, 30, (0.28, 0.19, 0.12), curva=0, raizes=4)
    for i in range(andares):
        u = i / (andares - 1)
        y = 92 + u * (alt - 130)
        w = larg * (1 - u * 0.76)
        for camada, (tom, desce) in enumerate(((0.55, 10), (1.0, 0))):
            ramos = 17 - i
            for j in range(ramos):
                f = (j + float(r.uniform(-0.3, 0.3))) / (ramos - 1) * 2 - 1
                ex, ey = f * w * (1.0 - 0.1 * camada), y - 34 + 24 * f * f - desce + float(r.uniform(-7, 7))
                sx, sy = f * w * 0.12, y + 24
                passos = 11
                for k in range(passos + 1):
                    s = k / passos
                    x, yy = sx + (ex - sx) * s, sy + (ey - sy) * s + math.sin(s * math.pi) * 7
                    luz = 0.8 - 0.3 * f + 0.25 * (1 - s) * 0 + 0.2 * s
                    cor = vezes(mix((0.06, 0.17, 0.11), (0.16, 0.34, 0.17), luz - 0.45), tom)
                    for lado in (-1, 1):
                        folha(t, x + lado * 3, yy - 2, 17 * (1.1 - 0.4 * s), -math.pi / 2 + lado * 0.75 + f * 0.5, cor)
                    if neve and camada == 1 and 0.1 < s < 0.92:
                        t.disco(x + float(r.uniform(-3, 3)), yy + 3.5, 7.5 * (1.1 - 0.5 * s), 3.4, (0.74, 0.8, 0.9))
                        t.disco(x - 1, yy + 5, 5.5 * (1.1 - 0.5 * s), 2.4, (0.96, 0.97, 1.0))
    base, topo = alt - 52, alt + 12  # ponteira: agulhas curtas cada vez mais estreitas
    t.linha((0, base), (0, topo), (0.1, 0.22, 0.13), 4)
    for k in range(16):
        u = k / 15
        y, meia = base + (topo - base - 6) * u, 21 * (1 - u) + 3
        for lado in (-1, 1):
            folha(t, lado * meia * 0.5, y - 3, meia * 1.15, -math.pi / 2 + lado * 0.95, vezes((0.12, 0.27, 0.15), 0.85 + 0.35 * (lado < 0)))
        if neve and k % 3 == 0:
            t.disco(-meia * 0.25, y + 1, meia * 0.5 + 1, 2.4, (0.95, 0.96, 1.0))
    t.salvar(nome)


arvore('pinheiro')(lambda n: pinheiro(n, 14))
arvore('pinheiro2')(lambda n: pinheiro(n, 414, andares=9, larg=98, alt=440))
arvore('pinheiro_neve')(lambda n: pinheiro(n, 14, neve=True))
arvore('pinheiro_neve2')(lambda n: pinheiro(n, 414, neve=True, andares=9, larg=98, alt=440))


# ------------------------------------------------------------ plantas
def samambaia(nome, seed, frondes=13, cor=(0.2, 0.42, 0.14)):
    r = np.random.default_rng(seed)
    t = Tela(300, 240, (150, 180))
    ordem = sorted(range(frondes), key=lambda i: -math.sin(i / frondes * 6.283))
    for i in ordem:
        a = i / frondes * 6.283 + float(r.uniform(-0.2, 0.2))
        ex, ey = math.cos(a) * float(r.uniform(68, 108)), math.sin(a) * float(r.uniform(30, 48))
        sobe = float(r.uniform(46, 72))
        tom = 0.8 + 0.35 * (1 - (math.sin(a) + 1) / 2)
        ant = (0.0, 6.0)
        for k in range(1, 17):
            s = k / 16
            q = (ex * s, 6 + (ey - 6) * s + math.sin(s * 2.6) * sobe)
            t.linha(ant, q, vezes(cor, tom * 0.8), 2.2 * (1 - s) + 1)
            d = math.atan2(q[1] - ant[1], q[0] - ant[0])
            comp = 21 * (1 - s * 0.75)
            for lado in (-1, 1):
                folha(t, q[0] + math.cos(d + lado * 1.25) * comp * 0.45, q[1] + math.sin(d + lado * 1.25) * comp * 0.45,
                      comp, d + lado * 1.05, vezes(cor, tom * (1.0 + 0.45 * s)))
            ant = q
    t.salvar(nome)


arvore('samambaia')(lambda n: samambaia(n, 131))
arvore('samambaia2')(lambda n: samambaia(n, 231, 9, (0.28, 0.46, 0.12)))


def arbusto(nome, seed, cores, frutos=None):
    r = np.random.default_rng(seed)
    t = Tela(300, 240, (150, 190))
    cachos = [(0.0, 46.0, 0.2, 48), (-48.0, 30.0, -0.3, 36), (46.0, 28.0, -0.1, 38), (-16.0, 24.0, 0.9, 32), (26.0, 18.0, 1.0, 28)]
    copa(t, r, cachos, *cores, comp=10.0)
    if frutos:
        for _ in range(26):
            cx, cy, _z, rad = cachos[int(r.integers(len(cachos)))]
            x, y = cx + float(r.uniform(-0.7, 0.7)) * rad, cy + float(r.uniform(-0.45, 0.7)) * rad
            t.disco(x, y, 4.6, 4.6, vezes(frutos, 0.7))
            t.disco(x - 1.2, y + 1.2, 2.6, 2.6, mix(frutos, (1, 1, 1), 0.25))
    t.salvar(nome)


arvore('arbusto')(lambda n: arbusto(n, 41, VERDE))
arvore('arbusto2')(lambda n: arbusto(n, 42, MUSGO, (0.75, 0.09, 0.12)))


def flores(nome, seed, petala, miolo=(0.95, 0.75, 0.15)):
    r = np.random.default_rng(seed)
    t = Tela(260, 200, (130, 160))
    pes = sorted([(float(r.uniform(-62, 62)), float(r.uniform(-18, 22))) for _ in range(13)], key=lambda p: -p[1])
    for x, y in pes:
        for _ in range(9):
            folha(t, x + float(r.uniform(-13, 13)), y + float(r.uniform(0, 8)), float(r.uniform(11, 19)),
                  float(r.uniform(0.3, 2.8)), vezes((0.22, 0.42, 0.14), float(r.uniform(0.8, 1.25))))
        topo = (x + float(r.uniform(-7, 7)), y + float(r.uniform(17, 32)))
        t.linha((x, y), topo, (0.2, 0.34, 0.11), 1.8)
        for k in range(6):
            a = k / 6 * 6.283
            t.disco(topo[0] + math.cos(a) * 5.2, topo[1] + math.sin(a) * 3.6, 4.2, 3.1, vezes(petala, 0.82 + 0.28 * max(0, math.sin(a))))
        t.disco(topo[0], topo[1], 3.2, 2.4, miolo)
    t.salvar(nome)


arvore('flores')(lambda n: flores(n, 51, (0.93, 0.9, 0.84)))
arvore('flores2')(lambda n: flores(n, 52, (0.82, 0.16, 0.2)))
arvore('flores3')(lambda n: flores(n, 53, (0.45, 0.35, 0.85)))


def desenhar(nomes=None):
    for n, fn in ARVORES.items():
        if not nomes or n in nomes:
            fn()


if __name__ == '__main__':
    import sys
    desenhar(sys.argv[1:])
    caminho = os.path.join(OUT, 'ancoras.json')
    atual = json.load(open(caminho))
    atual.update(ANCHORS)
    json.dump(atual, open(caminho, 'w'), indent=1)
