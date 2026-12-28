# tronco.py nome baixo alto braco : recorta só o tronco com os braços (altura baixo..alto; braço = distância do meio a partir da qual desce até a mão) e amplia para o gerador 3D
import sys,json,numpy as np
from PIL import Image
n,b,t,l=sys.argv[1],*map(float,sys.argv[2:5]); im=np.array(Image.open(f'm3d/{n}/malha_recorte.png').convert('RGBA')); a=im[...,3]>127; y,x=np.where(a); y0,y1,cx=y.min(),y.max(),(x.min()+x.max())/2; H=y1-y0; Y,X=np.mgrid[0:im.shape[0],0:im.shape[1]]; h=(y1-Y)/H; dx=np.abs(X-cx)/H
m=a&(h<t)&((h>b)|((dx>l)&(h>.25))); im[...,3]=np.where(m,255,0); y,x=np.where(m); c=(int(x.min()),int(y.min()),int(x.max())+1,int(y.max())+1); r=Image.fromarray(im).crop(c); k=1000/max(r.size); r=r.resize((int(r.width*k),int(r.height*k)),Image.LANCZOS); o=Image.new('RGBA',(1100,1100),(255,255,255,0)); o.paste(r,((1100-r.width)//2,(1100-r.height)//2)); o.save(f'desenhos/{n}_tronco.png'); json.dump({'caixa':c,'cx':cx,'k':k},open(f'm3d/{n}/tronco.json','w')); print(c,k)
