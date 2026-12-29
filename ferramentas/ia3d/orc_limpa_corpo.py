# corpo do Orc: encosta no peito a barba e as presas antigas (sem abrir buraco) e pinta de pele
import trimesh,numpy as np
from scipy.interpolate import RBFInterpolator
from scipy.spatial import cKDTree
d='m3d/orc/'; M=trimesh.load(d+'antes/cabeca1/cor_corpo.glb',force='mesh',process=False); v=np.array(M.vertices); c=np.array(M.visual.vertex_colors)[:,:3]; lo,hi=v.min(0),v.max(0); al=hi[1]-lo[1]; import json; J=json.load(open(d+'cabeca.json')); b=json.load(open(d+'frente.json'))['caixa']; cx=lo[0]+(J['cx']-b[0])/(b[2]-b[0])*(hi[0]-lo[0])
h=(v[:,1]-lo[1])/al; x=(v[:,0]-cx)/al; z=(v[:,2]-lo[2])/al; n=M.vertex_normals[:,2]
T=np.interp(h,[.72,.74,.75,.76,.77,.78,.79,.80,.86],[.290,.276,.268,.257,.248,.237,.200,.172,.150]); w=np.clip((.086-np.abs(x))/.012,0,1)*np.clip((h-.727)/.010,0,1)*np.clip((.86-h)/.01,0,1); m=(w>0)&(z>T)
z2=z.copy(); z2[m]=z[m]+(T[m]+(z[m]-T[m])*.03-z[m])*w[m]; v[:,2]=lo[2]+z2*al
pele=(n>.2)&(np.abs(x)>.084)&(np.abs(x)<.125)&(h>.70)&(h<.80)&(z>.15)&(c[:,2].astype(int)>c[:,0].astype(int)+6); pele|=(n>.2)&(np.abs(x)<.08)&(h>.69)&(h<.722)&(c[:,2].astype(int)>c[:,0].astype(int)+6); t=cKDTree(np.stack([x,h],1)[pele]); dd,k=t.query(np.stack([x,h],1)[m],k=60); g=1/(dd+.01)**2; cor=(c[pele][k]*g[...,None]).sum(1)/g.sum(1)[:,None]; c=c.astype(float); c[m]=c[m]*(1-w[m,None])+cor*w[m,None]
o=trimesh.Trimesh(v,M.faces,process=False); o.visual=trimesh.visual.ColorVisuals(o,vertex_colors=c.astype(np.uint8)); o.export(d+'cor_corpo.glb'); print('encostou',int(m.sum()),'pele',int(pele.sum()))
