"""Móveis e utensílios dos interiores em 3D, no tamanho certo em tiles (o canto 0,0 é o fundo-esquerda; a frente é +y).
uso: blender -b --factory-startup --python moveis.py -- <pasta> <nome,nome*|tudo>   (CPU=1, NUCLEOS=n, AMO=n, REFAZ=1)"""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from base import *
import base as Bs
MAD, ESC, CLA = (.19, .105, .052), (.085, .046, .026), (.34, .21, .11); FE, OURO, LATAO = (.10, .10, .11), (.80, .56, .18), (.62, .42, .16); PED, TIJ = (.235, .225, .215), (.36, .13, .07); LINHO, VERM, AZUL, VERDE, ROXO = (.62, .55, .42), (.36, .035, .035), (.045, .09, .26), (.05, .17, .07), (.20, .05, .26); VIDROS = [(.55, .05, .05), (.06, .30, .10), (.07, .16, .55), (.45, .12, .55), (.65, .45, .06), (.05, .38, .38)]
P = {}
# Tábuas encostadas no mesmo plano piscavam em preto: cada caixa nasce uma fração de milímetro diferente das outras.
_J = __import__("random").Random(7); _bloco = Bs.Malha.bloco
def _solto(s, o, a, b, c, cor, ch=.015, torto=0.):
    o, a, b, c = V(o), V(a), V(b), V(c); e = [_J.uniform(.0004, .0032) for _ in range(3)]; q = [v * (k / max(v.length, 1e-6)) for v, k in zip((a, b, c), e)]
    return _bloco(s, o - q[0] - q[1] - q[2], a + q[0] * 2, b + q[1] * 2, c + q[2] * 2, cor, ch, torto)
Bs.Malha.bloco = _solto
def peca(nome, w, d, alto, topo=None): return lambda f: P.__setitem__(nome, (f, w, d, topo or alto)) or f


# ------------------------------------------------------------------ miudezas
def pes(ob, x0, y0, x1, y1, h, e=.07, cor=ESC):
    for x in (x0, x1 - e):
        for y in (y0, y1 - e): ob.mad.caixa(x, y, 0, e, e, h, tom(cor), .012)
def tampo(ob, x0, y0, x1, y1, z, e=.05, cor=MAD, n=None):
    n = n or max(2, round((y1 - y0) / .16)); q = (y1 - y0) / n
    for i in range(n): ob.mad.caixa(x0, y0 + i * q, z - e, x1 - x0, q - .004, e, tom(cor, .16), .008)
def vela(ob, x, y, z, h=.12, r=.022, pires=True):
    if pires: ob.ouro.tubo([(x, y, z), (x, y, z + .012)], [r * 2.6, r * 2.4], LATAO, 14)
    ob.liso.tubo([(x, y, z), (x, y, z + h)], r, (.72, .66, .50), 10); ob.brilho.bola((x, y, z + h + .03), .016, (1., .55, .14), (1, 1, 2.1), 6); ob.lampada((x, y, z + h + .06), (1, .55, .2), 1.6, .03)
def frasco(ob, x, y, z, h=.17, cor=None):
    c = cor or R.choice(VIDROS); r = h * R.uniform(.30, .40); ob.liso.bola((x, y, z + r), r, c, (1, 1, 1.05), 9); ob.liso.tubo([(x, y, z + r * 1.6), (x, y, z + h)], [r * .38, r * .34], tuple(q * 1.2 for q in c), 8); ob.mad.tubo([(x, y, z + h - .01), (x, y, z + h + .025)], r * .36, (.30, .19, .10), 7)
def livro(ob, x, y, z, l=.20, p=.15, e=.04, cor=None, giro=0.):
    c = cor or tom(R.choice([VERM, AZUL, VERDE, (.22, .11, .05), ROXO, (.30, .22, .08)]), .2); a, b = V((math.cos(giro), math.sin(giro), 0)), V((-math.sin(giro), math.cos(giro), 0)); o = V((x, y, z)); ob.liso.bloco(o, a * l, b * p, Z * e, c, .006); ob.liso.bloco(o + a * .008 + b * .012 + Z * .006, a * (l - .004), b * (p - .008), Z * (e - .012), (.66, .60, .46), .002)
def livros_em_pe(ob, x0, x1, y, z, h, p=.17):
    x = x0
    while x < x1 - .02:
        e = R.uniform(.022, .05); a = h * R.uniform(.72, .97); c = tom(R.choice([VERM, AZUL, VERDE, (.22, .11, .05), ROXO, (.34, .25, .10), (.10, .10, .12)]), .25)
        if R.random() < .05: x += e * 1.5; continue
        ob.liso.caixa(x, y, z, e * .94, p, a, c, .005); ob.ouro.caixa(x + e * .1, y + p - .004, z + a * .75, e * .74, .006, .012, LATAO, .001); x += e
def pano(ob, x0, y0, x1, y1, z, cor, cai=.18, borda=None):
    e = .012; ob.pano.caixa(x0, y0, z, x1 - x0, y1 - y0, e, cor, .004); ob.pano.grade(lambda u, v: (x0 + (x1 - x0) * u, y1 + .012 + .012 * math.sin(u * 22), z + e - cai * v), 40, 4, cor)
    if borda: ob.pano.grade(lambda u, v: (x0 + (x1 - x0) * u, y1 + .017 + .012 * math.sin(u * 22), z + e - cai * (.86 + .14 * v)), 40, 2, borda)
def prato(ob, x, y, z, r=.10, cor=(.55, .50, .44)): ob.liso.tubo([(x, y, z), (x, y, z + .008), (x, y, z + .022)], [r * .6, r * .7, r], cor, 20)
def caneca(ob, x, y, z, r=.04, h=.10, cor=(.26, .16, .09)): ob.mad.tubo([(x, y, z), (x, y, z + h)], [r, r * .92], cor, 12); ob.ferro.tubo([(x, y, z + h * .25), (x, y, z + h * .33)], r * 1.04, FE, 12)
def pote(ob, x, y, z, r=.12, h=.24, cor=(.42, .17, .08), tampa=False):
    pf = [(0, .55), (.12, .72), (.45, 1.), (.75, .82), (.90, .52), (1., .60)]; ob.liso.tubo([(x, y, z + h * a) for a, _ in pf], [r * b for _, b in pf], tom(cor, .12), 18)
    if tampa: ob.mad.tubo([(x, y, z + h), (x, y, z + h + .02)], r * .62, CLA, 14)
def cesto(ob, x, y, z, r=.17, h=.16, cor=(.34, .21, .09)):
    for i in range(7): t = i / 7; ob.palha.tubo([(x, y, z + h * t), (x, y, z + h * (t + .16))], [r * (.74 + .26 * t) * (1 + .03 * (i % 2))] * 2, tom(cor, .15), 20)
    ob.palha.tubo([(x + math.cos(a) * r, y + math.sin(a) * r, z + h) for a in np.linspace(0, math.tau, 21)], .016, tom(cor), 6)
def cabo(ob, a, b, r=.018, cor=CLA): ob.mad.tubo([a, b], r, cor, 8)
def espada(ob, x, y, z, h=.75, n=.0): ob.ferro.prisma([(x - .022, y, z), (x, y, z - .05), (x + .022, y, z), (x + .022, y, z + h), (x - .022, y, z + h)], (0, .012, 0), (.42, .44, .48)); ob.ouro.caixa(x - .07, y - .01, z + h, .14, .03, .025, LATAO, .006); cabo(ob, (x, y + .005, z + h), (x, y + .005, z + h + .14), .014, (.10, .05, .03)); ob.ouro.bola((x, y + .005, z + h + .15), .02, LATAO, n=6)
def escudo(ob, x, y, z, r=.19, cor=VERM, n=(0, 1, 0)):
    n = V(n).normalized(); p = V((x, y, z)); ob.mad.tubo([p, p + n * .03], r, cor, 26); ob.ferro.tubo([p - n * .004, p + n * .036], r * 1.05, FE, 26); ob.mad.tubo([p + n * .03, p + n * .042], r * .93, cor, 26); ob.ouro.bola(p + n * .045, r * .24, LATAO, n=9)
def fogo(ob, x, y, z, l=.3, forca=40):
    for i in range(3): a = i * 1.1; ob.mad.tubo([(x - math.cos(a) * l * .5, y - math.sin(a) * l * .22, z + .03), (x + math.cos(a) * l * .5, y + math.sin(a) * l * .22, z + .05)], .035, (.05, .03, .02), 8)
    for i in range(7): t = R.uniform(-.8, .8); h = l * (.95 - .6 * abs(t)) * R.uniform(.8, 1.1); ob.brilho.tubo([(x + t * l * .45, y + R.uniform(-.05, .05), z + .04 + h * k) for k in (0, .3, .6, 1)], [.045, .055, .03, .003], (1., .20 + .25 * R.random(), .03), 7)
    ob.lampada((x, y + .12, z + l * .6), (1, .42, .12), forca, .08)
def gaveta(ob, x, y, z, w, h, cor=MAD): ob.mad.caixa(x, y, z, w, .025, h, tom(cor, .1), .012); ob.ouro.bola((x + w / 2, y + .035, z + h / 2), .016, LATAO, n=6)
def comida(ob, x, y, z, q=None):
    q = q or R.choice("pqmu")
    if q == "p": ob.pano.bola((x, y, z + .045), .075, (.44, .23, .08), (1.35, .85, .7), 10, .1)
    elif q == "q": ob.liso.tubo([(x, y, z), (x, y, z + .07)], .10, (.70, .48, .12), 18)
    elif q == "m":
        for i in range(5): ob.liso.bola((x + math.cos(i * 1.26) * .05, y + math.sin(i * 1.26) * .05, z + .035 + .02 * (i == 4)), .037, tom((.50, .05, .03), .2), n=7)
    else:
        for i in range(12): ob.liso.bola((x + R.gauss(0, .035), y + R.gauss(0, .03), z + .03 + .02 * R.random()), .02, (.20, .04, .22), n=5)


# ------------------------------------------------------------------ móveis de casa
@peca("mov_mesa", .965, .579, .9)
def _(ob, w, d):
    pes(ob, .06, .05, w - .06, d - .05, .70); ob.mad.caixa(.09, .08, .60, w - .18, .03, .09, tom(MAD)); ob.mad.caixa(.09, d - .11, .60, w - .18, .03, .09, tom(MAD)); tampo(ob, 0, 0, w, d, .76); prato(ob, w * .3, d * .35, .76); comida(ob, w * .3, d * .35, .775, "p"); caneca(ob, w * .55, d * .3, .76); vela(ob, w * .75, d * .6, .76); prato(ob, w * .42, d * .75, .76, .08)
@peca("mov_mesa_longa", 2.315, .643, .95)
def _(ob, w, d):
    for x in (.18, w - .30): ob.mad.caixa(x, .08, 0, .12, d - .16, .07, tom(ESC), .02); ob.mad.caixa(x + .01, d * .3, .05, .10, d * .4, .62, tom(ESC), .02); ob.mad.caixa(x, .06, .64, .12, d - .12, .07, tom(ESC), .02)
    ob.mad.caixa(.25, d / 2 - .04, .24, w - .5, .08, .09, tom(ESC), .012); tampo(ob, 0, 0, w, d, .77); pano(ob, w * .26, .0, w * .74, d, .772, VERM, .16, OURO)
    for i, x in enumerate((.35, w * .37, w * .63, w - .35)): prato(ob, x, d * .74, .786); caneca(ob, x + .17, d * .7, .786); prato(ob, x, d * .26, .786)
    comida(ob, w * .5, d * .5, .79, "p"); comida(ob, w * .42, d * .42, .79, "q"); comida(ob, w * .58, d * .5, .79, "m"); vela(ob, w * .2, d * .5, .78, .16); vela(ob, w * .8, d * .5, .78, .16)
@peca("mov_mesa_redonda", 1., 1., .95)
def _(ob, w, d):
    c = w / 2; ob.mad.tubo([(c, c, 0), (c, c, .10), (c, c, .20), (c, c, .68)], [.30, .26, .09, .10], tom(ESC), 16)
    for i in range(7): y0 = -c + .02 + i * (w - .04) / 7; y1 = y0 + (w - .04) / 7 - .005; ym = max(abs(y0), abs(y1)); h = math.sqrt(max((c - .02) ** 2 - ym * ym, 0)); hm = math.sqrt(max((c - .02) ** 2 - min(abs(y0), abs(y1)) ** 2, 0)); a = h if abs(y0) > abs(y1) else hm; b = hm if abs(y0) > abs(y1) else h; ob.mad.prisma([(c - a, c + y0, .72), (c + a, c + y0, .72), (c + b, c + y1, .72), (c - b, c + y1, .72)], (0, 0, .05), tom(MAD, .16))
    ob.ferro.tubo([(c, c, .715), (c, c, .755)], c - .012, FE, 30, False)
    for i in range(3): a = i * 2.1 + .4; caneca(ob, c + math.cos(a) * .32, c + math.sin(a) * .32, .77, .045, .12)
    vela(ob, c, c, .77, .14); comida(ob, c + .15, c - .2, .77, "q")
@peca("mov_cadeira", .322, .322, 1.0)
def _(ob, w, d):
    pes(ob, .02, .02, w - .02, d - .02, .44, .055); ob.mad.caixa(0, 0, .42, w, d, .045, tom(MAD), .012); ob.pano.bola((w / 2, d / 2, .475), w * .44, VERM, (1, 1, .16), 12)
    for x in (.02, w - .075): ob.mad.caixa(x, .02, .44, .055, .055, .56, tom(ESC), .012)
    for z in (.62, .80): ob.mad.caixa(.06, .03, z, w - .12, .03, .10, tom(MAD), .012)
@peca("mov_banqueta", .3, .3, .6)
def _(ob, w, d):
    c = w / 2
    for i in range(3): a = i * 2.09 + .5; ob.mad.tubo([(c + math.cos(a) * .19, c + math.sin(a) * .19, 0), (c + math.cos(a) * .10, c + math.sin(a) * .10, .46)], .026, tom(ESC), 8)
    ob.mad.tubo([(c, c, .44), (c, c, .50)], [.20, .21], tom(MAD), 22)
@peca("mov_banco_p", 1.029, .289, .55)
def _(ob, w, d):
    for x in (.12, w - .20): ob.mad.caixa(x, .05, 0, .07, d - .10, .42, tom(ESC), .015)
    ob.mad.caixa(.15, d / 2 - .025, .20, w - .3, .05, .06, tom(ESC)); tampo(ob, 0, .0, w, d, .47, .055, MAD, 2)
@peca("mov_bau", .643, .386, .8)
def _(ob, w, d):
    h = .34; ob.mad.caixa(.02, .02, .03, w - .04, d - .04, h, tom(MAD), .02)
    for i in range(9):
        a, b = math.pi * i / 9, math.pi * (i + 1) / 9; r = d / 2 - .02; q = lambda t, k=1.: (d / 2 - math.cos(t) * r * k, .37 + math.sin(t) * r * .75 * k); (y0, z0), (y1, z1), (y2, z2), (y3, z3) = q(a), q(b), q(b, .8), q(a, .8); ob.mad.prisma([(.02, y0, z0), (.02, y1, z1), (.02, y2, z2), (.02, y3, z3)], (w - .04, 0, 0), tom(MAD, .14))
    for x in (.035, w - .065): ob.mad.prisma([(x, d / 2 - math.cos(math.pi * i / 12) * (d / 2 - .03), .36 + math.sin(math.pi * i / 12) * (d / 2 - .03) * .74) for i in range(13)], (.03, 0, 0), tom(MAD, .06))      # as pontas da tampa
    for x in (.05, w / 2 - .03, w - .11):
        ob.ferro.caixa(x, d - .03, .03, .06, .02, h, FE, .006); T_ = [(x + .03, d / 2 - math.cos(t) * (d / 2 - .01), .37 + math.sin(t) * (d / 2 - .01) * .76) for t in np.linspace(0, math.pi, 12)]
        for p, q in zip(T_, T_[1:]): ob.ferro.viga(p, q, .06, .014, FE, V(((0, 0, 1))), .003)
    ob.ouro.caixa(w / 2 - .05, d - .02, .28, .10, .03, .12, LATAO, .012); ob.ferro.caixa(w / 2 - .012, d + .008, .31, .024, .006, .05, (.02, .02, .02))
@peca("mov_armario", .9, .386, 2.05)
def _(ob, w, d):
    ob.mad.caixa(.0, .0, 0, w, d, .10, tom(ESC), .015); ob.mad.caixa(.03, .02, .10, w - .06, d - .06, 1.78, tom(MAD, .06), .015); ob.mad.caixa(-.02, -.0, 1.88, w + .04, d + .02, .07, tom(ESC), .02)
    for k in (0, 1):
        x = .05 + k * (w - .10) / 2; l = (w - .10) / 2 - .01; ob.mad.caixa(x, d - .05, .42, l, .035, 1.42, tom(MAD, .08), .012)
        for z, h in ((.50, .55), (1.13, .63)): ob.mad.caixa(x + .06, d - .02, z, l - .12, .018, h, tom(CLA, .06), .014)
        ob.ouro.bola((x + (l - .03 if k == 0 else .03), d + .0, 1.08), .02, LATAO, n=7)
        for z in (.55, 1.65): ob.ferro.caixa(x + (0 if k == 0 else l - .10), d - .014, z, .10, .012, .03, FE, .004)
    for k in (0, 1): gaveta(ob, .06 + k * (w - .10) / 2, d - .045, .15, (w - .12) / 2 - .01, .22)
@peca("mov_estante", 1.029, .289, 2.1)
def _(ob, w, d):
    ob.mad.caixa(0, 0, 0, w, .03, 2.0, tom(ESC, .05)); [ob.mad.caixa(x, 0, 0, .055, d, 2.02, tom(MAD), .012) for x in (0, w - .055)]; ob.mad.caixa(-.03, 0, 2.0, w + .06, d + .02, .07, tom(ESC), .02)
    for i in range(6):
        z = .06 + i * .385; ob.mad.caixa(.05, .02, z - .04, w - .10, d - .03, .04, tom(MAD), .008)
        if i < 5:
            if i == 2: livros_em_pe(ob, .07, w * .55, .07, z, .30); frasco(ob, w * .66, d * .6, z, .2); pote(ob, w * .83, d * .55, z, .08, .2)
            else: livros_em_pe(ob, .07, w - .08, .07, z, .31)
@peca("mov_prateleira", 1.286, .257, 1.95)
def _(ob, w, d):
    ob.mad.caixa(0, 0, 0, w, .025, 1.8, tom(ESC, .05)); [ob.mad.caixa(x, 0, 0, .05, d, 1.85, tom(MAD), .012) for x in (0, w - .05)]; ob.mad.caixa(-.02, 0, 1.83, w + .04, d + .01, .05, tom(ESC), .015)
    for i in range(4):
        z = .22 + i * .42; ob.mad.caixa(.04, .02, z - .035, w - .08, d - .03, .035, tom(MAD), .008); x = .13
        while x < w - .10: frasco(ob, x, d * .55, z, R.uniform(.17, .27)); x += R.uniform(.12, .16)
@peca("mov_cama", 1.35, .836, 1.05)
def _(ob, w, d):
    for x, h in ((0, .95), (w - .08, .55)):
        for y in (0, d - .08): ob.mad.caixa(x, y, 0, .08, .08, h, tom(ESC), .015); ob.mad.bola((x + .04, y + .04, h + .03), .05, tom(ESC), n=8)
        ob.mad.caixa(x + .015, .07, .22, .05, d - .14, h - .32, tom(MAD), .02)
    ob.mad.caixa(.07, .02, .20, w - .14, d - .04, .14, tom(MAD)); ob.pano.caixa(.08, .04, .32, w - .18, d - .08, .17, LINHO, .05)
    def lençol(u, v): x = .50 + (w - .62) * u; q = (v - .5) * 2; y = d / 2 + q * (d / 2 + .015); return (x, y, .515 + .018 * math.sin(u * 7 + v * 5) - max(0, abs(q) - .84) * 1.5)
    ob.pano.grade(lençol, 26, 30, VERM); ob.pano.grade(lambda u, v: V(lençol(.0 + u * .10, v)) + Z * .018, 4, 30, (.66, .60, .48))
    for y in (d * .30, d * .70): ob.pano.bola((.27, y, .56), .15, (.72, .67, .56), (.95, 1.15, .50), 12, .15)
@peca("mov_cama_rica", 1.6, 1.3, 2.4)
def _(ob, w, d):
    for x in (0, w - .09):
        for y in (0, d - .09): ob.mad.tubo([(x + .045, y + .045, z) for z in (0, .2, .5, .9, 1.5, 2.15)], [.06, .045, .055, .035, .045, .035], tom(ESC), 12); ob.ouro.bola((x + .045, y + .045, 2.2), .055, OURO, n=9)
    ob.mad.caixa(.02, .06, .2, .06, d - .12, 1.05, tom(ESC), .03); ob.mad.caixa(.05, .04, .20, w - .1, d - .08, .16, tom(ESC)); ob.pano.caixa(.09, .07, .35, w - .2, d - .14, .20, LINHO, .06)
    for x0, x1, y0, y1 in ((.0, w, .04, .05), (.04, .05, 0, d)): ob.pano.caixa(x0, y0, 2.0, x1 - x0, y1 - y0, .16, ROXO, .006)
    ob.pano.grade(lambda u, v: (.045 + .03 * math.sin(v * 40), d * (.02 + .30 * u) , 2.1 - 1.75 * v + 0 * u), 14, 30, ROXO); ob.pano.grade(lambda u, v: (.05 + .03 * math.sin(u * 30), .05 + .22 * u, 2.12 - 1.9 * v), 20, 8, ROXO)
    q_ = lambda u, v: (.55 + (w - .68) * u, d / 2 + (v - .5) * (d + .02), .57 + .02 * math.sin(u * 6 + v * 5) - max(0, abs(v - .5) * 2 - .86) * 1.9); ob.pano.grade(q_, 26, 34, ROXO); ob.pano.grade(lambda u, v: V(q_(u * .12, v)) + Z * .02, 4, 34, OURO)
    for y in (d * .27, d * .5, d * .73): ob.pano.bola((.30, y, .63), .17, (.74, .69, .58) if y != d * .5 else ROXO, (.8, 1.05, .55), 12, .12)
@peca("mov_beliche", 1.35, .75, 1.95)
def _(ob, w, d):
    for x in (0, w - .08):
        for y in (0, d - .08): ob.mad.caixa(x, y, 0, .08, .08, 1.75, tom(ESC), .015)
    for z, c in ((.28, AZUL), (1.12, AZUL)):
        ob.mad.caixa(.04, .02, z, w - .08, d - .04, .10, tom(MAD)); ob.pano.caixa(.09, .05, z + .09, w - .18, d - .10, .11, LINHO, .04); ob.pano.grade(lambda u, v: (.46 + (w - .57) * u, d / 2 + (v - .5) * (d - .04), z + .215 + .012 * math.sin(u * 8 + v * 6) - max(0, abs(v - .5) * 2 - .88) * 1.1), 20, 24, c); ob.pano.bola((.24, d / 2, z + .23), .14, (.70, .65, .55), (.8, 1.4, .45), 12, .12)
    ob.mad.caixa(0, d - .05, 1.40, w, .04, .07, tom(MAD))
    for i in range(5): ob.mad.caixa(w - .42, d - .0, .22 + i * .26, .30, .035, .04, tom(CLA), .01)
    for x in (w - .45, w - .13): ob.mad.caixa(x, d - .01, 0, .045, .05, 1.52, tom(MAD), .01)
@peca("mov_lareira", 1.286, .514, 2.6)
def _(ob, w, d):
    f = Face((0, d, 0), X, Y, w, 0, 1.12, [(w / 2 - .34, w / 2 + .34, 0, .74, True)]); fundo(ob, f, (.06, .055, .05)); pedras(ob, f, PED, (.14, .2), (.2, .42), .16, .03, .25)
    ob.pedra.caixa(0, 0, 0, w / 2 - .34, d - .1, 1.12, tom(PED)); ob.pedra.caixa(w / 2 + .34, 0, 0, w / 2 - .34, d - .1, 1.12, tom(PED)); ob.massa.caixa(.2, 0, 0, w - .4, .05, 1.1, (.03, .025, .02)); ob.massa.caixa(.2, 0, .85, w - .4, d - .12, .2, (.05, .045, .04)); arco_pedra(ob, f, w / 2 - .34, w / 2 + .34, .74, tuple(c * 1.15 for c in PED), .15, .05)
    ob.mad.caixa(-.05, -.0, 1.12, w + .10, d + .09, .09, tom(ESC), .02); g = Face((.22, d - .06, 1.2), X, Y, w - .44, 0, 1.35); pedras(ob, g, PED, (.14, .2), (.2, .36), .3, .03, .25); ob.pedra.caixa(.24, 0, 1.2, w - .48, d - .16, 1.34, tom(PED)); fogo(ob, w / 2, d * .55, .04, .42, 46); ob.pedra.caixa(.12, d, 0, w - .24, .12, .05, tom(PED), .02)
    vela(ob, .16, d * .6, 1.21); pote(ob, w - .2, d * .55, 1.21, .07, .18, AZUL); livro(ob, w - .50, d * .4, 1.21)
@peca("mov_fogao", .772, .514, 1.75)
def _(ob, w, d):
    f = Face((0, d, 0), X, Y, w, 0, .78, [(w / 2 - .2, w / 2 + .2, .08, .46, True)]); fundo(ob, f, (.05, .04, .035)); tijolos(ob, f, TIJ); g = Face((w, d, 0), -Y, X, d, 0, .78); tijolos(ob, g, TIJ); ob.pedra.caixa(-.02, -.0, .78, w + .04, d + .03, .06, (.12, .12, .125), .015); fogo(ob, w / 2, d * .7, .1, .26, 16)
    ob.ferro.tubo([(w * .34, d * .55, .84), (w * .34, d * .55, .88), (w * .34, d * .55, 1.06)], [.12, .17, .165], (.05, .05, .055), 20); ob.agua.tubo([(w * .34, d * .55, 1.03), (w * .34, d * .55, 1.04)], .15, (.30, .13, .04), 20); cabo(ob, (w * .34, d * .55, 1.0), (w * .55, d * .3, 1.22)); ob.ferro.tubo([(w * .8, d * .25, .84), (w * .8, d * .25, 1.7)], .085, (.055, .055, .06), 14)
@peca("mov_vaso", .386, .386, 1.1)
def _(ob, w, d):
    c = w / 2; pote(ob, c, c, 0, .17, .34, (.44, .18, .085)); 
    for i in range(16):
        a = i * 2.4; h = .75 - .35 * (i / 16); r = .10 + .22 * (i / 16); p0, p1 = V((c, c, .30)), V((c + math.cos(a) * r, c + math.sin(a) * r, .34 + h)); la = V((-math.sin(a), math.cos(a), 0)) * .055; k = 7
        ob.folha.grade(lambda u, v: p0.lerp(p1, u) + Z * (.10 * math.sin(u * 3.1)) + V((math.cos(a), math.sin(a), 0)) * .08 * u * u + la * (v - .5) * 2 * math.sin(min(.98, u + .06) * 3.1), k, 2, tom((.07, .19, .05), .3))
@peca("mov_quadro", 1.415, .129, 2.3)
def _(ob, w, d):
    for x in (0, w - .09): ob.mad.caixa(x, .02, 0, .09, .09, 2.0, tom(ESC), .015)
    ob.mad.caixa(.06, .03, .72, w - .12, .05, 1.12, tom(MAD, .06)); [ob.mad.caixa(.04, .02, z, w - .08, .09, .08, tom(ESC), .012) for z in (.68, 1.80)]
    for i in range(9): x, z = .14 + (i % 5) * .24 + R.uniform(-.02, .02), .84 + (i // 5) * .46 + R.uniform(-.03, .03); ob.pano.caixa(x, .082, z, .19, .008, .30, tom((.66, .58, .40), .12), .002); [ob.liso.caixa(x + .02, .091, z + .06 + k * .045, .13 * R.uniform(.6, 1), .002, .010, (.10, .07, .05), .0005) for k in range(5)]; ob.ouro.bola((x + .095, .095, z + .28), .012, VERM, n=5)
    for i in range(6): t = i / 6; ob.telha.caixa(-.06 + t * (w + .12), -.02, 1.96 - .0 * t, (w + .12) / 6 - .01, .18, .045, tom((.22, .07, .045), .2), .015)
@peca("mov_tapete_g", 2., 1.4, .1)
def _(ob, w, d):
    for k, (e, c) in enumerate(((0, VERM), (.09, OURO), (.12, AZUL), (.36, OURO), (.39, VERM))): ob.pano.caixa(e, e, .004 * k, w - 2 * e, d - 2 * e, .006, c, .002)
    for i in range(7): t = (i + .5) / 7; ob.pano.prisma([(.24 + t * (w - .48) - .07, .24, .022), (.24 + t * (w - .48), .17, .022), (.24 + t * (w - .48) + .07, .24, .022), (.24 + t * (w - .48), .31, .022)], (0, 0, .004), OURO); ob.pano.prisma([(.24 + t * (w - .48) - .07, d - .24, .022), (.24 + t * (w - .48), d - .31, .022), (.24 + t * (w - .48) + .07, d - .24, .022), (.24 + t * (w - .48), d - .17, .022)], (0, 0, .004), OURO)
    for i in range(int(d / .05)): [ob.pano.caixa(x, i * .05, 0, .05, .02, .006, LINHO, .002) for x in (-.05, w)]
@peca("mov_tapete_p", .9, .5, .1)
def _(ob, w, d):
    for k, (e, c) in enumerate(((0, VERM), (.05, OURO), (.07, VERDE), (.15, OURO), (.17, VERM))): ob.pano.caixa(e, e, .004 * k, w - 2 * e, d - 2 * e, .006, c, .002)
@peca("mov_pele_urso", 1.3, .9, .3)
def _(ob, w, d):
    c = (.13, .075, .042); q = [(.02, .30), (.12, .08), (.30, .14), (.55, .20), (.85, .16), (1.05, .02), (1.2, .06), (1.12, .26), (1.16, .45), (1.12, .64), (1.2, .84), (1.05, .88), (.85, .74), (.55, .70), (.30, .76), (.12, .82), (.02, .60)]; ob.palha.prisma([(x, y, 0) for x, y in q], (0, 0, .03), c); ob.palha.bola((.10, .45, .10), .15, c, (1.1, 1, .75), 12, .2); ob.palha.bola((-.04, .45, .07), .07, (.20, .13, .08), (1.1, .9, .8), 9); [ob.palha.bola((.16, y, .19), .045, c, n=7) for y in (.35, .55)]
@peca("mov_penteadeira", 1., .45, 1.7)
def _(ob, w, d):
    pes(ob, .03, .03, w - .03, d - .03, .5); ob.mad.caixa(0, 0, .48, w, d, .24, tom(MAD), .015); [gaveta(ob, .05 + k * .31, d - .01, .52, .28, .16) for k in range(3)]; tampo(ob, -.02, -.0, w + .02, d + .02, .76); c = w / 2; ob.mad.tubo([(c, .06, 1.22), (c, .09, 1.22)], .34, tom(ESC), 30); ob.ouro.tubo([(c, .085, 1.22), (c, .10, 1.22)], .315, OURO, 30); ob.agua.tubo([(c, .10, 1.22), (c, .108, 1.22)], .285, (.45, .55, .62), 30); vela(ob, .12, d * .5, .76, .16); frasco(ob, .80, d * .4, .76, .15); frasco(ob, .90, d * .55, .76, .11); livro(ob, .30, d * .4, .76)
@peca("mov_sofa", 1.6, .65, 1.05)
def _(ob, w, d):
    ob.mad.caixa(0, 0, .08, w, d, .16, tom(ESC), .02); pes(ob, .03, .03, w - .03, d - .03, .1); ob.pano.caixa(.05, .0, .22, w - .10, .18, .72, VERM, .06); [ob.pano.caixa(x, .02, .22, .17, d - .04, .42, VERM, .06) for x in (0, w - .17)]; [ob.pano.caixa(.18 + k * (w - .36) / 2, .16, .24, (w - .38) / 2, d - .18, .20, tuple(c * 1.15 for c in VERM), .05) for k in (0, 1)]; ob.pano.bola((.34, .27, .58), .16, OURO, (1, .5, 1), 10, .1); ob.pano.bola((w - .34, .27, .58), .16, OURO, (1, .5, 1), 10, .1); ob.mad.caixa(.03, .02, .93, w - .06, .10, .05, tom(ESC), .02)
@peca("mov_banheira", 1.35, .7, .85)
def _(ob, w, d):
    n = 26; q = [(w / 2 + math.cos(i * math.tau / n) * (w / 2 - .04), d / 2 + math.sin(i * math.tau / n) * (d / 2 - .04)) for i in range(n)]
    for (x0, y0), (x1, y1) in zip(q, q[1:] + q[:1]): a, b = V((x0, y0, .04)), V((x1, y1, .04)); nn = V((x0 + x1 - w, y0 + y1 - d, 0)).normalized(); ob.mad.bloco(a, b - a, nn * -.045, Z * .56, tom(CLA, .15), .008)
    for z in (.14, .44): ob.ouro.tubo([(w / 2 + math.cos(i * math.tau / 40) * (w / 2 - .03), d / 2 + math.sin(i * math.tau / 40) * (d / 2 - .03), z) for i in range(41)], .02, LATAO, 6)
    ob.agua.prisma([(x * .92 + w * .04, y * .92 + d * .04, .46) for x, y in q], (0, 0, .01), (.32, .46, .50)); [ob.liso.bola((w / 2 + R.gauss(0, .24), d / 2 + R.gauss(0, .11), .48), R.uniform(.03, .08), (.85, .88, .90), (1, 1, .6), 8) for i in range(26)]; ob.pano.grade(lambda u, v: (w - .30 + .22 * u, d - .04 + .02 * math.sin(u * 9), .64 - .4 * v), 8, 5, LINHO)
@peca("mov_lenha", .9, .4, .9)
def _(ob, w, d):
    for r in range(5):
        for i in range(6 - r % 2): x = .08 + (i + .5 * (r % 2)) * .148; z = .075 + r * .128; rr = R.uniform(.062, .074); ob.mad.tubo([(x, .02, z), (x, d + R.uniform(-.02, .04), z)], rr, tom((.17, .10, .055), .2), 10); ob.mad.tubo([(x, d + .035, z), (x, d + .046, z)], rr * .9, tom((.45, .29, .15), .1), 10)
    [ob.mad.caixa(x, d * .4, 0, .05, .06, .82, tom(ESC)) for x in (-.03, w - .04)]
@peca("mov_barril", .42, .42, .95)
def _(ob, w, d): barril(ob, w / 2, d / 2, 0, .29, .82)
@peca("mov_barris", 1.3, .6, 1.5)
def _(ob, w, d):
    for x in (.05, w / 2 - .05, w - .15): ob.mad.caixa(x, .02, 0, .10, d - .04, .14, tom(ESC))
    for x, z in ((.34, .42), (.96, .42), (.65, .95)):
        barril(ob, x, d / 2, z - .29 if False else z, .28, d - .02, (.24, .13, .065), deitado=Y) if False else None; n = 9; pf = [(t / n, .235 + .055 * math.sin(math.pi * t / n)) for t in range(n + 1)]; ob.mad.tubo([(x, .02 + (d - .04) * a, z) for a, _ in pf], [b for _, b in pf], tom((.24, .13, .065), .1), 26)
        for a in (.10, .32, .68, .90): b = .240 + .055 * math.sin(math.pi * a); ob.ferro.tubo([(x, .02 + (d - .04) * a - .018, z), (x, .02 + (d - .04) * a + .018, z)], b, FE, 26)
        for k in range(5): yy = -.17 + k * .085; h = math.sqrt(max(.21 ** 2 - (abs(yy) + .02) ** 2, .0001)); ob.mad.caixa(x + yy - .04, d - .03, z - h, .078, .02, 2 * h, tom((.30, .17, .085), .12), .006)
        ob.ouro.tubo([(x, d, z - .11), (x, d + .08, z - .11)], .018, LATAO, 8); ob.ouro.caixa(x - .012, d + .045, z - .12, .024, .024, .08, LATAO, .004)
@peca("mov_caixotes", .95, .8, 1.25)
def _(ob, w, d): caixote(ob, .28, .30, 0, .5, .05); caixote(ob, .72, .26, 0, .4, -.2); caixote(ob, .36, .30, .5, .40, .3); caixote(ob, .72, .62, 0, .34, .15); cesto(ob, .28, .66, 0, .15, .18); [ob.liso.bola((.28 + R.gauss(0, .05), .66 + R.gauss(0, .05), .19), .045, tom((.52, .08, .03), .25), n=7) for _ in range(9)]
@peca("mov_sacos", .95, .7, .95)
def _(ob, w, d):
    for x, y, z, r in ((.2, .2, 0, .19), (.52, .18, 0, .20), (.80, .24, 0, .17), (.34, .20, .36, .18), (.66, .2, .34, .17), (.34, .52, 0, .17)): saco(ob, x, y, z, r, tom((.42, .33, .20), .12))
    x, y = .70, .54; ob.pano.tubo([(x, y, 0), (x, y, .10), (x, y, .24), (x, y, .29), (x, y, .27)], [.13, .17, .155, .17, .14], (.42, .33, .20), 16, False); ob.palha.bola((x, y, .25), .14, (.62, .42, .13), (1, 1, .4), 12, .2)
@peca("mov_varal_p", 1.5, .3, 1.8)
def _(ob, w, d):
    for x in (.04, w - .04): ob.mad.tubo([(x, d * .5, 0), (x, d * .5, 1.7)], .03, tom(ESC), 8); ob.mad.caixa(x - .04, .02, 0, .08, d - .04, .05, tom(ESC))
    L_ = lambda u: V((.04 + (w - .08) * u, d * .5, 1.66 - .10 * math.sin(u * 3.14))); ob.pano.tubo([L_(i / 12) for i in range(13)], .008, LINHO, 5)
    for u0, u1, h, c in ((.05, .27, .75, LINHO), (.31, .45, .55, VERM), (.49, .74, .95, AZUL), (.79, .95, .6, (.62, .50, .20))): ob.pano.grade(lambda a, b: L_(u0 + (u1 - u0) * a) + V((0, .02 * math.sin(a * 11) * (b + .2), -h * b)), 14, 8, c)
@peca("mov_balcao_x", 2.186, .579, 1.35)
def _(ob, w, d): balcao(ob, w, d); livro(ob, w * .42, d * .3, 1.0, .28, .2, .05); vela(ob, w * .1, d * .4, 1.0); [ob.ouro.tubo([(w * .62 + .05 * i, d * .5 + .03 * (i % 2), 1.0), (w * .62 + .05 * i, d * .5 + .03 * (i % 2), 1.01 + .012 * (i % 3 + 1))], .022, OURO, 10) for i in range(5)]; balanca(ob, w * .8, d * .45, 1.0)
def balcao(ob, w, d, cor=MAD):
    ob.mad.caixa(.03, .05, .0, w - .06, d - .1, .08, tom(ESC)); f = Face((.02, d - .03, 0), X, Y, w - .04, .06, .92); n = max(3, round(w / .55)); q = (w - .04) / n; ob.mad.caixa(.02, .02, .05, w - .04, d - .07, .87, tom(cor, .05))
    for i in range(n): x = .02 + i * q; ob.mad.caixa(x + .05, d - .055, .14, q - .10, .03, .70, tom(CLA, .08), .018); ob.mad.caixa(x - .025, d - .06, .05, .05, .05, .88, tom(ESC), .01)
    for i in range(2): ob.mad.caixa(w - .055, .06 + i * (d - .1) / 2, .14, .04, (d - .16) / 2, .70, tom(CLA, .08), .018)
    tampo(ob, -.03, -.02, w + .03, d + .05, 1.0, .06, cor, 4)
def balanca(ob, x, y, z):
    ob.ouro.tubo([(x, y, z), (x, y, z + .02), (x, y, z + .04), (x, y, z + .34)], [.08, .07, .014, .012], LATAO, 14); ob.ouro.tubo([(x - .17, y, z + .33), (x, y, z + .35), (x + .17, y, z + .33)], .010, LATAO, 7)
    for s in (-1, 1): ob.ouro.tubo([(x + s * .17, y, z + .12), (x + s * .17, y, z + .135)], [.05, .075], LATAO, 16); [ob.ouro.tubo([(x + s * .17, y, z + .33), (x + s * .17 + k * .07, y, z + .135)], .003, LATAO, 4) for k in (-1, 1)]
@peca("mov_balcao_y", .579, 2.186, 1.35)
def _(ob, w, d):
    ob.mad.caixa(.02, .02, 0, w - .06, d - .04, .92, tom(MAD, .05)); n = 4; q = (d - .04) / n
    for i in range(n): y = .02 + i * q; ob.mad.caixa(w - .055, y + .05, .14, .03, q - .10, .70, tom(CLA, .08), .018); ob.mad.caixa(w - .06, y - .025, .05, .05, .05, .88, tom(ESC), .01)
    ob.mad.caixa(.06, d - .055, .14, w - .16, .03, .70, tom(CLA, .08), .018)
    for i in range(4): ob.mad.caixa(-.02 + i * (w + .06) / 4, -.03, .94, (w + .06) / 4 - .004, d + .06, .06, tom(MAD, .16), .008)
    vela(ob, w * .4, .2, 1.0); livro(ob, w * .3, .55, 1.0, .2, .28); [ob.pano.tubo([(w * .2, 1.0 + i * .13, 1.055), (w * .85, 1.0 + i * .13, 1.055)], .055, c, 12) for i, c in enumerate((VERM, AZUL, LINHO, VERDE))]; frasco(ob, w * .4, 1.75, 1.0, .22); frasco(ob, w * .6, 1.92, 1.0, .18)


exec(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "moveis_oficio.py"), encoding="utf8").read())

if __name__ == "__main__":
    import time; sai, quais = sys.argv[sys.argv.index("--") + 1:][:2]; os.makedirs(sai, exist_ok=True); A = {}
    for nome, (f, w, d, topo) in P.items():
        if not any(q == "tudo" or nome == q or (q.endswith("*") and nome.startswith(q[:-1])) for q in quais.split(",")) or (os.path.exists(f"{sai}/{nome}.json") and not os.environ.get("REFAZ")): continue
        t0 = time.time(); limpa(); ob = Obra(sum(map(ord, nome)) % 997)
        if os.environ.get("NUCLEOS"): bpy.context.scene.render.threads_mode = "FIXED"; bpy.context.scene.render.threads = int(os.environ["NUCLEOS"])
        try: f(ob, m(w), m(d)); a = tira_foto(ob, f"{sai}/{nome}.png", w, d, topo, 2., amostras=int(os.environ.get("AMO", 48)), margem=(.35, .35, .15), sol=2.7)
        except Exception as e:
            import traceback; print("ERRO", nome, repr(e), traceback.extract_tb(e.__traceback__)[-1].lineno, flush=True); continue
        json.dump({"ancora": a, "tam": [w, d]}, open(f"{sai}/{nome}.json", "w")); print("PECA", nome, round(time.time() - t0, 1), "s", flush=True)
