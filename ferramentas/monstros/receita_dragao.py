# Dragão de quatro patas: pescoço de serpente, asas de couro rasgado, dorme enrolado e voa. Frente = -Y.
from kit import *
from receita_feras import carcaca, garras4, cabeca4, jeito4
from receita_pedras import pesa
from receita_bichos import lado
from receita_mortos import m_osso
def dragao():
    m = Monstro(); m.quadro, m.sombra, m.fator, m.alta = 5.6, [66, 26], 1.55, 150; m.quadros = {"idle": 6, "walk": 8, "punch": 6, "cast": 6, "damage": 2, "death": 5, "sleep": 3, "wake": 5, "fly": 6, "dive": 3}; m.laco = ("idle", "walk", "sleep", "fly"); m.mostra = [("sleep", 0, "SE"), ("sleep", 0, "W"), ("dive", 1, "SW"), ("death", 4, "SE"), ("fly", 1, "E"), ("damage", 0, "SE")] if __import__("os").environ.get("SOP") else [("sleep", 0, "SE"), ("fly", 1, "SE"), ("cast", 3, "SW"), ("walk", 2, "E"), ("dive", 1, "S"), ("death", 4, "SE")]
    q = dict(g=1.6, quadril=(0, .55, .95), meio=(0, .12, .97), ombro=(0, -.30, 1.04), pesc=(0, -.56, 1.20), cab=(0, -.98, 1.84), queixo=(0, -.97, 1.76), of=(.25, -.32, .94), cf=(.32, -.12, .54), pf=(.32, -.28, .17), df=(.33, -.40, .055), ot=(.22, .52, .88), jt=(.31, .32, .52), tt=(.29, .64, .23), dt=(.31, .50, .055)); p2 = (0, -.76, 1.56); rb = [(0, .82, .94), (0, 1.28, .66), (0, 1.78, .36), (.10, 2.30, .26)]
    m.junta("quadril", q["quadril"]); m.junta("meio", q["meio"], "quadril"); m.junta("ombro", q["ombro"], "meio"); m.junta("pesc", q["pesc"], "ombro"); m.junta("pesc2", p2, "pesc"); m.junta("cabeca", q["cab"], "pesc2"); m.junta("queixo", q["queixo"], "cabeca")
    for i in range(3): m.junta("rabo%d" % (i + 1), rb[i], "rabo%d" % i if i else "quadril")
    for a, b, pai in (("of", "bf", "ombro"), ("cf", "af", "bf"), ("pf", "mf", "af"), ("ot", "bt", "quadril"), ("jt", "at", "bt"), ("tt", "mt", "at")): m.par(b, q[a], pai)
    om, pu = np.array((.17, -.10, 1.30)), np.array((.66, .16, 1.92)); m.par("asa1", om, "ombro"); m.par("asa2", pu, "asa1"); A = {n: np.array(v, float) for n, v in q.items() if n != "g"}
    S = {"quadril": (A["quadril"] + (0, .1, 0), A["quadril"] - (0, .1, 0), .20), "meio": (A["meio"] + (0, .1, 0), A["meio"] - (0, .12, 0), .20), "ombro": (A["ombro"] + (0, .08, 0), A["ombro"] + (0, -.12, .06), .22), "pesc": (A["pesc"], np.array(p2) * .9 + A["pesc"] * .1, .12), "pesc2": (np.array(p2), A["cab"] * .85 + np.array(p2) * .15, .10), "cabeca": (A["cab"], A["cab"] + (0, -.25, 0), .10)}; S.update({"rabo%d" % (i + 1): (np.array(rb[i]), np.array(rb[i + 1]), .06) for i in range(3)})
    for s, l in ((1, ".e"), (-1, ".d")):
        E = lambda n: np.array(E3(q[n], s), float); S.update({"bf" + l: (E("of") * .5 + E("cf") * .5, E("cf"), .09), "af" + l: (E("cf"), E("pf"), .055), "mf" + l: (E("pf"), E("df"), .055), "bt" + l: (E("ot") * .5 + E("jt") * .5, E("jt"), .12), "at" + l: (E("jt"), E("tt"), .055), "mt" + l: (E("tt"), E("dt"), .055)})
    P = pele("escama", "#4a2420", "#170a09", "#8a4a3a", manchas="#1c100e", esc=5, rug=.42, umido=.12, sss=.05, poros=1.6); PL = pele("placa", "#a88652", "#46301a", "#d4b67e", manchas="#5a2a1a", esc=8, rug=.5, sss=.04, tipo="placa"); O = m_osso("chifreDr", "#8a7a5c", "#2a2016", "#c4b48c", "#1c1410"); U = liso("garraDr", "#1b1512", .28, cor2="#4a3c2c", coat=.5)
    # tronco, pescoço e rabo num corpo só, com escamas em losango
    nk = bezier([A["ombro"] + (0, -.02, .02), A["pesc"], (0, -.62, 1.52), (0, -.82, 1.80), A["cab"] + (0, .02, .02)], 18); tl = bezier([A["quadril"] + (0, .05, 0), rb[0], rb[1], rb[2], rb[3]], 26); c = Campo((-.58, -1.12, -.01), (.58, 2.40, 2.02), .0125); k = c; d, t = carcaca(k, dict(q, cab=(0, -.60, 1.24), pesc=(0, -.50, 1.16)), (.265, .30), .215, .06, 1.75, .3, 1.45)
    d = uni(d, k.linha(nk, np.concatenate([np.linspace(.235, .125, 9), np.linspace(.122, .105, 9)])), .07); d = uni(d, k.linha(tl, np.concatenate([np.linspace(.20, .09, 12), np.linspace(.086, .018, 14)]), False), .06); an = k.Y * 34; al = (k.Z * 1.3 + k.M * .9) * 34; d = d - .0075 * np.abs(np.sin(an + al)) * np.abs(np.sin(an - al)) * np.clip((k.Z - .12) * 5, .3, 1)
    for i in range(6): y = -.16 + .10 * i; d = tira(d, k.linha([(.10, y - .02, 1.20), (.27, y + .02, .98), (.20, y - .03, .76)], .012), .03)
    m.peca(c, d, P, S, amassa=.007, esc=12, macio=.05, ferida=lambda v: np.clip((ruido(v, 5, 9) - .52) * 7, 0, .9) * (v[:, 2] > .5)); garras4(m, q, U, 2.0, .13)
    # placas da garganta à barriga
    cp = Campo((-.20, -1.08, .54), (.20, .62, 1.84), .0095); k = cp; b = np.full(k.X.shape, 9., "f4"); cam = bezier([A["cab"] + (0, .03, -.10), (0, -.88, 1.52), (0, -.80, 1.22), (0, -.58, .88), (0, -.20, .72), (0, .20, .735), (0, .55, .80)], 26); lar = np.interp(range(26), [0, 6, 12, 18, 25], [.065, .085, .14, .17, .10])
    for i in range(26): p = cam[i]; b = np.minimum(b, k.eli(p, (lar[i], .040, .040)))
    m.peca(cp, b, PL, {n: S[n] for n in ("quadril", "meio", "ombro", "pesc", "pesc2", "cabeca")}, amassa=.003, esc=20, macio=.05)
    # lâminas do espinhaço até a ponta do rabo
    es = [np.array(p) for p in nk[2:]][::-1] + [np.array((0, y, z)) for y, z in ((-.24, 1.10), (-.08, 1.06), (.08, 1.03), (.24, 1.01), (.40, 1.0))] + [np.array(p) for p in tl[2:]]; n = len(es); ju = lambda y, z, i: "pesc2" if i < 5 else "pesc" if i < 13 else "ombro" if y < -.1 else "meio" if y < .3 else "quadril" if y < .8 else "rabo1" if y < 1.28 else "rabo2" if y < 1.78 else "rabo3"
    for i, p in enumerate(es):
        ta = es[min(i + 1, n - 1)] - es[max(0, i - 1)]; ta /= np.linalg.norm(ta); no = np.cross((1., 0, 0), ta); no = no * np.sign(no[2] + .3 * no[1]); r0 = .10 if i < 9 else .16 if i < 16 else .26 if i < 21 else np.interp(i, [21, n - 1], [.17, .02]); L = (.13 if i < 8 else .20 if i < 24 else np.interp(i, [24, n - 1], [.16, .06])) * (1.25 if i % 2 else .85); b0 = p + no * r0 * .85; pts = bezier([b0 - no * .03, b0 + no * L * .6 + ta * L * .15, b0 + no * L + ta * L * .7], 8); haste(m, pts, np.linspace(.030 * min(1, L * 7), .002, 8), O, ju(p[1], p[2], i), 7, .05)
    haste(m, bezier([rb[3], (.14, 2.42, .30), (.10, 2.62, .44)], 9), np.linspace(.030, .002, 9), O, "rabo3", 7, .05); [haste(m, bezier([np.array(rb[3]) - (0, .04, 0), (.10 + s * .10, 2.36, .30), (.10 + s * .20, 2.52, .34)], 8), np.linspace(.022, .002, 8), O, "rabo3", 7, .05) for s in (1, -1)]
    # cabeça: focinho comprido, coroa de chifres e espinhos na mandíbula
    o = A["cab"] + (0, -.10, .06); D = liso("denteDr", "#d8c594", .2, cor2="#6e552c", esc=40, coat=.6); cabeca4(m, P, D, o, .25, .92, 1.12, ("#ffb01c", "#a83404"), 1.62, orl=False, dentao=2.3, nariz="#1a0f0d", labio=False, n=16, lum=.9)
    for s in (1, -1):
        for a, b_, r in (((.09, .07, .12), [(.20, .24, .22), (.24, .50, .24), (.17, .74, .44)], .046), ((.13, .06, .05), [(.26, .16, .08), (.33, .34, .06), (.32, .50, .16)], .034), ((.12, .02, -.05), [(.23, .08, -.08), (.28, .22, -.13)], .026), ((.09, -.10, -.15), [(.15, -.07, -.21), (.17, .0, -.29)], .019), ((.05, -.04, .15), [(.08, .06, .24), (.07, .18, .32)], .024)): L = bezier([o + (s * a[0], a[1], a[2])] + [o + (s * x, y, z) for x, y, z in b_], 16); haste(m, L, np.linspace(r, .003, 16) * (1 + .10 * np.sin(np.arange(16) * 2.4)), O, "cabeca" if a[2] > -.1 else "queixo", 9, .05)
        for i in range(4): y = -.12 - .075 * i; haste(m, bezier([o + (s * .060, y, .085 - i * .014), o + (s * .075, y + .02, .13 - i * .012), o + (s * .080, y + .06, .155 - i * .012)], 6), np.linspace(.016, .002, 6), O, "cabeca", 6)
    # asas: braço, quatro dedos e couro esticado com rasgos
    MA = pele("couroDr", "#5e1f16", "#1e0806", "#9a4430", manchas="#140605", veias="#2c0b08", esc=5, rug=.55, sss=.3, tipo="asa"); de = [bezier([pu, (1.22, .10, 2.20), (1.86, .24, 2.02)], 14), bezier([pu, (1.24, .24, 1.92), (1.74, .44, 1.44)], 14), bezier([pu, (1.02, .34, 1.66), (1.32, .60, 1.02)], 14), bezier([pu, (.76, .36, 1.52), (.80, .66, .92)], 14), bezier([pu, (.44, .10, 1.52), (.24, .30, 1.10), (.17, .58, 1.02)], 14)]; de = [np.array(x) for x in de]; R = np.random.RandomState(12)
    for s in (1, -1):
        F = np.array((s, 1, 1)); l = lado("asa1", s), lado("asa2", s); pes = [(l[0], E3(om, s)), (l[0], E3((om + pu) / 2, s)), (l[0], (s * .30, .10, 1.35)), (l[0], (s * .20, .45, 1.12)), (l[1], E3((1.0, .2, 1.95), s)), (l[1], E3((1.6, .35, 1.75), s)), (l[1], E3((1.1, .45, 1.35), s)), (l[1], E3((.75, .45, 1.25), s))]
        haste(m, [E3(p, s) for p in bezier([om - (.05, 0, .05), om * .5 + pu * .5 + (.02, .02, .06), pu], 10)], np.array([.085, .080, .068, .056, .048, .044, .042, .044, .048, .046]), P, l[0], 10, .06); haste(m, [E3(p, s) for p in bezier([pu, pu + (.0, -.06, .12), pu + (.05, -.18, .17)], 8)], np.linspace(.034, .002, 8), U, l[1], 8)
        for i, dd in enumerate(de[:4]): haste(m, dd * F, np.linspace(.034 - .003 * i, .005, 14), P, l[1], 7, .06); pesa(m, m.pecas[-1], pes) if i == 3 else None
        for i in range(4):
            a, b_ = de[i], de[i + 1]; nu, nv = 26, 22; G = np.zeros((nv, nu, 3)); rg = R.uniform(.3, .7), R.uniform(.05, .13)
            for x in range(nu):
                t_ = x / (nu - 1); fim = 1 - .17 * sin(pi * t_) - (.20 * max(0, 1 - abs(t_ - rg[0]) / rg[1]) if i < 3 else 0) - .02 * abs(sin(t_ * 31 + i))
                for y in range(nv): w = y / (nv - 1) * fim * 13; j = min(12, int(w)); f_ = w - j; G[y, x] = (a[j] * (1 - f_) + a[j + 1] * f_) * (1 - t_) + (b_[j] * (1 - f_) + b_[j + 1] * f_) * t_ + np.array((0, .10, -.02)) * sin(pi * t_) * (w / 13)
            G = G.reshape(-1, 3); fa = np.array([(y * nu + x, y * nu + x + 1, (y + 1) * nu + x + 1, y * nu + x, (y + 1) * nu + x + 1, (y + 1) * nu + x) for y in range(nv - 1) for x in range(nu - 1)]).reshape(-1, 3); V = np.concatenate([G - (0, .004, 0), G + (0, .004, 0)]) * F; fa = np.concatenate([fa, fa[:, ::-1] + len(G)]); m.liga(V, fa if s > 0 else fa[:, ::-1], MA, preso=l[1], amassa=.004, esc=9); pesa(m, m.pecas[-1], pes)
    B = dict(quadril=(0, 0, 0), pesc=(4, 0, 0), pesc2=(8, 0, 0), cabeca=(10, 0, 0), queixo=(10, 0, 0), rabo1=(0, 0, 4), rabo2=(0, 0, 8), rabo3=(0, 0, 10)); jt = jeito4(B, passo=24, curva=5, rabo=9, urso=True)
    def asa(r, a, b, z=0, z2=0):      # a, b: graus para cima no ombro e no pulso; z, z2: recolhe para trás
        for l, s in ((".e", 1), (".d", -1)): r["asa1" + l] = (0, -a * s, z * s); r["asa2" + l] = (0, -b * s, z2 * s)
        return r
    def pose(an, u):
        w = 2 * pi * u; s, c_ = sin(w), cos(w)
        if an in ("idle", "walk"): r = jt(an, u); r["pesc2"] = (8 + 3 * c_, 0, 5 * s); r["rabo3"] = (0, 0, 14 * c_); return asa(r, 6 + 4 * s, 14 + 5 * s, 38, 34)
        voo = soma(B, quadril=(4, 0, 0), ombro=(-2, 0, 0), pesc=(26, 0, 0), pesc2=(18, 0, 0), cabeca=(-34, 0, 0), bf_e=(46, 0, 0), bf_d=(46, 0, 0), af_e=(-60, 0, 0), af_d=(-60, 0, 0), bt_e=(58, 0, 0), bt_d=(58, 0, 0), at_e=(-20, 0, 0), at_d=(-20, 0, 0), rabo1=(16, 0, 4 * s), rabo2=(16, 0, 8 * s), rabo3=(0, 0, 10 * c_), chao=False)
        if an == "fly": r = dict(voo); r["raiz"] = (0, 0, -.10 * s); return asa(r, 42 * s - 4, 30 * sin(w - 1.1) - 4, 4, 0)
        if an == "dive": r = soma(voo, pesc=(14, 0, 0), cabeca=(-12, 0, 0), queixo=(26, 0, 0)); r["raiz"] = (0, 0, 0); return asa(r, 16 + 6 * u, 10 + 6 * u, 24, 26)
        deita = soma(B, pesc=(44, 0, 34), pesc2=(38, 0, 52), cabeca=(-60, 0, 30), queixo=(-6, 0, 0), bf_e=(66, 0, 0), bf_d=(66, 0, 0), af_e=(-138, 0, 0), af_d=(-138, 0, 0), mf_e=(66, 0, 0), mf_d=(66, 0, 0), bt_e=(-62, 0, 0), bt_d=(-62, 0, 0), at_e=(116, 0, 0), at_d=(116, 0, 0), mt_e=(-56, 0, 0), mt_d=(-56, 0, 0), rabo1=(16, 0, 30), rabo2=(12, 0, 46), rabo3=(12, 0, 48))
        if an == "sleep": return asa(soma(deita, meio=(1.5 * s, 0, 0)), -34 - 3 * s, -34, 48, 40)
        ruge_ = soma(B, quadril=(-8, 0, 0), ombro=(-6, 0, 0), pesc=(-26, 0, 0), pesc2=(-14, 0, 0), cabeca=(4, 0, 0), queixo=(36, 0, 0), bf_e=(12, 0, 0), bf_d=(12, 0, 0), bt_e=(8, 0, 0), bt_d=(8, 0, 0)); sopra = soma(B, pesc=(34, 0, 0), pesc2=(16, 0, 0), cabeca=(-34, 0, 0), queixo=(40, 0, 0), bf_e=(-10, 0, 0), bf_d=(-6, 0, 0), raiz=(0, -.10, 0))
        for x in (B, ruge_, sopra, deita): asa(x, 6, 14, 38, 34)
        asa(ruge_, 40, 22, 4, 0); asa(sopra, 28, 14, 8, 6); asa(deita, -34, -34, 48, 40)
        if an == "wake": r = chaves([(0, deita), (.35, soma(deita, pesc=(-40, 0, -30), pesc2=(-30, 0, -40), cabeca=(40, 0, -20))), (.7, ruge_), (1, B)], u); return r
        if an == "cast": return chaves([(0, B), (.35, ruge_), (.6, sopra), (.85, sopra), (1, B)], u)
        if an == "punch": a = soma(B, pesc=(-30, 0, 14), pesc2=(-22, 0, 0), cabeca=(16, 0, 0), queixo=(34, 0, 0), raiz=(0, .08, 0)); b = soma(B, ombro=(6, 0, 0), pesc=(46, 0, -6), pesc2=(30, 0, 0), cabeca=(-48, 0, 0), queixo=(0, 0, 0), bf_d=(-24, 0, 0), raiz=(0, -.18, 0)); asa(a, 24, 20, 20, 14); asa(b, 14, 16, 26, 20); return chaves([(0, B), (.35, a), (.55, soma(b, queixo=(30, 0, 0))), (.66, b), (.8, b), (1, B)], u)
        if an == "damage": r = mist(B, soma(B, ombro=(4, 0, 8), pesc=(-14, 0, 24), pesc2=(-8, 0, 20), cabeca=(0, 16, 10), queixo=(26, 0, 0), raiz=(.05, .08, 0)), .5 + .5 * (1 - u)); return asa(r, 26, 24, 24, 20)
        mo_ = soma(B, quadril=(0, 74, 0), pesc=(26, 0, 16), pesc2=(18, 0, 22), cabeca=(-20, 0, 10), queixo=(30, 0, 0), bf_e=(-34, 0, 0), bf_d=(-10, 0, 0), af_e=(40, 0, 0), bt_e=(24, 0, 0), bt_d=(6, 0, 0), rabo1=(0, 0, 16), rabo2=(0, 0, 20)); mo_["asa1.e"], mo_["asa2.e"], mo_["asa1.d"], mo_["asa2.d"] = (0, 10, 16), (0, 26, 0), (0, 50, -30), (0, 20, -30); cai = soma(ruge_, quadril=(0, 24, 0), bf_e=(-24, 0, 0), af_e=(50, 0, 0)); return chaves([(0, B), (.35, cai), (.75, mo_), (1, mo_)], u)
    m.pose = pose; return m
def criar(var): return dragao()
