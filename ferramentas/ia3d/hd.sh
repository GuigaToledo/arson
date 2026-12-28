# hd.sh nome [teto] [forca] : pintura igual ao desenho. Frente = o próprio desenho; costas e lados repintados pelo mesmo gerador. Resultado: m3d/<nome>/hd.glb
cd "/c/Claude Jobs/ia3d"; n=$1; t=${2:-9}; P=venv/Scripts/python.exe; D="C:/Claude Jobs/ia3d/m3d/$n"; B="/c/Program Files (x86)/Steam/steamapps/common/Blender/blender.exe"
proj(){ $P frente_hd.py $n && "$B" -b --factory-startup --python projeta_hd.py -- $n 0 "$D/hd.glb" $t 2>&1 | grep -E "Error|HD "; }
if [ ! -f m3d/$n/r_dir.png ]; then rm -f m3d/$n/r_*_cheia.png; proj; "$B" -b --factory-startup --python vistas_hd.py -- "$D/hd.glb" "$D" 2>&1 | grep Error; $P repinta.py $n ${3:-0.5} || exit 1; fi
proj | grep -q "HD "
