# costas.sh nome [forca] [semente] : foto da silhueta de trás + desenho próprio das costas -> desenhos/<nome>_costas.png
. "/d/CLAUDE CODE/ambiente.sh"; cd "/d/CLAUDE CODE/ia3d"; D="D:/CLAUDE CODE/ia3d/m3d/$1"
ATRAS=1 "/c/Program Files (x86)/Steam/steamapps/common/Blender/blender.exe" -b --factory-startup --python vistas_hd.py -- "$D/cor.glb" "$D" 2>&1 | grep Error; venv/Scripts/python.exe desenha_costas.py $1 ${2:-0.82} ${3:-7}

[ -f desenhos/$1_costas.png ] && [ -f m3d/$1/malha_recorte.png ] && venv/Scripts/python.exe tom_costas.py $1   # mesmo tom da frente
venv/Scripts/python.exe confere_costas.py $1
