"""Uma aparência para cada prédio das cidades. Só a frente (paredes, telhado, placa): o lado de dentro continua sendo o do tipo.
uso: blender -b --factory-startup --python predios.py -- <pasta> <pele>[,<pele>...]|todas      grava <pasta>/<pele>.png e <pele>.json"""
import sys, os; sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from base import *

TIPOS = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../godot/data/tipos_predio.json"), encoding="utf-8"))["tipos"]
CARV, PINHO, CINZA = (.105, .058, .033), (.23, .135, .07), (.16, .135, .11)
PEDRA, PEDRA_E, PEDRA_C, AREIA = (.33, .305, .27), (.17, .165, .165), (.46, .43, .38), (.44, .36, .25)
BARRO, VINHO, ARDOSIA, AZUL, VERDE, PALHA, MARROM = (.33, .098, .052), (.24, .045, .045), (.085, .095, .115), (.055, .10, .19), (.075, .135, .095), (.38, .27, .12), (.16, .085, .045)
FLOR = [(.75, .10, .09), (.90, .62, .12), (.80, .72, .74)]


class Pele:
    """Junta o que o jogo precisa saber: altura da parede, janelas do térreo e topo."""

    def __init__(s, tipo, semente):
        limpa(); s.ob = Obra(semente); t = TIPOS[tipo]; s.tipo = tipo; s.W, s.H = t["w"], t["h"]; s.L, s.D = m(s.W), m(s.H); s.pu = m(t["porta"]); s.dw = m(1.7) / 2; s.jf, s.jl = [], []; s.av = 0.; s.z = 0.; s.topo = 0.; s.faces = []

    def porta(s): return (s.pu - s.dw, s.pu + s.dw, 0, 2.7, True)

    def andar(s, h, parede, cor, jf=(), jl=(), jan=("quadro", 1., 1.15), folhas=None, flores=None, mad=CARV, avanco=0., desenho="x", vao=1.2, peitoril=1.0, musgo=0., pedra_porta=PEDRA_C, quina=None, massa=(.16, .15, .13), luz=(1., .40, .085)):
        """Levanta um andar. jf/jl = centros das janelas da frente e do lado, em metros."""
        ob = s.ob; terreo = not s.faces
        if avanco:
            a0 = s.av; s.av += avanco; z = s.z
            for i in range(int(s.L / 1.0) + 1): x = .12 + i * (s.L + s.av - .24) / int(s.L / 1.0); ob.mad.viga((x, s.D - .3, z + .10), (x, s.D + s.av + .10, z + .10), .15, .20, tom(mad, .15), Z)
            for i in range(int(s.D / 1.0) + 1): y = .12 + i * (s.D + s.av - .24) / int(s.D / 1.0); ob.mad.viga((s.L - .3, y, z + .10), (s.L + s.av + .10, y, z + .10), .15, .20, tom(mad, .15), Z)
            s.z += .20
        z0, z1 = s.z, s.z + h; L, D = s.L + s.av, s.D + s.av; tp, w, hj = jan
        f = Face((0, D, 0), X, Y, L, z0, z1, ([s.porta()] if terreo else []) + [(u - w / 2, u + w / 2, z0 + peitoril, z0 + peitoril + hj, False) for u in jf]); l = Face((L, 0, 0), Y, X, D, z0, z1, [(u - w / 2, u + w / 2, z0 + peitoril, z0 + peitoril + hj, False) for u in jl])
        for q in (f, l): s.parede(q, parede, cor, mad, desenho, vao, musgo, massa)
        if parede in ("pedra", "tijolo"): quinas(ob, L, D, z0, z1, quina or mist(cor, PEDRA_C, .6))
        if parede in ("tabua", "tabua_pe", "reboco"): ob.mad.caixa(L - .10, D - .10, z0, .17, .17, h, tom(mad, .1), .015)
        if terreo:
            arco_pedra(ob, f, s.pu - s.dw, s.pu + s.dw, 2.7, pedra_porta); ob.pedra.caixa(s.pu - s.dw - .15, D - .02, 0, s.dw * 2 + .3, .55, .11, tom(pedra_porta, .08), .03); s.jf, s.jl = list(jf), list(jl)
            if parede not in ("pedra", "tijolo"):                       # pé de pedra em volta
                for q in (Face((0, D + .07, 0), X, Y, L + .07, 0, .5, [s.porta()]), Face((L + .07, 0, 0), Y, X, D + .07, 0, .5)): pedras(ob, q, PEDRA, (.2, .26), (.3, .6), .08, .03, musgo=.2)
        for q, us in ((f, jf), (l, jl)):
            for u in us: janela(ob, q, u, z0 + peitoril, w, hj, tp, mad, folhas, flores if q is f else None, luz, PEDRA_C)
        s.z = z1; s.faces.append((f, l)); return f, l

    def parede(s, q, parede, cor, mad, desenho="x", vao=1.2, musgo=0., massa=(.16, .15, .13), meio=.5):
        ob = s.ob
        if parede == "pedra": pedras(ob, q, cor, musgo=musgo, massa=massa)
        elif parede == "tijolo": tijolos(ob, q, cor)
        elif parede == "enxaimel": enxaimel(ob, q, cor, mad, vao, desenho=desenho, meio=meio)
        elif parede == "tabua": tabuas(ob, q, cor)
        elif parede == "tabua_pe": tabuas(ob, q, cor, .26, False)
        elif parede == "tora": toras(ob, q, cor)
        else: fundo(ob, q, cor)

    def telhado(s, alt, tipo, cor, parede="enxaimel", cor_p=(.60, .50, .35), mad=CARV, eixo="x", e=.5, jan=None, jt=("quadro", .9, 1.), desenho="reto", vao=1.2, meio=.42, **k):
        """Duas águas com a empena do lado que aparece. jan = [(centro, altura acima da parede)]."""
        ob = s.ob; L, D, z = s.L + s.av, s.D + s.av, s.z; lim = duas_aguas(ob, 0, L, 0, D, z, alt, tipo, cor, mad, e, eixo, **k); tp, w, h = jt
        v = [(u - w / 2, u + w / 2, z + a, z + a + h, False) for u, a in (jan or [])]; g = Face((L, 0, 0), Y, X, D, z, z + alt - .05, v, lim) if eixo == "x" else Face((0, D, 0), X, Y, L, z, z + alt - .05, v, lim)
        s.parede(g, parede, cor_p, mad, desenho, vao, meio=meio)
        for u, a in (jan or []): janela(ob, g, u, z + a, w, h, tp, mad, moldura=PEDRA_C)
        s.topo = max(s.topo, z + alt); s.gz = (z, alt, eixo); return g

    def oitao(s, u0, u1, alt, tipo, cor, parede="enxaimel", cor_p=(.60, .50, .35), mad=CARV, sai=0., z=None, jan=True, jt=("quadro", .95, 1.1), lado=False, baixo=None, desenho="reto", **k):
        """Frontão de cumeeira cruzada na frente (ou no lado), entre u0 e u1. baixo = altura da parede dele acima do beiral."""
        ob = s.ob; z = s.z if z is None else z; b = baixo or 0.; L, D = s.L + s.av, s.D + s.av; tp, w, h = jt; c = (u0 + u1) / 2; vz = z + b + (.35 if jan is True else 0)
        va = [(c - w / 2, c + w / 2, vz, vz + h, False)] if jan else []
        if not lado: q = Face((0, D + sai, 0), X, Y, L, z, z + b, va, lambda zz: (u0, u1)); lim = duas_aguas(ob, u0, u1, D * .35, D + sai, z + b, alt, tipo, cor, mad, .38, "y", **k)
        else: q = Face((L + sai, 0, 0), Y, X, D, z, z + b, va, lambda zz: (u0, u1)); lim = duas_aguas(ob, L * .35, L + sai, u0, u1, z + b, alt, tipo, cor, mad, .38, "x", **k)
        if b: s.parede(q, parede, cor_p, mad, desenho); r = Face((u1, D * .5, 0), Y, X, D * .5 + sai, z, z + b) if not lado else Face((L * .5, u1, 0), X, Y, L * .5 + sai, z, z + b); s.parede(r, parede, cor_p, mad, desenho)
        g = Face(q.o, q.u, q.n, q.w, z + b, z + b + alt - .05, va, lim); s.parede(g, parede, cor_p, mad, desenho, meio=.40)
        if jan: janela(ob, g if not b else q, c, vz, w, h, tp, mad, moldura=PEDRA_C)
        s.topo = max(s.topo, z + b + alt); return g

    def lucarna(s, u, sobe, tipo, cor, w=1.35, h=1.15, alt=.8, mad=CARV, cor_p=(.60, .50, .35), jt="quadro", lado=False):
        """Janelinha no telhado (água-furtada), na água da frente (ou do lado, quando a cumeeira vai para a frente)."""
        ob = s.ob; z, alt_t, eixo = s.gz; L, D = s.L + s.av, s.D + s.av; prof = (L if lado else D) / 2; t = sobe / alt_t; ext = (L if lado else D) - prof * t + .05; zb = z + sobe - .15
        o, U, N = ((0, ext, 0), X, Y) if not lado else ((ext, 0, 0), Y, X); f = Face(o, U, N, 99, zb, zb + h + .2, [(u - w / 2 + .16, u + w / 2 - .16, zb + .3, zb + h + .02, False)], lambda zz: (u - w / 2, u + w / 2)); fundo(ob, f, cor_p)
        for a in (-1, 1): ob.mad.viga(f.p(u + a * (w / 2 - .05), zb, .0), f.p(u + a * (w / 2 - .05), zb + h + .2, .0), .13, .13, tom(mad, .1), N)
        ob.mad.viga(f.p(u - w / 2, zb + h + .13, .0), f.p(u + w / 2, zb + h + .13, .0), .13, .14, tom(mad, .1), N)
        r = Face(f.p(u + w / 2, 0, -2.2), N, U, 2.2, zb, zb + h + .2); tabuas(ob, r, tuple(c * .9 for c in cor_p)); janela(ob, f, u, zb + .3, w - .32, h - .28, jt, mad)
        zt = zb + h + .2; b0, b1 = u - w / 2, u + w / 2
        lim = duas_aguas(ob, b0, b1, ext - 2.4, ext, zt, alt, tipo, cor, mad, .22, "y") if not lado else duas_aguas(ob, ext - 2.4, ext, b0, b1, zt, alt, tipo, cor, mad, .22, "x"); g = Face(o, U, N, 99, zt, zt + alt - .04, [], lim); fundo(ob, g, cor_p, passo=.08); s.topo = max(s.topo, zt + alt)

    def placa(s, simbolo, du=.62, z=2.9, forma="escudo", lado=1.1, cor=(.23, .125, .06), esq=False):
        f = s.faces[0][0]; u = s.pu - s.dw - du if esq else s.pu + s.dw + du; placa(s.ob, f.p(u, z, .05), f, simbolo, lado, cor, forma)

    def lanternas(s, *us, z=2.35):
        f = s.faces[0][0]
        for u in us: lanterna(s.ob, f.p(u, z, .06), Y)

    def salva(s, pasta, nome, folga=1.2, **k):
        a = tira_foto(s.ob, os.path.join(pasta, nome + ".png"), s.W, s.H, s.topo + folga, **k); d = .45 * T
        json.dump({"tipo": s.tipo, "ancora": a, "altura": round(s.faces[0][0].z1 if len(s.faces) == 1 else s.z, 2), "telhado": round(s.topo, 2), "janelas_f": [round(u * T - d, 2) for u in s.jf], "janelas_l": [round(u * T - d, 2) for u in s.jl], "placa": True}, open(os.path.join(pasta, nome + ".json"), "w"))
        print("PRONTO", nome, a, flush=True)


# ================================================================== lojas e ofícios
def alfaiate():
    p = Pele("casa_a", 7); ob = p.ob; p.andar(2.95, "pedra", PEDRA, (1.65, 8.65), (2.75, 6.55), ("losango", 1.25, 1.2), (.05, .11, .14), musgo=.08); f, l = p.faces[0]
    p.andar(2.5, "enxaimel", (.62, .50, .34), (1.7, 5.05, 8.8), (2.8, 6.9), folhas=(.22, .05, .04), flores=FLOR, avanco=.42); p.telhado(3.5, "bico", BARRO, jan=[(4.9, .7)]); p.lucarna(3.1, 1.2, "bico", BARRO); p.lucarna(7.6, 1.2, "bico", BARRO); chamine(ob, 1.6, 2.2, p.z + 1, p.topo + 1., PEDRA)
    p.placa("carretel"); p.lanternas(p.pu - p.dw - .5); g = p.faces[1][1]
    for i, c in enumerate([(.45, .03, .06), (.04, .12, .36), (.62, .42, .08), (.05, .26, .12)]):         # panos secando no lado
        ob.mad.tubo([(p.L + .05, 1.1 + i * 2.05, 2.75), (p.L + 1.0, 1.1 + i * 2.05, 2.85)], .03, tom(CARV), 8)
    for i, c in enumerate([(.45, .03, .06), (.62, .42, .08), (.04, .12, .36)]):
        y0 = 1.1 + i * 2.05; ob.pano.grade(lambda u, v, y0=y0: V((p.L + .92 + .05 * math.sin(v * 14), y0 + 2.05 * v, 2.86 - .16 * math.sin(math.pi * v) - 1.35 * u)), 10, 26, c)
    ob.ferro.tubo([(p.L + .92, 1.1, 2.85)] + [(p.L + .92, 1.1 + 6.15 * i / 30, 2.86 - .16 * abs(math.sin(math.pi * i / 10))) for i in range(31)], .014, (.3, .24, .15), 6)
    barril(ob, 7.0, p.D + .5); caixote(ob, 7.8, p.D + .5, 0, .6, .2); moita(ob, .5, p.D + .45, .42, flor=(.6, .12, .2)); return p, "alfaiate"


def padaria():
    p = Pele("casa_a", 11); ob = p.ob; p.andar(3.05, "reboco", (.60, .43, .24), (1.7, 8.6), (6.9,), ("quadro", 1.35, 1.2), (.16, .20, .07), FLOR, musgo=.1); f, l = p.faces[0]
    p.telhado(3.7, "canal", (.36, .14, .06), "tijolo", (.36, .14, .075), eixo="x", jan=[(4.6, .9)], jt=("arco", .9, 1.5)); p.oitao(2.9, 7.1, 2.4, "canal", (.36, .14, .06), "enxaimel", (.62, .47, .28), sai=.35, desenho="arco", jt=("redonda", 1.0, 1.0)); toldo(ob, f, .5, 3.1, 2.75, 1.05, .5, (.50, .07, .05), (.62, .52, .36)); toldo(ob, f, 7.2, 10.2, 2.75, 1.05, .5, (.50, .07, .05), (.62, .52, .36))
    # forno de tijolo do lado, aceso
    cy = 3.2; q = Face((p.L + .9, cy - 1.3, 0), Y, X, 2.6, 0, 1.0); tijolos(ob, q, (.34, .13, .07)); tijolos(ob, Face((p.L, cy + 1.3, 0), X, Y, .9, 0, 1.0), (.34, .13, .07)); ob.pedra.caixa(p.L, cy - 1.36, 1.0, .98, 2.72, .1, tom(PEDRA_C), .02)
    for i in range(7):
        a0, a1 = i * .2244, (i + 1) * .2244; n = 14 - i
        for j in range(n): b0, b1 = -.1 + (math.pi + .2) * (j + .5 * (i % 2)) / n, -.1 + (math.pi + .2) * (j + .94 + .5 * (i % 2)) / n; d = lambda a, b: V((p.L + .05 + .85 * math.cos(a) * math.sin(b), cy - 1.2 * math.cos(a) * math.cos(b), 1.1 + 1.15 * math.sin(a))); ob.pedra.prisma([d(a0 + .012, b0), d(a0 + .012, b1), d(a1 - .012, b1), d(a1 - .012, b0)], (d((a0 + a1) / 2, (b0 + b1) / 2) - V((p.L, cy, 1.1))).normalized() * .07, tom((.36, .15, .085), .2))
    ob.brilho.prisma([V((p.L + .93, cy + math.cos(i * math.pi / 10) * .42, 1.12 + math.sin(i * math.pi / 10) * .52)) for i in range(11)], X * .02, (1, .30, .04)); ob.lampada((p.L + 1.5, cy, 1.5), (1, .4, .12), 60); chamine(ob, p.L - .75, cy - .35, 2.6, p.topo + .7, (.34, .14, .08), .7, True)
    p.placa("pao", forma="redonda", z=3.02); p.lanternas(p.pu - p.dw - .45, z=2.3); saco(ob, 6.95, p.D + .5, cor=(.46, .37, .24)); saco(ob, 7.45, p.D + .62, cor=(.42, .33, .20)); caixote(ob, 9.9, p.D + .5, 0, .6); return p, "padaria"


def mercador():
    p = Pele("loja", 13); ob = p.ob; p.andar(3.1, "pedra", AREIA, (1.9, 5.6, 12.8), (2.6, 7.6), ("losango", 1.7, 1.3), None); f, l = p.faces[0]
    p.andar(2.6, "enxaimel", (.55, .52, .36), (2.0, 5.2, 8.6, 12.0), (2.6, 5.4, 8.2), folhas=(.06, .13, .08), flores=FLOR, avanco=.40, desenho="v"); p.telhado(3.9, "bico", VERDE, cor_p=(.55, .52, .36), jan=[(5.6, 1.0)]); p.oitao(7.6, 12.4, 3.0, "bico", VERDE, "enxaimel", (.55, .52, .36), sai=.25, desenho="arco", jt=("quadro", 1.2, 1.2)); p.lucarna(3.2, 1.3, "bico", VERDE)
    toldo(ob, f, .7, 7.0, 2.85, 1.2, .6, (.055, .17, .09), (.62, .54, .38)); chamine(ob, 2.6, 2.4, p.z + 1.2, p.topo + .8, AREIA)
    for i, c in enumerate([(.55, .10, .05), (.60, .36, .06), (.16, .30, .07)]):                  # bancas de fruta debaixo do toldo
        x = 1.0 + i * 1.95; caixote(ob, x + .45, p.D + .55, 0, .85, 0, (.26, .15, .07), .55); [ob.liso.bola((x + .1 + R.random() * .7, p.D + .2 + R.random() * .7, .60 + R.random() * .07), .085, tom(c, .25), n=6) for _ in range(34)]
    p.placa("moeda", forma="redonda", lado=1.2); p.lanternas(p.pu - p.dw - .5); barril(ob, 12.2, p.D + .5); barril(ob, 12.95, p.D + .55); caixote(ob, 13.4, p.D + .3, 0, .5); return p, "mercador"


def ferraria():
    p = Pele("ferraria", 17); ob = p.ob; p.andar(3.3, "pedra", PEDRA_E, (2.2, 5.6), (7.9,), ("quadro", 1.25, 1.15), None, musgo=0, quina=(.24, .23, .225), pedra_porta=(.26, .25, .24)); f, l = p.faces[0]; p.telhado(3.6, "ardosia", (.075, .072, .078), "tabua_pe", (.12, .075, .045), jan=[(5.4, .8)], jt=("quadro", 1.2, 1.0)); p.oitao(8.2, 11.4, 2.2, "ardosia", (.075, .072, .078), "tabua_pe", (.12, .075, .045), sai=.5, jan=False)
    x = 2.2; chamine(ob, x, 2.2, p.z + .6, p.topo + 1.7, PEDRA_E, 1.35, True); ob.lampada((x + .7, 3.0, p.topo + 2.6), (1, .35, .08), 50)
    # alpendre da forja, no lado: brasas, fole e bigorna
    z = 3.0; y0, y1 = .6, 6.4; telhas(ob, (p.L + 2.0, y0 - .3, z - .55), Y, y1 - y0 + .6, V((-2.0, 0, .75)), 2.14, V((.75, 0, 2.0)), "ardosia", (.075, .072, .078))
    for y in (y0, (y0 + y1) / 2, y1): ob.mad.viga((p.L + 1.85, y, 0), (p.L + 1.85, y, z - .5), .18, .18, tom(CARV), X); ob.mad.viga((p.L + 1.85, y, 1.9), (p.L + 1.3, y, z - .35), .11, .11, tom(CARV), Y)
    ob.mad.viga((p.L + 1.9, y0 - .3, z - .55), (p.L + 1.9, y1 + .3, z - .55), .16, .18, tom(CARV), Z)
    for q in (Face((p.L + 1.25, 1.2, 0), Y, X, 2.2, 0, .85), Face((p.L, 3.4, 0), X, Y, 1.25, 0, .85)): pedras(ob, q, PEDRA_E)
    for i in range(70): ob.brilho.bola((p.L + .15 + R.random() * .95, 1.35 + R.random() * 1.9, .86 + R.random() * .07), R.uniform(.05, .1), R.choice([(1, .22, .02), (1, .42, .06), (.35, .03, .01)]), n=5, rug=.5)
    ob.lampada((p.L + .9, 2.3, 1.5), (1, .34, .08), 120); tronco(ob, (p.L + 1.0, 4.9, 0), (p.L + 1.0, 4.9, .55), .28); ob.ferro.caixa(p.L + .72, 4.55, .55, .5, .7, .10, (.10, .10, .115), .03); ob.ferro.caixa(p.L + .86, 4.7, .65, .24, .4, .14, (.10, .10, .115), .03); ob.ferro.caixa(p.L + .78, 4.3, .78, .38, 1.05, .16, (.13, .13, .15), .04)
    for i in range(4): ob.ferro.viga(f.p(3.4 + i * .28, 1.0, .06), f.p(3.4 + i * .28, 2.35, .06), .07, .03, (.35, .36, .40), Y, .01); ob.ouro.viga(f.p(3.28 + i * .28, 1.25, .07), f.p(3.52 + i * .28, 1.25, .07), .05, .05, (.45, .30, .10), Y)
    ob.mad.viga(f.p(3.2, 2.0, .05), f.p(4.5, 2.0, .05), .1, .06, tom(CARV), Y); p.placa("bigorna", forma="tabua", lado=1.25, cor=(.10, .065, .045)); p.lanternas(p.pu - p.dw - .55); barril(ob, 12.6, p.D + .5, cor=(.13, .08, .05)); caixote(ob, 13.3, p.D + .45, 0, .6, cor=(.16, .10, .06)); return p, "ferraria"


def livraria():
    p = Pele("casa_b", 19); ob = p.ob; p.andar(3.05, "tijolo", (.27, .095, .058), (1.9, 9.7), (2.6, 6.8), ("losango", 1.45, 1.35), None); f, l = p.faces[0]; p.andar(2.6, "enxaimel", (.50, .53, .50), (2.0, 6.0, 10.4), (2.7, 6.9), folhas=(.045, .09, .17), avanco=.36, desenho="k"); p.telhado(3.8, "ardosia", AZUL, "tijolo", (.27, .095, .058), jan=[(4.8, .8)], jt=("arco", 1.0, 1.7)); p.oitao(4.2, 8.0, 2.8, "ardosia", AZUL, "enxaimel", (.50, .53, .50), sai=.3, desenho="arco", jt=("redonda", 1.15, 1.15))
    chamine(ob, 9.4, 2.4, p.z + 1, p.topo + .9, (.27, .095, .058)); p.placa("livro", forma="tabua", cor=(.05, .08, .15)); p.lanternas(p.pu - p.dw - .5, p.pu + p.dw + 1.4)
    for i in range(3): ob.mad.caixa(7.75 + i * .02, p.D + .25, .1 + i * .32, 1.15, .42, .03, tom(CARV)); [ob.pano.caixa(7.8 + j * .1 + R.uniform(0, .02), p.D + .28, .13 + i * .32, .075, .30, R.uniform(.19, .27), R.choice([(.30, .04, .04), (.04, .10, .25), (.06, .20, .09), (.35, .22, .06)]), .01) for j in range(10)]
    ob.mad.caixa(7.68, p.D + .22, 0, .06, .48, 1.05, tom(CARV)); ob.mad.caixa(8.96, p.D + .22, 0, .06, .48, 1.05, tom(CARV)); moita(ob, 1.0, p.D + .45, .4); hera(ob, p.faces[0][1], .3, 3.0, 0, 2.9, 700, 5); return p, "livraria"


def druida():
    p = Pele("casa_a", 23); ob = p.ob; p.andar(3.0, "tora", (.15, .095, .055), (1.8, 8.7), (3.0, 6.9), ("redonda", 1.15, 1.15), peitoril=1.05); f, l = p.faces[0]; g = p.telhado(3.6, "palha", (.23, .21, .085), "tora", (.15, .095, .055), jan=[(4.7, .8)], jt=("redonda", 1.2, 1.2), e=.7)
    z, alt, _ = p.gz; L, D = p.L, p.D; comp = math.hypot(D / 2 + .7, alt + alt / (D / 2) * .7)                   # o telhado virou canteiro: musgo, samambaia e flores
    for i in range(6200):
        x = R.uniform(-.7, L + .7); t = R.random(); s = V((x, D + .7 - (D / 2 + .7) * t, z - alt / (D / 2) * .7 + (alt + alt / (D / 2) * .7) * t + .36)); d = noise.noise(V((x * .45, t * 3, 5)))
        if d < -.08: continue
        folhinha(ob, s + Z * R.uniform(-.05, .14), R.uniform(.05, .11), tom(R.choice([(.55, .12, .30), (.62, .50, .10), (.38, .18, .55)]) if d > .22 and R.random() < .22 else mist((.045, .11, .03), (.13, .21, .05), R.random()), .3), V((0, .6, .8)))
    hera(ob, l, .1, D, 0, 3.0, 1500, 9); hera(ob, f, 0, 3.0, 0, 3.0, 700, 2, flor=(.6, .2, .45)); hera(ob, f, 6.6, L, 0, 3.0, 800, 4, flor=(.6, .2, .45)); chamine(ob, 2.0, 2.3, p.z + 1, p.topo + .8, PEDRA); p.placa("folha", forma="redonda", cor=(.19, .13, .06)); p.lanternas(p.pu - p.dw - .5)
    for x, y, r in ((7.4, D + .55, .45), (9.6, D + .5, .5), (.9, D + .5, .45), (L + .5, 1.2, .5), (L + .5, 7.6, .55)): moita(ob, x, y, r, 330, (.06, .17, .05), R.choice([(.6, .15, .35), (.65, .5, .12), (.4, .2, .6)]))
    for i in range(9): a = R.uniform(0, 6); x, y = 8.5 + R.uniform(-.35, .35), D + .75 + R.uniform(-.2, .2); h = R.uniform(.12, .28); ob.liso.tubo([(x, y, 0), (x, y, h)], .035, (.62, .56, .44), 8); ob.liso.bola((x, y, h), .10, (.48, .05, .04), (1, 1, .6), 7)
    return p, "druida"


def escriba():
    p = Pele("casa_a", 29); ob = p.ob; p.andar(3.0, "pedra", PEDRA, (1.7,), (2.4, 5.0), ("arco", 1.0, 1.75), None, peitoril=.8, musgo=.08); f, l = p.faces[0]; p.andar(2.5, "enxaimel", (.50, .46, .52), (1.8, 5.1), (2.2, 5.0), folhas=(.10, .05, .17), avanco=.3, desenho="v"); p.telhado(3.4, "ardosia", (.105, .065, .19), cor_p=(.50, .46, .52), jan=[(4.4, .8)]); p.lucarna(3.3, 1.1, "ardosia", (.105, .065, .19))
    c = (p.L - 1.0, p.D - 1.0); torre_redonda(ob, c, 1.85, 0, 8.6, PEDRA, [(55, 1.0, .8, 1.5), (30, 4.4, .8, 1.5), (100, 6.4, .75, 1.4), (10, 6.6, .75, 1.4)], musgo=.06); ob.pedra.tubo([(*c, 8.5), (*c, 8.75)], 2.05, PEDRA_C, 40); cone(ob, c, 1.85, 8.75, 4.6, "ardosia", (.105, .065, .19), .10); p.topo = 13.9
    for r, z, a in ((1.05, 12.2, .5),): ob.ouro.tubo([(c[0] + math.cos(t * .3) * r, c[1] + math.sin(t * .3) * r, 9.0 + z * 0 + 2.8 + .28 * math.sin(t * .3)) for t in range(22)], .035, (.75, .55, .18), 8)
    p.placa("livro", forma="escudo", cor=(.09, .05, .14), z=2.95); p.lanternas(p.pu - p.dw - .5); chamine(ob, 1.5, 2.2, p.z + 1, p.z + 4.3, PEDRA); barril(ob, 1.0, p.D + .5); return p, "escriba"


def taverna():
    p = Pele("casa_b", 31); ob = p.ob; p.andar(3.0, "pedra", PEDRA, (2.0, 9.9), (2.6, 6.6), ("losango", 1.6, 1.3), None, musgo=.1); f, l = p.faces[0]; p.andar(2.6, "enxaimel", (.58, .42, .25), (1.7, 4.4, 8.0, 10.9), (2.4, 4.9, 7.4), folhas=(.10, .15, .05), flores=FLOR, avanco=.48); p.telhado(3.7, "bico", (.25, .07, .035), cor_p=(.58, .42, .25), jan=[(3.6, .7), (6.2, .7)])
    for a, b in ((.9, 4.6), (7.8, 11.5)): p.oitao(a, b, 2.5, "bico", (.25, .07, .035), "enxaimel", (.58, .42, .25), sai=.18, desenho="arco", jt=("quadro", 1.0, 1.05))
    chamine(ob, 5.6, 2.2, p.z + 1, p.topo + 1.2, PEDRA, .8, True); p.placa("caneca", forma="tabua", lado=1.3); p.lanternas(p.pu - p.dw - .5, p.pu + p.dw + 1.7, .7)
    barril(ob, 8.1, p.D + .5, 0, .36, .95); barril(ob, 8.85, p.D + .55, 0, .36, .95); barril(ob, 8.05, p.D + .5, .98 + .30, .30, .8, deitado=(1, 0, 0)); barril(ob, .9, p.D + .5); ob.mad.caixa(2.0, p.D + .55, .42, 1.9, .34, .07, tom(PINHO)); [ob.mad.caixa(x, p.D + .6, 0, .1, .24, .42, tom(CARV)) for x in (2.15, 3.65)]
    for i in range(9): x = 1.2 + i * 1.25; ob.brilho.bola((x, p.D + 1.0, 2.55 - .22 * math.sin(math.pi * ((i % 3) + .5) / 3)), .07, (1, .55, .15), n=6)
    ob.ferro.tubo([(.8 + i * .33, p.D + 1.0, 2.68 - .22 * abs(math.sin(math.pi * i * .33 / 3.75))) for i in range(33)], .012, (.08, .06, .05), 5); [ob.mad.viga((x, p.D + 1.0, 0), (x, p.D + 1.0, 2.75), .1, .1, tom(CARV), Y) for x in (.8, 11.36)]; return p, "taverna"


def oficios():
    """Casa dos Ofícios: onde se contrata gente (game/empregados.gd). Mural de anúncios e ferramentas na frente."""
    p = Pele("casa_b", 43); ob = p.ob; VERDE = (.035, .13, .115); p.andar(3.0, "pedra", PEDRA, (1.9, 10.0), (2.6, 6.8), ("arco", 1.2, 1.5), None, musgo=.08); f, l = p.faces[0]; p.andar(2.6, "enxaimel", (.66, .50, .26), (1.8, 5.9, 10.3), (2.6, 6.9), folhas=VERDE, flores=FLOR, avanco=.42, desenho="v"); p.telhado(3.7, "bico", (.30, .13, .045), jan=[(4.7, .8)]); p.lucarna(3.2, 1.2, "bico", (.30, .13, .045)); p.lucarna(8.9, 1.2, "bico", (.30, .13, .045))
    chamine(ob, 9.6, 2.3, p.z + 1, p.topo + 1., PEDRA); p.placa("oficio", forma="redonda", lado=1.2, cor=VERDE); p.lanternas(p.pu - p.dw - .5, p.pu + p.dw + 1.5)
    x0, y = 7.9, p.D + .42      # mural de vagas
    for x in (x0, x0 + 1.7): ob.mad.caixa(x, y, 0, .1, .1, 2.15, tom(CARV), .015)
    ob.mad.caixa(x0 + .08, y + .02, .85, 1.64, .06, 1.05, tom(PINHO), .01); ob.mad.prisma([(x0 - .15, y - .16, 2.08), (x0 - .15, y + .05, 2.36), (x0 - .15, y + .26, 2.08)], (2.1, 0, 0), tom(CARV))
    for i, (u, v) in enumerate(((.16, 1.42), (.52, 1.36), (.92, 1.45), (1.26, 1.36), (.22, .96), (.62, .92), (1.02, .98), (1.34, .93))): ob.pano.caixa(x0 + .08 + u, y + .085, v, .26, .012, .34, R.choice([(.70, .62, .44), (.64, .55, .36), (.74, .68, .54)]), .002); ob.ferro.caixa(x0 + .19 + u, y + .097, v + .29, .03, .012, .03, (.4, .05, .04), .003)
    for i, x in enumerate((1.0, 1.32, 1.62)): ob.mad.tubo([(x, p.D + .62, 0), (x + .06, p.D + .12, 1.75)], .024, tom(PINHO), 8)      # pá, enxada e vassoura encostadas
    ob.ferro.caixa(.93, p.D + .56, .0, .2, .05, .28, (.26, .26, .28), .02); ob.ferro.caixa(1.28, p.D + .10, 1.68, .2, .22, .03, (.26, .26, .28), .01); caixote(ob, 2.3, p.D + .55, 0, .6, .15); saco(ob, 3.05, p.D + .5, cor=(.46, .37, .24)); barril(ob, 10.6, p.D + .5); moita(ob, 11.5, p.D + .45, .40, flor=(.62, .45, .10)); return p, "oficios"


def olaria():
    p = Pele("casa_b", 37); ob = p.ob; p.andar(3.1, "reboco", (.50, .25, .115), (2.0, 9.8), (2.6, 6.8), ("quadro", 1.2, 1.15), (.055, .17, .17), musgo=.05); f, l = p.faces[0]; p.telhado(3.1, "canal", (.38, .17, .075), "reboco", (.50, .25, .115), jan=[(4.6, .8)], jt=("redonda", 1.1, 1.1), eixo="x"); p.lucarna(3.0, .9, "canal", (.38, .17, .075), cor_p=(.50, .25, .115)); p.lucarna(9.4, .9, "canal", (.38, .17, .075), cor_p=(.50, .25, .115))
    for q in (f, l): [ob.reboco.bloco(q.p(u, 2.35, -.02), q.u * .34, q.n * .035, Z * .34, (.60, .52, .36) if i % 2 else (.055, .17, .17), .01) for i, u in enumerate([.2 + .36 * k for k in range(int(q.w / .36))]) if any(a <= u and u + .34 <= b for a, b in q.livres(2.5))]
    def anf(x, y, h, c): k = h / 1.1; perfil = [(0, .16), (.10, .27), (.35, .40), (.60, .42), (.80, .30), (.92, .16), (1.0, .15), (1.1, .21)]; ob.liso.tubo([(x, y, z * k) for z, _ in perfil], [r * k for _, r in perfil], tom(c, .12), 20); ob.liso.tubo([(x, y, .5 * k), (x, y, .58 * k)], .425 * k, tuple(q * .5 for q in c), 20, False)
    for x, y, h, c in ((8.0, .6, 1.25, (.40, .15, .065)), (8.75, .75, .9, (.46, .24, .11)), (9.5, .5, 1.1, (.08, .20, .22)), (10.4, .7, .75, (.42, .17, .08)), (11.2, .5, 1.3, (.44, .20, .09)), (1.0, .55, 1.1, (.40, .15, .065)), (1.7, .75, .7, (.52, .40, .22))): anf(x, p.D + y, h, c)
    # forno de barro no lado
    cy = 4.2; ob.reboco.grade(lambda u, v: V((p.L + .1 + 1.25 * math.cos(u * 1.57) * math.sin(-.2 + v * 3.54), cy - 1.35 * math.cos(u * 1.57) * math.cos(-.2 + v * 3.54), 1.9 * math.sin(u * 1.57))), 14, 34, lambda u, v: tom((.38, .20, .10), .07)); ob.brilho.prisma([V((p.L + 1.29, cy + .1 + math.cos(i * math.pi / 10) * .38, .15 + math.sin(i * math.pi / 10) * .62)) for i in range(11)], X * .03, (1, .32, .05)); ob.lampada((p.L + 1.9, cy, .8), (1, .4, .1), 50); ob.telha.tubo([(p.L + .2, cy, 1.8), (p.L + .2, cy, 2.6)], [.22, .17], (.30, .13, .07), 14)
    chamine(ob, 5.6, 2.0, p.z + .8, p.topo + .8, (.36, .15, .08)); p.placa("anfora", forma="redonda", lado=1.15); p.lanternas(p.pu - p.dw - .5); return p, "olaria"


def serraria():
    p = Pele("casa_a", 41); ob = p.ob; p.andar(3.1, "tabua", (.21, .125, .065), (1.8, 8.7), (2.7,), ("quadro", 1.2, 1.1), (.13, .075, .04)); f, l = p.faces[0]; p.telhado(3.8, "tabuinha", (.17, .115, .07), "tabua_pe", (.21, .125, .065), jan=[(4.7, .9)], jt=("quadro", 1.4, 1.1), e=.65); chamine(ob, 1.8, 2.2, p.z + 1.2, p.topo + .7, PEDRA); p.lucarna(7.6, 1.2, "tabuinha", (.17, .115, .07), cor_p=(.21, .125, .065))
    for k, n in ((0, 6), (1, 5), (2, 4), (3, 2)):                                           # pilha de toras no lado
        for i in range(n): r = .23; y = 4.6 + (i + k * .5) * r * 2.02; tronco(ob, (p.L + .15, y, r + k * r * 1.76), (p.L + 1.55 + R.uniform(-.1, .1), y, r + k * r * 1.76), r * R.uniform(.92, 1.0))
    for y in (4.2, 7.5): ob.mad.viga((p.L + .8, y, 0), (p.L + .8, y, 1.5), .12, .12, tom(CARV), Y)
    for i in range(7): ob.mad.caixa(6.8 + R.uniform(-.05, .05), p.D + .25 + R.uniform(0, .05), i * .09, 2.5, .55, .07, tom((.42, .27, .13), .2), .008)
    tronco(ob, (9.9, p.D + .55, 0), (9.9, p.D + .55, .5), .32); ob.mad.viga((9.9, p.D + .55, .5), (10.4, p.D + .55, 1.2), .045, .045, tom(PINHO), Y); ob.ferro.bloco((9.72, p.D + .50, .42), (.26, 0, .1), (0, .06, 0), (.08, 0, .26), (.4, .41, .45), .01); p.placa("serra", forma="tabua", cor=(.32, .19, .09)); p.lanternas(p.pu - p.dw - .5); return p, "serraria"


def correio():
    p = Pele("casa_a", 43); ob = p.ob; cor = (.31, .12, .065); p.andar(3.0, "tijolo", cor, (1.7, 8.6), (2.6, 6.4), ("arco", 1.0, 1.7), None, peitoril=.85); f, l = p.faces[0]; p.andar(2.5, "tijolo", cor, (1.7, 5.2, 8.6), (2.6, 6.4), ("quadro", 1.0, 1.3)); p.telhado(3.0, "ardosia", (.05, .13, .14), "tijolo", cor, jan=[(4.6, .7)], jt=("redonda", 1.0, 1.0))
    for z in (3.0,): ob.pedra.caixa(-.02, p.D, z - .1, p.L + .12, .10, .22, PEDRA_C, .03); ob.pedra.caixa(p.L, 0, z - .1, .10, p.D + .1, .22, PEDRA_C, .03)
    # pombal com relógio no meio do telhado
    x0, x1, y0, y1 = 3.7, 6.3, 3.0, 5.6; zb = p.z + 1.2; zt = p.z + 5.0
    for q in (Face((x0, y1, 0), X, Y, 2.6, zb, zt), Face((x1, y0, 0), Y, X, 2.6, zb, zt)): tabuas(ob, q, (.40, .34, .25)); [ob.mad.viga(q.p(u, zb, .03), q.p(u, zt, .03), .16, .1, tom(CARV), q.n) for u in (.08, 2.52)]
    q = Face((x0, y1, 0), X, Y, 2.6, zb, zt); c = q.p(1.3, zt - 1.25, .06); ob.liso.prisma([c + X * math.cos(i * math.tau / 28) * .72 + Z * math.sin(i * math.tau / 28) * .72 for i in range(28)], Y * .05, (.72, .66, .50)); [ob.ouro.bola(c + X * math.sin(i * math.tau / 12) * .58 + Z * math.cos(i * math.tau / 12) * .58 + Y * .06, .045, (.45, .30, .10), n=5) for i in range(12)]; ob.ferro.viga(c + Y * .08, c + Y * .08 + Z * .48, .05, .03, (.03, .03, .03), Y); ob.ferro.viga(c + Y * .08, c + Y * .08 + X * .34 - Z * .12, .06, .03, (.03, .03, .03), Y); ob.ouro.tubo([c + X * math.cos(i * math.tau / 28) * .74 + Z * math.sin(i * math.tau / 28) * .74 + Y * .05 for i in range(29)], .05, (.60, .42, .14), 8)
    w = Face((x1, y0, 0), Y, X, 2.6, zb, zt); [ob.liso.prisma([w.p(.55 + .75 * a + .22 * math.cos(i * math.pi / 8), zt - 1.7 + .62 * b + .30 * math.sin(i * math.pi / 8), .05) for i in range(9)], X * .02, (.02, .015, .012)) for a in range(3) for b in range(2)]; [ob.mad.caixa(x1, y0 + .3, zt - 1.76 + .62 * b, .32, 2.0, .05, tom(CARV)) for b in range(2)]
    for y, z in ((y0 + .7, zt - 1.71), (y0 + 1.7, zt - 1.09)): ob.liso.bola((x1 + .2, y, z + .12), .11, (.60, .60, .64), (1, 1.5, 1), 7); ob.liso.bola((x1 + .2, y + .14, z + .25), .06, (.50, .52, .58), n=6)
    quatro_aguas(ob, x0, x1, y0, y1, zt, 2.2, "ardosia", (.05, .13, .14), CARV, .35); p.topo = zt + 3.0; p.placa("carta", forma="tabua", cor=(.05, .11, .12)); p.lanternas(p.pu - p.dw - .5); ob.mad.caixa(7.6, p.D + .25, .55, .6, .45, .75, (.40, .05, .04), .03); ob.mad.caixa(7.8, p.D + .4, 0, .16, .16, .55, tom(CARV)); caixote(ob, 9.6, p.D + .5, 0, .6); return p, "correio"


def joalheiro():
    p = Pele("casinha_a", 47); ob = p.ob; p.andar(2.95, "pedra", PEDRA_C, (1.3, 6.4), (2.0, 4.4), ("losango", 1.15, 1.25), None); f, l = p.faces[0]; p.andar(2.3, "enxaimel", (.55, .50, .56), (1.6, 4.0, 6.5), (1.8, 4.6), folhas=(.05, .16, .19), avanco=.3, desenho="k"); p.telhado(3.4, "ardosia", (.05, .15, .18), cor_p=(.55, .50, .56), eixo="y", jan=[(4.05, .75)], jt=("arco", 1.0, 1.6)); chamine(ob, 1.0, 1.4, p.z + .6, p.topo + .5, PEDRA_C)
    ob.ouro.bola((4.0, p.D + .8, p.topo + .25), .14, (.75, .52, .16)); p.placa("gema", forma="redonda", cor=(.06, .09, .11), z=2.8, du=.55); p.lanternas(p.pu - p.dw - .4, z=2.2); toldo(ob, f, 5.3, 7.4, 2.65, .8, .4, (.04, .20, .24), (.55, .52, .45)); return p, "joalheiro"


def botica():
    p = Pele("casinha_b", 53); ob = p.ob; p.andar(2.95, "reboco", (.36, .40, .27), (1.5, 7.9), (2.0, 4.4), ("quadro", 1.15, 1.2), (.14, .05, .13), musgo=.2); f, l = p.faces[0]; p.telhado(3.8, "tabuinha", (.10, .085, .10), "enxaimel", (.36, .40, .27), jan=[(3.1, .9)], jt=("redonda", 1.0, 1.0), e=.6); p.lucarna(2.6, 1.2, "tabuinha", (.10, .085, .10), cor_p=(.36, .40, .27)); p.lucarna(6.8, 1.2, "tabuinha", (.10, .085, .10), cor_p=(.36, .40, .27))
    chamine(ob, 1.2, 1.3, p.z + 1, p.topo + .9, PEDRA_E); hera(ob, l, .1, p.D, 0, 3.4, 900, 14); p.placa("pocao", forma="escudo", cor=(.10, .06, .12), z=2.85)
    for i in range(6): x = .5 + i * .42; [folhinha(ob, V((x + R.gauss(0, .05), p.D + .25 + R.gauss(0, .05), 2.55 - R.random() * .5)), .06, tom(R.choice([(.09, .17, .05), (.22, .18, .07), (.25, .09, .22)]), .3), Y) for _ in range(40)]
    ob.mad.viga(f.p(.3, 2.62, .25), f.p(2.8, 2.62, .25), .05, .05, tom(CARV), Y); p.lanternas(p.pu - p.dw - .35, z=2.15)
    c = V((8.3, p.D + .75, 0)); ob.ferro.bola(c + Z * .42, .42, (.05, .05, .055), (1, 1, .85), 12); ob.ferro.tubo([c + Z * .70, c + Z * .80], [.36, .40], (.06, .06, .065), 24, False); ob.brilho.bola(c + Z * .72, .34, (.12, .75, .18), (1, 1, .12), 10); ob.lampada(c + Z * 1.2, (.2, 1, .35), 22); [ob.brilho.bola(c + V((R.uniform(-.2, .2), R.uniform(-.2, .2), .8 + R.random() * .3)), R.uniform(.03, .06), (.2, .9, .3), n=5) for _ in range(8)]; [ob.ferro.viga(c + V((a, b, 0)), c + V((a * .7, b * .7, .3)), .05, .05, (.05, .05, .05)) for a, b in ((.3, .2), (-.3, .2), (0, -.35))]; moita(ob, .7, p.D + .5, .4, flor=(.35, .12, .5)); return p, "botica"


def peixaria():
    p = Pele("casinha_b", 59); ob = p.ob; p.andar(3.0, "tabua", (.17, .25, .28), (1.5, 7.9), (2.0, 4.4), ("quadro", 1.15, 1.1), (.55, .50, .40)); f, l = p.faces[0]; p.telhado(3.0, "tabuinha", (.20, .18, .16), "tabua", (.17, .25, .28), jan=[(3.1, .7)], jt=("redonda", .95, .95)); chamine(ob, 1.0, 1.2, p.z + .8, p.topo + .6, PEDRA); toldo(ob, f, 6.2, 9.1, 2.75, 1.0, .5, (.06, .16, .30), (.58, .54, .44)); p.placa("peixe", forma="tabua", cor=(.30, .20, .11), esq=True, z=2.85); p.lanternas(p.pu + p.dw + .35, z=2.2)
    for i in range(2):
        x = 6.7 + i * 1.3; caixote(ob, x + .4, p.D + .55, 0, .95, 0, (.30, .22, .14), .6)
        for k in range(12): c = V((x + R.uniform(0, .8), p.D + .25 + R.random() * .6, .66)); a = R.uniform(-.5, .5); ob.liso.bola(c, .16, tom(R.choice([(.32, .42, .48), (.45, .36, .28), (.42, .17, .13)]), .2), (1.3, .38, .3), 7); ob.liso.prisma([c + V((-.2, 0, 0)), c + V((-.32, .08, .02)), c + V((-.32, -.08, .02))], Z * .02, (.25, .32, .36))
    n = 13                                                                                    # rede de pesca pendurada no lado, com boias
    for i in range(n): u = .4 + i * .42; ob.ferro.tubo([l.p(u, 2.6 - .25 * math.sin(math.pi * u / 6) - .12 * k, .10 + .02 * math.sin(k + i)) for k in range(14)], .010, (.35, .29, .18), 4); 
    for k in range(9): ob.ferro.tubo([l.p(.4 + j * .21, 2.6 - .25 * math.sin(math.pi * (.4 + j * .21) / 6) - .19 * k, .10) for j in range(25)], .010, (.35, .29, .18), 4)
    for i in range(6): ob.liso.bola(l.p(.5 + i * .95, 2.55 - .25 * math.sin(math.pi * (.5 + i * .95) / 6), .16), .10, (.50, .10, .05) if i % 2 else (.60, .56, .46), n=8)
    barril(ob, .7, p.D + .5); barril(ob, 1.4, p.D + .6, 0, .26, .6); ob.mad.viga((9.0, p.D + .2, 0), (8.6, p.D + .15, 3.2), .05, .05, tom(PINHO)); return p, "peixaria"


def quartel():
    p = Pele("loja", 61); ob = p.ob; p.andar(3.3, "pedra", PEDRA, (2.0, 5.6, 12.7), (2.6, 7.8), ("quadro", 1.0, 1.1), None, musgo=.12); f, l = p.faces[0]; p.andar(2.7, "pedra", PEDRA, (2.0, 5.6, 9.2, 12.7), (2.6, 5.4, 8.2), ("quadro", .7, 1.4)); f2, l2 = p.faces[1]; z = p.z; ob.massa.caixa(0, 0, z - .1, p.L, p.D, .1, (.17, .16, .15), .01)
    for q in (f2, l2): ameias(ob, q, z, PEDRA)
    quatro_aguas(ob, 1.2, p.L - 1.2, 1.2, p.D - 1.2, z + .35, 2.6, "ardosia", (.10, .10, .115), CARV, .3); ob.massa.caixa(1.2, 1.2, z, p.L - 2.4, p.D - 2.4, .35, (.2, .19, .17)); p.topo = z + 4.4; c = (p.L - .5, .9); torre_redonda(ob, c, 1.7, 0, z + 2.4, PEDRA, [(25, 6.8, .6, 1.2)], musgo=.05); cone(ob, c, 1.7, z + 2.4, 3.2, "ardosia", (.10, .10, .115)); p.topo = z + 6.0
    for u in (3.8, 11.0): estandarte(ob, f2, u, z - .35, 1.0, 2.9, (.30, .035, .04), simbolo="espadas")
    p.placa("espadas", forma="escudo", cor=(.14, .10, .08)); p.lanternas(p.pu - p.dw - .5, 1.0); ob.mad.viga(f.p(3.0, 1.1, .3), f.p(4.7, 1.1, .3), .08, .08, tom(CARV)); [ob.mad.viga(f.p(3.15 + i * .33, .0, .42), f.p(3.2 + i * .33, 2.6, .20), .045, .045, tom(PINHO)) or ob.ferro.viga(f.p(3.2 + i * .33, 2.55, .21), f.p(3.205 + i * .33, 2.95, .18), .08, .03, (.42, .43, .47), Y, .012) for i in range(5)]; barril(ob, 12.6, p.D + .5); return p, "quartel"


def estabulo():
    p = Pele("ferraria", 67); ob = p.ob; p.andar(3.2, "tabua_pe", (.24, .13, .065), (2.0, 5.4), (), ("quadro", 1.1, 1.0), None); f, l = p.faces[0]; p.telhado(4.0, "palha", PALHA, "tabua_pe", (.24, .13, .065), e=.7, jan=None); D = p.D
    for i, y in enumerate((1.9, 5.0, 8.1)):                                                   # baias abertas no lado, com cavalo olhando
        ob.liso.caixa(p.L + .0, y - 1.05, 1.15, .06, 2.1, 1.25, (.018, .013, .010), .01); ob.mad.caixa(p.L + .05, y - 1.1, 0, .09, 2.2, 1.15, tom((.20, .11, .055)), .02); [ob.mad.viga((p.L + .16, y - 1.0 * s, .1), (p.L + .16, y + 1.0 * s, 1.05), .13, .05, tom(CARV), X) for s in (-1, 1)]; [ob.mad.viga((p.L + .10, y + s * 1.12, 0), (p.L + .10, y + s * 1.12, 2.5), .14, .12, tom(CARV), X) for s in (-1, 1)]; ob.mad.viga((p.L + .10, y - 1.2, 2.45), (p.L + .10, y + 1.2, 2.45), .14, .14, tom(CARV), X)
        c = [(.17, .09, .045), (.32, .28, .24), (.05, .04, .038)][i]; ob.liso.tubo([(p.L - .1, y, 1.2), (p.L + .35, y, 1.75), (p.L + .55, y + .02, 2.0)], [.24, .19, .15], c, 14); ob.liso.tubo([(p.L + .50, y, 2.05), (p.L + .80, y + .05, 1.82), (p.L + 1.02, y + .08, 1.62)], [.16, .125, .095], c, 14); ob.liso.bola((p.L + 1.02, y + .08, 1.62), .10, tuple(k * .6 for k in c), n=8); [ob.liso.tubo([(p.L + .48, y + s * .08, 2.15), (p.L + .48, y + s * .11, 2.36)], [.05, .01], c, 8) for s in (-1, 1)]; [ob.palha.viga((p.L + .30 - k * .06, y, 1.98 - k * .12), (p.L + .16 - k * .06, y + R.uniform(-.1, .1), 1.75 - k * .12), .05, .05, (.03, .02, .015)) for k in range(5)]
    g = Face((p.L, 0, 0), Y, X, D, p.z, p.z + 4); ob.mad.caixa(p.L, D / 2 - .9, p.z + .3, .08, 1.8, 1.7, tom((.15, .085, .045)), .02); [ob.mad.viga((p.L + .1, D / 2 - .85 * s, p.z + .35), (p.L + .1, D / 2 + .85 * s, p.z + 1.95), .13, .05, tom(CARV), X) for s in (-1, 1)]
    for x, y, r in ((2.0, .8, .62), (3.4, .85, .62), (2.7, .9, .62)): z = .62 if x != 2.7 else 1.62; ob.palha.tubo([(x, D + y - .5, z), (x, D + y + .5, z)], r, PALHA, 24); [ob.palha.viga((x + math.cos(a) * r, D + y + R.uniform(-.5, .5), z + math.sin(a) * r), (x + math.cos(a) * (r + .1) + R.uniform(-.1, .1), D + y + R.uniform(-.5, .6), z + math.sin(a) * (r + .05)), .015, .015, tom(PALHA, .3)) for a in [R.uniform(0, 6.28) for _ in range(90)]]
    p.placa("ferradura", forma="tabua", lado=1.25); p.lanternas(p.pu - p.dw - .5); ob.mad.caixa(12.2, D + .3, 0, 1.4, .6, .55, tom(PINHO), .02); ob.agua.caixa(12.28, D + .38, .5, 1.24, .44, .02, (.06, .14, .17)); return p, "estabulo"


def moleiro():
    p = Pele("ferraria", 69); ob = p.ob; p.andar(3.2, "pedra", PEDRA_C, (2.0, 5.4), (2.4, 8.4), ("quadro", 1.1, 1.0), (.16, .10, .05), musgo=.12); f, l = p.faces[0]; D = p.D; p.telhado(4.2, "tabuinha", (.24, .15, .085), "tabua_pe", (.34, .24, .13), e=.7, jan=None); chamine(ob, 1.4, 1.6, p.z + 1.2, p.topo + .6, PEDRA_C)
    ob.liso.caixa(p.L + .0, D / 2 - .85, p.z + .25, .07, 1.7, 1.75, (.020, .014, .010), .01); [ob.mad.caixa(p.L + .06, D / 2 + s * .95 - .08, p.z + .15, .12, .16, 1.95, tom(CARV)) for s in (-1, 1)]; ob.mad.caixa(p.L + .06, D / 2 - 1.05, p.z + 2.0, .12, 2.1, .16, tom(CARV)); ob.mad.caixa(p.L + .04, D / 2 - 1.05, p.z + .12, .55, 2.1, .10, tom(PINHO))      # porta de carga no alto, por onde sobem os sacos
    ob.mad.viga((p.L - .4, D / 2, p.z + 2.75), (p.L + 1.45, D / 2, p.z + 2.75), .17, .20, tom(CARV)); ob.mad.viga((p.L + .1, D / 2, p.z + 2.15), (p.L + .95, D / 2, p.z + 2.70), .11, .11, tom(CARV)); g = V((p.L + 1.25, D / 2, p.z + 2.55)); ob.ferro.tubo([g + V((0, -.06, 0)), g + V((0, .06, 0))], .17, (.10, .095, .09), 16)
    ob.ferro.tubo([g + V((.12, 0, 0)), g + V((.12, 0, -2.35))], .022, (.36, .29, .18), 6); saco(ob, g.x + .12, D / 2, g.z - 3.05, .32, (.62, .55, .42))
    for x, inc, r in ((3.3, .34, .82), (4.55, .26, .66)):                                       # mós gastas encostadas na parede
        c = V((x, D + .28 + inc * .5, r * .97)); e = V((0, 1, .22 + inc * .3)).normalized(); ob.liso.tubo([c - e * .12, c + e * .12], r, tom((.40, .38, .35), .06), 36); ob.liso.tubo([c + e * .11, c + e * .135], r * .17, (.03, .028, .025), 18); u_ = X; v_ = e.cross(X)
        for k in range(10): a_ = k * math.pi / 5; d_ = u_ * math.cos(a_) + v_ * math.sin(a_); ob.liso.viga(c + e * .125 + d_ * r * .24, c + e * .125 + d_ * r * .92, .03, .012, (.24, .225, .21), e, .004)
    for x, y, z, s in ((11.6, .55, 0, .34), (12.4, .60, 0, .36), (13.1, .50, 0, .33), (12.0, .50, .56, .33), (12.8, .52, .58, .32)): saco(ob, x, D + y, z, s, tom((.62, .55, .42), .10))
    for cx in (.75, 1.65):                                                                      # feixes de trigo de pé
        for k in range(150): a_ = R.uniform(0, 6.28); q_ = R.random() ** .5; b_ = V((cx + math.cos(a_) * .20 * q_, D + .55 + math.sin(a_) * .18 * q_, .02)); t_ = V((cx + math.cos(a_) * .46 * q_, D + .55 + math.sin(a_) * .36 * q_, 1.15 + R.uniform(-.12, .15))); m_ = b_.lerp(t_, .45) * 1.; m_.x = cx + (m_.x - cx) * .55; ob.palha.tubo([b_, m_, t_], .012, tom(PALHA, .25), 4); ob.palha.bola(t_, .035, tom((.62, .44, .16), .2), (.8, .8, 2.3), 5)
        ob.palha.tubo([(cx, D + .55, .50), (cx, D + .55, .58)], .19, (.34, .24, .10), 14)
    p.placa("trigo", forma="tabua", lado=1.25); p.lanternas(p.pu - p.dw - .5); return p, "moleiro"


# ================================================================== grandes
def guilda():
    p = Pele("guilda", 71); ob = p.ob; p.andar(3.4, "pedra", PEDRA, (2.0, 5.2, 13.4, 16.6), (2.6, 9.6), ("losango", 1.4, 1.5), None, musgo=.08); f, l = p.faces[0]; p.andar(2.8, "enxaimel", (.60, .48, .32), (1.6, 4.4, 14.4, 17.2), (2.4, 6.2, 10.0), folhas=(.04, .08, .22), flores=FLOR, avanco=.45); p.telhado(4.6, "bico", (.23, .055, .035), cor_p=(.60, .48, .32), jan=[(4.6, .9), (7.9, .9)], jt=("quadro", 1.1, 1.2))
    g = p.oitao(6.0, 12.6, 4.6, "bico", (.23, .055, .035), "enxaimel", (.60, .48, .32), sai=.5, baixo=1.2, desenho="arco", jt=("arco", 1.5, 2.2)); f2 = p.faces[1][0]; chamine(ob, 3.2, 3.0, p.z + 1.6, p.topo + .2, PEDRA, .85); [p.lucarna(u, 1.5, "bico", (.23, .055, .035)) for u in (3.0, 15.9)]
    c = (p.L - .3, 1.2); torre_redonda(ob, c, 2.0, 0, p.z + 3.4, PEDRA, [(40, 4.6, .8, 1.5), (15, 8.2, .8, 1.5)], musgo=.06); cone(ob, c, 2.0, p.z + 3.4, 4.4, "bico", (.055, .10, .22), .08)
    for u in (7.0, 11.6): estandarte(ob, Face((0, p.D + p.av + .5, 0), X, Y, p.L, 0, 9), u, p.z + .9, 1.15, 3.2, (.035, .07, .24), simbolo="espadas")
    p.placa("espadas", forma="escudo", lado=1.45, z=3.3, du=.7); p.lanternas(p.pu - p.dw - .55, 1.0, 17.8); barril(ob, 13.2, p.D + .5); caixote(ob, 14.0, p.D + .5, 0, .65); barril(ob, 4.4, p.D + .5); p.topo = max(p.topo, p.z + 8.4); return p, "guilda"


def casa_de_guilda():
    p = Pele("guilda", 73); ob = p.ob; p.andar(3.5, "pedra", PEDRA_E, (2.2, 5.4, 13.2, 16.4), (2.6, 6.0, 9.6), ("arco", 1.15, 2.0), None, peitoril=.85, quina=(.30, .28, .26), pedra_porta=(.34, .31, .28)); f, l = p.faces[0]; p.andar(2.9, "pedra", PEDRA_E, (2.2, 5.4, 9.3, 13.2, 16.4), (2.6, 6.0, 9.6), ("quadro", 1.0, 1.5), quina=(.30, .28, .26)); f2, l2 = p.faces[1]; z = p.z; quatro_aguas(ob, 0, p.L, 0, p.D, z, 3.6, "ardosia", (.12, .03, .045), CARV, .5)
    for cx, cy in ((.6, p.D - .3), (p.L - .3, p.D - .3)): torre_redonda(ob, (cx, cy), 1.65, 0, z + 1.7, PEDRA_E, [(70, 4.6, .7, 1.4), (25, 6.6, .65, 1.3)]); ob.pedra.tubo([(cx, cy, z + 1.6), (cx, cy, z + 1.8)], 1.85, (.30, .28, .26), 36); cone(ob, (cx, cy), 1.65, z + 1.8, 3.6, "ardosia", (.12, .03, .045), .06)
    for u in (3.8, 14.8): estandarte(ob, f2, u, z - .4, 1.1, 3.4, (.22, .02, .03), simbolo="coroa")
    estandarte(ob, f2, 7.3, z - .4, .9, 2.6, (.05, .045, .06), simbolo="estrela"); estandarte(ob, f2, 11.3, z - .4, .9, 2.6, (.05, .045, .06), simbolo="estrela"); p.topo = z + 6.4; p.placa("coroa", forma="escudo", lado=1.3, z=3.35, cor=(.10, .03, .03)); p.lanternas(p.pu - p.dw - .55); chamine(ob, 5, 3, z + 1.4, z + 4.6, PEDRA_E, .8); return p, "casa_de_guilda"


def catedral():
    p = Pele("templo", 79); ob = p.ob; cor = (.42, .40, .37); p.andar(5.4, "pedra", cor, (1.9, 5.0, 12.1, 15.2), (2.2, 5.4), ("arco", 1.15, 3.3), None, peitoril=1.1, quina=(.52, .50, .46), pedra_porta=(.52, .50, .46)); f, l = p.faces[0]; TE = (.075, .085, .12); p.telhado(5.4, "ardosia", TE, "pedra", cor, jan=[(5.45, 1.0)], jt=("arco", 1.7, 2.8), e=.35)
    for u in (.35, 3.45, 6.05, 11.0, 13.65, 16.6):                                              # contrafortes com pináculos
        ob.pedra.caixa(u - .28, p.D, 0, .56, .62, 2.6, tom((.46, .44, .40), .06), .04); ob.pedra.caixa(u - .24, p.D, 2.6, .48, .42, 1.9, tom((.44, .42, .38), .06), .04); ob.pedra.caixa(u - .22, p.D, 4.5, .44, .34, 1.3, tom((.46, .44, .40), .06), .04); ob.pedra.tubo([(u, p.D + .17, 5.8), (u, p.D + .17, 7.0)], [.26, .02], (.42, .40, .37), 4)
    for u in (.4, 3.8, 7.2, 10.4): ob.pedra.caixa(p.L, u - .28, 0, .62, .56, 2.6, tom((.46, .44, .40), .06), .04); ob.pedra.caixa(p.L, u - .24, 2.6, .40, .48, 2.4, tom((.44, .42, .38), .06), .04); ob.pedra.tubo([(p.L + .2, u, 5.0), (p.L + .2, u, 6.2)], [.26, .02], (.42, .40, .37), 4)
    p.oitao(p.pu - 2.0, p.pu + 2.0, 3.6, "ardosia", TE, "pedra", cor, sai=.35, jt=("redonda", 1.9, 1.9)); q = Face((0, p.D + .35, 0), X, Y, p.L, 0, 9); r = .95; cz = p.z + .35 + r
    for i in range(12):                                                                         # rosácea
        a = i * math.tau / 12; c = q.p(p.pu + math.cos(a) * .62, cz + math.sin(a) * .62, -.05); ob.luz.prisma([c + X * math.cos(t) * .15 + Z * math.sin(t) * .15 for t in [k * math.tau / 9 for k in range(9)]], Y * .03, [(1, .12, .08), (.10, .35, 1), (1, .62, .10)][i % 3]); ob.pedra.viga(q.p(p.pu, cz, .0), q.p(p.pu + math.cos(a + .26) * .95, cz + math.sin(a + .26) * .95, .0), .05, .08, (.50, .48, .44), Y)
    x0, y0, l_ = p.L - 5.2, 1.0, 4.4; zt = 15.2                                                  # torre do sino
    vz = [(1.6, 2.8, 7.2, 9.6, False), (.75, 1.85, 11.6, 14.0, False), (2.55, 3.65, 11.6, 14.0, False)]
    for fa in (Face((x0, y0 + l_, 0), X, Y, l_, 4.0, zt, vz), Face((x0 + l_, y0, 0), Y, X, l_, 4.0, zt, vz)):
        pedras(ob, fa, cor); [janela(ob, fa, (a + b) / 2, c, b - a, d - c, "arco", luz=(1., .40, .085) if c < 10 else (.05, .04, .05)) for a, b, c, d, _ in vz]; ob.pedra.bloco(fa.p(-.1, 10.5, -.1), fa.u * (l_ + .2), Z * .3, fa.n * .3, tom((.50, .48, .44)), .04); ob.pedra.bloco(fa.p(-.15, zt - .1, -.1), fa.u * (l_ + .3), Z * .35, fa.n * .4, tom((.50, .48, .44)), .05)
    quinas(ob, x0 + l_, y0 + l_, 4.0, zt, (.52, .50, .46)); quatro_aguas(ob, x0, x0 + l_, y0, y0 + l_, zt + .2, 6.6, "ardosia", TE, CARV, .15)
    for a, b in ((0, 0), (l_, 0), (0, l_), (l_, l_)): ob.pedra.caixa(x0 + a - .35, y0 + b - .35, zt + .1, .7, .7, 1.0, tom((.48, .46, .42)), .05); ob.pedra.tubo([(x0 + a, y0 + b, zt + 1.1), (x0 + a, y0 + b, zt + 2.9)], [.42, .03], (.42, .40, .37), 4)
    c = V((x0 + l_ / 2, y0 + l_ / 2, zt + 6.8)); ob.ouro.tubo([c - Z * .3, c + Z * 1.5], .06, (.75, .52, .16), 8); ob.ouro.tubo([c + Z * .95 - (X + -Y) * .32, c + Z * .95 + (X + -Y) * .32], .055, (.75, .52, .16), 8); p.topo = zt + 7.6
    p.lanternas(p.pu - p.dw - .5, p.pu + p.dw + .5, z=2.6); ob.pedra.caixa(p.pu - 2.2, p.D, 0, 4.4, 1.2, .12, tom((.44, .42, .38)), .03); moita(ob, 2.2, p.D + .75, .4, flor=(.7, .7, .75)); moita(ob, 14.6, p.D + .75, .4, flor=(.7, .7, .75)); return p, "catedral"


def castelo():
    p = Pele("salao", 83); ob = p.ob; cor = (.36, .34, .31); Q = (.48, .455, .41); p.andar(5.2, "pedra", cor, (3.6, 7.4, 18.6, 22.0), (3.4, 8.4, 13.0), ("arco", 1.3, 2.8), None, peitoril=1.3, quina=Q, pedra_porta=Q, musgo=.06); f, l = p.faces[0]; p.andar(4.6, "pedra", cor, (3.6, 7.4, 17.8, 22.0), (3.4, 8.4, 13.0), ("arco", 1.2, 2.4), quina=Q); f2, l2 = p.faces[1]; z = p.z
    for fa, w in ((f, p.L), (l, p.D)): ob.pedra.bloco(fa.p(-.1, 5.05, -.05), fa.u * (w + .2), Z * .32, fa.n * .28, tom(Q), .05)
    ob.massa.caixa(0, 0, z - .1, p.L, p.D, .1, (.17, .16, .15), .01); [ameias(ob, q, z, cor, .8, .9, .6, .6) for q in (f2, l2)]; TE = (.055, .085, .19)
    x0, x1, y0, y1 = 3.0, p.L - 3.4, 2.4, p.D - 4.6; zk = z + 4.4                                   # torreão atrás das ameias
    vz = [(2.2, 3.3, z + 1.5, z + 3.3, False), (x1 - x0 - 3.3, x1 - x0 - 2.2, z + 1.5, z + 3.3, False), ((x1 - x0) / 2 - .55, (x1 - x0) / 2 + .55, z + 1.5, z + 3.3, False)]; vl = [(2.0, 3.1, z + 1.5, z + 3.3, False), (6.4, 7.5, z + 1.5, z + 3.3, False)]
    for q, vs in ((Face((x0, y1, 0), X, Y, x1 - x0, z, zk, vz), vz), (Face((x1, y0, 0), Y, X, y1 - y0, z, zk, vl), vl)): pedras(ob, q, cor); [janela(ob, q, (a + b) / 2, c, b - a, d - c, "arco") for a, b, c, d, _ in vs]
    quinas(ob, x1, y1, z, zk, Q); quatro_aguas(ob, x0, x1, y0, y1, zk, 4.6, "ardosia", TE, CARV, .45); ob.ouro.tubo([(x0 + (x1 - x0) / 2, (y0 + y1) / 2, zk + 4.6), (x0 + (x1 - x0) / 2, (y0 + y1) / 2, zk + 8.0)], .05, (.6, .42, .14), 8); q = Face((x0 + (x1 - x0) / 2, (y0 + y1) / 2, 0), X, Y, 3, 0, 1)
    ob.pano.grade(lambda u, v: V((x0 + (x1 - x0) / 2 + 2.3 * v, (y0 + y1) / 2 + .18 * math.sin(v * 7) * v, zk + 7.8 - 1.25 * u * (1 - .25 * v) - .2 * v)), 8, 22, lambda u, v: (.75, .52, .16) if u < .1 or u > .9 else (.42, .03, .04))
    for cx, cy, r, h in ((.5, p.D - .3, 2.35, z + 4.2), (p.L - .3, p.D - .3, 2.35, z + 4.2), (p.L - .3, .8, 2.1, z + 6.6)):
        torre_redonda(ob, (cx, cy), r, 0, h, cor, [(62, 3.2, .8, 1.6), (28, 6.6, .8, 1.6), (62, z + 1.6, .8, 1.7), (20, z + 1.6, .8, 1.7)], musgo=.05); ob.pedra.tubo([(cx, cy, h - .1), (cx, cy, h + .25)], [r + .12, r + .3], Q, 40); n = 14
        for i in range(n): a = i * math.tau / n; d = V((math.cos(a), math.sin(a), 0)); t = V((-d.y, d.x, 0)); ob.pedra.bloco(V((cx, cy, h + .22)) + d * (r - .18) - t * .30, t * .60, d * .46, Z * .78, tom(cor, .12), .035)
        cone(ob, (cx, cy), r - .55, h + .35, 5.0, "ardosia", TE, .08, e=.25); c = V((cx, cy, h + 5.4)); ob.pano.grade(lambda u, v, c=c: c + V((1.3 * v, .12 * math.sin(v * 7) * v, .9 - .7 * u * (1 - .8 * v) - .2 * v)), 6, 14, (.42, .03, .04)); ob.ouro.tubo([c - Z * .4, c + Z * 1.0], .035, (.6, .42, .14), 6)
    for u in (5.5, 9.3, 15.7, 20.2): estandarte(ob, f2, u, z - .55, 1.3, 4.6, (.38, .025, .035), simbolo="coroa")
    for u in (5.9, 10.7): estandarte(ob, l2, u, z - .55, 1.3, 4.6, (.38, .025, .035), simbolo="coroa")
    p.topo = z + 12.8; p.lanternas(p.pu - p.dw - .7, p.pu + p.dw + .7, z=3.0); ob.pedra.caixa(p.pu - 2.4, p.D, 0, 4.8, 1.0, .14, tom(Q), .03); emblema(ob, Face((0, p.D, 0), X, Y, p.L, 0, 9), p.pu, 4.0, .75, "coroa", .06); return p, "castelo"


def mansao():
    p = Pele("guilda", 89); ob = p.ob; B = (.56, .50, .40); p.andar(3.3, "pedra", (.40, .36, .30), (2.1, 5.3, 13.3, 16.5), (2.6, 6.2, 9.8), ("quadro", 1.3, 1.6), None, flores=FLOR, peitoril=.95); f, l = p.faces[0]; p.andar(2.8, "enxaimel", B, (2.0, 5.2, 9.3, 13.4, 16.6), (2.4, 6.2, 10.0), folhas=(.16, .03, .06), flores=FLOR, avanco=.25, desenho="k"); p.telhado(4.2, "bico", (.13, .045, .075), cor_p=B, jan=[(4.6, .9), (7.9, .9)])
    for a, b in ((.6, 5.8), (12.8, 18.0)): p.oitao(a, b, 3.6, "bico", (.13, .045, .075), "enxaimel", B, sai=.35, desenho="arco", baixo=.5, jt=("arco", 1.2, 1.9))
    p.lucarna(9.3, 1.4, "bico", (.13, .045, .075), w=1.6); chamine(ob, 6.6, 3.0, p.z + 1.6, p.topo + 1, (.40, .36, .30), .8); chamine(ob, 11.4, 3.0, p.z + 1.6, p.topo + 1, (.40, .36, .30), .8)
    for x in (p.pu - 1.9, p.pu + 1.9): ob.pedra.tubo([(x, p.D + 1.2, 0), (x, p.D + 1.2, .25), (x, p.D + 1.2, .26), (x, p.D + 1.2, 2.9), (x, p.D + 1.2, 2.95), (x, p.D + 1.2, 3.15)], [.30, .30, .21, .18, .28, .28], PEDRA_C, 18)      # alpendre de colunas com sacada
    ob.pedra.caixa(p.pu - 2.3, p.D, 3.15, 4.6, 1.6, .25, tom(PEDRA_C), .04); [ob.pedra.tubo([(p.pu - 2.15 + i * .33, p.D + 1.5, 3.4), (p.pu - 2.15 + i * .33, p.D + 1.5, 3.65), (p.pu - 2.15 + i * .33, p.D + 1.5, 4.1)], [.06, .095, .05], PEDRA_C, 8) for i in range(14)]; ob.pedra.caixa(p.pu - 2.3, p.D + 1.4, 4.1, 4.6, .2, .12, PEDRA_C, .03); [ob.pedra.caixa(p.pu + s * 2.2 - .1, p.D + .1, 4.1, .2, 1.5, .12, PEDRA_C, .03) for s in (-1, 1)]; [ob.pedra.tubo([(p.pu + 2.2, p.D + .25 + i * .33, 3.4), (p.pu + 2.2, p.D + .25 + i * .33, 3.65), (p.pu + 2.2, p.D + .25 + i * .33, 4.1)], [.06, .095, .05], PEDRA_C, 8) for i in range(4)]
    p.lanternas(p.pu - p.dw - .45, p.pu + p.dw + .45, z=2.4); hera(ob, l, .2, 5, 0, 3.3, 900, 21); [moita(ob, x, p.D + .55, .5, 330, (.05, .13, .05), (.7, .12, .16)) for x in (1.0, 2.3, 4.6, 5.9, 13.0, 14.3, 16.2, 17.6)]; return p, "mansao"


# ================================================================== moradas
def cabana():
    p = Pele("casa_a", 97); ob = p.ob; p.andar(2.95, "tora", (.26, .155, .08), (1.8, 8.7), (2.8, 6.8), ("quadro", 1.05, 1.05), (.12, .07, .04)); p.telhado(3.7, "palha", PALHA, "tora", (.26, .155, .08), jan=[(4.7, .9)], jt=("quadro", 1.0, .95), e=.7); f, l = p.faces[0]; chamine(ob, 1.7, 2.4, p.z + 1, p.topo + .7, PEDRA); p.lanternas(p.pu - p.dw - .5)
    for k, n in ((0, 6), (1, 5), (2, 4)): [tronco(ob, (6.9 + (i + k * .5) * .30, p.D + .12, .15 + k * .26), (6.9 + (i + k * .5) * .30, p.D + .62, .15 + k * .26), .145) for i in range(n)]
    barril(ob, .8, p.D + .55); moita(ob, p.L + .5, 1.4, .45); moita(ob, p.L + .5, 5.0, .5, flor=(.65, .55, .15)); return p, "cabana"


def chale():
    p = Pele("casa_b", 101); ob = p.ob; p.andar(3.0, "pedra", (.38, .34, .28), (1.9, 9.8), (2.6, 6.6), ("quadro", 1.2, 1.2), (.05, .13, .19), FLOR, musgo=.22); f, l = p.faces[0]; p.telhado(3.9, "palha", (.33, .235, .11), "enxaimel", (.62, .54, .40), jan=[(4.7, .9)], e=.7); chamine(ob, 9.6, 2.4, p.z + 1, p.topo + .8, PEDRA); p.lanternas(p.pu - p.dw - .5); hera(ob, l, .2, 3.4, 0, 3.0, 900, 31, flor=(.65, .15, .3)); hera(ob, f, 10.2, p.L, 0, 3.0, 420, 33, flor=(.65, .15, .3))
    for x in (1.0, 2.2, 8.4, 9.6, 11.2): moita(ob, x, p.D + .5, .38, 240, flor=R.choice([(.7, .12, .14), (.75, .6, .15), (.45, .2, .65), (.8, .78, .78)]))
    return p, "chale"


def sobrado():
    p = Pele("casa_b", 103); ob = p.ob; C = (.58, .30, .16); p.andar(3.0, "tijolo", (.29, .115, .07), (2.0, 9.8), (2.6, 6.8), ("quadro", 1.2, 1.25), (.05, .10, .055), None); f, l = p.faces[0]; p.andar(2.5, "enxaimel", C, (1.8, 4.6, 7.9, 10.6), (2.4, 4.8, 7.2), folhas=(.05, .10, .055), flores=FLOR, avanco=.38, desenho="v"); p.andar(2.3, "enxaimel", C, (1.8, 6.2, 10.6), (2.4, 7.2), folhas=(.05, .10, .055), avanco=.30, desenho="x"); p.telhado(3.6, "bico", BARRO, cor_p=C, eixo="y", jan=[(4.2, .8), (8.4, .8)], jt=("quadro", 1.0, 1.1)); p.lucarna(3.2, 1.2, "bico", BARRO, lado=True, cor_p=C); p.lucarna(6.6, 1.2, "bico", BARRO, lado=True, cor_p=C)
    chamine(ob, 9.4, 1.6, p.z + .8, p.topo + .4, (.29, .115, .07)); p.lanternas(p.pu - p.dw - .5); moita(ob, 1.2, p.D + .5, .42, flor=(.7, .12, .14)); moita(ob, 9.0, p.D + .5, .42, flor=(.75, .6, .15)); barril(ob, 11.3, p.D + .5); return p, "sobrado"


def torre_casa():
    p = Pele("casinha_a", 107); ob = p.ob; C = (.34, .33, .33); p.andar(3.0, "pedra", C, (6.4,), (2.0, 4.4), ("arco", .85, 1.6), None, peitoril=.9, musgo=.14); p.andar(2.8, "pedra", C, (2.0, 5.8), (2.0, 4.4), ("arco", .85, 1.6)); p.andar(2.5, "enxaimel", (.52, .47, .36), (1.5, 4.1, 6.7), (1.8, 4.6), folhas=(.04, .10, .20), avanco=.4, desenho="v"); L, D = p.L + p.av, p.D + p.av; quatro_aguas(ob, 0, L, 0, D, p.z, 4.6, "ardosia", (.05, .095, .18), CARV, .5); p.topo = p.z + 5.0; hera(ob, p.faces[0][1], 0, D, 0, 3, 700, 41); hera(ob, p.faces[1][1], 1.5, D, 3, 5.6, 380, 41); p.lanternas(p.pu - p.dw - .45, z=2.3); c = V((L / 2, D / 2, p.z + 4.6)); ob.ouro.tubo([c, c + Z * 1.3], .04, (.7, .5, .16), 8); ob.ouro.prisma([c + Z * 1.0 + X * a + Z * b for a, b in ((-.6, 0), (.35, .14), (.7, 0), (.35, -.14))], Y * .03, (.7, .5, .16)); moita(ob, .8, p.D + .5, .4); return p, "torre_casa"


def casa_azul():
    p = Pele("casa_a", 109); ob = p.ob; C = (.30, .40, .46); p.andar(3.0, "reboco", C, (1.7, 8.7), (2.6, 6.8), ("quadro", 1.15, 1.2), (.50, .47, .40), FLOR); p.telhado(4.4, "tabuinha", (.17, .13, .10), "enxaimel", C, eixo="y", jan=[(3.6, .7), (7.3, .7)], desenho="v"); p.lucarna(2.6, 1.3, "tabuinha", (.17, .13, .10), lado=True, cor_p=C); p.lucarna(6.6, 1.3, "tabuinha", (.17, .13, .10), lado=True, cor_p=C); chamine(ob, 8.2, 1.6, p.z + .8, p.topo + .4, PEDRA); p.lanternas(p.pu - p.dw - .5); moita(ob, 1, p.D + .5, .4, flor=(.75, .7, .2)); caixote(ob, 7.3, p.D + .5, 0, .55, .2); return p, "casa_azul"


def casa_musgo():
    p = Pele("casa_b", 113); ob = p.ob; p.andar(2.95, "pedra", (.30, .30, .25), (1.9, 9.8), (2.6, 6.8), ("quadro", 1.1, 1.15), (.16, .10, .05), musgo=.45); f, l = p.faces[0]; p.telhado(4.1, "tabuinha", (.11, .125, .07), "tabua_pe", (.19, .13, .075), jan=[(4.7, 1.0)], musgo=.30); p.lucarna(3.2, 1.3, "tabuinha", (.11, .125, .07), cor_p=(.24, .17, .10)); p.lucarna(9.0, 1.3, "tabuinha", (.11, .125, .07), cor_p=(.24, .17, .10)); chamine(ob, 5.8, 2.2, p.z + 1, p.topo + .9, (.30, .30, .25)); p.lanternas(p.pu - p.dw - .5); hera(ob, f, 8, p.L, 0, 2.9, 600, 51); hera(ob, l, 3, p.D, 0, 2.9, 800, 52); moita(ob, 1.0, p.D + .5, .45); barril(ob, 7.9, p.D + .5); return p, "casa_musgo"


def casa_vinho():
    p = Pele("casa_b", 127); ob = p.ob; C = (.62, .53, .38); p.andar(2.95, "enxaimel", C, (1.9, 9.8), (2.6, 6.8), ("losango", 1.2, 1.2), (.20, .035, .05), FLOR, desenho="x"); p.andar(2.4, "enxaimel", C, (2.0, 6.1, 10.3), (2.6, 7.0), folhas=(.20, .035, .05), avanco=.45, desenho="k"); p.telhado(3.5, "bico", VINHO, cor_p=C, jan=[(4.9, .7)]); p.oitao(.7, 4.9, 2.7, "bico", VINHO, "enxaimel", C, sai=.2, desenho="arco"); chamine(ob, 8.8, 2.2, p.z + 1, p.topo + .9, PEDRA); p.lanternas(p.pu - p.dw - .5); moita(ob, 8.6, p.D + .5, .42, flor=(.7, .12, .14)); moita(ob, 1.2, p.D + .5, .42, flor=(.8, .75, .75)); return p, "casa_vinho"


def casebre():
    p = Pele("casinha_b", 131); ob = p.ob; p.andar(2.8, "reboco", (.50, .41, .27), (1.5, 7.9), (2.2,), ("quadro", 1.0, 1.0), (.14, .08, .045)); f, l = p.faces[0]; p.telhado(3.2, "palha", (.31, .22, .10), "tabua_pe", (.20, .125, .07), jan=[(3.1, .8)], jt=("quadro", .9, .85), e=.6); chamine(ob, 1.2, 1.4, p.z + .9, p.topo + .6, PEDRA); p.lanternas(p.pu - p.dw - .35, z=2.1); saco(ob, 7.4, p.D + .5); barril(ob, 8.2, p.D + .5); moita(ob, .8, p.D + .5, .38); [tronco(ob, (p.L + .15, 3.4 + (i + k * .5) * .28, .14 + k * .25), (p.L + .7, 3.4 + (i + k * .5) * .28, .14 + k * .25), .14) for k, n in ((0, 6), (1, 5), (2, 4)) for i in range(n)]; return p, "casebre"


PELES = {f.__name__: f for f in (alfaiate, padaria, mercador, ferraria, livraria, druida, escriba, taverna, olaria, serraria, correio, joalheiro, botica, peixaria, quartel, estabulo, moleiro, oficios, guilda, casa_de_guilda, catedral, castelo, mansao, cabana, chale, sobrado, torre_casa, casa_azul, casa_musgo, casa_vinho, casebre)}
if __name__ == "__main__":
    a = sys.argv[sys.argv.index("--") + 1:]; pasta = a[0]; quais = list(PELES) if a[1] == "todas" else a[1].split(",")
    for n in quais:
        if os.path.exists(os.path.join(pasta, n + ".json")) and len(a) < 3: continue
        try: p, nome = PELES[n](); p.salva(pasta, nome, amostras=int(os.environ.get("AMOSTRAS", "96")))
        except Exception as e: import traceback; print("ERRO", n); traceback.print_exc()
