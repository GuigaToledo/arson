# um_olho.py entrada saida x1,y1 x2,y2 [rx,ry] : ciclopes, apaga os olhos laterais que o gerador inventa (pele no lugar)
import cv2,numpy as np,sys
g=cv2.imread(f'desenhos/{sys.argv[1]}.png'); P=[tuple(map(int,q.split(','))) for q in sys.argv[3:5]]; rx,ry=map(int,(sys.argv[5] if len(sys.argv)>5 else '12,9').split(',')); m=np.zeros(g.shape[:2],np.uint8); an=m.copy()
for p in P: cv2.ellipse(m,p,(rx,ry),0,0,360,255,-1); cv2.ellipse(an,(p[0],p[1]+ry+9),(rx,5),0,0,360,255,-1)
o=cv2.inpaint(g,m,4,cv2.INPAINT_TELEA).astype(np.float32); pele=np.median(g[an>0],0).astype(np.float32); r=np.random.default_rng(1); n=cv2.GaussianBlur(r.normal(0,1,m.shape).astype(np.float32),(0,0),.9)*9; k=cv2.GaussianBlur(m.astype(np.float32)/255,(0,0),1.5)
q=(k*.75)[...,None]; o=o*(1-q)+pele/pele.mean()*(o.mean(2)*.6+pele.mean()*.27)[...,None]*q+(n*k)[...,None]; o=np.clip(o,0,255).astype(np.uint8); cv2.imwrite(f'desenhos/{sys.argv[2]}.png',o)
x=(P[0][0]+P[1][0])//2; y=P[0][1]; f=lambda a:cv2.resize(a[max(y-90,0):y+90,x-90:x+90],(600,600),interpolation=3); cv2.imwrite(f'm3d/olho_{sys.argv[2]}.jpg',np.hstack([f(g),f(o)]))
