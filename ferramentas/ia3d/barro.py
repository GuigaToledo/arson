import bpy,sys,math,numpy as np
from mathutils import Vector
A=sys.argv[sys.argv.index('--')+1:]; bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=A[0]); s=bpy.context.scene; bpy.context.view_layer.update(); o=[x for x in bpy.data.objects if x.type=='MESH'][0]
co=np.array([o.matrix_world@v.co for v in o.data.vertices]); lo,hi=co.min(0),co.max(0); f=float(A[2]); al=float(hi[2]-lo[2])*(1-f); C=Vector(((lo[0]+hi[0])/2,(lo[1]+hi[1])/2,hi[2]-al/2))
m=bpy.data.materials.new('b'); m.use_nodes=True; m.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value=(.5,.46,.42,1); o.data.materials.clear(); o.data.materials.append(m)
for g in o.data.polygons: g.use_smooth=True
s.render.engine='CYCLES'; s.cycles.device='CPU'; s.cycles.samples=16; s.render.threads_mode='FIXED'; s.render.threads=6; w=bpy.data.worlds.new('w'); s.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[1].default_value=.35
c=bpy.data.objects.new('c',bpy.data.cameras.new('c')); c.data.type='ORTHO'; c.data.ortho_scale=al*1.1; s.collection.objects.link(c); s.camera=c; s.render.resolution_x=s.render.resolution_y=640
q=bpy.data.objects.new('l',bpy.data.lights.new('l','SUN')); q.data.energy=3; q.rotation_euler=(.9,0,-.7); s.collection.objects.link(q)
import os
CO=bool(os.environ.get("COSTAS")); q.rotation_euler=(.9,0,-.7+(math.pi if CO else 0))
for i,(el,az) in enumerate(((0,180),(20,135),(5,90)) if CO else ((0,0),(20,45),(5,90))): e,a=math.radians(el),math.radians(az); d=Vector((math.sin(a)*math.cos(e),-math.cos(a)*math.cos(e),math.sin(e))); c.location=C+d*10; c.rotation_euler=(-d).to_track_quat('-Z','Y').to_euler(); s.render.filepath=__import__("os").path.abspath(A[1])+f'{i}.png'; bpy.ops.render.render(write_still=True)
