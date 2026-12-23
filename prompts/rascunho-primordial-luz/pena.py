# pena dourada pintada: cálamo, barbas com brilho e falhas, ponta em chama
from PIL import Image; import numpy as np, os
W,H=1024,320; X,Y=np.meshgrid(np.linspace(0,1,W),np.linspace(-1,1,H)); r=np.random.default_rng(5)
eixo=.22*np.sin(X*2.6)-.10; y=Y-eixo; t=np.clip((X-.13)/.83,0,1); w=.62*np.sin(np.pi*np.clip(t,0,1)**.62)**.75*(1-.25*t)
lado=np.where(y>0,1.12,.80); u=np.abs(y)/np.maximum(w*lado,1e-3); fase=(X*1.0-np.abs(y)*.16)*46
tab=r.random(400); ruido=np.interp(fase%400,np.arange(400),tab); fino=.5+.5*np.sin(fase*6.283)
corte=np.zeros_like(X)
for c in (.34,.52,.63,.80): corte=np.maximum(corte,np.exp(-((X-np.abs(y)*.30-c+.06)/.006)**2)*np.clip(u*1.6-.35,0,1))
borda=1.0-.16*ruido-.10*(tab[(fase*3%400).astype(int)])
a=np.clip((borda-u)*14,0,1)*(1-corte)*(t>0)*(t<1)
lum=.40+.28*fino*(.4+.6*u)+.28*(1-u)+.20*np.where(y>0,1,-.3); lum=np.clip(lum,0,1)
xs=[0,.25,.5,.75,1]; k=np.array([(.45,.16,.01),(.88,.45,.05),(1,.72,.20),(1,.90,.55),(1,1,.94)]); g=np.stack([np.interp(lum,xs,k[:,i]) for i in range(3)],2)
tq=np.clip((t-.62)*2.2,0,.75)[...,None]*np.clip(u,0,1)[...,None]; g=g*(1-tq)+np.array([.30,.95,.85])*tq*(.6+.5*lum[...,None])
cal=np.clip((.034*(1.15-X)-np.abs(y))*90,0,1)*(X>.02)*(X<.93); g=g*(1-cal[...,None])+np.array([1,.99,.9])*cal[...,None]; a=np.maximum(a,cal)
Image.fromarray((np.dstack([np.clip(g,0,1),a])*255).astype('uint8'),'RGBA').resize((256,80),Image.LANCZOS).save(os.path.dirname(os.path.abspath(__file__))+'/pena.webp',quality=94)
