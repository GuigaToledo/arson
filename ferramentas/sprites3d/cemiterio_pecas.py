# Cemitério Velho: os três altares do Necromancer (sangue, osso e sombra) e as covas, fechadas e abertas.
# Mesma câmera e escala de fazenda_pecas.py. Desenha pela CPU, para não disputar a placa de vídeo com o jogo aberto.
# uso: blender -b --factory-startup --python cemiterio_pecas.py -- <pasta> <grupo>[,<grupo>]      depois: python fazenda_pecas.py <pasta> <godot/assets/objetos>
import os
AQUI = os.path.dirname(os.path.abspath(__file__))
_f = open(os.path.join(AQUI, "fazenda_pecas.py"), encoding="utf-8").read(); exec(_f[:_f.index('if tem("cerca")')])
_i = fonte3.index("def curva("); exec(fonte3[_i:fonte3.index("def focinho(")])
sc.cycles.device = "CPU"; sc.render.threads_mode = "FIXED"; sc.render.threads = 8; sc.cycles.samples = 56
TERRA = pele("terra_cova", (.030, .018, .011), (.115, .070, .040), 5, .95, 1.0, .05)
MUSGO = pele("lapide_", (.050, .055, .045), (.215, .225, .200), 6, .9, 1.0, .02)
SANGUEV = fosco("sangue_vivo", (.17, .0, .003), .05, (.35, .0, .005), .10)
NEVOA = fosco("fenda_roxa", (.35, .08, .9), .4, (.36, .06, 1.0), 2.6)
VEIA = fosco("veia_viva", (.9, .02, .02), .3, (1, .02, .02), 3.2)
NEGRA = pele("negra", (.006, .003, .007), (.095, .012, .022), 6, .32, 1.0, .03, verniz=.6)
SOMBRIA = pele("sombria", (.008, .005, .014), (.075, .045, .115), 6, .30, 1.0, .03, verniz=.5)
def pontual(c, cor, forca, pai):
    d = bpy.data.lights.new("lg", "POINT"); d.energy = forca; d.color = cor; d.shadow_soft_size = .2; o = bpy.data.objects.new("lg", d); sc.collection.objects.link(o); o.parent = pai; o.location = c
def giro_(a, r, z, k=.8): return V((math.cos(a) * r, math.sin(a) * r * k, z))
def costela(e, z, r, abre, lado, mat=None, g=.030):              # costela curva que nasce na coluna, atrás, e fecha na frente
    P = [V((lado * math.sin(t * abre) * r, r * .55 * math.cos(t * abre), z - .10 * t * t - .05 * math.sin(t * 3))) for t in [i / 15 for i in range(16)]]
    return tubo("costela", P, [g * (1 - .62 * i / 15) for i in range(16)], mat or OSSO2, e, S=9, rug=.18)
def lapide(e, c, l, h, giro=(0, 0, 0), cruz=False, sem=0):
    p = vazio("lap"); p.parent = e; p.location = c; p.rotation_euler = giro
    def F(u, v):
        a = 6.28319 * v; q = V((math.copysign(abs(math.cos(a)) ** .35, math.cos(a)), math.copysign(abs(math.sin(a)) ** .35, math.sin(a)), 0)); w = l * (1 if u < .62 else math.sqrt(max(0, 1 - ((u - .62) / .385) ** 2)))
        b = V((q.x * w, q.y * .075 * (1 if u < .97 else .3), u * h)); lasca = -.05 * max(0, noise.noise(b * 4 + V((sem, 0, 0))) - .25); n = noise.noise(b * 6 + V((sem * 3, 0, 0))) * .022; return b + V((q.x, q.y, 0)) * (n + lasca * 2)
    grade("lapide", F, 60, 60, MUSGO, p)
    for (x0, z0), (x1, z1) in (((0, .30), (0, .74)), ((-l * .42, .60), (l * .42, .60))): tubo("talho", linha((x0, -.078, h * z0), (x1, -.078, h * z1), 9), [.020] * 9, FERRO, p, S=7, rug=.4)
    for k in range(2): tubo("risco", linha((-l * .5, -.080, h * (.22 - .08 * k)), (l * .5, -.080, h * (.215 - .08 * k)), 9), [.008] * 9, FERRO, p, S=5, rug=.5)
    return p
def mao(e, c, k, giro=0., mat=None):                             # mão de osso que rasga a terra
    p = vazio("mao"); p.parent = e; p.location = c; p.rotation_euler = (0, 0, giro); p.scale = (k, k, k); oss((-.03, .02, -.3), (-.02, 0, .18), .045, p, mat); oss((.05, .02, -.3), (.04, 0, .18), .038, p, mat); bola((.01, 0, .24), .085, mat or OSSO2, p, .3, (1, .6, .8))
    for i in range(5):
        x = (i - 2) * .055; a = V((x * .8, 0, .27)); b = V((x * 1.9, -.05, .43 - abs(i - 2) * .03)); d = V((x * 2.3, -.17, .50 - abs(i - 2) * .05)); f = V((x * 2.2, -.24, .40 - abs(i - 2) * .05)); oss(a, b, .022, p, mat); oss(b, d, .019, p, mat); ponta(d, f, .019, mat or OSSO2, p)
def monte(e, l, c, h, sem, mat=TERRA, buraco=0.):                 # montinho de terra solta (com o buraco no meio, se pedir)
    def F(u, v):
        a = 6.28319 * v; r = u; on = 1 + .10 * math.sin(a * 5 + sem) + .06 * math.sin(a * 11 + sem * 2); x, y = math.cos(a) * r * l * on, math.sin(a) * r * c * on
        z = h * (1 - r * r) if not buraco else (h * math.exp(-((r - .74) / .17) ** 2) - buraco * max(0, 1 - (r / .60) ** 4)); z += (noise.noise(V((x * 5, y * 5, sem))) * .055 + noise.noise(V((x * 14, y * 14, sem))) * .025) * min(1, (1 - r) * 6 + .15); return V((x, y, z - .01 - .03 * (r > .985)))
    grade("terra", F, 60, 120, mat, e)
    for k in range(26): a = k * 2.4 + sem; r = .78 + .25 * R.random(); bola((math.cos(a) * r * l, math.sin(a) * r * c, .015), .016 + .035 * R.random() ** 2, mat if k % 4 else PEDRA, e, .6, (1.2, 1, .8))

if tem("sangue"):                                                  # pia de carne e crânios que transborda sangue
    R.seed(5); e = raiz(-14)
    for i in range(9): a = i * .698; caveira(e, giro_(a, .30, .20 + .05 * (i % 2)), .26, (R.uniform(-.3, .3), R.uniform(-.3, .3), a + 1.57), OSSO2)
    for i in range(7): a = i * .8976 + .3; caveira(e, giro_(a, .235, .50 + .05 * (i % 2)), .23, (R.uniform(-.3, .3), R.uniform(-.3, .3), a + 1.57), OSSO2)
    grade("miolo", lambda u, v: V((math.cos(6.28319 * v) * (.24 - .07 * math.sin(u * 3.1)), math.sin(6.28319 * v) * (.20 - .06 * math.sin(u * 3.1)), u * .92)) * 1.0, 30, 40, CARNE, e)
    def pia(u, v):                                                 # taça irregular: por fora até a borda, depois por dentro
        a = 6.28319 * v; borda = .03 * math.sin(a * 6) + .02 * math.sin(a * 11 + 1); t = u * 2
        r, z = (.20 + .34 * t ** .6, .78 + .34 * t + borda * t) if t < 1 else (.54 - .34 * (t - 1), 1.12 + borda * (2 - t) - .20 * (t - 1) ** .5)
        p = V((math.cos(a) * r, math.sin(a) * r * .86, z)); return p + V((math.cos(a), math.sin(a), 0)) * noise.noise(p * 7) * .035
    grade("pia", pia, 60, 90, PEDRA, e)
    grade("poca", lambda u, v: V((math.cos(6.28319 * v) * .475 * u, math.sin(6.28319 * v) * .41 * u, 1.075 + .012 * math.sin(u * 22) * (1 - u))), 40, 60, SANGUEV, e)
    for i in range(11):                                            # escorridos grossos pela borda
        a = i * .571 + .2 * R.random(); n = .22 + .50 * R.random(); P = [giro_(a, .47, 1.10, .86), giro_(a, .555, 1.13, .86), giro_(a, .572, 1.05, .86), giro_(a, .50, 1.10 - n * .5, .86), giro_(a, .42, 1.10 - n, .86)]
        P = curva(P, 24); tubo("fio_sangue", P, [.022 + .012 * math.sin(k * .5 + i) + (.020 if k > len(P) - 5 else 0) for k in range(len(P))], SANGUEV, e, S=9, rug=.2)
    for i in range(6):                                             # chifres em volta da taça
        a = i * 1.0472 + .52; b = giro_(a, .50, 1.02, .86); ponta(b, giro_(a, .70, 1.66 - .16 * (i % 2), .86), .066, NEGRA, e, giro_(a, .16, 0), n=20, rug=.2)
    caveira(e, (0, -.10, 1.36), .34, (.25, 0, .15), OSSO2)
    for s in (-1, 1): ponta((s * .13, .02, 1.50), (s * .46, .05, 1.92), .058, NEGRA, e, (s * .13, 0, -.05), n=22, rug=.2)
    for i in range(5): a = -.5 - i * .5; tubo("veia", [giro_(a + .16 * math.sin(k * .55 + i), .33 + .02 * math.sin(k), .05 + k * .062) for k in range(14)], [.012] * 14, VEIA, e, S=6, rug=.4)
    monte(e, .74, .62, .10, 3, PEDRA); grade("poca_chao", lambda u, v: V((.10 + math.cos(6.28319 * v) * .60 * u * (1 + .22 * math.sin(6.28319 * v * 3)), -.36 + math.sin(6.28319 * v) * .24 * u, .085 + .01 * (1 - u))), 20, 60, SANGUEV, e)
    vela((-.60, -.36, .04), .20, e); vela((-.70, -.22, .02), .12, e); vela((.64, -.34, .03), .16, e); pontual((0, -.75, 1.5), (1, .06, .05), 20, e)
    foto2("runa_sangue", 190, 280, 1.02); some(e)
if tem("osso"):                                                    # obelisco feito de uma coluna gigante com costelas, caveira de chifres no alto
    R.seed(9); e = raiz(-14)
    for i in range(13):                                            # vértebras empilhadas, com as asas de cada uma
        z = .16 + i * .118; x = .05 * math.sin(i * .5); k = 1 - i * .030; bola((x, .06, z), .125 * k, OSSO2, e, .25, (1.15, .95, .52)); ponta((x, .12, z), (x, .34 * k, z - .06), .055 * k, OSSO2, e)
        for s in (-1, 1): ponta((x + s * .09, .07, z), (x + s * .30 * k, .10, z + .05), .045 * k, OSSO2, e, (0, 0, .03))
    for i in range(6):
        z = 1.40 - i * .165; r = .34 + .055 * i
        for s in (-1, 1): costela(e, z, r, 2.55 - .10 * i, s, g=.034)
    caveira(e, (.03, -.10, 1.72), .46, (.12, 0, .12), OSSO2)
    for s in (-1, 1):
        P = curva([(s * .17, .02, 1.86), (s * .42, .04, 1.98), (s * .60, 0, 2.18), (s * .52, -.06, 2.42)], 26); tubo("chifre", P, [.072 * (1 - k / len(P)) ** .8 + .003 for k in range(len(P))], OSSO2, e, S=12, rug=.25)
        P = curva([(s * .19, -.02, 1.76), (s * .40, -.10, 1.72), (s * .46, -.22, 1.58)], 18); tubo("chifre", P, [.045 * (1 - k / len(P)) ** .8 + .003 for k in range(len(P))], OSSO2, e, S=10, rug=.25)
    ALMA = fosco("alma", (.10, .50, .28), .4, (.12, .75, .36), 1.0)
    for k in range(3): tubo("alma", [V((math.cos(k * 2.1 + j * .5) * .10 * (1 - j / 20), -.05 + math.sin(k * 2.1 + j * .5) * .08, .74 + j * .034 + .03 * k)) for j in range(16)], [.062 * (1 - j / 16) ** .8 + .004 for j in range(16)], ALMA, e, S=10, rug=.4)
    None; pontual((0, -.45, 1.0), (.5, 1, .7), 16, e)      # alma presa entre as costelas
    for i in range(26): a = i * 2.39; r = .30 + .36 * math.sqrt(R.random()); c = giro_(a, r, .05 + .12 * max(0, .62 - r)); d = V((R.uniform(-1, 1), R.uniform(-1, 1), R.uniform(-.25, .45))).normalized() * .15; oss(c - d, c + d, .026, e)
    for x, y, z, k, g in ((-.46, -.34, .13, .27, -.4), (.48, -.30, .12, .25, .5), (.02, -.50, .12, .27, .1), (-.22, -.44, .30, .22, -.2), (.27, -.40, .27, .22, .4)): caveira(e, (x, y, z), k, (R.uniform(-.2, .3), R.uniform(-.3, .3), g), OSSO2)
    monte(e, .72, .60, .11, 8); vela((-.62, -.30, .03), .16, e); vela((.66, -.20, .03), .20, e); vela((.58, -.36, .03), .11, e)
    foto2("runa_osso", 190, 300, 1.16); some(e)
if tem("sombra"):                                                  # monólito negro rasgado ao meio, com garras de pedra segurando a fenda
    R.seed(12); e = raiz(-14)
    for s in (-1, 1):
        def F(u, v):
            z = u * (2.12 if s < 0 else 1.86); a = 6.28319 * v; q = V((math.copysign(abs(math.cos(a)) ** .6, math.cos(a)), math.copysign(abs(math.sin(a)) ** .6, math.sin(a)), 0)); w = .175 * (1 - u ** 2.6) + .012; x = s * (.165 + .10 * math.sin(u * 3.0) + .05 * u) + s * .06 * math.sin(u * 9)
            p = V((x + q.x * w, q.y * .20 * (1 - .75 * u), z)); return p + V((q.x, q.y, 0)) * (noise.noise(p * 4 + V((s * 5, 0, 0))) * .055 + abs(noise.noise(p * 9)) * .03)
        grade("lasca", F, 90, 60, SOMBRIA, e)
    P = [V((.045 * math.sin(k * .7), -.01, .28 + k * .062)) for k in range(24)]; tubo("fenda", P, [.052 * math.sin(3.14159 * (k + .5) / 24) ** .6 + .006 for k in range(24)], NEVOA, e, S=10, rug=.8)
    for i in range(9):                                             # raios finos que saem da fenda
        a = V((.02, -.05, .45 + .15 * i)); s = -1 if i % 2 else 1; tubo("racha", [a + V((s * (.045 * k + .02 * math.sin(k * 2 + i)), -.155 - .012 * math.sin(k), .03 * math.sin(k * 1.7 + i))) for k in range(7)], [.013 * (1 - k / 7) + .002 for k in range(7)], NEVOA, e, S=6, rug=.5)
    for i in range(12):                                            # garras que sobem do chão e fecham na pedra
        a = i * .5236 + .2; h = .62 + .42 * R.random(); b = giro_(a, .56, -.02); t = giro_(a, .25 + .06 * R.random(), h); ponta(b, t, .070, SOMBRIA, e, giro_(a, .20, .05), n=22, rug=.35)
    for i in range(7): a = -.35 - i * .42; ponta(giro_(a, .62, 0), giro_(a, .86, .30 + .16 * R.random()), .052, SOMBRIA, e, (0, 0, .05), n=14, rug=.35)
    for i in range(5): c = V((R.uniform(-.34, .34), -.18 - .12 * R.random(), 1.75 + .11 * i)); ponta(c, c + V((.02, 0, .15)), .034, SOMBRIA, e, rug=.5); ponta(c, c - V((.01, 0, .09)), .034, SOMBRIA, e, rug=.5)      # lascas soltas no ar
    caveira(e, (-.42, -.42, .13), .25, (.1, .2, -.4), SOMBRIA); caveira(e, (.44, -.40, .12), .23, (0, -.2, .5), SOMBRIA)
    monte(e, .74, .62, .09, 6, SOMBRIA); pontual((0, -.60, 1.1), (.50, .16, 1), 26, e); pontual((0, .5, 1.3), (.45, .12, 1), 14, e)
    foto2("runa_sombra", 190, 290, 1.08); some(e)
if tem("covas"):
    for n, sem in (("cova", 2), ("cova2", 7), ("cova3", 11)):      # montinho com lápide torta; alguma coisa já quer sair
        R.seed(20 + sem); e = raiz(-45); monte(e, .50, .86, .20, sem); lapide(e, (.02, .92, -.03), .34 if sem != 7 else .27, .92 if sem != 11 else .74, (R.uniform(-.16, .04), R.uniform(-.13, .13), R.uniform(-.1, .1)), sem=sem)
        if sem == 2: mao(e, (.12, -.30, .10), 1.35, .3)
        if sem == 7: caveira(e, (-.16, -.30, .20), .23, (-.4, .4, .5), OSSO2); oss((.10, -.45, .16), (.36, -.30, .13), .026, e)
        if sem == 11: vela((-.32, .70, .06), .14, e); vela((-.22, .66, .06), .09, e); oss((-.05, -.30, .19), (.25, -.42, .15), .026, e); oss((-.02, -.42, .17), (.20, -.22, .20), .024, e)
        foto2(n, 220, 210, .36); some(e)
    R.seed(40); e = raiz(-45)                                       # cova aberta: buraco escuro, tampa do caixão quebrada, terra jogada em volta
    monte(e, .74, 1.10, .20, 5, TERRA, .62); FUNDO = fosco("fundo", (.004, .003, .003), 1.0); grade("fundo", lambda u, v: V((math.cos(6.28319 * v) * .44 * u, math.sin(6.28319 * v) * .68 * u, -.30)), 6, 40, FUNDO, e)
    lapide(e, (.04, 1.12, -.02), .32, .86, (-.22, .16, .1), sem=4)
    for i in range(4): caixa((.52 + i * .085, -.16 + .06 * i, .27 + .055 * i), (.105, 1.10 - .13 * i, .032), TABUA, e, .008, (.05 * i - .06, -.62, .20 + .05 * i))
    for a, b in (((-.52, -.55, .17), (-.30, -.78, .16)), ((-.60, .20, .16), (-.66, .46, .15))): oss(a, b, .026, e)
    m = bpy.data.materials.new("esconde"); m.use_nodes = True; nt = m.node_tree; h = nt.nodes.new("ShaderNodeHoldout"); nt.links.new(h.outputs[0], next(x for x in nt.nodes if x.type == "OUTPUT_MATERIAL").inputs[0])
    grade("esconde", lambda u, v: V((math.cos(6.28319 * v) * (.52 + 2.5 * u), math.sin(6.28319 * v) * (.78 + 2.5 * u), -.012)), 4, 60, m, e)      # o chão tapa o lado de fora do buraco
    foto2("cova_aberta", 270, 240, .30); some(e)
