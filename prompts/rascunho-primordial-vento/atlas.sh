# junta os quadros do Blender em folhas. Uso: atlas.sh <pasta_dos_quadros>   (rodar na raiz do repositório)
D="$PWD/prompts/rascunho-primordial-vento"; cd "$1"; W="-frames:v 1 -c:v libwebp -quality 86"; F="color=black@0"
j(){ ffmpeg -v error -y -i "$1" -vf "format=rgba,$2,tile=$3:$F" $W "$D/$4.webp" & }
j dragao_%02da.png scale=800:600:flags=area 3x3 draga; j dragao_%02db.png scale=800:600:flags=area 3x3 dragb
j voo_%02da.png null 6x5 vooa; j voo_%02db.png null 6x5 voob
j asas_%03d.png null 8x13 asas; j gente_%02d.png null 8x5 gente
j nuvem_%02d.png null 4x4 nuvem; j sentado_%02d.png null 4x4 sentado
ffmpeg -v error -y -i caos_%02da.png -i caos_%02db.png -filter_complex "[0]format=rgba,scale=384:384:flags=area,tile=6x2:$F[a];[1]format=rgba,scale=384:384:flags=area,tile=6x2:$F[b];[a][b]vstack" $W "$D/caos.webp" &
wait; ls -la "$D"/*.webp
