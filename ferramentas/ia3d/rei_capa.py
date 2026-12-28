# Rei Goblin: capa inteira nas costas, com o pelo do próprio desenho -> m3d/rei_goblin/base_costas.png
import numpy as np,cv2
from PIL import Image
g=np.array(Image.open('desenhos/velhos/rei_goblin_costas_capa_v.png').convert('RGB')).astype(float); K=1024/700; r=np.random.default_rng(4); H,W=g.shape[:2]; Y,X=np.mgrid[0:H,0:W]
v=np.array(Image.open('m3d/rei_goblin/v_atras.png').convert('RGBA')).astype(float); al=v[...,3]>127
# contorno da capa: silhueta do modelo dentro da altura da capa; borda de baixo em tufos
xs=X[0]/K; u=(xs-349)/171; fundo=(224-14*np.abs(u)**2+5*np.interp(xs,np.arange(0,700,9),r.uniform(-1,1,78))+3*np.interp(xs,np.arange(0,700,4),r.uniform(-1,1,175)))*K
topo=np.interp(xs,[170,195,235,275,300,350,400,425,465,505,530],[186,160,140,124,118,122,118,124,140,160,186])*K
M=((Y>topo)&(Y<fundo)&(xs>174)&(xs<526)).astype(np.uint8); corpo=cv2.dilate((np.abs(g-g[5,5]).max(2)>28).astype(np.uint8),np.ones((3,3),np.uint8)); M&=corpo
# pelo: pedaços do saiote e da gola, em camadas de cima para baixo como telhas
F=[(int(a*K),int(b*K),int(c*K),int(d*K)) for a,b,c,d in ((285,385,75,62),(335,385,75,62),(300,420,75,62),(312,140,75,62),(320,165,68,58))]; o=g.copy(); s=np.zeros((H,W))
for y in np.arange(232,95,-17):
    for x in np.arange(160,530,30)+r.uniform(-8,8):
        a,b,w,h=F[r.integers(len(F))]; p=g[b:b+h,a:a+w]; p=p[:,::-1] if r.random()<.5 else p; q=(x-349)/171; ang=-q*32; R=cv2.getRotationMatrix2D((w/2,h/2),ang,1.12); p=cv2.warpAffine(p,R,(w,h),borderMode=cv2.BORDER_REFLECT)
        yy,xx=np.mgrid[0:h,0:w]; m=np.clip(1.25-np.hypot((xx-w/2)/(w*.42),(yy-h/2)/(h*.42)),0,1); m=np.clip(m*3,0,1)[...,None]; X0,Y0=int(x*K-w/2),int(y*K-h/2-20)
        x0,y0,x1,y1=max(X0,0),max(Y0,0),min(X0+w,W),min(Y0+h,H); c=slice(y0-Y0,y1-Y0),slice(x0-X0,x1-X0); o[y0:y1,x0:x1]=o[y0:y1,x0:x1]*(1-m[c])+p[c]*m[c]
sombra=np.clip((Y-fundo+26*K)/(26*K),0,1); o*=(1-.28*sombra)[...,None]; vert=(o[...,0]>o[...,1]*2.1)&(o[...,0]>110)
o[vert]=np.array([92,60,45])
pt=((Y>=fundo-3)&(xs>310)&(xs<390)&(Y<272*K)&(g[...,0]<g[...,1]*2.6)).astype(np.uint8); pt=cv2.dilate(pt,np.ones((13,13),np.uint8)); pt[(Y<fundo-6)]=0
g=cv2.inpaint(np.clip(g,0,255).astype(np.uint8),pt,9,cv2.INPAINT_TELEA).astype(float); g+=cv2.GaussianBlur(r.normal(0,1,(H,W)).astype(np.float32),(0,0),1.6)[...,None]*14*(pt[...,None]>0)
zz=((Y>=fundo-4)&(xs>285)&(xs<415)&(Y<275*K)).astype(np.float32); zz=cv2.GaussianBlur(zz,(0,0),3); lum=cv2.GaussianBlur((g@[.3,.59,.11]).astype(np.float32),(0,0),2); lum=np.clip(lum,72,105); zz=zz*np.clip((3.3-g[...,0]/np.maximum(g[...,1],1))/.8,0,1); g=g*(1-zz[...,None])+(np.array([192,48,43])[None,None]*(lum/88)[...,None])*zz[...,None]
G=np.clip(g,0,255).astype(np.uint8); p=G[40+300:40+390,150+215:150+325].copy(); pm=np.zeros(p.shape[:2],np.uint8); cv2.ellipse(pm,(55,45),(50,40),0,0,360,255,-1); g=cv2.seamlessClone(p,G,pm,(150+360,40+338),cv2.NORMAL_CLONE).astype(float)
mm=cv2.GaussianBlur(M.astype(np.float32),(0,0),1.4)[...,None]; z=g*(1-mm)+o*mm; baixo=np.clip(1-(Y-fundo)/(14*K),0,1)*(Y>=fundo)*corpo*(xs>200)*(xs<500); z*=(1-.4*baixo)[...,None]
Image.fromarray(np.clip(z,0,255).astype(np.uint8)).save('m3d/rei_goblin/base_costas.png'); Image.fromarray(np.clip(z,0,255).astype(np.uint8)).crop((150,40,870,540)).save('m3d/v.jpg')
