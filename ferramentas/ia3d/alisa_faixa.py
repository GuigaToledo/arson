# alisa_faixa.py entrada saida h0 h1 [voltas] [meia_largura] : alisa a pele numa faixa de altura (emenda), só do lado de trás e dos lados
import sys,numpy as np,trimesh
from scipy.sparse import coo_matrix,diags
m=trimesh.load(sys.argv[1],force='mesh',process=False); v=np.array(m.vertices); F=np.array(m.faces); h0,h1=map(float,sys.argv[3:5]); n=int(sys.argv[5]) if len(sys.argv)>5 else 40; lo,hi=v.min(0),v.max(0); H=hi[1]-lo[1]; h=(v[:,1]-lo[1])/H
w=np.clip((h-h0+.012)/.012,0,1)*np.clip((h1+.012-h)/.012,0,1)*np.clip((.03-(v[:,2]-(lo[2]+hi[2])/2)/H)/.05,0,1)
if len(sys.argv)>6: w*=np.clip((float(sys.argv[6])-np.abs(v[:,0]-(lo[0]+hi[0])/2)/H)/.012,0,1)
e=np.concatenate([F[:,[0,1]],F[:,[1,2]],F[:,[2,0]]]); A=coo_matrix((np.ones(2*len(e)),(np.r_[e[:,0],e[:,1]],np.r_[e[:,1],e[:,0]])),shape=(len(v),)*2).tocsr(); L=diags(1/np.maximum(np.asarray(A.sum(1)).ravel(),1))@A
for _ in range(n): v+=(.6*w)[:,None]*(L@v-v)
m.vertices=v; m.export(sys.argv[2]); print('alisou',int((w>.5).sum()))
