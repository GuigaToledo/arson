# ver_costas.py nome... : desenho da frente ao lado do desenho das costas -> m3d/costas.jpg
import sys,os
from PIL import Image
L=[n for n in sys.argv[1:] if os.path.exists(f'desenhos/{n}_costas.png')]; o=Image.new('RGB',(1300,900*len(L)),(178,178,178))
for i,n in enumerate(L):
    a=Image.open(f'm3d/{n}/malha_recorte.png').convert('RGBA'); a=a.crop(a.getbbox()); k=min(840/a.height,630/a.width); a=a.resize((int(a.width*k),int(a.height*k)),Image.LANCZOS); o.paste(a,(325-a.width//2,900*i+30),a)
    m=Image.open(f'm3d/{n}/v_atras.png').convert('RGBA').getbbox(); g=Image.open(f'desenhos/{n}_costas.png').convert('RGB'); k=min(840/(m[3]-m[1]),630/(m[2]-m[0])); g=g.resize((int(g.width*k),int(g.height*k)),Image.LANCZOS); cx=int((m[0]+m[2])/2*k); y=int(m[1]*k)-30; b=g.crop((cx-325,y,cx+325,y+900)); o.paste(b,(650,900*i))
o.save('m3d/costas.jpg',quality=93); print(L)
