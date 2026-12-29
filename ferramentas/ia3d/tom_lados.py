# tom_lados.py nome ref=alvo,... [força] : iguala a cor e a luz de uma vista repintada à outra (ex. dir=esq bb=ba), mantendo os detalhes
import sys,cv2,numpy as np
from PIL import Image
n=sys.argv[1]; L=lambda a:cv2.cvtColor((a/255.).astype('f4'),cv2.COLOR_RGB2LAB)
for q in sys.argv[2:]:
    r,t=q.split('='); I={}
    for v in (r,t): a=np.array(Image.open(f'm3d/{n}/r_{v}.png').convert('RGB')); m=np.array(Image.open(f'm3d/{n}/v_{v}.png').convert('RGBA').resize(a.shape[1::-1]))[...,3]>200; I[v]=(a,cv2.erode(m.astype(np.uint8),np.ones((9,9),np.uint8))>0)
    A,B=L(I[r][0])[I[r][1]],L(I[t][0]); m=I[t][1]; b=B[m]; o=B.copy()
    for k in range(3): u=np.linspace(2,98,25); s=np.maximum.accumulate(np.percentile(b[:,k],u)+np.arange(25)*1e-3); o[...,k]+=np.interp(B[...,k],s,np.percentile(A[:,k],u)-s)*.9
    w=cv2.GaussianBlur(cv2.dilate(m.astype(np.uint8),np.ones((13,13),np.uint8)).astype('f4'),(0,0),1)[...,None]; o=np.clip(cv2.cvtColor(o.astype('f4'),cv2.COLOR_LAB2RGB),0,1)*255; bg=np.abs(I[t][0].astype(int)-178).max(2)<5; w[bg]=0
    Image.fromarray((I[t][0]*(1-w)+o*w).astype(np.uint8)).save(f'm3d/{n}/r_{t}.png'); print(t,'cor',b.mean(0).round(1),'->',A.mean(0).round(1))
