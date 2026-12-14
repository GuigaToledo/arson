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
    grave = photo_tex('godot/assets/textures/stone_c.jpg', 0.55)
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
    # caverna: rochedo grande, estalagmite e cristal
    cave = noise_tex(128, 128, (0.3, 0.28, 0.26), 0.3, 5, 99, 0.25)
    for k in range(2):
        c = Canvas(300, 320, (150, 230))
        r = np.random.default_rng(100 + k)
        for i in range(5):
            c.blob(r.random() * 1.0 - 0.5, r.random() * 1.0 - 0.5, 0.5 + r.random() * 1.2 + i * 0.25, 0.7 + r.random() * 0.4, cave, ry=0.75, rough=0.12)
        c.save('rochedo' if k == 0 else 'rochedo2')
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

    c = Canvas(130, 260, (55, 235))
    c.box(-0.1, -0.1, 0, 0.2, 0.2, 2.9, dark)
    c.box(-0.08, -0.08, 2.75, 0.75, 0.12, 0.09, dark)
    c.box(0.45, -0.12, 2.15, 0.26, 0.26, 0.42, iron)
    c.face((0.46, 0.15, 2.52), (0.24, 0, 0), (0, 0, -0.34), win, 1.0, emit=True)
    c.glow((0.58, 0.01, 2.36), 22, (1.0, 0.62, 0.22), 1.4)
    c.box(0.42, -0.15, 2.57, 0.32, 0.32, 0.06, iron)
    c.save('lampiao')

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

    habitat_pieces(stone, stone_l, dark, wood_h, iron)

    import desenhar_objetos  # barris, poço, barraca, cemitério, caverna, acampamentos
    desenhar_objetos.desenhar()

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
