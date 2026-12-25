# Baús dos acampamentos (world/camp.gd): três tipos, por nível, abrindo em 10 quadros, e a moeda girando que salta deles.
#   madeira: tábuas velhas, ferro batido e uma caveira de fecho; ossos: ferro negro abraçado por costelas, com pés de garra;
#   inferno: boca de pedra negra rachada em brasa, dentes na borda e chifres.
# Mesma câmera e escala de fazenda_pecas.py; desenha pela CPU.
# uso (um tipo por vez, senão um aparece atrás do outro): blender -b --factory-startup --python bau_drops.py -- <pasta> <tipo> [quadros 0,4,9]      depois: python bau_drops.py <pasta> <godot/assets/vf/bau>
import sys, os
AQUI = os.path.dirname(os.path.abspath(__file__)); LARG, ALT, ZC, NQ = 270, 290, .92, 10
try: import bpy
except ImportError:
    from PIL import Image
    src, dst = sys.argv[1:3]; os.makedirs(dst, exist_ok=True)
    for t, n in (("madeira", NQ), ("ossos", NQ), ("inferno", NQ), ("moeda", 8)):
        q = [Image.open(os.path.join(src, "%s_%02d.png" % (t, k))).convert("RGBA") for k in range(n)]; w, h = q[0].size; f = Image.new("RGBA", (w * n, h))
        for k, im in enumerate(q): f.paste(im, (k * w, 0))
        f.save(os.path.join(dst, "bau_%s.webp" % t if t != "moeda" else "moeda.webp"), quality=92, method=6); print(t, f.size)
    sys.exit()
_f = open(os.path.join(AQUI, "fazenda_pecas.py"), encoding="utf-8").read(); exec(_f[:_f.index('if tem("cerca")')])
_i = fonte3.index("def curva("); exec(fonte3[_i:fonte3.index("def focinho(")])
sc.cycles.device = "CPU"; sc.render.threads_mode = "FIXED"; sc.render.threads = 6; sc.cycles.samples = 48
ARG = sys.argv[sys.argv.index("--") + 1:]; QUAIS = [int(x) for x in ARG[2].split(",")] if len(ARG) > 2 else None
OURO = pele("ouro_bau", (.48, .21, .030), (1.0, .66, .16), 9, .22, .5, .004, metal=1.0)
OUROV = pele("ouro_velho", (.20, .085, .018), (.72, .43, .12), 12, .34, .8, .008, metal=1.0)
FERRON = pele("ferro_negro", (.010, .009, .012), (.095, .080, .088), 10, .34, .9, .012, metal=.9)
TABV = pele("tabua_velha", (.040, .019, .009), (.215, .108, .048), 6, .66, 1.0, .012)
TABV2 = pele("tabua_velha2", (.030, .015, .008), (.165, .080, .036), 7, .70, 1.0, .012)
NEGRA = pele("negra_bau", (.006, .003, .006), (.085, .020, .022), 6, .34, 1.0, .035, verniz=.5)
BRASA = fosco("brasa", (1, .10, .01), .4, (1, .085, .006), 3.2)
FORRO = pele("forro", (.050, .003, .006), (.22, .012, .020), 12, .85, .5, .006)
GEMAS = [fosco("gema%d" % i, c, .05, c, .05) for i, c in enumerate(((.75, .02, .05), (.04, .20, .85), (.03, .55, .16), (.45, .06, .75)))]
W2, D2, HC = .62, .40, .50                                        # meia largura, meia profundidade, altura da caixa
def aro(pai, pts, l, e, mat):                                      # cinta chata de metal ao longo de pts, larga no eixo X
    def F(u, v):
        k = min(len(pts) - 1.001, u * (len(pts) - 1)); i = int(k); p = V(pts[i]).lerp(V(pts[i + 1]), k - i); t = (V(pts[min(i + 1, len(pts) - 1)]) - V(pts[max(0, i - 1)])).normalized(); n = V((0, -t.z, t.y))
        a = 6.28319 * v; cx = math.copysign(abs(math.cos(a)) ** .4, math.cos(a)); cy = math.copysign(abs(math.sin(a)) ** .5, math.sin(a)); return p + V((cx * l, 0, 0)) + n * (cy * e + noise.noise(p * 9 + V((cx, 0, 0))) * .004)
    return grade("aro", F, len(pts) * 4, 26, mat, pai)
def cravo(p, r, mat, pai): return bola(p, r, mat, pai, .1, (1, 1, 1))
def moeda(c, giro, pai, r=.062, mat=None):
    p = vazio("moeda"); p.parent = pai; p.location = c; p.rotation_euler = giro; bpy.ops.mesh.primitive_cylinder_add(radius=r, depth=r * .20, vertices=26); o = bpy.context.object; o.data.materials.append(mat or OURO); o.parent = p; b = o.modifiers.new("b", "BEVEL"); b.width = r * .06; b.segments = 2
    for s in (-1, 1):
        bpy.ops.mesh.primitive_torus_add(major_radius=r * .84, minor_radius=r * .07, major_segments=26, minor_segments=6); t = bpy.context.object; t.data.materials.append(mat or OURO); t.parent = p; t.location = (0, 0, s * r * .10)
        q = caveira(p, (0, 0, s * r * .06), r * 1.15, (-s * math.pi / 2, 0, 0), mat or OURO); q.scale = (q.scale[0], q.scale[1] * .22, q.scale[2])      # relevo raso nas duas faces
    return p
def disco(c, giro, r, pai, mat):
    bpy.ops.mesh.primitive_cylinder_add(radius=r, depth=r * .22, vertices=20); o = bpy.context.object; o.data.materials.append(mat); o.parent = pai; o.location = c; o.rotation_euler = giro; b = o.modifiers.new("b", "BEVEL"); b.width = r * .07; b.segments = 2; return o
def gema(c, r, pai, i):
    bpy.ops.mesh.primitive_ico_sphere_add(radius=r, subdivisions=1); o = bpy.context.object; o.data.materials.append(GEMAS[i % 4]); o.parent = pai; o.location = c; o.rotation_euler = (R.random() * 3, R.random() * 3, R.random() * 3); o.scale = (1, 1, 1.25); return o
def tesouro(e, brilho):                                            # monte de moedas, pedras, taça e coroa
    grade("monte", lambda u, v: V(((u * 2 - 1) * (W2 - .06), (v * 2 - 1) * (D2 - .06), HC - .17 + .17 * (1 - (u * 2 - 1) ** 2) * (1 - (v * 2 - 1) ** 2) + .02 * noise.noise(V((u * 9, v * 9, 1))))), 40, 30, OUROV, e)
    for i in range(210):
        x, y = R.uniform(-1, 1), R.uniform(-1, 1); z = HC - .165 + .185 * (1 - x * x) * (1 - y * y) + R.random() * .02; disco((x * (W2 - .10), y * (D2 - .09), z), (R.gauss(0, .5), R.gauss(0, .5), 0), R.uniform(.042, .058), e, OURO if i % 4 else OUROV)
    for i in range(13): x, y = R.uniform(-.8, .8), R.uniform(-.9, .5); gema((x * (W2 - .1), y * (D2 - .1), HC - .12 + .19 * (1 - x * x) * (1 - y * y)), R.uniform(.024, .040), e, i)
    t = vazio("taca"); t.parent = e; t.location = (-.30, .06, HC + .02); t.rotation_euler = (.25, -.5, 0); tubo("taca", [V((0, 0, z)) for z in (0, .012, .05, .11, .14, .19, .26, .262, .20)], [.075, .070, .018, .016, .045, .085, .098, .086, .070], OURO, t, S=24, rug=.02)
    for i in range(5): a = i * 1.2566; gema((math.cos(a) * .092, math.sin(a) * .092, .205), .018, t, i)
    c = vazio("coroa"); c.parent = e; c.location = (.27, .02, HC + .06); c.rotation_euler = (-.32, .30, .3)
    grade("coroa", lambda u, v: V((math.cos(6.28319 * v) * (.115 + .018 * u), math.sin(6.28319 * v) * (.115 + .018 * u), u * (.075 + .085 * abs(math.cos(6.28319 * v * 3.5)) ** 2.2))), 14, 126, OURO, c)
    for i in range(7): a = i * .8976; gema((math.cos(a) * .122, math.sin(a) * .122, .036), .017, c, i)
    lz = bpy.data.lights.new("tes", "POINT"); lz.energy = 0; lz.color = brilho; lz.shadow_soft_size = .15; o = bpy.data.objects.new("tes", lz); sc.collection.objects.link(o); o.parent = e; o.location = (0, -.08, HC + .34); return lz
def meio(t, y0=D2, alto=.30, k=1.):                                # corte da tampa, da dobradiça (t=0) até a frente (t=1), já no eixo dela
    a = 3.14159 * t; return V((0, -D2 + math.cos(a) * D2 * k, math.sin(a) ** .8 * alto * k))
def tampa_tabuas(p, alto, mats, n=7):
    for i in range(n):
        t0, t1 = i / n + .006, (i + 1) / n - .006
        def F(u, v, t0=t0, t1=t1, i=i):
            a = 6.28319 * v; cx = .5 + .5 * math.copysign(abs(math.cos(a)) ** .35, math.cos(a)); d = .5 + .5 * math.copysign(abs(math.sin(a)) ** .35, math.sin(a)); q = meio(t0 + (t1 - t0) * cx, alto=alto, k=.86 + .14 * d); x = (u * 2 - 1) * (W2 + .015) 
            f = 1 if .012 < u < .988 else .02; c = meio((t0 + t1) / 2, alto=alto, k=.93); q = c + (q - c) * f; return V((x, q.y, q.z + noise.noise(V((x * 4, i * 3, v * 3))) * .010))
        grade("ripa", F, 70, 30, mats[i % len(mats)], p)
    for s in (-1, 1):                                               # lados da tampa
        def L(u, v, s=s): q = meio(v, alto=alto, k=.90); c = V((0, -D2, 0)); q = c + (q - c) * u; q.z = max(q.z, .004); return V((s * (W2 - .015 + .012 * (1 - u)), q.y, q.z))
        grade("lado", L, 20, 50, mats[0], p)
def corpo(e, mats, mz=.0):
    for lado, larg, giro, dist in ((0, W2, 0, D2), (1, D2, 1.5708, W2), (2, W2, 3.14159, D2), (3, D2, -1.5708, W2)):
        for i in range(3):
            h = HC / 3; c = V((math.sin(giro) * dist, -math.cos(giro) * dist, h * (i + .5) + mz)); o = caixa((0, 0, 0), (larg * 2 - .01, .055, h - .010), mats[(i + lado) % len(mats)], e, .010, (R.uniform(-.015, .015), 0, giro)); o.location = c
    caixa((0, 0, .03 + mz), (W2 * 2 - .02, D2 * 2 - .02, .05), mats[0], e); caixa((0, 0, HC - .30), (W2 * 2 - .06, D2 * 2 - .06, .02), FORRO, e)
def cantos(e, mat):
    for sx in (-1, 1):
        for sy in (-1, 1):
            x, y = sx * (W2 + .010), sy * (D2 + .010); tubo("quina", linha((x, y, -.01), (x, y, HC), 14), [.036 + .004 * math.sin(i * 1.7) for i in range(14)], mat, e, S=10, rug=.12); bola((x, y, .02), .058, mat, e, .15, (1, 1, .75))
    for z in (.045, HC - .03):
        for sy in (-1, 1): tubo("friso", linha((-W2, sy * (D2 + .024), z), (W2, sy * (D2 + .024), z), 20), [.021] * 20, mat, e, S=8, rug=.18)
        for sx in (-1, 1): tubo("friso", linha((sx * (W2 + .024), -D2, z), (sx * (W2 + .024), D2, z), 14), [.021] * 14, mat, e, S=8, rug=.18)
def fotos(nome, e, p, lz, forca, abre=1.9):
    for k in range(NQ):
        if QUAIS and k not in QUAIS: continue
        u = k / (NQ - 1); s = u * u * (3 - 2 * u); s = min(1.06, s * 1.10) if k < NQ - 1 else 1; p.rotation_euler = (-abre * s, 0, 0); lz.energy = forca * min(1, s * 1.6)
        sc.render.resolution_x, sc.render.resolution_y = LARG, ALT; mira(ZC, max(LARG, ALT) / PXM); sc.render.filepath = os.path.join(SAIDA, "%s_%02d.png" % (nome, k)); bpy.ops.render.render(write_still=True)
def tampa(e): p = vazio("tampa"); p.parent = e; p.location = (0, D2, HC + .005); return p

if tem("madeira"):
    R.seed(4); e = raiz(-36); e.scale = (1.12,) * 3; corpo(e, [TABV, TABV2]); cantos(e, FERRO); lz = tesouro(e, (1, .72, .30)); p = tampa(e); tampa_tabuas(p, .30, [TABV2, TABV])
    for x in (-.36, .36):
        aro(p, [meio(t / 22, alto=.30, k=1.03) for t in range(23)], .052, .018, FERRO).location.x = x
        for t in (.12, .30, .50, .70, .88): q = meio(t, alto=.30, k=1.07); cravo((x, q.y, q.z), .017, FERRO, p)
        caixa((x, -D2 - .032, HC / 2), (.105, .022, HC), FERRO, e, .006); [cravo((x, -D2 - .046, z), .017, FERRO, e) for z in (.09, .25, .40)]
    for s in (-1, 1):                                                # beirada da tampa
        aro(p, [meio(t / 22, alto=.30, k=1.02) for t in range(23)], .026, .022, FERRO).location.x = s * (W2 - .005)
    tubo("beira", linha((-W2, -D2 * 2 - .012, .012), (W2, -D2 * 2 - .012, .012), 20), [.024] * 20, FERRO, p, S=8, rug=.15)
    caixa((0, -D2 * 2 - .030, .0), (.20, .030, .17), FERRO, p, .010); caveira(p, (0, -D2 * 2 - .065, -.015), .185, (0, 0, 0), OSSO2)      # caveira de fecho
    for s in (-1, 1): tubo("argola", [V((s * (W2 + .05 + .045 * math.sin(i * .35)), -.12 + .24 * i / 9, .30 - .10 * math.sin(i * .35))) for i in range(10)], [.014] * 10, FERRO, e, S=8, rug=.1)
    for i in range(4): oss((-.62 + i * .05, -.50 - .05 * i, .03), (-.38 + i * .07, -.62 + .04 * i, .03), .022, e)
    caveira(e, (.62, -.50, .09), .19, (.1, .2, .5), OSSO2); [disco((R.uniform(-.3, .5), -.52 - R.random() * .14, .012), (R.gauss(0, .15), R.gauss(0, .15), 0), .050, e, OURO) for _ in range(7)]
    fotos("madeira", e, p, lz, 16)
if tem("ossos"):
    R.seed(8); e = raiz(-36); e.scale = (1.14,) * 3; corpo(e, [FERRON]); cantos(e, OUROV); lz = tesouro(e, (.80, .55, 1.0)); p = tampa(e); tampa_tabuas(p, .33, [FERRON])
    aro(p, [meio(t / 22, alto=.33, k=1.02) for t in range(23)], .030, .026, OUROV).location.x = -W2; aro(p, [meio(t / 22, alto=.33, k=1.02) for t in range(23)], .030, .026, OUROV).location.x = W2
    for i, x in enumerate((-.44, -.27, .27, .44)):                   # costelas que abraçam a tampa e fecham na frente
        P = curva([meio(t, alto=.33, k=1.10) + V((x * (1 - .10 * abs(t - .5)), 0, 0)) for t in (.03, .2, .4, .6, .8, .97)] + [V((x * .86, -D2 * 2 - .07, -.12)), V((x * .74, -D2 * 2 - .045, -.23))], 40)
        tubo("costela", P, [.040 * (1 - .55 * abs(k / 39 - .35)) * (max(.05, (39 - k) / 7) if k > 32 else 1) for k in range(len(P))], OSSO2, p, S=11, rug=.2)
    for i in range(9): q = meio(.10 + i * .10, alto=.33, k=1.09); bola((0, q.y, q.z), .060, OSSO2, p, .25, (1.25, .75, .75)); [ponta((s * .05, q.y, q.z), (s * .16, q.y, q.z + .015), .026, OSSO2, p) for s in (-1, 1)]      # espinha no meio
    c = caveira(p, (0, -D2 * 2 - .085, .02), .30, (.05, 0, 0), OSSO2)
    for s in (-1, 1):
        P = curva([(s * .10, -D2 * 2 - .05, .10), (s * .27, -D2 * 2 - .10, .17), (s * .37, -D2 * 2 - .12, .33), (s * .30, -D2 * 2 - .14, .46)], 24); tubo("chifre", P, [.043 * (1 - k / len(P)) ** .8 + .002 for k in range(len(P))], NEGRA, p, S=11, rug=.25)
        for y in (-1, 1): b = V((s * (W2 + .01), y * (D2 + .01), .10)); [ponta(b, b + V((s * (.10 + .05 * abs(j)) , y * .10 + j * .085, -.115)), .040, OSSO2, e, (s * .03, 0, .05), n=14, rug=.15) for j in (-1, 0, 1)]
        for j in range(3): P = curva([(s * (W2 + .03), .24 - j * .24, HC - .02), (s * (W2 + .10), .22 - j * .24, .30), (s * (W2 + .04), .18 - j * .24, .08)], 18); tubo("costela", P, [.026 * (1 - .8 * k / len(P)) + .003 for k in range(len(P))], OSSO2, e, S=9, rug=.2)
    for x in (-.40, -.20, .20, .40): caveira(e, (x, -D2 - .055, .17), .165, (0, 0, R.uniform(-.2, .2)), OSSO2)
    [disco((R.uniform(-.4, .5), -.56 - R.random() * .14, .012), (R.gauss(0, .15), R.gauss(0, .15), 0), .050, e, OURO) for _ in range(9)]
    fotos("ossos", e, p, lz, 18)
if tem("inferno"):
    R.seed(13); e = raiz(-36); e.scale = (1.08,) * 3; lz = tesouro(e, (1, .42, .14)); p = tampa(e)
    def casca(u, v):                                                  # corpo de rocha viva, mais gordo no meio
        a = 6.28319 * v; q = V((math.copysign(abs(math.cos(a)) ** .42, math.cos(a)), math.copysign(abs(math.sin(a)) ** .42, math.sin(a)), 0)); t = u * 1.5; dentro = t > 1; z = HC * min(t, 1) - max(0, t - 1) * .5; b = 1.0 + .10 * math.sin(min(t, 1) * 3.14) - (.13 if dentro else 0)
        w = V((q.x * W2 * b, q.y * D2 * b, z)); n = abs(noise.noise(w * 4.2)) * .075 + noise.noise(w * 11) * .02; return w + V((q.x, q.y, 0)) * (n if not dentro else 0)
    grade("casca", casca, 90, 190, NEGRA, e)
    def cupula(u, v):
        t = u; x = (v * 2 - 1); f = max(.0, 1 - abs(x) ** 5) ** .35; q = meio(t, alto=.40, k=1.06); q = V((x * W2 * 1.08, -D2 + (q.y + D2) * (.80 + .20 * f), q.z * (.28 + .72 * f))); n = abs(noise.noise(q * 4.2 + V((3, 0, 0)))) * .085 + noise.noise(q * 11) * .02; return q + V((0, (q.y + D2) * .6, 1)).normalized() * n
    grade("cupula", cupula, 90, 120, NEGRA, p); grade("ceu", lambda u, v: V(((v * 2 - 1) * W2 * .98, -D2 * 2 * u * 1.0, .035 + .10 * math.sin(3.14 * u) * (1 - (v * 2 - 1) ** 4))), 40, 40, FORRO, p)
    volta = [casca(.33, k / 600) for k in range(601)]; arco = [0]        # ângulo por comprimento: nos lados retos a racha não dá saltos
    for k in range(600): arco.append(arco[-1] + (volta[k + 1] - volta[k]).length)
    ang = lambda q: next(k for k in range(601) if arco[k] >= (q % 1) * arco[-1] - 1e-9) / 600
    for i in range(17):                                                # rachas em brasa que correm pela pedra
        s = R.random() * 9; P = []
        for k in range(12): z = .03 + k * .038; w = casca(min(.66, z / HC / 1.5), ang((i + .3) / 17 + .016 * math.sin(k * 1.1 + s) + .008 * math.sin(k * 2.7 + s))); P.append(w + V((w.x, w.y * 1.6, 0)).normalized() * .005)
        tubo("racha", P, [(.0085 * math.sin(3.14 * (k + .6) / 12.4) + .001) * (.35 + 1.0 * abs(math.sin(k * 2.3 + s))) for k in range(12)], BRASA, e, S=6, rug=.8)
    for i in range(9):
        s = R.random() * 9; P = [cupula(.08 + k * .075, .5 + (i - 4) * .105 + .030 * math.sin(k * 1.2 + s)) + V((0, 0, .004)) for k in range(12)]; tubo("racha", P, [(.0095 * math.sin(3.14 * (k + .6) / 12.4) + .001) * (.35 + 1.0 * abs(math.sin(k * 1.9 + s))) for k in range(12)], BRASA, p, S=6, rug=.8)
    for i in range(11):                                                # dentes: os de cima na tampa, os de baixo na caixa
        x = (i - 5) * .108; g = 1 + .55 * (abs(i - 5) in (3, 4)); ponta((x, -D2 * 2 - .035, .05), (x * 1.01, -D2 * 2 - .070, -.105 * g), .036, OSSO2, p, (0, -.018, 0), n=16, rug=.1)
        if i < 10: x += .054; ponta((x, -D2 - .035, HC - .05), (x, -D2 - .075, HC + .075 * (1 + .5 * (i in (1, 8)))), .032, OSSO2, e, (0, -.018, 0), n=16, rug=.1)
    for s in (-1, 1):
        for j in range(5): y = .26 - j * .13; ponta((s * (W2 + .02), -D2 + y, .05), (s * (W2 + .06), -D2 + y, -.085), .030, OSSO2, p, n=14, rug=.1)
        P = curva([(s * .40, -D2 * 1.1, .30), (s * .60, -D2 * 1.1, .46), (s * .75, -D2 * 1.25, .70), (s * .66, -D2 * 1.5, .92)], 34); tubo("chifre", P, [(.092 * (1 - k / len(P)) ** .75 + .002) * (1 + .07 * math.sin(k * 1.5)) for k in range(len(P))], NEGRA, p, S=16, rug=.2)
        P = curva([(s * .52, -D2 * .7, .26), (s * .67, -D2 * .6, .30), (s * .74, -D2 * .6, .43)], 22); tubo("chifre", P, [.055 * (1 - k / len(P)) ** .75 + .002 for k in range(len(P))], NEGRA, p, S=12, rug=.2)
        for y in (-1, 1): b = V((s * (W2 + .02), y * (D2 + .02), .13)); [ponta(b, b + V((s * (.15 + .04 * abs(j)), y * .15 + j * .11, -.14)), .058, NEGRA, e, (s * .04, 0, .07), n=16, rug=.25) for j in (-1, 0, 1)]
        bola((s * .20, -D2 * 1.93, .175), .062, BRASA, p, .02, (1.35, .6, .62)); [ponta((s * (.20 + d * .11), -D2 * 1.96, .235 - .02 * d), (s * (.20 - d * .02), -D2 * 2.10, .205), .040, NEGRA, p, (0, 0, .03), rug=.2) for d in (-1, 0, 1)]      # olhos em brasa sob a sobrancelha
    l2 = bpy.data.lights.new("frente", "POINT"); l2.energy = 9; l2.color = (1, .25, .08); l2.shadow_soft_size = .2; o = bpy.data.objects.new("frente", l2); sc.collection.objects.link(o); o.parent = e; o.location = (0, -1.0, .45)
    [disco((R.uniform(-.5, .5), -.62 - R.random() * .14, .012), (R.gauss(0, .15), R.gauss(0, .15), 0), .050, e, OURO) for _ in range(11)]
    fotos("inferno", e, p, lz, 26, 1.75)
if tem("moeda"):
    e = raiz(0); m = moeda((0, 0, .1), (0, 0, 0), e, .30)
    for k in range(8): m.rotation_euler = (1.35, 0, 0); e.rotation_euler = (0, 0, k * math.pi / 8 + .15); sc.render.resolution_x = sc.render.resolution_y = 72; mira(.1, 72 / PXM); sc.render.filepath = os.path.join(SAIDA, "moeda_%02d.png" % k); bpy.ops.render.render(write_still=True)
print("FEITO")
