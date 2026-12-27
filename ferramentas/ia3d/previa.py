# previa.py <pasta quadros> : 6 poses x 3 direções em desenhos/v.jpg
from PIL import Image
import glob,sys,os
os.chdir(sys.argv[1]); A=['idle','walk','punch','kick','cast','death'] ; A+=['damage'] if 0 else []; o=Image.new('RGB',(6*330,3*330),(80,80,75))
for i,a in enumerate(A):
    for j,d in enumerate((sys.argv[2].split(',') if len(sys.argv)>2 else ('S','SE','NW'))):
        im=Image.open(sorted(glob.glob(f'{a}_{d}_*.png'))[0]).convert('RGBA'); w=im.width; q=int(w*.23); im=im.crop((q,q,w-q,w-q)).resize((330,330)); o.paste(im,(i*330,j*330),im)
o.save('C:/Claude Jobs/ia3d/desenhos/v.jpg')
