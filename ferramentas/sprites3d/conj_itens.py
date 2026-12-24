# Armas, escudos, livros, mochilas, anéis e amuletos dos conjuntos: uma receita por nível e classe.
# Arma: em pé na origem, ponta em +Z, fio para -Y; HASTE["v"] = (comprimento, onde a mão segura parado, na magia).
# Escudo e livro: modelados de frente para -Y e com o alto em +Z. Mochila: já nas costas do corpo (+Y).
from conj_base import *
import conj_base as B

HASTE = {}
X_, Y_, Z_ = V((1, 0, 0)), V((0, 1, 0)), V((0, 0, 1))
FRENTE = Matrix.Rotation(rad(-90), 4, "Z")                   # chapa desenhada em x,z vira lâmina para a frente (-Y)
I = Ctx()


def _mats():
    d, c, l = C.det, C.cor, C.luz; lz = max(l) > .02
    I.lz = lz; I.met = ferro("i_met", mis(d, (.40, .38, .36), .25), None, .30); I.esc = ferro("i_esc", mis(c, (.10, .10, .11), .4), None, .42); I.aco = mat("i_aco", (.55, .55, .58), (.16, .15, .16), 16, .26, .9, .5, .004, .7)
    I.mad = mat("i_mad", (.17, .095, .045), (.045, .022, .010), 6, .72, 0, .9, .012, .5, estica=(6, 6, .8)); I.mad2 = mat("i_mad2", (.085, .055, .035), (.020, .012, .008), 8, .8, 0, 1., .016, .5, estica=(5, 5, .7))
    I.osso = osso(); I.bri = luz("i_bri", l, 2.3) if lz else I.met; I.fogo = chama_mat("i_fogo", l if lz else (1, .4, .1)); I.gema = gema("i_gema", l if lz else (.22, .12, .06), 1.3 if lz else .0)
    I.vid = mat("i_vid", mis(l, (1, 1, 1), .3) if lz else (.3, .35, .36), l if lz else (.1, .12, .12), 4, .06, .15, .1, .003, .7, emi=l, forca=.55 if lz else 0, verniz=1.)
    I.cou = couro("i_cou", mis((.15, .075, .036), vezes(c, .9), .35)); I.pan = pano("i_pan", vezes(c, 1.3)); I.pap = mat("i_pap", (.66, .54, .34), (.38, .26, .13), 18, .85, 0, .3, .004, .2); I.car = mat("i_car", (.30, .055, .045), (.10, .012, .014), 14, .34, 0, .9, .012, .5, verniz=.7)
    I.cor = mat("i_cor", (.30, .21, .11), (.10, .06, .03), 40, .9, 0, 1., .01, .2); I.fol = mat("i_fol", mis((.10, .22, .035), vezes(d, .8), .25), (.03, .07, .012), 9, .6, 0, .5, .006, .4); I.ped = mat("i_ped", mis((.20, .20, .19), c, .3), (.05, .05, .05), 7, .85, 0, 1., .03, .6)
    I.pel = mat("i_pel", mis(vezes(d, .9), (.16, .11, .07), .3), vezes(c, .6), 30, .95, 0, .5, .01, .3, pelo=.6)


def _solda(nome, M=None):
    """uma malha só com o nome que as mãos procuram"""
    bpy.context.view_layer.update(); dg = bpy.context.evaluated_depsgraph_get(); l = []
    for o in C.lista:
        me = bpy.data.meshes.new_from_object(o.evaluated_get(dg), depsgraph=dg); me.transform(o.matrix_world); q = bpy.data.objects.new("s", me); bpy.context.scene.collection.objects.link(q); l.append(q)
    for o in C.lista: bpy.data.objects.remove(o)
    if len(l) > 1:
        with bpy.context.temp_override(active_object=l[0], object=l[0], selected_objects=l, selected_editable_objects=l): bpy.ops.object.join()
    if M is not None: l[0].data.transform(M)
    l[0].name = nome; C.lista = [l[0]]; return l[0]


# ------------------------------------------------------------------ peças comuns
def cabo(z0, z1, r, m, tipo="liso", sem=0):
    n = 34; P = [V((0, 0, z0 + (z1 - z0) * i / (n - 1))) for i in range(n)]
    if tipo == "torto": R = random.Random(sem); f = R.random() * 6; P = [p + V((math.sin(i * .33 + f) * .016, math.cos(i * .27 + f) * .018, 0)) * min(1, i / 6) for i, p in enumerate(P)]; tubo(P, [r * (1 + .22 * math.sin(i * 1.3 + f) * (i % 3 > 0) - .25 * (1 - i / n)) for i in range(n)], m, None, 10, .22, 1, 14); [ponta(P[k], P[k] + V((math.cos(k * 2.) * .045, math.sin(k * 2.) * .045, .035)), r * .45, m, n=5, S=6) for k in (9, 17, 24)]
    elif tipo == "trancado": [tubo([p + V((math.cos(i * .52 + q * TAU / 3) * r * .62, math.sin(i * .52 + q * TAU / 3) * r * .62, 0)) for i, p in enumerate(P)], r * .60, m, None, 8, .10) for q in range(3)]
    elif tipo == "vertebras":
        tubo(P, r * .45, I.mad2, None, 8); k = int((z1 - z0) / .062)
        for i in range(k):
            z = z0 + (i + .5) * (z1 - z0) / k; e = .8 + .5 * i / k; torno([(r * .5, -.022), (r * 1.15 * e, -.018), (r * .92 * e, 0), (r * 1.15 * e, .018), (r * .5, .022)], m, None, (0, 0, z), seg=12); ponta((0, r * .8, z), (0, r * 2.5 * e, z - .025), r * .45, m, n=5, S=6); [ponta((s * r * .8, 0, z), (s * r * 1.9 * e, r * .5, z + .008), r * .32, m, n=4, S=6) for s in (-1, 1)]
    else: tubo(P, r, m, None, 12, .04 if tipo == "liso" else 0)
    return P


def aneis(zs, r, m, h=.022): [torno([(r * .8, z - h), (r * 1.35, z - h * .7), (r * 1.55, z), (r * 1.35, z + h * .7), (r * .8, z + h)], m, seg=18) for z in zs]
def pega(z0, z1, r, m): [torno([(r * 1.02, z - .009), (r * 1.16, z), (r * 1.02, z + .009)], m, seg=12) for z in np.arange(z0, z1, .017)]


def lamina(P, L, esp, m, lado=(1, 0, 0), serra=0., fio=None, rf=.0045):
    """lâmina de fio duplo ao longo de P; L = larguras; o lado W+ (T x lado) é o fio"""
    P = [V(p) for p in P]; n = len(P); X = V(lado); vs = []; borda = []
    for i in range(n):
        T = (P[min(n - 1, i + 1)] - P[max(0, i - 1)]).normalized(); W = T.cross(X).normalized(); l = L[i] * (1 + (serra * (1 if i % 2 else -1)) * (0 < i < n - 1)); a = P[i] + W * l * .5; borda.append(a); vs += [a, P[i] + X * esp * .5, P[i] - W * L[i] * .5, P[i] - X * esp * .5]
    fs = [(i * 4 + j, i * 4 + (j + 1) % 4, (i + 1) * 4 + (j + 1) % 4, (i + 1) * 4 + j) for i in range(n - 1) for j in range(4)] + [(3, 2, 1, 0), tuple((n - 1) * 4 + j for j in range(4))]
    malha(vs, fs, m, False, nome="lamina"); fio and tubo(borda, rf, fio, None, 5); return borda


def foice(z, tam, larg, m, fio=None, serra=0., queda=.42, s=-1, lado=1):
    """lâmina de foice saindo do alto do cabo para a frente (-Y) e caindo em curva"""
    P = bez([(0, -s * .05, z), (0, s * tam * .45, z + tam * .22), (0, s * tam * .95, z + tam * .02), (0, s * tam * 1.02, z - tam * queda)], 24); L = [larg * (.75 + .9 * math.sin(math.pi * min(1, i / 23 * .8 + .18))) * (1 - (i / 23) ** 3) + .003 for i in range(24)]
    lamina(P, L, larg * .22, m, (s * -1, 0, 0), serra, fio); return P


def garras(z, r, h, m, n=4, fecha=.4, rr=.013, a0=.4, abre=1.):
    for i in range(n): a = a0 + TAU * i / n; e = V((math.cos(a), math.sin(a), 0)); tubo(bez([(0, 0, z - .02), e * r * .9 * abre + V((0, 0, z + h * .10)), e * r * 1.25 * abre + V((0, 0, z + h * .6)), e * r * fecha + V((0, 0, z + h))], 14), [rr * (1 - (i_ / 13) ** 1.5) + .002 for i_ in range(14)], m, None, 7, .08)


def raio(a, b, r, m, sem=0, n=8, amp=.10):
    R = random.Random(sem); a, b = V(a), V(b); L = (b - a).length; tubo([a.lerp(b, i / (n - 1)) + V((R.uniform(-1, 1), R.uniform(-1, 1), R.uniform(-.4, .4))) * L * amp * (0 < i < n - 1) for i in range(n)], [r * (1 - i / n) + .001 for i in range(n)], m, None, 5)


def aro(c, R, r, m, d=(0, -1, 0), n=40, a0=0, a1=TAU, S=7): G = olhar(d); c = V(c); tubo([c + G @ V((math.cos(a) * R, 0, math.sin(a) * R)) for a in np.linspace(a0, a1, n)], r, m, None, S)


def raios_sol(c, R0, R1, n, m1, m2, d=(0, -1, 0), r=.012):
    G = olhar(d); c = V(c); [ponta(c + G @ V((math.cos(a) * R0, 0, math.sin(a) * R0)), c + G @ V((math.cos(a) * (R1 if i % 2 == 0 else R0 + (R1 - R0) * .6), 0, math.sin(a) * (R1 if i % 2 == 0 else R0 + (R1 - R0) * .6))), r, m1 if i % 2 == 0 else m2, n=5, S=5, rug=0) for i, a in enumerate(np.linspace(0, TAU, n + 1)[:-1])]


def roda(c, r, m, d=(0, -1, 0), nd=12, esp=.014, miolo=None):
    c = V(c); G = olhar(d); aro(c, r * .82, r * .13, m, d); [caixa(c + G @ V((math.cos(a) * r, 0, math.sin(a) * r)), (r * .24, esp, r * .28), m, None, 0, G @ Matrix.Rotation(-a, 3, "Y")) for a in np.linspace(0, TAU, nd + 1)[:-1]]; [tubo([c, c + G @ V((math.cos(a) * r * .8, 0, math.sin(a) * r * .8))], r * .07, m, None, 5) for a in (.3, 2.4, 4.5)]; bola(c, r * .24, miolo or I.gema, seg=10)


def estrela(p, r, d, m, pts=4, f=.30):
    G = olhar(d); p = V(p); vs = [p + G @ V((math.sin(math.pi * i / pts) * r * (1 if i % 2 == 0 else f), 0, math.cos(math.pi * i / pts) * r * (1 if i % 2 == 0 else f))) for i in range(2 * pts)] + [p + G @ V((0, -r * .22, 0)), p + G @ V((0, r * .22, 0))]
    malha(vs, [(i, (i + 1) % (2 * pts), 2 * pts) for i in range(2 * pts)] + [((i + 1) % (2 * pts), i, 2 * pts + 1) for i in range(2 * pts)], m, False, nome="estrela")


def crescente(c, R, m, d=(0, -1, 0), a0=-140, a1=140, larg=.32, giro=0, esp=.03, fio=None):
    G = olhar(d) @ Matrix.Rotation(rad(giro), 3, "Y"); c = V(c); P = [c + G @ V((math.sin(rad(a)) * R, 0, -math.cos(rad(a)) * R)) for a in np.linspace(a0, a1, 26)]; lamina(P, [R * larg * 2 * math.sin(math.pi * i / 25) ** .8 + .002 for i in range(26)], esp, m, G @ V((0, 1, 0)), 0, fio)


def galhada(c, tam, m, r=.018, abre=1., pontas=3, folhas=None, flores=None, d=0.):
    """chifres de cervo, um de cada lado"""
    c = V(c)
    for s in (-1, 1):
        P = bez([c, c + V((s * tam * .55 * abre, d, tam * .10)), c + V((s * tam * .75 * abre, d * 2, tam * .60)), c + V((s * tam * .42 * abre, d * 2, tam * 1.05))], 18); tubo(P, [r * (1 - (i / 17) ** 1.6 * .85) for i in range(18)], m, None, 8, .12)
        for k in range(pontas):
            q = P[4 + k * (12 // pontas)]; ponta(q, q + V((s * tam * (.22 - .10 * k), -tam * .12 * (k % 2), tam * (.36 - .04 * k))), r * .7, m, arco=(s * tam * .05, 0, 0), n=7, S=7)
            if folhas: [folha(q + V((0, 0, .01)), (s * .7, (-1) ** j * .6, .5), tam * .24, folhas, larg=.5) for j in range(2)]
            if flores: flor(q + V((s * .012, -.012, .012)), (s * .4, -1, .5), tam * .11, flores, I.gema, n=5, sem=k)


def pedra(p, r, m, sem=0, esc=(1, 1, 1)): bola(p, r, m, None, esc, .34, (sem, sem * 2, sem * 3), 12).data.polygons.foreach_set("use_smooth", [False] * len(C.lista[-1].data.polygons))


def fita(p, d, comp, larg, m, sem=0, borda=None, osso=None):
    p = V(p); d = V(d).normalized(); x = d.cross(Z_); x = x.normalized() if x.length > .01 else X_
    grade(lambda u, v: p + d * (comp * (.55 * v - .15 * v * v)) - Z_ * comp * .62 * v ** 1.7 + x * ((u - .5) * larg * (1 - .4 * v) + math.sin(v * 7 + sem) * comp * .06 * v) + Z_ * math.sin(v * 9 + sem * 2) * comp * .035, 2, 18, m, osso, .003, borda=borda, rb=.0028)


def cobra(P, r, m, olhos=None, boca=True):
    """serpente grossa ao longo de P com cabeça triangular no fim"""
    n = len(P); tubo(P, [r * (.25 + .75 * min(1, i / (n * .3))) * (.85 if i > n - 4 else 1) for i in range(n)], m, None, 12, .05); d = (P[-1] - P[-3]).normalized(); G = olhar(d); c = P[-1] + d * r * 1.0; bola(c, r * 1.55, m, None, (.92, 1.35, .62), 0, G.to_euler()[:] if 0 else (0, 0, 0), 14).data.transform(Matrix.Translation(c) @ G.to_4x4() @ Matrix.Translation(-c))
    for s in (-1, 1): bola(c + G @ V((s * r * .85, -r * .8, r * .55)), r * .26, olhos or I.gema, seg=8); boca and ponta(c + G @ V((s * r * .5, -r * 1.7, -r * .3)), c + G @ V((s * r * .5, -r * 1.75, -r * 1.5)), r * .16, I.osso, n=5, S=6)
    boca and [tubo([c + G @ V((0, -r * 2, -r * .2)), c + G @ V((s * r * .15, -r * 2.9, -r * .1)), c + G @ V((s * r * .5, -r * 3.4, r * .1))], r * .08, I.car, None, 5) for s in (-1, 1)]


def helice(z0, z1, r0, r1, voltas, n=60, f=0.): return [V((math.cos(TAU * voltas * i / (n - 1) + f) * (r0 + (r1 - r0) * i / (n - 1)), math.sin(TAU * voltas * i / (n - 1) + f) * (r0 + (r1 - r0) * i / (n - 1)), z0 + (z1 - z0) * i / (n - 1))) for i in range(n)]


# ------------------------------------------------------------------ armas do Necromancer
def _an(n):
    comp, seg = 1.70, 1.0; k = 1 + .2 * C.t
    def T(c, s=None): nonlocal comp, seg; comp = c; seg = s if s else c * .58; HASTE["v"] = (comp, seg, seg + .08); return c / 2
    if n == 0:
        h = T(1.55, .86); cabo(-h + .06, h - .30, .017, I.mad); tubo([(-.07, 0, -h + .02), (.07, 0, -h + .02)], .015, I.mad); [tubo([(s * .06, 0, -h + .02), (0, 0, -h + .13)], .010, I.mad) for s in (-1, 1)]
        grade(lambda u, v: V(((u - .5) * .21 * (1 - .75 * max(0, v - .62) / .38 * abs(2 * u - 1) ** .3 * (v > .62)), .030 * math.sin(v * 2.6) - .035 * (1 - (2 * u - 1) ** 2), h - .29 + .29 * v)), 10, 12, I.esc, None, .008, borda=I.met, rb=.005); torno([(.024, h - .40), (.026, h - .30), (.045, h - .28), (.010, h - .24)], I.esc); [tubo([(math.cos(a) * .021, math.sin(a) * .021, -.02 + .006 * i + a * .002) for a in np.linspace(0, TAU, 12)], .0045, I.cor, None, 5) for i in range(9)]
    if n == 1: h = T(1.72); cabo(-h, h - .20, .026, I.osso, "vertebras"); garras(h - .22, .075, .24, I.osso, 5, .55, .015); bola((0, 0, h - .09), .050, I.gema); caveira((0, -.045, h - .27), .55, I.osso)
    if n == 2:
        h = T(1.50); cabo(-h, h - .30, .019, I.esc, "x"); aneis((-h + .05, -.10, .12, h - .34), .020, I.met); [tubo([(math.cos(a) * .058, math.sin(a) * .058, h - .30), (math.cos(a) * .058, math.sin(a) * .058, h - .12), (0, 0, h - .015)], .0075, I.met, None, 6) for a in np.linspace(0, TAU, 7)[:-1]]
        torno([(.02, h - .34), (.072, h - .31), (.066, h - .295)], I.met); torno([(.064, h - .125), (.076, h - .115), (.012, h - .005)], I.esc, seg=6, liso=False, esp=.005); ponta((0, 0, h - .02), (0, 0, h + .08), .012, I.met); bola((0, 0, h - .21), .040, I.gema); chama((0, 0, h - .22), .11, .025, I.fogo, sem=2); corrente([(.06, 0, h - .30), (.10, -.03, h - .42), (.07, 0, h - .54)], I.met, None, .026, .0045)
    if n == 3: h = T(1.80); cabo(-h, h - .05, .021, I.mad2, "torto", 3); foice(h - .10, .56, .075, I.osso, None, .10); aneis((h - .13, h - .05), .026, I.cor); caveira((0, -.03, h - .02), .62, I.osso); [ponta((0, .02, h - .12 - .05 * i), (0, .15, h - .10 - .07 * i), .012, I.osso, arco=(0, 0, .02)) for i in range(4)]; pega(-.08, .16, .021, I.cou)
    if n == 4:
        h = T(1.78); cabo(-h, h - .16, .018, I.met, "x"); aneis((-h + .04, 0, h - .20), .018, I.esc); tubo(bez([(0, 0, h - .17), (0, .06, h + .02), (0, -.12, h + .10), (0, -.24, h - .04)], 18), [.017 - .0005 * i for i in range(18)], I.met); corrente([(0, -.24, h - .04), (0, -.245, h - .20)], I.met, None, .024, .004)
        c = V((0, -.245, h - .30)); torno([(.010, -.085), (.052, -.060), (.070, -.012), (.058, .010)], I.met, None, c); torno([(.060, .018), (.056, .050), (.022, .085), (.008, .10)], I.met, None, c, onda=lambda a, i: 1); [bola(c + V((math.cos(a) * .062, math.sin(a) * .062, .014)), .012, I.bri, seg=8) for a in np.linspace(0, TAU, 9)[:-1]]; chama(c + V((0, 0, .06)), .19, .034, I.fogo, sem=4, d=(.1, .25, 1))
    if n == 5: h = T(1.72); cabo(-h, h, .023, I.mad2); aneis((-h + .04, h - .33, h - .03), .025, I.met); pega(-.12, .20, .023, I.cou); chapa([(.02, .00), (.10, .05), (.25, .12), (.31, .02), (.32, -.10), (.27, -.21), (.10, -.12), (.02, -.09)], .032, I.aco, Matrix.Translation((0, 0, h - .13)) @ FRENTE, fio=.30); foice(h - .14, .30, .055, I.aco, I.bri, 0, .55, 1); ponta((0, 0, h - .02), (0, 0, h + .16), .022, I.aco); corrente([(0, .03, h - .30), (.05, .10, h - .44), (0, .03, h - .56)], I.met, None, .028, .005)
    if n == 6:
        h = T(1.80); cabo(-h, h - .28, .024, I.osso, "vertebras"); R = random.Random(6)
        for i, (x, y, z, e) in enumerate(((0, -.075, -.16, .80), (.075, .01, -.18, .74), (-.075, .01, -.17, .74), (0, .075, -.17, .72), (0, -.02, -.02, .86), (.055, -.05, -.29, .5), (-.055, -.05, -.30, .5))): caveira((x, y, h + z), e, I.osso, d=(x * 6, y * 6 - .3, 0) if abs(x) + abs(y) > .03 else (0, -1, 0))
        [ponta((math.cos(a) * .06, math.sin(a) * .06, h - .06), (math.cos(a) * .15, math.sin(a) * .15, h + .10), .012, I.esc) for a in np.linspace(.4, TAU + .4, 6)[:-1]]; chama((0, 0, h + .04), .17, .034, I.fogo, sem=6)
    if n == 7:
        h = T(1.62, .22); lamina([(0, 0, -h + .36 + i * (2 * h - .36) / 15) for i in range(16)], [.105 - .0012 * i for i in range(14)] + [.075, .004], .024, I.aco, (1, 0, 0), .05, I.bri, .004); cabo(-h + .06, -h + .34, .017, I.cou); pega(-h + .08, -h + .32, .017, I.cor); [chifre((0, s * .02, -h + .35), [(0, s * .10, .0), (0, s * .17, .03), (0, s * .19, .12)], .022, I.met, None) for s in (-1, 1)]; caveira((-.028, 0, -h + .36), .45, I.osso, d=(-1, 0, 0)); bola((0, 0, -h + .03), .030, I.gema); [runa((s * -.013, 0, -h + .62 + .16 * i), .06, I.bri, d=(-s, 0, 0), sem=i, r=.004) for i in range(5) for s in (-1, 1)]
    if n == 8: h = T(1.78); cabo(-h, h - .10, .021, I.mad2, "torto", 8); P = helice(-h * .55, h - .10, .040, .055, 5.5, 110); P += bez([P[-1], P[-1] + V((0, -.02, .10)), (0, -.02, h + .10), (0, -.16, h + .06)], 12); m = mat("verme", (.36, .11, .085), (.12, .022, .02), 20, .4, 0, .9, .012, .4, verniz=.5); tubo(P, [.012 + .026 * (i / 121) ** .7 * (1 + .12 * (i % 3 == 0)) for i in range(len(P))], m, None, 11); d = (P[-1] - P[-2]).normalized(); G = olhar(d); aro(P[-1], .040, .012, m, d); bola(P[-1] - d * .004, .032, I.bri, seg=10); [ponta(P[-1] + G @ V((math.cos(a) * .038, -.004, math.sin(a) * .038)), P[-1] + G @ V((math.cos(a) * .012, -.045, math.sin(a) * .012)), .007, I.osso, n=5, S=5) for a in np.linspace(0, TAU, 11)[:-1]]
    if n == 9: h = T(1.86); cabo(-h, h - .02, .021, I.esc, "x"); aneis((-h + .04, -.12, .22, h - .20), .021, I.met); pega(-.10, .20, .021, I.cou); foice(h - .10, .66, .105, I.aco, I.bri, 0, .5); crescente((0, .10, h - .06), .12, I.met, (1, 0, 0), giro=-90); bola((0, 0, h - .06), .040, I.gema); ponta((0, 0, h - .02), (0, 0, h + .17), .018, I.met)
    if n == 10:
        h = T(1.70); cabo(-h, h - .28, .024, I.car, "trancado"); 
        for s in (-1, 1):
            P = bez([(0, 0, h - .30), (0, s * .20, h - .22), (0, s * .24, h + .04), (0, s * .06, h + .17)], 16); tubo(P, [.034 * (1 - i / 22) for i in range(16)], I.osso, None, 9, .14); tubo([p + V((0, s * .006, 0)) for p in P[:12]], [.030 * (1 - i / 16) for i in range(12)], I.car, None, 8, .1); dentes(P[2:15], [V((0, -s, .25)) for _ in P[2:15]], .085, I.osso, r=.16)
        olho((0, 0, h - .16), .050, d=(-1, -.4, 0), palp=I.car); pega(-.10, .16, .024, I.cou)
    if n == 11: h = T(1.48); cabo(-h, h - .26, .021, I.met, "x"); aneis((-h + .03, -.16, .16, h - .30), .023, I.met); torno([(.022, h - .30), (.060, h - .24), (.070, h - .20)], I.met); caveira((0, -.02, h - .13), .95, I.osso); torno([(.080, h - .075), (.088, h - .060), (.092, h - .045)], I.met, esp=.006); [(ponta((math.cos(a) * .088, math.sin(a) * .088 - .005, h - .05), (math.cos(a) * .115, math.sin(a) * .115 - .005, h + .06), .012, I.met, n=5, S=6), bola((math.cos(a) * .092, math.sin(a) * .092 - .005, h - .055), .010, I.gema, seg=8)) for a in np.linspace(0, TAU, 9)[:-1]]; pega(-.10, .12, .021, I.cou)
    if n == 12:
        h = T(2.05, 1.02); cabo(-h, h - .36, .019, I.esc, "x"); lamina([(0, 0, h - .38 + .042 * i) for i in range(12)], [.02, .07, .115, .13, .12, .105, .09, .075, .06, .042, .022, .002], .026, I.aco, fio=I.bri); caveira((0, -.02, h - .42), .55, I.osso); [pena((0, s * .02, h - .46), (0, s, -.35 - .4 * k), .24 - .03 * k, I.osso, cima=(1, 0, 0)) for s in (-1, 1) for k in range(3)]; [fita((0, .02, h - .50), (.3 * s, 1, 0), .42, .05, I.pan, s, None) for s in (-1, 1)]; ponta((0, 0, -h + .05), (0, 0, -h - .05), .018, I.met); aneis((-.2, .18), .019, I.met)
    if n == 13:
        h = T(1.80); m = mat("abis", (.055, .022, .085), (.012, .006, .02), 16, .35, .1, .9, .012, .5, verniz=.5); cabo(-h, h - .22, .024, m, "trancado"); garras(h - .24, .13, .36, m, 5, .35, .024); olho((0, 0, h - .06), .072, d=(0, -1, .15), palp=m); [tentaculo((math.cos(a) * .03, math.sin(a) * .03, h - .26), (math.cos(a), math.sin(a), -.7), .30, .014, m, sem=i) for i, a in enumerate(np.linspace(0, TAU, 7)[:-1])]
    if n == 14: h = T(1.76); cabo(-h, h - .24, .017, I.esc, "torto", 14); aro((0, 0, h - .08), .135, .017, I.bri, (1, 0, 0)); [tubo([(0, 0, h - .22), (0, s * .06, h - .10), (0, -s * .05, h - .04), (0, s * .02, h + .05)], .013, I.bri) for s in (1,)]; tubo([(0, -.13, h - .08), (0, .13, h - .08)], .012, I.bri); [ponta((0, math.cos(a) * .14, h - .08 + math.sin(a) * .14), (0, math.cos(a) * .22, h - .08 + math.sin(a) * .22), .013, I.esc) for a in np.linspace(0, math.pi, 5)]; corrente([(0, .02, h - .24), (.05, .09, h - .42), (0, .03, h - .62), (0, .02, h - .75)], I.bri, None, .034, .006); pega(-.10, .18, .020, I.cou); chama((0, 0, h - .08), .16, .03, I.fogo, sem=3)
    if n == 15: h = T(1.88); cabo(-h, h, .022, I.mad2, "torto", 15); foice(h - .10, .64, .10, ferro("verd", (.16, .22, .08)), I.bri, .10, .5); caveira((0, -.02, h + .02), .68, I.osso); [grade(lambda u, v, s=s: V((s * (.02 + .20 * v), .03 + .10 * v + (u - .5) * .10 * math.sin(math.pi * (v * .8 + .1)), h - .02 + .13 * v - (u - .5) * .14)), 4, 8, I.vid, None, .002) for s in (-1, 1)]; [(tubo([(0, -.14 - .11 * i, h + .02 - .02 * i * i), (0, -.14 - .11 * i, h - .07 - .02 * i * i)], [.004, .002], I.bri, None, 5), bola((0, -.14 - .11 * i, h - .08 - .02 * i * i), .012, I.bri, seg=8)) for i in range(4)]
    if n == 16: h = T(1.95); cabo(-h, h - .02, .025, I.osso, "vertebras"); foice(h - .08, .74, .115, I.aco, I.bri, .06, .52); foice(h - .16, .34, .06, I.osso, None, 0, .7, 1); caveira((0, -.03, h + .02), .95, I.osso); [ponta((0, .03, h - .20 - .055 * i), (0, -.16 + .02 * i, h - .24 - .06 * i), .012, I.osso, arco=(s * .10, 0, 0)) for s in (-1, 1) for i in range(4)]; [ponta((math.cos(a) * .05, math.sin(a) * .05, h + .07), (math.cos(a) * .10, math.sin(a) * .10, h + .20), .011, I.met) for a in np.linspace(0, TAU, 6)[:-1]]
    if n == 17:
        h = T(1.98); cabo(-h, h - .34, .023, I.esc, "x"); aneis((-h + .04, -.2, .2, h - .40), .024, I.met); torno([(.024, h - .42), (.055, h - .36), (.024, h - .30)], I.met, seg=8, liso=False); lamina([(0, 0, h - .34 + .05 * i) for i in range(10)], [.03, .035, .035, .04, .075, .085, .07, .05, .025, .002], .026, I.esc, fio=I.bri)
        for s in (-1, 1): P = bez([(0, 0, h - .34), (0, s * .20, h - .34), (0, s * .18, h - .10), (0, s * .16, h + .07)], 14); lamina(P, [.040] * 9 + [.075, .065, .045, .022, .002], .026, I.esc, fio=I.bri)
        chifre_ = [chama((0, y, h - .20), .20, .030, I.fogo, sem=i) for i, y in enumerate((-.16, 0, .16))]; caveira((-.035, 0, h - .36), .55, I.osso, d=(-1, 0, 0)); caveira((.035, 0, h - .36), .55, I.osso, d=(1, 0, 0)); corrente([(0, .03, h - .42), (.05, .09, h - .60), (0, .025, h - .76)], I.bri, None, .03, .005)
    if n == 18: h = T(1.72); cabo(-h, h - .30, .022, I.met, "x"); aneis((-h + .04, -.2, .16, h - .34), .024, I.met); [pena((s * .03, .01, h - .30 + .03 * k), (s, .15, .75 - .42 * k), .34 - .05 * k, I.osso, cima=(0, -1, 0)) for s in (-1, 1) for k in range(4)]; caveira((0, -.02, h - .16), 1.10, I.osso); torno([(.094, h - .10), (.104, h - .075), (.108, h - .055)], I.met, esp=.007); [ponta((math.cos(a) * .10, math.sin(a) * .10, h - .06), (math.cos(a) * .15, math.sin(a) * .15, h + .08 + .06 * (i == 6)), .014, I.met, n=6, S=6) for i, a in enumerate(np.linspace(0, TAU, 9)[:-1])]; bola((0, -.115, h - .055), .020, I.gema); chama((0, 0, h - .05), .18, .035, I.fogo, sem=8)
    if n == 19:
        h = T(2.02); cabo(-h, h - .04, .025, I.esc, "trancado"); foice(h - .08, .82, .14, I.esc, I.bri, .08, .55); foice(h - .10, .46, .085, I.esc, I.bri, .08, .7, 1); olho((0, 0, h - .04), .070, d=(-1, -.5, 0), palp=I.esc); olho((0, 0, h - .04), .068, d=(1, -.3, 0), palp=I.esc) if 0 else None; [chama((0, -.12 - .16 * i, h + .07 - .05 * i * i * .5), .17, .026, I.fogo, sem=i, d=(0, .5, 1)) for i in range(4)]; [chifre((0, 0, h), [(s * .10, 0, .06), (s * .17, 0, .16), (s * .10, 0, .26)], .020, I.osso, None) for s in (-1, 1)]; caveira((0, -.03, h - .22), .60, I.osso)
    if n == 20:
        h = T(2.06); cabo(-h, h - .26, .032, I.osso, "vertebras"); caveira((0, -.03, h - .12), 1.30, I.osso, det=2600); [chifre((s * .07, .02, h - .05), [(s * .13, .03, .04), (s * .20, .02, .17), (s * .10, -.02, .30)], .026, I.osso, None) for s in (-1, 1)]; aro((0, .07, h - .06), .22, .011, I.bri); raios_sol((0, .07, h - .06), .23, .30, 16, I.met, I.bri, r=.010); [chama((s * .05, 0, h - .02), .24, .035, I.fogo, sem=s + 3) for s in (-1, 1)]; [tentaculo((math.cos(a) * .03, math.sin(a) * .03, h - .28), (math.cos(a), math.sin(a), -.8), .30, .013, I.car, sem=i) for i, a in enumerate(np.linspace(0, TAU, 6)[:-1])]; [bola((0, 0, -h + .3 + .3 * i), .026, I.gema, seg=10) for i in range(5)]


# ------------------------------------------------------------------ armas do Arcanista
def _aa(n):
    def T(c, s=None): s = s if s else c * .58; HASTE["v"] = (c, s, s + .08 if c > 1.2 else s); return c / 2
    if n == 0: h = T(.46, .08); cabo(-h + .10, h, .009, I.mad, "torto", 1); tubo([(0, 0, -h), (0, 0, -h + .12)], .014, I.mad2, None, 10); aneis((-h + .12, -h + .01), .013, I.met, .008); ponta((0, 0, h - .04), (.01, -.01, h + .03), .008, I.mad)
    if n == 1: h = T(1.70); cabo(-h, h - .22, .018, I.mad, "torto", 5); tubo(bez([(0, 0, h - .24), (0, .10, h - .10), (0, .04, h + .10), (0, -.13, h + .04), (0, -.10, h - .08)], 22), [.019 - .0006 * i for i in range(22)], I.mad, None, 9, .2); bola((0, -.02, h - .06), .040, I.gema); aneis((-.12, .18), .019, I.met); [tubo([(0, .03, h - .02), (0, -.02, h - .06)], .004, I.met)]
    if n == 2: h = T(1.74); cabo(-h, h - .25, .018, I.mad2); aneis((-h + .03, -.1, .2, h - .27), .019, I.met); aro((0, 0, h - .10), .13, .013, I.met, (1, -.6, 0)); aro((0, 0, h - .10), .095, .006, I.bri, (1, -.6, 0)); bola((0, 0, h - .10), .040, I.gema); [ponta(V((0, 0, h - .10)) + olhar((1, -.6, 0)) @ V((math.cos(a) * .135, 0, math.sin(a) * .135)), V((0, 0, h - .10)) + olhar((1, -.6, 0)) @ V((math.cos(a) * .19, 0, math.sin(a) * .19)), .012, I.met, n=5) for a in (0, math.pi / 2, math.pi)]
    if n == 3: h = T(1.30, .62); cabo(-h, h - .18, .017, I.mad2, "torto", 3); garras(h - .20, .065, .16, I.esc, 5, .8, .010); [pedra((math.cos(i * 2.1) * .025, math.sin(i * 2.1) * .025, h - .10 + .02 * (i % 2)), .034, mat("carvao", (.05, .03, .025), l_(1.0), 9, .8, 0, 1, .02, .3, emi=C.luz, forca=.35), i) for i in range(4)]; chama((0, 0, h - .08), .26, .045, I.fogo, sem=1, n=7); pega(-.10, .12, .018, I.cou)
    if n == 4: h = T(1.80); cabo(-h, h - .28, .016, mat("clara", (.42, .36, .28), (.18, .13, .08), 9, .6, 0, .6, .008, .5)); [tubo(helice(h - .30, h + .04, .02, .10, 1.4, 34, f), [.012 * (1 - i / 36) + .001 for i in range(34)], I.met, None, 7) for f in (0, TAU / 3, 2 * TAU / 3)]; bola((0, 0, h - .06), .042, I.gema); [fita((0, 0, h - .30), (math.cos(a), math.sin(a), 0), .50, .045, I.pan if i % 2 else pano("seda", (.75, .85, .9)), i) for i, a in enumerate((.3, 1.7, 3.0, 4.6))]; [pena((0, 0, h - .30), (math.cos(a), math.sin(a), -.5), .20, pano("plb", (.8, .85, .9))) for a in (1, 2.6, 5.5)]
    if n == 5:
        h = T(1.76); cabo(-h, h - .26, .017, I.esc, "x"); [torno([(.030, z - .008), (.036, z), (.030, z + .008)], I.met, seg=16) for z in np.arange(h - .46, h - .26, .022)]; [tubo(bez([(0, 0, h - .26), (0, s * .15, h - .22), (0, s * .13, h - .02), (0, s * .09, h + .10)], 14), [.014 - .0008 * i for i in range(14)], I.met) for s in (-1, 1)]; [bola((0, s * .09, h + .10), .018, I.gema) for s in (-1, 1)]; [raio((0, -.09, h + .10 - .09 * i), (0, .10 + .02 * i, h + .09 - .09 * i), .007, I.bri, i, 8, .13) for i in range(3)]; aneis((-.12, .16), .018, I.met)
    if n == 6: h = T(1.72); cabo(-h, h - .20, .018, I.mad2); aneis((-h + .04, -.1, .2, h - .24), .020, I.met); d = V((0, -1, .55)).normalized(); G = d.to_track_quat("Z", "Y").to_matrix(); c = V((0, 0, h - .10)); torno([(.0, -.20), (.024, -.20), (.026, -.08), (.034, -.08), (.036, .06), (.046, .06), (.048, .19), (.056, .195), (.056, .215), (.042, .215)], I.met, None, c, giro=G); bola(c + d * .205, .042, I.vid, esc=(1, 1, 1)); aro(c, .11, .008, I.met, (1, 0, 0)); [estrela(c + V((0, math.cos(a) * .11, math.sin(a) * .11)), .026, (1, 0, 0), I.bri) for a in (1.6, 3.4, 5.2)]
    if n == 7: h = T(1.78); m = mat("obs", (.030, .022, .026), (.010, .006, .008), 6, .12, .1, .5, .01, .5, verniz=1); cabo(-h, h - .24, .021, m, "torto", 7); [cristal((math.cos(a) * .02, math.sin(a) * .02, h - .28), .34 - .05 * (i % 3), .032, m, d=(math.cos(a) * .42, math.sin(a) * .42, 1)) for i, a in enumerate(np.linspace(0, TAU, 7)[:-1])]; cristal((0, 0, h - .20), .32, .034, I.vid); tubo(helice(-h * .5, h - .24, .021, .026, 4, 60), [.004 + .003 * (i % 4 == 0) for i in range(60)], I.bri, None, 5); chama((0, 0, h), .15, .03, I.fogo, sem=2)
    if n == 8: h = T(1.86); cabo(-h, h - .34, .018, I.met, "x"); aneis((-h + .03, -.2, -.1, .2, h - .36), .020, I.met); torno([(.018, h - .38), (.060, h - .32), (.030, h - .27)], I.met); [tubo(bez([(0, 0, h - .30), (0, s * .20, h - .26), (0, s * .15, h - .02), (0, s * .03, h + .14)], 16), [.015 - .0007 * i for i in range(16)], I.met) for s in (-1, 1)]; cristal((0, 0, h - .22), .22, .040, I.vid); [bola((0, s * .135, h - .16), .018, I.gema) for s in (-1, 1)]; estrela((0, 0, h + .16), .05, (1, 0, 0), I.met); [runa((-.02, 0, -.05 + .1 * i), .05, I.bri, d=(-1, 0, 0), sem=i) for i in range(3)]
    if n == 9: h = T(1.80); cabo(-h, h - .28, .017, I.met, "x"); R = random.Random(9); esp = mat("espelho", (.80, .88, .92), (.5, .6, .66), 4, .03, 1, .05, .002, .2, emi=C.luz, forca=.16); [chapa([(R.uniform(-.045, -.02), -.09), (R.uniform(.02, .05), -.06), (R.uniform(.01, .045), .07), (R.uniform(-.03, .0), .12)], .008, esp, Matrix.Translation((math.cos(a) * .10, math.sin(a) * .10, h - .10 + .05 * (i % 2))) @ Matrix.Rotation(a + math.pi / 2, 4, "Z") @ Matrix.Rotation(R.uniform(-.4, .4), 4, "X")) for i, a in enumerate(np.linspace(0, TAU, 8)[:-1])]; cristal((0, 0, h - .24), .32, .036, I.vid); garras(h - .30, .07, .12, I.met, 4, 1.4, .010); aneis((-.12, .18), .018, I.met)
    if n in (10, 19):
        h = T(1.86 if n == 10 else 2.0); cabo(-h, h - .50, .018, I.met, "x"); aneis((-h + .03, -.2, .2), .020, I.met); r = .13 if n == 10 else .16; c = V((0, 0, h - .34)); aro(c, r, .014, I.met, (1, 0, 0)); torno([(0, -.006), (r * .95, -.006), (r * .95, .006), (0, .006)], I.pap if n == 10 else I.esc, None, c, giro=Matrix.Rotation(rad(90), 3, "Y"), seg=30, liso=False); [caixa(c + V((s * .010, math.cos(a) * r * .8, math.sin(a) * r * .8)), (.006, .008, r * .20), I.bri, None, 0, Matrix.Rotation(a - math.pi / 2, 3, "X")) for a in np.linspace(0, TAU, 13)[:-1] for s in (-1, 1)]
        lamina([(0, 0, h - .34 + .055 * i) for i in range(10)], [.02, .024, .03, .06, .10, .075, .05, .03, .016, .002], .022, I.met, fio=I.bri); lamina([(0, -.03 * i, h - .34 + .012 * i) for i in range(7)], [.02, .03, .05, .04, .03, .015, .002], .020, I.met); roda(c + V((-.03, .10, -.12)), .055, I.met, (1, 0, 0)); roda(c + V((.02, -.11, -.10)), .045, I.met, (1, 0, 0)); bola(c + V((-.018, 0, 0)), .026, I.gema)
        if n == 19: chama((0, 0, h - .02), .22, .035, I.fogo, sem=5); [chama(c + V((0, math.cos(a) * r, math.sin(a) * r)), .13, .020, I.fogo, sem=i, d=(0, math.cos(a), math.sin(a) + .6)) for i, a in enumerate((.3, 1.2, 2.0, 2.9))]; [estrela(c + V((s * .02, math.cos(a) * .22, math.sin(a) * .22)), .03, (1, 0, 0), I.bri) for a, s in ((3.6, 1), (4.7, 1), (5.7, 1))]
    if n == 11: h = T(1.84); cabo(-h, h - .28, .019, I.met, "trancado"); [tubo(helice(h - .30, h + .06, .03, .16, 1.1, 30, f), [.016 * (1 - i / 32) + .002 for i in range(30)], I.esc, None, 7, .1) for f in np.linspace(0, TAU, 5)[:-1]]; olho((0, 0, h - .04), .066, d=(0, -1, .2), palp=I.esc); [raio((0, 0, h - .04), (math.cos(a) * .24, math.sin(a) * .24, h + .10 * math.sin(a * 3)), .007, I.bri, i, 7, .16) for i, a in enumerate(np.linspace(.4, TAU, 6))]; [fita((0, 0, h - .30), (math.cos(a), math.sin(a), 0), .44, .04, I.pan, a) for a in (1, 3, 5)]
    if n == 12: h = T(1.88); cabo(-h, h - .30, .019, I.met, "x"); aneis((-h + .04, -.2, .2, h - .34), .021, I.met); c = V((0, 0, h - .12)); bola(c, .070, I.bri); aro(c, .11, .012, I.met, (1, -.5, 0)); raios_sol(c, .115, .24, 16, I.met, I.bri, (1, -.5, 0), .016); chama(c, .20, .04, I.fogo, sem=1)
    if n == 13: h = T(1.62); cabo(-h, h - .26, .018, I.vid, "trancado"); crescente((0, 0, h - .08), .14, I.met, (1, -.4, 0), giro=90, fio=I.bri); bola((0, 0, h - .08), .038, I.gema); [cristal((math.cos(a) * .02, math.sin(a) * .02, h - .28), .16, .016, I.vid, d=(math.cos(a), math.sin(a), .5)) for a in np.linspace(0, TAU, 7)[:-1]]; [estrela((math.cos(a) * .17, math.sin(a) * .17, h - .02 + .06 * math.sin(a * 2)), .032, (0, -1, 0), I.bri) for a in np.linspace(.5, TAU, 5)]; [fita((0, 0, h - .28), (math.cos(a), math.sin(a), 0), .52, .05, I.pan, a, I.met) for a in (.6, 2.4, 4.4)]
    if n == 14: h = T(1.84); cabo(-h, h - .26, .024, I.ped, "torto", 14); cristal((0, 0, h - .26), .40, .055, I.vid); [cristal((math.cos(a) * .03, math.sin(a) * .03, h - .26), .20, .026, I.vid, d=(math.cos(a) * .6, math.sin(a) * .6, 1)) for a in np.linspace(0, TAU, 6)[:-1]]; [runa((math.cos(a) * .19, math.sin(a) * .19, h - .06 + .07 * math.sin(a * 2)), .10, I.bri, d=(math.cos(a), math.sin(a), 0), sem=i) for i, a in enumerate(np.linspace(0, TAU, 7)[:-1])]; [runa((-.026, 0, -.5 + .16 * i), .07, I.bri, d=(-1, 0, 0), sem=i + 3) for i in range(6)]
    if n == 15: h = T(1.88); cabo(-h, h - .30, .019, I.esc, "x"); aneis((-h + .04, -.2, .2, h - .34), .021, I.met); c = V((0, 0, h - .12)); d = (1, -.5, 0); bola(c, .095, preto()); aro(c, .108, .014, I.bri, d); raios_sol(c, .12, .25, 18, I.bri, I.met, d, .012); crescente(c, .165, I.met, d, giro=0, larg=.16)
    if n == 16: h = T(1.98); cabo(-h, h - .36, .021, I.met, "trancado"); aneis((-h + .04, -.2, .2, h - .40), .026, I.met); garras(h - .38, .15, .40, I.met, 6, .30, .020); cristal((0, 0, h - .26), .34, .058, I.vid); [aro((0, 0, h - .12), r, .007, I.bri, d) for r, d in ((.21, (.3, -.3, 1)), (.19, (1, .2, .5)))]; [runa((math.cos(a) * .23, math.sin(a) * .23, h - .12 + .07 * math.sin(a + 1)), .09, I.bri, d=(math.cos(a), math.sin(a), 0), sem=i) for i, a in enumerate(np.linspace(0, TAU, 6)[:-1])]; chama((0, 0, h + .06), .17, .03, I.fogo, sem=3)
    if n == 17: h = T(1.66); cabo(-h, h - .30, .019, I.met, "x"); aneis((-h + .04, -.2, .16, h - .34), .022, I.met); c = V((0, 0, h - .10)); bola(c, .10, pano_ceu("gal", (.03, .05, .22), (.7, .8, 1), True), seg=26); aro(c, .17, .010, I.bri, (.4, -.4, 1)); aro(c, .20, .006, I.met, (.4, -.4, 1)); estrela(c + V((0, 0, .18)), .075, (0, -1, 0), I.bri, 4); [estrela(c + V((math.cos(a) * .20, math.sin(a) * .20, .08 * math.sin(a * 2 + 1))), .034, (0, -1, 0), I.bri) for a in np.linspace(0, TAU, 7)[:-1]]; garras(h - .32, .06, .13, I.met, 4, 1.5, .012)
    if n == 18: h = T(2.0); cabo(-h, h - .38, .020, I.met, "x"); aneis((-h + .04, -.2, -.1, .2, h - .42), .023, I.met); c = V((0, 0, h - .15)); [tubo(bez([(0, 0, h - .40), (0, s * .30, h - .34), (0, s * .24, h + .02), (0, s * .03, h + .14)], 18), [.018 - .0006 * i for i in range(18)], I.met) for s in (-1, 1)]; runa(c, .24, I.bri, d=(1, 0, 0), sem=18, r=.016); raios_sol(c, .15, .20, 14, I.bri, I.bri, (1, 0, 0), .006); [runa(c + V((math.cos(a) * .24, math.sin(a) * .24, .05 * math.sin(a * 2))), .08, I.bri, d=(math.cos(a), math.sin(a), 0), sem=i) for i, a in enumerate(np.linspace(.3, TAU + .3, 8)[:-1])]; cristal((0, 0, h + .10), .14, .024, I.vid)
    if n == 20: h = T(2.0, 1.0); cabo(-h, h - .95, .015, I.met, "x"); ponta((0, 0, -h + .12), (0, 0, -h - .02), .020, I.met); P = pano("pluma", (.92, .88, .95), (.62, .45, .75)); [pena((0, 0, h - .98), (s * .16, .10 * s, 1), .98, P, cima=(1, .3, 0), larg=.32, raque=I.bri) for s in (-1, 1)]; pena((0, 0, h - .98), (0, 0, 1), 1.08, P, cima=(1, 0, 0), larg=.26, raque=I.bri); aneis((-.2, .0), .018, I.met); [estrela((math.cos(i * 2.3) * (.10 + .05 * (i % 3)), math.sin(i * 2.3) * .14, h - .85 + .12 * i), .034, (0, -1, 0), I.bri) for i in range(8)]; aro((0, 0, h - .30), .20, .006, I.bri, (.3, -.3, 1)); aro((0, 0, h - .55), .15, .006, I.bri, (-.3, -.3, 1)); bola((0, 0, h - 1.0), .034, I.gema)


def l_(k): return vezes(C.luz, k)


# ------------------------------------------------------------------ armas do Druida
def _ad(n):
    def T(c, s=None): s = s if s else c * .58; HASTE["v"] = (c, s, s + .08); return c / 2
    fl = lambda z, k=8, t=.09, r=.03, m=None: [folha((math.cos(i * 2.4) * r, math.sin(i * 2.4) * r, z + .018 * i), (math.cos(i * 2.4), math.sin(i * 2.4), .45), t, m or I.fol) for i in range(k)]
    if n == 0: h = T(1.62); cabo(-h, h - .10, .020, I.mad, "torto", 2); [ponta((0, 0, h - .14), (x, y, h + z), .015, I.mad, arco=(x * .3, 0, .02), n=8) for x, y, z in ((.09, -.03, .05), (-.06, .05, .08), (.0, -.09, -.01))]; [tubo([(math.cos(a) * .022, math.sin(a) * .022, .01 * i - .06 + .001 * a) for a in np.linspace(0, TAU, 10)], .005, I.cor, None, 5) for i in range(14)]
    if n == 1: h = T(1.72); cabo(-h, h - .16, .019, I.mad, "torto", 9); tubo(helice(h - .18, h + .04, .02, .06, 1.3, 26), [.014 * (1 - i / 28) + .001 for i in range(26)], I.mad, None, 8, .2); fl(h - .20, 9); bola((0, 0, h - .05), .028, I.gema); tubo(helice(-h * .4, h - .2, .021, .021, 5, 70), .005, I.fol, None, 5)
    if n == 2: h = T(1.74); cabo(-h, h - .16, .020, I.mad2, "torto", 2); lobo((0, 0, h - .08), .95); [pena((0, .02, h - .22), (math.cos(a) * .6, .5 + .2 * math.sin(a), -1), .20, I.pel, cima=(0, 1, 0)) for a in (0, 1.5, 3.1)]; tufo((0, 0, h - .18), (0, 0, -1), .12, I.pel, n=22, abre=.8); pega(-.10, .16, .021, I.cou)
    if n == 3: h = T(1.80); cabo(-h, h - .26, .022, I.mad, "trancado"); [tubo(bez([(0, 0, h - .28), (math.cos(a) * .15, math.sin(a) * .15, h - .22), (math.cos(a + .8) * .14, math.sin(a + .8) * .14, h - .02), (math.cos(a + 1.6) * .03, math.sin(a + 1.6) * .03, h + .06)], 16), [.018 * (1 - i / 18) + .002 for i in range(16)], I.mad, None, 8, .22) for a in np.linspace(0, TAU, 5)[:-1]]; bola((0, 0, h - .10), .045, I.gema); fl(h - .30, 10, .08, .04); [bola((math.cos(i * 1.9) * .022, math.sin(i * 1.9) * .022, -.5 + .1 * i), .020, I.fol, rug=.5, seg=8) for i in range(9)]
    if n == 4: h = T(1.76); cabo(-h, h - .14, .019, mat("clara", (.40, .32, .22), (.15, .10, .06), 9, .6, 0, .6, .01, .5)); galhada((0, 0, h - .18), .30, I.osso, .019, .95, 3); bola((0, -.02, h - .10), .034, I.gema); tufo((0, 0, h - .18), (0, 0, -1), .10, I.pel, n=18, abre=.8); aneis((-.1, .16), .020, I.cou); fl(h - .22, 6, .07)
    if n == 5:
        h = T(1.74); m = mat("coral", (.62, .20, .16), (.30, .07, .08), 16, .6, 0, .9, .012, .5); cabo(-h, h - .24, .021, mat("mol", (.10, .20, .18), (.03, .07, .07), 9, .5, 0, 1, .014, .5, verniz=.4), "torto", 5); R = random.Random(5)
        def ramo(p, d, t, r, k):
            q = p + d * t; tubo([p, p.lerp(q, .5) + V((R.uniform(-1, 1), R.uniform(-1, 1), 0)) * t * .12, q], [r, r * .85, r * .7], m, None, 7, .15); k and [ramo(q, (d + V((R.uniform(-.9, .9), R.uniform(-.9, .9), .2))).normalized(), t * .72, r * .7, k - 1) for _ in range(2)] or bola(q, r * .9, m, seg=8)
        [ramo(V((0, 0, h - .26)), V((math.cos(a) * .55, math.sin(a) * .55, 1)).normalized(), .11, .015, 2) for a in (0, 1.6, 3.2, 4.8)]; bola((0, 0, h - .10), .040, I.gema); [fita((0, 0, h - .26), (math.cos(a), math.sin(a), 0), .34, .03, I.fol, a) for a in (.5, 2.6, 4.7)]
    if n == 6: h = T(1.60); cabo(-h, h - .38, .024, I.mad2); torno([(.026, h - .44), (.052, h - .32), (.075, h - .14), (.078, h - .04), (.050, h + .02), (.001, h + .03)], I.mad, seg=20, onda=lambda a, i: 1 + .07 * math.sin(a * 5 + i)); [ponta((math.cos(a) * .070, math.sin(a) * .070, h - .10 - .07 * (i % 3)), (math.cos(a) * .17, math.sin(a) * .17, h - .12 - .07 * (i % 3)), .015, I.osso, arco=(0, 0, .03)) for i, a in enumerate(np.linspace(0, TAU, 10)[:-1])]; aneis((h - .38, h - .20), .052, I.cou); tufo((0, 0, h - .38), (0, 0, -1), .16, I.pel, n=26, abre=.8); pega(-.14, .16, .025, I.cou)
    if n == 7: h = T(1.72); cabo(-h, h - .24, .020, I.mad, "torto", 7); fav((0, 0, h - .10), .12, .17); [garras(h - .30, .13, .38, I.mad, 4, .30, .014)]; [abelha((math.cos(a) * .19, math.sin(a) * .19, h - .10 + .08 * math.sin(a * 2)), .035, a) for a in (.4, 2.0, 3.6, 5.2)]; [tubo([(math.cos(a) * .08, math.sin(a) * .08, h - .18), (math.cos(a) * .08, math.sin(a) * .08, h - .26 - .03 * i)], [.010, .003], I.gema, None, 7) for i, a in enumerate((.8, 2.5, 4.4))]
    if n == 8: h = T(1.84); cabo(-h, h - .30, .021, I.mad2, "torto", 8); [cristal((math.cos(a) * .02, math.sin(a) * .02, h - .34), .30 + .08 * (i % 2), .032, I.vid, d=(math.cos(a) * .45, math.sin(a) * .45, 1)) for i, a in enumerate(np.linspace(0, TAU, 7)[:-1])]; cristal((0, 0, h - .32), .50, .046, I.vid); [cristal((math.cos(i * 2) * .02, math.sin(i * 2) * .02, -.3 + .17 * i), .08, .012, I.vid, d=(math.cos(i * 2), math.sin(i * 2), .4)) for i in range(5)]; tufo((0, 0, h - .32), (0, 0, -1), .14, mat("neve", (.62, .70, .76), (.35, .42, .5), 20, .9, pelo=.6), n=24, abre=.8)
    if n == 9: h = T(1.80); cabo(-h, h - .12, .019, I.mad2, "torto", 1); m = mat("cobra", vezes(C.det, .8), vezes(C.cor, .6), 34, .36, 0, .8, .008, .4, verniz=.5); P = helice(-h * .5, h - .12, .038, .046, 4.5, 90); P += bez([P[-1], P[-1] + V((0, 0, .12)), (0, .10, h + .12), (0, -.05, h + .16), (0, -.14, h + .09)], 14); cobra(P, .026, m); bola((0, 0, h - .05), .030, I.gema)
    if n == 10: h = T(1.78); cabo(-h, h - .16, .019, I.mad2, "torto", 10); corvo((0, 0, h - .08), .95); m = I.pan; pn = mat("pluma", (.035, .035, .06), (.09, .09, .16), 14, .35, .1, .6, .006, .4); [pena((0, .01, h - .18), (math.cos(a), math.sin(a) + .2, -.55), .27, pn, cima=(0, 0, 1)) for a in np.linspace(0, TAU, 9)[:-1]]; pega(-.10, .16, .020, I.cou); garras(h - .20, .05, .07, I.osso, 4, 1.7, .010)
    if n == 11: h = T(1.82); cabo(-h, h - .26, .021, I.mad, "trancado"); galhada((0, 0, h - .24), .30, I.mad, .016, .85, 3, I.fol, _petala()); flor((0, -.02, h - .10), (0, -1, .5), .11, _petala(), I.gema, n=7); tubo(helice(-h * .6, h - .2, .030, .034, 6, 90), .007, I.fol, None, 6); fl(-.3, 14, .07, .032); fl(h - .28, 10, .10, .04)
    if n == 12: h = T(1.80); cabo(-h, h - .20, .020, I.osso, "vertebras"); chifre((0, .02, h - .16), [(0, .14, .06), (0, .12, .24), (0, -.04, .26)], .026, I.osso, None); chifre((0, -.02, h - .16), [(0, -.14, .04), (0, -.16, .16), (0, -.06, .22)], .024, I.osso, None); cristal((0, 0, h - .16), .22, .036, I.vid); [fita((0, 0, h - .20), (math.cos(a), math.sin(a), 0), .46, .045, I.cou, a) for a in (.7, 2.8, 4.9)]; caveira((0, -.03, h - .22), .45, I.osso); [bola((math.cos(i) * .03, math.sin(i) * .03, h - .32 - .03 * i), .012, I.gema, seg=8) for i in range(5)]
    if n == 13: h = T(1.78); m = mat("queim", (.035, .025, .022), (.012, .008, .008), 9, .9, 0, 1., .03, .3); cabo(-h, h - .20, .026, m, "torto", 13); [tubo(bez([(0, 0, h - .24), (math.cos(a) * .10, math.sin(a) * .10, h - .12), (math.cos(a) * .13, math.sin(a) * .13, h + .02), (math.cos(a + .4) * .09, math.sin(a + .4) * .09, h + .14)], 12), [.022 * (1 - i / 13) + .001 for i in range(12)], m, None, 8, .25) for a in np.linspace(0, TAU, 6)[:-1]]; tubo(helice(-h * .6, h - .2, .024, .030, 5, 80), [.003 + .004 * abs(math.sin(i * .9)) for i in range(80)], I.bri, None, 5); chama((0, 0, h - .16), .32, .055, I.fogo, sem=4, n=8)
    if n == 14: h = T(1.82); cabo(-h, h - .30, .024, I.mad2, "torto", 14); [pedra((math.cos(a) * r, math.sin(a) * r, h + z), e, I.ped, i) for i, (a, r, z, e) in enumerate(((0, .0, -.22, .085), (1, .06, -.10, .07), (3, .06, -.11, .075), (5, .05, -.08, .07), (2, .02, .02, .06), (4.5, .04, .04, .035)))]; [tubo([(math.cos(a) * .088, math.sin(a) * .088, h - .22), (math.cos(a + .3) * .125, math.sin(a + .3) * .125, h - .10), (math.cos(a) * .07, math.sin(a) * .07, h + .02)], .006, I.bri, None, 5) for a in (.5, 2.4, 4.0, 5.4)]; [bola((math.cos(i * 2) * .09, math.sin(i * 2) * .09, h - .06 - .05 * (i % 3)), .030, I.fol, rug=.5, esc=(1, 1, .5), seg=9) for i in range(6)]; garras(h - .36, .09, .16, I.mad2, 5, 1.1, .016)
    if n == 15: h = T(1.84); cabo(-h, h - .20, .020, I.mad2, "torto", 15); crescente((0, 0, h - .02), .17, I.met, (1, -.3, 0), giro=90, fio=I.bri); bola((0, 0, h - .04), .040, I.gema); lobo((0, 0, h - .24), .70); pn = pano("pl2", (.35, .42, .55)); [pena((0, .02, h - .30), (math.cos(a), math.sin(a), -.7), .24, pn) for a in np.linspace(0, math.pi, 5)]; tufo((0, 0, h - .30), (0, 0, -1), .13, I.pel, n=22, abre=.8)
    if n == 16: h = T(2.0); cabo(-h, h - .34, .026, I.mad, "trancado"); [tubo(bez([(0, 0, h - .36), (math.cos(a) * .10, math.sin(a) * .10, h - .22), (math.cos(a) * .24, math.sin(a) * .24, h - .10), (math.cos(a + .5) * .22, math.sin(a + .5) * .22, h + .10)], 14), [.020 * (1 - i / 15) + .002 for i in range(14)], I.mad, None, 8, .2) for a in np.linspace(0, TAU, 7)[:-1]]; R = random.Random(16); [folha((math.cos(a) * r, math.sin(a) * r, h + z), (math.cos(a) + R.uniform(-.5, .5), math.sin(a) + R.uniform(-.5, .5), R.uniform(-.2, 1)), R.uniform(.09, .14), I.fol) for a, r, z in [(R.random() * TAU, .10 + .13 * R.random(), -.12 + .24 * R.random()) for _ in range(46)]]; [flor((math.cos(a) * .22, math.sin(a) * .22, h + .02 * (i % 3)), (math.cos(a), math.sin(a), .5), .06, _petala(), I.gema, n=5) for i, a in enumerate(np.linspace(0, TAU, 6)[:-1])]; bola((0, 0, h - .14), .060, I.gema)
    if n == 17: h = T(1.98); cabo(-h, h - .26, .028, mat("dro", (.10, .26, .07), (.03, .08, .02), 24, .4, .1, .9, .012, .5), "vertebras"); dragao((0, 0, h - .14), 1.15); [folha((s * .03, .03, h - .24), (s * 1, .35, .7 - .5 * k), .30 - .05 * k, I.fol, larg=.5) for s in (-1, 1) for k in range(3)]; garras(h - .30, .07, .11, I.osso, 4, 1.6, .012)
    if n == 18: h = T(1.86); cabo(-h, h - .40, .032, I.mad, "trancado"); pedra((0, 0, h - .28), .085, I.ped, 3, (1, 1, .8)); [caixa((-.075 + .05 * i, -.055, h - .10), (.044, .085, .12), I.ped, None, .012) for i in range(4)]; caixa((0, .015, h - .12), (.19, .12, .17), I.ped, None, .025); [caixa((-.075 + .05 * i, .01, h - .015), (.042, .15, .05), I.ped, None, .012) for i in range(4)]; tubo([(.10, .01, h - .18), (.115, -.05, h - .14), (.05, -.115, h - .10)], [.030, .028, .022], I.ped, None, 8, .1); [tubo([(-.05 + .05 * i, -.10, h - .05), (-.05 + .05 * i, -.10, h - .15)], .005, I.bri, None, 5) for i in range(3)]; fl(h - .38, 14, .09, .08); [flor((x, y, h + .02), (x, y, 1), .06, _petala(), I.gema, n=5) for x, y in ((-.05, .02), (.06, .05))]; galhada((0, .03, h - .04), .22, I.mad, .013, 1.1, 2, I.fol)
    if n == 19: h = T(1.94); cabo(-h, h - .50, .024, I.mad, "torto", 19); lobo((0, 0, h - .42), .80); corvo((0, 0, h - .26), .75); lobo((0, .0, h - .10), .95); galhada((0, .02, h - .10), .34, I.osso, .018, .95, 3); [pena((0, .02, h - .48 + .16 * k), (s, .3, -.45), .24, pano("pl3", (.55, .30, .12), (.12, .06, .03)), cima=(0, 1, 0)) for s in (-1, 1) for k in range(3)]; [dentes([V((math.cos(a) * .03, math.sin(a) * .03, h - .52)) for a in np.linspace(0, TAU, 9)[:-1]], [V((math.cos(a), math.sin(a), -1)).normalized() for a in np.linspace(0, TAU, 9)[:-1]], .06, I.osso)]; aro((0, 0, h - .26), .20, .006, I.bri, (.2, -.2, 1)); [bola((math.cos(a) * .20, math.sin(a) * .20, h - .26 + .04 * math.sin(a)), .020, I.bri, seg=8) for a in (.5, 2.6, 4.6)]
    if n == 20:
        h = T(2.06); cabo(-h, h - .42, .030, I.mad, "trancado"); c = V((0, 0, h - .14)); m = mat("terra", (.03, .16, .24), (.07, .26, .06), 5, .4, 0, .8, .012, .3, emi=C.luz, forca=.12, p0=.48, p1=.52); bola(c, .125, m, seg=26); [tubo(bez([(0, 0, h - .44), (math.cos(a) * .22, math.sin(a) * .22, h - .34), (math.cos(a + .6) * .24, math.sin(a + .6) * .24, h - .04), (math.cos(a + 1.3) * .06, math.sin(a + 1.3) * .06, h + .10)], 18), [.022 * (1 - i / 19) + .002 for i in range(18)], I.mad, None, 8, .2) for a in np.linspace(0, TAU, 6)[:-1]]
        galhada((0, .02, h - .08), .34, I.mad, .018, 1.05, 3, I.fol, _petala()); aro(c, .22, .007, I.bri, (.3, -.3, 1)); [cristal((math.cos(a) * .04, math.sin(a) * .04, h - .44), .16, .018, I.vid, d=(math.cos(a), math.sin(a), .3)) for a in np.linspace(0, TAU, 6)[:-1]]; fl(h - .44, 16, .10, .06); tubo(helice(-h * .7, h - .4, .034, .038, 5, 90), .006, I.bri, None, 5)


def _petala(): return mat("i_pet", mis(C.luz, (.8, .3, .45), .45), mis(C.det, (.6, .1, .2), .4), 6, .5, 0, .3, .004, .1, emi=C.luz, forca=.12)


def lobo(c, k, d=(0, -1, 0), m=None):
    """cabeça de lobo entalhada, focinho para a frente"""
    c = V(c); m = m or mat("lobo", mis(C.det, (.20, .19, .18), .5), vezes(C.cor, .5), 26, .8, 0, 1., .012, .5, pelo=.4); bola(c, .075 * k, m, None, (.95, 1.05, .95), .12); tubo([c + V((0, -.03, -.01)) * k, c + V((0, -.11, -.022)) * k, c + V((0, -.155, -.030)) * k], [.050 * k, .034 * k, .024 * k], m, None, 10, .05); bola(c + V((0, -.172, -.018)) * k, .013 * k, preto(), seg=8); tubo([c + V((0, -.04, -.055)) * k, c + V((0, -.13, -.068)) * k], [.030 * k, .014 * k], m, None, 8)
    for s in (-1, 1): ponta(c + V((s * .045, .025, .05)) * k, c + V((s * .065, .035, .15)) * k, .028 * k, m, n=6, S=7); bola(c + V((s * .036, -.066, .020)) * k, .012 * k, I.gema if I.lz else preto(), seg=8); [ponta(c + V((s * .018, -.15 + .03 * j, -.040)) * k, c + V((s * .018, -.15 + .03 * j, -.075)) * k, .006 * k, I.osso, n=4, S=5) for j in range(3)]; [tufo(c + V((s * .055, .03, -.03)) * k, (s, .5, -.6), .10 * k, m, n=9, abre=.6)]


def corvo(c, k):
    c = V(c); m = mat("corv", (.035, .035, .055), (.012, .012, .02), 16, .4, .1, .7, .008, .4); bola(c, .065 * k, m, None, (.85, 1.1, .95), .06); [chapa([(.0, .025), (.10, .008), (.165, -.035), (.10, -.018), (0, -.018)], .030 * k, I.osso if C.classe != "druida" else I.met, Matrix.Translation(c + V((0, -.05, 0)) * k) @ FRENTE @ Matrix.Scale(k, 4), fio=.3)]
    for s in (-1, 1): bola(c + V((s * .046, -.030, .018)) * k, .013 * k, I.gema, seg=8)
    [ponta(c + V((0, .03 + .012 * j, .05 - .01 * j)) * k, c + V((0, .11 + .02 * j, .08 - .05 * j)) * k, .014 * k, m, n=5, S=6) for j in range(4)]


def dragao(c, k, m=None):
    c = V(c); m = m or mat("drag", vezes(C.det, .45), vezes(C.cor, .8), 30, .38, .1, 1., .012, .5, verniz=.3); bola(c, .080 * k, m, None, (.9, 1.15, .85), .10); tubo([c + V((0, -.03, -.01)) * k, c + V((0, -.12, -.015)) * k, c + V((0, -.20, -.030)) * k], [.055 * k, .042 * k, .028 * k], m, None, 10, .06); tubo([c + V((0, -.02, -.06)) * k, c + V((0, -.16, -.085)) * k], [.036 * k, .018 * k], m, None, 8)
    for s in (-1, 1): chifre(c + V((s * .045, .03, .045)) * k, [V((s * .03, .10, .03)) * k, V((s * .05, .20, .10)) * k, V((s * .03, .24, .20)) * k], .020 * k, I.osso, None); bola(c + V((s * .046, -.070, .024)) * k, .014 * k, I.gema, seg=8); [ponta(c + V((s * .022, -.19 + .035 * j, -.045)) * k, c + V((s * .022, -.19 + .035 * j, -.085)) * k, .007 * k, I.osso, n=4, S=5) for j in range(4)]; [ponta(c + V((s * .06, .02 + .02 * j, -.01 - .03 * j)) * k, c + V((s * .12, .09 + .02 * j, -.01 - .05 * j)) * k, .013 * k, m, n=5, S=6) for j in range(3)]


def fav(c, r, h, d=None):
    """colmeia: bola de cera com alvéolos"""
    c = V(c); torno([(.002, -h * .55), (r * .55, -h * .46), (r * .92, -h * .15), (r, .08 * h), (r * .80, h * .36), (r * .35, h * .55), (.002, h * .58)], mat("cera", (.62, .34, .06), (.28, .12, .02), 12, .5, 0, .6, .012, .4, verniz=.3), None, c, onda=lambda a, i: 1 + .04 * math.sin(a * 3 + i * 2))
    for i in range(5):
        z = (-.32 + .16 * i) * h; rr = r * math.cos(z / h * 2.0) * 1.0
        for j in range(9): a = TAU * (j + .5 * (i % 2)) / 9; p = c + V((math.cos(a) * rr, math.sin(a) * rr, z)); torno([(.004, .0), (r * .17, .0), (r * .20, .010), (r * .23, .004)], I.met if (i + j) % 3 else I.gema, None, p, giro=V((math.cos(a), math.sin(a), 0)).to_track_quat("Z", "Y").to_matrix(), seg=6, liso=False)


def abelha(p, t, a=0.):
    p = V(p); d = V((-math.sin(a), math.cos(a), 0)); [bola(p + d * t * (.45 * i - .4), t * (.34 - .05 * abs(i - 1)), m, seg=8) for i, m in enumerate((preto(), I.met, preto(), I.met))]; [folha(p + V((0, 0, t * .25)), V((math.cos(a) * s, math.sin(a) * s, .7)), t * 1.1, I.vid, larg=.6) for s in (-1, 1)]


def arma():
    _mats(); {"necromancer": _an, "arcanista": _aa, "druida": _ad}[C.classe](C.n); _solda("p_haste")


# ------------------------------------------------------------------ escudos
FORMAS = {"heater": lambda v: min(1, (v / .55) ** .62) * (1 - .06 * v), "redondo": lambda v: math.sqrt(max(0, 1 - (2 * v - 1) ** 2)), "torre": lambda v: 1 - .06 * abs(2 * v - 1) ** 3, "caixao": lambda v: .58 + .42 * v / .70 if v < .70 else 1 - .42 * (v - .70) / .30, "lapide": lambda v: 1 if v < .68 else math.sqrt(max(0, 1 - ((v - .68) / .32) ** 2)) * .98 + .02,
          "folha": lambda v: math.sin(math.pi * min(1, v * .96 + .02)) ** .65, "pipa": lambda v: min(1, (v / .72) ** .8) * (1 if v < .8 else math.sqrt(max(0, 1 - ((v - .8) / .2) ** 2 * .75))), "garra": lambda v: min(1, (v / .5) ** .7) * (1 + .16 * max(0, v - .75) / .25)}


def placa(forma, w, h, m, borda, curva=.07, rb=.013, nu=18, nv=26, bojo=0., rug=0., esp=.022):
    """corpo do escudo; devolve S(x, z) de -1 a 1 = ponto na face da frente"""
    f = FORMAS[forma]
    def P(a, v, o=0.): q = f(v); return V((a * q * w / 2, curva * (a * q) ** 2 - bojo * max(0, 1 - (a * q) ** 2 - (2 * v - 1) ** 2) - o + (rug * noise.noise(V((a * 3, v * 4, C.n))) if rug else 0), (v - .5) * h))
    grade(lambda u, v: P(2 * u - 1, .004 + .992 * v), nu, nv, m, None, esp, borda=borda, rb=rb); return lambda x, z, o=.014: P(x, (z + 1) / 2, o)


def tabuas(S, k, m): [tubo([S(-1 + 2 * (i + 1) / (k + 1), z, .009) for z in np.linspace(-.96, .96, 20)], .0045, m, None, 5) for i in range(k)]
def umbo(p, r, m, g=None): torno([(r * 1.35, 0), (r * 1.2, .010), (r, .014), (r * .85, r * .55), (r * .3, r * .85), (.001, r * .9)], m, None, p, giro=Matrix.Rotation(rad(90), 3, "X"), seg=20); g and bola(V(p) + V((0, -r * .85, 0)), r * .38, g)
def beira(S, k, t, m, r=.014, a0=0., pula=None):
    for i in range(k):
        a = a0 + TAU * i / k; x, z = math.sin(a), math.cos(a); e = max(abs(x), abs(z)); x, z = x / e * .98, z / e * .98
        if pula and pula(x, z): continue
        p = S(x, z, .0); d = V((p.x, -.02, p.z)).normalized(); ponta(p, p + d * t, r, m, n=6, S=6)
def rachas(S, k, m, sem=0, r=.006): R = random.Random(sem); [tubo([S(math.cos(a + .25 * R.uniform(-1, 1)) * t, math.sin(a + .25 * R.uniform(-1, 1)) * t, .013) for t in np.linspace(.12, .92, 7)], [r * (1 - i / 8) + .001 for i in range(7)], m, None, 5) for a in np.linspace(R.random(), TAU, k + 1)[:-1]]


def _en(n):
    t = C.t; L, A = .46 + .12 * t, .68 + .20 * t
    if n == 0: S = placa("caixao", .44, .80, I.mad, I.mad2, .02, .010); tabuas(S, 3, I.mad2); [tubo([S(-.75, z, .016), S(.75, z, .016)], .013, I.mad2, None, 6) for z in (-.55, .55)]; tubo([S(0, .62, .02), S(0, -.2, .02)], .010, I.met); tubo([S(-.35, .30, .02), S(.35, .30, .02)], .010, I.met); rebites([S(x, z, .022) for x in (-.6, .6) for z in (-.55, .55)], .010, I.met); tubo([S(-.9, .1, .02), S(0, -.05, .03), S(.9, .12, .02)], .011, I.cor, None, 6, .1)
    if n == 1: S = placa("lapide", .44, .72, I.mad2, I.met, .03); [tubo([S(x, -.98, .022), S(x, .62 - .5 * x * x + .25, .022), S(x * .96, .98 - .55 * x * x, .040)], .0105, I.met, None, 7) for x in (-.8, -.4, 0, .4, .8)]; [tubo([S(-.98, z, .030), S(.98, z, .030)], .010, I.met) for z in (-.6, .35)]; caveira(S(0, .0, .05), .60, I.osso); [ponta(S(x, .98 - .55 * x * x, .04), S(x, .98 - .55 * x * x, .04) + V((0, 0, .07)), .012, I.met) for x in (-.8, -.4, 0, .4, .8)]
    if n == 2: S = placa("lapide", .48, .80, I.ped, I.esc, .02, .018, rug=.006); [tubo([S(math.cos(a) * .55, .15 + math.sin(a) * .6, .016) for a in np.linspace(0, math.pi, 14)] + [S(-.55, -.8, .016), S(.55, -.8, .016), S(.55, .15, .016)], .010, I.met)]; aro(S(0, -.05, .03), .055, .011, I.met); caveira(S(0, .38, .03), .62, I.osso); bola(S(0, -.45, .02), .024, I.gema); corrente([S(-.9, -.2, .03), S(0, -.38, .05), S(.9, -.2, .03)], I.met, None, .034, .006); rachas(S, 3, I.bri, 2, .003)
    if n == 3: S = placa("heater", .44, .72, I.cou, I.osso, .07); [tubo([S(0, z, .045), S(s * .5, z + .10, .055), S(s * .95, z - .06, .020)], [.018, .017, .010], I.osso, None, 8, .06) for z in np.linspace(-.35, .75, 6) for s in (-1, 1)]; [bola(S(0, z, .045), .026, I.osso, esc=(1, .8, .8), rug=.2, seg=10) for z in np.linspace(-.7, .85, 10)]
    if n == 4: S = placa("redondo", .56, .62, I.esc, I.met, .06, .018, bojo=.03); umbo(S(0, 0, .03), .09, I.met, I.gema); R = random.Random(4); [bola(S(math.cos(a) * q, math.sin(a) * q * .95, .01), .012 + .016 * R.random(), I.bri if i % 4 == 0 else ferro("verd", (.14, .22, .08)), seg=9) for i, (a, q) in enumerate([(R.random() * TAU, .4 + .5 * R.random()) for _ in range(26)])]; rebites([S(math.cos(a) * .92, math.sin(a) * .92, .014) for a in np.linspace(0, TAU, 13)[:-1]], .012, I.met)
    if n == 5: S = placa("torre", .44, .80, I.mad2, I.esc, .06); tabuas(S, 3, I.esc); [tubo([S(-.95, z, .02), S(.95, z, .02)], .014, I.esc, None, 6) for z in (-.6, .0, .6)]; beira(S, 14, .09, I.esc, .015); lamina([S(.8 - 1.6 * i / 13, -.55 + 1.1 * i / 13, .040) for i in range(14)], [.004, .05, .10, .11, .10, .08, .05, .03, .03, .03, .03, .03, .03, .03], .02, I.aco, (0, 1, 0), 0, I.bri); corrente([S(-.7, .75, .03), S(.0, .35, .05), S(.7, .75, .03)], I.met, None, .036, .006)
    if n == 6: S = placa("heater", .50, .78, I.esc, I.met, .07); [caveira(S(x, z, .035), .52 + .10 * ((i * 7) % 3) / 2, I.osso, d=(x * .7, -1, z * .3 - .05)) for i, (x, z) in enumerate(((0, .72), (-.55, .70), (.55, .70), (-.30, .36), (.30, .36), (-.68, .22), (.68, .22), (0, .02), (-.42, -.14), (.42, -.14), (0, -.42), (0, -.78)))]; beira(S, 12, .08, I.esc, .014)
    if n == 7: S = placa("heater", .50, .80, I.esc, I.met, .07); [tubo([S(0, z, .018) for z in np.linspace(-.9, .9, 12)], .013, I.met), tubo([S(x, .30, .018) for x in np.linspace(-.95, .95, 12)], .013, I.met)]; caveira(S(0, .28, .05), .80, I.osso); [chifre(S(s * .2, .42, .05), [(s * .10, -.02, .02), (s * .17, -.03, .10), (s * .15, -.02, .19)], .020, I.met, None) for s in (-1, 1)]; [runa(S(x, z, .02), .075, I.bri, sem=i) for i, (x, z) in enumerate(((-.5, .68), (.5, .68), (-.45, -.1), (.45, -.1)))]; beira(S, 8, .09, I.met, .014, .4)
    if n == 8: m = mat("larva", (.36, .11, .085), (.12, .022, .02), 14, .4, 0, .9, .014, .4, verniz=.5); S = placa("folha", .48, .84, m, m, .06, .020, bojo=.05); [tubo([S(x, z - .10 * (1 - x * x), .040 + .035 * (1 - x * x)) for x in np.linspace(-.96, .96, 13)], [.012 + .030 * math.sin(math.pi * i / 12) for i in range(13)], m, None, 9, .08) for z in np.linspace(-.78, .85, 9)]; [ponta(S(s * .95, z, .0), S(s * .95, z, .0) + V((s * .09, -.03, -.05)), .012, I.osso, arco=(0, 0, .02)) for s in (-1, 1) for z in np.linspace(-.5, .6, 5)]; [bola(S(0, z, .075), .014, I.bri, seg=9) for z in (-.4, -.1, .2, .5)]
    if n == 9: S = placa("redondo", .62, .66, I.esc, I.met, .05, .016, bojo=.03); bola(S(0, 0, .0), .115, preto(), esc=(1, .35, 1)); aro(S(0, 0, .035), .135, .013, I.bri); crescente(S(0, 0, .04), .20, mat("lua", (.45, .05, .08), (.18, .01, .03), 9, .4, .3, .8, .01, .5, emi=C.luz, forca=.25), giro=-90, larg=.26); beira(S, 12, .11, I.met, .016)
    if n == 10:
        S = placa("heater", .52, .80, I.car, I.osso, .07, .012, rug=.02); bola(S(0, .1, .005), .14, preto(), esc=(1.15, .35, .75)); [tubo([S(0, .1, .03) + V((math.cos(a) * .17, 0, math.sin(a) * .12)) for a in np.linspace(0, TAU, 30)], [.024 + .006 * math.sin(i) for i in range(30)], I.car, None, 9, .1)]; Q = [(math.cos(a), math.sin(a)) for a in np.linspace(0, TAU, 21)[:-1]]; dentes([S(0, .1, .045) + V((x * .155, 0, z * .105)) for x, z in Q], [V((-x * .7, -.35, -z)).normalized() for x, z in Q], .065, I.osso); tubo(bez([S(0, .05, .02), S(.02, -.05, .12), S(.1, -.45, .10), S(.05, -.65, .05)], 14), [.034 - .0015 * i for i in range(14)], mat("ling", (.40, .06, .08), (.18, .02, .03), 14, .3, 0, .7, .01, .3, verniz=.8), None, 9); [olho(S(x, z, .03), .032, palp=I.car) for x, z in ((-.5, .66), (.5, .70), (.0, .80))]; beira(S, 10, .08, I.osso, .014)
    if n == 11: S = placa("pipa", .52, .90, I.esc, I.met, .07, .018); caveira(S(0, .15, .05), 1.0, I.osso); [ponta(S(x, .52, .05), S(x * 1.25, .84, .05), .018, I.met, n=6) for x in (-.4, -.2, 0, .2, .4)]; tubo([S(x, .50, .055) for x in np.linspace(-.45, .45, 9)], .014, I.met); [bola(S(x, .50, .068), .012, I.gema, seg=8) for x in (-.3, 0, .3)]; [tubo([S(s * x, z, .02) for x, z in ((.2, -.35), (.6, -.1), (.8, .4), (.55, .75))], .009, I.met) for s in (-1, 1)]; [caveira(S(s * .72, .72, .03), .36, I.osso) for s in (-1, 1)]
    if n == 12: S = placa("torre", .56, .94, I.esc, I.met, .09, .018); [caveira(S(x, z, .03), .46, I.osso) for x in (-.62, 0, .62) for z in (-.62, .62)]; [pena(S(s * .10, .0, .03), (s, -.10, .65 - .38 * k), .27 - .03 * k, I.osso, cima=(0, -1, 0)) for s in (-1, 1) for k in range(4)]; caveira(S(0, .0, .05), .75, I.osso); beira(S, 16, .10, I.met, .015); [bola(S(s * .015 / .28, .03, .11), .008, I.bri, seg=6) for s in ()]; [tubo([S(-.95, z, .018), S(.95, z, .018)], .008, I.bri) for z in (-.32, .32)]
    if n == 13: m = mat("abis", (.055, .022, .085), (.012, .006, .02), 16, .35, .1, .9, .012, .5, verniz=.5); S = placa("redondo", .60, .70, m, m, .06, .018, bojo=.04, rug=.015); olho(S(0, 0, .03), .135, palp=m); R = random.Random(13); [tentaculo(S(math.sin(a) * .85, math.cos(a) * .85, .0), (math.sin(a), -.15, math.cos(a)), .24 + .08 * R.random(), .024, m, sem=i, ventosa=I.bri if i % 3 == 0 else None) for i, a in enumerate(np.linspace(0, TAU, 12)[:-1])]; [olho(S(math.sin(a) * .74, math.cos(a) * .74, .02), .026, palp=m) for a in (.7, 2.4, 4.0, 5.5)]
    if n == 14: S = placa("heater", .52, .84, I.esc, I.esc, .07, .018); tubo([S(0, z, .025) for z in np.linspace(-.7, .8, 10)], .016, I.bri); tubo([S(x, .35, .025) for x in np.linspace(-.7, .7, 10)], .016, I.bri); [corrente([S(-.95, z0, .03), S(0, z0 - .15, .06), S(.95, z0 + .1, .03)], I.bri if i % 2 else I.met, None, .042, .007) for i, z0 in enumerate((.75, .05, -.30))]; beira(S, 12, .10, I.esc, .016); caveira(S(0, .35, .05), .62, I.osso)
    if n == 15: S = placa("folha", .54, .90, ferro("verd", (.13, .19, .07)), I.met, .07, .016, bojo=.03); [grade(lambda u, v, s=s, k=k: S(s * (.08 + .9 * v), .75 - .55 * k - .45 * v + (u - .5) * .62 * math.sin(math.pi * (v * .85 + .1)), .035), 5, 10, I.vid, None, .003, borda=I.osso, rb=.005) for s in (-1, 1) for k in range(2)]; caveira(S(0, .35, .05), .78, I.osso); [bola(S(x, z, .02), r, I.bri, seg=9) for x, z, r in ((.3, -.5, .022), (-.25, -.65, .028), (.05, -.82, .018), (-.5, -.2, .016))]; [chifre(S(s * .16, .52, .04), [(s * .08, 0, .06), (s * .16, 0, .10), (s * .16, 0, .20)], .017, I.osso, None) for s in (-1, 1)]
    if n == 16: S = placa("lapide", .56, .94, I.ped, I.met, .02, .018, rug=.012); caveira(S(0, .38, .04), 1.05, I.osso); [tubo([S(0, z, .04), S(s * .45, z + .06, .07), S(s * .8, z - .08, .025)], [.016, .015, .008], I.osso, None, 7) for z in (-.02, -.18, -.34, -.50) for s in (-1, 1)]; [bola(S(0, z, .045), .024, I.osso, rug=.2, seg=9) for z in np.linspace(-.72, .05, 7)]; [ponta(S(x, .98 - .5 * x * x, .02), S(x * 1.1, 1.16 - .5 * x * x + .06 * (x == 0), .02), .018, I.met, n=6) for x in (-.7, -.35, 0, .35, .7)]; rachas(S, 7, I.bri, 5, .006); [tubo(bez([S(s * .5, -.95, .0), S(s * .7, -.8, .10), S(s * .4, -.6, .09)], 8), [.018, .016, .014, .012, .010, .008, .006, .003], I.osso, None, 7) for s in (-1, 1)]
    if n == 17: S = placa("lapide", .56, .92, I.esc, I.met, .04, .020); tubo([S(0, z, .02) for z in np.linspace(-.95, .95, 8)], .008, I.bri); [aro(S(s * .22, 0, .05), .042, .010, I.met) for s in (-1, 1)]; [caveira(S(s * .48, .45, .03), .62, I.osso) for s in (-1, 1)]; [chifre(S(s * .48, .62, .03), [(s * .06, 0, .05), (s * .12, 0, .09), (s * .10, 0, .16)], .014, I.osso, None) for s in (-1, 1)]; [tubo([S(s * x, z, .022) for z in np.linspace(-.9, .2, 6)], .011, I.met) for s in (-1, 1) for x in (.3, .6, .9)]; [chama(S(x, .92 - .5 * x * x, .01), .20, .030, I.fogo, sem=i) for i, x in enumerate((-.75, -.35, 0, .35, .75))]; rachas(S, 8, I.bri, 17, .007); beira(S, 12, .10, I.esc, .016)
    if n == 18: S = placa("pipa", .58, .96, I.esc, I.met, .08, .020); caveira(S(0, .22, .05), 1.15, I.osso); torno([(.105, 0), (.115, .02), (.118, .035)], I.met, None, S(0, .46, .03) + V((0, -.01, 0)), (1, .7), esp=.006); [ponta(S(x, .54, .055), S(x * 1.3, .95, .05), .018, I.met, n=6) for x in (-.36, -.18, 0, .18, .36)]; [pena(S(s * .26, .15, .03), (s, -.08, .85 - .42 * k), .32 - .03 * k, I.osso, cima=(0, -1, 0)) for s in (-1, 1) for k in range(5)]; [caveira(S(x, z, .03), .40, I.osso) for x, z in ((-.35, -.35), (.35, -.35), (0, -.60))]; bola(S(0, .50, .115), .020, I.gema)
    if n == 19: S = placa("redondo", .68, .74, I.esc, I.esc, .05, .018, bojo=.06); m = mat("mundo", (.10, .035, .05), (.02, .008, .012), 5, .6, .1, 1., .03, .4); bola(S(0, 0, -.02), .20, m, esc=(1, .6, 1), rug=.05, seg=26); rachas(lambda x, z, o: S(x * .62, z * .62, .0) + V((0, -.075 * (1 - x * x - z * z) - .055, 0)), 9, I.bri, 3, .010); beira(S, 14, .13, I.esc, .020); [chama(S(math.sin(a) * .9, math.cos(a) * .9, .01), .17, .026, I.fogo, sem=i) for i, a in enumerate(np.linspace(-1.6, 1.6, 7))]; [caveira(S(math.sin(a) * .78, math.cos(a) * .78, .02), .38, I.osso) for a in (.8, 2.3, 3.98, 5.48)]
    if n == 20: S = placa("garra", .62, .98, I.esc, I.met, .08, .020); caveira(S(0, .10, .04), 2.1, I.osso, det=2600); [chifre(S(s * .40, .55, .04), [(s * .12, -.02, .05), (s * .22, -.02, .14), (s * .16, 0, .30)], .030, I.osso, None) for s in (-1, 1)]; [ponta(S(x, .72, .05), S(x * 1.2, 1.12, .05), .020, I.met, n=6) for x in (-.4, -.2, 0, .2, .4)]; [bola(S(s * .235, .11, .165), .020, I.bri, seg=10) for s in (-1, 1)]; [chama(S(x, .80, .0), .22, .034, I.fogo, sem=i) for i, x in enumerate((-.75, 0, .75))]; [tentaculo(S(x, -.55, .02), (x, -.3, -1), .30, .020, I.car, sem=i) for i, x in enumerate((-.6, -.25, .25, .6))]; aro(S(0, .12, .0), .33, .010, I.bri)


def _ed(n):
    casc = mat("casca_e", (.15, .085, .042), (.035, .018, .010), 7, .85, 0, 1., .03, .5, estica=(5, 5, .9))
    if n == 0: S = placa("redondo", .50, .60, I.mad, I.mad2, .03, .014); tabuas(S, 4, I.mad2); umbo(S(0, 0, .015), .060, I.met); tubo([S(-.9, .0, .014), S(.9, .0, .014)], .008, I.cor)
    if n == 1: S = placa("redondo", .52, .58, I.cou, I.cor, .05, .016, bojo=.03); [tubo([S(x * math.sqrt(max(0, 1 - z * z)), z, .014 + .012 * (-1) ** (i + j)) for j, x in enumerate(np.linspace(-.97, .97, 17))], .012, I.cor, None, 6) for i, z in enumerate(np.linspace(-.85, .85, 12))]; umbo(S(0, 0, .03), .055, I.mad, I.gema); [folha(S(math.sin(a) * .3, math.cos(a) * .3, .035), (math.sin(a), -.25, math.cos(a)), .11, I.fol, cima=(0, -1, 0)) for a in np.linspace(0, TAU, 7)[:-1]]
    if n == 2: S = placa("redondo", .54, .62, I.cou, I.mad, .06, .016); R = random.Random(2); [tufo(S(math.cos(a) * q, math.sin(a) * q, .0), (math.cos(a) * .5, -.55, math.sin(a) * .5 - .7), .075, I.pel, n=7, abre=.6, sem=i) for i, (a, q) in enumerate([(R.random() * TAU, .92 * math.sqrt(R.random())) for _ in range(46)])]; lobo(S(0, .02, .03), 1.0); [ponta(S(math.sin(a) * .9, math.cos(a) * .9, .01), S(math.sin(a) * 1.0, math.cos(a) * 1.0, .02) + V((math.sin(a) * .06, -.01, math.cos(a) * .06)), .012, I.osso, n=5) for a in np.linspace(0, TAU, 11)[:-1]]
    if n == 3: S = placa("folha", .48, .76, casc, casc, .07, .020, rug=.03); [tubo([S(x + .06 * math.sin(z * 5 + x * 9), z, .016) for z in np.linspace(-.85, .85, 14)], .010, casc, None, 6, .3) for x in np.linspace(-.7, .7, 5)]; [folha(S(math.sin(a) * .5, math.cos(a) * .5, .02), (math.sin(a), -.35, math.cos(a)), .12, I.fol, cima=(0, -1, 0)) for a in np.linspace(.3, TAU + .3, 9)[:-1]]; bola(S(0, 0, .02), .045, I.gema); [cogumelo(S(x, z, .015), (0, -1, .5), .06, mat("cog", (.45, .12, .06), (.2, .04, .02), 12, .5)) for x, z in ((.5, -.45), (.38, -.58), (-.55, .4))]
    if n == 4: S = placa("heater", .48, .74, I.pel, I.osso, .07, .014); cervo(S(0, .05, .03), 1.0); galhada(S(0, .28, .03), .27, I.osso, .016, .85, 3, d=-.02); bola(S(0, .30, .075), .018, I.gema); rebites([S(x, .92, .012) for x in (-.7, -.35, 0, .35, .7)], .012, I.osso)
    if n == 5:
        m = mat("casco", (.13, .22, .13), (.05, .08, .05), 10, .35, 0, .8, .014, .5, verniz=.5); S = placa("redondo", .58, .70, m, I.met, .05, .020, bojo=.08)
        for x, z, r in [(0, 0, .105)] + [(math.sin(a) * .56, math.cos(a) * .54, .088) for a in np.linspace(0, TAU, 7)[:-1]]: p = S(x, z, .016 + .075 * max(0, 1 - x * x - z * z) * .1); torno([(r, 0), (r * .86, .016), (r * .55, .022), (r * .2, .026), (.001, .026)], m, None, p, giro=V((x * .5, -1, z * .5)).to_track_quat("Z", "Y").to_matrix(), seg=6, liso=False); aro(p, r * .98, .006, I.met, (x * .5, -1, z * .5), 7)
        bola(S(0, 0, .06), .032, I.gema); [fita(S(x, -.9, .0), (x, -.2, 0), .22, .035, I.fol, x * 9) for x in (-.4, 0, .4)]
    if n == 6: S = placa("torre", .52, .74, casc, casc, .07, .020, rug=.03); tabuas(S, 3, I.mad2); [tubo([S(-.35 + .23 * i, .62, .018), S(-.42 + .23 * i, .1, .026), S(-.55 + .23 * i, -.5, .018)], [.004, .013, .003], preto(), None, 6) for i in range(4)]; [ponta(S(-.35 + .23 * i, .80, .02), S(-.35 + .23 * i, .56, .08), .020, I.osso, arco=(0, -.05, 0), n=8) for i in range(4)]; [tufo(S(x, .95, .0), (x * .3, -.4, 1), .10, I.pel, n=10, abre=.8, sem=i) for i, x in enumerate(np.linspace(-.9, .9, 8))]; [tubo([S(-.97, z, .02), S(.97, z, .02)], .014, I.cou, None, 6) for z in (-.7,)]
    if n == 7: S = placa("redondo", .56, .62, mat("cera", (.60, .32, .06), (.26, .11, .02), 12, .5, 0, .6, .012, .4, verniz=.3), I.mad, .05, .018); [(aro(S(x / .28, z / .31, .016), .037, .010, I.met, n=7, S=6), bola(S(x / .28, z / .31, .006), .030, I.gema if (i + j) % 3 == 0 else mat("mel", (.55, .22, .02), (.3, .1, .01), 6, .15, verniz=1), esc=(1, .4, 1), seg=8)) for i in range(-3, 4) for j in range(-3, 4) for x, z in ((i * .076 + (j % 2) * .038, j * .066),) if (x / .27) ** 2 + (z / .30) ** 2 < .82]; [abelha(S(x, z, .055), .036, a) for x, z, a in ((.4, .5, 1), (-.45, -.2, 3), (.1, -.6, 5))]
    if n == 8: S = placa("heater", .52, .80, mat("geodo", (.20, .34, .12), (.46, .60, .28), 5, .12, 0, .8, .02, .4, emi=C.luz, forca=.10, verniz=1), I.met, .07, .012, rug=.03); [cristal(S(math.sin(a) * .75, math.cos(a) * .75, .0), .17 + .05 * (i % 2), .026, I.vid, d=(math.sin(a), -.35, math.cos(a))) for i, a in enumerate(np.linspace(0, TAU, 13)[:-1])]; [estrela(S(0, .1, .03), .13, (0, -1, 0), I.bri, 6, .22)]; rachas(S, 6, I.bri, 8, .004); [tufo(S(x, .96, .0), (x * .3, -.4, .6), .10, mat("neve", (.62, .70, .76), (.35, .42, .5), 20, .9, pelo=.6), n=10, abre=.8, sem=i) for i, x in enumerate(np.linspace(-.9, .9, 7))]
    if n == 9: m = mat("esca", vezes(C.det, .55), vezes(C.cor, .7), 26, .36, .1, .8, .01, .5, verniz=.4); S = placa("heater", .50, .80, m, I.met, .07); [folha(S(x, z, .010), (x * .2, -.16, -1), .10, m if (i + j) % 4 else I.met, cima=(0, -1, 0), larg=.75) for j, z in enumerate(np.linspace(-.62, .94, 10)) for i, x in enumerate(np.linspace(-.82, .82, 7) + (.12 if j % 2 else -.02)) if abs(x) < .95]; P = [S(math.sin(a) * .55, math.cos(a) * .5 + .05, .045) for a in np.linspace(-2.4, 2.9, 40)]; cobra(P + [S(.05, -.10, .08), S(0, .05, .10)], .024, mat("cobra", vezes(C.luz, .5), vezes(C.cor, .5), 34, .36, 0, .8, .008, .4, verniz=.5))
    if n == 10: pn = mat("pluma", (.035, .035, .06), (.09, .09, .16), 14, .35, .1, .6, .006, .4); S = placa("folha", .44, .84, pn, I.met, .06, .010); [pena(S(x, z, .012 + .012 * j), (x * .5 + .1, -.06, -1), .32 - .03 * j, pn, cima=(0, -1, 0), larg=.28) for j, z in enumerate((-.35, -.05, .25, .50, .75)) for x in np.linspace(-.75, .75, 6 - j // 2)]; corvo(S(0, .80, .06), .9); bola(S(0, .35, .08), .026, I.gema)
    if n == 11: S = placa("folha", .56, .82, mat("carn", (.12, .28, .06), (.04, .10, .03), 9, .5, 0, .8, .014, .5), I.fol, .07, .020); bola(S(0, .0, .02), .17, mat("goela", (.55, .06, .16), (.25, .01, .06), 10, .3, 0, .8, .01, .3, verniz=.6), esc=(.9, .35, 1.15)); Q = np.linspace(0, TAU, 25)[:-1]; dentes([S(0, 0, .05) + V((math.cos(a) * .165, 0, math.sin(a) * .21)) for a in Q], [V((-math.cos(a) * .35, -.75, -math.sin(a) * .35)) for a in Q], .085, I.osso, r=.10); [tubo([S(0, 0, .04) + V((math.cos(a) * .17, 0, math.sin(a) * .215)) for a in np.linspace(0, TAU, 30)], .020, I.fol, None, 8, .1)]; [flor(S(x, z, .03), (x * .6, -1, z * .4), .075, _petala(), I.gema, n=6) for x, z in ((-.62, .55), (.66, .42), (-.58, -.52), (.5, -.62))]; [folha(S(math.sin(a) * .9, math.cos(a) * .9, .0), (math.sin(a), -.2, math.cos(a)), .16, I.fol, cima=(0, -1, 0)) for a in np.linspace(0, TAU, 11)[:-1]]
    if n == 12: m = mat("quit", (.30, .17, .07), (.10, .05, .02), 9, .3, .1, .8, .012, .6, verniz=.6); S = placa("pipa", .50, .82, m, I.met, .07, .014, bojo=.03); [tubo([S(x, z - .12 * (1 - x * x), .030 + .02 * (1 - x * x)) for x in np.linspace(-.92, .92, 11)], [.012 + .018 * math.sin(math.pi * i / 10) for i in range(11)], m, None, 8) for z in np.linspace(-.6, .7, 6)]; [bola(p, .030 - .0012 * i, m, seg=10) for i, p in enumerate(bez([S(0, .75, .03), S(.0, 1.35, .05), S(.35, 1.30, .16), S(.18, .92, .22)], 11))]; ponta(S(.18, .92, .22), S(.05, .62, .20), .018, I.bri, n=6); [(tubo(bez([S(s * .5, .3, .03), S(s * 1.3, .4, .08), S(s * 1.25, -.2, .12)], 9), .018, m, None, 8), [ponta(S(s * 1.25, -.2, .12), S(s * (1.25 - k), -.62, .13), .024, m, n=6) for k in (.05, .5)]) for s in (-1, 1)]
    if n == 13: m = mat("carv", (.035, .026, .024), (.012, .008, .008), 8, .9, 0, 1., .04, .3); S = placa("torre", .52, .82, m, m, .07, .022, rug=.04); rachas(S, 9, I.bri, 13, .009); [chama(S(x, .95, .0), .19, .030, I.fogo, sem=i) for i, x in enumerate((-.8, -.4, 0, .4, .8))]; [pedra(S(x, z, .015), .045, m, i, (1, .5, 1)) for i, (x, z) in enumerate(((-.5, .5), (.5, .45), (-.4, -.4), (.45, -.5), (0, .05)))]; bola(S(0, .05, .045), .036, I.bri)
    if n == 14: S = placa("torre", .56, .86, I.ped, I.ped, .06, .024, rug=.04); R = random.Random(14); [pedra(S(x, z, .012), .050 + .035 * R.random(), I.ped, i, (1.2, .5, 1)) for i, (x, z) in enumerate([(R.uniform(-.85, .85), R.uniform(-.85, .85)) for _ in range(26)])]; [bola(S(x, z, .035), .035, I.fol, esc=(1.4, .5, .6), rug=.5, seg=9) for x, z in ((-.7, .75), (.4, .85), (.75, .1), (-.5, -.3), (.2, -.75))]; rachas(S, 5, I.bri, 14, .008); [chifre(S(s * .6, .8, .02), [(s * .08, -.02, .06), (s * .14, -.02, .14), (s * .06, -.02, .22)], .026, I.ped, None) for s in (-1, 1)]
    if n == 15: S = placa("redondo", .64, .70, I.esc, I.met, .05, .016, bojo=.04); bola(S(0, .05, -.03), .20, mat("lua", (.70, .74, .82), (.36, .40, .50), 6, .7, 0, .9, .02, .3, emi=C.luz, forca=.22), esc=(1, .45, 1), rug=.03, seg=26); [pena(S(math.sin(a) * .80, math.cos(a) * .80, .02), (math.sin(a), -.12, math.cos(a)), .20, pano("pl2", (.30, .36, .50)), cima=(0, -1, 0), larg=.3) for a in np.linspace(1.4, 4.9, 11)]; lobo(S(0, -.35, .06), .85); [tubo([S(-.45 + .3 * i, .85, .03), S(-.5 + .3 * i, .45, .10)], [.012, .002], I.osso) for i in range(4)]
    if n == 16: S = placa("folha", .60, .92, casc, casc, .08, .024, rug=.035); [tubo(bez([S(0, -.8, .02), S(s * x, -.2, .06), S(s * x * 1.3, .4, .03), S(s * x * .5, .9, .02)], 14), [.018 - .001 * i for i in range(14)], casc, None, 7, .25) for s in (-1, 1) for x in (.3, .7)]; bola(S(0, .1, .02), .060, I.gema); rachas(S, 7, I.bri, 16, .008); [folha(S(math.sin(a) * .88, math.cos(a) * .88, .01), (math.sin(a), -.3, math.cos(a)), .17, I.fol, cima=(0, -1, 0)) for a in np.linspace(0, TAU, 15)[:-1]]; [flor(S(x, z, .03), (x * .5, -1, z * .3), .070, _petala(), I.gema) for x, z in ((-.5, .5), (.5, .45), (-.45, -.35), (.4, -.45))]; galhada(S(0, .85, .02), .20, casc, .014, 1.1, 2, I.fol)
    if n == 17: m = mat("esd", (.10, .30, .06), (.03, .10, .02), 20, .32, .2, .9, .012, .6, verniz=.4); S = placa("garra", .58, .94, m, I.met, .09, .016, bojo=.03); [folha(S(x, z, .012), (x * .25, -.20, -1), .15, m if (i + j) % 5 else I.met, cima=(0, -1, 0), larg=.80) for j, z in enumerate(np.linspace(-.55, .95, 9)) for i, x in enumerate(np.linspace(-.80, .80, 6) + (.13 if j % 2 else -.03))]; dragao(S(0, .15, .06), 1.05); beira(S, 12, .12, I.osso, .018)
    if n == 18: S = placa("lapide", .60, .92, I.ped, I.ped, .06, .028, rug=.05); R = random.Random(18); [pedra(S(x, z, .0), .06 + .05 * R.random(), I.ped, i, (1.2, .5, .9)) for i, (x, z) in enumerate([(R.uniform(-.85, .85), R.uniform(-.9, .3)) for _ in range(22)])]; [bola(S(x, z, .02), .075, I.fol, esc=(1.5, .5, .6), rug=.5, seg=11) for x, z in ((-.6, .6), (0, .72), (.6, .58), (-.3, .45), (.35, .42))]; [folha(S(x, z, .03), (R.uniform(-1, 1), -.6, 1), .10, I.fol) for x, z in [(R.uniform(-.8, .8), R.uniform(.45, .95)) for _ in range(18)]]; [flor(S(x, z, .05), (x * .4, -1, .6), .05, _petala(), I.gema, n=5) for x, z in ((-.5, .65), (.1, .75), (.55, .5))]; tubo([S(.1, .45, .05), S(-.05, .1, .05), S(.1, -.3, .05), S(0, -.85, .04)], [.012, .016, .020, .026], I.bri, None, 8); [ponta(S(x, .85, .0), S(x, 1.22, .0), .012, I.mad, n=5) for x in (-.4, .45)]
    if n == 19: S = placa("redondo", .66, .76, I.cou, I.osso, .06, .018, bojo=.04); lobo(S(0, .32, .05), .95); corvo(S(-.45, -.15, .05), .85); cervo(S(.45, -.12, .05), .65); [dragao(S(0, -.52, .05), .60)] if 0 else lobo(S(0, -.50, .04), .70); galhada(S(0, .55, .03), .25, I.osso, .015, 1.0, 3); [pena(S(math.sin(a) * .88, math.cos(a) * .88, .0), (math.sin(a), -.08, math.cos(a)), .20, pano("pl3", (.55, .30, .12), (.12, .06, .03)), cima=(0, -1, 0), larg=.3) for a in np.linspace(1.1, 5.2, 13)]; [tufo(S(math.sin(a) * .9, math.cos(a) * .9, .0), (math.sin(a), -.3, math.cos(a)), .10, I.pel, n=9, sem=i) for i, a in enumerate(np.linspace(-1, 1, 6))]; aro(S(0, 0, .05), .20, .007, I.bri)
    if n == 20:
        S = placa("redondo", .70, .78, mat("ceu", (.05, .22, .30), (.55, .42, .16), 3, .4, 0, .4, .01, .2, emi=C.luz, forca=.12, estica=(1, 1, 5)), I.mad, .05, .026, bojo=.04); R = random.Random(20); [grade(lambda u, v, k=k: S((2 * u - 1) * .93, -.92 + v * (.62 + .30 * k + .16 * noise.noise(V((u * 4, k * 5, 1)))), .040 - .012 * k) if abs(2 * u - 1) < 2 else None, 24, 4, (I.fol, I.ped, I.ped)[k], None, .010) for k in range(3)]
        bola(S(0, .42, .02), .065, I.bri); raios_sol(S(0, .42, .025), .07, .14, 14, I.met, I.bri, r=.008); [tubo(helice(0, 0, 0, 0, 1, 3), .001, I.mad) for _ in ()]; [folha(S(math.sin(a) * .95, math.cos(a) * .95, .01), (math.sin(a), -.2, math.cos(a)), .15, I.fol, cima=(0, -1, 0)) for a in np.linspace(0, TAU, 19)[:-1]]; [flor(S(math.sin(a) * .93, math.cos(a) * .93, .03), (math.sin(a) * .5, -1, math.cos(a) * .5), .065, _petala(), I.gema) for a in (.9, 2.4, 3.9, 5.4)]; galhada(S(0, .90, .01), .25, I.mad, .016, 1.05, 3, I.fol, _petala()); tubo([S(-.1, -.25, .05), S(.1, -.5, .055), S(-.05, -.85, .05)], [.008, .014, .022], I.bri, None, 7)


def cervo(c, k):
    c = V(c); m = mat("cerv", (.46, .36, .24), (.20, .13, .08), 14, .7, 0, .8, .01, .5, pelo=.3); bola(c, .058 * k, m, None, (.85, .9, 1.1), .06); tubo([c + V((0, -.02, -.02)) * k, c + V((0, -.07, -.09)) * k, c + V((0, -.085, -.13)) * k], [.045 * k, .030 * k, .022 * k], m, None, 10); bola(c + V((0, -.105, -.128)) * k, .012 * k, preto(), seg=8); [(bola(c + V((s * .040, -.040, .01)) * k, .010 * k, preto(), seg=8), folha(c + V((s * .045, .0, .03)) * k, (s, -.2, .35), .09 * k, m, larg=.5)) for s in (-1, 1)]


# ------------------------------------------------------------------ livros do Arcanista (abertos, páginas para -Y, flutuando na palma)
def _la(n):
    t = C.t; L, A = .19 + .06 * t, .30 + .07 * t; g = .022 + .022 * t; capa_ = {0: I.cou, 7: I.ped, 12: I.met, 14: I.ped, 17: pano_ceu("capag", (.03, .05, .2), (.7, .8, 1), True), 20: pano_ceu("capag", (.3, .2, .4), (1, .8, 1), True)}.get(n, couro("capal", mis(C.cor, (.10, .05, .03), .3)))
    if n in (4, 9): capa_ = couro("capal", vezes(C.cor, 1.0))
    ab = rad(16)                                             # abertura: cada lado sobe um pouco
    lado = lambda s, x, y, z: V((s * x * math.cos(ab), -x * math.sin(ab) + y, z))
    for s in (-1, 1):
        vs = [lado(s, x, y, z) for x in (0, L + .012) for y in (.0, .012) for z in (-A / 2 - .010, A / 2 + .010)]; malha(vs, [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)], capa_, False, bev=.004)
        curva_ = lambda u: g * (.35 + .65 * math.sin(math.pi * min(1, u * 1.25 + .06)) ** .6)
        grade(lambda u, v, s=s: lado(s, u * L, -curva_(u), (v - .5) * A), 10, 2, I.pap, None, .002); [grade(lambda u, v, s=s, z=z: lado(s, u * L, -curva_(u) * v, z), 10, 5, I.pap, None, .001) for z in (-A / 2, A / 2)]; grade(lambda u, v, s=s: lado(s, L, -curva_(1) * v, (u - .5) * A), 3, 4, I.pap, None, .001)
        tinta = mat("tinta", (.05, .03, .02), (.03, .02, .01), 9, .8) if n < 2 else I.bri; R = random.Random(n * 2 + (s > 0))
        for i in range(8 if n < 14 else 6): z = A * (.38 - .105 * i); x1 = L * (.62 + .24 * R.random()); tubo([lado(s, x, -curva_(x / L) - .0025, z) for x in np.linspace(L * .16, x1, 6)], .0022 if n < 2 else .0028, tinta if i % 3 or n < 2 else I.met, None, 4) if not (n > 1 and s > 0 and i in (2, 3, 4)) else None
        if n > 1 and s > 0: aro(lado(s, L * .52, -curva_(.5) - .004, A * .08), A * .13, .0035, I.bri, (0, -1, 0)); runa(lado(s, L * .52, -curva_(.5) - .006, A * .08), A * .17, I.bri, sem=n, r=.004)
        if n > 0: [chapa([(0, 0), (.045, 0), (0, .045)], .018, I.met, Matrix.Translation(lado(s, L + .014, .006, zz)) @ Matrix.Rotation(rad(0), 4, "Y") @ Matrix.Diagonal((-s, 1, -1 if zz > 0 else 1, 1))) for zz in (-A / 2 - .012, A / 2 + .012)]
    tubo([(0, .010, -A / 2 - .012), (0, .010, A / 2 + .012)], .014, capa_, None, 8); n > 0 and [torno([(.015, z - .005), (.018, z), (.015, z + .005)], I.met, None, (0, .010, 0)) for z in (-A * .35, 0, A * .35)]
    grade(lambda u, v: V(((u - .5) * .018, -.012 - .03 * v - .0 * u, -A / 2 - .10 * v)), 1, 8, I.pan, None, .002)
    top = lambda x, z, y=.0: V((x, -.06 - y, z))
    if tem("chamas"): [chama(lado(s, L * u, -g, z), .13 + .05 * t, .022, I.fogo, sem=i, d=(0, -1, .35)) for i, (s, u, z) in enumerate(((1, .9, A * .45), (-1, .9, A * .45), (1, .95, -A * .35), (-1, .95, -A * .35), (1, .3, A * .5)))]
    if tem("runas", "runas_orbita") or n in (1, 2): [runa(top(math.cos(a) * L * .8, math.sin(a) * A * .42, .04 + .05 * (i % 2)), .055 + .02 * t, I.bri, d=(.1, -.6, .5), sem=i + n) for i, a in enumerate(np.linspace(.2, TAU + .2, 4 + n // 4)[:-1])]
    if tem("cristais"): [cristal(lado(s, L, 0, A * z), .11, .015, I.vid, d=(s, -.5, z)) for s in (-1, 1) for z in (-.45, 0, .45)]
    if tem("fios_raio"): [raio(top(-L * .8, A * (.35 - .3 * i), .02), top(L * .8, A * (.25 - .25 * i), .05), .0055, I.bri, i + n) for i in range(3)]
    if tem("estrelas", "galaxia"): [estrela(top(math.cos(i * 2.1) * L * (.3 + .1 * (i % 4)), math.sin(i * 2.1) * A * .4, .03 + .03 * (i % 3)), .024 + .010 * (i % 2), (0, -1, .3), I.bri) for i in range(8)]
    if tem("engrenagens"): roda(top(L * .55, A * .36, .02), .055, I.met, (0, -1, .1)); roda(top(-L * .6, -A * .34, .02), .045, I.met, (0, -1, .1)); aro(top(0, 0, .06), .07, .007, I.met, (0, -1, .1)); [tubo([top(0, 0, .065), top(x, z, .065)], .005, I.bri) for x, z in ((0, .055), (.035, .01))]
    if tem("sol"): bola(top(0, 0, .09), .032, I.bri); raios_sol(top(0, 0, .09), .036, .085, 14, I.met, I.bri, (0, -1, .1), .007)
    if tem("fitas"): [fita(lado(s, L * .7, 0, -A / 2), (s * .5, .3, -1), .24, .03, I.pan, s) for s in (-1, 1)]
    if n == 20: [pena(lado(s, L * .6, -g, A * .5), (s * .7, -.5, 1), .22, pano("pluma", (.92, .88, .95), (.62, .45, .75)), cima=(0, -1, 0), raque=I.bri) for s in (-1, 1)]


def secundaria():
    _mats()
    if C.classe == "arcanista": _la(C.n); HASTE["escudo"] = _solda("x_livro")
    else:
        (_en if C.classe == "necromancer" else _ed)(C.n)
        o = _solda("p_escudo_malha"); e = bpy.data.objects.new("p_escudo_g", None); bpy.context.scene.collection.objects.link(e); o.parent = e; o.matrix_local = Matrix(((0, 0, 1, 0), (-1, 0, 0, 0), (0, -1, 0, 0), (0, 0, 0, 1))); HASTE["escudo"] = e; C.lista.append(e)          # virado pelo pai: o veio da madeira fica como foi modelado


# ------------------------------------------------------------------ mochilas (centro nas costas, por cima da capa)
def _saco(w, h, p, m, c, rug=.10, sem=0, pot=.55):
    """bolsa macia: caixa arredondada com pregas"""
    c = V(c); N, M_ = 26, 18; vs = []
    for i in range(M_ + 1):
        f = math.pi * i / M_
        for j in range(N):
            a = TAU * j / N; sg = lambda q: math.copysign(abs(q) ** pot, q); d = V((sg(math.sin(f)) * sg(math.cos(a)) * w / 2, sg(math.sin(f)) * sg(math.sin(a)) * p / 2, sg(math.cos(f)) * h / 2)); k = 1 + rug * noise.noise(d * 9 + V((sem, 0, 0))) + .05 * (d.z < 0); vs.append(c + V((d.x * k, d.y * k, d.z)))
    return malha(vs, [(i * N + j, i * N + (j + 1) % N, (i + 1) * N + (j + 1) % N, (i + 1) * N + j) for i in range(M_) for j in range(N)], m, nome="saco")


def _alcas(m, f):
    """tiras por cima dos ombros até debaixo do braço"""
    for s in (-1, 1):
        a = [V((s * .10, .20, 1.44))] + [V((s * .118, y, z)) for y, z in ((.12, 1.555), (.02, 1.575), (-.075, 1.52))] + [tronco(rad(-90 + s * q), z, .062) for q, z in ((42, 1.42), (50, 1.32), (66, 1.22))] + [tronco(rad(s * 0 + (0 if s > 0 else 180)), 1.17, .070), V((s * .13, .20, 1.12))]
        P = [a[0]] + [a[i].lerp(a[i + 1], k) for i in range(len(a) - 1) for k in (.5, 1)]; tubo(P, .021, m, None, 8, 0, .35); caixa(tronco(rad(-90 + s * 47), 1.36, .074), (.050, .016, .034), f, None, .004)


def _fosco(m):
    """couro da mochila sem reflexo: a aba lisa virava espelho em algumas poses"""
    if m.name.endswith("_fosco"): return m
    m = m.copy(); m.name = m.name.split(".")[0] + "_fosco"; p = next(x for x in m.node_tree.nodes if x.type == "BSDF_PRINCIPLED")
    p.inputs["Roughness"].default_value = .85; p.inputs["Specular IOR Level"].default_value = .12; p.inputs["Coat Weight"].default_value = 0; return m


def _mo(n, cl):
    velho = I.cou, I.pan; I.cou, I.pan = _fosco(I.cou), _fosco(I.pan)
    try: _mo2(n, cl)
    finally: I.cou, I.pan = velho


def _mo2(n, cl):
    t = C.t; w, h, p = .30 + .08 * t, .36 + .10 * t, .16 + .05 * t; y = .225 + p / 2; c = V((0, y, 1.25)); y1 = c.y + p / 2; ft = lambda x, z, o=.012: V((x * w / 2, y1 + o - .035 * (abs(x) ** 3), c.z + z * h / 2)); TR = (0, 1, 0)
    pele = {"necromancer": I.cou, "arcanista": I.pan, "druida": I.cou}[cl]
    C.icone or _alcas(I.cou, I.met)
    def base(m=None, aba=True, bolsos=True):
        _saco(w, h, p, m or pele, c)
        if aba: grade(lambda u, v: V(((u - .5) * w * 1.04, c.y - p * .30 + (p * .80 + .022) * min(1, v * 2.0) ** .8 + .006, c.z + h * .47 + .022 * math.sin(math.pi * min(1, v * 2)) - h * .52 * max(0, v - .42) / .58)), 12, 14, m or pele, None, .010, borda=I.met if n > 1 else I.cor, rb=.006)
        if bolsos: [_saco(w * .26, h * .42, p * .6, m or pele, (s * w * .56, c.y, c.z - h * .22), .10, s) for s in (-1, 1)]
        [(tubo([ft(x, .15), ft(x, -.40)], .011, I.cou, None, 6, 0, .5), caixa(ft(x, -.16, .022), (.034, .012, .030), I.met, None, .003)) for x in (-.45, .45)]
    def rolo(m, z=None, r=.055): z = z or c.z + h * .56 + r * .6; tubo([(x, c.y, z) for x in np.linspace(-w * .62, w * .62, 9)], r, m, None, 14, .06); [torno([(r * 1.04, -.012), (r * 1.10, 0), (r * 1.04, .012)], I.cou, None, (x, c.y, z), giro=Matrix.Rotation(rad(90), 3, "Y"), seg=16) for x in (-w * .38, w * .38)]
    def bau(m, f): caixa((c.x, c.y, c.z - h * .10), (w, p, h * .72), m, None, .008); grade(lambda u, v: V(((u - .5) * w * 1.02, c.y - math.cos(math.pi * v) * p * .52, c.z + h * .26 + math.sin(math.pi * v) * h * .20)), 6, 14, m, None, .012, borda=f, rb=.008); [caixa((x * w, c.y, c.z - h * .10), (.030, p * 1.05, h * .74), f, None, .004) for x in (-.36, .36)]; caixa(ft(0, .40, .012), (.06, .03, .06), f, None, .006); bola(ft(0, .40, .034), .014, I.gema)
    if cl == "necromancer":
        if n == 0: _saco(w, h, p, pano("juta", (.24, .17, .10), (.10, .06, .03), 30), c, .22, 1, .8); tubo([V((math.cos(a) * w * .20, c.y + math.sin(a) * p * .26, c.z + h * .47)) for a in np.linspace(0, TAU, 16)], .011, I.cor); [ponta((x, c.y, c.z + h * .42), (x * 2.2, c.y + .02, c.z + h * .42 + q), .014, I.osso, n=7) for x, q in ((-.04, .16), (.03, .20), (.06, .12))]; [bola((x * 2.2, c.y + .02, c.z + h * .42 + q), .020, I.osso, rug=.3, seg=9) for x, q in ((-.04, .16), (.03, .20))]
        elif n in (2,): bau(I.ped, I.met); caveira(ft(0, -.30, .03), .55, I.osso, d=TR)
        elif n == 3: _saco(w * .8, h * .8, p * .8, I.car, c, .2); [tubo([V((0, y1 - .02, z)), V((s * w * .45, y1 + .01, z + .02)), V((s * w * .62, c.y, z - .02)), V((s * w * .35, c.y - p * .5, z - .03))], [.016, .015, .013, .008], I.osso, None, 8, .06) for z in np.linspace(c.z - h * .42, c.z + h * .42, 6) for s in (-1, 1)]; [bola((0, y1, z), .024, I.osso, rug=.2, seg=9) for z in np.linspace(c.z - h * .5, c.z + h * .5, 9)]
        elif n == 4: base(); [(torno([(.002, -.07), (.030, -.066), (.034, -.02), (.034, .03), (.014, .05), (.014, .075), (.020, .078)], I.vid, None, ft(x, z, .035)), torno([(.016, .072), (.014, .095), (.001, .097)], I.mad, None, ft(x, z, .035))) for x, z in ((-.62, -.25), (-.2, -.30), (.2, -.25), (.62, -.30), (-.4, .42), (.1, .46), (.5, .42))]
        elif n == 6: base(aba=False); [caveira(ft(x, z, .02), .56, I.osso, d=(x * .4, 1, 0)) for x, z in ((-.5, .6), (.5, .6), (0, .35), (-.55, 0), (.55, -.02), (0, -.25), (-.5, -.6), (.5, -.62), (0, .95))]
        elif n == 8: m = mat("larva", (.36, .11, .085), (.12, .022, .02), 14, .4, 0, .9, .014, .4, verniz=.5); [tubo([V((math.cos(a) * w * .52 * q, c.y + math.sin(a) * p * .6 * q, z)) for a in np.linspace(0, TAU, 24)], .034, m, None, 9, .08) for z, q in zip(np.linspace(c.z - h * .5, c.z + h * .5, 9), (.45, .75, .92, 1, 1, .98, .9, .75, .5))]; _saco(w * .9, h, p, m, c); [ponta((s * w * .5, c.y, z), (s * w * .82, c.y + .04, z - .04), .012, I.osso, arco=(0, 0, .02)) for s in (-1, 1) for z in np.linspace(c.z - .14, c.z + .14, 4)]; [bola(ft(0, z, .03), .014, I.bri, seg=8) for z in (-.5, 0, .5)]
        elif n == 10: base(I.car, False); bola(ft(0, .05, -.02), .12, preto(), esc=(1.1, .4, .7)); Q = np.linspace(0, TAU, 17)[:-1]; dentes([ft(0, .05, .03) + V((math.cos(a) * .125, 0, math.sin(a) * .078)) for a in Q], [V((-math.cos(a) * .6, .4, -math.sin(a))) for a in Q], .055, I.osso); [olho(ft(x, .72, .01), .026, d=TR, palp=I.car) for x in (-.5, 0, .5)]
        elif n in (11, 18): bau(I.esc, I.met); caveira(ft(0, -.20, .03), .85, I.osso, d=TR); [ponta((x * w, c.y, c.z + h * .46), (x * w * 1.15, c.y, c.z + h * (.62 + .1 * (x == 0))), .016, I.met) for x in (-.4, -.2, 0, .2, .4)]; n == 18 and [pena((s * w * .5, c.y, c.z), (s, .3, .8 - .4 * k), .30, I.osso, cima=(0, 1, 0)) for s in (-1, 1) for k in range(4)]
        elif n == 13: m = mat("abis", (.055, .022, .085), (.012, .006, .02), 16, .35, .1, .9, .012, .5, verniz=.5); base(m, False); bola(ft(0, .1, -.02), .11, preto(), esc=(1, .4, 1)); aro(ft(0, .1, .02), .115, .014, I.bri, TR); [tentaculo(ft(math.cos(a) * .4, .1 + math.sin(a) * .4, .0), (math.cos(a), .7, math.sin(a)), .24, .017, m, sem=i) for i, a in enumerate(np.linspace(0, TAU, 9)[:-1])]
        elif n in (16, 20): caixa(c, (w, p, h * 1.10), I.ped if n == 16 else I.esc, None, .010); f = FORMAS["caixao"]; grade(lambda u, v: V(((2 * u - 1) * f(v) * w * .46, y1 + .02, c.z + (v - .5) * h * 1.06)), 8, 14, I.ped if n == 16 else I.met, None, .02, borda=I.met, rb=.009); caveira(ft(0, .42, .05), .85 + .2 * (n == 20), I.osso, d=TR); [tubo([ft(0, z, .05), ft(s * .5, z + .05, .055), ft(s * .7, z - .08, .03)], [.012, .012, .006], I.osso, None, 7) for z in (-.1, -.3, -.5) for s in (-1, 1)]; [chama((s * w * .42, c.y, c.z + h * .55), .20, .030, I.fogo, sem=s) for s in (-1, 1)]; n == 20 and [chifre(ft(s * .3, .62, .04), [(s * .06, .02, .05), (s * .14, .02, .10), (s * .12, 0, .20)], .018, I.osso, None) for s in (-1, 1)]
        else:
            base()
            if tem("caveiras", "chifres", "asas_osso", "chifres_grandes") or n in (1, 5): caveira(ft(0, -.12, .035), .66, I.osso, d=TR)
            if tem("espinhos", "pregos"): [ponta((s * w * .52, c.y, c.z + q * h), (s * w * .80, c.y + .02, c.z + q * h + .03), .014, I.met) for s in (-1, 1) for q in (-.1, .12, .34)]
            if tem("corrente", "correntes_brasa"): [corrente([ft(-1, z, .02), ft(0, z - .16, .04), ft(1, z, .02)], I.bri if tem("correntes_brasa") else I.met, None, .034, .006) for z in (.45, -.25)]
            if tem("luas"): crescente(ft(0, -.1, .04), .085, I.bri, TR, giro=90)
            if tem("asas_osso"): [pena((s * w * .45, c.y + .02, c.z + .05), (s, .3, .8 - .45 * k), .25, I.osso, cima=(0, 1, 0)) for s in (-1, 1) for k in range(3)]
            if tem("chamas", "correntes_brasa"): [chama((x * w, c.y, c.z + h * .46), .17, .028, I.fogo, sem=int(x * 9)) for x in (-.35, 0, .35)]
            if n in (7, 12): rolo(I.pan); [tubo([(w * .46, c.y, c.z - h * .3), (w * .62, c.y - .02, c.z + h * .95)], .010, I.mad), lamina([(w * .62 + .004 * i, c.y - .02, c.z + h * .95 + .02 * i) for i in range(6)], [.02, .05, .04, .03, .015, .002], .012, I.aco)]
            if n == 15: [bola(ft(x, z, .02), .034, I.vid, esc=(.8, .8, 1.3), seg=10) for x, z in ((-.5, -.3), (0, -.45), (.5, -.25), (-.25, .2), (.3, .25))]
            if n == 19: bola(ft(0, .05, .02), .075, preto(), esc=(1, .6, 1)); aro(ft(0, .05, .05), .085, .011, I.bri, TR)
    if cl == "arcanista":
        if n == 16 or n == 8: caixa(c, (w * 1.05, p, h * 1.05), I.mad2, None, .010); R = random.Random(n); [(caixa((x, y1 - .005, c.z + z * h), (.026, .06, h * (.24 + .05 * R.random())), couro("lv%d" % (i % 4), ((.25, .04, .04), (.05, .10, .25), (.05, .18, .08), (.28, .18, .05))[i % 4]), None, .003), caixa((x, y1 + .026, c.z + z * h + .02), (.028, .004, .008), I.met)) for z in (-.32, 0, .32) for i, x in enumerate(np.linspace(-w * .42, w * .42, 9))]; [caixa((0, y1, c.z + z * h), (w * 1.08, .07, .014), I.met, None, .003) for z in (-.50, -.17, .15, .50)]; n == 16 and [runa(ft(math.cos(a) * 1.2, math.sin(a) * 1.15, .06), .08, I.bri, d=TR, sem=i) for i, a in enumerate(np.linspace(0, TAU, 7)[:-1])]
        else:
            base(); n in (1, 3, 9, 13) or rolo(I.pan if n % 2 else I.cou)
            if n == 1: [tubo([(x, c.y, c.z + h * .38), (x * 1.15, c.y + .01, c.z + h * .74)], .020, I.pap, None, 10) for x in (-.09, -.04, .01, .06, .10)]
            if tem("chamas"): [chama((x * w, c.y, c.z + h * .5), .15 + .05 * t, .026, I.fogo, sem=int(x * 9)) for x in (-.4, 0, .4)]
            if tem("runas", "runas_orbita", "barrado"): runa(ft(0, -.35, .02), .13, I.bri, d=TR, sem=n, r=.009)
            if tem("estrelas", "galaxia"): [estrela(ft(x, z, .025), .034, TR, I.bri) for x, z in ((-.6, .3), (.6, .1), (-.3, -.7), (.5, -.65), (0, .55))]
            if tem("sol"): bola(ft(0, .0, .04), .030, I.bri); raios_sol(ft(0, .0, .035), .034, .085, 14, I.met, I.bri, TR, .008)
            if tem("engrenagens"): roda(ft(-.35, .0, .03), .070, I.met, TR); roda(ft(.35, -.35, .03), .055, I.met, TR); [tubo([(w * .54, c.y, c.z), (w * .68, c.y, c.z)], .009, I.met), aro((w * .72, c.y, c.z + .02), .03, .008, I.met, (1, 0, 0))]
            if tem("cristais"): [cristal((x * w, c.y, c.z + h * .46), .14, .020, I.vid, d=(x, .1, 1)) for x in (-.45, -.22, .22, .45)]
            if tem("fios_raio"): [raio(ft(-.8 + .5 * i, .8, .03), ft(-.6 + .5 * i, -.8, .03), .007, I.bri, i) for i in range(4)]
            if tem("fitas"): [fita((s * w * .5, c.y, c.z + h * .4), (s, .5, 0), .40, .045, I.pan, s) for s in (-1, 1)]
            if n == 7: [tubo([ft(x + .15 * math.sin(z * 4 + x * 5), z, .012) for z in np.linspace(-.9, .3, 8)], .006, I.bri, None, 5) for x in (-.6, -.1, .5)]
    if cl == "druida":
        cs = mat("casca_e", (.15, .085, .042), (.035, .018, .010), 7, .85, 0, 1., .03, .5, estica=(5, 5, .9))
        if n in (1, 3, 11, 16, 18, 20):                       # cesto ou tronco oco com jardim em cima
            tr = n > 11; torno([(w * .30, -h * .5), (w * .42, -h * .42), (w * .48, -h * .05), (w * .52, h * .34), (w * .55, h * .40), (w * .47, h * .40), (w * .44, h * .28)], cs if tr or n == 3 else I.cor, None, c, (1, p / w * 1.5), 26, onda=lambda a, i: 1 + (.05 * math.sin(a * 6 + i) if tr else .02 * math.sin(a * 13 + i * 3.1)))
            if not tr: [tubo([V((math.cos(a) * w * (.44 + .04 * q) * (1 + .03 * (-1) ** j), c.y + math.sin(a) * p * (.68 + .07 * q), c.z + (q - .5) * h * .85)) for j, a in enumerate(np.linspace(0, TAU, 31))], .008, I.cor, None, 5) for q in np.linspace(0, .95, 8)]
            R = random.Random(n); top_ = lambda: V((R.uniform(-.40, .40) * w, c.y + R.uniform(-.40, .40) * p, c.z + h * .38)); [folha(top_(), (R.uniform(-1, 1), R.uniform(-.6, 1), R.uniform(.3, 1.4)), R.uniform(.10, .17), I.fol) for _ in range(16 + n)]; n != 1 and [flor(top_() + V((0, .02, .05)), (R.uniform(-.5, .5), .6, 1), .05 + .02 * t, _petala(), I.gema, n=6) for _ in range(3 + n // 5)]; n == 3 and [cogumelo(top_(), (0, .2, 1), .11, mat("cog", (.45, .12, .06), (.2, .04, .02), 12, .5)) for _ in range(3)]
            n > 12 and [tubo(bez([V((x * w, c.y, c.z + h * .3)), V((x * w * 1.4, c.y, c.z + h * .6)), V((x * w * 1.1, c.y + .03, c.z + h * .95))], 10), [.018 * (1 - i / 11) + .002 for i in range(10)], I.mad, None, 7, .2) for x in (-.35, .05, .4)]; n > 10 and [fita(ft(x, .7, .0), (x * .4, 1, 0), .30, .02, I.fol, x * 5) for x in (-.6, 0, .6)]; n == 20 and [bola(ft(0, -.1, .02), .055, I.gema), aro(ft(0, -.1, .03), .08, .007, I.bri, TR)]
        elif n in (14,): [pedra(c + V((x * w, yy * p, z * h)), r, I.ped, i) for i, (x, yy, z, r) in enumerate(((0, 0, -.2, .15), (-.25, .1, .12, .12), (.25, .1, .1, .12), (0, .2, .30, .11), (0, .3, -.1, .12), (-.3, .1, -.3, .09), (.3, .1, -.32, .09)))]; [bola(ft(x, z, .0), .05, I.fol, esc=(1.4, .7, .6), rug=.5, seg=10) for x, z in ((-.5, .7), (.4, .85), (0, .2))]; [tubo([ft(x, .6, .04), ft(x + .2, .0, .06), ft(x, -.6, .04)], .007, I.bri, None, 5) for x in (-.4, .25)]
        elif n == 7: fav(c + V((0, .02, 0)), w * .52, h * .95); [abelha((x, y1 + .05, z), .036, a) for x, z, a in ((-.12, 1.36, 1), (.14, 1.24, 3), (.0, 1.08, 5))]
        elif n == 19: bau(I.mad, I.osso); lobo(ft(0, .0, .03), .75, m=None) if 0 else caveira(ft(0, -.1, .02), .01, I.osso, d=TR); galhada((0, c.y + .02, c.z + h * .44), .26, I.osso, .015, .9, 3); [pena((s * w * .5, c.y, c.z + .1 - .1 * k), (s, .4, -.4), .20, pano("pl3", (.55, .30, .12), (.12, .06, .03)), cima=(0, 1, 0)) for s in (-1, 1) for k in range(3)]; [tubo([ft(-.45 + .3 * i, .2, .02), ft(-.55 + .3 * i, -.7, .02)], [.010, .003], I.bri) for i in range(4)]
        else:
            m = {5: mat("casco", (.13, .22, .13), (.05, .08, .05), 10, .35, 0, .8, .014, .5, verniz=.5), 9: mat("esca", vezes(C.det, .55), vezes(C.cor, .7), 26, .36, .1, .8, .01, .5, verniz=.4), 17: mat("esd", (.10, .30, .06), (.03, .10, .02), 20, .32, .2, .9, .012, .6, verniz=.4), 13: mat("carv", (.05, .032, .026), (.015, .01, .01), 8, .9, 0, 1., .03, .3)}.get(n); base(m); rolo(I.pel if tem("pele", "pele_grande") else I.pan); R = random.Random(n)
            if tem("pele", "pele_grande"): [tufo(ft(R.uniform(-.95, .95), .05 + .05 * R.random(), .01), (R.uniform(-.4, .4), .6, -1), .08, I.pel, n=7, abre=.6, sem=i) for i in range(14)]; [tufo(V((x, c.y + .04, c.z + h * .62)), (x * 2, .7, -.3), .09, I.pel, n=8, abre=.8, sem=i + 30) for i, x in enumerate(np.linspace(-w * .55, w * .55, 7))]
            if tem("penas"): pn = mat("pluma", (.035, .035, .06), (.09, .09, .16), 14, .35, .1, .6, .006, .4); [pena(ft(x, z, .02), (x * .3, .10, -1), .22, pn, cima=(0, 1, 0), larg=.3) for z in (.0, .4, .8) for x in np.linspace(-.8, .8, 5)]
            if tem("escamas", "escamas_dragao"): [folha(ft(x, z, .012), (x * .2, .22, -1), .10, m or I.cou, cima=(0, 1, 0), larg=.8) for z in np.linspace(-.5, .5, 5) for x in np.linspace(-.8, .8, 5)]
            if tem("presas", "garras", "ossos"): [ponta(ft(x, -.38, .02), ft(x * 1.1, -.85, .05), .013, I.osso, arco=(0, .02, 0)) for x in np.linspace(-.7, .7, 6)]
            if tem("chifres", "galhada"): galhada((0, c.y + .02, c.z + h * .5), .22, I.osso if n != 13 else I.mad2, .014, .95, 2)
            if tem("cristais_gelo"): [cristal((x * w, c.y, c.z + h * .5), .17, .022, I.vid, d=(x, .2, 1)) for x in (-.45, -.2, .2, .45)]
            if tem("brasas"): [chama((x * w, c.y, c.z + h * .5), .17, .028, I.fogo, sem=int(x * 9)) for x in (-.3, .3)]; [tubo([ft(x, .3, .012), ft(x + .2, -.1, .012), ft(x, -.7, .012)], .006, I.bri, None, 5) for x in (-.6, 0, .5)]
            if tem("luas"): crescente(ft(0, -.25, .04), .080, I.bri, TR, giro=90)
            if tem("conchas"): [torno([(.002, .03), (.02, .025), (.045, .0)], I.met, None, ft(x, -.3, .01), giro=Matrix.Rotation(rad(-90), 3, "X"), seg=12, onda=lambda a, i: 1 + .12 * math.cos(a * 8)) for x in (-.5, 0, .5)]; [fita(ft(x, -.6, .01), (x, 1, 0), .22, .03, I.fol, x * 9) for x in (-.6, .1, .7)]
            if tem("asas_folha"): [folha((s * w * .45, c.y + .02, c.z + .06), (s, .4, .8 - .5 * k), .34 - .05 * k, I.fol, cima=(0, 1, 0), larg=.55) for s in (-1, 1) for k in range(3)]
            if n == 0: [_saco(.13, .17, .09, I.cou, (s * w * .5, c.y + .02, c.z - .12), .1, s) for s in (-1, 1)]


def mochila():
    _mats(); _mo(C.n, C.classe); o = _solda("p_mochila"); prende(o, "spine_03")
    for s in o.material_slots:                               # casco, pedra e metal também: a tampa lisa virava um retângulo branco correndo de costas
        p = next((x for x in s.material.node_tree.nodes if x.type == "BSDF_PRINCIPLED"), None) if s.material and s.material.use_nodes else None
        if p is None or s.material.name.startswith(("i_bri", "i_vid", "i_gema", "i_fogo")): continue
        m = s.material = s.material.copy(); p = next(x for x in m.node_tree.nodes if x.type == "BSDF_PRINCIPLED"); r = p.inputs["Roughness"]
        for l in list(r.links): m.node_tree.links.remove(l)
        r.default_value = max(.72, r.default_value); p.inputs["Specular IOR Level"].default_value = min(.12, p.inputs["Specular IOR Level"].default_value); p.inputs["Coat Weight"].default_value = 0; p.inputs["Metallic"].default_value = min(.35, p.inputs["Metallic"].default_value)


# ------------------------------------------------------------------ anel e amuleto: só aparecem no ícone (modelados grandes, 1 = 1 metro)
def _tema(p, r, d=(0, -1, 0)):
    """o enfeite principal, do tamanho r, virado para d: serve ao anel e ao amuleto"""
    p = V(p); d = V(d); n = C.n; cl = C.classe
    if tem("olhos", "tentaculos"): olho(p, r * .8, d=d, palp=I.car if n == 20 else I.esc); [tentaculo(p, (math.cos(a), -.2, math.sin(a)), r * 1.5, r * .14, I.esc, sem=i) for i, a in enumerate(np.linspace(0, TAU, 8)[:-1])]; return
    if tem("bocas"): aro(p, r * .8, r * .22, I.car, d); bola(p, r * .7, preto(), esc=(1, .3, 1)); Q = np.linspace(0, TAU, 15)[:-1]; dentes([p + V((math.cos(a) * r * .72, -r * .15, math.sin(a) * r * .72)) for a in Q], [V((-math.cos(a), -.2, -math.sin(a))) for a in Q], r * .45, I.osso); return
    if tem("luas"): crescente(p, r * .8, I.met, d, giro=60, esp=r * .3, fio=I.bri, larg=.34); bola(p, r * .35, I.gema); return
    if tem("caveiras", "costelas", "mascara", "coroa", "chifres_grandes") or (cl == "necromancer" and n in (5, 7, 12, 14)):
        caveira(p, r * 9, I.osso, d=d, det=2600); tem("coroa", "coroa_grande", "coroa_grande") and [ponta(p + V((x * r, -r * .1, r * .85)), p + V((x * r * 1.3, -r * .1, r * (1.6 + .3 * (x == 0)))), r * .13, I.met) for x in (-.6, -.3, 0, .3, .6)]; tem("chifres", "chifres_grandes") and [chifre(p + V((s * r * .55, 0, r * .55)), [(s * r * .7, 0, r * .1), (s * r * 1.1, 0, r * .7), (s * r * .8, 0, r * 1.3)], r * .20, I.osso, None) for s in (-1, 1)]; [bola(p + V((s * r * .29, -r * .52, 0)), r * .10, I.bri, seg=9) for s in (-1, 1)] if I.lz and n > 5 else None; tem("chamas") and chama(p + V((0, 0, r * .8)), r * 1.5, r * .3, I.fogo, sem=1); return
    if tem("sol"): bola(p, r * .55, I.bri if n != 15 else preto()); aro(p, r * .62, r * .10, I.met, d); raios_sol(p, r * .66, r * 1.35, 16, I.met, I.bri, d, r * .13); return
    if tem("engrenagens"): roda(p, r * .95, I.met, d, 14, r * .16); aro(p + d * r * .12, r * .5, r * .07, I.bri, d); return
    if tem("galaxia"): bola(p, r * .75, pano_ceu("gal", (.05, .06, .25), (.8, .8, 1), True), seg=26); aro(p, r * 1.15, r * .07, I.bri, (.3, -.5, 1)); return
    if tem("runas_orbita", "runas") and cl == "arcanista": bola(p, r * .8, I.vid, esc=(1, .45, 1)); runa(p + d * r * .5, r * 1.1, I.bri, d=d, sem=n, r=r * .08); aro(p, r * .95, r * .13, I.met, d); return
    if tem("cristais", "cristais_gelo"): [cristal(p, r * (1.5 - .35 * abs(i)), r * .28, I.vid, d=(i * .45, -.2, 1)) for i in (-2, -1, 0, 1, 2)]; return
    if tem("estrelas"): estrela(p, r * 1.2, d, I.bri, 4); aro(p, r * .9, r * .09, I.met, (.3, -.6, 1)); return
    if tem("fios_raio"): bola(p, r * .6, I.vid); [raio(p, p + V((math.cos(a), -.2, math.sin(a))) * r * 1.3, r * .09, I.bri, i, 6, .16) for i, a in enumerate(np.linspace(0, TAU, 8)[:-1])]; return
    if tem("chamas", "brasas"): pedra(p, r * .6, mat("carvao", (.05, .03, .025), l_(1.0), 9, .8, 0, 1, .02, .3, emi=C.luz, forca=.35), n); chama(p, r * 1.9, r * .4, I.fogo, sem=1, n=7); return
    if tem("flores"): flor(p, d, r * 1.2, _petala(), I.gema, n=7); [folha(p, (math.cos(a), .1, math.sin(a)), r * 1.5, I.fol, cima=(0, -1, 0)) for a in (.5, 2.6, 4.7)]; return
    if tem("escamas_dragao"): dragao(p + V((0, r * .3, 0)), r * 9); return
    if tem("serpente"): cobra([p + V((math.sin(a) * r * .8, -r * .1 * i / 30, math.cos(a) * r * .8)) for i, a in enumerate(np.linspace(-.4, 5.0, 34))], r * .22, mat("cobra", vezes(C.luz, .5), vezes(C.cor, .5), 34, .36, 0, .8, .008, .4, verniz=.5)); return
    if tem("penas"): corvo(p + V((0, r * .2, 0)), r * 10); return
    if tem("galhada"): cervo(p, r * 9); galhada(p + V((0, 0, r * .5)), r * 1.6, I.osso, r * .14, .8, 3); return
    if tem("pele", "pele_grande", "espiritos") and n != 7: lobo(p + V((0, r * .3, 0)), r * 9); return
    if tem("favos"): bola(p, r * .8, mat("ambar", (.75, .32, .03), (.5, .15, .01), 5, .05, 0, .2, .004, .3, emi=(1, .5, .05), forca=.35, verniz=1), esc=(1, .6, 1.2)); abelha(p + V((0, -r * .5, 0)), r * .8, 1.2); return
    if tem("pedras"): pedra(p, r * .9, I.ped, n); [tubo([p + V((x * r, -r * .85, r * .6)), p + V((x * r + r * .15, -r * .92, 0)), p + V((x * r, -r * .8, -r * .6))], r * .06, I.bri) for x in (-.25, .25)]; return
    if tem("conchas"): bola(p, r * .55, I.vid); torno([(r * 1.1, -.0), (r * .8, r * .3), (r * .2, r * .45)], I.met, None, p, giro=Matrix.Rotation(rad(-90), 3, "X"), seg=26, onda=lambda a, i: 1 + .10 * math.cos(a * 12), esp=r * .06); return
    if tem("folhas", "musgo", "casca", "cipos"): bola(p, r * .5, I.gema); [folha(p, (math.cos(a), -.15, math.sin(a)), r * 1.5, I.fol, cima=(0, -1, 0), larg=.55) for a in np.linspace(.4, TAU + .4, 7)[:-1]]; return
    if tem("escamas", "ossos", "presas"): bola(p, r * .5, I.gema); [ponta(p + V((math.cos(a), 0, math.sin(a))) * r * .5, p + V((math.cos(a), -.1, math.sin(a))) * r * 1.4, r * .2, I.osso) for a in np.linspace(0, TAU, 8)[:-1]]; return
    if tem("vermes"): P = [p + V((math.sin(a) * r * .7 * (1 - i / 60), -r * .02 * i, math.cos(a) * r * .7 * (1 - i / 60))) for i, a in enumerate(np.linspace(0, 11, 44))]; tubo(P, [r * .22 * (1 + .12 * (i % 3 == 0)) for i in range(44)], mat("larva", (.36, .11, .085), (.12, .022, .02), 14, .4, 0, .9, .014, .4, verniz=.5)); bola(P[-1], r * .16, I.bri); return
    if n == 0: bola(p, r * .55, I.osso if cl == "necromancer" else (I.vid if cl == "arcanista" else I.mad), rug=.12); return
    bola(p, r * .62, I.gema, esc=(1, .6, 1)); aro(p, r * .68, r * .16, I.met, d); [bola(p + V((math.cos(a) * r * .9, 0, math.sin(a) * r * .9)), r * .13, I.met, seg=8) for a in np.linspace(0, TAU, 9)[:-1]]


def anel():
    _mats(); n, t, cl = C.n, C.t, C.classe; R0 = .10; r = .017 + .006 * t; G = (0, -1, 0)
    m = {"necromancer": I.met if n not in (3, 6) else I.osso, "arcanista": I.met, "druida": I.mad if n < 5 or tem("casca", "cipos", "galhada_grande") else (I.osso if tem("presas", "garras") else I.met)}[cl]
    d = V((.35, -1, .30)).normalized(); M_ = olhar(d); F = lambda a, k=1.: M_ @ V((math.cos(a) * R0 * k, 0, math.sin(a) * R0 * k))
    if n == 0 or (cl == "druida" and m == I.mad): [tubo([F(a) + V((0, 0, 0)) + M_ @ V((math.cos(a) * math.cos(a * 7 + q) * r * .55, math.sin(a * 7 + q) * r * .55, math.sin(a) * math.cos(a * 7 + q) * r * .55)) for a in np.linspace(0, TAU, 90)], r * .55, m if n else (I.cor if cl == "druida" else I.met), None, 7) for q in (0, 2.1, 4.2)]
    else: torno([(R0 + r * math.cos(g), r * 1.5 * math.sin(g)) for g in np.linspace(0, TAU, 15)], m, None, (0, 0, 0), seg=64, giro=M_ @ Matrix.Rotation(rad(90), 3, "X"), onda=lambda a, i: 1 + (.02 * noise.noise(V((a * 3, i * .4, 0))) if cl != "arcanista" else 0)); [aro(M_ @ V((0, s * r * 1.3, 0)), R0 * 1.02, r * .28, I.met, d) for s in (-1, 1)]; n > 6 and [bola(F(a, 1 + r / R0) + d * 0, r * .36, I.gema, seg=8) for a in (.25, .6, math.pi - .6, math.pi - .25, -.4, math.pi + .4)]
    if n: _tema(F(math.pi / 2, 1.0) + V((0, -.012, .030)), .042 + .012 * t)
    elif cl == "druida": folha(F(math.pi / 2), (.5, -.3, .8), .07, I.fol)


def amuleto():
    _mats(); n, t, cl = C.n, C.t, C.classe; k = 1.0; P = [V((math.sin(a) * .13, .02, .12 - math.cos(a) * .15)) for a in np.linspace(rad(18), rad(342), 40)]
    if n < 1 or cl == "druida": tubo(P, .0055, I.cor if cl == "druida" else I.cou, None, 7, .15); cl == "druida" and n > 0 and [bola(P[i], .011, (I.osso, I.mad, I.gema)[i % 3], seg=9) for i in (2, 4, 6, 33, 35, 37)]
    else: corrente(P, I.met, None, .026, .0042)
    c = V((0, -.005, -.085)); n and aro((0, 0, -.030), .012, .004, I.met)
    if n == 0 and cl == "necromancer": tubo([(0, 0, -.02), (.002, 0, -.17), (.006, 0, -.20)], [.011, .009, .001], I.met, None, 6, .15); torno([(.001, -.012), (.024, -.018), (.022, -.026), (.008, -.028)], I.met, seg=7, liso=False); return
    if n == 0 and cl == "arcanista": cristal((0, 0, -.035), .13, .026, I.vid, d=(0, 0, -1)); torno([(.020, -.05), (.026, -.04), (.012, -.026)], I.met); return
    if n == 0: bola(c, .045, I.mad, esc=(.8, .7, 1.1), rug=.12); aro(c + V((0, -.02, .015)), .014, .006, preto()); return
    if cl != "druida" or n > 9: aro(c, .062 + .008 * t, .008, I.met); [bola(c + V((math.cos(a), 0, math.sin(a))) * (.066 + .008 * t), .009, I.gema if i % 2 else I.met, seg=8) for i, a in enumerate(np.linspace(0, TAU, 9)[:-1])]
    _tema(c + V((0, -.006, 0)), .046 + .010 * t); n > 8 and [cristal(c + V((x, 0, -.066 - .008 * t)), .05 + .02 * (x == 0), .009, I.vid, d=(x * 3, 0, -1)) for x in (-.03, 0, .03)]
