# Armaduras de metal do Necromancer: sete peças por conjunto, com a forma mudando a cada nível.
from conj_base import *
import conj_base as B

LADOS = (("l", 1), ("r", -1))


def materiais():
    c, d, l = C.cor, C.det, C.luz; n = C.n; q = .22 + .38 * (n < 3)          # os primeiros são enferrujados
    C.metal = ferro("metal", c, mis(vezes(c, .4), (.105, .048, .024), q), .56 - .012 * n); C.metal2 = ferro("metal2", vezes(c, .62), mis(vezes(c, .25), (.10, .03, .01), q), .5)
    C.friso = ferro("friso", d, vezes(d, .35), .34); C.cota = mat("cota", (.030, .028, .034), (.006, .006, .008), 60, .55, .7, 1., .01, .5, estica=(1, 1, 1.6))
    C.trapo = pano("trapo", mis(vezes(c, .5), (.050, .030, .034), .6)); C.osso = osso("osso", mis((.62, .50, .34), d, .25) if n in (3, 6, 12, 16, 18, 20) else (.55, .44, .30))
    C.couro = couro("couro", (.075, .045, .030)); C.corda = mat("corda", (.20, .145, .085), (.06, .038, .02), 40, .95, 0, 1., .01, .2); C.carne = mat("carne", (.34, .035, .030), (.05, .004, .006), 9, .28, 0, .8, .02, .3, verniz=.8)
    C.brilho = luz("brilho", l, 2.4) if max(l) > .02 else C.friso; C.fogo = chama_mat("fogo", l); C.gema = gema("gema", l if max(l) > .02 else (.3, .1, .05)); C.pele = couro("pele", mis(c, (.12, .03, .05), .5), None, 9, .5)
    C.enfeite = C.osso if tem("caveiras", "costelas", "coroa_grande", "asas_osso") else C.friso


def crava(p, d, h, r=.02, osso=None, m=None):
    p = V(p); return ponta(p, p + V(d).normalized() * h, r, m or (C.osso if C.n % 2 else C.metal), osso, n=6)


# ------------------------------------------------------------------ elmo
def elmo():
    n, t = C.n, C.t; H = "Head"; f = [("chapeu"), "sallet", "balde", "sallet", "bico", "pontudo", "caveira", "balde", "tuneis", "sallet", "boca", "caveira", "corinto", "capuz", "pontudo", "bico", "caveira", "balde", "caveira", "capuz", "caveira"][n]
    casca({"Head", "neck_01"}, .012, B.preto(), [((0, 0, 1.535), (0, 0, -1))], .45, esp=0, alisa=2)
    def cupula(z0, off, m, a0=-math.pi, a1=math.pi, topo=0., bico=0.):
        def F(u, v):
            a = a0 + (a1 - a0) * u; g = v * math.pi / 2; z = z0 + (1.832 + off + topo - z0) * math.sin(g); k = math.cos(g) ** .8
            p = volta(CAB, a, min(z0 + .06 * v, 1.74), off); y = .0 + (p.y) * k; x = p.x * k; return V((x, y - bico * max(0, -math.sin(a)) ** 6 * math.sin(math.pi * min(1, v * 1.4)) * .5 + (.02 * v), z + topo * v ** 5 * 1.5))
        return grade(F, 36, 14, m, H, .012, None, a1 - a0 > 6.2)
    def viseira(z0, z1, meia, off, m, fenda, avanco=.03, borda=None):
        """rosto: placa em quilha com aberturas; fenda(x, z) = True onde é buraco"""
        def F(u, v):
            a = -math.pi / 2 + (2 * u - 1) * meia; z = z0 + (z1 - z0) * v; p = volta(CAB, a, max(1.60, z), off); p.z = z; q = math.exp(-(p.x / .045) ** 2) * math.sin(math.pi * min(1, .18 + .82 * v)) ** .7; p.y -= avanco * q + .012 * (1 - v); return p
        return grade(F, 48, 30, m, H, .012, lambda u, v: fenda(F(u, v).x, F(u, v).z), borda=borda)
    olhos = lambda x, z: .020 < abs(x) < .072 and abs(z - 1.700 - abs(x) * .22) < .013
    respiro = lambda x, z: 1.575 < z < 1.630 and .012 < abs(x) < .062 and (abs(x) * 100) % 2 < 1.0
    if f == "chapeu":                                        # chapéu de ferro remendado sobre capuz de saco
        casca({"Head", "neck_01", "spine_03"}, .024, C.trapo, [((0, 0, 1.50), (0, 0, -1)), ((0, -.030, 1.70), (0, -1, .25))], .30, esp=.010, alisa=4)
        cupula(1.745, .030, C.metal); torno([(.118, 1.752), (.150, 1.742), (.185, 1.722), (.200, 1.716), (.198, 1.724), (.150, 1.752), (.118, 1.768)], C.metal, H, (0, .0, 0), (1, 1.10), onda=lambda a, i: 1 + .025 * math.sin(a * 5 + i))
        for a in range(10): bola(volta(CAB, TAU * a / 10, 1.745, .052) + V((0, 0, .022)), .008, C.friso, H, seg=8)
        chapa([(-.045, -.03), (.04, -.035), (.05, .03), (-.04, .035)], .008, C.metal2, Matrix.Translation((.045, -.092, 1.800)) @ Matrix.Rotation(rad(-52), 4, "X"), H); return
    if f == "sallet":                                        # celada: cúpula baixa, viseira em quilha e cobre-nuca
        cupula(1.70, .026, C.metal, topo=.02, bico=.03); viseira(1.545, 1.735, 1.25, .030, C.metal2, lambda x, z: olhos(x, z) or respiro(x, z), .040, C.friso)
        for k in range(3): anel(CAB, 1.66 - .04 * k, 1.61 - .04 * k, .030 + .008 * k, .048 + .010 * k, C.metal, H, rad(-8), rad(188), 24, 2)
        tubo([(0, -.140, 1.735), (0, -.075, 1.852), (0, .03, 1.895), (0, .10, 1.83), (0, .145, 1.72)], [.010, .014, .015, .013, .007], C.friso, H)
    if f == "balde":                                         # grande elmo fechado com cruz de ferro
        cupula(1.76, .032, C.metal, topo=-.012); anel(CAB, 1.535, 1.775, .040, .034, C.metal, H, rad(20), rad(160), 20, 4); viseira(1.525, 1.775, 1.30, .036, C.metal, lambda x, z: olhos(x, z) or (respiro(x, z)), .030)
        tubo([(0, -.158, 1.535), (0, -.172, 1.64), (0, -.160, 1.775), (0, -.05, 1.878)], .012, C.friso, H); tubo([volta(CAB, a, 1.735, .050) for a in np.linspace(rad(-172), rad(-8), 15)], .010, C.friso, H)
        rebites([volta(CAB, a, 1.775, .046) for a in np.linspace(0, TAU, 17)[:-1]], .007, C.friso, H)
    if f == "bico":                                          # máscara da peste: bico longo e respiradouros
        cupula(1.70, .024, C.metal); anel(CAB, 1.54, 1.71, .030, .026, C.metal, H, rad(5), rad(175), 20, 4); viseira(1.60, 1.745, 1.30, .026, C.metal2, lambda x, z: (abs(x) - .045) ** 2 + (z - 1.700) ** 2 < .021 ** 2, .010)
        P = bez([(0, -.115, 1.665), (0, -.20, 1.67), (0, -.27, 1.62), (0, -.315, 1.53)], 14); tubo(P, [.058 * (1 - i / 13) ** .75 + .004 for i in range(14)], C.friso, H, 12, .04, .85); rebites([P[i] + V((s * .036 * (1 - i / 14), -.004, .022)) for i in (2, 5, 8) for s in (-1, 1)], .006, C.metal, H)
        for _, s in LADOS:
            torno([(.021, 0), (.028, .004), (.028, .014), (.020, .018)], C.friso, H, (s * .045, -.128, 1.700), giro=Matrix.Rotation(rad(90), 3, "X"), seg=14); torno([(.030, 0), (.034, .02), (.030, .055), (.012, .060)], C.metal, H, (s * .085, -.085, 1.595), giro=olhar((s * .7, -.7, -.15)) @ Matrix.Rotation(rad(90), 3, "X"), seg=14)
            tubo(bez([(s * .115, -.13, 1.58), (s * .16, -.10, 1.50), (s * .13, .05, 1.47), (s * .08, .14, 1.52)]), [.016 * (1 + .14 * (i % 2)) for i in range(16)], C.couro, H)
    if f == "pontudo":                                       # capuz de carrasco em ferro
        cupula(1.70, .028, C.metal, topo=.10); anel(CAB, 1.50, 1.71, .062, .030, C.metal, H, rad(10), rad(170), 20, 5); viseira(1.50, 1.755, 1.32, .032, C.metal, lambda x, z: olhos(x, z), .045, C.friso); anel(TOR, 1.50, 1.565, .075, .030, C.metal2, H, nu=30, nv=2, borda=C.friso)
        for k in range(5): tubo([(-.030, -.166 + k * .001, 1.52 + k * .030), (.030, -.166 + k * .001, 1.535 + k * .030)], .004, C.friso, H, 5)
    if f == "corinto":                                       # corinto com crista de lâminas de osso
        cupula(1.70, .028, C.metal, topo=.01); anel(CAB, 1.53, 1.71, .040, .028, C.metal, H, rad(5), rad(175), 20, 4); viseira(1.515, 1.76, 1.28, .030, C.metal, lambda x, z: olhos(x, z) or (abs(x) < .014 and z < 1.665), .040, C.friso)
        for i in range(11):
            a = rad(-20 + 19 * i); b = V((0, .010 - math.cos(a) * .125, 1.73 + math.sin(a) * .135)); ponta(b, b + V((0, -math.cos(a), math.sin(a))) * (.10 + .05 * math.sin(math.pi * i / 10)), .017, C.osso, H, (0, .015, 0), 6)
    if f == "tuneis":                                        # elmo roído, com vermes saindo dos furos
        R = random.Random(8); cupula(1.70, .028, C.metal, topo=.0); anel(CAB, 1.53, 1.71, .040, .028, C.metal, H, rad(5), rad(175), 20, 4); viseira(1.525, 1.745, 1.28, .030, C.metal2, lambda x, z: olhos(x, z) or respiro(x, z), .035, C.friso)
        for i in range(9):
            a = R.uniform(-3.1, 3.1); z = R.uniform(1.60, 1.80); p = volta(CAB, a, z, .032); d = V((math.cos(a), math.sin(a), .5)); torno([(.013, 0), (.021, .004), (.018, .012), (.010, .010)], C.friso, H, p, giro=d.to_track_quat("Z", "Y").to_matrix(), seg=10)
            if i % 2 == 0: tentaculo(p, d, R.uniform(.08, .15), .012, C.carne, H, i)
    if f == "boca":                                          # o elmo é uma boca aberta em volta do rosto
        cupula(1.70, .030, C.metal, topo=.0, bico=.05); anel(CAB, 1.53, 1.71, .042, .030, C.pele, H, rad(-10), rad(190), 22, 4)
        for s, z, c in ((1, 1.765, -1), (-1, 1.575, 1)):
            G = [volta(CAB, a, 1.66, .040) + V((0, -.030 * math.cos((a + math.pi / 2)) , (z - 1.66) * (.45 + .55 * math.cos(a + math.pi / 2)))) for a in np.linspace(rad(-165), rad(-15), 19)]; tubo(G, .020, C.carne, H, 9, .15); dentes(G[1:-1], [(0, -.35, c)] * 17, .055, C.osso, H)
        for _, s in LADOS: olho((s * .075, -.085, 1.80), .024, H, (s * .5, -.8, .3), palp=C.pele)
    if f == "caveira":                                       # crânio de gigante vestido como elmo
        k = 1.36 + .10 * (n >= 18); caveira((0, .004, 1.675), k, C.osso, H, det=5200); anel(CAB, 1.52, 1.70, .050, .040, C.metal, H, rad(12), rad(168), 20, 4, borda=C.friso)
        if n < 18: anel(CAB, 1.765, 1.800, .052, .040, C.metal, H, nu=34, nv=1, borda=C.friso)
    if f == "capuz":                                         # capuz fundo com vazio dentro
        def F(u, v):
            a = rad(-90 + 34) + rad(292) * u; z = 1.49 + .40 * v; p = volta(CAB, a, min(1.80, z), .050 + .015 * math.sin(a * 6) * (1 - v)); q = max(0, (v - .62) / .38); p.x *= 1 - q ** 2.2; p.y = p.y * (1 - q ** 2) - .055 * abs(math.cos((u - .5) * math.pi)) ** .01 * (abs(u - .5) * 2) ** 6; p.z = z + .015 * math.sin(math.pi * v); p.y += .05 * q; return p
        grade(F, 48, 24, C.trapo, H, .012, borda=C.friso, rb=.009); anel(TOR, 1.46, 1.56, .055, .040, C.trapo, "spine_03", nu=40, nv=3)
        if n == 13:
            for p, r in (((0, -.112, 1.72), .024), ((-.042, -.108, 1.675), .017), ((.044, -.106, 1.678), .019), ((.014, -.118, 1.635), .013)): olho(p, r, H, (p[0] * 3, -1, 0), palp=C.pele)
        else: caveira((0, -.012, 1.665), .98, C.osso, H, det=3200)
    # ---- o que o conjunto põe por cima
    if n == 1: [crava(volta(CAB, a, 1.755, .030), (math.cos(a) * .55, math.sin(a) * .55, 1), .055 + .02 * (i % 2), .009, H, C.friso) for i, a in enumerate(np.linspace(0, TAU, 13)[:-1])]
    if n == 3:
        for _, s in LADOS:
            for k in range(3): tubo(bez([(s * .02, .125 - .02 * k, 1.80 - .05 * k), (s * .15, .08, 1.80 - .055 * k), (s * .155, -.07, 1.735 - .055 * k), (s * .07, -.165, 1.655 - .035 * k)]), [.006 + .009 * math.sin(math.pi * i / 15) for i in range(16)], C.osso, H)
    if n == 9:                                               # crista de lua crescente
        chapa([(math.sin(a) * .17, -math.cos(a) * .17 + .03) for a in np.linspace(rad(-128), rad(128), 25)] + [(math.sin(a) * .125, -math.cos(a) * .125 + .062) for a in np.linspace(rad(122), rad(-122), 25)], .020, C.brilho, Matrix.Translation((0, -.085, 1.965)), H)
    if tem("chifres"):
        for _, s in LADOS: chifre((s * .088, -.015, 1.765), [(s * .10, 0, .02), (s * .17, -.02, .12), (s * .10, -.07, .24)], .030, C.osso, H)
    if tem("chifres_grandes"):
        for _, s in LADOS:
            if n == 17: chifre((s * .085, -.01, 1.755), [(s * .20, .06, .02), (s * .33, .02, .13), (s * .24, -.10, .34)], .046, C.osso, H); chifre((s * .07, -.07, 1.79), [(s * .04, -.08, .04), (s * .07, -.12, .13)], .022, C.osso, H)
            elif n == 19: chifre((s * .080, .02, 1.80), [(s * .06, .04, .16), (s * .20, .10, .26), (s * .17, .02, .44)], .036, C.osso, H)
            else: chifre((s * .085, .0, 1.77), [(s * .24, .08, -.02), (s * .36, -.06, .06), (s * .22, -.18, .30)], .044, C.osso, H); chifre((s * .06, .05, 1.82), [(s * .06, .06, .12), (s * .15, .04, .30)], .026, C.osso, H)
    if tem("coroa", "coroa_grande"):
        g = tem("coroa_grande"); m = C.friso; base = [volta(CAB, a, 1.775, .055) + V((0, 0, .022)) for a in np.linspace(0, TAU, 41)]; tubo(base, .013, m, H); tubo([p + V((0, 0, .030)) for p in base], .008, m, H)
        for i in range(12 if g else 9):
            a = TAU * i / (12 if g else 9) - math.pi / 2; p = volta(CAB, a, 1.775, .055) + V((0, 0, .03)); h = (.20 if g else .12) * (1.25 if i == 0 else (1 if i % 2 == 0 else .62)); q = p + V((math.cos(a) * .035, math.sin(a) * .035, h)); ponta(p, q, .020, m, H, (math.cos(a) * .015, math.sin(a) * .015, 0), 7)
            if i % 2 == 0: bola(p + V((math.cos(a) * .014, math.sin(a) * .014, .014)), .012, C.gema, H, seg=8)
    if tem("asas_osso") and n in (12, 15): [ponta((s * .10, .02, 1.72 + .02 * k), (s * (.21 + .02 * k), .10 + .03 * k, 1.80 + .075 * k), .015, C.osso, H, (0, 0, .03)) for _, s in LADOS for k in range(4)]
    if tem("chamas"):
        chama((0, .02, 1.86), .30, .055, C.fogo, H, (0, .25, 1), n, 7)
    if tem("tentaculos") and n == 13: [tentaculo(volta(CAB, a, 1.60, .05), (math.cos(a) * .5, math.sin(a) * .8, -.5), .20, .018, C.pele, H, i, C.brilho) for i, a in enumerate(np.linspace(rad(20), rad(160), 6))]
    if n == 14:                                              # argolas e correntes em brasa caindo do elmo
        for _, s in LADOS: corrente([(s * .115, -.02, 1.70), (s * .165, -.06, 1.60), (s * .15, -.10, 1.47)], C.brilho, H)
    if n == 20: tubo([(math.cos(a) * .27, .16, 1.80 + math.sin(a) * .27) for a in np.linspace(0, TAU, 41)], .009, C.brilho, H); [ponta((math.cos(a) * .27, .16, 1.80 + math.sin(a) * .27), (math.cos(a) * .345, .16, 1.80 + math.sin(a) * .345), .014, C.brilho, H, n=5) for a in np.linspace(0, TAU, 17)[:-1]]


# ------------------------------------------------------------------ couraça
def couraca():
    n, t = C.n, C.t; S3, S2, S1, P = "spine_03", "spine_02", "spine_01", "pelvis"; tipo = [0, 0, 1, 3, 2, 1, 0, 1, 2, 1, 4, 1, 0, 4, 2, 3, 3, 1, 3, 0, 3][n]; g = .012 * t
    casca({"pelvis", "spine_01", "spine_02", "spine_03", "clavicle_l", "clavicle_r", "upperarm_l", "upperarm_r", "neck_01"}, .009, C.cota, [((0, 0, .93), (0, 0, -1)), ((0, 0, 1.56), (0, 0, 1)), ((.36, 0, 0), (1, 0, 0)), ((-.36, 0, 0), (-1, 0, 0))], .3, esp=.004, alisa=2)
    def placa(frente, m, borda):
        c = -math.pi / 2 if frente else math.pi / 2
        def F(u, v):
            z = 1.165 + (1.535 if frente else 1.55) * v - 1.165 * v; q = max(0, (z - 1.31) / .23); h = rad(93) - rad(43) * q ** .8; a = c + (2 * u - 1) * h; b = math.sin(math.pi * min(1, .12 + v * .95)); p = tronco(a, z, .034 + g + .018 * b)
            if frente:
                x = p.x
                if tipo == 0: p.y -= .030 * math.exp(-(x / .030) ** 2) * b
                elif tipo == 1: p.y -= .022 * b * math.exp(-((abs(x) - .085) / .055) ** 2) * (z > 1.0) + .012 * b
                elif tipo == 2: p.y -= .045 * b * math.exp(-(x / .11) ** 2)
                elif tipo == 4: p.y -= .035 * b
            return p
        def buraco(u, v):
            if tipo != 4 or not frente: return False
            p = F(u, v); return ((p.x) / .115) ** 2 + ((p.z - 1.315) / .060) ** 2 < 1
        return F, grade(F, 44, 26, m, S3, .014, buraco, borda=borda, rb=.008)
    Fp, _ = placa(True, C.metal, C.friso); placa(False, C.metal, C.friso)
    # barriga e costas em lâminas sobrepostas
    for k in range(4):
        z = 1.185 - .052 * k; anel(TOR, z, z - .066, .026 + g, .040 + g, C.metal if k % 2 else C.metal2, S2 if k < 2 else S1, nu=40, nv=2, forma=lambda a, v: (0, -.012 * max(0, -math.sin(a)) ** 8, -.012 * max(0, -math.sin(a)) ** 6))
    # gola
    torno([(.100, 1.505), (.092, 1.535), (.098, 1.565), (.112, 1.590)], C.metal, S3, (0, .030, 0), (1.02, 1.05), esp=.010); torno([(.108, 1.582), (.121, 1.592), (.110, 1.602)], C.friso, S3, (0, .030, 0), (1.02, 1.05))
    # cinto, fivela, escarcelas e tabardo
    anel(TOR, .985, 1.045, .046 + g, .046 + g, C.couro if n < 5 else C.metal2, P, nu=40, nv=2, borda=C.friso); saiote(C.trapo, 1.0, .46 - .10 * t, (.20, .165), (.225, .215), .30, n, rad(-90 - 25), rad(-90 + 25), .02, NU=20); saiote(C.trapo, 1.0, .40 - .10 * t, (.20, .165), (.24, .23), .30, n + 4, rad(90 - 30), rad(90 + 30), .02, NU=20)
    for l, s in LADOS:
        for q, (c0, ab, z0, z1, os) in enumerate(((-48, 24, 1.0, .76, "thigh_" + l), (0, 24, 1.01, .79, "thigh_" + l), (52, 26, 1.0, .80, "pelvis"))):
            for k in range(2 + (n > 6)):
                a, b = z0 - (z0 - z1) * k / (2 + (n > 6)), z0 - (z0 - z1) * (k + 1.25) / (2 + (n > 6)); K = 1 - .10 * k
                def F(u, v, a=a, b=b, K=K, c0=c0, ab=ab, k=k): g_ = rad(c0 + (2 * u - 1) * ab * K); z = a + (b - a) * v - (.030 * (1 - (2 * u - 1) ** 2) * v if n % 3 else 0); p = tronco(g_ if s > 0 else math.pi - g_, max(.9, z), .045 + .010 * k + .018 * v); p.z = z; return p
                grade(F, 12, 4, C.metal if k % 2 == 0 else C.metal2, os, .010, borda=C.friso if k == 0 or n > 9 else None, rb=.0055)
    fy = -.158 - g
    if tem("caveiras", "coroa", "coroa_grande", "costelas") and n > 4: caveira((0, fy - .012, 1.015), .46 + .16 * t, C.osso, P)
    elif n == 0: tubo([tronco(a, 1.015 + .010 * math.sin(a * 3), .064) for a in np.linspace(0, TAU, 40)], .013, C.corda, P, 7, .1); tubo(bez([(.01, -.165, 1.01), (.03, -.20, .96), (.02, -.185, .88)]), [.012] * 15 + [.018], C.corda, P, 7, .15); tubo(bez([(-.01, -.165, 1.01), (-.05, -.20, .95), (-.03, -.185, .90)]), [.012] * 15 + [.018], C.corda, P, 7, .15)
    else: chapa([(-.05, -.035), (.05, -.035), (.062, 0), (.05, .035), (-.05, .035), (-.062, 0)], .020, C.friso, Matrix.Translation((0, fy, 1.015)), P); bola((0, fy - .012, 1.015), .018, C.gema if n else C.metal, P, (1, .6, 1))
    # ---- enfeites da lista
    fr = lambda x, z, o=.010: (lambda p: V((p.x, p.y - o, p.z)))(min((Fp(u, (z - 1.165) / .37) for u in np.linspace(0, 1, 60)), key=lambda p: abs(p.x - x)))
    if tem("rebites") and n < 4: rebites([fr(x, z, .004) for z in (1.20, 1.27, 1.34, 1.41) for x in (-.13, .13)] + [fr(x, 1.47, .004) for x in (-.09, -.03, .03, .09)], .009, C.friso, S3)
    if n == 0:
        for s in (-1, 1): tubo([fr(s * x, z, .012) for x, z in ((-.135, 1.46), (-.07, 1.40), (0, 1.33), (.08, 1.25), (.15, 1.18))], .011, C.corda, S3, 7, .12)
        chapa([(-.05, -.04), (.055, -.045), (.05, .04), (-.045, .045)], .010, C.metal2, Matrix.Translation(fr(.075, 1.40, .006)) @ Matrix.Rotation(.4, 4, "Y"), S3)
    if tem("pregos"): [crava(fr(x, z, 0), (x * 1.5, -1, .15), .075, .010, S3, C.friso) for x, z in ((-.13, 1.42), (-.06, 1.45), (.06, 1.45), (.13, 1.42), (-.11, 1.30), (.11, 1.30), (0, 1.22))]
    if tem("gravura"):
        m = C.brilho; [tubo([fr(s * x, z, .005) for x, z in ((.028, 1.21), (.045, 1.30), (.115, 1.36), (.105, 1.44), (.040, 1.40), (.028, 1.47))], .0065, m, S3, 6) for s in (-1, 1)]; runa(fr(0, 1.345, .010), .080, m, S3, sem=n)
    if tem("corrente"): corrente([fr(-.14, 1.46, .02), fr(-.05, 1.36, .035), fr(.05, 1.30, .035), fr(.15, 1.22, .02)], C.friso, S3, .042, .008)
    if tem("correntes_brasa"): [corrente([fr(s * -.14, 1.46, .02), fr(0, 1.34, .045), fr(s * .15, 1.20, .02)], C.brilho, S3, .046, .009) for s in (-1, 1)]
    if tem("costelas"):
        tubo([(0, fr(0, z, .02).y, z) for z in (1.47, 1.40, 1.33, 1.26, 1.20)], [.016, .020, .018, .017, .010], C.osso, S3, 8, .2)
        for s in (-1, 1):
            for k in range(6):
                z = 1.455 - .047 * k; P_ = [tronco(-math.pi / 2 + s * a, z - .030 * math.sin(a) + .02 * (a > 1.2), .062 + g + .012 * math.sin(a * 1.4)) for a in np.linspace(.06, 1.75, 16)]; tubo(P_, [.008 + .010 * math.sin(math.pi * min(1, i / 15 + .12)) for i in range(16)], C.osso, S3 if k < 4 else S2, 8, .14)
    if tem("caveiras") and n != 12:
        if n == 6:
            for x, z, k in ((0, 1.40, .62), (-.105, 1.42, .46), (.105, 1.42, .46), (-.065, 1.30, .48), (.065, 1.30, .48), (0, 1.225, .42), (-.135, 1.31, .34), (.135, 1.31, .34)): caveira(fr(x, z, -.004), k, C.osso, S3, (x * 2.4, -1, 0))
        else: caveira(fr(0, 1.41, .004), .72 + .2 * t, C.osso, S3, det=2200)
    if n == 12:
        [chapa([(-.03, -.045), (.03, -.045), (.035, .02), (0, .05), (-.035, .02)], .006, C.friso, Matrix.Translation(fr(x, z, .004)), S3) for x, z in ((-.10, 1.40), (.10, 1.40), (0, 1.36), (-.055, 1.27), (.055, 1.27))]; caveira(fr(0, 1.45, .006), .5, C.osso, S3)
    if tem("bocas"):
        cy = fr(0, 1.315).y; bola((0, cy + .045, 1.315), .10, C.carne, S3, (1.1, .35, .6)); L_ = [V((math.cos(a) * .125, cy - .004 + .035 * abs(math.cos(a)) ** 2, 1.315 + math.sin(a) * .068)) for a in np.linspace(0, TAU, 33)]; tubo(L_, .017, C.pele, S3, 9, .15); dentes(L_[1:-1], [(-.2 * p.x / .12, -.25, -(p.z - 1.315) / .068) for p in L_[1:-1]], .050, C.osso, S3, .24); tentaculo((0, cy + .01, 1.29), (.1, -.6, -.8), .19, .024, C.carne, S3, 4)
    if tem("luas"): chapa([(math.sin(a) * .085, -math.cos(a) * .085) for a in np.linspace(rad(-150), rad(150), 25)] + [(math.sin(a) * .066, -math.cos(a) * .066 + .030) for a in np.linspace(rad(140), rad(-140), 25)], .016, C.brilho, Matrix.Translation(fr(0, 1.38, .012)), S3)
    if tem("vermes"):
        R = random.Random(5)
        for i in range(8):
            p = fr(R.uniform(-.14, .14), R.uniform(1.20, 1.46), .002); torno([(.013, 0), (.023, .004), (.020, .014), (.010, .010)], C.friso, S3, p, giro=V((p.x * 3, -1, 0)).to_track_quat("Z", "Y").to_matrix(), seg=10); i % 3 and tentaculo(p, (p.x * 3, -1, R.uniform(-1, .6)), .11, .013, C.carne, S3, i)
    if tem("respiros"): [torno([(.022, 0), (.030, .008), (.030, .030), (.020, .034), (.018, .012)], C.friso, S3, fr(x, z, 0), giro=V((x * 2, -1, -.2)).to_track_quat("Z", "Y").to_matrix(), seg=14) for x, z in ((-.105, 1.38), (.105, 1.38), (-.085, 1.27), (.085, 1.27))]
    if tem("olhos"): [olho(fr(x, z, -.004), r, S3, (x * 3, -1, 0), palp=C.pele) for x, z, r in (((0, 1.37, .046), (-.095, 1.42, .024), (.10, 1.41, .021), (-.075, 1.275, .020), (.07, 1.27, .026)) if n == 13 else ((-.10, 1.30, .026), (.10, 1.30, .026), (0, 1.27, .020)))]
    if tem("espinhos") or n > 10:
        for _, s in LADOS:
            for k in range(2 + (n > 8)): p = V((s * (.085 - .035 * k), .030 - .085 * math.sin(rad(20 + 32 * k)) , 1.592)); crava(p, (s * .8, -.35 * k, .9), .085 + .06 * t, .014, S3, C.osso if n > 12 else C.metal)
            crava(tronco(rad(-90 + s * 50), 1.235, .060), (s * .8, -.7, .1), .10 + .05 * t, .018, S3, C.metal)
    if tem("tentaculos"): [tentaculo(tronco(rad(-90 + s * (30 + 26 * k)), .97, .05), (s * (.4 + .3 * k), -.7 + .3 * k, -.9), .30 + .05 * k, .022, C.pele, P, k + n * s, C.brilho) for _, s in LADOS for k in range(3)]
    if tem("chamas"): [chama(tronco(rad(-90 + s * 62), 1.02, .06), .20, .036, C.fogo, P, (s * .35, -.2, 1), k + n) for k, (_, s) in enumerate(LADOS)]
    if n in (13, 19, 20): [tubo([fr(s * x, z, .006) for x, z in ((.02, 1.19), (.05, 1.25), (.035, 1.30), (.09, 1.35), (.08, 1.42), (.12, 1.46))], [.004, .007, .006, .008, .006, .003], C.brilho, S3, 6) for s in (-1, 1)]


# ------------------------------------------------------------------ espaldeiras
def espaldeiras():
    n, t = C.n, C.t; k = 1.0 + .42 * t; tipo = [0, 0, 1, 2, 0, 3, 4, 1, 0, 5, 6, 1, 4, 7, 3, 2, 2, 8, 4, 5, 8][n]
    for l, s in LADOS:
        cl, ua = "clavicle_" + l, "upperarm_" + l; o = V((s * .225, .062, 1.470)); ei = V((s * .50, -.05, .86)).normalized(); X = V((0, 1, 0)); Y = ei.cross(X).normalized() * -s; Y = Y if Y.z < 0 else -Y      # Y aponta para fora e para baixo
        def dom(r, h, u0=0., m=None, cor=None, dz=0., crista=0.):
            def F(u, v):
                a = TAU * u; q = v * math.pi / 2 * (1 - u0); e = 1 + crista * max(0, math.sin(a)) ** 6; return o + ei * dz + (X * math.cos(a) * 1.08 + Y * math.sin(a) * 1.12 * e) * r * math.cos(q) + ei * h * math.sin(q)
            return F, grade(F, 34, 9, m or C.metal, cl, .013, None, True, cor, .008)
        # lâminas que descem pelo braço
        for j in range(2 + (n > 5) + (n > 13)):
            a0, a1 = .262 + .040 * j, .262 + .040 * j + .060; r = (.092 - .006 * j) * (1 + .10 * t); membro((s * a0, .072, 1.456), (s * a1, .073, 1.456), r, r * .94 + .010, C.metal2 if j % 2 else C.metal, ua, 3, 24, (rad(-125), rad(125)), .010, C.friso if j == 1 + (n > 5) + (n > 13) else None)
        r, h = .122 * k, .088 * k; F, _ = dom(r, h, m=C.metal, cor=C.friso, crista=.18 if n > 4 else 0)
        em = lambda a, v: F(a / TAU, v)
        if tipo in (0,):
            if n: tubo([em(rad(90), v) for v in np.linspace(0, .95, 8)], [.012, .016, .018, .018, .016, .014, .012, .006], C.friso, cl)
        if n == 0: [tubo([em(rad(a), v) + ei * .006 for v in np.linspace(.0, .98, 8)] , .011, C.corda, cl, 7, .12) for a in (40, 140)]; rebites([em(TAU * i / 9, .12) for i in range(9)], .009, C.friso, cl)
        if n == 1: [crava(em(rad(a), v), em(rad(a), v) - o, .085, .012, cl, C.friso) for a, v in ((30, .3), (90, .3), (150, .3), (60, .62), (120, .62))]
        if tipo == 1:                                          # aba alta protegendo o pescoço
            def G(u, v): a = rad(200 + 140 * u); return em(a, .25) + ei * (.10 * k * v * (1 - .3 * abs(2 * u - 1))) - Y * -.0 + (em(a, .25) - o).normalized() * .02 * v
            grade(G, 16, 4, C.metal, cl, .011, borda=C.friso, rb=.007)
            if tem("gravura"): tubo([em(rad(a), .45) + ei * .004 for a in np.linspace(0, 360, 30)], .006, C.brilho, cl, 6); runa(em(rad(90), .40) + (em(rad(90), .4) - o).normalized() * .010, .070, C.brilho, cl, em(rad(90), .4) - o, 3 + n)
        if tipo == 2:                                          # leque de costelas
            for i in range(5):
                a = rad(20 + 35 * i); p = em(a, .10); d = (p - o).normalized(); tubo(bez([o + ei * h * .95, em(a, .7) + ei * .03, p + d * .03 + ei * .02, p + d * .03 + Y * .05]), [.008 + .011 * math.sin(math.pi * q / 15) for q in range(16)], C.osso, cl, 8, .12)
        if tipo == 3:                                          # espinhos de ferro em coroa
            for i in range(7): a = rad(-15 + 35 * i); p = em(a, .18); crava(p, (p - o).normalized() + ei * .35, (.12 + .05 * (i == 3)) * k, .020 * k, cl, C.metal)
            crava(o + ei * h * .9, ei + Y * .25, .16 * k, .026 * k, cl, C.friso)
        if tipo == 4:                                          # caveira de verdade sobre o ombro
            d = (Y * .75 + ei * .55 + V((0, -.55, 0))).normalized(); caveira(o + ei * h * .62 + Y * r * .28 + V((0, -.02, 0)), .92 * k, C.osso, cl, d, ei, 2600)
            if n > 6: [crava(em(rad(a), .15), (em(rad(a), .15) - o).normalized() + ei * .6, .13 * k, .020, cl, C.osso) for a in (190, 215, 325, 350)]
        if tipo == 5:                                          # lua ou foice deitada saindo do ombro
            cr = [(math.sin(a) * .17 * k, -math.cos(a) * .17 * k) for a in np.linspace(rad(-118), rad(118), 25)] + [(math.sin(a) * .13 * k, -math.cos(a) * .13 * k + .045) for a in np.linspace(rad(112), rad(-112), 25)]
            M_ = Matrix.Translation(o + ei * h * 1.35 + Y * .03) @ Matrix((Y, X, ei)).transposed().to_4x4(); chapa(cr, .020, C.brilho if n == 9 else C.friso, M_, cl); crava(em(rad(90), .2), Y + ei * .2, .14 * k, .024, cl)
        if tipo == 6:                                          # boca no ombro
            L_ = [em(rad(90), .45) + (X * math.cos(a) * .085 + (ei * .7 - Y * .7) * math.sin(a) * .048) * k + Y * .012 for a in np.linspace(0, TAU, 21)]; c_ = sum(L_[:-1], V()) / 20; bola(c_ - Y * .012, .06, C.carne, cl, (1, 1, .8)); tubo(L_, .015, C.pele, cl, 8, .15); dentes(L_[:-1], [(c_ - p).normalized() + Y * .9 for p in L_[:-1]], .055, C.osso, cl, .24)
        if tipo == 7:                                          # olho e tentáculos
            olho(em(rad(90), .42), .046, cl, Y + ei * .5 + V((0, -.4, 0)), palp=C.pele); [tentaculo(em(rad(a), .08), (em(rad(a), .08) - o).normalized() + ei * .3, .20, .020, C.pele, cl, i + s * 3, C.brilho) for i, a in enumerate((10, 50, 90, 130, 170))]
        if tipo == 8:                                          # cabeça de demônio com chifres
            caveira(o + ei * h * .55 + Y * r * .30 + V((0, -.02, 0)), 1.0 * k, C.osso, cl, (Y * .75 + ei * .5 + V((0, -.6, 0))).normalized(), ei, 2600)
            for q in (-1, 1): b = o + ei * h * 1.05 + X * q * .05; chifre(b, [X * q * .10 + ei * .04, X * q * .15 + ei * .15 + Y * .03, X * q * .06 + ei * .25 + Y * .06], .026 * k, C.osso, cl)
        if tem("asas_osso"):
            for i in range(5): b = o + V((s * .0, .06, .02)); ponta(b, b + V((s * (.10 + .085 * i), .12 + .02 * i, .42 - .080 * i)) * (.85 + .4 * t), .017, C.osso, cl, (s * .05, .04, .03), 10)
        if tem("espinhos") and tipo not in (3,): [crava(em(rad(a), .10), (em(rad(a), .10) - o).normalized() + ei * .25, .10 * k, .017 * k, cl, C.metal if n < 12 else C.osso) for a in (25, 65, 115, 155)]
        if tem("caveiras") and tipo not in (4, 8): caveira(em(rad(78), .42) + V((0, -.02, 0)), .52 * k, C.osso, cl, Y + ei * .45 + V((0, -.5, 0)), ei)
        if tem("chamas"): chama(o + ei * h * .8, .26 * k, .050 * k, C.fogo, cl, ei * .4 + V((0, .15, .9)), n + s, 6)
        if tem("respiros"): [torno([(.018, 0), (.026, .006), (.026, .034), (.016, .040)], C.friso, cl, em(rad(a), .5), giro=(em(rad(a), .5) - o + V((0, 0, .06))).to_track_quat("Z", "Y").to_matrix(), seg=12) for a in (60, 120)]
        if tem("vermes"): [tentaculo(em(rad(a), .4), (em(rad(a), .4) - o), .13, .014, C.carne, cl, a) for a in (45, 95, 140)]
        if tem("corrente", "correntes_brasa") : corrente([em(rad(150), .05), em(rad(110), -.0) + Y * .05, em(rad(70), .0) + Y * .05, em(rad(30), .05)], C.brilho if tem("correntes_brasa") else C.friso, cl, .034, .0065)


# ------------------------------------------------------------------ manoplas
def manoplas():
    n, t = C.n, C.t; D = {f"{d}_{i:02d}_{s}" for d in ("index", "middle", "ring", "pinky", "thumb") for i in (1, 2, 3) for s in "lr"}
    casca({"hand_l", "hand_r"} | D, .009, C.metal2 if n > 2 else C.couro, (), .3, esp=.006, alisa=0)
    b = C.arm.data.bones
    for l, s in LADOS:
        lo, ha = "lowerarm_" + l, "hand_" + l; f = lambda v, g: .016 * max(0, .25 - v) * 4 * .9 + .010 * max(0, math.cos(g)) * (1 - v)
        membro((s * .505, .078, 1.443), (s * .700, .062, 1.452), .070, .049, C.metal, lo, 8, 24, forma=f, borda=C.friso, rb=.007); membro((s * .54, .078, 1.446), (s * .69, .063, 1.452), .076, .056, C.metal2, lo, 4, 14, (rad(-70), rad(70)), borda=C.friso)
        # dorso da mão e nós dos dedos
        def F(u, v): x = .712 + .098 * v; y = .052 + (u - .5) * .100 * (1 - .10 * v); return V((s * x, y, 1.486 + .012 * math.sin(math.pi * u) - .006 * v))
        grade(F, 8, 6, C.metal, ha, .009, borda=C.friso if n > 3 else None, rb=.005)
        for d in ("index", "middle", "ring", "pinky"):
            p = b[f"{d}_01_{l}"].head_local; bola((p.x, p.y, p.z + .018), .013 + .003 * t, C.friso, f"{d}_01_{l}", seg=8)
            if n >= 4: q = b[f"{d}_03_{l}"]; e = V(q.tail_local); ponta(V(q.head_local) + V((0, 0, .010)), e + V((s * (.030 + .030 * t), 0, -.022)), .011, C.osso if n % 2 else C.metal, f"{d}_03_{l}", (0, 0, .010), 6)
        if n == 0: [tubo([(s * x, .076 + math.sin(a) * .066, 1.446 + math.cos(a) * .066) for a in np.linspace(0, TAU, 16)], .009, C.corda, lo, 6, .12) for x in (.56, .585, .64)]
        if n == 1: [crava((s * x, .07, 1.515), (s * -.3, 0, 1), .06, .010, lo, C.friso) for x in (.55, .60, .65)]
        if tem("gravura"): runa((s * .60, .070, 1.532), .070, C.brilho, lo, (0, 0, 1), n + 2, cima=(s, 0, 0))
        if tem("costelas"): [tubo([(s * x, .075 + math.sin(a) * .080, 1.446 + math.cos(a) * .078) for a in np.linspace(rad(-120), rad(120), 14)], [.004 + .009 * math.sin(math.pi * i / 13) for i in range(14)], C.osso, lo, 7, .1) for x in (.535, .58, .625, .67)]
        if tem("caveiras"): caveira((s * .585, .070, 1.530), .42 + .16 * t, C.osso, lo, (0, 0, 1), (s, 0, 0))
        if tem("espinhos", "chifres"): [crava((s * (.53 + .055 * k), .125, 1.462), (s * -.55, .85, .3), (.13 - .025 * k) * (.9 + .5 * t), .017, lo, C.osso if n > 9 else C.metal) for k in range(3)]
        if tem("chamas", "correntes_brasa"): chama((s * .53, .085, 1.51), .16, .030, C.fogo, lo, (s * -.7, .2, .8), n + s)
        if tem("olhos"): olho((s * .765, .050, 1.492), .020, ha, (0, 0, 1), palp=C.pele)
        if tem("vermes", "tentaculos"): [tentaculo((s * (.55 + .04 * k), .12, 1.47), (s * -.4, .7, .5 - .4 * k), .13, .014, C.carne if tem("vermes") else C.pele, lo, k + n) for k in range(3)]
        if tem("bocas"): L_ = [(s * (.60 + .055 * math.cos(a)), .070 + .030 * math.sin(a), 1.523) for a in np.linspace(0, TAU, 17)]; tubo(L_, .010, C.pele, lo, 7, .15); dentes(L_[:-1], [((s * .60 - p[0]) * 8, (.07 - p[1]) * 8, .9) for p in L_[:-1]], .035, C.osso, lo)
        if tem("luas"): chapa([(math.sin(a) * .09, -math.cos(a) * .09) for a in np.linspace(rad(-120), rad(120), 21)] + [(math.sin(a) * .068, -math.cos(a) * .068 + .025) for a in np.linspace(rad(112), rad(-112), 21)], .012, C.brilho, Matrix.Translation((s * .56, .115, 1.50)) @ Matrix.Rotation(rad(90 * s), 4, "Y"), lo)


# ------------------------------------------------------------------ grevas e escarpes
def grevas():
    n, t = C.n, C.t; casca({"thigh_l", "thigh_r", "calf_l", "calf_r", "pelvis"}, .008, C.cota if n > 1 else C.trapo, [((0, 0, 1.03), (0, 0, 1)), ((0, 0, .12), (0, 0, -1))], .4, esp=.004, alisa=1)
    for l, s in LADOS:
        th, ca = "thigh_" + l, "calf_" + l; x = s * .114; g = .008 * t
        membro((x + s * .004, .028, .86), (x, .040, .585), .104 + g, .084 + g, C.metal, th, 6, 24, (rad(-122), rad(122)), .012, C.friso, ref=(s * .45, -1, 0))
        membro((x, .055, .470), (x, .086, .115), .080 + g, .058 + g, C.metal, ca, 9, 24, (rad(-130), rad(130)), .012, C.friso, lambda v, a: .012 * math.exp(-(a / .22) ** 2) + .010 * math.sin(math.pi * min(1, v * 1.6)), ref=(s * .12, -1, 0))
        o = V((x, .040, .540)); d = V((s * .10, -1, .08)).normalized(); X = V((1, 0, 0)); Z = V((0, 0, 1))
        def F(u, v): a = TAU * u; q = v * math.pi / 2; pt = 1 + .35 * max(0, math.sin(a)) ** 4 + .30 * max(0, -math.sin(a)) ** 4; return o + (X * math.cos(a) * .088 + Z * math.sin(a) * .082 * pt) * math.cos(q) * (1 + g * 4) + d * (.055 + .066 * math.sin(q))
        grade(F, 26, 6, C.metal2 if n % 2 else C.metal, ca, .011, None, True, C.friso, .007)
        for k in (0, 1): membro((x, .046, .600 - .150 * k), (x, .050, .570 - .150 * k), .092 + g, .096 + g, C.metal2, ca if k else th, 1, 20, (rad(-100), rad(100)), .009, ref=(s * .1, -1, 0))
        p = o + d * .125
        if n == 0: [tubo([(x + math.cos(a) * r, y + math.sin(a) * r, z) for a in np.linspace(0, TAU, 18)], .010, C.corda, os, 6, .12) for z, r, y, os in ((.72, .103, .035, th), (.695, .102, .036, th), (.30, .080, .070, ca), (.275, .079, .071, ca))]
        if tem("caveiras", "costelas") : caveira(p - d * .012, .50 + .18 * t, C.osso, ca, d)
        elif n > 1: crava(p - d * .02, d + V((0, 0, .1)), .07 + .09 * t, .024, ca)
        if n == 1: [crava((x + s * .02, -.075, z), (0, -1, .2), .06, .010, th, C.friso) for z in (.80, .72, .64)]
        if tem("gravura", "luas"): tubo([(x + s * q, .055 - .094 - g + .03 * k_, z) for q, z, k_ in ((-.022, .43, 0), (.022, .38, 0), (-.018, .32, .2), (.018, .26, .3), (0, .20, .5))], .0065, C.brilho, ca, 6)
        if tem("espinhos", "chifres", "chifres_grandes"): [crava((x + s * (.088 - .012 * k), .055 + .010 * k, .43 - .085 * k), (s, .2, .55), (.095 - .015 * k) * (.9 + .5 * t), .017, ca, C.osso if n > 9 else C.metal) for k in range(3)]
        if tem("costelas"): [tubo([(x + math.sin(a) * .105, .036 - math.cos(a) * .105, z - .02 * math.cos(a)) for a in np.linspace(rad(-110), rad(110), 14)], [.004 + .009 * math.sin(math.pi * i / 13) for i in range(14)], C.osso, th, 7, .1) for z in (.82, .76, .70, .64)]
        if tem("corrente", "correntes_brasa"): corrente([(x + math.sin(a) * .112, .034 - math.cos(a) * .112, .74 - .05 * math.cos(a * .5)) for a in np.linspace(rad(-150), rad(150), 12)], C.brilho if tem("correntes_brasa") else C.friso, th, .036, .007)
        if tem("chamas"): chama((x + s * .09, .05, .56), .17, .030, C.fogo, ca, (s * .5, .3, .9), n + s)
        if tem("bocas"): L_ = [V((x + math.cos(a) * .055, -.082, .73 + math.sin(a) * .034)) for a in np.linspace(0, TAU, 17)]; tubo(L_, .011, C.pele, th, 7, .15); dentes(L_[:-1], [((x - q.x) * 8, -.5, (.73 - q.z) * 14) for q in L_[:-1]], .038, C.osso, th)
        if tem("vermes", "tentaculos"): [tentaculo((x + s * .085, .06, .40 - .08 * k), (s, .1, .3 - .3 * k), .12, .013, C.carne if tem("vermes") else C.pele, ca, k + n) for k in range(3)]
        if tem("olhos"): olho((x, -.082, .74), .026, th, palp=C.pele)
        if tem("respiros"): torno([(.018, 0), (.026, .006), (.026, .030), (.016, .034)], C.friso, ca, (x + s * .075, .05, .38), giro=V((s, -.2, .1)).to_track_quat("Z", "Y").to_matrix(), seg=12)


def escarpes():
    n, t = C.n, C.t
    for l, s in LADOS:
        ca, fo, ba = "calf_" + l, "foot_" + l, "ball_" + l; x = s * .114
        casca({fo, ba, ca}, .014, C.metal2, [((0, 0, .135), (0, 0, 1))], .3, esp=.007, alisa=2); bico = .055 + .11 * t * (n > 3)
        def F(u, v, y0=0., y1=0., w0=0., w1=0., h0=0., h1=0.): a = math.pi * u; y = y0 + (y1 - y0) * v; w = w0 + (w1 - w0) * v; h = h0 + (h1 - h0) * v; return V((x + s * .008 + math.cos(a) * w, y, .004 + math.sin(a) ** .8 * h))
        L_ = [(.045, -.020, .062, .064, .135, .108), (-.005, -.065, .064, .064, .112, .084), (-.050, -.110, .064, .061, .088, .070)]
        for i, (y0, y1, w0, w1, h0, h1) in enumerate(L_): grade(lambda u, v, q=(y0, y1, w0, w1, h0, h1): F(u, v, *q), 14, 2, C.metal if i % 2 == 0 else C.metal2, fo if i < 2 else ba, .010, borda=C.friso if i == 2 or n > 6 else None, rb=.005)
        def G(u, v): a = math.pi * u; w = .063 * (1 - v ** 1.6) + .004; return V((x + s * .008 * (1 - v) + math.cos(a) * w, -.095 - (.085 + bico) * v, .004 + math.sin(a) ** .8 * (.074 * (1 - v ** 1.5) + .012) + (.05 * v ** 3 * (n > 8))))
        grade(G, 14, 8, C.metal, ba, .010); membro((x, .092, .215), (x, .090, .105), .070, .064, C.metal, ca, 3, 22, borda=C.friso, ref=(0, -1, 0))
        if n == 0: tubo([(x + math.cos(a) * .070, .085 + math.sin(a) * .072, .15) for a in np.linspace(0, TAU, 18)], .010, C.corda, ca, 6, .12)
        if n >= 5: crava((x, .155, .10), (0, 1, .25), .06 + .07 * t, .015, fo, C.osso if n > 9 else C.metal)
        if tem("caveiras", "coroa_grande"): caveira((x + s * .006, -.055, .098), .36 + .12 * t, C.osso, fo, (0, -.8, .6), (0, .6, .8))
        if tem("gravura"): tubo([(x + s * q, y, z) for q, y, z in ((-.02, .0, .122), (.02, -.03, .103), (-.015, -.075, .083), (.0, -.11, .073))], .006, C.brilho, fo, 6)
        if tem("chamas"): [chama((x + s * .05, .07 - .06 * k, .10), .13, .024, C.fogo, fo, (s * .3, .5, .9), n + k) for k in range(2)]
        if n > 11: [ponta((x + s * .008 + q * .035, -.14, .045), (x + s * .008 + q * .055, -.235 - .03 * t, .010), .014, C.osso, ba, (0, 0, .025), 6) for q in (-1, 0, 1)]


# ------------------------------------------------------------------ mortalha
def mortalha():
    n, t = C.n, C.t; cor = mis(vezes(C.cor, .7), (.050, .012, .020) if n in (5, 9, 14, 17, 19) else (.030, .026, .040), .55); cor = tuple(max(.016, x) for x in cor); m = pano("mort", cor, vezes(cor, .35)); larg = .40 + .10 * t; z1 = .34 - .20 * t
    F, pes = manto(m, larg, 1.505, z1, .34, .022, n, C.friso if n in (2, 7, 11, 18) else None, .075 + .012 * t, .85 + .25 * t, .30 if n > 0 else .22, pontas=(0, 3, 0, 4, 0, 5, 3, 0, 4, 3, 5, 0, 4, 6, 3, 5, 4, 5, 3, 6, 5)[n])
    S3 = "spine_03"; torno([(.128, 1.488), (.150, 1.462), (.136, 1.505), (.112, 1.528)], m, S3, (0, .045, 0), (1.12, .98), seg=36, onda=lambda a, i: 1 + .05 * math.sin(a * 11 + i))
    g = .012 * t; [((bola if n < 3 else (lambda p, r, m_, o: caveira(p, r * 11, C.osso, o)))((s * .115, -.105 - g, 1.482), .026, C.friso, S3)) for _, s in LADOS]; corrente([(-.115, -.118 - g, 1.478), (-.05, -.165 - g, 1.448), (.05, -.165 - g, 1.448), (.115, -.118 - g, 1.478)], C.corda if n == 0 else C.friso, S3, .032, .0065) if n else tubo([(-.115, -.125, 1.478), (-.04, -.168, 1.455), (.04, -.168, 1.455), (.115, -.125, 1.478)], .010, C.corda, S3, 7, .12)
    def nas(o): return pesa(o, pes)
    tras = lambda u, v, d=.012: F(u, v) + V((0, d, 0))
    if n >= 2 and n not in (3, 8, 10):                        # desenho nas costas
        m2 = C.brilho; L0 = len(C.lista)
        if tem("luas"): tubo([tras(.5 + .24 * math.sin(a), .42 - .16 * math.cos(a)) for a in np.linspace(rad(-150), rad(150), 30)], [.003 + .013 * math.sin(math.pi * i / 29) for i in range(30)], m2)
        elif n in (11, 18, 20): [tubo([tras(.5 + x, v) for x, v in zip(np.linspace(x0, x1, 8), np.linspace(v0, v1, 8))], .008, C.friso) for x0, v0, x1, v1 in ((-.16, .30, -.20, .20), (-.20, .20, -.07, .27), (-.07, .27, 0, .16), (0, .16, .07, .27), (.07, .27, .20, .20), (.20, .20, .16, .30), (.16, .30, -.16, .30))]
        else: [tubo([tras(.5 + s * x, v) for x, v in ((.02, .22), (.10, .26), (.16, .36), (.08, .42), (.13, .52), (.03, .62))], [.003, .008, .009, .007, .008, .002], m2) for s in (-1, 1)]; tubo([tras(.5, v) for v in np.linspace(.18, .72, 8)], [.002, .007, .009, .009, .008, .007, .005, .002], m2)
        for o in C.lista[L0:]: nas(o)
    if tem("caveiras", "coroa_grande") : L0 = len(C.lista); [caveira(tras(u, v, .012), .50 + .18 * t, C.osso, None, (0, 1, .1)) for u, v in ((.5, .12),)]; [prende(o, S3) for o in C.lista[L0:]]
    if tem("asas_osso", "costelas"):                          # espinha exposta nas costas
        for i in range(6): z = 1.42 - .055 * i; p = V((0, _em_y(z) + .098, z)); bola(p, .024, C.osso, S3 if i < 3 else "spine_02", (1.2, .8, .8), .2, seg=10); ponta(p, p + V((0, .055, .03)), .013, C.osso, S3 if i < 3 else "spine_02", n=5)
    if tem("chamas"): L0 = len(C.lista); [chama(tras(u, .97, 0), .17, .030, C.fogo, None, (0, .2, 1), i, 3) for i, u in enumerate((.08, .24, .42, .60, .78, .93))]; [nas(o) for o in C.lista[L0:]]
    if tem("olhos"): L0 = len(C.lista); [olho(tras(u, v, .004), r, None, (0, 1, .1), palp=C.pele) for u, v, r in ((.34, .5, .030), (.64, .42, .036), (.5, .68, .026))]; [nas(o) for o in C.lista[L0:]]


def _em_y(z): return B._em(TOR, z)[2]


PECAS = {"cabeca": elmo, "peito": couraca, "ombros": espaldeiras, "maos": manoplas, "pernas": grevas, "pes": escarpes, "capa": mortalha}
