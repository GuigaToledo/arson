# espelha_tex.py nome "lado(1/-1),x0,x1,h0,h1,z mín,dif L" : mancha escura do desenho numa peça clara que existe dos dois lados: na caixa, o que estiver mais escuro que o lado oposto recebe a cor do lado oposto
import sys,io,json,struct,numpy as np,cv2
from PIL import Image
n=sys.argv[1]; f=f'm3d/{n}/hd.glb'; b=open(f,'rb').read(); jl=struct.unpack_from('<I',b,12)[0]; J=json.loads(b[20:20+jl]); B=b[20+jl+8:]
pr=J['meshes'][0]['primitives'][0]
im=J['images'][J['textures'][J['materials'][pr.get('material',0)]['pbrMetallicRoughness']['baseColorTexture']['index']]['source']]; vw=J['bufferViews'][im['bufferView']]; o=vw.get('byteOffset',0); T=np.array(Image.open(io.BytesIO(B[o:o+vw['byteLength']])).convert('RGB')); H,W=T.shape[:2]
import trimesh
m=trimesh.load(f,force='mesh',process=False); v=np.array(m.vertices); uv=np.array(m.visual.uv); F=np.array(m.faces); lo,hi=v.min(0),v.max(0); al=hi[1]-lo[1]; c=v[F].mean(1); h=(c[:,1]-lo[1])/al; dx=np.abs(c[:,0]-(lo[0]+hi[0])/2)/al; z=c[:,2]/al
from scipy.spatial import cKDTree
lado,x0,x1,h0,h1,z0,dl=map(float,sys.argv[2].split(',')); xs=(c[:,0]-(lo[0]+hi[0])/2)/al
def pontos(k): # um ponto por texel: posição no corpo e pixel
    P=[];Q=[]
    for f_ in F[k]:
        t=np.stack([uv[f_][:,0]*W,(1-uv[f_][:,1])*H],-1); a=np.floor(t.min(0)).astype(int); e=np.ceil(t.max(0)).astype(int)+1; X,Y=np.meshgrid(np.arange(a[0],e[0]),np.arange(a[1],e[1])); q=np.stack([X.ravel(),Y.ravel()],-1)
        d=np.linalg.det(np.stack([t[1]-t[0],t[2]-t[0]]))
        if abs(d)<1e-9: continue
        r=q+.5-t[0]; u1=(r[:,0]*(t[2]-t[0])[1]-r[:,1]*(t[2]-t[0])[0])/d; u2=((t[1]-t[0])[0]*r[:,1]-(t[1]-t[0])[1]*r[:,0])/d; g=(u1>-.05)&(u2>-.05)&(u1+u2<1.05); u=np.stack([1-u1-u2,u1,u2],-1)[g]; P.append(u@v[f_]); Q.append(q[g])
    return np.concatenate(P),np.clip(np.concatenate(Q),0,[W-1,H-1])
cx=(h>h0)&(h<h1)&(z>z0); A,qa=pontos(cx&(xs*lado>x0)&(xs*lado<x1)); C_,qc=pontos(cx&(-xs*lado>x0-.02)&(-xs*lado<x1+.02)); C_[:,0]=lo[0]+hi[0]-C_[:,0]
L=cv2.cvtColor((T/255.).astype('f4'),cv2.COLOR_RGB2LAB); dd,k=cKDTree(C_).query(A,k=6); nova=np.median(L[qc[k][...,1],qc[k][...,0]],1); velha=L[qa[:,1],qa[:,0]]; ruim=(velha[:,0]<nova[:,0]-dl)&(nova[:,0]>55)
tr=cKDTree(A[ruim]) if ruim.any() else sys.exit('nada'); perto=tr.query(A)[0]<.004*al; perto&=nova[:,0]>45; L[qa[perto][:,1],qa[perto][:,0]]=nova[perto]
Tn=(np.clip(cv2.cvtColor(L,cv2.COLOR_LAB2RGB),0,1)*255+.5).astype(np.uint8); print(n,'texels trocados',int(perto.sum()),'altura e x',np.percentile((A[ruim][:,1]-lo[1])/al,[5,95]).round(3),np.percentile((A[ruim][:,0]-(lo[0]+hi[0])/2)/al,[5,95]).round(3))
bi=io.BytesIO(); Image.fromarray(Tn).save(bi,'PNG',compress_level=3); nb=bi.getvalue(); im['mimeType']='image/png'
# troca só a imagem dentro do glb
fim=B[o+vw['byteLength']:]; dif=0; novo=B[:o]+nb; posd=sorted([w for w in J['bufferViews'] if w.get('byteOffset',0)>o],key=lambda w:w['byteOffset']); sai=bytearray(novo)
for w in posd:
    while len(sai)%4: sai+=b'\0'
    oo=w['byteOffset']; w['byteOffset']=len(sai); sai+=B[oo:oo+w['byteLength']]
while len(sai)%4: sai+=b'\0'
vw['byteLength']=len(nb); J['buffers'][0]['byteLength']=len(sai); j=json.dumps(J,separators=(',',':')).encode(); j+=b' '*(-len(j)%4)
open(f,'wb').write(struct.pack('<III',0x46546C67,2,28+len(j)+len(sai))+struct.pack('<II',len(j),0x4E4F534A)+j+struct.pack('<II',len(sai),0x004E4942)+bytes(sai)); print(n,'espelhado')
