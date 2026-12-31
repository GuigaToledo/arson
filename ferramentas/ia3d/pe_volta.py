# pe_volta.py nome_semente "x,y x,y ..." : devolve ao desenho a parte do pé que o tira_chao comeu (pontos no quadro da esquerda do chao.jpg, y a partir do topo da linha)
import sys,numpy as np,cv2
from PIL import Image
n=sys.argv[1]; a=np.array(Image.open(f'm3d/tmp_v/rec/{n}_recorte.png').convert('RGBA')); m=a[...,3]>127; y,x=np.where(m); y1=y.max(); H=y1-y.min(); x0=max(x.min()-8,0); yt=int(y1-.16*H); k=590/(min(x.max()+8,a.shape[1])-x0)
f=f'desenhos/{n}.png'; o=np.array(Image.open(f).convert('RGBA')); M=np.zeros(m.shape,np.uint8); P=np.array([[float(v) for v in p.split(',')] for p in sys.argv[2].split()]); cv2.fillPoly(M,[np.round((P/k+[x0,yt])*16).astype(np.int32)],1,shift=4)
o[...,3]=np.where((M>0)&m,a[...,3],o[...,3]); Image.fromarray(o).save(f); w=int(590/k); c=Image.fromarray(o).crop((x0,yt,x0+w,y1+6)); g=Image.new('RGB',c.size,(255,0,255)); g.paste(c,(0,0),c); g.resize((1180,int(1180*c.height/w))).save('m3d/v1.jpg')
