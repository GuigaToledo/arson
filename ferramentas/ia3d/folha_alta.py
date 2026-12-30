# folha_alta.py nome comparacao.jpg largura_do_desenho [foto.jpg x0 x1 y0 y1] : desenho | frente | costas | no jogo -> aprovados/<nome>_alta.jpg
import sys
from PIL import Image
n,c,w=sys.argv[1],Image.open(sys.argv[2]),int(sys.argv[3]); h=c.height; L=[c.crop((0,0,w,h))]
for d in ('S','NW'):
    x=Image.open(f'bichos/q/{n}/idle_{d}_00.png').convert('RGBA'); x=x.crop(x.getbbox()); k=(h-20)/x.height; x=x.resize((int(x.width*k),h-20)); t=Image.new('RGB',(x.width+20,h),(120,124,112)); t.paste(x,(10,10),x); L.append(t)
if len(sys.argv)>4: x0,x1,y0,y1=map(int,sys.argv[5:9]); j=Image.open(sys.argv[4]).crop((x0,y0,x1,y1)); L.append(j.resize((int(j.width*h/j.height),h)))
t=Image.new('RGB',(sum(x.width for x in L),h)); p=0
for x in L: t.paste(x,(p,0)); p+=x.width
t.save(f'aprovados/{n}_alta.jpg',quality=92); print(t.size)
