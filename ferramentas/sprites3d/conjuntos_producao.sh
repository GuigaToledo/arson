#!/usr/bin/env bash
# Modela, fotografa e empacota conjuntos: TRAB=<pasta de trabalho> PY=<python com PIL> bash ferramentas/sprites3d/conjuntos_producao.sh <classe>:<n> ...   (n de 0 a 20; nível = n x 25, e n 0 = nível 1)
# Cada conjunto tem 25 min por tentativa e 3 tentativas; se falhar, anota e segue para o próximo.
S=${TRAB:?}; W=$(cygpath -m "$S"); P=${PY:?}
B="/c/Program Files (x86)/Steam/steamapps/common/Blender/blender.exe"; D=$S/producao.txt; cd "$(dirname "$0")/../.."
for x in "$@"; do cl=${x%%:*}; n=${x##*:}; case $n in 0) nv=1;; dez) nv=10;; *) nv=$((n*25));; esac; t0=$SECONDS; J=jg_$cl$n; I=ic_$cl$n
[ -f $S/pronto_$cl$n ] && continue; mkdir -p $S/$J $S/$I; ok=0
for t in 1 2 3; do
timeout -k 10 1500 "$B" -b --factory-startup --python ferramentas/sprites3d/conjunto_classe.py -- $W/$J $cl $n jogo > $S/bui_$J.txt 2>&1
grep -q PRONTO $S/bui_$J.txt || { echo "$(date +%H:%M) FALHOU $x tentativa $t: $(grep -m1 'Error:' $S/bui_$J.txt)" >> $D; continue; }
AMO=96 timeout -k 10 600 "$B" -b --factory-startup --python ferramentas/sprites3d/conjunto_classe.py -- $W/$I $cl $n icones > $S/bui_$I.txt 2>&1
$P ferramentas/sprites3d/conjunto_folhas.py $W/$J $cl $nv $W/$I > $S/fol_$cl$n.txt 2>&1 && [ -s godot/assets/classe/icones/${cl}_$nv.webp ] && { ok=1; break; }
echo "$(date +%H:%M) FALHOU $x (pacote) tentativa $t: $(tail -1 $S/fol_$cl$n.txt)" >> $D; done
[ $ok = 1 ] && { touch $S/pronto_$cl$n; rm -rf "$S/$J"; echo "$(date +%H:%M) pronto $x nível $nv $((SECONDS-t0))s" >> $D; } || echo "$(date +%H:%M) DESISTIU $x" >> $D
done; echo "$(date +%H:%M) FILA FEITA $1" >> $D
