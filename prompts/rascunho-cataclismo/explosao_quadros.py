# raios paralelos sobre a simulação: R = luz, G = calor, B = qual elemento, A = opacidade
import numpy as np, sys, glob, os
from multiprocessing import Pool
from PIL import Image
W,H=512,416; EX=7.0; NP=120
def le(q):
    z=np.load(q); r=z['res']; n=len(z['d']); k=round((n/np.prod(r))**(1/3)); nx,ny,nz=[int(v)*k for v in r]
    d,f=[z[c].astype(np.float32).reshape(nz,ny,nx) for c in 'df']; r2=r[::-1]; b,a=[z[c].astype(np.float32) for c in ('c','c0')]
    s=(nz,ny,nx) if len(b)==n else tuple(int(v) for v in r2); b=b.reshape(s); a=a.reshape(s); l=b/np.maximum(a+b,1e-4)
    if s[0]!=nz: l=l.repeat(k,0).repeat(k,1).repeat(k,2)
    return d,f,np.where(a+b>1e-4,l,.5) if s==(nz,ny,nx) else l
def tri(gs,z,y,x):
    nz,ny,nx=gs[0].shape; ok=(z>=0)&(z<nz-1)&(y>=0)&(y<ny-1)&(x>=0)&(x<nx-1); out=[np.zeros(x.shape,np.float32) for _ in gs]
    if not ok.any(): return out
    z,y,x=z[ok],y[ok],x[ok]; i,j,k=z.astype(int),y.astype(int),x.astype(int); a,b,c=z-i,y-j,x-k; o=(i*ny+j)*nx+k
    for g,u in zip(gs,out):
        g=g.ravel(); t=lambda e:g[o+e]
        u[ok]=((t(0)*(1-c)+t(1)*c)*(1-b)+(t(nx)*(1-c)+t(nx+1)*c)*b)*(1-a)+((t(ny*nx)*(1-c)+t(ny*nx+1)*c)*(1-b)+(t(ny*nx+nx)*(1-c)+t(ny*nx+nx+1)*c)*b)*a
    return out
def quadro(arg):
    q,sai=arg; d,f,l=le(q); nz,ny,nx=d.shape; h=8./nx; d=np.clip(d,0,3)
    # luz: soma da densidade de cima para baixo, inclinada
    sh=np.zeros_like(d); ac=np.zeros((ny,nx),np.float32); yy,xx=np.mgrid[0:ny,0:nx]
    for k in range(nz-1,-1,-1):
        sh[k]=ac; ac=ac+d[k]*h; ac=ac*.45+np.roll(ac,1,1)*.35+np.roll(ac,1,0)*.20
        ac=(ac+np.roll(ac,1,0)+np.roll(ac,-1,0)+np.roll(ac,1,1)+np.roll(ac,-1,1))/5*.35+ac*.65
    sh=np.exp(-sh*2.2)
    X,Y=np.meshgrid((np.arange(W)+.5)/W*EX-EX/2,(1-(np.arange(H)+.5)/H)*EX*H/W-1.35); U=np.array([0,.5,.866]); F=np.array([0,.866,-.5])
    C=np.zeros((H,W,3),np.float32); T=np.ones((H,W),np.float32); ds=9./NP
    for i in range(NP):
        s=-4.5+ds*(i+.5); x=X; y=Y*U[1]+s*F[1]; z=Y*U[2]+s*F[2]
        dd,ff,ll,ss=tri([d,f,l,sh],z/h-.5,(y+3.5)/h-.5,(x+4)/h-.5)
        e=np.clip((dd-.06)*13.+ff*3.,0,45); a=1-np.exp(-e*ds); w=(T*a)[...,None]; C+=w*np.stack([ss,np.clip(ff,0,1.6)/1.6,ll],-1); T*=1-a
    A=1-T; o=np.concatenate([C/np.maximum(A,1e-3)[...,None],A[...,None]],-1); Image.fromarray((np.clip(o,0,1)*255).astype(np.uint8),'RGBA').save(sai); return float(ff.max()),float(d.max()),float(f.max())
if __name__=='__main__':
    P=sys.argv[1]; qs=[int(v) for v in sys.argv[2].split(',')]; 
    with Pool(16) as p: print(p.map(quadro,[(P+'/q%03d.npz'%q,P+'/r%03d.png'%q) for q in qs]))
