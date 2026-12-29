# sola.py nome [arquivo hd.glb] : a sola do pé (corte reto que nenhum desenho mostra) ganha a pele da perna do próprio desenho, com almofadas claras e dobras escuras. Só muda a pintura
import sys,io,json,struct,numpy as np,cv2
from PIL import Image
from scipy.ndimage import distance_transform_edt,gaussian_filter,label
n=sys.argv[1]; f=f'm3d/{n}/'+(sys.argv[2] if len(sys.argv)>2 else 'hd.glb'); b=open(f,'rb').read(); jl=struct.unpack_from('<I',b,12)[0]; J=json.loads(b[20:20+jl]); B=b[20+jl+8:]
pr=J['meshes'][0]['primitives'][0]
def ac(i):
    a=J['accessors'][i]; w=J['bufferViews'][a['bufferView']]; t={5126:np.float32,5125:np.uint32,5123:np.uint16}[a['componentType']]; k={'SCALAR':1,'VEC2':2,'VEC3':3}[a['type']]; o=w.get('byteOffset',0)+a.get('byteOffset',0); return np.frombuffer(B,t,a['count']*k,o).reshape(-1,k)
v=ac(pr['attributes']['POSITION']).astype(np.float64); uv=ac(pr['attributes']['TEXCOORD_0']); F=ac(pr['indices']).reshape(-1,3).astype(int); lo,hi=v.min(0),v.max(0); al=hi[1]-lo[1]
P=v[F]; N=np.cross(P[:,1]-P[:,0],P[:,2]-P[:,0]); N/=np.linalg.norm(N,axis=1,keepdims=True)+1e-12; h=(P[:,:,1].mean(1)-lo[1])/al; q=((N[:,1]<-.6)&(h<.035))|((h<.008)&(N[:,1]<.5)); print(n,'triângulos da sola',int(q.sum()))
im=J['images'][J['textures'][J['materials'][pr.get('material',0)]['pbrMetallicRoughness']['baseColorTexture']['index']]['source']]; vw=J['bufferViews'][im['bufferView']]; o=vw.get('byteOffset',0); T=np.array(Image.open(io.BytesIO(B[o:o+vw['byteLength']])).convert('RGB')); H,W=T.shape[:2]
# mapa da sola visto de baixo
R=1400; s=R/(max(hi[0]-lo[0],hi[2]-lo[2])*1.05); C=(lo+hi)/2; pl=lambda p:np.stack([(p[...,0]-C[0])*s+R/2,(p[...,2]-C[2])*s+R/2],-1)
M=np.zeros((R,R),np.uint8); [cv2.fillConvexPoly(M,t.astype(np.int32),1) for t in pl(P[q])]; M=cv2.morphologyEx(M,cv2.MORPH_CLOSE,np.ones((5,5),np.uint8)); D=distance_transform_edt(M); L,k=label(M); mx=np.ones((R,R))
for i in range(1,k+1): m=L==i; mx[m]=max(6,D[m].max())
r=D/mx; rng=np.random.default_rng(7); ru=lambda g:(lambda a:(a-a.mean())/a.std())(gaussian_filter(rng.standard_normal((R,R)),g))
luz=.62+.62*np.clip(r*2.2,0,1)**.7-.10*np.clip(r-.55,0,1)+.05*ru(9)+.035*ru(2.2); dob=np.abs(ru(14)); luz-=.20*np.exp(-(dob/.05)**2)*(r>.08)   # borda escura, almofada clara, dobras finas
# cor: a pele do peito do pé, tirada da própria pintura
hv=(v[:,1]-lo[1])/al; c=(hv>.025)&(hv<.07); px=np.clip((uv[c]*[W,H]).astype(int),0,[W-1,H-1]); cor=T[px[:,1],px[:,0]].astype(float); lu=cor.mean(1); a,bb=np.percentile(lu,[45,85]); pele=cor[lu>=np.percentile(lu,60)].mean(0); pele=pele.mean()+(pele-pele.mean())*1.5; pele=pele*.78; print('pele',pele.round())
S=np.clip(pele*luz[...,None],0,255).astype(np.float32); Tn=T.copy()
for t,u,ok in zip(pl(P[q]),uv[F[q]]*[W,H],range(q.sum())):
    x0,y0=np.floor(u.min(0)).astype(int)-2; x1,y1=np.ceil(u.max(0)).astype(int)+3; x0,y0=max(0,x0),max(0,y0); x1,y1=min(W,x1),min(H,y1)
    if x1<=x0 or y1<=y0: continue
    e=np.array([u[1]-u[0],u[2]-u[0]]).T
    if abs(np.linalg.det(e))<1e-2: Tn[y0:y1,x0:x1][:]=pele*.8; continue
    yy,xx=np.mgrid[y0:y1,x0:x1]; g=np.linalg.inv(e)@np.stack([(xx+.5-u[0,0]).ravel(),(yy+.5-u[0,1]).ravel()]); f_=1.5/max(1,np.sqrt(abs(np.linalg.det(e)))); d=((g[0]>-f_)&(g[1]>-f_)&(g.sum(0)<1+f_)).reshape(yy.shape)
    p=t[0]+g[0][:,None]*(t[1]-t[0])+g[1][:,None]*(t[2]-t[0]); m=cv2.remap(S,p[:,0].reshape(yy.shape).astype(np.float32),p[:,1].reshape(yy.shape).astype(np.float32),cv2.INTER_LINEAR,borderMode=cv2.BORDER_REPLICATE); z=Tn[y0:y1,x0:x1]; z[d]=m[d]
bi=io.BytesIO(); Image.fromarray(Tn).save(bi,'PNG',compress_level=3); nb=bi.getvalue(); im['mimeType']='image/png'
# troca só a imagem dentro do glb
fim=B[o+vw['byteLength']:]; dif=0; novo=B[:o]+nb; posd=sorted([w for w in J['bufferViews'] if w.get('byteOffset',0)>o],key=lambda w:w['byteOffset']); sai=bytearray(novo)
for w in posd:
    while len(sai)%4: sai+=b'\0'
    oo=w['byteOffset']; w['byteOffset']=len(sai); sai+=B[oo:oo+w['byteLength']]
while len(sai)%4: sai+=b'\0'
vw['byteLength']=len(nb); J['buffers'][0]['byteLength']=len(sai); j=json.dumps(J,separators=(',',':')).encode(); j+=b' '*(-len(j)%4)
open(f,'wb').write(struct.pack('<III',0x46546C67,2,28+len(j)+len(sai))+struct.pack('<II',len(j),0x4E4F534A)+j+struct.pack('<II',len(sai),0x004E4942)+bytes(sai)); print(n,'SOLA pintada')
