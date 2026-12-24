# Peças da abertura do jogo: vale de lava com a cidadela, penhasco, os três heróis de costas (quadros em laço), dragão esqueleto e o logo forjado.
# uso: blender -b --factory-startup --python abertura_pecas.py -- <pasta> <grupo>[,<grupo>] [teste]     grupos: vale, penhasco, necro, arcano, druida, dragao, logo
import sys, os, math, random, json
import bpy
AQUI = os.path.dirname(os.path.abspath(__file__)); TESTE_ = "teste" in sys.argv
f3 = open(os.path.join(AQUI, "necro_pecas2.py"), encoding="utf-8").read()
exec(f3[f3.index("TESTE ="):f3.index("def pula(")].replace("minhas = dict(FOLHAS)", "minhas = {}")); exec(f3[f3.index("def oss("):f3.index('if "carruagem" in GRUPOS')])
for o in [x for x in bpy.data.objects if x.type == "LIGHT"]: bpy.data.objects.remove(o)
tem = lambda g: g in GRUPOS
R = random.Random(11)
def sol(e, cor, rot, tam=5):
    d = bpy.data.lights.new("sol", "SUN"); d.energy = e; d.color = cor; d.angle = math.radians(tam); o = bpy.data.objects.new("sol", d); o.rotation_euler = [math.radians(a) for a in rot]; sc.collection.objects.link(o); return o
def ponto(e, cor, p, r=.1, pai=None):
    d = bpy.data.lights.new("p", "POINT"); d.energy = e; d.color = cor; d.shadow_soft_size = r; o = bpy.data.objects.new("p", d); o.location = p; o.parent = pai; sc.collection.objects.link(o); return o
def camera(pos, alvo, lente, w, h, orto=None):
    c = cam.data; c.type = "ORTHO" if orto else "PERSP"; c.clip_end = 900; c.clip_start = .05
    if orto: c.ortho_scale = orto
    else: c.lens = lente; c.sensor_width = 36
    cam.location = pos; cam.rotation_euler = (V(alvo) - V(pos)).to_track_quat("-Z", "Y").to_euler(); k = .5 if TESTE_ else 1; sc.render.resolution_x, sc.render.resolution_y = int(w * k), int(h * k)
def grava(n, am=70):
    sc.cycles.samples = 24 if TESTE_ else am; sc.render.filepath = os.path.join(SAIDA, n + ".png"); bpy.ops.render.render(write_still=True); print("FEITO", n, flush=True)
fbm = lambda p, o=5: sum(noise.noise(V(p) * 2 ** i) / 1.9 ** i for i in range(o))
ROCHA = pele("rocha_", (.010, .008, .010), (.075, .058, .060), 1.3, .9, 1.0, .06)
def m_lava():
    """chão de rocha queimada com rachaduras de lava: a rede de voronoi abre e fecha com o ruído"""
    m = bpy.data.materials.new("lava"); m.use_nodes = True; t = m.node_tree; n = t.nodes; l = t.links; b = next(x for x in n if x.type == "BSDF_PRINCIPLED"); co = n.new("ShaderNodeTexCoord")
    r = n.new("ShaderNodeTexNoise"); r.inputs["Scale"].default_value = .35; r.inputs["Detail"].default_value = 6; l.new(co.outputs["Object"], r.inputs["Vector"])
    mx = n.new("ShaderNodeVectorMath"); mx.operation = "MULTIPLY_ADD"; l.new(r.outputs["Color"], mx.inputs[0]); mx.inputs[1].default_value = (2.4, 2.4, 2.4); l.new(co.outputs["Object"], mx.inputs[2])
    v = n.new("ShaderNodeTexVoronoi"); v.feature = "DISTANCE_TO_EDGE"; v.inputs["Scale"].default_value = .22; l.new(mx.outputs[0], v.inputs["Vector"])
    ra = n.new("ShaderNodeValToRGB"); e = ra.color_ramp.elements; e[0].position = 0; e[0].color = (1, .55, .12, 1); e[1].position = .11; e[1].color = (0, 0, 0, 1); x = e.new(.035); x.color = (.9, .10, .01, 1); x = e.new(.07); x.color = (.12, .006, 0, 1); lg = n.new("ShaderNodeTexNoise"); lg.inputs["Scale"].default_value = .11; lg.inputs["Detail"].default_value = 3; l.new(co.outputs["Object"], lg.inputs["Vector"]); mr = n.new("ShaderNodeMapRange"); mr.inputs[1].default_value = .36; mr.inputs[2].default_value = .64; mr.inputs[3].default_value = 3.6; mr.inputs[4].default_value = .55; l.new(lg.outputs[0], mr.inputs[0])
    mu = n.new("ShaderNodeMath"); mu.operation = "MULTIPLY"; l.new(v.outputs["Distance"], mu.inputs[0]); l.new(mr.outputs[0], mu.inputs[1]); l.new(mu.outputs[0], ra.inputs[0])
    l.new(ra.outputs[0], b.inputs["Emission Color"]); b.inputs["Emission Strength"].default_value = 5.5
    c = n.new("ShaderNodeValToRGB"); c.color_ramp.elements[0].color = (.006, .005, .006, 1); c.color_ramp.elements[1].color = (.055, .042, .044, 1); r2 = n.new("ShaderNodeTexNoise"); r2.inputs["Scale"].default_value = 1.6; r2.inputs["Detail"].default_value = 9; l.new(co.outputs["Object"], r2.inputs["Vector"]); l.new(r2.outputs[0], c.inputs[0]); l.new(c.outputs[0], b.inputs["Base Color"]); b.inputs["Roughness"].default_value = .8
    bp = n.new("ShaderNodeBump"); bp.inputs["Distance"].default_value = .35; l.new(r2.outputs[0], bp.inputs["Height"]); l.new(bp.outputs[0], b.inputs["Normal"]); return m
JANELA = fosco("janela", (1, .45, .1), .5, (1, .30, .05), 9.0); TORRE = pele("torre", (.012, .010, .013), (.072, .060, .066), .55, .8, 1.0, .10)

def torre(p, r, h, pai, lados=8, janelas=6, ponta_h=1.5):
    """torre gótica: fuste que afina, anéis, coroa de pináculos e flecha com espinhos"""
    P = [V((p[0], p[1], p[2] + h * i / 11)) for i in range(12)]; tubo("fuste", P, [r * (1.18 - .30 * (i / 11) ** .6) for i in range(12)], TORRE, pai, S=lados, rug=.05)
    for z, k in ((.02, 1.45), (.45, 1.12), (.80, 1.22), (.985, 1.42)): tubo("anel", [V((p[0], p[1], p[2] + h * z + d)) for d in (-.10 * r, -.02, .02, .10 * r)], [r * .9 * k, r * k, r * k, r * .9 * k], TORRE, pai, S=lados, rug=.03)
    t = p[2] + h; tubo("flecha", [V((p[0], p[1], t + r * ponta_h * 3.2 * i / 13)) for i in range(14)], [r * 1.15 * (1 - i / 13) ** 1.25 + .004 for i in range(14)], TORRE, pai, S=lados, rug=.04)
    for k in range(lados):
        a = TAU_ * k / lados; q = V((p[0] + math.cos(a) * r * 1.25, p[1] + math.sin(a) * r * 1.25, t - .1 * r)); ponta(q, q + V((math.cos(a) * r * .25, math.sin(a) * r * .25, r * 1.5)), r * .20, TORRE, pai, n=7)
    for k in range(janelas):
        a = -1.57 + (R.random() - .5) * 2.0; z = p[2] + h * (.18 + .72 * R.random()); w = r * .055; q = V((p[0] + math.cos(a) * r * 1.03, p[1] + math.sin(a) * r * 1.03, z)); bola(q, 1, JANELA, pai, 0, (w, w * .8, w * 3.2))
TAU_ = 6.283185

if tem("vale") or tem("serras"):                                                   # chão rachado de lava, montanhas em garra e a cidadela com o portão em brasa
    e = vazio("eixo"); LAVA = m_lava()
    def chao(u, v): x, y = (u - .5) * 190, -14 + 150 * v; return V((x, y, fbm((x * .05, y * .05, 1), 5) * 2.2 * min(1, abs(x) / 16 + .15) - .8))
    grade("chao", chao, 260, 220, LAVA, e)
    def serra(y0, alt, sem, larg):
        def f(u, v):
            x = (u - .5) * larg; s = max(0, .25 + abs(noise.noise(V((x * .035, sem, 0)))) * 1.3 + .5 * abs(noise.noise(V((x * .11, sem, 3))))); cen = min(1, abs(x) / 60 + .10); z = (1 - v) ** 1.35 * alt * s * cen; y = y0 - v * 26
            return V((x + fbm((x * .1, v * 4, sem), 3) * 1.8, y + fbm((x * .12, v * 5, sem + 5), 4) * 4, z + fbm((x * .16, v * 7, sem + 9), 5) * 3.2 * (1 - v) * cen - 1.5))
        grade("serra", f, 420, 60, ROCHA, e)
    SER = tem("serras")                                           # as serras saem numa camada só delas: o Rei surge entre elas e a cidadela
    if SER: some(e); e = vazio("eixo"); serra(128, 46, 3.3, 300); serra(100, 27, 8.1, 240)
    cy = 74
    for s in () if SER else (-1, 1):                                             # muralha em degraus que sobe para os lados do portão
        for x, r, h in ((5.2, 1.7, 11), (9.6, 1.25, 8.5), (13.2, 2.1, 15.5), (18.5, 1.3, 9), (22.5, 1.8, 12.5), (28, 1.2, 7.5), (32, 1.6, 9.5)): torre((s * x, cy + abs(x) * .28 + R.random() * 2, -1), r * (.95 + .1 * R.random()), h, e, janelas=9)
        for i in range(12): x = s * (3.2 + i * 2.7); torre((x, cy + 1.5 + abs(x) * .28, -1), .42, 5.6 + 1.6 * R.random(), e, 6, 1, 2.0)
        grade("muro", lambda u, v: V((s * (2.6 + 32 * u), cy + 1.2 + (2.6 + 32 * u) * .28 - .8 * (1 - v), -1.4 + v * (5.6 + .5 * (int(u * 60) % 2)))), 121, 14, TORRE, e)
    def arco(u, v): a = 3.14159 * u; r = 2.9 + .75 * v; return V((math.cos(a) * r, cy - .6 - .7 * math.sin(3.14159 * v), 2.4 + math.sin(a) * r * 1.35))
    if not SER: grade("arco", arco, 60, 10, TORRE, e); grade("fornalha", lambda u, v: V(((u - .5) * 5.8, cy + .8, -1 + v * 7.6)), 4, 4, fosco("forn", (1, .3, .04), .5, (1, .22, .03), 3.2), e)
    for s in () if SER else (-1, 1): tubo("pilar", linha((s * 3.4, cy - .7, -1.5), (s * 3.4, cy - .7, 2.6), 8), [.62, .60, .5, .48, .48, .5, .6, .66], TORRE, e, S=8, rug=.1)
    for k in range(0 if SER else 9): a = 3.14159 * (k + .5) / 9; q = V((math.cos(a) * 3.6, cy - .9, 2.4 + math.sin(a) * 4.7)); ponta(q, q + V((math.cos(a) * 1.1, -.4, math.sin(a) * 1.7)), .24, TORRE, e, n=9)
    if not SER: caveira(e, (0, cy - 1.2, 8.3), 17, mat=OSSO2)
    for k in range(0 if SER else 34):                                            # garras de rocha no caminho
        x = (R.random() - .5) * 80; y = 4 + R.random() * 58; x = x if abs(x) > 5 + y * .05 else 7 * (1 if x > 0 else -1) + x; h = 1.2 + 3.6 * R.random() ** 2; ponta((x, y, -1.4), (x * 1.02 - .12 * h * (1 if x > 0 else -1), y, h), .30 * h, ROCHA, e, (.0, 0, 0), n=16, rug=.55)
    sol(1.6, (1, .20, .08), (74, 0, 172), 6); sol(.55, (.55, .30, .55), (58, 0, 25), 20); ponto(9000, (1, .25, .05), (0, cy - 5, 2.5), 2.5); ponto(16000, (1, .22, .06), (0, 112, 16), 8)
    for s in (-1, 1): ponto(5000, (1, .25, .06), (s * 17, cy - 8, 1.5), 2)
    vo = bpy.data.worlds[0]; camera((0, -11, 6.4), (0, 60, 7.6), 30, 2048, 1152); grava("serras" if SER else "vale", 110); some(e)

def pedra_penhasco(e):
    def f(u, v):
        x = (u - .5) * 13; bor = .55 * fbm((x * .7, 0, 2), 4) + .10 * x * x * .12; y = 1.5 + bor - v * 3.6; z = -.10 - .02 * abs(x) ** 1.7 + .16 * fbm((x * 1.1, y * 1.1, 4), 6) - (max(0, .10 - v) * 14) ** 2
        return V((x, y, z))
    grade("penhasco", f, 340, 150, ROCHA, e)
if tem("penhasco"):                                               # a beira de pedra onde os heróis estão, com caveiras, espadas quebradas e velas
    e = vazio("eixo"); pedra_penhasco(e)
    def piso(x, y): return -.10 - .02 * abs(x) ** 1.7 + .16 * fbm((x * 1.1, y * 1.1, 4), 6)
    for x, y, k in ((-4.3, .2, .34), (-4.0, .55, .28), (-4.62, .52, .26), (3.9, .15, .36), (4.35, .5, .28), (4.7, .1, .24), (-2.35, -.35, .22), (2.5, -.25, .24), (-5.4, 0, .30), (5.5, .3, .32)): caveira(e, (x, y, piso(x, y) + k * .45), k * 6.5, (.15 * R.random(), .3 * (R.random() - .5), 2.2 * (R.random() - .5)), OSSO2)
    for x, y, a, h in ((-3.3, .75, .28, 1.15), (3.25, .8, -.22, 1.25), (-5.0, .85, -.3, 1.0), (5.0, .8, .35, 1.1)):          # espadas fincadas
        b = V((x, y, piso(x, y) - .1)); d = V((math.sin(a), .05, math.cos(a))); tubo("lam", linha(b, b + d * h, 10), [.050, .055, .055, .055, .055, .055, .055, .055, .058, .062], FERRO, e, S=6, rug=.05, chato=.25); c = b + d * h; l = V((math.cos(a), 0, -math.sin(a))); tubo("guarda", linha(c - l * .20, c + l * .20, 9, (0, 0, .03)), [.018, .03, .03, .034, .04, .034, .03, .03, .018], FERRO, e, S=8, rug=.1); tubo("punho", linha(c, c + d * .25, 6), [.024] * 6, COURO, e, S=8); bola(c + d * .28, .042, FERRO, e, .1)
    for k in range(40): x = (R.random() - .5) * 12.4; ponta((x, 1.0 + .4 * R.random(), piso(x, 1) - .2), (x + .2 * (R.random() - .5), 1.2 + .3 * R.random(), piso(x, 1) + .12 + .45 * R.random() ** 2), .10 + .06 * R.random(), ROCHA, e, n=9, rug=.5)
    CH = fosco("chama", (1, .55, .15), .5, (1, .45, .10), 9.0); CE = pele("cera", (.30, .26, .2), (.6, .52, .40), 12, .6, .3, .01)
    for x, y in ((-3.75, .05), (-3.62, -.12), (-3.9, -.15), (3.45, .0), (3.6, -.18)):
        h = .12 + .16 * R.random(); z = piso(x, y) - .02; tubo("vela", linha((x, y, z), (x, y, z + h), 8), [.050, .042, .036, .036, .034, .036, .034, .026], CE, e, S=12, rug=.4); bola((x, y, z + h + .05), .024, CH, e, .05, (.7, .7, 2.0)); ponto(9, (1, .5, .18), (x, y - .03, z + h + .12), .05, e)
    sol(5.0, (1, .26, .09), (76, 0, 180), 8); sol(.8, (.50, .38, .62), (40, 0, 10), 30); camera((0, -9, 1.75), (0, 0, .62), 0, 2048, 620, 11.6); grava("penhasco", 80); some(e)

# ------------------------------------------------------------ heróis de costas (olham para +Y, a câmera fica atrás); o vento vem da esquerda
MANTO_N = pele("manto_n", (.008, .005, .010), (.050, .020, .034), 6, .85, .9, .01); FORRO_N = pele("forro_n", (.10, .004, .008), (.26, .012, .018), 7, .7, .6, .008)
MANTO_A = pele("manto_a", (.050, .012, .010), (.21, .040, .020), 6, .75, .6, .008); OURO = pele("ouro_", (.22, .10, .02), (.80, .48, .13), 13, .28, .5, .006, metal=1.0)
MANTO_D = pele("manto_d", (.012, .022, .010), (.060, .085, .030), 7, .9, .9, .012); PELO = pele("pelo_", (.050, .030, .018), (.20, .13, .075), 24, .95, 1.0, .02); RAIZ = pele("raiz_", (.040, .022, .012), (.17, .10, .05), 9, .8, 1.0, .02)
def perfil(k, z): i = 0; z = max(k[0][0], min(k[-1][0] - 1e-6, z)); i = max(j for j in range(len(k) - 1) if k[j][0] <= z); t = (z - k[i][0]) / (k[i + 1][0] - k[i][0]); t = t * t * (3 - 2 * t); return [a + (b - a) * t for a, b in zip(k[i][1:], k[i + 1][1:])]
CORPO = [(0, .40, .36), (.45, .30, .26), (.95, .19, .145), (1.12, .165, .125), (1.36, .215, .145), (1.47, .20, .12), (1.53, .08, .075)]
def vento(x, z, fa, f): return f * (x ** 1.7) * (.34 + .07 * math.sin(fa - x * 4.6 + z)) + .035 * x * math.sin(fa * 2 - x * 8 + z * 2)
def heroi(tipo, fa):
    e = vazio("eixo"); b = vazio("b", e, (0, 0, .010 * math.sin(fa))); man = {"necro": MANTO_N, "arcano": MANTO_A, "druida": MANTO_D}[tipo]
    def tun(u, v):                                                 # túnica
        a = TAU_ * u; z = 1.53 * (1 - v) + .02; rx, ry = perfil(CORPO, z); d = max(0, 1 - z / 1.0); do = 1 + d * (.10 * math.sin(a * 9 + 2 * math.sin(a * 2)) + .05 * math.sin(a * 17 + 1)); return V((math.cos(a) * rx * do + vento(d, a, fa, .35), math.sin(a) * ry * do, z + .03 * d * math.sin(a * 5)))
    grade("tunica", tun, 120, 60, {"necro": MANTO_N, "arcano": MANTO_A, "druida": pele("couro_d", (.035, .020, .012), (.15, .085, .042), 8, .6, .8, .01)}[tipo], b)
    comp = {"necro": 1.50, "arcano": 1.44, "druida": 1.22}[tipo]; abre = {"necro": 1.0, "arcano": .85, "druida": .8}[tipo]; rasga = {"necro": .30, "arcano": .03, "druida": .16}[tipo]
    def capa(u, v):                                                # capa aberta nas costas, voando para a direita
        w = (u - .5) * 2; a = -1.5708 + w * (1.75 + .35 * v); q = v * (1 - rasga * max(0, noise.noise(V((u * 13, 5, 1))) + .25 * noise.noise(V((u * 41, 2, 1))))) ; z = 1.50 - comp * q; rx = .225 + (.34 * abre) * q ** .8; ry = .16 + .26 * abre * q; do = 1 + .13 * q * math.sin(w * 11 + 1.5 * math.sin(fa - q * 4)) + .05 * q * math.sin(w * 23 - fa)
        return V((math.cos(a) * rx * do + vento(q, w, fa, 1.55 * abre), math.sin(a) * ry * do - .05 * q * math.sin(fa - q * 5 + w * 2), z + .30 * vento(q, w, fa, 1.0) * (0.6 + .4 * w)))
    c = grade("capa", capa, 130, 80, man, b, (lambda u, v: v > .55 and noise.noise(V((u * 15, v * 9, 4))) > .52) if tipo == "necro" else None); m = c.modifiers.new("s", "SOLIDIFY"); m.thickness = .012
    if tipo == "arcano":                                          # barra dourada da capa e runas nas costas
        for k0, r_ in ((.985, .013), (.955, .006)): tubo("barra", [capa(i / 90, k0) + V((0, -.008, 0)) for i in range(91)], [r_] * 91, OURO, b, S=6, rug=.0)
        for k in range(8): a = TAU_ * k / 8; p0 = capa(.5 + .055 * math.cos(a), .30 + .060 * math.sin(a)); p1 = capa(.5 + .055 * math.cos(a + 2.356), .30 + .060 * math.sin(a + 2.356)); tubo("runa", [p0.lerp(p1, i / 7) + V((0, -.012, 0)) for i in range(8)], [.006] * 8, OURO, b, S=5, rug=0)
        tubo("aro", [capa(.5 + .070 * math.cos(TAU_ * i / 40), .30 + .078 * math.sin(TAU_ * i / 40)) + V((0, -.012, 0)) for i in range(41)], [.008] * 41, OURO, b, S=6, rug=0)
    om, H = 1.42, 1.62
    lado = {"necro": 1, "arcano": -1, "druida": 1}[tipo]; mo = {"necro": V((.50, .20, 1.52)), "arcano": V((-.52, .16, 1.58)), "druida": V((.47, .22, 1.20))}[tipo]
    for s in (-1, 1):                                              # braços com manga larga
        o = V((s * .21, .0, om)); alvo = mo if s == lado else {"necro": V((-.50, .10, .98)), "arcano": V((.56, .18, 1.22)), "druida": V((-.42, .16, .92))}[tipo]; co = (o + alvo) / 2 + V((s * .09, -.06, -.10)); P = curva([o, co, alvo], 18)
        tubo("manga", P[:15], [.082 + (.0 if tipo != "arcano" else .07) * (i / 14) ** 2 + .012 * math.sin(i * 1.4) for i in range(15)], man if tipo != "druida" else PELO, b, S=18, rug=.10)
        if tipo == "necro": tubo("bracal", P[10:17], [.082, .078, .074, .070, .066, .064, .070], FERRO, b, S=14, rug=.05); [ponta(P[i], P[i] + V((s * .13, -.05, .06)), .024, FERRO, b, n=6) for i in (11, 13, 15)]
        bola(P[-1], .052, FERRO if tipo == "necro" else (COURO if tipo == "druida" else pele("luva", (.10, .05, .03), (.3, .17, .1), 9, .6)), b, .2); 
        if tipo == "arcano" and s == 1:                            # a mão livre segura uma chama viva
            for k in range(7): q = alvo + V((.05 * math.cos(k * 2.4), .05 * math.sin(k * 2.4), .10)); ponta(q, q + V((.05 * math.sin(fa + k), 0, .20 + .10 * math.sin(fa * 2 + k * 1.7))), .040, FOGO, b, n=9, rug=.3)
            ponto(22, (1, .40, .10), alvo + V((0, 0, .25)), .08, b)
    cab = V((0, .02, H))
    if tipo == "necro":                                            # elmo de ferro com coroa de chifres, ombreiras de caveira com espinhos
        bola(cab, .118, FERRO, b, .06, (1, 1.08, 1.18)); tubo("gola", [V((.13 * math.cos(TAU_ * i / 30), .10 * math.sin(TAU_ * i / 30) + .0, 1.51)) for i in range(31)], [.035] * 31, FERRO, b, S=8)
        for k in range(9): a = -1.5708 + (k - 4) * .42; p = cab + V((math.cos(a) * .115, math.sin(a) * .12, .05)); ponta(p, p + V((math.cos(a) * .07, math.sin(a) * .07, .17 + .09 * (k % 2 == 0))), .022, FERRO, b, n=8)
        for s in (-1, 1):
            tubo("chifre", curva([cab + V((s * .10, 0, .04)), cab + V((s * .27, -.02, .06)), cab + V((s * .34, .0, .24)), cab + V((s * .24, .02, .42))], 22), [.044 * (1 - i / 22) ** .7 + .002 * (i % 3 == 0) + .001 for i in range(22)], OSSO2, b, S=12, rug=.08)
            for i in range(3): tubo("ombreira", [V((s * (.20 + .045 * i) + s * .16 * math.cos(t) * (1 - .10 * i), -.13 * math.sin(t * 1) * 0 + .155 * math.cos(3.14159 * j / 15), 1.50 - .055 * i + .115 * math.sin(t))) for j in range(16) for t in [3.14159 * j / 15]], [.046] * 16, FERRO, b, S=10, rug=.05, chato=.5)
            bola((s * .28, 0, 1.47), .145, FERRO, b, .06, (1, 1, .72)); caveira(b, (s * .33, -.13, 1.50), .55, (0, 0, s * .5), OSSO2)
            for dx, dz, k in ((.10, .24, .034), (.20, .17, .030), (.02, .20, .026)): ponta((s * (.26 + dx * .5), 0, 1.55), (s * (.28 + dx), -.02, 1.55 + dz), k, FERRO, b, n=9)
        for i in range(9): p = V((0, -.150 - .012 * math.sin(i), 1.46 - .058 * i)); bola(p, .030, OSSO2, b, .3, (1.3, .8, .8)); [ponta(p, p + V((s * .10, -.01, .02)), .014, OSSO2, b, n=5) for s in (-1, 1)]
    elif tipo == "arcano":                                         # chapéu de ponta dobrada pelo vento, gola alta
        def aba(u, v): a = TAU_ * u; r = .11 + .25 * v; return V((math.cos(a) * r + .02 * v, .02 + math.sin(a) * r, 1.695 + .035 * math.sin(a * 3 + fa * .0) * v - .05 * v * v + .03 * v * math.cos(a)))
        o = grade("aba", aba, 60, 12, MANTO_A, b); m = o.modifiers.new("s", "SOLIDIFY"); m.thickness = .012; P = curva([(0, .02, 1.68), (.0, .02, 1.86), (.05, .0, 2.02), (.17 + .02 * math.sin(fa), -.02, 2.11), (.30 + .03 * math.sin(fa), -.03, 2.06 + .03 * math.sin(fa + 1))], 24); tubo("cone", P, [.135 * (1 - i / 23) ** .85 + .006 + .007 * math.sin(i * 1.9) for i in range(24)], MANTO_A, b, S=22, rug=.12); tubo("fita", [V((.137 * math.cos(TAU_ * i / 40), .02 + .137 * math.sin(TAU_ * i / 40), 1.715)) for i in range(41)], [.017] * 41, OURO, b, S=8, rug=0)
        bola((0, .02, 1.60), .098, pele("cabelo", (.03, .015, .01), (.12, .06, .03), 20, .7), b, .15, (1, 1.05, 1.15)); o = grade("gola", lambda u, v: V((math.cos(-3.4 + 3.66 * u) * (.125 + .10 * v), .02 + math.sin(-3.4 + 3.66 * u) * (.10 + .09 * v), 1.49 + .19 * v * (.55 + .45 * math.sin(3.14159 * u)))), 40, 8, MANTO_A, b); m = o.modifiers.new("s", "SOLIDIFY"); m.thickness = .014
        for s in (-1, 1): bola((s * .235, 0, 1.455), .105, OURO, b, .03, (1.1, 1, .55)); ponta((s * .26, 0, 1.49), (s * .40, -.01, 1.60), .034, OURO, b, n=9)
    else:                                                          # manto de pele, capuz de lobo com galhada
        for k in range(150): a = R.random() * TAU_; u = R.random(); r = .13 + .17 * u; p = V((math.cos(a) * r, .7 * math.sin(a) * r, 1.54 - .13 * u * u)); ponta(p, p + V((math.cos(a) * .10 + .05, math.sin(a) * .08, -.10 - .05 * R.random())), .022, PELO, b, n=6, rug=.3)
        bola(cab, .125, PELO, b, .16, (1, 1.12, 1.15))
        for k in range(60): a = R.random() * TAU_; z = R.random() * 1.6 - .5; q = V((math.cos(a) * math.cos(z * .9), math.sin(a) * math.cos(z * .9), math.sin(z * .9))) * .12 + cab; ponta(q, q + (q - cab) * .5 + V((.03, -.02, -.06)), .018, PELO, b, n=5, rug=.3)
        for s in (-1, 1):
            G = curva([cab + V((s * .07, .03, .10)), cab + V((s * .20, .0, .22)), cab + V((s * .33, -.03, .36)), cab + V((s * .30, -.02, .60))], 22); tubo("galho", G, [.026 * (1 - .75 * i / 21) for i in range(22)], OSSO2, b, S=9, rug=.15); [ponta(G[i], G[i] + V((s * dx, -.01, dz)), .016, OSSO2, b, (0, 0, .02), n=8) for i, dx, dz in ((7, -.03, .19), (11, .16, .10), (15, -.07, .19), (18, .11, .13))]
            ponta(cab + V((s * .07, .0, .09)), cab + V((s * .115, -.01, .24)), .036, PELO, b, n=8, chato=.5)
    topo = {"necro": 2.36, "arcano": 2.30, "druida": 2.06}[tipo]; x, y = mo.x, mo.y; inc = .03 * lado
    if tipo == "necro":                                            # cajado: espinha dorsal com crânio chifrudo e alma vermelha
        for i in range(34): z = .02 + (topo - .30) * i / 33; bola((x + inc * (z - mo.z), y, z), .026 + .006 * (i % 2), OSSO2, b, .3, (1.15, 1.1, 1.0)); (ponta((x + inc * (z - mo.z), y, z), (x + inc * (z - mo.z) + .06 * (1 if i % 4 else -1), y - .01, z + .03), .010, OSSO2, b, n=5) if i % 2 else None)
        caveira(b, (x + inc, y - .02, topo - .12), 1.35, (0, 0, math.radians(180)), OSSO2); [tubo("ch", curva([(x + s * .07, y, topo - .04), (x + s * .20, y, topo + .02), (x + s * .20, y, topo + .20), (x + s * .09, y, topo + .30)], 16), [.028 * (1 - i / 16) ** .7 + .001 for i in range(16)], OSSO2, b, S=10, rug=.1) for s in (-1, 1)]
        for k in range(8): q = V((x + .045 * math.cos(k * 2.4), y + .045 * math.sin(k * 2.4), topo + .06)); ponta(q, q + V((.05 * math.sin(fa + k), 0, .17 + .09 * math.sin(fa * 2 + k * 1.7))), .036, ALMA_, b, n=9, rug=.3)
        ponto(30, (1, .06, .08), (x, y - .10, topo + .14), .08, b)
    elif tipo == "arcano":                                         # cajado: haste de ouro com garras e cristal em brasa
        tubo("haste", linha((x - inc * 1.5, y, .02), (x + inc * .7, y, topo - .28), 20), [.022 + .008 * (i % 6 == 0) for i in range(20)], pele("mogno", (.05, .015, .01), (.17, .05, .025), 8, .4), b, S=12, rug=.05); c0 = V((x + inc * .8, y, topo - .06 + .015 * math.sin(fa)))
        [tubo("garra", curva([(c0.x, y, topo - .32), (c0.x + .13 * math.cos(a), y + .13 * math.sin(a), topo - .20), (c0.x + .14 * math.cos(a), y + .14 * math.sin(a), topo - .02), (c0.x + .05 * math.cos(a), y + .05 * math.sin(a), topo + .13)], 16), [.020 * (1 - i / 17) + .002 for i in range(16)], OURO, b, S=8, rug=.02) for a in (0.4, 1.97, 3.54, 5.11)]
        bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=1, radius=1); o = bpy.context.object; o.data.materials.append(FOGO); o.parent = b; o.location = c0; o.scale = (.062, .062, .125); o.rotation_euler = (0, 0, fa * .25); ponto(34, (1, .42, .10), c0 + V((0, -.16, .05)), .08, b)
    else:                                                          # cajado: raízes trançadas em volta de uma semente de luz
        for k in range(4): a0 = k * 1.5708; tubo("raiz", [V((x + inc * (z - 1.2) + .030 * math.cos(a0 + z * 5) + .02 * math.sin(z * 4), y + .030 * math.sin(a0 + z * 5), z)) for z in [.02 + 1.62 * i / 40 for i in range(41)]], [.022 - .006 * i / 40 for i in range(41)], RAIZ, b, S=8, rug=.3); tubo("raiz2", curva([(x + .02 * math.cos(a0), y + .02 * math.sin(a0), 1.62), (x + .15 * math.cos(a0 + .6), y + .15 * math.sin(a0 + .6), 1.76), (x + .15 * math.cos(a0 + 1.3), y + .15 * math.sin(a0 + 1.3), 1.94), (x + .04 * math.cos(a0 + 2), y + .04 * math.sin(a0 + 2), 2.08)], 18), [.020 * (1 - .8 * i / 18) for i in range(18)], RAIZ, b, S=8, rug=.25)
        bola((x, y, 1.86), .060, SEIVA, b, .15, (1, 1, 1.3)); [ponta((x + .10 * math.cos(a), y + .1 * math.sin(a), 1.80 + .04 * i), (x + .22 * math.cos(a), y + .2 * math.sin(a), 1.86 + .05 * i), .034, FOLHA_, b, (0, 0, .03), n=8, chato=.25) for i, a in enumerate((0.3, 1.5, 2.8, 4.0, 5.2))]; ponto(26, (.25, 1, .35), (x, y - .14, 1.90), .08, b)
    return e
if tem("necro") or tem("arcano") or tem("druida"):
    FOGO = fosco("fogo", (1, .5, .12), .5, (1, .36, .06), 9.0); ALMA_ = fosco("alma_", (.9, .05, .06), .5, (1, .035, .06), 8.0); SEIVA = fosco("seiva", (.4, 1, .4), .5, (.25, 1, .30), 9.0); FOLHA_ = pele("folha_", (.03, .09, .02), (.12, .28, .05), 8, .6, .4, .005)
    sol(7.5, (1, .27, .09), (70, 0, 176), 5); sol(3.0, (1, .22, .08), (74, 0, 128), 5); sol(1.15, (.60, .52, .74), (52, 0, -28), 12); ponto(60, (1, .30, .08), (0, 1.6, .2), .6)
    for g, w, h, cx, orto in (("necro", 600, 720, .20, 2.95), ("arcano", 560, 720, .10, 2.85), ("druida", 560, 720, .16, 2.85)):
        if not tem(g): continue
        R = random.Random(5)
        for q in ((0,) if TESTE_ else range(8)):
            if os.path.exists(os.path.join(SAIDA, "%s_%02d.png" % (g, q))) and not TESTE_: continue
            R = random.Random(5); e = heroi(g, TAU_ * q / 8); cz = 1.36 if g == "necro" else 1.24; camera((cx, -9, cz + .73), (cx, 0, cz), 0, w, h, orto); grava("%s_%02d" % (g, q), 56); some(e)

if tem("dragao"):                                                 # dragão esqueleto em voo, de lado e um pouco de baixo; colunas = batida de asa
    i0 = f3.index('    if FR: cam.data.clip_end'); i1 = f3.index("    for q in range(8):\n        e = dragao(q)"); ALMA = fosco("alma", (.8, .08, .05), .5, (1, .10, .04), 5.0); FR = False
    src = f3[f3.index("    def dragao(q):"):i1]; exec("\n".join(l[4:] for l in src.splitlines() if l.strip()), globals())
    sol(6.5, (1, .25, .08), (105, 0, 160), 6); sol(3.0, (1, .30, .10), (150, 0, 0), 20); sol(1.3, (.6, .5, .75), (40, 0, -20), 12)
    for q in ((1,) if TESTE_ else range(8)):
        e = dragao(q); [bpy.data.objects.remove(o, do_unlink=True) for o in list(bpy.data.objects) if o.name.startswith(("sela", "arco", "redea"))]; e.rotation_euler = (0, 0, math.radians(-58)); camera((0, -9, -2.6), (0, 0, 1.15), 0, 900, 700, 4.4); grava("dragao_%02d" % q, 48); some(e)

if tem("logo"):                                                   # ARSON: letras de ferro negro em lâmina, brasa por dentro, a caveira chifruda no lugar do O
    e = vazio("eixo"); BR = fosco("br", (1, .2, .03), .5, (1, .13, .015), 4.2); ACO = pele("aco_", (.050, .036, .040), (.36, .28, .26), 3.2, .27, .55, .02, metal=.95); CRN = pele("crn", (.10, .035, .022), (.55, .38, .24), 9, .42, .9, .014)
    # contornos desenhados à mão, em unidades de altura de letra; furos em separado
    L = {"A": ([(-.62, -.62), (-.40, -.50), (-.30, -.50), (-.235, -.26), (.235, -.26), (.30, -.50), (.42, -.50), (.66, -.66), (.52, -.44), (.10, .50), (.06, .78), (.0, .98), (-.06, .78), (-.10, .50), (-.50, -.44)], [(-.165, -.10), (.165, -.10), (0, .30)]),
         "R": ([(-.44, -.74), (-.16, -.50), (-.15, -.10), (-.02, -.10), (.26, -.48), (.70, -.72), (.52, -.44), (.22, -.04), (.42, .12), (.46, .30), (.36, .46), (.14, .52), (-.40, .52), (-.66, .66), (-.42, .38), (-.40, -.46)], [(-.15, .07), (.10, .08), (.20, .20), (.19, .30), (.10, .35), (-.15, .35)]),
         "S": ([(-.40, -.36), (-.60, -.62), (-.28, -.50), (.12, -.52), (.36, -.42), (.44, -.22), (.38, -.04), (.20, .06), (-.10, .14), (-.17, .22), (-.12, .32), (.02, .35), (.22, .32), (.34, .22), (.50, .60), (.30, .50), (.04, .54), (-.24, .50), (-.42, .36), (-.45, .16), (-.36, .0), (-.16, -.08), (.12, -.15), (.18, -.24), (.12, -.33), (-.04, -.36), (-.22, -.32)], None),
         "N": ([(-.44, -.76), (-.18, -.48), (-.18, .10), (.24, -.50), (.42, -.50), (.42, .44), (.62, .80), (.18, .48), (.18, -.06), (-.24, .50), (-.42, .50), (-.68, .64), (-.44, .36)], None)}
    def letra(p, buraco, x, k, prof, mat, incha=0., y=0.):
        cu = bpy.data.curves.new("l", "CURVE"); cu.dimensions = "2D"; cu.fill_mode = "BOTH"; cu.extrude = prof; cu.bevel_depth = .055 if incha == 0 else 0; cu.bevel_resolution = 1; cu.offset = incha
        for c in [p] + ([buraco] if buraco else []):
            s = cu.splines.new("POLY"); s.points.add(len(c) - 1); s.use_cyclic_u = True
            for i, q in enumerate(c): s.points[i].co = (q[0], q[1], 0, 1)
        o = bpy.data.objects.new("l", cu); sc.collection.objects.link(o); o.rotation_euler = (math.radians(90), 0, 0); o.location = (x, y, 0); o.scale = (k, k, k); o.data.materials.append(mat); o.parent = e; return o
    xs = {"A": -2.62, "R": -1.36, "S": -.18, "N": 2.62}
    for n, x in xs.items():
        k = 1.12 if n in "AN" else 1.0; letra(*L[n], x, k, .13, ACO, 0, 0); letra(*L[n], x, k, .02, BR, .075, .20)
        for i in range(5 if n != "S" else 4):                       # cravos e rachaduras acesas na face
            a, b_ = R.choice(L[n][0]), R.choice(L[n][0])
        for q in L[n][0][:: 3]: ponta((x + q[0] * k * .97, -.08, q[1] * k * .97), (x + q[0] * k * 1.10 + .02, -.16, q[1] * k * 1.10), .035, ACO, e, n=7)
    c = V((1.20, 0, .0)); caveira(e, (c.x, -.16, c.z - .02), 4.8, (math.radians(4), 0, 0), CRN); bola((c.x, .10, c.z), .60, fosco("breu", (.004, .001, .001), 1), e, 0, (1, .10, 1)); tubo("aro", [c + V((.66 * math.cos(TAU_ * i / 72), .06, .66 * math.sin(TAU_ * i / 72))) for i in range(73)], [.120 + .012 * math.sin(i * 1.7) for i in range(73)], ACO, e, S=12, rug=.08)
    tubo("brasa", [c + V((.54 * math.cos(TAU_ * i / 72), .06, .54 * math.sin(TAU_ * i / 72))) for i in range(73)], [.045] * 73, BR, e, S=8, rug=.3)
    for k in range(16): a = TAU_ * k / 16; p = c + V((.74 * math.cos(a), .04, .74 * math.sin(a))); ponta(p, p + V((.17 * math.cos(a), -.02, .19 * math.sin(a))) * (1.5 if k % 4 == 0 else 1), .045, ACO, e, n=8)
    for s in (-1, 1): tubo("chifre", curva([c + V((s * .20, -.16, .20)), c + V((s * .46, -.24, .34)), c + V((s * .72, -.20, .72)), c + V((s * .50, -.10, 1.22))], 30), [.100 * (1 - i / 30) ** .75 * (1 + .10 * (i % 3 == 0)) + .001 for i in range(30)], CRN, e, S=14, rug=.08)
    for s, x0, x1 in ((-1, .92, -3.9), (1, 1.48, 4.1)):              # lâmina que sublinha o nome
        tubo("risco", linha((x0, .02, -.98), (x1, .02, -.86), 30, (0, 0, -.10)), [.100 * math.sin(3.14159 * (.30 + .70 * i / 29)) ** .8 + .003 for i in range(30)], ACO, e, S=8, rug=.10, chato=.55)
        for i in range(1, 7): x = x0 + (x1 - x0) * i / 8; ponta((x, .02, -1.02), (x + .05 * s, 0, -1.02 - .16 - .10 * (i % 2)), .034, ACO, e, n=7)
    sol(5.0, (1, .80, .62), (38, 0, -32), 6); sol(4.5, (1, .24, .06), (128, 0, 12), 14); sol(5.0, (.62, .36, .9), (60, 0, 150), 6); sol(1.0, (.8, .7, .7), (70, 0, 20), 30); camera((0, -10, -.4), (0, 0, .02), 0, 1700, 640, 8.8); grava("logo", 90); some(e)
