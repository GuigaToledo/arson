"""Decorações ao ar livre (cidade, cemitério, caverna e acampamentos). Chamado no fim de
desenhar_pecas.py, que o build do site roda. A posição no chão de cada peça é a que as ilhas
esperam: mudar tamanho ou origem mexe nas colisões.
"""
import math
import numpy as np
from deco_base import *
from desenhar_pecas_base import wheel_tex, shingles

OBJETOS = {}


def objeto(nome, w, h, origem):
    def dec(fn):
        def desenha():
            c = Big(w, h, origem)
            fn(c)
            c.save(nome)
        OBJETOS[nome] = desenha
        return fn
    return dec


def anel(cor, seed):
    yy, xx = np.mgrid[0:64, 0:64]
    d = np.hypot(xx - 31.5, yy - 31.5) + smooth_noise(64, 64, 8, seed) * 4
    v = 0.88 + 0.22 * np.sin(d * 1.15)
    return np.clip(np.array(cor, np.float32) * v[..., None], 0, 1).astype(np.float32)


def aduelas(cor, seed, n=14):
    """Ripas em pé para peças redondas."""
    img = grao(cor, seed, deitado=False).copy()
    r = np.random.default_rng(seed)
    for k in range(n):
        a, b = int(k * 128 / n), int((k + 1) * 128 / n)
        img[:, a:b] *= r.uniform(0.82, 1.16)
        img[:, a:a + 2] *= 0.4
    return np.clip(img, 0, 1).astype(np.float32)


def barril_em(c, x, y, z=0.0, r=0.36, h=0.95, seed=6):
    perfil = lambda t: r * (0.86 + 0.16 * math.sin(math.pi * t))
    torno(c, x, y, z, h, perfil, aduelas(CARVALHO, seed), faixas=[(0.07, 0.14, FERRO), (0.26, 0.32, FERRO), (0.7, 0.76, FERRO), (0.88, 0.95, FERRO)],
          topo=tabuas(MEL, seed + 1, 5, pregos=False), brilho=0.12)
    bola(c, x + r * 0.42, y + r * 0.62, z + h * 0.5, 0.035, (0.14, 0.09, 0.05))


def caixote(c, x, y, z, s, seed):
    """Caixote com moldura e travessa em diagonal nas duas faces."""
    bloco(c, x, y, z, s, s, s, tabuas(CARVALHO, seed, 5), tabuas(MEL, seed + 1, 5), filete=False)
    ripa = grao(MEL, seed + 2)
    e = s * 0.13
    for frente in (True, False):
        def f(u, v, du, dv, sh, tex=ripa, fora=0.004, frente=frente):
            if frente:
                c.face((x + u, y + s + fora, z + v + dv), (du, 0, 0), (0, 0, -dv), tex, sh)
            else:
                c.face((x + s + fora, y + s - u, z + v + dv), (0, -du, 0), (0, 0, -dv), tex, sh * 0.66)
        if frente:
            c.face((x + e * 0.6, y + s + 0.003, z + e * 0.5), (s - e * 1.9, 0, s - e * 1.7), (0, 0, e * 1.1), ripa, 0.78)
        else:
            c.face((x + s + 0.003, y + s - e * 0.6, z + e * 0.5), (0, -(s - e * 1.9), s - e * 1.7), (0, 0, e * 1.1), ripa, 0.52)
        for u, v, du, dv in ((0, 0, s, e), (0, s - e, s, e), (0, 0, e, s), (s - e, 0, e, s)):
            f(u, v, du, dv, 0.95)
        f(0, s - 0.022, s, 0.022, 1.45, fora=0.006)
        f(e, s - e - 0.02, s - 2 * e, 0.02, 0.4, fora=0.006)
    c.face((x, y, z + s + 0.003), (s, 0, 0), (0, e, 0), ripa, 1.1)
    c.face((x + s - e, y, z + s + 0.004), (e, 0, 0), (0, s, 0), ripa, 1.0)


@objeto('barril', 160, 190, (80, 145))
def barril(c):
    barril_em(c, 0, 0)


@objeto('caixotes', 240, 240, (110, 175))
def caixotes(c):
    caixote(c, -0.5, -0.1, 0, 0.6, 201)
    caixote(c, 0.15, -0.5, 0, 0.6, 204)
    caixote(c, -0.25, -0.35, 0.6, 0.55, 207)


@objeto('cerca', 320, 230, (60, 150))
def cerca(c):
    casca = aduelas(NOGUEIRA, 211, 6)
    for i in range(6):
        h = 0.98 + 0.08 * math.sin(i * 2.1)
        torno(c, i * 0.6 + 0.06, 0.06, 0, h, cone(0.075, 0.062), casca, topo=anel(MEL, 212))
        if i < 5:
            for z, s in ((0.34, 213), (0.74, 214)):
                torto = 0.035 * math.sin(i * 3.3 + z * 9)
                c.face((i * 0.6 + 0.08, 0.1, z + 0.11), (0.6, 0, torto), (0, 0, -0.11), grao(CARVALHO, s + i), 0.92, (0.6, 0.11))
                c.face((i * 0.6 + 0.08, 0.04, z + 0.11), (0.6, 0, torto), (0, 0.06, 0), grao(MEL, s + i), 1.0, (0.6, 0.06))
        bola(c, i * 0.6 + 0.06, 0.13, 0.8, 0.022, (0.1, 0.08, 0.07))


@objeto('banco', 240, 180, (80, 120))
def banco(c):
    m = grao(NOGUEIRA, 215)
    for x in (0.08, 1.4):
        bloco(c, x, 0.04, 0, 0.13, 0.3, 0.4, m)
    bloco(c, 0.14, 0.15, 0.14, 1.32, 0.08, 0.08, m)
    bloco(c, -0.1, -0.02, 0.4, 1.8, 0.42, 0.1, grao(CARVALHO, 216), tabuas(MEL, 217, 3))


@objeto('poco', 320, 340, (160, 255))
def poco(c):
    p = pedra(0.95, 0.35, 221)
    m = grao(NOGUEIRA, 222, deitado=False)
    torno(c, 0, 0, 0, 0.66, reto(0.78), p, voltas=1.0, topo=liso((0.3, 0.29, 0.28)))
    torno(c, 0, 0, 0.66, 0.11, reto(0.85), pedra(1.2, 0.0, 223), topo=pedra(1.3, 0.0, 224))
    torno(c, 0, 0, 0.771, 0.004, reto(0.6), liso((0.05, 0.12, 0.17)), topo=liso((0.05, 0.13, 0.19)), borda=False)
    c.face((-0.3, -0.3, 0.78), (0.36, 0, 0), (0, 0.18, 0), liso((0.3, 0.5, 0.62)), 0.5, disk=True)
    bloco(c, -0.86, -0.08, 0.6, 0.16, 0.16, 1.5, m)
    bloco(c, -0.72, -0.035, 1.72, 1.44, 0.07, 0.07, grao(CARVALHO, 225))
    torno(c, 0.04, 0.04, 1.18, 0.55, reto(0.012), liso((0.55, 0.45, 0.28)), borda=False)
    bloco(c, 0.72, -0.08, 0.6, 0.16, 0.16, 1.5, m)
    torno(c, 0.04, 0.06, 0.98, 0.26, cone(0.13, 0.17), aduelas(MEL, 226, 9), faixas=[(0.15, 0.27, FERRO), (0.72, 0.84, FERRO)], topo=liso((0.1, 0.24, 0.34)))
    bloco(c, 0.88, -0.03, 1.73, 0.2, 0.05, 0.05, metal())
    bloco(c, 1.03, -0.02, 1.52, 0.05, 0.04, 0.25, metal())
    telha = shingles(base=(0.46, 0.17, 0.1), seed=227, rows=9)
    c.roof(-1.12, -0.72, 2.06, 2.24, 1.44, 0.6, telha, tabuas(CARVALHO, 228, 6, False))
    bloco(c, -1.16, -0.05, 2.64, 2.32, 0.1, 0.07, grao(NOGUEIRA, 229))
    bloco(c, -1.14, 0.7, 2.03, 2.28, 0.04, 0.07, grao(NOGUEIRA, 230))


def saco(c, x, y, z, cor=(0.66, 0.53, 0.32), esc=1.0):
    torno(c, x, y, z, 0.42 * esc, pintas([(0, .15 * esc), (.3, .23 * esc), (.68, .14 * esc), (.8, .055 * esc), (1, .11 * esc)]), tecido(cor, 231, 0.35),
          faixas=[(0.74, 0.82, (0.25, 0.15, 0.08))])


@objeto('carroca', 360, 260, (130, 170))
def carroca(c):
    wt = wheel_tex()
    for wx in (0.25, 1.35):
        c.face((wx, -0.05, 1.0), (0.9, 0, 0), (0, 0, -0.9), wt, 0.6, disk=True)
    bloco(c, 0, 0, 0.55, 2.2, 1.1, 0.12, grao(NOGUEIRA, 232), tabuas(CARVALHO, 233, 6))
    lado = tabuas(CARVALHO, 234, 6)
    bloco(c, 0, 0, 0.67, 2.2, 0.08, 0.45, lado, grao(MEL, 235))
    bloco(c, 0, 0.08, 0.67, 0.08, 0.95, 0.45, lado, grao(MEL, 235))
    saco(c, 0.45, 0.4, 0.67)
    saco(c, 0.72, 0.72, 0.67, (0.58, 0.45, 0.27), 0.9)
    barril_em(c, 1.45, 0.52, 0.67, 0.28, 0.66, 236)
    bloco(c, 2.12, 0.08, 0.67, 0.08, 0.95, 0.45, lado, grao(MEL, 235))
    bloco(c, 0, 1.03, 0.67, 2.2, 0.08, 0.45, lado, grao(MEL, 235))
    for x in (0.02, 1.06, 2.1):
        bloco(c, x, 1.11, 0.55, 0.08, 0.02, 0.62, metal(), filete=False)
    for wx in (0.25, 1.35):
        c.face((wx, 1.16, 1.0), (0.9, 0, 0), (0, 0, -0.9), wt, 1.05, disk=True)
        bola(c, wx + 0.45, 1.2, 0.55, 0.09, (0.3, 0.3, 0.33), brilho=0.5)
    for y in (0.3, 0.76):
        bloco(c, 2.2, y, 0.58, 1.3, 0.08, 0.09, grao(NOGUEIRA, 237))


@objeto('fogueira', 190, 140, (95, 80))
def fogueira(c):
    """Sem chamas: o fogo vem das partículas do jogo."""
    torno(c, 0, 0, 0, 0.02, reto(0.56), liso((0.09, 0.075, 0.07)), topo=liso((0.1, 0.085, 0.08)), borda=False)
    r = np.random.default_rng(238)
    for i in range(14):
        a, d = r.random() * 6.28, r.random() * 0.34
        bola(c, math.cos(a) * d, math.sin(a) * d, 0.04, 0.04, (1.0, float(r.uniform(0.3, 0.6)), 0.08), ry=0.6, emit=True)
    pedras = [(math.cos(i / 10 * 6.283) * 0.62, math.sin(i / 10 * 6.283) * 0.62) for i in range(10)]
    pedras.sort(key=lambda p: p[0] + p[1])
    for x, y in pedras[:5]:
        bola(c, x, y, 0.09, float(r.uniform(0.14, 0.18)), (0.46, 0.43, 0.4), ry=0.72, ruido=0.18)
    casca = grao(NOGUEIRA, 239)
    bloco(c, -0.46, -0.08, 0.05, 0.92, 0.15, 0.13, casca, anel(MEL, 240))
    bloco(c, -0.08, -0.46, 0.14, 0.15, 0.92, 0.13, grao(CARVALHO, 241), anel(MEL, 240))
    for x, y in pedras[5:]:
        bola(c, x, y, 0.09, float(r.uniform(0.14, 0.18)), (0.5, 0.47, 0.43), ry=0.72, ruido=0.18)
    c.glow((0, 0, 0.18), 34, (1.0, 0.45, 0.1), 0.75)


@objeto('tenda', 300, 300, (110, 225))
def tenda(c):
    listra = tecido(LINHO, 242, 0.14).copy()
    xx = np.mgrid[0:128, 0:128][1]
    listra[(xx // 16) % 2 == 0] *= np.array([0.78, 0.2, 0.16], np.float32)
    m = grao(NOGUEIRA, 243, deitado=False)
    for px, py, h in ((0, 0, 2.3), (2.2, 0, 2.3), (0, 1.6, 1.9)):
        bloco(c, px, py, 0, 0.12, 0.12, h, m)
    bloco(c, 0.1, 0.5, 0, 2.0, 0.9, 0.82, tabuas(CARVALHO, 244, 5, False), filete=False)
    bloco(c, 0.04, 0.44, 0.82, 2.12, 1.02, 0.09, grao(NOGUEIRA, 245), tabuas(MEL, 246, 4))
    c.face((0.3, 1.47, 0.9), (0.9, 0, 0), (0, 0, -0.5), tecido(AZUL, 247, 0.25), 0.9)
    r = np.random.default_rng(248)
    for k, (cx, cor) in enumerate(((0.16, (0.82, 0.16, 0.1)), (0.66, (0.92, 0.62, 0.1)), (1.16, (0.36, 0.56, 0.14)))):
        bloco(c, cx, 0.62, 0.91, 0.44, 0.7, 0.1, tabuas(CARVALHO, 249, 2))
        pts = [(float(r.uniform(0.07, 0.37)), float(r.uniform(0.07, 0.63))) for _ in range(22)]
        for dx, dy in sorted(pts, key=lambda p: p[0] + p[1]):
            bola(c, cx + dx, 0.62 + dy, 1.05 + float(r.uniform(0, 0.06)), 0.075, cor, brilho=0.5)
    saco(c, 1.85, 0.9, 0.91, esc=0.85)
    bloco(c, 2.2, 1.6, 0, 0.12, 0.12, 1.9, m)
    c.face((-0.25, -0.25, 2.48), (2.7, 0, 0), (0, 2.1, -0.58), listra, 0.95, (1.4, 1))
    for i in range(11):
        larg = 2.7 / 11
        cor = (0.62, 0.11, 0.09) if i % 2 == 0 else (0.8, 0.75, 0.62)
        c.face((-0.25 + i * larg, 1.851, 1.91), (larg, 0, 0), (0, 0, -0.17), liso(cor), 0.88)
        c.face((-0.25 + i * larg, 1.852, 1.85), (larg, 0, 0), (0, 0, -0.22), liso(cor), 0.88, disk=True)
    bloco(c, -0.28, 1.83, 1.9, 2.76, 0.04, 0.05, grao(MEL, 250))


@objeto('lapide', 140, 180, (70, 135))
def lapide(c):
    p = pedra(1.18, 0.7, 251)
    bloco(c, -0.3, -0.12, 0, 0.6, 0.26, 0.12, p, tam=(1.6, 1.8))
    bloco(c, -0.23, -0.06, 0.12, 0.46, 0.14, 0.6, liso((0.46, 0.45, 0.42)), filete=True)
    arco_frente(c, -0.23, 0.081, 0.72, 0.46, 0.22, liso((0.46, 0.45, 0.42)), 0.86)
    r = np.random.default_rng(252)
    for k in range(4):
        c.face((-0.14, 0.083, 0.66 - k * 0.1), (float(r.uniform(0.16, 0.28)), 0, 0), (0, 0, -0.028), liso((0.17, 0.16, 0.15)), 1.0)
    for dx, z, s in ((-0.2, 0.18, .075), (-0.13, 0.13, .06), (0.2, 0.62, .045), (-0.18, 0.78, .05)):
        bola(c, dx, 0.09, z, s, (0.22, 0.34, 0.12), ry=0.7, ruido=0.5)


@objeto('lapide_cruz', 140, 190, (70, 145))
def lapide_cruz(c):
    p = liso((0.48, 0.47, 0.44))
    bloco(c, -0.3, -0.12, 0, 0.6, 0.26, 0.12, pedra(1.18, 0.7, 253), tam=(1.6, 1.8))
    bloco(c, -0.065, -0.06, 0.12, 0.13, 0.12, 0.95, p)
    bloco(c, -0.27, -0.065, 0.66, 0.54, 0.13, 0.13, p)
    c.face((-0.16, 0.069, 0.89), (0.32, 0, 0), (0, 0, -0.32), p, 0.95, disk=True)
    c.face((-0.1, 0.07, 0.83), (0.2, 0, 0), (0, 0, -0.2), liso((0.2, 0.19, 0.18)), 1.0, disk=True)
    bloco(c, -0.065, 0.02, 0.66, 0.13, 0.055, 0.13, p)
    for dx, z, s in ((-0.04, 0.18, .075), (0.05, 0.3, .05), (-0.22, 0.79, .045)):
        bola(c, dx, 0.08, z, s, (0.22, 0.34, 0.12), ry=0.7, ruido=0.5)


@objeto('cruz', 130, 190, (65, 150))
def cruz(c):
    m = grao(CARVALHO, 254, 0.5, False)
    bloco(c, -0.055, -0.055, 0, 0.11, 0.11, 1.12, m)
    c.face((-0.34, 0.06, 0.77), (0.66, 0, 0.09), (0, 0, -0.1), grao(CARVALHO, 255, 0.5), 0.9)
    c.face((-0.34, -0.03, 0.77), (0.66, 0, 0.09), (0, 0.09, 0), grao(MEL, 255), 1.0)
    for dz in (0.0, 0.045):
        c.face((-0.09, 0.065, 0.66 + dz), (0.18, 0, 0.13), (0, 0, -0.03), liso((0.62, 0.52, 0.32)), 0.9)
    for x, y in ((-0.16, 0.08), (0.14, 0.02), (0.02, 0.18), (-0.04, 0.12)):
        bola(c, x, y, 0.05, 0.09, (0.52, 0.47, 0.4), ry=0.65, ruido=0.2)


@objeto('cerca_ferro', 320, 230, (60, 150))
def cerca_ferro(c):
    f = metal((0.27, 0.28, 0.33), 256)
    for i in range(9):
        x = i * 0.4 + 0.025
        h = 1.0 + 0.15 * (i % 2)
        torno(c, x, 0.025, 0, h, reto(0.028), f, brilho=0.6, borda=False)
        torno(c, x, 0.025, h, 0.16, pintas([(0, .03), (.3, .055), (1, .002)]), f, brilho=0.8, borda=False)
    for z in (0.22, 0.82):
        bloco(c, -0.05, 0.05, z, 3.3, 0.04, 0.06, f)
    for x in (0.025, 3.225):
        torno(c, x, 0.025, 0, 1.12, reto(0.05), f, brilho=0.5)
        bola(c, x, 0.025, 1.18, 0.07, (0.42, 0.43, 0.5), brilho=0.7)


def osso(c, x0, y0, x1, y1, z=0.05):
    cor = (0.82, 0.77, 0.62)
    n = 48
    for i in range(n + 1):
        t = i / n
        bola(c, x0 + (x1 - x0) * t, y0 + (y1 - y0) * t, z, 0.033, cor, brilho=0.0)
    for x, y in ((x0, y0), (x1, y1)):
        dx, dy = (y1 - y0), -(x1 - x0)
        d = math.hypot(dx, dy) or 1.0
        for s in (-0.04, 0.04):
            bola(c, x + dx / d * s, y + dy / d * s, z, 0.045, cor)


@objeto('ossos', 160, 110, (80, 70))
def ossos(c):
    osso(c, -0.42, -0.05, 0.3, -0.12)
    osso(c, -0.15, -0.34, 0.02, 0.3, 0.07)
    osso(c, -0.3, 0.2, 0.0, 0.36)
    bola(c, 0.3, 0.2, 0.15, 0.17, (0.86, 0.82, 0.68), ry=0.95)
    bola(c, 0.34, 0.29, 0.08, 0.1, (0.78, 0.73, 0.58), ry=0.75)
    for x, y in ((0.3, 0.36), (0.42, 0.27)):
        bola(c, x, y, 0.15, 0.04, (0.06, 0.04, 0.03))
    bola(c, 0.39, 0.34, 0.09, 0.018, (0.08, 0.05, 0.04))


def prisma(c, x, y, r, h, ponta, cor, luz=1.0):
    """Cristal: prisma de seis lados com ponta."""
    pts = [(x + r * math.cos(a), y + r * math.sin(a)) for a in (math.pi / 3 * k for k in range(6))]
    for k in range(6):
        (ax, ay), (bx, by) = pts[k], pts[(k + 1) % 6]
        nx, ny = math.cos(math.pi / 3 * (k + 0.5)), math.sin(math.pi / 3 * (k + 0.5))
        if nx + ny < -0.05:
            continue
        sh = luz * (0.62 + 0.55 * max(0.0, ny) + 0.12 * max(0.0, nx))
        c.face((ax, ay, 0), (bx - ax, by - ay, 0), (0, 0, h), liso(cor), sh, emit=True)
        c.face((ax, ay, h), (bx - ax, by - ay, 0), (x - ax, y - ay, ponta), liso(cor), sh * 1.22, tri=True, emit=True)
        c.face((ax, ay, 0), ((bx - ax) * 0.1, (by - ay) * 0.1, 0), (0, 0, h), liso((0.85, 0.96, 1.0)), 0.8, emit=True)


@objeto('cristal', 160, 200, (80, 160))
def cristal(c):
    c.glow((0, 0, 0.5), 44, (0.25, 0.55, 1.0), 0.55)
    prisma(c, -0.04, -0.14, 0.09, 0.55, 0.2, (0.2, 0.42, 0.78))
    prisma(c, 0, 0, 0.14, 0.9, 0.3, (0.28, 0.56, 0.88))
    prisma(c, 0.22, 0.06, 0.09, 0.5, 0.2, (0.36, 0.66, 0.92))
    prisma(c, -0.2, 0.12, 0.085, 0.36, 0.18, (0.3, 0.6, 0.95))
    prisma(c, 0.04, 0.24, 0.06, 0.2, 0.13, (0.45, 0.74, 0.96))
    for x, y in ((-0.26, 0.02), (0.26, -0.06), (0.14, 0.22), (-0.08, 0.26)):
        bola(c, x, y, 0.05, 0.09, (0.52, 0.47, 0.4), ry=0.65, ruido=0.2)


def rocha(seed, tom=(0.44, 0.39, 0.34)):
    n = smooth_noise(128, 128, 12, seed) * 0.6 + smooth_noise(128, 128, 3, seed + 1) * 0.4
    return np.clip(np.array(tom, np.float32) * (0.55 + 0.9 * n)[..., None], 0, 1).astype(np.float32)


@objeto('estalagmite', 160, 240, (80, 200))
def estalagmite(c):
    for x, y, h, r, s in ((0.02, -0.12, 1.25, 0.24, 261), (-0.24, 0.1, 0.55, 0.15, 263), (0.24, 0.12, 0.38, 0.13, 265)):
        fase = s % 7
        perfil = lambda t, r=r, fase=fase: max(0.012, r * (1 - t) ** 0.85 * (1 + 0.16 * math.sin(t * 22 + fase) + 0.1 * math.sin(t * 9 + fase * 2)))
        torno(c, x, y, 0, h, perfil, rocha(s), voltas=1.6, brilho=0.25, borda=False)
    for x, y in ((-0.3, -0.06), (0.14, 0.24), (0.32, -0.04), (-0.08, 0.26)):
        bola(c, x, y, 0.04, 0.09, (0.4, 0.36, 0.31), ry=0.6, ruido=0.35)


@objeto('palicada', 300, 260, (50, 195))
def palicada(c):
    for i in range(7):
        h = 1.6 + 0.2 * math.sin(i * 1.7)
        x = i * 0.45
        torno(c, x, 0, 0, h, reto(0.215), aduelas(CARVALHO if i % 2 else NOGUEIRA, 270 + i, 7))
        torno(c, x, 0, h, 0.34, cone(0.215, 0.006), aduelas(MEL, 280 + i, 7), borda=False)
    for z in (0.45, 1.15):
        bloco(c, -0.14, 0.19, z, 3.0, 0.09, 0.11, grao(NOGUEIRA, 281))
        for i in range(7):
            for dx in (-0.04, 0.01):
                c.face((i * 0.45 + dx, 0.285, z + 0.17), (0.025, 0, 0), (0, 0, -0.23), liso((0.66, 0.53, 0.3)), 0.9)


def tenda_de(c, couro, seed):
    hide = tecido(couro, seed, 0.3)
    top = (0, 0, 2.3)
    b = [(-1.0, -1.0), (1.0, -1.0), (1.0, 1.0), (-1.0, 1.0)]
    for (p, q, sh) in ((b[0], b[3], 0.66), (b[3], b[2], 0.98), (b[2], b[1], 0.62)):
        c.face((p[0], p[1], 0), (q[0] - p[0], q[1] - p[1], 0), (top[0] - p[0], top[1] - p[1], 2.3), hide, sh, tri=True)
    linha = liso(np.array(couro) * 0.45)
    for t in (0.28, 0.6):
        x = -1.0 + 2.0 * t
        c.face((x, 1.006, 0), (0.035, 0, 0), (-x, -1.0, 2.3), linha, 1.0)
    c.face((1.006, -0.1, 0), (0, 0.035, 0), (-1.0, 0.1, 2.3), linha, 0.8)
    for p, sh in ((b[3], 0.7), (b[2], 1.0)):
        c.face((p[0] - 0.02, p[1] + 0.012, 0), (0.06, 0, 0), (-p[0], -p[1], 2.3), grao(MEL, seed + 1), sh)
    c.face((-0.34, 1.008, 0), (0.68, 0, 0), (0.34, -0.45, 1.05), liso((0.04, 0.03, 0.02)), 1.0, tri=True)
    c.face((-0.34, 1.01, 0), (-0.24, 0.02, 0), (0.56, -0.44, 1.03), hide, 0.72, tri=True)
    c.face((0.34, 1.01, 0), (0.24, 0.02, 0), (-0.12, -0.44, 1.03), hide, 0.84, tri=True)
    for x, y in ((0.16, 0.1), (-0.14, 0.12), (0.02, -0.1)):
        c.face((x * 0.1, y * 0.1, 2.16), (0.05, 0, 0), (x * 1.6, y * 1.6, 0.66), grao(NOGUEIRA, seed + 2), 0.9)
    torno(c, 0, 0, 2.1, 0.12, cone(0.12, 0.08), tecido(VINHO, seed + 3))
    for x in (-0.98, 1.1):
        bloco(c, x, 1.06, 0, 0.07, 0.07, 0.16, grao(NOGUEIRA, seed + 4))


@objeto('tenda_couro', 300, 300, (150, 215))
def tenda_couro(c):
    tenda_de(c, (0.6, 0.43, 0.26), 290)


@objeto('tenda_orc', 300, 300, (150, 215))
def tenda_orc(c):
    tenda_de(c, (0.4, 0.45, 0.28), 296)
    bola(c, 0, 1.03, 1.3, 0.14, (0.84, 0.8, 0.66))
    for x in (-0.05, 0.07):
        bola(c, x, 1.14, 1.31, 0.032, (0.07, 0.04, 0.03))
    for s in (-1, 1):
        for i in range(8):
            bola(c, s * (0.13 + i * 0.03), 1.04, 1.34 + (i / 7) ** 2 * 0.2, 0.045 - i * 0.004, (0.72, 0.66, 0.5))


@objeto('totem', 180, 320, (90, 275))
def totem(c):
    m = aduelas(CARVALHO, 301, 8)
    torno(c, 0, 0, 0, 0.22, cone(0.4, 0.33), rocha(302), voltas=1.5, topo=rocha(303))
    torno(c, 0, 0, 0.22, 2.55, cone(0.27, 0.23), m, faixas=[(0.29, 0.33, (0.66, 0.14, 0.08)), (0.62, 0.66, (0.86, 0.66, 0.2))], topo=anel(MEL, 304))
    for z, cor in ((0.55, (0.66, 0.14, 0.08)), (1.35, (0.14, 0.36, 0.4))):
        for dx in (-0.11, 0.11):
            bola(c, 0.03 + dx, 0.24, z + 0.36, 0.075, cor)
            bola(c, 0.03 + dx, 0.3, z + 0.36, 0.032, (0.95, 0.82, 0.25), emit=True)
        bloco(c, -0.16, 0.18, z + 0.02, 0.36, 0.12, 0.16, liso((0.1, 0.06, 0.04)), liso(cor))
        for k in range(4):
            c.face((-0.13 + k * 0.085, 0.302, z + 0.18), (0.05, 0, 0), (0.025, 0, -0.09), liso((0.9, 0.86, 0.72)), 0.95, tri=True)
    for s in (-1, 1):
        for i in range(5):
            x = s * (0.27 + i * 0.11)
            c.face((x - 0.06, 0.02, 2.42 + i * 0.03), (0.11, 0, 0), (0, 0, -(0.55 - i * 0.07)), tecido(VINHO if i % 2 else MEL, 305, 0.2), 0.95)
        bloco(c, -0.82 if s < 0 else 0.22, -0.05, 2.36, 0.6, 0.11, 0.13, grao(NOGUEIRA, 306))
    bola(c, 0, 0, 2.99, 0.23, (0.86, 0.82, 0.68))
    bola(c, 0.05, 0.12, 2.87, 0.13, (0.76, 0.72, 0.58), ry=0.75)
    for x, y in ((-0.02, 0.22), (0.17, 0.17)):
        bola(c, x, y, 3.0, 0.055, (0.07, 0.04, 0.03))
    for s in (-1, 1):
        for i in range(10):
            bola(c, s * (0.2 + i * 0.035), -s * 0.02, 3.08 + (i / 9) ** 1.6 * 0.34, 0.06 - i * 0.005, (0.62, 0.55, 0.4))


def desenhar(nomes=None):
    for n, fn in OBJETOS.items():
        if not nomes or n in nomes:
            fn()


if __name__ == '__main__':
    import sys
    desenhar(sys.argv[1:])
