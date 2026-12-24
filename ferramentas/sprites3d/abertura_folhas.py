# Junta os quadros da abertura (abertura_pecas.py e abertura_rei.py) e pinta raios, brasas e cinzas.
# uso: python abertura_folhas.py <pasta dos renders> <render do rei.png> <godot/assets/abertura>
import sys, os, glob, math, random, json
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
SRC, REI, DST = sys.argv[1:4]; os.makedirs(DST, exist_ok=True)
DADOS = {}
def salva(im, n, q=88): im.save(os.path.join(DST, n + ".webp"), quality=q, alpha_quality=96, method=6); print(n, im.size, os.path.getsize(os.path.join(DST, n + ".webp")) // 1024, "KB")
def caixa(ims, folga=3):
    b = None
    for i in ims: x = i.getchannel("A").point(lambda v: 255 if v > 6 else 0).getbbox(); b = x if b is None else (min(b[0], x[0]), min(b[1], x[1]), max(b[2], x[2]), max(b[3], x[3]))
    return (max(0, b[0] - folga), max(0, b[1] - folga), min(ims[0].width, b[2] + folga), min(ims[0].height, b[3] + folga))
abre = lambda p: Image.open(p).convert("RGBA")
for n in ("serras", "vale", "penhasco", "logo"):
    p = os.path.join(SRC, n + ".png")
    if os.path.exists(p):
        im = abre(p); im = im.crop(caixa([im])) if n == "logo" else im
        if n == "logo": DADOS["logo"] = im.size
        salva(im, n, 90)
if os.path.exists(REI): im = abre(REI); c = caixa([im]); DADOS["rei_meio"] = round((im.width * .52 - c[0]) / (c[2] - c[0]), 4); im = im.crop(c); salva(im, "rei", 90)
for n, col, k in (("necro", 8, .74), ("arcano", 8, .74), ("druida", 8, .74), ("dragao", 4, .62)):
    fs = sorted(glob.glob(os.path.join(SRC, n + "_[0-9][0-9].png")))
    if len(fs) < 8: print("faltam quadros de", n, len(fs)); continue
    ims = [abre(f) for f in fs]; w, h = ims[0].size; c = caixa(ims); cw, ch = round((c[2] - c[0]) * k), round((c[3] - c[1]) * k); lin = math.ceil(8 / col); s = Image.new("RGBA", (cw * col, ch * lin))
    for i, im in enumerate(ims): s.paste(im.crop(c).resize((cw, ch), Image.LANCZOS), (i % col * cw, i // col * ch))
    salva(s, n); pe = {"necro": .20 / 2.95 * 720, "arcano": .10 / 2.85 * 720, "druida": .16 / 2.85 * 720}.get(n, 0); DADOS[n] = [cw, ch, round((w / 2 - pe - c[0]) * k, 1)]
def raio(sem):
    """relâmpago ramificado: caminho que se quebra ao meio, galhos finos e brilho em volta"""
    R = random.Random(sem); W, H = 420, 900; im = Image.new("L", (W, H)); d = ImageDraw.Draw(im)
    def quebra(a, b, f):
        if math.dist(a, b) < 9: return [a, b]
        m = ((a[0] + b[0]) / 2 + R.uniform(-f, f), (a[1] + b[1]) / 2 + R.uniform(-f, f) * .4); return quebra(a, m, f * .56)[:-1] + quebra(m, b, f * .56)
    def galho(a, b, f, g, nv):
        P = quebra(a, b, f)
        for i in range(len(P) - 1): d.line([P[i], P[i + 1]], fill=int(255 * (1 - .45 * i / len(P)) * (.55 + .45 / (nv + 1))), width=max(1, round(g * (1 - .7 * i / len(P)))))
        if nv < 3:
            for _ in range(R.randint(3, 5) - nv): i = R.randrange(len(P) // 6, len(P) * 4 // 5); q = P[i]; an = R.uniform(.25, 1.0) * R.choice((-1, 1)); c = math.dist(a, b) * R.uniform(.22, .45); galho(q, (q[0] + math.sin(an) * c, q[1] + math.cos(an) * c), f * .45, g * .5, nv + 1)
    galho((W * .5 + R.uniform(-40, 40), 0), (W * .5 + R.uniform(-90, 90), H - 30), 120, 6, 0)
    a = np.asarray(im).astype(float) / 255; g1 = np.asarray(im.filter(ImageFilter.GaussianBlur(5))).astype(float) / 255; g2 = np.asarray(im.filter(ImageFilter.GaussianBlur(26))).astype(float) / 255
    al = np.clip(a + g1 * 1.3 + g2 * 1.6, 0, 1); br = np.clip(a * 1.2 + g1 * .8, 0, 1)[..., None]; cor = np.array([255, 70, 50]) * (1 - br) + np.array([255, 236, 214]) * br; return Image.fromarray(np.dstack([cor, al * 255]).clip(0, 255).astype("uint8"))
s = Image.new("RGBA", (420 * 3, 900)); [s.paste(raio(k + 4), (420 * k, 0)) for k in range(3)]; salva(s, "raios", 86)
def brasas():
    """8 fagulhas irregulares: miolo quente, borda vermelha, rabinho torto"""
    N = 48; s = Image.new("RGBA", (N * 8, N)); yy, xx = np.mgrid[0:N, 0:N] / (N - 1) * 2 - 1
    for k in range(8):
        R = np.random.RandomState(k + 3); an = R.uniform(-.5, .5); x = xx * math.cos(an) - yy * math.sin(an); y = xx * math.sin(an) + yy * math.cos(an); x = x + .16 * np.sin(y * R.uniform(3, 6) + R.uniform(0, 6)); com = R.uniform(1.0, 2.6)
        r = np.sqrt((x * R.uniform(3.2, 5)) ** 2 + (np.where(y > 0, y * 1.7 / com, y * 3.4)) ** 2); at = np.arctan2(y, x); r *= 1 + .18 * np.sin(at * 3 + R.uniform(0, 6)) + .10 * np.sin(at * 5 + R.uniform(0, 6)); nu = np.clip(1 - r * 1.5, 0, 1) ** 1.2; ha = np.clip(1 - np.sqrt(xx ** 2 + yy ** 2), 0, 1) ** 2.6 * .5
        al = np.clip(nu * 1.6 + ha, 0, 1); b = np.clip(nu * 1.5, 0, 1)[..., None]; cor = np.array([255, 62, 12]) * (1 - b) + np.array([255, 224, 150]) * b; s.paste(Image.fromarray(np.dstack([cor, al * 255]).astype("uint8")), (k * N, 0))
    return s
salva(brasas(), "brasas", 95)
def cinzas():
    N = 32; s = Image.new("RGBA", (N * 8, N))
    for k in range(8):
        R = random.Random(k); n = R.randint(5, 8); P = [(N / 2 + math.cos(6.283 * i / n) * R.uniform(3, 12), N / 2 + math.sin(6.283 * i / n) * R.uniform(2, 8)) for i in range(n)]; im = Image.new("RGBA", (N, N)); ImageDraw.Draw(im).polygon(P, fill=(*[int(v * R.uniform(.7, 1.1)) for v in (92, 78, 78)], 230)); s.paste(im.filter(ImageFilter.GaussianBlur(.8)), (k * N, 0))
    return s
salva(cinzas(), "cinzas", 92)
json.dump(DADOS, open(os.path.join(DST, "abertura.json"), "w")); print(DADOS)
