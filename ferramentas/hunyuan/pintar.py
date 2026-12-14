"""Pinta a malha branca do Hunyuan projetando a foto de referência pela frente e renderiza
na câmera isométrica do jogo (2:1).  blender -b --factory-startup --python pintar.py -- <glb> <foto> <saida_dir>"""
import bpy, sys, math, os
import numpy as np
from mathutils import Vector

glb, foto, saida = sys.argv[sys.argv.index("--") + 1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=glb)
objs = [o for o in bpy.context.scene.objects if o.type == "MESH"]
obj = objs[0]
for o in objs:
    o.select_set(True)
bpy.context.view_layer.objects.active = obj
if len(objs) > 1:
    bpy.ops.object.join()
bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
m = obj.modifiers.new("leve", "DECIMATE")
m.ratio = min(1.0, 60000 / max(1, len(obj.data.polygons)))
bpy.ops.object.modifier_apply(modifier="leve")

co = np.array([v.co for v in obj.data.vertices])
lo, hi = co.min(0), co.max(0)
print("CAIXA", (hi - lo).round(3), "polys", len(obj.data.polygons))

# recorte da foto: só onde há objeto (o fundo é branco)
img = bpy.data.images.load(foto)
W, H = img.size
px = np.array(img.pixels[:]).reshape(H, W, 4)
cheio = (px[:, :, 3] > 0.5) & (px[:, :, :3].min(axis=2) < 0.93)
cols, lins = np.where(cheio.sum(0) > H * 0.02)[0], np.where(cheio.sum(1) > W * 0.02)[0]
u0, u1, v0, v1 = cols[0] / W, (cols[-1] + 1) / W, lins[0] / H, (lins[-1] + 1) / H

# frente = -Y no Blender (glTF importado): projeta X -> u, Z -> v
uv = obj.data.uv_layers.new(name="foto")
for poly in obj.data.polygons:
    for li in poly.loop_indices:
        p = obj.data.vertices[obj.data.loops[li].vertex_index].co
        a = (p.x - lo[0]) / (hi[0] - lo[0])
        b = (p.z - lo[2]) / (hi[2] - lo[2])
        uv.data[li].uv = (u0 + a * (u1 - u0), v0 + b * (v1 - v0))
obj.data.uv_layers.active = uv

mat = bpy.data.materials.new("foto")
mat.use_nodes = True
nt = mat.node_tree
bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
tex = nt.nodes.new("ShaderNodeTexImage")
tex.image = img
mapa = nt.nodes.new("ShaderNodeUVMap")
mapa.uv_map = "foto"
nt.links.new(mapa.outputs["UV"], tex.inputs["Vector"])
nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
bsdf.inputs["Roughness"].default_value = 0.85

# laterais, topo e costas: pedra recortada da própria foto, repetida em coordenadas do mundo
ped = nt.nodes.new("ShaderNodeTexImage")
bloco = px[int(H * (v0 + (v1 - v0) * 0.10)):int(H * (v0 + (v1 - v0) * 0.34)), int(W * (u0 + (u1 - u0) * 0.04)):int(W * (u0 + (u1 - u0) * 0.14))]
pi = bpy.data.images.new("pedra", bloco.shape[1], bloco.shape[0], alpha=True)
pi.pixels = bloco.astype(np.float32).ravel()
pi.pack()
ped.image = pi
ped.projection = "BOX"
ped.projection_blend = 0.25
geo = nt.nodes.new("ShaderNodeNewGeometry")
esc = nt.nodes.new("ShaderNodeVectorMath")
esc.operation = "SCALE"
esc.inputs["Scale"].default_value = 2.6
nt.links.new(geo.outputs["Position"], esc.inputs[0])
nt.links.new(esc.outputs[0], ped.inputs["Vector"])
sep = nt.nodes.new("ShaderNodeSeparateXYZ")
nt.links.new(geo.outputs["True Normal"], sep.inputs[0])
frente = nt.nodes.new("ShaderNodeMapRange")
frente.inputs["From Min"].default_value = -0.35
frente.inputs["From Max"].default_value = -0.65
nt.links.new(sep.outputs["Y"], frente.inputs["Value"])
mix = nt.nodes.new("ShaderNodeMixRGB")
nt.links.new(frente.outputs["Result"], mix.inputs["Fac"])
nt.links.new(ped.outputs["Color"], mix.inputs["Color1"])
nt.links.new(tex.outputs["Color"], mix.inputs["Color2"])
tom = nt.nodes.new("ShaderNodeHueSaturation")
tom.inputs["Value"].default_value = 0.68
tom.inputs["Saturation"].default_value = 0.85
nt.links.new(mix.outputs["Color"], tom.inputs["Color"])
nt.links.new(tom.outputs["Color"], bsdf.inputs["Base Color"])
obj.data.materials.clear()
obj.data.materials.append(mat)

sc = bpy.context.scene
sc.render.engine = "CYCLES"
sc.cycles.samples = 32
sc.render.film_transparent = True
sc.render.resolution_x = sc.render.resolution_y = 768
sc.view_settings.view_transform = "Standard"
mundo = bpy.data.worlds.new("m")
sc.world = mundo
mundo.use_nodes = True
fundo = next(n for n in mundo.node_tree.nodes if n.type == "BACKGROUND")
fundo.inputs["Color"].default_value = (0.55, 0.57, 0.65, 1)
fundo.inputs["Strength"].default_value = 0.75
sol = bpy.data.objects.new("sol", bpy.data.lights.new("sol", "SUN"))
sol.data.energy = 2.5
sol.rotation_euler = (math.radians(48), 0, math.radians(-25))
sc.collection.objects.link(sol)

centro = Vector((lo + hi) / 2)
cam = bpy.data.objects.new("cam", bpy.data.cameras.new("cam"))
cam.data.type = "ORTHO"
cam.data.ortho_scale = float(np.linalg.norm(hi - lo)) * 1.02
sc.collection.objects.link(cam)
sc.camera = cam
for nome, elev, azim in [("frente", 0, 0), ("iso_x", 30, 45), ("iso_y", 30, -45)]:
    e, a = math.radians(elev), math.radians(azim)
    d = Vector((math.sin(a) * math.cos(e), -math.cos(a) * math.cos(e), math.sin(e)))
    cam.location = centro + d * 10
    cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
    sc.render.filepath = os.path.join(saida, nome + ".png")
    bpy.ops.render.render(write_still=True)
    print("PRONTO", nome)
