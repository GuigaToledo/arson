# acerta a cor das folhas que saem de necro_pecas.py: python trata.py <pasta das folhas>
import sys,numpy as np
from PIL import Image
for n in ('corvo','praga','casulo','caco','elo','costela'):
    a=np.asarray(Image.open(sys.argv[1]+'/%s.webp'%n).convert('RGBA')).astype(float); c=a[...,:3]; mx=c.max(-1); mn=c.min(-1); l=c.mean(-1)
    if n in ('casulo','caco'):   # cristal só vermelho, com brilho rosado em vez de creme
        b=np.minimum(c[...,2],c[...,0]*.10+mn*.75); g=np.maximum(np.minimum(c[...,1],c[...,0]),mn*.9); c=np.stack([c[...,0]*1.05,g*.85,b*.8],-1); k=np.clip(c[...,1]/110-.35,0,1)[...,None]; c=c*(1-k)+np.stack([c[...,0]*.98,c[...,1]*.42,c[...,2]*.40],-1)*k
    elif n=='praga':             # asa escura de inseto, meio transparente, em vez de asa branca
        k=np.clip((l-70)/60,0,1)*np.clip(1-(mx-mn)/np.maximum(mx,1)*1.6,0,1); k=k[...,None]; w=np.stack([l*.30+10,l*.255+7,l*.20+6],-1); c=c*(1-k)+w*k; a[...,3]*=1-.35*k[...,0]
    elif n=='elo':               # ferro velho e escuro
        c=np.stack([l*.50,l*.44,l*.56],-1)+c*[.10,.05,.14]; c=np.where(c>95,95+(c-95)*.9,c)
    elif n=='costela':           # osso sem o reflexo rosa
        c=np.stack([c[...,0],c[...,1],np.minimum(c[...,2],c[...,1]*.92)],-1); m=c[...,0]>c[...,1]*1.12; s=(c[...,0]<c[...,1]*2.2)&m; c[...,0]=np.where(s,c[...,1]*1.12,c[...,0])
    a[...,:3]=np.clip(c,0,255); Image.fromarray(np.clip(a,0,255).astype('uint8')).save(__file__.replace('\\','/').rsplit('/',1)[0]+'/pecas/%s.webp'%n,quality=90)
