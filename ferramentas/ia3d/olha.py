# blender -b --factory-startup --python olha.py -- modelo.glb saida_prefixo altura(0-1) janela(fração da altura) az:el[,az:el...] [barro] : fotos de perto de qualquer ângulo (az 0 = frente, 180 = costas)
import bpy,sys,math,numpy as np
from mathutils import Vector
A=sys.argv[sys.argv.index('--')+1:]; bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=A[0]); o=[x for x in bpy.data.objects if x.type=='MESH'][0]; c=np.array([o.matrix_world@v.co for v in o.data.vertices]); lo,hi=c.min(0),c.max(0); al=hi[2]-lo[2]
barro=len(A)>5; s=bpy.context.scene; s.render.engine='CYCLES'; s.cycles.device='CPU'; s.cycles.samples=12; s.cycles.use_denoising=False; s.render.threads_mode='FIXED'; s.render.threads=6; s.render.resolution_x=s.render.resolution_y=560; s.render.film_transparent=True; s.view_settings.view_transform='Standard'
w=bpy.data.worlds.new('w'); s.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[1].default_value=.35 if barro else .8; w.node_tree.nodes['Background'].inputs[0].default_value=(1,1,1,1)
if barro: m=bpy.data.materials.new('b'); m.diffuse_color=(.6,.6,.6,1); o.data.materials.clear(); o.data.materials.append(m)
for p in o.data.polygons: p.use_smooth=True
cam=bpy.data.objects.new('c',bpy.data.cameras.new('c')); s.collection.objects.link(cam); s.camera=cam; cam.data.type='ORTHO'; cam.data.ortho_scale=al*float(A[3]); sol=bpy.data.objects.new('s',bpy.data.lights.new('s','SUN')); s.collection.objects.link(sol); sol.data.energy=2.5
al_=Vector(((lo[0]+hi[0])/2,(lo[1]+hi[1])/2,lo[2]+al*float(A[2])))
for i,q in enumerate(A[4].split(',')):
    az,el=[math.radians(float(x)) for x in q.split(':')]; d=Vector((math.sin(az)*math.cos(el),-math.cos(az)*math.cos(el),math.sin(el))); cam.location=al_+d*al*3; cam.rotation_euler=d.to_track_quat('Z','Y').to_euler(); d2=Vector((math.sin(az+.6)*.7,-math.cos(az+.6)*.7,.9)); sol.rotation_euler=d2.to_track_quat('Z','Y').to_euler(); s.render.filepath=__import__('os').path.abspath(f'{A[1]}_{i}.png'); bpy.ops.render.render(write_still=True)
