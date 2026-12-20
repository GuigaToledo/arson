# Cabeça do dragão de pedra (magia Fenda, Terra) em 8 direções, no mesmo ângulo de câmera do jogo.
# Uso: blender -b --factory-startup --python dragao_pedra.py -- <pasta_saida>
import bpy, bmesh, sys, os, math, random
from mathutils import Vector, Matrix, noise

OUT = sys.argv[sys.argv.index("--") + 1]
random.seed(11)
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene


def rocha(nome, escuro, claro, brasa=0.0):
    m = bpy.data.materials.new(nome); m.use_nodes = True
    n, l = m.node_tree.nodes, m.node_tree.links
    p = n["Principled BSDF"]
    tc = n.new("ShaderNodeTexCoord")
    mancha = n.new("ShaderNodeTexNoise"); mancha.inputs["Scale"].default_value = 3.0; mancha.inputs["Detail"].default_value = 12.0
    l.new(tc.outputs["Object"], mancha.inputs["Vector"])
    vor = n.new("ShaderNodeTexVoronoi"); vor.feature = "DISTANCE_TO_EDGE"; vor.inputs["Scale"].default_value = 3.2
    l.new(tc.outputs["Object"], vor.inputs["Vector"])
    ramp = n.new("ShaderNodeValToRGB")
    e = ramp.color_ramp.elements
    e[0].position = 0.38; e[0].color = (*escuro, 1); e[1].position = 0.66; e[1].color = (*claro, 1)
    l.new(mancha.outputs["Fac"], ramp.inputs["Fac"])
    racha = n.new("ShaderNodeMapRange"); racha.inputs["From Max"].default_value = 0.03
    l.new(vor.outputs["Distance"], racha.inputs["Value"])
    mix = n.new("ShaderNodeMix"); mix.data_type = "RGBA"
    mix.inputs[6].default_value = (0.012, 0.007, 0.004, 1)
    l.new(racha.outputs["Result"], mix.inputs[0]); l.new(ramp.outputs["Color"], mix.inputs[7])
    l.new(mix.outputs[2], p.inputs["Base Color"])
    if brasa > 0:
        q = n.new("ShaderNodeMapRange"); q.inputs["From Min"].default_value = 0.012; q.inputs["From Max"].default_value = 0.0
        q.inputs["To Max"].default_value = brasa
        l.new(vor.outputs["Distance"], q.inputs["Value"])
        p.inputs["Emission Color"].default_value = (1.0, 0.34, 0.04, 1)
        l.new(q.outputs["Result"], p.inputs["Emission Strength"])
    fino = n.new("ShaderNodeTexNoise"); fino.inputs["Scale"].default_value = 22.0; fino.inputs["Detail"].default_value = 6.0
    l.new(tc.outputs["Object"], fino.inputs["Vector"])
    soma = n.new("ShaderNodeMath"); soma.operation = "ADD"
    l.new(fino.outputs["Fac"], soma.inputs[0]); l.new(racha.outputs["Result"], soma.inputs[1])
    bump = n.new("ShaderNodeBump"); bump.inputs["Strength"].default_value = 0.8; bump.inputs["Distance"].default_value = 0.08
    l.new(soma.outputs["Value"], bump.inputs["Height"]); l.new(bump.outputs["Normal"], p.inputs["Normal"])
    p.inputs["Roughness"].default_value = 0.75
    return m


def luz_(nome, cor, forca):
    m = bpy.data.materials.new(nome); m.use_nodes = True
    p = m.node_tree.nodes["Principled BSDF"]
    p.inputs["Base Color"].default_value = (*cor, 1)
    p.inputs["Emission Color"].default_value = (*cor, 1)
    p.inputs["Emission Strength"].default_value = forca
    return m


pedra = rocha("pedra", (0.06, 0.035, 0.02), (0.45, 0.3, 0.17), 2.2)
pedra2 = rocha("pedra2", (0.035, 0.022, 0.015), (0.24, 0.16, 0.1))
osso = rocha("osso", (0.3, 0.2, 0.11), (0.86, 0.72, 0.48))
olho = luz_("olho", (1.0, 0.7, 0.12), 12.0)
goela = luz_("goela", (1.0, 0.18, 0.02), 3.0)
raiz = bpy.data.objects.new("raiz", None)
sc.collection.objects.link(raiz)


def objeto(nome, bm, mat):
    me = bpy.data.meshes.new(nome); bm.to_mesh(me); bm.free()
    o = bpy.data.objects.new(nome, me); sc.collection.objects.link(o)
    me.materials.append(mat); o.parent = raiz
    return o


def bloco(nome, secoes, mat, aspereza=0.09, fatias=14):
    """casco: seções (x, z, meia_largura, meia_altura) ligadas em anel, quebrado por ruído"""
    bm = bmesh.new()
    aneis = []
    for x, z, ly, lz in secoes:
        anel = []
        for k in range(fatias):
            a = 2 * math.pi * k / fatias
            c, s = math.cos(a), math.sin(a)
            anel.append(bm.verts.new((x, math.copysign(abs(c) ** 0.75, c) * ly, z + math.copysign(abs(s) ** 0.75, s) * lz)))
        aneis.append(anel)
    for i in range(len(aneis) - 1):
        for k in range(fatias):
            bm.faces.new((aneis[i][k], aneis[i][(k + 1) % fatias], aneis[i + 1][(k + 1) % fatias], aneis[i + 1][k]))
    bm.faces.new(list(reversed(aneis[0]))); bm.faces.new(aneis[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bmesh.ops.subdivide_edges(bm, edges=bm.edges, cuts=2, use_grid_fill=True)
    bm.normal_update()
    for v in bm.verts:
        v.co += v.normal * (noise.noise(v.co * 4.3) * aspereza + random.uniform(-0.35, 0.35) * aspereza)
    return objeto(nome, bm, mat)


def chifre(nome, pontos, r0, mat, lados=7):
    bm = bmesh.new()
    pts = []
    n = len(pontos) - 1
    for i in range(25):
        f = i / 24.0
        q = [Vector(p) for p in pontos]
        while len(q) > 1:
            q = [q[j].lerp(q[j + 1], f) for j in range(len(q) - 1)]
        pts.append(q[0])
    aneis = []
    for i, p in enumerate(pts):
        t = (pts[min(i + 1, 24)] - pts[max(i - 1, 0)]).normalized()
        a = t.orthogonal().normalized(); b = t.cross(a)
        r = r0 * (1 - i / 24.0) ** 0.8 * (1.0 + 0.09 * (i % 4 == 0)) + 0.004
        aneis.append([bm.verts.new(p + (a * math.cos(2 * math.pi * k / lados) + b * math.sin(2 * math.pi * k / lados)) * r) for k in range(lados)])
    for i in range(24):
        for k in range(lados):
            bm.faces.new((aneis[i][k], aneis[i][(k + 1) % lados], aneis[i + 1][(k + 1) % lados], aneis[i + 1][k]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    return objeto(nome, bm, mat)


def calhau(nome, pos, raios, mat):
    bm = bmesh.new()
    bmesh.ops.create_icosphere(bm, subdivisions=2, radius=1.0)
    for v in bm.verts:
        k = random.uniform(0.7, 1.3)
        v.co = Vector((v.co.x * raios[0] * k, v.co.y * raios[1] * k, v.co.z * raios[2] * k)) + Vector(pos)
    return objeto(nome, bm, mat)


# o dragão olha para +X; boca bem aberta
bloco("pescoco", [(-1.5, -0.1, 0.42, 0.42), (-1.0, 0.0, 0.5, 0.5), (-0.55, 0.08, 0.55, 0.52)], pedra2, 0.14)
bloco("cranio", [(-0.75, 0.15, 0.48, 0.45), (-0.3, 0.3, 0.66, 0.46), (0.15, 0.3, 0.55, 0.34), (0.4, 0.27, 0.42, 0.25)], pedra, 0.1)
bloco("focinho", [(0.3, 0.3, 0.4, 0.22), (0.85, 0.33, 0.3, 0.17), (1.35, 0.38, 0.27, 0.15), (1.6, 0.36, 0.18, 0.11)], pedra, 0.07)
bloco("queixo", [(-0.45, -0.22, 0.46, 0.2), (0.2, -0.42, 0.37, 0.15), (0.85, -0.6, 0.25, 0.11), (1.3, -0.7, 0.14, 0.08)], pedra, 0.07)
bloco("goela", [(-0.45, -0.02, 0.33, 0.17), (0.3, -0.07, 0.24, 0.09), (0.75, -0.2, 0.1, 0.03)], goela, 0.02)
for s in (-1, 1):
    bloco("sobrolho%d" % s, [(-0.35, 0.68, 0.01, 0.01)] * 1 + [(-0.1, 0.66, 0.1, 0.09), (0.45, 0.52, 0.09, 0.08), (0.7, 0.45, 0.02, 0.02)], pedra2, 0.05).location.y = s * 0.36
    calhau("olho%d" % s, (0.3, s * 0.44, 0.42), (0.13, 0.08, 0.075), olho)
    chifre("chifre%d" % s, [(-0.35, s * 0.42, 0.62), (-0.8, s * 0.75, 1.1), (-1.5, s * 0.72, 1.2), (-1.95, s * 0.55, 1.55)], 0.21, osso)
    chifre("chifre_b%d" % s, [(-0.5, s * 0.55, 0.3), (-1.0, s * 0.95, 0.4), (-1.5, s * 1.0, 0.62)], 0.13, osso)
    chifre("chifre_q%d" % s, [(-0.4, s * 0.44, -0.2), (-0.75, s * 0.68, -0.35), (-1.1, s * 0.72, -0.28)], 0.09, osso)
    chifre("narina%d" % s, [(1.3, s * 0.15, 0.47), (1.25, s * 0.22, 0.68), (1.05, s * 0.25, 0.8)], 0.065, osso)
    for i, x in enumerate([1.45, 1.22, 0.98, 0.72, 0.46]):
        alt = 0.34 if i in (0, 2) else 0.2
        y = s * (0.14 + 0.055 * i)
        chifre("dente_c%d_%d" % (s, i), [(x, y, 0.27), (x + 0.03, y * 1.08, 0.27 - alt * 0.55), (x - 0.04, y * 1.05, 0.27 - alt)], 0.062, osso, 5)
    for i, x in enumerate([1.22, 0.98, 0.7, 0.42]):
        alt = 0.3 if i == 0 else 0.17
        y = s * (0.1 + 0.06 * i)
        z = -0.6 + (1.22 - x) * 0.33
        chifre("dente_b%d_%d" % (s, i), [(x, y, z), (x + 0.04, y * 1.05, z + alt * 0.6), (x - 0.02, y, z + alt)], 0.052, osso, 5)
    for i in range(5):
        calhau("bochecha%d_%d" % (s, i), (-0.55 + i * 0.2, s * (0.56 - 0.03 * i), 0.1 - 0.05 * i), (0.17, 0.11, 0.14), pedra if i % 2 else pedra2)
for i in range(5):
    x = -1.35 + i * 0.3
    chifre("crista%d" % i, [(x, 0, 0.5 + 0.05 * i), (x - 0.2, 0, 0.85 + 0.05 * i), (x - 0.48, 0, 1.0 + 0.04 * i)], 0.12, pedra2, 6)
for i in range(16):
    a = random.uniform(0, math.tau)
    calhau("nuca%d" % i, (random.uniform(-1.45, -0.6), math.cos(a) * 0.5, math.sin(a) * 0.45 - 0.02), (0.2, 0.17, 0.17), pedra if i % 3 else pedra2)

sc.render.engine = "CYCLES"
sc.cycles.samples = 40
sc.cycles.use_denoising = True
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
cd = bpy.data.cameras.new("cam"); cd.type = "ORTHO"; cd.ortho_scale = 4.4
cam = bpy.data.objects.new("cam", cd); sc.collection.objects.link(cam); sc.camera = cam
el = math.radians(30)
cam.location = (0, -10 * math.cos(el), 10 * math.sin(el))
cam.rotation_euler = (math.radians(90) - el, 0, 0)
sc.render.resolution_x = sc.render.resolution_y = 320


def sol(nome, energia, cor, rot):
    ld = bpy.data.lights.new(nome, "SUN"); ld.energy, ld.color, ld.angle = energia, cor, math.radians(8)
    o = bpy.data.objects.new(nome, ld); o.rotation_euler = [math.radians(a) for a in rot]
    sc.collection.objects.link(o)


sol("principal", 4.6, (1.0, 0.86, 0.66), (45, 0, -40))
sol("contra", 4.0, (1.0, 0.62, 0.3), (65, 0, 140))
sol("cheio", 0.8, (0.7, 0.68, 0.75), (75, 0, 50))
w = bpy.data.worlds.new("w"); w.use_nodes = True
w.node_tree.nodes["Background"].inputs[1].default_value = 0.15
sc.world = w
os.makedirs(OUT, exist_ok=True)
# 0=E, 1=SE ... 7=NE, na tela (mesma ordem das folhas do personagem)
for di in range(8):
    ang = di * math.pi / 4.0
    raiz.rotation_euler = (0, 0, math.atan2(-math.sin(ang) * 2.0, math.cos(ang)))
    sc.render.filepath = os.path.join(OUT, "dragao_%d.png" % di)
    bpy.ops.render.render(write_still=True)
print("PRONTO DRAGAO")
