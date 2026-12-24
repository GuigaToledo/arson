"""Ícones das oito magias do Necromancer (níveis 8 a 36), feitos das mesmas peças 3D: gera godot/assets/vf/magia/necro_icones.webp.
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
F=Image.new('RGBA',(N*8,N))
for i,x in enumerate(R_): F.paste(x.resize((N,N),Image.LANCZOS),(i*N,0))
F.save('godot/assets/vf/magia/necro_icones.webp',quality=94)
v=Image.new('RGBA',F.size,(26,20,36,255)); v.alpha_composite(F); v.resize((N*16,N*2),Image.LANCZOS).convert('RGB').save(sys.argv[1])
