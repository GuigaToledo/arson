# diag_nova.sh nome : lado trocado à mão (r_esq/r_dir): refaz as diagonais de trás e a pintura
. "/d/CLAUDE CODE/ambiente.sh"; cd "/d/CLAUDE CODE/ia3d"; rm -f m3d/$1/r_b[ab]*.png m3d/$1/r_b[ab]_ok m3d/$1/r_esq_cheia.png m3d/$1/r_dir_cheia.png; bash hd.sh $1
