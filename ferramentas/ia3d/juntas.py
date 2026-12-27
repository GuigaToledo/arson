# juntas.py nome cabeca pescoco peito meio cintura quadril | ombroE cotoveloE maoE coxaE joelhoE peE dedoE (x,y) ; o lado D é espelhado no meio x0 : grava m3d/<nome>/juntas.json
import sys,json
n,x0=sys.argv[1],float(sys.argv[2]); c=[float(v) for v in sys.argv[3].split(',')]; e=[tuple(map(float,v.split(','))) for v in sys.argv[4].split()]; d=[tuple(map(float,v.split(','))) for v in sys.argv[5].split()] if len(sys.argv)>5 else [(2*x0-x,y) for x,y in e]
P={k:[x0,y] for k,y in zip(('Head','Neck','Spine02','Spine01','Waist','Hip'),c)}
for s,q in (('L_',e),('R_',d)):
    for k,p in zip(('Upperarm','Forearm','Hand','Thigh','Calf','Foot','ToeBase'),q): P[s+k]=list(p)
json.dump({'pontos':P},open(f'm3d/{n}/juntas.json','w'))
