"""Muralhas, torres, portões e as peças das ruas da cidade medieval, no mesmo estilo das casas (base.py).
blender -b --factory-startup --python pecas.py -- <pasta> <peças|todas> [refazer]
Cada peça vira <nome>.png + <nome>.json {"ancora": [x, y], "ocupa": [x, y, largura, fundo]} (tiles, a partir do canto)."""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from base import *
from predios import PEDRA, PEDRA_C, CARV, PALHA, FLOR

MURO = (.27, .255, .225)
ARD = (.055, .075, .115)
FERRO = (.07, .065, .07)
LISTRAS = {"vermelho": ((.42, .035, .035), (.72, .62, .46)), "azul": ((.035, .11, .30), (.70, .64, .50)), "verde": ((.05, .20, .07), (.72, .64, .44)), "roxo": ((.17, .05, .28), (.68, .56, .36)), "ocre": ((.55, .30, .05), (.74, .66, .48))}


class Peca:
    def __init__(s, w, h, semente):
        limpa(); s.ob = Obra(semente); s.w, s.h, s.L, s.D = w, h, m(w), m(h); s.topo = 1.; s.ocupa = [0, 0, w, h]; s.sombra = True; s.margem = (.6, .6, .3)


# ================================================================== muralha
def chama(ob, p, h):
    """Fogo de tocha: línguas pontudas, laranja por fora e amarelas no meio."""
    for i in range(7):
        a = i * 2.4; r = .055 * (i > 0) * h / .34; q = p + V((math.cos(a) * r * 1.3, math.sin(a) * r * 1.3, 0)); k = h * (1.15 if i == 0 else R.uniform(.5, .85)); g = V((R.uniform(-.05, .05), R.uniform(-.05, .05), 0)); ob.brilho.tubo([q + g * (t * t * 1.6) + Z * k * t for t in (0, .18, .4, .65, .85, 1)], [.05 * h / .34 * w for w in (.8, 1.35, 1.25, .8, .4, .02)], (.30, .15, .02) if i == 0 else (.26, .055, .006), 8)


ALT = 4.3
def _muro(w, h, semente, seteira=(), hera_=False, frente=True):
    p = Peca(w, h, semente); ob = p.ob; L, D = p.L, p.D; p.sombra = False
    f = Face((0, D, 0), X, Y, L, 0, ALT, [(u - .10, u + .10, 1.7, 2.9, False) for u in (seteira if w >= h else ())]); l = Face((L, 0, 0), Y, X, D, 0, ALT, [(u - .10, u + .10, 1.7, 2.9, False) for u in (seteira if h > w else ())])
    for q in (f, l):
        pedras(ob, q, MURO, (.28, .46), (.45, .95), musgo=.10, torto=.016)
        b = Face(q.o + q.n * .10, q.u, q.n, q.w, 0, .62); pedras(ob, b, tuple(c * .82 for c in MURO), (.30, .32), (.6, 1.1), .16, .05, musgo=.30)          # pé mais largo
        ob.pedra.bloco(q.p(0, ALT - .22, .0), q.u * q.w, q.n * .16, Z * .20, tom(PEDRA_C, .1), .03)
        for i in range(int(q.w / .52)): ob.pedra.bloco(q.p(.12 + i * .52, ALT - .46, 0), q.u * .24, q.n * .13, Z * .25, tom(MURO, .15), .03)
        for (u0, u1, z0, z1, _) in q.vaos:
            ob.massa.bloco(q.p(u0 - .02, z0, -.30), q.u * .24, q.n * .10, Z * (z1 - z0), (.006, .006, .008)); [ob.pedra.bloco(q.p(u0 - .16 + s * .32, z0 - .05, -.05), q.u * .14, q.n * .14, Z * (z1 - z0 + .1), tom(PEDRA_C, .1), .02) for s in (0, 1)]; ob.pedra.bloco(q.p(u0 - .2, z1, -.05), q.u * .6, q.n * .15, Z * .16, tom(PEDRA_C, .1), .02)
    for i in range(int(math.ceil(L / .62))):                       # caminho de ronda
        for j in range(int(math.ceil(D / .62))): ob.pedra.bloco((i * L / math.ceil(L / .62) + .01, j * D / math.ceil(D / .62) + .01, ALT - .06), (L / math.ceil(L / .62) - .02, 0, 0), (0, D / math.ceil(D / .62) - .02, 0), Z * .10, tom(tuple(c * .8 for c in MURO), .18), .015)
    if hera_:
        q = f if w >= h else l; hera(ob, q, .3, q.w - .5, 0, 3.4, 1500, semente)
    p.topo = ALT + .9; return p, f, l


def _merloes(ob, o, u, n, comp, z=ALT, cor=MURO, k=2):
    """Ameias numa corrida reta: k por segmento, com o vão meio em cada ponta para emendar com o segmento vizinho."""
    for i in range(k):
        c = comp * (i + .5) / k; w = comp / k * .56; o_ = V(o) + u * (c - w / 2); ob.pedra.bloco(o_ + Z * z, u * w, n * .42, Z * .62, tom(cor, .13, .05), .035, .008); ob.pedra.bloco(o_ - u * .05 - n * .05 + Z * (z + .62), u * (w + .10), n * .52, Z * .11, tom(PEDRA_C, .12), .03)
    ob.pedra.bloco(V(o) + Z * (z), u * comp, n * .40, Z * .20, tom(cor, .1), .02)


def _muralha_x(s, sete, he=False):
    p, f, l = _muro(2, 1, s, sete, he); _merloes(p.ob, (0, .0, 0), X, Y, p.L); _merloes(p.ob, (0, p.D - .42, 0), X, Y, p.L); return p
def _muralha_y(s, sete, he=False):
    p, f, l = _muro(1, 2, s, sete, he); _merloes(p.ob, (0, 0, 0), Y, X, p.D); _merloes(p.ob, (p.L - .42, 0, 0), Y, X, p.D); return p
def muralha_x(): return _muralha_x(3, (1.55,))
def muralha_x2(): return _muralha_x(5, ())
def muralha_x3(): return _muralha_x(9, (), True)
def muralha_y(): return _muralha_y(4, (1.55,))
def muralha_y2(): return _muralha_y(6, ())
def muralha_y3(): return _muralha_y(10, (), True)
def muralha_quina():
    p, f, l = _muro(1, 1, 8); ob = p.ob
    for o, u, n in (((0, 0, 0), X, Y), ((0, p.D - .42, 0), X, Y), ((0, 0, 0), Y, X), ((p.L - .42, 0, 0), Y, X)): _merloes(ob, o, u, n, p.L, k=1)
    return p


def _bandeira(ob, x, y, z, cor, simb=None, alt=2.6):
    ob.mad.tubo([(x, y, z), (x, y, z + alt)], [.05, .035], (.14, .08, .04), 8); ob.ouro.bola((x, y, z + alt), .08, (.8, .55, .18)); d = V((.94, -.34, 0))
    F = lambda a, b: V((x, y, z + alt - .12)) + d * (1.7 * a) + V((.34, .94, 0)) * (.13 * math.sin(a * 7.) * a) - Z * (.95 * b * (1 - .35 * a) + .10 * math.sin(a * 5) + .25 * a)
    ob.pano.grade(F, 20, 10, lambda a, b: (.75, .55, .18) if b < .09 or b > .91 else cor)


def _torre(r, alt, tel, cor_t, semente, bandeira, ameia=False):
    p = Peca(3, 3, semente); ob = p.ob; c = (p.L / 2, p.D / 2); p.sombra = False; torre_redonda(ob, c, r, 0, alt, MURO, [(90, 2.2, .42, 1.3), (0, 2.2, .42, 1.3), (45, alt - 2.4, .62, 1.25), (112, alt - 2.4, .62, 1.25), (-22, alt - 2.4, .62, 1.25)], musgo=.10)
    torre_redonda(ob, c, r + .13, 0, .7, tuple(q * .82 for q in MURO), musgo=.3)
    for i in range(34):                                           # mísulas e a coroa que avança
        a = i * math.tau / 34; d = V((math.cos(a), math.sin(a), 0))
        if d.x + d.y < -.6: continue
        t = V((-d.y, d.x, 0)); ob.pedra.bloco(V((*c, alt - .55)) + d * (r - .1) - t * .13, t * .26, d * .42, Z * .42, tom(MURO, .15), .03)
    torre_redonda(ob, c, r + .28, alt - .15, alt + (.55 if ameia else .35), MURO)
    if ameia:
        ob.pedra.tubo([(*c, alt + .1), (*c, alt + .18)], r + .1, tom(MURO), 40)
        for i in range(14):
            a = i * math.tau / 14; d = V((math.cos(a), math.sin(a), 0)); t = V((-d.y, d.x, 0)); ob.pedra.bloco(V((*c, alt + .5)) + d * (r - .12) - t * .33, t * .66, d * .42, Z * .75, tom(MURO, .13), .035, .008); ob.pedra.bloco(V((*c, alt + 1.25)) + d * (r - .17) - t * .38, t * .76, d * .52, Z * .11, tom(PEDRA_C, .12), .03)
        torre_redonda(ob, c, r * .55, alt, alt + 1.5, MURO, [(45, alt + .3, .5, .9)]); cone(ob, c, r * .55, alt + 1.5, tel, "bico", cor_t, .06); topo = alt + 1.5 + tel
    else: cone(ob, c, r + .28, alt + .35, tel, "bico", cor_t, .07, e=.42); topo = alt + .35 + tel
    _bandeira(ob, *c, topo - .2, bandeira); p.topo = topo + 2.6
    for g in (90, 0): a = math.radians(g + 28 * (1 if g == 0 else -1)); d = V((math.cos(a), math.sin(a), 0)); lanterna(ob, V((*c, 3.)) + d * r, d)
    p.margem = (.5, .5, .3); return p


def torre_cidade(): return _torre(2.3, 6.6, 4.2, ARD, 21, (.05, .10, .34))
def torre_castelo(): return _torre(2.3, 8.2, 3.2, (.20, .045, .04), 23, (.42, .03, .04), True)


VAO, MOLA, CUME = m(4), 2.35, 3.55                                # vão do portão (igual a LEAF_H e ARCO em gate.gd)
def _arco_portao(eixo, semente):
    p = Peca(4, 1, semente) if eixo == "x" else Peca(1, 4, semente); ob = p.ob; p.sombra = False; esp = m(1); al = ALT + .55
    u, n = (X, Y) if eixo == "x" else (Y, X); meia = VAO / 2; curva = lambda q: MOLA + (CUME - MOLA) * math.sqrt(max(0, 1 - ((q - meia) / meia) ** 2)); inv = lambda z: meia * math.sqrt(max(0, 1 - ((z - MOLA) / (CUME - MOLA)) ** 2))
    o = n * esp
    for a, b, lim in ((MOLA, CUME, lambda z: (0, meia - inv(z))), (MOLA, CUME, lambda z: (meia + inv(z), VAO)), (CUME, al, None)): pedras(ob, Face(o, u, n, VAO, a, b, (), lim), MURO, (.22, .32), (.4, .8), musgo=.06)
    k = 23
    for i in range(k):                                            # aduelas do arco
        t0, t1 = math.pi * i / k, math.pi * (i + 1) / k; P = lambda t, e: o + u * (meia - math.cos(t) * (meia + e * .6)) + Z * (MOLA + math.sin(t) * (CUME - MOLA + e))
        ob.pedra.prisma([P(t0 + .008, 0) - n * .25, P(t1 - .008, 0) - n * .25, P(t1 - .008, .38) - n * .25, P(t0 + .008, .38) - n * .25], n * (.40 if i != k // 2 else .5), tom(PEDRA_C, .16))
    for i in range(10): t = math.pi * (i + .5) / 10; ob.massa.bloco(o - n * esp + u * min(meia - math.cos(t) * meia, VAO - .45) + Z * (MOLA + math.sin(t) * (CUME - MOLA)), u * .4, n * (esp - .3), Z * .1, (.05, .048, .045))
    lado = Face(u * VAO, n, u, esp, MOLA, al); pedras(ob, lado, MURO)
    for i in range(10): ob.pedra.bloco(u * (VAO * i / 10 + .01) + Z * (al - .06), u * (VAO / 10 - .02), n * esp, Z * .10, tom(tuple(c * .8 for c in MURO), .18), .015)
    ob.pedra.bloco(o + Z * (al - .22), u * VAO, n * .16, Z * .20, tom(PEDRA_C, .1), .03); [ob.pedra.bloco(o + u * (.12 + i * .52) + Z * (al - .46), u * .24, n * .13, Z * .25, tom(MURO, .15), .03) for i in range(int(VAO / .52))]
    _merloes(ob, (0, 0, 0), u, n, VAO, al, k=4); _merloes(ob, n * (esp - .42), u, n, VAO, al, k=4)
    f = Face(o, u, n, VAO, 0, 3); escudo = [(-1, 1), (1, 1), (1, .0), (.62, -.68), (0, -1.12), (-.62, -.68), (-1, .0)]; z = al - .15
    ob.mad.prisma([f.p(meia + x * .62, z + y * .62, .16) for x, y in escudo], n * .10, (.05, .10, .34)); emblema(ob, f, meia, z + .02, .42, "coroa", .27)
    for s in (.9, VAO - .9): lanterna(ob, f.p(s, 3.7, .05), n)
    p.topo = al + .9; return p
def portao_arco_x(): return _arco_portao("x", 31)
def portao_arco_y(): return _arco_portao("y", 33)


def _folha_porta(ob, w, h, r, cor, ferro=FERRO, n=6, cravos=True, alca=True, faixas=(.16, .62)):
    """Folha de porta vista de frente, no plano x-z (textura chapada)."""
    f = Face((0, 0, 0), X, Y, w, 0, h)
    for i in range(n): ob.mad.bloco(f.p(w * i / n + .008, 0, -.08), X * (w / n - .016), Y * .08, Z * h, tom(cor, .22, .06), .012)
    for z in faixas:
        z *= h; ob.ferro.bloco(f.p(0, z, 0), X * w * .96, Y * .025, Z * .13, ferro, .01)
        for i in range(max(3, n)): ob.ferro.bola(f.p(w * (i + .5) / max(3, n), z + .065, .035), .032, tuple(c * 1.8 for c in ferro), n=6)
    if alca: ob.ferro.tubo([f.p(w * .84 + math.cos(a) * .085, h * .42 + math.sin(a) * .11, .06) for a in [i * math.tau / 16 for i in range(17)]], .018, (.45, .33, .13), 8)


def _chapada(nome, w, h, faz):
    """Fotografa de frente (textura), w x h metros."""
    limpa(); ob = Obra(hash(nome) % 97 if False else len(nome) * 7); faz(ob); return ob, w, h
CHAPADAS = {"portao_folha": (VAO / 2, 3.55, lambda ob: _folha_porta(ob, VAO / 2, 3.55, 0, (.15, .085, .045), n=9, faixas=(.08, .36, .64)))}
for _n, _c in (("carvalho", (.17, .095, .045)), ("azul", (.045, .11, .19)), ("verde", (.05, .13, .06)), ("vinho", (.21, .035, .045)), ("escura", (.065, .05, .045)), ("roxa", (.13, .05, .20)), ("clara", (.33, .21, .11))): CHAPADAS["porta_" + _n] = (m(1.7), 2.7, lambda ob, c=_c: _folha_porta(ob, m(1.7), 2.7, 0, c))


# ================================================================== feira
def _barraca(semente, listra, enche, w=2.1, h=1.5):
    p = Peca(w, h, semente); ob = p.ob; L, D = p.L, p.D; c1, c2 = LISTRAS[listra]
    for x in (.12, L - .12):
        for y, z in ((.15, 2.75), (D - .55, 2.35)): ob.mad.viga((x, y, 0), (x, y, z), .09, .09, tom((.20, .12, .06)))
    ob.mad.viga((.05, .15, 2.72), (L - .05, .15, 2.72), .08, .08, (.18, .11, .055)); ob.mad.viga((.05, D - .55, 2.32), (L - .05, D - .55, 2.32), .08, .08, (.18, .11, .055)); n = 9
    for i in range(n):
        c = c1 if i % 2 == 0 else c2; a = L * i / n; b = L / n
        ob.pano.grade(lambda q, r_: V((a + b * r_, -.10 + (D - .15) * q, 2.86 - .52 * q - .09 * math.sin(math.pi * q) + .02 * math.sin(r_ * math.pi))), 12, 4, c); ob.pano.grade(lambda q, r_: V((a + b * r_, D - .24, 2.34 - q * (.16 + .12 * math.sin(math.pi * r_)))), 5, 8, tuple(k * .85 for k in c))
        ob.pano.grade(lambda q, r_: V((L + .01, -.10 + (D - .15) * r_, 2.86 - .52 * r_ - .09 * math.sin(math.pi * r_) - q * .22)), 3, 10, tuple(k * .8 for k in c1))
    y0 = D * .42; ob.mad.caixa(.10, y0, .10, L - .20, D - y0 - .35, .75, (.13, .08, .04), .02)          # balcão de tábuas
    tabuas(ob, Face((.08, D - .34, 0), X, Y, L - .16, .05, .90), (.27, .165, .085), .21); tabuas(ob, Face((L - .09, y0, 0), Y, X, D - y0 - .35, .05, .90), (.25, .15, .08), .21); ob.mad.caixa(.02, y0 - .04, .90, L - .04, D - y0 - .24, .07, tom((.31, .20, .11)), .02)
    enche(ob, L, D, y0, .97); p.topo = 2.9; p.ocupa = [.05, .2, w - .1, h - .45]; return p


def _bandeja(ob, x, y, z, w, d, cor, r=.07, n=26):
    ob.mad.caixa(x, y, z, w, d, .05, tom((.24, .15, .08)), .008); [ob.mad.caixa(*q, .14, tom((.26, .16, .085)), .008) for q in ((x, y + d - .03, z, w, .03), (x + w - .03, y, z, .03, d), (x, y, z, .03, d))]
    for i in range(n): ob.liso.bola((x + .05 + R.random() * (w - .1), y + .05 + R.random() * (d - .1), z + .08 + R.random() * .10), r * R.uniform(.85, 1.1), tom(R.choice(cor) if isinstance(cor, list) else cor, .18), n=6)


def _frutas(ob, L, D, y0, z):
    for i, c in enumerate(((.50, .03, .02), (.65, .30, .02), (.22, .38, .05), (.55, .45, .06), (.22, .04, .20))): _bandeja(ob, .10 + i * (L - .2) / 5, y0 + .02 + .02 * i % 2, z, (L - .2) / 5 - .05, D - y0 - .42, c)
    for i in range(4): ob.liso.bola((.45 + i * .42, D - .02, .25), .23, tom((.55, .20, .02), .12), (1, 1, .75), 10, .12)
    caixote(ob, L - .5, D + .12, 0, .5, .1); _bandeja(ob, L - .74, D - .12, .5, .46, .46, (.50, .03, .02))
def barraca_frutas(): return _barraca(41, "vermelho", _frutas)


def _peixe(ob, p, a, s, cor=(.38, .45, .50)):
    d = V((math.cos(a), math.sin(a), 0)); q = V((-d.y, d.x, 0)); p = V(p); ob.liso.tubo([p - d * .24 * s, p - d * .16 * s, p, p + d * .15 * s, p + d * .22 * s], [.02 * s, .055 * s, .07 * s, .035 * s, .015 * s], tom(cor, .2), 9); ob.liso.prisma([p + d * .20 * s, p + d * .33 * s + q * .09 * s, p + d * .29 * s, p + d * .33 * s - q * .09 * s], Z * .02, tom(cor, .2))
def _peixes(ob, L, D, y0, z):
    for i in range(3): x = .12 + i * (L - .24) / 3; ob.mad.caixa(x, y0 + .02, z, (L - .24) / 3 - .06, D - y0 - .44, .06, (.20, .13, .08), .01); [_peixe(ob, (x + .16 + .24 * (k % 3), y0 + .22 + .30 * (k // 3), z + .10 + .03 * (k % 2)), .8 + R.uniform(-.3, .3), 1.0, R.choice([(.38, .45, .50), (.55, .28, .16), (.30, .38, .28)])) for k in range(8)]
    for i in range(5): _peixe(ob, (.35 + i * .52, D - .58, 1.85), 0., .01) ; ob.liso.tubo([(.35 + i * .52, D - .50, 2.25), (.35 + i * .52, D - .50, 2.1), (.35 + i * .52, D - .50, 1.85), (.35 + i * .52, D - .50, 1.62), (.35 + i * .52, D - .50, 1.5)], [.01, .05, .075, .04, .07], tom((.40, .45, .48), .15), 9)
    barril(ob, .3, D + .08); barril(ob, .95, D + .10, cor=(.17, .12, .08))
def barraca_peixe(): return _barraca(43, "azul", _peixes)


def _tecidos(ob, L, D, y0, z):
    for i in range(9): c = R.choice([(.45, .03, .06), (.04, .12, .36), (.62, .42, .08), (.05, .26, .12), (.28, .06, .34), (.70, .62, .48)]); ob.pano.tubo([(.28 + i * .30, y0 + .05, z + .10), (.28 + i * .30, D - .42, z + .10)], .11, tom(c, .1), 14)
    for i in range(6): c = R.choice([(.45, .03, .06), (.04, .12, .36), (.62, .42, .08), (.05, .26, .12)]); ob.pano.tubo([(.42 + i * .36, y0 + .08, z + .29), (.42 + i * .36, D - .46, z + .29)], .105, tom(c, .1), 14)
    for i, c in enumerate(((.35, .04, .07), (.04, .11, .28), (.52, .34, .07))): x = .35 + i * .98; ob.pano.grade(lambda q, r_: V((x + .70 * r_, D - .50 + .03 * math.sin(r_ * 14), 2.25 - .62 * q)), 10, 18, c)
def barraca_tecidos(): return _barraca(47, "ocre", _tecidos)


def _pocoes(ob, L, D, y0, z):
    for i in range(17):
        x, y = .22 + (i % 9) * (L - .4) / 9, y0 + .15 + .32 * (i // 9); c = R.choice([(.75, .04, .06), (.06, .25, .85), (.10, .65, .18), (.55, .10, .75), (.85, .55, .05)]); h = R.uniform(.16, .26)
        ob.liso.tubo([(x, y, z), (x, y, z + .02), (x, y, z + h * .45), (x, y, z + h * .8), (x, y, z + h * 1.25)], [.07, .095, .10, .035, .035], tuple(k * .9 for k in c), 12); ob.brilho.bola((x, y, z + h * .35), .06, tuple(k * .25 for k in c), n=6); ob.mad.tubo([(x, y, z + h * 1.25), (x, y, z + h * 1.42)], .03, (.35, .22, .12), 8)
    for i in range(5): x = .4 + i * .52; ob.ferro.tubo([(x, D - .52, 2.3), (x, D - .52, 2.05)], .008, FERRO, 5); moita(ob, x, D - .52, .13, 50, (.10, .20, .06), (.4, .12, .45), 1.86)
    ob.ferro.bola((L - .5, D + .10, .30), .30, (.05, .05, .055), (1, 1, .85), 14); ob.agua.tubo([(L - .5, D + .10, .50), (L - .5, D + .10, .51)], .22, (.10, .5, .12), 18)
def barraca_pocoes(): return _barraca(53, "roxo", _pocoes)


def _paes(ob, L, D, y0, z):
    for i in range(4):
        x = .10 + i * (L - .2) / 4; ob.mad.caixa(x, y0 + .02, z, (L - .2) / 4 - .06, D - y0 - .44, .05, (.26, .17, .09), .01)
        for k in range(9): ob.liso.bola((x + .12 + .2 * (k % 3), y0 + .15 + .19 * (k // 3), z + .10), .09, tom((.50, .26, .08), .22), (1.5, .8, .75) if i % 2 else (1, 1, .8), 8)
    for i in range(3): saco(ob, .35 + i * .48, D + .06, 0, .25, (.50, .42, .28))
    ob.liso.tubo([(L - .4, D, .0), (L - .4, D, .32)], .24, (.60, .42, .08), 24); ob.liso.tubo([(L - .4, D, .33), (L - .4, D, .62)], .22, (.62, .45, .10), 24)
def barraca_paes(): return _barraca(59, "verde", _paes)


def _armas(ob, L, D, y0, z):
    for i in range(6):
        x = .30 + i * .44; ob.ferro.viga((x, y0 + .05, z + .03), (x + .05, D - .55, z + .03), .07, .02, (.42, .44, .48)); ob.ouro.viga((x - .10, D - .56, z + .04), (x + .22, D - .56, z + .04), .04, .04, (.5, .34, .1)); ob.mad.viga((x + .055, D - .55, z + .03), (x + .065, D - .38, z + .03), .04, .04, (.2, .1, .05))
    for i, c in enumerate(((.05, .10, .30), (.40, .04, .04), (.08, .22, .08))): x = .45 + i * 1.0; ob.mad.tubo([(x, D - .30, .48), (x, D - .24, .48)], .34, c, 26); ob.ferro.tubo([(x, D - .25, .48), (x, D - .225, .48)], .36, (.25, .25, .27), 26); ob.mad.tubo([(x, D - .24, .48), (x, D - .215, .48)], .30, c, 26); ob.ferro.bola((x, D - .20, .48), .09, (.45, .45, .5))
def barraca_armas(): return _barraca(61, "vermelho", _armas)


# ================================================================== praça e ruas
def fonte():
    p = Peca(4, 4, 67); ob = p.ob; c = V((p.L / 2, p.D / 2, 0)); r = 2.7
    for rr, h, z in ((r + .35, .16, 0), (r + .12, .14, .16)): ob.pedra.tubo([c + Z * z, c + Z * (z + h)], rr, tom(PEDRA_C, .05), 48)
    for i in range(22):
        a = i * math.tau / 22; d = V((math.cos(a), math.sin(a), 0)); t = V((-d.y, d.x, 0)); w = r * math.tau / 22 - .03; ob.pedra.bloco(c + d * (r - .24) - t * w / 2 + Z * .30, t * w, d * .30, Z * .50, tom(MURO, .14), .03); ob.pedra.bloco(c + d * (r - .30) - t * (w / 2 + .01) + Z * .80, t * (w + .02), d * .44, Z * .12, tom(PEDRA_C, .10), .03)
    ob.agua.tubo([c + Z * .3, c + Z * .66], r - .22, (.03, .16, .20), 48); lathe = lambda P, cor, M=ob.pedra: M.tubo([c + Z * z for z, _ in P], [q for _, q in P], cor, 28)
    lathe([(.3, .62), (.6, .62), (.72, .42), (1.35, .30), (1.55, .34), (1.62, .6), (1.75, 1.15), (1.95, 1.32), (2.02, 1.32)], tom(PEDRA_C, .04)); ob.agua.tubo([c + Z * 1.96, c + Z * 2.04], 1.18, (.05, .22, .27), 32); lathe([(1.9, .3), (2.5, .20), (2.7, .24), (2.85, .62), (2.98, .70), (3.02, .70)], tom(PEDRA_C, .04)); ob.agua.tubo([c + Z * 3.0, c + Z * 3.05], .60, (.05, .22, .27), 24)
    lathe([(3.0, .16), (3.35, .12), (3.45, .2), (3.6, .22), (3.8, .08)], (.75, .52, .16), ob.ouro)
    for i in range(16):
        a = i * math.tau / 16; d = V((math.cos(a), math.sin(a), 0)); ob.liso.tubo([c + d * (1.28 + .30 * t) + Z * (2.02 - 1.36 * t * t) for t in [k / 7 for k in range(8)]], [.03 + .012 * k for k in range(8)], (.45, .62, .68), 6)
        if i % 2 == 0: ob.liso.tubo([c + d * (.68 + .22 * t) + Z * (3.0 - .98 * t * t) for t in [k / 6 for k in range(7)]], [.02 + .008 * k for k in range(7)], (.5, .66, .72), 6)
    for i in range(4): a = i * math.pi / 2 + math.pi / 4; d = V((math.cos(a), math.sin(a), 0)); q = c + d * (r + .10); [ob.pedra.bloco(q - V((.26 - .04 * k, .26 - .04 * k, 0)) + Z * (.30 + .3 * k), X * (.52 - .08 * k), Y * (.52 - .08 * k), Z * .29, tom(PEDRA_C, .08), .03) for k in range(3)]; ob.brilho.bola(q + Z * 1.35, .13, (1., .62, .22), n=10); ob.ferro.tubo([q + Z * 1.2, q + Z * 1.24], .17, FERRO, 12); ob.ferro.tubo([q + Z * 1.5, q + Z * 1.72], [.18, .02], FERRO, 6); ob.lampada(q + Z * 1.4 + d * .35, (1., .62, .25), 22)
    p.topo = 3.9; p.ocupa = [.15, .15, 3.7, 3.7]; return p


def poco_pedra():
    p = Peca(1.8, 1.8, 71); ob = p.ob; c = V((p.L / 2, p.D / 2, 0)); torre_redonda(ob, (c.x, c.y), .85, 0, .85, MURO, musgo=.3)
    for i in range(12): a = i * math.tau / 12; d = V((math.cos(a), math.sin(a), 0)); t = V((-d.y, d.x, 0)); ob.pedra.bloco(c + d * .55 - t * .22 + Z * .85, t * .44, d * .40, Z * .12, tom(PEDRA_C), .03)
    ob.massa.tubo([c + Z * .5, c + Z * .87], .62, (.01, .015, .02), 24)
    for s in (-1, 1): ob.mad.viga(c + X * .92 * s, c + X * .92 * s + Z * 2.3, .13, .13, (.20, .12, .06))
    ob.mad.tubo([c + X * -.95 + Z * 1.75, c + X * .95 + Z * 1.75], .08, (.24, .15, .08), 10); ob.pano.tubo([c + X * -.22 + Z * 1.75, c + X * .22 + Z * 1.75], .115, (.45, .36, .22), 14); ob.mad.tubo([c + Z * 1.7, c + Z * 1.15], .015, (.45, .36, .22), 5); barril(ob, c.x, c.y, .95, .16, .26)
    duas_aguas(ob, 0, p.L, .15, p.D - .15, 2.25, .85, "tabuinha", (.17, .10, .055), CARV, .22); moita(ob, .1, p.D - .1, .24, 120, flor=(.7, .6, .2)); p.topo = 3.2; p.ocupa = [.2, .2, 1.4, 1.4]; return p


def mural():
    p = Peca(2.2, .8, 73); ob = p.ob; L = p.L
    for x in (.15, L - .15): ob.mad.viga((x, .5, 0), (x, .5, 2.7), .15, .15, (.18, .105, .05)); [ob.pedra.bloco((x - .24, .26, 0), X * .48, Y * .48, Z * .22, tom(MURO), .04)]
    tabuas(ob, Face((.15, .56, 0), X, Y, L - .3, .75, 2.2), (.27, .165, .085), .24); [ob.mad.viga((.08, .60, z), (L - .08, .60, z), .10, .08, (.15, .085, .04)) for z in (.75, 2.2)]; duas_aguas(ob, 0, L, .12, .95, 2.5, .5, "tabuinha", (.20, .045, .04), CARV, .18)
    f = Face((0, .58, 0), X, Y, L, 0, 3)
    for i in range(11):
        u, z = .32 + (i % 6) * .48 + R.uniform(-.06, .06), 1.0 + .62 * (i // 6) + R.uniform(-.05, .08); g = R.uniform(-.12, .12); w, h = R.uniform(.30, .40), R.uniform(.38, .52); a = V((math.cos(g), 0, math.sin(g))); b = V((-math.sin(g), 0, math.cos(g))); o = f.p(u, z, .02 + .004 * i); ob.pano.grade(lambda q, r_: o + a * w * r_ + b * h * q + Y * (.05 * q * (1 - r_)), 5, 5, tom((.72, .62, .42), .12)); [ob.mad.viga(o + a * w * .15 + b * h * k + Y * .045, o + a * w * R.uniform(.6, .85) + b * h * k + Y * .045, .018, .008, (.12, .08, .05), Y, .001) for k in (.3, .45, .6)]; ob.liso.bola(o + a * w / 2 + b * (h - .05) + Y * .05, .03, (.55, .03, .03), n=6)
    lanterna(ob, (L - .1, .55, 2.4), X); p.topo = 3.2; p.ocupa = [.05, .15, 2.1, .4]; return p


def caixa_correio():
    p = Peca(.9, .9, 79); ob = p.ob; c = (p.L / 2, p.D / 2); ob.pedra.caixa(c[0] - .30, c[1] - .30, 0, .60, .60, .16, tom(MURO), .04); ob.mad.viga((*c, .1), (*c, 1.0), .14, .14, (.20, .12, .06)); ob.mad.caixa(c[0] - .34, c[1] - .26, .95, .68, .52, .55, (.045, .11, .24), .04); duas_aguas(ob, c[0] - .36, c[0] + .36, c[1] - .28, c[1] + .28, 1.5, .26, "tabuinha", (.16, .035, .035), CARV, .10)
    f = Face((c[0] - .34, c[1] + .26, 0), X, Y, .68, 0, 2); ob.ferro.bloco(f.p(.14, 1.32, 0), X * .40, Y * .02, Z * .05, (.02, .02, .02)); emblema(ob, f, .34, 1.13, .16, "carta", .02); moita(ob, c[0] + .25, c[1] + .45, .18, 90, flor=(.7, .6, .15)); p.topo = 1.9; p.ocupa = [.2, .2, .5, .5]; return p


def placa_rua():
    p = Peca(.8, .8, 83); ob = p.ob; c = V((p.L / 2, p.D / 2, 0)); ob.mad.viga(c, c + Z * 2.9, .14, .14, (.19, .11, .055)); ob.pedra.bloco(c - V((.28, .28, 0)), X * .56, Y * .56, Z * .20, tom(MURO), .05); ob.ouro.bola(c + Z * 2.95, .10, (.75, .52, .16))
    for z, d, cor in ((2.45, X, (.30, .185, .095)), (2.05, -X, (.26, .155, .08)), (1.62, Y, (.33, .20, .10))):
        n = Y if d in (X, -X) else X; o = c + Z * z + n * .10 - d * .22; ob.mad.prisma([o, o + d * .95, o + d * 1.18 + Z * .16, o + d * .95 + Z * .32, o + Z * .32], n * .06, tom(cor)); [ob.mad.viga(o + d * (.12 + .19 * k) + Z * .16 + n * .07, o + d * (.24 + .19 * k) + Z * .16 + n * .07, .07, .012, (.05, .03, .02), n, .002) for k in range(4)]
    moita(ob, c.x + .3, c.y + .35, .22, 110, flor=(.7, .15, .2)); lanterna(ob, c + Z * 2.75, V((.7, .7, 0))); p.topo = 3.1; p.ocupa = [.25, .25, .3, .3]; return p


def estandarte_rua():
    p = Peca(.8, .8, 89); ob = p.ob; c = V((p.L / 2, p.D / 2, 0)); ob.pedra.bloco(c - V((.30, .30, 0)), X * .6, Y * .6, Z * .28, tom(MURO), .05); ob.mad.tubo([c, c + Z * 4.1], [.07, .05], (.16, .09, .045), 10); ob.ouro.bola(c + Z * 4.15, .11, (.8, .55, .18)); f = Face(c - X * .55 + Y * .08, X, Y, 1.1, 0, 4); estandarte(ob, f, .55, 3.85, .85, 2.3, (.05, .10, .34), simbolo="coroa"); p.topo = 4.3; p.ocupa = [.25, .25, .3, .3]; return p


def banco_praca():
    p = Peca(1.5, .7, 97); ob = p.ob; [ob.pedra.caixa(x, .15, 0, .24, .60, .42, tom(PEDRA_C), .04) for x in (.12, p.L - .36)]; [ob.mad.caixa(0, .12 + .17 * i, .42, p.L, .155, .08, tom((.27, .165, .085), .15), .02) for i in range(4)]; p.topo = .7; p.ocupa = [.05, .1, 1.4, .45]; return p


def canteiro():
    p = Peca(1.8, 1., 101); ob = p.ob; f, l = Face((0, p.D, 0), X, Y, p.L, 0, .42), Face((p.L, 0, 0), Y, X, p.D, 0, .42)
    for q in (f, l): pedras(ob, q, MURO, (.18, .22), (.3, .5), musgo=.2)
    ob.massa.caixa(.05, .05, 0, p.L - .1, p.D - .1, .40, (.06, .04, .025))
    for i in range(9): moita(ob, .3 + .30 * i, .35 + .45 * (i % 3), R.uniform(.24, .36), 200, flor=R.choice([(.75, .10, .12), (.80, .65, .15), (.50, .20, .70), (.85, .80, .82), (.85, .35, .10)]), z=.36)
    p.topo = 1.; p.ocupa = [.02, .02, 1.76, .96]; return p


def lampiao():
    p = Peca(.4, .4, 103); ob = p.ob; c = V((p.L / 2, p.D / 2, 0)); ob.pedra.bloco(c - V((.17, .17, 0)), X * .34, Y * .34, Z * .30, tom(MURO), .04); ob.ferro.tubo([c, c + Z * 2.45], [.055, .035], FERRO, 10); ob.ferro.tubo([c + Z * .3, c + Z * .5], [.10, .05], FERRO, 10); ob.ferro.tubo([c + Z * 2.3 + X * (.62 * t) + Z * (.30 * math.sin(t * 2.6)) for t in [i / 12 for i in range(13)]], .022, FERRO, 8)
    ob.ferro.tubo([c + Z * 1.75 + X * .03, c + Z * 2.0 + X * .28, c + Z * 2.45 + X * .42], .015, FERRO, 6); q = c + X * .62 + Z * 2.12; ob.brilho.caixa(q.x - .08, q.y - .08, q.z - .13, .16, .16, .28, (1., .62, .22), .02); ob.ferro.tubo([q + Z * .16, q + Z * .36], [.19, .03], FERRO, 6); ob.ferro.tubo([q - Z * .19, q - Z * .14], .15, FERRO, 6)
    for i in range(4): a = i * math.pi / 2 + .785; d = V((math.cos(a), math.sin(a), 0)) * .13; ob.ferro.viga(q + d - Z * .16, q + d + Z * .18, .02, .02, FERRO)
    ob.lampada(q + V((.3, .3, 0)), (1., .62, .25), 26); p.topo = 2.9; p.ocupa = [.13, .13, .14, .14]; p.margem = (.6, .6, .2); return p


# ================================================================== campo, porto e arena
def feno():
    p = Peca(1.7, 1.2, 107); ob = p.ob
    for x, y, z in ((.05, .15, 0), (1.15, .25, 0), (.55, .20, .62)):
        ob.palha.caixa(x, y, z, 1.02, .85, .60, tom((.42, .29, .09), .1), .06)
        for i in range(90): q = V((x + R.random() * 1.02, y + .85 + R.uniform(-.02, .05), z + R.random() * .6)) if i % 3 else V((x + R.random() * 1.02, y + R.random() * .85, z + .61)); ob.palha.tubo([q, q + V((R.uniform(-.12, .12), R.uniform(0, .06), R.uniform(-.1, .1)))], .008, tom((.50, .36, .12), .25), 4, False)
        for k in (.28, .72): ob.mad.caixa(x + 1.02 * k, y - .01, z - .005, .03, .87, .615, (.20, .13, .06), .004)
    ob.mad.tubo([(2.3, 1.55, 0), (1.9, .9, 1.75)], .03, (.28, .17, .09), 8); [ob.ferro.tubo([(1.9 + .1 * k, .9, 1.75), (1.86 + .13 * k, .82, 2.1)], .013, FERRO, 5) for k in (-1, 0, 1)]; p.topo = 2.1; p.ocupa = [.05, .15, 1.4, .7]; return p


def lenha():
    p = Peca(1.7, 1., 109); ob = p.ob; [[tronco(ob, (.18 + (i + .5 * (k % 2)) * .31, .25, .17 + k * .27), (.18 + (i + .5 * (k % 2)) * .31, 1.25, .17 + k * .27), .15) for i in range(7 - k % 2)] for k in range(4)]; [ob.mad.viga((x, y, 0), (x, y, 1.35), .09, .09, (.18, .11, .05)) for x in (0, 2.35) for y in (.4, 1.15)]; p.topo = 1.4; p.ocupa = [0, .12, 1.6, .75]; return p


def carroca_feira():
    p = Peca(2.6, 1.4, 113); ob = p.ob; D = p.D; z = .72; ob.mad.caixa(.4, .35, z, 2.4, 1.25, .08, (.24, .145, .075), .02)
    for f in (Face((.4, 1.60, 0), X, Y, 2.4, z, z + .55), Face((2.8, .35, 0), Y, X, 1.25, z, z + .55), Face((.4, .36, 0), X, Y, 2.4, z, z + .55)): tabuas(ob, f, (.29, .175, .09), .19)
    for x, y in ((1.05, 1.75), (2.35, 1.75), (1.05, .22)):
        c = V((x, y, .58)); ob.mad.tubo([c - Y * .1, c + Y * .08], .11, (.20, .12, .06), 14); P = [c + X * math.cos(a) * .52 + Z * math.sin(a) * .52 for a in [i * math.tau / 22 for i in range(23)]]; [ob.mad.viga(a, b, .10, .10, tom((.22, .13, .065)), Y, .01) for a, b in zip(P, P[1:])]; [ob.ferro.viga(a + (a - c) * .11, b + (b - c) * .11, .10, .02, FERRO, (a - c), .004) for a, b in zip(P, P[1:])]; [ob.mad.viga(c, c + X * math.cos(a) * .5 + Z * math.sin(a) * .5, .05, .05, (.25, .15, .075), Y) for a in [i * math.pi / 4 for i in range(8)]]
    [ob.mad.viga((2.8, y, z), (4.0, y, .30), .08, .08, (.23, .14, .07)) for y in (.6, 1.35)]
    for i in range(5): saco(ob, .75 + .42 * i, .75 + .35 * (i % 2), z + .1, .27)
    barril(ob, 2.45, .7, z + .08, .26, .68); caixote(ob, 1.1, 1.25, z + .55, .42, .3); p.topo = 2.; p.ocupa = [.2, .2, 1.8, .95]; return p


def varal():
    p = Peca(2.6, .6, 127); ob = p.ob; L = p.L; [ob.mad.tubo([(x, .4, 0), (x, .4, 2.2)], .05, (.24, .15, .08), 8) for x in (.1, L - .1)]; zc = lambda x: 2.12 - .22 * math.sin(math.pi * (x - .1) / (L - .2)); ob.mad.tubo([(.1 + (L - .2) * i / 24, .4, zc(.1 + (L - .2) * i / 24)) for i in range(25)], .012, (.55, .45, .3), 5)
    x = .35
    for w, h, c in ((.75, 1.1, (.70, .66, .56)), (.45, .75, (.40, .05, .06)), (.8, 1.25, (.10, .20, .36)), (.5, .8, (.68, .56, .30)), (.55, .95, (.70, .68, .62))): x_ = x; ob.pano.grade(lambda q, r_: V((x_ + w * r_, .4 + .07 * math.sin(r_ * 9 + q * 3) * q, zc(x_ + w * r_) - h * q)), 14, 16, tom(c, .06)); x += w + .10
    p.topo = 2.3; p.ocupa = [0, .15, 2.5, .2]; return p


def _barco(vela, semente):
    p = Peca(4.2 if vela else 3.0, 1.7, semente); ob = p.ob; L, D = p.L - .4, p.D - .5; c = p.D / 2; meia = D / 2; larg = lambda t: meia * max(.02, math.sin(math.pi * min(1, .08 + t * .92)) ** .55 if t < .5 else math.sin(math.pi * (.08 + .92 * t)) ** .6 if t < .999 else .02); prof = .62; p.sombra = False; cor = (.24, .14, .07) if not vela else (.20, .11, .055)
    for s in (1, -1):
        for k in range(5): a0, a1 = k / 5, (k + 1.12) / 5; ob.mad.grade(lambda t, q: V((.2 + L * t, c + s * larg(t) * math.sin((.25 + .75 * (a0 + (a1 - a0) * q)) * math.pi / 2) , -.12 + (prof + .28 * abs(2 * t - 1) ** 3) * (a0 + (a1 - a0) * q) ** 1.2)), 26, 2, tom(cor, .2))
        ob.mad.tubo([(.2 + L * t, c + s * larg(t), .55 - .05 + .28 * abs(2 * t - 1) ** 3) for t in [i / 26 for i in range(27)]], .045, tom((.32, .20, .10)), 7)
    perfil = lambda s, w, x: [V((x, c + s * larg(0.) * w * math.sin((.25 + .75 * q) * math.pi / 2), -.12 + (prof + .28) * q ** 1.2)) for q in [i / 8 for i in range(9)]]          # espelho de popa
    ob.mad.prisma(perfil(1, 1., .2) + perfil(-1, 1., .2)[::-1], X * .07, tom(cor, .1)); ob.mad.viga((.22, c - larg(0.), .78), (.22, c + larg(0.), .78), .08, .09, tom((.32, .20, .10)))
    ob.mad.grade(lambda t, q: V((.35 + (L - .3) * t, c + (2 * q - 1) * larg(t) * .8, .06)), 20, 6, (.16, .10, .055))
    for x in (.3, .55, .78): ob.mad.caixa(.2 + L * x, c - larg(x) * .98, .36, .28, larg(x) * 1.96, .05, tom((.30, .19, .10)), .015)
    if vela:
        q = V((.2 + L * .45, c, 0)); ob.mad.tubo([q, q + Z * 5.0], [.09, .05], (.20, .12, .06), 10); ob.mad.tubo([q + Z * 1.2 - X * .2, q + Z * 1.05 + X * 2.5], .05, (.22, .13, .065), 8); A, B, C_ = q + Z * 4.7, q + Z * 1.25, q + Z * 1.15 + X * 2.4
        ob.pano.grade(lambda a, b: A.lerp(B, a).lerp(A.lerp(C_, a), b) + Y * (.42 * math.sin(math.pi * b) * math.sin(math.pi * min(1, a * 1.02))), 22, 16, lambda a, b: (.45, .05, .05) if int(a * 7) % 2 == 0 else (.72, .64, .50)); _bandeira(ob, q.x, q.y, 4.6, (.05, .10, .34), alt=1.0); p.topo = 5.7
    else:
        for s in (1, -1): ob.mad.tubo([(.2 + L * .35, c + s * .2, .50), (.2 + L * .75, c + s * (meia + .45), .38)], .03, (.33, .21, .11), 7); ob.mad.bloco(V((.2 + L * .74, c + s * (meia + .40) - .08, .36)), X * .45, Y * .17 , Z * .03, (.33, .21, .11), .01)
        ob.pano.bola((.2 + L * .66, c, .28), .26, (.30, .25, .16), (1.2, 1, .6), 12, .4); p.topo = 1.1
    p.ocupa = [.1, .3, p.w - .2, 1.1]; p.margem = (.5, .7, .3); return p
def barco(): return _barco(False, 131)
def barco_vela(): return _barco(True, 137)


def _pier(compr, s):
    """Píer de tábuas em L: braço de 2 x compr e a ponta de 4 x 1, sobre estacas."""
    p = Peca(4, compr, s); ob = p.ob; q = m(2); L, D = p.L, p.D; y = m(1) + .02
    def tabuas(x0, x1, y0, y1):
        a = y0
        while a < y1 - .05: w = min(R.uniform(.24, .32), y1 - a); ob.mad.caixa(x0 - R.uniform(.02, .12), a, .14 + R.uniform(0, .025), x1 - x0 + R.uniform(.06, .22), w - .025, .07, tom((.235, .150, .085), .22), .012); a += w
    for x in (.18, q - .18): ob.mad.viga((x, 0, .07), (x, D, .07), .16, .14, (.14, .085, .045))
    ob.mad.viga((0, .2, .07), (L, .2, .07), .16, .14, (.14, .085, .045)); ob.mad.viga((0, y - .2, .07), (L, y - .2, .07), .16, .14, (.14, .085, .045)); tabuas(0, q, y, D)
    a = 0.
    while a < L - .05: w = min(R.uniform(.24, .32), L - a); ob.mad.caixa(a, -R.uniform(.02, .10), .14 + R.uniform(0, .025), w - .025, y + R.uniform(.0, .06), .07, tom((.235, .150, .085), .22), .012); a += w
    est = [(L - .02, .05), (L - .02, y - .05), (.0, .05)] + [(x, y + .5 + i * 2.6) for i in range(int((D - y) / 2.6) + 1) for x in (.0, q) if y + .5 + i * 2.6 < D - .3]
    for x, b in est: h = R.uniform(.55, .75); ob.mad.tubo([(x, b, -.1), (x, b, h)], .10, tom((.17, .105, .055), .15), 12); [ob.pano.tubo([(x + .115 * math.cos(t), b + .115 * math.sin(t), h - .22 + .045 * k) for t in [j * math.tau / 10 for j in range(11)]], .022, (.44, .36, .22), 5) for k in range(3)]
    p.topo = 1.; p.sombra = True; p.ocupa = [0, 0, 4, compr]; return p
def pier_a(): return _pier(7, 171)
def pier_b(): return _pier(9, 173)


def redes():
    p = Peca(2.2, .9, 139); ob = p.ob; L = p.L; [ob.mad.viga((x + s * .35, .7, 0), (x, .7, 2.0), .07, .07, (.23, .145, .08)) for x in (.4, L - .4) for s in (-1, 1)]; ob.mad.tubo([(.15, .7, 1.95), (L - .15, .7, 1.95)], .045, (.26, .16, .09), 8); F = lambda u, v: V((.3 + (L - .6) * u, .74 + .10 * math.sin(u * 7) + .16 * v, 1.95 - (1.45 + .25 * math.sin(u * 5)) * v)); n, k = 24, 14
    for i in range(n + 1): ob.pano.tubo([F(i / n, j / k) for j in range(k + 1)], .009, (.42, .36, .24), 4, False)
    for j in range(k + 1): ob.pano.tubo([F(i / n, j / k) for i in range(n + 1)], .009, (.42, .36, .24), 4, False)
    for i in range(7): ob.liso.bola(F(i / 6, 1), .07, (.55, .12, .05), n=7)
    [_peixe(ob, F(.2 + .2 * i, .4 + .1 * (i % 2)) + Y * .05, 1.4, 1.) for i in range(4)]; barril(ob, .35, 1.15); caixote(ob, L - .5, 1.1, 0, .5, .15); [_peixe(ob, (L - .62 + .12 * i, 1.1, .52), 1.2, .9) for i in range(4)]; p.topo = 2.1; p.ocupa = [.1, .3, 2.0, .5]; return p


def _arena(eixo, s):
    p = Peca(2, .5, s) if eixo == "x" else Peca(.5, 2, s); ob = p.ob; u, n = (X, Y) if eixo == "x" else (Y, X); L, e = m(2), m(.5); p.sombra = True
    pedras(ob, Face(n * e, u, n, L, 0, .95), (.36, .29, .19), (.22, .32), (.4, .8)); pedras(ob, Face(u * L, n, u, e, 0, .95), (.36, .29, .19)); [ob.pedra.bloco(u * (L * i / 3 + .01) - n * .05 + Z * .95, u * (L / 3 - .02), n * (e + .12), Z * .13, tom((.44, .36, .25), .1), .03) for i in range(3)]
    ob.pedra.bloco(u * (L / 2 - .24) + n * (e - .18) + Z * 0, u * .48, n * .30, Z * 1.35, tom((.40, .33, .22)), .04); f = Face(n * (e + .12), u, n, L, 0, 1); ob.mad.tubo([f.p(L / 2, 1.3, 0) - n * .12, f.p(L / 2, 1.6, 0) - n * .12], .10, FERRO, 10); chama(ob, f.p(L / 2, 1.58, -.12), .34); ob.lampada(f.p(L / 2, 1.85, .2), (1., .5, .18), 22); p.topo = 2.1; return p
def arena_x(): return _arena("x", 149)
def arena_y(): return _arena("y", 151)
def arena_quina():
    """Pilar de canto da mureta: um pouco mais largo e mais alto que ela, com base, faixa e chapéu de pedra."""
    p = Peca(.5, .5, 153); ob = p.ob; L = p.L; g = .07; p.sombra = True; a, b = -g, L + g; c = b - a; O = V((a, a, 0))
    pedras(ob, Face(O + Y * c, X, Y, c, 0, 1.30), (.36, .29, .19), (.22, .32), (.3, .5)); pedras(ob, Face(O + X * c, Y, X, c, 0, 1.30), (.36, .29, .19), (.22, .32), (.3, .5))
    ob.pedra.bloco(O + V((.03, .03, 0)), X * (c - .045), Y * (c - .045), Z * 1.30, (.20, .16, .105), .01)
    for i in range(5):                                            # pedras de canto, uma comprida para cada lado
        w, e = (.34, .20) if i % 2 else (.20, .34); ob.pedra.bloco(V((b - w, b - e, .20 + i * .205 + .09 * (i > 3))), X * (w + .03), Y * (e + .03), Z * .19, tom((.40, .33, .22), .1), .025)
    for z, s, h, k in ((0, .06, .20, .86), (1.02, .035, .09, 1.05), (1.30, .10, .13, 1.18), (1.43, .02, .10, 1.10), (1.53, -.10, .10, 1.16)):
        ob.pedra.bloco(O + V((-s, -s, z)), X * (c + 2 * s), Y * (c + 2 * s), Z * h, tom((.38 * k, .31 * k, .21 * k), .06), .035)
    p.topo = 2.1; p.ocupa = [-.04, -.04, .58, .58]; return p


def armas_arena():
    p = Peca(1.8, .7, 157); ob = p.ob; L = p.L; [ob.mad.viga((x, .5, 0), (x, .5, 1.3), .10, .10, (.20, .12, .06)) for x in (.1, L - .1)]; [ob.mad.viga((.05, .5, z), (L - .05, .5, z), .10, .08, (.24, .145, .075)) for z in (.45, 1.2)]
    for i in range(6):
        x = .3 + i * .42; ob.mad.tubo([(x, .72, 0), (x + .04, .55, 2.1)], .03, (.28, .17, .09), 8)
        if i % 3 == 0: ob.ferro.prisma([(x + .04, .55, 2.05), (x - .05, .55, 2.2), (x + .04, .55, 2.55), (x + .13, .55, 2.2)], Y * .03, (.45, .47, .5))
        elif i % 3 == 1: ob.ferro.prisma([(x + .04, .55, 1.75), (x + .38, .55, 1.62), (x + .38, .55, 2.12), (x + .04, .55, 2.0)], Y * .04, (.42, .44, .47))
        else: ob.ferro.bola((x + .04, .55, 2.15), .15, (.30, .30, .33)); [ob.ferro.tubo([V((x + .04, .55, 2.15)) + d * .12, V((x + .04, .55, 2.15)) + d * .26], [.04, .005], (.4, .4, .43), 6) for d in (X, -X, Y, Z, -Z)]
    p.topo = 2.6; p.ocupa = [0, .2, 1.8, .35]; return p


def moinho():
    p = Peca(4, 4, 163); ob = p.ob; c = V((p.L / 2, p.D / 2, 0)); r0 = 2.35; H = 7.2; C = (.60, .53, .42)
    for i in range(int(H / .5)):
        z = i * .5; rr = r0 - .62 * z / H
        if z < 1.9: torre_redonda(ob, (c.x, c.y), rr, z, z + .52, MURO, [(75, .0, 1.15, 2.2)] if z < 2.2 else [], musgo=.2)
    ob.reboco.tubo([c + Z * (2. + (H - 2.) * k / 10) for k in range(11)], [r0 - .62 * (2. + (H - 2.) * k / 10) / H for k in range(11)], C, 48); [ob.mad.tubo([c + Z * z, c + Z * (z + .16)], r0 - .62 * z / H + .05, (.13, .08, .04), 48) for z in (1.95, 4.5, H - .15)]
    for i in range(12): a = i * math.tau / 12; d = V((math.cos(a), math.sin(a), 0)); [ob.mad.viga(c + d * (r0 - .62 * z0 / H + .02) + Z * z0, c + d * (r0 - .62 * z1 / H + .02) + Z * z1, .14, .10, tom((.13, .08, .04)), d) for z0, z1 in ((2.05, 4.55), (4.6, H - .1))]
    a = math.radians(75); d = V((math.cos(a), math.sin(a), 0)); t = V((-d.y, d.x, 0)); f = Face(c + d * (r0 - .10) - t * (-.55), -t, d, 1.1, 0, 2.2); ob.mad.prisma([f.p(0, 0, -.12), f.p(1.1, 0, -.12), f.p(1.1, 1.75, -.12), f.p(.55, 2.15, -.12), f.p(0, 1.75, -.12)], f.n * .08, (.05, .03, .015)); tabuas(ob, f, (.18, .10, .05), .18, False)
    for g, z in ((20, 3.0), (70, 5.4), (5, 5.5)): a = math.radians(g); d = V((math.cos(a), math.sin(a), 0)); t = V((-d.y, d.x, 0)); rr = r0 - .62 * (z + .4) / H + .17; f = Face(c + d * rr - t * .45, t, d, .9, z, z + 1.); janela(ob, f, .45, z, .75, .95, "quadro", CARV)
    cone(ob, (c.x, c.y), r0 - .62, H, 2.9, "tabuinha", (.17, .095, .05), -.10, e=.45); e0 = c + Z * (H + .55); n = V((.60, .80, 0)); ob.mad.tubo([e0, e0 + n * 2.35], .16, (.16, .095, .05), 12); p.eixo = [*(e0 + n * 2.45)]; saco(ob, c.x + 1.3, c.y + 2.35); saco(ob, c.x + 1.9, c.y + 2.0); barril(ob, c.x - .6, c.y + 2.7); p.topo = H + 3.6; p.ocupa = [.55, .55, 2.9, 2.9]; p.margem = (.6, 1.6, .3); return p


def _pas(q):
    p = Peca(4, 4, 167); ob = p.ob; c = V((p.L / 2, p.D / 2, 0)); n = V((.60, .80, 0)); h = V((.80, -.60, 0)); e = c + Z * 7.75 + n * 2.45; ob.mad.tubo([e - n * .12, e + n * .16], .24, (.18, .105, .05), 14); ob.ferro.bola(e + n * .2, .12, FERRO); p.sombra = False
    for i in range(4):
        a = i * math.pi / 2 + q * math.pi / 2 / 12; d = h * math.cos(a) + Z * math.sin(a); s = -h * math.sin(a) + Z * math.cos(a); ob.mad.viga(e, e + d * 4.3, .13, .10, tom((.20, .12, .06), .05), n)
        for k in range(9): ob.mad.viga(e + d * (.75 + .43 * k) + n * .05, e + d * (.75 + .43 * k) + s * .95 + n * .05, .05, .04, (.25, .155, .08), n, .005)
        ob.mad.viga(e + d * .75 + s * .95 + n * .05, e + d * 4.22 + s * .95 + n * .05, .05, .04, (.25, .155, .08), n, .005); ob.pano.grade(lambda u, v: e + d * (.80 + 3.36 * u) + s * (.08 + .84 * v) + n * (.09 + .10 * math.sin(math.pi * v)), 10, 6, (.70, .62, .47))
    p.topo = 13.; p.margem = (3.2, 3.2, .3); return p
for _q in range(12): globals()["moinho_pas_%d" % _q] = (lambda q: (lambda: _pas(q)))(_q)


PECAS = [n for n in """muralha_x muralha_x2 muralha_x3 muralha_y muralha_y2 muralha_y3 muralha_quina torre_cidade torre_castelo portao_arco_x portao_arco_y
barraca_frutas barraca_peixe barraca_tecidos barraca_pocoes barraca_paes barraca_armas fonte poco_pedra mural caixa_correio placa_rua estandarte_rua banco_praca canteiro lampiao
feno lenha carroca_feira varal barco barco_vela redes arena_x arena_y arena_quina armas_arena moinho pier_a pier_b""".split()] + ["moinho_pas_%d" % q for q in range(12)]


def foto_chapada(nome, arq):
    w, h, faz = CHAPADAS[nome]; limpa(); ob = Obra(len(nome) * 7); faz(ob); [M.fecha() for M in Malha.todas]; Malha.todas.clear(); sc = bpy.context.scene; wd = bpy.data.worlds.new("w"); sc.world = wd; wd.use_nodes = True; bg = next(n for n in wd.node_tree.nodes if n.type == "BACKGROUND"); bg.inputs[0].default_value = (.8, .85, 1, 1); bg.inputs[1].default_value = .75
    d = bpy.data.lights.new("s", "SUN"); d.energy = 2.4; d.color = (1, .92, .8); o = bpy.data.objects.new("s", d); sc.collection.objects.link(o); o.rotation_euler = (math.radians(48), math.radians(-28), 0)
    cam = bpy.data.cameras.new("c"); cam.type = "ORTHO"; cam.ortho_scale = max(w, h * ZK); co = bpy.data.objects.new("c", cam); sc.collection.objects.link(co); sc.camera = co; co.location = (w / 2, -20, h * ZK / 2); co.rotation_euler = (math.pi / 2, 0, 0); rx = 256 if nome != "portao_folha" else 256; sc.render.engine = "CYCLES"; sc.cycles.samples = 64; sc.cycles.use_denoising = True
    sc.render.resolution_x, sc.render.resolution_y = rx, int(rx * h * ZK / w); sc.view_settings.view_transform = "Standard"; sc.render.film_transparent = False; sc.render.filepath = arq; bpy.ops.render.render(write_still=True)


if __name__ == "__main__":
    a = sys.argv[sys.argv.index("--") + 1:]; pasta = a[0]; quais = PECAS + list(CHAPADAS) if a[1] == "todas" else a[1].split(",")
    for n in quais:
        arq = os.path.join(pasta, n + ".png")
        if os.path.exists(arq) and len(a) < 3: continue
        try:
            if n in CHAPADAS: foto_chapada(n, arq); print("PRONTO", n, flush=True); continue
            p = globals()[n](); an = tira_foto(p.ob, arq, p.w, p.h, p.topo, res=2., sombra=p.sombra, margem=p.margem, amostras=int(os.environ.get("AMOSTRAS", "64"))); d = {"ancora": an[:2], "ocupa": p.ocupa}; json.dump(d, open(arq[:-4] + ".json", "w")); print("PRONTO", n, an, flush=True)
        except Exception: import traceback; print("ERRO", n); traceback.print_exc()
