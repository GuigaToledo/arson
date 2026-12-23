# junta os quadros do Blender em folhas. Uso: atlas.sh <pasta_dos_quadros>
D="$(cd "$(dirname "$0")" && pwd)"; cd "$1"
ffmpeg -v error -y -i raiz_%02d.png -vf "format=rgba,tile=1x8:color=black@0" -frames:v 1 "$D/raiz.png"
for a in 0 1; do   # 5x4: 0-9 crescendo, 10 pedra, 11-18 se partindo
  rm -rf seq; mkdir seq; i=0
  for n in m00 m01 m02 m03 m04 m05 m06 m07 m08 m09 p00 q00 q01 q02 q03 q04 q05 q06 q07; do cp arvore${a}_$n.png seq/$(printf %02d $i).png; i=$((i+1)); done
  ffmpeg -v error -y -i seq/%02d.png -vf "format=rgba,tile=5x4:color=black@0" -frames:v 1 "$D/arvore$a.png"; done; rm -rf seq
cd "$D"; for n in raiz arvore0 arvore1; do ffmpeg -v error -y -i $n.png -c:v libwebp -quality 88 $n.webp; done; ls -la *.webp
