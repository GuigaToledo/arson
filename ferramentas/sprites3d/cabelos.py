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
def mechas(G, R, rng, aperta=.8, forma=.8, frizz=.0012, comp=(.78, 1.), raio=.00055, tom=(.82, 1.14), raiz=.55, onda=None, brilho=1., ponta=.35, fase=6.283):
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
        # fase < volta inteira: as mechas vizinhas ondulam juntas, como no cabelo de verdade
        f0 = (rng.uniform(0, fase, len(G)) + (0 if fase > 6 else 14 * G[:, 0, 0] + 9 * G[:, 0, 1]))[dono][:, None] + rng.normal(0, .22, (n, 1))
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


CRANIO, RAIOS, REDEMOINHO = np.array([0, .008, 1.700]), np.array([.078, .100, .112]), np.array([.006, .058, 1.80])


def rente(p, v):
    """a direção v deitada na curva da cabeça (perto dela); longe da cabeça vale a própria v"""
    x = (p - CRANIO) / RAIOS
    n = un(x / RAIOS)
    d = np.linalg.norm(x, axis=1)
    k = (suave(1.45, 1.10, d) * suave(1.635, 1.690, p[:, 2]))[:, None]
    return un(v - n * (v * n).sum(1, keepdims=True) * k), k


def penteado(lado, frontal, abre=.55, cai=.12):
    """risca suave: na frente o fio vai para o lado e para trás; do redemoinho para trás ele escorre em leque e cai"""
    def campo(p, t):
        fr = suave(.045, -.045, p[:, 1])[:, None]
        q = p - REDEMOINHO
        risca = np.stack([lado * (.95 if t < .5 else .5), np.where(frontal, .10, .62), np.full(len(p), -.55)], 1)
        leque = un(q * [1.15, 1, .9]) * .8 + [0, .10, -.75]
        v, k = rente(p, un(risca) * fr + un(leque) * (1 - fr))
        solto = np.stack([np.where(frontal, lado * .05, -p[:, 0] * abre * 11 * suave(1.70, 1.62, p[:, 2])), np.where(frontal, -.02, cai + .35 * suave(.03, .07, np.abs(p[:, 0]))), np.full(len(p), -1.)], 1)
        testa = (suave(-.045, -.085, p[:, 1]) * suave(1.62, 1.66, p[:, 2]) * suave(.070, .045, np.abs(p[:, 0])))[:, None]
        return un(v * k + un(solto) * (1 - k) + np.stack([lado * .9, np.full(len(p), .35), np.zeros(len(p))], 1) * testa)
    return campo


def _solto(cab, corpo, M, mov, sem, nf, ng, L, vol, onda, parte, volta, tom, dentro=couro, K=34, frizz=.0016, fase=.9, moldura=.34, campo=None, camadas=.20, raio=.00050, peso=1.):
    rng = np.random.default_rng(sem)
    R, N = cab.raizes(nf, dentro, rng)
    g, n = espalha(R, N, ng, rng)
    risca = parte + .010 * np.sin(g[:, 1] * 60)
    lado = np.where(g[:, 0] + rng.normal(0, .004, len(g)) >= risca, 1., -1.)
    frontal = (azim(g) < 70) & (rng.random(len(g)) < moldura)
    campo = campo(lado, frontal) if campo else penteado(lado, frontal)
    D = n * .42 + campo(g, 0) + rng.normal(0, .07, g.shape)
    V = vol[0] + vol[1] * rng.random(len(g)) ** 1.6 * (.5 + .5 * suave(1.66, 1.76, g[:, 2]))
    # em camadas: o de cima mais comprido por fora, as pontas laterais mais curtas; o corte termina num arco, não numa linha reta
    LL = L * (1 - camadas * rng.random(len(g))) * (1 - .24 * np.abs(g[:, 0]) / .08) * np.where(g[:, 2] > 1.75, 1.10, .90) * np.where(frontal, .80, 1)
    m = lambda x: x @ M[:3, :3].T
    G = cresce(corpo, m(g) + M[:3, 3], m(D), campo, LL, K, V, .52, lambda t: peso * (.03 + 1.1 * suave(.22, .55, t)), mov, M, .012)
    Rp = m(R) + M[:3, 3]
    return reparte([mechas(G, Rp, rng, volta, .8, frizz, (.74, 1.), tom=tom, raiz=.42, onda=onda, raio=raio, fase=fase)], M)


def longo(cab, corpo, M, mov):
    return _solto(cab, corpo, M, mov, 21, 14000, 420, .43, (.0025, .013), (.0030, 1.3), .010, .60, (.80, 1.16))


def ondulado(cab, corpo, M, mov):
    return _solto(cab, corpo, M, mov, 31, 14000, 300, .33, (.004, .020), (.0075, 3.0), -.018, .72, (.76, 1.20), K=44, fase=.5)


def cacheado(cab, corpo, M, mov):
    """cachos em mola, um por mecha, até o ombro"""
    return _solto(cab, corpo, M, mov, 33, 15000, 330, .27, (.005, .034), (.0088, 6.5), -.012, .90, (.68, 1.24), K=72, frizz=.0014, fase=6.283, moldura=.45, camadas=.38, peso=.7)


def crespo(cab, corpo, M, mov):
    """black: fios que saem para todo lado e se enrolam, aparados em volta redonda"""
    rng = np.random.default_rng(35)
    R, N = cab.raizes(17000, couro, rng)
    g, n = espalha(R, N, 900, rng)
    c, r = np.array([0, .020, 1.722]), np.array([.142, .148, .146])
    d = un(un(g - c) * [1, 1, .95] + n * .25 + rng.normal(0, .10, g.shape))
    a, b = ((d / r) ** 2).sum(1), ((g - c) / r * d / r).sum(1)
    L = (-b + np.sqrt(np.maximum(b * b - a * ((((g - c) / r) ** 2).sum(1) - 1), 0))) / a
    L = np.clip(L, .012, .11) * rng.uniform(.90, 1.02, len(g)) * suave(-.006, .030, g[:, 2] - linha(azim(g)) + .012)
    L = np.maximum(L, .012)
    G = cresce(cab, g, d, lambda p, t: un(p - c), L, 34, .002, .85)
    return {"topo": leva([mechas(G, R, rng, .72, .6, .0030, (.80, 1.), tom=(.66, 1.22), raiz=.34, onda=(.0052, 4.5), raio=.00050, fase=6.283)], M)}


def chanel(cab, corpo, M, mov):
    """na altura do queixo, com franja reta e as pontas viradas para dentro"""
    def campo_(lado, frontal):
        base = penteado(lado, np.zeros(len(lado), bool))

        def campo(p, t):
            v = base(p, t)
            dentro = suave(1.660, 1.610, p[:, 2])[:, None]
            return un(v + un(np.stack([-p[:, 0] * 9, -(p[:, 1] - .01) * 7, np.full(len(p), -.7)], 1)) * dentro * 1.1)
        return campo
    corte = lambda p, f=0: couro(p, f) & ~((azim(p) < 40) & (p[:, 2] < 1.800))
    r = _solto(cab, corpo, M, mov, 37, 12500, 380, .235, (.004, .015), (.0012, 1.), .0, .45, (.84, 1.14), dentro=corte, campo=campo_, camadas=.07, frizz=.0008)
    rng = np.random.default_rng(38)
    R, N = cab.raizes(2600, lambda p, f=0: couro(p, f) & (azim(p) < 46) & (p[:, 2] < 1.806), rng)
    g, n = espalha(R, N, 90, rng)
    f = lambda p, t: rente(p, np.stack([p[:, 0] * 2.2, np.full(len(p), -.75), np.full(len(p), -.70)], 1))[0]
    L = .048 + np.maximum(0, g[:, 2] - 1.775) * 1.25 + .012 * np.abs(g[:, 0]) / .05
    franja = mechas(cresce(cab, g, n * .4 + f(g, 0), f, L * rng.uniform(.93, 1.03, len(g)), 14, .004 + .006 * rng.random(len(g)), .55, lambda t: .25 * t), R, rng, .5, .8, .0007, (.90, 1.), tom=(.84, 1.14), raiz=.5, raio=.0005)
    return {"topo": r["topo"] + leva([franja], M), "tras": r["tras"]}


def meio_preso(cab, corpo, M, mov):
    """a parte de cima presa atrás, o resto solto nas costas"""
    alto = lambda p, f=0: couro(p, f) & (p[:, 2] > 1.742 - .10 * np.clip(p[:, 1], -.1, .1) - f)
    baixo = lambda p, f=0: couro(p, f) & ~alto(p, -f)
    r = _solto(cab, corpo, M, mov, 43, 9000, 270, .40, (.003, .012), (.0035, 1.6), .0, .60, (.80, 1.16), dentro=baixo, moldura=.22)
    rng = np.random.default_rng(44)
    T, e = np.array([0., .114, 1.768]), un(np.array([0, .9, .15]))
    R, N = cab.raizes(5600, alto, rng)
    g, _ = espalha(R, N, 120, rng)
    casco = mechas(junta_em(cab, g, T, 14, .0035 + .005 * rng.random(120), .0032, rng), R, rng, .93, .55, .0008, (1., 1.), tom=(.78, 1.16), raiz=.62)
    m3 = lambda x: x @ M[:3, :3].T
    o = rng.normal(0, 1, (26, 3))
    o = un(o - e * (o @ e)[:, None]) * (np.sqrt(rng.random(26)) * .010)[:, None]
    G = cresce(corpo, m3(T + e * .012 + o) + M[:3, 3], m3(e + o * 34), lambda p, t: np.tile(un(np.array([0, .35, -.9])), (len(p), 1)), .33 * rng.uniform(.82, 1.05, 26), 28, .016 + .010 * rng.random(26), .72, lambda t: .10 + .9 * suave(.03, .4, t), mov, M, .012)
    oo = rng.normal(0, 1, (1900, 3))
    oo = un(oo - e * (oo @ e)[:, None]) * (np.sqrt(rng.random(1900)) * .0115)[:, None]
    cauda = mechas(G, m3(T + e * .012 + oo) + M[:3, 3], rng, .55, 1.1, .0024, (.74, 1.), tom=(.80, 1.18), raiz=.7, onda=(.0045, 1.7))
    return {"topo": r["topo"] + leva([casco, argola(T + e * .010, e, .0125, .013, True, rng)], M), "tras": r["tras"] + [cauda]}


def undercut(cab, corpo, M, mov):
    """lados raspados e o topo comprido jogado para um lado"""
    rng = np.random.default_rng(63)
    topo = lambda p, f=0: couro(p, f) & (p[:, 2] > 1.752 + .10 * np.maximum(0, p[:, 1] - .03) - f) & (p[:, 0] > -.052 - f)
    R, N = cab.raizes(7500, topo, rng)
    g, n = espalha(R, N, 210, rng)

    def f(p, t):
        v, k = rente(p, np.stack([np.full(len(p), .95), .10 + 3.2 * (p[:, 1] + .02), np.full(len(p), -.25)], 1))
        return un(v * k + np.array([.10, -.05, -1.]) * (1 - k) + [0, 0, .75 * (1 - t) ** 2])
    L = (.082 + .52 * np.maximum(0, .052 - g[:, 0]) * .9) * rng.uniform(.80, 1.06, len(g))
    G = cresce(cab, g, n * .95 + f(g, 0) + rng.normal(0, .10, g.shape), f, L, 20, .006 + .016 * rng.random(len(g)) * suave(-.055, .0, g[:, 0]), .70, lambda t: .22 * t)
    lados = raspado(cab, lambda p, f=0: couro(p, f) & ~topo(p, -.002), 8000, rng, .0034)
    return {"topo": leva([mechas(G, R, rng, .70, .8, .0014, (.76, 1.), tom=(.76, 1.2), raiz=.42, raio=.0005, onda=(.0022, 1.1), fase=.5), lados], M)}


def espetado(cab, corpo, M, mov):
    """pontas rebeldes para cima e para trás"""
    rng = np.random.default_rng(65)
    R, N = cab.raizes(10500, couro, rng)
    g, n = espalha(R, N, 120, rng)
    alto = suave(1.70, 1.785, g[:, 2])
    fr = suave(.0, -.08, g[:, 1])
    d = n * (.55 + .55 * alto)[:, None] + np.stack([g[:, 0] * 2, .55 - .55 * fr, .05 + .75 * alto], 1) + rng.normal(0, .20, g.shape)
    L = (.036 + .046 * alto) * rng.uniform(.78, 1.22, len(g))
    G = cresce(cab, g, d, lambda p, t: np.tile(un(np.array([0, .45, -.15])), (len(p), 1)), L, 12, .003, .92)
    return {"topo": leva([mechas(G, R, rng, .95, .85, .0007, (.80, 1.), tom=(.72, 1.22), raiz=.40, ponta=.15)], M)}


def tranca_unica(cab, corpo, M, mov):
    """puxado para a nuca e uma trança grossa até o meio das costas"""
    rng = np.random.default_rng(73)
    T = np.array([0., .106, 1.690])
    casco = _puxado(cab, T, rng, 9000, 170, .0035)
    m3 = lambda x: x @ M[:3, :3].T
    e = un(np.array([0, .70, -.55]))
    G = cresce(corpo, m3(T[None]) + M[:3, 3], m3(e[None]), lambda p, t: np.tile(un(np.array([0, .10, -1.])), (len(p), 1)), .43, 34, .017, .62, lambda t: .3 + .9 * suave(.05, .3, t), mov, M, .012)[0]
    ponta = un(G[-1] - G[-3])
    tufo = G[-1] + ponta * np.linspace(0, .055, 8)[:, None]
    solta = tranca(G, .0225, rng, onda=.062, fios=260, afina=([0, .15, .75, 1], [.85, 1, .85, .55]))
    for b in solta:
        b["raio"] = b["raio"] * .95
    return {"topo": leva([casco, argola(T + e * .004, e, .0150, .013, False, rng)], M), "tras": solta + [argola(G[-1], ponta, .0105, .014, True, rng, 16), mechas(tufo[None], G[-1] + rng.normal(0, .0050, (260, 3)), rng, .35, 1, .003)]}


def dreads(cab, corpo, M, mov):
    """cordões de cabelo da raiz às pontas, alguns com anel de metal"""
    rng = np.random.default_rng(75)
    R, N = cab.raizes(5000, couro, rng)
    g, n = espalha(R, N, 96, rng)
    lado = np.where(g[:, 0] >= 0, 1., -1.)
    frontal = (azim(g) < 66) & (rng.random(len(g)) < .25)
    campo = penteado(lado, frontal)
    m3 = lambda x: x @ M[:3, :3].T
    G = cresce(corpo, m3(g) + M[:3, 3], m3(n * .8 + campo(g, 0)), campo, .33 * rng.uniform(.72, 1.05, len(g)), 40, .006 + .020 * rng.random(len(g)), .60, lambda t: .05 + 1.1 * suave(.2, .5, t), mov, M, .012)
    B = [raspado(cab, couro, 3000, rng, .0025)]
    leva(B, M)
    for i in range(len(G)):
        s = np.linspace(0, 1, 90)
        C = np.stack([np.interp(s, np.linspace(0, 1, 40), G[i, :, a]) for a in range(3)], 1)
        tg = un(np.gradient(C, axis=0))
        a = un(np.cross(tg, [.13, .21, .97]))
        b = np.cross(a, tg)
        k, r = 40, .0046 * rng.uniform(.8, 1.15) * (1 + .13 * np.sin(s * rng.uniform(50, 80) + i)) * np.interp(s, [0, .06, .93, 1], [.7, 1, .95, .45])
        f = rng.uniform(0, 6.283, (k, 1)) + s[None] * rng.uniform(9, 26, (k, 1)) * rng.choice([-1, 1], (k, 1))
        q = r[None] * rng.uniform(.80, 1.06, (k, 1))
        P = C[None] + a[None] * (np.cos(f) * q)[..., None] + b[None] * (np.sin(f) * q)[..., None]
        B.append({"P": P, "raio": np.full((k, 90), .00080), "tom": rng.uniform(.66, 1.12) * rng.uniform(.8, 1.2, (k, 1)) * np.ones((1, 90)), "luz": np.full((k, 90), .55)})
        if rng.random() < .16:
            B.append(argola(C[62], tg[62], .0062, .010, True, rng, 12))
    return reparte(B, M)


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


CABELOS = {"curto": curto, "longo": longo, "rabo": rabo, "moicano": moicano, "trancas": trancas, "ondulado": ondulado, "coque": coque,
           "cacheado": cacheado, "crespo": crespo, "chanel": chanel, "meio_preso": meio_preso, "undercut": undercut, "espetado": espetado, "tranca_unica": tranca_unica, "dreads": dreads}
BARBAS = {"curta": curta, "cheia": cheia, "longa": longa}
SOLTOS = {"cacheado", "chanel", "meio_preso", "tranca_unica", "dreads", "longo", "rabo", "trancas", "ondulado", "longa"}           # mudam de forma a cada pose
