# ver_poses.sh nome anims [alta] : poses com a arma na mão, no processador -> m3d/v.jpg
cd "/d/CLAUDE CODE/ia3d"; rm -f bichos/q_hd/$1/*; ARMA=${ARMA-1} QUAL= ANIM=$2 NUCLEOS=${NUCLEOS:-9} timeout 115 bash quadro_hd.sh $1 ${3:-110} | grep -E "Error|quadros|FALHA"
venv/Scripts/python.exe -c "
import glob
from PIL import Image
L=[Image.open(f).convert('RGBA') for f in sorted(glob.glob('bichos/q_hd/$1/*.png'))]; L=[a.crop(a.getbbox()) for a in L]; n=6; W=390; H=430
o=Image.new('RGB',(n*W,-(-len(L)//n)*H),(120,124,112))
for i,a in enumerate(L): k=min((W-10)/a.width,(H-10)/a.height); a=a.resize((int(a.width*k),int(a.height*k))); o.paste(a,(i%n*W,i//n*H),a)
o.save('m3d/v.jpg',quality=92)"
