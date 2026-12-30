# cabeca_hd.sh nome queixo pescoco cabeca : gera a cabeça separada em tamanho grande e troca no corpo (cor.glb e tex.glb); depois rodar hd.sh
cd "/d/CLAUDE CODE/ia3d"; n=$1; P=venv/Scripts/python.exe; d=m3d/$n; h=m3d/${n}_cabeca; mkdir -p $h; B="/c/Program Files (x86)/Steam/steamapps/common/Blender/blender.exe"; D="D:/CLAUDE CODE/ia3d/m3d/$n"
[ -f $d/cor_corpo.glb ] || cp $d/cor.glb $d/cor_corpo.glb
$P frente_hd.py $n && $P cabeca.py $n $2 $3 $4 || exit 1
[ -f $h/malha.glb ] || $P -u gera.py desenhos/${n}_cabeca.png $h/malha.glb 42 40 > $h/log.txt 2>&1 || exit 2
$P pinta.py $h/malha.glb $h/malha_recorte.png $h/cor.glb 200000 | tail -1 && $P junta_cabeca.py $n cor_corpo.glb $2 $3 $4 || exit 3
"$B" -b --factory-startup --python mostra.py -- "$D/cor.glb" "$D/tex.glb" - 2>&1 | grep -E "Error|TEXT"; rm -f $d/r_dir.png
