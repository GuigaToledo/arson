# Invocações do Necromancer feitas na forja. Colosso da Fusão Profana: carne, ossos e crânios costurados num gigante.
from kit import *
from receita_mortos import Q0, m_osso
from receita_feras import cabeca4, tubo4
def colosso():
    q = dict(Q0, bacia=(0, .06, .84), lombo=(0, .02, 1.06), peito=(0, .0, 1.40), pesc=(0, -.16, 1.66), cab=(0, -.34, 1.74), queixo=(0, -.32, 1.68), om=(.42, .02, 1.60), co=(.60, .10, 1.14), pu=(.58, -.14, .74), qd=(.18, .06, .80), jo=(.25, -.06, .44), to=(.24, .08, .13), pt=(.26, -.14, .04), r=[.18, .17, .26, .10, .11, .09, .11, .08]); m = Monstro(); m.quadro, m.sombra, m.fator, m.alta = 5.2, [92, 38], 2.25, 230; m.quadros = {"idle": 6, "walk": 6, "golpe": 6}; S = bipede(m, q); R = np.random.RandomState(11); Q = {n: np.array(v, float) for n, v in q.items() if n != "r"}
    P = pele("carneC", "#4a1a20", "#17070b", "#7c3c40", manchas="#250a1c", veias="#120408", esc=6, rug=.36, umido=.35, sss=.1); O = m_osso("ossoCol", "#b8a582", "#4a3a26", "#d9c8a4", "#4a1216"); L_ = liso("linhaCol", "#0e0809", .6); c = Campo((-.88, -.50, -.01), (.88, .56, 2.02), .0125); k = c
    t = une(.07, k.eli((0, .04, 1.44), (.37, .25, .27)), k.eli((0, .16, 1.58), (.31, .20, .19)), k.eli((0, .03, 1.06), (.24, .19, .20)), k.eli((0, .06, .86), (.25, .18, .13)), k.eli((.22, -.12, 1.50), (.15, .09, .13)), k.linha([(0, .06, 1.62), Q["pesc"], Q["cab"] + (0, .10, 0)], [.18, .15, .11])); a, p = membros(k, q, 1.85, 1.75, .1); a = une(.05, a, k.eli(Q["om"] + (.02, .02, .02), (.17, .17, .17)), k.eli(Q["co"] * .45 + Q["pu"] * .55 + (.01, 0, 0), (.115, .125, .19))); d = uni(uni(t, a, .06), p, .05); d = dedos_pe(k, d, q["pt"], 4, .15, .10, .026)
    for i in range(34): w = R.uniform(-1, 1, 3); pt = np.array(((.1 + abs(w[0]) * .5), w[1] * .2 + .05, 1.0 + abs(w[2]) * .7)); ij = tuple(np.clip(((pt - c.lo) / c.h).astype(int), 0, np.array(d.shape) - 1)); d = uni(d, k.eli(pt, (R.uniform(.03, .07),) * 3), .03) if -.05 < d[ij] < .015 else d
    for (y, z, r) in ((-.10, 1.52, .008),): d = tira(d, k.linha([(.0, -.22, 1.66), (.02, -.24, 1.4), (.0, -.2, 1.1)], r, False), .014)
    d = tira(d, k.eli((0, -.24, 1.30), (.17, .17, .19), False), .025); m.peca(c, d, P, S, amassa=.011, esc=12, macio=.05, ferida=lambda v: np.clip((ruido(v, 5, 7) - .28) * 6, 0, 1))
    # caixa de costelas aberta com o coração profano batendo dentro
    CO = liso("coracao", "#7a2aa8", .3, luz=1.1, cor2="#22042e", esc=12); c2 = Campo((-.16, -.32, 1.12), (.16, -.02, 1.50), .006); m.peca(c2, une(.03, c2.eli((.02, -.16, 1.32), (.080, .075, .095), False), c2.eli((-.03, -.16, 1.37), (.060, .06, .055), False), c2.linha([(.03, -.16, 1.38), (.06, -.13, 1.47)], [.026, .02], False)) - .004 * np.sin(c2.X * 60 + c2.Z * 50), CO, preso="peito", amassa=.005)
    for i in range(6):
        z = 1.48 - i * .068; r_ = .235 - .012 * abs(i - 2)
        for s in (1, -1): haste(m, bezier([(s * .02, .20, z + .10), (s * (r_ + .16), .06, z + .06), (s * r_, -.36, z), (s * .035, -.315, z - .05)], 16), np.linspace(.026, .015, 16), O, "peito", 8, .10)
    # crânios: cinturão, ombros e joelhos
    def cr(p, e, g, j_): i0 = len(m.pecas); caveirinha(m, j_, "#b5a27c"); leva(m, i0, (0, 0, 0), p, e, g)
    for i in range(7): a_ = -1.35 + 2.7 * i / 6; cr((.27 * sin(a_), .05 - .24 * cos(a_), .92 + .02 * (i % 2)), 1.65, 4, "bacia")
    for s, l in ((1, ".e"), (-1, ".d")):
        cr((s * .44, -.15, 1.66), 1.9, -8, "braco" + l); cr((s * .27, -.17, .50), 1.6, 0, "canela" + l); cr((s * .30, -.24, 1.52), 1.4, 6, "peito")
        for i in range(8): a_ = i * .8; b = np.array((s * (.45 + .05 * cos(a_)), .03 + .12 * sin(a_), 1.74)); di = np.array((s * (.45 + .4 * cos(a_)), .5 * sin(a_), .85)); n_ = R.uniform(.12, .26); haste(m, bezier([b, b + di * n_ * .5 + (0, 0, .02), b + di * n_], 7), np.linspace(.030, .002, 7), O, "braco" + l, 7, .1)
        for i in range(4): b = Q["co"] * (s, 1, 1) * (1 - i * .22) + Q["pu"] * (s, 1, 1) * i * .22; haste(m, [b + (s * .07, .05, 0), b + (s * .13, .13, .03), b + (s * .16, .22, .08)], [.024, .015, .002], O, "ante" + l, 7, .1)
    for i in range(9): z = 1.80 - i * .115; y = np.interp(i, [0, 2, 5, 8], [.24, .33, .23, .20]); L = .30 - .018 * i; haste(m, bezier([(0, y - .03, z), (0, y + L * .6, z + .05), (0, y + L, z + .16)], 8), np.linspace(.040, .003, 8), O, "peito" if z > 1.25 else "lombo" if z > 1. else "bacia", 8, .08)
    for i in range(9): a_ = R.uniform(-.9, .9); haste(m, bezier([(a_ * .22, -.18, .92), (a_ * .24, -.22, .74), (a_ * .24 + R.uniform(-.03, .03), -.17, .56 + R.uniform(-.06, .1))], 9), np.linspace(.020, .005, 9), pele("tripa", "#5e2228", "#22080c", "#8c4a48", rug=.25, umido=.7, sss=.2), "bacia", 7, .2)
    for s in (1, -1):
        for i in range(9): z = 1.12 + i * .012; x = s * (.20 + .012 * i); haste(m, [(x - .02, -.185 + .03 * (i > 5), z - .02 + .01 * i), (x + .02, -.18 + .03 * (i > 5), z + .012 + .01 * i)], .006, L_, "lombo", 4)
    U = liso("garraCol", "#b09c76", .35, cor2="#4a2c1c", esc=20, coat=.3); mao(m, q["pu"], 1.75, P, U, garra=1.7, grosso=1.5); un = np.full(k.X.shape, 9., "f4"); pt = Q["pt"]
    for i in range(4): x = (i - 1.5) * .046; un = np.minimum(un, k.curva([pt + (x, -.08, .01), pt + (x * 1.1, -.15, .03), pt + (x * 1.1, -.20, -.03)], .022, .002, False))
    espelha(m, c, un, U, "pe"); D = liso("denteCol", "#c9b684", .3, cor2="#6a4c28", esc=30); o = Q["cab"] + (0, -.05, .06); cabeca4(m, O, D, o, .11, 1.15, 1.35, ("#2a0610", "#0a0204"), 1.45, orl=False, dentao=2.5, labio=False, nariz="#2a1a14", lum=0.)
    for s in (1, -1): haste(m, bezier([o + (s * .10, .06, .10), o + (s * .30, .06, .12), o + (s * .42, -.02, .30), o + (s * .24, -.10, .58)], 20), np.linspace(.062, .005, 20), O, "cabeca", 10, .10); haste(m, bezier([o + (s * .12, .0, -.02), o + (s * .24, -.06, -.04), o + (s * .26, -.22, .0)], 12), np.linspace(.036, .003, 12), O, "cabeca", 8, .1)
    B = dict(lombo=(6, 0, 0), peito=(8, 0, 0), cabeca=(-14, 0, 0), queixo=(8, 0, 0)); B.update({"braco.e": (-8, 6, 0), "braco.d": (-8, -6, 0), "ante.e": (-14, 0, 0), "ante.d": (-14, 0, 0)}); jt = jeito(B, .8, dict(passo=22, braco=16, joelho=26, tomba=7), punch=esmaga); m.pose = lambda an, u: jt("punch" if an == "golpe" else an, u); return m
def criar(var): return {"colosso": colosso}[var]()
