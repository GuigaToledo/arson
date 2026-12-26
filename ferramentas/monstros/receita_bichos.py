# Bichos sem forma de gente: aranha de rosto humano, naja de espinhos, morcego de boca aberta, verme de anel e as gosmas.
from kit import *
from receita_feras import pelagem, tubo4
from receita_mortos import m_osso
def pesa(m, o, pares):
    """pesos ao longo de uma cadeia: pares = [(junta, ponto)...] em ordem"""
    L = list(m.J); P = np.array([p for _, p in pares], float); v = o["v"]; D = np.linalg.norm(v[:, None] - P[None], axis=2); W = np.exp(-(D / (D.min(1)[:, None] + .035)) ** 2 * 1.6); W /= W.sum(1)[:, None]; o["W"] = np.zeros((len(v), len(L)))
    for i, (n, _) in enumerate(pares): o["W"][:, L.index(n)] += W[:, i]
def lado(n, s): return n + (".e" if s > 0 else ".d")
def aranha():
    from receita_gente import rosto
    m = Monstro(); m.quadro, m.sombra, m.fator, m.alta = 3.7, [46, 20], 1.20, 170; z0 = .46; m.junta("corpo", (0, 0, z0)); m.junta("abd", (0, .16, z0 + .02), "corpo"); m.junta("cabeca", (0, -.20, z0 + .02), "corpo"); m.junta("queixo", (0, -.24, z0), "cabeca"); PT = []
    for i, (yb, yk, ya, yt, xk, xt) in enumerate(((-.14, -.34, -.62, -.80, .30, .42), (-.05, -.16, -.30, -.38, .42, .74), (.04, .10, .22, .30, .42, .76), (.12, .34, .66, .88, .32, .50))): b = (.09, yb, z0); k_ = (xk, yk, z0 + .34); a = (xk + (xt - xk) * .62, ya, .24); t_ = (xt, yt, .0); PT.append((b, k_, a, t_)); m.par("pa%d" % i, b, "corpo"); m.par("pb%d" % i, k_, "pa%d" % i); m.par("pc%d" % i, a, "pb%d" % i)
    P = pele("aran", "#3a2c2c", "#120b0c", "#6b5450", manchas="#5a1a16", esc=12, rug=.5, umido=.1); PR = pele("rostoA", "#b09a8c", "#5c423e", "#d6c4b6", manchas="#7a3f44", veias="#5a3f5c", rug=.45, umido=.15); c = Campo((-.40, -.34, .10), (.40, .92, .98), .0085); k = c; co = une(.04, k.eli((0, .0, z0 + .02), (.150, .20, .095)), k.eli((0, -.16, z0 + .03), (.10, .10, .085))); ab = une(.05, k.eli((0, .46, z0 + .13), (.255, .31, .225)), k.eli((0, .76, z0 + .04), (.10, .11, .09)), k.cap((0, .14, z0 + .02), (0, .26, z0 + .06), .06, .09)); d = uni(co, ab, .02)
    for i in range(9): a = i * .7; d = uni(d, k.eli((.17 * cos(a), .46 + .20 * sin(a), z0 + .31 - .03 * abs(sin(a))), (.035,) * 3), .02)
    m.peca(c, d, P, {"corpo": ((0, -.2, z0), (0, .10, z0), .12), "abd": ((0, .30, z0 + .1), (0, .8, z0 + .06), .2)}, amassa=.007, esc=16, macio=.03); PC = ("#4a3a38", "#140d0d", "#7d6660"); pelagem(m, 0, 5200, .075, PC, larg=.0055, cai=.2); caras = [((.0, .40, z0 + .345), 1.05), ((.145, .58, z0 + .27), .7), ((-.15, .30, z0 + .29), .75)]
    # rostos gritando presos dentro do abdômen
    for (o, e) in caras:
        i0 = len(m.pecas); c2 = Campo((-.10, -.12, -.09), (.10, .12, .10), .0045); q = c2; f = q.eli((0, 0, -.035), (.066, .088, .062)); f = uni(f, q.linha([(0, -.02, .02), (0, .024, .034)], [.007, .012]), .012); f = tira(f, q.eli((.026, -.026, .020), (.018, .014, .020)), .006); f = tira(f, q.eli((0, .056, .010), (.022, .026, .03)), .006); m.peca(c2, f, PR, preso="abd", amassa=.002, ferida=lambda v: np.clip(1.3 - np.min([np.linalg.norm((v - a_) / (.02, .02, .03), axis=1) for a_ in ((.026, -.026, .015), (-.026, -.026, .015), (0, .056, .0))], 0), 0, 1)); leva(m, i0, (0, 0, 0), o, e)
    for i, (b, k_, a, t_) in enumerate(PT):
        c3 = Campo((.03, min(b[1], t_[1]) - .08, -.01), (.84, max(b[1], t_[1]) + .08, .92), .0072); q = c3; le = une(.012, q.linha([b, k_], [.040, .026]), q.linha([k_, np.array(k_) * .45 + np.array(a) * .55, a], [.028, .032, .019]), q.linha([a, t_], [.019, .0045]), q.eli(k_, (.034,) * 3), q.eli(a, (.024,) * 3)); SG = {"pa%d" % i: (b, k_, .03), "pb%d" % i: (k_, a, .03), "pc%d" % i: (a, t_, .02)}; v, f = c3.malha(le)
        for s in (1, -1):
            m.liga(v * (s, 1, 1), f if s > 0 else f[:, ::-1], P, segs={lado(n, s): (E3(g[0], s), E3(g[1], s), g[2]) for n, g in SG.items()}, amassa=.003, esc=26); pelagem(m, len(m.pecas) - 1, 620, .055, PC, larg=.0042, cai=.2, seed=i + (9 if s > 0 else 0)); bs = np.array(E3(t_, s))
    rosto(m, PR, (0, -.30, z0 + .075), 1.12, magro=1., careta=1., olhos=(0, 0), orelha=False, fer=lambda v: np.clip((ruido(v, 22, 5) - .3) * 5, 0, .8)); OL = liso("olhoA", "#1a0204", .04, coat=1., cor2="#5a0a0c", esc=60); c4 = Campo((-.12, -.46, z0), (.12, -.26, z0 + .24), .004)
    for x, y, z, r in ((.032, -.388, .083, .0165), (.066, -.352, .098, .0125), (.022, -.392, .128, .0120), (.050, -.372, .140, .0100)): m.peca(c4, c4.eli((x, y, z0 + z), (r,) * 3), OL, preso="cabeca", amassa=0)
    U = liso("quelic", "#140b0a", .15, coat=.8, cor2="#3a1410")
    for s in (1, -1): haste(m, bezier([(s * .050, -.33, z0 - .01), (s * .095, -.44, z0 + .01), (s * .065, -.50, z0 - .08), (s * .015, -.46, z0 - .17)], 14), np.concatenate([np.linspace(.024, .028, 5), np.linspace(.024, .001, 9)]), U, "queixo", 9, .04)
    B = {"corpo": (0, 0, 0), "abd": (4, 0, 0), "cabeca": (-16, 0, 0), "queixo": (6, 0, 0)}
    def pata(r, i, s, ergue, gira, dobra=0): r[lado("pa%d" % i, s)] = (0, -s * ergue, s * gira); r[lado("pb%d" % i, s)] = (0, s * dobra, 0)
    def pose(an, u):
        w = 2 * pi * u; r = dict(B)
        if an == "idle": r["abd"] = (4 + 3 * sin(w), 0, 3 * cos(w)); r["cabeca"] = (-16 + 3 * sin(w), 0, 9 * cos(w)); r["queixo"] = (6 + 12 * max(0, sin(2 * w)), 0, 0); [pata(r, i, s, 3 * sin(w + i), 0) for i in range(4) for s in (1, -1)]; pata(r, 0, 1, 22 * max(0, sin(w)), 6 * sin(w)); return r
        if an == "walk":
            for i in range(4):
                for s in (1, -1): f = w + pi * ((i + (s > 0)) % 2); pata(r, i, s, 20 * max(0, cos(f)), 17 * sin(f), 12 * max(0, cos(f)))
            r["corpo"] = (0, 2 * sin(2 * w), 3 * sin(w)); r["abd"] = (4, 0, -5 * sin(w)); r["queixo"] = (10, 0, 0); return r
        er = soma(B, corpo=(-24, 0, 0), cabeca=(-8, 0, 0), queixo=(28, 0, 0), raiz=(0, .08, .05)); [pata(er, i, s, 46 if i == 0 else 8, 12 if i == 0 else 0, -10 if i == 0 else 0) for i in range(4) for s in (1, -1)]; [er.__setitem__(lado("pa%d" % i, s), (24, -s * 6, 0)) for i in (2, 3) for s in (1, -1)]; bo = soma(B, corpo=(10, 0, 0), cabeca=(-14, 0, 0), queixo=(-6, 0, 0), raiz=(0, -.26, 0)); [pata(bo, i, s, 4, (26 if i < 2 else -14)) for i in range(4) for s in (1, -1)]
        if an == "punch": return chaves([(0, B), (.35, er), (.58, bo), (.72, bo), (1, B)], u)
        if an == "kick": v_ = dict(bo); v_.update(raiz=(0, -.34, .42), chao=False); return chaves([(0, B), (.3, soma(B, raiz=(0, .08, -.02), abd=(-10, 0, 0))), (.55, v_), (.75, bo), (1, B)], u)
        if an == "cast": a_ = soma(B, corpo=(16, 0, 0), abd=(48, 0, 0), cabeca=(-26, 0, 0), queixo=(26, 0, 0)); return chaves([(0, B), (.45, a_), (.8, a_), (1, B)], u)
        if an == "damage": return mist(B, soma(B, corpo=(-10, 8, 10), cabeca=(-10, 0, 20), queixo=(26, 0, 0), raiz=(0, .08, 0)), .5 + .5 * (1 - u))
        f = dict(corpo=(0, 172, 0), abd=(12, 0, 0), cabeca=(-20, 0, 0), queixo=(26, 0, 0)); [f.update({lado("pa%d" % i, s): (0, -s * 48, 0), lado("pb%d" % i, s): (0, s * 62, 0)}) for i in range(4) for s in (1, -1)]; t_ = soma(B, corpo=(-16, 60, 0), queixo=(20, 0, 0), raiz=(0, 0, .2)); return chaves([(0, B), (.35, t_), (.75, f), (1, f)], u)
    m.pose = pose; return m
def cobra():
    m = Monstro(); m.quadro, m.sombra, m.fator, m.alta = 4.1, [34, 16], 1.22, 170; tr = [(0, .10, .115), (.17, .26, .10), (.20, .46, .092), (.0, .58, .085), (-.21, .68, .075), (-.18, .88, .062), (.02, .98, .048), (.18, 1.06, .034), (.20, 1.22, .020)]; fr = [(0, .10, .115), (0, .02, .30), (0, .04, .54), (0, .02, .76), (0, -.06, .93)]; m.junta("base", fr[0]); pai = "base"
    for i in range(1, 8): m.junta("t%d" % i, tr[i - 0 if i < 8 else 7], pai); pai = "t%d" % i
    pai = "base"
    for i in range(1, 4): m.junta("n%d" % i, fr[i], pai); pai = "n%d" % i
    m.junta("cabeca", (0, -.06, .95), "n3"); m.junta("queixo", (0, -.10, .97), "cabeca"); c = Campo((-.40, -.24, -.02), (.40, 1.30, 1.12), .0095); k = c; ptr = bezier_c(tr, 34); rt = np.interp(np.linspace(0, 1, 34), [0, .15, .6, 1], [.112, .108, .078, .012]); cauda = k.linha(ptr, rt, False); pf = bezier_c(fr, 18); fre = k.linha(pf, np.interp(np.linspace(0, 1, 18), [0, .5, 1], [.115, .090, .062]), False)
    ca = une(.03, k.eli((0, .005, .76), (.225, .042, .175)), k.eli((0, .01, .60), (.14, .05, .16))); ca = np.maximum(ca, -k.eli((0, -.075, .75), (.20, .055, .16))); 
    for i in range(6): z = .62 + i * .052; ca = uni(ca, k.linha([(.03, .02, z - .02), (.12, .0, z + .02), (.205 - .02 * abs(i - 3), .005, z + .015)], [.013, .010, .006]), .010)
    d = uni(uni(cauda, fre, .03), ca, .04); an = np.sin(k.X * 105 + k.Z * 105) * np.sin(k.Y * 105 - k.X * 40 + k.Z * 60); d = d - .0035 * an; P = pele("cobra", "#4a4a30", "#17170d", "#8a8450", manchas="#5a1c14", esc=7, rug=.32, umido=.2, sss=.05); m.peca(c, d, P, preso="base", amassa=.003, esc=20); cad = [("base", tr[0])] + [("t%d" % i, (np.array(tr[i]) + tr[i + 1]) / 2) for i in range(1, 8)] + [("n1", (0, .03, .42)), ("n2", (0, .03, .65)), ("n3", (0, -.01, .85))]; pesa(m, m.pecas[-1], cad); VE = pele("ventreC", "#a08c5e", "#4f3f22", "#c9b98a", esc=14, rug=.4, umido=.15, sss=.15); c1 = Campo((-.12, -.18, .10), (.12, .06, .96), .0062); f2 = c1.linha([(0, .06, .12), (0, -.03, .30), (0, -.012, .54), (0, -.028, .76), (0, -.085, .92)], [.070, .076, .068, .058, .045], False); m.peca(c1, f2 - .006 * np.abs(np.sin(c1.Z * 75)), VE, preso="n1", amassa=.001); pesa(m, m.pecas[-1], [("base", (0, .06, .12)), ("n1", (0, 0, .42)), ("n2", (0, 0, .65)), ("n3", (0, -.03, .85))]); O = m_osso("ossoCo", "#a89468", "#3f2f1a", "#cdbb8c", "#4a1c12")
    for i in range(16): p = np.array(pf[-1 - i] if i < 14 else pf[2]) + (0, .075 + .02 * (i > 6), .0); m.liga(*tubo4z(p, p + (0, .13 - .004 * i, .06), .018), O, preso="n1"); pesa(m, m.pecas[-1], cad)
    for i in range(3, 28, 2): p = np.array(ptr[i]) + (0, 0, rt[i] * .8); m.liga(*tubo4(p, p + (0, .04, .11 * rt[i] / .09), .016), O, preso="base"); pesa(m, m.pecas[-1], cad)
    # cabeça larga, sem pele no focinho, quatro presas e olhos de fenda
    o = np.array((0, -.16, 1.0)); c2 = Campo(o + (-.16, -.26, -.18), o + (.16, .18, .14), .0048); k = c2; Q = lambda x, y, z: o + (x, y, z); h = une(.03, k.eli(Q(0, .05, .01), (.098, .105, .052)), k.eli(Q(.055, .05, .0), (.056, .085, .046)), k.eli(Q(0, -.09, .005), (.066, .10, .038))); h = uni(h, k.linha([Q(.028, -.10, .035), Q(.066, -.02, .052), Q(.075, .05, .040)], [.013, .020, .014]), .012); h = tira(h, k.eli(Q(.070, -.030, .024), (.018, .024, .014)), .005); h = tira(h, k.eli(Q(.022, -.178, .018), (.006, .012, .006)), .003); h = np.maximum(h, -k.eli(Q(0, -.06, -.045), (.066, .13, .028))); sc = .0022 * np.sin(k.X * 150) * np.sin(k.Y * 150); m.peca(c2, h - sc, P, preso="cabeca", amassa=.001); j = une(.02, k.linha([Q(.076, .06, -.040), Q(.058, -.06, -.075), Q(0, -.155, -.085)], [.022, .019, .017]), k.eli(Q(0, -.03, -.078), (.055, .10, .014))); m.peca(c2, j - sc, P, preso="queixo", amassa=.001); m.peca(c2, k.eli(Q(0, -.03, -.058), (.050, .10, .014)), pele("bocaC", "#8a3a44", "#4a1218", "#b86a6a", rug=.15, umido=.7, sss=.2), preso="queixo", amassa=.002); DE = liso("presaC", "#d8c890", .15, cor2="#8a6a2c", esc=30, coat=.7)
    for x, y, L in ((.032, -.135, .105), (.054, -.080, .060)): m.peca(c2, k.curva([Q(x, y, -.015), Q(x * 1.1, y - .028, -.015 - L * .5), Q(x, y + .006, -.015 - L)], .0095, .001), DE, preso="cabeca", amassa=0)
    dentes(m, c2, Q(0, 0, 0), .058, .130, -.078, 12, (.010, .018), .005, DE, "queixo", sinal=1, abre=1.3, torto=.002); m.peca(c2, k.eli(Q(.0705, -.034, .024), (.0155,) * 3), liso("olhoC", "#e0a018", .06, luz=.7, cor2="#8a3a04", esc=80, coat=1.), preso="cabeca", amassa=0); m.peca(c2, k.eli(Q(.0800, -.0450, .025), (.0035, .006, .0115)), liso("pupC", "#040202", .1), preso="cabeca", amassa=0); LG = liso("linguaC", "#5a0f1a", .2, coat=.6); [haste(m, bezier([Q(0, -.10, -.055), Q(0, -.24, -.06), Q(s * .012, -.31, -.05), Q(s * .040, -.36, -.075)], 10), np.linspace(.007, .0015, 10), LG, "queixo", 5) for s in (1, -1)]
    for s in (1, -1):
        for i, (y, z, L) in enumerate(((.02, .045, .13), (.08, .040, .17), (.12, .01, .15), (.12, -.03, .11))): p = Q(s * .085, y, z); haste(m, bezier([p, p + (s * L * .5, L * .4, L * .35), p + (s * L * .8, L * 1.1, L * .5)], 7), np.linspace(.013, .001, 7), O, "cabeca", 6, .05)
    B = {"base": (0, 0, 0), "n1": (4, 0, 0), "n2": (6, 0, 0), "n3": (-4, 0, 0), "cabeca": (2, 0, 0), "queixo": (16, 0, 0)}
    def pose(an, u):
        w = 2 * pi * u; r = dict(B); g = {"idle": 4, "walk": 13}.get(an, 3)
        for i in range(1, 8): r["t%d" % i] = (0, 0, g * sin(w - i * .95))
        if an in ("idle", "walk"): r["n1"] = (4 + 2 * sin(w), 5 * sin(w), 0); r["n2"] = (6, -4 * sin(w + .6), 0); r["n3"] = (-4 - 3 * sin(w), 0, 0); r["cabeca"] = (2 + 2 * sin(w), 0, 7 * cos(w)); r["queixo"] = (12 + 8 * sin(w), 0, 0); r["raiz"] = (.03 * sin(w) if an == "walk" else 0, 0, 0); return r
        tras = soma(r, n1=(-22, 0, 0), n2=(-16, 0, 0), n3=(22, 0, 0), cabeca=(14, 0, 0), queixo=(20, 0, 0)); bote = soma(r, n1=(38, 0, 0), n2=(22, 0, 0), n3=(-16, 0, 0), cabeca=(-36, 0, 0), queixo=(34, 0, 0), raiz=(0, -.12, 0))
        if an == "punch": return chaves([(0, r), (.36, tras), (.54, bote), (.68, soma(bote, queixo=(-34, 0, 0))), (1, r)], u)
        if an == "kick": a_ = soma(tras, n1=(0, 26, 0), n2=(0, 14, 0)); b_ = soma(bote, n1=(-8, -34, 0), n2=(0, -20, 0)); return chaves([(0, r), (.36, a_), (.56, b_), (.72, b_), (1, r)], u)
        if an == "cast": a_ = soma(tras, n1=(6, 0, 0), cabeca=(-10, 0, 0)); b_ = soma(r, n1=(10, 0, 0), n3=(8, 0, 0), cabeca=(-12, 0, 0), queixo=(38, 0, 0)); return chaves([(0, r), (.4, a_), (.6, b_), (.85, b_), (1, r)], u)
        if an == "damage": return mist(r, soma(r, n1=(-14, 14, 0), n2=(-10, 12, 0), cabeca=(-10, 0, 24), queixo=(26, 0, 0)), .5 + .5 * (1 - u))
        a_ = soma(r, n1=(-10, 24, 0), n2=(0, 30, 0), queixo=(20, 0, 0)); f = soma(r, n1=(20, 76, 0), n2=(6, 8, 0), n3=(20, 0, 0), cabeca=(-6, 60, 0), queixo=(26, 0, 0)); return chaves([(0, r), (.35, a_), (.75, f), (1, f)], u)
    m.pose = pose; return m
def bezier_c(ps, n):
    """linha suave que passa por todos os pontos (Catmull-Rom)"""
    P = np.array([ps[0]] + list(ps) + [ps[-1]], float); r = []
    for t in np.linspace(0, len(ps) - 1 - 1e-6, n): i = int(t); f = t - i; a, b, c, d = P[i:i + 4]; r.append(.5 * (2 * b + (c - a) * f + (2 * a - 5 * b + 4 * c - d) * f * f + (3 * b - a - 3 * c + d) * f ** 3))
    return r
def tubo4z(a, b, r): a, b = np.array(a, float), np.array(b, float); return np.array([a + (r * cos(w), 0, r * 1.4 * sin(w)) for w in np.linspace(0, 2 * pi, 7, endpoint=False)] + [b]), np.array([(i, 7, (i + 1) % 7) for i in range(7)] + [(0, i, i + 1) for i in range(1, 6)])
def morcego():
    m = Monstro(); m.quadro, m.sombra, m.fator, m.alta = 3.9, [26, 11], 1.10, 170; Z = .95; m.junta("corpo", (0, .03, Z)); m.junta("cabeca", (0, -.06, Z + .17), "corpo"); m.junta("queixo", (0, -.12, Z + .16), "cabeca"); om, co, pu = (.10, .02, Z + .12), (.34, .06, Z + .34), (.60, -.02, Z + .26); m.par("a1", om, "corpo"); m.par("a2", co, "a1"); m.par("a3", pu, "a2"); m.par("p1", (.05, -.20, Z + .20), "cabeca"); m.par("p2", (.05, -.20, Z + .15), "cabeca"); m.par("perna", (.055, .08, Z - .15), "corpo"); P = pele("morc", "#4a3434", "#170e10", "#84605a", manchas="#6a1f1c", veias="#6a2a30", esc=10, rug=.45, umido=.2); c = Campo((-.24, -.30, Z - .40), (.24, .28, Z + .36), .0062); k = c; d = une(.05, k.eli((0, .02, Z + .07), (.115, .10, .14)), k.eli((0, .04, Z - .08), (.080, .075, .12)), k.eli((.055, -.045, Z + .07), (.055, .04, .07)), k.linha([(0, .01, Z + .16), (0, -.10, Z + .19)], [.075, .066]))
    for i in range(5): d = tira(d, k.linha([(.02, -.055, Z - .02 - i * .028), (.085, -.01, Z - .005 - i * .030), (.07, .06, Z + .01 - i * .03)], .006), .008)
    m.peca(c, d, P, preso="corpo", amassa=.004, esc=24, ferida=lambda v: np.clip((ruido(v, 13, 6) - .42) * 6, 0, .8)); pesa(m, m.pecas[-1], [("corpo", (0, .03, Z - .05)), ("corpo", (0, .02, Z + .06)), ("cabeca", (0, -.12, Z + .21))]); pelagem(m, 0, 3200, .055, ("#3a2626", "#100809", "#6a4844"), lambda v: (v[:, 1] < -.03) & (v[:, 2] < Z + .02), larg=.0045, cai=.6); le = une(.012, k.linha([(.055, .06, Z - .14), (.095, .0, Z - .24), (.075, .08, Z - .33)], [.034, .020, .013])); un = np.full(k.X.shape, 9., "f4")
    for i in range(3): p = np.array((.075 + (i - 1) * .020, .055, Z - .35)); le = uni(le, k.linha([(.075, .08, Z - .33), p], [.012, .008]), .006); un = np.minimum(un, k.curva([p, p + (0, -.03, -.025), p + (0, -.015, -.06)], .0075, .001))
    espelha(m, c, le, P, "perna", amassa=.002); O = liso("garraM", "#1c1210", .2, cor2="#4a3020", coat=.5); espelha(m, c, un, O, "perna")
    # asas: braço, quatro dedos compridos e a pele esticada, rasgada, com veias
    tips = [(.66, -.06, Z + .52), (1.12, .02, Z + .30), (1.02, .10, Z - .14), (.70, .12, Z - .34)]; dedos = [bezier([pu, (np.array(pu) + t_) / 2 + (.06, 0, .07), t_], 9) for t_ in tips[1:]]; c2 = Campo((.06, -.12, Z - .40), (1.18, .20, Z + .58), .0085); q = c2; br = une(.014, q.linha([om, co], [.036, .020]), q.linha([co, pu], [.024, .016]), q.eli(co, (.026,) * 3), q.eli(pu, (.023,) * 3)); dd = np.full(q.X.shape, 9., "f4")
    for D_ in dedos: dd = np.minimum(dd, q.linha(D_, np.linspace(.013, .0045, 9)))
    v, f = c2.malha(uni(br, dd, .010)); cg = Campo((.52, -.14, Z + .22), (.74, .06, Z + .60), .005); v2, f2 = cg.malha(cg.curva([pu, (.62, -.05, Z + .42), (.66, -.11, Z + .50)], .015, .001)); 
    MB = pele("membrana", "#351517", "#140607", "#5e2c28", manchas="#160809", veias="#1c0708", esc=8, rug=.4, umido=.25, sss=.3); lin = [bezier([om, (.13, .06, Z - .02), (.09, .10, Z - .24)], 9)] + [dedos[2], dedos[1], dedos[0]]; cb = [np.array(om), np.array(pu)]; V, F = [], []; nu, nv = 13, 17; R = np.random.RandomState(3)
    for a in range(3):
        A, B_ = np.array(lin[a]), np.array(lin[a + 1]); A = np.array([np.array(A[0]) * 0 + A[int(round(i * 8 / 8))] for i in range(9)]); iA = np.array([np.interp(np.linspace(0, 8, nv), range(9), A[:, j]) for j in range(3)]).T; iB = np.array([np.interp(np.linspace(0, 8, nv), range(9), B_[:, j]) for j in range(3)]).T; b0 = len(V)
        for i in range(nu):
            t = i / (nu - 1); top = None
            for j in range(nv):
                s_ = j / (nv - 1); puxa = 1 - .30 * sin(pi * t) - (.05 * R.uniform(0, 1) if 0 < i < nu - 1 else 0); L_ = iA * (1 - t) + iB * t; p = np.array([np.interp(s_ * puxa, np.linspace(0, 1, nv), L_[:, z_]) for z_ in range(3)])
                if a == 0: cot = np.array(om) * (1 - t) + np.array(pu) * t + (0, .01, .11 * sin(pi * t)); p = p + (cot - L_[0]) * (1 - s_) ** 1.5
                p[1] += .055 * sin(pi * t) * sin(pi * s_) + .006 * sin(9 * t * 3 + 5 * s_); V.append(p)
        for i in range(nu - 1):
            for j in range(nv - 1):
                a_, b_, c_, d_ = b0 + i * nv + j, b0 + (i + 1) * nv + j, b0 + (i + 1) * nv + j + 1, b0 + i * nv + j + 1
                if not (R.rand() < .035 and j > 6): F += [(a_, b_, c_), (a_, c_, d_)]; continue
                # rasgo: buraco torto no meio do pedaço de pele (sem o pedaço inteiro, ficava um retângulo)
                n_ = 12; k0 = len(V); g = R.uniform(-.6, .6); beira = []
                for w in range(n_):
                    x, y = cos(2 * pi * w / n_ + .39), sin(2 * pi * w / n_ + .39); r_ = R.uniform(.26, .47); u_, w_ = .5 + r_ * x, .5 + r_ * (y * .8 + g * x * .5); w_ = min(.95, max(.05, w_)); V.append(V[a_] * (1 - u_) * (1 - w_) + V[b_] * u_ * (1 - w_) + V[c_] * u_ * w_ + V[d_] * (1 - u_) * w_); beira.append((u_, w_))
                cantos = [(d_, 0., 1.), (a_, 0., 0.), (b_, 1., 0.), (c_, 1., 1.)]; perto = [min(range(4), key=lambda q_: (cantos[q_][1] - u_) ** 2 + (cantos[q_][2] - w_) ** 2) for u_, w_ in beira]
                for w in range(n_):
                    w2 = (w + 1) % n_; F.append((cantos[perto[w]][0], k0 + w2, k0 + w))
                    if perto[w2] != perto[w]: F.append((cantos[perto[w]][0], cantos[perto[w2]][0], k0 + w2))
    V, F = np.array(V), np.array(F); cadA = [("a1", om), ("a1", (np.array(om) + co) / 2), ("a2", (np.array(co) + pu) / 2), ("a2", (.38, .09, Z)), ("a3", pu), ("a3", (.86, .02, Z + .32)), ("a3", (.86, .04, Z + .05)), ("a3", (.70, .08, Z - .15)), ("corpo", (.09, .10, Z - .20)), ("a1", (.16, .08, Z - .02))]
    for s in (1, -1):
        for v_, f_, mt, am in ((v, f, P, .002), (v2, f2, O, 0), (V, F, MB, 0)): m.liga(v_ * (s, 1, 1), f_ if s > 0 else f_[:, ::-1], mt, preso="corpo", amassa=am); pesa(m, m.pecas[-1], [((n if n == "corpo" else lado(n, s)), E3(p, s)) for n, p in cadA])
    # cabeça: orelhas enormes e focinho que abre em quatro pétalas cheias de dentes
    o = np.array((0, -.15, Z + .20)); c3 = Campo(o + (-.18, -.10, -.12), o + (.18, .16, .34), .0048); k = c3; Q = lambda x, y, z: o + (x, y, z); h = une(.02, k.eli(Q(0, .04, .03), (.078, .085, .068)), k.eli(Q(0, -.01, .0), (.062, .055, .056))); h = tira(h, k.eli(Q(0, -.065, .0), (.044, .055, .042)), .008); e = k.curva([Q(.050, .05, .07), Q(.095, .06, .17), Q(.115, .09, .30)], .046, .004, ach=(1, 2.2)); e = tira(e, k.curva([Q(.050, .022, .085), Q(.094, .034, .17), Q(.112, .070, .27)], .030, .003, ach=(1, 1.4)), .006); h = uni(h, e, .016); h = tira(h, k.eli(Q(.055, -.012, .048), (.012, .012, .010)), .003); m.peca(c3, h, P, preso="cabeca", amassa=.003, esc=34); m.peca(c3, k.eli(Q(.0535, -.008, .048), (.0105,) * 3), liso("olhoM", "#d8202a", .06, luz=.9, cor2="#5a0408", coat=1.), preso="cabeca", amassa=0); GA = pele("gargM", "#8a2a30", "#3a080c", "#c05a56", rug=.15, umido=.8, sss=.25); m.peca(c3, np.maximum(np.abs(k.eli(Q(0, -.045, .0), (.046, .060, .044))) - .006, k.Y - o[1] + .0 - .02), GA, preso="cabeca", amassa=.002); D = liso("denteM", "#d8c8a0", .2, cor2="#8a6a38", esc=40, coat=.5)
    for n, sz in (("p1", 1), ("p2", -1)):
        ba = Q(.026, -.050, .026 * sz); po = Q(.050, -.165, .052 * sz); cp = Campo(np.minimum(ba, po) - .055, np.maximum(ba, po) + .055, .0042); q = cp; ax = (po - ba) / np.linalg.norm(po - ba); fo = np.array((.7, 0, .7 * sz)); fo = fo - ax * (fo @ ax); fo /= np.linalg.norm(fo); r_ = (q.X - ba[0], q.Y - ba[1], q.Z - ba[2]); t = np.clip(sum(a_ * b_ for a_, b_ in zip(r_, ax)) / np.linalg.norm(po - ba), 0, 1); n_ = sum(a_ * b_ for a_, b_ in zip(r_, fo)); l2 = sum(a_ * a_ for a_ in r_) - n_ ** 2 - (t * np.linalg.norm(po - ba)) ** 2; la = np.sqrt(np.maximum(l2, 0)); W_ = .042 * np.sin(np.clip(.22 + .78 * t, 0, 1) * pi) ** .8 + .004; comp = sum(a_ * b_ for a_, b_ in zip(r_, ax)); pl = np.maximum(np.maximum(np.abs(n_ + 6 * la ** 2) - .010, (la - W_) * .8), np.maximum(-comp - .01, comp - np.linalg.norm(po - ba))); espelha(m, cp, pl, P, n, amassa=.001); espelha(m, cp, np.maximum(np.maximum(np.abs(n_ + 6 * la ** 2 + .008) - .006, (la - W_ * .86) * .8), np.maximum(-comp, comp - np.linalg.norm(po - ba) + .008)), GA, n, amassa=.001); sd = np.cross(ax, fo); dn = np.full(q.X.shape, 9., "f4")
        for i in range(7):
            t_ = .12 + .85 * i / 6; w_ = .042 * sin(min(.22 + .78 * t_, 1) * pi) ** .8
            for s_ in (1, -1): p = ba + ax * t_ * np.linalg.norm(po - ba) + sd * s_ * w_ * .85 - fo * .012; dn = np.minimum(dn, q.cap(p, p - fo * .028 + ax * -.006, .0052, .0008, False))
        espelha(m, cp, dn, D, n)
    B = {"corpo": (14, 0, 0), "cabeca": (-8, 0, 0), "raiz": (0, 0, .12), "chao": False, "perna.e": (20, 0, 0), "perna.d": (20, 0, 0)}
    def asa(r, a, b, g=0): r.update({"a1.e": (0, -a, g), "a1.d": (0, a, -g), "a2.e": (0, -b * .7, 0), "a2.d": (0, b * .7, 0), "a3.e": (0, -b, 0), "a3.d": (0, b, 0)}); return r
    def boca(r, a): r.update({"p1.e": (-a, 0, a * .8), "p1.d": (-a, 0, -a * .8), "p2.e": (a, 0, a * .8), "p2.d": (a, 0, -a * .8)}); return r
    def pose(an, u):
        w = 2 * pi * u; r = dict(B)
        if an in ("idle", "walk"): f = 1 if an == "idle" else 1; asa(r, 6 + 38 * cos(w), 30 * sin(w)); boca(r, -8 + 14 * max(0, sin(w))); r["raiz"] = (0, 0, .12 - .06 * cos(w - .4)); r["corpo"] = ((10 if an == "idle" else 32) + 3 * sin(w), 0, 0); r["cabeca"] = ((-6 if an == "idle" else -26), 0, 5 * sin(w)); r["perna.e"] = r["perna.d"] = (20 + 8 * sin(w), 0, 0); return r
        B0 = boca(asa(dict(B), 20, 6), -4); al = boca(asa(soma(B, corpo=(-30, 0, 0), raiz=(0, .10, .20)), 52, 22), 20); me = boca(asa(soma(B, corpo=(34, 0, 0), cabeca=(-20, 0, 0), raiz=(0, -.26, -.20)), -14, -20, -10), 44); ga = boca(asa(soma(B, corpo=(-46, 0, 0), raiz=(0, -.22, -.08), perna_e=(-86, 0, 0), perna_d=(-86, 0, 0)), 46, 10), 14)
        if an == "punch": return chaves([(0, B0), (.36, al), (.56, me), (.72, boca(dict(me), 6)), (1, B0)], u)
        if an == "kick": return chaves([(0, B0), (.36, al), (.58, ga), (.74, ga), (1, B0)], u)
        if an == "cast": g = boca(asa(soma(B, cabeca=(-14, 0, 0), raiz=(0, 0, .06)), 30, -8), 56); return chaves([(0, B0), (.4, g), (.82, g), (1, B0)], u)
        if an == "damage": return mist(B0, boca(asa(soma(B, corpo=(-30, 12, 14), raiz=(0, .10, .02)), 44, 40, -20), 30), .5 + .5 * (1 - u))
        c_ = boca(asa(soma(B, corpo=(30, 40, 0), raiz=(0, 0, -.10)), 50, 40), 20); f = boca(asa(dict(corpo=(84, 0, 20), cabeca=(-10, 0, 0)), 4, 6, 20), 30); f["raiz"] = (0, 0, -.80); f["chao"] = True; f2 = dict(f); return chaves([(0, B0), (.3, c_), (.7, f), (1, f)], u)
    m.pose = pose; return m
def lagarta():
    m = Monstro(); m.quadro, m.sombra, m.fator, m.alta = 3.7, [34, 17], 1.24, 180; n = 9; pc = [(0, 1.02, .07), (0, .86, .12), (0, .68, .17), (0, .48, .20), (0, .28, .21), (0, .10, .25), (0, -.03, .40), (0, -.10, .57), (0, -.21, .70)]; rc = [.05, .10, .150, .180, .185, .175, .160, .150, .140]; m.junta("s4", pc[4]); pai = "s4"
    for i in (5, 6, 7, 8): m.junta("s%d" % i, pc[i], pai); pai = "s%d" % i
    pai = "s4"
    for i in (3, 2, 1): m.junta("s%d" % i, pc[i], pai); pai = "s%d" % i
    cad = [("s1", pc[0]), ("s1", pc[1]), ("s2", pc[2]), ("s3", pc[3]), ("s4", pc[4]), ("s5", pc[5]), ("s6", pc[6]), ("s7", pc[7]), ("s8", pc[8]), ("s8", (0, -.33, .76))]; c = Campo((-.30, -.46, -.02), (.30, 1.14, 1.0), .0092); k = c; N = 48; pt = np.array(bezier_c(pc + [(0, -.33, .755)], N)); rr = np.interp(np.linspace(0, 1, N), np.linspace(0, 1, 10), rc + [.125]); rr = rr * (1 + .085 * np.abs(np.sin(np.linspace(0, 13 * pi, N)))); d = k.linha(pt, rr, False); ax = pt[-1] - pt[-6]; ax /= np.linalg.norm(ax); bo = pt[-1] + ax * .10; d = np.maximum(d, (k.X - bo[0]) * ax[0] + (k.Y - bo[1]) * ax[1] + (k.Z - bo[2]) * ax[2] + .035); d = tira(d, k.linha([bo - ax * .20, bo + ax * .06], [.050, .105], False), .016); R = np.random.RandomState(5)
    for i in range(26): j = R.randint(4, N - 8); a = R.uniform(-2.2, 2.2); p = pt[j] + rr[j] * np.array((sin(a), .0, cos(a))) * .97; d = uni(d, k.eli(p, (R.uniform(.016, .038),) * 3, False), .012)
    P = pele("verme", "#a87a68", "#4c2824", "#d8b09a", manchas="#5e2a36", veias="#6a2434", esc=8, rug=.28, umido=.45, sss=.3); m.peca(c, d, P, preso="s4", amassa=.005, esc=20, ferida=lambda v: np.clip(1.25 - np.linalg.norm(v - (bo - ax * .03), axis=1) / .13, 0, 1)); pesa(m, m.pecas[-1], cad); D = liso("denteV", "#d2be8a", .22, cor2="#7a5a28", esc=40, coat=.5); sx = np.array((1., 0, 0)); sy = np.cross(ax, sx); cb = Campo(bo - .20, bo + .16, .0048)
    for an_, (raio, fund, L, q_) in enumerate(((.098, .0, .070, 13), (.080, -.05, .055, 11), (.060, -.10, .042, 9))):
        dn = np.full(cb.X.shape, 9., "f4")
        for i in range(q_): a = 2 * pi * (i + .5 * an_) / q_; u_ = sx * cos(a) + sy * sin(a); p = bo + ax * (fund - .028) + u_ * raio; dn = np.minimum(dn, cb.curva([p, p + ax * .035 - u_ * L * .25, p + ax * .012 - u_ * L], .0115 - .002 * an_, .001, False, 7))
        m.peca(cb, dn, D, preso="s8", amassa=0)
    OL = liso("olhoV", "#0c0406", .05, coat=1.)
    for i in range(9): a = -1.9 + 3.8 * i / 8 + pi / 2; u_ = sx * cos(a) + sy * sin(a) * -1; p = bo - ax * .085 + u_ * .142; m.peca(Campo(p - .035, p + .035, .004), Campo(p - .035, p + .035, .004).eli(p, (.0145 + .004 * (i % 2),) * 3, False), OL, preso="s8", amassa=0)
    # perninhas de garra em toda a barriga e espinhos venenosos nas costas
    U = liso("garraV", "#2a1410", .2, coat=.5, cor2="#5a3420")
    for i in range(12):
        j = 5 + i * 3; j = min(j, N - 7); b = pt[j]; dz = np.array((0, 0, -1.)) if j < 26 else np.array((0, -.95, -.2)); n0 = len(m.pecas)
        for s in (1, -1): p = b + dz * rr[j] * .72 + (s * rr[j] * .62, 0, 0); haste(m, bezier([p, p + (s * .075, 0, 0) + dz * .01, p + (s * .085, 0, 0) + dz * .085], 8), np.linspace(.020, .002, 8), U, "s4", 7, .05); pesa(m, m.pecas[-1], cad)
        if i < 10:
            for s, L in ((0, .17), (1, .13), (-1, .13)): up = -dz if j > 25 else np.array((0, 0, 1.)); p = b + up * rr[j] * .9 * (1 if s == 0 else .75) + (s * rr[j] * .6, 0, 0); q_ = p + up * L * .7 + (s * L * .6, .06, 0); haste(m, bezier([p, (p + q_) / 2 + up * .02, q_], 7), np.linspace(.016, .001, 7), U, "s4", 6, .05); pesa(m, m.pecas[-1], cad)
    B = {"s%d" % i: (0, 0, 0) for i in range(1, 9)}; B["s8"] = (6, 0, 0)
    def pose(an, u):
        w = 2 * pi * u; r = dict(B)
        if an == "idle": [r.__setitem__("s%d" % i, (3 * sin(w - i * .7) + (6 if i == 8 else 0), 0, 5 * sin(w - i * .8) * (1 if i > 4 else .4))) for i in range(1, 9) if i != 4]; return r
        if an == "walk": [r.__setitem__("s%d" % i, ((13 if i < 4 else 8) * sin(w - i * 1.25), 0, 4 * sin(w - i * .8))) for i in range(1, 9) if i != 4]; r["estica"] = (0, .07 * sin(w), .05 * sin(w + 1.5)); return r
        er = soma(B, s5=(-24, 0, 0), s6=(-14, 0, 0), s7=(10, 0, 0), s8=(14, 0, 0)); de = soma(B, s5=(34, 0, 0), s6=(26, 0, 0), s7=(-14, 0, 0), s8=(-34, 0, 0), raiz=(0, -.12, 0))
        if an == "punch": return chaves([(0, B), (.36, er), (.56, de), (.72, de), (1, B)], u)
        if an == "kick": a_ = soma(er, s5=(0, 0, 26), s6=(0, 0, 18)); b_ = soma(de, s5=(-8, 0, -34), s6=(0, 0, -24)); return chaves([(0, B), (.36, a_), (.58, b_), (.74, b_), (1, B)], u)
        if an == "cast": b_ = soma(er, s7=(-10, 0, 0), s8=(-16, 0, 0), estica=(.10, 0, .08)); return chaves([(0, B), (.35, soma(B, s5=(10, 0, 0), estica=(-.05, 0, -.06))), (.55, b_), (.82, b_), (1, B)], u)
        if an == "damage": return mist(B, soma(B, s5=(-20, 10, 16), s6=(-10, 0, 18), s7=(0, 0, 20), estica=(.06, -.06, -.04)), .5 + .5 * (1 - u))
        a_ = soma(B, s5=(-20, 0, 24), s6=(-14, 0, 20)); f = soma(B, s4=(0, 78, 0), s5=(34, 0, 12), s6=(26, 0, 0), s7=(14, 0, 0), s3=(16, 0, 0), s2=(20, 0, 0)); return chaves([(0, B), (.35, a_), (.75, f), (1, f)], u)
    m.pose = pose; return m
def gosma(tipo):
    """slime: gosma digerindo um aventureiro; slime_magma: crosta de pedra com lava; slime_rei: montanha de crânios coroada"""
    rei, mg = tipo == "slime_rei", tipo == "slime_magma"; e = 1.75 if rei else 1.15 if mg else 1.; m = Monstro(); m.quadro, m.sombra, m.fator, m.alta = (4.4 if rei else 3.2), [40, 20], (1.0 if rei else 1.18), 170; m.junta("corpo", (0, 0, .05)); m.junta("cabeca", (0, 0, .24), "corpo"); m.par("braco", (.20, -.10, .24), "corpo"); m.junta("mao.e", (.10, .10, .45), "cabeca"); c = Campo((-.50, -.50, -.02), (.50, .50, .78), .0082); k = c; R = np.random.RandomState(6); an = np.arctan2(k.X, -k.Y); r = np.sqrt(k.X ** 2 + k.Y ** 2)
    d = une(.10, k.eli((0, .02, .16), (.30, .29, .21), False), k.eli((0, .04, .34), (.20, .20, .20), False), k.eli((0, .02, .03), (.38, .37, .055), False)); d = d - .014 * np.sin(an * 5 + 5 * np.sin(k.Z * 7) + 3 * np.sin(k.X * 11)) * np.clip(1.1 - k.Z * 2, .15, 1) - .010 * np.sin(an * 13 + k.Z * 20); d = np.maximum(d, -k.Z)
    for i in range(16): a = R.uniform(0, 6.28); L = R.uniform(.33, .45); d = uni(d, k.eli((L * sin(a), -L * cos(a), .010), (R.uniform(.03, .07), R.uniform(.03, .06), .020), False), .04)
    bo = k.curva([(-.17, -.33, .235), (0, -.38, .155), (.17, -.33, .235)], .050, .050, False, 12); d = tira(d, une(.02, bo, k.eli((0, -.30, .20), (.15, .13, .055), False)), .02)
    for s in (1, -1): d = uni(d, k.linha(bezier([(s * .20, -.08, .26), (s * .34, -.18, .30), (s * .40, -.30, .20)], 9), np.linspace(.075, .035, 9), False), .05)
    BR = liso("magmaG", "#ff4a08", .5, luz=2., cor2="#b01a02", esc=16) if mg else None; SG = {"corpo": ((0, 0, .02), (0, 0, .16), .3), "cabeca": ((0, 0, .32), (0, 0, .5), .2), "braco.e": ((.28, -.14, .28), (.40, -.30, .20), .06), "braco.d": ((-.28, -.14, .28), (-.40, -.30, .20), .06)}; O = m_osso("ossoG", "#b0a878", "#4a4424", "#d6d0a0", "#3a4a1c")
    if mg:
        m.peca(c, d + .022, BR, SG, amassa=.006, macio=.05); W = R.uniform(-1, 1, (70, 3)) * (.42, .42, .32) + (0, 0, .30); f1 = np.full(k.X.shape, 9., "f4"); f2 = f1.copy()
        for w in W: q = np.sqrt((k.X - float(w[0])) ** 2 + (k.Y - float(w[1])) ** 2 + (k.Z - float(w[2])) ** 2).astype("f4"); f2 = np.minimum(np.maximum(f1, q), f2); f1 = np.minimum(f1, q)
        cr = np.maximum(d - .016, .013 - (f2 - f1) * .8); m.peca(c, cr, pele("crostaG", "#2a2220", "#0c0908", "#5a4a42", manchas="#4a1808", esc=10, rug=.85, sss=0., poros=2.), SG, amassa=.010, esc=22, macio=.05)
    else:
        P = pele("gosmaR", "#33101c", "#12040a", "#642a36", manchas="#1a0614", veias="#14040a", esc=6, rug=.10, umido=.9, sss=.4) if rei else pele("gosma", "#3c4c1e", "#141c08", "#6c7c38", manchas="#33260e", veias="#2a3a10", esc=6, rug=.10, umido=.9, sss=.4)
        for i in range(60): a = R.uniform(0, 6.28); z = R.uniform(.03, .48); rz = .36 * math.sqrt(max(.05, 1 - (z / .56) ** 2)); d = uni(d, k.eli((rz * sin(a), .02 - rz * cos(a), z), (R.uniform(.010, .030),) * 3, False), .008)
        m.peca(c, d, P, SG, amassa=.007, esc=11, macio=.05)
    D = liso("denteG", "#d0c08a" if not mg else "#1c1412", .25, cor2="#6a5424" if not mg else "#5a1c08", esc=40, coat=.4); dn = np.full(k.X.shape, 9., "f4")
    for i in range(11): x = -.15 + i * .030; y = -.375 + 1.9 * x * x; zt = .245 + 2.0 * x * x; L = R.uniform(.05, .085) * (1 - 14 * x * x * .6); dn = np.minimum(dn, k.cap((x, y + .03, zt + .012), (x + R.uniform(-.008, .008), y + .015, zt - L), .013, .001, False)); L = R.uniform(.04, .07); dn = np.minimum(dn, k.cap((x + .014, y + .02, zt - .105), (x + .014, y + .01, zt - .105 + L), .012, .001, False))
    m.peca(c, dn, D, preso="corpo", amassa=0); FU = liso("fundoG", "#ff5a10" if mg else "#12040a", .5, luz=1.4 if mg else 0.); m.peca(c, k.eli((0, -.20, .205), (.15, .10, .06), False), FU, preso="corpo", amassa=0)
    # o que ela engoliu: crânios, costelas e uma mão pedindo socorro
    cr_ = [((.13, -.17, .37), .62, -22), ((-.16, -.14, .35), .68, 4), ((.02, .02, .485), .64, -34), ((-.27, -.07, .16), .55, 0), ((.28, -.03, .15), .58, 0)] + ([((.10, .12, .52), .8, -40), ((-.12, .08, .50), .85, -40), ((.0, -.20, .46), 1., -10), ((.22, -.20, .27), .8, 0), ((-.24, -.22, .24), .75, 0), ((.16, .25, .30), .8, 0), ((-.18, .26, .28), .8, 0)] if rei else [])
    for (p, s_, g) in cr_: i0 = len(m.pecas); caveirinha(m, "cabeca" if p[2] > .3 else "corpo", "#2a201c" if mg else "#b9a97e"); leva(m, i0, (0, 0, 0), p, s_ * (1.5 if not rei else 1.35), g)
    if not mg:
        for i in range(4): haste(m, bezier([(-.10, .22, .20 + i * .055), (-.26, .20, .24 + i * .055), (-.30, .06, .22 + i * .05), (-.22, -.06, .20 + i * .045)], 12), np.linspace(.013, .008, 12), O, "corpo", 7, .1)
        PM = pele("maoG", "#8a8a62", "#3f4426", "#b6b68c", manchas="#4a2a2a", rug=.3, umido=.5); i0 = len(m.pecas); haste(m, bezier([(.12, .10, .40), (.14, .08, .54), (.12, .04, .66)], 9), np.linspace(.034, .024, 9), PM, "mao.e", 9, .08)
        for i in range(5): b = np.array((.12 + (i - 2) * .017, .04, .665)); haste(m, bezier([b, b + ((i - 2) * .018, -.015, .05), b + ((i - 2) * .024, -.055, .078)], 6), np.linspace(.0105, .006, 6), PM, "mao.e", 7, .06)
    if rei:
        OU = liso("ouroG", "#8a6a24", .35, metal=1., cor2="#2f2410", esc=14, relevo=1.); i0 = len(m.pecas); haste(m, [(.155 * cos(a), .155 * sin(a), 0) for a in np.linspace(0, 6.4, 40)], .020, OU, "cabeca", 8, .1)
        for i in range(9): a = i * 2 * pi / 9; u_ = np.array((cos(a), sin(a), 0)); haste(m, bezier([u_ * .155, u_ * .175 + (0, 0, .07), u_ * .20 + (0, 0, .15 if i % 2 else .11)], 7), np.linspace(.018, .002, 7), OU, "cabeca", 7, .1)
        for i in range(4): a = -pi / 2 + (i - 1.5) * .55; p = np.array((.172 * cos(a), .172 * sin(a), .0)); cg = Campo(p - .035, p + .035, .004); m.peca(cg, cg.eli(p, (.017, .012, .020), False), liso("rubiG", "#8a0a14", .05, coat=1., cor2="#3a0206"), preso="cabeca", amassa=.001)
        leva(m, i0, (0, 0, 0), (0, .03, .60), 1.15, -8)
    for o in m.pecas: o["v"] = o["v"] * e
    for n in m.J: m.J[n] = m.J[n] * e
    B = {"corpo": (0, 0, 0), "cabeca": (0, 0, 0)}
    def pose(an, u):
        w = 2 * pi * u; s = sin(w)
        if an == "idle": return soma(B, estica=(.045 * s, .045 * s, -.075 * s), onda=(.010, w, 0), cabeca=(2 * s, 0, 4 * cos(w)), braco_e=(6 * s, 0, 0), braco_d=(-6 * s, 0, 0))
        if an == "walk": h = max(0, s); q = -min(0, s); r = soma(B, estica=(-.12 * h + .17 * q, -.12 * h + .17 * q, .22 * h - .24 * q), onda=(.012, w, 0), corpo=(8 * cos(w), 0, 0), cabeca=(-10 * cos(w), 0, 0), braco_e=(-20 * h, 0, 0), braco_d=(-20 * h, 0, 0), raiz=(0, 0, .22 * h * e)); r["chao"] = False; return r
        ba = soma(B, estica=(.20, .20, -.32), corpo=(-8, 0, 0)); en = soma(B, estica=(-.02, .16, .10), corpo=(24, 0, 0), cabeca=(18, 0, 0), braco_e=(-26, 0, 26), braco_d=(-26, 0, -26), raiz=(0, -.12 * e, 0))
        if an == "punch": return chaves([(0, B), (.35, ba), (.55, en), (.70, en), (1, B)], u)
        if an == "kick": v_ = soma(B, estica=(-.18, -.18, .34), raiz=(0, -.10 * e, .46 * e)); v_["chao"] = False; p_ = soma(B, estica=(.34, .34, -.42), raiz=(0, -.16 * e, 0)); return chaves([(0, B), (.28, ba), (.52, v_), (.70, p_), (1, B)], u)
        if an == "cast": a_ = soma(B, estica=(-.14, -.14, .30), cabeca=(-16, 0, 0), braco_e=(-50, -20, 0), braco_d=(-50, 20, 0), onda=(.02, w, 0)); return chaves([(0, B), (.3, ba), (.55, a_), (.8, a_), (1, B)], u)
        if an == "damage": return mist(B, soma(B, estica=(.14, .10, -.20), onda=(.035, 2, 0), cabeca=(-14, 0, 16)), .5 + .5 * (1 - u))
        return chaves([(0, B), (.3, soma(B, estica=(-.10, -.10, .16), onda=(.03, 1, 0))), (.75, soma(B, estica=(.62, .62, -.80), onda=(.02, 3, 0))), (1, soma(B, estica=(.72, .72, -.86), onda=(.02, 3, 0)))], u)
    m.pose = pose; return m
def criar(var): return gosma(var) if var.startswith("slime") else {"aranha": aranha, "cobra": cobra, "morcego": morcego, "lagarta": lagarta}[var]()
