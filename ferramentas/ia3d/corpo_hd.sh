# corpo_hd.sh nome ["h0,h1,x0,x1" regiões que ficam do corpo, ex. chifres] : depois de cabeca_hd.sh. Costas próprias (desenho, forma 3D), pele única e pintura final -> m3d/<nome>/hd.glb
. "/d/CLAUDE CODE/ambiente.sh"; cd "/d/CLAUDE CODE/ia3d"; n=$1; shift; P=venv/Scripts/python.exe; d=m3d/$n; D="D:/CLAUDE CODE/ia3d/$d"; B="/c/Program Files (x86)/Steam/steamapps/common/Blender/blender.exe"; h=m3d/${n}_atras; mkdir -p $h
if [ ! -f $d/cor_una.glb ]; then
 [ -f $d/cor_junta.glb ] || cp $d/cor.glb $d/cor_junta.glb
 ATRAS=1 "$B" -b --factory-startup --python vistas_hd.py -- "$D/cor_junta.glb" "$D" 2>&1 | grep Error
 [ -f desenhos/${n}_costas.png ] || $P desenha_costas.py $n || exit 1
 [ -f $h/malha.glb ] || $P -u gera.py desenhos/${n}_costas.png $h/malha.glb 42 40 > $h/log.txt 2>&1 || exit 2
 $P alinha_costas.py $n && $P junta_atras.py $n cor_junta.glb cor_atras.glb "$@" && $P une.py $d/cor_atras.glb $d/cor_una_crua.glb 640 && $P alisa_emenda.py $d/cor_una_crua.glb $d/cor_una.glb .035 60 "$@" || exit 3
 cp $d/cor_una.glb $d/cor.glb; "$B" -b --factory-startup --python mostra.py -- "$D/cor.glb" "$D/tex.glb" "$D/f.png" 2>&1 | grep -E "Error|TEXT"; rm -f $d/r_dir.png
fi
bash hd.sh $n
