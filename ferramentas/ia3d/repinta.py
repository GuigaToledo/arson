# repinta.py nome [forca] : o gerador do desenho repinta costas e lados do 3D com o mesmo nível de detalhe (img2img)
import sys,subprocess,os,time
from PIL import Image
import desenhos as De
from leve import roda
n=sys.argv[1]; so_texto='--texto' in sys.argv; sys.argv=[x for x in sys.argv if x!='--texto']; f=sys.argv[2] if len(sys.argv)>2 else '0.55'; d=f'm3d/{n}/'; corpo=De.D[n]; i=corpo.find('single '); j=corpo.find(' Standing'); j=j if j>0 else len(corpo); quem=corpo[i+7:j].rstrip('. ')
V={'costas':'Full body back view, seen from behind and slightly above, of a single %s. The back of the head, the back, the back of the legs.','esq':'Full body side profile view of a single %s.','dir':'Full body side profile view of a single %s.'}
import costas_txt as Ct
V['ba']=V['bb']='Full body rear three-quarter view from slightly above of a single %s.'
so=sys.argv[3].split(',') if len(sys.argv)>3 else ['costas','esq','dir']
import re
def de_costas(q):      # nas costas, qualquer palavra de rosto ou peito faz o gerador pintar uma cara na nuca
    fora=re.compile(r"face|eye|grin|fang|tusk|nose|nostril|mouth|snout|teeth|tooth|brow|beard|jaw|chest|belly|snarl|lip|scowl|frown|tongue|cheek|smile|stare|gaze|glare|expression|muzzle|necklace|pendant|buckle|skull mask|mask",re.I); p=[x.strip() for x in q.split(',')]; k=[p[0]]+[x for x in p[1:] if not fora.search(x)]; k[0]=re.split(r"\bwith\b",k[0])[0].strip() if fora.search(k[0]) else k[0]; return ', '.join(k)
V['costas']='Rear view photo of a figure facing away from the camera, only its back is visible: %s. The back of the head is plain hair or skin, then the bare neck, shoulder blades, spine, back of the arms, back of the legs and heels.'
E3=De.E2.replace('sharply defined face, ','')
for v,t in V.items():
    if v not in so: continue
    if so_texto: print(n,v,(t%(Ct.C[n] if v in ('ba','bb') else de_costas(quem) if v=='costas' else quem))[:420]); continue
    t0=time.time(); s=d+f'r_{v}.png'; a=Image.open(d+f'v_{v}.png').convert('RGBA'); o=Image.new('RGB',a.size,(178,178,178)); o.paste(a,(0,0),a); o.save(d+f'e_{v}.png')
    if os.path.exists(s): os.replace(s,d+f'r_{v}_antes.png')
    r=roda([os.path.abspath('zimage/prog/sd-cli.exe'),'--diffusion-model','zimage/zimage.gguf','--llm','zimage/qwen.gguf','--vae','zimage/vae.safetensors','-p',(t%(Ct.C[n] if v in ('ba','bb') else de_costas(quem) if v=='costas' else Ct.L.get(n,quem)))+(E3 if v in ('costas','ba','bb') else De.E2),'-i',d+f'e_{v}.png','--strength',f,'-o',s,'--steps','10','--cfg-scale','1.0','-W','1024','-H','1024','-s','7','--offload-to-cpu','--diffusion-fa','--vae-tiling']); print(v,'ok' if os.path.exists(s) else 'FALHOU '+r[-1200:],'%ds'%(time.time()-t0),flush=True)
    if not os.path.exists(s): sys.exit(1)
