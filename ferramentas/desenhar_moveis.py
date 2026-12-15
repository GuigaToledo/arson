"""Móveis dos prédios. O tamanho no chão de cada um é o mesmo de layout_interiores.py
(as colisões dependem disso).

  python3 ferramentas/desenhar_interiores.py moveis
"""
import math
import numpy as np
import desenhar_pecas as dp
from desenhar_cidade import save, banner_tex
from deco_base import *

MOVEIS = {}


def movel(nome, L, D, H, pad=26):
    def dec(fn):
        def desenha():
            c = cv(L, D, H, pad=pad)
            fn(c)
            dp.ANCHORS.clear()
            save(c, nome)
        MOVEIS[nome] = desenha
        return fn
    return dec


def pernas(c, pts, alt, lado, tex):
    for x, y in pts:
        bloco(c, x, y, 0, lado, lado, alt, tex, tam=(1, 1))


def caneca(c, x, y, z, cor=CARVALHO):
    torno(c, x, y, z, 0.17, reto(0.065), grao(cor, 9, deitado=False), faixas=[(0.15, 0.27, FERRO), (0.72, 0.84, FERRO)], topo=liso((0.82, 0.68, 0.34)))


def prato(c, x, y, z, comida=None):
    torno(c, x, y, z, 0.025, reto(0.14), liso((0.74, 0.7, 0.62)))
    if comida:
        bola(c, x, y, z + 0.07, 0.085, comida, ry=0.7)


def livro(c, x, y, z, larg, fundo, alt, cor):
    bloco(c, x, y, z, larg, fundo, alt, tecido(cor, 8, 0.05), grao(LINHO, 4, 0.1))
    for h in (0.16, 0.78):
        c.face((x, y + fundo + 0.003, z + alt * h + 0.02), (larg, 0, 0), (0, 0, -0.022), liso(OURO), 0.9)


@movel('mov_cama', 2.1, 1.3, 1.1)
def cama(c):
    m = grao(NOGUEIRA, 3)
    bloco(c, 0, 0, 0.1, 0.12, 1.3, 0.85, tabuas(CARVALHO, 3, 5, False), m)
    pernas(c, [(0, 0), (0, 1.18)], 1.05, 0.13, m)
    pernas(c, [(1.98, 0)], 0.66, 0.12, m)
    bloco(c, 0.1, 0.04, 0.16, 1.9, 1.22, 0.22, tabuas(CARVALHO, 4, 4), m)
    bloco(c, 0.13, 0.08, 0.38, 1.84, 1.14, 0.17, tecido(LINHO, 5, 0.08))
    for y in (0.16, 0.7):
        tampa(c, 0.2, y, 0.55, 0.42, 0.46, 0.14, tecido((0.93, 0.9, 0.8), 9, 0.05))
    bloco(c, 0.86, 0.06, 0.52, 1.13, 1.2, 0.09, tecido(VINHO, 6))
    bloco(c, 0.86, 1.22, 0.27, 1.13, 0.05, 0.34, tecido(VINHO, 6), filete=False)
    bloco(c, 0.8, 0.06, 0.6, 0.2, 1.21, 0.035, tecido(LINHO, 7, 0.1))
    c.face((0.86, 1.275, 0.35), (1.13, 0, 0), (0, 0, -0.06), liso(OURO), 0.8)
    pernas(c, [(1.98, 1.18)], 0.66, 0.12, m)
    for x, y, z in [(0.065, 0.065, 1.1), (0.065, 1.245, 1.1), (2.04, 1.24, 0.71), (2.04, 0.06, 0.71)]:
        bola(c, x, y, z, 0.075, MEL, brilho=0.5)


def mesa(c, L, D, seed):
    m = grao(NOGUEIRA, seed)
    pernas(c, [(0.08, 0.07), (L - 0.19, 0.07), (0.08, D - 0.18), (L - 0.19, D - 0.18)], 0.74, 0.11, m)
    bloco(c, 0.14, 0.12, 0.62, L - 0.28, D - 0.24, 0.13, grao(CARVALHO, seed + 1))
    bloco(c, 0, 0, 0.75, L, D, 0.11, grao(NOGUEIRA, seed + 2), tabuas(MEL, seed, 5))


@movel('mov_mesa', 1.5, 0.9, 1.2)
def mesa_p(c):
    mesa(c, 1.5, 0.9, 11)
    prato(c, 0.42, 0.45, 0.86, (0.72, 0.46, 0.18))
    caneca(c, 0.95, 0.32, 0.86)
    vela(c, 1.18, 0.55, 0.86, 0.2, 16)


@movel('mov_mesa_longa', 3.6, 1.0, 1.25)
def mesa_longa(c):
    mesa(c, 3.6, 1.0, 14)
    c.face((0.9, 0.001, 0.866), (1.8, 0, 0), (0, 1.0, 0), tecido(VINHO, 12, 0.08), 1.0)
    for x in (0.5, 1.45, 2.15, 3.05):
        prato(c, x, 0.55, 0.87, (0.66, 0.36, 0.14) if x < 2 else (0.36, 0.45, 0.16))
        caneca(c, x + 0.24, 0.26, 0.87)
    torno(c, 1.8, 0.42, 0.87, 0.14, cone(0.09, 0.2), metal(OURO))
    for dx, cor in ((-0.07, (0.75, 0.15, 0.1)), (0.08, (0.85, 0.6, 0.1)), (0.0, (0.35, 0.55, 0.15))):
        bola(c, 1.8 + dx, 0.42, 1.06, 0.075, cor)
    vela(c, 0.2, 0.3, 0.87, 0.26, 14)
    vela(c, 3.4, 0.6, 0.87, 0.26, 14)


@movel('mov_cadeira', 0.5, 0.5, 1.2)
def cadeira(c):
    m = grao(CARVALHO, 21)
    pernas(c, [(0.02, 0.41)], 0.44, 0.07, m)
    pernas(c, [(0.41, 0.41)], 0.44, 0.07, m)
    pernas(c, [(0.02, 0.02), (0.41, 0.02)], 1.05, 0.07, m)
    bloco(c, 0, 0, 0.43, 0.5, 0.5, 0.07, m, tabuas(MEL, 22, 4))
    bloco(c, 0.08, 0.035, 0.66, 0.34, 0.035, 0.11, grao(MEL, 23))
    bloco(c, 0.08, 0.035, 0.88, 0.34, 0.035, 0.13, grao(MEL, 24))
    for x in (0.055, 0.445):
        bola(c, x, 0.055, 1.08, 0.045, MEL, brilho=0.5)
    bloco(c, 0.06, 0.07, 0.5, 0.38, 0.37, 0.045, tecido(VINHO, 25, 0.1))


def banco_simples(c, L, D, seed):
    m = grao(NOGUEIRA, seed)
    for x in (0.1, L - 0.22):
        bloco(c, x, 0.05, 0, 0.12, D - 0.1, 0.38, m)
    bloco(c, 0.14, D / 2 - 0.04, 0.14, L - 0.28, 0.08, 0.08, m)
    bloco(c, 0, 0, 0.38, L, D, 0.09, grao(CARVALHO, seed + 1), tabuas(MEL, seed, 3))


@movel('mov_banco_p', 1.6, 0.45, 0.6)
def banco_p(c):
    banco_simples(c, 1.6, 0.45, 26)


@movel('mov_estante', 1.6, 0.45, 2.35)
def estante(c):
    m = grao(NOGUEIRA, 31, deitado=False)
    r = np.random.default_rng(32)
    bloco(c, 0, 0, 0, 1.6, 0.07, 2.2, tabuas(NOGUEIRA, 33, 6, False, False), filete=False, luz=0.8)
    bloco(c, 0, 0, 0, 0.09, 0.45, 2.2, m)
    cores = [VINHO, AZUL, (0.2, 0.42, 0.18), (0.55, 0.35, 0.1), (0.36, 0.18, 0.42), (0.5, 0.45, 0.36)]
    for k, z in enumerate((0.1, 0.8, 1.5)):
        bloco(c, 0.08, 0.06, z - 0.08, 1.44, 0.38, 0.08, grao(CARVALHO, 34 + k))
        x = 0.14
        while x < 1.3:
            if r.random() < 0.13:
                if k == 1:
                    garrafa(c, x + 0.12, 0.3, z, cores[int(r.integers(5))], 2, 0.95)
                else:
                    torno(c, x + 0.1, 0.3, z, 0.2, pintas([(0, .08), (.5, .11), (1, .05)]), liso(BARRO), brilho=0.3)
                x += 0.27
                continue
            larg = float(r.uniform(0.07, 0.13))
            livro(c, x, 0.14, z, larg, 0.26, float(r.uniform(0.36, 0.54)), cores[int(r.integers(len(cores)))])
            x += larg + 0.012
    bloco(c, 1.51, 0, 0, 0.09, 0.45, 2.2, m)
    bloco(c, -0.04, -0.02, 2.2, 1.68, 0.51, 0.11, grao(CARVALHO, 38))


@movel('mov_prateleira', 2.0, 0.4, 2.05)
def prateleira(c):
    """Estante de poções da loja."""
    m = grao(NOGUEIRA, 41, deitado=False)
    bloco(c, 0, 0, 0, 2.0, 0.06, 1.9, tabuas(CARVALHO, 42, 7, False, False), filete=False, luz=0.62)
    bloco(c, 0, 0, 0, 0.08, 0.4, 1.9, m)
    cores = [(0.85, 0.12, 0.2), (0.12, 0.45, 0.9), (0.15, 0.75, 0.3), (0.92, 0.68, 0.1), (0.62, 0.2, 0.75)]
    r = np.random.default_rng(43)
    for k, z in enumerate((0.16, 0.74, 1.32)):
        bloco(c, 0.07, 0.05, z - 0.07, 1.86, 0.35, 0.07, grao(MEL, 44 + k))
        for i in range(6):
            cor = cores[(i + k * 2) % 5]
            garrafa(c, 0.24 + i * 0.3, 0.25, z, cor, int(r.integers(3)), 1.05)
    bloco(c, 1.92, 0, 0, 0.08, 0.4, 1.9, m)
    bloco(c, -0.04, -0.02, 1.9, 2.08, 0.46, 0.1, grao(CARVALHO, 48))


@movel('mov_bau', 1.0, 0.6, 0.95)
def bau(c):
    m = tabuas(CARVALHO, 51, 6)
    bloco(c, 0, 0, 0, 1.0, 0.6, 0.45, m)
    for x in (0.08, 0.83):
        bloco(c, x, 0.596, 0, 0.09, 0.012, 0.45, metal(), filete=False)
    bloco(c, -0.015, -0.015, 0.45, 1.03, 0.63, 0.045, metal())
    tampa(c, -0.01, -0.01, 0.495, 1.02, 0.62, 0.27, m, faixas=(0.09, 0.84))
    bloco(c, 0.42, 0.62, 0.33, 0.16, 0.02, 0.2, metal(OURO))
    bloco(c, 0.485, 0.645, 0.37, 0.03, 0.005, 0.07, liso((0.08, 0.06, 0.04)), filete=False)
    for x in (0.02, 0.98):
        bola(c, x, 0.61, 0.06, 0.035, OURO, brilho=0.6)


@movel('mov_lareira', 2.0, 0.8, 2.55)
def lareira(c):
    p, p2 = pedra(0.73, 0.0, 61), pedra(0.82, 0.0, 62)
    tam = (2.2, 2.4)
    bloco(c, -0.04, 0, 0, 2.08, 0.9, 0.14, p2, tam=tam)
    bloco(c, 0, 0, 0.14, 2.0, 0.8, 1.32, p, tam=tam, filete=False)
    boca = liso((0.05, 0.035, 0.03))
    c.face((0.42, 0.803, 0.86), (1.16, 0, 0), (0, 0, -0.72), boca, 1.0)
    arco_frente(c, 0.42, 0.804, 0.86, 1.16, 0.3, boca, 1.0)
    c.glow((1.0, 0.82, 0.4), 60, (1.0, 0.42, 0.08), 0.8)
    for x, y, z in ((0.56, 0.85, 0.2), (0.76, 0.87, 0.28)):
        bloco(c, x, y - 0.09, z - 0.05, 0.68, 0.11, 0.1, grao(NOGUEIRA, 63))
    for x, z, r in ((0.78, 0.42, 0.09), (1.0, 0.46, 0.14), (1.22, 0.4, 0.085), (0.9, 0.36, 0.07)):
        chama(c, x, 0.86, z - r, r, 0)
    for x in (0.24, 1.6):
        bloco(c, x, 0.8, 0.14, 0.17, 0.08, 1.04, p2, tam=tam)
    bloco(c, -0.14, -0.02, 1.46, 2.28, 0.96, 0.15, grao(NOGUEIRA, 64), tabuas(CARVALHO, 65, 4))
    vela(c, 0.22, 0.62, 1.61, 0.24, 14)
    vela(c, 1.82, 0.62, 1.61, 0.18, 14)
    garrafa(c, 0.55, 0.55, 1.61, (0.2, 0.5, 0.35), 1, 0.9)
    torno(c, 1.45, 0.55, 1.61, 0.22, pintas([(0, .07), (.55, .12), (.85, .06), (1, .08)]), liso(BARRO), brilho=0.4)
    bloco(c, 0.28, 0, 1.61, 1.44, 0.55, 0.94, pedra(0.68, 0.0, 66), tam=tam)


@movel('mov_fogao', 1.2, 0.8, 1.7)
def fogao(c):
    p = pedra(0.72, 0.0, 67)
    bloco(c, 0, 0, 0, 1.2, 0.8, 0.8, p, tam=(1.9, 2.0))
    bloco(c, -0.04, -0.02, 0.8, 1.28, 0.86, 0.09, metal((0.27, 0.27, 0.3)))
    boca = liso((0.06, 0.04, 0.03))
    c.face((0.3, 0.803, 0.42), (0.6, 0, 0), (0, 0, -0.3), boca, 1.0)
    arco_frente(c, 0.3, 0.804, 0.42, 0.6, 0.2, boca, 1.0)
    for x, r in ((0.45, 0.07), (0.6, 0.1), (0.75, 0.065)):
        chama(c, x, 0.83, 0.14, r, 0)
    c.glow((0.6, 0.84, 0.3), 34, (1.0, 0.42, 0.08), 0.7)
    bloco(c, 0.82, 0.04, 0.89, 0.24, 0.24, 0.78, p, tam=(1.9, 2.0))
    bloco(c, 0.8, 0.02, 1.64, 0.28, 0.28, 0.07, metal())
    torno(c, 0.4, 0.44, 0.89, 0.3, pintas([(0, .14), (.3, .23), (.8, .22), (.92, .19), (1, .21)]), metal((0.22, 0.22, 0.25)),
          topo=liso((0.62, 0.42, 0.16)), brilho=0.5)
    bloco(c, 0.45, 0.42, 1.14, 0.45, 0.04, 0.04, grao(MEL, 68))


@movel('mov_forja', 2.2, 1.6, 2.6)
def forja(c):
    p, p2 = pedra(0.68, 0.0, 71), pedra(0.81, 0.0, 72)
    tam = (2.3, 2.5)
    bloco(c, 0.2, 0, 0, 1.8, 0.6, 1.9, p, tam=tam)
    bloco(c, 0, 0.1, 0, 2.2, 1.5, 0.78, p2, tam=tam)
    bloco(c, -0.05, 0.05, 0.78, 2.3, 1.6, 0.11, metal((0.25, 0.25, 0.28)))
    c.face((0.35, 0.55, 0.893), (1.5, 0, 0), (0, 0.85, 0), liso((0.06, 0.04, 0.03)), 1.0)
    r = np.random.default_rng(73)
    for _ in range(46):
        x, y = float(r.uniform(0.45, 1.75)), float(r.uniform(0.65, 1.32))
        if r.random() < 0.55:
            bola(c, x, y, 0.92, float(r.uniform(0.05, 0.09)), (1.0, float(r.uniform(0.28, 0.62)), 0.06), ry=0.7, emit=True)
        else:
            bola(c, x, y, 0.93, float(r.uniform(0.05, 0.09)), (0.16, 0.12, 0.11), ry=0.7, ruido=0.3)
    c.glow((1.1, 1.0, 1.0), 62, (1.0, 0.4, 0.08), 0.75)
    bloco(c, 0.25, 0, 1.6, 1.7, 0.95, 0.3, p2, tam=tam)
    bloco(c, 0.5, 0.05, 1.9, 1.2, 0.65, 0.42, p, tam=tam)
    bloco(c, 0.72, 0.1, 2.32, 0.76, 0.45, 0.34, p, tam=tam)
    bloco(c, 0.1, 1.45, 0.89, 0.5, 0.05, 0.04, metal(ACO))
    bloco(c, 0.1, 1.35, 0.89, 0.5, 0.05, 0.04, metal(ACO))


@movel('mov_bigorna', 1.0, 0.6, 1.1)
def bigorna(c):
    torno(c, 0.5, 0.3, 0, 0.44, cone(0.29, 0.25), grao(CARVALHO, 75, 0.5, False), voltas=2,
          faixas=[(0.62, 0.74, FERRO)], topo=anel(MEL, 76))
    a = metal((0.32, 0.33, 0.37))
    bloco(c, 0.27, 0.15, 0.44, 0.46, 0.3, 0.09, a)
    bloco(c, 0.37, 0.2, 0.53, 0.26, 0.2, 0.13, a)
    for i in range(5):
        bloco(c, 0.02 + i * 0.05 - 0.05, 0.245 - i * 0.011, 0.69 + 0.005 * i, 0.06, 0.11 + i * 0.022, 0.07 + i * 0.008, a, filete=False)
    bloco(c, 0.22, 0.17, 0.66, 0.74, 0.26, 0.15, a, metal((0.46, 0.48, 0.53)))
    bloco(c, 0.55, 0.24, 0.81, 0.34, 0.05, 0.05, grao(MEL, 77))
    bloco(c, 0.5, 0.2, 0.81, 0.1, 0.13, 0.09, metal((0.3, 0.3, 0.33)))


def anel(cor, seed):
    """Topo de tronco cortado, com os anéis da madeira."""
    yy, xx = np.mgrid[0:64, 0:64]
    d = np.hypot(xx - 31.5, yy - 31.5) + smooth_noise(64, 64, 8, seed) * 4
    v = 0.9 + 0.18 * np.sin(d * 1.1)
    return np.clip(np.array(cor, np.float32) * v[..., None], 0, 1).astype(np.float32)


def balcao(c, L, D, itens_x):
    ao_longo = 'x' if L > D else 'y'
    m = grao(NOGUEIRA, 81, deitado=False)
    bloco(c, 0, 0, 0, L, D, 0.1, grao(NOGUEIRA, 82))
    bloco(c, 0.05, 0.05, 0.1, L - 0.1, D - 0.1, 0.86, tabuas(CARVALHO, 83, 5, False), filete=False)
    comp = L if ao_longo == 'x' else D
    for i in range(5):
        p = i * (comp - 0.12) / 4
        if ao_longo == 'x':
            bloco(c, p, D - 0.07, 0.1, 0.12, 0.06, 0.86, m)
        else:
            bloco(c, L - 0.07, p, 0.1, 0.06, 0.12, 0.86, m)
    if ao_longo == 'x':
        bloco(c, 0, D - 0.06, 0.82, L, 0.05, 0.12, grao(MEL, 84))
    else:
        bloco(c, L - 0.06, 0, 0.82, 0.05, D, 0.12, grao(MEL, 84))
    bloco(c, -0.07, -0.07, 0.96, L + 0.14, D + 0.14, 0.11, grao(NOGUEIRA, 85), tabuas(MEL, 86, 4, ao_longo == 'x'))


@movel('mov_balcao_x', 3.4, 0.9, 1.6)
def balcao_x(c):
    balcao(c, 3.4, 0.9, True)
    z = 1.07
    for x, cor, t in ((0.3, (0.85, 0.12, 0.2), 0), (0.58, (0.12, 0.45, 0.9), 1), (0.82, (0.15, 0.75, 0.3), 0)):
        garrafa(c, x, 0.45, z, cor, t)
    livro(c, 1.2, 0.25, z, 0.5, 0.36, 0.09, VINHO)
    livro(c, 1.25, 0.28, z + 0.09, 0.42, 0.3, 0.08, AZUL)
    ouro = metal(OURO)
    torno(c, 2.15, 0.45, z, 0.04, reto(0.14), ouro)
    torno(c, 2.15, 0.45, z, 0.36, reto(0.025), ouro)
    bloco(c, 1.85, 0.43, z + 0.34, 0.6, 0.035, 0.03, ouro)
    for dx in (-0.27, 0.27):
        torno(c, 2.15 + dx, 0.45, z + 0.14, 0.035, cone(0.06, 0.11), ouro)
    bolsa(c, 2.75, 0.45, z, (0.58, 0.42, 0.22))
    for i in range(3):
        for k in range(3 - i):
            torno(c, 3.05 + i * 0.09, 0.3 + i * 0.12, z + k * 0.03, 0.028, reto(0.055), ouro)


def bolsa(c, x, y, z, cor):
    torno(c, x, y, z, 0.24, pintas([(0, .11), (.35, .16), (.72, .08), (.82, .045), (1, .085)]), tecido(cor, 87, 0.3), faixas=[(0.74, 0.84, (0.2, 0.12, 0.07))])


@movel('mov_balcao_y', 0.9, 3.4, 1.6)
def balcao_y(c):
    balcao(c, 0.9, 3.4, False)
    z = 1.07
    garrafa(c, 0.45, 0.35, z, (0.62, 0.2, 0.75), 0)
    garrafa(c, 0.4, 0.65, z, (0.92, 0.68, 0.1), 1)
    for k, cor in enumerate((LINHO, AZUL, VINHO)):
        tampa(c, 0.15, 1.05 + k * 0.28, z, 0.6, 0.24, 0.14, tecido(cor, 88 + k, 0.15))
    livro(c, 0.2, 2.1, z, 0.46, 0.36, 0.09, (0.2, 0.42, 0.18))
    bolsa(c, 0.45, 2.75, z, (0.5, 0.33, 0.18))
    vela(c, 0.45, 3.15, z, 0.22, 14)


@movel('mov_mesa_trabalho', 2.0, 0.8, 1.3)
def mesa_trabalho(c):
    m = grao(NOGUEIRA, 91)
    bloco(c, 0.12, 0.1, 0.24, 1.76, 0.6, 0.08, tabuas(CARVALHO, 92, 3))
    for x in (0.4, 0.75, 1.1):
        bloco(c, x, 0.3, 0.32, 0.28, 0.16, 0.1, metal((0.5, 0.45, 0.42)))
    pernas(c, [(0.05, 0.05), (1.82, 0.05), (0.05, 0.62), (1.82, 0.62)], 0.8, 0.13, m)
    bloco(c, 0, 0, 0.8, 2.0, 0.8, 0.14, m, tabuas(CARVALHO, 93, 4))
    z = 0.94
    bloco(c, 0.22, 0.42, z, 0.6, 0.06, 0.05, grao(MEL, 94))
    bloco(c, 0.76, 0.35, z, 0.13, 0.2, 0.12, metal())
    bloco(c, 0.3, 0.14, z, 0.7, 0.045, 0.035, metal(ACO))
    bloco(c, 0.34, 0.11, z, 0.05, 0.11, 0.05, metal(OURO))
    bloco(c, 1.15, 0.2, z, 0.34, 0.18, 0.09, metal(ACO))
    bloco(c, 1.2, 0.22, z + 0.09, 0.3, 0.16, 0.08, metal(OURO))
    torno(c, 1.72, 0.45, z, 0.24, cone(0.13, 0.16), grao(CARVALHO, 95, deitado=False), faixas=[(0.2, 0.32, FERRO), (0.7, 0.82, FERRO)], topo=liso((0.16, 0.3, 0.42)))


def espada(c, x, y, z, h):
    bloco(c, x + 0.02, y, z + 0.28, 0.07, 0.025, h, metal(ACO))
    c.face((x + 0.052, y + 0.027, z + 0.28 + h), (0.012, 0, 0), (0, 0, -h), liso((0.95, 0.97, 1.0)), 0.9)
    arco_frente(c, x + 0.02, y + 0.025, z + 0.28 + h, 0.07, 0.11, metal(ACO), 0.9)
    bloco(c, x - 0.07, y - 0.01, z + 0.22, 0.25, 0.06, 0.06, metal(OURO))
    bloco(c, x + 0.025, y, z + 0.05, 0.06, 0.04, 0.17, grao(VINHO, 96))
    bola(c, x + 0.055, y + 0.03, z + 0.03, 0.045, OURO, brilho=0.6)


def machado(c, x, y, z):
    bloco(c, x, y, z, 0.06, 0.04, 1.3, grao(MEL, 97, deitado=False))
    for k in range(9):
        h = 0.16 + 0.22 * math.sin(math.pi * k / 16)
        c.face((x - 0.02 * k, y + 0.05, z + 1.1 + h), (0.022, 0, 0), (0, 0, -2 * h), metal(ACO), 0.86)
    bloco(c, x - 0.02, y, z + 1.02, 0.1, 0.06, 0.18, metal())


def escudo(c, x, y, z, r, cor):
    for raio, tinta, sh, d in ((r, FERRO, 0.95, 0.0), (r * 0.84, cor, 0.86, 0.003), (r * 0.3, OURO, 0.95, 0.006)):
        c.face((x - raio, y + d, z + raio), (2 * raio, 0, 0), (0, 0, -2 * raio), liso(tinta), sh, disk=True)
    bola(c, x, y + 0.03, z, r * 0.14, OURO, brilho=0.6)


@movel('mov_armas', 1.8, 0.4, 1.9)
def armas(c):
    m = grao(NOGUEIRA, 98, deitado=False)
    bloco(c, 0.06, 0, 0.15, 1.68, 0.06, 1.45, tabuas(CARVALHO, 99, 6, False, False), luz=0.75)
    for x in (0, 1.68):
        bloco(c, x, 0, 0, 0.12, 0.16, 1.72, m)
    espada(c, 0.26, 0.09, 0.35, 0.95)
    espada(c, 0.56, 0.09, 0.35, 0.8)
    machado(c, 1.05, 0.09, 0.2)
    escudo(c, 1.42, 0.14, 0.95, 0.27, VINHO)
    bloco(c, 0.02, 0.06, 0.3, 1.76, 0.14, 0.09, grao(CARVALHO, 100))
    bloco(c, 0.02, 0.0, 1.62, 1.76, 0.18, 0.1, grao(CARVALHO, 101))


@movel('mov_altar', 2.4, 1.0, 1.9)
def altar(c):
    p, p2 = pedra(0.86, 0.0, 111), pedra(0.96, 0.0, 112)
    tam = (2.4, 2.6)
    bloco(c, -0.06, 0, 0, 2.52, 1.08, 0.16, p, tam=tam)
    bloco(c, 0.2, 0.1, 0.16, 2.0, 0.8, 0.82, p, tam=tam)
    for x in (0.26, 1.94):
        bloco(c, x, 0.88, 0.16, 0.2, 0.07, 0.82, p2, tam=tam)
    bloco(c, 0.02, -0.02, 0.98, 2.36, 1.04, 0.14, p2, tam=tam)
    pano = tecido(LINHO, 113, 0.1)
    bloco(c, 0.62, -0.02, 1.12, 1.16, 1.05, 0.025, pano)
    c.face((0.62, 1.04, 1.13), (1.16, 0, 0), (0, 0, -0.56), tecido(LINHO, 113, 0.3), 0.86)
    for dz, h in ((0.62, 0.05), (0.72, 0.022)):
        c.face((0.62, 1.042, dz), (1.16, 0, 0), (0, 0, -h), liso(OURO), 0.95)
    c.face((1.06, 1.043, 1.02), (0.28, 0, 0), (0, 0, -0.28), liso(OURO), 0.9, disk=True)
    c.face((1.13, 1.044, 0.95), (0.14, 0, 0), (0, 0, -0.14), liso(VINHO), 0.9, disk=True)
    ouro = metal(OURO)
    for x in (0.3, 2.1):
        torno(c, x, 0.5, 1.12, 0.4, pintas([(0, .13), (.12, .04), (.8, .03), (1, .09)]), ouro, brilho=0.6)
        vela(c, x, 0.5, 1.52, 0.24, 24)
    livro(c, 0.95, 0.35, 1.145, 0.5, 0.34, 0.1, VINHO)
    garrafa(c, 1.65, 0.5, 1.12, (0.9, 0.72, 0.2), 2, 0.8)


@movel('mov_banco_igreja', 2.6, 0.7, 1.15)
def banco_igreja(c):
    m = grao(NOGUEIRA, 121, deitado=False)
    bloco(c, 0.1, 0.02, 0.42, 2.4, 0.09, 0.58, tabuas(CARVALHO, 122, 4), grao(MEL, 123))
    for x in (0, 2.48):
        bloco(c, x, 0, 0, 0.12, 0.14, 1.0, m)
        bloco(c, x, 0.12, 0, 0.12, 0.58, 0.62, m)
        bola(c, x + 0.06, 0.08, 1.05, 0.07, MEL, brilho=0.4)
        bola(c, x + 0.06, 0.63, 0.65, 0.055, MEL, brilho=0.4)
    bloco(c, 0.11, 0.1, 0.4, 2.38, 0.55, 0.09, grao(CARVALHO, 124), tabuas(MEL, 125, 3))
    bloco(c, 0.11, 0.52, 0.12, 2.38, 0.06, 0.1, m)
    bloco(c, 0.1, 0.0, 0.94, 2.4, 0.13, 0.09, grao(MEL, 126))


@movel('mov_quadro', 2.2, 0.2, 2.45)
def quadro(c):
    m = grao(NOGUEIRA, 131, deitado=False)
    for x in (0, 2.06):
        bloco(c, x, 0, 0, 0.14, 0.14, 2.05, m)
    bloco(c, 0.12, 0.02, 0.75, 1.96, 0.07, 1.14, tabuas(CARVALHO, 132, 7, True, False))
    for z in (0.7, 1.84):
        bloco(c, 0.1, 0.02, z, 2.0, 0.11, 0.09, grao(MEL, 133))
    r = np.random.default_rng(134)
    tinta = liso((0.22, 0.17, 0.12))
    for i, (x, z, w, h) in enumerate([(0.24, 1.3, 0.48, 0.46), (0.82, 1.22, 0.56, 0.56), (1.52, 1.34, 0.44, 0.42), (0.34, 0.83, 0.42, 0.38),
                                      (1.0, 0.82, 0.34, 0.3), (1.48, 0.86, 0.5, 0.36)]):
        c.face((x, 0.095 + i * 0.001, z + h), (w, 0, 0), (0, 0, -h), tecido((0.88, 0.8, 0.6) if i % 3 else LINHO, 135 + i, 0.08), 0.92)
        for k in range(int(h / 0.09) - 1):
            c.face((x + 0.06, 0.11, z + h - 0.11 - k * 0.075), (float(r.uniform(0.5, 0.85)) * (w - 0.1), 0, 0), (0, 0, -0.018), tinta, 1.0)
        bola(c, x + w / 2, 0.12, z + h - 0.035, 0.028, VINHO if i % 2 else OURO, brilho=0.6)
    bloco(c, -0.08, -0.08, 2.05, 2.36, 0.34, 0.09, grao(NOGUEIRA, 141))
    tampa(c, -0.08, -0.08, 2.14, 2.36, 0.34, 0.14, tabuas(CARVALHO, 142, 6, False))


@movel('mov_trono', 1.1, 1.0, 2.6)
def trono(c):
    p = pedra(0.90, 0.0, 151)
    m, ouro = grao(NOGUEIRA, 152, deitado=False), metal(OURO)
    bloco(c, -0.1, -0.02, 0, 1.3, 1.12, 0.12, p, tam=(2.4, 2.6))
    bloco(c, 0, 0.02, 0.12, 1.1, 0.96, 0.12, p, tam=(2.4, 2.6))
    bloco(c, 0.1, 0.05, 0.24, 0.9, 0.14, 1.8, m)
    arco_frente(c, 0.1, 0.19, 2.04, 0.9, 0.38, m, 0.86)
    c.face((0.22, 0.192, 1.92), (0.66, 0, 0), (0, 0, -1.0), tecido(VINHO, 153), 0.88)
    arco_frente(c, 0.22, 0.193, 1.92, 0.66, 0.26, tecido(VINHO, 153), 0.88)
    escudo(c, 0.55, 0.2, 1.78, 0.15, VINHO)
    bloco(c, 0.12, 0.18, 0.24, 0.86, 0.7, 0.34, m)
    bloco(c, 0.16, 0.2, 0.58, 0.78, 0.68, 0.13, tecido(VINHO, 154, 0.12))
    c.face((0.12, 0.884, 0.55), (0.86, 0, 0), (0, 0, -0.04), liso(OURO), 0.95)
    for x in (0.0, 0.94):
        bloco(c, x, 0.14, 0.24, 0.16, 0.14, 0.72, m)
        bloco(c, x, 0.7, 0.24, 0.16, 0.18, 0.6, m)
        bloco(c, x - 0.01, 0.14, 0.84, 0.18, 0.78, 0.11, m, grao(MEL, 155))
        bola(c, x + 0.08, 0.93, 0.92, 0.09, OURO, brilho=0.7)
        bloco(c, x + 0.01, 0.05, 0.96, 0.13, 0.14, 1.22, m)
        torno(c, x + 0.075, 0.12, 2.18, 0.18, pintas([(0, .08), (.3, .05), (.65, .085), (1, .01)]), ouro, brilho=0.7)
    bola(c, 0.55, 0.14, 2.48, 0.085, OURO, brilho=0.7)


@movel('mov_estandarte', 0.5, 0.5, 2.9)
def estandarte(c):
    ouro = metal(OURO)
    torno(c, 0.25, 0.25, 0, 0.1, cone(0.2, 0.13), pedra(0.86, 0.0, 161))
    torno(c, 0.25, 0.25, 0.1, 2.5, reto(0.035), grao(NOGUEIRA, 162, deitado=False))
    bola(c, 0.25, 0.25, 2.68, 0.075, OURO, brilho=0.7)
    bloco(c, -0.02, 0.27, 2.46, 0.54, 0.035, 0.04, ouro)
    for x in (-0.02, 0.52):
        bola(c, x, 0.29, 2.48, 0.035, OURO, brilho=0.6)
    c.face((0.01, 0.315, 2.45), (0.48, 0, 0), (0, 0, -1.7), banner_tex((0.62, 0.11, 0.1)), 0.95)
    for x in (0.01, 0.45):
        c.face((x, 0.318, 2.45), (0.04, 0, 0), (0, 0, -1.55), liso(OURO), 0.9)


@movel('mov_pilar', 0.7, 0.7, 4.3)
def pilar(c):
    p, p2 = pedra(0.81, 0.0, 171), pedra(0.94, 0.0, 172)
    tam = (2.0, 2.2)
    bloco(c, -0.04, -0.04, 0, 0.78, 0.78, 0.24, p, tam=tam)
    torno(c, 0.35, 0.35, 0.24, 0.16, pintas([(0, .31), (.5, .33), (1, .24)]), p2)
    torno(c, 0.35, 0.35, 0.4, 3.2, cone(0.225, 0.2), p2, voltas=0.8)
    torno(c, 0.35, 0.35, 3.6, 0.2, pintas([(0, .2), (.3, .25), (.6, .21), (1, .33)]), p2)
    bloco(c, -0.04, -0.04, 3.8, 0.78, 0.78, 0.2, p, tam=tam)
    bloco(c, 0.29, 0.56, 2.15, 0.12, 0.12, 0.1, metal())
    torno(c, 0.35, 0.68, 2.2, 0.34, cone(0.035, 0.07), grao(CARVALHO, 173, deitado=False), faixas=[(0.82, 1.0, FERRO)])
    chama(c, 0.35, 0.68, 2.55, 0.1, 40, 0.9)


@movel('mov_vaso', 0.6, 0.6, 1.5)
def vaso(c):
    torno(c, 0.3, 0.3, 0, 0.55, pintas([(0, .15), (.35, .27), (.66, .25), (.86, .17), (.93, .22), (1, .23)]), liso(BARRO),
          faixas=[(0.44, 0.5, (0.9, 0.72, 0.4)), (0.56, 0.59, (0.35, 0.16, 0.1))], topo=liso((0.18, 0.11, 0.07)), brilho=0.45)
    r = np.random.default_rng(181)
    folhas = [(float(r.uniform(-0.24, 0.24)), float(r.uniform(-0.24, 0.24)), float(r.uniform(0.62, 1.12))) for _ in range(54)]
    folhas.sort(key=lambda f: f[0] + f[1] + f[2])
    for dx, dy, z in folhas:
        d = math.hypot(dx, dy) / 0.34
        g = float(r.uniform(0.3, 0.55))
        bola(c, 0.3 + dx * (1 - 0.4 * (z - 0.6)), 0.3 + dy * (1 - 0.4 * (z - 0.6)), z - d * 0.08, float(r.uniform(0.07, 0.11)), (g * 0.42, g, g * 0.3), ry=0.72)


@movel('mov_tapete_p', 1.0, 1.0, 0.1)
def tapete_p(c):
    s = 128
    yy, xx = np.mgrid[0:s, 0:s]
    d = np.minimum(np.minimum(xx, s - 1 - xx), np.minimum(yy, s - 1 - yy))
    img = np.zeros((s, s, 3), np.float32) + np.array(VINHO, np.float32)
    img[(d >= 5) & (d < 15)] = (0.82, 0.62, 0.22)
    img[(d >= 8) & (d < 12) & (((xx + yy) // 6) % 2 == 0)] = (0.16, 0.2, 0.42)
    los = np.abs(xx - 63.5) + np.abs(yy - 63.5)
    img[los < 40] = (0.16, 0.2, 0.42)
    img[(los >= 34) & (los < 40)] = (0.82, 0.62, 0.22)
    img[los < 18] = (0.86, 0.78, 0.55)
    img[los < 9] = VINHO
    img *= (0.88 + 0.24 * smooth_noise(s, s, 2, 182))[..., None]
    for k in range(11):
        for x in (-0.07, 1.0):
            c.face((x, 0.04 + k * 0.09, 0.008), (0.07, 0, 0), (0, 0.035, 0), liso(LINHO), 0.9)
    c.face((0, 0, 0.01), (1.0, 0, 0), (0, 1.0, 0), np.clip(img, 0, 1), 1.0)


@movel('mov_armario', 1.4, 0.6, 2.25)
def armario(c):
    m = grao(NOGUEIRA, 191, deitado=False)
    pernas(c, [(0.02, 0.48), (1.28, 0.48), (1.28, 0.02)], 0.14, 0.1, m)
    bloco(c, 0, 0, 0.12, 1.4, 0.6, 1.92, tabuas(CARVALHO, 192, 6, False, False))
    bloco(c, -0.04, -0.02, 0.12, 1.48, 0.66, 0.08, m)
    for x in (0.08, 0.72):
        bloco(c, x, 0.6, 0.68, 0.6, 0.03, 1.26, grao(MEL, 193, deitado=False))
        bloco(c, x + 0.09, 0.63, 0.78, 0.42, 0.02, 1.06, grao(CARVALHO, 194, deitado=False))
        bloco(c, x, 0.6, 0.26, 0.6, 0.04, 0.34, grao(MEL, 195))
    for x in (0.62, 0.78):
        bola(c, x, 0.68, 1.26, 0.035, OURO, brilho=0.7)
        bloco(c, x - 0.012, 0.655, 1.1, 0.025, 0.01, 0.1, metal(OURO))
    for x in (0.38, 1.02):
        bola(c, x, 0.67, 0.43, 0.03, OURO, brilho=0.7)
    bloco(c, -0.07, -0.04, 2.04, 1.54, 0.7, 0.08, m)
    bloco(c, -0.03, -0.01, 2.12, 1.46, 0.64, 0.07, grao(MEL, 196))


@movel('mov_joalheria', 1.6, 0.8, 1.5)
def joalheria(c):
    """Bancada de joalheiro: tampo escuro com feltro, gemas, lupa, ferramentas e vela."""
    m = grao(NOGUEIRA, 201)
    pernas(c, [(0.05, 0.05), (1.43, 0.05), (0.05, 0.63), (1.43, 0.63)], 0.78, 0.12, m)
    bloco(c, 0.14, 0.62, 0.36, 1.32, 0.1, 0.34, tabuas(CARVALHO, 202, 2))
    for x in (0.4, 0.95):
        bloco(c, x, 0.72, 0.46, 0.22, 0.02, 0.05, metal(OURO))
    bloco(c, 0, 0, 0.78, 1.6, 0.8, 0.12, m, tabuas(MEL, 203, 4))
    z = 0.9
    c.face((0.2, 0.16, z + 0.003), (0.8, 0, 0), (0, 0.48, 0), tecido(AZUL, 204, 0.1), 1.0)
    for x, y, cor in ((0.34, 0.3, (0.85, 0.1, 0.18)), (0.5, 0.45, (0.15, 0.45, 0.95)), (0.66, 0.28, (0.12, 0.75, 0.35)), (0.8, 0.46, (0.9, 0.95, 1.0))):
        bola(c, x, y, z + 0.05, 0.05, cor, brilho=0.9)
    torno(c, 1.18, 0.3, z, 0.02, reto(0.13), metal(OURO))
    bola(c, 1.18, 0.3, z + 0.09, 0.04, (0.65, 0.3, 0.9), brilho=0.9)
    bloco(c, 1.05, 0.55, z, 0.36, 0.05, 0.04, metal(ACO))
    bloco(c, 1.3, 0.14, z, 0.05, 0.3, 0.04, metal(ACO))
    bloco(c, 0.06, 0.06, z, 0.07, 0.07, 0.4, metal(FERRO))
    torno(c, 0.095, 0.095, z + 0.4, 0.05, cone(0.04, 0.1), metal(OURO))
    vela(c, 1.45, 0.66, z, 0.2, 16)


def desenhar(nomes=None):
    for n, fn in MOVEIS.items():
        if not nomes or n in nomes:
            fn()


if __name__ == '__main__':
    import sys
    desenhar(sys.argv[1:])
