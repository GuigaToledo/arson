# espelha_lado.sh nome bom ruim : lado bom (esq|dir) espelhado no lugar do ruim, ajustado ao contorno; depois rodar diag_nova.sh
. "/d/CLAUDE CODE/ambiente.sh"; cd "/d/CLAUDE CODE/ia3d"; d=m3d/$1; cp $d/r_$3.png m3d/tmp_v/${1}_r_$3_antes.png
venv/Scripts/python.exe -c "
from PIL import Image,ImageOps
ImageOps.mirror(Image.open('$d/r_$2_cru.png').convert('RGB')).save('$d/r_$3_cru.png')"; touch $d/r_$3_ok; venv/Scripts/python.exe alinha_lados.py $1 $3
