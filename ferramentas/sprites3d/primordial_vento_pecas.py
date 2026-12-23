# Peças 3D das primordiais de Vento: dragão de vento (Colapso), esfera do caos (Caos Original),
# e nuvem dourada voadora (Voar). Personagem, asas e pose sentada: primordial_vento_mago.py. Uso:
#   blender -b --factory-startup --python primordial_vento_pecas.py -- <saida> <dragao|voo|caos|nuvem> [px] [amostras] [quadros "0,3"]
# dragao e voo saem em duas metades: a = atrás do personagem, b = na frente.
import bpy, sys, os, math, random
import numpy as np
from mathutils import Vector, Matrix, noise
AQUI = os.path.dirname(os.path.abspath(__file__))
ARG = sys.argv[sys.argv.index("--") + 1:]
SAIDA, QUAL = ARG[0], ARG[1]
PX = int(ARG[2]) if len(ARG) > 2 else 480
AM = int(ARG[3]) if len(ARG) > 3 else 32
SO = [int(x) for x in ARG[4].split(",")] if len(ARG) > 4 and ARG[4] else None
random.seed(5); TAU = 2 * math.pi

def ler(arq, fim): return open(os.path.join(AQUI, arq), encoding="utf-8").read().split(fim)[0]
def sm(a, b, x):
    t = np.clip((x - a) / (b - a), 0., 1.); return t * t * (3 - 2 * t)

def palco(centro, larg, w, h, el=30):
    bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene
    cam = bpy.data.cameras.new("c"); cam.type = "ORTHO"; cam.ortho_scale = larg; cam.sensor_fit = "HORIZONTAL"
    co = bpy.data.objects.new("c", cam); sc.collection.objects.link(co); sc.camera = co
    e = math.radians(el); d = Vector((0, -math.cos(e), math.sin(e))); co.location = Vector(centro) + d * 20; co.rotation_euler = d.to_track_quat("Z", "Y").to_euler()
    sc.render.resolution_x, sc.render.resolution_y = w, h; sc.render.film_transparent = True
    sc.render.engine = "CYCLES"; sc.cycles.samples = AM; sc.cycles.use_denoising = True; sc.cycles.max_bounces = 4; sc.cycles.transparent_max_bounces = 16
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
    bg = next(n for n in wd.node_tree.nodes if n.type == "BACKGROUND"); bg.inputs[0].default_value = (.35, .6, .65, 1); bg.inputs[1].default_value = .35
    return sc

def luz(cor, forca, onde, tam, alvo):
    l = bpy.data.lights.new("l", "AREA"); l.energy = forca; l.color = cor; l.size = tam
    o = bpy.data.objects.new("l", l); bpy.context.scene.collection.objects.link(o); o.location = onde
    o.rotation_euler = (Vector(onde) - Vector(alvo)).to_track_quat("Z", "Y").to_euler()

def objeto(v, f, mt, atr={}, liso=True):
    me = bpy.data.meshes.new("m"); me.from_pydata([tuple(p) for p in v], [], f); me.update(); me.polygons.foreach_set("use_smooth", [liso] * len(me.polygons))
    for k, d in atr.items():
        d = np.asarray(d, dtype=np.float32)
        if d.ndim == 2: me.attributes.new(k, "FLOAT_COLOR", "POINT").data.foreach_set("color", np.hstack([d, np.ones((len(d), 1))]).ravel())
        else: me.attributes.new(k, "FLOAT", "POINT").data.foreach_set("value", d)
    me.materials.append(mt); o = bpy.data.objects.new("m", me); bpy.context.scene.collection.objects.link(o); return o

def foto(nome): sc = bpy.context.scene; sc.render.filepath = SAIDA + "/" + nome + ".png"; bpy.ops.render.render(write_still=True)

# ------------------------------------------------------------------ dragão de vento
def mat_vento(modelo):
    """ar condensado: fundo verde-petróleo, faces menta e fios brancos que correm pelo corpo. 'some' apaga aos rasgos"""
    mt = bpy.data.materials.new("vento"); mt.use_nodes = True; nt = mt.node_tree; N = nt.nodes.new; L = nt.links.new
    b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    def m(op, *a):
        n = N("ShaderNodeMath"); n.operation = op
        for i, x in enumerate(a):
            if hasattr(x, "links"): L(x, n.inputs[i])
            else: n.inputs[i].default_value = x
        return n.outputs[0]
    def at(k): n = N("ShaderNodeAttribute"); n.attribute_name = k; return n
    fluxo = at("fluxo").outputs["Vector"]; some = at("some").outputs["Fac"]; geo = N("ShaderNodeNewGeometry")
    nz = N("ShaderNodeTexNoise"); nz.inputs["Scale"].default_value = 1.; nz.inputs["Detail"].default_value = 6.; nz.inputs["Distortion"].default_value = .7; L(fluxo, nz.inputs["Vector"])
    fio = m("POWER", m("SUBTRACT", 1., m("MULTIPLY", m("ABSOLUTE", m("SUBTRACT", nz.outputs["Fac"], .5)), 7.)), 3.)
    lw = N("ShaderNodeLayerWeight"); lw.inputs["Blend"].default_value = .38; beira = m("POWER", lw.outputs["Facing"], 2.2)
    if modelo: rel = m("MULTIPLY_ADD", m("SUBTRACT", geo.outputs["Pointiness"], .5), 4.2, .10)
    else: rel = m("MULTIPLY", at("crista").outputs["Fac"], .5)
    k = m("ADD", m("ADD", m("MULTIPLY", nz.outputs["Fac"], .50), rel), m("ADD", m("MULTIPLY", m("MAXIMUM", fio, 0.), .30 if modelo else .5), m("MULTIPLY", beira, .32)))
    if modelo: k = m("MULTIPLY", k, m("SUBTRACT", 1., m("MULTIPLY", m("MAXIMUM", at("crista").outputs["Fac"], geo.outputs["Backfacing"]), .93)))
    rp = N("ShaderNodeValToRGB"); e = rp.color_ramp.elements; e[0].position = .16; e[0].color = (.002, .018, .034, 1); e[1].position = 1.; e[1].color = (.96, 1., 1., 1)
    for p, c in ((.36, (.008, .075, .105, 1)), (.56, (.045, .25, .28, 1)), (.79, (.30, .70, .66, 1))): x = e.new(p); x.color = c
    L(k, rp.inputs[0]); L(rp.outputs[0], b.inputs["Base Color"]); L(rp.outputs[0], b.inputs["Emission Color"]); b.inputs["Emission Strength"].default_value = .24
    b.inputs["Roughness"].default_value = .38; b.inputs["Coat Weight"].default_value = .25
    al = m("SUBTRACT", m("ADD", 1.15, m("MULTIPLY", m("SUBTRACT", nz.outputs["Fac"], .5), 2.6)), m("MULTIPLY", some, 2.3))
    c = N("ShaderNodeClamp"); L(m("MULTIPLY", al, 1.6), c.inputs[0]); L(c.outputs[0], b.inputs["Alpha"]); return mt

def mat_luz(cor, f):
    mt = bpy.data.materials.new("luz"); mt.use_nodes = True; b = next(n for n in mt.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = (0, 0, 0, 1); b.inputs["Emission Color"].default_value = (*cor, 1); b.inputs["Emission Strength"].default_value = f; return mt

def cabeca():
    """cabeça e pescoço do dragão do jogo (dragao/dragao.blend), sem asas nem pernas"""
    with bpy.data.libraries.load(os.path.join(AQUI, "dragao", "dragao.blend")) as (de, para): para.objects = ["Dragao"]
    me = para.objects[0].data; v = np.zeros(len(me.vertices) * 3); me.vertices.foreach_get("co", v); v = v.reshape(-1, 3)
    x, y, z = v.T; no = np.zeros(len(me.vertices) * 3); me.vertices.foreach_get("normal", no); nz = no.reshape(-1, 3)[:, 2]; li = 1.557 + (y + .87) * .56
    dentro = ((((nz > .1) & (z < li + .01) & (z > li - .085)) | ((nz < -.1) & (z > li - .02) & (z < li + .07))) & (np.abs(x) < .075) & (y < -.60) & (y > -.93)).astype(float)
    fica = ((z > .80) & (y < -.33) & (np.abs(x) < .30)) | ((z > 1.36) & (np.abs(x) < .34) & (y < .1) & ~((np.abs(x) > .17) & (z < 1.50) & (y > -.42)))
    f = [tuple(p.vertices) for p in me.polygons]; f = [q for q in f if all(fica[i] for i in q)]
    # só a maior ilha: tira retalho de asa
    pai = list(range(len(v)))
    def raiz(i):
        while pai[i] != i: pai[i] = pai[pai[i]]; i = pai[i]
        return i
    for q in f:
        for i in q[1:]: pai[raiz(i)] = raiz(q[0])
    cont = {}
    for q in f: r = raiz(q[0]); cont[r] = cont.get(r, 0) + 1
    f = [q for q in f if cont[raiz(q[0])] > 60]
    usa = sorted({i for q in f for i in q}); de_ = {i: k for k, i in enumerate(usa)}
    return v[usa], [tuple(de_[i] for i in q) for q in f], dentro[usa]

def rx(p, c, a):
    q = p - c; s, k = math.sin(a), math.cos(a); r = q.copy(); r[:, 1] = q[:, 1] * k - q[:, 2] * s; r[:, 2] = q[:, 1] * s + q[:, 2] * k; return r + c

def bez(p, t):
    p = [np.array(q, float) for q in p]
    while len(p) > 1: p = [a + (b - a) * t for a, b in zip(p, p[1:])]
    return p[0]

PELE = []                     # peso da mandíbula: a película entre os dentes sai quando a boca abre
K = 1.95                      # tamanho da cabeça em metros
def posa(boca, ergue, vira):
    """vértices da cabeça no mundo; ergue: radianos para cima; vira: giro no chão. Devolve também olhos e base do pescoço"""
    v = CAB[0].copy(); olhos = np.array([CAB[0][np.argmin(np.linalg.norm(CAB[0] - np.array([s * .085, -.821, 1.726]), axis=1))] - np.array([s * .012, 0, 0]) for s in (-1, 1)]); garg = np.array([[0, -.70, 1.63]])
    y, z = v[:, 1], v[:, 2]
    linha = 1.557 + (y + .87) * .56                       # vão entre os dentes
    w = sm(-.005, .012, linha - z) * sm(-.585, -.66, y) * sm(1.40, 1.455, z); PELE[:] = [w, y.copy()]; v += w[:, None] * (rx(v, np.array([0, -.63, 1.64]), boca) - v)
    def tudo(p):
        w = sm(1.36, 1.56, p[:, 2]); a = p + w[:, None] * (rx(p, np.array([0, -.42, 1.50]), -ergue) - p)
        w = sm(.95, 1.40, p[:, 2]); a = a + w[:, None] * (rx(a, np.array([0, -.52, 1.10]), ergue * .35) - a)
        a = (a - np.array([0, -.60, .80])) * K; c, s = math.cos(vira), math.sin(vira)
        return np.stack([a[:, 0] * c - a[:, 1] * s, a[:, 0] * s + a[:, 1] * c, a[:, 2]], 1)
    return tudo(v), tudo(olhos), tudo(garg)

def tubo(pts, raios, cresce, t0):
    """corpo serpentino com placas na barriga e crista de lâminas de vento nas costas"""
    NC = 40; n = len(pts); v, f, fl, so, cr = [], [], [], [], []
    tan = np.gradient(pts, axis=0); tan /= np.linalg.norm(tan, axis=1)[:, None]; comp = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))])
    for i in range(n):
        t = Vector(tan[i]); fora = Vector((pts[i][0], pts[i][1], 0)).normalized() if i > n * .25 else Vector((0, 1, .2)); lado = t.cross(fora).normalized(); fora = lado.cross(t).normalized()
        for j in range(NC):
            a = TAU * j / NC; ca, sa = math.cos(a), math.sin(a); s = comp[i]
            esc = abs(math.sin(s * 9. + abs(sa) * 1.2)); lam = 0.      # escamas
            r = raios[i] * (1 + .09 * esc + lam + .10 * noise.noise(Vector((ca * 1.5, sa * 1.5, s * 2 + t0))))
            v.append(Vector(pts[i]) + (fora * ca + lado * sa) * r - t * lam * raios[i] * .9)
            fl.append((ca * 1.5 + sa * .6, s * .9 - t0 * .35, sa * 1.5)); cr.append(min(1., .55 * esc + lam * 1.4)); u = i / (n - 1)
            so.append(max(0., .30 * sm(.0, .05, u) * 0 + .75 * sm(.72, 1., u), 1.2 * sm(cresce - .12, cresce, u)))
    for i in range(n - 1):
        for j in range(NC): a = i * NC + j; b = i * NC + (j + 1) % NC; f.append((a, b, b + NC, a + NC))
    # crista: línguas de vento finas, varridas para trás, de tamanhos diferentes
    rnd = random.Random(8)
    for q in range(150):
        u = rnd.uniform(.02, .97); i = int(u * (n - 1)); t = Vector(tan[i]); fora = Vector((pts[i][0], pts[i][1], .35)).normalized(); lado = t.cross(fora).normalized(); fora = lado.cross(t).normalized()
        a = rnd.gauss(0, .55); rad = fora * math.cos(a) + lado * math.sin(a); R0 = raios[i]; c = R0 * rnd.uniform(.9, 2.6) * (1.2 - .5 * abs(a)); lg = R0 * rnd.uniform(.10, .24); b = len(v); tl = t.cross(rad).normalized(); dobra = rnd.uniform(-.4, .4)
        for k in range(9):
            w = k / 8; p = Vector(pts[i]) + rad * (R0 * .93 + c * .42 * (1 - (1 - w) ** 2)) + t * (c * w * (1. + .5 * w)) + tl * (c * dobra * w * w)
            for z in (-1, 0, 1): v.append(p + (tl * z + t * (-.5 * abs(z))) * lg * (1 - w) ** .8 + rad * (.02 * (z == 0))); fl.append((q * .7 + z * .3, u * 3 + w * .7 - t0 * .3, 4)); cr.append(.35 + .5 * w + .2 * (z == 0)); so.append(max(.62 * w * w, 1.2 * float(sm(cresce - .12, cresce, u)), .75 * float(sm(.80, 1., u))))
        for k in range(8):
            for z in (0, 1): d = b + k * 3 + z; f.append((d, d + 1, d + 4, d + 3))
    return v, f, fl, so, cr

def asa_vento(lado, abre, bate, base, vira):
    """asa de vento: braço, cinco dedos e membrana rasgada de ar"""
    lp = lambda a, b: a + (b - a) * abre; R = math.radians
    ombro = np.array([.0, 0.]); cot = ombro + 1.05 * np.array([math.cos(R(lp(74, 38 + bate * 16))), math.sin(R(lp(74, 38 + bate * 16)))]); pul = cot + 1.05 * np.array([math.cos(R(lp(100, 24 + bate * 24))), math.sin(R(lp(100, 24 + bate * 24)))])
    ang = [lp(100 - i * 5, 30 + bate * 26 - i * (33 - 3 * bate)) for i in range(5)]; comp = [2.1, 2.35, 2.3, 2.1, 1.75]; dedos = []
    for a, c in zip(ang, comp):
        ds = []
        for k in range(21): u = k / 20; r = R(a - 24 * u * u * (.4 + .6 * abre)); ds.append(pul + (c * u * lp(.62, 1.)) * np.array([math.cos(r), math.sin(r)]) )
        dedos.append(np.array(ds))
    corpo_ = np.array([ombro + np.array([-.02, -.95 * lp(.7, 1.)]) * (k / 20) for k in range(21)]) ; borda0 = np.array([cot + (ombro - cot) * 0 + (corpo_[20] - cot) * (k / 20) for k in range(21)])
    c, s = math.cos(vira), math.sin(vira); recuo = lp(.55, .22)
    def mundo(p, h=0.): x, z = lado * (p[0] + .16), p[1]; y = recuo * abs(p[0]) * .6 + h; return Vector((base[0] + x * c - y * s, base[1] + x * s + y * c, base[2] + z))
    v, f, fl, so, cr = [], [], [], [], []
    def folha(A, B, sem):
        b = len(v); M = 16
        for i in range(21):
            u = i / 20
            for j in range(M + 1):
                q = j / M; arco = math.sin(math.pi * q); p = A[i] * (1 - q) + B[i] * q; centro = (A[0] + B[0]) / 2; p = p + (centro - p) * .24 * arco * u ** 2       # beirada em arcos
                v.append(mundo(p, .16 * arco * math.sin(u * 2.6) + .03 * math.sin(u * 9 + q * 5))); fl.append((q * 1.6 + sem * 3, u * 1.1 - bate * .4, sem)); cr.append(.45 * (1 - arco) + .25 * abs(math.sin(q * 15 + u * 3)) ** 6); so.append(.22 + .50 * u ** 3)
        for i in range(20):
            for j in range(M): a = b + i * (M + 1) + j; f.append((a, a + 1, a + M + 2, a + M + 1))
    for i in range(4): folha(dedos[i], dedos[i + 1], i)
    folha(dedos[4], borda0 if abre > .3 else borda0, 5); 
    def osso(P, r0, r1):
        b = len(v); n = len(P)
        for i, p in enumerate(P):
            u = i / (n - 1); t = Vector((P[min(i + 1, n - 1)] - P[max(i - 1, 0)]).tolist() + [0]).normalized(); w = mundo(p); w2 = mundo(p + np.array([-t.y, t.x])) - w; r = r0 + (r1 - r0) * u
            y = Vector((-s, c, 0))
            for j in range(8): a = TAU * j / 8; v.append(w + (w2 * math.cos(a) + y * math.sin(a)) * r); fl.append((a * .4, u * 2, 9)); cr.append(.75 + .3 * math.cos(a)); so.append(0.)
        for i in range(n - 1):
            for j in range(8): a = b + i * 8 + j; d = b + i * 8 + (j + 1) % 8; f.append((a, d, d + 8, a + 8))
    lin = lambda a, b: np.array([a + (b - a) * k / 8 for k in range(9)])
    osso(lin(ombro, cot), .13, .085); osso(lin(cot, pul), .09, .065)
    for d in dedos: osso(d, .05, .008)
    g = pul + np.array([.02, .0]); osso(np.array([g + np.array([.10 * k / 8 + .16 * (k / 8) ** 2, .34 * k / 8]) for k in range(9)]), .05, .004)      # garra do pulso
    return v, f, fl, so, cr

def dragao():
    global CAB
    centro, larg, w, h = (0, 0, 2.25), 8.6, PX, PX * 3 // 4
    # 0-4 nasce da espiral · 5-8 espera carregando · 9-14 abre as asas e ruge
    Q = []
    for i in range(5): u = i / 4; Q.append(dict(sobe=u, cresce=.42 + .62 * u, boca=.02, ergue=-.25 + .30 * u, abre=0., bate=0., t=i * .5))
    for i in range(4): a = TAU * i / 4; Q.append(dict(sobe=1. + .03 * math.sin(a), cresce=1.1, boca=.04 + .05 * math.sin(a), ergue=.05 + .05 * math.cos(a), abre=0., bate=0., t=2.5 + i * .5))
    for ab, ba, bo, er, sb in ((.35, .3, .0, -.22, .93), (.80, .9, .15, .10, 1.04), (1., .55, .52, .52, 1.12), (1., .05, .64, .50, 1.12), (1., -.12, .60, .46, 1.10), (1., .10, .54, .42, 1.08)): Q.append(dict(sobe=sb, cresce=1.1, boca=bo, ergue=er, abre=ab, bate=ba, t=5. + len(Q) * .4))
    for i, q in enumerate(Q):
        if SO and i not in SO: continue
        sc = palco(centro, larg, w, h); CAB = cabeca(); luz((1, 1, .96), 560, (-5, -4.5, 8), 1.2, (0, 0, 2)); luz((.45, .75, 1), 620, (5, 4, 5), 1.6, (0, 0, 2)); luz((.55, .45, 1), 160, (3, -6, 1), 2., (0, 0, 2))
        vira = .85; base = np.array([.05, .72, -.55 + 1.75 * q["sobe"]]); mv, mt = mat_vento(True), mat_vento(False)
        c, olhos, garg = posa(q["boca"], q["ergue"], vira); c += base; olhos += base; garg += base; z = c[:, 2] - base[2]
        frente = lambda v, f: [k for k in f if sum(v[a][1] for a in k) / len(k) < -.02]; tras = lambda v, f: [k for k in f if sum(v[a][1] for a in k) / len(k) >= -.02]
        grupos = [[], []]
        W_, Y_ = PELE; fc = [k for k in CAB[1] if q["boca"] < .1 or max(Y_[a] for a in k) > -.66 or max(W_[a] for a in k) - min(W_[a] for a in k) < .3]
        o = objeto(c, fc, mv, {"fluxo": np.stack([c[:, 0] * 3.2, c[:, 1] * 3.2, c[:, 2] * 1.6 - q["t"]], 1), "some": .95 * sm(.62, .05, z), "crista": CAB[2]}); grupos[0].append(o)
        for p in olhos:
            bpy.ops.mesh.primitive_uv_sphere_add(radius=.019 * K, location=tuple(p)); e = bpy.context.object; e.data.materials.append(mat_luz((.75, .93, 1.), 6.)); grupos[0].append(e)
        l = bpy.data.lights.new("g", "POINT"); l.energy = 10 + 160 * q["boca"]; l.color = (.6, .85, 1.); l.shadow_soft_size = .08; lo = bpy.data.objects.new("g", l); lo.location = tuple(garg[0]); sc.collection.objects.link(lo)
        # corpo: do peito para trás e para baixo, uma volta e meia em torno do mago, cauda para cima
        n = 230; P = []; a0 = math.radians(80)
        ini = base + np.array([.02, .02, .62])
        for k in range(n):
            u = k / (n - 1); an = a0 + TAU * 1.42 * max(0, u - .10) / .90; rr = 1.12 + .22 * math.sin(u * 3.1); zz = .98 * (1 - u) ** 1.25 + .17 + .42 * sm(.86, 1., u)
            helice = np.array([rr * math.cos(an), rr * math.sin(an) * .95, zz + .05 * math.sin(u * 17 - q["t"] * 2)])
            P.append(bez([ini, ini + np.array([.02, .22, -.75]), helice], min(1., u / .20)) if u < .20 else helice)
        P = np.array(P)
        for _ in range(12): P[1:-1] = (P[:-2] + 2 * P[1:-1] + P[2:]) / 4
        ra = np.array([.35 * (1 + .42 * (1 - sm(.02, .20, k / (n - 1)))) * (1 - (k / (n - 1)) ** 2.0) ** .8 + .012 for k in range(n)])
        v, f, fl, so, cr = tubo(P, ra, q["cresce"], q["t"])
        for g, fs in ((0, tras(v, f)), (1, frente(v, f))):
            if fs: grupos[g].append(objeto(v, fs, mt, {"fluxo": np.array(fl), "some": so, "crista": cr}))
        if q["abre"] > .2:
            for lado in (-1, 1):
                v, f, fl, so, cr = asa_vento(lado, q["abre"], q["bate"], base + np.array([0, .30, .52]), vira * .35); grupos[0].append(objeto(v, f, mt, {"fluxo": np.array(fl), "some": np.array(so) + .55 * max(0., .3 - q["abre"]) / .3, "crista": cr}))
        for g, letra in ((0, "a"), (1, "b")):
            for k in (0, 1):
                for o in grupos[k]: o.hide_render = k != g
            foto("dragao_%02d%s" % (i, letra))

def catmull(P, n):
    P = [np.array(p, float) for p in P]; P = [2 * P[0] - P[1]] + P + [2 * P[-1] - P[-2]]; o = []
    for a, b, c, d in zip(P, P[1:], P[2:], P[3:]):
        for k in range(n): t = k / n; o.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return np.array(o + [P[-2]])

VOO_N = 26                    # quadros do voo: 0 = enrolado, 19 = a cabeça toca o chão, 20-25 = o corpo entra atrás dela
def voo():
    """carga completa: o dragão se desenrola, sobe, faz a curva no alto e mergulha de cabeça ao lado do mago. O corpo inteiro segue o mesmo caminho"""
    global CAB
    base = np.array([.05, .72, 1.20]); ini = base + np.array([.02, .02, .62]); a0 = math.radians(80); H = []
    for k in range(200):                                   # a mesma espiral do quadro carregado, da cauda para o peito
        u = 1 - k / 199; an = a0 + TAU * 1.42 * max(0, u - .10) / .90; rr = 1.12 + .22 * math.sin(u * 3.1); zz = .98 * (1 - u) ** 1.25 + .17 + .42 * sm(.86, 1., u); q = np.array([rr * math.cos(an), rr * math.sin(an) * .95, zz])
        H.append(bez([ini, ini + np.array([.02, .22, -.75]), q], min(1., u / .20)) if u < .20 else q)
    H = np.array(H); n0 = len(H); ar = catmull([ini, (-.35, .95, 3.3), (-1.35, .85, 4.45), (-1.55, .55, 5.5), (-.45, .25, 6.2), (.95, .0, 5.85), (1.65, -.2, 4.6), (1.05, -.35, 3.2), (.42, -.42, 1.4), (.12, -.45, 0.), (-.25, -.48, -2.2), (-.6, -.5, -5.), (-1., -.5, -9.), (-1.4, -.5, -14.)], 40)
    P = np.vstack([H[:-1], ar])
    for _ in range(14): P[1:-1] = (P[:-2] + 2 * P[1:-1] + P[2:]) / 4
    S = np.concatenate([[0], np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]); em = lambda s: np.array([np.interp(s, S, P[:, i]) for i in range(3)]); s0 = S[n0 - 1]; toque = S[n0 + int(np.argmin(np.abs(P[n0:, 2])))]; print("caminho", s0, toque)
    larg = 9.4; h = 1.1; centro = (-.85, 0, 3.3)
    for i in range(VOO_N):
        if SO and i not in SO: continue
        u = i / 19; sf = s0 + (toque - 1.9 - s0) * (u ** 1.25 if u <= 1 else 1) + max(0, i - 19) * 1.75        # peito; a cabeça vai 1,9 m à frente
        sc = palco(centro, larg, PX, round(PX * h)); CAB = cabeca(); luz((1, 1, .96), 1500, (-6, -5.5, 11), 1.6, (0, 0, 4)); luz((.45, .75, 1), 1500, (6, 5, 7), 2., (0, 0, 4)); luz((.55, .45, 1), 420, (3, -7, 2), 2.5, (0, 0, 3)); mv, mt = mat_vento(True), mat_vento(False)
        # corpo: trecho do caminho atrás do peito
        solta = min(1., i / 5.); n = 230; comp = s0 * 1.0; L_ = np.array([em(max(0, sf - comp * k / (n - 1))) for k in range(n)]); L_[:, 0] += .05 * np.sin(np.linspace(0, 16, n) - i * .9) * min(1, i / 4); ra = np.array([.35 * (1 + .42 * (1 - sm(.02, .20, k / (n - 1)))) * (1 - (k / (n - 1)) ** 2.0) ** .8 * (1 - solta * (1 - float(sm(-.03, .022, k / (n - 1))))) + .012 for k in range(n)])
        v, f, fl, so, cr = tubo(L_, ra, 1.1, 4.5 + i * .45); v = np.array([tuple(p) for p in v]); so = np.array(so)
        # cabeça: da pose erguida para a pose de voo, com o pescoço no rumo do caminho
        t = em(sf + 1.0) - em(sf + .1); t /= np.linalg.norm(t); ref = np.array([0, 1., .2]) * (1 - solta) + solta * np.array([-t[2], .25, t[0]])
        d_ = ref - t * ref.dot(t); d_ /= np.linalg.norm(d_); lado = np.cross(d_, t); ph = math.radians(12 + 30 * float(sm(.50, .75, u))); B = np.array([[1, 0, 0], [0, math.cos(ph), math.sin(ph)], [0, -math.sin(ph), math.cos(ph)]]).T; M_ = np.stack([lado, d_, t], 1) @ B.T
        boca = .10 + .45 * sm(.45, .8, u); c, ol, ga = posa(boca, (.05 + .75 * solta + .45 * float(sm(.45, .72, u))), .85 * (1 - solta)); e0 = np.array([0, .27 - .17 * solta, .42 + .22 * solta])
        def leva(p): giro = (p - e0) @ M_.T + em(sf); return (p + base) * (1 - solta) + giro * solta
        ce, oe, ge = leva(c), leva(ol), leva(ga); W_, Y_ = PELE; fc = [k for k in CAB[1] if max(Y_[a] for a in k) > -.66 or max(W_[a] for a in k) - min(W_[a] for a in k) < .3]
        parte = lambda V_, F, g: [k for k in F if min(V_[a][2] for a in k) > -.05 and ((sum(V_[a][1] for a in k) / len(k) < -.02) == (g == 1))]
        gr = [[], []]
        for g in (0, 1):
            x = parte(ce, fc, g); y = parte(v, f, g)
            if x: gr[g].append(objeto(ce, x, mv, {"fluxo": np.stack([c[:, 0] * 3.2, c[:, 1] * 3.2, c[:, 2] * 1.6 - 4.5 - i * .5], 1), "some": .95 * sm(.62 - .30 * solta, .05 - .25 * solta, c[:, 2]) + .8 * sm(.45, -.05, ce[:, 2]), "crista": CAB[2]}))
            if y: gr[g].append(objeto(v, y, mt, {"fluxo": np.array(fl), "some": so + .8 * sm(.45, -.05, v[:, 2]), "crista": cr}))
        for p in oe:
            if p[2] > .1: bpy.ops.mesh.primitive_uv_sphere_add(radius=.019 * K, location=tuple(p)); e = bpy.context.object; e.data.materials.append(mat_luz((.75, .93, 1.), 6.)); gr[1 if p[1] < -.02 else 0].append(e)
        if ge[0][2] > .1: l = bpy.data.lights.new("g", "POINT"); l.energy = 10 + 160 * boca; l.color = (.6, .85, 1.); l.shadow_soft_size = .08; lo = bpy.data.objects.new("g", l); lo.location = tuple(ge[0]); sc.collection.objects.link(lo)
        # asas: abrem na subida, batem, e no mergulho fecham para trás
        ab = float(sm(.12, .38, u) * (1 - .62 * sm(.66, .86, u)))
        if ab > .06 and i < 23:
            sa = sf - .55; ta = em(sa + .3) - em(sa - .3); ta /= np.linalg.norm(ta); da = d_ - ta * d_.dot(ta); da /= np.linalg.norm(da); la = np.cross(da, ta); o_ = em(sa) + da * .12; bate = math.sin(i * 1.05) * (1 - .8 * sm(.66, .86, u)); beta = .30 + .55 * bate
            for ld in (-1, 1):
                av, af, afl, aso, acr = asa_vento(ld, ab, .25 * bate, np.zeros(3), 0.); q = np.array([tuple(p) for p in av]); fora = la * ld * math.cos(beta) + da * math.sin(beta); nor = da * math.cos(beta) - la * ld * math.sin(beta)
                w = o_ + np.outer(np.abs(q[:, 0]), fora) + np.outer(q[:, 2] * (1 - 1.75 * sm(.60, .80, u)) - .25 * ab * np.abs(q[:, 0]), ta) + np.outer(q[:, 1], nor)
                for g in (0, 1):
                    x = parte(w, af, g)
                    if x: gr[g].append(objeto(w, x, mt, {"fluxo": np.array(afl), "some": np.array(aso) + .8 * max(0., .35 - ab) / .35 + .8 * sm(.45, -.05, w[:, 2]), "crista": acr}))
        for g, letra in ((0, "a"), (1, "b")):
            for k in (0, 1):
                for o in gr[k]: o.hide_render = k != g
            foto("voo_%02d%s" % (i, letra))

# ------------------------------------------------------------------ nuvem dourada
def nuvem():
    """cumulus de anime: gomos redondos com sombra em degraus e caracóis riscados; 16 direções no piso (a cada 22,5 graus, sentido horário a partir da direita)"""
    G = []
    for x, y, z, r in ((0, 0, 0, .50), (.36, .02, -.02, .42), (-.36, 0, -.02, .42), (.66, .05, -.06, .30), (-.64, -.04, -.08, .31)): G.append((x, y, z, r))
    rnd = random.Random(23)
    for k in range(14):                                    # coroa de gomos em volta e embaixo
        a = TAU * k / 14 + rnd.uniform(-.1, .1); r = rnd.uniform(.25, .36); G.append((.74 * math.cos(a), .50 * math.sin(a), rnd.uniform(-.20, .12), r))
    for k in range(9): a = k * 2.4; q = math.sqrt((k + .5) / 9); G.append((.58 * q * math.cos(a), .40 * q * math.sin(a), .22 + .10 * (1 - q), rnd.uniform(.24, .32)))
    for k in range(10): a = k * 2.4 + 1; q = math.sqrt((k + .5) / 10); G.append((.62 * q * math.cos(a), .38 * q * math.sin(a), -.27, rnd.uniform(.20, .29)))
    for k in range(9): a = k * 2.399 + .4; e = rnd.uniform(-.5, .5); G.append((.90 * math.cos(a) * math.cos(e), .62 * math.sin(a) * math.cos(e), .30 * math.sin(e), rnd.uniform(.17, .23)))
    G = np.array(G)
    centro, larg = (0, 0, 0), 2.7; sc = palco(centro, larg, PX, PX * 3 // 4)
    mb = bpy.data.materials.new("n"); mb.use_nodes = True; nt = mb.node_tree; nt.nodes.clear(); at = nt.nodes.new("ShaderNodeAttribute"); at.attribute_name = "cor"; em = nt.nodes.new("ShaderNodeEmission"); ou = nt.nodes.new("ShaderNodeOutputMaterial")
    nt.links.new(at.outputs["Color"], em.inputs[0]); nt.links.new(em.outputs[0], ou.inputs[0])
    for c in G: bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=5, radius=c[3], location=tuple(c[:3]))
    for o in sc.objects:
        if o.type == "MESH": o.select_set(True)
    bpy.context.view_layer.objects.active = next(o for o in sc.objects if o.type == "MESH"); bpy.ops.object.join(); o = bpy.context.object
    md = o.modifiers.new("r", "REMESH"); md.mode = "VOXEL"; md.voxel_size = .011; md2 = o.modifiers.new("s", "SMOOTH"); md2.iterations = 3; bpy.ops.object.modifier_apply(modifier="r"); bpy.ops.object.modifier_apply(modifier="s")
    me = o.data; me.materials.clear(); me.materials.append(mb); me.polygons.foreach_set("use_smooth", [True] * len(me.polygons)); N = len(me.vertices)
    V = np.zeros(N * 3); me.vertices.foreach_get("co", V); V = V.reshape(-1, 3); NO = np.zeros(N * 3); me.vertices.foreach_get("normal", NO); NO = NO.reshape(-1, 3)
    D = np.linalg.norm(V[:, None, :] - G[None, :, :3], axis=2) - G[None, :, 3]; ord_ = np.argsort(D, axis=1); d1 = D[np.arange(N), ord_[:, 0]]; d2 = D[np.arange(N), ord_[:, 1]]; dono = ord_[:, 0]
    vinco = np.exp(-np.maximum(d2 - d1, 0) / .012); fofo = np.exp(-np.maximum(d2 - d1, 0) / .06)
    ruga = np.array([noise.noise(Vector(p * 3.)) for p in V]); at_ = me.attributes.new("cor", "FLOAT_COLOR", "POINT"); grande = G[:, 3] > .20
    lin = lambda c: np.where(np.array(c) <= .04045, np.array(c) / 12.92, ((np.array(c) + .055) / 1.055) ** 2.4)
    PAL = [lin(c) for c in ((.60, .37, .10), (.84, .60, .17), (.965, .80, .29), (.995, .92, .48), (1., .985, .78))]
    o.name = "nuvem"; bpy.data.libraries.write(SAIDA + "/nuvem.blend", {o})            # recorte do personagem sentado (primordial_vento_mago.py)
    for i in range(16):
        if SO and i not in SO: continue
        gy = -i * TAU / 16
        if os.environ.get("DIRECOES") == "jogo":          # pares = direções do jogo, ímpares = meio caminho (sentado.py)
            sys.path.append(os.path.dirname(os.path.abspath(__file__))); import sentado; gy = sentado.chao(i)
        c, s = math.cos(gy), math.sin(gy)
        o.rotation_euler = (0, 0, gy); W = np.stack([V[:, 0] * c - V[:, 1] * s, V[:, 0] * s + V[:, 1] * c, V[:, 2]], 1); NW = np.stack([NO[:, 0] * c - NO[:, 1] * s, NO[:, 0] * s + NO[:, 1] * c, NO[:, 2]], 1); GW = np.stack([G[:, 0] * c - G[:, 1] * s, G[:, 0] * s + G[:, 1] * c, G[:, 2]], 1)
        L = np.array([-.48, -.42, .77]); L /= np.linalg.norm(L); vista = np.array([0, -math.cos(math.radians(30)), math.sin(math.radians(30))]); cima = np.array([0, math.sin(math.radians(30)), math.cos(math.radians(30))])
        lu = NW @ L + .16 * ruga + .45 * W[:, 2] - .30 * fofo
        # caracol riscado de frente para quem olha
        rel = (W - GW[dono]) / G[dono, 3][:, None]; px, py = rel[:, 0], rel @ cima; r = np.hypot(px, py); th = np.arctan2(py, px) * np.where(dono % 2, 1, -1) + dono * 1.7
        fase = (r * 1.75 - th / TAU) % 1.; dist = np.minimum(fase, 1 - fase) / 1.75; esp = np.exp(-(dist / .035) ** 2) * sm(.86, .66, r) * sm(.03, .12, r) * grande[dono] * (dono % 3 != 1) * sm(.35, .6, NW @ vista)
        k = np.clip(lu, -1, 1); cor = np.repeat(PAL[0][None], N, 0)
        for lim, p in zip((-.42, -.02, .36, .80), PAL[1:]): w = sm(lim - .045, lim + .045, k)[:, None]; cor = cor * (1 - w) + p * w
        tr = np.clip(np.maximum(vinco * .85, esp * .85), 0, 1)[:, None]; cor = cor * (1 - tr) + lin((.62, .36, .08)) * tr
        contorno = sm(.26, .10, NW @ vista)[:, None]; cor = cor * (1 - .55 * contorno) + lin((.70, .43, .11)) * .55 * contorno
        at_.data.foreach_set("color", np.hstack([cor, np.ones((N, 1))]).astype(np.float32).ravel()); me.update(); foto("nuvem_%02d" % i)

# ------------------------------------------------------------------ esfera do caos
def caos():
    """bola de nuvem de tempestade em gomos, girando (12 quadros fecham a volta: três terços iguais).
    a = luz de fora em cinza · b = frestas entre os gomos, por onde o clarão de dentro vaza"""
    rnd = random.Random(11); B = []
    for k in range(17):                                    # gomos de um terço da esfera
        z = -1 + 2 * (k + .5) / 17; B.append((rnd.uniform(0, TAU / 3), z * .74 * rnd.uniform(.9, 1.1), math.sqrt(max(.02, 1 - z * z)) * .74 * rnd.uniform(.88, 1.12), rnd.uniform(.20, .37), rnd.uniform(0, TAU)))
    for k in range(15): z = rnd.uniform(-.92, .92); B.append((rnd.uniform(0, TAU / 3), z * .95, math.sqrt(1 - z * z) * .95, rnd.uniform(.10, .19), rnd.uniform(0, TAU)))
    def ruido_(p): return sum(noise.noise(Vector(p * 4.2 * 2 ** o)) * .55 ** o for o in range(4))
    for q in range(12):
        if SO and q not in SO: continue
        G, setor = [(0, 0, 0, .74)], [0.]
        for a, z, r, R, fase in B:
            for t in range(3): an = a + TAU / 3 * t + TAU / 3 * q / 12; G.append((r * math.cos(an), r * math.sin(an), z, R * (1 + .13 * math.sin(TAU * q / 12 + fase)))); setor.append(an)
        G = np.array(G); setor = np.array(setor); sc = palco((0, 0, 0), 2.7, PX, PX)
        for c in G: bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=4, radius=c[3], location=tuple(c[:3]))
        for o in sc.objects: o.select_set(o.type == "MESH")
        bpy.context.view_layer.objects.active = next(o for o in sc.objects if o.type == "MESH"); bpy.ops.object.join(); o = bpy.context.object
        md = o.modifiers.new("r", "REMESH"); md.mode = "VOXEL"; md.voxel_size = .016; md = o.modifiers.new("s", "SMOOTH"); md.iterations = 4; bpy.ops.object.modifier_apply(modifier="r"); bpy.ops.object.modifier_apply(modifier="s")
        me = o.data; N = len(me.vertices); V = np.zeros(N * 3); me.vertices.foreach_get("co", V); V = V.reshape(-1, 3); NO = np.zeros(N * 3); me.vertices.foreach_get("normal", NO); NO = NO.reshape(-1, 3)
        D = np.linalg.norm(V[:, None, :] - G[None, :, :3], axis=2) - G[None, :, 3]; od = np.argsort(D, axis=1)[:, :2]; dd = D[np.arange(N), od[:, 1]] - D[np.arange(N), od[:, 0]]; dono = od[:, 0]
        an = setor[dono]; c, s_ = np.cos(-an), np.sin(-an); loc = np.stack([V[:, 0] * c - V[:, 1] * s_, V[:, 0] * s_ + V[:, 1] * c, V[:, 2]], 1); ru = np.array([ruido_(p) for p in loc])
        fr = np.exp(-np.maximum(dd, 0) / .035); V2 = V + NO * (ru * .055 * (1 - fr))[:, None]; me.vertices.foreach_set("co", V2.ravel()); me.polygons.foreach_set("use_smooth", [True] * len(me.polygons)); me.update()
        me.attributes.new("fresta", "FLOAT", "POINT").data.foreach_set("value", np.clip(fr * 1.1 + .10 * np.clip(-ru, 0, 1), 0, 1).astype(np.float32))
        ma = bpy.data.materials.new("a"); ma.use_nodes = True; b = next(n for n in ma.node_tree.nodes if n.type == "BSDF_PRINCIPLED"); b.inputs["Base Color"].default_value = (.8, .8, .8, 1); b.inputs["Roughness"].default_value = .9
        mb = bpy.data.materials.new("b"); mb.use_nodes = True; nt = mb.node_tree; nt.nodes.clear(); at = nt.nodes.new("ShaderNodeAttribute"); at.attribute_name = "fresta"; em = nt.nodes.new("ShaderNodeEmission"); ou = nt.nodes.new("ShaderNodeOutputMaterial"); nt.links.new(at.outputs["Fac"], em.inputs[0]); nt.links.new(em.outputs[0], ou.inputs[0])
        luz((1, 1, 1), 230, (-3.4, -2.2, 3.6), .8, (0, 0, 0)); luz((1, 1, 1), 60, (3.6, 1.8, .4), 1., (0, 0, 0)); bg = next(n for n in sc.world.node_tree.nodes if n.type == "BACKGROUND"); bg.inputs[0].default_value = (1, 1, 1, 1); bg.inputs[1].default_value = .10
        me.materials.clear(); me.materials.append(ma); foto("caos_%02da" % q); me.materials[0] = mb; foto("caos_%02db" % q)

{"dragao": dragao, "voo": voo, "nuvem": nuvem, "caos": caos}[QUAL]()
