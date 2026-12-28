# roda um programa pesado e guarda o andamento em m3d/sd_log.txt; SO_CPU=<fios> usa só o processador, em prioridade mínima (não há modo leve da placa para o sd-cli)
import subprocess,os
LOG='m3d/sd_log.txt'
def roda(cmd):
    amb=dict(os.environ); cpu=bool(amb.get('SO_CPU'))
    if cpu: amb['GGML_VK_VISIBLE_DEVICES']=''; cmd=[x for x in cmd if x!='--offload-to-cpu']+['--backend','cpu','-t',amb['SO_CPU']]
    with open(LOG,'w') as f: subprocess.run(cmd,env=amb,creationflags=0x40 if cpu else 0,stdout=f,stderr=subprocess.STDOUT)
    return open(LOG,errors='replace').read()
