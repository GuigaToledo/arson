# une.py entrada.glb saida.glb [altura em pontos 768] : funde as partes juntadas (cabeça, tronco, costas) numa pele só, fechada, a partir do que aparece por fora (Poisson por FFT)
import sys,time,numpy as np,trimesh
from scipy import fft
from scipy.ndimage import gaussian_filter,map_coordinates
from scipy.spatial import cKDTree
from skimage.measure import marching_cubes
en,sa=sys.argv[1:3]; G=int(sys.argv[3]) if len(sys.argv)>3 else 768; t0=time.time(); fl=np.float32; diz=lambda *a:print('%3ds'%(time.time()-t0),*a,flush=True)
m=trimesh.load(en,force='mesh',process=False); v=np.array(m.vertices); F=np.array(m.faces); c=np.array(m.visual.vertex_colors)[:,:3].astype(fl); lo,hi=v.min(0),v.max(0); H=hi[1]-lo[1]; u=H/G; T=v[F]; cr=np.cross(T[:,1]-T[:,0],T[:,2]-T[:,0]); a=np.linalg.norm(cr,axis=1); fn=(cr/np.maximum(a,1e-20)[:,None]).astype(fl)
k=np.random.default_rng(1); n=5_000_000; i=k.choice(len(a),n,p=a/a.sum()); w=k.random((n,2)); w=np.where((w.sum(1)>1)[:,None],1-w,w); p=(T[i,0]+w[:,:1]*(T[i,1]-T[i,0])+w[:,1:]*(T[i,2]-T[i,0])).astype(fl); q=fn[i]; cp=c[F[i]]; cp=cp[:,0]+w[:,:1].astype(fl)*(cp[:,1]-cp[:,0])+w[:,1:].astype(fl)*(cp[:,2]-cp[:,0]); diz('pontos')
nd=36; g=(1+5**.5)/2; ii=np.arange(nd)+.5; ph=np.arccos(1-2*ii/nd); th=2*np.pi*ii/g; DR=np.stack([np.cos(th)*np.sin(ph),np.cos(ph),np.sin(th)*np.sin(ph)],1).astype(fl); C=((lo+hi)/2).astype(fl); L=np.linalg.norm(hi-lo)*1.02; R=900; ve=np.zeros(n,np.int8); pc=p-C
for d in DR:
    s=np.flatnonzero(q@d>-.2); e1=np.cross(d,[0,1,0] if abs(d[1])<.9 else [1,0,0]); e1/=np.linalg.norm(e1); e2=np.cross(d,e1); o=pc[s]; x=((o@e1/L+.5)*R).astype(np.int32); y=((o@e2/L+.5)*R).astype(np.int32); z=o@d; j=y*R+x; M=np.full(R*R,-1e9,fl); np.maximum.at(M,j,z); b=(z>M[j]-2.5*u)&((q[s]@d)>.12); ve[s[b]]+=1
s=ve>=2; diz('por fora %.0f%%'%(100*s.mean())); p,q,cp=p[s],q[s],cp[s]
mg=16; o=lo-mg*u; D=tuple(int(fft.next_fast_len(int(np.ceil(x/u))+2*mg,real=True)) for x in hi-lo); x=((p-o)/u).astype(fl); f=np.floor(x).astype(np.int32); r=x-f; V=[np.zeros(D[0]*D[1]*D[2],fl) for _ in range(3)]; diz('grade',D)
for dx in (0,1):
    for dy in (0,1):
        for dz in (0,1):
            j=((f[:,0]+dx)*D[1]+f[:,1]+dy)*D[2]+f[:,2]+dz; pe=(np.abs(1-dx-r[:,0])*np.abs(1-dy-r[:,1])*np.abs(1-dz-r[:,2]))
            for a_ in range(3): V[a_]+=np.bincount(j,weights=pe*q[:,a_],minlength=len(V[a_])).astype(fl)
diz('normais'); S=None; K=[2*np.pi*fft.fftfreq(D[0]).astype(fl)[:,None,None],2*np.pi*fft.fftfreq(D[1]).astype(fl)[None,:,None],2*np.pi*fft.rfftfreq(D[2]).astype(fl)[None,None,:]]; k2=K[0]**2+K[1]**2+K[2]**2; k2[0,0,0]=1
for a_ in range(3): A=fft.rfftn(V[a_].reshape(D),workers=8); V[a_]=None; A*=1j*K[a_]; S=A if S is None else S+A; del A
S*=-np.exp(-k2*.5*.55**2)/k2; X=fft.irfftn(S,s=D,workers=8).astype(fl); del S,k2; val=map_coordinates(X,x[::50].T,order=1); iso=float(np.median(val)); diz('campo',X.min(),iso,X.max())
vv,ff,_,_=marching_cubes(X,iso); vv=vv*u+o; me=trimesh.Trimesh(vv,ff,process=False)
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
e=me.faces; nc,lab=connected_components(coo_matrix((np.ones(len(e)*2),(np.r_[e[:,0],e[:,1]],np.r_[e[:,1],e[:,2]])),(len(vv),)*2),directed=False); ct=np.bincount(lab); kp=ct[lab]>max(300,ct.max()*.002); F2=e[kp[e].all(1)]; me=trimesh.Trimesh(vv,F2,process=False); me.remove_unreferenced_vertices()
if me.volume<0: me.invert()
diz('malha',len(me.faces),'partes',nc)
alvo_=int(sys.argv[4]) if len(sys.argv)>4 else 600000
if len(me.faces)>alvo_: me=me.simplify_quadric_decimation(face_count=alvo_); diz("reduzida",len(me.faces))
sub=slice(None,None,3); t=cKDTree(p[sub]); dd,j=t.query(np.array(me.vertices),k=6,workers=8); ww=1/(dd/u+.3)**2; no=(q[sub][j]*np.array(me.vertex_normals)[:,None]).sum(2); ww*=np.clip(no,.02,1); co=(cp[sub][j]*ww[...,None]).sum(1)/ww.sum(1)[:,None]
me.visual=trimesh.visual.ColorVisuals(me,vertex_colors=np.clip(co,0,255).astype(np.uint8)); me.export(sa); diz('salvo')
