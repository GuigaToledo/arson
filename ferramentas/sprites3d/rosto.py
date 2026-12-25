# Orelhas de elfo e de orc, presas e chifres (usado por aparencia_pecas.py). As orelhas são a do próprio corpo, esticada: mantém
# o desenho de dentro e cobre a original. Presas e chifres são tubos curvos com nervuras. Cada peça devolve a malha já na pose:
# (vértices, triângulos, tom, brilho).
import numpy as np
from cabelos import un, suave


def divide(v, f, vezes):
    for _ in range(vezes):
        e = np.sort(np.concatenate([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]]), 1)
        u, inv = np.unique(e, axis=0, return_inverse=True)
        a, b, c = (inv.reshape(3, -1) + len(v))
        v = np.concatenate([v, v[u].mean(1)])
        f = np.concatenate([np.stack(t, 1) for t in ((f[:, 0], a, c), (a, f[:, 1], b), (c, b, f[:, 2]), (a, b, c))])
    return v, f


def alisa(v, f, vezes, k=.5):
    e = np.concatenate([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]])
    e = np.concatenate([e, e[:, ::-1]])
    n = np.bincount(e[:, 0], minlength=len(v))[:, None]
    for _ in range(vezes):
        s = np.zeros_like(v)
        np.add.at(s, e[:, 0], v[e[:, 1]])
        v = v * (1 - k) + s / np.maximum(n, 1) * k
    return v


def na_pose(partes, M):
    v, f, tom, luz, n = [], [], [], [], 0
    for a, b, c, d in partes:
        v.append(a @ M[:3, :3].T + M[:3, 3]); f.append(b + n); tom.append(c); luz.append(d); n += len(a)
    return {"malha": (np.concatenate(v), np.concatenate(f), np.concatenate(tom), np.concatenate(luz))}


def _orelhas(cab, eixo, comp, fino, grosso, curva):
    out = []
    for s in (1, -1):
        dentro = (cab.v[:, 0] * s > .0665) & (cab.v[:, 2] > 1.640) & (cab.v[:, 2] < 1.728) & (cab.v[:, 1] > -.022) & (cab.v[:, 1] < .052)
        f = cab.f[dentro[cab.f].all(1)]
        us, inv = np.unique(f, return_inverse=True)
        v, f = divide(cab.v[us].copy(), inv.reshape(-1, 3), 2)
        v = alisa(v, f, 2, .35)
        z0, z1 = 1.668, v[:, 2].max()
        t = np.clip((v[:, 2] - z0) / (z1 - z0), 0, 1)
        solto = suave(.069, .080, v[:, 0] * s)                       # a raiz fica colada na cabeça
        e = un(np.array([s * eixo[0], eixo[1], eixo[2]]))
        c = np.array([s * .080, .014, 0])
        v[:, 1] = c[1] + (v[:, 1] - c[1]) * (1 + (fino * (1 - t ** 1.4) - 1 + (1 - fino) * 0) * t) + 0
        v[:, 0] = v[:, 0] + s * (np.abs(v[:, 0]) - .078) * grosso * solto
        q = (t ** 1.35 * solto)[:, None]
        v = v + e * q * comp + np.array([0, curva, 0]) * (q ** 2) * comp
        out.append((v, f, .92 - .22 * (1 - t) * 0 + .06 * t, np.full(len(v), 1.)))
    return out


def orelhas_elfo(cab, corpo, M, mov):
    return na_pose(_orelhas(cab, (.62, .62, .62), .098, .92, .25, .12), M)


def orelhas_orc(cab, corpo, M, mov):
    return na_pose(_orelhas(cab, (.88, .34, .20), .058, 1.15, .7, .05), M)


def tubo(C, r, lados=18, nervura=0., passos=0, tom=(.5, 1.), luz=1., chato=1.):
    K = len(C)
    tg = un(np.gradient(C, axis=0))
    n = un(np.cross(tg[0], [.2, .3, .9]))
    N = []
    for k in range(K):
        n = un(n - tg[k] * (n @ tg[k]))
        N.append(n)
    N = np.array(N)
    B = np.cross(tg, N)
    th = np.linspace(0, 2 * np.pi, lados, endpoint=False)
    t = np.linspace(0, 1, K)
    onda = np.abs(np.sin(np.pi * passos * t ** .85)) ** .7 if passos else np.ones(K)
    rr = r * (1 - nervura * (1 - onda) * (1 - t ** 2))
    v = (C[:, None] + rr[:, None, None] * (np.cos(th)[None, :, None] * N[:, None] + chato * np.sin(th)[None, :, None] * B[:, None])).reshape(-1, 3)
    i = np.arange(K - 1)[:, None] * lados + np.arange(lados)
    j = np.arange(K - 1)[:, None] * lados + (np.arange(lados) + 1) % lados
    f = np.concatenate([np.stack([i, j, j + lados], -1).reshape(-1, 3), np.stack([i, j + lados, i + lados], -1).reshape(-1, 3)])
    cor = (tom[0] + (tom[1] - tom[0]) * t) * (.55 + .45 * onda)
    return v, f, np.repeat(cor, lados), np.full(K * lados, luz)


def curva(P, K):
    """Catmull-Rom por alguns pontos"""
    P = np.array(P, float)
    P = np.concatenate([2 * P[:1] - P[1:2], P, 2 * P[-1:] - P[-2:-1]])
    out = []
    for x in np.linspace(0, len(P) - 3 - 1e-6, K):
        i = int(x); u = x - i; a, b, c, d = P[i:i + 4]
        out.append(.5 * (2 * b + (c - a) * u + (2 * a - 5 * b + 4 * c - d) * u * u + (3 * b - a - 3 * c + d) * u ** 3))
    return np.array(out)


def presas(cab, corpo, M, mov):
    out = []
    for s in (1, -1):
        q, n, _, _ = cab.perto(np.array([[s * .021, -.13, 1.617]]))
        b = q[0] - n[0] * .004
        C = curva([b, b + [s * .003, -.012, .006], b + [s * .008, -.016, .022], b + [s * .010, -.010, .040]], 26)
        t = np.linspace(0, 1, 26)
        out.append(tubo(C, .0062 * (1 - t ** 1.7) + .0004, 14, tom=(.62, 1.05), luz=2.2))
    return na_pose(out, M)


def chifres(cab, corpo, M, mov):
    out = []
    for s in (1, -1):
        q, n, _, _ = cab.perto(np.array([[s * .050, -.085, 1.800]]))
        b = q[0] - n[0] * .008
        C = curva([b, b + [s * .024, -.006, .026], b + [s * .052, .024, .054], b + [s * .062, .078, .070], b + [s * .046, .128, .096], b + [s * .030, .150, .136]], 90)
        t = np.linspace(0, 1, 90)
        out.append(tubo(C, .0165 * (1 - t ** 1.25) ** .9 + .0007, 20, .16, 17, (.30, .95), 1.8))
    return na_pose(out, M)


PECAS = {"orelhas_elfo": orelhas_elfo, "orelhas_orc": orelhas_orc, "presas": presas, "chifres": chifres}
