# tira os farrapos sob a bacia do Esqueleto: desenho, recorte e modelo (achata as "línguas" sem abrir buraco)
import cv2,numpy as np,trimesh
d='m3d/esqueleto/'; A=d+'antes/quadril/'; g=cv2.imread(A+'esqueleto_5.png'); H,W=g.shape[:2]; Y,X=np.mgrid[0:H,0:W]; s=cv2.cvtColor(g,cv2.COLOR_BGR2HSV)[...,1]; fundo=cv2.GaussianBlur(cv2.medianBlur(g,5),(0,0),1)
reg=(((X>468)&(X<530)&((X<520)|(Y>546)))|((X>527)&(X<565)))&(Y>538)&(Y<625); dif=np.abs(g.astype(int)-g[H//2,30].astype(int)).max(2); m=(reg&((s<62)|(Y>556))).astype(np.uint8); m=cv2.morphologyEx(m,cv2.MORPH_CLOSE,np.ones((3,3),np.uint8)); m=cv2.dilate(m,np.ones((3,3),np.uint8))
f=np.median(g[600:660,470:560].reshape(-1,3),0); o=g.astype(float); k=cv2.GaussianBlur(m.astype(np.float32),(0,0),.8)[...,None]; o=o*(1-k)+f*k; o=np.clip(o,0,255).astype(np.uint8); cv2.imwrite('desenhos/esqueleto_5.png',o)
r=cv2.imread(A+'malha_recorte.png',-1); a=r[...,3]; y,x=np.where(a>127); t=cv2.matchTemplate(g,r[y.min()+60:y.min()+180,x.min()+200:x.min()+290,:3],cv2.TM_CCOEFF_NORMED); _,c,_,p=cv2.minMaxLoc(t); ox,oy=x.min()+200-p[0],y.min()+60-p[1]; print('encaixe',round(c,3),ox,oy); M=np.zeros(a.shape,np.uint8); h,w=min(H,a.shape[0]-max(oy,0)),min(W,a.shape[1]-max(ox,0)); M[oy:oy+h,ox:ox+w]=m[:h,:w]; M=cv2.dilate(M,np.ones((3,3),np.uint8)); r[...,3]=np.where(M>0,0,a)
n,l,st,_=cv2.connectedComponentsWithStats((r[...,3]>40).astype(np.uint8)); 
for i in range(1,n):
    if st[i,4]<250: r[l==i,3]=0
cv2.imwrite(d+'malha_recorte.png',r)
for q in ('cor','malha'):
    M3=trimesh.load(A+q+'.glb',force='mesh',process=False); v=np.array(M3.vertices); lo,hi=v.min(0),v.max(0); al=hi[1]-lo[1]; h=(v[:,1]-lo[1])/al; x=np.abs(v[:,0]-(lo[0]+hi[0])/2)/al
    z=(v[:,2]-(lo[2]+hi[2])/2)/al; c=(x<.016)&(h<.49)&(h>.40); zc=np.median(z[c]); pub=(x<.02)&(h>.49)&(h<.52); print('z lingua',np.percentile(z[c],[2,50,98]).round(3),'z faixa',np.percentile(z[pub],[2,25,50,75,98]).round(3))
    corte=-.035; meio=(h<.505)&(h>.40)&(((x<.0125)&(z<-.004))|((x<.0195)&(z<-.045))); lado=(x>=.0125)&(x<.055)&(h<.482)&(h>.40)&~meio; mac=lambda h0,t:h0-t*(1-np.exp(-(h0-h)/t)); h2=np.where(meio,.505-(.505-h)*.13,np.where(lado,.482-(.482-h)*.30,h)); print(q,int(meio.sum()),int(lado.sum())); v[:,1]=lo[1]+h2*al; M3.vertices=v; M3.export(d+q+'.glb')
