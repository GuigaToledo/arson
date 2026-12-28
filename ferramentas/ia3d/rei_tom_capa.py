# iguala o tom da capa ao marrom da ombreira nas vistas já repintadas (tira o vermelho do pelo)
import re,numpy as np,cv2,os,shutil
from PIL import Image
d='m3d/rei_goblin/'; s=open(d+'limpa.py',encoding='utf8').read(); G={}; exec(s[s.index('CL=['):s.index('F=[')],{'np':np,'cv2':cv2},G)
def masc(p,s,k=1.2,o=212): m=np.zeros((1024,1024),np.uint8); cv2.fillPoly(m,[np.array([(x*k+o,y*k) for x,y in p],np.int32)],255); return cv2.GaussianBlur(cv2.erode(m,np.ones((7,7),np.uint8)),(0,0),s)[...,None]/255.
A=[(275,120),(425,120),(465,135),(520,185),(520,208),(440,214),(350,222),(260,214),(180,208),(180,185),(235,135)]
for k,M in [('atras',masc(A,2.5,1024/700,0))]+[(k,masc(G['Q'][k][0],2.5)) for k in ('dir','esq','ba','bb')]:
    f=d+f'r_{k}.png'; b=d+f'antes/tom_{k}.png'; os.path.exists(b) or shutil.copy(f,b); a=np.array(Image.open(b)).astype(float); v=a[...,:3]; l=(v@[.3,.59,.11])[...,None]; q=v[...,:1]/np.maximum(v[...,1:2],1); W=M*np.clip((q-1.42)/.25,0,1); c=np.array([104,70,52])/78.2*l; a[...,:3]=np.clip(v*(1-W)+c*W,0,255); Image.fromarray(a.astype(np.uint8)).save(f); print(k,int((W>.5).sum()))
