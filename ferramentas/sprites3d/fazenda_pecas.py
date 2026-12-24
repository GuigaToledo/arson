# Peças 3D dos ofícios: criadouro de aranhas, plantação de papiro, colmeias, pedras rúnicas e bancadas de trabalho.
# Mesma câmera e mesma escala dos personagens (98,5 px por metro; o jogo desenha a 0,5). Um quadrado do mapa = 1,84 m.
# uso: blender -b --factory-startup --python fazenda_pecas.py -- <pasta> <grupo>[,<grupo>]      depois: python fazenda_pecas.py <pasta> <godot/assets/objetos>
import sys, os, math, random, json
AQUI = os.path.dirname(os.path.abspath(__file__))
PXM = 98.5
T = 1.84
try:
    import bpy
except ImportError:
    from PIL import Image
    import numpy as np
    src, dst = sys.argv[1:3]; ap = os.path.join(dst, "ancoras.json"); anc = json.load(open(ap, encoding="utf-8"))
    for f in sorted(os.listdir(src)):
        if not f.endswith(".png"): continue
        n = f[:-4]; im = Image.open(os.path.join(src, f)).convert("RGBA"); m = json.load(open(os.path.join(src, n + ".json")))
        a = np.asarray(im).astype(float)
        if n == "faz_chao":                                        # a beira do terreiro some no chão, irregular
            h, w = a.shape[:2]; yy, xx = np.mgrid[0:h, 0:w]; ax, ay = m["pe"]; gx = ((xx - ax) / (w * .5) + (yy - ay) / (h * .5)) * .5; gy = ((yy - ay) / (h * .5) - (xx - ax) / (w * .5)) * .5
            R = np.random.RandomState(3); on = sum(np.sin(xx * R.uniform(.01, .06) + yy * R.uniform(-.08, .08) + R.uniform(0, 6)) for _ in range(9)) / 9
            b = np.maximum(abs(gx), abs(gy)) * 2 + on * .10; a[..., 3] *= np.clip((1.0 - b) / .16, 0, 1); im = Image.fromarray(a.astype("uint8"))
        x0, y0, x1, y1 = im.getchannel("A").point(lambda v: 255 if v > 5 else 0).getbbox(); x0, y0, x1, y1 = max(0, x0 - 2), max(0, y0 - 2), min(im.width, x1 + 2), min(im.height, y1 + 2)
        im.crop((x0, y0, x1, y1)).save(os.path.join(dst, n + ".png")); px, py = m["pe"]; px, py = (px - 51.2, py - 76.8) if n.startswith("mov_") else (px, py); anc[n] = [round(px - x0, 1), round(py - y0, 1)]; print(n, x1 - x0, y1 - y0, anc[n])
    json.dump(anc, open(ap, "w", encoding="utf-8"), indent=1); sys.exit()
fonte3 = open(os.path.join(AQUI, "necro_pecas2.py"), encoding="utf-8").read()
exec(fonte3[fonte3.index("TESTE ="):fonte3.index("def pula(")].replace("minhas = dict(FOLHAS)", "minhas = {}")); exec(next(l for l in fonte3.splitlines() if l.startswith("def oss(")))
sc.cycles.samples = 40
for o in [x for x in bpy.data.objects if x.type == "LIGHT"]: bpy.data.objects.remove(o)
def sol(e, cor, rot, tam):
    d = bpy.data.lights.new("sol", "SUN"); d.energy = e; d.color = cor; d.angle = math.radians(tam); o = bpy.data.objects.new("sol", d); o.rotation_euler = [math.radians(a) for a in rot]; sc.collection.objects.link(o)
sol(4.2, (1, .87, .70), (50, 0, -55), 6); sol(2.2, (.55, .65, 1), (60, 0, 150), 4); sol(.7, (.7, .62, .56), (70, 0, 40), 30)
R = random.Random(7)
MAD = pele("mad", (.055, .028, .014), (.24, .135, .068), 7, .78, .9, .012)
MAD2 = pele("mad2", (.035, .020, .013), (.13, .078, .045), 9, .82, 1.0, .014)
TABUA = pele("tabua", (.11, .058, .028), (.30, .175, .085), 5, .62, .6, .006)
CORDA = pele("corda", (.17, .11, .055), (.42, .30, .17), 30, .9, .8, .006)
SEDA = fosco("seda", (.42, .44, .50), .6, (.60, .70, .90), .10)
PALHA = pele("palha", (.24, .15, .05), (.58, .42, .17), 22, .85, .9, .008)
MEL = fosco("mel", (.80, .36, .03), .12, (1, .45, .05), .35)
CERA = pele("cera", (.30, .15, .03), (.72, .46, .13), 16, .5, .8, .01)
LAMA = pele("lama", (.040, .026, .016), (.135, .088, .052), 3.2, .55, 1.0, .05, verniz=.25)
SECO = pele("seco", (.058, .038, .024), (.150, .102, .064), 3.5, .95, 1.0, .05)
AGUA = pele("agua", (.006, .018, .015), (.016, .046, .034), 4, .05, .35, .02, verniz=.9)
TALO = pele("talo", (.045, .13, .022), (.17, .36, .062), 6, .5, .3, .004)
UMBELA = pele("umbela", (.12, .27, .035), (.38, .56, .12), 10, .6, .3, .004)
FLOR = pele("flor", (.34, .24, .06), (.70, .54, .20), 12, .7, .3, .004)
PANO = pele("pano", (.075, .010, .014), (.21, .030, .034), 9, .85, .6, .006)
PANOR = pele("panor", (.028, .014, .046), (.095, .046, .135), 9, .8, .6, .006)
LINHO = pele("linho", (.40, .36, .30), (.68, .64, .56), 14, .88, .5, .005)
PAPEL = pele("papel", (.42, .30, .15), (.70, .56, .34), 6, .85, .4, .004)
CROSTA = pele("pelego", (.15, .070, .032), (.40, .215, .11), 5, .75, .7, .012)
CHAMA = fosco("chama", (1, .55, .15), .5, (1, .45, .10), 9.0)
def foto2(nome, larg, alt, zc):
    sc.render.resolution_x, sc.render.resolution_y = larg, alt; mira(zc, max(larg, alt) / PXM); sc.render.filepath = os.path.join(SAIDA, nome + ".png"); bpy.ops.render.render(write_still=True)
    json.dump({"pe": [larg / 2, alt / 2 + zc * math.cos(el) * PXM]}, open(os.path.join(SAIDA, nome + ".json"), "w"))
def raiz(giro=-45): e = vazio("eixo"); e.rotation_euler = (0, 0, math.radians(giro)); return e
def pau(a, b, r, pai, mat=None, arco=(0, 0, 0), ponta_=False, S=12, n=14, afina=.18):
    P = linha(a, b, n, arco); return tubo("pau", P, [r * (1 - afina * i / (n - 1)) * (max(.03, 1 - max(0, (i / (n - 1) - .82) / .18)) if ponta_ else 1) for i in range(n)], mat or MAD, pai, S=S, rug=.22)
def fio(a, b, pai, cai=.05, r=.0075, mat=None, n=10): return tubo("fio", linha(a, b, n, (0, 0, -cai)), [r] * n, mat or SEDA, pai, S=5, rug=.0)
def laco(c, r, pai, eixo=2, voltas=3, passo=.022, mat=None, g=.013):
    P = []
    for i in range(voltas * 14 + 1): a = 6.28319 * i / 14; q = (math.cos(a) * r, math.sin(a) * r, (i / 14 - voltas / 2) * passo); q = q if eixo == 2 else ((q[2], q[0], q[1]) if eixo == 0 else (q[0], q[2], q[1])); P.append(V(c) + V(q))
    return tubo("laco", P, [g] * len(P), mat or CORDA, pai, S=6, rug=.1)
def caixa(c, t, mat, pai, bis=.012, giro=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(size=1); o = bpy.context.object; o.scale = t; bpy.ops.object.transform_apply(scale=True, location=False, rotation=False); o.location = c; o.rotation_euler = giro; o.data.materials.append(mat); o.parent = pai; b = o.modifiers.new("b", "BEVEL"); b.width = bis; b.segments = 2; return o
def vela(c, h, pai):
    tubo("vela", linha(c, (c[0], c[1], c[2] + h), 8), [.030, .034, .028, .030, .027, .028, .026, .020], LINHO, pai, S=12, rug=.3); bola((c[0], c[1], c[2] + h + .035), .020, CHAMA, pai, .05, (.7, .7, 1.7))
    d = bpy.data.lights.new("luzv", "POINT"); d.energy = 5; d.color = (1, .5, .18); d.shadow_soft_size = .05; o = bpy.data.objects.new("luzv", d); sc.collection.objects.link(o); o.parent = pai; o.location = (c[0], c[1] - .02, c[2] + h + .10)
_cav0 = caveira
def caveira(pai, onde, k, giro=(0, 0, 0), mat=None): return _cav0(pai, onde, k * 6.5, giro, mat)      # tamanho em metros aproximados
def tem(g): return g in GRUPOS or "tudo" in GRUPOS

if tem("cerca"):                                                   # estacas tortas de ponta, travessas amarradas, teia velha e osso
    for lado, giro in (("x", -45), ("y", -135)):
        for v in range(3):
            R.seed(40 + v * 7); e = raiz(giro); h_ = []
            for i in range(5):
                x = -T / 2 + T * i / 4; h = .92 + R.random() * .30 + (.16 if i in (0, 4) else 0); a, b = V((x, 0, -.05)), V((x + (R.random() - .5) * .09, (R.random() - .5) * .08, h)); h_.append((a, b)); pau(a, b, .052 if i in (0, 4) else .040, e, MAD if i % 2 else MAD2, (.02 * (R.random() - .5), .02, 0), True)
            for z in (.36, .74): pau((-T / 2 - .04, -.055, z + .05 * (R.random() - .5)), (T / 2 + .04, -.055, z + .06 * (R.random() - .5)), .030, e, MAD, (0, -.02, .03 * (R.random() - .5)))
            for i in (0, 2, 4):
                for z in (.36, .74): laco((h_[i][0].x, -.02, z), .068, e, 2, 3)
            for i in range(4):                                      # teia velha entre as estacas
                if R.random() < .30: continue
                a, b = h_[i], h_[i + 1]; c = (a[0].lerp(a[1], .62) + b[0].lerp(b[1], .55)) / 2
                pts = [a[0].lerp(a[1], .35), a[0].lerp(a[1], .72), a[0].lerp(a[1], .88), b[0].lerp(b[1], .86), b[0].lerp(b[1], .60), b[0].lerp(b[1], .34)]
                for p in pts: fio(p, c, e, .01, .0055)
                for k in (.35, .62, .85):
                    for j in range(5): fio(c.lerp(pts[j], k), c.lerp(pts[j + 1], k), e, .012, .0048, n=6)
            if v == 1: caveira(e, (h_[2][1].x, -.03, h_[2][1].z - .10), .105, (0, 0, .2), OSSO2)
            foto2("faz_cerca_%s%d" % (lado, v), 256, 240, .62); some(e)
if tem("portao"):                                                  # entrada: dois troncos com costelas em arco, lampião e caveira de bicho
    for lado, giro in (("x", -45), ("y", -135)):
        e = raiz(giro)
        for s in (-1, 1):
            pau((s * T / 2, 0, -.05), (s * (T / 2 - .06), 0, 2.05), .085, e, MAD2, (s * .05, 0, 0)); laco((s * (T / 2 - .02), 0, 1.45), .10, e, 2, 5, .024)
            for k in range(3): ponta((s * (T / 2 - .04), 0, .9 + k * .42), (s * (T / 2 - .46 - .06 * k), -.02, 1.45 + k * .40), .036, OSSO2, e, (s * -.02, 0, .10))
            fio((s * T / 2, -.02, 1.7), (s * .3, -.02, 2.12), e, .10); fio((s * T / 2, -.02, 1.2), (s * .52, -.02, 2.08), e, .12)
        pau((-T / 2 - .22, 0, 2.02), (T / 2 + .22, 0, 2.08), .070, e, MAD, (0, 0, .10)); caveira(e, (0, -.07, 2.13), .19, (.15, 0, 0), OSSO2)
        for s in (-1, 1): ponta((s * .10, 0, 2.24), (s * .42, -.02, 2.50), .045, OSSO2, e, (s * .06, 0, -.10))
        fio((.52, -.02, 2.06), (.52, -.03, 1.72), e, 0, .010, CORDA); caixa((.52, -.03, 1.60), (.13, .13, .20), FERRO, e); bola((.52, -.06, 1.60), .062, CHAMA, e)
        for x in (-.6, -.42, .30): fio((x, -.02, 2.06), (x + .03, -.02, 1.62 + abs(x) * .2), e, 0, .006); bola((x + .03, -.02, 1.58 + abs(x) * .2), .045, SEDA, e, .3, (.8, .8, 1.5))
        foto2("faz_portao_" + lado, 300, 380, 1.15); some(e)
if tem("teia"):                                                    # armação de galhos e a teia crescendo em 6 passos (o jogo troca a figura conforme o trabalho)
    for lado, giro in (("x", -45), ("y", -135)):
        C = V((0, 0, 1.03)); borda = []
        for i in range(16): a = 6.28319 * i / 16 + .15; borda.append(V((math.cos(a) * .80, 0, 1.03 + math.sin(a) * .74)))
        e = raiz(giro)
        pau((-.98, 0, -.05), (-.72, .02, 2.02), .062, e, MAD2, (-.09, 0, 0)); pau((.98, 0, -.05), (.76, -.02, 1.98), .060, e, MAD2, (.10, 0, 0)); pau((-.95, 0, 1.86), (.98, 0, 1.92), .046, e, MAD, (0, 0, .10)); pau((-.98, .01, .22), (.98, .01, .20), .040, e, MAD, (0, 0, -.04))
        pau((-.80, .02, 1.72), (-1.10, .05, 2.22), .030, e, MAD2, (.03, 0, 0), True); pau((.80, .02, 1.66), (1.14, .02, 2.10), .032, e, MAD2, (0, 0, .03), True)
        for x, z in ((-.77, 1.87), (.80, 1.91), (-.94, .22), (.95, .20)): laco((x, 0, z), .078, e, 2, 4)
        foto2("faz_armacao_" + lado, 320, 330, 1.0); some(e)
        for passo in range(1, 7):
            e = raiz(giro); nr = 16 if passo > 1 else 9
            for i in range(nr): fio(borda[i * (1 if passo > 1 else 2) % 16] * 1.0, C, e, .008, .0072)
            if passo > 1:
                R.seed(3); aneis = [.16, .24, .33, .42, .51, .60, .69, .78, .87, .95][:(passo - 1) * 2]
                for k in aneis:
                    for i in range(16):
                        a, b = C.lerp(borda[i], k + .012 * R.random()), C.lerp(borda[(i + 1) % 16], k + .012 * R.random()); fio(a, b, e, .020 * k + .004, .0058, n=6)
            if passo == 6:
                for i in range(26): p = C.lerp(borda[R.randrange(16)], .2 + .75 * R.random()); bola(p, .013 + .008 * R.random(), SEDA, e)
            foto2("faz_teia_%s%d" % (lado, passo), 320, 330, 1.0); some(e)
if tem("miudos"):
    e = raiz(20)                                                    # fardos de seda prontos para levar
    for i, (x, y, z, r) in enumerate(((-.17, .05, .15, .17), (.18, .02, .15, .16), (.0, -.10, .13, .14), (.02, .04, .38, .15))):
        bola((x, y, z), r, LINHO if 0 else SEDA, e, .10, (1.15, .9, .85))
        for k in range(5): laco((x + (k - 2) * .05, y, z), r * (.98 - .05 * abs(k - 2)) * .9, e, 0, 1, .02, SEDA, .010)
        laco((x, y, z), r * .86, e, 0, 1, .02, CORDA, .012)
    foto2("faz_fardo", 128, 110, .22); some(e)
    e = raiz(0)                                                     # presa embrulhada
    P = linha((-.42, .05, .10), (.42, -.08, .13), 22, (0, 0, .05)); tubo("casulo", P, [.03 + .125 * math.sin(3.14159 * (i + .6) / 22.2) ** .7 for i in range(22)], SEDA, e, S=18, rug=.35, chato=.8)
    for i in range(3, 20): fio(P[i] + V((0, -.16, -.05)), P[i] + V((.02, .13, .03)), e, -.13, .008)
    ponta((.40, -.08, .14), (.62, -.16, .05), .030, OSSO2, e); bola((-.52, .12, .04), .05, OSSO2, e, .5); bola((-.60, 0, .03), .035, OSSO2, e, .5)
    foto2("faz_casulo", 170, 80, .10); some(e)
    e = raiz(10); R.seed(9)                                         # ovos
    for i in range(9): a = i * 2.4; r = .05 + .035 * i ** .8 * .6; bola((math.cos(a) * r * 1.3, math.sin(a) * r, .09 + .05 * (i % 3)), .085 + .02 * R.random(), SEDA, e, .15, (1, 1, 1.25))
    for i in range(14): a = R.random() * 6.28; fio((math.cos(a) * .32, math.sin(a) * .26, 0), (math.cos(a + .5) * .08, math.sin(a + .5) * .08, .26), e, .02, .006)
    foto2("faz_ovos", 100, 84, .12); some(e)
if tem("colmeia"):
    e = raiz(15)                                                    # colmeia do criadouro: cesto de palha num tronco, mel escorrendo
    pau((0, 0, -.05), (.02, 0, .82), .11, e, MAD2, (.04, 0, 0)); caixa((0, 0, .84), (.62, .56, .06), TABUA, e)
    for k in range(9): z = .90 + k * .062; r = .27 * math.sqrt(max(.03, 1 - (k / 9.2) ** 2.4)); laco((0, 0, z), r, e, 2, 1, .0, PALHA, .036)
    bola((0, 0, .92), .26, PALHA, e, .05, (1, 1, .9)); bola((0, 0, 1.16), .20, PALHA, e, .05); bola((0, 0, 1.40), .10, PALHA, e, .05, (1, 1, .8)); bola((.0, -.265, .98), .062, fosco("furo", (.01, .005, .003), 1), e, .1, (1, .4, .9))
    for x, h in ((-.10, .30), (.03, .42), (.12, .22)): ponta((x, -.27, .97), (x + .01, -.30, .90 - h), .026, MEL, e)
    bola((.03, -.30, .47), .022, MEL, e)
    foto2("faz_colmeia", 130, 170, .68); some(e)
    for cheia in (1, 0):
        e = raiz(0); R.seed(21)                                         # colmeia brava: galho seco retorcido, favos expostos
        tr = linha((-.30, .05, -.05), (-.10, 0, 1.55), 20, (-.16, 0, 0)); tubo("tr", tr, [.115 * (1 - .035 * i) + .02 for i in range(20)], MAD2, e, S=16, rug=.5); g = linha(tr[-2], (.66, -.05, 1.86), 16, (0, 0, .16)); tubo("g", g, [.055 * (1 - .05 * i) + .006 for i in range(16)], MAD2, e, S=10, rug=.4)
        for a, b, r in ((tr[-1], (-.42, .06, 2.15), .046), (tr[11], (-.78, 0, 1.42), .040), (g[9], (.52, 0, 2.22), .028), (tr[15], (.12, .1, 2.10), .034), (g[13], (.86, 0, 1.70), .020)): ponta(a, b, r, MAD2, e, (.03, 0, -.05), rug=.4)
        for a in range(5): ponta(tr[1], (tr[1].x + math.cos(a * 1.3) * .40, math.sin(a * 1.3) * .32, -.02), .05, MAD2, e, (0, 0, .03), rug=.4)
        c = V((.30, -.03, 1.40))
        if not cheia: bola((.33, -.05, 1.66), .06, CERA, e, .5); foto2("faz_colmeia_vazia", 210, 280, 1.08); some(e); continue
        bola(c, .27, CERA, e, .22, (.92, .85, 1.22)); bola(c + V((.02, 0, -.25)), .17, CERA, e, .25)
        for k in range(6): laco((c.x, c.y, c.z + .24 - k * .10), .262 * math.sqrt(max(.05, 1 - ((k - 2.4) / 3.9) ** 2)), e, 2, 1, .0, CERA, .030)
        for i in range(34):
            a = -1.57 + (R.random() - .5) * 1.7; z = (R.random() - .5) * .40; r = .245 * math.sqrt(max(.1, 1 - (z / .34) ** 2)); bola((c.x + math.cos(a) * r, c.y + math.sin(a) * r * .95, c.z + z), .026, MEL if i % 3 else fosco("fu%d" % i, (.03, .012, .004), .9), e, .1)
        for x, h in ((.20, .34), (.32, .50), (.40, .26), (.27, .20)): ponta((x, -.17, 1.18), (x, -.18, 1.12 - h), .028, MEL, e)
        foto2("faz_colmeia_brava", 210, 280, 1.08); some(e)
if tem("papiro"):                                                  # touceira: haste triangular com a umbela de fios no topo; 5 idades
    for var in range(3):
        for est in range(5):
            R.seed(100 + var * 13); e = raiz(var * 70); alt = (.26, .62, 1.10, 1.55, 1.85)[est]; n = (6, 9, 12, 14, 15)[est]
            for i in range(n):
                a = i * 2.39996 + var; r = .055 * math.sqrt(i) * (1.15 if est > 1 else 1); b = V((math.cos(a) * r, math.sin(a) * r, -.03)); h = alt * (.72 + .42 * R.random()); inc = .10 + .20 * r / .2
                P = linha(b, b + V((math.cos(a) * inc * h, math.sin(a) * inc * h, h)), 9, (-.03 * math.cos(a) * h, -.03 * math.sin(a) * h, 0)); tubo("talo", P, [(.0135 + .004 * est / 4) * (1 - .055 * j) for j in range(9)], TALO, e, S=3 if est > 1 else 5, rug=.05)
                if est == 0: continue
                topo = P[-1]; eixo = (P[-1] - P[-3]).normalized(); nr = (0, 9, 24, 34, 38)[est]; cr = (0, .11, .21, .29, .33)[est] * (.82 + .3 * R.random())
                for k in range(nr):
                    t2 = k * 2.39996; q = math.sqrt((k + .5) / nr); d = (V((math.cos(t2) * q, math.sin(t2) * q, 1.05 - q * .75)) + eixo * .25).normalized(); f = topo + d * cr * (.85 + .25 * R.random()) - V((0, 0, .11 * q * q * cr / .3))
                    tubo("raio", linha(topo, f, 5, (0, 0, .045 * cr / .3)), [.0060, .0052, .0046, .0040, .0022], UMBELA if (k + i) % 5 else TALO, e, S=3, rug=0)
                    if est == 4 and k % 2 == 0: bola(f, .015, FLOR, e, .3, (1, 1, 1.5))
                bola(topo, .020, TALO, e)
            for i in range((0, 3, 5, 6, 6)[est]): a = i * 1.1 + var; ponta((math.cos(a) * .10, math.sin(a) * .10, 0), (math.cos(a) * .34, math.sin(a) * .34, .30 + .25 * R.random()), .022, TALO, e, (0, 0, .12), chato=.25)
            foto2("pap_%d_%d" % (var, est), 240, 320, 1.18); some(e)
if tem("canteiro"):                                                # quadro de lama com água; seco = ainda não liberado
    for nome, molhado in (("pap_canteiro", 1), ("pap_seco", 0)):
        for var in range(2 if molhado else 1):
            e = raiz(); s = T / 2
            def F(u, v):
                x, y = (u - .5) * 2, (v - .5) * 2; b = max(abs(x), abs(y)); q = V((x * s * 1.002, y * s * 1.002, 0)); n = noise.noise(q * 2.3 + V((var * 7, 0, 0))) * .05 + noise.noise(q * 7) * .022
                alto = .11 * math.exp(-((b - .86) / .13) ** 2) if molhado else .035 * math.sin(x * 14 + noise.noise(q * 2) * 2.0) * (b < .84) + .05 * math.exp(-((b - .9) / .1) ** 2)
                q.z = (alto + n * (.9 if b < .97 else .1)) * (1 if b < .97 else (1 - b) / .03) - (.07 * max(0, 1 - b / .72) if molhado else 0); return q
            grade("terra", F, 72, 72, LAMA if molhado else SECO, e); R.seed(5 + var)
            if molhado: grade("agua", lambda u, v: V(((u - .5) * 2 * s * .82, (v - .5) * 2 * s * .82, .018 + .004 * noise.noise(V((u * 9, v * 9, var))))), 24, 24, AGUA, e)
            for i in range(9):
                a = R.random() * 6.28; k = .84 * s; x, y = max(-k, min(k, math.cos(a) * s * 1.3)), max(-k, min(k, math.sin(a) * s * 1.3)); bola((x, y, .08 if molhado else .02), .035 + .035 * R.random(), PEDRA, e, .3, (1.2, 1, .6))
            foto2(nome + ("" if not var else "2"), 262, 150, 0); some(e)
    e = raiz(); R.seed(77)                                          # terreiro do criadouro: terra batida, palha, ossinhos e fios de teia no chão (5 x 5 quadrados, meia resolução)
    PXM_ = PXM; PXM = 49.25; k = T * 2.75
    grade("chao", lambda u, v: V(((u - .5) * 2 * k, (v - .5) * 2 * k, .10 * noise.noise(V((u * 9, v * 9, 1))) + .05 * noise.noise(V((u * 31, v * 31, 2))))), 150, 150, SECO, e)
    for i in range(230): x, y, a = (R.random() - .5) * 2 * k * .9, (R.random() - .5) * 2 * k * .9, R.random() * 3.14; fio((x, y, .10), (x + math.cos(a) * .28, y + math.sin(a) * .28, .11), e, 0, .010, PALHA, 3)
    for i in range(26): x, y = (R.random() - .5) * 2 * k * .85, (R.random() - .5) * 2 * k * .85; bola((x, y, .05), .06 + .07 * R.random(), PEDRA, e, .3, (1.2, 1, .55))
    for i in range(16): x, y, a = (R.random() - .5) * 2 * k * .8, (R.random() - .5) * 2 * k * .8, R.random() * 6.28; oss((x, y, .11), (x + math.cos(a) * .24, y + math.sin(a) * .24, .10), .028, e)
    for i in range(7):
        x, y = (R.random() - .5) * 2 * k * .7, (R.random() - .5) * 2 * k * .7
        for j in range(9): a = j * .7; fio((x, y, .13), (x + math.cos(a) * (.5 + .3 * R.random()), y + math.sin(a) * (.5 + .3 * R.random()), .08), e, 0, .009)
        for r in (.18, .32, .46):
            for j in range(9): fio((x + math.cos(j * .7) * r, y + math.sin(j * .7) * r, .12), (x + math.cos(j * .7 + .7) * r, y + math.sin(j * .7 + .7) * r, .12), e, 0, .007, n=4)
    foto2("faz_chao", 720, 372, 0); PXM = PXM_; some(e)
    e = raiz(12)                                                    # espantalho
    pau((0, 0, -.05), (.03, 0, 1.75), .048, e, MAD2); pau((-.66, -.02, 1.32), (.68, .02, 1.40), .036, e, MAD2, (0, 0, .03))
    grade("trapo", lambda u, v: V(((.18 + .22 * u + .05 * math.sin(v * 25 + u * 5)) * math.cos(6.28319 * v), (.13 + .12 * u) * math.sin(6.28319 * v), 1.40 - .95 * u - .10 * math.sin(v * 44) * u)), 26, 90, PANOR, e, lambda u, v: u > .55 and noise.noise(V((v * 16, u * 5, 0))) > .22)
    for s in (-1, 1): grade("manga", lambda u, v: V((s * (.12 + .55 * u), -.0 + .085 * (1 + .5 * u) * math.sin(6.28319 * v), 1.36 + .085 * (1 + .5 * u) * math.cos(6.28319 * v) - .10 * u * (math.cos(6.28319 * v) < -.2))), 18, 24, PANOR, e, lambda u, v: u > .7 and noise.noise(V((v * 9, u * 8, s))) > .2)
    for s in (-1, 1):
        for i in range(5): ponta((s * .66, .01, 1.37), (s * (.84 + .03 * i), (i - 2) * .05, 1.26 + .05 * i), .014, PALHA, e)
    caveira(e, (.02, -.03, 1.70), .20, (.12, .1, .2), OSSO2)
    for s in (-1, 1): ponta((s * .11, .02, 1.84), (s * .33, .02, 2.12), .045, OSSO2, e, (s * .10, 0, -.03))
    for i in range(16): a = i * .39; ponta((math.cos(a) * .08, math.sin(a) * .08, 1.50), (math.cos(a) * .24, math.sin(a) * .20, 1.36), .012, PALHA, e, (0, 0, .03))
    foto2("pap_espantalho", 210, 280, 1.05); some(e)
if tem("runa"):                                                    # monólito rachado, com o sinal do elemento aceso no corte da pedra
    CORES = {"fogo": (1, .22, .03), "lava": (1, .10, .01), "agua": (.06, .35, 1), "gelo": (.35, .85, 1), "vento": (.65, 1, .85), "raio": (.62, .40, 1), "terra": (.95, .55, .18), "natureza": (.25, 1, .18)}
    SINAIS = {"fogo": [[(0, -.30), (-.20, -.08), (-.10, .10), (-.02, .32), (.06, .12), (.20, -.06), (0, -.30)], [(0, -.18), (-.06, -.04), (.02, .10), (.07, -.05), (0, -.18)]],
              "lava": [[(-.22, -.28), (-.08, .06), (.08, .06), (.22, -.28)], [(-.05, .10), (-.12, .30)], [(.05, .10), (.12, .30)], [(0, .06), (0, -.26)]],
              "agua": [[(0, .32), (-.18, -.02), (-.14, -.20), (0, -.28), (.14, -.20), (.18, -.02), (0, .32)], [(-.10, -.10), (-.02, -.05), (.05, -.12), (.11, -.07)]],
              "gelo": [[(0, -.32), (0, .32)], [(-.24, -.16), (.24, .16)], [(-.24, .16), (.24, -.16)], [(-.08, .26), (0, .18), (.08, .26)], [(-.08, -.26), (0, -.18), (.08, -.26)]],
              "vento": [[(-.24, .10), (.10, .10), (.20, .18), (.12, .28), (.03, .22)], [(-.24, -.02), (.22, -.02)], [(-.24, -.14), (.06, -.14), (.14, -.22), (.06, -.31), (-.02, -.25)]],
              "raio": [[(.08, .32), (-.14, .02), (.06, .02), (-.08, -.32)], [(.06, .02), (.20, .14)], [(-.14, .02), (-.22, -.10)]],
              "terra": [[(-.24, -.24), (0, .28), (.24, -.24), (-.24, -.24)], [(-.12, .02), (.12, .02)], [(0, -.24), (0, -.06)]],
              "natureza": [[(0, -.32), (0, .10)], [(0, .32), (-.18, .10), (-.12, -.08), (0, -.02)], [(0, .32), (.18, .10), (.12, -.08), (0, -.02)], [(0, -.18), (.14, -.10)], [(0, -.24), (-.14, -.16)]]}
    for i, (el_, cor) in enumerate(CORES.items()):
        R.seed(60 + i); e = raiz(-14); GL = fosco("glifo" + el_, cor, .5, cor, 5.5); sem = V((i * 3.1, 0, 0))
        def F(u, v):
            z = u * 2.25; a = 6.28319 * v; c_, s_ = math.cos(a), math.sin(a); q = V((math.copysign(abs(c_) ** .45, c_), math.copysign(abs(s_) ** .45, s_), 0)); w = .40 * (1 - .20 * u) * (1 - max(0, u - .90) * 6.5); d = .25 * (1 - .25 * u) * (1 - max(0, u - .90) * 6.5)
            topo = .16 * q.x * (u > .8) * (u - .8) * 5; p = V((q.x * w, q.y * d, z + topo)); n = noise.noise(p * 2.6 + sem) * .06 + noise.noise(p * 8 + sem) * .022; return p + V((q.x, q.y, 0)) * n
        grade("pedra", F, 90, 72, PEDRA, e)
        for tr in SINAIS[el_]:
            P = []; tr = [V((x * .86, -.385 + .02 * z_, 1.36 + z_ * 1.15)) for x, z_ in tr]
            for a, b in zip(tr, tr[1:]): P += linha(a, b, 6)[:-1]
            P.append(tr[-1]); tubo("sinal", P, [.023] * len(P), GL, e, S=8, rug=.3); tubo("talho", [p + V((0, .045, 0)) for p in P], [.046] * len(P), FERRO, e, S=8, rug=.3)
        for k in range(3): z = .55 - k * .13; tubo("risco", linha((-.22, -.32, z), (.22, -.32, z + .02), 12), [.009] * 12, GL, e, S=6, rug=.4)
        d = bpy.data.lights.new("lg", "POINT"); d.energy = 26; d.color = cor; d.shadow_soft_size = .2; o = bpy.data.objects.new("lg", d); sc.collection.objects.link(o); o.parent = e; o.location = (0, -.85, 1.2)
        for k in range(11): a = -.4 - k * .55 + R.random() * .3; r = .48 + .16 * R.random(); bola((math.cos(a) * r, math.sin(a) * r * .8, .05), .09 + .08 * R.random(), PEDRA, e, .45, (1.2, 1, .8))
        caveira(e, (.40, -.50, .12), .13, (0, 0, .3), OSSO2); vela((-.42, -.48, .02), .20, e); vela((-.54, -.36, .02), .12, e); vela((.17, -.62, .0), .13, e)
        foto2("runa_" + el_, 170, 270, 1.02); some(e)
if tem("bancadas"):                                                # móveis dos ofícios: 1,6 x 0,8 quadrado (2,94 x 1,47 m); a parede fica atrás (+Y)
    def mesa(e, h=.86, l=2.7, p=1.05, tampo=TABUA):
        for i in range(4): caixa((0, -p / 2 + p * (i + .5) / 4, h), (l + .02 * (i % 2), p / 4 - .012, .075), tampo, e, .012)
        for x in (-1, 1):
            for y in (-1, 1): pau((x * (l / 2 - .16), y * (p / 2 - .13), 0), (x * (l / 2 - .20), y * (p / 2 - .15), h - .03), .060, e, MAD2, S=8)
            pau((x * (l / 2 - .18), -p / 2 + .13, .28), (x * (l / 2 - .18), p / 2 - .13, .28), .035, e, MAD2)
        pau((-l / 2 + .18, 0, .28), (l / 2 - .18, 0, .28), .038, e, MAD2)
    def pronto(n, e): foto2(n, 430, 380, .80); some(e)
    e = raiz(); R.seed(1)                                           # tear: moldura alta, urdume, pano descendo, novelos
    for x in (-1.10, 1.10): pau((x, .25, 0), (x, .25, 1.98), .075, e, MAD2, S=10); pau((x, -.55, 0), (x, -.45, 1.0), .055, e, MAD2, S=10); pau((x, -.5, .92), (x, .25, 1.02), .045, e, MAD2); caixa((x, -.15, .06), (.13, 1.1, .11), MAD2, e)
    pau((-1.2, .25, 1.86), (1.2, .25, 1.86), .075, e, MAD); pau((-1.15, -.46, .92), (1.15, -.46, .92), .068, e, MAD); pau((-1.12, .10, 1.42), (1.12, .10, 1.42), .034, e, MAD); pau((-1.12, .0, 1.24), (1.12, .0, 1.24), .034, e, MAD)
    for i in range(46): x = -.92 + 1.84 * i / 45; fio((x, .20, 1.88), (x, -.44, .97), e, 0, .0055, SEDA, 4)
    grade("pano", lambda u, v: V((-.94 + 1.88 * v, -.44 + (.10 if u > .5 else .26 * (1 - u * 2)) * (1 if u < .5 else -1) - .02 * math.sin(v * 9) * u, 1.02 + (.38 * (1 - u * 2) if u < .5 else -.62 * (u - .5) * 2))), 40, 40, PANO, e)
    for i, (x, m) in enumerate(((-.72, PANOR), (-.38, SEDA), (.55, PANO), (.86, LINHO))): bola((x, -.50 - .06 * (i % 2), .11), .125, m, e, .05); [laco((x, -.50 - .06 * (i % 2), .11), .122, e, k, 3, .03, m, .014) for k in (0, 1)]
    pronto("mov_tear", e)
    e = raiz(); R.seed(2)                                           # mesa de corte: pano aberto, rolos, tesoura e manequim
    mesa(e); grade("pano", lambda u, v: V((-.95 + 1.55 * v, -.62 + 1.0 * u + .02 * math.sin(v * 8), (.905 + .012 * noise.noise(V((u * 5, v * 7, 0)))) if u > .13 else .905 - (.13 - u) * 3.2)), 40, 40, PANOR, e)
    for i, m in enumerate((PANO, LINHO, CROSTA)): tubo("rolo", linha((-1.18, .28 - i * .002, .98 + .0 * i), (-.42 + .1 * i, .28, .98), 8), [.075] * 8, m, e, S=18, rug=.05).location = (0, .05 - i * .15 if i < 2 else -.02, 0 if i < 2 else .125)
    for s in (-1, 1): caixa((.30 + s * .035, -.18, .935), (.035, .36, .010), FERRO, e, .003, (0, 0, s * .16)); laco((.30 + s * .075, .06, .935), .050, e, 2, 1, .0, MAD2, .012)
    pau((1.02, .22, .90), (1.02, .22, 1.15), .03, e, MAD2); bola((1.02, .22, 1.38), .20, CROSTA, e, .06, (.95, .68, 1.32)); bola((1.02, .22, 1.68), .055, MAD2, e); vela((.72, .30, .90), .16, e)
    pronto("mov_corte", e)
    e = raiz(); R.seed(3)                                           # serraria: cavaletes, tora meio serrada, serrote, tábuas e serragem
    for x in (-.80, .80):
        for s in (-1, 1): pau((x, s * .42, 0), (x, -s * .20, .92), .052, e, MAD2)
        pau((x, -.3, .30), (x, .3, .30), .03, e, MAD2)
    P = linha((-1.32, 0, .82), (1.32, 0, .82), 24); tubo("tora", P, [.20 * (1 + .05 * math.sin(i * 1.7)) for i in range(24)], MAD, e, S=26, rug=.16)
    for s in (-1, 1): tubo("corte", linha((s * 1.315, 0, .82), (s * 1.335, 0, .82), 3), [.185, .185, .182], TABUA, e, S=26, rug=.05); [laco((s * 1.338, 0, .82), r, e, 0, 1, 0, MAD, .006) for r in (.05, .10, .15)]
    caixa((.26, 0, .98), (.012, .95, .17), FERRO, e, .002, (.10, 0, 0)); pau((.26, -.50, 1.02), (.26, -.52, 1.20), .032, e, TABUA); pau((.26, .47, .92), (.26, .52, 1.10), .032, e, TABUA)
    for i in range(5): caixa((-.10 + .03 * i, .52, .05 + .062 * i), (2.0 - .1 * i, .24, .05), TABUA, e, .006, (0, 0, .03 * (i % 3 - 1)))
    for i in range(70): a, r = R.random() * 6.28, R.random() ** .5 * .50; bola((.26 + math.cos(a) * r, -.10 + math.sin(a) * r * .8, .012), .022 + .02 * R.random(), PALHA, e, .5, (1.4, 1, .5))
    pronto("mov_serra", e)
    e = raiz(); R.seed(4)                                           # escrivaninha do escriba: livro aberto, pergaminhos, tinteiro, caveira e velas
    mesa(e, .84, 2.6, 1.0); caixa((0, .40, 1.10), (2.5, .22, .05), TABUA, e)
    for s in (-1, 1): caixa((s * 1.20, .40, .98), (.05, .22, .24), TABUA, e)
    for i in range(15): h = .22 + .10 * R.random(); caixa((-1.08 + i * .085, .40, 1.125 + h / 2), (.070, .17, h), (PANO, PANOR, CROSTA, COURO, MAD)[i % 5], e, .008, (0, .10 * (i == 9), 0))
    for s in (-1, 1): grade("pag", lambda u, v: V((s * .30 * u - .10, -.40 + .42 * v, .895 + .055 * math.sin(3.14159 * min(1, u * 1.15)) * (1 - .3 * u))), 16, 12, PAPEL, e)
    caixa((-.10, -.19, .885), (.66, .46, .022), COURO, e)
    for k in range(7): fio((.0, -.05 - k * .043, .955), (.17, -.05 - k * .043, .945), e, 0, .004, MAD2, 3); fio((-.36, -.05 - k * .043, .945), (-.18, -.05 - k * .043, .955), e, 0, .004, MAD2, 3)
    bola((.40, -.12, .92), .058, FERRO, e, .05); ponta((.40, -.12, .93), (.56, -.04, 1.32), .012, LINHO, e, (.02, 0, 0)); grade("pluma", lambda u, v: V((.44 + .12 * u + .075 * (v - .5) * math.sin(3.14159 * min(1, u + .12)), -.10 + .06 * u, 1.02 + .30 * u - .06 * abs(v - .5))), 14, 7, LINHO, e)
    for i in range(4): tubo("rolo", linha((.72, -.36 + i * .10, .925), (1.18, -.30 + i * .10, .925), 6), [.045] * 6, PAPEL, e, S=14, rug=.1)
    caveira(e, (.86, .36, 1.26), .15, (0, 0, .25), OSSO2); vela((.98, .08, .88), .22, e); vela((-.86, -.25, .88), .17, e); vela((-.98, -.14, .88), .10, e)
    pronto("mov_escrita", e)
    e = raiz(); R.seed(5)                                           # prensa de papel: rosca, folhas secando no varal, pilão e feixe de papiro
    caixa((-.55, 0, .30), (1.25, .95, .10), MAD2, e)
    for x in (-1.12, .02): caixa((x, 0, .92), (.13, .22, 1.65), MAD2, e, .02)
    for s in (-1, 1): pau((-.55 + s * .5, -.36, 0), (-.55 + s * .5, -.36, .28), .06, e, MAD2); pau((-.55 + s * .5, .36, 0), (-.55 + s * .5, .36, .28), .06, e, MAD2)
    caixa((-.55, 0, 1.68), (1.35, .26, .16), MAD2, e, .02); tubo("rosca", linha((-.55, 0, .74), (-.55, 0, 2.02), 50), [.075 + .018 * math.sin(i * 1.55) for i in range(50)], FERRO, e, S=16, rug=.02); pau((-1.0, -.12, 1.98), (-.10, .12, 1.98), .036, e, MAD)
    for i in range(9): caixa((-.55, 0, .375 + i * .024), (.95 + .02 * (i % 2), .74, .016), PAPEL if i % 2 else LINHO, e, .003, (0, 0, .02 * (i % 3 - 1)))
    caixa((-.55, 0, .66), (1.0, .80, .12), TABUA, e, .02)
    for x in (.34, 1.34): pau((x, .30, 0), (x, .30, 1.72), .040, e, MAD2)
    fio((.34, .30, 1.62), (1.34, .30, 1.64), e, .03, .010, CORDA)
    for i in range(2): grade("folha", lambda u, v: V((.42 + i * .45 + .36 * v, .29 + .03 * math.sin(v * 7 + i) * u, 1.61 - .58 * u)), 18, 14, PAPEL, e)
    tubo("gral", [V((.62, -.38, z)) for z in (.0, .03, .20, .34, .36)], [.13, .15, .17, .21, .20], PEDRA, e, S=22, rug=.08); pau((.60, -.38, .22), (.72, -.30, .74), .038, e, TABUA)
    for i in range(12): a = i * .52; pau((1.10 + math.cos(a) * .05, -.40 + math.sin(a) * .05, .0), (1.12 + math.cos(a) * .10, -.36 + math.sin(a) * .10, .92 + .12 * R.random()), .017, e, TALO, S=6)
    laco((1.11, -.38, .45), .10, e, 2, 4)
    pronto("mov_prensa", e)
    e = raiz(); R.seed(6)                                           # curtume: pele esticada na armação, tina de tanino, peles penduradas e raspador
    pau((-1.30, .15, 0), (-1.22, .32, 1.88), .062, e, MAD2); pau((.14, .15, 0), (.06, .32, 1.90), .062, e, MAD2); pau((-1.38, .30, 1.74), (.22, .30, 1.78), .050, e, MAD); pau((-1.40, .15, .30), (.24, .15, .28), .046, e, MAD)
    def beira(a): r = 1 + .13 * math.sin(a * 4 + .6) + .06 * math.sin(a * 7); return V((-.58 + math.cos(a) * .50 * r, 0, 1.03 + math.sin(a) * .56 * r))
    def P3(p): return V((p.x, .15 + (p.z - .28) * .115 - .01, p.z))
    grade("pele", lambda u, v: P3(V((-.58, 0, 1.03)).lerp(beira(6.28319 * v), u)) + V((0, -.03 * (1 - u * u) + .015 * noise.noise(V((u * 6, v * 9, 0))), 0)), 24, 90, CROSTA, e)
    for i in range(16):
        a = 6.28319 * i / 16; p = P3(beira(a)); d = V((math.cos(a), 0, math.sin(a))); k = min((.68 / max(.01, abs(d.x))), (.72 / max(.01, abs(d.z)))); fio(p, P3(V((-.58 + d.x * k, 0, 1.03 + d.z * k))), e, .004, .010, CORDA, 4)
    tubo("tina", [V((.82, -.12, z)) for z in (.0, .04, .30, .58, .62, .60)], [.36, .38, .42, .40, .39, .35], MAD, e, S=30, rug=.05); [laco((.82, -.12, z), .425, e, 2, 1, 0, FERRO, .016) for z in (.14, .46)]; tubo("tanino", [V((.82, -.12, z)) for z in (.605, .612)], [.345, .345], fosco("tan", (.09, .025, .008), .06), e, S=30, rug=0)
    grade("molho", lambda u, v: V((.60 + .30 * v, -.50 + .03 * math.sin(v * 8), .64 - .42 * u + .04 * math.sin(3.14 * v))), 14, 12, CROSTA, e); pau((.62, -.1, .55), (1.12, .10, 1.25), .028, e, TABUA)
    for x in (.55, 1.30): pau((x, .52, 0), (x, .52, 1.70), .036, e, MAD2)
    pau((.48, .52, 1.62), (1.38, .52, 1.62), .032, e, MAD)
    for i, m in enumerate((COURO, CROSTA)): grade("pend", lambda u, v: V((.62 + i * .36 + .28 * v, .50 - .02 * math.sin(v * 9), 1.62 - (.62 + .10 * math.sin(v * 11 + i)) * u)), 16, 18, m, e)
    pronto("mov_curtume", e)
if tem("moveis2"): pass
print("FEITO")
