# ver_desenhos.py nome_semente ... : desenhos lado a lado com a cabeça ampliada -> m3d/v.jpg
import sys,os
from PIL import Image
L=[f'desenhos/{n}.png' for n in sys.argv[1:] if os.path.exists(f'desenhos/{n}.png')]; o=Image.new('RGB',(700*len(L),900),(190,190,190))
for i,f in enumerate(L):
    a=Image.open(f).convert('RGB'); o.paste(a.resize((700,700)),(i*700,200)); o.paste(a.crop((392,20,632,260)).resize((300,300),3),(i*700,0))
o.save('m3d/v.jpg',quality=92); print(L)
