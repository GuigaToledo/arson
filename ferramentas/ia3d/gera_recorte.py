# recorte do desenho (cópia da função de gera.py, para usar sem carregar o gerador)
import os,numpy as np,cv2
from PIL import Image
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
