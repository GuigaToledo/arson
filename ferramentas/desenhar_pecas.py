#!/usr/bin/env python3
"""Desenha por código as peças simples do cenário em perspectiva isométrica,
com texturas (madeira procedural, pedra real ambientCG), luz vinda do alto à
esquerda e contorno escuro leve. Renderiza em 2x e reduz (bordas suaves).

  python3 ferramentas/desenhar_pecas.py   ->  godot/assets/objetos/<peça>.png
"""
import os, math
import numpy as np
from PIL import Image, ImageFilter
from desenhar_pecas_base import *

def habitat_pieces(stone, stone_l, dark, wood_h, iron):
    """Peças das regiões novas: cemitério, caverna, selva e acampamentos."""
    moss = (0.28, 0.3, 0.22)
    grave = photo_tex('godot/assets/textures/stone_c.jpg', 0.55)
    # lápides
    for k in range(2):
        c = Canvas(120, 150, (60, 120))
        c.box(-0.3, -0.12, 0, 0.6, 0.24, 0.12, grave)
        if k == 0:
            c.box(-0.22, -0.07, 0.12, 0.44, 0.14, 0.7, grave)
            c.cylinder(0, 0, 0.72, 0.22, 0.1, grave)
        else:
            c.box(-0.06, -0.06, 0.12, 0.12, 0.12, 0.95, grave)
            c.box(-0.28, -0.06, 0.62, 0.56, 0.12, 0.12, grave)

        c.save('lapide' if k == 0 else 'lapide_cruz')
    # cruz de madeira torta
    c = Canvas(110, 160, (55, 130))
    c.box(-0.05, -0.05, 0, 0.1, 0.1, 1.1, dark)
    c.box(-0.3, -0.04, 0.72, 0.6, 0.08, 0.08, dark)
    c.save('cruz')
    # cerca de ferro
    c = Canvas(260, 170, (40, 125))
    for i in range(9):
        c.box(i * 0.4, 0, 0, 0.05, 0.05, 1.0 + 0.15 * (i % 2), iron)
    c.box(-0.05, 0.0, 0.25, 3.35, 0.05, 0.06, iron)
    c.box(-0.05, 0.0, 0.85, 3.35, 0.05, 0.06, iron)
    c.save('cerca_ferro')
    # cripta (mausoléu)
    c = Canvas(330, 330, (165, 200))
    L, D = 2.6, 2.2
    c.box(0, 0, 0, L, D, 0.3, grave, uv_side=(2, 1))
    c.box(0.1, 0.1, 0.3, L - 0.2, D - 0.2, 1.9, stone, uv_side=(2, 2))
    c.face((L / 2 - 0.4, D - 0.09, 1.75), (0.8, 0, 0), (0, 0, -1.45), np.zeros((4, 4, 3)) + 0.02, 1.0)
    for px in (L / 2 - 0.7, L / 2 + 0.55):
        c.box(px, D - 0.15, 0.3, 0.16, 0.16, 1.9, stone_l)
    slate = shingles(base=(0.12, 0.12, 0.14), seed=81, rows=8)
    c.roof(-0.15, -0.15, 2.2, L + 0.3, D + 0.3, 0.8, slate, stone)
    c.box(L / 2 - 0.05, D / 2 - 0.05, 3.0, 0.1, 0.1, 0.6, stone_l)
    c.box(L / 2 - 0.22, D / 2 - 0.05, 3.35, 0.44, 0.1, 0.1, stone_l)
    c.glow((L / 2, D, 1.0), 26, (0.45, 0.9, 0.55), 0.6)

    c.save('cripta')
    # árvore morta (galhos secos)
    c = Canvas(220, 280, (110, 250))
    bark = noise_tex(64, 128, (0.17, 0.14, 0.12), 0.3, 3, 90, 0.2)
    c.cylinder(0, 0, 0, 0.22, 2.4, bark, bulge=-0.05)
    r = np.random.default_rng(91)
    for i in range(6):
        ang = i / 6 * 2 * np.pi + r.random() * 0.5
        z = 1.4 + r.random() * 1.0
        for j in range(14):
            d = 0.12 + j * 0.06
            c.blob(np.cos(ang) * d, np.sin(ang) * d, z + j * 0.055 + (j / 14) ** 2 * 0.3, 0.07 - j * 0.0035, bark, rough=0.05)
    c.save('arvore_morta')
    # ossos no chão
    c = Canvas(130, 80, (65, 50))
    bone = noise_tex(32, 32, (0.78, 0.74, 0.62), 0.15, 3, 95)
    c.box(-0.4, -0.04, 0, 0.8, 0.08, 0.07, bone)
    c.box(0.0, -0.3, 0, 0.07, 0.6, 0.07, bone)
    c.blob(0.3, 0.25, 0.1, 0.14, bone, rough=0.08)
    c.save('ossos')
    # caverna: rochedo grande, estalagmite e cristal
    cave = noise_tex(128, 128, (0.3, 0.28, 0.26), 0.3, 5, 99, 0.25)
    for k in range(2):
        c = Canvas(300, 320, (150, 230))
        r = np.random.default_rng(100 + k)
        for i in range(5):
            c.blob(r.random() * 1.0 - 0.5, r.random() * 1.0 - 0.5, 0.5 + r.random() * 1.2 + i * 0.25, 0.7 + r.random() * 0.4, cave, ry=0.75, rough=0.12)
        c.save('rochedo' if k == 0 else 'rochedo2')
    c = Canvas(120, 220, (60, 190))
    for i in range(6):
        c.cylinder(0, 0, i * 0.3, 0.3 - i * 0.045, 0.32, cave)
    c.save('estalagmite')
    c = Canvas(130, 170, (65, 140))
    crys = noise_tex(32, 32, (0.35, 0.55, 0.85), 0.25, 3, 110)
    for (x, y, h) in ((0, 0, 1.1), (0.22, 0.1, 0.7), (-0.2, 0.12, 0.6)):
        c.box(x - 0.08, y - 0.08, 0, 0.16, 0.16, h, crys, light=1.3)
    c.glow((0, 0, 0.6), 30, (0.4, 0.7, 1.0), 0.9)
    c.save('cristal')
    # selva: árvore grande com copa larga, palmeira-de-folhas e samambaia
    tree('arvore_selva', (0.08, 0.2, 0.07), 120)
    tree('arvore_selva2', (0.15, 0.22, 0.05), 121)
    c = Canvas(220, 160, (110, 120))
    lv = leaves((0.12, 0.26, 0.08), 130)
    r = np.random.default_rng(131)
    for i in range(7):
        a = i / 7 * 2 * np.pi
        c.blob(np.cos(a) * 0.5, np.sin(a) * 0.5, 0.25 + r.random() * 0.2, 0.42, lv, ry=0.5, rough=0.3)
    c.blob(0, 0, 0.45, 0.45, lv, ry=0.6, rough=0.3)
    c.save('samambaia')
    # acampamentos: paliçada, tenda de couro, totem
    logs = wood_tex(seed=140, base=(0.24, 0.17, 0.1), planks=1)
    c = Canvas(260, 220, (40, 170))
    for i in range(7):
        h = 1.6 + 0.2 * math.sin(i * 1.7)
        c.cylinder(i * 0.45, 0, 0, 0.2, h, logs)
        c.cylinder(i * 0.45, 0, h, 0.12, 0.2, logs)
    c.box(-0.1, 0.15, 0.9, 3.1, 0.06, 0.1, dark)
    c.save('palicada')
    hide = noise_tex(128, 128, (0.42, 0.3, 0.2), 0.25, 5, 150, 0.1)
    for k, base in enumerate([(0.42, 0.3, 0.2), (0.3, 0.32, 0.22)]):
        hide = noise_tex(128, 128, base, 0.25, 5, 150 + k, 0.1)
        c = Canvas(260, 260, (130, 190))
        top = (0, 0, 2.3)
        b = [(-1.0, -1.0), (1.0, -1.0), (1.0, 1.0), (-1.0, 1.0)]
        for (p, q, sh) in ((b[0], b[3], 0.55), (b[3], b[2], 0.8), (b[2], b[1], 0.5)):
            c.face((p[0], p[1], 0), (q[0] - p[0], q[1] - p[1], 0), (top[0] - p[0], top[1] - p[1], 2.3), hide, sh, tri=True)
        c.face((-0.25, 1.0, 0.9), (0.5, 0, 0), (0, 0, -0.9), np.zeros((4, 4, 3)) + 0.04, 1.0)
        for (x, y) in ((0.15, 0.1), (-0.12, 0.12)):
            c.box(x - 0.03, y - 0.03, 2.2, 0.06, 0.06, 0.55, dark)
        c.save('tenda_couro' if k == 0 else 'tenda_orc')
    c = Canvas(130, 300, (65, 270))
    tot = wood_tex(seed=160, base=(0.3, 0.2, 0.12), planks=1)
    c.cylinder(0, 0, 0, 0.26, 2.8, tot, bands=(0.3, 0.55, 0.8), band_tex=noise_tex(16, 16, (0.55, 0.15, 0.1), 0.2, 2, 161))
    c.box(-0.6, -0.08, 2.2, 1.2, 0.16, 0.2, tot)
    c.blob(0, 0, 3.0, 0.24, noise_tex(32, 32, (0.78, 0.74, 0.62), 0.15, 3, 162), rough=0.1)
    c.save('totem')
    # rochas de ciclope (pedra rolada gigante)
    c = Canvas(280, 260, (140, 190))
    rk = noise_tex(128, 128, (0.4, 0.37, 0.33), 0.3, 5, 170, 0.25)
    c.blob(0, 0, 0.9, 1.1, rk, ry=0.85, rough=0.1)
    c.blob(0.7, 0.5, 0.4, 0.5, rk, ry=0.8, rough=0.1)
    c.save('pedregulho')


def main():
    os.makedirs(OUT, exist_ok=True)
    wood = wood_tex(seed=1)
    wood2 = wood_tex(seed=4, base=(0.22, 0.17, 0.12), planks=3)
    wood_h = wood_tex(seed=2, vertical=False)
    dark = wood_tex(seed=3, base=(0.18, 0.13, 0.09), planks=1)
    iron = iron_tex()
    stone = photo_tex('godot/assets/textures/stone_c.jpg', 0.62)
    stone_l = photo_tex('godot/assets/textures/stone_c.jpg', 0.78)
    win = window_tex()

    # ---------------- peças pequenas
    c = Canvas(200, 200, (100, 150))
    c.box(-0.5, -0.1, 0, 0.6, 0.6, 0.6, wood)
    c.box(0.15, -0.5, 0, 0.6, 0.6, 0.6, wood2)
    c.box(-0.25, -0.35, 0.6, 0.55, 0.55, 0.55, wood)
    c.save('caixotes')

    c = Canvas(120, 160, (60, 125))
    c.cylinder(0, 0, 0, 0.36, 0.95, wood_tex(seed=6, planks=10), bulge=0.12, top_tex=wood_tex(seed=7, vertical=False), bands=(0.15, 0.5, 0.85), band_tex=iron)
    c.save('barril')

    c = Canvas(260, 170, (40, 125))
    for i in range(6):
        c.box(i * 0.6, 0, 0, 0.12, 0.12, 1.0 + 0.08 * math.sin(i * 2.1), dark)
    c.box(-0.05, 0.02, 0.3, 3.2, 0.08, 0.12, wood_h)
    c.box(-0.05, 0.02, 0.75, 3.2, 0.08, 0.12, wood_h)
    c.save('cerca')

    c = Canvas(200, 140, (70, 100))
    c.box(0, 0, 0, 0.12, 0.38, 0.42, dark)
    c.box(1.45, 0, 0, 0.12, 0.38, 0.42, dark)
    c.box(-0.1, -0.02, 0.42, 1.8, 0.42, 0.09, wood_h)
    c.save('banco')

    c = Canvas(130, 260, (55, 235))
    c.box(-0.1, -0.1, 0, 0.2, 0.2, 2.9, dark)
    c.box(-0.08, -0.08, 2.75, 0.75, 0.12, 0.09, dark)
    c.box(0.45, -0.12, 2.15, 0.26, 0.26, 0.42, iron)
    c.face((0.46, 0.15, 2.52), (0.24, 0, 0), (0, 0, -0.34), win, 1.0, emit=True)
    c.glow((0.58, 0.01, 2.36), 22, (1.0, 0.62, 0.22), 1.4)
    c.box(0.42, -0.15, 2.57, 0.32, 0.32, 0.06, iron)
    c.save('lampiao')

    c = Canvas(240, 260, (120, 205))
    c.cylinder(0, 0, 0, 0.8, 0.75, stone, top_tex=np.zeros((8, 8, 3)) + np.array([0.03, 0.06, 0.08]))
    c.box(-0.85, -0.08, 0.75, 0.15, 0.15, 1.35, dark)
    c.box(0.72, -0.08, 0.75, 0.15, 0.15, 1.35, dark)
    c.box(-0.8, -0.04, 1.85, 1.65, 0.08, 0.08, dark)
    c.roof(-1.1, -0.7, 2.05, 2.2, 1.4, 0.55, shingles(seed=3), dark)
    c.cylinder(0.05, 0.05, 1.25, 0.16, 0.25, wood_tex(seed=8, planks=6), bands=(0.5,), band_tex=iron)
    c.save('poco')

    # ---------------- casa (enxaimel, fundação de pedra, telhado de ripas, chaminé)
    for k, (L, D) in enumerate([(4.4, 4.0), (4.0, 4.3)]):
        c = Canvas(430, 450, (215, 240))
        wall = timber_wall(max(L, D), 2.6, seed=10 + k)
        c.box(0, 0, 0, L, D, 0.45, stone, uv_side=(3, 1))
        c.box(0.05, 0.05, 0.45, L - 0.1, D - 0.1, 2.6, wall)
        for wx in (0.6, L - 1.3):
            c.face((wx, D - 0.04, 2.25), (0.7, 0, 0), (0, 0, -0.75), win, 1.0, emit=True)
            c.glow((wx + 0.35, D, 1.85), 34, (1.0, 0.6, 0.2), 0.55)
        c.face((L / 2 - 0.45, D - 0.04, 2.1), (0.9, 0, 0), (0, 0, -1.65), dark, 0.55)
        c.face((L - 0.04, D * 0.55 + 0.35, 2.25), (0, -0.7, 0), (0, 0, -0.75), win, 1.0, emit=True)
        sh = shingles(seed=20 + k, rows=14)
        def chimney(c=c, L=L, D=D):
            c.box(0.7, D * 0.2, 2.6, 0.6, 0.6, 3.0, stone_l, uv_side=(1, 2))
        yc = -0.35 + (D + 0.7) / 2
        c.face((-0.3, -0.35, 3.05), (L + 0.6, 0, 0), (0, (D + 0.7) / 2, 2.1), sh, 0.55, (3, 2))
        chimney()
        c.face((L + 0.3, D + 0.35, 3.05), (0, -(D + 0.7), 0), (0, -(D + 0.7) / 2, 2.1), timber_wall(D, 2.0, 30 + k), 0.5, (1, 1), tri=True)
        c.face((-0.3, yc, 5.15), (L + 0.6, 0, 0), (0, (D + 0.7) / 2, -2.1), sh, 0.8, (3, 2))
        c.save('casa' if k == 0 else 'casa2')

    # ---------------- templo de pedra com torre
    c = Canvas(740, 700, (215, 380))
    L, D = 9.0, 4.4
    c.box(0, 0, 0, L, D, 0.5, stone, uv_side=(5, 1))
    c.box(0.1, 0.1, 0.5, L - 0.2, D - 0.2, 3.6, stone_l, uv_side=(4, 2))
    # janelas na escala do personagem (ART_DIRECTION: altura ≤ 0,45 × personagem), com peitoril e verga de pedra
    for wx in (1.2, 3.0, 5.8):
        c.face((wx, D - 0.09, 2.9), (0.42, 0, 0), (0, 0, -0.95), win, 1.0, emit=True)
        c.box(wx - 0.08, D - 0.12, 1.88, 0.58, 0.12, 0.08, stone)
        c.box(wx - 0.06, D - 0.12, 2.9, 0.54, 0.12, 0.12, stone)
        c.glow((wx + 0.21, D, 2.4), 26, (1.0, 0.6, 0.2), 0.45)
    c.face((4.0, D - 0.09, 2.7), (1.1, 0, 0), (0, 0, -2.2), dark, 0.5)
    slate = shingles(base=(0.16, 0.16, 0.18), seed=40, rows=16)
    yc = -0.3 + (D + 0.6) / 2
    c.face((-0.3, -0.3, 4.1), (L + 0.6, 0, 0), (0, (D + 0.6) / 2, 2.4), slate, 0.55, (5, 2))
    c.face((L + 0.3, D + 0.3, 4.1), (0, -(D + 0.6), 0), (0, -(D + 0.6) / 2, 2.4), stone_l, 0.5, (2, 1), tri=True)
    c.face((-0.3, yc, 6.5), (L + 0.6, 0, 0), (0, (D + 0.6) / 2, -2.4), slate, 0.8, (5, 2))
    tx, ty = L - 0.1, 0.9
    c.box(tx, ty, 0, 2.4, 2.4, 8.0, stone_l, uv_side=(2, 4))
    c.face((tx + 0.8, ty + 2.39, 7.3), (0.8, 0, 0), (0, 0, -1.2), np.zeros((4, 4, 3)) + 0.03, 1.0)
    top = (tx + 1.2, ty + 1.2, 10.6)
    c.face((tx - 0.15, ty + 2.55, 8.0), (2.7, 0, 0), (top[0] - tx + 0.15, top[1] - ty - 2.55, 2.6), slate, 0.82, (2, 2), tri=True)
    c.face((tx + 2.55, ty + 2.55, 8.0), (0, -2.7, 0), (top[0] - tx - 2.55, top[1] - ty - 2.55, 2.6), slate, 0.5, (2, 2), tri=True)
    c.save('templo')

    # ---------------- árvores
    tree('arvore', (0.17, 0.24, 0.11), 11)
    tree('arvore_outono', (0.42, 0.21, 0.08), 12)
    tree('arvore_escura', (0.13, 0.17, 0.1), 13)
    tree('pinheiro', (0.1, 0.17, 0.1), 14, pine=True)

    # ---------------- carroça
    c = Canvas(300, 220, (110, 150))
    wt = wheel_tex()
    for wx in (0.25, 1.35):
        c.face((wx, -0.05, 1.0), (0.9, 0, 0), (0, 0, -0.9), wt, 0.45, disk=True)
    c.box(0, 0, 0.55, 2.2, 1.1, 0.12, wood_h)
    c.box(0, 0, 0.67, 2.2, 0.08, 0.45, wood2)
    c.box(0, 0.08, 0.67, 0.08, 0.95, 0.45, wood2)
    c.box(2.12, 0.08, 0.67, 0.08, 0.95, 0.45, wood2)
    c.box(0.3, 0.2, 0.67, 0.6, 0.6, 0.5, wood)
    c.cylinder(1.4, 0.55, 0.67, 0.3, 0.7, wood_tex(seed=6, planks=10), bulge=0.1, bands=(0.2, 0.8), band_tex=iron)
    c.box(0, 1.03, 0.67, 2.2, 0.08, 0.45, wood2)
    for wx in (0.25, 1.35):
        c.face((wx, 1.15, 1.0), (0.9, 0, 0), (0, 0, -0.9), wt, 0.85, disk=True)
    c.box(2.2, 0.35, 0.6, 1.3, 0.07, 0.07, dark)
    c.box(2.2, 0.75, 0.6, 1.3, 0.07, 0.07, dark)
    c.save('carroca')

    # ---------------- fogueira (o fogo vem das partículas no jogo)
    c = Canvas(160, 110, (80, 60))
    c.blob(0, 0, 0, 0.5, np.zeros((8, 8, 3)) + 0.06, ry=0.45, rough=0.1)
    for i in range(9):
        a = i / 9 * 2 * np.pi
        c.blob(np.cos(a) * 0.62, np.sin(a) * 0.62, 0.08, 0.17, stone_l, ry=0.8, rough=0.15)
    c.box(-0.45, -0.07, 0.05, 0.9, 0.14, 0.14, dark)
    c.box(-0.07, -0.45, 0.12, 0.14, 0.9, 0.14, wood2)
    c.glow((0, 0, 0.15), 28, (1.0, 0.45, 0.1), 0.9)
    c.save('fogueira')

    # ---------------- tenda de feira
    c = Canvas(260, 260, (90, 190))
    canvas = noise_tex(128, 128, (0.45, 0.36, 0.26), 0.2, 6, 50, 0.1)
    yy = np.mgrid[0:128, 0:128][1]
    canvas[(yy // 16) % 2 == 0] *= np.array([0.75, 0.5, 0.4])
    for px, py in ((0, 0), (2.2, 0), (0, 1.6), (2.2, 1.6)):
        c.box(px, py, 0, 0.12, 0.12, 2.3 if py == 0 else 1.9, dark)
    c.box(0.1, 0.5, 0, 2.0, 0.9, 0.85, wood_h)
    for i in range(5):
        c.blob(0.3 + i * 0.38, 0.9, 0.95, 0.13, noise_tex(32, 32, (0.5, 0.32, 0.12) if i % 2 else (0.35, 0.4, 0.15), 0.3, 3, 60 + i), ry=0.8)
    c.box(1.2, 0.6, 0.85, 0.5, 0.4, 0.3, wood)
    c.face((-0.25, -0.25, 2.45), (2.7, 0, 0), (0, 2.1, -0.6), canvas, 0.85, (1, 1))
    c.face((-0.25, 1.85, 1.85), (2.7, 0, 0), (0, 0, -0.35), canvas, 0.7, (2, 1))
    c.save('tenda')

    # ---------------- pedras
    for k in range(2):
        c = Canvas(200, 160, (100, 110))
        r = np.random.default_rng(70 + k)
        for i in range(3 + k):
            c.blob(r.random() * 0.8 - 0.4, r.random() * 0.8 - 0.4, 0.25 + r.random() * 0.2, 0.45 + r.random() * 0.35, stone, ry=0.7, rough=0.25)
        c.save('pedra' if k == 0 else 'pedra2')

    habitat_pieces(stone, stone_l, dark, wood_h, iron)

    import json
    # mescla com o arquivo existente: outras ferramentas (cidade, interiores, reduzir_cascos) guardam
    # âncoras ali; sobrescrever apagava as de todos os prédios a cada build do CI
    caminho = os.path.join(OUT, 'ancoras.json')
    atual = {}
    if os.path.exists(caminho):
        try:
            atual = json.load(open(caminho))
        except ValueError:
            atual = {}
    atual.update(ANCHORS)
    json.dump(atual, open(caminho, 'w'), indent=1)


if __name__ == '__main__':
    main()
