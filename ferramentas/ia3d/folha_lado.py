# folha_lado.py nome : desenho da frente | 3 ângulos do jogo | desenho das costas -> aprovados/<nome>_alta.jpg
import sys; from PIL import Image
n=sys.argv[1]; H=900; F=(120,124,112); L=[]
def des(p):
    i=Image.open(p).convert('RGBA'); i=i.crop(i.getbbox()); r=Image.new('RGB',i.size,F); r.paste(i,(0,0),i); k=(H-20)/r.height; r=r.resize((int(r.width*k),H-20),Image.LANCZOS); t=Image.new('RGB',(r.width+20,H),F); t.paste(r,(10,10)); L.append(t)
for p in (f'm3d/{n}/malha_recorte.png',*[f'bichos/q/{n}/idle_{d}_00.png' for d in ('S','SE','NW')],f'm3d/{n}_atras/malha_recorte.png'): des(p)
t=Image.new('RGB',(sum(x.width for x in L),H)); p=0
for x in L: t.paste(x,(p,0)); p+=x.width
t.save(f'aprovados/{n}_alta.jpg',quality=92); print(t.size)
