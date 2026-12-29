# usa o sd-server já aberto (18765): icones_mix.py saida.png semente força [base.png] "texto"   (força 0 = do zero)
import sys,json,base64,urllib.request,os,time,threading,psutil
s,sem,fo=sys.argv[1],int(sys.argv[2]),float(sys.argv[3]); base=sys.argv[4]; tx=sys.argv[5]; L=int(os.environ.get('LADO','768'))
q=[p for p in psutil.process_iter(['name']) if p.info['name']=='sd-server.exe'][0]; fim=False
def descansa():
    while not fim:
        if os.path.exists('leve'): q.suspend(); time.sleep(.5); q.resume()
        time.sleep(.5)
th=threading.Thread(target=descansa); th.start()
try:
    d=dict(prompt=tx,width=L,height=L,steps=9,cfg_scale=1.0,seed=sem,batch_size=1); u='txt2img'
    if fo>0: d.update(init_images=[base64.b64encode(open(base,'rb').read()).decode()],denoising_strength=fo); u='img2img'
    t=time.time(); j=json.load(urllib.request.urlopen(urllib.request.Request('http://127.0.0.1:18765/sdapi/v1/'+u,json.dumps(d).encode(),{'Content-Type':'application/json'}),timeout=900)); open(s,'wb').write(base64.b64decode(j['images'][0].split(',')[-1])); print(s,round(time.time()-t),'s',flush=True)
finally: fim=True; th.join()
