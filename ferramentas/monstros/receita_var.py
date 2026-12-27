# Variações: cada tipo do jogo que usava o corpo de outro ganha cor, proporção e peças próprias.
import forja
from kit import *
import importlib
def _sup(m, onde=None, minimo=2500):
    """pontos da superfície das peças grandes: posição, normal para fora e pesos"""
    Ps, Ns, Ws = [], [], []; topo = max(o["v"][:, 2].max() for o in m.pecas)
    for o in m.pecas:
        v, f = o["v"], o["f"]
        if len(v) < minimo: continue
        t = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]); t = t * np.sign(np.einsum("ij,ij->", v[f[:, 0]] - v.mean(0), t)); c = v[f].mean(1); a = np.linalg.norm(t, axis=1); n = t / (a[:, None] + 1e-12); ok = a > 0
        if onde is not None: ok &= onde(c) & (c[:, 2] > .20 * topo)      # nada de cristal nascendo no pé
        I = np.flatnonzero(ok)
        if len(I): I = np.random.RandomState(len(v) % 999).choice(I, max(8, min(len(I), int(a[I].sum() * 6000))), p=a[I] / a[I].sum()); Ps.append(c[I]); Ns.append(n[I]); Ws.append(o["W"][f[I, 0]])
    return np.concatenate(Ps), np.concatenate(Ns), np.concatenate(Ws)
def _planta(m, base, F, n, mat, L, onde=None, cima=.4, seed=1, afunda=.03, grupo=1, gira=True):
    """espalha a peça `base` (de pé em z, altura 1) pela superfície, cada cópia presa ao osso de onde nasce"""
    P, N, W = _sup(m, onde); R = np.random.RandomState(seed); V, FF, WW = [], [], []; k = 0
    for i in R.permutation(len(P))[:n]:
        for g in range(grupo):
            d = N[i] + np.array((0, 0, cima)) + R.normal(0, .12 if g == 0 else .42, 3); d /= np.linalg.norm(d); a = np.cross(d, (0, 0, 1.) if abs(d[2]) < .9 else (1., 0, 0)); a /= np.linalg.norm(a); b = np.cross(d, a); w = R.uniform(0, 6.28); a, b = a * cos(w) + b * sin(w), b * cos(w) - a * sin(w); h = R.uniform(*L) * (1 if g == 0 else .6); q = base * h; V.append(P[i] - d * afunda * min(1, h * 6) + q[:, :1] * a + q[:, 1:2] * b + q[:, 2:] * d); FF.append(F + k); k += len(base); WW.append(np.repeat(W[i][None], len(base), 0))
    o = m.liga(np.concatenate(V), np.concatenate(FF), mat, preso=next(iter(m.J))); w = np.concatenate(WW); o["W"] = np.pad(w, ((0, 0), (0, len(m.J) - w.shape[1]))); return o
def _prisma(lados=6, r=.17, ponta=.68, torto=.12):
    a = np.linspace(0, 2 * pi, lados, endpoint=False); v = [(r * .8 * cos(w), r * .8 * sin(w), 0) for w in a] + [(r * cos(w), r * sin(w), ponta + torto * sin(w * 2 + 1)) for w in a] + [(.03, .02, 1)]; f = []
    for i in range(lados): j = (i + 1) % lados; f += [(i, j, lados + j), (i, lados + j, lados + i), (lados + i, lados + j, 2 * lados)]
    v = np.array(v); f = np.array(f); return v[f].reshape(-1, 3), np.arange(len(f) * 3).reshape(-1, 3)      # facetas vivas
def _cone(r=.13, curva=.25, n=7):
    v = [(r * (1 - t) ** .8 * cos(w) + curva * t * t, r * (1 - t) ** .8 * sin(w), t) for t in (0, .33, .66) for w in np.linspace(0, 2 * pi, n, endpoint=False)] + [(curva, 0, 1)]; f = []
    for q in range(2):
        for i in range(n): j = (i + 1) % n; a = q * n; f += [(a + i, a + j, a + n + j), (a + i, a + n + j, a + n + i)]
    return np.array(v), np.array(f + [(2 * n + i, 2 * n + (i + 1) % n, 3 * n) for i in range(n)])
def _roda(d=10):
    """engrenagem deitada na superfície"""
    v, f = [], []; m_ = d * 4
    for z in (0, .22):
        for i in range(m_): r = .62 if i % 4 < 2 else .48; w = 2 * pi * i / m_; v += [(r * cos(w), r * sin(w), z), (.24 * cos(w), .24 * sin(w), z)]
    for i in range(m_):
        j = (i + 1) % m_; a, b, c, e = 2 * i, 2 * j, 2 * i + 1, 2 * j + 1; t = 2 * m_; f += [(a, b, t + b), (a, t + b, t + a), (t + a, t + b, t + e), (t + a, t + e, t + c), (c, t + c, t + e), (c, t + e, e)]
    v = np.array(v); f = np.array(f); return v[f].reshape(-1, 3), np.arange(len(f) * 3).reshape(-1, 3)
def cristais(m, n, cor, L=(.08, .22), luz=.35, onde=None, seed=1, grupo=3, cor2=None): v, f = _prisma(); _planta(m, v, f, n, liso("cristal" + cor[1:], cor, .08, luz=luz * .36, cor2=cor2 or "#" + "".join("%02x" % (int(cor[i:i + 2], 16) // 4) for i in (1, 3, 5)), coat=1., esc=9), L, onde, .5, seed, grupo=grupo)
def gelo(m, n=60, L=(.06, .20), onde=None, seed=2):
    v, f = _prisma(5, .20, .55, .2); _planta(m, v, f, n, liso("gelo", "#9ccbe0", .06, cor2="#2f5f7c", coat=1., esc=14), L, onde, .55, seed, grupo=2); v, f = _cone(.10, .05); v = v * (1, 1, -1); f = f[:, ::-1]; P, N, W = _sup(m, onde); R = np.random.RandomState(seed); I = [i for i in R.permutation(len(P)) if N[i][2] < -.55][:n]; V = np.concatenate([P[i] + v * R.uniform(.05, .16) for i in I]) if I else None      # pingentes por baixo
    if I: o = m.liga(V, np.concatenate([f + k * len(v) for k in range(len(I))]), liso("pingente", "#b4dcea", .05, cor2="#3b7090", coat=1., esc=14), preso=next(iter(m.J))); w = np.repeat(W[I], len(v), 0); o["W"] = np.pad(w, ((0, 0), (0, len(m.J) - w.shape[1])))
def espinhos(m, n, cor="#8c7a58", L=(.06, .18), onde=None, seed=3, cor2="#1d130c", luz=0.): v, f = _cone(); _planta(m, v, f, n, liso("espinho" + cor[1:], cor, .4, cor2=cor2, esc=22, luz=luz), L, onde, .45, seed)
def rodas(m, n, L=(.07, .15), onde=None, seed=4, cor="#8a6a30"): v, f = _roda(); _planta(m, v, f, n, liso("latao", cor, .35, metal=1., cor2="#2c2010", esc=14), (L[0] * .7, L[1] * .72), onde, 0., seed, afunda=.012)
def _cabeca(m, j="cabeca"):
    i = list(m.J).index(j if j in m.J else next(iter(m.J))); P = np.concatenate([o["v"][o["W"][:, i] > .7] for o in m.pecas if len(o["v"]) > 300 and (o["W"][:, i] > .7).any()]); t = np.percentile(P[:, 2], 97); Q = P[P[:, 2] > t - .05]; return np.array((0, Q[:, 1].mean(), t)), max(.05, np.percentile(np.abs(Q[:, 0]), 85))
def coroa(m, cor="#a07a2c", pontas=7, alt=.14, r=None, luz=0., desce=.03, cor2="#5a4018", metal=.55):
    if luz: return coroa_cristal(m, cor, pontas, alt, r, desce)
    c, q = _cabeca(m); r = r or q * 1.15; c = c - (0, 0, desce); M = liso("coroa" + cor[1:], cor, .3, metal=metal if not luz else 0., cor2=cor2, esc=14, luz=luz); j = "cabeca" if "cabeca" in m.J else next(iter(m.J)); haste(m, [c + (r * cos(a), r * sin(a) * 1.1, .006 * sin(5 * a)) for a in np.linspace(0, 6.4, 40)], r * .13, M, j, 8, .1)
    for i in range(pontas): a = 2 * pi * i / pontas - pi / 2; u = np.array((cos(a), sin(a) * 1.1, 0)); h = alt * (1.25 if i % 2 == 0 else .8); haste(m, bezier([c + u * r, c + u * r * 1.12 + (0, 0, h * .5), c + u * r * 1.25 + (0, 0, h)], 7), np.linspace(r * .13, .002, 7), M, j, 7, .06)
def coroa_cristal(m, cor, pontas, alt, r=None, desce=.03, seed=9):
    """coroa que brotou da testa: cristais facetados de tamanhos diferentes, tortos e abertos para fora"""
    c, q = _cabeca(m); r = (r or q * 1.15) * .82; c = c - (0, 0, desce + .02); R = np.random.RandomState(seed); v, f = _prisma(6, .20, .62, .16); V = []; j = "cabeca" if "cabeca" in m.J else next(iter(m.J))
    for i in range(pontas * 2):
        a = pi * i / pontas - pi / 2 + R.uniform(-.1, .1); g = i % 2 == 0; h = alt * (R.uniform(.85, 1.15) if g else R.uniform(.35, .55)) * (1.15 if abs(sin(a) + 1) < .3 and g else 1.); d = np.array((cos(a) * .55, sin(a) * .55, 1.)) + R.uniform(-.12, .12, 3); d /= np.linalg.norm(d); x = np.cross(d, (.3, 1., .1)); x /= np.linalg.norm(x); y = np.cross(d, x); e = h * R.uniform(.85, 1.2)
        V.append(c + np.array((cos(a) * r, sin(a) * r * 1.1, 0)) + v[:, :1] * x * e + v[:, 1:2] * y * e + v[:, 2:] * d * h)
    m.liga(np.concatenate(V), np.concatenate([f + k * len(v) for k in range(len(V))]), liso("cristal" + cor[1:], cor, .08, luz=.12, cor2="#" + "".join("%02x" % (int(cor[i:i + 2], 16) // 4) for i in (1, 3, 5)), coat=1., esc=9), preso=j)
def chifres(m, cor="#2a2420", L=.30, abre=.8, r=.030, seed=5, luz=0., j=None):
    c, q = _cabeca(m); M = liso("chifreV" + cor[1:], cor, .45, cor2="#0a0706", esc=20, relevo=1.2, luz=luz); j = "cabeca" if "cabeca" in m.J else next(iter(m.J)); [haste(m, bezier([c + (s * q * .6, 0, -.05), c + (s * (q + L * abre * .6), .06, L * .15), c + (s * (q + L * abre), .02, L * .6), c + (s * (q + L * abre * .6), -.08, L)], 16), np.linspace(r, .003, 16), M, j, 9, .08) for s in (1, -1)]
def correntes(m, raio, cz, cy=0., voltas=2, j=None, cor="#4c4644"):
    """corrente apertada no corpo: acompanha a silhueta na altura cz (raio = limite, para onde não houver corpo)"""
    M = liso("corrente", cor, .45, metal=.8, cor2="#2a1610", esc=16, relevo=1.); j = j or next(iter(m.J)); nomes = list(m.J); fora = [i for i, n in enumerate(nomes) if n.split(".")[0] in ("braco", "ante", "mao", "cabeca", "queixo")]
    P = np.concatenate([o["v"][o["W"][:, fora].sum(1) < .35] if fora else o["v"] for o in m.pecas if len(o["v"]) > 300]); A = np.arctan2((P[:, 1] - cy) / .8, P[:, 0]); D = np.hypot(P[:, 0], P[:, 1] - cy)
    for q in range(voltas):
        an = np.linspace(0, 2 * pi, 49)[:-1]; z = cz + .10 * q + .05 * np.sin(an * 2 + q * 2); r = np.zeros(48)
        for k, a in enumerate(an): d = np.abs((A - a + pi) % (2 * pi) - pi); w = D[(d < .10) & (np.abs(P[:, 2] - z[k]) < .035) & (D < raio * 1.15)]; r[k] = np.percentile(w, 96) if len(w) > 3 else 0
        r[r == 0] = np.median(r[r > 0]) if (r > 0).any() else raio
        for _ in range(3): r = np.maximum(r, (np.roll(r, 1) + np.roll(r, -1)) / 2)       # esticada: não entra nos vãos
        X = np.stack([(r + .014) * np.cos(np.arctan2(.8 * np.sin(an), np.cos(an))), cy + (r + .014) * np.sin(np.arctan2(.8 * np.sin(an), np.cos(an))), z], 1); X = np.concatenate([X, X[:1]]); L = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(X, axis=0), axis=1))]); n = max(12, int(L[-1] / .055) // 2 * 2); C = np.stack([np.interp(np.arange(n) / n * L[-1], L, X[:, e]) for e in range(3)], 1)
        for i in range(n):
            c = C[i]; t = C[(i + 1) % n] - C[i - 1]; t /= np.linalg.norm(t); f = np.array((c[0], c[1] - cy, 0)); f /= np.linalg.norm(f); u = np.array((0, 0, 1.)) if i % 2 else f; haste(m, [c + t * .038 * cos(w) + u * .021 * sin(w) for w in np.linspace(0, 6.4, 10)], .0085, M, j, 5)
def arma(m, tipo, l=".d", cor="#6a6662", cor2="#2a1512", luz=0., tam=1.):
    """foice, machado ou espada na mão do lado l"""
    p = m.J["mao" + l] + np.array((0, -.05, -.10)); s = 1 if l == ".e" else -1; CB = liso("caboV", "#2e2018", .7, cor2="#0c0806", esc=24, relevo=1.2); F = liso("laminaV", cor, .28, metal=0. if luz else 1., cor2=cor2, esc=14, luz=luz); j = "mao" + l
    if tipo == "espada": haste(m, [p + (0, .12, 0), p + (0, -.12, 0)], .018, CB, j, 7); haste(m, [p + (0, -.12, -.10), p + (0, -.13, .10)], .014, F, j, 6); c = Campo(p + (-.03, -1.05 * tam - .1, -.09), p + (.03, -.10, .09), .007); Y, Z, X = p[1] - c.Y, c.Z - p[2], c.X - p[0]; m.peca(c, np.maximum(np.maximum(np.abs(Z) - .058 * np.clip((1.05 * tam - Y) / .3, 0, 1) - .006 * np.abs(np.sin(Y * 30)), .12 - Y), np.abs(X) - .013 * np.clip(1.2 - np.abs(Z) / .058, .1, 1)), F, preso=j, amassa=.002); return
    b = p + np.array((0, .10, -.62 * tam)); t = p + np.array((0, -.12, .86 * tam)); haste(m, [b, (b + t) / 2 + (.01, .02, 0), t], .021, CB, j, 8, .15); c = Campo(t + (-.05, -.85 * tam, -.45), t + (.05, .30, .30), .008); Y, Z, X = t[1] - c.Y, c.Z - t[2], c.X - t[0]
    if tipo == "foice": r = np.sqrt((Y - .10) ** 2 + (Z + .46) ** 2); a = np.arctan2(Y - .02, Z + .46); d = np.maximum(np.maximum(np.abs(r - .47) - .055 * np.clip((1.75 - a) / 1.3, .02, 1), a - 1.75), -a - .30)
    else: d = np.maximum(np.sqrt((Y - .02) ** 2 + (Z + .02) ** 2) - .24, np.maximum(.03 - Y, -(np.sqrt((Y - .08) ** 2 + (Z - .30) ** 2) - .16))); d = np.minimum(np.maximum(d, -(np.sqrt((Y - .08) ** 2 + (Z + .34) ** 2) - .16)), np.maximum(np.maximum(np.abs(Z + .02) - .05 * np.clip((Y + .20) / .2, 0, 1), np.abs(Y + .08) - .12), 0 * Y - 9))
    m.peca(c, np.maximum(d, np.abs(X) - .016 * np.clip(-d / .05, .15, 1)), F, preso=j, amassa=.002)
def forma(m, **q):
    """engrossa, alonga ou encolhe pedaços: braco=(1.2, 1.2, 1.) aumenta os dois braços em volta da junta"""
    L = list(m.J)
    for o in m.pecas:
        dv = np.zeros_like(o["v"])
        for n, e in q.items():
            for j in (n, n + ".e", n + ".d"):
                if j in m.J: dv += o["W"][:, L.index(j)][:, None] * (o["v"] - m.J[j]) * (np.array(e if hasattr(e, "__len__") else (e,) * 3) - 1)
        o["v"] = o["v"] + dv
def cresce(m, raiz, k):
    """aumenta um membro inteiro (asa, cabeça, rabo) em volta de onde ele nasce, com as juntas junto"""
    L = list(m.J)
    for l in ("", ".e", ".d"):
        r = raiz + l
        if r not in m.J: continue
        F = {r}
        for n in L:
            if m.pai[n] in F: F.add(n)
        o0 = m.J[r].copy(); I = [L.index(n) for n in F]
        for o in m.pecas: o["v"] = o["v"] + (o["v"] - o0) * (k - 1) * o["W"][:, I].sum(1)[:, None]
        for n in F: m.J[n] = o0 + (m.J[n] - o0) * k
def tira_partes(m, *nomes): m.pecas = [o for o in m.pecas if not any(o["mat"].name.startswith(n) for n in nomes)]
costas = lambda p: (p[:, 2] > np.percentile(p[:, 2], 55)) & (p[:, 1] > np.percentile(p[:, 1], 35)); alto = lambda p: p[:, 2] > np.percentile(p[:, 2], 60); tudo = None
# tipo: (receita, tons, o que acrescentar)
V = {
 # aranhas
 "aranha_gigante": ("bichos:aranha", dict(pele=("#3d2c52", .8)), lambda m: (forma(m, abd=(1.15, 1.1, 1.2)), espinhos(m, 26, "#1b1420", (.10, .22), costas))),
 "aranha_jovem": ("bichos:aranha", dict(pele=("#94785a", .85), liso=("#7a6248", .6)), lambda m: forma(m, abd=(.7, .62, .7), cabeca=1.25)),
 "aranha_cavernosa": ("bichos:aranha", dict(pele=("#a9a79c", .9), liso=("#8d8a7e", .75)), lambda m: (forma(m, abd=(.85, 1.15, .8)), espinhos(m, 18, "#8c887a", (.05, .12), costas))),
 "rainha_aracnidea": ("bichos:aranha", dict(pele=("#4c1240", .85), veia=("#c02a90", .5)), lambda m: (forma(m, abd=(1.3, 1.35, 1.35)), espinhos(m, 40, "#2b0d22", (.12, .34), costas), coroa(m, "#8a2a52", 9, .22, .11, metal=.6))),
 "rainha_cristalina": ("bichos:aranha", dict(pele=("#2c4a6e", .85), liso=("#3a5c80", .7)), lambda m: (forma(m, abd=(1.2, 1.2, 1.2)), cristais(m, 34, "#58b8e8", (.12, .36), .5, costas), coroa(m, "#7ad0f4", 9, .24, .11, luz=.6))),
 "tecela_rochosa": ("bichos:aranha", dict(pele=("#6a6258", 1.), liso=("#5c554b", .9)), lambda m: _planta(m, *_prisma(5, .5, .7, .3), 90, pele("rochaV", "#6e675c", "#26231e", "#9c9484", manchas="#3f4a2a", rug=.9, sss=0., tipo="x"), (.05, .13), None, .1, 7)),
 "aranha_rubra": ("bichos:aranha", dict(pele=("#8e1a14", .9), liso=("#5a1210", .6)), lambda m: (forma(m, abd=(1.05, .95, 1.1)), espinhos(m, 34, "#1c0806", (.07, .18), None))),
 "aranha_espectral": ("bichos:aranha", dict(pele=("#8fd0c8", .95), liso=("#7ac0b8", .8), veia=("#7af0e0", .8), alfa=.22), lambda m: None),
 "aranha_eco": ("bichos:aranha", dict(pele=("#5a5684", .9), veia=("#9a8aff", 1.2)), lambda m: cristais(m, 14, "#8a7af0", (.10, .24), .7, costas, 3, 2)),
 "aranha_sombria": ("bichos:aranha", dict(pele=("#14121c", 1.), liso=("#0c0a12", .9), alfa=.6), lambda m: espinhos(m, 60, "#0b0910", (.10, .30), None, 5)),
 "aranha_gelida": ("bichos:aranha", dict(pele=("#b4d4e2", .92), liso=("#9cc4d8", .8)), lambda m: gelo(m, 70, (.06, .20))),
 "aranha_caos": ("bichos:aranha", dict(pele=("#3a1450", .9), veia=("#c40838", 1.6)), lambda m: (cristais(m, 18, "#6a0a34", (.08, .26), .2, costas, 6, 3, "#12020a"), espinhos(m, 24, "#180820", (.08, .24), None, 8))),
 # lobos
 "lobo_caverna": ("feras:lobo", dict(pele=("#2b2730", .8), liso=("#241f28", .7)), lambda m: (forma(m, bf=(1.2, 1.2, 1.), ombro=(1.12, 1., 1.1)), espinhos(m, 14, "#9a8a68", (.07, .15), costas))),
 "matriarca_uivante": ("feras:lobo", dict(pele=("#b8bcc8", .8), liso=("#b4b8c4", .75)), lambda m: (forma(m, ombro=(1.15, 1., 1.15), pesc=(1.25, 1.1, 1.25)), chifres(m, "#8c846e", .22, .5, .022))),
 "lobo_sombrio": ("feras:lobo", dict(pele=("#15131f", .95), liso=("#12101a", .85), alfa=.62), lambda m: espinhos(m, 70, "#0a0812", (.10, .26), costas, 4)),
 "lobo_invernal": ("feras:lobo", dict(pele=("#c4dbe8", .85), liso=("#cfe4ee", .8)), lambda m: gelo(m, 26, (.05, .13), costas)),
 "fenrir_sombrio": ("feras:lobo", dict(pele=("#1b1a26", .9), liso=("#1c1a28", .8), veia=("#6a4aff", .9)), lambda m: (forma(m, ombro=(1.25, 1.05, 1.2), cabeca=1.12), espinhos(m, 30, "#3a3548", (.12, .30), costas), correntes(m, .24, .80, -.36, 2, "pesc"))),
 "skoll_inverno": ("feras:lobo", dict(pele=("#dfe8f0", .85), liso=("#e6eef4", .85), veia=("#5ab8ff", .8)), lambda m: (forma(m, ombro=(1.15, 1., 1.15)), gelo(m, 60, (.08, .26), costas), coroa(m, "#a8dcf4", 7, .16, .08, luz=.4))),
 "lobo_eterno": ("feras:lobo", dict(pele=("#5a88a8", .9), liso=("#79a8c4", .8)), lambda m: gelo(m, 90, (.06, .20))),
 "matriarca_ressonante": ("feras:lobo", dict(pele=("#5c6084", .85), liso=("#747aa4", .75), veia=("#a08cff", 1.2)), lambda m: (forma(m, pesc=(1.2, 1.1, 1.2)), cristais(m, 16, "#9a88ff", (.10, .28), .7, costas, 3, 2))),
 "senhor_da_nevasca": ("feras:lobo_chifre", dict(pele=("#cfdde8", .85), liso=("#d4e2ea", .8)), lambda m: gelo(m, 80, (.08, .28), costas)),
 "lobo_da_entropia": ("feras:lobo_chifre", dict(pele=("#1e1028", .95), liso=("#22142e", .85), veia=("#c40838", 1.6)), lambda m: (forma(m, bf=(1., 1., 1.1)), cristais(m, 15, "#6a0a34", (.08, .24), .2, costas, 5, 3, "#12020a"))),
 "onca": ("feras:felino", dict(pele=("#a8702a", .9), manchas="#140a06"), lambda m: forma(m, ombro=(1.15, 1., 1.1), quadril=(1.1, 1., 1.05))),
 # mortos e magos
 "carnical": ("zumbi", dict(pele=("#6e2f2a", .75), veia=("#1a0508", None)), lambda m: (forma(m, ante=(1.1, 1.1, 1.35), cabeca=(1., 1.15, 1.)), espinhos(m, 26, "#b8a888", (.05, .15), costas))),
 "sentinela_ecoante": ("mortos:esqueleto_guerreiro", dict(metal=("#4a5c8a", .8), pano=("#2a2450", .8)), lambda m: cristais(m, 16, "#8a9aff", (.07, .20), .7, alto, 3, 2)),
 "espirito_escuro": ("mortos:fantasma", dict(pele=("#241c38", .9), pano=("#140f22", .95), alfa=.55), lambda m: (chifres(m, "#0c0814", .34, .6, .026), espinhos(m, 40, "#0c0814", (.08, .26), costas))),
 "necromante": ("mortos:lich", dict(pano=("#1c0e22", .95), pele=("#7a6a78", .7), luz="#8a1a2a", metal=("#5a1a24", .7)), lambda m: espinhos(m, 16, "#b8a888", (.07, .18), alto)),
 "lamento_coroado": ("mortos:lich", dict(pano=("#5a5a72", .9), luz="#8ac8ff", metal=("#9aa8c8", .8), alfa=.5), lambda m: coroa(m, "#a8b8e0", 9, .30, None)),
 "morcego_vampiro": ("bichos:morcego", dict(pele=("#5a1622", .8), liso=("#6a1a22", .5)), lambda m: forma(m, corpo=(1.15, 1.1, 1.05), cabeca=1.1)),
 "morcego_sangrento": ("bichos:morcego", dict(pele=("#4a070b", .92), liso=("#3a070a", .7), veia=("#a01410", .7)), lambda m: (espinhos(m, 26, "#1c0606", (.05, .14), costas), chifres(m, "#1a0808", .18, .7, .015))),
 "slime_agua": ("bichos:slime", dict(pele=("#24506e", .92)), lambda m: cristais(m, 6, "#7ac8e0", (.05, .12), .2, alto, 3, 2)),
 "golem_ancestral": ("pedras:golem", dict(pano=("#8a7142", .85), luz="#ffc24a"), lambda m: (rodas(m, 0) if False else None, espinhos(m, 16, "#7a6540", (.10, .26), alto), coroa(m, "#a8842e", 7, .20))),
 "golem_de_cristal": ("pedras:golem", dict(pano=("#4a4a86", .9), luz="#8ae0ff"), lambda m: cristais(m, 40, "#6ac0f0", (.10, .34), .5, alto, 2, 3)),
 "colosso_magma": ("pedras:golem_lava", dict(pano=("#1c1614", .9), veia=("#ff4a08", 1.5), veia_em=("pano",)), lambda m: (forma(m, ante=1.18, braco=1.1), cristais(m, 40, "#3a201a", (.14, .40), 0., costas, 4, 3, "#0c0605"), chifres(m, "#1a1210", .42, .8, .05))),
 "guardiao_das_erupcoes": ("pedras:golem_lava", dict(pano=("#4a2a1c", .85), luz="#ff9a1a", veia=("#ff9a1a", 1.2), veia_em=("pano",)), lambda m: espinhos(m, 46, "#2a1a14", (.12, .34), costas, 6)),
 "colosso_prismatico": ("pedras:golem", dict(pano=("#3a3250", .9), luz="#ff8af0"), lambda m: (cristais(m, 26, "#8a1c66", (.14, .48), .25, alto, 2, 4, "#1c0416"), cristais(m, 16, "#1c7a72", (.12, .36), .25, alto, 8, 3, "#04201e"), cristais(m, 8, "#94601a", (.10, .26), .25, alto, 5, 2, "#241203"))),
 "yeti_petreo": ("trolls:yeti", dict(pele=("#6c6a66", .95), liso=("#7c7a74", .85), pano=("#6c6a66", .9)), lambda m: _planta(m, *_prisma(5, .5, .7, .3), 60, pele("rochaY", "#77736a", "#282621", "#a5a092", rug=.9, sss=0., tipo="x"), (.08, .22), costas, .1, 7)),
 # gigantes, ogros, orcs, minotauros
 "ogro": ("trolls:troll_caverna", dict(pele=("#a07c4e", .85)), lambda m: (forma(m, lombo=(1.2, 1.25, 1.05), cabeca=1.1), arma(m, "machado", tam=.9))),
 "gorr_ogro": ("trolls:troll", dict(pele=("#8a5a34", .85)), lambda m: (forma(m, lombo=(1.25, 1.3, 1.05), braco=1.15), coroa(m, "#a07a2c", 7, .18), correntes(m, .22, 1.02, 0., 3, "lombo"), arma(m, "machado", tam=1.1))),
 "ogro_de_gelo_negro": ("trolls:troll_caverna", dict(pele=("#26384a", .9)), lambda m: (forma(m, lombo=(1.15, 1.2, 1.05), ante=1.15), gelo(m, 70, (.08, .28), alto), chifres(m, "#16242e", .30, .7, .035))),
 "colosso_da_memoria": ("trolls:troll_pedras", dict(pele=("#8a7a9a", .85), pano=("#6e6284", .9), veia=("#c8a0ff", 1.)), lambda m: cristais(m, 20, "#c09aff", (.10, .30), .6, alto, 3, 3)),
 "brontar_gigante": ("colossos:gigante", dict(pele=("#6e6474", .7), veia=("#7ac0ff", .7)), lambda m: (forma(m, ante=1.12), espinhos(m, 22, "#5c5648", (.10, .28), costas), coroa(m, "#7a6a4a", 9, .20))),
 "gigante_da_geleira": ("colossos:gigante", dict(pele=("#6ea0bc", .92)), lambda m: gelo(m, 110, (.08, .30))),
 "ciclope_jovem": ("colossos:ciclope", dict(pele=("#b08a5c", .7)), lambda m: forma(m, cabeca=1.18, lombo=(.88, .88, 1.), braco=(.85, .85, 1.))),
 "polifemo": ("colossos:ciclope", dict(pele=("#5a4a3c", .8)), lambda m: (forma(m, lombo=(1.15, 1.2, 1.), braco=1.12), espinhos(m, 24, "#a08c64", (.10, .26), costas), correntes(m, .42, 1.15, 0., 2, "lombo"))),
 "vigia_dos_segundos": ("colossos:ciclope", dict(pele=("#6a6652", .7), metal=("#a07c34", .8), luz="#ffd86a"), lambda m: (rodas(m, 34, (.10, .26), alto), arma(m, "espada", cor="#a8843a"))),
 "chefe_orc": ("brutos:orc", dict(pele=("#5c3a22", .6), pano=("#5a1410", .7)), lambda m: (forma(m, ombro=1.1, braco=1.12), espinhos(m, 22, "#b0a07c", (.08, .20), alto), chifres(m, "#b0a07c", .24, .7, .026))),
 "lorde_orc": ("brutos:orc", dict(pele=("#2e4a24", .8), metal=("#8a6a2c", .8)), lambda m: (forma(m, braco=1.18, ante=1.12), coroa(m, "#a07a2c", 9, .18), arma(m, "machado", ".e", tam=.9))),
 "capitao_grumak": ("brutos:orc", dict(pele=("#6a6a34", .75), pano=("#20242e", .8), metal=("#4a4e58", .7)), lambda m: (espinhos(m, 30, "#5a5e68", (.06, .16), alto), correntes(m, .30, 1.10, 0., 2, "lombo"))),
 "guardiao_do_eco": ("brutos:orc", dict(pele=("#4a4a7a", .85), pano=("#1e1c3a", .85), veia=("#9a8aff", 1.1)), lambda m: cristais(m, 20, "#8a7af0", (.08, .24), .7, alto, 3, 3)),
 "carrasco_etereo": ("gente:bandido", dict(pele=("#7a8aa4", .85), pano=("#20283a", .85), alfa=.55, metal=("#9ab0d4", .7)), lambda m: arma(m, "machado", ".e", cor="#9ab0d8", tam=1.1)),
 "zugra_xama": ("brutos:orc_xama", dict(pele=("#5a2a5a", .7), pano=("#5a0e1a", .8), luz="#ff3a5a"), lambda m: (espinhos(m, 24, "#c0ac84", (.08, .22), alto), chifres(m, "#c0ac84", .34, .8, .030))),
 "guardiao_labirinto": ("colossos:minotauro", dict(pele=("#26201e", .85), liso=("#3a322e", .6), metal=("#8a6a2c", .8)), lambda m: (forma(m, braco=1.12, ombro=1.1), correntes(m, .36, 1.2, 0., 3, "peito"), espinhos(m, 20, "#8a6a2c", (.08, .20), costas))),
 "minotauro_do_caos": ("colossos:minotauro", dict(pele=("#3a1030", .9), veia=("#c40838", 1.5)), lambda m: (cristais(m, 24, "#6a0a34", (.10, .30), .2, costas, 4, 3, "#12020a"), espinhos(m, 30, "#1a0818", (.08, .24), costas, 7))),
 # cavaleiros, demônios, druidas
 "guerreiro_gelo": ("mortos:cavaleiro", dict(metal=("#7ab0cc", .85), pano=("#24465e", .85), luz="#8ae0ff", liso=("#5a8ca8", .5)), lambda m: gelo(m, 50, (.05, .16), alto)),
 "hrimnir_geleira": ("mortos:cavaleiro", dict(metal=("#a8ccdc", .9), pano=("#3a6a88", .85), luz="#5ac8ff", liso=("#7aa8c0", .5)), lambda m: (forma(m, braco=1.15, peito=(1.1, 1.1, 1.05)), gelo(m, 90, (.10, .32), alto), coroa(m, "#a8e0f8", 9, .28, luz=.4))),
 "malakar_caido": ("mortos:cavaleiro", dict(metal=("#5a2420", .7), pano=("#3a0a0c", .85), luz="#ff3a1a"), lambda m: (espinhos(m, 40, "#241010", (.08, .26), alto), correntes(m, .34, 1.15, 0., 2, "lombo"))),
 "jotun_picos": ("colossos:gigante_musgoso", dict(pele=("#7c98a8", .9), liso=("#b8d0dc", .8), pano=("#8aa8b8", .9)), lambda m: gelo(m, 80, (.10, .34), costas)),
 "cronos_eterno": ("mortos:cavaleiro", dict(metal=("#a8843a", .85), pano=("#2a2440", .85), luz="#ffd86a"), lambda m: rodas(m, 26, (.08, .20), alto)),
 "arauto_do_fim": ("mortos:cavaleiro", dict(metal=("#1a1420", .9), pano=("#10080e", .9), luz="#c02aff", veia=("#c02aff", 1.), veia_em=("metal",)), lambda m: (chifres(m, "#0c080e", .44, .7, .034), espinhos(m, 36, "#0c080e", (.10, .32), costas))),
 "relojoeiro_partido": ("mortos:esqueleto_guerreiro", dict(metal=("#9a7430", .9), pano=("#3a2a1a", .85)), lambda m: (rodas(m, 40, (.09, .24), alto), forma(m, ante=1.1))),
 "serpe_do_inverno": ("bichos:cobra", dict(pele=("#8fc0d8", .92), liso=("#a8d0e0", .7)), lambda m: (gelo(m, 80, (.08, .26), costas), coroa(m, "#b8e6f8", 7, .20, .08, luz=.3))),
 "basilisco": ("bichos:cobra", dict(pele=("#2f6a4c", .85), veia=("#9aff4a", .7)), lambda m: (forma(m, cabeca=1.25, n3=(1.15, 1.1, 1.)), espinhos(m, 50, "#1c2a1a", (.08, .24), costas), coroa(m, "#8aa04a", 7, .18, .07, metal=.3))),
 "demonio_menor": ("brutos:orc", dict(pele=("#8e2014", .9), pano=("#1c0a08", .85)), lambda m: (forma(m, cabeca=1.1, lombo=(.85, .85, 1.)), chifres(m, "#1a0c0a", .32, .5, .030), espinhos(m, 26, "#1a0c0a", (.07, .20), costas))),
 "azghul_caldeira": ("colossos:demonio", dict(pele=("#3a1a12", .85), luz="#ff8a1a", veia=("#ff6a10", 1.4)), lambda m: (forma(m, lombo=(1.2, 1.25, 1.05)), cristais(m, 30, "#3a201a", (.12, .34), 0., costas, 3, 3, "#0c0605"))),
 "vorash_arauto": ("colossos:demonio", dict(pele=("#4a4a52", .85), luz="#ff3020"), lambda m: (espinhos(m, 60, "#8a7a5a", (.10, .32), costas), arma(m, "espada", ".e", cor="#8a2a1a"))),
 "ceifador_etereo": ("mortos:fantasma", dict(pele=("#8aa4b8", .85), pano=("#2a3a50", .85), alfa=.45), lambda m: arma(m, "foice", cor="#a8c4e0", tam=1.)),
 "entropia_mutativa": ("colossos:demonio", dict(pele=("#3a1230", .9), veia=("#c40838", 1.3)), lambda m: (forma(m, braco=1.3, ante=1.5, cabeca=1.15), cristais(m, 21, "#6a0a34", (.08, .28), .2, alto, 4, 3, "#12020a"), espinhos(m, 40, "#200a24", (.08, .26), None, 9))),
 "guardiao_temporal": ("pedras:gargula", dict(pano=("#a07c38", .85), luz="#8ae8ff", liso=("#7a5c28", .6)), lambda m: rodas(m, 44, (.08, .22), None)),
 "senhor_das_sombras": ("colossos:demonio", dict(pele=("#12101a", .95), luz="#7a2aff", alfa=.72, veia=("#5a1ad0", .9)), lambda m: (espinhos(m, 90, "#08060e", (.14, .42), costas, 4), coroa(m, "#1a1028", 9, .34))),
 "arauto_sanguineo": ("colossos:demonio", dict(pele=("#7a0a10", .95), luz="#ff2a20", veia=("#ff3020", .8)), lambda m: (forma(m, lombo=(.85, .85, 1.05), ante=(1., 1., 1.12)), espinhos(m, 34, "#d0bc94", (.10, .30), costas, 5))),
 "forjador_das_erupcoes": ("colossos:ciclope", dict(pele=("#4a2a20", .85), metal=("#5a4a44", .7), luz="#ff8a1a", veia=("#ff6a10", 1.3)), lambda m: (forma(m, braco=1.2, ante=1.2), espinhos(m, 26, "#241612", (.10, .28), costas), arma(m, "machado", ".e", cor="#ff6a18", luz=1.1, cor2="#4a1002", tam=1.1))),
 "morwen_carmesim": ("gente:druida", dict(pele=("#7a4a40", .7), pano=("#5a0e16", .9), liso=("#7a1a1e", .6), luz="#ff3a3a"), lambda m: espinhos(m, 40, "#3a0a0c", (.10, .30), alto)),
 "morwen_das_trevas": ("gente:druida", dict(pele=("#3a3448", .85), pano=("#120e1c", .95), liso=("#1c1628", .8), luz="#a04aff", alfa=.75), lambda m: (cristais(m, 18, "#4a1a8a", (.10, .32), .2, alto, 4, 3, "#0c0418"), coroa(m, "#2a1c40", 9, .30))),
 "lamina_sem_rosto": ("gente:bandido_novato", dict(pele=("#c8c4bc", .8), pano=("#121216", .95), metal=("#b8c0cc", .5)), lambda m: (tira_partes(m, "olho", "iris", "lenco"), forma(m, braco=(1., 1., 1.1), ante=(1., 1., 1.15)), espinhos(m, 24, "#1c1c22", (.08, .22), costas), arma(m, "espada", tam=.9), arma(m, "espada", ".e", tam=.9))),
 # insetos couraçados (corpo da aranha, sem rosto humano, com pinças)
 "ankheg": ("bichos:aranha", dict(pele=("#9a7430", .95), liso=("#6a4c1c", .9)), lambda m: ankheg(m)),
 "rainha_ankheg": ("bichos:aranha", dict(pele=("#6a2e4a", .95), liso=("#4a1c30", .9), veia=("#ffb04a", .5)), lambda m: (ankheg(m, 1.25), coroa(m, "#c89a3a", 9, .22, .10))),
 # dragões
 "dragao_filhote": ("dragao", dict(pele=("#a85a34", .8), asa=("#c87a4a", .8)), lambda m: (cresce(m, "cabeca", 1.35), cresce(m, "asa1", .62))),
 "dragao_cinzento": ("dragao", dict(pele=("#73777a", .92), asa=("#55595e", .9), placa=("#a8a49a", .8)), lambda m: espinhos(m, 40, "#4a4c50", (.08, .22), costas)),
 "dragao_magma": ("dragao", dict(pele=("#2a1a16", .92), asa=("#c8400e", .85), placa=("#ff8a2a", .6), veia=("#ff5a0c", 1.7)), lambda m: cristais(m, 34, "#3a201a", (.12, .36), 0., costas, 3, 3, "#0c0605")),
 "dragao_obsidiana": ("dragao", dict(pele=("#17151f", .97), asa=("#2c2440", .92), placa=("#4a4660", .85)), lambda m: cristais(m, 60, "#1c1830", (.12, .40), 0., costas, 3, 3, "#07060c")),
 "ignarion": ("dragao", dict(pele=("#5a0e06", .9), asa=("#ff6a14", .8), placa=("#ffb040", .8), veia=("#ffa01c", 2.0)), lambda m: (cresce(m, "asa1", 1.12), forma(m, ombro=(1.12, 1., 1.1)), cristais(m, 44, "#5a2412", (.14, .48), .1, costas, 5, 4, "#120604"), espinhos(m, 30, "#1c0c08", (.12, .34), None, 8))),
 "dragao_vendaval": ("dragao", dict(pele=("#7aa0a8", .9), asa=("#c4dce0", .88), placa=("#e0e8e4", .8)), lambda m: (cresce(m, "asa1", 1.28), forma(m, meio=(.85, 1., .85)), espinhos(m, 24, "#c8d8d8", (.10, .30), costas))),
 "dragao_verde": ("dragao", dict(pele=("#3a5a24", .92), asa=("#6a7a24", .85), placa=("#a8a44a", .8), veia=("#a8e02a", .7)), lambda m: (cresce(m, "cabeca", 1.1), espinhos(m, 60, "#5a6a2a", (.06, .20), None, 5))),
 "dragao_glacial": ("dragao", dict(pele=("#6aa0c0", .92), asa=("#a8d4e8", .88), placa=("#d8ecf4", .85)), lambda m: gelo(m, 80, (.08, .28), costas)),
 "dragao_pedra": ("dragao", dict(pele=("#6e675a", .97), asa=("#574e40", .92), placa=("#8c8470", .9)), lambda m: _planta(m, *_prisma(5, .5, .7, .3), 130, pele("rochaD", "#7a7264", "#2a2620", "#a89f8c", manchas="#4a5530", rug=.9, sss=0., tipo="x"), (.08, .24), costas, .1, 7)),
 "dragao_anciao": ("dragao", dict(pele=("#8a6424", .9), asa=("#5a2a14", .85), placa=("#d8b45a", .8)), lambda m: (cresce(m, "cabeca", 1.18), forma(m, ombro=(1.12, 1., 1.1)), espinhos(m, 50, "#c0a870", (.12, .36), costas), correntes(m, .36, 1.02, -.30, 2, "ombro"))),
 "vortice_sanguineo": ("dragao", dict(pele=("#8a0a14", .95), asa=("#c01424", .9), placa=("#d85a50", .7), veia=("#ff2a30", 1.2), alfa=.62), lambda m: (forma(m, meio=(.75, 1., .75)), cresce(m, "asa1", .9), espinhos(m, 40, "#3a0408", (.08, .30), costas))),
 "eco_primordial": ("dragao", dict(pele=("#4a4478", .92), asa=("#7a6ac8", .85), placa=("#c0b4f0", .75), veia=("#a894ff", 1.4)), lambda m: (cristais(m, 44, "#5a48b0", (.12, .42), .3, costas, 3, 4, "#100c28"), cresce(m, "asa1", 1.1))),
 "tita_do_gelo_eterno": ("dragao", dict(pele=("#2a4a68", .94), asa=("#5a9ac4", .88), placa=("#a8d0e8", .85), veia=("#6ad0ff", .9)), lambda m: (forma(m, ombro=(1.2, 1.05, 1.12), meio=(1.12, 1., 1.05), bf=(1.15, 1.15, 1.)), gelo(m, 150, (.12, .46), costas), coroa(m, "#b8e8fa", 9, .30, luz=.5))),
 "avatar_do_caos": ("dragao", dict(pele=("#2a0e34", .95), asa=("#6a1260", .88), placa=("#c04a98", .7), veia=("#c40838", 2.)), lambda m: (cristais(m, 45, "#6a0a34", (.12, .44), .2, costas, 5, 4, "#12020a"), espinhos(m, 60, "#12041a", (.12, .40), None, 9), cresce(m, "cabeca", 1.12))),
 "omega_o_fim": ("dragao", dict(pele=("#0e0b0d", .97), asa=("#3a0608", .92), placa=("#8a7a66", .85), veia=("#ff1c10", 1.6)), lambda m: (cresce(m, "asa1", 1.2), cresce(m, "cabeca", 1.15), forma(m, ombro=(1.18, 1.05, 1.12)), espinhos(m, 90, "#c4b494", (.12, .46), costas, 4), chifres(m, "#c4b494", .50, .8, .045), correntes(m, .40, 1.00, -.30, 3, "ombro"))),
}
def ankheg(m, e=1.):
    """tira pelo e rostos; põe placas de couraça e um par de foices de louva-a-deus"""
    m.pecas = [o for o in m.pecas if not o["mat"].name.startswith(("pe4", "rostoA", "dente", "linguaH", "olho", "iris"))]; Q = pele("quitina", "#9a7430", "#33220a", "#d0a858", esc=7, rug=.28, umido=.6, sss=.05); z = m.J["corpo"][2]; forma(m, abd=(.8 * e, 1.25 * e, .8 * e))
    for i in range(8): y = .10 + i * .11 * e; r = (.17 + .06 * sin(pi * i / 7)) * e; c = Campo((-r - .08, y - .06, z - .02), (r + .08, y + .16, z + r + .14), .0075); d = np.abs(c.eli((0, y + .05, z + .04), (r + .035, .30, r + .035), False)) - .011; m.peca(c, np.maximum(np.maximum(d, np.abs(c.Y - y - .04 - .10 * np.clip((c.Z - z) / .3, 0, 1)) - .06), z - c.Z), Q, preso="abd" if i > 0 else "corpo", amassa=.004)
    h = m.J["cabeca"]; c = Campo(h + (-.16, -.30, -.12), h + (.16, .08, .16), .006); m.peca(c, une(.03, c.eli(h + (0, -.10, .02), (.11 * e, .13, .075)), c.eli(h + (.05, -.17, .03), (.045, .05, .04))), Q, preso="cabeca", amassa=.003); m.peca(c, c.eli(h + (.082 * e, -.16, .055), (.036, .044, .036)), liso("olhoK", "#1c0a04", .08, coat=1., cor2="#6a2a08", esc=90), preso="cabeca", amassa=0); U = liso("pinca", "#2c1a0a", .2, coat=.7, cor2="#7a5420")
    for s in (1, -1): haste(m, bezier([h + (s * .05, -.20, -.03), h + (s * .17, -.32, -.02), h + (s * .10, -.44, -.05), h + (s * .01, -.40, -.06)], 14), np.concatenate([np.linspace(.024, .032, 5), np.linspace(.028, .002, 9)]), U, "queixo", 9, .06); haste(m, bezier([h + (s * .10, .05, .0), h + (s * .26, -.06, .36 * e), h + (s * .20, -.22, .30 * e)], 12), np.linspace(.036, .022, 12), Q, "cabeca", 9, .06); haste(m, bezier([h + (s * .20, -.22, .30 * e), h + (s * .22, -.42, .28 * e), h + (s * .16, -.40, -.06)], 14), np.linspace(.034, .002, 14), U, "cabeca", 9, .06); haste(m, bezier([h + (s * .03, -.16, .09), h + (s * .10, -.30, .34), h + (s * .20, -.50, .30)], 10), np.linspace(.008, .002, 10), U, "cabeca", 5)
def criar(var):
    rec, tom, mais = V[var]; forja.TOM.clear(); forja.TOM.update(tom)
    if "veia" in tom and tom["veia"][1] is None: forja.TOM["veia"] = (tom["veia"][0], 0)
    arq, _, v = rec.partition(":"); m = importlib.import_module("receita_" + arq).criar(v or arq); forja.TOM.pop("pele", None) if False else None; t = dict(forja.TOM); forja.TOM.clear(); forja.TOM.update({k: t[k] for k in ("alfa",) if k in t}); mais(m); return m
