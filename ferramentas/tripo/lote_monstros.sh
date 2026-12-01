#!/bin/bash
# Modelos de monstros com esqueleto (E:\Claude Jobs\modelos-hunyuan) -> godot/assets/monstros/<nome>.
# uso: bash lote_monstros.sh [nomes] [--previa]
B="/c/Program Files (x86)/Steam/steamapps/common/Blender/blender.exe"
D="$(cd "$(dirname "$0")" && pwd -W)"
"$B" -b --factory-startup --python "$D/sprites_tripo.py" -- "E:/Claude Jobs/modelos-hunyuan" "$D/render_monstros.json" "E:/Claude Jobs/arson/godot/assets/monstros" "E:/Claude Jobs/tmp_tripo/monstros" $1 $2 2>&1 | grep -E "FEITO|FALHA|CORTADO|PREVIA|FIM|Traceback|Error:"
