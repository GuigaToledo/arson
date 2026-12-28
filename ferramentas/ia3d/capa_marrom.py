# Rei Goblin: cor de base da capa = pelo marrom da ombreira
import numpy as np,trimesh
d='m3d/rei_goblin/'; m=trimesh.load(d+'antes/cor_una_lisa.glb',force='mesh',process=False); v=np.array(m.vertices); c=np.array(m.visual.vertex_colors); lo,hi=v.min(0),v.max(0); H=hi[1]-lo[1]; h=(v[:,1]-lo[1])/H; x=np.abs(v[:,0]-(lo[0]+hi[0])/2)/H; z=v[:,2]/H
k=(x<.05)&(h>.90)&(h<.93); nuca=np.percentile(z[k],3); print('nuca',nuca,'z',np.percentile(z,[0,50,100]))
n=m.vertex_normals; q=(h>.70)&(h<.90)&(z<nuca-.012); f=h>.93
lado=(h>.685)&(h<.87)&(x>.115)&(z<.0); q=(q|lado)&~f; q|=(h>.665)&(h<=.70)&(z<np.percentile(z[(h>.60)&(h<.64)&(x<.1)],4)-.004)
g=c[q,:3].astype(float); L=g@[.3,.59,.11]; L=np.clip((L-L.mean())/max(L.std(),1)*.14+1,.65,1.4); c[q,:3]=np.clip(np.array([104,70,52])*L[:,None],0,255); m.visual.vertex_colors=c; m.export(d+'cor_una.glb'); print('marrom',int(q.sum()),len(v))
# mancha cinza dos braços -> pele
a=c[:,:3].astype(float); s=a.max(1)-a.min(1); w=(h>.52)&(h<.70)&(x>.13)&(s<75)&(a.mean(1)>85)&~q; a[w]=np.array([165,42,38])*np.clip(a[w].mean(1)/150,.7,1.25)[:,None]; c[:,:3]=np.clip(a,0,255); m.visual.vertex_colors=c; m.export(d+'cor_una.glb'); print('pele',int(w.sum()))
