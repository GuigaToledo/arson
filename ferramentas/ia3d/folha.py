import sys
from PIL import Image
d,s=sys.argv[1:3]; D=["E","SE","S","SW","W","NW","N","NE"]; P=[('idle',0),('walk',1),('walk',5),('punch',2),('punch',4),('kick',4),('cast',3),('death',1),('death',4)]
I=[[Image.open(f'{d}/{a}_{x}_{k:02d}.png').convert('RGBA') for x in D] for a,k in P]; b=[i.getbbox() for r in I for i in r]; B=[min(x[0] for x in b),min(x[1] for x in b),max(x[2] for x in b),max(x[3] for x in b)]; w,h=B[2]-B[0],B[3]-B[1]
o=Image.new('RGB',(w*8,h*len(P)),(75,73,70))
for y,r in enumerate(I):
    for x,i in enumerate(r): i=i.crop(B); o.paste(i,(x*w,y*h),i)
o.thumbnail((2000,2000)); o.save(s,quality=92)
