"""Ícones das dezesseis magias do Necromancer (níveis 8 a 68), feitos das mesmas peças 3D: gera godot/assets/vf/magia/necro_icones.webp.
Uso (na raiz do projeto): python ferramentas/sprites3d/necro_icones.py <conferencia.png>"""
import numpy as np, sys
from PIL import Image, ImageFilter
D='prompts/rascunho-necro-magias/pecas/'
o=lambda n:Image.open(D+n+'.webp').convert('RGBA')
S=4; N=96
def novo(): return Image.new('RGBA',(N*S,N*S))
def cola(b,im,cx,cy,k,g=0,br=1.3,tinta=(1,1,1)):
    a=np.asarray(im).astype(float); a[...,:3]=np.clip(a[...,:3]*br*np.array(tinta),0,255); im=Image.fromarray(a.astype('uint8'))
    im=im.resize((max(1,int(im.width*k*S)),max(1,int(im.height*k*S))),Image.LANCZOS)
    if g: im=im.rotate(g,Image.BICUBIC,expand=True)
    t=novo(); t.paste(im,(int(cx*S-im.width/2),int(cy*S-im.height/2))); return Image.alpha_composite(b,t)
def reg(im,c,l,w,h): 
    i=im.crop((c*w,l*h,c*w+w,l*h+h)); return i.crop(i.getbbox())
rng=np.random.RandomState(3)
G=rng.rand(64,64)
def ns(x,y):
    xi=np.floor(x).astype(int);yi=np.floor(y).astype(int);f=x-xi;g=y-yi;f=f*f*(3-2*f);g=g*g*(3-2*g);h=lambda a,b:G[a%64,b%64]
    return (h(xi,yi)*(1-f)+h(xi+1,yi)*f)*(1-g)+(h(xi,yi+1)*(1-f)+h(xi+1,yi+1)*f)*g
def fbm(x,y):
    v=0;a=.5
    for i in range(4): v=v+a*ns(x,y); x,y=1.6*x-1.2*y,1.2*x+1.6*y; a*=.5
    return v
sm=lambda a,b,x:(lambda t:t*t*(3-2*t))(np.clip((x-a)/(b-a),0,1))
Y,X=np.mgrid[0:N*S,0:N*S]; qx=(X/(N*S)*2-1); qy=-(Y/(N*S)*2-1)
def im(rgb,a):
    return Image.fromarray((np.clip(np.dstack([rgb[0],rgb[1],rgb[2],a]),0,1)*255).astype('uint8'))
def halo(c,f=1.2,cx=0,cy=0):
    d=(qx-cx)**2+(qy-cy)**2; a=np.exp(-d*4)*f*sm(1,.55,np.sqrt(d)); return im([np.full_like(a,k) for k in c],a*.8)
def sangue(corpo):   # corpo(x,y)->distancia
    x=qx+(fbm(qx*2.6+3,qy*2.6)-.5)*.10; y=qy+(fbm(qx*2.6+9,qy*2.6+7)-.5)*.10
    d=corpo(x,y); gy,gx=np.gradient(d); l=np.hypot(gx,gy)+1e-6; gx/=l; gy/=-l; al=np.sqrt(np.clip(-d/.16,0,1))
    n=np.stack([gx*(1-al),gy*(1-al),.35+al]); n/=np.linalg.norm(n,axis=0)
    dot=lambda v:np.clip(sum(n[i]*v[i] for i in range(3))/np.linalg.norm(v),0,1)
    df=dot((-.5,.7,.6)); sp=dot((-.35,.55,.9))**26; m=sm(.012,-.012,d)
    return im([.10+.62*df+sp*.8,.0+.02*df+sp*.62,.006+.025*df+sp*.58],m)
def smin(a,b,k): h=np.clip(.5+.5*(b-a)/k,0,1); return b*(1-h)+a*h-k*h*(1-h)
def cap(x,y,ax,ay,bx,by,r0,r1):
    vx,vy=bx-ax,by-ay; h=np.clip(((x-ax)*vx+(y-ay)*vy)/(vx*vx+vy*vy),0,1); return np.hypot(x-ax-vx*h,y-ay-vy*h)-(r0+(r1-r0)*h)
gota=lambda cx,cy,r:(lambda x,y:smin(np.hypot(x-cx,y-cy)-r,cap(x,y,cx,cy+r*.5,cx,cy+r*2.1,r*.62,.012),.10))
def lascas(tr,cor):  # rasgos curvos
    A=np.zeros_like(qx);M=np.zeros_like(qx);H=np.zeros_like(qx)
    for k in range(-tr,tr+1):
        x=qx*.92+qy*.38; y=qy*.92-qx*.38; y=y-k*.40+x*x*.34-.08; w=.105*np.clip(1-x*x,0,1)**.8*(.85+.3*ns(x*9+k*3+30,np.zeros_like(x)+3)); d=np.abs(y)/np.maximum(w,.004)
        M=np.maximum(M,sm(1,.55,d)); A=np.maximum(A,sm(.40,0,d)); H+=np.exp(-np.abs(y)*9)*np.clip(1-x*x,0,1)
    a=np.clip(M+H*.55,0,1); c=[cor[0][i]*(1-M)+cor[1][i]*M for i in range(3)]; c=[c[i]*(1-A)+cor[2][i]*A for i in range(3)]; return im(c,a)
C,E,L,R=o('cranio'),o('espinho'),o('lanca'),o('rosto')
R_=[]
# escudo: cranios em volta
b=halo((.5,.15,.95)); osso=(1,.97,.9)
for (x,y,k,l,c,g) in [(24,36,.27,0,15,0),(72,36,.27,0,1,0),(48,24,.24,1,3,20),(22,62,.30,2,4,30),(75,62,.30,2,6,-30),(48,58,.55,0,0,0)]:
    b=cola(b,reg(C,c,l,160,160),x,y,k*96/80 if False else k*1.35,g,1.45,osso)
R_.append(b)
b=halo((.5,.15,.95),1,0,-.5)
for (x,h,c,l) in [(24,58,7,1),(74,64,1,2),(49,88,0,0)]:
    e=reg(E,c,l,176,224); b=cola(b,e,x,92-h/2,h/e.height,0,1.4,osso)
R_.append(b)
R_.append(Image.alpha_composite(halo((.42,.10,.85),1),lascas(1,((.55,.15,1.),(.02,.005,.04),(.95,.82,1.)))))
b=Image.alpha_composite(halo((.8,.03,.03),1),lascas(0,((.95,.05,.03),(.30,.0,.01),(1.,.80,.72))))
R_.append(Image.alpha_composite(b,sangue(lambda x,y:np.minimum(gota(.22,-.62,.17)(x,y),gota(-.30,-.45,.11)(x,y)))))
f=reg(R,6,0,320,384); a=np.asarray(f).astype(float)/255; l=a[...,:3]@np.array([.4,.4,.2]); t=sm(.05,.40,l)[...,None]; k=np.array([.02,.008,.04])*(1-t)+np.array([.26,.11,.46])*t; t=sm(.34,.72,l)[...,None]*.85; k=k*(1-t)+np.array([.72,.54,1.])*t
f=Image.fromarray((np.clip(np.dstack([k,a[...,3]]),0,1)*255).astype('uint8')); f=f.resize((int(f.width*1.35),f.height),Image.LANCZOS)
R_.append(cola(halo((.42,.10,.85),1.6),f,48,49,90/f.height,0,1.2))
b=halo((.8,.03,.03),1); e=reg(L,1,2,160,160); b=cola(b,e,50,46,88/e.width,24,1.5,(1,.9,.9)); b=Image.alpha_composite(b,sangue(gota(-.50,-.62,.14))); R_.append(b)
def ex(x,y):
    d=np.hypot(x,y)-.30
    for i in range(13):
        a=i*2*np.pi/13+rng2[i]*.35; r=.62+.34*rng2[i+20]; d=smin(d,cap(x,y,np.cos(a)*.2,np.sin(a)*.2,np.cos(a)*r,np.sin(a)*r,.035,.055+.05*rng2[i+40]),.09)
    return d
rng2=rng.rand(80); b=Image.alpha_composite(halo((.9,.08,.03),1.2),sangue(ex)); b=cola(b,reg(C,14,0,160,160),48,48,.62,-8,1.45,osso); R_.append(b)
def tr(x,y):   # coração com veias
    y=y+.10; d=smin(np.hypot(x+.24,y-.20)-.29,np.hypot(x-.24,y-.20)-.29,.10); d=smin(d,cap(x,y,0,.10,0,-.42,.36,.05),.16)
    for ax,ay,mx,my,bx,by in [(-.1,.35,-.16,.62,-.46,.86),(.08,.35,.10,.66,.30,.90),(.3,.2,.62,.34,.86,.24),(-.3,.1,-.62,.10,-.84,-.16),(.12,-.2,.42,-.40,.66,-.74)]:
        d=smin(d,cap(x,y,ax,ay,mx,my,.09,.065),.07); d=smin(d,cap(x,y,mx,my,bx,by,.065,.035),.05)
    return d
R_.append(Image.alpha_composite(halo((.95,.05,.04),1.5),sangue(tr)))
# níveis 40 a 68, das folhas que o jogo usa (necro_pecas.py)
J=lambda n:Image.open('godot/assets/vf/magia/necro_'+n+'.webp').convert('RGBA')
CO,PR,CA,CC,EL,CS=[J(n) for n in ('corvo','praga','casulo','caco','elo','costela')]
violeta=(.45,.12,.95); verm=(.85,.04,.03); roxo=(1.5,1.25,1.9)
def cel(im,c,l,w,h): return reg(im,c,l,w,h)
def larg(b,im,x,y,w,g=0,br=1.4,tinta=(1,1,1)): return cola(b,im,x,y,w/im.width,g,br,tinta)
def fumaca(c,f=1.,esc=2.4,s=0,cx=0,cy=0,r=.95):
    n=fbm(qx*esc+s,qy*esc+s*2); d=np.hypot(qx-cx,qy-cy)/r; a=sm(1.0,.35,d+(n-.5)*1.1)*f*sm(1,.8,np.hypot(qx,qy)); k=sm(.35,.8,n)
    return im([c[0][i]*(1-k)+c[1][i]*k for i in range(3)],a)
# corvos: um grande e dois atrás
b=Image.alpha_composite(halo(violeta,1.5),fumaca(((.10,.03,.18),(.42,.16,.75)),.75,2.6,4))
for (x,y,w,c,l) in [(24,24,38,2,6),(74,22,36,3,2),(48,56,90,3,5)]: b=larg(b,cel(CO,c,l,128,112),x,y,w,0,2.1,(1.,.95,1.25))
R_.append(b)
# casulo
b=halo((1.,.05,.04),1.6); e=cel(CA,7,0,224,288); b=cola(b,e,48,48,90/e.height,0,1.5); e=cel(CA,7,1,224,288); b=cola(b,e,48,50,86/e.height,0,1.35); R_.append(b)
# praga: enxame em volta de um gafanhoto
b=Image.alpha_composite(halo((.55,.45,.15),1.1),fumaca(((.03,.03,.02),(.20,.19,.10)),.8,3.,8))
for (x,y,w,c,l) in [(20,22,26,0,1),(74,18,24,1,3),(82,52,22,2,5),(18,66,24,3,8),(70,82,26,0,10),(40,12,18,1,12),(34,86,20,2,14),(48,48,66,0,0)]: b=larg(b,cel(PR,c,l,64,64),x,y,w,0,1.7,(1,.98,.9))
R_.append(b)
# correntes em X, com o nó aceso
b=Image.alpha_composite(halo(violeta,1.5),fumaca(((.02,.005,.04),(.20,.07,.38)),.8,2.6,2))
fio=Image.new('RGBA',(EL.width*2,EL.height)); fio.paste(EL,(0,0)); fio.paste(EL,(EL.width,0))
for g in (40,-40): b=larg(b,fio,48,48,118,g,2.0,(1.,.92,1.2))
b=Image.alpha_composite(b,halo((.75,.5,1.),.75)); R_.append(b)
# crânio em chamas
n=fbm(qx*3.2+5,qy*2.0+3); n2=fbm(qx*7+1,qy*4+9); d=np.abs(qx)/(.92*np.clip(1-(qy+.5)/1.55,0.02,1)**.6)+(n-.5)*.9+(n2-.5)*.45
f=sm(1.05,.35,d)*sm(-.98,-.6,qy)*sm(1.0,.55,qy+(n2-.5)*.8); q=np.clip(1.15-(qy+.6)*.55-d*.45+(n2-.5)*1.3,0,1); w1=sm(.12,.55,q); w2=sm(.62,1.,q)
c=[(a0*(1-w1)+a1*w1)*(1-w2)+a2*w2 for a0,a1,a2 in zip((.06,.01,.12),(.50,.10,1.),(.95,.78,1.))]
b=Image.alpha_composite(halo(violeta,1.6),im(c,f)); b=cola(b,reg(C,0,0,160,160),48,63,.52,0,1.6,osso); R_.append(b)
# pacto: a mão cortada vira gota partida em duas, ligadas por veias
def pac(x,y):
    d=np.minimum(gota(0,-.02,.27)(x,y),9)
    for s in (-1,1):
        d=smin(d,gota(s*.62,-.52,.14)(x,y),.04); d=smin(d,cap(x,y,s*.18,-.12,s*.44,-.10,.055,.045),.07); d=smin(d,cap(x,y,s*.44,-.10,s*.62,-.36,.045,.035),.05)
    return d
b=Image.alpha_composite(halo(verm,1.6),sangue(pac)); R_.append(Image.alpha_composite(b,lascas(0,((1.,.25,.15),(.16,.0,.01),(1.,.86,.80))).resize((N*S//2,N*S//2)).crop((-N*S//4,-N*S//3,N*S*3//4,N*S*2//3))))
# cegueira: olho coberto pela escuridão
n=fbm(qx*3+7,qy*3+1); n2=fbm(qx*7+2,qy*7+5); al=.46*np.clip(1-np.abs(qx/.92)**2.2,0,1); y=qy+.02; m=sm(.03,-.03,np.abs(y)-al); r=np.hypot(qx,y)
iris=sm(.36,.33,r); pup=sm(.17,.13,np.hypot(qx*1.8,y)); vol=.5+.5*n2
br=np.clip(.62-.35*r+.25*(y+.2),0,1)
k=[(br*z*(1-iris)+iris*(i0*vol+i1*np.exp(-((r-.24)/.07)**2)))*(1-pup) for z,i0,i1 in zip((.80,.74,.95),(.35,.10,.75),(.55,.35,.6))]
b=Image.alpha_composite(halo(violeta,1.5),im(k,m)); esc=sm(.42,.62,n*.75+.36*sm(-.1,.9,qy)+.20*sm(.25,1.,r)); esc=np.maximum(esc*sm(1.,.80,np.hypot(qx,qy)),sm(.09,.0,np.abs(np.abs(y)-al)-.02)*(np.abs(qx)<.95)*.95)
b=Image.alpha_composite(b,im([.02+.24*sm(.45,.8,n2),.006+.08*sm(.45,.8,n2),.045+.42*sm(.45,.8,n2)],esc)); R_.append(b)
# costelas: a jaula com o brilho de sangue dentro
b=halo((1.,.06,.04),1.7); e=cel(CS,7,0,288,272); b=cola(b,e,48,46,82/e.height,0,1.15,osso); b=Image.alpha_composite(b,sangue(gota(0,-.12,.17))); e=cel(CS,7,1,288,272); b=cola(b,e,48,51,82/e.height,0,1.5,osso); R_.append(b)
# níveis 72 a 96, das folhas de necro_pecas2.py
MA,CR,VE,OM,OL=[J(n) for n in ('manto','coracao','vertebra','mare','olho')]
e=reg(MA,0,2,288,240); b=Image.alpha_composite(halo(violeta,1.6),fumaca(((.03,.01,.06),(.30,.12,.55)),.8,2.6,6)); R_.append(b:=larg(b,e,48,50,94,0,2.1,(1.,.95,1.15)))
def hem(x,y):
    d=np.hypot(x,y)-.34
    for i in range(9): a=i*2*np.pi/9+rng2[i]*.5; r=.70+.22*rng2[i+9]; d=smin(d,cap(x,y,np.cos(a)*.25,np.sin(a)*.25,np.cos(a)*r,np.sin(a)*r,.07,.02),.10); d=np.minimum(d,np.hypot(x-np.cos(a+.3)*r*1.08,y-np.sin(a+.3)*r*1.08)-.05)
    return d
R_.append(Image.alpha_composite(Image.alpha_composite(halo(verm,1.6),sangue(hem)),lascas(0,((1.,.30,.18),(.10,.0,.01),(1.,.86,.80)))))
e=reg(CR,0,0,192,224); R_.append(larg(halo((1.,.05,.04),1.7),e,48,48,82,0,1.5))
b=halo(violeta,1.3)
for i in list(range(0,16,2)): a=np.pi/2+i*2*np.pi/16+.2; b=cola(b,reg(VE,(i+4)%16,0,144,144),48+27*np.cos(a),50-20*np.sin(a),.27,0,1.7,osso)
R_.append(cola(b,reg(VE,12,1,144,144),48,64,.46,0,1.8,osso))
b=Image.alpha_composite(halo((1.,.05,.04),1.5),fumaca(((.10,.0,.0),(.45,.02,.02)),.7,2.8,3))
for (d,x,y,w) in [(4,48,30,92),(12,48,60,104)]: b=larg(b,reg(OM,0,d,224,176),x,y,w,0,1.9)
R_.append(b)
e=reg(OL,2,1,384,288); R_.append(larg(Image.alpha_composite(halo((1.,.20,.05),1.6),fumaca(((.02,.005,.02),(.22,.05,.12)),.9,2.6,1)),e,48,48,112,0,1.35))
r=np.hypot(qx,qy); an=np.arctan2(qy,qx)+np.log(np.maximum(r,.03))*2.4; n=fbm(np.cos(an)*1.6+r*2+3,np.sin(an)*1.6+3); br=(.5+.5*np.sin(an*3+(n-.5)*5))**2.4*sm(.10,.4,r); m=sm(1.,.72,r+(n-.5)*.3)
b=im([.012+.50*br+.4*br**3,.004+.12*br+.35*br**3,.03+.98*br],m); b=cola(b,reg(C,0,0,160,160),48,48,.42,0,1.7,osso); R_.append(b)
# níveis 100 a 120
LA,BO,FO,CG=[J(n) for n in ('lapide','boca','foice','carruagem')]
podre_=((.03,.04,.01),(.36,.42,.08)); b=Image.alpha_composite(halo((.45,.55,.12),1.2),fumaca(podre_,.95,2.4,11)); b=cola(b,reg(C,0,0,160,160),48,50,.60,0,1.45,(.80,.92,.48))
def pus(x,y): return smin(np.minimum(np.hypot(x+.28,y-.30)-.13,np.hypot(x-.33,y+.42)-.10),smin(cap(x,y,.12,-.05,.14,-.72,.07,.05),cap(x,y,-.22,-.25,-.24,-.88,.05,.06),.05),.05)
b=Image.alpha_composite(b,sangue(pus))
for (x,y,w,c,l) in [(18,22,24,0,1),(78,26,26,1,3),(80,72,22,2,5),(16,72,22,3,8)]: b=larg(b,cel(PR,c,l,64,64),x,y,w,0,1.7,(1,.98,.9))
R_.append(b)
b=Image.alpha_composite(halo(violeta,1.5),fumaca(((.05,.0,.02),(.34,.05,.12)),.85,2.6,5))
for (c,x,y,w) in [(1,22,40,44),(3,75,42,44),(0,48,54,72)]: b=larg(b,reg(LA,c,0,144,176),x,y,w,0,1.5)
R_.append(b)
R_.append(larg(halo((1.,.05,.04),1.7),reg(BO,7,0,288,176),48,50,118,0,1.35))
e=reg(FO,0,0,512,288); R_.append(larg(Image.alpha_composite(halo((1.,.06,.04),1.7),fumaca(((.08,.0,.0),(.40,.02,.02)),.7,2.8,9)),e,52,58,124,-24,1.5))
R_.append(larg(Image.alpha_composite(halo(violeta,1.6),fumaca(((.03,.01,.06),(.30,.12,.55)),.85,2.6,14)),reg(CG,0,1,360,300),42,46,128,0,1.35))
r=np.hypot(qx,qy); n=fbm(qx*2.6+3,qy*2.6+8); n2=fbm(qx*6+n*2,qy*6+4); m=sm(1.02,.70,r+(n-.5)*.5); v_=np.clip(1-np.abs(n2-.5)*11,0,1)**3
k=[.02+.05*n2+.55*v_,.006+.01*n2+.03*v_,.035+.05*n2+.06*v_]
for (x,y,t,g,cor) in [(-.05,.10,.50,.10,(1.,.10,.03)),(.52,.50,.24,-.3,(1.,.42,.06)),(-.55,.55,.22,.35,(1.,.42,.06)),(-.50,-.48,.27,-.2,(1.,.10,.03)),(.42,-.50,.33,.25,(1.,.38,.06))]:
    X,Y=qx-x,qy-y; X,Y=(X*np.cos(g)+Y*np.sin(g))/t,(-X*np.sin(g)+Y*np.cos(g))/t; bo=.52*np.clip(1-X*X,0,1); a_=sm(0,.10,bo-np.abs(Y)); q=np.hypot(X,Y); ir=sm(.50,.40,q); pu=sm(.12,.05,np.abs(X)+np.abs(Y)*.10)
    k=[z*(1-a_)+a_*((.22 if i==0 else .03)*(1-ir)+ir*cor[i]*(.6+.8*sm(.45,.1,q))*(1-pu))+cor[i]*np.exp(-q*2.4)*.20 for i,z in enumerate(k)]
R_.append(Image.alpha_composite(halo(violeta,1.3),im(k,m)))
# primordiais 277 a 332
LU,CO,OB=[J(n) for n in ('lua','coracaog','obsidiana')]
ver2=((.10,.0,.0),(.50,.02,.02))
R_.append(larg(Image.alpha_composite(halo((1.,.10,.06),1.9),fumaca(ver2,.8,2.4,21)),reg(LU,0,0,512,512),48,48,88,0,1.5))
SE=Image.open('godot/assets/vf/magia/necro_retratos.webp').convert('RGBA'); cf=SE.crop((0,0,96,96))
b=Image.alpha_composite(halo(violeta,1.7),fumaca(((.03,.01,.06),(.34,.14,.62)),.9,2.4,23))
for (x,y,w) in [(22,40,.34),(74,40,.34),(48,34,.38)]: b=cola(b,reg(C,0,0,160,160),x,y,w,0,.75,(.55,.35,1.0))
R_.append(cola(b,reg(C,0,0,160,160),48,60,.52,0,1.7,osso))
b=Image.alpha_composite(halo((1.,.08,.05),1.8),fumaca(((.03,.0,.02),(.40,.03,.06)),.9,2.6,25)); b=larg(b,reg(FO,2,0,512,288),50,40,112,20,1.3); R_.append(larg(b,cf,46,50,86,0,1.5))
e=reg(CO,3,0,416,448); R_.append(larg(Image.alpha_composite(halo((1.,.06,.03),2.0),fumaca(ver2,.7,2.8,27)),e,48,48,56,0,1.45))
r=np.hypot(qx,qy+.18); an=np.arctan2(qy+.18,qx); n=fbm(np.cos(an)*2.4+3,np.sin(an)*2.4-r*1.2+5); co=np.exp(-np.maximum(r-.46,0)*(7-5*n))*sm(.42,.47,r); an_=np.exp(-np.abs(r-.47)*26); m=sm(1.05,.75,np.hypot(qx,qy))
b=im([.02+.55*co*n+1.0*an_,.008+.16*co*n+.80*an_,.045+1.1*co*n+1.0*an_],m)
for (x,y,w,c) in [(26,64,17,11),(72,68,18,13),(49,70,11,12)]: b=larg(b,reg(OB,c,0,160,160),x,y,w,0,1.7)
R_.append(b)
# primordiais 345 a 386
JU,DR,CL,TR=[J(n) for n in ('juiz','dragao')]+[Image.open('godot/assets/summons/colosso/golpe.webp').convert('RGBA'),J('trono')]
R_.append(larg(Image.alpha_composite(halo(violeta,1.8),fumaca(((.03,.01,.06),(.34,.14,.50)),.9,2.5,31)),JU.crop((110,60,402,352)),48,50,94,0,1.5))
R_.append(larg(Image.alpha_composite(halo(violeta,1.9),fumaca(((.03,.01,.06),(.30,.12,.55)),.8,2.6,33)),DR.crop((336,280+20,672,280+230)),48,50,118,0,1.6))
R_.append(larg(Image.alpha_composite(halo((1.,.10,.06),1.6),fumaca(((.05,.0,.02),(.40,.05,.10)),.9,2.4,35)),CL.crop((560,560,840,840)),48,52,118,0,1.6))
R_.append(larg(Image.alpha_composite(halo((1.,.08,.05),2.0),fumaca(ver2,.8,2.6,37)),TR.crop((640,0,960,352)),48,50,84,0,1.5))
F=Image.new('RGBA',(N*len(R_),N))
for i,x in enumerate(R_): F.paste(x.resize((N,N),Image.LANCZOS),(i*N,0))
F.save('godot/assets/vf/magia/necro_icones.webp',quality=94)
v=Image.new('RGBA',F.size,(26,20,36,255)); v.alpha_composite(F); v.resize((N*16,N*2),Image.LANCZOS).convert('RGB').save(sys.argv[1])
