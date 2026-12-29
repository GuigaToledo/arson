# encosta.py nome queixo [folga 8] : no corpo antigo, encosta na pele o que pertence à cabeça (mechas, barba, presas), dentro de cabeca_borda.json. Fundo = pele em volta, continuada por baixo. antes/cabeca1/cor_corpo.glb -> cor_corpo.glb
import sys,json,cv2,numpy as np,trimesh
from scipy.sparse import coo_matrix,csr_matrix
from scipy.sparse.linalg import spsolve
from scipy.ndimage import map_coordinates,distance_transform_edt
n,q=sys.argv[1],float(sys.argv[2]); fo=int(sys.argv[3]) if len(sys.argv)>3 else 8; d=f'm3d/{n}/'; M=trimesh.load(d+'antes/cabeca1/cor_corpo.glb',force='mesh',process=False); v=np.array(M.vertices); F=np.array(M.faces); c=np.array(M.visual.vertex_colors)[:,:3].astype(float); lo,hi=v.min(0),v.max(0); al=hi[1]-lo[1]; x0,y0,x1,y1=json.load(open(d+'frente.json'))['caixa']
PX=lambda p:(x0+(p[:,0]-lo[0])/(hi[0]-lo[0])*(x1-x0),y1-(p[:,1]-lo[1])/al*(y1-y0)); S=1200; Z=np.full((S,S),-1e9); C=np.zeros((S,S,3)); p,i=trimesh.sample.sample_surface(M,3_000_000,seed=1); X,Y=PX(p); X=np.clip(X.astype(int),0,S-1); Y=np.clip(Y.astype(int),0,S-1); o=np.argsort(p[:,2]); Z[Y[o],X[o]]=p[o,2]; C[Y[o],X[o]]=c[F[i[o]]].mean(1)
from scipy.ndimage import maximum_filter,minimum_filter,median_filter
Z=minimum_filter(maximum_filter(Z,5),5); Z=np.where(Z>-1e8,median_filter(Z,7),Z); C=np.dstack([cv2.medianBlur(C[...,k].astype(np.uint8),5) for k in range(3)]).astype(float)   # fecha os vazios da amostragem
yb,pt=json.load(open(d+'cabeca_borda.json')); m=np.zeros((S,S),np.uint8); cv2.fillPoly(m,[np.round(np.array(pt)).astype(np.int32)],1); m=cv2.dilate(m,cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(2*fo+1,)*2)); yc=int(y1-(q+.07)*(y1-y0)); m[:yc]=0; sabe=(Z>-1e8)&(m==0); sabe[:yc]=False
Yg,Xg=np.where(m>0); N=len(Yg); ix=-np.ones((S,S),int); ix[Yg,Xg]=np.arange(N); I=[];J=[];dg=np.zeros(N); b=np.zeros((N,4)); V=np.dstack([Z,C])
for dy,dx in ((0,1),(0,-1),(1,0),(-1,0)):
    a,e=Yg+dy,Xg+dx; k=ix[a,e]; g=k>=0; I.append(np.where(g)[0]); J.append(k[g]); s=sabe[a,e]; b[s]+=V[a[s],e[s]]; dg+=g|s
I=np.concatenate(I);J=np.concatenate(J); A=csr_matrix((np.r_[np.maximum(dg,1e-6)+1e-9,-np.ones(len(I))],(np.r_[np.arange(N),I],np.r_[np.arange(N),J])),shape=(N,N)); r=np.stack([spsolve(A,b[:,k]) for k in range(4)],1); T=np.zeros((S,S,4)); T[Yg,Xg]=r; ii=distance_transform_edt(m==0,return_distances=False,return_indices=True); T=T[ii[0],ii[1]]
xv,yv=PX(v); s=lambda a:map_coordinates(a,[yv-.5,xv-.5],order=1,mode='nearest'); w=np.clip(s(cv2.GaussianBlur(m.astype(np.float32),(0,0),2))*1.3-.1,0,1); t=s(T[...,0]); k=(w>0)&(v[:,2]>t-.002*al)&(M.vertex_normals[:,2]>-2); z=v[:,2].copy(); z[k]+=(t[k]-z[k])*.97*w[k]*(z[k]>t[k]); v[:,2]=z; c[k]=c[k]*(1-w[k,None])+np.stack([s(T[...,j+1]) for j in range(3)],1)[k]*w[k,None]
o=trimesh.Trimesh(v,F,process=False); o.visual=trimesh.visual.ColorVisuals(o,vertex_colors=np.clip(c,0,255).astype(np.uint8)); o.export(d+'cor_corpo.glb'); print('encostou',int(k.sum()))
