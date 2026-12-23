# Peças 3D das misturas de Terra (Terra + Natureza): raiz-broca com ponta de pedra e árvores que nascem,
# viram pedra e se partem. Uso:
#   blender -b --factory-startup --python floresta_pecas.py -- <saida> <raiz|arvore0|arvore1> [px] [amostras] [so_quadro]
# raiz: 8 quadros do giro (+x é o rumo). arvoreN: m00-m09 crescendo, p00 pedra, q00-q07 se partindo.
import bpy, bmesh, math, sys, random
from mathutils import Vector, Quaternion, noise
ARG = sys.argv[sys.argv.index("--") + 1:]
SAIDA, QUAL = ARG[0], ARG[1]
PX = int(ARG[2]) if len(ARG) > 2 else 320
AM = int(ARG[3]) if len(ARG) > 3 else 48
SO = ARG[4] if len(ARG) > 4 else ""
TAU = 2 * math.pi

def palco(centro, largura, w, h, el):
    bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene
    cam = bpy.data.cameras.new("c"); cam.type = "ORTHO"; cam.ortho_scale = largura; cam.sensor_fit = "HORIZONTAL"
    co = bpy.data.objects.new("c", cam); sc.collection.objects.link(co); sc.camera = co
    e = math.radians(el); d = Vector((0, -math.cos(e), math.sin(e)))
    co.location = Vector(centro) + d * 12; co.rotation_euler = d.to_track_quat("Z", "Y").to_euler()
    sc.render.resolution_x, sc.render.resolution_y = w, h; sc.render.film_transparent = True
    sc.render.engine = "CYCLES"; sc.cycles.samples = AM; sc.cycles.use_denoising = True; sc.cycles.max_bounces = 4
    sc.view_settings.view_transform = "Standard"
    pr = bpy.context.preferences.addons["cycles"].preferences
    for t in ("OPTIX", "CUDA"):
        try:
            pr.compute_device_type = t; pr.get_devices()
            if any(x.type == t for x in pr.devices):
                for x in pr.devices: x.use = x.type == t
                sc.cycles.device = "GPU"; break
        except Exception as ex: print("sem", t, ex)
    wd = bpy.data.worlds.new("w"); sc.world = wd; wd.use_nodes = True
    bg = next(n for n in wd.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs["Color"].default_value = (.42, .5, .62, 1); bg.inputs["Strength"].default_value = .42
    return sc

def luz(cor, forca, onde, tam, alvo):
    l = bpy.data.lights.new("l", "AREA"); l.energy = forca; l.color = cor; l.size = tam
    o = bpy.data.objects.new("l", l); bpy.context.scene.collection.objects.link(o); o.location = onde
    o.rotation_euler = (Vector(onde) - Vector(alvo)).to_track_quat("Z", "Y").to_euler()

def material(nome, cores, esc, bump, estica=(1, 1, 1), rug=.85, brilho=None):
    """cores: 3 tons (fundo, meio, topo) por ruído; bump por ruído fino + células"""
    mt = bpy.data.materials.new(nome); mt.use_nodes = True; nt = mt.node_tree
    b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"); b.inputs["Roughness"].default_value = rug
    if brilho:
        b.inputs["Base Color"].default_value = (*brilho[0], 1); b.inputs["Emission Color"].default_value = (*brilho[0], 1)
        b.inputs["Emission Strength"].default_value = brilho[1]; return mt
    tc = nt.nodes.new("ShaderNodeTexCoord"); mp = nt.nodes.new("ShaderNodeMapping"); mp.inputs["Scale"].default_value = estica
    nt.links.new(tc.outputs["Object"], mp.inputs[0])
    n = nt.nodes.new("ShaderNodeTexNoise"); n.inputs["Scale"].default_value = esc; n.inputs["Detail"].default_value = 9; n.inputs["Roughness"].default_value = .62
    nt.links.new(mp.outputs[0], n.inputs["Vector"])
    vo = nt.nodes.new("ShaderNodeTexVoronoi"); vo.feature = "DISTANCE_TO_EDGE"; vo.inputs["Scale"].default_value = esc * .8
    nt.links.new(mp.outputs[0], vo.inputs["Vector"])
    rp = nt.nodes.new("ShaderNodeValToRGB"); e = rp.color_ramp.elements
    e[0].position = .32; e[0].color = (*cores[0], 1); e[1].position = .70; e[1].color = (*cores[2], 1); x = e.new(.5); x.color = (*cores[1], 1)
    nt.links.new(n.outputs[0], rp.inputs[0])
    ao = nt.nodes.new("ShaderNodeMapRange"); ao.inputs["From Max"].default_value = .09; ao.inputs["To Min"].default_value = .35
    nt.links.new(vo.outputs["Distance"], ao.inputs[0])
    mu = nt.nodes.new("ShaderNodeVectorMath"); mu.operation = "SCALE"
    nt.links.new(rp.outputs[0], mu.inputs[0]); nt.links.new(ao.outputs[0], mu.inputs["Scale"]); nt.links.new(mu.outputs[0], b.inputs["Base Color"])
    so = nt.nodes.new("ShaderNodeMath"); so.operation = "MULTIPLY_ADD"; so.inputs[1].default_value = .6
    nt.links.new(ao.outputs[0], so.inputs[0]); nt.links.new(n.outputs[0], so.inputs[2])
    bp = nt.nodes.new("ShaderNodeBump"); bp.inputs["Strength"].default_value = .9; bp.inputs["Distance"].default_value = bump
    nt.links.new(so.outputs[0], bp.inputs["Height"]); nt.links.new(bp.outputs[0], b.inputs["Normal"]); return mt

def objeto(nome, v, f, mats, idx=None, liso=True):
    me = bpy.data.meshes.new(nome); me.from_pydata(v, [], f); me.update()
    me.polygons.foreach_set("use_smooth", [liso] * len(me.polygons))
    for m in mats: me.materials.append(m)
    if idx: me.polygons.foreach_set("material_index", idx)
    o = bpy.data.objects.new(nome, me); bpy.context.scene.collection.objects.link(o); return o

def tubo(v, f, pts, raios, lados=9, sulco=.0, sem=0.):
    """tubo ao longo de pts (Vector) com raio por ponto; fecha a ponta"""
    if len(pts) < 2: return
    b = len(v); ref = Vector((0.31, .87, .39)); d0 = (pts[1] - pts[0]).normalized()
    n = d0.cross(ref).normalized()
    for i, p in enumerate(pts):
        d = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)])
        d = d.normalized() if d.length > 1e-6 else d0
        n = (n - d * n.dot(d)).normalized(); c = d.cross(n)
        for j in range(lados):
            a = TAU * j / lados
            r = raios[i] * (1 + sulco * noise.noise(Vector((math.cos(a) * 1.3 + sem, math.sin(a) * 1.3, i * .16))))
            v.append(p + (n * math.cos(a) + c * math.sin(a)) * r)
    for i in range(len(pts) - 1):
        for j in range(lados):
            k = (j + 1) % lados; f.append((b + i * lados + j, b + i * lados + k, b + (i + 1) * lados + k, b + (i + 1) * lados + j))
    f.append(tuple(b + j for j in range(lados))[::-1]); f.append(tuple(b + (len(pts) - 1) * lados + j for j in range(lados)))

def foto(sc, nome):
    if SO and not nome.split("_")[-1].startswith(SO): return
    sc.render.filepath = SAIDA + "/" + nome + ".png"; bpy.ops.render.render(write_still=True)

# ------------------------------------------------------------------ raiz-broca
def raiz():
    N = 6; COMP = 8.0; R = .30     # do fundo (x=-7) à ponta (x=1)
    sc = palco((-3, 0, 0), 8.0, PX, PX // 8, 62)
    pau = material("pau", ((.035, .018, .010), (.16, .085, .042), (.42, .27, .15)), 3.4, .05, (.45, 2.2, 2.2))
    esp = material("esp", ((.10, .06, .03), (.38, .27, .15), (.72, .60, .40)), 4, .01)
    ped = material("ped", ((.05, .048, .045), (.24, .225, .205), (.52, .49, .44)), 4.2, .05)
    v, f, ve, fe = [], [], [], []
    for q in range(N):            # cordas torcidas (todas iguais: o giro fecha a volta)
        fase = TAU * q / N; pts, rs = [], []
        for i in range(181):
            s = i / 180; x = -7.3 + 7.75 * s; a = fase + x * 1.55 + .22 * math.sin(x * 2.1)
            corpo = 1 - .45 * max(0, (s - .90) / .10)
            rr = R * .60 * corpo * (1 + .22 * math.sin(x * 1.7 + 1)); pts.append(Vector((x, rr * math.cos(a), rr * math.sin(a))))
            rs.append(R * .43 * corpo * (1 + .28 * noise.noise(Vector((x * 1.9, 3, 1)))))
        tubo(v, f, pts, rs, 12, .5, 2.)
        pts, rs = [], []          # raiz fina cruzando ao contrário
        for i in range(141):
            s = i / 140; x = -7.3 + 7.5 * s; a = fase + .5 - x * 1.0; rr = R * (1.02 - .4 * max(0, (s - .9) / .1))
            pts.append(Vector((x, rr * math.cos(a), rr * math.sin(a)))); rs.append(R * .10 * (1 + .5 * math.sin(x * 5)))
        if q % 2 == 0 or True: tubo(v, f, pts, rs, 7)
        for i in range(17):       # espinhos inclinados para trás
            x = -7 + i * .44; a = fase + x * 1.55 + .3; e = Vector((0, math.cos(a), math.sin(a))); p = Vector((x, 0, 0)) + e * R * .92
            L = .20 + .05 * math.sin(i * 2.4); pp, rr = [], []
            for k in range(7):
                s = k / 6; pp.append(p + e * L * s * (1 - .25 * s) + Vector((-.42 * L * s * s * 1.6, 0, 0))); rr.append(.052 * (1 - s) ** .8 + .002)
            tubo(ve, fe, pp, rr, 7)
    # ponta de pedra: cone facetado com sulcos em hélice
    bm = bmesh.new(); NS, NA = 90, 96; an = []
    for i in range(NS + 1):
        s = i / NS; x = .05 + .97 * s; base = .40 * (1 - s) ** .78 + .004; base *= min(1, .55 + s * 6)
        linha = []
        for j in range(NA):
            a = TAU * j / NA; h = ((a * N / TAU / 2 + s * 1.9) % 1.0)
            fio = .70 + .42 * (h ** 1.6)
            lasca = 1 + .10 * noise.noise(Vector((s * 6, math.cos(a * 3) * 1.2, math.sin(a * 3) * 1.2)))
            r = base * fio * lasca; linha.append(bm.verts.new((x, r * math.cos(a), r * math.sin(a))))
        an.append(linha)
    for i in range(NS):
        for j in range(NA): bm.faces.new((an[i][j], an[i][(j + 1) % NA], an[i + 1][(j + 1) % NA], an[i + 1][j]))
    bm.faces.new(an[0][::-1])
    me = bpy.data.meshes.new("ponta"); bm.to_mesh(me); me.materials.append(ped); po = bpy.data.objects.new("ponta", me); sc.collection.objects.link(po)
    os_ = [objeto("cordas", v, f, [pau]), objeto("espinhos", ve, fe, [esp]), po]
    luz((1, .93, .80), 900, (-4, 3.4, 5.5), 2.5, (-3, 0, 0)); luz((.55, .9, .5), 260, (-1, -5, 1), 2.5, (-3, 0, 0)); luz((1, .95, .85), 120, (2, 2.5, 3), 1.0, (.5, 0, 0))
    for i in range(8):
        for o in os_: o.rotation_euler = (-TAU / N * i / 8, 0, 0)   # a ponta tem N/2 fios: gira junto
        foto(sc, "raiz_%02d" % i)

# ------------------------------------------------------------------ árvore
class Arvore:
    def __init__(s, sem):
        s.rng = random.Random(100 + sem * 7); s.sem = sem; s.galhos = []; s.folhas = []
        s.tronco()
    def ramo(s, p, d, comp, r0, r1, t0, dt, nivel, puxa, garra=0.):
        """galho torto: guarda pontos, raios e hora de nascer de cada ponto"""
        n = max(6, int(comp / .045)); pts, rs, ts = [], [], []; d = d.normalized(); o = s.rng.uniform(0, 50)
        for i in range(n + 1):
            k = i / n; pts.append(p.copy()); rs.append((r0 + (r1 - r0) * k ** .8) * (1 + .22 * noise.noise(Vector((k * comp * 7, o, 0))))); ts.append(t0 + dt * k)
            w = Vector((noise.noise(Vector((k * comp * 3.4, o, 1))), noise.noise(Vector((k * comp * 3.4, o, 7))), noise.noise(Vector((k * comp * 3.4, o, 13)))))
            d = (d + w * (.42 if nivel else .30) + puxa * .055 + Vector((0, 0, -1)) * garra * k * k * .17).normalized(); p = p + d * (comp / n)
        if nivel >= 1:
            for i in range(2, n - 1, 2 if nivel < 3 else 3):
                a = i * 2.4 + o; t = (pts[i + 1] - pts[i]).normalized(); e = t.orthogonal().normalized(); e = Quaternion(t, a) @ e; L = .035 + .9 * rs[i]
                s.galhos.append(([pts[i] + e * L * k / 3 + t * L * .35 * (k / 3) ** 2 for k in range(4)], [rs[i] * .42 * (1 - k / 3.05) + .0015 for k in range(4)], [min(.97, ts[i] + .06 + .02 * k) for k in range(4)], 3))
        s.galhos.append((pts, rs, ts, nivel)); return pts, rs, ts
    def tronco(s):
        R = s.rng; alt = 1.42 if s.sem == 0 else 1.62; ref = Vector((.18 if s.sem == 0 else -.24, .03, 1))
        eixo, _, ts = s.ramo(Vector((0, 0, -.05)), ref, alt, .15, .085, 0., .42, 0, Vector((-.35 if s.sem == 0 else .45, 0, 1.6)))
        n = len(eixo)
        for q in range(6):        # tiras torcidas em volta: tronco sulcado
            pts, rs = [], []
            for i, p in enumerate(eixo):
                k = i / (n - 1); a = TAU * q / 6 + k * 3.6 + s.sem; r = .125 * (1 - .42 * k) * (1 + .9 * max(0, .22 - k) / .22 * .55)
                pts.append(p + Vector((math.cos(a), math.sin(a), 0)) * r); rs.append(.072 * (1 - .38 * k) * (1 + .3 * noise.noise(Vector((k * 6, q * 3., s.sem)))))
            s.galhos.append((pts, rs, ts, 0))
        for q in range(9):        # raízes de apoio, em arco para fora e para dentro do chão
            a = TAU * q / 9 + R.uniform(-.2, .2); e = Vector((math.cos(a), math.sin(a), 0)); L = R.uniform(.34, .62); pts, rs, tt = [], [], []
            o = R.uniform(0, 40)
            for i in range(17):
                k = i / 16; h = .20 * (1 - k) ** 2.2 + .035 * math.sin(k * 7 + q) * (1 - k) - .07 * k ** 3
                lado = Vector((-e.y, e.x, 0)) * .13 * noise.noise(Vector((k * 3, o, 0))) * k * 2
                pts.append(e * (.07 + L * k) + lado + Vector((0, 0, h))); rs.append(.066 * (1 - k) ** .7 + .009); tt.append(.02 + .3 * k)
            s.galhos.append((pts, rs, tt, 0))
        def abre(pts, rs, ts, nivel, quantos, comp, de):
            for q in range(quantos):
                k = de + (1 - de) * (q + R.uniform(.2, .8)) / quantos; i = min(len(pts) - 2, int(k * (len(pts) - 1)))
                t = (pts[i + 1] - pts[i]).normalized(); a = q * 2.4 + R.uniform(-.4, .4) + s.sem
                fora = Vector((math.cos(a), math.sin(a) * .8, 0)); d = (t * .35 + fora * 1.0 + Vector((0, 0, .45))).normalized()
                L = comp * R.uniform(.75, 1.2) * (1.15 - .35 * k); r = rs[i] * (.72 if nivel < 2 else .66)
                g = s.ramo(pts[i], d, L, r, r * .22 + .003, ts[i], .30 if nivel == 1 else .22, nivel, Vector((fora.x, fora.y, .35)) * .5, 1.0 if nivel < 3 else .5)
                if nivel < 3: abre(*g, nivel + 1, 4 if nivel == 1 else 3, comp * .52, .35)
                else: s.copa(*g)
        abre(eixo, [x * 1.0 for x in [.15 - .065 * i / (n - 1) for i in range(n)]], ts, 1, 8, .74, .42)
    def copa(s, pts, rs, ts):
        R = s.rng
        for i in range(len(pts) // 2, len(pts), 2):
            for q in range(2):
                d = Vector((R.uniform(-1, 1), R.uniform(-1, 1), R.uniform(-.6, .8))).normalized()
                s.folhas.append((pts[i] + d * R.uniform(.0, .05), d, R.uniform(.032, .062), min(.98, ts[i] + R.uniform(.02, .12)), R.uniform(0, TAU)))
    def malha(s, k):
        """geometria no instante k (0 a 1) do crescimento"""
        v, f = [], []; k = k * 1.12
        for q, (pts, rs, ts, niv) in enumerate(s.galhos):
            vivos = [i for i in range(len(pts)) if ts[i] < k]
            if len(vivos) < 2: continue
            m = len(vivos); pp = [pts[i] for i in vivos]; rr = [rs[i] * min(1, (k - ts[i]) / .30) ** .75 + .0015 for i in vivos]
            tubo(v, f, pp, rr, 12 if niv == 0 else 8 if niv == 1 else 6, .55 if niv < 2 else .3, q * 1.7)
        vf, ff = [], []
        for p, d, tam, t0, giro in s.folhas:
            e = min(1, (k - t0) / .16)
            if e <= 0: continue
            q = Quaternion(d, giro); a = q @ d.orthogonal().normalized(); c = d.cross(a); L = tam * e; b = len(vf)
            vf += [p, p + d * L * .5 + a * L * .34 + c * L * .08, p + d * L * 1.15, p + d * L * .5 - a * L * .34 + c * L * .08]; ff += [(b, b + 1, b + 2), (b, b + 2, b + 3)]
        return v, f, vf, ff

def arvore(sem):
    A = Arvore(sem); LARG = 2.3; H = PX * 6 // 5
    # o pé (0,0,0) fica a 17% da altura do quadro
    centro_z = (LARG * 1.2 * (.5 - .17)) / math.cos(math.radians(30))
    sc = palco((0, 0, centro_z), LARG, PX, H, 30)
    pau = material("pau", ((.014, .009, .009), (.070, .045, .036), (.25, .17, .125)), 9, .03, (1, 1, .35))
    fol = material("fol", ((.05, .002, .006), (.22, .012, .02), (.50, .06, .05)), 6, .002)
    ped = material("ped", ((.07, .068, .066), (.27, .262, .25), (.56, .545, .52)), 8, .035)
    pfo = material("pfo", ((.10, .10, .095), (.30, .295, .28), (.55, .54, .51)), 8, .004)
    verde = material("verde", ((.05, .055, .045), (.15, .16, .135), (.33, .34, .29)), 9, .03); miolo = material("miolo", ((.05, .06, .045), (.17, .175, .15), (.36, .36, .31)), 7, .03)
    ch = objeto("chao", [(-9, -9, 0), (9, -9, 0), (9, 9, 0), (-9, 9, 0)], [(0, 1, 2, 3)], [pau]); ch.is_holdout = True
    luz((1, .95, .84), 330, (-3.2, -2.2, 4.6), 1.4, (0, 0, .8)); luz((.55, 1, .55), 170, (3.4, 2.0, 1.8), 1.6, (0, 0, .8)); luz((.7, .8, 1), 60, (1, -4, 1), 2, (0, 0, .6))
    def poe(k, m1, m2):
        v, f, vf, ff = A.malha(k); r = []
        if f: r.append(objeto("t", v, f, [m1]))
        if ff: r.append(objeto("f", vf, ff, [m2], None, False))
        return r
    def tira(os_):
        for o in os_: me = o.data; bpy.data.objects.remove(o); bpy.data.meshes.remove(me)
    for i in range(10):
        if SO and SO != "m%02d" % i: continue
        os_ = poe((i + 1) / 10, pau, fol); foto(sc, "arvore%d_m%02d" % (sem, i)); tira(os_)
    if not SO or SO == "p00": os_ = poe(1, ped, pfo); foto(sc, "arvore%d_p00" % sem); tira(os_)
    if SO and SO[0] != "q": return
    # partir: sólido único, células de Voronoi e trajetória de cada caco
    v, f, vf, ff = A.malha(1); o = objeto("s", v, f, [ped, verde, miolo])
    rm = o.modifiers.new("r", "REMESH"); rm.mode = "VOXEL"; rm.voxel_size = .013
    dg = bpy.context.evaluated_depsgraph_get(); bm0 = bmesh.new(); bm0.from_mesh(o.evaluated_get(dg).to_mesh()); bpy.data.objects.remove(o)
    print("solido", len(bm0.verts)); R = random.Random(5 + sem); vs = [x.co.copy() for x in bm0.verts if x.co.z > .0]; sem_ = []
    while len(sem_) < 80:
        c = R.choice(vs) + Vector((R.uniform(-.04, .04), R.uniform(-.04, .04), R.uniform(-.04, .04)))
        if all((c - x).length > .10 for x in sem_) or R.random() < .02: sem_.append(c)
    cacos = []
    for c in sem_:
        bm = bm0.copy()
        for x in sorted(sem_, key=lambda x: (x - c).length)[1:22]:
            r = bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(c + x) / 2, plane_no=(x - c), clear_outer=True)
            ar = [e for e in r["geom_cut"] if isinstance(e, bmesh.types.BMEdge)]
            if ar:
                for nf in bmesh.ops.holes_fill(bm, edges=ar, sides=0)["faces"]: nf.material_index = 1
            if not bm.verts: break
        if len(bm.verts) < 8: bm.free(); continue
        me = bpy.data.meshes.new("c"); bm.to_mesh(me); bm.free(); me.materials.append(ped); me.materials.append(verde)
        ce = sum((x.co for x in me.vertices), Vector()) / len(me.vertices)
        for x in me.vertices: x.co -= ce
        ob = bpy.data.objects.new("c", me); sc.collection.objects.link(ob); ob.location = ce
        raio = max(x.co.length for x in me.vertices); h = Vector((ce.x, ce.y, 0)); h = h.normalized() if h.length > .03 else Vector((R.uniform(-1, 1), R.uniform(-1, 1), 0)).normalized()
        vel = h * R.uniform(.25, .80) + Vector((R.uniform(-.3, .3), R.uniform(-.3, .3), R.uniform(.2, 1.4) * (.5 + ce.z * .5)))
        cacos.append((ob, ce, vel, Vector((R.uniform(-1, 1), R.uniform(-1, 1), R.uniform(-1, 1))).normalized(), R.uniform(2, 8), raio))
    print("cacos", len(cacos)); bm0.free()
    fo = objeto("f", vf, ff, [pfo], None, False)
    TS = [.0, .07, .16, .28, .42, .58, .80, 1.15]
    for i, t in enumerate(TS):
        fo.hide_render = i > 0
        e = next(n for n in verde.node_tree.nodes if n.type == "BSDF_PRINCIPLED"); e.inputs["Emission Strength"].default_value = max(0., 1.5 * (1 - t / .34)) if i > 1 else 2.2; e.inputs["Emission Color"].default_value = (.25, 1., .22, 1)
        for ob, ce, vel, ax, w, raio in cacos:
            G = 6.6; chao = min(raio * .45, .09); z = ce.z + vel.z * t - G * t * t; tt = t
            if z < chao:   # tempo em que tocou o chão; dali só escorrega um pouco
                tq = (vel.z + math.sqrt(max(0, vel.z ** 2 + 4 * G * (ce.z - chao)))) / (2 * G); tt = min(t, tq + (t - tq) * .25) if ce.z > chao else t * .25; z = chao
            abre = .018 if i == 0 else .0
            ob.location = Vector((ce.x + vel.x * tt, ce.y + vel.y * tt, z)) + (ce - Vector((0, 0, .5))) * abre
            ob.rotation_mode = "QUATERNION"; ob.rotation_quaternion = Quaternion(ax, w * tt); s_ = 1 - (.03 if i == 0 else 0); ob.scale = (s_, s_, s_)
        foto(sc, "arvore%d_q%02d" % (sem, i))

if QUAL == "raiz": raiz()
else: arvore(int(QUAL[-1]))
