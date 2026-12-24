# conjuntos_reflexo.py <pasta de fotos> [peças]: aponta os quadros em que a peça tem muito pixel quase branco e sem cor (reflexo)
import sys,json,glob,os
import numpy as np
from PIL import Image
P=(sys.argv[2] if len(sys.argv)>2 else 'mochila').split('+'); R=[]
for j in sorted(glob.glob(sys.argv[1]+'/todas_*.json')):
    im=None
    for c in json.load(open(j)):
        if c[0] not in P: continue
        im=im or Image.open(j[:-5]+'.png').convert('RGBA'); l,d,X,Y,x0,y0,x1,y1=c[:8]
        w,h=(x1-x0,y1-y0); a=np.asarray(im.crop((int(X),int(Y),int(X+w),int(Y+h)))).astype(float)
        if a.size==0: continue
        o=a[...,3]>200; n=o.sum(); b=(a[...,:3].min(-1)>175)&o; R.append((b.sum()/max(n,1),int(b.sum()),os.path.basename(j)[6:-5],l,d))
R.sort(reverse=True); print(sys.argv[1].split('/')[-1],len(R),[(round(a*100,1),*r) for a,*r in R[:6]])
