# nitido.py <pasta> [arquivo...] : acabamento das folhas em alta: nitidez, contraste e cor mais perto do desenho (sem mexer no contorno)
import sys,os,glob,numpy as np
from PIL import Image,ImageFilter
def acaba(im):
    im=im.convert('RGBA'); a=np.asarray(im).astype('f4'); al=a[...,3:]/255; pm=Image.fromarray(np.clip(a[...,:3]*al,0,255).astype('u1')); b=np.asarray(pm.filter(ImageFilter.GaussianBlur(1.1))).astype('f4'); ab=np.asarray(im.getchannel('A').filter(ImageFilter.GaussianBlur(1.1))).astype('f4')[...,None]/255
    c=a[...,:3]; c=c+.75*(c-b/np.maximum(ab,.05))*(al>.6); c=np.clip(c/255,0,1); l=(c@np.array([.3,.59,.11],'f4'))[...,None]; c=l+(c-l)*1.10; c=np.clip(c,0,1); c=c*(1-.22)+.22*(c*c*(3-2*c)); c=c**1.06
    return Image.fromarray(np.concatenate([np.clip(c*255,0,255),a[...,3:]],-1).astype('u1'))
if __name__=='__main__':
    for f in glob.glob(sys.argv[1]+'/*.webp'): acaba(Image.open(f)).save(f,lossless=True)
