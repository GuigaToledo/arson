#!/usr/bin/env python3
"""Peças da cidade murada (muralha, torres, castelo, guilda, lojas) no mesmo estilo das casas
de desenhar_pecas.py. Usa as mesmas texturas e o mesmo acabamento.

  python3 ferramentas/desenhar_cidade.py [peça ...]   ->  godot/assets/objetos/<peça>.png
  (sem argumentos desenha todas; as âncoras entram em ancoras.json sem apagar as outras)

Medidas: 1 tile do mapa = 1/0,643 m. Uma peça de W x H tiles tem (W-0,3)/0,643 m por (H-0,3)/0,643 m
quando é uma casa (ver island.gd), e exatamente W/0,643 por H/0,643 m quando é muralha/torre.
"""
import os, sys, json, math
import numpy as np
from PIL import Image
import desenhar_pecas as dp
from desenhar_pecas import (proj, noise_tex, photo_tex, wood_tex, shingles, timber_wall,
                            window_tex, smooth_noise)

OUT = dp.OUT
T = 0.643
PX = 46.0  # pixels por metro antes do SS*RES


class Big(dp.Canvas):
    """Canvas que só calcula a área de cada face (as peças grandes ficam rápidas e leves)."""

    def __init__(self, w, h, origin):
        self.w, self.h = w * dp.SS * dp.RES, h * dp.SS * dp.RES
        self.o = np.array(origin, dtype=float) * dp.SS * dp.RES
        self.rgb = np.zeros((self.h, self.w, 3), np.float32)
        self.a = np.zeros((self.h, self.w), np.float32)
        self.emit = np.zeros((self.h, self.w), np.float32)

    def face(self, p0, U, V, tex, shade, uv=(1, 1), tri=False, disk=False, emit=False):
        O = self.o + proj(*p0)
        u = proj(*U)
        v = proj(*V)
        det = u[0] * v[1] - u[1] * v[0]
        if abs(det) < 1e-6:
            return
        pts = np.array([O, O + u, O + v, O + u + v])
        x0 = max(int(np.floor(pts[:, 0].min())) - 1, 0)
        x1 = min(int(np.ceil(pts[:, 0].max())) + 2, self.w)
        y0 = max(int(np.floor(pts[:, 1].min())) - 1, 0)
        y1 = min(int(np.ceil(pts[:, 1].max())) + 2, self.h)
        if x1 <= x0 or y1 <= y0:
            return
        yy, xx = np.mgrid[y0:y1, x0:x1]
        dx = xx.astype(np.float32) - O[0]
        dy = yy.astype(np.float32) - O[1]
        s = (dx * v[1] - dy * v[0]) / det
        t = (-dx * u[1] + dy * u[0]) / det
        m = (s >= 0) & (s <= 1) & (t >= 0) & (t <= 1)
        if tri:
            m &= (s + t) <= 1
        if disk:
            m &= (s - 0.5) ** 2 + (t - 0.5) ** 2 <= 0.25
        if not m.any():
            return
        th, tw = tex.shape[:2]
        tx = ((s[m] * uv[0]) % 1 * (tw - 1)).astype(int)
        ty = ((t[m] * uv[1]) % 1 * (th - 1)).astype(int)
        col = tex[ty, tx]
        ii, jj = np.nonzero(m)
        if col.shape[-1] == 4:
            keep = col[:, 3] > 0.5
            ii, jj, col = ii[keep], jj[keep], col[keep, :3]
        self.rgb[y0 + ii, x0 + jj] = col * shade
        self.a[y0 + ii, x0 + jj] = 1.0
        if emit:
            self.emit[y0 + ii, x0 + jj] = 1.0

    def glow(self, p, radius, color, strength=1.0):
        c = self.o + proj(*p)
        r = radius * dp.SS * dp.RES
        x0, x1 = max(int(c[0] - r), 0), min(int(c[0] + r) + 1, self.w)
        y0, y1 = max(int(c[1] - r), 0), min(int(c[1] + r) + 1, self.h)
        if x1 <= x0 or y1 <= y0:
            return
        yy, xx = np.mgrid[y0:y1, x0:x1]
        d = np.sqrt((xx - c[0]) ** 2 + (yy - c[1]) ** 2) / r
        g = np.clip(1 - d, 0, 1) ** 2 * strength
        self.rgb[y0:y1, x0:x1] += np.array(color)[None, None, :] * g[..., None]
        self.a[y0:y1, x0:x1] = np.maximum(self.a[y0:y1, x0:x1], np.clip(g * 1.2, 0, 1) * (d < 1))


def cv(L, D, H, pad=26, extra_h=0.0, extra_w=0.0):
    """Canvas do tamanho certo para uma peça de L x D metros no chão e H de altura."""
    ox = D * 0.894 * PX + pad + extra_w
    w = int((L + D) * 0.894 * PX + 2 * pad + 2 * extra_w)
    oy = (H + extra_h) * PX + pad
    h = int(oy + (L + D) * 0.447 * PX + pad)
    return Big(w, h, (ox, oy))


def save(c, name):
    c.save(name)
    # junta a âncora nova ao arquivo sem apagar as das outras peças
    path = os.path.join(OUT, 'ancoras.json')
    cur = json.load(open(path)) if os.path.exists(path) else {}
    cur[name] = dp.ANCHORS[name]
    json.dump(cur, open(path, 'w'), indent=1)


def pyramid(c, x0, y0, x1, y1, z, h, tex, uv=(2, 2)):
    """Telhado de pirâmide: as duas faces voltadas para a câmera."""
    cx, cy = (x0 + x1) / 2, (y0 + y1) / 2
    c.face((x0, y1, z), (x1 - x0, 0, 0), (cx - x0, cy - y1, h), tex, 0.82, uv, tri=True)
    c.face((x1, y1, z), (0, -(y1 - y0), 0), (cx - x1, cy - y1, h), tex, 0.5, uv, tri=True)


def merlons(c, x, y, z, L, D, tex, n_x=None, n_y=None, h=0.5, w=0.42, thick=0.34):
    """Ameias nas quatro bordas do topo de um bloco x..x+L, y..y+D, à altura z."""
    nx = n_x or max(2, int(L / 0.95))
    ny = n_y or max(2, int(D / 0.95))
    for i in range(nx):
        px = x + (i + 0.5) * L / nx - w / 2
        c.box(px, y, z, w, thick, h, tex)
        c.box(px, y + D - thick, z, w, thick, h, tex)
    for j in range(ny):
        py = y + (j + 0.5) * D / ny - w / 2
        c.box(x, py, z, thick, w, h, tex)
        c.box(x + L - thick, py, z, thick, w, h, tex)


def slit(c, x, y, z, along='x', h=0.9, w=0.2):
    """Seteira escura (janela estreita) numa face frontal."""
    dark = np.zeros((4, 4, 3), np.float32) + 0.03
    if along == 'x':   # face voltada para +y
        c.face((x, y, z + h), (w, 0, 0), (0, 0, -h), dark, 1.0)
    else:              # face voltada para +x
        c.face((x, y, z + h), (0, -w, 0), (0, 0, -h), dark, 1.0)


def stones():
    st = photo_tex('godot/assets/textures/stone_c.jpg', 0.66)
    stl = photo_tex('godot/assets/textures/stone_c.jpg', 0.82)
    return st, stl


# ------------------------------------------------------------ silharia das muralhas e torres
SIL_W, SIL_H = 3.1, 3.4  # metros que uma repetição da textura cobre
PPM = 110


# pedras recortadas, uma a uma, da imagem de referência do portão (mesmo estilo em tudo)
PEDRAS = [(172, 82, 248, 147), (249, 86, 313, 147), (366, 80, 441, 148), (201, 154, 290, 222),
          (293, 153, 388, 222), (27, 192, 91, 243), (64, 250, 139, 328), (54, 333, 134, 414),
          (318, 81, 358, 148), (47, 677, 145, 757), (46, 761, 135, 841)]


def silharia(tom=1.0, musgo=0.0, seed=7):
    """Muralha montada com os blocos da foto do portão. Repete sem emenda nos dois sentidos."""
    W, H = int(SIL_W * PPM), int(SIL_H * PPM)
    r = np.random.default_rng(seed)
    foto = Image.open('ferramentas/hunyuan/pedras_portao.webp').convert('RGB')
    cortes = [foto.crop(p) for p in PEDRAS]
    img = np.zeros((H, W, 3), np.float32) + 0.08  # junta escura
    fiadas = 8
    alt = H / fiadas
    for k in range(fiadas):
        y0, y1 = int(k * alt), int((k + 1) * alt)
        larg = []
        while sum(larg) < W:
            larg.append(int(r.uniform(0.5, 0.92) * PPM))
        larg = [v * W / sum(larg) for v in larg]
        x = r.uniform(0, PPM)
        for lv in larg:
            xs = np.arange(int(x) + 2, int(x + lv) - 1) % W
            x += lv
            h, w = y1 - y0 - 3, len(xs)
            if h < 6 or w < 6:
                continue
            corte = cortes[int(r.integers(len(cortes)))]
            if r.random() < 0.5:
                corte = corte.transpose(Image.FLIP_LEFT_RIGHT)
            bloco = np.asarray(corte.resize((w, h), Image.LANCZOS), dtype=np.float32) / 255.0
            img[np.ix_(np.arange(y0 + 2, y0 + 2 + h), xs)] = bloco * r.uniform(0.86, 1.1)
    img = np.power(img, 0.9) * (0.94 * tom)
    if musgo > 0:
        m = np.clip((smooth_noise(W, H, 34, seed + 3) * 0.7 + smooth_noise(W, H, 8, seed + 4) * 0.3 - 0.45) * 4.0, 0, 1) * musgo
        verde = np.array([0.13, 0.2, 0.07], np.float32) * (0.6 + img.mean(-1, keepdims=True) * 1.6)
        img = img * (1 - m[..., None]) + verde * m[..., None]
    return np.clip(img, 0, 1).astype(np.float32)


def uvm(comprimento, altura):
    """Quantas vezes a silharia se repete numa face desse tamanho (blocos sempre do mesmo tamanho)."""
    return (comprimento / SIL_W, altura / SIL_H)


def pedra_box(c, x, y, z, dx, dy, dz, tex, topo=None, luz=1.0):
    """Bloco com a silharia em escala real nas três faces visíveis."""
    topo = tex if topo is None else topo
    c.face((x, y + dy, z + dz), (dx, 0, 0), (0, 0, -dz), tex, 0.82 * luz, uvm(dx, dz))
    c.face((x + dx, y + dy, z + dz), (0, -dy, 0), (0, 0, -dz), tex, 0.52 * luz, uvm(dy, dz))
    c.face((x, y, z + dz), (dx, 0, 0), (0, dy, 0), topo, 1.0 * luz, uvm(dx, dy))


def cachorros(c, eixo, x0, y0, comprimento, z, pedra, passo=0.62):
    """Fileira de apoios de pedra salientes sob o topo (eixo 'x' = face +y; 'y' = face +x)."""
    n = max(2, int(round(comprimento / passo)))
    for i in range(n):
        p = (i + 0.5) * comprimento / n - 0.1
        if eixo == 'x':
            pedra_box(c, x0 + p, y0, z, 0.2, 0.14, 0.24, pedra)
            pedra_box(c, x0 + p, y0, z - 0.12, 0.2, 0.07, 0.12, pedra, luz=0.8)
        else:
            pedra_box(c, x0, y0 + p, z, 0.14, 0.2, 0.24, pedra)
            pedra_box(c, x0, y0 + p, z - 0.12, 0.07, 0.2, 0.12, pedra, luz=0.8)


def ameias(c, x, y, z, L, D, tex, n_x, n_y, h=0.5, w=0.42, thick=0.34):
    """Como merlons(), com os blocos de pedra em escala real."""
    for i in range(n_x):
        px = x + (i + 0.5) * L / n_x - w / 2
        pedra_box(c, px, y, z, w, thick, h, tex)
        pedra_box(c, px, y + D - thick, z, w, thick, h, tex)
    for j in range(n_y):
        py = y + (j + 0.5) * D / n_y - w / 2
        pedra_box(c, x, py, z, thick, w, h, tex)
        pedra_box(c, x + L - thick, py, z, thick, w, h, tex)


def seteira(c, x, y, z, along, h, pedra, w=0.18):
    """Seteira com moldura: verga, peitoril e ombreiras de pedra clara."""
    slit(c, x, y, z, along, h=h, w=w)
    if along == 'x':
        pedra_box(c, x - 0.12, y - 0.04, z + h, w + 0.24, 0.1, 0.14, pedra)
        pedra_box(c, x - 0.12, y - 0.04, z - 0.12, w + 0.24, 0.12, 0.12, pedra)
        for dx in (-0.09, w):
            pedra_box(c, x + dx, y - 0.03, z, 0.09, 0.06, h, pedra)
    else:
        pedra_box(c, x - 0.04, y - w - 0.12, z + h, 0.1, w + 0.24, 0.14, pedra)
        pedra_box(c, x - 0.04, y - w - 0.12, z - 0.12, 0.12, w + 0.24, 0.12, pedra)
        for dy in (-w - 0.09, 0.0):
            pedra_box(c, x - 0.03, y + dy, z, 0.06, 0.09, h, pedra)


def banner_tex(col, emblem=(0.9, 0.78, 0.35)):
    """Bandeira de pano com um brasão simples (losango) no meio."""
    h, w = 128, 64
    img = noise_tex(w, h, col, 0.12, 6, 3, 0.05)
    yy, xx = np.mgrid[0:h, 0:w]
    dia = (np.abs(xx - w / 2) / 14 + np.abs(yy - h * 0.42) / 18) < 1
    ring = (np.abs(xx - w / 2) / 20 + np.abs(yy - h * 0.42) / 26) < 1
    img[ring & ~dia] *= 0.6
    img[dia] = np.array(emblem)
    img[:6] *= 0.55
    # ponta em V embaixo
    vcut = (yy > h - 22) & (np.abs(xx - w / 2) < (yy - (h - 22)))
    out = np.zeros((h, w, 4), np.float32)
    out[..., :3] = img
    out[..., 3] = 1.0
    out[vcut, 3] = 0.0
    return out


# ---------------------------------------------------------------- peças

def muralha(name, along, seed):
    pedra, clara, limo = silharia(1.0), silharia(1.18, seed=11), silharia(0.85, musgo=0.8, seed=3)
    tile = 1.0 / T
    L, D = (2 * tile, tile) if along == 'x' else (tile, 2 * tile)
    H = 3.4
    c = cv(L, D, H + 0.7)
    pedra_box(c, 0, 0, 0, L, D, H, pedra, clara)
    if along == 'x':
        pedra_box(c, 0, D, 0, L, 0.12, 0.42, limo)                 # pé com musgo
        cachorros(c, 'x', 0, D, L, H - 0.36, clara)
        pedra_box(c, 0, D - 0.02, H - 0.1, L, 0.18, 0.14, clara)   # cimalha
        ameias(c, 0, 0, H + 0.04, L, D, pedra, n_x=3, n_y=1)
        for i in range(3):                                          # capa das ameias da frente
            pedra_box(c, (i + 0.5) * L / 3 - 0.25, D - 0.38, H + 0.54, 0.5, 0.42, 0.09, clara)
        seteira(c, L * 0.5 - 0.09, D + 0.001, 1.45, 'x', 0.95, clara)
    else:
        pedra_box(c, L, 0, 0, 0.12, D, 0.42, limo)
        cachorros(c, 'y', L, 0, D, H - 0.36, clara)
        pedra_box(c, L - 0.16, 0, H - 0.1, 0.18, D, 0.14, clara)
        ameias(c, 0, 0, H + 0.04, L, D, pedra, n_x=1, n_y=3)
        for j in range(3):
            pedra_box(c, L - 0.38, (j + 0.5) * D / 3 - 0.25, H + 0.54, 0.42, 0.5, 0.09, clara)
        seteira(c, L + 0.001, D * 0.5 + 0.09, 1.45, 'y', 0.95, clara)
    save(c, name)


def muralha_quina(name):
    """Quina da muralha: pilar de 1 tile, um pouco mais alto, onde duas direções se encontram."""
    pedra, clara, limo = silharia(1.0), silharia(1.18, seed=11), silharia(0.85, musgo=0.8, seed=3)
    S = 1.0 / T
    H = 3.4
    c = cv(S + 0.3, S + 0.3, H + 1.4, extra_w=6)
    pedra_box(c, -0.1, -0.1, 0, S + 0.2, S + 0.2, H + 0.5, pedra, clara)
    pedra_box(c, -0.17, S + 0.1, 0, S + 0.34, 0.07, 0.45, limo)          # pé, só nas faces da frente
    pedra_box(c, S + 0.1, -0.17, 0, 0.07, S + 0.34, 0.45, limo)
    cachorros(c, 'x', -0.1, S + 0.1, S + 0.2, H + 0.02, clara, passo=0.5)
    cachorros(c, 'y', S + 0.1, -0.1, S + 0.2, H + 0.02, clara, passo=0.5)
    pedra_box(c, -0.18, -0.18, H + 0.26, S + 0.36, S + 0.36, 0.26, clara)
    ameias(c, -0.16, -0.16, H + 0.52, S + 0.32, S + 0.32, pedra, n_x=2, n_y=2, h=0.55, w=0.46)
    seteira(c, S * 0.5 - 0.09, S + 0.101, 1.55, 'x', 0.95, clara)
    seteira(c, S + 0.101, S * 0.5 + 0.09, 1.55, 'y', 0.95, clara)
    save(c, name)


# vão do portão (igual a gate.gd): altura das folhas no meio e quanto o topo desce nos pilares
FOLHA_H, ARCO_H = 3.0, 1.1


def portao_arco(name, along):
    """Só a parte de cima do portão (as folhas são desenhadas e abrem em gate.gd)."""
    pedra, clara = silharia(1.0), silharia(1.18, seed=11)
    tile = 1.0 / T
    L, D = (4 * tile, tile) if along == 'x' else (tile, 4 * tile)
    VAO = 4 * tile
    H, z0 = 3.4, FOLHA_H - ARCO_H
    c = cv(L, D, H + 0.7)
    # face da frente: pedra do arco para cima (abaixo dele fica transparente, para a porta aparecer)
    ru, rv = VAO / SIL_W, (H - z0) / SIL_H
    W, A = int(VAO * PPM), int((H - z0) * PPM)
    reps = (int(np.ceil(A / pedra.shape[0])), int(np.ceil(W / pedra.shape[1])), 1)
    face = np.zeros((A, W, 4), np.float32)
    face[..., :3] = np.tile(pedra, reps)[:A, :W]
    u = np.linspace(0, 1, W)[None, :].repeat(A, 0)
    z = np.linspace(H, z0, A)[:, None].repeat(W, 1)
    x = 2 * u - 1
    arco = FOLHA_H - ARCO_H * (1 - np.sqrt(np.clip(1 - x * x, 0, 1)))
    d = z - arco
    face[..., 3] = (d > 0).astype(np.float32)
    # aduelas: anel de pedra clara acompanhando o arco, com juntas e um friso
    anel = (d > 0) & (d < 0.3)
    liso = np.tile(clara, reps)[:A, :W].mean(-1)
    tom = 0.5 + 0.35 * liso
    face[anel, :3] = np.stack([tom, tom, tom * 0.97], -1)[anel]
    junta = anel & (np.abs((u * 17) % 1 - 0.5) > 0.46)
    face[junta, :3] *= 0.45
    face[(d > 0) & (d < 0.05), :3] *= 0.5
    face[(d >= 0.3) & (d < 0.36), :3] *= 1.35
    face[(d >= 0.36) & (d < 0.4), :3] *= 0.5
    if along == 'x':
        c.face((L, D, H), (0, -D, 0), (0, 0, -(H - z0)), pedra, 0.52, uvm(D, H - z0))
        c.face((0, D, H), (L, 0, 0), (0, 0, -(H - z0)), face, 0.82)
    else:
        c.face((0, D, H), (L, 0, 0), (0, 0, -(H - z0)), pedra, 0.82, uvm(L, H - z0))
        c.face((L, D, H), (0, -D, 0), (0, 0, -(H - z0)), face, 0.52)
    c.face((0, 0, H), (L, 0, 0), (0, D, 0), clara, 1.0, uvm(L, D))
    if along == 'x':
        cachorros(c, 'x', 0, D, L, H - 0.36, clara)
        pedra_box(c, 0, D - 0.02, H - 0.1, L, 0.18, 0.14, clara)
        ameias(c, 0, 0, H + 0.04, L, D, pedra, n_x=6, n_y=1)
        for i in range(6):
            pedra_box(c, (i + 0.5) * L / 6 - 0.25, D - 0.38, H + 0.54, 0.5, 0.42, 0.09, clara)
        pedra_box(c, L / 2 - 0.24, D, FOLHA_H - 0.02, 0.48, 0.12, 0.42, clara)  # fecho do arco
    else:
        cachorros(c, 'y', L, 0, D, H - 0.36, clara)
        pedra_box(c, L - 0.16, 0, H - 0.1, 0.18, D, 0.14, clara)
        ameias(c, 0, 0, H + 0.04, L, D, pedra, n_x=1, n_y=6)
        for j in range(6):
            pedra_box(c, L - 0.38, (j + 0.5) * D / 6 - 0.25, H + 0.54, 0.42, 0.5, 0.09, clara)
        pedra_box(c, L, D / 2 - 0.24, FOLHA_H - 0.02, 0.12, 0.48, 0.42, clara)
    # ponto no chão só para o escurecimento perto do solo ficar igual ao da muralha; apagado depois
    base = (L / 2, D, 0.0) if along == 'x' else (L, D / 2, 0.0)
    c.face(base, (0.05, 0, 0), (0, 0, 0.05), pedra, 0.8)
    save(c, name)
    caminho = os.path.join(OUT, name + '.png')
    im = np.array(Image.open(caminho).convert('RGBA'))
    ax, ay = dp.ANCHORS[name]
    p = proj(*base) * dp.RES
    px, py = int(ax + p[0]), int(ay + p[1])
    im[max(py - 24, 0):py + 20, max(px - 20, 0):px + 24, 3] = 0
    Image.fromarray(im).save(caminho)


def torre(name, roof_base, H, seed, size_t=3.0, flag=None):
    pedra, clara, limo = silharia(1.0), silharia(1.18, seed=11), silharia(0.85, musgo=0.8, seed=3 + seed)
    S = size_t / T
    c = cv(S, S, H + 4.5, extra_w=10)
    pedra_box(c, 0, 0, 0, S, S, 0.6, limo, clara)
    pedra_box(c, 0.12, 0.12, 0.6, S - 0.24, S - 0.24, H - 0.6, pedra)
    # cintas de pedra clara, cunhais nas quinas e apoios sob o telhado
    for zc in (H * 0.36, H - 2.35):
        pedra_box(c, 0.12, S - 0.12, zc, S - 0.24, 0.07, 0.16, clara)
        pedra_box(c, S - 0.12, 0.12, zc, 0.07, S - 0.24, 0.16, clara)
    k, z = 0, 0.6
    while z < H - 0.7:
        a = 0.55 if k % 2 == 0 else 0.34
        pedra_box(c, S - 0.12 - a, S - 0.12 - (0.89 - a), z, a + 0.04, (0.89 - a) + 0.04, 0.4, clara, luz=0.92)
        k, z = k + 1, z + 0.425
    cachorros(c, 'x', 0.12, S - 0.12, S - 0.24, H - 0.62, clara, passo=0.55)
    cachorros(c, 'y', S - 0.12, 0.12, S - 0.24, H - 0.62, clara, passo=0.55)
    pedra_box(c, -0.12, -0.12, H - 0.35, S + 0.24, S + 0.24, 0.35, clara)
    slate = shingles(base=roof_base, seed=seed, rows=14)
    pyramid(c, -0.35, -0.35, S + 0.35, S + 0.35, H, 3.2, slate, uv=(2, 2))
    # seteiras e janela iluminada
    win = window_tex()
    c.face((S * 0.5 - 0.28, S - 0.1, H - 1.9), (0.56, 0, 0), (0, 0, -0.9), win, 1.0, emit=True)
    c.glow((S * 0.5, S, H - 1.45), 30, (1.0, 0.6, 0.2), 0.5)
    # moldura da janela: peitoril, verga e um arco de blocos
    pedra_box(c, S * 0.5 - 0.42, S - 0.14, H - 2.95, 0.84, 0.2, 0.14, clara)
    pedra_box(c, S * 0.5 - 0.38, S - 0.14, H - 1.0, 0.76, 0.14, 0.18, clara)
    pedra_box(c, S * 0.5 - 0.22, S - 0.14, H - 0.84, 0.44, 0.12, 0.14, clara)
    for dx in (-0.4, 0.28):
        pedra_box(c, S * 0.5 + dx, S - 0.13, H - 2.81, 0.12, 0.08, 1.81, clara)
    seteira(c, S * 0.2, S - 0.1, 1.6, 'x', 1.1, clara)
    seteira(c, S * 0.72, S - 0.1, 1.6, 'x', 1.1, clara)
    seteira(c, S - 0.1, S * 0.32, 1.6, 'y', 1.1, clara)
    seteira(c, S - 0.1, S * 0.76, 1.6, 'y', 1.1, clara)
    if flag is not None:
        mast = wood_tex(seed=5, planks=1, base=(0.18, 0.13, 0.09))
        c.box(S / 2 - 0.05, S / 2 - 0.05, H + 3.2, 0.1, 0.1, 2.0, mast)
        c.face((S / 2 + 0.05, S / 2 - 0.02, H + 5.1), (0.0, -0.0, 0), (0, 0, 0), mast, 1.0)
        c.face((S / 2 + 0.05, S / 2, H + 5.1), (0.9, 0.0, 0), (0.0, 0.0, -1.25), flag, 0.9)
    save(c, name)


def castelo():
    """Salão do castelo: salão de pedra com telhado, torre alta ao centro e duas torrinhas."""
    st, stl = stones()
    wood = wood_tex(seed=1)
    dark = wood_tex(seed=3, base=(0.18, 0.13, 0.09), planks=1)
    win = window_tex()
    L, D = 15.0, 8.8
    HW = 6.2
    c = cv(L, D, 17.0, pad=40, extra_h=1.0, extra_w=120)
    # degraus da entrada e fundação
    c.box(0, 0, 0, L, D, 0.7, st, uv_side=(8, 1))
    c.box(0.15, 0.15, 0.7, L - 0.3, D - 0.3, HW, stl, uv_side=(8, 3))
    c.box(-0.15, -0.15, HW + 0.7 - 0.4, L + 0.3, D + 0.3, 0.4, st, uv_side=(9, 1))
    # janelas altas em arco simples, iluminadas
    for wx in (1.5, 3.7, 10.3, 12.5):
        c.face((wx, D - 0.2, 4.6), (0.6, 0, 0), (0, 0, -1.5), win, 1.0, emit=True)
        c.box(wx - 0.1, D - 0.22, 3.05, 0.8, 0.14, 0.1, st)
        c.glow((wx + 0.3, D, 3.8), 30, (1.0, 0.6, 0.2), 0.5)
    # janelas na empena direita
    for wy in (2.0, 5.4):
        c.face((L - 0.2, wy + 0.6, 4.6), (0, -0.6, 0), (0, 0, -1.5), win, 1.0, emit=True)
        c.glow((L, wy + 0.3, 3.8), 26, (1.0, 0.6, 0.2), 0.35)
    # portão grande ao centro com moldura e degraus
    c.box(L / 2 - 1.9, D - 0.2, 0.7, 3.8, 0.9, 0.5, st)
    c.face((L / 2 - 1.1, D - 0.14, 3.9), (2.2, 0, 0), (0, 0, -3.2), dark, 0.6)
    c.box(L / 2 - 1.35, D - 0.16, 3.9, 2.7, 0.2, 0.3, st)
    for sx in (-1.35, 1.1):
        c.box(L / 2 + sx, D - 0.16, 0.7, 0.25, 0.2, 3.5, st)
    c.glow((L / 2, D, 3.0), 36, (1.0, 0.6, 0.25), 0.35)
    # telhado de duas águas (cumeeira ao longo de X)
    sl = shingles(base=(0.36, 0.13, 0.1), seed=61, rows=16)
    zr = HW + 0.7
    yc = -0.5 + (D + 1.0) / 2
    c.face((-0.5, -0.5, zr), (L + 1.0, 0, 0), (0, (D + 1.0) / 2, 2.8), sl, 0.6, (6, 2))
    c.face((L + 0.5, D + 0.5, zr), (0, -(D + 1.0), 0), (0, -(D + 1.0) / 2, 2.8), stl, 0.5, (2, 1), tri=True)
    c.face((-0.5, yc, zr + 2.8), (L + 1.0, 0, 0), (0, (D + 1.0) / 2, -2.8), sl, 0.8, (6, 2))
    # torrinhas nas pontas da frente
    for tx in (-1.1, L - 2.3):
        TS = 3.4
        c.box(tx, D - 2.6, 0, TS, TS, 0.6, st, uv_side=(3, 1))
        c.box(tx + 0.1, D - 2.5, 0.6, TS - 0.2, TS - 0.2, 9.0, stl, uv_side=(3, 3))
        c.box(tx - 0.1, D - 2.7, 8.9, TS + 0.2, TS + 0.2, 0.4, st, uv_side=(4, 1))
        pyramid(c, tx - 0.35, D - 2.95, tx + TS + 0.35, D + 0.45 - 0.0, 9.3, 3.0, sl, uv=(2, 2))
        c.face((tx + TS * 0.5 - 0.3, D + 0.7 - 0.05, 7.4), (0.6, 0, 0), (0, 0, -1.0), win, 1.0, emit=True)
        slit(c, tx + 0.5, D + 0.8 - 0.05, 2.0, 'x', h=1.2)
    # torre mestra alta no centro-fundo
    TS = 5.0
    tx, ty = L / 2 - TS / 2, 0.9
    c.box(tx, ty, HW, TS, TS, 8.2, stl, uv_side=(3, 4))
    c.box(tx - 0.2, ty - 0.2, HW + 8.0, TS + 0.4, TS + 0.4, 0.5, st, uv_side=(4, 1))
    merlons(c, tx - 0.2, ty - 0.2, HW + 8.5, TS + 0.4, TS + 0.4, stl, n_x=4, n_y=4, h=0.7, w=0.65)
    for k, wx in enumerate((tx + 0.9, tx + 3.0)):
        c.face((wx, ty + TS - 0.05, HW + 5.6), (0.6, 0, 0), (0, 0, -1.3), win, 1.0, emit=True)
        c.glow((wx + 0.3, ty + TS, HW + 4.9), 30, (1.0, 0.6, 0.2), 0.4)
    slit(c, tx + TS - 0.05, ty + 1.2, HW + 3.0, 'y', h=1.4)
    slit(c, tx + TS - 0.05, ty + 3.2, HW + 3.0, 'y', h=1.4)
    # bandeiras vermelhas na fachada
    ban = banner_tex((0.55, 0.1, 0.1))
    for bx in (L / 2 - 3.4, L / 2 + 2.7):
        c.face((bx, D - 0.14, 5.7), (0.7, 0, 0), (0, 0, -2.0), ban, 0.95)
    # mastro com bandeira no topo da torre
    mast = wood_tex(seed=5, planks=1, base=(0.18, 0.13, 0.09))
    c.box(tx + TS / 2 - 0.06, ty + TS / 2 - 0.06, HW + 8.5 + 0.7, 0.12, 0.12, 3.0, mast)
    c.face((tx + TS / 2 + 0.06, ty + TS / 2, HW + 12.0), (1.2, 0, 0), (0, 0, -1.6), ban, 0.95)
    save(c, 'castelo')


def sign_tex(kind, bg=(0.2, 0.14, 0.09)):
    """Placa de madeira com um desenho simples (espadas, poção, bigorna)."""
    w, h = 96, 64
    img = noise_tex(w, h, bg, 0.18, 6, 7, 0.05)
    yy, xx = np.mgrid[0:h, 0:w]
    ink = np.zeros((h, w), bool)
    if kind == 'espadas':
        for sgn in (1, -1):
            d = np.abs((xx - w / 2) * sgn * 0.55 - (yy - h / 2)) < 2.2
            ink |= d & (np.abs(xx - w / 2) < 30)
        ink |= (np.abs(yy - h * 0.72) < 2.5) & (np.abs(xx - w / 2) < 9)
    elif kind == 'pocao':
        ink |= ((xx - w / 2) ** 2 + (yy - h * 0.62) ** 2) < 15 ** 2
        ink |= (np.abs(xx - w / 2) < 4) & (yy > h * 0.18) & (yy < h * 0.5)
    elif kind == 'bigorna':
        ink |= (np.abs(xx - w / 2) < 25 - (yy - h * 0.3) * 0.5) & (yy > h * 0.3) & (yy < h * 0.55)
        ink |= (np.abs(xx - w / 2) < 8) & (yy >= h * 0.55) & (yy < h * 0.7)
        ink |= (np.abs(xx - w / 2) < 17) & (yy >= h * 0.7) & (yy < h * 0.8)
    col = {'espadas': (0.82, 0.78, 0.7), 'pocao': (0.75, 0.2, 0.3), 'bigorna': (0.7, 0.7, 0.72)}[kind]
    img[ink] = col
    img[:3] = img[-3:] = img[:, :3] = img[:, -3:] = (0.1, 0.07, 0.04)
    return img


def awning_tex(a=(0.6, 0.12, 0.1), b=(0.85, 0.8, 0.7)):
    img = np.zeros((16, 64, 3), np.float32)
    for i in range(64):
        img[:, i] = a if (i // 8) % 2 == 0 else b
    return img * (0.9 + 0.1 * smooth_noise(64, 16, 4, 3))[..., None]


def porta(c, x, y, wdt, hgt, dark, st):
    """Porta de madeira com moldura de pedra na face voltada para +y."""
    c.face((x, y - 0.04, hgt), (wdt, 0, 0), (0, 0, -hgt), dark, 0.58)
    c.box(x - 0.2, y - 0.1, hgt, wdt + 0.4, 0.24, 0.28, st)
    c.box(x - 0.2, y - 0.1, 0, 0.2, 0.24, hgt, st)
    c.box(x + wdt, y - 0.1, 0, 0.2, 0.24, hgt, st)


def poste_placa(c, x, y, z, tex, face='y'):
    """Placa pendurada num braço de madeira, na parede da frente (+y) ou do lado (+x)."""
    d = wood_tex(seed=3, base=(0.18, 0.13, 0.09), planks=1)
    if face == 'y':
        c.box(x, y, z + 0.55, 0.9, 0.08, 0.08, d)
        c.box(x + 0.05, y, z, 0.05, 0.08, 0.6, d)
        c.face((x + 0.1, y + 0.12, z + 0.05), (0.75, 0, 0), (0, 0, -0.55), tex, 0.95)
    else:
        c.box(x, y, z + 0.55, 0.08, 0.9, 0.08, d)
        c.face((x + 0.12, y + 0.8, z + 0.05), (0, -0.75, 0), (0, 0, -0.55), tex, 0.75)


def guilda():
    st, stl = stones()
    dark = wood_tex(seed=3, base=(0.18, 0.13, 0.09), planks=1)
    win = window_tex()
    L, D, HW = 10.4, 7.3, 3.7
    c = cv(L, D, HW + 6.0, pad=40)
    wall = timber_wall(L, HW, seed=51)
    wall2 = timber_wall(D, HW, seed=52)
    c.box(0, 0, 0, L, D, 0.5, st, uv_side=(5, 1))
    c.box(0.08, 0.08, 0.5, L - 0.16, D - 0.16, HW, wall)
    for wx in (0.9, 2.7, 6.6, 8.4):
        c.face((wx, D - 0.06, 3.1), (0.8, 0, 0), (0, 0, -0.95), win, 1.0, emit=True)
        c.glow((wx + 0.4, D, 2.6), 36, (1.0, 0.6, 0.2), 0.45)
    for wy in (1.6, 4.4):
        c.face((L - 0.06, wy + 0.8, 3.1), (0, -0.8, 0), (0, 0, -0.95), win, 1.0, emit=True)
    porta(c, L / 2 - 0.9, D - 0.05, 1.8, 2.5, dark, st)
    c.box(L / 2 - 1.3, D - 0.05, 0.5, 2.6, 0.7, 0.18, st)   # degrau
    poste_placa(c, L / 2 + 1.8, D, 2.6, sign_tex('espadas'), 'y')
    ban = banner_tex((0.15, 0.25, 0.5))
    for bx in (1.7, L - 2.6):
        c.face((bx, D - 0.05, 3.6), (0.7, 0, 0), (0, 0, -1.6), ban, 0.95)
    sl = shingles(base=(0.3, 0.17, 0.12), seed=71, rows=16)
    zr = HW + 0.5
    yc = -0.4 + (D + 0.8) / 2
    c.face((-0.4, -0.4, zr), (L + 0.8, 0, 0), (0, (D + 0.8) / 2, 2.6), sl, 0.6, (5, 2))
    c.face((L + 0.4, D + 0.4, zr), (0, -(D + 0.8), 0), (0, -(D + 0.8) / 2, 2.6), timber_wall(D, 2.4, 53), 0.5, (1, 1), tri=True)
    c.face((-0.4, yc, zr + 2.6), (L + 0.8, 0, 0), (0, (D + 0.8) / 2, -2.6), sl, 0.8, (5, 2))
    c.box(L * 0.2, D * 0.18, zr, 0.7, 0.7, 3.3, stl, uv_side=(1, 2))
    save(c, 'guilda')


def loja():
    st, stl = stones()
    dark = wood_tex(seed=3, base=(0.18, 0.13, 0.09), planks=1)
    wood = wood_tex(seed=1)
    win = window_tex()
    L, D, HW = 4.2, 4.2, 2.6
    c = cv(L, D, HW + 3.6, pad=40)
    wall = timber_wall(L, HW, seed=61)
    c.box(0, 0, 0, L, D, 0.4, st, uv_side=(3, 1))
    c.box(0.05, 0.05, 0.4, L - 0.1, D - 0.1, HW, wall)
    # balcão aberto na frente, com toldo listrado
    c.face((0.5, D - 0.04, 2.2), (1.7, 0, 0), (0, 0, -1.0), win, 1.0, emit=True)
    c.glow((1.35, D, 1.7), 36, (1.0, 0.6, 0.2), 0.5)
    c.box(0.4, D, 0.4, 1.9, 0.5, 0.75, wood)
    porta(c, 2.8, D - 0.04, 0.9, 1.7, dark, st)
    aw = awning_tex()
    c.face((0.3, D, 2.55), (2.2, 0, 0), (0, 0.95, -0.55), aw, 0.9, (1, 1))
    poste_placa(c, 3.1, D, 2.35, sign_tex('pocao'), 'y')
    c.face((L - 0.04, D * 0.5 + 0.3, 2.2), (0, -0.7, 0), (0, 0, -0.8), win, 1.0, emit=True)
    sh = shingles(base=(0.12, 0.2, 0.18), seed=81, rows=14)
    yc = -0.35 + (D + 0.7) / 2
    c.face((-0.3, -0.35, 3.0), (L + 0.6, 0, 0), (0, (D + 0.7) / 2, 2.0), sh, 0.55, (3, 2))
    c.face((L + 0.3, D + 0.35, 3.0), (0, -(D + 0.7), 0), (0, -(D + 0.7) / 2, 2.0), timber_wall(D, 2.0, 62), 0.5, (1, 1), tri=True)
    c.face((-0.3, yc, 5.0), (L + 0.6, 0, 0), (0, (D + 0.7) / 2, -2.0), sh, 0.8, (3, 2))
    c.box(0.7, D * 0.2, 2.9, 0.55, 0.55, 2.8, stl, uv_side=(1, 2))
    save(c, 'loja')


def ferraria():
    st, stl = stones()
    dark = wood_tex(seed=3, base=(0.18, 0.13, 0.09), planks=1)
    win = window_tex()
    iron = dp.iron_tex()
    L, D, HW = 4.2, 4.2, 2.6
    c = cv(L, D, HW + 5.0, pad=40)
    c.box(0, 0, 0, L, D, 0.4, st, uv_side=(3, 1))
    c.box(0.05, 0.05, 0.4, L - 0.1, D - 0.1, HW, stl, uv_side=(3, 2))
    # forja aberta: boca escura com brasa
    c.face((0.6, D - 0.04, 2.2), (1.9, 0, 0), (0, 0, -1.7), np.zeros((4, 4, 3)) + 0.05, 1.0)
    c.face((0.9, D - 0.05, 1.0), (1.3, 0, 0), (0, 0, -0.45), np.zeros((4, 4, 3)) + np.array([1.0, 0.38, 0.1]), 1.0, emit=True)
    c.glow((1.55, D, 0.9), 50, (1.0, 0.45, 0.1), 0.9)
    c.box(2.8, D + 0.3, 0.4, 0.8, 0.45, 0.45, iron)       # bigorna na frente
    c.box(2.95, D + 0.38, 0.85, 0.5, 0.3, 0.12, iron)
    porta(c, 2.9, D - 0.04, 0.9, 1.75, dark, st)
    poste_placa(c, 2.3, D, 2.4, sign_tex('bigorna'), 'y')
    sh = shingles(base=(0.2, 0.16, 0.14), seed=91, rows=14)
    yc = -0.35 + (D + 0.7) / 2
    c.face((-0.3, -0.35, 3.0), (L + 0.6, 0, 0), (0, (D + 0.7) / 2, 1.8), sh, 0.55, (3, 2))
    c.face((L + 0.3, D + 0.35, 3.0), (0, -(D + 0.7), 0), (0, -(D + 0.7) / 2, 1.8), stl, 0.5, (1, 1), tri=True)
    c.face((-0.3, yc, 4.8), (L + 0.6, 0, 0), (0, (D + 0.7) / 2, -1.8), sh, 0.8, (3, 2))
    # chaminé alta, quente no topo
    c.box(L - 1.5, D * 0.35, 2.8, 0.8, 0.8, 4.4, stl, uv_side=(1, 3))
    c.glow((L - 1.1, D * 0.35 + 0.8, 7.0), 30, (1.0, 0.4, 0.1), 0.35)
    save(c, 'ferraria')


PECAS = {
    'guilda': guilda,
    'loja': loja,
    'ferraria': ferraria,
    'muralha_x': lambda: muralha('muralha_x', 'x', 1),
    'muralha_y': lambda: muralha('muralha_y', 'y', 2),
    'muralha_quina': lambda: muralha_quina('muralha_quina'),
    'torre_cidade': lambda: torre('torre_cidade', (0.17, 0.18, 0.22), 8.2, 41, 3.0, banner_tex((0.15, 0.25, 0.5))),
    'torre_castelo': lambda: torre('torre_castelo', (0.38, 0.14, 0.1), 6.8, 43, 3.0),
    'castelo': castelo,
}

PECAS['portao_arco_x'] = lambda: portao_arco('portao_arco_x', 'x')
PECAS['portao_arco_y'] = lambda: portao_arco('portao_arco_y', 'y')

if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    want = sys.argv[1:] or list(PECAS)
    for n in want:
        PECAS[n]()
