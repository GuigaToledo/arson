# blender -b --factory-startup --python projeta_hd.py -- nome semente saida.glb [teto] : projeta o desenho (frente) e as vistas repintadas r_costas/r_esq/r_dir (se existirem) numa textura 4096
import bpy,sys,os,math,json,numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
A=sys.argv[sys.argv.index('--')+1:]; n,sai=A[0],A[2]; teto=float(A[3]) if len(A)>3 else 9; d='D:/CLAUDE CODE/ia3d/m3d/'+n+'/'
def abre(f):
    a=set(bpy.data.objects); bpy.ops.import_scene.gltf(filepath=f); o=[x for x in bpy.data.objects if x not in a and x.type=='MESH'][0]; bpy.ops.object.select_all(action='DESELECT'); bpy.context.view_layer.objects.active=o; o.select_set(True); bpy.ops.object.transform_apply(location=True,rotation=True,scale=True); return o
def lim(o): c=np.array([v.co for v in o.data.vertices]); return c.min(0),c.max(0)
bpy.ops.wm.read_factory_settings(use_empty=True); ref=next((f for f in ('cor_chifre_antes.glb','cor_antes.glb') if os.path.exists(d+f)),'cor.glb'); r=abre(d+ref); L0,H0=lim(r); bpy.data.objects.remove(r); o=abre(d+'tex.glb'); me=o.data
for g in me.polygons: g.use_smooth=True
co=np.empty(len(me.vertices)*3); me.vertices.foreach_get('co',co); co=co.reshape(-1,3); no=np.empty(len(co)*3); me.vertex_normals.foreach_get('vector',no); no=no.reshape(-1,3); li=np.empty(len(me.loops),int); me.loops.foreach_get('vertex_index',li)
bv=BVHTree.FromObject(o,bpy.context.evaluated_depsgraph_get()); al=H0[2]-L0[2]
def visivel(dr):
    D=Vector(dr); R=np.zeros(len(co))
    for i in np.where(no@np.array(dr)>.12)[0]:
        if bv.ray_cast(Vector(co[i])+Vector(no[i])*al*.0025+D*al*.002,D,al*3)[0] is None: R[i]=1
    return R
P=[]  # (imagem, uv por vértice, peso)
im=bpy.data.images.load(d+'frente_cheia.png'); S=json.load(open(d+'frente.json')); x0,y0,x1,y1=S['caixa']; W=S['lado']
u=(x0+(co[:,0]-L0[0])/(H0[0]-L0[0])*(x1-x0)+.5)/W; w=1-(y1-(co[:,2]-L0[2])/(H0[2]-L0[2])*(y1-y0)+.5)/W; h=(co[:,2]-L0[2])/al
p=np.clip((-no[:,1]-(.06 if os.environ.get('ARMA') else .20))/.25,0,1)*visivel((0,-1,0))
verso=d+'verso_cheia.png' if os.environ.get('ARMA') and os.path.exists(d+'verso_cheia.png') else ''; pv=np.clip((no[:,1]-.06)/.22,0,1)*visivel((0,1,0)) if verso else None   # arma com verso próprio (ex. caveira do cajado)
if os.environ.get('ARMA') and not verso: p=p+np.clip((no[:,1]-.06)/.22,0,1)*visivel((0,1,0))      # arma: o verso é igual à frente
# retoque.json: regiões [h0,h1,x0,x1,hmax,fundo] em que só vale o desenho da frente (peças salientes, ex. caveira do cinto); hmax = altura máxima lida no desenho
so_frente=np.zeros(len(co))
if os.path.exists(d+'retoque.json'):
    xr=(co[:,0]-(L0[0]+H0[0])/2)/al
    for h0,h1,xa,xb,hm,fu in json.load(open(d+'retoque.json')):
        dentro=np.clip((h-h0)/.008,0,1)*np.clip((h1-h)/.008,0,1)*np.clip((xr-xa)/.006,0,1)*np.clip((xb-xr)/.006,0,1); z=dentro>.3; dentro*=(co[:,1]<co[z,1].min()+fu*al)*(no[:,1]<.45); so_frente=np.maximum(so_frente,dentro); hq=np.minimum(h,hm); w=np.where(dentro>0,1-(y1-hq*al/(H0[2]-L0[2])*(y1-y0)+.5)/W,w); print('RETOQUE',int((dentro>.5).sum()))
p=np.maximum(p,so_frente)
# sem_frente.json: regiões [h0,h1,fundo] que não recebem o desenho da frente (peça de trás onde vazaria, ex. cabelo atrás da orelha); fundo = distância da ponta da frente, em alturas
if os.path.exists(d+'sem_frente.json'):
    for h0,h1,fu in json.load(open(d+'sem_frente.json')): p*=1-np.clip((h-h0)/.01,0,1)*np.clip((h1-h)/.01,0,1)*np.clip((co[:,1]-(co[:,1].min()+fu*al))/.01/al,0,1)
p*=np.clip((teto-h)/.012,0,1); P.append((im,np.stack([u,w],1),p*4))
if verso: P.append((bpy.data.images.load(verso),np.stack([u,w],1),pv*4))
if os.path.exists(d+'vistas.json'):
    J=json.load(open(d+'vistas.json')); C=np.array(J['centro']); E=J['escala']
    EL=float(os.environ.get('EL','30')); proprio=os.path.exists(d+'r_atras_cheia.png')
    for nm,el,az in ((('atras',0,180),) if proprio else (('costas',22,180),))+(('esq',14,90),('dir',14,-90),('ba',EL,135),('bb',EL,225)):
        f=d+f'r_{nm}_cheia.png'
        if not os.path.exists(f): continue
        e,a=math.radians(el),math.radians(az); dr=np.array([math.sin(a)*math.cos(e),-math.cos(a)*math.cos(e),math.sin(e)]); q=(-Vector(dr)).to_track_quat('-Z','Y'); X=np.array(q@Vector((1,0,0))); Y=np.array(q@Vector((0,1,0))); k=co-C
        P.append((bpy.data.images.load(f),np.stack([k@X/E+.5,k@Y/E+.5],1),(np.clip((no@dr-.20)/.25,0,1)*4 if nm=='atras' else np.clip((no@dr-.30)/.35,0,1)*7*np.clip((.25-no@np.array([0,-1.,0]))/.2,0,1)*np.clip((.80-no[:,1])/.30,.04,1) if nm in ('ba','bb') else np.clip((no@dr-.12)/.3,0,1)*1.4)*visivel(dr)*np.clip((teto+.02-h)/.012,0,1)))
base0=me.uv_layers[0].name; me.uv_layers.new(name='novo'); me.uv_layers.active=me.uv_layers['novo']; bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=1.3,island_margin=.00025,area_weight=.6); bpy.ops.object.mode_set(mode='OBJECT')
m=me.materials[0]; N=m.node_tree; L=N.links; b=[x for x in N.nodes if x.type=='BSDF_PRINCIPLED'][0]; t0=[x for x in N.nodes if x.type=='TEX_IMAGE'][0]; so=[x for x in N.nodes if x.type=='OUTPUT_MATERIAL'][0]; base='novo'
P=[P[0]]+[(i,uv,p*(1-so_frente)) for i,uv,p in P[1:]]
resto=np.clip(1-2.5*sum(p for _,_,p in P),0,1)
# pelo.json [h0,h1,meia largura,teto]: o que nenhuma câmera vê (flanco atrás do braço) recebe o pelo desse pedaço do desenho da frente, espelhado em repetição, em vez de cor lisa
if os.path.exists(d+'pelo.json'):
    ph0,ph1,pm,pt=json.load(open(d+'pelo.json')); vai=lambda t:np.abs((t%2)-1); cx=(L0[0]+H0[0])/2; X=cx+(vai(co[:,1]/al/(2*pm))*2-1)*pm*al; hh=ph0+(ph1-ph0)*vai((h-ph0)/(ph1-ph0)+1)
    pu=(x0+(X-L0[0])/(H0[0]-L0[0])*(x1-x0)+.5)/W; pw=1-(y1-hh*al/(H0[2]-L0[2])*(y1-y0)+.5)/W; q=np.clip(1-1.0*sum(p for _,_,p in P),0,1)*np.clip((pt-h)/.02,0,1)*np.clip((.27-np.abs(co[:,0]-cx)/al)/.03,0,1); ip=len(P); P.append((im,np.stack([pu,pw],1),q*1.5)); resto=np.clip(resto-q*1.5,0,1); print('PELO',int((q>.5).sum()))
tot=sum(p for _,_,p in P)+resto
ant=None; luz=lambda i:.58 if i==globals().get('ip') else 1.   # o pelo do flanco fica na sombra
def soma(c,f):
    global ant
    k=N.nodes.new('ShaderNodeVectorMath'); k.operation='SCALE'; L.new(c,k.inputs[0]); L.new(f,k.inputs['Scale'])
    if ant is None: ant=k.outputs[0]
    else: j=N.nodes.new('ShaderNodeVectorMath'); L.new(ant,j.inputs[0]); L.new(k.outputs[0],j.inputs[1]); ant=j.outputs[0]
def peso(nm,v): a=me.attributes.new(nm,'FLOAT','POINT'); a.data.foreach_set('value',v.astype(np.float32)); q=N.nodes.new('ShaderNodeAttribute'); q.attribute_name=nm; return q.outputs['Fac']
soma(t0.outputs[0],peso('p_resto',resto/tot))
for i,(im,uv,p) in enumerate(P):
    l=me.attributes.new(f'p_uv{i}','FLOAT_VECTOR','POINT'); l.data.foreach_set('vector',np.c_[uv,np.zeros(len(uv))].astype(np.float32).ravel()); q=N.nodes.new('ShaderNodeAttribute'); q.attribute_name=f'p_uv{i}'; t=N.nodes.new('ShaderNodeTexImage'); t.image=im; t.interpolation='Cubic'; L.new(q.outputs['Vector'],t.inputs[0]); soma(t.outputs[0],peso(f'p_{i}',p/tot*luz(i)))
em=N.nodes.new('ShaderNodeEmission'); L.new(ant,em.inputs[0]); L.new(em.outputs[0],so.inputs[0]); nv=N.nodes.new('ShaderNodeTexImage'); nv.image=bpy.data.images.new('hd',4096,4096); q=N.nodes.new('ShaderNodeUVMap'); q.uv_map=base; L.new(q.outputs[0],nv.inputs[0]); q0=N.nodes.new('ShaderNodeUVMap'); q0.uv_map=base0; L.new(q0.outputs[0],t0.inputs[0]); N.nodes.active=nv; me.uv_layers.active=me.uv_layers[base]; me.uv_layers[base].active_render=True
s=bpy.context.scene; s.render.engine='CYCLES'; s.cycles.device='CPU'; s.cycles.samples=1; s.render.bake.margin=4; s.render.threads_mode='FIXED'; s.render.threads=6; bpy.ops.object.bake(type='EMIT'); nv.image.pack()
L.new(nv.outputs[0],b.inputs['Base Color']); L.new(b.outputs[0],so.inputs[0]); b.inputs['Roughness'].default_value=.75; b.inputs['Specular IOR Level'].default_value=.18
me.uv_layers.remove(me.uv_layers[base0])
for a in [a.name for a in me.attributes if a.name.startswith('p_')]: me.attributes.remove(me.attributes[a])
for x in [x for x in N.nodes if x not in (b,so,nv)]: N.nodes.remove(x)
bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.ops.export_scene.gltf(filepath=sai,export_format='GLB',use_selection=True); fu=np.empty(len(me.loops)*2); me.uv_layers[0].data.foreach_get('uv',fu); print('HD',sai,'frente %.0f%%'%(100*(P[0][2]>.5).mean()))
