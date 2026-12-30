# meia.py : grava pesos/<parte>_fp16 (os mesmos números já em meia precisão, como o gera.py usa) e confere igualdade. HD lê metade
import sys,os,shutil,torch,time
from safetensors import safe_open
from safetensors.torch import save_file
for p in sys.argv[1:]:
    t=time.time(); a=f'pesos/{p}'; b=f'pesos/{p}_fp16'; os.makedirs(b,exist_ok=True); f='diffusion_pytorch_model.safetensors'
    with open(f'{a}/{f}','rb') as h:
        while h.read(16<<20): pass
    print(p,'lido %.0fs'%(time.time()-t),flush=True); d={}
    with safe_open(f'{a}/{f}','pt') as s:
        m=s.metadata(); tipos=set()
        for k in s.keys(): x=s.get_tensor(k); tipos.add(str(x.dtype)); d[k]=x.half() if x.is_floating_point() else x.clone()
    save_file(d,f'{b}/{f}',m or {'format':'pt'})
    for n in os.listdir(a):
        if n.endswith('.json'): shutil.copy(f'{a}/{n}',b)
    with safe_open(f'{b}/{f}','pt') as s: ok=all(torch.equal(torch.nan_to_num(s.get_tensor(k)),torch.nan_to_num(d[k])) for k in d) and set(s.keys())==set(d)
    print(p,tipos,'iguais' if ok else 'DIFERENTE','%.2f GB'%(os.path.getsize(f'{b}/{f}')/1e9),'%.0fs'%(time.time()-t),flush=True)
