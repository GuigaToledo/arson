# 4o: pele de animal nos ombros "r,g,b;h0;h1;x0;x1"; 5o: sombra e manchas nas costas "0.7"
# costas.py nome "r,g,b" fim : iguala as costas (lado claro copia o escuro) e pinta cabelo atrÃ¡s, da cabeÃ§a atÃ© a altura "fim" (0..1)
import sys,numpy as np,trimesh
from scipy.spatial import cKDTree
n,rgb,fim=sys.argv[1:4]; fim=float(fim); pele=sys.argv[4] if len(sys.argv)>4 else ''; d=f'm3d/{n}/'; m=trimesh.load(d+'cor.glb',force='mesh',process=False); v=np.array(m.vertices); N=np.array(m.vertex_normals); c=np.array(m.visual.vertex_colors)[:,:3].astype(float)
lo,hi=v.min(0),v.max(0); H=hi[1]-lo[1]; cx=(lo[0]+hi[0])/2; h=(v[:,1]-lo[1])/H; x=np.abs(v[:,0]-cx)/H
tras=np.clip((.25-N[:,2])/.35,0,1)
e=v.copy(); e[:,0]=2*cx-e[:,0]; k=cKDTree(v).query(e,k=6)[1]; esp=c[k].mean(1); L=c.mean(1); Le=esp.mean(1); claro=float(__import__('os').environ.get('CLARO','0')); p=(np.clip((Le-L-6)/14,0,1)*np.clip((claro-x)/.02,0,1) if claro else np.clip((L-Le-6)/14,0,1))*tras; c=c*(1-p[:,None])+esp*p[:,None]
meio=np.interp(h,[fim,.8,.9,1],[.03,.085,.12,.14]); onda=.012*np.sin(v[:,0]/H*160)+.008*np.sin(v[:,0]/H*67+1)
q=np.clip((meio+onda-x)/.012,0,1)*np.clip((h-fim-onda*2)/.02,0,1)*tras
G=np.random.default_rng(3); T=np.convolve(G.random(4000),[.25,.5,.25],'same'); T2=np.repeat(G.random(400),10)[:4000]; T2=np.convolve(T2,np.ones(9)/9,'same'); s_=(v[:,0]/H+.5+.012*np.sin(h*23)+.006*np.sin(h*61+v[:,0]/H*30))
fio=.50+.34*T[np.clip(s_*420,0,3999).astype(int)]+.30*T2[np.clip(s_*900,0,3999).astype(int)]
topo=np.clip((h-.90)/.02,0,1)*np.clip((N[:,1]-.15)/.3,0,1)*np.clip((.45-N[:,2])/.2,0,1)*np.clip((.10-x)/.015,0,1); q=np.maximum(q,topo)*(fim<1)*(h<float(__import__('os').environ.get('TETO','2')))
c=c*(1-q[:,None])+np.array([float(t) for t in rgb.split(',')])*fio[:,None]*q[:,None]
if len(sys.argv)>5:  # sombra e manchas nas costas: '0.7'
    from scipy.ndimage import map_coordinates as mz
    G3=np.random.default_rng(9).random((80,80)); A=[(v[:,0]-lo[0])/H,h]; mm=sum(w*mz(G3,[A[0]*f+3,A[1]*f],order=3,mode='wrap') for f,w in ((9,.45),(24,.35),(60,.2)))
    c=c*(1-tras[:,None]*(1-float(sys.argv[5])*(.62+.76*mm)[:,None]))
if len(sys.argv)>6:  # cauda: 'r,g,b;altura maxima'
    r,hm=sys.argv[6].split(';'); q=np.clip((float(hm)-h)/.02,0,1)*np.clip((.09-x)/.02,0,1)*(v[:,2]<np.median(v[h<.25,2])-.02*H if 0 else v[:,2]<lo[2]+.42*(hi[2]-lo[2])); c=c*(1-q[:,None])+np.array([float(t) for t in r.split(',')])*(.75+.5*np.clip((v[:,2]-lo[2])/H,0,.3)/.3)[:,None]*q[:,None]
if pele and pele!='-':
    r,h0,h1,x0,x1=pele.split(';'); h0,h1,x0,x1=map(float,(h0,h1,x0,x1)); G2=np.random.default_rng(5).random((60,60)); from scipy.ndimage import map_coordinates as mc
    man=mc(G2,[(v[:,0]-lo[0])/H*28,h*28],order=1,mode='wrap'); fi=mc(G2,[(v[:,0]-lo[0])/H*170,h*26],order=1,mode='wrap'); jag=.03*(mc(G2,[(v[:,0]-lo[0])/H*45,np.full(len(v),3.)],order=1,mode='wrap')-.5)
    q=np.clip((h-h0-jag)/.012,0,1)*np.clip((h1-h)/.03,0,1)*np.clip((x-x0)/.03,0,1)*np.clip((x1-x)/.03,0,1)*tras
    cl=np.clip((man-.45)*5,0,1)[:,None]; cp_=(np.array([float(t) for t in r.split(',')])*(1-cl)+np.array([196,172,146.])*cl)*(.65+.6*fi)[:,None]; c=c*(1-q[:,None])+cp_*q[:,None]
m.visual=trimesh.visual.ColorVisuals(m,vertex_colors=np.clip(c,0,255).astype(np.uint8)); m.export(d+'cor.glb'); print('ok',(q>.5).sum(),(p>.5).sum())
