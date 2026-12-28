# folhas_hd.sh nome : folhas do jogo a 288 pontos por metro (o que a tela mostra no zoom máximo), com a cor do desenho. Resultado em m3d/<nome>/jogo
cd "/c/Claude Jobs/ia3d"; B="/c/Program Files (x86)/Steam/steamapps/common/Blender/blender.exe"; T="/c/Claude Jobs/arson-servidor/ferramentas/tripo"; n=$1; c=bichos/hdf_$n.json
venv/Scripts/python.exe -c "
import json,os;c=json.load(open('bichos/cfg.json'));m=c['modelos']['$n'];m['modelo']='$n/rig_hd.glb';m['foto']=True;a=m.get('arma_modelo')
if a and os.path.exists('m3d/'+a['modelo'].replace('tex.glb','hd.glb')): a['modelo']=a['modelo'].replace('tex.glb','hd.glb')
json.dump(c,open('$c','w'))"
"$B" -b --factory-startup --python "$T/rigar.py" -- m3d/$n/hd.glb "E:/Claude Jobs/modelos-tripo/summon_terra_rig.glb" m3d/$n/juntas.json m3d/$n/rig_hd.glb 2>&1 | grep -E "sem peso|Error" > m3d/$n/folhas.txt
ALTA=288 "$B" -b --factory-startup --python "$T/sprites_tripo.py" -- m3d $c bichos/f bichos/q $n 2>&1 | grep -E "Error|Trace|CORTAD|FEITO|FALHA|sem peso" >> m3d/$n/folhas.txt
rm -rf "m3d/$n/jogo"; mkdir -p m3d/$n/jogo; cp bichos/f/$n/* m3d/$n/jogo/
venv/Scripts/python.exe nitido.py m3d/$n/jogo >> m3d/$n/folhas.txt 2>&1
cd "/c/Claude Jobs/arson-servidor/ferramentas/sprites3d" && FOLGA=8 /c/Users/mirc_/.venvs/skills/Scripts/python.exe -X utf8 aperta.py "C:/Claude Jobs/ia3d/m3d/$n/jogo" 90 .16 .362 >> "/c/Claude Jobs/ia3d/m3d/$n/folhas.txt" 2>&1
cd "/c/Claude Jobs/ia3d"; venv/Scripts/python.exe vira_fhd.py m3d/$n/jogo >> m3d/$n/folhas.txt 2>&1
grep -q "FHD $n" "/c/Claude Jobs/ia3d/m3d/$n/folhas.txt"
