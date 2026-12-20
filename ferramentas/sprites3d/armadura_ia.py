# Armadura de casca (magia Casca de Árvore), modelada por cima do corpo do jogo: máscara, peitoral de
# lascas, ombreiras em camadas, cintos de couro, braçadeiras, tabardo, grevas e hera.
# Segue a animação: cada malha copia os pesos dos ossos do ponto mais próximo do corpo.
# Versão com tronco, cabeça e braços gerados por IA 3D (Hunyuan, grátis) e pintados com a foto de referência.
# Uso: blender -b --factory-startup --python armadura_ia.py -- <pasta_saida> <malha.glb> <foto.png>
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


# ------------------------------------------------------------ tronco, cabeça e braços: malha da IA 3D
import numpy as np
from mathutils import Matrix

GLB, FOTO = sys.argv[sys.argv.index("--") + 2: sys.argv.index("--") + 4]
roupas.casca(body, "perneira", {"pelvis", "thigh_l", "thigh_r", "calf_l", "calf_r"}, 0.4, 0.01, m_pano)

antes = set(bpy.data.objects)
bpy.ops.import_scene.gltf(filepath=GLB)
ia = [o for o in bpy.data.objects if o not in antes and o.type == "MESH"][0]
bpy.context.view_layer.update()
ia.data.transform(ia.matrix_world)
ia.parent = None
ia.matrix_world = Matrix()

# tira a lâmina que veio grudada no corte de baixo e os caquinhos soltos
bm = bmesh.new()
bm.from_mesh(ia.data)
zmin = min(v.co.z for v in bm.verts)
bmesh.ops.delete(bm, geom=[f for f in bm.faces if max(e.calc_length() for e in f.edges) > 0.022], context="FACES")
bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces or abs(v.co.x) > 0.212 or v.co.z < zmin + 0.03], context="VERTS")
vistos, ilhas = set(), []
for v in bm.verts:
    if v in vistos:
        continue
    pilha, ilha = [v], []
    vistos.add(v)
    while pilha:
        a = pilha.pop()
        ilha.append(a)
        for e in a.link_edges:
            b = e.other_vert(a)
            if b not in vistos:
                vistos.add(b)
                pilha.append(b)
    ilhas.append(ilha)
maior = max(len(i) for i in ilhas)
bmesh.ops.delete(bm, geom=[v for i in ilhas if len(i) < maior * 0.004 for v in i], context="VERTS")
bm.to_mesh(ia.data)
bm.free()
dec = ia.modifiers.new("reduz", "DECIMATE")
dec.ratio = 0.45
bpy.context.view_layer.objects.active = ia
bpy.ops.object.modifier_apply(modifier="reduz")

co = np.array([v.co[:] for v in ia.data.vertices])
mn, mx = co.min(axis=0), co.max(axis=0)
# projeção da foto de frente (a mesma que a IA viu) e quanto cada ponto está virado para ela
uv = ia.data.uv_layers.new(name="foto") if "foto" not in ia.data.uv_layers else ia.data.uv_layers["foto"]
for poly in ia.data.polygons:
    for li in poly.loop_indices:
        v = ia.data.vertices[ia.data.loops[li].vertex_index].co
        px = 188 + (v.x - mn[0]) / (mx[0] - mn[0]) * (806 - 188)
        py = 1020 - (v.z - mn[2]) / (mx[2] - mn[2]) * (1020 - 138)
        uv.data[li].uv = (px / 1024.0, 1.0 - py / 1024.0)
fr = ia.data.attributes.new("frente", "FLOAT", "POINT")
normais = [v.normal.copy() for v in ia.data.vertices]
for i, n in enumerate(normais):
    fr.data[i].value = max(0.0, min(1.0, (-n.y - 0.05) / 0.45))

m, n, l, p = _mat("foto_casca")
tex = n.new("ShaderNodeTexImage"); tex.image = bpy.data.images.load(FOTO)
uvn = n.new("ShaderNodeUVMap"); uvn.uv_map = "foto"
l.new(uvn.outputs["UV"], tex.inputs["Vector"])
tc = n.new("ShaderNodeTexCoord")
mp = n.new("ShaderNodeMapping"); mp.inputs["Scale"].default_value = (16.0, 16.0, 2.2)
l.new(tc.outputs["Object"], mp.inputs["Vector"])
fib = n.new("ShaderNodeTexNoise"); fib.inputs["Scale"].default_value = 9.0; fib.inputs["Detail"].default_value = 12.0
l.new(mp.outputs["Vector"], fib.inputs["Vector"])
ramp = n.new("ShaderNodeValToRGB")
e = ramp.color_ramp.elements
e[0].position = 0.36; e[0].color = (0.028, 0.017, 0.009, 1)
e[1].position = 0.68; e[1].color = (0.23, 0.16, 0.095, 1)
l.new(fib.outputs["Fac"], ramp.inputs["Fac"])
# manchas de hera nas costas e nos ombros
mn2 = n.new("ShaderNodeTexNoise"); mn2.inputs["Scale"].default_value = 13.0; mn2.inputs["Detail"].default_value = 6.0
l.new(tc.outputs["Object"], mn2.inputs["Vector"])
mr = n.new("ShaderNodeMapRange"); mr.inputs["From Min"].default_value = 0.56; mr.inputs["From Max"].default_value = 0.62
l.new(mn2.outputs["Fac"], mr.inputs["Value"])
sep = n.new("ShaderNodeSeparateXYZ"); l.new(tc.outputs["Object"], sep.inputs["Vector"])
alto = n.new("ShaderNodeMapRange"); alto.inputs["From Min"].default_value = 1.32; alto.inputs["From Max"].default_value = 1.46
alto2 = n.new("ShaderNodeMapRange"); alto2.inputs["From Min"].default_value = 1.6; alto2.inputs["From Max"].default_value = 1.52
l.new(sep.outputs["Z"], alto.inputs["Value"]); l.new(sep.outputs["Z"], alto2.inputs["Value"])
q1 = n.new("ShaderNodeMath"); q1.operation = "MULTIPLY"; l.new(alto.outputs["Result"], q1.inputs[0]); l.new(alto2.outputs["Result"], q1.inputs[1])
q2 = n.new("ShaderNodeMath"); q2.operation = "MULTIPLY"; l.new(q1.outputs["Value"], q2.inputs[0]); l.new(mr.outputs["Result"], q2.inputs[1])
verde = n.new("ShaderNodeMix"); verde.data_type = "RGBA"
verde.inputs[7].default_value = (0.055, 0.11, 0.028, 1)
l.new(q2.outputs["Value"], verde.inputs[0]); l.new(ramp.outputs["Color"], verde.inputs[6])
atr = n.new("ShaderNodeAttribute"); atr.attribute_name = "frente"
mix = n.new("ShaderNodeMix"); mix.data_type = "RGBA"
hsv = n.new("ShaderNodeHueSaturation"); hsv.inputs["Saturation"].default_value = 1.18; hsv.inputs["Value"].default_value = 0.95
gama = n.new("ShaderNodeGamma"); gama.inputs["Gamma"].default_value = 1.22
l.new(tex.outputs["Color"], gama.inputs["Color"]); l.new(gama.outputs["Color"], hsv.inputs["Color"])
l.new(atr.outputs["Fac"], mix.inputs[0]); l.new(verde.outputs[2], mix.inputs[6]); l.new(hsv.outputs["Color"], mix.inputs[7])
l.new(mix.outputs[2], p.inputs["Base Color"])
bump = n.new("ShaderNodeBump"); bump.inputs["Strength"].default_value = 0.5; bump.inputs["Distance"].default_value = 0.012
brilho = n.new("ShaderNodeRGBToBW"); l.new(mix.outputs[2], brilho.inputs["Color"])
l.new(brilho.outputs["Val"], bump.inputs["Height"]); l.new(bump.outputs["Normal"], p.inputs["Normal"])
p.inputs["Roughness"].default_value = 0.85
ia.data.materials.clear()
ia.data.materials.append(m)
for poly in ia.data.polygons:
    poly.use_smooth = True

# encaixe no corpo: altura pelos olhos e pelas mãos
ESC = 1.66
ia.data.transform(Matrix.Scale(ESC, 4))
co = np.array([v.co[:] for v in ia.data.vertices])
topo_ia = co[:, 2].max()
ia.data.transform(Matrix.Translation((0, 0.035 - (co[:, 1].max() + co[:, 1].min()) / 2, (ALTO + 0.05) - topo_ia)))

# põe o corpo de braços baixados (como na foto), copia os pesos e desfaz a pose na malha
for lado, osso in ((1, "upperarm_l"), (-1, "upperarm_r")):
    pb = arm.pose.bones[osso]
    cab_ = pb.head.copy()
    giro = Matrix.Translation(cab_) @ Matrix.Rotation(math.radians(76 * lado), 4, "Y") @ Matrix.Translation(-cab_)
    pb.matrix = giro @ pb.matrix
    bpy.context.view_layer.update()
dg = bpy.context.evaluated_depsgraph_get()
posado = body.evaluated_get(dg).to_mesh()
kp = KDTree(len(posado.vertices))
for i, v in enumerate(posado.vertices):
    kp.insert(body.matrix_world @ v.co, i)
kp.balance()
aw = arm.matrix_world
skin = {b.name: aw @ arm.pose.bones[b.name].matrix @ b.matrix_local.inverted() @ aw.inverted() for b in arm.data.bones}
grupos = {}
for v in ia.data.vertices:
    _, i, _ = kp.find(v.co)
    pesos = [(nomes_grupo[g.group], g.weight) for g in corpo_me.vertices[i].groups if nomes_grupo[g.group] in skin]
    tot = sum(w for _, w in pesos) or 1.0
    A = Matrix(((0.0,) * 4,) * 4)
    for nome, w in pesos:
        M = skin[nome]
        for r in range(4):
            for c in range(4):
                A[r][c] += M[r][c] * w / tot
    if pesos:
        v.co = A.inverted_safe() @ v.co
    for nome, w in pesos:
        if nome not in grupos:
            grupos[nome] = ia.vertex_groups.new(name=nome)
        grupos[nome].add([v.index], w / tot, "REPLACE")
for pb in arm.pose.bones:
    pb.matrix_basis = Matrix()
bpy.context.view_layer.update()
md = ia.modifiers.new("arm", "ARMATURE")
md.object = arm
topo = ALTO + 0.05

# ------------------------------------------------------------ cintos e tabardo cobrindo a cintura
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
# ------------------------------------------------------------ pernas e pés: casca em relevo, a partir da imagem gerada
pern = bpy.data.images.load(os.path.join(os.path.dirname(GLB), "pernas.png"))
W_, H_ = pern.size
pix = np.array(pern.pixels[:], dtype=np.float32).reshape(H_, W_, 4)
cinza = pix[:, :, :3] @ np.array([0.3, 0.59, 0.11], dtype=np.float32)
claro = (pix[:, :, :3].min(axis=2) > 0.56) & ((pix[:, :, :3].max(axis=2) - pix[:, :, :3].min(axis=2)) < 0.11)
# espalha a casca para dentro do fundo branco
tex_ = pix[:, :, :3].copy()
ok = ~claro
for _ in range(60):
    soma = np.zeros_like(tex_); nn = np.zeros(ok.shape, np.float32)
    for dy, dx in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        v_ = np.roll(np.roll(ok, dy, 0), dx, 1)
        soma += np.roll(np.roll(tex_, dy, 0), dx, 1) * v_[..., None]; nn += v_
    novo_ = (~ok) & (nn > 0)
    tex_[novo_] = soma[novo_] / nn[novo_][:, None]
    ok |= novo_
tex_[~ok] = (0.16, 0.11, 0.07)
limpa = bpy.data.images.new("pernas_limpa", W_, H_, alpha=True)
q_ = np.ones((H_, W_, 4), np.float32); q_[:, :, :3] = tex_
limpa.pixels = q_.ravel()
limpa.pack()


def onde(c, frente):
    """enrola a faixa da perna da figura em volta da perna do personagem"""
    lado = 1.0 if c.x >= 0 else -1.0
    ang = math.atan2(c.x - lado * 0.1, -(c.y - 0.02))
    meio = 416 if lado < 0 else 602
    meia = 34.0 + 16.0 * max(0.0, min(1.0, (c.z - 0.45) / 0.3))
    px = meio + math.sin(ang * 1.0) * meia
    py = min(915.0, 935 - c.z * 735)
    return max(0.0, min(1023.0, px)), max(0.0, min(1023.0, py))


# luminância borrada, para o relevo não sair em degraus
suave_ = cinza.copy()
for _ in range(6):
    suave_ = (suave_ + np.roll(suave_, 1, 0) + np.roll(suave_, -1, 0) + np.roll(suave_, 1, 1) + np.roll(suave_, -1, 1)) / 5.0


mp_, n_, l_, p_ = _mat("casca_perna")
t_ = n_.new("ShaderNodeTexImage"); t_.image = limpa; t_.extension = "EXTEND"
u_ = n_.new("ShaderNodeUVMap"); u_.uv_map = "foto"
l_.new(u_.outputs["UV"], t_.inputs["Vector"])
g_ = n_.new("ShaderNodeGamma"); g_.inputs["Gamma"].default_value = 1.12
l_.new(t_.outputs["Color"], g_.inputs["Color"]); l_.new(g_.outputs["Color"], p_.inputs["Base Color"])
bw = n_.new("ShaderNodeRGBToBW"); l_.new(t_.outputs["Color"], bw.inputs["Color"])
bp = n_.new("ShaderNodeBump"); bp.inputs["Strength"].default_value = 0.85; bp.inputs["Distance"].default_value = 0.02
l_.new(bw.outputs["Val"], bp.inputs["Height"]); l_.new(bp.outputs["Normal"], p_.inputs["Normal"])
p_.inputs["Roughness"].default_value = 0.85


def em_relevo(o, engrossa, fundo, cortes=3):
    """afina a malha, empurra para fora (mais onde a casca é clara, menos nos sulcos) e projeta a textura"""
    bm = bmesh.new()
    bm.from_mesh(o.data)
    bmesh.ops.subdivide_edges(bm, edges=bm.edges, cuts=cortes, use_grid_fill=True, smooth=0.6)
    bm.normal_update()
    for v in bm.verts:
        px, py = onde(v.co, True)
        lum = float(suave_[int(1023 - py) * H_ // 1024, int(px) * W_ // 1024])
        veio = math.sin(v.co.x * 190 + math.sin(v.co.z * 23) * 2.5 + v.co.y * 150) * 0.5 + 0.5
        v.co += v.normal * (engrossa(v.co) + (lum - 0.3) * fundo + veio ** 3 * fundo * 0.55)
    uvl = bm.loops.layers.uv.get("foto") or bm.loops.layers.uv.new("foto")
    for f in bm.faces:
        for lp in f.loops:
            px, py = onde(lp.vert.co, lp.vert.co.y < 0)
            lp[uvl].uv = (px / 1024.0, 1.0 - py / 1024.0)
    bm.to_mesh(o.data)
    bm.free()
    o.data.materials.clear()
    o.data.materials.append(mp_)
    for q in o.data.polygons:
        q.use_smooth = True
    return o


for lado, coxa, canela, pe in ((1, "thigh_l", "calf_l", "foot_l"), (-1, "thigh_r", "calf_r", "foot_r")):
    joelho = arm.matrix_world @ arm.data.bones[canela].head_local
    torn = arm.matrix_world @ arm.data.bones[pe].head_local
    # coxa
    o = roupas.casca(body, "coxa_c%d" % lado, {coxa}, 0.45, 0.02, m_casca)
    em_relevo(o, lambda c: 0.006, 0.018)
    # canela: tronco que alarga no tornozelo, com a borda de cima levantada no joelho
    o = roupas.casca(body, "canela_c%d" % lado, {canela}, 0.45, 0.022, m_casca)
    em_relevo(o, lambda c, j=joelho.z, t=torn.z: 0.004 + 0.024 * max(0.0, 1 - (c.z - t) / 0.16) + 0.016 * max(0.0, 1 - abs(c.z - (j - 0.035)) / 0.04), 0.02)
    # pé de raiz
    o = roupas.casca(body, "pe_c%d" % lado, {pe, "ball_l" if lado > 0 else "ball_r"}, 0.4, 0.026, m_casca)
    em_relevo(o, lambda c: 0.004, 0.012, 2)
    # joelho: um nó de tronco cobrindo a junta
    o = roupas.casca(body, "joelho_c%d" % lado, {coxa, canela}, 0.45, 0.026, m_casca,
                     corta=lambda co, j=joelho.z: abs(co.z - j) > 0.07)
    em_relevo(o, lambda c, j=joelho.z: 0.022 * max(0.0, 1 - abs(c.z - j) / 0.07) * (1.0 if c.y < 0 else 0.3), 0.02, 2)
    # raízes enroladas na canela e garras nos dedos
    bm = bmesh.new()

    def raiz_tubo(pts, r0, r1):
        aneis = []
        for i, q in enumerate(pts):
            t = (pts[min(i + 1, len(pts) - 1)] - pts[max(i - 1, 0)]).normalized()
            a_ = t.orthogonal().normalized(); b_ = t.cross(a_)
            r = r0 + (r1 - r0) * i / (len(pts) - 1)
            aneis.append([bm.verts.new(q + (a_ * math.cos(k * math.pi / 3) + b_ * math.sin(k * math.pi / 3)) * r) for k in range(6)])
        for i in range(len(aneis) - 1):
            for k in range(6):
                bm.faces.new((aneis[i][k], aneis[i][(k + 1) % 6], aneis[i + 1][(k + 1) % 6], aneis[i + 1][k]))

    for r_i in range(3):
        pts = []
        for i in range(22):
            f = i / 21.0
            z = torn.z - 0.02 + (joelho.z - torn.z - 0.02) * f
            a = r_i * 2.1 + f * 3.6 * lado
            d = Vector((math.sin(a), -math.cos(a), 0))
            c = Vector((joelho.x + (torn.x - joelho.x) * (1 - f), joelho.y + (torn.y - joelho.y) * (1 - f), z))
            p, nr = toca(c + d * 0.085, -d)
            raio = (p - c).length if p is not None else 0.055
            pts.append(c + d * (min(raio, 0.07) + 0.034 + 0.012 * max(0.0, 1 - f * 5)))
        raiz_tubo(pts, 0.014 - r_i * 0.002, 0.005)
    ponta_y = -0.17
    for i, dx in enumerate([-0.05, 0.0, 0.05]):
        ini = Vector((torn.x + dx * 0.5, torn.y - 0.06, 0.055))
        fim = Vector((torn.x + dx * 1.7, torn.y + ponta_y - (0.02 if i == 1 else 0.0), 0.006))
        meio = ini.lerp(fim, 0.5) + Vector((0, 0, 0.022))
        raiz_tubo([ini.lerp(meio, k / 5.0).lerp(meio.lerp(fim, k / 5.0), k / 5.0) for k in range(6)], 0.022, 0.004)
    malha("raizes_perna%d" % lado, bm, m_casca2, so_osso=None, suave=True)

body.hide_render = True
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


# folhas do jogo: ANIMS=1 renderiza o corpo vestido em todas as animações e direções (como camadas.py)
if os.environ.get("ANIMS"):
    import maos, json
    from bpy_extras.object_utils import world_to_camera_view
    bpy.data.objects["preench"].data.energy = 0.6
    world.node_tree.nodes["Background"].inputs[1].default_value = 0.15
    sc.cycles.samples = 16
    sc.render.use_persistent_data = True
    mira(30, 0.85, 2.6, (256, 256))
    bpy.context.view_layer.update()
    pe = world_to_camera_view(sc, cam, Vector((0, 0, 0)))
    meta = {"tamanho": 256, "pe": [round(pe.x * 256, 1), round((1 - pe.y) * 256, 1)], "anims": {}}
    MAOS = maos.Maos(R, [], "base", False)
    CIMA = [b.name for b in arm.data.bones if b.name == "spine_01" or "spine_01" in [q.name for q in b.parent_recursive]]
    DIRS = ["E", "SE", "S", "SW", "W", "NW", "N", "NE"]
    SPEC = "idle=Idle_Loop:8,walk=Walk_Loop:8,run=Jog_Fwd_Loop:8,cast=Spell_Simple_Shoot:6,damage=Hit_Chest:3,death=Death01:8,cast_walk=Walk_Loop+Spell_Simple_Shoot:8,cast_run=Jog_Fwd_Loop+Spell_Simple_Shoot:8"
    for item in SPEC.split(","):
        jogo, resto = item.split("=")
        nome, nq = resto.split(":")
        nq = int(nq)
        partes = nome.split("+")
        fend2 = R.animacao(partes[1]) if len(partes) > 1 else 0
        fend = R.animacao(partes[0])
        meta["anims"][jogo] = nq
        for di, d in enumerate(DIRS):
            ang = di * math.pi / 4.0
            gx, gy = math.cos(ang), math.sin(ang) * 2.0
            R.pivot.rotation_euler = (0, 0, math.atan2(-gy, gx) + math.pi / 2.0)
            for k in range(nq):
                if len(partes) > 1:
                    R.animacao(partes[1])
                    R.quadro(1 + round(k * (fend2 - 1) / max(1, nq - 1)))
                    cima = {b: arm.pose.bones[b].matrix_basis.copy() for b in CIMA}
                    R.animacao(partes[0])
                    R.quadro(1 + round(k * (fend - 1) / max(1, nq)))
                    for b, m_ in cima.items():
                        arm.pose.bones[b].matrix_basis = m_
                    bpy.context.view_layer.update()
                else:
                    R.quadro(1 + round(k * (fend - 1) / max(1, (nq if jogo in ("idle", "walk", "run") else nq - 1))))
                MAOS.aplicar(jogo, k, nq)
                foto("%s_%s_%02d" % (jogo, d, k))
        print("ANIM", jogo, flush=True)
    json.dump(meta, open(os.path.join(OUT, "meta.json"), "w"))
    print("PRONTO FOLHAS")
    sys.exit(0)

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
