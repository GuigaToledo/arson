# Peças 3D das primordiais de Água: onda que se fecha e engole, coroa que abre, congela e se parte (Transposição),
# jorro (Mergulho e Eco), coração congelado e corrente de gelo negro (Dízimo). Uso:
#   blender -b --factory-startup --python primordial_agua_pecas.py -- <saida> <fecha|coroa|jorro|coracao|corrente> [px] [amostras] [so_quadro]
# fecha e coroa saem em duas metades: a = atrás do personagem, b = na frente.
import os, sys
AQUI = os.path.dirname(os.path.abspath(__file__))
exec(open(os.path.join(AQUI, "gelo_pecas.py"), encoding="utf-8").read().split("\nif QUAL in")[0])
from mathutils import kdtree, Quaternion
from mathutils.bvhtree import BVHTree
SO = ARG[4] if len(ARG) > 4 else ""; PX = PX or 400

def palco(centro, larg, w, h, el=30, fundo=.55):
    bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene
    cam = bpy.data.cameras.new("c"); cam.type = "ORTHO"; cam.ortho_scale = larg; cam.sensor_fit = "HORIZONTAL"
    co = bpy.data.objects.new("c", cam); sc.collection.objects.link(co); sc.camera = co
    e = math.radians(el); d = Vector((0, -math.cos(e), math.sin(e))); co.location = Vector(centro) + d * 12; co.rotation_euler = d.to_track_quat("Z", "Y").to_euler()
    sc.render.resolution_x, sc.render.resolution_y = w, h; sc.render.film_transparent = True
    sc.render.engine = "CYCLES"; sc.cycles.samples = AMOSTRAS; sc.cycles.use_denoising = True; sc.cycles.max_bounces = 6; placa(sc)
    sc.view_settings.view_transform = "Standard"; wd = bpy.data.worlds.new("w"); sc.world = wd; wd.use_nodes = True
    bg = next(n for n in wd.node_tree.nodes if n.type == "BACKGROUND"); bg.inputs["Color"].default_value = (.06, .18, .38, 1); bg.inputs["Strength"].default_value = fundo
    return sc

def luzes(c, f=1.):
    x, y, z = c
    luz("AREA", (.90, .97, 1.), 420 * f, (x - 3.8, y - 1.8, z + 3.6), 1., c); luz("AREA", (.25, .65, 1.), 460 * f, (x + 3.6, y + 2., z + 1.6), 1., c); luz("AREA", (.45, .45, 1.), 90 * f, (x + 2.4, y - 3.6, z), 1.6, c)

def por_na_cena(m, mats, idx=None, filtro=None):
    fs = [i for i in range(len(m.f)) if filtro is None or filtro(m.f[i])]
    usa = sorted({v for i in fs for v in m.f[i]}); de = {v: k for k, v in enumerate(usa)}
    me = bpy.data.meshes.new("m"); me.from_pydata([m.v[v] for v in usa], [], [tuple(de[v] for v in m.f[i]) for i in fs]); me.update()
    for campo, dados in (("fundo", m.fundo), ("agua", m.agua)): me.attributes.new(campo, "FLOAT", "POINT").data.foreach_set("value", [dados[v] for v in usa])
    me.polygons.foreach_set("use_smooth", [not m.chapado[i] for i in fs])
    for x in mats: me.materials.append(x)
    if idx: me.polygons.foreach_set("material_index", [idx[i] for i in fs])
    o = bpy.data.objects.new("m", me); bpy.context.scene.collection.objects.link(o); return o

def pula(nome): return bool(SO) and not SO.startswith(nome)

def foto(nome):
    if SO and nome != SO: return
    sc = bpy.context.scene; sc.render.filepath = SAIDA + "/" + nome + ".png"; bpy.ops.render.render(write_still=True)

def material_agua():
    """água de anime: fundo azul escuro, corpo turquesa translúcido, espuma branca nas pontas"""
    mt = bpy.data.materials.new("agua"); mt.use_nodes = True; nt = mt.node_tree; b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"); N = nt.nodes.new
    at = N("ShaderNodeAttribute"); at.attribute_name = "fundo"; geo = N("ShaderNodeNewGeometry")
    nz = N("ShaderNodeTexNoise"); nz.inputs["Scale"].default_value = 5.5; nz.inputs["Detail"].default_value = 8.; nz.inputs["Distortion"].default_value = 1.2; liga(nt, geo.outputs["Position"], nz.inputs["Vector"])
    so = N("ShaderNodeMath"); so.operation = "MULTIPLY_ADD"; so.inputs[1].default_value = .62; liga(nt, nz.outputs["Fac"], so.inputs[0])
    su = N("ShaderNodeMath"); su.operation = "SUBTRACT"; su.inputs[1].default_value = .31; liga(nt, at.outputs["Fac"], su.inputs[0]); liga(nt, su.outputs[0], so.inputs[2])
    rp = N("ShaderNodeValToRGB"); e = rp.color_ramp.elements; e[0].position = .13; e[0].color = (.93, .99, 1., 1); e[1].position = .97; e[1].color = (.002, .022, .15, 1)
    for p, c in ((.21, (.42, .86, 1., 1)), (.34, (.05, .52, .86, 1)), (.60, (.010, .17, .50, 1))): x = e.new(p); x.color = c
    liga(nt, so.outputs[0], rp.inputs[0]); liga(nt, rp.outputs[0], b.inputs["Base Color"]); liga(nt, rp.outputs[0], b.inputs["Emission Color"]); b.inputs["Emission Strength"].default_value = .22
    b.inputs["Roughness"].default_value = .10; b.inputs["IOR"].default_value = 1.33; b.inputs["Transmission Weight"].default_value = .25; b.inputs["Coat Weight"].default_value = .8; b.inputs["Coat Roughness"].default_value = .03
    bp = N("ShaderNodeBump"); bp.inputs["Strength"].default_value = .35; bp.inputs["Distance"].default_value = .06; liga(nt, nz.outputs["Fac"], bp.inputs["Height"]); liga(nt, bp.outputs[0], b.inputs["Normal"]); return mt

def gota3d(m, p, r, v=None):
    """gota esticada no rumo v"""
    v = (v or Vector((0, 0, 1))).normalized(); u = v.orthogonal().normalized(); w = v.cross(u); base = len(m.v); K, N = 8, 6
    for i in range(N + 1):
        a = math.pi * i / N; e = -math.cos(a) * r * (1.9 if i < N / 2 else 1.1); q = math.sin(a) * r
        for k in range(K): m.põe(Vector(p) + v * e + (u * math.cos(TAU * k / K) + w * math.sin(TAU * k / K)) * q, .16 + .25 * (i / N))
    for i in range(N):
        for k in range(K): a = base + i * K + k; b = base + i * K + (k + 1) % K; m.face((a, b, b + K, a + K))

def petalas(m, r0, L, curva, torce, n, sem, grossa=.085, fino=2.2, base=.42):
    """anel de línguas de onda: cada uma sobe do chão e se enrola (curva > 0 para fora, < 0 para dentro)"""
    NA, NV = 1300, 50; b0 = len(m.v); rn = random.Random(sem); var = [(rn.uniform(.72, 1.12), rn.uniform(-.22, .22), rn.uniform(.85, 1.2)) for _ in range(n)]; pontas = []
    lados = []
    for i in range(NA):
        a = TAU * i / NA; c = a / TAU * n; k = int(c) % n; f = c - int(c); alt, des, cur = var[k]; prox = var[(k + 1) % n]
        x = abs(f - .5 - des * .5 * math.sin(math.pi * f)) * 2; lin = max(0., 1 - x ** 1.5) ** (1 / fino * 1.6)
        comp = L * (base + (1 - base) * lin * alt) ; dd = f * 7 + .6 * math.sin(f * 9 + k); dedo = (1 - abs(2 * (dd - math.floor(dd)) - 1)) ** 1.5; comp *= 1 + .26 * dedo * (.45 + .8 * noise.noise(Vector((a * 9, sem, 0))) + .35) - .06; suave = liso(0, .18, min(f, 1 - f)); cu = curva * (1 + (cur - 1) * suave) * (.55 + .45 * lin)
        lados.append((a, comp, cu, lin, f, dedo))
    for lado in (0, 1):
        for j in range(NV + 1):
            s = j / NV
            for a, comp, cu, lin, f, dedo in lados:
                # perfil: integra a curvatura crescente ao longo da língua
                r = z = 0.; P = 14
                for q in range(P): t = s * (q + .5) / P; ph = -.28 * (1 if curva < 0 else -1) + cu * t ** 1.7; r += math.sin(ph) * comp * s / P; z += math.cos(ph) * comp * s / P
                ph = -.28 * (1 if curva < 0 else -1) + cu * s ** 1.7; g = grossa * (1 - s) ** .55 * (.55 + .6 * lin) + .004
                ru = 1 - abs(math.sin(f * math.pi * 5 + s * 3 + sem)); ru = ru * .02 * math.sin(math.pi * min(1, s * 1.1))
                sg = 1 if lado == 0 else -1; nr, nz_ = math.cos(ph) * (g + ru) * sg, -math.sin(ph) * (g + ru) * sg
                R_, Z_ = r0 + r + nr, max(z + nz_, -.02 if j < 2 else 0); aa = a + torce * s * s; R_ = max(R_, .012)
                m.põe((R_ * math.cos(aa), R_ * math.sin(aa), Z_), max(0., .95 - .62 * s ** .9 + .30 * (ru / .035) * (1 - s * .6) - (.08 if lado else 0.) - .55 * liso(.74, .97, s + .10 * dedo + .10 * noise.noise(Vector((a * 14, s * 9, sem))))), .0)
                if lado == 0 and j == NV and lin > .985 and (not pontas or abs(pontas[-1][3] - a) > .2): pontas.append((Vector((R_ * math.cos(aa), R_ * math.sin(aa), Z_)), Vector((math.sin(ph) * math.cos(aa), math.sin(ph) * math.sin(aa), math.cos(ph))), comp, a))
    W = NA * (NV + 1)
    for lado in (0, 1):
        for j in range(NV):
            for i in range(NA):
                k = (i + 1) % NA; q = (b0 + lado * W + j * NA + i, b0 + lado * W + j * NA + k, b0 + lado * W + (j + 1) * NA + k, b0 + lado * W + (j + 1) * NA + i); m.face(q if lado == 0 else q[::-1])
    for i in range(NA): k = (i + 1) % NA; t = b0 + NV * NA; m.face((t + i, t + k, t + W + k, t + W + i))
    return pontas

def metades(m, mats, nome, idx=None):
    for sufixo, sinal in (("a", 1), ("b", -1)):
        o = por_na_cena(m, mats, idx, lambda f: sum(m.v[i][1] for i in f) * sinal > 0); foto(nome + sufixo); bpy.data.objects.remove(o)

def onda(m, p0, v0, comp, larg, queda, puxa, sem, fino=.30):
    """língua de onda larga e achatada: sobe, é puxada para o eixo (puxa > 0) ou para fora (< 0) e desaba"""
    N, K = 34, 16; base = len(m.v); p, v = Vector(p0), Vector(v0).normalized(); passo = comp / N; pts = []
    for i in range(N + 1):
        t = i / N; w = larg * (.62 + .60 * math.sin(math.pi * min(1, t * 1.2 + .10)) ** .8) * (1 - t) ** .62 + .002; ra = Vector((p.x, p.y, 0)); ra = ra.normalized() if ra.length > .03 else Vector((0, 0, 0))
        lado = v.cross(Vector((0, 0, 1))); lado = lado.normalized() if lado.length > .05 else Vector((-ra.y, ra.x, 0)); lado = lado if lado.dot(Vector((-ra.y, ra.x, 0))) >= 0 else -lado; nn = lado.cross(v).normalized()
        for k in range(K):
            a = TAU * k / K; o = 1 + .34 * noise.noise(Vector((math.cos(a) * 1.7, math.sin(a) * 1.7, t * 7 + sem))); rs = 1 + .5 * noise.noise(Vector((math.cos(a) * 5, sem, t * 2)))
            m.põe(p + lado * math.cos(a) * w * o + nn * math.sin(a) * w * fino * o * rs, max(0., .90 * (1 - t) ** 1.05 + .16 * (rs - 1) + .05))
        pts.append((p.copy(), v.copy())); v = (v + (Vector((0, 0, -queda * (.3 + 1.9 * t))) - ra * puxa * (.25 + 1.5 * t)) * passo).normalized(); p = p + v * passo; p.z = max(p.z, -.02 if i < 2 else .015)
    for i in range(N):
        for k in range(K): a = base + i * K + k; b = base + i * K + (k + 1) % K; m.face((a, b, b + K, a + K))
    m.face([base + N * K + k for k in range(K)]); return pts

def fecha():
    for q, (L, r0, puxa, queda, sobe, sw) in enumerate(((.42, .86, -.4, 1.6, .9, .5), (.90, .84, .5, .6, 1.4, .5), (1.50, .76, 1.0, .4, 1.8, .5), (2.05, .68, 1.45, .6, 2.0, .6), (2.0, .56, 1.9, 1.3, 1.7, .85), (1.05, .46, 1.2, 3.2, .9, 1.2))):
        if pula("fecha_%02d" % q): continue
        c = (0, 0, .72); palco(c, 2.9, PX, PX); luzes(c); m = Malha(); rn = random.Random(4)
        for i in range(44):
            a = TAU * (i + rn.uniform(-.25, .25)) / 44; d = Vector((math.cos(a), math.sin(a), 0)); tg = Vector((-d.y, d.x, 0)); fora = i % 2; k = rn.uniform(.55, 1.12) * (.62 if fora else 1.)
            pt = onda(m, d * r0 * (1.10 if fora else 1.) * rn.uniform(.95, 1.05), d * (.35 if fora else .12) + tg * sw * rn.uniform(.5, 1.2) + Vector((0, 0, sobe)), L * k, rn.uniform(.075, .15), queda * (1.8 if fora else 1.), puxa * (.35 if fora else 1.), i * 3.7)
            for _ in range(2): p, v = pt[rn.randrange(22, 34)]; gota3d(m, p + Vector((rn.gauss(0, .07), rn.gauss(0, .07), rn.uniform(.02, .16))), rn.uniform(.010, .028), v)
        metades(m, [material_agua()], "fecha_%02d" % q)

def partir(m, seeds, t, forca, sem, grav=1.9, centro=Vector((0, 0, .4)), chao=.01):
    """separa a malha em cacos (célula mais próxima) e joga cada um para fora"""
    kd = kdtree.KDTree(len(seeds)); [kd.insert(s, i) for i, s in enumerate(seeds)]; kd.balance(); rn = random.Random(sem); info = []
    for s in seeds:
        d = (s - centro); d.z *= .6; d = d.normalized() if d.length > 1e-3 else Vector((0, 0, 1)); v = d * rn.uniform(.8, 1.9) * forca + Vector((0, 0, rn.uniform(.5, 1.5) * forca))
        info.append((v, Quaternion(Vector((rn.gauss(0, 1), rn.gauss(0, 1), rn.gauss(0, 1))).normalized(), rn.uniform(-5, 5) * t), 1 - rn.uniform(.1, .45) * min(1, t * 1.6)))
    n = Malha(); mapa = {}
    for f, ch in zip(m.f, m.chapado):
        c = Vector((0, 0, 0))
        for i in f: c += Vector(m.v[i])
        _, k, _ = kd.find(c / len(f)); ids = []
        for i in f:
            if (i, k) not in mapa:
                v, r, e = info[k]; s = seeds[k]; p = r @ ((Vector(m.v[i]) - s) * e) + s + v * t + Vector((0, 0, -grav * t * t)); p.z = max(p.z, chao); mapa[(i, k)] = n.põe(p, m.fundo[i], m.agua[i])
            ids.append(mapa[(i, k)])
        n.face(ids, ch)
    return n

def linguas_coroa(m, q):
    k, r0, queda, fora = ((.30, .52, .4, .5), (.62, .62, .5, .7), (.92, .70, .9, .9), (1.12, .76, 1.2, 1.), (1.18, .80, 1.55, 1.05))[q]; rn = random.Random(17); fim = []
    for i in range(38):
        a = TAU * (i + rn.uniform(-.35, .35)) / 38; d = Vector((math.cos(a), math.sin(a), 0)); tg = Vector((-d.y, d.x, 0)); g = i % 3 == 0; L = k * (rn.uniform(1.25, 1.65) if g else rn.uniform(.5, 1.05))
        pt = onda(m, d * r0 * rn.uniform(.92, 1.08), d * fora * rn.uniform(.45, .85) + tg * rn.uniform(-.25, .35) + Vector((0, 0, 1.35)), L, rn.uniform(.10, .17) if g else rn.uniform(.05, .10), queda * rn.uniform(.8, 1.2), -.35, i * 2.9, .34)
        fim.append((pt[-1][0], pt[-1][1], L, a, pt))
    return fim

def coroa():
    C = (0, 0, .50); LARG = 4.6; W, H = PX, PX * 3 // 4
    for q, (L, curva, r0) in enumerate(((.38, .35, .50), (.85, .7, .60), (1.30, 1.1, .68), (1.62, 1.65, .74), (1.72, 2.05, .78))):
        if pula("coroa_%02d" % (q)): continue
        palco(C, LARG, W, H); luzes(C); m = Malha(); petalas(m, r0, L * .52, curva * .8, .12, 12, 8, .085, base=.34); pt = linguas_coroa(m, q); rn = random.Random(q)
        for p, d, comp, a, _ in pt:
            for k in range(2): gota3d(m, p + d * rn.uniform(.06, .34) + Vector((0, 0, rn.uniform(-.05, .12))), rn.uniform(.012, .034), d)
        metades(m, [material_agua()], "coroa_%02d" % q)
    m = Malha(); petalas(m, .78, 1.72 * .52, 2.05 * .8, .12, 12, 8, .085, base=.34); pt = linguas_coroa(m, 4); rn = random.Random(3)
    for p, d, comp, a, ps in pt:
        for z in (15, 20, 25, 29, 32):
            if comp > .7 and rn.random() < .8: pingente(m, ps[z][0] + Vector((rn.gauss(0, .02), rn.gauss(0, .02), -.01)), rn.uniform(.08, .30), rn.uniform(.016, .034), rn.uniform(0, 9))
    for i in range(46):
        a = rn.uniform(0, TAU); d = Vector((math.cos(a), math.sin(a), 0)); cristal(m, d * rn.uniform(.86, 1.12), d * rn.uniform(.5, 1.3) + Vector((0, 0, 1)), rn.uniform(.16, .46), rn.uniform(.03, .065), rn.uniform(0, 9))
    sd = random.Random(12); seeds = [Vector(m.v[sd.randrange(len(m.v))]) for _ in range(210)]
    for q, t in enumerate((0, .10, .24, .42, .64)):
        if pula("coroa_%02d" % (5 + q)): continue
        palco(C, LARG, W, H); luzes(C); metades(m if t == 0 else partir(m, seeds, t, 1.15, 5), [material_gelo()], "coroa_%02d" % (5 + q))

def jorro():
    """coluna torcida que sobe, abre em línguas e desaba"""
    for q, (k, ab, vivo) in enumerate(((.30, .15, 1.), (.68, .25, 1.), (1., .45, 1.), (1.08, .85, .85), (1., 1.35, .55), (.85, 1.8, .25))):
        if pula("jorro_%02d" % (q)): continue
        c = (0, 0, .82); palco(c, 2.4, PX * 4 // 5, PX); luzes(c); m = Malha(); rn = random.Random(7)
        for i in range(27):
            a = TAU * i * 10 / 27 + rn.uniform(-.2, .2); d = Vector((math.cos(a), math.sin(a), 0)); al = rn.uniform(.75, 1.75) * k; g = rn.uniform(.06, .13) * (.35 + .65 * vivo)
            lingua(m, d * .24 * rn.uniform(.35, 1.15) + Vector((0, 0, -.03)), d * ab * rn.uniform(.35, .8) + Vector((-d.y, d.x, 0)) * .22 + Vector((0, 0, 1.6)), al, g, .5 + 1.5 * ab, rn.uniform(1, 2.6), i * 2.7)
        for _ in range(60):
            a = rn.uniform(0, TAU); r = rn.uniform(.05, .35 + .5 * ab) ; h = rn.uniform(.1, 1.75) * k; gota3d(m, Vector((r * math.cos(a), r * math.sin(a), h)), rn.uniform(.010, .034), Vector((math.cos(a) * ab, math.sin(a) * ab, 1.2 - ab)))
        por_na_cena(m, [material_agua()]); foto("jorro_%02d" % q)

# ------------------------------------------------------------------ coração congelado
def material_coracao():
    """gelo fundo com brasa de sangue presa por dentro; geada nas saliências"""
    mt = bpy.data.materials.new("cor"); mt.use_nodes = True; nt = mt.node_tree; b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"); N = nt.nodes.new; tc = N("ShaderNodeTexCoord")
    n = N("ShaderNodeTexNoise"); n.inputs["Scale"].default_value = 3.2; n.inputs["Detail"].default_value = 9; n.inputs["Distortion"].default_value = .8; liga(nt, tc.outputs["Object"], n.inputs["Vector"])
    vo = N("ShaderNodeTexVoronoi"); vo.feature = "DISTANCE_TO_EDGE"; vo.inputs["Scale"].default_value = 3.4; liga(nt, tc.outputs["Object"], vo.inputs["Vector"])
    rp = N("ShaderNodeValToRGB"); e = rp.color_ramp.elements; e[0].position = .30; e[0].color = (.012, .030, .11, 1); e[1].position = .74; e[1].color = (.78, .93, 1., 1)
    for p, c in ((.47, (.045, .16, .40, 1)), (.60, (.20, .50, .80, 1))): x = e.new(p); x.color = c
    liga(nt, n.outputs["Fac"], rp.inputs[0]); liga(nt, rp.outputs[0], b.inputs["Base Color"])
    lw = N("ShaderNodeLayerWeight"); lw.inputs[0].default_value = .35; iv = N("ShaderNodeMapRange"); iv.inputs["From Min"].default_value = .55; iv.inputs["From Max"].default_value = .05; liga(nt, lw.outputs["Facing"], iv.inputs[0])
    es = N("ShaderNodeMapRange"); es.inputs["From Min"].default_value = .50; es.inputs["From Max"].default_value = .30; es.inputs["To Max"].default_value = .8; liga(nt, n.outputs["Fac"], es.inputs[0])
    mu = N("ShaderNodeMath"); mu.operation = "MULTIPLY"; liga(nt, iv.outputs[0], mu.inputs[0]); liga(nt, es.outputs[0], mu.inputs[1])
    ra = N("ShaderNodeMapRange"); ra.inputs["From Min"].default_value = .035; ra.inputs["From Max"].default_value = .0; ra.inputs["To Max"].default_value = .0; liga(nt, vo.outputs["Distance"], ra.inputs[0])
    ad = N("ShaderNodeMath"); ad.operation = "ADD"; liga(nt, mu.outputs[0], ad.inputs[0]); liga(nt, ra.outputs[0], ad.inputs[1]); b.inputs["Emission Color"].default_value = (1., .012, .05, 1); liga(nt, ad.outputs[0], b.inputs["Emission Strength"])
    b.inputs["Roughness"].default_value = .16; b.inputs["Coat Weight"].default_value = 1.; b.inputs["Coat Roughness"].default_value = .05; b.inputs["Subsurface Weight"].default_value = .2; b.inputs["Subsurface Radius"].default_value = (.12, .05, .12)
    bp = N("ShaderNodeBump"); bp.inputs["Strength"].default_value = .5; bp.inputs["Distance"].default_value = .05; liga(nt, n.outputs["Fac"], bp.inputs["Height"]); liga(nt, bp.outputs[0], b.inputs["Normal"]); return mt

def brilho_mat(cor, f):
    mt = bpy.data.materials.new("b"); mt.use_nodes = True; b = next(n for n in mt.node_tree.nodes if n.type == "BSDF_PRINCIPLED"); b.inputs["Base Color"].default_value = (*cor, 1); b.inputs["Emission Color"].default_value = (*cor, 1); b.inputs["Emission Strength"].default_value = f; b.inputs["Roughness"].default_value = .2; return mt

def tubo(m, pts, raios, K=16, fundo=.4):
    base = len(m.v); d0 = (pts[1] - pts[0]).normalized(); n = d0.orthogonal().normalized()
    for i, p in enumerate(pts):
        d = pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]; d = d.normalized() if d.length > 1e-6 else d0; n = (n - d * n.dot(d)).normalized(); c = d.cross(n)
        for j in range(K): a = TAU * j / K; m.põe(p + (n * math.cos(a) + c * math.sin(a)) * raios[i], fundo)
    for i in range(len(pts) - 1):
        for j in range(K): k = (j + 1) % K; m.face((base + i * K + j, base + i * K + k, base + (i + 1) * K + k, base + (i + 1) * K + j))
    m.face([base + j for j in range(K)][::-1]); m.face([base + (len(pts) - 1) * K + j for j in range(K)])

def curva(ps, n=24):
    """Catmull-Rom pelos pontos"""
    ps = [Vector(p) for p in ps]; q = [ps[0] * 2 - ps[1]] + ps + [ps[-1] * 2 - ps[-2]]; out = []
    for i in range(1, len(q) - 2):
        for k in range(n): t = k / n; a, b, c, d = q[i - 1:i + 3]; out.append(.5 * ((2 * b) + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return out + [ps[-1]]

def corpo_coracao(bate):
    """bate 0..1: ventrículos apertam e átrios enchem"""
    m = Malha(); v = 1 - .09 * bate; at = 1 + .10 * bate
    def bola(c, r, esc, func=None):
        bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=5, radius=1.); b = len(m.v)
        for x in bm.verts: p = Vector((x.co.x * esc[0], x.co.y * esc[1], x.co.z * esc[2])) * r; p = func(p) if func else p; m.põe(p + Vector(c))
        for f in bm.faces: m.face([b + x.index for x in f.verts])
        bm.free()
    def ventre(p):
        k = liso(.25, -.85, p.z); p.x *= 1 - .52 * k; p.y *= 1 - .45 * k; p.x += .34 * k * k + .05; p.z -= .10 * k; return p
    bola((0, 0, 0), v, (.66, .56, .86), ventre); bola((-.24, -.14, .06), v, (.44, .42, .58), lambda p: Vector((p.x + .25 * liso(.2, -.6, p.z), p.y, p.z)))
    bola((-.47, -.04, .52), at, (.27, .30, .33)); bola((.43, .08, .56), at, (.29, .27, .24)); bola((-.33, -.28, .60), at, (.17, .13, .20)); bola((.52, -.14, .54), at, (.16, .13, .13))
    tubo(m, curva([(-.05, .0, .35), (-.12, -.02, .80), (-.05, .04, 1.14), (.20, .12, 1.27), (.46, .22, 1.14), (.55, .30, .80), (.54, .34, .45)]), [.185 - .045 * i / 144 for i in range(145)], 22)          # aorta
    for x, y, dx in ((-.02, .05, -.10), (.16, .11, .02), (.34, .17, .13)): tubo(m, curva([(x, y, 1.15), (x + dx * .5, y, 1.42), (x + dx, y - .02, 1.62)]), [.072 - .012 * i / 48 for i in range(49)], 14)
    tubo(m, curva([(.02, -.26, .30), (.10, -.30, .66), (.26, -.18, .90), (.52, -.04, .96), (.80, .02, .92)]), [.165 - .05 * i / 96 for i in range(97)], 20)                                             # pulmonar
    tubo(m, curva([(-.46, .02, .5), (-.45, .04, .95), (-.42, .06, 1.38)]), [.115] * 49, 18); tubo(m, curva([(-.42, .10, .2), (-.40, .16, -.45), (-.36, .18, -.72)]), [.10 - .02 * i / 48 for i in range(49)], 16)  # cavas
    for y in (.02, .16): tubo(m, curva([(.45, y, .60), (.72, y + .04, .64), (.92, y + .06, .60)]), [.07] * 49, 14)
    o = por_na_cena(m, []); md = o.modifiers.new("r", "REMESH"); md.mode = "VOXEL"; md.voxel_size = .022; md.use_smooth_shade = True; s = o.modifiers.new("s", "SMOOTH"); s.factor = .5; s.iterations = 9
    dg = bpy.context.evaluated_depsgraph_get(); me = bpy.data.meshes.new_from_object(o.evaluated_get(dg)); bpy.data.objects.remove(o)
    return me

def coronarias(me, sem=4):
    """vasos rasteiros grudados na superfície"""
    bvh = BVHTree.FromPolygons([v.co for v in me.vertices], [tuple(p.vertices) for p in me.polygons]); m = Malha(); rn = random.Random(sem)
    def anda(p, d, comp, r, nivel):
        pts, n = [], int(comp / .03)
        for i in range(n):
            q, nn, _, _ = bvh.find_nearest(p); 
            if q is None: break
            pts.append(q + nn * r * .35); d = (d - nn * d.dot(nn)).normalized(); d = (d + Vector((rn.gauss(0, .16), rn.gauss(0, .1), rn.gauss(-.02, .12)))).normalized(); p = q + d * .03
            if nivel < 3 and i > 3 and rn.random() < .11: e = nn.cross(d) * rn.choice((-1, 1)); anda(q, d * .7 + e, comp * rn.uniform(.35, .55), r * .62, nivel + 1)
        if len(pts) > 3: tubo(m, pts, [r * (1 - .75 * i / len(pts)) for i in range(len(pts))], 8, .3)
    anda(Vector((.10, -.62, .42)), Vector((.25, 0, -1)), 1.35, .026, 0); anda(Vector((-.18, -.62, .42)), Vector((-.7, 0, -.7)), 1.2, .023, 0); anda(Vector((.30, -.55, .40)), Vector((1, 0, -.35)), 1.1, .021, 0); anda(Vector((-.10, -.65, .1)), Vector((-.2, 0, -1)), .9, .018, 1)
    return m

def coracao():
    C = (.06, 0, .30); L = 3.1
    def cena(L=L): palco(C, L, PX, PX, 8, .5); luz("AREA", (.92, .97, 1.), 300, (-3., -3., 3.6), 1., C); luz("AREA", (.25, .60, 1.), 420, (3.2, 2., 2.2), 1., C); luz("AREA", (1., .10, .16), 60, (.4, -2.4, -2.2), .8, C)
    def geada3d():
        m = Malha(); rn = random.Random(9)
        for c, d0, n, t in (((-.62, -.10, .30), (-1, -.3, .3), 11, .34), ((.52, -.05, -.30), (1, -.3, -.2), 9, .30), ((-.45, 0, 1.32), (-.2, 0, 1), 6, .26), ((.18, 0, -.92), (.1, -.2, -1), 9, .36), ((.86, 0, .85), (1, 0, .3), 6, .24)):
            for _ in range(n): d = Vector(d0) + Vector((rn.gauss(0, .5), rn.gauss(-.2, .4), rn.gauss(0, .5))); cristal(m, Vector(c) + Vector((rn.uniform(-.12, .12), rn.uniform(-.1, .1), rn.uniform(-.12, .12))), d, t * rn.uniform(.5, 1.25), rn.uniform(.025, .055), rn.uniform(0, 9))
        return m
    for q, b in enumerate((0., .45, 1., .6, .2)):
        if pula("coracao_%02d" % (q)): continue
        cena(); me = corpo_coracao(b); o = bpy.data.objects.new("c", me); bpy.context.scene.collection.objects.link(o); me.materials.clear(); me.materials.append(material_coracao())
        por_na_cena(coronarias(me), [brilho_mat((.85, .02, .06), .55 + 2.4 * b)]); por_na_cena(geada3d(), [material_gelo()]); foto("coracao_%02d" % q)
    cena(); me = corpo_coracao(0.); m = Malha(); [m.põe(v.co, .3) for v in me.vertices]; [m.face(p.vertices) for p in me.polygons]; rn = random.Random(2); seeds = [Vector(m.v[rn.randrange(len(m.v))]) for _ in range(95)]
    for q, t in enumerate((.05, .16, .32, .52)):
        if pula("coracao_%02d" % (5 + q)): continue
        cena(L * 1.7); o = por_na_cena(partir(m, seeds, t, 1.5, 6, .9, Vector((0, .1, .25)), -9), [material_coracao()]); s = o.modifiers.new("g", "SOLIDIFY"); s.thickness = .11; s.offset = -1
        por_na_cena(partir(geada3d(), seeds, t, 1.7, 6, .9, Vector((0, .1, .25)), -9), [material_gelo()]); foto("coracao_%02d" % (5 + q))

def corrente():
    """trecho que se repete na horizontal: elos de gelo escuro com geada, sem pingentes (de perto embolavam)"""
    P = 1.36; C = (0, 0, 0); palco(C, P * 2, PX * 2, PX * 2 // 4, 0, .7); mt = bpy.data.materials.new("negro"); mt.use_nodes = True; nt = mt.node_tree; b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"); N = nt.nodes.new
    at = N("ShaderNodeAttribute"); at.attribute_name = "fundo"; rp = N("ShaderNodeValToRGB"); e = rp.color_ramp.elements; e[0].position = .15; e[0].color = (.70, .90, 1., 1); e[1].position = .55; e[1].color = (.030, .085, .19, 1); x = e.new(.32); x.color = (.16, .38, .62, 1)
    liga(nt, at.outputs["Fac"], rp.inputs[0]); liga(nt, rp.outputs[0], b.inputs["Base Color"]); b.inputs["Roughness"].default_value = .12; b.inputs["Coat Weight"].default_value = 1.
    m = Malha(); g = Malha()
    for i in range(-3, 4):
        cx = i * P / 2; vira = i % 2; rn = random.Random(vira * 7 + 1); NU, K = 90, 18; b0 = len(m.v); a_, b_ = .30, .20
        for u in range(NU):
            t = TAU * u / NU; ct, st = math.cos(t), math.sin(t); p = Vector((a_ * (abs(ct) ** .7) * (1 if ct > 0 else -1) * 1.38, 0, b_ * (abs(st) ** .8) * (1 if st > 0 else -1))); d = Vector((-st * a_ * 1.2, 0, ct * b_)).normalized(); n = Vector((0, 1, 0)); c = d.cross(n)
            for k in range(K):
                a = TAU * k / K; r = .082 * (1 + .30 * noise.noise(Vector((ct * 2 + vira * 5, st * 2, k * .5)))); q = p + (n * math.cos(a) + c * math.sin(a)) * r
                if vira: q = Vector((q.x, -q.z * .95, q.y))
                m.põe(q + Vector((cx, 0, 0)), .62 - .62 * liso(.05, .75, (q - p).normalized().z if not vira else math.sin(a) * .9) * liso(-.12, .16, noise.noise(q * 6 + Vector((vira * 3, 0, 0))) + .5 * noise.noise(q * 19)))
        for u in range(NU):
            for k in range(K): a = b0 + u * K + k; bb = b0 + u * K + (k + 1) % K; c2 = b0 + ((u + 1) % NU) * K + (k + 1) % K; d2 = b0 + ((u + 1) % NU) * K + k; m.face((a, bb, c2, d2))
        for _ in range(3): x = rn.uniform(-.3, .3); cristal(g, Vector((cx + x, -.05, .20 if not vira else .05)), Vector((rn.uniform(-.7, .7), -.3, 1)), rn.uniform(.10, .22), rn.uniform(.018, .034), rn.uniform(0, 9))
        for _ in range(5): x = rn.uniform(-.26, .26); pingente(g, Vector((cx + x, -.02, -.24 if not vira else -.05)), rn.uniform(.10, .22), rn.uniform(.018, .032), rn.uniform(0, 9))
    por_na_cena(m, [mt]); luz("AREA", (.90, .97, 1.), 260, (-2.5, -3., 3.5), 1., C); luz("AREA", (.25, .60, 1.), 260, (2.5, 1.5, -2), 1., C); foto("corrente_00")

{"fecha": fecha, "coroa": coroa, "jorro": jorro, "coracao": coracao, "corrente": corrente}[QUAL]()
