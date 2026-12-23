import bpy, sys, numpy as np, time
a=sys.argv[sys.argv.index('--')+1:]; saida=a[0]; R=int(a[1]); NF=int(a[2]); up=int(a[3])
print('BL',bpy.app.version_string)
for o in list(bpy.data.objects): bpy.data.objects.remove(o)
S=bpy.context.scene; S.frame_start=1; S.frame_end=NF; S.render.fps=30
bpy.ops.mesh.primitive_cube_add(size=1,location=(0,0,2.6)); D=bpy.context.object; D.scale=(8,7,5.2); bpy.ops.object.transform_apply(location=False,scale=True)
D.modifiers.new('Fluid','FLUID'); D.modifiers['Fluid'].fluid_type='DOMAIN'; d=D.modifiers['Fluid'].domain_settings
d.domain_type='GAS'; d.resolution_max=R; d.cache_directory=saida+'/cache'; d.cache_type='ALL'; d.cache_frame_start=1; d.cache_frame_end=NF
d.use_noise=up>1; 
if up>1: d.noise_scale=up; d.noise_strength=.7; d.noise_pos_scale=2.0
d.vorticity=.18; d.alpha=.25; d.beta=1.6; d.burning_rate=.6; d.flame_vorticity=.5; d.flame_smoke=1.; d.flame_ignition=1.5; d.flame_max_temp=3.; d.use_dissolve_smoke=False; d.use_adaptive_domain=False; d.time_scale=1.15
for b in ('front','back','left','right','top'): setattr(d,'use_collision_border_'+b,False)
d.use_collision_border_bottom=True
rs=np.random.RandomState(4)
def fonte(x,y,z,r,cor,vel,fim,ini=1):
    bpy.ops.mesh.primitive_ico_sphere_add(subdivisions=3,radius=r,location=(x,y,z)); o=bpy.context.object; o.modifiers.new('Fluid','FLUID'); o.modifiers['Fluid'].fluid_type='FLOW'; f=o.modifiers['Fluid'].flow_settings
    f.flow_type='BOTH'; f.flow_behavior='INFLOW'; f.smoke_color=cor; f.density=1.; f.temperature=2.; f.fuel_amount=1.6; f.use_initial_velocity=True; f.velocity_normal=vel; f.velocity_coord=(x*V*1.1,y*V*1.1,.4); f.subframes=2; f.volume_density=1.
    f.use_inflow=ini==1; f.keyframe_insert('use_inflow',frame=1)
    if ini>1: f.use_inflow=False; f.keyframe_insert('use_inflow',frame=ini-1); f.use_inflow=True; f.keyframe_insert('use_inflow',frame=ini)
    f.use_inflow=False; f.keyframe_insert('use_inflow',frame=fim)
A=(1,0,0); B=(0,0,1)
V=float(a[4])
for i in range(12):                      # anel baixo que varre o chao
    an=i/12*6.283+rs.rand()*.3; r=.40; x,y=np.cos(an)*r,np.sin(an)*r; fonte(x,y,.16+.1*rs.rand(),.17+.08*rs.rand(),A if x<0 else B,V*.5,5+rs.randint(3)); 
for i in range(8):                       # jatos em pares: um de cada elemento, quase espelhados
    an=-1.25+2.5*i/7+(rs.rand()-.5)*.3; el=[.15,.85,.35,1.1,.55,.95,.25,.7][i]; rr=.14+.12*rs.rand(); fi=5+rs.randint(6); vv=.8+.75*rs.rand()
    for lad in (-1,1):
        dx,dy,dz=lad*np.cos(an)*np.cos(el),np.sin(an)*np.cos(el),np.sin(el); g=vv*(.85+.3*rs.rand())*V; fonte(dx*.45,dy*.45,.35+dz*.45,rr*(.85+.3*rs.rand()),A if dx<0 else B,V*.3,fi); bpy.context.object.modifiers['Fluid'].flow_settings.velocity_coord=(dx*g,dy*g,dz*g)
for x,y in ((-.22,.05),(.22,-.05)):      # coluna do meio
    fonte(x,y,.75,.30,A if x<0 else B,V*.35,13); bpy.context.object.modifiers['Fluid'].flow_settings.velocity_coord=(x*3,0,V*.75)
t=time.time(); bpy.context.view_layer.objects.active=D; D.select_set(True)
with bpy.context.temp_override(object=D,active_object=D,selected_objects=[D]): bpy.ops.fluid.bake_all()
print('bake',time.time()-t)
for q in range(1,NF+1):
    S.frame_set(q); e=D.evaluated_get(bpy.context.evaluated_depsgraph_get()).modifiers['Fluid'].domain_settings; n=len(e.density_grid)
    if q in (1,2): print('dom',tuple(e.domain_resolution),n)
    if not n: continue
    g=np.empty(n,np.float32); e.density_grid.foreach_get(g); m=len(e.flame_grid); f=np.zeros(max(m,1),np.float32)
    if m: e.flame_grid.foreach_get(f)
    k=len(e.color_grid); c=np.zeros(max(k,1),np.float32)
    if k: e.color_grid.foreach_get(c)
    np.savez(saida+'/q%03d.npz'%q,d=g.astype(np.float16),f=f.astype(np.float16),c=(c.reshape(-1,4)[:,2] if k else c).astype(np.float16),c0=(c.reshape(-1,4)[:,0] if k else c).astype(np.float16),res=np.array(tuple(e.domain_resolution)))
print('fim',time.time()-t)
