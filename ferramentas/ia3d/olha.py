# olha a malha sem usar a placa: 6 vistas em cinza. uso: olha.py malha.glb saida.jpg [desenho.png]
import sys,numpy as np,trimesh
from PIL import Image
m=trimesh.load(sys.argv[1],force='mesh'); p,f=trimesh.sample.sample_surface(m,2500000,seed=1); n=m.face_normals[f]
lo,hi=m.vertices.min(0),m.vertices.max(0); print('caixa',lo.round(2),hi.round(2),'pedaços',len(m.split(only_watertight=False))); p=p-(lo+hi)/2; R=420; s=R*.92/np.linalg.norm(hi-lo)
def vista(az,el):
    a,e=np.radians(az),np.radians(el); r=np.array([np.cos(a),0,-np.sin(a)]); d=np.array([np.sin(a)*np.cos(e),np.sin(e),np.cos(a)*np.cos(e)]); u=np.cross(d,r)
    x=(p@r*s+R/2).astype(int); y=(R/2-p@u*s).astype(int); z=p@d; o=np.argsort(z); im=np.full((R,R),60.); l=np.clip(n@(d*.6+u*.6-r*.4),0,1)*190+40; im[y[o],x[o]]=l[o]; return im
fs=[vista(*v) for v in ((0,0),(90,0),(-90,0),(180,0),(45,30),(0,89))]
im=Image.fromarray(np.vstack([np.hstack(fs[:3]),np.hstack(fs[3:])]).astype(np.uint8)).convert('RGB')
if len(sys.argv)>3: d=Image.open(sys.argv[3]).convert('RGB').resize((840,840)); q=Image.new('RGB',(im.width+840,840)); q.paste(im,(0,0)); q.paste(d,(im.width,0)); im=q
im.save(sys.argv[2],quality=90)
