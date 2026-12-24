#!/usr/bin/env python3
"""Fundos dos menus: couro escuro que se repete sem emenda e pergaminho velho com borda queimada. uso: ui_fundos.py <pasta>"""
import sys, numpy as np
from PIL import Image
def gaussian_filter(a, s, mode=None):
    s = s if isinstance(s, tuple) else (s, s); F = np.fft.fft2(a)
    for e in (0, 1):
        k = np.exp(-2 * (np.pi * s[e] * np.fft.fftfreq(a.shape[e])) ** 2); F = F * (k[:, None] if e == 0 else k[None])
    return np.fft.ifft2(F).real
OUT = sys.argv[1]; r = np.random.RandomState(4)
def ruido(n, *ss):
    d = 0
    for s, p in ss:
        a = gaussian_filter(r.randn(n, n), s, mode='wrap'); d = d + a / a.std() * p
    return d
def salva(nome, rgb, a=None):
    im = np.clip(rgb, 0, 1) * 255
    if a is not None: im = np.dstack([im, np.clip(a, 0, 1) * 255])
    Image.fromarray(im.astype('uint8')).save('%s/%s.png' % (OUT, nome))
N = 256
h = ruido(N, (1.2, .5), (3, .6), (9, .5)); gx = np.roll(h, 1, 1) - np.roll(h, -1, 1); gy = np.roll(h, 1, 0) - np.roll(h, -1, 0)
m = ruido(N, (24, 1), (50, 1)); l = .5 + .10 * (gx + gy) + .06 * m
salva('couro', np.dstack([.070 + .055 * l, .048 + .036 * l, .040 + .026 * l]))
N = 512
h = ruido(N, (1, .3), (4, .4), (14, .6), (40, 1)); f = ruido(N, (.7, 1)); fx = gaussian_filter(r.randn(N, N), (.8, 9), mode='wrap'); fx /= fx.std()
y, x = np.mgrid[0:N, 0:N]; b = np.minimum(np.minimum(x, N - 1 - x), np.minimum(y, N - 1 - y)) + 5 * ruido(N, (3, .7), (9, 1))
q = np.clip(1 - b / 46, 0, 1) ** 1.6; t = .80 + .035 * h + .015 * fx + .01 * f
rgb = np.dstack([t * .86, t * .72, t * .50]) * (1 - .78 * q)[..., None] + np.dstack([q * .10, q * .045, q * .015])
salva('pergaminho', rgb, np.clip((b - 6) / 3, 0, 1))
