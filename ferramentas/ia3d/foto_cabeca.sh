# foto_cabeca.sh nome [fracao] : cabeça já encaixada no corpo (desenho | frente | meio lado | lado) -> m3d/v.jpg
cd "/d/CLAUDE CODE/ia3d"; mkdir -p m3d/tmp_v; "/c/Program Files (x86)/Steam/steamapps/common/Blender/blender.exe" -b --factory-startup --python mostra.py -- "D:/CLAUDE CODE/ia3d/m3d/$1/cor.glb" "D:/CLAUDE CODE/ia3d/m3d/tmp_v/t.glb" "D:/CLAUDE CODE/ia3d/m3d/tmp_v/f.png" 2>&1 | grep Error
venv/Scripts/python.exe -c "
from PIL import Image
o=Image.new('RGB',(2000,560),(170,170,170)); a=[Image.open('m3d/$1/malha_recorte.png').convert('RGBA')]+[Image.open(f'm3d/tmp_v/f_{i}.png').convert('RGBA') for i in range(3)]
for i,x in enumerate(a):
    x=x.crop(x.split()[3].getbbox()); x=x.crop((0,0,x.width,int(x.height*${2:-.42}))); x=x.resize((int(x.width*540/x.height),540)); x=x.crop(((x.width-500)//2,0,(x.width+500)//2,540)); o.paste(x,(i*500,10),x)
o.save('m3d/v.jpg')"
