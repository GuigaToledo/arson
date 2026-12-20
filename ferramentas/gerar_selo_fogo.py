# Desenha o círculo mágico das magias de Fogo (R = anel externo, G = estrelas, B = mandala) e o halo.
# Uso: python ferramentas/gerar_selo_fogo.py [agua|gelo]   (gota ou floco no centro; grava selo_agua*.png ou selo_gelo*.png)
import math, os, sys
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageChops
N, S = 1024, 2
W = N * S
M = W / 2
U = M / 1.04
TAU = math.tau
RU = 'ᚠᚢᚦᚨᚱᚲᚷᚹᚺᚾᛁᛃᛇᛈᛉᛊᛏᛒᛖᛗᛚᛜᛞᛟ'
FONTE = r'C:\Windows\Fonts\seguihis.ttf'
canais = [Image.new('L', (W, W), 0) for _ in range(3)]

def pt(r, a, x=0.0, y=0.0):
    return (M + (x + math.cos(a) * r) * U, M + (y + math.sin(a) * r) * U)

def aro(d, r, w, x=0.0, y=0.0, fill=255):
    cx, cy = M + x * U, M + y * U
    d.ellipse([cx - r * U, cy - r * U, cx + r * U, cy + r * U], outline=fill, width=max(1, int(w * S)))

def linha(d, pts, w):
    d.line(pts, fill=255, width=max(1, int(w * S)), joint='curve')

def poli(d, r, n, giro, w, passo=1):
    linha(d, [pt(r, giro + TAU * ((i * passo) % n) / n) for i in range(n + 1)], w)

def runas(img, r, n, tam, pulo):
    f = ImageFont.truetype(FONTE, int(tam * U))
    lado = int(tam * U * 2)
    for i in range(n):
        a = TAU * i / n
        g = Image.new('L', (lado, lado), 0)
        ImageDraw.Draw(g).text((lado / 2, lado / 2), RU[(i * pulo + 3) % len(RU)], font=f, fill=255, anchor='mm')
        g = g.rotate(-math.degrees(a + math.pi / 2), resample=Image.BICUBIC)
        x, y = pt(r, a)
        caixa = Image.new('L', (W, W), 0)
        caixa.paste(g, (int(x - lado / 2), int(y - lado / 2)))
        img.paste(255, (0, 0), caixa)

def bez(p0, p1, p2, p3, n=24):
    return [tuple((1 - t) ** 3 * p0[k] + 3 * (1 - t) ** 2 * t * p1[k] + 3 * (1 - t) * t * t * p2[k] + t ** 3 * p3[k] for k in (0, 1))
            for t in (i / n for i in range(n + 1))]

# R: anel externo
im = canais[0]; d = ImageDraw.Draw(im)
for r, w in ((.99, 7), (.955, 3), (.815, 3), (.79, 6)):
    aro(d, r, w)
runas(im, .885, 44, .092, 5)
for i in range(88):
    a = TAU * i / 88
    linha(d, [pt(.955, a), pt(.975 if i % 2 else .99, a)], 3)
for i in range(4):
    a = TAU * i / 4 + .785
    x, y = math.cos(a) * .885, math.sin(a) * .885
    cx, cy = M + x * U, M + y * U
    d.ellipse([cx - .125 * U, cy - .125 * U, cx + .125 * U, cy + .125 * U], fill=0)
    aro(d, .125, 6, x, y); aro(d, .095, 2, x, y)
    for k in range(8):
        b = TAU * k / 8
        linha(d, [pt(.04, b, x, y), pt(.07 if k % 2 else .09, b, x, y)], 3)
    aro(d, .035, 4, x, y)
# G: estrelas e faixa de escrita
im = canais[1]; d = ImageDraw.Draw(im)
aro(d, .76, 4)
poli(d, .76, 3, -math.pi / 2, 5); poli(d, .76, 3, math.pi / 2, 5); poli(d, .76, 12, 0, 1.5, 5)
aro(d, .625, 4); aro(d, .53, 3)
runas(im, .578, 30, .066, 7)
for i in range(6):
    a = TAU * i / 6 - math.pi / 2
    x, y = math.cos(a) * .76, math.sin(a) * .76
    aro(d, .05, 4, x, y); aro(d, .018, 5, x, y)
for i in range(12):
    a = TAU * i / 12
    p0, c, p1 = pt(.625, a), pt(.79, a + .26), pt(.625, a + .52)
    linha(d, bez(p0, (p0[0] + (c[0] - p0[0]) * 2 / 3, p0[1] + (c[1] - p0[1]) * 2 / 3), (p1[0] + (c[0] - p1[0]) * 2 / 3, p1[1] + (c[1] - p1[1]) * 2 / 3), p1), 2.5)
# B: mandala de chamas
im = canais[2]; d = ImageDraw.Draw(im)
aro(d, .5, 5); aro(d, .47, 2)
poli(d, .47, 4, 0, 4); poli(d, .47, 4, .785, 4)
for i in range(8):
    a = TAU * i / 8
    linha(d, bez(pt(.2, a - .3), pt(.36, a - .38), pt(.33, a - .02), pt(.46, a + .1)) + bez(pt(.46, a + .1), pt(.33, a + .1), pt(.33, a + .3), pt(.2, a + .3)), 5)
    aro(d, .022, 3, math.cos(a + .39) * .4, math.sin(a + .39) * .4)
aro(d, .2, 5); aro(d, .17, 2)
runas(im, .135, 12, .05, 11)
aro(d, .1, 3)
P = lambda x, y: (M + x * U, M + y * U)
if 'raio' in sys.argv:   # relâmpago
    linha(d, [(M + x * U, M + y * U) for x, y in [(.035, -.095), (-.045, .012), (-.004, .012), (-.035, .095), (.05, -.022), (.008, -.022), (.035, -.095)]], 6)
elif 'vento' in sys.argv:   # redemoinho de três braços
    for i in range(3):
        linha(d, [pt(.004 + .092 * k / 24, TAU * i / 3 + 3.4 * k / 24) for k in range(25)], 6)
elif 'gelo' in sys.argv:   # floco de seis braços
    for i in range(6):
        a = TAU * i / 6 - math.pi / 2
        linha(d, [pt(0, a), pt(.09, a)], 6)
        for r in (.038, .064):
            linha(d, [pt(r + .022, a - .34), pt(r, a), pt(r + .022, a + .34)], 4)
elif 'agua' in sys.argv:   # gota
    linha(d, bez(P(0, -.088), P(.03, -.035), P(.062, -.005), P(.062, .028)) + [P(math.cos(a / 20 * math.pi) * .062, .028 + math.sin(a / 20 * math.pi) * .062) for a in range(21)] + bez(P(-.062, .028), P(-.062, -.005), P(-.03, -.035), P(0, -.088)), 6)
else:
    linha(d, bez(P(0, -.085), P(.09, -.01), P(.055, .075), P(0, .075)) + bez(P(0, .075), P(-.06, .075), P(-.08, .01), P(-.03, -.03)) + bez(P(-.03, -.03), P(-.02, .01), P(.02, -.02), P(0, -.085)), 6)

nome = 'selo_raio' if 'raio' in sys.argv else 'selo_vento' if 'vento' in sys.argv else 'selo_gelo' if 'gelo' in sys.argv else 'selo_agua' if 'agua' in sys.argv else 'selo_fogo'
base = Image.merge('RGB', canais).resize((N, N), Image.LANCZOS)
destino = os.path.join(os.path.dirname(__file__), '..', 'godot', 'assets', 'vf', 'magia')
base.save(os.path.join(destino, nome + '.png'))
tudo = ImageChops.lighter(ImageChops.lighter(*base.split()[:2]), base.split()[2])
tudo.filter(ImageFilter.GaussianBlur(9)).point(lambda v: min(255, int(v * 2.2))).resize((256, 256), Image.LANCZOS).save(os.path.join(destino, nome + '_halo.png'))
print('ok')
