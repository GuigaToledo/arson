# alisa_emenda.py entrada.glb saida.glb [largura .035] [voltas 40] regiões... : depois do une.py. Alisa a emenda entre o corpo e as costas novas (contorno das regiões que ficaram, só atrás) e qualquer lasca solta em volta
import sys,numpy as np,trimesh
from scipy.sparse import coo_matrix,diags
from scipy.ndimage import distance_transform_edt
en,sa=sys.argv[1:3]; la=float(sys.argv[3]); vo=int(sys.argv[4]); FI=[tuple(map(float,q.split(','))) for q in sys.argv[5:]]
m=trimesh.load(en,force='mesh',process=False); v=np.array(m.vertices); F=np.array(m.faces); lo,hi=v.min(0),v.max(0); H=hi[1]-lo[1]; cx=(lo[0]+hi[0])/2; h=(v[:,1]-lo[1])/H; x=-(v[:,0]-cx)/H
R=700; yy,xx=np.mgrid[0:R,0:R]; hg=1.06-yy/R*1.12; xg=(xx/R-.5)*1.12; k=np.zeros((R,R),bool)
for h0,h1,x0,x1,*l in FI: k|=(hg>h0)&(hg<h1)&(np.abs(xg)>x0)&(np.abs(xg)<x1)&(xg*(l[0] if l else 0)>=0)
di=np.where(k,distance_transform_edt(k),distance_transform_edt(~k))/R*1.12; dv=di[np.clip(((1.06-h)/1.12*R).astype(int),0,R-1),np.clip(((x/1.12+.5)*R).astype(int),0,R-1)]
e=np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]); n=len(v); A=coo_matrix((np.ones(len(e)*2),(np.r_[e[:,0],e[:,1]],np.r_[e[:,1],e[:,0]])),(n,n)).tocsr(); A.data[:]=1; A=diags(1/np.maximum(np.asarray(A.sum(1)).ravel(),1))@A
N=np.array(m.vertex_normals); S=N.copy()
for _ in range(25): S=A@S
aspero=1-np.clip((N*S).sum(1)/np.maximum(np.linalg.norm(S,axis=1),1e-6),0,1)
for _ in range(8): aspero=np.maximum(aspero*.98,A@aspero)
tr=np.clip((.25-S[:,2])/.3,0,1); w=np.clip(1.6-dv/la,0,1)*tr*np.clip(.35+aspero*4,0,1)
for _ in range(6): w=A@w
u=v.copy()
for _ in range(vo): u=u+w[:,None]*.6*(A@u-u); u=u-w[:,None]*.5*(A@u-u)*(_%2)
m.vertices=u; m.export(sa); print('alisou',int((w>.2).sum()),'moveu max %.3f'%(np.linalg.norm(u-v,axis=1).max()/H))
