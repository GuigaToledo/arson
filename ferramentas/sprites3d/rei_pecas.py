# Peças do Rei do Abismo esculpidas por campos de distância (armadura em placas, mãos, rosto).
# uso: blender -b --factory-startup --python rei_pecas.py -- <pasta_saida> [peça,peça]
# Cada peça vira <nome>.npz: v, f, brasa (0..1, fendas que queimam), friso (0..1, borda de metal velho), carne (0..1).
import sys, os, math, numpy as np, openvdb
A = sys.argv[sys.argv.index("--") + 1:]; SAIDA = A[0]; SO = A[1].split(",") if len(A) > 1 else None; os.makedirs(SAIDA, exist_ok=True)
class Campo:
    def __init__(s, lo, hi, h=.0052):
        s.lo, s.h = np.array(lo, float), h; n = np.ceil((np.array(hi, float) - s.lo) / h).astype(int) + 1
        s.X, s.Y, s.Z = np.meshgrid(*[s.lo[i] + h * np.arange(n[i]) for i in range(3)], indexing="ij"); s.M = np.abs(s.X); s.brasa = np.full(s.X.shape, 9., "f4"); s.friso = s.brasa.copy(); s.carne = s.brasa.copy()
    def eli(s, c, r, m=True):
        X = s.M if m else s.X; p = [(X - c[0]) / r[0], (s.Y - c[1]) / r[1], (s.Z - c[2]) / r[2]]; k = np.sqrt(sum(q * q for q in p)) + 1e-9; k2 = np.sqrt(sum((q / e) ** 2 for q, e in zip(p, r))) + 1e-9; return k * (k - 1) / k2
    def cap(s, a, b, r1, r2=None, m=True, ach=None):
        """cápsula de raio variável; ach = (eixo, fator) achata num eixo"""
        r2 = r1 if r2 is None else r2; X = [s.M if m else s.X, s.Y, s.Z]; a, b = np.array(a, float), np.array(b, float); d = b - a; t = np.clip(sum((X[i] - a[i]) * d[i] for i in range(3)) / d.dot(d), 0, 1); q = [X[i] - a[i] - t * d[i] for i in range(3)]
        if ach: q[ach[0]] = q[ach[0]] * ach[1]
        return np.sqrt(sum(e * e for e in q)) - (r1 + (r2 - r1) * t)
    def linha(s, ps, rs, m=True, ach=None):
        rs = rs if hasattr(rs, "__len__") else [rs] * len(ps); return np.minimum.reduce([s.cap(a, b, x, y, m, ach) for a, b, x, y in zip(ps, ps[1:], rs, rs[1:])])
    def curva(s, ps, r0, r1, m=True, n=14, ach=None):
        """Bézier de 3 ou 4 pontos com raio de r0 a r1"""
        ps = np.array(ps, float); q = []
        for t in np.linspace(0, 1, n):
            w = ps
            while len(w) > 1: w = w[:-1] * (1 - t) + w[1:] * t
            q.append(w[0])
        return s.linha(q, np.linspace(r0, r1, n), m, ach)
    def plano(s, n, d, m=True): n = np.array(n, float); n /= np.linalg.norm(n); return (s.M if m else s.X) * n[0] + s.Y * n[1] + s.Z * n[2] - d
    def grava(s, nome, d, rug=.0012, seed=3):
        h = s.h; b = h * 4; G = openvdb.FloatGrid(background=b); G.copyFromArray(np.clip(d, -b, b).astype("f4"), tolerance=0); v, tr, qu = G.convertToPolygons(isovalue=0., adaptivity=0.); f = np.concatenate([qu[:, [0, 1, 2]], qu[:, [0, 2, 3]]] + ([tr] if len(tr) else []))
        i = np.clip(v.astype(int), 0, np.array(d.shape) - 2); w = v - i
        def le(F): return sum(F[i[:, 0] + a, i[:, 1] + b_, i[:, 2] + c] * (w[:, 0] if a else 1 - w[:, 0]) * (w[:, 1] if b_ else 1 - w[:, 1]) * (w[:, 2] if c else 1 - w[:, 2]) for a in (0, 1) for b_ in (0, 1) for c in (0, 1))
        br, fr, ca = [np.clip(.5 - le(np.clip(F, -.05, .05)) / .006, 0, 1) for F in (s.brasa, s.friso, s.carne)]; p = v * h + s.lo
        r = np.random.RandomState(seed); K = r.randn(8, 3) * 26; F0 = r.rand(8) * 6; p += sum(np.sin(p @ K[k] + F0[k])[:, None] * K[(k + 1) % 8][None] / 60 for k in range(8)) * rug
        np.savez_compressed(os.path.join(SAIDA, nome + ".npz"), v=p.astype("f4"), f=f.astype("i4"), brasa=br.astype("f4"), friso=fr.astype("f4"), carne=ca.astype("f4")); print(nome, len(v), flush=True)
def uni(a, b, k): h = np.clip(.5 + .5 * (b - a) / k, 0, 1); return b + (a - b) * h - k * h * (1 - h)
def tira(a, b, k): h = np.clip(.5 - .5 * (a + b) / k, 0, 1); return a + (-b - a) * h + k * h * (1 - h)
def placa(c, base, regiao, alto=.016, borda=.013, sobe=.007):
    """placa sobre a superfície base, dentro da região (<0), com borda saltada que vira friso"""
    e = np.clip(1 - np.abs(regiao + borda) / borda, 0, 1); d = np.maximum(base - alto - sobe * np.minimum(1, e * 2), regiao); d = np.maximum(d, -(base + .03)); fr = np.where(d < c.h * 2, np.abs(regiao + borda * .9) - borda * .75, 9.); c.friso = np.minimum(c.friso, np.where(np.abs(d) < .012, fr, 9.)); return d
def fenda(c, d, linha, fundo=.7):
    """risco cavado com brasa no fundo (linha = distância já descontado o raio)"""
    c.brasa = np.minimum(c.brasa, linha + .002); return tira(d, linha, .006)
def espinho(c, d, a, b, r, m=True): return uni(d, c.cap(a, b, r, .002, m), .012)
E_ = np.minimum; PECAS = {}
def peca(f): PECAS[f.__name__] = f; return f

@peca
def peito():
    c = Campo((-.44, -.34, -.22), (.44, .34, .44)); t = uni(c.eli((0, .01, .10), (.300, .185, .235)), c.eli((.13, -.085, .125), (.165, .115, .125)), .05)      # caixa e peitoral
    t = uni(t, c.cap((0, .05, .27), (.27, .04, .21), .090, .085), .06); t = uni(t, c.eli((0, .02, -.10), (.215, .150, .14)), .05); t = uni(t, c.eli((.15, .10, .14), (.14, .10, .16)), .05); d = t
    pp = np.maximum(c.plano((.25, 0, -1), -.018), c.plano((.35, 0, 1), .285)); d = E_(d, placa(c, t, np.maximum(np.maximum(-pp * 0 - .5, c.plano((0, 0, -1), .035 - 0)) , np.maximum(-(c.M - .022), c.plano((.55, .3, .9), .300))), .020))          # duas metades do peitoral
    d = E_(d, placa(c, t, np.maximum(np.maximum(c.Z - (-.045 + .30 * c.M), -(c.Z + .105 - .10 * c.M)), c.Y - .06), .013, .010)); d = E_(d, placa(c, t, np.maximum(np.maximum(c.Z - (-.115 + .28 * c.M), -(c.Z + .19 - .10 * c.M)), c.Y - .06), .008, .010))   # lâminas da barriga
    co = np.maximum(c.Z - .30, np.maximum(-c.Y + .05, -(c.Z + .16 - .25 * c.M))); d = E_(d, placa(c, t, np.maximum(co, -(c.M - .035)), .020))          # costas
    d = uni(d, c.eli((0, -.205, .085), (.052, .030, .066)), .012); c.friso = np.minimum(c.friso, np.abs(c.eli((0, -.215, .085), (.050, .040, .064))) - .006); g = c.eli((0, -.232, .085), (.027, .022, .040)); d = E_(d, g); c.brasa = np.minimum(c.brasa, g - .003)      # coração em brasa
    for ps, r in (([(.050, -.30, .09), (.12, -.26, .15), (.22, -.20, .16), (.29, -.10, .20)], .0075), ([(.045, -.30, .06), (.11, -.27, .055), (.20, -.20, .075), (.28, -.08, .06)], .0075), ([(.03, -.28, .02), (.07, -.25, -.06), (.05, -.22, -.15)], .006)):
        L = np.sqrt(np.minimum.reduce([c.cap(np.array(a), np.array(b), 0, 0, True, (1, .12)) for a, b in zip(ps, ps[1:])]) ** 2) - r; d = fenda(c, d, np.where(c.Y < .02, L, 9.))
    for z, y, k in ((.27, .17, .11), (.17, .20, .13), (.07, .20, .12), (-.03, .17, .10)): d = uni(d, c.cap((0, y - .02, z), (0, y + k, z + k * .55), .026, .002), .02)      # espinhos da coluna
    g0 = c.eli((0, .015, .30), (.150, .135, .20)); an = np.abs(g0) - .013; al = .385 + .05 * np.clip(c.Y / .1, -1, 1) - .30 * np.clip(-c.Y - .02, 0, 1); d = E_(d, np.maximum(np.maximum(an, c.Z - al), -(c.Z - .23)))      # gola alta
    c.friso = np.minimum(c.friso, np.where(np.abs(an) < .02, np.abs(c.Z - al + .010) - .010, 9.))
    c.grava("peito", d)
@peca
def ventre():
    c = Campo((-.30, -.27, -.26), (.30, .27, .20)); t = uni(c.eli((0, .01, .08), (.205, .145, .20)), c.eli((0, .01, -.09), (.235, .165, .12)), .05); d = t
    for i in range(4): z = .12 - i * .052; d = E_(d, placa(c, t, np.maximum(c.Z - z - .10 * c.M ** 2 * 6, -(c.Z - z + .072)), .012 + .003 * i, .007, .004))
    ci = np.abs(c.Z + .085 + .03 * np.clip(-c.Y, 0, 1)) - .030; d = E_(d, np.maximum(t - .030, ci)); c.friso = np.minimum(c.friso, np.where(np.abs(t - .030) < .012, .022 - np.abs(c.Z + .085), 9.))       # cinto
    f = c.eli((0, -.205, -.090), (.062, .040, .070)); f = uni(f, c.eli((0, -.215, -.145), (.036, .028, .036)), .02); f = tira(f, c.eli((.024, -.245, -.090), (.016, .022, .013)), .004); f = tira(f, c.cap((0, -.246, -.112), (0, -.240, -.124), .006), .004); d = E_(d, f)       # fivela de caveira
    d = E_(d, c.curva([(.045, -.205, -.050), (.10, -.24, -.035), (.12, -.24, .03)], .017, .002)); c.brasa = np.minimum(c.brasa, c.eli((.024, -.232, -.090), (.014, .018, .011))); c.friso = np.minimum(c.friso, f + .002)
    c.grava("ventre", d)
def escarcela(nome, y0):
    @peca
    def f():
        c = Campo((-.12, -.10, -.40), (.12, .10, .06), .0048); b = c.eli((0, .05, -.16), (.125, .095, .30), False); d = np.full(c.X.shape, 9.)
        for i in range(3): z = .03 - i * .095; w = .098 - .012 * i; d = E_(d, placa(c, b, np.maximum(np.maximum(c.Z - z, -(c.Z - z + .135 + (.05 if i == 2 else .02) * (1 - (c.M / w) ** 2))), np.maximum(c.M - w, c.Y - .02)), .008 + .006 * (2 - i), .010))
        c.grava(nome, d)
    f.__name__ = nome; PECAS[nome] = f; PECAS.pop("f", None)
escarcela("escarcela", 0)
@peca
def coxa():
    c = Campo((-.19, -.20, -.66), (.19, .20, .14)); t = uni(c.cap((0, 0, 0), (0, .0, -.54), .135, .088, False), c.eli((0, -.03, -.16), (.125, .125, .22), False), .05); d = t
    d = E_(d, placa(c, t, np.maximum(np.maximum(c.Z + .06, -(c.Z + .40 + .10 * c.M / .1 * .3)), c.Y - .02), .018)); d = E_(d, placa(c, t, np.maximum(np.maximum(c.Z + .36, -(c.Z + .50)), c.Y - .03), .012, .010))
    d = fenda(c, d, np.where(c.Y < 0, c.cap((0, -.16, -.12), (0, -.14, -.36), .008, .003, False, (1, .15)), 9.))
    j = c.eli((0, -.045, -.575), (.095, .092, .090), False); j = np.maximum(j, c.Y - .035); d = E_(d, j); c.friso = np.minimum(c.friso, np.where(np.abs(j) < .01, np.abs(np.sqrt(c.X ** 2 + (c.Z + .575) ** 2) - .062) - .007, 9.)); d = E_(d, c.curva([(0, -.10, -.575), (0, -.20, -.57), (0, -.235, -.49)], .034, .002, False))       # joelheira com chifre
    c.grava("coxa", d)
@peca
def canela():
    c = Campo((-.17, -.22, -.62), (.17, .24, .08)); t = uni(c.cap((0, 0, 0), (0, .0, -.52), .078, .062, False), c.eli((0, .045, -.15), (.085, .085, .17), False), .04); d = t
    d = E_(d, placa(c, t, np.maximum(np.maximum(c.Z + .07, -(c.Z + .50)), c.Y - .045), .020)); d = uni(d, c.linha([(0, -.10, -.07), (0, -.115, -.20), (0, -.095, -.48)], [.012, .018, .008], False), .015)
    for x in (.055,): d = fenda(c, d, np.where(c.Y < 0, c.linha([(x, -.09, -.13), (x + .01, -.08, -.26), (x - .02, -.09, -.42)], [.003, .007, .003], True, (1, .15)), 9.))
    d = espinho(c, d, (0, .08, -.12), (0, .20, -.05), .024, False); c.friso = np.minimum(c.friso, np.where(np.abs(t - .02) < .016, np.abs(c.Z + .475) - .012, 9.)); c.grava("canela", d)
@peca
def pe():
    c = Campo((-.16, -.36, -.12), (.16, .20, .14)); d = uni(c.cap((0, .02, .03), (0, -.10, -.03), .075, .068, False), c.eli((0, .06, -.05), (.066, .080, .055), False), .03)
    for i in range(3): y = -.035 - i * .050; b = c.eli((0, -.10, -.075), (.098 - .004 * i, .17, .105 - .012 * i), False); d = E_(d, np.maximum(np.maximum(b - .008 + .004 * i, c.Y - y), -(c.Y - y + .085))); c.friso = np.minimum(c.friso, np.where(np.abs(b - .008 + .004 * i) < .01, np.abs(c.Y - y + .010) - .007, 9.))
    for x, y in ((0, -.33), (.062, -.295)): g = c.curva([(x, -.17, -.055), (x * 1.15, (y - .17) / 2 - .02, -.015), (x * 1.3, y, -.098)], .036, .003); c.carne = np.minimum(c.carne, g); d = E_(d, g)      # garras
    d = np.maximum(d, -(c.Z + .10)); c.grava("pe", d)
@peca
def braco():
    c = Campo((-.15, -.15, -.12), (.15, .15, .52)); t = uni(c.cap((0, 0, 0), (0, 0, .40), .092, .070, False), c.eli((0, -.02, .16), (.095, .098, .15), False), .04); d = t
    for i in range(4): z = .14 + i * .062; d = E_(d, placa(c, t, np.maximum(z - c.Z, c.Z - z - .078), .016 - .003 * i, .008, .005))
    j = c.eli((0, .02, .415), (.080, .085, .075), False); d = E_(d, j); d = E_(d, c.curva([(0, .07, .415), (0, .14, .42), (0, .17, .36)], .030, .002, False)); c.friso = np.minimum(c.friso, np.where(np.abs(j) < .01, np.abs(c.Z - .415) - .010, 9.)); c.grava("braco", d)
@peca
def ombro():                                                         # ombreira: +X para fora, três lâminas e chifres
    c = Campo((-.26, -.28, -.24), (.42, .28, .40)); d = np.full(c.X.shape, 9.); g = lambda a, b, r1, r2: c.curva([a, tuple((np.array(a) + np.array(b)) / 2 + np.array((.05, 0, -.03))), b], r1, r2, False)
    for i, (cx, cz, r, z0) in enumerate(((.02, .0, (.205, .205, .185), -.045), (.045, -.055, (.195, .190, .170), -.085), (.065, -.11, (.178, .172, .155), -.13))):
        b = c.eli((cx, 0, cz), r, False); s = np.abs(b) - .010; lim = -(c.Z - cz + .015 + .10 * (c.X - cx) + .03 * np.cos(c.Y * 34) * (i == 2)); re = np.maximum(lim, -(c.X + .13)); q = np.maximum(s, re); d = E_(d, q); c.friso = np.minimum(c.friso, np.where(np.abs(s) < .012, np.abs(re + .013) - .010, 9.))
    d = E_(d, uni(d, g((.13, -.06, .13), (.34, -.09, .345), .050, .003), .02)); d = E_(d, uni(d, g((.17, .06, .08), (.39, .10, .20), .042, .003), .02)); d = E_(d, uni(d, g((.03, .04, .17), (.12, .07, .37), .042, .003), .02))
    for a in (-.62, .0, .62): d = fenda(c, d, np.where(c.Z > -.01, np.abs(np.arctan2(c.Y, c.X + .10) - a) * np.hypot(c.Y, c.X + .10) - .0065 + .02 * np.clip(np.abs(c.X - .12) - .07, 0, 1), 9.))
    c.grava("ombro", d)
@peca
def ante():
    c = Campo((-.17, -.17, -.06), (.17, .20, .44)); t = uni(c.cap((0, 0, 0), (0, 0, .36), .066, .052, False), c.eli((0, 0, .12), (.078, .074, .13), False), .03); d = t; cu = np.sqrt(c.X ** 2 + c.Y ** 2) - (.088 - .055 * np.clip((c.Z - .04) / .30, 0, 1) + .010)
    d = E_(d, placa(c, cu, np.maximum(.045 - c.Z, c.Z - .345), .006, .012, .008))
    for z, k in ((.10, .13), (.18, .11), (.26, .085)): d = E_(d, c.curva([(0, .06, z), (0, .10 + k * .5, z - .01), (0, .08 + k * .8, z - .09)], .022, .002, False, 14, (0, 1.7)))       # lâminas do cotovelo
    d = fenda(c, d, np.where(c.Y < 0, c.cap((0, -.09, .09), (0, -.07, .30), .007, .003, False, (1, .15)), 9.)); c.grava("ante", d)
def mao(nome, aberta):
    @peca
    def f():
        c = Campo((-.15, -.20, -.14), (.15, .16, .14), .0036); d = uni(c.cap((.0, .10, 0), (.018, .055, 0), .040, .046, False), c.eli((.034, .010, 0), (.026, .058, .056), False), .02); q = np.maximum(c.eli((.050, .020, 0), (.022, .055, .052), False), -9); d = E_(d, q); c.friso = np.minimum(c.friso, np.abs(c.Y - .062) - .007 + np.where(np.abs(d) < .02, 0, 9))
        for k in range(4):
            z = .042 - k * .028; e = 1 - .08 * abs(k - 1.3)
            P = [(.040, -.035, z), (.036, -.092 * e, z * 1.25), (.004, -.135 * e, z * 1.5), (-.040, -.168 * e, z * 1.65)] if aberta else [(.036, -.030, z), (.012, -.056 * e, z), (-.030, -.044 * e, z), (-.046, -.004, z)]
            g = c.linha(P[:3], [.0170, .0155, .0135], False); d = uni(d, g, .006); u = c.cap(P[2], P[3], .0135, .002, False); d = E_(d, u); c.carne = np.minimum(c.carne, u + .001)
        P = [(.020, .040, .050), (-.018, .005, .078), (-.045, -.035, .088), (-.062, -.075, .075)] if aberta else [(.018, .035, .050), (-.020, -.005, .062), (-.020, -.045, .060), (.010, -.066, .050)]
        d = uni(d, c.linha(P[:3], [.021, .018, .014], False), .008); u = c.cap(P[2], P[3], .014, .002, False); d = E_(d, u); c.carne = np.minimum(c.carne, u + .001); c.grava(nome, d, .0006)
    f.__name__ = nome; PECAS[nome] = f; PECAS.pop("f", None)
mao("mao_d", False); mao("mao_e", True)
@peca
def cabeca():                                                        # rosto de demônio, meio caveira; o elmo é a coroa de placas em volta
    c = Campo((-.19, -.24, -.26), (.19, .20, .26), .0036); d = c.eli((0, .02, .055), (.098, .118, .105)); d = uni(d, c.eli((0, -.065, .030), (.072, .055, .065)), .03)
    d = uni(d, c.linha([(0, -.112, .020), (.040, -.112, .040), (.095, -.060, .085)], [.018, .019, .012]), .012); d = uni(d, c.linha([(.035, -.095, -.045), (.085, -.045, -.020), (.100, .01, .0)], [.015, .017, .012]), .014); d = uni(d, c.eli((0, -.085, -.055), (.040, .040, .036)), .016)
    d = uni(d, c.linha([(0, -.118, .030), (0, -.128, -.012)], [.012, .009]), .010); d = tira(d, c.linha([(.026, -.128, .000), (.066, -.098, .020)], [.013, .015]), .007); d = tira(d, c.cap((.005, -.135, -.026), (.013, -.128, -.046), .005, .009), .005); d = tira(d, c.eli((.074, -.055, -.062), (.020, .034, .020)), .012)
    j = c.linha([(.088, .005, -.045), (.070, -.035, -.122), (.022, -.105, -.150)], [.016, .018, .021]); j = uni(j, c.cap((0, -.112, -.150), (0, -.118, -.190), .022, .005), .015); j = uni(j, c.curva([(.070, -.03, -.125), (.095, -.02, -.16), (.090, -.045, -.205)], .015, .002), .01); d = E_(d, j); c.carne = d - .0
    b = c.eli((0, -.055, -.095), (.045, .045, .040)); d = E_(d, b); c.brasa = np.minimum(c.brasa, b + .004)                                     # goela em brasa
    for i in range(5): x = .007 + i * .0125; y = -.122 + 6.5 * x * x; k = 1.75 if i == 2 else 1.; d = E_(d, c.cap((x, y, -.078), (x, y - .004, -.078 - .024 * k), .0072, .0015)); d = E_(d, c.cap((x + .005, y + .008, -.138), (x + .005, y + .004, -.138 + .022 * (1.5 if i == 1 else 1)), .0070, .0015))
    o = c.linha([(.030, -.106, .002), (.060, -.086, .016)], [.009, .010]); d = E_(d, o); c.brasa = np.minimum(c.brasa, o - .002)
    cr = c.eli((0, .025, .055), (.118, .135, .128)); re = np.maximum(-(c.Z - .062 - .10 * c.M * 0 + .30 * np.clip(c.Y + .02, -.2, .3) - .030 * np.exp(-(c.M / .03) ** 2) * 0), -9 * np.ones_like(c.Z)); re = np.maximum(re, -9); q = np.maximum(np.abs(cr) - .009, re); d = E_(d, q); c.carne = np.where(np.abs(q) < np.abs(c.carne) , 9., c.carne)      # elmo aberto
    c.friso = np.minimum(c.friso, np.where(np.abs(cr) < .014, np.abs(re + .012) - .010, 9.)); d = E_(d, c.curva([(0, -.105, .105), (0, -.150, .15), (0, -.115, .245)], .024, .002))
    for x, y, z in ((.045, -.085, .232), (.085, -.02, .225), (.090, .06, .215), (.045, .11, .215)): e = c.cap((x, y * .85, .125), (x * 1.18, y * 1.25, z), .018, .002, True); d = E_(d, e); c.friso = np.minimum(c.friso, e + .001)       # pontas da coroa
    d = E_(d, c.linha([(.105, .0, .03), (.108, -.045, -.05), (.080, -.085, -.10)], [.020, .017, .003], True, (0, 1.5))); c.grava("cabeca", d, .0007)
for n, f in list(PECAS.items()):
    if SO is None or n in SO: f()
