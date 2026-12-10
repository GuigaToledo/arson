#!/bin/bash
# Animais construídos por código -> godot/assets/monstros/<nome>.
# uso: bash lote_bichos.sh [nomes separados por vírgula] [--previa]
B="/c/Program Files (x86)/Steam/steamapps/common/Blender/blender.exe"
D="$(cd "$(dirname "$0")" && pwd -W)"
"$B" -b --factory-startup --python "$D/bichos.py" -- "E:/Claude Jobs/arson/godot/assets/monstros" "E:/Claude Jobs/tmp_tripo/bichos" $1 $2 2>&1 | grep -E "FEITO|FALHA|CORTADO|PREVIA|FIM|Traceback|Error|  File|line [0-9]+"
