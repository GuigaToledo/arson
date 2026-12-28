# folha3d.py nome semente : fotos 3D + foto das juntas (1000x520 embaixo) + desenho -> m3d/v.jpg
from PIL import Image
import glob,sys,os,shutil
n,s=sys.argv[1:3]; [shutil.copy2(p,f'm3d/{n}/') for p in glob.glob(f'C:/m3d/{n}/*') if not os.path.exists(f'm3d/{n}/tex.glb') or os.path.getmtime(p)>os.path.getmtime(f'm3d/{n}/tex.glb')]; f=sorted(glob.glob(f'm3d/{n}/f*.png'))[:4]; o=Image.new('RGB',(2000,1020),(80,80,75))
for i,p in enumerate(f): im=Image.open(p).convert('RGBA').resize((500,500)); o.paste(im,(i*500,0),im)
j=Image.open(f'm3d/{n}/juntas.png').convert('RGBA'); o.paste(j,(0,500),j); d=Image.open(f'desenhos/{n}_{s}.png').convert('RGB').resize((520,520)); o.paste(d,(1200,500)); o.save('m3d/v.jpg',quality=90)
