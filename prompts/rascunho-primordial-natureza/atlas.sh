# junta os quadros do Blender em folhas. Uso: atlas.sh <pasta_das_pecas> <pasta_da_armadura>   (rodar na raiz do repositório)
D="$PWD/prompts/rascunho-primordial-natureza"; A="$2"; cd "$1"; W="-frames:v 1 -c:v libwebp -quality 86"; F="color=black@0"
j(){ ffmpeg -v error -y -i "$1" -vf "format=rgba,$2,tile=$3:$F" $W "$D/$4.webp" & }
j planeta_%02da.png null 8x8 planetaa; j planeta_%02db.png null 8x8 planetab; j pedra_%02d.png null 8x8 pedras; j arvore_%02d.png null 5x2 arvore; j raizes_%02d.png null 1x1 raizes
cat coluna_??.png | ffmpeg -v error -y -f image2pipe -c:v png -i - -vf "format=rgba,tile=8x4:$F" $W "$D/colunas.webp" &
cat garra_*a.png garra_*b.png | ffmpeg -v error -y -f image2pipe -c:v png -i - -vf "format=rgba,tile=8x2:$F" $W "$D/garra.webp" &
cat $A/tarta_*.png | ffmpeg -v error -y -f image2pipe -c:v png -i - -vf "format=rgba,tile=8x5:$F" $W "$D/tartaruga.webp" &
cat $A/veste_*.png $A/quebra_*.png | ffmpeg -v error -y -f image2pipe -c:v png -i - -vf "format=rgba,tile=7x8:$F" $W "$D/veste.webp" &
wait; ls -la "$D"/*.webp
