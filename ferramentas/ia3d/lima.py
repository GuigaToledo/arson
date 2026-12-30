# lima.py nome [frente=h0,h1,x0,x1,hr] [bola=h,x,z,r[,voltas]] ... : retoques só na forma do hd.glb (a pintura não muda). frente: nada passa à frente do que a peça tem na altura hr; bola: alisa um caroço. h, x, z e r em fração da altura. Sem opções: lista os picos perto do pescoço
import sys,struct,json,numpy as np
from scipy.sparse import coo_matrix,diags
from scipy.spatial import cKDTree
n=sys.argv[1]; f=f'm3d/{n}/hd.glb'; b=bytearray(open(f,'rb').read()); jl=struct.unpack_from('<I',b,12)[0]; J=json.loads(b[20:20+jl]); o0=20+jl+8
p=J['meshes'][0]['primitives'][0]; A=J['accessors']; BV=J['bufferViews']
def arr(i):
    a=A[i]; v=BV[a['bufferView']]; t={5126:'<f4',5125:'<u4',5123:'<u2'}[a['componentType']]; k={'SCALAR':1,'VEC2':2,'VEC3':3}[a['type']]; assert v.get('byteStride',0) in (0,k*int(t[-1]))
    return np.frombuffer(b,t,a['count']*k,o0+v.get('byteOffset',0)+a.get('byteOffset',0)).reshape(-1,k)
V=arr(p['attributes']['POSITION']); F=arr(p['indices']).reshape(-1,3).astype(np.int64); H=np.ptp(V[:,1]); y0=V[:,1].min(); W=np.c_[(V[:,1]-y0)/H,V[:,0]/H,V[:,2]/H]
k=np.round(V/H*2e4).astype(np.int64); _,pri,inv=np.unique(k,axis=0,return_index=True,return_inverse=True); inv=inv.ravel(); U=W[pri].copy(); E=np.concatenate([inv[F[:,[0,1]]],inv[F[:,[1,2]]],inv[F[:,[2,0]]]]); E=E[E[:,0]!=E[:,1]]; m=len(U)
M=coo_matrix((np.ones(2*len(E)),(np.r_[E[:,0],E[:,1]],np.r_[E[:,1],E[:,0]])),(m,m)).tocsr(); M.data[:]=1; M=diags(1/np.maximum(1,np.asarray(M.sum(1)).ravel()))@M
if len(sys.argv)<3:
    s=np.where((U[:,0]>.8)&(np.abs(U[:,1])>.07))[0]; T=cKDTree(U[s][:,1:]); 
    for i,q in zip(s,T.query_ball_point(U[s][:,1:],.018)):
        if U[i,0]>=U[s[q],0].max()-1e-9: print('pico h %.3f x %.3f z %.3f'%tuple(U[i]))
for a in sys.argv[2:]:
    t,v=a.split('='); v=[float(x) for x in v.split(',')]
    if t=='frente':
        h0,h1,x0,x1,hr=v; r=(U[:,1]>x0)&(U[:,1]<x1)&(np.abs(U[:,0]-hr)<.008); lim=np.percentile(U[r,2],99) if hr>0 else -hr; q=(U[:,0]>h0)&(U[:,0]<h1)&(U[:,1]>x0)&(U[:,1]<x1)&(U[:,2]>lim); print('frente: limite %.3f, %d pontos, até %.3f'%(lim,q.sum(),(U[q,2]-lim).max() if q.any() else 0)); U[q,2]=lim-(U[q,2]-lim)*.05
    else:
        h,x,z,r=v[:4]; d=np.linalg.norm(U-[h,x,z],axis=1); w=np.clip((r-d)/(r*.35),0,1)[:,None]; q=U.copy(); print('bola',int((d<r).sum()),'pontos')
        for _ in range(int(v[4]) if len(v)>4 else 300): q+=(M@q-q)*w*.9
        print('  mudou até %.3f'%np.abs(q-U).max()); U=q
if len(sys.argv)>2:
    N=U[inv]; P=np.c_[N[:,1]*H,N[:,0]*H+y0,N[:,2]*H].astype('<f4'); a=A[p['attributes']['POSITION']]; o=o0+BV[a['bufferView']].get('byteOffset',0)+a.get('byteOffset',0); mud=np.abs(P-V).max(1)>1e-7; b[o:o+P.nbytes]=P.tobytes(); a['min']=P.min(0).tolist(); a['max']=P.max(0).tolist()
    if 'NORMAL' in p['attributes']:   # normais novas só onde a forma mudou
        G=np.zeros((m,3)); Q=P.astype(float); fn=np.cross(Q[F[:,1]]-Q[F[:,0]],Q[F[:,2]]-Q[F[:,0]])
        for c in range(3): np.add.at(G,inv[F[:,c]],fn)
        G/=np.maximum(np.linalg.norm(G,axis=1),1e-12)[:,None]; an=A[p['attributes']['NORMAL']]; NN=arr(p['attributes']['NORMAL']).copy(); NN[mud]=G[inv][mud]; o=o0+BV[an['bufferView']].get('byteOffset',0)+an.get('byteOffset',0); b[o:o+NN.nbytes]=NN.astype('<f4').tobytes()
    j=json.dumps(J,separators=(',',':')).encode(); j+=b' '*(-len(j)%4); c=bytes(b[20+jl:]); open(f,'wb').write(struct.pack('<4sIII4s',b'glTF',2,20+len(j)+len(c),len(j),b'JSON')+j+c); print('gravado',f,int(mud.sum()),'pontos')
