# rosto_lado.py nome xesq y0 y1 [xdir] : nas vistas de lado o gerador inventa rosto (olho a mais, boca fechada). Do nariz até x (imagem de 1024; o lado direito é o espelho) volta o rosto do modelo, que vem do desenho da frente
import sys,os,shutil,cv2,numpy as np
from PIL import Image
n=sys.argv[1]; x,y0,y1=map(float,sys.argv[2:5]); xd=float(sys.argv[5]) if len(sys.argv)>5 else 1024-x; d=f'm3d/{n}/'; os.makedirs(d+'antes',exist_ok=True); lab=lambda a:cv2.cvtColor((a/255.).astype('f4'),cv2.COLOR_RGB2LAB)
for v in ('esq','dir'):
    p=d+f'r_{v}.png'; g=d+f'antes/rl_{v}.png'; os.path.exists(g) or shutil.copy(p,g); r=np.array(Image.open(g).convert('RGB')); e=np.array(Image.open(d+f'e_{v}.png').convert('RGB').resize(r.shape[1::-1],3)); H,W=r.shape[:2]; s=W/1024; Y,X=np.mgrid[0:H,0:W]/s; t=np.clip(((x-X) if v=='esq' else (X-xd))/14,0,1)*np.clip((Y-y0)/12,0,1)*np.clip((y1-Y)/12,0,1)
    A,B=lab(e),lab(r); al=np.array(Image.open(d+f'v_{v}.png').convert('RGBA').resize((W,H)))[...,3]>200; k=(t>.5)&al; A[...,1:]+=(np.median(B[k],0)-np.median(A[k],0))[1:]*.7; A[...,0]+=(np.median(B[k],0)-np.median(A[k],0))[0]*.7
    b=cv2.GaussianBlur(A[...,0],(0,0),2*s); A[...,0]+=.8*(A[...,0]-b); o=B+(A-B)*t[...,None]; o=(np.clip(cv2.cvtColor(o.astype('f4'),cv2.COLOR_LAB2RGB),0,1)*255+.5).astype(np.uint8); Image.fromarray(o).save(p); shutil.copy(p,d+f'antes/r_{v}.png'); print(v,'rosto trocado')
