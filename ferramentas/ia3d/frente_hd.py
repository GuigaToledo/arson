# frente_hd.py nome : prepara o desenho para a projeção (cor do corpo esticada para fora do contorno, sem borda cinza) e as vistas repintadas
import sys,json,os,numpy as np,cv2
from PIL import Image
from scipy.ndimage import distance_transform_edt
d=f'm3d/{sys.argv[1]}/'
def cheia(rgb,a,k,sai): e=cv2.erode(a.astype(np.uint8),np.ones((k,k),np.uint8)); i=distance_transform_edt(e==0,return_distances=False,return_indices=True); Image.fromarray(rgb[i[0],i[1]]).save(sai)
im=np.array(Image.open(d+'malha_recorte.png').convert('RGBA')); a=im[...,3]>127; y,x=np.where(a); cheia(im[...,:3],a,5,d+'frente_cheia.png'); lab=lambda q:cv2.cvtColor((q/255.).astype('f4'),cv2.COLOR_RGB2LAB); F=lab(im[...,:3]); F=F[a]; fm,fs=F.mean(0),F.std(0); json.dump({'caixa':[int(x.min()),int(y.min()),int(x.max()),int(y.max())],'lado':im.shape[0]},open(d+'frente.json','w'))
for n in ('atras','costas','esq','dir','ba','bb'):
    if os.path.exists(d+f'r_{n}.png'): m=np.array(Image.open(d+f'v_{n}.png').convert('RGBA'))[...,3]>200; r=np.array(Image.open(d+f'r_{n}.png').convert('RGB').resize(m.shape[::-1],Image.LANCZOS)); L0=lab(r); bg=np.median(L0[:40].reshape(-1,3),0); cor=n!='atras' and not os.path.exists(d+f'r_{n}_ok'); par=(np.abs(L0[...,0]-bg[0])<16)&(np.hypot(L0[...,1]-bg[1],L0[...,2]-bg[2])<9); _,cc=cv2.connectedComponents((par|~m).astype(np.uint8)); m=m&(cc!=cc[0,0]); e=cv2.erode(m.astype(np.uint8),np.ones((7,7),np.uint8))>0; q=lab(r); g=np.clip(fs/q[e].std(0),.8,1.45); q=(q-q[e].mean(0))*g+q[e].mean(0)*.35+fm*.65 if cor else q; q[...,0]=np.clip(q[...,0],0,100); r=(np.clip(cv2.cvtColor(q.astype('f4'),cv2.COLOR_LAB2RGB),0,1)*255).astype(np.uint8); cheia(r,m,11,d+f'r_{n}_cheia.png')
