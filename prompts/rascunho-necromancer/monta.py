# rodar na raiz do repositório: python prompts/rascunho-necromancer/monta.py prompts/rascunho-necromancer/olhos -> prompts/previa-necromancer-isometrico.html
import io, re, base64, json, sys
R = 'prompts/rascunho-necromancer/'; ler = lambda f: io.open(f, encoding='utf-8').read().replace('\r\n', '\n')
h = ler('prompts/previa-primordial-luz-isometrico.html'); i = h.index('<script id="base"'); base = h[i:h.index('</script>', i) + 9]
b64 = lambda f: 'data:image/webp;base64,' + base64.b64encode(open(f, 'rb').read()).decode()
img = {'maos': b64(R + 'maos.webp'), 'gente': re.search(r"gl\.TEXTURE7\)[^\n]*?img\.src='([^']+)'", h).group(1)}; folhas = {}; olhos = {}; centro = {}
from PIL import Image
for m in ('orc', 'esqueleto_guerreiro', 'troll', 'minotauro'):
    d = 'godot/assets/monstros/%s/' % m; folhas[m] = json.load(open(d + 'sprites.json')); olhos[m] = json.load(open('%s/%s/olhos.json' % (sys.argv[1], m)))
    q = folhas[m]['anims']['death']; w, a_ = q['quadro']; im = Image.open(d + 'death.webp').convert('RGBA').getchannel('A').point(lambda v: 255 if v > 60 else 0); centro[m] = []
    for l in range(8): b = im.crop((4 * w, l * a_, 5 * w, l * a_ + a_)).getbbox(); centro[m].append([round((b[0] + b[2]) / 2 - q['pe'][0]), round((b[1] + b[3]) / 2 - q['pe'][1])])   # meio do corpo caído, a partir do pé
    for a in ('idle', 'walk', 'punch', 'death'): img[m + '_' + a] = b64(d + a + '.webp')
cab = re.sub(r'<title>.*?</title>', '<title>Arson · Necromancer: Levantar os Mortos</title>', h[:i]).replace('pode levar até 30 segundos', 'alguns segundos')
cam = ''.join('<script id="%s" type="x-shader/x-fragment">\n%s</script>\n' % (n, ler(R + n + '.glsl')) for n in ('chao', 'peca_v', 'peca'))
dados = 'const IMG=%s;\nconst FOLHAS=%s;\nconst OLHOS=%s;\nconst CENTRO=%s;\n' % tuple(json.dumps(x, separators=(',', ':')) for x in (img, folhas, olhos, centro))
io.open('prompts/previa-necromancer-isometrico.html', 'w', encoding='utf-8', newline='\n').write(cab + base + '\n' + cam + '<script>\n' + dados + ler(R + 'motor.js') + '</script>\n</body>\n</html>\n'); print('ok')
