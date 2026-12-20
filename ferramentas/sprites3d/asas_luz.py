# Asas da Ascensão (magia de Luz): duas asas pintadas presas ao osso das costas (spine_03) do corpo do
# jogo, com a mesma câmera de camadas.py. O corpo vira recorte (esconde o que fica atrás dele), então
# a sobreposição sai certa nas 8 direções e em qualquer animação. Quadro de 384 px (mesma escala do
# corpo, 64 px de sobra de cada lado): pé em (192, 312.5).
# uso: blender -b --factory-startup --python asas_luz.py -- <folha_das_asas.png> <pasta_saida> [dirs]
import bpy, sys, os, math
from mathutils import Vector, Matrix
from mathutils.bvhtree import BVHTree

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
args = sys.argv[sys.argv.index("--") + 1:]
FOLHA, OUT = args[0], args[1]
SO = [int(x) for x in args[2].split(",")] if len(args) > 2 else range(8)
DIRS = ["E", "SE", "S", "SW", "W", "NW", "N", "NE"]
SIZE = 384

bpy.ops.wm.read_factory_settings(use_empty=True)
import rig
R = rig.carregar()
arm, body = R.arm, R.body
sc = bpy.context.scene
for o in bpy.data.objects:
    if o.type == "MESH":
        o.is_holdout = True
bpy.context.view_layer.update()

# ------------------------------------------------------------ onde as asas prendem
mw = body.matrix_world
bvh = BVHTree.FromPolygons([mw @ v.co for v in body.data.vertices], [list(p.vertices) for p in body.data.polygons])
z_omo = (arm.matrix_world @ arm.data.bones["spine_03"].head_local).z + 0.08       # omoplatas
loc = bvh.ray_cast(Vector((0.07, 1.5, z_omo)), Vector((0, -1, 0)))[0]
Y_COSTAS = (loc.y if loc else 0.14) + 0.02

# ------------------------------------------------------------ desenho: metade direita de cada pose
folha = bpy.data.images.load(FOLHA)
FW, FH = folha.size
CEL = FW // 4
X0 = 397                                   # primeiro pixel da asa direita dentro da célula (depois do vão)
ESC = 3.05                                 # metros por célula


def recorte(q):
    im = bpy.data.images.new("asa%d" % q, CEL - X0, CEL, alpha=True)
    px = list(folha.pixels)
    cx, cy = (q % 4) * CEL, (q // 4) * CEL          # y contado de cima
    saida = []
    for linha in range(CEL):                        # pixels do Blender: de baixo para cima
        y = FH - (cy + CEL) + linha
        ini = (y * FW + cx + X0) * 4
        saida.extend(px[ini:ini + (CEL - X0) * 4])
    im.pixels = saida
    im.pack()
    return im


def material(q):
    m = bpy.data.materials.new("asa%d" % q)
    m.use_nodes = True
    n, l = m.node_tree.nodes, m.node_tree.links
    n.clear()
    tx = n.new("ShaderNodeTexImage"); tx.image = recorte(q); tx.extension = "CLIP"
    em = n.new("ShaderNodeEmission")
    tr = n.new("ShaderNodeBsdfTransparent")
    mix = n.new("ShaderNodeMixShader")
    out = n.new("ShaderNodeOutputMaterial")
    l.new(tx.outputs["Color"], em.inputs["Color"])
    # trecho visto de quina viraria uma agulha atravessando o corpo: some suavemente
    geo = n.new("ShaderNodeNewGeometry")
    dot = n.new("ShaderNodeVectorMath"); dot.operation = "DOT_PRODUCT"
    l.new(geo.outputs["Incoming"], dot.inputs[0]); l.new(geo.outputs["True Normal"], dot.inputs[1])
    mod = n.new("ShaderNodeMath"); mod.operation = "ABSOLUTE"
    l.new(dot.outputs["Value"], mod.inputs[0])
    quina = n.new("ShaderNodeMapRange"); quina.interpolation_type = "SMOOTHSTEP"
    quina.inputs["From Min"].default_value = 0.05; quina.inputs["From Max"].default_value = 0.14
    l.new(mod.outputs[0], quina.inputs["Value"])
    alfa = n.new("ShaderNodeMath"); alfa.operation = "MULTIPLY"
    l.new(tx.outputs["Alpha"], alfa.inputs[0]); l.new(quina.outputs["Result"], alfa.inputs[1])
    l.new(alfa.outputs[0], mix.inputs[0])
    l.new(tr.outputs[0], mix.inputs[1]); l.new(em.outputs[0], mix.inputs[2])
    l.new(mix.outputs[0], out.inputs["Surface"])
    return m


def asa(nome, lado, mat, raiz_ang, ponta_ang, escala):
    """Folha presa pela raiz, curvada para trás: rígida (nunca bate nem muda de forma)."""
    N = 24
    umax = (CEL - X0) / CEL * ESC * escala
    xs, ys = [0.0], [0.0]
    for i in range(N):
        a = math.radians(raiz_ang + (ponta_ang - raiz_ang) * (i + 0.5) / N)
        xs.append(xs[-1] + math.cos(a) * umax / N)
        ys.append(ys[-1] + math.sin(a) * umax / N)
    linha_raiz = 415.0                     # altura da raiz do desenho, em pixels a partir do topo
    z0 = (linha_raiz - CEL) / CEL * ESC * escala
    z1 = linha_raiz / CEL * ESC * escala
    verts, uvs, faces = [], [], []
    for j in range(2):
        for i in range(N + 1):
            verts.append((lado * (0.025 + xs[i]), Y_COSTAS + ys[i], z_omo + (z0 if j == 0 else z1)))
            uvs.append((i / N, float(j)))
    for i in range(N):
        faces.append((i, i + 1, N + 2 + i, N + 1 + i))
    me = bpy.data.meshes.new(nome)
    me.from_pydata(verts, [], faces)
    camada = me.uv_layers.new()
    for poly in me.polygons:
        for li in poly.loop_indices:
            camada.data[li].uv = uvs[me.loops[li].vertex_index]
    me.materials.append(mat)
    o = bpy.data.objects.new(nome, me)
    sc.collection.objects.link(o)
    return o


mats = {q: material(q) for q in (0, 2, 4, 6)}
# estágios do abrir: (pose do desenho, ângulo na raiz, ângulo na ponta, tamanho); o último é o aberto
ESTAGIOS = [(0, 44, 56, 0.72), (2, 36, 50, 0.82), (4, 34, 48, 0.9), (6, 16, 34, 1.0)]
jogos = []
for i, (q, ra, pa, es) in enumerate(ESTAGIOS):
    jogos.append([asa("asa%d_%d" % (i, lado), lado, mats[q], ra, pa, es) for lado in (-1, 1)])

# ------------------------------------------------------------ cena: mesma câmera do jogo, quadro maior
sc.render.engine = "CYCLES"
sc.cycles.samples = 24
sc.cycles.use_denoising = False
sc.cycles.transparent_max_bounces = 16
try:
    prefs = bpy.context.preferences.addons["cycles"].preferences
    prefs.compute_device_type = "OPTIX"
    prefs.get_devices()
    for dv in prefs.devices:
        dv.use = dv.type == "OPTIX"
    sc.cycles.device = "GPU"
    sc.render.use_persistent_data = True
except Exception as ex:
    print("SEM GPU", ex)
sc.render.film_transparent = True
sc.render.threads_mode = "FIXED"
sc.render.threads = 12
sc.render.resolution_x = sc.render.resolution_y = SIZE
sc.render.image_settings.file_format = "PNG"
sc.render.image_settings.color_mode = "RGBA"
sc.view_settings.view_transform = "Standard"       # o desenho sai com as cores originais
cd = bpy.data.cameras.new("cam")
cd.type = "ORTHO"
cd.ortho_scale = 2.6 * SIZE / 256
cd.shift_y = 0.125                          # sobra em cima para as pontas: desce o quadro 48 px
cam = bpy.data.objects.new("cam", cd)
sc.collection.objects.link(cam)
el = math.radians(30)
cam.location = (0, -10 * math.cos(el), 10 * math.sin(el) + 0.85)
cam.rotation_euler = (math.radians(90) - el, 0, 0)
sc.camera = cam
os.makedirs(OUT, exist_ok=True)

osso = arm.data.bones["spine_03"]


VISTA = Vector((0.0, math.cos(math.radians(30)), -math.sin(math.radians(30))))
RAIZ = Vector((0.0, Y_COSTAS, z_omo))
FOLGA = {}                     # abertura extra de cada asa em cada direção: fixa, a asa não balança


def matriz_osso():
    pb = arm.pose.bones["spine_03"]
    return arm.matrix_world @ pb.matrix @ osso.matrix_local.inverted() @ arm.matrix_world.inverted()


def giro(graus):
    return Matrix.Translation(RAIZ) @ Matrix.Rotation(math.radians(graus), 4, "Z") @ Matrix.Translation(-RAIZ)


def abertura(lado, meio, sinal=0, minimo=0.44):
    """Menor giro na raiz para a asa não ficar de quina para a câmera nesta direção."""
    m = matriz_osso().to_3x3()
    melhor = (0.0, 0)
    # sinal: a asa recolhendo gira para o mesmo lado da aberta, senão ela some atrás do corpo
    for g in sorted((g for g in range(-45, 46, 3) if g * sinal >= 0), key=abs):
        rot = m @ Matrix.Rotation(math.radians(g), 3, "Z")
        visto = 1.0
        ang = math.radians(meio)
        corda = rot @ Vector((lado * math.cos(ang), math.sin(ang), 0))
        normal = (rot @ Vector((0, 0, 1))).cross(corda).normalized()
        visto = abs(normal.dot(VISTA))
        if visto >= minimo:
            return g
        if visto > melhor[0]:
            melhor = (visto, g)
    return melhor[1]


def presas(objs, d, estagio):
    """Move as asas junto com o osso das costas, rígidas."""
    m = matriz_osso()
    for o, lado in zip(objs, (-1, 1)):
        o.matrix_world = m @ giro(FOLGA[(d, lado, estagio)])


def foto(nome, estagio, d):
    for i, objs in enumerate(jogos):
        for o in objs:
            o.hide_render = i != estagio
    presas(jogos[estagio], d, estagio)
    bpy.context.view_layer.update()
    sc.render.filepath = os.path.join(OUT, nome + ".png")
    bpy.ops.render.render(write_still=True)


# mesmas animações (e a mesma mistura pernas + braços) de camadas.py
CIMA = [bn.name for bn in arm.data.bones if bn.name == "spine_01" or "spine_01" in [p.name for p in bn.parent_recursive]]
SPEC = [("idle", "Idle_Loop", 8), ("walk", "Walk_Loop", 8), ("run", "Jog_Fwd_Loop", 8), ("cast", "Spell_Simple_Shoot", 6),
        ("cast_walk", "Walk_Loop+Spell_Simple_Shoot", 8), ("cast_run", "Jog_Fwd_Loop+Spell_Simple_Shoot", 8)]
for jogo, anim, nq in SPEC:
    partes = anim.split("+")
    fend2 = R.animacao(partes[1]) if len(partes) > 1 else 0
    fend = R.animacao(partes[0])
    for di in SO:
        a = di * math.pi / 4.0
        R.pivot.rotation_euler = (0, 0, math.atan2(-math.sin(a) * 2.0, math.cos(a)) + math.pi / 2.0)
        if (di, 1, 3) not in FOLGA:
            R.quadro(1)
            for e in (3, 0, 1, 2):
                ra, pa = ESTAGIOS[e][1], ESTAGIOS[e][2]
                for lado in (-1, 1):
                    FOLGA[(di, lado, e)] = abertura(lado, (ra + pa) / 2, 0 if e == 3 else FOLGA[(di, lado, 3)])
        for k in range(nq):
            if len(partes) > 1:
                R.animacao(partes[1])
                R.quadro(1 + round(k * (fend2 - 1) / max(1, nq - 1)))
                cima = {b: arm.pose.bones[b].matrix_basis.copy() for b in CIMA}
                R.animacao(partes[0])
                R.quadro(1 + round(k * (fend - 1) / max(1, nq)))
                for b, m in cima.items():
                    arm.pose.bones[b].matrix_basis = m
                bpy.context.view_layer.update()
            else:
                R.quadro(1 + round(k * (fend - 1) / max(1, (nq if jogo in ("idle", "walk", "run") else nq - 1))))
            foto("%s_%s_%02d" % (jogo, DIRS[di], k), 3, di)
            if jogo == "idle" and k == 0:
                for e in range(4):
                    foto("abrir_%s_%02d" % (DIRS[di], e), e, di)
print("PRONTO ASAS", Y_COSTAS, z_omo)
