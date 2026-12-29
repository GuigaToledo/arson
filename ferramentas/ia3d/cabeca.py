# cabeca.py nome queixo largura_pescoco : recorta só a cabeça do desenho (com o pescoço) e amplia, para o gerador 3D gastar toda a definição nela
import sys,os,json,cv2,numpy as np
from PIL import Image
TETO=float(os.environ.get('TETO','9')); n,q,l=sys.argv[1],float(sys.argv[2]),float(sys.argv[3]); L=float(sys.argv[4]) if len(sys.argv)>4 else 9; im=np.array(Image.open(f'm3d/{n}/malha_recorte.png').convert('RGBA')); a=im[...,3]>127; y,x=np.where(a); y0,y1,cx=y.min(),y.max(),(x.min()+x.max())/2; H=y1-y0; Y,X=np.mgrid[0:im.shape[0],0:im.shape[1]]; h=(y1-Y)/H; dx=np.abs(X-cx)/H
m=a&(h>q)&(h<TETO)&(((h>q+float(os.environ.get('ORELHA','.07')))&(dx<L))|(dx<l))
if os.path.exists(f'm3d/{n}/cabeca_borda.json'): # contorno à mão (barba, presas): [y a partir de onde vale, pontos]
    yb,pt=json.load(open(f'm3d/{n}/cabeca_borda.json')); pm=np.zeros(a.shape,np.uint8); cv2.fillPoly(pm,[np.round(np.array(pt)*16).astype(np.int32)],1,shift=4); m=(m&(Y<yb))|(a&(pm>0)&(Y>=yb))
_,cc=cv2.connectedComponents(m.astype(np.uint8)); m=cc==np.bincount(cc[m]).argmax(); im[...,3]=np.where(m,255,0); y,x=np.where(m); c=(int(x.min()),int(y.min()),int(x.max())+1,int(y.max())+1); r=Image.fromarray(im).crop(c); k=1000/max(r.size); r=r.resize((int(r.width*k),int(r.height*k)),Image.LANCZOS); o=Image.new('RGBA',(1100,1100),(255,255,255,0)); o.paste(r,((1100-r.width)//2,(1100-r.height)//2)); o.save(f'desenhos/{n}_cabeca.png'); json.dump({'caixa':c,'corpo':[int(v) for v in (y0,y1)],'cx':cx,'k':k},open(f'm3d/{n}/cabeca.json','w')); print(c,k)
