# fênix aprovada (prompts/fenix-frente-costas.jpeg, pose de asas abertas) -> dourada da aurora, com transparência
from PIL import Image; import numpy as np, os
A=os.path.dirname(os.path.abspath(__file__)); im=Image.open(A+'/../fenix-frente-costas.jpeg').convert('RGB'); w,h=im.size
a=np.asarray(im.crop((0,0,w//2,h//2)),float)/255; v=a.max(2); al=np.clip((v-.045)/.22,0,1); lum=np.clip(a@[.45,.40,.15]*1.0,0,1)
xs=[0,.10,.28,.52,.80,1]; k=np.array([(.30,.07,.0),(.66,.24,.02),(1,.56,.06),(1,.80,.26),(1,.93,.58),(1,1,.94)])
g=np.stack([np.interp(lum,xs,k[:,i]) for i in range(3)],2)
tq=np.clip((a[...,2]-a[...,0])*2.6,0,1)[...,None]*.50*np.clip(lum*1.8,0,1)[...,None]; g=g*(1-tq)+np.stack([lum*.55,lum*1.25,lum*1.15],2).clip(0,1)*tq
Image.fromarray((np.dstack([g,al])*255).astype('uint8'),'RGBA').resize((1024,683),Image.LANCZOS).save(A+'/fenix.webp',quality=92)
