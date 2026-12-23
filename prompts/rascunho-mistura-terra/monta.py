# rodar na raiz do repositório: junta as bibliotecas aprovadas de Terra e Natureza com as cenas novas
import io, re, base64
S = 'prompts/rascunho-mistura-terra/'
ler = lambda f: io.open(f, encoding='utf-8').read().replace('\r\n', '\n')
h = ler('prompts/previa-terra-isometrico.html'); n = ler('prompts/previa-natureza-isometrico.html')
def bloco(s, id_):
    a = s.index('<script id="%s"' % id_); return s[a:s.index('</script>', a) + 9]
terra, nat = bloco(h, 'terralib'), bloco(n, 'natlib')
def troca(s, a, b):
    assert a in s, a; return s.replace(a, b)
terra = troca(terra, 'f.rgb*vec3(.98,.74,.48)', 'mix(f.rgb*vec3(.80,.76,.68),vec3(dot(f.rgb,vec3(.42,.42,.2)))*vec3(1.15,1.18,1.12),CINZA)').replace('uniform sampler2D uPedra;', 'uniform sampler2D uPedra; float CINZA=0.;', 1)          # pedra cinza-terrosa, combinando com a ponta da raiz
nat = troca(nat, 'c_+=vec3(.5,.09,.01)*smoothstep(.55,.3,d)*.45;', '')   # cova escura, sem brasa
nat = troca(nat, 'if(d>.9&&d<2.2&&h>.72){', 'if(frente<.5&&d>.9&&d<2.2&&h>.72){')   # torrões não passam na frente do tronco
fun = lambda s: set(re.findall(r'^(?:void|float|vec[234]|mat2) (\w+)\(', s, re.M))
for x in sorted(fun(terra) & fun(nat)):          # nomes repetidos: a versão de Natureza ganha um N no fim
    nat = re.sub(r'\b%s\(' % x, x + 'N(', nat)
c0 = h.index('<script class="cena"'); c0 = min(c0, h.index('<script id="terralib"')); c1 = h.index('<script>\nconst cv=')
cabeca, cauda = h[:c0], h[c1:]
k = cauda.index('// folha de rochas em cel'); r = cauda[k:]; g_ = 'gl.texImage2D(gl.TEXTURE_2D,0,gl.RGBA,gl.RGBA,gl.UNSIGNED_BYTE,im);'; assert g_ in r   # rochas pequenas na tela: folha reduzida tira o pontilhado
cauda = cauda[:k] + r.replace(g_, "const mn=document.createElement('canvas');mn.width=mn.height=256;const mg=mn.getContext('2d');mg.imageSmoothingQuality='high';mg.drawImage(im,0,0,256,256);" + g_.replace(',im)', ',mn)'), 1)
cabeca = re.sub(r'<title>.*?</title>', '<title>Terra + Natureza em isométrico 2.5D</title>', cabeca)
velho = "document.getElementById('terralib').textContent"; assert velho in cauda
cauda = cauda.replace(velho, velho + "+document.getElementById('natlib').textContent+document.getElementById('florestalib').textContent")
a = cauda.index("{ const tx=gl.createTexture();gl.activeTexture(gl.TEXTURE4)"); b = cauda.index("const base=document"); cauda = cauda[:a] + cauda[b:]   # espada e punho não são usados
extra = ''
for un, arq, tipo in ((4, 'godot/assets/vf/magia/natureza_flores.png', 'png'), (5, S + 'raiz.webp', 'webp'), (6, S + 'arvore0.webp', 'webp'), (7, S + 'arvore1.webp', 'webp')):
    b64 = base64.b64encode(open(arq, 'rb').read()).decode()
    extra += ("{ const tx=gl.createTexture(),img=new Image();"
              "img.onload=()=>{gl.activeTexture(gl.TEXTURE%d);gl.bindTexture(gl.TEXTURE_2D,tx);"
              "[gl.TEXTURE_WRAP_S,gl.TEXTURE_WRAP_T].forEach(k=>gl.texParameteri(gl.TEXTURE_2D,k,gl.CLAMP_TO_EDGE));"
              "[gl.TEXTURE_MIN_FILTER,gl.TEXTURE_MAG_FILTER].forEach(k=>gl.texParameteri(gl.TEXTURE_2D,k,gl.LINEAR));"
              "gl.pixelStorei(gl.UNPACK_PREMULTIPLY_ALPHA_WEBGL,true);gl.texImage2D(gl.TEXTURE_2D,0,gl.RGBA,gl.RGBA,gl.UNSIGNED_BYTE,img);gl.pixelStorei(gl.UNPACK_PREMULTIPLY_ALPHA_WEBGL,false);"
              "gl.activeTexture(gl.TEXTURE0);desenhar()};img.src='data:image/%s;base64,%s'; }\n") % (un, tipo, b64)
cauda = cauda.replace("const base=document", extra + "const base=document", 1)
p1 = cauda.index("c.uR=gl.getUniformLocation")
us = ''.join("gl.uniform1i(gl.getUniformLocation(c.prog,'%s'),%d);" % x for x in (('uFlor', 4), ('uRaiz', 5), ('uArv0', 6), ('uArv1', 7)))
cauda = cauda[:p1] + us + "\n  " + cauda[p1:]
io.open('prompts/previa-terra-mistura-isometrico.html', 'w', encoding='utf-8', newline='\n').write(cabeca + terra + '\n\n' + nat + '\n\n' + ler(S + 'cenas.html') + '\n' + cauda)
print('ok', sorted(fun(terra) & fun(nat)) or '')
