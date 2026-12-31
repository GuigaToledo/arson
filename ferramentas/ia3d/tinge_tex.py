# tinge_tex.py nome "dx0,dx1,h0,h1,z máx;..." [L da cor nova 18] [L mín 38] [b mín 4] : presas claras do desenho que ficaram pintadas no pano atrás delas: na caixa, atrás de z máx, o que for cor de osso vira pano escuro
import sys,io,json,struct,numpy as np,cv2
from PIL import Image
n=sys.argv[1]; f=f'm3d/{n}/hd.glb'; LA,LM,BM=[float(sys.argv[i]) if len(sys.argv)>i else d for i,d in ((3,18),(4,38),(5,4))]; b=open(f,'rb').read(); jl=struct.unpack_from('<I',b,12)[0]; J=json.loads(b[20:20+jl]); B=b[20+jl+8:]
pr=J['meshes'][0]['primitives'][0]
im=J['images'][J['textures'][J['materials'][pr.get('material',0)]['pbrMetallicRoughness']['baseColorTexture']['index']]['source']]; vw=J['bufferViews'][im['bufferView']]; o=vw.get('byteOffset',0); T=np.array(Image.open(io.BytesIO(B[o:o+vw['byteLength']])).convert('RGB')); H,W=T.shape[:2]
import trimesh
m=trimesh.load(f,force='mesh',process=False); v=np.array(m.vertices); uv=np.array(m.visual.uv); F=np.array(m.faces); lo,hi=v.min(0),v.max(0); al=hi[1]-lo[1]; c=v[F].mean(1); h=(c[:,1]-lo[1])/al; dx=np.abs(c[:,0]-(lo[0]+hi[0])/2)/al; z=c[:,2]/al
M=np.zeros((H,W),np.uint8)
for cx in sys.argv[2].split(';'):
    x0,x1,h0,h1,zl=map(float,cx.split(',')); k=(dx>x0)&(dx<x1)&(h>h0)&(h<h1)&(z<zl)
    for t in np.round(np.stack([uv[F[k]][...,0]*W,(1-uv[F[k]][...,1])*H],-1)).astype(np.int32): cv2.fillConvexPoly(M,t,1)
L=cv2.cvtColor((T/255.).astype('f4'),cv2.COLOR_RGB2LAB); w=((L[...,0]>LM)&(L[...,2]>BM)&(M>0)).astype(np.uint8); w=cv2.dilate(w,np.ones((5,5),np.uint8))*M; w=cv2.blur(w.astype('f4'),(3,3))
for k,(alvo,var) in enumerate(((LA,.25),(-3.,.3),(3.,.3))): L[...,k]+=w*(alvo+var*(L[...,k]-(40 if k==0 else 0))-L[...,k])
Tn=(np.clip(cv2.cvtColor(L,cv2.COLOR_LAB2RGB),0,1)*255+.5).astype(np.uint8); print(n,'escureceu',int((w>.3).sum()),'de',int(M.sum()))
bi=io.BytesIO(); Image.fromarray(Tn).save(bi,'PNG',compress_level=3); nb=bi.getvalue(); im['mimeType']='image/png'
# troca só a imagem dentro do glb
fim=B[o+vw['byteLength']:]; dif=0; novo=B[:o]+nb; posd=sorted([w for w in J['bufferViews'] if w.get('byteOffset',0)>o],key=lambda w:w['byteOffset']); sai=bytearray(novo)
for w in posd:
    while len(sai)%4: sai+=b'\0'
    oo=w['byteOffset']; w['byteOffset']=len(sai); sai+=B[oo:oo+w['byteLength']]
while len(sai)%4: sai+=b'\0'
vw['byteLength']=len(nb); J['buffers'][0]['byteLength']=len(sai); j=json.dumps(J,separators=(',',':')).encode(); j+=b' '*(-len(j)%4)
open(f,'wb').write(struct.pack('<III',0x46546C67,2,28+len(j)+len(sai))+struct.pack('<II',len(j),0x4E4F534A)+j+struct.pack('<II',len(sai),0x004E4942)+bytes(sai)); print(n,'tingido')
