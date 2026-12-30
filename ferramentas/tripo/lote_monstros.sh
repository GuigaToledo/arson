#!/bin/bash
# Modelos de monstros com esqueleto (D:\CLAUDE CODE\modelos-hunyuan) -> godot/assets/monstros/<nome>.
# uso: bash lote_monstros.sh [nomes] [--previa]
B="/c/Program Files (x86)/Steam/steamapps/common/Blender/blender.exe"
D="$(cd "$(dirname "$0")" && pwd -W)"
"$B" -b --factory-startup --python "$D/sprites_tripo.py" -- "D:/CLAUDE CODE/modelos-hunyuan" "$D/render_monstros.json" "D:/CLAUDE CODE/arson/godot/assets/monstros" "D:/CLAUDE CODE/tmp_tripo/monstros" $1 $2 2>&1 | grep -E "FEITO|FALHA|CORTADO|PREVIA|FIM|Traceback|Error:"
