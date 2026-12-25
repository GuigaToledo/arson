# Conjuntos do nível 10: Vidente do Deserto (Arcanista), Caçador do Pântano (Druida) e Açougueiro de Almas (Necromancer).
# Usa as peças comuns de cada classe com os enfeites certos em cada uma e põe por cima o que é só destes três.
from conj_base import *
import conj_base as B
import conj_itens as J

I, HASTE = J.I, J.HASTE
S3, S1, P = "spine_03", "spine_01", "pelvis"
LADOS = (("l", 1), ("r", -1))
FORMA = {"arcanista": 6, "druida": 3, "necromancer": 2}        # de que conjunto vem o corte de base
DEITA = Matrix.Rotation(rad(90), 3, "X")


def com(f, enf, n=None, **troca):
    """roda a peça comum com estes enfeites (e este corte, e estes materiais)"""
    v = C.enf, C.n, {k: getattr(C, k) for k in troca}; C.enf = enf; C.n = C.n if n is None else n; [setattr(C, k, x) for k, x in troca.items()]
    try: f()
    finally: C.enf, C.n = v[:2]; [setattr(C, k, x) for k, x in v[2].items()]


def moeda(p, r, d, osso, m=None):
    """moeda furada pendurada por um elo"""
    p, d = V(p), V(d).normalized(); G = d.to_track_quat("Z", "Y").to_matrix(); torno([(.001, -.002), (r * .9, -.003), (r, 0), (r * .92, .003), (r * .70, .0015), (r * .62, .003), (.001, .003)], m or C.ouro, osso, p, giro=G, seg=14)
    J_ = V((0, 0, r * 1.15)); tubo([p + J_ + V((math.cos(a) * r * .22, 0, math.sin(a) * r * .22)) for a in np.linspace(0, TAU, 9)], r * .10, m or C.ouro, osso, 5)


def gancho(p, k, osso=None, m=None, lado=(1, 0, 0)):
    """gancho de açougue em S, pendurado em p"""
    p, x = V(p), V(lado).normalized(); z = V((0, 0, 1)); f = lambda a, b: p + (x * a + z * b) * k
    tubo(bez([f(0, 0), f(0, -.035), f(-.004, -.075), f(.0, -.13), f(.060, -.135), f(.070, -.080), f(.052, -.055)], 18), [.0075 * k * (1 - (i / 17) ** 4) + .001 for i in range(18)], m or C.aco, osso, 7)
    tubo([f(math.cos(a) * .014, .012 + math.sin(a) * .014) for a in np.linspace(0, TAU, 11)], .005 * k, m or C.aco, osso, 6)


def respingo(pts, r, osso, sem=0):
    """manchas de sangue grossas, com escorrido"""
    R = random.Random(sem)
    for p, d in pts:
        p, d = V(p), V(d).normalized(); G = olhar(d); q = r * R.uniform(.6, 1.2); o = bola(p, q, C.sangue, osso, (1.0, .22, 1.25), .35, seg=10)
        for v in o.data.vertices: v.co = p + G @ (v.co - p)
        tubo([p + V((0, 0, -q * .8)) + d * .002, p + V((0, 0, -q * R.uniform(2.2, 4))) + d * .003], [q * .22, q * .10], C.sangue, osso, 6)


# ================================================================== Arcanista: Vidente do Deserto
def _mat_arcano(mod):
    C.enf = ["estrelas", "cinto"]; mod.materiais(); C.ouro = ferro("ouro", (.78, .50, .16), (.24, .12, .03), .28); C.fio = C.metal = C.brilho = C.ouro
    for x in C.pano.node_tree.nodes:                           # as estrelas são linha, não lâmpada
        if x.type == "MATH" and x.operation == "MULTIPLY": x.inputs[1].default_value = .55
    C.pano2 = pano("areia", (.62, .44, .22), (.32, .19, .08)); C.veu = pano("veu", mis(C.cor, (.30, .42, .62), .45), vezes(C.cor, .8), 5, (4, 4, .4)); C.gema = gema("gema_v", (.05, .22, .34), .25); C.faixa = pano("faixa", vezes(C.cor, 1.7), vezes(C.cor, .55), 6, (1.2, 1.2, 9))
    C.vidro = mat("vidro_v", (.42, .62, .74), (.16, .30, .46), 3, .04, .1, .1, .003, .6, emi=(.25, .5, .8), forca=.28, verniz=1.); C.brasa_ = C.gema


def turbante():
    H = "Head"; casca({"Head"}, .012, C.faixa, [((0, 0, 1.735), (0, -.25, -1))], .5, esp=.010, alisa=3); topo = V((0, .012, 0))
    def volta_(zc, R, roll, larg, m, borda=None, gordo=.017):
        G = Matrix.Rotation(roll, 3, "Y")
        def F(u, v):
            a = TAU * u; r = R + gordo * math.sin(math.pi * v) ** .6 + .0035 * math.sin(v * 15 + 3 * math.sin(a * 2)); return topo + V((0, 0, zc)) + G @ V((math.cos(a) * r, math.sin(a) * r * 1.12, (v - .5) * larg + .006 * math.sin(a * 3 + zc * 90)))
        grade(F, 54, 9, m, H, .006, None, True, borda, .004); return F
    for i in range(9):                                         # as voltas se cruzam na testa e na nuca
        k = i / 8; volta_(1.762 + .108 * k, .124 + .030 * math.sin(math.pi * (.18 + .78 * k)), (1 if i % 2 else -1) * rad(19 - 6 * k), .060, C.pano if i in (2, 5) else C.faixa, C.ouro if i in (2, 5) else None)
    torno([(.118, 1.868), (.112, 1.900), (.084, 1.928), (.044, 1.944), (.001, 1.949)], C.faixa, H, topo, (1, 1.12), 44, onda=lambda a, i: 1 + .035 * math.sin(a * 13 + i * .8) * (i < 4)); bola(topo + V((0, 0, 1.950)), .018, C.ouro, H, (1, 1, .7))
    # broche de sol com pluma
    b = V((0, -.176, 1.822)); d = V((0, -1, .18)); J.raios_sol(b, .026, .052, 14, C.ouro, C.ouro, d, .008); L0 = len(C.lista) - 14; bola(b + V((0, -.006, 0)), .024, C.gema, H, (1, .6, 1.25)); J.aro(b, .029, .006, C.ouro, d, 22)
    [prende(o, H) for o in C.lista if o.parent is None and not o.vertex_groups]
    for q, (x, t_) in enumerate(((0, .235), (-.45, .17), (.45, .17))): pena(b + V((x * .03, .012, .030)), (x, .22, 1), t_, C.pano2 if q == 0 else C.pano, H, (0, 1, .1), .30, C.ouro)
    # moedas na testa
    for i, a in enumerate(np.linspace(rad(-168), rad(-12), 13)): p = volta(CAB, a, 1.742, .044); moeda(p + V((0, 0, -.012 - .012 * math.sin(math.pi * i / 12))), .0125 + .003 * (i == 6), (math.cos(a), math.sin(a), .05), H)
    tubo([volta(CAB, a, 1.750, .044) for a in np.linspace(rad(-172), rad(-8), 28)], .0045, C.ouro, H, 6)
    anel(CAB, 1.470, 1.765, .062, .020, C.faixa, H, rad(-14), rad(194), 40, 9, .007, C.ouro, .004, forma=lambda a, v: V((math.cos(a), math.sin(a), 0)) * .008 * math.sin(a * 12) * (1 - v))      # pano da nuca
    # véu no rosto e a ponta do turbante caindo pelo ombro
    def nariz(a, v): f = math.exp(-((a + math.pi / 2) / .28) ** 2); return (0, -.024 * f * math.sin(math.pi * min(1, .25 + v * .75)), .010 * f * v)
    anel(CAB, 1.475, 1.668, .058, .024, C.veu, H, rad(-176), rad(-4), 40, 10, .006, None, forma=lambda a, v: V(nariz(a, v)) + V((0, 0, .010 * math.sin(a * 11) * (1 - v))) + V((math.cos(a), math.sin(a), 0)) * .007 * math.sin(a * 11) * (1 - v)); tubo([volta(CAB, a, 1.668, .027) + V(nariz(a, 1)) for a in np.linspace(rad(-176), rad(-4), 34)], .0055, C.ouro, H, 6)
    [moeda(volta(CAB, a, 1.478, .066), .010, (math.cos(a), math.sin(a), 0), H) for a in np.linspace(rad(-160), rad(-20), 9)]
    Q = bez([(.085, .125, 1.79), (.165, .13, 1.70), (.175, .03, 1.60), (.150, -.10, 1.60), (.120, -.215, 1.46), (.115, -.225, 1.30), (.110, -.215, 1.17)], 30)
    def cauda(u, v): i = min(28, int(v * 29)); p = Q[i].lerp(Q[i + 1], v * 29 - i); return p + V(((u - .5) * (.075 + .045 * v), -.010 * math.cos(u * 9) * (.4 + v), .02 * (u - .5)))
    def pesos(co): k = max(0, min(1, (co.z - 1.58) / .12)); return {H: k, S3: 1 - k}
    pesa(grade(cauda, 9, 30, C.faixa, None, .006), pesos); [pesa(tubo([cauda(u, v) for v in np.linspace(0, 1, 26)], .0045, C.ouro), pesos) for u in (0, 1)]; [moeda(cauda(u, 1) + V((0, 0, -.012)), .011, (0, -1, 0), S3) for u in (.1, .5, .9)]


def toga_vidente():
    com(M.toga, ["estrelas"]); [moeda(tronco(a, 1.055, .058) + V((0, 0, -.012 * (i % 2))), .016, (math.cos(a), math.sin(a), 0), S1) for i, a in enumerate(np.linspace(0, TAU, 27)[:-1])]
    # colar de moedas em três voltas
    for k, (z, q) in enumerate(((1.47, 34), (1.43, 40), (1.385, 44))): A = np.linspace(rad(-90 - q), rad(-90 + q), 9 + 2 * k); [moeda(tronco(a, z - .035 * math.cos((a + math.pi / 2) * 1.6), .052), .0125, (math.cos(a), math.sin(a), .1), S3) for a in A]; tubo([tronco(a, z + .016 - .035 * math.cos((a + math.pi / 2) * 1.6), .050) for a in np.linspace(rad(-90 - q - 6), rad(-90 + q + 6), 22)], .004, C.ouro, S3, 5)


def cajado_vidente(n):
    J.cabo(0, 1.46, .0165, I.mad2); J.aneis((.05, .30, .98, 1.26, 1.44), .0175, C.ouro, .016); J.pega(1.02, 1.22, .018, I.cou); J.garras(1.45, .085, .150, C.ouro, 4, 1.02, .0095, .4, 1.05); c = V((0, 0, 1.575)); bola(c, .092, C.vidro, seg=30)
    nev = mat("nevoa_v", (.75, .85, .95), (.25, .40, .70), 7, .5, 0, 0, .001, 0, emi=(.5, .7, 1), forca=.5); [bola(c + V((math.cos(a) * .0905, math.sin(a) * .0905, .02 * math.sin(a * 2))) * 1.0, .006, nev, seg=6) for a in np.linspace(0, TAU, 8)[:-1]]
    J.aro(c, .118, .0055, C.ouro, (.35, -.3, 1)); J.aro(c, .126, .0045, C.ouro, (-.5, -.6, .5)); [bola(c + V((math.cos(a) * .118, math.sin(a) * .112, -.035 * math.cos(a) - .03 * math.sin(a))), .010, C.ouro, seg=8) for a in (1, 3.4)]; J.estrela(c + V((0, 0, .150)), .040, (0, -1, 0), C.ouro, 4); bola(c + V((0, 0, .102)), .018, C.ouro, None, (1, 1, .6))
    for a in (.4, 2.0, 3.55, 5.1): e = V((math.cos(a), math.sin(a), 0)); corrente([e * .030 + V((0, 0, 1.455)), e * .050 + V((0, 0, 1.385))], C.ouro, None, .015, .0022); moeda(e * .050 + V((0, 0, 1.362)), .0165, e, None)
    HASTE["v"] = (1.76, 1.10, 1.14)


def mapa(n):
    """carta do céu aberta entre dois rolos"""
    W, H_ = .50, .34; cur = lambda x: .035 * (abs(x) * 2) ** 2
    F = lambda u, v, o=0.: V(((u - .5) * W, -cur(u - .5) - o + .004 * math.sin(v * 9 + u * 5), (v - .5) * H_)); grade(F, 24, 12, I.pap, None, .006); ceu = pano("mapa_ceu", (.030, .055, .16), (.012, .020, .07), 7); grade(lambda u, v: F(.06 + .88 * u, .08 + .84 * v, .006), 24, 12, ceu, None, .002, borda=C.ouro, rb=.004)
    for s in (0, 1): p = F(s, .5); torno([(.001, -.215), (.020, -.212), (.026, -.198), (.014, -.186), (.026, -.172), (.026, .172), (.014, .186), (.026, .198), (.020, .212), (.001, .215)], I.pap, None, p, seg=16); [torno([(.027, -.010), (.031, 0), (.027, .010)], C.ouro, None, p + V((0, 0, z)), seg=16) for z in (-.165, .165)]; [bola(p + V((0, 0, z)), .019, C.ouro, seg=10) for z in (-.215, .215)]
    E = [(.16, .74), (.28, .60), (.36, .78), (.50, .66), (.62, .80), (.76, .62), (.86, .76), (.22, .30), (.38, .22), (.52, .36), (.68, .24), (.84, .34)]; T = lambda q, o=.012: F(*q, o)
    [J.estrela(T(q, .014), .022 if i % 3 else .030, (0, -1, 0), C.ouro, 4) for i, q in enumerate(E)]; [tubo([T(E[a]), T(E[b])], .0022, C.ouro, None, 5) for a, b in ((0, 1), (1, 2), (2, 3), (3, 4), (4, 5), (5, 6), (7, 8), (8, 9), (9, 10), (10, 11), (3, 9))]; J.aro(T((.5, .5), .012), .105, .0028, C.ouro)


def bolsa_caravana(n, cl):
    w, h, p = .32, .33, .17; y = .225 + p / 2; c = V((0, y, 1.235)); y1 = y + p / 2; C.icone or J._alcas(I.cou, C.ouro); tap = pano("tapete", (.36, .075, .055), (.14, .02, .02), 9); tap2 = pano("tapete2", (.70, .48, .20), (.36, .20, .07), 9); J._saco(w, h, p, tap, c, .06)
    S = lambda x, z, o=.006: V((x * w / 2, y1 + o - .030 * abs(x) ** 3 - .035 * abs(z) ** 5, c.z + z * h / 2))
    for z, m, r in ((.70, tap2, .010), (.56, C.pano, .014), (.42, tap2, .007), (-.42, tap2, .007), (-.56, C.pano, .014), (-.70, tap2, .010)): tubo([S(x, z) for x in np.linspace(-.93, .93, 16)], r, m, None, 7, 0, .5)
    [chapa([(0, .040), (.028, 0), (0, -.040), (-.028, 0)], .008, tap2 if i % 2 else C.pano, Matrix.Translation(S(x, 0, .010))) for i, x in enumerate(np.linspace(-.72, .72, 5))]; [moeda(S(x, -.92, .012) + V((0, 0, -.010)), .013, (0, 1, 0), None) for x in np.linspace(-.8, .8, 8)]
    r_ = V((0, y + .010, 1.235 + h / 2 + .045)); torno([(.001, -.205), (.050, -.200), (.056, -.190), (.056, .190), (.050, .200), (.001, .205)], C.pano2, None, r_, giro=Matrix.Rotation(rad(90), 3, "Y"), seg=20, onda=lambda a, i: 1 + .05 * math.sin(a * 5)); [torno([(.057, -.012), (.063, 0), (.057, .012)], I.cou, None, r_ + V((x, 0, 0)), giro=Matrix.Rotation(rad(90), 3, "Y"), seg=20) for x in (-.11, .11)]
    [tubo([r_ + V((s * .203, math.cos(a) * .040 * a / 12, math.sin(a) * .040 * a / 12)) for a in np.linspace(0, 12, 40)], .004, tap, None, 5) for s in (-1, 1)]; k = V((-.205, y, 1.20)); torno([(.001, -.075), (.030, -.07), (.036, -.03), (.028, .02), (.012, .045), (.014, .06), (.001, .062)], C.ouro, None, k, seg=14)


# ================================================================== Druida: Caçador do Pântano
def _mat_druida(mod):
    C.enf = ["musgo"]; mod.materiais(); C.musgo = mat("musgo", (.13, .19, .035), (.035, .060, .014), 26, .95, 0, 1., .02, .2, pelo=.6); C.folha = mat("folha_p", (.085, .115, .030), (.060, .040, .014), 9, .6, 0, .5, .006, .4); C.ouro = C.metal


def cranio_cervo(c, k, osso=None, chifre_=.17):
    c = V(c); m = I.osso; o = lambda x, y, z: c + V((x, y, z)) * k; bola(c, .056 * k, m, osso, (.98, 1.15, .86), .10)
    tubo([o(0, -.03, -.004), o(0, -.075, -.022), o(0, -.125, -.046), o(0, -.175, -.070), o(0, -.190, -.078)], [.050 * k, .041 * k, .029 * k, .023 * k, .012 * k], m, osso, 14, .05, .78)
    for s in (-1, 1):
        bola(o(s * .040, -.050, .002), .0185 * k, preto(), osso, (.7, 1, 1)); tubo([o(s * .040 + s * .010 * math.cos(a), -.050 + .021 * math.cos(a), .002 + .022 * math.sin(a)) for a in np.linspace(0, TAU, 15)], .005 * k, m, osso, 6); tubo([o(s * .010, -.150, -.044), o(s * .009, -.180, -.062)], .006 * k, preto(), osso, 6); tubo(bez([o(s * .038, -.040, -.020), o(s * .050, -.075, -.040), o(s * .028, -.13, -.066)], 9), .007 * k, m, osso, 6); [bola(o(s * .022, -.085 - .014 * i, -.066 - .006 * i), .006 * k, m, osso, (.8, 1, 1.5), seg=6) for i in range(5)]
    L0 = len(C.lista); J.galhada(o(0, .012, .040), chifre_, m, .0125 * k, .85, 3, d=.02); [prende(q, osso) for q in C.lista[L0:] if osso]


def capuz_cacador():
    H = "Head"; com(M.cabeca_, [], pano=C.couro, forro=C.forro); cranio_cervo((0, -.075, 1.895), 1.22, H, .27)
    anel(CAB, 1.545, 1.668, .036, .026, C.couro2, H, rad(-168), rad(-12), 34, 7, .010, C.fio, .005, forma=lambda a, v: (0, -.022 * math.exp(-((a + math.pi / 2) / .30) ** 2) * v, 0)); [tubo([volta(CAB, rad(-90 + s * 9), z, .052 + .012), volta(CAB, rad(-90 - s * 9), z + .020, .052 + .012)], .0035, C.tira, H, 5) for z in (1.565, 1.592, 1.619) for s in (-1, 1)]
    R = random.Random(4)
    for i in range(20): a = R.uniform(rad(10), rad(170)); z = R.uniform(1.74, 1.86); k = 1 - max(0, z - 1.78) * 3.2; p = volta(CAB, a, min(z, 1.79), .034); p = V((p.x * k, p.y * k + .02, z + .03 * (z > 1.80))); bola(p, R.uniform(.014, .026), C.musgo, H, (1.2, 1.2, .7), .6, seg=9)
    [tubo([(s * .085, -.015, 1.875), (s * .120, .01, 1.80), (s * .124, .02, 1.70)], .008, C.tira, H, 6, 0, .5) for s in (-1, 1)]; [pena((s * .125, .04, 1.72), (s * .35, .35, -1), .17, C.folha, H, (s, 0, .2), .30) for s in (-1, 1)]; [folha(volta(CAB, rad(a), 1.76, .045), (math.cos(rad(a)), math.sin(rad(a)), .5), .10, C.folha, H) for a in (20, 55, 125, 160)]


def cajado_raiz(n):
    N = 40
    for q in range(3):
        f = q * TAU / 3; ab = lambda i: .015 + .010 * math.sin(i * .21 + q) + (.055 * max(0, (i - 30) / 9) ** 1.4); tubo([V((math.cos(i * .34 + f) * ab(i), math.sin(i * .34 + f) * ab(i), 1.50 * i / (N - 1))) for i in range(N)], [.0145 * (1 - .25 * i / N) * (1 + .18 * math.sin(i * 1.7 + q)) for i in range(N)], I.mad, None, 9, .22, 1, 16)
    for q, (a, h, v) in enumerate(((.3, .24, 1), (2.4, .30, -1), (4.5, .20, 1))):   # as pontas se abrem e enrolam
        e = V((math.cos(a), math.sin(a), 0)); x = V((-e.y, e.x, 0)) * v; P_ = bez([e * .062 + V((0, 0, 1.48)), e * .125 + V((0, 0, 1.56)), e * .13 + V((0, 0, 1.50 + h)), e * -.02 + x * .06 + V((0, 0, 1.52 + h)), e * .00 + x * .10 + V((0, 0, 1.52 + h * .62)), e * .07 + x * .05 + V((0, 0, 1.52 + h * .60))], 24); tubo(P_, [.0165 * (1 - (i / 23) ** 1.4) + .003 for i in range(24)], I.mad, None, 9, .25, 1, 16); [ponta(P_[i], P_[i] + e * .05 + V((0, 0, .03)), .006, I.mad, n=6, S=6) for i in (6, 12)]
    R = random.Random(2); [bola(V((math.cos(a) * .045, math.sin(a) * .045, z)), R.uniform(.014, .026), C.musgo, None, (1, 1, .8), .6, seg=9) for a, z in [(R.random() * TAU, R.uniform(1.36, 1.56)) for _ in range(13)]]; [cogumelo((math.cos(a) * .024, math.sin(a) * .024, z), (math.cos(a), math.sin(a), .5), t, mat("chapeu", (.42, .20, .08), (.16, .06, .02), 14, .5, 0, .4, .005, .3, verniz=.4)) for a, z, t in ((.2, 1.24, .060), (.9, 1.205, .042), (3.4, .80, .050), (2.6, 1.30, .046))]
    [folha((math.cos(a) * .05, math.sin(a) * .05, z), (math.cos(a), math.sin(a), .4), .11, C.folha) for a, z in ((1.6, 1.44), (3.9, 1.50), (5.4, 1.40), (.6, 1.52))]; J.fita((0, -.020, 1.30), (0, -1, 0), .24, .022, I.cou, 1); J.fita((.012, -.018, 1.30), (.3, -1, 0), .18, .018, C.musgo, 3); ponta((.055, -.045, 1.12), (.055, -.045, 1.045), .010, I.osso, n=6); tubo([(.012, -.02, 1.29), (.05, -.043, 1.21), (.055, -.045, 1.12)], .003, I.cou, None, 5); J.pega(.96, 1.16, .030, I.cou); HASTE["v"] = (1.78, 1.06, 1.12)


def casco(n):
    """casco de tartaruga do brejo com placas e limo"""
    m = mat("casco", (.20, .14, .065), (.050, .040, .020), 9, .42, 0, .9, .014, .7, verniz=.5); m2 = mat("casco2", (.32, .25, .10), (.10, .08, .03), 12, .4, 0, .9, .012, .7, verniz=.5); S = J.placa("redondo", .56, .66, m, None, .04, bojo=.105, rug=.008, esp=.024)
    def tartaruga(x, z, r, k=6, ang=0.):
        c = S(x, z, .012); A = [S(x + math.cos(a) * r, z + math.sin(a) * r * .86, .008) for a in np.linspace(ang, ang + TAU, k + 1)[:-1]]
        for q, (e, o) in enumerate(((.93, .010), (.66, .022), (.36, .030))): malha([c.lerp(a, e) + V((0, -o + .010, 0)) for a in A] + [c + V((0, -o - .004, 0))], [(i, (i + 1) % k, k) for i in range(k)], (m2, m, m2)[q], False, None, .008, .003)
    for z in (.52, 0, -.52): tartaruga(0, z, .30, 6, math.pi / 6 * 0)
    for s in (-1, 1): [tartaruga(s * .53, z, .27, 6) for z in (.27, -.27)]
    for a in np.linspace(0, TAU, 21)[:-1]: x, z = math.cos(a), math.sin(a); p = S(x * .93, z * .93, .004); q = V((p.x, -.01, p.z)).normalized(); folha(p - q * .02, q, .085, m2, None, (0, -1, 0), 1.0, .25)
    R = random.Random(6); [bola(S(x, z, .020), R.uniform(.014, .030), C.musgo, None, (1.3, .5, 1.1), .6, seg=9) for x, z in [(R.uniform(-.7, .3), R.uniform(.35, .75)) for _ in range(11)] + [(R.uniform(.3, .7), R.uniform(-.7, -.3)) for _ in range(6)]]; [J.fita(S(x, -.80, .01), (0, -1, 0), .15 + .05 * (i % 2), .026, C.folha if i % 2 else C.musgo, i) for i, x in enumerate((-.42, -.18, .10, .36))]; cogumelo(S(-.55, .50, .02), (-.4, -1, .5), .06, mat("chapeu", (.42, .20, .08)))


def cesto(n, cl):
    r0, r1, h = .118, .150, .34; y = .225 + .135; b = V((0, y, 1.08)); C.icone or J._alcas(I.cou, I.met); pl = mat("palha", (.44, .32, .13), (.17, .11, .04), 30, .8, 0, 1., .008, .5); pl2 = mat("palha2", (.25, .22, .08), (.09, .08, .03), 30, .8, 0, 1., .008, .5); NV = 28; R_ = lambda z: r0 + (r1 - r0) * (z / h) ** .7
    [tubo([b + V((math.cos(a) * (R_(z) + .006 * math.cos(q * math.pi)), math.sin(a) * (R_(z) + .006 * math.cos(q * math.pi)) * .88, z)) for q, z in enumerate(np.linspace(.0, h, 13))], .0075, pl2, None, 6) for a in np.linspace(0, TAU, NV + 1)[:-1]]
    for k in range(13): z = h * k / 12; tubo([b + V((math.cos(a) * (R_(z) + .008 * math.cos(NV / 2 * a + k * math.pi)), math.sin(a) * (R_(z) + .008 * math.cos(NV / 2 * a + k * math.pi)) * .88, z)) for a in np.linspace(0, TAU, 113)], .0125, pl if k % 4 else pl2, None, 6)
    torno([(.001, 0), (r0, 0)], pl2, None, b, (1, .88)); torno([(.001, h - .03), (r1 * .95, h - .03)], preto(), None, b, (1, .88)); [tubo([b + V((math.cos(a) * r1 * 1.03, math.sin(a) * r1 * .91, h + .004 + .006 * math.sin(a * 14 + f))) for a in np.linspace(0, TAU, 71)], .012, I.cou, None, 7) for f in (0, math.pi)]
    R = random.Random(3); [bola(b + V((R.uniform(-.09, .09), R.uniform(-.07, .07), h - .005 + R.uniform(0, .02))), R.uniform(.026, .042), C.musgo, None, (1.1, 1.1, .7), .6, seg=9) for _ in range(12)]
    for x, d, t in ((-.06, -.25, .30), (.0, .05, .36), (.055, .3, .27)): p = b + V((x, .01, h)); q = p + V((d * t, .03, t)); tubo([p, p.lerp(q, .5) + V((.01, 0, 0)), q], .0045, C.folha, None, 5); tubo([q, q + V((d * .10, 0, .085))], [.0145, .0125], mat("taboa", (.23, .11, .045), (.09, .04, .015), 30, .95, pelo=.5), None, 9)       # taboas
    [folha(b + V((x, .02, h)), (dx, .25, 1), .24, C.folha, None, (0, 1, 0), .16, .35) for x, dx in ((-.09, -.7), (.09, .8), (.03, .25), (-.03, -.2))]; f_ = b + V((.02, r1 * .88 + .018, .17)); tubo([f_ + V((0, 0, .11)), f_ + V((0, .004, .05)), f_, f_ + V((0, 0, -.055))], [.004, .024, .027, .008], mat("peixe", (.36, .40, .30), (.12, .15, .09), 34, .28, .3, .6, .006, .4, verniz=.7), None, 10, 0, .55); chapa([(-.028, -.045), (0, 0), (.028, -.045), (0, -.028)], .006, C.folha, Matrix.Translation(f_ + V((0, 0, -.045))))


# ================================================================== Necromancer: Açougueiro de Almas
def _mat_necro(mod):
    ferro("metal", (.19, .165, .155), (.085, .022, .014), .48); ferro("metal2", (.115, .085, .080), (.060, .012, .008), .52); C.enf = ["rebites"]; mod.materiais(); C.aco = mat("aco", (.60, .58, .56), (.22, .16, .15), 14, .26, .9, .5, .004, .7)
    C.sangue = mat("sangue", (.27, .008, .006), (.085, .002, .002), 9, .20, 0, .5, .006, 0, verniz=1.); C.avental = mat("avental", (.170, .085, .045), (.085, .006, .005), 5.5, .55, 0, .7, .008, .45, p0=.42, p1=.53, verniz=.25); C.ouro = C.aco; C.couro3 = couro("couro3", (.16, .075, .040))


def elmo_grade():
    H = "Head"; com(M.elmo, ["rebites"]); f = lambda a, z, o=.074: volta(CAB, a, z, o) + V((0, -.012 * math.exp(-((a + math.pi / 2) / .5) ** 2), 0))
    [tubo([f(rad(a), z) for z in np.linspace(1.552, 1.752, 8)], .0072, C.aco, H, 7, .05) for a in np.linspace(-152, -28, 9)]; [tubo([f(rad(a), z, .080) for a in np.linspace(-158, -22, 24)], .0088, C.friso, H, 7) for z in (1.548, 1.655, 1.756)]
    [torno([(.020, -.006), (.026, 0), (.020, .010), (.001, .012)], C.friso, H, f(rad(a), 1.655, .086), giro=V((math.cos(rad(a)), math.sin(rad(a)), 0)).to_track_quat("Z", "Y").to_matrix(), seg=12) for a in (-160, -20)]
    respingo([(f(rad(-70), 1.76, .056), (.3, -1, .3)), (f(rad(-108), 1.79, .044), (-.3, -1, .5)), (volta(CAB, rad(-20), 1.72, .050), (1, -.4, 0))], .020, H, 3); torno([(.030, 1.878), (.034, 1.888), (.018, 1.905)], C.friso, H, (0, .01, 0)); tubo([(0, .01 + math.cos(a) * .026, 1.928 + math.sin(a) * .026) for a in np.linspace(0, TAU, 17)], .0075, C.friso, H, 7)
    corrente([(0, .036, 1.922), (.015, .10, 1.90), (.025, .165, 1.80), (.025, .175, 1.70)], C.friso, H, .028, .0052); gancho((.025, .178, 1.685), .95, H)
    anel(CAB, 1.50, 1.585, .060, .046, C.couro3, H, rad(5), rad(175), 24, 4, .008, C.friso, .005)


def couraca_avental():
    com(M.couraca, ["rebites"])
    def F(u, v): a = rad(-90) + (u - .5) * rad(72 + 26 * v); z = 1.475 - .47 * v; return tronco(a, z, .072 + .012 * math.sin(math.pi * u) + .010 * v + .003 * math.sin(u * 14 + v * 5))
    def pesos(co): k = max(0, min(1, (co.z - 1.08) / .22)); return {S3: k, P: 1 - k}
    pesa(grade(F, 22, 22, C.avental, None, .010, borda=None), pesos); [pesa(tubo([F(u, v) for u, v in l], .0065, C.couro3), pesos) for l in ([(u, 0) for u in np.linspace(0, 1, 22)], [(0, v) for v in np.linspace(0, 1, 18)], [(1, v) for v in np.linspace(0, 1, 18)])]
    F2, p2 = saiote(C.avental, 1.05, .33, (.262, .245), (.268, .285), .10, 5, rad(-90 - 47), rad(-90 + 47), .025, 9, C.couro3, 30, 16, 0, .0065, segue=.60)
    for s in (-1, 1): tubo([F(.5 + s * .44, 0), V((s * .135, -.075, 1.575)), V((s * .110, .03, 1.612)), V((s * .070, .145, 1.545)), V((-s * .02, .175, 1.44))], .017, C.couro3, S3, 8, 0, .35); torno([(.011, -.004), (.017, 0), (.011, .006)], C.aco, S3, F(.5 + s * .44, .02) + V((0, -.012, 0)), giro=DEITA, seg=14)
    respingo([(F(.3, .25) - V((0, .010, 0)), (-.2, -1, 0)), (F(.62, .42) - V((0, .010, 0)), (.2, -1, 0)), (F(.45, .60) - V((0, .010, 0)), (0, -1, 0))], .028, S3, 8); L0 = len(C.lista); respingo([(F2(u, v) - V((0, .010, 0)), (0, -1, 0)) for u, v in ((.35, .22), (.66, .40), (.48, .62))], .030, None, 9); [pesa(o, p2) for o in C.lista[L0:]]
    # cinto de carrasco: corrente com ganchos e um cutelo pequeno
    corrente([tronco(rad(-90 + a), 1.035 - .018 * math.cos(rad(a * 2)), .108) for a in np.linspace(-85, 85, 18)], C.friso, P, .034, .0062); [gancho(tronco(rad(-90 + a), 1.018, .112), k, P, lado=(-math.sin(rad(a)) * 0 + 1, 0, 0)) for a, k in ((-62, 1.0), (-38, .8), (50, .9))]
    M_ = Matrix.Translation(tronco(rad(-12), .98, .150)) @ Matrix.Rotation(rad(78), 4, "Z") @ Matrix.Rotation(rad(12), 4, "Y"); chapa([(-.045, -.20), (.055, -.19), (.060, -.03), (-.040, -.02)], .012, C.aco, M_, P, fio=.25); tubo([M_ @ V((-.02, 0, -.025)), M_ @ V((-.02, 0, .085))], .013, I.mad, P, 8); chapa([(.018, -.195), (.056, -.192), (.061, -.05), (.035, -.09), (.040, -.14)], .0135, C.sangue, M_, P, 0)
    fr = lambda s: tronco(rad(-90 + s * 60), 1.36, .062); [gancho(fr(s), .9, S3) for s in (-1, 1)]


def espaldeiras_gancho():
    com(M.espaldeiras, ["corrente"], 2)
    for l, s in LADOS: cl = "clavicle_" + l; [gancho((s * x, y, z), k, cl, lado=(0, -1, 0) if y > -.05 else (s, 0, 0)) for x, y, z, k in ((.345, .030, 1.415, 1.15), (.330, .115, 1.415, 1.0), (.285, -.075, 1.430, 1.0))]; respingo([((s * .285, -.030, 1.545), (s * .5, -.6, .7)), ((s * .325, .06, 1.505), (s, -.1, .3))], .022, cl, 4 + s)


def manoplas_aco(): com(M.manoplas, [], 2); [respingo([((s * .765, .045, 1.500), (0, 0, 1)), ((s * .60, .03, 1.512), (0, -.5, 1))], .018, o + l, 6) for l, s in LADOS for o in ("hand_",)]; [tubo([(s * x, .072 + math.cos(a) * r, 1.450 + math.sin(a) * r) for a in np.linspace(0, TAU, 18)], .0075, C.couro3, "lowerarm_" + l, 6, 0, .6) for l, s in LADOS for x, r in ((.545, .080), (.655, .066))]


def mortalha_acougue():
    com(M.mortalha, [], 1); y = lambda z: B._em(TOR, z)[2] + .135; [corrente([(-.15, y(1.45) - .02, 1.455), (-.05, y(1.40) + .012, 1.405), (.05, y(1.40) + .012, 1.405), (.15, y(1.45) - .02, 1.455)], C.friso, S3, .034, .0062)]; [gancho((x, y(1.40) + .014, z), 1.05, S3) for x, z in ((-.095, 1.415), (0, 1.392), (.095, 1.415))]


def cutelo(n):
    J.cabo(0, 1.70, .0185, I.mad); J.pega(.86, 1.10, .0195, C.couro3); J.aneis((.04, .80, 1.15), .0190, C.friso, .016); gancho((0, 0, .02), 1.0, None, C.friso)
    L_ = [(-.030, 1.215), (.120, 1.190), (.330, 1.225), (.352, 1.40), (.340, 1.640), (.300, 1.690), (.060, 1.715), (-.030, 1.700)]; chapa(L_, .030, C.aco, J.FRENTE, None, fio=.13); [chapa([(-.036, z - .030), (.055, z - .030), (.055, z + .030), (-.036, z + .030)], .046, C.friso, J.FRENTE, None, .004) for z in (1.275, 1.635)]; [bola((x, -y_, z), .010, C.friso, seg=8) for x in (-.024, .024) for y_ in (.012, .042) for z in (1.275, 1.635)]
    [torno([(.001, -.0175), (.028, -.0175), (.031, 0), (.028, .0175), (.001, .0175)], preto(), None, (0, -.255, 1.615), giro=Matrix.Rotation(rad(90), 3, "Y"), seg=18)]; chapa([(.262, 1.222), (.334, 1.230), (.355, 1.40), (.344, 1.630), (.300, 1.585), (.318, 1.500), (.270, 1.430), (.300, 1.350), (.238, 1.290)], .0245, C.sangue, J.FRENTE, None, 0)
    [tubo([(s * .0135, -y_, z), (s * .0145, -y_, z - c)], [.007, .0035], C.sangue, None, 6) for s in (-1, 1) for y_, z, c in ((.30, 1.35, .10), (.265, 1.44, .13), (.325, 1.25, .05))]; ponta((0, .010, 1.60), (0, .150, 1.66), .020, C.aco, None, (0, 0, .045), 10); torno([(.022, 1.695), (.030, 1.710), (.020, 1.735), (.001, 1.742)], C.friso)
    corrente([(0, .022, 1.52), (0, .070, 1.44), (0, .060, 1.36)], C.friso, None, .028, .005); gancho((0, .060, 1.345), 1.0, None, None, (0, 1, 0)); HASTE["v"] = (1.74, .98, 1.02)


def tabua(n):
    """tábua de corte com cinta de ferro, talhos e ganchos na barra"""
    m = mat("tabua", (.36, .22, .11), (.13, .055, .030), 7, .75, 0, .9, .010, .5, estica=(5, 5, .7)); S = J.placa("torre", .50, .72, m, C.friso, .03, .014, esp=.036); J.tabuas(S, 4, I.mad2)
    for z in (-.62, .62): grade(lambda u, v, z=z: S(-1 + 2 * u, z - .075 + .15 * v, .022), 18, 3, C.metal, None, .010, borda=C.friso, rb=.005); rebites([S(x, z, .034) for x in np.linspace(-.85, .85, 6)], .012, C.aco)
    R = random.Random(12); [tubo([S(x, z, .015), S(x + math.cos(a) * .30, z + math.sin(a) * .22, .016)], [.0055, .002], preto(), None, 5) for x, z, a in [(R.uniform(-.6, .4), R.uniform(-.35, .35), R.uniform(.6, 1.2)) for _ in range(9)]]; respingo([(S(x, z, .014), (0, -1, 0)) for x, z in ((-.30, .30), (.25, .12), (-.05, -.18), (.50, .38))], .038, None, 5)
    M_ = Matrix.Translation(S(.12, .02, .035)) @ Matrix.Rotation(rad(-32), 4, "Y"); chapa([(-.055, -.13), (.055, -.125), (.060, .07), (-.050, .075)], .012, C.aco, M_, None, fio=.2); tubo([M_ @ V((-.018, 0, .07)), M_ @ V((-.018, -.004, .20))], .015, I.mad2, None, 8); torno([(.020, -.012), (.040, -.010), (.040, .010), (.020, .012)], C.friso, None, S(0, .86, .02), giro=DEITA, seg=18)
    [gancho(S(x, -.97, .022), 1.15) for x in (-.62, -.22, .22, .62)]


def saco_acougue(n, cl):
    w, h, p = .33, .38, .18; y = .225 + p / 2; c = V((0, y, 1.225)); y1 = y + p / 2; C.icone or J._alcas(C.couro3, C.friso); m = mat("estopa", (.42, .32, .21), (.15, .018, .012), 6, .9, 0, .9, .008, .3, p0=.36, p1=.50, pelo=.3); J._saco(w, h, p, m, c, .16, 3, .72); q = V((0, y, 1.225 + h / 2)); torno([(.075, -.02), (.040, .012), (.052, .045), (.085, .075), (.070, .070), (.030, .03)], m, None, q, seg=26, onda=lambda a, i: 1 + .13 * math.sin(a * 7 + i)); [torno([(.040, -.008), (.050, 0), (.040, .008)], I.cor, None, q + V((0, 0, z)), seg=18) for z in (.006, .020)]
    corrente([(-.155, y + .02, 1.33), (-.08, y1 + .014, 1.285), (0, y1 + .022, 1.27), (.08, y1 + .014, 1.285), (.155, y + .02, 1.33)], C.friso, None, .034, .0062); [gancho((x, y1 + .024, z), 1.15) for x, z in ((-.07, 1.280), (.075, 1.280))]; respingo([((-.04, y1 - .006, 1.16), (0, 1, 0)), ((.06, y1 - .012, 1.12), (.1, 1, 0)), ((.0, y1 - .002, 1.22), (0, 1, 0))], .034, None, 2); caveira((.0, y1 + .022, 1.165), .40, I.osso, None, (0, 1, .1))
    M_ = Matrix.Translation((-.175, y + .01, 1.24)) @ Matrix.Rotation(rad(90), 4, "Z") @ Matrix.Rotation(rad(168), 4, "Y"); chapa([(-.035, -.16), (.045, -.15), (.050, .02), (-.030, .025)], .010, C.aco, M_, None, fio=.22); tubo([M_ @ V((-.012, 0, .02)), M_ @ V((-.012, 0, .115))], .012, I.mad, None, 8)


# ================================================================== anéis e amuletos (só no ícone)
def anel_dez():
    J._mats(); cl = C.classe; d = V((.35, -1, .30)).normalized(); G = olhar(d); F = lambda a, k=1.: G @ V((math.cos(a) * .10 * k, 0, math.sin(a) * .10 * k)); t = F(math.pi / 2) + V((0, -.012, .030))
    if cl == "druida": [tubo([F(a) + G @ V((math.cos(a) * math.cos(a * 9 + q) * .012, math.sin(a * 9 + q) * .012, math.sin(a) * math.cos(a * 9 + q) * .012)) for a in np.linspace(0, TAU, 110)], .0085, mat("junco%d" % i, ((.30, .36, .10), (.44, .34, .14), (.20, .26, .08))[i], None, 26, .7), None, 6) for i, q in enumerate((0, 2.1, 4.2))]; flor(t, (0, -1, .5), .062, mat("lirio", (.80, .72, .58), (.55, .35, .40), 6, .5), mat("miolo", (.7, .45, .06)), None, 7); [folha(t, (s, -.2, .1), .085, C.folha, cima=(0, -1, 0)) for s in (-1, 1)]; return
    m = C.ouro if cl == "arcanista" else C.friso; torno([(.10 + .017 * math.cos(g), .027 * math.sin(g)) for g in np.linspace(0, TAU, 15)], m, None, (0, 0, 0), seg=64, giro=G @ DEITA)
    if cl == "arcanista": torno([(.001, -.008), (.060, -.008), (.066, 0), (.060, .008), (.050, .005), (.044, .010), (.001, .010)], m, None, t, giro=d.to_track_quat("Z", "Y").to_matrix(), seg=30); J.estrela(t + d * .013, .036, d, C.pano2, 4); [bola(t + d * .010 + G @ V((math.cos(a) * .054, 0, math.sin(a) * .054)), .0045, m, seg=6) for a in np.linspace(0, TAU, 15)[:-1]]
    else: tubo(bez([t + G @ V((-.055, 0, -.025)), t + G @ V((-.070, -.01, .06)), t + G @ V((.0, -.02, .12)), t + G @ V((.075, -.02, .07)), t + G @ V((.060, -.02, .0)), t + G @ V((.025, -.02, .010))], 22), [.014 * (1 - (i / 21) ** 3) + .001 for i in range(22)], C.aco, None, 9); bola(t + G @ V((-.010, -.018, .045)), .024, C.sangue, None, (1, 1, 1.25)); tubo([t + G @ V((-.055, 0, -.035)), t + G @ V((.050, 0, -.035))], .013, C.friso, None, 8)


def amuleto_dez():
    J._mats(); cl = C.classe; P_ = [V((math.sin(a) * .13, .02, .12 - math.cos(a) * .15)) for a in np.linspace(rad(18), rad(342), 40)]; c = V((0, -.008, -.090))
    if cl == "druida": tubo(P_, .0055, I.cor, None, 7, .15); [bola(P_[i], .011, (I.osso, I.mad, C.musgo)[i % 3], seg=9) for i in (2, 4, 6, 33, 35, 37)]; tubo(bez([(0, 0, -.035), (-.012, -.01, -.09), (.018, -.012, -.15), (.050, -.01, -.185)], 18), [.030 * (1 - (i / 17) ** 1.6) + .002 for i in range(18)], I.osso, None, 12, .06); [tubo([(math.cos(a) * .031, math.sin(a) * .031, -.045 - .010 * k) for a in np.linspace(0, TAU, 20)], .0055, I.cou, None, 6) for k in range(3)]; [folha((s * .02, -.01, -.040), (s, -.2, -.35), .075, C.folha, cima=(0, -1, 0)) for s in (-1, 1)]; return
    corrente(P_, C.ouro if cl == "arcanista" else C.friso, None, .026, .0042); J.aro((0, 0, -.030), .012, .004, C.ouro)
    if cl == "arcanista": olho(c, .042, None, (0, -1, 0), gema("iris_v", (.04, .30, .55), .5)); J.aro(c, .052, .009, C.ouro); J.raios_sol(c, .058, .082, 16, C.ouro, C.ouro, (0, -1, 0), .007); [moeda(c + V((x, 0, -.082 - .010 * (x == 0))), .015, (0, -1, 0), None) for x in (-.042, 0, .042)]; return
    chapa([(-.045, -.075), (.045, -.075), (.050, -.065), (.050, .045), (.028, .070), (-.028, .070), (-.050, .045), (-.050, -.065)], .012, C.aco, Matrix.Translation(c + V((0, 0, -.012)))); J.aro(c + V((0, -.007, .040)), .011, .004, C.friso); bola(c + V((0, -.006, .040)), .009, preto(), None, (1, .3, 1)); [tubo([c + V((x, -.009, .010 - .055 * a)), c + V((x, -.009, .010 - .055 * b))], .0038, preto(), None, 5) for x, a, b in ((-.022, 0, 1), (-.004, 0, 1), (.014, 0, 1))]; tubo([c + V((-.032, -.009, -.030)), c + V((.026, -.009, -.002))], .0038, preto(), None, 5); respingo([(c + V((.022, -.008, -.040)), (0, -1, 0))], .015, None, 3)


# ================================================================== junta tudo
def preparar(mod):
    """troca as receitas de base pelas do nível 10; devolve as peças vestidas"""
    global M
    M = mod; cl = C.classe; C.n = FORMA[cl]; C.t = .05; {"arcanista": _mat_arcano, "druida": _mat_druida, "necromancer": _mat_necro}[cl](mod); J.C = C; J._mats()
    J._aa, J._ad, J._an, J._la, J._ed, J._en = cajado_vidente, cajado_raiz, cutelo, mapa, casco, tabua; J._mo2 = {"arcanista": bolsa_caravana, "druida": cesto, "necromancer": saco_acougue}[cl]; J.anel, J.amuleto = anel_dez, amuleto_dez; E = ["estrelas"]; p = mod.PECAS
    if cl == "arcanista": return {"cabeca": turbante, "peito": toga_vidente, "ombros": lambda: com(p["ombros"], E), "maos": lambda: com(p["maos"], E), "pernas": lambda: com(p["pernas"], E), "pes": lambda: com(p["pes"], []), "capa": lambda: com(p["capa"], E)}
    if cl == "druida": return {"cabeca": capuz_cacador, "peito": lambda: com(p["peito"], ["musgo"]), "ombros": lambda: com(p["ombros"], ["casca", "musgo"], prin=C.casca), "maos": lambda: com(p["maos"], ["folhas"]), "pernas": lambda: com(p["pernas"], ["musgo"]), "pes": lambda: com(p["pes"], ["musgo"]), "capa": lambda: com(p["capa"], ["cipos", "musgo"])}
    return {"cabeca": elmo_grade, "peito": couraca_avental, "ombros": espaldeiras_gancho, "maos": manoplas_aco, "pernas": lambda: com(p["pernas"], []), "pes": lambda: com(p["pes"], []), "capa": mortalha_acougue}
