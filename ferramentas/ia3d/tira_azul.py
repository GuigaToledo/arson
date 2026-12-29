# tira_azul.py nome ref vista[:força],... : tira o reflexo azul/cinza de uma vista pintada. Cada ponto mais frio que o normal da vista "ref", na mesma claridade, recebe a cor (a,b) dela; a luz e os detalhes não mudam
import sys,cv2,numpy as np
from PIL import Image
n,ref=sys.argv[1:3]
def le(v):
    a=np.array(Image.open(f'm3d/{n}/r_{v}.png').convert('RGB')); m=(np.abs(a.astype(int)-178).max(2)>8)
    return a,cv2.erode(m.astype(np.uint8),np.ones((5,5),np.uint8))>0,cv2.cvtColor((a/255.).astype('f4'),cv2.COLOR_RGB2LAB)
_,m,L=le(ref); p=L[m]; c=np.arange(2,98,4); T=[np.array([np.median(p[np.abs(p[:,0]-x)<5,k]) if (np.abs(p[:,0]-x)<5).sum()>50 else np.nan for x in c]) for k in (1,2)]
for t in T: g=np.isnan(t); t[g]=np.interp(c[g],c[~g],t[~g])
for q in sys.argv[3].split(','):
    v,f=(q.split(':')+['.8'])[:2]; a,m,L=le(v); s=cv2.GaussianBlur(L,(0,0),3); ea,eb=[np.interp(s[...,0],c,t) for t in T]
    w=np.clip((eb-s[...,2])/4,0,1)*float(f)*cv2.GaussianBlur(m.astype('f4'),(0,0),1); o=L.copy(); o[...,1]+=w*np.maximum(ea-s[...,1],0); o[...,2]+=w*(eb-s[...,2])
    Image.fromarray((np.clip(cv2.cvtColor(o,cv2.COLOR_LAB2RGB),0,1)*255).astype(np.uint8)).save(f'm3d/{n}/r_{v}.png'); print(v,'pontos frios %.0f%%'%(100*(w[m]>.2).mean()),L[m].mean(0).round(1),'->',o[m].mean(0).round(1))
