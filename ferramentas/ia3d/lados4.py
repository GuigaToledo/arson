# lados4.py nome : as 4 vistas pintadas lado a lado e a cor média de cada uma -> m3d/tmp_v/tons.jpg
import sys,cv2,os,numpy as np
from PIL import Image
n=sys.argv[1]; o=Image.new('RGB',(2400,600))
for i,v in enumerate(('esq','dir','ba','bb')):
    f=f'm3d/{n}/r_{v}.png'
    if not os.path.exists(f): continue
    im=Image.open(f).convert('RGB'); a=np.array(im); m=np.abs(a.astype(int)-178).max(2)>8; print(v,cv2.cvtColor((a/255.).astype('f4'),cv2.COLOR_RGB2LAB)[m].mean(0).round(1)); im.thumbnail((600,600)); o.paste(im,(i*600,0))
o.save('m3d/tmp_v/tons.jpg')
