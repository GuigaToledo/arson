# regua.py nome... : desenhos com régua de altura (0 pé, 1 topo) e de largura, para marcar queixo e pescoço -> m3d/v.jpg
import sys,os,glob,numpy as np
from PIL import Image,ImageDraw
L=sys.argv[1:]; o=Image.new('RGB',(500*min(4,len(L)),640*((len(L)+3)//4)),(178,178,178)); g=ImageDraw.Draw(o)
for i,n in enumerate(L):
    f=f'm3d/{n}/malha_recorte.png'; a=Image.open(f).convert('RGBA'); b=a.getbbox(); H=b[3]-b[1]; cx=(b[0]+b[2])/2; X,Y=i%4*500,i//4*640; q=.52*H; k=620/(.62*H); c=a.crop((int(cx-250/k),int(b[1]-.02*H),int(cx+250/k),int(b[1]+.60*H))); c=c.resize((500,int(c.height*k)),Image.LANCZOS); o.paste(c,(X,Y),c)
    for h in np.arange(.4,1.0,.05): y=Y+(1-h+.02)*H*k; g.line((X,y,X+500,y),fill=(0,0,255) if round(h*100)%10==0 else (120,120,255)); g.text((X+2,y-11),'%.2f'%h,fill=(0,0,0))
    for d in np.arange(-.3,.31,.1): x=X+250+d*H*k; g.line((x,Y,x,Y+640),fill=(0,150,0)); 
    g.text((X+200,Y+4),n,fill=(200,0,0))
o.save('m3d/v.jpg',quality=92)
