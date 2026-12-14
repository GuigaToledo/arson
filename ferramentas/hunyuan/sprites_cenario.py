"""Peças de cenário feitas com modelos gratuitos (Poly Haven CC0), na câmera isométrica do jogo.
blender -b --factory-startup --python sprites_cenario.py -- <pasta_polyhaven> <saida>
Gera <peça>.png (grande, com transparência) e <peça>.json com o pixel do ponto de apoio."""
import bpy, sys, math, os, json
from mathutils import Vector, Matrix
from bpy_extras.object_utils import world_to_camera_view

PH, SAIDA = sys.argv[sys.argv.index("--") + 1:]
RES = 1024
AZ, EL = math.radians(45), math.radians(30)


def limpo():
    bpy.ops.wm.read_factory_settings(use_empty=True)


def importar(nome):
    antes = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(PH, nome, nome + ".gltf"))
    novos = [o for o in bpy.data.objects if o not in antes]
    raiz = bpy.data.objects.new(nome + "_raiz", None)
    bpy.context.scene.collection.objects.link(raiz)
    for o in novos:
        if o.parent is None:
            o.parent = raiz
    bpy.context.view_layer.update()
    return raiz, [o for o in novos if o.type == "MESH"]


def caixa(meshes):
    pts = [o.matrix_world @ Vector(c) for o in meshes for c in o.bound_box]
    return (Vector([min(p[i] for p in pts) for i in range(3)]), Vector([max(p[i] for p in pts) for i in range(3)]))


def apoiar(raiz, meshes, altura, giro=0.0, z=0.0):
    """Escala para a altura pedida (metros) e põe a base no chão, centrada na origem."""
    lo, hi = caixa(meshes)
    k = altura / (hi.z - lo.z)
    raiz.scale = (k, k, k)
    raiz.rotation_euler = (0, 0, giro)
    bpy.context.view_layer.update()
    lo, hi = caixa(meshes)
    raiz.location = Vector((-(lo.x + hi.x) / 2, -(lo.y + hi.y) / 2, z - lo.z))
    bpy.context.view_layer.update()


def material(nome, cor, rug=0.9, emite=0.0):
    m = bpy.data.materials.new(nome)
    m.use_nodes = True
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = (*cor, 1)
    b.inputs["Roughness"].default_value = rug
    if emite:
        b.inputs["Emission Color"].default_value = (*cor, 1)
        b.inputs["Emission Strength"].default_value = emite
    return m


def bloco(centro, tam, mat, chanfro=0.03):
    bpy.ops.mesh.primitive_cube_add(location=centro)
    o = bpy.context.object
    o.scale = (tam[0] / 2, tam[1] / 2, tam[2] / 2)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    if chanfro:
        m = o.modifiers.new("c", "BEVEL")
        m.width = chanfro
        m.segments = 2
    o.data.materials.append(mat)
    return o


def renderizar(nome, ganho=1.0):
    sc = bpy.context.scene
    bpy.context.view_layer.update()
    meshes = [o for o in sc.objects if o.type == "MESH"]
    lo, hi = caixa(meshes)
    sc.render.engine = "CYCLES"
    sc.cycles.samples = 48
    sc.render.film_transparent = True
    sc.render.resolution_x = sc.render.resolution_y = RES
    sc.view_settings.view_transform = "Standard"
    mundo = bpy.data.worlds.new("m")
    sc.world = mundo
    mundo.use_nodes = True
    f = next(n for n in mundo.node_tree.nodes if n.type == "BACKGROUND")
    f.inputs["Color"].default_value = (0.55, 0.57, 0.65, 1)
    f.inputs["Strength"].default_value = 0.6 * ganho
    sol = bpy.data.objects.new("sol", bpy.data.lights.new("sol", "SUN"))
    sol.data.energy = 2.4 * ganho
    sol.rotation_euler = (math.radians(48), 0, math.radians(-25))
    sc.collection.objects.link(sol)
    cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
    cam.data.type = "ORTHO"
    cam.data.ortho_scale = (hi - lo).length * 1.05
    sc.collection.objects.link(cam)
    sc.camera = cam
    d = Vector((math.sin(AZ) * math.cos(EL), -math.cos(AZ) * math.cos(EL), math.sin(EL)))
    cam.location = (lo + hi) / 2 + d * 20
    cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
    bpy.context.view_layer.update()
    sc.render.filepath = os.path.join(SAIDA, nome + ".png")
    bpy.ops.render.render(write_still=True)
    p = world_to_camera_view(sc, cam, Vector((0, 0, 0)))
    json.dump({"apoio": [p.x * RES, (1 - p.y) * RES]}, open(os.path.join(SAIDA, nome + ".json"), "w"))
    print("PRONTO", nome)


# rochedos: o pedregulho em dois giros, alongado para cima como as colunas de rocha do jogo
for nome, giro, alt in [("rochedo", 0.0, 1.55), ("rochedo2", math.radians(110), 1.05)]:
    limpo()
    raiz, ms = importar("boulder_01")
    apoiar(raiz, ms, 1.0, giro)
    alto = bpy.data.objects.new("alto", None)
    bpy.context.scene.collection.objects.link(alto)
    alto.scale = (1, 1, alt)
    raiz.parent = alto
    renderizar(nome, 0.85)

# estátua sobre pedestal de pedra
limpo()
pedra = material("pedra", (0.09, 0.085, 0.08))
bloco((0, 0, 0.09), (1.5, 1.5, 0.18), pedra)
bloco((0, 0, 0.27), (1.2, 1.2, 0.18), pedra)
bloco((0, 0, 0.55), (0.95, 0.95, 0.38), pedra)
raiz, ms = importar("gothic_statue")
apoiar(raiz, ms, 1.9, math.radians(45), 0.74)
lo, hi = caixa(ms)
if hi.x - lo.x > 1.2:
    k = 1.2 / (hi.x - lo.x)
    raiz.scale = raiz.scale * k
    bpy.context.view_layer.update()
    lo, hi = caixa(ms)
    raiz.location += Vector((-(lo.x + hi.x) / 2, -(lo.y + hi.y) / 2, 0.74 - lo.z))
renderizar("estatua", 1.1)

# poste com a lanterna pendurada para a direita da tela
limpo()
madeira = material("madeira", (0.035, 0.022, 0.014))
ferro = material("ferro", (0.02, 0.02, 0.022), 0.5)
direita = Vector((math.cos(AZ), math.sin(AZ), 0))
bloco((0, 0, 1.55), (0.2, 0.2, 3.1), madeira, 0.02)
braco = bloco(tuple(direita * 0.32 + Vector((0, 0, 2.95))), (0.78, 0.1, 0.1), madeira, 0.015)
braco.rotation_euler = (0, 0, AZ)
raiz, ms = importar("Lantern_01")
apoiar(raiz, ms, 1.05)
lo, hi = caixa(ms)
alvo = direita * 0.62 + Vector((0, 0, 2.9 - (hi.z - lo.z)))
raiz.location += alvo
bpy.context.view_layer.update()
chama = material("chama", (1.0, 0.5, 0.12), 1.0, 7.0)
lo, hi = caixa(ms)
bpy.ops.mesh.primitive_uv_sphere_add(radius=0.1, location=((lo.x + hi.x) / 2, (lo.y + hi.y) / 2, lo.z + (hi.z - lo.z) * 0.34))
bpy.context.object.scale = (1, 1, 1.5)
bpy.context.object.data.materials.append(chama)
# o vidro da lanterna fica transparente para a chama aparecer
for o in ms:
    for s in o.material_slots:
        if s.material and "glass" in s.material.name.lower():
            v = material("vidro", (1.0, 0.62, 0.25), 0.2, 2.2)
            s.material = v
renderizar("lampiao", 1.0)
