# pinta a malha com o desenho: frente direta, costas espelhadas, lados por difusão. uso: pinta.py malha.glb recorte.png saida.glb [faces]
import sys,numpy as np,trimesh,cv2,scipy.sparse as sp,fast_simplification as fs
from PIL import Image
from scipy.ndimage import distance_transform_edt,minimum_filter,maximum_filter,map_coordinates,binary_dilation,binary_fill_holes,binary_erosion
mg,rc,sai=sys.argv[1:4]; nf=int(sys.argv[4]) if len(sys.argv)>4 else 260000
m=trimesh.load(mg,force='mesh'); p=sorted(m.split(only_watertight=False),key=lambda q:-len(q.faces)); print('pedaços',len(p)); m=trimesh.util.concatenate([q for q in p if len(q.faces)>len(p[0].faces)*.002])
if len(m.faces)>nf: v,f=fs.simplify(m.vertices.astype(np.float32),m.faces,1-nf/len(m.faces)); m=trimesh.Trimesh(v,f)
v=np.array(m.vertices); L=v.min(0); al=np.ptp(v[:,1]); g=((v[:,[0,2]]-L[[0,2]])/(al*.008)).astype(int); h=(v[:,1]-L[1])/al; pe=np.zeros(g.max(0)+1,bool); q=(h>.036)&(h<.12); pe[g[q,0],g[q,1]]=1; pe=binary_dilation(binary_fill_holes(binary_dilation(pe,iterations=2)),iterations=0+1); pe=binary_erosion(pe,iterations=1); raso=(h<.036)&~pe[g[:,0],g[:,1]]; print('rasteiro',raso.sum()); m.update_faces(~raso[m.faces].any(1)); m.remove_unreferenced_vertices(); p=m.split(only_watertight=False); m=trimesh.util.concatenate([q for q in p if len(q.faces)>200 or q.bounds[0][1]>L[1]+.1*al]); v=np.array(m.vertices); n=np.array(m.vertex_normals)
im=np.array(Image.open(rc).convert('RGBA')); a=cv2.erode((im[...,3]>127).astype(np.uint8),np.ones((5,5),np.uint8)); i=distance_transform_edt(a==0,return_distances=False,return_indices=True); cor=im[...,:3][i[0],i[1]].astype(np.float32)
Y,X=np.where(im[...,3]>127); lo,hi=v.min(0),v.max(0)
# y para cima, frente +z
u=X.min()+(v[:,0]-lo[0])/(hi[0]-lo[0])*(X.max()-X.min()); w=Y.max()-(v[:,1]-lo[1])/(hi[1]-lo[1])*(Y.max()-Y.min())
def pega(c,u): return np.stack([map_coordinates(c[...,j],[w,u],order=1,mode='nearest') for j in range(3)],1)
R=360; e=(hi[1]-lo[1])/R; gx=((v[:,0]-lo[0])/e).astype(int); gy=((v[:,1]-lo[1])/e).astype(int); S=(gx.max()+1,gy.max()+1)
F=np.full(S,-9.); np.maximum.at(F,(gx,gy),v[:,2]); F=maximum_filter(F,3); T=np.full(S,9.); np.minimum.at(T,(gx,gy),v[:,2]); T=minimum_filter(T,3); tol=.03*(hi[1]-lo[1])
cf=np.clip((n[:,2]-.2)/.4,0,1)*(F[gx,gy]-v[:,2]<tol); ct=np.clip((-n[:,2]-.2)/.4,0,1)*(v[:,2]-T[gx,gy]<tol)
bx=cv2.bilateralFilter(cor.astype(np.uint8),21,60,15).astype(np.float32); cab=(v[:,1]>lo[1]+.66*(hi[1]-lo[1]))&(np.abs(v[:,0]-(lo[0]+hi[0])/2)<.13*(hi[1]-lo[1])); ct=ct*np.where(cab,0,.6)
c=(pega(cor,u)*cf[:,None]+pega(bx,u)*ct[:,None])/np.maximum(cf+ct,1e-3)[:,None]; k=np.clip(cf+ct,0,1)[:,None]
E=m.edges_unique; A=sp.coo_matrix((np.ones(len(E)),(E[:,0],E[:,1])),shape=(len(v),)*2); A=(A+A.T).tocsr(); D=sp.diags(1/np.maximum(np.asarray(A.sum(1)).ravel(),1))@A
x=c*k; q=k.copy()
for _ in range(400): x=D@x*(1-k)+c*k; q=D@q*(1-k)+k
tp=float(sys.argv[5]) if len(sys.argv)>5 else 9; x=np.where(q>1e-4,x/np.maximum(q,1e-4),np.median(cor[a>0],0)); x=x*np.where((v[:,1]>lo[1]+tp*(hi[1]-lo[1]))&(ct+cf<2)&(cf<.5),.38,1)[:,None]; m.visual=trimesh.visual.ColorVisuals(m,vertex_colors=np.dstack([np.clip(x,0,255)]).reshape(-1,3).astype(np.uint8)); m.export(sai); print('pintado',len(v),len(m.faces),'visto de frente %.0f%%'%(100*(cf>.3).mean()))
