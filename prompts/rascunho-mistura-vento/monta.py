# rodar na raiz do repositório: junta as bibliotecas aprovadas de Vento e Raio com as cenas novas
import io, re, base64
S = 'prompts/rascunho-mistura-vento/'
ler = lambda f: io.open(f, encoding='utf-8').read().replace('\r\n', '\n')
r = ler('prompts/previa-raio-isometrico.html'); v = ler('prompts/previa-vento-isometrico.html')
a = v.index('<script id="ventolib"'); vento = v[a:v.index('</script>', a) + 9]
vento = vento.replace('void ambiente(', 'void ceuVento(').replace('void brilho(', 'void brilhoVento(')
c0 = r.index('<!-- 1 · Chain'); c1 = r.index('<script>\nconst cv=')
cabeca, cauda = r[:c0], r[c1:]
cabeca = re.sub(r'<title>.*?</title>', '<title>Vento + Raio em isométrico 2.5D</title>', cabeca)
velho = "document.getElementById('raiolib').textContent"; assert velho in cauda
cauda = cauda.replace(velho, velho + "+document.getElementById('ventolib').textContent+document.getElementById('tempestadelib').textContent")
extra = ''
for un, arq in ((4, 'nuvem'), (5, 'funil'), (6, 'broca'), (7, 'detritos')):
    b64 = base64.b64encode(open(S + arq + '.webp', 'rb').read()).decode()
    extra += ("{ const tx=gl.createTexture(),img=new Image();"
              "img.onload=()=>{gl.activeTexture(gl.TEXTURE%d);gl.bindTexture(gl.TEXTURE_2D,tx);"
              "[gl.TEXTURE_WRAP_S,gl.TEXTURE_WRAP_T].forEach(k=>gl.texParameteri(gl.TEXTURE_2D,k,gl.CLAMP_TO_EDGE));"
              "[gl.TEXTURE_MIN_FILTER,gl.TEXTURE_MAG_FILTER].forEach(k=>gl.texParameteri(gl.TEXTURE_2D,k,gl.LINEAR));"
              "gl.texImage2D(gl.TEXTURE_2D,0,gl.RGBA,gl.RGBA,gl.UNSIGNED_BYTE,img);"
              "gl.activeTexture(gl.TEXTURE0);desenhar()};img.src='data:image/webp;base64,%s'; }\n") % (un, b64)
p0 = cauda.index('gl.bindBuffer(gl.ARRAY_BUFFER'); cauda = cauda[:p0] + extra + cauda[p0:]
p1 = cauda.index("c.uR=gl.getUniformLocation")
us = ''.join("gl.uniform1i(gl.getUniformLocation(c.prog,'%s'),%d);" % x for x in (('uNuvem', 4), ('uFunil', 5), ('uBroca', 6), ('uDetrito', 7)))
cauda = cauda[:p1] + us + "\n  " + cauda[p1:]
io.open('prompts/previa-vento-mistura-isometrico.html', 'w', encoding='utf-8', newline='\n').write(cabeca + vento + '\n\n' + ler(S + 'cenas.html') + '\n' + cauda)
print('ok')
