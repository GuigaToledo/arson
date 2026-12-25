# Bolsas das missões de chefe que não têm conjunto próprio (29 por classe, níveis 20 a 490). Cores e materiais do conjunto da faixa; os modelos se
# revezam (11 por classe) e ganham enfeites com o nível. Nas costas do corpo (+Y), sempre do mesmo tamanho. Usado por conjunto_classe.py com BOLSA=<nível>.
from conj_itens import *
import conj_itens as J

NIVEIS = [20, 40, 60, 70, 90, 110, 120, 140, 160, 170, 190, 210, 220, 240, 260, 270, 290, 310, 320, 340, 360, 370, 390, 410, 420, 440, 460, 470, 490]
MODELOS = {
    "necromancer": ["ossos", "lapide", "caixao", "jaula", "cranio", "turibulo", "costelas", "boca", "livro", "relicario", "maos"],
    "arcanista": ["pergaminhos", "luneta", "livros", "globo", "lanterna", "ampulheta", "frasco", "espelho", "alambique", "cubo", "orbe"],
    "druida": ["raizes", "cabaca", "ninho", "tronco", "casco", "colmeia", "caracol", "chifres", "planta", "pedra", "ovo"]}
TR = (0, 1, 0); W, H, P = .32, .40, .18; Y0 = .225 + P / 2; K = V((0, Y0, 1.25)); Y1 = Y0 + P / 2
F = lambda x, z, o=.012: V((x * W / 2, Y1 + o - .035 * abs(x) ** 3, K.z + z * H / 2))            # ponto na frente da bolsa
O = lambda x, y, z: K + V((x, y, z))
PENDE = []                                                    # [(objetos, pivô)]: o que balança ao andar


def modelo(nivel, cl): i = NIVEIS.index(nivel); return MODELOS[cl][i % 11], i // 11


def pende(p, f):
    a = len(C.lista); f(); l = C.lista[a:]; del C.lista[a:]; PENDE.append((l, V(p)))


def vira(p, f):
    """modelos que olham para a frente do corpo (-Y) passam a olhar para trás, para quem vê a bolsa"""
    a = len(C.lista); f(); M_ = Matrix.Translation(V(p)) @ Matrix.Rotation(math.pi, 4, "Z") @ Matrix.Translation(-V(p)); bpy.context.view_layer.update()
    for o in C.lista[a:]: o.matrix_world = M_ @ o.matrix_world


def suave(p, k=5):
    """perfil de vidro ou cabaça sem quinas"""
    q = [p[0]] + list(p) + [p[-1]]; r = []
    for i in range(1, len(q) - 2):
        a, b, c, d = [np.array(x, float) for x in q[i - 1:i + 3]]
        for t in np.linspace(0, 1, k, endpoint=False): r.append(tuple(np.maximum(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3), (.0005, -9))))
    return r + [tuple(p[-1])]


def cordao(p, comp, m, r=.005): tubo([V(p), V(p) - Z_ * comp * .5 + V((.004, 0, 0)), V(p) - Z_ * comp], r, m, None, 6)
def base_couro(m, larg=.94, alt=.94):
    """costado macio que encosta nas costas: some a emenda do objeto com o corpo"""
    J._saco(W * larg, H * alt, P * .55, m, O(0, -P * .24, 0), .08)
def cinta(x, m, f, o=.016): tubo([O(x * W, -P * .5, H * .45), O(x * W, 0, H * .52), F(x * 2, .85, o), F(x * 2, 0, o + .006), F(x * 2, -.85, o), O(x * W, 0, -H * .52)], .013, m, None, 8, 0, .45); caixa(F(x * 2, -.25, o + .014), (.040, .012, .034), f, None, .004)
def manta(z, m, r=.050): J.tubo([O(x, 0, z) for x in np.linspace(-W * .60, W * .60, 11)], r, m, None, 16, .06); [torno([(r * 1.05, -.011), (r * 1.12, 0), (r * 1.05, .011)], I.cou, None, O(x, 0, z), giro=Matrix.Rotation(rad(90), 3, "Y"), seg=16) for x in (-W * .36, W * .36)]
def caixote(m, f, h=.80, z=0.):
    """arca com cantoneiras e tampa curva"""
    caixa(O(0, 0, z - H * .06), (W, P, H * h), m, None, .010); grade(lambda u, v: O((u - .5) * W * 1.03, -math.cos(math.pi * v) * P * .53, z + H * (h * .5 - .06) + math.sin(math.pi * v) * H * .14), 8, 16, m, None, .014, borda=f, rb=.009)
    for x in (-1, 1): [caixa(O(x * W * .5, y * P * .5, z - H * .06), (.024, .024, H * h * 1.01), f, None, .005) for y in (-1, 1)]; [caixa(O(x * W * .28, 0, z - H * .06), (.026, P * 1.06, H * h * 1.01), f, None, .004)]


# ================================================================== Necromancer
def ossos(v):
    base_couro(I.cou); J._saco(W * .92, H * .62, P * .95, pano("juta_o", (.20, .14, .085), (.08, .05, .03), 30), O(0, .01, -H * .17), .20, 3); cinta(-.27, I.cou, I.met); cinta(.27, I.cou, I.met); R = random.Random(5 + v)
    for i in range(9 + 2 * v): x = R.uniform(-.38, .38) * W; a, b = O(x, R.uniform(-.2, .3) * P, H * .02), O(x * 1.7 + R.uniform(-.03, .03), R.uniform(-.1, .5) * P, H * R.uniform(.50, .72)); tubo([a, a.lerp(b, .5), b], [.013, .010, .013], I.osso, None, 8, .06); [bola(b + V((s * .012, 0, .006)), .016, I.osso, rug=.1, seg=9) for s in (-1, 1)]
    caveira(O(-.045, P * .34, H * .30), .72, I.osso, d=(-.3, 1, .15)); caveira(O(.085, P * .22, H * .36), .60, I.osso, d=(.5, 1, .1)); v and caveira(O(.02, P * .1, H * .50), .62, I.osso, d=(0, 1, .4))


def lapide(v):
    f = lambda z: math.sqrt(max(0, 1 - max(0, (z - .45) / .55) ** 2)); base_couro(I.cou); S = lambda x, z, o=0.: O(x * W * .50 * f(z), P * .30 + o, z * H * .56); pts = [(x * W * .50, z * H * .56) for x, z in [(-1, -1), (1, -1), (1, .45)] + [(math.cos(a), .45 + .55 * math.sin(a)) for a in np.linspace(.2, math.pi - .2, 12)] + [(-1, .45)]]
    chapa(pts, P * .55, I.ped, Matrix.Translation(O(0, P * .16, 0)), None, .012); B_ = [V((x, 0, z)) for x, z in pts]; tubo([O(p.x * .90, P * .455, p.z * .92) for p in B_ + B_[:1]], .010, I.met, None, 7)
    caveira(S(0, .52, P * .16), .80, I.osso, d=TR); [tubo([S(-.62, z, P * .17), S(.62, z + .02, P * .17)], .0055, preto(), None, 5) for z in (-.02, -.18, -.34)]; [runa(S(x, -.62, P * .18), .062, I.bri, d=TR, sem=i, r=.006) for i, x in enumerate((-.5, 0, .5))]
    [bola(S(x, z, P * .14), .035, I.fol, esc=(1.5, .5, .6), rug=.5, seg=10) for x, z in ((-.85, -.85), (.7, -.93), (.92, -.5))]; corrente([S(-1.05, .30, .02), S(-.4, .08, P * .22), S(.4, .20, P * .22), S(1.05, -.05, .02)], I.met, None, .036, .0065); v and [ponta(S(s * .8, .8, 0), S(s * 1.35, 1.35, 0), .016, I.met) for s in (-1, 1)]


def caixao(v):
    g = J.FORMAS["caixao"]; m = (I.mad2, I.mad2, I.esc)[v]; base_couro(I.cou, .8); p = [(s * g(z) * W * .50, (z - .5) * H * 1.16) for s, zs in ((1, np.linspace(0, 1, 9)), (-1, np.linspace(1, 0, 9))) for z in zs]
    chapa(p, P * .62, m, Matrix.Translation(O(0, P * .10, 0)), None, .010); chapa([(x * .86, z * .90) for x, z in p], .026, m, Matrix.Translation(O(0, P * .45, 0)), None, .006); tubo([O(x * .97, P * .42, z * .98) for x, z in p + p[:1]], .012, I.met, None, 8); tubo([O(x * .80, P * .47, z * .85) for x, z in p + p[:1]], .006, I.bri if v else I.met, None, 6)
    caveira(O(0, P * .47, H * .20), .95, I.osso, d=TR); [tubo([O(s * .012, P * .50, H * z), O(s * .070, P * .55, H * z + .012), O(s * .085, P * .48, H * z - .030)], [.011, .011, .005], I.osso, None, 7, .05) for z in (-.02, -.12, -.22) for s in (-1, 1)]; tubo([O(0, P * .50, H * z) for z in (.05, -.12, -.36)], .011, I.osso, None, 7, .15)
    [corrente([O(-W * .5, 0, H * z), O(0, P * .60, H * (z - .10)), O(W * .5, 0, H * z)], I.met, None, .034, .006) for z in ((.36,), (.36, -.30), (.36, -.30))[v]]; v == 2 and [ponta(O(s * W * .42, P * .1, H * z), O(s * W * .72, P * .15, H * (z + .16)), .018, I.osso) for s in (-1, 1) for z in (.1, .32)]


def jaula(v):
    base_couro(I.cou, .8); rr = lambda z: .135 * (1 if z < .22 else math.sqrt(max(.02, 1 - ((z - .22) / .36) ** 2))); G = [(math.cos(a), math.sin(a)) for a in np.linspace(0, TAU, 13)[:-1]]; o = P * .16
    torno([(.02, -.012), (.142, -.012), (.150, 0), (.142, .016), (.02, .016)], I.met, None, O(0, o, -H * .46)); [tubo([O(x * rr(z), o + y * rr(z), H * z) for z in np.linspace(-.46, .56, 16)], .0085, I.met, None, 7) for x, y in G]; [torno([(rr(z) * 1.0, -.010), (rr(z) * 1.08 + .004, 0), (rr(z), .010)], I.met, None, O(0, o, H * z)) for z in (-.12, .22)]
    torno([(.03, 0), (.036, .012), (.012, .03), (.012, .045)], I.met, None, O(0, o, H * .55)); aro(O(0, o, H * .55 + .065), .024, .007, I.met, TR); chama(O(0, o, -H * .38), .25, .060, I.fogo, sem=v); caveira(O(0, o + .015, -H * .02), (.80, .95, 1.0)[v], I.osso, d=TR); [chama(O(x, o, -H * .40), .15, .030, I.fogo, sem=i + 3) for i, x in enumerate((-.07, .07))]
    if v: [ponta(O(x * .148, o + y * .148, -H * .46), O(x * .20, o + y * .20, -H * .60), .014, I.met) for x, y in G[::2]]; [ponta(O(x * .14, o + y * .14, H * .22), O(x * .21, o + y * .21, H * .30), .012, I.met) for x, y in G[::2]]


def cranio(v):
    base_couro(I.cou, .8); caveira(O(0, P * .10, .0), 1.95, I.osso, d=TR); cinta(-.47, I.cou, I.met, -.03); cinta(.47, I.cou, I.met, -.03); [bola(O(s * .062, P * .50, .012), .024, I.bri if I.lz else preto(), seg=12) for s in (-1, 1)]
    if v == 0: [chifre(O(s * .10, P * .05, H * .30), [(s * .10, .02, .04), (s * .09, .02, .12), (s * -.02, .0, .10)], .024, I.osso, None) for s in (-1, 1)]
    if v == 1: tubo([O(math.cos(a) * .125, P * .10 + math.sin(a) * .115, H * .30) for a in np.linspace(0, TAU, 26)], .016, I.met, None, 8, 0, .6); [ponta(O(math.cos(a) * .125, P * .10 + math.sin(a) * .115, H * .30), O(math.cos(a) * .165, P * .10 + math.sin(a) * .15, H * (.52 + .10 * (i % 2 == 0))), .020, I.met) for i, a in enumerate(np.linspace(0, TAU, 11)[:-1])]
    if v == 2: [chifre(O(s * .10, P * .05, H * (.28 - .2 * k)), [(s * .13, .04, .02), (s * .11, .02, .10), (s * -.05, -.02, .13)], .026 - .006 * k, I.osso, None) for s in (-1, 1) for k in range(2)]; [chama(O(x, P * .05, H * .36), .18, .034, I.fogo, sem=i) for i, x in enumerate((-.06, 0, .06))]


def turibulo(v):
    base_couro(I.cou); o = P * .18; torno([(.004, -.17), (.030, -.165), (.050, -.135), (.120, -.085), (.142, -.02), (.146, .0), (.130, .012), (.135, .022), (.118, .06), (.070, .115), (.030, .145), (.036, .16), (.012, .175), (.004, .20)], I.met, None, O(0, o, .0), (1, .80), 30)
    for i, a in enumerate(np.linspace(0, TAU, 9)[:-1]): q = lambda r, z: O(math.cos(a) * r, o + math.sin(a) * r * .80, z); crescente(q(.112, .062), .022, preto(), (math.cos(a), math.sin(a), .6), giro=90); bola(q(.144, -.035), .011, I.gema if I.lz else I.osso, seg=9); ponta(q(.140, .010), q(.176, .030), .011, I.met)
    [corrente([O(s * .13, o, .01), O(s * .15, o, H * .28), O(s * .06, o, H * .52), O(0, o, H * .62)], I.met, None, .032, .006) for s in (-1, 1)]; aro(O(0, o, H * .66), .030, .008, I.met, TR); [chama(O(x, o + .03, .07), .19 + .03 * v, .034, I.fogo if I.lz else pano("fumo", (.3, .3, .3)), sem=i) for i, x in enumerate((-.07, .0, .07))]; caveira(O(0, o + .105, -.045), .60 + .1 * v, I.osso, d=TR)


def costelas(v):
    J._saco(W * .74, H * .80, P * .66, I.car, O(0, 0, 0), .22, v); zs = np.linspace(-H * .42, H * .42, 7); tubo([O(0, Y1 - Y0 + .004, z) for z in np.linspace(-H * .54, H * .54, 12)], .012, I.osso, None, 8, .2)
    [tubo([O(0, P * .52, z), O(s * W * .30, P * .62, z + .030), O(s * W * .53, P * .20, z + .008), O(s * W * .44, -P * .34, z - .02), O(s * W * .16, -P * .50, z - .03)], [.015, .015, .014, .011, .007], I.osso, None, 8, .06) for z in zs for s in (-1, 1)]; [bola(O(0, P * .53, z), .022, I.osso, rug=.2, seg=9) for z in zs]
    m = mat("coracao", (.55, .03, .035), (.20, .005, .01), 9, .28, 0, 1., .012, .4, emi=C.luz if I.lz else None, forca=.35 if I.lz else 0, verniz=1.); bola(O(.012, P * .38, H * .06), .072, m, esc=(.92, .72, 1.18), rug=.18); [tubo(bez([O(.0, P * .38, H * .20), O(s * .04, P * .5, H * .34), O(s * .10, P * .3, H * .44)], 9), .014, m, None, 8, .1) for s in (-1, 1)]; [tubo([O(.012, P * .60, H * .06), O(x, P * .62, z)], [.006, .002], I.bri if I.lz else I.car, None, 5) for x, z in ((.06, .08), (-.05, .07), (.05, -.05), (-.045, -.04))]
    v and [pena(O(s * W * .40, .02, H * .20), (s, .3, .8 - .42 * k), .24, I.osso, cima=(0, 1, 0)) for s in (-1, 1) for k in range(2 + v)]


def boca(v):
    J._saco(W, H, P, I.car, O(0, 0, 0), .16, 7 + v); c = F(0, -.05, .0); bola(c, .125, preto(), esc=(1.12, .35, .62)); Q = np.linspace(0, TAU, 21)[:-1]; e = lambda a, k, y: c + V((math.cos(a) * .142 * k, y, math.sin(a) * .080 * k))
    tubo([e(a, 1.0, .012) for a in np.linspace(0, TAU, 32)], .021, mat("gengiva", (.42, .09, .085), (.18, .02, .025), 18, .3, 0, .8, .01, .3, verniz=.9), None, 9, .15); dentes([e(a, .90, .024) for a in Q], [V((-math.cos(a) * .5, .55, -math.sin(a))) for a in Q], .058, I.osso)
    tubo(bez([c + V((0, .0, -.02)), c + V((.02, .09, -.05)), c + V((-.02, .11, -.15)), c + V((.03, .10, -.20))], 14), [.030 - .0017 * i for i in range(14)], mat("lingua", (.50, .08, .10), (.25, .02, .04), 14, .25, 0, .6, .01, .2, verniz=1.), None, 10, .08)
    [olho(F(x, z, .008), r, d=(x * .4, 1, .1), palp=I.car) for x, z, r in ((-.55, .62, .028), (.10, .70, .036), (.62, .55, .024), (-.72, -.55, .022), (.66, -.68, .026))[:3 + v]]; [tubo([F(x, .95, 0), F(x + .1, .80, .02), F(x - .05, .62, .012)], .0045, I.cor, None, 5) for x in (-.8, -.3, .4, .8)]; v == 2 and [tentaculo(F(s * .95, z, -.03), (s, .5, .2), .20, .018, I.car, sem=int(z * 9) + s) for s in (-1, 1) for z in (-.5, .1)]


def livro(v):
    base_couro(I.cou, .8); m = couro("couro_livro", vezes(C.cor, 1.1), (.05, .02, .02), 18); o = P * .16; [caixa(O(0, o + s * P * .33, 0), (W * .98, .022, H * 1.02), m, None, .006) for s in (-1, 1)]; caixa(O(.010, o, 0), (W * .90, P * .60, H * .95), I.pap, None, .004); tubo([O(-W * .49, o, z) for z in np.linspace(-H * .51, H * .51, 9)], P * .36, m, None, 14, .03)
    [torno([(P * .37, -.008), (P * .41, 0), (P * .37, .008)], I.met, None, O(-W * .49, o, z * H), seg=16) for z in (-.36, -.12, .12, .36)]; f = lambda x, z: O(x * W * .5, o + P * .33 + .016, z * H * .5); [chapa([(0, 0), (.07 * s, 0), (0, .07 * q)], .012, I.met, Matrix.Translation(f(-s * .94, -q * .94)), None, .003) for s in (-1, 1) for q in (-1, 1)]
    caveira(f(0, .08) + V((0, .010, 0)), 1.0, I.osso, d=TR); aro(f(0, .08), .118, .008, I.bri if I.lz else I.met, TR); [runa(f(x, z), .058, I.bri, d=TR, sem=i + v, r=.006) for i, (x, z) in enumerate(((-.7, .7), (.7, .7), (-.7, -.62), (.7, -.62), (0, -.80)))]; corrente([f(-1.05, .6), f(0, .50) + V((0, .03, 0)), f(1.05, .62)], I.met, None, .036, .0065); corrente([f(-1.05, -.35), f(0, -.46) + V((0, .03, 0)), f(1.05, -.3)], I.met, None, .036, .0065)
    if v: [ponta(O(-W * .49 - P * .3, o, z * H), O(-W * .49 - P * .75, o + .01, z * H + .02), .013, I.osso) for z in (-.24, 0, .24)]; [olho(f(0, .74), .026, d=TR, palp=m)] if v == 1 else [olho(f(x, .74), .022, d=TR, palp=m) for x in (-.24, 0, .24)]


def relicario(v):
    base_couro(I.cou, .8); o = P * .12; m = I.esc; caixa(O(0, o, -H * .10), (W * .90, P * .80, H * .74), m, None, .008); [chapa([(-W * .54, 0), (W * .54, 0), (0, H * .36)], .030, m, Matrix.Translation(O(0, o + s * P * .36, H * .26)), None, .006) for s in (-1, 1)]; [caixa(O(s * W * .265, o, H * .435), (W * .66, P * .92, .020), I.met, None, .004, Matrix.Rotation(s * math.atan2(H * .36, W * .54), 3, "Y")) for s in (-1, 1)]
    g = [(-.62, -.80), (-.62, .10), (-.40, .52), (0, .82), (.40, .52), (.62, .10), (.62, -.80)]; q = lambda x, z, k=.0: O(x * W * .40, o + P * .41 + k, -H * .08 + z * H * .33); chapa([(x * W * .40, z * H * .33) for x, z in g], .012, preto(), Matrix.Translation(O(0, o + P * .40, -H * .08)), None, 0); tubo([q(*p, .008) for p in g + g[:1]], .011, I.met, None, 7)
    caveira(q(0, -.10, .012), .86, I.osso, d=TR); [chama(q(x, -.72, .012), .12, .020, I.fogo, sem=i) for i, x in enumerate((-.44, .44))]; [torno([(.018, -H * .47), (.022, -H * .45), (.013, -H * .42), (.013, H * .22), (.022, H * .25), (.018, H * .28)], I.met, None, O(s * W * .47, o + P * .38, 0), seg=12) for s in (-1, 1)]; [ponta(O(x, o, z), O(x, o, z + .11), .018, I.met) for x, z in ((0, H * .60), (-W * .5, H * .27), (W * .5, H * .27))]
    aro(O(0, o + P * .40, H * .40), .030, .006, I.bri, TR); bola(O(0, o + P * .40, H * .40), .018, I.gema); v and [caveira(O(s * W * .47, o + P * .42, H * .32), .34, I.osso, d=TR) for s in (-1, 1)]; v == 2 and [pena(O(s * W * .46, 0, H * .1), (s, .2, .9 - .5 * k), .26, I.osso, cima=(0, 1, 0)) for s in (-1, 1) for k in range(3)]


def mao(p, d, k, m, sem=0):
    """mão cortada, dedos abertos na direção d"""
    p = V(p); d = V(d).normalized(); x = d.cross(TR).normalized(); n = x.cross(d); R = random.Random(sem); bola(p, .030 * k, m, esc=(1, .62, 1.1), rug=.12); tubo([p - d * .085 * k, p], [.024 * k, .021 * k], m, None, 9, .1); torno([(.001, 0), (.022 * k, .001), (.024 * k, .008)], I.car, None, p - d * .088 * k, seg=9)
    for i in range(5): a = (-.62, -.30, 0, .30, .95)[i]; L = (.058, .072, .078, .070, .050)[i] * k; e = (d * math.cos(a) + x * math.sin(a)).normalized(); b = p + d * .012 * k + x * math.sin(a) * .030 * k; c = R.uniform(.1, .5); q = b + e * L * .55; tubo([b, q, q + (e + n * c).normalized() * L * .5], [.0095 * k, .0085 * k, .005 * k], m, None, 7, .08)


def maos_(v):
    J._saco(W * .92, H * .92, P * .9, I.cou, O(0, 0, 0), .12, 4); m = mat("pele_morta", (.30, .29, .23), (.16, .11, .12), 14, .6, 0, .7, .008, .3); m2 = I.osso; L = [(-.62, .55, -.4, 1), (.05, .62, .1, 1), (.66, .50, .5, 1), (-.45, -.05, -.5, 1), (.30, .02, .3, 1), (.75, -.20, .8, .6), (-.70, -.62, -.6, .5), (0, -.55, 0, .8), (.55, -.72, .4, -.4)]
    [mao(F(x, z, .024), (dx, .22, dz), 1.05, m if (i + v) % 3 else m2, i) for i, (x, z, dx, dz) in enumerate(L)]; [corrente([O(-W * .5, 0, H * z), F(0, 2 * z - .12, .05), O(W * .5, 0, H * z)], I.met, None, .034, .006) for z in (.20, -.18)]; [mao(O(x, 0, H * .44), (x * 3, .1, 1), 1.15, m, 20 + i) for i, x in enumerate((-.10, 0, .10))]


# ================================================================== Arcanista
def pergaminhos(v):
    base_couro(I.pan); torno([(.02, -H * .52), (.110, -H * .50), (.122, -H * .44), (.118, 0), (.132, H * .24), (.136, H * .27), (.120, H * .27), (.110, H * .1)], I.cou, None, O(0, P * .16, 0), (1.12, .82), 28); [torno([(r, -.012), (r + .008, 0), (r, .012)], I.met, None, O(0, P * .16, H * z), (1.12, .82)) for z, r in ((-.40, .123), (-.08, .121), (.20, .131))]
    for i in range(8 + v): a = i * 2.4; r = .028 + .055 * (i % 3) / 2; x, y = math.cos(a) * r * 1.2, math.sin(a) * r * .8; z = H * (.46 + .06 * ((i * 5) % 7)); m = I.pap if i % 4 else I.pan; q = V((x * .25, y * .2, 0)); tubo([O(x, P * .16 + y, 0), O(x, P * .16 + y, z) + q], .021, m, None, 12, .03); torno([(.022, -.006), (.026, 0), (.022, .006)], I.met if i % 2 else I.cou, None, O(x, P * .16 + y, z * .82) + q * .8, seg=12); bola(O(x, P * .16 + y, z) + q, .012, I.gema if i % 2 and I.lz else I.met, seg=8)
    runa(O(0, P * .16 + .104, -H * .2), .10, I.bri, d=TR, sem=v, r=.008)


def luneta(v):
    base_couro(I.pan); J._saco(W * .9, H * .7, P * .9, I.pan, O(0, .01, -H * .12), .10, 2); grade(lambda u, t: O((u - .5) * W * .96, P * (-.2 + .78 * min(1, t * 2) ** .8), H * .26 - H * .36 * max(0, t - .42) / .58 + .01 * math.sin(math.pi * min(1, t * 2))), 12, 14, I.pan, None, .010, borda=I.met, rb=.007)
    a, b = O(-W * .55, P * .30, -H * .34), O(W * .46, P * .10, H * .70); d = (b - a); G = Matrix((d.orthogonal().normalized(), d.cross(d.orthogonal()).normalized(), d.normalized())).transposed(); L = d.length; torno([(.001, 0), (.034, .0), (.040, .01), (.034, .02), (.034, L * .30), (.041, L * .31), (.041, L * .33), (.040, L * .62), (.049, L * .63), (.049, L * .65), (.048, L * .95), (.056, L * .955), (.058, L), (.050, L), (.046, L * .97)], I.met, None, a, giro=G, seg=24); torno([(.001, 0), (.048, 0)], I.vid, None, a + d * .985, giro=G, seg=20); [torno([(r, L * z - .03), (r + .003, L * z), (r, L * z + .03)], I.cou, None, a, giro=G, seg=24) for z, r in ((.15, .036), (.48, .042), (.80, .050))]
    [estrela(F(x, z, .02), .030, TR, I.bri if I.lz else I.met) for x, z in ((-.6, .15), (.55, -.45), (.05, -.62))]; crescente(F(.52, .02, .025), .046, I.met, TR, giro=90); v and [tubo([O(x, 0, H * .28), O(x * 1.1, .01, H * .60)], .020, I.pap, None, 10) for x in (-.12, -.07)]


def livros(v):
    base_couro(I.pan, .8); R = random.Random(v); z = -H * .52
    for i in range(6): h = .056 + .018 * R.random(); g = Matrix.Rotation(R.uniform(-.16, .16), 3, "Z"); w = W * R.uniform(.80, 1.0); c = O(R.uniform(-.012, .012), P * .10, z + h / 2); m = couro("cb%d" % i, ((.22, .035, .04), (.04, .08, .24), (.05, .17, .08), (.27, .17, .05), (.16, .05, .20), (.10, .10, .11))[(i + v) % 6]); [caixa(c + V((0, 0, s * (h / 2 - .005))), (w, P * .92, .010), m, None, .003, g) for s in (-1, 1)]; caixa(c + g @ V((0, -.006, 0)), (w * .94, P * .86, h - .018), I.pap, None, .002, g); grade(lambda u, t: c + g @ V(((u - .5) * w, P * .46 + math.sin(math.pi * t) * .014, (t - .5) * h)), 3, 8, m, None, .010); [tubo([c + g @ V((x * w, P * .46 + math.sin(math.pi * t) * .020, (t - .5) * h)) for t in np.linspace(.04, .96, 7)], .0055, I.met, None, 6) for x in (-.36, -.24, .24, .36)]; estrela(c + g @ V((0, P * .46 + .024, 0)), .020, TR, I.bri if I.lz else I.met); z += h
    cinta(-.33, I.cou, I.met, .028); cinta(.33, I.cou, I.met, .028); torno([(.001, 0), (.034, 0), (.036, .006), (.030, .012), (.034, .03), (.022, .055), (.012, .06)], I.vid, None, O(.09, P * .1, z)); tubo(bez([O(.09, P * .1, z + .03), O(.06, P * .1, z + .12), O(-.02, P * .1, z + .19)], 8), .003, I.met, None, 5); pena(O(.075, P * .1, z + .05), (-.35, .1, 1), .22, I.pap, cima=(0, 1, 0)); v and [tubo([O(-.13, P * (.1 + .3 * s), z + .024), O(.03, P * (.1 + .3 * s), z + .024)], .022, I.pap, None, 12) for s in (-1, 1)]


def globo(v):
    base_couro(I.pan); o = P * .30; c = O(0, o, H * .02); bola(c, .098, pano_ceu("ceu_b", vezes(C.cor, .7), (.9, .95, 1.), True), seg=26); [aro(c, R_, r, I.met, d) for R_, r, d in ((.150, .010, TR), (.142, .007, (1, .35, .25)), (.134, .007, (-.7, .5, .8)), (.126, .005, (.2, .3, 1)))[:3 + (v > 0)]]; [bola(c + V((math.cos(a) * .150, 0, math.sin(a) * .150)), .013, I.gema if I.lz else I.met, seg=10) for a in np.linspace(.4, TAU + .4, 7)[:-1]]
    torno([(.10, -H * .55), (.11, -H * .54), (.10, -H * .51), (.035, -H * .48), (.022, -H * .42), (.030, -H * .39), (.02, -H * .36)], I.met, None, O(0, o, 0), (1.1, .8)); ponta(c + V((0, 0, .15)), c + V((0, 0, .23)), .014, I.met); [estrela(c + V((x, .105, z)), r, TR, I.bri if I.lz else I.met) for x, z, r in ((-.03, .04, .020), (.045, -.01, .016), (-.02, -.055, .014), (.035, .058, .012))]; v == 2 and [estrela(c + V((s * .19, 0, .12 * q)), .030, TR, I.bri) for s in (-1, 1) for q in (-1, 1)]


def lanterna(v):
    base_couro(I.pan); o = P * .24; S_ = 6; A = [TAU * (i + .5) / S_ for i in range(S_)]; q = lambda a, r, z: O(math.cos(a) * r, o + math.sin(a) * r * .85, z); torno([(.001, -H * .54), (.100, -H * .54), (.128, -H * .50), (.128, -H * .45), (.110, -H * .42), (.001, -H * .42)], I.met, None, O(0, o, 0), (1, .85), 6, giro=Matrix.Rotation(rad(30), 3, "Z"), liso=False); torno([(.112, H * .22), (.140, H * .24), (.136, H * .28), (.060, H * .42), (.040, H * .46), (.046, H * .49), (.001, H * .53)], I.met, None, O(0, o, 0), (1, .85), 6, giro=Matrix.Rotation(rad(30), 3, "Z"), liso=False)
    [tubo([q(a, .118, -H * .44), q(a, .124, H * .24)], .0095, I.met, None, 7) for a in A]; [malha([q(A[i], .110, -H * .42), q(A[(i + 1) % 6], .110, -H * .42), q(A[(i + 1) % 6], .116, H * .22), q(A[i], .116, H * .22)], [(0, 1, 2, 3)], mat("vidro_l", mis(C.luz if I.lz else (1, .6, .2), (1, .8, .5), .4), C.luz if I.lz else (1, .4, .1), 5, .1, .1, .1, .003, .5, emi=C.luz if I.lz else (1, .45, .12), forca=.7, verniz=1.), esp=.004) for i in range(6)]
    [chama(O(x, o + .09, -H * .34), h, .036, I.fogo, sem=i) for i, (x, h) in enumerate(((0, .20), (-.05, .13), (.05, .14)))]; aro(O(0, o, H * .60), .036, .008, I.met, TR); [estrela(q(math.pi / 2, .128, z), .024, TR, I.met) for z in (H * .31, -H * .475)]; v and [raios_sol(O(0, o + .10, H * .33), .018, .05, 10, I.met, I.bri, TR, .005)]


def ampulheta(v):
    base_couro(I.pan); o = P * .24; torno(suave([(.004, -.135), (.075, -.132), (.092, -.09), (.080, -.045), (.022, -.004), (.022, .004), (.080, .045), (.092, .09), (.075, .132), (.004, .135)]), mat("vidro_a", (.55, .68, .75), (.35, .48, .55), 4, .05, .1, .1, .002, .5, emi=C.luz if I.lz else None, forca=.12 if I.lz else 0, verniz=1.), None, O(0, o, 0), (1, .82), 26); ar = I.bri if I.lz else mat("areia", (.75, .52, .20), (.5, .3, .1), 60, .9); torno(suave([(.004, -.128), (.080, -.126), (.094, -.09), (.080, -.065), (.02, -.035), (.002, -.025)]), ar, None, O(0, o + .003, 0), (1.02, .86), 24); torno([(.002, .012), (.040, .03), (.086, .062), (.070, .070), (.002, .056)], ar, None, O(0, o + .003, 0), (1.02, .86), 24)
    for s in (-1, 1): torno([(.001, 0), (.128, 0), (.136, .010), (.128, .022), (.105, .030), (.001, .030)] if s > 0 else [(.001, -.030), (.105, -.030), (.128, -.022), (.136, -.010), (.128, 0), (.001, 0)], I.met, None, O(0, o, s * .138), (1, .82), 28)
    for a in (rad(35), rad(90), rad(145), rad(270)): torno([(.010, -.138), (.015, -.12), (.009, -.09), (.009, -.02), (.016, 0), (.009, .02), (.009, .09), (.015, .12), (.010, .138)], I.met if a != rad(90) else I.mad, None, O(math.cos(a) * .115, o + math.sin(a) * .094 * (1 if a != rad(90) else -1), 0), seg=10)
    roda(O(-.075, o + .10, .155), .046, I.met, TR); roda(O(.0, o + .108, .165), .034, I.met, TR); roda(O(.07, o + .10, -.155), .048, I.met, TR); ponta(O(0, o, .168), O(0, o, .235), .024, I.met); v and [aro(O(0, o + .02, 0), .185 - .02 * k, .006, I.bri, (0, 1, .3 * (k * 2 - 1))) for k in range(v)]


def frasco(v):
    base_couro(I.pan); o = P * .26; c = O(0, o, -H * .10); vi = mat("vidro_f", mis(C.luz if I.lz else (.4, .6, 1), (1, 1, 1), .25), vezes(C.luz if I.lz else (.2, .4, .9), .35), 3.5, .06, .1, .6, .004, .9, emi=C.luz if I.lz else None, forca=.45 if I.lz else 0, verniz=1.); torno(suave([(.004, -.125), (.060, -.122), (.112, -.080), (.128, -.015), (.112, .055), (.060, .105), (.036, .130), (.036, .165), (.048, .172), (.048, .182), (.034, .184)]), vi, None, c, (1, .84), 30); torno([(.034, .16), (.036, .20), (.030, .225), (.001, .228)], I.mad, None, c, seg=14); torno([(.037, .140), (.046, .146), (.037, .152)], I.met, None, c)
    [raio(c + V((x, .085 + .02 * (abs(x) < .04), .06)), c + V((x * .6 + .015, .100, -.085)), .0065, I.bri, i) for i, x in enumerate((-.06, .0, .055))]; [bola(c + V((x, .055, z)), r, mat("nuv", (.8, .85, .92), (.45, .5, .62), 8, .9, 0, .4, .006, .2), esc=(1.3, .7, .75), rug=.25, seg=12) for x, z, r in ((-.05, .055, .036), (.01, .070, .042), (.06, .052, .034))]; [tubo([c + V((math.cos(a) * .132, math.sin(a) * .112, 0)) for a in np.linspace(0, TAU, 30)], .009, I.met, None, 7)]
    [tubo([c + V((math.cos(a) * r, math.sin(a) * r * .84, z)) for r, z in ((.05, -.128), (.118, -.080), (.134, -.01), (.118, .058), (.04, .135))], .008, I.met, None, 7) for a in (rad(45), rad(135), rad(225), rad(315))]; v and [fita(c + V((s * .04, .02, .15)), (s, .5, .1), .26, .035, I.pan, s) for s in (-1, 1)]; [tubo([O(s * W * .42, P * .1, -H * .42), O(s * W * .42, P * .1, H * .20)], .024, vi if v else I.pap, None, 12, .02) for s in (-1, 1)]; [bola(O(s * W * .42, P * .1, H * .22), .017, I.mad, seg=9) for s in (-1, 1)]


def espelho(v):
    base_couro(I.pan); o = P * .42; f = lambda a, k=1.: O(math.cos(a) * .128 * k, o, math.sin(a) * H * .50 * k); tubo([f(a) for a in np.linspace(0, TAU, 48)], .020, I.met, None, 10, .05); tubo([f(a, .90) + V((0, .010, 0)) for a in np.linspace(0, TAU, 48)], .007, I.bri if I.lz else I.met, None, 6); vi = mat("prata", (.62, .74, .82), vezes(C.cor, 1.5), 2.2, .10, .6, .2, .002, .6, emi=C.luz if I.lz else None, forca=.12 if I.lz else 0, verniz=1.); R = random.Random(3 + v); m0 = V((.018, 0, .03)); N_ = 11
    L1 = [m0 + K + V((0, o, 0)) + V((math.cos(a) * .060 * k, 0, math.sin(a) * H * .22 * k)) for a, k in [(TAU * (i + R.uniform(-.3, .3)) / 6, R.uniform(.6, 1.25)) for i in range(6)]]; A_ = [TAU * (i + R.uniform(-.25, .25)) / N_ for i in range(N_)]; L2 = [f(a, .88) for a in A_]
    def caco(ps):
        g = sum(ps, V()) / len(ps); q = V((0, R.uniform(-.008, .014), 0)); h_ = R.uniform(-.10, .10); malha([p.lerp(g, .035) + q + V((0, (p.x - g.x) * h_, 0)) for p in ps], [tuple(range(len(ps)))], vi, False, esp=.008, bev=.002)
    mm = m0 + K + V((0, o, 0)); [caco([mm, L1[i], L1[(i + 1) % 6]]) for i in range(6)]
    for i in range(N_):
        j = int((i + .5) / N_ * 6) % 6; k = int((i + 1.5) / N_ * 6) % 6; caco([L2[i], L2[(i + 1) % N_]] + ([L1[k]] if k == j else [L1[k], L1[j]]))
    [folha(f(a, 1.06), (math.cos(a) * .7, .1, math.sin(a)), .070, I.met, cima=(0, 1, 0)) for a in np.linspace(0, TAU, 17)[:-1]]; bola(f(math.pi / 2, 1.12), .026, I.gema if I.lz else I.met, seg=14); [cristal(f(a, 1.05), .10 + .03 * v, .017, vi, d=(math.cos(a), .3, math.sin(a))) for a in (rad(25), rad(50), rad(130), rad(155))[: 2 + 2 * (v > 0)]]; manta(-H * .60, I.pan, .040)


def alambique(v):
    base_couro(I.pan); caixa(O(0, P * .1, -H * .46), (W * 1.02, P * 1.05, .036), I.mad, None, .008); [caixa(O(s * W * .48, P * .1, -H * .06), (.024, P * .9, H * .80), I.mad, None, .006) for s in (-1, 1)]; caixa(O(0, P * .1, H * .33), (W * 1.02, P * .95, .024), I.mad, None, .006); vi = lambda k, cr: mat("vq%d" % k, mis(cr, (1, 1, 1), .25), vezes(cr, .4), 5, .06, .1, .2, .003, .6, emi=cr, forca=.35, verniz=1.); CR = [C.luz if I.lz else (.3, .5, .9), (.75, .18, .55), (.25, .75, .45)]
    e = lambda x, z, k, cr, esc=1.: (torno(suave([(.004, -.060 * esc), (.045 * esc, -.055 * esc), (.060 * esc, -.015 * esc), (.045 * esc, .030 * esc), (.018 * esc, .055 * esc), (.018 * esc, .090 * esc), (.024 * esc, .094 * esc)], 4), vi(k, cr), None, O(x, P * .32, z)), torno([(.018 * esc, .086 * esc), (.020 * esc, .11 * esc), (.001, .112 * esc)], I.mad, None, O(x, P * .32, z), seg=12)); e(-.080, -H * .24, 0, CR[0], 1.15); e(.082, -H * .27, 1, CR[1], .95); e(.0, H * .10, 2, CR[2], .92)
    tubo(bez([O(-.080, P * .32, -H * .0), O(-.10, P * .4, H * .20), O(0, P * .4, H * .30), O(.02, P * .36, H * .20)], 14), .0085, I.met, None, 8); tubo([O(.095 + .024 * math.cos(t), P * .34 + .024 * math.sin(t), -H * .08 + t * .0062) for t in np.linspace(0, 20, 70)], .0055, I.met, None, 6); [torno([(.017, 0), (.017, .06), (.020, .062)], vi(i % 3, CR[i % 3]), None, O(x, P * .1, H * .36), seg=10) for i, x in enumerate((-.12, -.075, -.03, .03, .075, .12))]; chama(O(-.080, P * .32, -H * .43), .06, .018, I.fogo, sem=1); v and [aro(O(0, P * .1, H * (.50 + .1 * k)), .05 + .02 * k, .005, I.bri, (0, .4, 1)) for k in range(v)]


def cubo(v):
    base_couro(I.pan); o = P * .30; G = Matrix.Rotation(rad(45), 3, "Z") @ Matrix.Rotation(rad(35), 3, "X"); c = O(0, o, 0); G = Matrix.Rotation(rad(12), 3, "Y"); L = .205; caixa(c, (L, P * .8, L), I.ped if v != 1 else I.esc, None, .012, G); [tubo([c + G @ V((a * L * .5, P * .41, b * L * .5)) for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1), (-1, -1))], .011, I.met, None, 7)]; aro(c + V((0, P * .42, 0)), .078, .007, I.bri if I.lz else I.met, TR); runa(c + V((0, P * .43, 0)), .095, I.bri, d=TR, sem=v + 2, r=.009)
    [runa(c + G @ V((a * L * .36, P * .42, b * L * .36)), .036, I.bri, d=TR, sem=i, r=.0045) for i, (a, b) in enumerate(((-1, -1), (1, -1), (1, 1), (-1, 1)))]; [(bola(c + V((math.cos(a) * .172, .0, math.sin(a) * .20)), .030, I.ped, esc=(1, .6, 1.3), rug=.12, seg=10), runa(c + V((math.cos(a) * .172, .024, math.sin(a) * .20)), .034, I.bri, d=TR, sem=i + 9, r=.0045)) for i, a in enumerate(np.linspace(.5, TAU + .5, 6 + v)[:-1])]; [tubo([O(s * W * .5, -P * .2, H * q), c + V((s * L * .5, 0, q * L))], .008, I.cou, None, 6) for s in (-1, 1) for q in (-.4, .4)]


def orbe(v):
    base_couro(I.pan); o = P * .30; c = O(0, o, .01); m = mat("sol_b", mis(C.luz if I.lz else (1, .6, .2), (1, .9, .6), .3), vezes(C.luz if I.lz else (1, .3, .05), .5), 7, .5, 0, .8, .008, .5, emi=C.luz if I.lz else (1, .4, .1), forca=1.0); bola(c, .092, m, rug=.03, seg=26); raios_sol(c, .100, .175 + .012 * v, 18, I.met, I.bri if I.lz else I.met, TR, .011); aro(c, .104, .011, I.met, TR); [tubo(bez([c + V((math.cos(a) * .10, .02, math.sin(a) * .10)), c + V((math.cos(a + .3) * .06, .105, math.sin(a + .3) * .06)), c + V((math.cos(a + .9) * .02, .098, math.sin(a + .9) * .02))], 10), [.012 - .001 * i for i in range(10)], I.met, None, 7) for a in np.linspace(0, TAU, 6)[:-1]]
    [chama(c + V((x, 0, .10)), .13, .028, I.fogo, sem=i) for i, x in enumerate((-.05, 0, .05))]; v and [estrela(c + V((math.cos(a) * .20, 0, math.sin(a) * .20)), .024, TR, I.bri) for a in np.linspace(.3, TAU + .3, 5 + v)[:-1]]


# ================================================================== Druida
def _casca(): return mat("casca_b", (.15, .085, .042), (.035, .018, .010), 7, .85, 0, 1., .03, .5, estica=(5, 5, .9))
def _musgo(): return mat("musgo_b", (.11, .20, .035), (.03, .065, .012), 26, .95, 0, 1., .02, .2, pelo=.6)
def tufos(L, r=.035): m = _musgo(); [bola(p, r * k, m, esc=(1.5, .8, .6), rug=.5, seg=10) for p, k in L]


def raizes(v):
    cs = _casca(); base_couro(I.cou); o = P * .12; R = random.Random(v + 2)
    for i in range(20): a = TAU * i / 20; f = R.uniform(.7, 1.3); tubo([O(math.cos(a + .5 * f * math.sin(t * 3)) * W * (.30 + .17 * math.sin(.5 + t * 2.2)), o + math.sin(a + .5 * f * math.sin(t * 3)) * P * (.42 + .22 * math.sin(.5 + t * 2.2)), H * (t - .52)) for t in np.linspace(0, .92, 14)], [.017 * f * (1 - .4 * abs(t - .4)) for t in np.linspace(0, 1, 14)], cs if i % 3 else I.mad, None, 7, .15)
    torno([(.02, -.17), (.09, -.15), (.115, 0), (.12, .11)], I.mad2, None, O(0, o, 0), (1, .75)); tubo([O(math.cos(a) * W * .46, o + math.sin(a) * P * .62, H * .36 + .008 * math.sin(a * 7)) for a in np.linspace(0, TAU, 36)], .017, cs, None, 8, .2); T_ = lambda: O(R.uniform(-.38, .38) * W, o + R.uniform(-.4, .45) * P, H * .36); [folha(T_(), (R.uniform(-1, 1), R.uniform(-.4, 1), R.uniform(.4, 1.4)), R.uniform(.10, .16), I.fol) for _ in range(22)]
    [bola(T_() + V((0, .02, .035)), .024, mat("baga", (.55, .06, .05), (.3, .02, .03), 6, .25, 0, .2, .003, .1, verniz=1.), seg=12) for _ in range(6)] if v != 1 else [flor(T_() + V((0, .02, .05)), (R.uniform(-.5, .5), .7, 1), .055, J._petala(), I.gema, n=6) for _ in range(5)]; tufos([(O(-.11, P * .5, -H * .3), 1), (O(.08, P * .62, -.02), .9)]); v and [cogumelo(O(x, P * .60, z), (x * 2, 1, .5), .075, mat("chapeu", (.60, .10, .05), (.35, .04, .02), 12, .4)) for x, z in ((-.07, -.03), (-.03, -.07), (.10, -.10))]


def cabaca(v):
    base_couro(I.cou); o = P * .20; m = mat("cabaca", (.42, .23, .07), (.20, .09, .025), 5, .45, 0, .8, .008, .4, verniz=.4); torno(suave([(.004, -H * .52), (.070, -H * .50), (.128, -H * .32), (.134, -H * .14), (.100, H * .06), (.062, H * .16), (.070, H * .24), (.078, H * .32), (.055, H * .42), (.026, H * .46), (.022, H * .52)], 4), m, None, O(0, o, 0), (1, .82), 32, onda=lambda a, i: 1 + .025 * math.sin(a * 8)); torno([(.024, H * .50), (.026, H * .57), (.001, H * .58)], I.mad, None, O(0, o, 0), seg=12)
    [tubo([O(math.cos(a) * r, o + math.sin(a) * r * .82, H * z + .004 * math.sin(a * 9)) for a in np.linspace(0, TAU, 36)], .008, I.cor, None, 6) for r, z in ((.066, .155), (.068, .185), (.066, .215))]; q = lambda x, z, r: O(x, o + math.sqrt(max(0, r * r - x * x)) * .82 + .006, z); [tubo([q(.085 * math.cos(t) * k, -H * .22 + .06 * math.sin(t) * k, .134) for t in np.linspace(0, TAU, 24)], .005, I.bri if I.lz else preto(), None, 5) for k in (.4, .7, 1)]; [ponta(q(math.cos(a) * .10, -H * .22 + math.sin(a) * .075, .134), q(math.cos(a) * .118, -H * .22 + math.sin(a) * .105, .134), .008, I.osso) for a in np.linspace(0, TAU, 11)[:-1]]
    [folha(O(s * .02, o, H * .50), (s, .5, .5), .15, I.fol) for s in (-1, 1)]; [pena(O(s * .055, o + .05, H * .17), (s * .5, .5, -1), .20, pano("pl_c", (.50, .28, .10), (.10, .05, .03)), cima=(0, 1, 0)) for s in (-1, 1)]; v and [(tubo([O(s * W * .30, P * .1, H * .12), O(s * W * .44, P * .2, H * .02)], .005, I.cor, None, 5), torno([(.004, -.075), (.036, -.07), (.044, -.03), (.022, .02), (.024, .04), (.010, .06)], m, None, O(s * W * .45, P * .22, -.03), seg=16)) for s in (-1, 1)]; v == 2 and galhada(O(0, 0, H * .30), .24, I.osso, .015, 1.1, 3)


def ninho(v):
    base_couro(I.cou); o = P * .20; R = random.Random(v + 4); c = O(0, o, -.02); [tubo([c + V((math.cos(a0 + t) * (.115 + .035 * z) * q, math.sin(a0 + t) * .098 * q, (z - .5) * .20 + .02 * math.sin(t * 3 + a0))) for t in np.linspace(0, R.uniform(1.2, 2.6), 9)], R.uniform(.0045, .0085), I.mad if R.random() < .6 else I.cor, None, 5, .1) for _ in range(120) for a0, z, q in [(R.random() * TAU, R.random(), R.uniform(.93, 1.12))]]; torno([(.02, -.11), (.085, -.10), (.112, 0), (.125, .07), (.08, .03), (.01, .0)], I.mad2, None, c, (1, .85))
    ov = mat("ovo", mis(C.luz if I.lz else (.6, .75, .7), (.85, .85, .75), .6), vezes(C.det, .8), 22, .4, 0, .4, .003, .3, emi=C.luz if I.lz else None, forca=.22 if I.lz else 0, verniz=.4); [bola(c + V((x, y, .10 + z)), .046, ov, esc=(.82, .82, 1.15), giro=(g, g * .7, 0), seg=18) for x, y, z, g in ((-.052, .02, .0, .3), (.050, .03, .0, -.35), (0, -.03, .022, .1))]; [pena(c + V((x, .06, .03)), (x * 6, .8, .5), .15, pano("pl_n", (.12, .22, .30) if v else (.45, .26, .11), (.04, .06, .10)), cima=(0, 1, 0)) for x in (-.10, .0, .10)]
    [tubo(bez([O(s * .12, 0, -H * .5), O(s * .17, .02, 0), O(s * .13, .02, H * .5), O(s * .19, .03, H * .68)], 14), [.017 * (1 - i / 15) + .002 for i in range(14)], _casca(), None, 7, .2) for s in (-1, 1)]; [folha(O(s * (.13 + .02 * k), .02, H * (.2 + .13 * k)), (s, .3, .6), .11, I.fol) for s in (-1, 1) for k in range(4)]; v and vira(c + V((.0, .03, .21)), lambda: J.corvo(c + V((.0, .03, .21)), .9 + .1 * v))


def tronco(v):
    cs = _casca(); base_couro(I.cou); o = P * .16; G = Matrix.Rotation(rad(6), 3, "Y"); torno([(.02, -.215), (.115, -.21), (.126, -.17), (.118, -.05), (.114, .08), (.126, .19), (.112, .195), (.098, .15), (.02, .13)], cs, None, O(0, o, 0), (1.06, .84), 34, giro=G, onda=lambda a, i: 1 + .055 * math.sin(a * 7 + i * .4) + .03 * math.sin(a * 13)); an = mat("aneis_t", (.50, .33, .15), (.28, .15, .06), 30, .8); torno([(.001, -.212), (.112, -.212)], an, None, O(0, o, 0), (1.06, .84), giro=G); R = random.Random(v)
    ch = mat("chap_b", mis(C.luz, (.9, .5, .3), .4) if I.lz and v else (.62, .13, .05), (.35, .05, .02), 12, .35, 0, .3, .004, .1, emi=C.luz if I.lz and v else None, forca=.5 if v else 0, verniz=.4); [cogumelo(O(x, P * y, z), (x * 3, 1.0, .35), h, ch) for x, y, z, h in ((-.075, .60, .055, .100), (-.035, .66, .010, .080), (-.095, .52, -.01, .070), (.070, .62, -.075, .095), (.100, .50, -.035, .070), (.035, .68, -.115, .065), (-.05, .64, -.13, .06))]; [cogumelo(O(x, o + y, .165), (x * 2, .3, 1), h, ch) for x, y, h in ((-.05, .02, .13), (.03, .05, .10), (.07, -.02, .15))]
    tufos([(O(.05, P * .62, .10), 1.2), (O(-.02, P * .66, .13), 1), (O(.11, P * .40, .13), 1), (O(-.10, P * .45, -.12), 1)]); [folha(O(x, o, .17), (x * 6, .5, .9), .13, I.fol) for x in (-.1, 0, .1)]; tubo([O(.125, o, .06), O(.185, o + .01, .12), O(.20, o + .02, .21)], [.026, .018, .006], cs, None, 8, .2); [tubo([O(math.cos(a) * .13 * 1.06, o + math.sin(a) * .108, z + .05 * math.sin(a)) for a in np.linspace(0, TAU, 28)], .009, I.cor if z < 0 else I.fol, None, 6) for z in (-.15, .06)]; v == 2 and galhada(O(0, .01, H * .42), .25, I.osso, .015, 1., 3)


def casco(v):
    base_couro(I.cou); o = P * .08; cr = vezes(C.det, .45); m = mat("casco_b", mis(cr, (.12, .20, .11), .5), mis(vezes(C.cor, .5), (.03, .06, .03), .5), 10, .35, 0, .8, .014, .5, verniz=.5); f = lambda x, z: P * .72 * math.sqrt(max(0, 1 - (x * x + z * z) * .92)); S = lambda x, z, k=0.: O(x * .165, o + f(x, z) + k, z * H * .54)
    grade(lambda u, t: S(math.cos(u * TAU) * t, math.sin(u * TAU) * t), 40, 14, m, None, .016, borda=m, rb=.018); esc = mat("escudo_c", mis(cr, (.25, .30, .14), .4), vezes(cr, .35), 16, .38, 0, .9, .012, .5, verniz=.6)
    for cx, cz, r in [(0, 0, .30), (0, .56, .26), (0, -.56, .26)] + [(s * .50, z, .24) for s in (-1, 1) for z in (.30, -.30)]: h = [(cx + math.cos(a) * r, cz + math.sin(a) * r) for a in np.linspace(0, TAU, 7)[:-1]]; malha([S(cx, cz, .034)] + [S(*q, .018) for q in h] + [S(*q, .0) for q in h], [(0, 1 + i, 1 + (i + 1) % 6) for i in range(6)] + [(1 + i, 7 + i, 7 + (i + 1) % 6, 1 + (i + 1) % 6) for i in range(6)], esc, False, bev=.003); I.lz and tubo([S(*q, .014) for q in h + h[:1]], .0045, I.bri, None, 5)
    tufos([(S(-.6, .62, .0), 1), (S(.7, -.55, .0), .9), (S(.35, .85, .0), .9)]); [ponta(S(math.cos(a) * .97, math.sin(a) * .97), S(math.cos(a) * 1.18, math.sin(a) * 1.14) + V((0, .01, 0)), .017, I.osso) for a in np.linspace(0, TAU, 13)[:-1]] if v else None; v == 2 and [cristal(S(x, z, .01), .13, .022, I.vid, d=(x, 1, z + .4)) for x, z in ((0, .28), (-.28, .02), (.28, .02), (0, -.28))]


def colmeia(v):
    base_couro(I.cou); J.fav(O(0, P * .16, 0), .125, .30); cs = _casca(); tubo(bez([O(-.17, P * .1, H * .30), O(-.05, P * .2, H * .56), O(.08, P * .1, H * .50), O(.19, P * .1, H * .64)], 14), [.022 - .001 * i for i in range(14)], cs, None, 8, .2); [folha(O(x, P * .15, H * .50), (x * 4, .6, .5), .12, I.fol) for x in (-.13, -.05, .06, .14)]; bola(O(0, P * .16 + .115, -.06), .030, preto(), esc=(1, .5, 1)); mel = mat("mel", (.95, .50, .04), (.80, .28, .01), 5, .08, 0, .2, .003, .2, emi=(1, .5, .05), forca=.35, verniz=1.)
    [(tubo([O(x, y, z), O(x, y + .004, z - L)], [.013, .008], mel, None, 8), bola(O(x, y + .004, z - L), .013, mel, seg=10)) for x, y, z, L in ((-.055, P * .16 + .108, .055, .11), (.030, P * .16 + .120, .02, .07), (.080, P * .16 + .092, .045, .13))]; [abelha(O(x, y, z), .036, a) for x, y, z, a in ((-.13, P * .85, .07, 1), (.12, P * .95, -.02, 3), (.02, P * 1.05, .13, 5), (-.07, P * 1.0, -.12, 2), (.15, P * .8, .12, 4))[:3 + v]]; v and [flor(O(x, P * .3, H * .47), (x * 3, 1, .6), .06, J._petala(), I.gema, n=6) for x in (-.09, .10)]


def caracol(v):
    base_couro(I.cou); o = P * .24; m = mat("concha_b", mis(C.det, (.75, .60, .42), .5), mis(C.cor, (.30, .16, .08), .5), 4, .28, 0, .7, .006, .5, estica=(1, 1, 3), verniz=.7); n = 90; A = [t * 2.7 * TAU for t in np.linspace(0, 1, n)]; rr = lambda i: .022 + .128 * (i / (n - 1)) ** 1.15; Q = [O(math.cos(A[i]) * rr(i) - .005, o + .062 * (1 - i / (n - 1)) ** 1.0, math.sin(A[i]) * rr(i) + .005) for i in range(n)]
    tubo(Q, [.012 + .060 * (i / (n - 1)) ** 1.05 for i in range(n)], m, None, 16, .02); [tubo([Q[i] + (Q[i] - O(-.005, o, .005)).normalized() * (.012 + .060 * (i / (n - 1))) * math.cos(b) + V((0, 1, 0)) * (.012 + .060 * (i / (n - 1))) * math.sin(b) for b in np.linspace(-.4, 2.2, 8)], .004, I.met if not I.lz else I.bri, None, 5) for i in range(26, n, 6)]; [ponta(Q[i], Q[i] + (Q[i] - O(-.005, o, .005)).normalized() * .13, .014, I.osso) for i in range(58, n, 7)] if v else None
    tufos([(O(-.12, P * .5, -.12), 1), (O(.12, P * .45, .13), .9)]); [fita(O(x, P * .5, -H * .34), (x, 1, 0), .20, .030, I.fol, x * 9) for x in (-.09, -.02, .06)]; v == 2 and [cristal(O(x, 0, H * .36), .16, .022, I.vid, d=(x * 4, .2, 1)) for x in (-.09, 0, .09)]


def chifres(v):
    base_couro(I.cou); J._saco(W * .94, H * .84, P * .95, I.pel, O(0, 0, -H * .05), .12, 5); R = random.Random(1); [tufo(F(R.choice((-1, 1)) * R.uniform(.55, .98), .1 + .4 * R.random(), .0), (R.uniform(-.4, .4), .6, -1), .085, I.pel, n=7, abre=.6, sem=i) for i in range(16)]; vira(F(0, .10, .055), lambda: J.cervo(F(0, .10, .055), .95)) if v != 1 else J.lobo(F(0, .10, .055), 1.05, d=TR)
    galhada(O(0, P * .2, H * .40), .27 + .02 * v, I.osso, .018, 1.05, 3, I.fol if v else None, J._petala() if v == 2 else None); tufos([(O(s * .05, P * .2, H * .42), 1.1) for s in (-1, 1)]); [tubo([F(-.95, -.55, 0), F(0, -.72, .02), F(.95, -.55, 0)], .010, I.cor, None, 6)]; [ponta(F(x, -.66, .02), F(x * 1.05, -1.0, .04), .013, I.osso, arco=(0, .02, 0)) for x in np.linspace(-.7, .7, 6)]


def planta(v):
    base_couro(I.cou); o = P * .20; vd = mat("planta", mis(I.fol and (.10, .26, .05), C.det, .15), (.04, .10, .02), 9, .4, 0, .7, .008, .3, verniz=.5); c = O(0, o, .035); bola(c, .120, vd, esc=(1.05, .86, .95), rug=.08); gg = mat("goela", (.62, .08, .14), (.35, .02, .06), 12, .3, 0, .6, .008, .2, emi=C.luz if I.lz else None, forca=.15 if I.lz else 0, verniz=1.); b = lambda a, k, y: c + V((math.cos(a) * .118 * k, .072 + y, math.sin(a) * .078 * k)); bola(c + V((0, .075, 0)), .10, gg, esc=(1.0, .36, .62)); tubo([b(a, 1., .012) for a in np.linspace(0, TAU, 32)], .017, vd, None, 9, .1); Q = np.linspace(0, TAU, 23)[:-1]; dentes([b(a, .95, .022) for a in Q], [V((-math.cos(a) * .4, .7, -math.sin(a) * .9)) for a in Q], .055, I.osso)
    [bola(c + V((math.cos(a) * .10, .03, math.sin(a) * .088)), .013, I.bri if I.lz else I.gema, seg=8) for a in np.linspace(.6, 2.5, 6)]; [folha(O(0, P * .1, -H * .20), (math.cos(a), .45, math.sin(a) * .5 - .25), .21, I.fol, cima=(0, 1, 0), larg=.55) for a in np.linspace(math.pi, TAU, 7)]; [tentaculo(O(s * .06, P * .3, -H * .20), (s, .4, -.6 + .7 * k), .20, .013, vd, sem=k + s) for s in (-1, 1) for k in range(1 + v)]; [folha(c + V((x, -.02, .10)), (x * 5, .1, 1), .16, I.fol) for x in (-.06, 0, .06)]; v == 2 and [flor(O(s * .13, P * .4, -H * .36), (s, 1, .2), .065, J._petala(), I.gema, n=7) for s in (-1, 1)]


def pedra_(v):
    base_couro(I.cou); L = [(0, .20, .0, .118), (-.085, .15, .105, .070), (.085, .15, .10, .072), (-.09, .12, -.12, .072), (.09, .12, -.11, .070), (0, .12, .165, .060)]; [pedra(O(x, P * y, z), r, I.ped, i + v * 7, (1, .85, 1.1)) for i, (x, y, z, r) in enumerate(L)]; e = lambda t, k: O(math.cos(t) * .012 * t * k, P * .20 + .105, math.sin(t) * .012 * t * k); tubo([e(t, .8) for t in np.linspace(.6, 7.4, 40)], .008, I.bri if I.lz else I.met, None, 6); [runa(O(x, P * .15 + r * .95, z), .056, I.bri, d=TR, sem=i, r=.006) for i, (x, y, z, r) in enumerate(L[1:5])]
    [tubo([O(math.cos(a) * .165, P * .1 + math.sin(a) * .11, z + .03 * math.sin(a * 2)) for a in np.linspace(0, TAU, 30)], .009, I.fol if i else I.cor, None, 6, .1) for i, z in enumerate((-.06, .06))]; tufos([(O(-.05, P * .5, .15), 1.3), (O(.10, P * .55, .04), 1), (O(-.11, P * .5, -.05), 1), (O(.02, P * .62, -.13), 1.1)]); [folha(O(x, P * .1, .20), (x * 6, .4, 1), .13, I.fol) for x in (-.06, .0, .07)]; v and [cristal(O(x, P * .1, .16), .16, .024, I.vid, d=(x * 5, .2, 1)) for x in (-.10, .10)]; v == 2 and [cogumelo(O(s * .12, P * .5, -.02), (s, .8, .5), .08, J._petala()) for s in (-1, 1)]


def ovo(v):
    base_couro(I.cou); o = P * .20; c = O(0, o, .01); es = mat("ovo_d", mis(C.det, (.35, .42, .20), .3), vezes(C.cor, .8), 12, .32, .1, .8, .01, .5, emi=C.luz if I.lz else None, forca=.06 if I.lz else 0, verniz=.6); torno([(.004, -.18), (.065, -.165), (.110, -.10), (.124, -.02), (.110, .07), (.072, .145), (.030, .185), (.004, .192)], es, None, c, (1, .84), 34)
    for i in range(9):
        z = -.13 + .036 * i; r = .124 * math.sqrt(max(.02, 1 - ((z + .02) / (.17 if z < -.02 else .215)) ** 2)); [folha(c + V((math.cos(a) * r * .96, math.sin(a) * r * .84 * .96, z)), (math.cos(a) * .35, math.sin(a) * .35, 1), .052, es, cima=(math.cos(a), math.sin(a), .1), larg=.85) for a in np.linspace(0, math.pi, 9 - i // 2) + (.17 if i % 2 else 0)]
    R = random.Random(v); I.lz and [tubo([c + V((.03 * i - .03 + R.uniform(-.018, .018), .112 - abs(.03 * i - .03) * .2, .10 - .045 * k)) for k in range(5)], .006, I.bri, None, 5) for i in range(3)]; cs = _casca(); [tubo(bez([O(s * .02, P * .4, -H * .56), O(s * .13, P * .7, -H * .30), O(s * .15, P * .4, .02), O(s * .07, P * .75, .07)], 14), [.020 - .0012 * i for i in range(14)], cs, None, 8, .2) for s in (-1, 1)]; [folha(O(s * .13, P * .55, -.02 + .05 * k), (s, .5, .5), .10, I.fol) for s in (-1, 1) for k in range(2)]; tufos([(O(-.06, P * .6, -.17), 1.2), (O(.07, P * .6, -.16), 1.2)]); v and vira(c + V((0, .06, .19)), lambda: J.dragao(c + V((0, .06, .19)), .55 + .1 * v))


# ================================================================== penduricalhos e enfeites da faixa
def _enfeites(nivel, cl, v):
    k = 1 if nivel >= 50 else 0
    if k:                                                     # 50 em diante: três coisas penduradas que balançam
        for i, x in enumerate((-.80, .02, .80) if nivel >= 100 else (-.80, .80)):
            p = O(x * W * .42, P * .34, -H * .36); L = (.115, .095, .125)[i]
            def f():
                q = p - Z_ * L; corrente([p, p - Z_ * L * .5, p - Z_ * L], I.met, None, .020, .0036) if cl == "necromancer" else cordao(p, L, I.met if cl != "druida" else I.cor, .0036)
                if cl == "necromancer": (caveira(q - Z_ * .022, .30, I.osso, d=TR) if i != 1 else tubo([q, q - Z_ * .06], .008, I.osso, None, 7, .2))
                elif cl == "arcanista": (estrela(q - Z_ * .022, .028, TR, I.bri if I.lz else I.met) if i != 1 else torno([(.001, -.040), (.012, -.036), (.017, -.02), (.008, .0)], I.vid, None, q, seg=12))
                else: (pena(q + Z_ * .006, (.1 * (i - 1), .1, -1), .115, pano("pl_p", (.46, .27, .11), (.09, .05, .03)), cima=(0, 1, 0)) if i != 1 else ponta(q + Z_ * .004, q - Z_ * .055, .011, I.osso))
            pende(p, f)
    if nivel >= 400:                                          # 400 em diante: asas curtas do tema por trás
        for s in (-1, 1):
            for j in range(3): d = (s, -.12, .95 - .48 * j); q = O(s * W * .42, -P * .25, H * (.22 - .12 * j)); pena(q, d, .27 - .03 * j, {"necromancer": I.osso, "arcanista": I.met, "druida": I.fol}[cl], cima=(0, 1, 0)) if cl != "druida" else folha(q, d, .25 - .03 * j, I.fol, cima=(0, 1, 0), larg=.5)


def mochila(nivel):
    """faz a bolsa e devolve (malha, [(malha que balança, pivô)])"""
    cl = C.classe; J._mats(); velho = I.cou, I.pan; I.cou, I.pan = J._fosco(I.cou), J._fosco(I.pan); PENDE.clear(); nome, v = modelo(nivel, cl); C.icone or J._alcas(I.cou, I.met)
    {"maos": maos_, "pedra": pedra_}.get(nome, globals()[nome] if nome in globals() else None)(v); _enfeites(nivel, cl, v); I.cou, I.pan = velho
    o = J._solda("p_mochila"); prende(o, "spine_03"); L = [o]; B_ = []
    for l, p in PENDE:
        C.lista = l; q = J._solda("p_pende"); q.data.transform(Matrix.Translation(-p)); e = bpy.data.objects.new("pivo", None); bpy.context.scene.collection.objects.link(e); e.location = p; prende(e, "spine_03"); q.parent = e; L.append(q); B_.append((e, p))
    for o in L:
        for s in o.material_slots:                            # sem espelho: a mesma regra das bolsas dos conjuntos
            if not (s.material and s.material.use_nodes) or s.material.name.startswith(("i_bri", "i_vid", "i_gema", "i_fogo", "vidro", "mel", "vq")): continue
            m = s.material = s.material.copy(); p = next((x for x in m.node_tree.nodes if x.type == "BSDF_PRINCIPLED"), None)
            if p is None: continue
            r = p.inputs["Roughness"]
            if not r.is_linked: r.default_value = max(r.default_value, .42)
            p.inputs["Coat Weight"].default_value = min(p.inputs["Coat Weight"].default_value, .25)
    C.lista = L; return L, B_


def motivos():
    """as 12 pecinhas que flutuam em volta das bolsas altas (4 por classe), viradas para -Y"""
    J._mats(); I.lz = True; Z0 = V((0, 0, 0)); out = {}
    br = lambda nome, c: luz(nome, c, 2.0)
    def faz(nome, f): C.lista = []; f(); out[nome] = C.lista
    faz("caveira", lambda: caveira(Z0, 1.0, I.osso)); faz("osso", lambda: (tubo([V((-.10, 0, -.06)), V((0, .01, 0)), V((.10, 0, .06))], [.020, .014, .020], I.osso, None, 9, .1), [bola(V((s * .112, 0, s * .062 + q)), .026, I.osso, rug=.1, seg=12) for s in (-1, 1) for q in (-.018, .022)]))
    faz("alma", lambda: (chama(Z0, .34, .075, chama_mat("alma_b", (.55, .35, 1.)), n=6), bola(V((0, 0, .06)), .058, br("alma_l", (.75, .6, 1.)), seg=16))); faz("asa", lambda: [pena(Z0, (s, 0, .75 - .45 * k), .24 - .03 * k, I.osso, cima=(0, 1, 0)) for s in (-1, 1) for k in range(3)])
    faz("estrela", lambda: (estrela(Z0, .14, (0, -1, 0), br("est_l", (1, .82, .35)), 4, .28), estrela(V((0, .004, 0)), .085, (0, -1, 0), I.met, 8, .5))); faz("pagina", lambda: (tubo([V((-.10, 0, 0)), V((.10, 0, 0))], .030, I.pap, None, 16, .04), [torno([(.034, -.008), (.040, 0), (.034, .008)], I.car, None, V((x, 0, 0)), giro=Matrix.Rotation(rad(90), 3, "Y"), seg=16) for x in (-.05, .05)]))
    faz("lua", lambda: crescente(Z0, .11, I.met, giro=90, larg=.40)); faz("cristal", lambda: (cristal(V((0, 0, -.13)), .26, .050, I.vid), aro(Z0, .080, .007, I.met, (.2, -1, .8))))
    faz("folha", lambda: folha(V((-.09, 0, -.08)), (.75, -.1, .7), .26, I.fol, cima=(0, -1, .3), larg=.55)); faz("flor", lambda: flor(Z0, (0, -1, .25), .12, J._petala(), I.gema, n=6)); faz("vagalume", lambda: (bola(V((0, 0, -.03)), .036, br("vag_l", (.7, 1., .25)), esc=(1, 1, 1.5), seg=14), bola(V((0, 0, .035)), .022, preto(), seg=10), [folha(V((0, .01, .02)), (s, .1, .6), .11, I.pap, cima=(0, -1, 0), larg=.5) for s in (-1, 1)]))
    faz("pena", lambda: pena(V((-.07, 0, -.10)), (.55, 0, .8), .26, pano("pl_m", (.50, .30, .12), (.09, .05, .03)), cima=(0, -1, 0)))
    return out
