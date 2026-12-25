#!/usr/bin/env bash
# Refaz só as poses sentada (nuvem) e de montar de conjuntos que já têm pacote e emenda no .conj: TRAB=<pasta> PY=<python com PIL> NUVEM=<nuvem.blend> bash ferramentas/sprites3d/conjuntos_sentar.sh <classe>:<n 0..20 ou dez> ...
S=${TRAB:?}; W=$(cygpath -m "$S"); P=${PY:?}; B="/c/Program Files (x86)/Steam/steamapps/common/Blender/blender.exe"; D=$S/producao.txt; cd "$(dirname "$0")/../.."
for x in "$@"; do cl=${x%%:*}; n=${x##*:}; case $n in 0) nv=1;; dez) nv=10;; *) nv=$((n*25));; esac; J=js_$cl$n; t0=$SECONDS; [ -f "$S/sentou_$cl$n" ] && continue; mkdir -p "$S/$J"
[ -f godot/assets/classe/pacotes/${cl}_$nv.conj ] || { echo "$(date +%H:%M) SEM PACOTE $x" >> $D; continue; }
timeout -k 10 1200 nice -n 15 "$B" -b --factory-startup --python ferramentas/sprites3d/conjunto_classe.py -- $W/$J $cl $n jogo ${ANIMS:-sit,ride} > "$S/bui_$J.txt" 2>&1 </dev/null
if grep -q PRONTO "$S/bui_$J.txt" && EMENDA=1 $P ferramentas/sprites3d/conjunto_folhas.py $W/$J $cl $nv > "$S/fol_$J.txt" 2>&1; then touch "$S/sentou_$cl$n"; rm -rf "${S:?}/$J"; echo "$(date +%H:%M) sentado $x $((SECONDS-t0))s" >> $D; else echo "$(date +%H:%M) FALHOU sentado $x: $(grep -m1 'Error' "$S/bui_$J.txt" "$S/fol_$J.txt" | head -1)" >> $D; fi
done; echo "$(date +%H:%M) SENTADOS FEITOS $1" >> $D
