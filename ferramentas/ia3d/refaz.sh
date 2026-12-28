# refaz.sh nome semente : refaz a malha de um que anda em pé (guarda a antiga em m3d/<nome>/antes)
cd "/c/Claude Jobs/ia3d"; n=$1; s=$2; P=venv/Scripts/python.exe; d=m3d/$n; D="C:/Claude Jobs/ia3d/m3d/$n"; B="/c/Program Files (x86)/Steam/steamapps/common/Blender/blender.exe"
mkdir -p $d/antes; mv $d/*.glb $d/*.npy $d/*.png $d/antes/ 2>/dev/null; for x in cabeca atras; do [ -d m3d/${n}_$x ] && mv m3d/${n}_$x $d/antes/${x}_$(date +%d%H%M%S); done; rm -f $d/cabeca.json $d/tronco.json $d/r_*_ok $d/jogo/ok
$P -u gera.py desenhos/${n}_$s.png $d/malha.glb 42 40 > $d/log.txt 2>&1 || exit 1
$P pinta.py $d/malha.glb $d/malha_recorte.png $d/cor.glb 300000 > $d/pinta.txt 2>&1 || exit 2
"$B" -b --factory-startup --python mostra.py -- "$D/cor.glb" "$D/tex.glb" "$D/f.png" > $d/mostra.txt 2>&1
"$B" -b --factory-startup --python "/c/Claude Jobs/arson-servidor/ferramentas/tripo/rigar.py" -- "$D/tex.glb" --foto "$D/juntas.png" > $d/foto.txt 2>&1; [ -f $d/juntas.png ]
