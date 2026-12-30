# cranio.py nome h0 : careca clara recortada com degrau: fecha o corte no topo do crânio no recorte do desenho (malha_recorte.png), ANTES de cabeca_hd.sh. h0 = altura (fração) onde começa o topo
import sys,os,shutil,numpy as np,cv2
from PIL import Image
n,h0=sys.argv[1],float(sys.argv[2]); d=f'm3d/{n}/'; os.makedirs(d+'antes',exist_ok=True)
for f in ('malha_recorte.png',):
    if not os.path.exists(d+'antes/cr_'+f): shutil.copy(d+f,d+'antes/cr_'+f)
a=np.array(Image.open(d+'antes/cr_malha_recorte.png').convert('RGBA')); m=(a[...,3]>127).astype(np.uint8); y=np.where(m)[0]; y0,y1=y.min(),y.max(); yb=int(y1-(y1-y0)*h0); t=m[:yb].copy(); c=np.argwhere(t)[:,::-1].astype(np.int32); hu=np.zeros_like(t); cv2.fillConvexPoly(hu,cv2.convexHull(c),1); fal=np.zeros_like(m); fal[:yb]=hu&(1-t); fal2=cv2.dilate(fal,np.ones((5,5),np.uint8))&np.where(np.arange(len(m))[:,None]<yb,1,0).astype(np.uint8)&(m|fal)
q=cv2.inpaint(np.where(m[...,None]>0,a[...,:3],0).astype(np.uint8),(fal2|(1-m)*cv2.dilate(m,np.ones((9,9),np.uint8))).astype(np.uint8),4,cv2.INPAINT_TELEA); a[...,:3]=np.where(fal2[...,None]>0,q,a[...,:3]); a[...,3]=np.where(fal>0,255,a[...,3]); Image.fromarray(a).save(d+'malha_recorte.png'); print('desenho: pontos preenchidos',int(fal.sum()))
