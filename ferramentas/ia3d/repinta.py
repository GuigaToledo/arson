# repinta.py nome [forca] : o gerador do desenho repinta costas e lados do 3D com o mesmo nível de detalhe (img2img)
import sys,subprocess,os,time
from PIL import Image
import desenhos as De
n=sys.argv[1]; f=sys.argv[2] if len(sys.argv)>2 else '0.55'; d=f'm3d/{n}/'; corpo=De.D[n]; i=corpo.find('single '); j=corpo.find(' Standing'); j=j if j>0 else len(corpo); quem=corpo[i+7:j].rstrip('. ')
V={'costas':'Full body back view, seen from behind and slightly above, of a single %s. The back of the head, the back, the back of the legs.','esq':'Full body side profile view of a single %s.','dir':'Full body side profile view of a single %s.'}
so=sys.argv[3].split(',') if len(sys.argv)>3 else list(V)
for v,t in V.items():
    if v not in so: continue
    t0=time.time(); s=d+f'r_{v}.png'; a=Image.open(d+f'v_{v}.png').convert('RGBA'); o=Image.new('RGB',a.size,(178,178,178)); o.paste(a,(0,0),a); o.save(d+f'e_{v}.png')
    if os.path.exists(s): os.replace(s,d+f'r_{v}_antes.png')
    r=subprocess.run([os.path.abspath('zimage/prog/sd-cli.exe'),'--diffusion-model','zimage/zimage.gguf','--llm','zimage/qwen.gguf','--vae','zimage/vae.safetensors','-p',(t%quem)+De.E2,'-i',d+f'e_{v}.png','--strength',f,'-o',s,'--steps','10','--cfg-scale','1.0','-W','1024','-H','1024','-s','7','--offload-to-cpu','--diffusion-fa','--vae-tiling'],capture_output=True,text=True,errors='replace'); print(v,'ok' if os.path.exists(s) else 'FALHOU '+(r.stdout+r.stderr)[-1200:],'%ds'%(time.time()-t0),flush=True)
    if not os.path.exists(s): sys.exit(1)
