# Peças 3D das magias do Necromancer (níveis 8 a 36), na câmera 2:1 do jogo. Processador, metade dos núcleos.
# grupos: cranio (16 giros + 16 de osso longo + 16 de costela), espinho (3 formas x 8 direções), lanca (16 direções x 4 giros), rosto (8 quadros, a boca abre)
# uso: blender -b --factory-startup --python necro_pecas.py -- <pasta> <grupo>[,<grupo>]     depois: python necro_pecas.py <pasta> <pasta das folhas>
import sys, os, math, random
FOLHAS = {"cranio": (160, 160, 16, 3), "espinho": (176, 224, 8, 3), "lanca": (160, 160, 4, 16), "rosto": (320, 384, 8, 1)}     # larg, alt, colunas, linhas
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
print("FEITO")
