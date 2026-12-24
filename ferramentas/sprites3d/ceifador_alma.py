# Caveiras das almas soltas pela lanterna: a caveira do Ceifador, de boca aberta, em 8 direções. uso: blender -b --factory-startup --python ceifador_alma.py -- <saida> <caveira.npz>
import bpy, sys, os, math, numpy as np
from mathutils import Matrix, Vector as V
O, C = sys.argv[sys.argv.index("--") + 1:][:2]; os.makedirs(O, exist_ok=True); C = np.load(C); bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene
v = C["v"].astype(float); q = v[:, 2] < -.0845; q &= v[:, 1] < .02; k = np.clip((-.0845 - v[:, 2]) / .004, 0, 1) * q; a = math.radians(24); y0, z0 = .0, -.040                                  # abre a mandíbula
y, z = v[:, 1] - y0, v[:, 2] - z0; v[:, 1] += k * (y * math.cos(a) - z * math.sin(a) - y); v[:, 2] += k * (y * math.sin(a) + z * math.cos(a) - z)
me = bpy.data.meshes.new("c"); me.from_pydata(v.tolist(), [], C["f"].tolist()); me.polygons.foreach_set("use_smooth", [True] * len(me.polygons)); o = bpy.data.objects.new("c", me); sc.collection.objects.link(o)
m = bpy.data.materials.new("m"); m.use_nodes = True; t = m.node_tree; b = next(n for n in t.nodes if n.type == "BSDF_PRINCIPLED"); ao = t.nodes.new("ShaderNodeAmbientOcclusion"); ao.inputs["Distance"].default_value = .06; p = t.nodes.new("ShaderNodeMath"); p.operation = "POWER"; p.inputs[1].default_value = 2.; t.links.new(ao.outputs["AO"], p.inputs[0]); t.links.new(p.outputs[0], b.inputs["Base Color"]); me.materials.append(m)
cd = bpy.data.cameras.new("c"); cd.type = "ORTHO"; cd.ortho_scale = .34; c = bpy.data.objects.new("cam", cd); sc.collection.objects.link(c); sc.camera = c; e = math.radians(30); c.location = (0, -4 * math.cos(e), 4 * math.sin(e) - .02); c.rotation_euler = (math.radians(60), 0, 0)
for en, r in ((3.2, (50, 0, -45)), (2.5, (60, 0, 150)), (.7, (75, 0, 30))): l = bpy.data.lights.new("l", "SUN"); l.energy = en; x = bpy.data.objects.new("l", l); x.rotation_euler = [math.radians(i) for i in r]; sc.collection.objects.link(x)
sc.render.engine = "CYCLES"; sc.cycles.samples = 24; sc.render.film_transparent = True; sc.render.resolution_x = sc.render.resolution_y = 128; sc.view_settings.view_transform = "Standard"; sc.render.image_settings.file_format = "PNG"; sc.render.image_settings.color_mode = "RGBA"
for d in range(8): a = d * math.pi / 4; o.rotation_euler = (math.radians(-6), 0, math.atan2(-math.sin(a) * 2, math.cos(a)) + math.pi / 2); sc.render.filepath = os.path.join(O, "alma_%d.png" % d); bpy.ops.render.render(write_still=True)
print("FEITO")
