# junta os quadros do Blender em folhas. Uso: atlas.sh <pasta_dos_quadros>   (rodar na raiz do repositório)
D="$PWD/prompts/rascunho-primordial-fogo"; Z="$PWD/godot/assets/summons/fogo"; cd "$1"
W="-c:v libwebp -quality 90"
ffmpeg -v error -y -i olho_%02d.png -vf "format=rgba,tile=2x4:color=black@0" -frames:v 1 $W "$D/olho.webp"
ffmpeg -v error -y -i espirito_%02d.png -vf "format=rgba,tile=5x3:color=black@0" -frames:v 1 $W "$D/espirito.webp"
ffmpeg -v error -y -i rodas_%02d.png -vf "format=rgba,scale=240:240:flags=area,tile=5x1:color=black@0" -frames:v 1 $W "$D/rodas.webp"
ffmpeg -v error -y -i relogio_00.png $W "$D/relogio.webp"
# summon de Fogo, linha SE: 6 parado + 7 soco, pés em (90,185) de quadros 180x232
ffmpeg -v error -y -i "$Z/idle.webp" -i "$Z/punch.webp" -filter_complex "[0]format=rgba,crop=588:218:0:218,untile=6x1,pad=180:232:41:4:black@0,tile=6x1:color=black@0[a];[1]format=rgba,crop=1232:226:0:226,untile=7x1,pad=180:232:2:2:black@0,tile=7x1:color=black@0[b];[a][b]hstack" -frames:v 1 $W "$D/summon.webp"
ls -la "$D"/*.webp
