# quadro_hd.sh nome [alta] [quadro] : poucos quadros do jogo em alta, no processador, para comparar com o desenho -> m3d/v.jpg
cd "/d/CLAUDE CODE/ia3d"; B="/c/Program Files (x86)/Steam/steamapps/common/Blender/blender.exe"; T="/d/CLAUDE CODE/arson-servidor/ferramentas/tripo"; n=$1; t0=$SECONDS
venv/Scripts/python.exe -c "
import json;c=json.load(open('bichos/cfg.json'));m=c['modelos']['$n'];
if '${ARMA:-}': a=m['arma_modelo']; a['modelo']=a['modelo'].replace('tex.glb','hd.glb')
else: m.pop('arma_modelo',None)
m['modelo']='$n/rig_hd.glb';c['foto']=True;json.dump(c,open('bichos/hd_$n.json','w'))"
"$B" -b --factory-startup --python "$T/rigar.py" -- m3d/$n/${MOD:-hd.glb} "D:/CLAUDE CODE/modelos-tripo/summon_terra_rig.glb" m3d/$n/juntas.json m3d/$n/rig_hd.glb 2>&1 | grep -E "Error"
echo "ossos $((SECONDS-t0))s"
export QUAL=${QUAL-0}; SO_ANIM=${ANIM:-idle} ALTA=${2:-288} NUCLEOS=${NUCLEOS:-7} "$B" -b --factory-startup --python "$T/sprites_tripo.py" -- m3d bichos/hd_$n.json bichos/f_hd bichos/q_hd $n --previa 2>&1 | grep -E "Error|FALHA|falhas"
echo "quadros $((SECONDS-t0))s"; ls bichos/q_hd/$n | head
