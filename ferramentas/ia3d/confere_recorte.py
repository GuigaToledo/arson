# compara o recorte antigo e o novo de todos os desenhos da lista: verde = o que o antigo cortava, vermelho = o que o novo tirou
import re,sys,time,os,numpy as np,cv2
from PIL import Image
from concurrent.futures import ProcessPoolExecutor
def pega(f):
    s=open(f,encoding='utf8').read(); i=s.index('def recorta'); j=s.index('img,rgba=recorta'); d={'np':np,'cv2':cv2,'Image':Image}; exec(s[i:j],d)
    q=d['recorta']; return q
def um(l):
    n,s=l; p=f'desenhos/{n}_{s}.png'; im=Image.open(p).convert('RGB'); cv2.setNumThreads(1); src=open('gera.py',encoding='utf8').read(); i=src.index('def recorta'); j=src.index('img,rgba=recorta'); c=src[i:j]; k=c.rindex('    y,x=np.where(a)'); c=c[:k]+'    return velho,a\n'; c=c.replace('        # partes claras','        velho=a.copy()\n        # partes claras',1); d={'np':np,'cv2':cv2,'Image':Image,'os':os}; exec(c,d); R=d['recorta'](p)
    a,b=R; v=np.array(im).astype(float); fundo=np.array([150,0,150.]); v[~b]=v[~b]*.25+fundo*.75; nv=b&~a; v[nv]=v[nv]*.45+np.array([0,255,0])*.55; t=a&~b; v[t]=[255,0,0]
    return n,int(nv.sum()),int(t.sum()),Image.fromarray(v.astype(np.uint8)).resize((250,250))
if __name__=='__main__':
    L=[x.split()[:2] for x in open('m3d/lista.txt') if x.strip()]; L=[x for x in L if os.path.exists(f'desenhos/{x[0]}_{x[1]}.png') and (len(sys.argv)<2 or x[0] in sys.argv[1].split(','))]; t=time.time()
    with ProcessPoolExecutor(10) as ex: r=list(ex.map(um,L))
    from PIL import ImageDraw
    o=Image.new('RGB',(2500,270*((len(r)+9)//10))); D=ImageDraw.Draw(o)
    for i,(n,x,y,im) in enumerate(r): o.paste(im,(i%10*250,i//10*270)); D.text((i%10*250+4,i//10*270+252),f'{n} +{x//100} -{y//100}',fill='white')
    o.save('desenhos/v.jpg'); print(len(r),'%ds'%(time.time()-t))
