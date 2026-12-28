# ve.sh modelo.glb... : 4 fotos (frente, 3/4, lado, costas) de cada um -> m3d/v.jpg
cd "/c/Claude Jobs/ia3d"; mkdir -p m3d/ver; rm -f m3d/ver/*; i=0; for m in "$@"; do ( "/c/Program Files (x86)/Steam/steamapps/common/Blender/blender.exe" -b --factory-startup --python mostra.py -- "C:/Claude Jobs/ia3d/$m" - "C:/Claude Jobs/ia3d/m3d/ver/m$i.png" 2>&1 | grep Error ) & i=$((i+1)); [ $((i%3)) = 0 ] && wait; done; wait
venv/Scripts/python.exe -c "
from PIL import Image
import glob
f=sorted(glob.glob('m3d/ver/*.png')); n=len(f)//4; w,h=(420,560); o=Image.new('RGB',(w*4,h*n),(110,120,100))
for i,p in enumerate(f): a=Image.open(p).convert('RGBA'); a=a.crop(a.getbbox()); k=min(w/a.width,h/a.height); a=a.resize((int(a.width*k),int(a.height*k)),Image.LANCZOS); o.paste(a,(i%4*w,i//4*h),a)
o.save('m3d/v.jpg',quality=90)"
