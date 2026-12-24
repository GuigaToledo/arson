#!/usr/bin/env python3
"""Separa cada ícone de material em duas camadas: <nome>.png (parte neutra, pintada pelo jogo) e <nome>_f.png (cores próprias).
uso: icones_camadas.py <pasta dos renders> <godot/assets/itens/mat>"""
import sys, glob, os, numpy as np
from PIL import Image
os.makedirs(sys.argv[2], exist_ok=True)
for f in sorted(glob.glob(sys.argv[1] + '/*.png')):
    a = np.asarray(Image.open(f).convert('RGBA')).astype(float) / 255; rgb = a[..., :3]; mx = rgb.max(2); s = (mx - rgb.min(2)) / np.maximum(mx, .08)
    t = np.clip((s - .10) / .12, 0, 1); w = t * t * (3 - 2 * t); n = os.path.basename(f)[:-4]
    if w[a[..., 3] > .5].mean() > .93: w[:] = 1
    Image.fromarray((np.dstack([rgb, a[..., 3] * w]) * 255).astype('uint8')).save(f'{sys.argv[2]}/{n}_f.png', optimize=True) if w[a[..., 3] > .5].max() > .3 else None
    if w.min() < 1:
        g = np.repeat((rgb.mean(2) * 1.12).clip(0, 1)[..., None], 3, 2); Image.fromarray((np.dstack([g, a[..., 3]]) * 255).astype('uint8')).save(f'{sys.argv[2]}/{n}.png', optimize=True)
