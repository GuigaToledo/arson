# junta os quadros do Blender em folhas. Uso: atlas.sh <pasta_dos_quadros>   (rodar na raiz do repositório)
D="$PWD/prompts/rascunho-primordial-agua"; cd "$1"; W="-frames:v 1 -c:v libwebp -quality 88"
par() { ffmpeg -v error -y -i $1_%02da.png -i $1_%02db.png -filter_complex "[0]format=rgba,$2$3:color=black@0[a];[1]format=rgba,$2$3:color=black@0[b];[a][b]vstack" $W "$D/$1.webp"; }
par fecha "" tile=6x1; par coroa "scale=600:450:flags=area," tile=5x2
ffmpeg -v error -y -i jorro_%02d.png -vf "format=rgba,scale=240:300:flags=area,tile=6x1:color=black@0" $W "$D/jorro.webp"
ffmpeg -v error -y -i coracao_%02d.png -vf "format=rgba,scale=260:260:flags=area,tile=3x3:color=black@0" $W "$D/coracao.webp"
ffmpeg -v error -y -i corrente_00.png -vf "format=rgba,scale=256:64:flags=area" $W "$D/corrente.webp"
ls -la "$D"/*.webp
