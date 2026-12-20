# Peças das magias de Terra em estilo anime (cel): rochas, espigões, a espada gigante e os punhos.
# A luz é calculada no próprio material (três tons chapados, luz dourada de borda, fendas em brasa).
# Um plano invisível no chão corta o que ainda está enterrado, então as peças saem da terra de verdade.
# Uso: blender -b --factory-startup --python terra_anime.py -- <pasta_saida> [teste]
import bpy, bmesh, sys, os, math, random, json
from mathutils import Vector, Matrix, noise
from bpy_extras.object_utils import world_to_camera_view

AQUI = os.path.dirname(os.path.abspath(__file__))
base = open(os.path.join(AQUI, "dragao_pedra.py"), encoding="utf-8").read()
exec(base[:base.index("# o dragão olha")])
TESTE = "teste" in sys.argv
LUZ = Vector((-0.55, -0.6, 0.58)).normalized()


def cel(nome, sombra, meio, claro, brasa=1.0, borda=1.0, escala=2.2, grao=1.0, trinca=0.026, juntas=False):
    m = bpy.data.materials.new(nome); m.use_nodes = True
    n, l = m.node_tree.nodes, m.node_tree.links
    n.remove(n["Principled BSDF"])
    saida = n["Material Output"]

    def conta(op, a, b=0.0):
        x = n.new("ShaderNodeMath"); x.operation = op
        for i, v in enumerate((a, b)):
            if isinstance(v, (int, float)):
                x.inputs[i].default_value = v
            else:
                l.new(v, x.inputs[i])
        return x.outputs[0]

    def mistura(f, a, b, tipo="MIX"):
        x = n.new("ShaderNodeMix"); x.data_type = "RGBA"; x.blend_type = tipo
        for i, v in ((0, f), (6, a), (7, b)):
            if isinstance(v, (int, float)):
                x.inputs[i].default_value = v
            elif isinstance(v, tuple):
                x.inputs[i].default_value = (*v, 1)
            else:
                l.new(v, x.inputs[i])
        return x.outputs[2]

    tc = n.new("ShaderNodeTexCoord")
    geo = n.new("ShaderNodeNewGeometry")
    ruido = n.new("ShaderNodeTexNoise"); ruido.inputs["Scale"].default_value = escala * 1.4; ruido.inputs["Detail"].default_value = 5.0
    l.new(tc.outputs["Object"], ruido.inputs["Vector"])
    dot = n.new("ShaderNodeVectorMath"); dot.operation = "DOT_PRODUCT"; dot.inputs[1].default_value = LUZ
    l.new(geo.outputs["Normal"], dot.inputs[0])
    luz = conta("ADD", dot.outputs["Value"], conta("MULTIPLY", conta("SUBTRACT", ruido.outputs["Fac"], 0.5), 0.9))
    cor = mistura(conta("GREATER_THAN", luz, 0.02), sombra, meio)
    cor = mistura(conta("GREATER_THAN", luz, 0.52), cor, claro)
    cor = mistura(conta("GREATER_THAN", luz, 0.86), cor, tuple(min(1.0, c * 1.45) for c in claro))
    # sombra de contato entre as pedras
    ao = n.new("ShaderNodeAmbientOcclusion"); ao.inputs["Distance"].default_value = 0.35; ao.samples = 8
    cor = mistura(conta("GREATER_THAN", ao.outputs["AO"], 0.6), mistura(0.6, cor, (0.02, 0.008, 0.004)), cor)
    # fendas finas em brasa
    vor = n.new("ShaderNodeTexVoronoi"); vor.feature = "DISTANCE_TO_EDGE"; vor.inputs["Scale"].default_value = escala
    torce = n.new("ShaderNodeVectorMath"); torce.operation = "ADD"
    peq = n.new("ShaderNodeVectorMath"); peq.operation = "SCALE"; peq.inputs["Scale"].default_value = 0.35
    l.new(ruido.outputs["Color"], peq.inputs[0]); l.new(tc.outputs["Object"], torce.inputs[0]); l.new(peq.outputs[0], torce.inputs[1])
    l.new(torce.outputs[0], vor.inputs["Vector"])
    cor = mistura(conta("LESS_THAN", vor.outputs["Distance"], trinca), cor, (0.012, 0.005, 0.002))
    if brasa > 0:
        onde = n.new("ShaderNodeTexNoise"); onde.inputs["Scale"].default_value = escala * 0.55
        l.new(tc.outputs["Object"], onde.inputs["Vector"])
        aceso = conta("MULTIPLY", conta("LESS_THAN", vor.outputs["Distance"], 0.018), conta("GREATER_THAN", onde.outputs["Fac"], 0.56 - 0.06 * brasa))
        cor = mistura(aceso, cor, (1.0, 0.56, 0.04))
    # luz dourada de borda, dos dois lados (como nas magias aprovadas: a energia contorna a forma)
    if borda > 0:
        lw = n.new("ShaderNodeLayerWeight"); lw.inputs["Blend"].default_value = 0.5
        cor = mistura(conta("GREATER_THAN", lw.outputs["Facing"], 1.0 - 0.24 * borda), cor, (0.62, 0.42, 0.16))
    graos = n.new("ShaderNodeTexNoise"); graos.inputs["Scale"].default_value = 26.0; graos.inputs["Detail"].default_value = 2.0
    l.new(tc.outputs["Object"], graos.inputs["Vector"])
    cor = mistura(conta("GREATER_THAN", graos.outputs["Fac"], 0.585), cor, mistura(0.55 * grao, cor, (0.75, 0.55, 0.26)))
    cor = mistura(conta("LESS_THAN", graos.outputs["Fac"], 0.41), cor, mistura(0.5 * grao, cor, (0.012, 0.006, 0.003)))
    if juntas:
        at = n.new("ShaderNodeAttribute"); at.attribute_name = "junta"
        cor = mistura(conta("GREATER_THAN", at.outputs["Fac"], 0.6), cor, (0.018, 0.009, 0.004))
    em = n.new("ShaderNodeEmission")
    l.new(cor, em.inputs["Color"])
    l.new(em.outputs[0], saida.inputs["Surface"])
    return m


def brilho(nome, cor, forca=1.0):
    m = bpy.data.materials.new(nome); m.use_nodes = True
    n, l = m.node_tree.nodes, m.node_tree.links
    n.remove(n["Principled BSDF"])
    em = n.new("ShaderNodeEmission"); em.inputs["Color"].default_value = (*cor, 1); em.inputs["Strength"].default_value = forca
    l.new(em.outputs[0], n["Material Output"].inputs["Surface"])
    return m


pedra = cel("p1", (0.035, 0.018, 0.008), (0.13, 0.068, 0.028), (0.34, 0.2, 0.085), brasa=0.0, borda=0.6, grao=0.55)
pedra2 = cel("p2", (0.022, 0.011, 0.006), (0.075, 0.038, 0.017), (0.2, 0.11, 0.048), brasa=0.0, borda=0.45, grao=0.55)
osso = cel("p3", (0.12, 0.07, 0.025), (0.37, 0.24, 0.095), (0.68, 0.5, 0.22), brasa=0.0, escala=3.5, borda=0.6)
ouro = osso                                            # gumes e runas: arenito claro, sem brilho
branco = brilho("claro", (0.8, 0.62, 0.3))

sc.render.engine = "CYCLES"
sc.cycles.samples = 24
sc.cycles.use_denoising = False
prefs = bpy.context.preferences.addons["cycles"].preferences
try:
    prefs.compute_device_type = "OPTIX"; prefs.get_devices()
    for d in prefs.devices:
        d.use = d.type == "OPTIX"
    sc.cycles.device = "GPU"
except Exception as ex:
    print("SEM GPU", ex)
sc.render.film_transparent = True
sc.render.image_settings.file_format = "PNG"
sc.render.image_settings.color_mode = "RGBA"
sc.view_settings.view_transform = "Standard"          # cores exatas, sem filme
cd = bpy.data.cameras.new("cam"); cd.type = "ORTHO"
cam = bpy.data.objects.new("cam", cd); sc.collection.objects.link(cam); sc.camera = cam
os.makedirs(OUT, exist_ok=True)


def mira(elev, alvo, escala, res):
    el = math.radians(elev)
    cd.ortho_scale = escala
    cam.location = Vector(alvo) + Vector((0, -20 * math.cos(el), 20 * math.sin(el)))
    cam.rotation_euler = (math.radians(90) - el, 0, 0)
    sc.render.resolution_x = sc.render.resolution_y = res
    bpy.context.view_layer.update()


def limpar():
    for o in list(raiz.children):
        bpy.data.objects.remove(o)
    raiz.matrix_world = Matrix()


def foto(nome):
    sc.render.filepath = os.path.join(OUT, nome + ".png")
    bpy.ops.render.render(write_still=True)


def liso(o):
    for f in o.data.polygons:
        f.use_smooth = False
    return o


def rocha_solta(nome, semente, raios=(1.0, 1.0, 1.0), sub=2, mat=None, centro=(0, 0, 0)):
    """matacão facetado: poucas faces grandes e cortes chatos"""
    rnd = random.Random(semente)
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=1.0)
    cortes = [(Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-1, 1))).normalized(), rnd.uniform(0.62, 0.85)) for _ in range(7)]
    for v in bm.verts:
        p = v.co * (1.0 + rnd.uniform(-0.16, 0.14))
        for nrm, d in cortes:
            e = p.dot(nrm) - d
            if e > 0:
                p -= nrm * e
        v.co = Vector((p.x * raios[0], p.y * raios[1], p.z * raios[2])) + Vector(centro)
    return liso(objeto(nome, bm, mat or pedra))


# ------------------------------------------------------------ folha das rochas (4x4, mesma divisão da prévia)
def folha_rochas():
    mira(18, (0, 0, 0), 2.3, 256)
    for t in range(8):
        limpar()
        if t < 4:
            rocha_solta("r", 10 + t)
            for i in range(3):
                a = i * 2.3 + t
                rocha_solta("s", 30 + t * 3 + i, (0.36, 0.36, 0.34), 1, pedra2 if i % 2 else pedra, (math.cos(a) * 0.62, -0.35, math.sin(a) * 0.55))
        elif t < 6:
            chifre("esp", [(0.0, 0, -1.02), (0.08 if t == 4 else -0.1, 0, -0.1), (-0.04 if t == 4 else 0.12, 0, 1.0)], 0.56, pedra, 6)
            for i in range(4):
                a = i * 1.7 + t
                rocha_solta("pe", 60 + i + t, (0.24, 0.24, 0.2), 1, pedra2, (math.cos(a) * 0.45, math.sin(a) * 0.45, -0.86))
            chifre("esp2", [(0.3, -0.2, -0.9), (0.5, -0.25, -0.35), (0.52, -0.25, 0.1)], 0.22, pedra2, 5)
        elif t == 6:
            rocha_solta("laje", 71, (1.02, 0.9, 0.34), 3)
            for i in range(4):
                rocha_solta("ls", 80 + i, (0.26, 0.26, 0.22), 1, pedra2, (-0.66 + i * 0.44, -0.4, 0.2))
        else:
            for i in range(9):
                rocha_solta("g", 90 + i, (0.34, 0.34, 0.28), 1, pedra if i % 2 else pedra2, (random.uniform(-0.65, 0.65), random.uniform(-0.5, 0.5), random.uniform(-0.45, 0.45)))
        foto("rocha_%d" % t)


# ------------------------------------------------------------ espada: lâmina em pé, com o gume para baixo na queda
def lamina():
    # seção em losango: gumes em +Z e -Z (no plano do golpe), vinco nas duas faces
    secoes = [(0.85, 0.46), (1.9, 0.38), (3.2, 0.50), (4.6, 0.44), (5.7, 0.32), (6.7, 0.02)]
    bm = bmesh.new()
    aneis = []
    for x, h in secoes:
        esp = 0.15 if x < 6 else 0.02
        aneis.append([bm.verts.new((x, 0, h)), bm.verts.new((x, -esp, h * 0.5)), bm.verts.new((x, -esp, -h * 0.5)),
                      bm.verts.new((x, 0, -h)), bm.verts.new((x, esp, -h * 0.5)), bm.verts.new((x, esp, h * 0.5))])
    for i in range(len(aneis) - 1):
        for k in range(6):
            bm.faces.new((aneis[i][k], aneis[i][(k + 1) % 6], aneis[i + 1][(k + 1) % 6], aneis[i + 1][k]))
    bm.faces.new(aneis[0]); bm.faces.new(list(reversed(aneis[-1])))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    liso(objeto("lamina", bm, pedra))
    # os dois gumes acesos: fio branco com halo dourado
    for s in (1, -1):
        for mat, r, fora in ((ouro, 0.055, 0.005), (branco, 0.022, 0.05)):
            bm = bmesh.new()
            prev = None
            for x, h in secoes:
                z = s * (h + fora)
                anel = [bm.verts.new((x, math.cos(k * math.pi / 2) * r, z + math.sin(k * math.pi / 2) * r)) for k in range(4)]
                if prev:
                    for k in range(4):
                        bm.faces.new((prev[k], prev[(k + 1) % 4], anel[(k + 1) % 4], anel[k]))
                prev = anel
            objeto("gume", bm, mat)
    # veio e runas
    chifre("veio", [(0.9, -0.18, 0.0), (3.5, -0.19, 0.02), (6.0, -0.11, 0.0)], 0.05, branco, 5)
    for i in range(6):
        x = 1.2 + i * 0.72
        for j, (dx, dz) in enumerate(((0.0, 0.17), (0.11, -0.16))):
            chifre("runa", [(x + dx - 0.07, -0.145, dz * 0.4), (x + dx, -0.15, dz), (x + dx + 0.13, -0.145, dz * 0.7)], 0.032, ouro, 4)


def espada():
    lamina()
    bloco("cabo", [(-0.1, 0, 0.1, 0.1), (0.25, 0, 0.085, 0.085), (0.62, 0, 0.1, 0.1)], pedra2, 0.03, 8)
    rocha_solta("pomo", 5, (0.22, 0.2, 0.22), 2, pedra, (-0.16, 0, 0))
    rocha_solta("no", 6, (0.2, 0.24, 0.52), 2, pedra, (0.74, 0, 0))
    for s in (1, -1):
        chifre("guarda", [(0.72, 0, s * 0.35), (0.7, 0, s * 0.85), (1.05, 0, s * 1.12), (1.55, 0, s * 1.08)], 0.19, osso, 6)
        chifre("guarda2", [(0.6, 0, s * 0.3), (0.42, 0, s * 0.62), (0.55, 0, s * 0.88)], 0.1, pedra2, 5)
    rocha_solta("joia", 8, (0.14, 0.1, 0.14), 1, branco, (0.76, -0.24, 0))


def punho():
    """palma aberta: dedos para +Z, palma virada para +X. Cada falange é um bloco de pedra."""
    sys.path.append(AQUI)
    import rig
    antes = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(rig.Q, "Superhero_Male.gltf"))
    novos = [o for o in bpy.data.objects if o not in antes]
    arm = [o for o in novos if o.type == "ARMATURE"][0]
    corpo = [o for o in novos if o.type == "MESH" and o.name.startswith("SuperHero")][0]
    bpy.context.view_layer.update()
    nomes = [g.name for g in corpo.vertex_groups]
    mw = corpo.matrix_world

    def osso(n, ponta=False):
        bn = arm.data.bones[n]
        return arm.matrix_world @ (bn.tail_local if ponta else bn.head_local)

    pulso = osso("hand_l")
    frente = (osso("middle_01_l") - pulso).normalized()            # para onde os dedos apontam
    palma = Vector((0, 0, -1)); palma = (palma - frente * palma.dot(frente)).normalized()
    largo = frente.cross(palma).normalized()
    tam = 2.0 / (osso("middle_03_l") - pulso).length * 0.86

    def local(p):
        d = p - pulso
        return Vector((d.dot(palma), d.dot(largo), d.dot(frente))) * tam

    dedos = ("thumb", "index", "middle", "ring", "pinky")
    segs, abre = [], {}
    meio_y = local(osso("middle_01_l")).y
    for k, dd in enumerate(dedos):
        base = local(osso(dd + "_01_l"))
        ang = math.radians(30.0) * (1 if base.y > meio_y else -1) if dd == "thumb" else math.radians(7.0) * (1 if base.y > meio_y else -1) * min(2.0, abs(base.y - meio_y) * 3.5)
        abre[dd] = (base, Matrix.Rotation(-ang, 3, "X"))
        if dd == "thumb":                                          # o polegar fica no plano da palma, sem tampá-la
            abre[dd] = (base, Matrix.Rotation(math.radians(-22), 3, "Y") @ Matrix.Rotation(-ang, 3, "X"))
    def gira(p, dd):
        base, m = abre[dd]
        return base + m @ (p - base)
    for dd in dedos:
        js = [local(osso("%s_0%d_l" % (dd, i))) for i in (1, 2, 3)]
        fim = js[2] + (js[2] - js[1]) * 0.95
        pts = [gira(q, dd) for q in (js[0], js[1], js[2], fim)]
        for i in range(3):
            segs.append((pts[i], pts[i + 1], dd))
    p0 = local(pulso)
    for dd in ("index", "middle", "ring", "pinky"):                # quatro placas na palma
        q = local(osso(dd + "_01_l"))
        segs.append((p0.lerp(q, 0.45), p0.lerp(q, 0.92), "palma"))
    segs.append((p0.lerp(local(osso("thumb_01_l")), 0.3), local(osso("thumb_01_l")), "palma"))
    segs.append((p0 + Vector((0, -0.2, 0.06)), p0 + Vector((0, 0.2, 0.06)), "pulso"))
    cotovelo = local(osso("lowerarm_l"))
    segs.append((p0.lerp(cotovelo, 0.18), p0.lerp(cotovelo, 0.42), "braco"))
    segs.append((p0.lerp(cotovelo, 0.55), p0.lerp(cotovelo, 0.8), "braco2"))

    # recorta mão e antebraço do corpo
    usa, peso = {}, {}
    for v in corpo.data.vertices:
        w = {nomes[g.group]: g.weight for g in v.groups}
        dom = max(w, key=w.get) if w else ""
        if dom.endswith("_l") and dom.split("_")[0] in dedos + ("hand", "lowerarm"):
            usa[v.index] = local(mw @ v.co)
            peso[v.index] = dom.split("_")[0]
    bm = bmesh.new()
    vs = {}
    for i, p in usa.items():
        q = gira(p, peso[i]) if peso[i] in abre else p
        vs[i] = bm.verts.new(q)
    for f in corpo.data.polygons:
        if all(i in vs for i in f.vertices):
            try:
                bm.faces.new([vs[i] for i in f.vertices])
            except ValueError:
                pass
    for o in novos:
        bpy.data.objects.remove(o)
    bmesh.ops.holes_fill(bm, edges=[e for e in bm.edges if e.is_boundary])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.normal_update()
    for v in bm.verts:                                              # mão de pedra: mais grossa
        v.co += v.normal * (0.14 if v.co.z > 0.9 else 0.17)
    bmesh.ops.triangulate(bm, faces=bm.faces)
    bmesh.ops.subdivide_edges(bm, edges=bm.edges, cuts=2, use_grid_fill=True)
    me = bpy.data.meshes.new("mao"); bm.to_mesh(me); bm.free()
    tmp = bpy.data.objects.new("mao", me); sc.collection.objects.link(tmp)
    md = tmp.modifiers.new("funde", "REMESH"); md.mode = "VOXEL"; md.voxel_size = 0.028
    dg = bpy.context.evaluated_depsgraph_get()
    densa = bpy.data.meshes.new_from_object(tmp.evaluated_get(dg))
    bpy.data.objects.remove(tmp)

    def dist(p, a_, b_):
        e = b_ - a_
        h = max(0.0, min(1.0, (p - a_).dot(e) / max(e.length_squared, 1e-6)))
        return (p - (a_ + e * h)).length

    bm = bmesh.new(); bm.from_mesh(densa); bm.normal_update()
    junta, dono = [], []
    for v in bm.verts:
        ds = sorted((dist(v.co, a_, b_), k) for k, (a_, b_, _) in enumerate(segs))
        dif = ds[1][0] - ds[0][0]
        t = max(0.0, min(1.0, dif / 0.022))
        dono.append(ds[0][1])
        junta.append(1.0 - t)
    nrm = [v.normal.copy() for v in bm.verts]
    for v, j, n_ in zip(bm.verts, junta, nrm):
        v.co += n_ * (0.03 * (1 - j) ** 0.5 - 0.022 * j)          # bloco abaulado, junta funda
    # facetas chatas em cada bloco
    rnd = random.Random(4)
    grupos = {}
    for v, k in zip(bm.verts, dono):
        grupos.setdefault(k, []).append(v)
    for k, lista in grupos.items():
        c = sum((v.co for v in lista), Vector()) / len(lista)
        for _ in range(9):
            d = Vector((rnd.uniform(-1, 1), rnd.uniform(-1, 1), rnd.uniform(-1, 1))).normalized()
            alc = max((v.co - c).dot(d) for v in lista)
            lim = alc * rnd.uniform(0.82, 0.95)
            for v in lista:
                e = (v.co - c).dot(d) - lim
                if e > 0:
                    v.co -= d * e
    bm.to_mesh(densa); bm.free()
    at = densa.attributes.new("junta", "FLOAT", "POINT")
    at.data.foreach_set("value", junta)
    mao = bpy.data.objects.new("mao", densa); sc.collection.objects.link(mao)
    mat = cel("mao", (0.05, 0.026, 0.011), (0.17, 0.09, 0.037), (0.43, 0.27, 0.115), brasa=0.0, borda=0.75, escala=1.5, grao=0.18, trinca=0.012, juntas=True)
    densa.materials.clear(); densa.materials.append(mat)
    for f in densa.polygons:
        f.use_smooth = False
    mao.parent = raiz
    # sobe a mão e põe por baixo o antebraço: uma coluna de rocha que sai da terra
    mao.data.transform(Matrix.Translation((0, 0, 1.7)))
    bloco("braco", [(-1.0, 0, 0.66, 0.74), (0.2, 0, 0.5, 0.56), (1.0, 0, 0.44, 0.5), (1.75, 0, 0.42, 0.66)], pedra, 0.09, 10).data.transform(Matrix.Rotation(math.radians(-90), 4, "Y"))
    for i in range(9):                                            # punho de rochas em volta do pulso
        a_ = i * math.tau / 9
        rocha_solta("pulseira", 300 + i, (0.24, 0.27, 0.22), 2, pedra2 if i % 2 else ouro, (math.cos(a_) * 0.46, math.sin(a_) * 0.62, 1.62 + (i % 3) * 0.05))
    for i in range(7):
        a_ = i * math.tau / 7 + 0.4
        chifre("lasca", [(math.cos(a_) * 0.45, math.sin(a_) * 0.55, 0.1), (math.cos(a_) * 0.72, math.sin(a_) * 0.85, 0.55), (math.cos(a_) * 0.74, math.sin(a_) * 0.9, 1.1)], 0.2, pedra2, 5)


def chao():
    """tudo que estiver abaixo de z = 0 some"""
    m = bpy.data.materials.new("vaza"); m.use_nodes = True
    n, l = m.node_tree.nodes, m.node_tree.links
    h = n.new("ShaderNodeHoldout"); l.new(h.outputs[0], n["Material Output"].inputs["Surface"])
    bm = bmesh.new()
    bmesh.ops.create_grid(bm, x_segments=1, y_segments=1, size=30.0)
    me = bpy.data.meshes.new("chao"); bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new("chao", me); sc.collection.objects.link(o)
    me.materials.append(m)
    return o


pivos = {}


def anota(nome):
    q = world_to_camera_view(sc, cam, Vector((0, 0, 0)))
    pivos[nome] = [round(q.x, 4), round(1 - q.y, 4)]


# modo "dirs": a espada nas 8 direções do jogo (0=E, 1=SE ... 7=NE), uma pasta de quadros para cada
if "dirs" in sys.argv:
    chao()
    piv = {}
    for di in range(8):
        limpar()
        ang = di * math.pi / 4.0
        rumo_d = math.atan2(-2.0 * math.sin(ang), math.cos(ang))
        espada()
        if abs(math.cos(ang)) < 0.3:                 # de frente ou de costas: gira a lâmina para não sumir de perfil
            for o in raiz.children:
                o.data.transform(Matrix.Rotation(math.radians(48), 4, "X"))
        alvo = (math.cos(rumo_d) * 2.3, math.sin(rumo_d) * 2.3, 1.7)
        mira(30, alvo, 11.0, 768)
        for i, (dentro, th) in enumerate([(0.75, 90), (0.45, 90), (0.18, 90), (0.0, 90), (0.0, 104), (0.0, 74), (0.0, 46), (0.0, 22), (0.0, 7), (0.0, 0), (0.0, -4), (0.0, -7)]):
            raiz.matrix_world = Matrix.Translation((0, 0, -dentro * 7.2 + 0.12)) @ Matrix.Rotation(rumo_d, 4, "Z") @ Matrix.Rotation(math.radians(-th), 4, "Y")
            bpy.context.view_layer.update()
            if i == 0:
                q = world_to_camera_view(sc, cam, Vector((0, 0, 0)))
                piv[str(di)] = [round(q.x, 4), round(1 - q.y, 4)]
            foto("d%d_%d" % (di, i))
    json.dump(piv, open(os.path.join(OUT, "pivos_dirs.json"), "w"))
    print("PRONTO DIRS")
    sys.exit(0)
folha_rochas()
limpar()
chao()
rumo = math.atan2(0.80, 0.84)         # direção da prévia no chão (mago -> alvo)
espada()
mira(30, (1.6, 1.6, 2.4), 11.0, 640)
# (quanto ainda está enterrado, elevação em graus)
ESPADA = [(0.75, 90), (0.45, 90), (0.18, 90), (0.0, 90), (0.0, 104), (0.0, 74), (0.0, 46), (0.0, 22), (0.0, 7), (0.0, 0), (0.0, -4), (0.0, -7)]
for i, (dentro, th) in enumerate(ESPADA):
    if TESTE and i not in (1, 6, 10):
        continue
    raiz.matrix_world = Matrix.Translation((0, 0, -dentro * 7.2 + 0.12)) @ Matrix.Rotation(rumo, 4, "Z") @ Matrix.Rotation(math.radians(-th), 4, "Y")
    anota("espada_%d" % i)
    foto("espada_%d" % i)
    if i == 9:
        q = world_to_camera_view(sc, cam, raiz.matrix_world @ Vector((6.7, 0, 0)))
        pivos["ponta"] = [round(q.x, 4), round(1 - q.y, 4)]
limpar()
punho()
mira(30, (0.55, -0.9, 1.6), 6.8, 640)
PUNHO = [(0.75, 0), (0.45, 0), (0.18, 0), (0.0, -8), (0.0, 22), (0.0, 48), (0.0, 70), (0.0, 88)]
rumo_m = math.radians(-66)              # a palma fica virada para o meio e um pouco para quem olha
for i, (dentro, th) in enumerate(PUNHO):
    if TESTE and i not in (1, 3, 6):
        continue
    raiz.matrix_world = Matrix.Translation((0, 0, -dentro * 4.9)) @ Matrix.Rotation(rumo_m, 4, "Z") @ Matrix.Rotation(math.radians(th), 4, "Y")
    anota("punho_%d" % i)
    foto("punho_%d" % i)
json.dump(pivos, open(os.path.join(OUT, "pivos.json"), "w"))
print("PRONTO ANIME")
