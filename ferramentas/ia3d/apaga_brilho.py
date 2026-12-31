# apaga_brilho.py nome "x0,x1,h0,h1,nz máx,L máx,croma;..." : brilho claro esticado numa peça escura (hd.glb): na caixa (x com sinal, frações da altura; só faces com normal z abaixo de nz máx), o que passa de L máx é achatado e perde cor
import sys,os,shutil,trimesh,numpy as np,cv2
from PIL import Image
n=sys.argv[1]; d=f'm3d/{n}/'; os.path.exists(d+'hd_brilho.glb') or shutil.copy(d+'hd.glb',d+'hd_brilho.glb'); m=trimesh.load(d+'hd_brilho.glb',force='mesh',process=False); v=np.array(m.vertices); lo,hi=v.min(0),v.max(0); H=hi[1]-lo[1]; F=np.array(m.faces); c=v[F].mean(1); h=(c[:,1]-lo[1])/H; x=(c[:,0]-(lo[0]+hi[0])/2)/H; nz=m.face_normals[:,2]
mt=m.visual.material; T=np.array(mt.baseColorTexture.convert('RGB')); uv=np.array(m.visual.uv); L=cv2.cvtColor((T/255.).astype('f4'),cv2.COLOR_RGB2LAB)
for q in sys.argv[2].split(';'):
    x0,x1,h0,h1,z1,lm,cr=[float(t) for t in q.split(',')]; k=(x>x0)&(x<x1)&(h>h0)&(h<h1)&(nz<z1); M=np.zeros(T.shape[:2],np.uint8)
    for t in np.round(np.stack([uv[F[k]][...,0]*T.shape[1],(1-uv[F[k]][...,1])*T.shape[0]],-1)).astype(np.int32): cv2.fillConvexPoly(M,t,1)
    M=cv2.dilate(M,np.ones((13,13),np.uint8))
    b=cv2.GaussianBlur(L[...,0],(0,0),9); a=cv2.dilate(((M>0)*(cv2.GaussianBlur(np.hypot(L[...,1],L[...,2]),(0,0),3)<13)*np.clip((np.maximum(b,L[...,0]-6)-lm)/8,0,1)).astype("f4"),np.ones((9,9),np.uint8))*(M>0); a=cv2.GaussianBlur(a.astype('f4'),(0,0),3)*(M>0); novo=lm-6+np.clip(L[...,0]-b,-14,9)*.8+np.clip(b-lm,-6,40)*.15; L[...,0]=L[...,0]*(1-a)+novo*a; L[...,1:]*=(1-a*(1-cr))[...,None]; print('faces',int(k.sum()),'mudou',int((a>.3).sum()))
mt.baseColorTexture=Image.fromarray((np.clip(cv2.cvtColor(L.astype('f4'),cv2.COLOR_LAB2RGB),0,1)*255+.5).astype(np.uint8)); m.export(d+'hd.glb')
