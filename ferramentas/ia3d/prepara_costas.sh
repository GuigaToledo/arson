# prepara_costas.sh nome : fixa a cabeça encaixada, fotografa as costas do corpo e alinha o desenho das costas -> m3d/v1.jpg (corpo | desenho)
. "/d/CLAUDE CODE/ambiente.sh"; cd "/d/CLAUDE CODE/ia3d"; n=$1; P=venv/Scripts/python.exe; d=m3d/$n; D="D:/CLAUDE CODE/ia3d/$d"; cp $d/cor.glb $d/cor_junta.glb; rm -f $d/cor_una.glb $d/cor_atras.glb
ATRAS=1 timeout 60 "/c/Program Files (x86)/Steam/steamapps/common/Blender/blender.exe" -b --factory-startup --python vistas_hd.py -- "$D/cor_junta.glb" "$D" </dev/null 2>&1 | grep Error; $P confere_costas.py $n | tail -1; $P alinha_costas.py $n | tail -2
$P -c "
from PIL import Image
o=Image.new('RGB',(1600,800),(120,130,120))
for i,f in enumerate(('v_atras.png','r_atras.png')): g=Image.open('$d/'+f).convert('RGBA').resize((800,800)); o.paste(g,(800*i,0),g)
o.save('m3d/v1.jpg')"
