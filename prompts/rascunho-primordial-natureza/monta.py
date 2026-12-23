# rodar na raiz do repositório: bibliotecas aprovadas de Vento e Raio + peças e cenas das primordiais de Natureza
import io, re, base64
S = 'prompts/rascunho-primordial-natureza/'; SAI = 'prompts/previa-primordial-natureza-isometrico.html'
ler = lambda f: io.open(f, encoding='utf-8').read().replace('\r\n', '\n')
h = ler('prompts/previa-vento-mistura-isometrico.html')
c0 = h.index('</script>', h.index('<script id="ventolib"')) + 9; c1 = h.index('<script>\nconst cv=')
cabeca, cauda = re.sub(r'<title>.*?</title>', '<title>Arson · Primordiais de Natureza em isométrico 2.5D</title>', h[:c0]), h[c1:]
cauda, n = re.subn(r"\{ const tx=[^\n]*?img\.onload=\(\)=>\{gl\.activeTexture\(gl\.TEXTURE\d\)[^\n]*\n", '', cauda); assert n == 4      # nuvem, funil, broca e detritos da mistura não são usados
a = "document.getElementById('tempestadelib')"; assert a in cauda; cauda = cauda.replace(a, "document.getElementById('primlib')")
cauda, n = re.subn(r"(gl\.uniform1i\(gl\.getUniformLocation\(c\.prog,'(uNuvem|uFunil|uBroca|uDetrito)'\),\d\);)+", 'UNIFORMES', cauda); assert n == 1
extra = us = ''
for un, (nome, arq) in enumerate((('uPlaA', 'planetaa'), ('uPlaB', 'planetab'), ('uPed', 'pedras'), ('uCol', 'colunas'), ('uArv', 'arvore'), ('uGar', 'garra'), ('uRai', 'raizes'), ('uTar', 'tartaruga'), ('uVes', 'veste'), ('uGente', 'gente')), 4):
    b64 = base64.b64encode(open(S + arq + '.webp', 'rb').read()).decode()
    extra += ("{ const tx=gl.createTexture(),img=new Image();img.onload=()=>{gl.activeTexture(gl.TEXTURE%d);gl.bindTexture(gl.TEXTURE_2D,tx);"
              "[gl.TEXTURE_WRAP_S,gl.TEXTURE_WRAP_T].forEach(k=>gl.texParameteri(gl.TEXTURE_2D,k,gl.CLAMP_TO_EDGE));[gl.TEXTURE_MIN_FILTER,gl.TEXTURE_MAG_FILTER].forEach(k=>gl.texParameteri(gl.TEXTURE_2D,k,gl.LINEAR));"
              "gl.pixelStorei(gl.UNPACK_PREMULTIPLY_ALPHA_WEBGL,true);gl.texImage2D(gl.TEXTURE_2D,0,gl.RGBA,gl.RGBA,gl.UNSIGNED_BYTE,img);gl.pixelStorei(gl.UNPACK_PREMULTIPLY_ALPHA_WEBGL,false);"
              "gl.activeTexture(gl.TEXTURE0);desenhar()};img.src='data:image/webp;base64,%s'; }\n") % (un, b64)
    us += "gl.uniform1i(gl.getUniformLocation(c.prog,'%s'),%d);" % (nome, un)
cauda = cauda.replace('UNIFORMES', us)
h0 = 'float hash(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}'; assert h0 in cabeca      # ruído sem sin(): não quebra em quadrados
cabeca = cabeca.replace(h0, 'float hash(vec2 p){vec3 q=fract(vec3(p.xyx)*.1031);q+=dot(q,q.yzx+33.33);return fract((q.x+q.y)*q.z);}', 1)
p0 = cauda.index('gl.bindBuffer(gl.ARRAY_BUFFER'); cauda = cauda[:p0] + extra + cauda[p0:]
io.open(SAI, 'w', encoding='utf-8', newline='\n').write(cabeca + '\n\n' + ler(S + 'cenas.html') + '\n' + cauda); print('ok', len(extra) // 1024, 'KB de imagens')
