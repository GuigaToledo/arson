#!/usr/bin/env bash
# Fotografa e empacota as bolsas de missão: TRAB=<pasta de trabalho> PY=<python com PIL> bash ferramentas/sprites3d/bolsas_producao.sh <classe>:<nível> ...   (níveis de conj_bolsas.NIVEIS)
# Sai godot/assets/classe/pacotes/<classe>_b<nível>.conj. Os ícones saem de uma vez por classe: bolsas_icones.py.
S=${TRAB:?}; W=$(cygpath -m "$S"); P=${PY:?}; B="/c/Program Files (x86)/Steam/steamapps/common/Blender/blender.exe"; D=$S/producao.txt; cd "$(dirname "$0")/../.."
for x in "$@"; do cl=${x%%:*}; q=${x##*:}; n=$((q/25)); [ $n = 0 ] && n=dez; J=jb_$cl$q; t0=$SECONDS; [ -f "$S/pronto_b$cl$q" ] && continue; mkdir -p "$S/$J"; ok=0
for t in 1 2 3; do
BOLSA=$q timeout -k 10 900 "$B" -b --factory-startup --python ferramentas/sprites3d/conjunto_classe.py -- $W/$J $cl $n jogo > "$S/bui_$J.txt" 2>&1 </dev/null
grep -q PRONTO "$S/bui_$J.txt" || { echo "$(date +%H:%M) FALHOU bolsa $x tentativa $t: $(grep -m1 'Error:' "$S/bui_$J.txt")" >> $D; continue; }
$P ferramentas/sprites3d/conjunto_folhas.py $W/$J $cl b$q > "$S/fol_$J.txt" 2>&1 && { ok=1; break; }
echo "$(date +%H:%M) FALHOU bolsa $x (pacote) tentativa $t: $(tail -1 "$S/fol_$J.txt")" >> $D; done
[ $ok = 1 ] && { touch "$S/pronto_b$cl$q"; rm -rf "${S:?}/$J"; echo "$(date +%H:%M) pronta bolsa $x $((SECONDS-t0))s" >> $D; } || echo "$(date +%H:%M) DESISTIU bolsa $x" >> $D
done; echo "$(date +%H:%M) BOLSAS FEITAS $1" >> $D
