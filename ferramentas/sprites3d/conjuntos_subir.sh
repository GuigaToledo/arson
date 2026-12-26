#!/usr/bin/env bash
# Manda para o lançamento "conjuntos" do GitHub os pacotes acima do nível 1 que ainda não estão lá (nome com o começo do SHA-256): TRAB=<pasta de trabalho> bash ferramentas/sprites3d/conjuntos_subir.sh
S=${TRAB:?}; cd "$(dirname "$0")/../.."; R=GuigaToledo/arson; rm -rf $S/sobe; mkdir -p $S/sobe
gh release view conjuntos --repo $R >/dev/null 2>&1 || gh release create conjuntos --repo $R --latest=false --title "Conjuntos de equipamento" --notes "Desenhos dos conjuntos por classe. O jogo baixa sozinho quando precisa; não é preciso baixar nada daqui." || exit 1
gh release view conjuntos --repo $R --json assets -q '.assets[].name' > $S/ja.txt
for f in godot/assets/classe/pacotes/*.conj; do n=$(basename $f .conj); b=${n%_hd}; [ "${b##*_}" = 1 ] && continue; case "$n" in *_b[0-9]*) ;; *) [ -s godot/assets/classe/icones/${n%_hd}.webp ] || continue;; esac; k=${n}_$(sha256sum $f | cut -c1-8).conj; grep -qx $k $S/ja.txt || cp $f $S/sobe/$k; done
ls $S/sobe | wc -l; [ -n "$(ls $S/sobe)" ] && gh release upload conjuntos $S/sobe/*.conj --repo $R; gh release view conjuntos --repo $R --json assets -q '.assets[].name' | wc -l; rm -rf $S/sobe
