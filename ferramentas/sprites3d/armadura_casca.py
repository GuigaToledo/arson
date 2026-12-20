# Armadura de casca (magia Casca de Árvore), modelada por cima do corpo do jogo: máscara, peitoral de
# lascas, ombreiras em camadas, cintos de couro, braçadeiras, tabardo, grevas e hera.
# Segue a animação: cada malha copia os pesos dos ossos do ponto mais próximo do corpo.
# Prévia: blender -b --factory-startup --python armadura_casca.py -- <pasta_saida>
import bpy, bmesh, sys, os, math, random
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from mathutils.kdtree import KDTree

AQUI = os.path.dirname(os.path.abspath(__file__))
sys.path.append(AQUI)
OUT = sys.argv[sys.argv.index("--") + 1]
random.seed(7)

bpy.ops.wm.read_factory_settings(use_empty=True)
import rig, roupas

R = rig.carregar()
arm, body = R.arm, R.body
sc = bpy.context.scene
bpy.context.view_layer.update()

# ------------------------------------------------------------ materiais
def _mat(nome):
    m = bpy.data.materials.new(nome)
    m.use_nodes = True
    return m, m.node_tree.nodes, m.node_tree.links, m.node_tree.nodes["Principled BSDF"]


def casca_pau(nome, escuro, claro, escala=14.0):
    """Casca seca: fibras compridas, rachaduras fundas e variação de placa para placa."""
    m, n, l, p = _mat(nome)
    tc = n.new("ShaderNodeTexCoord")
    mp = n.new("ShaderNodeMapping"); mp.inputs["Scale"].default_value = (9.0, 9.0, 0.9)
    l.new(tc.outputs["Object"], mp.inputs["Vector"])
    fibra = n.new("ShaderNodeTexNoise"); fibra.inputs["Scale"].default_value = escala; fibra.inputs["Detail"].default_value = 11.0
    l.new(mp.outputs["Vector"], fibra.inputs["Vector"])
    vor = n.new("ShaderNodeTexVoronoi"); vor.feature = "DISTANCE_TO_EDGE"; vor.inputs["Scale"].default_value = 3.6
    l.new(mp.outputs["Vector"], vor.inputs["Vector"])
    racha = n.new("ShaderNodeMapRange"); racha.inputs["From Max"].default_value = 0.055
    l.new(vor.outputs["Distance"], racha.inputs["Value"])
    geo = n.new("ShaderNodeNewGeometry")
    ramp = n.new("ShaderNodeValToRGB")
    e = ramp.color_ramp.elements
    e[0].position = 0.4; e[0].color = (*escuro, 1)
    e[1].position = 0.66; e[1].color = (*claro, 1)
    soma = n.new("ShaderNodeMath"); soma.operation = "ADD"
    var = n.new("ShaderNodeMapRange"); var.inputs["To Min"].default_value = -0.16; var.inputs["To Max"].default_value = 0.16
    l.new(geo.outputs["Random Per Island"], var.inputs["Value"])
    l.new(fibra.outputs["Fac"], soma.inputs[0]); l.new(var.outputs["Result"], soma.inputs[1])
    l.new(soma.outputs["Value"], ramp.inputs["Fac"])
    mix = n.new("ShaderNodeMix"); mix.data_type = "RGBA"
    mix.inputs[6].default_value = (escuro[0] * 0.25, escuro[1] * 0.25, escuro[2] * 0.25, 1)
    l.new(racha.outputs["Result"], mix.inputs[0]); l.new(ramp.outputs["Color"], mix.inputs[7])
    l.new(mix.outputs[2], p.inputs["Base Color"])
    alt = n.new("ShaderNodeMath"); alt.operation = "MULTIPLY"
    l.new(fibra.outputs["Fac"], alt.inputs[0]); l.new(racha.outputs["Result"], alt.inputs[1])
    bump = n.new("ShaderNodeBump"); bump.inputs["Strength"].default_value = 0.9; bump.inputs["Distance"].default_value = 0.03
    l.new(alt.outputs["Value"], bump.inputs["Height"])
    l.new(bump.outputs["Normal"], p.inputs["Normal"])
    p.inputs["Roughness"].default_value = 0.82
    return m


def liso(nome, cor, rough=0.9):
    m, n, l, p = _mat(nome)
    p.inputs["Base Color"].default_value = (*cor, 1)
    p.inputs["Roughness"].default_value = rough
    return m


m_casca = casca_pau("casca", (0.045, 0.024, 0.012), (0.34, 0.21, 0.11))
m_casca2 = casca_pau("casca2", (0.03, 0.018, 0.01), (0.22, 0.15, 0.085))
m_tabua = casca_pau("tabua", (0.09, 0.035, 0.012), (0.42, 0.2, 0.07), 20.0)
m_pano = roupas.tecido("pano_musgo", (0.035, 0.045, 0.022), 220.0)
m_couro = roupas.couro("couro_cinta", (0.09, 0.04, 0.018))
m_folha = [liso("folha%d" % i, c, 0.55) for i, c in enumerate([(0.045, 0.11, 0.022), (0.085, 0.17, 0.035), (0.16, 0.22, 0.07), (0.03, 0.075, 0.02)])]
m_talo = liso("talo", (0.07, 0.055, 0.02))
m_preto = liso("vao", (0.0, 0.0, 0.0), 1.0)
m_ferro = roupas.metal("fivela", (0.16, 0.12, 0.08))
m_espinho = liso("espinho", (0.5, 0.42, 0.28), 0.5)

# ------------------------------------------------------------ apoio
corpo_me = body.data
mw = body.matrix_world
verts = [mw @ v.co for v in corpo_me.vertices]
kd = KDTree(len(verts))
for i, co in enumerate(verts):
    kd.insert(co, i)
kd.balance()
bvh = BVHTree.FromPolygons(verts, [list(p.vertices) for p in corpo_me.polygons])
nomes_grupo = [g.name for g in body.vertex_groups]
ALTO = max(v.z for v in verts)


def pele(o, so_osso=None):
    """Dá à malha os pesos do corpo (ponto mais próximo) e a armadura: passa a seguir a animação."""
    grupos = {}
    for v in o.data.vertices:
        if so_osso:
            pesos = [(so_osso, 1.0)]
        else:
            _, i, _ = kd.find(o.matrix_world @ v.co)
            pesos = [(nomes_grupo[g.group], g.weight) for g in corpo_me.vertices[i].groups]
        for nome, w in pesos:
            if nome not in grupos:
                grupos[nome] = o.vertex_groups.get(nome) or o.vertex_groups.new(name=nome)
            grupos[nome].add([v.index], w, "REPLACE")
    md = o.modifiers.new("arm", "ARMATURE")
    md.object = arm
    return o


def malha(nome, bm, mat, so_osso=None, suave=False, bisel=0.0):
    me = bpy.data.meshes.new(nome)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new(nome, me)
    sc.collection.objects.link(o)
    me.materials.append(mat)
    for p in me.polygons:
        p.use_smooth = suave
    pele(o, so_osso)
    if bisel > 0.0:
        b = o.modifiers.new("bisel", "BEVEL")
        b.width = bisel
        b.segments = 1
    return o


def toca(origem, direcao):
    loc, nor, _, _ = bvh.ray_cast(Vector(origem), Vector(direcao).normalized())
    return (loc, nor) if loc is not None else (None, None)


def lasca(bm, p, n, eixo, comp, larg, esp=0.012, folga=0.014, curva=0.018, ponta=1.0):
    """Placa de casca pontuda deitada na superfície, a ponta levantando um pouco."""
    n = n.normalized()
    t = (eixo - n * eixo.dot(n)).normalized()
    s = n.cross(t).normalized()
    j = lambda: (random.random() - 0.5) * larg * 0.3
    perfil = [(0.0, -0.36), (0.0, 0.36), (0.3, 0.52), (0.68, 0.36), (1.0, 0.02 * ponta), (0.72, -0.34), (0.32, -0.5)]
    if ponta < 0.5:
        perfil = [(0.0, -0.45), (0.0, 0.45), (0.35, 0.52), (0.95, 0.46), (1.0, 0.0), (0.92, -0.48), (0.3, -0.5)]
    cima, baixo = [], []
    for u, v in perfil:
        pos = p + t * (u * comp + j() * 0.5) + s * (v * larg + j()) + n * (folga + curva * u * u + 0.004 * abs(v))
        baixo.append(bm.verts.new(pos))
        cima.append(bm.verts.new(pos + n * esp * (1.0 - 0.45 * u)))
    meio = bm.verts.new(p + t * comp * 0.5 + n * (folga + curva * 0.25 + esp * 1.7))     # vinco no meio
    k = len(perfil)
    for i in range(k):
        bm.faces.new((cima[i], cima[(i + 1) % k], meio))
        bm.faces.new((baixo[i], baixo[(i + 1) % k], cima[(i + 1) % k], cima[i]))
    bm.faces.new(list(reversed(baixo)))


def faixa(nome, pontos, largura, mat, folga=0.02, esp=0.007):
    """Cinta de couro colada ao corpo, passando pelos pontos dados (frente ou costas)."""
    bm = bmesh.new()
    linhas = []
    passos = []
    for i in range(len(pontos) - 1):
        for k in range(8):
            passos.append(pontos[i][0].lerp(pontos[i + 1][0], k / 8.0))
    passos.append(pontos[-1][0])
    face = pontos[0][1]
    feitos = []
    for q in passos:
        loc, nor = toca((q.x, face * 1.5, q.z), (0, -face, 0))
        if loc is None:
            continue
        feitos.append(loc + Vector((0, face, 0)) * folga)
    for i, a in enumerate(feitos):
        t = (feitos[min(i + 1, len(feitos) - 1)] - feitos[max(i - 1, 0)]).normalized()
        s = Vector((0, face, 0)).cross(t).normalized()
        linhas.append([bm.verts.new(a + s * largura * 0.5), bm.verts.new(a - s * largura * 0.5),
                       bm.verts.new(a - s * largura * 0.5 + Vector((0, face, 0)) * esp), bm.verts.new(a + s * largura * 0.5 + Vector((0, face, 0)) * esp)])
    for i in range(len(linhas) - 1):
        for k in range(4):
            bm.faces.new((linhas[i][k], linhas[i + 1][k], linhas[i + 1][(k + 1) % 4], linhas[i][(k + 1) % 4]))
    return malha(nome, bm, mat)


# ------------------------------------------------------------ roupa de baixo cor de musgo (como na foto)
roupas.casca(body, "manga", {"spine_01", "spine_02", "spine_03", "clavicle_l", "clavicle_r", "upperarm_l", "upperarm_r", "lowerarm_l", "lowerarm_r", "pelvis", "neck_01"},
             0.4, 0.008, m_pano)
roupas.casca(body, "perneira", {"pelvis", "thigh_l", "thigh_r", "calf_l", "calf_r"}, 0.4, 0.01, m_pano)

# ------------------------------------------------------------ peitoral e costas: colete de casca com lascas em V
roupas.casca(body, "colete", {"spine_01", "spine_02", "spine_03", "clavicle_l", "clavicle_r"}, 0.55, 0.022, m_casca2)
for face in (-1, 1):
    bm = bmesh.new()
    z = 1.05
    linha = 0
    while z < 1.5:
        larg_t = 0.11 + 0.09 * min(1.0, max(0.0, (z - 1.05) / 0.36))
        x = -larg_t + (linha % 2) * 0.018
        while x <= larg_t:
            p, n = toca((x, face * 1.5, z), (0, -face, 0))
            if p is not None:
                lado = 1.0 if x > 0 else -1.0
                eixo = Vector((-lado * (0.85 if abs(x) > 0.025 else 0.0), 0, -1.0))   # convergem para o centro
                lasca(bm, p + Vector((0, 0, 0.045)), n, eixo, 0.095 + random.random() * 0.035, 0.028 + random.random() * 0.014,
                      0.009, 0.028 + linha * 0.0006, 0.012)
            x += 0.031
        z += 0.043
        linha += 1
    malha("peito%d" % face, bm, m_casca, bisel=0.002)

# gola
bm = bmesh.new()
for i in range(18):
    a = 2 * math.pi * i / 18
    o = Vector((math.sin(a) * 1.0, 0.02 + math.cos(a) * 1.0, 1.50))
    p, n = toca(o, (-math.sin(a), -math.cos(a), 0))
    if p is not None and p.z < 1.58:
        lasca(bm, p + Vector((0, 0, -0.035)), n, Vector((0, 0, 1)), 0.085 + random.random() * 0.03, 0.045, 0.01, 0.022, 0.02)
malha("gola", bm, m_casca2, bisel=0.002)

# ------------------------------------------------------------ máscara
mascara = roupas.casca(body, "mascara", {"Head"}, 0.45, 0.024, m_casca)
me = mascara.data
topo = max(v.co.z for v in me.vertices)
fundo_y = min(v.co.y for v in me.vertices)
queixo = topo - 0.27
for v in me.vertices:
    c = v.co
    frente = max(0.0, min(1.0, (-c.y - 0.0) / max(0.001, -fundo_y)))
    baixo = max(0.0, min(1.0, (topo - 0.15 - c.z) / 0.12))
    centro = max(0.0, 1.0 - abs(c.x) / 0.075)
    # queixo em bico, como o da foto
    c.z -= 0.085 * baixo * centro * frente
    c.y -= 0.035 * baixo * centro * frente
    # crista no meio do rosto
    c.y -= 0.016 * frente * max(0.0, 1.0 - abs(c.x) / 0.02)
ez = topo - 0.14
bpy.context.view_layer.update()
# veios da máscara: lascas finas descendo para o bico
bm = bmesh.new()
for x in [-0.078, -0.062, -0.048, -0.03, -0.012, 0.012, 0.03, 0.048, 0.062, 0.078]:
    for dz, comp in [(0.0, 0.12), (-0.085, 0.1)]:
        z = topo - 0.02 + dz - abs(x) * 0.3
        if dz < -0.05 and abs(x) < 0.02:
            z -= 0.03
        if abs(z - ez) < 0.05 and 0.006 < abs(x) < 0.072:
            continue
        p, n = toca((x, -1.5, z), (0, 1, 0))
        if p is not None:
            lasca(bm, p, n, Vector((-x * 1.5, -0.1, -1.0)), comp, 0.017, 0.006, 0.027, 0.006)
malha("veios", bm, m_casca2, so_osso="Head")
for lado in (-1, 1):
    bm = bmesh.new()
    pts, borda = [], []
    for i in range(16):
        a = 2 * math.pi * i / 16
        u, w = math.cos(a) * 0.034, math.sin(a) * 0.0185 * (1.0 if math.sin(a) > 0 else 0.8)
        ang = lado * 0.45
        x = lado * 0.037 + u * math.cos(ang) - w * math.sin(ang)
        z = ez + u * math.sin(ang) + w * math.cos(ang)
        p, n = toca((x, -1.5, z), (0, 1, 0))
        y = (p.y if p is not None else -0.11) - 0.047
        pts.append(bm.verts.new((x, y, z)))
        borda.append(Vector((x, y - 0.004, z)))
    bm.faces.new(pts)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    malha("olho%d" % lado, bm, m_preto, so_osso="Head")
    bm = bmesh.new()
    c = sum(borda, Vector()) / len(borda)
    anel = [(bm.verts.new(q), bm.verts.new(c + (q - c) * 1.32 + Vector((0, 0.004, 0)))) for q in borda]
    for i in range(16):
        bm.faces.new((anel[i][0], anel[i][1], anel[(i + 1) % 16][1], anel[(i + 1) % 16][0]))
    malha("palpebra%d" % lado, bm, m_casca2, so_osso="Head", bisel=0.002)

# ------------------------------------------------------------ ombreiras em três camadas de lascas
for lado, osso in ((1, "upperarm_l"), (-1, "upperarm_r")):
    centro = Vector((lado * 0.205, 0.03, 1.455))
    for camada in range(3):
        bm = bmesh.new()
        r = Vector((0.115 - camada * 0.004, 0.115, 0.1))
        c = centro + Vector((lado * 0.036 * camada, 0, -0.038 * camada))
        for i in range(13):
            a = -math.pi * 0.95 + math.pi * 1.9 * i / 12 + (random.random() - 0.5) * 0.12
            base_n = Vector((lado * 0.25, math.sin(a) * 0.75, math.cos(a) * 0.95)).normalized()
            p = c + Vector((base_n.x * r.x, base_n.y * r.y, base_n.z * r.z)) * 0.85
            lasca(bm, p, base_n, Vector((lado * 1.0, math.sin(a) * 0.2, -0.45)), 0.135 - camada * 0.012 + random.random() * 0.035,
                  0.06, 0.014, 0.006, 0.02)
        malha("ombro%d_%d" % (lado, camada), bm, m_casca if camada != 1 else m_casca2, so_osso="clavicle_l" if (lado > 0 and camada == 0) else ("clavicle_r" if camada == 0 else osso), bisel=0.002)
    # alguns espinhos saindo da ombreira
    for i in range(5):
        a = -0.9 + i * 0.45
        d = Vector((lado * (0.55 + 0.1 * i % 2), math.sin(a) * 0.6, 0.9)).normalized()
        ini = centro + Vector((d.x * 0.1, d.y * 0.11, d.z * 0.1))
        bm = bmesh.new()
        bmesh.ops.create_cone(bm, cap_ends=True, segments=6, radius1=0.014, radius2=0.0, depth=0.075 + random.random() * 0.03)
        q = Vector((0, 0, 1)).rotation_difference(d)
        for v in bm.verts:
            v.co = q @ v.co + ini + d * 0.04
        malha("espinho%d_%d" % (lado, i), bm, m_espinho, so_osso="clavicle_l" if lado > 0 else "clavicle_r")

# ------------------------------------------------------------ braçadeiras e mãos
for lado, osso, mao in ((1, "lowerarm_l", "hand_l"), (-1, "lowerarm_r", "hand_r")):
    bm = bmesh.new()
    cot = arm.matrix_world @ arm.data.bones[osso].head_local
    pun = arm.matrix_world @ arm.data.bones[mao].head_local
    eixo = (pun - cot).normalized()
    ref = Vector((0, -1, 0))
    u = (ref - eixo * ref.dot(eixo)).normalized()
    w = eixo.cross(u).normalized()
    for i in range(9):
        a = 2 * math.pi * i / 9
        d = u * math.cos(a) + w * math.sin(a)
        meio = cot.lerp(pun, 0.4)
        p, n = toca(meio + d * 0.3, -d)
        if p is None:
            continue
        fora = max(0.0, d.z)                      # o lado de fora leva a placa comprida
        lasca(bm, p - eixo * (0.085 + 0.09 * fora), n, eixo, 0.2 + 0.09 * fora, 0.055, 0.014, 0.014, 0.012, ponta=0.0 if fora < 0.5 else 1.0)
    malha("bracadeira%d" % lado, bm, m_casca, so_osso=osso, bisel=0.002)
    for k, f in enumerate((0.3, 0.78)):
        c = cot.lerp(pun, f)
        bm = bmesh.new()
        anel = []
        for i in range(20):
            a = 2 * math.pi * i / 20
            d = u * math.cos(a) + w * math.sin(a)
            p, n = toca(c + d * 0.3, -d)
            r = (p - c).length if p is not None else 0.045
            anel.append([bm.verts.new(c + d * (r + 0.038) + eixo * s) for s in (-0.018, 0.018)])
        for i in range(20):
            bm.faces.new((anel[i][0], anel[(i + 1) % 20][0], anel[(i + 1) % 20][1], anel[i][1]))
        malha("correia%d_%d" % (lado, k), bm, m_couro, so_osso=osso)
    roupas.casca(body, "luva%d" % lado, {mao} | {n for n in nomes_grupo if n.startswith(("index", "middle", "ring", "pinky", "thumb")) and n.endswith("_l" if lado > 0 else "_r")},
                 0.4, 0.008, m_casca2)

# ------------------------------------------------------------ cintos e bandoleira
P = lambda x, z, face=-1: (Vector((x, 0, z)), face)
faixa("bandoleira", [P(0.17, 1.47), P(0.07, 1.37), P(-0.04, 1.23), P(-0.13, 1.1)], 0.05, m_couro, 0.062)
faixa("bandoleira_c", [P(0.17, 1.47, 1), P(0.02, 1.3, 1), P(-0.14, 1.08, 1)], 0.05, m_couro, 0.062)
for k, (z, larg, folga) in enumerate([(1.075, 0.05, 0.062), (1.005, 0.035, 0.07)]):
    bm = bmesh.new()
    anel = []
    for i in range(40):
        a = 2 * math.pi * i / 40
        d = Vector((math.sin(a), math.cos(a), 0))
        p, n = toca(Vector((0, 0.02, z)) + d * 0.6, -d)
        r = (p - Vector((0, 0.02, z))).length if p is not None else 0.15
        r = min(r, 0.19)
        anel.append([bm.verts.new(Vector((0, 0.02, z)) + d * (r + folga) + Vector((0, 0, s))) for s in (-larg / 2, larg / 2)])
    for i in range(40):
        bm.faces.new((anel[i][0], anel[(i + 1) % 40][0], anel[(i + 1) % 40][1], anel[i][1]))
    malha("cinto%d" % k, bm, m_couro, so_osso="pelvis")
p, n = toca((0.0, -1.5, 1.075), (0, 1, 0))
bm = bmesh.new()
bmesh.ops.create_cube(bm, size=1.0)
for v in bm.verts:
    v.co = Vector((v.co.x * 0.06, v.co.y * 0.018, v.co.z * 0.055)) + p + Vector((0, -0.076, 0))
malha("fivela", bm, m_ferro, so_osso="pelvis", bisel=0.006)

# ------------------------------------------------------------ tabardo de tábua e saiote
p, n = toca((0.0, -1.5, 1.0), (0, 1, 0))
yf = p.y - 0.075
bm = bmesh.new()
perfil = [(-0.085, 1.0), (0.085, 1.0), (0.092, 0.82), (0.07, 0.66), (0.052, 0.69), (0.03, 0.6), (0.012, 0.64), (-0.02, 0.58), (-0.04, 0.66), (-0.072, 0.64), (-0.09, 0.8)]
frente = [bm.verts.new((x, yf - (1.0 - z) * 0.05, z)) for x, z in perfil]
tras = [bm.verts.new((x, yf - (1.0 - z) * 0.05 + 0.022, z)) for x, z in perfil]
bm.faces.new(frente)
bm.faces.new(list(reversed(tras)))
for i in range(len(perfil)):
    bm.faces.new((frente[i], tras[i], tras[(i + 1) % len(perfil)], frente[(i + 1) % len(perfil)]))
bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
malha("tabardo", bm, m_tabua, so_osso="pelvis", bisel=0.004)
for lado, osso in ((1, "thigh_l"), (-1, "thigh_r")):
    bm = bmesh.new()
    for i, a in enumerate([0.75, 1.3, 1.9, 2.5]):
        d = Vector((lado * math.sin(a), -math.cos(a), 0))
        p, n = toca(Vector((lado * 0.09, 0.03, 0.96)) + d * 0.6, -d)
        if p is None:
            continue
        lasca(bm, p + Vector((0, 0, 0.05)), d, Vector((lado * 0.08, 0, -1)), 0.27 + random.random() * 0.07, 0.085, 0.014, 0.05 - i * 0.004, 0.03)
    malha("saiote%d" % lado, bm, m_casca, so_osso=osso, bisel=0.002)

# ------------------------------------------------------------ grevas, joelheiras e botas
for lado, coxa, canela, pe in ((1, "thigh_l", "calf_l", "foot_l"), (-1, "thigh_r", "calf_r", "foot_r")):
    joelho = arm.matrix_world @ arm.data.bones[canela].head_local
    torn = arm.matrix_world @ arm.data.bones[pe].head_local
    bm = bmesh.new()
    for a in [-1.1, -0.45, 0.2, 0.85, 1.6, 2.6, -2.2]:
        d = Vector((lado * math.sin(a), -math.cos(a), 0))
        c = joelho.lerp(torn, 0.45)
        p, n = toca(c + d * 0.4, -d)
        if p is None:
            continue
        lasca(bm, Vector((p.x, p.y, torn.z + 0.04)), d, Vector((0, 0, 1)), (joelho.z - torn.z) * (0.95 if abs(a) < 1.0 else 0.75), 0.06, 0.013, 0.016, 0.014)
    malha("greva%d" % lado, bm, m_casca, so_osso=canela, bisel=0.002)
    # coxotes: placas na frente e no lado de fora das coxas
    quadril = arm.matrix_world @ arm.data.bones[coxa].head_local
    bm = bmesh.new()
    for a in [-0.55, 0.15, 0.85, 1.6, 2.5]:
        d = Vector((lado * math.sin(a), -math.cos(a), 0))
        p, n = toca(joelho.lerp(quadril, 0.45) + d * 0.5, -d)
        if p is None:
            continue
        lasca(bm, Vector((p.x, p.y, quadril.z - 0.05)), d, Vector((0, 0, -1)), (quadril.z - joelho.z) * (0.82 if abs(a) < 1.0 else 0.66), 0.07, 0.012, 0.018, 0.016)
    malha("coxote%d" % lado, bm, m_casca, so_osso=coxa, bisel=0.002)
    bm = bmesh.new()
    p, n = toca((joelho.x, -1.5, joelho.z), (0, 1, 0))
    if p is not None:
        lasca(bm, p + Vector((0, 0, -0.06)), Vector((0, -1, 0)), Vector((0, 0, 1)), 0.15, 0.09, 0.02, 0.025, 0.01)
    malha("joelheira%d" % lado, bm, m_casca2, so_osso=canela, bisel=0.003)
    roupas.casca(body, "bota%d" % lado, {pe, "ball_l" if lado > 0 else "ball_r"}, 0.4, 0.022, m_casca2)

# ------------------------------------------------------------ hera: ramos finos com folhas, como na foto
def folha_hera(bm, p, n, escala):
    n = n.normalized()
    t = Vector((random.random() - 0.5, random.random() - 0.5, -random.random())).normalized()
    t = (t - n * t.dot(n)).normalized()
    s = n.cross(t)
    forma = [(0, 0), (0.25, 0.55), (0.55, 0.32), (1.0, 0.0), (0.55, -0.32), (0.25, -0.55)]
    vs = [bm.verts.new(p + t * u * escala + s * v * escala * 0.85 + n * (0.004 + 0.012 * u)) for u, v in forma]
    meio = bm.verts.new(p + t * escala * 0.42 + n * 0.02)
    for i in range(len(vs)):
        bm.faces.new((vs[i], vs[(i + 1) % len(vs)], meio))


RAMOS = [
    [(-0.2, 1.52), (-0.13, 1.45), (-0.09, 1.37), (-0.1, 1.27), (-0.12, 1.17), (-0.14, 1.07), (-0.13, 0.98)],
    [(0.21, 1.5), (0.14, 1.47), (0.12, 1.39), (0.14, 1.28), (0.12, 1.18), (0.13, 1.08), (0.1, 0.99), (0.11, 0.9)],
    [(-0.13, 1.46), (-0.02, 1.42), (0.09, 1.45), (0.19, 1.49)],
    [(0.04, 1.09), (-0.03, 1.04), (-0.11, 1.05), (-0.15, 1.0)],
]
folhas = [bmesh.new() for _ in m_folha]
talo = bmesh.new()
for ramo in RAMOS:
    pts = []
    for i in range(len(ramo) - 1):
        for k in range(7):
            f = k / 7.0
            x = ramo[i][0] + (ramo[i + 1][0] - ramo[i][0]) * f
            z = ramo[i][1] + (ramo[i + 1][1] - ramo[i][1]) * f
            p, n = toca((x, -1.5, z), (0, 1, 0))
            if p is not None:
                pts.append(p + Vector((math.sin(k * 2.1) * 0.008, -0.068, 0)))
    for i in range(len(pts) - 1):
        a, b = pts[i], pts[i + 1]
        d = (b - a)
        if d.length < 0.002 or d.length > 0.12:
            continue
        s = d.normalized().cross(Vector((0, -1, 0))).normalized() * 0.0035
        vs = [talo.verts.new(q) for q in (a + s, a - s, b - s, b + s)]
        talo.faces.new(vs)
    for p in pts:
        for _ in range(2):
            q = p + Vector(((random.random() - 0.5) * 0.06, -random.random() * 0.012, (random.random() - 0.5) * 0.05))
            folha_hera(folhas[random.randrange(len(m_folha))], q, Vector(((random.random() - 0.5) * 0.7, -1.0, random.random() * 0.6)), 0.024 + random.random() * 0.022)
# tufos por cima das ombreiras e no alto da máscara
for lado in (1, -1):
    for _ in range(55):
        a = random.uniform(-1.2, 1.2)
        d = Vector((lado * random.uniform(-0.1, 0.9), math.sin(a) * 0.6 - 0.25, math.cos(a))).normalized()
        p = Vector((lado * 0.19, 0.03, 1.465)) + Vector((d.x * 0.135, d.y * 0.13, d.z * 0.11))
        folha_hera(folhas[random.randrange(len(m_folha))], p, d, 0.028 + random.random() * 0.022)
for _ in range(14):
    d = Vector((random.uniform(-0.8, 0.2), random.uniform(-0.5, 0.3), 1.0)).normalized()
    p = Vector((-0.025, 0.02, topo - 0.075)) + d * 0.09
    folha_hera(folhas[random.randrange(len(m_folha))], p, d, 0.022 + random.random() * 0.018)
malha("talo", talo, m_talo)
for i, bm in enumerate(folhas):
    malha("folhas%d" % i, bm, m_folha[i])

# ------------------------------------------------------------ cena e prévia (mesma câmera e luz do jogo)
sc.render.engine = "CYCLES"
sc.cycles.samples = 40
sc.cycles.use_denoising = True
prefs = bpy.context.preferences.addons["cycles"].preferences
try:
    prefs.compute_device_type = "OPTIX"
    prefs.get_devices()
    for dv in prefs.devices:
        dv.use = dv.type == "OPTIX"
    sc.cycles.device = "GPU"
except Exception as ex:
    print("SEM GPU", ex)
sc.render.film_transparent = True
sc.render.threads_mode = "FIXED"
sc.render.threads = 12
sc.render.image_settings.file_format = "PNG"
sc.render.image_settings.color_mode = "RGBA"
sc.view_settings.view_transform = "Filmic" if "Filmic" in [i.name for i in bpy.types.ColorManagedViewSettings.bl_rna.properties["view_transform"].enum_items] else "AgX"
cd = bpy.data.cameras.new("cam")
cd.type = "ORTHO"
cam = bpy.data.objects.new("cam", cd)
sc.collection.objects.link(cam)
sc.camera = cam


def mira(elev, alvo_z, escala, res):
    el = math.radians(elev)
    cam.location = (0, -10 * math.cos(el), 10 * math.sin(el) + alvo_z)
    cam.rotation_euler = (math.radians(90) - el, 0, 0)
    cd.ortho_scale = escala
    sc.render.resolution_x, sc.render.resolution_y = res


def lamp(nome, energia, cor, rot, tam):
    ld = bpy.data.lights.new(nome, "SUN")
    ld.energy, ld.color, ld.angle = energia, cor, math.radians(tam)
    lo = bpy.data.objects.new(nome, ld)
    lo.rotation_euler = [math.radians(a) for a in rot]
    sc.collection.objects.link(lo)


lamp("principal", 4.5, (1.0, 0.86, 0.68), (50, 0, -55), 6)
lamp("contraluz", 3.0, (0.55, 0.65, 1.0), (60, 0, 150), 4)
lamp("preench", 0.9, (0.75, 0.68, 0.62), (70, 0, 40), 30)
world = bpy.data.worlds.new("w")
world.use_nodes = True
world.node_tree.nodes["Background"].inputs[1].default_value = 0.18
sc.world = world

os.makedirs(OUT, exist_ok=True)


def pose(anim, k, n, graus):
    fim = R.animacao(anim)
    R.pivot.rotation_euler = (0, 0, math.radians(graus))
    R.quadro(1 + round(k * (fim - 1) / max(1, n)))


def foto(nome):
    sc.render.filepath = os.path.join(OUT, nome + ".png")
    bpy.ops.render.render(write_still=True)


# retratos grandes (para comparar com a foto)
mira(6, 0.93, 2.05, (760, 1100))
pose("Idle_Loop", 0, 8, 0)
foto("retrato_frente")
pose("Idle_Loop", 0, 8, 35)
foto("retrato_lado")
# como aparece no jogo: câmera de 30 graus, 256 px
mira(30, 0.85, 2.6, (256, 256))
for i, g in enumerate([0, 45, 90, 135, 180, 225, 270, 315]):
    pose("Idle_Loop", 0, 8, g)
    foto("dir_%d" % i)
for k in range(6):
    pose("Walk_Loop", k, 6, 45)
    foto("walk_%d" % k)
print("PRONTO ARMADURA")
