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
N[:,2]+=dz+az*al; cH=costas_do_corpo(N,FH,cH,v,c,al); fora=((h>q+float(os.environ.get('ORELHA','.07')))&(dx<L))|((h>q+.03)&(dx<l-.02)); fora&=h<float(os.environ.get('TETO','9'))-.006; zc=None
if os.environ.get('MANTO'): # manto/pele atrás do pescoço que veio colado na cabeça: abaixo de hmax e atrás de zfrac da profundidade fica o do corpo
    hm,zf,*sobra=[float(x) for x in os.environ['MANTO'].split(',')]; # terceiro valor = a nuca nova também fica (o une.py funde)
    zc=N[:,2].max()-zf*np.ptp(N[:,2]); fora&=~((h<hm)&(v[:,2]<zc)); fora&=~((h<hm-.022)&(dx>.062)); tira=(hn<hm)&(N[:,2]<zc)&(not sobra); FH=FH[~tira[FH].any(1)]; print('manto tirado',int(tira.sum()))
if os.environ.get('NUCA'): # nuca/cabelo de trás ficam os do corpo: abaixo de hmax e atrás de zfrac
    hm,zf=[float(x) for x in os.environ['NUCA'].split(',')]; zc=N[:,2].max()-zf*np.ptp(N[:,2]); fora&=~((h<hm)&(v[:,2]<zc+.012*al)); tira=(hn<hm+.004)&(N[:,2]<zc-.10*np.ptp(N[:,2])); FH=FH[~tira[FH].any(1)]; print('nuca do corpo; tirou da cabeça',int(tira.sum()))
F2=F[~fora[F].any(1)]
o=trimesh.Trimesh(np.concatenate([v,N]),np.concatenate([F2,FH+len(v)]),process=False); o.visual=trimesh.visual.ColorVisuals(o,vertex_colors=np.concatenate([c,cH])); o.remove_unreferenced_vertices(); o.export(d+'cor.glb'); print('vertices',len(o.vertices),'faces',len(o.faces))
