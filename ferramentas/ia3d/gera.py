# imagem -> 3D na placa de 6 GB: carrega uma parte por vez. uso: gera.py entrada.png saida.glb [semente] [passos]
import sys,os,time,gc
R=os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0,R+'/TripoSG')
import numpy as np,torch,cv2,trimesh
from PIL import Image
ent,sai=sys.argv[1:3]; sem=int(sys.argv[3]) if len(sys.argv)>3 else 42; pas=int(sys.argv[4]) if len(sys.argv)>4 else 40; W=R+'/pesos'; D='cuda'; H=torch.float16; t0=time.time()
def diz(*a): print('%4ds'%(time.time()-t0),*a,'| pico %.1f GB'%(torch.cuda.max_memory_allocated()/1e9),flush=True)
def recorta(p):
    im=Image.open(p)
    if im.mode=='RGBA' and im.getchannel('A').getextrema()[0]<250: a=np.array(im.getchannel('A'))>127; rgb=np.array(im.convert('RGB'))
    else:
        rgb=np.array(im.convert('RGB')); h,w=rgb.shape[:2]; m=np.full((h,w),cv2.GC_PR_BGD,np.uint8); g=rgb.astype(np.float32)
        linha=np.median(np.concatenate([g[:,:w//25],g[:,-w//25:]],1),1)[:,None]; d=np.abs(g-linha).max(2); m[d>38]=cv2.GC_PR_FGD; b=w//40; m[:,:b]=m[:,-b:]=0; m[:b//2]=0; m[-b//2:]=0
        cv2.grabCut(rgb[:,:,::-1].copy(),m,None,np.zeros((1,65)),np.zeros((1,65)),6,cv2.GC_INIT_WITH_MASK); a=(m==1)|(m==3); a=cv2.morphologyEx(a.astype(np.uint8),cv2.MORPH_OPEN,np.ones((3,3),np.uint8))
        n,l,s,_=cv2.connectedComponentsWithStats(a); a=l==1+np.argmax(s[1:,4]); n,l,s,_=cv2.connectedComponentsWithStats((~a).astype(np.uint8)); a=~np.isin(l,[k for k in range(1,n) if s[k,4]>h*w*.0004])
        # partes claras parecidas com o fundo (cabelo branco, osso, gelo): fundo liso ajustado por polinômio; o que difere um pouco dele, acima dos pés, também é corpo
        Y,X=np.mgrid[0:h,0:w]/float(h); T=np.stack([np.ones_like(X),X,Y,X*X,X*Y,Y*Y,X**3,Y**3,X*X*Y,X*Y*Y],-1); fora=cv2.dilate(a.astype(np.uint8),np.ones((61,61),np.uint8))==0; ya=np.where(a)[0]; teto=ya.min()+.78*np.ptp(ya); fora&=Y*h<teto+.05*h
        gb=cv2.GaussianBlur(g,(0,0),1.2); K=np.linalg.lstsq(T[fora][::7],gb[fora][::7],rcond=None)[0]; r=np.abs(gb-T@K).max(2); lim=max(7.,4*np.percentile(r[fora],90)); e=(r>lim)&(Y*h<teto); e&=not os.path.basename(p).startswith(('aranha','fantasma')); e=cv2.morphologyEx((e|a).astype(np.uint8),cv2.MORPH_CLOSE,np.ones((5,5),np.uint8)); e=cv2.morphologyEx(e,cv2.MORPH_OPEN,np.ones((5,5),np.uint8))|a.astype(np.uint8)
        n,l,s,_=cv2.connectedComponentsWithStats(e); a=l==1+np.argmax(s[1:,4]); n,l,s,_=cv2.connectedComponentsWithStats((~a).astype(np.uint8)); a=~np.isin(l,[k for k in range(1,n) if s[k,4]>h*w*.0004])
    y,x=np.where(a); y0,y1,x0,x1=y.min(),y.max()+1,x.min(),x.max()+1; s=int(max(y1-y0,x1-x0)*1.2); o=np.full((s,s,3),255,np.uint8); f=np.where(a[...,None],rgb,255)[y0:y1,x0:x1]; oy,ox=(s-(y1-y0))//2,(s-(x1-x0))//2; o[oy:oy+y1-y0,ox:ox+x1-x0]=f; al=np.zeros((s,s),np.uint8); al[oy:oy+y1-y0,ox:ox+x1-x0]=a[y0:y1,x0:x1]*255
    return Image.fromarray(o),Image.fromarray(np.dstack([o,al]))
img,rgba=recorta(ent); rgba.save(os.path.splitext(sai)[0]+'_recorte.png'); diz('recorte',img.size)
if '--so-recorte' in sys.argv: sys.exit()
from transformers import Dinov2Model,BitImageProcessor
from triposg.models.transformers import TripoSGDiTModel
from triposg.models.autoencoders import TripoSGVAEModel
from triposg.schedulers import RectifiedFlowScheduler
from triposg.inference_utils import hierarchical_extract_geometry
def extrai(dec,d0,d1,B=1.005):
    # do grosso para o fino: refina só as células que a superfície atravessa, com 1 de folga (2 no começo, por causa de peças finas)
    from skimage import measure; mp=torch.nn.functional.max_pool3d; tot=0
    def val(ix,n):   # ponto da grade -> posição, igual em todos os níveis (n+1 pontos por lado)
        return torch.cat([dec((ix[k:k+400000].float()*(2*B/n)-B)[None].to(H))[0,:,0].float() for k in range(0,len(ix),400000)])
    n=2**d0; a=torch.arange(n+1,device=D); g=val(torch.stack(torch.meshgrid(a,a,a,indexing='ij'),-1).view(-1,3),n).view(n+1,n+1,n+1); tot=g.numel()
    for d in range(d0+1,d1+1):
        s=(g>0).float()[None,None]; r=1 if d>d0+1 else 2; q=(mp(s,2*r+1,1,r)!=-mp(-s,2*r+1,1,r))|(mp((g>-1.5).float()[None,None]*(g<=0),3,1,1)>0) if d<=d0+2 else (mp(s,3,1,1)!=-mp(-s,3,1,1)); n*=2
        g=torch.nn.functional.interpolate(g[None,None],size=(n+1,)*3,mode='trilinear',align_corners=True)[0,0]; q=torch.nn.functional.interpolate(q.float(),size=(n+1,)*3,mode='trilinear',align_corners=True)[0,0]>.4
        ix=torch.nonzero(q); del q; g[ix[:,0],ix[:,1],ix[:,2]]=val(ix,n); tot+=len(ix); diz('nivel',n,'pontos',len(ix)); del ix; torch.cuda.empty_cache()
    v,f,_,_=measure.marching_cubes(g.cpu().numpy(),0,method='lewiner'); return (v*(2*B/n)-B).astype(np.float32),f
# modo leve: com o arquivo "leve" na pasta, descansa a placa entre as partes do cálculo (o dono vendo filme)
import ctypes; ctypes.windll.kernel32.SetPriorityClass(ctypes.windll.kernel32.GetCurrentProcess(),0x4000)
_ult=[time.time()]
def folga(*_):
    if os.path.exists('leve'): torch.cuda.synchronize(); time.sleep(min(1.,max(.02,(time.time()-_ult[0])*(1/__import__('leve').ritmo()-1))))
    _ult[0]=time.time()
def peso(n):   # pasta do modelo (a versão _fp16 se existir), lida de ponta a ponta antes: no HD a leitura aos pedaços leva 10 vezes mais
    p=W+'/'+n; p=p+'_fp16' if os.path.exists(p+'_fp16/ok') else p
    for f in os.listdir(p):
        if f.endswith('.safetensors'):
            with open(p+'/'+f,'rb') as h:
                while h.read(16<<20): pass
    return p
def limpa(): gc.collect(); torch.cuda.empty_cache()
with torch.no_grad():
    LA=os.path.splitext(sai)[0]+'_lat.npy'
    if '--do-latente' in sys.argv: x=torch.from_numpy(np.load(LA)).to(D,H)
    else:
        e=Dinov2Model.from_pretrained(peso('image_encoder_dinov2')).to(D); px=BitImageProcessor.from_pretrained(W+'/feature_extractor_dinov2')(img,return_tensors='pt').pixel_values.to(D); c=e(px).last_hidden_state.to(H); del e; limpa(); diz('imagem lida',tuple(c.shape))
        t=TripoSGDiTModel.from_pretrained(peso('transformer'),torch_dtype=H,low_cpu_mem_usage=True).to(D).eval(); s=RectifiedFlowScheduler.from_pretrained(W+'/scheduler'); s.set_timesteps(pas,device=D); diz('modelo na placa')
        for _b in t.blocks: _b.register_forward_hook(folga)
        x=torch.randn((1,2048,t.config.in_channels),generator=torch.Generator(D).manual_seed(sem),device=D,dtype=H); z=torch.zeros_like(c)
        for i,k in enumerate(s.timesteps):
            u=t(x,k.expand(1),encoder_hidden_states=z,return_dict=False)[0]; v=t(x,k.expand(1),encoder_hidden_states=c,return_dict=False)[0]; x=s.step(u+7.*(v-u),k,x,return_dict=False)[0].to(H)
            if not torch.isfinite(x).all(): diz('NAN no passo',i); sys.exit(3)
            if i%5==0: diz('passo',i+1,'de',pas)
        del t; limpa(); np.save(os.path.splitext(sai)[0]+'_lat.npy',x.cpu().numpy())
    a=TripoSGVAEModel.from_pretrained(peso('vae'),torch_dtype=H).to(D).eval(); 
    def dec(p):
        with torch.autocast('cuda',dtype=H): r=a.decode(x,sampled_points=p).sample
        folga(); return r
    P0,P1=map(int,os.environ.get('PROF','6,9').split(','))
    vv,ff=extrai(dec,P0,P1)
m=trimesh.Trimesh(vv,np.ascontiguousarray(ff)); diz('malha',len(m.faces)); m.export(sai); diz('salvo')
