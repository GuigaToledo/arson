# tira_branco.py nome h0 h1 [L=60] [croma=20] [a,b=7,17] : pontos e manchas brancas (sobra do fundo ou faísca do gerador) entre h0 e h1 da altura viram madeira/terra escura; parte de hd_branco.glb (cópia de antes)
import sys,os,shutil,trimesh,numpy as np,cv2
from PIL import Image
n,h0,h1=sys.argv[1],float(sys.argv[2]),float(sys.argv[3]); lm=float((sys.argv+['']*9)[4] or 60); cr=float((sys.argv+['']*9)[5] or 20); A=[float(t) for t in ((sys.argv+['']*9)[6] or '7,17').split(',')]
d=f'm3d/{n}/'; os.path.exists(d+'hd_branco.glb') or shutil.copy(d+'hd.glb',d+'hd_branco.glb'); m=trimesh.load(d+'hd_branco.glb',force='mesh',process=False); v=np.array(m.vertices); F=np.array(m.faces); lo,hi=v.min(0),v.max(0); h=(v[F].mean(1)[:,1]-lo[1])/(hi[1]-lo[1]); k=(h>h0)&(h<h1)
mt=m.visual.material; T=np.array(mt.baseColorTexture.convert('RGB')); uv=np.array(m.visual.uv); L=cv2.cvtColor((T/255.).astype('f4'),cv2.COLOR_RGB2LAB); M=np.zeros(T.shape[:2],np.uint8)
for t in np.round(np.stack([uv[F[k]][...,0]*T.shape[1],(1-uv[F[k]][...,1])*T.shape[0]],-1)).astype(np.int32): cv2.fillConvexPoly(M,t,1)
c=np.hypot(L[...,1],L[...,2]); a=((L[...,0]>lm)&(c<cr)&(M>0)).astype(np.uint8); a=cv2.GaussianBlur(cv2.dilate(a,np.ones((7,7),np.uint8)).astype('f4'),(0,0),2)
L[...,0]=np.where(L[...,0]>30,L[...,0]*(1-a)+(30+(L[...,0]-30)*.18)*a,L[...,0])
for j in (0,1): L[...,j+1]=L[...,j+1]*(1-a)+A[j]*a
print('mudou',int((a>.5).sum()),'de',int(M.sum())); mt.baseColorTexture=Image.fromarray((np.clip(cv2.cvtColor(L.astype('f4'),cv2.COLOR_LAB2RGB),0,1)*255+.5).astype(np.uint8)); m.export(d+'hd.glb')
