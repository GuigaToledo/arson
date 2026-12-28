# chifres.py : Goblin Xamã, tira os chifres que o gerador fez para a frente e esculpe chifres curvos com anéis, para cima e para trás, como no desenho
import trimesh,numpy as np,shutil,os
from scipy.interpolate import CubicSpline
d='m3d/goblin_xama/'; f=d+'cor_chifre_antes.glb'
if not os.path.exists(f): shutil.copy(d+'cor.glb',f)
m=trimesh.load(f,force='mesh',process=False); v=np.array(m.vertices); c=np.array(m.visual.vertex_colors)[:,:3]; F=np.array(m.faces); lo,hi=v.min(0),v.max(0); H=hi[1]-lo[1]; cx=(lo[0]+hi[0])/2; h=(v[:,1]-lo[1])/H; x=np.abs(v[:,0]-cx)/H; z=(v[:,2]-lo[2])/H
q=(h>.888)&(x>np.interp(h,[.885,.90,.92,.94,.96,1],[.058,.052,.052,.058,.07,.07]))&(z>.163); q|=(h>.917)&(x<.075)  # a pena do meio saiu curvada para a frente, como um terceiro chifre: sai e entram penas de verdade
F=F[~q[F].any(1)]
P=np.array([[.036,.868,.196],[.060,.880,.192],[.086,.902,.178],[.106,.928,.156],[.111,.955,.128],[.101,.976,.104],[.088,.990,.086]]); t=np.linspace(0,1,len(P)); S=CubicSpline(t,P); N=150; K=36; T=np.linspace(0,1,N)
r=np.interp(T,[0,.15,.4,.7,.9,1],[.0300,.0292,.0245,.0150,.0068,.0007]); an=np.arange(K)*2*np.pi/K; G=np.random.default_rng(2)
V=[v];C=[c];FF=[F]; n0=len(v); fase=np.cumsum(np.interp(T,[0,1],[1.0,1.45])); fase=fase/fase[-1]*2*np.pi*30
for lado in (-1,1):
    p=S(T)*[lado,1,1]; tg=np.gradient(p,axis=0); tg/=np.linalg.norm(tg,axis=1)[:,None]; a=np.array([0,0,1.]); vs=[];cs=[]
    for i in range(N):
        a=a-tg[i]*(a@tg[i]); a/=np.linalg.norm(a); b=np.cross(tg[i],a); forca=np.clip((.86-T[i])/.25,0,1)
        an2=an*1.; s_=np.sin(fase[i]+.5*np.sin(an2+lado)+.25*np.sin(3*an2)); anel=1+forca*(.036*np.sign(s_)*np.abs(s_)**.8)+.012*np.sin(5*an2+T[i]*9)
        vs.append(p[i]+r[i]*anel[:,None]*(np.cos(an2)[:,None]*a*1.12+np.sin(an2)[:,None]*b*.92))
        base=np.array([[104,74,50]])*(1-T[i])**1.3+np.array([[232,213,178]])*(1-(1-T[i])**1.3); som=(1-.38*forca*np.clip(-s_,0,1))*(1+.10*np.sin(7*an2+T[i]*31)*.5+.05*G.standard_normal(K)); cs.append(np.clip(base*som[:,None],0,255))
    vs=np.concatenate(vs); w=np.stack([vs[:,0]*H+cx,vs[:,1]*H+lo[1],vs[:,2]*H+lo[2]],1); I=np.arange((N-1)*K); j=I//K*K+(I+1)%K; f1=np.stack([I,j,I+K],1); f2=np.stack([j,j+K,I+K],1); ff=np.concatenate([f1,f2]); ff=np.concatenate([ff,[[ (N-1)*K,(N-1)*K+k,(N-1)*K+k+1] for k in range(1,K-1)]])
    t0=trimesh.Trimesh(w,ff,process=False); ff=ff if t0.volume>0 else ff[:,::-1]
    V.append(w);C.append(np.concatenate(cs).astype(np.uint8));FF.append(ff+n0); n0+=len(w)
def poe(w,ff,cc):
    global n0
    w=np.stack([w[:,0]*H+cx,w[:,1]*H+lo[1],w[:,2]*H+lo[2]],1); V.append(w);C.append(np.clip(cc,0,255).astype(np.uint8));FF.append(ff+n0); n0+=len(w)
def pena(pe,comp,larg,lado,tras,tomba,escura,clara,ponta,sem):
    """pena chata em pé: haste clara no meio, barbas em V, faixas, ponta clara; lado = inclinação para o lado, tras = para trás (graus), tomba = curva da ponta para trás"""
    G=np.random.default_rng(sem); n,k=170,41; u=np.linspace(0,1,n)[:,None]*np.ones(k); w=np.linspace(-1,1,k)[None]*np.ones((n,1))
    L=larg*np.interp(u,[0,.10,.16,.35,.7,.9,1],[.05,.06,.45,.92,1,.72,.03]); dente=1+.10*np.sin(u*comp*2600+np.sign(w)*.8)*np.abs(w)**4
    for uu,sg in zip(G.uniform(.3,.85,5),G.choice([-1,1],5)): L=L*np.where(np.sign(w)==sg,1-.45*np.exp(-((u-uu)/.012)**2)*np.abs(w),1)
    X=w*L*dente; Y=u*comp-np.abs(w)*L*.35; Z=-(u**2)*tomba-np.abs(w)*L*.30+.0006*np.sin((u*comp-np.abs(w)*L*.7)*2400); haste=np.exp(-(w/.07)**2); 
    esp=.0009+.0022*haste*(1-.6*u)
    v_=(u-np.abs(w)*.10); faixa=.5+.5*np.sin(v_*2*np.pi*5.5+.6*np.sin(w*3)); cor=np.array(escura)*(1-faixa[...,None]*.75)+np.array(clara)*faixa[...,None]*.75
    pt=np.clip((v_-.74)/.06,0,1)[...,None]; cor=cor*(1-pt)+np.array(ponta)*pt; cor=cor*(.84+.16*np.sin((u*comp-np.abs(w)*L*.7)*2400))[...,None]*(1+.06*G.standard_normal((n,k,1))); cor=cor*(1-haste[...,None]*.8)+np.array([205,186,150])*haste[...,None]*.8
    tz,tx=np.radians(lado),np.radians(tras); R=np.array([[np.cos(tz),np.sin(tz),0],[-np.sin(tz),np.cos(tz),0],[0,0,1]])@np.array([[1,0,0],[0,np.cos(tx),np.sin(tx)],[0,-np.sin(tx),np.cos(tx)]])
    I=np.arange(n*k).reshape(n,k); a,b_,c_,d_=I[:-1,:-1].ravel(),I[:-1,1:].ravel(),I[1:,:-1].ravel(),I[1:,1:].ravel(); f=np.concatenate([np.stack([a,b_,c_],1),np.stack([b_,d_,c_],1)]); N_=n*k
    fr=np.stack([X,Y,Z+esp],-1).reshape(-1,3)@R.T+pe; at=np.stack([X,Y,Z-esp],-1).reshape(-1,3)@R.T+pe
    bo=np.concatenate([I[:,0],I[-1,1:],I[::-1,-1][1:],I[0,::-1][1:]]); bb=np.roll(bo,-1); lat=np.concatenate([np.stack([bo,bb+N_,bb],1),np.stack([bo,bo+N_,bb+N_],1)])
    poe(np.concatenate([fr,at]),np.concatenate([f,f[:,::-1]+N_,lat]),np.concatenate([cor.reshape(-1,3)]*2))
M=[92,58,44];
pena([-.001,.896,.158],.112,.0215,0,12,.016,[104,62,54],[132,84,74],[112,66,58],1)
pena([-.018,.898,.154],.074,.0150,-44,16,.012,[44,38,38],[74,64,62],[52,44,44],2)
pena([.018,.898,.154],.074,.0150,44,16,.012,[196,190,182],[226,220,210],[214,208,198],3)
for sx in (-1,1):
    for k_,(bx,by,bz,br) in enumerate(((.022,.906,.226,.0075),(.034,.901,.222,.0065))): e=trimesh.creation.icosphere(3,br); poe(np.array(e.vertices)*[1.25,.9,.9]+[sx*bx,by,bz],np.array(e.faces),np.tile([150.,20,30],(len(e.vertices),1)))
# amarração de couro que fecha o alto da cabeça e prende as penas
th=np.linspace(0,np.pi,40)[:,None]*np.ones(72); ph=np.linspace(0,2*np.pi,72,endpoint=False)[None]*np.ones((40,1)); gr=1+.05*np.sin(ph*11+3*np.cos(th*3))+.05*np.sin(th*26+ph*2)
w=np.stack([.056*np.sin(th)*np.cos(ph)*gr,.899+.018*np.cos(th)*gr,.176+.056*np.sin(th)*np.sin(ph)*gr],-1).reshape(-1,3); I=np.arange(40*72).reshape(40,72); J=np.roll(I,-1,1); a,b_,c_,d_=I[:-1].ravel(),J[:-1].ravel(),I[1:].ravel(),J[1:].ravel()
ff=np.concatenate([np.stack([a,b_,c_],1),np.stack([b_,d_,c_],1)]); ff=ff if trimesh.Trimesh(w,ff,process=False).volume>0 else ff[:,::-1]; poe(w,ff,np.array([[66,43,33.]])*(.55+.5*(gr.reshape(-1,1)-.9)/.2))
o=trimesh.Trimesh(np.concatenate(V),np.concatenate(FF),process=False); o.visual=trimesh.visual.ColorVisuals(o,vertex_colors=np.concatenate(C)); o.remove_unreferenced_vertices(); o.export(d+'cor.glb'); print('tirou',int(q.sum()),'novo',len(o.vertices))
