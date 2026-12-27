# costas.py nome "r,g,b" fim : iguala as costas (lado claro copia o escuro) e pinta cabelo atrás, da cabeça até a altura "fim" (0..1)
import sys,numpy as np,trimesh
from scipy.spatial import cKDTree
n,rgb,fim=sys.argv[1:4]; fim=float(fim); d=f'm3d/{n}/'; m=trimesh.load(d+'cor.glb',force='mesh',process=False); v=np.array(m.vertices); N=np.array(m.vertex_normals); c=np.array(m.visual.vertex_colors)[:,:3].astype(float)
lo,hi=v.min(0),v.max(0); H=hi[1]-lo[1]; cx=(lo[0]+hi[0])/2; h=(v[:,1]-lo[1])/H; x=np.abs(v[:,0]-cx)/H
tras=np.clip((.25-N[:,2])/.35,0,1)
e=v.copy(); e[:,0]=2*cx-e[:,0]; k=cKDTree(v).query(e,k=6)[1]; esp=c[k].mean(1); L=c.mean(1); Le=esp.mean(1); p=np.clip((L-Le-6)/14,0,1)*tras; c=c*(1-p[:,None])+esp*p[:,None]
meio=np.interp(h,[fim,.8,.9,1],[.03,.085,.12,.14]); onda=.012*np.sin(v[:,0]/H*160)+.008*np.sin(v[:,0]/H*67+1)
q=np.clip((meio+onda-x)/.012,0,1)*np.clip((h-fim-onda*2)/.02,0,1)*tras
G=np.random.default_rng(3); T=np.convolve(G.random(4000),[.25,.5,.25],'same'); T2=np.repeat(G.random(400),10)[:4000]; T2=np.convolve(T2,np.ones(9)/9,'same'); s_=(v[:,0]/H+.5+.012*np.sin(h*23)+.006*np.sin(h*61+v[:,0]/H*30))
fio=.50+.34*T[np.clip(s_*420,0,3999).astype(int)]+.30*T2[np.clip(s_*900,0,3999).astype(int)]
topo=np.clip((h-.90)/.02,0,1)*np.clip((N[:,1]-.15)/.3,0,1)*np.clip((.45-N[:,2])/.2,0,1)*np.clip((.10-x)/.015,0,1); q=np.maximum(q,topo)
c=c*(1-q[:,None])+np.array([float(t) for t in rgb.split(',')])*fio[:,None]*q[:,None]
m.visual=trimesh.visual.ColorVisuals(m,vertex_colors=np.clip(c,0,255).astype(np.uint8)); m.export(d+'cor.glb'); print('ok',(q>.5).sum(),(p>.5).sum())
