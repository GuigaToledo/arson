# blender -b --factory-startup --python vistas_hd.py -- modelo.glb pasta : fotos do modelo (costas e lados) para o gerador repintar
import bpy,sys,math,json,numpy as np
from mathutils import Vector
ent,p=sys.argv[sys.argv.index('--')+1:]; bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=ent); o=[x for x in bpy.data.objects if x.type=='MESH'][0]; bpy.context.view_layer.objects.active=o; o.select_set(True); bpy.ops.object.transform_apply(location=True,rotation=True,scale=True); s=bpy.context.scene
for g in o.data.polygons: g.use_smooth=True
co=np.array([v.co for v in o.data.vertices]); lo,hi=co.min(0),co.max(0); C=Vector((lo+hi)/2); al=float(hi[2]-lo[2]); s.render.engine='CYCLES'; s.cycles.device='CPU'; s.cycles.samples=20; s.render.threads_mode='FIXED'; s.render.threads=6
w=bpy.data.worlds.new('w'); s.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(1,1,1,1); w.node_tree.nodes['Background'].inputs[1].default_value=.75
c=bpy.data.objects.new('c',bpy.data.cameras.new('c')); c.data.type='ORTHO'; c.data.ortho_scale=al*1.12; s.collection.objects.link(c); s.camera=c; s.render.film_transparent=True; s.render.resolution_x=s.render.resolution_y=1024; s.view_settings.view_transform='Standard'
q=bpy.data.objects.new('l',bpy.data.lights.new('l','SUN')); q.data.energy=1.6; q.data.angle=.6; s.collection.objects.link(q)
import os
for n,el,az in (tuple((q,float(os.environ.get('EL','30')),z) for q,z in (('ba',135),('bb',225))) if os.environ.get('DIAG') else (('atras',0,180),) if os.environ.get('ATRAS') else (('costas',22,180),('esq',14,90),('dir',14,-90))):
    e,a=math.radians(el),math.radians(az); d=Vector((math.sin(a)*math.cos(e),-math.cos(a)*math.cos(e),math.sin(e))); c.location=C+d*10; c.rotation_euler=(-d).to_track_quat('-Z','Y').to_euler(); q.rotation_euler=(-(d+Vector((0,0,.9)))).to_track_quat('-Z','Y').to_euler(); s.render.filepath=__import__('os').path.abspath(f'{p}/v_{n}.png'); bpy.ops.render.render(write_still=True)
json.dump({'centro':list(C),'escala':al*1.12},open(p+'/vistas.json','w'))
