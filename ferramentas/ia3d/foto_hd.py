# blender -b --python foto_hd.py -- modelo.glb saida_prefixo [lado] : fotos grandes (frente, 3/4, costas)
import bpy,sys,math,numpy as np
from mathutils import Vector
A=sys.argv[sys.argv.index('--')+1:]; bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=A[0]); o=[x for x in bpy.data.objects if x.type=='MESH'][0]; s=bpy.context.scene; bpy.context.view_layer.update()
co=np.array([o.matrix_world@v.co for v in o.data.vertices]); lo,hi=co.min(0),co.max(0); C=Vector((lo+hi)/2); al=float(hi[2]-lo[2]); s.render.engine='CYCLES'; s.cycles.device='CPU'; s.cycles.samples=24; s.render.threads_mode='FIXED'; s.render.threads=6
for g in o.data.polygons: g.use_smooth=True
w=bpy.data.worlds.new('w'); s.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(1,1,1,1); w.node_tree.nodes['Background'].inputs[1].default_value=.8
c=bpy.data.objects.new('c',bpy.data.cameras.new('c')); c.data.type='ORTHO'; c.data.ortho_scale=al*1.08; s.collection.objects.link(c); s.camera=c; s.render.film_transparent=True; s.render.resolution_x=s.render.resolution_y=int(A[2]) if len(A)>2 else 1024; s.view_settings.view_transform='Standard'
q=bpy.data.objects.new('l',bpy.data.lights.new('l','SUN')); q.data.energy=1.5; q.data.angle=.5; s.collection.objects.link(q)
for i,(el,az) in enumerate(((0,0),(30,45),(25,135),(25,180))):
    e,a=math.radians(el),math.radians(az); d=Vector((math.sin(a)*math.cos(e),-math.cos(a)*math.cos(e),math.sin(e))); c.location=C+d*10; c.rotation_euler=(-d).to_track_quat('-Z','Y').to_euler(); q.rotation_euler=(-(d+Vector((-.5,0,.8)))).to_track_quat('-Z','Y').to_euler(); s.render.filepath=__import__("os").path.abspath(A[1])+f'_{i}.png'; bpy.ops.render.render(write_still=True)
