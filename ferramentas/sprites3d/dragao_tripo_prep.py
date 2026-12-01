# Prepara o dragão do Tripo (.glb com textura) para dragao.py: junta as malhas, põe os pés em z=0,
# altura 2, olhando para -Y, salva o .blend e fotos (cima, lado, frente) com grade para conferir.
# uso: blender -b --factory-startup --python dragao_tripo_prep.py -- <dragao.glb> <saida.blend> <prefixo>
import bpy, sys, math
import numpy as np
from mathutils import Matrix, Vector

args = sys.argv[sys.argv.index("--") + 1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=args[0])
bpy.context.view_layer.update()
malhas = [o for o in bpy.data.objects if o.type == "MESH" and not o.name.startswith("Icosphere")]
for o in malhas:
    m = o.matrix_world.copy()
    o.data = o.data.copy()
    o.data.transform(m)
    o.parent = None
    o.matrix_world = Matrix()
if len(malhas) > 1:
    with bpy.context.temp_override(active_object=malhas[0], selected_editable_objects=malhas):
        bpy.ops.object.join()
o = malhas[0]
for x in list(bpy.data.objects):
    if x != o:
        bpy.data.objects.remove(x)
o.name = "Dragao"
o["tripo"] = 1
me = o.data
me.transform(Matrix.Rotation(-math.pi / 2, 4, "Z"))  # o serviço entrega olhando para +X
co = np.zeros(len(me.vertices) * 3)
me.vertices.foreach_get("co", co)
co = co.reshape(-1, 3)
mn, mx = co.min(0), co.max(0)
s = 2.0 / (mx[2] - mn[2])
pes = co[co[:, 2] < mn[2] + (mx[2] - mn[2]) * 0.08]
centro = np.array([(mn[0] + mx[0]) / 2, pes[:, 1].mean(), mn[2]])
co = (co - centro) * s
me.vertices.foreach_set("co", co.ravel())
me.update()
bpy.ops.file.pack_all()
bpy.ops.wm.save_as_mainfile(filepath=args[1])
print("VERTS", len(co), "BBOX", co.min(0).round(2), co.max(0).round(2))

sc = bpy.context.scene
sc.render.engine = "CYCLES"
sc.cycles.samples = 16
sc.render.resolution_x = 800
sc.render.resolution_y = 800
sc.view_settings.view_transform = "Standard"
cd = bpy.data.cameras.new("c")
cd.type = "ORTHO"
cd.ortho_scale = 4.0
cam = bpy.data.objects.new("c", cd)
sc.collection.objects.link(cam)
sc.camera = cam
w = bpy.data.worlds.new("w")
w.use_nodes = True
bg = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND")
bg.inputs[0].default_value = (0.6, 0.65, 0.6, 1)
bg.inputs[1].default_value = 1.0
sc.world = w


def barra(a, b, cor):
    cu = bpy.data.curves.new("g", "CURVE")
    cu.dimensions = "3D"
    cu.bevel_depth = 0.003
    sp = cu.splines.new("POLY")
    sp.points.add(1)
    sp.points[0].co = (*a, 1)
    sp.points[1].co = (*b, 1)
    m = bpy.data.materials.new("g")
    m.use_nodes = True
    n = m.node_tree.nodes
    e = n.new("ShaderNodeEmission")
    e.inputs[0].default_value = cor
    m.node_tree.links.new(e.outputs[0], next(x for x in n if x.type == "OUTPUT_MATERIAL").inputs[0])
    cu.materials.append(m)
    ob = bpy.data.objects.new("g", cu)
    sc.collection.objects.link(ob)
    return ob


# grade de 0,5 em 0,5 (eixo central em amarelo) no plano de cada vista
for nome, pos, plano in (("cima", (0, 0, 8), (0, 1)), ("lado", (8, 0, 1), (1, 2)), ("frente", (0, -8, 1), (0, 2))):
    linhas = []
    for eixo in plano:
        outro = plano[1] if eixo == plano[0] else plano[0]
        for k in range(-4, 5):
            a, b = [0, 0, 0], [0, 0, 0]
            a[eixo] = b[eixo] = k * 0.5
            a[outro], b[outro] = -2, 2
            fundo = 3 - plano[0] - plano[1]
            a[fundo] = b[fundo] = {"cima": -0.05, "lado": -2.0, "frente": 2.0}[nome]
            linhas.append(barra(a, b, (1, 0.8, 0, 1) if k == 0 else (0.1, 0.1, 0.1, 1)))
    cam.location = pos
    alvo = Vector((0, 0, 1 if nome != "cima" else 0))
    d = alvo - cam.location
    cam.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()
    sc.render.filepath = args[2] + "_" + nome + ".png"
    bpy.ops.render.render(write_still=True)
    for ob in linhas:
        bpy.data.objects.remove(ob)
