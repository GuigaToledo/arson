# verso_cajado.py : verso próprio do cajado do xamã (crânio liso por trás, corda e cabo no lugar da boca) -> m3d/cajado_tribal/verso_cheia.png
import cv2,numpy as np
d='m3d/cajado_tribal/'; g=cv2.imread(d+'frente_cheia.png').astype(np.float32); s=1000/473; X=lambda x:int(round(339+x/s)); Y=lambda y:int(round(82+y/s)); o=g.copy()
def poe(o,peca,x0,y0,pol,bl):
    f=o.copy(); h,w=peca.shape[:2]; f[y0:y0+h,x0:x0+w]=peca; m=np.zeros(o.shape[:2],np.uint8); cv2.fillPoly(m,[np.array([(X(a),Y(b)) for a,b in pol],np.int32)],255); v=np.zeros_like(m); v[y0:y0+h,x0:x0+w]=255; a=cv2.GaussianBlur(cv2.min(m,v).astype(np.float32)/255,(0,0),bl)[...,None]; return o*(1-a)+f*a
osso=g[Y(175):Y(285),X(340):X(590)]; e=np.concatenate([osso[::-1],osso,osso[::-1],osso],0); lum=np.linspace(1,.72,len(e))[:,None,None]; e=cv2.resize(e*lum,(X(660)-X(260),len(e)))
o=poe(o,e,X(260),Y(280),[(300,285),(620,285),(640,330),(600,420),(585,520),(560,640),(545,700),(380,700),(355,640),(345,520),(320,420),(285,330)],1.5)
corda=g[Y(765):Y(935),X(385):X(545)]; n=3; c=np.concatenate([corda]*n,0); y1=Y(765); c=c[-(y1-Y(470)):]
o=poe(o,c,X(385),y1-len(c),[(390,480),(540,480),(545,775),(385,775)],1.0)
o=np.clip(o,0,255).astype(np.uint8); cv2.imwrite(d+'verso_cheia.png',o); c=o[82:555,339:773]; cv2.imwrite('m3d/v.jpg',cv2.resize(c,None,fx=s,fy=s,interpolation=cv2.INTER_CUBIC))
