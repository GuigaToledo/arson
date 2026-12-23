# Peças 3D das misturas de Vento (Vento + Raio): nuvem de supercélula e funil girando (volumétricos),
# lança de vento em broca e detritos. Uso:
#   blender -b --factory-startup --python tempestade_pecas.py -- <saida> <nuvem|funil|lanca|detritos> [px] [amostras] [quadros]
# nuvem/funil: opaco, R = luz de fora, G = clarão vindo de dentro, B = alfa. O giro tem simetria, então a volta fecha.
import bpy, bmesh, math, sys, random
from mathutils import Vector, Matrix, noise
ARG = sys.argv[sys.argv.index("--") + 1:]
SAIDA, QUAL = ARG[0], ARG[1]
PX = int(ARG[2]) if len(ARG) > 2 else 256
AM = int(ARG[3]) if len(ARG) > 3 else 48
NQ = int(ARG[4]) if len(ARG) > 4 else 16
random.seed(7); TAU = 2 * math.pi
H = 1.35        # altura do funil; a base da nuvem fica aqui

class E:        # expressão em nós de matemática
    nt = None
    def __init__(s, k): s.k = k
    @staticmethod
    def op(o, *a):
        n = E.nt.nodes.new("ShaderNodeMath"); n.operation = o
        for i, x in enumerate(a):
            if isinstance(x, E): E.nt.links.new(x.k, n.inputs[i])
            else: n.inputs[i].default_value = float(x)
        return E(n.outputs[0])
    def __add__(s, b): return E.op("ADD", s, b)
    __radd__ = __add__
    def __sub__(s, b): return E.op("SUBTRACT", s, b)
    def __rsub__(s, b): return E.op("SUBTRACT", b, s)
    def __mul__(s, b): return E.op("MULTIPLY", s, b)
    __rmul__ = __mul__
    def __truediv__(s, b): return E.op("DIVIDE", s, b)
    def __pow__(s, b): return E.op("POWER", s, b)
def mx(a, b): return E.op("MAXIMUM", a, b)
def mn(a, b): return E.op("MINIMUM", a, b)
def liso(a, b, x):
    n = E.nt.nodes.new("ShaderNodeMapRange"); n.interpolation_type = "SMOOTHSTEP"
    E.nt.links.new(x.k, n.inputs["Value"]); n.inputs["From Min"].default_value = a; n.inputs["From Max"].default_value = b
    return E(n.outputs["Result"])
def ruido(x, y, z, w, esc, det=6.0, rug=0.55):
    c = E.nt.nodes.new("ShaderNodeCombineXYZ")
    for i, v in enumerate((x, y, z)): E.nt.links.new(v.k, c.inputs[i])
    n = E.nt.nodes.new("ShaderNodeTexNoise"); n.noise_dimensions = "4D"
    E.nt.links.new(c.outputs[0], n.inputs["Vector"]); E.nt.links.new(w.k, n.inputs["W"])
    n.inputs["Scale"].default_value = esc; n.inputs["Detail"].default_value = det; n.inputs["Roughness"].default_value = rug
    return E(n.outputs[0])

def volume(tipo):
    mt = bpy.data.materials.new(tipo); mt.use_nodes = True; nt = mt.node_tree; nt.nodes.clear(); E.nt = nt
    geo = nt.nodes.new("ShaderNodeNewGeometry"); sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    nt.links.new(geo.outputs["Position"], sep.inputs[0]); x, y, z = (E(sep.outputs[i]) for i in range(3))
    g = nt.nodes.new("ShaderNodeValue"); giro = E(g.outputs[0])
    r = (x * x + y * y) ** 0.5; th = E.op("ARCTAN2", y, x)
    if tipo == "funil":
        S = 3; k = mx(z / H, 0.0)
        R = 0.075 + 0.40 * k ** 1.7
        a = (th - z * 3.4 - giro) * S            # estrias subindo em hélice
        cx, cy = E.op("COSINE", a), E.op("SINE", a); d = r / R
        n = ruido(cx * 0.55, cy * 0.55, z * 1.5, d * 0.8, 1.9, 7.0, 0.62)
        f = ruido(cx * 1.6, cy * 1.6, z * 2.2, d * 1.4, 3.2, 4.0, 0.6)
        casca = liso(1.28, 0.86, d + (0.5 - n) * 1.1) * (0.25 + 0.75 * liso(0.25, 0.75, d))
        den = casca * liso(0.43, 0.58, n * 0.62 + f * 0.38) * liso(-0.02, 0.05, z) * liso(H + 0.12, H - 0.02, z)
        den = den * (62.0 - 26.0 * k)
    else:
        S = 4; h = z - (H + 0.16)
        a = (th + r * 1.7 - giro) * S            # braços em espiral
        cx, cy = E.op("COSINE", a) * mn(r * 1.5, 1.0), E.op("SINE", a) * mn(r * 1.5, 1.0)
        n = ruido(cx * 0.45, cy * 0.45, h * 1.7, r * 1.5, 1.7, 4.0, 0.5)
        f = ruido(cx * 0.8, cy * 0.8, h * 2.6, r * 3.6, 2.0, 4.0, 0.5)       # gomos de couve-flor
        n = n * 0.55 + f * 0.45
        disco = 1.0 - (r / 1.12) ** 2.4
        alto = mx(h, 0.0) / 0.30; baixo = mx(0.0 - h, 0.0) / (0.10 + 0.16 * liso(0.62, 0.25, r))
        den = liso(0.0, 0.16, disco * 0.62 - alto * 0.62 - baixo * baixo * 0.5 + (n - 0.5) * 3.6) * 34.0
        den = den * liso(1.28, 1.18, r)
    v = nt.nodes.new("ShaderNodeVolumePrincipled"); v.inputs["Color"].default_value = (0.86, 0.86, 0.9, 1)
    v.inputs["Anisotropy"].default_value = 0.25; nt.links.new(den.k, v.inputs["Density"])
    o = nt.nodes.new("ShaderNodeOutputMaterial"); nt.links.new(v.outputs[0], o.inputs["Volume"])
    return mt, g, S

def luz(tipo, cor, forca, onde, tam, alvo):
    l = bpy.data.lights.new("l", tipo); l.energy = forca; l.color = cor
    if tipo == "AREA": l.size = tam
    else: l.shadow_soft_size = tam
    o = bpy.data.objects.new("l", l); bpy.context.scene.collection.objects.link(o); o.location = onde
    o.rotation_euler = (Vector(onde) - Vector(alvo)).to_track_quat("Z", "Y").to_euler(); return o

def palco(centro, largura, w, h, el=30):
    bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene
    cam = bpy.data.cameras.new("c"); cam.type = "ORTHO"; cam.ortho_scale = largura; cam.sensor_fit = "HORIZONTAL"
    co = bpy.data.objects.new("c", cam); sc.collection.objects.link(co); sc.camera = co
    e = math.radians(el); d = Vector((0, -math.cos(e), math.sin(e)))
    co.location = Vector(centro) + d * 10; co.rotation_euler = d.to_track_quat("Z", "Y").to_euler()
    sc.render.resolution_x, sc.render.resolution_y = w, h; sc.render.film_transparent = True
    sc.render.engine = "CYCLES"; sc.cycles.samples = AM; sc.cycles.use_denoising = True
    sc.cycles.volume_bounces = 3; sc.cycles.max_bounces = 8; sc.view_settings.view_transform = "Standard"
    pr = bpy.context.preferences.addons["cycles"].preferences
    for t in ("OPTIX", "CUDA"):
        try:
            pr.compute_device_type = t; pr.get_devices()
            if any(x.type == t for x in pr.devices):
                for x in pr.devices: x.use = x.type == t
                sc.cycles.device = "GPU"; print("GPU", t); break
        except Exception as ex: print("sem", t, ex)
    wd = bpy.data.worlds.new("w"); sc.world = wd; wd.use_nodes = True
    return sc, next(n for n in wd.node_tree.nodes if n.type == "BACKGROUND")

def malha(nome, v, f, mt, liso_=True, cor=None):
    me = bpy.data.meshes.new(nome); me.from_pydata(v, [], f); me.update(); me.polygons.foreach_set("use_smooth", [liso_] * len(f))
    if cor: me.attributes.new("t", "FLOAT", "POINT").data.foreach_set("value", cor)
    me.materials.append(mt); o = bpy.data.objects.new(nome, me); bpy.context.scene.collection.objects.link(o); return o

def foto(sc, nome): sc.render.filepath = SAIDA + "/" + nome + ".png"; bpy.ops.render.render(write_still=True)

def girando(tipo):
    if tipo == "funil":
        centro, larg, w, h, caixa = (0, 0, H * 0.5), 1.35, PX, PX * 5 // 4, ((-.62, .62), (-.62, .62), (-.03, H + .13))
    else:
        centro, larg, w, h, caixa = (0, 0, H + .16), 2.7, PX, PX * 5 // 8, ((-1.3, 1.3), (-1.3, 1.3), (H - .2, H + .62))
    sc, bg = palco(centro, larg, w, h); mt, g, S = volume(tipo)
    v = [(a, b, c) for a in caixa[0] for b in caixa[1] for c in caixa[2]]
    malha(tipo, v, [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)], mt, False)
    bg.inputs["Color"].default_value = (1, 1, 1, 1)
    z = centro[2]
    fora = [luz("AREA", (1, 1, 1), 230, (-3.8, -0.8, z + (3.0 if tipo == "funil" else 1.7)), 0.6, centro), luz("AREA", (1, 1, 1), 60, (3.2, 1.6, z + 1.2), 1.0, centro)]
    if tipo == "funil": pts = [(0, 0, .25, 1.6), (0, 0, .7, 3.6), (0, 0, 1.15, 5.0)]
    else: pts = [(-.5, -.25, H + .33, 12.0), (.5, -.1, H + .33, 12.0), (0, -.35, H + .30, 12.0), (.05, .4, H + .36, 9.0)]
    dentro = [luz("POINT", (1, 1, 1), p[3], p[:3], .05, centro) for p in pts]
    for i in range(NQ):
        g.outputs[0].default_value = TAU / S * i / NQ
        for o in fora: o.hide_render = False
        for o in dentro: o.hide_render = True
        bg.inputs["Strength"].default_value = 0.16; foto(sc, "%s_a%02d" % (tipo, i))
        for o in fora: o.hide_render = True
        for o in dentro: o.hide_render = False
        bg.inputs["Strength"].default_value = 0.0; foto(sc, "%s_b%02d" % (tipo, i))

def mat_vento():
    mt = bpy.data.materials.new("vento"); mt.use_nodes = True; nt = mt.node_tree
    b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"); at = nt.nodes.new("ShaderNodeAttribute"); at.attribute_name = "t"
    rp = nt.nodes.new("ShaderNodeValToRGB"); e = rp.color_ramp.elements       # 0 = fundo do sulco, 1 = fio da lâmina
    e[0].position = 0.0; e[0].color = (0.05, 0.075, 0.09, 1); e[1].position = 1.0; e[1].color = (0.95, 1.0, 0.98, 1)
    x = e.new(0.45); x.color = (0.24, 0.33, 0.34, 1); x = e.new(0.8); x.color = (0.62, 0.76, 0.73, 1)
    nt.links.new(at.outputs["Fac"], rp.inputs["Fac"]); nt.links.new(rp.outputs["Color"], b.inputs["Base Color"])
    b.inputs["Roughness"].default_value = 0.6
    nt.links.new(rp.outputs["Color"], b.inputs["Emission Color"]); b.inputs["Emission Strength"].default_value = 0.22
    return mt

def broca():
    """lâminas de vento enroladas num eixo (x), fechando numa ponta fina e abrindo em farpas atrás"""
    v, f, c = [], [], []
    NS, NW = 260, 12
    def lamina(fase, x0, x1, abre, larg, voltas, solta):
        b = len(v)
        for i in range(NS + 1):
            s = i / NS; x = x0 + (x1 - x0) * s
            corpo = 0.30 * (1 - s) ** 0.82 + 0.006
            r1 = corpo * (1 + solta * max(0, 1 - s * 2.6) ** 2)
            an = fase + TAU * voltas * (s ** 0.86)
            w = larg * corpo * min(1, s * 7) ** 0.7 * (1 + 0.25 * noise.noise(Vector((s * 9, fase, 0))))
            for j in range(NW + 1):
                k = j / NW
                a = an + (k - 0.5) * abre * (0.45 + 0.55 * (1 - s))
                r = r1 - w * (1 - k ** 0.6) * 0.75 + 0.02 * noise.noise(Vector((s * 14, k * 2, fase))) * (1 - s)
                v.append((x + (k - .5) * 0.10 * (1 - s), r * math.cos(a), r * math.sin(a)))
                risco = 0.5 + 0.9 * noise.noise(Vector((s * 6 + fase, k * 11, 3)))
                c.append(max(0, min(1, k ** 1.6 * 0.95 + 0.55 * (risco - .5) + 0.15 * s)))
        for i in range(NS):
            for j in range(NW):
                a = b + i * (NW + 1) + j; f.append((a, a + 1, a + NW + 2, a + NW + 1))
    for q in range(3):
        o = TAU * q / 3
        lamina(o, -0.95, 1.30, 1.9, 1.05, 2.3, 0.12)
        lamina(o + 0.95, -0.80, 1.12, 0.7, 0.6, 2.7, 0.28)
        lamina(o + 1.55, -1.12, 0.55, 0.30, 0.30, 2.0, 0.42)
    return v, f, c

def lanca():
    sc, bg = palco((0, 0, 0), 2.9, PX, PX * 3 // 8, 30); o = malha("lanca", *broca()[:2], mat_vento(), True, None)
    me = o.data; me.attributes.new("t", "FLOAT", "POINT").data.foreach_set("value", broca()[2])
    md = o.modifiers.new("s", "SOLIDIFY"); md.thickness = 0.012
    bg.inputs["Color"].default_value = (.45, .5, .7, 1); bg.inputs["Strength"].default_value = 0.5
    luz("AREA", (.95, 1, 1), 260, (-1.5, -2.5, 3.4), 1.0, (0, 0, 0)); luz("AREA", (.6, .5, 1), 200, (1.5, 2.6, 1.0), 1.0, (0, 0, 0))
    luz("POINT", (.55, .35, 1), 14, (-.55, 0, 0), .04, (0, 0, 0)); luz("POINT", (.6, .5, 1), 6, (.1, 0, 0), .03, (0, 0, 0))
    for i in range(NQ):
        o.rotation_euler = (-TAU / 3 * i / NQ, 0, 0); foto(sc, "lanca_a%02d" % i)

def mat_det(cor1, cor2, esc, estica=(1, 1, 1)):
    mt = bpy.data.materials.new("d"); mt.use_nodes = True; nt = mt.node_tree
    b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"); tc = nt.nodes.new("ShaderNodeTexCoord"); mp = nt.nodes.new("ShaderNodeMapping")
    mp.inputs["Scale"].default_value = estica; n = nt.nodes.new("ShaderNodeTexNoise"); n.inputs["Scale"].default_value = esc; n.inputs["Detail"].default_value = 8
    nt.links.new(tc.outputs["Object"], mp.inputs[0]); nt.links.new(mp.outputs[0], n.inputs["Vector"])
    rp = nt.nodes.new("ShaderNodeValToRGB"); e = rp.color_ramp.elements; e[0].position = .35; e[1].position = .68
    e[0].color = (*cor1, 1); e[1].color = (*cor2, 1); nt.links.new(n.outputs[0], rp.inputs[0]); nt.links.new(rp.outputs[0], b.inputs["Base Color"])
    bp = nt.nodes.new("ShaderNodeBump"); bp.inputs["Strength"].default_value = .8; bp.inputs["Distance"].default_value = .06
    nt.links.new(n.outputs[0], bp.inputs["Height"]); nt.links.new(bp.outputs[0], b.inputs["Normal"]); b.inputs["Roughness"].default_value = .85
    return mt

def detritos():
    def pedra(sem, achata):
        bm = bmesh.new(); bmesh.ops.create_icosphere(bm, subdivisions=5, radius=.8)
        pl = []
        for i in range(16):
            n = Vector((random.uniform(-1, 1), random.uniform(-1, 1), random.uniform(-1, 1))).normalized(); pl.append((n, random.uniform(.45, .72)))
        for w in bm.verts:
            for n, d in pl:
                e = w.co.dot(n) - d
                if e > 0: w.co -= n * e
            w.co += w.co.normalized() * (noise.noise(w.co * 3 + Vector((sem, 0, 0))) * .05); w.co.z *= achata
        me = bpy.data.meshes.new("p"); bm.to_mesh(me); return me
    def tabua():
        v, f = [], []; N, M = 40, 14
        for lado in (0, 1):
            for i in range(N + 1):
                for j in range(M + 1):
                    y = (j / M - .5) * .5; farpa = .28 * abs(noise.noise(Vector((j * 1.9, lado * .3, 1)))) + .1 * (j % 3)
                    x = -1 + (2 - farpa) * i / N; v.append((x, y, .055 * (1 if lado else -1) + .05 * math.sin(x * 1.4)))
        L = (N + 1) * (M + 1); id_ = lambda l, i, j: l * L + i * (M + 1) + j
        for i in range(N):
            for j in range(M):
                f += [(id_(0, i, j), id_(0, i, j + 1), id_(0, i + 1, j + 1), id_(0, i + 1, j)), (id_(1, i, j), id_(1, i + 1, j), id_(1, i + 1, j + 1), id_(1, i, j + 1))]
        for i in range(N):
            for j in (0, M): f.append((id_(0, i, j), id_(0, i + 1, j), id_(1, i + 1, j), id_(1, i, j)))
        for j in range(M):
            for i in (0, N): f.append((id_(0, i, j), id_(1, i, j), id_(1, i, j + 1), id_(0, i, j + 1)))
        me = bpy.data.meshes.new("t"); me.from_pydata(v, [], f); me.update(); return me
    pecas = [(pedra(1, .85), mat_det((.05, .05, .06), (.34, .33, .36), 3.2), (.3, .2, .4)), (pedra(5, .5), mat_det((.05, .04, .03), (.30, .23, .17), 4.0), (.7, .1, 1.1)),
             (tabua(), mat_det((.05, .025, .012), (.36, .21, .11), 3.0, (.7, 7, 7)), (.7, .25, .5)), (pedra(9, .68), mat_det((.03, .04, .02), (.20, .24, .11), 5.0), (1.0, .4, 2.0))]
    for i, (me, mt, rot) in enumerate(pecas):
        guarda = me.name; vs = [tuple(w.co) for w in me.vertices]; fs = [tuple(p.vertices) for p in me.polygons]
        dados = (vs, fs); PARAM.append((dados, i, rot))
PARAM = []
def faz_detritos():
    detritos(); prontos = list(PARAM)
    cores = [((.05, .05, .06), (.34, .33, .36), 3.2, (1, 1, 1)), ((.05, .04, .03), (.30, .23, .17), 4.0, (1, 1, 1)), ((.05, .025, .012), (.36, .21, .11), 3.0, (.7, 7, 7)), ((.03, .04, .02), (.20, .24, .11), 5.0, (1, 1, 1))]
    for (vs, fs), i, rot in prontos:
        sc, bg = palco((0, 0, 0), 2.2, PX, PX); o = malha("d", vs, fs, mat_det(*cores[i]), i == 2); o.rotation_euler = rot
        bg.inputs["Color"].default_value = (.35, .35, .6, 1); bg.inputs["Strength"].default_value = .5
        luz("AREA", (.95, .97, 1), 260, (-2.5, -2, 3.2), .7, (0, 0, 0)); luz("AREA", (.55, .45, 1), 200, (2.6, 1.8, 1.0), .8, (0, 0, 0))
        foto(sc, "detrito_%d" % i)

if QUAL in ("nuvem", "funil"): girando(QUAL)
elif QUAL == "lanca": lanca()
elif QUAL == "detritos": faz_detritos()
