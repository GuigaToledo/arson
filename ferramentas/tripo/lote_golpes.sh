#!/bin/bash
# Golpes marciais dos summons -> godot/assets/summons/<nome>/golpes (horas para todos).
# uso: bash lote_golpes.sh [nomes separados por vírgula]
B="/c/Program Files (x86)/Steam/steamapps/common/Blender/blender.exe"
D="$(cd "$(dirname "$0")" && pwd -W)"
"$B" -b --factory-startup --python "$D/sprites_tripo.py" -- "E:/Claude Jobs/modelos-tripo" "$D/render_golpes.json" "E:/Claude Jobs/arson/godot/assets/summons" "E:/Claude Jobs/tmp_tripo/golpes" ${1:+$1} 2>&1 | grep -E "FEITO|FALHA|CORTADO|FIM|Traceback|Error:"
