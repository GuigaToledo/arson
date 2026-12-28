# alinha_lados.py nome [vistas] : encaixa os lados repintados (r_esq/r_dir) no contorno exato do corpo (v_esq/v_dir) e acerta o tom pelas bordas, que já têm as cores da frente e das costas. Guarda o original em *_cru.png
import sys,os,shutil,numpy as np,cv2
from PIL import Image
from gera_recorte import recorta
n=sys.argv[1]; d=f'm3d/{n}/'
def caixa(m): y,x=np.where(m); return np.array([x.min(),y.min(),x.max()+1,y.max()+1],float)
sd=lambda m:np.clip(cv2.distanceTransform(m,cv2.DIST_L2,5)-cv2.distanceTransform(1-m,cv2.DIST_L2,5),-60,60)/60
lab=lambda q:cv2.cvtColor(q.astype(np.float32)/255,cv2.COLOR_RGB2LAB)
def canais(rgb,m,b=5): a=np.where(m[...,None]>0,rgb,200).astype(np.float32); l=lab(cv2.GaussianBlur(a,(0,0),b)); return np.dstack([sd(m)*1.6,l[...,0:1]/90,l[...,1:]/60]).astype(np.float32)
sai=[]
for nm in (sys.argv[2].split(',') if len(sys.argv)>2 else ('esq','dir')):
    f=d+f'r_{nm}.png'; cru=d+f'r_{nm}_cru.png'
    if not os.path.exists(cru) or os.path.getmtime(f)>os.path.getmtime(cru)+1 and not os.path.exists(d+f'r_{nm}_ok'): shutil.copy2(f,cru)
    g=np.array(Image.open(cru).convert('RGB')); R=g.shape[0]; rg=np.array(recorta(cru)[1]); y,x=np.where(rg[...,3]>127); q,w=(y.min()+y.max())//2,int(np.median(x)); _,_,_,p0=cv2.minMaxLoc(cv2.matchTemplate(g,rg[q-60:q+60,w-60:w+60,:3],cv2.TM_CCOEFF_NORMED)); m2=np.zeros((R,R),np.uint8); m2[np.clip(y+p0[1]-(q-60),0,R-1),np.clip(x+p0[0]-(w-60),0,R-1)]=1
    v=np.array(Image.open(d+f'v_{nm}.png').convert('RGBA')); m1=(v[...,3]>127).astype(np.uint8); b1,b2=caixa(m1),caixa(m2); k=(b2[3]-b2[1])/(b1[3]-b1[1]); Y,X=np.mgrid[0:R,0:R].astype(np.float32); c1,c2=(b1[:2]+b1[2:])/2,(b2[:2]+b2[2:])/2; c2[0]+=k*(np.median(np.where(m1)[1])-c1[0])-(np.median(np.where(m2)[1])-c2[0]) if 0 else 0
    bx,by=(X-c1[0])*k+c2[0],(Y-c1[1])*k+c2[1]; I1,I2=canais(v[...,:3],m1),canais(g,m2); u=np.zeros((R,R,2),np.float32)
    for esc,it,sig in ((8,80,2.2),(4,70,2.4),(2,40,2.8)):
        r=R//esc; z=lambda a:cv2.resize(a.astype(np.float32),(r,r),interpolation=cv2.INTER_AREA); A,B,U,bX,bY=z(I1),z(I2),z(u)/esc,z(bx)/esc,z(by)/esc
        for _ in range(it): W=cv2.remap(B,bX+U[...,0],bY+U[...,1],cv2.INTER_LINEAR,borderMode=cv2.BORDER_REPLICATE); D=W-A; gx,gy=np.gradient(W,axis=1),np.gradient(W,axis=0); nu=(gx**2+gy**2).sum(2)+(D**2).sum(2)*.25+1e-4; U=cv2.GaussianBlur(U-np.dstack([(D*gx).sum(2)/nu,(D*gy).sum(2)/nu]),(0,0),sig)
        u=cv2.resize(U.astype(np.float32),(R,R))*esc
    MX,MY=(bx+u[...,0]).astype(np.float32),(by+u[...,1]).astype(np.float32); o=cv2.remap(g,MX,MY,cv2.INTER_LANCZOS4,borderMode=cv2.BORDER_REPLICATE); mw=cv2.remap(m2,MX,MY,cv2.INTER_NEAREST); ini=cv2.remap(m2,bx.astype(np.float32),by.astype(np.float32),cv2.INTER_NEAREST)
    am=cv2.erode(mw&m1,np.ones((7,7),np.uint8)); bd=(am*(cv2.distanceTransform(mw&m1,cv2.DIST_L2,5)<R*.05)).astype(np.float32); LF,LO=lab(v[...,:3]),lab(o); den=cv2.GaussianBlur(bd,(0,0),R*.05)+1e-4; dif=np.dstack([cv2.GaussianBlur(bd*(LF[...,i]-LO[...,i]),(0,0),R*.05)/den for i in range(3)]); dif=np.clip(dif,[-12,-20,-20],[12,20,20]); dif[...,0]*=.7
    o2=(np.clip(cv2.cvtColor((LO+dif*.9).astype(np.float32),cv2.COLOR_LAB2RGB),0,1)*255).astype(np.uint8); o2[mw==0]=np.median(g[:30],(0,1)); Image.fromarray(o2).save(f); open(d+f'r_{nm}_ok','w').close(); sai+=[v[...,:3]*(m1[...,None]),g,o2]
    print(nm,'contorno antes %.3f depois %.3f'%tuple((m1&j).sum()/(m1|j).sum() for j in (ini,mw)),'tom',np.abs(dif[am>0]).mean(0).round(1))
Image.fromarray(np.hstack([s[:,230:790] for s in sai])).resize((1800,730)).save('m3d/v.jpg')
