# compara_hd.py nome : desenho | quadro de hoje no jogo | quadros novos, todos na altura em que aparecem na tela com zoom máximo -> m3d/v.jpg
import sys,json; sys.path.insert(0,'.'); from nitido import acaba
from PIL import Image
n=sys.argv[1]; G='C:/Claude Jobs/arson-servidor/godot/assets/monstros/'+n+'/'; H=880; L=[]
def j(a): a=a.convert('RGBA'); a=a.crop(a.getbbox()); return a.resize((round(a.width*H/a.height),H),Image.LANCZOS)
L.append(j(Image.open(f'm3d/{n}/malha_recorte.png')))
try: s=json.load(open(G+'sprites.json')); i=s['anims']['idle']; x,y,w,h,_,_=i['recortes'][i['n']*2]; L.append(j(Image.open(G+'idle.webp').crop((x,y,x+w,y+h))))
except Exception as e: print('sem atual',e)
for d in ('S','SE','NW'): a=acaba(Image.open(f'bichos/q_hd/{n}/idle_{d}_00.png')); b=a.crop(a.getbbox()); print(d,b.size); L.append(j(a))
o=Image.new('RGB',(sum(a.width for a in L)+20*len(L),H+20),(120,124,112)); x=10
for a in L: o.paste(a,(x,10),a); x+=a.width+20
o.save('m3d/v.jpg',quality=93); print(o.size)
