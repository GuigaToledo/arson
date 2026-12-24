# Couros, peles, cascas e escamas do Druida: sete peças por conjunto, cada nível com o seu bicho ou planta.
from conj_base import *
import conj_base as B
import conj_itens as J

LADOS = (("l", 1), ("r", -1))
S3, S2, S1, P = "spine_03", "spine_02", "spine_01", "pelvis"


def materiais():
    c, d, l = C.cor, C.det, C.luz; n = C.n; duro = tem("casca", "pedras", "escamas", "escamas_dragao")
    C.couro = couro("couro", vezes(c, 1.15), mis(vezes(c, .35), (.03, .015, .008), .4)); C.couro2 = couro("couro2", mis(vezes(c, .55), (.075, .040, .020), .45)); C.tira = couro("tira", (.10, .055, .028), None, 26, .2)
    C.pano = pano("pano", mis(vezes(c, .9), vezes(d, .4), .25)); C.forro = pano("forro", mis(vezes(c, .5), (.05, .04, .03), .5)); C.fio = couro("fio", mis(d, (.30, .20, .10), .35), vezes(d, .3), 30, .2); C.corda = mat("corda", (.27, .19, .10), (.08, .05, .025), 40, .95, 0, 1., .01, .2)
    C.pelo = mat("pelo", mis(d, (.22, .16, .10), .25), mis(vezes(c, .6), vezes(d, .3), .5), 34, .95, 0, .5, .01, .3, estica=(1, 1, .3), pelo=.6); C.folha = mat("folha", mis((.10, .22, .035), vezes(d, .8), .3), (.03, .07, .012), 9, .6, 0, .5, .006, .4)
    C.casca = mat("casca", mis((.15, .085, .042), c, .5), (.030, .016, .010), 7, .85, 0, 1., .03, .5, estica=(5, 5, .9)); C.pedra = mat("pedra", mis((.20, .20, .19), c, .3), (.05, .05, .05), 7, .85, 0, 1., .03, .6)
    C.escama = mat("escama", mis(vezes(d, .5), vezes(c, 1.2), .4), vezes(c, .35), 26, .34, .1, .8, .01, .6, verniz=.4); C.metal = ferro("metal", mis(d, (.42, .30, .16), .5), None, .4); C.osso = osso(); C.pena = mat("pena", (.040, .040, .070) if n == 10 else mis(d, c, .55), vezes(c, .5), 14, .5, .05, .6, .006, .4)
    lz = max(l) > .02; C.brilho = luz("brilho", l, 2.2) if lz else C.fio; C.fogo = chama_mat("fogo", l); C.gema = gema("gema", l if lz else (.20, .10, .04), 1.2 if lz else 0); C.vidro = mat("vidro", mis(l, (1, 1, 1), .4), l, 4, .06, .15, .1, .003, .7, emi=l, forca=.45, verniz=1.); C.flor = mat("petala", mis(l, (.8, .3, .45), .45), mis(d, (.6, .1, .2), .4), 6, .5, 0, .3, .004, .1, emi=l, forca=.10)
    C.cera = mat("cera", (.62, .34, .06), (.28, .12, .02), 12, .5, 0, .6, .012, .4, verniz=.3); C.prin = C.casca if tem("casca") else (C.escama if tem("escamas", "escamas_dragao", "serpente") else C.couro)
    J._mats(); C.R = random.Random(n * 3 + 1)


def mechas(pts, tam, osso, n=7, m=None, abre=.6):
    """gola de pelo: pts = [(posição, direção)]"""
    [tufo(p, d, tam, m or C.pelo, osso, n, abre, i) for i, (p, d) in enumerate(pts)]


def escamas(F, us, vs, tam, m, osso, baixo=(0, 0, -1), centro=(0, .03), alt=None):
    for j, v in enumerate(vs):
        for i, u in enumerate(us):
            p = V(F(u + (.5 / len(us) if j % 2 else 0), v)); o = V((p.x - centro[0], p.y - centro[1], 0)).normalized(); folha(p + o * .006, V(baixo) + o * .30, tam, (alt if alt and (i * 3 + j) % 7 == 0 else m), osso, o, .85, .10)


# ------------------------------------------------------------------ cabeça
def cabeca_():
    n, t = C.n, C.t; H = "Head"
    def F(u, v, folga=.026, cauda=.10):
        a = rad(-90 + 42) + rad(276) * u; z = 1.49 + .375 * v; p = volta(CAB, a, min(1.79, z), folga + .010 * math.sin(a * 5) * (1 - v)); q = max(0, (v - .60) / .40); k = math.cos(q * math.pi / 2) ** .75; b = (abs(u - .5) * 2) ** 8
        return V((p.x * k * (1 + .10 * (1 - v)), (p.y - .02) * k + .02 - .024 * b * (1 - .3 * v) + cauda * q ** 2.2 * .55, min(z, 1.80) + .055 * math.sin(q * math.pi / 2)))
    def capuz(m=None, forro=True, barra=None): grade(F, 46, 24, m or C.pano, H, .010); [tubo([F(u, v) for v in np.linspace(0, 1, 25)], .010, barra or C.fio, H, 7) for u in (0, 1)]; forro and grade(lambda u, v: F(.012 + u * .976, v * .985).lerp(V((0, .02, 1.68)), .06), 36, 18, C.forro, H, .003); anel(TOR, 1.45, 1.56, .046, .030, m or C.pano, S3, nu=50, nv=4, borda=barra or C.fio, rb=.007, forma=lambda a, v: (0, 0, .008 * math.sin(a * 9) * (1 - v)))
    def gola(m=None): anel(TOR, 1.45, 1.55, .046, .030, m or C.pano, S3, nu=50, nv=4, borda=C.fio, rb=.007, forma=lambda a, v: (0, 0, .008 * math.sin(a * 9) * (1 - v)))
    topo = V((0, .0, 1.86))
    if tem("mascara_bico"):
        capuz(C.pena); J.C = C; m = C.pena; grade(lambda u, v: volta(CAB, rad(-170 + 160 * u), 1.70 + .10 * v, .040), 16, 4, C.couro2, H, .010, borda=C.metal); lam = bez([(0, -.150, 1.735), (0, -.24, 1.735), (0, -.31, 1.68), (0, -.32, 1.61)], 12); tubo(lam, [.040 * (1 - (i / 11) ** 1.4) + .002 for i in range(12)], C.osso, H, 10, .04); [bola((s * .045, -.140, 1.752), .017, C.gema, H, seg=10) for s in (-1, 1)]
        for j in range(4): [pena(F(u, .55 + .14 * j) + V((0, .01, 0)), F(u, .55 + .14 * j) - V((0, -.10, 1.66)) + V((0, .22, .05 - .04 * j)), .16, m, H, (0, 0, 1)) for u in np.linspace(.12, .88, 7)]
    elif tem("pele", "pele_grande") and not tem("galhada", "favos") and n not in (19,):    # pele de bicho com a cabeça sobre o capuz
        capuz(C.pelo, barra=C.pelo); k = 1.35 + .25 * tem("pele_grande"); L0 = len(C.lista); J.lobo((0, -.035, 1.885), k, m=C.pelo if n != 14 else None); [prende_(o, H) for o in C.lista[L0:]]; mechas([(F(u, v), F(u, v) - V((0, -.05, 1.70)) + V((0, 0, -.10))) for v in (.12, .38, .62) for u in np.linspace(.03, .97, 9)], .085, H, 7)
        if tem("chifres"): [chifre((s * .07, .02, 1.88), [(s * .12, .02, .02), (s * .20, -.02, .10), (s * .16, -.10, .20)], .030, C.pedra if n == 14 else C.osso, H) for s in (-1, 1)]
        if tem("cristais_gelo"): [cristal((math.sin(a) * .09, .04 - math.cos(a) * .02, 1.90), .15 + .07 * (abs(a) < .3), .020, C.vidro, H, (math.sin(a), .15, 1)) for a in np.linspace(-1.1, 1.1, 6)]
        if tem("luas"): J.crescente((0, .06, 2.02), .11, C.metal, giro=90, fio=C.brilho); prende(C.lista[-2], H); prende(C.lista[-1], H)
        if tem("penas"): [pena((s * .11, .03, 1.80), (s * .6, .7, .5 - .35 * j), .22, C.pena, H, (0, 0, 1)) for s in (-1, 1) for j in range(3)]
    elif tem("escamas", "escamas_dragao", "serpente"):
        capuz(C.escama, barra=C.metal); escamas(F, np.linspace(.06, .94, 10), np.linspace(.25, .92, 6), .070, C.escama, H, alt=C.brilho if n > 9 else None)
        if n == 17: L0 = len(C.lista); J.dragao((0, -.030, 1.885), 1.55); [prende_(o, H) for o in C.lista[L0:]]
        elif n == 9: P_ = bez([(0, .13, 1.62), (0, .20, 1.86), (0, .08, 2.05), (0, -.10, 2.02), (0, -.15, 1.93)], 20); L0 = len(C.lista); J.cobra(P_, .030, C.escama); [prende_(o, H) for o in C.lista[L0:]]; [grade(lambda u, v, s=s: V((s * (.04 + .15 * math.sin(math.pi * v) ** .7 * u), .12 + .05 * v, 1.66 + .32 * v)), 5, 12, C.escama, H, .008, borda=C.metal) for s in (-1, 1)]
        elif n == 5: [grade(lambda u, v, s=s, k=k: V((s * (.085 + (.13 - .02 * k) * v), .02 + .05 * k + .05 * v, 1.72 + .05 * k + (u - .5) * (.03 + .13 * v))), 5, 6, C.vidro, H, .004, borda=C.metal, rb=.004) for s in (-1, 1) for k in range(2)]; grade(lambda u, v: V((0, -.08 + .22 * u, 1.86 + (.03 + .11 * math.sin(math.pi * (u * .8 + .15))) * v)), 10, 4, C.vidro, H, .004, borda=C.metal, rb=.004); bola((0, -.120, 1.80), .020, C.gema, H)
        else: [ponta(F(.5 + s * x, .80), F(.5 + s * x, .80) + V((s * .06, .05, .10)), .018, C.osso, H) for s in (-1, 1) for x in (.08, .20, .32)]; bola((0, -.120, 1.80), .020, C.gema, H); grade(lambda u, v: volta(CAB, rad(-165 + 150 * u), 1.57 + .11 * v, .035), 18, 5, C.pano, H, .008)
    elif tem("favos"):
        capuz(); L0 = len(C.lista); J.torno([(.001, .20), (.07, .185), (.115, .12), (.128, .05), (.120, .0)], C.cera, None, (0, .015, 1.765), onda=lambda a, i: 1 + .02 * math.sin(a * 4 + i)); [J.aro(V((math.cos(a) * (.128 - .030 * j), .015 + math.sin(a) * (.128 - .030 * j), 1.80 + .055 * j)), .026, .006, C.metal, (math.cos(a), math.sin(a), .3 * j), 7, S=5) for j in range(3) for a in np.linspace(0, TAU, 9 - j)[:-1]]; J.abelha((.12, -.12, 1.99), .045, 1.); J.abelha((-.15, .05, 1.95), .040, 3.); [prende_(o, H) for o in C.lista[L0:]]
    elif tem("casca", "pedras"):
        m = C.pedra if tem("pedras") and n != 18 else C.casca; capuz(C.pano); casca({"Head"}, .022, m, [((0, 0, 1.70), (0, .20, -1))], .5, lambda co: .010 * noise.noise(co * 22), .012, alisa=2)
        grade(lambda u, v: volta(CAB, rad(-150 + 120 * u), 1.60 + .16 * v, .036 + .010 * math.sin(u * 18)), 16, 8, m, H, .012, fura=lambda u, v: abs(abs(u - .5) - .17) < .09 and .52 < v < .80); [bola((s * .042, -.128, 1.705), .015, C.brilho, H, seg=8) for s in (-1, 1)] if n == 13 else None; [tubo([volta(CAB, rad(a + 8 * math.sin(i * 2)), z, .042) for i, z in enumerate(np.linspace(1.61, 1.80, 6))], .005, C.brilho, H, 5) for a in (-140, -40)] if n != 18 else None
    else: capuz(); [folha(F(u, .97 * v) + V((0, 0, .004)), (F(u, v) - V((0, .02, 1.66))).normalized() + V((0, .1, .5)), .09, C.folha, H) for v in (.75,) for u in np.linspace(.15, .85, 6)] if tem("folhas", "musgo") else None
    # galhadas e coroas por cima
    if tem("galhada", "galhada_grande"):
        g = tem("galhada_grande"); L0 = len(C.lista); m = C.casca if tem("casca", "cipos") else C.osso; J.galhada((0, .035, 1.86), .30 + .14 * g, m, .020 + .006 * g, .95, 3, C.folha if tem("folhas", "flores", "cipos") else None, C.flor if tem("flores") else None, d=.02); [prende_(o, H) for o in C.lista[L0:]]; tubo([volta(CAB, a, 1.775, .040) for a in np.linspace(0, TAU, 41)], .016, m, H, 8, .2); bola((0, -.150, 1.785), .020, C.gema, H)
    if tem("flores"): [flor(volta(CAB, a, 1.78, .055), volta(CAB, a, 1.78, .3) - V((0, .02, 1.70)), .055, C.flor, C.gema, H, 6, a) for a in np.linspace(rad(-160), rad(-20), 6)]
    if tem("brasas"): chama((0, .03, 1.88), .24, .045, C.fogo, H, (0, .2, 1), n, 7)
    if tem("espiritos"): [chama((math.cos(a) * .22, .03 + math.sin(a) * .20, 1.92 + .05 * math.sin(a * 2)), .10, .020, C.fogo, H, (-math.sin(a), math.cos(a), .3), i, 2) for i, a in enumerate(np.linspace(.4, TAU + .4, 6)[:-1])]
    if n == 0: tubo([volta(CAB, a, 1.74, .040) for a in np.linspace(rad(-50), rad(230), 30)], .008, C.corda, H, 6)


def prende_(o, osso): return prende(o, osso)


# ------------------------------------------------------------------ peito
def gibao():
    n, t = C.n, C.t; T_ = {P, S1, S2, S3, "clavicle_l", "clavicle_r"}; m = C.prin; rug = .016 if tem("casca", "pedras") else 0
    casca({P, S1, S2, S3, "clavicle_l", "clavicle_r", "upperarm_l", "upperarm_r", "lowerarm_l", "lowerarm_r"}, .010, C.forro, [((0, 0, .97), (0, 0, -1)), ((0, 0, 1.55), (0, 0, 1)), ((.56, 0, 0), (1, 0, 0)), ((-.56, 0, 0), (-1, 0, 0))], .3, esp=.006, alisa=3)
    casca(T_, .024, m, [((0, 0, 1.0), (0, 0, -1)), ((0, 0, 1.53), (0, 0, 1)), ((.200, 0, 0), (1, 0, 0)), ((-.200, 0, 0), (-1, 0, 0))], .3, (lambda co: rug * noise.noise(co * 18)) if rug else None, .012, alisa=5)
    fr = lambda x, z, o=.044: min((tronco(a, z, o) for a in np.linspace(rad(-170), rad(-10), 60)), key=lambda p: abs(p.x - x))
    [tubo([tronco(a, z, .034) for a in np.linspace(0, TAU, 44)], .008, C.fio, o, 6) for z, o in ((1.51, S3), (1.005, P))]
    # fecho trançado na frente
    if not tem("casca", "pedras", "escamas_dragao"):
        [tubo([fr(-s * .028, z), fr(s * .028, z + .035)], .0055, C.corda if n < 2 else C.tira, S3 if z > 1.25 else S1, 5) for i, z in enumerate(np.arange(1.13, 1.45, .040)) for s in (-1, 1)]; [tubo([fr(s * .034, z, .038) for z in np.linspace(1.10, 1.49, 12)], .008, C.fio, S3, 6) for s in (-1, 1)]
    # saiote de tiras, folhas, penas ou pelo
    b = C.pelo if tem("pele", "pele_grande") else (C.escama if tem("escamas", "escamas_dragao") else C.couro); F1, p1 = saiote(C.couro2, 1.03, .74 - .08 * t, (.182, .152), (.262 + .03 * t, .222 + .03 * t), .05, n, rad(-90 + 14), rad(270 - 14), .03, 9, C.fio, 48, 9, 9, .007)
    F2, p2 = saiote(C.pano, 1.02, .50 - .10 * t, (.176, .150), (.235, .205), .10, n + 3, rad(-90 - 17), rad(-90 + 17), .02, 6, C.fio, 14, 14, 1, .006); saiote(C.pano, 1.02, .52 - .10 * t, (.176, .155), (.235, .225), .10, n + 5, rad(90 - 22), rad(90 + 22), .02, 6, C.fio, 14, 14, 1, .006)
    L0 = len(C.lista); fora = lambda F, u, v: (F(u, v) - V((0, .025, F(u, v).z))).normalized()
    if tem("folhas", "cipos", "asas_folha", "musgo"): [folha(F1(u + .02 * (j % 2), v) + fora(F1, u, v) * .008, fora(F1, u, v) * .35 + V((0, 0, -1)), .13 + .03 * t, C.folha, None, fora(F1, u, v), .5, .1) for j, v in enumerate((.10, .45, .80)) for u in np.linspace(.04, .96, 13)]
    if tem("pele", "pele_grande"): [tufo(F1(u, v), fora(F1, u, v) * .4 + V((0, 0, -1)), .10, C.pelo, None, 7, .5, i) for v in (.25, .60, .95) for i, u in enumerate(np.linspace(.03, .97, 15))]
    if tem("escamas", "escamas_dragao"): [folha(F1(u + .02 * (j % 2), v) + fora(F1, u, v) * .008, fora(F1, u, v) * .25 + V((0, 0, -1)), .085, C.escama if (i + j) % 6 else C.brilho, None, fora(F1, u, v), .85, .1) for j, v in enumerate((.05, .28, .51, .74)) for i, u in enumerate(np.linspace(.04, .96, 17))]
    if tem("penas"): [pena(F1(u, v) + fora(F1, u, v) * .010, fora(F1, u, v) * .3 + V((0, 0, -1)), .20, C.pena, None, fora(F1, u, v), .32) for v in (.05, .5) for u in np.linspace(.05, .95, 13)]
    if tem("presas", "ossos", "garras"): [ponta(F1(u, .97), F1(u, .97) + fora(F1, u, 1) * .02 - V((0, 0, .08)), .012, C.osso, None, n=5, S=6) for u in np.linspace(.05, .95, 12)]
    if tem("algas", "fitas_couro", "cipos"): [J.fita(F1(u, .3) + fora(F1, u, .3) * .01, fora(F1, u, .3) * 1.0, .42 + .10 * math.sin(u * 40), .035, C.folha if not tem("fitas_couro") else C.tira, u * 30) for u in np.linspace(.04, .96, 9)]
    if tem("casca", "pedras"): [grade(lambda u, v, u0=u0: F1(u0 + (u - .5) * .10, v * 1.05) + fora(F1, u0, .5) * (.020 + .010 * math.sin(math.pi * u)), 5, 8, C.pedra if tem("pedras") else C.casca, None, .016) for u0 in np.linspace(.06, .94, 8)]
    if tem("brasas"): [chama(F1(u, .98), .13, .022, C.fogo, None, fora(F1, u, 1) * .3 + V((0, 0, 1)), int(u * 50), 3) for u in np.linspace(.06, .94, 8)]
    [pesa(o, p1) for o in C.lista[L0:]]
    # cinto
    if n == 0: [tubo([tronco(a, z + .012 * math.sin(a), .044) for a in np.linspace(0, TAU, 44)], .012, C.corda, S1, 7, .1) for z in (1.075, 1.098)]
    else: anel(TOR, 1.055, 1.125, .040, .040, C.tira, S1, nu=44, nv=2, borda=C.fio, rb=.006); fi = fr(0, 1.09, .055); (caveira(fi, .50, C.osso, S1) if tem("presas", "ossos", "garras") else (torno([(.030, -.006), (.044, -.004), (.044, .006), (.030, .008)], C.metal, S1, fi, giro=Matrix.Rotation(rad(90), 3, "X"), seg=20), bola(fi, .026, C.gema, S1, (1, .6, 1))))
    if tem("bolsos") or n in (0, 3, 12): [(caixa(tronco(rad(-90 + a), 1.02, .060), (.085, .050, .090), C.couro2, P, .014), bola(tronco(rad(-90 + a), 1.03, .088), .009, C.metal, P)) for a in (-60, 62, 108)]
    if tem("bolsos"): [folha(tronco(rad(-90 + 62), 1.07, .07) + V((.012 * k, 0, 0)), (.2 * k, -.2, 1), .09, C.folha, P) for k in (-1, 0, 1)]
    # tema no peito
    if tem("pele", "pele_grande"): g = tem("pele_grande"); mechas([(tronco(rad(a), 1.50 - .02 * j, .035), (math.cos(rad(a)), math.sin(rad(a)), -.45 - .3 * j)) for j in range(2 + g) for a in np.linspace(-180, 165, 19)], .085 + .035 * g, S3, 8)
    if tem("presas", "ossos", "garras"): [ponta(p, p + V((p.x * .25, -.022, -.060)), .010, C.osso, S3, n=5, S=6) for p in [fr(x, 1.44 - .06 * (1 - (x / .13) ** 2), .055) for x in np.linspace(-.13, .13, 8)]]; tubo([fr(x, 1.445 - .06 * (1 - (x / .14) ** 2), .055) for x in np.linspace(-.14, .14, 14)], .0055, C.tira, S3, 5)
    if tem("escamas", "escamas_dragao"): escamas(lambda u, v: tronco(TAU * u, 1.06 + .40 * v, .036), np.linspace(0, 1, 23)[:-1], np.linspace(1, .05, 8), .070, C.escama, S2, alt=C.brilho if n > 8 else C.metal)
    if tem("escamas_dragao"): [grade(lambda u, v, z=z: tronco(rad(-90 + (u - .5) * 62), z + .055 * v, .052 + .010 * math.sin(math.pi * u)), 10, 3, C.metal, S3 if z > 1.24 else S1, .010) for z in np.arange(1.12, 1.46, .050)]
    if tem("serpente"): L0 = len(C.lista); P_ = [tronco(rad(-60 + 420 * i / 45), 1.12 + .30 * i / 45, .060) for i in range(46)]; J.cobra(P_, .020, mat("cobra", vezes(C.luz, .5), vezes(C.cor, .5), 34, .36, 0, .8, .008, .4, verniz=.5)); [prende(o, S2) for o in C.lista[L0:]]
    if tem("favos"): [(J.aro(fr(x, z, .042), .026, .007, C.metal, (x * 3, -1, 0), 7, S=5), bola(fr(x, z, .034), .021, C.gema if (i + j) % 3 == 0 else C.cera, S3, (1, .5, 1), seg=8)) for j, z in enumerate((1.22, 1.268, 1.316, 1.364, 1.412)) for i, x in enumerate(np.arange(-.108, .12, .054) + (.027 if j % 2 else 0)) if abs(x) < .125]; [prende(o, S3) for o in C.lista if o.name.startswith("tubo") and o.parent is None and not o.vertex_groups]
    if tem("conchas"): [torno([(.002, .026), (.022, .022), (.042, .0)], C.metal, S3, fr(x, z, .046), giro=Matrix.Rotation(rad(90), 3, "X"), seg=14, onda=lambda a, i: 1 + .12 * math.cos(a * 8)) for x, z in ((-.08, 1.41), (.08, 1.41), (0, 1.34))]
    if tem("penas"): [pena(tronco(rad(a), 1.49 - .05 * j, .040), (math.cos(rad(a)) * .5, math.sin(rad(a)) * .5, -1), .17, C.pena, S3, (math.cos(rad(a)), math.sin(rad(a)), 0), .34) for j in range(3) for a in np.linspace(-175, 170, 17)]
    if tem("casca", "pedras"):
        k = C.pedra if tem("pedras") and n != 18 else C.casca; [grade(lambda u, v, s=s, z=z, h=h: tronco(rad(-90) + s * rad(5 + 58 * u), z + h * v + .02 * u, .046 + .018 * math.sin(math.pi * u) + .008 * noise.noise(V((u * 5, v * 4, z * 9 + s)))), 10, 6, k, S3 if z > 1.24 else S1, .016) for s in (-1, 1) for z, h in ((1.29, .17), (1.135, .14))]
        [tubo([fr(s * x, z, .072) for x, z in ((.02, 1.18), (.045, 1.27), (.03, 1.34), (.09, 1.42), (.10, 1.47))], [.004, .008, .006, .007, .002], C.brilho, S3, 6) for s in (-1, 1)]; bola(fr(0, 1.33, .066), .030, C.gema, S3, (1, .6, 1))
    if tem("musgo", "flores", "cipos") or n in (1, 3): R = random.Random(n); [bola(tronco(R.uniform(-3, 0), R.uniform(1.42, 1.50), .040), .024 + .014 * R.random(), C.folha, S3, (1.2, 1, .6), .5, seg=9) for _ in range(8)] if tem("musgo") else None; [folha(tronco(a, 1.49, .045), (math.cos(a), math.sin(a), -.25 + .5 * (i % 2)), .11, C.folha, S3) for i, a in enumerate(np.linspace(0, TAU, 17)[:-1])]
    if tem("flores"): [flor(fr(x, z, .055), (x * 3, -1, .3), .055, C.flor, C.gema, S3, 6, x * 9) for x, z in ((-.12, 1.46), (.12, 1.45), (.05, 1.38))]
    if tem("cristais_gelo"): [cristal(tronco(rad(-90 + a), 1.10, .045), .12, .018, C.vidro, S1, (math.sin(rad(a)), -math.cos(rad(a)), .4)) for a in (-75, -45, 45, 75)]; estrela_ = J.estrela(fr(0, 1.36, .060), .060, (0, -1, 0), C.brilho, 6, .2); prende(C.lista[-1], S3)
    if tem("luas"): L0 = len(C.lista); J.crescente(fr(0, 1.36, .068), .055, C.metal, giro=90, fio=C.brilho); [prende(o, S3) for o in C.lista[L0:]]
    if tem("espiritos"): [chama(fr(x, z, .060), .10, .018, C.fogo, S3, (x * 2, -.2, 1), i, 2) for i, (x, z) in enumerate(((-.10, 1.30), (.10, 1.30), (0, 1.20)))]


# ------------------------------------------------------------------ ombros
def ombreiras():
    n, t = C.n, C.t; k = 1 + .32 * t; m = C.pedra if tem("pedras") else C.prin; cam = 1 + (n > 1) + (n > 9)
    for l, s in LADOS:
        cl = "clavicle_" + l; o = V((s * .205, .055, 1.475)); ei = V((s * .45, -.03, .89)).normalized(); X = V((0, 1, 0)); Y = V((s * .89, 0, -.45)).normalized(); L0 = len(C.lista)
        def em(a, v, r=.122 * k, h=.076 * k): a = rad(a); q = v * math.pi / 2; return o + (X * math.cos(a) * 1.02 + Y * math.sin(a) * 1.16) * r * math.cos(q) + ei * h * math.sin(q) - V((0, 0, .05 * (1 - v) ** 2 * max(0, math.sin(a))))
        for c in range(cam):
            r, h = (.118 + .026 * (cam - 1 - c)) * k, (.072 + .012 * c) * k; rug = .014 if tem("casca", "pedras") else 0
            grade(lambda u, v, r=r, h=h, c=c: em(u * 360, v, r * (1 + .05 * abs(math.sin(u * math.pi * 7)) * (1 - v)), h) + ei * (.010 * c) + (V((1, 1, 1)) * rug * noise.noise(em(u * 360, v) * 16) if rug else V((0, 0, 0))), 48, 8, (m, C.couro2)[(c + cam + 1) % 2], cl, .012, None, True, C.fio if not rug else None, .0075)
        d_ = lambda a, v: (em(a, v) - o).normalized(); A_ = (20, 50, 80, 110, 140, 170)
        if tem("pele", "pele_grande"): g = tem("pele_grande"); mechas([(em(a, v), d_(a, v) + V((s * .3, 0, -.5))) for v in (.05, .35, .65) + ((.9,) if g else ()) for a in np.linspace(0, 330, 11)], (.085 + .035 * g) * k, cl, 8)
        if tem("escamas", "escamas_dragao", "serpente"): [folha(em(a + 9 * (j % 2), v) + d_(a, v) * .008, d_(a, v) * .3 + V((s * .7, 0, -.6)), .085 * k, C.escama if (i + j) % 5 else C.brilho, cl, d_(a, v), .85, .1) for j, v in enumerate((.70, .42, .14)) for i, a in enumerate(np.linspace(-10, 190, 9))]
        if tem("penas"): [pena(em(a, v) + d_(a, v) * .01, d_(a, v) * .35 + V((s * .8, 0, -.35)), (.20 + .05 * j) * k, C.pena, cl, d_(a, v), .30) for j, v in enumerate((.75, .45, .15)) for a in np.linspace(0, 180, 8)]
        if tem("folhas", "asas_folha", "cipos", "casca"): [folha(em(a + 12 * (j % 2), v) + d_(a, v) * .006, d_(a, v) * .6 + V((s * .6, 0, -.1)), (.13 + .02 * j) * k, C.folha, cl, d_(a, v), .5, .3) for j, v in enumerate((.7, .35, .02)) for a in np.linspace(-20, 200, 8)]
        if tem("presas", "garras", "ossos") or n == 14: [ponta(em(a, .25), em(a, .25) + d_(a, .25) * .09 * k + V((s * .02, 0, .07 * k)), .017 * k, C.osso, cl, (0, 0, -.015)) for a in A_[::1 if n > 8 else 2]]
        if tem("chifres", "escamas_dragao"): [chifre(em(a, .55), [d_(a, .5) * .10 * k, d_(a, .5) * .18 * k + V((0, 0, .06 * k)), d_(a, .5) * .17 * k + V((0, 0, .20 * k))], .024 * k, C.pedra if tem("pedras") else C.osso, cl) for a in (50, 90, 130)]
        if tem("galhada") and n != 13: L1 = len(C.lista); ponta(em(90, .5), em(90, .5) + V((s * .10, -.02, .20)), .016, C.osso, cl, (s * .04, 0, 0)); ponta(em(90, .5) + V((s * .06, -.01, .09)), em(90, .5) + V((s * .17, -.03, .13)), .011, C.osso, cl)
        if tem("galhada_grande", "asas_folha"): [folha(em(90, .4) + V((0, .02 * j, 0)), V((s, .35, .85 - .5 * j)), (.36 - .05 * j) * k, C.folha, cl, (0, -1, .2), .45, .3) for j in range(3)] if tem("asas_folha") else [ponta(em(a, .5), em(a, .5) + d_(a, .5) * .12 + V((0, 0, .18)), .018, C.casca, cl, d_(a, .5) * .03) for a in (55, 90, 125)]
        if tem("cristais_gelo"): [cristal(em(a, .45), (.14 + .07 * (a == 90)) * k, .024 * k, C.vidro, cl, d_(a, .45) + V((0, 0, .7))) for a in (35, 62, 90, 118, 145)]
        if tem("favos"): [J.aro(em(a, v) + d_(a, v) * .004, .028, .007, C.metal, d_(a, v), 7, S=5) for v in (.15, .5) for a in (20, 55, 90, 125, 160)]; J.abelha(em(90, .9) + ei * .05, .045, s)
        if tem("conchas"): [torno([(.002, .030), (.030, .024), (.055, .0)], C.metal, cl, em(a, .35), giro=d_(a, .35).to_track_quat("Z", "Y").to_matrix(), seg=16, onda=lambda g, i: 1 + .12 * math.cos(g * 9)) for a in (40, 90, 140)]
        if tem("algas", "fitas_couro"): [J.fita(em(a, .05), d_(a, .05), .30, .032, C.folha if tem("algas") else C.tira, a) for a in (40, 75, 110, 145)]
        if tem("flores"): [flor(em(a, .5) + d_(a, .5) * .02, d_(a, .5), .060 * k, C.flor, C.gema, cl, 6, a) for a in (45, 100, 150)]
        if tem("musgo"): [bola(em(a, .6) + d_(a, .6) * .006, .032 * k, C.folha, cl, (1.2, 1.2, .6), .5, seg=9) for a in (30, 80, 130, 200)]
        if tem("brasas"): chama(o + ei * .07, .24 * k, .042, C.fogo, cl, (s * .15, .1, 1), n + s, 6); [tubo([em(a + 8 * math.sin(i * 2.2), v) + d_(a, v) * .010 for i, v in enumerate(np.linspace(0, .9, 7))], [.003, .008, .006, .008, .006, .005, .002], C.brilho, cl, 5) for a in (45, 100, 150)]
        if tem("pedras"): [tubo([em(a + 8 * math.sin(i * 2.2), v) + d_(a, v) * .012 for i, v in enumerate(np.linspace(0, .9, 6))], .005, C.brilho, cl, 5) for a in (55, 125)]
        if tem("luas"): L1 = len(C.lista); J.crescente(em(90, .5) + Y * .05, .075, C.metal, Y + ei * .3 + V((0, -.4, 0)), giro=90, fio=C.brilho)
        if tem("espiritos"): chama(em(90, .7) + V((0, 0, .03)), .16, .028, C.fogo, cl, (s * .3, .3, 1), n + s, 4)
        if n == 0: [tubo([em(a, .0) for a in np.linspace(0, 360, 24)], .008, C.corda, cl, 6)]
        [prende(q, cl) for q in C.lista[L0:] if q.parent is None and not q.vertex_groups]


# ------------------------------------------------------------------ mãos, pernas e pés
def luvas():
    n, t = C.n, C.t; D = {f"{d}_{i:02d}_{s}" for d in ("index", "middle", "ring", "pinky", "thumb") for i in (1, 2, 3) for s in "lr"}
    casca({"hand_l", "hand_r", "lowerarm_l", "lowerarm_r"} | D, .006, C.couro2, [((.60, 0, 0), (-1, 0, 0))], .3, esp=.004); casca({"hand_r", "lowerarm_r"} | D, .006, C.couro2, [((-.60, 0, 0), (1, 0, 0))], .3, esp=.004)
    for l, s in LADOS:
        ha, lo = "hand_" + l, "lowerarm_" + l; L0 = len(C.lista); m = C.pedra if tem("pedras") else C.prin; membro((s * .495, .066, 1.450), (s * .708, .064, 1.453), .062 + .010 * t, .044, m, lo, 6, 22, borda=C.fio, forma=(lambda v, g: .010 * noise.noise(V((v * 6, g, s)))) if tem("casca", "pedras") else None)
        [tubo([(s * x, .066 + math.cos(a) * r, 1.451 + math.sin(a) * r) for a in np.linspace(0, TAU, 18)], .006, C.corda if n < 2 else C.tira, lo, 6) for x, r in ((.545, .066 + .008 * t), (.60, .062 + .006 * t), (.655, .056 + .004 * t))]; c_ = V((s * .765, .050, 1.478)); ci = lambda x, a, r: V((s * x, .066 + math.cos(a) * r, 1.451 + math.sin(a) * r))
        if tem("pele", "pele_grande"): mechas([(ci(.50, a, .062), (s * -.6, math.cos(a), math.sin(a))) for a in np.linspace(0, TAU, 9)[:-1]], .085, lo, 8)
        if tem("escamas", "escamas_dragao", "serpente"): [folha(ci(x, a, .060), V((s, math.cos(a) * .3, math.sin(a) * .3)), .070, C.escama if (i + j) % 5 else C.brilho, lo, (0, math.cos(a), math.sin(a)), .85, .1) for j, x in enumerate((.50, .55, .60, .65)) for i, a in enumerate(np.linspace(0, TAU, 9)[:-1])]
        if tem("folhas", "cipos", "casca", "asas_folha"): [folha(ci(.50, a, .064), (s * -.8, math.cos(a), math.sin(a)), .10, C.folha, lo) for a in np.linspace(0, TAU, 8)[:-1]]
        if tem("penas"): [pena(ci(.52 + .06 * j, a, .060), (s * -.9, math.cos(a) * .6, math.sin(a) * .6), .15, C.pena, lo, (0, math.cos(a), math.sin(a)), .3) for j in range(2) for a in np.linspace(0, TAU, 8)[:-1]]
        if tem("garras", "escamas_dragao", "presas"): [ponta(V(C.arm.data.bones[f"{d}_03_{l}"].head_local) + V((s * .012, 0, .006)), V(C.arm.data.bones[f"{d}_03_{l}"].head_local) + V((s * .065, 0, -.018)), .010, C.osso, f"{d}_03_{l}", (0, 0, .010), 6, 6) for d in ("index", "middle", "ring", "pinky")]
        if tem("cristais_gelo"): [cristal((s * (.53 + .05 * i), .064, 1.51), .09, .015, C.vidro, lo, (s * -.4, 0, 1)) for i in range(3)]
        if tem("pedras", "ossos"): [ponta((s * (.54 + .05 * i), .10, 1.49), (s * (.52 + .05 * i), .15, 1.56), .015, C.pedra if tem("pedras") else C.osso, lo) for i in range(3)]
        if tem("flores"): flor(ci(.56, rad(70), .070), (0, .3, 1), .045, C.flor, C.gema, lo)
        if tem("brasas", "espiritos"): chama(c_, .13, .024, C.fogo, ha, (s * -.4, .1, 1), n + s)
        if n > 3: bola(c_, .014 + .005 * t, C.gema, ha, (1, 1, .6))
        [prende(q, lo) for q in C.lista[L0:] if q.parent is None and not q.vertex_groups]


def calcas():
    n, t = C.n, C.t; casca({"thigh_l", "thigh_r", "calf_l", "calf_r", P}, .012, C.couro2, [((0, 0, 1.05), (0, 0, 1)), ((0, 0, .17), (0, 0, -1))], .4, lambda co: .005 * math.sin(co.z * 60) * (co.z < .6), .006, alisa=4); m = C.pedra if tem("pedras") else C.prin
    for l, s in LADOS:
        ca, th = "calf_" + l, "thigh_" + l; x = s * .114; L0 = len(C.lista); rg = (lambda v, g: .012 * noise.noise(V((v * 6, g, s)))) if tem("casca", "pedras") else None
        membro((x, .030, .86), (x, .048, .60), .104, .078, m, th, 6, 20, (rad(-105), rad(105)), .010, C.fio, rg, .006, (0, -1, 0)); membro((x, .060, .49), (x, .088, .19), .070, .058, m, ca, 6, 20, (rad(-125), rad(125)), .010, C.fio, rg, .006, (0, -1, 0))
        [tubo([(x + math.cos(a) * r, y + math.sin(a) * r, z) for a in np.linspace(0, TAU, 20)], .0065, C.corda if n < 2 else C.tira, o, 6) for z, y, r, o in ((.80, .035, .102, th), (.68, .044, .090, th), (.42, .064, .072, ca), (.27, .082, .066, ca))]
        jo = V((x + s * .008, -.030, .545)); bola(jo, .050, C.osso if tem("presas", "ossos", "galhada") else m, ca, (1, .62, 1.15), .08)
        if tem("pele", "pele_grande"): mechas([(V((x + math.cos(a) * .070, .060 + math.sin(a) * .070, .49)), (math.cos(a) * .6, math.sin(a) * .6, -1)) for a in np.linspace(0, TAU, 9)[:-1]], .095, ca, 8)
        if tem("escamas", "escamas_dragao", "serpente"): [folha((x + math.cos(a) * r, y + math.sin(a) * r, z), (math.cos(a) * .3, math.sin(a) * .3, -1), .085, C.escama if (i + j) % 6 else C.brilho, o, (math.cos(a), math.sin(a), 0), .8, .1) for j, (z, y, r, o) in enumerate(((.84, .03, .108, th), (.76, .035, .102, th), (.68, .042, .095, th), (.46, .064, .076, ca), (.38, .072, .072, ca), (.30, .080, .070, ca))) for i, a in enumerate(np.linspace(-math.pi, 0, 7))]
        if tem("folhas", "cipos", "musgo", "casca", "asas_folha"): [folha((x + math.cos(a) * .078, .062 + math.sin(a) * .078, .47), (math.cos(a) * .8, math.sin(a) * .8, .5), .10, C.folha, ca) for a in np.linspace(-math.pi, .6, 7)]; tubo([(x + math.cos(a * 1.0) * .112, .035 + math.sin(a) * .108, .86 - .034 * a) for a in np.linspace(0, 7.5, 40)], .006, C.folha, th, 5)
        if tem("penas"): [pena((x + s * .07, .06 + .02 * j, .50 - .05 * j), (s * .6, .8, -.2), .15, C.pena, ca, (0, 0, 1)) for j in range(4)]
        if tem("chifres", "garras", "escamas_dragao"): ponta(jo + V((0, -.02, .01)), jo + V((s * .01, -.10, .07)), .022, C.osso if not tem("pedras") else C.pedra, ca)
        if tem("cristais_gelo"): [cristal((x + s * .06, .03, .44 - .08 * j), .10, .016, C.vidro, ca, (s, -.3, .5)) for j in range(3)]
        if tem("brasas", "casca", "pedras") and max(C.luz) > .02: [tubo([(x + math.cos(a + .2 * math.sin(i * 2)) * r, y + math.sin(a + .2 * math.sin(i * 2)) * r, z) for i, (z, y, r) in enumerate(((.47, .062, .082), (.41, .068, .078), (.34, .076, .076), (.27, .083, .072), (.21, .087, .070)))], [.003, .007, .005, .006, .002], C.brilho, ca, 5) for a in (rad(-60), rad(-120))]
        if tem("flores"): flor(jo + V((s * .03, -.035, .03)), (s * .4, -1, .3), .050, C.flor, C.gema, ca)
        if tem("fitas_couro", "algas"): [J.fita((x + s * .075, .06 + .03 * j, .50), (s, .3 * j, 0), .20, .028, C.tira if tem("fitas_couro") else C.folha, j) for j in (-1, 1)]
        [prende(q, ca) for q in C.lista[L0:] if q.parent is None and not q.vertex_groups]


def botas():
    n, t = C.n, C.t; m = C.pedra if tem("pedras") else (C.prin if n > 2 else C.couro2)
    for l, s in LADOS:
        fo, ba, ca = "foot_" + l, "ball_" + l, "calf_" + l; x = s * .114; L0 = len(C.lista); casca({fo, ba, ca}, .016, m, [((0, 0, .17), (0, 0, 1))], .3, (lambda co: .008 * noise.noise(co * 20)) if tem("casca", "pedras") else None, .008, alisa=3)
        membro((x, .092, .25), (x, .090, .13), .076 + .016 * t, .064, C.couro2, ca, 3, 22, borda=C.fio, rb=.007); caixa((x + s * .008, -.02, .008), (.118, .262, .020), C.tira, fo, .006); [tubo([(x + s * .008 + math.cos(a) * .058, y + .0, .052 + math.sin(a) * .052) for a in np.linspace(-.3, math.pi + .3, 14)], .0065, C.corda if n < 2 else C.tira, fo, 6) for y in (-.015, -.065)]
        if tem("pele", "pele_grande"): mechas([(V((x + math.cos(a) * .078, .092 + math.sin(a) * .078, .245)), (math.cos(a) * .8, math.sin(a) * .8, -.5)) for a in np.linspace(0, TAU, 11)[:-1]], .080, ca, 8)
        elif tem("folhas", "cipos", "musgo", "asas_folha", "casca"): [folha((x + math.cos(a) * .078, .092 + math.sin(a) * .078, .24), (math.cos(a), math.sin(a), .3), .10, C.folha, ca) for a in np.linspace(0, TAU, 9)[:-1]]
        elif tem("penas"): [pena((x + math.cos(a) * .078, .092 + math.sin(a) * .078, .24), (math.cos(a) * .5, math.sin(a) * .5, -.7), .13, C.pena, ca, (math.cos(a), math.sin(a), 0), .35) for a in np.linspace(0, TAU, 9)[:-1]]
        if tem("garras", "presas", "escamas_dragao", "pele_grande"): [ponta((x + s * .008 + dx, -.185, .040), (x + s * .008 + dx * 1.3, -.265, .008), .016, C.osso, ba, (0, 0, .012), 7, 7) for dx in (-.034, 0, .034)]
        if tem("cristais_gelo"): [cristal((x + s * .06, .09, .18), .11, .017, C.vidro, ca, (s, .3 * j, .5)) for j in (-1, 1)]
        if tem("brasas", "espiritos"): chama((x, .13, .10), .15, .026, C.fogo, fo, (0, .8, .8), n)
        if tem("flores"): flor((x + s * .05, .04, .225), (s, -.6, .4), .045, C.flor, C.gema, ca)
        [prende(q, ca) for q in C.lista[L0:] if q.parent is None and not q.vertex_groups]


# ------------------------------------------------------------------ manto
def capa():
    n, t = C.n, C.t; m = C.pelo if tem("pele", "pele_grande") and n not in (4, 7) else (C.escama if tem("escamas_dragao", "serpente") else C.pano); ras = .10 if n < 4 or tem("casca", "pele", "pele_grande") else .04; pt = 0 if n in (0, 1, 2) else (3, 5, 2, 4, 1)[n % 5]
    F, pes = manto(m, .40 + .10 * t, 1.505, .34 - .20 * t, ras, .024, n, C.fio, .056 + .014 * t, .80 + .35 * t, 0, pontas=pt, bainha=.009); grade(lambda u, v: F(.02 + .96 * u, .01 + .965 * v) - V((0, .013, 0)), 28, 28, C.forro, None, .003, nome="p_capa_f"); pesa(C.lista[-1], pes)
    torno([(.122, 1.488), (.144, 1.468), (.130, 1.508), (.106, 1.528)], C.couro2, S3, (0, .045, 0), (1.12, .98), seg=36, onda=lambda a, i: 1 + .03 * math.sin(a * 9 + i)); [bola((s * .105, -.100, 1.482), .022, C.osso if n < 8 else C.gema, S3, rug=.1) for _, s in LADOS]; tubo([(-.10, -.118, 1.478), (0, -.160, 1.455), (.10, -.118, 1.478)], .008, C.corda if n < 2 else C.tira, S3, 6)
    L0 = len(C.lista); tr = lambda u, v, d=.010: F(u, v) + V((0, d, 0)); R = random.Random(n)
    if tem("pele", "pele_grande"): [tufo(tr(u, v), (R.uniform(-.2, .2), .35, -1), .11, C.pelo, None, 6, .4, i * 9 + j) for i, v in enumerate(np.linspace(.04, .95, 9)) for j, u in enumerate(np.linspace(.06, .94, 8))]
    if tem("folhas", "cipos", "asas_folha", "casca"): [folha(tr(u + .04 * (i % 2), v), (R.uniform(-.4, .4), .30, -1), .15 + .04 * t, C.folha, None, (0, 1, 0), .5, .1) for i, v in enumerate(np.linspace(.04, .92, 7 if tem("cipos", "asas_folha") else 3)) for u in np.linspace(.06, .92, 7)]
    if tem("penas"): [pena(tr(u + .04 * (i % 2), v), ((u - .5) * .4, .16, -1), .25, C.pena, None, (0, 1, 0), .34) for i, v in enumerate(np.linspace(.90, .02, 9)) for u in np.linspace(.05, .92, 9)]
    if tem("escamas", "escamas_dragao", "serpente"): [folha(tr(u + .035 * (i % 2), v), ((u - .5) * .3, .25, -1), .11, C.escama if (i * 5 + j) % 7 else C.brilho, None, (0, 1, 0), .85, .1) for i, v in enumerate(np.linspace(.02, .94, 11)) for j, u in enumerate(np.linspace(.05, .92, 9))]
    if tem("conchas", "algas"): [J.fita(tr(u, .1 + .5 * R.random()), (0, 1, 0), .30, .030, C.folha, u * 20) for u in np.linspace(.08, .92, 7)]
    if tem("favos"): [J.aro(tr(.5 + (i + .5 * (j % 2)) * .13, .30 + j * .085, .016), .034, .007, C.metal, (0, 1, .1), 7, S=5) for j in range(6) for i in range(-3, 3)]
    if tem("flores"): [flor(tr(u, v, .03), (0, 1, .2), .070, C.flor, C.gema, None, 6, u * 9) for u, v in ((.2, .2), (.75, .28), (.45, .48), (.25, .72), (.8, .70))]
    if tem("cristais_gelo"): [cristal(tr(u, .96, 0), .13, .020, C.vidro, None, (0, .7, -.6)) for u in np.linspace(.08, .92, 8)]
    if tem("brasas"): [chama(tr(u, .97, 0), .18, .028, C.fogo, None, (0, .25, 1), i, 3) for i, u in enumerate(np.linspace(.06, .94, 8))]; [tubo([tr(u + .03 * math.sin(v * 14 + u * 9), v, .014) for v in np.linspace(.97, .45, 9)], [.011 * (1 - j / 9) + .001 for j in range(9)], C.brilho) for u in np.linspace(.12, .88, 5)]
    if tem("pedras"): [bola(tr(u, v, .012), .045, C.pedra if i % 2 else C.folha, None, (1.2, .5, 1), .35, seg=9) for i, (u, v) in enumerate([(R.uniform(.1, .9), R.uniform(.03, .35)) for _ in range(16)])]
    if tem("luas"): J.crescente(tr(.5, .38, .06), .12, C.metal, (0, 1, .1), giro=90, fio=C.brilho)
    if tem("presas", "ossos") and n not in (9,): [ponta(tr(u, .06), tr(u, .06) + V((0, .03, -.10)), .014, C.osso) for u in np.linspace(.12, .88, 8)]
    if tem("fitas_couro"): [J.fita(tr(u, .08), (0, 1, 0), .55, .04, C.tira, u * 20) for u in np.linspace(.1, .9, 6)]
    if tem("asas_folha"): [folha(tr(.5 + s * .22, .10, .03), (s, .30, .75 - .42 * j), .52 - .06 * j, C.folha, None, (0, 1, .2), .42, .25) for s in (-1, 1) for j in range(4)]
    if tem("espiritos"): [chama(tr(u, v, .05), .15, .026, C.fogo, None, (0, .4, 1), i, 3) for i, (u, v) in enumerate(((.25, .30), (.75, .35), (.5, .60)))]
    [pesa(o, pes) for o in C.lista[L0:]]


PECAS = {"cabeca": cabeca_, "peito": gibao, "ombros": ombreiras, "maos": luvas, "pernas": calcas, "pes": botas, "capa": capa}
