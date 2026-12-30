# roda um programa pesado e guarda o andamento em m3d/sd_log.txt; SO_CPU=<fios> usa só o processador, em prioridade mínima.
# modo leve: com o arquivo "leve" na pasta, prioridade mínima e o programa descansa o resto do tempo (75 no arquivo = trabalha 75%) (dá para ligar e desligar no meio)
import subprocess,os,time,psutil
LOG='m3d/sd_log.txt'
def ritmo(pasta=''):   # o arquivo "leve" guarda a porcentagem da placa (vazio = 50; sem arquivo = 1.0)
    try: x=open(pasta+'leve').read().strip(); return min(1.,max(.1,float(x or 50)/100))
    except (OSError,ValueError): return 1. if not os.path.exists(pasta+'leve') else .5
def aquece(cmd):   # HD: lê os modelos de ponta a ponta antes (ficam na memória); aos pedaços o programa leva muitos minutos
    for x in cmd:
        if str(x).endswith(('.gguf','.safetensors')) and os.path.exists(x):
            with open(x,'rb') as h:
                while h.read(16<<20): pass
def roda(cmd):
    aquece(cmd); cmd=list(cmd)+(['--mmap'] if 'sd-cli' in str(cmd[0]) else [])   # sem --mmap o programa ignora a memória e lê do HD a 2 MB/s
    amb=dict(os.environ); cpu=bool(amb.get('SO_CPU'))
    if cpu: amb['GGML_VK_VISIBLE_DEVICES']=''; cmd=[x for x in cmd if x!='--offload-to-cpu']+['--backend','cpu','-t',amb['SO_CPU']]
    with open(LOG,'w') as f:
        p=subprocess.Popen(cmd,env=amb,creationflags=0x40 if cpu else 0,stdout=f,stderr=subprocess.STDOUT); q=psutil.Process(p.pid); baixa=cpu
        while p.poll() is None:
            leve=os.path.exists('leve') and not cpu
            try:
                if not cpu and leve!=baixa: q.nice(psutil.IDLE_PRIORITY_CLASS if leve else psutil.NORMAL_PRIORITY_CLASS); baixa=leve
                if leve:
                    q.suspend()
                    try: time.sleep(1.1*(1-ritmo()))
                    finally: q.resume()
                    time.sleep(1.1*ritmo())
                else: time.sleep(.5)
            except psutil.NoSuchProcess: pass
    return open(LOG,errors='replace').read()
