# tom_costas.py nome [força] : iguala luz, contraste e cor do desenho das costas aos da frente (mantém os detalhes)
import sys,cv2,numpy as np
from PIL import Image
from gera_recorte import recorta
n=sys.argv[1]; f=float(sys.argv[2]) if len(sys.argv)>2 else .85; p=f'desenhos/{n}_costas.png'; g=np.array(Image.open(p).convert('RGB')); r=np.array(recorta(p)[1]); y,x=np.where(r[...,3]>127); q,w=(y.min()+y.max())//2,(x.min()+x.max())//2; _,_,_,p0=cv2.minMaxLoc(cv2.matchTemplate(g,r[q-60:q+60,w-60:w+60,:3],cv2.TM_CCOEFF_NORMED)); ox,oy=p0[0]-(w-60),p0[1]-(q-60)
M=np.zeros(g.shape[:2],np.float32); ok=(y+oy>=0)&(y+oy<g.shape[0])&(x+ox>=0)&(x+ox<g.shape[1]); M[(y+oy)[ok],(x+ox)[ok]]=1; fr=np.array(Image.open(f'm3d/{n}/malha_recorte.png').convert('RGBA')); L=lambda a:cv2.cvtColor(a.astype(np.uint8),cv2.COLOR_RGB2LAB).astype(np.float32); A=L(g); B=L(fr[...,:3])[fr[...,3]>200]; a=A[M>0]; o=A.copy()
for k in range(3):
    u=np.linspace(1,99,25); s,t=np.percentile(a[:,k],u),np.percentile(B[:,k],u); s=np.maximum.accumulate(s+np.arange(25)*1e-3); d=np.interp(A[...,k],s,t-s); o[...,k]=A[...,k]+d*f*(1 if k==0 else .7)
m=cv2.GaussianBlur(M,(0,0),1)[...,None]; o=cv2.cvtColor(np.clip(o,0,255).astype(np.uint8),cv2.COLOR_LAB2RGB); Image.fromarray((g*(1-m)+o*m).astype(np.uint8)).save(p); print(n,'luz',round(float(a[:,0].mean())),'->',round(float(B[:,0].mean())))
