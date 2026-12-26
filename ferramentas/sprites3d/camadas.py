# Camadas de equipamento para os personagens 2.5D: cada ESTILO de item é renderizado em cinza
# neutro, vestido no corpo (que vira recorte: esconde o que fica atrás dele), em todas as
# animações e direções, com a mesma câmera de render.py. Uma passagem AOV ("acc") marca as
# partes de detalhe (metal, gema): o jogo pinta a parte principal com a cor do item e o detalhe
# com a cor de destaque. Com "base", renderiza o corpo com a roupa de baixo (sem itens).
# MASCARA=1 (com "base"): em vez do corpo, a máscara de cores dele, na mesma pose: vermelho = pele, verde = íris,
# azul = sobrancelha, preto = roupa de baixo. O jogo usa para trocar a cor da pele, dos olhos e da sobrancelha.
# ESQUELETO=1 (com "base"): o esqueleto do morto-vivo em vez do corpo.
# sit e ride precisam de NUVEM=nuvem.blend.
# uso: blender -b --python camadas.py -- <pasta_saida> <estilo|base> "idle=Idle_Loop:8,..." [amostras] [motor]
import bpy, sys, os, math, glob, json
from mathutils import Vector

sys.path.append(os.path.dirname(os.path.abspath(__file__)))
args = sys.argv[sys.argv.index("--") + 1:]
OUT, ESTILO, SPEC = args[0], args[1], args[2]
# "base+escudo" / "gloves+escudo": o mesmo desenho com a mão esquerda fechada na alça do escudo
ESTILO, ESCUDO = ESTILO.split("+")[0], ESTILO.endswith("+escudo")
AMOSTRAS = int(args[3]) if len(args) > 3 else 24
MOTOR = args[4] if len(args) > 4 else "CYCLES"
MASCARA = bool(os.environ.get("MASCARA"))
MODELO = args[5] if len(args) > 5 else ""  # .glb com o modelo próprio do item
DIRS = ["E", "SE", "S", "SW", "W", "NW", "N", "NE"]
SIZE = int(os.environ.get("TAM", "256"))      # TAM=512: o corpo com o dobro de pontos (o jogo desenha pela metade, "escala" no sprites.json)

bpy.ops.wm.read_factory_settings(use_empty=True)
import rig, itens3d, roupas, maos
R = rig.carregar()
arm, body = R.arm, R.body
sc = bpy.context.scene


def roupa_de_baixo():
    """Sunga boxer (o que aparece sem itens): malha escura, cós mais claro com fio."""
    m1 = roupas.tecido("sunga", (0.022, 0.024, 0.034), 260.0)
    m2 = roupas.tecido("cos", (0.16, 0.14, 0.13), 320.0)
    o = roupas.casca(body, "sunga", {"pelvis", "spine_01", "spine_02", "thigh_l", "thigh_r"}, 0.30, 0.006, m1, corta=lambda co: co.z < 0.66 or co.z > 1.16)
    import bmesh
    bm = bmesh.new()
    bm.from_mesh(o.data)
    def corte(z, dentro=False, fora=False):      # barra reta: corta a malha no plano em vez de tirar vértices
        bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], dist=1e-5, plane_co=(0, 0, z), plane_no=(0, 0, 1), clear_inner=dentro, clear_outer=fora)
    corte(0.795, dentro=True)
    corte(0.803)
    corte(1.012)
    corte(1.046, fora=True)
    for f in bm.faces:
        z = f.calc_center_median().z
        f.material_index = 1 if z > 1.012 or z < 0.803 else 0      # cós e bainha
    for v in bm.verts:
        if v.co.z > 1.012:
            v.co += v.normal * 0.003
    bm.to_mesh(o.data)
    bm.free()
    o.data.materials.append(m2)
    p = [o]
    return p


malhas_modelo = [o for o in bpy.data.objects if o.type == "MESH"]
base = roupa_de_baixo()
def mascara():
    """Troca os materiais do corpo por cores puras (sem luz)."""
    def puro(nome, cor=None):
        m = bpy.data.materials.new(nome)
        m.use_nodes = True
        nt = m.node_tree
        nt.nodes.clear()
        e = nt.nodes.new("ShaderNodeEmission")
        nt.links.new(e.outputs[0], nt.nodes.new("ShaderNodeOutputMaterial").inputs[0])
        if cor:
            e.inputs[0].default_value = (*cor, 1)
        else:
            a = nt.nodes.new("ShaderNodeAttribute")
            a.attribute_name = "iris"
            nt.links.new(a.outputs["Color"], e.inputs[0])
        return m
    cores = {"Eyebrows": puro("m_sobr", (0, 0, 1)), "Eyes": puro("m_iris"), "pele": puro("m_pele", (1, 0, 0)), "roupa": puro("m_roupa", (0, 0, 0))}
    for o in malhas_modelo + base:
        if o.name == "Eyes":     # íris: a calota da frente de cada olho
            at = o.data.color_attributes.new("iris", "FLOAT_COLOR", "POINT")
            for lado in (-1, 1):
                vs = [v for v in o.data.vertices if v.co.x * lado > 0]
                c = sum((v.co for v in vs), Vector()) / len(vs)
                for v in vs:
                    at.data[v.index].color = (0, 1.0 if (v.co - c).normalized().dot(Vector((0, -1, 0))) > 0.80 else 0.0, 0, 1)
        m = cores.get(o.name) or cores["roupa" if o in base else "pele"]
        for i in range(max(1, len(o.data.materials))):
            if i < len(o.data.materials):
                o.data.materials[i] = m
            else:
                o.data.materials.append(m)


if MASCARA:
    mascara()
else:      # a sobrancelha vinha sem cor (branca)
    for o in malhas_modelo:
        if o.name == "Eyebrows":
            pr = o.data.materials[0].node_tree.nodes["Principled BSDF"]
            for l in list(pr.inputs["Base Color"].links):
                o.data.materials[0].node_tree.links.remove(l)
            pr.inputs["Base Color"].default_value = (0.045, 0.024, 0.013, 1)
            pr.inputs["Roughness"].default_value = 0.8
if ESTILO == "base":
    pecas = []
    if os.environ.get("ESQUELETO"):      # só os ossos (esqueleto.py), nas mesmas poses do corpo
        import esqueleto
        for o in malhas_modelo + base:
            o.hide_render = True
        esqueleto.criar(arm, body)
else:
    # todo o corpo (e a roupa de baixo) vira recorte: o item atrás dele não aparece
    for o in malhas_modelo + base:
        o.is_holdout = True
    it = dict(estilo=ESTILO, cor=(0.8, 0.8, 0.8, 1), acento=(0.85, 0.85, 0.85, 1), brilho=0.6, slot=0, nome=ESTILO)
    antes = set(bpy.data.objects.keys())
    itens3d.construir(arm, body, "x", it)
    pecas = [bpy.data.objects[n] for n in set(bpy.data.objects.keys()) - antes]
    if MODELO:
        # peça com modelo 3D próprio (Tripo): troca o desenho provisório, mantendo o encaixe na mão
        import modelo_item
        pecas = modelo_item.trocar(pecas, ESTILO, MODELO)
    for o in pecas:
        o.is_holdout = False  # cascas copiadas do corpo herdam o recorte
    # AOV "acc" = 1 nos materiais de detalhe
    for o in pecas:
        if o.type != "MESH":
            continue
        for m in o.data.materials:
            if m is None or "acc_feito" in m:
                continue
            m["acc_feito"] = 1
            nt = m.node_tree
            ao = nt.nodes.new("ShaderNodeOutputAOV")
            ao.aov_name = "acc"
            ao.inputs["Value"].default_value = 1.0 if (m.name.startswith("ouro_") or m.name.startswith("gema_")) else 0.0
    for lo in [o for o in pecas if o.type == "LIGHT"]:
        lo.data.energy *= 0.6

sc.render.engine = "CYCLES" if MOTOR == "CYCLES" else "BLENDER_EEVEE_NEXT"
if MOTOR == "CYCLES":
    sc.cycles.samples = AMOSTRAS
    sc.cycles.use_denoising = True
else:
    sc.eevee.taa_render_samples = AMOSTRAS
if MASCARA:      # sem luz e sem placa de vídeo
    sc.cycles.use_denoising = False
    sc.cycles.max_bounces = 0
    sc.render.use_persistent_data = True
elif MOTOR == "CYCLES" and not os.environ.get("SO_CPU"):
    prefs = bpy.context.preferences.addons["cycles"].preferences
    prefs.compute_device_type = "OPTIX"
    prefs.get_devices()
    for dv in prefs.devices:
        dv.use = dv.type == "OPTIX"
    sc.cycles.device = "GPU"
    sc.render.use_persistent_data = True
sc.render.film_transparent = True
# deixa núcleos livres para o computador continuar usável durante o render longo
sc.render.threads_mode = "FIXED"
sc.render.threads = int(os.environ.get("NUCLEOS", "20"))
sc.render.resolution_x = SIZE
sc.render.resolution_y = SIZE
sc.render.image_settings.file_format = "PNG"
sc.render.image_settings.color_mode = "RGBA"
sc.view_settings.view_transform = "Filmic" if "Filmic" in [i.name for i in bpy.types.ColorManagedViewSettings.bl_rna.properties["view_transform"].enum_items] else "AgX"
sc.view_settings.look = "None"
if MASCARA:
    sc.view_settings.view_transform = "Standard"
    sc.render.threads = int(os.environ.get("NUCLEOS", "16"))
cd = bpy.data.cameras.new("cam")
cd.type = "ORTHO"
cd.ortho_scale = 2.6
cam = bpy.data.objects.new("cam", cd)
sc.collection.objects.link(cam)
el = math.radians(30)
D = 10.0
cam.location = (0, -D * math.cos(el), D * math.sin(el) + 0.85)
cam.rotation_euler = (math.radians(90) - el, 0, 0)
sc.camera = cam


def lamp(name, typ, energy, color, rot, size=1.0):
    ld = bpy.data.lights.new(name, typ)
    ld.energy = energy
    ld.color = color
    ld.angle = math.radians(size)
    lo = bpy.data.objects.new(name, ld)
    lo.rotation_euler = [math.radians(a) for a in rot]
    sc.collection.objects.link(lo)


lamp("principal", "SUN", 4.5, (1.0, 0.86, 0.68), (50, 0, -55), 6)
lamp("contraluz", "SUN", 3.0, (0.55, 0.65, 1.0), (60, 0, 150), 4)
lamp("preench", "SUN", 0.6, (0.7, 0.6, 0.55), (70, 0, 40), 30)
world = bpy.data.worlds.new("w")
world.use_nodes = True
world.node_tree.nodes["Background"].inputs[1].default_value = 0.15
sc.world = world

# passagem AOV gravada ao lado de cada quadro (compositor)
fo = None
if ESTILO != "base":
    vl = sc.view_layers[0]
    a = vl.aovs.add()
    a.name = "acc"
    a.type = "VALUE"
    NOVO = not hasattr(sc, "node_tree")  # Blender 5: compositor virou um grupo de nós
    if NOVO:
        nt = bpy.data.node_groups.new("comp", "CompositorNodeTree")
        sc.compositing_node_group = nt
    else:
        sc.use_nodes = True
        nt = sc.node_tree
    for n in list(nt.nodes):
        nt.nodes.remove(n)
    rl = nt.nodes.new("CompositorNodeRLayers")
    if NOVO:
        nt.interface.new_socket("Image", in_out="OUTPUT", socket_type="NodeSocketColor")
        comp = nt.nodes.new("NodeGroupOutput")
        nt.links.new(rl.outputs["Image"], comp.inputs["Image"])
    else:
        comp = nt.nodes.new("CompositorNodeComposite")
        nt.links.new(rl.outputs["Image"], comp.inputs["Image"])
        nt.links.new(rl.outputs["Alpha"], comp.inputs["Alpha"])
    fo = nt.nodes.new("CompositorNodeOutputFile")
    if NOVO:
        fo.format.media_type = "IMAGE"
        fo.file_output_items.new("FLOAT", "acc")
    fo.format.file_format = "PNG"
    fo.format.color_mode = "BW"
    fo.format.color_depth = "8"
    nt.links.new(rl.outputs["acc"], fo.inputs[0])

os.makedirs(OUT, exist_ok=True)
from bpy_extras.object_utils import world_to_camera_view
bpy.context.view_layer.update()
pe = world_to_camera_view(sc, cam, Vector((0, 0, 0)))
meta = {"tamanho": SIZE, "pe": [round(pe.x * SIZE, 1), round((1 - pe.y) * SIZE, 1)], "anims": {}}
# animação mista "Pernas+Braços" (ex.: Walk_Loop+Spell_Simple_Shoot): pernas e quadril de uma, tronco e braços da outra
MAOS = maos.Maos(R, pecas, ESTILO, ESCUDO)
CIMA = [b.name for b in arm.data.bones if b.name == "spine_01" or "spine_01" in [p.name for p in b.parent_recursive]]
for item in SPEC.split(","):
    jogo, resto = item.split("=")
    SENTADO = None
    if jogo in ("sit", "ride"):     # montado (ride) é a mesma conta com uma perna de cada lado; sentado na nuvem do Voar (sentado.py): 2 quadros por direção
        import sentado
        SENTADO = sentado.Sentado(R, MAOS, pecas, ESTILO)
        if jogo == "ride": SENTADO.nuvem.hide_render = True; SENTADO.montado = True; SENTADO.nuvem = sentado.lombo()
        for o in SENTADO.saias + SENTADO.capa:
            o.is_holdout = False
        SENTADO.comecar()
    nome, nq = resto.split(":")
    nq = int(nq)
    partes = nome.split("+")
    fend2 = R.animacao(partes[1]) if len(partes) > 1 else 0
    fend = R.animacao(partes[0])
    meta["anims"][jogo] = nq
    for di, d in enumerate(DIRS):
        if os.environ.get("SO_DIRS") and d not in os.environ["SO_DIRS"].split(","):
            continue
        a = di * math.pi / 4.0
        gx, gy = math.cos(a), math.sin(a) * 2.0
        R.pivot.rotation_euler = (0, 0, math.atan2(-gy, gx) + math.pi / 2.0)
        for k in range(nq):
            if SENTADO:
                SENTADO.aplicar(di, k)
            elif len(partes) > 1:
                R.animacao(partes[1])
                R.quadro(1 + round(k * (fend2 - 1) / max(1, nq - 1)))
                cima = {b: arm.pose.bones[b].matrix_basis.copy() for b in CIMA}
                R.animacao(partes[0])
                R.quadro(1 + round(k * (fend - 1) / max(1, nq)))
                for b, m in cima.items():
                    arm.pose.bones[b].matrix_basis = m
                bpy.context.view_layer.update()
            else:
                fr = 1 + round(k * (fend - 1) / max(1, (nq if jogo in ("idle", "walk", "run", "craft", "collect") else nq - 1)))
                R.quadro(fr)
            # braços, cajado, livro e escudo na pose do quadro
            if not SENTADO:
                MAOS.aplicar(jogo, k, nq)
            if os.environ.get("ESQUELETO") and jogo in ("death", "damage"):
                esqueleto.dedos_no_lugar(arm)
            nomeq = "%s_%s_%02d" % (jogo, d, k)
            if os.environ.get("CABECA"):      # sem desenhar: só onde a cabeça está em cada quadro (cabeca_<direções>.json)
                bpy.context.view_layer.update()
                pc = world_to_camera_view(sc, cam, arm.matrix_world @ arm.pose.bones["Head"].matrix @ Vector((0, .105, 0)))
                meta.setdefault("cabeca", {})[nomeq] = [round(pc.x, 5), round(1 - pc.y, 5)]
                continue
            if os.environ.get("CONTINUA") and os.path.exists(os.path.join(OUT, nomeq + ".png")):
                continue
            sc.render.filepath = os.path.join(OUT, nomeq + ".png")
            if fo:
                if NOVO:
                    fo.directory = OUT
                    fo.file_name = nomeq + "_acc_"
                else:
                    fo.base_path = OUT
                    fo.file_slots[0].path = nomeq + "_acc_"
            bpy.ops.render.render(write_still=True)
            if fo:
                for f in glob.glob(os.path.join(OUT, nomeq + "_acc_*.png")):
                    os.replace(f, os.path.join(OUT, nomeq + "_acc.png"))
    if SENTADO:
        SENTADO.acabar()
json.dump(meta, open(os.path.join(OUT, "cabeca.json" if os.environ.get("CABECA") else "meta.json"), "w"))
print("PRONTO", ESTILO, meta)
