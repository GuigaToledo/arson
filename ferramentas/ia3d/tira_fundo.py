# tira_fundo.py nome "x0,x1,y0,y1;..." (caixas na frente) "..." (caixas nas costas), em fração da imagem : pedaços do fundo claro presos dentro do recorte (vão entre asa e braço) somem do desenho da frente e das costas, preenchidos com a cor em volta. Mostra em m3d/v1.jpg
import sys,os,shutil,cv2,numpy as np
from PIL import Image
n=sys.argv[1]; C=[[[float(v) for v in q.split(',')] for q in a.split(';') if q] for a in sys.argv[2:4]]; d=f'm3d/{n}/'; t=[]
for p,cx in zip((d+'malha_recorte.png',d+'r_atras.png'),C):
    q=d+'antes/tf_'+os.path.basename(p); os.path.exists(q) or shutil.copy(p,q); im=Image.open(q); a=np.array(im.convert('RGBA')); H,W=a.shape[:2]; al=a[...,3]>127
    x=a[...,:3].astype(int); m=(x.min(2)>95)&(np.ptp(x,2)<48)&al; k=np.zeros_like(m)
    for x0,x1,y0,y1 in cx: k[int(y0*H):int(y1*H),int(x0*W):int(x1*W)]=1
    z=cv2.dilate((m&k).astype(np.uint8),np.ones((9,9),np.uint8)); r=a.copy(); r[...,:3]=cv2.inpaint(a[...,:3],z,9,cv2.INPAINT_TELEA); print(os.path.basename(p),int(z.sum())); r=r if im.mode=='RGBA' else r[...,:3]; Image.fromarray(r).save(p); t+=[a,r]
o=Image.new('RGB',(2400,600),(120,130,120))
for i,a in enumerate(t): g=Image.fromarray(a).convert('RGBA').resize((600,600)); o.paste(g,(600*i,0),g)
o.save('m3d/v1.jpg')
