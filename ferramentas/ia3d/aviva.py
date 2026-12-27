# aviva.py <pasta das folhas> <saida> [saturação] [gama] : devolve a cor que o render tira e abre as sombras
import sys,os,shutil,numpy as np
from PIL import Image
a,b=sys.argv[1:3]; s=float(sys.argv[3]) if len(sys.argv)>3 else 1.6; g=float(sys.argv[4]) if len(sys.argv)>4 else .82; shutil.rmtree(b,ignore_errors=True) if os.path.basename(b)=='jogo' else None; os.makedirs(b,exist_ok=True)
for f in os.listdir(a):
    if not f.endswith('.webp'): shutil.copy(f'{a}/{f}',b); continue
    p=np.asarray(Image.open(f'{a}/{f}').convert('RGBA')).astype('f4'); c=p[...,:3]/255; l=(c@np.array([.3,.59,.11],'f4'))[...,None]; c=np.clip(l+(c-l)*s,0,1); l2=l**g; c=np.clip(c*(l2/np.maximum(l,1e-3)),0,1); p[...,:3]=c*255; Image.fromarray(p.astype('u1')).save(f'{b}/{f}',lossless=True)
