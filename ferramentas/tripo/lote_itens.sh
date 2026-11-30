#!/bin/bash
# Camadas coloridas dos itens com modelo próprio do Tripo (uma pasta por item em assets/equip).
# uso: bash lote_itens.sh [animacoes] item:estilo ...   (animacoes = "todas" ou "previa")
B="/c/Program Files (x86)/Steam/steamapps/common/Blender/blender.exe"
D="$(cd "$(dirname "$0")/../sprites3d" && pwd -W)"
N="/e/Claude Jobs/slime/node/node-v20.18.0-win-x64/node.exe"
A="idle=Idle_Loop:8,walk=Walk_Loop:8,run=Jog_Fwd_Loop:8,cast=Spell_Simple_Shoot:6,damage=Hit_Chest:3,death=Death01:8,cast_walk=Walk_Loop+Spell_Simple_Shoot:8,cast_run=Jog_Fwd_Loop+Spell_Simple_Shoot:8"
[ "$1" = previa ] && A="idle=Idle_Loop:2"
shift
for par in "$@"; do
  item="${par%%:*}"; estilo="${par##*:}"
  T="E:/Claude Jobs/tmp_tripo/camadas/$item"
  O="E:/Claude Jobs/arson/godot/assets/equip/$item"
  [ -n "$SAIDA" ] && O="$SAIDA/$item"
  rm -rf "$T"
  "$B" -b --factory-startup --python "$D/camadas.py" -- "$T" "$estilo" "$A" 24 CYCLES "E:/Claude Jobs/modelos-tripo/$item.glb" 2>&1 | grep -E "^PRONTO|Error|Traceback" | cut -c1-80
  "$B" -b --factory-startup --python "$D/montar_camadas.py" -- "$T" "$O" 2>&1 | grep -E "^MONTADO|Error" | cut -c1-40
  # camada com as cores do próprio modelo: o jogo não tinge
  "$N" -e "const fs=require('fs'),f=process.argv[1]+'/sprites.json';const j=JSON.parse(fs.readFileSync(f));j.colorido=true;fs.writeFileSync(f,JSON.stringify(j))" "$O"
  echo "FEITO $item $(date +%H:%M)"
done
echo LOTE_ITENS_OK
