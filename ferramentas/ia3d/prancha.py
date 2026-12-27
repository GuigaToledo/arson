# prancha.py n: junta os n desenhos mais novos em desenhos/v.jpg
from PIL import Image
import glob,os,sys
f=[x for x in sorted(glob.glob('desenhos/*_[5-9].png'),key=os.path.getmtime) if not os.path.basename(x).startswith(('lobo_5','yeti','machado'))][-int(sys.argv[1]):]
o=Image.new('RGB',(600*max(1,min(3,len(f))),600*((len(f)+2)//3 or 1)))
for i,x in enumerate(f): o.paste(Image.open(x).convert('RGB').resize((600,600)),(i%3*600,i//3*600)); print(x)
o.save('desenhos/v.jpg')
