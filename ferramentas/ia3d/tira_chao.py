# tira_chao.py nome_semente[,nome_semente...] : sombra do chão que ficou grudada nos pés no recorte. Grava o desenho já recortado (RGBA) em desenhos/<nome_semente>.png (o original vai para desenhos/com_sombra) e mostra antes|depois em m3d/chao.jpg
import sys,os,subprocess,shutil,numpy as np,cv2
from PIL import Image
T=[]
for n in sys.argv[1].split(','):
    f=f'desenhos/{n}.png'; g=f'desenhos/com_sombra/{n}.png'; os.path.exists(g) or shutil.copy(f,g); r=f'm3d/tmp_v/rec/{n}_recorte.png'
    if not os.path.exists(r): subprocess.run([sys.executable,'gera.py',g,f'm3d/tmp_v/rec/{n}.glb','42','40','--so-recorte'],stdout=subprocess.DEVNULL)
    a=np.array(Image.open(r).convert('RGBA')); m=a[...,3]>127; y=np.where(m)[0]; y0,y1=y.min(),y.max(); H=y1-y0; im=np.array(Image.open(g).convert('RGB')); q=lambda c:cv2.cvtColor((c/255.).astype('f4'),cv2.COLOR_RGB2LAB); bg=np.median(q(im)[-60:].reshape(-1,3),0)
    L=q(a[...,:3]); b=cv2.GaussianBlur(L[...,0],(0,0),1.2); gr=np.hypot(cv2.Sobel(b,cv2.CV_32F,1,0),cv2.Sobel(b,cv2.CV_32F,0,1))/8; ch=np.hypot(L[...,1]-bg[1],L[...,2]-bg[2])
    s=(m&(ch<6)&(gr<1.6)&(L[...,0]<bg[0]+3)&(L[...,0]>34)); s[:int(y1-.18*H)]=0; s=cv2.morphologyEx(s.astype(np.uint8),cv2.MORPH_OPEN,np.ones((5,5),np.uint8)); _,cc,st,_=cv2.connectedComponentsWithStats(s); perto=cv2.dilate((~m).astype(np.uint8),np.ones((13,13),np.uint8))
    k=np.zeros_like(s)
    for i in range(1,len(st)):
        c=cc==i
        if st[i,4]>H*H*.0004 and (perto[c]>0).sum()>.12*np.sqrt(st[i,4])*4: k|=c.astype(np.uint8)
    if k.any(): # cresce pela sombra vizinha: cinza, lisa e mais escura que o fundo
        so=(m&(ch<7)&(gr<3)&(L[...,0]>34)&(L[...,0]<bg[0]+3)).astype(np.uint8); so[:int(y1-.18*H)]=0
        for _ in range(60): k=cv2.dilate(k,np.ones((3,3),np.uint8))&(so|k)
    k=cv2.dilate(k,np.ones((7,7),np.uint8))&(ch<8); d=m&(k==0); faixa=np.zeros_like(m); faixa[int(y1-.19*H):]=1; d2=cv2.morphologyEx(d.astype(np.uint8),cv2.MORPH_OPEN,np.ones((7,7),np.uint8))>0; d=np.where(faixa,d2&d,d); _,cc,st,_=cv2.connectedComponentsWithStats(d.astype(np.uint8)); d=(cc==1+st[1:,4].argmax()) if len(st)>1 else d; d|=(m&~faixa); d|=(cv2.morphologyEx(d.astype(np.uint8),cv2.MORPH_CLOSE,cv2.getStructuringElement(cv2.MORPH_ELLIPSE,(31,31)))>0)&m&(L[...,0]<48)&faixa
    o=a.copy(); o[...,3]=np.where(d,a[...,3],0); tirou=int((m&~d).sum()); print(n,'tirou',tirou)
    if tirou>150: Image.fromarray(o).save(f)
    x=np.where(m)[1]; bx=(max(x.min()-8,0),int(y1-.16*H),min(x.max()+8,a.shape[1]),y1+6); t=Image.new('RGB',(1200,230),(255,0,255))
    for j,w in enumerate((a,o)): c=Image.fromarray(w).crop(bx); c=c.resize((590,int(c.height*590/c.width))); t.paste(c,(600*j,0),c)
    T.append(t)
v=Image.new('RGB',(1200*(1+(len(T)>5)),230*min(5,len(T))))
for i,t in enumerate(T): v.paste(t,(1200*(i//5),230*(i%5)))
v.save('m3d/chao.jpg')
