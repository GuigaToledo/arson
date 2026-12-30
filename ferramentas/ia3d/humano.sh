# humano.sh nome dirs : ossos (juntas.json) + prévia no processador -> desenhos/v.jpg
cd "/d/CLAUDE CODE/ia3d"; B="/c/Program Files (x86)/Steam/steamapps/common/Blender/blender.exe"; T="/d/CLAUDE CODE/arson-servidor/ferramentas/tripo"; n=$1; D=${2:-S,SE,NW}
[ -f m3d/$n/juntas.json ] && "$B" -b --factory-startup --python "$T/rigar.py" -- m3d/$n/tex.glb "D:/CLAUDE CODE/modelos-tripo/summon_terra_rig.glb" m3d/$n/juntas.json m3d/$n/rig.glb 2>&1 | grep -E "sem peso|Error"
NUCLEOS=6 "$B" -b --factory-startup --python "$T/sprites_tripo.py" -- m3d bichos/cfg.json bichos/f bichos/q $n --previa 2>&1 | grep -E "Error|sem peso|FALHA|falhas"
venv/Scripts/python.exe previa.py bichos/q/$n $D
