# alinha_costas.py nome : ajusta o desenho das costas ao contorno do corpo visto de trás (v_atras.png) -> r_atras.png (pintura no lugar certo) e fluxo.npz (para a forma 3D)
import os,sys,numpy as np,cv2
from PIL import Image
from gera_recorte import recorta
n=sys.argv[1]; d=f'm3d/{n}/'; S=512
g=np.array(Image.open(f'desenhos/{n}_costas.png').convert('RGB')); R=g.shape[0]; _,rg=recorta(f'desenhos/{n}_costas.png'); rg=np.array(rg); al=rg[...,3]>127; y,x=np.where(al); q,w=(y.min()+y.max())//2,(x.min()+x.max())//2; _,_,_,p0=cv2.minMaxLoc(cv2.matchTemplate(g,rg[q-60:q+60,w-60:w+60,:3],cv2.TM_CCOEFF_NORMED)); ox,oy=p0[0]-(w-60),p0[1]-(q-60)
m2=np.zeros(g.shape[:2],np.uint8); m2[y+oy,x+ox]=1; v=np.array(Image.open(d+'v_atras.png').convert('RGBA')); m1=(v[...,3]>127).astype(np.uint8)
def cx(m): y,x=np.where(m); return np.array([x.min(),y.min(),x.max()+1,y.max()+1],float)
b1,b2=cx(m1),cx(m2); ks=(b2[2:]-b2[:2])/(b1[2:]-b1[:2]); ks[0]=(ks[0]+ks[1])/2; c1,c2=(b1[:2]+b1[2:])/2,(b2[:2]+b2[2:])/2; print('caixas',b1,b2,'escala',ks)
Y,X=np.mgrid[0:R,0:R].astype(np.float32); bx,by=((X-c1[0])*ks[0]+c2[0]).astype(np.float32),((Y-c1[1])*ks[1]+c2[1]).astype(np.float32)      # posição inicial no desenho para cada ponto do corpo
sd=lambda m:np.clip(cv2.distanceTransform(m,cv2.DIST_L2,5)-cv2.distanceTransform(1-m,cv2.DIST_L2,5),-60,60)/60
def canais(rgb,m):
    a=np.where(m[...,None]>0,rgb,200).astype(np.float32); lab=cv2.cvtColor(cv2.GaussianBlur(a,(0,0),5)/255,cv2.COLOR_RGB2LAB); return np.dstack([sd(m)*1.6,lab[...,0:1]/90,lab[...,1:]/70]).astype(np.float32)
I1=canais(v[...,:3],m1); I2=canais(g,m2); u=np.zeros((R,R,2),np.float32)
for esc,it,sig in ((8,60,2.2),(4,60,2.4),(2,40,2.6)):
    r=R//esc; A=cv2.resize(I1,(r,r),interpolation=cv2.INTER_AREA); B=cv2.resize(I2,(r,r),interpolation=cv2.INTER_AREA); U=cv2.resize(u,(r,r))/esc; bX,bY=cv2.resize(bx,(r,r))/esc,cv2.resize(by,(r,r))/esc
    for _ in range(it):
        W=cv2.remap(B,bX+U[...,0],bY+U[...,1],cv2.INTER_LINEAR,borderMode=cv2.BORDER_REPLICATE); D=W-A; gx,gy=np.gradient(W,axis=1),np.gradient(W,axis=0); nu=(gx**2+gy**2).sum(2)+(D**2).sum(2)*.25+1e-4; U=U-np.dstack([(D*gx).sum(2)/nu,(D*gy).sum(2)/nu]); U=cv2.GaussianBlur(U,(0,0),sig)
    u=cv2.resize(U.astype(np.float32),(R,R))*esc
MX,MY=bx+u[...,0],by+u[...,1]; o=cv2.remap(g,MX,MY,cv2.INTER_LANCZOS4,borderMode=cv2.BORDER_REPLICATE); mw=cv2.remap(m2,MX,MY,cv2.INTER_NEAREST); print('contorno igual: antes %.3f depois %.3f'%tuple((m1&k).sum()/(m1|k).sum() for k in (cv2.remap(m2,bx,by,cv2.INTER_NEAREST),mw)))
# tom: perto do contorno, frente e costas são o mesmo material (pele, pano, metal); a diferença de cor dali corrige a região inteira; m3d/<nome>/tom.txt = força (materiais misturados: .2)
fr=np.array(Image.open(d+'malha_recorte.png').convert('RGBA')); fy,fx=np.where(fr[...,3]>127); f0=np.array([fx.min(),fy.min(),fx.max()+1,fy.max()+1],float); kx,ky=(f0[2]-f0[0])/(b1[2]-b1[0]),(f0[3]-f0[1])/(b1[3]-b1[1]); fX,fY=(f0[2]-(X-b1[0])*kx).astype(np.float32),(f0[1]+(Y-b1[1])*ky).astype(np.float32)
FR=cv2.remap(fr[...,:3],fX,fY,cv2.INTER_AREA if 0 else cv2.INTER_LINEAR); fm=cv2.remap((fr[...,3]>127).astype(np.uint8),fX,fY,cv2.INTER_NEAREST); lab=lambda q:cv2.cvtColor(q.astype(np.float32)/255,cv2.COLOR_RGB2LAB)
am=cv2.erode(mw&fm&m1,np.ones((7,7),np.uint8)); bd=am*(cv2.distanceTransform(mw&fm&m1,cv2.DIST_L2,5)<R*.035); LF,LO=lab(FR),lab(o); wq=bd.astype(np.float32); den=cv2.GaussianBlur(wq,(0,0),R*.035)+1e-4; dif=np.dstack([cv2.GaussianBlur(wq*(LF[...,k]-LO[...,k]),(0,0),R*.035)/den for k in range(3)]); dif=np.clip(dif,[-14,-22,-22],[14,22,22]); dif[...,0]*=.7; dif*=float(open(f'm3d/{sys.argv[1]}/tom.txt').read()) if os.path.exists(f'm3d/{sys.argv[1]}/tom.txt') else 1; print('tom corrigido (L,a,b):',np.abs(dif[am>0]).mean(0).round(1))
o=(np.clip(cv2.cvtColor((LO+dif*.9).astype(np.float32),cv2.COLOR_LAB2RGB),0,1)*255).astype(np.uint8)
o[mw==0]=np.median(g[:30],(0,1)); Image.fromarray(o).save(d+'r_atras.png'); Image.fromarray(mw*255).save(d+'r_atras_m.png'); np.savez(d+'fluxo.npz',mx=MX,my=MY)
f=np.where((m1>0)[...,None],v[...,:3],200).astype(np.uint8); k=np.where(fm[...,None]>0,FR,200).astype(np.uint8); Image.fromarray(np.hstack([k,g,o])).resize((1800,600)).save('m3d/v.jpg')
p_=f'm3d/{sys.argv[1]}/pos_costas.py'; os.path.exists(p_) and exec(open(p_,encoding='utf8').read(),{})  # retoque próprio do monstro nas costas alinhadas
