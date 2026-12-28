# cajado_cabeca.py entrada.glb saida.glb h escala graus : encolhe a cabeça do cajado (acima da fração h) e gira em volta do cabo
import sys,trimesh,numpy as np
s=trimesh.load(sys.argv[1],process=False); g=list(s.geometry.values()); m=g[0]; h,k,gr=map(float,sys.argv[3:6]); v=np.array(m.vertices); y=v[:,1]; lo,H=y.min(),np.ptp(y); a=(y-lo)/H
b=np.abs(a-(h-.08))<.03; c=(v[b].min(0)+v[b].max(0))/2; y0=lo+h*H; t=np.clip((a-h+.03)/.06,0,1); f=1+(k-1)*t
v[:,0]=c[0]+(v[:,0]-c[0])*f; v[:,2]=c[2]+(v[:,2]-c[2])*f; ac=y>y0; v[ac,1]=y0+(y[ac]-y0)*k
r=np.radians(gr); x,z=v[:,0]-c[0],v[:,2]-c[2]; v[:,0]=c[0]+x*np.cos(r)+z*np.sin(r); v[:,2]=c[2]-x*np.sin(r)+z*np.cos(r); m.vertices=v; s.export(sys.argv[2]); print(np.ptp(v,axis=0).round(3))
