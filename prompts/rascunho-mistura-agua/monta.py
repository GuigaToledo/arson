import io, re, base64
S = 'prompts/rascunho-mistura-agua/'
ler = lambda f: io.open(f, encoding='utf-8').read().replace('\r\n', '\n')
g = ler('prompts/previa-gelo-isometrico.html')
ag = ler('prompts/previa-agua-isometrico.html')
a = ag.index('<script id="agualib"'); b = ag.index('</script>', a) + 9
agualib = ag[a:b].replace('void ambiente(', 'void ceuAgua(')
v = '-smoothstep(1.,1.2,abs(x));'; assert v in agualib
agualib = agualib.replace(v, '-smoothstep(.95,1.2,abs(x))*3.;')   # sem corte reto na ponta da coroa
agualib = re.sub(r'void brilho\(inout vec3 col,vec2 p,vec2 c,float f\)\{.*?\n\}\n', '', agualib, flags=re.S)

c0 = g.index('<!-- 1 · Estilhaço'); c1 = g.index('<script>\nconst cv=')
cabeca, cauda = g[:c0], g[c1:]
cabeca = re.sub(r'<title>.*?</title>', '<title>Água + Gelo em isométrico 2.5D</title>', cabeca)
cabeca = cabeca.replace('Magias de Gelo em isométrico 2.5D', 'Misturas de Água (Água + Gelo) em isométrico 2.5D')
# a água entra depois da lib do gelo, na mesma ordem em que o shader é montado
velho = "document.getElementById('gelolib').textContent;"
assert velho in cauda
cauda = cauda.replace(velho, "document.getElementById('gelolib').textContent+document.getElementById('agualib').textContent+document.getElementById('gelo3dlib').textContent;")
extra = ''
for unid, arq in ((4, 'tromba_atlas'), (5, 'granizo'), (6, 'lanca'), (7, 'cristais')):
    b64 = base64.b64encode(open(S + arq + '.webp', 'rb').read()).decode()
    extra += ("{ const tx=gl.createTexture(),img=new Image();"
              "img.onload=()=>{gl.activeTexture(gl.TEXTURE%d);gl.bindTexture(gl.TEXTURE_2D,tx);"
              "[gl.TEXTURE_WRAP_S,gl.TEXTURE_WRAP_T].forEach(k=>gl.texParameteri(gl.TEXTURE_2D,k,gl.CLAMP_TO_EDGE));"
              "gl.texImage2D(gl.TEXTURE_2D,0,gl.RGBA,gl.RGBA,gl.UNSIGNED_BYTE,img);gl.generateMipmap(gl.TEXTURE_2D);"
              "gl.texParameteri(gl.TEXTURE_2D,gl.TEXTURE_MIN_FILTER,gl.LINEAR_MIPMAP_LINEAR);"
              "gl.activeTexture(gl.TEXTURE0);desenhar()};img.src='data:image/webp;base64,%s'; }\n") % (unid, b64)
p0 = cauda.index('gl.bindBuffer(gl.ARRAY_BUFFER')
cauda = cauda[:p0] + extra + cauda[p0:]
p1 = cauda.index("c.uR=gl.getUniformLocation")
cauda = cauda[:p1] + "gl.uniform1i(gl.getUniformLocation(c.prog,'uTromba'),4);gl.uniform1i(gl.getUniformLocation(c.prog,'uPedra'),5);gl.uniform1i(gl.getUniformLocation(c.prog,'uLanca'),6);gl.uniform1i(gl.getUniformLocation(c.prog,'uBroto'),7);\n  " + cauda[p1:]
io.open('prompts/previa-agua-mistura-isometrico.html', 'w', encoding='utf-8', newline='\n').write(cabeca + agualib + '\n\n' + ler(S + 'cenas.html') + '\n' + cauda)
print('ok')
