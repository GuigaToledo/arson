import cv2,numpy as np
def arruma(p,x0,y0):
    im=cv2.imread(p,cv2.IMREAD_UNCHANGED); g=im[...,:3].astype(float); r=np.zeros(g.shape[:2],np.uint8); T=lambda a,b:(x0+a,y0+b)
    cv2.fillPoly(r,[np.array([T(50,86),T(62,69),T(76,73),T(91,82),T(89,97),T(68,104)],np.int32)],255)
    sat=g.max(2)-g.min(2); w=((sat<135)&(r>0)).astype(np.uint8)*255; w=cv2.dilate(w,np.ones((5,5),np.uint8)); w[r==0]=0
    w=cv2.dilate(w,np.ones((3,3),np.uint8)); mi=int(T(69,86)[0]),int(T(69,86)[1]); f=np.clip(np.roll(g,(-22,12),(0,1)),0,255).astype(np.uint8); yy,xx=np.where(w>0); c=((int(xx.min())+int(xx.max()))//2,(int(yy.min())+int(yy.max()))//2)
    viz=cv2.dilate(w,np.ones((9,9),np.uint8))>0; anel=viz&(w==0)&(sat>=135); k=(np.median(g[anel],0)/np.median(f[w>0],0)); m=cv2.GaussianBlur(cv2.dilate(w,np.ones((5,5),np.uint8)).astype(float)/255,(0,0),2.2)[...,None]; m[g.min(2)>250]=0; g=g*(1-m)+np.clip(f*k,0,255)*m
    S=8; X0,Y0,n=x0+30,y0+55,70; big=np.zeros((n*S,n*S),np.uint8)
    for a,b in ((66,85),(74,89),(82,93)): cv2.line(big,*[(int((q[0]-X0)*S),int((q[1]-Y0)*S)) for q in (T(a+4,b-6),T(a-5,b+7))],255,int(3.4*S),cv2.LINE_AA)
    m=cv2.resize(big,(n,n),interpolation=cv2.INTER_AREA)[...,None]/255.*.9; z=g[Y0:Y0+n,X0:X0+n]; g[Y0:Y0+n,X0:X0+n]=z*(1-m)+np.array([222,226,240])*m*(.8+.2*z.max(2,keepdims=True)/255)
    im[...,:3]=np.clip(g,0,255).astype(np.uint8); cv2.imwrite(p,im)
arruma('m3d/goblin_xama/malha_recorte.png',362,415); arruma('desenhos/goblin_xama_42.png',294,337)
cv2.imwrite('m3d/v.jpg',np.hstack([cv2.resize(cv2.imread(p)[y:y+146,x:x+146],(700,700),interpolation=cv2.INTER_CUBIC) for p,x,y in (('m3d/goblin_xama/malha_recorte.png',362,415),('desenhos/goblin_xama_42.png',294,337))]))
