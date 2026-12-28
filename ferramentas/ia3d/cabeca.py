# cabeca.py nome queixo largura_pescoco : recorta só a cabeça do desenho (com o pescoço) e amplia, para o gerador 3D gastar toda a definição nela
import sys,json,numpy as np
from PIL import Image
n,q,l=sys.argv[1],float(sys.argv[2]),float(sys.argv[3]); im=np.array(Image.open(f'm3d/{n}/malha_recorte.png').convert('RGBA')); a=im[...,3]>127; y,x=np.where(a); y0,y1,cx=y.min(),y.max(),(x.min()+x.max())/2; H=y1-y0; Y,X=np.mgrid[0:im.shape[0],0:im.shape[1]]; h=(y1-Y)/H; dx=np.abs(X-cx)/H
m=a&(h>q)&((h>q+.07)|(dx<l)); im[...,3]=np.where(m,255,0); y,x=np.where(m); c=(int(x.min()),int(y.min()),int(x.max())+1,int(y.max())+1); r=Image.fromarray(im).crop(c); k=1000/max(r.size); r=r.resize((int(r.width*k),int(r.height*k)),Image.LANCZOS); o=Image.new('RGBA',(1100,1100),(255,255,255,0)); o.paste(r,((1100-r.width)//2,(1100-r.height)//2)); o.save(f'desenhos/{n}_cabeca.png'); json.dump({'caixa':c,'corpo':[int(v) for v in (y0,y1)],'cx':cx,'k':k},open(f'm3d/{n}/cabeca.json','w')); print(c,k)
