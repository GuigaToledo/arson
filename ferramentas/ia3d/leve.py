# roda um programa pesado e guarda o andamento em m3d/sd_log.txt; SO_CPU=<fios> usa só o processador, em prioridade mínima.
# modo leve: com o arquivo "leve" na pasta, prioridade mínima e o programa descansa metade do tempo (dá para ligar e desligar no meio)
import subprocess,os,time,psutil
LOG='m3d/sd_log.txt'
def roda(cmd):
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
                    try: time.sleep(.6)
                    finally: q.resume()
                    time.sleep(.5)
                else: time.sleep(.5)
            except psutil.NoSuchProcess: pass
    return open(LOG,errors='replace').read()
