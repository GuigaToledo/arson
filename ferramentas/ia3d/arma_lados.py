# arma_lados.py nome [cx,cy,rx,ry = elipse da ponta no desenho] [h da cabeça, padrão .72] : lados da arma que o desenho da frente não alcança. A lateral recebe a mesma pintura da frente, girada; as pontas do tronco recebem os anéis da madeira do próprio desenho
import sys,io,json,struct,numpy as np,cv2
from PIL import Image
n=sys.argv[1]; f=f'm3d/{n}/hd.glb'; E=[float(x) for x in sys.argv[2].split(',')] if len(sys.argv)>2 and sys.argv[2]!='-' else None; hc=float(sys.argv[3]) if len(sys.argv)>3 else .72; b=open(f,'rb').read(); jl=struct.unpack_from('<I',b,12)[0]; J=json.loads(b[20:20+jl]); B=b[20+jl+8:]
pr=J['meshes'][0]['primitives'][0]
def ac(i):
    a=J['accessors'][i]; w=J['bufferViews'][a['bufferView']]; t={5126:np.float32,5125:np.uint32,5123:np.uint16}[a['componentType']]; k={'SCALAR':1,'VEC2':2,'VEC3':3}[a['type']]; o=w.get('byteOffset',0)+a.get('byteOffset',0); return np.frombuffer(B,t,a['count']*k,o).reshape(-1,k)
v=ac(pr['attributes']['POSITION']).astype(np.float64); uv=ac(pr['attributes']['TEXCOORD_0']); F=ac(pr['indices']).reshape(-1,3).astype(int); lo,hi=v.min(0),v.max(0); al=hi[1]-lo[1]
im=J['images'][J['textures'][J['materials'][pr.get('material',0)]['pbrMetallicRoughness']['baseColorTexture']['index']]['source']]; vw=J['bufferViews'][im['bufferView']]; o=vw.get('byteOffset',0); T=np.array(Image.open(io.BytesIO(B[o:o+vw['byteLength']])).convert('RGB')); H,W=T.shape[:2]
P=v[F]; N=np.cross(P[:,1]-P[:,0],P[:,2]-P[:,0]); N/=np.linalg.norm(N,axis=1,keepdims=True)+1e-12; M=P.mean(1); h=(M[:,1]-lo[1])/al; Tn=T.copy()
R=Image.open(f'm3d/{n}/malha_recorte.png').convert('RGBA'); x0,y0,x1,y1=R.getchannel('A').getbbox(); R=np.array(R); a=R[...,3]>200; k=(y1-y0)/al; from scipy.ndimage import distance_transform_edt as edt
R=R[...,:3][tuple(edt(~cv2.erode(a.astype(np.uint8),np.ones((5,5),np.uint8)).astype(bool),return_distances=False,return_indices=True))].astype(np.float32)   # borda estendida
eixo=np.median(v[(v[:,1]-lo[1]>.2*al)&(v[:,1]-lo[1]<.6*al)],0); yl=lambda p:y0+(hi[1]-p[...,1])*k
def pinta(q,S,mapa):
    for t,p3,u in zip(mapa(P[q],N[q]),P[q],uv[F[q]]*[W,H]):
        a0,b0=np.floor(u.min(0)).astype(int)-2; a1,b1=np.ceil(u.max(0)).astype(int)+3; a0,b0=max(0,a0),max(0,b0); a1,b1=min(W,a1),min(H,b1)
        if a1<=a0 or b1<=b0: continue
        e=np.array([u[1]-u[0],u[2]-u[0]]).T; dt=abs(np.linalg.det(e))
        if dt<1e-2: continue
        yy,xx=np.mgrid[b0:b1,a0:a1]; g=np.linalg.inv(e)@np.stack([(xx+.5-u[0,0]).ravel(),(yy+.5-u[0,1]).ravel()]); f_=1.5/max(1,np.sqrt(dt)); d=((g[0]>-f_)&(g[1]>-f_)&(g.sum(0)<1+f_)).reshape(yy.shape)
        p=t[0]+g[0][:,None]*(t[1]-t[0])+g[1][:,None]*(t[2]-t[0]); m=cv2.remap(S,p[:,0].reshape(yy.shape).astype(np.float32),p[:,1].reshape(yy.shape).astype(np.float32),cv2.INTER_LINEAR,borderMode=cv2.BORDER_REPLICATE); z=Tn[b0:b1,a0:a1]; z[d]=np.clip(m[d],0,255)
q=(np.abs(N[:,2])<.6)&(h<hc); pinta(q,R,lambda p,n_:np.stack([x0+(eixo[0]-lo[0])*k+(p[...,2]-eixo[2])*np.sign(n_[:,0])[:,None]*-k,yl(p)],-1)); print(n,'lateral',int(q.sum()))
if E:
    S=np.array(Image.open(f'desenhos/{n}_5.png').convert('RGB')).astype(np.float32); S=cv2.resize(S,None,fx=4,fy=4,interpolation=cv2.INTER_LANCZOS4); E=[4*x for x in E]; cx=(lo[0]+hi[0])/2; mw=(hi[0]-lo[0])/2
    for sg in (-1,1):
        q=(N[:,0]*sg>.6)&(h>hc)&((M[:,0]-cx)*sg>.8*mw); c=M[q][:,1:]; c0=(np.percentile(c,2,0)+np.percentile(c,98,0))/2; r=np.percentile(np.linalg.norm(c-c0,axis=1),97)
        def mapa(p,n_): d=(p[...,1:]-c0)/r; l=np.linalg.norm(d,axis=-1,keepdims=True); d=d*np.minimum(1,.97/np.maximum(l,1e-6)); return np.stack([E[0]+d[...,1]*sg*E[2],E[1]-d[...,0]*E[3]],-1)
        pinta(q,S,mapa); print('ponta',sg,int(q.sum()),'raio %.3f'%(r/al))
bi=io.BytesIO(); Image.fromarray(Tn).save(bi,'PNG',compress_level=3); nb=bi.getvalue(); im['mimeType']='image/png'
# troca só a imagem dentro do glb
fim=B[o+vw['byteLength']:]; dif=0; novo=B[:o]+nb; posd=sorted([w for w in J['bufferViews'] if w.get('byteOffset',0)>o],key=lambda w:w['byteOffset']); sai=bytearray(novo)
for w in posd:
    while len(sai)%4: sai+=b'\0'
    oo=w['byteOffset']; w['byteOffset']=len(sai); sai+=B[oo:oo+w['byteLength']]
while len(sai)%4: sai+=b'\0'
vw['byteLength']=len(nb); J['buffers'][0]['byteLength']=len(sai); j=json.dumps(J,separators=(',',':')).encode(); j+=b' '*(-len(j)%4)
open(f,'wb').write(struct.pack('<III',0x46546C67,2,28+len(j)+len(sai))+struct.pack('<II',len(j),0x4E4F534A)+j+struct.pack('<II',len(sai),0x004E4942)+bytes(sai)); print(n,'LADOS pintados')
