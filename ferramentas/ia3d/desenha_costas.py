# desenha_costas.py nome [forca] [semente] : desenho PRÓPRIO das costas (mesmo gerador e padrão da frente), na silhueta do modelo -> desenhos/<nome>_costas.png. A base só dá contorno e cor de cada região
import sys,os,time
from PIL import Image,ImageFilter
import desenhos as De, costas_txt as Ct
from leve import roda
n=sys.argv[1]; f=sys.argv[2] if len(sys.argv)>2 else '0.82'; se=sys.argv[3] if len(sys.argv)>3 else '7'; d=f'm3d/{n}/'; a=Image.open(d+'v_atras.png').convert('RGBA'); m=a.split()[3]
o=Image.new('RGB',a.size,(200,200,200)); liso=a.convert('RGBa').filter(ImageFilter.GaussianBlur(13)).convert('RGBA').convert('RGB'); o.paste(liso,(0,0),m); o.save(d+'e_atras.png'); B=d+'base_costas.png'; os.path.exists(B) and Image.open(B).save(d+'e_atras.png');   # base_costas.png (opcional) = base feita à mão, para acabamento com força baixa
s=f'desenhos/{n}_costas.png'; t0=time.time()
if os.path.exists(s): os.replace(s,f'desenhos/{n}_costas_antes.png')
r=roda([os.path.abspath('zimage/prog/sd-cli.exe'),'--diffusion-model','zimage/zimage.gguf','--llm','zimage/qwen.gguf','--vae','zimage/vae.safetensors','-p',Ct.A.format(Ct.C[n])+De.E2.replace(' sharply defined face,',''),'-i',d+'e_atras.png','--strength',f,'-o',s,'--steps','10','--cfg-scale','1.0','-W','1024','-H','1024','-s',se,'--offload-to-cpu','--diffusion-fa','--vae-tiling'])
print(n,'costas','ok' if os.path.exists(s) else 'FALHOU '+r[-1200:],'%ds'%(time.time()-t0),flush=True); sys.exit(0 if os.path.exists(s) else 1)
