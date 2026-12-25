# Móveis e utensílios de cada ofício (executado por moveis.py, que traz os traços e as cores).
T_ = m(1)      # um tile em metros


def palha(ob, x0, y0, x1, y1, z=0., n=90, cor=(.52, .36, .12)):
    for i in range(n):
        x, y, a, l = R.uniform(x0, x1), R.uniform(y0, y1), R.uniform(0, math.tau), R.uniform(.07, .2); ob.palha.tubo([(x, y, z + R.uniform(.004, .05)), (x + math.cos(a) * l, y + math.sin(a) * l, z + R.uniform(.004, .06))], .007, tom(cor, .3), 4)
def peixe(ob, p, ax, l=.3, cor=(.34, .42, .48)):
    p, ax = V(p), V(ax).normalized(); s = V((-ax.y, ax.x, 0)); k = [(-.5, .03), (-.35, .10), (-.1, .15), (.15, .12), (.33, .05), (.40, .03)]; ob.liso.tubo([p + ax * l * a for a, _ in k], [l * b for _, b in k], tom(cor, .15), 9); ob.liso.prisma([p + ax * l * .38, p + ax * l * .55 + s * l * .13, p + ax * l * .50, p + ax * l * .55 - s * l * .13], (0, 0, .012), tuple(c * .8 for c in cor)); ob.liso.bola(p - ax * l * .40 + V((0, 0, l * .06)) + s * l * .04, l * .022, (.02, .02, .02), n=5)
def corda(ob, pts, r=.012, cor=(.42, .32, .18)): ob.palha.tubo(pts, r, cor, 6)
def prateleirinha(ob, x0, x1, y, z, p=.2): ob.mad.caixa(x0, y, z - .03, x1 - x0, p, .03, tom(MAD), .008)
def balde(ob, x, y, z, r=.13, h=.24, cheio=None):
    ob.mad.tubo([(x, y, z), (x, y, z + h), (x, y, z + h - .02)], [r * .82, r, r * .86], tom(CLA), 16); [ob.ferro.tubo([(x, y, z + h * t), (x, y, z + h * t + .02)], r * (.84 + .16 * t) * 1.03, FE, 16) for t in (.15, .75)]
    if cheio: ob.agua.tubo([(x, y, z + h * .82), (x, y, z + h * .83)], r * .9, cheio, 16)
    ob.ferro.tubo([(x + math.cos(a) * r, y, z + h + math.sin(a) * r * .9) for a in np.linspace(0, math.pi, 9)], .008, FE, 5)


# ------------------------------------------------------------------ estábulo
def divisoria(ob, x0, y0, x1, y1, h=1.25, vao=False):
    a, b = V((x0, y0, 0)), V((x1, y1, 0)); u = (b - a).normalized(); L = (b - a).length; s = V((-u.y, u.x, 0)) * .04; n = max(1, round(L / 1.3))
    for i in range(n + 1): p = a + u * L * i / n; ob.mad.bloco(p - u * .06 - s * 1.5, u * .12, s * 3, Z * (h + .15), tom(ESC), .015); ob.ferro.bola(p + Z * (h + .18), .05, FE, n=8)
    for k in range(4 if not vao else 3): z = .10 + k * (.21 if not vao else .4); ob.mad.bloco(a - s + Z * z, u * L, s * 2, Z * (.195 if not vao else .13), tom(MAD, .16), .01)
    if not vao:
        ob.mad.bloco(a - s * 1.3 + Z * (h - .04), u * L, s * 2.6, Z * .07, tom(ESC), .012)
        for i in range(int(L / .14)): p = a + u * (.1 + i * .14); ob.ferro.tubo([p + Z * .92, p + Z * (h - .02)], .012, FE, 6)
@peca("mov_baia_x", 2., .12, 1.4)
def _(ob, w, d): divisoria(ob, .06, d / 2, w - .06, d / 2)
@peca("mov_baia_y", .12, 2.4, 1.4)
def _(ob, w, d): divisoria(ob, w / 2, .06, w / 2, d - .06)
@peca("mov_porteira", 2., .12, 1.35)
def _(ob, w, d):
    for x in (.06, w - .18): ob.mad.caixa(x, d / 2 - .06, 0, .12, .12, 1.32, tom(ESC), .015)
    for z in (.18, .55, .92): ob.mad.caixa(.2, d / 2 - .03, z, w - .4, .06, .13, tom(MAD), .012)
    for x in (.24, w - .36): ob.mad.caixa(x, d / 2 - .04, .12, .11, .09, 1.02, tom(CLA), .012)
    ob.mad.viga((.3, d / 2 + .04, .2), (w - .3, d / 2 + .04, 1.0), .10, .04, tom(CLA), Z); ob.ferro.caixa(w - .34, d / 2 + .04, .66, .18, .03, .05, FE)
@peca("mov_cocho", 1.3, .45, .8)
def _(ob, w, d):
    for x in (.08, w - .16): ob.mad.caixa(x, .05, 0, .08, d - .1, .32, tom(ESC))
    ob.mad.prisma([(0, .04, .32), (0, d - .04, .32), (0, d, .62), (0, d - .06, .62), (0, d - .10, .40), (0, .10, .40), (0, .06, .62), (0, 0, .62)], (w, 0, 0), tom(MAD, .1)); [ob.mad.caixa(x, .03, .32, .05, d - .06, .29, tom(ESC)) for x in (0, w - .05)]; palha(ob, .15, .12, w - .15, d - .12, .50, 170); ob.palha.bola((w / 2, d / 2, .48), .3, (.50, .35, .12), (w * 1.45, .8, .42), 14, .2)
@peca("mov_bebedouro", 1.1, .5, .7)
def _(ob, w, d):
    for y in (0, d - .10): ob.pedra.caixa(0, y, 0, w, .10, .52, tom(PED), .03)
    for x in (0, w - .10): ob.pedra.caixa(x, .1, 0, .10, d - .2, .52, tom(PED), .03)
    ob.agua.caixa(.1, .1, .0, w - .2, d - .2, .42, (.10, .20, .22), .002)
@peca("mov_feno", 1.2, .8, 1.1)
def _(ob, w, d):
    for x, y, z in ((.0, .05, 0), (.0, .62, 0), (.82, .3, 0), (.18, .32, .42)):
        ob.palha.caixa(x, y, z, .95 if x == 0 or z else .6, .52, .40, tom((.55, .38, .13), .1), .05); [ob.palha.caixa(x - .008 + t, y - .008, z - .004, .02, .536, .412, (.30, .20, .08), .003) for t in (.2, .7 if x == 0 or z else .4)]; palha(ob, x, y, x + .9, y + .5, z + .38, 40)
    palha(ob, .0, .0, w, d, 0, 60)
@peca("mov_palha_chao", 1.9, 1.9, .15)
def _(ob, w, d):
    for i in range(1500): r, a = math.sqrt(R.random()), R.uniform(0, math.tau); palha(ob, w / 2 + math.cos(a) * r * w * .46, d / 2 + math.sin(a) * r * d * .46, w / 2 + math.cos(a) * r * w * .46, d / 2 + math.sin(a) * r * d * .46, 0, 1)
@peca("mov_selas", 1.5, .4, 1.6)
def _(ob, w, d):
    ob.mad.caixa(0, 0, .0, w, .06, 1.5, tom(MAD, .1), .01); [ob.mad.caixa(x, .0, 0, .08, .10, 1.55, tom(ESC)) for x in (0, w - .08)]
    for x, z, c in ((.42, .85, (.20, .09, .04)), (1.12 * w / 1.6, .85, (.12, .05, .03)), (.42, .30, (.26, .13, .05)), (1.12 * w / 1.6, .30, (.15, .07, .035))):
        ob.mad.caixa(x - .05, .05, z, .10, .42, .07, tom(ESC)); n = 12; ob.pano.grade(lambda u, v: (x + math.sin((u - .5) * 3.6) * .22, .10 + .40 * v, z + .10 + math.cos((u - .5) * 3.6) * .17 + .07 * (2 * v - 1) ** 2), 16, 8, tuple(q * 1.5 for q in c)); ob.liso.grade(lambda u, v: (x + math.sin((u - .5) * 2.6) * .19, .14 + .32 * v, z + .13 + math.cos((u - .5) * 2.6) * .17 + .10 * (2 * v - 1) ** 2), 14, 8, c); ob.ouro.bola((x, .12, z + .42), .025, LATAO, n=6); [corda(ob, [(x + s * .21, .28, z + .1), (x + s * .23, .28, z - .14)], .01, c) for s in (-1, 1)]; [ob.ferro.tubo([(x + s * .23 + math.cos(a) * .04, .28, z - .18 + math.sin(a) * .045) for a in np.linspace(0, math.tau, 9)], .007, FE, 5) for s in (-1, 1)]
@peca("mov_arreios", 1.2, .15, 1.8)
def _(ob, w, d):
    ob.mad.caixa(0, 0, 1.30, w, .05, .14, tom(ESC))
    for i, x in enumerate(np.linspace(.12, w - .12, 6)):
        ob.ferro.tubo([(x, .05, 1.36), (x, .13, 1.36), (x, .13, 1.40)], .01, FE, 6)
        if i % 3 == 0: ob.ferro.tubo([(x + math.cos(a) * .09, .12, 1.22 + math.sin(a) * .12) for a in np.linspace(-.9, math.pi + .9, 13)], .017, (.20, .20, .22), 6)
        elif i % 3 == 1: [corda(ob, [(x + math.cos(a) * r, .11, 1.12 + math.sin(a) * r * 1.9) for a in np.linspace(0, math.tau, 17)], .014, tom((.42, .32, .18))) for r in (.10, .085)]
        else: [corda(ob, [(x + s * (.02 + .07 * math.sin(t * 3.1)), .11, 1.35 - t * .55) for t in np.linspace(0, 1, 9)], .012, (.16, .07, .03)) for s in (-1, 1)]
@peca("mov_ferramentas_campo", .9, .25, 1.8)
def _(ob, w, d):
    ob.mad.caixa(0, 0, .95, w, .05, .10, tom(ESC))
    for x, t in ((.14, "g"), (.45, "p"), (.76, "v")):
        cabo(ob, (x, .16, .03 if t != "p" else .30), (x, .07, 1.65), .018)
        if t == "g": [ob.ferro.tubo([(x + k * .05, .07, 1.62), (x + k * .06, .07, 1.72), (x + k * .05, .09, 1.90)], .009, FE, 6) for k in (-1, 0, 1)]; ob.ferro.caixa(x - .06, .055, 1.60, .12, .03, .03, FE)
        elif t == "p": ob.ferro.prisma([(x - .11, .18, .30), (x + .11, .18, .30), (x + .12, .2, .08), (x, .2, .0), (x - .12, .2, .08)], (0, .015, 0), (.22, .22, .24))
        else: [ob.palha.tubo([(x + k * .012, .15, .32), (x + k * .034, .18 + R.uniform(-.03, .03), .0)], .008, tom((.46, .32, .12), .2), 4) for k in range(-5, 6)]
@peca("mov_balde", .3, .3, .5)
def _(ob, w, d): balde(ob, w / 2, d / 2, 0, .18, .32, (.10, .20, .24))


# ------------------------------------------------------------------ moinho e celeiro
@peca("mov_mo", 1.5, 1.5, 1.7)
def _(ob, w, d):
    c = w / 2; ob.pedra.tubo([(c, c, 0), (c, c, .42)], [c - .12, c - .16], PED, 30); ob.palha.tubo([(c, c, .42), (c, c, .45)], c - .3, (.62, .48, .26), 30)
    for i in range(18): a = i * math.tau / 18; ob.pedra.bola((c + math.cos(a) * (c - .13), c + math.sin(a) * (c - .13), .36), .17, tom(PED), (1, 1, .9), 8, .1)
    ax = V((.75, -.66, 0)).normalized(); k = V((c, c, .95)) + ax * .42; ob.pedra.tubo([k - ax * .13, k - ax * .11, k + ax * .11, k + ax * .13], [.44, .5, .5, .44], (.30, .29, .27), 34); ob.mad.tubo([k + ax * .14, k + ax * .17], .10, ESC, 12); ob.mad.tubo([(c, c, .42), (c, c, 1.6)], .10, tom(ESC), 12); ob.mad.viga(V((c, c, .95)) - ax * .75, k + ax * .5, .10, .10, tom(MAD), Z); ob.ferro.tubo([(c, c, 1.45), (c, c, 1.52)], .115, FE, 12)
    for i in range(140): a, r = R.uniform(0, math.tau), R.uniform(.15, c - .3); ob.palha.bola((c + math.cos(a) * r, c + math.sin(a) * r, .46), .013, tom((.62, .42, .14), .2), n=4)
@peca("mov_moega", 1.0, .8, 1.9)
def _(ob, w, d):
    pes(ob, .05, .05, w - .05, d - .05, 1.1, .09); ob.mad.caixa(.05, .05, .5, w - .1, d - .1, .10, tom(MAD)); q = lambda e, z: [V((e, e, z)), V((w - e, e, z)), V((w - e, d - e, z)), V((e, d - e, z))]; A_, B_ = q(.32, 1.02), q(.0, 1.72)
    for i in range(4): j = (i + 1) % 4; ob.mad.quad(A_[i], A_[j], B_[j], B_[i], tom(MAD, .1)); ob.mad.quad(A_[j], A_[i], B_[i] * 1. + V((0, 0, .0)), B_[j], tom(CLA, .1))
    for a, b in zip(B_, B_[1:] + B_[:1]): ob.mad.viga(a, b, .06, .06, tom(ESC), Z)
    ob.palha.bola((w / 2, d / 2, 1.52), .40, (.60, .42, .15), (1.0, .8, .45), 14, .1); ob.mad.caixa(w / 2 - .12, d / 2 - .1, .78, .24, .5, .10, tom(CLA)); saco(ob, w / 2, d - .02, 0, .17, (.62, .56, .46))
@peca("mov_graos", 1.6, .8, 1.0)
def _(ob, w, d):
    for i, c in enumerate(((.60, .42, .13), (.66, .52, .22), (.42, .24, .09))):
        x = i * w / 3; ob.mad.caixa(x, 0, 0, w / 3 - .02, d, .06, tom(ESC)); [ob.mad.caixa(x, y, 0, w / 3 - .02, .05, .58 if y == 0 else .44, tom(MAD)) for y in (0, d - .05)]; [ob.mad.caixa(xx, 0, 0, .05, d, .50, tom(MAD)) for xx in (x, x + w / 3 - .07)]; ob.palha.bola((x + w / 6, d / 2, .36), .24, c, (1.0, 1.35, .75), 14, .08)
        for k in range(60): ob.palha.bola((x + w / 6 + R.gauss(0, .11), d / 2 + R.gauss(0, .17), .50 + R.uniform(-.03, .03)), .015, tom(c, .25), n=4)
@peca("mov_peneiras", 1.1, .5, 1.2)
def _(ob, w, d):
    pes(ob, .03, .03, w - .03, d - .03, .7); tampo(ob, 0, 0, w, d, .76); [(ob.mad.tubo([(x, .22, z), (x, .22, z + .09)], .21, tom(CLA), 24, False), ob.palha.tubo([(x, .22, z + .02), (x, .22, z + .03)], .20, c, 24)) for x, z, c in ((.28, .76, (.70, .64, .50)), (.30, .86, (.52, .42, .24)))]; ob.palha.bola((.78, .24, .78), .18, (.76, .70, .58), (1.1, .8, .55), 12, .05); cabo(ob, (.92, .36, .80), (1.06, .44, .84), .014); saco(ob, .75, .42, 0, .15, (.60, .54, .44))


# ------------------------------------------------------------------ biblioteca e escola
@peca("mov_carteira", .8, .75, .9)
def _(ob, w, d):
    ob.mad.caixa(.05, .0, .62, w - .1, .06, .06, tom(ESC)); [ob.mad.caixa(x, .03, 0, .06, .40, .64, tom(ESC)) for x in (.05, w - .11)]; ob.mad.prisma([(0, 0, .74), (0, .42, .66), (0, .42, .62), (0, 0, .68)], (w, 0, 0), tom(MAD)); livro(ob, w * .3, .12, .70, .24, .18, .03); ob.pano.bloco((w * .62, .1, .725), V((.17, 0, 0)), V((0, .22, -.042)), Z * .004, (.70, .63, .48), .001); [ob.mad.caixa(x, d - .28, 0, .05, .26, .40, tom(ESC)) for x in (.10, w - .15)]; tampo(ob, .04, d - .30, w - .04, d, .44, .04, MAD, 2)
@peca("mov_lousa", 1.7, .4, 2.0)
def _(ob, w, d):
    for x in (.08, w - .14): ob.mad.viga((x, .12, 0), (x, .12, 1.9), .07, .07, tom(ESC)); ob.mad.viga((x, d - .02, 0), (x, .10, 1.1), .06, .06, tom(ESC))
    ob.liso.caixa(.06, .13, .72, w - .12, .03, 1.05, (.025, .055, .045), .004); [ob.mad.caixa(.02, .12, z, w - .04, .08, .07, tom(MAD)) for z in (.68, 1.76)]; [ob.mad.caixa(x, .12, .68, .07, .08, 1.14, tom(MAD)) for x in (.02, w - .09)]
    for i in range(6): x0 = .22; z = 1.60 - i * .11; [ob.liso.caixa(x0 + k * .11, .162, z, .08 * R.uniform(.6, 1), .003, .014, (.75, .74, .68), .001) for k in range(R.randint(4, 8))]
    ob.liso.tubo([(w - .42 + math.cos(a) * .17, .165, 1.2 + math.sin(a) * .17) for a in np.linspace(0, math.tau, 25)], .006, (.75, .74, .68), 5); ob.mad.caixa(.3, .16, .74, .6, .06, .02, tom(CLA)); [ob.liso.caixa(.4 + i * .1, .18, .76, .07, .015, .015, c, .003) for i, c in enumerate(((.8, .8, .75), (.7, .2, .15), (.2, .35, .7)))]
@peca("mov_globo", .6, .6, 1.35)
def _(ob, w, d):
    c = w / 2; [ob.mad.tubo([(c, c, .32), (c + math.cos(a) * .28, c + math.sin(a) * .28, 0)], .028, tom(ESC), 8) for a in (.5, 2.6, 4.7)]; ob.mad.tubo([(c, c, .28), (c, c, .55)], .035, tom(ESC), 10); ob.liso.bola((c, c, .92), .30, (.07, .15, .24), n=22)
    for i in range(16): v = V((R.gauss(0, 1), abs(R.gauss(0, 1)), R.gauss(0, 1))).normalized(); ob.liso.bola(V((c, c, .92)) + v * .255, R.uniform(.05, .10), tom((.34, .28, .12), .2), (1, 1, 1), 8)
    ob.ouro.tubo([(c + math.cos(a) * .35, c, .92 + math.sin(a) * .35) for a in np.linspace(-1.9, 1.6, 22)], .014, OURO, 6); ob.mad.tubo([(c + math.cos(a) * .38, c + math.sin(a) * .38, .90) for a in np.linspace(0, math.tau, 33)], .022, tom(MAD), 6)
@peca("mov_mesa_livros", 1.3, .7, 1.1)
def _(ob, w, d):
    pes(ob, .05, .05, w - .05, d - .05, .7); tampo(ob, 0, 0, w, d, .76); z = .76
    for i in range(7): e = R.uniform(.035, .06); livro(ob, .12 + R.uniform(-.02, .02), .12 + R.uniform(-.02, .02), z, .26, .19, e, giro=R.uniform(-.2, .2)); z += e
    z = .76
    for i in range(4): e = R.uniform(.035, .06); livro(ob, 1.35 + R.uniform(-.02, .02), .12, z, .24, .18, e, giro=R.uniform(-.2, .2)); z += e
    [ob.pano.bloco((.62 + s * .19, .34, .775), V((.19 * (1 if s else 1), 0, .0)), V((0, .26, 0)), Z * .012, (.72, .65, .50), .003) for s in (0, 1)]; [ob.liso.caixa(.65 + s * .19, .38 + k * .03, .789, .13, .006, .002, (.12, .09, .07), .0005) for s in (0, 1) for k in range(7)]; vela(ob, 1.12, .3, .76, .18); frasco(ob, 1.12, .75, .76, .09, (.03, .03, .06)); ob.palha.tubo([(1.12, .75, .85), (1.2, .72, 1.05)], [.004, .018], (.75, .72, .66), 5)
@peca("mov_mapa", 1.4, .12, 2.0)
def _(ob, w, d):
    ob.mad.caixa(.0, .0, .85, w, .05, 1.05, tom(MAD, .05)); [ob.mad.caixa(-.02, 0, z, w + .04, .09, .08, tom(ESC)) for z in (.80, 1.88)]; ob.pano.caixa(.08, .05, .92, w - .16, .012, .92, (.62, .52, .33), .003)
    for i in range(22): ob.liso.bola((w / 2 + R.gauss(0, .30), .064, 1.38 + R.gauss(0, .16)), R.uniform(.05, .13), tom(R.choice([(.20, .28, .10), (.32, .24, .10), (.24, .30, .12)])), (1.2, .05, .8), 9)
    [ob.liso.bola((x, .075, z), .018, VERM, n=6) for x, z in ((.5, 1.3), (.8, 1.5), (1.2, 1.2), (1.5, 1.45))]; corda(ob, [(.5, .078, 1.3), (.8, .078, 1.5), (1.2, .078, 1.2), (1.5, .078, 1.45)], .004, VERM)


# ------------------------------------------------------------------ correio
@peca("mov_escaninhos", 1.6, .35, 2.0)
def _(ob, w, d):
    ob.mad.caixa(0, 0, 0, w, .03, 1.95, tom(ESC, .05)); nx, nz = 9, 7; q = (w - .05) / nx; ob.mad.caixa(0, 0, 0, w, d, .42, tom(MAD), .012); [gaveta(ob, .05 + k * (w - .06) / 3, d - .01, .08, (w - .06) / 3 - .05, .26) for k in range(3)]
    for i in range(nx + 1): ob.mad.caixa(i * q, 0, .42, .03, d - .05, 1.5, tom(MAD), .005)
    for k in range(nz + 1): ob.mad.caixa(0, 0, .42 + k * .21, w, d - .05, .025, tom(MAD), .005)
    for i in range(nx):
        for k in range(nz):
            for j in range(R.choice([0, 1, 2, 3, 4])): ob.pano.bloco((i * q + .05 + j * .02, .06, .45 + k * .21), V((.012, 0, 0)), V((0, d - .13, 0)), V((.02, 0, R.uniform(.10, .15))), tom(R.choice([(.70, .62, .46), (.62, .55, .42), (.55, .30, .20)]), .1), .001)
@peca("mov_pacotes", 1.0, .7, 1.1)
def _(ob, w, d):
    for x, y, z, l, p, h in ((0, 0, 0, .6, .5, .42), (.66, .05, 0, .5, .45, .32), (.1, .06, .42, .42, .36, .28), (.72, .10, .32, .36, .3, .24), (.15, .60, 0, .45, .34, .22), (.75, .60, 0, .4, .32, .3)): ob.pano.caixa(x, y, z, l, p, h, tom((.42, .28, .15), .12), .015); corda(ob, [(x + l / 2, y - .005, z), (x + l / 2, y - .005, z + h + .006), (x + l / 2, y + p + .005, z + h + .006), (x + l / 2, y + p + .005, z)], .008); corda(ob, [(x - .005, y + p / 2, z), (x - .005, y + p / 2, z + h + .006), (x + l + .005, y + p / 2, z + h + .006), (x + l + .005, y + p / 2, z)], .008); ob.ouro.bola((x + l * .75, y + p * .75, z + h), .025, VERM, (1, 1, .3), 8)
@peca("mov_poleiro", .7, .5, 1.75)
def _(ob, w, d):
    c = w / 2; ob.mad.tubo([(c, d / 2, 0), (c, d / 2, 1.15)], .035, tom(ESC), 9); [ob.mad.viga((c - .3 * a, d / 2 - .3 * b, .03), (c + .3 * a, d / 2 + .3 * b, .03), .07, .06, tom(ESC)) for a, b in ((1, 0), (0, 1))]; ob.mad.tubo([(.08, d / 2, 1.15), (w - .08, d / 2, 1.15)], .028, tom(MAD), 9)
    for x, cor in ((.28, (.035, .035, .045)), (w - .28, (.34, .30, .26))): ob.palha.bola((x, d / 2, 1.31), .10, cor, (.85, 1.0, 1.35), 11); ob.palha.bola((x, d / 2 + .04, 1.48), .065, cor, n=10); ob.ouro.tubo([(x, d / 2 + .09, 1.48), (x, d / 2 + .15, 1.46)], [.02, .003], (.45, .32, .10), 6); ob.palha.prisma([(x - .035, d / 2 - .05, 1.2), (x + .035, d / 2 - .05, 1.2), (x + .05, d / 2 - .14, .98), (x - .05, d / 2 - .14, .98)], (0, -.015, 0), cor); [ob.brilho.bola((x + s * .03, d / 2 + .085, 1.50), .008, (.35, .2, .05), n=5) for s in (-1, 1)]


# ------------------------------------------------------------------ botica e poções
@peca("mov_caldeirao", .9, .9, 1.3)
def _(ob, w, d):
    c = w / 2; [ob.pedra.bola((c + math.cos(a) * .42, c + math.sin(a) * .42, .07), .12, tom(PED), (1, 1, .8), 8, .12) for a in np.linspace(0, math.tau, 12)[:-1]]; fogo(ob, c, c, .03, .34, 22); pf = [(.18, .12), (.22, .30), (.34, .43), (.55, .48), (.72, .42), (.80, .36), (.84, .42), (.86, .42), (.80, .33)]; ob.ferro.tubo([(c, c, z + .12) for z, _ in pf], [r for _, r in pf], (.045, .045, .05), 30, False); ob.brilho.tubo([(c, c, .88), (c, c, .885)], .345, (.06, .42, .12), 26); ob.lampada((c, c, 1.1), (.25, 1, .35), 9, .1)
    for i in range(16): a, r = R.uniform(0, math.tau), R.uniform(0, .28); ob.brilho.bola((c + math.cos(a) * r, c + math.sin(a) * r, .89), R.uniform(.015, .05), (.10, .60, .20), (1, 1, .6), 7)
    cabo(ob, (c + .1, c - .05, .85), (c + .42, c - .3, 1.38), .02); [ob.ferro.tubo([(c + math.cos(a) * .42, c + math.sin(a) * .42, .5), (c + math.cos(a) * .52, c + math.sin(a) * .52, 0)], .022, FE, 7) for a in (.6, 2.7, 4.8)]
@peca("mov_alambique", 1.4, .6, 1.45)
def _(ob, w, d):
    pes(ob, .04, .04, w - .04, d - .04, .7); tampo(ob, 0, 0, w, d, .76); C_ = (.50, .20, .08); ob.ouro.tubo([(.35, .4, .84), (.35, .4, .90), (.35, .4, 1.04), (.35, .4, 1.16), (.35, .4, 1.22)], [.12, .20, .21, .11, .07], C_, 22); ob.ouro.bola((.35, .4, 1.28), .11, C_, n=14); ob.ouro.tubo([(.36, .4, 1.36), (.6, .4, 1.42), (.95, .4, 1.28), (1.15, .4, 1.05)], [.035, .03, .022, .016], C_, 10); ob.ouro.tubo([(1.15 + math.cos(a) * .10, .4 + math.sin(a) * .10, 1.06 - a * .018) for a in np.linspace(0, 12.5, 50)], .014, C_, 6); frasco(ob, 1.24, .4, .76, .16, (.08, .55, .20)); [ob.ferro.tubo([(.35 + math.cos(a) * .15, .4 + math.sin(a) * .15, .76), (.35 + math.cos(a) * .15, .4 + math.sin(a) * .15, .90)], .012, FE, 5) for a in (0, 2.1, 4.2)]; ob.brilho.bola((.35, .4, .80), .03, (1, .45, .1), (1, 1, 1.4), 6); ob.lampada((.35, .55, .82), (1, .5, .2), 4)
    for x, y, h in ((1.55, .2, .2), (1.72, .3, .15), (1.62, .5, .18), (1.86, .5, .22), (1.86, .2, .13)): frasco(ob, x, y, .76, h)
    ob.pedra.tubo([(1.0, .7, .76), (1.0, .7, .78), (1.0, .7, .88)], [.06, .08, .105], (.36, .35, .33), 16); cabo(ob, (1.0, .7, .84), (1.09, .66, 1.0), .018)
@peca("mov_ervas", 1.4, .2, 1.9)
def _(ob, w, d):
    [ob.mad.caixa(x, .02, 0, .06, .08, 1.75, tom(ESC)) for x in (0, w - .06)]; [ob.mad.tubo([(0, .08, z), (w, .08, z)], .025, tom(MAD), 8) for z in (1.68, 1.0)]
    for z0 in (1.66, .98):
        for i in range(8):
            x = .14 + i * (w - .28) / 7; c = R.choice([(.12, .24, .07), (.24, .26, .10), (.30, .12, .24), (.40, .30, .10), (.16, .20, .06)]); corda(ob, [(x, .1, z0), (x, .1, z0 - .10)], .008)
            for k in range(14): a = R.uniform(0, math.tau); r = R.uniform(.02, .085); ob.folha.tubo([(x, .1, z0 - .09), (x + math.cos(a) * r * .6, .1 + math.sin(a) * r * .5, z0 - .24), (x + math.cos(a) * r, .1 + math.sin(a) * r * .7, z0 - R.uniform(.32, .46))], [.006, .014, .004], tom(c, .3), 4)


# ------------------------------------------------------------------ joalheiro, quartel, peixe, olaria
@peca("mov_vitrine", 1.5, .55, 1.35)
def _(ob, w, d):
    ob.mad.caixa(0, 0, 0, w, d, .80, tom(ESC, .05), .015); [ob.mad.caixa(.06 + k * (w - .06) / 3, d - .02, .10, (w - .06) / 3 - .06, .035, .60, tom(MAD), .02) for k in range(3)]; ob.pano.caixa(.05, .05, .80, w - .1, d - .1, .03, (.10, .02, .06), .006)
    for x in (.02, w - .05):
        for y in (.02, d - .05): ob.ouro.caixa(x, y, .80, .03, .03, .38, LATAO, .004)
    for y in (.02, d - .05): ob.ouro.caixa(.02, y, 1.16, w - .04, .03, .03, LATAO, .004)
    for x in (.02, w - .05): ob.ouro.caixa(x, .02, 1.16, .03, d - .04, .03, LATAO, .004)
    G_ = [(.65, .03, .05), (.04, .45, .14), (.05, .14, .75), (.55, .10, .60), (.75, .55, .06), (.70, .78, .82)]
    for i in range(9):
        x, y = .16 + (i % 5) * (w - .32) / 4, .20 + (i // 5) * .28; c = G_[i % 6]; ob.pano.bola((x, y, .84), .07, (.42, .36, .30), (1, .8, .5), 9)
        if i % 3 == 0: ob.ouro.tubo([(x + math.cos(a) * .04, y, .92 + math.sin(a) * .04) for a in np.linspace(0, math.tau, 15)], .009, OURO, 6); ob.liso.bola((x, y, .97), .022, c, (1, 1, .8), 6)
        elif i % 3 == 1: ob.liso.bola((x, y, .90), .045, c, (1, 1, .85), 5)
        else: ob.ouro.tubo([(x + math.cos(a) * .065, y + .02, .93 + math.sin(a) * .075) for a in np.linspace(-3.6, .5, 15)], .006, OURO, 5); ob.liso.bola((x, y + .03, .855), .026, c, n=6)
    ob.lampada((w / 2, d / 2, 1.12), (1, .85, .6), 6, .15)
@peca("mov_cofre", .7, .6, 1.2)
def _(ob, w, d):
    ob.ferro.caixa(0, 0, .06, w, d, 1.0, (.07, .07, .08), .03); [ob.ferro.caixa(x, .02, 0, .10, d - .04, .08, FE) for x in (.03, w - .13)]; ob.ferro.caixa(.07, d - .02, .14, w - .14, .05, .84, (.10, .10, .115), .02); [ob.ouro.bola((x, d + .03, z), .018, LATAO, n=6) for x in (.11, w - .11) for z in (.2, .4, .6, .8, .93)]; k = (w / 2, d + .05, .58); ob.ouro.tubo([(k[0], d + .02, .58), (k[0], d + .06, .58)], .10, LATAO, 22); [ob.ouro.tubo([(k[0], d + .07, .58), (k[0] + math.cos(a) * .15, d + .07, .58 + math.sin(a) * .15)], .012, LATAO, 6) for a in np.linspace(0, math.tau, 6)[:-1]]
@peca("mov_armadura", .55, .55, 1.95)
def _(ob, w, d):
    c = w / 2; A_ = (.30, .31, .34); ob.mad.tubo([(c, c, 0), (c, c, .07)], c - .06, tom(ESC), 20); ob.mad.tubo([(c, c, .05), (c, c, 1.5)], .035, tom(ESC), 8); [ob.ferro.tubo([(c + s * .10, c, .08), (c + s * .11, c + .02, .42), (c + s * .10, c, .50), (c + s * .10, c, .86)], [.06, .055, .07, .085], A_, 12) for s in (-1, 1)]; ob.ferro.tubo([(c, c, .84), (c, c, 1.0), (c, c, 1.28), (c, c, 1.42)], [.21, .17, .23, .15], A_, 18); [ob.ferro.bola((c + s * .27, c, 1.36), .12, A_, (1, 1, .85), 12) for s in (-1, 1)]; [ob.ferro.tubo([(c + s * .29, c, 1.28), (c + s * .33, c + .04, 1.02), (c + s * .28, c + .12, .84)], [.065, .06, .05], A_, 10) for s in (-1, 1)]; ob.ferro.bola((c, c, 1.62), .135, A_, (.9, 1, 1.2), 14); ob.liso.caixa(c - .10, c + .10, 1.61, .20, .045, .025, (.01, .01, .01), .003); ob.pano.tubo([(c, c - .02, 1.76), (c, c - .10, 1.90), (c, c - .24, 1.80), (c, c - .28, 1.60)], [.03, .05, .05, .02], VERM, 8); ob.ouro.caixa(c - .2, c - .14, .96, .40, .34, .04, LATAO, .01); ob.pano.caixa(c - .11, c + .19, .62, .22, .012, .36, VERM, .003)
@peca("mov_alvo", .9, .4, 1.8)
def _(ob, w, d):
    [ob.mad.viga((x0, y0, 0), (w / 2 + (x0 - w / 2) * .15, .12, 1.7), .06, .06, tom(ESC)) for x0, y0 in ((.1, .25), (w - .1, .25))]; ob.mad.viga((w / 2, 0, 0), (w / 2, .10, 1.6), .06, .06, tom(ESC)); k = V((w / 2, .24, 1.10)); n = V((0, 1, .12)).normalized(); ob.palha.tubo([k - n * .06, k + n * .05], .48, (.50, .34, .12), 34); [ob.pano.tubo([k + n * .05, k + n * (.055 + .003 * i)], r, c, 32) for i, (r, c) in enumerate(((.42, LINHO), (.33, VERM), (.24, LINHO), (.15, VERM), (.06, OURO)))]
    for a, r in ((.6, .1), (2.4, .22), (4.4, .05)): p = k + V((math.cos(a) * r, 0, math.sin(a) * r)); cabo(ob, p, p + n * .42 + Z * .02, .008); ob.pano.bloco(p + n * .34 - Z * .025, n * .09, X * .003, Z * .05, VERM, .001)
@peca("mov_boneco", .7, .6, 1.75)
def _(ob, w, d):
    c, y = w / 2, d / 2; ob.mad.tubo([(c, y, 0), (c, y, 1.3)], .045, tom(ESC), 9); [ob.mad.viga((c - .28 * a, y - .28 * b, .04), (c + .28 * a, y + .28 * b, .04), .09, .07, tom(ESC)) for a, b in ((1, 0), (0, 1))]; ob.palha.tubo([(c, y, .62), (c, y, .75), (c, y, 1.05), (c, y, 1.28), (c, y, 1.34)], [.14, .20, .22, .20, .08], (.52, .37, .15), 14); [ob.palha.tubo([(c + s * .15, y, 1.2), (c + s * .52, y, 1.18)], [.09, .06], (.52, .37, .15), 10) for s in (-1, 1)]; ob.pano.bola((c, y, 1.50), .15, (.50, .42, .28), (1, 1, 1.15), 12, .05); [corda(ob, [(c + math.cos(a) * .215, y + math.sin(a) * .215, z) for a in np.linspace(0, math.tau, 21)], .013) for z in (.78, .95, 1.2)]; escudo(ob, c + .42, y + .10, 1.12, .20, AZUL)
@peca("mov_mesa_mapa", 1.5, .9, 1.05)
def _(ob, w, d):
    pes(ob, .06, .06, w - .06, d - .06, .74, .10); tampo(ob, 0, 0, w, d, .82, .06); ob.pano.caixa(.2, .15, .822, w - .4, d - .3, .006, (.64, .54, .35), .002); [ob.liso.bola((R.uniform(.4, w - .4), R.uniform(.3, d - .3), .829), R.uniform(.05, .14), tom((.26, .28, .12), .25), (1.2, 1, .04), 9) for _ in range(16)]
    for i in range(9): x, y = R.uniform(.4, w - .4), R.uniform(.3, d - .3); c = VERM if i % 2 else AZUL; ob.liso.tubo([(x, y, .83), (x, y, .85), (x, y, .90)], [.03, .022, .012], c, 9); ob.liso.bola((x, y, .915), .018, c, n=7)
    vela(ob, .15, .15, .82, .16); vela(ob, w - .15, d - .2, .82, .12); cabo(ob, (w - .5, .2, .84), (w - .15, .5, .84), .008, FE)
@peca("mov_peixes", 1.9, .65, 1.5)
def _(ob, w, d):
    ob.mad.caixa(.03, .03, 0, w - .06, d - .06, .62, tom(MAD, .1)); A_ = lambda y: .70 + (d - y) * .28; ob.mad.prisma([(0, 0, A_(0)), (0, d, A_(d)), (0, d, A_(d) - .06), (0, 0, A_(0) - .06)], (w, 0, 0), tom(CLA)); ob.mad.caixa(0, d - .03, .64, w, .05, .14, tom(ESC))
    for i in range(420): x, y = R.uniform(.05, w - .05), R.uniform(.05, d - .07); ob.agua.bola((x, y, A_(y) + .01), R.uniform(.015, .035), (.62, .72, .78), (1, 1, .7), 4)
    for r in range(3):
        for i in range(8): y = .18 + r * .28; x = .22 + i * (w - .42) / 7 + R.uniform(-.02, .02); peixe(ob, (x, y, A_(y) + .055), (R.uniform(-.25, .25), 1, -.28), R.uniform(.24, .34), R.choice([(.34, .42, .48), (.55, .26, .18), (.40, .40, .30), (.20, .30, .36)]))
    [ob.mad.caixa(x, .0, .8, .06, .06, .85, tom(ESC)) for x in (0, w - .06)]; ob.mad.tubo([(0, .05, 1.58), (w, .05, 1.58)], .025, tom(ESC), 8)
    for i in range(6): x = .3 + i * (w - .6) / 5; corda(ob, [(x, .05, 1.58), (x, .06, 1.46)], .007); peixe(ob, (x, .08, 1.30), (0, .05, -1), .32, tom((.38, .34, .26), .2))
@peca("mov_rede_pesca", 1.6, .3, 1.8)
def _(ob, w, d):
    [ob.mad.tubo([(x, .1, 0), (x, .1, 1.7)], .035, tom(ESC), 8) for x in (.05, w - .05)]; ob.mad.tubo([(0, .1, 1.66), (w, .1, 1.66)], .028, tom(MAD), 8); f = lambda u, v: V((.08 + (w - .16) * u, .12 + .10 * v * math.sin(u * 9), 1.64 - v * (1.0 + .25 * math.sin(u * 3.1))))
    for i in range(27): corda(ob, [f(i / 26, j / 12) for j in range(13)], .004, (.50, .44, .32))
    for j in range(14): corda(ob, [f(i / 26, j / 13) for i in range(27)], .004, (.50, .44, .32))
    [ob.mad.bola(f(i / 9, 1), .035, tom((.55, .25, .10)), (1, 1, .8), 8) for i in range(10)]
@peca("mov_torno", .8, .8, 1.0)
def _(ob, w, d):
    c = w / 2; pes(ob, .05, .05, w - .05, d - .05, .62, .08); [ob.mad.caixa(.05, y, .52, w - .1, .07, .12, tom(MAD)) for y in (.05, d - .12)]; [ob.mad.caixa(x, .05, .52, .07, d - .1, .12, tom(MAD)) for x in (.05, w - .12)]; ob.pedra.tubo([(c, c, .10), (c, c, .18)], .42, PED, 30); ob.mad.tubo([(c, c, .1), (c, c, .68)], .035, tom(ESC), 9); ob.mad.tubo([(c, c, .68), (c, c, .72)], .24, tom(CLA), 26); pf = [(0, .11), (.05, .16), (.13, .19), (.22, .15), (.28, .10), (.32, .13)]; ob.liso.tubo([(c, c, .72 + a) for a, _ in pf], [b for _, b in pf], (.34, .20, .13), 26); balde(ob, w - .12, d - .1, 0, .12, .2, (.22, .16, .10)); ob.liso.bola((.15, d - .1, .09), .15, (.32, .19, .12), (1, 1, .65), 10, .1)
@peca("mov_forno_barro", 1.4, 1.2, 1.9)
def _(ob, w, d):
    c = w / 2; f = Face((.05, d - .05, 0), X, Y, w - .1, 0, .7, [(w / 2 - .3, w / 2 + .2, .0, .48, True)]); fundo(ob, f, (.15, .11, .085)); tijolos(ob, f, TIJ); g = Face((w - .05, d - .05, 0), -Y, X, d - .1, 0, .7); tijolos(ob, g, TIJ); ob.massa.caixa(.05, .05, .66, w - .1, d - .1, .06, (.30, .15, .09))
    for k in range(9): a, b = k / 9 * 1.45, (k + 1) / 9 * 1.45; r = lambda t: math.cos(t); n = max(8, int(26 * r(a))); [ob.pedra.bloco(V((c + math.cos(q) * (w / 2 - .12) * r(a) - .07, d / 2 + math.sin(q) * (d / 2 - .12) * r(a) - .07, .70 + math.sin(a) * .78)), V((.15, 0, 0)), V((0, .15, 0)), Z * .12, tom(TIJ, .18), .02) for q in np.linspace(0, math.tau, n)[:-1]]
    ob.massa.bola((c, d / 2, .70), 1., (.16, .07, .04), (w / 2 - .16, d / 2 - .16, .74), 20); fogo(ob, w / 2 - .05, d - .25, .02, .36, 34); ob.pedra.tubo([(c, d / 2 - .1, 1.35), (c, d / 2 - .1, 1.85)], [.16, .13], tom(TIJ), 14); ob.brilho.tubo([(c, d - .20, .92), (c, d - .12, .92)], .13, (1., .32, .06), 16)
@peca("mov_potes", 1.5, .35, 1.8)
def _(ob, w, d):
    [ob.mad.caixa(x, 0, 0, .06, d, 1.62, tom(MAD)) for x in (0, w - .06)]
    for i in range(3):
        z = .10 + i * .55; ob.mad.caixa(.03, .0, z - .04, w - .06, d, .045, tom(MAD)); x = .2
        while x < w - .14: r = R.uniform(.09, .14); pote(ob, x, d / 2, z, r, R.uniform(.24, .40), R.choice([(.42, .17, .08), (.52, .27, .13), (.30, .12, .07), (.36, .30, .24)]), R.random() < .3); x += r * 2 + .06
@peca("mov_tina", .9, .9, .85)
def _(ob, w, d):
    c = w / 2; n = 20
    for i in range(n): a, b = i * math.tau / n, (i + .94) * math.tau / n; p, q = V((c + math.cos(a) * (c - .06), c + math.sin(a) * (c - .06), .02)), V((c + math.cos(b) * (c - .06), c + math.sin(b) * (c - .06), .02)); ob.mad.bloco(p, q - p, V((c - p.x, c - p.y, 0)).normalized() * .045, Z * .5, tom(CLA, .15), .006)
    [ob.ferro.tubo([(c + math.cos(a) * (c - .05), c + math.sin(a) * (c - .05), z) for a in np.linspace(0, math.tau, 33)], .014, FE, 6) for z in (.12, .4)]; ob.agua.tubo([(c, c, .40), (c, c, .41)], c - .10, (.34, .46, .52), 26); [ob.liso.bola((c + R.gauss(0, .16), c + R.gauss(0, .16), .42), R.uniform(.03, .08), (.85, .88, .90), (1, 1, .6), 7) for _ in range(20)]; ob.mad.bloco((c - .2, c + .05, .28), V((.40, 0, 0)), V((0, -.10, .52)), V((0, .035, .008)), tom(MAD), .01); [ob.mad.bloco((c - .15, c + .055 - k * .016, .36 + k * .055), V((.30, 0, 0)), V((0, .03, 0)), Z * .02, tom(CLA), .004) for k in range(6)]; ob.pano.grade(lambda u, v: (c + .20 + .28 * u, c + .45 + .05 * math.sin(u * 8), .56 - .32 * v + .05 * math.sin(u * 3)), 10, 5, AZUL)
@peca("mov_roupas", 1.0, .6, .9)
def _(ob, w, d): cesto(ob, .32, .4, 0, .27, .30); cesto(ob, .98, .45, 0, .24, .26); [ob.pano.bola((x + R.gauss(0, .09), y + R.gauss(0, .09), z + R.uniform(0, .10)), .12, c, (1.1, .9, .6), 9, .2) for x, y, z in ((.32, .4, .32), (.98, .45, .28)) for c in (LINHO, AZUL, VERM, (.58, .45, .22), LINHO)]


# ------------------------------------------------------------------ taverna, cozinha, templo, guilda
@peca("mov_bar", 2.2, .6, 1.4)
def _(ob, w, d): balcao(ob, w, d, (.15, .075, .035)); [caneca(ob, .3 + i * .16 + R.uniform(-.02, .02), .35 + .2 * (i % 2), 1.0, .05, .13) for i in range(5)]; ob.mad.tubo([(w - .55, .25, 1.0), (w - .55, .25, 1.34)], [.17, .15], tom((.24, .13, .065)), 18); [ob.ferro.tubo([(w - .55, .25, z), (w - .55, .25, z + .02)], .172 - .06 * (z - 1), FE, 18) for z in (1.05, 1.26)]; ob.ouro.tubo([(w - .55, .41, 1.08), (w - .55, .50, 1.08)], .014, LATAO, 7); [frasco(ob, w - 1.3 + i * .15, .22, 1.0, .30, c) for i, c in enumerate(((.10, .25, .08), (.35, .05, .06), (.40, .24, .06)))]; vela(ob, w * .5, .3, 1.0, .15); prato(ob, w * .42, .6, 1.0); comida(ob, w * .42, .6, 1.02, "p")
@peca("mov_garrafas", 1.6, .3, 2.0)
def _(ob, w, d):
    ob.mad.caixa(0, 0, 0, w, .03, 1.9, tom(ESC, .05)); [ob.mad.caixa(x, 0, 0, .06, d, 1.92, tom(MAD)) for x in (0, w / 2 - .03, w - .06)]; ob.mad.caixa(-.03, 0, 1.9, w + .06, d + .02, .07, tom(ESC), .02)
    for i in range(5):
        z = .10 + i * .37; ob.mad.caixa(.04, .02, z - .035, w - .08, d - .03, .035, tom(MAD), .008); x = .14
        while x < w - .1:
            if abs(x - w / 2) > .08:
                if i in (0, 3): caneca(ob, x, d * .55, z, .05, .13)
                else: c = R.choice([(.10, .25, .08), (.35, .05, .06), (.40, .24, .06), (.10, .10, .12), (.20, .30, .22)]); ob.liso.tubo([(x, d * .55, z), (x, d * .55, z + .16), (x, d * .55, z + .21), (x, d * .55, z + .29)], [.045, .045, .018, .016], c, 10)
            x += R.uniform(.12, .15)
@peca("mov_panelas", 1.3, .3, 1.9)
def _(ob, w, d):
    ob.mad.caixa(0, .0, 1.52, w, .07, .09, tom(ESC)); prateleirinha(ob, 0, w, 0, 1.05, .28); [ob.mad.viga((x, .02, .82), (x, .25, 1.02), .04, .04, tom(ESC)) for x in (.1, w - .1)]
    for i in range(7):
        x = .16 + i * (w - .32) / 6; ob.ferro.tubo([(x, .07, 1.56), (x, .13, 1.54), (x, .12, 1.50)], .007, FE, 5)
        if i % 2 == 0: r = R.uniform(.09, .13); c = R.choice([(.06, .06, .065), (.50, .20, .08)]); (ob.ferro if c[0] < .2 else ob.ouro).tubo([(x, .06, 1.36 - r), (x, .12, 1.36 - r)], [r * .85, r], c, 20); ob.ferro.tubo([(x, .09, 1.36), (x, .10, 1.52)], .010, FE, 6)
        else: cabo(ob, (x, .10, 1.50), (x, .10, 1.26), .009); ob.mad.bola((x, .10, 1.22), .04, tom(CLA), (1, .4, 1.3), 8)
    [pote(ob, .2 + i * .27, .14, 1.05, .08, .2, R.choice([(.42, .17, .08), (.36, .30, .24), (.10, .16, .30)]), True) for i in range(6)]
@peca("mov_despensa", 1.1, .4, 1.95)
def _(ob, w, d):
    ob.mad.caixa(0, 0, 0, w, .03, 1.8, tom(ESC)); [ob.mad.caixa(x, 0, 0, .06, d, 1.85, tom(MAD)) for x in (0, w - .06)]
    for i in range(4): ob.mad.caixa(.03, .0, .10 + i * .46 - .04, w - .06, d, .045, tom(MAD))
    saco(ob, .3, .28, .10, .16, LINHO); saco(ob, .68, .28, .10, .17, (.42, .33, .20)); cesto(ob, 1.15, .3, .10, .17, .16); [ob.liso.bola((1.15 + R.gauss(0, .06), .3 + R.gauss(0, .06), .28), .05, tom((.52, .08, .03), .25), n=7) for _ in range(9)]; [comida(ob, .25 + k * .27, .3, .56, "p") for k in range(4)]; comida(ob, .3, .3, 1.02, "q"); comida(ob, .6, .3, 1.02, "q"); comida(ob, .9, .3, 1.02, "m"); comida(ob, 1.2, .3, 1.02, "u"); [pote(ob, .2 + i * .24, .3, 1.48, .09, .22, (.40, .26, .14), True) for i in range(5)]
@peca("mov_mesa_cozinha", 1.3, .65, 1.05)
def _(ob, w, d):
    pes(ob, .05, .05, w - .05, d - .05, .74, .09); tampo(ob, 0, 0, w, d, .82, .07, CLA); ob.mad.caixa(.3, .2, .82, .5, .34, .03, tom(MAD)); [ob.liso.tubo([(.38 + i * .06, .36, .87), (.41 + i * .06, .36, .87)], .035, (.62, .24, .05), 9) for i in range(5)]; ob.ferro.prisma([(.7, .25, .86), (.7, .50, .86), (.75, .50, .86), (.77, .3, .86)], (0, 0, .008), (.45, .46, .50)); cabo(ob, (.72, .5, .866), (.72, .62, .866), .014, ESC); ob.pano.bola((1.2, .4, .88), .12, (.70, .62, .46), (1.2, .9, .6), 12); ob.palha.bola((1.2, .4, .82), .26, (.76, .71, .60), (1.1, .9, .05), 14); cabo(ob, (1.45, .25, .87), (1.75, .5, .87), .03, CLA); comida(ob, .2, .75, .82, "m"); comida(ob, 1.75, .8, .82, "u"); ob.liso.tubo([(.95, .75, .82), (.95, .75, .90)], [.07, .11], (.55, .50, .44), 18)
@peca("mov_candelabro", .45, .45, 1.9)
def _(ob, w, d):
    c = w / 2; ob.ouro.tubo([(c, c, 0), (c, c, .05), (c, c, .10), (c, c, .16), (c, c, .8), (c, c, .86), (c, c, 1.4)], [.19, .17, .05, .028, .024, .045, .022], LATAO, 16)
    for i in range(5): a = i * math.tau / 5; r = .22; p = (c + math.cos(a) * r, c + math.sin(a) * r, 1.42); ob.ouro.tubo([(c, c, 1.22), (c + math.cos(a) * r * .6, c + math.sin(a) * r * .6, 1.20), (c + math.cos(a) * r, c + math.sin(a) * r, 1.32), p], .013, LATAO, 7); vela(ob, *p, .16, .022)
    vela(ob, c, c, 1.44, .22, .026)
@peca("mov_fonte_benta", .7, .7, 1.15)
def _(ob, w, d): c = w / 2; k = (.42, .40, .37); ob.pedra.tubo([(c, c, 0), (c, c, .10), (c, c, .16), (c, c, .7), (c, c, .80), (c, c, .98), (c, c, 1.0), (c, c, .9)], [.30, .29, .13, .11, .22, .40, .40, .33], k, 28); ob.agua.tubo([(c, c, .94), (c, c, .945)], .345, (.16, .32, .40), 26); [ob.ouro.tubo([(c + math.cos(a) * .405, c + math.sin(a) * .405, z) for a in np.linspace(0, math.tau, 33)], .012, OURO, 6) for z in (.97,)]
@peca("mov_trofeus", 1.6, .25, 2.1)
def _(ob, w, d):
    ob.mad.caixa(0, 0, .75, w, .05, 1.25, tom(ESC, .05)); [ob.mad.caixa(-.03, 0, z, w + .06, .10, .08, tom(MAD)) for z in (.70, 1.98)]
    for x, cor in ((.42, (.26, .15, .08)), (w - .42, (.20, .19, .18))):
        ob.mad.tubo([(x, .05, 1.38), (x, .09, 1.38)], .24, tom(CLA), 22); ob.palha.tubo([(x, .09, 1.34), (x, .22, 1.38), (x, .34, 1.44)], [.14, .11, .10], cor, 12); ob.palha.bola((x, .40, 1.46), .12, cor, (.85, 1.3, .9), 12); ob.palha.bola((x, .54, 1.41), .065, tuple(q * .6 for q in cor), (1, 1.1, .8), 9)
        for s in (-1, 1): ob.palha.bola((x + s * .13, .34, 1.52), .05, cor, (1.3, .5, .8), 7); q = [V((x + s * .05, .36, 1.55)), V((x + s * .18, .34, 1.70)), V((x + s * .30, .36, 1.86)), V((x + s * .26, .40, 2.0))]; ob.mad.tubo(q, [.022, .02, .015, .005], (.48, .38, .26), 7); [ob.mad.tubo([q[j], q[j] + V((s * -.02, .10, .12))], [.013, .003], (.48, .38, .26), 6) for j in (1, 2)]; ob.liso.bola((x + s * .075, .46, 1.49), .016, (.01, .01, .01), n=5)
    escudo(ob, w / 2, .06, 1.45, .24, VERM); ob.ferro.bloco((w / 2 - .30, .10, 1.10), V((.55, 0, .62)), V((.035, 0, -.03)), V((0, .012, 0)), (.42, .44, .48), .003); ob.ferro.bloco((w / 2 + .30, .115, 1.10), V((-.55, 0, .62)), V((-.035, 0, -.03)), V((0, .012, 0)), (.42, .44, .48), .003)
@peca("mov_mural_rotas", 1.6, .4, 1.9)
def _(ob, w, d): P["mov_mapa"][0](ob, w, .12); ob.mad.caixa(.05, .05, .35, w - .1, .35, .06, tom(MAD)); [ob.mad.caixa(x, .05, 0, .06, .33, .36, tom(ESC)) for x in (.1, w - .16)]; [ob.pano.tubo([(.2 + i * .19, .12, .455), (.2 + i * .19, .38, .455)], .045, (.62, .54, .38), 10) for i in range(6)]; [ob.pano.tubo([(.29 + i * .19, .12, .53), (.29 + i * .19, .38, .53)], .045, (.58, .50, .34), 10) for i in range(4)]
@peca("mov_minerio", 1.2, .8, 1.0)
def _(ob, w, d):
    pf = [(.05, .05, 0), (.05, .05, .5)]; ob.mad.caixa(.05, .1, .22, 1.1, .75, .06, tom(MAD)); [ob.mad.caixa(.02, y, .24, 1.16, .05, .42, tom(MAD)) for y in (.08, .82)]; [ob.mad.caixa(x, .08, .24, .05, .79, .42, tom(MAD)) for x in (.02, 1.13)]; [ob.ferro.caixa(x, .06, .22, .06, .83, .45, FE, .006) for x in (.2, .95)]
    for x in (.28, .92):
        for y in (.04, .86): ob.ferro.tubo([(x, y, .17), (x, y + .05, .17)], .16, FE, 18); ob.ferro.tubo([(x, y - .01, .17), (x, y + .06, .17)], .05, (.18, .18, .19), 10)
    for i in range(44): c = R.choice([(.16, .155, .15), (.20, .19, .18), (.44, .20, .08), (.55, .42, .14), (.36, .38, .42)]); ob.pedra.bola((.6 + R.gauss(0, .24), .47 + R.gauss(0, .17), .60 + R.uniform(-.05, .14)), R.uniform(.05, .11), tom(c), (1, 1, .85), 6, .2)
    [ob.pedra.bola((1.42 + R.gauss(0, .12), .6 + R.gauss(0, .16), .07), R.uniform(.05, .11), tom(PED), (1, 1, .8), 6, .2) for _ in range(12)]; cabo(ob, (1.35, .25, .02), (1.62, .05, .98), .02); ob.ferro.tubo([(1.42, -.06, .86), (1.62, .05, 1.0), (1.80, .18, .90)], [.008, .03, .008], (.22, .22, .24), 7)


# O cantil é desenhado dez vezes maior: vira ícone e aparece na mão (moveis_folhas.py reduz).
@peca("zz_cantil", 2.3, .9, 3.4)
def _(ob, w, d):
    c, y, z = w * T_ / 2, .55, 1.35; n = V((0, 1, 0)); COU, COU2 = (.30, .145, .06), (.13, .06, .028); k = V((c, y, z))
    pf = [(-.42, .55), (-.40, .80), (-.30, .98), (-.10, 1.08), (.10, 1.08), (.30, .98), (.40, .80), (.42, .55)]; ob.pano.tubo([k + n * a for a, _ in pf], [r for _, r in pf], COU, 48)
    for s in (-1, 1): ob.ferro.tubo([k + V((math.cos(a) * 1.0, s * .30, math.sin(a) * 1.0)) for a in np.linspace(0, math.tau, 57)], .055, LATAO, 8)
    ob.pano.tubo([k + V((math.cos(a) * 1.10, 0, math.sin(a) * 1.10)) for a in np.linspace(-3.9, .75, 40)], .12, COU2, 8); [ob.liso.bloco(k + V((math.cos(a) * .74, .415, math.sin(a) * .74)) - V((.035, 0, .012)), X * .07, n * .03, Z * .024, (.72, .60, .40), .006) for a in np.linspace(0, math.tau, 36)[:-1]]
    ob.ouro.tubo([k + n * .40, k + n * .455], [.36, .31], LATAO, 34); ob.liso.tubo([k + n * .44, k + n * .47], .24, (.05, .14, .24), 30); [ob.ouro.bola(k + V((math.cos(a) * .30, .45, math.sin(a) * .30)), .035, OURO, n=7) for a in np.linspace(0, math.tau, 9)[:-1]]
    for p in ((-.12, .02), (.0, .13), (.12, .02), (0, -.09)): ob.ouro.bola(k + V((p[0], .475, p[1])), .05, OURO, (1, .4, 1.3), 8)
    ob.ouro.tubo([(c, y, z + .98), (c, y, z + 1.14), (c, y, z + 1.22), (c, y, z + 1.46), (c, y, z + 1.52), (c, y, z + 1.56)], [.36, .30, .20, .19, .25, .25], LATAO, 28); ob.mad.tubo([(c, y, z + 1.54), (c, y, z + 1.78), (c, y, z + 1.84)], [.16, .20, .15], CLA, 20)
    corda(ob, [(c + .22, y, z + 1.40), (c + .42, y + .05, z + 1.52), (c + .30, y + .06, z + 1.82), (c + .06, y, z + 1.86)], .025); [ob.ferro.tubo([k + V((s * .98 + math.cos(a) * .12, 0, .62 + math.sin(a) * .15)) for a in np.linspace(0, math.tau, 17)], .035, FE, 7) for s in (-1, 1)]
    ob.pano.grade(lambda u, v: (c - 1.02 + 2.04 * u, y - .30 + .14 * v, z + .62 + 1.75 * math.sin(math.pi * u) ** .75), 40, 2, COU2)
