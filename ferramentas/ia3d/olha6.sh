# N=nome [H=altura J=janela] bash olha6.sh : 6 ângulos do modelo pintado (lados, diagonais e costas) -> m3d/v.jpg
cd "/c/Claude Jobs/ia3d"; B="/c/Program Files (x86)/Steam/steamapps/common/Blender/blender.exe"; D="C:/Claude Jobs/ia3d/m3d"
for q in "a 90:20,135:30" "b 180:30,225:30" "c 270:20,45:30"; do set -- $q; "$B" -b --factory-startup --python olha.py -- "$D/$N/hd.glb" "$D/tmp_v/r$1" ${H:-.78} ${J:-.68} $2 </dev/null 2>&1 | grep Error & done; wait
venv/Scripts/python.exe -c "
from PIL import Image
o=Image.new('RGB',(1680,1120),(110,115,105))
for i,k in enumerate(('a_0','a_1','b_0','b_1','c_0','c_1')): x=Image.open(f'm3d/tmp_v/r{k}.png'); o.paste(x,((i%3)*560,(i//3)*560),x)
o.save('m3d/v.jpg')"
