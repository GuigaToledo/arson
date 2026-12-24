# Veste o corpo do jogo com capuz, túnica, capa e cajado e grava uma folha por animação. rodar na raiz: python prompts/rascunho-necro-magias/mago.py
import json, math, numpy as np
from PIL import Image
W, A, PX, PY = 236, 238, 118, 210; E = 'godot/assets/equip/'; R = 'prompts/rascunho-necro-magias/pecas/'
ROUPA = [('cape', (.13, .09, .17), (.42, .20, .55)), ('boots', (.16, .12, .15), None), ('robe', (.20, .13, .25), (.52, .26, .66)), ('gloves', (.17, .12, .16), None), ('hood', (.15, .10, .19), None), ('staff', (.30, .24, .20), (.62, .34, .95))]
def ler(d, anim, suf, cor):
    j = json.load(open(d + 'sprites.json'))['anims'][anim]
    try: im = np.asarray(Image.open(d + anim + suf + '.png').convert('RGBA')).astype(float) / 255
    except FileNotFoundError: return None
    if cor: im = im.copy(); im[..., :3] = np.clip(im[..., :3] * np.array(cor) / .8, 0, 1)
    return j, Image.fromarray((im * 255).astype('uint8'))
def prof(s, fx, fy):
    rx, ry = -fy, fx
    if s == 'cape': return -1 - fy * 5
    if s == 'staff': return 1.0 if ry * .8 + fy * .6 >= -.1 else .05
    return {'corpo': 0, 'boots': .15, 'robe': .2, 'gloves': .3, 'hood': .5}[s]
info = {}
for anim in ('idle', 'cast', 'run'):
    cam = [('corpo', ler('godot/assets/personagens/base/', anim, '', None))]
    for n, c, ac in ROUPA:
        cam.append((n, ler(E + n + '/', anim, '', c)))
        if ac: cam.append((n, ler(E + n + '/', anim, '_ac', ac)))
    pts = [[0] * cam[0][1][0]['n'] for _ in range(8)]; n = cam[0][1][0]['n']; folha = Image.new('RGBA', (W * n, A * 8))
    for d in range(8):
        a = d * math.pi / 4; o = sorted([c for c in cam if c[1]], key=lambda c: prof(c[0], math.cos(a), math.sin(a)))
        for q in range(n):
            t = Image.new('RGBA', (W, A))
            for nome, (j, im) in o:
                w, h = j['quadro']; k = im.crop((q * w, d * h, q * w + w, d * h + h)); g = Image.new('RGBA', (W, A)); g.paste(k, (round(PX - j['pe'][0]), round(PY - j['pe'][1]))); t = Image.alpha_composite(t, g)
            j, im = cam[-1][1]; w, h = j['quadro']; b = im.crop((q * w, d * h, q * w + w, d * h + h)).getchannel('A').point(lambda v: 255 if v > 90 else 0).getbbox(); pts[d][q] = [round((b[0] + b[2]) / 2 - j['pe'][0]), round(j['pe'][1] - (b[1] + b[3]) / 2)]
            folha.paste(t, (q * W, d * A))
    folha.save(R + 'mago_%s.webp' % anim, quality=90); info[anim] = {'n': n, 'quadro': [W, A], 'pe': [PX, PY], 'orbe': pts}
json.dump(info, open(R + 'mago.json', 'w')); print(info)
