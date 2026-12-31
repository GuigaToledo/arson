# tira_lasca.py nome h0,h1,z0,z1,zalvo[,dxmax] : lasca fina na emenda (frações da altura): encosta em zalvo. Mexe em cor_una, cor e tex (guarda *_lasca.glb)
import sys,os,shutil,time,trimesh,numpy as np
n=sys.argv[1]; q=[float(t) for t in sys.argv[2].split(',')]; h0,h1,z0,z1,za=q[:5]; dm=q[5] if len(q)>5 else 9
for f in ('cor_una','cor','tex'):
    p=f'm3d/{n}/{f}.glb'; b=p[:-4]+'_lasca.glb'; os.path.exists(b) or shutil.copy2(p,b); m=trimesh.load(p,force='mesh',process=False); v=np.array(m.vertices); lo,hi=v.min(0),v.max(0); H=hi[1]-lo[1]; h=(v[:,1]-lo[1])/H; z=v[:,2]/H; k=(h>h0)&(h<h1)&(z>z0)&(z<z1)&(np.abs(v[:,0]-(lo[0]+hi[0])/2)/H<dm); v[k,2]=(za+(z[k]-za)*.04)*H; m.vertices=v; m.export(p+'.tmp',file_type='glb'); os.replace(p+'.tmp',p); print(f,int(k.sum())); time.sleep(1.2)
