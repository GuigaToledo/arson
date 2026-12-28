# vira_fhd.py <pasta jogo> : folhas .webp viram .fhd (o jogo compacta na placa ao carregar) e o sprites.json ganha "hd" e o tamanho de cada folha
import sys,os,json,glob
from PIL import Image
d=sys.argv[1]; s=json.load(open(d+'/sprites.json',encoding='utf8')); t=0
for a,i in s['anims'].items():
    im=Image.open(f'{d}/{a}.webp').convert('RGBA'); w,h=im.size; W,H=(w+3)//4*4,(h+3)//4*4
    if (W,H)!=(w,h): o=Image.new('RGBA',(W,H)); o.paste(im); im=o
    im.save(f'{d}/{a}.fhd','WEBP',quality=88,method=5); i['folha']=[W,H]; t+=W*H; assert max(W,H)<=16384,(a,W,H)
for f in glob.glob(d+'/*.webp'): os.remove(f)
s['hd']=1; json.dump(s,open(d+'/sprites.json','w',encoding='utf8'),separators=(',',':')); print('FHD %s: %.0f MB na placa, %.1f MB no disco'%(d.split('/')[-2],t*1.33e-6,sum(os.path.getsize(f) for f in glob.glob(d+'/*.fhd'))/1e6))
