# apruma.py nome_semente [angulo] : põe em pé o desenho de arma que veio inclinado e tira a sombra do chão (sobra solta); original em m3d/tmp_v
import sys,shutil,os,numpy as np,cv2
from PIL import Image
from gera_recorte import recorta
n=sys.argv[1]; p=f'desenhos/{n}.png'; c=f'm3d/tmp_v/{n}_torta.png'
if not os.path.exists(c): shutil.copy(p,c)
r=recorta(c); r=[x for x in r if x.mode=='RGBA'][0] if isinstance(r,tuple) else r
A=np.array(r); m=(A[...,3]>127).astype(np.uint8); y,x=np.nonzero(m); w,v=np.linalg.eigh(np.cov(np.stack([x,y]))); d=v[:,1]*np.sign(v[1,1]); ang=float(sys.argv[2]) if len(sys.argv)>2 else np.degrees(np.arctan2(d[0],d[1])); print('inclinacao',round(ang,1))
q=r.rotate(-ang,Image.BICUBIC,expand=True); q=q.crop(q.getchannel('A').point(lambda t:255*(t>127)).getbbox()); k=min(980/q.height,980/q.width); q=q.resize((round(q.width*k),round(q.height*k)),Image.LANCZOS)
o=Image.new('RGBA',(1024,1024),(190,190,190,0)); o.paste(q,((1024-q.width)//2,(1024-q.height)//2)); o.save(p)
f=Image.new('RGB',o.size,(110,110,110)); f.paste(o,(0,0),o); f.save('m3d/tmp_v/ap.png')
