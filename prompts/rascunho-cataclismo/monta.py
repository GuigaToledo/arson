# rodar na raiz do repositório: junta o palco aprovado e as camadas do Céu Partido numa página só
import io, re, base64
S = 'prompts/rascunho-cataclismo/'; ler = lambda f: io.open(f, encoding='utf-8').read().replace('\r\n', '\n')
h = ler('prompts/previa-primordial-luz-isometrico.html'); bloco = lambda i: h[h.index('<script id="%s"' % i):h.index('</script>', h.index('<script id="%s"' % i)) + 9]
b64 = lambda f: 'data:image/webp;base64,' + base64.b64encode(open(f, 'rb').read()).decode()
ini = re.search(r"uIni:'([^']+)'", h).group(1); gente = re.search(r"gl\.TEXTURE7\)[^\n]*?img\.src='([^']+)'", h).group(1)
cab = re.sub(r'<title>.*?</title>', '<title>Arson · Cataclismo: Céu Partido</title>', h[:h.index('<script id="base"')]).replace('pode levar até 30 segundos', 'alguns segundos')
cam = ''.join('<script id="%s" type="x-shader/x-fragment">\n%s</script>\n' % (n, ler(S + n + '.glsl')) for n in ('comum', 'cosmo', 'chao', 'cacos', 'cacos_v', 'cena'))
dados = "const IMG={ini:'%s',gente:'%s',cris:'%s',raiz:'%s',exp:'%s'};\n" % (ini, gente, b64('prompts/rascunho-mistura-agua/cristais.webp'), b64('prompts/rascunho-mistura-terra/raiz.webp'), b64(S + 'explosao.webp'))
io.open('prompts/previa-cataclismo-isometrico.html', 'w', encoding='utf-8', newline='\n').write(cab + bloco('base') + '\n' + bloco('raiolib') + '\n' + cam + '<script>\n' + dados + ler(S + 'motor.js') + '</script>\n</body>\n</html>\n'); print('ok')
