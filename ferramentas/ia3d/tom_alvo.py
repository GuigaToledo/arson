# tom_alvo.py nome [força .65] : traz luz e cor das vistas (esq dir ba bb atras) para as do desenho da frente, mantendo os detalhes. Parte sempre de antes/ (pode repetir)
import sys,os,shutil,cv2,numpy as np
from PIL import Image
n=sys.argv[1]; f=float(sys.argv[2]) if len(sys.argv)>2 else .65; d=f'm3d/{n}/'; os.makedirs(d+'antes',exist_ok=True); L=lambda a:cv2.cvtColor((a/255.).astype('f4'),cv2.COLOR_RGB2LAB)
fr=np.array(Image.open(d+'malha_recorte.png').convert('RGBA')); A=L(fr[...,:3])[cv2.erode((fr[...,3]>200).astype(np.uint8),np.ones((5,5),np.uint8))>0]; u=np.linspace(2,98,25)
for v in ('esq','dir','ba','bb','atras'):
    p=d+f'r_{v}.png'; q=d+f'antes/r_{v}.png'
    if not os.path.exists(q): shutil.copy(p,q)
    im=Image.open(q); a=np.array(im.convert('RGB')); m=np.array(Image.open(d+f'v_{v}.png').convert('RGBA').resize(a.shape[1::-1]))[...,3]>200; m=cv2.erode(m.astype(np.uint8),np.ones((7,7),np.uint8))>0; B=L(a); b=B[m]; o=B.copy()
    for k in range(3): s=np.maximum.accumulate(np.percentile(b[:,k],u)+np.arange(25)*1e-3); o[...,k]+=np.interp(B[...,k],s,np.percentile(A[:,k],u)-s)*(f if k==0 else .9)
    o=np.clip(cv2.cvtColor(o.astype('f4'),cv2.COLOR_LAB2RGB),0,1)*255; bg=np.abs(a.astype(int)-178).max(2)<5; o[bg]=a[bg]; o=o.astype(np.uint8)
    if im.mode=='RGBA': o=np.dstack([o,np.array(im)[...,3]])
    Image.fromarray(o).save(p); print(v,'luz %.0f -> %.0f'%(b[:,0].mean(),L(o[...,:3])[m][:,0].mean()))
