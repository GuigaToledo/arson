# junta_tronco.py nome corpo.glb saida.glb cintura topo braco : troca o tronco e os braços do corpo pelos gerados em alta (m3d/<nome>_tronco/cor.glb). Depois: junta_cabeca.py com a saida
import sys,json,numpy as np,trimesh
n,cb,sa=sys.argv[1:4]; ci,to,br=map(float,sys.argv[4:7]); d=f'm3d/{n}/'
ab=lambda f:(lambda m:(np.array(m.vertices),np.array(m.faces),np.array(m.visual.vertex_colors)[:,:3]))(trimesh.load(f,force='mesh',process=False))
def costas_do_corpo(P,FP,cP,v,c,al): # atrás, a pintura da frente atravessa (rosto na nuca): usa as cores das costas do corpo já acertado, sem detalhe (a repintura põe)
    from scipy.spatial import cKDTree
    n1=trimesh.Trimesh(P,FP,process=False).vertex_normals[:,2]; n0=trimesh.Trimesh(v,F,process=False).vertex_normals[:,2]; a=n0<.1; t=cKDTree(v[a]); dd,k=t.query(P,k=40); w=1/(dd/al+.004)**2; b=(c[a][k]*w[...,None]).sum(1)/w.sum(1)[:,None]
    p=np.clip((.12-n1)/.3,0,1); print('costas refeitas',int((p>.5).sum())); return (cP*(1-p[:,None])+b*p[:,None]).astype(np.uint8)
v,F,c=ab(d+cb); T,FT,cT=ab(f'm3d/{n}_tronco/cor.glb'); J=json.load(open(d+'tronco.json')); bx0,by0,bx1,by1=json.load(open(d+'frente.json'))['caixa']; lo,hi=v.min(0),v.max(0); al=hi[1]-lo[1]; u=al/(by1-by0); ux=(hi[0]-lo[0])/(bx1-bx0); x0,y0,x1,y1=J['caixa']; tl,th=T.min(0),T.max(0)
sx,sy=(x1-x0)*ux/(th[0]-tl[0]),(y1-y0)*u/(th[1]-tl[1]); print('escala x %.4f y %.4f'%(sx,sy)); xc=lo[0]+((x0+x1)/2-bx0)*ux; yt=lo[1]+(by1-y0)*u; cx=lo[0]+(J['cx']-bx0)*ux
N=np.stack([(T[:,0]-(tl[0]+th[0])/2)*sx+xc,yt-(th[1]-T[:,1])*sy,T[:,2]*(sx+sy)/2],1)
m1=lambda P:((P[:,1]-lo[1])/al,np.abs(P[:,0]-cx)/al,np.sign(P[:,0]-cx)); h,dx,sg=m1(v); hn,dn,sn=m1(N)
def z(P,a,dd,k,p): m=(np.abs(a-k)<.008)&(dd<.05); return np.percentile(P[m,2],p)
K=np.linspace(ci+.02,to-.12,9); dz=np.median([z(v,h,dx,k,95)-z(N,hn,dn,k,95) for k in K]); N[:,2]+=dz; cT=costas_do_corpo(N,FT,cT,v,c,al)
esp=lambda P,a,dd:[round(float(z(P,a,dd,k,96)-z(P,a,dd,k,4))/al,3) for k in K[::3]]; print('dz %.4f'%(dz/al),'espessura velho',esp(v,h,dx),'novo',esp(N,hn,dn))
for l in (-1,1): print('braco',l,[(round(k,2),round(float(np.median(v[(np.abs(h-k)<.01)&(dx>br)&(sg==l),2]))/al,3),round(float(np.median(N[(np.abs(hn-k)<.01)&(dn>br)&(sn==l),2]))/al,3)) for k in (.6,.5,.4,.33)])
fora=((h>ci)&(h<to))|((dx>br)&(h>.22)&(h<to)); tira=((hn<ci-.012)&(dn<br))|(hn>to+.01)
F1=F[~fora[F].any(1)]; F2=FT[~tira[FT].any(1)]
o=trimesh.Trimesh(np.concatenate([v,N]),np.concatenate([F1,F2+len(v)]),process=False); o.visual=trimesh.visual.ColorVisuals(o,vertex_colors=np.concatenate([c,cT])); o.remove_unreferenced_vertices(); o.export(d+sa); print('vertices',len(o.vertices),'faces',len(o.faces))
