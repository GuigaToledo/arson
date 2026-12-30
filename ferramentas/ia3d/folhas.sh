# folhas.sh nome [cfg] : gera todos os quadros do monstro, monta as folhas e aperta. Resultado em m3d/<nome>/jogo
cd "/d/CLAUDE CODE/ia3d"; B="/c/Program Files (x86)/Steam/steamapps/common/Blender/blender.exe"; n=$1; c=${2:-bichos/cfg.json}
"$B" -b --factory-startup --python "/d/CLAUDE CODE/arson-servidor/ferramentas/tripo/sprites_tripo.py" -- m3d "$c" bichos/f bichos/q $n 2>&1 | grep -E "Error|Trace|CORTAD|FEITO|FALHA|sem peso" > m3d/$n/folhas.txt
venv/Scripts/python.exe aviva.py bichos/f/$n m3d/$n/jogo >> m3d/$n/folhas.txt 2>&1
cd "/d/CLAUDE CODE/arson-servidor/ferramentas/sprites3d" && /c/Users/mirc_/.venvs/skills/Scripts/python.exe -X utf8 aperta.py "D:/CLAUDE CODE/ia3d/m3d/$n/jogo" 90 .36 >> "/d/CLAUDE CODE/ia3d/m3d/$n/folhas.txt" 2>&1
grep -q "FEITO $n" "/d/CLAUDE CODE/ia3d/m3d/$n/folhas.txt"
