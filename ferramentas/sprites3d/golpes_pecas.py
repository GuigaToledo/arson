# Peças 3D dos golpes dos chefes e dos monstros: pilares que rompem o chão (rocha, gelo, cristal, obsidiana, espinheiro, lâminas)
# e as peças soltas (engrenagem, bomba, caveira, ponteiro, flecha, lança, faca, pedra). Mesma luz e materiais de fazenda_pecas.py.
# uso: blender -b --factory-startup --python golpes_pecas.py -- <pasta> <grupo>[,<grupo>]     depois: python golpes_pecas.py <pasta> <godot/assets/vf/magia>
import sys, os
CW, CH, CS = 320, 560, 192
FILAS = ["rocha", "gelo", "cristal", "obsidiana", "espinheiro", "lamina"]
SOLTAS = ["engrenagem", "bomba", "caveira", "ponteiro", "flecha", "lanca", "faca", "teia"]
try:
    import bpy
except ImportError:
    from PIL import Image
    src, dst = sys.argv[1:3]
    f = Image.new("RGBA", (CW * 8, CH * 3))
    for i, n in enumerate(FILAS):
        for k in range(4):
            p = os.path.join(src, "%s%d.png" % (n, k))
            if os.path.exists(p): f.paste(Image.open(p), (((i % 2) * 4 + k) * CW, (i // 2) * CH))
    f.save(os.path.join(dst, "golpes_pilares.webp"), quality=90, method=6)
    f = Image.new("RGBA", (CS * 4, CS * 2))
    for i, n in enumerate(SOLTAS):
        p = os.path.join(src, n + ".png")
        if os.path.exists(p): f.paste(Image.open(p), ((i % 4) * CS, (i // 4) * CS))
    f.save(os.path.join(dst, "golpes_soltas.webp"), quality=92, method=6); sys.exit()
_f = open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "fazenda_pecas.py"), encoding="utf-8").read()
exec(_f[:_f.index('if tem("cerca")')])
if os.environ.get("SO_CPU"): sc.cycles.device = "CPU"; sc.render.threads_mode = "FIXED"; sc.render.threads = 8          # com o jogo aberto a placa de vídeo é dele
P2 = 196.0                                                          # px por metro: o dobro das outras peças, os pilares ficam grandes na tela
def luzp(e, cor, onde, tam=.4):
    d = bpy.data.lights.new("lp", "AREA"); d.energy = e; d.color = cor; d.size = tam; o = bpy.data.objects.new("lp", d); sc.collection.objects.link(o); o.location = onde; o.rotation_euler = (V((0, 0, .6)) - V(onde)).to_track_quat("-Z", "Y").to_euler(); return o
def foto3(nome, larg, alt, zc, ppm=P2):
    sc.render.resolution_x, sc.render.resolution_y = larg, alt; mira(zc, max(larg, alt) / ppm); sc.render.filepath = os.path.join(SAIDA, nome + ".png"); bpy.ops.render.render(write_still=True)
def pedra_rachada(nome, c0, c1, esc, fenda, forca):
    """rocha de placas: cor por camada e por placa, fendas pretas e fundas com brasa lá dentro perto do chão"""
    m = pele(nome, c0, c1, 5.5, .96, 1.0, .035); t = m.node_tree; l = t.links; b = no(m); N = t.nodes; co = N.new("ShaderNodeTexCoord"); base = b.inputs["Base Color"].links[0].from_socket
    ru = N.new("ShaderNodeTexNoise"); ru.inputs["Scale"].default_value = 4; ru.inputs["Detail"].default_value = 5; l.new(co.outputs["Object"], ru.inputs["Vector"]); so = N.new("ShaderNodeVectorMath"); so.operation = "MULTIPLY_ADD"; so.inputs[1].default_value = (.22, .22, .22); l.new(next(o for o in ru.outputs if o.type == "RGBA"), so.inputs[0]); l.new(co.outputs["Object"], so.inputs[2])
    v = N.new("ShaderNodeTexVoronoi"); v.feature = "DISTANCE_TO_EDGE"; v.inputs["Scale"].default_value = esc; l.new(so.outputs[0], v.inputs["Vector"]); f = N.new("ShaderNodeMapRange"); f.inputs[1].default_value = .012; f.inputs[2].default_value = .060; l.new(v.outputs["Distance"], f.inputs[0])
    v2 = N.new("ShaderNodeTexVoronoi"); v2.inputs["Scale"].default_value = esc; l.new(so.outputs[0], v2.inputs["Vector"]); hs = N.new("ShaderNodeSeparateColor"); l.new(v2.outputs["Color"], hs.inputs[0]); mr = N.new("ShaderNodeMapRange"); mr.inputs[3].default_value = .42; mr.inputs[4].default_value = 1.35; l.new(hs.outputs[0], mr.inputs[0])
    ge = N.new("ShaderNodeNewGeometry"); sp = N.new("ShaderNodeSeparateXYZ"); l.new(ge.outputs["Position"], sp.inputs[0]); w = N.new("ShaderNodeTexNoise"); w.noise_dimensions = "1D" if "1D" in [i.identifier for i in w.bl_rna.properties["noise_dimensions"].enum_items] else "3D"; w.inputs["Scale"].default_value = 9; l.new(sp.outputs[2], w.inputs["W"]) if "W" in w.inputs else None
    es = N.new("ShaderNodeMapRange"); es.inputs[1].default_value = .35; es.inputs[2].default_value = .65; es.inputs[3].default_value = .62; es.inputs[4].default_value = 1.2; l.new(w.outputs[0], es.inputs[0]); mu = N.new("ShaderNodeMath"); mu.operation = "MULTIPLY"; l.new(mr.outputs[0], mu.inputs[0]); l.new(es.outputs[0], mu.inputs[1]); m2 = N.new("ShaderNodeMath"); m2.operation = "MULTIPLY"; l.new(mu.outputs[0], m2.inputs[0]); l.new(f.outputs[0], m2.inputs[1])
    vm = N.new("ShaderNodeVectorMath"); vm.operation = "SCALE"; l.new(base, vm.inputs[0]); l.new(m2.outputs[0], next(i for i in vm.inputs if i.name == "Scale")); l.new(vm.outputs[0], b.inputs["Base Color"])
    bp = N.new("ShaderNodeBump"); bp.inputs["Strength"].default_value = 1; bp.inputs["Distance"].default_value = .06; l.new(f.outputs[0], bp.inputs["Height"]); l.new(b.inputs["Normal"].links[0].from_socket, bp.inputs["Normal"]); l.new(bp.outputs[0], b.inputs["Normal"])
    al = N.new("ShaderNodeMapRange"); al.inputs[1].default_value = .85; al.inputs[2].default_value = .05; l.new(sp.outputs[2], al.inputs[0]); iv = N.new("ShaderNodeMath"); iv.operation = "SUBTRACT"; iv.inputs[0].default_value = 1; l.new(f.outputs[0], iv.inputs[1]); fo = N.new("ShaderNodeMath"); fo.operation = "MULTIPLY"; l.new(iv.outputs[0], fo.inputs[0]); l.new(al.outputs[0], fo.inputs[1]); fx = N.new("ShaderNodeMath"); fx.operation = "MULTIPLY"; fx.inputs[1].default_value = forca; l.new(fo.outputs[0], fx.inputs[0])
    b.inputs["Emission Color"].default_value = (*fenda, 1); l.new(fx.outputs[0], b.inputs["Emission Strength"]); return m
ROCHA = pedra_rachada("rocha", (.060, .048, .040), (.36, .295, .235), 4.6, (1, .17, .02), 2.2)
ROCHA2 = pele("rocha2", (.022, .016, .013), (.17, .120, .084), 6.0, .95, 1.0, .045)
GELO = pele("gelo", (.050, .20, .48), (.62, .86, 1.0), 2.6, .12, .55, .018, verniz=1.0)
CRIS = pele("cris", (.36, .36, .40), (.96, .96, 1.0), 3.2, .10, .5, .014, verniz=1.0)
OBSI = pele("obsi", (.004, .003, .008), (.034, .020, .055), 4.5, .14, .9, .030, verniz=1.0)
ESPI = pele("espi", (.022, .014, .010), (.120, .072, .040), 8.0, .80, 1.0, .022)
FERR = pele("ferr", (.050, .030, .022), (.20, .175, .165), 9.0, .34, .8, .008, metal=.75, verniz=.3, p0=.30, p1=.55)
SANG = pele("sang", (.050, .001, .002), (.26, .010, .012), 5.0, .22, .5, .010, verniz=.8)
def lasca(base, topo, r, mat, pai, lados=6, sem=0, degraus=.0, ponta_=.30, torce=.3, rugoso=.10):
    """pedra comprida de faces planas: quina marcada, degraus onde a rocha quebrou e ponta cortada de lado"""
    base, topo = V(base), V(topo); eixo = topo - base; L = eixo.length; q = eixo.normalized().to_track_quat("Z", "Y"); rr = random.Random(sem * 7 + 3)
    cortes = [rr.uniform(.72, 1.12) for _ in range(lados)]; alt = [rr.uniform(.0, 1.0) for _ in range(lados)]; esc = sorted(rr.uniform(.12, .92) for _ in range(7)); quanto = [rr.uniform(.03, .12) * degraus for _ in range(7)]
    def F(u, v):
        a = 6.28319 * v; s = (a + torce * u) / 6.28319 * lados; i = int(s) % lados; w = s - int(s)
        face = math.cos(math.pi / lados) / math.cos((w - .5) * 2 * math.pi / lados)
        cresce = cortes[i] * (1 - w) + cortes[(i + 1) % lados] * w; k = 1 - .34 * u
        for e_, d_ in zip(esc, quanto):
            if u > e_ + .05 * math.sin(a * 2 + e_ * 40): k -= d_
        ini = 1 - ponta_ * (.55 + .45 * alt[i] * (1 - w) + .45 * alt[(i + 1) % lados] * w)
        if u > ini: k *= max(.02, 1 - (u - ini) / max(.02, 1 - ini)) ** .9
        rad = r * face * cresce * max(.02, k); p = V((math.cos(a) * rad, math.sin(a) * rad, u * L)); n = noise.noise(p * 5.5 + V((sem, 0, 0))) * .7 + noise.noise(p * 14 + V((0, sem, 0))) * .3
        if degraus:
            d_, pt = noise.voronoi(V((p.x * 5.2, p.y * 5.2, p.z * 3.4 + sem))); n = n * .35 + (noise.cell(pt[0] * 7.3 + V((sem, 1, 2))) - .5) * 1.5 * min(1, (d_[1] - d_[0]) * 7) - .55 * max(0, 1 - (d_[1] - d_[0]) * 9)
        rad *= 1 + rugoso * n * (1.6 if degraus else 1); return base + q @ V((math.cos(a) * rad, math.sin(a) * rad, u * L))
    o = grade("lasca", F, (150 if degraus and L > .6 else 90), (130 if degraus and L > .6 else 72), mat, pai)
    return o
def entulho(pai, mat, n, r, tam, sem):
    rr = random.Random(sem)
    for i in range(n):
        a = rr.random() * 6.28; d = r * (.55 + .55 * rr.random()); t = tam * (.45 + .8 * rr.random()); b = V((math.cos(a) * d, math.sin(a) * d * .85, t * .25)); lasca(b - V((rr.uniform(-1, 1) * t, rr.uniform(-1, 1) * t, .0)), b + V((rr.uniform(-1, 1) * t, rr.uniform(-1, 1) * t, t * .9)), t * .75, mat, pai, 5, sem * 31 + i, .6, .55, .2, .22)
def pilar(nome, k, mat, alturas, raio, lados, abre, deg, rug, entu=None, ponta_=.3):
    e = raiz(-45 + k * 90); rr = random.Random(k * 13 + 5); H = alturas[k]
    lasca((0, 0, -.12), (rr.uniform(-.10, .10), rr.uniform(-.06, .06), H), raio, mat, e, lados, k * 11 + 1, deg, ponta_, .35, rug)
    m = 4 + k % 2 * 2
    for i in range(m):
        a = 6.28319 * (i + .35 * rr.random()) / m; d = raio * (.75 + .5 * rr.random()); h = H * (.28 + .38 * rr.random()); o = V((math.cos(a) * d, math.sin(a) * d, -.10)); lasca(o, o + V((math.cos(a) * h * abre, math.sin(a) * h * abre, h)), raio * (.42 + .28 * rr.random()), mat, e, lados, k * 11 + i + 2, deg, ponta_ * 1.2, .3, rug)
    if entu is not None: entulho(e, entu, 13, raio * 2.1, .085, k + 3)
    foto3("%s%d" % (nome, k), CW, CH, 1.10); some(e)
if tem("rocha"):
    ls = [luzp(9, (1, .34, .08), (0, -1.2, -.05), .7), luzp(34, (1, .80, .62), (-1.6, -.8, 2.8), .4), luzp(26, (.45, .55, 1), (1.6, 1.2, 1.4), .5)]
    for k in range(4): pilar("rocha", k, ROCHA, (2.30, 1.95, 2.15, 1.65), .34, 6, .34, 1.0, .17, ROCHA2, .30)
    for l in ls: bpy.data.objects.remove(l)
if tem("gelo"):
    ls = [luzp(40, (.55, .80, 1), (1.2, 1.4, 1.2), .8), luzp(18, (.3, .6, 1), (0, -1.2, .1), .6)]
    for k in range(4): pilar("gelo", k, GELO, (2.30, 1.85, 2.10, 1.60), .22, 6, .42, 0, .035, GELO, .24)
    for l in ls: bpy.data.objects.remove(l)
if tem("cristal"):
    ls = [luzp(40, (1, 1, 1), (1.2, 1.4, 1.2), .8), luzp(14, (1, 1, 1), (0, -1.2, .1), .6)]
    for k in range(4): pilar("cristal", k, CRIS, (2.25, 1.80, 2.05, 1.55), .20, 6, .50, 0, .02, CRIS, .20)
    for l in ls: bpy.data.objects.remove(l)
if tem("obsidiana"):
    ls = [luzp(70, (.62, .25, 1), (1.3, 1.5, 1.4), .8), luzp(46, (1, .10, .16), (-1.4, .8, .5), .6), luzp(20, (.6, .3, 1), (0, -1.4, .1), .6)]
    for k in range(4): pilar("obsidiana", k, OBSI, (2.35, 1.95, 2.15, 1.65), .19, 5, .46, .5, .10, OBSI, .55)
    for l in ls: bpy.data.objects.remove(l)
if tem("espinheiro"):
    ls = [luzp(34, (.9, .25, .18), (1.3, 1.5, 1.2), .8)]
    for k in range(4):
        e = raiz(-45 + k * 90); rr = random.Random(k * 5 + 2)
        for i in range(5 + k % 2):
            a = 6.28319 * (i + .4 * rr.random()) / (5 + k % 2); H = rr.uniform(1.1, 2.2) * (1 if i else 1.05); o = V((math.cos(a) * .16, math.sin(a) * .16, -.1)); P = [o + V((math.cos(a + .9 * u * u * (1 if i % 2 else -1)) * H * .22 * math.sin(u * 2.3), math.sin(a + .9 * u) * H * .22 * math.sin(u * 2.3), H * math.sin(u * 1.75) * .98)) for u in [j / 39 for j in range(40)]]
            g = rr.uniform(.055, .085); tubo("ramo", P, [g * (1 - .88 * j / 39) + .004 for j in range(40)], ESPI, e, S=16, rug=.34)
            for j in range(3, 37, 2): d = V((math.cos(j * 2.4), math.sin(j * 2.4), .35 + .3 * rr.random())); ponta(P[j], P[j] + d.normalized() * (.10 + .10 * rr.random()) * (1 - .4 * j / 39), .020, ESPI, e)
            ponta(P[-1], P[-1] + (P[-1] - P[-3]).normalized() * .16, .014, SANG, e)
        entulho(e, ROCHA2, 10, .44, .075, k + 8); foto3("espinheiro%d" % k, CW, CH, 1.10); some(e)
    for l in ls: bpy.data.objects.remove(l)
if tem("lamina"):
    ls = [luzp(44, (1, .45, .25), (1.3, 1.5, 1.4), .8), luzp(22, (.6, .7, 1), (-1.5, -.6, 1.6), .5)]
    for k in range(4):
        e = raiz(-45 + k * 40); rr = random.Random(k + 21)
        for i in range(3 + k % 2):
            H = (2.2, 1.5, 1.7, 1.2)[i] * rr.uniform(.9, 1.05); x = (0, -.36, .34, .05)[i]; y = (0, .10, -.08, -.3)[i]; inc = (rr.uniform(-.08, .08), -.32, .34, .1)[i]; g = rr.uniform(-.6, .6); L = .19 if i == 0 else .14
            def B(u, v, H=H, x=x, y=y, inc=inc, g=g, L=L, s=i + k * 5):
                a = 6.28319 * v; larg = L * (1 + .25 * math.sin(u * 5 + s)) * (1 - max(0, (u - .62) / .38) ** 1.5 * .98); den = .05 * max(0, math.sin(u * 46 + s)) ** 6 + .02 * noise.noise(V((u * 20, s, 0)))
                c = math.cos(a); X = c * (larg - (den if c < -.6 else 0)) - .16 * max(0, u - .45) ** 1.6; Y = math.sin(a) * .030 * (1 - .7 * u); p = V((X * math.cos(g) - Y * math.sin(g), X * math.sin(g) + Y * math.cos(g), u * H - .1)); return V((x + p.x + inc * p.z, y + p.y, p.z))
            grade("lamina", B, 150, 40, FERR, e, None)
            for q in range(3): u = rr.uniform(.35, .8); tubo("sangue", [V(B(u - j * .03, .25 if g > 0 else .75)) + V((0, -.012, 0)) for j in range(9)], [.018 * (1 - j / 10) + .003 for j in range(9)], SANG, e, S=8, rug=.2)
        entulho(e, ROCHA2, 13, .50, .085, k + 14); foto3("lamina%d" % k, CW, CH, 1.10); some(e)
    for l in ls: bpy.data.objects.remove(l)
if tem("soltas"):
    def de_frente(): cam.rotation_euler = (math.radians(90), 0, 0); cam.location = V((0, -8, 0))
    def foto4(nome, ppm):
        sc.render.resolution_x = sc.render.resolution_y = CS; mira(0, CS / ppm); de_frente(); sc.render.filepath = os.path.join(SAIDA, nome + ".png"); bpy.ops.render.render(write_still=True)
    LAT = pele("latao", (.16, .080, .018), (.62, .40, .13), 7, .30, .8, .010, verniz=.4)
    luzp(20, (1, .7, .45), (-1.2, -1.6, 1.2), .5)
    e = raiz(0); N = 12                                                                    # engrenagem gasta
    def G(u, v):
        a = 6.28319 * v; d = max(0, min(1, (math.sin(a * N) + .35) * 3)); R_ = .34 + .085 * d; s = 6.28319 * u; r_ = .30 + (R_ - .30) * (1 if math.cos(s) > 0 else 0) - (.09 if math.cos(s) <= 0 else 0); y = .055 * math.sin(s); r_ *= 1 + .015 * noise.noise(V((a * 3, u * 5, 0))); return V((math.cos(a) * r_, y, math.sin(a) * r_))
    grade("aro", G, 24, 288, LAT, e)
    for i in range(5): a = i * 1.2566; pau((math.cos(a) * .06, 0, math.sin(a) * .06), (math.cos(a) * .24, 0, math.sin(a) * .24), .030, e, LAT)
    laco((0, 0, 0), .075, e, 1, 2, .02, LAT, .028); foto4("engrenagem", 205); some(e)
    e = raiz(0); bola((0, 0, -.04), .30, OBSI, e, .03, (1, 1, 1)); laco((0, 0, .25), .075, e, 2, 2, .02, FERR, .024); tubo("pavio", linha((0, 0, .26), (.13, 0, .40), 10, (0, 0, .05)), [.018] * 10, CORDA, e, S=8); bola((.14, 0, .41), .035, CHAMA, e, .2, (1, 1, 1.3)); laco((0, 0, -.04), .305, e, 2, 1, 0, FERR, .020); foto4("bomba", 205); some(e)
    e = raiz(0); caveira(e, V((0, 0, 0)), .5, (0, 0, 0)); foto4("caveira", 205); some(e)
    e = raiz(0); tubo("haste", linha((0, 0, -.12), (0, 0, .30), 12), [.030, .034, .028, .022, .020, .020, .022, .026, .030, .024, .018, .014], LAT, e, S=12); lasca((0, 0, .27), (0, 0, .46), .060, LAT, e, 4, 2, 0, .9, 0, .01); laco((0, 0, 0), .060, e, 1, 2, .02, LAT, .022); laco((0, 0, .17), .050, e, 1, 1, 0, LAT, .012); foto4("ponteiro", 205); some(e)
    PENA = pele("pena", (.05, .02, .02), (.32, .10, .08), 20, .85, .6, .004)
    e = raiz(0); pau((-.40, 0, 0), (.32, 0, 0), .013, e, MAD); lasca((.30, 0, 0), (.44, 0, 0), .038, FERR, e, 4, 3, 0, .95, 0, .03)                    # flecha
    for s in (-1, 1): grade("pena", lambda u, v, s=s: V((-.40 + .15 * u - .05 * v, .004 * v, s * (.010 + .055 * v * math.sin(1.2 + u * 1.6)))), 20, 8, PENA, e)
    foto4("flecha", 205); some(e)
    e = raiz(0); pau((-.45, 0, 0), (.24, 0, 0), .018, e, MAD2); laco((.22, 0, 0), .024, e, 0, 5, .016, CORDA, .008)                                      # lança
    def LA(u, v): a = 6.28319 * v; r_ = .062 * math.sin(3.1416 * min(1, .12 + u * .88) ** .6) * (1 + .12 * math.sin(u * 40)); return V((.23 + .24 * u, math.sin(a) * r_ * .25, math.cos(a) * r_))
    grade("ponta", LA, 60, 24, FERR, e); foto4("lanca", 205); some(e)
    e = raiz(0); pau((-.30, 0, 0), (-.10, 0, 0), .026, e, MAD2); laco((-.20, 0, 0), .028, e, 0, 7, .020, CORDA, .008); caixa((-.09, 0, 0), (.028, .05, .15), FERR, e, .01)       # faca
    def FA(u, v): a = 6.28319 * v; r_ = .050 * (1 - .94 * max(0, (u - .5) / .5) ** 1.7); return V((-.08 + .44 * u, math.sin(a) * .012 * (1 - .6 * u), math.cos(a) * r_ + .035 * u * u + (.008 * math.sin(u * 70) if math.cos(a) < 0 else 0)))
    grade("fio", FA, 80, 24, FERR, e); tubo("s", [V((.05 + .022 * i, -.013, .012 * math.sin(i))) for i in range(12)], [.016 * (1 - i / 13) for i in range(12)], SANG, e, S=8); foto4("faca", 205); some(e)
    e = raiz(0); rr = random.Random(4)                                                     # bola de teia
    for i in range(46):
        n1 = V((rr.uniform(-1, 1), rr.uniform(-1, 1), rr.uniform(-1, 1))).normalized(); t1 = n1.orthogonal(); t2 = n1.cross(t1); r_ = rr.uniform(.15, .25); tubo("fio", [(t1 * math.cos(j * .28) + t2 * math.sin(j * .28)) * r_ * (1 + .06 * math.sin(j * .9 + i)) for j in range(23)], [.007] * 23, SEDA, e, S=5, rug=0)
    for i in range(14): a = rr.random() * 6.28; pau((math.cos(a) * .20, 0, math.sin(a) * .20), (math.cos(a) * .40, 0, math.sin(a) * .36), .006, e, SEDA)
    foto4("teia", 205); some(e)
print("FEITO")
