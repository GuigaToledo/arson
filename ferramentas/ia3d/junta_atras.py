# junta_atras.py nome entrada.glb saida.glb : troca a metade de trás do corpo pela forma gerada do desenho próprio das costas (m3d/<nome>_atras/malha.glb), no contorno do corpo. Antes: alinha_costas.py nome. Partes finas (dedos) ficam as do corpo; "h0,h1,x0,x1" (fração da altura) = regiões que também ficam (chifres)
import sys,numpy as np,trimesh,cv2
from PIL import Image
from scipy.ndimage import distance_transform_edt,gaussian_filter,map_coordinates
n,en,sa=sys.argv[1:4]; FICA=[tuple(map(float,q.split(','))) for q in sys.argv[4:]]; d=f'm3d/{n}/'; m=trimesh.load(d+en,force='mesh',process=False); v=np.array(m.vertices); F=np.array(m.faces); c=np.array(m.visual.vertex_colors)[:,:3]; lo,hi=v.min(0),v.max(0); H=hi[1]-lo[1]; C=(lo+hi)/2; E=H*1.12; R=1024
P=lambda p:(((C[0]-p[:,0])/E+.5)*R,(.5-(p[:,1]-C[1])/E)*R); A=lambda M,x,y,o=1:map_coordinates(M,[y-.5,x-.5],order=o,mode='nearest')
b=trimesh.load(f'm3d/{n}_atras/malha.glb',force='mesh',process=False); b=b.simplify_quadric_decimation(face_count=260000) if len(b.faces)>270000 else b; B=np.array(b.vertices); FB=np.array(b.faces); bl,bh=B.min(0),B.max(0)
z=np.load(d+'fluxo.npz'); MX,MY=z['mx'],z['my']; m2=np.array(Image.open(d+'r_atras_m.png'))>127; from gera_recorte import recorta
g=np.array(Image.open(f'desenhos/{n}_costas.png').convert('RGB')); rg=np.array(recorta(f'desenhos/{n}_costas.png')[1]); y,x=np.where(rg[...,3]>127); q,w=(y.min()+y.max())//2,(x.min()+x.max())//2; _,_,_,p0=cv2.minMaxLoc(cv2.matchTemplate(g,rg[q-60:q+60,w-60:w+60,:3],cv2.TM_CCOEFF_NORMED)); ox,oy=p0[0]-(w-60),p0[1]-(q-60)
s=((x.max()-x.min())/(bh[0]-bl[0])+(y.max()-y.min())/(bh[1]-bl[1]))/2; tx,ty=x.min()+ox+(B[:,0]-bl[0])*(x.max()-x.min())/(bh[0]-bl[0]),y.min()+oy+(bh[1]-B[:,1])*(y.max()-y.min())/(bh[1]-bl[1])
px,py=tx.copy(),ty.copy()
for _ in range(60): ex,ey=A(MX,px,py)-tx,A(MY,px,py)-ty; px-=.6*ex; py-=.6*ey
print('alinhado, erro',np.percentile(np.hypot(ex,ey),[50,95]).round(2)); T=B[:,2]*s*E/R*(R/ (R))       # profundidade para trás
N=np.stack([C[0]-(px/R-.5)*E,C[1]+(.5-py/R)*E,-T],1)
def mapa(V,f,sinal):
    k=np.random.default_rng(1); a=np.linalg.norm(np.cross(V[f[:,1]]-V[f[:,0]],V[f[:,2]]-V[f[:,0]]),axis=1); i=k.choice(len(a),4_000_000,p=a/a.sum()); u=k.random((len(i),2)); u=np.where((u.sum(1)>1)[:,None],1-u,u); t=V[f[i]]; q=t[:,0]+u[:,:1]*(t[:,1]-t[:,0])+u[:,1:]*(t[:,2]-t[:,0]); X,Y=P(q); Z=np.full((R,R),-1e9); np.maximum.at(Z,(np.clip(Y.astype(int),0,R-1),np.clip(X.astype(int),0,R-1)),sinal*q[:,2]); M=cv2.morphologyEx((Z>-1e8).astype(np.uint8),cv2.MORPH_CLOSE,np.ones((3,3),np.uint8))>0; return Z[tuple(distance_transform_edt(Z<-1e8,return_distances=False,return_indices=True))],M
D1,m1=mapa(v,F,-1); Df,_=mapa(v,F,1); D2,mb=mapa(N,FB,-1); am=m1&mb; dl=D1-D2; Y,X=np.mgrid[0:R,0:R]; h=1-(Y-(R/2-R/2.24))/(R/1.12); cx=np.abs(X-R/2)/(R/1.12)
k0=float(np.median(dl[am&(h>.50)&(h<.64)&(cx<.08)])); baixa=gaussian_filter(np.where(am,dl,0),R*.03)/np.maximum(gaussian_filter(am.astype(float),R*.03),1e-3); alto=np.clip((h-.62)/.05,0,1)*np.clip((.20-cx)/.04,0,1); des=baixa*(1-alto)+k0*alto; print('recuo tronco %.3f'%(k0/H))
fk=np.zeros((R,R),np.float32)
for h0,h1,x0,x1_,*ld in FICA: fk[(h>h0)&(h<h1)&(cx>x0)&(cx<x1_)&((X-R/2)*(ld[0] if ld else 0)>=0)]=1   # quinto valor: 1 = só o lado direito de quem olha as costas, -1 = só o esquerdo
g_=np.clip(1-distance_transform_edt(fk==0)/(R*.045),0,1)**1.5 if fk.any() else 0; des=des+g_*np.clip(D1-D2-des,-.09*H,.09*H)      # perto das regiões que ficam, a forma nova encosta na antiga (sem degrau)
N[:,2]-=A(des,px,py); D2=D2+des
bola=cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(2*int(R*.013)+1,)*2); M=cv2.morphologyEx(am.astype(np.uint8),cv2.MORPH_OPEN,bola); M=cv2.erode(M,np.ones((3,3),np.uint8))
M[fk>0]=0
meio=(D2-Df)/2      # meio entre a frente do corpo e as costas novas (para trás = positivo)
x1,y1=P(v); t1=-v[:,2]; fundo=cv2.erode(D2.astype(np.float32),np.ones((9,9),np.uint8)); lim=A(fundo,x1,y1)-.007*H; dentro=(A(cv2.GaussianBlur(M.astype(np.float32),(0,0),2),x1,y1)>.6)&(t1>A(meio,x1,y1))&(t1>lim); t1=np.where(dentro,np.maximum(lim,A(meio,x1,y1)),t1); v[:,2]=-t1; tira=np.zeros(len(v),bool)      # a pele antiga vira o fundo, logo abaixo da forma nova: a emenda nunca abre
M3=cv2.dilate(M,np.ones((5,5),np.uint8)); poe=(A(M3.astype(float),px,py,0)>.5)&(-N[:,2]>A(meio,px,py)-.02*H)
r=np.array(Image.open(d+'r_atras.png').convert('RGB')); i=distance_transform_edt(cv2.erode(m2.astype(np.uint8),np.ones((7,7),np.uint8))==0,return_distances=False,return_indices=True); r=r[i[0],i[1]].astype(float); cN=np.stack([A(r[...,k],px,py) for k in range(3)],1)
cv=np.stack([A(r[...,k],x1,y1) for k in range(3)],1); c=np.where((dentro)[:,None],cv,c); F1=F[~tira[F].any(1)]; F2=FB[poe[FB].all(1)]; o=trimesh.Trimesh(np.concatenate([v,N]),np.concatenate([F1,F2+len(v)]),process=False); o.visual=trimesh.visual.ColorVisuals(o,vertex_colors=np.clip(np.concatenate([c,cN]),0,255).astype(np.uint8)); o.remove_unreferenced_vertices(); o.export(d+sa); print('rebaixou',int(dentro.sum()),'pos',int(poe.sum()),'faces',len(o.faces))
