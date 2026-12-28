# arma.sh nome [semente] : desenho da arma -> malha -> cor -> m3d/<nome>/tex.glb
cd "/c/Claude Jobs/ia3d"; n=$1; s=${2:-5}; P=venv/Scripts/python.exe; d=m3d/$n; D="C:/Claude Jobs/ia3d/m3d/$n"; mkdir -p $d
[ -f $d/malha.glb ] || $P -u gera.py desenhos/${n}_$s.png $d/malha.glb 42 40 > $d/log.txt 2>&1 || exit 1
$P pinta.py $d/malha.glb $d/malha_recorte.png $d/cor.glb 60000 > $d/pinta.txt 2>&1 || exit 2
"/c/Program Files (x86)/Steam/steamapps/common/Blender/blender.exe" -b --factory-startup --python mostra.py -- "$D/cor.glb" "$D/tex.glb" "$D/f.png" > $d/mostra.txt 2>&1; [ -f $d/tex.glb ]
# pintura igual ao desenho nos dois lados
venv/Scripts/python.exe frente_hd.py $1 && ARMA=1 "/c/Program Files (x86)/Steam/steamapps/common/Blender/blender.exe" -b --factory-startup --python projeta_hd.py -- $1 0 "C:/Claude Jobs/ia3d/m3d/$1/hd.glb" 2>&1 | grep -E "Error|HD " > m3d/$1/hd.txt; [ -f m3d/$1/hd.glb ]
