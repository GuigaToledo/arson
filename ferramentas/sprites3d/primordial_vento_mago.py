# Personagem das primordiais de Vento, com o corpo e as roupas do jogo (rig.py, itens3d.py, maos.py). Uso:
#   blender -b --factory-startup --python primordial_vento_mago.py -- <saida> <gente|asas|asasjogo|sentado> [px] [amostras] [linhas "0,3"]
# gente   = mago vestido nas poses da prévia (linhas: LINHAS)
# asas    = asas do trovão presas ao osso das costas, nas mesmas poses; o corpo vestido vira recorte,
#           então a camada vai POR CIMA do personagem e já some onde o corpo tapa (vale nas 8 direções)
# asasjogo = as asas em todas as animações do personagem (depois: asas_folhas.py)
# sentado = mago de pernas cruzadas sobre a nuvem dourada, em 16 direções; a nuvem é recorte
import bpy, bmesh, sys, os, math, random
import numpy as np
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree
AQUI = os.path.dirname(os.path.abspath(__file__)); sys.path.append(AQUI)
ARG = sys.argv[sys.argv.index("--") + 1:]; SAIDA, QUAL = ARG[0], ARG[1]
PX = int(ARG[2]) if len(ARG) > 2 else 384
AM = int(ARG[3]) if len(ARG) > 3 else 24
SO = [int(x) for x in ARG[4].split(",")] if len(ARG) > 4 and ARG[4] else None
TAU = 2 * math.pi; V = Vector
bpy.ops.wm.read_factory_settings(use_empty=True)
import rig, itens3d, roupas, maos
R = rig.carregar(); arm, body = R.arm, R.body; sc = bpy.context.scene

def veste(estilo, cor, ac):
    antes = set(bpy.data.objects.keys())
    itens3d.construir(arm, body, estilo, dict(estilo=estilo, cor=cor, acento=ac, brilho=.6, slot=0, nome=estilo))
    return [bpy.data.objects[n] for n in set(bpy.data.objects.keys()) - antes]
VERDE = (.10, .42, .40, 1); OURO = (.95, .78, .42, 1)
BOTA = veste("boots", (.35, .22, .14, 1), OURO); TUN = veste("robe", VERDE, OURO); CHA = veste("wizardhat", (.09, .36, .36, 1), OURO)
for o in CHA:
    for v in o.data.vertices: v.co.z += .035               # a aba não encosta no nariz
CAJ = veste("staff", (.20, .17, .26, 1), (.62, .50, 1., 1)); MAOS = maos.Maos(R, CAJ, "staff")
for o in bpy.data.objects:
    if o.name == "Icosphere": o.hide_render = True
CORPO = [o for o in bpy.data.objects if o.type == "MESH" and not o.hide_render]

# ------------------------------------------------------------ câmera e luz iguais às do jogo
sc.render.engine = "CYCLES"; sc.cycles.samples = AM; sc.cycles.use_denoising = True; sc.cycles.transparent_max_bounces = 16; sc.cycles.max_bounces = 4
pr = bpy.context.preferences.addons["cycles"].preferences
try:
    pr.compute_device_type = "OPTIX"; pr.get_devices()
    for d in pr.devices: d.use = d.type == "OPTIX"
    sc.cycles.device = "GPU"; sc.render.use_persistent_data = True
except Exception as ex: print("SEM GPU", ex)
sc.render.film_transparent = True; sc.render.threads_mode = "FIXED"; sc.render.threads = 6
sc.render.image_settings.file_format = "PNG"; sc.render.image_settings.color_mode = "RGBA"
cd = bpy.data.cameras.new("c"); cd.type = "ORTHO"; cd.sensor_fit = "HORIZONTAL"; cam = bpy.data.objects.new("c", cd); sc.collection.objects.link(cam); sc.camera = cam
EL = math.radians(30); VC = V((0, -math.cos(EL), math.sin(EL))); CIMA = V((0, math.sin(EL), math.cos(EL)))
def camera(larg, razao, pe):
    """larg em metros; o ponto (0,0,0) cai em pe (fração do quadro a partir do alto, esquerda)"""
    cd.ortho_scale = larg; alt = larg * razao; sc.render.resolution_x = PX; sc.render.resolution_y = round(PX * razao)
    cam.location = VC * 20 + CIMA * ((pe[1] - .5) * alt) + V(((.5 - pe[0]) * larg, 0, 0)); cam.rotation_euler = (math.radians(90) - EL, 0, 0)
def lamp(energia, cor, rot, tam):
    l = bpy.data.lights.new("l", "SUN"); l.energy = energia; l.color = cor; l.angle = math.radians(tam); o = bpy.data.objects.new("l", l); o.rotation_euler = [math.radians(a) for a in rot]; sc.collection.objects.link(o)
lamp(4.5, (1., .86, .68), (50, 0, -55), 6); lamp(3., (.55, .65, 1.), (60, 0, 150), 4); lamp(.9, (.7, .6, .55), (70, 0, 40), 30)
w = bpy.data.worlds.new("w"); w.use_nodes = True; w.node_tree.nodes["Background"].inputs[1].default_value = .15; sc.world = w
def tom(jogo): sc.view_settings.view_transform = "AgX" if jogo else "Standard"
def foto(n): bpy.context.view_layer.update(); sc.render.filepath = os.path.join(SAIDA, n + ".png"); bpy.ops.render.render(write_still=True)

# ------------------------------------------------------------ poses
def gira(chao): R.pivot.rotation_euler = (0, 0, chao + math.pi / 2)            # chao: ângulo no piso (0 = direita, 90 = fundo)
def oito(d): a = d * math.pi / 4; return math.atan2(-math.sin(a) * 2, math.cos(a))
CIMAB = [b.name for b in arm.data.bones if b.name == "spine_01" or "spine_01" in [p.name for p in b.parent_recursive]]
def pose(jogo, k, n):
    if jogo == "death":
        f = R.animacao("Death01"); R.quadro(1 + round(k * (f - 1) / (n - 1)))
    elif jogo == "cast":
        f = R.animacao("Spell_Simple_Shoot"); R.quadro(1 + round(k * (f - 1) / (n - 1)))
    else:
        f = R.animacao({"idle": "Idle_Loop", "run": "Jog_Fwd_Loop"}[jogo]); R.quadro(1 + round(k * (f - 1) / n))
    MAOS.aplicar(jogo, k, n); bpy.context.view_layer.update()
# (animação, direção ou None = uma direção por coluna, quadro parado)
LINHAS = [("idle", None), ("run", 1), ("run", 5), ("cast", 7), ("cast", 0)]

# ------------------------------------------------------------ asas de penas
def bvh_mundo(objs):
    dg = bpy.context.evaluated_depsgraph_get(); vs, fs = [], []
    for o in objs:
        e = o.evaluated_get(dg); me = e.to_mesh(); b = len(vs); vs += [e.matrix_world @ v.co for v in me.vertices]; fs += [[b + i for i in p.vertices] for p in me.polygons]; e.to_mesh_clear()
    return BVHTree.FromPolygons(vs, fs)

def mat_pena():
    m = bpy.data.materials.new("pena"); m.use_nodes = True; nt = m.node_tree; b = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED"); a = nt.nodes.new("ShaderNodeAttribute"); a.attribute_name = "cor"; g = nt.nodes.new("ShaderNodeAttribute"); g.attribute_name = "luz"
    nt.links.new(a.outputs["Color"], b.inputs["Base Color"]); nt.links.new(g.outputs["Color"], b.inputs["Emission Color"]); b.inputs["Emission Strength"].default_value = 1.; b.inputs["Roughness"].default_value = .55; return m

def misto(a, b, t): return a + (b - a) * min(1., max(0., t))
C = lambda *c: np.array(c, float)
def dir_(lado, e, r): e, r = math.radians(e), math.radians(r); return V((lado * math.cos(e) * math.cos(r), math.cos(e) * math.sin(r), math.sin(e)))
S0 = None
def asa(lado, abre, fase, mat):
    """asa de pássaro: braço, antebraço e mão; primárias em leque na mão, secundárias caindo do antebraço, coberteiras em escama dos dois lados.
    abre 0 = dobrada nas costas .. 1 = estendida para os lados; fase = batida (rad), a ponta chega atrasada"""
    lp = lambda a, b: a + (b - a) * abre; q, q2, q3 = math.sin(fase) * abre, math.sin(fase - .7) * abre, math.sin(fase - 1.4) * abre
    e = [lp(66, 46 + 13 * q), lp(-30, 24 + 18 * q2), lp(-78, -4 + 24 * q3)]; r = [lp(62, 30), lp(58, 14 - 4 * q), lp(66, 20 - 6 * q2)]
    L = [.37, .51, .36]; P = [V((lado * .055, S0.y, S0.z))]
    for i in range(3): P.append(P[-1] + dir_(lado, e[i], r[i]) * L[i])
    ac = [0, L[0], L[0] + L[1], sum(L)]
    def osso(s):
        s = max(0., min(ac[3], s)); i = 0 if s < ac[1] else 1 if s < ac[2] else 2; return P[i].lerp(P[i + 1], (s - ac[i]) / L[i])
    def eixo(s): return (osso(s + .10) - osso(s - .10)).normalized()
    rnd = random.Random(4); vs, fs, co, lu = [], [], [], []
    def pena(s, fi, comp, larg, alt, cor0, cor1, bri, curva=.16):
        """s = lugar no braço; fi = graus do eixo da asa para baixo; alt = camada (+ costas, - frente)"""
        u = eixo(s); baixo = V((0, -.22, -1)); baixo = (baixo - u * baixo.dot(u)).normalized(); n = u.cross(baixo) * lado; comp *= 1.28; larg *= 1.30; alt *= 1.2
        if n.y < 0: n = -n
        f = math.radians(fi); d = u * math.cos(f) + baixo * math.sin(f); t_ = (u * -math.sin(f) + baixo * math.cos(f)); b0 = osso(s) + n * alt - d * comp * .04; b = len(vs); N, M = 15, 7; corte = [rnd.uniform(.12, .9) for _ in range(3)]
        for i in range(N):
            t = i / (N - 1); w = larg * .5 * min(1., t * 5 + .30) * (1. if t < .70 else math.sqrt(max(0., 1 - ((t - .70) / .30) ** 2)) * .94 + .03)
            for j in range(M):
                v = j / (M - 1) * 2 - 1; ww = w * (.72 if v < 0 else 1.18)
                if abs(v) > .9:
                    for c in corte: ww *= 1 - .22 * math.exp(-((t - c) / .02) ** 2)
                p = b0 + d * (comp * (t - .10 * abs(v) ** 1.5 * t)) + t_ * (v * ww + curva * comp * t * t) + n * (.05 * comp * t * t - .20 * abs(v) * ww * .5 + (0.004 if j == 3 else 0)); vs.append(p)
                barba = .93 + .07 * math.sin((t * 2.2 - abs(v) * .30) * 60); c = misto(cor0, cor1, t ** 1.2) * barba * (1 - .34 * abs(v) ** 5); c = misto(c, C(1, 1, 1), .55 * (1 - t) if j == 3 else 0.); co.append(c)
                fio = math.exp(-((v - .30 * math.sin(t * 13 + s * 31 + comp * 9)) / .16) ** 2) * bri * (.35 + .65 * t); lu.append(c * .34 + C(.30, .52, 1.) * fio * .75 + (C(.6, .8, 1.) * .30 * bri if j in (0, 6) else 0) * t)
        for i in range(N - 1):
            for j in range(M - 1): a = b + i * M + j; fs.append((a, a + 1, a + M + 1, a + M))
    CL, AZ, IN, VI = C(.90, .95, 1.), C(.42, .62, .98), C(.10, .13, .46), C(.24, .12, .62)
    for i in range(11):                                  # primárias: a de fora é a mais comprida e quase segue a mão
        f = i / 10; pena(ac[2] + L[2] * (1 - f * .92), lp(86 + 4 * f, 6 + 66 * f), (1.00 - .30 * f) * (1 + .03 * math.sin(i * 7)) * lp(.86, 1.), .150, -.004 * i + .012, misto(CL, AZ, .35), misto(IN, VI, .4), 1.)
    for i in range(13):                                  # secundárias
        f = i / 12; pena(ac[2] - (L[1] + .04) * f, lp(92, 74 + 16 * f), (.70 - .10 * f) * (1 + .03 * math.sin(i * 5)), .150, -.030 - .003 * i, misto(CL, AZ, .22), misto(AZ, IN, .75), .55)
    for i in range(7): f = i / 6; pena(L[0] * (1 - f * .95), lp(96, 90 + 12 * f), .56 - .16 * f, .140, -.060 - .003 * i, misto(CL, AZ, .2), misto(AZ, IN, .45), .35)
    for lado_, base in ((1, .014), (-1, -.030)):          # coberteiras: quatro fileiras por fora, por dentro também
        for fila, (qt, comp, larg, sobe) in enumerate(((22, .42, .115, 0.), (26, .29, .092, .018), (30, .19, .072, .034), (34, .11, .052, .048))):
            for i in range(qt):
                f = (i + .5 * (fila % 2)) / qt; s = ac[3] * (1 - f); fi = lp(92, 14 + 74 * min(1., f * 2.2) ** .8 if s > ac[2] - .1 else 80 + 14 * f) + rnd.uniform(-5, 5)
                pena(s, fi, comp * (1 - .30 * f) * rnd.uniform(.92, 1.08), larg * rnd.uniform(.92, 1.08), base + lado_ * (.012 * fila + .014), misto(CL, AZ, .10 * (3 - fila)), misto(CL, AZ, .85 - .22 * fila), .18, .10)
    for i in range(16):                                   # penugem na raiz: funde a asa com as costas
        a = rnd.uniform(-1, 1); pena(rnd.uniform(-.0, .07), 70 + 40 * a, rnd.uniform(.12, .20), .07, .02 + rnd.uniform(-.04, .03), CL, misto(CL, AZ, .5), .1, .1)
    for i in range(3):                                    # carne do braço por baixo das penas
        for k in range(9):
            u = (P[i + 1] - P[i]).normalized(); a1 = u.orthogonal().normalized(); a2 = u.cross(a1); b = len(vs) if k == 0 else b; c = P[i].lerp(P[i + 1], k / 8); ra = [.034, .026, .020, .008]; rr = ra[i] + (ra[i + 1] - ra[i]) * k / 8
            for j in range(8): vs.append(c + (a1 * math.cos(TAU * j / 8) + a2 * math.sin(TAU * j / 8)) * rr); co.append(CL * .9); lu.append(CL * .2)
        for k in range(8):
            for j in range(8): a = b + k * 8 + j; d = b + k * 8 + (j + 1) % 8; fs.append((a, d, d + 8, a + 8))
    me = bpy.data.meshes.new("asa"); me.from_pydata([tuple(p) for p in vs], [], fs); me.polygons.foreach_set("use_smooth", [True] * len(fs))
    lin = lambda c: np.where(c <= .04045, c / 12.92, ((np.clip(c, 0, 4) + .055) / 1.055) ** 2.4)
    for nome, d in (("cor", co), ("luz", lu)): me.attributes.new(nome, "FLOAT_COLOR", "POINT").data.foreach_set("color", np.hstack([lin(np.array(d)), np.ones((len(d), 1))]).astype(np.float32).ravel())
    me.materials.append(mat); o = bpy.data.objects.new("asa", me); sc.collection.objects.link(o); return o

def matriz_costas(): b = arm.data.bones["spine_03"]; return arm.matrix_world @ arm.pose.bones["spine_03"].matrix @ b.matrix_local.inverted() @ arm.matrix_world.inverted()

def fazer_gente(nome="gente"):
    camera(3., 1., (.5, .90)); tom(True)
    for li, (jogo, d) in enumerate(LINHAS):
        if SO and li not in SO: continue
        for k in range(8): gira(oito(k if d is None else d)); pose(jogo, 0 if d is None else k, 8); foto("%s_%02d" % (nome, li * 8 + k))

def fazer_caido():
    """caindo (ao contrário: levantando) em duas direções: SE e SW, 12 quadros cada"""
    camera(3.6, 1., (.5, .66)); tom(True)
    for li, d in enumerate((1, 3)):
        for k in range(12):
            if SO and li * 12 + k not in SO: continue
            gira(oito(d)); pose("death", k, 12); foto("caido_%02d" % (li * 12 + k))

def fazer_asas():
    """linhas 0-7: parado em cada direção, batendo · 8-11: poses de LINHAS[1:] · 12: abrindo, virado para SE"""
    global S0
    camera(5.0, 5 / 6, (.5, .80)); tom(False)
    for o in CORPO: o.is_holdout = True
    osso = arm.data.bones["spine_03"]; z = (arm.matrix_world @ osso.head_local).z + .10
    bv = BVHTree.FromPolygons([body.matrix_world @ v.co for v in body.data.vertices], [list(p.vertices) for p in body.data.polygons]); h = bv.ray_cast(V((.07, 1.5, z)), V((0, -1, 0)))[0]; S0 = V((0, h.y + .012, z)); print("COSTAS", S0)
    mat = mat_pena(); PRONTAS = {}                        # a mesma batida serve em todas as direções
    for li in range(13):
        if SO and li not in SO: continue
        jogo, d = ("idle", li) if li < 8 else LINHAS[li - 7] if li < 12 else ("idle", 1)
        for k in range(8):
            gira(oito(d)); pose(jogo, 0 if li < 8 or li == 12 else k, 8); ab = 1. if li < 12 else [.0, .10, .28, .52, .76, .94, 1.04, 1.][k]; m = matriz_costas(); ch = (ab, round(TAU * k / 8 if li < 12 else 1.2 - 1.2 * k / 7, 4)); os_ = PRONTAS.get(ch) or [asa(lado, ab, ch[1], mat) for lado in (-1, 1)]; PRONTAS[ch] = os_
            for o in os_: o.matrix_world = m; o.hide_render = False
            foto("asas_%03d" % (li * 8 + k))
            for o in os_: o.hide_render = True

# ------------------------------------------------------------ sentado na nuvem
ALTO = .43                                                # altura do assento acima do centro da nuvem
def sentar(chao):
    gira(chao); R.animacao("Idle_Loop"); R.quadro(1); Q = Matrix.Rotation(R.pivot.rotation_euler.z, 3, "Z"); b = arm.data.bones; pb = arm.pose.bones; at = bpy.context.view_layer.update
    rest = {x.name: x.matrix_local.copy() for x in b}; base = maos._base
    def por(n, cabeca, rot): pb[n].matrix = Matrix.Translation(cabeca) @ (rot @ rest[n].to_3x3()).to_4x4(); at()
    p0 = V((0, .06, ALTO + .115)); por("pelvis", Q @ p0, Q @ Matrix.Rotation(math.radians(8), 3, "X"))
    por("spine_01", pb["spine_01"].head.copy(), Q @ Matrix.Rotation(math.radians(-4), 3, "X")); por("spine_02", pb["spine_02"].head.copy(), Q @ Matrix.Rotation(math.radians(-6), 3, "X")); por("spine_03", pb["spine_03"].head.copy(), Q @ Matrix.Rotation(math.radians(-2), 3, "X"))
    joelho = {}
    for s, x in (("l", 1), ("r", -1)):
        co, ca, pe = "thigh_" + s, "calf_" + s, "foot_" + s; H = pb[co].head.copy(); L1 = (b[ca].head_local - b[co].head_local).length; L2 = (b[pe].head_local - b[ca].head_local).length
        k = H + (Q @ V((x * .80, -.60, -.08 + .02 * x)).normalized()) * L1; alvo = Q @ V((-x * .10, -.36 - .06 * (x < 0), ALTO + .06 + .05 * (x < 0))); d = (alvo - k).normalized()
        frente = V((0, -1, 0)); por(co, H, base(k - H, Q @ V((0, 0, 1))) @ base(b[ca].head_local - b[co].head_local, frente).inverted())
        por(ca, k, base(d, Q @ V((x * .3, -.6, .5))) @ base(b[pe].head_local - b[ca].head_local, frente).inverted())
        por(pe, k + d * L2, base(Q @ V((-x * .85, -.10, -.35)), Q @ V((0, -.8, .4))) @ base(V((0, -1, -.2)), V((0, 0, 1))).inverted()); joelho[s] = k
    for s, x in (("l", 1), ("r", -1)):                      # mãos pousadas nos joelhos
        O = pb["upperarm_" + s].head; m = joelho[s] + Q @ V((-x * .07, .10, .13)); MAOS.braco(s, Q, Q.inverted() @ (m - O), V((x * .9, .35, -.5)), V((x * .35, -.85, -.40)), V((0, -.35, -1))); MAOS.dedos(s, (24, 30, 20), (6, 14, 14))
    por("neck_01", pb["neck_01"].head.copy(), Q @ Matrix.Rotation(math.radians(-7), 3, "X")); at()
    m = matriz_costas(); c = m @ V((0, .235, 1.18)); d = (m.to_3x3() @ V((.62, .10, .80))).normalized(); MAOS.haste.matrix_world = Matrix.Translation(c + d * -.05) @ d.to_track_quat("Z", "Y").to_matrix().to_4x4(); at()      # cajado atravessado nas costas
    return Q

def colo(Q, mat, nuvem):
    """pano da túnica caído sobre as pernas cruzadas: superfície por cima das pernas, alisada, com pregas"""
    bv = bvh_mundo([body, nuvem]); NR, NA = 26, 96; z = np.zeros((NR, NA)); xy = np.zeros((NR, NA, 2)); chao = ALTO + .015
    for i in range(NR):
        for j in range(NA):
            a = TAU * j / NA; r = (i / (NR - 1)) ** .85; f = max(0., -math.sin(a)); rx, ry = .60, .30 + .13 * f; p = V((rx * r * math.cos(a), .02 + ry * r * math.sin(a) - .12 * f * r, 0)); xy[i, j] = p.x, p.y; q = Q @ p; h = bv.ray_cast(V((q.x, q.y, ALTO + .26)), V((0, 0, -1)))[0]; z[i, j] = max(chao, h.z) if h else chao
    z0 = z.copy()
    for _ in range(9): z[1:-1] = np.maximum(z0[1:-1] * .985, (z[:-2] + z[2:] + np.roll(z, 1, 1)[1:-1] + np.roll(z, -1, 1)[1:-1]) / 4); z[0] = z[1].mean()
    vs = [];
    for i in range(NR):
        for j in range(NA): r = i / (NR - 1); a = TAU * j / NA; prega = .012 * math.sin(a * 13 + 2.2 * math.sin(a * 3)) * r + .008 * math.sin(a * 29) * r * r; vs.append(tuple(Q @ V((xy[i, j, 0] * (1 + prega), xy[i, j, 1] * (1 + prega), z[i, j] + .060 + prega - .05 * max(0, r - .85) / .15))))
    fs = [(i * NA + j, i * NA + (j + 1) % NA, (i + 1) * NA + (j + 1) % NA, (i + 1) * NA + j) for i in range(NR - 1) for j in range(NA)]
    me = bpy.data.meshes.new("colo"); me.from_pydata(vs, [], fs); me.polygons.foreach_set("use_smooth", [True] * len(fs)); me.materials.append(mat); o = bpy.data.objects.new("colo", me); sc.collection.objects.link(o); so = o.modifiers.new("e", "SOLIDIFY"); so.thickness = .016; return o

def fazer_sentado():
    camera(3., 1., (.5, .76)); tom(True); saia = next(o for o in TUN if o.name.endswith("_saia")); tira = [saia] + BOTA + [o for o in TUN if "barra" in o.name]
    print([o.name for o in TUN])
    for o in tira: o.hide_render = True
    cinto = [o for o in TUN if "cinto" in o.name]
    calca = roupas.casca(body, "calca", {"thigh_l", "thigh_r", "calf_l", "calf_r", "pelvis"}, .45, .022, roupas.tecido("calca", (.03, .10, .11)))
    nv = None
    with bpy.data.libraries.load(os.path.join(SAIDA, "nuvem.blend")) as (de, para): para.objects = ["nuvem"]
    nv = para.objects[0]; sc.collection.objects.link(nv); nv.is_holdout = True
    for i in range(16):
        if SO and i not in SO: continue
        t = -i * TAU / 16; Q = sentar(t); nv.rotation_euler = (0, 0, t); pano = colo(Q, saia.data.materials[0], nv); foto("sentado_%02d" % i); bpy.data.objects.remove(pano)

# ------------------------------------------------------------ asas nas animações do jogo
JOGO = [("idle", 8), ("walk", 8), ("run", 8), ("cast", 6), ("cast_walk", 8), ("cast_run", 8), ("abrir", 8), ("sit", 8)]
def fazer_asasjogo():
    """as mesmas asas em cada animação do personagem, 8 direções; só o corpo e o tronco da túnica recortam (chapéu, saia e cajado
    mudam com o equipamento). abrir = nascendo, parado · sit = sentado na nuvem do Voar (precisa da variável NUVEM). linhas: índices de JOGO"""
    global S0
    import sentado
    camera(5.0, 5 / 6, (.5, .80)); tom(False); fora = [o for o in CORPO if o in CHA + CAJ + BOTA or o.name.endswith("_saia") or o.name.startswith("barra")]
    for o in CORPO: o.is_holdout = True; o.hide_render = o in fora
    osso = arm.data.bones["spine_03"]; z = (arm.matrix_world @ osso.head_local).z + .10
    bv = BVHTree.FromPolygons([body.matrix_world @ v.co for v in body.data.vertices], [list(p.vertices) for p in body.data.polygons]); h = bv.ray_cast(V((.07, 1.5, z)), V((0, -1, 0)))[0]; S0 = V((0, h.y + .012, z))
    mat = mat_pena(); PRONTAS = {}; LOOP = {"idle": "Idle_Loop", "walk": "Walk_Loop", "run": "Jog_Fwd_Loop"}; sen = None
    for li, (jogo, n) in enumerate(JOGO):
        if SO and li not in SO: continue
        if jogo == "sit": sen = sentado.Sentado(R, MAOS, [], "base")
        for d in range(8):
            for k in range(n):
                gira(oito(d)); ab, fase = 1., TAU * k / n
                if sen: sen.aplicar(d * 2, 0)
                elif jogo == "abrir": pose("idle", 0, 8); ab = [.0, .10, .28, .52, .76, .94, 1.04, 1.][k]; fase = 1.2 - 1.2 * k / 7
                elif jogo in LOOP: f = R.animacao(LOOP[jogo]); R.quadro(1 + round(k * (f - 1) / n)); MAOS.aplicar(jogo, k, n)
                elif jogo == "cast": pose("cast", k, n)
                else:                                       # pernas andando ou correndo, tronco lançando (como em camadas.py)
                    f = R.animacao("Spell_Simple_Shoot"); R.quadro(1 + round(k * (f - 1) / (n - 1))); alto = {b: arm.pose.bones[b].matrix_basis.copy() for b in CIMAB}
                    f = R.animacao(LOOP[jogo[5:]]); R.quadro(1 + round(k * (f - 1) / n))
                    for b, m in alto.items(): arm.pose.bones[b].matrix_basis = m
                    bpy.context.view_layer.update(); MAOS.aplicar(jogo, k, n)
                bpy.context.view_layer.update(); m = matriz_costas(); ch = (ab, round(fase, 4)); os_ = PRONTAS.get(ch) or [asa(lado, ab, ch[1], mat) for lado in (-1, 1)]; PRONTAS[ch] = os_
                for o in os_: o.matrix_world = m; o.hide_render = False
                foto("asasj_%s_%d_%02d" % (jogo, d, k))
                for o in os_: o.hide_render = True

{"asasjogo": fazer_asasjogo, "gente": fazer_gente, "caido": fazer_caido, "asas": fazer_asas, "sentado": fazer_sentado}[QUAL]()
