# ver_quadros.py nome : amostra dos quadros finais (7 ações, 4 direções) -> m3d/tmp_v/mq.jpg
import sys,glob
from PIL import Image
n0=sys.argv[1]; L=[]
for a in ('idle','walk','punch','kick','cast','damage','death'):
    for d in ('S','SE','E','N'):
        f=sorted(glob.glob(f'bichos/q/{n0}/{a}_{d}_*.png'))
        if f: L.append(f[len(f)//2 if a!='death' else -1])
n=8; o=Image.new('RGB',(n*300,-(-len(L)//n)*330),(120,124,112))
for i,f in enumerate(L):
    x=Image.open(f).convert('RGBA'); x=x.crop(x.getbbox()); k=min(290/x.width,320/x.height); x=x.resize((int(x.width*k),int(x.height*k))); o.paste(x,(i%n*300,i//n*330),x)
o.save('m3d/tmp_v/mq.jpg')
