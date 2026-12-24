# rodar na raiz do repositório: python prompts/rascunho-ceifador/monta.py -> prompts/previa-ceifador-isometrico.html
import io, re, base64, json
R = 'prompts/rascunho-ceifador/'; ler = lambda f: io.open(f, encoding='utf-8').read().replace('\r\n', '\n')
h = ler('prompts/previa-primordial-luz-isometrico.html'); i = h.index('<script id="base"'); base = h[i:h.index('</script>', i) + 9]
b64 = lambda f: 'data:image/webp;base64,' + base64.b64encode(open(f, 'rb').read()).decode()
img = {'alma': b64(R + 'folhas/alma.webp'), 'gente': re.search(r"gl\.TEXTURE7\)[^\n]*?img\.src='([^']+)'", h).group(1)}; folhas = {}
for a in ('idle', 'walk', 'ceifa', 'solta'): img['c_' + a] = b64(R + 'folhas/%s.webp' % a)
for m in ('orc', 'goblin', 'troll', 'esqueleto_guerreiro'):
    d = 'godot/assets/monstros/%s/' % m; folhas[m] = json.load(open(d + 'sprites.json'))
    for a in ('idle', 'walk') + (() if m == 'esqueleto_guerreiro' else ('death',)): img[m + '_' + a] = b64(d + a + '.webp')
cab = re.sub(r'<title>.*?</title>', '<title>Arson · Necromancer: Ceifador</title>', h[:i]).replace('pode levar até 30 segundos', 'alguns segundos')
cam = ''.join('<script id="%s" type="x-shader/x-fragment">\n%s</script>\n' % (n, ler(R + n + '.glsl')) for n in ('chao', 'peca_v', 'peca', 'rastro_v', 'rastro', 'fita'))
dados = 'const IMG=%s;\nconst FOLHAS=%s;\nconst CEIF=%s;\n' % tuple(json.dumps(x, separators=(',', ':')) for x in (img, folhas, json.load(open(R + 'folhas/ceifador.json'))))
io.open('prompts/previa-ceifador-isometrico.html', 'w', encoding='utf-8', newline='\n').write(cab + base + '\n' + cam + '<script>\n' + dados + ler(R + 'motor.js') + '</script>\n</body>\n</html>\n'); print('ok')
