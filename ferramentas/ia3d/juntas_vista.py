# juntas_vista.py nome : lado, frente e cima com grade de 0,1 já no eixo do corpo (para marcar juntas de bicho) -> m3d/v.jpg
import numpy as np,trimesh,sys
from PIL import Image,ImageDraw
m=trimesh.load(f'm3d/{sys.argv[1]}/cor.glb',force='mesh'); v=np.array(m.vertices); lo,hi=v.min(0),v.max(0); T=hi-lo; print('caixa',T.round(2),'meio x %.3f'%(-lo[0]/T[0]))
c=np.array(m.visual.vertex_colors)[:,:3]; p=np.vstack([v[m.faces].mean(1),v]); cc=np.vstack([c[m.faces].mean(1),c]); W=900
def vis(a,b,prof,inv):
    x=(p[:,a]-lo[a])/T[a]; x=1-x if inv else x; y=(p[:,b]-lo[b])/T[b]; h=int(W*T[b]/T[a]); I=np.full((h+1,W+1,3),70,np.uint8); o=np.argsort(prof); I[(h-y[o]*h).astype(int),(x[o]*W).astype(int)]=cc[o]; im=Image.fromarray(I); d=ImageDraw.Draw(im)
    for i in range(1,10): f=(255,255,255) if i==5 else (120,170,120); d.line([(i*W/10,0),(i*W/10,h)],fill=f); d.line([(0,h-i*h/10),(W,h-i*h/10)],fill=f)
    return im
A=vis(2,1,p[:,0],True); B=vis(0,1,p[:,2],False); C=vis(0,2,p[:,1],False); o=Image.new('RGB',(W*2+20,max(A.height+B.height+20,C.height)),(40,40,40)); o.paste(A,(0,0)); o.paste(B,(0,A.height+15)); o.paste(C,(W+20,0)); o.save('m3d/v.jpg',quality=88)
