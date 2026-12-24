# Peças 3D das magias do Necromancer (níveis 8 a 36), na câmera 2:1 do jogo. Processador, metade dos núcleos.
# grupos: cranio (16 giros + 16 de osso longo + 16 de costela), espinho (3 formas x 8 direções), lanca (16 direções x 4 giros), rosto (8 quadros, a boca abre)
# grupos dos níveis 40 a 68: corvo (8 direções x 8 quadros), praga (gafanhoto e mosca, 8 direções x 4 quadros), casulo e costela (trás e frente x 8 de crescimento), caco (2 x 16 giros), elo (corrente)
# uso: blender -b --factory-startup --python necro_pecas.py -- <pasta> <grupo>[,<grupo>]     depois: python necro_pecas.py <pasta> <pasta das folhas>
import sys, os, math, random
FOLHAS = {"cranio": (160, 160, 16, 3), "espinho": (176, 224, 8, 3), "lanca": (160, 160, 4, 16), "rosto": (320, 384, 8, 1),
          "corvo": (128, 112, 8, 8), "praga": (64, 64, 4, 16), "casulo": (224, 288, 8, 2), "caco": (96, 96, 16, 2), "elo": (160, 64, 1, 1), "costela": (288, 272, 8, 2)}     # larg, alt, colunas, linhas
try:
    import bpy
except ImportError:
    from PIL import Image
    for n, (w, a, c, l) in FOLHAS.items():
        if not os.path.exists(os.path.join(sys.argv[1], "%s_00_00.png" % n)): continue
        s = Image.new("RGBA", (w * c, a * l))
        for i in range(l):
            for j in range(c): s.paste(Image.open(os.path.join(sys.argv[1], "%s_%02d_%02d.png" % (n, i, j))).convert("RGBA"), (j * w, i * a))
        s.save(os.path.join(sys.argv[2], n + ".webp"), quality=90); print(n, s.size)
    sys.exit()
import numpy as np
AQUI = os.path.dirname(os.path.abspath(__file__)); arg = sys.argv[sys.argv.index("--") + 1:]; GRUPOS = arg[1].split(","); del sys.argv[sys.argv.index("--") + 2:]
fonte = open(os.path.join(AQUI, "maos_osso.py"), encoding="utf-8").read()
exec(fonte[:fonte.index("random.seed(4)")])                       # material de osso, osso() e vazio()
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); sc.collection.objects.link(cam); sc.camera = cam; cam.data.type = "ORTHO"
el = math.radians(30); cam.rotation_euler = (math.radians(60), 0, 0)
def mira(z, esc): cam.location = V((0, -8 * math.cos(el), 8 * math.sin(el) + z)); cam.data.ortho_scale = esc
corte = fonte.index("def luz("); exec(fonte[corte:fonte.index("for lado in LADOS:")].replace('("OPTIX", "CUDA", "HIP", "ONEAPI")', "()"))
sc.cycles.samples = 28; sc.render.threads_mode = 'FIXED'; sc.render.threads = max(2, os.cpu_count() // 4)
def tira_foto(n, l, c): sc.render.resolution_x, sc.render.resolution_y = FOLHAS[n][:2]; sc.render.filepath = os.path.join(SAIDA, "%s_%02d_%02d.png" % (n, l, c)); bpy.ops.render.render(write_still=True)
def malha(nome, v, f, mat, pai=None):
    me = bpy.data.meshes.new(nome); me.from_pydata(v.tolist() if hasattr(v, "tolist") else v, [], f.tolist() if hasattr(f, "tolist") else f); me.materials.append(mat)
    for p in me.polygons: p.use_smooth = True
    o = bpy.data.objects.new(nome, me); sc.collection.objects.link(o); o.parent = pai; return o
def some(o):
    for x in list(o.children): some(x)
    bpy.data.objects.remove(o, do_unlink=True)
def tubo(nome, pts, raios, mat, pai=None, S=14, rug=.12, chato=1.0):
    """tubo por pontos, com raio por ponto e superfície irregular"""
    vs, fs = [], []; n = len(pts)
    for i, p in enumerate(pts):
        d = (pts[min(n - 1, i + 1)] - pts[max(0, i - 1)]).normalized(); u = d.cross(V((0, 0, 1)) if abs(d.z) < .9 else V((1, 0, 0))).normalized(); w = d.cross(u)
        for j in range(S):
            a = 6.28319 * j / S; q = u * math.cos(a) + w * math.sin(a) * chato; vs.append(p + q * raios[i] * (1 + rug * noise.noise(p * 14 + q * 1.6)))
    for i in range(n - 1):
        for j in range(S): fs.append((i * S + j, i * S + (j + 1) % S, (i + 1) * S + (j + 1) % S, (i + 1) * S + j))
    fs += [tuple(range(S))[::-1], tuple(range((n - 1) * S, n * S))]; return malha(nome, vs, fs, mat, pai)

if "cranio" in GRUPOS:
    argv = sys.argv; tmp = os.path.join(SAIDA, "caveira.npz"); sys.argv = ["x", "--", tmp]; exec(open(os.path.join(AQUI, "ceifador_caveira.py"), encoding="utf-8").read(), {"__name__": "c"}); sys.argv = argv
    z = np.load(tmp); mira(0, .40); e = vazio("eixo"); malha("cranio", z["v"], z["f"], MAT, e).location = (0, 0, .015)
    for g in range(16): e.rotation_euler = (math.radians(9 * math.sin(g * .785)), math.radians(8 * math.cos(g * .785)), math.radians(g * 22.5)); tira_foto("cranio", 0, g)
    some(e); random.seed(8); mira(0, .62); e = vazio("eixo"); osso("femur", .50, .042, e, cabeca=1.35).location = (0, -.25, 0)
    for g in range(16): e.rotation_euler = (math.radians(20), math.radians(g * 45), math.radians(g * 22.5)); tira_foto("cranio", 1, g)
    some(e); e = vazio("eixo"); P = [V((math.cos(a) * .22, math.sin(a) * .22 - .02, .03 * math.sin(a * 2))) for a in np.linspace(-.5, 2.9, 30)]
    tubo("costela", P, [.026 * (1 - .55 * i / 29) * min(1, .5 + i / 5) for i in range(30)], MAT, e, chato=.62)
    for g in range(16): e.rotation_euler = (math.radians(g * 45), math.radians(25), math.radians(g * 22.5)); tira_foto("cranio", 2, g)
    some(e)

if "espinho" in GRUPOS:
    mira(.44, 1.18)                                              # escala no maior lado (altura)
    for forma in range(3):
        random.seed(20 + forma); e = vazio("eixo")
        n = (1, 3, 2)[forma]                                      # um grande, um trio, um par cruzado
        for k in range(n + 5):
            grande = k < n; alt = (.92 if n == 1 else (.80, .60, .52)[k]) if grande else .16 + .18 * random.random()
            ang = random.random() * 6.28; b = V((math.cos(ang), math.sin(ang), 0)) * (0 if n == 1 and grande else (.07 if grande else .11 + .05 * random.random())); incl = .30 if grande else .1
            lado = (0, -.24, .24)[k % 3] if grande and n > 1 else 0
            P = []; R = []
            for i in range(34):
                t = i / 33; P.append(V((b.x + (lado * t + b.x * t * .9) * alt, b.y + incl * 1.5 * alt * t ** 2.1 + (0 if grande else b.y * t), -.10 + (alt + .10) * t)))
                R.append((.092 if grande else .040) * (alt / .8) * (1 - t) ** .80 * (1 + (.34 * math.exp(-(t / .09) ** 2) + .16 * math.exp(-((t - .27) / .035) ** 2) + .12 * math.exp(-((t - .50) / .03) ** 2)) * (1 if grande else 0)) + .0012)
            tubo("espinho", P, R, MAT, e, S=22, rug=.07, chato=.66)
            if grande:                                            # farpas laterais
                for j in range(4):
                    i = 9 + j * 5; p = P[i]; d = V(((-1) ** j, .25, .75)).normalized(); c = .24 * (1 - i / 44) * alt
                    tubo("farpa", [p + d * c * q / 9 + V((0, 0, c * .4 * (q / 9) ** 2)) for q in range(10)], [R[i] * .50 * (1 - q / 9) ** .8 + .001 for q in range(10)], MAT, e, S=12, rug=.05)
        for d in range(8): e.rotation_euler = (0, 0, math.radians(d * 45 - 90)); tira_foto("espinho", forma, d)
        some(e)

if "lanca" in GRUPOS:                                             # sangue endurecido: três correntes torcidas que se juntam numa ponta farpada
    m = bpy.data.materials.new("sangue"); m.use_nodes = True; t = m.node_tree; b = next(x for x in t.nodes if x.type == "BSDF_PRINCIPLED"); b.inputs["Base Color"].default_value = (.30, .002, .006, 1); b.inputs["Roughness"].default_value = .10
    for nome, v in (("Coat Weight", 1.0), ("Emission Strength", .55), ("Specular IOR Level", .9)):
        if nome in b.inputs: b.inputs[nome].default_value = v
    if "Emission Color" in b.inputs: b.inputs["Emission Color"].default_value = (.42, .002, .006, 1)
    r = t.nodes.new("ShaderNodeTexNoise"); r.inputs["Scale"].default_value = 6; bp = t.nodes.new("ShaderNodeBump"); bp.inputs["Strength"].default_value = .6; bp.inputs["Distance"].default_value = .03; t.links.new(r.outputs[0], bp.inputs["Height"]); t.links.new(bp.outputs[0], b.inputs["Normal"])
    for o in bpy.data.objects:
        if o.type == "LIGHT": o.data.color = (1, .82, .78)
    mira(0, 1.90); e = vazio("eixo"); rolo = vazio("rolo", e)
    for k in range(3):
        P, R = [], []
        for i in range(60):
            q = i / 59; a = k * 2.094 + q * 6.0; ra = .066 * (1 - q) ** .9 * min(1, .35 + q * 4) + .010; P.append(V((math.cos(a) * ra, -.78 + 1.15 * q, math.sin(a) * ra))); R.append((.004 + .070 * min(1, q * 2.0) ** .8) * (1 + .14 * math.sin(q * 13 + k * 2)))
        tubo("corrente", P, R, m, rolo, S=16, rug=.12)
    P = [V((0, .26 + .62 * i / 39, 0)) for i in range(40)]; tubo("ponta", P, [.165 * min(1, i / 9 + .35) * (1 - i / 39) ** .78 + .001 for i in range(40)], m, rolo, S=20, rug=.05, chato=.55)
    for k in range(6):
        a = k * 1.047; d = V((math.cos(a), -1.15, math.sin(a) * .7)).normalized(); o_ = V((math.cos(a) * .06, .36 - .05 * (k % 2), math.sin(a) * .03)); tubo("farpa", [o_ + d * .30 * q / 11 for q in range(12)], [.040 * (1 - q / 11) ** .8 + .001 for q in range(12)], m, rolo, S=10, rug=.2)
    for d in range(16):
        e.rotation_euler = (0, 0, math.radians(d * 22.5 - 90))
        for g in range(4): rolo.rotation_euler = (0, math.radians(g * 30), 0); tira_foto("lanca", d, g)
    some(e)

if "rosto" in GRUPOS:                                             # alma que grita: crânio comprido de carne seca, olhos rasgados, boca que se abre até o peito
    import openvdb
    NX, NZ = 130, 190; gx = np.linspace(-.17, .17, NX); hh = gx[1] - gx[0]; gz = np.arange(NZ) * hh - .32; X, Y, Z = np.meshgrid(gx, gx, gz, indexing="ij"); X = np.abs(X)
    src = open(os.path.join(AQUI, "ceifador_caveira.py"), encoding="utf-8").read(); exec(src[src.index("def eli("):src.index("d = eli(")])
    cam.location = (0, -8, -.055); cam.rotation_euler = (math.radians(90), 0, 0); cam.data.ortho_scale = .46
    for o in [o for o in bpy.data.objects if o.type == "LIGHT"]: bpy.data.objects.remove(o)
    def lz(en, loc, tam): d = bpy.data.lights.new("l", "AREA"); d.energy = en; d.size = tam; q = bpy.data.objects.new("l", d); sc.collection.objects.link(q); q.location = loc; q.rotation_euler = (V((0, 0, -.03)) - V(loc)).to_track_quat("-Z", "Y").to_euler()
    lz(8, (-.12, -.75, 1.0), .25); lz(6, (.05, -.8, -.95), .25); lz(4, (.95, .15, .1), .3); lz(4, (-.95, .15, .1), .3)
    lz(9, (-.55, -1.0, .75), .18)                                  # luz principal, de lado, para o volume aparecer
    for q in range(8):
        a = (q / 7) ** .8; ab = .13 * a                            # quanto o queixo desce; a cabeça toda estica junto
        d = uni(eli((0, .018, .064), (.076, .088, .086)), eli((0, -.006, -.040 - ab * .5), (.057 - .006 * a, .070, .078 + ab * .56)), .05)
        d = uni(d, cap((.036, -.070, -.012), (.064, -.030, .004), .015, .012), .026)        # maçã do rosto
        d = uni(d, cap((.008, -.080, .030), (.058, -.058, .058), .013, .012), .016)         # sobrancelha caída no meio, de raiva
        d = uni(d, cap((0, -.080, .032), (0, -.093, -.012), .007, .009), .012)              # nariz seco
        cy = -.062 - ab * .5; mx, mz = .017 + .015 * a, .009 + ab * .52
        d = uni(d, eli((0, -.050, cy), (mx + .020, .036, mz + .020)), .020)                 # lábios repuxados
        d = tira(d, eli((.062, -.040, -.052 - ab * .35), (.020, .034, .036 + ab * .32)), .026)   # bochecha funda
        d = tira(d, eli((.082, -.030, .034), (.018, .036, .034)), .024)                     # têmpora
        d = tira(d, cap((.018, -.092, .004), (.050, -.072, .024), .012, .016), .007); d = tira(d, cap((.022, -.066, .004), (.046, -.050, .020), .014, .017), .006)     # olhos rasgados e fundos
        d = tira(d, cap((.004, -.102, -.018), (.008, -.098, -.026), .003, .005), .004)
        for t_ in (-.086, -.055, -.020): d = tira(d, eli((0, t_, cy), (mx, .034, mz)), .006)
        for s_ in range(3):                                         # pele esticada: rugas do nariz ao queixo e pés dos olhos
            x = .026 + .012 * s_ + .012 * a; d = tira(d, cap((.018 + .010 * s_, -.092 + .008 * s_, -.024), (x + .006, -.076 + .012 * s_, cy), .0010, .0026), .008); d = tira(d, cap((x + .006, -.076 + .012 * s_, cy), (.014 + .010 * s_, -.074 + .012 * s_, cy - mz - .014), .0026, .0010), .008)
            d = tira(d, cap((.014 + .014 * s_, -.086 + .008 * s_, .060 + .008 * s_), (.010 + .018 * s_, -.080 + .010 * s_, .100), .0024, .0008), .008)
        for i in range(4):                                          # presas finas nas duas bordas da boca
            x = mx * (.14 + .24 * i); zb = mz * math.sqrt(max(0, 1 - (x / mx) ** 2)); c = (.016, .024, .015, .010)[i] * (.45 + .6 * a)
            d = uni(d, cap((x, -.079 + 6 * x * x, cy + zb + .003), (x * .95, -.080 + 6 * x * x, cy + zb - c), .0046, .0009), .004); d = uni(d, cap((x * .9, -.075 + 6 * x * x, cy - zb - .003), (x * .88, -.076 + 6 * x * x, cy - zb + c * .8), .0044, .0009), .004)
        G = openvdb.FloatGrid(background=.02); G.copyFromArray(np.clip(d, -.02, .02).astype("f4"), tolerance=0); v, tr, qu = G.convertToPolygons(isovalue=0.0, adaptivity=0.0)
        v = v * hh + np.array([-.17, -.17, -.32]); f = np.concatenate([qu[:, [0, 1, 2]], qu[:, [0, 2, 3]]]); o = malha("rosto", v, f, MAT); tira_foto("rosto", 0, q); some(o)

def fosco(nome, cor, rug, brilho=None, forca=0.0, spec=.5, tinta=None):
    m = bpy.data.materials.new(nome); m.use_nodes = True; b = next(x for x in m.node_tree.nodes if x.type == "BSDF_PRINCIPLED"); b.inputs["Base Color"].default_value = (*cor, 1); b.inputs["Roughness"].default_value = rug
    for n, v in (("Emission Color", (*(brilho or (0, 0, 0)), 1)), ("Emission Strength", forca), ("Specular IOR Level", spec), ("Specular Tint", (*(tinta or (1, 1, 1)), 1))):
        if n in b.inputs: b.inputs[n].default_value = v
    return m

if "corvo" in GRUPOS:                                             # corvo batendo asas: 8 direções (sentido do jogo) x 8 quadros
    luz("AREA", 120, (.80, .66, 1), (1.2, 2.8, 2.0), .8); [setattr(o.data, "energy", o.data.energy * .45) for o in bpy.data.objects if o.type == "LIGHT" and o.data.energy > 130]
    PRE = fosco("pena", (.006, .005, .009), .38, spec=.45, tinta=(.80, .62, 1)); PRE2 = fosco("pena2", (.012, .010, .018), .46, spec=.45, tinta=(.80, .62, 1)); BICO = fosco("bico", (.030, .026, .030), .25, spec=.9)
    mira(.03, 1.20)
    def pena(base, d, nor, comp, larg, mat, pai):
        """lâmina de pena: eixo d, um pouco curva para trás, ponta arredondada"""
        d = d.normalized(); u = d.cross(nor).normalized(); w = u.cross(d); v, f = [], []; N = 12
        for i in range(N + 1):
            t = i / N; l = larg * (min(1, .35 + t * 2.2)) * math.sqrt(max(0, 1 - t ** 5)) * (1 - .25 * t); p = base + d * comp * t - w * comp * .10 * t * t
            v += [p - u * l * .62 - w * l * .18, p + w * .004, p + u * l * .38 - w * l * .14]
        for i in range(N): f += [(3 * i, 3 * i + 1, 3 * i + 4, 3 * i + 3), (3 * i + 1, 3 * i + 2, 3 * i + 5, 3 * i + 4)]
        return malha("pena", v, f, mat, pai)
    def corvo(q, pai):
        fa = 6.28319 * q / 8; a1 = math.radians(10 + 44 * math.cos(fa)); a2 = a1 + math.radians(-8 + 40 * math.cos(fa - 1.05)); ab = .5 + .5 * math.cos(fa - 1.6)    # ab: asa mais aberta na descida
        z0 = -.030 * math.cos(fa)
        P = [V((0, y, z + z0)) for y, z in ((-.20, .010), (-.15, .006), (-.08, -.004), (0, -.012), (.08, -.004), (.14, .012), (.185, .026), (.225, .030), (.255, .024))]
        tubo("corpo", P, [.010, .036, .062, .078, .074, .058, .056, .048, .020], PRE2, pai, S=18, rug=.05)
        tubo("bico", [V((0, .245 + .085 * i / 7, .024 + z0 - .020 * (i / 7) ** 2)) for i in range(8)], [.021 * (1 - i / 7) ** .7 + .001 for i in range(8)], BICO, pai, S=10, rug=0)
        for i in range(7): k = i - 3; pena(V((k * .008, -.15, .012 + z0 + .004 * abs(k))), V((k * .13, -1, -.04)), V((0, 0, 1)), .20 - .012 * abs(k), .040, PRE, pai)
        for s in (-1, 1):
            def J(x, y, z=0.0):                                   # ponto da asa: x para fora, y para a frente
                xi = min(x, .20); xo = max(0, x - .20) * (.72 + .28 * ab)
                return V((s * (.045 + math.cos(a1) * xi + math.cos(a2) * xo - math.sin(a1 if xo == 0 else a2) * z), y, .030 + z0 + math.sin(a1) * xi + math.sin(a2) * xo + math.cos(a1 if xo == 0 else a2) * z))
            tubo("osso", [J(x, .045 + .05 * math.sin(min(1, x / .20) * 3.14159 * .5) - max(0, x - .2) * .18, .006) for x in np.linspace(0, .40, 12)], [.030 * (1 - i / 14) for i in range(12)], PRE2, pai, S=10, rug=.05)
            def leque(n, x0, x1, ang0, ang1, c0, c1, larg, mat, alt):
                for i in range(n):
                    t = i / (n - 1); x = x0 + (x1 - x0) * t; g = ang0 + (ang1 - ang0) * t; c = c0 + (c1 - c0) * t; b = J(x, .070 - max(0, x - .2) * .18, alt); e_ = J(x + math.sin(g) * c, .070 - max(0, x - .2) * .18 - math.cos(g) * c, alt); nn = J(x, 0, 1) - J(x, 0, 0)
                    pena(b, e_ - b, nn, c, larg, mat, pai)
            leque(9, .02, .20, .05, .22, .19, .21, .050, PRE, 0); leque(10, .21, .40, .25, 1.22 - .25 * (1 - ab), .235, .27, .046, PRE, .002); leque(9, .02, .20, .05, .25, .10, .11, .052, PRE2, .010); leque(8, .21, .38, .3, 1.0, .11, .09, .046, PRE2, .012)
    for q in range(8):
        e = vazio("eixo"); corvo(q, e)
        for d in range(8): e.rotation_euler = (0, 0, math.radians(-d * 45 - 90)); tira_foto("corvo", d, q)
        some(e)

if "praga" in GRUPOS:                                             # gafanhoto e mosca voando: 8 direções x 4 quadros de asa cada
    luz("AREA", 120, (.85, .95, .70), (-1.0, 2.0, 2.4), 1.0); mira(0, .62)
    CASCO = fosco("casco", (.075, .060, .022), .30, spec=.8); OLHO = fosco("olho", (.20, .012, .010), .15, spec=1); ASA = fosco("asa", (.42, .40, .30), .25, spec=.8); MOS = fosco("mosca", (.014, .018, .016), .18, spec=1, tinta=(.45, 1, .75))
    def asa(pai, x, y, z, comp, larg, ang, abre):
        for s in (-1, 1):
            d = V((s * math.cos(ang) * math.sin(abre), -math.cos(abre), math.sin(ang))).normalized(); lado = d.cross(V((0, 0, 1))).normalized(); v = []; f = []
            for i in range(9): t = i / 8; l = larg * math.sin(3.14159 * min(1, .12 + t * .88)) ** .6; p = V((s * x, y, z)) + d * comp * t; v += [p - lado * l * .5, p + lado * l * .5]
            for i in range(8): f.append((2 * i, 2 * i + 1, 2 * i + 3, 2 * i + 2))
            malha("asa", v, f, ASA, pai)
    for q in range(4):
        ba = math.radians((62, 18, -28, 14)[q]); e = vazio("eixo")
        tubo("corpo", [V((0, -.22 + .36 * i / 13, -.02 + .035 * math.sin(i / 13 * 3.1))) for i in range(14)], [(.010 + .034 * math.sin(min(1, .1 + i / 13) * 2.4)) * (1 + .12 * (i % 2)) for i in range(14)], CASCO, e, S=12, rug=.08)
        tubo("cabeca", [V((0, .13 + .05 * i / 5, .002 - .03 * i / 5)) for i in range(6)], [.030, .041, .042, .038, .028, .010], CASCO, e, S=12, rug=.04)
        for s in (-1, 1):
            tubo("olho", [V((s * .030, .150 + .02 * i / 3, .016)) for i in range(4)], [.006, .017, .017, .006], OLHO, e, S=10, rug=0); tubo("antena", [V((s * (.012 + .05 * i / 7), .175 + .10 * i / 7, .012 + .05 * math.sin(i / 7 * 2))) for i in range(8)], [.004] * 8, CASCO, e, S=6, rug=0)
            jo = V((s * .085, -.13, .085)); tubo("coxa", [V((s * .030, .0, -.02)).lerp(jo, i / 7) for i in range(8)], [.022 * (1 - .65 * i / 7) for i in range(8)], CASCO, e, S=8, rug=.05); tubo("perna", [jo.lerp(V((s * .070, -.27, -.05)), i / 6) for i in range(7)], [.006] * 7, CASCO, e, S=6, rug=0)
            for k in (0, 1): tubo("pata", [V((s * .025, .07 - .05 * k, -.03)).lerp(V((s * .10, .05 - .10 * k, -.085)), i / 5) for i in range(6)], [.006] * 6, CASCO, e, S=6, rug=0)
        asa(e, .016, .06, .030, .30, .075, ba, 1.05); asa(e, .016, .02, .026, .26, .11, ba * .8, .80)
        for d in range(8): e.rotation_euler = (math.radians(14), 0, math.radians(-d * 45 - 90)); tira_foto("praga", d, q)
        some(e); e = vazio("eixo")
        tubo("corpo", [V((0, -.13 + .19 * i / 11, .0)) for i in range(12)], [.008 + .062 * math.sin(min(1, .06 + i / 11) * 3.0) ** .8 * (.82 if i in (6, 7) else 1) for i in range(12)], MOS, e, S=14, rug=.05); tubo("cabeca", [V((0, .055 + .055 * i / 5, .0)) for i in range(6)], [.030, .050, .055, .050, .036, .010], MOS, e, S=12, rug=0)
        for s in (-1, 1):
            tubo("olho", [V((s * .036, .075 + .03 * i / 3, .014)) for i in range(4)], [.010, .026, .026, .010], OLHO, e, S=10, rug=0)
            for k in (0, 1, 2): tubo("pata", [V((s * .03, .03 - .04 * k, -.04)).lerp(V((s * .11, .04 - .07 * k, -.11)), i / 5) for i in range(6)], [.005] * 6, MOS, e, S=6, rug=0)
        asa(e, .02, .03, .045, .22, .095, ba, 1.15)
        for d in range(8): e.rotation_euler = (math.radians(8), 0, math.radians(-d * 45 - 90)); tira_foto("praga", 8 + d, q)
        some(e)

def prisma(base, d, comp, raio, mat, pai, sem):
    """cristal: prisma de seis faces desiguais com ponta fora do centro"""
    R = random.Random(sem); d = d.normalized(); u = d.cross(V((0, 0, 1)) if abs(d.z) < .9 else V((1, 0, 0))).normalized(); w = d.cross(u); v, f = [], []; n = 6; an = [6.28319 * (j + .35 * (R.random() - .5)) / n for j in range(n)]; ra = [raio * (.78 + .44 * R.random()) for _ in range(n)]
    for t, k in ((0, .72), (.18, 1.0), (.66 + .08 * R.random(), .90)):
        for j in range(n): v.append(base + d * comp * (t + (.05 * (R.random() - .5) if t else 0)) + (u * math.cos(an[j]) + w * math.sin(an[j])) * ra[j] * k)
    v.append(base + d * comp + (u * (R.random() - .5) + w * (R.random() - .5)) * raio * .7)
    for i in (0, 1):
        for j in range(n): f.append((i * n + j, i * n + (j + 1) % n, (i + 1) * n + (j + 1) % n, (i + 1) * n + j))
    f += [(2 * n + j, 2 * n + (j + 1) % n, 3 * n) for j in range(n)] + [tuple(range(n))[::-1]]; o = malha("cristal", v, f, mat, pai)
    for p in o.data.polygons: p.use_smooth = False
    return o

if "casulo" in GRUPOS or "caco" in GRUPOS:                        # sangue endurecido em cristal
    m = fosco("cristal", (.36, .003, .010), .07, (.55, .004, .012), .34, spec=1); t = m.node_tree; b = next(x for x in t.nodes if x.type == "BSDF_PRINCIPLED")
    if "Coat Weight" in b.inputs: b.inputs["Coat Weight"].default_value = 1
    r = t.nodes.new("ShaderNodeTexNoise"); r.inputs["Scale"].default_value = 3.2; r.inputs["Detail"].default_value = 3; c = t.nodes.new("ShaderNodeValToRGB"); c.color_ramp.elements[0].position = .34; c.color_ramp.elements[0].color = (.050, .0, .004, 1); c.color_ramp.elements[1].position = .72; c.color_ramp.elements[1].color = (.34, .002, .008, 1)
    t.links.new(r.outputs[0], c.inputs[0]); t.links.new(c.outputs[0], b.inputs["Base Color"])
    fr = t.nodes.new("ShaderNodeLayerWeight"); fr.inputs[0].default_value = .22; ml = t.nodes.new("ShaderNodeMath"); ml.operation = "MULTIPLY"; ml.inputs[1].default_value = .75; t.links.new(fr.outputs["Facing"], ml.inputs[0]); t.links.new(ml.outputs[0], b.inputs["Emission Strength"])
    luz("AREA", 160, (1, .75, .70), (1.8, -2.6, 2.4), .5); luz("AREA", 120, (1, .35, .30), (0, 2.6, 2.2), 1.0)

if "casulo" in GRUPOS:                                            # linha 0 metade de trás, linha 1 metade da frente; coluna = quanto já cresceu
    mira(.62, 1.72); R0 = random.Random(5); L = []
    for k in range(11): a = 6.28319 * (k + .3 * (R0.random() - .5)) / 11; L.append((a, .335, 1.02 + .34 * R0.random(), .100 + .030 * R0.random(), .235, .02 * (k % 3)))     # pétalas altas que se fecham em cima
    for k in range(11): a = 6.28319 * (k + .5) / 11; L.append((a, .345, .58 + .26 * R0.random(), .085 + .03 * R0.random(), .06, .10))
    for k in range(13): a = 6.28319 * (k + .5 * R0.random()) / 13; L.append((a, .36, .24 + .20 * R0.random(), .060 + .03 * R0.random(), -.62, .20))                       # lascas tombadas para fora
    for l in (0, 1):
        for q in range(8):
            e = vazio("eixo")
            for i, (a, ra, al, gr, incl, atr) in enumerate(L):
                if (math.sin(a) >= 0) != (l == 0): continue
                g = min(1, max(0, (q + 1) / 8 * 1.32 - atr - .03 * (i % 4))) ** .75
                if g > .04: prisma(V((math.cos(a) * ra, math.sin(a) * ra, -.05)), V((-math.cos(a) * incl, -math.sin(a) * incl, 1)), al * g, gr * (.55 + .45 * g), m, e, i)
            tira_foto("casulo", l, q); some(e)

if "caco" in GRUPOS:
    mira(0, .60)
    for l in (0, 1):
        e = vazio("eixo"); prisma(V((0, -.24 + .06 * l, 0)), V((0, 1, 0)), .48 - .12 * l, .085 + .035 * l, m, e, 40 + l)
        for g in range(16): e.rotation_euler = (math.radians(g * 45), math.radians(20 + g * 67), math.radians(g * 22.5)); tira_foto("caco", l, g)
        some(e)

if "elo" in GRUPOS:                                               # corrente que se repete: dois elos por ladrilho, um de frente e um de perfil
    FE = fosco("ferro", (.035, .028, .045), .38, spec=.8); b = next(x for x in FE.node_tree.nodes if x.type == "BSDF_PRINCIPLED"); b.inputs["Metallic"].default_value = .85; b.inputs["Base Color"].default_value = (.10, .085, .13, 1)
    luz("AREA", 90, (.62, .30, 1), (0, 1.8, -1.6), 1.2); luz("AREA", 120, (.9, .85, 1), (0, -2.0, 2.2), .8); cam.rotation_euler = (math.radians(90), 0, 0); cam.location = (0, -8, 0); cam.data.ortho_scale = .50
    for k in range(-3, 4):
        P = []; h_, r_ = .085, .066
        for i in range(41):
            a = 6.28319 * i / 40; x = math.cos(a) * r_ + (h_ if math.cos(a) > 0 else -h_); y = math.sin(a) * r_; P.append(V((k * .25 + x, 0, y)) if k % 2 == 0 else V((k * .25 + x, y, 0)))
        tubo("elo", P, [.024] * 41, FE, None, S=14, rug=.22)
    tira_foto("elo", 0, 0)

if "costela" in GRUPOS:                                           # costelas que rasgam o peito e se cravam no chão: linha 0 atrás, linha 1 na frente; coluna = quanto já saiu
    mira(.46, 1.36); SAN = fosco("sangue", (.20, .001, .004), .12, spec=1)
    for l in (0, 1):
        for q in range(8):
            e = vazio("eixo"); random.seed(3)
            for k in range(10):
                a = 6.28319 * (k + .5) / 10 + .10 * (random.random() - .5); alto = .74 + .15 * random.random(); lon = .43 + .06 * random.random(); z0 = .50 + .13 * (k % 3) / 2; tor = (random.random() - .5) * .5
                if (math.sin(a) >= 0) != (l == 0): continue
                P = []
                for i in range(40):
                    t = i / 39; ra = .05 + (lon - .05) * math.sin(min(1, t * 1.25) * 1.5708) ** .9 * (1 - .30 * max(0, (t - .55) / .45) ** 2); z = z0 + (alto - z0) * math.sin(min(1, t / .42) * 1.5708) if t < .42 else alto - (alto + .10) * ((t - .42) / .58) ** 1.75; aa = a + tor * t; P.append(V((math.cos(aa) * ra, math.sin(aa) * ra, z)))
                g = min(1, max(0, (q + 1) / 8 * 1.25 - .03 * (k % 4))); n = max(3, int(40 * g)); R = [.056 * (1 - .52 * (i / 39) ** 1.6) * (1 + .20 * math.exp(-((i / 39 - .10) / .05) ** 2)) for i in range(n)]
                for i in range(n): R[i] *= min(1, (n - 1 - i) / 7 + .04) ** .7
                tubo("costela", P[:n], R, MAT, e, S=16, rug=.09, chato=.66); c = max(3, min(n, 6 + k % 3)); tubo("raiz", [p + V((0, 0, .001)) for p in P[:c]], [R[i] * (1.12 - .30 * (i / c) ** 2) for i in range(c)], SAN, e, S=16, rug=.55, chato=.68)
            tira_foto("costela", l, q); some(e)
print("FEITO")
