# fila3d.sh <lista> : desenho aprovado -> malha -> cor -> textura e fotos, um por vez. Para com o arquivo "para3d"; espera se o jogo do dono estiver aberto
cd "/c/Claude Jobs/ia3d"; B="/c/Program Files (x86)/Steam/steamapps/common/Blender/blender.exe"; P=venv/Scripts/python.exe; A="C:/Claude Jobs/ia3d"
para(){ [ -e para3d ] && { echo "$(date +%H:%M) PAROU a pedido" >> m3d/log.txt; exit; }; }   # o arquivo fica: só religa quem o apagar
while l=$(grep -vxFf m3d/feitos.txt "$1" | head -1); [ -n "$l" ]; do
 para
 while tasklist 2>/dev/null | grep -qi "^Arson.exe"; do sleep 30; done
 while tasklist | grep -q sd-cli; do sleep 5; done
 # serviços avulsos da placa (folhas finais etc.): um comando por linha em m3d/extra.txt, cada um roda uma vez
 while x=$(grep -vxFf m3d/extra_feitos.txt m3d/extra.txt | head -1); [ -n "$x" ]; do para; t0=$SECONDS; bash -c "$x" > m3d/extra_log.txt 2>&1 </dev/null; r=$?; para; echo "$(date +%H:%M) extra $r $((SECONDS-t0))s: $x" >> m3d/log.txt; echo "$x" >> m3d/extra_feitos.txt; done
 set -- "$1" $l; n=$2; s=$3; t=$4; d=m3d/$n; mkdir -p $d; t0=$SECONDS; r=ok
 [ -f $d/malha.glb ] || $P -u gera.py desenhos/${n}_$s.png $d/malha.glb 42 40 > $d/log.txt 2>&1 || r="FALHOU malha"
 para
 if [ "$r" = ok ]; then
  if [ "$t" = pe ]; then $P pinta.py $d/malha.glb $d/malha_recorte.png $d/cor.glb 300000 > $d/pinta.txt 2>&1 || r="FALHOU pinta"
  else $P pinta_bicho.py $d/malha.glb $d/malha_recorte.png $d/cor.glb 300000 $d/vistas.jpg > $d/pinta.txt 2>&1 || r="FALHOU pinta"; fi
  [ "$r" = ok ] && "$B" -b --factory-startup --python mostra.py -- "$A/$d/cor.glb" "$A/$d/tex.glb" "$A/$d/f.png" > $d/mostra.txt 2>&1
  [ -f $d/tex.glb ] || r="FALHOU textura"
  [ "$r" = ok ] && [ "$t" = pe ] && "$B" -b --factory-startup --python "/c/Claude Jobs/arson-servidor/ferramentas/tripo/rigar.py" -- "$A/$d/tex.glb" --foto "$A/$d/juntas.png" > $d/foto.txt 2>&1
 fi
 echo "$(date +%H:%M) $n $r $((SECONDS-t0))s" >> m3d/log.txt; echo "$l" >> m3d/feitos.txt
done; echo "$(date +%H:%M) FIM da lista $1" >> m3d/log.txt
