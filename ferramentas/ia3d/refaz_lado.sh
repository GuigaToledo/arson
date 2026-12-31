# refaz_lado.sh nome vista [força .5] : repinta uma vista de lado de novo (texto próprio em costas_txt.L) e segue o hd.sh
. "/d/CLAUDE CODE/ambiente.sh"; cd "/d/CLAUDE CODE/ia3d"; P=venv/Scripts/python.exe; rm -f m3d/$1/r_${2}_cru.png m3d/$1/r_${2}_ok m3d/$1/r_b[ab]*.png; $P repinta.py $1 ${3:-.5} $2 && $P alinha_lados.py $1 $2 || exit 1; [ -n "$SO" ] || bash hd.sh $1
