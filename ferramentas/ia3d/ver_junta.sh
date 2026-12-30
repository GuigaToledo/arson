# ver_junta.sh nome arquivo.glb [altura .75] : 5 ângulos do alto do corpo -> m3d/tmp_v/<nome>_j.jpg
cd "/d/CLAUDE CODE/ia3d"; "/c/Program Files (x86)/Steam/steamapps/common/Blender/blender.exe" -b --factory-startup --python olha.py -- m3d/$1/$2 m3d/tmp_v/j_$1 ${3:-.75} .62 0:10,45:15,90:10,135:15,180:15 </dev/null 2>&1 | grep Error; venv/Scripts/python.exe -c "
from PIL import Image
o=Image.new('RGB',(2500,500),(120,124,112))
for i in range(5): a=Image.open(f'm3d/tmp_v/j_$1_{i}.png').convert('RGBA').resize((500,500)); o.paste(a,(i*500,0),a)
o.save('m3d/tmp_v/$1_j.jpg')"
