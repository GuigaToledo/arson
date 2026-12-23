# junta os quadros do Blender em folhas (R = luz de fora, G = clarão de dentro, B = alfa). Uso: atlas.sh <pasta_dos_quadros>
D="$(cd "$(dirname "$0")" && pwd)"; cd "$1"
for n in nuvem funil; do
  T=4x4
  ffmpeg -v error -y -i ${n}_a%02d.png -i ${n}_b%02d.png -filter_complex "[0]format=gbrap,split[a][a2];[a2]alphaextract,format=gray[al];[a]premultiply=inplace=1,format=gbrp,extractplanes=g[r];[1]format=gbrap,premultiply=inplace=1,format=gbrp,extractplanes=g[g];[g][al][r]mergeplanes=0x001020:gbrp,tile=$T" -frames:v 1 "$D/$n.png"
done
ffmpeg -v error -y -i lanca_a%02d.png -vf "format=rgba,tile=2x4:color=black@0" -frames:v 1 "$D/broca.png"
ffmpeg -v error -y -i detrito_%d.png -vf "format=rgba,tile=2x2:color=black@0" -frames:v 1 "$D/detritos.png"
cd "$D"; for n in broca detritos; do ffmpeg -v error -y -i $n.png -c:v libwebp -quality 90 $n.webp; done
for n in nuvem funil; do ffmpeg -v error -y -i $n.png -c:v libwebp -lossless 1 $n.webp; done; ls -la *.webp   # canais são dados: sem perda
