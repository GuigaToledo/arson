# endireita_rosto.py nome rosto.json : rosto do modelo simétrico (profundidade média dos dois lados) e desenho da frente realinhado a ele
# json: {"h":[baixo,alto],"meio":x0,"larg":meia largura,"liso":sigma,"pontos":[[x,y,x2,y2],...]} ; medidas em alturas do corpo; pontos em px do recorte 500 (centro h=c, janela j)
import sys,json,numpy as np,cv2,trimesh
from PIL import Image
from scipy.interpolate import RBFInterpolator
from scipy.ndimage import distance_transform_edt,gaussian_filter
n=sys.argv[1]; d=f'm3d/{n}/'; J=json.load(open(d+'rosto.json')); A=d+'antes/boca/'
g=trimesh.load(A+'cor_una.glb',process=False); m=list(g.geometry.values())[0] if hasattr(g,'geometry') else g
v=np.array(m.vertices,float); al=np.ptp(v[:,1]); y0=v[:,1].min(); cx=(v[:,0].min()+v[:,0].max())/2; X=(v[:,0]-cx)/al-J['meio']; H=(v[:,1]-y0)/al; Z=v[:,2]/al
R=500; W=.16; S=(int(2*W*R)+1,int((J['h'][1]-J['h'][0]+.06)*R)+1); xi=lambda a:((a+W)*R).round().astype(int); hi=lambda a:((a-J['h'][0]+.03)*R).round().astype(int)
F=np.array(m.faces); q=np.stack([X,H,Z],1)[F]; q=q[(np.abs(q[:,:,0]).min(1)<W)&(q[:,:,1].max(1)>J['h'][0]-.03)&(q[:,:,1].min(1)<J['h'][1]+.03)]
b=np.array([(a/6,c/6,1-(a+c)/6) for a in range(7) for c in range(7-a)]); p=np.einsum('kc,ncd->nkd',b,q).reshape(-1,3); a,c=xi(p[:,0]),hi(p[:,1]); ok=(a>=0)&(c>=0)&(a<S[0])&(c<S[1])   # superfície inteira, sem buracos
D=np.full(S,-9.); np.maximum.at(D,(a[ok],c[ok]),p[ok,2]); i=distance_transform_edt(D<-8,return_distances=False,return_indices=True); D=D[i[0],i[1]]
D=cv2.medianBlur(D.astype('f4'),5).astype(float); dz=gaussian_filter(.5*(D[::-1]-D),J['liso']*R)
gx=(np.arange(S[0])/R-W)[:,None]; gh=(np.arange(S[1])/R+J['h'][0]-.03)[None]; hc=sum(J['h'])/2; hr=(J['h'][1]-J['h'][0])/2
k=np.clip((1-np.sqrt((gx/J['larg'])**2+((gh-hc)/hr)**2))/.3,0,1); k=k*k*(3-2*k); dz=np.clip(dz,-.02,.02)*k
u=((X+W)*R).clip(0,S[0]-1.01); w=((H-J['h'][0]+.03)*R).clip(0,S[1]-1.01); a,c=u.astype(int),w.astype(int); fu,fw=u-a,w-c
l=lambda M:(M[a,c]*(1-fu)+M[a+1,c]*fu)*(1-fw)+(M[a,c+1]*(1-fu)+M[a+1,c+1]*fu)*fw
v[:,2]+=l(dz)*np.clip((.10-(l(gaussian_filter(D,.004*R))-Z))/.05,0,1)*al; m.vertices=v; m.export(d+'cor_una.glb'); m.export(d+'cor.glb'); print('max',round(float(np.abs(dz).max()),4),'media',round(float(np.abs(dz[k>.5]).mean()),4))
im=np.array(Image.open(A+'malha_recorte.png').convert('RGBA')); q=np.where(im[...,3]>127); x0,x1,t0,t1=q[1].min(),q[1].max(),q[0].min(),q[0].max(); HH=t1-t0; e=J['j']*HH/500; ox=(x0+x1)/2-250*e; oy=t1-J['c']*HH-250*e
P=np.array(J['pontos'],float); f=RBFInterpolator(P[:,2:],P[:,:2]-P[:,2:],kernel='thin_plate_spline'); u=np.stack(np.meshgrid(np.arange(500.),np.arange(500.)),-1); s=f(u.reshape(-1,2)).reshape(500,500,2)
b=np.minimum.reduce([u[...,0],499-u[...,0],u[...,1],499-u[...,1]])/40; s*=np.clip(b,0,1)[...,None]
Y,Xx=np.mgrid[0:im.shape[0],0:im.shape[1]].astype('f4'); mp=[cv2.remap(s[...,c].astype('f4'),((Xx-ox)/e).astype('f4'),((Y-oy)/e).astype('f4'),cv2.INTER_LINEAR,borderValue=0)*e for c in (0,1)]
Image.fromarray(cv2.remap(im,Xx+mp[0].astype('f4'),Y+mp[1].astype('f4'),cv2.INTER_CUBIC)).save(d+'malha_recorte.png')
