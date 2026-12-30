# entra_hd.sh nome : põe as folhas em alta (m3d/<nome>/jogo) no jogo, no lugar das antigas (que ficam no git)
cd "/d/CLAUDE CODE/ia3d"; n=$1; G="/d/CLAUDE CODE/arson-servidor/godot/assets/monstros/$n"
grep -q "FHD $n" m3d/$n/folhas.txt && ls m3d/$n/jogo/*.fhd >/dev/null && [ -f m3d/$n/jogo/sprites.json ] || { echo "sem folhas de $n"; exit 1; }
mkdir -p "$G"; rm -f "$G"/*.webp "$G"/*.webp.import "$G"/*.png "$G"/*.png.import "$G"/*.fhd; cp m3d/$n/jogo/*.fhd m3d/$n/jogo/sprites.json "$G/"; ls -la "$G"; du -sh "$G"
