# Togas e tecidos do Arcanista: capuzes, mantos e bordados; cada conjunto com o seu tema.
from conj_base import *
import conj_base as B

LADOS = (("l", 1), ("r", -1))
S3, S2, S1, P = "spine_03", "spine_02", "spine_01", "pelvis"


def materiais():
    c, d, l = C.cor, C.det, C.luz; n = C.n
    ceu = tem("estrelas", "galaxia"); C.pano = pano_ceu("pano", c, l, tem("galaxia")) if ceu else pano("pano", vezes(c, 1.25)); C.forro = pano("forro", mis(vezes(c, .55), vezes(d, .30), .35)); C.pano2 = pano("pano2", mis(vezes(c, .65), d, .10 if n > 2 else .35))
    if n == 15: C.pano2 = pano("claro", (.62, .42, .14), (.34, .18, .05))
    if n == 20: C.pano2 = pano_ceu("claro", (.30, .22, .42), (1, .8, 1), True)
    C.fio = ferro("fio", d, vezes(d, .5), .30) if n > 1 else pano("fio", d); C.couro = couro("couro", (.16, .085, .042)); C.metal = ferro("metal", mis(d, (.62, .45, .20), .4), None, .3)
    C.brilho = luz("brilho", l, 2.3) if max(l) > .02 else C.fio; C.fogo = chama_mat("fogo", l); C.gema = gema("gema", l if max(l) > .02 else (.15, .30, .34)); C.osso = osso()
    C.vidro = mat("vidro", mis(l, (1, 1, 1), .3), l, 4, .06, .15, .1, .003, .7, emi=l, forca=.55, verniz=1.)


def peso_tronco(co): return {S3: 1.0}


def prega(a, n=14, k=.010): return k * math.sin(a * n)


def bordado(F, us, m, r=.005, pes=None, osso=None, tipo=0, fora=(0, 0, 0)):
    """linha bordada em cima de uma superfície: us = [(u, v)]"""
    o = tubo([F(u, v) + V(fora) for u, v in us], r, m, osso, 6); o.name = "p_bordado"
    return pesa(o, pes) if pes else o


# ------------------------------------------------------------------ capuz / chapéu
def capuz():
    n, t = C.n, C.t; H = "Head"; f = [0, 1, 0, 0, 1, 2, 3, 0, 4, 2, 5, 0, 6, 1, 0, 4, 3, 0, 6, 5, 7][n]
    def F(u, v, folga=.030, ponta_=.16):
        # capuz aberto na frente, com queda macia para trás
        a = rad(-90 + 40) + rad(280) * u; z = 1.485 + .385 * v; p = volta(CAB, a, min(1.79, z), folga + .012 * math.sin(a * 5) * (1 - v)); q = max(0, (v - .60) / .40); k = math.cos(q * math.pi / 2) ** .75; b = (abs(u - .5) * 2) ** 8
        return V((p.x * k * (1 + .12 * (1 - v)), (p.y - .02) * k + .02 - .030 * b * (1 - .3 * v) + ponta_ * q ** 2.2 * .55, min(z, 1.80) + .070 * math.sin(q * math.pi / 2) - .02 * q ** 4))
    def cap(m=None, **k):
        G = lambda u, v: F(u, v, **k); grade(G, 50, 26, m or C.pano, H, .010, borda=None); [tubo([G(u, v) for v in np.linspace(0, 1, 27)], .0095, C.fio, H, 7) for u in (0, 1)]; grade(lambda u, v: G(.012 + u * .976, v * .985) * 1.0 - V((0, 0, .002)) + (V((0, .02, 1.68)) - G(.012 + u * .976, v * .985)) * .06, 40, 20, C.forro, H, .003); return G
    def gola(z0=1.44, z1=1.56, f0=.050, f1=.030, m=None): anel(TOR, z0, z1, f0, f1, m or C.pano, S3, nu=56, nv=5, forma=lambda a, v: (0, 0, prega(a, 9, .008) * (1 - v)), borda=C.fio, rb=.007)
    if f in (0, 2, 4, 6): G = cap(ponta_=(.16, 0, .30, 0, .10, 0, .05)[f]); gola()
    if f == 1:                                             # chapéu de feiticeiro de aba larga e ponta caída
        R = random.Random(n); ab = .235 + .05 * t; torno([(.112, 1.752), (.150, 1.748), (ab * .8, 1.740), (ab, 1.752), (ab * .985, 1.762), (.150, 1.764), (.116, 1.772)], C.pano, H, (0, .005, 0), (1, 1.08), 44, onda=lambda a, i: 1 + .05 * math.sin(a * 3 + 1) * (i in (2, 3, 4)))
        Pp = bez([(0, .005, 1.75), (0, .01, 1.92), (.01, .05, 2.02), (.05, .15, 2.06), (.09, .22, 2.00)], 20); tubo(Pp, [.114 * (1 - i / 19) ** .72 * (1 + .06 * math.sin(i * 1.7)) + .003 for i in range(20)], C.pano, H, 22)
        tubo([(math.cos(a) * ab, .005 + math.sin(a) * ab * 1.08, 1.757) for a in np.linspace(0, TAU, 41)], .008, C.fio, H, 6); torno([(.118, 1.768), (.121, 1.772), (.112, 1.806), (.108, 1.808)], C.fio if n > 1 else C.couro, H, (0, .005, 0), (1, 1.08)); bola((0, -.128, 1.79), .017, C.gema, H, (1, .6, 1.1)); G = None
        gola(1.455, 1.555)
        if n == 4: [pena((-.10, -.02 + .02 * k, 1.78), (-.55 - .1 * k, .45, .75), .26, C.pano2, H, (0, -1, 0)) for k in range(3)]
        if n == 13: [cristal((math.cos(a) * .125, math.sin(a) * .135, 1.79), .10, .018, C.vidro, H, (math.cos(a) * .7, math.sin(a) * .7, 1)) for a in np.linspace(.3, TAU, 7)]
    if f == 3:                                             # mitra baixa de astrônomo com arco de esfera armilar
        casca({"Head"}, .016, C.pano, [((0, 0, 1.735), (0, -.25, -1))], .5, esp=.010, alisa=3); anel(CAB, 1.725, 1.775, .030, .030, C.fio, H, nu=36, nv=2, borda=C.metal); gola(1.45, 1.58, .055, .045)
        for g, r in ((.35, .20), (-.5, .175), (1.35, .215)): tubo([V((math.cos(a) * r, .02 + math.sin(a) * r * math.cos(g), 1.83 + math.sin(a) * r * math.sin(g))) for a in np.linspace(0, TAU, 41)], .0075, C.metal, H, 7)
        for a, r in ((.4, .20), (2.2, .19), (4.4, .20)): bola((math.cos(a) * r, .02 + math.sin(a) * r * .9, 1.83 + math.sin(a) * r * .34), .017, C.gema, H)
        bola((0, .02, 1.98), .032, C.gema, H)
    if f == 5:                                             # tiara de engrenagens com véu
        G = cap(ponta_=.06); gola()
        def roda(c, r, d, m, nd=12): M_ = olhar(d); torno([(r * .55, -.008), (r * .90, -.008), (r * .90, .008), (r * .55, .008), (r * .55, -.008)], m, H, c, giro=M_ @ Matrix.Rotation(rad(90), 3, "X"), seg=24, liso=False); [caixa(V(c) + M_ @ V((math.cos(a) * r, 0, math.sin(a) * r)), (r * .20, .016, r * .26), m, H, .001, M_ @ Matrix.Rotation(-a, 3, "Y")) for a in np.linspace(0, TAU, nd + 1)[:-1]]; [tubo([V(c), V(c) + M_ @ V((math.cos(a) * r * .6, 0, math.sin(a) * r * .6))], r * .07, m, H, 5) for a in (0, 2.1, 4.2)]; bola(c, r * .2, C.gema, H)
        roda((0, -.155, 1.835), .058, (0, -1, .25), C.metal); [roda((s * .125, -.075, 1.79), .040, (s * .8, -.8, .1), C.fio, 10) for s in (-1, 1)]
        if n == 19: [tubo([V((math.cos(a) * r, .10, 1.84 + math.sin(a) * r)) for a in np.linspace(0, TAU, 49)], .010, C.brilho, H, 7) for r in (.24,)]; [ponta((math.cos(a) * .24, .10, 1.84 + math.sin(a) * .24), (math.cos(a) * (.31 if i % 3 == 0 else .275), .10, 1.84 + math.sin(a) * (.31 if i % 3 == 0 else .275)), .012, C.metal, H, n=4) for i, a in enumerate(np.linspace(0, TAU, 13)[:-1])]
    if f == 6:                                             # sol atrás da cabeça
        k = 1.0 + .3 * (n == 18); [ponta((math.cos(a) * .185 * k, .105, 1.76 + math.sin(a) * .185 * k), (math.cos(a) * (.33 if i % 2 == 0 else .265) * k, .105, 1.76 + math.sin(a) * (.33 if i % 2 == 0 else .265) * k), .020 if i % 2 == 0 else .013, C.metal if i % 2 else C.brilho, H, n=6, S=6) for i, a in enumerate(np.linspace(rad(-40), rad(220), 17))]
        tubo([(math.cos(a) * .185 * k, .105, 1.76 + math.sin(a) * .185 * k) for a in np.linspace(rad(-48), rad(228), 36)], .013, C.metal, H)
    if f == 7:                                             # coroa da criação: um pequeno universo em volta da cabeça
        G = cap(ponta_=.08); gola(); [tubo([V((math.cos(a) * r, .03 + math.sin(a) * r * math.cos(g), 1.80 + math.sin(a) * r * math.sin(g))) for a in np.linspace(0, TAU, 49)], .008, m, H, 7) for g, r, m in ((.25, .27, C.brilho), (-.45, .24, C.metal), (1.2, .30, C.brilho))]; R = random.Random(2)
        for i in range(9): a = R.random() * TAU; g = (.25, -.45, 1.2)[i % 3]; r = (.27, .24, .30)[i % 3]; bola((math.cos(a) * r, .03 + math.sin(a) * r * math.cos(g), 1.80 + math.sin(a) * r * math.sin(g)), .014 + .016 * R.random(), C.gema if i % 2 else C.brilho, H, seg=12)
    if f == 4:                                             # diadema alto do Conselho sobre o capuz
        for i, a in enumerate(np.linspace(rad(-150), rad(-30), 9)): p = volta(CAB, a, 1.765, .052) + V((0, -.004, 0)); h = .07 + .10 * math.exp(-((i - 4) / 1.6) ** 2); ponta(p, p + V((math.cos(a) * .02, math.sin(a) * .03, h)), .013, C.metal, H, n=6)
        tubo([volta(CAB, a, 1.765, .053) for a in np.linspace(rad(-155), rad(-25), 20)], .011, C.metal, H); bola((0, -.175, 1.80), .024, C.gema, H, (.8, .5, 1.3))
        if n == 15: [ponta((math.cos(a) * .20, .11, 1.80 + math.sin(a) * .20), (math.cos(a) * .28, .11, 1.80 + math.sin(a) * .28), .014, C.metal if a < math.pi / 2 else C.brilho, H, n=4) for a in np.linspace(0, math.pi, 11)]; tubo([(math.cos(a) * .20, .11, 1.80 + math.sin(a) * .20) for a in np.linspace(rad(-20), rad(200), 30)], .010, C.metal, H)
    # temas
    if tem("chamas") and n > 1: chama((0, .02 if f != 1 else .15, 1.88 if f != 1 else 2.02), .22 + .10 * t, .040, C.fogo, H, (0, .35, 1), n, 6)
    if tem("fios_raio"): [tubo([V((s * (.10 + .035 * i + .02 * (i % 2)), -.02 + .02 * i, 1.78 + .055 * i * (1 if i % 2 else .8))) for i in range(5)], [.008, .007, .006, .005, .001], C.brilho, H, 6) for s in (-1, 1)]
    if tem("cristais") and f != 1: [cristal(volta(CAB, a, 1.76, .045) + V((0, .01, .01)), .10 + .07 * t * (i == 3), .020, C.vidro, H, (math.cos(a) * .55, math.sin(a) * .35, 1)) for i, a in enumerate(np.linspace(rad(-160), rad(-20), 7))]
    if tem("runas", "runas_orbita") and f not in (1, 3): [runa(F(u, v) + (F(u, v) - V((0, .02, 1.68))).normalized() * .012, .045, C.brilho, H, F(u, v) - V((0, .02, 1.68)), i + n) for i, (u, v) in enumerate(((.10, .30), (.90, .30), (.12, .52), (.88, .52)))]
    if tem("fissuras"): [tubo([F(.5 + s * x, v) + V((s * .012, .004, .004)) for x, v in ((.45, .15), (.38, .30), (.41, .45), (.32, .60), (.30, .75))], [.004, .008, .006, .007, .003], C.brilho, H, 6) for s in (-1, 1)]


# ------------------------------------------------------------------ toga
def toga():
    n, t = C.n, C.t; T_ = {"pelvis", "spine_01", "spine_02", "spine_03", "clavicle_l", "clavicle_r", "upperarm_l", "upperarm_r", "lowerarm_l", "lowerarm_r", "neck_01"}; larga = .030 + .055 * min(1, t * 1.5)
    casca(T_, .016, C.pano, [((0, 0, .97), (0, 0, -1)), ((0, 0, 1.57), (0, 0, 1)), ((.655, 0, 0), (1, 0, 0)), ((-.655, 0, 0), (-1, 0, 0))], .3, lambda co: larga * max(0, min(1, (abs(co.x) - .42) / .22)) ** 1.6 + .006 * math.sin(co.x * 60) * (abs(co.x) > .30), .010, alisa=5)
    for l, s in LADOS:                                       # punho largo caindo da manga, com friso
        r0, r1 = .068 + larga * .6, .080 + larga * 1.45; q = .05 + .11 * min(1, t * 1.4)
        def G(u, v, s=s): g = TAU * u; x = .60 + .085 * v; ab = max(0, -math.cos(g)); return V((s * x, .072 + math.sin(g) * (r0 + (r1 - r0) * v) * .85, 1.450 + math.cos(g) * (r0 + (r1 - r0) * v) - q * ab ** 2 * v))
        grade(G, 30, 5, C.pano, "lowerarm_" + l, .009, None, True); tubo([G(u, 1) for u in np.linspace(0, 1, 31)], .0095, C.fio, "lowerarm_" + l, 7); grade(lambda u, v, G=G, s=s: V((s * .072, 0, 1.450)) * 0 + G(u, .30 + .66 * v).lerp(V((s * (.60 + .085 * (.30 + .66 * v)), .072, 1.450)), .10), 24, 3, C.forro, "lowerarm_" + l, .003, None, True)
        if tem("barrado") or n > 9: tubo([G(u, .45) + (G(u, .45) - V((s * .638, .072, 1.45))) * .06 for u in np.linspace(0, 1, 31)], .006, C.brilho if n > 12 else C.fio, "lowerarm_" + l, 6)
    # saia longa em duas camadas: a de baixo inteira, a de cima aberta na frente
    comp = .22 - .10 * t; F1, p1 = saiote(C.pano2, 1.03, comp + .06, (.180, .150), (.285 + .05 * t, .245 + .04 * t), .06 if n == 0 else 0, n, dob=.05, nd=10, barra=C.fio, rb=.009, segue=.68)
    ab = 22 + 14 * t; F2, p2 = saiote(C.pano, 1.045, comp, (.190, .160), (.325 + .07 * t, .280 + .06 * t), 0, n, rad(-90 + ab), rad(270 - ab), .06, 9, C.fio, 60, 16, 7 if tem("gola_grande") else 0, .011, segue=.62)
    if tem("barrado", "runas", "runas_orbita", "estrelas"): bordado(F2, [(u, .90) for u in np.linspace(0, 1, 60)], C.fio, .0065, p2, fora=(0, 0, 0)).scale = (1.012, 1.012, 1)
    # peito: gola em V, estola na frente
    cinto_ = lambda z, o=.034: [tronco(a, z + .012 * math.sin(a + 1.2), o) for a in np.linspace(0, TAU, 44)]
    def E(s): return lambda u, v: (lambda p: V((p.x, p.y, p.z)))(tronco(rad(-90) + s * (rad(8 + 32 * v ** 1.4) + rad(16 + 9 * v) * u), 1.02 + .51 * v, .034 + .004 * math.sin(math.pi * u)))
    if n >= 1:
        for s in (-1, 1): grade(E(s), 7, 20, C.pano2 if n % 2 else C.forro, S3, .010, borda=C.fio, rb=.006)
        lst = C.lista[-8:] if False else None
    anel(TOR, 1.075, 1.150, .036, .036, C.couro if n < 4 else C.pano2, S1, nu=44, nv=2, borda=C.couro if n < 1 else C.fio, rb=.008)
    if n < 2: tubo(cinto_(1.11, .046), .014, C.couro if n else mat("corda", (.34, .24, .13), (.10, .06, .03), 40, .9, 0, 1., .01, .2), S1, 7, .1); [tubo(bez([(s * .02, -.155, 1.10), (s * .05, -.19, 1.0), (s * .035, -.185, .80)]), [.010] * 14 + [.014, .012], C.couro if n else mat("corda", (1, 1, 1)), P, 7, .1) for s in (-1, 1)]
    else: bola((0, -.160, 1.112), .030, C.gema, S1, (1, .55, 1)); torno([(.032, -.006), (.044, -.004), (.044, .006), (.032, .008)], C.metal, S1, (0, -.156, 1.112), giro=Matrix.Rotation(rad(90), 3, "X"), seg=22)
    if n == 0: [malha([tronco(rad(-90 + a0), z0, .024), tronco(rad(-90 + a1), z0 + .01, .024), tronco(rad(-90 + a1 - 2), z0 + .075, .024), tronco(rad(-90 + a0 + 1), z0 + .07, .024)], [(0, 1, 2, 3)], C.fio, osso=S3, esp=.008) for a0, a1, z0 in ((18, 42, 1.28), (-46, -26, 1.38))]; tubo([tronco(rad(-90), z, .022) for z in (1.16, 1.25, 1.35, 1.45, 1.50)], .005, C.fio, S3)
    if tem("bolsos"): [(caixa(tronco(rad(-90 + a), 1.035, .055), (.085, .045, .085), C.couro, P, .012), bola(tronco(rad(-90 + a), 1.045, .080), .009, C.metal, P)) for a in (-62, 62, -105)]; [tubo([V((.10 + .02 * k, -.145, 1.10)), V((.10 + .02 * k, -.165, 1.17))], .010, C.pano2 if k % 2 else mat("papel", (.70, .60, .40), (.45, .34, .18), 20, .8), S1, 7) for k in range(3)]
    fr = lambda x, z, o=.046: min((tronco(a, z, o) for a in np.linspace(rad(-170), rad(-10), 60)), key=lambda p: abs(p.x - x))
    # gola alta
    if tem("gola", "gola_grande"):
        g = tem("gola_grande"); h = .16 if g else .10
        def Gg(u, v): a = rad(-52) + rad(284) * u; p = volta(TOR, a, 1.525, .034); e = 1 + (.55 if g else .40) * v; tr = .5 + .5 * math.sin(a); return V((p.x * e, .03 + (p.y - .03) * e + .02 * v * tr, 1.505 + h * v * (.45 + .75 * tr) + .018 * (abs(math.sin(u * math.pi * 5)) if g else 0) * v))
        grade(Gg, 40, 7, C.pano, S3, .010, borda=C.fio, rb=.009); grade(lambda u, v: Gg(.02 + .96 * u, .05 + .88 * v).lerp(V((0, .02, 1.60)), .05), 34, 5, C.pano2, S3, .003)
        bola((0, -.150, 1.468), .026, C.gema, S3, (1, .5, 1.2)); [corrente([(s * .10, -.110, 1.50), (s * .05, -.150, 1.462), (0, -.158, 1.455)], C.metal, S3, .024, .005) for s in (-1, 1)]
    # ---- temas
    if tem("chamas") and n > 1: L0 = len(C.lista); [chama(F2(u, .985), .15 + .06 * t, .026, C.fogo, None, (F2(u, 1) - V((0, .02, F2(u, 1).z))).normalized() * .35 + V((0, 0, 1)), i, 3) for i, u in enumerate(np.linspace(.03, .97, 11))]; [pesa(o, p2) for o in C.lista[L0:]]
    if tem("fissuras"): L0 = len(C.lista); [tubo([F2(u0 + x, v) * 1.0 + (F2(u0 + x, v) - V((0, .02, F2(u0 + x, v).z))) * .02 for x, v in ((0, .98), (.02, .80), (-.015, .62), (.01, .45), (0, .30))], [.009, .008, .007, .005, .002], C.brilho, None, 6) for u0 in np.linspace(.08, .92, 8)]; [pesa(o, p2) for o in C.lista[L0:]]; [tubo([fr(s * x, z) for x, z in ((.03, 1.18), (.07, 1.26), (.05, 1.34), (.11, 1.42), (.10, 1.48))], [.004, .008, .006, .007, .002], C.brilho, S3, 6) for s in (-1, 1)]
    if tem("fios_raio"):
        [tubo([fr(s * (x + .018 * (i % 2)), z, .044) for i, (x, z) in enumerate(zip(np.linspace(.13, .03, 9), np.linspace(1.48, 1.16, 9)))], .0055, C.brilho, S3, 5) for s in (-1, 1)]; L0 = len(C.lista)
        for u0 in np.linspace(.06, .94, 8): tubo([F2(u0 + .018 * (1 if i % 2 else -1), v) * 1.0 + (F2(u0, v) - V((0, .02, F2(u0, v).z))) * .025 for i, v in enumerate(np.linspace(.35, .98, 9))], [.0075 * (.4 + .6 * i / 8) for i in range(9)], C.brilho, None, 5)
        [pesa(o, p2) for o in C.lista[L0:]]
    if tem("fitas"):                                       # fitas de seda soltas ao vento, presas na cintura
        L0 = len(C.lista)
        for i, a in enumerate((-150, -30, 35, 90, 145)):
            b = tronco(rad(a), 1.08, .045); d = V((math.cos(rad(a)), math.sin(rad(a)), 0)); x = d.cross(V((0, 0, 1))); fa = i * 1.7
            grade(lambda u, v, b=b, d=d, x=x, fa=fa: b + d * (.05 + .20 * v + .04 * math.sin(v * 7 + fa)) + x * ((u - .5) * (.060 - .03 * v) + .06 * math.sin(v * 5 + fa) * v) - V((0, 0, .75 * v)), 3, 26, C.pano2, None, .004, borda=C.fio, rb=.004)
        [pesa(o, p2) for o in C.lista[L0:]]
    if tem("runas", "runas_orbita"): [runa(fr(x, z, .050), .062, C.brilho, S3, (x * 3, -1, 0), i + n) for i, (x, z) in enumerate(((-.115, 1.40), (.115, 1.40), (-.10, 1.27), (.10, 1.27)))]; L0 = len(C.lista); [runa(F2(u, .74) + (F2(u, .74) - V((0, .02, F2(u, .74).z))) * .035, .095, C.brilho, None, F2(u, .74) - V((0, .02, F2(u, .74).z)), i + n, .007) for i, u in enumerate(np.linspace(.07, .93, 9))]; [pesa(o, p2) for o in C.lista[L0:]]
    if tem("runas_orbita"):
        for i in range(7): a = TAU * i / 7 + .3; p = V((math.cos(a) * .40, .03 + math.sin(a) * .36, 1.18 + .07 * math.sin(a * 2 + n))); runa(p, .11, C.brilho, S1, (math.cos(a), math.sin(a), 0), i * 3 + n, .010)
    if tem("cristais"): [cristal(tronco(rad(-90 + s * a), 1.045, .05), .11 + .04 * (k % 2), .020, C.vidro, P, (s * math.sin(rad(a)), -math.cos(rad(a)), .55)) for s in (-1, 1) for k, a in enumerate((18, 38, 60, 84))]
    if tem("engrenagens"):
        for x, z, r in ((-.095, 1.33, .046), (.10, 1.40, .038), (-.055, 1.25, .030)):
            p = fr(x, z, .044); M_ = olhar((x * 2.5, -1, 0)); torno([(r * .5, -.006), (r * .9, -.006), (r * .9, .006), (r * .5, .006), (r * .5, -.006)], C.metal, S3, p, giro=M_ @ Matrix.Rotation(rad(90), 3, "X"), seg=20, liso=False); [caixa(p + M_ @ V((math.cos(a) * r, 0, math.sin(a) * r)), (r * .24, .012, r * .28), C.metal, S3, 0, M_ @ Matrix.Rotation(-a, 3, "Y")) for a in np.linspace(0, TAU, 11)[:-1]]; bola(p, r * .28, C.gema, S3)
        L0 = len(C.lista)
        for i, u in enumerate(np.linspace(.06, .94, 12)): p = F2(u, .84); d = (p - V((0, .02, p.z))).normalized(); r = .046 if i % 2 else .034; M_ = olhar(d); p = p + d * .018; torno([(r * .55, -.006), (r * .95, -.006), (r * .95, .006), (r * .55, .006), (r * .55, -.006)], C.metal, None, p, giro=M_ @ Matrix.Rotation(rad(90), 3, "X"), seg=18, liso=False); [caixa(p + M_ @ V((math.cos(a) * r * 1.05, 0, math.sin(a) * r * 1.05)), (r * .26, .012, r * .3), C.metal, None, 0, M_ @ Matrix.Rotation(-a, 3, "Y")) for a in np.linspace(0, TAU, 9)[:-1]]
        [pesa(o, p2) for o in C.lista[L0:]]
    if tem("sol"): c_ = fr(0, 1.34, .058); bola(c_, .036, C.brilho, S3, (1, .5, 1)); [ponta(c_ + V((math.cos(a) * .042, 0, math.sin(a) * .042)), c_ + V((math.cos(a) * (.098 if i % 2 == 0 else .072), .010, math.sin(a) * (.098 if i % 2 == 0 else .072))), .011, C.metal, S3, n=4, S=5) for i, a in enumerate(np.linspace(0, TAU, 17)[:-1])]
    if tem("estrelas"): L0 = len(C.lista); [estrela(F2(u, v) + (F2(u, v) - V((0, .02, F2(u, v).z))) * .03, r, F2(u, v) - V((0, .02, F2(u, v).z))) for u, v, r in ((.10, .60, .034), (.22, .78, .042), (.34, .55, .030), (.50, .72, .046), (.64, .52, .032), (.78, .80, .040), (.90, .60, .034))]; [pesa(o, p2) for o in C.lista[L0:]]


def estrela(p, r, d, osso=None, m=None, pts=4):
    G = olhar(d); p = V(p); vs = [p + G @ V((math.cos(TAU * i / (2 * pts) + math.pi / 2) * r * (1 if i % 2 == 0 else .30), 0, math.sin(TAU * i / (2 * pts) + math.pi / 2) * r * (1 if i % 2 == 0 else .30))) for i in range(2 * pts)] + [p + G @ V((0, -.012, 0))]
    return malha(vs, [(i, (i + 1) % (2 * pts), 2 * pts) for i in range(2 * pts)], m or C.brilho, False, osso, .003, nome="estrela")


# ------------------------------------------------------------------ mantelete
def mantelete():
    n, t = C.n, C.t; k = 1 + .30 * t; cam = 1 + (n > 3) + (n > 11)
    for l, s in LADOS:
        cl = "clavicle_" + l; o = V((s * .205, .055, 1.475)); ei = V((s * .45, -.03, .89)).normalized(); X = V((0, 1, 0)); Y = V((s * .89, 0, -.45)).normalized()
        for c in range(cam):
            r = (.120 + .034 * (cam - 1 - c)) * k; h = (.074 + .010 * c) * k
            def F(u, v, r=r, h=h, c=c): a = TAU * u; q = v * math.pi / 2; pr = 1 + .055 * math.sin(a * 11 + c) * (1 - v) + (.10 * abs(math.sin(a * 3.5)) * (1 - v) if n > 7 else 0); return o + (X * math.cos(a) * 1.02 + Y * math.sin(a) * 1.18) * r * pr * math.cos(q) + ei * (h * math.sin(q) + .010 * c) - V((0, 0, .055 * (1 - v) ** 2 * max(0, math.sin(a))))
            grade(F, 56, 9, (C.pano, C.pano2)[(c + cam) % 2], cl, .009, None, True, C.fio, .0085)
        em = lambda a, v: F(a / TAU, v)
        topo = em(rad(90), .55)
        if n > 1: bola(o + ei * (h + .016), .024 * k, C.gema, cl, (1, 1, .7)); torno([(.026 * k, 0), (.038 * k, .004), (.026 * k, .010)], C.metal, cl, o + ei * (h + .006), giro=ei.to_track_quat("Z", "Y").to_matrix(), seg=18)
        if tem("gola_grande"): [ponta(em(rad(a), .30), em(rad(a), .30) + (em(rad(a), .3) - o).normalized() * .07 + V((0, 0, .15 * k)), .020, C.metal, cl, (s * .05, 0, 0), 8) for a in (30, 62, 94, 126, 158)]
        if tem("chamas") and n > 1: chama(o + ei * h, .22 * k, .040 * k, C.fogo, cl, (s * .15, .2, 1), n + s, 6)
        if tem("cristais"): [cristal(em(rad(a), .45), (.12 + .06 * (a == 90)) * k, .023 * k, C.vidro, cl, (em(rad(a), .45) - o).normalized() + V((0, 0, .8))) for a in (35, 62, 90, 118, 145)]
        if tem("fios_raio"): [tubo([em(rad(a + 7 * (i % 2)), v) + (em(rad(a), v) - o).normalized() * .012 for i, v in enumerate(np.linspace(0, .9, 6))], .0065, C.brilho, cl, 5) for a in (20, 70, 120, 170)]; [tubo([topo + V((s * .03 * i, .012 * (-1) ** i, .035 * i + .02 * (i % 2))) for i in range(5)], [.008, .007, .006, .004, .001], C.brilho, cl, 5)]
        if tem("fissuras"): [tubo([em(rad(a + 9 * math.sin(i * 2.2)), v) + (em(rad(a), v) - o).normalized() * .008 for i, v in enumerate(np.linspace(0, .9, 7))], [.003, .008, .006, .008, .006, .005, .002], C.brilho, cl, 5) for a in (45, 100, 150)]
        if tem("runas", "runas_orbita"): runa(em(rad(90), .25) + (em(rad(90), .25) - o).normalized() * .018, .085 * k, C.brilho, cl, em(rad(90), .25) - o, n * 2 + (s > 0), .008)
        if tem("sol"): c_ = em(rad(90), .42) + Y * .020; d = (Y + ei * .4).normalized(); G = olhar(d); bola(c_, .030, C.brilho, cl); [ponta(c_ + G @ V((math.cos(a) * .035, 0, math.sin(a) * .035)), c_ + G @ V((math.cos(a) * .10, 0, math.sin(a) * .10)), .011, C.metal, cl, n=4, S=5) for a in np.linspace(0, TAU, 13)[:-1]]
        if tem("estrelas") and not tem("sol"): estrela(em(rad(90), .35) + Y * .018, .060 * k, Y + ei * .4, cl)
        if tem("engrenagens"): r_ = .075 * k; c_ = o + ei * (h + .02) + Y * .03; M_ = olhar(ei + Y * .4); torno([(r_ * .55, -.008), (r_ * .9, -.008), (r_ * .9, .008), (r_ * .55, .008), (r_ * .55, -.008)], C.metal, cl, c_, giro=M_ @ Matrix.Rotation(rad(90), 3, "X"), seg=24, liso=False); [caixa(c_ + M_ @ V((math.cos(a) * r_, 0, math.sin(a) * r_)), (r_ * .22, .016, r_ * .28), C.metal, cl, 0, M_ @ Matrix.Rotation(-a, 3, "Y")) for a in np.linspace(0, TAU, 13)[:-1]]
        if tem("fitas"): [grade(lambda u, v, q=q: em(rad(60 + 40 * q), 0) + V((s * (.02 + .09 * v + .02 * math.sin(v * 6 + q)), .05 * v + .03 * math.sin(v * 5 + q * 2) + (u - .5) * .045, -.36 * v)), 3, 16, C.pano2, cl, .004, borda=C.fio, rb=.0035) for q in range(3)]
    if n == 0: tubo([(-.13, -.095, 1.475), (-.05, -.140, 1.452), (.05, -.140, 1.452), (.13, -.095, 1.475)], .009, C.couro, S3, 6)


# ------------------------------------------------------------------ luvas, calças e sapatos
def luvas():
    n, t = C.n, C.t; D = {f"{d}_{i:02d}_{s}" for d in ("index", "middle", "ring", "pinky", "thumb") for i in (1, 2, 3) for s in "lr"}; casca({"hand_l", "hand_r", "lowerarm_l", "lowerarm_r"} | D, .006, C.couro if n < 3 else C.forro, [((.60, 0, 0), (-1, 0, 0))], .3, esp=.004); casca({"hand_r", "lowerarm_r"} | D, .006, C.couro if n < 3 else C.forro, [((-.60, 0, 0), (1, 0, 0))], .3, esp=.004)
    for l, s in LADOS:
        ha, lo = "hand_" + l, "lowerarm_" + l; membro((s * .645, .066, 1.451), (s * .712, .064, 1.453), .054 + .012 * t, .046, C.pano2 if n else C.couro, lo, 3, 22, borda=C.fio); c_ = V((s * .765, .050, 1.484))
        if n > 1: bola(c_, .015 + .006 * t, C.gema, ha, (1, 1, .6)); tubo([c_ + V((math.cos(a) * .024, math.sin(a) * .024, -.002)) for a in np.linspace(0, TAU, 15)], .005, C.metal, ha, 6)
        if tem("chamas") and n > 1: chama(c_ + V((0, 0, .005)), .13, .024, C.fogo, ha, (s * -.4, .1, 1), n + s)
        if tem("cristais"): [cristal((s * (.70 + .03 * i), .02 + .035 * i, 1.480), .075, .013, C.vidro, ha, (s * -.3, -.3 + .3 * i, 1)) for i in range(3)]
        if tem("fios_raio", "fissuras", "runas", "runas_orbita", "galaxia"):
            for d in ("index", "middle", "ring", "pinky"): b = C.arm.data.bones[f"{d}_01_{l}"]; tubo([c_ + V((0, 0, .002)), V(b.head_local) + V((0, 0, .022)), V(C.arm.data.bones[f"{d}_02_{l}"].head_local) + V((0, 0, .017))], .0045, C.brilho, ha, 5)
        if tem("engrenagens", "sol", "estrelas"): estrela(c_ + V((0, 0, .012)), .040, (0, 0, 1), ha, C.metal, 6)


def calcas():
    n, t = C.n, C.t; casca({"thigh_l", "thigh_r", "calf_l", "calf_r", "pelvis"}, .013, C.pano2 if n else C.forro, [((0, 0, 1.05), (0, 0, 1)), ((0, 0, .17), (0, 0, -1))], .4, lambda co: .010 * math.sin(co.z * 55) * (co.z < .55) * .5 + .012 * (co.z < .60), .006, alisa=4)
    anel(TOR, 1.015, 1.055, .022, .022, C.couro, P, nu=40, nv=1, esp=.008)
    for l, s in LADOS:
        ca, th = "calf_" + l, "thigh_" + l; x = s * .114; membro((x, .085, .235), (x, .088, .165), .066, .062, C.fio if n > 1 else C.couro, ca, 2, 20)
        for a in (90,): tubo([(x + s * (.105 - .02 * q), .035 + .02 * q, z) for q, z in zip(np.linspace(0, 1, 9), np.linspace(.92, .22, 9))], .006, C.brilho if n > 6 else C.fio, None, 6); pesa(C.lista[-1], lambda co, th=th, ca=ca: {th: 1} if co.z > .54 else {ca: 1})
        if n > 5: chapa([(0, .055), (.040, 0), (0, -.065), (-.040, 0)], .012, C.metal, Matrix.Translation((x + s * .01, -.045, .545)), ca); bola((x + s * .01, -.055, .545), .016, C.gema, ca, (1, .6, 1))
        if tem("runas", "runas_orbita"): runa((x + s * .088, .05, .40), .09, C.brilho, ca, (s, -.3, 0), n)
        if tem("chamas") and n > 1: [chama((x + math.cos(a) * .058, .088 + math.sin(a) * .058, .175), .10, .018, C.fogo, ca, (math.cos(a) * .4, math.sin(a) * .4, 1), i, 2) for i, a in enumerate(np.linspace(0, TAU, 6)[:-1])]


def sapatos():
    n, t = C.n, C.t
    for l, s in LADOS:
        fo, ba, ca = "foot_" + l, "ball_" + l, "calf_" + l; x = s * .114; casca({fo, ba, ca}, .012, C.couro if n < 3 else C.pano2, [((0, 0, .15), (0, 0, 1))], .3, esp=.006, alisa=3); cur = .03 + .06 * t
        P_ = bez([(x + s * .008, -.120, .035), (x + s * .010, -.215, .030), (x + s * .010, -.250 - cur, .05 + cur * .6), (x + s * .010, -.215 - cur * .4, .10 + cur)], 12); tubo(P_, [.044 * (1 - i / 11) ** .8 + .004 for i in range(12)], C.couro if n < 3 else C.pano2, ba, 14, 0, .8)
        if n > 1: bola(P_[-1], .013, C.gema, ba)
        membro((x, .092, .185), (x, .090, .125), .070 + .02 * t, .058, C.pano if n else C.couro, ca, 2, 24, borda=C.fio, forma=lambda v, g: .010 * abs(math.sin(g * 3)) * (1 - v)); caixa((x + s * .008, -.02, .008), (.112, .250, .018), C.couro, fo, .006)
        if n > 2: chapa([(-.026, -.02), (.026, -.02), (.026, .02), (-.026, .02)], .010, C.metal, Matrix.Translation((x + s * .008, -.045, .102)) @ Matrix.Rotation(rad(-55), 4, "X"), fo)
        if tem("chamas") and n > 1: chama((x, .13, .09), .13, .024, C.fogo, fo, (0, .8, .8), n)
        if tem("fitas", "fios_raio", "gola_grande"): [pena((x + s * .062, .085, .125), (s * .45, .75, .45 + .25 * k), .13, C.pano2, ca, (0, 0, 1)) for k in range(3)]


# ------------------------------------------------------------------ capa
def capa():
    n, t = C.n, C.t; m = C.pano; pt = (0, 0, 1, 3, 2, 3, 1, 4, 1, 5, 1, 3, 1, 2, 1, 1, 3, 1, 1, 5, 3)[n]
    F, pes = manto(m, .40 + .10 * t, 1.505, .30 - .18 * t, .16 if n in (0, 3, 7) else 0, .024, n, C.fio, .058 + .012 * t, .85 + .35 * t, 0, pontas=0 if pt == 1 else pt, bainha=.012)
    grade(lambda u, v: F(.02 + .96 * u, .01 + .965 * v) - V((0, .013, 0)), 30, 30, C.pano2, None, .003, nome="p_capa_f"); pesa(C.lista[-1], pes)
    torno([(.120, 1.492), (.142, 1.470), (.128, 1.510), (.106, 1.530)], C.pano2, S3, (0, .045, 0), (1.12, .98), seg=36, onda=lambda a, i: 1 + .03 * math.sin(a * 9 + i)); [(bola((s * .105, -.098, 1.482), .024, C.gema if n > 1 else C.metal, S3), torno([(.024, 0), (.034, .003), (.024, .008)], C.metal, S3, (s * .105, -.100, 1.482), giro=Matrix.Rotation(rad(90), 3, "X"), seg=16)) for _, s in LADOS]
    corrente([(-.10, -.115, 1.478), (0, -.165, 1.452), (.10, -.115, 1.478)], C.metal, S3, .026, .005) if n > 0 else tubo([(-.10, -.115, 1.478), (0, -.160, 1.455), (.10, -.115, 1.478)], .008, C.couro, S3)
    L0 = len(C.lista); tr = lambda u, v, d=.014: F(u, v) + V((0, d, 0))
    if n > 1 and not tem("galaxia"): tubo([tr(u, .90 if pt in (0, 1) else .72) for u in np.linspace(.03, .97, 40)], .007, C.fio)
    c = (.5, .42)
    if tem("sol"): [tubo([tr(c[0] + math.cos(a) * r0, c[1] - math.sin(a) * r0 * .55), tr(c[0] + math.cos(a) * r1, c[1] - math.sin(a) * r1 * .55)], [.012, .002], C.brilho) for a, r0, r1 in [(TAU * i / 16, .15, .33 if i % 2 == 0 else .25) for i in range(16)]]; tubo([tr(c[0] + math.cos(a) * .13, c[1] - math.sin(a) * .13 * .55) for a in np.linspace(0, TAU, 30)], .012, C.metal)
    elif tem("engrenagens"):
        for q, (cx, cv, r) in enumerate(((.42, .36, .20), (.66, .55, .14))): tubo([tr(cx + math.cos(a) * r * (1.13 if int(a / TAU * 24) % 2 else 1), cv - math.sin(a) * r * .55 * (1.13 if int(a / TAU * 24) % 2 else 1)) for a in np.linspace(0, TAU, 97)], .008, C.metal); tubo([tr(cx + math.cos(a) * r * .5, cv - math.sin(a) * r * .28) for a in np.linspace(0, TAU, 20)], .008, C.brilho)
    elif tem("estrelas") and n > 5: pts = [(.30, .30), (.46, .22), (.62, .33), (.55, .48), (.70, .60), (.40, .62)]; [estrela(tr(u, v, .02), .036, (0, 1, .1)) for u, v in pts]; [tubo([tr(*a), tr(*b)], .0035, C.fio) for a, b in zip(pts, pts[1:])]
    elif tem("fios_raio"): [tubo([tr(.5 + s * (.05 + .055 * i + .05 * (i % 2)), .18 + .095 * i) for i in range(8)], [.011 * (1 - i / 9) for i in range(8)], C.brilho) for s in (-1, 1)]
    elif tem("chamas", "fissuras"): [tubo([tr(u + .03 * math.sin(v * 14 + i), v) for v in np.linspace(.97, .97 - h, 9)], [.012 * (1 - j / 9) + .001 for j in range(9)], C.brilho) for i, (u, h) in enumerate(((.08, .40), (.22, .55), (.36, .35), (.5, .65), (.64, .38), (.78, .55), (.92, .40)))]
    elif n > 1: [runa(tr(u, v, .018), .13, C.brilho, None, (0, 1, .1), i + n, .010) for i, (u, v) in enumerate(((.5, .30), (.32, .50), (.68, .50), (.5, .66)))]
    if tem("chamas") and n > 1: [chama(tr(u, .98, 0), .16 + .06 * t, .028, C.fogo, None, (0, .25, 1), i, 3) for i, u in enumerate(np.linspace(.06, .94, 8))]
    if tem("cristais"): [cristal(tr(u, .97, 0), .12, .020, C.vidro, None, (0, .6, .5)) for u in np.linspace(.08, .92, 8)]
    if tem("runas_orbita"): [runa(tr(u, .12 + .04 * math.sin(i * 2), .10), .10, C.brilho, None, (0, 1, .2), i + 9, .009) for i, u in enumerate((.12, .5, .88))]
    [pesa(o, pes) for o in C.lista[L0:]]


PECAS = {"cabeca": capuz, "peito": toga, "ombros": mantelete, "maos": luvas, "pernas": calcas, "pes": sapatos, "capa": capa}
