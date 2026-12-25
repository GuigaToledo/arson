"""Desenha a rede de captura: malha de corda simulada em 3D (gravidade, peso na borda, corpo da aranha por baixo) e pintada quadro a quadro.
Uso: python ferramentas/rede_captura.py [pasta de saída]   -> rede.webp (folha 7 x 4 de 192 px)
Linhas: 0 = girando no ar (7), 1 = caindo por cima (7), 2 = a aranha se debatendo (7, em laço), 3 = recolhida (7)."""
import sys, math, os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
L, SS, COLS = 192, 4, 7
ESC = 62.0            # pixels por unidade
PASSO = 0.17
rng = np.random.default_rng(4)

# ---- malha em losango dentro de um círculo
ids, P = {}, []
n = int(1.5 / PASSO)
c45 = math.sqrt(0.5)
for i in range(-n, n + 1):
    for j in range(-n, n + 1):
        x, y = (i - j) * PASSO * c45, (i + j) * PASSO * c45
        if x * x + y * y <= 1.0:
            ids[(i, j)] = len(P); P.append((x, y, 0.0))
E = [(a, ids[k]) for (i, j), a in ids.items() for k in ((i + 1, j), (i, j + 1)) if k in ids]
nm = len(P)
B = 28                # borda: corda grossa com pesos
for k in range(B):
    a = 2 * math.pi * k / B; P.append((math.cos(a) * 1.06, math.sin(a) * 1.06, 0.0))
borda = [(nm + k, nm + (k + 1) % B) for k in range(B)]
P = np.array(P)
liga = []
for a in range(nm):
    if sum(1 for e in E if a in e) < 4:
        d = np.linalg.norm(P[nm:] - P[a], axis=1); liga.append((a, nm + int(d.argmin())))
E += liga
T = E + borda
ia, ib = np.array([t[0] for t in T]), np.array([t[1] for t in T])
R0 = np.linalg.norm(P[ia] - P[ib], axis=1)
W = np.ones(len(P)); W[nm:] = 0.35
G = np.bincount(np.concatenate([ia, ib]), minlength=len(P)).astype(float)

def corpos(f):
    """Bolas que fazem o corpo e as patas da aranha; f = fase do debater (0..1)."""
    s, c = math.sin(2 * math.pi * f), math.cos(2 * math.pi * f)
    l = [(0.0 + 0.05 * s, 0.12, 0.27 + 0.06 * abs(c), 0.33), (0.03 * c, -0.3, 0.22 + 0.05 * abs(s), 0.24)]
    for k in range(8):
        a = math.radians([35, 68, 112, 145, 215, 248, 292, 325][k])
        m = 0.13 * math.sin(2 * math.pi * f + k * 2.1)
        for r, z, t in ((0.42, 0.34, 0.09), (0.62, 0.16, 0.07)):
            l.append((math.cos(a) * r, math.sin(a) * r, z + m * (1.0 if r < 0.5 else 0.6), t))
    return np.array(l)

def passo(X, V, C, dt=1 / 60, g=9.0):
    X0 = X.copy(); V = V * 0.97; V[:, 2] -= g * dt; X = X + V * dt
    for _ in range(18):
        d = X[ib] - X[ia]; L2 = np.linalg.norm(d, axis=1) + 1e-9
        k = np.where(L2 > R0, 0.9, 0.12) * (1 - R0 / L2) / (W[ia] + W[ib])
        corr = d * k[:, None]; D = np.zeros_like(X)
        np.add.at(D, ia, corr * W[ia][:, None]); np.add.at(D, ib, -corr * W[ib][:, None])
        X = X + D / np.maximum(G, 1)[:, None] * 1.6
        for cx, cy, cz, cr in C:
            v = X - (cx, cy, cz); dd = np.linalg.norm(v, axis=1); m = dd < cr + 0.02
            X[m] += v[m] * ((cr + 0.02) / dd[m] - 1)[:, None]
        X[:, 2] = np.maximum(X[:, 2], 0.015)
    V = (X - X0) / dt; ch = X[:, 2] < 0.03; V[ch, :2] *= 0.4
    return X, V

CORDA, CORDA_E = np.array([205, 170, 112.]), np.array([74, 48, 26.])
def pintar(X, chao=True):
    s = SS; A = L * s; im = Image.new("RGBA", (A, A), (0, 0, 0, 0)); dr = ImageDraw.Draw(im)
    def pr(p): return (A / 2 + p[0] * ESC * s, A * 0.62 + (p[1] * 0.5 - p[2] * 0.87) * ESC * s)
    if chao:
        so = Image.new("RGBA", (A, A), (0, 0, 0, 0)); ds = ImageDraw.Draw(so)
        for a, b in T: ds.line([pr((X[a][0] + 0.05, X[a][1] + 0.06, 0)), pr((X[b][0] + 0.05, X[b][1] + 0.06, 0))], fill=(10, 6, 14, 120), width=3 * s)
        im.alpha_composite(so.filter(ImageFilter.GaussianBlur(1.6 * s))); dr = ImageDraw.Draw(im)
    prof = [(X[a][1] + X[b][1]) * 0.87 / 2 + (X[a][2] + X[b][2]) * 0.25 for a, b in T]
    luz = np.array([-0.45, -0.35, 0.82])
    for q in np.argsort(prof):
        a, b = T[q]; g = q >= len(E); w = (3.4 if g else 2.0) * s
        pa, pb = np.array(pr(X[a])), np.array(pr(X[b])); d = pb - pa; c = np.hypot(*d) + 1e-6; u = d / c; nn = np.array([-u[1], u[0]])
        if nn[1] > 0: nn = -nn
        v = X[b] - X[a]; v = v / (np.linalg.norm(v) + 1e-9)
        il = 0.52 + 0.55 * math.sqrt(max(0, 1 - (v @ luz) ** 2)) * (0.75 + 0.25 * min(1, max(X[a][2], 0) * 2))
        base = CORDA * min(1.12, il) * (0.86 if g else 1.0)
        cor = lambda k: tuple(int(max(0, min(255, z))) for z in base * k) + (255,)
        dr.line([tuple(pa), tuple(pb)], fill=tuple(int(z) for z in CORDA_E) + (255,), width=int(w + 1.6 * s))
        dr.line([tuple(pa), tuple(pb)], fill=cor(0.78), width=int(w))
        o = nn * w * 0.2; dr.line([tuple(pa + o), tuple(pb + o)], fill=cor(1.12), width=max(1, int(w * 0.42)))
        t = 0.0                               # a torção da corda
        while t < c:
            m = pa + u * t; dr.line([tuple(m - nn * w * 0.42 - u * w * 0.35), tuple(m + nn * w * 0.42 + u * w * 0.35)], fill=cor(0.5), width=max(1, int(0.55 * s))); t += w * 0.95
    for a in sorted(range(nm), key=lambda k: X[k][1]):   # nós
        x, y = pr(X[a]); r = 1.75 * s
        dr.ellipse([x - r - s * .6, y - r - s * .6, x + r + s * .6, y + r + s * .6], fill=(66, 42, 24, 255)); dr.ellipse([x - r, y - r, x + r, y + r], fill=(188, 150, 96, 255))
        dr.ellipse([x - r * .7, y - r * .8, x + r * .2, y - r * .05], fill=(238, 208, 152, 255))
    for k in range(0, B, 2):                            # pesos de chumbo
        x, y = pr(X[nm + k]); r = 3.0 * s
        dr.ellipse([x - r - s, y - r - s, x + r + s, y + r + s], fill=(22, 20, 26, 255)); dr.ellipse([x - r, y - r, x + r, y + r], fill=(92, 94, 106, 255))
        dr.ellipse([x - r * .7, y - r * .8, x + r * .1, y - r * .1], fill=(186, 192, 206, 255))
    return im.resize((L, L), Image.LANCZOS)

folha = Image.new("RGBA", (L * COLS, L * 4))
R = np.linalg.norm(P[:, :2], axis=1)
def aberta(f):
    """No ar: aberta como um prato, girando, a borda ondulando."""
    a = 2 * math.pi * f / 4; X = P.copy(); c, s = math.cos(a), math.sin(a)
    ang = np.arctan2(P[:, 1], P[:, 0])
    X[:, 0], X[:, 1] = P[:, 0] * c - P[:, 1] * s, P[:, 0] * s + P[:, 1] * c
    X[:, 2] = 0.35 - 0.38 * R ** 2 + 0.07 * R * np.sin(4 * ang + 2 * math.pi * f)
    X[:, 2] += X[:, 0] * 0.12
    return X
for k in range(COLS): folha.paste(pintar(aberta(k / COLS), False), (k * L, 0))
X = aberta(0.0); X[:, 2] += 0.75; V = np.zeros_like(X); V[:, 2] = -1.5
for q in range(42):
    X, V = passo(X, V, corpos(0.0))
    if q % 6 == 5: folha.paste(pintar(X), ((q // 6) * L, L))
Q = 6
for v in range(4):
    for q in range(COLS * Q):
        X, V = passo(X, V, corpos(q / (COLS * Q)))
        if v == 3 and q % Q == 0: folha.paste(pintar(X), ((q // Q) * L, 2 * L))
Y = X.copy(); ang = np.arctan2(Y[:, 1], Y[:, 0])
for k in range(COLS):        # a boca fecha e a trouxa sobe
    f = (k + 1) / COLS; r = np.linalg.norm(Y[:, :2], axis=1); e = f * f * (3 - 2 * f)
    alvo_r = np.where(R > 0.8, 0.10, 0.34 * np.sin(np.pi * np.clip(R / 0.86, 0, 1)) + 0.02)
    alvo_z = 0.12 + np.where(R > 0.8, 0.86 + (R - 0.8) * 0.6, 0.78 * R ** 1.6)
    Z = Y.copy(); rr = r * (1 - e) + alvo_r * e; t = ang + e * 0.9
    Z[:, 0], Z[:, 1], Z[:, 2] = np.cos(t) * rr, np.sin(t) * rr, Y[:, 2] * (1 - e) + alvo_z * e
    folha.paste(pintar(Z), (k * L, 3 * L))
sai = sys.argv[1] if len(sys.argv) > 1 else "godot/assets/objetos"
folha.save(os.path.join(sai, "rede_captura.webp"), quality=92, method=6)
fundo = Image.new("RGBA", folha.size, (70, 84, 58, 255)); fundo.alpha_composite(folha); fundo.convert("RGB").save(os.path.join(sys.argv[2] if len(sys.argv) > 2 else ".", "rede_prova.png"))
