# apara_pe.py nome altura x0 x1 : pedaço de sombra do desenho que virou plaquinha ao lado do pé: encosta em x0 tudo que está abaixo de "altura" entre x0 e x1 (frações da altura; x0 é o lado do pé)
import sys,struct,json,numpy as np
n=sys.argv[1]; T,x0,x1=map(float,sys.argv[2:5]); f=f'm3d/{n}/hd.glb'; b=bytearray(open(f,'rb').read()); jl=struct.unpack_from('<I',b,12)[0]; J=json.loads(b[20:20+jl]); a=J['accessors'][J['meshes'][0]['primitives'][0]['attributes']['POSITION']]; w=J['bufferViews'][a['bufferView']]; off=20+jl+8+w.get('byteOffset',0)+a.get('byteOffset',0); assert w.get('byteStride',12)==12
v=np.frombuffer(b,np.float32,a['count']*3,off).reshape(-1,3).copy(); lo,hi=v.min(0),v.max(0); al=hi[1]-lo[1]; c=(lo[0]+hi[0])/2; x=(v[:,0]-c)/al; q=((v[:,1]-lo[1])/al<T)&(x>min(x0,x1))&(x<max(x0,x1)); v[q,0]=c+x0*al
b[off:off+v.nbytes]=v.tobytes(); open(f,'wb').write(b); print(n,'aparou',int(q.sum()))
