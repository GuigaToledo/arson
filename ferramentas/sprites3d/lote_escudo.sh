#!/bin/bash
# Corpo e luvas com a mão fechada (usados quando o escudo mímico está vestido) e o próprio escudo.
# uso: bash lote_escudo.sh [animacoes]   (sem argumento: todas)
B="/c/Program Files (x86)/Steam/steamapps/common/Blender/blender.exe"
D="$(cd "$(dirname "$0")" && pwd -W)"
A="${1:-idle=Idle_Loop:8,walk=Walk_Loop:8,run=Jog_Fwd_Loop:8,cast=Spell_Simple_Shoot:6,damage=Hit_Chest:3,death=Death01:8,cast_walk=Walk_Loop+Spell_Simple_Shoot:8,cast_run=Jog_Fwd_Loop+Spell_Simple_Shoot:8}"
for par in "base+escudo personagens/base_escudo" "gloves+escudo equip/gloves_escudo" "mimic equip/mimic"; do
  set -- $par
  T="E:/Claude Jobs/arson/test/camadas_escudo/${1%+*}"
  O="${SAIDA:-E:/Claude Jobs/arson/godot/assets}/$2"
  rm -rf "$T"
  "$B" -b --factory-startup --python "$D/camadas.py" -- "$T" "$1" "$A" 16 CYCLES 2>&1 | grep -E "PRONTO|Error|Traceback" | cut -c1-80
  "$B" -b --factory-startup --python "$D/montar_camadas.py" -- "$T" "$O" 2>&1 | grep -E "MONTADO|Error" | cut -c1-80
  echo "FEITO $1 $(date +%H:%M)"
done
echo LOTE_ESCUDO_OK
