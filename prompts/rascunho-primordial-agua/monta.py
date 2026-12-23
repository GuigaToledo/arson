# rodar na raiz do repositório: bibliotecas aprovadas de Água e Gelo + peças e cenas das primordiais de Água
import io, re, base64
S = 'prompts/rascunho-primordial-agua/'; SAI = 'prompts/previa-primordial-agua-isometrico.html'
ler = lambda f: io.open(f, encoding='utf-8').read().replace('\r\n', '\n')
h = ler('prompts/previa-agua-mistura-isometrico.html'); cenas = ler(S + 'cenas.html')
i = cenas.index('<script class="cena" data-nome="3a'); j = cenas.index('</script>', i) + 9; d = cenas[i:j]      # Dízimo: segunda versão, com o alvo morrendo
cenas = cenas[:j] + '\n' + d.replace('3a · Dízimo (alvo vive)', '3b · Dízimo (alvo morre)').replace('MATA=0.', 'MATA=1.') + cenas[j:]
c0 = h.index('</script>', h.index('<script id="gelo3dlib"')) + 9; c1 = h.index('<script>\nconst cv=')
cabeca, cauda = re.sub(r'<title>.*?</title>', '<title>Arson · Primordiais de Água em isométrico 2.5D</title>', h[:c0]), h[c1:]
n0 = len(cauda); cauda = re.sub(r"\{ const tx=[^\n]*?img\.onload=\(\)=>\{gl\.activeTexture\(gl\.TEXTURE4\)[^\n]*\n", '', cauda); assert len(cauda) < n0      # a tromba congelada não é usada
v = "document.getElementById('gelo3dlib').textContent;"; assert v in cauda; cauda = cauda.replace(v, v[:-1] + "+document.getElementById('primlib').textContent;")
extra = us = ''
for un, (nome, arq) in enumerate((('uFecha', 'fecha'), ('uCoroa', 'coroa'), ('uJorro', 'jorro'), ('uCorac', 'coracao'), ('uCorr', 'corrente')), 8):
    b64 = base64.b64encode(open(S + arq + '.webp', 'rb').read()).decode()
    extra += ("{ const tx=gl.createTexture(),img=new Image();img.onload=()=>{gl.activeTexture(gl.TEXTURE%d);gl.bindTexture(gl.TEXTURE_2D,tx);"
              "[gl.TEXTURE_WRAP_S,gl.TEXTURE_WRAP_T].forEach(k=>gl.texParameteri(gl.TEXTURE_2D,k,gl.CLAMP_TO_EDGE));[gl.TEXTURE_MIN_FILTER,gl.TEXTURE_MAG_FILTER].forEach(k=>gl.texParameteri(gl.TEXTURE_2D,k,gl.LINEAR));"
              "gl.pixelStorei(gl.UNPACK_PREMULTIPLY_ALPHA_WEBGL,true);gl.texImage2D(gl.TEXTURE_2D,0,gl.RGBA,gl.RGBA,gl.UNSIGNED_BYTE,img);gl.pixelStorei(gl.UNPACK_PREMULTIPLY_ALPHA_WEBGL,false);"
              "gl.activeTexture(gl.TEXTURE0);desenhar()};img.src='data:image/webp;base64,%s'; }\n") % (un, b64)
    us += "gl.uniform1i(gl.getUniformLocation(c.prog,'%s'),%d);" % (nome, un)
a = "gl.uniform1i(gl.getUniformLocation(c.prog,'uTromba'),4);"; assert a in cauda; cauda = cauda.replace(a, us)
a = "b.onclick=()=>escolher(i);"; assert a in cauda; cauda = cauda.replace(a, "b.onclick=()=>abrir(i);")      # a primeira abertura de cada magia compila o desenho: avisa
cabeca = cabeca.replace('<div id="menu">', '<div id="aviso" style="position:fixed;inset:0;display:none;place-items:center;background:#07060ccc;font-size:20px">Preparando a magia…</div>\n<div id="menu">')
cauda = cauda.replace('escolher(0);requestAnimationFrame(quadro);', "function abrir(i){const a=document.getElementById('aviso');if(cenas[i].prog)return escolher(i);a.style.display='grid';setTimeout(()=>{escolher(i);desenhar();gl.finish();a.style.display='none';ant=null},60)}\nabrir(0);requestAnimationFrame(function espera(ms){cenas[atual].prog?quadro(ms):requestAnimationFrame(espera)});")
assert 'function abrir' in cauda
h0 = 'float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}'; assert h0 in cabeca      # ruído sem sin(): não quebra em quadrados
cabeca = cabeca.replace(h0, 'float hash(vec2 p){vec3 q=fract(vec3(p.xyx)*.1031);q+=dot(q,q.yzx+33.33);return fract((q.x+q.y)*q.z);}', 1)
p0 = cauda.index('gl.bindBuffer(gl.ARRAY_BUFFER'); cauda = cauda[:p0] + extra + cauda[p0:]
io.open(SAI, 'w', encoding='utf-8', newline='\n').write(cabeca + '\n\n' + cenas + '\n' + cauda); print('ok', len(extra) // 1024, 'KB de imagens')
