# ver_una.sh nome : fotos da pele única (cima e baixo; frente, lado, costas, diagonal) -> m3d/v1.jpg
. "/d/CLAUDE CODE/ambiente.sh"; cd "/d/CLAUDE CODE/ia3d"; B="/c/Program Files (x86)/Steam/steamapps/common/Blender/blender.exe"; D="D:/CLAUDE CODE/ia3d/m3d"; for q in "a .28 .55" "b .72 .6"; do set -- $1 $q; (timeout 100 "$B" -b --factory-startup --python olha.py -- "$D/$1/cor_una.glb" "$D/tmp_v/s$2" $3 $4 0:10,90:10,180:10,225:15 </dev/null >/dev/null 2>&1) & done; wait
venv/Scripts/python.exe -c "
from PIL import Image
i=Image.new('RGB',(2000,1000))
for r,c in enumerate('ba'):
    for k in range(4): i.paste(Image.open(f'm3d/tmp_v/s{c}_{k}.png').convert('RGB').resize((500,500)),(500*k,500*r))
i.save('m3d/v1.jpg',quality=88)"
