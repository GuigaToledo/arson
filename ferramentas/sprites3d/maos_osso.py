# Mãos da Cova (Necromancer): antebraço e mão de osso que saem do chão, agarram e puxam para baixo.
# 8 lados em volta do corpo x 14 quadros, câmera isométrica 2:1 dos personagens; o chão recorta a parte enterrada.
# uso: blender -b --factory-startup --python maos_osso.py -- <pasta de saída> [lados, ex.: 0,3]
import bpy, bmesh, sys, os, math, random
from mathutils import Matrix, Vector as V, noise
arg = sys.argv[sys.argv.index("--") + 1:]
SAIDA = os.path.abspath(arg[0]); LADOS = [int(x) for x in arg[1].split(",")] if len(arg) > 1 else range(8)
N, TAM, METROS = 14, 256, 1.40
bpy.ops.object.select_all(action="SELECT"); bpy.ops.object.delete()
sc = bpy.context.scene

def material():
    m = bpy.data.materials.new("osso"); m.use_nodes = True; t = m.node_tree; n = t.nodes; l = t.links
    b = next(x for x in n if x.type == "BSDF_PRINCIPLED"); b.inputs["Roughness"].default_value = .55
    co = n.new("ShaderNodeTexCoord"); r = n.new("ShaderNodeTexNoise"); r.inputs["Scale"].default_value = 26; r.inputs["Detail"].default_value = 7
    f = n.new("ShaderNodeTexNoise"); f.inputs["Scale"].default_value = 5; f.inputs["Detail"].default_value = 4
    c = n.new("ShaderNodeValToRGB"); c.color_ramp.elements[0].position = .36; c.color_ramp.elements[0].color = (.085, .045, .025, 1); c.color_ramp.elements[1].position = .60; c.color_ramp.elements[1].color = (.68, .56, .37, 1)
    e = c.color_ramp.elements.new(.46); e.color = (.36, .25, .14, 1)
    x = n.new("ShaderNodeMath"); x.operation = "ADD"; k = n.new("ShaderNodeMath"); k.operation = "MULTIPLY"; k.inputs[1].default_value = .5
    l.new(co.outputs["Object"], r.inputs["Vector"]); l.new(co.outputs["Object"], f.inputs["Vector"]); l.new(r.outputs[0], x.inputs[0]); l.new(f.outputs[0], x.inputs[1]); l.new(x.outputs[0], k.inputs[0]); l.new(k.outputs[0], c.inputs[0])
    ao = n.new("ShaderNodeAmbientOcclusion"); ao.inputs["Distance"].default_value = .06; mx = n.new("ShaderNodeMix"); mx.data_type = "RGBA"
    ent = [i for i in mx.inputs if i.type == "RGBA"]; ent[0].default_value = (.03, .012, .02, 1); l.new(ao.outputs["AO"], mx.inputs[0]); l.new(c.outputs[0], ent[1])
    l.new(next(o for o in mx.outputs if o.type == "RGBA"), b.inputs["Base Color"])
    bp = n.new("ShaderNodeBump"); bp.inputs["Strength"].default_value = .55; bp.inputs["Distance"].default_value = .006; l.new(k.outputs[0], bp.inputs["Height"]); l.new(bp.outputs[0], b.inputs["Normal"])
    return m
MAT = material()

def osso(nome, comp, r, pai=None, garra=False, cabeca=1.0):
    """osso ao longo do +Y local, com as duas pontas alargadas (côndilos)"""
    bm = bmesh.new(); A, S = 40, 20; an = []; sem = random.random() * 50
    for i in range(A + 1):
        t = i / A
        y = t * comp; w = r * 1.05                              # pontas arredondadas de tamanho fixo, haste mais fina no meio
        if garra: raio = r * (1.0 * (1 - t) ** .62 + .16 * math.exp(-((y - r * .6) / w) ** 2)) * math.sqrt(min(1, y / (r * .8) + .12)) + .0006
        else: raio = r * (.66 + .40 * cabeca * (math.exp(-((y - r * .8) / w) ** 2) + math.exp(-((comp - y - r * .8) / w) ** 2))) * math.sqrt(min(1, y / (r * .9) + .06) * min(1, (comp - y) / (r * .9) + .06))
        an.append([bm.verts.new((raio * math.cos(a) * 1.12, t * comp, raio * math.sin(a) * (.92 if t < .8 else 1 - .25 * abs(math.cos(a))) + (-1.9 * r * t * t if garra else 0))) for a in (6.28319 * j / S for j in range(S))])
    for i in range(A):
        for j in range(S): bm.faces.new((an[i][j], an[i][(j + 1) % S], an[i + 1][(j + 1) % S], an[i + 1][j]))
    bm.faces.new(an[0][::-1]); bm.faces.new(an[-1])
    for v in bm.verts:
        q = v.co * (1 / (r * 2.2)) + V((sem, 0, 0)); v.co += V((v.co.x, 0, v.co.z)).normalized() * r * .30 * noise.noise(q)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces); me = bpy.data.meshes.new(nome); bm.to_mesh(me); bm.free()
    for p in me.polygons: p.use_smooth = True
    o = bpy.data.objects.new(nome, me); me.materials.append(MAT); sc.collection.objects.link(o)
    if pai: o.parent = pai
    return o
def vazio(nome, pai=None, loc=(0, 0, 0)):
    o = bpy.data.objects.new(nome, None); sc.collection.objects.link(o); o.parent = pai; o.location = loc; o.rotation_mode = "XYZ"; return o

random.seed(4)
giro = vazio("giro"); braco = vazio("braco", giro)          # braço cresce em +Y local, girado para cima
COMP = .74
u = osso("ulna", COMP, .046, braco); u.location = (-.050, 0, 0); u.rotation_euler = (0, 0, -.035)
ra = osso("radio", COMP, .054, braco); ra.location = (.052, 0, .008); ra.rotation_euler = (0, 0, .025)
pulso = vazio("pulso", braco, (0, COMP + .01, 0))
for i in range(8):                                            # ossinhos do carpo
    c = osso("carpo", .066, .040, pulso); c.location = ((i % 4 - 1.5) * .040, .004 + (i // 4) * .042, (.006 if i % 2 else -.006)); c.rotation_euler = (0, random.random() * 3, (random.random() - .5) * .5)
DEDOS = []
for k, (x, ab, m, f) in enumerate([(-.066, .20, .165, (.105, .070, .085)), (-.024, .06, .190, (.130, .085, .095)), (.022, -.05, .195, (.140, .092, .100)), (.066, -.17, .180, (.125, .080, .092))]):
    b = vazio("meta", pulso, (x, .075, 0)); b.rotation_euler = (0, 0, ab); osso("metacarpo", m, .028, b); pai = b; y = m; js = []
    for j, c in enumerate(f):
        q = vazio("junta", pai, (0, y - .004, 0)); osso("falange", c, .0245 - j * .0025, q, garra=j == 2, cabeca=1.05); js.append(q); pai = q; y = c
    DEDOS.append((b, ab, js))
pb = vazio("polegar", pulso, (.070, .030, -.012)); osso("metaP", .125, .030, pb); p1 = vazio("p1", pb, (0, .122, 0)); osso("f1", .105, .026, p1); p2 = vazio("p2", p1, (0, .101, 0)); osso("f2", .095, .023, p2, garra=True)

def mis(a, b, t): t = max(0, min(1, t)); t = t * t * (3 - 2 * t); return a + (b - a) * t
def chave(tab, f):
    for (a, x), (b, y) in zip(tab, tab[1:]):
        if f <= b: return mis(x, y, (f - a) / (b - a))
    return tab[-1][1]
# altura do cotovelo, inclinação para o corpo, dobra do pulso, abertura e fechamento dos dedos
ALT = [(0, -1.22), (3, -.46), (5, -.20), (7, -.22), (9, -.36), (13, -1.25)]
INC = [(0, 2), (4, -8), (6, 12), (8, 40), (13, 34)]
PUL = [(0, 8), (4, -34), (6, -20), (8, 48), (13, 58)]
ABR = [(0, .2), (3, .5), (5, 1.75), (7, 1.5), (9, .8), (13, .6)]
FEC = [(0, 38), (3, 20), (5, 9), (6.5, 14), (8.5, 46), (13, 60)]
def pose(f, lado):
    tr = math.sin(f * 5.1 + lado) * 2.2
    braco.rotation_euler = (math.radians(90 - chave(INC, f) + tr), 0, math.radians(180)); braco.rotation_mode = "XYZ"
    braco.location = (0, 0, chave(ALT, f)); pulso.rotation_euler = (math.radians(chave(PUL, f)), math.radians(8 * math.sin(lado * 2.)), math.radians(6 * math.sin(f * 1.3 + lado)))
    ab, fe = chave(ABR, f), chave(FEC, f)
    for k, (b, a, js) in enumerate(DEDOS):
        b.rotation_euler = (math.radians(fe * .10), 0, a * (.75 + .5 * ab)); at = 1 + .16 * math.sin(k * 1.9 + f * .9 + lado)
        for j, q in enumerate(js): q.rotation_euler = (math.radians(fe * at * (1.0, 1.15, .75)[j]), 0, 0)
    pb.rotation_euler = (math.radians(12 + fe * .4), 0, -.55 - .30 * ab); p1.rotation_euler = (math.radians(fe * .55), 0, .12); p2.rotation_euler = (math.radians(fe * .7), 0, .1)

# chão que recorta (holdout), câmera e luz: brilho violeta de baixo, luz fria de cima
h = bpy.data.materials.new("furo"); h.use_nodes = True; nt = h.node_tree; o = next(x for x in nt.nodes if x.type == "OUTPUT_MATERIAL"); ho = nt.nodes.new("ShaderNodeHoldout"); nt.links.new(ho.outputs[0], o.inputs["Surface"])
bpy.ops.mesh.primitive_plane_add(size=12); ch = bpy.context.object; ch.data.materials.append(h); ch.visible_shadow = False; ch.visible_diffuse = False; ch.visible_glossy = False
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam")); sc.collection.objects.link(cam); sc.camera = cam; cam.data.type = "ORTHO"; cam.data.ortho_scale = METROS
el = math.radians(30); cam.location = V((0, -8 * math.cos(el), 8 * math.sin(el) + .43)); cam.rotation_euler = (math.radians(60), 0, 0)
def luz(tipo, en, cor, loc, tam=1):
    d = bpy.data.lights.new("l", tipo); d.energy = en; d.color = cor; q = bpy.data.objects.new("l", d); sc.collection.objects.link(q); q.location = loc; q.rotation_euler = (V((0, 0, .4)) - V(loc)).to_track_quat("-Z", "Y").to_euler()
    if tipo == "AREA": d.size = tam
luz("AREA", 150, (1, .93, .80), (-2.2, -2.4, 3.2), 1.0); luz("AREA", 70, (.55, .45, 1), (2.4, 2.2, 2.2), 1.2); luz("AREA", 7, (.62, .16, 1), (.5, -1.0, .06), .7); luz("AREA", 5, (.62, .16, 1), (-.4, .9, .06), .7)
w = bpy.data.worlds.new("w"); sc.world = w; w.use_nodes = True; bg = next(x for x in w.node_tree.nodes if x.type == "BACKGROUND"); bg.inputs[0].default_value = (.10, .08, .16, 1); bg.inputs[1].default_value = .5
sc.render.engine = "CYCLES"; sc.cycles.samples = 40; sc.cycles.use_denoising = True; sc.render.film_transparent = True; sc.render.resolution_x = sc.render.resolution_y = TAM; sc.view_settings.view_transform = "Standard"
try:
    pr = bpy.context.preferences.addons["cycles"].preferences
    for tp in ("OPTIX", "CUDA", "HIP", "ONEAPI"):
        try: pr.compute_device_type = tp
        except TypeError: continue
        pr.get_devices()
        if any(d.type == tp for d in pr.devices):
            for d in pr.devices: d.use = d.type == tp
            sc.cycles.device = "GPU"; print("PLACA", tp); break
except Exception as e: print("sem placa", e)
sc.render.use_persistent_data = True; sc.render.image_settings.file_format = "PNG"; sc.render.image_settings.color_mode = "RGBA"
for lado in LADOS:
    # lado = de onde a mão sai em volta do corpo (0 = direita da tela, sentido anti-horário no chão); ela se inclina para o centro
    giro.rotation_euler = (0, 0, math.radians(lado * 45 - 90))
    for f in range(N):
        pose(f, lado); sc.render.filepath = os.path.join(SAIDA, "m%d_%02d.png" % (lado, f)); bpy.ops.render.render(write_still=True)
print("FEITO")
