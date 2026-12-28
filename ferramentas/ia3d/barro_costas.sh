# barro_costas.sh modelo.glb... : forma sem cor vista de trás (reta, 3/4 e lado) -> m3d/v.jpg
cd "/c/Claude Jobs/ia3d"; mkdir -p m3d/ver; rm -f m3d/ver/*; i=0; for m in "$@"; do ( COSTAS=1 "/c/Program Files (x86)/Steam/steamapps/common/Blender/blender.exe" -b --factory-startup --python barro.py -- "C:/Claude Jobs/ia3d/$m" "C:/Claude Jobs/ia3d/m3d/ver/m${i}_" 0 2>&1 | grep Error ) & i=$((i+1)); done; wait
venv/Scripts/python.exe -c "
from PIL import Image
import glob
f=sorted(glob.glob('m3d/ver/*.png')); o=Image.new('RGB',(640*3,640*(len(f)//3)))
for i,p in enumerate(f): o.paste(Image.open(p).convert('RGB'),(i%3*640,i//3*640))
o.save('m3d/v.jpg',quality=90)"
