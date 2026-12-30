# recorte_claro.py desenho.png [limite 7] : corpo branco em fundo claro: recorte pelo fundo liso medido só nas bordas da imagem; grava o contorno no próprio desenho (transparência), que o gerador passa a usar
import sys,shutil,numpy as np,cv2
from PIL import Image
p=sys.argv[1]; li=float(sys.argv[2]) if len(sys.argv)>2 else 7; im=np.array(Image.open(p).convert('RGB')); h,w=im.shape[:2]; g=cv2.GaussianBlur(im.astype(np.float32),(0,0),1.2); Y,X=np.mgrid[0:h,0:w]/float(h); T=np.stack([np.ones_like(X),X,Y,X*X,X*Y,Y*Y],-1); b=(X<.13)|(X>w/h-.13)|(Y<.035); chao=Y>.90
def acha(b,k=3):
    for _ in range(k): K=np.linalg.lstsq(T[b][::5],g[b][::5],rcond=None)[0]; r=np.abs(g-T@K).max(2); b=(cv2.dilate((r>li).astype(np.uint8),np.ones((9,9),np.uint8))==0)&~chao|(b&(r<li))
    return r
r=acha(b&~chao); s=g.max(2)-g.min(2); e=(r>li)&~chao; dark=(g.mean(2)<(150 if p.count('costas') else 140)); e|=chao&(dark|(g.mean(2)>205)); e=cv2.morphologyEx(e.astype(np.uint8),cv2.MORPH_CLOSE,np.ones((5,5),np.uint8)); e=cv2.morphologyEx(e,cv2.MORPH_OPEN,np.ones((5,5),np.uint8)); n,l,q,_=cv2.connectedComponentsWithStats(e); a=l==1+np.argmax(q[1:,4]); n,l,q,_=cv2.connectedComponentsWithStats((~a).astype(np.uint8)); a=~np.isin(l,[k for k in range(1,n) if q[k,4]>h*w*.0004]); print('corpo %.1f%% do quadro'%(100*a.mean()))
Image.fromarray(np.dstack([im,a.astype(np.uint8)*255])).save(p)
