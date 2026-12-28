# hd.sh nome [teto] [forca dos lados] [forca das costas] : pintura igual ao desenho. Frente = desenho da frente; costas = desenho PRÓPRIO das costas; lados repintados. Resultado: m3d/<nome>/hd.glb
cd "/c/Claude Jobs/ia3d"; n=$1; t=${2:-9}; P=venv/Scripts/python.exe; D="C:/Claude Jobs/ia3d/m3d/$n"; B="/c/Program Files (x86)/Steam/steamapps/common/Blender/blender.exe"
[ m3d/$n/cor.glb -nt m3d/$n/tex.glb ] && "$B" -b --factory-startup --python mostra.py -- "$D/cor.glb" "$D/tex.glb" "$D/f.png" 2>&1 | grep Error   # corpo mudou: refaz a textura base
proj(){ $P frente_hd.py $n && "$B" -b --factory-startup --python projeta_hd.py -- $n 0 "$D/hd.glb" $t 2>&1 | grep -E "Error|HD "; }
if [ ! -f desenhos/${n}_costas.png ]; then ATRAS=1 "$B" -b --factory-startup --python vistas_hd.py -- "$D/cor.glb" "$D" 2>&1 | grep Error; $P desenha_costas.py $n ${4:-0.82} || exit 1; fi
[ -f m3d/$n/r_atras.png ] && [ m3d/$n/r_atras.png -nt desenhos/${n}_costas.png ] || $P alinha_costas.py $n || exit 1
if [ ! -f m3d/$n/r_dir.png ]; then rm -f m3d/$n/r_b[ab]*.png m3d/$n/r_esq_cheia.png m3d/$n/r_dir_cheia.png m3d/$n/r_costas_cheia.png; proj; "$B" -b --factory-startup --python vistas_hd.py -- "$D/hd.glb" "$D" 2>&1 | grep Error; { [ ! -f m3d/$n/limpa.py ] || $P m3d/$n/limpa.py esq,dir; } && $P repinta.py $n ${3:-0.5} esq,dir || exit 1; rm -f m3d/$n/r_*_ok m3d/$n/r_*_cru.png; $P alinha_lados.py $n || exit 1; fi
# diagonais de trás, no ângulo exato da câmera do jogo: acabamento final
if [ ! -f m3d/$n/r_bb.png ]; then rm -f m3d/$n/r_b?_cheia.png; proj; DIAG=1 "$B" -b --factory-startup --python vistas_hd.py -- "$D/hd.glb" "$D" 2>&1 | grep Error; { [ ! -f m3d/$n/limpa.py ] || $P m3d/$n/limpa.py ba,bb; } && $P repinta.py $n 0.42 ba,bb && $P alinha_lados.py $n ba,bb || exit 1; fi
proj | grep -q "HD "
