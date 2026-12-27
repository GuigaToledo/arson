import json,subprocess,io,re,base64,os
from PIL import Image
R='C:/Claude Jobs/arson-servidor/'; S='C:/Users/mirc_/AppData/Local/Temp/claude/s/347157958824/scratchpad/'; OUT=R+'../arson/comparativo-monstros/'; os.makedirs(OUT,exist_ok=True)
from functools import lru_cache
@lru_cache(None)
def git(p):
    r=subprocess.run(['git','-C',R,'show','107f39e2:'+p],capture_output=True); return r.stdout if r.returncode==0 else None
old=json.loads(git('godot/data/monstros.json')); new=json.load(open(R+'godot/data/monstros.json',encoding='utf8'))
feita=[l.strip() for l in open(S+'forjafeita.txt')]; tudo=[l.strip() for l in open(S+'forjafila.txt')]
pend={l.split(':')[-1] for l in tudo if l.startswith('var:') and l not in feita}
var={}
for m in re.finditer(r'^ "([a-z_]+)": \("([a-z_:]+)", (.*)$',open(R+'ferramentas/monstros/receita_var.py',encoding='utf8').read(),re.M): var[m[1]]=(m[2].split(':')[-1],m[3])
DI=["E","SE","S","SW","W","NW","N","NE"]
def quadro(ler,an='idle',d='SE'):
    J=json.loads(ler('sprites.json')); an=an if an in J['anims'] else list(J['anims'])[0]; a=J['anims'][an]; b=ler(an+'.webp') or ler(an+'.png'); im=Image.open(io.BytesIO(b)).convert('RGBA'); n=a['n']; i=DI.index(d)*n
    r=a.get('recortes')
    if r is None and isinstance(J.get('recortes'),dict): r=J['recortes'].get(an)
    if r: x=r[i]; c=im.crop((x[0],x[1],x[0]+x[2],x[1]+x[3]))
    else:
        w,h=map(int,a['quadro']); y=DI.index(d); c=im.crop((0,y*h,w,y*h+h))
    bb=c.getchannel('A').point(lambda v:255 if v>8 else 0).getbbox(); return c.crop(bb) if bb else c, float(J.get('escala',1))
def tinta(im,t):
    if not t: return im
    r,g,b,a=im.split(); f=[min(3,float(x)) for x in t]; return Image.merge('RGBA',[c.point(lambda v,k=k:min(255,int(v*k))) for c,k in zip((r,g,b),f)]+[a])
def b64(im):
    o=io.BytesIO(); im.save(o,'WEBP',quality=86); return base64.b64encode(o.getvalue()).decode()
BASE={'zumbi':'gente enterrada há meses: pele cinza estourada, costelas de fora, tripas penduradas, maxilar solto e um pé que arrasta','goblin':'bicho corcunda de caverna, orelhas rasgadas e boca larga demais, cheia de dentes tortos','goblin_lanceiro':'da mesma espécie do goblin, com corpo de caçador','goblin_xama':'da mesma espécie do goblin, com penas e corpo de feiticeiro','rei_goblin':'da mesma espécie do goblin, o maior e mais gordo','orc':'corpo de javali: sem pescoço, ombros enormes, presas de baixo e ferro pregado na carne','orc_xama':'velho tatuado, com totem e corpo de javali','troll':'troll da mata, coberto de casca e musgo','troll_caverna':'troll cego de caverna, com a boca em pé','troll_pedras':'rochedo vivo, com blocos nascendo do corpo','yeti':'macaco gigante peludo','ciclope':'brutamontes de um olho e porrete com carne','gigante':'gigante barbudo com crânios no cinto','gigante_musgoso':'gigante tomado pela mata','minotauro':'touro de pé, com argola, cascos e machado','demonio':'demônio de asas rasgadas, chifres e cascos','esqueleto':'ossada inteira com fiapos de carne seca','esqueleto_arqueiro':'ossada com arco','esqueleto_guerreiro':'ossada com elmo, espada e escudo','lich':'rei morto de manto, com coroa fundida no crânio e cajado','cavaleiro':'armadura vazia que anda sozinha','fantasma':'mortalha com cabelo ao vento','cultista':'gente que virou monstro: fanático','mago_negro':'gente que virou monstro: feiticeiro','druida':'druida corrompido, com crânio de cervo e galhada','bandido':'carrasco com saco de estopa costurado na cabeça','bandido_novato':'ladrão de estrada','capitao':'capitão pirata','lobo':'lobo descarnado de pelo grosso','lobo_chifre':'lobo com galhada de cervo','cao_infernal':'cão do inferno','urso':'urso de pesadelo','felino':'pantera de costelas à mostra','rato':'rato de praga','aranha':'aranha com rosto humano','cobra':'naja de espinhos','morcego':'morcego que abre a boca em quatro pétalas','lagarta':'verme de boca em anel','slime':'gosma digerindo um aventureiro','slime_magma':'crosta de pedra com lava','slime_rei':'montanha de crânios coroada','golem':'blocos lavrados e lascados empilhados','golem_lava':'blocos de pedra com magma por dentro','gargula':'estátua de pedra que não devia andar','tribal':'máscara tribal viva','boneco':'boneco de treino','dragao':'dragão de quatro patas, pescoço de serpente e asas de couro rasgado'}
def difere(t):
    if t not in var: return ''
    c=var[t][1]; o=[]
    for k,n in (('espinhos(','espinhos'),('gelo(','gelo no corpo'),('cristais(','cristais'),('rodas(m, ','engrenagens'),('coroa(','coroa'),('chifres(','chifres'),('correntes(','correntes'),('arma(','arma própria'),('veia=','veias acesas'),('alfa=','corpo de fantasma'),('forma(','proporções próprias')):
        if k in c and 'rodas(m, 0)' not in c[c.find(k):c.find(k)+12]: o.append(n)
    return ', '.join(o)
cards=[]; falt=[]; jpg=[]
for t,i in new.items():
    if t in pend: falt.append(i['name']); continue
    b=var[t][0] if t in var else i['sprite'].split('/')[-2]; pn=t if t in var else b
    dn=S+'monh/'+pn+'/'
    if not os.path.exists(dn+'sprites.json'): dn=R+'godot/assets/monstros/'+pn+'/'
    if not os.path.exists(dn+'sprites.json'): falt.append(i['name']+'?'); continue
    def ln(f,dn=dn):
        try: return open(dn+f,'rb').read()
        except OSError: return None
    nn,en=quadro(ln)
    pa,oi='',None
    if t in old and old[t].get('sprite'):
        pa=old[t]['sprite'].replace('res://','godot/').rsplit('/',1)[0]+'/'; oi,eo=quadro(lambda f:git(pa+f)); oi=tinta(oi,(old[t].get('colors') or {}).get('tinta'))
    k=2.6; f=lambda im,e:im.resize((max(1,int(im.width*e*k)),max(1,int(im.height*e*k))),Image.BICUBIC)
    a,bm=f(oi,eo) if oi else Image.new('RGBA',(8,8)),f(nn,en); m=max(a.height,bm.height,a.width,bm.width); 
    if m>330: q=330/m; a=a.resize((int(a.width*q),int(a.height*q)),Image.LANCZOS); bm=bm.resize((int(bm.width*q),int(bm.height*q)),Image.LANCZOS)
    cards.append((b,t,i['name'],i.get('nivel',0),a,bm,pa.split('/')[-2] if pa else '',difere(t)))
ordem=list(BASE); cards.sort(key=lambda c:(ordem.index(c[0]) if c[0] in ordem else 99,c[1] in var,c[3]))
print(len(cards),'prontos; faltam',len(falt)); json.dump(falt,open(S+'falt.json','w',encoding='utf8'),ensure_ascii=False)
from collections import Counter
usos=Counter(c[6] for c in cards)
h=['<!doctype html><html lang="pt-BR"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Monstros do Arson: antes e depois</title><style>body{margin:0;background:#2e2c29;color:#e6e0d6;font:16px/1.5 system-ui,sans-serif}main{max-width:1500px;margin:auto;padding:24px 16px}h1{font-size:28px;margin:0 0 8px}h2{font-size:20px;margin:36px 0 2px;text-transform:capitalize}p{max-width:75ch;margin:4px 0 12px;color:#bdb5a8}.g{display:grid;grid-template-columns:repeat(auto-fill,minmax(min(100%%,440px),1fr));gap:14px}.c{background:#46443f;border-radius:8px;padding:12px}.c b{font-size:17px;color:#fff}.d{display:grid;grid-template-columns:1fr 1fr;gap:8px;align-items:end;margin:8px 0}.d figure{margin:0;text-align:center}.d img{max-width:100%%;height:auto}figcaption,.n{font-size:14px;color:#cdc5b8}</style><main><h1>Monstros do Arson: antes e depois</h1><p>%d monstros já refeitos, na mesma posição e no mesmo aumento dos dois lados. Faltam %d, que ainda estão na fila de desenho.</p><p>Sobre as referências: não usei foto nem imagem de outro jogo. Cada corpo foi modelado do zero a partir da ideia escrita abaixo do nome do grupo, no clima sombrio que você pediu.</p>'%(len(cards),len(falt))]; g=None
for b,t,n,nv,a,bm,ant,dif in cards:
    if b!=g:
        if g: h.append('</div>')
        g=b; h.append('<h2>%s</h2><p>Ideia: %s.</p><div class="g">'%(b.replace('_',' '),BASE.get(b,'')))
    rep=' (corpo usado por %d monstros)'%usos[ant] if usos[ant]>1 else ''
    h.append('<div class="c"><b>%s</b><div class="d"><figure><img loading="lazy" alt="antes" width="%d" height="%d" src="data:image/webp;base64,%s"><figcaption>Antes%s</figcaption></figure><figure><img loading="lazy" alt="depois" width="%d" height="%d" src="data:image/webp;base64,%s"><figcaption>Depois</figcaption></figure></div>%s</div>'%(n,a.width,a.height,b64(a),rep,bm.width,bm.height,b64(bm),'<div class="n">Só dele: %s</div>'%dif if dif else ''))
h.append('</div><h2>Ainda na fila</h2><p>%s</p></main></html>'%', '.join(falt)); open(OUT+'monstros-antes-e-depois.html','w',encoding='utf8').write('\n'.join(h))
from PIL import ImageDraw,ImageFont
F=ImageFont.truetype('C:/Windows/Fonts/segoeuib.ttf',20); f2=ImageFont.truetype('C:/Windows/Fonts/segoeui.ttf',15); W,H,C,L=470,290,4,7
for pg in range(0,len(cards),C*L):
    P=cards[pg:pg+C*L]; o=Image.new('RGB',(W*C,H*((len(P)+C-1)//C)),(70,68,64)); D=ImageDraw.Draw(o)
    for k,c in enumerate(P):
        x,y=k%C*W,k//C*H; D.rectangle((x,y,x+W-2,y+H-2),outline=(40,38,35),width=3); D.text((x+12,y+8),c[2],font=F,fill='white'); D.text((x+90,y+H-26),'antes',font=f2,fill=(205,197,184)); D.text((x+325,y+H-26),'depois',font=f2,fill=(205,197,184))
        q=min(1,222/max(c[4].width,c[5].width),218/max(c[4].height,c[5].height))
        for e,im in enumerate((c[4],c[5])): im=im.resize((max(1,int(im.width*q)),max(1,int(im.height*q))),Image.LANCZOS); o.paste(im,(x+W//4+e*W//2-im.width//2,y+H-32-im.height),im)
    o.save(OUT+'monstros-%d.jpg'%(pg//(C*L)+1),quality=90)
