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
# eixo do corpo: gira até achar o plano em que um lado é espelho do outro
am2=v[np.random.default_rng(2).choice(len(v),min(len(v),6000),False)]; kg=cKDTree(v[::6])
def sim(p):
    N=np.array([np.cos(p[0]),0,np.sin(p[0])]); return np.minimum(kg.query(am2-2*np.outer((am2-C)@N-p[1]*G,N))[0],.08*G).mean()/G
b0=sorted((sim((np.radians(t),o)),t,o) for t in range(-90,90,9) for o in (-.05,0,.05))[:4]
s0=min((minimize(sim,(np.radians(t),o),method='Nelder-Mead',options=dict(initial_simplex=[(np.radians(t),o),(np.radians(t)+.12,o),(np.radians(t),o+.03)],maxiter=60)) for _,t,o in b0),key=lambda r:r.fun)
th,of=s0.x; N=np.array([np.cos(th),0,np.sin(th)]); Z=np.array([-N[2],0,N[0]]); t=(v-C)@Z; pt=np.ptp(t)
if np.percentile(v[t>t.max()-.25*pt,1],70)<np.percentile(v[t<t.min()+.25*pt,1],70): Z=-Z; N=-N; of=-of   # a frente é o lado da cabeça (mais alto)
if '--vira' in sys.argv: Z=-Z; N=-N; of=-of
print('eixo do corpo: gira %.0f, diferença entre os lados %.4f'%(np.degrees(np.arctan2(Z[0],Z[2])),s0.fun))
# lado de trás do desenho (longe do observador, costuma sair desbotado) e escondido: cor do ponto espelhado mais parecido
lado=(v-C)@N-of*G; olho=(d*G/max(q[3],1e-3))@N-of*G; perto=lado*np.sign(olho); k=k*np.clip(1-(-perto/G-.035)/.03,0,1)
k0=k.copy(); bom=np.where(k>.55)[0]; ref=lambda P_,n_: np.c_[P_/G,n_*.045]
kd=cKDTree(ref(v[bom],n[bom])); esp=v-2*np.outer(lado,N); en=n-2*np.outer(n@N,N)
def busca(P_,n_): ds,j=kd.query(ref(P_,n_),k=3); w=1/(ds+2e-3)**2; w/=w.sum(1)[:,None]; return ds[:,0],(c[bom][j]*w[...,None]).sum(1)
d1,c1=busca(esp,en); d2,c2=busca(v,n); usa=(d2<d1*.6)[:,None]; cs=np.where(usa,c2,c1); ds=np.minimum(d1,d2/.6)
ks=np.clip(1.6-ds/.09,.0,1)*(1-k)*.9
kt=np.clip(k+ks,0,1); c=(c*k[:,None]+cs*ks[:,None])/np.maximum(k+ks,1e-3)[:,None]; k=kt[:,None]; mx=of
E=m.edges_unique; A=sp.coo_matrix((np.ones(len(E)),(E[:,0],E[:,1])),shape=(len(v),)*2); A=(A+A.T).tocsr(); L=sp.diags(1/np.maximum(np.asarray(A.sum(1)).ravel(),1))@A
a=c*k; b=k.copy()
for _ in range(400): a=L@a*(1-k)+c*k; b=L@b*(1-k)+k
o=np.where(b>1e-4,a/np.maximum(b,1e-4),np.median(cor[al],0)); md=np.median(o,0)
if md[0]>1.6*md[2] and 1-md.min()/max(md.max(),1)>.5:   # bicho de cor quente: reflexo cinza/rosado do estúdio volta para a cor do corpo
    sa=1-o.min(1)/np.maximum(o.max(1),1); w=(np.clip((.68-sa)/.22,0,1)*np.clip((o[:,2]/np.maximum(o[:,1],1)-.82)/.12,0,1)*np.clip(o.mean(1)/50-.4,0,1))[:,None]; o=o*(1-w)+w*md*(np.clip(o.mean(1)/md.mean(),.3,1.25)*.85)[:,None]
import re
REP=re.search('dragao|ignarion|vortice|eco_primordial|omega|avatar_do|tita_do|cobra',mg)
if REP:   # réptil: escamas onde o desenho não mostrava (cada escama com centro claro e contorno escuro), menos na membrana fina da asa
    G2=G*(.0085 if 'cobra' in mg else .0115); np.random.seed(3); pc,_=trimesh.sample.sample_surface_even(m,int(m.area/(G2**2*.95)),seed=3); kk=cKDTree(pc)
    dd,jj=kk.query(v+np.random.default_rng(4).normal(0,G2*.04,v.shape),k=2); borda=np.clip((dd[:,1]-dd[:,0])/(G2*.55),0,1); tom=np.random.default_rng(5).uniform(.86,1.14,len(pc))[jj[:,0]]
    kv=cKDTree(v); _,jv=kv.query(v+(-n)*.012*G,k=6); fina=((n[jv]*n[:,None]).sum(2)<-.4).mean(1); fina=np.clip(fina*2,0,1); fina=(L@fina)
    ch=lambda x: x/np.maximum(x.sum(-1,keepdims=True),1); md=np.median(o,0); pele=np.clip(1.5-np.abs(ch(o)-ch(md)).sum(1)/.28,0,1)
    f_e=(.60+.52*borda**.7)*tom; w=((1-np.clip(k0*1.2,0,.85))*(1-fina)*pele)[:,None]; o=o*(1-w+w*f_e[:,None])
g_=o.mean(1,keepdims=True); o=np.clip(g_+(o-g_)*1.18,0,255); lu=np.median(o.mean(1))/255; o=255*(o/255)**float(np.clip(1+(lu-.3)*1.5,1.,1.45)); m.visual=trimesh.visual.ColorVisuals(m,vertex_colors=np.dstack([np.clip(o,0,255)]).reshape(-1,3).astype(np.uint8)); v0=m.vertices.copy(); m.vertices=np.c_[(v-C)@N-of*G,v[:,1]-C[1],(v-C)@Z]; m.export(sai); m.vertices=v0; print('visto %.0f%% com espelho %.0f%%'%((fr>0).mean()*0+100*(ks==0).mean()*0+100*(fr>.35).mean(),100*(kt>.3).mean()),'meio %.3f'%mx)
if any(x.endswith('.jpg') for x in sys.argv):
    f_=m.sample(1500000,return_index=True); p,fi=f_; nn=m.face_normals[fi]; cc=o[m.faces[fi]].mean(1); S=620; e=S*.92/G; vs=[]
    GZ=np.degrees(np.arctan2(Z[0],Z[2]))
    for az,elv in ((np.degrees(q[0]),np.degrees(q[1])),(GZ+40,25),(GZ-40,25),(GZ+150,30),(GZ-90,5),(GZ+90,5)):
        a_,e_=np.radians(az),np.radians(elv); r_=np.array([np.cos(a_),0,-np.sin(a_)]); d_=np.array([np.sin(a_)*np.cos(e_),np.sin(e_),np.cos(a_)*np.cos(e_)]); u_=np.cross(d_,r_); P=p-C
        xx=(P@r_*e+S/2).astype(int); yy=(S/2-P@u_*e).astype(int); oo=np.argsort(P@d_); I=np.full((S,S,3),70.); I[yy[oo],xx[oo]]=(cc*(.55+.5*np.clip(nn@(d_*.6+u_*.7),0,1))[:,None])[oo]; vs.append(I)
    Image.fromarray(np.clip(np.vstack([np.hstack(vs[:3]),np.hstack(vs[3:])]),0,255).astype(np.uint8)).save([x for x in sys.argv if x.endswith('.jpg')][0],quality=90)
