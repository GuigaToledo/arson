# Cabelos e barbas dos personagens, fio por fio (usado por aparencia_pecas.py). Cada estilo devolve partes; cada parte tem
# GUIAS (curvas que crescem na pele, desviam do corpo e caem com o peso) e milhares de fios juntados em mechas em volta delas.
# O que é curto fica preso à cabeça; o que é comprido cresce de novo em cada pose, com o corpo daquele quadro.
# Eixos do personagem: frente = -Y, esquerda = +X, cima = +Z, em metros. Cabeça em repouso: z 1,57 (queixo) a 1,81 (topo).
import math
import numpy as np
from mathutils.bvhtree import BVHTree


def un(a):
    return a / np.maximum(np.linalg.norm(a, axis=-1, keepdims=True), 1e-9)


def suave(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1)
    return t * t * (3 - 2 * t)


class Pele:
    """superfície onde o fio nasce e na qual ele não entra"""
    def __init__(self, v, f, folga=None):
        self.v, self.f = v, f
        self.folga = np.zeros(len(v)) if folga is None else folga
        c = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]])
        self.area = np.linalg.norm(c, axis=1) / 2
        n = np.zeros_like(v)
        for i in range(3):
            np.add.at(n, f[:, i], c)
        self.n = un(n)
        self.bvh = BVHTree.FromPolygons(v.tolist(), f.tolist())

    def perto(self, P):
        """ponto da pele mais próximo, normal lisa, distância com sinal e folga da roupa"""
        Q, N, F = np.empty_like(P), np.empty_like(P), np.empty(len(P))
        for i, p in enumerate(P):
            q, _, t, _ = self.bvh.find_nearest(p)
            a, b, c = self.f[t]
            q = np.array(q)
            w = 1 / (np.linalg.norm(self.v[[a, b, c]] - q, axis=1) + 1e-4)
            w /= w.sum()
            Q[i] = q
            N[i] = w @ self.n[[a, b, c]]
            F[i] = w @ self.folga[[a, b, c]]
        N = un(N)
        return Q, N, ((P - Q) * N).sum(1), F

    def raizes(self, n, dentro, rng):
        c = self.v[self.f].mean(1)
        ok = np.where(dentro(c, .006))[0]
        p = self.area[ok] / self.area[ok].sum()
        P, N = [], []
        while sum(map(len, P)) < n:
            t = rng.choice(ok, n * 2, p=p)
            u = rng.random((n * 2, 2))
            u[u.sum(1) > 1] = 1 - u[u.sum(1) > 1]
            w = np.c_[1 - u.sum(1), u][:, :, None]
            x, m = (self.v[self.f[t]] * w).sum(1), un((self.n[self.f[t]] * w).sum(1))
            k = dentro(x, 0)
            P.append(x[k])
            N.append(m[k])
        return np.concatenate(P)[:n], np.concatenate(N)[:n]


# ------------------------------------------------------------------ onde nasce
def azim(p):
    """0 = testa, 90 = orelha, 180 = nuca"""
    return np.degrees(np.arctan2(np.abs(p[:, 0]), -(p[:, 1] - .004)))


def linha(az):
    return np.interp(az, [0, 22, 42, 56, 70, 80, 92, 112, 126, 150, 180], [1.778, 1.782, 1.774, 1.752, 1.722, 1.694, 1.722, 1.722, 1.690, 1.664, 1.652])


def orelha(p):
    return (np.abs(p[:, 0]) > .0775) & (p[:, 2] < 1.724)


def couro(p, f=0):
    return (p[:, 2] > linha(azim(p)) - f) & ~orelha(p)


def queixo(p, f=0):
    a = azim(p)
    alto = np.interp(a, [0, 12, 20, 34, 52, 70, 84], [1.612, 1.612, 1.620, 1.626, 1.640, 1.668, 1.700])
    return (a < 84) & (p[:, 2] < alto + f) & (p[:, 2] > np.interp(a, [0, 40, 84], [1.560, 1.572, 1.600]) - f) & (np.abs(p[:, 0]) < .076) & (p[:, 1] < .012)


def bigode(p, f=0):
    return (np.abs(p[:, 0]) < .034) & (p[:, 1] < -.078) & (p[:, 2] > 1.625 - .16 * np.maximum(0, np.abs(p[:, 0]) - .018) * 5 - f) & (p[:, 2] < 1.642 + f)


# ------------------------------------------------------------------ guias
def espalha(R, N, m, rng):
    """m raízes bem distribuídas entre as sorteadas"""
    ids = [int(rng.integers(len(R)))]
    d = np.linalg.norm(R - R[ids[0]], axis=1)
    for _ in range(m - 1):
        i = int(np.argmax(d * rng.uniform(.75, 1, len(R))))
        ids.append(i)
        d = np.minimum(d, np.linalg.norm(R - R[i], axis=1))
    return R[ids], N[ids]


def cresce(pele, R, D, campo, L, K, vol, inercia=.6, peso=lambda t: 0., vento=(0, 0, 0), M=None, chao=None):
    """fio a fio, passo a passo: segue o pente (campo, no espaço da cabeça em repouso), cai com o peso e desvia da pele"""
    M = np.eye(4) if M is None else M
    Mi, rot = np.linalg.inv(M), M[:3, :3]
    P = np.empty((len(R), K, 3))
    P[:, 0] = R
    d = un(D)
    h = (np.broadcast_to(L, len(R)) / (K - 1))[:, None]
    vol = np.broadcast_to(vol, len(R))
    for k in range(1, K):
        t = k / (K - 1)
        a = P[:, k - 1]
        c = campo(a @ Mi[:3, :3].T + Mi[:3, 3], t) @ rot.T
        g = peso(t)
        d = un(d * inercia + c * (1 - inercia) + np.array([0, 0, -1.]) * g + np.asarray(vento) * t)
        p = a + d * h
        for _ in range(2):
            q, n, s, fo = pele.perto(p)
            falta = np.maximum(vol * min(1, t * 7) + fo - s, 0)[:, None]
            p = p + n * falta
            if chao is not None:
                p[:, 2] = np.maximum(p[:, 2], chao)
            p = a + un(p - a) * h
        P[:, k] = p
        d = un(d * .35 + un(p - a) * .65)
    return P


def junta_em(pele, R, T, K, vol, raio=0., rng=None):
    """cabelo puxado: cada guia desliza pela cabeça até o ponto T (onde fica amarrado)"""
    P = np.empty((len(R), K, 3))
    P[:, 0] = R
    alvo = T + (rng.normal(0, 1, R.shape) * raio if rng is not None else 0)
    for k in range(1, K):
        p = P[:, k - 1] + (alvo - P[:, k - 1]) / (K - k)
        if k < K - 1:
            _, n, s, _ = pele.perto(p)
            t = k / (K - 1)
            p = p + n * np.maximum(vol * min(1, t * 5) - s, 0)[:, None]
        P[:, k] = p
    return P


# ------------------------------------------------------------------ fios
def mechas(G, R, rng, aperta=.8, forma=.8, frizz=.0012, comp=(.78, 1.), raio=.00055, tom=(.82, 1.14), raiz=.55, onda=None, brilho=1., ponta=.35):
    """fios em volta das guias: nascem espalhados e se juntam na ponta de cada mecha"""
    n, K = len(R), G.shape[1]
    dono = np.empty(n, int)
    for i in range(0, n, 2000):
        dono[i:i + 2000] = np.argmin(((R[i:i + 2000, None] - G[None, :, 0]) ** 2).sum(2), 1)
    t = np.linspace(0, 1, K)
    g = G[dono]
    fr = rng.uniform(*comp, n)[:, None] * t[None] * (K - 1)          # comprimento próprio de cada fio
    i0 = np.minimum(fr.astype(int), K - 2)
    u = (fr - i0)[..., None]
    ii = np.arange(n)[:, None]
    P = g[ii, i0] * (1 - u) + g[ii, i0 + 1] * u
    P = P + (R - g[:, 0])[:, None] * (1 - aperta * t ** forma)[None, :, None]
    tg = un(np.gradient(P, axis=1))
    lado = un(np.cross(tg, np.array([.13, .21, .97])))
    fora = np.cross(lado, tg)
    if onda:                                                          # cachos: a mecha inteira ondula junto
        amp, voltas = onda
        f0 = rng.uniform(0, 6.283, len(G))[dono][:, None] + rng.normal(0, .35, (n, 1))
        vv = voltas * rng.uniform(.85, 1.15, len(G))[dono][:, None]
        A = (amp * suave(.05, .4, t))[None]
        P = P + lado * (A * np.sin(6.283 * vv * t + f0))[..., None] + fora * (A * .7 * np.cos(6.283 * vv * t + f0))[..., None]
    fa, fb = rng.uniform(0, 6.283, (2, n, 1))
    va, vb = rng.uniform(.6, 2.2, (2, n, 1))
    s = frizz * (.15 + t)[None] * rng.lognormal(0, .5, (n, 1))
    P = P + lado * (s * (np.sin(6.283 * va * t + fa) - np.sin(fa)))[..., None] + fora * (s * (np.sin(6.283 * vb * t + fb) - np.sin(fb)))[..., None]
    cor = rng.uniform(*tom, len(G))[dono] * rng.uniform(.85, 1.15, n)
    cor = cor[:, None] * (raiz + (1 - raiz) * suave(0, .35, t) + .12 * t)[None]
    return {"P": P, "raio": np.broadcast_to((raio * (1 - (1 - ponta) * t ** 2.5))[None], (n, K)).copy(), "tom": cor, "luz": np.full((n, K), brilho)}


def soma(*l):
    """junta blocos de fios (listas, porque cada bloco tem o seu número de pontos)"""
    return [x for y in l for x in (y if isinstance(y, list) else [y])]


def raspado(pele, dentro, n, rng, L=.0035, raio=.0006):
    R, N = pele.raizes(n, dentro, rng)
    d = un(N * .5 + np.array([0, .45, -.75]))
    t = np.linspace(0, 1, 3)[None, :, None]
    P = R[:, None] + d[:, None] * t * L * rng.uniform(.6, 1.3, (n, 1, 1)) + N[:, None] * .0006
    return {"P": P, "raio": np.full((n, 3), raio), "tom": rng.uniform(.6, 1., (n, 1)) * np.ones((1, 3)), "luz": np.full((n, 3), .35)}


def argola(c, eixo, r, alt, metal, rng, n=26):
    """aro de couro ou de metal feito de voltas lado a lado"""
    e = un(np.asarray(eixo, float))
    a = un(np.cross(e, [.3, .5, .8]))
    b = np.cross(e, a)
    th = np.linspace(0, 6.6, 26)
    h = np.linspace(-.5, .5, n)
    P = c + e * (h[:, None, None] * alt) + (r * (1 + .10 * np.cos(h * 3.1)))[:, None, None] * (np.cos(th)[None, :, None] * a + np.sin(th)[None, :, None] * b)
    return {"P": P, "raio": np.full((n, 26), alt / n * .8), "tom": np.full((n, 26), .02 if metal else .30), "luz": np.full((n, 26), 3.2 if metal else .5)}


def tranca(caminho, r, rng, onda=.027, fios=46, tom=(.8, 1.15), afina=None):
    """três feixes de fios trançados ao longo do caminho (K,3)"""
    K0 = len(caminho)
    comp = np.r_[0, np.cumsum(np.linalg.norm(np.diff(caminho, axis=0), axis=1))]
    K = max(24, int(comp[-1] / .0026))
    s = np.linspace(0, comp[-1], K)
    C = np.stack([np.interp(s, comp, caminho[:, i]) for i in range(3)], 1)
    for _ in range(3):
        C[1:-1] = (C[:-2] + 2 * C[1:-1] + C[2:]) / 4
    tg = un(np.gradient(C, axis=0))
    cent = np.array([0, .01, 1.70])
    fora = C - cent
    fora[:, 2] *= .4
    fora = un(fora - tg * (fora * tg).sum(1, keepdims=True))
    lado = np.cross(tg, fora)
    af = np.ones(K) if afina is None else np.interp(np.linspace(0, 1, K), *afina)
    out = []
    for j in range(3):
        f = 6.283 * (s / onda + j / 3)
        eixo = C + lado * (r * .78 * np.sin(f) * af)[:, None] + fora * (r * .42 * np.sin(2 * f) * af)[:, None]
        o = rng.normal(0, 1, (fios, 2))
        o = o / np.maximum(1, np.linalg.norm(o, axis=1, keepdims=True)) * r * .56
        gira = np.linspace(0, 4, K)[None]
        x = o[:, :1] * np.cos(gira) - o[:, 1:] * np.sin(gira)
        y = o[:, :1] * np.sin(gira) + o[:, 1:] * np.cos(gira)
        P = eixo[None] + (lado[None] * (x * af)[..., None] + fora[None] * (y * af)[..., None])
        cor = rng.uniform(*tom) * rng.uniform(.85, 1.15, (fios, 1)) * (.62 + .5 * np.clip(np.sin(2 * f), -.4, 1))[None]
        out.append({"P": P, "raio": np.full((fios, K), .00062), "tom": cor, "luz": np.ones((fios, K))})
    return out


# ------------------------------------------------------------------ estilos. Cada um: f(cab, corpo, M, mov) -> {"topo": fios, "tras": fios}
# cab = pele da cabeça em repouso; corpo = pele do corpo na pose; M = repouso -> pose; mov = (vento, balanço)
def leva(blocos, M):
    for b in blocos:
        b["P"] = b["P"] @ M[:3, :3].T + M[:3, 3]
    return blocos


def reparte(blocos, M):
    """o que cai por trás da nuca vai para a folha de costas; o resto fica na de cima"""
    Mi = np.linalg.inv(M)
    topo, tras = [], []
    for b in blocos:
        q = b["P"] @ Mi[:3, :3].T + Mi[:3, 3]
        fundo = (q[..., 2] < 1.665) & (q[..., 1] > -.012)
        corte = np.where(fundo.any(1), fundo.argmax(1), q.shape[1])
        K = q.shape[1]
        for c in np.unique(corte):
            i = corte == c
            if c >= 2:
                topo.append({k: v[i, :min(K, c + 1)] for k, v in b.items()})
            if c < K - 1:
                tras.append({k: v[i, max(0, c - 1):] for k, v in b.items()})
    return {"topo": topo, "tras": tras}


def curto(cab, corpo, M, mov):
    rng = np.random.default_rng(11)
    R, N = cab.raizes(8500, couro, rng)
    g, n = espalha(R, N, 190, rng)
    alto = suave(1.745, 1.785, g[:, 2])
    frente = suave(-.02, -.085, g[:, 1]) * alto
    W = np.array([-.012, .062, 1.80])

    def campo(p, t):
        v = un((p - W) * [1.1, 1, .8])
        a = suave(1.735, 1.785, p[:, 2])[:, None]
        cima = v * .6 + np.array([.50, -.42, .10])
        baixo = np.stack([np.sign(p[:, 0]) * .05, np.full(len(p), .30), np.full(len(p), -1.)], 1)
        return un(cima * a + baixo * (1 - a))
    D = n * (.35 + .75 * alto + .55 * frente)[:, None] + campo(g, 0) * .8 + rng.normal(0, .22, g.shape)
    L = .021 + .034 * alto + .014 * frente + rng.uniform(-.006, .008, len(g))
    L = L * np.where(g[:, 2] < 1.70, .72, 1)
    G = cresce(cab, g, D, campo, L, 12, .003 + .012 * rng.random(len(g)) * (.3 + alto), .74, lambda t: .10 * t)
    return {"topo": leva([mechas(G, R, rng, .86, .75, .0016, (.72, 1.), tom=(.72, 1.2), raiz=.42)], M)}


def _solto(cab, corpo, M, mov, sem, nf, ng, L, vol, onda, parte, volta, tom):
    rng = np.random.default_rng(sem)
    R, N = cab.raizes(nf, couro, rng)
    g, n = espalha(R, N, ng, rng)
    lado = np.where(g[:, 0] >= parte, 1., -1.)
    frontal = (azim(g) < 74) & (rng.random(len(g)) < .42)

    def campo(p, t):
        fora = np.stack([lado * .9, np.full(len(p), .30), np.full(len(p), -.25)], 1)
        alto = suave(1.70, 1.785, p[:, 2])[:, None]
        tras = np.stack([lado * -.05, np.where(frontal, -.16, .62), np.full(len(p), -1.)], 1)
        testa = (suave(-.03, -.08, p[:, 1]) * suave(1.66, 1.70, p[:, 2]))[:, None]
        return un(fora * alto + tras * (1 - alto) + np.stack([lado * .5, np.full(len(p), .9), np.zeros(len(p))], 1) * testa * 1.2)
    D = n * .75 + campo(g, 0) + rng.normal(0, .12, g.shape)
    V = vol[0] + vol[1] * rng.random(len(g))
    LL = L * rng.uniform(.86, 1.05, len(g)) * np.where(g[:, 2] > 1.76, 1.06, .92)
    m = lambda x: x @ M[:3, :3].T
    G = cresce(corpo, m(g) + M[:3, 3], m(D), campo, LL, 30, V, .60, lambda t: .10 + 1.3 * suave(.18, .5, t), mov, M, .012)
    Rp = m(R) + M[:3, 3]
    return reparte([mechas(G, Rp, rng, volta, .7, .0022, (.80, 1.), tom=tom, raiz=.45, onda=onda)], M)


def longo(cab, corpo, M, mov):
    return _solto(cab, corpo, M, mov, 21, 9000, 170, .44, (.003, .016), (.0025, 1.6), .012, .72, (.76, 1.18))


def ondulado(cab, corpo, M, mov):
    return _solto(cab, corpo, M, mov, 31, 9500, 150, .30, (.006, .026), (.0085, 3.2), -.022, .80, (.68, 1.22))


def _puxado(cab, T, rng, n, m, vol):
    R, N = cab.raizes(n, couro, rng)
    g, _ = espalha(R, N, m, rng)
    G = junta_em(cab, g, T, 14, vol + .004 * rng.random(m), .0035, rng)
    return mechas(G, R, rng, .93, .55, .0007, (1., 1.), tom=(.74, 1.18), raiz=.62)


def rabo(cab, corpo, M, mov):
    rng = np.random.default_rng(41)
    T = np.array([0., .116, 1.772])
    casco = _puxado(cab, T, rng, 7000, 120, .0035)
    e = un(np.array([0, .86, .50]))
    fr = np.array([-.066, -.088, 1.786])
    fr2 = np.array([.062, -.086, 1.785])
    # duas mechas finas que escapam na testa
    q, nq, _, _ = cab.perto(np.array([fr, fr2]))
    solta = cresce(cab, q, nq + [[-.3, -.5, .3], [.3, -.5, .3]], lambda p, t: un(np.stack([np.sign(p[:, 0]) * .25, np.full(len(p), -.15), np.full(len(p), -1.)], 1)), np.array([.085, .07]), 14, .004, .7, lambda t: .25)
    rs = np.repeat(q, 45, 0) + rng.normal(0, .0028, (90, 3))
    topo = leva([casco, mechas(solta, rs, rng, .8, .6, .0012), argola(T + e * .010, e, .0135, .014, False, rng)], M)
    m = 30
    o = rng.normal(0, 1, (m, 3))
    o = un(o - e * (o @ e)[:, None]) * (np.sqrt(rng.random(m)) * .011)[:, None]
    m3 = lambda x: x @ M[:3, :3].T
    G = cresce(corpo, m3(T + e * .012 + o) + M[:3, 3], m3(e * 1. + o * 38), lambda p, t: np.tile(un(np.array([0, .55, -.8])), (len(p), 1)), .37 * rng.uniform(.86, 1.05, m), 28, .010 + .012 * rng.random(m), .80,
               lambda t: .05 + .85 * suave(.05, .5, t), mov, M, .012)
    n = 2600
    oo = rng.normal(0, 1, (n, 3))
    oo = un(oo - e * (oo @ e)[:, None]) * (np.sqrt(rng.random(n)) * .0125)[:, None]
    cauda = mechas(G, m3(T + e * .012 + oo) + M[:3, 3], rng, .55, 1.2, .0030, (.78, 1.), tom=(.74, 1.2), raiz=.7, onda=(.004, 1.8))
    return {"topo": topo, "tras": [cauda]}


def coque(cab, corpo, M, mov):
    rng = np.random.default_rng(51)
    T = np.array([0., .070, 1.812])
    e = un(np.array([0, .62, .80]))
    casco = _puxado(cab, T, rng, 7000, 120, .0035)
    a = np.array([1., 0, 0])
    b = np.cross(e, a)
    n, K = 1500, 46
    f0, r0 = rng.uniform(0, 6.283, n), np.sqrt(rng.random(n))
    th = np.linspace(0, 1, K)[None] * rng.uniform(4.5, 7.5, (n, 1)) + rng.integers(0, 3, (n, 1)) * 2.094
    gomo = (rng.integers(0, 4, n) * 1.571)[:, None]
    fi = gomo + th * .62 + (rng.normal(0, .34, n))[:, None]
    R1, R2 = .0165, .0170 * (.72 + .28 * r0)[:, None]
    q = (R1 + R2 * np.cos(fi))[..., None] * (np.cos(th)[..., None] * a + np.sin(th)[..., None] * b) + (R2 * np.sin(fi))[..., None] * e * .92
    P = T + e * .021 + q
    cor = (.60 + .55 * np.clip(np.cos(4 * (fi - th * .62)), -.3, 1)) * rng.uniform(.85, 1.15, (n, 1))
    bola = {"P": P, "raio": np.full((n, K), .0007), "tom": cor, "luz": np.ones((n, K))}
    m = 9                                                             # pontas que escapam do coque
    g = T + e * .034 + rng.normal(0, .008, (m, 3))
    G = cresce(cab, g, rng.normal(0, 1, (m, 3)) + e * .9, lambda p, t: np.tile([0, .3, -.4], (len(p), 1)), .034, 8, .004, .85)
    return {"topo": leva([casco, bola, argola(T + e * .004, e, .0185, .009, False, rng), mechas(G, np.repeat(g, 22, 0) + rng.normal(0, .0016, (m * 22, 3)), rng, .7)], M)}


def moicano(cab, corpo, M, mov):
    rng = np.random.default_rng(61)

    def faixa(p, f=0):
        return couro(p, f) & (np.abs(p[:, 0]) < .0205 + f)
    R, N = cab.raizes(4600, faixa, rng)
    g, n = espalha(R, N, 74, rng)
    a = azim(g)
    a = np.where(g[:, 1] < 0, 90 - (90 - a) * 1, a)
    s = suave(-.10, .10, g[:, 1])
    L = np.interp(g[:, 1], [-.10, -.05, 0, .05, .09, .11], [.070, .092, .100, .092, .074, .052]) * np.where(g[:, 2] < 1.72, .62, 1) * rng.uniform(.86, 1.10, len(g))
    D = n + np.stack([-g[:, 0] * 14, .10 + .30 * s, .30 - .1 * s], 1) + rng.normal(0, .07, g.shape)
    G = cresce(cab, g, D, lambda p, t: np.tile(un(np.array([0, .60, .35])), (len(p), 1)), L, 12, 0., .93)
    G[:, :, 0] *= np.linspace(1, .45, 12)[None]
    crista = mechas(G, R, rng, .90, .9, .0011, (.80, 1.), tom=(.70, 1.22), raiz=.40)
    lados = raspado(cab, lambda p, f=0: couro(p, f) & ~faixa(p, -.001), 7000, rng, .0028)
    return {"topo": leva([crista, lados], M)}


def trancas(cab, corpo, M, mov):
    rng = np.random.default_rng(71)
    topo, soltas = [raspado(cab, couro, 3000, rng, .0025)], []
    m3 = lambda x: x @ M[:3, :3].T
    for i, x0 in enumerate((-.066, -.040, -.0135, .0135, .040, .066)):
        k = 30
        an = np.linspace(math.radians(47 - 26 * abs(x0) / .066), math.radians(196 - 14 * abs(x0) / .066), k)
        ab = x0 * (1.0 + .18 * np.sin(np.linspace(0, math.pi, k)))
        P = np.stack([ab, -.13 * np.cos(an), 1.700 + .13 * np.sin(an)], 1)
        q, n, _, _ = cab.perto(P)
        cam = q + n * .0048
        topo += tranca(cam, .0078, rng, fios=40)
        # a ponta solta desce da nuca até as costas; as de fora caem na frente do ombro
        fora = abs(x0) > .06
        s = np.sign(x0)
        ini, d = cam[-1:], un(cam[-1:] - cam[-3:-2])
        G = cresce(corpo, m3(ini) + M[:3, 3], m3(d + [[s * .25, .0, 0]]), lambda p, t: np.tile(un(np.array([s * (.35 if fora else x0 * 4), -.28 if fora else .12, -1.])), (len(p), 1)), .25 if fora else .27 - .03 * (i % 2), 26, .007, .62,
                   lambda t: .25 + .9 * suave(.05, .35, t), mov, M, .012)[0]
        soltas += tranca(G, .0074, rng, fios=40, afina=([0, .8, 1], [1, .85, .7]))
        e = un(G[-1] - G[-3])
        soltas.append(argola(G[-1], e, .0066, .016, True, rng, 14))
        tufo = G[-1] + e * np.linspace(0, .035, 8)[:, None]
        soltas.append(mechas(tufo[None], G[-1] + rng.normal(0, .003, (60, 3)), rng, .2, 1, .002))
    r = reparte(soltas, M)
    return {"topo": leva(topo, M) + r["topo"], "tras": r["tras"]}


def _bigode(cab, rng, L, n=1300):
    R, N = cab.raizes(n, bigode, rng)
    g, k = espalha(R, N, 34, rng)
    f = lambda p, t: un(np.stack([np.sign(p[:, 0]) * (.75 - .3 * t), np.full(len(p), -.12), np.full(len(p), -.55 - .5 * t)], 1))
    return mechas(cresce(cab, g, k * .45 + f(g, 0), f, L * (.7 + .9 * np.abs(g[:, 0]) / .03), 9, .0025, .6), R, rng, .72, .8, .0008, tom=(.75, 1.15), raiz=.6)


def curta(cab, corpo, M, mov):
    rng = np.random.default_rng(81)
    R, N = cab.raizes(6500, queixo, rng)
    g, n = espalha(R, N, 150, rng)
    f = lambda p, t: np.tile(un(np.array([0, -.12, -1.])), (len(p), 1))
    borda = suave(0, .012, np.interp(azim(g), [0, 12, 20, 34, 52, 70, 84], [1.612, 1.612, 1.620, 1.626, 1.640, 1.668, 1.700]) - g[:, 2])
    G = cresce(cab, g, n * .7 + f(g, 0) * .7, f, .006 + .008 * borda, 6, .002, .7)
    return {"topo": leva([mechas(G, R, rng, .55, 1, .0007, tom=(.75, 1.15), raiz=.6), _bigode(cab, rng, .011)], M)}


def _barba(cab, corpo, M, mov, sem, L, ng, solta):
    rng = np.random.default_rng(sem)
    R, N = cab.raizes(6500, queixo, rng)
    g, n = espalha(R, N, ng, rng)
    c = suave(70, 8, azim(g))                                        # o queixo leva o comprimento todo
    m3 = (lambda x: x @ M[:3, :3].T) if solta else (lambda x: x)
    o = M[:3, 3] if solta else 0

    def f(p, t):
        return un(np.stack([-p[:, 0] * (2 + 9 * t), np.full(len(p), -.38 + .3 * t), np.full(len(p), -1.)], 1))
    D = n * .8 + f(g, 0) * .8 + rng.normal(0, .1, g.shape)
    LL = (.016 + (L - .016) * c ** 1.3) * rng.uniform(.86, 1.06, len(g))
    G = cresce(corpo if solta else cab, m3(g) + o, m3(D), f, LL, 22 if solta else 12, .004 + .010 * rng.random(len(g)), .66, (lambda t: .10 + .7 * suave(.1, .6, t)) if solta else (lambda t: .05), mov if solta else (0, 0, 0), M if solta else None, .012 if solta else None)
    b = mechas(G, m3(R) + o, rng, .80, .8, .0018, (.78, 1.), tom=(.70, 1.2), raiz=.5, onda=(.0026, 2.2) if solta else (.0012, 1.2))
    return {"topo": ([b] if solta else leva([b], M)) + leva([_bigode(cab, rng, .024 if solta else .018)], M)}


def cheia(cab, corpo, M, mov):
    return _barba(cab, corpo, M, mov, 91, .046, 130, False)


def longa(cab, corpo, M, mov):
    return _barba(cab, corpo, M, mov, 95, .185, 130, True)


CABELOS = {"curto": curto, "longo": longo, "rabo": rabo, "moicano": moicano, "trancas": trancas, "ondulado": ondulado, "coque": coque}
BARBAS = {"curta": curta, "cheia": cheia, "longa": longa}
SOLTOS = {"longo", "rabo", "trancas", "ondulado", "longa"}           # mudam de forma a cada pose
