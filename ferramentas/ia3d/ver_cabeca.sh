# ver_cabeca.sh nome queixo pescoco largura [altura .84] [zoom .5] : troca a cabeça (envs JUBA, LADO, PRESA... valem) e fotografa -> m3d/v.jpg ; AZ=recuo/avanço da cabeça (fração da altura)
. "/d/CLAUDE CODE/ambiente.sh"; cd "/d/CLAUDE CODE/ia3d"; B="/c/Program Files (x86)/Steam/steamapps/common/Blender/blender.exe"; D="D:/CLAUDE CODE/ia3d/m3d"
[ -n "$SO_VER" ] || timeout 45 venv/Scripts/python.exe junta_cabeca.py $1 cor_corpo.glb $2 $3 $4 $AZ | tail -3
timeout 50 "$B" -b --factory-startup --python olha.py -- "$D/$1/cor.glb" "$D/tmp_v/sa" ${5:-.84} ${6:-.5} 0:15,45:20,75:10,200:25 </dev/null >/dev/null 2>&1
venv/Scripts/python.exe -c "
from PIL import Image
i=Image.new('RGB',(2400,600))
for k in range(4): i.paste(Image.open(f'm3d/tmp_v/sa_{k}.png').convert('RGB').resize((600,600)),(600*k,0))
i.save('m3d/v.jpg',quality=88)"
