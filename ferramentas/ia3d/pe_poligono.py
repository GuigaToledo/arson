# pe_poligono.py : tira sombra do pé com polígonos à mão. Coordenadas: faixa dos 16% de baixo do recorte (m3d/tmp_v/rec/<n>_recorte.png) encaixada em 740x190
from PIL import Image,ImageDraw
import numpy as np,json,sys
T=json.load(open(sys.argv[1])); o=Image.new('RGB',(1500,200*((len(T)+1)//2)),(255,0,255))
for j,(n,L) in enumerate(T.items()):
    r=Image.open(f'm3d/tmp_v/rec/{n}_recorte.png').convert('RGBA'); b=r.getchannel('A').point(lambda t:255*(t>127)).getbbox(); h=b[3]-b[1]; y0=int(b[3]-.16*h); s=min(740/(b[2]-b[0]),190/(b[3]-y0)); a=np.array(r); m=Image.new('L',r.size,0)
    for p in L: ImageDraw.Draw(m).polygon([(b[0]+x/s,y0+y/s) for x,y in p],fill=255)
    a[...,3][np.array(m)>0]=0; q=Image.fromarray(a); q.save(f'desenhos/{n}.png'); c=q.crop((b[0],y0,b[2],b[3])); c=c.resize((int(c.width*s),int(c.height*s))); o.paste(c,(750*(j%2),200*(j//2)),c)
o.save('m3d/v1.jpg')
