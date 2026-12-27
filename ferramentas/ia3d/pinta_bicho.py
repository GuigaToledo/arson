# pinta bicho cujo desenho é em diagonal: acha sozinho o ângulo do desenho (silhueta), projeta a cor no lado visível,
# copia para o lado escondido pela simetria do corpo e espalha no resto. uso: pinta_bicho.py malha.glb recorte.png saida.glb [faces] [conferencia.jpg]
import sys,numpy as np,trimesh,cv2,scipy.sparse as sp,fast_simplification as fs
from PIL import Image
from scipy.optimize import minimize
from scipy.spatial import cKDTree
from scipy.ndimage import distance_transform_edt,maximum_filter,map_coordinates
mg,rc,sai=sys.argv[1:4]; nf=int(sys.argv[4]) if len(sys.argv)>4 else 300000
m=trimesh.load(mg,force='mesh'); p=sorted(m.split(only_watertight=False),key=lambda q:-len(q.faces)); m=trimesh.util.concatenate([q for q in p if len(q.faces)>len(p[0].faces)*.002])
if len(m.faces)>nf: v,f=fs.simplify(m.vertices.astype(np.float32),m.faces,1-nf/len(m.faces)); m=trimesh.Trimesh(v,f)
v=np.array(m.vertices); n=np.array(m.vertex_normals); C=(v.min(0)+v.max(0))/2; V=v-C; G=np.linalg.norm(np.ptp(v,axis=0))
im=np.array(Image.open(rc).convert('RGBA')); H,W=im.shape[:2]; al=im[...,3]>127; K=8
Y,X=np.where(al); bx=(X.min(),X.max(),Y.min(),Y.max()); alvo=cv2.resize(al.astype(np.uint8),(W//K,H//K),interpolation=cv2.INTER_AREA)>0
am=V[np.random.default_rng(1).choice(len(V),min(len(V),40000),False)]
def cam(q,P):   # q: azimute, altura, giro, proximidade -> x,y (sem escala), profundidade e direção
    a,e,g,k=q; r=np.array([np.cos(a),0,-np.sin(a)]); d=np.array([np.sin(a)*np.cos(e),np.sin(e),np.cos(a)*np.cos(e)]); u=np.cross(d,r); c,s=np.cos(g),np.sin(g); r,u=c*r+s*u,c*u-s*r
    z=P@d; t=1/np.maximum(1-k*z/G,.2); return P@r*t,-(P@u)*t,z,d
def enq(x,y,q,ref):   # encaixa a caixa da silhueta na caixa do desenho (mesma escala nos dois eixos)
    X0,Y0,_,_=cam(q,ref); s=((bx[1]-bx[0])/np.ptp(X0)+(bx[3]-bx[2])/np.ptp(Y0))/2
    return (x-(X0.min()+X0.max())/2)*s+(bx[0]+bx[1])/2,(y-(Y0.min()+Y0.max())/2)*s+(bx[2]+bx[3])/2
def sil(q):
    x,y,_,_=cam(q,am); x,y=enq(x,y,q,am); s=np.zeros(alvo.shape,np.uint8); xi,yi=(x/K).astype(int),(y/K).astype(int); o=(xi>=0)&(yi>=0)&(xi<s.shape[1])&(yi<s.shape[0]); s[yi[o],xi[o]]=1; return cv2.morphologyEx(s,cv2.MORPH_CLOSE,np.ones((3,3),np.uint8))>0
def erro(q): s=sil(q); return 1-(s&alvo).sum()/max(1,(s|alvo).sum())+max(0,-q[3])*5+max(0,q[3]-1.)*5+max(0,abs(q[1])-.9)*5
ini=sorted((erro((np.radians(a),e,0,k)),a,e,k) for a in range(-180,180,10) for e in (0,.2,.45) for k in (.2,.6))[:5]
r=min((minimize(erro,(np.radians(a),e,0,k),method='Nelder-Mead',options=dict(initial_simplex=np.array([(np.radians(a),e,0,k)]*5)+np.vstack([np.zeros(4),np.diag((.15,.12,.06,.2))]),maxiter=160)) for _,a,e,k in ini),key=lambda r:r.fun); q=r.x
print('encaixe %.3f az %.0f alt %.0f giro %.0f prox %.2f'%(1-r.fun,np.degrees(q[0]),np.degrees(q[1]),np.degrees(q[2]),q[3]))
x,y,z,d=cam(q,V); x,y=enq(x,y,q,V)
# ajuste fino: puxa o contorno do modelo para o contorno do desenho
i=distance_transform_edt(~cv2.erode(al.astype(np.uint8),np.ones((7,7),np.uint8)).astype(bool),return_distances=False,return_indices=True); cor=im[...,:3][i[0],i[1]].astype(np.float32)
R=5; xi,yi=np.clip((x/R).astype(int),0,W//R),np.clip((y/R).astype(int),0,H//R); F=np.full((W//R+1,H//R+1),-9.); np.maximum.at(F,(xi,yi),z); F=maximum_filter(F,3)
D=d*G/max(q[3],1e-3)-V; D/=np.linalg.norm(D,axis=1)[:,None]; fr=(n*D).sum(1); k=np.clip((fr-.15)/.4,0,1)*(F[xi,yi]-z<.025*G); c=np.stack([map_coordinates(cor[...,j],[y,x],order=1,mode='nearest') for j in range(3)],1)
# lado escondido: simetria no plano do meio (x)
mx=np.median(v[:,0]) if len(sys.argv)<=6 else float(sys.argv[6]); mx=min(np.linspace(-.04,.04,17)*G+C[0],key=lambda t:cKDTree(v[::40]).query(np.c_[2*t-v[::97,0],v[::97,1:]])[0].mean())
kd=cKDTree(v); ds,j=kd.query(np.c_[2*mx-v[:,0],v[:,1:]],k=4); w=1/(ds+1e-4); w/=w.sum(1)[:,None]; ks=(k[j]*w).sum(1); cs=((c[j]*k[j][...,None]*w[...,None]).sum(1))/np.maximum(ks,1e-3)[:,None]; ks=ks*np.clip(1.5-ds[:,0]/(.02*G),0,1)*(1-k)*.8
kt=np.clip(k+ks,0,1); c=(c*k[:,None]+cs*ks[:,None])/np.maximum(k+ks,1e-3)[:,None]; k=kt[:,None]
E=m.edges_unique; A=sp.coo_matrix((np.ones(len(E)),(E[:,0],E[:,1])),shape=(len(v),)*2); A=(A+A.T).tocsr(); L=sp.diags(1/np.maximum(np.asarray(A.sum(1)).ravel(),1))@A
a=c*k; b=k.copy()
for _ in range(400): a=L@a*(1-k)+c*k; b=L@b*(1-k)+k
o=np.where(b>1e-4,a/np.maximum(b,1e-4),np.median(cor[al],0)); g_=o.mean(1,keepdims=True); o=np.clip(g_+(o-g_)*1.18,0,255); o=255*(o/255)**1.45; m.visual=trimesh.visual.ColorVisuals(m,vertex_colors=np.dstack([np.clip(o,0,255)]).reshape(-1,3).astype(np.uint8)); m.export(sai); print('visto %.0f%% com espelho %.0f%%'%((fr>0).mean()*0+100*(ks==0).mean()*0+100*(fr>.35).mean(),100*(kt>.3).mean()),'meio %.3f'%mx)
if len(sys.argv)>5:
    f_=m.sample(1500000,return_index=True); p,fi=f_; nn=m.face_normals[fi]; cc=o[m.faces[fi]].mean(1); S=620; e=S*.92/G; vs=[]
    for az,elv in ((np.degrees(q[0]),np.degrees(q[1])),(-np.degrees(q[0]),25),(0,10),(150,30),(-90,5),(90,5)):
        a_,e_=np.radians(az),np.radians(elv); r_=np.array([np.cos(a_),0,-np.sin(a_)]); d_=np.array([np.sin(a_)*np.cos(e_),np.sin(e_),np.cos(a_)*np.cos(e_)]); u_=np.cross(d_,r_); P=p-C
        xx=(P@r_*e+S/2).astype(int); yy=(S/2-P@u_*e).astype(int); oo=np.argsort(P@d_); I=np.full((S,S,3),70.); I[yy[oo],xx[oo]]=(cc*(.55+.5*np.clip(nn@(d_*.6+u_*.7),0,1))[:,None])[oo]; vs.append(I)
    Image.fromarray(np.clip(np.vstack([np.hstack(vs[:3]),np.hstack(vs[3:])]),0,255).astype(np.uint8)).save(sys.argv[5],quality=90)
