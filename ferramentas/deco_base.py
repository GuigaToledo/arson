"""Ferramentas das decorações: madeira em tábuas, blocos com quina viva, peças torneadas
(barril, garrafa, pote, vela), bolas e tampas abauladas. Usado por desenhar_moveis.py e
desenhar_objetos.py.
"""
import math
import numpy as np
from PIL import Image
from desenhar_pecas_base import proj, smooth_noise, noise_tex, M, SS, RES
from desenhar_cidade import Big, cv, silharia, SIL_W, SIL_H

_cache = {}


def _guarda(chave, fn):
    if chave not in _cache:
        _cache[chave] = fn()
    return _cache[chave]


def liso(cor):
    return np.zeros((4, 4, 3), np.float32) + np.array(cor, np.float32)


def grao(cor, seed=1, var=0.34, deitado=True):
    """Madeira de 1 x 1 m com veios corridos."""
    def f():
        r = np.random.default_rng(seed)
        veio = np.asarray(Image.fromarray((r.random((96, 7)) * 255).astype(np.uint8)).resize((128, 128), Image.BICUBIC), np.float32) / 255.0
        fino = np.asarray(Image.fromarray((r.random((128, 20)) * 255).astype(np.uint8)).resize((128, 128), Image.BICUBIC), np.float32) / 255.0
        v = 1.0 + var * (veio - 0.5) * 1.6 + var * (fino - 0.5)
        img = np.clip(np.array(cor, np.float32) * v[..., None], 0, 1).astype(np.float32)
        return img if deitado else img.transpose(1, 0, 2)
    return _guarda(('grao', tuple(cor), seed, var, deitado), f)


def tabuas(cor, seed=1, n=5, deitado=True, pregos=True):
    """Tábuas com fresta escura, filete de luz e pregos."""
    def f():
        r = np.random.default_rng(seed + 50)
        img = grao(cor, seed).copy()
        alt = 128 / n
        for k in range(n):
            y0, y1 = int(k * alt), int((k + 1) * alt)
            img[y0:y1] *= r.uniform(0.84, 1.14)
            img[y0:y0 + 3] *= 0.34
            img[y0 + 3:y0 + 5] *= 1.3
            if pregos:
                for x in (7, 119):
                    img[(y0 + y1) // 2 - 2:(y0 + y1) // 2 + 2, x - 2:x + 2] = (0.1, 0.09, 0.09)
        img = np.clip(img, 0, 1).astype(np.float32)
        return img if deitado else img.transpose(1, 0, 2)
    return _guarda(('tab', tuple(cor), seed, n, deitado, pregos), f)


def tecido(cor, seed=3, dobras=0.22):
    def f():
        xx = np.mgrid[0:128, 0:128][1] / 128.0
        onda = np.sin(xx * 2 * np.pi * 5 + smooth_noise(128, 128, 30, seed) * 5)
        v = 1.0 + dobras * onda * 0.6 + (smooth_noise(128, 128, 2, seed + 1) - 0.5) * 0.14
        return np.clip(np.array(cor, np.float32) * v[..., None], 0, 1).astype(np.float32)
    return _guarda(('tec', tuple(cor), seed, dobras), f)


def metal(cor=(0.34, 0.34, 0.37), seed=5):
    def f():
        v = 0.82 + 0.36 * smooth_noise(64, 64, 8, seed) + (smooth_noise(64, 64, 2, seed + 1) - 0.5) * 0.2
        return np.clip(np.array(cor, np.float32) * v[..., None], 0, 1).astype(np.float32)
    return _guarda(('met', tuple(cor), seed), f)


def pedra(tom=1.0, musgo=0.0, seed=7):
    return _guarda(('ped', tom, musgo, seed), lambda: silharia(tom, musgo, seed))


# paleta comum
CARVALHO = (0.46, 0.29, 0.16)
MEL = (0.62, 0.43, 0.23)
NOGUEIRA = (0.32, 0.19, 0.11)
FERRO = (0.34, 0.34, 0.38)
ACO = (0.66, 0.68, 0.74)
OURO = (0.92, 0.7, 0.24)
LINHO = (0.86, 0.82, 0.7)
VINHO = (0.62, 0.12, 0.11)
AZUL = (0.16, 0.3, 0.55)
BARRO = (0.72, 0.38, 0.22)


def bloco(c, x, y, z, dx, dy, dz, tex, topo=None, luz=1.0, filete=True, tam=(1.0, 1.0)):
    """Caixa com textura em escala real e quinas marcadas (luz em cima, sombra embaixo)."""
    topo = tex if topo is None else topo
    tu, tv = tam
    c.face((x, y + dy, z + dz), (dx, 0, 0), (0, 0, -dz), tex, 0.86 * luz, (dx / tu, dz / tv))
    c.face((x + dx, y + dy, z + dz), (0, -dy, 0), (0, 0, -dz), tex, 0.56 * luz, (dy / tu, dz / tv))
    c.face((x, y, z + dz), (dx, 0, 0), (0, dy, 0), topo, 1.06 * luz, (dx / tu, dy / tv))
    if not filete or dz < 0.05:
        return
    cl = liso(np.clip(topo.reshape(-1, topo.shape[-1])[:, :3].mean(0) * 1.55, 0, 1))
    es = liso(tex.reshape(-1, tex.shape[-1])[:, :3].mean(0) * 0.32)
    e = 0.022
    c.face((x, y + dy + 0.001, z + dz), (dx, 0, 0), (0, 0, -e), cl, 0.95 * luz)
    c.face((x + dx + 0.001, y + dy, z + dz), (0, -dy, 0), (0, 0, -e), cl, 0.72 * luz)
    c.face((x + dx - e, y + dy + 0.002, z + dz), (e, 0, 0), (0, 0, -dz), cl, 0.8 * luz)
    c.face((x, y + dy + 0.002, z + e), (dx, 0, 0), (0, 0, -e), es, 1.0)


def _pintar(c, x0, y0, m, cor, emit):
    ii, jj = np.nonzero(m)
    c.rgb[y0 + ii, x0 + jj] = cor[ii, jj]
    c.a[y0 + ii, x0 + jj] = 1.0
    c.emit[y0 + ii, x0 + jj] = 1.0 if emit else 0.0


def _janela(c, cx, cy, rx, ry):
    x0, x1 = max(int(cx - rx) - 1, 0), min(int(cx + rx) + 2, c.w)
    y0, y1 = max(int(cy - ry) - 1, 0), min(int(cy + ry) + 2, c.h)
    if x1 <= x0 or y1 <= y0:
        return None
    yy, xx = np.mgrid[y0:y1, x0:x1].astype(np.float32)
    return x0, y0, (xx - cx) / max(rx, 0.5), (yy - cy) / max(ry, 0.5)


def bola(c, x, y, z, r, cor, ry=1.0, brilho=0.25, emit=False, ruido=0.0):
    """Esfera (ou elipsoide) sombreada: frutas, pedras, folhas, brasas, maçanetas."""
    p = c.o + proj(x, y, z)
    R = r * M * 1.1
    j = _janela(c, p[0], p[1], R, R * ry)
    if not j:
        return
    x0, y0, dx, dy = j
    dd = dx * dx + dy * dy
    if ruido:
        h, w = dd.shape
        dd = dd * (1.0 + ruido * (smooth_noise(w, h, max(2, int(R / 3)), int(abs(x * 97 + y * 53 + z * 31)) + 1) - 0.5) * 2)
    m = dd <= 1.0
    nz = np.sqrt(np.clip(1 - dd, 0, 1))
    luz = np.clip(dx * -0.5 + dy * -0.62 + nz * 0.6, 0, 1)
    sh = 1.0 if emit else (0.34 + 0.8 * luz + brilho * np.clip(luz - 0.8, 0, 1) * 5)[..., None]
    col = np.clip(np.zeros(dd.shape + (3,), np.float32) + np.array(cor, np.float32) * sh, 0, 1.2)
    _pintar(c, x0, y0, m, col, emit)


def torno(c, x, y, z, alt, raio, tex, voltas=1.0, faixas=(), topo=None, brilho=0.0, luz=1.0, emit=False, borda=True):
    """Peça redonda: raio(t) em metros para t de 0 (base) a 1 (topo). Desenha fatia a fatia."""
    n = max(2, int(alt * M))
    base = c.o + proj(x, y, z)
    th, tw = tex.shape[:2]
    R = 0.0
    for i in range(n + 1):
        t = i / n
        R = max(raio(t) * M * 1.264, 0.6)
        cy = base[1] - alt * M * t
        j = _janela(c, base[0], cy, R, R * 0.5)
        if not j:
            continue
        x0, y0, dx, dy = j
        m = dx * dx + dy * dy <= 1.0
        ang = np.arcsin(np.clip(dx, -1, 1))
        sh = (0.3 + 0.78 * np.clip(np.cos(ang + 0.6), 0, 1) + brilho * np.clip(np.cos(ang + 0.6), 0, 1) ** 14) * luz
        u = ((ang / np.pi + 0.5) * voltas) % 1
        col = tex[int((1 - t) * (th - 1)), (u * (tw - 1)).astype(int), :3].copy()
        for (a, b, cor) in faixas:
            if a <= t <= b:
                col[:] = cor
                if t - a < 1.5 / n or b - t < 1.5 / n:
                    col[:] = np.array(cor) * 0.6
        _pintar(c, x0, y0, m, np.clip(col * (1.0 if emit else sh[..., None]), 0, 1.2), emit)
    j = _janela(c, base[0], base[1] - alt * M, R, R * 0.5)
    if not j:
        return
    x0, y0, dx, dy = j
    dd = dx * dx + dy * dy
    tt = tex if topo is None else topo
    ix = ((dx * 0.5 + 0.5) * (tt.shape[1] - 1)).astype(int).clip(0, tt.shape[1] - 1)
    iy = ((dy * 0.5 + 0.5) * (tt.shape[0] - 1)).astype(int).clip(0, tt.shape[0] - 1)
    col = tt[iy, ix, :3] * (1.04 * luz)
    if borda:
        col = np.where((dd > 0.74)[..., None], col * 1.3, col)
        col = np.where(((dd > 0.62) & (dd <= 0.74))[..., None], col * 0.55, col)
    _pintar(c, x0, y0, dd <= 1.0, np.clip(col, 0, 1.2), emit)


def reto(r):
    return lambda t: r


def cone(r0, r1):
    return lambda t: r0 + (r1 - r0) * t


def pintas(pontos):
    """Perfil do torno por pontos (t, raio)."""
    ts, rs = zip(*pontos)
    return lambda t: float(np.interp(t, ts, rs))


def garrafa(c, x, y, z, cor, tipo=0, esc=1.0):
    """Frasco de vidro: 0 redondo (poção), 1 alto, 2 pote."""
    v = liso(cor)
    if tipo == 0:
        torno(c, x, y, z, 0.3 * esc, pintas([(0, .05 * esc), (.12, .11 * esc), (.4, .13 * esc), (.66, .07 * esc), (.74, .035 * esc), (1, .035 * esc)]), v, brilho=0.9, borda=False)
    elif tipo == 1:
        torno(c, x, y, z, 0.4 * esc, pintas([(0, .08 * esc), (.6, .08 * esc), (.72, .035 * esc), (1, .03 * esc)]), v, brilho=0.9, borda=False,
              faixas=[(0.22, 0.46, (0.85, 0.8, 0.66))])
    else:
        torno(c, x, y, z, 0.26 * esc, pintas([(0, .09 * esc), (.2, .12 * esc), (.82, .11 * esc), (.9, .075 * esc), (1, .085 * esc)]), v, brilho=0.6, borda=False)
    topo = z + (0.3, 0.4, 0.26)[tipo] * esc
    torno(c, x, y, topo, 0.06 * esc, reto((.04, .034, .08)[tipo] * esc), liso((0.52, 0.36, 0.2)))


def chama(c, x, y, z, r=0.04, halo=20, forca=0.8):
    # língua de fogo: barriga embaixo e ponta fina, com miolo mais claro na frente
    torno(c, x, y, z, r * 3.6, pintas([(0, r * .45), (.22, r * .9), (.5, r * .55), (.78, r * .24), (1, .002)]), liso((1.0, 0.5, 0.08)), emit=True, borda=False)
    torno(c, x + r * .25, y + r * .25, z + r * .15, r * 2.1, pintas([(0, r * .25), (.28, r * .5), (.65, r * .24), (1, .002)]), liso((1.0, 0.86, 0.36)), emit=True, borda=False)
    if halo:
        c.glow((x, y, z + r), halo, (1.0, 0.6, 0.2), forca)


def vela(c, x, y, z, h=0.22, halo=18):
    torno(c, x, y, z, h, reto(0.045), liso((0.9, 0.85, 0.66)))
    chama(c, x, y, z + h + 0.015, 0.035, halo, 0.6)


def tampa(c, x, y, z, dx, dy, alt, tex, luz=1.0, passos=14, faixas=(), cor_faixa=FERRO):
    """Tampa abaulada ao longo de X (baú, lápide deitada, lona)."""
    cy = y + dy / 2
    for i in range(passos - 1, -1, -1):
        a0, a1 = math.pi * i / passos, math.pi * (i + 1) / passos
        y0, z0 = cy + math.cos(a0) * dy / 2, z + math.sin(a0) * alt
        y1, z1 = cy + math.cos(a1) * dy / 2, z + math.sin(a1) * alt
        am = (a0 + a1) / 2
        sh = (0.52 + 0.5 * max(0.0, math.sin(am + 0.35))) * luz
        c.face((x, y1, z1), (dx, 0, 0), (0, y0 - y1, z0 - z1), tex, sh, (dx, max(0.05, dy / passos * 1.6)))
        for fx in faixas:
            c.face((x + fx, y1, z1), (0.09, 0, 0), (0, y0 - y1, z0 - z1), metal(cor_faixa), sh * 1.1)
    for k in range(passos * 2):
        a, b = k / (passos * 2), (k + 1) / (passos * 2)
        h = alt * math.sqrt(max(0.0, 1 - (2 * (a + b) / 2 - 1) ** 2))
        if h > 0.01:
            c.face((x + dx, y + b * dy, z + h), (0, -dy / (passos * 2), 0), (0, 0, -h), tex, 0.56 * luz, (dy / (passos * 2), h))


def arco_frente(c, x, y, z, larg, alt, tex, shade=0.86):
    """Meia-lua em pé numa face voltada para +y (topo de lápide, boca de forno)."""
    n = 28
    for k in range(n):
        a, b = k / n, (k + 1) / n
        h = alt * math.sqrt(max(0.0, 1 - (a + b - 1) ** 2))
        if h > 0.008:
            c.face((x + a * larg, y, z + h), (larg / n + 0.004, 0, 0), (0, 0, -h), tex, shade, (larg / n, h))
