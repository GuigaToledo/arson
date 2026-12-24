# rodar na raiz do repositório: python prompts/rascunho-necro-magias2/monta.py -> prompts/previa-necro-magias2-isometrico.html
# usa o motor e as peças de rascunho-necro-magias (níveis 8 a 36), com outras cenas, seis folhas novas e modos novos de desenho
import io, re, json, base64, runpy, builtins
A = 'prompts/rascunho-necro-magias/'; R = 'prompts/rascunho-necro-magias2/'; SAI = 'prompts/previa-necro-magias2-isometrico.html'
ler = lambda f: io.open(f, encoding='utf-8').read().replace('\r\n', '\n')
b64 = lambda f: 'data:image/webp;base64,' + base64.b64encode(open(f, 'rb').read()).decode()
h = ler('prompts/previa-necro-magias-isometrico.html')
def troca(a, b):
    global h
    assert h.count(a) == 1, (h.count(a), a[:80]); h = h.replace(a, b)
troca('magias do nível 8 ao 36</title>', 'magias do nível 40 ao 68</title>')
novas = ','.join('"%s":"%s"' % (n, b64(R + 'pecas/%s.webp' % n)) for n in ('corvo', 'praga', 'casulo', 'caco', 'elo', 'costela')); troca('const IMG={', 'const IMG={' + novas + ',')
i = h.index('const CENAS=['); f = h.index('function monta(){', i); h = h[:i] + ler(R + 'cenas.js') + h[f:]
troca("  vec4 o=vec4(0.); float fora=1.;", ler(R + 'extra.glsl') + "  vec4 o=vec4(0.); float fora=1.;")
# fita: aceita uma lista de pontos e a textura da corrente
troca("const v=[],N=36,", "const v=[],N=o.P?o.P.length-1:36,"); troca(",p=[];for(let i=0;i<=N;i++){const u=i/N,e=Math.sin(u*3.1416)", ",p=o.P||[];if(!o.P)for(let i=0;i<=N;i++){const u=i/N,e=Math.sin(u*3.1416)")
troca("gl.uniform1f(F.u('uQt'),o.q);", "gl.uniform1f(F.u('uQt'),o.q);{let c=0;if(o.elo){for(let i=0;i<N;i++)c+=Math.hypot(p[i+1][0]-p[i][0],p[i+1][1]-p[i][1]);c=Math.max(1,Math.round(c/(o.larg*5)));gl.bindTexture(gl.TEXTURE_2D,TX.elo.t)}gl.uniform1f(F.u('uElo'),c)}")
troca("varying vec2 vU; uniform float uA,uB,uS,uQt;\nvoid main(){", "varying vec2 vU; uniform float uA,uB,uS,uQt,uElo; uniform sampler2D uTex;\nvoid main(){ if(uElo>.5){ if(vU.x>uQt) discard; vec4 c=texture2D(uTex,vec2(fract(vU.x*uElo),vU.y)); float p=uB<0.?0.:exp(-pow((vU.x-uB)*7.,2.)); vec3 k=c.rgb+vec3(.10,.02,.22)*c.a*(.20+.30*noise(vec2(vU.x*9.-T*3.,uS)))+vec3(.75,.42,1.)*p*c.a*1.6; float ha=exp(-pow((vU.y-.5)*3.4,2.))*p*.8*smoothstep(0.,.25,vU.y)*smoothstep(1.,.75,vU.y); gl_FragColor=vec4(k*c.a+vec3(.42,.10,.95)*ha*(1.-c.a),c.a)*uA; return; }")
troca("function monta(){", "const bolaR=(L,x,y,u)=>{};\nfunction monta(){")
io.open(SAI, 'w', encoding='utf-8', newline='\n').write(h); print('ok', len(h) // 1024, 'KB')
