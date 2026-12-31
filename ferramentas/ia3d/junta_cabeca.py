# junta_cabeca.py nome corpo.glb queixo largura [largura_da_cabeca] [ajuste_z] : troca a cabeça do corpo pela cabeça gerada em alta (m3d/<nome>_cabeca/cor.glb), no lugar e tamanho do desenho -> cor.glb
import sys,os,json,numpy as np,trimesh
n,cb,q,l=sys.argv[1],sys.argv[2],float(sys.argv[3]),float(sys.argv[4]); L=float(sys.argv[5]) if len(sys.argv)>5 else 9; az=float(sys.argv[6]) if len(sys.argv)>6 else 0; d=f'm3d/{n}/'
ab=lambda f:(lambda m:(np.array(m.vertices),np.array(m.faces),np.array(m.visual.vertex_colors)[:,:3]))(trimesh.load(f,force='mesh',process=False))
def costas_do_corpo(P,FP,cP,v,c,al): # atrás, a pintura da frente atravessa (rosto na nuca): usa as cores das costas do corpo já acertado, sem detalhe (a repintura põe)
    from scipy.spatial import cKDTree
    n1=trimesh.Trimesh(P,FP,process=False).vertex_normals[:,2]; n0=trimesh.Trimesh(v,F,process=False).vertex_normals[:,2]; a=n0<.1; t=cKDTree(v[a]); dd,k=t.query(P,k=40); w=1/(dd/al+.004)**2; b=(c[a][k]*w[...,None]).sum(1)/w.sum(1)[:,None]
    p=np.clip((.12-n1)/.3,0,1); print('costas refeitas',int((p>.5).sum())); return (cP*(1-p[:,None])+b*p[:,None]).astype(np.uint8)
v,F,c=ab(d+cb); H,FH,cH=ab(f'm3d/{n}_cabeca/cor.glb'); J=json.load(open(d+'cabeca.json')); bx0,by0,bx1,by1=json.load(open(d+'frente.json'))['caixa']; lo,hi=v.min(0),v.max(0); al=hi[1]-lo[1]; u=al/(by1-by0); x0,y0,x1,y1=J['caixa']; hl,hh=H.min(0),H.max(0)
sx,sy=(x1-x0)*u/(hh[0]-hl[0]),(y1-y0)*u/(hh[1]-hl[1]); s=(sx+sy)/2; print('escala x %.4f y %.4f'%(sx,sy)); xc=lo[0]+((x0+x1)/2-bx0)*u*(hi[0]-lo[0])/((bx1-bx0)*u); yt=lo[1]+(by1-y0)*u
N=np.stack([(H[:,0]-(hl[0]+hh[0])/2)*sx+xc,yt-(hh[1]-H[:,1])*sy,H[:,2]*s],1); cx=(lo[0]+hi[0])/2; X=J['cx']; cx=lo[0]+(X-bx0)*u*(hi[0]-lo[0])/((bx1-bx0)*u)
h=(v[:,1]-lo[1])/al; dx=np.abs(v[:,0]-cx)/al; hn=(N[:,1]-lo[1])/al; dn=np.abs(N[:,0]-cx)/al
def frente(P,a,dd): # profundidade da frente do rosto, por faixas de altura
    r=[]
    for k in np.linspace(q+.05,q+.13,9): m=(np.abs(a-k)<.006)&(dd<.03); r.append(np.percentile(P[m,2],96) if m.sum()>5 else np.nan)
    return np.array(r)
if os.environ.get('CHATA'): # peça do alto da testa que o gerador esticou para a frente: encosta no elmo (altura mínima, meia largura)
    hm,lg=[float(x) for x in os.environ['CHATA'].split(',')]; f=(dn>lg)&(dn<lg+.02)&(hn>hm-.01); al_=np.linspace(hm-.01,hn.max(),24); zr=np.array([np.percentile(N[f&(np.abs(hn-k)<.008),2],97) if (f&(np.abs(hn-k)<.008)).sum()>5 else np.nan for k in al_]); ok=~np.isnan(zr); lim=np.interp(hn,al_[ok],zr[ok])+al*(.004+.010*np.clip(1-dn/lg,0,1)); m=(hn>hm)&(dn<lg+.012)&(N[:,2]>lim); N[m,2]=lim[m]; print('achatou',int(m.sum()))
dz=np.nanmedian(frente(v,h,dx)-frente(N,hn,dn)); nk=lambda P,a,dd:(lambda m:(np.percentile(P[m,2],3),np.percentile(P[m,2],97)) if m.any() else (0,0))((np.abs(a-(q+.012))<.01)&(dd<.03)); print('rosto dz %.4f'%(dz/al),'pescoco corpo',[round(float(x)/al,3) for x in nk(v,h,dx)],'cabeca',[round(float(x+dz)/al,3) for x in nk(N,hn,dn)])
MI=[float(x) for x in os.environ.get('MIOLO','.03,%f'%(l-.02)).split(',')] # pescoço do corpo sai a partir daqui (altura acima do queixo, meia largura)
N[:,2]+=dz+az*al; cH=costas_do_corpo(N,FH,cH,v,c,al); fora=((h>q+float(os.environ.get('ORELHA','.07')))&(dx<L))|((h>q+MI[0])&(dx<MI[1])); fora&=h<float(os.environ.get('TETO','9'))-.006; zc=None
if os.environ.get('MANTO'): # manto/pele atrás do pescoço que veio colado na cabeça: abaixo de hmax e atrás de zfrac da profundidade fica o do corpo
    hm,zf,*sobra=[float(x) for x in os.environ['MANTO'].split(',')]; # terceiro valor = a nuca nova também fica (o une.py funde)
    zc=N[:,2].max()-zf*np.ptp(N[:,2]); fora&=~((h<hm)&(v[:,2]<zc)); fora&=~((h<hm-.022)&(dx>.062)); tira=(hn<hm)&(N[:,2]<zc)&(not sobra); FH=FH[~tira[FH].any(1)]; print('manto tirado',int(tira.sum()))
if os.environ.get('NUCA'): # nuca/cabelo de trás ficam os do corpo: abaixo de hmax e atrás de zfrac
    hm,zf=[float(x) for x in os.environ['NUCA'].split(',')]; zc=N[:,2].max()-zf*np.ptp(N[:,2]); fora&=~((h<hm)&(v[:,2]<zc+.012*al)); tira=(hn<hm+.004)&(N[:,2]<zc-.10*np.ptp(N[:,2])); FH=FH[~tira[FH].any(1)]; print('nuca do corpo; tirou da cabeça',int(tira.sum()))
if os.environ.get('JUBA'): # cabeça com juba que continua no corpo: do corpo saem só o miolo do rosto, chifres e orelhas; a cabeça nova entra sem o bloco de trás. "meia largura do rosto,zfrac,altura até onde a nuca é a do corpo,altura das orelhas,dx das orelhas[,1 = não assenta a nuca[,dx máximo das orelhas]]"
    w,zf,hn_,ho,xo,*solta=[float(x) for x in os.environ['JUBA'].split(',')]; zc=N[:,2].max()-zf*np.ptp(N[:,2]); rosto=(h>q+float(os.environ.get('FUNDO','.02')))&(dx<w)&(v[:,2]>zc); fora=rosto|((h>ho)&(dx>xo+np.clip(ho+.06-h,0,1))&(dx<(solta[1] if len(solta)>1 else 9))); tira=(hn<hn_)&(N[:,2]<zc-.03*al)&(dn<xo+.05); tira|=(hn<ho)&(dn>w+float(os.environ.get('LADO','.02'))); 
    if os.environ.get('CHIFRE'): # chifres antigos do corpo saem por caixas "dx0,dx1,z mínimo,h mínimo;..." (frações da altura, medidas no perfil); da cabeça nova sai o que é ombro: dx>.09, abaixo de h .9 e atrás de z OMBRO (.03)
        zf_=v[:,2]/al; cs=[[float(x) for x in q_.split(',')] for q_ in os.environ['CHIFRE'].split(';')]; pb=np.zeros(len(v),bool)
        for d0,d1,z0,h0 in cs: pb|=(dx>=d0)&(dx<d1)&(zf_>z0)&(h>h0)
        fora=rosto|pb; tira|=(dn>.09)&(hn<.9)&(N[:,2]/al<float(os.environ.get('OMBRO','.03'))); print('chifre antigo',int(pb.sum()))
    FH=FH[~tira[FH].any(1)]
    from scipy.ndimage import grey_closing,gaussian_filter; g=.006*al; ix=((v[:,0]-lo[0])/g).astype(int); iz=((v[:,2]-lo[2])/g).astype(int); T=np.full((ix.max()+2,iz.max()+2),lo[1]); u_=dx<xo+.03; np.maximum.at(T,(ix[u_],iz[u_]),v[u_,1]); T=gaussian_filter(grey_closing(T,size=(5,5)),1.0)   # altura da nuca do corpo; a cabeça nova assenta nela aos poucos
    lat=np.clip((dn-w)/.012,0,1); t=np.clip((zc+al*(.02-.055*lat)-N[:,2])/(al*(.09-.05*lat)),0,1); t=t*t*(3-2*t); tp=T[np.clip(((N[:,0]-lo[0])/g).astype(int),0,T.shape[0]-1),np.clip(((N[:,2]-lo[2])/g).astype(int),0,T.shape[1]-1)]; m=(t>0)&(dn<xo+.03)&(hn>ho)&(not solta); N[m,1]=np.minimum(N[m,1],tp[m]+al*(.05*(1-t[m])**2-.006*t[m])); print('assentou',int(m.sum()))
    print('juba do corpo; tirou da cabeça',int(tira.sum()))
if os.environ.get('PRESA'): # presas/dentes antigos do corpo que sobram ao lado da boca: "dx0,dx1,h mínimo,z mínimo;..." (frações da altura)
    for q_ in os.environ['PRESA'].split(';'): d0,d1,h0,z0=[float(x) for x in q_.split(',')]; k_=(dx>=d0)&(dx<d1)&(h>h0)&(v[:,2]/al>z0); fora|=k_; print('presa antiga',int(k_.sum()))
if os.environ.get('ACHATA'): # enfeite do corpo esticado para a frente: "x0,x1,h0,h1,z" (x com sinal) volta para perto do peito
    for q_ in os.environ['ACHATA'].split(';'): a0,a1,h0,h1,z0=[float(x) for x in q_.split(',')]; xs=(v[:,0]-cx)/al; k_=(xs>a0)&(xs<a1)&(h>h0)&(h<h1)&(v[:,2]>z0*al); v[k_,2]=z0*al+(v[k_,2]-z0*al)*.2; print('achatado',int(k_.sum()))
if os.environ.get('BASE'): # borda do corte embaixo da cabeça nova: "altura acima do queixo,encolhe": entra para dentro do pescoço do corpo (o queixo fica)
    hb,eb=[float(x) for x in os.environ['BASE'].split(',')]; k_=np.abs(hn-(q+hb+.012))<.006; zm=np.median(N[k_&(dn<.05),2]); fz=np.percentile(N[k_,2],97); t=np.clip((q+hb-hn)/.006,0,1)*np.clip((fz-.022*al-N[:,2])/(.012*al),0,1); N[:,0]=cx+(N[:,0]-cx)*(1-eb*t); N[:,2]=zm+(N[:,2]-zm)*(1-eb*t); print('base encolhida',int((t>0).sum()))
if os.environ.get('OLHO'): # olho único que o gerador deixou saltado: "h do centro,raio,fator,dx do centro" (frações da altura): encolhe só o que passa da pele em volta
    h0,r0,f0,x0_=[float(x) for x in os.environ['OLHO'].split(',')]; xs=(N[:,0]-cx)/al; r=np.hypot(xs-x0_,hn-h0); nz=trimesh.Trimesh(N,FH,process=False).vertex_normals[:,2]; fr=N[:,2]>N[r<r0*1.1,2].max()-.065*al; an=fr&(nz>.35)&(r>r0)&(r<r0*1.3); A_=np.stack([np.ones(an.sum()),xs[an],hn[an]],1); K=np.linalg.lstsq(A_,N[an,2],rcond=None)[0]; pl=K[0]+K[1]*xs+K[2]*hn; m=fr&(r<r0*1.1)&(N[:,2]>pl); print('olho saltava %.4f'%((N[m,2]-pl[m]).max()/al)); N[m,2]=pl[m]+(N[m,2]-pl[m])*f0
F2=F[~fora[F].any(1)]
if os.environ.get('PENACHO'): # penacho/rabo atrás do elmo longe demais: "fração da profundidade onde o elmo acaba,fator": o que passa dali encolhe para perto
    pf,pe=[float(x) for x in os.environ['PENACHO'].split(',')]; zb=N[:,2].max()-pf*np.ptp(N[:,2]); m=N[:,2]<zb; N[m,2]=zb-(zb-N[m,2])*pe; print('penacho',int(m.sum()))
if os.environ.get('SOLTO'): # caquinhos do corpo que sobram soltos acima do queixo: menos faces que isto saem
    m_=trimesh.Trimesh(v,F2,process=False); t_=trimesh.Trimesh(v,F2,process=True); import scipy.sparse as sp; _,iv=np.unique(np.round(v/al*1e5).astype(np.int64),axis=0,return_inverse=True); iv=iv.ravel(); G=iv[F2]; k_=iv.max()+1; _,cc=sp.csgraph.connected_components(sp.coo_matrix((np.ones(len(G)*2),(np.r_[G[:,0],G[:,1]],np.r_[G[:,1],G[:,2]])),(k_,k_)),directed=False); nf=np.bincount(cc[G[:,0]]); r_=(nf[cc[G[:,0]]]<float(os.environ['SOLTO']))&(h[F2].mean(1)>q); F2=F2[~r_]; print('soltos',int(r_.sum()))
if os.environ.get('GOLA'): # pescoço oco entre elmo e lenço: cilindro escuro "h0,h1,raio x,raio z,fração da profundidade do centro,cor"
    g0,g1,gx,gz,gc,gk=[float(x) for x in os.environ['GOLA'].split(',')]; zc_=N[:,2].max()-gc*np.ptp(N[:,2]); a_=np.linspace(0,2*np.pi,48,endpoint=False); hs=np.linspace(g0,g1,12); P_=np.array([[cx+gx*al*np.cos(t),lo[1]+k*al,zc_+gz*al*np.sin(t)] for k in hs for t in a_]+[[cx,lo[1]+g1*al,zc_]]); Q_=[]
    for i in range(11):
        for j in range(48): A_,B_=i*48+j,i*48+(j+1)%48; Q_+=[[A_,A_+48,B_],[B_,A_+48,B_+48]]
    Q_+=[[11*48+j,len(P_)-1,11*48+(j+1)%48] for j in range(48)]; FH=np.concatenate([FH,np.array(Q_)+len(N)]); N=np.concatenate([N,P_]); cH=np.concatenate([cH,np.tile(np.array([[gk,gk,gk*1.12]]).astype(np.uint8),(len(P_),1))]); print('gola',len(P_))
o=trimesh.Trimesh(np.concatenate([v,N]),np.concatenate([F2,FH+len(v)]),process=False); o.visual=trimesh.visual.ColorVisuals(o,vertex_colors=np.concatenate([c,cH])); o.remove_unreferenced_vertices(); o.export(d+'cor.glb'); print('vertices',len(o.vertices),'faces',len(o.faces))
