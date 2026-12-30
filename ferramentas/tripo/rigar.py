# Põe o esqueleto humanoide dos summons num modelo sem ossos (Hunyuan 3D).
# As juntas são marcadas numa foto de frente (pixels de uma imagem 1000x520, como a que
# "--foto" gera): os ossos vão para esses pontos e o peso é calculado numa cópia simplificada
# da malha e passado para a original.
# uso: blender -b --factory-startup --python rigar.py -- <modelo.glb> <doador_rig.glb> <juntas.json> <saida.glb>
#      blender -b --factory-startup --python rigar.py -- <modelo.glb> --foto <saida.png>
import bpy, sys, json, os
import numpy as np
from mathutils import Vector

a = sys.argv[sys.argv.index("--") + 1:]
LARG, ALT = 1000, 520


def importar(arq):
    antes = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=arq)
    return [o for o in bpy.data.objects if o not in antes]


def caixa(meshes):
    cs = [m.matrix_world @ Vector(c) for m in meshes for c in m.bound_box]
    lo = Vector([min(c[i] for c in cs) for i in range(3)])
    hi = Vector([max(c[i] for c in cs) for i in range(3)])
    return lo, hi


bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
malhas = [o for o in importar(a[0]) if o.type == "MESH"]
for m in malhas:
    m.select_set(True)
bpy.context.view_layer.objects.active = malhas[0]
if len(malhas) > 1:
    bpy.ops.object.join()
corpo = malhas[0]
bpy.ops.object.select_all(action="DESELECT")
corpo.select_set(True)
bpy.context.view_layer.objects.active = corpo
bpy.ops.object.parent_clear(type="CLEAR_KEEP_TRANSFORM")
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
lo, hi = caixa([corpo])
centro = (lo + hi) / 2
escala = max(hi.x - lo.x, hi.z - lo.z) * 1.15 * 1.9
ppm = LARG / escala

if a[1] == "--foto":
    sc.render.engine = "BLENDER_WORKBENCH"
    sc.display.shading.light = "STUDIO"
    sc.display.shading.color_type = "TEXTURE"
    sc.render.resolution_x, sc.render.resolution_y = LARG, ALT
    cd = bpy.data.cameras.new("c")
    cd.type = "ORTHO"
    cd.ortho_scale = escala
    cam = bpy.data.objects.new("c", cd)
    sc.collection.objects.link(cam)
    sc.camera = cam
    cam.location = centro + Vector((0, -10, 0))
    cam.rotation_euler = Vector((0, 1, 0)).to_track_quat("-Z", "Y").to_euler()
    sc.render.filepath = __import__("os").path.abspath(a[2])
    bpy.ops.render.render(write_still=True)
    print("FOTO", a[2])
    sys.exit(0)

juntas = json.load(open(a[2], encoding="utf-8"))
co = np.empty(len(corpo.data.vertices) * 3)
corpo.data.vertices.foreach_get("co", co)
co = co.reshape(-1, 3)


def ponto(nome):
    """pixel da foto -> ponto no meio da espessura do corpo naquele lugar"""
    px, py = juntas["pontos"][nome]
    x = (px - LARG / 2) / ppm + centro.x
    z = (ALT / 2 - py) / ppm + centro.z
    raio = 0.035
    perto = co[((co[:, 0] - x) ** 2 + (co[:, 2] - z) ** 2) < raio ** 2]
    while len(perto) < 8 and raio < 0.3:
        raio *= 1.5
        perto = co[((co[:, 0] - x) ** 2 + (co[:, 2] - z) ** 2) < raio ** 2]
    y = float((perto[:, 1].min() + perto[:, 1].max()) / 2) if len(perto) else centro.y
    return Vector((x, y, z))


P = {n: ponto(n) for n in juntas["pontos"]}
for s in ("L_", "R_"):
    # a ponta do pé vai para a frente do tornozelo
    ped = co[(np.abs(co[:, 0] - P[s + "Foot"].x) < 0.07) & (co[:, 2] < lo.z + 0.07)]
    frente = float(ped[:, 1].min()) if len(ped) else P[s + "Foot"].y - 0.1
    P[s + "Foot"].z = max(P[s + "Foot"].z, lo.z + 0.07)
    P[s + "ToeBase"] = Vector((P[s + "ToeBase"].x, frente + 0.03, lo.z + 0.025))

doador = importar(a[1])
arm = next(o for o in doador if o.type == "ARMATURE")
for o in doador:
    if o.type == "MESH":
        bpy.data.objects.remove(o)
bpy.context.view_layer.update()
# junta tudo no mundo, sem transformações no objeto
bpy.ops.object.select_all(action="DESELECT")
arm.select_set(True)
bpy.context.view_layer.objects.active = arm
bpy.ops.object.parent_clear(type="CLEAR_KEEP_TRANSFORM")
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
antigo = {b.name: (b.head_local.copy(), b.tail_local.copy()) for b in arm.data.bones}


def meio(a_, b_, k):
    return a_.lerp(b_, k)


novo = {"Root": Vector((centro.x, P["Hip"].y, lo.z)), "Hip": P["Hip"], "Pelvis": P["Hip"], "Waist": P["Waist"],
        "Spine01": P["Spine01"], "Spine02": P["Spine02"], "NeckTwist01": P["Neck"], "NeckTwist02": meio(P["Neck"], P["Head"], 0.5),
        "Head": P["Head"]}
for s in ("L_", "R_"):
    om, co_, mao = P[s + "Upperarm"], P[s + "Forearm"], P[s + "Hand"]
    novo.update({s + "Clavicle": meio(P["Spine02"], om, 0.25), s + "Upperarm": om, s + "Forearm": co_, s + "Hand": mao,
                 s + "UpperarmTwist01": meio(om, co_, 0.33), s + "UpperarmTwist02": meio(om, co_, 0.66),
                 s + "ForearmTwist01": meio(co_, mao, 0.33), s + "ForearmTwist02": meio(co_, mao, 0.66)})
    cx, jo, pe = P[s + "Thigh"], P[s + "Calf"], P[s + "Foot"]
    novo.update({s + "Thigh": cx, s + "Calf": jo, s + "Foot": pe, s + "ToeBase": P[s + "ToeBase"],
                 s + "ThighTwist01": meio(cx, jo, 0.33), s + "ThighTwist02": meio(cx, jo, 0.66),
                 s + "CalfTwist01": meio(jo, pe, 0.33), s + "CalfTwist02": meio(jo, pe, 0.66)})
# para onde aponta a ponta de cada osso
alvo = {"Root": "Hip", "Hip": "Waist", "Pelvis": "Waist", "Waist": "Spine01", "Spine01": "Spine02", "Spine02": "NeckTwist01",
        "NeckTwist01": "NeckTwist02", "NeckTwist02": "Head"}
for s in ("L_", "R_"):
    alvo.update({s + "Clavicle": s + "Upperarm", s + "Upperarm": s + "Forearm", s + "Forearm": s + "Hand",
                 s + "Thigh": s + "Calf", s + "Calf": s + "Foot", s + "Foot": s + "ToeBase"})
    for base, fim in (("Upperarm", "Forearm"), ("Forearm", "Hand"), ("Thigh", "Calf"), ("Calf", "Foot")):
        alvo[s + base + "Twist01"] = s + base + "Twist02"
        alvo[s + base + "Twist02"] = s + fim

bpy.ops.object.mode_set(mode="EDIT")
eb = arm.data.edit_bones
for b in eb:
    b.use_connect = False
for b in eb:
    if b.name not in novo:
        raise RuntimeError("osso sem lugar: " + b.name)
    h = novo[b.name]
    if b.name in alvo:
        t = novo[alvo[b.name]]
    elif b.name == "Head":
        t = h + Vector((0, 0, 0.14))
    elif b.name.endswith("Hand"):
        s = b.name[:2]
        t = h + (h - novo[s + "Forearm"]).normalized() * 0.09
    else:  # pontas dos pés
        t = h + Vector((0, -0.07, 0))
    if (t - h).length < 0.01:
        t = h + Vector((0, 0, 0.02))
    b.head, b.tail = h, t
bpy.ops.object.mode_set(mode="OBJECT")

# pesos numa cópia simples (a malha da IA tem buracos que atrapalham o cálculo) e transferência
proxy = corpo.copy()
proxy.data = corpo.data.copy()
sc.collection.objects.link(proxy)
bpy.ops.object.select_all(action="DESELECT")
proxy.select_set(True)
bpy.context.view_layer.objects.active = proxy
proxy.data.remesh_voxel_size = (hi.z - lo.z) * 0.011
bpy.ops.object.voxel_remesh()
# o osso raiz e o do quadril duplicado não deformam
for n in ("Root", "Hip"):
    arm.data.bones[n].use_deform = False
bpy.ops.object.select_all(action="DESELECT")
proxy.select_set(True)
arm.select_set(True)
bpy.context.view_layer.objects.active = arm
bpy.ops.object.parent_set(type="ARMATURE_AUTO")
sem = sum(1 for v in proxy.data.vertices if sum(g.weight for g in v.groups) < 0.01)
print("PROXY vertices", len(proxy.data.vertices), "sem peso", sem)
corpo.vertex_groups.clear()
for g in proxy.vertex_groups:
    corpo.vertex_groups.new(name=g.name)
m = corpo.modifiers.new("peso", "DATA_TRANSFER")
m.object = proxy
m.use_vert_data = True
m.data_types_verts = {"VGROUP_WEIGHTS"}
m.vert_mapping = "POLYINTERP_NEAREST"
m.layers_vgroup_select_src = "ALL"
m.layers_vgroup_select_dst = "NAME"
bpy.ops.object.select_all(action="DESELECT")
corpo.select_set(True)
bpy.context.view_layer.objects.active = corpo
bpy.ops.object.modifier_apply(modifier=m.name)
sem = [v.index for v in corpo.data.vertices if sum(g.weight for g in v.groups) < 0.01]
if sem:
    # ponta solta (garra, espinho) copia o peso do ponto mais próximo que tem osso
    from mathutils.kdtree import KDTree
    fora = set(sem)
    kd = KDTree(len(corpo.data.vertices))
    for v in corpo.data.vertices:
        if v.index not in fora:
            kd.insert(v.co, v.index)
    kd.balance()
    for i in sem:
        j = kd.find(corpo.data.vertices[i].co)[1]
        for g in [(g.group, g.weight) for g in corpo.data.vertices[j].groups]:
            corpo.vertex_groups[g[0]].add([i], g[1], "REPLACE")
print("CORPO sem peso", len(sem), "de", len(corpo.data.vertices))
bpy.data.objects.remove(proxy)
# peças duras (espada na cintura etc.): o que cai dentro do polígono (pixels da foto) segue um só osso
for r in juntas.get("rigidos", []):
    pol = r["poligono"]
    px = co[:, 0] * ppm - centro.x * ppm + LARG / 2
    py = ALT / 2 - (co[:, 2] - centro.z) * ppm
    dentro = np.zeros(len(co), bool)
    for (x1, y1), (x2, y2) in zip(pol, pol[1:] + pol[:1]):
        if y1 != y2:
            dentro ^= ((y1 > py) != (y2 > py)) & (px < (x2 - x1) * (py - y1) / (y2 - y1) + x1)
    ids = [int(i) for i in np.nonzero(dentro)[0]]
    for g in corpo.vertex_groups:
        g.remove(ids)
    corpo.vertex_groups.get(r["osso"]).add(ids, 1.0, "REPLACE")
    print("RIGIDO", r["osso"], len(ids))
# asas e cauda: [osso, h0, h1, x0, x1, fundo] (frações da altura; fundo = profundidade, frente positiva). O que fica atrás do fundo segue só esse osso, com passagem macia
for osso, h0, h1, x0, x1, fu in juntas.get("presas", []):
    al = co[:, 2].max() - co[:, 2].min()
    hh = (co[:, 2] - co[:, 2].min()) / al
    xx = (co[:, 0] - (co[:, 0].min() + co[:, 0].max()) / 2) / al
    # osso de um lado só (mão): vale o lado em que ele está; os do meio valem para os dois
    xx = xx * (1 if P[osso].x > (co[:, 0].min() + co[:, 0].max()) / 2 else -1) if osso[:2] in ("L_", "R_") else np.abs(xx)
    w = np.clip((fu + co[:, 1] / al) / 0.03 + 0.5, 0, 1) * np.clip((hh - h0) / 0.03, 0, 1) * np.clip((h1 - hh) / 0.03, 0, 1) * np.clip((xx - x0) / 0.02 + 0.5, 0, 1) * np.clip((x1 - xx) / 0.02 + 0.5, 0, 1)
    alvo_g = corpo.vertex_groups.get(osso)
    vs = corpo.data.vertices
    ids = np.nonzero(w > 0.01)[0]
    for i in ids:
        k = float(w[i]); tem = False
        for g in vs[int(i)].groups:
            g.weight *= 1 - k
            if g.group == alvo_g.index:
                g.weight += k; tem = True
        if not tem:
            alvo_g.add([int(i)], k, "REPLACE")
    print("PRESA", osso, len(ids))
md = corpo.modifiers.new("osso", "ARMATURE")
md.object = arm
corpo.parent = arm
# texturas menores bastam para as imagens do jogo
for im in bpy.data.images:
    if im.size[0] > 2048:
        im.scale(2048, 2048)
bpy.ops.object.select_all(action="DESELECT")
corpo.select_set(True)
arm.select_set(True)
bpy.ops.export_scene.gltf(filepath=a[3], export_format="GLB", use_selection=True, export_animations=False)
print("RIGADO", a[3])
