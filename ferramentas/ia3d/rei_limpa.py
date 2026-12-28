# limpa.py vistas : cobre com pelo os respingos claros da capa e tira o cinza do braço, antes da repintura dos lados
import sys,numpy as np,cv2
from PIL import Image
d='m3d/rei_goblin/'; g=np.array(Image.open('desenhos/rei_goblin_costas.png').convert('RGB')).astype(float); r=np.random.default_rng(3)
CL=[(190,142),(205,165),(240,178),(255,200),(286,205),(284,235),(290,262),(318,278),(312,312),(250,335),(190,340),(140,322),(112,270),(115,210),(160,165)]; CB=[(165,235),(205,226),(250,190),(285,185),(330,168),(395,180),(438,215),(420,250),(385,318),(310,345),(200,368),(150,388),(115,372),(85,345),(78,300),(100,285),(150,285),(165,262)]
BL=[(160,330),(292,325),(285,405),(180,430)]; BB=[(98,380),(218,362),(208,430),(108,452)]; esp=lambda p:[(500-x,y) for x,y in p]
Q={'dir':(CL,BL),'esq':(esp(CL),esp(BL)),'ba':(CB,BB),'bb':(esp(CB),esp(BB))}
def masc(p,s): m=np.zeros((1024,1024),np.uint8); cv2.fillPoly(m,[np.array([(x*1.2+212,y*1.2) for x,y in p],np.int32)],255); return cv2.GaussianBlur(m,(0,0),s)[...,None]/255.
F=[(x,y,96,66) for x in (340,400,470,540,600) for y in (205,226)]
for k in sys.argv[1].split(','):
    a=np.array(Image.open(d+f'v_{k}.png').convert('RGBA')).astype(float); v=a[...,:3]; c,b=Q[k]; M=masc(c,2.5); o=v.copy(); xs=[x*1.2+212 for x,_ in c]; ys=[y*1.2 for _,y in c]; cx=np.mean(xs)
    for y in np.arange(max(ys)+20,min(ys)-30,-18):
        for x in np.arange(min(xs)-20,max(xs)+40,36)+r.uniform(-9,9):
            X,Y,w,h=F[r.integers(len(F))]; p=g[Y:Y+h,X:X+w]; p=p[:,::-1] if r.random()<.5 else p; R=cv2.getRotationMatrix2D((w/2,h/2),float((cx-x)*.13+r.uniform(-8,8)),1.1); p=cv2.warpAffine(p,R,(w,h),borderMode=cv2.BORDER_REFLECT); yy,xx=np.mgrid[0:h,0:w]; m=np.clip(np.clip(1.25-np.hypot((xx-w/2)/(w*.42),(yy-h/2)/(h*.42)),0,1)*3,0,1)[...,None]
            x0,y0=int(x-w/2),int(y-h/2); o[y0:y0+h,x0:x0+w]=o[y0:y0+h,x0:x0+w]*(1-m)+p*m
    # luz e sombra do volume: as da própria vista, bem borradas
    l=cv2.GaussianBlur((v@[.3,.59,.11]).astype(np.float32),(0,0),22); l0=cv2.GaussianBlur((o@[.3,.59,.11]).astype(np.float32),(0,0),22); o*=np.clip(l/np.maximum(l0,1),.72,1.12)[...,None]
    v=v*(1-M)+o*M
    s=(v.max(2)-v.min(2)); W=masc(b,4)*(1-M)*np.clip((115-s)/40,0,1)[...,None]; lum=np.clip((v@[.3,.59,.11])/95,.6,1.35)[...,None]; v=v*(1-W)+np.array([186,58,50])*lum*W
    a[...,:3]=np.clip(v,0,255); Image.fromarray(a.astype(np.uint8)).save(d+f'v_{k}.png'); print('limpa',k)
