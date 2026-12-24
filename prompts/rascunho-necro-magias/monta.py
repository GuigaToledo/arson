# rodar na raiz do repositório: python prompts/rascunho-necro-magias/monta.py -> prompts/previa-necro-magias-isometrico.html
import io, re, base64, json
from PIL import Image
R = 'prompts/rascunho-necro-magias/'; ler = lambda f: io.open(f, encoding='utf-8').read().replace('\r\n', '\n')
h = ler('prompts/previa-primordial-luz-isometrico.html'); i = h.index('<script id="base"'); base = h[i:h.index('</script>', i) + 9]
b64 = lambda f: 'data:image/webp;base64,' + base64.b64encode(open(f, 'rb').read()).decode()
img = {n: b64(R + 'pecas/%s.webp' % n) for n in ('cranio', 'espinho', 'lanca', 'rosto', 'mago_idle', 'mago_cast', 'mago_run')}; folhas = {}; centro = {}
def bicho(m, d, anims):
    folhas[m] = json.load(open(d + 'sprites.json'))
    for a in anims: img[m + '_' + a] = b64(d + a + '.webp')
for m in ('orc', 'goblin', 'troll'):
    d = 'godot/assets/monstros/%s/' % m; bicho(m, d, ('idle', 'walk', 'punch', 'death')); q = folhas[m]['anims']['death']; w, a_ = q['quadro']; im = Image.open(d + 'death.webp').convert('RGBA').getchannel('A').point(lambda v: 255 if v > 60 else 0); centro[m] = []
    for l in range(8): b = im.crop((4 * w, l * a_, 5 * w, l * a_ + a_)).getbbox(); centro[m].append([round((b[0] + b[2]) / 2 - q['pe'][0]), round((b[1] + b[3]) / 2 - q['pe'][1])])
for m in ('gelo', 'natureza', 'terra', 'fogo'): bicho(m, 'godot/assets/summons/%s/' % m, ('idle', 'punch'))
cab = re.sub(r'<title>.*?</title>', '<title>Arson · Necromancer: magias do nível 8 ao 36</title>', h[:i]).replace('pode levar até 30 segundos', 'alguns segundos')
cam = ''.join('<script id="%s" type="x-shader/x-fragment">\n%s</script>\n' % (n, ler(R + n + '.glsl')) for n in ('chao', 'peca_v', 'peca', 'rastro_v', 'fita'))
dados = 'const IMG=%s;\nconst FOLHAS=%s;\nconst CENTRO=%s;\nconst MAGO=%s;\n' % tuple(json.dumps(x, separators=(',', ':')) for x in (img, folhas, centro, json.load(open(R + 'pecas/mago.json'))))
io.open('prompts/previa-necro-magias-isometrico.html', 'w', encoding='utf-8', newline='\n').write(cab + base + '\n' + cam + '<script>\n' + dados + ler(R + 'motor.js') + '</script>\n</body>\n</html>\n'); print('ok')
