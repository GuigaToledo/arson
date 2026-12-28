# rei_pelo.py : Rei Goblin - pelo no lugar das caveiras inventadas nos ombros, fundo branco tapado, braço no tom da pele
import cv2,json,numpy as np
d='m3d/rei_goblin/'; o=d+'antes/vistas_caveira/'; L=lambda n:cv2.imread(o+n+'_cheia.png')
at=cv2.imread(d+'r_atras.png'); F=at[178:272,425:545].astype(np.float32); F=np.concatenate([F,F[::-1]],0); F=np.concatenate([F,F[:,::-1]],1)
def pelo(g,pol,ref,b=3):
    m=np.zeros(g.shape[:2],np.uint8); cv2.fillPoly(m,[np.array(pol,np.int32)],255); x,y,w,h=cv2.boundingRect(np.array(pol,np.int32)); f=np.tile(F,(3,3,1))[:h,:w]
    rx0,ry0,rx1,ry1=ref; r=g[ry0:ry1,rx0:rx1].reshape(-1,3).astype(np.float32); f=(f-f.mean((0,1)))*.62+np.array([66,78,112],np.float32); t=g.astype(np.float32); t2=t.copy(); t2[y:y+h,x:x+w]=f
    a=cv2.GaussianBlur(m.astype(np.float32)/255,(0,0),b)[...,None]; return np.clip(t*(1-a)+t2*a,0,255).astype(np.uint8)
def branco(g,x0,y0,x1,y1,lim=165):
    c=g[y0:y1,x0:x1]; h=cv2.cvtColor(c,cv2.COLOR_BGR2HSV); m=((h[...,2]>lim)&(h[...,1]<45)).astype(np.uint8)*255; m=cv2.dilate(m,np.ones((9,9),np.uint8)); g=g.copy(); g[y0:y1,x0:x1]=cv2.inpaint(c,m,5,cv2.INPAINT_TELEA); print('branco',int((m>0).sum())); return g
e=lambda P,x,y,s:[(x+a*s,y+b*s) for a,b in P]
g=L('r_esq'); g=pelo(g,e([(232,185),(262,170),(300,190),(330,190),(332,235),(305,285),(290,328),(255,325),(236,285),(224,240)],300,60,.92),(525,200,560,250))
l=cv2.cvtColor(g,cv2.COLOR_BGR2LAB).astype(np.float32); m=np.zeros(g.shape[:2],np.float32); m[375:760,500:640]=1; m=cv2.GaussianBlur(m,(0,0),14); pele=np.clip((l[...,1]-131)/8,0,1)*m; l[...,1]+=14*pele; l[...,2]+=11*pele; g=cv2.cvtColor(np.clip(l,0,255).astype(np.uint8),cv2.COLOR_LAB2BGR); cv2.imwrite(d+'r_esq_cheia.png',g)
g=L('r_dir'); g=pelo(g,e([(138,205),(185,192),(228,212),(232,260),(218,310),(186,352),(160,335),(142,290),(134,245)],300,60,.92),(405,195,470,235)); cv2.imwrite(d+'r_dir_cheia.png',g)
g=L('r_ba'); g=pelo(g,e([(142,140),(165,190),(190,192),(232,205),(236,250),(212,292),(135,298),(128,270),(165,255),(150,200)],200,60,1.2),(345,340,385,375)); g=branco(g,600,440,740,560); cv2.imwrite(d+'r_ba_cheia.png',g)
g=L('r_bb'); g=pelo(g,e([(270,200),(310,215),(345,175),(425,175),(420,215),(375,245),(368,300),(345,302),(305,265),(300,240),(268,215)],200,60,1.2),(450,270,520,310)); g=branco(g,310,440,400,560); cv2.imwrite(d+'r_bb_cheia.png',g)
b=json.load(open(d+'frente.json'))['caixa']; w,h=b[2]-b[0],b[3]-b[1]; g=L('frente'); g=branco(g,int(b[0]+w*.32),int(b[1]+h*.68),int(b[0]+w*.68),int(b[1]+h*.88),150); cv2.imwrite(d+'frente_cheia.png',g)
T=[g[int(b[1]+h*.66):int(b[1]+h*.9),int(b[0]+w*.3):int(b[0]+w*.7)]]+[cv2.imread(d+k+'_cheia.png')[60:660,200:800] for k in('r_esq','r_dir','r_ba','r_bb')]
cv2.imwrite('m3d/v.jpg',np.concatenate([cv2.resize(t,(480,480)) for t in T],1))
