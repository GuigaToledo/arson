# azul_tex.py nome [arquivo] [limite b, padrão -1] : na textura final, todo ponto azulado (sobra das partes que o braço escondia na pintura) recebe a cor que o resto do corpo tem na mesma claridade. A luz e o desenho não mudam
import sys,io,json,struct,numpy as np,cv2
from PIL import Image
n=sys.argv[1]; f=f'm3d/{n}/'+(sys.argv[2] if len(sys.argv)>2 else 'hd.glb'); lim=float(sys.argv[3]) if len(sys.argv)>3 else -1.; b=open(f,'rb').read(); jl=struct.unpack_from('<I',b,12)[0]; J=json.loads(b[20:20+jl]); B=b[20+jl+8:]
pr=J['meshes'][0]['primitives'][0]
im=J['images'][J['textures'][J['materials'][pr.get('material',0)]['pbrMetallicRoughness']['baseColorTexture']['index']]['source']]; vw=J['bufferViews'][im['bufferView']]; o=vw.get('byteOffset',0); T=np.array(Image.open(io.BytesIO(B[o:o+vw['byteLength']])).convert('RGB')); H,W=T.shape[:2]
L=cv2.cvtColor((T/255.).astype('f4'),cv2.COLOR_RGB2LAB); z=L[::4,::4].reshape(-1,3); q=z[z[:,2]>2]; c=np.arange(2,98,4); ea,eb=[np.array([np.median(q[np.abs(q[:,0]-x)<5,k]) if (np.abs(q[:,0]-x)<5).sum()>200 else 6 for x in c]) for k in (1,2)]
w=np.clip((lim-cv2.blur(L[...,2],(5,5)))/2.5,0,1); w=cv2.blur(w,(3,3)); L[...,1]+=w*(np.interp(L[...,0],c,ea)-L[...,1]); L[...,2]+=w*(np.interp(L[...,0],c,eb)-L[...,2]); Tn=(np.clip(cv2.cvtColor(L,cv2.COLOR_LAB2RGB),0,1)*255+.5).astype(np.uint8); print(n,'azulado %.1f%% da textura'%(100*(w>.3).mean()))
bi=io.BytesIO(); Image.fromarray(Tn).save(bi,'PNG',compress_level=3); nb=bi.getvalue(); im['mimeType']='image/png'
# troca só a imagem dentro do glb
fim=B[o+vw['byteLength']:]; dif=0; novo=B[:o]+nb; posd=sorted([w for w in J['bufferViews'] if w.get('byteOffset',0)>o],key=lambda w:w['byteOffset']); sai=bytearray(novo)
for w in posd:
    while len(sai)%4: sai+=b'\0'
    oo=w['byteOffset']; w['byteOffset']=len(sai); sai+=B[oo:oo+w['byteLength']]
while len(sai)%4: sai+=b'\0'
vw['byteLength']=len(nb); J['buffers'][0]['byteLength']=len(sai); j=json.dumps(J,separators=(',',':')).encode(); j+=b' '*(-len(j)%4)
open(f,'wb').write(struct.pack('<III',0x46546C67,2,28+len(j)+len(sai))+struct.pack('<II',len(j),0x4E4F534A)+j+struct.pack('<II',len(sai),0x004E4942)+bytes(sai)); print(n,'AZUL corrigido')
